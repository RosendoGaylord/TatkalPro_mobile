# P12 Batch 14 | Runner and GeckoView event recovery

Base source commit `1f88f912d0d7a6ca5547fe49c501164031b36cc9`. This batch adds a standalone Dart replay, a separately staged native lab and an evidence index. The main Flutter app and signing configuration are unchanged. No live browser session, login, booking, payment or extension execution.

## What can run here

From source/ run `dart test/p12_b14_events.dart`. The public test exercises synthetic input through the existing Gecko registry, wrong session and wrong channel rejection, page events, wait/open, duplicate retries, delayed stop confirmation, navigation after stop and repeated disposal. The additional fixture path takes one private JSON file. The synthetic sequence exercises the components together. The original binary tests are bounded projections per routine. Calls recorded by number are boundaries, not completed operations.

## PC comparison and Android evidence

The Windows Python implementation was inspected with AST parsing only. Its control flow is a reference. Its source and data were not copied into this repository. PC orchestration and the mobile callback protocol differ. In particular the four exact SIGNAL literals from R9294 were absent from the inspected Python module.

| PC observation | Android observation | Limit |
|---|---|---|
| Session readiness and recovery precede the journey | R9220 registers PP15162 → R9294 with PP11061 StatusBridge. A login success advances to 1 and selects R16783 for NEW or R16790 otherwise. | Does not establish login or session recovery parity. |
| Both site variants wait for the opening | R9295 cleans up the old timer before testing the target, invokes R9297 immediately before scheduling, and stores a new handle. A negative R6281 result takes the opening path. Zero still displays waiting text. | Clock, formatting, scheduling and units modeled. No wall clock waiting. |
| Train list precedes the passenger and review pages | R9223/R9224 set +0x1b, R9221/R8885 clear it. R9222 tests passenger, review, payment alternatives, then train list in that order. R6802 and R6803 update +0x5f only when attached and current < candidate < 7. | R6784 and two opaque actions intercepted. ASCII fixture scope. |
| Payment precedes result and local history | Payment-related URL markers give stage 5. QR and UPI inputs terminate at recorded call boundaries. | No implication of success, transaction or history write. |

The progress check is independent of a stop/reset. The separately recovered R6871 transition can explicitly reset the stage to -1. Stage 5 never sets the stop prompt's payment flag in this model.

## Original ARM64 evidence

- The APK SHA-256 was checked before reading the library. All 111 prior ZGg-indexed ranges (22,316 bytes, 7 shared across libraries) matched the P1 hashes. See [range inventory](evidence/p12_b14_regions.tsv). The inventory includes internal direct and closure edges. It is not a completion percentage. Several directly reached routines, including R6802 and R16791, lie outside this pool-based set.
- 160 R9294 cases include inactive runner, detached guard, separate prefix and exact comparisons, OLD/NEW, retry and timers. 140 R6802 cases include rejected and repeated stages. 24 R9297 tick cases cover expiry and detachment. 12 R9298 cases cover stale generations and duplicate suppression through the R6837 boundary.
- 88 page cases include mixed-case input and competing substrings. The probe enters R9221 or R9223 and runs the captured closures and R9 on original bytes. CID 95 dispatch slots 97 and 95 target R14825 and R14827. The final substring lookup is modeled with ASCII byte search. The text and path fixtures have no real user data.
- 40 additional cases independently enter R16783, R16790 and R16791. The per-route bits are +0xa3, +0x2b and +0x2f. In the first two paths, replacing or stopping the runner during the modeled await prevents continuation. R16791 is bounded at R6854. ContinuationGates is tested separately from event dispatch.
- 464 total projections, counted once across Dart VM and native Linux executable. Dynamic comparison, allocation, timer, map, framework notification, future, navigation, script and channel boundaries are modeled or intercepted. No complete Android VM execution. See [test log](evidence/p12_b14_tests.log).

## Native integration status

[labs/runner14](labs/runner14/README.md) adds an isolated ARM64 lab for the existing platform-view adapter. It uses four built-in local documents only. No raw APK assets, WebExtension, production credentials, opaque runner payloads or server calls. [CI run 52269124338](https://github.com/RosendoGaylord/TatkalPro_mobile/actions/runs/52269124338) passed 68/68 baseline Flutter tests and built the isolated ARM64 lab. Device rendering is pending. The SDK executable path was corrected after the first job failed. Commit 03cc9aecfb4adc3ae8436edab6615524b8719d2d produced a 280,088,813-byte debug APK. The job verified the archive, ARM64-only native payload, RunnerLabActivity DEX marker and original libxul.so SHA-256 7eebe4029331905c919c14913b1f68122bcac12357591935400cdd1abff809e0. No APK upload step. The 68 tests exercise flutter_app, not native GeckoView. Real callbacks, rendering and process lifecycle remain unverified.

## Embedded text inventory

A private static pass identified 75 candidate script strings of at least 300 characters, occupying 326,672 bytes after UTF-8 export. Each matched the snapshot graph and an exact byte occurrence in the original ARM64 ELF. The index has 59 referencing regions and 2,043 call and pool records. Syntax-only parsing classified 48 as programs, 1 as a wrapped function body and 26 as incomplete or unparsed fragments. All seven strings with the four runner signal markers fell in the fragment group. No extracted code was run. PC comparisons use lexical overlap for triage only. Neither parser acceptance nor overlap establishes behavioral parity.

## Remaining recovery

R6784 continuation, R6837, R6854, script and WebExtension behavior, full results and history writing, RailHelperService, device persistence and original mobile visual parity are unresolved. Licensing remains unchanged. Preserve all earlier caveats. No original-source or full functional parity claim.
