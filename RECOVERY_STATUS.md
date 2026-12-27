# TatkalPro Mobile v1.0.25 recovery

**P5 · 27 December 2026 · Partial source recovery**

[New Dart source](source/lib/platform_replay.dart) · [Android handlers](source/android/com/jpttechnologies/tatkalpro/ChannelHandlers.java) · [Verification](RECOVERY_TESTING.md) · [P4 report](P4_BASELINE.md) · [P3 report](P3_BASELINE.md)

The recovery now contains **90 reconstructed Dart routines and nine separate fragments**. P5 adds nine routines and a screen-state fragment. The Android work adds one rail dispatcher and two branches extracted from another method. The remaining Flutter screens, state, plugins and build configuration still prevent a full source build. The original APK, release and main branch remain unchanged. No original feature has been removed or disabled.

## What the release does

| Area | Recovered behavior | Remaining limits |
|---|---|---|
| Train running data | The request carries the train number followed by the start date. A nonempty STNS list selects the existing TrainRun decoder. Otherwise a trimmed alert is preferred over the generated error. | The offline replay injects replies. Live service behavior and timing have not been tested. |
| Train instances | The app filters non-map entries from vInstanceList. A list, even an empty one, takes precedence over an alert. Without a list, a nonempty alert becomes an error. | No schedule or external train data is included. |
| PNR | A blank reply, a decoded non-map and an error with no passenger list follow distinct paths. An error message alone does not block decoding when passengerList is non-null. | Invalid JSON and all possible exception types have not been verified for PNR. Use synthetic records only. |
| Image save and share | The Android branch defaults to TatkalPro_QR.png and share. A save request below API 29 uses the share handler. API 29 and later use Pictures/TatkalPro. Null image, URI and stream have separate errors. | Tested with fake Android storage and in-memory byte arrays. No device gallery was touched. |
| Screen state | The Dart flag is true when the first observed field is non-null, otherwise it follows the second field. Android adds or clears flag 128 and replies true in both cases. | The enclosing widget and callback are unresolved. This is counted as a fragment. |
| Other messages | The local Dart replay records the outgoing payment completion, launch and installation messages and reconstructs return handling. | No payments, device actions, package installation or external requests occur during tests. |

## Evidence

- [Channel inventory](evidence/p5_channels.tsv) identifies five channel objects plus a separate GeckoView registration. The native handler names are obfuscated. A reference in the inventory does not imply a completed implementation.
- [Routine ledger](evidence/p5_routines.tsv) links each addition to a byte range and hash. [P5 probe results](evidence/p5_probes.json) cover 991 distinct instruction addresses in the ten new ranges and 2,664 across all 17 exercised ranges. The latter includes older decoding routines and a list helper.
- The Dart replay matched **378 request and result pairs**. The Java comparison matched **142 traces**. A third pass fed **334 of those Dart requests** to the corresponding Java handlers and matched both traces. These 334 cases overlap the earlier tests.
- [Java diagnostics](evidence/p5_java.json) cover 3,689 Java paths from each of two secondary decompilers. Both produced files for all 294 previously flagged paths. On 92 paths both tools still report selected warning or failure markers. The other 202 require manual review too. Files may combine several classes or omit code.
- P1–P5 now cover 1,298 ARM64-derived comparisons and 248 other Dart checks. P4 and P5 also tested selected JVM behavior. These counts describe the tests, not overall source completeness.

## Outstanding work

The original Dart names, comments and eliminated source cannot be recovered reliably from the obfuscated release. The 18,767 indexed regions mix app and framework code. There is no defensible percentage for total recovery. The private archive retains the original APK, Smali and unedited Java alternatives. Server source and the original signing key are outside this recovery.

The next work is tracing the remaining state transitions into widgets, connecting platform-view lifecycle callbacks, and verifying the Flutter dependency configuration. An Android build from the recovered source and a device comparison remain necessary.
