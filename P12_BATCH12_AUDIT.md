# TatkalPro Mobile v1.0.25 — P12 Batch 12 Exit, Cleanup & Transport Audit

**28 December 2026 · Base commit: `18f4a73e26c97d540815cc371e0e1471487e2537` · Kit: `TatkalPro_P12_B12_Runner_Gecko-y77pbh.zip` (5/5 `SHA256SUMS` OK)**

[P12-B11 audit](P12_BATCH11_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [Source Dart log](evidence/p12_b12_source_dart.log) · [VM log](evidence/p12_b12_verify_vm.log) · [Exe log](evidence/p12_b12_verify_exe.log) · [Flutter log](evidence/p12_b12_flutter_test.log)

---

## 1. Original ARM64 Verification (`probe.py` & `verify.dart`)

- **`probe.py` (Unicorn `2.1.4`)**: reproduced against the preserved private recovery workspace (`backup/p12-batch11` verified at `6b56f28b2255ceb6c0aec10f6c8556022c5569f6`).
  - `cases.json` SHA-256: **`825e4b3665545e7245afb023d9517aee4d0b7b8f1145830e6fc35be4df359d13`** (**byte-identical** to `kit12g/cases.json`).
  - **`144` unique cases** (counted once across VM and compiled exe): **`10` exit**, **`22` cleanup**, **`112` transport** (`70` forwarded, `42` suppressed).
- **`verify.dart` (`dart-3.14.3` analyze `No issues found!`, VM & compiled exe)**: **`PASS 10 exit, 22 cleanup, 112 transport (70 forwarded, 42 suppressed)`**.
- **Modeled boundaries**: `R6747`, async machinery (`R18608`/`R18610`/`0x66ff20`), `R6870` (composed separately in Dart via B10 `stopProjection`), indirect zero comparison in `R349`, `R342`/`R334`, method equality (`R13099`), map allocation/writes (`R48`/`R14644`/`R14048`), boxing (`R18737`), and `R14440` channel dispatch. No native rendering or live transport is proven.

---

## 2. Independent ARM64 Disassembly Findings

### `R6869` → `R16800` → `R6872` / `R6870` (`10` exit cases)

- **`R6869`** (`0x3c2390..0x3c23c8`, `56` B): loads `obj` from context `[x0, #0x1f]` and invokes `R16800` (`0x6381b8`).
- **`R16800`** (`0x6381b8..0x638270`, `184` B):
  - Captures `obj` into a 1-slot context (`R18732`, `0x6381dc`).
  - Checks `obj+0x0f == null` (`0x638208..0x63820c`) → **`R18647` guard (`0x63826c`)** without invoking `R6747` or consuming answers.
  - Allocates closure `PP[14974]` → **`R6872`** (`closure_refs.tsv`: `source=16800`, `pc=0x638218`, `pool_id=14974`, `target=6872`, `owner_cid=3076`).
  - Invokes **`R6747`** (`provider`, `closure6872`, `PP[1527]`) at `0x638238`, awaits via `R18610` (`0x638244`).
  - **`0x638248..0x638258`**: compares strictly by identity against canonical **`true`** (`x22+0x20`); only `true` enters `R6870` (`0x3c23c8`). `false`, `null`, `1`, and other objects return cleanly without stopping.
- **`R6872`** (`0x3c26cc..0x3c28b0`, `484` B) static corroborating strings (no guessed dialog class name):
  - `PP[14975]` (`0x3c272c`): `'The payment has started. If you stop now, check IRCTC → My Transactions for the ticket.'`
  - `PP[14976]` (`0x3c2738`): `'The agent stops and the page stays open.'`
  - BLs: `R18732`, `R16108`, `R16296`, `R18736`, `R5835`, `R16308`, `R18758`, `R18731`, `R16774`, `R18639`.

### `R372` → `R349` / `R342` / `R334` (`22` cleanup cases) & Additive B11 Clarification

- **`R372`** (`0x227dc8`, `0x227e00..0x227e44`): clears `obj+0x07 = null` **first**, even on rejected classes. All immediate Smis use dispatch CID **`0x3d` (`61`)** (`0x227dd4`).
- Eligible CIDs `61`/`62` only: lazy-inits `[x26+0x78]+0x668` if sentinel, calls **`R349`** (`0x22686c..0x2268c4`, `88` B — dispatches indirect zero compare on `[x21, cid, lsl #3]`), saves `R349`'s result at `[x29, #-8]`, calls **`R342` unconditionally**, then **reloads `R349`'s saved result** (`0x227e3c: ldur x0, [x29, #-8]`) and invokes **`R334` only when `R349` returned `true`** (`0x227e40: tbnz w0, #4, #0x227e48`).
- **Additive B11 clarification**: B11 `source/lib/runner_lifecycle.dart` (`cleanupTrace`) already agreed behaviorally (`334` gated on `r349`, not `R342`). However, B11 used `heapCid == null` to represent Smi and did not explicitly simulate `R342` returning `!r349`. B12 `CleanupTrace` represents Smi explicitly as dispatch CID `61` and deliberately returns `!cmp` from `call342`. B11 source and fixtures are preserved unchanged.

### `R16319` Entry → `R14440` (`112` transport cases: `70` forwarded, `42` suppressed)

- Verified `0x61c67c..0x61c798`:
  - Disposed check (`+0x1b`): compares `method` against canonical `PP[10283]` (`'dispose'`) via `R13099`; returns `null` when disposed and `method != 'dispose'`.
  - Allocates map (`R48`), performs signed 31-bit Smi check (`[-1073741824, 1073741823]`, `0x61c72c..0x61c734`) boxing via `R18737` outside that range.
  - Writes **`'sid'`** (`R14644`, `PP[10284]`) **before** `addAll(extra)` (`R14048`, `0x61c768`), then dispatches to `R14440` (`PP[10285]` channel).
  - Exact match with `source/lib/gecko_bridge.dart` `GeckoSessionClient.call`.

---

## 3. Integrated Offline Source & Extended Verification (Dart-Only Additions Marked)

- Added [runner_exit.dart](source/lib/runner_exit.dart) and [p12_b12_exit.dart](source/test/p12_b12_exit.dart) (offline review model only; no runtime wiring).
- **`44` standalone synthetic checks** (publicly runnable without private `cases.json`):
  - `exitTrace`: delayed `true`/`false`/`null`/`1`/`Object()`, null-target guard (no request/stop), repeated independent calls.
  - `CleanupTrace`: `+7` cleared first on `60`/`61`/`62`/`63`, Smi CID `61`, `R342` returning `!compareZero`.
  - `transportTrace`: 31-bit signed Smi boundaries (`-1073741825`, `-1073741824`, `1073741823`, `1073741824`), disposed suppression vs raw `'dispose'`.
  - **Dart-only `GeckoSessionClient` checks**: delayed `true`/`false`/`null` replies, repeated independent calls, disposed `peerA` vs healthy `peerB` (`sid 201`/`202`), raw `client.dispose()` passthrough vs `GeckoBrowserSession.dispose()` single-dispose guard, and **synthetic `extra.sid` collision (`{'sid': 9999, 'mode': ''}`)** confirming `addAll(extra)` overwrite order matches `R14644` → `R14048`.
- **Optional private replay (`work/p12_b12/evidence/cases.json`)**: `10` exit, `22` cleanup, `112` transport (`70` forwarded, `42` suppressed).

---

## 4. Regressions, Baseline APK & Device Status

- **`source/` (`dart-3.14.3`, [p12_b12_source_dart.log](evidence/p12_b12_source_dart.log))**: `analyze lib test` **`No issues found!`**; all 18 prior suites (P1–P9 + B5–B11) + **`p12_b12_exit.dart` (`44` synthetic + `10`/`22`/`112` replay)** **PASS**.
- **`flutter_app/` (`Flutter 3.50.0`)**: `flutter analyze --no-fatal-infos`: **`0` errors, `0` warnings, `32` `info` notices**; `flutter test -r expanded` ([p12_b12_flutter_test.log](evidence/p12_b12_flutter_test.log)): **`68/68` All tests passed!**
- **Baseline 3-ABI debug APK (unchanged, verified without rebuild)**: **`187,389,777` bytes**, SHA-256 **`dca9c24628a0241d6044fea7d8f68c862d86d7855f10c2c5bb9b875f7106a824`**, ABIs `arm64-v8a`/`armeabi-v7a`/`x86_64`, bundled `stations.txt` (`8,989`, `3b160700...`) & `trains.txt` (`6,176`, `21487341...`).
- **GeckoView labs (`p12_b6_lab`, `p12_b7_lab`)**: preserved untouched; `adb devices` empty — runtime visual A/B and detach verification remain **pending**.

## 5. Remaining Limitations

- Original widget/dialog class name for `R6872`, `R6747`, and cleanup helpers `R372`/`R349`/`R342`/`R334` remain conservatively unnamed.
- `R16800`, `R372`, and `R16319` probes intercept async/channel/comparison/map/allocation boundaries; no live transport, script execution, or Android runtime rendering is proven.
- Licensing integration, UI polishing, Batch 3 rounding (`Thread+0x7c8`), Batch 4 dynamic equality (`0x51b49c`), and Batch 6/7 device-pending GeckoView tests remain deferred/unchanged.
- P12 Batch 13 has **not** been started.
