# TatkalPro Mobile v1.0.25 recovery

**P3 · 27 December 2026 · Partial source recovery**

[Source files](source/lib/) · [Verification](RECOVERY_TESTING.md) · [P2 baseline](P2_BASELINE.md) · [Original release](https://github.com/RosendoGaylord/TatkalPro_mobile/releases/tag/v1.0.25)

There are now **81 reconstructed Dart routines** linked to distinct ARM64 regions. P3 adds 19 to the previous 62. Eight further fragments are tracked separately. The source subset compiles as a local Dart test executable. There is no complete Flutter build yet.

The APK, original release and main branch are unchanged. No feature was removed or disabled in the original app. All inputs in the new tests are synthetic. The recovery code never connects to a service or reads phone data.

## New source

| Area | What the binary supports | Limits |
|---|---|---|
| [Settings](source/lib/settings.dart) | The local settings object has 23 serialized keys. Each field load was paired with a decoder store and checked against its class layout. | Several original identifiers remain obfuscated. The short keys are retained. Do not put real account or payment data in fixtures. |
| Settings conversions | Five legacy station aliases, provider selection, mode defaults and numeric conversion. The decoder uses IRCTC for bv even if the supplied value differs. The sd default is 10 with bounds of −60 and 59. | These are the observed release rules. The exact historical variable names remain unknown. |
| Passenger edits and train cache | Passenger name and age checks, a six-passenger append limit, index replacement and a 200-row saved list of extra trains. | Three passenger operations are partial. They omit Flutter form controls and notifications. The cache uses an injected test store. |
| [Local rail data](source/lib/rail_data.dart) | Train run, stop, instance and delay parsing, PNR and passenger field selection, date parsing and display, status label priority. | These functions accept decoded data. They have no transport layer. CNF is the original display fallback for unknown strings and cannot validate a ticket. |
| Settings replay | Read order, legacy migration, notification order and save behavior reproduced in a separate memory map. | Four storage fragments use simulated reads and writes. Native storage, device exceptions and asynchronous scheduling remain unverified. |
| Time display | The time substring is extracted from the input and formatted using the release pattern. | R07817 is a fragment. Execution stops before its widget construction. |

[New ledger](evidence/p3_routines.tsv) · [23 field offsets](evidence/settings_layout.tsv) · [P2 ledger](evidence/p2_routines.tsv) · [P1 ledger](evidence/dart_routines.tsv)

## Evidence

- P3 reached 3,767 instruction addresses in 28 ranges, including 18 of the 19 new routines. The count also includes helper, previous and partial ranges. The extra-train write routine R17496 has static and Dart test evidence only.
- The 486 P3 comparisons and 50 additional local checks passed in the Dart VM and a compiled Linux test executable. P1 and P2 checks passed again. Across the three phases there are 920 ARM64-derived comparisons and 248 other offline checks. Running a second build does not increase the count.
- The emulator uses real release instruction bytes and models external calls. Successful comparisons support the exercised paths only. See [test boundaries](RECOVERY_TESTING.md).
- The full archive retains the compiled image, raw indexes, P1/P2 source and previous findings. All 8,175 P2 manifest entries were verified before P3. The public branch carries the reviewed source, synthetic fixtures and evidence summaries.

## Remaining work and recoverability

The number of original app methods is still unknown. Reporting a completion percentage from the 18,767 regions would mix app, Flutter and VM code. The release is obfuscated and cannot establish original comments, names or discarded source. Server implementation and original signing material were not recovered here.

Next priorities are the remaining application state and widget construction, Flutter platform channels, the original dependency configuration, and an offline Android build comparison. The previous 13 JADX errors and unresolved script fragments are still tracked in the baseline. No decision to remove or change a feature has been made.
