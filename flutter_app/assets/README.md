# Local Asset Staging (`flutter_app/assets/`)

Raw original APK asset files (`stations.txt`, `trains.txt`) are **NOT** committed to the public repository.
To stage them locally from your preserved original `TatkalPro_1.0.25.apk`:

```bash
python3 tool/stage_assets.py /path/to/TatkalPro_1.0.25.apk
```

Expected verified SHA-256 and entry counts:
- `stations.txt`: `8,989` valid `CODE|Name` entries (`134,573` bytes, SHA-256 `3b1607009cf41c3c3fddb38467a048a049b454a98f516caa16e852cbf3d25e19`)
- `trains.txt`: `6,176` valid `NUMBER|Name` entries (`197,402` bytes, SHA-256 `214873414bf180452657b2b380f6e83e43433af819e044aa4d7ec53a43fd0785`)

When unstaged, `CatalogLoader` gracefully returns empty lists and never substitutes synthetic runtime data.
