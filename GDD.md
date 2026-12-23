# Boxe idle : vision du jeu

Simulation de carrière de boxeur, semi-idle, 2D, en français. Le joueur incarne un boxeur, de ses débuts à sa retraite. Ce document dit ce que le jeu doit être ; les valeurs sont dans `data/`, l'avancement dans `ROADMAP.md`.

## Ton et style

- L'outsider qui part de rien, façon montage d'entraînement des années 80, avec de l'humour.
- Univers original : aucun nom, personnage ou musique de film existant, aucun vrai boxeur. `data/names.json` contient une liste de noms interdits, vérifiée par les tests.
- Affiche lithographiée, choisie par le directeur créatif le 23 décembre 2026 : quatre encres, grandes ombres noires, trames de points, encre un peu usée, lettres de bois. Corps galbés, visages réduits à un profil et une ombre. Le héros est imprimé couleur papier, ses adversaires dans la seconde encre. L'humour passe par les poses, les décors et les textes.
- Une seule palette pour tout le jeu, jaune, orange et rouge sur papier crème, avec une encre brune (`data/palette.json`). Elle ne change ni avec la stat, ni avec le matériel, ni avec l'écran : c'est une décision du directeur créatif du 23 décembre 2026. La progression se lit dans les décors et les objets.

## Boucle

1. Choisir la stat à travailler. Le boxeur s'entraîne seul jusqu'au plafond de son matériel.
2. Combattre pour gagner argent et rang, ou travailler pour l'argent seul.
3. Acheter du matériel, qui relève le plafond.
4. Viser plus fort.

Les seules décisions sont l'adversaire ou le travail, la stat et le matériel.

L'argent est la vraie limite. À chaque étape, trois choix : un combat facile, sûr et mal payé mais bon pour le rang ; le travail, payé à coup sûr mais sans gloire, et qui ne vaut plus le coup une fois connu ; un combat difficile, très bien payé, avec une défaite presque gratuite pour l'organisateur et parfois un K.-O. qui coûte des mois. Aucune voie ne doit dominer les autres, et chacune consomme de la jeunesse.

## Personnage

- Nom, apparence, pays, style de départ. Le pays fixe les titres national et continental accessibles, donc la difficulté.
- Six stats de 0 à 100 : force, vitesse, endurance, défense, technique, encaissement. Seul le prestige permet de dépasser 100.
- Quatre styles en cycle : cogneur gêne fonceur, qui gêne styliste, qui gêne contreur, qui gêne cogneur. Un style favorise deux stats.

## Entraînement

Six paliers de matériel par stat, du système D à la science-fiction, toujours logiques pour la stat. Plafonds : 30, 50, 65, 80, 90, 100. Le palier change aussi le décor et l'animation. La liste des 36 équipements est dans `data/equipment.json`. Chacun a son affiche animée, avec son gag : la poule garde la corde au stade, le reflet a une meilleure garde que toi, le plombier déjeune sur ton gainage.

Le joueur choisit la stat à travailler. Arrivé à son plafond, l'entraînement enchaîne seul sur la stat la plus faible qui a de la marge, jeu ouvert ou fermé. Une stat au plafond reste toujours sélectionnable : elle garde l'affiche et son animation, et les progrès vont à la plus faible. Rien n'est perdu à regarder l'entraînement qu'on aime.

Combattre ou travailler laisse sur l'onglet Combats, pour enchaîner.

Chaque palier s'achète en cinq niveaux, qui relèvent chacun le plafond de 2 à 4 points. Chaque niveau a son nom (180 en tout, du « Sac à patates de 10 kg » au « Champ de force débranché ») : le bouton d'achat montre ce nom et le prix, jamais le gain de plafond. Les prix montent plus vite que les bourses. L'entraînement remplit la stat jusqu'au plafond en temps réel, à 80 % du rythme en récupération.

## Combats

