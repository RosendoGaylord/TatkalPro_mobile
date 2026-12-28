// P12 B14. Original region IDs denote evidence, never executable payloads.
// All effects are recorded locally. No URLs, scripts or payment data are retained.
import 'gecko_controller.dart';
import 'runner_browser.dart';
import 'runner_exit.dart';
import 'runner_prompt.dart';

/// Partial state from a captured runner. Construction supplies the snapshot.
/// The defaults only describe synthetic test fixtures.
class RunnerEvents {
  RunnerEvents({
    required this.active,
    required this.attached,
    required this.site,
    required this.stage,
    this.generation = 0,
    this.retryLatched = false,
    this.flagA3 = true,
    this.hasTimer = false,
    this.hasTarget = false,
    this.loading = false,
    this.paymentStarted = false,
  });
  bool active,
      attached,
      retryLatched,
      flagA3,
      hasTimer,
      hasTarget,
      loading,
      paymentStarted;
  String site;
  int stage, generation;
  final List<Object> effects = [];
  bool scheduled = false;

  // R6802 -> R9 -> R6803. Wire stage is signed. R3586 is a call boundary.
  void advance(int candidate) {
    if (!attached || candidate <= stage || candidate >= 7) return;
    stage = candidate;
    effects.add('mark');
  }

  // R9222. Preserve branch priority for compound paths. ASCII test scope.
  static int? classify(String path) {
    final s = path.toLowerCase();
    if (s.contains('psgninput')) return 3;
    if (s.contains('reviewbooking')) return 4;
    if (s.contains('paymentoptions') ||
        s.contains('irctcipay') ||
        s.contains('ewallet'))
      return 5;
    if (s.contains('train-list')) return 2;
    return null;
  }

  // R9223/9224 and R9221/8885. R9 invokes the closure before its null guard.
  void page(bool started, String path) {
    loading = started;
    if (!attached) {
      effects.add('guard');
      return;
    }
    effects.add('mark');
    if (started || !active) return;
    effects.addAll(['opaque1', 'opaque2']);
    final next = classify(path);
    if (next != null) advance(next);
    effects.add('boundary'); // R6784 deliberately separate from classification
  }

  // R9298 through the first R6837 call. No relogin or credential handling.
  void retry(int capturedGeneration) {
    if (generation != capturedGeneration || !active || retryLatched) return;
    retryLatched = true;
    effects.add('notice');
    flagA3 = false;
    effects.add('boundary');
  }

  // R9295. Cleanup alone does not prove the slot is cleared.
  void waitForOpening(int initialDifference) {
    if (hasTimer) effects.add('cleanup');
    if (hasTarget) {
      tick(
        initialDifference,
      ); // R9295 invokes R9297 before registering the timer.
      hasTimer = true;
      scheduled = true;
      effects.add('timer');
    }
  }

  // R9297 consumes the signed output of R6281. Do not infer its time units.
  void tick(int difference) {
    if (!active || !attached || difference < 0) {
      if (hasTimer) effects.add('cleanup');
      if (active && attached) effects.add('open');
    } else {
      effects.add('text');
    }
  }

  // R9294, with explicit supplied outcomes for opaque R9280/R9286.
  // Numbers mark entry to callees, not completion or transaction results.
  void status(
    String message, {
    required bool parsed,
    required bool allowed,
    int initialDifference = 0,
  }) {
    if (!active) return;
    if (message.startsWith('QR:')) {
      effects.add(17561);
      return;
    }
    if (message.startsWith('UPI:')) {
      if (parsed && allowed) effects.add(17541);
      return;
    }
    switch (message) {
      case 'SIGNAL:LOGIN_SUCCESS':
        advance(1);
        effects.add(
          !attached
              ? 'guard'
              : site == 'NEW'
              ? 16783
              : 16790,
        );
      case 'SIGNAL:RELOGIN':
        if (!attached) {
          effects.add('guard');
        } else {
          retry(generation);
        }
      case 'SIGNAL:WAITING_OPEN':
        waitForOpening(initialDifference);
      case 'SIGNAL:SEARCH_RESULTS_LOADED':
        advance(2);
        effects.add(attached ? 16791 : 'guard');
      default:
        effects.add('text');
    }
  }
}

class _LocalControls implements BrowserControls {
  final GeckoBrowserSession session;
  _LocalControls(this.session);
  @override
  Future<void> frameMode(String mode) => session.frameMode(mode);
  @override
  Future<void> goBack() => session.goBack();
  @override
  Future<void> reload() => session.reload();
}

