# Reproducing P1–P8 (Including P8 Batches 1–5)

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
dart-3.14.3 run test/p8.dart
dart-3.14.3 compile exe test/p8.dart -o /tmp/tatkal-p8 && /tmp/tatkal-p8
```

[P8 baseline](P8_BASELINE.md) · [P8 inventory](P8_INVENTORY.md) · [P8 testing](P8_TESTING.md) · [P8 verify log](evidence/p8_verify.log) · [dm0 diff trace](evidence/p7_dm0_diff_trace.log) · [Unicorn JSON](evidence/p7_batch3_unicorn.json)

## Private Archive Replay

Extract `TatkalPro_Mobile_v1.0.25_P8_Batch5_Recovery.zip` into a fresh directory with `tools/jvm4` populated:

```bash
sha256sum -c P8_BATCH5_SHA256SUMS
bash p4/scripts/test.sh
bash p5/scripts/verify.sh
bash p6/scripts/gecko/test.sh
bash p6_batch3/scripts/prompt/test.sh
bash p7_batch5/scripts/diff_test.sh
/opt/recovery-tools/venv/bin/python p7_batch3/scripts/emulate_p7_batch3.py
/opt/recovery-tools/venv/bin/python p8/scripts/analyze_p8_b1.py
/opt/recovery-tools/venv/bin/python p8/scripts/analyze_p8_b2_b3.py
/opt/recovery-tools/venv/bin/python p8/scripts/analyze_p8_b3_b4_b5.py
```

All tests use synthetic offline fixtures and test doubles. Keep raw APK, `classes.jar`, snapshot dumps, Smali, decompiler outputs, and checkpoint archives private.
