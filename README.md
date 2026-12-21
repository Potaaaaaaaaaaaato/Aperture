# Aperture

Une application Jellyfin native pour Apple TV, iPhone et iPad, réunie dans un projet Xcode commun.

- [Présentation Apple TV](docs/README-Apple-TV.md)
- [Présentation iPhone et iPad](docs/README-iOS.md)
- [Compilation et architecture](docs/BUILDING.md)

Le schéma **Aperture** construit la cible tvOS ; **Aperture-iOS** construit la cible universelle iPhone/iPad. Le cœur Jellyfin, les préférences et le moteur de lecture sont communs. Chaque plateforme conserve son interface et ses commandes natives.

Les sources originales d’Aperture sont sous [GPL-3.0-only](LICENSE). Les composants tiers conservent leurs licences et crédits : voir les [mentions tierces](THIRD_PARTY_NOTICES.md) et les [dépendances](DEPENDENCIES.md).

L’artefact MPVKit actuel reste réservé aux vérifications locales : aucune application ou dépendance binaire liée ne doit être redistribuée avant résolution des obligations de licence décrites dans ces documents.
