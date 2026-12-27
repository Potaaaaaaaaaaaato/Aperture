# Crédits et licences d’Aperture

Copyright © 2026 Potaaaaaaaaaaaato et les contributeurs d’Aperture.
Le code original est sous **GPL-3.0-only**, texte intégral dans [LICENSE](LICENSE).
Les composants tiers conservent leurs copyrights et licences. Le document texte
des crédits, accessible hors connexion dans les paramètres iOS, iPadOS et Apple TV,
est généré depuis ce fichier, l’inventaire et les textes de `Licenses/`.

## Lecteur natif Streamyfin

[Streamyfin et ses contributeurs](https://github.com/streamyfin/streamyfin),
`modules/mpv-player/ios/`, sont les auteurs du lecteur adapté dans
`Sources/Aperture/Playback/MPV/` : `PlayerEngineProtocols.swift`,
`PlayerEngine.swift`, `MPVLayerRenderer.swift`, `PlayerAudioSession.swift`,
`MPVNowPlayingManager.swift`, `PiPController.swift`, `SubtitleLayout.swift`,
`DeinterlaceLog.swift`, `PlayerPreset.swift`.

Ces fichiers et leurs modifications restent sous [MPL-2.0](Licenses/Streamyfin-MPL-2.0.txt).
Les sources couvertes sont intégralement fournies dans le dépôt et l’archive source.
Les empreintes du snapshot original sont conservées dans
[streamyfin-provenance.json](Licenses/streamyfin-provenance.json) ; le commit d’origine
n’est pas établi. Les adaptations concernent l’intégration SwiftUI indépendante,
les journaux expurgés, les erreurs de fin de lecture et les plateformes prises en charge.
Aucun avis Exhibit B d’incompatibilité avec les licences secondaires n’a été trouvé
dans ces fichiers. Pour l’ensemble combiné au moteur GPL, ils sont également proposés
sous GPL version 3 conformément à la section 3.3 de la MPL ; leurs mentions MPL restent
conservées. Voir la [FAQ officielle MPL](https://www.mozilla.org/en-US/MPL/2.0/FAQ/).

## MPVKit et bibliothèques liées

Crédits aux mainteneurs de [MPVKit](https://github.com/mpvkit/MPVKit),
[Streamyfin/MPVKit](https://github.com/streamyfin/MPVKit), kingslay/FFmpegKit,
mpv et FFmpeg, ainsi qu’aux auteurs des bibliothèques ci-dessous.
Le fork `0.41.0-av5`, commit `09331943dddcd51f75f70cdca535a7bc29be4fcf`,
sert de recette. Les six correctifs du lecteur AVFoundation/AudioUnit/MoltenVK
sont conservés ; l’option FFmpeg `--enable-nonfree` est retirée.
`--enable-gpl` et `--enable-version3` restent activées.
L’application combinée est distribuée sous GPL version 3.

L’ancien binaire amont nonfree est exclu de la chaîne de distribution et le script
d’installation ne le télécharge plus. uavs3d et libdovi sont reconstruits depuis des révisions
publiques figées ; le compilateur et les sources du runtime Rust sont également figés.
Les autres archives de dépendances sont figées par SHA-256.
Leurs sources, sous-modules, recettes et notices sont fournis avec les IPA.
Les empreintes ne remplacent pas une signature de l’éditeur amont.

| Composant | Conditions principales ; auteurs crédités dans les notices conservées |
| --- | --- |
| MPVKit | GPL-3.0 ; mainteneurs MPVKit et contributeurs des forks |
| mpv | GPL-2.0-or-later, ensemble compilé GPLv3 ; auteurs mpv/MPlayer |
| FFmpeg | GPL-3.0-or-later dans cette configuration ; équipe FFmpeg |
| OpenSSL 3 | Apache-2.0 ; The OpenSSL Project Authors |
| GnuTLS | LGPL-2.1-or-later pour la bibliothèque ; Free Software Foundation et contributeurs |
| Nettle / Hogweed | LGPL-3.0-or-later ou GPL-2.0-or-later ; Niels Möller et contributeurs |
| GMP | LGPL-3.0-or-later ou GPL-2.0-or-later ; Free Software Foundation |
| libass | ISC ; auteurs libass |
| FreeType | FreeType License (FTL), notices et modules tiers conservés |
| FriBidi | LGPL-2.1-or-later ; auteurs GNU FriBidi |
| HarfBuzz | Old MIT et notices des sous-composants ; auteurs HarfBuzz |
| libunibreak | zlib ; Tak-Shing Pun, Wu Yongwei et contributeurs |
| Samba / libsmbclient | GPL-3.0-or-later et notices des composants embarqués ; équipe Samba |
| libbluray | LGPL-2.1-or-later ; VideoLAN et contributeurs |
| dav1d | BSD-2-Clause ; VideoLAN, auteurs dav1d et contributeurs |
| lcms2 | MIT ; Marti Maria et contributeurs |
| libplacebo | LGPL-2.1-or-later ; Niklas Haas et contributeurs |
| libdovi / dolby_vision | MIT ; quietvoid et contributeurs ; dépendances Rust inventoriées séparément |
| Runtime Rust, compiler-builtins et libunwind | MIT / Apache-2.0 et conditions LLVM conservées ; The Rust Project Developers et auteurs LLVM |
| MoltenVK | Apache-2.0 ; The Brenwill Workshop Ltd. et contributeurs |
| SPIRV-Cross, SPIRV-Headers, SPIRV-Tools, Vulkan-Headers, Vulkan-Tools | Apache-2.0 et notices conservées ; Khronos Group et contributeurs |
| shaderc | Apache-2.0 ; The Shaderc Authors / Google |
| glslang | licences permissives détaillées dans les fichiers LICENSE ; auteurs glslang |
| cereal | BSD-3-Clause ; Randolph Voorhies, Shane Grant et contributeurs |
| volk | MIT ; Arseny Kapoulkine et contributeurs |
| uchardet | MPL-1.1 / GPL-2.0-or-later / LGPL-2.1-or-later ; auteurs uchardet/Mozilla |
| LuaJIT | MIT ; Mike Pall et contributeurs ; présent dans le framework combiné |
| uavs3d | BSD-3-Clause ; auteurs uavs3d |
| Readline | GPL-3.0-or-later ; dépendance de construction de Samba |

Portions of this software are copyright © 1996–2022 The FreeType Project
(www.freetype.org). All rights reserved.

L’inventaire [DEPENDENCIES.md](DEPENDENCIES.md) donne les sources et révisions.
Les textes intégraux, avis de brevets et listes d’auteurs amont se trouvent dans
[Licenses/ThirdParty](Licenses/ThirdParty), y compris les bibliothèques embarquées,
les crates Rust et les dépendances des outils de construction.
Les mentions dans chaque fichier source restent applicables.
Les sources complètes incluent ces mentions, les correctifs et les recettes.
La procédure de livraison est décrite dans [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md).

## Polices de sous-titres Noto

Polices inchangées sous [SIL Open Font License 1.1](Licenses/Noto-OFL.txt),
avec métadonnées et crédits intégrés conservés :

- Noto Sans Regular : Copyright 2022 The Noto Project Authors (https://github.com/notofonts/latin-greek-cyrillic).
- Noto Sans Arabic Regular : Copyright 2022 The Noto Project Authors (https://github.com/notofonts/arabic).
- Noto Sans Hebrew Regular : Copyright 2024 The Noto Project Authors (https://github.com/notofonts/hebrew).
- Noto Sans CJK SC Regular : © 2014–2021 Adobe (http://www.adobe.com/).

Ne pas vendre les polices seules ; leurs licences propres restent applicables.

## Démonstration et icônes

`Sources/Aperture/Resources/sample.mp4` contient « Serene Mountain Landscape
with Snowy Peaks », par Alexander Gluschenko, fourni sur
[Pexels](https://www.pexels.com/video/serene-mountain-landscape-with-snowy-peaks-30308481/).
Ce média indépendant conserve la [licence Pexels](https://www.pexels.com/license/),
qui autorise l’utilisation dans une application et les modifications ; il n’est
pas placé sous la GPL du code d’Aperture. La version fournie par l’utilisateur
est compressée en H.264 720p, sans audio et sans découpe. La provenance,
les conditions et la transformation figurent dans [Pexels-demo.md](Licenses/Pexels-demo.md)
et les empreintes dans [demo-provenance.json](Licenses/demo-provenance.json).
La vidéo des méduses est remplacée. Le générateur géométrique GPL
`Scripts/generate_demo.swift` ne produit pas la vidéo actuellement embarquée.
Le catalogue d’icônes actif est le dessin géométrique monochrome Aperture v3.

## Plateforme Apple et marques

Les frameworks système Apple et Xcode sont fournis par Apple selon leurs propres
conditions ; ils ne sont pas redistribués comme sources de l’application.
Aucune clé de signature ni profil de provisionnement n’accompagne les IPA non signés.
Apple, Jellyfin, FFmpeg et les autres marques identifient les projets concernés,
sans affiliation ni transfert de droits sur les médias du serveur de l’utilisateur.
