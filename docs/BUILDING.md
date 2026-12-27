# Compiler Aperture

[Présentation d’Aperture](../README.md)

### Architecture et performances

`Sources/Aperture` contient l’application SwiftUI, les modèles d’interface, le système graphique, le trousseau, le cache d’images et l’hôte du lecteur. `Sources/ApertureCore` contient les modèles Jellyfin typés, le client URLSession/async-await, la pagination, les préférences et politiques de lecture. `Playback/MPV` adapte les fichiers natifs de Streamyfin sans React Native, Expo ni moteur JavaScript. UIKit/AVFoundation assurent le rendu et l’intégration système. `Tests/ApertureCoreTests` vérifie le cœur avec des données simulées, sans serveur personnel.

Le cache mémoire des illustrations est borné et les miniatures sont décodées hors du thread principal. Les catalogues sont paginés et les tâches inutiles annulées. Les mises à jour après lecture sont événementielles, sans interrogation périodique de l’accueil. Aucun benchmark ni engagement universel de performances n’est annoncé.

### Prérequis et dépendances

- Mac avec Xcode et SDK tvOS. Xcode **27.3 (27C47)** est l’outil utilisé pour cette préparation ; les versions antérieures n’ont pas été vérifiées. Python 3 est nécessaire aux scripts. Le manifeste Swift demande les outils Swift 5.9 minimum.
- Simulateur tvOS, ou Apple TV respectant la cible minimale avec votre propre configuration de signature Apple.
- Serveur Jellyfin accessible et compte autorisé à lire les médias. Adresse et identifiants sont saisis à l’exécution ; aucun n’est inclus.
- Accès Internet pour récupérer les sources et entrées figées de la reconstruction GPL de MPVKit **0.41.0-av5**, qui regroupe libmpv, FFmpeg et leurs bibliothèques. Quatre polices Noto intégrées servent aux sous-titres. Aucun CocoaPods, npm ou dossier local Streamyfin n’est nécessaire.

### Compilation et installation

Depuis la racine du dépôt, reconstruire le moteur GPL selon [DISTRIBUTION.md](DISTRIBUTION.md), puis exécuter `bash Scripts/prepare_mpv.sh` et ouvrir `Aperture.xcodeproj`. Le script installe uniquement une archive GPL accompagnée de son relevé de construction ; il refuse l’ancien moteur nonfree. Les sources et recettes complètes sont figées dans `Scripts/Distribution/`.

Choisir le schéma partagé **Aperture**, un simulateur Apple TV installé, puis Run. Pour votre Apple TV, sélectionner votre Development Team et un identifiant de bundle unique dans Signing & Capabilities, jumeler l’appareil avec Xcode, le sélectionner puis Run. La signature utilise les substitutions Xcode ; aucun identifiant d’équipe personnel, certificat ou profil n’est fourni. Ne pas versionner vos réglages de signature ou d’utilisateur.

Depuis la racine du dépôt, ces commandes compilent en Debug simulateur et Release appareil sans signature, puis exécutent les tests Swift :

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

Ces compilations n’installent pas l’application et ne valident pas le trousseau. L’exécution sur simulateur nécessite une signature adaptée. Après ajout de sources ou ressources, régénérer le projet avec `python3 Scripts/generate_project.py` et réappliquer au besoin vos réglages privés de signature.

La vidéo de démonstration `Sources/Aperture/Resources/sample.mp4` est incluse et embarquée dans l’application (8061363 octets, environ 8.1 Mo, H.264 720p). L’entrée « Lire la vidéo de démonstration » dans les paramètres (ou « Découvrir le lecteur » avant connexion) permet de vérifier le lecteur sans serveur Jellyfin. Les autres vidéos de test restent exclues ; la lecture de la bibliothèque Jellyfin est indépendante de cet échantillon. Sa provenance figure dans les [mentions tierces](../THIRD_PARTY_NOTICES.md).

### Dépendances tierces et redistribution

Le dépôt source ne contient aucun binaire MPVKit ou d’application. L’ancien artefact amont nonfree est exclu. La nouvelle chaîne reconstruit un moteur GPLv3, vérifie ses entrées et prépare les sources correspondantes avec les IPA non signés. Les IPA et leurs sources doivent toujours être conservés ensemble. Voir [la procédure de distribution GPL](DISTRIBUTION.md). Voir les [mentions tierces](../THIRD_PARTY_NOTICES.md) et l’[inventaire des dépendances](../DEPENDENCIES.md).

### Cible commune iPhone et iPad

Le schéma **Aperture-iOS** construit une application native distincte pour iOS/iPadOS **26.0 minimum**. La cible universelle partage les fonctionnalités iPhone/iPad avec des dispositions adaptées : onglets natifs, fiches et lecteur selon la taille de fenêtre. Aucun port macOS ou Mac Catalyst n’est activé.

