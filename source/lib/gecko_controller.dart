/// P6 Batch 2 integrated GeckoView controller and widget callback layer.
///
/// Wraps [GeckoSessionClient] (R16319 transport) WITHOUT altering its raw
/// call contract (all 31 transport checks remain intact). Adds the controller
/// behaviors confirmed by the P6 supplement ARM64 probe against libapp.so:
/// - R8840  (0x46a33c..0x46a48c): BrowserSession constructor (always bumps nextId)
/// - R8841  (0x46a48c..0x46a504): idempotent MethodChannel handler bind
/// - R17470 (0x64ad80..0x64b4dc): incoming event routing (pageStarted, pageFinished,
///                                channel, console, navRequest, unknown)
/// - R17532 (0x650b20..0x650bfc): guarded controller dispose + registry removal
/// - R16318 (0x61c5ec..0x61c67c): currentUrl (non-String normalized to null)
/// - R16579 (0x62ddb4..0x62de64): frameMode
/// - R16595 (0x62e5fc..0x62e784): readResult (explicit want=true + value coercion)
/// - R6259  (0x39b7e8..0x39b838): asNumber (trimmed int/double parse helper)
/// - R16793 (0x637d44..0x637e08): sendOnly (explicit want=false)
/// - R16794 (0x637e08..0x637f10): load (toString() URL)
/// - R16801 (0x638270..0x6382e4): reload
/// - R16803 (0x638404..0x638478): goBack
/// - R11217/R11221/R11222/R11223/R11225/R11226/R5759: PlatformView callbacks
///   (viewId separate from sid, creationParams, listener list, focus request,
///   surface wrapper referencing R11227 / PP[13322]).

library;

import 'gecko_bridge.dart';

typedef GeckoTraceLog = List<List<Object?>>;
typedef GeckoIncomingHandler = bool? Function(String method, Map? arguments);

/// Decoded from libapp.so cid 3802 (vxa@TTg), extends _Enum@0150898.
/// PP[11071] (O[43528] -> S[5136]) = navigate; PP[11072] (O[43529] -> S[4711]) = prevent.
enum NavigationDecision { navigate, prevent }

/// Decoded from libapp.so cid 3890 (kaa@yIg), extends _Enum@0150898.
/// PP[13322] (O[43783] -> S[2221]) = opaque; PP[20915] (O[43784] -> S[5853]) = transparent.
enum ViewHitTestBehavior { opaque, transparent }

/// Decoded from libapp.so cid 313 (wxa@TTg), passed to navRequest listeners in R17470.
class NavigationRequestEvent {
  const NavigationRequestEvent(this.url);
  final String url;
}

typedef GeckoNavListener = Future<NavigationDecision> Function(
  NavigationRequestEvent request,
);

/// Reconstructed from R8841 + R17470.
/// Maintains active sessions, monotonically increasing session IDs, and
/// idempotent platform-channel handler installation.
class GeckoEngineRegistry {
  GeckoEngineRegistry({
    int initialId = 1,
    this.handlerInstalled = false,
    required this.invoke,
    GeckoTraceLog? trace,
  })  : nextId = initialId,
        trace = trace ?? <List<Object?>>[];

  static const String channel = geckoChannelName;
  final Map<int, GeckoBrowserSession> sessions = <int, GeckoBrowserSession>{};
  final ChannelInvoker invoke;
  final GeckoTraceLog trace;
  int nextId;
  bool handlerInstalled;

  /// R8841 (0x46a48c..0x46a504): installs the incoming handler at most once.
  void bind() {
    if (handlerInstalled) return;
    handlerInstalled = true;
    trace.add(['handler', channel, 17470]);
  }

  /// R17470 (0x64ad80..0x64b4dc): synchronous replay form matching P6 supplement fixtures.
  bool? incoming(
    String method,
    Map? arguments, {
    required bool listen,
    required bool matchesDecision,
  }) {
    final data = arguments ?? const {};
    final id = (data['sid'] as int?) ?? -1;
    final session = sessions[id];
    if (session == null) {
      return method == 'navRequest' ? false : null;
    }
    String read(String key) => data[key] as String? ?? '';
    switch (method) {
      case 'pageStarted':
      case 'pageFinished':
        if (listen) trace.add(['event', method, read('url')]);
      case 'channel':
        if (listen && session.channels.contains(read('ch'))) {
          trace.add(['event', method, read('msg')]);
        }
      case 'console':
        if (listen) trace.add(['event', method, read('msg')]);
      case 'navRequest':
        if (!listen) return true;
        trace.add(['event', method, read('url')]);
        return matchesDecision;
    }
    return null;
  }

