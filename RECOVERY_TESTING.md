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

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P11 baseline](P11_BASELINE.md) · [P11 testing](P11_TESTING.md) · [Build status](BUILD_STATUS.md) · [Flutter log](evidence/p11_flutter_test.log)

Never publish debug APKs or commit raw APK assets/recovery evidence to the public repository.
