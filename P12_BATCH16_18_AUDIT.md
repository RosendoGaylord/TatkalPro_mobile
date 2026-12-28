# P12 B16–18 | Runner start, timing, browser events and completion

The [standalone start test](source/test/p12_b18_start.dart) uses a local Gecko registry, a synthetic planner, a virtual clock and fake responses. It exercises decline, detach during confirmation, start, four page markers, a payment failure notice, resume, polling, successful completion and disposal. No IRCTC, bank, payment app, account data or real transaction was involved. The normal Flutter app, its package and its licensing remain unchanged.

## B16 | Completion

[RunnerCompletion](source/lib/runner_completion.dart) continues after the history handoff at R6235. The original code calls R16581 without waiting for the save to complete. Six synthetic statuses crossed with 128 masks exercise 768 traces. R6257 was run as the closure target of a modeled R9. Status-dependent message selection is distinct from the failure notice in R6232. Only success sets stage six and calls R16580. R16580 references the heavy impact label. No vibration is produced in the model. R372 may receive +0x6b and R16579 requests empty frame mode when a session exists. The closure clears active and +0x6f while storing the result at +0x8b and status at +0x8f. R588 receives false. A detached receiver can hit the earlier guard after flag changes. The Dart test delays the frame response to check synchronous writes.

[Source commit](https://github.com/RosendoGaylord/TatkalPro_mobile/commit/fad726c7d9f4937306517a500f19209a26be6555) · [CI](https://github.com/RosendoGaylord/TatkalPro_mobile/actions/runs/52352996802) · [Dart log](evidence/p12_b16_tests.log). 23 standalone suites passed. The isolated ARM64 debug lab built at 280,096,689 bytes. The original libxul digest matched. The 68 Flutter regression tests and two synthetic lab widget tests passed.

## B17 | Timing and message delivery

[RunnerClock](source/lib/runner_clock.dart) uses [virtual time](source/lib/fixture_clock.dart). R6867 resets observed fields and increments generation. The projection excludes the contents of R196 and time object construction. R6231 cancels prior +0x57 and +0x7b handles when present and arms the +0x57 periodic callback. R10611 compares the identity of PP[2181], decoded as resumed, then checks pending, active and success. R6944 clears the attached notice and resets +0x47. The model records the old/new selection by ID and never runs R16792 payloads. The prior +0x53 timer is cancelled before replacement. The terminal timer call R332 received 2,000 ms repeating and 240,000 ms one-shot respectively. Synthetic handles and a default zone were supplied. No wall clock waits.

R9220 installs PP[15164] under PP[15165] PnrBridge. R9287 checks active before passing the current generation and message field to R6232. The B15 direct callback accepts an explicitly supplied generation. It does not by itself represent this receiver gate. Tests cover a foreign session, disposal, duplicate messages and stale epochs. 783 instruction projections plus eight callback gates matched. Timer delivery and transport are modeled. The lab exposes fixed synthetic choices only after the local payment page marker.

[Source commit](https://github.com/RosendoGaylord/TatkalPro_mobile/commit/380c1f4f465a4abc4d5d9b35389b304f275d5aa8) · [CI](https://github.com/RosendoGaylord/TatkalPro_mobile/actions/runs/52353971236) · [Dart log](evidence/p12_b17_tests.log). 24 standalone suites passed. The isolated lab built at 280,104,161 bytes and passed ARM64, DEX and libxul checks. Both Flutter suites passed again. CI has no artifact publication step.

## B18 | Entry and time calculation

[RunnerStart](source/lib/runner_start.dart) joins the entry decision to the B17 model. R5841 uses the default argument. R8982 consumes a cached flag even when active or detached. R16317 checks the validation result and, on the default path, the identity of the confirmation reply and continued attachment. Auto scheduling requires strict time ordering. R6263 conditionally stores an absolute millisecond value with signed floor conversion.

| Probe | Cases | Boundaries |
|---|---:|---|
| R5841 and R8982 through R16317 | 4,160 | Mocked validation, confirmation, async return and plan. Stop at schedule, guard, return or the +0x93 write |
| R6263 | 42 | Synthetic times including negative epochs and equality |
| R6760 prefix | 128 | Presence masks only. Stop before payment validation |
| R6306 | 686 | Synthetic opening timestamp, normalized type and class, mocked calendar and text helpers |
| R6312 | 144 | Synthetic civil dates including leap day, year and month boundaries, modeled date construction and comparisons |

R6306 clamps the delay to −60 through 59 seconds. Its login instant is 120 seconds before the opening, independent of that delay. The nine class tokens come from PP[11824]. R6312 uses the internal quota argument and case-sensitive membership at this boundary. The fixture uses UTC solely for reproducible date arithmetic. These observations describe the archived v1.0.25 binary. They are not current railway rules. The original opening calculation and the entry decision are checked separately. R6310 normalization, device timezone, the rest of R6760, scheduling service, real confirmation UI, real browser rendering and backend flows remain outside the comparison.

[Standalone log](evidence/p12_b18_tests.log). Run from source/ with Dart 3.14.3. Run each test without arguments for public synthetic checks or supply its corresponding private cases.json for replay. VM and compiled native runs share fixtures and count once. The start model is standalone. It is not in either previously built APK.

```bash
dart analyze lib test
dart test/p12_b16_completion.dart
dart test/p12_b17_clock.dart
dart test/p12_b18_start.dart
```

Private checkpoints are cumulative Git overlays, with the B13 split archive retained. Restore sequentially through B18. No on-device rendering, background timing, real transaction, release publication or end-to-end parity is claimed.