  /// R17470 (0x64ad80..0x64b4dc): verified async form matching _InitAsync (0x66fff0)
  /// and _await (0x670018) on the navRequest listener result compared by identity
  /// against PP[11071] (NavigationDecision.navigate).
  Future<bool?> incomingAsync(
    String method,
    Map? arguments, {
    void Function(String event, String value)? onEvent,
    GeckoNavListener? onNavRequest,
  }) async {
    final data = arguments ?? const {};
    final id = (data['sid'] as int?) ?? -1;
    final session = sessions[id];
    if (session == null) {
      return method == 'navRequest' ? false : null;
    }
    String read(String key) => data[key] as String? ?? '';
    switch (method) {
      case 'pageStarted':
      case 'pageFinished':
        onEvent?.call(method, read('url'));
      case 'channel':
        if (session.channels.contains(read('ch'))) {
          onEvent?.call(method, read('msg'));
        }
      case 'console':
        onEvent?.call(method, read('msg'));
      case 'navRequest':
        if (onNavRequest == null) return true;
        final decision = await onNavRequest(NavigationRequestEvent(read('url')));
        return identical(decision, NavigationDecision.navigate);
    }
    return null;
  }
}

/// Reconstructed controller wrapping [GeckoSessionClient] (R16319).
/// Keeps raw transport permissive while enforcing controller-level R17532
/// dispose guard, R16793 explicit want=false, and R16595/R6259 coercion.
class GeckoBrowserSession {
  GeckoBrowserSession._(
    this.registry,
    this.sid,
    this.fallback,
    this.client,
  );

  /// R8840 (0x46a33c..0x46a48c): allocates and advances [registry.nextId]
  /// even when [fallback] is true; registers, binds, and sends 'create' on
  /// the Gecko path.
  static Future<GeckoBrowserSession> create(
    GeckoEngineRegistry registry, {
    required bool fallback,
  }) async {
    final sid = registry.nextId++;
    final client = GeckoSessionClient(
      sid: sid,
      log: (msg) => registry.trace.add(['diagnostic', msg]),
      invoke: (method, args) async {
        registry.trace.add(['call', GeckoEngineRegistry.channel, method, args]);
        return registry.invoke(method, args);
      },
    );
    final session = GeckoBrowserSession._(registry, sid, fallback, client);
    if (fallback) {
      registry.trace.add(['fallback', 'init']);
      return session;
    }
    registry.sessions[sid] = session;
    registry.trace.add(['register', sid]);
    registry.bind();
    await client.create();
    return session;
  }

  final GeckoEngineRegistry registry;
  final int sid;
  final bool fallback;
  final GeckoSessionClient client;
  final Set<String> channels = <String>{};
  bool get disposed => client.disposed;
  GeckoTraceLog get trace => registry.trace;

  /// R16319 pass-through preserving raw transport semantics (explicit dispose allowed).
  Future<Object?> rawMessage(String method, {Map<String, Object?>? extra}) {
    return client.call(method, extra);
  }

  /// R6259 (0x39b7e8..0x39b838): trimmed integer-first numeric parser.
  static num? asNumber(String value) {
    final text = value.trim();
    return int.tryParse(text) ?? double.tryParse(text);
  }

  /// R16318 (0x61c5ec..0x61c67c).
  Future<Object?> currentUrl([Object? fallbackReply]) async {
    if (fallback) {
      trace.add(['fallback', 'currentUrl', null]);
      return fallbackReply;
    }
    final value = await client.currentUrl();
    return value;
  }

  /// R16579 (0x62ddb4..0x62de64).
  Future<void> frameMode(String mode) async {
    if (!fallback) {
      await client.frameMode(mode);
    }
  }

