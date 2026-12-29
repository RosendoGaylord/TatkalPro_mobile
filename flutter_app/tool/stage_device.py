"""Create an isolated ARM64 preview tree. Keep baseline build settings intact."""
import shutil
import subprocess
import sys
from pathlib import Path

app = Path(__file__).resolve().parents[1]
lab = app.parent / 'labs' / 'runner14'
out = Path(sys.argv[1]).resolve()
if out.exists():
    raise SystemExit('Use a fresh directory')
subprocess.run([sys.executable, str(lab/'stage.py'), str(out)], check=True)
lib = out/'lib'
(lib/'main.dart').unlink()
shutil.copytree(app/'lib', lib, dirs_exist_ok=True)
shutil.copytree(app/'assets', out/'assets')
shutil.copy2(app/'pubspec.yaml', out/'pubspec.yaml')
shutil.copy2(lab/'device_entry.dart', lib/'device_entry.dart')
shutil.copy2(lab/'device_runner.dart', lib/'device_runner.dart')
shutil.copytree(app/'test',out/'test',dirs_exist_ok=True)
(out/'test/completion_test.dart').unlink()  # separate lab package test
for path, before, after in [
    (out/'android/app/build.gradle.kts', 'tatkalpro_recovery.runnerlab"', 'tatkalpro_recovery.devicepreview"'),
    (out/'android/app/src/main/AndroidManifest.xml', 'Offline Runner Lab', 'TatkalPro Preview')
]:
    data=path.read_text()
    assert data.count(before)==1
    path.write_text(data.replace(before,after))

