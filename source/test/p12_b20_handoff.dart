import 'dart:async';

import 'p12_b17_clock.dart' show fixture;

import 'dart:convert';
import 'dart:io';

import '../lib/fixture_clock.dart';
import '../lib/runner_calendar.dart';
import '../lib/runner_events.dart';
import '../lib/runner_handoff.dart';
import 'p12_b18_start.dart' show make, check;

Future<void> replay(List row) async {
  final start = make(FixtureClock(), active: row[2], attached: row[3]);
  final h = RunnerHandoff(start);
  final state = start.clock.results.runner;
  final writes = <List<Object>>[], calls = <bool>[];
  int counter = row[1];
  for (final v in row[0]) {
    h.notify(
      previous: counter,
      from6301: v == 1,
      publish: (n) {
        counter = n;
        writes.add([start.savedFlag, n]);
      },
    );
  }
  Future<void> read() async {
    final flag = start.savedFlag;
    await h.receive(
      issue: () {
        calls.add(flag);
        return true;
      },
      confirm: () async => throw StateError('unexpected'),
      plan: () => throw StateError('unexpected'),
      now: () => 0,
      manual: false,
    );
    check(!start.savedFlag, 'consumed');
  }

  await read();
  state.active = false;
  state.attached = true;
  await read();
  check(
    jsonEncode([writes, calls]) == jsonEncode(row.sublist(4)),
    'handoff mismatch',
  );
}

Future<void> main(List<String> args) async {
  for (final seq in [
    [0],
    [1],
    [0, 1],
    [1, 0],
    [1, 1],
    [0, 0],
  ]) {
    for (final active in [true, false]) {
      for (final attached in [true, false]) {
        await replay([
          seq,
          0,
          active,
          attached,
          [
            for (final e in seq.indexed) [e.$2 == 1, e.$1 + 1],
          ],
          [if (!active && attached) seq.last == 1, false],
        ]);
      }
    }
  }
  for (final mode in [
    'cancel',
    'detach',
    'epoch',
    'active',
    'decline',
    'finish',
  ]) {
    final t = FixtureClock();
    final a = make(t);
    final h = RunnerHandoff(a);
    final w = FixtureWake(t, h);
    final s = a.clock.results.runner;
    final b = await RunnerReplay.create(s, sid: 20);
    b.bindPnr(a.clock.pnrMessage);
    final base = DateTime.utc(2028, 2, 29, 9, 57, 59).microsecondsSinceEpoch;
    int now() => base + t.now * 1000;
    final plan = fixtureCalendar(
      quota: 'TATKAL',
      classCode: 'EA',
      journey: DateTime.utc(2028, 3, 1),
      delaySeconds: 10,
      nowMicros: now(),
    )!.plan;
    int delivered = 0, asked = 0;
    Future<void> deliver() async {
      h.notify(
        previous: delivered,
        from6301: false,
        publish: (v) => delivered = v,
      );
      await h.receive(
        issue: () => false,
        confirm: () async {
          asked++;
          return mode != 'decline';
        },
        plan: () => plan,
        now: now,
        manual: false,
      );
    }

    w.arm(const Duration(milliseconds: 500), deliver);
    w.arm(Duration(microseconds: plan.loginMicros! - now()), deliver);
    await t.advance(999);
    check(delivered == 0, 'replacement');
    if (mode == 'cancel') w.cancel();
    if (mode == 'detach') s.attached = false;
    if (mode == 'epoch') s.generation++;
    if (mode == 'active') s.active = true;
    await t.advance(1);
    final expected = mode == 'finish' || mode == 'decline' ? 1 : 0;
    check(delivered == expected && asked == expected, 'wake $mode');
    if (mode == 'finish') {
      check(s.active && a.targetMillis == plan.searchMicros! ~/ 1000, 'start');
      for (final m in [
        'train-list',
        'psgninput',
        'reviewbooking',
        'paymentoptions',
      ]) {
        await b.incoming(20, 'pageFinished', m);
      }
      check(s.stage == 5, 'payment marker');
      await t.advance(2000);
      check(
        s.stage == 6 && !s.active && a.clock.completion.status == 'SUCCESS',
        'completion',
      );
    }
    check(t.queue.isEmpty, 'leftover timer');
    await b.dispose();
  }
  print(
    'PASS 24 synthetic handoffs and 6 virtual wake scenarios including offline Gecko completion',
  );
  for (final accept in [false, true]) {
    final time = FixtureClock();
    final answer = Completer<String>();
    final clock = fixture(time, () => answer.future);
    final state = clock.results.runner;
    final browser = await RunnerReplay.create(state, sid: 20);
    await browser.incoming(20, 'pageFinished', 'paymentoptions');
    clock.armPoll();
    clock.lifecycle(resumed: true);
    final tick = time.advance(2000);
    check(
      clock.results.trace.any((e) => e.first == 'await'),
      'query in flight',
    );
    await browser.confirm(
      () async => accept,
      statusKind: 0,
      has4f: false,
      flag4b: false,
      flag47: false,
    );
    answer.complete('0000000001');
    await tick;
    await time.advance(240000);
    check(!state.active && time.queue.isEmpty, 'timer cleanup');
    check(
      accept
          ? clock.completion.status == ''
          : clock.completion.status == 'SUCCESS',
      'late response',
    );
    await browser.dispose();
  }
  print('PASS stop and decline with a poll already in flight');
  if (args.isNotEmpty) {
    final rows = jsonDecode(File(args.single).readAsStringSync()) as List;
    check(rows.length == 96, 'fixture size');
    for (final row in rows) {
      await replay(row);
    }
    print('PASS 96 ARM64 handoff projections');
  }
}
