# Compilation GPL et distribution des IPA

Le workflow `.github/workflows/gpl-ipa.yml` est déclenché **manuellement**.
Il ne crée ni commit, tag, release, ni publication sur un magasin.
Il produit un unique artefact Actions réunissant les deux IPA non signés,
leurs sources complètes, toutes les licences, les crédits et les empreintes SHA-256.
Aucun certificat, profil ni secret Apple n’est nécessaire. Le workflow possède
uniquement le droit de lecture du dépôt et ne crée aucune Release, même en brouillon.
Le fichier local n’active rien sur GitHub tant qu’il n’y a pas été envoyé.

## Chaîne de construction

1. `sources.py fetch` récupère chaque dépôt et sous-module à son commit exact,
   ainsi que les archives source Rust identifiées dans les Cargo.lock de dovi_tool,
   de libdovi et du runtime Rust daté.
   Les URL, révisions et empreintes sont dans `sources.lock.json`.
2. `collect_licenses.py` conserve les textes amont, copyrights, avis et auteurs.
   `generate_inventory.py` et `generate_credits.py` construisent l’inventaire et
   les crédits texte embarqués. Le workflow refuse des notices manquantes ou divergentes.
3. `build_mpv.py` reconstruit uavs3d, libdovi et son runtime Rust depuis des sources figées, puis
   FFmpeg et mpv depuis les commits du fork MPVKit 0.41.0-av5.
   Les six correctifs du fork restent appliqués. La modification de licence est
   le retrait de `--enable-nonfree`, avec GPL et version 3 activées.
   Les autres archives de bibliothèques sont vérifiées par SHA-256 dans
   `engine.lock.json`. Leurs sources et recettes complètes sont jointes.
   Le moteur final n’est pas téléchargé depuis l’ancienne release nonfree.
4. `verify_mpv.py` vérifie l’empreinte, les quatre tranches iOS/tvOS appareil et
   simulateur, les options GPLv3 et l’absence de la configuration nonfree.
5. `package.py` crée une copie portable du projet depuis une liste explicite
   de sources, régénère le projet Xcode, exécute les tests du cœur puis compile
   les deux cibles Release sans signature. Il contrôle les ressources et le
   moteur effectivement liés avant d’assembler les IPA.
6. `verify_distribution.py` contrôle l’ensemble avant sa conservation : deux IPA,
   les deux archives source, toutes les licences dans `Licenses.tar.gz`, crédits,
   documents et empreintes. Il vérifie la vidéo et les crédits dans chaque IPA
   et dans les sources, les versions/plateformes, ainsi que l’absence de profil
   personnel et de réglage d’équipe dans le projet portable. Un fichier obligatoire
   absent ou divergent empêche l’envoi de l’artefact.

Les recettes de toutes les bibliothèques sont incluses dans l’archive des sources,
notamment celles des archives de dépendances déjà compilées. Le compilateur Rust
`nightly-2025-12-22` (commit `a6525d5264da34f51ad48c178281d3c6323dbfcf`) et
`cargo-c 0.10.17` sont figés pour reconstruire libdovi et la bibliothèque standard. Leurs correctifs sont
conservés sous `recipes/*/Sources/BuildScripts/patch/`. La chaîne contrôlée utilise
les archives figées pour ces dépendances ; elle ne prétend pas les avoir toutes
reconstruites à chaque exécution. Le code de chaque bibliothèque, de ses composants
embarqués et des crates Rust est livré pour permettre sa reconstruction.

Le relevé `MPVKit-build.json` contient les empreintes effectives et la version de
Xcode. Une compilation identique octet pour octet n’est pas garantie entre versions
du SDK/compilateur. Les révisions, options et sources doivent en revanche correspondre.
Les clés de signature Apple, SDK et outils système ne font pas partie des sources
redistribuées de l’application.

## Exécution locale

Un Mac, Xcode avec SDK iOS/tvOS 26 ou ultérieur, Python 3, Swift, Homebrew, Meson,
Ninja, CMake, NASM, pkg-config et wget sont nécessaires. Les sources et le moteur
sont préparés dans le répertoire temporaire du runner, séparément du dépôt. Le workflow sélectionne
Xcode 26.6 sur l’image `macos-26` ; les vérifications locales sont faites avec
Xcode 27.3. Les sources et compilations nécessitent plusieurs Go d’espace libre.

```sh
python3 Scripts/Distribution/sources.py fetch
python3 Scripts/Distribution/sources.py check
python3 Scripts/Distribution/collect_licenses.py --sources .local/distribution/sources
python3 Scripts/Distribution/generate_inventory.py
python3 Scripts/Distribution/generate_credits.py
python3 Scripts/Distribution/build_mpv.py --work /tmp/aperture-gpl-engine
bash Scripts/prepare_mpv.sh
python3 Scripts/Distribution/package.py --sources .local/distribution/sources
```

Choisir un nouveau répertoire de travail vide pour chaque reconstruction du moteur
et un dossier de sortie vide pour chaque livraison ; les résultats existants ne
sont pas écrasés par le préparateur d’IPA. Éviter les chemins personnels dans le
répertoire de compilation si des binaires doivent ensuite être rendus publics.
Le script refuse l’ancien moteur nonfree et n’y revient pas en cas d’erreur.

## Contenu à conserver ensemble

