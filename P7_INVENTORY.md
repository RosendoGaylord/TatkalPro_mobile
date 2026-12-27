# TatkalPro Mobile v1.0.25 — P7 Application Source Inventory

**P7 Batch 2 · 27 December 2026**

[P7 baseline](P7_BASELINE.md) · [P7 testing](P7_TESTING.md) · [Machine-readable inventory](evidence/p7_app_inventory.tsv) · [App libs](evidence/p7_app_libs.tsv) · [Screen functions](evidence/p7_screen_functions.tsv) · [Remaining Android branches](evidence/p6_android_remaining.tsv) · [Recovery status](RECOVERY_STATUS.md)

No defensible overall recovery percentage can be computed from raw ARM64 region counts (`18,767`) or class counts (`4,249`) because R8/Dart AOT obfuscation merges application code, Flutter framework internals, and third-party packages into short-named libraries.

---

## 1. Snapshot Class Classification (`p1/dart/classes.json`, total = `4,249`)

| Category | Class Count | Notes |
| :--- | ---: | :--- |
| **`dart_sdk`** (`dart:*`) | `1,181` | Dart runtime and standard libraries (not app source) |
| **`vm_internal`** (empty lib) | `43` | Dart VM internal representations |
| **`flutter_framework_named`** (`package:flutter/*`) | `13` | Only un-obfuscated framework classes retained names (e.g. `MethodChannel`, `Fda`, `Eda`) |
| **`third_party_named`** (`package:*`) | `2` | `package:meta` |
| **`obfuscated_short_lib`** (604 libs) | `3,010` | **Mixes** TatkalPro app code, obfuscated Flutter framework code, and obfuscated third-party packages |

---

## 2. Confirmed App-Owned Short Libraries (`41` classes, `evidence/p7_app_libs.tsv`)

| Short Lib | Classes | Key Members / Role |
| :--- | ---: | :--- |
| **`ZGg`** | `9` | App-owned (`_Yxa`, `_Vxa`, `_Xxa`, `_ur`, `sr`, `_Wxa`, `_Txa`, `_Uxa`, `::`) |
| **`TTg`** | `8` | GeckoView Dart wrapper (`yxa`, `xxa`, `wxa`, `uxa`, `txa`, `zxa`, `vxa`, `::`) |
| **`qUg`** | `5` | Models/helpers (`Rya`, `Qya`, `Pya`, `Sya` `cid 1512`, `::`) — `17` `pool_functions` entries |
| **`xUg`** | `4` | Screen/controller (`cza`, `_dza`, `_eza`, `::`) |
| **`fUg`** | `3` | **Live Seats screen** (`lya`, `_mya@706296674` `cid 2846`, `::`) — `39` `pool_functions` entries; controller subset recovered in P7-B1 |
| **`dUg`** | `3` | Screen/controller (`gya`, `_hya@705413572` `cid 2848`, `::`) — `52` `pool_functions` entries |
| **`bUg`** | `3` | Screen/controller (`Zxa`, `_aya@722012503` `cid 2850`, `::`) — `17` `pool_functions` entries |
| **`hUg`** | `3` | Screen/controller (`xya`, `_yya@728508271` `cid 2844`, `::`) — `36` `pool_functions` entries |
| **`kIg`** | `3` | App-owned (`nv`, `_uya@136353387`, `::`) |

Other large short-lib clusters (`SPg` 61, `nIg` 52, `nVg` 44, `fHg` 42, `IIg` 39, `hIg` 31, `dRg` 29) remain unclassified until traced by call graph and string anchors (see [p7_app_inventory.tsv](evidence/p7_app_inventory.tsv)).

---

## 3. Individual Component Status

| Status | Components |
| :--- | :--- |
| **Verified (offline)** | Catalog loading & parsing (`recovered.dart`), local passenger/history/seat-board models (`local_models.dart`), settings & migration (`settings.dart`), rail data parsers (`rail_data.dart`), GeckoView transport (`gecko_bridge.dart`, `R16319`), GeckoView controller & events (`gecko_controller.dart`, 20 regions), `NavigationDecision` / `ViewHitTestBehavior` enums (`TTg`/`yIg`), **Live Seats browser controller (`seats_screen_state.dart`: `R8789`, `R8851`, `R8850`, `R14712` Unicorn-emulated, `R1247` — 22 Dart checks VM+exe)**, Android GeckoView lifecycle (13 DEX classes, 322 diff lines), Android `GeckoPromptDelegate` (8 DEX classes, 99 diff lines), `MainActivity` DFS/QR share (`P4`), `PaymentKeepAlive` lifecycle & `b60` (`P4`), `RailText` (`P4`), `ChannelHandlers` `rail`/`screen`/`image` (`P5`). |
| **Reconstructed (synthetic trace)** | `DeviceChannelHandlers.java` (`dm0.l`: `launchIntent`, `tap`, `paymentDone`) — compiles vs v1.0.25 APK projection; `100` synthetic offline trace lines (differential JVM trace vs `dm0.class` pending). |
| **Partial** | `platform_replay.dart` (`P5`, injected replies), `tatkalpro/rail` (`yv0.l` — `p11` worker internals open), `MainActivity` (wiring in `u00.smali`), `PaymentKeepAlive` (`i3.smali` timeout switch `0..29` open), `RailHelperService` (only `b`/`d` recovered), Live Seats screen (`fUg`: controller recovered; `R8852` widget tree open). |
| **Static / Inferred only** | `R11227` closure body (`uJ@xLg` / `R3714` named args `NEb`/`OEb`), `R8848`/`R8849` (`Sya@qUg`), `R8852` (2,768 B Live Seats summary/header builder), P5 screen-state flag fragment, `assets/tpext/*.js` (extracted byte-for-byte; integration unverified). |
| **Unrecovered (Next P7 Batches)** | Remaining UI screens & widget trees (`_hya@dUg`, `_aya@bUg`, `_yya@hUg`, `ZGg`, `xUg`, `kIg`), state management & navigation controller, local secure storage backend, `tatkalpro/railhelper` (`nv0.l`, 5,501 Smali lines), `RailHelperService` accessibility walk, `i3.smali` timeout switch (`0..29`). |
| **Out of scope** | Original Flutter/Gradle build configuration & `pubspec.yaml`, release signing key, remote server/backend source. |

---

## 4. Recommended Next Sequence (P7 Batch 3+)

1. **Differential JVM trace for `dm0.class`** covering `launchIntent`, `tap`, and `paymentDone` against `DeviceChannelHandlers.java`.
2. **Reconstruct `R8852` (Live Seats header/summary builder) and `R8848`/`R8849` (`Sya@qUg`)**, plus expand bounded Unicorn probes for `R8850`/`R8851`.
3. **Trace `_hya@dUg` (52 funcs), `_yya@hUg` (36 funcs), and `_aya@bUg` (17 funcs)** from [p7_screen_functions.tsv](evidence/p7_screen_functions.tsv) to identify each screen's controller, state transitions, and model/settings callers.
4. **Recover `i3.smali` timeout cases (`0..29`), `p11` worker internals, and `tatkalpro/railhelper` (`nv0.l`) / `RailHelperService`** offline with synthetic doubles.
5. **Preserve unverified/obfuscated items explicitly** — never claim 100% parity or invent replacement logic.
