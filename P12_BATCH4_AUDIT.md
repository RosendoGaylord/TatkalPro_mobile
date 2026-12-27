# TatkalPro Mobile v1.0.25 — P12 Batch 4 Read-Only Booking Details Audit

**27 December 2026 · Base commit: `60998b308845104296479b0b2cc858c75a7f55a7` · Kit: `TatkalPro_P12_B4_Details_Kit-p5z8pp.zip` (8/8 `SHA256SUMS` OK)**

[P12 Batch 3 audit](P12_BATCH3_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [VM log](evidence/p12_b4_verify_vm.log) · [Exe log](evidence/p12_b4_verify_exe.log) · [Flutter log](evidence/p12_b4_flutter_test.log)

---

## 1. Independent Original Binary Evidence (`R11236` & `R6242`)

Verified directly against `work/recovery/original/TatkalPro_1.0.25.apk` (SHA-256 `4c8de2552fdf72df25c4495ac298bd762e987af3bb4a2fca446a3db600fb34de`) and `work/p2/dart/pool.json`:

### Region SHA-256 Digests

| Region | Range | Size (B) | SHA-256 | Role |
| :--- | :--- | ---: | :--- | :--- |
| `R6242` | `0x39a0e4..0x39a264` | `384` | `3147a0db5a726f5815ba5575be9c81c349fa58fa905910575146b42afa911558` | `HistoryEntry.toMap` (reads 14 consecutive slots `+0x0b..+0x3f`) |
| `R11236` | `0x51acf8..0x51b94c` | `3,156` | `b0fac601633c1e149ec0656b8e98f6871b90a9c1c0d6b04881898309a3e37c95` | Booking history row/detail builder |

### Verified Pool Literals & Direct Field Loads inside `R11236`

| Instruction Site | Pool Ref (Offset) | Literal | Field Load(s) in `R11236` |
| :--- | :--- | :--- | :--- |
| `0x51b1fc..0x51b200` | `PP[11664]` (`0x16c90`) | `'Train'` | `row+0x1b` (`0x51b1f0`) |
| `0x51b23c..0x51b240` | `PP[10963]` (`0x156a8`) | `' → '` | `row+0x1f` (`0x51b218`), `row+0x23` (`0x51b24c`) |
| `0x51b268..0x51b26c` | `PP[13282]` (`0x19f20`) | `'Route'` | combines `from` + `' → '` + `to` |
| `0x51b290..0x51b294` | `PP[13283]` (`0x19f28`) | `'Travel Date'` | `row+0x27` (`0x51b284`) |
| `0x51b2c4..0x51b2c8` | `PP[11316]` (`0x161b0`) | `'Class'` | `row+0x2b` (`0x51b2ac`) |
| `0x51b35c..0x51b360` | `PP[13285]` (`0x19f38`) | `'Passenger(s)'` | summary length check at `0x51b2e0..0x51b2ec` |
| `0x51b488..0x51b48c` | `PP[12008]` (`0x17750`) | `'TICKET_CANCELLED'` | dynamic equality at `0x51b49c`, gate at `0x51b4a0` |
| `0x51b4cc..0x51b4d0` | `PP[13287]` (`0x19f48`) | `'Refund ₹'` | `row+0x3f` (`0x51b4a8`), non-empty test `cbz w0, #0x51b5a8` |
| `0x51b320..0x51b324` | `PP[10128]` (`0x13c90`) | `'…'` (U+2026) | appended after 40 UTF-16 code-unit slice (`mov x16, #0x50` Smi) |

### Refund Gate (`0x51b480..0x51b5b4`)

```text
0x51b488..0x51b49c: compare status against PP[12008] ('TICKET_CANCELLED') via dynamic dispatch
0x51b4a0: tbnz w0, #4, #0x51b5b0   ; false -> skip refund field
0x51b4a8: ldur w3, [x0, #0x3f]     ; load row.refund
0x51b4b4..0x51b4b8: ldur w0, [x3, #7]; cbz w0, #0x51b5a8   ; empty -> skip refund field
0x51b4bc..0x51b4d4: nonempty -> reach 'Refund ₹' (PP[13287]) formatting path
```

### Passenger Summary Length Threshold (`0x51b2e0..0x51b33c`)

- Checks `length > 40` UTF-16 code units (`cmp x3, #0x28; b.le #0x51b33c`).
- Lengths `> 40` branch to `0x51b2f0`, slice `40` code units (`#0x50` Smi), and append `PP[10128]` (`'…'`).
- **Evidence only**: This truncation rule is **not** applied to the privacy-preserving `passengerCount` integer shown in the new compatibility page.

---

## 2. ARM64 Probe & Differential Verification (`probe.py` & `verify.dart`)

- Executed `probe.py` against `work/` using `/opt/recovery-tools/venv/bin/python` (Unicorn `2.1.4`).
- Regenerated `cases.json` SHA-256: **`ba19a33927ee306b812ec387e24542e9afacdf5e1caa43ae30a10b0ae73b920e`** — **byte-identical** (`cmp` exit `0`) to `kitb4/cases.json`.
- **56 refund gate cases** (`8` status values × `7` refund strings, including `''`, `'0'`, `'0.00'`, `' '`, `'123.50'`, `'₹12'`, `'💳'`): Unicorn executed **`0x51b4a0`** through the refund gate, stopping at `0x51b5b0` (non-cancelled), `0x51b5a8` (empty), or `0x51b4bc` (shown). **Modeled boundary**: dynamic equality at `0x51b49c` is **modeled** in Python as exact string equality, not executed as a full dynamic call; these are 56 gate projections, not 56 full screen executions.
- **7 summary length checks** (`0`, `1`, `39`, `40`, `41`, `42`, `100` UTF-16 units) executed through `0x51b2e0..0x51b2ec`.
- Standalone **`dart-3.14.3`** (`verify.dart`):
  - **Dart VM** ([p12_b4_verify_vm.log](evidence/p12_b4_verify_vm.log)): **`PASS 56 refund projections and 7 summary threshold checks (evidence only)`**
  - **Compiled native Linux executable** ([p12_b4_verify_exe.log](evidence/p12_b4_verify_exe.log)): **`PASS 56 refund projections and 7 summary threshold checks (evidence only)`**

---

## 3. Reconstructed Logic vs Compatibility Presentation

| Component | Classification | Notes |
| :--- | :--- | :--- |
| `HistoryDetail` refund gate (`status == 'TICKET_CANCELLED' && refund.isNotEmpty`), verbatim `refund` preservation (`'0'`, `'  '`, `'000.90'`), `train` leading zeros, `route = '${from} → ${to}'`, `travelDate`, `travelClass`, `status` | Reconstructed logic (`R11236` / `R6242`) | Immutability checked (`entry.toMap()` unchanged before/after). Zero writes/clears. |
| `HistoryDetail.passengerCount` (integer count instead of passenger names), omission of `pnr`, `user`, `date`, and `failure_reason` | Privacy-preserving compatibility choice | Original app displays a passenger summary string (truncated at `40` UTF-16 units + `'…'`). New page omits personal identifiers and free-form failure details. |
| `HistoryDetailPage` layout (`Scaffold`, `SingleChildScrollView`, `labelLarge` titles, `softWrap: true`), row `onTap` navigation with `ValueKey('history-detail-$i')` | Compatibility UI | Preserves existing `ListView.builder` row order, duplicates, Batch 3 stats header, provisional `displayPercent`, Retry `setState` block fix, and `SharedPreferences` read-only contract. |

---

## 4. Test & Build Results

- `git apply --check detail.patch`: **PASS**; `git diff --check`: **PASS** (clean on `60998b3`).
- **`flutter analyze --no-fatal-infos`**: **PASS** (`0` errors, `0` warnings, `28` `info` notices — `deprecated_member_use` on `material.dart` in Flutter `3.50` etc.).
- **Supplied tests (`test/history_detail_test.dart`)**: **PASS — `4/4`**
  - Duplicate routes select exact row index (`history-detail-2` vs `history-detail-1`), back preserves Batch 3 stats & single read (`reads == 1`)
  - Trip fields and passenger count displayed without `PRIVATE_` identifiers, booking `date`, or non-cancelled `refund`
  - Empty and non-cancelled refunds (`PAYMENT_PENDING`, lowercase `ticket_cancelled`, `FAILED`) suppressed
  - Verbatim refund text preserved (`'0'`, `'  '`, `'000.90'`)
- **Full regression suite (`flutter test -r expanded`, [p12_b4_flutter_test.log](evidence/p12_b4_flutter_test.log))**: **PASS — `64/64`**:
  - `58/58` prior tests preserved (including P12-B1 integrity, P12-B2 history/Retry, P12-B3 stats & provisional `1/8`, `3/8`, `7/8` rounding)
  - `4/4` `history_detail_test.dart`
  - `2/2` [p12_b4_extended_test.dart](flutter_app/test/p12_b4_extended_test.dart) (narrow `320×640` screen at `1.8×` text scale with long wrapped strings & zero passengers; full detail route round-trip preserving Batch 3 `1/8 → 13%` rounding and zero `SharedPreferences` mutation)
- **Isolated multi-ABI debug APK rebuild**: **`BUILD SUCCESSFUL in 35s`** (`238` actionable tasks: `23` executed, `215` up-to-date).
  - Size: **`187,389,777` bytes**
  - SHA-256: **`9d40d144504e721b4afb333306f08e6d62f37dcc9e90a0178afe49fe88a97bd8`**
  - Verified bundled assets inside APK:
    - `stations.txt`: **`8,989`** records, SHA-256 **`3b1607009cf41c3c3fddb38467a048a049b454a98f516caa16e852cbf3d25e19`**
    - `trains.txt`: **`6,176`** records, SHA-256 **`214873414bf180452657b2b380f6e83e43433af819e044aa4d7ec53a43fd0785`**
  - Verified ABIs inside APK: `arm64-v8a`, `armeabi-v7a`, `x86_64`. Local/private only — **not committed or published**.

---

## 5. Remaining Limitations & Uncertainties

- Dynamic string equality dispatch at `0x51b49c` is modeled in `probe.py`, not executed end-to-end inside a live Dart VM.
- Batch 3 rounding uncertainty (`Thread+0x7c8`, `40` sites in `libapp.so`) remains unresolved in stripped `libflutter.so`; `HistoryStats.displayPercent` (`double.round()`) remains provisional.
- Original `R11236` screen styling, full privacy sanitization of arbitrary train/route strings, write (`R16582`), clear (`R17339`), and on-device Android runtime verification remain pending (no device/emulator attached).
- P12 Batch 5 has **not** been started.
