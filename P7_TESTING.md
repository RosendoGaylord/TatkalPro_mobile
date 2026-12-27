# TatkalPro Mobile v1.0.25 — P7 Testing Report (Batch 1 & Batch 2)

**27 December 2026 · Dart SDK `3.14.3` · Python `3.12.16` (Unicorn `2.1.4`, Capstone `5.0.9`)**

[P7 baseline](P7_BASELINE.md) · [P7 inventory](P7_INVENTORY.md) · [Dart verify log](evidence/p7_verify.log) · [P7 regions](evidence/p7_regions.tsv) · [Device synthetic trace](evidence/p7_device_trace.log) · [Recovery testing](RECOVERY_TESTING.md)

---

## 1. Public Dart Regression Suite (`evidence/p7_verify.log`)

Executed in `repo/source` with standalone `dart-3.14.3`:

| Check | Result | Notes |
| :--- | :--- | :--- |
| `gecko_bridge.dart` vs `74be599` | **PASS** | Byte-identical (`R16319` transport preserved) |
| `dart-3.14.3 analyze lib test` | **PASS** | `No issues found!` |
| `test/verify.dart` (P1) | **PASS** | `74` pool values, `115` offline checks (`189` total) |
| `test/models.dart` (P2) | **PASS** | `434` ARM64 comparisons, `83` additional local checks |
| `test/p3.dart` (P3) | **PASS** | `486` ARM64 comparisons, `50` additional local checks |
| `test/p5.dart` (P5) | **PASS** | `378` message and result pairs |
| `test/p6.dart` (P6-B1) | **PASS** | `31` `GeckoBridge` transport checks |
| `test/p6_batch2.dart` (P6-B2) | **PASS** | `522` scenarios (`429` Gecko, `93` fallback), `1,974` steps (`516` incoming), `1,158` outgoing calls, `42` view descriptors |
| `test/p6_batch3.dart` (P6-B3) | **PASS** | `17` enum & `R17470` async checks |
| `test/p7_batch1.dart` (VM) | **PASS** | `22` `SeatsScreenController` checks (`R8789`, `R8851`, `R8850`, `R14712`, `R1247`, `R17470` integration) |
| `test/p7_batch1.dart` (compiled exe) | **PASS** | `22` checks in AOT-compiled Linux x64 executable |

---

## 2. ARM64 & Snapshot Verification (`work/p7/scripts/verify_p7_regions.py`)

- **Region SHA-256 checks (`libapp.so` vs `p1/dart/regions.tsv`)**: **7/7 exact matches** (`R8789`, `R8851`, `R8850`, `R14712`, `R1247`, `R8848`, `R8852`).
- **Unicorn ARM64 execution**: `R14712` (`0x5f1108..0x5f1110`, `mov x0, x22; ret`) executed directly from `libapp.so` bytes; returned `X0 = X22 = 0xcafebabe00000000` (Dart `null` sentinel).
- **Static-only regions**: `R8789`, `R8851`, `R8850`, `R1247`, `R8848`, and `R8852` were checked via SHA-256, Capstone disassembly, `pool_refs.tsv`, and `direct_calls.tsv` (full multi-frame Unicorn emulation for `R8789`/`R8850`/`R8851` is not yet written; behavioral equivalence is tested via Dart fixtures matching the verified pool literals and branch conditions).
- **Pool literals (`graph.tsv` UTF-16-BE)**: Confirmed exact values for `PP[11059]`, `PP[11061]`, `PP[11063]`, `PP[11065]`, `PP[11067]`, `PP[6617]`, `PP[11073]`, `PP[31]`, `PP[528]`, `PP[74]`, plus `PP[11071]`/`PP[11072]` from P6 Batch 3.

---

## 3. Android Verification (`work/p7/scripts/device/test.sh`)

- **Compilation against v1.0.25 APK projection**: **PASS** — `MainActivity.java`, `PaymentKeepAlive.java`, and `DeviceChannelHandlers.java` compiled cleanly with `javac` against `android-all-10-robolectric-5803371.jar` and the temporary ASM-projected `classes.jar` (stripping `ACC_SYNTHETIC` on `b60` and `i3` constructors in the temp jar only).
- **Reference digest check**: Verified `dm0.class` SHA-256 = `2a71ff0aff14dd54078838233c4b21b9dc7caeb441dbf9db8746ecf411effcb7`.
- **Offline synthetic behavioral trace**: **100 lines** saved to [evidence/p7_device_trace.log](evidence/p7_device_trace.log).
  - **Scope limitation**: This is a **synthetic stub behavioral trace** of `DeviceChannelHandlers.java` (not yet a differential trace against reference `dm0.class` bytecode). In the synthetic `launch_null` stub case, `Intent.parseUri("", 1)` returned a canned URI `upi://pay?test=1` from the stub double.

---

## 4. Reused P4–P6 Checks & Backup Verification

- **No changes** were made to P4 (`MainActivity`, `PaymentKeepAlive`, `RailText`), P5 (`ChannelHandlers`), P6 Batch 1 (`gecko_bridge.dart`, `GeckoView*`/`GeckoLifecycle`), or P6 Batch 3 (`GeckoPromptDelegate`). Their prior verified evidence (`p4/scripts/test.sh`, `p5/scripts/verify.sh`, `322` GeckoView diff JVM lines, `99` PromptDelegate diff JVM lines) remains intact.
- **Private backup reassembly check (`backup/p6-batch3`, commit `4ad5abf`)**: Independently cloned from `RosendoGaylord/TatkalPro-Recovery-Backup`, verified 4 × 40 MiB part SHA-256s, reassembled `153,376,834` B, confirmed original SHA-256 `aa713ae49fee3c1e8faab9f2738995e100e3d180487fdaeb7fa58aa92e83d629`, and passed `unzip -t`.
