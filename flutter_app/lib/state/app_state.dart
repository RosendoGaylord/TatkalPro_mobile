// Connects verified P3/P9/P11 persistence schema (`cfg_secure`, legacy `cfg`
// migration, `extra_trains`, R7019/R7022/R7023/R7026/R14918/R17496) to the
// executable Flutter recovery app using ChangeNotifier.
//
// P11.1 hardening (compatibility layer in `settings_patch.dart`, separate from
// the original recovered codec `source/lib/settings.dart`):
// - `md` stores booking mode (`manual`/`auto`); unresolved `mo` is preserved untouched.
// - `wv` stores site (`OLD`/`NEW`); `ui` stores UPI ID only (never site).
// - Targeted setters patch ONLY edited keys so unknown top-level keys, untouched
//   provider (`pm`), untouched quota (`q`), leading zeros (`tr`), and extra fields
//   on passenger rows survive unrelated edits.
// - Legacy `cfg` is migrated ONLY when valid JSON map AND read-back verified
//   after writing `cfg_secure`. Corrupt/unreadable stores set `writesBlocked = true`
//   and refuse destructive overwrites.
// - `tp_license_v1` is preserved completely untouched (no bypass).
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/catalog_loader.dart';
import '../domain/recovered_models.dart';
import '../platform/native_adapters.dart';
import '../screens/passenger_form_screen.dart';
import 'settings_patch.dart';

abstract interface class SecureKeyValueStore {
  String? read(String key, {Map<String, String>? options});
  void write(String key, String value, {Map<String, String>? options});
  void delete(String key, {Map<String, String>? options});
}

/// Offline test fixture only — not persistent device storage.
class InMemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> _data = <String, String>{};
  Map<String, String>? lastOptions;

  @override
  String? read(String key, {Map<String, String>? options}) {
    lastOptions = options;
    return _data[key];
  }

  @override
  void write(String key, String value, {Map<String, String>? options}) {
    lastOptions = options;
    _data[key] = value;
  }

  @override
  void delete(String key, {Map<String, String>? options}) {
    lastOptions = options;
    _data.remove(key);
  }
}

/// Offline test fixture for `AsyncSecureKeyValueStore`.
class InMemoryAsyncSecureStore implements AsyncSecureKeyValueStore {
  final Map<String, String> data = <String, String>{};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async {
    data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    data.remove(key);
  }
}

/// Offline test fixture for `AsyncPreferencesStore` (`extra_trains`).
class InMemoryPreferencesStore implements AsyncPreferencesStore {
  final Map<String, List<String>> data = <String, List<String>>{};

  @override
  Future<List<String>> readStringList(String key) async =>
      List<String>.from(data[key] ?? const <String>[]);

  @override
  Future<void> writeStringList(String key, List<String> value) async {
    data[key] = List<String>.from(value);
  }
}

/// Exact `R7019` / `R7023` / `R7026` / `R17496` schema constants.
abstract final class RecoveredStorageSchema {
  static const String settingsKey = 'cfg_secure';
  static const String legacySettingsKey = 'cfg'; // R14918 migration source
  static const String extraTrainsKey = 'extra_trains'; // R17496 / R08897
  static const String licenseKey = 'tp_license_v1'; // preserved untouched
  static const List<String> settingsKeys = <String>[
    'u',
    'p',
    'f',
    't',
    'dd',
    'tr',
    'cl',
    'q',
    'mo',
    'pm',
    'cn',
    'ce',
    'cv',
    'cna',
    'ui',
    'nb',
    'wv',
    'bv',
    'wf',
    'um',
    'md',
    'sd',
    'pax',
  ];

  /// Original APK `R7023` AndroidOptions reference map.
  static Map<String, String> androidOptions() => const <String, String>{
    'encryptedSharedPreferences': 'false',
    'resetOnError': 'true',
    'keyCipherAlgorithm': 'RSA_ECB_PKCS1Padding',
    'storageCipherAlgorithm': 'AES_CBC_PKCS7Padding',
    'sharedPreferencesName': '',
    'preferencesKeyPrefix': '',
  };
}

class AppStateController extends ChangeNotifier {
  AppStateController({
    required this.store,
    this.asyncSecureStore,
    this.preferencesStore,
  });