- 3 à 5 adversaires proposés, avec bourse, risque et chances. Ils sont choisis à leur place au classement, juste au-dessus et juste au-dessous du joueur, sans regarder leurs stats (demandé par le directeur créatif) : on peut tomber sur un ancien facile ou sur un jeune prodige encore mal classé.
- Quand tous les voisins sont trop forts, un combat de kermesse hors classement s'ajoute : la partie ne bloque jamais.
- Combat 100 % automatique, environ une minute, avec vitesse ×2 et « Passer ».
- Le résumé explique le résultat par ce qui a vraiment pesé.
- La bourse monte avec la popularité du joueur, et de plus en plus vite avec le risque, jusqu'à 20 % de chances : au-dessous elle ne monte plus, pour que se faire démolir ne soit pas un métier. Une défaite n'en rapporte que 15 %, coûte du rang, et un K.-O. subi ajoute 8 semaines de convalescence. Les affiches attendent le joueur : se préparer améliore les chances, la bourse ne bouge pas.
- Les boxeurs s'abîment à mesure que leurs PV baissent : joue rouge, œil au beurre noir, nez qui coule, bosse, arcade ouverte, œil fermé. Les coups au corps laissent des bleus, le sang tache le tapis. Rien ne guérit pendant le combat, et le résumé garde les traces.
- Récupération en temps réel (1 à 4 minutes) selon le niveau adverse et les coups reçus.
- Deux moteurs : un détaillé pour le joueur, une formule rapide pour le monde. La formule est ajustée sur le moteur, donc les chances affichées sont vraies (écart contrôlé par les tests).
- Le tenant d'une ceinture a un léger avantage, joueur compris.

## Popularité

Demandé par le directeur créatif : elle se voit, monte avec le classement et fixe les bourses.

- Sept niveaux, sans chiffre : inconnu, tête connue du quartier, gloire locale, espoir national, vedette nationale, star continentale, star mondiale. L'onglet Combats montre le niveau et une jauge vers le suivant, un bandeau annonce chaque changement.
- Chaque victoire la rapproche de la place au classement, plus vite par K.-O. ou contre plus connu que soi. Une ceinture donne au moins vedette nationale, star continentale ou star mondiale. Une défaite la fait un peu baisser si elle dépasse le rang.
- La bourse dépend de la popularité du joueur et du risque, jamais de son niveau. Travailler et s'entraîner rend plus fort, pas mieux payé : il faut combattre et gagner.
- Tous les boxeurs du monde suivent la même règle, et la salle se remplit selon la popularité des deux :
  - Deux inconnus : des gradins vides, deux fidèles (la dame au chignon, le monsieur au béret), une bulle de temps en temps.
  - Une vedette contre un inconnu : la salle se remplit pour elle, ses supporters débordent chez l'autre et parlent bien plus.
  - Deux vedettes : un mur de visages jusqu'au plafond, pancartes, bras levés, encouragements des deux côtés, et des flashs d'appareils photo qui crépitent à chaque gros coup.
  - Entre les deux, les gradins se remplissent peu à peu et les premiers flashs apparaissent.

Style choisi par le directeur créatif parmi quatre : « le mur de visages ». Derrière les boxeurs, la foule passe à l'ombre pour qu'ils restent lisibles.

## Rivaux

Un rival est un boxeur du monde qui a battu le joueur, ou qu'il a croisé deux fois. Rien n'est scripté : il vit sa carrière, gagne des ceintures, vieillit et prend sa retraite.

- Plus il y a eu de combats, de défaites, de K.-O. et de titres en jeu, plus la rivalité est brûlante, et plus il revient souvent dans les affiches. Le temps la refroidit.
- Chaque retrouvaille a son nom (« La revanche », « La belle », « Acte 5 »), un face-à-face avant le combat, une pique selon le passé commun et un commentaire après.
- La rivalité ne change ni la bourse ni les chances. À la retraite, le jeu nomme le grand rival de la carrière.

## Travail

Demandé par le directeur créatif pour sortir du choix « des nuls qui ne paient pas ou une raclée ».

