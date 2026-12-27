# TatkalPro Mobile v1.0.25 recovery

**P6 · 27 December 2026 · Partial source recovery**

[P6 baseline](P6_BASELINE.md) · [P6 testing](P6_TESTING.md) · [GeckoView Java](source/android/com/jpttechnologies/tatkalpro/GeckoLifecycle.java) · [GeckoView Dart](source/lib/gecko_bridge.dart) · [P5 Dart](source/lib/platform_replay.dart) · [Android handlers](source/android/com/jpttechnologies/tatkalpro/ChannelHandlers.java) · [Verification](RECOVERY_TESTING.md)

The recovery now contains **90 P1–P5 reconstructed Dart routines + 9 fragments**, **4 P6 Dart GeckoView regions** (2 implemented classes + 1 static handler note), **4 P4/P5 Android Java files + isolated RailText**, and **4 new P6 GeckoView Java files** verified against **13 SHA-256-checked original DEX classes**. The remaining Flutter screens, widget trees, `PromptDelegate` (`t60`), remaining Android handlers, and full build configuration remain open. The original APK, `main` branch, and releases remain unchanged. No original feature has been removed, disabled, or replaced.

## Recovery Summary by Phase

| Phase | Highlights | Verified Evidence |
| :--- | :--- | :--- |
| **P0** | Original APK (`103,904,589` B, SHA-256 `4c8de255...34de`), manifest, resources, DEX (`d12716ad...b035`), native libs (`libapp.so`, `libflutter.so`), assets | Re-verified APK & `classes.dex` digests; Dart `3.14.3` snapshot hash `6b959e9909a17b8e29b0663a6d99e646` matched |
| **P1–P3** | 81 Dart routines + 8 fragments: catalog, local models, settings, rail data parsers | `8,538` pool values, `115` P1 checks, `434+83` P2 checks, `486+50` P3 checks (reproduced) |
| **P4** | `MainActivity`, `PaymentKeepAlive`, `b60`, `RailText` | `750+80+5` text checks, `119` simulated traces, `12` session traces (reproduced) |
| **P5** | 90 Dart routines + 9 fragments; `ChannelHandlers` (`rail`, `screen`, `image`); 5 channels + 1 view | `378` Dart replay pairs (VM + exe), `142` JVM traces, `334` Dart→Java bridge cases, `15,708` archive checksums (reproduced) |
| **P6 (Batch 1)** | `GeckoViewFactory` (`e60`), `GeckoPlatformView` (`l60`), `GeckoSessionHolder` (`u60`), `GeckoLifecycle` (`v60`, `c60`–`k60`, `nq`); Dart `gecko_bridge.dart` (`R16319`, `R11217`, `R11222`) | 4 Java files compiled against APK API projection; **322 identical GeckoView JVM trace lines (0 diff)**; **31 Dart VM & compiled-exe checks** |

## Honest Boundaries & Unresolved Work

- Original Dart identifiers, comments, eliminated code, server-side source, and signing keys cannot be recovered from the release APK.
- Provisional intermediate P6 numbers mentioned prior to handover (134 GeckoView comparisons, 522 Dart cases / 1,974 steps, 72 session creation comparisons) were absent from the P5 archive and are **not** counted as completed.
- Next P6/P7 priorities: `t60` (`PromptDelegate`), remaining `tatkalpro/device` / `tatkalpro/native_tap` / `tatkalpro/railhelper` branches, Dart-side GeckoView event receivers (`pageStarted`, `pageFinished`, `console`, `navRequest`, `channel`), Unicorn ARM64 probe for `R16319`, and widget/state reconstruction.
- No live railway booking, payment, authentication, or licensing services were contacted. No APK or release was published.
