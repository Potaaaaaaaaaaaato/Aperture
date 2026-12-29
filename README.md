# Aperture

## Votre cinéma. Réinventé.

**Une expérience Jellyfin native pour Apple TV, iPhone et iPad.**

Vos films, vos séries, votre bibliothèque — sur grand écran ou à portée de main. Avec Aperture, retrouvez votre collection Jellyfin dans une interface claire et aérée, avec des commandes pensées pour la Siri Remote sur Apple TV et pour le tactile sur iPhone et iPad. Parcourez votre bibliothèque, choisissez votre programme et reprenez votre séance là où vous l’aviez laissée.

![Icône d’Aperture sur l’Apple TV](docs/images/home.png)

## Votre bibliothèque trouve sa place sur chaque écran

Aperture se connecte à votre serveur Jellyfin pour vous permettre d’explorer les films et séries que vous possédez déjà. L’application ne fournit ni catalogue ni films ou séries : vos contenus proviennent de votre serveur.

- **Trouvez votre prochain programme.** Parcourez les films et séries, choisissez un genre ou recherchez un titre.
- **Reprenez votre séance.** Retrouvez vos films et épisodes en cours dans Reprendre, avec une progression enregistrée sur Jellyfin.
- **Gardez vos favoris à portée de main.** Retrouvez vos films et séries préférés au même endroit, avec des favoris synchronisés avec votre compte Jellyfin.
- **Explorez une série entière.** Choisissez une saison, parcourez ses épisodes et lancez la lecture.
- **Organisez votre accueil.** Un appui long sur une carte donne accès aux actions vu/non vu, favoris et masquage de l’accueil. Le masquage reste local à Aperture et ne supprime aucun média de votre serveur.

### Sur Apple TV

Les affiches et votre bibliothèque occupent le premier plan dans une interface conçue pour le grand écran. Naviguez avec la Siri Remote, ouvrez une fiche et choisissez votre prochaine séance.

![Page d’accueil d’Aperture sur Apple TV](docs/images/accueil.png)

![Fiche d’un film dans Aperture sur Apple TV](docs/images/fiche-contenu.png)

### Sur iPhone et iPad

Sur iPhone, votre bibliothèque vous accompagne dans une interface compacte. Sur iPad, les affiches profitent du grand écran, la navigation prend place en haut et les fiches présentent leurs informations côte à côte lorsque l’espace le permet. Les deux appareils partagent les mêmes fonctionnalités et préférences de lecture disponibles ; les réglages restent propres à chaque appareil.

<p align="center">
  <img src="docs/images/ios/accueil-ipad.PNG" alt="Accueil d’Aperture sur iPad" height="300">
</p>

<p align="center">
  <img src="docs/images/ios/fiche-film-ipad.PNG" alt="Fiche d’un film dans Aperture sur iPad" height="300">
</p>

<p align="center">
  <img src="docs/images/ios/serie-eisodes-ipad.PNG" alt="Saisons et épisodes d’une série sur iPad" height="300">
</p>

## Installez-vous. Lancez votre séance.

Le lecteur garde l’essentiel à portée de main : lecture, pause, retour ou avance de 15 secondes, barre de progression, choix de la piste audio et des sous-titres. Définissez vos langues préférées et la taille des sous-titres texte selon vos habitudes.

Vous pouvez activer l’enchaînement automatique des épisodes ou passer les introductions, récapitulatifs et génériques lorsque votre serveur fournit les repères nécessaires. Ces options restent votre choix ; l’enchaînement automatique est désactivé par défaut.

### À la télécommande

Sur Apple TV, la barre de lecture et les boutons permettent de reculer ou d’avancer par pas de 15 secondes. Les commandes de cadrage permettent d’ajuster l’image ou de remplir l’écran.

![Commandes de lecture d’Aperture sur Apple TV](docs/images/lecteur.png)

### Du bout des doigts

Un double toucher à gauche de la vidéo recule de 15 secondes ; à droite, il avance de 15 secondes. Répétez les doubles touchers pour cumuler les sauts : trois doubles touchers correspondent à 45 secondes. Un indicateur affiche le déplacement demandé.

Regardez vos contenus en portrait ou en paysage. Écartez deux doigts pour remplir l’écran en rognant les bords de l’image ; rapprochez-les pour retrouver l’image entière. Un toucher sur la vidéo affiche ou masque les commandes, même en pause. Elles s’effacent aussi après quelques secondes d’inactivité.

Sur les appareils compatibles, le Picture in Picture permet de poursuivre la lecture dans une fenêtre flottante. Un bouton dédié apparaît lorsque le système le permet.

![Lecteur d’Aperture sur iPad avec ses commandes](docs/images/ios/lecteur-ipad.PNG)

## Une interface native sur chaque plateforme

Aperture est développé en Swift et SwiftUI, avec les composants d’interface natifs d’Apple. Les grilles, les fiches et les commandes s’adaptent à l’espace disponible. Choisissez une apparence claire, sombre ou suivant le réglage de votre appareil.

La priorité : une interface simple, une navigation réactive et une utilisation attentive des ressources. La lecture dépend aussi de votre appareil, de votre réseau, de vos médias et de votre serveur Jellyfin.

Connectez-vous avec votre compte Jellyfin ou utilisez la connexion rapide si votre serveur l’autorise. Depuis les paramètres, vous pouvez également autoriser une autre application Jellyfin à l’aide de son code de connexion rapide.

