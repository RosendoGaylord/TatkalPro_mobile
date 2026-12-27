# TatkalPro Mobile v1.0.25 — Build Status (`flutter_app/`)

**27 December 2026 · Flutter `3.50.0` (Dart `3.14.0`) · Gradle `9.5.0` · AGP `9.3.1` · Kotlin `2.4.20` · CMake `3.22.1`**

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P10 baseline](P10_BASELINE.md) · [P10 testing](P10_TESTING.md) · [Flutter test log](evidence/p10_flutter_test.log) · [Debug build log](evidence/p10_debug_build_mirror.log)

---

## 1. Build Matrix

| Target | Command | Result | Notes |
| :--- | :--- | :--- | :--- |
| Offline Dart suite (`source/`) | `dart-3.14.3 analyze` + P1–P9 tests (VM + AOT exe) | **PASS** | `No issues found!`; `gecko_bridge.dart` byte-identical to `74be599` |
| Flutter analysis (`flutter_app/`) | `flutter analyze --no-fatal-infos` | **PASS** (`0` errors, `0` warnings) | `9` `deprecated_member_use` `info` notices (`material.dart` deprecated in Flutter `3.50`) |
| Flutter widget & integration tests | `flutter test -r expanded` | **PASS — `11/11`** | Covers `CatalogLoader`, `AppStateController` restart persistence, all 7 screens/widgets, live `Navigator` route refresh, passenger add/edit |
| Isolated Android debug APK | `./gradlew --init-script work/p10/maven-mirror.init.gradle.kts --no-daemon assembleDebug` | **BUILD SUCCESSFUL (`2m 4s`)** | `54` actionable tasks (`48` executed, `6` up-to-date); `arm64-v8a`, `armeabi-v7a`, `x86_64`. Local file: `app-debug.apk` (`148,451,245` B, SHA-256 `93eb3c539b2093824092ac6c0b1298c75a26931c1c978a90d4a08ff1afb2d2af`). **Not committed or published.** |

---

## 2. How the Maven Central HTTP 429 Was Resolved (Full TLS Preserved)

- Root cause: `repo.maven.apache.org/maven2/` returned `HTTP 429 Too Many Requests` (both directly and via `gradlePluginPortal()` redirects).
- Clean project-local fix (no global Gradle mutation, **full TLS verification kept intact**): a temporary `--init-script` (`work/p10/maven-mirror.init.gradle.kts`) that:
  1. Adds `google()` and Google's official Maven Central mirror (`https://maven-central.storage-download.googleapis.com/maven2/`, returning `HTTP/2 200`) ahead of `gradlePluginPortal()` inside `beforeSettings` and `settingsEvaluated`.
  2. Rewrites `repo.maven.apache.org` / `repo1.maven.org` URLs in-place inside `gradle.allprojects { buildscript.repositories / repositories }` without adding project repositories (preserving `FAIL_ON_PROJECT_REPOS`).
- **CMake `3.22.1`** auto-installed cleanly inside `/opt/android-sdk/cmake/3.22.1`.

---

## 3. Scope & Remaining Build Gaps

- `flutter_app/` builds cleanly with **zero external plugins**; real plugins (`flutter_secure_storage`, `shared_preferences_android`, `path_provider_android`, `url_launcher_android`, `webview_flutter_android`, native GeckoView, `RailHelperService`) are **not yet wired**.
- Original APK targets `compileSdkVersion=37` (`platforms;android-37.0` is available via `sdkmanager`, not installed yet); `flutter_app/` uses Flutter `3.50.0`'s default `flutter.compileSdkVersion`.
- Raw APK assets (`assets/stations.txt`, `assets/trains.txt`, `assets/tpext/*`) are NOT bundled in the public repo.
- **No APK is committed, uploaded, or published as a release.**
