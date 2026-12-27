# TatkalPro Mobile v1.0.25 — P11 Inventory Summary

**27 December 2026 · See [FEATURE_RECOVERY_MATRIX.md](FEATURE_RECOVERY_MATRIX.md) for per-feature breakdown**

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P11 baseline](P11_BASELINE.md) · [P11 testing](P11_TESTING.md) · [R8853 colors](evidence/p11_r8853_colors.json) · [R7061 options](evidence/p11_r7061_options.json) · [Native methods](evidence/p11_native_methods.json)

| Category | Count | Notes |
| :--- | ---: | :--- |
| Indexed ARM64 regions (original P1 baseline) | `18,767` | Unchanged |
| Identified app `pool_functions` refs → distinct regions | `459` → `407` | Unchanged |
| Binary-decoded `R8853` ARGB colors (new P11) | **`8`** | `avl`/`wl`/`no`/`other` fg + bg from `unboxed.tsv` |
| Binary-decoded `R7061` dropdown items (new P11) | **`15`** | `3` gender + `6` berth + `6` catering |
| Decoded `nv0.l` (`tatkalpro/railhelper`) methods (new P11) | **`13`** | Full method list from `nv0.smali` |
| Reconstructed offline Dart modules (`source/lib/`) | `7` (P6–P9) | Unchanged (`gecko_bridge.dart` byte-identical to `74be599`) |
| Reconstructed Android Java files (`source/android/`) | **`11`** | Added `defpackage/p11.java` alongside 10 P4–P7 files |
| Flutter domain/platform/data/state modules (`flutter_app/lib/`) | **`4`** | `catalog_loader.dart`, `recovered_models.dart`, `native_adapters.dart`, `app_state.dart` |
| Executable Flutter screens/dialogs (`flutter_app/lib/screens/`) | **`13`** | 7 P9–P10 + 6 P11 (`PnrLookup`, `CancelPnr`, `PaymentMethod`, `LicenceInfo`, `HelpGuide`, `UpdateInstallDialog`) |
| Real Android plugins wired in `flutter_app/` | **`4`** (+`jni`/`jni_flutter` transitive) | `flutter_secure_storage`, `shared_preferences_android`, `url_launcher_android`, `package_info_plus` |
| Automated Flutter tests passing | **`21/21`** | 11 P10 baseline (subtitle updated for catering) + 10 P11 tests |
| Unresolved / pending major subsystems | **`4+`** | Live GeckoView platform view, `ZGg` Agent Runner (`111` regions), `qUg` scraper (`16` regions), full `RailHelperService` accessibility walk & live `q11` backend |
| Fully end-to-end recovered features (incl. on-device runtime + live backend) | **`0`** | No authorized Android device/emulator attached; no live railway/payment calls |
