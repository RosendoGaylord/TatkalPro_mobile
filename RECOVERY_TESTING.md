# Reproducing P1–P9 (Including `flutter_app/` Widget Tests)

Activate the recovery environment (`source /opt/recovery-tools/env.sh`) and work from the recovery branch root.

```bash
# 1. Offline Dart suite (P1–P9, standalone Dart 3.14.3)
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
dart-3.14.3 run test/p7_batch3.dart
dart-3.14.3 run test/p8.dart
dart-3.14.3 run test/p9.dart

# 2. Separate recovery Flutter project (Flutter 3.50.0)
cd ../flutter_app
flutter pub get
flutter analyze --no-fatal-infos
flutter test -r expanded
```

[P9 baseline](P9_BASELINE.md) · [P9 inventory](P9_INVENTORY.md) · [P9 testing](P9_TESTING.md) · [Build status](BUILD_STATUS.md) · [Dart log](evidence/p9_dart_verify.log) · [Flutter log](evidence/p9_flutter_test.log)

## Private Archive Replay

Extract `TatkalPro_Mobile_v1.0.25_P9_Batch6_Recovery.zip` with `tools/jvm4` populated:

```bash
sha256sum -c P9_BATCH6_SHA256SUMS
bash p4/scripts/test.sh
bash p5/scripts/verify.sh
bash p6/scripts/gecko/test.sh
bash p6_batch3/scripts/prompt/test.sh
bash p7_batch5/scripts/diff_test.sh
/opt/recovery-tools/venv/bin/python p7_batch3/scripts/emulate_p7_batch3.py
/opt/recovery-tools/venv/bin/python p9/scripts/analyze_p9_b2_b5.py
```

All tests use synthetic offline fixtures. Never publish debug APKs or commit raw recovery evidence to the public repository.
