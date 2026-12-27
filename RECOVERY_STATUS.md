# TatkalPro Mobile v1.0.25 recovery

**P7 Batch 2 · 27 December 2026 · Partial source recovery**

[P7 baseline](P7_BASELINE.md) · [P7 inventory](P7_INVENTORY.md) · [P7 testing](P7_TESTING.md) · [P6 baseline](P6_BASELINE.md) · [P6 testing](P6_TESTING.md) · [Android remaining](evidence/p6_android_remaining.tsv) · [Verification](RECOVERY_TESTING.md)

The recovery preserves all P0–P5 work, P6 Batch 1 (`74be599`), P6 Batch 2 (`8f85bf3`), and P6 Batch 3 (`445fa81`), adds **P7 Batch 1 & Batch 2** (Live Seats screen controller `fUg`, `dm0.l` `DeviceChannelHandlers.java`, 9 confirmed app-owned short libraries / 161 indexed functions, and verified `backup/p6-batch3` split backup). The original APK, `main` branches, and existing releases remain unchanged. No original feature was removed, disabled, or replaced.

## Recovery Summary by Phase (Deduplicated)

| Phase | Recovered Scope | Verified Evidence |
| :--- | :--- | :--- |
| **P0–P5** | APK & snapshot baseline; `90` Dart routines + `9` fragments; `MainActivity`, `PaymentKeepAlive`, `b60`, `RailText`, `ChannelHandlers` | `15,708` P5 checksums; `8,538` pool values; `1,298` ARM64-derived comparisons; `142` Java traces; `334` bridge cases |
| **P6 Batch 1** | `GeckoViewFactory`, `GeckoPlatformView`, `GeckoSessionHolder`, `GeckoLifecycle` (`13` DEX classes); `gecko_bridge.dart` (`R16319`) | `322` diff JVM trace lines (`0` diff); `31` transport checks |
| **P6 Batch 2** | `gecko_controller.dart` (reconciled `R17532`, `R16793`, `R16595`, `R6259`, `R8840`, `R8841`, `R17470`, view callbacks); `GeckoPromptDelegate.java` | Supplement `verify.sh` reproduced (`522` scenarios / `1,974` steps, `206` JVM traces, `429` bridge rows); integrated `p6_batch2.dart` passed `0` diff |
| **P6 Batch 3** | Decoded `PP[11071]`/`PP[11072]` (`navigate`/`prevent`), `PP[13322]`/`PP[20915]` (`opaque`/`transparent`), `R17470` async `_await`, `R11227` closure; `GeckoPromptDelegate` verification | `99` identical PromptDelegate JVM trace lines (`0` diff); `17` Dart VM & exe checks (`p6_batch3.dart`) |
| **P7 Batch 1** | `seats_screen_state.dart` (`fUg`: `R8789`, `R8851`, `R8850`, `R14712`, `R1247`); `DeviceChannelHandlers.java` (`dm0.l`: `launchIntent`, `tap`, `paymentDone`) | `22` Dart VM & exe checks (`p7_batch1.dart`); APK-projection compile + `100` synthetic trace lines (differential `dm0.class` trace pending) |
| **P7 Batch 2** | Verified `libapp.so` SHA-256 on 7 P7 regions + Unicorn `R14712`; decoded pool literals; classified **9 app-owned short libs** (`41` classes) & **`161` `pool_functions` entries**; `backup/p6-batch3` verified | [p7_regions.tsv](evidence/p7_regions.tsv), [p7_app_libs.tsv](evidence/p7_app_libs.tsv), [p7_screen_functions.tsv](evidence/p7_screen_functions.tsv), [p7_verify.log](evidence/p7_verify.log) |

## Blockers & Open Items

- **Release asset upload endpoint**: `uploads.github.com` returned `HTTP 401: Bad credentials` during `gh release create p6-batch2-recovery`. Worked around via authenticated git push of 40 MiB split parts to private `RosendoGaylord/TatkalPro-Recovery-Backup` branch **`backup/p6-batch3`** (`4ad5abf`), independently cloned, reassembled, and SHA-256 verified (`p5-recovery` release remains intact).
- **Remaining unrecovered / pending**: Differential JVM trace for `dm0.class`; `R8852` widget tree & `R8848`/`R8849` (`Sya@qUg`); screens `_hya@dUg`, `_yya@hUg`, `_aya@bUg`, `ZGg`, `xUg`, `kIg`; state management/navigation; local secure storage backend; `i3.smali` timeout switch (`0..29`); `p11` worker internals; `nv0.l` / `RailHelperService`. No claim of overall recovery percentage or complete device parity.
