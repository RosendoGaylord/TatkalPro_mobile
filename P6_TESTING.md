# Reproducing P6 (Batches 1–3)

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
dart-3.14.3 test/p6_batch3.dart
dart-3.14.3 compile exe test/p6_batch3.dart -o /tmp/tatkal-p6-b3 && /tmp/tatkal-p6-b3
```

Recorded output: [evidence/p6_batch3_verify.log](evidence/p6_batch3_verify.log).

## Private Archive Replay

Extract `TatkalPro_Mobile_v1.0.25_P6_Batch3_Recovery.zip` into a fresh directory with `tools/jvm4` populated (`asm-9.8.jar`, `asm-tree-9.8.jar`, `asm-commons-9.8.jar`, `android-all-10-robolectric-5803371.jar`):

```bash
sha256sum -c P6_BATCH3_SHA256SUMS
bash p6/scripts/gecko/test.sh
bash p6_batch3/scripts/prompt/test.sh
```

### Verified Results (27 December 2026)

| Suite | Result | Scope |
| :--- | :--- | :--- |
| `dart-3.14.3 analyze lib test` | **PASS** | `No issues found!` |
| `verify.dart` / `models.dart` / `p3.dart` / `p5.dart` | **PASS** | `74+115`, `434+83`, `486+50`, `378` pairs |
| `p6.dart` (`gecko_bridge.dart`, `R16319`) | **PASS** | `31` checks (byte-identical to `74be599`) |
| `p6_batch2.dart` (`gecko_controller.dart`) | **PASS** | `522` scenarios (`429` Gecko, `93` fallback), `1,974` steps (`516` incoming), `1,158` outgoing calls, `42` view descriptors |
| `p6_batch3.dart` (VM & compiled exe) | **PASS** | `17` checks for `NavigationDecision`, `ViewHitTestBehavior`, and `R17470` async `_await` listener semantics |
| `p6/scripts/gecko/test.sh` (Batch 1) | **PASS** | `4` Java files, `13` reference SHA-256 digests, `322` identical trace lines (`0` diff) |
| `p6_batch3/scripts/prompt/test.sh` (Batch 3) | **PASS** | `8` reference SHA-256 digests (`t60` + `m60`–`s60`), **`99` identical dialog trace lines (`0` diff)** |

All tests are strictly offline with synthetic fixtures and test doubles. Overlapping scenario and trace-line counts are not summed.
