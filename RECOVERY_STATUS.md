# TatkalPro Mobile v1.0.25 recovery

**P9 Batch 6 · 27 December 2026 · Partial source recovery + executable UI representation**

[P9 baseline](P9_BASELINE.md) · [P9 inventory](P9_INVENTORY.md) · [P9 testing](P9_TESTING.md) · [Build status](BUILD_STATUS.md) · [P8 baseline](P8_BASELINE.md) · [Verification](RECOVERY_TESTING.md)

The recovery preserves all P0–P8 work (`74be599` through `70a7f86`), verifies private backup `backup/p8-batch5` (`fcf19d0`), and adds **P9 Batches 1–6**: verified `cfg_secure` persistence schema (`R7019`/`R7022`/`R7023`/`R7026`), resolved candidate libs (`mUg`, `eUg`, `vTg`), a separate **`flutter_app/`** recovery project with **6 executable reconstructed Flutter widgets (`7/7` `flutter test` PASS)**, and an isolated debug APK build check.

## Summary by Phase (Deduplicated)

| Phase | Recovered Scope | Verified Evidence |
| :--- | :--- | :--- |
| **P0–P5** | APK & snapshot baseline; `90` Dart routines + `9` fragments; `MainActivity`, `PaymentKeepAlive`, `b60`, `RailText`, `ChannelHandlers` | `15,708` P5 checksums; `1,298` ARM64 comparisons; `142` Java traces; `334` bridge cases |
| **P6-B1/B2/B3** | GeckoView lifecycle (`13` classes), `PromptDelegate` (`8` classes), `gecko_bridge.dart`, `gecko_controller.dart`, enums, async `R17470` | `322` + `99` diff JVM lines (`0` diff); `31` transport; `522` scenarios / `1,974` steps |
| **P7-B1..B5** | `seats_screen_state.dart`, `seats_widgets.dart`, `DeviceChannelHandlers.java` (`dm0.l` `h=1`), split backups `p6-batch3`, `p7-batch2`, `p7-batch5` | `11/11` SHA-256s; `13/13` Unicorn ARM64; `100` diff JVM lines (`0` diff); `22`+`40` Dart VM+exe |
| **P8-B1..B5** | `journey_planner.dart` (`dUg`, `R8855` callees), `passenger_and_train_forms.dart` (`bHg`, `jIg`, `13` assets), `26` libs / `136` classes | `30/30` SHA-256s; `37` Dart VM+exe checks |
| **P9-B1..B6** | `backup/p8-batch5` (`fcf19d0`); `persistence.dart` (`cfg_secure`, `mUg` `R6823`/`R6848`, `eUg`/`vTg` public URLs); separate `flutter_app/` (`6` executable widgets) | **`14/14` P9 SHA-256s** (`55` P7∪P8∪P9); **`23` P9 Dart VM+exe checks**; **`7/7` `flutter test` PASS**; see [BUILD_STATUS.md](BUILD_STATUS.md) |

## Remaining Open Items

- Reconstructed widgets are **executable representations**, not exact original source or pixel-for-pixel parity.
- Unrecovered screens: `hUg`, `bUg`, `ZGg`, `xUg`, `qUg`, `kIg`; raw `R8853` ARGB floats; `R11227` / `R8848`–`R8849`; full `tp_license_v1` verification (preserved untouched); `i3.smali` timeout switch; `p11` worker internals; `nv0.l` / `RailHelperService`.
