import '../lib/gecko_controller.dart';

/// P6 Batch 3 offline verification for decoded enums (PP[11071]/PP[11072],
/// PP[13322]/PP[20915]) and R17470 async navRequest listener semantics.
Future<void> main() async {
  var checks = 0;
  void expect(bool cond, String label) {
    if (!cond) throw StateError('FAIL: $label');
    checks++;
  }

  // 1. Enum values decoded from libapp.so graph.tsv (UTF-16-BE _name fields)
  expect(NavigationDecision.navigate.name == 'navigate', 'PP[11071] = navigate');
  expect(NavigationDecision.prevent.name == 'prevent', 'PP[11072] = prevent');
  expect(ViewHitTestBehavior.opaque.name == 'opaque', 'PP[13322] = opaque');
  expect(ViewHitTestBehavior.transparent.name == 'transparent', 'PP[20915] = transparent');

  final events = <String>[];
  final reg = GeckoEngineRegistry(initialId: 10, invoke: (m, a) async => true);
  final session = await GeckoBrowserSession.create(reg, fallback: false);
  session.channels.add('pay');

  // 2. Missing session defaults
  expect(await reg.incomingAsync('navRequest', {'sid': 999, 'url': 'x'}) == false,
      'missing session navRequest returns false');
  expect(await reg.incomingAsync('pageStarted', {'sid': 999, 'url': 'x'}) == null,
      'missing session non-nav returns null');
  expect(await reg.incomingAsync('navRequest', null) == false,
      'null args defaults sid=-1 -> missing session false');

  // 3. navRequest async listener semantics (PP[11071] strict identity compare)
  expect(
    await reg.incomingAsync('navRequest', {'sid': 10, 'url': 'https://a.invalid'}) == true,
    'null navRequest listener defaults to allow (true)',
  );
  expect(
    await reg.incomingAsync(
          'navRequest',
          {'sid': 10, 'url': 'https://allow.invalid'},
          onNavRequest: (req) async {
            events.add('nav:${req.url}');
            return NavigationDecision.navigate;
          },
        ) ==
        true,
    'NavigationDecision.navigate resolves true',
  );
  expect(
    await reg.incomingAsync(
          'navRequest',
          {'sid': 10, 'url': 'https://block.invalid'},
          onNavRequest: (req) async {
            await Future<void>.delayed(Duration.zero);
            events.add('nav:${req.url}');
            return NavigationDecision.prevent;
          },
        ) ==
        false,
    'async NavigationDecision.prevent resolves false',
  );
  expect(
    await reg.incomingAsync(
          'navRequest',
          {'sid': 10},
          onNavRequest: (req) async {
            expect(req.url == '', 'missing url defaults to empty string');
            return NavigationDecision.navigate;
          },
        ) ==
        true,
    'missing url handled in NavigationRequestEvent',
  );

  // 4. Event routing & channel filter
  expect(
    await reg.incomingAsync('pageStarted', {'sid': 10, 'url': 'u1'},
            onEvent: (e, v) => events.add('$e:$v')) ==
        null,
    'pageStarted returns null',
  );
  expect(
    await reg.incomingAsync('pageFinished', {'sid': 10, 'url': 'u2'},
            onEvent: (e, v) => events.add('$e:$v')) ==
        null,
    'pageFinished returns null',
  );
  expect(
    await reg.incomingAsync('console', {'sid': 10, 'msg': 'hi'},
            onEvent: (e, v) => events.add('$e:$v')) ==
        null,
    'console returns null',
  );
  await reg.incomingAsync('channel', {'sid': 10, 'ch': 'pay', 'msg': 'ok'},
      onEvent: (e, v) => events.add('$e:$v'));
  await reg.incomingAsync('channel', {'sid': 10, 'ch': 'other', 'msg': 'drop'},
      onEvent: (e, v) => events.add('$e:$v'));
  expect(
    await reg.incomingAsync('unknown', {'sid': 10},
            onEvent: (e, v) => events.add('$e:$v')) ==
        null,
    'unknown event ignored',
  );
  expect(
    events.join('|') ==
        'nav:https://allow.invalid|nav:https://block.invalid|pageStarted:u1|pageFinished:u2|console:hi|channel:ok',
    'exact event dispatch sequence & channel filter',
  );

  print('PASS $checks P6 Batch 3 enum & R17470 async checks');
}
