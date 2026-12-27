# TatkalPro Mobile v1.0.25 — P9 Baseline (Batches 1–6)

**27 December 2026 · Commit base: `70a7f86` · Verified backup: `backup/p8-batch5` (`fcf19d0`)**

[P9 inventory](P9_INVENTORY.md) · [P9 testing](P9_TESTING.md) · [Build status](BUILD_STATUS.md) · [P9 regions](evidence/p9_regions.tsv) · [P9 counts](evidence/p9_counts.json) · [Candidates](evidence/p9_candidates_regions.tsv) · [Recovery status](RECOVERY_STATUS.md)

---

## 1. Private Backup Milestone (`backup/p8-batch5`)

- Archive: `TatkalPro_Mobile_v1.0.25_P8_Batch5_Recovery.zip` (`155,653,644` B, SHA-256 `368972228d9d7baf54a7aef2edb81657c00a978e0461d5074ed621020c426846`).
- Split into 4 × 40 MiB parts and pushed to private `RosendoGaylord/TatkalPro-Recovery-Backup` branch **`backup/p8-batch5`** (`fcf19d085d21af6ba733631c16716632ecac9809`).
- Independently cloned, verified part SHA-256s, reassembled (`155,653,644` B), verified original SHA-256, and passed `unzip -tq`.

---

## 2. Batch 2 — Actual Persistence Logic (`source/lib/persistence.dart`)

All `14` new P9 regions passed exact `libapp.so` SHA-256 checks ([p9_regions.tsv](evidence/p9_regions.tsv)).

- **`R7019`**: Secure storage key = **`'cfg_secure'`** (holds the 23-field settings JSON map).
- **`R7022`**: `flutter_secure_storage` write payload (`key`, `value`, `options`, `write`).
- **`R7023`**: `AndroidOptions` map — `encryptedSharedPreferences` (`'true'`/`'false'`), `resetOnError`, `keyCipherAlgorithm: 'RSA_ECB_PKCS1Padding'`, `storageCipherAlgorithm: 'AES_CBC_PKCS7Padding'`, `sharedPreferencesName`.
- **`R7026`**: Encodes the exact 23-field settings schema (`u`, `p`, `f`, `t`, `dd`, `tr`, `cl`, `q`, `mo`, `pm`, `cn`, `ce`, `cv`, `cna`, `ui`, `nb`, `wv`, `bv`, `wf`, `um`, `md`, `sd`, `pax` — matches P3 `settings.dart`).
- **Callers of `R7023`**: `R8614`, `R16884`, `R17539` (license key **`'tp_license_v1'`** preserved untouched; no bypass or credential extraction).
- **`shared_preferences_android`**: Pigeon `SharedPreferencesApiRegistrar` (`R14557`, prefix `'flutter.'`, `getAll`, `setInt`, `setString`, `remove`).
- **Plugin diagnostics (`R18468`)**: Confirms 5 native Flutter plugins: `path_provider_android`, `shared_preferences_android`, `url_launcher_android`, `webview_flutter_android` (plus `flutter_secure_storage` via `R7023`).

---

## 3. Batches 3 & 4 — Separate Recovery Flutter Project (`flutter_app/`)

Created **separately** under [flutter_app/](flutter_app/) (preserving `source/` untouched) using **Flutter `3.50.0`** (Dart `3.14.0`).

- **Reconstructed manifest facts (`decoded_manifest.xml`)**: `package="com.jpttechnologies.tatkalpro"`, `versionCode="517805"`, `versionName="1.0.25"`, `minSdkVersion="26"`, `targetSdkVersion="36"`, `compileSdkVersion="37"`, permissions `INTERNET`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `REQUEST_INSTALL_PACKAGES`.
- **Reconstructed configuration**: `flutter_app/pubspec.yaml` (`version: 1.0.25+517805`) is **clearly labelled as reconstructed** (original `pubspec.yaml` is not recoverable from the APK).
- **6 executable Flutter widgets** (explicitly documented as **reconstructed executable UI representations**, NOT exact original source or pixel-for-pixel parity):
  1. `HomeScreen` (`dUg` `R8519`/`R8535`)
  2. `JourneyPlannerScreen` (`dUg` `R8565`/`R8572`)
  3. `PassengerFormScreen` (`bHg` `R7061`/`R7063`)
  4. `TrainSearchScreen` (`jIg` `R7736`/`R7778`/`R7787`)
  5. `StationPickerScreen` (`dUg` `R8572`, synthetic fixture list)
  6. `LiveSeatsSummarySheet` (`fUg` `R8852`/`R8853`/`R8854`/`R8855`/`R8745`, `Radius.circular(12.0)`, `fontSize: 15.0`, `Expanded(flex: 1)`, pop-before-save ordering)

---

## 4. Batch 5 — Candidate Libraries (`eUg`, `mUg`, `vTg`)

- **`mUg` (`Fya`, `Eya` — `2` distinct regions)**: **Passenger JS-injection serializers** — `R6823` (`480` B: `{name,age,gender,berth,catering,cateringRaw}`) and `R6848` (`524` B: expands `'M'`/`'F'` → `'Male'`/`'Female'`, else `'Transgender'`). Reconstructed in `source/lib/persistence.dart`.
- **`eUg` (`kya`, `iya`, `_jya@721507838` — `11` distinct regions)**: **Licence / Purchase & Support** — `R8741` (`https://tatkalpro-android-buy.netlify.app/`, `?did=`); support email/phone URLs redacted from public TSVs/docs.
- **`vTg` (`rya` — `12` distinct regions)**: **Help / User Guide & Support Links** — `R11240` (`https://tatkalpro-android.netlify.app/`), `R11244` (`https://tatkalpro-android.netlify.app/#howto`); support email/phone URLs redacted.
