import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../lib/gecko_bridge.dart';
import '../lib/gecko_controller.dart';
import '../lib/runner_browser.dart';
import '../lib/runner_exit.dart';

void _check(bool ok, Object info) {
  if (!ok) throw StateError('FAIL: $info');
}

void _same(Object? a, Object? b, [String msg = '']) {
  _check(jsonEncode(a) == jsonEncode(b), '$msg $a != $b'.trim());
}

Future<void> main(List<String> args) async {
  var synthChecks = 0;

  // 1. Standalone synthetic R6869 -> R16800 exitTrace: guard vs canonical true only.
  {
    final answers = <Object?>[true, false, null, 1, Object()];
    for (final ans in answers) {
      final gate = Completer<Object?>();
      var reqs = 0;
      var stops = 0;
      final fut = exitTrace(
        true,
        () {
          reqs++;
          return gate.future;
        },
        () {
          stops++;
          final events = stopProjection(0, false, false, false, true, 0);
          _check(events.first == 'R9:6871' && events.contains('R3586'), events);
        },
      );
      await Future<void>.value();
      _check(reqs == 1 && stops == 0, 'awaiting $ans');
      gate.complete(ans);
      final out = await fut;
      final shouldStop = identical(ans, true);
      _same(
        out,
        ['closure6872', 'request', 'await', if (shouldStop) 'stop', 'return'],
        'exitTrace($ans)',
      );
      _check(stops == (shouldStop ? 1 : 0), 'stops for $ans');
      synthChecks++;
    }

    // Null target guard does NOT consume answer or call request/stop.
    var guardReqs = 0;
    var guardStops = 0;
    final guardOut = await exitTrace(
      false,
      () async {
        guardReqs++;
        return true;
      },
      () => guardStops++,
    );
    _same(guardOut, ['guard'], 'null guard');
    _check(guardReqs == 0 && guardStops == 0, 'guard skips request & stop');
    synthChecks += 1;

    // Repeated independent exitTrace calls do not leak state.
    final r1 = await exitTrace(true, () async => false, () => throw StateError('unexpected'));
    final r2 = await exitTrace(true, () async => true, () {});
    _same(r1, ['closure6872', 'request', 'await', 'return'], 'repeat 1');
    _same(r2, ['closure6872', 'request', 'await', 'stop', 'return'], 'repeat 2');
    synthChecks += 2;
  }

  // 2. Standalone synthetic R372 CleanupTrace: clears +7 first; Smi uses CID 61; R334 ignores R342.
  for (final cid in [60, 61, 62, 63]) {
    for (final cold in [false, true]) {
      for (final cmp in [false, true]) {
        final state = CleanupTrace(Object());
        var saw342 = false;
        final log = state.run(
          cold: cold,
          cid: cid,
          compareZero: () {
            _check(state.slot7 == null, 'slot7 cleared before compareZero');
            return cmp;
          },
          call342: () {
            saw342 = true;
            return !cmp; // deliberately opposite of R349 result
          },
        );
        _check(state.slot7 == null, 'slot7 always cleared cid=$cid');
        final eligible = cid == 61 || cid == 62;
        _check(saw342 == eligible, 'R342 called iff eligible');
        _same(
          log,
          eligible
              ? [if (cold) 'init', 'compare0', '342', if (cmp) '334']
              : <String>[],
          'CleanupTrace cid=$cid cold=$cold cmp=$cmp',
        );
        synthChecks++;
      }
    }
  }

  // 3. Standalone synthetic R16319 transportTrace: 31-bit signed Smi boxing & dispose rules.
  for (final sid in [-1073741825, -1073741824, 1073741823, 1073741824]) {
    final boxed = sid < -1073741824 || sid > 1073741823;
    _same(
      transportTrace(false, 'reload', sid, true),
      ['map', if (boxed) 'box', 'sid', 'extra', 'channel'],
      'active sid=$sid',
    );
    _same(
      transportTrace(true, 'reload', sid, false),
      ['eqDispose', 'return'],
      'disposed reload suppressed',
    );
    _same(
      transportTrace(true, 'dispose', sid, false),
      ['eqDispose', 'map', if (boxed) 'box', 'sid', 'channel'],
      'disposed raw dispose forwarded',
    );
    synthChecks += 3;
  }

  // 4. Extended Dart-only GeckoSessionClient checks (outside supplied fixtures).
  {
    // 4a. Delayed true, false, null replies & repeated independent calls.
    for (final reply in <Object?>[true, false, null]) {
      final gate = Completer<Object?>();
      final client = GeckoSessionClient(
        sid: 200,
        invoke: (m, a) => gate.future,
      );
      final p1 = client.call('reload');
      final p2 = client.call('goBack');
      gate.complete(reply);
      _check(await p1 == reply && await p2 == reply, 'delayed reply $reply');
      synthChecks++;
    }

    // 4b. Disposed vs active session with healthy peer + raw dispose semantics preserved.
    final sent = <(String, Object?)>[];
    final reg = GeckoEngineRegistry(
      initialId: 201,
      invoke: (m, a) async {
        sent.add((m, a['sid']));
        return true;
      },
    );
    final peerA = await GeckoBrowserSession.create(reg, fallback: false);
    final peerB = await GeckoBrowserSession.create(reg, fallback: false);
    await peerA.dispose();
    // Raw client.dispose() still forwards 'dispose' even when disposed == true (R16319).
    _check(await peerA.client.dispose() == true, 'raw dispose forwards');
    // Controller session.dispose() single-dispose guard ignores repeat calls.
    final before = sent.length;
    await peerA.dispose();
    _check(sent.length == before, 'controller single-dispose guard');
    // Suppressed non-dispose call on peerA does not affect healthy peerB.
    _check(await peerA.client.call('reload') == null, 'peerA reload suppressed');
    await peerB.reload();
    _check(sent.any((e) => e.$1 == 'reload' && e.$2 == 202), 'peerB healthy');
    await peerB.dispose();
    synthChecks += 4;

    // 4c. Synthetic extra.sid collision: R14644 writes 'sid' before R14048 addAll(extra).
    Map<String, Object?>? captured;
    final collider = GeckoSessionClient(
      sid: 300,
      invoke: (m, a) async {
        captured = a;
        return 'ok';
      },
    );
    await collider.call('frameMode', {'sid': 9999, 'mode': ''});
    _same(
      captured,
      {'sid': 9999, 'mode': ''},
      'Dart-only extra.sid collision matches addAll overwrite order',
    );
    synthChecks += 1;
  }

  // 5. Optional private differential replay against supplied cases.json (10 + 22 + 112).
  var replaySummary = '';
  if (args.isNotEmpty) {
    final data = jsonDecode(File(args.single).readAsStringSync()) as Map;
    final labels = <String, Object?>{
      'true': true,
      'false': false,
      'null': null,
      'one': 1,
      'other': Object(),
    };
    for (final entry in {'exit': 10, 'cleanup': 22, 'transport': 112}.entries) {
      final rows = data[entry.key] as List;
      _check(
        rows.length == entry.value &&
            rows
                    .map((r) => jsonEncode((r as List).sublist(0, r.length - 1)))
                    .toSet()
                    .length ==
                entry.value,
        'unique count ${entry.key}',
      );
    }
    for (final r in data['exit'] as List) {
      final gate = Completer<Object?>();
      var calls = 0;
      var stops = 0;
      final fut = exitTrace(
        r[0] as bool,
        () {
          calls++;
          return gate.future;
        },
        () {
          stops++;
          final events = stopProjection(0, false, false, false, true, 0);
          _check(events.first == 'R9:6871' && events.contains('R3586'), events);
        },
      );
      await Future<void>.value();
      _check(calls == ((r[0] as bool) ? 1 : 0) && stops == 0, r);
      gate.complete(labels[r[1]]);
      _same(await fut, r.last, 'exit replay $r');
      _check(stops == ((r.last as List).contains('stop') ? 1 : 0), r);
    }
    for (final r in data['cleanup'] as List) {
      final state = CleanupTrace(Object());
      final seen = <String>[];
      _same(
        state.run(
          cold: r[0] as bool,
          cid: r[1] as int,
          compareZero: () {
            _check(state.slot7 == null, r);
            seen.add('compare0');
            return r[2] == null ? r[3] as bool : r[2] == 0;
          },
          call342: () {
            seen.add('342');
            return !(r[3] as bool);
          },
        ),
        r.last,
        'cleanup replay $r',
      );
      _check(state.slot7 == null, r);
      _same(
        seen,
        (r.last as List).where((s) => s == 'compare0' || s == '342').toList(),
        'cleanup seen $r',
      );
    }
    var forwarded = 0;
    var suppressed = 0;
    for (final r in data['transport'] as List) {
      final bool disposed = r[0] as bool;
      final bool extra = r[3] as bool;
      final String method = r[1] as String;
      final int sid = r[2] as int;
      _same(transportTrace(disposed, method, sid, extra), r.last, 'transport $r');
      final gate = Completer<Object?>();
      var count = 0;
      final client = GeckoSessionClient(
        sid: sid,
        invoke: (name, map) async {
          count++;
          forwarded++;
          _check(name == method, r);
          _same(map, {'sid': sid, if (extra) 'mode': ''}, 'map $r');
          return gate.future;
        },
      )..disposed = disposed;
      final pending = client.call(method, extra ? <String, Object?>{'mode': ''} : null);
      final allowed = (r.last as List).contains('channel');
      if (!allowed) suppressed++;
      await Future<void>.value();
      _check(count == (allowed ? 1 : 0), r);
      gate.complete('ok');
      _check(
        await pending == (allowed ? 'ok' : null) && client.disposed == disposed,
        r,
      );
    }
    _check(forwarded == 70 && suppressed == 42, '70/42 split');
    replaySummary = ' + 10 exit, 22 cleanup, 112 transport ($forwarded forwarded, $suppressed suppressed)';
  }

  print('PASS $synthChecks synthetic P12-B12 exit/cleanup/transport checks$replaySummary');
}
