# TatkalPro Mobile v1.0.25 — P11 Baseline (Batches 1–6)

**27 December 2026 · Base handover commit: `27cdff2bc4f240b88639e4f5a54ac56f93ead1ef` · P10 archive: `backup/p10-batch6` (`53c50e67682e9e74b3da581fd6129a63560243ee`)**

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P11 inventory](P11_INVENTORY.md) · [P11 testing](P11_TESTING.md) · [Build status](BUILD_STATUS.md) · [Recovery status](RECOVERY_STATUS.md)

---

## 1. Environment Migration & P10 Reproduction

- Reassembled and verified `TatkalPro_Mobile_v1.0.25_P10_Batch6_Recovery.zip` (`157,327,663` B, SHA-256 `c060bdaa9dcfabe856cf824aee8919aeb5233014bec81a90d932b0edaee7c325`, `16,092` manifest entries).
- Recreated full recovery toolchain via `env_backup/setup_recovery_env.sh` (`dart-3.14.3` separate from Flutter `3.50.0` bundled Dart `3.14.0`, OpenJDK `21` default with OpenJDK `25` side-by-side for Ghidra `12.2`, Python `3.12.16` venv with Unicorn `2.1.4` / Capstone `5.0.9` / pyelftools `0.33` / pytest `9.2.0`, JADX `1.5.7`, APKTool `3.0.3`, Smali/Baksmali `3.0.10`, ARM64 binutils, LLVM `18.1.3`, radare2, QEMU ARM64, Blutter).
- Populated `work/tools/jvm4/` (ASM `9.8` + Robolectric Android 10 JAR) from Google's Maven Central mirror (full TLS).
- Independently reproduced:
  - `gecko_bridge.dart` byte-identity vs `74be599` (**PASS**)
  - Full P1–P9 offline Dart suite (**ALL PASS**, `dart-3.14.3 analyze lib test`: `No issues found!`)
  - P7 Batch 5 `dm0.class` differential JVM trace (**100 identical lines, 0 diff**)
  - P7 Batch 3 Unicorn ARM64 emulation (**13/13 PASS**)
  - P10 Flutter tests (**11/11 PASS**) and P10 isolated multi-ABI debug APK (`BUILD SUCCESSFUL in 5m`, SHA-256 `51dc70c01e49f5c6af61c7fe6c6a9a3a003f4ba023e6611cbdc874a9a5b00008`, differs from prior `93eb3c53...` due to build environment/debug signing).

---

## 2. P11 Batch 1 — Real Device Persistence Wiring

- Confirmed original plugin list directly from `GeneratedPluginRegistrant.java` and `NOTICES.Z`: `flutter_secure_storage`, `shared_preferences_android`, `url_launcher_android`, `package_info_plus`, `webview_flutter_android`, `jni`, `jni_flutter`.
- Added real plugins to [flutter_app/pubspec.yaml](flutter_app/pubspec.yaml): `flutter_secure_storage: ^11.2.0`, `shared_preferences: ^2.5.6`, `url_launcher: ^6.3.3`, `package_info_plus: ^10.2.2`.
- Built testable adapter layer in [native_adapters.dart](flutter_app/lib/platform/native_adapters.dart) (`FlutterSecureStorageAdapter`, `SharedPreferencesAdapter`, `UrlLauncherAdapter`, `PackageInfoAdapter`).
- **Honest cipher note**: Original APK `R7023` references v9/v10 defaults (`RSA_ECB_PKCS1Padding` / `AES_CBC_PKCS7Padding`). `flutter_secure_storage` `11.2.0` upgrades defaults to `RSA_ECB_OAEPwithSHA_256andMGF1Padding` / `AES_GCM_NoPadding` with `migrateOnAlgorithmChange: true` and `resetOnError: true`. `RecoveredStorageSchema.androidOptions()` preserves the exact `R7023` reference map.
- Upgraded [AppStateController](flutter_app/lib/state/app_state.dart) with:
  - Full 23-key `cfg_secure` codec (`dd`, `pm`, `um`, `ui`, `wv`, `bv`, `wf`, `md`, `sd.clamp(-60, 59)`, `pax`).
  - Legacy `cfg` → `cfg_secure` migration (`R14918` / `R07019`).
  - `extra_trains` persistence via `SharedPreferences` (deduplicated, capped at `200` per `R17496` / `R08897`).
  - Max `6` passengers enforcement (`R07064` / `R07065`) + `removePassenger`.
  - `InMemorySecureStore`, `InMemoryAsyncSecureStore`, and `InMemoryPreferencesStore` preserved strictly for automated tests.
  - `tp_license_v1` preserved completely untouched (no bypass).

