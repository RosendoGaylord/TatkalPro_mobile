# Offline ARM64 runner lab

This is a separate experimental entry point using the B5 factory and session owner. It leaves flutter_app untouched. It requires a full checkout, Flutter 3.50 with an Android toolchain supporting SDK 37.2 and the prior Mozilla dependency cache or approved dependency access. The activity admits session 14 and four fixed local HTML fixtures. The browser receives no arbitrary URL input. The separate lab channel sends page markers to the Dart registry. Extension-dependent frame mode has no native implementation here.

From the recovery repository root, choose a fresh path outside the checkout. Example for a provisioned workstation:

```bash
out="$(mktemp -d)/runner14"
python3 labs/runner14/stage.py "$out"
cd "$out"
flutter pub get --offline
flutter analyze --no-fatal-infos
flutter build apk --debug --target-platform android-arm64 --no-pub
```

The lab application ID ends in runnerlab. Do not install over the original app. Only run with an authorized offline ARM64 Android device, API 26 or newer. [CI run 52269124338](https://github.com/RosendoGaylord/TatkalPro_mobile/actions/runs/52269124338) passed 68/68 baseline Flutter tests and built the isolated ARM64 lab. Device rendering is pending.

1. Wait for the session to be created. Open Trains, Passengers, Review, Payment individually. Confirm both the rendered local label and the pageFinished event before moving on. Expect stages 2, 3, 4, 5.
2. Go back to Review. The stage should remain 5. Reload and verify the same marker. If Gecko normalizes a data URI differently, the exact marker guard may ignore it. Do not count an unobserved callback as success.
3. Decline stop and verify the state remains active. Confirm stop and verify stage -1, then reload. The browser should remain open.
4. Close and reopen the activity. Check that a new session receives events without stale callbacks. Report any platform failures separately from Dart projections.

## B17 result fixtures

Run `flutter test --no-pub -r expanded` in the staged project. Two widget tests use mocked page callbacks and a non-Android fallback surface. On a device, after the local Payment fixture finishes, select Sample failure to send a synthetic PnrBridge notice. Sample success advances the virtual polling clock by two seconds and ends at stage 6. In a fresh session Sample pending advances the virtual grace period by four minutes. This lab records history intents only. Frame mode remains an intercepted call. No extension or remote booking service is started.
