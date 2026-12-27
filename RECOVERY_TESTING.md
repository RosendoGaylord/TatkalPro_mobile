# Reproducing P5

The public source subset runs offline with Dart 3.14.3 and Python 3. The first command prepares the local catalog assets from the [original v1.0.25 APK](https://github.com/RosendoGaylord/TatkalPro_mobile/releases/tag/v1.0.25). Work from the recovery branch root.

```bash
python3 prepare_assets.py /path/to/TatkalPro_1.0.25.apk
cd source
dart analyze lib test
dart test/verify.dart
dart test/models.dart
dart test/p3.dart
dart test/p5.dart
dart compile exe test/p5.dart -o /tmp/tatkal-p5
/tmp/tatkal-p5
```

[Public run](evidence/p5_public.log) · [Private subset run](evidence/p5_full.log) · [Native tests](evidence/p5_native.log) · [P4 testing](P4_TESTING.md)

## Private archive replay

The combined archive includes the earlier checkpoints. Extract it into a fresh directory on a case-sensitive filesystem. Use the archive root. Verify the manifest before regenerating any evidence. Use a working copy for the following commands.

```bash
sha256sum -c P5_SHA256SUMS
bash p5/scripts/check_dart.sh
bash p5/scripts/verify.sh
```

The full verification needs Bash, Python 3.11 or later with assertions enabled, Unicorn 2.1.4, Dart 3.14.3, JDK 21, GNU coreutils, and the following compile-time jars in tools/jvm4. Use the Maven filenames asm-9.8.jar, asm-tree-9.8.jar, asm-commons-9.8.jar and android-all-10-robolectric-5803371.jar. The translated p4/android/classes.jar is included. Do not install the original APK to run these tests.

## Test boundaries

1. The AOT harness verifies the known APK digest and each range before copying selected ARM64 bytes into a bounded emulator. It models VM allocations, asynchronous returns, exceptions, JSON, URI encoding, byte-list conversion and other runtime helpers. It records the message instead of contacting a platform service. Results verify only exercised paths. Exception landing blocks are entered explicitly for selected synthetic failures.
2. The Dart code uses synchronous injected replies. The VM and compiled host executable must produce the same results. Compiling the test executable does not build Flutter or Android.
3. The Android review source compiles against a disposable classpath that makes unnamed classes visible under defpackage and exposes the synthetic p11 constructor to javac. The test compares the translated yv0.l body and two selected dm0.l branches against the new Java source. The harness supplies the relevant incoming locals, recomputes JVM stack maps and substitutes test doubles for framework calls. Neither the original Android service nor the queued workers run.
4. The bridge test serializes 334 previously tested Dart requests to a local file. The same requests are sent to both Java fixtures. The harness compares arguments, callbacks and side effects recorded by the doubles. It does not exercise Flutter binary codecs, permissions, lifecycle scheduling, or real service responses.
5. Both complete diagnostic passes are retained in p5/android/cfr and p5/android/vineflower. The comparison ledger checks the Java paths after removing the JADX defpackage prefix. It counts selected CFR exception and structure markers plus Vineflower failure markers. Marker absence is not proof of valid code. Use P1 Smali and release bytes to resolve disagreements.

The scripts and traces in the private archive reference synthetic data. Keep the raw evidence private. No signing key or user credentials are required.
