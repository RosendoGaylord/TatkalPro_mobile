# Reproducing P6

## Public Dart Subset

From the recovery branch root with standalone Dart `3.14.3` (`source /opt/recovery-tools/env.sh`):

```bash
python3 prepare_assets.py /path/to/TatkalPro_1.0.25.apk
cd source
dart-3.14.3 analyze lib test
dart-3.14.3 test/verify.dart
dart-3.14.3 test/models.dart
dart-3.14.3 test/p3.dart
dart-3.14.3 test/p5.dart
dart-3.14.3 test/p6.dart
dart-3.14.3 compile exe test/p6.dart -o /tmp/tatkal-p6
/tmp/tatkal-p6
```

Recorded output: [evidence/p6_verify.log](evidence/p6_verify.log).

## Private Archive P6 GeckoView Verification

In the extracted working copy of `TatkalPro_Mobile_v1.0.25_P6_Recovery.zip` with `tools/jvm4` populated (`asm-9.8.jar`, `asm-tree-9.8.jar`, `asm-commons-9.8.jar`, `android-all-10-robolectric-5803371.jar`):

```bash
sha256sum -c P6_SHA256SUMS
bash p6/scripts/gecko/test.sh
```

### Verified Results (27 December 2026)

| Suite | Result | Notes |
| :--- | :--- | :--- |
| P5 archive integrity | **PASS** | `151,487,722` bytes, SHA-256 `97990063...42d4d`, `P5_SHA256SUMS` (`15,708` entries) verified |
| P4 full verification (`p4/scripts/test.sh`) | **PASS** | Java compile, `redact=750`, `matches=80`, `fixed=5`, `119` traces, `12` session traces |
| P5 full verification (`p5/scripts/verify.sh`) | **PASS** | `10` ranges / `991` addrs, `8,538` pool values, `115` P1, `434+83` P2, `486+50` P3, `378` P5 pairs (VM + exe), `142` Java traces, `334` Dart→Java bridge cases |
| P6 Java compile (APK projection) | **PASS** | 4 files (`GeckoViewFactory`, `GeckoPlatformView`, `GeckoSessionHolder`, `GeckoLifecycle`) compiled cleanly against `android-all-10-robolectric-5803371.jar` + projected `classes.jar` |
| P6 reference class SHA-256 check | **PASS** | All 13 classes (`e60`, `l60`, `u60`, `v60`, `c60`, `d60`, `f60`, `g60`, `h60`, `i60`, `j60`, `k60`, `nq`) verified |
| P6 GeckoView differential JVM trace | **PASS** | **322 identical trace lines** (`diff -u reference.log review.log` empty) across 10 sections: `factory`, `view_lifecycle`, `runtime_init`, `extension_queue`, `holder_queue`, `navigation`, `progress_eval`, `crash_reopen`, `port_messaging`, `method_channel` |
| P6 Dart `gecko_bridge.dart` | **PASS** | `dart-3.14.3 analyze lib test` clean; **31 checks passed** in both Dart VM and compiled native Linux executable |

## Test Boundaries

- All Android/Gecko/JSON/Handler/Log calls in `p6/scripts/gecko/test.sh` use deterministic synthetic test doubles under `p6/scripts/gecko/stubs/`. No device, real GeckoView engine, network endpoint, payment flow, or live service is executed.
- The `p6/source/lib/gecko_bridge.dart` checks validate static disassembly findings (`R16319`, `R11217`, `R11222`, `R8841`) against synthetic async channel handlers. Unicorn ARM64 emulation for `R16319` is not yet included.
- Full trace log: [evidence/p6_gecko_trace.log](evidence/p6_gecko_trace.log).