---

## 3. P11 Batch 2 — Original Asset Integration

- Added [tool/stage_assets.py](flutter_app/tool/stage_assets.py) and gitignored raw APK blobs (`/flutter_app/assets/stations.txt`, `/flutter_app/assets/trains.txt`).
- Independently verified and staged locally from preserved original APK (`4c8de2552fdf72df25c4495ac298bd762e987af3bb4a2fca446a3db600fb34de`):
  - `stations.txt`: `134,573` B, **`8,989`** valid records, SHA-256 `3b1607009cf41c3c3fddb38467a048a049b454a98f516caa16e852cbf3d25e19`.
  - `trains.txt`: `197,402` B, **`6,176`** valid records, SHA-256 `214873414bf180452657b2b380f6e83e43433af819e044aa4d7ec53a43fd0785`.
- Wired `CatalogLoader.loadBundledCatalog()` into runtime startup in [main.dart](flutter_app/lib/main.dart) and added `CatalogLoader.mergeTrains()` for `extra_trains`.

---

## 4. P11 Batch 3 — Binary-Evidenced Source Recovery

- **Extracted all 8 exact `R8853` `QB@dart:ui` ARGB Color floats** from `work/p2/dart/unboxed.tsv` and verified branch-by-branch in `R8853` disassembly ([p11_r8853_colors.json](evidence/p11_r8853_colors.json)):
  - `avl`: bg `0xFFE3F6EA` (`P11288`), fg `0xFF166534` (`P11301`)
  - `wl`: bg `0xFFFFF1E0` (`P11290`), fg `0xFF9A3412` (`P11302`)
  - `no`: bg `0xFFFDE8E8` (`P11291`), fg `0xFF991B1B` (`P11303`)
  - `other`: bg `0xFFF6F8FC` (`P6630`), fg `0xFF14213D` (`P6622`)
- **Extracted exact `R7061` dropdown option lists** ([p11_r7061_options.json](evidence/p11_r7061_options.json)):
  - Gender (`3`): `M`, `F`, `T`
  - Berth (`6`): `LB`, `MB`, `UB`, `SL`, `SU`, `NO`
  - Catering (`6`): `Veg`, `Non-Veg`, `Jain Meal`, `Veg (Diabetic)`, `Non Veg (Diabetic)`, `No meal`
- Upgraded `LiveSeatsSummarySheet`, `PassengerFormScreen`, `PassengersScreen` (delete + max 6), and `JourneyPlannerScreen` (journey date `dd`, active selection summary, `sd` offset).
- Added offline-safe screen representations in `flutter_app/lib/screens/`: `PnrLookupScreen` (`kIg`), `CancelPnrScreen` (`bUg`), `PaymentMethodScreen` (`hUg`), `LicenceInfoScreen` (`eUg`), `HelpGuideScreen` (`vTg`), and `UpdateInstallDialog` (`xUg`).

---

## 5. P11 Batch 4 — Native Method & Android Discovery

- Recorded exact native findings in [p11_native_methods.json](evidence/p11_native_methods.json):
  - **`i3` case `29`** (`PaymentKeepAlive.smali` `postDelayed` `720000L` ms / `0xafc80`): calls `((PaymentKeepAlive) this.i).stopSelf()`.
  - **`p11` Runnable dispatcher** (`case 0..5`): reconstructed as [source/android/defpackage/p11.java](source/android/defpackage/p11.java) (verified offline against minimal stubs; network implementation `q11` omitted).
  - **`nv0.l` (`tatkalpro/railhelper`)**: extracted all `13` exact MethodChannel methods (`status`, `openSettings`, `openAppInfo`, `open`, `start`, `stop`, `save`, `share`, `paytmInstalled`, `paytmStart`, `paytmState`, `paytmStop`, `paytmShare`).
