# TatkalPro Mobile v1.0.25 recovery

**P10 Batch 6 · 27 December 2026 · Partial source recovery + verified debug APK scaffold**

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P10 baseline](P10_BASELINE.md) · [P10 inventory](P10_INVENTORY.md) · [P10 testing](P10_TESTING.md) · [Build status](BUILD_STATUS.md) · [Verification](RECOVERY_TESTING.md)

The recovery preserves all P0–P9 work (`74be599` through `b5f4e07`), verifies private backup `backup/p9-batch6` (`3108e4b`), and adds **P10 Batches 1–6**: resolved Gradle Maven Central `HTTP 429` via Google's official mirror (full TLS) to complete an isolated multi-ABI **`app-debug.apk` `BUILD SUCCESSFUL`**, traced the full `cfg_secure` storage caller chain, connected `AppStateController` + `ListenableBuilder` (fixing live `Navigator` route refresh!), added `CatalogLoader` + `PassengersScreen` (add/edit), expanded `flutter test` to **`11/11` PASS**, analyzed `27` string-bearing regions across `hUg`/`bUg`/`xUg`/`kIg`/`eUg`/`vTg`, and created [FEATURE_RECOVERY_MATRIX.md](FEATURE_RECOVERY_MATRIX.md).

## Summary by Phase (Deduplicated)

| Phase | Recovered Scope | Verified Evidence |
| :--- | :--- | :--- |
| **P0–P5** | APK & snapshot baseline; `90` Dart routines + `9` fragments; `MainActivity`, `PaymentKeepAlive`, `b60`, `RailText`, `ChannelHandlers` | `15,708` P5 checksums; `1,298` ARM64 comparisons; `142` Java traces; `334` bridge cases |
| **P6–P9** | GeckoView (`13` classes), `PromptDelegate` (`8`), `dm0.l` (`h=1`), `7` Dart modules (`source/lib/`), `6` initial Flutter widgets, split backups `p6-batch3`..`p8-batch5` | `13/13` Unicorn ARM64; `521` diff JVM lines (`0` diff); `55` SHA-256 regions; `122` P7–P9 Dart checks |
| **P10-B1..B6** | `backup/p9-batch6` (`3108e4b`); `AppStateController` (`cfg_secure`), `CatalogLoader` (`8,989`/`6,176` format), `PassengersScreen`, `ListenableBuilder` route refresh fix, `FEATURE_RECOVERY_MATRIX.md`, `27` screen regions (`hUg`/`bUg`/`xUg`/`kIg`/`eUg`/`vTg`), Maven mirror init script | **`11/11` `flutter test` PASS**; **full P1–P9 Dart suite PASS**; **isolated `assembleDebug` `BUILD SUCCESSFUL` (`148,451,245` B, local only)** |

## Honest Gaps & Next Steps

- See [FEATURE_RECOVERY_MATRIX.md](FEATURE_RECOVERY_MATRIX.md) for the full mock/placeholder/incomplete audit (`0` features counted as fully end-to-end recovered with real plugins + live backend).
- Next priorities: wire real `flutter_secure_storage` & `shared_preferences_android` plugins, install `platforms;android-37.0` if matching original `compileSdkVersion=37`, reconstruct `hUg`/`bUg`/`xUg`/`kIg`/`ZGg`/`qUg`, extract raw `R8853` ARGB floats, recover `i3.smali` timeout switch (`0..29`), `p11` internals, and `nv0.l`/`RailHelperService`.