- Chez Déménagements Lapoigne, une mission prend la place d'un combat : 10 semaines au calendrier, puis un temps de travail réel (1 min 30 à 2 min 40) au lieu de la récupération. L'entraînement continue à moitié vitesse. La paie tombe à la fin, jeu ouvert ou fermé.
- Huit grades, du porteur de cartons à la légende qui porte la voiture du client, atteints après 1, 3, 6, 10, 15, 21 et 28 missions. Chacun paie mieux que le précédent.
- La paie se cale entre la bourse d'un combat facile (74 % de chances) et celle d'un combat à 50 %, à la popularité du joueur (les clients paient plus pour se faire livrer par une vedette), de plus en plus près du second avec le grade. Un combat à moins de 50 % paie donc toujours plus.
- Chaque grade a un maximum, de 2 200 € pour le porteur de cartons à 5 000 € pour la légende (`data/work.json`), demandé par le directeur créatif. À partir d'espoir national, même un combat facile paie mieux que le travail : le déménagement lance une carrière, il n'enrichit pas une vedette.
- Travailler ne rapporte ni rang, ni titre, ni popularité : seul le grade fait monter la paie, et une ceinture non défendue se perd.

## Monde vivant

- 1000 boxeurs, 27 pays, 5 continents. Ils prennent leur retraite et sont remplacés.
- Chacun garde son niveau toute sa carrière, demandé par le directeur créatif. Ses six stats vivent dans la même dizaine (10-20, 20-30... 90-100), où elles montent et descendent au hasard. Une série de victoires les tire un peu vers le haut, une série de défaites vers le bas, et le style favorise deux stats. Ni progrès avec l'âge, ni déclin.
- La courbe des niveaux ne bouge jamais, car un retraité est remplacé par un débutant de la même dizaine :

| 10-20 | 20-30 | 30-40 | 40-50 | 50-60 | 60-70 | 70-80 | 80-90 | 90-100 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 5 % | 6 % | 8 % | 12 % | 50 % | 8 % | 6 % | 3 % | 2 % |

- Un débutant doué est déjà fort, mais inconnu : il part du bas du classement et grimpe à sa vraie place en quelques années. Seul le joueur progresse vraiment.
- Classements national, continental et mondial. 33 ceintures avec défenses, vacances et historique. Gagner une ceinture supérieure libère l'ancienne.
- L'onglet Classement montre pays, continent et monde : le champion et sa ceinture, le trait du top 8 qui sépare les prétendants, et le palmarès de tous les règnes.
- Une seule ceinture à la fois, à défendre avant 40 semaines. Un titre se joue au top 8 et s'annonce par une affiche de face-à-face, ceinture au milieu.
- Fil d'actualité, où ressortent le joueur et ses rivaux.
- Le champion du monde doit atteindre 95+ par la simulation seule.

## Temps

Deux horloges :

- **Le calendrier n'avance qu'en combattant** : 5 semaines pour une kermesse, 7 pour un combat classé, 10 pour un titre, plus la convalescence, ou en travaillant : 10 semaines par mission. Une carrière de 18 à 38 ans compte donc 100 à 125 combats. Retraite possible dès 34 ans.
- **L'entraînement et la récupération suivent le temps réel**, jeu ouvert ou fermé (12 h au plus). Attendre ne coûte pas d'âge mais ne rapporte pas d'argent. Validé par le directeur créatif.
- À partir de 33 ans, l'âge abaisse les plafonds : attendre ne rajeunit pas.
- À la retraite, le boxeur devient entraîneur et le suivant reprend dans le même monde, avec un prestige de plus.

## Prestige

Demandé par le directeur créatif : chaque retraite ajoute +10 % à chaque stat du boxeur suivant, sans limite de nombre (+10 %, +20 %, +30 %...).