  final SecureKeyValueStore store;
  final AsyncSecureKeyValueStore? asyncSecureStore;
  final AsyncPreferencesStore? preferencesStore;

  bool initialized = false;
  bool writesBlocked = false;
  String? lastPersistenceError;
  Future<void> _pendingWrite = Future<void>.value();

  bool hasIrctcAccount = false;
  bool hasPaymentMethod = false;
  String bookingMode = 'manual'; // R8770 key 'md' ('manual' | 'auto')
  String bookingSite = 'IRCTC NEW'; // derived from 'wv' ('OLD' | 'NEW')
  String fromStation = ''; // key 'f'
  String toStation = ''; // key 't'
  String journeyDate = ''; // key 'dd'
  String trainNumber = ''; // key 'tr'
  String travelClass = '3A'; // key 'cl'
  String quota = 'TATKAL'; // R8770 default 'TATKAL' (key 'q')
  String paymentProvider = 'PHONEPE'; // normalized view of key 'pm' (R08771)
  String upiMode = 'APP'; // key 'um' ('APP' | 'QR' | 'ID')
  String upiId = ''; // key 'ui'
  int scheduleDelay = 10; // key 'sd' (clamped -60..59)
  bool walletFlag = false; // key 'wf'
  final List<RecoveredPassenger> passengers = <RecoveredPassenger>[];
  final List<String> extraTrains = <String>[];

  /// Loads `cfg_secure` (with verified legacy `cfg` migration) and `extra_trains`
  /// from async device storage adapters. Safe against read/write failures,
  /// corrupt JSON, and repeated initialization.
  Future<void> initFromDevice() async {
    writesBlocked = false;
    lastPersistenceError = null;
    try {
      final sec = asyncSecureStore;
      if (sec != null) {
        final secureRaw = await sec.read(RecoveredStorageSchema.settingsKey);
        final legacyRaw = await sec.read(
          RecoveredStorageSchema.legacySettingsKey,
        );

        final hasSecure = secureRaw != null && secureRaw.isNotEmpty;
        final hasLegacy = legacyRaw != null && legacyRaw.isNotEmpty;

        if (hasSecure) {
          final parsedSecure = _tryDecodeMap(secureRaw);
          if (parsedSecure == null) {
            // Corrupt cfg_secure: NEVER delete legacy cfg and block writes.
            writesBlocked = true;
            lastPersistenceError = 'Corrupt cfg_secure payload; legacy data preserved and writes blocked.';
          } else {
            store.write(
              RecoveredStorageSchema.settingsKey,
              secureRaw,
              options: RecoveredStorageSchema.androidOptions(),
            );
            if (legacyRaw != null) {
              // cfg_secure is already valid JSON map; safe to retire legacy cfg.
              await sec.delete(RecoveredStorageSchema.legacySettingsKey);
            }
          }
        } else if (hasLegacy) {
          final parsedLegacy = _tryDecodeMap(legacyRaw);
          if (parsedLegacy == null) {
            // Invalid legacy JSON: do NOT migrate and do NOT delete legacy cfg.
            writesBlocked = true;
            lastPersistenceError = 'Invalid legacy cfg JSON; migration aborted and original preserved.';
          } else {
            await sec.write(RecoveredStorageSchema.settingsKey, legacyRaw);
            final verify = await sec.read(RecoveredStorageSchema.settingsKey);
            if (verify == legacyRaw) {
              store.write(
                RecoveredStorageSchema.settingsKey,
                legacyRaw,
                options: RecoveredStorageSchema.androidOptions(),
              );
              await sec.delete(RecoveredStorageSchema.legacySettingsKey);
            } else {
              // Read-back mismatch: keep legacy cfg intact and block writes.
              writesBlocked = true;
              lastPersistenceError =
                  'Migration verification failed; legacy cfg preserved.';
            }
          }
        }
      }
      final prefs = preferencesStore;
      if (prefs != null) {
        final rows = await prefs.readStringList(
          RecoveredStorageSchema.extraTrainsKey,
        );
        extraTrains
          ..clear()
          ..addAll(rows.take(CatalogLoader.maxExtraTrains));
      }
    } catch (e) {
      writesBlocked = true;
      lastPersistenceError = '$e';
    }
    if (!writesBlocked) {
      restore();
    }
    initialized = true;
    notifyListeners();
  }

