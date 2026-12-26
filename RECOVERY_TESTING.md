# Offline checks

Use Dart 3.14.3, Python 3 and the [original v1.0.25 APK](https://github.com/RosendoGaylord/TatkalPro_mobile/releases/tag/v1.0.25). From the recovery branch root run the following commands.

```sh
python3 prepare_assets.py /path/to/TatkalPro_1.0.25.apk
cd source
dart analyze lib test
dart test/verify.dart
```

The preparation step checks the original APK hash and copies the two catalog files only. The Dart tests run locally with synthetic input and no live booking or payment. The public constants file contains only the 74 values needed by this subset. The separate full checkpoint contains all exported values.

Expected results are a clean analysis, 74 value comparisons and 115 offline checks. See [the status report](RECOVERY_STATUS.md) for remaining uncertainties.
