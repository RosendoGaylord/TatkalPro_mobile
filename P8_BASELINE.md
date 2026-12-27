# TatkalPro Mobile v1.0.25 — P8 Baseline (Batches 1–5)

**27 December 2026 · Commit base: `a8717a7` · Verified backup: `backup/p7-batch5` (`4b58a32`)**

[P8 inventory](P8_INVENTORY.md) · [P8 testing](P8_TESTING.md) · [P8 regions](evidence/p8_regions.tsv) · [P8 counts](evidence/p8_counts.json) · [Expanded libs](evidence/p8_app_libs_inventory.tsv) · [Recovery status](RECOVERY_STATUS.md)

---

## 1. Private Backup Milestone (`backup/p7-batch5`)

- Archive: `TatkalPro_Mobile_v1.0.25_P7_Batch5_Recovery.zip` (`154,912,390` B, SHA-256 `eb216afa1775d45ac3a47c1da4b684c4b02e865af8e344c363668486b849cffe`).
- Split into 4 × 40 MiB parts and pushed to private `RosendoGaylord/TatkalPro-Recovery-Backup` branch **`backup/p7-batch5`** (`4b58a322f1c99942b06e00705eeb7c88881348a4`).
- Independently cloned, verified part SHA-256s, reassembled (`154,912,390` B), verified original SHA-256, and passed `unzip -tq`. Previous branches (`main`, `backup/p6-batch3`, `backup/p7-batch2`) remain untouched.

---

## 2. Batch 1 — Home Shell, Journey Planner (`dUg`) & `R8855` Callees

All `30` P8 target regions passed `libapp.so` SHA-256 verification against `p1/dart/regions.tsv` ([p8_regions.tsv](evidence/p8_regions.tsv)).

### Key `dUg` (`_hya@705413572`) Regions
- **`R8519` (`2,060` B)**: Home menu / drawer destinations — `'Booking agent'`, `'My bookings'`, `'Passengers'`, `'Payment'`, `'IRCTC account'`, `'Licence'`, `'User guide'`, `'Help'`.
- **`R8533` (`1,472` B, `fid=2825`)**: Home/planner card builder with closure `R8534` (`fref=35971`); verified doubles `0.25`, `0.18`, `22.0`, `0.85`, `11.0`.
- **`R8535` (`2,300` B)**: Setup readiness checklist — `'IRCTC account'` / `'Add your IRCTC login'`, `'Passengers'` / `'Add at least 1 passenger'` / `'<n> passenger'`, `'Payment'`, badges `'Ready'` / `'Incomplete'`.
- **`R8565` (`1,220` B, `fid=2847`)**: Booking mode/site selector card (`'bVf'`, doubles `0.1`, `13.0`, `11.0`); modes `R8555` (`'manual'`), `R8557` (`'auto'`); sites `R8561` (`'IRCTC NEW'`), `R8563` (`'IRCTC OLD'`), `R8559`/`R8564` (`'Booking through <site> is coming soon. Use IRCTC Old or New site for now.'`).
- **`R8572` (`1,132` B, `fid=2850`)**: From/To station picker row (`'fromField'`, `'toField'`, `'—'`, `'Select station'`, `'Check code'`, doubles `24.0`, `12.0`, closure `R8573` `fref=35996`).

### Independently Confirmed `R8855` Callees
| Region | Call PC | Bytes | Role |
| :--- | :--- | ---: | :--- |
| **`R6774`** | `0x46bb98` | `104` | `Navigator.pop` wrapper (tail-calls `R6775`, `656` B) |
| **`R8883`** | `0x46bba4` | `88` | Extracts 5 state fields & invokes `R8778` → `R8779` (`148` B, pipe-delimited `'|'` composite key) |
| **`R16883`** | `0x46bc9c` | `200` | Lazy `Rxa@aUg` context/async helper |
| **`R14830`** | `0x46bd00` | `96` | Lazy `late` field (`ldar` acquire load) + map lookup (`R7008`/`R14831`) |
| **`R87`** | `0x46bd5c` | `584` | Dart `_StringBase._interpolate` (`fid=55`) |
| **`R8787`** | `0x46bd68` | `160` | `showSnackBar` helper (null-guards context, builds `Text(msg)` + `SnackBar`) |

Reconstructed offline models & logic: [source/lib/journey_planner.dart](source/lib/journey_planner.dart).

---

## 3. Batch 2 — Passenger (`bHg`) & Train Search (`jIg`)

- **`bHg` (`74` funcs / `70` distinct regions)**: `R7061` (`'Add Passenger'`, `'Edit Passenger'`, `'Update Passenger'`, `'[a-zA-Z ]'`, `'Full Name (as on ID, max 16 letters)'`, `'Age'`, `'Gender'`, `'Berth'`, `'Catering'`); `R7063` (`'Enter the full name (at least 2 letters)'`, `'Enter age between 1 and 125'`); `R7080` (`'Age ' · '...'`); `R7044` (`'CREDIT_CARD'`, `'EWALLET_CC'`); `R7028` (card details correction prompt).
- **`jIg` (`48` funcs / `46` distinct regions)**: `R7736` (`13` coach codes: `ENG`, `L`, `H`, `A`, `B`, `M`, `E`, `C`, `S`, `GEN`, `D`, `UR`, `PC`); `R7778` (`'Enter a 5-digit train number'`); `R7787` (`'Train number or name'`, `'•'`); `R7803` (`'source'`, `'destination'`).

Reconstructed offline models & validators (synthetic records only): [source/lib/passenger_and_train_forms.dart](source/lib/passenger_and_train_forms.dart).

---

## 4. Batches 3 & 4 — App Shell, Plugin Interfaces & Assets

- **Root Shell (`R7840`, `1,516` B; `R8077`, `292` B)**: `'nav'`, `'Navigator Scope'`, `'TatkalPro'`, `'<Default WidgetsApp Shortcuts>'`.
- **Verified Plugin / Channel Interfaces**: `shared_preferences_android`, `path_provider_android`, `url_launcher_android` (Pigeon `UrlLauncherApi.launchUrl` / `openUrlInApp`), `plugins.flutter.io/webview`, `tatkalpro/geckoview`.
- **APK Asset Manifest (`13` non-sensitive files)**: `stations.txt` (`134,573` B), `trains.txt` (`197,402` B), `MaterialIcons-Regular.otf` (`14,620` B), `ink_sparkle.frag`, `stretch_effect.frag`, `AssetManifest.bin`, `FontManifest.json`, `NativeAssetsManifest.json`, `NOTICES.Z`, and `assets/tpext/{manifest.json,content.js,rzp.js,upi.js}`.
- **Clear distinction**: All P7–P8 Dart UI files are **offline Dart representation models and logic routines** (`0` executable Flutter widgets compiled).
