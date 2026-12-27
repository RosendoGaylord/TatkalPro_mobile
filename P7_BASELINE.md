# TatkalPro Mobile v1.0.25 — P7 Baseline (Batches 1–5)

**27 December 2026 · Commit base: `e712086` · Verified backup: `backup/p7-batch2` (`d8dbec9`)**

[P7 inventory](P7_INVENTORY.md) · [P7 testing](P7_TESTING.md) · [P7 regions](evidence/p7_regions.tsv) · [Core libs](evidence/p7_core_libs_summary.tsv) · [Expanded libs](evidence/p7_app_libs_expanded.tsv) · [Dedup regions](evidence/p7_core_regions_dedup.tsv) · [Recovery status](RECOVERY_STATUS.md)

---

## 1. Private Backup Milestone (`backup/p7-batch2`)

- Archive: `TatkalPro_Mobile_v1.0.25_P7_Batch2_Recovery.zip` (`154,130,234` B, SHA-256 `86112f63d0df3103f1adca74a2afe59acbcff8ab2bf0348e41f2d6ddf2891f80`).
- Split into 4 × 40 MiB parts and pushed to private `RosendoGaylord/TatkalPro-Recovery-Backup` branch **`backup/p7-batch2`** (commit `d8dbec99bb0234fc21b3448947f5cc0eae526a67`).
- Independently cloned, part checksums checked, reassembled (`154,130,234` B), original SHA-256 verified, and `unzip -tq` passed. `main` (`6468e92`) and `backup/p6-batch3` (`4ad5abf`) remain untouched.

---

## 2. Live Seats Controller & Widget Recovery (Batches 1 & 3, library `fUg`)

All `11` target ARM64 regions passed exact `libapp.so` SHA-256 verification against `p1/dart/regions.tsv` ([p7_regions.tsv](evidence/p7_regions.tsv)):

| Region | Range | Bytes | Role | Evidence Tier |
| :--- | :--- | ---: | :--- | :--- |
| **`R8789`** | `0x467bf0..0x467e1c` | `556` | Session & 5 JS bridge setup (`NativeTapBridge`, `StatusBridge`, `AssistBridge`, `CaptchaImageBridge`, `UrlChangeBridge`) | Static Capstone + Dart controller (`seats_screen_state.dart`) |
| **`R8851`** | `0x46abd0..0x46ac8c` | `188` | Console filter (`'TatkalPro'` → `'SEATS PAGE: ' + msg`) | **Unicorn ARM64 (2/2)** + Dart |
| **`R8850`** | `0x46aacc..0x46abd0` | `260` | Navigation filter (`http`, `https`, empty/unparseable → `PP[11071]`, else `PP[11072]`) | **Unicorn ARM64 (8/8)** + Dart |
| **`R14712`** | `0x5f1108..0x5f1110` | `8` | Shared no-op JS bridge (`mov x0, x22; ret` → `null`) | **Unicorn ARM64 (1/1)** + Dart |
| **`R1247`** | `0x26e704..0x26e750` | `76` | Controller setter closure (`ctx[+0x14] → obj[+0x18]`) | **Unicorn ARM64 (1/1)** + Dart |
| **`R8852`** | `0x46ac8c..0x46b75c` | `2,768` | Live Seats summary/action sheet (`' → '`, `' · '`, 3 × `R8853` calls at `0x46ae64`/`0x46aebc`/`0x46af4c`, button closure `PP[11333]` → `R8854`) | Static Capstone + Dart spec (`seats_widgets.dart`) |
| **`R8853`** | `0x46b75c..0x46bad0` | `884` | Status tile (`Btb` param default `'other'`, switches `'avl'`/`'wl'`/`'no'`/`'other'` for `QB@dart:ui` `PP` color refs, `Radius.circular(12.0)`, `fontSize: 15.0`, `Expanded(flex: 1)`) | Static Capstone + Dart spec |
| **`R8854`** | `0x46bad0..0x46bb54` | `132` | `onTap` closure (`fref=36151`, `cid 2846`): calls `R6759` (pop) then `R8855` (fill & save), returns `null` | **Unicorn ARM64 (1/1)** + Dart spec |
| **`R8855`** | `0x46bb54..0x46bdbc` | `616` | Fills Journey Planner & saves (`' filled in the Journey Planner and saved'`, calls `R8883`/`R8787`) | Static string/call trace + Dart spec |
| **`R8745`** | `0x464140..0x4646a8` | `1,384` | Availability label normalizer (`OUTSIDE`+`ARP`, `NOTAVAILABLE`/`NOT AVL`, `CANCEL`, `(?:AVAILABLE\|AVBL)-?0*(\d+)`, `RAC0*(\d+)`, `WL#?/?0*(\d+)`, `REGRET`, `DEPARTED`) | Static pool literals + Dart normalizer |
| **`R8848`** | `0x46aa34..0x46aa70` | `60` | Dispatches to `R8849` on `Sya@qUg` (`cid 1512`) | Static identification only |

> [!NOTE]
> Raw ARGB hex values for the 8 `QB@dart:ui` color constants in `R8853` are **not** invented; `SeatsTileColorRefs` preserves their verified `PP[id]` pool references (`11288/11301`, `11290/11302`, `11291/11303`, `6630/6622`).

---

## 3. Application Screen Mapping (Batch 4)

All 9 core app-owned libraries (`41` classes) are now semantically identified from verified string/call-graph anchors ([p7_core_libs_summary.tsv](evidence/p7_core_libs_summary.tsv)). Deduplication confirmed:
- Prior `p7_screen_functions.tsv`: **`161` function refs → `133` distinct ARM64 regions**.
- All `9` core libs (`pool_functions.tsv`): **`271` distinct ARM64 regions** ([p7_core_regions_dedup.tsv](evidence/p7_core_regions_dedup.tsv)).
- Expanded inventory (incl. neighbors): **`23` libraries / `127` classes** ([p7_app_libs_expanded.tsv](evidence/p7_app_libs_expanded.tsv)), uncovering **`bHg`** (Passenger Add/Edit & Card Details, 3 classes) and **`jIg`** (Train Number/Name Search, 6 classes).

---

## 4. Android `dm0.l` Differential Verification (Batch 5)

- Fixed the misleading canned `upi://pay?test=1` default inside the `Intent.parseUri` test double (`launch_null` now honestly parses `""` → `ACTION_VIEW` with `data = null`).
- Ran **real original `dm0.class` bytecode** (SHA-256 `2a71ff0aff14dd54078838233c4b21b9dc7caeb441dbf9db8746ecf411effcb7`, projected via ASM `COMPUTE_FRAMES` with `<init>` `ACC_SYNTHETIC` stripped in the temp jar only) side-by-side against [DeviceChannelHandlers.java](source/android/com/jpttechnologies/tatkalpro/DeviceChannelHandlers.java) across `16` scenarios (`launchIntent`, `tap`, `paymentDone`).
- Confirmed **`launchIntent`, `tap`, and `paymentDone` all live under selector `h = 1` of `dm0.l`** and matched with **`100` identical trace lines (`0` diff)** — see [evidence/p7_dm0_diff_trace.log](evidence/p7_dm0_diff_trace.log).