Les deux cibles lient effectivement le package local **ApertureCore** au lieu de compiler ses fichiers parmi les sources de l’application. Les modèles de lecture et le moteur MPV restent communs ; les vues mobiles sont dans `Sources/Aperture/Mobile`. Le générateur maintient les deux cibles et leurs schémas.

```sh
python3 Scripts/generate_project.py
bash Scripts/prepare_mpv.sh
xcodebuild -project Aperture.xcodeproj -scheme Aperture-iOS \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath .build/ios CODE_SIGNING_ALLOWED=NO build
```

Le moteur GPL reconstruit conserve les quatre variantes iOS/tvOS, appareil et simulateur. Le minimum iOS 26 permet les boutons Liquid Glass natifs. Le profil de lecture iOS garde prudemment les limites SDR/H.264/1080p existantes ; les capacités matérielles iPhone restent à valider.

Le lecteur iOS active le Picture in Picture natif depuis sa couche vidéo mpv : bouton dédié lorsque le système le permet et démarrage automatique au passage en arrière-plan. Le mode `audio` en arrière-plan est déclaré pour ce parcours. Le lecteur reste présenté derrière la fenêtre flottante pour permettre le retour au même contenu. Sans PiP actif ou en cours de démarrage, le passage en arrière-plan met la lecture en pause ; les interruptions audio et le retrait d’une sortie audio conservent leur pause. La fermeture de la fenêtre PiP met également la lecture en pause, sauf lors du retour au lecteur. Le simulateur iPhone 16 / iOS 26.1 annonce PiP non pris en charge ; le fonctionnement du PiP a été confirmé par l’utilisateur sur iPhone physique le 12 décembre 2026. AirPlay et HDR restent à valider.

Les variantes iOS/iPadOS et Apple TV utilisent le même moteur reconstruit en GPLv3. Le workflow manuel prépare leurs IPA non signés et leurs sources ; aucune publication ni signature Apple n’est automatique. Les validations de compilation ne remplacent pas les essais sur appareils physiques.


### Icônes iPhone et iPad

La cible Aperture-iOS utilise `Aperture-iOS.appiconset` dans le catalogue
existant ; la cible tvOS conserve `Aperture.brandassets`. Les masters 1024 pixels
standard, sombre et teinté sont fournis, et Xcode produit les tailles système.
Des exports nommés pour iPhone/iPad sont dans `Artwork/iOS`, avec un manifeste
et un pack `Artwork/Aperture-iOS-icons.zip`.

Le symbole est extrait des calques tvOS déjà présents, sans modification de
ces fichiers. Pour régénérer les images et le pack sur Mac :

```sh
swift Scripts/generate_ios_icons.swift
python3 Scripts/generate_project.py
python3 Scripts/package_ios_icons.py
```

### Projet commun Apple TV, iPhone et iPad

Le projet `Aperture.xcodeproj` contient deux cibles : `Aperture` pour tvOS et `Aperture-iOS` pour iOS/iPadOS. Les vues de télécommande restent dans `Features` et `Playback/PlayerScreen.swift`, les vues tactiles dans `Mobile`. `PlaybackModel.swift`, le moteur MPV, les modèles de catalogue, le cache et le trousseau sont partagés ; `ApertureCore` reste un package local unique lié par les deux cibles.

Les identifiants de mise à jour restent `local.aperture.tv` et `local.aperture.ios`. Conserver aussi le préfixe d’application et les groupes Keychain de l’installation existante ; changer d’équipe peut empêcher l’accès à une session. Les clés des préférences ne sont pas migrées : thèmes distincts `tv.appearance` / `mobile.appearance`, lecture et masquage locaux par serveur/compte. La version commune actuelle est **0.8.0 (build 10)** sur les deux cibles. Les numéros sont déclarés dans leurs Info.plist respectifs et doivent rester synchronisés pour les livraisons communes.

Le zoom automatique reconnaît le ratio affiché 4:3 (tolérance 0,02), sans détecter les bandes encodées. Le choix manuel est prioritaire pour la lecture courante : pincement sur mobile, Ajuster / Remplir l’écran sur Apple TV. Le rendu conserve sa surface plein écran et les proportions de l’image.

Pour lancer sur simulateur avec le Keychain, utiliser une signature ad hoc Xcode et le fichier de droits fourni, par exemple `CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=-`. Vérifier les droits simulés du produit avant de mettre à jour une installation existante. Ne pas désinstaller l’application pour une mise à jour.

Les réglages personnels de signature doivent rester dans une configuration locale ignorée ou dans les réglages Xcode de l’utilisateur, sans identifiant personnel dans le projet partagé.