/// Offline composition of earlier verified components. No invoker by default.
/// Input order and synthetic replies are controlled by the caller.
class RunnerReplay {
  final RunnerEvents state;
  final GeckoEngineRegistry _registry;
  final GeckoBrowserSession _session;
  RunnerReplay._(this.state, this._registry, this._session);
  static Future<RunnerReplay> create(
    RunnerEvents state, {
    required int sid,
    Future<Object?> Function(String, Map<String, Object?>)? labInvoke,
  }) async {
    final registry = GeckoEngineRegistry(
      initialId: sid,
      invoke: labInvoke ?? (_, _) async => null,
    );
    final session = await GeckoBrowserSession.create(registry, fallback: false);
    session.channels.add('StatusBridge');
    return RunnerReplay._(state, registry, session);
  }

  List<String> get methods => [
    for (final row in _registry.trace)
      if (row.first == 'call') row[2] as String,
  ];
  Future<void> incoming(
    int sid,
    String event,
    String value, {
    String channel = 'StatusBridge',
    bool parsed = false,
    bool allowed = false,
    int initialDifference = 0,
  }) async {
    await _registry.incomingAsync(
      event,
      {'sid': sid, 'ch': channel, 'msg': value, 'url': value},
      onEvent: (kind, text) {
        if (kind == 'channel' && channel == 'PnrBridge') {
          if (state.active) _onPnr?.call(text);
          return;
        }
        if (kind == 'channel')
          state.status(
            text,
            parsed: parsed,
            allowed: allowed,
            initialDifference: initialDifference,
          );
        if (kind == 'pageStarted' || kind == 'pageFinished')
          state.page(kind == 'pageStarted', text);
      },
    );
    // Do not retain synthetic message bodies beyond dispatch.
    _registry.trace.removeWhere((row) => row.first == 'event');
  }

  // R9220 registers PP[15165] with the R9287 closure. This local adapter
  // admits only synthetic channel messages supplied by the test harness.
  void bindPnr(void Function(String value) accept) {
    _session.channels.add('PnrBridge');
    _onPnr = accept;
  }

  void Function(String value)? _onPnr;

  Future<void> fixture(int index) async {
    if (index < 0 || index >= 4) throw RangeError.range(index, 0, 3);
    await _session.rawMessage('fixture', extra: {'index': index});
  }

  RunnerStopPrompt get prompt => RunnerStopPrompt(state.paymentStarted);
  Future<void> back() async {
    await RunnerBrowserControls(_session).goBack();
  }

  Future<void> resetFrames() => _session.frameMode('');

  Future<void> reload() async {
    await RunnerBrowserControls(_session).reload();
  }

  // Compose the B12 gate with B10. An accepted prompt does not dispose the view.
  Future<List<String>> confirm(
    Future<Object?> Function() ask, {
    required int statusKind,
    required bool has4f,
    required bool flag4b,
    required bool flag47,
  }) async {
    Future<void>? frame;
    final result = await exitTrace(state.attached, ask, () {
      final trace = stopProjection(
        statusKind,
        has4f,
        flag4b,
        flag47,
        state.attached,
        0,
      );
      if (!trace.contains('R9:6871')) {
        state.effects.add('guard');
        return;
      }
      final slots = <int, Object?>{0x33: state.generation};
      frame = runnerControl(6871, _LocalControls(_session), slots);
      state.active = slots[0x1f] as bool;
      state.stage = slots[0x5f] as int;
      state.generation = slots[0x33] as int;
      state.paymentStarted = slots[0x43] as bool;
    });
    await frame;
    return result;
  }

  Future<void> dispose() {
    _onPnr = null;
    return _session.dispose();
  }
}

/// R16783/R16790/R16791. Trace through the first opaque continuation only.
/// Callers own the snapshot, latches and pending work. No script is evaluated.
class ContinuationGates {
  final RunnerEvents state;
  bool oldLogin, search;
  ContinuationGates(this.state, {this.oldLogin = false, this.search = false});
  bool latched(int entry) => switch (entry) {
    16783 => state.flagA3,
    16790 => oldLogin,
    16791 => search,
    _ => throw ArgumentError.value(entry),
  };
  Future<void> enter(int entry, int epoch, Future<void> Function() wait) async {
    bool stale() => !state.active || epoch != state.generation;
    final log = state.effects;
    if (latched(entry) || stale()) {
      log.add('return');
      return;
    }
    switch (entry) {
      case 16783:
        state.flagA3 = true;
        state.advance(1);
        log.addAll([6278, 16785]);
      case 16790:
        oldLogin = true;
        log.addAll([16792, 1178]);
      case 16791:
        search = true;
        log.addAll([6278, 6854]);
        return;
    }
    log.add('await');
    await wait();
    log.add(
      stale()
          ? 'return'
          : entry == 16783
          ? 6829
          : 16792,
    );
  }
}
