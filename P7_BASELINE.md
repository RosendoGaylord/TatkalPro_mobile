# TatkalPro Mobile v1.0.25 — P7 Baseline (Batch 1 & Batch 2)

**27 December 2026 · Anchor: `PP[11073]` / `R8851` / `R8789` · Commit base: `445fa81`**

[P7 inventory](P7_INVENTORY.md) · [P7 testing](P7_TESTING.md) · [P7 regions](evidence/p7_regions.tsv) · [App libs](evidence/p7_app_libs.tsv) · [Screen functions](evidence/p7_screen_functions.tsv) · [Recovery status](RECOVERY_STATUS.md)

---

## 1. Private Backup Milestone (`backup/p6-batch3`)

Because `uploads.github.com` returned `HTTP 401: Bad credentials` on Release asset uploads, the cumulative P6 Batch 3 recovery archive (`TatkalPro_Mobile_v1.0.25_P6_Batch3_Recovery.zip`, `153,376,834` B, SHA-256 `aa713ae49fee3c1e8faab9f2738995e100e3d180487fdaeb7fa58aa92e83d629`) was split into four 40 MiB parts and pushed to the private repository `RosendoGaylord/TatkalPro-Recovery-Backup` on branch **`backup/p6-batch3`** (commit `4ad5abf080f451ad31dccdc63374e28b12b1ef90`).

- Independent clone, part checksum check, reassembly, original SHA-256 verification, and `unzip -t` all passed.
- Existing `main` branch (`6468e9296c704de7dbc5d5bd9e141ec0d459d268`) and `p5-recovery` release remain untouched.

---

## 2. Anchor Trace: `PP[11073]`, `R8851`, `R8789` (`fUg`)

All target ARM64 regions were re-read directly from `libapp.so` and verified byte-for-byte against `p1/dart/regions.tsv` SHA-256 digests (see [p7_regions.tsv](evidence/p7_regions.tsv)):

| Region | Address Range | Bytes | `func_id` | Role | Verification Status |
| :--- | :--- | ---: | :--- | :--- | :--- |
| **`R8789`** | `0x467bf0..0x467e1c` | `556` | — | Live Seats session setup & JS bridge registration (`_mya@706296674`, `fUg`) | `sha256_and_capstone_static` + Dart behavioral checks (`seats_screen_state.dart`) |
| **`R8851`** | `0x46abd0..0x46ac8c` | `188` | `3004` | Console filter: logs messages containing `'TatkalPro'` prefixed with `'SEATS PAGE: '` | `sha256_and_capstone_static` + Dart behavioral checks |
| **`R8850`** | `0x46aacc..0x46abd0` | `260` | `2998` | Navigation filter: allows `'http'`, `'https'`, and **empty/unparseable scheme** (`PP[11071]`), prevents others (`PP[11072]`) | `sha256_and_capstone_static` + Dart behavioral checks + `R17470` integration |
| **`R14712`** | `0x5f1108..0x5f1110` | `8` | `118` shared IDs | Shared no-op JS bridge stub (`mov x0, x22; ret` → returns Dart `null`) | **Unicorn ARM64 emulated** (`X0=X22`) + Dart check |
| **`R1247`** | `0x26e704..0x26e750` | `76` | `496,1737,2996,3052,3263` | Controller/session setter closure | `sha256_and_capstone_static` + Dart check |
| **`R8848`** | `0x46aa34..0x46aa70` | `60` | `2997` | Dispatches to `R8849` (`0x46aa70`) on `Sya@qUg` (`cid 1512`) | `sha256_and_capstone_static` (callee semantics open) |
| **`R8852`** | `0x46ac8c..0x46b75c` | `2,768` | `3005` | Live Seats summary/header builder (`' · '`, `' → '`, `'Class'`, `'Quota'`, `'Seats'`, `'—'`) | Static literal index only (widget tree not reconstructed yet) |

### Verified Pool Literals (`graph.tsv` UTF-16-BE)

- `R8789` bridge registrations (`PP[11058/11060/11062/11064/11066]` → `R14712`):
  - `PP[11059]` = `'NativeTapBridge'`
  - `PP[11061]` = `'StatusBridge'`
  - `PP[11063]` = `'AssistBridge'`
  - `PP[11065]` = `'CaptchaImageBridge'`
  - `PP[11067]` = `'UrlChangeBridge'`
- `R8851`: `PP[6617]` = `'TatkalPro'`, `PP[11073]` = `'SEATS PAGE: '`
- `R8850`: `PP[31]` = `''`, `PP[528]` = `'http'`, `PP[74]` = `'https'`, `PP[11071]` = `NavigationDecision.navigate`, `PP[11072]` = `NavigationDecision.prevent`

---

## 3. Confirmed App-Owned Short Libraries (Batch 2)

Tracing string anchors through `regions.tsv` and `classes.json` isolated **9 confirmed app-owned short libraries** (`41` classes total — see [p7_app_libs.tsv](evidence/p7_app_libs.tsv)) and indexed **`161` `pool_functions.tsv` entries** across the screen/model classes (`_hya@dUg`: `52`, `_mya@fUg`: `39`, `_yya@hUg`: `36`, `_aya@bUg`: `17`, `Sya@qUg`: `12`, `Qya@qUg`: `2`, `Rya@qUg`: `2`, `Pya@qUg`: `1` — see [p7_screen_functions.tsv](evidence/p7_screen_functions.tsv)).

---

## 4. Android `dm0.l` Recovery (`DeviceChannelHandlers.java`)

[DeviceChannelHandlers.java](source/android/com/jpttechnologies/tatkalpro/DeviceChannelHandlers.java) reconstructs the remaining three branches of `defpackage.dm0.l` (SHA-256 `2a71ff0aff14dd54078838233c4b21b9dc7caeb441dbf9db8746ecf411effcb7`):

- `launchIntent` (`tatkalpro/device`): `Intent.parseUri`, `CATEGORY_BROWSABLE`, `FLAG_ACTIVITY_NEW_TASK`, `upi:` chooser (`"Pay with"`), `ActivityNotFoundException` / generic fallback, and `PaymentKeepAlive` foreground service + `b60(true)`.
- `tap` (`tatkalpro/native_tap`): visible `GeckoView` lookup across `v60.g` with `MainActivity.m(decorView)` DFS fallback, density-scaled `MotionEvent.ACTION_DOWN` / `ACTION_UP` (`+80ms`) dispatch and `recycle()`.
- `paymentDone` (`tatkalpro/native_tap`): `stopService(PaymentKeepAlive)`, `b60(false)`, `PaymentKeepAlive.i = false`, replies `Boolean.TRUE`.

This complements P5's `ChannelHandlers.java` (`rail`, `screen`, `image`). Differential JVM tracing directly against reference `dm0.class` bytecode remains **pending** — current evidence is APK-projection compilation + `100` synthetic offline behavioral trace lines.
