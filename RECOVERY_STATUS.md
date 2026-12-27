# TatkalPro Mobile v1.0.25 recovery

**P6 Batch 2 · 27 December 2026 · Partial source recovery**

[P6 baseline](P6_BASELINE.md) · [P6 testing](P6_TESTING.md) · [Batch 2 reconciliation](evidence/p6_batch2_reconciliation.tsv) · [GeckoView controller (Dart)](source/lib/gecko_controller.dart) · [GeckoView transport (Dart)](source/lib/gecko_bridge.dart) · [GeckoView lifecycle (Java)](source/android/com/jpttechnologies/tatkalpro/GeckoLifecycle.java) · [PromptDelegate (Java)](source/android/com/jpttechnologies/tatkalpro/GeckoPromptDelegate.java) · [Verification](RECOVERY_TESTING.md)

The recovery preserves all P0–P5 work and P6 Batch 1 (`74be599`), integrates the verified P6 supplement (`20` ARM64 ranges, `1,436` distinct PCs), and adds `GeckoPromptDelegate.java` (`t60` + `m60`–`s60`). The original APK, `main` branch, and releases remain unchanged. No original feature was removed, disabled, or replaced.

## Recovery Summary by Phase (Deduplicated)

| Phase | Recovered Scope | Verified Evidence |
| :--- | :--- | :--- |
| **P0** | Original APK (`103,904,589` B, SHA-256 `4c8de255...34de`), manifest, resources, DEX (`d12716ad...b035`), `libapp.so`, `libflutter.so`, assets | Re-verified APK & `classes.dex` digests; Dart `3.14.3` snapshot hash `6b959e9909a17b8e29b0663a6d99e646` matched |
| **P1–P3** | `81` Dart routines + `8` fragments (catalog, models, settings, rail data) | `8,538` pool values, `115` P1, `434+83` P2, `486+50` P3 (reproduced) |
| **P4** | `MainActivity`, `PaymentKeepAlive`, `b60`, `RailText` | `750+80+5` text checks, `119` traces, `12` session traces (reproduced) |
| **P5** | `90` Dart routines + `9` fragments; `ChannelHandlers`; `5` channels + `1` view | `378` Dart replay pairs, `142` JVM traces, `334` Dart→Java bridge cases, `15,708` archive checksums (reproduced) |
| **P6 Batch 1** | `GeckoViewFactory` (`e60`), `GeckoPlatformView` (`l60`), `GeckoSessionHolder` (`u60`), `GeckoLifecycle` (`v60`, `c60`–`k60`, `nq`); `gecko_bridge.dart` (`R16319`) | `4` Java files compiled vs APK projection; `13` ref SHA-256 digests; `322` identical JVM trace lines (`0` diff); `31` Dart transport checks (preserved unchanged) |
| **P6 Batch 2** | `gecko_controller.dart` (`R8840`, `R8841`, `R17470`, `R17532`, `R16318`, `R16579`, `R16595`, `R6259`, `R16793`, `R16794`, `R16801`, `R16803`, `R11217`, `R11221–23`, `R11225–26`, `R5759`); `GeckoPromptDelegate.java` (`t60` + `m60`–`s60`) | Supplement `verify.sh` reproduced (`522` scenarios / `1,974` steps, `206` JVM traces, `429` bridge rows); integrated `p6_batch2.dart` passed `0` diff (VM + exe); `GeckoPromptDelegate.java` compiled vs APK projection (UI runtime untested) |

## Remaining Work & Honest Boundaries

- Original Dart identifiers, comments, eliminated code, server-side source, and signing keys cannot be recovered from the release APK.
- Overlapping test counts across Batch 1 and the supplement are tracked separately in [evidence/p6_batch2_reconciliation.tsv](evidence/p6_batch2_reconciliation.tsv).
- Next work: `GeckoPromptDelegate` dialog behavioral traces, remaining Android handlers (`tatkalpro/device`, `tatkalpro/native_tap`, `tatkalpro/railhelper`, `i3.smali`), Flutter widget trees and state transitions, `R11227` closure body, and full Flutter/Gradle build configuration.
- No live booking, payment, authentication, or licensing services were contacted. No APK or release was published.
