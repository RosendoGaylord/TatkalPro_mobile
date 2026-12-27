/// P6 Dart reconstruction of the GeckoView channel bridge and PlatformView
/// registration recovered from libapp.so:
/// - R16319 (0x61c67c..0x61c860, 484 B): async invoke helper on MethodChannel
///   'tatkalpro/gecko' (PP[10285], cid 667), handling MissingPluginException
///   (cid 685 / 0x2ad, obfuscated Fda) and PlatformException (cid 686 / 0x2ae,
///   obfuscated Eda).
/// - R11217 (0x5193f0..0x5194d0, 224 B): view creation descriptor for
///   'tatkalpro/geckoview' (PP[13298]).
/// - R11222 (0x519878..0x51993c, 196 B): PlatformView controller factory and
///   cache entry for 'tatkalpro/geckoview'.
/// - R8841  (0x46a48c..0x46a504, 120 B): MethodChannel setup helper referencing
///   PP[10285] ('tatkalpro/gecko').

library;

const String geckoChannelName = 'tatkalpro/gecko';
const String geckoViewType = 'tatkalpro/geckoview';

/// Matches cid 685 (0x2ad, obfuscated Fda in package:flutter/src/services/message_codec.dart).
class MissingPluginFailure implements Exception {
  const MissingPluginFailure([this.message]);
  final String? message;
}

/// Matches cid 686 (0x2ae, obfuscated Eda in package:flutter/src/services/message_codec.dart).
class PlatformFailure implements Exception {
  const PlatformFailure(this.code, [this.message]);
  final String code;
  final String? message;
}

typedef ChannelInvoker = Future<Object?> Function(
  String method,
  Map<String, Object?> args,
);

typedef EngineLogger = void Function(String message);

/// Reconstructed from R16319 (0x61c67c..0x61c860).
/// Sends [method] to the 'tatkalpro/gecko' channel with `'sid': sid` merged
/// with optional [extra] entries. Short-circuits to `null` when [disposed]
/// is true unless [method] == `'dispose'`.
class GeckoSessionClient {
  GeckoSessionClient({
    required this.sid,
    required this.invoke,
    this.log,
  });

  final int sid;
  final ChannelInvoker invoke;
  final EngineLogger? log;
  bool disposed = false;

  Future<Object?> call(String method, [Map<String, Object?>? extra]) async {
    if (disposed && method != 'dispose') {
      return null;
    }
    final args = <String, Object?>{'sid': sid};
    if (extra != null) {
      args.addAll(extra);
    }
    try {
      return await invoke(method, args);
    } on MissingPluginFailure {
      return null;
    } on PlatformFailure catch (e) {
      log?.call('WEBVIEW: engine $method failed: ${e.message}');
      return null;
    }
  }

  Future<bool> create() async => (await call('create')) == true;

  Future<bool> load(String url) async =>
      (await call('load', {'url': url})) == true;

  Future<bool> frameMode(String mode) async =>
      (await call('frameMode', {'mode': mode})) == true;

  Future<String?> eval(String code, {bool want = false}) async {
    final result = await call('eval', {'code': code, if (want) 'want': true});
    return result is String ? result : null;
  }

  Future<bool> reload() async => (await call('reload')) == true;

  Future<bool> goBack() async => (await call('goBack')) == true;

  Future<String?> currentUrl() async {
    final result = await call('currentUrl');
    return result is String ? result : null;
  }

  Future<bool> dispose() async {
    disposed = true;
    return (await call('dispose')) == true;
  }
}

/// Reconstructed controller registry pattern from R11222 (0x519878..0x51993c)
/// and creation descriptor from R11217 (0x5193f0..0x5194d0).
class GeckoViewDescriptor {
  const GeckoViewDescriptor({
    required this.viewId,
    required this.viewType,
    required this.creationParams,
  });

  final int viewId;
  final String viewType;
  final Map<String, Object?> creationParams;
}

class GeckoViewRegistry {
  final Map<int, GeckoViewDescriptor> _controllers = <int, GeckoViewDescriptor>{};

  GeckoViewDescriptor register(int viewId, Map<String, Object?> creationParams) {
    final descriptor = GeckoViewDescriptor(
      viewId: viewId,
      viewType: geckoViewType,
      creationParams: Map<String, Object?>.unmodifiable(creationParams),
    );
    _controllers[viewId] = descriptor;
    return descriptor;
  }

  GeckoViewDescriptor? lookup(int viewId) => _controllers[viewId];

  GeckoViewDescriptor? remove(int viewId) => _controllers.remove(viewId);

  int get length => _controllers.length;
}
