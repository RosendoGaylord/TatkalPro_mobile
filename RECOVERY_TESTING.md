# Reproducing P1–P7 (Including P7 Batch 1 & Batch 2)

The public source subset runs offline with standalone Dart `3.14.3` and Python 3 (`source /opt/recovery-tools/env.sh`). Work from the recovery branch root.

```bash
python3 prepare_assets.py /path/to/TatkalPro_1.0.25.apk
cd source
dart-3.14.3 analyze lib test
dart-3.14.3 run test/verify.dart
dart-3.14.3 run test/models.dart
dart-3.14.3 run test/p3.dart
dart-3.14.3 run test/p5.dart
dart-3.14.3 run test/p6.dart
dart-3.14.3 run test/p6_batch2.dart
dart-3.14.3 run test/p6_batch3.dart
dart-3.14.3 run test/p7_batch1.dart
dart-3.14.3 compile exe test/p7_batch1.dart -o /tmp/tatkal-p7-b1 && /tmp/tatkal-p7-b1
```

[P7 baseline](P7_BASELINE.md) · [P7 testing](P7_TESTING.md) · [P7 verify log](evidence/p7_verify.log) · [P6 testing](P6_TESTING.md) · [PromptDelegate trace](evidence/p6_prompt_trace.log) · [P7 inventory](P7_INVENTORY.md) · [P4 testing](P4_TESTING.md)

## Private Archive Replay

Extract `TatkalPro_Mobile_v1.0.25_P7_Batch2_Recovery.zip` into a fresh directory with `tools/jvm4` populated (`asm-9.8.jar`, `asm-tree-9.8.jar`, `asm-commons-9.8.jar`, `android-all-10-robolectric-5803371.jar`):

```bash
sha256sum -c P7_BATCH2_SHA256SUMS
bash p4/scripts/test.sh
bash p5/scripts/verify.sh
bash p6/scripts/gecko/test.sh
bash p6_batch3/scripts/prompt/test.sh
bash p7/scripts/device/test.sh
/opt/recovery-tools/venv/bin/python p7/scripts/verify_p7_regions.py
```

All tests use synthetic offline fixtures and test doubles. Keep raw APK, `classes.jar`, snapshot dumps, Smali, decompiler outputs, and checkpoint archives private.
