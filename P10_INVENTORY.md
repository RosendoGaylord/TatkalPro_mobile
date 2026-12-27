# TatkalPro Mobile v1.0.25 — P10 Inventory Summary

**27 December 2026 · See [FEATURE_RECOVERY_MATRIX.md](FEATURE_RECOVERY_MATRIX.md) for per-feature breakdown**

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P10 baseline](P10_BASELINE.md) · [P10 testing](P10_TESTING.md) · [Screen regions (27)](evidence/p10_screens_regions.tsv) · [P9 counts JSON](evidence/p9_counts.json)

| Category | Count | Notes |
| :--- | ---: | :--- |
| Identified app `pool_functions` refs → distinct regions | `459` → **`407`** | `11` confirmed app-core + `3` resolved app libs (`mUg`, `eUg`, `vTg`) |
| Statically analyzed regions (P7–P9 baseline + P10 screen pass) | `55` + `27` string-bearing | P10 covers `hUg`, `bUg`, `xUg`, `kIg`, `eUg`, `vTg` (some overlap with `eUg`/`vTg` in P9) |
| Reconstructed offline Dart modules (`source/lib/`) | `7` (P6–P9) | Unchanged & passing regression |
| Reconstructed Android Java files (`source/android/`) | `10` (P4–P7) | Unchanged (`322` + `99` + `100` = `521` diff JVM lines, `0` diff) |
| Executable Flutter screens/widgets (`flutter_app/lib/screens/`) | **`7`** | Added `PassengersScreen` (list + add/edit) alongside the 6 P9 widgets |
| Connected state/data layers (`flutter_app/lib/`) | **`2`** | `AppStateController` (`cfg_secure` schema) + `CatalogLoader` (`stations`/`trains`) |
| Placeholder / unrecovered screens | **`10+`** | `hUg`, `bUg`, `xUg`, `kIg`, `ZGg`, `qUg`, `eUg` full UI, `vTg` full UI, `nv0.l`, `RailHelperService` |
| Fully end-to-end recovered features (incl. real plugins + live backend) | **`0`** | Honest audit: tests use `InMemorySecureStore` & synthetic fixtures |
