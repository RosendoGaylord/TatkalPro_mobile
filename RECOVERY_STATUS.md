# TatkalPro Mobile v1.0.25 recovery

**P7 Batch 5 · 27 December 2026 · Partial source recovery**

[P7 baseline](P7_BASELINE.md) · [P7 inventory](P7_INVENTORY.md) · [P7 testing](P7_TESTING.md) · [P6 baseline](P6_BASELINE.md) · [P6 testing](P6_TESTING.md) · [Android remaining](evidence/p6_android_remaining.tsv) · [Verification](RECOVERY_TESTING.md)

The recovery preserves all P0–P6 work (`74be599`, `8f85bf3`, `445fa81`), P7 Batches 1–2 (`e712086`), and adds **P7 Batches 3, 4 & 5** (Live Seats widget/normalizer specs, 13 bounded Unicorn ARM64 probes, semantic mapping of all 9 core app libs + expanded 127-class inventory, and **0-diff differential JVM verification of `dm0.class`**). Original APKs, `main` branches, and releases remain untouched.

## Recovery Summary by Phase (Deduplicated)

| Phase | Recovered Scope | Verified Evidence |
| :--- | :--- | :--- |
| **P0–P5** | APK & snapshot baseline; `90` Dart routines + `9` fragments; `MainActivity`, `PaymentKeepAlive`, `b60`, `RailText`, `ChannelHandlers` | `15,708` P5 checksums; `1,298` ARM64 comparisons; `142` Java traces; `334` bridge cases |
| **P6-B1/B2/B3** | GeckoView lifecycle (`13` DEX classes), `PromptDelegate` (`8` classes), `gecko_bridge.dart`, `gecko_controller.dart`, enums, async `R17470` | `322` + `99` diff JVM lines (`0` diff); `31` transport; `522` scenarios / `1,974` steps; `17` B3 checks |
| **P7-B1/B2** | `seats_screen_state.dart` (`fUg`), `DeviceChannelHandlers.java` (`dm0.l`), `backup/p6-batch3` & **`backup/p7-batch2`** (`d8dbec9`) | `22` Dart VM+exe checks; both split backups independently reassembled & SHA-256 verified |
| **P7-B3** | `seats_widgets.dart` (`R8852`, `R8853`, `R8854`, `R8855`, `R8745`); bounded Unicorn ARM64 probes (`R14712`, `R1247`, `R8850`, `R8851`, `R8854`) | **`11/11` `libapp.so` SHA-256s**; **`13/13` Unicorn ARM64 cases PASS**; `40` Dart VM+exe checks |
| **P7-B4** | Mapped all **9 core app-owned libs** (`41` classes, `271` distinct regions; prior `161` refs → **`133`** distinct regions); expanded to **`23` libs / `127` classes** (new candidates `bHg`, `jIg`) | [p7_core_libs_summary.tsv](evidence/p7_core_libs_summary.tsv), [p7_core_regions_dedup.tsv](evidence/p7_core_regions_dedup.tsv), [p7_app_libs_expanded.tsv](evidence/p7_app_libs_expanded.tsv) |
| **P7-B5** | Fixed misleading `launch_null` canned URI stub; differential JVM verification of real `dm0.class` bytecode (`h=1`) vs `DeviceChannelHandlers.java` | **`100` identical diff JVM trace lines (`0` diff)** — [p7_dm0_diff_trace.log](evidence/p7_dm0_diff_trace.log) |

## Remaining Open Items

- Source reconstruction of remaining mapped app screens (`dUg`, `hUg`, `bUg`, `ZGg`, `xUg`, `qUg`, `kIg`, `bHg`, `jIg`).
- Raw ARGB float extraction for `QB@dart:ui` color constants in `R8853` (`PP[id]` refs preserved).
- Local secure storage backend; `i3.smali` timeout switch (`0..29`); `p11` worker internals; `tatkalpro/railhelper` (`nv0.l`, `5,501` Smali lines); `RailHelperService` accessibility walk.
- Release upload endpoint (`uploads.github.com`) returns HTTP `401`; split-file git backups on private `RosendoGaylord/TatkalPro-Recovery-Backup` branches remain the active verified workflow.
- No claim of overall recovery percentage or complete device parity.
