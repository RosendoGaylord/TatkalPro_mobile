import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../lib/runner_events.dart';

void eq(Object? actual, Object? expected) {
  if (jsonEncode(actual) != jsonEncode(expected))
    throw StateError('$actual != $expected');
}

RunnerEvents setup(bool active, bool attached, int stage) => RunnerEvents(
  active: active,
  attached: attached,
  stage: stage,
  site: 'NEW',
  generation: 73,
);
Future<void> replay(String file) async {
  final data = jsonDecode(File(file).readAsStringSync()) as Map;
  final List guards = data.remove('guards');
  eq(guards.length, 40);
  eq(guards.map((r) => jsonEncode(r[0])).toSet().length, 40);
  for (final row in guards) {
    final r = row[0];
    final s = setup(r[1], true, 0)..flagA3 = r[2];
    final gates = ContinuationGates(s, oldLogin: r[2], search: r[2]);
    await gates.enter(r[0], r[3], () async {
      if (r[4] == 'stop') s.active = false;
      if (r[4] == 'replace') s.generation++;
    });
    eq([gates.latched(r[0]), s.stage, s.effects], row[1]);
  }
  final counts = {
    'signals': 160,
    'steps': 140,
    'ticks': 24,
    'retry': 12,
    'pages': 88,
  };
  eq(data.length, counts.length);
  for (final key in counts.keys) {
    final rows = data[key] as List;
    eq(rows.length, counts[key]);
    eq(rows.map((r) => jsonEncode(r[0])).toSet().length, rows.length);
    for (final row in rows) {
      final r = row[0];
      final RunnerEvents s;
      switch (key) {
        case 'signals':
          s = setup(r[1], r[2], r[4])
            ..site = r[3]
            ..retryLatched = r[5]
            ..hasTimer = r[6]
            ..hasTarget = r[7];
          s.status(r[0], parsed: r[8], allowed: r[9]);
        case 'steps':
          s = setup(true, r[0], r[1]);
          s.advance(r[2]);
        case 'ticks':
          s = setup(r[0], r[1], 0)..hasTimer = r[2];
          s.tick(r[3]);
        case 'retry':
          s = setup(r[0], true, 0)..retryLatched = r[1];
          s.retry(r[2]);
        case 'pages':
          s = setup(r[2], r[3], r[4]);
          s.page(r[0] == 9223, r[1]);
        default:
          throw StateError(key);
      }
      eq([
        s.stage,
        s.retryLatched,
        s.flagA3,
        s.scheduled,
        s.effects,
        if (key == 'pages') s.loading,
      ], row[1]);
    }
  }
  print('PASS 464 ARM64 projections including 88 page and 160 status cases');
}

Future<void> main(List<String> args) async {
  if (args.isNotEmpty) await replay(args.single);
  await localChannel();
  final gateState = setup(true, true, 0)..flagA3 = false;
  final gates = ContinuationGates(gateState);
  final pause = Completer<void>();
  final work = gates.enter(16783, 73, () => pause.future);
  await gates.enter(16783, 73, () {
    throw StateError("repeat");
  });
  gateState.generation++;
  pause.complete();
  await work;
  eq(gateState.effects, ['mark', 6278, 16785, 'await', 'return', 'return']);
  final s = setup(true, true, 0);
  final b = await RunnerReplay.create(s, sid: 20);
  Future<void> status(String tag) => b.incoming(20, 'channel', 'SIGNAL:$tag');
  await b.incoming(21, 'channel', 'SIGNAL:LOGIN_SUCCESS');
  await b.incoming(20, 'channel', 'SIGNAL:LOGIN_SUCCESS', channel: 'other');
  eq(s.effects, []);
  await status('LOGIN_SUCCESS');
  eq(s.effects, ['mark', 16783]);
  s.hasTarget = true;
  await status('WAITING_OPEN');
  eq(s.scheduled, true);
  s.tick(0);
  eq(s.effects.last, 'text');
  s.tick(-1);
  eq(s.effects.last, 'open');
  await status('SEARCH_RESULTS_LOADED');
  eq(s.stage, 2);
  for (final e in {
    'psgninput': 3,
    'reviewBooking': 4,
    'paymentoptions': 5,
    'train-list': 5,
  }.entries) {
    await b.incoming(20, 'pageStarted', e.key);
    eq(s.loading, true);
    await b.incoming(20, 'pageFinished', e.key);
    eq([s.stage, s.loading], [e.value, false]);
  }
  s.retry(72);
  eq(s.retryLatched, false);
  await status('RELOGIN');
  await status('RELOGIN');
  eq(s.effects.where((e) => e == 'notice').length, 1);
  await b.reload();
  await b.back();
  s.paymentStarted = true;
  Future<List<String>> ask(Future<Object?> Function() reply) => b.confirm(
    reply,
    statusKind: 2,
    has4f: true,
    flag4b: false,
    flag47: false,
  );
  final decline = Completer<bool>();
  s.effects.clear();
  final later = ask(() => decline.future);
  b.prompt.press(0, decline.complete);
  await later;
  eq(s.active, true);
  final yes = Completer<bool>();
  final stopping = ask(() => yes.future);
  eq(s.stage, 5);
  b.prompt.press(1, yes.complete);
  await stopping;
  eq(
    [s.active, s.stage, s.generation, s.paymentStarted],
    [false, -1, 74, false],
  );
  await status('LOGIN_SUCCESS');
  eq(s.effects, []);
  await b.reload();
  eq(b.methods, ['create', 'reload', 'goBack', 'frameMode', 'reload']);
  await b.dispose();
  await b.dispose();
  await b.incoming(20, 'pageStarted', 'fixture');
  eq(s.loading, false);
  eq(b.methods.last, 'dispose');
  eq(b.methods.length, 6);
  final old = setup(true, true, 0)..site = 'OLD';
  final peer = await RunnerReplay.create(old, sid: 21);
  await peer.incoming(21, 'channel', 'SIGNAL:LOGIN_SUCCESS');
  eq(old.effects, ['mark', 16790]);
  await peer.dispose();
  print(
    'PASS synthetic Gecko registry, OLD/NEW routing, timer, retry, pages, stop, reload and disposal',
  );
}

Future<void> localChannel() async {
  final seen = <String>[];
  final state = setup(true, true, 0);
  final replay = await RunnerReplay.create(
    state,
    sid: 14,
    labInvoke: (method, map) async {
      eq(map['sid'], 14);
      seen.add(method);
      if (method == 'fixture') eq(map['index'], 2);
      return true;
    },
  );
  await replay.fixture(2);
  for (final i in [-1, 4]) {
    try {
      await replay.fixture(i);
      throw StateError('index accepted');
    } on RangeError {
      /* expected */
    }
  }
  await replay.incoming(14, 'pageStarted', 'reviewBooking');
  await replay.incoming(14, 'pageFinished', 'reviewBooking');
  eq(state.stage, 4);
  await replay.back();
  await replay.reload();
  await replay.dispose();
  eq(seen, ['create', 'fixture', 'goBack', 'reload', 'dispose']);
}
