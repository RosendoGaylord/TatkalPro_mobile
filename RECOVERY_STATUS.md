# TatkalPro Mobile v1.0.25 recovery

**P6 Batch 3 · P7 Ready · 27 December 2026 · Partial source recovery**

[P6 baseline](P6_BASELINE.md) · [P6 testing](P6_TESTING.md) · [P7 inventory](P7_INVENTORY.md) · [Android remaining](evidence/p6_android_remaining.tsv) · [Verification](RECOVERY_TESTING.md)

The recovery preserves all P0–P5 work, P6 Batch 1 (`74be599`), and P6 Batch 2 (`8f85bf3`), completes P6 Batch 3 (`NavigationDecision` / `ViewHitTestBehavior` decoding, `R17470` async/await semantics, `R11227` closure structure, and `GeckoPromptDelegate` differential JVM verification), and establishes the P7 application source inventory. The original APK, `main` branch, and releases remain unchanged. No original feature was removed, disabled, or replaced.

## Recovery Summary by Phase (Deduplicated)

| Phase | Recovered Scope | Verified Evidence |
| :--- | :--- | :--- |
| **P0–P5** | APK & snapshot baseline; `90` Dart routines + `9` fragments; `MainActivity`, `PaymentKeepAlive`, `b60`, `RailText`, `ChannelHandlers` | `15,708` P5 checksums; `8,538` pool values; `1,298` ARM64-derived comparisons; `142` Java traces; `334` bridge cases |
| **P6 Batch 1** | `GeckoViewFactory`, `GeckoPlatformView`, `GeckoSessionHolder`, `GeckoLifecycle` (`13` DEX classes); `gecko_bridge.dart` (`R16319`) | `322` diff JVM trace lines (`0` diff); `31` transport checks |
| **P6 Batch 2** | `gecko_controller.dart` (reconciled `R17532`, `R16793`, `R16595`, `R6259`, `R8840`, `R8841`, `R17470`, view callbacks); `GeckoPromptDelegate.java` | Supplement `verify.sh` reproduced (`522` scenarios / `1,974` steps, `206` JVM traces, `429` bridge rows); integrated `p6_batch2.dart` passed `0` diff |
| **P6 Batch 3** | Decoded `PP[11071]`/`PP[11072]` (`navigate`/`prevent`), `PP[13322]`/`PP[20915]` (`opaque`/`transparent`), `R17470` async `_await`, `R11227` closure; `GeckoPromptDelegate` offline verification | **`99` identical PromptDelegate JVM trace lines (`0` diff)**; `17` Dart VM & exe checks (`p6_batch3.dart`) |
| **P7 Prep** | Machine-classified `4,249` Dart classes (`dart_sdk`, `flutter_framework_named`, `third_party_named`, `vm_internal`, `obfuscated_short_lib`) + remaining Android branch inventory | [P7_INVENTORY.md](P7_INVENTORY.md), [p7_app_inventory.tsv](evidence/p7_app_inventory.tsv), [p6_android_remaining.tsv](evidence/p6_android_remaining.tsv) |

## Blockers & Open Items

- **Private backup upload**: Uploading `TatkalPro_Mobile_v1.0.25_P6_Batch2_Recovery.zip` to `RosendoGaylord/TatkalPro-Recovery-Backup` release `p6-batch2-recovery` returned `HTTP 401: Bad credentials` on `uploads.github.com` (`api.github.com` succeeded and rolled back the failed release; `p5-recovery` remains intact). Local P5, P6 Batch 1, P6 Batch 2, and P6 Batch 3 ZIPs are all preserved under `/home/antigravity/tatkalpro-recovery/`.
- **Next (P7)**: `TTg`/seats browser widget tree, state management/navigation, local storage backend, `dm0.l` (`launchIntent`/`tap`), `i3.smali` timeout switch, and `nv0.l` / `RailHelperService`. No claim of overall recovery percentage or device parity.
