/// P9 Batch 2 & Batch 5 reconstruction of verified persistence schema
/// (`R7019`, `R7022`, `R7023`, `R7026`) and `mUg` passenger JS serializers
/// (`R6823`, `R6848`), plus `eUg` / `vTg` non-personal public URL constants.
///
/// Security & licensing mechanisms (`flutter_secure_storage` Android options and
/// `tp_license_v1` key name) are preserved verbatim. No credentials, tokens,
/// device IDs, or contact phone/email literals are stored here.
/// Use synthetic records only.

library;

import 'dart:convert';

/// Exact `flutter_secure_storage` AndroidOptions keys & cipher algorithms
/// verified from `R7023` (220 B).
abstract final class SecureStorageConfig {
  /// `R7019`: secure storage entry storing the 23-field settings JSON map.
  static const String settingsKey = 'cfg_secure';

  /// `R17539`/`R8613`/`R8616`/`R9216`: license storage key (preserved untouched).
  static const String licenseKey = 'tp_license_v1';

  /// `shared_preferences_android` key prefix verified in `R18389`/`R18392`.
  static const String sharedPrefsPrefix = 'flutter.';

  static const String optEncryptedSharedPreferences =
      'encryptedSharedPreferences';
  static const String optResetOnError = 'resetOnError';
  static const String optKeyCipherAlgorithm = 'keyCipherAlgorithm';
  static const String optStorageCipherAlgorithm = 'storageCipherAlgorithm';
  static const String optSharedPreferencesName = 'sharedPreferencesName';

  static const String keyCipherRsa = 'RSA_ECB_PKCS1Padding';
  static const String storageCipherAes = 'AES_CBC_PKCS7Padding';

  /// Matches the 23-field JSON map verified in `R7026` and `p3/settings_layout.tsv`.
  static const List<String> settingsJsonKeys = <String>[
    'u', 'p', 'f', 't', 'dd', 'tr', 'cl', 'q', 'mo', 'pm',
    'cn', 'ce', 'cv', 'cna', 'ui', 'nb', 'wv', 'bv', 'wf', 'um',
    'md', 'sd', 'pax',
  ];

  static Map<String, String> defaultAndroidOptions({
    bool encryptedSharedPreferences = false,
    bool resetOnError = true,
    String sharedPreferencesName = '',
  }) =>
      <String, String>{
        optEncryptedSharedPreferences:
            encryptedSharedPreferences ? 'true' : 'false',
        optResetOnError: resetOnError ? 'true' : 'false',
        optKeyCipherAlgorithm: keyCipherRsa,
        optStorageCipherAlgorithm: storageCipherAes,
        optSharedPreferencesName: sharedPreferencesName,
      };
}

/// Abstract secure-storage contract matching `R7022` (`key`, `value`, `options`, `write`).
abstract interface class SecureKeyValueStore {
  String? read(String key, {Map<String, String>? options});
  void write(String key, String value, {Map<String, String>? options});
  void delete(String key, {Map<String, String>? options});
}

/// In-memory synthetic store for offline persistence round-trip verification.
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

/// Saves and restores the 23-field settings map under `cfg_secure` (`R7019`/`R7022`/`R7026`).
class SettingsPersistenceRepository {
  SettingsPersistenceRepository(this.store);

  final SecureKeyValueStore store;

  void save(Map<String, Object?> settings) {
    final payload = <String, Object?>{};
    for (final key in SecureStorageConfig.settingsJsonKeys) {
      if (settings.containsKey(key)) {
        payload[key] = settings[key];
      }
    }
    store.write(
      SecureStorageConfig.settingsKey,
      jsonEncode(payload),
      options: SecureStorageConfig.defaultAndroidOptions(),
    );
  }

  Map<String, Object?> load() {
    final raw = store.read(
      SecureStorageConfig.settingsKey,
      options: SecureStorageConfig.defaultAndroidOptions(),
    );
    if (raw == null || raw.isEmpty) return <String, Object?>{};
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, Object?>) return decoded;
    return Map<String, Object?>.from(decoded as Map);
  }
}

/// Reconstructed passenger JS-injection serializers from `mUg` (`Fya`/`Eya`):
/// - `R6823` (480 B): includes `cateringRaw`
/// - `R6848` (524 B): expands `M`/`F` -> `Male`/`Female`, else `Transgender`
class PassengerJsSerializer {
  PassengerJsSerializer._();

  static String _esc(String v) =>
      v.replaceAll(r'\', r'\\').replaceAll('"', r'\"');

  static String expandGender(String code) {
    if (code == 'M') return 'Male';
    if (code == 'F') return 'Female';
    return 'Transgender';
  }

  /// Matches `mUg` `R6823` (480 B).
  static String formatWithCateringRaw({
    required String name,
    required String age,
    required String gender,
    required String berth,
    required String catering,
    required String cateringRaw,
  }) =>
      '{name:"${_esc(name)}",age:"${_esc(age)}",gender:"${_esc(gender)}",berth:"${_esc(berth)}",catering:"${_esc(catering)}",cateringRaw:"${_esc(cateringRaw)}"}';

  /// Matches `mUg` `R6848` (524 B).
  static String formatWithExpandedGender({
    required String name,
    required String age,
    required String genderCode,
    required String berth,
    required String catering,
  }) =>
      '{name:"${_esc(name)}",age:"${_esc(age)}",gender:"${_esc(expandGender(genderCode))}",berth:"${_esc(berth)}",catering:"${_esc(catering)}"}';
}

/// Non-personal public URL constants recovered from `eUg` (`R8741`) & `vTg` (`R11240`, `R11244`).
abstract final class PublicAppLinks {
  static const String homeUrl = 'https://tatkalpro-android.netlify.app/';
  static const String howToUrl = 'https://tatkalpro-android.netlify.app/#howto';
  static const String buyBaseUrl = 'https://tatkalpro-android-buy.netlify.app/';
  static const String deviceIdQueryKey = 'did';
}