  /// R16595 (0x62e5fc..0x62e784) using R6259 coercion.
  Future<Object?> readResult(String label, [Object? fallbackReply]) async {
    if (fallback) {
      trace.add(['fallback', 'readResult', label]);
      return fallbackReply;
    }
    final value = await client.call('eval', {'code': label, 'want': true});
    if (value is! String || value == 'null') return '';
    if (value == 'true') return true;
    if (value == 'false') return false;
    return asNumber(value) ?? value;
  }

  /// R16793 (0x637d44..0x637e08): sends explicit `'want': false`.
  Future<void> sendOnly(String label) async {
    if (fallback) {
      trace.add(['fallback', 'sendOnly', label]);
      return;
    }
    await client.call('eval', {'code': label, 'want': false});
  }

  /// R16794 (0x637e08..0x637f10).
  Future<void> load(Object address) async {
    if (fallback) {
      trace.add(['fallback', 'load', address]);
      return;
    }
    await client.load(address.toString());
  }

  /// R16801 (0x638270..0x6382e4).
  Future<void> reload() async {
    if (fallback) {
      trace.add(['fallback', 'reload', null]);
      return;
    }
    await client.reload();
  }

  /// R16803 (0x638404..0x638478).
  Future<void> goBack() async {
    if (fallback) {
      trace.add(['fallback', 'goBack', null]);
      return;
    }
    await client.goBack();
  }

  /// R17532 (0x650b20..0x650bfc): guards repeated disposal, marks disposed
  /// before registry removal, removes once, then forwards a single 'dispose'.
  Future<void> dispose() async {
    if (client.disposed) return;
    client.disposed = true;
    if (fallback) return;
    registry.sessions.remove(sid);
    trace.add(['remove', sid]);
    await client.call('dispose');
  }
}

/// Reconstructed PlatformView attachment & focus callback model
/// (R11217, R11221, R11222, R11223, R11225, R11226, R5759).
/// Separate viewId and sessionId are preserved explicitly.
class GeckoViewAttachment {
  GeckoViewAttachment(this.viewId, this.viewType, this.creationParams);

  final int viewId;
  final String viewType;
  final Map<String, int> creationParams;
  final List<String> listeners = <String>[];
}

class GeckoViewController {
  GeckoViewController(this.session);

  static const String viewType = geckoViewType;
  final GeckoBrowserSession session;
  final Map<int, void Function()> focusCallbacks = <int, void Function()>{};
  final Map<int, GeckoViewAttachment> views = <int, GeckoViewAttachment>{};
  GeckoTraceLog get trace => session.trace;

  /// R11217 (0x5193f0..0x5194d0).
  bool build() {
    if (session.fallback) {
      trace.add(['fallback', 'widget']);
      return false;
    }
    trace.add(['widget', viewType, 11226, 11221]);
    return true;
  }

  /// R11222 & R11223 (0x519878..0x519a5c).
  GeckoViewAttachment registerController(
    int viewId,
    Map<String, int> payload,
    void Function() onFocus,
  ) {
    final view = GeckoViewAttachment(viewId, viewType, payload);
    views[viewId] = view;
    focusCallbacks[viewId] = onFocus;
    trace.add(['viewRegistry', viewId, 11225]);
    return view;
  }

  /// R11221 (0x5196b0..0x519878).
  GeckoViewAttachment attach(int viewId, String listener, String focusToken) {
    final view = registerController(
      viewId,
      <String, int>{'sid': session.sid},
      () => focusChanged(true, focusToken),
    );
    view.listeners.add(listener);
    trace.add([
      'viewCreate',
      view.viewId,
      view.viewType,
      view.creationParams,
      view.listeners.length,
      view.listeners.single,
    ]);
    return view;
  }

  /// R11225 (0x519b4c..0x519ba8) invoking R5759 (0x375c94..0x375ce4).
  void focusChanged(bool focused, String focusToken) {
    if (focused) {
      trace.add(['focusRequest', focusToken]);
    }
  }

  /// R11226 (0x519ba8..0x519c8c); retains closure R11227 and constant PP[13322].
  void surface(String child) {
    trace.add([
      'surface',
      child,
      [11227],
      'P13322',
    ]);
  }
}