  /// Awaits any queued async writes to `FlutterSecureStorage` / `SharedPreferences`.
  Future<void> flush() => _pendingWrite;

  void _queueAsyncWrite(String payload) {
    final sec = asyncSecureStore;
    if (sec == null || writesBlocked) return;
    _pendingWrite = _pendingWrite.then((_) async {
      if (writesBlocked) return;
      try {
        await sec.write(RecoveredStorageSchema.settingsKey, payload);
        lastPersistenceError = null;
      } catch (e) {
        lastPersistenceError = '$e';
      }
    });
  }

  void _queueExtraTrainsWrite() {
    final prefs = preferencesStore;
    if (prefs == null) return;
    final snapshot = List<String>.from(extraTrains);
    _pendingWrite = _pendingWrite.then((_) async {
      try {
        await prefs.writeStringList(
          RecoveredStorageSchema.extraTrainsKey,
          snapshot,
        );
        lastPersistenceError = null;
      } catch (e) {
        lastPersistenceError = '$e';
      }
    });
  }

  void _persistPatch(Map<String, Object?> updated) {
    if (writesBlocked) return;
    final encoded = jsonEncode(updated);
    store.write(
      RecoveredStorageSchema.settingsKey,
      encoded,
      options: RecoveredStorageSchema.androidOptions(),
    );
    _queueAsyncWrite(encoded);
  }

  Map<String, Object?>? _priorForPatch() {
    if (writesBlocked) return null;
    final raw = store.read(
      RecoveredStorageSchema.settingsKey,
      options: RecoveredStorageSchema.androidOptions(),
    );
    if (raw == null || raw.isEmpty) return <String, Object?>{};
    final decoded = _tryDecodeMap(raw);
    if (decoded == null) {
      writesBlocked = true;
      lastPersistenceError =
          'Corrupt cfg_secure detected before write; overwrite aborted.';
      return null;
    }
    return decoded;
  }

  String accountName = '';

  void swapStations() {
    final prior = _priorForPatch();
    if (prior == null) return;
    final previousFrom = fromStation;
    fromStation = toStation;
    toStation = previousFrom;
    _persistPatch(patchSettingsMap(prior, from: fromStation, to: toStation));
    notifyListeners();
  }

  bool saveAccount(String name, String password, String site) {
    final prior = _priorForPatch();
    if (prior == null || name.trim().isEmpty || asyncSecureStore == null)
      return false;
    if (password.isEmpty &&
        (prior['u'] != name.trim() ||
            prior['p'] is! String ||
            prior['p'] == ''))
      return false;
    accountName = name.trim();
    bookingSite = site;
    hasIrctcAccount = true;
    _persistPatch({
      ...prior,
      'u': accountName,
      if (password.isNotEmpty) 'p': password,
      'wv': site == 'IRCTC OLD' ? 'OLD' : 'NEW',
    });
    notifyListeners();
    return true;
  }

  void toggleIrctcAccount() {
    hasIrctcAccount = !hasIrctcAccount;
    notifyListeners();
  }

  void togglePaymentMethod() {
    hasPaymentMethod = !hasPaymentMethod;
    final prior = _priorForPatch();
    if (prior != null) {
      _persistPatch(
        patchSettingsMap(
          prior,
          paymentProvider: hasPaymentMethod ? paymentProvider : '',
        ),
      );
    }
    notifyListeners();
  }

  void setPaymentPreferences({
    required String provider,
    required String mode,
    String? id,
    bool? wallet,
  }) {
    final normalizedProvider = normalizeSavedProvider(provider);
    final validMode = upiModes.contains(mode) ? mode : 'APP';
    if (wallet != null) walletFlag = wallet;
    paymentProvider = normalizedProvider;
    upiMode = validMode;
    if (id != null) upiId = id.trim();
    hasPaymentMethod = true;
    final prior = _priorForPatch();
    if (prior != null) {
      _persistPatch(
        patchSettingsMap(
          prior,
          walletFlag: wallet,
          paymentProvider: normalizedProvider,
          upiMode: validMode,
          upiId: id?.trim(),
        ),
      );
    }
    notifyListeners();
  }

  void setBookingMode(String mode) {
    final normalized = mode == 'auto' ? 'auto' : 'manual';
    bookingMode = normalized;
    final prior = _priorForPatch();
    if (prior != null) {
      // ONLY writes 'md' — leaves unresolved 'mo' completely untouched.
      _persistPatch(patchSettingsMap(prior, mode: normalized));
    }
    notifyListeners();
  }

