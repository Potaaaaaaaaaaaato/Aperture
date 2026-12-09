# Dependency inventory / Inventaire des dépendances

## English

Direct engine: **MPVKit 0.41.0-av5**, pinned archive and SHA-256 in `Scripts/prepare_mpv.sh`. No external Swift package dependency in `Package.swift`. Apple frameworks come from the SDK. Fonts are pinned by file hashes below.

The table is extracted from the [tagged upstream build recipe](https://github.com/streamyfin/MPVKit/blob/0.41.0-av5/Sources/BuildScripts/XCFrameworkBuild/main.swift). These are **recipe/download tags**, sometimes shared across several libraries, not a verified software bill of materials for every binary object. mpv is GPL-2.0-or-later / LGPL-2.1-or-later depending on configuration; the selected MPVKit fork declares GPL-3.0. FFmpeg licensing depends on configuration and the selected artifact is explicitly nonfree/unredistributable. Full transitive copyright/license texts and exact source revisions remain unresolved; binary redistribution is blocked.

## Français

Moteur direct : **MPVKit 0.41.0-av5**, archive et SHA-256 figés dans `Scripts/prepare_mpv.sh`. `Package.swift` ne contient aucune dépendance Swift externe. Les frameworks Apple viennent du SDK. Les polices sont identifiées ci-dessous par empreinte.

Le tableau provient de la recette amont figée. Il indique des **tags de recette/téléchargement**, parfois communs à plusieurs bibliothèques, et non une nomenclature certifiée de chaque objet binaire. mpv utilise GPL-2.0-or-later / LGPL-2.1-or-later selon sa configuration ; le fork MPVKit retenu déclare GPL-3.0. La licence de FFmpeg dépend de sa configuration et cet artefact est explicitement nonfree/non redistribuable. Les textes et copyrights transitifs complets et révisions exactes restent à établir ; la redistribution binaire est bloquée.

| Component / Composant | Recipe tag / Tag de recette |
| --- | --- |
| libmpv | `v0.41.0` |
| FFmpeg | `n8.1` |
| openssl | `3.3.5` |
| gnutls | `3.8.11` |
| nettle | `3.8.11` |
| gmp | `3.8.11` |
| libass | `0.17.4` |
| libunibreak | `0.17.4` |
| libfreetype | `0.17.4` |
| libfribidi | `0.17.4` |
| libharfbuzz | `0.17.4` |
| libsmbclient | `4.15.13-2512` |
| libdav1d | `1.5.2-xcode` |
| lcms2 | `2.17.0` |
| libplacebo | `7.360.1` |
| libdovi | `3.3.2` |
| vulkan | `1.4.1` |
| libshaderc | `2025.5.0` |
| libuchardet | `0.0.8-xcode` |
| libbluray | `1.4.0` |
| libluajit | `2.1.0-xcode` |
| libuavs3d | `1.2.1-xcode` |

## Font file hashes / Empreintes des polices

| File / Fichier | SHA-256 |
| --- | --- |
| NotoSans-Regular.ttf | `478c558ea716033cd60c03438f628dfa75694dcf6b5f6d505a2f05fd2b4f3823` |
| NotoSansArabic-Regular.ttf | `bdff3e5659d67e67def05b33f749683b9376ae819d65d3dd62ac4640b3aaef48` |
| NotoSansCJKsc-Regular.otf | `2c76254f6fc379fddfce0a7e84fb5385bb135d3e399294f6eeb6680d0365b74b` |
| NotoSansHebrew-Regular.ttf | `cdefaf8efd47045f6820928eba84db5bed7557539328952b5f828315485e02ee` |
