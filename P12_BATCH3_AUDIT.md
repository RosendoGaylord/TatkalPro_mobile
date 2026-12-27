# TatkalPro Mobile v1.0.25 — P12 Batch 3 Original Booking History Statistics Audit

**27 December 2026 · Base commit: `3fc89354b3031abf04e34cd7166e972862b0b99b` · Kit: `TatkalPro_P12_B3_Stats_Kit-0g8ohl.zip` (7/7 `SHA256SUMS` OK)**

[P12 Batch 2 audit](P12_BATCH2_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [VM log](evidence/p12_b3_verify_vm.log) · [Exe log](evidence/p12_b3_verify_exe.log) · [Flutter log](evidence/p12_b3_flutter_test.log)

---

## 1. Original ARM64 Execution (`probe.py` & Unicorn `2.1.4`)

Executed `probe.py` against the preserved private workspace (`/home/antigravity/tatkalpro-recovery/work/`) using `/opt/recovery-tools/venv/bin/python` (Unicorn `2.1.4`):

- Regenerated `cases.json` SHA-256: **`5e38fbf5ada68f9d8bdc8c535f69d51797ff7fbad8a8c453ec19e2df8bff133c`** — **byte-identical** (`cmp` exit `0`) to the kit's `cases.json`.
- **9 status cases** executed directly through `R8517` (`0x44b4d4..0x44b560`) with literal strings from `PP[1927]` (`'SUCCESS'`) and `PP[12008]` (`'TICKET_CANCELLED'`).
- **16 date-prefix cases** executed directly through `R8516` (`0x44b47c..0x44b4d4`) calling `R287` (`0x221ff8`) and `R288` (`0x2220d8`).
- **91 arithmetic cases** (combinations of `total` and `successful` from `0..12`) executed directly through `R8494` starting at `0x449b40` — checking `failed = total - successful`, zero guard (`0x449b60..0x449b68`), and `successful / total * 100.0` using `IMM[6969]` (`100.0`). Nonzero cases stop at **`0x449b88`**, immediately **before** the leaf runtime call at `0x449b98`.
- **Total**: **`116` comparisons**.

---

## 2. Simulated VM Operations (Explicit Scope Boundary)

To run isolated ARM64 snippets without a live Dart VM runtime, `probe.py` simulates:
- **VM string equality** inside `R8517` and prefix helper hooks for `R8516`.
- **Injected month prefix string** in `R8516` (the probe does **not** invoke a live OS clock).
- **Local `DateTime.now()`** in `LocalHistoryTile` / `HistoryStats.fromRows` (UI choice matching the original `R8494` `R16611` call).

Verified with `verify.dart` via standalone **`dart-3.14.3`**:
- **Dart VM** ([p12_b3_verify_vm.log](evidence/p12_b3_verify_vm.log)): **`PASS 116 comparisons (9 status, 16 date, 91 arithmetic)`**
- **Compiled native Linux executable** ([p12_b3_verify_exe.log](evidence/p12_b3_verify_exe.log)): **`PASS 116 comparisons (9 status, 16 date, 91 arithmetic)`**

---

## 3. Static Binary Evidence (`apk_extracted/lib/arm64-v8a/libapp.so`)

### Verified Region SHA-256 Digests (7/7)

| Region | Range | Size (B) | SHA-256 | Role |
| :--- | :--- | ---: | :--- | :--- |
| `R287` | `0x221ff8..0x2220d8` | `224` | `3a2c02c5117d683ac51cdad2ec08d24e10d45a496616ad36559c6aba8b3b06a6` | String prefix operation |
| `R288` | `0x2220d8..0x22231c` | `580` | `81483cc4a8d7f072b05edd93413dbfc71dc3b719a9b4c1b2cff78247ecb7743f` | String prefix operation |
| `R6242` | `0x39a0e4..0x39a264` | `384` | `3147a0db5a726f5815ba5575be9c81c349fa58fa905910575146b42afa911558` | `HistoryEntry.toMap` (`date` `+11`, `status` `+15`) |
| `R8494` | `0x449a7c..0x44a5f4` | `2,936` | `5cf8b655c2b1d2ddb2bfcf5af39980620699ec5f87b3eb9889713624d35dcb84` | Statistics summary widget builder |
| `R8516` | `0x44b47c..0x44b4d4` | `88` | `d146d3fc73a5b9c17a41eb49df2a1b6132ee08b1e9bb5460f0e2c8b51cca7a0d` | Current month predicate (`row.date.startsWith(prefix)`) |
| `R8517` | `0x44b4d4..0x44b560` | `140` | `bc6361c9c359370fbb85ea407429acb2fd21ff2b3d46dd92050fcc27c6c39de1` | Successful booking predicate |
| `R14821` | `0x5f5fcc..0x5f60e0` | `276` | `b080af603efb4ddaa360de2a138c00fc985f166f2e360bd1f55ce58cb59604fe` | Numeric zero-padding (`padLeft`) |

### Verified Pool Constants & Immediates (`work/p2/dart/`)

- `PP[1543]` = **`'-'`** (`offset 0x3048`)
- `PP[1927]` = **`'SUCCESS'`** (`offset 0x3c48`)
- `PP[12008]` = **`'TICKET_CANCELLED'`** (`offset 0x17750`)
- `PP[11942]` / `PP[11943]` = `<anonymous closure>` predicates (class `7`)
- `PP[11958]` = **`'Total'`**
- `PP[11959]` = **`'Successful'`**
- `PP[11960]` = class `1391` (icon/widget entry)
- `PP[11961]` = **`'Failed'`**
- `PP[11962]` = **`'Success Rate'`**
- `PP[11963]` = **`'This Month'`**
- `IMM[6969]` (`immediates.json` `stable['6969']`) = **`4636737291354636288`** = IEEE-754 float64 **`100.0`**

### Verified `R8494` Month Prefix Construction (`0x449c1c..0x449cd0`)

- Calls `R16611` (`DateTime.now()`), extracts field `[8]` (year via `0x2f` offset) + `PP[1543]` (`'-'`) + field `[7]` (month via `0x2b` offset), then dispatches selector `0x2df6` (`padLeft`, `R14821`).
- **Original semantics preserved**:
  - Both **`'SUCCESS'`** and **`'TICKET_CANCELLED'`** qualify for `successful` (`R8517`). This reflects the original app's historical grouping, not current ticket validity.
  - `'PAYMENT_PENDING'` and any other status fall into `failed = total - successful`.
  - `R8516` performs an exact prefix match on `row.date` (not `travel_date`), so `'2026-01'` and `'2026-01x'` both match `'2026-01'`.

---

## 4. Remaining Rounding Uncertainty (`Thread+0x7c8`)

At `0x449b88..0x449bd4` inside `R8494`:
```text
0x449b88..0x449b94: align frame, set sp = x15
0x449b98: ldr x16, [x26, #0x7c8]
0x449b9c: str x16, [x26, #0x720]   ; VM tag / exit frame marker
0x449ba0: blr x16                  ; leaf runtime call on d0
0x449ba4..0x449bb8: restore tag (#8), sp, fp
0x449bbc: fcmp d0, d0
0x449bc0: b.vs #0x44a5c8           ; NaN guard
0x449bc4: fcvtzs x0, d0            ; convert rounded double to int64 + Smi check
```

- Direct `ldr Rt, [x26, #imm]` scan of `libapp.so`:
  - `0x7c8`: **`40` sites**
  - `0x7d0`: **`18` sites**
  - `0x7d8`: **`18` sites**
- Pattern matches a Dart VM `Thread` double-rounding leaf runtime entry, **but the exact symbol name and tie-breaking mode (e.g., half-away-from-zero vs half-to-even) are NOT directly recovered from stripped `libflutter.so`**.
- Therefore **`HistoryStats.displayPercent` (`rawPercent.round()`) is explicitly documented as provisional**, NOT proven parity with the original native helper.
- Verified provisional tie boundaries in `p12_b3_extended_test.dart`:
  - `1/8` (`12.5`) → `13`
  - `3/8` (`37.5`) → `38`
  - `7/8` (`87.5`) → `88`

---

## 5. Executable Flutter Integration

- `git apply --check summary.patch`: **PASS** (clean against `3fc8935`).
- Integrated:
  - [history_stats.dart](flutter_app/lib/history/history_stats.dart)
  - Updated [local_history_tile.dart](flutter_app/lib/history/local_history_tile.dart) (formatted with `dart format`)
  - [history_stats_test.dart](flutter_app/test/history_stats_test.dart) (`4` supplied tests)
  - [p12_b3_extended_test.dart](flutter_app/test/p12_b3_extended_test.dart) (`5` extended regression tests)
- **Preserved unchanged**: `local_history.dart` reader (`booking_history_v1` read-only), Retry `setState` block fix, empty-state text (`'No local bookings'`), history record order, duplicate records, leading-zero train numbers, and PII redaction (`pnr`, `user`, `passengers[].name` never shown). No fabricated runtime records; zero writes to `SharedPreferences` or `tp_license_v1`.

### Reconstructed Presentation (Compatibility UI)

- Summary header rendered as item `0` inside the existing `ListView.builder` using a `Wrap(spacing: 16, runSpacing: 8)` displaying the five recovered labels: `Total`, `Successful`, `Failed`, `Success Rate`, `This Month`.
- Layout, spacing, font styling, and `DateTime.now()` invocation are compatibility UI choices rather than recovered original widget styling.

---

## 6. Test & Build Results

- **`flutter analyze --no-fatal-infos`**: **PASS** (`0` errors, `0` warnings, `25` `info` notices — `deprecated_member_use` for `material.dart` in Flutter `3.50` etc.).
- **`flutter test -r expanded`** ([p12_b3_flutter_test.log](evidence/p12_b3_flutter_test.log)): **PASS — `58/58`**:
  - `49/49` prior tests preserved (`widget_test.dart`, `p11_test.dart`, `p11_1_persistence_test.dart`, `p12_integrity_test.dart`, `p12_extended_test.dart`, `history_widget_test.dart`, `p12_b2_integration_test.dart`)
  - `4/4` `history_stats_test.dart`
  - `5/5` `p12_b3_extended_test.dart`:
    1. Empty history & mixed statuses including `TICKET_CANCELLED`
    2. Provisional rounding tie boundaries (`1/8`, `3/8`, `7/8`)
    3. Year boundaries, January zero-padding, invalid dates, exact prefix match & duplicates
    4. Large `500`-record collection exact stats & lazy scrolling (test step delta `800` / `maxScrolls: 120` fixed after initial `50×400` scroll stopped short of row `499`)
    5. Narrow screen (`320×640`), `1.8×` text scaling, zero overflow, Retry recovery intact, zero `SharedPreferences` mutation
- **Isolated multi-ABI debug APK rebuild**: **`BUILD SUCCESSFUL in 39s`** (`238` actionable tasks: `23` executed, `215` up-to-date).
  - Size: **`187,389,777` bytes**
  - SHA-256: **`042aba82fcdc3705350912e36b95f0b7c2b75ec294bfd636b8d5d23cfb287a9f`**
  - ABIs verified inside APK: `arm64-v8a`, `armeabi-v7a`, `x86_64`
  - Bundled assets verified inside APK: `stations.txt` (**`8,989`**), `trains.txt` (**`6,176`**).
  - Local/private only — **not committed or published**.

---

## 7. Remaining Limitations

- Exact rounding mode of `Thread+0x7c8` leaf runtime call remains unconfirmed against stripped `libflutter.so` (`double.round()` is provisional).
- On-device Android runtime testing remains pending (no authorized device/emulator attached).
- Write (`R16582`), clear (`R17339`), detail view (`R11236`), original `R8494` visual styling, and history ordering/filtering remain out of scope.
- P12 Batch 4 has **not** been started.
