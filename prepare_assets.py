"""Read just the catalog fixtures from the owner's unmodified v1.0.25 APK."""
from pathlib import Path
import sys,zipfile,hashlib
apk=Path(sys.argv[1])
if hashlib.sha256(apk.read_bytes()).hexdigest()!='4c8de2552fdf72df25c4495ac298bd762e987af3bb4a2fca446a3db600fb34de':
    raise SystemExit("Unexpected input. Use the v1.0.25 APK.")
dest=Path(__file__).parent/'source/assets'
dest.mkdir(exist_ok=True)
with zipfile.ZipFile(apk) as z:
    for item in ('trains.txt','stations.txt'):
        data=z.read('assets/flutter_assets/assets/'+item)
        target=dest/item
        if target.exists() and target.read_bytes()!=data:raise SystemExit('Existing asset differs')
        if not target.exists():target.write_bytes(data)
