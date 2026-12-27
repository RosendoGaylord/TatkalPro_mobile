/// P8 Batch 2 & Batch 4 reconstruction of Passenger form/validation (`bHg`:
/// `R7061`, `R7063`, `R7080`, `R7044`, `R7028`), Train Search & Coach Codes
/// (`jIg`: `R7736`, `R7778`, `R7787`, `R7803`), and verified APK asset manifest.
///
/// NOTE: These are offline Dart representation models and validation routines —
/// NOT executable Flutter widgets (no Flutter SDK build).
/// Use synthetic test records only.

library;

/// Verified passenger form literals and rules from `bHg` `R7061` (2,348 B)
/// and `R7063` (704 B).
class PassengerFormSpec {
  PassengerFormSpec._();

  static const String addTitle = 'Add Passenger';
  static const String editTitle = 'Edit Passenger';
  static const String submitEditLabel = 'Update Passenger';
  static const String fullNameLabel = 'Full Name (as on ID, max 16 letters)';
  static const String ageLabel = 'Age';
  static const String genderLabel = 'Gender';
  static const String berthLabel = 'Berth';
  static const String cateringLabel = 'Catering';

  /// Matches `R7061` character filter `PP[12876]`.
  static final RegExp allowedNameChar = RegExp(r'[a-zA-Z ]');
  static const int minNameLength = 2;
  static const int maxNameLength = 16;
  static const int minAge = 1;
  static const int maxAge = 125;

  /// Exact error messages from `R7063` (`PP[12905]`, `PP[12906]`).
  static const String invalidNameError =
      'Enter the full name (at least 2 letters)';
  static const String invalidAgeError = 'Enter age between 1 and 125';

  /// Card-mode payment codes verified in `bHg` `R7044`.
  static const List<String> cardPaymentModes = <String>[
    'CREDIT_CARD',
    'EWALLET_CC',
  ];

  static String filterNameInput(String raw) {
    final buf = StringBuffer();
    for (final ch in raw.split('')) {
      if (allowedNameChar.hasMatch(ch) && buf.length < maxNameLength) {
        buf.write(ch);
      }
    }
    return buf.toString();
  }

  /// Validates synthetic passenger input matching `R7063` error strings.
  static String? validate({required String fullName, required int? age}) {
    final trimmed = fullName.trim();
    if (trimmed.length < minNameLength) {
      return invalidNameError;
    }
    if (age == null || age < minAge || age > maxAge) {
      return invalidAgeError;
    }
    return null;
  }

  /// Matches `bHg` `R7080` subtitle separator (`'Age '`, `' · '`).
  static String formatSummarySubtitle({
    required int age,
    required String gender,
    required String berth,
  }) =>
      'Age $age · $gender · $berth';
}

/// Verified coach composition filter/codes from `jIg` `R7736` (540 B).
const List<String> verifiedCoachCodes = <String>[
  'ENG',
  'L',
  'H',
  'A',
  'B',
  'M',
  'E',
  'C',
  'S',
  'GEN',
  'D',
  'UR',
  'PC',
];

/// Verified train search & route endpoint constants from `jIg`
/// `R7778` (36 B), `R7787` (720 B), and `R7803` (760 B).
class TrainSearchSpec {
  TrainSearchSpec._();

  static const String invalidTrainNumberError = 'Enter a 5-digit train number';
  static const String searchPlaceholder = 'Train number or name';
  static const String dotSeparator = '•';
  static const String sourceKey = 'source';
  static const String destinationKey = 'destination';

  static final RegExp fiveDigitTrain = RegExp(r'^\d{5}$');

  static String? validateTrainNumber(String input) {
    final trimmed = input.trim();
    if (!fiveDigitTrain.hasMatch(trimmed)) {
      return invalidTrainNumberError;
    }
    return null;
  }

  static Map<String, String> routeEndpoints({
    required String sourceCode,
    required String destinationCode,
  }) =>
      <String, String>{
        sourceKey: sourceCode.trim().toUpperCase(),
        destinationKey: destinationCode.trim().toUpperCase(),
      };
}

/// Verified non-sensitive asset paths and exact byte sizes from `TatkalPro_1.0.25.apk`.
const Map<String, int> verifiedApkAssets = <String, int>{
  'assets/flutter_assets/AssetManifest.bin': 104,
  'assets/flutter_assets/FontManifest.json': 82,
  'assets/flutter_assets/NOTICES.Z': 104405,
  'assets/flutter_assets/NativeAssetsManifest.json': 45,
  'assets/flutter_assets/assets/stations.txt': 134573,
  'assets/flutter_assets/assets/trains.txt': 197402,
  'assets/flutter_assets/fonts/MaterialIcons-Regular.otf': 14620,
  'assets/flutter_assets/shaders/ink_sparkle.frag': 21784,
  'assets/flutter_assets/shaders/stretch_effect.frag': 17616,
  'assets/tpext/content.js': 9278,
  'assets/tpext/manifest.json': 1116,
  'assets/tpext/rzp.js': 7196,
  'assets/tpext/upi.js': 1084,
};
