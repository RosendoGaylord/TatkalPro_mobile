# TatkalPro Mobile v1.0.25 recovery

**P8 Batch 5 · 27 December 2026 · Partial source recovery**

[P8 baseline](P8_BASELINE.md) · [P8 inventory](P8_INVENTORY.md) · [P8 testing](P8_TESTING.md) · [P7 baseline](P7_BASELINE.md) · [P6 baseline](P6_BASELINE.md) · [Android remaining](evidence/p6_android_remaining.tsv) · [Verification](RECOVERY_TESTING.md)

The recovery preserves all P0–P7 work (`74be599`, `8f85bf3`, `445fa81`, `e712086`, `a8717a7`), verifies private backup `backup/p7-batch5` (`4b58a32`), and adds **P8 Batches 1–5** (`dUg` Home/Journey Planner + `R8855` callees, `bHg` Passenger form/validation, `jIg` Train Search & Coach Codes, root shell/plugin/asset inventory, and expanded `26`-lib / `136`-class inventory). Original APKs, `main` branches, and releases remain unchanged.

## Recovery Summary by Phase (Deduplicated)

| Phase | Recovered Scope | Verified Evidence |
| :--- | :--- | :--- |
| **P0–P5** | APK & snapshot baseline; `90` Dart routines + `9` fragments; `MainActivity`, `PaymentKeepAlive`, `b60`, `RailText`, `ChannelHandlers` | `15,708` P5 checksums; `1,298` ARM64 comparisons; `142` Java traces; `334` bridge cases |
| **P6-B1/B2/B3** | GeckoView lifecycle (`13` DEX classes), `PromptDelegate` (`8` classes), `gecko_bridge.dart`, `gecko_controller.dart`, enums, async `R17470` | `322` + `99` diff JVM lines (`0` diff); `31` transport; `522` scenarios / `1,974` steps; `17` B3 checks |
| **P7-B1/B2/B3/B4/B5** | `seats_screen_state.dart`, `seats_widgets.dart`, `DeviceChannelHandlers.java` (`dm0.l` `h=1`), `backup/p6-batch3`, `backup/p7-batch2`, `backup/p7-batch5` | `11/11` SHA-256s; `13/13` Unicorn ARM64; `100` diff JVM lines (`0` diff); `22`+`40` Dart VM+exe |
| **P8-B1/B2/B3/B4/B5** | `journey_planner.dart` (`dUg`, `R8519`/`R8533`/`R8535`/`R8565`/`R8572`, `R8778`/`R8779`/`R8787`, plugin interfaces); `passenger_and_train_forms.dart` (`bHg`, `jIg`, `13` APK assets); expanded **`26` libs / `136` classes** (`11` core + `3` new candidates `eUg`/`mUg`/`vTg`; `459` refs → `407` distinct regions) | **`30/30` P8 SHA-256s** (`41` P7∪P8); **`37` Dart VM+exe checks** (`99` P7–P8 synthetic total); `0` executable Flutter widgets |

## Remaining Open Items

- Executable Flutter UI widget trees (`0` built in this Dart-only offline workspace).
- Remaining screen/candidate reconstructions (`eUg`, `mUg`, `vTg`, `hUg`, `bUg`, `ZGg`, `xUg`, `qUg`, `kIg`).
- Raw `QB@dart:ui` ARGB floats in `R8853`, `R11227` closure body, `R8848`/`R8849` (`Sya@qUg`).
- Secure storage / `shared_preferences` key callers beyond P3 `settings.dart`, `i3.smali` timeout switch (`0..29`), `p11` internals, `tatkalpro/railhelper` (`nv0.l`), `RailHelperService` accessibility walk.
- No claim of overall recovery percentage or complete device parity.