  void setBookingSite(String site) {
    bookingSite = site;
    final wv = site == 'IRCTC OLD' ? 'OLD' : 'NEW';
    final prior = _priorForPatch();
    if (prior != null) {
      // ONLY writes 'wv' — leaves 'ui' (UPI ID) completely untouched.
      _persistPatch(patchSettingsMap(prior, siteWv: wv));
    }
    notifyListeners();
  }

  void setFromStation(String code) {
    final normalized = normalizeStationCode(code);
    fromStation = normalized;
    final prior = _priorForPatch();
    if (prior != null) {
      _persistPatch(patchSettingsMap(prior, from: normalized));
    }
    notifyListeners();
  }

  void setToStation(String code) {
    final normalized = normalizeStationCode(code);
    toStation = normalized;
    final prior = _priorForPatch();
    if (prior != null) {
      _persistPatch(patchSettingsMap(prior, to: normalized));
    }
    notifyListeners();
  }

  void setJourneyDate(String isoDate) {
    final trimmed = isoDate.trim();
    journeyDate = trimmed;
    final prior = _priorForPatch();
    if (prior != null) {
      _persistPatch(patchSettingsMap(prior, journeyDate: trimmed));
    }
    notifyListeners();
  }

  void setScheduleDelay(int seconds) {
    final clamped = seconds.clamp(-60, 59);
    scheduleDelay = clamped;
    final prior = _priorForPatch();
    if (prior != null) {
      _persistPatch(patchSettingsMap(prior, scheduleDelay: clamped));
    }
    notifyListeners();
  }

  void setTrainSelection(
    String train, {
    String? travelCls,
    String? q,
    String? trainName,
  }) {
    final trimmed = train.trim();
    trainNumber = trimmed;
    if (travelCls != null) travelClass = travelCls;
    if (q != null) quota = q;
    if (trainName != null &&
        trainName.trim().isNotEmpty &&
        trimmed.isNotEmpty) {
      saveExtraTrain(trimmed, trainName.trim());
    }
    final prior = _priorForPatch();
    if (prior != null) {
      _persistPatch(
        patchSettingsMap(
          prior,
          train: trimmed,
          travelClass: travelCls,
          quota: q,
        ),
      );
    }
    notifyListeners();
  }

  /// Matches `R17496` / `R08897` (`extra_trains`, deduplicated, max 200).
  void saveExtraTrain(String code, String name) {
    final c = code.trim();
    final n = name.trim();
    if (c.isEmpty || n.isEmpty) return;
    extraTrains.removeWhere((row) => row.startsWith('$c|'));
    extraTrains.insert(0, '$c|$n');
    if (extraTrains.length > CatalogLoader.maxExtraTrains) {
      extraTrains.removeRange(CatalogLoader.maxExtraTrains, extraTrains.length);
    }
    _queueExtraTrainsWrite();
  }

  /// Enforces `R07064` / `R07065` max 6 passengers. Returns `true` if added.
  bool addPassenger(RecoveredPassenger pax) {
    if (passengers.length >= PassengerFormOptions.maxPassengers) return false;
    final prior = _priorForPatch();
    if (prior == null) {
      notifyListeners();
      return false;
    }
    final rows = cloneRawPassengerRows(prior)..add(mergePassengerRow(pax));
    passengers.add(pax);
    _persistPatch(patchSettingsMap(prior, passengers: rows));
    notifyListeners();
    return true;
  }

  /// Merges updated fields into the target passenger row, preserving any
  /// unknown extra keys on that row and all untouched rows verbatim.
  /// Validates visible-to-physical slot mapping BEFORE mutating UI state.
  void updatePassenger(int index, RecoveredPassenger pax) {
    if (index < 0 || index >= passengers.length) return;
    final prior = _priorForPatch();
    if (prior == null) {
      notifyListeners();
      return;
    }
    final rows = cloneRawPassengerRows(prior);
    final slots = _visibleSlots(rows);
    if (slots.length != passengers.length || index >= slots.length) {
      _mappingError();
      return;
    }
    final slot = slots[index];
    rows[slot] = mergePassengerRow(
      pax,
      existingRow: rows[slot] as Map<dynamic, dynamic>,
    );
    passengers[index] = pax;
    _persistPatch(patchSettingsMap(prior, passengers: rows));
    notifyListeners();
  }

