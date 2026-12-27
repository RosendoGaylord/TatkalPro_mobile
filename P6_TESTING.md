# Reproducing P6 (Batch 1 + Batch 2)

## Public Dart Regression Subset

From the recovery branch root with standalone Dart `3.14.3` (`source /opt/recovery-tools/env.sh`):

```bash
python3 prepare_assets.py /path/to/TatkalPro_1.0.25.apk
cd source
dart-3.14.3 analyze lib test
dart-3.14.3 test/verify.dart
dart-3.14.3 test/models.dart
dart-3.14.3 test/p3.dart
dart-3.14.3 test/p5.dart
dart-3.14.3 test/p6.dart
dart-3.14.3 test/p6_batch2.dart
dart-3.14.3 compile exe test/p6_batch2.dart -o /tmp/tatkal-p6-b2 && /tmp/tatkal-p6-b2
```

Recorded output: [evidence/p6_batch2_verify.log](evidence/p6_batch2_verify.log) (Batch 1 log preserved in [evidence/p6_verify.log](evidence/p6_verify.log)).

## Private Archive & Supplement Replay

Extract `TatkalPro_Mobile_v1.0.25_P6_Batch2_Recovery.zip` into a fresh directory on a case-sensitive filesystem with `tools/jvm4` populated (`asm-9.8.jar`, `asm-tree-9.8.jar`, `asm-commons-9.8.jar`, `android-all-10-robolectric-5803371.jar`).

```bash
sha256sum -c P5_SHA256SUMS
sha256sum -c P6_SHA256SUMS
sha256sum -c P6_BATCH2_SHA256SUMS
bash p6/scripts/gecko/test.sh
bash p6_batch2_supplement/verify.sh "$PWD" /path/to/repo
```

### Verified Results (27 December 2026)

| Suite | Result | Deduplicated Scope |
| :--- | :--- | :--- |
| Supplement checksums | **PASS** | `SHA256SUMS` (`25` entries) + `P5_INPUTS.sha256` (`8` entries) |
| Supplement `verify.sh` | **PASS** | `probe.py` (`20` ARM64 ranges, `1,436` distinct PCs), `522` scenarios / `1,974` steps (VM + exe), `compare.dart` (`93` client diffs vs `0` adapter diffs), `5` Java files, `206` JVM traces, `429` reused lifecycle scenarios (`42` views, `330` disposals) |
| Integrated `p6_batch2.dart` | **PASS** | `522` scenarios (`429` Gecko, `93` fallback), `1,974` steps (`516` incoming), `1,158` outgoing calls, `42` descriptors, dispose-guard vs raw-transport check, `R6259` edge checks (VM + compiled exe) |
| Preserved `p6.dart` (`gecko_bridge.dart`) | **PASS** | Byte-identical to `74be599`; `31` transport checks passed |
| Batch 1 `p6/scripts/gecko/test.sh` | **PASS** | `4` Java files compiled vs APK API projection; `13` reference SHA-256 digests verified; `322` identical trace lines (`0` diff) |
| Batch 2 `GeckoPromptDelegate.java` | **PASS (compile)** | Compiled vs v1.0.25 APK API projection; `t60` + `m60`–`s60` SHA-256 digests recorded (AlertDialog runtime untested) |
| Full P1–P5 public Dart regression | **PASS** | `verify.dart` (`74+115`), `models.dart` (`434+83`), `p3.dart` (`486+50`), `p5.dart` (`378` pairs) |

## Test Boundaries

- All tests are strictly offline using synthetic fixtures and test doubles. No device, real GeckoView engine, live railway booking, payment, authentication, or licensing service runs.
- `p6.json` was verified free of live URLs, credentials, and personal identifiers before publishing to `source/test/fixtures/p6.json`.
- Do **not** sum overlapping counts (e.g. `322` Batch 1 trace lines vs `206` supplement JVM trace comparisons vs `429` bridge rows vs `522` Dart scenarios).
