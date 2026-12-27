/// P7 Batch 1 reconstruction of the Live Seats browser screen controller
/// logic from library `fUg` (`_mya@706296674`, cid 2846, parent `or` -> `_lr`).
///
/// Verified ARM64 regions in libapp.so:
/// - R8789  (0x467bf0..0x467e1c, 556 B): session & bridge setup
/// - R8851  (0x46abd0..0x46ac8c, 188 B, func_id=3004): console filter
/// - R8850  (0x46aacc..0x46abd0, 260 B, func_id=2998): navigation filter
/// - R14712 (0x5f1108..0x5f1110,   8 B): shared no-op JS bridge callback
/// - R1247  (0x26e704..0x26e750,  76 B): controller assignment closure
///
/// Original identifiers are obfuscated; descriptive aliases are used here.

library;

import 'gecko_controller.dart';

/// Matches the 5 named JS-to-Flutter bridge channels registered in R8789.
const List<String> seatScreenBridgeChannels = <String>[
  'NativeTapBridge',
  'StatusBridge',
  'AssistBridge',
  'CaptchaImageBridge',
  'UrlChangeBridge',
];

typedef SeatsConsoleLogger = void Function(String line);
typedef SeatsBridgeCallback = Object? Function();

/// Reconstructed state holder subset for `_mya@706296674` (`fUg`).
class SeatsScreenController {
  SeatsScreenController({this.logger});

  final SeatsConsoleLogger? logger;
  final Map<String, SeatsBridgeCallback> bridges = <String, SeatsBridgeCallback>{};
  GeckoBrowserSession? activeSession;

  /// R14712 (0x5f1108..0x5f1110): shared no-op handler returning null.
  static Object? noopBridge() => null;

  /// R1247 (0x26e704..0x26e750): stores and returns the active session controller.
  GeckoBrowserSession attachController(GeckoBrowserSession session) {
    activeSession = session;
    return session;
  }

  /// R8789 (0x467bf0..0x467e1c): registers all 5 bridge channel names on the
  /// Seats browser session (each mapped to the shared no-op stub R14712 in the
  /// observed release path) and attaches the session controller.
  void configureSession(GeckoBrowserSession session) {
    for (final name in seatScreenBridgeChannels) {
      bridges[name] = noopBridge;
      session.channels.add(name);
    }
    attachController(session);
  }

  /// R8851 (0x46abd0..0x46ac8c, func_id=3004): logs console messages containing
  /// `'TatkalPro'` with the `'SEATS PAGE: '` prefix; drops all other messages.
  void onConsoleMessage(String message) {
    if (!message.contains('TatkalPro')) {
      return;
    }
    logger?.call('SEATS PAGE: $message');
  }

  /// R8850 (0x46aacc..0x46abd0, func_id=2998): allows `'http'`, `'https'`, and
  /// empty/unparseable schemes (`NavigationDecision.navigate`, PP[11071]);
  /// prevents all other schemes (`NavigationDecision.prevent`, PP[11072]).
  NavigationDecision onNavigationRequest(NavigationRequestEvent request) {
    final scheme = Uri.tryParse(request.url)?.scheme.toLowerCase() ?? '';
    if (scheme == 'http' || scheme == 'https' || scheme.isEmpty) {
      return NavigationDecision.navigate;
    }
    return NavigationDecision.prevent;
  }
}
