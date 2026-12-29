# TatkalPro Mobile v1.0.25 — Recovery Handover (P0–P11 Complete)

> **P12 B20** · [Runner handoff](P12_BATCH20_AUDIT.md). Offline only. Restore the B20 overlay after B19. Device scheduling and GeckoView rendering remain open.

> **P12 B16–18** · [Runner entry, timers and completion](P12_BATCH16_18_AUDIT.md). The isolated B17 GeckoView lab passed CI. B18 adds standalone start and timing models. 25 Dart suites passed. Android runtime and full booking parity remain unverified. Private overlays continue through `backup/p12-batch18`.

> **P12 Batch 15** · [Runner results and history](P12_BATCH15_AUDIT.md) · 22 standalone Dart suites passed. The VM and native replay matched 4,736 bounded cases. Synthetic storage only. Flutter and APKs unchanged. Private checkpoint branch `backup/p12-batch15` inherits B14 and adds the B15 overlay.

> **P12 Batch 14 · 28 December 2026**  [Runner and browser audit](P12_BATCH14_AUDIT.md) · [Isolated native lab](labs/runner14/README.md)  
> 21 standalone Dart suites passed. The 464 ARM64 comparisons cover bounded projections. [CI run 52269124338](https://github.com/RosendoGaylord/TatkalPro_mobile/actions/runs/52269124338) passed 68/68 baseline Flutter tests and built the isolated ARM64 lab. Device rendering is pending. Main app unchanged. Private backup/p12-batch14 keeps the B13 archive in place and adds a B14 overlay with its own checksums. See B14/RESTORE.md there.


**Updated:** 27 December 2026 (`UTC`) · **Status:** P11 Complete (Batches 1–6) — Ready for P12  
**Policy:** *Recovery First, Modification Later.*

---

## 1. Repositories, Branches & Verified Commit Hashes

| Repository | Visibility | Branch / Tag | Commit Hash | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| `RosendoGaylord/TatkalPro_mobile` | Public | `main` | `7bddb6601dcfece6f230243e0a4836b46b1a317f` | **UNTOUCHED** original repo |
| `RosendoGaylord/TatkalPro_mobile` | Public | `recovery/source-reconstruction` | `P11 handover commit` (base `27cdff2bc4f240b88639e4f5a54ac56f93ead1ef`) | All reviewed non-sensitive source, docs, evidence, `flutter_app/` |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `main` / tag `p5-recovery` | `6468e9296c704de7dbc5d5bd9e141ec0d459d268` | **UNTOUCHED** P5 release backup |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p6-batch3` | `4ad5abf080f451ad31dccdc63374e28b12b1ef90` | Preserved P6 Batch 3 split backup |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p7-batch2` | `d8dbec99bb0234fc21b3448947f5cc0eae526a67` | Preserved P7 Batch 2 split backup |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p7-batch5` | `4b58a322f1c99942b06e00705eeb7c88881348a4` | Preserved P7 Batch 5 split backup |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p8-batch5` | `fcf19d085d21af6ba733631c16716632ecac9809` | Preserved P8 Batch 5 split backup |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p9-batch6` | `3108e4bec4a24d7522bf58e1ea21e6f370e29313` | Preserved P9 Batch 6 split backup |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p10-batch6` | `53c50e67682e9e74b3da581fd6129a63560243ee` | Preserved P10 Batch 6 archive (`157,327,663` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p10-debug-apk` | `b4befd0a7c021840206c29ab71d93feaec8ebe07` | Preserved private P10 debug APK |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/environment-p10` | `0b2a4cbe460a8407831c97bbf1468cdbae16c7a6` | Reproducible environment setup scripts & Maven mirror init script |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p11-batch6` | `f115e2530d9a1c5199f7f2eba7bd37cc8f0fa95b` | Preserved cumulative P11 Batch 6 archive (`157,997,978` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p11-1` | `6aac4f8d697b4b6c164e0223eabccb49c54abc04` | Preserved cumulative P11.1 persistence audit archive (`159,652,569` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p12-batch1` | `8fa7fad1061d555c8706fd70c75a139f7f366936` | Preserved cumulative P12 Batch 1 archive (`161,409,306` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p12-batch2` | `1091b45d723bd44644348db0f41ec1ef5c5118ff` | Preserved cumulative P12 Batch 2 archive (`163,266,178` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p12-batch3` | `4a10ab9bc368e8c3bfcd2e8655a96ff07e17f1f9` | Preserved cumulative P12 Batch 3 archive (`166,144,132` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p12-batch4` | `8026bcc441da96d3827e40b4f2c9442d11492e2c` | Preserved cumulative P12 Batch 4 archive (`168,205,588` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p12-batch5` | `76fa85a615d11f27066a8452a5077c551ad05bf6` | Preserved cumulative P12 Batch 5 archive (`170,382,889` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p12-batch6` | `27c7234860db5cd3445e8b13c977b16012760da0` | Preserved cumulative P12 Batch 6 archive (`172,570,452` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p12-batch7` | `2f21dc1e6fd9c8f418a9c39fa05203acef12f187` | Preserved cumulative P12 Batch 7 archive (`173,347,419` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p12-batch8` | `b3d343cce17a2f4fbdbe54e4ac0a941f19757d0a` | Preserved cumulative P12 Batch 8 archive (`174,117,064` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p12-batch9` | `6975f3185efd297bd6c2a66c19cf8f1aac2040e9` | Preserved cumulative P12 Batch 9 archive (`173,936,360` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p12-batch10` | `288f4ec1adf2acdec831c5164e73b11f0ddcd5b0` | Preserved cumulative P12 Batch 10 archive (`174,731,150` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p12-batch11` | `6b56f28b2255ceb6c0aec10f6c8556022c5569f6` | Preserved cumulative P12 Batch 11 archive (`175,506,282` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | `backup/p12-batch12` | `ac099acff21bd281946d016f37f26a37ab909670` | Preserved cumulative P12 Batch 12 archive (`176,283,361` B) |
| `RosendoGaylord/TatkalPro-Recovery-Backup` | **Private** | **`backup/p12-batch13`** | **`fe5c6511ac73abcbd7963ecd4642d785e95f9294`** | **LATEST** cumulative P12 Batch 13 archive (`177,059,760` B, SHA-256 `cb5303015e5cacb3b5e695aad54ad38d6023d176969c71b83f36b81df25bef9b`, `17,003` manifest entries, independently cloned, reassembled & internal manifest verified) |

---

## 2. P11 Summary (Completed on Migrated Environment)

- **Environment & P10 Reproduction**: Restored `backup/p10-batch6` (`16,092` entries verified), ran `env_backup/setup_recovery_env.sh`, restored `work/tools/jvm4/` via Google Maven Central mirror (full TLS), and independently reproduced the full P1–P9 Dart suite, `gecko_bridge.dart` byte-identity, `dm0.class` `100`-line `0`-diff JVM trace, `13/13` Unicorn ARM64 cases, P10 `11/11` Flutter tests, and P10 debug APK build (`51dc70c0...`).
- **P11 Batch 1 (Persistence)**: Wired real `flutter_secure_storage: ^11.2.0` + `shared_preferences: ^2.5.6` behind testable interfaces in [native_adapters.dart](flutter_app/lib/platform/native_adapters.dart). Added full 23-key `cfg_secure` codec, legacy `cfg` migration (`R14918`), `extra_trains` (dedup + `200` cap), max `6` passengers + delete, `sd` clamp (`-60..59`), `R06822` aliases, `R08771` provider normalization; `tp_license_v1` preserved untouched.
- **P11 Batch 2 (Original Assets)**: Added [tool/stage_assets.py](flutter_app/tool/stage_assets.py) (gitignored raw blobs), staged & verified `stations.txt` (`8,989` records, SHA-256 `3b1607009cf41c3c3fddb38467a048a049b454a98f516caa16e852cbf3d25e19`) and `trains.txt` (`6,176` records, SHA-256 `214873414bf180452657b2b380f6e83e43433af819e044aa4d7ec53a43fd0785`), and wired `CatalogLoader.loadBundledCatalog()` + `mergeTrains()` into `main()`.
- **P11 Batch 3 (Source Recovery)**: Decoded all **8 exact `R8853` ARGB colors** (`avl` `0xFFE3F6EA`/`0xFF166534`, `wl` `0xFFFFF1E0`/`0xFF9A3412`, `no` `0xFFFDE8E8`/`0xFF991B1B`, `other` `0xFFF6F8FC`/`0xFF14213D`) and **15 exact `R7061` dropdown options** (`3` gender, `6` berth, `6` catering). Added offline screen representations for `PnrLookupScreen` (`kIg`), `CancelPnrScreen` (`bUg`), `PaymentMethodScreen` (`hUg`), `LicenceInfoScreen` (`eUg`), `HelpGuideScreen` (`vTg`), and `UpdateInstallDialog` (`xUg`).
- **P11 Batch 4 (Native)**: Wired `url_launcher: ^6.3.3` and `package_info_plus: ^10.2.2`, reconstructed [source/android/defpackage/p11.java](source/android/defpackage/p11.java) (stub-verified), decoded `i3` case `29` (`PaymentKeepAlive.stopSelf()` after `720000L` ms), and extracted all `13` `nv0.l` (`tatkalpro/railhelper`) MethodChannel methods.
- **P11 Batch 5 (Build & Test)**: `flutter analyze --no-fatal-infos`: `0` errors / `0` warnings (`17` `deprecated_member_use` `info` notices). `flutter test -r expanded`: **`21/21` PASS**. P11 multi-ABI debug APK (`arm64-v8a`, `armeabi-v7a`, `x86_64`): **`BUILD SUCCESSFUL` in `2m 22s`** (`187,389,777` B, SHA-256 `e3ecce803c2d4c66d68085b7321061fc01b5e1e9db2440319f51e350abcf5514`, local/private only). Both staged catalogs verified inside the built APK.

---

## 3. Known Limitations & Recommended P12 Priorities

1. **On-device runtime test pending**: No Android device or emulator was attached (`adb devices` empty). Test `FlutterSecureStorageAdapter` + `SharedPreferencesAdapter` across real OS process kill on an authorized device/emulator.
2. **Cipher upgrade note**: `flutter_secure_storage` `11.2.0` defaults to `RSA_ECB_OAEPwithSHA_256andMGF1Padding` / `AES_GCM_NoPadding` (original APK `R7023` referenced older v9/v10 defaults).
3. **Remaining major subsystems**:
   - `ZGg` Automated Agent Runner (`111` regions)
   - `qUg` Seat Availability Scraper (`16` regions, `R8848`/`R8849`)
   - Native GeckoView platform view embedding inside `flutter_app/`
   - `RailHelperService` accessibility tree walk & `nv0.l` Android implementation
   - `R7044`/`R7028` card check rules and full `dUg` `R8533` visual theme extraction
4. **Strict policy preserved**: Zero licensing/auth bypass, zero live railway/payment/auth calls, zero raw APK assets/APKs/secrets in public Git, `main` and earlier backup branches untouched.
