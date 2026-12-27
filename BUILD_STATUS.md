# TatkalPro Mobile v1.0.25 — Build Status (`flutter_app/`)

**27 December 2026 · Flutter `3.50.0` (Dart `3.14.0`) · Standalone Dart `3.14.3` · Android SDK Build Tools `35.0.0`**

[P9 baseline](P9_BASELINE.md) · [P9 testing](P9_TESTING.md) · [Flutter test log](evidence/p9_flutter_test.log) · [Debug build log](evidence/p9_debug_build.log)

---

## 1. Status Matrix

| Target | Command | Result | Notes |
| :--- | :--- | :--- | :--- |
| Offline Dart suite (`source/`) | `dart-3.14.3 analyze` + P1–P9 tests (VM + AOT exe) | **PASS** | `No issues found!`; `p9.dart` `23/23` PASS |
| Flutter dependency resolution (`flutter_app/`) | `flutter pub get` | **PASS** | Zero external plugin deps; `flutter_test` + `flutter_lints` resolved |
| Flutter static analysis (`flutter_app/`) | `flutter analyze --no-fatal-infos` | **PASS** (`0` errors, `0` warnings) | `8` `deprecated_member_use` `info` notices (`material.dart` deprecated in Flutter `3.50` in favor of `material_ui.dart`) |
| Flutter widget tests (`flutter_app/`) | `flutter test -r expanded` | **PASS — `7/7`** | Exercises all 6 executable reconstructed screens + root `TatkalProRecoveryApp` |
| Isolated Android debug APK | `flutter build apk --debug` | **BLOCKED (HTTP 429)** | `repo.maven.apache.org/maven2/` returned `429 Too Many Requests` resolving `kotlin-gradle-plugins-bom:2.2.20` & `kotlin-stdlib:2.3.20` for `dev.flutter.flutter-plugin-loader:1.0.0`. No APK produced. |

---

## 2. Missing Dependencies & Build Notes

- **Original manifest vs scaffold**: Original APK targets `compileSdkVersion=37`, `targetSdkVersion=36`, `minSdkVersion=26`, `versionCode=517805`. `/opt/android-sdk/platforms` currently has `android-34`, `android-35`, and `android-36` (`android-37` not installed).
- **Plugins not yet wired into `flutter_app/`**: `shared_preferences_android`, `flutter_secure_storage`, `path_provider_android`, `url_launcher_android`, `webview_flutter_android`, plus native GeckoView & `RailHelperService`.
- **Assets not bundled in public repo**: `assets/stations.txt` (`134,573` B), `assets/trains.txt` (`197,402` B), `assets/tpext/*` must be staged locally from the original APK.
- **Gradle Maven Central 429 mitigation (not applied globally)**: Retry later or configure the Google Maven Central mirror (`https://maven-central.storage-download.googleapis.com/maven2/`) with full TLS enabled inside a local Gradle init script (`~/.gradle/init.d/`). Do **not** disable TLS verification.
- **No APK published** and no public release created.
