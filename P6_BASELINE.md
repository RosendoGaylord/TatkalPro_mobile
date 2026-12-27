# TatkalPro Mobile v1.0.25 — P6 Baseline (Batches 1–3)

**P6 Batch 3 · 27 December 2026 · Partial source recovery (GeckoView complete core + PromptDelegate + async `R17470` + enums)**

[Verification guide](P6_TESTING.md) · [P7 inventory](P7_INVENTORY.md) · [Batch 2 reconciliation](evidence/p6_batch2_reconciliation.tsv) · [Remaining Android branches](evidence/p6_android_remaining.tsv) · [Android class ledger](evidence/p6_android_classes.tsv) · [PromptDelegate trace](evidence/p6_prompt_trace.log) · [Status](RECOVERY_STATUS.md)

Batch 3 preserves commits `74be599` and `8f85bf3` and adds byte-verified semantics for `PP[11071]`/`PP[11072]`, `PP[13322]`/`PP[20915]`, `R17470` async/await listener handling, `R11227` closure structure, and full differential JVM verification for `GeckoPromptDelegate.java` (`t60` + `m60`–`s60`).

---

## 1. Batch 3 Verified Findings (from `libapp.so` & `p4/android/classes.jar`)

| Item | Evidence | Verified Result | Status |
| :--- | :--- | :--- | :--- |
| **`PP[11071]` / `PP[11072]`** | `cid 3802` (`vxa@TTg`, extends `_Enum@0150898`), `O[43528]->S[5136]` & `O[43529]->S[4711]` (UTF-16-BE) | `PP[11071]` = **`NavigationDecision.navigate`** (`'navigate'`); `PP[11072]` = **`NavigationDecision.prevent`** (`'prevent'`) | **Verified** |
| **`PP[13322]` / `PP[20915]`** | `cid 3890` (`kaa@yIg`, extends `_Enum@0150898`), `O[43783]->S[2221]` & `O[43784]->S[5853]` (UTF-16-BE) | `PP[13322]` = **`ViewHitTestBehavior.opaque`** (`'opaque'`); `PP[20915]` = **`ViewHitTestBehavior.transparent`** (`'transparent'`) | **Verified** |
| **`R17470` async & return semantics** | `0x64ad80..0x64b4dc`: `_InitAsync` (`0x66fff0`), allocates `cid 313` (`wxa@TTg`), calls listener (`blr x2`), `_await` (`0x670018`), compares identity vs `PP[11071]`, returns `Future<bool?>` | Missing session: `false` (`navRequest`) / `null` (others). Missing `navRequest` listener: `true`. Listener returning `FutureOr<NavigationDecision>`: `true` iff `identical(decision, NavigationDecision.navigate)`. | **Verified** (`17` VM & exe checks in `test/p6_batch3.dart`) |
| **`R11226` / `R11227` widget structure** | `R11226` allocates `cid 2501` (`yna@wQg`, `PlatformViewLink`) & `cid 1114`; `R11227` (`0x519c8c..0x519ce0`, 84 B, `func_id=3581`) allocates `cid 1678` (`uJ@xLg`) and invokes `R3714` (`0x3041d0`) with named args `NEb` (`PP[6593]` closure) and `OEb` (`null`) | Exact class hierarchy and call structure recovered; exact widget role beyond `PlatformViewLink`/surface wrapper stays conservative | **Static disassembly only** |
| **`GeckoPromptDelegate.java`** | `t60` + `m60`, `n60`, `o60`, `p60`, `q60`, `r60`, `s60` (8 SHA-256-verified classes) | Differential JVM suite (`p6_batch3/scripts/prompt/test.sh`) matches **`99` trace lines (`0` diff)** across `beforeUnload`, `alert`, `button`, `choice_single` (nested groups & separators), `choice_multi`, and `text` (with/without `defaultValue`, edited text, null Activity, cancel/dismiss) | **Verified (JVM)** |
| **Remaining Android branches** | `dm0.l`, `nv0.l`, `yv0.l`, `i3.smali`, `RailHelperService` | Inventoried in [p6_android_remaining.tsv](evidence/p6_android_remaining.tsv) | **Inventoried** |

---

## 2. Prior Batches Summary (Preserved Unchanged)

- **Batch 1 (`74be599`)**: `GeckoViewFactory`, `GeckoPlatformView`, `GeckoSessionHolder`, `GeckoLifecycle` (`13` DEX classes, `322` diff trace lines) and `gecko_bridge.dart` (`R16319`, `31` checks, byte-identical).
- **Batch 2 (`8f85bf3`)**: `gecko_controller.dart` integrating `R8840`, `R8841`, `R17470`, `R17532`, `R16793`, `R16595`, `R6259`, `R16318`, `R16579`, `R16794`, `R16801`, `R16803`, and view callbacks (`522` scenarios / `1,974` steps, `0` diff vs supplement).

*(Backup note: uploading `TatkalPro_Mobile_v1.0.25_P6_Batch2_Recovery.zip` to `RosendoGaylord/TatkalPro-Recovery-Backup` release `p6-batch2-recovery` failed on `uploads.github.com` with `HTTP 401: Bad credentials`; `p5-recovery` remains intact and local ZIPs are preserved.)*