- `Aperture-iOS-…-unsigned.ipa` : application universelle iPhone/iPad.
- `Aperture-tvOS-…-unsigned.ipa` : application Apple TV.
- `Aperture-sources.tar.gz` : application, ressources, tests, projet portable,
  générateurs, scripts de construction et licences. Les captures de présentation
  sont consultables dans le dépôt ; elles ne sont pas nécessaires à la compilation
  et ne sont pas incluses dans cette archive.
- `ThirdParty-sources.tar.gz` : sources complètes des composants et sous-modules,
  recettes et archives source Rust. Les métadonnées Git, journaux et produits
  de compilation sont exclus ; les copyrights amont sont conservés.
- `Licenses.tar.gz` : tous les textes, auteurs, notices et provenances du dossier
  `Licenses/`, également conservés dans les sources et les crédits hors connexion.
- `MPVKit-build.json`, `CREDITS.txt`, `THIRD_PARTY_NOTICES.md`, `LICENSE`,
  ce document et `SHA256SUMS`.

Pour reconstruire depuis les archives, extraire l’application et les sources tierces,
puis lancer `build_mpv.py --sources /chemin/third-party --work /tmp/nouveau-build`.
Les répertoires sont des snapshots ; leurs fichiers et correctifs permettent de
reconstruire sans devoir retrouver les sources amont. La chaîne standard récupère
encore les archives binaires de dépendances figées par URL et empreinte ; leurs
recettes fournies permettent également de les reconstruire à partir des sources.

Les IPA ne contiennent ni signature de distribution Apple ni profil ; ils doivent
être signés avec une méthode et un compte appropriés avant installation sur un
appareil. L’alternative est de compiler le projet source dans Xcode, choisir
sa propre équipe et installer sa version modifiée. Aucune clé privée d’Aperture
n’est nécessaire pour compiler ou modifier le code. L’identifiant d’une installation
existante et son équipe doivent être conservés pour préserver ses données.

## Conditions de livraison

Pour une future release GitHub, joindre **les deux archives source et les licences
au même emplacement que les IPA** et maintenir leur accès aussi longtemps que
celui des binaires, conformément à la méthode de fourniture du code source de
la [GPLv3, section 6](https://opensource.org/license/gpl-3-0).
L’artefact Actions contient tout ensemble et expire après 90 jours ; ne pas
rendre uniquement les IPA permanents ailleurs en laissant les sources expirer.
Ne pas appliquer d’interdiction supplémentaire de modification ou redistribution.
La présente chaîne prépare des IPA GPL pour installation personnelle ; elle ne
constitue pas une procédure de publication App Store.

Les textes de licences et sources sont fournis, mais les droits éventuels sur
les brevets de codecs dépendent du territoire et de l’usage : voir la
[page officielle FFmpeg](https://ffmpeg.org/legal.html).

## Démonstration embarquée

La vidéo « Serene Mountain Landscape with Snowy Peaks », d’Alexander Gluschenko,
provient de Pexels. Le fichier 4K fourni par l’utilisateur a été compressé en H.264
720p à environ 2 Mbit/s, en conservant toute sa durée (31,9 s) et sans piste audio.
La licence Pexels autorise l’utilisation dans une application et la modification.
Le média conserve ses conditions propres ; il n’est pas placé sous la GPL du code.
Conserver les crédits, la provenance et les conditions récapitulées dans
`Licenses/Pexels-demo.md` et `Licenses/demo-provenance.json`.
La vidéo de méduses aux droits spécifiques non confirmés est remplacée.

Pour reproduire la compression à partir du fichier source Pexels :

```sh
swift Scripts/compress_demo.swift input.mp4 output.mp4
```

La régénération peut changer les octets selon le SDK. Mettre à jour la provenance,
l’inventaire et les crédits après tout changement de média. Le fichier original
4K fourni à la racine de l’espace local n’est pas inclus dans le projet ni les IPA.

## Premier lancement sur GitHub (après autorisation d’envoi)

1. Envoyer les sources portables, licences, scripts et le workflow sur `main`.
   Les réglages de signature personnels, caches, certificats et documents locaux
   ne font pas partie de cet envoi. Versionner la prochaine livraison d’application
   avant son envoi ; les noms des IPA sont lus depuis les Info.plist communs.
2. Dans **Actions**, ouvrir **Compiler les IPA GPL et leurs sources**, puis
   **Run workflow**, choisir la branche et lancer la compilation manuelle.
3. Vérifier la réussite de chaque étape. Le résumé affiche les fichiers et leurs
   SHA-256. Télécharger l’artefact unique `Aperture-GPL-unsigned-with-sources-<commit>`.
4. Après extraction du ZIP téléchargé, exécuter `shasum -a 256 -c SHA256SUMS`.
   Le contrôle approfondi peut être relancé depuis les sources correspondantes :
   `python3 Scripts/Distribution/verify_distribution.py /chemin/paquet`.
5. Signer localement l’IPA approprié pour une installation personnelle. Pour une
   future diffusion durable, joindre le paquet complet à une Release autorisée
   séparément ; le workflow actuel se limite à l’artefact Actions.

La durée maximale d’un job est de 180 minutes. Les outils et SDK du runner peuvent
évoluer : une validation locale ne remplace pas le premier essai réel sur GitHub.
Un échec de compilation ou de vérification ne conserve aucun paquet partiel via
l’étape d’artefact. Les journaux du job restent consultables pour le diagnostic.
