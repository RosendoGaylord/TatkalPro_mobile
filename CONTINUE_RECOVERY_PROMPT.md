# Continue TatkalPro Mobile v1.0.25 Recovery (P11 Handover Prompt)

Copy and paste the prompt below into your new Antigravity account after attaching **both** `RosendoGaylord/TatkalPro_mobile` and `RosendoGaylord/TatkalPro-Recovery-Backup` to a Project.

---

```text
TatkalPro Mobile v1.0.25 — Resume Recovery at P11 (Clean Account Handover)

Context:
You are taking over an existing, verified Android Flutter AOT source reconstruction project from a previous Antigravity session (P0–P10 complete).

Repositories (attach both to the Project):
- Public recovery repo: https://github.com/RosendoGaylord/TatkalPro_mobile
  - Branch: recovery/source-reconstruction (last P10 source commit: 9e51d3a19f82466f007cde4a14e2a08a0fd08c3f, plus handover docs)
  - DO NOT modify main (7bddb6601dcfece6f230243e0a4836b46b1a317f) or existing releases.
- Private backup repo: https://github.com/RosendoGaylord/TatkalPro-Recovery-Backup (verify isPrivate=true)
  - Environment backup branch: backup/environment-p10 (commit 0b2a4cbe460a8407831c97bbf1468cdbae16c7a6)
  - Cumulative P10 Batch 6 archive branch: backup/p10-batch6 (commit 53c50e67682e9e74b3da581fd6129a63560243ee, ZIP 157327663 B, SHA-256 c060bdaa9dcfabe856cf824aee8919aeb5233014bec81a90d932b0edaee7c325)
  - Private P10 debug APK branch: backup/p10-debug-apk (APK 148451245 B, SHA-256 93eb3c539b2093824092ac6c0b1298c75a26931c1c978a90d4a08ff1afb2d2af)
  - Preserve all earlier backup branches (p6-batch3, p7-batch2, p7-batch5, p8-batch5, p9-batch6), main, and tag p5-recovery.

Step 1 — Restore & verify before editing:
1. Follow ACCOUNT_HANDOVER.md in repo/ to clone recovery/source-reconstruction, backup/environment-p10 (commit 0b2a4cbe460a8407831c97bbf1468cdbae16c7a6), and backup/p10-batch6.
2. Recreate toolchain via setup_recovery_env.sh and source /opt/recovery-tools/env.sh.
3. Reassemble P10 ZIP, verify SHA-256 and P10_BATCH6_SHA256SUMS.
4. Populate work/tools/jvm4/ via https://maven-central.storage-download.googleapis.com/maven2/ (full TLS).
5. Run regression baseline:
   - Offline Dart P1–P9 suite in repo/source/ (dart-3.14.3, including gecko_bridge.dart byte-identity vs 74be599).
   - Flutter analysis & widget/integration tests in repo/flutter_app/ (expect 11/11 PASS).
6. Read FEATURE_RECOVERY_MATRIX.md, P10_BASELINE.md, P10_INVENTORY.md, P10_TESTING.md, BUILD_STATUS.md, and ACCOUNT_HANDOVER.md.

Known Honest State at P10:
- flutter_app/lib/main.dart currently uses InMemorySecureStore at runtime (NOT real persistent device storage yet).
- assets/stations.txt (8,989) and assets/trains.txt (6,176) are NOT committed to the public repo; stage locally from original APK.
- Real Android plugins (flutter_secure_storage, shared_preferences_android, path_provider_android, url_launcher_android, webview_flutter_android, GeckoView, RailHelperService) are not wired into flutter_app/ yet.
- Gradle Maven Central HTTP 429 is solved using maven-mirror.init.gradle.kts (full TLS Google mirror); assembleDebug succeeded cleanly (142 MiB multi-ABI APK).
- Note: uploads.github.com returns HTTP 401 on release uploads in this environment; keep using 40 MiB split-file git pushes to backup/* branches on RosendoGaylord/TatkalPro-Recovery-Backup.

Step 2 — Recommended P11 Priorities:
1. Wire real flutter_secure_storage (using RecoveredStorageSchema.androidOptions(), preserving tp_license_v1 untouched) and shared_preferences_android / url_launcher_android into flutter_app/. Keep InMemorySecureStore strictly for tests.
2. Add clean local asset-staging script for stations.txt & trains.txt and verify CatalogLoader runtime loading.
3. Reconstruct remaining screen controllers & UI representations: kIg (PNR Lookup), bUg (Cancel PNR), xUg (Install Unknown Apps / Update), hUg (Payment/QR offline only), full eUg/vTg screens, qUg (R8848/R8849), and ZGg (Agent Runner).
4. Extract raw R8853 QB@dart:ui ARGB color floats, R11227 closure body, i3.smali timeout switch (0..29), p11 worker internals, and tatkalpro/railhelper (nv0.l) / RailHelperService.
5. Maintain FEATURE_RECOVERY_MATRIX.md, P11_*.md, RECOVERY_STATUS.md, and RECOVERY_TESTING.md. Create cumulative private split backup and push reviewed non-sensitive work to recovery/source-reconstruction only.

Strict Constraints:
- Recovery First, Modification Later.
- Do not modify main branches or existing releases on either repo.
- Do not silently remove, disable, or replace original features.
- Do not bypass licensing or authentication; do not extract or commit credentials/tokens/emails/phone numbers.
- No live booking, payment, or auth requests; no public APK releases; never disable TLS verification.
- Never claim exact recovery or 100% parity without binary evidence.
```
