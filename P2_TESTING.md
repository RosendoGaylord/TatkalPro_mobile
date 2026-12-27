# Verifying v1.0.25 P2

## Public branch

Use Dart 3.14.3 and Python 3. Run from the repository root with the [original release APK](https://github.com/RosendoGaylord/TatkalPro_mobile/releases/tag/v1.0.25).

```sh
python3 prepare_assets.py /path/to/TatkalPro_1.0.25.apk
cd source
dart analyze lib test
dart test/verify.dart
dart test/models.dart
dart compile exe test/models.dart -o /tmp/tatkal-model-tests
/tmp/tatkal-model-tests
```

The asset step verifies the APK hash and extracts two text catalogs. Tests use local synthetic data. Keep the working directory at source when running the executable. The last two commands are optional on systems lacking a native Dart compiler.

| Check | Public run | Full checkpoint |
|---|---|---|
| Analyzer | Clean | Clean |
| P1 constant comparisons | 74 | 8,538 |
| P1 offline checks | 115 | 115 |
| ARM64 fixture comparisons | 434 | 434 |
| Additional local tests | 83 | 83 |
| Compiled model tests | 434 + 83 | 434 + 83 |

[Public log](evidence/p2_public.log) · [Full checkpoint log](evidence/verification.log)

## Evidence scope

The public tests replay stored inputs and results. The private archive adds the original APK, the P1 instruction index, P2 graph exports and the scripts to regenerate the results. Run the archive instructions in p2/README.md for independent checks.

The emulator loads only the chosen instruction ranges into an isolated ARM64 interpreter after checking the release and range hashes. It runs with synthetic Dart objects, a fixed call budget and no Android or network services. It intercepts runtime calls. The handler for dynamic calls uses a synthetic target. The counts in [arm64_probes.json](evidence/arm64_probes.json) describe the test harness. They do not measure calls on a production phone.

Examples include null versus zero timestamps, negative and large dates, separate field mutations, list and map defaults, passenger output, day and hour boundaries, and leap-day calculations. Nested collection conversions use separate child tests and a Dart nesting test. The emulator uses valid input types and models some nested collection calls as pass-through operations. Invalid types and local store effects are checked by Dart tests only. Time-dependent tests use supplied dates. Device time zones, Flutter rendering, Android packaging, live services and server behavior remain outside these checks.
