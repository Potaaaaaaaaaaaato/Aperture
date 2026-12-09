# Aperture

## English

**Your cinema. Reimagined.**  
A native Jellyfin experience for Apple TV.

**Great software shouldn't require the latest hardware.**

Aperture is an independent tvOS client for your own Jellyfin library, built in Swift and SwiftUI. Its interface takes inspiration from the official Apple TV application, with a stable background, spacious layouts and native remote navigation. Aperture is not affiliated with or endorsed by Apple or Jellyfin.

### Development status

Aperture is in active development. Apple TV HD (A8, 1080p) is the reference development and test device. This is a design priority, not a promise of performance on every media file or device. The project currently targets tvOS 26.0 or later. A successful build does not certify playback, audio output, memory use or long-term stability on hardware.

This repository hosts source code only. No application binary or MPVKit binary is included. The separately downloaded MPVKit artifact contains FFmpeg marked `nonfree and unredistributable`: do not redistribute that artifact or an application linked with it until this issue has been resolved. Hosting these sources is separate from distributing a compiled application. See [third-party notices](THIRD_PARTY_NOTICES.md).

### Implemented features

- Jellyfin server address and username/password sign-in; saved session in the system Keychain.
- Home shelves, continue watching, recent additions, movie and series libraries, genres, progressive loading, search and synchronized favorites.
- Details, season selection and paginated episode lists.
- Native player integration with mpv, playback/resume reporting, play/pause, 15-second seeking and a selectable timeline.
- Audio/subtitle selection, preferred languages and text subtitle sizes; optional automatic next episode, disabled by default.
- Manual or optional automatic recap/introduction/credits skipping when valid server-provided segments exist.
- Configurable playback bitrate ceiling and optional lightweight playback diagnostics.

The conservative playback profile requests H.264, 1080p SDR. Direct play or server transcoding depends on the media, Jellyfin and the device. Codec, HDR and surround compatibility are not universally guaranteed. Some track changes during transcoding remain limited. Quick Connect, downloads, Cast, SyncPlay, multiple accounts and dynamic Top Shelf are not implemented as supported features. The user interface currently uses French strings; bilingual repository documentation does not imply a fully localized application.

### Architecture and performance

`Sources/Aperture` contains the SwiftUI application, feature models, design system, Keychain storage, artwork cache and player host. `Sources/ApertureCore` contains typed Jellyfin models, the URLSession/async-await API client, pagination, playback preferences and policies. `Playback/MPV` adapts native player files from Streamyfin without React Native, Expo or a JavaScript runtime. UIKit/AVFoundation support native rendering and platform integration. `Tests/ApertureCoreTests` exercises the core using fixtures, without a personal Jellyfin server.

The artwork memory cache is bounded and thumbnails are decoded off the main thread. Catalogue requests are paginated; unnecessary tasks are cancelled. Playback updates use event-driven coordination rather than periodic home polling. No benchmark or universal performance claim is made.

### Requirements and dependencies

- A Mac with Xcode and the tvOS SDK. Xcode **27.2 (27B52)** is the toolchain used for this preparation; older Xcode releases have not been verified. Python 3 is needed by setup scripts. The Swift package manifest requires Swift tools 5.9 or later.
- A tvOS simulator, or an Apple TV meeting the deployment target and your own Apple signing setup.
- An accessible Jellyfin server and account with playback permissions. Server address and credentials are entered at runtime; none are included.
- Internet access for the MPVKit **0.41.0-av5** download. It combines libmpv, FFmpeg and supporting libraries. Four bundled Noto fonts are used for subtitles. No CocoaPods, npm or local Streamyfin checkout is needed.

### Build and installation

From the repository root:

```sh
# Downloads the pinned dependency and checks its SHA-256.
# For local verification only while the redistribution issue remains unresolved.
bash Scripts/prepare_mpv.sh
open Aperture.xcodeproj
```

Select the **Aperture** scheme and an installed Apple TV simulator, then Run. The shared scheme is included. To install on your Apple TV, choose your own Development Team and unique bundle identifier in Signing & Capabilities, pair the device with Xcode, select it and Run. Signing identifiers use Xcode substitutions; no personal team, certificate or provisioning profile is supplied. Do not commit your signing or user settings.

