# TatkalPro Mobile v1.0.25 — P7 Testing Report (Batches 1–5)

**27 December 2026 · Dart `3.14.3` · Python `3.12.16` (Unicorn `2.1.4`, Capstone `5.0.9`) · OpenJDK `21`**

[P7 baseline](P7_BASELINE.md) · [P7 inventory](P7_INVENTORY.md) · [Dart verify log](evidence/p7_verify.log) · [Unicorn JSON](evidence/p7_batch3_unicorn.json) · [dm0 diff trace](evidence/p7_dm0_diff_trace.log) · [P7 regions](evidence/p7_regions.tsv)

All results below are strictly separated by evidence tier: **Static identification**, **Reconstructed source / Synthetic tests**, and **Original binary differential verification**.

---

## 1. Original Binary Differential Verification

| Target | Tool / Harness | Result | Scope & Notes |
| :--- | :--- | :--- | :--- |
| **`dm0.class` vs `DeviceChannelHandlers.java`** | `work/p7_batch5/scripts/diff_test.sh` (ASM `COMPUTE_FRAMES` projection of real `dm0.class`, SHA-256 `2a71ff0a...`) | **PASS — `100` identical lines (`0` diff)** | Selector `h = 1`: `launchIntent` (10 modes incl. fixed `launch_null`), `tap` (4 modes), `paymentDone` (2 modes). Canned `upi://pay?test=1` stub bug removed. |
| **`libapp.so` ARM64 — `R14712`, `R1247`, `R8850`, `R8851`, `R8854`** | `work/p7_batch3/scripts/emulate_p7_batch3.py` (Unicorn ARM64 on real `libapp.so` bytes, compressed pointers `x28 = HEAP_BASE >> 32`) | **PASS — `13/13` cases** | `R14712` (1), `R1247` (1), `R8850` (8 schemes incl. null/empty/`http`/`https`/`HTTP`/`upi`/`intent`/`file`), `R8851` (2: drop & `'SEATS PAGE: '` log), `R8854` (1: `R6759` pop then `R8855`). External `bl`/`blr` VM stubs intercepted via hooks. |
| **`libapp.so` SHA-256 digest checks** | `p7_regions.tsv` | **PASS — `11/11` regions** | `R8745`, `R8789`, `R8848`, `R8850`, `R8851`, `R8852`, `R8853`, `R8854`, `R8855`, `R1247`, `R14712`. |
| **Prior P6 GeckoView / PromptDelegate** | `p6/scripts/gecko/test.sh`, `p6_batch3/scripts/prompt/test.sh` (unchanged) | **PASS — `322` + `99` identical lines (`0` diff)** | Reused untouched; no edits made to those Java files. |

---

## 2. Synthetic Offline Dart Regression Suite (`evidence/p7_verify.log`)

| Check | Result | Notes |
| :--- | :--- | :--- |
| `gecko_bridge.dart` vs `74be599` | **PASS** | Byte-identical (`R16319` transport preserved) |
| `dart-3.14.3 analyze lib test` | **PASS** | `No issues found!` |
| `test/verify.dart` (P1) | **PASS** | `74` pool values, `115` offline checks (`189` total) |
| `test/models.dart` (P2) | **PASS** | `434` ARM64 comparisons, `83` local checks |
| `test/p3.dart` (P3) | **PASS** | `486` ARM64 comparisons, `50` local checks |
| `test/p5.dart` (P5) | **PASS** | `378` message/result pairs |
| `test/p6.dart` (P6-B1) | **PASS** | `31` transport checks |
| `test/p6_batch2.dart` (P6-B2) | **PASS** | `522` scenarios (`429` Gecko, `93` fallback), `1,974` steps |
| `test/p6_batch3.dart` (P6-B3) | **PASS** | `17` enum & `R17470` async checks |
| `test/p7_batch1.dart` (VM & exe) | **PASS** | `22` `SeatsScreenController` checks (both VM & AOT exe) |
| `test/p7_batch3.dart` (VM & exe) | **PASS** | `40` `SeatsSummarySheetSpec` / `SeatsStatusTileSpec` / `R8745` checks (both VM & AOT exe) |

---

## 3. Static-Only & Synthetic Limitations

- `R8852`, `R8853`, `R8855`, `R8745`, and `R8848` were verified via SHA-256, Capstone disassembly, `pool_refs.tsv`, and `direct_calls.tsv`, **not** full multi-frame Unicorn emulation.
- `QB@dart:ui` ARGB values in `R8853` are referenced by verified `PP[id]` keys (not hard-coded hex values).
- `dm0.class` differential tests run inside isolated JVM stubs (no Android framework runtime, no real external UPI apps, no live network).

---

## 4. Private Backup Reassembly Verification

- **`backup/p7-batch2` (`d8dbec99bb0234fc21b3448947f5cc0eae526a67`)**: Independently cloned from `RosendoGaylord/TatkalPro-Recovery-Backup`, verified 4 × 40 MiB part SHA-256s, reassembled (`154,130,234` B), confirmed original SHA-256 `86112f63d0df3103f1adca74a2afe59acbcff8ab2bf0348e41f2d6ddf2891f80`, passed `unzip -tq`.
