# TatkalPro Mobile v1.0.25 — P12 Batch 6 Isolated GeckoView Lab Build & Runner Transitions Audit

**27 December 2026 · Base commit: `efd10ff1e394be42177c1661a3949d32faed0473` · Kit: `TatkalPro_P12_B6_Gecko_Lab_Runner-zn53da.zip` (9/9 `SHA256SUMS` OK)**

[P12 Batch 5 audit](P12_BATCH5_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [Source Dart log](evidence/p12_b6_source_dart.log) · [VM replay log](evidence/p12_b6_verify_vm.log) · [Exe replay log](evidence/p12_b6_verify_exe.log) · [Flutter log](evidence/p12_b6_flutter_test.log) · [Lab inspect log](evidence/p12_b6_inspect_lab.log)

---

## 1. Priority 1 — Real Isolated ARM64 GeckoView Debug Build

Built strictly in a disposable copy outside the repository (`p12_b6_lab/`). The baseline `flutter_app/` 3-ABI project, `MainActivity`, `minSdkVersion="24"`, and app launcher remain **completely untouched**.

### Verified Mozilla Dependency & Lab Corrections (Reproducible Overlay)

- Reused verified official artifact: **`org.mozilla.geckoview:geckoview-arm64-v8a:162.0.20261214154921`** (Gradle-resolved cache SHA-256 **`7a020fc4f1a169a89663b1343d4ccc7d7c377f0e1ae504b48417b67926bbdbab`**, exact match).
- **Two real integration issues diagnosed & fixed ONLY inside the isolated lab copy** (saved in private `work/p12_b6/overlay/`):
  1. `lib/gecko_lab.dart:15`: `MethodChannel.invokeMethod<int>` returns `Future<int?>`, failing `FutureBuilder<int>` under Dart `3.14` strict typing → changed to `FutureBuilder<int?>`.
  2. `:app:checkDebugAarMetadata`: GeckoView `162.0.20261214154921` requires **`compileSdk 37.2`** (`androidx.core:core:1.19.1` requires `37`+) while the VM only had `android-36` → installed official `platforms;android-37.2` via `sdkmanager` and configured AGP 9 `compileSdk { version = release(37) { minorApiLevel = 2 } }` in `p12_b6_lab/android/app/build.gradle.kts` only.

### Lab APK Verification Results (No Device / Runtime Claim)

- Command: `gradlew --no-daemon -I env_backup/maven-mirror.init.gradle.kts :app:assembleDebug -Ptarget-platform=android-arm64 -Ptarget=lib/gecko_lab.dart`
- Result: **`BUILD SUCCESSFUL in 47s`** (`167` actionable tasks: `77` executed, `90` up-to-date)
- Size: **`291,252,015` bytes** · SHA-256: **`cee148006a3d90bc66098aa0c59222bbe694ffa4406dc01360cb31404d404c79`**
- `inspect_apk.py` ([p12_b6_inspect_lab.log](evidence/p12_b6_inspect_lab.log)): **`PASS APK static checks: arm64, Gecko DEX descriptors, libxul and four extension assets`**
  - `libxul.so` SHA-256: **`7eebe4029331905c919c14913b1f68122bcac12357591935400cdd1abff809e0`** (byte-identical to original APK)
  - Four `assets/tpext/` files (`content.js`, `manifest.json`, `rzp.js`, `upi.js`) match original APK byte-for-byte (**packaged only — not installed/executed**)
- Merged manifest: `package="com.jpttechnologies.tatkalpro_recovery.geckolab"`, **`android:minSdkVersion="26"`**, launcher `recovery.gecko.GeckoLabActivity` (`MAIN`/`LAUNCHER`).
- Compiled Dart kernel (`kernel_blob.bin`, `70,999,304` B): contains `gecko_lab.dart`, `recovery/gecko_lab`, `Gecko offline lab`, `tatkalpro/geckoview`.
- DEX verification (`classes11.dex`): contains `Lrecovery/gecko/GeckoLabActivity;`, `Lrecovery/gecko/RecoveredGeckoFactory;`, `Lrecovery/gecko/RecoveredGeckoSessions;`, `tatkalpro/geckoview`, `recovery/gecko_lab`, and `about:blank`.
- Bundled catalogs inside lab APK: `stations.txt` (`8,989`, `3b1607009cf41c3c3fddb38467a048a049b454a98f516caa16e852cbf3d25e19`), `trains.txt` (`6,176`, `214873414bf180452657b2b380f6e83e43433af819e044aa4d7ec53a43fd0785`).
- Negative test: `inspect_apk.py` **correctly rejected** the baseline 3-ABI APK (`AssertionError` on ABI check).
- **Runtime limitation**: `adb devices` is empty — no live/offline ARM64 emulator execution of `about:blank` rendering, view recreation, or disposal was possible.

---

## 2. Priority 2 — Runner Transitions Recovery (`R6928`, `R6941`, 10 Wrappers)

### ARM64 Probe & Differential Replay

- **`probe.py` (Unicorn `2.1.4`)**: regenerated `cases.json` SHA-256 **`2f28257e846a7b520ddce5c1873c7874a01f0359171b39078176099284264504`** (**byte-identical** to `kit6/cases.json`).
- **22 reset traces** executed completely on synthetic memory (`R6928` & `R6941` × `11` 64-bit signed seeds from `-2^63` to `2^63 - 1`, checking 64-bit wraparound & `null` return).
- **40 wrapper traces** executed normal-stack paths across `10` callback wrappers (`R6869→R16800`, `R6925→R16835`, `R6930→R6931`, `R6935→R16836`, `R6936→R16837`, `R6938→R6939`, `R6943→R6944`, `R6949→R6950`, `R8981→R8982`, `R8983→R8984`) with the **inner callee stubbed**. Stack overflow and inner callee execution were **not** tested.
- `verify.dart` (`dart-3.14.3` analyze `No issues found!`, VM & compiled native exe): **`PASS 22 reset traces, 40 wrapper traces with stubbed targets`**.

### Independent Disassembly, Callers & One-Layer Trace

- **`R6928`** (`0x3c72fc..0x3c7344`, `72` B, owner `_Txa@26504481@ZGg`): exact write order `0x33 += 1`, `0x23 = ''`, `0x9f = ''`, `0x2b = false`, `0x2f = false`, `0xa3 = false`, `0x5f = 0`; **preserves `0x27` & `0x43`**; returns `null`.
- **`R6941`** (`0x3c78b8..0x3c7908`, `80` B, owner `_Txa@26504481@ZGg`): exact write order `0x33 += 1`, `0x23 = ''`, `0x9f = ''`, **`0x27 = ''`**, `0x2b = false`, `0x2f = false`, `0xa3 = false`, **`0x43 = false`**, `0x5f = 0`; returns `null`.
- **All 12 closure callers lie outside `p7_core_regions_dedup.tsv` (`inZGg=False`)**:
  - `R6928` ← `R16835@0x638f8c(PP[15050])`
  - `R6941` ← `R16838@0x6396d4(PP[15069])`
  - `R6881` installs **8** of the 10 wrappers (`6869`×2, `6925`, `6930`, `6935`, `6936`, `6938`, `6943`×3, `6949`×2), plus `R5833`→`6869` and `R9291`→`6925`.
  - `R8980` & `R9219` install `8981` (`PP[15152]`) and `8983` (`PP[15151]`).
- **One layer deeper (evidence only — no live scripts or business claims invented)**:
  - `R6931` (`0x3c73dc..0x3c7570`, `404` B): proven stores to `0x47`, `0x23` (plus `0x0f` on newly allocated object); pool refs `PP[15052]` (`'🔁 Trying the payment again...'`), `PP[15053]`/`PP[15054]`, `PP[11858]` (`'NEW'`), `PP[14728]` (`'review'`); unresolved BLs `R6926`, `R6774`, `R6278`, `R16792`, `R6788`, `R6800`, `R1178`.
  - `R6939` (`0x3c77dc..0x3c7854`, `120` B): store to `0x0f` on allocated object; pool ref `PP[15064]` (invalid-input scroll/focus JS); unresolved BLs `R18732`, `R18736`, `R9`, `R16792`, `R18639`.
  - `R6944` (`0x3c798c..0x3c7a68`, `220` B): store to `0x47`; pool refs `PP[11858]` (`'NEW'`), `PP[14746]`/`PP[14939]` (PNR watcher JS), `PP[15072]`; unresolved BLs `R6926`, `R6774`, `R6278`, `R16792`, `R18639`, `R18647`.

### Integrated Offline Source

- Added [runner_transitions.dart](source/lib/runner_transitions.dart) and [p12_b6_runner.dart](source/test/p12_b6_runner.dart) (preserves B5 `runner_slots.dart`, never connected to live actions; all offsets remain unlabeled).

---

## 3. Priority 3 — Full Regressions & Both Builds Verified Separately

- **`source/` (`dart-3.14.3`)** ([p12_b6_source_dart.log](evidence/p12_b6_source_dart.log)): `analyze lib test` **`No issues found!`**; all 11 prior P1–P9 suites PASS + `p12_b5_runner.dart` (`36`+`91`) PASS + `p12_b6_runner.dart` (**`19` synthetic + `22` reset + `40` wrapper traces PASS**).
- **`flutter_app/` (`Flutter 3.50.0`)**: `flutter analyze --no-fatal-infos` **`0` errors, `0` warnings, `32` `info` notices**; `flutter test -r expanded` ([p12_b6_flutter_test.log](evidence/p12_b6_flutter_test.log)) **`68/68` PASS**.
- **Baseline 3-ABI debug APK (`repo/flutter_app/`, `minSdkVersion="24"`)**: **`BUILD SUCCESSFUL in 14s`** (`238` tasks: `16` executed, `222` up-to-date); size **`187,389,777` bytes**, SHA-256 **`dca9c24628a0241d6044fea7d8f68c862d86d7855f10c2c5bb9b875f7106a824`**; verified ABIs (`arm64-v8a`, `armeabi-v7a`, `x86_64`) and both catalogs (`8,989`/`6,176`).
- **Isolated ARM64 GeckoView lab APK (`p12_b6_lab/`, `minSdkVersion="26"`, `compileSdk 37.2`)**: **`BUILD SUCCESSFUL in 47s`**; size **`291,252,015` bytes**, SHA-256 **`cee148006a3d90bc66098aa0c59222bbe694ffa4406dc01360cb31404d404c79`**. Both APKs remain local/private only.

---

## 4. Remaining Limitations & Blockers

- **No authorized ARM64 Android emulator/device attached** (`adb devices` empty) — runtime rendering of `about:blank`, view creation/disposal/recreation in GeckoView remains unverified at runtime.
- Baseline `flutter_app/` remains `minSdk 24` / 3-ABI without GeckoView native wiring (intentionally preserved).
- `R6928`/`R6941` offsets remain unlabeled; 10 wrapper probes stub inner callees and do not test stack overflow; `R6931`/`R6939`/`R6944` callees remain unresolved.
- Batch 3 rounding (`Thread+0x7c8`), Batch 4 dynamic equality (`0x51b49c`), and Batch 5 `initSurfaceAndroidView` candidate status remain unchanged.
- P12 Batch 7 has **not** been started.
