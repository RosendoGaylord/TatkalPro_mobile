// Binary-evidenced domain models & constants recovered across P3–P11.
// No credentials, tokens, device IDs, or personal contact literals are stored here.
import 'package:flutter/material.dart';

/// Station code aliases verified in `R06822`.
const Map<String, String> stationAliases = <String, String>{
  'CSTM': 'CSMT',
  'ALD': 'PRYJ',
  'MGS': 'DDU',
  'HBJ': 'RKMP',
  'JHS': 'VGLJ',
};

/// `R06822` normalizer.
String normalizeStationCode(String input) {
  final code = input.trim().toUpperCase();
  return stationAliases[code] ?? code;
}

/// Payment provider codes verified in `R08771` & `R07012`.
const List<String> paymentProviderCodes = <String>[
  'UPI',
  'PHONEPE',
  'RAZORPAY',
  'PAYTM',
  'PAYTM_UPI',
  'PAYU',
  'GOOGLEPAY',
  'AMAZONPAY',
];

const List<String> cardAndWalletProviderCodes = <String>[
  'CREDIT_CARD',
  'DEBIT_CARD',
  'EWALLET_CC',
  'EWALLET_DC',
  'EWALLET_UPI',
];

const List<String> retainedUpiProviders = <String>['PHONEPE', 'GOOGLEPAY'];
const Set<String> upiModes = <String>{'APP', 'QR', 'ID'};

/// `R08771` normalization (non-retained UPI providers collapse to `PHONEPE`).
String normalizeSavedProvider(String code) =>
    paymentProviderCodes.contains(code) && !retainedUpiProviders.contains(code)
        ? 'PHONEPE'
        : code;

/// `R07012` display grouping.
String paymentDisplayGroup(String code) => paymentProviderCodes.contains(code)
    ? 'UPI'
    : code.startsWith('EWALLET_')
        ? 'TOPUP'
        : code;

/// Exact dropdown lists verified from `bHg` `R7061` pool constants (`p11_r7061_options.json`).
abstract final class PassengerFormOptions {
  static const int maxPassengers = 6; // R07064 / R07065
  static const List<String> genderCodes = <String>['M', 'F', 'T'];
  static const List<String> berthCodes = <String>[
    'LB',
    'MB',
    'UB',
    'SL',
    'SU',
    'NO',
  ];
  static const List<String> cateringOptions = <String>[
    'Veg',
    'Non-Veg',
    'Jain Meal',
    'Veg (Diabetic)',
    'Non Veg (Diabetic)',
    'No meal',
  ];

  static String normalizeBerth(String raw) {
    final upper = raw.trim().toUpperCase();
    if (berthCodes.contains(upper)) return upper;
    return 'LB';
  }

  /// Accepts both full `R7061` labels and earlier short codes (`V`/`N`).
  static String normalizeCatering(String raw) {
    if (cateringOptions.contains(raw)) return raw;
    switch (raw.trim().toUpperCase()) {
      case 'V':
      case 'VEG':
        return 'Veg';
      case 'N':
      case 'NON-VEG':
      case 'NON VEG':
        return 'Non-Veg';
      case 'J':
      case 'JAIN':
        return 'Jain Meal';
      case 'NO':
      case 'NO MEAL':
        return 'No meal';
      default:
        return 'Veg';
    }
  }
}

/// Exact `QB@dart:ui` ARGB colors extracted in P11 from `work/p2/dart/unboxed.tsv`
/// and branch-verified against `R8853` (`0x46b75c..0x46bac4`).
abstract final class SeatStatusColors {
  static const Color avlBg = Color(0xFFE3F6EA); // P11288 / oid 41729
  static const Color avlFg = Color(0xFF166534); // P11301 / oid 41726

  static const Color wlBg = Color(0xFFFFF1E0); // P11290 / oid 41728
  static const Color wlFg = Color(0xFF9A3412); // P11302 / oid 41725

  static const Color noBg = Color(0xFFFDE8E8); // P11291 / oid 41727
  static const Color noFg = Color(0xFF991B1B); // P11303 / oid 41724

  static const Color otherBg = Color(0xFFF6F8FC); // P6630 / oid 41636
  static const Color otherFg = Color(0xFF14213D); // P6622 / oid 41614

