# Icônes Aperture pour iOS et iPadOS

Symbole monochrome extrait du calque tvOS existant, centré sans déformation.
Le nom écrit sous le symbole sur Apple TV est omis pour rester lisible aux petites tailles.
Le fond standard reprend la couleur du calque arrière tvOS. Aucun coin arrondi
n’est dessiné : iOS applique son propre masque.

- Standard : symbole blanc sur fond sombre opaque, identité tvOS.
- Sombre : symbole blanc sur fond transparent, pour le fond système.
- Teintée : image en niveaux de gris destinée à la teinte choisie dans iOS.
- Trois masters 1024 × 1024 dans Aperture-iOS.appiconset.
- Exports nommés pour iPhone/iPad : accueil, notifications, Réglages, recherche
  et App Store (20 à 1024 pixels ; échelles 1×/2×/3× selon l’usage).
- Les apparences système supplémentaires sont dérivées par iOS ; ce pack
  utilise un catalogue PNG, pas un document multicouche Icon Composer.

Le catalogue intégré est Aperture-Icons.xcassets/Aperture-iOS.appiconset.
Xcode génère les déclinaisons nécessaires depuis ses masters 1024 pixels.
Seule la cible Aperture-iOS utilise cet ensemble ; tvOS conserve Aperture.

Régénération depuis la racine du dépôt :
    swift Scripts/generate_ios_icons.swift
    python3 Scripts/generate_project.py
    python3 Scripts/package_ios_icons.py

Manifest.json donne les sources relatives, leurs empreintes et chaque format.
Ces images dérivent de l’identité d’Aperture et conservent sa licence
GPL-3.0-only ; voir LICENSE à la racine du dépôt.