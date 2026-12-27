// Real Android plugin adapters aligned with `GeneratedPluginRegistrant.java`
// (`flutter_secure_storage`, `shared_preferences_android`, `url_launcher_android`,
// `package_info_plus`). All adapters sit behind small interfaces so offline tests
// run strictly against in-memory doubles with zero platform/network side effects.
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Async secure key-value contract backing `AppStateController` on Android.
abstract interface class AsyncSecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Async preferences contract backing `extra_trains` (`R17496` / `R08897`).
abstract interface class AsyncPreferencesStore {
  Future<List<String>> readStringList(String key);
  Future<void> writeStringList(String key, List<String> value);
}

/// Launcher abstraction for verified public HTTPS URLs (`vTg` / `eUg`).
abstract interface class ExternalLauncher {
  Future<bool> openPublicHttpsUrl(String url);
}

/// App version abstraction backed by `package_info_plus`.
abstract interface class AppVersionProvider {
  Future<({String version, String buildNumber})> getVersion();
}

/// Real `flutter_secure_storage` adapter (v11.2.0).
/// Note: Original APK `R7023` used v9/v10 defaults (`RSA_ECB_PKCS1Padding` +
/// `AES_CBC_PKCS7Padding`). `flutter_secure_storage` 11.2.0 enforces stronger
/// `RSA_ECB_OAEPwithSHA_256andMGF1Padding` + `AES_GCM_NoPadding` with
/// `migrateOnAlgorithmChange: true` and `resetOnError: true`.
class FlutterSecureStorageAdapter implements AsyncSecureKeyValueStore {
  FlutterSecureStorageAdapter({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                resetOnError: true,
                migrateOnAlgorithmChange: true,
                keyCipherAlgorithm:
                    KeyCipherAlgorithm.RSA_ECB_OAEPwithSHA_256andMGF1Padding,
                storageCipherAlgorithm: StorageCipherAlgorithm.AES_GCM_NoPadding,
              ),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Real `shared_preferences` adapter backing `extra_trains` (`R17496`/`R08897`).
class SharedPreferencesAdapter implements AsyncPreferencesStore {
  SharedPreferencesAdapter({Future<SharedPreferences>? prefs})
      : _prefsFuture = prefs ?? SharedPreferences.getInstance();

  final Future<SharedPreferences> _prefsFuture;

  @override
  Future<List<String>> readStringList(String key) async {
    final prefs = await _prefsFuture;
    return List<String>.from(prefs.getStringList(key) ?? const <String>[]);
  }

  @override
  Future<void> writeStringList(String key, List<String> value) async {
    final prefs = await _prefsFuture;
    await prefs.setStringList(key, value);
  }
}

/// Real `url_launcher` adapter restricted strictly to `https://` links.
class UrlLauncherAdapter implements ExternalLauncher {
  const UrlLauncherAdapter();

  @override
  Future<bool> openPublicHttpsUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme.toLowerCase() != 'https') {
      return false;
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

/// Real `package_info_plus` adapter.
class PackageInfoAdapter implements AppVersionProvider {
  const PackageInfoAdapter();

  @override
  Future<({String version, String buildNumber})> getVersion() async {
    final info = await PackageInfo.fromPlatform();
    return (version: info.version, buildNumber: info.buildNumber);
  }
}

/// Verified MethodChannel names & method lists extracted from `libapp.so` and `nv0.smali`.
abstract final class NativeChannelContracts {
  static const String device = 'tatkalpro/device';
  static const String nativeTap = 'tatkalpro/native_tap';
  static const String rail = 'tatkalpro/rail';
  static const String railHelper = 'tatkalpro/railhelper';
  static const String gecko = 'tatkalpro/gecko';
  static const String geckoView = 'tatkalpro/geckoview';

  /// Exact 13 methods handled by `defpackage.nv0.l` (recovered in P11).
  static const List<String> railHelperMethods = <String>[
    'status',
    'openSettings',
    'openAppInfo',
    'open',
    'start',
    'stop',
    'save',
    'share',
    'paytmInstalled',
    'paytmStart',
    'paytmState',
    'paytmStop',
    'paytmShare',
  ];
}
