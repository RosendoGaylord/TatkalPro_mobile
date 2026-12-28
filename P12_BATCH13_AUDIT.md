# TatkalPro Mobile v1.0.25 — P12 Batch 13 Stop Prompt & Browser Controls Audit

**28 December 2026 · Base commit: `4aed342469455dfd4217606ce3f43e3c134cc5b7` · Kit: `TatkalPro_P12_B13_Runner_Gecko-dku1m9.zip` (5/5 `SHA256SUMS` OK)**

[P12-B12 audit](P12_BATCH12_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [Source Dart log](evidence/p12_b13_source_dart.log) · [VM log](evidence/p12_b13_verify_vm.log) · [Exe log](evidence/p12_b13_verify_exe.log) · [Flutter log](evidence/p12_b13_flutter_test.log)

---

## 1. Original ARM64 Verification (`probe.py` & `verify.dart`)

- **`probe.py` (Unicorn `2.1.4`)**: reproduced against the preserved private recovery workspace (`backup/p12-batch12` verified at `ac099acff21bd281946d016f37f26a37ab909670`).
  - `cases.json` SHA-256: **`0876a737569ab670a7e8a6bd0250cfcacd6645bf8450b470fda2c499e2757e1b`** (**byte-identical** to `kit13/cases.json`).
  - **`34` unique cases** (counted once across VM and native exe): **`4` button paths** and **`30` browser controls** (`12` channel entries across `reload` and `goBack`).
- **`verify.dart` (`dart-3.14.3` analyze `No issues found!`, VM & compiled exe)**: **`PASS 4 button paths and 30 browser controls including 12 channel entries`**.
- **Modeled boundaries**: `R6759`, `R5835`, allocations, closure construction, fallback helper entries (`R6876`/`R6879`), suppressed async return (`0x61c6f4`), channel entry (`R14440`), async scheduler, UI pop, and Android rendering. B12 async confirmation composition (`exitTrace`) is Dart-only. No exact widget or dialog class names are assumed.

---

## 2. Independent Verification of Both Paths

### `R6872` Stop Prompt, `R6874` / `R6873` Callbacks & `receiver+0x43` Writers

- **`R6872`** (`0x3c26cc..0x3c28b0`, `484` B):
  - Reads **`receiver+0x43`** (`obj+67`) at construction via captured context (`0x3c271c: ldur w0, [x2, #0x43]`).
  - Messages: `PP[14975]` (`0x3c272c`, offset `0x1d408`) = `'The payment has started. If you stop now, check IRCTC → My Transactions for the ticket.'`; `PP[14976]` (`0x3c2738`, offset `0x1d410`) = `'The agent stops and the page stays open.'`.
  - Labels resolved in `graph.tsv` via **field `12` on `CID 2351`**:
    - `PP[14981]` (`0x1d438`, `O[43097]`, `S[382]`): **`'Stop the booking?'`**
    - `PP[14978]` (`0x1d420`, `O[43098]`, `S[7270]`): **`'Keep going'`** (index `0`, `left+11 = c1`) → closure **`PP[14977]`** → **`R6874`** (`0x3c290c..0x3c2968`, `92` B, passes canonical `false` `x22+0x30` into `R6759`, returns `null`).
    - `PP[11392]` (`0x16410`, `O[43099]`, `S[11261]`): **`'Stop'`** (index `1`, `right+11 = c2`) → closure **`PP[14980]`** → **`R6873`** (`0x3c28b0..0x3c290c`, `92` B, passes canonical `true` `x22+0x20` into `R6759`, returns `null`).
- **Direct writers to `#0x43` in runner code (`R6865..R6955`)** — flagged conservatively without equating `#0x43` to a status enum (`cid 3801`):
  - **`R6867`** @ `0x3c2274`: `stur w0, [x3, #0x43]` (same runner receiver field layout: `0x1f`, `0x23`, `0x27`, `0x33`, `0x9f`, `0xbf`, `0xb3`).
  - **`R6871`** @ `0x3c269c`: `stur w3, [x1, #0x43]` (`false`, `x22+0x30` — verified runner reset path).
  - **`R6941`** @ `0x3c78f8`: `stur w1, [x3, #0x43]` (same runner receiver field layout: `0x23`, `0x27`, `0x33`, `0x5f`, `0x9f`).
  - **`R6946`** @ `0x3c8a10`: `stur w1, [x0, #0x43]` (**uncertain receiver identity** — writes stack-loaded values to `0x23`/`0x27`/`0x2f`/`0x3f`/`0x43`/`0x47`).
  - Additional `#0x43` writes in `R6784`, `R6785`, `R6806`, and `R6974`–`R6989` are outside the `R6871` reset layout and not attributed to the runner receiver without corroboration.

### `R6875 -> R16801` (`reload`) & `R6878 -> R16803` (`goBack`)

- Verified `R16801` (`0x638270..0x6382e4`, `116` B) and `R16803` (`0x638404..0x638478`, `116` B):
  - Check `session+0x1f` (`fallback`) **before** calling `R16319` (`reload` `PP[14985]` / `goBack` `PP[14989]`), so fallback takes priority **even when the raw client's `disposed` bit (`+0x1b`) is set**.
  - Absent session (`obj+0x13 == null`) returns `null`.
  - Non-fallback disposed session suppresses at `R16319` (`eqDispose -> suppressed` at `0x61c6f4`).
  - Active session boxes `sid` outside 31-bit signed Smi (`[-1073741824, 1073741823]`) and enters `R14440` with `[mapping, method, PP[10285], null]`.
  - Raw `client.disposed` bit is explicitly distinct from controller-level `session.dispose()` removal.

---

## 3. Integrated Offline Source & Extended Verification

- Added [runner_prompt.dart](source/lib/runner_prompt.dart) and [p12_b13_prompt.dart](source/test/p12_b13_prompt.dart) (offline review model only; existing codecs, controller, B12 exit model, app, and labs untouched).
- **`11` standalone synthetic checks** (publicly runnable without private `cases.json`):
  - Exact title/actions/messages (`flag43` `false`/`true`), invalid action index `RangeError` (`-1`, `2`).
  - **Delayed decline after a separate accepted prompt**: first prompt (`Stop`) triggers `stops == 1`, delayed second prompt (`Keep going`) leaves `stops == 1` (zero cross-prompt leakage).
  - Absent session (`RunnerBrowserControls(null)` returns `null` for `reload`/`goBack`).
  - Fallback priority despite raw `client.disposed = true`.
  - **Independent peer sessions**: disposing `p1` (`sid 401`) suppresses `p1` while `p2` (`sid 402`) routes `reload`/`goBack` normally.
- **Optional private replay (`work/p12_b13/evidence/cases.json`)**: `4` button paths + `30` browser controls (`12` channel entries).

---

## 4. Regressions, Baseline APK & Device Status

- **`source/` (`dart-3.14.3`, [p12_b13_source_dart.log](evidence/p12_b13_source_dart.log))**: `analyze lib test` **`No issues found!`**; all 19 prior suites (P1–P9 + B5–B12) + **`p12_b13_prompt.dart` (`11` synthetic + `4` button / `30` browser / `12` channel entries)** **PASS**.
- **`flutter_app/` (`Flutter 3.50.0`)**: `flutter analyze --no-fatal-infos`: **`0` errors, `0` warnings, `32` `info` notices**; `flutter test -r expanded` ([p12_b13_flutter_test.log](evidence/p12_b13_flutter_test.log)): **`68/68` All tests passed!**
- **Baseline 3-ABI debug APK (unchanged, verified without rebuild)**: **`187,389,777` bytes**, SHA-256 **`dca9c24628a0241d6044fea7d8f68c862d86d7855f10c2c5bb9b875f7106a824`**, ABIs `arm64-v8a`/`armeabi-v7a`/`x86_64`, bundled `stations.txt` (`8,989`, `3b160700...`) & `trains.txt` (`6,176`, `21487341...`).
- **GeckoView labs (`p12_b6_lab`, `p12_b7_lab`)**: preserved untouched; `adb devices` empty — runtime visual A/B and detach verification remain **pending**.

## 5. Remaining Limitations

- Exact widget/dialog class names for `R6872`, `R6759`, `R5835`, and the `R6946` `#0x43` receiver identity remain unresolved.
- `probe.py` intercepts `R6759`, `R5835`, allocations, closure construction, fallback entries, suppressed async return, and `R14440`; no live transport, script execution, UI pop, or Android rendering is proven.
- Licensing integration, UI polishing, Batch 3 rounding (`Thread+0x7c8`), Batch 4 dynamic equality (`0x51b49c`), and Batch 6/7 device-pending GeckoView tests remain deferred/unchanged.
- P12 Batch 14 has **not** been started.
