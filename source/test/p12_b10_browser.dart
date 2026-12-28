import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import '../lib/gecko_bridge.dart';
import '../lib/gecko_controller.dart';
import '../lib/runner_browser.dart';

class _TraceMap extends MapBase<int, Object?> {
  final data = <int, Object?>{};
  final events = <Object>[];

  @override
  Object? operator [](Object? key) => data[key];

  @override
  void operator []=(int k, Object? v) {
    events.add(['write', k, v is int ? v.toString() : v]);
    data[k] = v;
  }

  @override
  Iterable<int> get keys => data.keys;

  @override
  void clear() => data.clear();

  @override
  Object? remove(Object? key) => data.remove(key);
}

class _LocalAdapter implements BrowserControls {
  _LocalAdapter(this.session, this.trace);
  final GeckoBrowserSession session;
  final _TraceMap trace;

  @override
  Future<void> frameMode(String mode) => session.frameMode(mode);

  @override
  Future<void> reload() => _route('reload', session.reload);

  @override
  Future<void> goBack() => _route('goBack', session.goBack);

  Future<void> _route(String name, Future<void> Function() fn) async {
    final before = session.trace.length;
    await fn();
    if (session.fallback) {
      final event = session.trace[before];
      if (event[0] != 'fallback' || event[1] != name) {
        throw StateError('fallback mismatch for $name: $event');
      }
      trace.events.add(['fallback', name]);
    }
  }
}

void _expect(bool cond, String msg) {
  if (!cond) throw StateError('FAIL: $msg');
}

void _same(Object? a, Object? b, String msg) {
  if (jsonEncode(a) != jsonEncode(b)) {
    throw StateError('FAIL: $msg ($a != $b)');
  }
}

