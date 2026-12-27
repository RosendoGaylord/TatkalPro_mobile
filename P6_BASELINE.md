# TatkalPro Mobile v1.0.25 — P6 Baseline

**P6 · 27 December 2026 · Partial source recovery (GeckoView lifecycle & channel routing)**

[Verification guide](P6_TESTING.md) · [Android class ledger](evidence/p6_android_classes.tsv) · [Dart region ledger](evidence/p6_dart_regions.tsv) · [GeckoView trace log](evidence/p6_gecko_trace.log) · [P5 status](RECOVERY_STATUS.md)

This checkpoint restores the verified P5 recovery archive (`151,487,722` bytes, SHA-256 `97990063b85b5cfedbc4ba8b7557769c93312859941d687885fd4dd776c42d4d`, all `15,708` `P5_SHA256SUMS` entries verified), reproduces the full P1–P5 offline regression suites, and adds a verified **P6 GeckoView batch** covering Android `PlatformView` attachment/detachment, session lifecycle, WebExtension port messaging, navigation policy, crash/reopen recovery, `tatkalpro/gecko` MethodChannel dispatch, and the corresponding Dart client/registry bridge.

> **Note on provisional prior-session P6 figures:** Intermediate counts reported from an interrupted session (134 GeckoView comparisons, 522 Dart test cases / 1,974 steps, 72 session creation comparisons) were **not** present in the P5 archive or git branch and are **not** counted here. All P6 counts below were reproduced from verified source and reference bytecode in this session.

---

## 1. Recovered P6 Components

| Component | Original Reference | Reconstructed Source | Recovery Method | Verification Status |
| :--- | :--- | :--- | :--- | :--- |
| **`GeckoViewFactory`** | `defpackage.e60` (`4cf77387...b91f`), registered in `u00.smali:1932` for `tatkalpro/geckoview` | [GeckoViewFactory.java](source/android/com/jpttechnologies/tatkalpro/GeckoViewFactory.java) | Smali + translated JVM bytecode | **Verified** (APK API compile + 322-line differential JVM trace, 0 diffs) |
| **`GeckoPlatformView`** | `defpackage.l60` (`20094c5b...b47c`) | [GeckoPlatformView.java](source/android/com/jpttechnologies/tatkalpro/GeckoPlatformView.java) | Smali + translated JVM bytecode | **Verified** (view backend `2`, active/focused, guarded stale-view disposal) |
| **`GeckoSessionHolder`** | `defpackage.u60` (`1267d5dc...fa4e`) | [GeckoSessionHolder.java](source/android/com/jpttechnologies/tatkalpro/GeckoSessionHolder.java) | Smali + translated JVM bytecode | **Verified** (default URL `about:blank`, 200-item bounded WebExtension queue, port-clear on exception) |
| **`GeckoLifecycle`** | `v60`, `c60`, `d60`, `f60`, `g60`, `h60`, `i60`, `j60`, `k60`, `nq` (`0x1b`/`0x1c`/`0x1d`) — all 13 SHA-256 digests in [p6_android_classes.tsv](evidence/p6_android_classes.tsv) | [GeckoLifecycle.java](source/android/com/jpttechnologies/tatkalpro/GeckoLifecycle.java) | Smali + translated JVM bytecode | **Verified** (runtime init, session reuse, 8-scheme allowlist + `navRequest`, crash/kill reopen, all 6 WebExtension message types, 8 `tatkalpro/gecko` methods, 20s eval timeout) |
| **`GeckoSessionClient`** | `libapp.so` `R16319` (`0x61c67c..0x61c860`, 484 B); `PP[10283..10287]`, `cid 667/685/686` | [gecko_bridge.dart](source/lib/gecko_bridge.dart) | Static ARM64 disassembly + Dart offline tests | **Partially verified** (31 Dart VM & compiled-exe checks; Unicorn ARM64 probe for `R16319` not yet executed) |
| **`GeckoViewRegistry` / descriptor** | `libapp.so` `R11217` (`0x5193f0..0x5194d0`), `R11222` (`0x519878..0x51993c`), `PP[13298]` | [gecko_bridge.dart](source/lib/gecko_bridge.dart) | Static ARM64 disassembly + Dart offline tests | **Partially verified** (registry contract & constants verified; full Flutter `PlatformView` widget tree not yet reconstructed) |
| **Handler registration** | `libapp.so` `R8841` (`0x46a48c..0x46a504`, 120 B), `PP[10285]` | Documented in [p6_dart_regions.tsv](evidence/p6_dart_regions.tsv) | Static ARM64 disassembly | **Inferred / static only** (flag-guarded `setMethodCallHandler` registration) |

