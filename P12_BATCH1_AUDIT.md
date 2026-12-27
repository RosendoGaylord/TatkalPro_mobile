# TatkalPro Mobile v1.0.25 — P12 Batch 1 Integrity Audit

**27 December 2026 · Base commit: `183fa6b3dd7032bfb6562b3302fde9b43af15cdc` · Kit: `TatkalPro_P12_Integrity_Kit-yy8lob.zip` (4/4 `SHA256SUMS` OK)**

[P11.1 audit](P11_1_PERSISTENCE_AUDIT.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [Pre-patch log](evidence/p12_b1_before.log) · [Post-patch full log](evidence/p12_b1_flutter_test.log)

---

## 1. Pre-Patch Baseline Reproduction (Unmodified `183fa6b`)

Copied `p12_integrity_test.dart` (`cp -n` + `cmp` verified) into `flutter_app/test/` and ran `flutter test -r expanded test/p12_integrity_test.dart`:

- **Exit code `1` — exact 5 failures + 1 passing control** ([p12_b1_before.log](evidence/p12_b1_before.log)):
  1. `P12 hidden first passenger then edit` — **FAIL** (`Bad state: Hidden first row lost or overwritten`)
  2. `P12 hidden first passenger then remove` — **FAIL** (`Bad state: Hidden first row lost or overwritten`)
  3. `P12 hidden first passenger then save` — **FAIL** (`Bad state: Hidden first row lost or overwritten`)
  4. `P12 valid JSON, wrong field type in cfg_secure` — **FAIL** (`Bad state: Init threw. Legacy still present = false`)
  5. `P12 valid JSON, wrong field type in cfg` — **FAIL** (`Bad state: Init threw. Legacy still present = false`)
  6. `P12 control valid migration, independent md/mo, station restart` — **PASS**

---

## 2. Candidate Patch Review & Additional Hardening

- `git apply --check p12_candidate.patch`: **PASS** (zero conflicts on `183fa6b`).
- Applied cleanly to [flutter_app/lib/state/app_state.dart](flutter_app/lib/state/app_state.dart) (`71` insertions, `17` deletions).
- Re-ran `p12_integrity_test.dart` immediately after applying `p12_candidate.patch`: **`6/6` PASS**.
- Added 3 targeted extra hardenings on top of the candidate patch (keeping all original codecs in `source/lib/` untouched):
  1. **Validate mapping BEFORE mutating UI state**: `addPassenger`, `updatePassenger`, and `removePassenger` now call `_priorForPatch()` and check `slots.length == passengers.length && index < slots.length` **before** modifying `passengers`. Ambiguous or drifted mappings trigger `_mappingError()` (`writesBlocked = true`) without corrupting in-memory UI state.
  2. **Overflow-safe visible-list sync on removal**: `removePassenger` calls `_syncPassengersFromRows(rows)` after removing the physical slot so when >6 valid rows exist, the overflow row promotes cleanly into the visible list with zero index drift on subsequent `save()` / edits.
  3. **Unified eligibility & `'um'` type validation**: Shared `_parseEligibleAge` across `restore()`, `_syncPassengersFromRows()`, and `_visibleSlots()`, and added `'um'` to `_readable()` (preventing `TypeError` if `'um'` holds a non-string JSON value).

---

## 3. Original Recovered Behavior vs Compatibility Improvements

| Area | Original Binary Behavior (`source/lib/`, UNCHANGED) | P12 Batch 1 Compatibility Layer (`flutter_app/lib/state/`) |
| :--- | :--- | :--- |
| Passenger storage (`pax`) | `R06256` (`SavedPassenger.toMap()`) emits 5 keys only (`name`, `age`, `gender`, `berth`, `catering`). | Maps visible indices to physical raw slots via `_visibleSlots`, preserving hidden/invalid/non-map rows, duplicate-name metadata, and >6 overflow rows. |
| Typed JSON validation | `R08770` casts fields directly (`as String?`, `as num?`), relying on decode `try/catch`. | `_readable()` validates `f`, `t`, `dd`, `tr`, `cl`, `q`, `wv`, `pm`, `ui`, `um`, finite `sd`, list `pax`, and passenger string keys *before* migrating/deleting legacy `cfg` or allowing writes. |
| Mapping drift / storage faults | N/A | Sets `writesBlocked = true` before mutating UI state or disk; preserves `cfg`, `cfg_secure`, and `tp_license_v1`. |

---

## 4. Post-Patch Verification Results

- **`flutter analyze --no-fatal-infos`**: **PASS** (`0` errors, `0` warnings, `17` `deprecated_member_use` `info` notices for `package:flutter/material.dart` in Flutter `3.50.0`).
- **`flutter test -r expanded`** ([p12_b1_flutter_test.log](evidence/p12_b1_flutter_test.log)): **PASS — `42/42`**:
  - `11/11` `widget_test.dart`
  - `10/10` `p11_test.dart`
  - `9/9` `p11_1_persistence_test.dart`
  - `6/6` `p12_integrity_test.dart` (all 5 previously failing cases now PASS!)
  - `6/6` [p12_extended_test.dart](flutter_app/test/p12_extended_test.dart) (hidden middle & multiple hidden rows, duplicate names w/ distinct tags, consecutive removals, 6-pax limit + overflow preservation + no drift on remove, wrong types `um`/`pax`/`row.name`/`row.berth`, pre-mutation mapping drift lock, write-throw / read-back-mismatch / read-failure guards)
- **Isolated multi-ABI debug APK rebuild**: **`BUILD SUCCESSFUL in 28s`** (`238` tasks: `23` executed, `215` up-to-date).
  - Size: **`187,389,777` bytes**
  - SHA-256: **`a57d22b322a8588db50561512b18c0602ca7d42c79e27de0b96250da2ad130aa`**
  - Verified bundled `assets/flutter_assets/assets/stations.txt` (`8,989` valid) and `trains.txt` (`6,176` valid).
  - **Local/private only — never published publicly.**
- **Device verification**: No authorized Android device/emulator attached (`adb devices` empty); real Android KeyStore persistence across process death remains unverified at runtime.
- **Scope guard**: P12 Batch 2 has **not** been started.
