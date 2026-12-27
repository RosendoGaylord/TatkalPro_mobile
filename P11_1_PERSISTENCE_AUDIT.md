# TatkalPro Mobile v1.0.25 — P11.1 Targeted Persistence Audit

**27 December 2026 · Base commit: `64097a215d4dd324bcc2f1d01d692ff67ce5ae60` · Supplemental kit: `TatkalPro_P11_Helium_Kit-zhqlfq.zip` (all 6 `SHA256SUMS` verified)**

[P11 baseline](P11_BASELINE.md) · [Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [Build status](BUILD_STATUS.md) · [P11.1 test log](evidence/p11_1_flutter_test.log)

---

## 1. Helium Toolkit Inspection (`p11_1_kit/helium11/`, outside repo)

- Extracted separately under `/home/antigravity/tatkalpro-recovery/p11_1_kit/helium11/` (never applied blindly over P11).
- `sha256sum -c SHA256SUMS`: **6/6 OK**.
- `python3 helium11/check.py /home/antigravity/tatkalpro-recovery`:
  - `P10 ZIP`: **PASS** (`16,092` manifest entries match)
  - `Original catalog`: **PASS** (`8,989` stations, `6,176` trains verified)
  - `P10 state vs codec`: **SKIP** (expected: P11 introduced async `Future` methods in `app_state.dart`, so the kit's P10 shim cannot run directly; adapted into [p11_1_persistence_test.dart](flutter_app/test/p11_1_persistence_test.dart))
  - `Candidate planner helper` (`check_patch.dart`): **PASS**
  - `Runtime hints`: **REVIEW** (static regex flags `InMemorySecureStore(` in `main.dart` where it serves as the local working cache alongside real `FlutterSecureStorageAdapter()`, and flags `loadBundledCatalog()` because it wraps `loadBundledStations()`/`loadBundledTrains()`. Both staged asset SHA-256 checks passed.)

---

## 2. Original Recovered Behavior vs Compatibility Layer

### A. Confirmed Original Binary Behavior (UNCHANGED in `source/lib/settings.dart` & `source/lib/local_models.dart`)

- **`R08770` (`0x00465b6c..0x00466814`)**:
  - `pool[1805]` (`'mo'`, PC `0x00465f28`, stored at object offset `0x27` / `40`): **separate unresolved String field**, default `''`.
  - `pool[1841]` (`'md'`, PC `0x004664a8`, stored at object offset `0x57` / `88`): **booking mode**, compared against `pool[1842]` (`'manual'`), else `pool[1843]` (`'auto'`).
  - `pool[1824]` (`'ui'`, offset `64`): UPI ID handle (used to infer `um` = `'APP'` if blank, else `'ID'`).
  - `pool[1830]` (`'wv'`, offset `72`): site version (`'OLD'` / `'NEW'`).
  - `pool[1808]` (`'pm'`, offset `44`): payment provider (default `'CREDIT_CARD'`; `R08771` collapses non-retained UPI providers to `'PHONEPE'`).
  - `q` default: `'TATKAL'` (`R08770`).
- **`R07026` (`0x003d2afc..0x003d2dc8`)**: Original full encoder builds a **fixed 23-entry map** (`u`, `p`, `f`, `t`, `dd`, `tr`, `cl`, `q`, `mo`, `pm`, `cn`, `ce`, `cv`, `cna`, `ui`, `nb`, `wv`, `bv`, `wf`, `um`, `md`, `sd`, `pax`), so unrelated/unknown keys are **not** preserved by full `AppSettings.toMap()`.
- **`R06256` (`SavedPassenger.toMap()`)**: Emits only the 5 keys `name`, `age`, `gender`, `berth`, `catering`.

### B. Pre-Fix Defects Reproduced in P11 `64097a2`

Running an adapted probe against unmodified `64097a2` `app_state.dart` confirmed:
- `PRE-FIX station edit changed: mo, pm, pax, extra_top`
- `PRE-FIX after setBookingMode(auto): md=auto mo=auto`
- In addition, `initFromDevice()` previously:
  1. Deleted legacy `cfg` without read-back verification after writing `cfg_secure`.
  2. Migrated invalid legacy JSON blindly and deleted the original.
  3. Deleted valid legacy `cfg` even when `cfg_secure` contained corrupt JSON.
  4. Allowed subsequent setters to overwrite real stored data after a failed `read()` or corrupt JSON decode.

### C. Recovery Compatibility Layer Added in P11.1 (Clearly Separate from Original Codec)

Added standalone [flutter_app/lib/state/settings_patch.dart](flutter_app/lib/state/settings_patch.dart) and hardened [flutter_app/lib/state/app_state.dart](flutter_app/lib/state/app_state.dart):
- **Targeted field patching (`patchSettingsMap`)**: Every setter writes ONLY the key(s) it edited (`setBookingMode` writes `'md'` only; `setBookingSite` writes `'wv'` only; `setFromStation` writes `'f'` only; `setPaymentPreferences` writes `'pm'`, `'um'`, `'ui'`).
- **Preserves unknown & opaque keys**: Unknown top-level keys, unresolved `'mo'`, untouched `'pm'` (even non-retained `'PAYTM'`), untouched `'ui'`, untouched `'q'`, and leading zeros in `'tr'` (e.g. `'00851'`) remain intact across unrelated edits.
- **Targeted passenger row merging (`mergePassengerRow` / `cloneRawPassengerRows`)**: Unrelated planner edits never touch `'pax'`; editing passenger `i` merges the 5 known fields onto the existing raw map so extra per-passenger keys survive.
- **Safe migration & failure guard (`writesBlocked`)**:
  - Valid legacy `cfg` + absent `cfg_secure`: writes `cfg_secure` → **reads back and verifies exact equality** → deletes legacy `cfg` ONLY on match.
  - Invalid legacy `cfg`: migration aborted, original preserved, `writesBlocked = true`.
  - Valid `cfg_secure` + legacy `cfg`: `cfg_secure` retained, obsolete `cfg` retired.
  - Corrupt `cfg_secure` + valid legacy `cfg`: **neither copy deleted**, `writesBlocked = true`.
  - Simulated secure read failure: `writesBlocked = true`, no destructive overwrite.
  - Repeated `initFromDevice()` is idempotent and clears `writesBlocked` before retrying reads.
  - `tp_license_v1` is never read, modified, or deleted.

---

## 3. Verification Results

- **`flutter analyze --no-fatal-infos`**: **PASS** (`0` errors, `0` warnings, `17` `deprecated_member_use` `info` notices for `package:flutter/material.dart` in Flutter `3.50.0`).
- **`flutter test -r expanded`** ([p11_1_flutter_test.log](evidence/p11_1_flutter_test.log)): **PASS — `30/30`**:
  - `11/11` existing `widget_test.dart`
  - `10/10` existing `p11_test.dart`
  - `9/9` new [p11_1_persistence_test.dart](flutter_app/test/p11_1_persistence_test.dart) (adapted Helium probe + all 8 migration/failure/restart scenarios)
- **Isolated multi-ABI debug APK rebuild**: **`BUILD SUCCESSFUL in 30s`** (`238` tasks: `23` executed, `215` up-to-date).
  - Size: **`187,389,777` bytes**
  - SHA-256: **`099d16c2b9bf87043ca94ab87fb5ec243525e9042b8599bafad115052088d795`**
  - Verified bundled `assets/flutter_assets/assets/stations.txt` (`8,989` valid) and `trains.txt` (`6,176` valid).
  - Local/private only — never published publicly.
- **Note**: Original `source/lib/settings.dart` and `source/lib/local_models.dart` remain untouched. P12 has **not** been started.
