import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import '../lib/runner_transitions.dart';

class _TraceMap extends MapBase<int, Object?> {
  final data = <int, Object?>{};
  final writes = <List<Object?>>[];

  @override
  Object? operator [](Object? key) => data[key];

  @override
  void operator []=(int key, Object? value) {
    writes.add(<Object?>[key, value is int ? value.toString() : value]);
    data[key] = value;
  }

  @override
  Iterable<int> get keys => data.keys;

  @override
  void clear() => data.clear();

  @override
  Object? remove(Object? key) => data.remove(key);
}

void _expect(bool cond, String msg) {
  if (!cond) throw StateError('FAIL: $msg');
}

void main(List<String> args) {
  var checks = 0;

  // R6928 write order, 64-bit wraparound, and preservation of 0x27, 0x43, and unrelated slots.
  final m6928 = _TraceMap()
    ..data.addAll(<int, Object?>{
      0x33: 0x7fffffffffffffff, // wraps to -2^63 in Dart 64-bit int
      0x27: 'keep_27',
      0x43: true,
      0xc8: 'keep_unrelated',
    });
  applyRunnerReset(6928, m6928);
  _expect(m6928[0x33] == -0x8000000000000000, 'R6928 64-bit signed wrap');
  _expect(m6928[0x27] == 'keep_27' && m6928[0x43] == true, 'R6928 preserves 0x27/0x43');
  _expect(m6928[0xc8] == 'keep_unrelated', 'R6928 preserves unrelated slot');
  _expect(
    jsonEncode(m6928.writes.map((w) => w[0]).toList()) ==
        jsonEncode(<int>[0x33, 0x23, 0x9f, 0x2b, 0x2f, 0xa3, 0x5f]),
    'R6928 exact write order',
  );
  checks += 4;

  // R6941 write order includes 0x27='' and 0x43=false while preserving unrelated slots.
  final m6941 = _TraceMap()
    ..data.addAll(<int, Object?>{
      0x33: -1,
      0x27: 'clear_27',
      0x43: true,
      0xc8: 'keep_unrelated',
    });
  applyRunnerReset(6941, m6941);
  _expect(m6941[0x33] == 0 && m6941[0x27] == '' && m6941[0x43] == false, 'R6941 clears 0x27/0x43');
  _expect(m6941[0xc8] == 'keep_unrelated', 'R6941 preserves unrelated slot');
  _expect(
    jsonEncode(m6941.writes.map((w) => w[0]).toList()) ==
        jsonEncode(<int>[0x33, 0x23, 0x9f, 0x27, 0x2b, 0x2f, 0xa3, 0x43, 0x5f]),
    'R6941 exact write order',
  );
  checks += 3;

  // All 10 wrapper forwarding targets.
  for (final entry in runnerTargets.entries) {
    final res = forwardCaptured<String, String>(
      entry.key,
      'ctx_${entry.key}',
      (target, ctx) {
        _expect(target == entry.value && ctx == 'ctx_${entry.key}', 'target ${entry.key}');
        return 'ret_${target}';
      },
    );
    _expect(res == 'ret_${entry.value}', 'return ${entry.key}');
    checks++;
  }

  // Unsupported IDs throw UnsupportedError.
  var badReset = false;
  try {
    applyRunnerReset(99999, _TraceMap());
  } on UnsupportedError {
    badReset = true;
  }
  var badFwd = false;
  try {
    forwardCaptured<int, int>(99999, 1, (a, b) => b);
  } on UnsupportedError {
    badFwd = true;
  }
  _expect(badReset && badFwd, 'unsupported IDs throw');
  checks += 2;

  // Optional differential replay against private generated cases.json.
  var resets = 0;
  var calls = 0;
  if (args.isNotEmpty) {
    final input = jsonDecode(File(args.first).readAsStringSync()) as Map;
    for (final r in input['resets'] as List) {
      final m = _TraceMap()
        ..data.addAll(<int, Object?>{51: int.parse(r[1] as String), 39: 'keep', 67: true, 200: 42});
      applyRunnerReset(r[0] as int, m);
      _expect(
        jsonEncode(m.writes) == jsonEncode(r[2]) &&
            m[200] == 42 &&
            (r[0] != 6928 || (m[39] == 'keep' && m[67] == true)),
        'replay reset $r',
      );
      resets++;
    }
    for (final c in input['calls'] as List) {
      final result = forwardCaptured<int, int>(c[0] as int, c[2] as int, (id, arg) {
        _expect(id == c[1] && arg == c[2], 'replay dispatch $c');
        calls++;
        return c[3] as int;
      });
      _expect(result == c[3], 'replay return $c');
    }
    _expect(resets == 22 && calls == 40, 'replay counts 22/40');
  }

  print(
    'PASS $checks synthetic P12-B6 checks'
    '${resets > 0 ? ' + $resets reset traces + $calls wrapper traces' : ''}',
  );
}
