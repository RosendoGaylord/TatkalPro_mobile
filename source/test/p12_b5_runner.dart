import 'dart:convert';
import 'dart:io';

import '../lib/runner_slots.dart';

void _expect(bool cond, String msg) {
  if (!cond) throw StateError('FAIL: $msg');
}

void main(List<String> args) {
  var checks = 0;

  // Separate captured object contexts must stay isolated.
  final ctxA = RunnerSlots(<int, Object?>{0x33: 10});
  final ctxB = RunnerSlots(<int, Object?>{0x33: 100});

  // Pair 6924 / 6948 -> slot 0x73 (true / false)
  _expect(ctxA.apply(6924) == true && ctxA.slots[0x73] == true, 'R6924 true');
  _expect(ctxA.apply(6948) == false && ctxA.slots[0x73] == false, 'R6948 false');
  _expect(!ctxB.slots.containsKey(0x73), '6924/6948 isolated from ctxB');
  checks += 3;

  // Pair 6959 / 6967 -> slot 0xb7 (true / false)
  _expect(ctxA.apply(6959) == true && ctxA.slots[0xb7] == true, 'R6959 true');
  _expect(ctxA.apply(6967) == false && ctxA.slots[0xb7] == false, 'R6967 false');
  _expect(!ctxB.slots.containsKey(0xb7), '6959/6967 isolated from ctxB');
  checks += 3;

  // Pair 9224 / 8885 -> slot 0x1b (true / false)
  _expect(ctxA.apply(9224) == true && ctxA.slots[0x1b] == true, 'R9224 true');
  _expect(ctxA.apply(8885) == false && ctxA.slots[0x1b] == false, 'R8885 false');
  _expect(!ctxB.slots.containsKey(0x1b), '9224/8885 isolated from ctxB');
  checks += 3;

  // Single-slot writes and no-op R14712
  _expect(ctxA.apply(6258) == null && ctxA.slots.containsKey(0xb3) && ctxA.slots[0xb3] == null, 'R6258');
  _expect(ctxA.apply(6927) == null && ctxA.slots.containsKey(0x6f) && ctxA.slots[0x6f] == null, 'R6927');
  _expect(ctxA.apply(9299) == false && ctxA.slots[0xa7] == false, 'R9299');
  final snap = jsonEncode(ctxA.slots.map((k, v) => MapEntry('$k', v)));
  _expect(ctxA.apply(14712) == null, 'R14712 return null');
  _expect(jsonEncode(ctxA.slots.map((k, v) => MapEntry('$k', v))) == snap, 'R14712 no writes');
  checks += 5;

  // Reset 6885 -> 0x8b=null, 0x5f=-1
  ctxA.slots[0x8b] = 'sentinel';
  ctxA.slots[0x5f] = 42;
  _expect(ctxA.apply(6885) == null && ctxA.slots[0x8b] == null && ctxA.slots[0x5f] == -1, 'R6885 reset');
  _expect(!ctxB.slots.containsKey(0x8b) && !ctxB.slots.containsKey(0x5f), 'R6885 isolated from ctxB');
  checks += 2;

  // R6803 signed Smi bounds + zero-extended tagged word check
  for (final v in <int>[-1073741824, -7, -1, 0, 1, 42, 1073741823]) {
    final ret = ctxA.apply(6803, captured: v) as int;
    _expect(ret == v && ctxA.slots[0x5f] == v, 'R6803 $v');
    final tagged = (ret * 2).toUnsigned(32);
    _expect(tagged == ((v * 2) & 0xffffffff), 'R6803 tagged $v');
    checks += 2;
  }
  for (final bad in <int>[-1073741825, 1073741824]) {
    var threw = false;
    try {
      ctxA.apply(6803, captured: bad);
    } on RangeError {
      threw = true;
    }
    _expect(threw, 'R6803 rejects out-of-Smi $bad');
    checks++;
  }

  // R9292 increments separate 64-bit slot 0x33 and clears 0x23 / 0x9f
  _expect(ctxA.apply(9292) == null, 'R9292 return null');
  _expect(ctxA.slots[0x33] == 11 && ctxA.slots[0x23] == '' && ctxA.slots[0x9f] == '', 'R9292 ctxA');
  _expect(ctxB.slots[0x33] == 100 && !ctxB.slots.containsKey(0x23), 'R9292 isolated from ctxB');
  checks += 3;

  // Unmapped region throws UnsupportedError
  var unmapped = false;
  try {
    ctxA.apply(999999);
  } on UnsupportedError {
    unmapped = true;
  }
  _expect(unmapped, 'unmapped region throws');
  checks++;

  // Optional differential check against private generated cases.json
  var replayCount = 0;
  if (args.isNotEmpty) {
    final tests = jsonDecode(File(args.first).readAsStringSync()) as List;
    for (final row in tests) {
      final int id = row[0], seed = row[1];
      final state = RunnerSlots(<int, Object?>{if (id == 9292) 0x33: seed});
      final result = state.apply(id, captured: seed);
      final raw = id == 6803 ? ((result as int) * 2).toUnsigned(32) : result;
      final writes = state.slots.entries.map((e) => <Object?>[e.key, e.value]).toList();
      _expect(jsonEncode(writes) == jsonEncode(row[2]) && raw == row[3], 'replay R$id seed $seed');
      replayCount++;
    }
  }

  print(
    'PASS $checks synthetic P12-B5 RunnerSlots checks'
    '${replayCount > 0 ? ' + $replayCount private replay cases' : ''}',
  );
}
