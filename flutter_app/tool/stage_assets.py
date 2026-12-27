#!/usr/bin/env python3
"""Stage verified original stations.txt and trains.txt from the owner's v1.0.25 APK.

Raw assets remain strictly local (gitignored) and are never committed to the public repo.
"""
import hashlib
import sys
import zipfile
from pathlib import Path

EXPECTED_APK_SHA256 = "4c8de2552fdf72df25c4495ac298bd762e987af3bb4a2fca446a3db600fb34de"
EXPECTED_ASSETS = {
    "stations.txt": ("3b1607009cf41c3c3fddb38467a048a049b454a98f516caa16e852cbf3d25e19", 8989),
    "trains.txt": ("214873414bf180452657b2b380f6e83e43433af819e044aa4d7ec53a43fd0785", 6176),
}


def count_valid_pipe_lines(raw: bytes) -> int:
    count = 0
    for line in raw.decode("utf-8").splitlines():
        t = line.strip()
        if not t:
            continue
        idx = t.find("|")
        if 0 < idx < len(t) - 1:
            count += 1
    return count


def main() -> int:
    if len(sys.argv) != 2:
        print("Usage: stage_assets.py /path/to/TatkalPro_1.0.25.apk", file=sys.stderr)
        return 2
    apk = Path(sys.argv[1])
    apk_sha = hashlib.sha256(apk.read_bytes()).hexdigest()
    if apk_sha != EXPECTED_APK_SHA256:
        print(f"Unexpected APK SHA-256: {apk_sha}", file=sys.stderr)
        return 1

    dest = Path(__file__).resolve().parent.parent / "assets"
    dest.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(apk) as z:
        for name, (expected_sha, expected_count) in EXPECTED_ASSETS.items():
            raw = z.read(f"assets/flutter_assets/assets/{name}")
            actual_sha = hashlib.sha256(raw).hexdigest()
            if actual_sha != expected_sha:
                raise SystemExit(f"{name} SHA-256 mismatch: {actual_sha}")
            actual_count = count_valid_pipe_lines(raw)
            if actual_count != expected_count:
                raise SystemExit(f"{name} valid entry mismatch: {actual_count} != {expected_count}")
            target = dest / name
            if target.exists() and target.read_bytes() != raw:
                raise SystemExit(f"Existing {target} differs from original APK asset")
            target.write_bytes(raw)
            print(f"STAGED {name}: {len(raw)} B, {actual_count} valid records, sha256={actual_sha}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
