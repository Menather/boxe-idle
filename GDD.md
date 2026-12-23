# Boxe idle : vision du jeu

Simulation de carrière de boxeur, semi-idle, 2D, en français. Le joueur incarne un boxeur, de ses débuts à sa retraite. Ce document dit ce que le jeu doit être ; les valeurs sont dans `data/`, l'avancement dans `ROADMAP.md`.

## Ton et style

- L'outsider qui part de rien, façon montage d'entraînement des années 80, avec de l'humour.
- Univers original : aucun nom, personnage ou musique de film existant, aucun vrai boxeur. `data/names.json` contient une liste de noms interdits, vérifiée par les tests.
- Affiche de boxe rétro : silhouettes sans visage, aplats de quatre encres, grain papier, lettres de bois. Personnages articulés et animés par code.
- Une palette par palier de matériel (`data/palettes.json`). L'interface change d'encre avec le matériel de la stat travaillée.

## Boucle

1. Choisir la stat à travailler. Le boxeur s'entraîne seul jusqu'au plafond de son matériel.
2. Combattre pour gagner argent et rang.
3. Acheter du matériel, qui relève le plafond.
4. Viser plus fort.

Les seules décisions sont l'adversaire, la stat et le matériel.

## Personnage

- Nom, apparence, pays, style de départ. Le pays fixe les titres national et continental accessibles, donc la difficulté.
- Six stats de 0 à 100 : force, vitesse, endurance, défense, technique, encaissement.
- Quatre styles en cycle : cogneur gêne fonceur, qui gêne styliste, qui gêne contreur, qui gêne cogneur. Un style favorise deux stats.

## Entraînement

Six paliers de matériel par stat, du système D à la science-fiction, toujours logiques pour la stat. Plafonds : 30, 50, 66, 80, 91, 100. Le palier change aussi le décor et l'animation. La liste des 36 équipements est dans `data/equipment.json`. En récupération, l'entraînement continue à 80 % : à 35 %, se battre souvent faisait moins progresser que ne rien faire.

## Combats

- 3 à 5 adversaires proposés, avec bourse, risque et chances. Si personne n'est à portée, un combat de kermesse hors classement est proposé : la partie ne bloque jamais.
- Combat 100 % automatique, environ une minute, avec vitesse ×2 et « Passer ».
- Le résumé explique le résultat par ce qui a vraiment pesé.
- Récupération selon le niveau adverse et les coups reçus. Une défaite coûte du rang.
- Deux moteurs : un détaillé pour le joueur, une formule rapide pour le monde. La formule est ajustée sur le moteur, donc les chances affichées sont vraies (écart contrôlé par les tests).
- Le tenant d'une ceinture a un léger avantage, joueur compris.

## Monde vivant

- 1000 boxeurs, 27 pays, 5 continents. Ils progressent, déclinent, prennent leur retraite et sont remplacés.
- Classements national, continental et mondial. 33 ceintures avec défenses, vacances et historique. Gagner une ceinture supérieure libère l'ancienne.
- Fil d'actualité et rivaux.
- Le champion du monde doit atteindre 95+ par la simulation seule.

## Temps

- 1 semaine de jeu dure 2 minutes. Carrière de 18 à 38 ans, environ 35 h. Retraite possible dès 34 ans.
- Hors ligne : stats et récupération avancent (12 h au plus), calendrier en pause.
- À la retraite, le boxeur devient entraîneur et le suivant part avec des bonus, dans le même monde.

## Mesures du premier jalon

Monde, 50 ans, deux graines (`tools/sim_world.gd`) :

| Mesure | Graine 1 | Graine 2 |
| --- | --- | --- |
| Niveau médian du champion du monde | 99,1 | 98,3 |
| Temps passé avec un champion à 95+ | 80 % | 96 % |
| Niveau médian du top 10 | 97,5 | 96,7 |
| Âge médian du champion | 31,4 ans | 29,9 ans |
| Règne mondial médian | 1,1 an | 2,0 ans |
| Record de défenses | 12 | 9 |
| Pays ayant eu un champion du monde | 13 | 12 |
| Calcul d'une semaine | 2,6 ms | 3,3 ms |

Joueur automatique, 24 carrières complètes à six stats (`tools/sim_careers.gd`) :

- premier titre national entre 3,5 h et 16,8 h, continental entre 12 h et 24 h, mondial entre 16,5 h et 29 h ;
- 23 carrières sur 24 décrochent le titre mondial, y compris les 12 premières carrières sans héritage : à trancher avec le directeur créatif ;
- plus longue période sans progrès : 114 semaines (3,8 h), à niveau déjà maximal et en attente du titre mondial.

Prototype limité à deux stats et deux paliers, 12 carrières : le matériel est entièrement acheté en 30 min à 1 h, l'objectif (moitié haute du classement national) est atteint en 1 h 20 à 5 h, sauf une fois à 19 h en Allemagne. Le titre national reste un exploit : 1 carrière sur 12.

## Pas maintenant

Catégories de poids, multijoueur, 3D, gestion de salle.
