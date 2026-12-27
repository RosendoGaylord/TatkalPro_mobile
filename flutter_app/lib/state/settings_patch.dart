// Recovery compatibility layer — SEPARATE from the original recovered codec
// (`source/lib/settings.dart`, R08770/R07026/R06256).
//
// Applies ONLY explicit field updates to an existing `cfg_secure` JSON map so:
// - Unknown/unresolved top-level keys (e.g. `mo`, future fields) are preserved.
// - Untouched provider (`pm`), UPI (`ui`), site (`wv`), quota (`q`), and
//   passenger rows (`pax`) are never clobbered by unrelated planner edits.
// - Editing a passenger merges into that row's existing map, preserving extra keys.
import '../domain/recovered_models.dart';
import '../screens/passenger_form_screen.dart';

/// Merges explicit top-level `cfg_secure` edits without dropping unknown keys.
/// Matches `md` = booking mode (`'manual'`|`'auto'`); NEVER touches `mo` or `ui`
/// unless explicitly passed.
Map<String, Object?> patchSettingsMap(
  Map<String, Object?> prior, {
  String? from,
  String? to,
  String? journeyDate,
  String? train,
  String? travelClass,
  String? quota,
  String? mode,
  String? siteWv,
  String? paymentProvider,
  String? upiMode,
  String? upiId,
  int? scheduleDelay,
  bool? walletFlag,
  List<Object?>? passengers,
}) {
  if (mode != null && mode != 'manual' && mode != 'auto') {
    throw ArgumentError.value(mode, 'mode', 'Expected "manual" or "auto"');
  }
  final next = <String, Object?>{...prior};
  if (from != null) next['f'] = normalizeStationCode(from);
  if (to != null) next['t'] = normalizeStationCode(to);
  if (journeyDate != null) next['dd'] = journeyDate.trim();
  if (train != null) next['tr'] = train.trim();
  if (travelClass != null) next['cl'] = travelClass;
  if (quota != null) next['q'] = quota;
  if (mode != null) next['md'] = mode;
  if (siteWv != null) next['wv'] = siteWv;
  if (paymentProvider != null) next['pm'] = paymentProvider;
  if (upiMode != null) next['um'] = upiMode;
  if (upiId != null) next['ui'] = upiId;
  if (scheduleDelay != null) next['sd'] = scheduleDelay.clamp(-60, 59);
  if (walletFlag != null) next['wf'] = walletFlag;
  if (passengers != null) next['pax'] = passengers;
  return next;
}

/// Converts a `RecoveredPassenger` into the 5 known `R06256` keys, optionally
/// merging over an existing raw passenger map to preserve unknown extra fields.
Map<String, Object?> mergePassengerRow(
  RecoveredPassenger pax, {
  Map<dynamic, dynamic>? existingRow,
}) {
  return <String, Object?>{
    if (existingRow != null)
      for (final entry in existingRow.entries) '${entry.key}': entry.value,
    'name': pax.fullName,
    'age': pax.age,
    'gender': pax.gender,
    'berth': PassengerFormOptions.normalizeBerth(pax.berth),
    'catering': PassengerFormOptions.normalizeCatering(pax.catering),
  };
}

/// Clones existing raw passenger rows (preserving non-map entries verbatim if any).
List<Object?> cloneRawPassengerRows(Map<String, Object?> prior) {
  final raw = prior['pax'];
  if (raw is! List) return <Object?>[];
  return raw.map((item) {
    if (item is Map) {
      return <String, Object?>{
        for (final entry in item.entries) '${entry.key}': entry.value,
      };
    }
    return item;
  }).toList();
}