For an unsigned compilation check:

```sh
xcodebuild -project Aperture.xcodeproj -scheme Aperture \
  -configuration Debug -sdk appletvsimulator \
  -destination 'generic/platform=tvOS Simulator' \
  -derivedDataPath .build/simulator CODE_SIGNING_ALLOWED=NO build

xcodebuild -project Aperture.xcodeproj -scheme Aperture \
  -configuration Release -sdk appletvos \
  -destination 'generic/platform=tvOS' \
  -derivedDataPath .build/device CODE_SIGNING_ALLOWED=NO build

swift test --scratch-path .build/core
```

Unsigned build checks do not install the application or verify Keychain access. Simulator execution requires appropriate signing. If sources or resources are added, regenerate the project with `python3 Scripts/generate_project.py`; reapply private signing settings locally as needed.

Test videos are intentionally excluded. The existing “Découvrir le lecteur” demo entry expects a local `sample.mp4` and cannot play in this source-only preparation. Jellyfin playback does not use this sample. The sample is an optional local development resource; the source repository does not include demo media. Screenshots may illustrate the README independently of this local demo.

### Credits and licensing

Thanks to Streamyfin and its contributors for the native player, the MPVKit maintainers and fork contributors, mpv, FFmpeg and their dependency authors, and the Noto Project Authors and Adobe for subtitle fonts. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and `Licenses/` for retained terms, provenance and current limitations.

The owner has deferred selection of a license for original Aperture work. No permission to reuse that original work is granted by a project-wide license at this stage. Third-party license grants and notices remain applicable. Repository privacy does not waive redistribution obligations. Do not distribute application binaries until the dependency and license issues have been resolved.

## Français

**Votre cinéma. Réinventé.**  
Une expérience Jellyfin native pour Apple TV.

**Un excellent logiciel ne devrait pas nécessiter le matériel dernier cri.**

Aperture est un client tvOS indépendant pour votre bibliothèque Jellyfin, développé en Swift et SwiftUI. Son interface s’inspire de l’application Apple TV officielle : fond stable, compositions aérées et navigation native à la télécommande. Aperture n’est ni affilié à Apple ou à Jellyfin, ni approuvé par ces organisations.

### État du développement

Aperture est en développement actif. L’Apple TV HD (A8, 1080p) est l’appareil de développement et de test de référence. Cette priorité de conception ne garantit pas les performances sur chaque média ou appareil. Le projet cible actuellement tvOS 26.0 minimum. Une compilation réussie ne valide pas la lecture, la sortie audio, la mémoire ou la stabilité prolongée sur appareil physique.

Ce dépôt héberge uniquement les sources. Aucun binaire d’application ou de MPVKit n’est inclus. L’artefact MPVKit récupéré séparément contient FFmpeg avec la mention `nonfree and unredistributable` : ne pas redistribuer cet artefact ni une application liée avant résolution de ce point. L’hébergement des sources est distinct de la distribution d’une application compilée. Voir les [mentions tierces](THIRD_PARTY_NOTICES.md).

### Fonctionnalités développées

- Connexion Jellyfin par adresse de serveur et nom d’utilisateur/mot de passe ; session conservée dans le trousseau système.
- Accueil, reprise, ajouts récents, bibliothèques de films et séries, genres, chargement progressif, recherche et favoris synchronisés.
- Fiches, sélection des saisons et listes d’épisodes paginées.
- Intégration native de mpv, suivi de lecture/reprise, lecture/pause, sauts de 15 secondes et barre sélectionnable.
- Choix audio/sous-titres, langues préférées et taille des sous-titres texte ; épisode suivant automatique optionnel, désactivé par défaut.
- Sauts manuels ou automatiques optionnels de récapitulatif/introduction/générique selon les repères valides fournis par le serveur.
- Plafond de débit configurable et diagnostic léger optionnel.

Le profil prudent demande du H.264 1080p SDR. Lecture directe et transcodage dépendent du média, de Jellyfin et de l’appareil. La compatibilité codecs, HDR et audio multicanal n’est pas garantie universellement. Certains changements de pistes en transcodage restent limités. Quick Connect, téléchargements, Cast, SyncPlay, multi-compte et Top Shelf dynamique ne sont pas des fonctionnalités prises en charge. L’interface utilise actuellement des textes français ; la documentation bilingue n’implique pas une application entièrement localisée.

