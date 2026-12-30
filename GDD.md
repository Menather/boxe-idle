# One Round at a Time : vision du jeu

Slogan : « From nobody to somebody. » Nom et slogan sont en anglais, choisis par le directeur créatif le 23 décembre 2026. Ils restent les mêmes dans les deux langues.

Deux langues, écrites à la main : le français d'origine et l'anglais, aux blagues adaptées plutôt que traduites mot à mot. Le jeu suit la langue du navigateur ou de Windows (anglais pour tout ce qui n'est pas francophone), et le joueur en change quand il veut, dès l'accueil ou dans les réglages, sauf en plein combat. Une partie en cours change de langue avec tout ce qu'elle a gardé d'écrit : gazette, carnet, surnoms.

Simulation de carrière de boxeur, semi-idle, 2D, en français et en anglais. Le joueur incarne un boxeur, de ses débuts à sa retraite. Ce document dit ce que le jeu doit être ; les valeurs sont dans `data/`, l'avancement dans `ROADMAP.md`.

## Ton et style

- L'outsider qui part de rien, façon montage d'entraînement des années 80, avec de l'humour.
- Univers original : aucun nom, personnage ou musique de film existant, aucun vrai boxeur. `data/names.json` contient une liste de noms interdits, vérifiée par les tests.
- Affiche lithographiée, choisie par le directeur créatif le 23 décembre 2026 : quatre encres, grandes ombres noires, trames de points, encre un peu usée, lettres de bois. Corps galbés, visages réduits à un profil et une ombre. Le héros a la peau choisie à sa création, ses adversaires sont toujours imprimés dans la seconde encre. L'humour passe par les poses, les décors et les textes.
- Une seule palette pour tout le jeu, jaune, orange et rouge sur papier crème, avec une encre brune (`data/palette.json`). Elle ne change ni avec la stat, ni avec le matériel, ni avec l'écran : c'est une décision du directeur créatif du 23 décembre 2026. La progression se lit dans les décors et les objets. Exceptions : les drapeaux, qui gardent leurs vraies couleurs pour être reconnus, et les peaux, cheveux et shorts du héros, plus nuancés mais toujours chauds.

## Sur téléphone

Demandé par les premiers joueurs d'itch.io. Le même jeu, au doigt, debout ou couché : textes lisibles, gros boutons, listes qui défilent. Debout, le camp range ses onglets en bas de l'écran, et le boxeur garde le sien. L'écran suit le téléphone quand on le tourne, même en plein combat. Sur ordinateur, rien ne change. C'est la base de la future version Android.

## Compter sans espionner

Demandé par le directeur créatif pour savoir jusqu'où vont les joueurs : combien de parties commencent, puis atteignent le premier combat, 5, 15 et 30 minutes de jeu, le premier gala, le premier défi réussi et le premier titre. Une partie est toute une lignée, rangée sous la version où elle a commencé. Ni identifiant, ni cookie, ni adresse IP enregistrée, et un bouton pour refuser dans les réglages. La bêta n'est pas comptée. Si l'envoi échoue, le joueur ne voit rien.

## Écran de chargement

Demandé par le directeur créatif, d'après son image : le boxeur de dos, accoudé aux cordes, regarde au loin la ceinture au bout de la route. Sur le web, une barre suit le vrai téléchargement et 24 conseils défilent, mélangés à chaque visite ; un clic passe au suivant. Sous Windows, le jeu démarre trop vite pour une barre : la même affiche, sans conseils.

## Musique et sons

- Un seul thème, original, que toute la carrière décline. L'écran titre le joue en grand. À l'entraînement, il suit le matériel : kazoo, cuillères et tuba aux paliers 1 et 2, guitares et caisse claire des années 80 aux paliers 3 et 4, synthétiseurs aux paliers 5 et 6. La retraite le reprend au piano, dans une salle vide.
- Le travail a sa polka de déménageur, les combats un riff qui laisse la place aux coups, les championnats le refrain du thème avec timbales et cuivres.
- Au camp, où l'on reste des heures, les morceaux débloqués tournent, et chacun reprend où il s'était arrêté.
- Chaque entraînement a ses bruits, calés sur le geste à l'image : la hache, la poule, le chien du facteur, le yack. Le piano livré par les déménageurs atterrit comme on le craint.
- Les coups s'entendent selon leurs dégâts, l'arbitre compte au tapis, la foule gronde selon l'affluence. Devant deux inconnus, on entend quelqu'un tousser.
- Deux volumes (musique, effets sonores, entraînement compris), tout couper avec M, réglages avec Échap ou le bouton « Réglages ». En arrière-plan, le jeu se tait, sauf si on le lui demande.

## Boucle

1. Choisir la stat à travailler. Le boxeur s'entraîne seul jusqu'au plafond de son matériel.
2. Combattre pour gagner argent et rang, ou travailler pour l'argent seul.
3. Acheter du matériel, qui relève le plafond.
4. Viser plus fort.

Les seules décisions sont l'adversaire ou le travail, la stat, le matériel et le sponsor.

L'argent est la vraie limite. À chaque étape, trois choix : un combat facile, sûr et mal payé mais bon pour le rang ; le travail, payé à coup sûr mais sans gloire, et qui ne vaut plus le coup une fois connu ; un combat difficile, très bien payé, avec une défaite presque gratuite pour l'organisateur et parfois un K.-O. qui coûte des mois. Aucune voie ne doit dominer les autres, et chacune consomme de la jeunesse.

## Personnage

- Nom, apparence, pays, style de départ. Huit couleurs de peau, de cheveux et de short, visibles partout où le boxeur apparaît ; chaque élève choisit les siennes. L'adversaire prend un short qui tranche avec celui du héros. Le pays fixe les titres national et continental accessibles, aussi durs partout : on choisit son drapeau, pas sa difficulté.
- Six stats de 0 à 100 : force, vitesse, endurance, défense, technique, encaissement. Seul le prestige permet de dépasser 100.
- Quatre styles en cycle : cogneur gêne fonceur, qui gêne styliste, qui gêne contreur, qui gêne cogneur. Le style favorise deux stats, et cela se sent toute la carrière (demandé par le directeur créatif) : elles s'entraînent deux fois plus vite, leur matériel coûte un tiers de moins, et elles partent avec 4 points d'avance. Une étoile les marque au camp. Une fois tout le matériel acheté, seul le cycle des styles distingue encore les quatre.

## Entraînement

Six paliers de matériel par stat, du système D à la science-fiction, toujours logiques pour la stat. Plafonds sans prestige : 25, 40, 51, 62, 69, 76. Le palier change aussi le décor et l'animation. La liste des 36 équipements est dans `data/equipment.json`. Chacun a son affiche animée, avec son gag : la poule garde la corde au stade, le reflet a une meilleure garde que toi, le plombier déjeune sur ton gainage.

Le joueur choisit la stat à travailler. Arrivé à son plafond, l'entraînement enchaîne seul sur la stat la plus faible qui a de la marge, jeu ouvert ou fermé. Une stat au plafond reste toujours sélectionnable : elle garde l'affiche et son animation, et les progrès vont à la plus faible. Rien n'est perdu à regarder l'entraînement qu'on aime.

Combattre ou travailler laisse sur l'onglet Combats, pour enchaîner.

Chaque palier s'achète en cinq niveaux, qui relèvent chacun le plafond de 1 à 3 points. Chaque niveau a son nom (180 en tout, du « Sac à patates de 10 kg » au « Champ de force débranché ») : le bouton d'achat montre ce nom et le prix, jamais le gain de plafond. Chaque niveau coûte 21,5 % de plus que le précédent, changement de palier compris : plus de mur suivi d'une baisse. Les prix montent plus vite que les bourses. L'entraînement remplit la stat jusqu'au plafond en temps réel, à 80 % du rythme en récupération.

## Monnaie

Demandé par le directeur créatif : bourses, paie et prix s'affichent dans la monnaie du pays du boxeur (142 monnaies, `data/currencies.json`).

- Le jeu compte tout en euros et ne convertit qu'à l'affichage : aucun pays n'est plus riche qu'un autre.
- Les cours sont fixes, arrondis à deux chiffres, relevés le 24 décembre 2026. Dès 100 000, le montant s'abrège à trois chiffres utiles : « 850 K », « 1,73 M », « 3,4 Md », puis « 2,2 T » pour les milliers de milliards.

## Combats

- Quatre affiches aux rôles clairs, demandées par le directeur créatif : un adversaire de niveau à peu près égal (42 à 58 % de chances), un classé à peu près pareil, un difficile mais jouable (15 à 35 %), et le rival ou une affiche libre. Quand aucun ne passe 62 % de chances, un combat accessible (62 à 80 %) complète : le joueur prudent et le mode auto ont toujours de quoi faire.
- Le niveau égal, le difficile et l'accessible se cherchent d'abord au plus près au classement, puis sur le continent, puis dans le monde : même un petit pays en a toujours. Les chances valent au moment où l'affiche est signée, s'entraîner les améliore.
- Quand tout le monde est trop fort, un combat de kermesse hors classement s'ajoute : la partie ne bloque jamais. Un joueur plus fort que tout le monde n'a, lui, plus d'égal.
- Combat automatique, environ une minute, avec vitesse ×2 et « Passer ». Seule la consigne du coin est au joueur.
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
- Chaque retrouvaille a son nom (« La revanche », « La belle », « Acte 5 »), une conférence de presse ou un face-à-face avant le combat, une pique selon le passé commun et un commentaire après.
- Un rival trop dominé (trois victoires d'avance et au moins 75 % de chances pour le joueur) devient un ancien rival, demandé par le directeur créatif : il a sa section dans l'onglet Rivaux et n'est plus proposé, sauf pour une ceinture. S'il gagne ce jour-là, la rivalité repart.
- La rivalité ne change ni la bourse ni les chances. À la retraite, le jeu nomme le grand rival de la carrière.

## Galas et légendes

Demandé par le directeur créatif : des combats pour rire, et des boss parodiques. Ils s'ajoutent aux quatre affiches et ne comptent ni au classement, ni pour le mérite.

- Un gala tous les six combats ou missions environ, chacun son tour : Biscotte l'ours du cirque, le Boxotron 3000, et Marcel, ton propre facteur. Bien payé, sans gloire.
- Le premier gala arrive au troisième combat de chaque carrière (l'ours ou le facteur) et attend d'être disputé. Il est gratuit : ni semaines, ni récupération. Perdu, il est drôle, laisse une petite paie et ne compte nulle part.
- Trois légendes, à battre une fois par carrière, dans l'ordre et selon la popularité : Mamie Castagne (gloire locale), le Baron Brushing (espoir national), le Professeur Équerre (vedette nationale).
- Une légende laisse environ 20 % de chances, mais elle a un point faible, à trouver avec les consignes du coin. Leur pique et l'entraîneur mettent sur la piste. Une fois touché, on passe à 75 % ; trouvé au bout de vingt secondes, à 55 %.
- Le point faible trouvé est noté sur l'affiche, et transmis aux élèves.
- Le carnet des rencontres (Trophées, Visites) : chacun de ceux que la lignée a affrontés, avec le score et son mot, premier gala compris. Les autres sont des silhouettes.
- Le mode auto ne prend jamais une légende : elle se bat à la main.

## Surnom gagné

Demandé par le directeur créatif. Douze surnoms, selon la façon de gagner ou de perdre : La Serpillière après cinq K.-O. subis, L'Expresso pour deux combats finis au premier round, Le Notaire pour quinze victoires aux points... Le dernier gagné s'affiche au camp, dans la lignée, et le public le crie.

## Conférence de presse

Demandée par le directeur créatif : une courte cinématique à la place de l'affiche de face-à-face, pas un dialogue.

- Avant chaque combat de ceinture, et contre un rival seulement si les deux boxeurs sont au moins « Espoir national ». Les autres retrouvailles gardent l'affiche.
- Six secondes et demie : un journaliste pose une question, l'un des deux répond, puis ils se lèvent front contre front sous les flashs. Un clic ou « Passer » mène au combat.
- Costumes loués, mur de sponsors, ceinture ou Gisèle sur la table. Plus le boxeur le plus connu est populaire, plus il y a de photographes.
- Un rival répond avec sa pique habituelle. Sans rival, les questions changent selon la ceinture : pays, continent, monde ou défense.

## Le mot de Rocco

À la première victoire par K.-O. après 15 minutes de jeu cumulées, une fois le résultat refermé, Rocco propose de laisser un avis sur la page itch.io du jeu : « Dis-leur ce que t'en penses, gamin. » Une seule fois par appareil, sans rien offrir en échange. Le joueur laisse un mot ou passe : ni l'auto, ni Échap, ni un clic à côté ne répondent pour lui. La demande reste affichée jusqu'à la réponse, et le jeu continue de tourner derrière : l'auto enchaîne ses combats. Le temps de jeu se compte depuis la 1.5.1, et qui a déjà vu la demande ne la revoit pas.

Dans les réglages, « Signaler un souci » copie la version, l'appareil et la durée de jeu, à coller dans un commentaire. Rien n'est envoyé tout seul.

## Les nouveautés

À chaque nouvelle version, Rocco accueille les habitués avec un petit mot sur l'accueil : les grandes nouveautés, chacune avec sa petite histoire, puis les petites, une ligne simple chacune. Une fois par version. Un nouveau joueur ne le voit pas : pour lui, tout est neuf. Qui a manqué plusieurs versions les retrouve ensemble, les plus récentes d'abord.

Le jeu téléchargé (Windows) signale à chaque lancement une version plus récente sortie sur itch.io : une pop-up propose de la télécharger ou d'attendre, puis un bouton reste à l'accueil. Rien ne s'affiche sans connexion, et rien n'est envoyé. La version web est toujours à jour.

## Le guide en ligne

Une page à part, en français et en anglais, explique le jeu : bien débuter, stats, styles, combats, travail, titres, retraite, sponsors, galas, auto, trophées, questions. Elle s'adresse au joueur, en phrases claires, sans la voix de Rocco. Ses chiffres viennent des données du jeu, et elle décrit toujours la version sortie sur itch.io. Les secrets n'y sont que des indices ; la réponse demande un clic.

## La gazette du ring

- Une nouvelle à la une, avec portrait et gros titre : la plus forte des douze dernières semaines, et le joueur passe avant tout le monde. Dessous, les brèves par rubrique : toi et tes rivaux, les titres, le ring, les échos.
- Elle raconte ce que la simulation fait vraiment : ceintures, surprises, séries, jeunes invaincus, anciens qui résistent, nouveau n° 1, retraites. Chaque genre a plusieurs phrases. Les échos du vestiaire, eux, sont inventés et ne se répètent pas avant près de quatre ans.
- Chaque année, elle élit le boxeur de l'année : la plus longue série en cours parmi les trente premiers mondiaux, joueur compris.
- Les ceintures nationales des autres pays n'y figurent pas : elles prendraient toute la place.

## La vie autour du ring

- Après un combat ou une mission, une fois sur trois environ, un imprévu : une carte illustrée se pose sur l'affiche du camp. Une lettre de Roger, un vase cassé, un conseil de l'ancien boxeur devenu entraîneur.
- Aucun choix à faire : les seules décisions du joueur restent l'adversaire, la stat, le matériel et le sponsor. La carte raconte, l'effet est déjà appliqué, on la range quand on veut. Quand plusieurs attendent, « Tout passer » les range d'un coup.
- Les effets sont petits : moins d'un tiers de paie, un peu de popularité, une récupération plus courte ou plus longue, quelques minutes d'entraînement. Gains et pertes d'argent s'annulent à peu près.
- Les imprévus dépendent de la situation (célébrité, âge, ceinture, rivaux, défaites de suite, lignée), et ceux que la lignée n'a pas encore vus passent d'abord.
- Quatorze étapes marquent chaque carrière : première victoire, premier K.-O. subi, premier autographe, trente ans, titres.
- Tout est écrit dans le carnet du boxeur, qu'on peut relire, même après sa retraite.

## Les clés de la salle

Deux dialogues écrits avec le directeur créatif, joués dans la vieille salle, le soir, juste après la création du boxeur. Un clic fait défiler, « Passer » saute tout.

- Premier boxeur : Rocco, ancien boxeur en chapeau noir et veste en cuir, cherchait un plombier. Il fait rebondir une balle à chaque réplique. Il explique le jeu en trois leçons (s'entraîner, gagner des sous, choisir ses combats) et lance les clés, que le nouveau prend en pleine figure. Rocco parodie un boxeur de cinéma par le costume et les gestes ; son visage, moustache et sparadrap, reste à lui.
- Boxeurs suivants : l'ancien, cheveux blancs et survêtement, passe les clés. Quatre scènes selon son plus haut titre : aucun, national, continental, mondial. Cette fois, le nouveau attrape les clés.
- Gisèle, la tortue, est de toutes les générations. La fuite d'eau aussi, mais elle tombe dans de plus en plus beau.
- « Revoir l'introduction » sur l'accueil rejoue la scène sans toucher à la partie. Dans l'atelier, les cinq scènes y sont accessibles.

## Le coin du ring

Demandé par le directeur créatif : pendant le combat, on voit les deux entraîneurs, et le nôtre crie la consigne.

- Ils se tiennent au sol, à côté du ring, jamais dessus (demandé par le directeur créatif). À gauche, Rocco puis l'ancien boxeur, avec Gisèle. À droite, l'un des huit entraîneurs adverses, tiré au hasard mais fidèle à son boxeur : le comptable, le père de famille, le philosophe, l'adjudant, le danseur, l'endormi, le vendeur, le tragédien. Ils n'apportent aucun bonus.
- Trois consignes, à changer quand on veut : prudent, normal, K.-O. Chaque combat commence en normal, qui est exactement le combat d'avant ; le mode auto ne change rien.
- Prudent : moins de coups donnés et pris, donc moins de blessures, mais presque plus de K.-O. K.-O. : deux fois plus d'arrêts ou davantage, mais plus de coups reçus et plus de risques d'y rester.
- Aucune consigne ne domine : les chances de victoire bougent de quelques points au plus. Un joueur attentif, prudent quand il mène et au K.-O. quand il est mené, gagne un ou deux points (`tools/sim_orders.gd`).
- Seule la suite du combat change. Fermer le jeu en route ne l'annule pas : il finit avec la dernière consigne.
- Jean Rajoute et Paul Émique (Max Volume et Al Legedly en anglais) commentent, chacun de mauvaise foi pour son boxeur. Dans une salle vide, personne ne les écoute, et ils le savent.

## L'entraîneur et la vieille salle

Demandé par le directeur créatif : l'entraîneur est toujours là, dans un coin de l'entraînement et du travail.

- Rocco pour le premier boxeur, puis l'ancien boxeur du joueur, cheveux blancs et survêtement, avec sa peau et son visage. Il suit partout : au bord du bassin, à mobylette, à dos de yack, sur la Lune. Gisèle aussi, dans les mêmes tenues.
- Aucun bonus de stats, aucun effet sur le jeu : il est là pour la compagnie.
- Il tient le chronomètre, s'endort après deux minutes sans geste du joueur, se réveille en sursaut, saute de joie quand une stat atteint son plafond et le dit.
- Il parle de temps en temps, jamais longtemps. Ses répliques dépendent de sa propre carrière : Rocco, sans titre, champion du pays, du continent ou du monde.
- Après chaque combat, 25 secondes dans la vieille salle : le boxeur souffle, une poche de glace sur la tête, avec ses marques, et l'entraîneur commente le résultat. Choisir une stat y met fin. L'entraînement n'attend pas : il continue pendant ce temps.
- La salle s'arrange avec la lignée. Au début, des cartons, un seau sous la fuite et une annonce pour un plombier. Ensuite les photos des anciens, les ceintures de la lignée en vitrine, un coussin pour Gisèle, puis un abat-jour, un aquarium sous la fuite, un tapis, un fauteuil, un lustre. Le plombier n'est jamais venu.

## Lignée et salle des trophées

- L'onglet Trophées remplace l'affiche du camp par la salle : les portraits de la lignée au mur, les trois ceintures, et 21 trophées en vitrine. Ce qui manque est une ombre tramée.
- Un trophée se gagne une fois pour toute la lignée, porte le nom de celui qui l'a rapporté et n'a aucun effet sur le jeu.
- Dix trophées secrets, en plus : « ??? » et un indice de Rocco tant qu'ils sont cachés, puis un nom et une phrase. Textes fournis par le directeur créatif. Quatre se trouvent dans la première heure : réveiller Rocco en le touchant pendant sa sieste (deux minutes sans rien faire), perdre le premier gala, changer cinq fois de consigne dans un combat, caresser Gisèle dix fois. Les autres : cinq missions de suite sans boxer, un K.-O. en moins de 20 secondes de combat, gagner avec moins de 10 % de points de vie, tenir le contrat des sardines jusqu'au bout, revenir après 12 heures, raccrocher sans aucun titre.
- Mesuré sur 40 carrières et 2 600 victoires : aucun K.-O. avant 10 secondes et 3 victoires sous 5 % de vie. Les seuils sont donc à 20 secondes (28 fois, surtout en fin de lignée) et 10 % (16 fois).
- L'affiche à partager montre les trois secrets les plus rares de la lignée et leur compte.
- La lignée montre chaque ancien : portrait, pays, bilan, ceintures, grand rival, mot de la fin et carnet.
- L'ancien boxeur reste présent : la gazette l'annonce dans le coin de son élève, et il a ses propres imprévus.

## Défis de carrière

Demandés par le directeur créatif pour donner envie de rester pendant les 30 premières minutes. Mécaniques validées par lui, textes écrits de son côté.

- Trois défis à l'affiche dès le départ, dans l'onglet Camp. Un clic donne le commentaire de Rocco et la récompense. Un défi relevé laisse sa place au suivant possible.
- Les trois premiers : changer de consigne pendant un combat, disputer le premier gala, gagner trois combats classés dont un par K.-O. Puis gagner avec un sponsor, gagner à moins de 50 % sans boxer prudent, monter en grade, gagner aux points, gagner dix places, gagner avec moins de 25 % de vie.
- Chacun se relève une fois par carrière ; les deux premiers, une seule fois par lignée. Une partie d'avant reçoit ceux qu'elle peut encore relever.
- Récompense : une paie de déménageur, un peu de popularité ou la récupération offerte. Jamais de stats.
- Durées mesurées (`sim_dares.gd`, 44 débutants qui choisissent au hasard parmi les affiches jouables) : 2 à 6 min, 12 à 19 min, 34 à 39 min. Avec trois victoires quelconques, le troisième tombait en même temps que le gala, vers 15 min : seules les victoires classées comptent.
- Le seuil de vie était prévu à 10 % : moins d'une victoire sur cent finit si bas, le défi restait bloqué. À 25 %, un débutant sur trois le réussit dans la première heure.

## Sponsors

Demandé par le directeur créatif : un onglet, et des sponsors à débloquer selon les stats et la popularité.

- Treize marques ridicules, des Sardines La Rescapée au Spa Les Bains Douteux. Les sardines viennent après la première victoire, six autres suivent la popularité, et chaque stat attire la sienne. Une marque intéressée le reste toute la carrière, et l'onglet passe au jaune quand il y en a une nouvelle.
- Un seul contrat à la fois, pour cinq combats classés au moins. Ensuite il continue tout seul, et on part quand on veut : le mode auto n'a rien à gérer.
- Chacun apporte une seule chose : une part de bourse en plus (de 10 à 50 %), une récupération plus courte ou un entraînement plus rapide. Jamais de points de stats ni de chances de victoire.
- Chacun a sa contrainte. Les uns ne paient que si le combat leur plaît : quelqu'un au tapis, un combat allé au bout, un boxeur amoché pour la photo. Les autres paient toujours mais se font sentir : l'odeur de sardine rallonge la récupération, la raclette ralentit la vitesse, la perruque cache une part de la gloire.
- La consigne du coin prend du sens : au K.-O., les Matelas et la Démolition paient deux à trois fois plus souvent ; en prudent, c'est l'Assurance.
- En moyenne, un contrat ajoute 6 à 25 % aux bourses et avance la carrière d'un an environ. Le titre national reste au premier boxeur, le mondial arrive vers le quatrième (`sim_careers` avec `sponsor=mieux`).
- Le logo est cousu sur le short, partout, et reste sur la photo de l'ancien.
- La kermesse ne compte pas : personne n'y filme.

## Mode auto

Demandé par le directeur créatif pour que la lignée finisse par se gérer presque seule.

- Disponible dès la première carrière, demandé par le directeur créatif après les premiers essais : ses testeurs ne trouvaient pas l'auto. Un bouton « Combats auto : ON » ou « OFF » sous l'affiche du camp, sur tous les onglets, rouge à l'arrêt, jaune en marche, et une roue crantée pour les réglages. Il se présente de lui-même après deux combats livrés à la main.
- Avant la deuxième retraite, il combat, et attend quand rien ne passe la barre. Ensuite, il peut finir l'entraînement d'abord. À la quatrième, il achète le matériel et va travailler faute de combat. Une annonce fête chaque étape, une seule fois.
- Le joueur fixe les chances minimales, de 20 à 95 %. Parmi les affiches qui passent la barre, l'auto prend d'abord une nouvelle ceinture, sinon ce que le joueur a réglé : le meilleur pactole (au départ) ou l'adversaire le mieux classé. Si aucune ne passe et que l'achat auto est activé, il part en mission chez Lapoigne : le jeu avance alors sans le joueur. Le travail ne va jamais sans les achats, demandé par le directeur créatif : sinon l'auto enchaîne les missions sans devenir plus fort.
- Sa propre ceinture ne passe plus devant : il la défend quand le combat ou la mission d'après risquerait de la faire perdre par abandon, même sous la barre, même devant une autre ceinture. Demandé par le directeur créatif : les défenses paient mieux et tournaient en boucle. En simulation (18 carrières par réglage), aucune ceinture perdue par abandon, et « le mieux classé » atteint le titre mondial un à cinq ans plus tôt.
- Quand il attend, le bouton dit « Auto en attente », et le camp dit pourquoi : la barre, les meilleures chances du moment, et quoi faire.
- Entre deux combats : 15 vraies secondes au moins, et le temps de récupérer. Le résumé du combat se referme seul au bout de 8 secondes.
- Bilan de séance, dans le coin de l'affiche : combats, victoires, missions, argent gagné et places au classement mondial depuis le lancement. Il ne bloque rien, se plie d'un clic (plié au départ sur téléphone), reste à lire quand l'auto s'arrête et s'efface quand le joueur reprend la main.
- « S'entraîner d'abord », après deux retraites, fait attendre que toutes les stats soient au plafond. Sans cela, l'auto combat dès qu'il a récupéré et la carrière plafonne : c'est le vrai choix du mode.
- Après quatre retraites, il peut aussi acheter le matériel, toujours le moins cher.
- Il ne lance combats et missions que jeu ouvert. Les réglages passent d'un boxeur au suivant.

Mesures (`sim_careers.gd` avec `auto=`, `equilibre`, 2 lignées), titres mondiaux gagnés par les 4e, 5e et 6e boxeurs, sur 6 carrières :

| Chances minimales | S'entraîner d'abord | Sans attendre |
| --- | --- | --- |
| 40 % | 5 | 0 |
| 60 % | 4 | 0 |
| 80 % | 4 | 0 |

À la main, le même joueur en gagne 6 sur 6 : l'auto repose, il ne remplace pas un bon joueur.

Laissé seul dès le début, l'auto simple ne gagne aucun titre avec les deux premiers boxeurs (4 carrières à 40 %, 4 à 60 %) et plafonne vers 45 à 60 de niveau, contre 75 à 82 à la main : il aide à jouer, il ne joue pas la première ceinture.

Version 1.3.0, barre à 60 %, 2 lignées : l'auto trouve toujours un combat et ne reste jamais bloqué. En s'entraînant d'abord, il gagne le titre mondial aux 5e et 6e boxeurs ; sans attendre, jamais.

## Travail

Demandé par le directeur créatif pour sortir du choix « des nuls qui ne paient pas ou une raclée ».

- Chez Déménagements Lapoigne, une mission prend la place d'un combat : 10 semaines au calendrier, puis un temps de travail réel (1 min 30 à 2 min 40) au lieu de la récupération. L'entraînement continue à moitié vitesse. La paie tombe à la fin, jeu ouvert ou fermé.
- Huit grades, du porteur de cartons à la légende qui porte la voiture du client, atteints après 1, 3, 6, 10, 15, 21 et 28 missions. Chacun paie mieux que le précédent.
- La paie se cale entre la bourse d'un combat facile (74 % de chances) et celle d'un combat à 50 %, à la popularité du joueur (les clients paient plus pour se faire livrer par une vedette), de plus en plus près du second avec le grade. Un combat à moins de 50 % paie donc toujours plus.
- Chaque grade a un maximum, de 2 200 € pour le porteur de cartons à 5 000 € pour la légende (`data/work.json`), demandé par le directeur créatif. À partir d'espoir national, même un combat facile paie mieux que le travail : le déménagement lance une carrière, il n'enrichit pas une vedette.
- Travailler ne rapporte ni rang, ni titre, ni popularité : seul le grade fait monter la paie, et une ceinture non défendue se perd.

## Monde vivant

- 4 000 boxeurs, les 193 pays de l'ONU, 5 continents (découpage de l'ONU : la Turquie et Chypre sont en Asie). Ils prennent leur retraite et sont remplacés. Chaque pays a au moins une douzaine de boxeurs, les grandes nations une centaine.
- À la création, on choisit le continent, puis le pays. L'élève commence dans le pays de son ancien, et peut en changer.
- Une partie commencée avec 27 pays s'agrandit au chargement : les nouveaux venus reçoivent l'âge, les points et le palmarès d'un ancien de même niveau. Personne d'autre ne bouge, ni ceinture, ni stats, ni rivaux.
- Chacun garde son niveau toute sa carrière, demandé par le directeur créatif. Ses six stats vivent dans la même dizaine (10-20, 20-30... 90-100), où elles montent et descendent au hasard. Une série de victoires les tire un peu vers le haut, une série de défaites vers le bas, et le style favorise deux stats. Ni progrès avec l'âge, ni déclin.
- La courbe des niveaux ne bouge jamais, car un retraité est remplacé par un débutant de la même dizaine :

| 10-20 | 20-30 | 30-40 | 40-50 | 50-60 | 60-70 | 70-80 | 80-90 | 90-100 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 5 % | 6 % | 8 % | 9,3 % | 50 % | 7 % | 9,7 % | 3 % | 2 % |

- Les titres sont aussi durs partout. Chaque pays reçoit sa part égale des 60-70 et des 70-80, chaque continent sa part des 80-90, et un retraité y est remplacé sur place. Seuls les 90-100 naissent plutôt dans les grandes nations.
- Les plus forts visent plus haut : un boxeur au-dessus de 80 ne dispute plus le titre national, au-dessus de 90 plus le continental. Un champion national vaut donc environ 78, un champion continental 88, un champion du monde 98.
- Un débutant doué est déjà fort, mais inconnu : il part du bas du classement et grimpe à sa vraie place en quelques années. Seul le joueur progresse vraiment.
- Les boxeurs portent les prénoms et noms les plus courants de leur pays : 196 listes, plusieurs pour les pays à plusieurs langues. Deux compatriotes ne portent pas le même nom tant qu'il en reste un de libre. Un boxeur déjà créé garde le sien.
- Sept invités, clins d'œil aux amis du directeur créatif, portent un nom fixe (`guests` de `data/names.json`) : stats, style et place sont tirés au hasard comme pour les autres. Ils sont présents en permanence : quand l'un se retire, un autre boxeur du pays reprend aussitôt son nom. Ils entrent aussi dans les parties déjà commencées.
- Classements national, continental et mondial. 199 ceintures avec défenses, vacances et historique. Gagner une ceinture supérieure libère l'ancienne.
- L'onglet Classement montre pays, continent et monde : le champion et sa ceinture, le trait qui sépare les prétendants, et le palmarès de tous les règnes.
- Une seule ceinture à la fois, à défendre avant 40 semaines. Un titre se joue parmi les premiers prétendants (5 au pays, 10 au continent, 28 au monde, sans compter ceux qui visent plus haut) et s'annonce par une conférence de presse, ceinture sur la table.
- Un titre gagné ou défendu se fête en image : le champion de son pays brandit son drapeau, le champion continental soulève sa ceinture, le champion du monde en soulève une bien plus belle, sous les confettis.
- Le rang se compte aux points, pas à la ceinture : un champion peut être n° 2, et le résumé du combat le dit.
- La gazette du ring, voir plus bas.
- Le champion du monde doit atteindre 95+ par la simulation seule.

## Temps

Deux horloges :

- **Le calendrier n'avance qu'en combattant** : 5 semaines pour une kermesse, 7 pour un combat classé, 10 pour un titre, plus la convalescence, ou en travaillant : 10 semaines par mission. Une carrière de 18 à 38 ans compte donc 100 à 125 combats. Retraite possible dès 34 ans.
- **L'entraînement et la récupération suivent le temps réel**, jeu ouvert ou fermé (12 h au plus). Attendre ne coûte pas d'âge mais ne rapporte pas d'argent. Validé par le directeur créatif.
- À partir de 33 ans, l'âge abaisse les plafonds : attendre ne rajeunit pas.
- À la retraite, le boxeur devient entraîneur et le suivant reprend dans le même monde, avec un prestige de plus.

## Bilan au retour

Après cinq minutes d'absence ou plus, un panneau « Pendant ton absence » raconte ce que l'entraînement a donné, stat par stat, la paie tombée, et ce qu'il reste à faire. L'entraîneur accueille le joueur d'un mot. Plus court, une ligne suffit. Quand l'auto tourne, le panneau se referme seul.

## Garder sa partie

Un joueur a perdu la sienne : rien ne doit plus effacer une carrière sans retour possible.

- « Nouvelle carrière » est petit et loin de « Reprendre ». Une confirmation montre la carrière en cours ; son bouton n'est jamais là où était le premier, un double clic ne coûte donc rien. L'ancienne partie reste en place jusqu'à ce que le nouveau boxeur monte sur le ring, et « Retour » y ramène.
- La dernière carrière remplacée, par une nouvelle ou par une sauvegarde reçue, se récupère dans Réglages, Carrière effacée. Celle d'ici prend alors sa place. Une carrière de moins de dix minutes et sans victoire n'en chasse pas une vraie.
- Une fois par appareil, après une heure de jeu, Rocco rappelle de garder une copie, avec un bouton vers l'export.

### Emporter sa partie

Une partie tient dans un code à copier ou dans un fichier (Réglages, Ma sauvegarde), d'environ 55 000 lettres : assez court pour un message WhatsApp ou un courriel. Il sert aussi de copie de secours.

- Tout ce qui est au joueur voyage à l'identique : boxeur, argent, matériel, lignée, carnets, trophées, rivaux, affiches, ceintures et places aux classements.
- Pour tenir dans un message, les boxeurs jamais croisés perdent leur style, leur surnom et leur forme du moment, retirés au sort dans la même dizaine. Les ceintures des autres pays ne gardent que leur dernier règne, et la gazette ses quarante dernières nouvelles.
- Un code abîmé ou incomplet est refusé, et rien n'est remplacé sans montrer les deux carrières et demander.
- Le temps passé entre les deux appareils compte comme une absence.

- Le fichier est un simple texte qui contient le code, avec son numéro de format. Les versions suivantes doivent toujours lire les anciens : `tests/saves/` en garde de chaque version publiée.
- Avant de remplacer : nom, génération et temps de jeu des deux carrières. Avant la 1.5.2, le jeu ne chronométrait pas toute la lignée : il dit alors « au moins ».

github.io est la bêta : une clé, donnée par Menather, ouvre les nouveautés avant leur sortie sur itch.io. Sans
clé, la page renvoie vers itch.io et rend au joueur la carrière qu'il avait commencée là, en fichier ou en code.

## Affiche à partager

Après chaque ceinture gagnée ou gardée, une affiche du champion en 1080 × 1350 : le boxeur avec ses marques, son titre, sa victime, son bilan et l'adresse du jeu. Chaque champion de la lignée a la sienne dans l'onglet Trophées. Téléphone : menu de partage si le navigateur l'accepte, sinon enregistrer. Ordinateur : dossier Images.

## Prestige

Demandé par le directeur créatif : chaque retraite peut ajouter +10 % à chaque stat du boxeur suivant, sans limite de nombre. Depuis la 1.3.1, ce bonus se mérite : il récompense les vraies carrières, pas dix retraites passées à travailler.

| Palier | Meilleur résultat de la carrière |
| --- | --- |
| 1 | Top 10 de son pays (la première moitié du classement dans un pays de moins de 20 boxeurs) |
| 2 | Champion de son pays |
| 3 | Top 10 de son continent |
| 4 | Champion de son continent |
| 5 | Top 10 mondial |
| 6 | Champion du monde |

- Palier jamais atteint par la lignée : +10 %. Record égalé : +5 %. Moins bien, ou aucun palier : rien. Champion du monde : toujours +10 %.
- Un palier se valide en gagnant un combat classé ou un titre, jamais en travaillant ni à la kermesse. Les places se comptent parmi ceux qui se disputent la ceinture.
- Les bonus gagnés avant la 1.3.1 restent acquis.
- Le bonus multiplie tout ce que donne le matériel : départ, plafonds et rythme. Avec tous les bonus, les stats valent au dernier matériel 76, puis 86, 94, 101, 109 et 117 : il ne se perd jamais au plafond, et dépasse 100 au quatrième boxeur.
- Une carrière qui lègue un bonus lègue aussi de l'expérience d'entraîneur : jusqu'à 2 points de plafond de plus, un apprentissage plus rapide, un peu de popularité, d'argent et de matériel. Sans bonus, rien de tout cela.
- Il se lit dans le bandeau, à côté de chaque stat, à la création et à la retraite. Le bouton « Raccrocher les gants » annonce ce que recevra l'élève et ce qu'il manque pour léguer davantage ; l'onglet Lignée le dit dès le premier jour.
- Pas de raccourci : il faut une vraie carrière, la retraite n'ouvre qu'à 34 ans.
- Chaque génération va plus vite : entraînement, récupération et travail prennent moins de temps réel (×1,45, ×1,9, ×2,35...), bonus mérité ou non. Le calendrier, lui, ne change pas.
- L'ancienne remise sur le matériel a disparu : avec le prestige, le deuxième boxeur gagnait tout sans effort.

## Mesures du monde

Monde de 4 000 boxeurs, 50 ans (`tools/sim_world.gd`, graine 1) :

| Mesure | Valeur |
| --- | --- |
| Niveau médian du champion du monde | 98,2 |
| Temps passé avec un champion à 95+ | 100 % |
| Niveau médian des champions continentaux | 87,7 |
| Niveau médian des champions nationaux | 78,1 |
| Âge médian du champion du monde | 28,8 ans |
| Règne mondial médian | 1,3 an |
| Record de défenses | 17 |
| Pays ayant eu un champion du monde | 23 |

Combien de boxeurs le jeu supporte, mesuré dans Chromium sur l'export web. Un combat fait passer 7 semaines ou plus d'un coup :

| Boxeurs | Une semaine | Un combat (7 semaines) | Sauvegarde |
| --- | --- | --- | --- |
| 1 000 | 3 ms | 0,02 s | 0,4 Mo |
| 4 000 | 14 ms | 0,10 s | 1,2 Mo |
| 8 000 | 30 ms | 0,21 s | 2,2 Mo |
| 12 000 | 42 ms | 0,29 s | 3,3 Mo |

Au-delà de 8 000, l'accroc à chaque combat se verrait, et deux fois plus tôt sur une machine lente. D'où 4 000.

## Difficulté : un titre par génération

Demandé par le directeur créatif le 23 décembre 2026. Cela remplace le titre mondial possible en première carrière.

| Boxeur | Pays | Continent | Monde |
| --- | --- | --- | --- |
| 1er | un peu dur | hors d'atteinte | hors d'atteinte |
| 2e | facile à prendre, roulette russe à garder | quasi impossible | hors d'atteinte |
| 3e | très facile | à portée, roulette russe à prendre et garder | quasi impossible |
| 4e | acquis | très facile | à portée, roulette russe |
| 5e | acquis | acquis | facile |
| 6e | acquis | acquis | très très facile à garder |

Trois réglages le font : le dernier matériel mène à 76 (78 avec un entraîneur d'expérience), le prestige ajoute jusqu'à 10 %, et les champions restent vers 78, 88 et 98.

Mesures de la version 1.3.1 (`tools/sim_careers.gd`, lignées de six boxeurs). « Bon joueur » réunit `equilibre` et `expert`, 6 carrières par ligne ; « moyen » choisit ses combats au flair, 2 carrières. Carrières ayant gagné le titre au moins une fois :

| Boxeur | Pays, bon | Pays, moyen | Continent, bon | Continent, moyen | Monde, bon | Monde, moyen |
| --- | --- | --- | --- | --- | --- | --- |
| 1er | 3 sur 6 | 1 sur 2 | 0 | 0 | 0 | 0 |
| 2e | 6 | 1 | 0 | 0 | 0 | 0 |
| 3e | 6 | 2 | 6 | 1 | 1 | 0 |
| 4e | 6 | 2 | 6 | 2 | 6 | 1 |
| 5e | 6 | 2 | 6 | 2 | 6 | 2 |
| 6e | 6 | 2 | 6 | 2 | 6 | 2 |

Championnats et défenses réellement disputés par le bon joueur, part gagnée. La ceinture visée par chaque génération est en gras :

| Boxeur | Pays : prendre, garder | Continent : prendre, garder | Monde : prendre, garder |
| --- | --- | --- | --- |
| 1er | **11 %, 50 %** | - | - |
| 2e | **36 %, 95 %** | 0 sur 4 | - |
| 3e | 44 %, 96 % | **61 %, 88 %** | 1 sur 1, 0 sur 1 |
| 4e | 48 %, 99 % | 77 %, 92 % | **60 %, 79 %** |
| 5e | 58 %, 100 % | 86 %, 94 % | **52 %, 94 %** |
| 6e | 67 %, 100 % | 92 %, 98 % | **78 %, 95 %** |

« Prendre » compte les essais tentés trop tôt, encore mal équipé.

Durée réelle d'une carrière : 13,7 h, puis 9,3, 7,2, 5,9, 5 et 4,5 h. Le premier titre mondial tombe vers 35 h (34,4 à 35,2 h au quatrième boxeur, une fois 29 h au troisième) ; le règne solide commence vers 40 h, au cinquième.

Une lignée de dix boxeurs qui ne fait que travailler (`strategie=usine`) : aucun palier, +0 % au bout de dix retraites.

Première carrière selon la façon de jouer, 2 carrières pour les trois premiers (1.3.1), 2 pour le « moyen » et 36 pour `equilibre` (1.3.0 ; en 1.3.1, `equilibre` gagne 12 titres sur 20) :

| Joueur automatique | Combats | Missions | Niveau de pointe | Titre national |
| --- | --- | --- | --- | --- |
| Farm (combats sûrs) | 125 | 0 | 69 | 0 sur 2 |
| Risque | 109 | 0 | 71 | 0 sur 2 |
| Travail jusqu'à 26 ans, puis équilibre | 60 | 48 | 64 | 0 sur 2 |
| Moyen (au flair) | 93 | 23 | 74 | 0 sur 2 |
| Équilibre | 107 | 3 | 74 | 20 sur 36 |

Les quatre styles en 1.3.0, 9 premières carrières chacun, joueur `equilibre` :

| Style | Matériel complet à | Niveau de pointe | Titre national |
| --- | --- | --- | --- |
| Cogneur | 32,7 ans | 73,7 | 6 sur 9 |
| Fonceur | 31,8 ans | 74,8 | 5 sur 9 |
| Styliste | 30,7 ans | 74,8 | 6 sur 9 |
| Contreur | 33 ans | 73,8 | 3 sur 9 |

Mêmes niveaux pour tous ; l'écart de titres du contreur reste dans le hasard de 9 carrières.

Aucune voie unique ne suffit : il faut mêler travail, combats risqués et montée au classement.

## Provoquer un boxeur

Demandé par le directeur créatif pour la 1.6. Dans l'onglet Classement, toucher un boxeur ouvre son panneau : ses chances d'accepter et celles de le battre s'affichent avant de se décider. Tout est dans `data/callouts.json`.

- La popularité aide toujours ; un écart de popularité pèse de plus en plus lourd. L'écart de niveau joue dans les deux sens : trop faible, 0 % ; trop fort, « j'ai piscine ».
- Une provocation toutes les 10 semaines de jeu, acceptée ou non. Aucune limite de places au classement.
- Les champions du pays, du continent et du monde remettent leur ceinture en jeu, sans rang exigé, mais seulement face à un boxeur de leur niveau.
- Un combat accepté attend 20 semaines dans l'onglet Combats. L'auto ne provoque jamais, mais honore un combat obtenu qui passe sa barre.
- Un refus a toujours sa réplique, selon la raison : trop faible, trop fort, trop peu connu, champion, ou sans raison.

Mesures (`sim_careers` avec `provoque`, lignées de quatre). Le joueur automatique provoque dès que possible et connaît les chances de tous les boxeurs, mieux que n'importe quel joueur. Carrières ayant gagné le titre, joueurs `equilibre`, `expert` et `moyen` réunis :

| Boxeur | Pays | Continent | Monde |
| --- | --- | --- | --- |
| 1er | 3 sur 8 | 0 | 0 |
| 2e | 8 | 4 | 0 |
| 3e | 8 | 6 | 0 |
| 4e | 8 | 8 | 7 |

L'échelle tient ; seul le titre continental du deuxième boxeur, presque impossible sans provoquer, devient jouable. Avec les premiers réglages (0,9 au lieu de 0,6, ceinture à 0,5), le titre mondial tombait dès la troisième génération dans 4 lignées sur 9.

## Pas maintenant

Catégories de poids, multijoueur, 3D, gestion de salle.

## Outils de test

Cachés aux joueurs depuis la version 1.0.0. Le directeur créatif les garde dans l'atelier, la page `atelier/` du site, qui partage ses parties avec la page normale. Ils comprennent la vitesse d'entraînement, le bouton « +10 000 € » et le bouton « Stats » du classement (stats du moment, fourchette et courbe des niveaux), et les cinq scènes de « Revoir l'introduction ».
