# TatkalPro Mobile v1.0.25 — P6 Baseline (Batch 1 + Batch 2)

**P6 Batch 2 · 27 December 2026 · Partial source recovery (GeckoView lifecycle, controller reconciliation, PromptDelegate)**

[Verification guide](P6_TESTING.md) · [Batch 2 reconciliation](evidence/p6_batch2_reconciliation.tsv) · [Android class ledger](evidence/p6_android_classes.tsv) · [Supplement region ledger](evidence/p6_batch2_regions.tsv) · [Batch 1 trace log](evidence/p6_gecko_trace.log) · [Status](RECOVERY_STATUS.md)

Batch 2 preserves commit `74be599088f2439d76a46ea86b3b086d0771cadb` (`source/lib/gecko_bridge.dart` byte-identical, all 4 Batch 1 Java files intact, P6 Batch 1 ZIP untouched), independently verifies and reproduces the recovered `TatkalPro_P6_Supplement.zip`, reconciles all missing Dart controller behaviors against `libapp.so`, and adds `GeckoPromptDelegate.java` (`t60` + `m60`–`s60`).

---

## 1. Supplement Reconciliation (Dart Controller vs Raw Transport)

The supplement's `comparison/compare.dart` ran against the pinned `74be599` `GeckoSessionClient` (`R16319`):
- **Client alone**: `429` Gecko rows, `1,158` outgoing calls, `42` descriptors, **`93` differing rows** (`42` repeated dispose, `51` omitted `want: false`, `36` result coercion diffs). *(Distinct from the `93` alternate-engine fallback rows.)*
- **Integrated controller adapter (`source/lib/gecko_controller.dart`)**: **`0` differing rows** across all `429` Gecko rows and all `93` fallback rows (`522` scenarios, `1,974` steps, `516` incoming `R17470` events).

| Region | Missing in Batch 1 Transport | Batch 2 Integration (`gecko_controller.dart`) | Status |
| :--- | :--- | :--- | :--- |
| **`R17532` vs `R16319`** | Repeated `dispose()` forwarded a 2nd message in `42` rows | `GeckoBrowserSession.dispose()` guards repeat calls, sets `disposed`, removes registry entry once, then forwards one `'dispose'`. Lower `GeckoSessionClient.call('dispose')` stays permissive. | **Verified** (`50` ARM64 PCs + `522` scenarios) |
| **`R16793`** | Default `eval` omitted `'want'` in `51` rows | `GeckoBrowserSession.sendOnly()` sends explicit `{'code': label, 'want': false}`. | **Verified** (`47` ARM64 PCs + `522` scenarios) |
| **`R16595` & `R6259`** | Raw string returned in `36` rows | `GeckoBrowserSession.readResult()` sends `'want': true` and coerces non-String/`'null'` → `''`, `'true'`/`'false'` → `bool`, trimmed numeric via `asNumber()` (`int.tryParse ?? double.tryParse`), else original string. | **Verified** (`96+18` ARM64 PCs + `522` scenarios) |
| **`R8840`, `R8841`, `R17470`** | Static note for `R8841` only | `GeckoBrowserSession.create()` (increments `nextId` even on fallback), idempotent `GeckoEngineRegistry.bind()`, and `incoming()` routing `pageStarted`, `pageFinished`, `channel` (filtered by `session.channels`), `console`, `navRequest` (listener decision vs default `true`, missing session `false`/`null`), unknown → `null`. | **Verified** (`77+28+460` ARM64 PCs + `516` incoming steps) |
| **`R11217`, `R11221–23`, `R11225–26`, `R5759`** | Registry descriptor only | `GeckoViewController` with separate `viewId`/`sid`, creation params, listener tracking, `focusChanged(true)` → `focusRequest`, and `surface()` retaining closure `R11227` / `PP[13322]`. | **Verified** (`354` ARM64 PCs + `42` descriptors) |
| **`R11227`** | Not indexed in Batch 1 | Documented in [p6_dart_regions.tsv](evidence/p6_dart_regions.tsv) (`0x519c8c..0x519ce0`, 84 B, `func_id=3581`). | **Static disassembly only** |

---

## 2. Android Java Status (Deduplicated)

| Component | Original DEX Classes | Reconstructed Source | Verification |
| :--- | :--- | :--- | :--- |
| **GeckoView factory/view/holder/lifecycle** | `e60`, `l60`, `u60`, `v60`, `c60`–`k60`, `nq` (13 SHA-256-verified classes) | [GeckoViewFactory.java](source/android/com/jpttechnologies/tatkalpro/GeckoViewFactory.java), [GeckoPlatformView.java](source/android/com/jpttechnologies/tatkalpro/GeckoPlatformView.java), [GeckoSessionHolder.java](source/android/com/jpttechnologies/tatkalpro/GeckoSessionHolder.java), [GeckoLifecycle.java](source/android/com/jpttechnologies/tatkalpro/GeckoLifecycle.java) | Batch 1 superset preserved. Verified by **322 differential JVM trace lines (0 diff)** + cross-verified by supplement (**5 files, 206 JVM trace comparisons, 429 reused lifecycle scenarios**). |
| **PromptDelegate** | `t60` + listeners `m60`, `n60`, `o60`, `p60`, `q60`, `r60`, `s60` (8 SHA-256-verified classes in [p6_android_classes.tsv](evidence/p6_android_classes.tsv)) | [GeckoPromptDelegate.java](source/android/com/jpttechnologies/tatkalpro/GeckoPromptDelegate.java) | **Compiled cleanly** against v1.0.25 APK API projection (`android-all-10-robolectric-5803371.jar` + projected `classes.jar`). AlertDialog UI runtime **untested**. |

*Overlap note:* Batch 1's `322` trace lines and the supplement's `206` JVM trace comparisons exercise overlapping GeckoView classes (`e60`, `l60`, `u60`, `v60.b`, `nq.l` `create`/`dispose`) using different harnesses; they are **not** summed as distinct scenarios.

---

## 3. Remaining Unrecovered / Open Items

- **Dart**: Full Flutter widget tree around `GeckoView`, listener return semantics/scheduling for `R17470`, `PP[11071]` decision object reconstruction, `R11227` closure body, and remaining application screens/state transitions.
- **Android**: `GeckoPromptDelegate` (`t60`) offline dialog behavioral trace, remaining `tatkalpro/device` / `tatkalpro/native_tap` / `tatkalpro/railhelper` branches, `PaymentKeepAlive` timeout switch (`i3.smali`), and remaining `RailHelperService` methods.
- **Build & runtime**: Original Flutter/Gradle config, signing keys, server source, and on-device parity remain outside this recovery. No claim of 100% recovery or live parity.
