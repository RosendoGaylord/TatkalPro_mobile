# TatkalPro Mobile v1.0.25 — Account Migration Handover (P0–P10 Complete)

**Generated:** 27 December 2026 (`UTC`) · **Status:** P10 Complete — Ready for clean-account P11 handover  
**Policy:** *Recovery First, Modification Later.*

---

## 1. Repositories, Branches & Verified Commit Hashes

| Repository | Visibility | Branch / Tag | Commit Hash | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| `RosendoGaylord/TatkalPro_mobile` | Public | `main` | `7bddb6601dcfece6f230243e0a4836b46b1a317f` | **UNTOUCHED** original repo |
| `RosendoGaylord/TatkalPro_mobile` | Public | `recovery/source-reconstruction` | `9e51d3a19f82466f007cde4a14e2a08a0fd08c3f` *(+ handover docs commit)* | All reviewed non-sensitive source, docs, evidence, `flutter_app/` |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `main` / tag `p5-recovery` | `6468e9296c704de7dbc5d5bd9e141ec0d459d268` | **UNTOUCHED** P5 release backup (`151,487,722` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p6-batch3` | `4ad5abf080f451ad31dccdc63374e28b12b1ef90` | P6 Batch 3 split backup (`153,376,834` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p7-batch2` | `d8dbec99bb0234fc21b3448947f5cc0eae526a67` | P7 Batch 2 split backup (`154,130,234` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p7-batch5` | `4b58a322f1c99942b06e00705eeb7c88881348a4` | P7 Batch 5 split backup (`154,912,390` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p8-batch5` | `fcf19d085d21af6ba733631c16716632ecac9809` | P8 Batch 5 split backup (`155,653,644` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p9-batch6` | `3108e4bec4a24d7522bf58e1ea21e6f370e29313` | P9 Batch 6 split backup (`156,485,677` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p10-batch6` | `53c50e67682e9e74b3da581fd6129a63560243ee` | **LATEST** cumulative P10 Batch 6 archive (`157,327,663` B, SHA-256 `c060bdaa9dcfabe856cf824aee8919aeb5233014bec81a90d932b0edaee7c325`) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p10-debug-apk` | `b4befd0a7c021840206c29ab71d93feaec8ebe07` | Private multi-ABI debug APK (`148,451,245` B, SHA-256 `93eb3c539b2093824092ac6c0b1298c75a26931c1c978a90d4a08ff1afb2d2af`) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/environment-p10` | `0b2a4cbe460a8407831c97bbf1468cdbae16c7a6` | `setup_recovery_env.sh`, `env.sh`, `ENVIRONMENT_REPORT.md`, `maven-mirror.init.gradle.kts`, `VERSIONS.txt`, `requirements-venv.txt`, `JVM_DEPS_AND_BUILD.md`, key scripts, handover docs |

> **Why split-file Git backups?** `uploads.github.com` returned `HTTP 401: Bad credentials` for Release asset uploads in this remote environment; ordinary authenticated `git push` of 40 MiB split parts to `backup/*` branches on the private backup repository works reliably and is independently verified via clone + reassembly + SHA-256.

---

## 2. Complete P0–P10 History

- **P0–P1**: Original `TatkalPro_1.0.25.apk` (`103,904,589` B, SHA-256 `4c8de2552fdf72df25c4495ac298bd762e987af3bb4a2fca446a3db600fb34de`) preserved; `18,767` ARM64 regions, `4,249` Dart classes, `4,381` Smali files indexed; `recovered.dart` catalog parsers (`8,989` stations / `6,176` trains).
- **P2–P3 (`cafeb17`)**: `61,477` Dart object IDs; `local_models.dart`, `settings.dart` (23-key schema), `rail_data.dart`.
- **P4 (`af5d536`)**: `MainActivity.java`, `PaymentKeepAlive.java`, `b60.java`, `RailText.java` (`142` Java traces).
- **P5 (`e8a215d`)**: `ChannelHandlers.java` (`rail`, `screen`, `image`), `platform_replay.dart` (`378` Dart pairs, `334` bridge cases, `15,708` checksums).
- **P6 Batch 1 (`74be599`)**: `GeckoViewFactory`, `GeckoPlatformView`, `GeckoSessionHolder`, `GeckoLifecycle` (`322` diff JVM lines, `0` diff) + `gecko_bridge.dart` (`R16319`, `31` checks — **kept byte-identical**).
- **P6 Batch 2 (`8f85bf3`)**: Supplement reconciled; `gecko_controller.dart` (`522` scenarios / `1,974` steps), `GeckoPromptDelegate.java`.
- **P6 Batch 3 (`445fa81`)**: Decoded `NavigationDecision` & `ViewHitTestBehavior` enums (`UTF-16-BE`), `R17470` async, `R11227` closure notes, `GeckoPromptDelegate` **`99` diff JVM lines (`0` diff)**.
- **P7 Batches 1–5 (`e712086`, `a8717a7`)**: `seats_screen_state.dart` (`fUg`: `R8789`/`R8850`/`R8851`/`R14712`/`R1247`), `seats_widgets.dart` (`R8852`/`R8853`/`R8854`/`R8855`/`R8745`), **`13/13` bounded Unicorn ARM64 cases**, `DeviceChannelHandlers.java` (`dm0.l` selector `h=1`, **`100` diff JVM lines vs real `dm0.class`, `0` diff**), fixed `launch_null` stub, 9 core app libs semantically mapped (`26` libs / `136` classes).
- **P8 Batches 1–5 (`70a7f86`)**: `journey_planner.dart` (`dUg`: `R8519`/`R8533`/`R8535`/`R8565`/`R8572`, `R8855` callees `R6774`/`R8883`/`R8778`/`R8779`/`R16883`/`R14830`/`R87`/`R8787`), `passenger_and_train_forms.dart` (`bHg` + `jIg` + 13 APK assets), promoted `bHg`/`jIg`, discovered `eUg`/`mUg`/`vTg`.
- **P9 Batches 1–6 (`b5f4e07`)**: `persistence.dart` (`cfg_secure`, `R7019`/`R7022`/`R7023`/`R7026`, `mUg` `R6823`/`R6848`, `eUg`/`vTg` public URLs), separate `flutter_app/` (`Flutter 3.50.0`) with 6 executable widgets (`7/7` `flutter test` PASS).
- **P10 Batches 1–6 (`9e51d3a`)**: Resolved Maven Central `HTTP 429` via Google mirror init script (full TLS) → **isolated multi-ABI `app-debug.apk` `BUILD SUCCESSFUL`**, traced `cfg_secure` caller chain, wired `AppStateController` + `ListenableBuilder` (fixing pushed-route refresh defect!), added `CatalogLoader` + `PassengersScreen` (add/edit), **`11/11` `flutter test` PASS**, `27` screen regions (`hUg`/`bUg`/`xUg`/`kIg`/`eUg`/`vTg`), created `FEATURE_RECOVERY_MATRIX.md`.

---

## 3. Clean-Environment Restoration (GitHub Alone)

Attach **both** repositories to your new Antigravity Project (`RosendoGaylord/TatkalPro_mobile` and `RosendoGaylord/TatkalPro-Recovery-Backup`), then run:

```bash
mkdir -p ~/tatkalpro-recovery && cd ~/tatkalpro-recovery

# 1. Clone public recovery branch
git clone --branch recovery/source-reconstruction https://github.com/RosendoGaylord/TatkalPro_mobile.git repo

# 2. Clone private environment backup & recreate toolchain
git clone --branch backup/environment-p10 --single-branch https://github.com/RosendoGaylord/TatkalPro-Recovery-Backup.git env_backup
bash env_backup/setup_recovery_env.sh
source /opt/recovery-tools/env.sh

# 3. Clone, reassemble, and verify latest cumulative P10 Batch 6 archive
git clone --branch backup/p10-batch6 --single-branch https://github.com/RosendoGaylord/TatkalPro-Recovery-Backup.git p10_parts
(cd p10_parts && sha256sum -c SHA256SUMS.parts && cat TatkalPro_Mobile_v1.0.25_P10_Batch6_Recovery.zip.part* > ../TatkalPro_Mobile_v1.0.25_P10_Batch6_Recovery.zip && sha256sum -c SHA256SUMS.original)
mkdir -p work && unzip -q TatkalPro_Mobile_v1.0.25_P10_Batch6_Recovery.zip -d work
(cd work && sha256sum -c --quiet P10_BATCH6_SHA256SUMS)

# 4. Populate JVM verification jars (see env_backup/JVM_DEPS_AND_BUILD.md) and download original v1.0.25 APK from release v1.0.25 if needed
mkdir -p apk && gh release download v1.0.25 --repo RosendoGaylord/TatkalPro_mobile --pattern "*.apk" -D apk
```

### Exact Successful Verification & Build Commands

```bash
# Offline Dart P1-P9 suite (standalone Dart 3.14.3)
cd ~/tatkalpro-recovery/repo/source
dart-3.14.3 analyze lib test
for t in verify models p3 p5 p6 p6_batch2 p6_batch3 p7_batch1 p7_batch3 p8 p9; do
  dart-3.14.3 run "test/${t}.dart"
done

# Executable Flutter app tests (Flutter 3.50.0)
cd ~/tatkalpro-recovery/repo/flutter_app
flutter pub get
flutter analyze --no-fatal-infos
flutter test -r expanded

# Isolated multi-ABI debug APK build (full TLS, Google Maven Central mirror)
flutter build apk --debug --config-only
cd android
./gradlew --init-script ~/tatkalpro-recovery/env_backup/maven-mirror.init.gradle.kts --no-daemon assembleDebug
```

---

## 4. Explicit Known Mocks, Incomplete Integrations & Gaps

> [!IMPORTANT]
> **`flutter_app/lib/main.dart` currently instantiates `AppStateController(store: InMemorySecureStore())` at runtime.** Data is **NOT** persisted across real OS process restarts on a device until a real `flutter_secure_storage` adapter implements `SecureKeyValueStore`.

- **Missing original asset staging**: `assets/stations.txt` (`8,989` entries) and `assets/trains.txt` (`6,176` entries) are NOT committed to the public repo; `CatalogLoader` returns an empty list if unstaged (tests use `test/fixtures/synthetic_catalog.dart`).
- **Missing real Android plugin integrations**: `flutter_secure_storage`, `shared_preferences_android`, `path_provider_android`, `url_launcher_android`, `webview_flutter_android`, native GeckoView platform view, and `RailHelperService` are not yet wired into `flutter_app/`.
- **Hardcoded/placeholder UI items**:
  - `My bookings`, `Licence`, `User guide`, and `Help` menu items show `'<dest> (unrecovered screen)'` snackbars.
  - `IRCTC account` and `Payment` menu tiles toggle local readiness booleans for UI state testing (no real credentials).
  - `LiveSeatsSummarySheet` receives `rawAvailability: ''` at runtime (displays `'—'`).
- **Compile SDK gap**: Original APK targets `compileSdkVersion=37`; `/opt/android-sdk/platforms` has `android-34`, `android-35`, `android-36` (`platforms;android-37.0` is installable via `sdkmanager`).
- **Feature matrix**: See [FEATURE_RECOVERY_MATRIX.md](FEATURE_RECOVERY_MATRIX.md) (`0` features claimed as fully end-to-end recovered with real plugins + live backend).

---

## 5. Remaining Unresolved Components & Recommended P11 Priorities

1. **Wire real persistence & plugins into `flutter_app/`**: Replace runtime `InMemorySecureStore` with a `flutter_secure_storage` adapter using `RecoveredStorageSchema.androidOptions()`, plus `shared_preferences_android` & `url_launcher_android` (preserving `tp_license_v1` untouched!).
2. **Stage local asset loader**: Wire `CatalogLoader.loadBundledStations()` / `loadBundledTrains()` via local build-time asset staging from the original APK (keep raw blobs out of public Git).
3. **Reconstruct remaining high-value app screens**: `kIg` (PNR Lookup), `bUg` (Cancel PNR), `xUg` (Install Unknown Apps / Update dialog), `hUg` (Payment/QR & iPay — offline synthetic only), `eUg` / `vTg` full views, `qUg` (`R8848`/`R8849`), and `ZGg` (Agent Runner).
4. **Recover remaining binary/Android details**: Raw `QB@dart:ui` ARGB floats in `R8853`, `R11227` closure body (`uJ@xLg` / `R3714`), `i3.smali` timeout switch (`0..29`), `p11` worker internals, and `tatkalpro/railhelper` (`nv0.l`, `5,501` Smali lines) / `RailHelperService`.
5. **Maintain strict policy**: Recovery First, Modification Later. Never touch `main` or existing releases. No licensing/auth bypass, no live bookings/payments, no public APK releases.
