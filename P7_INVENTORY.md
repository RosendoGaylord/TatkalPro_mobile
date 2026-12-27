# TatkalPro Mobile v1.0.25 — P7 Application Source Inventory

**P7 Preparation · 27 December 2026**

[Machine-readable inventory](evidence/p7_app_inventory.tsv) · [Remaining Android branches](evidence/p6_android_remaining.tsv) · [P6 baseline](P6_BASELINE.md) · [Recovery status](RECOVERY_STATUS.md)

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

Top obfuscated short-lib clusters (`SPg` 61, `nIg` 52, `nVg` 44, `fHg` 42, `IIg` 39, `hIg` 31, `dRg` 29) remain unclassified until traced by call graph and string anchors (see [p7_app_inventory.tsv](evidence/p7_app_inventory.tsv)). Known app-cluster anchor discovered in P6 Batch 3: library **`TTg`** contains the GeckoView Dart wrapper classes (`vxa`, `wxa`, `uxa`, `txa`).

---

## 2. Individual Component Status

| Status | Components |
| :--- | :--- |
| **Verified (offline)** | Catalog loading & parsing (`recovered.dart`), local passenger/history/seat-board models (`local_models.dart`), settings & migration (`settings.dart`), rail data parsers (`rail_data.dart`), GeckoView transport (`gecko_bridge.dart`, `R16319`), GeckoView controller & events (`gecko_controller.dart`, 20 regions), `NavigationDecision` / `ViewHitTestBehavior` enums (`PP[11071]`/`PP[11072]`/`PP[13322]`/`PP[20915]`), Android GeckoView lifecycle (13 DEX classes, 322 diff lines), Android `GeckoPromptDelegate` (8 DEX classes, 99 diff lines), `MainActivity` DFS/QR share (`P4`), `PaymentKeepAlive` lifecycle & `b60` (`P4`), `RailText` (`P4`), `ChannelHandlers` `rail`/`screen`/`image` (`P5`). |
| **Partial** | `platform_replay.dart` (`P5`, injected replies), `tatkalpro/device` (`dm0.l` — `launchIntent` open), `tatkalpro/rail` (`yv0.l` — `p11` worker internals open), `MainActivity` (wiring in `u00.smali`), `PaymentKeepAlive` (`i3.smali` timeout switch `0..29` open), `RailHelperService` (only `b`/`d` recovered). |
| **Static / Inferred only** | `R11227` closure body (`uJ@xLg` / `R3714` named args `NEb`/`OEb`), P5 screen-state flag fragment, `assets/tpext/*.js` (extracted byte-for-byte; integration unverified). |
| **Unrecovered (P7 Priority)** | UI screens & widget trees (login, train search, seat board, booking flow, PNR status, settings, wallet — strings indexed in `pool.json`), state management & navigation controller, local secure storage backend, `tatkalpro/native_tap` (`tap` x/y dispatch), `tatkalpro/railhelper` (`nv0.l`, 5,501 Smali lines). |
| **Out of scope** | Original Flutter/Gradle build configuration & `pubspec.yaml`, release signing key, remote server/backend source. |

---

## 3. Recommended P7 Sequence

1. **Cluster `TTg` and neighbors** (`R11226`/`R11227`/`R3714`, `SEATS PAGE:` at `PP[11073]`) to reconstruct the browser/seats screen controller and widget tree.
2. **Trace `local_models.dart` & `settings.dart` callers** through `dispatch_calls.tsv` to identify the app state management and navigation layer.
3. **Recover `tatkalpro/device` (`launchIntent`) & `tatkalpro/native_tap` (`tap`)** from `dm0.l`, plus `i3.smali` timeout cases (`0..29`), using the existing ASM differential JVM harness pattern.
4. **Recover `tatkalpro/railhelper` (`nv0.l`) & remaining `RailHelperService` methods** offline with synthetic accessibility/service doubles (no live apps or services).
5. **Preserve unverified/obfuscated items explicitly** — never claim 100% parity or invent replacement logic.
