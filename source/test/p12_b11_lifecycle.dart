import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../lib/gecko_bridge.dart';
import '../lib/gecko_controller.dart';
import '../lib/runner_browser.dart';
import '../lib/runner_lifecycle.dart';

void _expect(bool ok, String msg) {
  if (!ok) throw StateError('FAIL: $msg');
}

void _same(Object? a, Object? b, String msg) {
  if (jsonEncode(a) != jsonEncode(b)) {
    throw StateError('FAIL: $msg ($a != $b)');
  }
}

Future<void> main(List<String> args) async {
  var checks = 0;

  // 1. All 11 snapshot-local enum labels (CID 3801 record, CID 3842 phase).
  _expect(recordLabels.length == 6 && phaseLabels.length == 5, '11 enum labels');
  _same(recordLabels[14958], 'payment', 'PP[14958] payment');
  _same(phaseLabels[1114], 'active', 'PP[1114] active');
  checks += 3;

  // 2. Stop gate & projection for every enum, missing record (null), and unknown token (-1),
  //    across both has4f states and both has0f states (checking early vs late guard callback order).
  for (final int? pp in [...recordLabels.keys, null, -1]) {
    final kind = stopKind(pp);
    final isPayment = pp == 14958;
    _expect(kind == (pp == null ? 0 : (isPayment ? 2 : 1)), 'stopKind($pp)');
    for (final has4f in [false, true]) {
      // Attached (has0f = true)
      final normal = stopProjection(kind, has4f, false, false, true, 0);
      final expectsRecord = isPayment || has4f;
      _expect(normal.contains('R16581') == expectsRecord, 'record gate pp=$pp has4f=$has4f');
      _expect(normal.contains('R9:6871') && normal.last != 'guard', 'normal exit pp=$pp has4f=$has4f');
      // Detached (has0f = false): early guard before R9:6871 if payment or has4f&&!flag4b&&!flag47
      final guarded = stopProjection(kind, has4f, false, false, false, 0);
      _expect(guarded.last == 'guard', 'guard fires when detached pp=$pp has4f=$has4f');
      _expect(
        guarded.contains('R9:6871') == !expectsRecord,
        'callback order pp=$pp has4f=$has4f',
      );
      checks += 4;
    }
    checks += 1;
  }

  // 3. R3586 markTrace: writes [51, true] BEFORE checking owner (+0x1b).
  for (final phase in phaseLabels.keys) {
    for (final marked in [false, true]) {
      for (final hasOwner in [false, true]) {
        final tr = markTrace(phase, marked, hasOwner);
        if (phase != 1114 || marked) {
          _same(tr, [], 'R3586 noop phase=$phase marked=$marked');
        } else {
          _same(tr, [[51, true], hasOwner ? 1412 : 'guard'], 'R3586 active write-before-guard');
        }
        checks++;
      }
    }
  }

  // 4. R372 cleanupTrace: always clears [7, null] first; CID null/61/62 only; R334 gated by R349.
  for (final int? cid in [null, 60, 61, 62, 63, 95]) {
    for (final r349 in [false, true]) {
      for (final lazy in [false, true]) {
        final tr = cleanupTrace(cid, r349, lazy);
        _same(tr.first, [7, null], 'R372 always clears +7 first');
        final selected = cid == null || cid == 61 || cid == 62;
        _expect(tr.contains(349) == selected, 'R372 cid=$cid selection');
        _expect(tr.contains(342) == selected, 'R372 cid=$cid R342');
        _expect(tr.contains(334) == (selected && r349), 'R372 cid=$cid r349=$r349 R334');
        _expect(tr.contains('init') == (selected && lazy), 'R372 cid=$cid lazy=$lazy init');
        checks += 5;
      }
    }
  }

  // 5. R17532 DisposeTrace Smi boundaries & boxing.
  for (final entry in <(int, bool)>[
    (-1073741825, true),
    (-1073741824, false),
    (-1, false),
    (0, false),
    (71, false),
    (1073741823, false),
    (1073741824, true),
    (4294967297, true),
  ]) {
    final model = DisposeTrace();
    final first = model.run(entry.$1, false, true);
    _same(first, [[27, true], 'init', ['remove', entry.$1.toString(), entry.$2], 'dispose'], 'R17532 sid=${entry.$1}');
    _same(model.run(entry.$1, false, true), [], 'R17532 repeat noop sid=${entry.$1}');
    checks += 2;
  }

  // 6. Existing B10 GeckoBrowserSession controller: delayed reply, reentrancy, failure, and healthy peer survival.
  {
    final calls = <(String, Object?)>[];
    final disposeWait = Completer<bool>();
    final reg = GeckoEngineRegistry(
      initialId: 700,
      invoke: (method, params) async {
        calls.add((method, params['sid']));
        if (method == 'dispose' && params['sid'] == 700) {
          return disposeWait.future;
        }
        return true;
      },
    );
    final s1 = await GeckoBrowserSession.create(reg, fallback: false);
    final s2 = await GeckoBrowserSession.create(reg, fallback: false);
    _expect(reg.sessions.containsKey(700) && reg.sessions.containsKey(701), 'both sessions registered');

    // Start disposing s1 with delayed transport reply.
    final firstDispose = s1.dispose();
    _expect(s1.disposed && !reg.sessions.containsKey(700), 's1 marked disposed and removed before await');
    _expect(!s2.disposed && reg.sessions.containsKey(701), 's2 untouched while s1 disposes');

    // Reentrant repeated dispose completes immediately without second transport call.
    await s1.dispose().timeout(const Duration(seconds: 1));
    disposeWait.complete(true);
    await firstDispose;
    await s1.dispose();

    final s1Disposes = calls.where((c) => c.$1 == 'dispose' && c.$2 == 700).length;
    _expect(s1Disposes == 1, 's1 sent dispose exactly once despite reentrancy');

    // Healthy s2 continues operating normally.
    await s2.reload();
    _expect(
      calls.any((c) => c.$1 == 'reload' && c.$2 == 701),
      'healthy s2 still routes reload after s1 disposal',
    );
    await s2.dispose();
    checks += 6;
  }

  // 7. Disposal failure resilience: PlatformFailure during dispose does not leak session or affect peer.
  {
    final reg = GeckoEngineRegistry(
      initialId: 800,
      invoke: (method, params) async {
        if (method == 'dispose' && params['sid'] == 800) {
          throw PlatformFailure('ERR', 'synthetic dispose error');
        }
        return true;
      },
    );
    final bad = await GeckoBrowserSession.create(reg, fallback: false);
    final good = await GeckoBrowserSession.create(reg, fallback: false);
    await bad.dispose();
    _expect(bad.disposed && !reg.sessions.containsKey(800), 'failed dispose still marks disposed & removes sid');
    _expect(
      reg.trace.any((e) =>
          e[0] == 'diagnostic' &&
          e[1] == 'WEBVIEW: engine dispose failed: synthetic dispose error'),
      'dispose PlatformFailure logged verbatim',
    );
    // Stale repeated dispose does not disturb healthy peer session.
    await bad.dispose();
    _expect(!good.disposed && reg.sessions.containsKey(801), 'stale dispose leaves healthy peer intact');
    await good.dispose();
    checks += 3;
  }

  // 8. Optional private differential replay against supplied cases.json.
  var replayCount = 0;
  if (args.isNotEmpty) {
    final data = jsonDecode(File(args.first).readAsStringSync()) as List;
    _same(data.map((r) => (r as dynamic).length).toList(), [11, 20, 20, 32, 7], 'cases.json shape');
    for (final e in {...recordLabels, ...phaseLabels}.entries) {
      _same((data[0] as Map)[e.key.toString()], e.value, 'enum ${e.key}');
    }
    for (final r in data[1] as List) {
      _same(markTrace(r[0] as int, r[1] == 1, r[2] == 1), r[3], 'R3586 replay $r');
    }
    for (final r in data[2] as List) {
      _same(cleanupTrace(r[0] == 0 ? null : r[0] as int, r[1] == 1, r[2] == 1), r[3], 'R372 replay $r');
    }
    for (final r in data[4] as List) {
      final k = stopKind(r[0] as int);
      _same(k == 2, r[1], 'gate $r');
      _same(stopProjection(k, false, false, false, true, 0).contains('R16581'), r[1], 'gate proj $r');
    }
    for (final r in data[3] as List) {
      final sid = int.parse(r[0] as String);
      final fb = r[1] == 1;
      final lz = r[2] == 1;
      final m = DisposeTrace();
      _same(m.run(sid, fb, lz), r[3], 'dispose 1st $r');
      _same(m.run(sid, fb, lz), r[4], 'dispose 2nd $r');
    }
    replayCount = 11 + 20 + 20 + 32 + 7;
  }

  print(
    'PASS $checks synthetic P12-B11 lifecycle checks'
    '${replayCount > 0 ? ' + $replayCount private replay entries (11 labels, 20 marker, 20 cleanup, 32 dispose, 7 gates)' : ''}',
  );
}
