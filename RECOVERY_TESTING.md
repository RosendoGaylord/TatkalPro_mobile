# Reproducing P1–P11

> **P12 B16–18** · [Runner entry, timers and completion](P12_BATCH16_18_AUDIT.md). The isolated B17 GeckoView lab passed CI. B18 adds standalone start and timing models. 25 Dart suites passed. Android runtime and full booking parity remain unverified. Private overlays continue through `backup/p12-batch18`.

> **P12 Batch 15** · [Runner results and history](P12_BATCH15_AUDIT.md) · 22 standalone Dart suites passed. The VM and native replay matched 4,736 bounded cases. Synthetic storage only. Flutter and APKs unchanged. Private checkpoint branch `backup/p12-batch15` inherits B14 and adds the B15 overlay.

> **P12 Batch 14 · 28 December 2026**  [Runner and browser audit](P12_BATCH14_AUDIT.md) · [Isolated native lab](labs/runner14/README.md)  
> 21 standalone Dart suites passed. The 464 ARM64 comparisons cover bounded projections. [CI run 52269124338](https://github.com/RosendoGaylord/TatkalPro_mobile/actions/runs/52269124338) passed 68/68 baseline Flutter tests and built the isolated ARM64 lab. Device rendering is pending. Main app unchanged. Run `dart test/p12_b14_events.dart` in source/ for the public offline sequence.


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

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P12-B1](P12_BATCH1_AUDIT.md) · [P12-B2](P12_BATCH2_AUDIT.md) · [P12-B3](P12_BATCH3_AUDIT.md) · [P12-B4](P12_BATCH4_AUDIT.md) · [P12-B5](P12_BATCH5_AUDIT.md) · [P12-B6](P12_BATCH6_AUDIT.md) · [P12-B7](P12_BATCH7_AUDIT.md) · [P12-B8](P12_BATCH8_AUDIT.md) · [P12-B9](P12_BATCH9_AUDIT.md) · [P12-B10](P12_BATCH10_AUDIT.md) · [P12-B11](P12_BATCH11_AUDIT.md) · [P12-B12](P12_BATCH12_AUDIT.md) · [P12-B13](P12_BATCH13_AUDIT.md) · [Build status](BUILD_STATUS.md) · [Source Dart log](evidence/p12_b13_source_dart.log) · [Flutter log](evidence/p12_b13_flutter_test.log)

Never publish debug APKs or commit raw APK assets/recovery evidence to the public repository.
