# TatkalPro Mobile v1.0.25 — P9 Inventory & Separate Counts

**27 December 2026 · Evidence-based counts (no fabricated recovery %)**

[P9 baseline](P9_BASELINE.md) · [P9 testing](P9_TESTING.md) · [Build status](BUILD_STATUS.md) · [P9 counts JSON](evidence/p9_counts.json) · [Candidates](evidence/p9_candidates_regions.tsv)

---

## 1. Required Separate Counts (`evidence/p9_counts.json`)

| Metric Category | Exact Count | Notes |
| :--- | ---: | :--- |
| **Identified application regions** | `459` refs → **`407`** distinct | Across `11` confirmed app-core + `3` candidate app libs (`pool_functions.tsv`, deduplicated by region) |
| **Statically analyzed regions (P7 ∪ P8 ∪ P9)** | **`55`** | `11` P7 + `30` P8 + `14` P9 (all `libapp.so` SHA-256 verified) |
| **Reconstructed source routines / modules** | `7` Dart (`P6–P9`) + `10` Java (`P4–P7`) | Added `source/lib/persistence.dart` (`cfg_secure`, `mUg` `R6823`/`R6848`, `eUg`/`vTg` public URLs) |
| **Binary-verified routines** | `13` Unicorn + `521` JVM diff lines | `13/13` bounded Unicorn ARM64 cases + `322` GeckoView + `99` PromptDelegate + `100` `dm0.class` (`0` diff) |
| **Synthetic-only verification (P7–P9 Dart)** | **`122`** checks | `22` (`p7_batch1`) + `40` (`p7_batch3`) + `37` (`p8`) + `23` (`p9`) — all pass in VM & AOT exe |
| **Executable Flutter widgets** | **`6`** | `HomeScreen`, `JourneyPlannerScreen`, `PassengerFormScreen`, `TrainSearchScreen`, `StationPickerScreen`, `LiveSeatsSummarySheet` (+ root `TatkalProRecoveryApp`) |
| **Working application screens** | **`6`** (reconstructed representations) | Tested via `flutter test` (`7/7` PASS); **not** claimed as exact original parity |
| **Unresolved implementations** | Listed below | Preserved untouched |

---

## 2. Updated Candidate Library Status (`eUg`, `mUg`, `vTg`)

- **`mUg`** (`3` classes, `2` distinct regions) — **Confirmed app serializer**: Passenger JS object formatters (`R6823`, `R6848`).
- **`eUg`** (`4` classes, `11` distinct regions) — **Confirmed app screen**: Licence / Purchase & Support (`R8741` `tatkalpro-android-buy.netlify.app/?did=`).
- **`vTg`** (`2` classes, `12` distinct regions) — **Confirmed app links helper**: Help / User Guide (`R11240`, `R11244`).

---

## 3. Unresolved Implementations

- Full original pixel/layout parity & native plugin runtime wiring in `flutter_app/`.
- Screens `hUg` (Payment/QR), `bUg` (Cancel PNR), `ZGg` (Automated Agent runner), `xUg` (Install Unknown Apps / Update dialog), `qUg` (Seat Availability scraper), `kIg` (PNR Lookup).
- Raw `QB@dart:ui` ARGB floats in `R8853` (`PP[11288..11303, 6622, 6630]` preserved as pool IDs).
- `R11227` closure body (`uJ@xLg` / `R3714`), `R8848`/`R8849` (`Sya@qUg`).
- Full `tp_license_v1` verification logic (preserved untouched — no bypass).
- `i3.smali` timeout switch (`0..29`), `p11` rail worker internals, `tatkalpro/railhelper` (`nv0.l`, `5,501` Smali lines), `RailHelperService` accessibility walk.
- Original `pubspec.yaml`, signing key, remote server source, and bundled APK assets (not copied to public repo).
