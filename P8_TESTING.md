# TatkalPro Mobile v1.0.25 — P8 Testing Report (Batches 1–5)

**27 December 2026 · Dart `3.14.3` · Python `3.12.16` · OpenJDK `21`**

[P8 baseline](P8_BASELINE.md) · [P8 inventory](P8_INVENTORY.md) · [P8 verify log](evidence/p8_verify.log) · [P8 regions](evidence/p8_regions.tsv) · [P8 counts](evidence/p8_counts.json) · [dm0 diff trace](evidence/p7_dm0_diff_trace.log) · [Unicorn JSON](evidence/p7_batch3_unicorn.json)

---

## 1. Public Dart Regression Suite (`evidence/p8_verify.log`)

| Test | Tier | Result |
| :--- | :--- | :--- |
| `gecko_bridge.dart` vs `74be599` | Integrity | **PASS** (byte-identical) |
| `dart-3.14.3 analyze lib test` | Static | **PASS** (`No issues found!`) |
| `test/verify.dart` (P1) | Offline / Pool | **PASS** (`74` pool + `115` offline = `189`) |
| `test/models.dart` (P2) | ARM64-derived + Local | **PASS** (`434` + `83`) |
| `test/p3.dart` (P3) | ARM64-derived + Local | **PASS** (`486` + `50`) |
| `test/p5.dart` (P5) | Offline Replay | **PASS** (`378` pairs) |
| `test/p6.dart` (P6-B1) | Synthetic Transport | **PASS** (`31` checks) |
| `test/p6_batch2.dart` (P6-B2) | ARM64-derived | **PASS** (`522` scenarios / `1,974` steps) |
| `test/p6_batch3.dart` (P6-B3) | Synthetic Enum/Async | **PASS** (`17` checks) |
| `test/p7_batch1.dart` (VM & AOT exe) | Synthetic Controller | **PASS** (`22` checks each) |
| `test/p7_batch3.dart` (VM & AOT exe) | Synthetic Widget Spec | **PASS** (`40` checks each) |
| `test/p8.dart` (VM & AOT exe) | Synthetic Models/Validation | **PASS** (`37` checks each) |

---

## 2. Static Binary & Reused Differential Checks

- **`libapp.so` SHA-256 verification**: **30/30 P8 regions** (`41` unique regions across P7 ∪ P8) verified byte-for-byte against `p1/dart/regions.tsv`.
- **Unicorn ARM64 probes (reused, untouched)**: **`13/13` PASS** (`R14712`, `R1247`, `R8850`×8, `R8851`×2, `R8854`).
- **Differential JVM traces (reused, untouched)**: **`521` identical trace lines (`0` diff)** — `322` GeckoView + `99` `GeckoPromptDelegate` + `100` `dm0.class`.
- **Executable Flutter widgets tested**: **`0`** (all P7/P8 Dart files are offline Dart representation models, not compiled Flutter widgets).

---

## 3. Private Backup Verification

- **`backup/p7-batch5` (`4b58a322f1c99942b06e00705eeb7c88881348a4`)**: Independently cloned, verified 4 × 40 MiB parts, reassembled (`154,912,390` B), verified SHA-256 `eb216afa1775d45ac3a47c1da4b684c4b02e865af8e344c363668486b849cffe`, passed `unzip -tq`.
