# TatkalPro Mobile v1.0.25 — P12 Batch 8 Lookup & Closure-Cache Audit

**28 December 2026 · Base commit: `4aa1d4f28a277b995755879d840d3e734b1179b9` · Kit: `TatkalPro_P12_B8_Lookup_Kit-85qe9b.zip` (5/5 `SHA256SUMS` OK)**

[P12-B7 audit](P12_BATCH7_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [Source Dart log](evidence/p12_b8_source_dart.log) · [VM log](evidence/p12_b8_verify_vm.log) · [Exe log](evidence/p12_b8_verify_exe.log) · [Flutter log](evidence/p12_b8_flutter_test.log)

---

## 1. Original ARM64 Verification (`probe.py` & `verify.dart`)

- **`probe.py` (Unicorn `2.1.4`)**: executed original `R6774`, `R6775`, `R6776`, `R3538`, and `R6777` ranges on synthetic memory.
  - `cases.json` SHA-256: **`11ce009f82ca0fbbfbe8a7b211dd9d90623b1edac55afe272be41d3a479b9265`** (**byte-identical** to `kit8/cases.json`).
  - Covers **`16` normal input combinations** + **`4` missing-owner guards** (`20` unique cases total).
- **`verify.dart` (`dart-3.14.3` analyze `No issues found!`, VM & compiled exe)**: **`PASS 20 unique lookup input cases with modeled boundaries`**.
- **Modeled boundaries**: `R6782` (returns synthetic non-null object in supplied fixture), allocations (`R18732`/`R18736`), indirect dispatch (`0x200180`), runtime types, `R20`, and null exception boundary (`R18647`). Stack overflow and GC write barriers were **not** tested.

---

## 2. Independent Disassembly & Cache Findings

### `R6774` vs Direct `R6775` (`R20` Call Difference)

- `R6774` (`0x3bb50c..0x3bb574`, `104` B) explicitly forwards **`false`** (`x22+0x30`) via descriptor **`PP[9125]`** = `[1, 2, 2, 1, 'gRa', 1, None]` into `R6775`.
- Direct `R6775` (`0x3bb574..0x3bb804`, `656` B) defaults `'gRa'` (`PP[6430]`) to **`true`** (`x22+0x20`) and calls **`R20`** (`0x3bb638`).
- Because `R6774` passes `false`, `0x3bb614: tbnz w0, #4, #0x3bb63c` **skips `R20`** — matching the B7 caller sites (`R6931` & `R6944`) that call `R6774` and dereference `[x0+0x27] → [+0x47]` vs `PP[11858]` (`'NEW'`).
- **Not `Navigator.pop`**: exact framework API names (`gRa`, `XDe`, `PP[1105]`) remain intentionally unlabeled until corroborated.

### Distinct Object Writes & Closure Caching (`R6776`, `R3538`, `R6777`)

- **`R6776`** (`0x3bb804..0x3bb920`, `284` B):
  - Checks `box+0x0b` (`owner`); if `null`, jumps to guard (`R18647`).
  - Writes **`owner+0x4b = false`** (`0x3bb838`) before the cache check, and writes **`owner+0x4b = true`** (`0x3bb8ec`) after.
  - Checks **`box+0x0f`**: if `null` (cold path), calls `R3538` twice, invokes `R6777` (`PP[1112]='XDe'`, `PP[1113]='<anonymous closure>'`) to allocate a closure, dispatches `[0xc54]` if present, and **caches the closure in `box+0x0f`** (`0x3bb8b4`) — **NOT** the final returned value.
  - Tail calls `R3538` (`0x2fa090`) and returns **`wrapped+0x0b`** (`owner+0x17 → +0x13 → +0x13 → +0x0b`).
- **`R3538`** (`0x2fa090..0x2fa158`, `200` B): traverses `box+0x0b → +0x17 → +0x13 → +0x13` and calls `PP[2218]`/`PP[5991]` (and `PP[5988]`/`PP[5993]` when `box+0x07 != null`).
- **`R6777`** (`0x3bb920..0x3bb9c0`, `160` B): allocates 2-slot context (`owner`, `arg`), builds `XDe` closure (`PP[1112]`), dispatches `[0xc54]` if `arg != null`, and returns `<anonymous closure>` (`PP[1113]`).
- **`R12385`** (`0x55bcdc..0x55bd68`, `140` B, called by `R6782`): defaults `TypeArguments` `PP[2217]` (cid `48`), reads `[x0+0x27]`, validates via `R18616` (`PP[2224]` cid `53`), and calls `R21` (`0x211030`).
- **`PP[1105]`**: class `48` (`TypeArguments`); concrete generic type parameter is **not** recorded in `pool.json`/`type_ids.json` and remains unresolved.

### Extended Separate Unicorn Probes (Supplied `cases.json` Unmodified)

1. **Cold → Warm cache test on identical receiver with mutated underlying value (`val1` → `val2`)**:
   - Cold call returned `val1` with `1` write to `box+0x0f` (`['lookup', 'build_closure_fn1', 'dispatch', 'build_closure_fn2']`).
   - Warm call returned **`val2`** with **still `1` total write** to `box+0x0f` and **zero closure rebuilds** (`['lookup']`), proving live value reads pass through without replacing the cached closure.
2. **Null `R6782` return**: `R6775` returned `null` directly (`['lookup']`) without entering `R6776`.

### Integrated Offline Source

- Added [lookup_trace.dart](source/lib/lookup_trace.dart) and [p12_b8_lookup.dart](source/test/p12_b8_lookup.dart) (offline review model only; never wired to live dispatch or used as a substitute for a Flutter provider).

---

## 3. Regressions, Baseline APK & GeckoView Lab Status

- **`source/` (`dart-3.14.3`, [p12_b8_source_dart.log](evidence/p12_b8_source_dart.log))**: `analyze` **`No issues found!`**; all 11 prior P1–P9 suites + B5 (`36`+`91`) + B6 (`19`+`22`+`40`) + B7 (`18`+`21`) + **B8 (`15` synthetic + `20` private replay)** **PASS**.
- **`flutter_app/` (`Flutter 3.50.0`)**: `flutter analyze --no-fatal-infos`: **`0` errors, `0` warnings, `32` `info` notices**; `flutter test -r expanded` ([p12_b8_flutter_test.log](evidence/p12_b8_flutter_test.log)): **`68/68` PASS**.
- **Baseline 3-ABI debug APK (`minSdk 24`)**: **`BUILD SUCCESSFUL in 38s`** (`238` tasks: `16` executed, `222` up-to-date); size **`187,389,777` bytes**, SHA-256 **`dca9c24628a0241d6044fea7d8f68c862d86d7855f10c2c5bb9b875f7106a824`**; ABIs `arm64-v8a`/`armeabi-v7a`/`x86_64`, catalogs `8,989`/`6,176` verified (local/private only).
- **GeckoView B7 marker lab**: preserved untouched (`291,254,243` B, SHA-256 `da5c3c65...`); `adb devices` empty — runtime visual A/B verification remains **pending** (not rebuilt to conserve quota).

## 4. Remaining Limitations

- Exact framework API names for `R6774`/`R6775`, obfuscated `gRa`/`XDe`, and concrete `PP[1105]` `TypeArguments` remain unresolved.
- `R6774`–`R6777` probe mocks allocations, indirect dispatch, `R20`, GC write barrier, and stack overflow.
- Batch 3 rounding (`Thread+0x7c8`), Batch 4 dynamic equality (`0x51b49c`), and Batch 7/B6 GeckoView device-pending status remain unchanged.
- P12 Batch 9 has **not** been started.
