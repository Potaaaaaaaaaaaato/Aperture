#!/usr/bin/env python3
"""Render the pinned source inventory for maintainers and offline application credits."""
import hashlib,json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
lock=json.loads((ROOT/'Scripts/Distribution/sources.lock.json').read_text())
text='''# Inventaire des dépendances et sources

MPVKit 0.41.0-av5, reconstruit en GPLv3 sans `--enable-nonfree`, conserve les
options du fork et ses six correctifs de lecteur. uavs3d et libdovi sont reconstruits depuis
leurs sources figées, avec le compilateur Rust nightly-2025-12-22 et son runtime source. Les autres bibliothèques précompilées sont identifiées par
URL et SHA-256 dans `Scripts/Distribution/engine.lock.json`.

Les révisions ci-dessous sont figées dans `Scripts/Distribution/sources.lock.json`.
L’archive des sources correspondantes inclut leurs fichiers complets, sous-modules,
recettes, correctifs et les archives source Rust vérifiées par empreinte.
Le tableau comprend aussi les sources d’outils et de tests conservées dans les
projets amont ; toutes ne sont pas liées à l’exécutable final.
Les copyrights et conditions détaillées sont conservés dans `Licenses/ThirdParty/`.
Le package Swift local ApertureCore n’a aucune dépendance Swift externe.

## Projets, sous-modules et recettes

| Source | Dépôt | Révision exacte |
| --- | --- | --- |
'''
for item in sorted(lock['repositories'],key=lambda x:x['path']):
 text+=f'| {item["path"]} | [{item["url"]}]({item["url"]}) | `{item["revision"]}` |\n'
text+='\n## Dépendances Rust de libdovi / dovi_tool\n\nSources des Cargo.lock amont (dovi_tool, dolby_vision et runtime Rust), y compris les dépendances des outils et tests ; archive source du runtime officiel daté.\n\n| Archive source | SHA-256 |\n| --- | --- |\n'
for item in lock['crates']:
 text+=f'| [{Path(item["path"]).name}]({item["url"]}) | `{item["sha256"]}` |\n'
text+='\n## Polices et démonstration embarquées\n\n| Fichier | SHA-256 |\n| --- | --- |\n'
for p in sorted((ROOT/'Sources/Aperture/Resources').iterdir()):
 if p.suffix in ('.ttf','.otf','.mp4'):
  text+=f'| {p.name} | `{hashlib.sha256(p.read_bytes()).hexdigest()}` |\n'
text+='\nLes frameworks système Apple proviennent du SDK. Les sources d’Aperture et du générateur de démonstration accompagnent également les binaires. Voir `THIRD_PARTY_NOTICES.md` et `docs/DISTRIBUTION.md`.\n'
(ROOT/'DEPENDENCIES.md').write_text(text)
