# Lost World — première expérience d'exploration autonome

**Version de travail :** 0.1  
**Moteur :** Godot 4.7  
**Scène de démarrage :** `scenes/world/world_3d.tscn`

## Intention

Au commencement, quelques hommes apparaissent dans un environnement naturel qu'ils ne connaissent pas. Ils n'ont reçu aucune organisation, aucun métier, aucune famille, aucune ville et aucune économie. Ils doivent explorer et apprendre à partir de ce qu'ils rencontrent.

Le prototype doit d'abord prouver une chose : des individus peuvent se déplacer sans ordres directs, observer des éléments du monde, garder des souvenirs individuels et choisir leurs prochaines explorations en tenant compte de leur expérience.

## Inclus dans cette première tranche

- Cinq personnages humains provisoires générés à partir de formes 3D simples.
- Déplacement autonome sur le terrain, avec choix de destinations et évitement basique des zones d'eau.
- Mémoire individuelle des positions déjà parcourues.
- Choix de nouvelles destinations favorisant les endroits encore peu explorés.
- Détection de quelques éléments naturels : lac, rivière, zone boisée, terrain rocheux et relief élevé.
- Mémoire individuelle des découvertes, avec position et moment de première observation.
- Affichage du nombre d'individus et des découvertes mémorisées ; journal des découvertes dans la sortie Godot.

Une découverte n'est comptée qu'une fois par individu. Deux hommes peuvent donc mémoriser séparément le même phénomène.

## Exclusions explicites

Cette version ne doit pas contenir :
- de métiers, de travail ou d'affectation ;
- de familles, de parents, d'enfants, de couples ou de dynasties ;
- de villages, maisons, routes construites ou bâtiments ;
- de ressources à collecter, de stockage, de monnaie ou de commerce ;
- de technologie déjà connue, de progression prédéfinie ou de civilisation préinstallée ;
- d'ordres du joueur nécessaires au déplacement et à l'exploration.

Les concepts plus complexes ne seront envisagés que lorsque leur apparition pourra être reliée à des expériences et décisions réellement simulées, et non à des boutons qui les activent artificiellement.

## Ce que « apprendre » signifie dans cette première version

L'apprentissage actuel est volontairement modeste et vérifiable :
1. Un individu se déplace et rencontre un lieu de découverte.
2. Il enregistre dans sa propre mémoire son identifiant, son nom, sa position et le temps de première observation.
3. Il conserve aussi des positions déjà parcourues.
4. Lorsqu'il choisit une nouvelle destination, il privilégie les zones éloignées des positions qu'il se rappelle.

Ce système constitue une première mémoire d'expérience et une exploration orientée par la nouveauté. Ce n'est **pas** encore un modèle d'intelligence générale, un réseau neuronal, une invention de technologies ou une transmission sociale des connaissances. Il faut éviter de présenter cette étape comme une intelligence humaine complète.

## Étapes ultérieures possibles

Les prochaines évolutions devront être validées une par une :
1. Vérifier le déplacement et la détection de découverte sur une longue session.
2. Améliorer la perception de l'environnement à partir des objets réellement visibles, plutôt que de simples zones de détection.
3. Ajouter des observations plus précises et des souvenirs qui influencent les décisions.
4. Permettre l'observation et l'imitation d'un comportement découvert chez un autre individu.
5. Étudier seulement ensuite comment des techniques entièrement nouvelles peuvent être inventées, apprises et transmises.

Aucune de ces étapes ultérieures ne doit être considérée comme déjà implémentée.

## Limites connues

Les personnages sont des maquettes procédurales, sans rig ni animation de production. La navigation est une marche simple sur le terrain, sans système de navigation complexe ni collision dédiée contre chaque arbre ou rocher. Les zones de découverte sont des points d'intérêt configurés pour le prototype ; la perception visuelle réelle reste à développer.

Le test Godot en mode headless vérifie le chargement et le démarrage du projet, mais ne remplace pas une inspection visuelle ni un test sur appareil Android.
