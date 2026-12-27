# TatkalPro Mobile v1.0.25 — P11 Testing Report (Batches 1–6)

**27 December 2026 · Dart `3.14.3` · Flutter `3.50.0` · Gradle `9.5.0` · AGP `9.3.1` · Kotlin `2.4.20`**

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P11 baseline](P11_BASELINE.md) · [P11 inventory](P11_INVENTORY.md) · [Build status](BUILD_STATUS.md) · [Flutter log](evidence/p11_flutter_test.log)

---

## 1. Reproduced P1–P10 Baseline (Fresh Run on Migrated VM)

- **`gecko_bridge.dart` vs `74be599`**: **PASS** (byte-identical).
- **`dart-3.14.3 analyze lib test`**: **PASS** (`No issues found!`).
- **Offline Dart suite (`source/test/`)**: **ALL PASS** (`verify.dart` `189`, `models.dart` `434`+`83`, `p3.dart` `486`+`50`, `p5.dart` `378`, `p6.dart` `31`, `p6_batch2.dart` `522` scenarios/`1,974` steps, `p6_batch3.dart` `17`, `p7_batch1.dart` `22`, `p7_batch3.dart` `40`, `p8.dart` `37`, `p9.dart` `23`).
- **P7 Batch 5 `dm0.class` JVM diff (`diff_test.sh`)**: **PASS** (`100` identical lines, `0` diff).
- **P7 Batch 3 Unicorn ARM64 emulation (`emulate_p7_batch3.py`)**: **PASS** (`13/13`).
- **P10 Flutter baseline (`widget_test.dart`)**: **PASS** (`11/11`).
- **P10 multi-ABI debug APK rebuild**: **BUILD SUCCESSFUL** (`5m`, `54` tasks, `142M`, SHA-256 `51dc70c01e49f5c6af61c7fe6c6a9a3a003f4ba023e6611cbdc874a9a5b00008` — expected difference from P10 `93eb3c53...` due to signing/build env).

---

## 2. P11 Verification Results

- **`flutter analyze --no-fatal-infos`**: **PASS** (`0` errors, `0` warnings, `17` `deprecated_member_use` `info` notices for `package:flutter/material.dart` in Flutter `3.50.0`).
- **`flutter test -r expanded`** ([p11_flutter_test.log](evidence/p11_flutter_test.log)): **PASS — `21/21`**:
  - 11 existing `widget_test.dart` tests (subtitle assertion updated to match `R7080` + catering)
  - 10 new `p11_test.dart` tests covering:
    1. Async device persistence, legacy `cfg` → `cfg_secure` migration, `tp_license_v1` untouched, `R06822` aliases, `R08771` provider normalization, `sd` clamp (`-60..59`), `extra_trains` dedup + `200` cap
    2. Max `6` passengers enforcement, `removePassenger`, `mUg` `R6848` JS serializer
    3. `CatalogLoader` verifying locally staged real APK assets (`8,989` stations, `6,176` trains) + `mergeTrains`
    4. `PnrRules`, `UpiAmountParser` (`am`/`amt`), `NativeChannelContracts` (`13` `nv0.l` methods)
    5. `LiveSeatsSummarySheet` exact binary-recovered `R8853` ARGB color assertions (`avl`/`wl`/`no`/`other`)
    6. `PassengerFormScreen` all `6` `R7061` berths & `6` catering options
    7. `PassengersScreen` delete button & max-6 snackbar
    8. `PnrLookupScreen` 10-digit validation & `R7808` bucket classification
    9. `CancelPnrScreen` partial vs all selection & refund confirmation
    10. `PaymentMethodScreen`, `LicenceInfoScreen`, `HelpGuideScreen`, `UpdateInstallDialog`, Home integration & async flush
- **Reconstructed `p11.java` offline stub test**: **PASS** (`NTES_OK`, `ERR:ntes`, `PNR_OK`, `ERR:pnr`).
- **Original APK asset staging (`tool/stage_assets.py`)**: **PASS** (`stations.txt`: `8,989` valid, `trains.txt`: `6,176` valid, exact SHA-256 verified).
- **P11 multi-ABI debug APK build**: **BUILD SUCCESSFUL in `2m 22s`** (`238` actionable tasks: `216` executed, `22` up-to-date).
  - Size: **`187,389,777` bytes**
  - SHA-256: **`e3ecce803c2d4c66d68085b7321061fc01b5e1e9db2440319f51e350abcf5514`**
  - ABIs verified inside APK: `arm64-v8a`, `armeabi-v7a`, `x86_64`
  - Original staged assets verified inside APK (`assets/flutter_assets/assets/stations.txt` `8,989`, `trains.txt` `6,176`).
  - **Local/private only — never published publicly.**

## 3. Capabilities Unavailable During P11

- **On-device / emulator runtime test**: `adb devices` returned no attached devices or emulators. Real Android KeyStore persistence across OS process termination is compiled and wired, **not yet executed on a live device**.
- **Live railway / payment / auth testing**: Intentionally excluded by project rules (no live network requests).
