# Reproducing P1–P11

Activate the recovery environment (`source /opt/recovery-tools/env.sh`) and work from the recovery branch root.

```bash
# 1. Offline Dart suite (P1–P9, standalone Dart 3.14.3)
python3 prepare_assets.py /path/to/TatkalPro_1.0.25.apk
cd source
dart-3.14.3 analyze lib test
for t in verify models p3 p5 p6 p6_batch2 p6_batch3 p7_batch1 p7_batch3 p8 p9; do
  dart-3.14.3 run "test/${t}.dart"
done

# 2. Separate recovery Flutter project (Flutter 3.50.0)
cd ../flutter_app
python3 tool/stage_assets.py /path/to/TatkalPro_1.0.25.apk  # optional local staging (gitignored)
flutter pub get
flutter analyze --no-fatal-infos
flutter test -r expanded

# 3. Isolated local multi-ABI debug build (using private env_backup/maven-mirror.init.gradle.kts)
flutter build apk --debug --config-only
cd android
./gradlew --init-script /path/to/maven-mirror.init.gradle.kts --no-daemon assembleDebug
```

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P12-B1 audit](P12_BATCH1_AUDIT.md) · [P12-B2 audit](P12_BATCH2_AUDIT.md) · [P12-B3 audit](P12_BATCH3_AUDIT.md) · [P12-B4 audit](P12_BATCH4_AUDIT.md) · [P12-B5 audit](P12_BATCH5_AUDIT.md) · [Build status](BUILD_STATUS.md) · [Source Dart log](evidence/p12_b5_source_dart.log) · [Flutter log](evidence/p12_b5_flutter_test.log) · [Factory log](evidence/p12_b5_check_factory.log)

Never publish debug APKs or commit raw APK assets/recovery evidence to the public repository.
