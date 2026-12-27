# TatkalPro Mobile v1.0.25 — P10 Testing Report (Batches 1–6)

**27 December 2026 · Dart `3.14.3` · Flutter `3.50.0` · Gradle `9.5.0` · AGP `9.3.1`**

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P10 baseline](P10_BASELINE.md) · [P10 inventory](P10_INVENTORY.md) · [Build status](BUILD_STATUS.md) · [Dart log](evidence/p10_dart_verify.log) · [Flutter log](evidence/p10_flutter_test.log)

---

## 1. Flutter Unit, Widget & Integration Tests (`evidence/p10_flutter_test.log`)

- `flutter analyze --no-fatal-infos`: **`0` errors, `0` warnings**, `9` `deprecated_member_use` `info` notices.
- `flutter test -r expanded`: **`11/11` PASS**:
  1. `CatalogLoader parses CODE|Name stations and NUMBER|Name trains`
  2. `AppStateController saves and restores cfg_secure across restart`
  3. `HomeScreen renders 8 destinations and readiness states`
  4. `JourneyPlannerScreen handles mode, RailOne notice, and stations`
  5. `PassengerFormScreen enforces R7061 filter and R7063 validation`
  6. `TrainSearchScreen validates 5-digit number and shows 13 coaches`
  7. `StationPickerScreen filters synthetic stations and returns choice`
  8. `LiveSeatsSummarySheet displays 3 tiles and pops before save`
  9. `Integration: pushed JourneyPlannerScreen immediately updates after station & train selection` (**verifies P10 `ListenableBuilder` fix!**)
  10. `Integration: Passenger add, edit, persist & Home readiness update`
  11. `Integration: JourneyPlanner mode/site updates rebuild immediately`

## 2. Original APK Asset Format Check (Local Only)

- `apk_extracted/assets/flutter_assets/assets/stations.txt`: **`8,989`** valid `CODE|Name` entries.
- `apk_extracted/assets/flutter_assets/assets/trains.txt`: **`6,176`** valid `NUMBER|Name` entries.

## 3. Public Dart Regression Suite (`evidence/p10_dart_verify.log`)

- `gecko_bridge.dart` vs `74be599`: **PASS** (byte-identical).
- `dart-3.14.3 analyze lib test`: **PASS** (`No issues found!`).
- `verify.dart` (`189`), `models.dart` (`434`+`83`), `p3.dart` (`486`+`50`), `p5.dart` (`378`), `p6.dart` (`31`), `p6_batch2.dart` (`522` scenarios/`1,974` steps), `p6_batch3.dart` (`17`), `p7_batch1.dart` (`22` VM+exe), `p7_batch3.dart` (`40` VM+exe), `p8.dart` (`37` VM+exe), `p9.dart` (`23` VM+exe) — **ALL PASS**.

## 4. Isolated Debug APK Build & Private Backup

- **Debug APK (`flutter_app/android`)**: **`BUILD SUCCESSFUL`** (`54` tasks, `148,451,245` B, SHA-256 `93eb3c539b2093824092ac6c0b1298c75a26931c1c978a90d4a08ff1afb2d2af`, local only — not published).
- **`backup/p9-batch6` (`3108e4bec4a24d7522bf58e1ea21e6f370e29313`)**: Independently cloned, verified 4 × 40 MiB parts, reassembled (`156,485,677` B), verified SHA-256 `8dca9e871b98a6d0e3b7999203375c4097d9ea1bb6abe9dba53f6955369c4f24`, passed `unzip -tq`.
- **Reused differential evidence (unchanged)**: `13/13` bounded Unicorn ARM64 cases; `521` identical JVM trace lines (`0` diff).