  /// Removes the physical row corresponding to visible `index`.
  /// Validates mapping BEFORE mutating UI state and re-syncs visible rows from
  /// the updated raw list so overflow records (>6 valid rows) never cause drift.
  void removePassenger(int index) {
    if (index < 0 || index >= passengers.length) return;
    final prior = _priorForPatch();
    if (prior == null) {
      notifyListeners();
      return;
    }
    final rows = cloneRawPassengerRows(prior);
    final slots = _visibleSlots(rows);
    if (slots.length != passengers.length || index >= slots.length) {
      _mappingError();
      return;
    }
    rows.removeAt(slots[index]);
    _syncPassengersFromRows(rows);
    _persistPatch(patchSettingsMap(prior, passengers: rows));
    notifyListeners();
  }

  /// Compatibility full-save helper. Preserves unknown top-level keys, leaves
  /// unresolved `mo` untouched, and merges passenger rows rather than dropping
  /// unknown extra passenger fields. Respects `writesBlocked`.
  void save() {
    final prior = _priorForPatch();
    if (prior == null) return;
    final existingRows = cloneRawPassengerRows(prior);
    final mergedRows = List<Object?>.of(existingRows);
    final slots = _visibleSlots(existingRows);
    if (slots.length != passengers.length && existingRows.isNotEmpty) {
      _mappingError();
      return;
    }
    for (var i = 0; i < passengers.length; i++) {
      if (existingRows.isEmpty) {
        mergedRows.add(mergePassengerRow(passengers[i]));
      } else {
        final slot = slots[i];
        mergedRows[slot] = mergePassengerRow(
          passengers[i],
          existingRow: existingRows[slot] as Map<dynamic, dynamic>,
        );
      }
    }
    _persistPatch(
      patchSettingsMap(
        prior,
        from: fromStation,
        to: toStation,
        journeyDate: journeyDate,
        train: trainNumber,
        travelClass: travelClass,
        quota: quota,
        mode: bookingMode,
        siteWv: bookingSite == 'IRCTC OLD' ? 'OLD' : 'NEW',
        paymentProvider: hasPaymentMethod ? paymentProvider : '',
        upiMode: upiModes.contains(upiMode) ? upiMode : 'APP',
        upiId: upiId,
        walletFlag: walletFlag,
        scheduleDelay: scheduleDelay.clamp(-60, 59),
        passengers: mergedRows,
      ),
    );
  }

