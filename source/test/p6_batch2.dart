import 'dart:convert';
import 'dart:io';

import '../lib/gecko_bridge.dart';
import '../lib/gecko_controller.dart';

bool _same(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);

/// Replays all 522 ARM64-derived scenarios (1,974 steps) from the verified
/// P6 supplement fixture against the integrated [GeckoBrowserSession] /
/// [GeckoEngineRegistry] / [GeckoViewController] layer backed by the intact
/// [GeckoSessionClient] transport (R16319).
Future<void> main(List<String> args) async {
  final fixturePath = args.isNotEmpty
      ? args.first
      : 'test/fixtures/p6.json';
  final rows = jsonDecode(File(fixturePath).readAsStringSync()) as List;

  var scenarios = 0;
  var geckoRows = 0;
  var fallbackRows = 0;
  var totalSteps = 0;
  var incomingSteps = 0;
  var expectedCalls = 0;
  var descriptors = 0;

  for (final (idx, row) in rows.indexed) {
    final input = row[0] as List;
    final expectedTrace = row[1] as List;
    final expectedValues = row[2] as List;
    final expectedFlags = row[3] as List;

    final startId = input[0] as int;
    final fallback = input[1] as bool;
    final preInstalled = input[2] as bool;
    final steps = input[3] as List;

    Object? reply;
    int fault = 0;
    final registry = GeckoEngineRegistry(
      initialId: startId,
      handlerInstalled: preInstalled,
      invoke: (method, args) async {
        if (fault == 685) throw const MissingPluginFailure('fixture');
        if (fault == 686) throw const PlatformFailure('test', 'fixture');
        if (fault != 0) throw StateError('unexpected fault $fault');
        return reply;
      },
    );

    final session = await GeckoBrowserSession.create(registry, fallback: fallback);
    session.channels.add('demo');
    final view = GeckoViewController(session);

    for (final (n, rawStep) in steps.indexed) {
      final step = rawStep as List;
      final kind = step[0] as String;
      final want = expectedValues[n];
      reply = null;
      fault = 0;
      Object? got;

      switch (kind) {
        case 'bind':
          registry.bind();
        case 'incoming':
          incomingSteps++;
          got = registry.incoming(
            step[1] as String,
            step[2] as Map?,
            listen: step[3] as bool,
            matchesDecision: step[4] as bool,
          );
        case 'widget':
          if (view.build()) {
            final v = view.attach(step[1] as int, 'created', 'focus');
            view.focusCallbacks[v.viewId]!();
            view.surface('child');
            descriptors++;
          }
        case 'call':
          reply = step[3];
          fault = step[4] as int;
          got = await session.rawMessage(
            step[1] as String,
            extra: (step[2] as Map?)?.cast<String, Object?>(),
          );
        case 'action':
          reply = step[3];
          final region = step[1] as int;
          switch (region) {
            case 16318:
              got = await session.currentUrl(reply);
            case 16579:
              await session.frameMode(step[2] as String);
            case 16595:
              got = await session.readResult(step[2] as String, reply);
            case 16793:
              await session.sendOnly(step[2] as String);
            case 16794:
              await session.load(step[2] as Object);
            case 16801:
              await session.reload();
            case 16803:
              await session.goBack();
            default:
              throw StateError('unknown action region $region in row $idx');
          }
        case 'dispose':
          await session.dispose();
        default:
          throw StateError('unknown step $kind in row $idx');
      }

      if (!_same(got, want)) {
        throw StateError('value mismatch row=$idx step=$n ($kind): got=$got want=$want');
      }
      totalSteps++;
    }

    final gotFlags = [
      session.disposed,
      registry.sessions.containsKey(session.sid),
      registry.handlerInstalled,
      registry.nextId,
    ];
    if (!_same(registry.trace, expectedTrace)) {
      throw StateError('trace mismatch row=$idx:\ngot=${registry.trace}\nwant=$expectedTrace');
    }
    if (!_same(gotFlags, expectedFlags)) {
      throw StateError('flags mismatch row=$idx: got=$gotFlags want=$expectedFlags');
    }

    scenarios++;
    if (fallback) {
      fallbackRows++;
    } else {
      geckoRows++;
      expectedCalls += expectedTrace.where((e) => e[0] == 'call').length;
    }
  }

  // Verify controller dispose guard vs raw transport explicit dispose contract
  final guardTrace = <List<Object?>>[];
  final reg = GeckoEngineRegistry(
    initialId: 42,
    invoke: (m, a) async => true,
    trace: guardTrace,
  );
  final s = await GeckoBrowserSession.create(reg, fallback: false);
  await s.dispose();
  await s.dispose(); // controller guard: no second call
  final disposeCountAfterGuard =
      guardTrace.where((e) => e[0] == 'call' && e[2] == 'dispose').length;
  if (disposeCountAfterGuard != 1) {
    throw StateError('expected 1 guarded dispose, got $disposeCountAfterGuard');
  }
  await s.rawMessage('dispose'); // raw transport still allows explicit dispose
  final disposeCountAfterRaw =
      guardTrace.where((e) => e[0] == 'call' && e[2] == 'dispose').length;
  if (disposeCountAfterRaw != 2) {
    throw StateError('expected raw transport to permit explicit dispose, got $disposeCountAfterRaw');
  }

  // Verify R6259 numeric edge cases
  if (GeckoBrowserSession.asNumber('  123  ') != 123 ||
      GeckoBrowserSession.asNumber(' 3.5 ') != 3.5 ||
      GeckoBrowserSession.asNumber('abc') != null) {
    throw StateError('R6259 asNumber edge check failed');
  }

  print(
    'PASS $scenarios integrated P6 Batch 2 scenarios ($geckoRows Gecko, '
    '$fallbackRows fallback), $totalSteps steps ($incomingSteps incoming), '
    '$expectedCalls outgoing calls, $descriptors view descriptors, '
    'dispose-guard + raw-transport + R6259 checks OK',
  );
}
