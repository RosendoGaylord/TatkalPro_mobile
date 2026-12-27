/// P8 Batch 1 & Batch 3 reconstruction of the Home / Journey Planner shell
/// (`dUg`: `_hya@705413572`, cid 2848), readiness checklist, `R8778`/`R8779`
/// pipe-key helper, `R8787` SnackBar builder model, and verified plugin channel
/// interface registry.
///
/// NOTE: These are offline Dart representation models and reconstructed logic
/// routines — NOT executable Flutter widgets (no Flutter SDK build).
/// All verified ARM64 regions match `libapp.so` SHA-256 in `evidence/p8_regions.tsv`.
/// Original obfuscated identifiers are mapped to descriptive aliases.

library;

/// Exact destination labels from `dUg` `R8519` (2,060 B).
const List<String> homeMenuDestinations = <String>[
  'Booking agent',
  'My bookings',
  'Passengers',
  'Payment',
  'IRCTC account',
  'Licence',
  'User guide',
  'Help',
];

/// Exact booking mode strings from `dUg` `R8555` (16 B) & `R8557` (16 B).
enum BookingMode {
  manual('manual'),
  auto('auto');

  const BookingMode(this.wireValue);
  final String wireValue;
}

/// Exact booking site labels from `dUg` `R8561` (32 B), `R8563` (28 B), and
/// `R8559`/`R8564` unsupported-site message.
enum BookingSite {
  irctcOld('IRCTC OLD', true),
  irctcNew('IRCTC NEW', true),
  railOne('RailOne', false);

  const BookingSite(this.displayLabel, this.supported);
  final String displayLabel;
  final bool supported;

  String? unavailableMessage() => supported
      ? null
      : 'Booking through $displayLabel is coming soon. Use IRCTC Old or New site for now.';
}

/// Verified readiness checklist logic matching `dUg` `R8535` (2,300 B).
class SetupReadinessItem {
  const SetupReadinessItem({
    required this.title,
    required this.subtitle,
    required this.ready,
  });

  final String title;
  final String subtitle;
  final bool ready;

  String get statusLabel => ready ? 'Ready' : 'Incomplete';
}

List<SetupReadinessItem> buildSetupReadinessChecklist({
  required bool hasIrctcAccount,
  required int passengerCount,
  required bool hasPaymentMethod,
}) {
  return <SetupReadinessItem>[
    SetupReadinessItem(
      title: 'IRCTC account',
      subtitle: hasIrctcAccount ? 'Ready' : 'Add your IRCTC login',
      ready: hasIrctcAccount,
    ),
    SetupReadinessItem(
      title: 'Passengers',
      subtitle: passengerCount > 0
          ? '$passengerCount passenger'
          : 'Add at least 1 passenger',
      ready: passengerCount > 0,
    ),
    SetupReadinessItem(
      title: 'Payment',
      subtitle: hasPaymentMethod ? 'Ready' : 'Incomplete',
      ready: hasPaymentMethod,
    ),
  ];
}

/// Verified station picker form constants from `dUg` `R8572` (1,132 B).
class StationPickerSpec {
  const StationPickerSpec({required this.fieldKey, required this.selectedCode});

  static const String fromFieldKey = 'fromField';
  static const String toFieldKey = 'toField';
  static const String emptyDash = '—';
  static const String placeholder = 'Select station';
  static const String checkCodeLabel = 'Check code';

  /// Verified double constants referenced in `R8572` (`PP[7354]`, `PP[6656]`).
  static const double iconOrGapLarge = 24.0;
  static const double spacingSmall = 12.0;

  final String fieldKey;
  final String selectedCode;

  String get displayCode => selectedCode.trim().isEmpty ? emptyDash : selectedCode.trim();
}

/// Verified typography/layout doubles referenced in `dUg` `R8533` & `R8565`.
class HomeLayoutConstants {
  HomeLayoutConstants._();

  static const double r8533TitleSize = 22.0; // PP[11626]
  static const double r8533CaptionSize = 11.0; // PP[11628]
  static const double r8533OpacityA = 0.25; // PP[7326]
  static const double r8533OpacityB = 0.18; // PP[11625]
  static const double r8533OpacityC = 0.85; // PP[10098]
  static const double r8565BodySize = 13.0; // PP[10099]
  static const double r8565CaptionSize = 11.0; // PP[11628]
  static const double r8565TintAlpha = 0.1; // PP[9268]
}

/// Matches `R8778` -> `R8779` (148 B) pipe-delimited composite key (`PP[1528]='|'`).
String formatPlannerPipeKey(List<String> parts) => parts.join('|');

/// Matches `R8787` (160 B) SnackBar helper: no-op when `hasContext` is false.
class SnackBarDispatchRecord {
  const SnackBarDispatchRecord(this.message);
  final String message;
}

SnackBarDispatchRecord? dispatchSnackBar({
  required bool hasContext,
  required String message,
}) {
  if (!hasContext) return null;
  return SnackBarDispatchRecord(message);
}

/// Verified platform/plugin storage & transport identifiers observed in `libapp.so`
/// (`R18468`, `R18429`, `R18430`, `R11217`, `R11222`, `R11252`).
/// No credentials or keys are stored here.
abstract final class AppPluginInterfaces {
  static const String sharedPreferencesPlugin = 'shared_preferences_android';
  static const String pathProviderPlugin = 'path_provider_android';
  static const String urlLauncherPlugin = 'url_launcher_android';
  static const String urlLauncherLaunchPigeon =
      'dev.flutter.pigeon.url_launcher_android.UrlLauncherApi.launchUrl';
  static const String urlLauncherOpenInAppPigeon =
      'dev.flutter.pigeon.url_launcher_android.UrlLauncherApi.openUrlInApp';
  static const String geckoViewChannel = 'tatkalpro/geckoview';
  static const String fallbackWebViewChannel = 'plugins.flutter.io/webview';
}

/// Abstract local persistence contract (backend implementation lives behind
/// `shared_preferences_android` / secure storage; offline tests use in-memory fakes).
abstract interface class LocalPreferenceStore {
  String? getString(String key);
  void setString(String key, String value);
  void remove(String key);
}
