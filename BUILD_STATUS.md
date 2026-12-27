# TatkalPro Mobile v1.0.25 — Build Status (`flutter_app/`)

**27 December 2026 · Flutter `3.50.0` (Dart `3.14.0`) · Gradle `9.5.0` · AGP `9.3.1` · Kotlin `2.4.20` · CMake `3.22.1` · NDK `28.2.13676358`**

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P11 baseline](P11_BASELINE.md) · [P11 testing](P11_TESTING.md) · [Flutter test log](evidence/p11_flutter_test.log)

---

## 1. Build Matrix

| Target | Command | Result | Notes |
| :--- | :--- | :--- | :--- |
| Offline Dart suite (`source/`) | `dart-3.14.3 analyze` + P1–P9 tests | **PASS** | `No issues found!`; `gecko_bridge.dart` byte-identical to `74be599` |
| `p11.java` offline stub check | `javac` + `java TestP11` | **PASS** | `NTES_OK`, `ERR:ntes`, `PNR_OK`, `ERR:pnr` |
| P10 baseline debug APK (reproduced) | `./gradlew --init-script env_backup/maven-mirror.init.gradle.kts --no-daemon assembleDebug` | **BUILD SUCCESSFUL (`5m`)** | `54` tasks; `142M`; SHA-256 `51dc70c01e49f5c6af61c7fe6c6a9a3a003f4ba023e6611cbdc874a9a5b00008` (prior P10: `93eb3c53...`) |
| P11 Flutter analysis (`flutter_app/`) | `flutter analyze --no-fatal-infos` | **PASS** (`0` errors, `0` warnings) | `17` `deprecated_member_use` `info` notices (`material.dart` deprecated in Flutter `3.50`) |
| P11 Flutter tests | `flutter test -r expanded` | **PASS — `21/21`** | 11 P10 baseline + 10 P11 unit/widget/integration tests |
| **P11 multi-ABI debug APK (with plugins + staged assets)** | `./gradlew --init-script env_backup/maven-mirror.init.gradle.kts --no-daemon assembleDebug` | **BUILD SUCCESSFUL (`2m 22s`)** | `238` actionable tasks (`216` executed, `22` up-to-date); `arm64-v8a`, `armeabi-v7a`, `x86_64`. Size: **`187,389,777` B**, SHA-256 **`e3ecce803c2d4c66d68085b7321061fc01b5e1e9db2440319f51e350abcf5514`**. Bundled `stations.txt` (`8,989`) & `trains.txt` (`6,176`) verified inside APK. **Not published publicly.** |
| **P11.1 persistence audit regression** | `flutter analyze --no-fatal-infos` + `flutter test -r expanded` + `assembleDebug` | **PASS — `30/30` · `BUILD SUCCESSFUL (30s)`** | `0` errors / `0` warnings (`17` `deprecated_member_use` `info`). `238` tasks (`23` executed, `215` up-to-date). Size: **`187,389,777` B**, SHA-256 **`099d16c2b9bf87043ca94ab87fb5ec243525e9042b8599bafad115052088d795`**. Bundled `8,989`/`6,176` catalogs verified. **Not published publicly.** |
| **P12 Batch 1 integrity kit + extended suite** | `flutter analyze --no-fatal-infos` + `flutter test -r expanded` + `assembleDebug` | **PASS — `42/42` · `BUILD SUCCESSFUL (28s)`** | `0` errors / `0` warnings (`17` `deprecated_member_use` `info`). Pre-patch `p12_integrity_test.dart`: `5` fail / `1` pass → post-patch `6/6` pass + `6/6` extended + `30/30` prior. Size: **`187,389,777` B**, SHA-256 **`a57d22b322a8588db50561512b18c0602ca7d42c79e27de0b96250da2ad130aa`**. **Not published publicly.** |
| **P12 Batch 2 local history (read-only)** | `compare.dart` (VM & exe) + `flutter analyze --no-fatal-infos` + `flutter test -r expanded` + `assembleDebug` | **PASS — `49/49` · `BUILD SUCCESSFUL (26s)`** | `0` errors / `0` warnings (`23` `info`). `compare.dart`: `46`+`1` PASS (VM & exe). Fixed `setState` Future bug on Retry. `238` tasks (`23` executed, `215` up-to-date). Size: **`187,389,777` B**, SHA-256 **`0b90af3175bfa67319fd182facfa99d9425560ce688e012034c90ce96f40de6c`**. **Not published publicly.** |
| **P12 Batch 3 history statistics (read-only)** | `probe.py` + `verify.dart` (VM & exe) + `flutter analyze --no-fatal-infos` + `flutter test -r expanded` + `assembleDebug` | **PASS — `58/58` · `BUILD SUCCESSFUL (39s)`** | `0` errors / `0` warnings (`25` `info`). `probe.py` `cases.json` byte-identical; `verify.dart`: `116` checks PASS (VM & exe). `49` prior + `4` supplied + `5` extended. `238` tasks (`23` executed, `215` up-to-date). Size: **`187,389,777` B**, SHA-256 **`042aba82fcdc3705350912e36b95f0b7c2b75ec294bfd636b8d5d23cfb287a9f`**. Bundled `8,989`/`6,176` verified. **Not published publicly.** |
| **P12 Batch 4 booking details (read-only)** | `probe.py` + `verify.dart` (VM & exe) + `flutter analyze --no-fatal-infos` + `flutter test -r expanded` + `assembleDebug` | **PASS — `64/64` · `BUILD SUCCESSFUL (35s)`** | `0` errors / `0` warnings (`28` `info`). `probe.py` `cases.json` byte-identical; `verify.dart`: `56` refund + `7` length checks PASS (VM & exe). `58` prior + `4` supplied + `2` extended. `238` tasks (`23` executed, `215` up-to-date). Size: **`187,389,777` B**, SHA-256 **`9d40d144504e721b4afb333306f08e6d62f37dcc9e90a0178afe49fe88a97bd8`**. Bundled `stations.txt` (`8,989`, `3b160700...`) & `trains.txt` (`6,176`, `21487341...`) verified. **Not published publicly.** |
| **P12 Batch 5 Gecko surface & runner slots** | `probe.py` + `verify.dart` + `check_factory.py` + real `javac` vs GeckoView `162.0.20261214154921` AAR + all P1–P9/B5 Dart + `flutter test -r expanded` + `assembleDebug` | **PASS — `68/68` · `BUILD SUCCESSFUL (23s)`** | `source/` analyze: `No issues found!`; `flutter analyze`: `0` errors / `0` warnings (`32` `info`). `p12_b5_runner.dart`: `36`+`91` PASS. `RecoveredGeckoFactory` & `RecoveredGeckoSessions` compiled vs real `android-36` + `flutter_embedding_debug` + GeckoView AAR (`libxul.so` SHA-256 identical). Size: **`187,389,777` B**, SHA-256 **`dca9c24628a0241d6044fea7d8f68c862d86d7855f10c2c5bb9b875f7106a824`**. Bundled `8,989`/`6,176` verified. **Not published publicly.** |

---

## 2. Wired Plugins vs Remaining Native Gaps

- **Wired & built in P11**: `flutter_secure_storage` (`11.2.0`), `shared_preferences_android` (`2.5.5`), `url_launcher_android` (`6.3.35`), `package_info_plus` (`10.2.2`), plus transitive `jni` (`1.3.0`) & `jni_flutter` (`1.1.1`).
- **Not yet wired**: native GeckoView platform view, `webview_flutter_android`, `RailHelperService` accessibility service, and live `q11` (`tatkalpro/rail`) backend.
- **Maven Central HTTP `429`**: Still cleanly bypassed via `env_backup/maven-mirror.init.gradle.kts` pointing at `https://maven-central.storage-download.googleapis.com/maven2/` (full TLS verification preserved).
- **No APK is committed to the public repository or published as a release.**
