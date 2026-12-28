import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../lib/gecko_controller.dart';
import '../lib/runner_exit.dart';
import '../lib/runner_prompt.dart';

void _check(bool ok, Object info) {
  if (!ok) throw StateError('FAIL: $info');
}

void _same(Object? a, Object? b, [String msg = '']) {
  _check(jsonEncode(a) == jsonEncode(b), '$msg $a vs $b'.trim());
}

Future<void> main(List<String> args) async {
  var synthChecks = 0;

  // 1. Standalone labels & message checks (R6872, CID 2351 field 12, PP[14975/14976]).
  _same(
    [RunnerStopPrompt.title, ...RunnerStopPrompt.actions],
    ['Stop the booking?', 'Keep going', 'Stop'],
    'labels',
  );
  _same(
    const RunnerStopPrompt(false).message,
    'The agent stops and the page stays open.',
    'flag43=false message',
  );
  _same(
    const RunnerStopPrompt(true).message,
    'The payment has started. If you stop now, check IRCTC → My Transactions for the ticket.',
    'flag43=true message',
  );
  synthChecks += 3;

  // 2. Button press validation (R6874=0->false, R6873=1->true, invalid index throws).
  for (final bad in [-1, 2]) {
    var threw = false;
    try {
      const RunnerStopPrompt(false).press(bad, (_) {});
    } on RangeError {
      threw = true;
    }
    _check(threw, 'invalid action index $bad throws RangeError');
    synthChecks++;
  }

  // 3. Delayed decline after a separate accepted prompt (no cross-prompt leakage).
  {
    var stops = 0;
    final acceptReply = Completer<bool>();
    final acceptFuture = exitTrace(true, () => acceptReply.future, () => stops++);
    final declineReply = Completer<bool>();
    final declineFuture = exitTrace(true, () => declineReply.future, () => stops++);

    // Accept the first prompt (flag43=true, Stop=1).
    const RunnerStopPrompt(true).press(1, acceptReply.complete);
    final acceptedEvents = await acceptFuture;
    _check(acceptedEvents.contains('stop') && stops == 1, 'first prompt stops once');

    // Now decline the delayed second prompt (flag43=false, Keep going=0).
    const RunnerStopPrompt(false).press(0, declineReply.complete);
    final declinedEvents = await declineFuture;
    _check(!declinedEvents.contains('stop') && stops == 1, 'delayed decline does not stop');
    synthChecks += 2;
  }

  // 4. Absent session (null) returns null without throwing.
  {
    const absent = RunnerBrowserControls(null);
    _check(absent.reload() == null && absent.goBack() == null, 'absent session returns null');
    synthChecks++;
  }

  // 5. Fallback priority even when raw client disposed bit is true.
  {
    final calls = <String>[];
    final reg = GeckoEngineRegistry(
      initialId: 301,
      invoke: (m, a) async {
        calls.add(m);
        return null;
      },
    );
    final fb = await GeckoBrowserSession.create(reg, fallback: true);
    fb.client.disposed = true;
    reg.trace.clear();
    final ctrl = RunnerBrowserControls(fb);
    await ctrl.reload();
    await ctrl.goBack();
    _check(calls.isEmpty, 'fallbackDisposed sends zero channel calls');
    _same(
      reg.trace,
      [
        ['fallback', 'reload', null],
        ['fallback', 'goBack', null],
      ],
      'fallback runs despite raw client disposed bit',
    );
    synthChecks += 2;
  }

  // 6. Independent peer sessions & disposed suppression.
  {
    final routed = <List<Object?>>[];
    final reg = GeckoEngineRegistry(
      initialId: 401,
      invoke: (m, a) async {
        if (m == 'create' || m == 'dispose') return true;
        routed.add([m, a['sid']]);
        return true;
      },
    );
    final p1 = await GeckoBrowserSession.create(reg, fallback: false);
    final p2 = await GeckoBrowserSession.create(reg, fallback: false);
    final c1 = RunnerBrowserControls(p1);
    final c2 = RunnerBrowserControls(p2);
    // Dispose p1 via controller; p2 remains healthy.
    await p1.dispose();
    await c1.reload();
    await c1.goBack();
    await c2.reload();
    await c2.goBack();
    _same(
      routed,
      [
        ['reload', 402],
        ['goBack', 402],
      ],
      'peer p2 unaffected by p1 disposal',
    );
    await p2.dispose();
    synthChecks += 1;
  }

  // 7. Optional private differential replay against supplied cases.json (4 + 30 = 34).
  var replaySummary = '';
  if (args.isNotEmpty) {
    final data = jsonDecode(File(args.single).readAsStringSync()) as Map;
    _same(
      [RunnerStopPrompt.title, ...RunnerStopPrompt.actions],
      data['labels'],
      'replay labels',
    );
    final ids = <String>{};
    for (final r in data['buttons'] as List) {
      final prompt = RunnerStopPrompt(r[0] as bool);
      _same(prompt.message, r[2], 'replay message');
      final reply = Completer<bool>();
      var stops = 0;
      final pending = exitTrace(true, () => reply.future, () => stops++);
      _same(stops, 0);
      prompt.press(r[1] as int, reply.complete);
      _same(await reply.future, r[3]);
      final events = await pending;
      _same(events.contains('stop'), r[3]);
      _same(stops, (r[3] as bool) ? 1 : 0);
      ids.add('button ${r[0]} ${r[1]}');
    }
    _same(ids.length, 4, '4 button paths');
    var sent = 0;
    for (final r in data['browser'] as List) {
      final String name = r[0] as String;
      final String mode = r[1] as String;
      final int sid = r[2] as int;
      final calls = <Object>[];
      final barrier = Completer<void>();
      final engine = GeckoEngineRegistry(
        initialId: sid,
        invoke: (method, map) async {
          if (method == 'create') return null;
          calls.add([method, map]);
          await barrier.future;
          return null;
        },
      );
      final session = mode == 'missing'
          ? null
          : await GeckoBrowserSession.create(
              engine,
              fallback: mode.startsWith('fallback'),
            );
      session?.client.disposed = mode == 'disposed' || mode == 'fallbackDisposed';
      engine.trace.clear();
      final controls = RunnerBrowserControls(session);
      final result = switch (name) {
        'reload' => controls.reload(),
        'goBack' => controls.goBack(),
        _ => throw FormatException(name),
      };
      _same(result == null, mode == 'missing', 'missing nullability');
      final forward = (r[3] as List).contains('channel');
      var done = false;
      final pending = result?.then((_) => done = true);
      await Future<void>.value();
      if (forward) _same(done, false, 'barrier held');
      barrier.complete();
      await pending;
      _same(
        calls,
        forward
            ? [
                [
                  name,
                  {'sid': sid},
                ],
              ]
            : <Object>[],
        'calls $r',
      );
      _same(
        engine.trace,
        forward
            ? [
                [
                  'call',
                  'tatkalpro/gecko',
                  name,
                  {'sid': sid},
                ],
              ]
            : (r[3] as List).contains('fallback')
                ? [
                    ['fallback', name, null],
                  ]
                : <Object>[],
        'trace $r',
      );
      sent += calls.length;
      ids.add('$name $mode $sid');
    }
    _same(ids.length, 34, '34 total cases');
    _same(sent, 12, '12 channel entries');
    replaySummary = ' + 4 button paths and 30 browser controls ($sent channel entries)';
  }

  print('PASS $synthChecks synthetic P12-B13 prompt/browser checks$replaySummary');
}
