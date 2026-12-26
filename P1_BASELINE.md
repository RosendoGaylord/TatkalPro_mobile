# TatkalPro Mobile v1.0.25 recovery

**P1 • 27 December 2026 • Partial source recovery**

The [original release](https://github.com/RosendoGaylord/TatkalPro_mobile/releases/tag/v1.0.25) is preserved. The project now has a tested Dart subset, the Android bytecode in editable Smali, and a region index covering the compiled ARM64 image. A complete Flutter project and a build from recovered source remain open. No feature edits, licensing changes or live service tests were made.

## What is recoverable

| Layer | Direct evidence | Remaining uncertainty |
|---|---|---|
| APK | All 589 archive entries hash-checked against the original inventory | Release signing keys and the original build environment are outside this checkpoint |
| Android | 4,381 Smali files and 22,688 method declarations. All files identical after Smali → DEX → Smali with Apktool 2.12.1 | The rebuilt DEX differs in bytes. Kotlin/Java source fidelity and device parity remain open |
| App namespace | Three actual DEX classes with 22 declared methods. Fourteen Smali files define or reference this package | The fourth Java output from P0 was generated R. Obfuscated helpers also exist outside the package |
| Android reassembly | An unsigned test package retained 585 byte-identical entries. The DEX changed and three original JAR signature files are absent in this test copy | The original signed APK remains intact. This experiment reuses the compiled Flutter image |
| Flutter snapshot | A custom reader built against the matching Dart 3.14.3 SDK decoded the image twice with identical output | The SDK's snapshot format hash matched. Many library, class and function identifiers are obfuscated |
| Machine code | All 18,767 instruction table regions indexed. All 1,169,528 words in the 4,678,112-byte indexed range compared to the original bytes | Regions include app, framework and runtime code. No reliable denominator for app source recovery |
| Metadata | 4,249 class records including 630 top-level entries, 4,328 function objects at 3,764 unique entry points and 850 field records | 3,802 regions have code metadata. Only 509 of those expose a function owner through that table. These counts overlap |
| Object pool | 22,170 entries indexed. Recovered Dart constants include 7,908 strings, 599 arrays and 31 map representations | Values with unresolved nested objects keep their class IDs in the private index |
| Embedded scripts | 96 candidate strings totaling 329,241 UTF-8 bytes linked to 63 code regions. 57 parse as scripts or expressions, 39 need context or further classification | Candidates may be fragments. Parsing gives no proof of execution. The earlier 35-fragment scan was preliminary |
| Packaged extension | Three JS files and their manifest retained exactly. All three scripts passed syntax checks | Integration with the browser remains unverified |
| Dart logic | 27 routines reconstructed and individually linked to their original code ranges in [the ledger](evidence/dart_routines.tsv) | Chosen names, types and source structure are editorial. Behavior against the original app remains untested |
| Server-side logic | No server source identified in this APK | Requires an independent backup or repository |

## What the tests establish

Dart 3.14.3 reported no analyzer issues. The full checkpoint passed 115 offline checks and 8,538 value comparisons against the pool export. The public subset passed the same 115 checks and 74 comparisons for its selected constants. These are separate runs of the same tests. They cover catalog parsing (8,989 station rows and 6,176 train rows), caching, mapping defaults, text formatting, local validation and browser preference behavior.

The original ARM64 routines were not executed. Several indirect calls are inferred, especially the date parser's filter, extra train ordering and duplicate handling, and asynchronous preferences. The tests check the reconstruction against explicit expectations. The machine-code comparison checks preservation. Neither establishes full runtime parity.

JADX's 13 reported errors remain open. The 294 marked Java files contain 8 occurrences of its error marker and 513 occurrences of its undecompiled-method marker. The complete Smali layer preserves the underlying instructions for further work.

## Remaining work

1. Recover more method boundaries, resolve indirect calls and use original debug symbols or obfuscation maps if available. Keep unresolved names as recovered IDs.
2. Compare remaining script fragments with their construction sites. Preserve gaps where runtime values are missing.
3. Recover Flutter widgets, state transitions, platform channels and dependencies. Restore project configuration and build from reconstructed source.
4. Compare offline behavior with the untouched app before claiming equivalence. Obtain separate owner approval for any feature change.

The public branch contains the reviewed subset. The private checkpoint retains full dumps and the untouched input. The original P0 report is retained in [P0_BASELINE.md](P0_BASELINE.md).
