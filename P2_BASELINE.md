# TatkalPro Mobile v1.0.25 recovery

**P2 · 27 December 2026 · Partial source recovery**

[Original APK release](https://github.com/RosendoGaylord/TatkalPro_mobile/releases/tag/v1.0.25) · [Offline tests](RECOVERY_TESTING.md) · [P1 baseline](P1_BASELINE.md) · [P0 baseline](P0_BASELINE.md)

**62 Dart routines reconstructed so far.** P2 adds 35 routines to the previous 27. Each has a distinct ARM64 region, a hash and a source alias. An offline Dart executable built successfully. Building a complete Android app from source still requires the remaining Flutter code, platform integration and project configuration.

The recovery branch adds files and documentation. The original APK, main branch and release were left intact. No features were removed, disabled or replaced in the app. No phone storage, transactions, backend requests, licensing changes or runtime app tests were involved.

## What was recovered

| Area | Result | Confidence and gaps |
|---|---|---|
| [Android baseline](P1_BASELINE.md) | The checkpoint retains the 589 original APK entries, all 4,381 Smali files, the previous Java output and the compiled Flutter image. All 18,767 ARM64 regions were rechecked against the APK. | The earlier Smali round trip matched. DEX bytes differed. The 13 reported JADX errors remain open. |
| [P1 Dart](evidence/dart_routines.tsv) | 27 routines for catalog loading, formatting, validation, label mapping and browser preferences. P2 adds ARM64 comparisons for 12 of these. | See the previous baseline for inferred behavior. |
| [P2 Dart](source/lib/local_models.dart) | 35 new routines for local passenger data, history, seat boards, calendar formatting, cached balances, recents and browser preferences. | 18 have bounded ARM64 comparisons. The remaining 17 have static evidence and Dart tests. [All P2 ranges](evidence/p2_routines.tsv) |
| [Model fields](evidence/model_fields.tsv) | All 38 storage fields across five identified classes accounted for. The two passenger formats produce 40 serialized key positions in total across the six encoders. | Field sizes and offsets agree with the snapshot layouts. Source names are descriptive aliases. |
| [Snapshot](evidence/graph_counts.json) | 61,477 IDs, including 53,404 heap objects and 8,073 immediate integers. All 143,376 object references in the exported slots resolve. All 7,908 previously decoded strings agree. | 4,249 class layouts, 4,328 function records with parameter counts and 850 field records include Dart and Flutter internals. Parameter counts may include implicit arguments. |
| Numeric data | Repeated reads matched 7,670 unboxed 32-bit words in 2,295 objects. Of 451 immediate pool words, 431 repeated exactly. Only IDs are retained for the 20 that varied. | Calendar constants include one and sixty days plus a nine-entry class set. These describe this APK version. |
| [Calls](evidence/calls.json) | 47,943 dispatch slots map into 5,392 regions. Recovered offsets at 8,166 dispatch sites, 3,665 function loads and 9,969 possible object allocation sites. | A runtime receiver is needed to identify the actual destination. Loading a function does not establish execution. |
| Embedded scripts | The P1 archive preserves 96 candidate fragments, three packaged extension scripts and their manifest. | Fragment boundaries and runtime assembly remain incomplete. |

## Specific behavior retained

- Passenger data has a two-field history form and a five-field full form. Defaults include age 25. History defaults to FAILED and retains extra fields inside passenger records.
- A nonempty PNR clears the failure reason when creating a history entry. The local success path checks for an existing PNR. The cancellation path updates all matching rows, or appends a minimal entry if none matches. Tests use synthetic records only.
- The seat board timestamp stays nullable and supports pre-epoch values. The cache model retains both preference formats, the selected key, the seat class and the observed version check. R17533 contains a cache reset when the marker differs from 1. Only a temporary in-memory store was used to test this path. The checkpoint does not connect it to Android.
- The reconstructed preferences interface and injected clock support offline testing. Native preference failures, asynchronous races, cache tie ordering, malformed input, and UI updates need comparison with an original device run.

## Verification and limits

[434 comparisons](source/test/fixtures/arm64.json) passed for synthetic cases derived from **30 regions** using isolated ARM64 emulation. The emulator reached 3,282 distinct instruction addresses. It modeled runtime services including allocation, collection operations, selected string calls and clock access. See the [probe log](evidence/arm64_probes.json) and [testing notes](RECOVERY_TESTING.md). The original application was never launched.

The same 434 comparisons and 83 additional checks passed in the Dart VM and as a compiled Linux executable. The 115 earlier checks passed again. The archive compared 8,538 pool values and the public subset compared 74. Repeated runs are counted once.

## Can the entire project be recovered?

Exact original source recovery remains uncertain. The inspected repository has main and this recovery branch. Its Actions artifact list was empty at this check. The release contains obfuscated AOT code. Original comments, project paths, unused code, source names, signing material, and server implementation cannot be inferred reliably from it. A source backup, older checkout, build workspace, debug symbols or the matching obfuscation map could substantially improve the result. A server backup would need separate verification.

No defensible overall percentage is available. The 18,767 regions mix application, framework and runtime code. The 62 tracked reconstructions are a count of identified routines. A complete Flutter build and end-to-end equivalence are still unverified.

### Remaining work

1. Trace remaining app-owned state and widget methods using the receiver, allocation and closure indexes. Keep unresolved IDs.
2. Recover platform channels, dependency versions and Flutter build configuration. Keep the compiled baseline for comparisons.
3. Compare local data and UI flows against a separate offline test installation. Review any proposed feature changes with the owner first.
