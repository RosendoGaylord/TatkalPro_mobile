# TatkalPro Mobile v1.0.25 — P12 Batch 5 GeckoView Surface & Runner Slots Audit

**27 December 2026 · Base commit: `762ce2b1eee5b3e1d4131b031307c11e72f89756` · Kit: `TatkalPro_P12_B5_Gecko_Runner_Kit-pthjr4.zip` (10/10 `SHA256SUMS` OK)**

[P12 Batch 4 audit](P12_BATCH4_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [Source Dart log](evidence/p12_b5_source_dart.log) · [VM replay log](evidence/p12_b5_verify_vm.log) · [Exe replay log](evidence/p12_b5_verify_exe.log) · [Factory check log](evidence/p12_b5_check_factory.log) · [Flutter log](evidence/p12_b5_flutter_test.log)

---

## 1. Evidence & Verification Summary

Reproduced cleanly outside the repository against `work/` before any source edits:
- **`probe.py` (Unicorn `2.1.4`)**: `111 ZGg regions, shared 7 Gecko 10 BL sites 502 leaf runs 91 closure probes 3`
  - Private `graph.json` SHA-256: **`eeee49e171539b4216d2b366e21e8137d889b29ac45fc1bea8a9bb4627a5b40d`** (**byte-identical** to kit)
  - Private `cases.json` SHA-256: **`71567ea09005a644cdec2893bd4b0c9e989bd94cd1d13341ff860843d4b9e880`** (**byte-identical** to kit)
- **`verify.dart` (`dart-3.14.3`)**: `analyze` `No issues found!`; VM and compiled native executable both print **`PASS 91 final slot projections and return values across 13 regions`**.
- **`check_factory.py`**: **`PASS synthetic factory attach, SID, focus, stale and repeated disposal`** (disposable test doubles only — not added to app).

---

## 2. Section A — GeckoView Surface & Native Dependency Verification

### Static Binary & Original APK Findings

- **`org.mozilla.geckoview.BuildConfig`** (from original APK Smali):
  - `MOZ_APP_VERSION = "162.0.1"`, `GRE_MILESTONE = "162.0.1"`, **`MOZ_APP_BUILDID = "20261214154921"`**, `MOZ_UPDATE_CHANNEL = "release"`, **`MIN_SDK_VERSION = 26`**.
  - Native libraries (`libxul.so` `156,136,328` B, `libmozglue.so`, `libnss3.so`, etc.) ship for **`arm64-v8a` ONLY** inside the original APK.
- **Exact Official Mozilla Artifact Identified & Verified**:
  - `org.mozilla.geckoview:geckoview-arm64-v8a:162.0.20261214154921` (`94,069,353` B, SHA-1 `6654db367201ad0a925036d906a2ca5b9df38636` verified against Mozilla Maven `.sha1`, SHA-256 `7a020fc4f1a169a89663b1343d4ccc7d7c377f0e1ae504b48417b67926bbdbab`).
  - `jni/arm64-v8a/libxul.so` inside the official AAR is **SHA-256 byte-identical** to `lib/arm64-v8a/libxul.so` inside the original TatkalPro v1.0.25 APK: **`7eebe4029331905c919c14913b1f68122bcac12357591935400cdd1abff809e0`**.
- **`setViewBackend(2)` Resolved Against Real API**:
  - `GeckoView.BACKEND_SURFACE_VIEW = 1`
  - **`GeckoView.BACKEND_TEXTURE_VIEW = 2`** — matches `l60.smali` line 69 and `RecoveredGeckoFactory.java` line 38 exactly.
- **`R11221–R11227` Static Check & Modeled Boundaries**:
  - `R11221` constructs `{'sid': session.sid}` (`PP[10284] = 'sid'`) and calls `R11222` (`PP[13298] = 'tatkalpro/geckoview'`).
  - `R11223`/`R11224` reference obfuscated class IDs (`cid 3867` `_cea@173227590@oPg`, `cid 3984` `ZD@dart:ui`, `cid 677` `Jda@lPg`); business meanings are **not** invented.
  - `R11225` calls `R5759` (`0x375c94`) on focus change.
  - `R11226` retains closure `R11227` and `PP[13322]` (`cid 3890` `kaa@yIg`, `opaque`).
  - `R11227` (`probe.py` **3 closure probes**) executes allocator `R18094` (`0x65ddcc`, `cid 1678` `uJ@xLg`) and constructor `R3714` (`0x3041d0`) with **mocked** BL destinations, verifying stack `PP[6593]`/`null`, descriptor `PP[6590]`, receiver, and saved return.
  - **`PlatformViewsService.initSurfaceAndroidView` in `gecko_surface.dart` is a candidate compatibility choice**, not proven from `libapp.so` alone.

### Real Embedding & GeckoView Compilation (Review-Only Sources)

- Added review-only Android classes under `source/android/recovery/gecko/`:
  - [RecoveredGeckoFactory.java](source/android/recovery/gecko/RecoveredGeckoFactory.java)
  - [RecoveredGeckoSessions.java](source/android/recovery/gecko/RecoveredGeckoSessions.java) (per-engine registry implementing `RecoveredGeckoFactory.Sessions`, `registerOnce` under `tatkalpro/geckoview`, `USER_AGENT_MODE_MOBILE = 0`, `VIEWPORT_MODE_MOBILE = 0`, identity-checked `clearIfOwner`, never closes a replacement session on stale disposal, requires real caller-supplied `GeckoRuntime` — zero fake sessions)
- **Real `javac` compile verification**: Both classes compiled cleanly (`0` errors; 5 `OptIn` missing-annotation warnings from omitting transitive `androidx.annotation`) against:
  - `/opt/android-sdk/platforms/android-36/android.jar`
  - `flutter_embedding_debug-1.0.0-371f77202a73e8dff57a8b3bff75bca55c090aee.jar`
  - `geckoview-arm64-v8a-162.0.20261214154921.aar` (`classes.jar`)

### Flutter Surface Integration (Mocked Channel Only)

- Integrated [gecko_surface.dart](flutter_app/lib/gecko_surface.dart) (added missing `import 'package:flutter/rendering.dart';` for `PlatformViewHitTestBehavior` in Flutter `3.50.0` — no behavior or test weakened).
- Integrated [gecko_surface_test.dart](flutter_app/test/gecko_surface_test.dart) (`3/3` PASS) and added [p12_b5_gecko_extended_test.dart](flutter_app/test/p12_b5_gecko_extended_test.dart) (`1/1` PASS: session replacement `1001 → 1002`, distinct `viewId` vs `sid`, stale-only disposal, and `nativeReady: false` fallback downgrade).
- Not wired to any live WebView URL or fake production session.

### Exact Blockers Preventing Native Runtime Wiring in `flutter_app/android/`

1. **`minSdkVersion` mismatch**: `flutter_app` currently resolves **`minSdkVersion="24"`**, whereas GeckoView `162.0.20261214154921` requires **`MIN_SDK_VERSION = 26`**.
2. **ABI mismatch**: Original APK ships `libxul.so` (`156` MB) for **`arm64-v8a` only**, while `flutter_app` builds a **3-ABI** debug APK (`arm64-v8a`, `armeabi-v7a`, `x86_64`).
3. **No emulator / device attached** (`adb devices` empty) — offline blank-document rendering inside a live GeckoView cannot be verified yet.
4. **WebExtension assets (`assets/tpext/`)** are not staged/wired into `flutter_app`.

---

## 3. Section B — Runner Slots Recovery (`ZGg` Static Index & Isolated Transitions)

- Integrated offline review model [runner_slots.dart](source/lib/runner_slots.dart) and synthetic tests [p12_b5_runner.dart](source/test/p12_b5_runner.dart) (never wired to live actions).
- **Independent disassembly check of `graph.json`**: **18/18** `closure_refs` pool-load instructions verified directly via Capstone against `libapp.so`.
- **`graph.json` scope** (private evidence, not committed publicly): `111` `ZGg`-associated regions (`7` shared), `502` direct `BL` sites (includes framework/runtime calls), `18` closure refs — **not** an exhaustive call graph or `111` recovered functions.
- **Callers & owners of all 13 tested regions** (all **0** direct `BL` callers in `graph.json`; invoked via `PP` closure slots):
  - `R6258` (`0xb3 = null`): `_Txa@26504481@ZGg`, called via `R6232@0x3996f8(PP[14954])`, `R6797@0x3be148(PP[14864])`
  - `R6803` (`0x5f = captured` signed Smi, returns tagged `w0`): `_Txa@26504481@ZGg`, called via `R6802@0x3be9ec(PP[14890])`
  - `R6885` (`0x8b = null`, `0x5f = -1`): `_Txa@26504481@ZGg`, called via `R6884@0x3c426c(PP[15090])`
  - `R6924` (`0x73 = true`): `_Txa@26504481@ZGg`, called via `R6923`, `R6934`, `R6939`, and `R16837` (outside `ZGg`)
  - `R6927` (`0x6f = null`): `_Txa@26504481@ZGg`, called via `R6926@0x3c72ac(PP[15051])`
  - `R6948` (`0x73 = false`): `_Txa@26504481@ZGg`, called via `R6947@0x3c8a94(PP[15075])`
  - `R6959` (`0xb7 = true`): `_Txa@26504481@ZGg`, called via `R6958@0x3c9b48(PP[15135])`
  - `R6967` (`0xb7 = false`): `_Txa@26504481@ZGg`, called via `R6966@0x3ca750(PP[14682])`
  - `R8885` (`0x1b = false`): shared `_Txa@26504481@ZGg`, `_mya@706296674@fUg`, called via `R8884`, `R9221`
  - `R9224` (`0x1b = true`): `_Txa@26504481@ZGg`, called via `R9223@0x480720(PP[15172])`
  - `R9292` (`0x33 += 1`, `0x23 = ''`, `0x9f = ''`): `_Txa@26504481@ZGg`, called via `R9291@0x4870dc(PP[15301])`
  - `R9299` (`0xa7 = false`): `_Txa@26504481@ZGg`, called via `R9298@0x487aa0(PP[15319])`
  - `R14712` (no-op returning `null`): shared across `6` libraries (`111` `PP` caller sites)
- All offsets remain labeled strictly by offset without speculative business names.

---

## 4. Section C — Regression Suites & Debug Build

- **`source/` (`dart-3.14.3`)** ([p12_b5_source_dart.log](evidence/p12_b5_source_dart.log)):
  - `dart-3.14.3 analyze lib test`: **`No issues found!`**
  - All 11 prior suites PASS (`verify` `189`, `models` `434`+`83`, `p3` `486`+`50`, `p5` `378`, `p6` `31`, `p6_batch2` `522`, `p6_batch3` `17`, `p7_batch1` `22`, `p7_batch3` `40`, `p8` `37`, `p9` `23`)
  - `p12_b5_runner.dart`: **`PASS 36 synthetic P12-B5 RunnerSlots checks + 91 private replay cases`**
- **`flutter_app/` (`Flutter 3.50.0`)**:
  - `flutter analyze --no-fatal-infos`: **PASS** (`0` errors, `0` warnings, `32` `info` notices — `deprecated_member_use` on `material.dart` etc.)
  - `flutter test -r expanded` ([p12_b5_flutter_test.log](evidence/p12_b5_flutter_test.log)): **PASS — `68/68`** (`64` prior + `3` `gecko_surface_test.dart` + `1` `p12_b5_gecko_extended_test.dart`)
- **Isolated multi-ABI debug APK rebuild**: **`BUILD SUCCESSFUL in 23s`** (`238` actionable tasks: `23` executed, `215` up-to-date).
  - Size: **`187,389,777` bytes**
  - SHA-256: **`dca9c24628a0241d6044fea7d8f68c862d86d7855f10c2c5bb9b875f7106a824`**
  - Bundled `stations.txt`: **`8,989`**, SHA-256 `3b1607009cf41c3c3fddb38467a048a049b454a98f516caa16e852cbf3d25e19`
  - Bundled `trains.txt`: **`6,176`**, SHA-256 `214873414bf180452657b2b380f6e83e43433af819e044aa4d7ec53a43fd0785`
  - ABIs: `arm64-v8a`, `armeabi-v7a`, `x86_64`. Local/private only — **not committed or published**.

---

## 5. Remaining Limitations

- GeckoView native runtime wiring remains blocked on `minSdkVersion 24` vs `26`, `arm64-v8a`-only `libxul.so` vs 3-ABI debug APK, missing `assets/tpext/`, and zero attached Android device/emulator.
- `initSurfaceAndroidView` is a candidate compatibility choice; obfuscated `ZGg` slot offsets remain unlabeled; `R11227` uses mocked BL targets in `probe.py`.
- Batch 3 rounding (`Thread+0x7c8`) and Batch 4 dynamic equality (`0x51b49c`) caveats remain unchanged.
- P12 Batch 6 has **not** been started.
