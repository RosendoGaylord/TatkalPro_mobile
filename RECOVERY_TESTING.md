# P4 verification guide

Keep the P3 backup and P4 Android supplement private. Extract them into a common fresh directory. The supplement contains the scripts under p4/scripts, the reviewed source under p4/source and the translated reference under p4/android. The public recovery branch contains reviewed source and evidence. The raw APK and generated class files stay in the private archives.

## Reproduce the comparison

Use Linux with JDK 21, Bash, Python 3, unzip and GNU coreutils. Make a tools/jvm4 directory in the extraction root. Supply these Maven Central jars with their original filenames.

| Group | Artifacts | Version |
|---|---|---|
| org.ow2.asm | asm, asm-tree, asm-commons | 9.8 |
| org.robolectric | android-all | 10-robolectric-5803371 |
| de.femtopedia.dex2jar | dex-reader-api, dex-reader, dex-ir, dex-translator, d2j-base-cmd, d2j-external | 2.4.28, optional for retranslation |
| org.ow2.asm | asm-analysis, asm-util | 9.8, optional for retranslation |

Verify the archives before running tests. Only run the checks on the reviewed v1.0.25 inputs. The test harness is not a sandbox for arbitrary jars.

```bash
sha256sum -c P3_SHA256SUMS
sha256sum -c P4_SHA256SUMS
bash p4/scripts/test.sh
```

The script prints a temporary build directory containing both trace logs. The projection makes unnamed-package dependencies visible to javac as defpackage. It exposes the synthetic b60(boolean) and i3(Object,int) constructors to javac. The review build uses the Android 10 API jar as a compile-time dependency. Neither the projection nor Android classes are used to execute the comparisons. The isolated test copies recompute JVM stack maps and retain JVM verification.

To repeat the declaration audit, run `python3 p4/scripts/compare.py` in a working copy. To regenerate the intermediate jar, use `bash p4/scripts/recreate.sh` in a separate copy with no previous p4/android output. The original classes.dex SHA-256 is `d12716adbc86d40bc10e8f6bb5dc3207943fd7828c61142e1bffd7dd2876b035`. The scripts check the digest for the isolated text fixture. Archive metadata can differ across runs.

## How to interpret the tests

| Fixture | Checks | Scope |
|---|---:|---|
| CompareText | 750 + 80 | Redaction and matching against the translated static methods, with synthetic input, five selected package states and different token lists. Five more assertions check defaults and fixed examples. |
| Trace | 8 | View traversal including nested, missing, null and multiple matches. |
| Trace | 7 | File and chooser events, including write, close, combined write and close, open, URI and launch failures. |
| Trace | 104 | Simulated API values 26, 28, 29 and 36. Covers channel state, launch intent availability, foreground failure, timer failure and service destruction. |
| SessionTrace | 12 | Two priority states with six fake session arrangements each. |

The reference is JVM bytecode translated from DEX, so a translation fault could affect the results. Both sides use the same test doubles for the Android framework and helper calls. The API values exercise branches on a JVM. They are not device runs. The trace checks the scheduled delay and callback arguments without waiting or running the scheduler. In i3.smali, the packed switch covers 0 through 28. Selector 29 reaches the default stopSelf call. The session callback is tested separately.

The full source for the accessibility service, Flutter engine and plugins has not been verified. A runnable APK, dependency lockfile, original signing key and live end-to-end tests are outside these results.
