#!/usr/bin/env python3
"""Generate the offline credits document from the checked-in license inventory."""
from pathlib import Path

root = Path(__file__).resolve().parents[2]
parts = ["CRÉDITS ET LICENCES — APERTURE\n\nCode original d’Aperture : GPL-3.0-only. Vidéo de démonstration : Alexander Gluschenko / Pexels, sous licence Pexels propre ; voir les mentions tierces ci-dessous.\nSources : https://github.com/Potaaaaaaaaaaaato/Aperture\nCode source correspondant : archives Aperture-sources.tar.gz et ThirdParty-sources.tar.gz fournies avec cet IPA. Instructions : docs/DISTRIBUTION.md.\n\nLes composants tiers conservent leurs licences et copyrights respectifs.\n"]
for name in ("THIRD_PARTY_NOTICES.md", "DEPENDENCIES.md", "LICENSE"):
    parts.append(name + "\n\n" + (root / name).read_text())
for path in sorted((root / "Licenses").rglob("*")):
    if path.is_file() and path.suffix.lower() in (".txt", ".md"):
        parts.append(str(path.relative_to(root)) + "\n\n" + path.read_text(errors="replace"))
output = root / "Sources/Aperture/Resources/ApplicationCredits.txt"
output.write_text("\n\n".join(parts))
print(f"Generated {output.name}, {output.stat().st_size} bytes")
