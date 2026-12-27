# TatkalPro Mobile v1.0.25 — P8 Inventory & Metric Breakdown

**27 December 2026 · Evidence-based classification (no fabricated recovery %)**

[P8 baseline](P8_BASELINE.md) · [P8 testing](P8_TESTING.md) · [P8 counts JSON](evidence/p8_counts.json) · [Expanded libs (26 / 136 classes)](evidence/p8_app_libs_inventory.tsv) · [P7 inventory](P7_INVENTORY.md)

---

## 1. Separate Verified Metric Counts (`evidence/p8_counts.json`)

| Metric Category | Exact Count | Notes |
| :--- | ---: | :--- |
| **Identified regions (total snapshot index)** | `18,767` | All `libapp.so` ARM64 regions (mixes Dart SDK, Flutter, packages, and app) |
| **Identified app `pool_functions` refs → distinct regions** | `459` → **`407`** | Across `11` confirmed app-core + `3` candidate app libs (deduplicated by region) |
| **Statically analyzed regions (P7 ∪ P8)** | **`41`** | `11` P7 + `30` P8 regions (`libapp.so` SHA-256 verified) |
| **Reconstructed modules (P6–P8)** | `6` Dart + `10` Java | `gecko_bridge`, `gecko_controller`, `seats_screen_state`, `seats_widgets`, `journey_planner`, `passenger_and_train_forms` + 10 Android Java files |
| **Original binary differential verification** | `13` Unicorn + `521` JVM lines | `13/13` bounded Unicorn ARM64 cases (`R14712`, `R1247`, `R8850`×8, `R8851`×2, `R8854`) + `322` GeckoView + `99` PromptDelegate + `100` `dm0.class` (`0` diff) |
| **Synthetic-only verification checks (P7–P8 Dart)** | **`99`** | `22` (`p7_batch1`) + `40` (`p7_batch3`) + `37` (`p8`) — all pass in VM & AOT exe |
| **Executable Flutter widgets** | **`0`** | Offline Dart-only harness; no Flutter SDK UI widgets built |
| **Expanded inventory (`p8_app_libs_inventory.tsv`)** | **`26` libs / `136` classes** | Up from `23` libs / `127` classes in P7 Batch 4 (`3` new candidates: `eUg`, `mUg`, `vTg`) |

---

## 2. Expanded Application-Owned Libraries

- **Confirmed app-core (`11` libs · `50` classes)**: `dUg` (`3`), `hUg` (`3`), `bUg` (`3`), `ZGg` (`9`), `xUg` (`4`), `qUg` (`5`), `kIg` (`3`), `fUg` (`3`), `TTg` (`8`), **`bHg` (`3`, promoted in P8)**, **`jIg` (`6`, promoted in P8)**.
- **Candidate app libs (`3` libs · `9` classes — newly discovered in P8)**:
  - **`eUg`** (`4` classes, `11` distinct regions — `'tatkalpro'` keyword anchor)
  - **`mUg`** (`3` classes, `2` distinct regions — `'berth'` keyword anchor)
  - **`vTg`** (`2` classes, `12` distinct regions — `'tatkalpro'` keyword anchor)
- **Unclassified high-centrality neighbor libs (`12` libs · `77` classes)**: `cRg`, `TNg`, `JMg`, `zMg`, `RHg`, `WNg`, `DNg`, `TPg`, `JHg`, `wOg`, `hRg`, `yJg`.

---

## 3. Unresolved Major Components

- Full executable Flutter widget trees for `dUg`, `hUg`, `bUg`, `ZGg`, `xUg`, `qUg`, `kIg`, `bHg`, `jIg`, `fUg`.
- Deep trace & recovery of new candidates `eUg`, `mUg`, `vTg`.
- Raw ARGB float extraction for `R8853` `QB@dart:ui` color constants (`PP[id]` keys preserved).
- `R11227` closure body (`uJ@xLg` / `R3714`), `R8848`/`R8849` (`Sya@qUg`).
- Concrete `shared_preferences_android` / secure storage callers & key schema outside P3 `settings.dart`.
- `i3.smali` timeout switch (`0..29`), `p11` rail worker internals, `tatkalpro/railhelper` (`nv0.l`, `5,501` Smali lines), and `RailHelperService` accessibility walk.
