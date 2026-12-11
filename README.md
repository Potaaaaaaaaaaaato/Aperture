# Aperture

## Votre cinéma. Réinventé.

**Une expérience Jellyfin native pour Apple TV.**

Vos films, vos séries, votre bibliothèque — pensés pour le grand écran. Avec Aperture, retrouvez votre collection Jellyfin sur Apple TV dans une interface claire et aérée, avec des commandes conçues pour la Siri Remote. Parcourez votre bibliothèque, choisissez votre programme et reprenez votre séance là où vous l’aviez laissée.

![Icône d'Aperture sur l'Apple TV](docs/images/home.png)

## Portage iPhone — branche `port/ios`

Cette branche ajoute une première version native pour **iPhone sous iOS 26 minimum**, en Swift et SwiftUI, tout en conservant la cible Apple TV. Elle comprend la connexion Jellyfin, l’accueil et la reprise, les films, séries et favoris, la recherche, les fiches et les épisodes paginés, ainsi qu’un lecteur tactile en portrait et paysage. Les boutons Liquid Glass et les modes clair, sombre ou système sont intégrés ; les icônes iPhone et iPad reprennent l’identité monochrome d’Aperture.

Dans Xcode, choisissez le schéma **Aperture-iOS** et un simulateur iPhone installé. Les instructions détaillées figurent dans le [guide de compilation](docs/BUILDING.md). La version iOS de ce lot est **0.2.0 (build 3)**.

L’interface iPad reste à adapter. Les essais sur simulateur ne valident pas les performances, l’autonomie ou le décodage matériel d’un iPhone physique. PiP, AirPlay et HDR restent à valider. Aucun binaire n’est fourni : la dépendance MPVKit actuelle doit être rendue redistribuable avant diffusion d’une application compilée.

Les captures ci-dessous présentent la version Apple TV.

## Votre bibliothèque trouve sa place sur Apple TV

Aperture se connecte à votre serveur Jellyfin pour vous permettre d’explorer les films et séries que vous possédez déjà. L’application ne fournit ni catalogue ni films ou séries : vos contenus proviennent de votre serveur.

Son interface met les affiches et votre bibliothèque au premier plan, avec une navigation familière et de l’espace pour chaque titre.

- **Trouvez votre prochain programme.** Parcourez les films et séries, choisissez un genre ou recherchez un titre.
- **Reprenez votre séance.** Retrouvez vos films et épisodes en cours dans Reprendre, avec une progression enregistrée sur Jellyfin.
- **Gardez vos favoris à portée de main.** Retrouvez vos films et séries préférés au même endroit, avec des favoris synchronisés avec votre compte Jellyfin.
- **Explorez une série entière.** Choisissez une saison, parcourez ses épisodes et lancez la lecture.

![Page d'accueil d'Aperture](docs/images/accueil.png)

![Fiche d’un film dans Aperture](docs/images/fiche-contenu.png)

## Installez-vous. Lancez votre séance.

Le lecteur garde l’essentiel à portée de main : lecture, pause, retour ou avance, choix de la piste audio et des sous-titres. Définissez vos langues préférées et la taille des sous-titres texte selon vos habitudes.

Vous pouvez activer l’enchaînement automatique des épisodes ou passer les introductions, récapitulatifs et génériques lorsque votre serveur fournit les repères nécessaires. Ces options restent votre choix ; l’enchaînement automatique est désactivé par défaut.

![Commandes de lecture d’Aperture](docs/images/lecteur.png)

## Conçu en pensant à l’Apple TV

**Un excellent logiciel ne devrait pas nécessiter le matériel dernier cri.**

L’Apple TV est l’appareil de référence pour le développement et les tests d’Aperture. La priorité : une interface simple, une navigation réactive et une utilisation attentive des ressources.

Aperture est développé spécialement pour tvOS en Swift et SwiftUI, avec les composants d’interface natifs d’Apple. Les performances sont une priorité de conception, sans promettre une lecture identique pour tous les fichiers : votre Apple TV, votre réseau, vos médias et votre serveur Jellyfin y contribuent également.

## Installation

Aperture est en développement actif. Ce dépôt fournit actuellement le code source, plutôt qu’une application prête à installer. L’installation de cette version nécessite un Mac et Xcode.

### Ce qu’il vous faut

- Une Apple TV sous **tvOS 26.0 minimum**, ou un simulateur Apple TV
- Un Mac avec **Xcode** et ses outils tvOS. Cette version a été compilée avec **Xcode 27.2**
- **Python 3** et une connexion Internet pour préparer la dépendance du lecteur vidéo
- Votre propre compte de signature Apple pour installer l’application sur une Apple TV
- Un **serveur Jellyfin** accessible et un compte autorisé à lire vos médias

### Installer avec Xcode

1. Téléchargez ce dépôt ou clonez-le sur votre Mac.
2. Ouvrez Terminal dans le dossier du projet téléchargé et lancez :

   ```sh
   bash Scripts/prepare_mpv.sh
   open Aperture.xcodeproj
   ```

3. Dans Xcode, sélectionnez **Aperture**, puis ouvrez **Signing & Capabilities**. Choisissez votre propre **Team** et un **Bundle Identifier** unique.
4. Jumelez votre Apple TV avec Xcode, sélectionnez-la comme destination, puis choisissez **Run**. Pour découvrir l’interface sur votre Mac, sélectionnez plutôt un simulateur Apple TV.
5. Ouvrez Aperture sur votre Apple TV, saisissez l’adresse de votre serveur Jellyfin et connectez-vous avec votre compte Jellyfin.

L’interface de l’application est actuellement en français. Les formats de lecture disponibles et certaines options audio ou de sous-titres dépendent de vos médias et de votre serveur.

Pour les commandes détaillées, les notes de compilation et les restrictions de redistribution de la dépendance vidéo, consultez le [guide de compilation](docs/BUILDING.md).

## Un projet indépendant

Aperture est un projet indépendant, non affilié à Apple ou à Jellyfin et non approuvé par ces organisations.

Merci à **Streamyfin et ses contributeurs**, **MPVKit**, **mpv**, **FFmpeg**, ainsi qu’aux **auteurs des polices Noto et à Adobe** pour les composants utilisés par Aperture. Les crédits complets et les licences tierces applicables figurent dans les [mentions tierces](THIRD_PARTY_NOTICES.md).

## Licence

Le code source original d’Aperture est distribué sous la **licence GNU General Public License, version 3 uniquement (GPL-3.0-only)**. Le texte complet est disponible dans le fichier [LICENSE](LICENSE).

Copyright © 2026 Potaaaaaaaaaaaato.

Vous pouvez utiliser, étudier, modifier et redistribuer ce code dans les conditions de la GPL-3.0. Si vous distribuez une version modifiée, les obligations de la GPL concernant la licence, les mentions et la fourniture du code source correspondant s’appliquent. Le logiciel est fourni sans garantie.

Les composants tiers conservent leurs licences, leurs droits d’auteur et leurs crédits, détaillés dans les [mentions tierces](THIRD_PARTY_NOTICES.md). Cette licence ne s’attribue pas les droits sur les marques, affiches ou images de films visibles dans les captures.
