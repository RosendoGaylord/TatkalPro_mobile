# Reproducing P1–P6 (Including P6 Batch 2)

The public source subset runs offline with standalone Dart `3.14.3` and Python 3 (`source /opt/recovery-tools/env.sh`). Work from the recovery branch root.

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
dart-3.14.3 compile exe test/p5.dart -o /tmp/tatkal-p5 && /tmp/tatkal-p5
dart-3.14.3 compile exe test/p6_batch2.dart -o /tmp/tatkal-p6-b2 && /tmp/tatkal-p6-b2
```

[P6 testing](P6_TESTING.md) · [P6 Batch 2 log](evidence/p6_batch2_verify.log) · [P6 Batch 1 log](evidence/p6_verify.log) · [P6 GeckoView trace](evidence/p6_gecko_trace.log) · [P5 full log](evidence/p5_full.log) · [P4 testing](P4_TESTING.md)

## Private Archive Replay (P1–P6 Batch 2)

Extract `TatkalPro_Mobile_v1.0.25_P6_Batch2_Recovery.zip` into a fresh directory on a case-sensitive filesystem. Ensure `tools/jvm4` contains:

- `asm-9.8.jar`, `asm-tree-9.8.jar`, `asm-commons-9.8.jar` (plus optional `asm-analysis-9.8.jar`, `asm-util-9.8.jar`)
- `android-all-10-robolectric-5803371.jar`

*(If Maven Central returns HTTP `429`, use `https://maven-central.storage-download.googleapis.com/maven2/` with full TLS verification.)*

```bash
sha256sum -c P5_SHA256SUMS
sha256sum -c P6_SHA256SUMS
sha256sum -c P6_BATCH2_SHA256SUMS
bash p4/scripts/test.sh
bash p5/scripts/verify.sh
bash p6/scripts/gecko/test.sh
bash p6_batch2_supplement/verify.sh "$PWD" /path/to/repo
```

## Test Boundaries

1. All P1–P6 tests are strictly offline using synthetic fixtures and test doubles. No original APK installation, device access, live railway booking, payment, authentication, or licensing calls occur.
2. Differential JVM checks verify exact trace equality against SHA-256-checked classes in `p4/android/classes.jar`.
3. Passing unit and differential traces does not establish full Android/Flutter project buildability or on-device runtime parity.
4. Keep raw APK, `classes.jar`, snapshot dumps, Smali, decompiler outputs, and raw trace archives private.
