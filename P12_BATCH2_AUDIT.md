# TatkalPro Mobile v1.0.25 — P12 Batch 2 Local Booking History Audit

**27 December 2026 · Base commit: `6216c08a13692858008101d767c77799ccfae68e` · Kit: `TatkalPro_P12_B2_History_Kit-0epuw3.zip` (7/7 `SHA256SUMS` OK)**

[P12 Batch 1 audit](P12_BATCH1_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [VM log](evidence/p12_b2_compare_vm.log) · [Exe log](evidence/p12_b2_compare_exe.log) · [Flutter log](evidence/p12_b2_flutter_test.log)

---

## 1. Differential Verification (`compare.dart`)

Run inside a clean temporary directory without modifying `source/lib/local_models.dart`:
- **Dart VM (`dart-3.14.3 compare.dart`)**: `PASS 46 comparisons with P2 Dart history codec and 1 simulated read failure`
- **Compiled native Linux executable (`dart-3.14.3 compile exe`)**: `PASS 46 comparisons with P2 Dart history codec and 1 simulated read failure`
- `HistoryEntry` in `local_history.dart` is **byte-identical** to `source/lib/local_models.dart` (`CID 301`).
- **Scope note**: `compare.dart` is differential testing against the previously recovered P2 Dart codec (`SavedData.history`), not independent execution of original ARM64 snapshot code.

---

## 2. Independent Original Binary Investigation (`libapp.so`)

- All **8 byte-range SHA-256 hashes** in `regions.tsv` verified against `apk_extracted/lib/arm64-v8a/libapp.so`:
  - `R6242` (`0x39a0e4..0x39a264`, `384` B) — `HistoryEntry.toMap`
  - `R6245` (`0x39a334..0x39a394`, `96` B) — `HistoryEntry` factory wrapper calling `R6246`
  - `R6246` (`0x39a394..0x39aba8`, `2,068` B) — `HistoryEntry.fromMap` (default `status = 'FAILED'`)
  - `R6247` (`0x39aba8..0x39ac00`, `88` B) — `HistoryEntry` helper
  - `R8509` (`0x44aef4..0x44af2c`, `56` B) — calls `R17332` at **`0x44af14`**
  - `R9511` (`0x492e74..0x492ea4`, `48` B) — calls `R17332` at **`0x492e88`**
  - `R16590` (`0x62e3ec..0x62e520`, `308` B) — history reader (`PP[1935] = 'booking_history_v1'`)
  - `R17332` (`0x63f8ac..0x63f9b0`, `260` B) — history load caller; calls `R16590` at **`0x63f8ec`**
- `PP[1935]` = **`'booking_history_v1'`** confirmed directly in `graph.tsv`, referenced by:
  - `R16590` (read) — integrated read-only in this batch
  - `R16582` (write, `224` B) — callers include `R17341` (`'SUCCESS'`) & `R17587` (`'TICKET_CANCELLED'`); **intentionally NOT integrated**
  - `R17339` (clear, `92` B) — caller `R17338`; **intentionally NOT integrated**
- Original UI strings found in `heap_strings.json` / pool refs (recorded without inventing unverified behavior):
  - `R8494`: summary stats (`'Total'`, `'Successful'`, `'Failed'`, `'Success Rate'`, `'This Month'`) + empty-state string **`'No bookings yet.\nBooking history appears here after running the agent.'`**
  - `R8517`: status checks `'SUCCESS'`, `'TICKET_CANCELLED'`
  - `R11236`: card/detail labels (`'PNR: '`, `'PAYMENT_PENDING'`, `'Train'`, `' → '`, `'Route'`, `'Travel Date'`, `'Class'`, `'Passenger(s)'`, `'TICKET_CANCELLED'`, `'Refund ₹'`, `'SUCCESS'`)
  - Clear dialog string: `'Delete ALL booking history? This cannot be undone.'`
- **Ordering / filtering caveat**: `R16590` decodes the stored JSON array directly without reordering; whether the original UI reverses/sorts or `R16582` prepends new entries has not been statically proven yet and is therefore **not** invented in `LocalHistoryTile`.

---

## 3. Flutter Integration & Real Bug Fixed

- `git apply --check main.patch`: **PASS** (clean on `6216c08`).
- Integrated [local_history.dart](flutter_app/lib/history/local_history.dart), [local_history_tile.dart](flutter_app/lib/history/local_history_tile.dart), and [history_widget_test.dart](flutter_app/test/history_widget_test.dart), plus wired `const LocalHistoryTile()` into `_openBookingsTools` in [main.dart](flutter_app/lib/main.dart) preserving existing `PNR Status` and `Cancel PNR (preview)` navigation.
- **Real Flutter runtime bug caught & fixed during testing**: In the kit's `local_history_tile.dart`, `onPressed: () => setState(() => data = LocalHistory.read(widget.reader ?? _get))` returned a `Future<LocalHistory>` from the `setState` callback, triggering Flutter's `setState() callback argument returned a Future` assertion in both retry tests. Fixed cleanly with a block body `{ data = LocalHistory.read(widget.reader ?? _get); }` (no tests weakened).
- **Read-only guarantee**: Zero history writes, clears, or synthetic runtime entries. Sensitive fields (`pnr`, `user`, `passengers[].name`) are intentionally hidden from `LocalHistoryTile`.

### Original Recovered Logic vs Compatibility UI

| Component | Origin |
| :--- | :--- |
| `HistoryEntry` (`fromMap`/`toMap`, 15 fields, default `'FAILED'`), key `booking_history_v1`, list decode | Original P2 recovered logic (`R6246`/`R6242`/`R16590`) |
| `HistoryState` (`empty`, `ready`, `malformed`, `unavailable`), `LocalHistoryTile`, Retry button, redacted field display | New read-only compatibility UI & error handling |

---

## 4. Test & Build Results

- **`flutter analyze --no-fatal-infos`**: **PASS** (`0` errors, `0` warnings, `23` `info` notices — `deprecated_member_use` / `curly_braces_in_flow_control_structures`)
- **`flutter test -r expanded`** ([p12_b2_flutter_test.log](evidence/p12_b2_flutter_test.log)): **PASS — `49/49`**:
  - `42/42` prior tests preserved (`widget_test.dart`, `p11_test.dart`, `p11_1_persistence_test.dart`, `p12_integrity_test.dart`, `p12_extended_test.dart`)
  - `4/4` `history_widget_test.dart`
  - `3/3` [p12_b2_integration_test.dart](flutter_app/test/p12_b2_integration_test.dart) (`Home -> My bookings -> Local bookings` via mocked `SharedPreferences`, empty prefs creates no keys, read failure → malformed → retry recovery, existing controls preserved, no PII exposed, no preference mutations)
- **Isolated multi-ABI debug APK rebuild**: **`BUILD SUCCESSFUL in 26s`** (`238` tasks: `23` executed, `215` up-to-date).
  - Size: **`187,389,777` bytes**
  - SHA-256: **`0b90af3175bfa67319fd182facfa99d9425560ce688e012034c90ce96f40de6c`**
  - Verified bundled `stations.txt` (`8,989`) & `trains.txt` (`6,176`) inside APK. Local/private only.

## 5. Remaining Limitations

- Fresh installations have no original history; the separate recovery package ID (`com.jpttechnologies.tatkalpro_recovery`) cannot read another app's sandbox.
- On-device runtime testing remains pending (no authorized Android device/emulator attached).
- Write (`R16582`), clear (`R17339`), summary stats (`R8494`), and server sync are intentionally out of scope for this read-only batch.
- P12 Batch 3 has **not** been started.
