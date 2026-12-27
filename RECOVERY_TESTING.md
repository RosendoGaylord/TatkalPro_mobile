# Reproducing P1–P7 (Including P7 Batches 3–5)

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
dart-3.14.3 run test/p7_batch3.dart
dart-3.14.3 compile exe test/p7_batch3.dart -o /tmp/tatkal-p7-b3 && /tmp/tatkal-p7-b3
```

[P7 baseline](P7_BASELINE.md) · [P7 testing](P7_TESTING.md) · [P7 verify log](evidence/p7_verify.log) · [dm0 diff trace](evidence/p7_dm0_diff_trace.log) · [Unicorn JSON](evidence/p7_batch3_unicorn.json) · [P7 inventory](P7_INVENTORY.md)

## Private Archive Replay

Extract `TatkalPro_Mobile_v1.0.25_P7_Batch5_Recovery.zip` into a fresh directory with `tools/jvm4` populated (`asm-9.8.jar`, `asm-tree-9.8.jar`, `asm-commons-9.8.jar`, `android-all-10-robolectric-5803371.jar`):

```bash
sha256sum -c P7_BATCH5_SHA256SUMS
bash p4/scripts/test.sh
bash p5/scripts/verify.sh
bash p6/scripts/gecko/test.sh
bash p6_batch3/scripts/prompt/test.sh
bash p7_batch5/scripts/diff_test.sh
/opt/recovery-tools/venv/bin/python p7_batch3/scripts/emulate_p7_batch3.py
/opt/recovery-tools/venv/bin/python p7_batch4/scripts/analyze_app_screens.py
```

All tests use synthetic offline fixtures and test doubles. Keep raw APK, `classes.jar`, snapshot dumps, Smali, decompiler outputs, and checkpoint archives private.
