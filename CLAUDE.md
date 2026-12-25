# Conventions

Godot 4.8, GDScript typé, rendu Compatibility. Textes en français et en anglais, commentaires en français, code en anglais.

- `scenes/` scènes, `scripts/` code, `tests/` tests headless, `tools/` outils hors jeu.
- Le jeu s'appelle One Round at a Time. Le dépôt, l'adresse web et le dossier de sauvegarde gardent l'ancien nom : ne jamais toucher à `custom_user_dir_name` dans `project.godot`, sinon les parties sont perdues.
- Augmenter `config/version` dans `project.godot` à chaque publication : l'accueil l'affiche, pour savoir quelle version tourne.
- `build/` et les `.exe` ne vont jamais dans Git.
- L'export web reste sans threads : GitHub Pages n'envoie pas les en-têtes COOP/COEP.
- Commiter les fichiers `.uid` générés par Godot.

- `data/*.json` porte tout l'équilibrage et les textes de contenu : aucune valeur de jeu dans le code.
- `scripts/sim/` ne connaît pas l'interface. L'interface et le joueur automatique n'agissent que par les fonctions publiques de `Career`.
- Deux horloges dans `Career` : `live()` en temps réel (entraînement, récupération), le calendrier seulement dans `fight()` et `work()`.
- Toucher aux prix, aux bourses ou à la paie (`career.work`, `data/work.json`) impose de comparer les stratégies `farm`, `equilibre`, `risque` et `travail` : aucune ne doit dominer. La paie reste entre un combat facile et un combat à moins de 50 %, sans dépasser le `max` du grade (5 000 € au dernier). Un titre par génération (tableau de GDD.md) : le vérifier avec `lignee=6` en `moyen`, `equilibre` et `expert`, en lisant `odds` (chances de prendre, de garder) et `bouts`. Réglages : dernier `cap` de `equipment.json`, `gear_cost` (`base`, et `growth` par niveau acheté), `titles.top_band` et `titles.contender_rank`.
- `stat_bands` : le troisième champ (`nation`, `continent`) répartit la fourchette à égalité entre pays ou continents. `titles.top_band` : fourchette au-delà de laquelle un boxeur du monde ne dispute plus ce titre. Toujours passer par `World.title_rank` et `title_cut` pour savoir qui est prétendant.
- Pays (`data/countries.json`) : ajouter seulement à la fin, les sauvegardes les rangent par numéro. Un pays demande aussi un drapeau (`flags.json`), des noms (`names`) et une monnaie (`currency`). Agrandir `world.population` ou la liste agrandit les parties en cours (`World._grow`), sans toucher aux anciens.
- Langues : le français s'écrit dans le code et dans `data/*.json`, l'anglais dans `data/en/` (`Lang`, `scripts/sim/lang.gd`). Un texte du code passe par `Lang.t("français")`, et sa traduction va dans `data/en/ui.json`. Un texte de `data/x.json` a la sienne au même endroit de `data/en/x.json` : mêmes listes, même ordre, mêmes `{mots}`. `test_langues`, `test_langue_des_parties` et `test_ecrans_anglais` repèrent un oubli ou un texte trop long. Un pays ou un conseil ajouté l'est dans les deux langues.
- Une partie ne garde jamais une phrase seule : elle garde de quoi la récrire (`pick` et `words` pour la gazette, `words` pour le carnet, `effects` pour les cartes), et `Career.retell()` la récrit. Corriger une phrase française de `news.json` ou `life.json` empêche de traduire celles des parties d'avant la 1.1.0.
- `-- --lang=en` ou `--lang=fr` impose la langue à tous les outils ci-dessous. Un outil lit ses arguments par `Lang.args()`, jamais `OS.get_cmdline_user_args()`. Sans ce choix, ici, les captures sont en anglais.
- Argent : tout se compte en euros. À l'écran, toujours `career.cash(euros)` (ou `Money.text`), jamais un symbole écrit en dur. Dès 100 000, `Money` abrège en K, M, Md, T, à trois chiffres utiles (B au lieu de Md en anglais, et le symbole devant). Une ligne à côté d'un montant se rétrécit (`Poster.fit`), elle ne se coupe pas.
- `World.tick` parcourt 4 000 boxeurs : pas de `filter` ni de lambda sur `boxers` là-dedans, tenir des comptes (`_crowd`, `_peers`, `Boxer.rank`). Viser moins de 20 ms par semaine.
- `career.offer_pool` : taille de classement pour laquelle `offer_places` est réglé. Plus long, les écarts s'élargissent ; plus court au pays, des voisins complètent.
- `heritage.tempo_per_prestige` accélère le temps réel (entraînement, récupération, travail), jamais le calendrier.
- Changer `fight_engine` dans `balance.json` impose de relancer `tools/calibrate.gd` et de recopier ses poids dans `fight_formula`.
- Le web n'a pas de polices système : dans le texte courant, seulement les caractères d'Open Sans. `★` n'existe que dans la police d'affiche.
- Tout dessin passe par `Press` (`scripts/ui/press.gd`) et les quatre encres de `Poster`, les mêmes partout (`data/palette.json`) : jaune, orange, rouge et brun, jamais de couleur froide ni de palette par palier. Exceptions : les drapeaux (`FlagArt`, `data/flags.json`), en vraies couleurs, un par pays, et les couleurs du héros (`data/looks.json`), chaudes elles aussi. `Press.dots(couleur, densité)` donne une trame ; le nœud doit porter `Press.material()`.
- Le décor fixe se dessine une fois, les acteurs sur un calque à part : ils sont coûteux à redessiner.
- Entraînements : une classe par stat dans `scripts/ui/training/`, outils et lieux partagés dans `scene.gd`. Enseignes et répliques dans `signs` de `data/equipment.json`.
- Entraîneur dans le coin : `CornerScene` (`corner_scene.gd`), sur un calque à part, sans aucun effet sur le jeu. Sa place par stat et par palier est dans `PLACES` ; un décor ou un entraînement changé se vérifie avec `tools/shots_corner.gd` et `shots_training.gd`. Répliques et durées dans `data/coach.json`. Son apparence et sa voix viennent de `StoryScreen.coach_of(career)`.
- Combat en deux temps : `Career.enter(offer)` calcule, `order(consigne, instant)` rejoue la suite avec la même graine, `settle()` applique tout, à la fin. Entre les deux, `bout` est sauvegardé (fermer le jeu ne l'annule pas) et rien ne doit toucher aux stats : le temps réel passe par `miss()`. Avant `settle()`, ne pas annoncer `result.winner`, qui peut encore changer.
- Consignes : `fight_engine.orders` de `balance.json`. `normal` reste neutre (0 et 1), donc sans `calibrate.gd`. Y toucher impose de relancer `tools/sim_orders.gd` (moins de 5 points d'écart de victoires) et `sim_careers` avec `consigne=careful`, `knockout` et `malin`.
- Bord du ring : `RingCorners` (les deux entraîneurs, à côté du ring au sol, jamais dessus ; `FightView.ring_half` donne la largeur du tapis) et `Booth` (les commentateurs), textes et durées dans `data/ringside.json`. Aucun effet sur le combat. Dans `air`, chaque paire est une phrase et sa réplique ; le premier défend `{nom}`, `{toi}` est l'autre commentateur. À vérifier avec `tools/shots_ring.gd`.
- Vieille salle : `RoomScene` tient les murs et la fuite, partagés entre `StoryScene` (dialogues) et `GymScene` (stat `salle` de `TrainingView`, après un combat). Ce qui change avec la lignée se lit sur `v.kin` (les anciens) et `v.belts`.
- Chaque écran a une fonction `picture()` : la zone où l'impression est usée. Pas de texte à lire dedans, sauf en lettres d'affiche de 25 px ou plus.
- La popularité (`Boxer.reputation`, 0 à 100) s'affiche par niveaux nommés (`reputation.levels` de `balance.json`), jamais en chiffre, et se lit dans la salle (`FightView.attendance`). Les bourses et la paie ne dépendent que d'elle et du risque, jamais du niveau du joueur. Les blessures passent par `look.wounds` (`face`, `body`, de 0 à 1).
- Les boxeurs du monde ne progressent ni ne déclinent : les six stats restent dans une dizaine (`Boxer.low` à `Boxer.caps`), tirée de la courbe `stat_bands`. Un retraité est remplacé dans la même dizaine. Changer `stat_bands` redistribue les sauvegardes au chargement (`World._redeal_bands`). Toucher à `stat_bands` ou `drift_*` impose de relancer `sim_world` (champion médian à 95+) et `sim_careers` en `expert` et `equilibre`.
- Invités : une ligne dans `guests` de `data/names.json` suffit, ils entrent aussi dans les sauvegardes existantes (`World.welcome_guests`). Un nom, jamais un avantage. Ils sont présents en permanence, garanti par `test_invites`.
- Affiches (`Career.refresh_offers`) : niveau égal, difficile et accessible (`offer_roles`, en chances), classement égal, puis rival ou voisin (`offer_places`). Sans l'accessible, l'auto à 60 % reste bloqué en première carrière (`stuck` de `sim_careers` avec `auto=60`). Y toucher impose les mêmes simulations que les prix. `met[id].former` marque un ancien rival (`quit` de `rivals.json`) : `rivals()` ne le rend plus, `former_rivals()` si.
- Style de départ : `style_training_factor`, `style_gear_discount` et `style_start_bonus` ; `Career.favored` dit quelles stats. Comparer les quatre avec `sim_careers` et `style=0` à `3`.
- Outils de test : visibles seulement si `Data.workshop`, jamais dans la version des joueurs. L'atelier les ouvre : page `atelier/` du web (même adresse, donc mêmes parties), `-- --atelier` pour le `.exe` et `godot`. `test.enabled` de `balance.json` reste à `false`.
- Prestige : `Career.prestige()` compte la lignée, `lineage_bonus()` additionne ce que chaque ancien a légué (`entry.bonus` ; absent avant la 1.3.1 : bonus entier). Règles dans `heritage.merit` ; `best_merit` ne monte que dans `fight()`, sur une victoire classée, jamais ailleurs. Sans bonus, pas de points d'entraîneur non plus. `player.stats` et `stat_cap` contiennent déjà le bonus et dépassent 100 dès le quatrième boxeur ; `gear_cap` et les prix, non. `heritage.cap_max` relève le plafond des élèves sans toucher au premier boxeur. Toucher à `heritage` impose de relancer `sim_careers` avec `lignee=6` en `moyen` et `expert`, et `lignee=10 strategie=usine`, qui doit rester à +0 %.
- Public : `Spectator` dessine une personne, `FightView` remplit les gradins. Un calque de centaines de formes se dessine entre `Press.gather()` et `Press.release(ci)`, en un seul envoi : seulement `Press.fill`, `flat`, `outline`, `shade` et `box` entre les deux, jamais `draw_*`.
- Écrans créés par code : `set_anchors_and_offsets_preset`, jamais `set_anchors_preset` seul (taille nulle).
- Rivaux : le bilan est dans `Career.met`, les seuils et les répliques dans `data/rivals.json`. `World.followed` ne sert qu'à la gazette.
- Gazette : `World.report(genre, a, b, mots)`, phrases dans `data/news.json`. Elle ne touche jamais au hasard du monde (`world.rng`).
- Événements, étapes et trophées : `data/life.json`, règles dans `scripts/sim/life.gd`. Une condition (`when`) compare un fait de `Life.facts` à un minimum. Aucun choix demandé au joueur. Les `money` doivent s'annuler à peu près (contrôlé par les tests). Un nouveau `art` ou `shape` se dessine dans `scripts/ui/prop_art.gd`.
- La lignée est la liste des `entry` de `Career.retire()`. Les plus anciennes n'ont pas tous les champs : les lire par `TrophyTab.family` ou `Life.tally`.
- Les longues listes (`RankingList`, `ReignList`) sont dessinées, et seulement les lignes visibles : jamais un nœud par boxeur.
- Mode auto : règles dans `scripts/sim/auto_mode.gd`, nombres dans `auto` de `balance.json`. Version simple jusqu'à `full_from_prestige`, complète ensuite. Il compte en vraies secondes (jamais multipliées par la vitesse de test) et ne tourne qu'au camp, sans panneau ouvert. Y toucher impose de relancer `sim_careers` avec `lignee=6 auto=60`, avec et sans `presse`.
- Dialogues d'arrivée : répliques et gestes (`act`) dans `data/story.json`, textes du directeur créatif, à ne pas réécrire. `StoryScreen` tient les bulles, `StoryScene` dessine la salle et les gestes. Un nouveau geste s'ajoute aussi à `test_histoire`. `Career.arrival` dit que le dialogue reste à voir : il passe avant le camp, donc avant l'annonce du mode auto.
- Couleurs du héros : `look.tone` (peau), `tint` (cheveux), `color` (short et gants), numéros des listes `skins`, `tints`, `colors` de `data/looks.json`. Ajouter seulement à la fin : les sauvegardes gardent le numéro, et un champ absent donne l'apparence d'origine. Le troisième champ de `colors` est le short de l'adversaire (0 rouge, 1 crème). `look.skin` à 1 marque un adversaire, `look.mirror` un reflet.
- Tenue de ville d'un boxeur : `look.outfit` (`Figure._cloth`).
- Panneaux par-dessus un écran : hériter de `Modal` et passer par `main._open`.
- Son : tout passe par `Sound` (`scripts/ui/sound.gd`), avec niveaux, cadences et playlists dans `data/sounds.json`. `Sound.play("id")` de partout ; `Ear` sonorise achats, paie, promotions et choisit la musique de l'écran ; les boutons cliquent seuls. Changer la vitesse d'une animation d'entraînement impose de recaler son `rate` dans `sounds.json`. Chaque son a un `gap` : à ×300, rien ne doit crépiter.
- Les fichiers de `assets/audio/` sont générés par `tools/make_audio.py`, jamais retouchés à la main. Pas d'effet de bus (réverbération, limiteur) : l'export web les ignore, donc `check_audio` doit rester sous -1 dB, volumes à fond.
- Écran de chargement : `web/shell.html`, `assets/splash/boot.png` (démarrage du `.exe`) et `icon.png` sont fabriqués par `tools/make_splash.gd`, jamais retouchés à la main. Le relancer après un changement de `web/shell.template.html`, `data/tips.json` ou `data/palette.json`. Un conseil doit être vrai dans la version en ligne : relire `tips.json` quand une règle change. Le jeu lève l'affiche par `gameReady` (`main._lift_curtain`).

- Téléphone : `Phone` (`scripts/ui/phone.gd`) choisit la mise en page (`Phone.on`, `Phone.tall`), `main` refait l'écran quand elle change ; un écran qui ne peut pas être refait en cours de route a une fonction `adapt()`. Une valeur qui dépend du téléphone s'écrit `Phone.pick(pc, debout, couché)`. Un dessin réglé pour PC se réduit par `Phone.shrink`, une liste se crée par `Phone.list`. Le PC ne doit pas bouger. Tout nouvel écran ou bouton passe par `test_telephone` (rien ne dépasse, boutons assez grands) et `tools/shots_phone.gd`.
- Saisie de texte : un champ du jeu n'ouvre pas le clavier d'un téléphone. Sur le web, `TouchName` (`scripts/ui/touch_name.gd`) passe par un champ de la page (`nameField`, `web/shell.template.html`), ouvert pendant le toucher même (exigé par iPhone). Jamais `prompt()` : interdit dans le cadre d'itch.io.
- Code de sauvegarde : `SaveCode` (`scripts/sim/save_code.gd`) part de `Career.to_dict()`, donc un champ ajouté à la carrière ou à la lignée voyage seul. Un champ ajouté à `Boxer.to_array()` ou à `World.to_dict()` se vérifie avec `test_code`. Rester sous 65 000 lettres (limite de WhatsApp). Changer ce qu'écrit `_pack_world` impose d'augmenter `FORMAT` et de continuer à lire l'ancien : des joueurs gardent leur code.
- Copier, coller et partager sur le web passent par la fiche de la page (`PageSheet`, `pageSheet` dans `web/shell.template.html`), jamais par `DisplayServer.clipboard_*` : le cadre d'itch.io peut le refuser.
- Conférence de presse : `PressConference` prend la place de `VersusCard` (même interface) quand `Career.draws_press` le dit ; elle est jouée avant la fin du combat, donc sans lire qui gagne. Seuil des rivaux, durées et répliques dans `data/press.json`, dessin dans `PressScene`.
- Mot de Rocco : `WordPanel`, une fois par appareil, noté hors de la sauvegarde. Une adresse s'ouvre par `PageSheet.visit`, jamais `OS.shell_open` seul.
- Nouveautés : chaque publication a son mot de Rocco, en tête de `data/whatsnew.json` et de `data/en/whatsnew.json`, avec le numéro de `config/version` (vérifié par `test_nouveautes`). Une à trois nouveautés que le joueur verra, dans la voix de Rocco, une phrase ou deux chacune ; une correction seule se dit en une ligne. Ne jamais retirer ni renuméroter une entrée publiée. `WhatsNew` l'affiche sur l'accueil, une fois par version et par appareil, à qui a déjà une partie.
- Ne rien écrire dans `user://` au démarrage : sur le web, l'écriture suivante attend alors plusieurs secondes, et un rechargement la perd.
- Affiche de champion : `TitlePoster`, imprimée hors de l'écran par `print_out`, montrée par `main.share`.
- Retour d'absence : `main._catch_up` mesure, `AwayPanel` raconte à partir de `time.report_after_seconds`.

## Commandes

```sh
godot --headless --path . --import                                   # une fois après un clone
godot --headless --path . --script res://tests/run_tests.gd          # tests ; ajouter -- filtre pour un groupe
godot --headless --path . --script res://tools/sim_world.gd -- 50 1    # monde : années, graine
godot --headless --path . --script res://tools/sim_careers.gd -- mondes=2 graine=1 lignee=2 strategie=farm   # joueur automatique ; aussi equilibre, risque, travail, usine, moyen, expert, presse, et auto=60 (mode auto dès la première carrière)
godot --headless --path . --script res://tools/sim_orders.gd -- 1500 # ce que change chaque consigne du coin, selon l'écart de niveau
sh tools/release.sh                                                  # tout ce qui se publie : build/web (gh-pages), build/itch.zip, et deux zips Windows (joueurs, atelier)
node tools/check_web.js build/web build/web.png                      # essai de l'export dans Chromium, atelier et page des joueurs
node tools/check_phone.js build/web build/tel                        # l'export au doigt, dans un cadre comme sur itch.io : Android et iPhone simulés, debout et couchés
node tools/check_share.js build/web build/shots                      # code copié d'un navigateur à l'autre, affiche enregistrée ; lancer shots_share.gd avant
python3 tools/make_audio.py combat cloche                            # refaire des sons (sans nom : tous, une minute)
godot --headless --path . --script res://tools/check_audio.gd -- build/audio stars   # mesure du son ; aussi titre, camp, camp300, travail300, combat
```

Écran de chargement : `xvfb-run -a godot --path . --script res://tools/make_splash.gd` le fabrique ; après un export web, `node tools/check_loading.js build/web build/shots` l'essaie sur réseau lent, en trois formats.
Entraînements en planches (rapide) : `xvfb-run -a godot --path . --script res://tools/shots_training.gd -- build/shots [stat] [palier]`
Blessures et salles seules (rapide) : `xvfb-run -a godot --path . --script res://tools/shots_fight.gd -- build/shots`
Bord du ring et consignes, PC et téléphone (rapide) : `xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_ring.gd -- build/shots [forme]`
Entraîneur et vieille salle, par génération et par humeur (rapide) : `xvfb-run -a godot --path . --script res://tools/shots_corner.gd -- build/shots`
Bilan au retour, code et affiches, PC et téléphone (rapide) : `xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_share.gd -- build/shots --lang=fr`
Classements, titres et rivaux : `xvfb-run -a godot --path . --script res://tools/shots_titles.gd -- build/shots`
Gazette, événements, trophées et lignée : `xvfb-run -a godot --path . --script res://tools/shots_life.gd -- build/shots`
Conférence de presse, mot de Rocco et nouveautés, PC et téléphone (rapide) : `xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_press.gd -- build/shots --lang=fr`
Bonus de retraite selon le palier (rapide) : `xvfb-run -a godot --path . --script res://tools/shots_merit.gd -- build/shots [debout ou petit]`
Mode auto et ses annonces : `xvfb-run -a godot --path . --script res://tools/shots_auto.gd -- build/shots`
Dialogues d'arrivée, une image par réplique : `xvfb-run -a godot --path . --script res://tools/shots_story.gd -- build/shots [scène]`
Fêtes de titre et drapeaux (rapide) : `xvfb-run -a godot --path . --script res://tools/shots_podium.gd -- build/shots`
Couleurs du boxeur, seul, blessé, à l'entraînement, à la création (rapide) : `xvfb-run -a godot --path . --script res://tools/shots_looks.gd -- build/shots`
Téléphone, tous les écrans en quatre tailles (`debout`, `petit`, `couche`, `bas`) : `xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_phone.gd -- build/shots [taille]`
Page itch.io, images (rapide) puis captures publiques en 1920 × 1080 (trois minutes, sans outils de test ni invités) : `xvfb-run -a godot --path . --script res://tools/make_itch.gd -- build/itch` et `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 --script res://tools/shots_itch.gd -- build/itch 4 --lang=en` (graine, puis langue)
Captures de tous les écrans : `xvfb-run -a godot --path . --script res://tools/shots.gd -- build/shots`
