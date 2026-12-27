// Connects verified P3/P9 persistence schema (`cfg_secure`, R7019/R7022/R7023/R7026)
// to the executable Flutter recovery app using ChangeNotifier so already-pushed
// Navigator routes rebuild immediately when state changes.
//
// `InMemorySecureStore` is preserved strictly as an offline test fixture; a real
// `flutter_secure_storage` adapter can implement `SecureKeyValueStore` without
// changing any state logic. No real credentials are stored or read here.
import 'dart:convert';
import 'package:flutter/foundation.dart';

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

/// Exact `R7019` / `R7023` / `R7026` schema constants.
abstract final class RecoveredStorageSchema {
  static const String settingsKey = 'cfg_secure';
  static const String licenseKey = 'tp_license_v1'; // preserved untouched
  static const List<String> settingsKeys = <String>[
    'u', 'p', 'f', 't', 'dd', 'tr', 'cl', 'q', 'mo', 'pm',
    'cn', 'ce', 'cv', 'cna', 'ui', 'nb', 'wv', 'bv', 'wf', 'um',
    'md', 'sd', 'pax',
  ];

  static Map<String, String> androidOptions() => const <String, String>{
        'encryptedSharedPreferences': 'false',
        'resetOnError': 'true',
        'keyCipherAlgorithm': 'RSA_ECB_PKCS1Padding',
        'storageCipherAlgorithm': 'AES_CBC_PKCS7Padding',
        'sharedPreferencesName': '',
      };
}

class AppStateController extends ChangeNotifier {
  AppStateController({required this.store});

  final SecureKeyValueStore store;

  bool hasIrctcAccount = false;
  bool hasPaymentMethod = false;
  String bookingMode = 'manual'; // R8555 / R8557
  String bookingSite = 'IRCTC NEW'; // R8561 / R8563
  String fromStation = ''; // key 'f'
  String toStation = ''; // key 't'
  String trainNumber = ''; // key 'tr'
  String travelClass = '3A'; // key 'cl'
  String quota = 'TQ'; // key 'q'
  final List<RecoveredPassenger> passengers = <RecoveredPassenger>[];

  void toggleIrctcAccount() {
    hasIrctcAccount = !hasIrctcAccount;
    notifyListeners();
  }

  void togglePaymentMethod() {
    hasPaymentMethod = !hasPaymentMethod;
    save();
    notifyListeners();
  }

  void setBookingMode(String mode) {
    bookingMode = mode;
    save();
    notifyListeners();
  }

  void setBookingSite(String site) {
    bookingSite = site;
    save();
    notifyListeners();
  }

  void setFromStation(String code) {
    fromStation = code;
    save();
    notifyListeners();
  }

  void setToStation(String code) {
    toStation = code;
    save();
    notifyListeners();
  }

  void setTrainSelection(String train, {String? travelCls, String? q}) {
    trainNumber = train;
    if (travelCls != null) travelClass = travelCls;
    if (q != null) quota = q;
    save();
    notifyListeners();
  }

  void addPassenger(RecoveredPassenger pax) {
    passengers.add(pax);
    save();
    notifyListeners();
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

  /// Persists the verified subset of the 23-field `cfg_secure` JSON map.
  void save() {
    final existing = _readMap();
    existing['f'] = fromStation;
    existing['t'] = toStation;
    existing['tr'] = trainNumber;
    existing['cl'] = travelClass;
    existing['q'] = quota;
    existing['mo'] = bookingMode;
    existing['pm'] = hasPaymentMethod ? 'configured' : '';
    existing['ui'] = bookingSite;
    existing['pax'] = passengers
        .map(
          (p) => <String, Object?>{
            'name': p.fullName,
            'age': p.age,
            'gender': p.gender,
            'berth': p.berth,
            'catering': p.catering,
          },
        )
        .toList();

    final filtered = <String, Object?>{};
    for (final k in RecoveredStorageSchema.settingsKeys) {
      if (existing.containsKey(k)) filtered[k] = existing[k];
    }
    store.write(
      RecoveredStorageSchema.settingsKey,
      jsonEncode(filtered),
      options: RecoveredStorageSchema.androidOptions(),
    );
  }

  /// Restores state from `cfg_secure` (simulates full app restart).
  void restore() {
    final map = _readMap();
    if (map.isEmpty) return;
    fromStation = (map['f'] as String?) ?? '';
    toStation = (map['t'] as String?) ?? '';
    trainNumber = (map['tr'] as String?) ?? '';
    travelClass = (map['cl'] as String?) ?? '3A';
    quota = (map['q'] as String?) ?? 'TQ';
    bookingMode = (map['mo'] as String?) ?? 'manual';
    bookingSite = (map['ui'] as String?) ?? 'IRCTC NEW';
    hasPaymentMethod = ((map['pm'] as String?) ?? '').isNotEmpty;
    passengers.clear();
    final rawPax = map['pax'];
    if (rawPax is List) {
      for (final item in rawPax) {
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
                berth: (item['berth'] as String?) ?? 'LB',
                catering: (item['catering'] as String?) ?? 'V',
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
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, Object?>) return decoded;
    return Map<String, Object?>.from(decoded as Map);
  }
}
