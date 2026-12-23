# Boxe idle : vision du jeu

Simulation de carrière de boxeur, semi-idle, 2D, en français. Le joueur incarne un boxeur, de ses débuts à sa retraite. Ce document dit ce que le jeu doit être ; les valeurs sont dans `data/`, l'avancement dans `ROADMAP.md`.

## Ton et style

- L'outsider qui part de rien, façon montage d'entraînement des années 80, avec de l'humour.
- Univers original : aucun nom, personnage ou musique de film existant, aucun vrai boxeur. `data/names.json` contient une liste de noms interdits, vérifiée par les tests.
- Affiche lithographiée, choisie par le directeur créatif le 23 décembre 2026 : quatre encres, grandes ombres noires, trames de points, encre un peu usée, lettres de bois. Corps galbés, visages réduits à un profil et une ombre. Le héros est imprimé couleur papier, ses adversaires dans la seconde encre. L'humour passe par les poses, les décors et les textes.
- Une palette par palier de matériel (`data/palettes.json`). L'interface change d'encre avec le matériel de la stat travaillée.

## Boucle

1. Choisir la stat à travailler. Le boxeur s'entraîne seul jusqu'au plafond de son matériel.
2. Combattre pour gagner argent et rang.
3. Acheter du matériel, qui relève le plafond.
4. Viser plus fort.

Les seules décisions sont l'adversaire, la stat et le matériel.

L'argent est la vraie limite. À chaque combat, le même choix : farmer un adversaire à sa portée, sûr mais mal payé, ou prendre un risque, bien payé mais avec une défaite presque gratuite pour l'organisateur et parfois un K.-O. qui coûte des mois. Aucune des deux voies ne doit dominer l'autre, et chaque combat consomme de la jeunesse.

## Personnage

- Nom, apparence, pays, style de départ. Le pays fixe les titres national et continental accessibles, donc la difficulté.
- Six stats de 0 à 100 : force, vitesse, endurance, défense, technique, encaissement.
- Quatre styles en cycle : cogneur gêne fonceur, qui gêne styliste, qui gêne contreur, qui gêne cogneur. Un style favorise deux stats.

## Entraînement

Six paliers de matériel par stat, du système D à la science-fiction, toujours logiques pour la stat. Plafonds : 30, 50, 65, 80, 90, 100. Le palier change aussi le décor et l'animation. La liste des 36 équipements est dans `data/equipment.json`.

Chaque palier s'achète en cinq niveaux, qui relèvent chacun le plafond de 2 à 4 points. Les prix montent plus vite que les bourses. L'entraînement remplit la stat jusqu'au plafond en temps réel, à 80 % du rythme en récupération.

## Combats

- 3 à 5 adversaires proposés, avec bourse, risque et chances. Si personne n'est à portée, un combat de kermesse hors classement est proposé : la partie ne bloque jamais.
- Combat 100 % automatique, environ une minute, avec vitesse ×2 et « Passer ».
- Le résumé explique le résultat par ce qui a vraiment pesé.
- La bourse monte avec le niveau adverse et le risque. Une défaite n'en rapporte que 15 %, coûte du rang, et un K.-O. subi ajoute 8 semaines de convalescence. Les affiches attendent le joueur : se préparer améliore les chances, la bourse ne bouge pas.
- Les boxeurs s'abîment à mesure que leurs PV baissent : joue rouge, œil au beurre noir, nez qui coule, bosse, arcade ouverte, œil fermé. Les coups au corps laissent des bleus, le sang tache le tapis. Rien ne guérit pendant le combat, et le résumé garde les traces.
- Récupération en temps réel (1 à 4 minutes) selon le niveau adverse et les coups reçus.
- Deux moteurs : un détaillé pour le joueur, une formule rapide pour le monde. La formule est ajustée sur le moteur, donc les chances affichées sont vraies (écart contrôlé par les tests).
- Le tenant d'une ceinture a un léger avantage, joueur compris.

## Réputation

Chaque boxeur a une réputation de 0 à 100, cachée : le jeu n'en affiche jamais le chiffre, elle se voit dans la salle. Elle monte en battant plus connu que soi, un peu plus par K.-O. et beaucoup avec une ceinture. Elle baisse doucement avec les défaites. Elle n'a aucun effet sur l'argent ni sur les chances.

- Deux inconnus : des chaises vides, la famille, une bulle de temps en temps.
- Une vedette contre un inconnu : la salle se remplit pour elle, ses supporters débordent chez l'autre et parlent bien plus.
- Deux vedettes : salle comble, pancartes, bras levés, encouragements des deux côtés.

## Monde vivant

- 1000 boxeurs, 27 pays, 5 continents. Ils progressent, déclinent, prennent leur retraite et sont remplacés.
- Classements national, continental et mondial. 33 ceintures avec défenses, vacances et historique. Gagner une ceinture supérieure libère l'ancienne.
- Fil d'actualité et rivaux.
- Le champion du monde doit atteindre 95+ par la simulation seule.

## Temps

Deux horloges :

- **Le calendrier n'avance qu'en combattant** : 5 semaines pour une kermesse, 7 pour un combat classé, 10 pour un titre, plus la convalescence. Une carrière de 18 à 38 ans compte donc 100 à 125 combats. Retraite possible dès 34 ans.
- **L'entraînement et la récupération suivent le temps réel**, jeu ouvert ou fermé (12 h au plus). Attendre ne coûte pas d'âge mais ne rapporte pas d'argent. Validé par le directeur créatif.
- À partir de 33 ans, l'âge abaisse les plafonds : attendre ne rajeunit pas.
- À la retraite, le boxeur devient entraîneur. Le suivant, dans le même monde, apprend plus vite, hérite de vieux matériel et paie le reste moins cher.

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

## Difficulté

Cible, tranchée par le directeur créatif : un très bon joueur peut devenir champion du monde dès sa première carrière. Pour les autres, c'est l'affaire de plusieurs générations.

Ce qui fait le très bon joueur : se préparer jusqu'au plafond avant chaque combat, prendre les combats qui rapportent le plus par semaine, choisir un petit pays, et décrocher tôt une ceinture, dont les défenses paient bien (bourse ×4, ×6 et ×8).

Première carrière à six stats (`tools/sim_careers.gd`) :

| Joueur automatique | Carrières | Combats | Niveau de pointe | National | Continental | Mondial |
| --- | --- | --- | --- | --- | --- | --- |
| Moyen (au flair, sans se préparer) | 24 | 120 | 67 | 1 | 0 | 0 |
| Farm, bien préparé | 12 | 120 | 83 | 9 | 2 | 0 |
| Équilibre, bien préparé | 12 | 98 | 89 | 11 | 0 | 0 |
| Risque, bien préparé | 12 | 100 | 90 | 11 | 3 | 1 |
| Expert | 24 | 99 | 98 | 23 | 20 | 6 |

Le joueur moyen progresse à chaque génération, mais lentement : niveau de pointe 66 à la première, 72 à la cinquième. Une carrière préparée dure 10 à 12 h réelles.

Prototype (deux stats, deux paliers, prix ×4), 12 carrières : objectif de la moitié haute du classement national atteint 10 fois sur 12, après 55 combats et 3 h 20. Matériel au complet en 2 h. Le titre national est hors de portée avec un plafond de 50.

## Pas maintenant

Catégories de poids, multijoueur, 3D, gestion de salle.
