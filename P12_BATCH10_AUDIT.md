# TatkalPro Mobile v1.0.25 — P12 Batch 10 Runner Stop & GeckoView Controls Audit

**28 December 2026 · Base commit: `a1d35eecb82d83995f5a1c38ec54e69198784445` · Kit: `TatkalPro_P12_B10_Runner_Gecko_Kit-c11epb.zip` (5/5 `SHA256SUMS` OK)**

[P12-B9 audit](P12_BATCH9_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [Source Dart log](evidence/p12_b10_source_dart.log) · [VM log](evidence/p12_b10_verify_vm.log) · [Exe log](evidence/p12_b10_verify_exe.log) · [Flutter log](evidence/p12_b10_flutter_test.log)

---

## 1. Original ARM64 Verification (`probe.py` & `verify.dart`)

- **`probe.py` (Unicorn `2.1.4`)**: reproduced against the preserved private recovery workspace (`backup/p12-batch9` verified at `6975f3185efd297bd6c2a66c19cf8f1aac2040e9`).
  - `cases.json` SHA-256: **`1fd15f13f51faf23e22f9b126cda374b7b0d8ddb8e1277df8e65247fb2891bf5`** (**byte-identical** to `kit10/cases.json`).
  - **`1,536` runner stop scenarios** (`3` record states × `16` flag combos × `32` presence masks; session mode rotated by `mask % 3`):
    - **`768` normal exits**
    - **`320` early guards before reset** (`10/24 × 768` — when `has0f == false` and either `statusKind == 2` or `has4f && !flag4b && !flag47`)
    - **`448` late guards after reset at `R9`** (`14/24 × 768` — `R9` invokes `R6871` first, then checks `receiver+0x0f`)
  - **`21` browser control scenarios**: **`15` `R6871` reset** (`5` counter seeds × `absent`/`gecko`/`fallback`), **`3` `R6875` reload**, **`3` `R6878` goBack**.
  - These counts are combinatorial synthetic matrix counts and must **not** be interpreted as device failure rates.
- **`verify.dart` (`dart-3.14.3` analyze `No issues found!`, VM & compiled exe)**: **`PASS 1536 stop projections and 21 controls through offline Gecko adapter`**.
- **Modeled boundaries**: closure allocation (`R18736`), `R6248`/`R16581` (intercepted — never executed/written), `R16594`, `R3586`, `R588`, `R372`, `R6278`/`R16792` (`PP[14983]`/`PP[14984]` opaque tokens), async entry/await/return, map creation, fallback, and `R16319` transport.

---

## 2. Independent Disassembly & Closure Reference Verification

### Verified `closure_refs.tsv` Sites (All Owner `cid 3076`)

| Source Region | PC | Pool ID | Target Region | Role |
| :--- | :--- | :--- | :--- | :--- |
| `R5833` | `0x379e08` | `PP[14684]` | `R6878` (`0x3c2a48..0x3c2aa0`, `88` B, `fid 2015`) | Calls `R16803` (`goBack`, fallback `R6879`→`R6880`) |
| `R5833` | `0x379e60` | `PP[14686]` | `R6875` (`0x3c2968..0x3c29c0`, `88` B, `fid 2014`) | Calls `R16801` (`reload`, fallback `R6876`→`R6877`) |
| `R6870` | `0x3c2568` | `PP[14982]` | `R6871` (`0x3c2624..0x3c26cc`, `168` B, `fid 2010`) | Calls `R16579` (`frameMode('')`) unawaited + resets 10 slots |

### `R6870` Stop Sequence & Exact Guard PCs

- **`R6870`** (`0x3c23c8..0x3c2624`, `604` B):
  - Checks 3 optional handles (`0x57`/`87`, `0x7b`/`123`, `0x53`/`83`) via **`R372`** (`0x3c240c`, `0x3c2424`, `0x3c2450`).
  - Tests `record+0x07` identity against **`PP[14958]`** (class `3801`, offset `0x1d380`) at `0x3c2460..0x3c2470`.
  - **Early guard PCs (before `R9:6871`)**:
    - **`0x3c2488 -> 0x3c261c`** (`bl R18647`): when `statusKind == 2` and `receiver+0x0f == null`.
    - **`0x3c2500 -> 0x3c2620`** (`bl R18647`): when `has4f && !flag4b && !flag47` and `receiver+0x0f == null`.
  - Calls `R6248` (`'existing'` or `PP[13281]` `'PAYMENT_PENDING'`) → `R16581` (intercepted; descriptions only, never executed).
  - When `has4f`: calls **`R16594`** (`0x3c254c`) and clears `obj+0x4f = null`.
  - Allocates closure `PP[14982]` (`R6871`) via `R18736` (`0x3c2570`) and calls **`R9`** (`0x3c257c`).
- **`R9`** (`0x210694..0x2106f8`, `100` B):
  - **Executes callback (`blr x2`, `R6871`) FIRST at `0x2106c0`**.
  - **THEN** checks `receiver+0x0f == null` (`0x2106c8..0x2106d4`) → **late guard PC `0x2106f4`** (`bl R18647`).
  - Otherwise calls **`R3586`** (`0x2106d8`).
- After `R9`: calls **`R588`** (`0x3c25a8`), runs 2 optional `R372` calls (`0x9b`/`155`, `0x6b`/`107` at `0x3c25c0`, `0x3c25d8`), writes `obj+0x93 = '0'`, and invokes `R6278` (`PP[14983]`) and `R16792` (`PP[14984]`, opaque `244`-byte payload — SHA-256 prefix `c451df363486`, never copied or executed).

### Independent Callback & Helper Disassembly

- **`R372`** (`0x227da8..0x227e60`, `184` B): clears `obj+0x07 = null`, checks `obj+0x1f` CID in `0x3d..0x3e`, then conditionally initializes lazy static `[x26+0x78]+0x668` (`R18627`) and calls `R349`, `R342`, `R334`. Retained conservatively as an unnamed handle-clear routine.
- **`R3586`** (`0x2fe91c..0x2fe9ac`, `144` B): checks `provider+0x23 == PP[1114]` (`cid 3842`, offset `0x22e0`) and bool `provider+0x33`; if `false`, sets `true` (`x22+0x20`) and calls `R1412(provider+0x1b)` (else guards at `0x2fe9a8` → `R18647`).
- **`R16594`** (`0x62e594..0x62e5fc`, `104` B): async helper (`R18608`, `b 0x66ff20`) invoking `R14440` with **`PP[14972]` (`'paymentDone'`)** and `PP[14971]` (`cid 667`).
- **`R6871` (`0x3c2678..0x3c26b0`)**: invokes `R16579` (`frameMode('')`) **without awaiting**, then synchronously writes all 10 slots: `0x1f=false`, `0x23/0x27/0x9f/0xbf=''`, `0xb3=null`, `0x43=false`, `0x33=counter+1`, `0x6f=null`, `0x5f=-1`.
- **`R6875` / `R6878`**: zero slot writes to `obj`; delegate directly to async `R16801` (`reload`, fallback `R6876`→`R6877`) / `R16803` (`goBack`, fallback `R6879`→`R6880`) when `obj+0x13 != null`.

---

## 3. Integrated Offline Model & Extended Verification

- Added [runner_browser.dart](source/lib/runner_browser.dart) (offline review model; not wired to live runner/services) and [p12_b10_browser.dart](source/test/p12_b10_browser.dart).
- Extended checks beyond supplied `verify.dart`:
  - Early vs late guard paths, `PP[14958]` (`'existing'`) vs `'PAYMENT_PENDING'` vs absent, unrelated slot preservation (`0x47`, `0x13`, `999`), synchronous reset before `frameMode` `Completer` resolves, zero writes on `R6875`/`R6878`, `UnsupportedError` on unknown region.
  - **`sid` and `viewId` independence** (`s1`/`s2` `101`/`102` vs `viewId` `9001`/`9002` through `GeckoViewController.attach`).
  - **Disposed session contract (`R16319`)**: short-circuits to `null` with zero channel calls (`R6871` still performs local slot resets synchronously; `R6875`/`R6878` make zero slot writes).
  - **`MissingPluginFailure` & `PlatformFailure` (`R16319`)**: swallowed cleanly without uncaught exceptions; `PlatformFailure` logs `'WEBVIEW: engine <method> failed: ...'` verbatim to `registry.trace` while keeping unrelated slots intact.
  - **Full 3-session-mode cross (`4,608` cases)**: crosses `absent`/`gecko`/`fallback` across all `1,536` stop inputs with exact **`1,536` overlap** against the rotated `mask % 3` matrix.

---

## 4. Regressions, Baseline APK & Device Status

- **`source/` (`dart-3.14.3`, [p12_b10_source_dart.log](evidence/p12_b10_source_dart.log))**: `analyze lib test` **`No issues found!`**; all 16 prior suites (P1–P9 + B5–B9) + **`p12_b10_browser.dart` (`43` synthetic, `crossed=4608`, `overlap=1536`, + `1536` stop [`768` normal, `320` early, `448` late] & `21` controls)** **PASS**.
- **`flutter_app/` (`Flutter 3.50.0`)**: `flutter analyze --no-fatal-infos`: **`0` errors, `0` warnings, `32` `info` notices**; `flutter test -r expanded` ([p12_b10_flutter_test.log](evidence/p12_b10_flutter_test.log)): **`68/68` All tests passed!**
- **Baseline 3-ABI debug APK (unchanged, verified without rebuild)**: **`187,389,777` bytes**, SHA-256 **`dca9c24628a0241d6044fea7d8f68c862d86d7855f10c2c5bb9b875f7106a824`**, ABIs `arm64-v8a`/`armeabi-v7a`/`x86_64`, bundled `stations.txt` (`8,989`, `3b160700...`) & `trains.txt` (`6,176`, `21487341...`).
- **GeckoView labs (`p12_b6_lab`, `p12_b7_lab`)**: preserved untouched; `adb devices` empty — runtime visual A/B and detach tests remain **pending**.

## 5. Remaining Limitations

- `R372`, `R3586`, `R588`, `R1412`, `PP[14958]` (`cid 3801`), `PP[1114]` (`cid 3842`), and `PP[14984]` remain conservatively unnamed/opaque (no script retrieval or execution).
- No real GeckoView transport, Android runtime, or live service interaction was exercised.
- Licence integration and UI polishing remain deferred.
- Batch 3 rounding (`Thread+0x7c8`), Batch 4 dynamic equality (`0x51b49c`), and Batch 6/7 device-pending GeckoView runtime tests remain unchanged.
- P12 Batch 11 has **not** been started.
