#!/usr/bin/env python3
"""Package the generated icon catalog and named exports without local metadata."""
from pathlib import Path
import zipfile

root = Path(__file__).resolve().parents[1]
pack = root / "Artwork/iOS"
catalog = root / "Aperture-Icons.xcassets/Aperture-iOS.appiconset"
output = root / "Artwork/Aperture-iOS-icons.zip"
files = [(path, path.relative_to(pack).as_posix()) for path in pack.rglob("*") if path.is_file()]
files += [(path, catalog.name + "/" + path.name) for path in catalog.iterdir() if path.is_file()]
output.parent.mkdir(parents=True, exist_ok=True)
with zipfile.ZipFile(output, "w", compression=zipfile.ZIP_DEFLATED) as archive:
    for source, name in sorted(files, key=lambda item: item[1]):
        entry = zipfile.ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0))
        entry.compress_type = zipfile.ZIP_DEFLATED
        entry.external_attr = 0o100644 << 16
        archive.writestr(entry, source.read_bytes())
print(f"Packaged {len(files)} icon files and metadata entries: {output.relative_to(root)}")