---

## 2. Verified Key Behaviors

- **View attachment/detachment (`l60`)**: Attaches session with `setViewBackend(2)`, `setActive(true)`, `setFocused(true)`. On `dispose()`, clears `holder.view` **only** when `holder.view == this.view` (stale views do not clobber a newer attached view), then unconditionally calls `releaseSession()`.
- **Session creation & reuse (`v60.b`)**: Reuses cached `GeckoSession` by `sid`; lazily creates `GeckoRuntime` (debuggable flag controls `remoteDebuggingEnabled` and `consoleOutput`, JS always enabled, built-in extension `resource://android/assets/tpext/` / `tatkalpro@jpttechnologies.in`); queues extension attach and early `load` calls until `onExtensionReady`.
- **Session disposal (`nq.l` `dispose`)**: Removes session from map, completes all pending `eval` callbacks with `null`, releases view if attached, closes session, replies `true`.
- **Navigation scheme policy (`v60.d` / `i60`)**: Allows empty scheme, `http`, `https`, `about`, `data`, `blob`, `javascript`, `resource`, and `moz-extension`. Disallowed schemes deny immediately when the Flutter channel is null, otherwise emit `navRequest` and map only `Boolean.TRUE` to `ALLOW`.
- **Process crash / kill reopen (`h60` / `v60.e` / `c60`)**: Logs payment-active warning when `PaymentKeepAlive.i` is true, posts reopen task (close if open, reopen on runtime, reset extension flag, attach/queue, re-attach view if present, reload `currentUrl`, catch & log `reopen failed`).
- **WebExtension port messaging (`j60` / `u60.a`)**: Handles `ready` (drain bounded 200-item queue), `frame` (send `{"t":"go","mode":...}`), `res`, `log`, `loc`, `ch`, and disconnects safely only for matching port references.
- **Dart `tatkalpro/gecko` error handling (`R16319`)**: Short-circuits to `null` when disposed except for `dispose`; catches `MissingPluginException` (`cid 685` / `Fda`) silently as `null`; catches `PlatformException` (`cid 686` / `Eda`), logs `WEBVIEW: engine $method failed: ${e.message}`, and returns `null`; rethrows other exceptions.

---

## 3. R8 Bytecode Observations

- R8 eliminated explicit `<init>()V` methods on `e60` and `t60` (callers invoke `super.<init>()` directly on the allocated instance). The temporary compile-time projection (`p6/scripts/gecko/Index.java`) and reference fixture (`p6/scripts/gecko/Fixtures.java`) synthesize empty constructors solely for `javac` compilation and harness instantiation without modifying `p4/android/classes.jar`.

---

## 4. Remaining Unrecovered / Open Items

- **Android**: `t60` (`PromptDelegate` alert/button/choice/text dialogs), `RailHelperService` remaining methods, `PaymentKeepAlive` full timeout switch (`i3.smali`), and remaining `tatkalpro/device`, `tatkalpro/native_tap`, and `tatkalpro/railhelper` branches.
- **Dart**: Widget trees, state transitions, GeckoView event receiver dispatch (`pageStarted`, `pageFinished`, `console`, `navRequest`, `channel`), and `R16319` Unicorn ARM64 emulation probe.
- **Full build**: Original Flutter `pubspec.yaml` / Gradle configuration, signing keys, and backend/server source remain outside this recovery. No claim of 100% source recovery or device runtime parity.
