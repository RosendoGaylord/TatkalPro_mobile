import '../lib/gecko_controller.dart';
import '../lib/seats_screen_state.dart';

/// Offline verification for P7 Batch 1 `fUg` Live Seats screen controller
/// (R8789, R8851, R8850, R14712, R1247).
Future<void> main() async {
  var checks = 0;
  void expect(bool cond, String label) {
    if (!cond) throw StateError('FAIL: $label');
    checks++;
  }

  final logs = <String>[];
  final controller = SeatsScreenController(logger: logs.add);
  final registry = GeckoEngineRegistry(initialId: 5, invoke: (m, a) async => true);
  final session = await GeckoBrowserSession.create(registry, fallback: false);

  // R8789 + R1247 + R14712
  controller.configureSession(session);
  expect(identical(controller.activeSession, session), 'R1247 stores session');
  expect(controller.bridges.length == 5, 'R8789 registers 5 JS bridge names');
  expect(
    seatScreenBridgeChannels.every((n) => session.channels.contains(n)),
    'all 5 bridge names added to session.channels',
  );
  expect(
    controller.bridges.values.every((fn) => fn() == null),
    'R14712 no-op bridge callbacks return null',
  );

  // R8851 console filter
  controller.onConsoleMessage('debug noise');
  controller.onConsoleMessage('');
  controller.onConsoleMessage('TatkalPro: seats loaded');
  controller.onConsoleMessage('prefix TatkalPro suffix');
  controller.onConsoleMessage('tatkalpro lowercase');
  expect(logs.length == 2, 'R8851 emits only case-sensitive TatkalPro matches');
  expect(logs[0] == 'SEATS PAGE: TatkalPro: seats loaded', 'R8851 prefix #1');
  expect(logs[1] == 'SEATS PAGE: prefix TatkalPro suffix', 'R8851 prefix #2');

  // R8850 navigation filter (including empty/relative/unparseable edge case!)
  const allowUrls = [
    '',
    '/relative/path',
    'http://example.invalid/a',
    'HTTP://example.invalid/b',
    'https://example.invalid/c',
    'HTTPS://example.invalid/d',
    ':::not-a-uri',
  ];
  for (final u in allowUrls) {
    expect(
      controller.onNavigationRequest(NavigationRequestEvent(u)) ==
          NavigationDecision.navigate,
      'R8850 allows $u',
    );
  }
  const blockUrls = [
    'upi://pay?x=1',
    'intent://scan',
    'tel:+123456',
    'mailto:test@example.invalid',
    'javascript:void(0)',
    'about:blank',
    'file:///tmp/x',
  ];
  for (final u in blockUrls) {
    expect(
      controller.onNavigationRequest(NavigationRequestEvent(u)) ==
          NavigationDecision.prevent,
      'R8850 blocks $u',
    );
  }

  // Integration check with R17470 incomingAsync
  final allowed = await registry.incomingAsync(
    'navRequest',
    {'sid': 5, 'url': 'https://example.invalid/ok'},
    onNavRequest: (req) async => controller.onNavigationRequest(req),
  );
  final blocked = await registry.incomingAsync(
    'navRequest',
    {'sid': 5, 'url': 'intent://blocked'},
    onNavRequest: (req) async => controller.onNavigationRequest(req),
  );
  expect(allowed == true && blocked == false, 'R8850 integrates with R17470 incomingAsync');

  print('PASS $checks P7 Batch 1 SeatsScreenController checks');
}