Future<void> main(List<String> args) async {
  var checks = 0;

  // 1. Early guard before reset (statusKind == 2 or has4f && !flag4b && !flag47, with has0f == false).
  final earlyExisting = stopProjection(2, false, true, true, false, 0);
  _expect(
    earlyExisting.last == 'guard' && !earlyExisting.contains('R9:6871'),
    'early guard on PP[14958] (statusKind=2) skips R9:6871',
  );
  final earlyPending = stopProjection(1, true, false, false, false, 0);
  _expect(
    earlyPending.last == 'guard' && !earlyPending.contains('R9:6871'),
    'early guard on PAYMENT_PENDING path skips R9:6871',
  );
  checks += 2;

  // 2. Late guard after reset at R9 (has0f == false without early trigger).
  final lateGuard = stopProjection(0, false, false, false, false, 0);
  _expect(
    lateGuard.contains('R9:6871') && lateGuard.last == 'guard',
    'late guard runs R9:6871 then stops at guard',
  );
  final lateGuardWithOther = stopProjection(1, true, true, false, false, 31);
  _expect(
    lateGuardWithOther.contains('R16594') &&
        lateGuardWithOther.contains('R9:6871') &&
        lateGuardWithOther.last == 'guard' &&
        !lateGuardWithOther.any((e) => e is List && e[0] == 'record'),
    'statusKind=1 with flag4b=true skips record, calls R16594, runs R9:6871, guards',
  );
  checks += 2;

  // 3. PP[14958] ('existing') vs other ('PAYMENT_PENDING') vs absent (no record).
  final recExisting = stopProjection(2, true, false, false, true, 0);
  final recPending = stopProjection(1, true, false, false, true, 0);
  final recAbsent = stopProjection(0, false, false, false, true, 0);
  _expect(
    jsonEncode(recExisting).contains('["record","existing"]') &&
        recExisting.contains('R16581'),
    'statusKind=2 records existing',
  );
  _expect(
    jsonEncode(recPending).contains('["record","PAYMENT_PENDING"]') &&
        recPending.contains('R16581'),
    'statusKind=1 with has4f && !flag4b && !flag47 records PAYMENT_PENDING',
  );
  _expect(
    !recAbsent.any((e) => e is List && e[0] == 'record'),
    'statusKind=0 without has4f skips record',
  );
  checks += 3;

  // 4. Reset timing before completion of frameMode Future + unrelated slot preservation.
  {
    final t = _TraceMap();
    t.data.addAll({0x33: 10, 0x47: 'keep_wv', 0x13: 'keep_session', 999: 'untouched'});
    final pending = Completer<bool>();
    final reg = GeckoEngineRegistry(
      initialId: 731,
      invoke: (method, params) async {
        if (method == 'create' || method == 'dispose') return true;
        t.events.add(['gecko', method]);
        return pending.future;
      },
    );
    final session = await GeckoBrowserSession.create(reg, fallback: false);
    final fut = runnerControl(6871, _LocalAdapter(session, t), t);
    // Slots must be mutated synchronously before pending.future completes.
    _same(t[0x1f], false, '0x1f reset before await');
    _same(t[0x43], false, '0x43 reset before await');
    for (final off in [0x23, 0x27, 0x9f, 0xbf]) {
      _same(t[off], '', '0x${off.toRadixString(16)} cleared before await');
    }
    _same(t[0xb3], null, '0xb3 cleared before await');
    _same(t[0x6f], null, '0x6f cleared before await');
    _same(t[0x5f], -1, '0x5f set to -1 before await');
    _same(t[0x33], 11, '0x33 incremented before await');
    _same(t[0x47], 'keep_wv', 'unrelated 0x47 preserved');
    _same(t[0x13], 'keep_session', 'unrelated 0x13 preserved');
    _same(t[999], 'untouched', 'unrelated 999 preserved');
    pending.complete(true);
    await fut;
    await session.dispose();
    checks += 12;
  }

  // 5. No reset or slot writes for goBack (R6878) and reload (R6875).
  for (final region in [6875, 6878]) {
    final t = _TraceMap();
    t.data.addAll({0x33: 5, 0x5f: 9, 0x47: 'keep'});
    final reg = GeckoEngineRegistry(
      initialId: 400,
      invoke: (method, params) async {
        if (method == 'frameMode') throw StateError('unexpected frameMode');
        return true;
      },
    );
    final session = await GeckoBrowserSession.create(reg, fallback: false);
    await runnerControl(region, _LocalAdapter(session, t), t);
    _expect(
      !t.events.any((e) => e is List && e[0] == 'write'),
      'R$region performs zero slot writes',
    );
    _same(t[0x33], 5, 'R$region preserves 0x33');
    _same(t[0x5f], 9, 'R$region preserves 0x5f');
    _same(t[0x47], 'keep', 'R$region preserves 0x47');
    await session.dispose();
    checks += 4;
  }

  // 6. Unsupported region throws UnsupportedError.
  var threwUnsupported = false;
  try {
    runnerControl(9999, null, {});
  } on UnsupportedError {
    threwUnsupported = true;
  }
  _expect(threwUnsupported, 'unsupported region throws UnsupportedError');
  checks += 1;

  // 7. sid and viewId independence across two concurrent sessions.
  {
    final seenSids = <String, List<Object?>>{};
    final reg = GeckoEngineRegistry(
      initialId: 101,
      invoke: (method, params) async {
        (seenSids[method] ??= <Object?>[]).add(params['sid']);
        return true;
      },
    );
    final s1 = await GeckoBrowserSession.create(reg, fallback: false);
    final s2 = await GeckoBrowserSession.create(reg, fallback: false);
    final v1 = GeckoViewController(s1).attach(9001, 'listenerA', 'focusA');
    final v2 = GeckoViewController(s2).attach(9002, 'listenerB', 'focusB');
    _expect(s1.sid == 101 && s2.sid == 102, 'distinct sids');
    _expect(v1.viewId == 9001 && v2.viewId == 9002, 'distinct viewIds');
    _expect(
      v1.creationParams['sid'] == 101 && v2.creationParams['sid'] == 102,
      'view creationParams bind distinct sid without mixing viewId',
    );
    await runnerControl(6875, _LocalAdapter(s1, _TraceMap()), _TraceMap());
    await runnerControl(6878, _LocalAdapter(s2, _TraceMap()), _TraceMap());
    _same(seenSids['reload'], [101], 'reload routed only to sid 101');
    _same(seenSids['goBack'], [102], 'goBack routed only to sid 102');
    await s1.dispose();
    await s2.dispose();
    checks += 5;
  }

  // 8. Disposed session handling (R16319 short-circuits to null without invoking channel).
  {
    final postDisposeCalls = <String>[];
    var disposedYet = false;
    final reg = GeckoEngineRegistry(
      initialId: 500,
      invoke: (method, params) async {
        if (disposedYet) postDisposeCalls.add(method);
        return true;
      },
    );
    final s = await GeckoBrowserSession.create(reg, fallback: false);
    await s.dispose();
    disposedYet = true;
    for (final region in [6871, 6875, 6878]) {
      final t = _TraceMap();
      t.data.addAll({0x33: 1, 0x47: 'keep'});
      await runnerControl(region, _LocalAdapter(s, t), t);
      _expect(postDisposeCalls.isEmpty, 'disposed session sends no channel call for R$region');
      _same(t[0x47], 'keep', 'disposed R$region keeps unrelated slot');
      if (region == 6871) {
        _same(t[0x5f], -1, 'disposed R6871 still resets 0x5f synchronously');
        _same(t[0x33], 2, 'disposed R6871 still increments 0x33');
      } else {
        _same(t[0x33], 1, 'disposed R$region does not mutate 0x33');
      }
    }
    checks += 3;
  }

  // 9. MissingPluginFailure and PlatformFailure tested separately (R16319 contract).
  {
    for (final region in [6871, 6875, 6878]) {
      final expectedMethod = switch (region) {
        6871 => 'frameMode',
        6875 => 'reload',
        _ => 'goBack',
      };
      // 9a. MissingPluginFailure swallowed cleanly.
      {
        final t = _TraceMap();
        t.data.addAll({0x33: 3, 0x47: 'safe'});
        final reg = GeckoEngineRegistry(
          initialId: 600,
          invoke: (method, params) async {
            if (method == 'create' || method == 'dispose') return true;
            throw MissingPluginFailure('missing: $method');
          },
        );
        final s = await GeckoBrowserSession.create(reg, fallback: false);
        await runnerControl(region, _LocalAdapter(s, t), t);
        _same(t[0x47], 'safe', 'unrelated slot intact after MissingPluginFailure R$region');
        await s.dispose();
      }
      // 9b. PlatformFailure swallowed and logged via registry diagnostic trace.
      {
        final t = _TraceMap();
        t.data.addAll({0x33: 3, 0x47: 'safe'});
        final reg = GeckoEngineRegistry(
          initialId: 601,
          invoke: (method, params) async {
            if (method == 'create' || method == 'dispose') return true;
            throw PlatformFailure('ERR', 'synthetic $method failure');
          },
        );
        final session = await GeckoBrowserSession.create(reg, fallback: false);
        await runnerControl(region, _LocalAdapter(session, t), t);
        _same(t[0x47], 'safe', 'unrelated slot intact after PlatformFailure R$region');
        final expectedMsg =
            'WEBVIEW: engine $expectedMethod failed: synthetic $expectedMethod failure';
        _expect(
          session.trace.any((e) => e[0] == 'diagnostic' && e[1] == expectedMsg),
          'PlatformFailure logged verbatim for R$region: ${session.trace}',
        );
        await session.dispose();
      }
      checks += 2;
    }
  }

  // 10. Full 3-session-mode cross (4,608 cases) verifying exact 1,536 overlap with rotated matrix.
  var crossedTotal = 0;
  var crossedOverlap = 0;
  for (var status = 0; status < 3; status++) {
    for (var has4f = 0; has4f < 2; has4f++) {
      for (var flag4b = 0; flag4b < 2; flag4b++) {
        for (var flag47 = 0; flag47 < 2; flag47++) {
          for (var has0f = 0; has0f < 2; has0f++) {
            for (var mask = 0; mask < 32; mask++) {
              final proj = stopProjection(
                status,
                has4f == 1,
                flag4b == 1,
                flag47 == 1,
                has0f == 1,
                mask,
              );
              final hasReset = proj.contains('R9:6871');
              for (var mode = 0; mode < 3; mode++) {
                crossedTotal++;
                if (mode == mask % 3) crossedOverlap++;
                if (!hasReset) continue;
                final t = _TraceMap();
                t.data[51] = mask;
                final reg = GeckoEngineRegistry(
                  invoke: (m, a) async {
                    if (m == 'frameMode') t.events.add(['gecko', m]);
                    return true;
                  },
                );
                final session = mode == 0
                    ? null
                    : await GeckoBrowserSession.create(reg, fallback: mode == 2);
                await runnerControl(
                  6871,
                  session == null ? null : _LocalAdapter(session, t),
                  t,
                );
                final geckoCount = t.events
                    .where((e) => e is List && e[0] == 'gecko')
                    .length;
                _expect(
                  geckoCount == (mode == 1 ? 1 : 0),
                  'crossed mode=$mode gecko count',
                );
                _expect(t[51] == mask + 1, 'crossed mode=$mode counter');
                await session?.dispose();
              }
            }
          }
        }
      }
    }
  }
  _expect(crossedTotal == 4608 && crossedOverlap == 1536, 'crossed matrix counts');
  checks += 1;

  // 11. Optional private differential replay against supplied cases.json (1,536 + 21).
  var replayStops = 0;
  var replayNormal = 0;
  var replayEarly = 0;
  var replayLate = 0;
  var replayControls = 0;
  if (args.isNotEmpty) {
    final rows = jsonDecode(File(args.first).readAsStringSync()) as List;
    final seen = <String>{};
    for (final row in rows[0] as List) {
      final p = row[0] as List;
      _expect(seen.add(jsonEncode(p)), 'duplicate stop case');
      final projected = stopProjection(
        p[0] as int,
        p[1] == 1,
        p[2] == 1,
        p[3] == 1,
        p[4] == 1,
        p[5] as int,
      );
      final idx = projected.indexOf('R9:6871');
      if (idx >= 0) {
        final t = _TraceMap();
        t.data[51] = p[5] as int;
        final reg = GeckoEngineRegistry(
          invoke: (m, a) async {
            if (m == 'frameMode') {
              _same(a['mode'], '', 'frameMode empty string');
              t.events.add(['gecko', m]);
            } else if (m != 'create' && m != 'dispose') {
              throw StateError('unexpected method $m');
            }
            return true;
          },
        );
        final mode = (p[5] as int) % 3;
        final session = mode == 0
            ? null
            : await GeckoBrowserSession.create(reg, fallback: mode == 2);
        await runnerControl(
          6871,
          session == null ? null : _LocalAdapter(session, t),
          t,
        );
        projected.insertAll(idx + 1, t.events);
        await session?.dispose();
      }
      _same(projected, row[1], 'stop replay mismatch $p');
      if (projected.isNotEmpty && projected.last == 'guard') {
        if (idx >= 0) {
          replayLate++;
        } else {
          replayEarly++;
        }
      } else {
        replayNormal++;
      }
      replayStops++;
    }
    _expect(
      replayStops == 1536 &&
          replayNormal == 768 &&
          replayEarly == 320 &&
          replayLate == 448,
      'stop matrix counts mismatch',
    );
    seen.clear();
    for (final row in rows[1] as List) {
      final int region = row[0] as int;
      final String mode = row[1] as String;
      _expect(
        seen.add(jsonEncode(row.sublist(0, 3))),
        'duplicate control case',
      );
      final t = _TraceMap();
      t.data.addAll({51: int.parse(row[2] as String), 71: 'keep', 19: 'session'});
      final pending = Completer<bool>();
      final reg = GeckoEngineRegistry(
        initialId: 731,
        invoke: (name, params) async {
          if (params['sid'] != 731) throw StateError('wrong sid');
          if (name == 'create' || name == 'dispose') return true;
          t.events.add(['gecko', name]);
          return pending.future;
        },
      );
      final session = mode == 'absent'
          ? null
          : await GeckoBrowserSession.create(reg, fallback: mode == 'fallback');
      final result = runnerControl(
        region,
        session == null ? null : _LocalAdapter(session, t),
        t,
      );
      if (region == 6871) {
        _same(t[95], -1, '0x5f reset');
        _same(t[51], int.parse(row[2] as String) + 1, '0x33 incremented');
      }
      pending.complete(true);
      await result;
      _same(t.events, row[3], 'control replay mismatch');
      _same(t[71], 'keep', 'keep slot 71');
      _same(t[19], 'session', 'keep slot 19');
      await session?.dispose();
      replayControls++;
    }
    _expect(replayControls == 21, '21 control cases');
  }

  print(
    'PASS $checks synthetic P12-B10 runner/browser checks (crossed=$crossedTotal, overlap=$crossedOverlap)'
    '${replayStops > 0 ? ' + $replayStops stop ($replayNormal normal, $replayEarly early, $replayLate late) & $replayControls controls' : ''}',
  );
}