  static ({Color bg, Color fg}) forBucket(String bucket) {
    switch (bucket) {
      case 'avl':
        return (bg: avlBg, fg: avlFg);
      case 'wl':
        return (bg: wlBg, fg: wlFg);
      case 'no':
        return (bg: noBg, fg: noFg);
      default:
        return (bg: otherBg, fg: otherFg);
    }
  }
}

/// `R7808` / `R7821` / `R7832` PNR helpers (`kIg`).
abstract final class PnrRules {
  static const String tenDigitHint =
      'PNR is 10 digits — it is on the top left of the ticket.';
  static const String tenDigitError = 'A PNR has 10 digits — please check it';

  static bool isValidPnr(String input) =>
      RegExp(r'^\d{10}$').hasMatch(input.trim());

  /// Matches `R7808` bucket priority (`CAN`, `RAC`, `WL`, `CNF`).
  static String classifyStatus(String raw) {
    final s = raw.trim().toUpperCase();
    if (s.contains('CAN')) return 'CAN';
    if (s.contains('RAC')) return 'RAC';
    if (s.contains('WL')) return 'WL';
    if (s.contains('CNF')) return 'CNF';
    return 'OTHER';
  }
}

/// `bUg` (`R9499`, `R9503`, `R9506`) cancel confirmation formatting.
abstract final class CancelPnrFormatter {
  static String selectorTitle(String pnr) =>
      'Which passengers to cancel? (PNR $pnr)';

  static String allLabel(int count) => 'All $count passengers';

  static String onlyLabel(List<String> names) => 'Only: ${names.join(', ')}';

  static String confirmationBody({
    required String pnr,
    String irctcMessage = '',
    String refundShown = '',
  }) {
    final parts = <String>['Cancel PNR $pnr?'];
    if (irctcMessage.isNotEmpty) parts.add('IRCTC says: $irctcMessage');
    if (refundShown.isNotEmpty) parts.add('Refund shown: ₹$refundShown');
    parts.add('Cancelling cannot be undone.');
    return parts.join('\n\n');
  }
}

/// `hUg` (`R9535` / `R9537`) UPI payment URI amount parser (`am` / `amt`).
abstract final class UpiAmountParser {
  static String? extractAmount(String rawUri) {
    final uri = Uri.tryParse(rawUri.trim());
    if (uri == null) return null;
    final am = uri.queryParameters['am']?.trim();
    if (am != null && am.isNotEmpty) return am;
    final amt = uri.queryParameters['amt']?.trim();
    if (amt != null && amt.isNotEmpty) return amt;
    return null;
  }
}

/// `mUg` (`R6823` / `R6848`) passenger JS serializers.
abstract final class PassengerJsFormatter {
  static String _esc(String v) =>
      v.replaceAll(r'\', r'\\').replaceAll('"', r'\"');

  static String expandGender(String code) {
    if (code == 'M') return 'Male';
    if (code == 'F') return 'Female';
    return 'Transgender';
  }

  static String withExpandedGender({
    required String name,
    required String age,
    required String genderCode,
    required String berth,
    required String catering,
  }) =>
      '{name:"${_esc(name)}",age:"${_esc(age)}",gender:"${_esc(expandGender(genderCode))}",berth:"${_esc(berth)}",catering:"${_esc(catering)}"}';
}

/// Non-personal public URL constants verified from `eUg` (`R8741`) & `vTg` (`R11240`, `R11244`).
/// Support email/phone values are intentionally omitted/redacted.
abstract final class PublicAppLinks {
  static const String homeUrl = 'https://tatkalpro-android.netlify.app/';
  static const String howToUrl = 'https://tatkalpro-android.netlify.app/#howto';
  static const String buyBaseUrl = 'https://tatkalpro-android-buy.netlify.app/';
  static const String deviceIdQueryKey = 'did';
}

/// `xUg` (`R8610`, `R8972`) update & install-unknown-apps prompt constants.
abstract final class UpdatePromptStrings {
  static const String title = 'Update available';
  static const String unknownAppsMessage =
      'Allow "Install unknown apps" for TatkalPro in the screen that opened, then come back and tap Update again.';
}
