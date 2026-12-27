# Replaying TatkalPro Mobile P3

Use Dart 3.14.3 and Python 3 from the recovery branch root. Only the P1 catalog tests need the [original APK](https://github.com/RosendoGaylord/TatkalPro_mobile/releases/tag/v1.0.25). Asset preparation verifies the APK digest and writes the two catalog fixtures.

```sh
python3 prepare_assets.py /path/to/TatkalPro_1.0.25.apk
cd source
dart analyze lib test
dart test/verify.dart
dart test/models.dart
dart test/p3.dart
dart compile exe test/p3.dart -o /tmp/tatkal-p3
/tmp/tatkal-p3
```

Keep the working directory at source for fixture paths. The compiled test step uses the host Dart compiler. Android installation and network access are unnecessary.

| Suite | Public | Full archive |
|---|---|---|
| Analyzer | Clean | Clean |
| P1 pool comparisons | 74 | 8,538 |
| P1 offline tests | 115 | 115 |
| P2 ARM64 comparisons and other checks | 434 + 83 | 434 + 83 |
| P3 ARM64 comparisons and other checks | 486 + 50 | 486 + 50 |

[Public log](evidence/p3_public.log) · [Archive log](evidence/p3_full.log) · [Probe counts](evidence/probes.json) · [P2 methodology](P2_TESTING.md)

## What is tested

The public suite reads [synthetic fixtures](source/test/fixtures/p3.json). In the full archive the P3 probe regenerates the fixtures from the original APK. Each case contains the entry region, input and observed output. Nested calls can reach multiple regions per case. The emulator checks APK and range hashes before running, permits only mapped code and handles selected Dart calls in Python. It does not start Android.

The settings replay uses a private map copy. For migration tests the harness records key names, operations, decoded settings and final synthetic values. No real secure store is accessed. In-memory deletion represents a branch in the original app. The caller's input map stays unchanged.

String and collection helpers, JSON, regular expressions, type checks for valid inputs, date helpers, allocation and storage operations are modeled. Passenger mapping closures are tested separately from the outer settings object. Date rollover, malformed data, device error paths and scheduling still need on-device comparison. The test executable is an offline check of the recovered subset.
