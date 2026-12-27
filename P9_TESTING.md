# TatkalPro Mobile v1.0.25 — P9 Testing Report (Batches 1–6)

**27 December 2026 · Dart `3.14.3` · Flutter `3.50.0` (Dart `3.14.0`) · OpenJDK `21`**

[P9 baseline](P9_BASELINE.md) · [P9 inventory](P9_INVENTORY.md) · [Build status](BUILD_STATUS.md) · [Dart verify log](evidence/p9_dart_verify.log) · [Flutter test log](evidence/p9_flutter_test.log) · [P9 regions](evidence/p9_regions.tsv)

---

## 1. Public Dart Regression Suite (`evidence/p9_dart_verify.log`)

- `gecko_bridge.dart` vs `74be599`: **PASS** (byte-identical).
- `dart-3.14.3 analyze lib test`: **PASS** (`No issues found!`).
- `test/verify.dart` (`189`), `test/models.dart` (`434` + `83`), `test/p3.dart` (`486` + `50`), `test/p5.dart` (`378`), `test/p6.dart` (`31`), `test/p6_batch2.dart` (`522` scenarios / `1,974` steps), `test/p6_batch3.dart` (`17`), `test/p7_batch1.dart` (`22` VM + exe), `test/p7_batch3.dart` (`40` VM + exe), `test/p8.dart` (`37` VM + exe), **`test/p9.dart` (`23` VM + exe)** — **ALL PASS**.

---

## 2. Flutter Analysis & Widget Tests (`evidence/p9_flutter_test.log`)

- `flutter analyze --no-fatal-infos`: **0 errors, 0 warnings**, `8` deprecation `info` notices (`package:flutter/material.dart` deprecated in Flutter `3.50` in favor of `package:material_ui/material_ui.dart`; kept `material.dart` for broader Flutter 3.x compatibility).
- `flutter test -r expanded`: **`7/7` PASS**:
  1. `HomeScreen renders 8 destinations and readiness states`
  2. `JourneyPlannerScreen handles mode, RailOne notice, and stations`
  3. `PassengerFormScreen enforces R7061 filter and R7063 validation`
  4. `TrainSearchScreen validates 5-digit number and shows 13 coaches`
  5. `StationPickerScreen filters synthetic stations and returns choice`
  6. `LiveSeatsSummarySheet displays 3 tiles and pops before save`
  7. `TatkalProRecoveryApp navigates from Home to Booking agent`

---

## 3. Binary Verification & Private Backup

- **`libapp.so` SHA-256 checks**: **14/14 P9 regions** (`55` unique across P7 ∪ P8 ∪ P9).
- **Reused differential evidence (unchanged)**: `13/13` bounded Unicorn ARM64 cases; `521` identical JVM trace lines (`0` diff).
- **`backup/p8-batch5` (`fcf19d085d21af6ba733631c16716632ecac9809`)**: Independently cloned, verified 4 × 40 MiB part SHA-256s, reassembled (`155,653,644` B), confirmed original SHA-256 `368972228d9d7baf54a7aef2edb81657c00a978e0461d5074ed621020c426846`, passed `unzip -tq`.
