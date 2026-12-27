# TatkalPro Mobile v1.0.25 — P12 Batch 7 Runner Control Flow & GeckoView Marker Lab Audit

**27 December 2026 · Base commit: `92096f329278f62ec4fdebb20b6df8aa40a068dc` · Kit: `TatkalPro_P12_B7_Runner_Gecko_Kit-gpmzfc.zip` (7/7 `SHA256SUMS` OK)**

[P12-B6 audit](P12_BATCH6_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [Source Dart log](evidence/p12_b7_source_dart.log) · [VM log](evidence/p12_b7_verify_vm.log) · [Exe log](evidence/p12_b7_verify_exe.log) · [Visual selftest](evidence/p12_b7_visual_selftest.log) · [Lab inspect](evidence/p12_b7_inspect_lab.log)

---

## 1. Runner Control Flow (`probe.py`, `R6930/31`, `R6938/39`, `R6943/44`)

- **`probe.py` (Unicorn `2.1.4`)**: `cases.json` SHA-256 **`9425243e26d3eedbaf4a319776145bbc6f8427ef3a50477a3a6f2101a9762e93`** (**byte-identical** to `kit7/cases.json`).
- **`verify.dart` (`dart-3.14.3` analyze `No issues found!`, VM & compiled exe)**: **`PASS 21 unique projected paths with modeled external calls`** (includes overlapping callbacks and 2 early stops at `R18647`).
- **Modeled boundaries**: equality dispatch, allocations (`R18732`/`R18736`), `R9`, `R6775` result object, `R6278`, `R16792`, `R6788`, `R6800` (negative labels `-6788`/`-6800`), and `R1178`. No scripts, timers, or live workflows executed.
- **Verified `PP`→region mappings**: `PP[15051]→R6927` (writes `0x6f=null`), `PP[15063]→R6924` (writes `0x73=true`), `PP[15055]→R6933` (guard `0x1f`, script `PP[14939]`), `PP[15056]→R6932` (guard `0x1f`, script `PP[14746]`).
- **`R6926` guard (`0x3c7254..0x3c72dc`)**: invokes `PP[15051]` (`R6927`) via `R9` **only** when both `obj+0x0f != null` AND `obj+0x6f != null`.
- **`R1178` scheduling arg types (`0x3c74e0..0x3c74f8` & `0x3c7538..0x3c7550`)**: passes closure (`PP[15055]` or `PP[15056]`), `PP[742]` (`TypeArguments`, cid `48`), and `PP[14727]` (`la@dart:core`, cid `4032`, `field_end: 16`, unboxed mask `c` — `Duration`-like layout, **timing NOT assumed**).
- **Integrated offline source**: [runner_paths.dart](source/lib/runner_paths.dart) + [p12_b7_runner.dart](source/test/p12_b7_runner.dart) (never connected to real dispatch).

### Confirmed `R6774` Interpretation Conflict

- **Older label** (`P8_BASELINE.md:31`, `evidence/p8_regions.tsv:16`, preserved historically untouched): `R6774` = `Navigator.pop` wrapper.
- **Direct ARM64 contradiction**:
  - `R6774` (`0x3bb50c..0x3bb574`, `104` B) passes `false` (`x22+0x30`) + descriptor `PP[9125]` (`[1, 2, 2, 1, 'gRa', 1, None]`) into `R6775` (`0x3bb574..0x3bb804`, `656` B).
  - `R6775` calls `R6782` (`0x3bbb20..0x3bbcdc`, `444` B), checks non-null, and reads `[x1, #0x57]` vs `[x26, #0x90]`.
  - **Both** `R6931` (`0x3c7438..0x3c7448`) and `R6944` (`0x3c79d4..0x3c7a0c`) dereference **`[x0, #0x27]`** on `R6774`'s return value, then compare **`[ref+0x47]`** against **`PP[11858]` (`'NEW'`)**.
- **Conclusion**: `R6774` is **NOT** `Navigator.pop`; it performs an object/state lookup whose `+0x27` reference exposes `+0x47`. Exact Flutter API name remains unlabeled until corroborated.

---

## 2. Isolated GeckoView Visual Marker Lab (`p12_b7_lab/`)

- Reused `p12_b6_lab/` overlay (official `geckoview-arm64-v8a:162.0.20261214154921` AAR `7a020fc4...`, `compileSdk 37.2`, `minSdk 26`, ARM64 only) without modifying `p12_b6_lab/` or baseline `flutter_app/`.
- `visual.py selftest` (system Python 3 + Pillow): **`PASS synthetic images only: both patterns, reversed and blank controls`**.
- Patched fresh copy `p12_b7_lab/` via `visual.py patch` (retains `blank`, adds fixed local `markerA`/`markerB` HTML bands + `Detach` — zero URL inputs, extensions **not** installed/executed) plus debug-only `Log.i("GeckoLab", ...)` for `sid`, `viewId`, `attach`, `release`, `onPageStop` (zero page data/PII). Overlay diffs saved privately in `work/p12_b7/overlay/`.
- **Build & static APK verification**:
  - `gradlew :app:assembleDebug -Ptarget-platform=android-arm64 -Ptarget=lib/gecko_marker.dart`: **`BUILD SUCCESSFUL in 1m 2s`** (`167` tasks: `163` executed, `4` up-to-date)
  - Size: **`291,254,243` bytes** · SHA-256: **`da5c3c65f636b84cd8c0b2410bb7e67ccecb0defc92296e86d89f5591ebdc4aa`**
  - `inspect_apk.py`: **`PASS APK static checks: arm64, Gecko DEX descriptors, libxul and four extension assets`** (`libxul.so` `7eebe402...` identical to original APK)
  - Manifest: `com.jpttechnologies.tatkalpro_recovery.geckolab`, `minSdkVersion="26"`, `recovery.gecko.GeckoLabActivity`
  - Kernel: `gecko_marker.dart`, `markerA`, `markerB`, `Detach`, `recovery/gecko_lab` confirmed
  - DEX: `GeckoLabActivity`, `RecoveredGeckoFactory`, `RecoveredGeckoSessions`, `onPageStop sid=`, `attach sid=`, `release sid=` confirmed
  - Catalogs: `stations.txt` (`8,989`, `3b160700...`), `trains.txt` (`6,176`, `21487341...`)
- **Runtime limitation**: No ARM64 emulator/device attached (`adb devices` empty); visual A/B screenshot verification and detach/reattach runtime logs remain **pending**.

---

## 3. Regressions & Baseline Build Status

- **`source/` (`dart-3.14.3`, [p12_b7_source_dart.log](evidence/p12_b7_source_dart.log))**: `analyze` **`No issues found!`**; all 11 prior P1–P9 suites + B5 (`36`+`91`) + B6 (`19`+`22`+`40`) + **B7 (`18` synthetic + `21` private replay)** **PASS**.
- **`flutter_app/` (`Flutter 3.50.0`)**: `flutter analyze --no-fatal-infos` **`0` errors, `0` warnings, `32` `info` notices**; `flutter test -r expanded` **`68/68` PASS**.
- **Baseline 3-ABI debug APK**: unchanged (`minSdk 24`, `187,389,777` B, SHA-256 `dca9c24628a0241d6044fea7d8f68c862d86d7855f10c2c5bb9b875f7106a824`, ABIs `arm64-v8a`/`armeabi-v7a`/`x86_64`, catalogs `8,989`/`6,176`).

## 4. Remaining Limitations

- `R6774` exact Flutter API name and `PP[14727]` delay duration remain unconfirmed; `runner_paths.dart` models external calls and is offline-only.
- No ARM64 emulator/device for `visual.py check A.png B.png` runtime screenshot verification; `tpext` packaged only.
- Batch 3 rounding (`Thread+0x7c8`) and Batch 4 dynamic equality (`0x51b49c`) caveats remain unchanged.
- P12 Batch 8 has **not** been started.
