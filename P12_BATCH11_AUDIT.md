# TatkalPro Mobile v1.0.25 — P12 Batch 11 Runner & GeckoView Lifecycle Audit

**28 December 2026 · Base commit: `ea4a308b11070c5f7f84720cd5337d971058783b` · Kit: `TatkalPro_P12_B11_Lifecycle_Kit-8p2hlq.zip` (5/5 `SHA256SUMS` OK)**

[P12-B10 audit](P12_BATCH10_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [Source Dart log](evidence/p12_b11_source_dart.log) · [VM log](evidence/p12_b11_verify_vm.log) · [Exe log](evidence/p12_b11_verify_exe.log) · [Flutter log](evidence/p12_b11_flutter_test.log)

---

## 1. Original ARM64 Verification (`probe.py` & `verify.dart`)

- **`probe.py` (Unicorn `2.1.4`)**: reproduced against the preserved private recovery workspace (`backup/p12-batch10` verified at `288f4ec1adf2acdec831c5164e73b11f0ddcd5b0`).
  - `cases.json` SHA-256: **`69eb22a19e4530b68ca91814325bb696731b248ca258e05dcd858955847c2bf4`** (**byte-identical** to `kit11/cases.json`).
  - Contains: **`11` enum labels** (`6` `cid 3801` + `5` `cid 3842`), **`20` `R3586` marker cases**, **`20` `R372` cleanup cases**, **`32` `R17532` double-dispose traces**, and **`7` `R6870` `0x3c2460` gate checks**.
- **`verify.dart` (`dart-3.14.3` analyze `No issues found!`, VM & compiled exe)**: **`PASS 11 labels, 7 gates, 20 marker and 20 cleanup cases, 32 double-dispose traces plus offline Dart replay`**.
- **Modeled boundaries**: allocations (`R18737` boxing), lazy static init (`R18627`), registry removal (`R12955`), transport (`R16319`), async entry/return (`R18608`/`R18610`/`0x66ff20`), guard target (`R18647`), and cleanup callees (`R349`/`R342`/`R334`/`R1412`).

---

## 2. All 11 Independently Verified Enum Names (`graph.tsv`: `P -> O -> field 16 -> S` UTF-16BE)

| CID | PP ID | Pool Offset | Object ID | String ID | Decoded Name |
| :-: | :--- | :--- | :--- | :--- | :--- |
| `3801` | `PP[14958]` | `0x1d380` | `O[43522]` | `S[10655]` | **`'payment'`** |
| `3801` | `PP[14893]` | `0x1d178` | `O[43523]` | `S[5201]` | `'need'` |
| `3801` | `PP[14997]` | `0x1d4b8` | `O[43524]` | `S[11386]` | `'error'` |
| `3801` | `PP[14996]` | `0x1d4b0` | `O[43525]` | `S[12676]` | `'invalid'` |
| `3801` | `PP[15304]` | `0x1de50` | `O[43526]` | `S[10262]` | `'blocked'` |
| `3801` | `PP[15268]` | `0x1dd30` | `O[43527]` | `S[5817]` | `'session'` |
| `3842` | `PP[1114]` | `0x22e0` | `O[43639]` | `S[12274]` | **`'active'`** |
| `3842` | `PP[1425]` | `0x2c98` | `O[43640]` | `S[8749]` | `'defunct'` |
| `3842` | `PP[1424]` | `0x2c90` | `O[43641]` | `S[9009]` | `'initial'` |
| `3842` | `PP[1402]` | `0x2be0` | `O[43642]` | `S[3404]` | `'failed'` |
| `3842` | `PP[1406]` | `0x2c00` | `O[43643]` | `S[4862]` | `'inactive'` |

- **`R6870` gate (`0x3c2460..0x3c2474`)**: compares `record+0x07` pointer identity directly against **`PP[14958]` (`'payment'`)** — verified across all 6 `cid 3801` objects plus distinct synthetic token `-1` (`7/7` match). User-facing text is never used for enum classification; the separate B10 `'PAYMENT_PENDING'` branch (`has4f && !flag4b && !flag47`) remains unchanged.

---

## 3. Verified `R372`, `R3586`, `R17532` & Extended Real-ARM64 B10 Replay

### `R372` (`0x227da8..0x227e60`, `184` B) — `20/20` Cases
- Unconditionally clears tagged **`obj+0x07 = null`** (`0x227dc8`) before checking `obj+0x1f` (immediate Smi defaults to `0x3d` = `61`; heap objects extract CID).
- If CID ∈ `{61, 62}`: lazily loads `[x26+0x78]+0x668` (`R18627` if sentinel), calls `R349`, calls `R342`, and conditionally calls **`R334` only when `R349` returns `true`** (`0x227e40: tbnz w0, #4, #0x227e48`).

### `R3586` (`0x2fe91c..0x2fe9ac`, `144` B) — `20/20` Cases
- Returns immediately unless `provider+0x23 == PP[1114]` (`'active'`) and `provider+0x33 == false`.
- **Writes `provider+0x33 = true` (`0x2fe978`) BEFORE checking `provider+0x1b == null`**; if null, halts at `R18647` (`0x2fe9a8`), otherwise calls `R1412(owner, provider)`.

### `R17532` (`0x650b20..0x650bfc`, `220` B) — `32/32` Double-Dispose Traces
- Checks `disposed` (`+0x1b`); second call returns immediately (no-op).
- Sets **`+0x1b = true`** (`0x650b64`); if `fallback` (`+0x1f`) is non-null, returns immediately (skipping registry removal and `'dispose'`).
- Lazily loads `[x26+0x78]+0x1a98` (`R18627` if sentinel).
- Checks 31-bit signed Smi range (`[-1073741824, 1073741823]`, `0x650bac..0x650bb4`); boxes `sid` via `R18737` outside that range (`-1073741825`, `1073741824`, `4294967297`).
- Calls **`R12955`** (registry removal) at `0x650bc8` **BEFORE** calling `R16319` (`'dispose'`, `PP[10283]`) at `0x650bdc`.

### Extended Real-ARM64 B10 Replay (Original `kit10` Fixtures Preserved Unchanged)
- Saved privately in `work/p12_b11/evidence/extended_b10_replay.json` (SHA-256 `bfd1493c2f623a4203b63d7cc557f94716f393943a97d5b4583d5e0c26db6eb6`).
- **`192` cases** executing **real `R6870 -> R372 -> R9 -> R6871 -> R3586 -> R372`** with properly allocated independent synthetic objects (zero opaque hooks on `R372` or `R3586`):
  - `84` normal exits, `32` early guards (`0x3c261c`, `payment`), `64` late `R9` guards (`0x2106f4`), **`12` late `R3586` guards (`0x2fe9a8`)**.
  - Sample `late_r3586` (`['none', 1, 1114, 0, 0, 1, 62]`): confirmed `provider+0x33 = true` written **before** `['guard', '0x2fe9a8']`.
  - Confirmed `hcid=62` invokes `349 -> 342 -> 334` at all 5 `R372` sites while `hcid=63` clears `+0x07 = null` and returns immediately.

---

## 4. Integrated Offline Source & Extended Controller Verification

- Added [runner_lifecycle.dart](source/lib/runner_lifecycle.dart) and [p12_b11_lifecycle.dart](source/test/p12_b11_lifecycle.dart) (offline review model only; production semantics unchanged).
- Extended checks on existing B10 `GeckoBrowserSession` / `GeckoEngineRegistry`:
  - Every `cid 3801` enum + `null` + `-1` × both `has4f` states × both `has0f` states (early vs late guard callback order).
  - Delayed synthetic `'dispose'` reply: `session.disposed == true` and `sid` removed from `registry.sessions` **before** transport completes.
  - Reentrant repeated `dispose()` while first call is pending: finishes immediately (1s timeout) with `'dispose'` sent **exactly once**.
  - `PlatformFailure` during `'dispose'`: logged verbatim to `registry.trace`, `disposed == true`, `sid` removed, no uncaught exception.
  - Multi-session survival: stale or failing disposal of `s1` (`700`/`800`) leaves healthy peer `s2` (`701`/`801`) registered and responsive to `reload()`.

---

## 5. Regressions, Baseline APK & Device Status

- **`source/` (`dart-3.14.3`, [p12_b11_source_dart.log](evidence/p12_b11_source_dart.log))**: `analyze lib test` **`No issues found!`**; all 17 prior suites (P1–P9 + B5–B10) + **`p12_b11_lifecycle.dart` (`240` synthetic + `90` private replay entries: `11` labels, `20` marker, `20` cleanup, `32` dispose, `7` gates)** **PASS**.
- **`flutter_app/` (`Flutter 3.50.0`)**: `flutter analyze --no-fatal-infos`: **`0` errors, `0` warnings, `32` `info` notices**; `flutter test -r expanded` ([p12_b11_flutter_test.log](evidence/p12_b11_flutter_test.log)): **`68/68` All tests passed!**
- **Baseline 3-ABI debug APK (unchanged, verified without rebuild)**: **`187,389,777` bytes**, SHA-256 **`dca9c24628a0241d6044fea7d8f68c862d86d7855f10c2c5bb9b875f7106a824`**, ABIs `arm64-v8a`/`armeabi-v7a`/`x86_64`, bundled `stations.txt` (`8,989`, `3b160700...`) & `trains.txt` (`6,176`, `21487341...`).
- **GeckoView labs (`p12_b6_lab`, `p12_b7_lab`)**: preserved untouched; `adb devices` empty — runtime visual A/B and detach verification remain **pending**.

## 6. Remaining Limitations

- Original framework class/method names for `cid 3801`, `cid 3842`, `R372`, `R3586`, `R349`, `R342`, `R334`, and `R1412` remain conservatively unnamed (not assumed without corroborated evidence).
- `R17532` and `R6870` replays mock allocation, registry, transport, async handling, and exception targets; no live booking, script execution, or Android runtime test occurred.
- Licensing integration, unrelated UI work, Batch 3 rounding (`Thread+0x7c8`), Batch 4 dynamic equality (`0x51b49c`), and Batch 6/7 device-pending GeckoView tests remain deferred/unchanged.
- P12 Batch 12 has **not** been started.
