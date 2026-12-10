# Third-party notices / Mentions tierces

Original Aperture source code: Copyright © 2026 Potaaaaaaaaaaaato, licensed under GNU GPL version 3 only (`GPL-3.0-only`); see [LICENSE](LICENSE). Third-party licenses and notices below remain applicable.

Code source original d’Aperture : Copyright © 2026 Potaaaaaaaaaaaato, sous GNU GPL version 3 uniquement (`GPL-3.0-only`) ; voir [LICENSE](LICENSE). Les licences et mentions tierces ci-dessous restent applicables.

## English

### Streamyfin native player — MPL-2.0

Source: [Streamyfin](https://github.com/streamyfin/streamyfin), `modules/mpv-player/ios/`. Credit: Streamyfin and its contributors. The following files were adapted into `Sources/Aperture/Playback/MPV/`:

`PlayerEngineProtocols.swift`, `PlayerEngine.swift`, `MPVLayerRenderer.swift`, `PlayerAudioSession.swift`, `MPVNowPlayingManager.swift`, `PiPController.swift`, `SubtitleLayout.swift`, `DeinterlaceLog.swift`, `PlayerPreset.swift`.

The original hashes are retained in [streamyfin-provenance.json](Licenses/streamyfin-provenance.json). An exact upstream commit has not been established from the original source snapshot; hashes must not be presented as a verified release identifier. Adaptations include native redacted logging, end-of-file error delivery and integration into an independent SwiftUI host. The original source checkout is not part of this repository and is not required to build.

These files, including modifications, remain subject to [MPL-2.0](Licenses/Streamyfin-MPL-2.0.txt). Retain notices and make the covered source available to recipients. Combination with a GPL work must follow MPL section 3.3, where applicable; see [Mozilla’s explanation](https://www.mozilla.org/en-US/MPL/2.0/FAQ/). No upstream Exhibit B incompatibility notice was found in the copied player files. For the Larger Work combined with GPL-licensed MPVKit, these covered files are additionally made available under GPL version 3 pursuant to MPL section 3.3, while their MPL terms and notices remain available.

The active monochrome icon catalogue is the Aperture v3 geometric design. Earlier Streamyfin-derived v2 logos are excluded. The bundled demonstration video `Sources/Aperture/Resources/sample.mp4` is copied unchanged from Streamyfin’s `assets/sample_subtitled.mp4` ([source](https://github.com/streamyfin/streamyfin/blob/develop/assets/sample_subtitled.mp4)); credit for the supplied resource belongs to Streamyfin and its contributors. Its SHA-256 is `7a85312bad01b3eac6ba6708f8cd22992c3d4a6ce815de9c38eb4ee46a69c958`. This provenance does not attribute authorship of the video to Aperture or place third-party media under the application code license.

### MPVKit and combined libraries — redistribution blocked

Direct dependency: [streamyfin/MPVKit, tag 0.41.0-av5](https://github.com/streamyfin/MPVKit/tree/0.41.0-av5). Credit also belongs to the original MPVKit maintainers, mpvkit/MPVKit, kingslay/FFmpegKit and fork contributors acknowledged upstream.

The setup script downloads [MPVKit.xcframework.zip](https://github.com/streamyfin/MPVKit/releases/download/0.41.0-av5/MPVKit.xcframework.zip), SHA-256:

```text
80a79fbb34b1a3ae84744fe7bb9d365d2a006a5f617460933b7ce777251d3618
```

Only tvOS device and simulator slices are extracted; the library payload is unchanged. The archive is not committed. The checksum pins the observed artifact and is not an independent publisher signature.

The upstream podspec declares GPL-3.0 and static linking. Its [GPL text](Licenses/MPVKit-GPL-3.0.txt) is retained. **However, the actual artifact contains FFmpeg `--enable-nonfree`, and both tvOS slices contain `nonfree and unredistributable` license strings.** Upstream GPL branding alone is not sufficient to clear this artifact. [FFmpeg’s configure script](https://github.com/FFmpeg/FFmpeg/blob/n8.1/configure) explicitly describes the resulting libraries and binaries as unredistributable with this option.

Do not redistribute the framework or an application linked with it in this state. A compliant rebuild or replacement, exact source/build provenance, a complete transitive license inventory and corresponding-source arrangements must be established before binary distribution. Original Aperture source code is licensed under GPL-3.0-only. This does not repair the nonfree artifact. This source preparation is not a compliance certification.

The [build recipe inventory](DEPENDENCIES.md) records upstream dependency tags; these are not all the underlying library version numbers. The upstream SwiftPM manifest points to a different archive than the podspec used here, so substituting the package would silently change the player and has not been done.

### Noto subtitle fonts — SIL OFL 1.1

Unmodified fonts copied from Streamyfin’s subtitle resources, with their embedded notices preserved:

- Noto Sans Regular: Copyright 2022 The Noto Project Authors (https://github.com/notofonts/latin-greek-cyrillic).
- Noto Sans Arabic Regular: Copyright 2022 The Noto Project Authors (https://github.com/notofonts/arabic).
- Noto Sans Hebrew Regular: Copyright 2024 The Noto Project Authors (https://github.com/notofonts/hebrew).
- Noto Sans CJK SC Regular: © 2014–2021 Adobe (http://www.adobe.com/).

Full [SIL Open Font License 1.1](Licenses/Noto-OFL.txt) is retained. Keep these notices and the license with the fonts; do not sell the fonts on their own or apply an application code license to them. Embedded designer/manufacturer credits remain intact.

### Apple platform

SwiftUI, UIKit, Foundation, AVFoundation, AVKit, Metal and other system frameworks are provided by the Apple SDK/platform and are not redistributed as source in this repository. Developers need their own Xcode and signing setup under Apple’s applicable terms. Apple and Jellyfin names identify compatibility and inspiration; they do not imply affiliation.

## Français

### Lecteur natif Streamyfin — MPL-2.0

Origine : [Streamyfin](https://github.com/streamyfin/streamyfin), `modules/mpv-player/ios/`. Crédits : Streamyfin et ses contributeurs. Les neuf fichiers énumérés dans la section anglaise ont été adaptés dans `Sources/Aperture/Playback/MPV/`. Les empreintes originales figurent dans [streamyfin-provenance.json](Licenses/streamyfin-provenance.json). Aucun commit amont exact n’a pu être établi à partir de la copie originale ; les empreintes n’identifient pas une version amont vérifiée.

Les adaptations concernent notamment la journalisation native expurgée, les erreurs de fin de fichier et l’hôte SwiftUI indépendant. Le dossier Streamyfin original n’est ni inclus ni nécessaire. Les fichiers et modifications restent soumis à la [MPL-2.0](Licenses/Streamyfin-MPL-2.0.txt) : conserver les mentions et fournir les sources couvertes aux destinataires. Une combinaison GPL doit respecter la section 3.3 de la MPL selon son applicabilité ; voir [Mozilla](https://www.mozilla.org/en-US/MPL/2.0/FAQ/). Aucun avis d’incompatibilité Exhibit B n’a été trouvé dans les fichiers copiés. Pour l’ensemble combiné au moteur MPVKit sous GPL, ces fichiers couverts sont également proposés sous GPL version 3 conformément à la section 3.3 de la MPL ; leurs conditions et mentions MPL sont conservées.

Le catalogue actif utilise le dessin géométrique monochrome Aperture v3. Les anciens logos v2 dérivés de Streamyfin restent exclus. La vidéo de démonstration `Sources/Aperture/Resources/sample.mp4` est copiée sans modification depuis `assets/sample_subtitled.mp4` de Streamyfin ([source](https://github.com/streamyfin/streamyfin/blob/develop/assets/sample_subtitled.mp4)) ; Streamyfin et ses contributeurs sont crédités pour la ressource fournie. Son empreinte SHA-256 figure plus haut. Cette provenance n’attribue pas la création de la vidéo à Aperture et ne place pas les médias tiers sous la licence du code de l’application.

### MPVKit et bibliothèques combinées — redistribution bloquée

La dépendance directe est [streamyfin/MPVKit 0.41.0-av5](https://github.com/streamyfin/MPVKit/tree/0.41.0-av5). Les mainteneurs MPVKit originaux, mpvkit/MPVKit, kingslay/FFmpegKit et les contributeurs des forks sont également crédités. Le script télécharge l’archive indiquée plus haut, vérifie son SHA-256 et extrait les tranches tvOS sans modifier leur contenu binaire. L’archive n’est pas versionnée ; son empreinte ne constitue pas une signature indépendante.

Le podspec amont déclare GPL-3.0 et une liaison statique ; le [texte GPL](Licenses/MPVKit-GPL-3.0.txt) est conservé. **L’artefact réel contient cependant FFmpeg avec `--enable-nonfree` et la mention `nonfree and unredistributable` dans ses deux tranches tvOS.** L’étiquette GPL amont ne suffit donc pas. Le [script FFmpeg](https://github.com/FFmpeg/FFmpeg/blob/n8.1/configure) décrit explicitement ces bibliothèques et binaires comme non redistribuables.

Ne pas redistribuer ce framework ni une application liée en l’état. Une reconstruction ou un remplacement conforme, les sources et recettes exactes, l’inventaire transitif complet des licences et les modalités de fourniture du code source correspondant doivent être établis avant distribution binaire. Le code source original d’Aperture est sous GPL-3.0-only. Ce choix ne corrige pas cet artefact nonfree. Cette préparation n’est pas une certification de conformité.

[DEPENDENCIES.md](DEPENDENCIES.md) inventorie les tags des recettes amont, qui ne sont pas tous les versions réelles des bibliothèques. Le manifeste SwiftPM amont pointe vers une autre archive que le podspec utilisé ici ; aucune substitution silencieuse du moteur n’a été faite.

### Polices Noto — SIL OFL 1.1

Les quatre polices de sous-titres sont inchangées ; leurs copyrights exacts figurent plus haut et leurs métadonnées intégrées sont conservées. Elles proviennent des ressources de Streamyfin. Le [texte OFL 1.1](Licenses/Noto-OFL.txt) accompagne les polices. Conserver copyrights et licence, ne pas vendre les polices seules ni les placer sous la licence du code de l’application. Les crédits intégrés des dessinateurs et fabricants sont préservés.

### Plateforme Apple

SwiftUI, UIKit, Foundation, AVFoundation, AVKit, Metal et les autres frameworks système proviennent du SDK Apple et ne sont pas redistribués comme sources ici. Chaque développeur utilise Xcode et sa propre signature selon les conditions Apple applicables. Les noms Apple et Jellyfin indiquent la compatibilité ou l’inspiration, sans affiliation.
