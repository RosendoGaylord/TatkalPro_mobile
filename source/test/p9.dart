import '../lib/persistence.dart';

/// Offline synthetic verification for P9 Batch 2 (`cfg_secure` persistence)
/// and Batch 5 (`mUg` `R6823`/`R6848` serializers, `eUg`/`vTg` public URLs).
void main() {
  var checks = 0;
  void expect(bool cond, String label) {
    if (!cond) throw StateError('FAIL: $label');
    checks++;
  }

  // R7023 AndroidOptions & R7019/R7026 key schema
  final opts = SecureStorageConfig.defaultAndroidOptions();
  expect(SecureStorageConfig.settingsKey == 'cfg_secure', 'R7019 cfg_secure key');
  expect(SecureStorageConfig.licenseKey == 'tp_license_v1', 'license key preserved');
  expect(SecureStorageConfig.sharedPrefsPrefix == 'flutter.', 'shared prefs prefix');
  expect(opts['keyCipherAlgorithm'] == 'RSA_ECB_PKCS1Padding', 'R7023 RSA cipher');
  expect(opts['storageCipherAlgorithm'] == 'AES_CBC_PKCS7Padding', 'R7023 AES cipher');
  expect(opts['resetOnError'] == 'true', 'R7023 resetOnError');
  expect(opts['encryptedSharedPreferences'] == 'false', 'R7023 encryptedSharedPreferences');
  expect(SecureStorageConfig.settingsJsonKeys.length == 23, 'R7026 23 settings keys');

  // Round-trip synthetic settings restart simulation (no real credentials!)
  final store = InMemorySecureStore();
  final repo = SettingsPersistenceRepository(store);
  expect(repo.load().isEmpty, 'empty store loads empty map');
  repo.save(<String, Object?>{
    'f': 'NDLS',
    't': 'BCT',
    'tr': '12952',
    'cl': '3A',
    'q': 'TQ',
    'mo': 'manual',
    'pax': <Map<String, Object?>>[
      <String, Object?>{'name': 'Test User', 'age': 30, 'gender': 'M'},
    ],
    'ignored_extra': 'drop',
  });
  expect(store.lastOptions?['keyCipherAlgorithm'] == 'RSA_ECB_PKCS1Padding', 'write passes R7023 options');
  final restored = repo.load();
  expect(restored['f'] == 'NDLS' && restored['t'] == 'BCT' && restored['tr'] == '12952', 'journey restored');
  expect(restored['cl'] == '3A' && restored['q'] == 'TQ' && restored['mo'] == 'manual', 'class/quota/mode restored');
  expect((restored['pax'] as List).length == 1, 'synthetic pax restored');
  expect(!restored.containsKey('ignored_extra'), 'only verified 23 keys persisted');

  // mUg R6823 & R6848 JS object serializers
  final s6823 = PassengerJsSerializer.formatWithCateringRaw(
    name: 'Test User',
    age: '30',
    gender: 'M',
    berth: 'LB',
    catering: 'V',
    cateringRaw: 'Veg',
  );
  expect(
    s6823 == '{name:"Test User",age:"30",gender:"M",berth:"LB",catering:"V",cateringRaw:"Veg"}',
    'R6823 format',
  );
  expect(PassengerJsSerializer.expandGender('M') == 'Male', 'R6848 Male');
  expect(PassengerJsSerializer.expandGender('F') == 'Female', 'R6848 Female');
  expect(PassengerJsSerializer.expandGender('T') == 'Transgender', 'R6848 Transgender');
  final s6848 = PassengerJsSerializer.formatWithExpandedGender(
    name: 'Sample Name',
    age: '28',
    genderCode: 'F',
    berth: 'UB',
    catering: 'N',
  );
  expect(
    s6848 == '{name:"Sample Name",age:"28",gender:"Female",berth:"UB",catering:"N"}',
    'R6848 format',
  );

  // eUg / vTg public URL constants
  expect(PublicAppLinks.homeUrl == 'https://tatkalpro-android.netlify.app/', 'vTg home URL');
  expect(PublicAppLinks.howToUrl == 'https://tatkalpro-android.netlify.app/#howto', 'vTg howto URL');
  expect(PublicAppLinks.buyBaseUrl == 'https://tatkalpro-android-buy.netlify.app/', 'eUg buy base URL');
  expect(PublicAppLinks.deviceIdQueryKey == 'did', 'eUg did query key');

  print('PASS $checks P9 Batch 2 & 5 persistence/serializer checks');
}