- Le bonus multiplie tout ce que donne le matériel : départ, plafonds et rythme. Au dernier matériel, la stat vaut 110, puis 120 : il ne se perd jamais au plafond.
- Il se lit dans le bandeau, à côté de chaque stat, à la création et à la retraite. Le bouton « Raccrocher les gants » annonce celui du suivant.
- Pas de raccourci : il faut une vraie carrière, la retraite n'ouvre qu'à 34 ans.
- L'élève apprend aussi plus vite, est un peu connu grâce à son entraîneur, et une longue lignée lègue un peu de matériel. L'ancienne remise sur le matériel a disparu : avec le prestige, le deuxième boxeur gagnait tout sans effort.

## Mesures du monde

Monde, 50 ans, deux graines (`tools/sim_world.gd`) :

| Mesure | Graine 1 | Graine 2 |
| --- | --- | --- |
| Niveau médian du champion du monde | 98,8 | 98,8 |
| Temps passé avec un champion à 95+ | 100 % | 98 % |
| Niveau médian du top 10 | 98,1 | 98,2 |
| Âge médian du champion | 31,2 ans | 31,5 ans |
| Règne mondial médian | 1,0 an | 1,0 an |
| Record de défenses | 8 | 8 |
| Pays ayant eu un champion du monde | 18 | 12 |

## Difficulté

Cible, tranchée par le directeur créatif : un très bon joueur peut devenir champion du monde dès sa première carrière. Pour les autres, c'est l'affaire de plusieurs générations.

Ce qui fait le très bon joueur : se préparer jusqu'au plafond avant chaque combat, prendre les combats qui rapportent le plus par semaine, choisir un petit pays, et décrocher tôt une ceinture, dont les défenses paient bien (bourse ×4, ×6 et ×8).

Première carrière à six stats (`tools/sim_careers.gd`) :

| Joueur automatique | Carrières | Combats | Missions | Niveau de pointe | National | Continental | Mondial |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Moyen (au flair, sans se préparer) | 8 | 84 | 37 | 58 | 0 | 0 | 0 |
| Moyen (au flair, bien préparé) | 8 | 82 | 33 | 96 | 8 | 4 | 0 |
| Farm, bien préparé | 8 | 134 | 0 | 79 | 3 | 0 | 0 |
| Équilibre, bien préparé | 16 | 96 | 6 | 100 | 16 | 12 | 8 |
| Risque, bien préparé | 8 | 97 | 0 | 100 | 7 | 3 | 1 |
| Travail jusqu'à 26 ans, puis équilibre | 8 | 64 | 42 | 91 | 4 | 3 | 0 |
| Expert | 16 | 95 | 8 | 100 | 16 | 11 | 3 |

Travailler toute sa jeunesse laisse inconnu, donc mal payé : le boxeur prend du retard et vise au mieux le titre national. Équilibre et expert comptent aussi la valeur d'une montée au classement, qui fait la popularité, donc les bourses. Ne prendre que des combats sûrs ne suffit plus : il faut battre mieux classé que soi. Une carrière préparée dure 12 à 14 h réelles.

Générations suivantes, avec le prestige (8 graines, 8 lignées de quatre boxeurs, champions du monde sur 8 et âge médian au titre) :

| Boxeur | Bonus | Moyen, bien préparé | Expert |
| --- | --- | --- | --- |
| 1er | aucun | 0 | 2 (33,8 ans) |
| 2e | +10 % | 8 (30,4 ans) | 6 (26,3 ans) |
| 3e | +20 % | 8 (27,8 ans) | 7 (27,3 ans) |
| 4e | +30 % | 8 (25,4 ans) | 8 (24,2 ans) |

Le monde, lui, reste sous 100 : à partir du deuxième boxeur, le titre mondial est presque acquis, et la question devient à quel âge.

## Pas maintenant

Catégories de poids, multijoueur, 3D, gestion de salle.

## Outils de test

Réunis sous `test` dans `data/balance.json`, et retirés ensemble avec `enabled` à `false` : la vitesse d'entraînement, le bouton « +10 000 € » et le bouton « Stats » du classement (stats du moment, fourchette et courbe des niveaux).
