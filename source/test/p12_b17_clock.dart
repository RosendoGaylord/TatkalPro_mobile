import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../lib/runner_events.dart';
import '../lib/runner_results.dart';
import '../lib/runner_completion.dart';
import '../lib/runner_clock.dart';
import '../lib/fixture_clock.dart';

void check(bool ok, String label) {
  if (!ok) throw StateError(label);
}

RunnerClock fixture(FixtureClock t, Future<Object?> Function() sample) {
  final s = RunnerEvents(active: false, attached: true, site: 'NEW', stage: 5);
  final r = RunnerResults(
    s,
    success: false,
    marked: false,
    pending: true,
    timers: {},
  );
  return RunnerClock(RunnerCompletion(r), schedule: t.add, sample: sample)
    ..begin();
}

Future<void> main(List<String> args) async {
  final time = FixtureClock();
  var polls = 0;
  final p = fixture(time, () async => ++polls == 2 ? '0000000001' : '');
  p.armPoll();
  p.armPoll();
  await time.advance(2000);
  check(polls == 0, 'early stage');
  p.results.runner.page(false, 'reviewbooking');
  await time.advance(1999);
  check(polls == 0, 'early tick');
  await time.advance(1);
  check(polls == 1, 'poll replacement');
  await time.advance(2000);
  check(
    p.completion.status == 'SUCCESS' && !p.results.runner.active,
    'success commit',
  );
  await time.advance(6000);
  check(polls == 2, 'terminal suppression');
  final t = FixtureClock();
  final b = fixture(t, () async => null);
  b.lifecycle(resumed: true);
  await t.advance(1000);
  b.lifecycle(resumed: true);
  await t.advance(239999);
  check(b.results.pending && b.results.runner.active, 'old timer suppressed');
  await t.advance(1);
  check(
    b.completion.status == 'PAYMENT_PENDING' && !b.results.runner.active,
    'four minutes',
  );
  final stale = FixtureClock();
  final old = fixture(stale, () async => '0000000001');
  old.lifecycle(resumed: true);
  old.begin();
  await stale.advance(240000);
  check(
    old.results.pending && old.results.runner.active,
    'generation mismatch',
  );
  final delayed = FixtureClock();
  final c = Completer<String>();
  final d = fixture(delayed, () => c.future);
  d.results.runner.advance(5);
  d.armPoll();
  final tick = delayed.advance(2000);
  d.begin();
  c.complete('0000000001');
  await tick;
  check(
    !d.results.success && d.results.runner.active,
    'generation changed during poll',
  );
  print(
    'PASS virtual time, replacement, stale timeout and in-flight generation',
  );
  check(time.queue.isEmpty, 'poll cancellation');
  final q = FixtureClock();
  final actor = fixture(q, () async => null);
  actor.armPoll();
  actor.lifecycle(resumed: true);
  final browser = await RunnerReplay.create(actor.results.runner, sid: 17);
  browser.bindPnr(actor.pnrMessage);
  Future<void> send(int sid, String content) =>
      browser.incoming(sid, 'channel', content, channel: 'PnrBridge');
  await send(18, 'SUCCESS:wrong');
  check(
    actor.results.runner.active && actor.results.trace.isEmpty,
    'foreign sid',
  );
  await send(17, 'CANCELLED');
  check(actor.results.paymentNotice?.status == 'CANCELLED', 'notice');
  await send(17, 'SUCCESS:0000000001');
  await send(17, 'SUCCESS:duplicate');
  check(
    actor.completion.pnr == '0000000001' &&
        q.queue.isEmpty &&
        actor.results.trace.where((a) => a.first == 'callback').length == 2,
    'terminal message',
  );
  await browser.dispose();
  actor.begin();
  await send(17, 'SUCCESS:discard');
  check(actor.results.runner.active, 'disposed');
  print('PASS offline PnrBridge to result, completion and timer cancellation');
  if (args.isEmpty) return;
  final [List rows, List messages] =
      jsonDecode(File(args.single).readAsStringSync()) as List;
  check(messages.length == 8, 'bridge count');
  for (final [epoch, active] in messages.cast<List>()) {
    final b = fixture(FixtureClock(), () async => null);
    final r = b.results.runner
      ..generation = epoch
      ..active = active;
    final replay = await RunnerReplay.create(r, sid: 17);
    var hits = 0;
    replay.bindPnr((text) {
      check(text == 'sample' && r.generation == epoch, 'payload');
      hits++;
    });
    await replay.incoming(17, 'channel', 'sample', channel: 'PnrBridge');
    check(hits == (active ? 1 : 0), 'dispatch');
    await replay.dispose();
  }
  print('PASS 8 R9287 callback gates');
  check(rows.length == 783, 'case count');
  for (final [id, m, epoch, trace, flags] in rows.cast<List>()) {
    bool bit(int n) => (m & n) != 0;
    final s = RunnerEvents(
      active: bit(2),
      attached: bit(16),
      site: bit(64) ? 'NEW' : 'OLD',
      stage: 5,
      generation: epoch,
      paymentStarted: true,
    );
    final r = RunnerResults(
      s,
      success: bit(4),
      marked: true,
      pending: bit(8),
      timers: {if (bit(1)) 2, if (bit(2)) 3, if (bit(32)) 1},
    );
    if (bit(128)) r.paymentNotice = (status: 'test', reason: 'test');
    final c = RunnerCompletion(r)
      ..pnr = 'initial'
      ..status = 'initial';
    final t = FixtureClock();
    final clock = RunnerClock(c, schedule: t.add, sample: null);
    switch (id) {
      case 6231:
        clock.armPoll();
      case 10611:
        clock.lifecycle(resumed: bit(1));
      case 6867:
        clock.begin();
      default:
        throw StateError('region');
    }
    final actual = [
      r.marked,
      r.paymentNotice != null,
      t.queue.any((e) => e.interval == 0),
      t.queue.any((e) => e.interval > 0),
      s.generation,
      s.stage,
      s.active,
      r.success,
      s.paymentStarted,
      s.flagA3,
      c.pnr == null,
      c.status == '',
    ];
    check(
      jsonEncode([clock.trace, actual]) == jsonEncode([trace, flags]),
      'R$id $m $epoch',
    );
  }
  print('PASS 783 ARM64 start, poll setup and lifecycle projections');
}
