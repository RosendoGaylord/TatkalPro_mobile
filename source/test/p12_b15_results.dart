import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../lib/runner_events.dart';
import '../lib/runner_results.dart';
import '../lib/local_models.dart';
import 'models.dart' show Memory;

void check(bool ok, String id) {
  if (!ok) throw StateError(id);
}

RunnerResults fixture(int mask) {
  bool bit(int n) => (mask & (1 << n)) != 0;
  return RunnerResults(
    RunnerEvents(
      active: bit(1),
      attached: bit(6),
      site: 'OLD',
      stage: bit(4) ? 4 : 3,
      generation: 73,
      paymentStarted: bit(3),
    ),
    success: bit(2),
    marked: bit(8),
    pending: bit(7),
    timers: {if (bit(3)) 1, if (bit(4)) 2, if (bit(1)) 3},
  );
}

Future<void> main(List<String> args) async {
  final r = fixture(234);
  final mem = Memory();
  final store = SavedData(() async => mem);
  Future<void> persist(HistoryIntent? v) async {
    if (v == null) return;
    await store.appendHistory(
      makeHistory(
        now: DateTime.utc(2026),
        status: v.status,
        pnr: v.pnr,
        train: '',
        from: '',
        to: '',
        travelDate: '',
        travelClass: '',
        quota: '',
        passengers: [],
        user: '',
        site: '',
      ),
    );
  }

  final c = Completer<String>();
  final delayed = r.poll(73, () => c.future);
  await persist(r.timeout(73));
  await persist(r.timeout(73));
  c.complete(' "0000000001" ');
  await persist(await delayed);
  await persist(r.callback(73, 'SUCCESS:duplicate'));
  final rows = await store.history();
  check(
    rows.length == 2 &&
        rows.first.status == 'PAYMENT_PENDING' &&
        rows.first.pnr.isEmpty &&
        rows.last.status == 'SUCCESS' &&
        rows.last.pnr == '0000000001',
    'pending then late success',
  );
  check(
    mem.calls.length == 2 &&
        mem.calls.every((s) => s == 'write booking_history_v1'),
    'isolated writes',
  );
  final race = fixture(234);
  final waits = [Completer<String>(), Completer<String>()];
  final futures = [for (final w in waits) race.poll(73, () => w.future)];
  waits[1].complete('9999999999');
  check((await futures[1])?.pnr == '9999999999', 'first reply');
  waits.first.complete('0000000001');
  check(await futures.first == null, 'duplicate');
  final stopped = fixture(234);
  final f = stopped.poll(73, () async => '1234567890');
  stopped.runner.generation++;
  check(await f == null, 'expired');
  final e = fixture(234);
  check(
    await e.poll(73, () async => throw StateError('synthetic')) == null &&
        e.trace.last.last == '',
    'error landing',
  );
  check(e.callback(73, 'SUCCESS:a:b')?.pnr == 'a:b', 'first colon');
  final d = fixture(170);
  check(
    d.callback(73, 'SUCCESS') == null &&
        d.success &&
        !d.pending &&
        d.trace.last.single == 'guard',
    'late attachment guard',
  );
  final p = fixture(226);
  check(
    await p.poll(73, () async => '0000000000') == null && p.trace.isEmpty,
    'stage 3',
  );
  p.runner.advance(4);
  check(
    (await p.poll(73, () async => '0000000000'))?.status == 'SUCCESS',
    'stage 4',
  );
  print(
    'PASS synthetic pending, history, duplicate, delayed, error, guard and stage paths',
  );
  for (final key in ['CANCELLED', 'PAYMENT_FAILED', 'TIMEOUT', 'UNKNOWN']) {
    final x = fixture(234);
    check(
      x.callback(73, '$key:ignored') == null && x.paymentNotice?.status == key,
      'payment notice',
    );
    x.callback(73, 'CANCELLED');
    check(
      x.paymentNotice?.status == key &&
          x.trace.where((a) => a.first == 'notice').length == 1,
      'notice latch',
    );
    check(
      x.callback(73, 'SUCCESS:ok')?.pnr == 'ok',
      'late success after notice',
    );
  }
  print('PASS 4 synthetic notification sequences');
  if (args.isEmpty) return;
  final cases = jsonDecode(File(args.single).readAsStringSync()) as List;
  check(cases.length == 4736, 'case count');
  var count = 0;
  for (final [id, mask, msg, change, expected, flags] in cases.cast<List>()) {
    final x = fixture(mask);
    final epoch = (mask as int).isOdd ? 72 : 73;
    switch (id) {
      case 10612:
        x.timeout(epoch);
      case 6232:
        x.callback(epoch, msg);
      case 16576:
        final future = x.poll(epoch, (mask & 32) == 0 ? null : () async => msg);
        if (change == 'epoch') x.runner.generation++;
        if (change == 'inactive') x.runner.active = false;
        if (change == 'success') x.success = true;
        await future;
      default:
        throw StateError('region');
    }
    check(
      jsonEncode([
            x.trace,
            [x.marked, x.success, x.pending],
          ]) ==
          jsonEncode([expected, flags]),
      'case $count R$id mask $mask',
    );
    count++;
  }
  print('PASS $count bounded ARM64 result traces and final flag tuples');
}
