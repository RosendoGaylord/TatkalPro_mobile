"""Create a new offline lab workspace. Run from a full recovery checkout."""

from pathlib import Path
import sys, shutil

lab = Path(__file__).resolve().parent
root = lab.parents[1]
app = root / "flutter_app"
out = Path(sys.argv[1]).resolve()
if out.exists() or out.is_relative_to(root):
    raise SystemExit("Supply a new directory outside the repository")
android = out / "android"
main = android / "app/src/main"
java = main / "java/recovery/gecko"
lib = out / "lib"


def replace(path, old, new):
    data = path.read_text()
    if data.count(old) != 1:
        raise SystemExit(f"Input drift in {path}")
    path.write_text(data.replace(old, new))


shutil.copytree(
    app / "android",
    android,
    ignore=shutil.ignore_patterns(
        "build",
        ".gradle",
        ".kotlin",
        ".cxx",
        "local.properties",
        "key.properties",
        "*.jks",
        "*.keystore",
        "GeneratedPluginRegistrant.java",
    ),
)
lib.mkdir()
java.mkdir(parents=True, exist_ok=True)
for name in ("RecoveredGeckoFactory.java", "RecoveredGeckoSessions.java"):
    shutil.copy2(root / "source/android/recovery/gecko" / name, java)
shutil.copy2(lab / "RunnerLabActivity.java", java)
for name in (
    "gecko_bridge",
    "gecko_controller",
    "runner_browser",
    "runner_exit",
    "runner_prompt",
    "runner_events",
    "runner_results",
    "runner_completion",
    "runner_clock",
    "fixture_clock",
):
    shutil.copy2(root / "source/lib" / (name + ".dart"), lib)
shutil.copy2(app / "lib/gecko_surface.dart", lib)
shutil.copy2(lab / "runner_lab.dart", lib / "main.dart")
(out / "test").mkdir()
shutil.copy2(lab / "completion_test.dart", out / "test/completion_test.dart")
(out / "pubspec.yaml").write_text("""name: runner_lab
publish_to: none
version: 1.0.0+1
environment:
  sdk: ^3.14.0
dependencies:
  flutter:
    sdk: flutter
dev_dependencies:
  flutter_test:
    sdk: flutter
flutter:
  uses-material-design: true
""")
gradle = android / "app/build.gradle.kts"
replace(
    gradle,
    'applicationId = "com.jpttechnologies.tatkalpro_recovery"',
    'applicationId = "com.jpttechnologies.tatkalpro_recovery.runnerlab"',
)
replace(
    gradle,
    "compileSdk = flutter.compileSdkVersion",
    "compileSdk { version = release(37) { minorApiLevel = 2 } }",
)
replace(
    gradle,
    "minSdk = flutter.minSdkVersion",
    'minSdk = 26\n        ndk { abiFilters.add("arm64-v8a") }',
)
with gradle.open("a") as f:
    f.write(
        '\ndependencies { implementation("org.mozilla.geckoview:geckoview-arm64-v8a:162.0.20261214154921") }\n'
    )
replace(
    android / "build.gradle.kts",
    "mavenCentral()",
    'mavenCentral()\n        maven { url = uri("https://maven.mozilla.org/maven2/"); content { includeGroup("org.mozilla.geckoview") } }',
)
manifest = main / "AndroidManifest.xml"
replace(
    manifest,
    'android:name=".MainActivity"',
    'android:name="recovery.gecko.RunnerLabActivity"',
)
replace(
    manifest, 'android:label="tatkalpro_recovery"', 'android:label="Offline Runner Lab"'
)
print(out)
