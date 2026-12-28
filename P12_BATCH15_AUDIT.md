# P12 Batch 15 | Result callbacks, polling and pending history

Base 7e2663c2b4cc55773f24257315709025063490d2. The standalone [result model](source/lib/runner_results.dart) shares the B14 RunnerEvents receiver and returns a history intent. Tests supply synthetic input only. No change to Flutter, licensing, device storage or the isolated GeckoView lab. The baseline APK was not rebuilt.

## ARM64 observations

- R16576 rejects a stale generation, inactive runner or completed success and calls R372 on the timer. Without the payment flag, stage must be at least four. The session call is intercepted. After await the generation and success checks repeat. A change to active alone does not discard the reply here. The projection strips double quotes, trims and checks ten ASCII digits before producing a SUCCESS callback. Session absence still reaches await.
- R6232 splits at the first colon. A direct SUCCESS preserves the entire suffix and accepts an empty suffix. The poll format test is absent here. The success latch at +0x4b and message latch at +0x47 are independent. The +0xb3 branch is outside this matrix.
- Other prefixes use PP[14956] for CANCELLED, PAYMENT_FAILED and TIMEOUT, with PP[14957] as default. R6233 checks attachment before R16577 and R9. R6234 stores the payment record at +0x6f and clears +0x73. The trace label shown describes these stores only. No rendered dialog was observed.
- R10612 requires attachment, matching generation, no success and a non-null +0x4f. R6235 clears that field after the notification call. PAYMENT_PENDING leaves the success latch unset. A later success can therefore reach history separately. On the detached success path cleanup and flag writes precede the null guard.
- R6235 passes settings, value and status to R6248. R16581 reads, appends and reaches R16582. The test exercises the existing SavedData codec against memory only, including pending followed by success and a duplicate success. No persistence or write race guarantee on Android.

## Verification

From source/ run `dart analyze lib test` and `dart test/p12_b15_results.dart`. Pass the private cases.json as a single argument for differential replay. All 22 standalone test scripts passed. VM and compiled executable matched the same 4,736 unique inputs, ordered effects and three receiver flags. [Log](evidence/p12_b15_tests.log).

| Entry | Inputs | Reached save boundary |
|---|---:|---:|
| R6232 direct | 3,584 | 128 |
| R10612 timeout | 512 | 32 |
| R16576 poll | 640 | 24 |

These counts describe a synthetic matrix. The 512 masks vary generation, activity, success, payment, stage, session, attachment, pending and message latch. Timer presence is correlated with mask bits. The extra 128 poll cases cross four masks, eight replies and four changes during await. Two harness errors were corrected before final replay. Mutations during await now use eligible masks, and notice interpolation uses separate storage from the input string.

Original instruction ranges were hash checked before Unicorn execution. Intercepted boundaries include Dart VM allocation and dispatch, await, strings, regular expressions, constant map lookup, R9 callback dispatch, timers, notifications, R6774, R6248, history read, list append and save. Execution stops at R16582 entry or the attachment guard on those paths. Exceptions and delayed futures are Dart-only checks. The continuation after history is unresolved. No real service or embedded script was executed.

## Fragment inventory

[26 load sites in 15 regions](evidence/p12_b15_shapes.tsv) matched the original pool offsets. Twenty-four loads immediately feed array slots with a later R87 call in the same region. The call PC is the next such static call, without proving dynamic data flow across branches. The two remaining loads in R6852 feed paired arguments immediately before R15016. The index contains no payloads. It does not establish complete scripts or desktop parity.