  /// Restores state from `cfg_secure` (never silently deletes corrupt/legacy data).
  void restore() {
    final raw = store.read(
      RecoveredStorageSchema.settingsKey,
      options: RecoveredStorageSchema.androidOptions(),
    );
    Map<String, Object?>? map;
    if (raw != null && raw.isNotEmpty) {
      map = _tryDecodeMap(raw);
      if (map == null) {
        writesBlocked = true;
        lastPersistenceError =
            'Corrupt cfg_secure payload; restore skipped and writes blocked.';
        return;
      }
    } else {
      final legacy = store.read(
        RecoveredStorageSchema.legacySettingsKey,
        options: RecoveredStorageSchema.androidOptions(),
      );
      if (legacy != null && legacy.isNotEmpty) {
        map = _tryDecodeMap(legacy);
        if (map == null) {
          writesBlocked = true;
          lastPersistenceError = 'Invalid legacy cfg JSON; restore skipped and original preserved.';
          return;
        }
        store.write(
          RecoveredStorageSchema.settingsKey,
          legacy,
          options: RecoveredStorageSchema.androidOptions(),
        );
        final verify = store.read(
          RecoveredStorageSchema.settingsKey,
          options: RecoveredStorageSchema.androidOptions(),
        );
        if (verify == legacy) {
          store.delete(
            RecoveredStorageSchema.legacySettingsKey,
            options: RecoveredStorageSchema.androidOptions(),
          );
        } else {
          writesBlocked = true;
          lastPersistenceError = 'Sync legacy migration verification failed; legacy cfg preserved.';
          return;
        }
      }
    }
    if (map == null || map.isEmpty) return;

    accountName = map['u'] is String ? map['u'] as String : '';
    hasIrctcAccount =
        accountName.isNotEmpty && map['p'] is String && map['p'] != '';
    fromStation = normalizeStationCode((map['f'] as String?) ?? '');
    toStation = normalizeStationCode((map['t'] as String?) ?? '');
    journeyDate = (map['dd'] as String?) ?? '';
    trainNumber = (map['tr'] as String?) ?? '';
    travelClass = (map['cl'] as String?) ?? '3A';
    quota = (map['q'] as String?) ?? 'TATKAL';
    // Exact R8770 rule: read booking mode from 'md' ONLY ('mo' stays opaque).
    final rawMd = map['md'];
    bookingMode = rawMd == 'manual'
        ? 'manual'
        : rawMd == 'auto'
        ? 'auto'
        : 'manual';
    final rawWv = (map['wv'] as String?) ?? 'NEW';
    bookingSite = (rawWv == 'OLD' || rawWv == 'IRCTC OLD')
        ? 'IRCTC OLD'
        : 'IRCTC NEW';
    final rawPm = (map['pm'] as String?) ?? '';
    hasPaymentMethod = rawPm.isNotEmpty;
    paymentProvider = rawPm.isNotEmpty
        ? normalizeSavedProvider(rawPm)
        : 'PHONEPE';
    upiId = (map['ui'] as String?) ?? '';
    final rawUm = (map['um'] as String?) ?? '';
    upiMode = upiModes.contains(rawUm)
        ? rawUm
        : (upiId.trim().isEmpty ? 'APP' : 'ID');
    walletFlag = map['wf'] == true;
    scheduleDelay = ((map['sd'] as num?)?.toInt() ?? 10).clamp(-60, 59);
    final rawPax = map['pax'];
    if (rawPax is List) {
      _syncPassengersFromRows(rawPax);
    } else {
      passengers.clear();
    }
    notifyListeners();
  }

  void _syncPassengersFromRows(List<Object?> rows) {
    passengers.clear();
    for (final slot in _visibleSlots(rows)) {
      final item = rows[slot] as Map<dynamic, dynamic>;
      final name = item['name'] as String;
      final age = _parseEligibleAge(item['age'])!;
      passengers.add(
        RecoveredPassenger(
          fullName: name,
          age: age,
          gender: (item['gender'] as String?) ?? 'M',
          berth: PassengerFormOptions.normalizeBerth(
            (item['berth'] as String?) ?? 'LB',
          ),
          catering: PassengerFormOptions.normalizeCatering(
            (item['catering'] as String?) ?? 'Veg',
          ),
        ),
      );
    }
  }

  void _mappingError() {
    writesBlocked = true;
    lastPersistenceError = 'Passenger mapping changed. Reload before editing.';
    notifyListeners();
  }

  static int? _parseEligibleAge(Object? ageRaw) {
    final age = ageRaw is int ? ageRaw : int.tryParse('$ageRaw');
    if (age == null || age < 1 || age > 125) return null;
    return age;
  }

  // Use the same eligibility rule as restore, keeping physical row offsets.
  static List<int> _visibleSlots(List<Object?> rows) {
    final slots = <int>[];
    for (var i = 0; i < rows.length; i++) {
      if (slots.length >= PassengerFormOptions.maxPassengers) break;
      final row = rows[i];
      if (row is! Map) continue;
      final name = row['name'];
      if (name is String &&
          name.isNotEmpty &&
          _parseEligibleAge(row['age']) != null) {
        slots.add(i);
      }
    }
    return slots;
  }

  // Check types consumed by restore before legacy migration can delete anything.
  static bool _readable(Map<String, Object?> m) {
    for (final k in const [
      'f',
      't',
      'dd',
      'tr',
      'cl',
      'q',
      'wv',
      'pm',
      'ui',
      'um',
    ]) {
      if (m[k] != null && m[k] is! String) return false;
    }
    final delay = m['sd'];
    if (delay != null && (delay is! num || !delay.isFinite)) return false;
    final rows = m['pax'];
    if (rows == null) return true;
    if (rows is! List) return false;
    for (final row in rows.whereType<Map>()) {
      for (final k in const ['name', 'gender', 'berth', 'catering']) {
        if (row[k] != null && row[k] is! String) return false;
      }
    }
    return true;
  }

  static Map<String, Object?>? _tryDecodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?> && _readable(decoded)) return decoded;
      return null;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
