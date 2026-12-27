# TatkalPro Mobile v1.0.25 — P7 Application Source Inventory (Batches 1–5)

**27 December 2026 · Evidence-based classification (no fabricated recovery %)**

[P7 baseline](P7_BASELINE.md) · [P7 testing](P7_TESTING.md) · [Core libs](evidence/p7_core_libs_summary.tsv) · [Expanded libs (127 classes)](evidence/p7_app_libs_expanded.tsv) · [Dedup regions (271)](evidence/p7_core_regions_dedup.tsv) · [Android remaining](evidence/p6_android_remaining.tsv)

No defensible overall recovery percentage can be computed from raw ARM64 region counts (`18,767`) or class counts (`4,249`) because R8/Dart AOT obfuscation merges application code, Flutter framework internals, and third-party packages into short-named libraries.

---

## 1. Snapshot Class Classification (`p1/dart/classes.json`, total = `4,249`)

| Category | Classes | Notes |
| :--- | ---: | :--- |
| `dart_sdk` (`dart:*`) | `1,181` | Dart runtime and standard libraries |
| `vm_internal` (empty lib) | `43` | Dart VM internal representations |
| `flutter_framework_named` | `13` | Un-obfuscated framework classes retained names |
| `third_party_named` | `2` | `package:meta` |
| `obfuscated_short_lib` (`604` libs) | `3,010` | Mixes TatkalPro app code, obfuscated Flutter, and third-party packages |

---

## 2. Core App-Owned Short Libraries (`9` libs · `41` classes · `271` distinct `pool_functions` regions)

*(Prior `p7_screen_functions.tsv` held `161` function references deduplicated to **`133`** distinct ARM64 regions; adding `ZGg`, `xUg`, `kIg`, and `TTg` yields **`271`** distinct regions.)*

| Short Lib | Classes | Func Refs | Distinct Regions | Identified Screen / Role (from verified strings & refs) |
| :--- | ---: | ---: | ---: | :--- |
| **`dUg`** | `3` | `52` | `48` | **Home / Journey Planner & Booking Mode** (`manual`/`auto`, `IRCTC OLD`/`NEW`/RailOne notice, `fromField`, support/howto links — phone number redacted in public TSV) |
| **`hUg`** | `3` | `36` | `32` | **Payment / QR & Card Selection Screen** (`share`/`save`/`fail`, `irctc.co.in`, `irctcipay`, `UPI`, `CREDIT_CARD`, `EWALLET_CC`, `DEBIT_CARD`, `EWALLET_DC`) |
| **`bUg`** | `3` | `17` | `13` | **Cancel PNR / Ticket Cancellation Screen** (`Cancel PNR `, `IRCTC says: `, `Refund shown: ₹`, passenger picker) |
| **`ZGg`** | `9` | `116` | `111` | **Automated Booking / Agent Runner Screen** (`PHONEPE`, `RAZORPAY`, injected JS PNR/status scripts, payment-started warning, `Restarting`) |
| **`xUg`** | `4` | `9` | `9` | **In-App Update / Install Permission Dialog** (`required`, `Allow "Install unknown apps"`) |
| **`qUg`** | `5` | `17` | `16` | **Seat Availability Scraper / Queue Controller** (`Checking ... of ...`, `IRCTC is busy — continuing in 10 s…`, DOM probe JS, `Refresh all`) |
| **`kIg`** | `3` | `18` | `17` | **PNR Status Lookup Screen** (`CNF`, `PNR is 10 digits...`) |
| **`fUg`** | `3` | `39` | `34` | **Live Seats Browser & Summary Sheet** (`SEATS PAGE: `, `Class`, `Quota`, `Seats`, `GENERAL`, `TATKAL` — controller & widget specs recovered) |
| **`TTg`** | `8` | `8` | `8` | **GeckoView Dart Wrapper** (`sid`, `navRequest`, `pageStarted`, `pageFinished`, `channel`, `msg`, `console`) |

### Newly Identified Neighbor Candidates (Expanded Inventory: `23` libs · `127` classes)

- **`bHg`** (`3` classes: `xr`, `_bya@31139957`, `::` — referenced by `ZGg`): **Passenger Add/Edit & Card Details** (`Add Passenger`, `Edit Passenger`, `Update Passenger`, `Berth`, `CREDIT_CARD`, `EWALLET_CC`).
- **`jIg`** (`6` classes: `lv`, `_nya`–`_qya@135213356`, `::` — referenced by `kIg`): **Train Number/Name Search** (`Enter a 5-digit train number`, `Train number or name`).
- Remaining `12` high-centrality neighbor libs (`cRg`, `TNg`, `JMg`, `zMg`, `RHg`, `WNg`, `DNg`, `TPg`, `JHg`, `wOg`, `hRg`, `yJg`) are logged as `shared_or_flutter_unclassified` in [p7_app_libs_expanded.tsv](evidence/p7_app_libs_expanded.tsv) (no app keywords observed in their sampled strings).

---

## 3. Component Status by Evidence Tier

| Tier | Components |
| :--- | :--- |
| **Differential binary verified** | Android GeckoView lifecycle (`13` classes, `322` diff lines), `GeckoPromptDelegate` (`8` classes, `99` diff lines), `DeviceChannelHandlers.java` (`dm0.l` `h=1`: `launchIntent`, `tap`, `paymentDone` — **`100` diff lines, `0` diff**), `R14712`/`R1247`/`R8850`(×8)/`R8851`(×2)/`R8854` (bounded Unicorn ARM64 execution — `13/13` PASS), P2/P3/P5/P6 ARM64-derived suites (`models.dart`, `p3.dart`, `p5.dart`, `p6_batch2.dart`). |
| **Reconstructed source + synthetic offline tests** | `recovered.dart` (catalogs), `gecko_bridge.dart` (`R16319`), `gecko_controller.dart` (`20` regions + `R17470` async), `seats_screen_state.dart` (`22` checks VM+exe), `seats_widgets.dart` (`40` checks VM+exe; color ARGBs kept as `PP[id]` refs), `MainActivity`, `PaymentKeepAlive`, `RailText`, `ChannelHandlers`. |
| **Static identification only** | `R8852`/`R8853`/`R8855`/`R8745` full multi-frame widget assembly, `R8848`/`R8849` (`Sya@qUg`), `R11227` closure (`uJ@xLg` / `R3714`), `assets/tpext/*.js` (`4` files extracted byte-for-byte), `bHg`/`jIg` candidates. |
| **Unrecovered** | Source reconstruction of `dUg`, `hUg`, `bUg`, `ZGg`, `xUg`, `qUg`, `kIg`, `bHg`, `jIg`; local secure storage backend; `i3.smali` timeout switch (`0..29`); `p11` worker internals; `tatkalpro/railhelper` (`nv0.l`, `5,501` Smali lines); `RailHelperService` accessibility walk. |
| **Out of scope** | Original Flutter/Gradle project files, `pubspec.yaml`, signing key, remote server source. |
