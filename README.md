# Aperture pour iPhone et iPad

## Votre cinéma. Réinventé.

**Une expérience Jellyfin native pour iPhone et iPad.**

Vos films, vos séries, votre bibliothèque — à portée de main. Avec Aperture, retrouvez votre collection Jellyfin dans une interface claire et aérée, avec des commandes pensées pour le tactile. Parcourez votre bibliothèque, choisissez votre programme et reprenez votre séance là où vous l’aviez laissée.

<table>
  <tr>
    <th>iPad</th>
    <th>iPhone</th>
  </tr>
  <tr>
    <td align="center" valign="top"><img src="docs/images/ios/accueil-ipad.PNG" alt="Accueil d’Aperture sur iPad" height="300"></td>
    <td align="center" valign="top"><img src="docs/images/ios/accueil-iphone.PNG" alt="Accueil d’Aperture sur iPhone" height="300"></td>
  </tr>
</table>

## Votre bibliothèque trouve sa place sur chaque écran

Aperture se connecte à votre serveur Jellyfin pour vous permettre d’explorer vos films et séries. L’application ne fournit ni catalogue ni films ou séries : vos contenus proviennent de votre serveur.

Sur iPhone, votre bibliothèque vous accompagne dans une interface compacte. Sur iPad, les affiches profitent du grand écran, la navigation prend place en haut et les fiches présentent leurs informations côte à côte lorsque l’espace le permet. Les deux appareils partagent les mêmes fonctionnalités et préférences de lecture disponibles ; les réglages restent propres à chaque appareil.

- **Trouvez votre prochain programme.** Parcourez les films et séries, choisissez un genre ou recherchez un titre. La recherche s’adapte à la rubrique consultée, y compris vos favoris.
- **Reprenez votre séance.** Retrouvez vos films et épisodes en cours dans Reprendre, avec une progression enregistrée sur Jellyfin.
- **Gardez vos favoris à portée de main.** Retrouvez vos films et séries préférés au même endroit, avec des favoris synchronisés avec votre compte Jellyfin.
- **Explorez une série entière.** Choisissez une saison, parcourez ses épisodes et lancez la lecture.
- **Organisez votre accueil.** Un appui long sur une carte donne accès aux actions vu/non vu, favoris et masquage de l’accueil. Le masquage reste local à Aperture et ne supprime aucun média de votre serveur.

<table>
  <tr>
    <th>iPad</th>
    <th>iPhone</th>
  </tr>
  <tr>
    <td align="center" valign="top"><img src="docs/images/ios/fiche-film-ipad.PNG" alt="Fiche d’un film dans Aperture sur iPad" height="300"></td>
    <td align="center" valign="top"><img src="docs/images/ios/fiche-film-iphone.PNG" alt="Fiche d’un film dans Aperture sur iPhone" height="300"></td>
  </tr>
</table>

![Saisons et épisodes d’une série sur iPad](docs/images/ios/serie-eisodes-ipad.PNG)

## Installez-vous. Lancez votre séance.

Le lecteur garde l’essentiel à portée de main : lecture, pause, retour ou avance de 15 secondes, barre de progression tactile, choix de la piste audio et des sous-titres.

Un double toucher à gauche de la vidéo recule de 15 secondes ; à droite, il avance de 15 secondes. Répétez les doubles touchers pour cumuler les sauts : trois doubles touchers correspondent à 45 secondes. Un indicateur affiche le déplacement demandé.

Regardez vos contenus en portrait ou en paysage. Écartez deux doigts pour remplir l’écran en rognant les bords de l’image ; rapprochez-les pour retrouver l’image entière. Un toucher sur la vidéo affiche ou masque les commandes, même en pause. Elles s’effacent aussi après quelques secondes d’inactivité.

Définissez vos langues préférées et la taille des sous-titres texte selon vos habitudes. Vous pouvez activer l’enchaînement automatique des épisodes ou passer les introductions, récapitulatifs et génériques lorsque votre serveur fournit les repères nécessaires. Ces options restent votre choix ; l’enchaînement automatique est désactivé par défaut.

Sur les appareils compatibles, le Picture in Picture permet de poursuivre la lecture dans une fenêtre flottante. Un bouton dédié apparaît lorsque le système le permet.

![Lecteur d’Aperture sur iPad avec ses commandes](docs/images/ios/lecteur-ipad.PNG)

![Lecteur d’Aperture sur iPhone avec ses commandes](docs/images/ios/lecteur-iphone.PNG)

## Conçu en pensant à l’iPhone et à l’iPad

