# TatkalPro Mobile v1.0.25 — P12 Batch 9 State & Defaults Audit

**28 December 2026 · Base commit: `e9643fb01df830eb23e3d27f211082a19aae84c3` · Kit: `TatkalPro_P12_B9_State_Kit-vno14s.zip` (5/5 `SHA256SUMS` OK)**

[P12-B8 audit](P12_BATCH8_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [Source Dart log](evidence/p12_b9_source_dart.log) · [VM log](evidence/p12_b9_verify_vm.log) · [Exe log](evidence/p12_b9_verify_exe.log) · [Flutter log](evidence/p12_b9_flutter_test.log)

---

## 1. Original ARM64 & Graph Verification (`probe.py`, `verify.dart`, Unicorn Slices)

- **`probe.py` (Unicorn `2.1.4`)**: reproduced against the preserved private recovery workspace.
  - `cases.json` SHA-256: **`35a083728f54e9ca3175c175a5fdb809f96202f7763b5a878df7cd5739ee034c`** (**byte-identical** to `kit9/cases.json`).
  - Contains `typePath`, `42` `PP[1105]` pool-load sites across `37` regions, and `2` constructor traces (`28` writes preinitialized, `29` entries with lazy static init).
- **`verify.dart` (`dart-3.14.3` analyze `No issues found!`, VM & compiled exe)**: **`PASS 2 constructor traces, 42 references, synthetic site checks`**.
- **Modeled boundaries**: allocations (`R17410`/`R18494`), empty list (`R19`), lazy static initialization (`0x670be4`), GC write barriers, runtime heap layout, and dynamic string equality dispatch (`[x21, cid, lsl #3]`) are synthetic/modeled.

---

## 2. `PP[1105]` Resolution & Consumer Classification (All 42 Sites)

Verified directly in `p2/dart/graph.tsv` and `p2/dart/type_ids.json`:

```text
P  1105  ->  O 28459 (cid 48, length 1, field 24: 24869)
         ->  Y 24869 (cid 1515)
         ->  C 1515  (obfuscated class `Sxa` in library `aUg`)
```

- `type_ids.json["24869"] == 1515` independently confirms the object-ref mapping.
- This resolves an **obfuscated snapshot type (`Sxa` in `aUg`)**, **not** its original source class name or a Flutter framework API name.
- **Consumer classification across all `42` `PP[1105]` loads in `37` regions** (next `bl` instruction):
  - **`R6774`**: **`36` sites** (forwards `false` via `PP[9125]` into `R6775`, skipping `R20`).
  - **`R6775`**: **`4` sites** (`R7054` `0x3d3d10`, `R8518` `0x44b580`, `R8743` `0x462b14`, `R8920` `0x472460`; direct call defaults `'gRa'` to `true` and invokes `R20`).
  - **`R18482`**: **`1` site** (`R18474` `0x66a5c0` → `bl #0x66a770`; allocates `cid 365`, `0x16d21c >> 12 = 365`, using `PP[1105]` as generic type arg in `x1`).
  - **`R18481`**: **`1` site** (`R18474` `0x66a5e0` → `bl #0x66a764`; allocates `cid 2344`, `0x92821c >> 12 = 2344`, using `PP[1105]` as generic type arg in `x1`).
- Historical note: earlier reports (`P8_BASELINE.md`, `evidence/p8_regions.tsv`) are preserved unchanged; the prior `R6774` mislabeling (`Navigator.pop`) remains superseded by P12-B7/B8/B9 evidence.

---

## 3. Allocation, Constructor, Restore/Save Chain & `owner+0x47` vs `settings+0x47`

### Allocation & Constructor Flow

- **`R18474`** (`0x66a4ec..0x66a71c`, `560` B): calls **`R18494`** (`0x66aff0`, `0x5eb31c >> 12 = 1515` — allocates `Sxa` / `cid 1515`) at `0x66a538`, then calls **`R14920`** at `0x66a544`.
- **`R14920`** (`0x5fa33c..0x5fa3f0`, `180` B):
  - Calls **`R17410`** (`0x6474b8`, `0x12e71c >> 12 = 302` — allocates `AppSettings` / `cid 302`) at `0x5fa358`.
  - Calls **`R14921`** (`0x5fa3f0..0x5fae54`, `2,660` B; BLs `R18639`, `R19`) at `0x5fa368` with no named arguments (`PP[0x5f8]`).
  - Stores allocated `cfg` at **tagged `owner+0x27`** (`0x5fa374: stur w0, [x1, #0x27]`).
  - Zeroes 8-byte fields `owner+0x07`, `owner+0x13`, `owner+0x1b` (`stur xzr`).
  - Loads static slot `[x26+0x78]+0x8a8` (calling lazy init `0x670be4` if sentinel `[x26+0x90]`) and stores it at `owner+0x0f`.
  - **Does NOT write `owner+0x47`.**
- **`R18493` restore** (`0x66ae84..0x66aff0`, `364` B): calls `R18608`, `R14919`, `R14918`, `R18610`, `R16584`, `R6244`, `R7019`, `R6288`, `R14917`, `R15249` (plus stub `0x6859a0`).
- **`R16883` save** (`0x63a220..0x63a2e8`, `200` B): calls `R18608`, `R15249`, `R16887`, `R7025`, `R7019`, `R18610` (plus stub `0x6859a0`).

### `owner+0x47` vs `settings+0x47` (Confirmed Distinct Objects & Slots)

| Region | Address | Instruction | Target Object & Slot | Type / Value |
| :--- | :--- | :--- | :--- | :--- |
| `R6931` | `0x3c7450` | `stur w1, [x0, #0x47]` | **`owner+0x47`** | `bool` (`false`, `x22+0x30`) |
| `R6931` | `0x3c7488` | `ldur w0, [x1, #0x47]` | **`settings+0x47`** (`wv`, via `R6774` → `[x0+0x27]`) | `String` compared against **`PP[11858]`** (`'NEW'`, `0x172a0`) |
| `R6944` | `0x3c79ec` | `stur w1, [x0, #0x47]` | **`owner+0x47`** | `bool` (`false`, `x22+0x30`) |
| `R6944` | `0x3c7a04` | `ldur w1, [x0, #0x47]` | **`settings+0x47`** (`wv`, via `R6774` → `[x0+0x27]`) | `String` compared against **`PP[11858]`** (`'NEW'`, `0x172a0`) |

Both equality checks push `PP[11858]` (`'NEW'`) and the loaded `wv` pointer onto `[x15]` and dispatch dynamically via `ldr x30, [x21, cid, lsl #3]`. String equality itself is modeled.

---

## 4. Verified `R7026` 23-Key Offset Table & Unicorn Slice Checks

Extracted directly from `R7026` (`0x3d2afc..0x3d2dc8`, `716` B) in `libapp.so`:

| # | Key | Key PP | Map Offset | `cfg` Offset | `R14921` Constructor Default | `AppSettings.fromMap({})` | Notes / Conflicts |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `'u'` | `PP[1779]` | `+0x0f` | `+0x07` | `''` (`PP[31]`) | `''` | Match |
| 2 | `'p'` | `PP[1782]` | `+0x17` | `+0x0b` | `''` (`PP[31]`) | `''` | Match |
| 3 | `'f'` | `PP[1785]` | `+0x1f` | `+0x0f` | `''` (`PP[31]`) | `''` | `fromMap` applies `R06822` aliases |
| 4 | `'t'` | `PP[1788]` | `+0x27` | `+0x13` | `''` (`PP[31]`) | `''` | `fromMap` applies `R06822` aliases |
| 5 | `'dd'` | `PP[1791]` | `+0x2f` | `+0x17` | `''` (`PP[31]`) | `''` | Match |
| 6 | `'tr'` | `PP[1794]` | `+0x37` | `+0x1b` | `''` (`PP[31]`) | `''` | Match |
| 7 | `'cl'` | `PP[1797]` | `+0x3f` | `+0x1f` | `'3A'` (`PP[1798]`) | `'3A'` | Match |
| 8 | `'q'` | `PP[1801]` | `+0x47` | `+0x23` | `'TATKAL'` (`PP[1802]`) | `'TATKAL'` | Match |
| 9 | `'mo'` | `PP[1805]` | `+0x4f` | `+0x27` | `''` (`PP[31]`) | `''` | Match (distinct from `'md'`) |
| 10 | `'pm'` | `PP[1808]` | `+0x57` | `+0x2b` | `'CREDIT_CARD'` (`PP[1809]`) | `'CREDIT_CARD'` | `fromMap` applies `R08771` normalization |
| 11 | `'cn'` | `PP[1812]` | `+0x5f` | `+0x2f` | `''` (`PP[31]`) | `''` | Match |
| 12 | `'ce'` | `PP[1815]` | `+0x67` | `+0x33` | `''` (`PP[31]`) | `''` | Match |
| 13 | `'cv'` | `PP[1818]` | `+0x6f` | `+0x37` | `''` (`PP[31]`) | `''` | Match |
| 14 | `'cna'` | `PP[1821]` | `+0x77` | `+0x3b` | `''` (`PP[31]`) | `''` | Match |
| 15 | `'ui'` | `PP[1824]` | `+0x7f` | `+0x3f` | `''` (`PP[31]`) | `''` | Match |
| 16 | `'nb'` | `PP[1827]` | `+0x87` | `+0x43` | `''` (`PP[31]`) | `''` | Match |
| 17 | `'wv'` | `PP[1830]` | `+0x8f` | `+0x47` | `'OLD'` (`PP[1831]`) | `'OLD'` | Match; `R6931`/`R6944` compare vs `'NEW'` |
| 18 | `'bv'` | `PP[4095]` | `+0x97` | `+0x4b` | `'IRCTC'` (`PP[1854]`) | `'IRCTC'` | **Divergence:** `fromMap` **hardcodes** `'IRCTC'`, ignoring stored value |
| 19 | `'wf'` | `PP[1834]` | `+0x9f` | `+0x4f` | `false` | `false` | Match (`m['wf'] == true`) |
| 20 | `'um'` | `PP[1835]` | `+0xa7` | `+0x53` | `'APP'` (`PP[1840]`) | `'APP'` (if `ui` blank) / `'ID'` | **Divergence:** `fromMap` derives `'ID'` when `ui.trim().isNotEmpty` |
| 21 | `'md'` | `PP[1841]` | `+0xaf` | `+0x57` | `'auto'` (`PP[1843]`) | `'auto'` | `fromMap` maps any non-`'manual'` to `'auto'` |
| 22 | `'sd'` | `PP[1844]` | `+0xb7` | `+0x5b` | `10` (unboxed int64, `8` B) | `10` | `fromMap` clamps `-60..59` |
| 23 | `'pax'` | `PP[1848]` | `+0xbf` | `+0x63` | `[]` (`R19`) | `[]` | Match |

- **Unicorn `2.1.4` 5-instruction `wv` slice (`0x3d2c74..0x3d2c88`)**: executed with synthetic `OLD` (`0x111111`), `NEW` (`0x222222`), and empty (`0x333333`) pointers — wrote `PP[1830]` (`'wv'`) to `map+0x8f` and exact tagged `cfg+0x47` pointer to `map+0x93` in all 3 cases (`('OLD', '0xaaaa0001', '0x111111')`, `('NEW', '0xaaaa0001', '0x222222')`, `('EMPTY', '0xaaaa0001', '0x333333')`).
- **Unicorn `2.1.4` `bv` slice (`0x3d2c88..0x3d2ca0`)**: wrote `PP[4095]` (`'bv'`, offset `0x8008`) to `map+0x97` and tagged `cfg+0x4b` to `map+0x9b` (`0xbbbb0002`, `0x444444`).
- **Runtime behavior unchanged**: `source/lib/settings.dart` and `flutter_app/` were not modified. Divergences above reflect constructor defaults (`R14921`) vs missing/invalid-key coercion in `fromMap` (`R08770`).

### Integrated Offline Review Model

- Added [state_defaults.dart](source/lib/state_defaults.dart) and [p12_b9_defaults.dart](source/test/p12_b9_defaults.dart) (offline review model only; not wired into runtime state).

---

## 5. Regressions & Baseline APK Verification

- **`source/` (`dart-3.14.3`, [p12_b9_source_dart.log](evidence/p12_b9_source_dart.log))**: `analyze lib test` **`No issues found!`**; all 11 prior P1–P9 suites + B5 (`36`) + B6 (`19`+`22`+`40`) + B7 (`18`+`21`) + B8 (`15`+`20`) + **B9 (`50` synthetic + `2` constructor traces, `42` refs / `37` regions)** **PASS**.
- **`flutter_app/` (`Flutter 3.50.0`)**: `flutter analyze --no-fatal-infos`: **`0` errors, `0` warnings, `32` `info` notices**; `flutter test -r expanded` ([p12_b9_flutter_test.log](evidence/p12_b9_flutter_test.log)): **`68/68` PASS**.
- **Baseline 3-ABI debug APK (unchanged, verified without rebuild)**: size **`187,389,777` bytes**, SHA-256 **`dca9c24628a0241d6044fea7d8f68c862d86d7855f10c2c5bb9b875f7106a824`**, `sdkVersion:'24'`, `targetSdkVersion:'36'`, ABIs `arm64-v8a`/`armeabi-v7a`/`x86_64`, bundled `stations.txt` (**`8,989`** non-empty records, `3b160700...`) & `trains.txt` (**`6,176`** non-empty records, `21487341...`).
- **GeckoView labs (`p12_b6_lab`, `p12_b7_lab`)**: preserved untouched to avoid unnecessary rebuilds; `adb devices` empty — runtime visual A/B verification remains **pending**.

## 6. Remaining Limitations

- `Sxa`/`aUg` (`cid 1515`), `gRa`, and `XDe` remain obfuscated names without corroborated source/framework labels.
- `R14920`/`R14921` traces model allocations, `R19`, lazy static init, GC write barriers, and string equality dispatch (`[x21, cid, lsl #3]`).
- Whether `bv` is ever non-`'IRCTC'` in live payloads (beyond `fromMap`'s hardcoded `'IRCTC'`) was not exercised against live services.
- Batch 3 rounding (`Thread+0x7c8`), Batch 4 dynamic equality (`0x51b49c`), and Batch 6/7 GeckoView device-pending runtime status remain unchanged.
- P12 Batch 10 has **not** been started.
