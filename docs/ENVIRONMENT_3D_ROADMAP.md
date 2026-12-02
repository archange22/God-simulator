# Lost World — feuille de route du premier prototype

**Moteur :** Godot 4.7  
**Cible :** PC et Android  
**Priorité :** exploration humaine autonome, sans civilisation préexistante

## Règle de conception

Le monde commence sans organisation humaine installée. Ne pas ajouter de métiers, de familles, de villages, de bâtiments, de système économique ou de progression technologique prédéfinie. Les individus doivent découvrir le monde par eux-mêmes. Toute évolution future devra découler d'expériences et de décisions simulées.

## Étape 1 — Monde naturel et explorateurs

- Conserver le terrain 3D, l'eau, la végétation et les rochers comme environnement de départ.
- Faire apparaître un petit groupe d'hommes sans rôles ni connaissances préattribués.
- Leur permettre de se déplacer sans ordres directs.
- Enregistrer séparément les lieux parcourus et les découvertes de chaque individu.
- Faire influencer les décisions de déplacement par les souvenirs.
- Montrer les découvertes de manière lisible et vérifiable.

## Étape 2 — Perception plus précise

- Remplacer progressivement les zones de découverte fixes par une perception des objets réellement présents dans le monde.
- Distinguer ce qui est visible, proche, entendu ou seulement mémorisé.
- Éviter qu'un personnage connaisse un lieu qu'il n'a pas observé.
- Tester les faux positifs, les répétitions et les oublis.

## Étape 3 — Apprentissage par expérience

- Permettre à un individu de comparer plusieurs expériences.
- Vérifier qu'une observation modifie ses choix futurs.
- Garder une trace des raisons qui ont conduit à une décision.
- Ne pas simuler une connaissance acquise si aucune expérience ne l'a produite.

## Étape 4 — Observation sociale

- Autoriser les individus à observer les actions d'autres individus.
- Ajouter l'imitation uniquement lorsqu'un comportement a réellement été observé.
- Distinguer une découverte personnelle d'une information apprise auprès d'un autre.
- Tester la conservation et la propagation des connaissances sans imposer une culture de départ.

## Étape 5 — Validation

- Corriger les erreurs de parsing, d'importation et de démarrage.
- Vérifier les déplacements sur les pentes, les bords du terrain et les rives.
- Contrôler la stabilité pendant une session prolongée.
- Inspecter visuellement les personnages, leurs déplacements et le HUD dans Godot 4.7.
- Mesurer les performances sur un PC et un appareil Android réels avant toute affirmation de compatibilité.

## Critères d'acceptation du premier prototype

- Le projet ouvre la scène 3D par défaut.
- Cinq hommes apparaissent sur un terrain praticable.
- Aucun ordre du joueur n'est requis pour les faire explorer.
- Chaque homme conserve sa propre mémoire des découvertes.
- Les positions déjà parcourues influencent le choix de nouvelles destinations.
- Le compteur de découverte s'actualise lorsqu'un individu apprend quelque chose de nouveau.
- Aucun système de métier, de famille, de village, de bâtiment ou d'économie n'est présent dans cette tranche.
- Le démarrage headless passe dans GitHub Actions ; la validation visuelle et matérielle reste à faire séparément.
