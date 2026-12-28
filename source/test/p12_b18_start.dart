import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../lib/runner_start.dart';
import '../lib/runner_clock.dart';
import '../lib/runner_completion.dart';
import '../lib/runner_events.dart';
import '../lib/runner_results.dart';
import '../lib/fixture_clock.dart';

void check(bool value, String msg) {
  if (!value) throw StateError(msg);
}

RunnerStart make(
  FixtureClock time, {
  bool active = false,
  bool attached = true,
  bool flag = false,
}) {
  final s = RunnerEvents(
    active: active,
    attached: attached,
    site: 'OLD',
    stage: 0,
  );
  final r = RunnerResults(
    s,
    success: false,
    marked: false,
    pending: true,
    timers: {},
  );
  return RunnerStart(
    RunnerClock(
      RunnerCompletion(r),
      schedule: time.add,
      sample: () async => '0000000001',
    ),
    savedFlag: flag,
  );
}

Future<void> main(List<String> args) async {
  final t = FixtureClock();
  final a = make(t);
  final s = a.clock.results.runner;
  final b = await RunnerReplay.create(s, sid: 18);
  b.bindPnr(a.clock.pnrMessage);
  Future<void> open(Future<Object?> answer) => a.enter(
    from8982: false,
    issue: () => false,
    confirm: () => answer,
    plan: () => (eligible: true, loginMicros: 10, searchMicros: 234567),
    manual: false,
    now: () => 10,
  );
  await open(Future.value(false));
  check(!s.active && t.queue.isEmpty, 'decline');
  final pending = Completer<bool>();
  final f = open(pending.future);
  s.attached = false;
  pending.complete(true);
  await f;
  check(!s.active && t.queue.isEmpty, 'detach');
  s.attached = true;
  await open(Future.value(true));
  check(s.active && a.targetMillis == 234 && t.queue.length == 1, 'threshold');
  for (final marker in [
    'train-list',
    'psgninput',
    'reviewbooking',
    'paymentoptions',
  ]) {
    await b.incoming(18, 'pageFinished', marker);
  }
  await b.incoming(18, 'channel', 'PAYMENT_FAILED', channel: 'PnrBridge');
  check(s.stage == 5 && s.active && a.clock.results.marked, 'notice');
  a.clock.lifecycle(resumed: true);
  await t.advance(2000);
  check(
    s.stage == 6 &&
        !s.active &&
        t.queue.isEmpty &&
        a.clock.completion.status == 'SUCCESS',
    'finish',
  );
  await b.dispose();
  print(
    'PASS offline decline, detach, start, four Gecko markers, payment notice, resume, poll, completion and disposal',
  );
  for (final shift in [0, 1, -1]) {
    final sample = planAtOpening(
      openingMicros: 200000000,
      nowMicros: 210000000 + shift,
      delaySeconds: 10,
      classCode: '3A',
      tatkal: true,
    );
    check(
      sample.plan.eligible == (shift < 0) &&
          sample.plan.loginMicros == 80000000 &&
          sample.label == 'Tatkal AC',
      'plan boundary',
    );
  }
  if (args.isEmpty) return;
  final [List rows, List times, List gates, List timing, List openings] =
      jsonDecode(File(args.single).readAsStringSync()) as List;
  check(
    rows.length == 4160 && times.length == 42 && gates.length == 128,
    'matrix',
  );
  for (final [entry, m, delta, expected, flag] in rows.cast<List>()) {
    bool bit(int n) => (m & n) != 0;
    final a = make(
      FixtureClock(),
      active: bit(1),
      attached: bit(2),
      flag: bit(4),
    );
    const now = 1700000000000000;
    await a.enter(
      from8982: entry == 8982,
      issue: () => bit(8),
      confirm: () async {
        if (bit(16)) a.clock.results.runner.attached = false;
        return [false, null, true, 1][m >> 9];
      },
      plan: () => (
        eligible: bit(64),
        loginMicros: bit(128) ? null : now + (delta as int),
        searchMicros: bit(256) ? null : now + 1234567,
      ),
      manual: bit(32),
      now: () => now,
    );
    check(
      jsonEncode(a.trace) == jsonEncode(expected) && a.savedFlag == flag,
      '$entry $m $delta',
    );
  }
  for (final [now, target, use, v] in times.cast<List>()) {
    check(searchTimestamp(now, target, use) == v, 'signed conversion');
  }
  for (final [mask, v] in gates.cast<List>()) {
    bool bit(int n) => (mask & n) != 0;
    check(
      firstMissing(
            username: bit(1),
            password: bit(2),
            from: bit(4),
            to: bit(8),
            date: bit(16),
            train: bit(32),
            passenger: bit(64),
          ) ==
          v,
      'missing $mask',
    );
  }
  print(
    'PASS 4160 entry projections, 42 signed time cases and 128 required-field masks',
  );
  check(timing.length == 686, 'time matrix');
  for (final [tatkal, code, delay, now, ok, login, search, label]
      in timing.cast<List>()) {
    final value = planAtOpening(
      openingMicros: 1700000000000000,
      nowMicros: now,
      delaySeconds: delay,
      classCode: code,
      tatkal: tatkal,
    );
    check(
      value.plan == (eligible: ok, loginMicros: login, searchMicros: search) &&
          value.label == label,
      'timing $code $delay $now',
    );
  }
  print('PASS 686 opening-relative plan projections');

  check(openings.length == 144, 'opening count');
  for (final [day, quota, code, expected] in openings.cast<List>()) {
    check(
      fixtureOpening(DateTime.parse(day), quota, code).microsecondsSinceEpoch ==
          expected,
      'opening $day $quota $code',
    );
  }
  print('PASS 144 civil date and class projections');
}