![Paramètres d’Aperture sur iPad](docs/images/ios/parametres-ipad.PNG)

## Installation

Aperture est en développement actif. Ce dépôt fournit le code source commun aux trois plateformes. Vous pouvez compiler l’application avec Xcode ou utiliser les fichiers d’installation des versions publiées.

### Fichiers d’installation (IPA)

Les fichiers d’installation des versions publiées sont disponibles dans les
[Releases GitHub](https://github.com/Potaaaaaaaaaaaato/Aperture/releases) :
un IPA pour **iPhone et iPad**, un autre pour **Apple TV**, accompagnés de leurs
sources correspondantes et de toutes les licences. Les IPA sont **non signés** :
vous devez les signer avec votre propre configuration Apple avant de les installer.

La [version 0.8.0](https://github.com/Potaaaaaaaaaaaato/Aperture/releases/tag/v0.8.0) est disponible.
Les compilations manuelles peuvent aussi être récupérées dans les
[artefacts GitHub Actions](https://github.com/Potaaaaaaaaaaaato/Aperture/actions/workflows/gpl-ipa.yml),
après connexion à GitHub. Les instructions et conditions de redistribution figurent
dans le [guide des IPA et des sources](docs/DISTRIBUTION.md).

### Ce qu’il vous faut

- Une Apple TV sous **tvOS 26.0 minimum**, un iPhone sous **iOS 26.0 minimum**, un iPad sous **iPadOS 26.0 minimum**, ou un simulateur compatible.
- Un Mac avec **Xcode** et les outils de la plateforme choisie. Le projet unifié a été compilé avec **Xcode 27.3** ; les versions antérieures n’ont pas été vérifiées pour cette réunification.
- **Python 3** et une connexion Internet pour préparer la dépendance du lecteur vidéo.
- Votre propre compte de signature Apple pour installer l’application sur un appareil.
- Un **serveur Jellyfin** accessible et un compte autorisé à lire vos médias.

### Installer avec Xcode

1. Récupérez les sources de la branche **main**, commune à l’Apple TV, à l’iPhone et à l’iPad. Avant `prepare_mpv.sh`, reconstruisez le moteur GPL en suivant le [guide de compilation](docs/DISTRIBUTION.md#exécution-locale) :

   ```sh
   git clone --branch main https://github.com/Potaaaaaaaaaaaato/Aperture.git
   cd Aperture
   ```

   Reconstruisez ensuite le moteur selon le guide ci-dessus, puis ouvrez le projet :

   ```sh
   bash Scripts/prepare_mpv.sh
   open Aperture.xcodeproj
   ```

2. Choisissez le schéma **Aperture** pour Apple TV ou **Aperture-iOS** pour iPhone et iPad.
3. Dans la cible correspondante, ouvrez **Signing & Capabilities** et choisissez votre propre **Team**. Pour une première installation, utilisez un **Bundle Identifier** unique. Pour mettre à jour une installation existante en préservant ses données et sa session, conservez son identifiant, son équipe de signature et ses droits Keychain ; ne désinstallez pas l’application.
4. Connectez votre iPhone ou iPad au Mac, ou jumelez votre Apple TV avec Xcode. Sélectionnez l’appareil comme destination, puis choisissez **Run**. Vous pouvez aussi sélectionner un simulateur compatible. Activez le mode développeur si le système le demande.
5. Ouvrez Aperture, saisissez l’adresse de votre serveur Jellyfin et connectez-vous avec votre compte ou par connexion rapide.

L’interface est actuellement en français. Les formats disponibles et certaines options audio ou de sous-titres dépendent de vos médias et de votre serveur.

Pour les commandes détaillées et l’architecture du projet commun, consultez le [guide de compilation](docs/BUILDING.md).

La [chaîne de compilation GPL](docs/DISTRIBUTION.md) prépare des IPA non signés accompagnés de toutes leurs sources et licences. Le moteur est reconstruit sans l’option nonfree ; l’ancien binaire amont est exclu. La signature et l’installation sur appareil restent à effectuer avec votre propre configuration Apple.

## Un projet indépendant

Aperture est un projet indépendant, non affilié à Apple ou à Jellyfin et non approuvé par ces organisations.

Merci à **Streamyfin et ses contributeurs**, **MPVKit**, **mpv**, **FFmpeg**, ainsi qu’aux **auteurs des polices Noto et à Adobe** pour les composants utilisés par Aperture. Les crédits complets et les licences tierces applicables figurent dans les [mentions tierces](THIRD_PARTY_NOTICES.md).

## Licence

Le code source original d’Aperture est distribué sous la **licence GNU General Public License, version 3 uniquement (GPL-3.0-only)**. Le texte complet est disponible dans le fichier [LICENSE](LICENSE).

Copyright © 2026 Potaaaaaaaaaaaato.

Vous pouvez utiliser, étudier, modifier et redistribuer ce code dans les conditions de la GPL-3.0. Si vous distribuez une version modifiée, les obligations de la GPL concernant la licence, les mentions et la fourniture du code source correspondant s’appliquent. Le logiciel est fourni sans garantie.

Les composants tiers conservent leurs licences, leurs droits d’auteur et leurs crédits, détaillés dans les [mentions tierces](THIRD_PARTY_NOTICES.md). Cette licence ne s’attribue pas les droits sur les marques, affiches ou images de films visibles dans les captures.