Aperture est développé en Swift et SwiftUI, avec les composants d’interface natifs d’Apple et des boutons Liquid Glass. Les grilles, les fiches et les commandes s’adaptent à l’espace disponible. Choisissez une apparence claire, sombre ou suivant le réglage de votre appareil.

La priorité : une interface simple, une navigation réactive et une utilisation attentive des ressources. La lecture dépend aussi de votre appareil, de votre réseau, de vos médias et de votre serveur Jellyfin.

Connectez-vous avec votre compte Jellyfin ou utilisez la connexion rapide si votre serveur l’autorise. Depuis les paramètres, vous pouvez également autoriser une autre application Jellyfin à l’aide de son code de connexion rapide.

![Paramètres d’Aperture sur iPad](docs/images/ios/parametres-ipad.PNG)

## Installation

Aperture est en développement actif. Cette version est fournie sous forme de code source ; aucune IPA prête à installer n’est proposée ici. L’installation pour un usage local nécessite un Mac et Xcode.

### Ce qu’il vous faut

- Un iPhone sous **iOS 26.0 minimum**, un iPad sous **iPadOS 26.0 minimum**, ou un simulateur compatible.
- Un Mac avec **Xcode** et les outils iOS. Le projet a été compilé avec **Xcode 27.2** ; les versions antérieures n’ont pas été vérifiées.
- **Python 3** et une connexion Internet pour préparer la dépendance du lecteur vidéo.
- Votre propre compte de signature Apple pour installer l’application sur un appareil.
- Un **serveur Jellyfin** accessible et un compte autorisé à lire vos médias.

### Installer avec Xcode

1. Récupérez les sources de la branche **`port/ios`**, commune à l’iPhone et à l’iPad. Depuis Terminal :

   ```sh
   git clone --branch port/ios --single-branch https://github.com/Potaaaaaaaaaaaato/Aperture.git
   cd Aperture
   bash Scripts/prepare_mpv.sh
   open Aperture.xcodeproj
   ```

2. Dans Xcode, choisissez le schéma **Aperture-iOS**. Sélectionnez la cible **Aperture-iOS**, puis ouvrez **Signing & Capabilities**. Choisissez votre propre **Team** et un **Bundle Identifier** unique.
3. Connectez votre iPhone ou votre iPad au Mac et sélectionnez-le comme destination, puis choisissez **Run**. Pour découvrir l’interface sur votre Mac, sélectionnez plutôt un simulateur iPhone ou iPad. Activez le mode développeur sur l’appareil si le système le demande.
4. Ouvrez Aperture, saisissez l’adresse de votre serveur Jellyfin et connectez-vous avec votre compte ou par connexion rapide.

L’interface est actuellement en français. Vous pouvez aussi découvrir le lecteur sans serveur avec la vidéo de démonstration accessible depuis l’écran de connexion ou les paramètres.

Les formats disponibles et certaines options audio ou de sous-titres dépendent de vos médias et de votre serveur. Consultez le [guide de compilation](docs/BUILDING.md) pour les détails techniques.

La dépendance vidéo actuelle présente des restrictions de redistribution : ne redistribuez pas son binaire ni une application liée avant leur résolution. Les détails figurent dans le [guide de compilation](docs/BUILDING.md#dépendances-tierces-et-redistribution) et l’[inventaire des dépendances](DEPENDENCIES.md).

## Un projet indépendant

Aperture est un projet indépendant, non affilié à Apple ou à Jellyfin et non approuvé par ces organisations.

Merci à **Streamyfin et ses contributeurs**, **MPVKit**, **mpv**, **FFmpeg**, ainsi qu’aux **auteurs des polices Noto et à Adobe** pour les composants utilisés par Aperture. Les crédits complets et les licences tierces applicables figurent dans les [mentions tierces](THIRD_PARTY_NOTICES.md).

## Licence

Le code source original d’Aperture est distribué sous la **licence GNU General Public License, version 3 uniquement (GPL-3.0-only)**. Le texte complet est disponible dans le fichier [LICENSE](LICENSE).

Copyright © 2026 Potaaaaaaaaaaaato.

Vous pouvez utiliser, étudier, modifier et redistribuer ce code dans les conditions de la GPL-3.0. Si vous distribuez une version modifiée, les obligations de la GPL concernant la licence, les mentions et la fourniture du code source correspondant s’appliquent. Le logiciel est fourni sans garantie.

Les composants tiers conservent leurs licences, leurs droits d’auteur et leurs crédits, détaillés dans les [mentions tierces](THIRD_PARTY_NOTICES.md). Cette licence ne s’attribue pas les droits sur les marques, affiches ou images de films visibles dans les captures.
