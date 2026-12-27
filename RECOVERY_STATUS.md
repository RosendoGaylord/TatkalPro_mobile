# TatkalPro Mobile v1.0.25 recovery

**P11 Batch 6 · 27 December 2026 · Real persistence plugins wired + exact `R8853`/`R7061` binary recovery + P11 debug APK built**

[Feature matrix](FEATURE_RECOVERY_MATRIX.md) · [P11 baseline](P11_BASELINE.md) · [P11 inventory](P11_INVENTORY.md) · [P11 testing](P11_TESTING.md) · [Build status](BUILD_STATUS.md) · [Verification](RECOVERY_TESTING.md) · [Handover](ACCOUNT_HANDOVER.md)

The recovery preserves all P0–P10 work (`74be599` through `27cdff2`), independently reproduced the migrated P1–P10 baseline (Dart suite, `gecko_bridge.dart` byte-identity, `dm0.class` `100`-line `0`-diff JVM trace, `13/13` Unicorn ARM64 cases, P10 `11/11` Flutter tests, P10 debug APK), and completes **P11 Batches 1–6**: wired real original Android plugins (`flutter_secure_storage`, `shared_preferences_android`, `url_launcher_android`, `package_info_plus`), implemented legacy `cfg` migration + `extra_trains` (`max 200`), staged verified local APK assets (`8,989` stations / `6,176` trains), decoded all **8 exact `R8853` ARGB colors** and **15 `R7061` dropdown options**, added 6 offline-safe screen representations, reconstructed `p11.java` and decoded `i3` case `29` + `13` `nv0.l` methods, passed **`21/21` `flutter test`**, and built a multi-ABI P11 debug APK (`187,389,777` B, local/private only).

## Summary by Phase (Deduplicated)

| Phase | Recovered Scope | Verified Evidence |
| :--- | :--- | :--- |
| **P0–P5** | APK & snapshot baseline; `90` Dart routines + `9` fragments; `MainActivity`, `PaymentKeepAlive`, `b60`, `RailText`, `ChannelHandlers` | `15,708` P5 checksums; `1,298` ARM64 comparisons; `142` Java traces; `334` bridge cases |
| **P6–P9** | GeckoView (`13` classes), `PromptDelegate` (`8`), `dm0.l` (`h=1`), `7` Dart modules (`source/lib/`), `6` initial Flutter widgets | `13/13` Unicorn ARM64; `521` diff JVM lines (`0` diff); `55` SHA-256 regions; `122` P7–P9 Dart checks |
| **P10-B1..B6** | `AppStateController`, `CatalogLoader`, `PassengersScreen`, `ListenableBuilder` route refresh fix, Maven mirror init script | `11/11` `flutter test`; isolated P10 `assembleDebug` `BUILD SUCCESSFUL` |
| **P11-B1..B6** | Real plugins (`flutter_secure_storage` `11.2.0`, `shared_preferences_android`, `url_launcher_android`, `package_info_plus`), `cfg` migration, `extra_trains`, `tool/stage_assets.py`, **8 `R8853` ARGB colors**, **15 `R7061` options**, 6 new screen representations (`kIg`/`bUg`/`hUg`/`eUg`/`vTg`/`xUg`), `p11.java`, `i3` case `29`, `13` `nv0.l` methods | `21/21` `flutter test` PASS; `p11.java` stub check PASS; P11 `assembleDebug` `BUILD SUCCESSFUL` |
| **P11.1 + P12-B1** | `mo`/`md` separation, `settings_patch.dart`, verified legacy migration, `writesBlocked`, physical passenger slot mapping, overflow sync, pre-mutation guard, `_readable` (`um`, `sd`, `pax`) | `42/42` `flutter test` PASS; pre-patch `5` fail / `1` pass → post-patch `6/6` + `6/6` extended |
| **P12-B2** | Read-only local booking history (`booking_history_v1`): `local_history.dart`, `local_history_tile.dart` (fixed `setState` Future bug on Retry), `My bookings` wiring, `R8494`/`R8517`/`R11236` strings documented | **`compare.dart` `46`+`1` (VM & exe) PASS**; **8/8 `regions.tsv` SHA-256 verified**; **`49/49` `flutter test` PASS**; **P12-B2 `assembleDebug` `BUILD SUCCESSFUL` (`187,389,777` B, local only)** |
| **P12-B3** | Read-only booking history statistics (`history_stats.dart`, `summary.patch` on `local_history_tile.dart`): 5 metrics (`Total`, `Successful`, `Failed`, `Success Rate`, `This Month`); `SUCCESS`+`TICKET_CANCELLED` & `row.date.startsWith` preserved; `Thread+0x7c8` rounding kept provisional (`double.round()`) | **Unicorn `2.1.4` `probe.py` `cases.json` byte-identical**; **`verify.dart` `116` checks (VM & exe) PASS**; **7/7 region digests verified**; **`58/58` `flutter test` PASS**; **P12-B3 `assembleDebug` `BUILD SUCCESSFUL` (`187,389,777` B, local only)** |
| **P12-B4** | Read-only booking details (`history_detail.dart`, `history_detail_page.dart`, `detail.patch`): `R11236` refund gate (`TICKET_CANCELLED` + non-empty `refund` verbatim), privacy-preserving `passengerCount` (omits `pnr`, `user`, `date`, `failure_reason`, names), exact row-index navigation (`history-detail-$i`) | **Unicorn `2.1.4` `probe.py` `cases.json` byte-identical (`56` refund + `7` `>40` length)**; **`verify.dart` (VM & exe) PASS**; **`R11236`/`R6242` + 9 `PP` refs verified**; **`64/64` `flutter test` PASS**; **P12-B4 `assembleDebug` `BUILD SUCCESSFUL` (`187,389,777` B, local only)** |

## Honest Gaps & Next Steps

- See [FEATURE_RECOVERY_MATRIX.md](FEATURE_RECOVERY_MATRIX.md) (`0` features counted as fully end-to-end recovered with on-device runtime + live backend).
- No authorized Android device/emulator was attached (`adb devices` empty); on-device KeyStore restart persistence remains unverified at runtime.
- `flutter_secure_storage` `11.2.0` uses stronger `RSA_ECB_OAEPwithSHA_256andMGF1Padding` / `AES_GCM_NoPadding` vs original APK `R7023` v9/v10 defaults.
- Next priorities: on-device emulator/device runtime test, `ZGg` Agent Runner (`111` regions), `qUg` scraper (`16` regions), full `RailHelperService` accessibility walk & GeckoView platform view embedding.
