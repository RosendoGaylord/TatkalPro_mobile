# TatkalPro Mobile v1.0.25 recovery

**P4 · Android source and offline comparisons · 27 December 2026**

[Testing procedure](RECOVERY_TESTING.md) · [Android method ledger](evidence/android_methods.tsv) · [Dart source](source/lib/) · [P3 report](P3_BASELINE.md) · [Original release](https://github.com/RosendoGaylord/TatkalPro_mobile/releases/tag/v1.0.25)

Recovery is partial. The Android work adds three compilable Java classes and two isolated string functions. P3 still accounts for 81 reconstructed Dart routines and eight separate fragments. The Java files are review sources that depend on a temporary classpath derived from the release. A complete Flutter project and a new APK built from source remain outstanding.

## What changed in the recovery copies

| Source | Evidence from v1.0.25 | Verification boundary |
|---|---|---|
| [MainActivity](source/android/com/jpttechnologies/tatkalpro/MainActivity.java) | A depth-first search returns the first GeckoView. QR sharing writes a PNG into the app cache, closes the stream even if writing fails, and passes a content URI to the chooser. The first Java rendering had an empty finally block. | View trees, stream failures, flags and chooser arguments with in-memory substitutes. No real QR or activity launch. |
| [PaymentKeepAlive](source/android/com/jpttechnologies/tatkalpro/PaymentKeepAlive.java) | The service starts a foreground notification, schedules a 720,000 ms timeout and queues a session callback on destruction. The DEX catch block ends before the active flag and timer registration. | The first comparison exposed 24 mismatches on timer registration failure. The reconstructed catch boundary now follows the DEX. The timeout callback itself is traced statically. |
| [b60](source/android/defpackage/b60.java) | The queued callback sets the Gecko session priority. The true path also requests activation. A failure on one session does not prevent visiting the next. | Tested with fake sessions, including a null entry and failures. Real Gecko engine behavior remains untested. |
| [RailText](source/offline/RailText.java) | The methods b and d from RailHelperService redact text and check a package string. In b, a negative index advances to the next token. The first Java rendering omitted this branch. | Synthetic strings only. No accessibility service was run. The original token loop can fail to terminate if a token matches its replacement. These tests exclude such inputs. |

The APK, the original Java rendering and the Smali remain intact. All changes are separate recovery files. No feature was removed or disabled. The scripts use test doubles. They do not access a phone, contact a server or make a payment.

## Counts and limitations

[Declaration audit](evidence/android_counts.json) · [Offline test results](evidence/android_test.log) · [P3 testing](P3_TESTING.md)

- The DEX defines 4,381 classes with 22,688 method declarations including dependencies. All classes and 22,677 method signatures match literally after JVM translation. Kotlin Result accounts for 11 spelling changes. The translator generated eight additional helpers. All 22 method signatures in the direct app package match literally.
- Seven of the 22 declarations belong to the two compiled app classes, including their constructors. Two more have isolated string implementations. The other 13 remain reference entries. The additional b60 class is outside the app package. Signature counts cannot measure how much original code has been recovered.
- The earlier 920 ARM64-derived comparisons and 248 other offline checks belong to P1–P3. P4 adds 830 text comparisons, five fixed checks and 131 simulated trace comparisons. These are different kinds of evidence. None measures overall completion.
- The original developer comments, names lost to obfuscation and code removed before compilation cannot be inferred reliably from the APK. The entire server implementation and signing material are outside this checkpoint.

## Still open

The remaining Dart state and widget code, Flutter channel dispatch, other service methods, Gecko integration and the build configuration need further reconstruction. The P1 list of 294 Java files with decompiler markers remains open. Alternate renderings contain errors too. Treat Smali as the primary Android reference. A full Android build and device comparison are still needed before claiming feature parity.
