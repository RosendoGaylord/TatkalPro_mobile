import 'dart:async';
import '../lib/gecko_bridge.dart';

Future<void> main() async {
  var checks = 0;
  void expect(bool cond, String label) {
    if (!cond) {
      throw StateError('FAIL: $label');
    }
    checks++;
  }

  final calls = <Map<String, Object?>>[];
  final logs = <String>[];
  final responses = <String, Object?>{
    'create': true,
    'load': true,
    'frameMode': true,
    'eval': '42',
    'reload': true,
    'goBack': true,
    'currentUrl': 'https://example.invalid/page',
    'dispose': true,
  };

  final client = GeckoSessionClient(
    sid: 7,
    log: logs.add,
    invoke: (method, args) async {
      calls.add({'method': method, ...args});
      if (args['trigger'] == 'missing') {
        throw const MissingPluginFailure('no handler');
      }
      if (args['trigger'] == 'platform') {
        throw const PlatformFailure('ERR', 'boom');
      }
      if (args['trigger'] == 'other') {
        throw StateError('unexpected');
      }
      return responses[method];
    },
  );

  // 1. Standard tatkalpro/gecko method routing contract (matches nq.l)
  expect(await client.create(), 'create returns true');
  expect(await client.load('https://example.invalid/start'), 'load returns true');
  expect(await client.frameMode('upi'), 'frameMode returns true');
  expect(await client.eval('1+1', want: true) == '42', 'eval want=true returns string');
  expect(await client.eval('noop()') == '42', 'eval default succeeds');
  expect(await client.reload(), 'reload returns true');
  expect(await client.goBack(), 'goBack returns true');
  expect(await client.currentUrl() == 'https://example.invalid/page', 'currentUrl returns URL');
  expect(calls.length == 8, '8 channel calls recorded');
  expect(calls.every((c) => c['sid'] == 7), 'all calls include sid=7');
  expect(calls[3]['want'] == true && !calls[4].containsKey('want'), 'want key omitted when false');

  // 2. MissingPluginException (cid 685 / 0x2ad) silently returns null
  final miss = await client.call('load', {'url': 'x', 'trigger': 'missing'});
  expect(miss == null && logs.isEmpty, 'MissingPluginFailure returns null without logging');

  // 3. PlatformException (cid 686 / 0x2ae) logs exact prefix and returns null
  final plat = await client.call('eval', {'code': 'x', 'trigger': 'platform'});
  expect(plat == null, 'PlatformFailure returns null');
  expect(logs.length == 1 && logs.first == 'WEBVIEW: engine eval failed: boom',
      'PlatformFailure logs exact message format');

  // 4. Other exceptions are rethrown (matches 0x670a1c rethrow)
  var rethrown = false;
  try {
    await client.call('load', {'trigger': 'other'});
  } on StateError {
    rethrown = true;
  }
  expect(rethrown, 'non-platform exception rethrows');

  // 5. Disposed short-circuit: blocks all methods except 'dispose'
  final countBeforeDispose = calls.length;
  expect(await client.dispose(), 'dispose sends channel message');
  expect(client.disposed, 'client marked disposed');
  expect(calls.length == countBeforeDispose + 1 && calls.last['method'] == 'dispose',
      'dispose invoked channel with sid=7');
  expect(await client.load('https://blocked.invalid') == false, 'load blocked after dispose');
  expect(await client.call('currentUrl') == null, 'currentUrl blocked after dispose');
  expect(calls.length == countBeforeDispose + 1, 'no extra channel calls while disposed');
  expect(await client.dispose(), 'dispose still passes through when already disposed');
  expect(calls.length == countBeforeDispose + 2, 'second dispose reached channel');

  // 6. Null / non-String eval & currentUrl handling
  final nonStrClient = GeckoSessionClient(
    sid: 0,
    invoke: (m, a) async => 123,
  );
  expect(await nonStrClient.eval('x') == null, 'non-string eval normalized to null');
  expect(await nonStrClient.currentUrl() == null, 'non-string currentUrl normalized to null');

  // 7. GeckoView PlatformView registry (R11217 / R11222)
  final reg = GeckoViewRegistry();
  final d1 = reg.register(10, {'sid': 7});
  expect(d1.viewType == 'tatkalpro/geckoview' && d1.creationParams['sid'] == 7,
      'descriptor uses tatkalpro/geckoview and preserves sid');
  expect(reg.lookup(10) == d1 && reg.length == 1, 'registry lookup finds view');
  final d2 = reg.register(10, {'sid': 9});
  expect(reg.lookup(10) == d2 && reg.length == 1, 'registry overwrites same viewId');
  expect(reg.remove(10) == d2 && reg.length == 0 && reg.lookup(10) == null,
      'registry remove clears viewId');

  // 8. Exact constant checks against pool.json
  expect(geckoChannelName == 'tatkalpro/gecko', 'gecko channel name matches PP[10285]');
  expect(geckoViewType == 'tatkalpro/geckoview', 'geckoview type matches PP[13298]');

  print('PASS $checks P6 Dart GeckoBridge checks');
}
