# TatkalPro Mobile v1.0.25 — Recovery Status

**Date:** 2026-12-27 (IST)  
**Stage:** P0 — Artifact preservation, inventory and preliminary DEX decompilation  
**Overall status:** Partial recovery; original buildable Flutter project not yet restored.  
**Policy:** Recovery First, Modification Later. Preserve every original component; do not remove, disable, replace, or redesign any functionality without explicit approval.

## Verified input

- Repository: https://github.com/RosendoGaylord/TatkalPro_mobile
- Release: https://github.com/RosendoGaylord/TatkalPro_mobile/releases/tag/v1.0.25
- APK: `TatkalPro_1.0.25.apk`, 103,904,589 bytes
- SHA-256: `4c8de2552fdf72df25c4495ac298bd762e987af3bb4a2fca446a3db600fb34de` — downloaded APK **matches** GitHub release metadata.
- ZIP CRC: verified all entries; no errors.
- All 589 archive entries extracted and SHA-256 inventoried; total uncompressed size 223,415,851 bytes.
- Release tag source tree contains only README.md.
- Application ID: `com.jpttechnologies.tatkalpro`; versionName 1.0.25; versionCode 517805; min SDK 26; target SDK 36.
- Kotlin tooling metadata records Kotlin 2.4.20, Gradle 9.5.0 and Java compatibility 17.

## Evidence and recovery matrix

| Component | Observed evidence | Current recovery | Feasibility / limitation |
| --- | --- | --- | --- |
| Original APK | Matching SHA-256 and CRC | Exact archive preserved | Complete byte-level artifact, not original source |
| Android resources | 463 res entries, binary manifest and resources.arsc | Exact originals extracted; JADX resource decode produced 703 output files (includes copied assets and libraries) | Resource layout and values broadly recoverable; original build files and source names may be missing |
| Android bytecode | One classes.dex (4,721,656 bytes) | Exact DEX preserved; JADX 1.5.2 generated 3,589 .java output files | Java-like decompilation, not exact Kotlin/Java source; unresolved methods need bytecode comparison |
| App-specific Android code | Four Java output files under app namespace: MainActivity, RailHelperService, PaymentKeepAlive, R | Decompiled output preserved; R is generated resource code | Behavior reconstruction possible; completeness and compilation unverified |
| Flutter app logic | ARM64 libapp.so (6,882,264 bytes); Dart snapshot text/data/build ID exports | Exact compiled AOT image preserved; no Dart source recovered yet | Native snapshot analysis and reconstruction needed. Exact original Dart text/comments/identifiers not guaranteed |
| Flutter runtime | libflutter.so; runtime string indicates Dart 3.14.3 stable, android_arm64 | Exact binary preserved | Identify compatible tooling and dependencies; runtime is not app source |
| Gecko/native browser components | libxul.so, omni.ja and other native libraries | All 19 native library entries and browser assets preserved | Preserve binaries; reconstruct integration rather than claim original engine source was recovered |
| Bundled web extension | assets/tpext/content.js, rzp.js, upi.js, manifest.json | All four files extracted byte-for-byte | Distributed scripts/config available exactly; no originals prior to minification or build processing guaranteed |
| Data assets | stations.txt and trains.txt | Extracted byte-for-byte | Exact packaged data retained |
| Remote backend/server source | No server-side source established from the artifact | Not recovered | Requires original server repository, backup or authorized deployment source |
| Signing/build configuration | Release bytes and metadata | Original build project and signing private key not recovered | Signing private key cannot be derived from APK signature; use authorized key backup if needed |

## Decompiler diagnostics

- JADX returned exit code 1 and reported 13 errors; 3,589 Java output files exist.
- An additional broad marker scan flagged 294 output files containing `JADX ERROR` or `Method not decompiled`. This is a file-level heuristic, not a count of failed app methods.
- No claim of 100% code recovery, original source equivalence, successful rebuild or runtime feature parity.
- No app execution, network endpoint testing, license changes or booking operations performed.

## Next recovery phases

1. Freeze evidence and retain the original version and inventory; audit DEX decompiler errors against original bytecode.
2. Select an AOT analysis tool compatible with Dart 3.14.3 ARM64; map surviving functions, calls, packages, and snapshot objects. Record coverage and unresolved functions with evidence.
3. Reconstruct app-owned Dart logic and Android integration without silently replacing or omitting features; preserve original assets and native dependencies.
4. Reconstruct the Gradle/Flutter project, dependencies and build configuration; distinguish original evidence from reconstructed code.
5. Build and test offline, compare against the original APK in authorized test conditions and document every mismatch.
6. Only after functional parity assessment, review possible improvements or feature removal with the owner.

## Preservation notes

The repository is public at the owner's request. Only this status report is published at this stage; original release and main branch remain unchanged. Recovered raw code/assets must be reviewed for sensitive embedded material before any public source publication. Full extraction and decompilation outputs are separate working evidence. No original functionality was removed or modified.
