// Connects verified P3/P9/P11 persistence schema (`cfg_secure`, legacy `cfg`
// migration, `extra_trains`, R7019/R7022/R7023/R7026/R14918/R17496) to the
// executable Flutter recovery app using ChangeNotifier.
//
// `InMemorySecureStore` and `InMemoryPreferencesStore` are preserved strictly
// for automated offline tests. At runtime, `main()` supplies real Android
// adapters (`FlutterSecureStorageAdapter` + `SharedPreferencesAdapter`).
// `tp_license_v1` is preserved completely untouched (no bypass).
import 'dart:convert';
import 'package:flutter/foundation.dart';

import '../data/catalog_loader.dart';
import '../domain/recovered_models.dart';
import '../platform/native_adapters.dart';
import '../screens/passenger_form_screen.dart';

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
    'u', 'p', 'f', 't', 'dd', 'tr', 'cl', 'q', 'mo', 'pm',
    'cn', 'ce', 'cv', 'cna', 'ui', 'nb', 'wv', 'bv', 'wf', 'um',
    'md', 'sd', 'pax',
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
  String? lastPersistenceError;
  Future<void> _pendingWrite = Future<void>.value();

  bool hasIrctcAccount = false;
  bool hasPaymentMethod = false;
  String bookingMode = 'manual'; // R8555 / R8557 ('md')
  String bookingSite = 'IRCTC NEW'; // R8561 / R8563 ('wv')
  String fromStation = ''; // key 'f'
  String toStation = ''; // key 't'
  String journeyDate = ''; // key 'dd'
  String trainNumber = ''; // key 'tr'
  String travelClass = '3A'; // key 'cl'
  String quota = 'TQ'; // key 'q'
  String paymentProvider = 'PHONEPE'; // key 'pm' (normalized via R08771)
  String upiMode = 'APP'; // key 'um' ('APP' | 'QR' | 'ID')
  String upiId = ''; // key 'ui'
  int scheduleDelay = 10; // key 'sd' (clamped -60..59)
  bool walletFlag = false; // key 'wf'
  final List<RecoveredPassenger> passengers = <RecoveredPassenger>[];
  final List<String> extraTrains = <String>[];

  /// Loads `cfg_secure` (with legacy `cfg` migration) and `extra_trains` from
  /// real async device storage adapters into the in-memory working copy.
  Future<void> initFromDevice() async {
    try {
      final sec = asyncSecureStore;
      if (sec != null) {
        final secureRaw = await sec.read(RecoveredStorageSchema.settingsKey);
        final legacyRaw =
            await sec.read(RecoveredStorageSchema.legacySettingsKey);
        if (secureRaw == null && legacyRaw != null && legacyRaw.isNotEmpty) {
          // R14918 / R07019 migration: cfg -> cfg_secure, remove legacy cfg
          await sec.write(RecoveredStorageSchema.settingsKey, legacyRaw);
          await sec.delete(RecoveredStorageSchema.legacySettingsKey);
          store.write(
            RecoveredStorageSchema.settingsKey,
            legacyRaw,
            options: RecoveredStorageSchema.androidOptions(),
          );
        } else if (secureRaw != null) {
          store.write(
            RecoveredStorageSchema.settingsKey,
            secureRaw,
            options: RecoveredStorageSchema.androidOptions(),
          );
          if (legacyRaw != null) {
            await sec.delete(RecoveredStorageSchema.legacySettingsKey);
          }
        }
      }
      final prefs = preferencesStore;
      if (prefs != null) {
        final rows =
            await prefs.readStringList(RecoveredStorageSchema.extraTrainsKey);
        extraTrains
          ..clear()
          ..addAll(rows.take(CatalogLoader.maxExtraTrains));
      }
      lastPersistenceError = null;
    } catch (e) {
      lastPersistenceError = '$e';
    }
    restore();
    initialized = true;
    notifyListeners();
  }

  /// Awaits any queued async writes to `FlutterSecureStorage` / `SharedPreferences`.
  Future<void> flush() => _pendingWrite;

  void _queueAsyncWrite(String payload) {
    final sec = asyncSecureStore;
    if (sec == null) return;
    _pendingWrite = _pendingWrite.then((_) async {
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

  void toggleIrctcAccount() {
    hasIrctcAccount = !hasIrctcAccount;
    notifyListeners();
  }

  void togglePaymentMethod() {
    hasPaymentMethod = !hasPaymentMethod;
    save();
    notifyListeners();
  }

  void setPaymentPreferences({
    required String provider,
    required String mode,
    String? id,
  }) {
    paymentProvider = normalizeSavedProvider(provider);
    upiMode = upiModes.contains(mode) ? mode : 'APP';
    if (id != null) upiId = id.trim();
    hasPaymentMethod = true;
    save();
    notifyListeners();
  }

  void setBookingMode(String mode) {
    bookingMode = mode == 'auto' ? 'auto' : 'manual';
    save();
    notifyListeners();
  }

  void setBookingSite(String site) {
    bookingSite = site;
    save();
    notifyListeners();
  }

  void setFromStation(String code) {
    fromStation = normalizeStationCode(code);
    save();
    notifyListeners();
  }

  void setToStation(String code) {
    toStation = normalizeStationCode(code);
    save();
    notifyListeners();
  }

  void setJourneyDate(String isoDate) {
    journeyDate = isoDate.trim();
    save();
    notifyListeners();
  }

  void setScheduleDelay(int seconds) {
    scheduleDelay = seconds.clamp(-60, 59);
    save();
    notifyListeners();
  }

  void setTrainSelection(
    String train, {
    String? travelCls,
    String? q,
    String? trainName,
  }) {
    trainNumber = train.trim();
    if (travelCls != null) travelClass = travelCls;
    if (q != null) quota = q;
    if (trainName != null && trainName.trim().isNotEmpty && trainNumber.isNotEmpty) {
      saveExtraTrain(trainNumber, trainName.trim());
    }
    save();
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
      extraTrains.removeRange(
        CatalogLoader.maxExtraTrains,
        extraTrains.length,
      );
    }
    _queueExtraTrainsWrite();
  }

  /// Enforces `R07064` / `R07065` max 6 passengers. Returns `true` if added.
  bool addPassenger(RecoveredPassenger pax) {
    if (passengers.length >= PassengerFormOptions.maxPassengers) return false;
    passengers.add(pax);
    save();
    notifyListeners();
    return true;
  }

  void updatePassenger(int index, RecoveredPassenger pax) {
    if (index < 0 || index >= passengers.length) return;
    passengers[index] = pax;
    save();
    notifyListeners();
  }

  void removePassenger(int index) {
    if (index < 0 || index >= passengers.length) return;
    passengers.removeAt(index);
    save();
    notifyListeners();
  }

  /// Persists the verified 23-field `cfg_secure` JSON map.
  void save() {
    final existing = _readMap();
    existing['f'] = fromStation;
    existing['t'] = toStation;
    existing['dd'] = journeyDate;
    existing['tr'] = trainNumber;
    existing['cl'] = travelClass;
    existing['q'] = quota;
    existing['mo'] = bookingMode;
    existing['md'] = bookingMode;
    existing['pm'] = hasPaymentMethod ? paymentProvider : '';
    existing['ui'] = upiId;
    existing['wv'] = bookingSite == 'IRCTC OLD' ? 'OLD' : 'NEW';
    existing['bv'] = 'IRCTC';
    existing['wf'] = walletFlag;
    existing['um'] = upiModes.contains(upiMode) ? upiMode : 'APP';
    existing['sd'] = scheduleDelay.clamp(-60, 59);
    existing['pax'] = passengers
        .map(
          (p) => <String, Object?>{
            'name': p.fullName,
            'age': p.age,
            'gender': p.gender,
            'berth': PassengerFormOptions.normalizeBerth(p.berth),
            'catering': PassengerFormOptions.normalizeCatering(p.catering),
          },
        )
        .toList();

    final filtered = <String, Object?>{};
    for (final k in RecoveredStorageSchema.settingsKeys) {
      if (existing.containsKey(k)) filtered[k] = existing[k];
    }
    final encoded = jsonEncode(filtered);
    store.write(
      RecoveredStorageSchema.settingsKey,
      encoded,
      options: RecoveredStorageSchema.androidOptions(),
    );
    _queueAsyncWrite(encoded);
  }

  /// Restores state from `cfg_secure` (including legacy `cfg` fallback).
  void restore() {
    var map = _readMap();
    if (map.isEmpty) {
      final legacy = store.read(
        RecoveredStorageSchema.legacySettingsKey,
        options: RecoveredStorageSchema.androidOptions(),
      );
      if (legacy != null && legacy.isNotEmpty) {
        try {
          final decoded = jsonDecode(legacy);
          if (decoded is Map) {
            map = Map<String, Object?>.from(decoded);
            store.write(
              RecoveredStorageSchema.settingsKey,
              legacy,
              options: RecoveredStorageSchema.androidOptions(),
            );
            store.delete(
              RecoveredStorageSchema.legacySettingsKey,
              options: RecoveredStorageSchema.androidOptions(),
            );
          }
        } on FormatException {
          return;
        }
      }
    }
    if (map.isEmpty) return;
    fromStation = normalizeStationCode((map['f'] as String?) ?? '');
    toStation = normalizeStationCode((map['t'] as String?) ?? '');
    journeyDate = (map['dd'] as String?) ?? '';
    trainNumber = (map['tr'] as String?) ?? '';
    travelClass = (map['cl'] as String?) ?? '3A';
    quota = (map['q'] as String?) ?? 'TQ';
    final rawMode = (map['md'] as String?) ?? (map['mo'] as String?) ?? 'manual';
    bookingMode = rawMode == 'auto' ? 'auto' : 'manual';
    final rawWv = (map['wv'] as String?) ?? 'NEW';
    bookingSite = (rawWv == 'OLD' || rawWv == 'IRCTC OLD')
        ? 'IRCTC OLD'
        : 'IRCTC NEW';
    final rawPm = (map['pm'] as String?) ?? '';
    hasPaymentMethod = rawPm.isNotEmpty;
    paymentProvider = rawPm.isNotEmpty ? normalizeSavedProvider(rawPm) : 'PHONEPE';
    upiId = (map['ui'] as String?) ?? '';
    final rawUm = (map['um'] as String?) ?? '';
    upiMode = upiModes.contains(rawUm)
        ? rawUm
        : (upiId.trim().isEmpty ? 'APP' : 'ID');
    walletFlag = map['wf'] == true;
    scheduleDelay = ((map['sd'] as num?)?.toInt() ?? 10).clamp(-60, 59);
    passengers.clear();
    final rawPax = map['pax'];
    if (rawPax is List) {
      for (final item in rawPax) {
        if (passengers.length >= PassengerFormOptions.maxPassengers) break;
        if (item is Map) {
          final name = (item['name'] as String?) ?? '';
          final ageRaw = item['age'];
          final age = ageRaw is int ? ageRaw : int.tryParse('$ageRaw') ?? 0;
          if (name.isNotEmpty && age >= 1 && age <= 125) {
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
      }
    }
    notifyListeners();
  }

  Map<String, Object?> _readMap() {
    final raw = store.read(
      RecoveredStorageSchema.settingsKey,
      options: RecoveredStorageSchema.androidOptions(),
    );
    if (raw == null || raw.isEmpty) return <String, Object?>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) return decoded;
      return Map<String, Object?>.from(decoded as Map);
    } on FormatException {
      return <String, Object?>{};
    } on TypeError {
      return <String, Object?>{};
    }
  }
}
