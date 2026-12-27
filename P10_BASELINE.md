# TatkalPro Mobile v1.0.25 — P10 Baseline (Batches 1–6)

**27 December 2026 · Commit base: `b5f4e07` · Verified backup: `backup/p9-batch6` (`3108e4b`)**

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P10 inventory](P10_INVENTORY.md) · [P10 testing](P10_TESTING.md) · [Build status](BUILD_STATUS.md) · [Screen evidence](evidence/p10_screens_regions.tsv) · [Recovery status](RECOVERY_STATUS.md)

---

## 1. Private Backup Milestone (`backup/p9-batch6`)

- Archive: `TatkalPro_Mobile_v1.0.25_P9_Batch6_Recovery.zip` (`156,485,677` B, SHA-256 `8dca9e871b98a6d0e3b7999203375c4097d9ea1bb6abe9dba53f6955369c4f24`).
- Split into 4 × 40 MiB parts and pushed to private `RosendoGaylord/TatkalPro-Recovery-Backup` branch **`backup/p9-batch6`** (`3108e4bec4a24d7522bf58e1ea21e6f370e29313`).
- Independently cloned, verified 4-part checksums, reassembled (`156,485,677` B), verified original SHA-256, and passed `unzip -tq`.

---

## 2. Storage Caller Chain & Flutter State Integration (Batch 3)

Verified call chain linking Live Seats selection (`R8855`) to persistent `cfg_secure` storage:

`R8854` (tap) → `R6759` (pop) → `R8855` (save) → `R16883` (`Rxa@aUg`) → **`R7019`** (`'cfg_secure'`) → **`R16884`** → **`R7023`** (`AndroidOptions`) + **`R7022`** (`write`) + **`R7026`** (23-field settings JSON).

- `R17539` (`'tp_license_v1'`) shares `R7023` and remains untouched (no bypass).
- Connected to `flutter_app/` via [AppStateController](flutter_app/lib/state/app_state.dart) (`ChangeNotifier`), preserving `InMemorySecureStore` strictly as an offline test fixture.

---

## 3. Original Asset Parser & Catalog Integration (Batch 4)

- Verified original APK assets without committing raw blobs to the public repo:
  - `assets/stations.txt`: **`8,989`** valid `CODE|Name` entries (`134,573` B).
  - `assets/trains.txt`: **`6,176`** valid `NUMBER|Name` entries (`197,402` B).
- Implemented [CatalogLoader](flutter_app/lib/data/catalog_loader.dart) (`parseStations`, `parseTrains`, `filterStations`, `filterTrains`, `loadBundledStations`, `loadBundledTrains`). Returns empty list if assets are not staged locally — **never silently substitutes fake runtime data**.
- Synthetic fixtures live strictly under [flutter_app/test/fixtures/synthetic_catalog.dart](flutter_app/test/fixtures/synthetic_catalog.dart).

---

## 4. Pushed Route Refresh Fix & Remaining Screen Analysis (Batch 5)

- **Fixed P9 integration defect**: Wrapped every pushed `MaterialPageRoute` (`JourneyPlannerScreen`, `PassengersScreen`, `HomeScreen`) in `ListenableBuilder(listenable: widget.state, ...)`. Returning from `StationPickerScreen`, `TrainSearchScreen`, or `LiveSeatsSummarySheet` now **immediately updates already-pushed routes** (verified by integration tests!).
- Added [PassengersScreen](flutter_app/lib/screens/passengers_screen.dart) (`bHg` `R7080` subtitle format) and upgraded `PassengerFormScreen` with edit mode (`initialPassenger`) and `TrainSearchScreen` with catalog filtering.
- Removed hardcoded `'AVAILABLE-0024'` runtime default from `main.dart` (now passes `rawAvailability: ''`).
- Verified **`27` string-bearing regions** across `hUg`, `bUg`, `xUg`, `kIg`, `eUg`, and `vTg` in [p10_screens_regions.tsv](evidence/p10_screens_regions.tsv) (contact email/phone redacted).