### Architecture et performances

`Sources/Aperture` contient l’application SwiftUI, les modèles d’interface, le système graphique, le trousseau, le cache d’images et l’hôte du lecteur. `Sources/ApertureCore` contient les modèles Jellyfin typés, le client URLSession/async-await, la pagination, les préférences et politiques de lecture. `Playback/MPV` adapte les fichiers natifs de Streamyfin sans React Native, Expo ni moteur JavaScript. UIKit/AVFoundation assurent le rendu et l’intégration système. `Tests/ApertureCoreTests` vérifie le cœur avec des données simulées, sans serveur personnel.

Le cache mémoire des illustrations est borné et les miniatures sont décodées hors du thread principal. Les catalogues sont paginés et les tâches inutiles annulées. Les mises à jour après lecture sont événementielles, sans interrogation périodique de l’accueil. Aucun benchmark ni engagement universel de performances n’est annoncé.

### Prérequis et dépendances

- Mac avec Xcode et SDK tvOS. Xcode **27.2 (27B52)** est l’outil utilisé pour cette préparation ; les versions antérieures n’ont pas été vérifiées. Python 3 est nécessaire aux scripts. Le manifeste Swift demande les outils Swift 5.9 minimum.
- Simulateur tvOS, ou Apple TV respectant la cible minimale avec votre propre configuration de signature Apple.
- Serveur Jellyfin accessible et compte autorisé à lire les médias. Adresse et identifiants sont saisis à l’exécution ; aucun n’est inclus.
- Accès Internet pour récupérer MPVKit **0.41.0-av5**, qui regroupe libmpv, FFmpeg et leurs bibliothèques. Quatre polices Noto intégrées servent aux sous-titres. Aucun CocoaPods, npm ou dossier local Streamyfin n’est nécessaire.

### Compilation et installation

Depuis la racine du dépôt, exécuter `bash Scripts/prepare_mpv.sh`, puis `open Aperture.xcodeproj`. Le script récupère la version figée et vérifie son SHA-256 ; tant que le problème de redistribution subsiste, cet usage reste réservé à la vérification locale.

Choisir le schéma partagé **Aperture**, un simulateur Apple TV installé, puis Run. Pour votre Apple TV, sélectionner votre Development Team et un identifiant de bundle unique dans Signing & Capabilities, jumeler l’appareil avec Xcode, le sélectionner puis Run. La signature utilise les substitutions Xcode ; aucun identifiant d’équipe personnel, certificat ou profil n’est fourni. Ne pas versionner vos réglages de signature ou d’utilisateur.

Les commandes communes ci-dessus compilent en Debug simulateur et Release appareil sans signature, puis exécutent les tests Swift. Ces compilations n’installent pas l’application et ne valident pas le trousseau. L’exécution sur simulateur nécessite une signature adaptée. Après ajout de sources ou ressources, régénérer le projet avec `python3 Scripts/generate_project.py` et réappliquer au besoin vos réglages privés de signature.

Les vidéos de test sont volontairement exclues. L’entrée existante « Découvrir le lecteur » attend un `sample.mp4` local et ne peut pas lire de vidéo dans cette préparation. La lecture Jellyfin n’utilise pas cet échantillon. L’échantillon est une ressource locale de développement facultative ; le dépôt source ne fournit pas de média de démonstration. Des captures peuvent illustrer le README indépendamment de cette démonstration locale.

### Crédits et licences

Merci à Streamyfin et ses contributeurs pour le lecteur natif, aux mainteneurs et contributeurs des forks MPVKit, à mpv, FFmpeg et aux auteurs de leurs dépendances, ainsi qu’aux auteurs Noto et à Adobe pour les polices. Voir [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) et `Licenses/` pour les textes, la provenance et les limites actuelles.

Le choix de licence du travail original Aperture est reporté par son propriétaire. Aucune licence globale n’accorde à ce stade de permission de réutilisation de ce travail original. Les licences et mentions tierces restent applicables. Un dépôt privé ne dispense pas des obligations de redistribution. Ne pas distribuer de binaire avant résolution des dépendances et licences.
