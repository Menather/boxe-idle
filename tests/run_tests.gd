extends SceneTree
## Tests headless : godot --headless --path . --script res://tests/run_tests.gd [-- filtre]
## Le filtre ne garde que les groupes dont le nom le contient.

var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	# Les tests lisent les textes français, sauf ceux de test_langues et test_ecrans_anglais.
	Lang.path = "user://tests.langue"
	Lang.use("fr")
	SaveGame.path = "user://tests.save"
	Sound.path = "user://tests.cfg"
	WordPanel.path = "user://tests.mot"
	BackupWord.note = "user://tests.rappel"
	if SaveGame.has_erased():
		DirAccess.remove_absolute(SaveGame.erased_path())
	WhatsNew.path = "user://tests.nouveautes"
	# Les nouveautés, déjà lues : elles viendraient par-dessus l'accueil, sauf dans test_nouveautes.
	WhatsNew.mark()
	_run()


func _run() -> void:
	var filter: String = Lang.args()[0] if Lang.args().size() > 0 else ""
	for method in get_method_list():
		if method.name.begins_with("test_") and (filter == "" or method.name.contains(filter)):
			print(method.name.trim_prefix("test_"))
			await call(method.name)
	# Aucune vérification exécutée est un échec, pas un succès.
	if checks == 0:
		failures += 1
	print("TESTS %s (%d vérifications, %d échec(s))" % ["OK" if failures == 0 else "KO", checks, failures])
	quit(mini(failures, 1))


func _check(condition: bool, label: String) -> void:
	checks += 1
	print("  [%s] %s" % ["ok" if condition else "ÉCHEC", label])
	if not condition:
		failures += 1


func _world(world_seed: int, weeks: int = 0) -> World:
	var world: World = World.new()
	world.setup(world_seed)
	for i in weeks:
		world.tick()
	return world


func _identity(country: int = 0, style: int = 0) -> Dictionary:
	return {"first_name": "Jean", "last_name": "Essai", "country": country, "style": style,
		"look": {"hair": 1, "face": 0, "shorts": 0, "color": 0}}


## La page web est fabriquée à l'avance : elle doit porter les conseils du moment.
func test_chargement() -> void:
	var tips: Array = Data.read("tips", "fr") + Data.read("tips", "en")
	_check(tips.size() >= 40, "au moins vingt conseils par langue")
	var page: String = FileAccess.get_file_as_string("res://web/shell.html")
	# Entre deux marques @@NOM@@, le modèle doit se retrouver tel quel dans la page.
	var parts: PackedStringArray = FileAccess.get_file_as_string("res://web/shell.template.html").split("@@")
	var kept: bool = range(0, parts.size(), 2).all(func(i: int) -> bool: return page.contains(parts[i]))
	_check(kept and Lang.CODES.all(func(code: String) -> bool: return page.contains(JSON.stringify(Data.read("tips", code)))),
		"web/shell.html à jour, sinon relancer tools/make_splash.gd")
	var missing: Array = tips.filter(func(tip: String) -> bool:
		return Array(tip.split("")).any(func(c: String) -> bool: return not Poster.FONT.has_char(c.unicode_at(0))))
	_check(missing.is_empty(), "conseils lisibles dans la police d'affiche %s" % [missing])
	for key: String in ["application/boot_splash/image", "application/config/icon"]:
		_check(FileAccess.file_exists(ProjectSettings.get_setting(key)), "image présente : %s" % key)


func test_donnees() -> void:
	_check(Data.countries.size() == 193, "les 193 pays de l'ONU")
	for key: String in ["id", "name", "of"]:
		var seen: Dictionary = {}
		for country: Dictionary in Data.countries:
			seen[country[key]] = true
		_check(seen.size() == 193, "tous différents : %s" % key)
	_check(Data.countries.all(func(c: Dictionary) -> bool: return c.names.all(func(id: String) -> bool: return Data.names.pools.has(id)) and Data.currencies.has(c.currency)),
		"chaque pays a ses noms et sa monnaie")
	# Les parties en cours rangent pays et ceintures par numéro : on n'ajoute qu'à la fin.
	_check(Data.countries[0].id == "FRA" and Data.countries[13].id == "CAN" and Data.countries[26].id == "WSM", "l'ordre des premiers pays n'a pas bougé")
	for id: String in Data.stat_ids:
		_check(Data.equipment["items"][id].size() == Data.equipment.tiers.size(), "6 paliers de matériel pour %s" % id)
		for item: Dictionary in Data.equipment["items"][id]:
			_check(item.levels.size() == int(Data.equipment.levels_per_tier), "un nom par niveau : %s" % item.name)
	var forbidden: Array = Data.names.forbidden
	var clash: Array = []
	for pool: Dictionary in Data.names.pools.values():
		for last: String in pool.last:
			if last in forbidden:
				clash.append(last)
	_check(clash.is_empty(), "aucun nom de vrai boxeur ou de film %s" % [clash])
	_check(-1 not in Data.continent_of and -1 not in Data.style_beats, "renvois entre fichiers valides")
	var missing: String = ""
	for country: Dictionary in Data.countries:
		for c: String in country.name + Data.currencies[country.currency].sign:
			if not Poster.FONT.has_char(c.unicode_at(0)):
				missing += c
	for pool: Dictionary in Data.names.pools.values():
		for word: String in pool.first + pool.last + Data.names.guests.map(func(g: Dictionary) -> String: return g.first + g.last):
			for c: String in word:
				if not Poster.FONT.has_char(c.unicode_at(0)):
					missing += c
	_check(missing == "", "la police d'affiche couvre tous les noms %s" % missing)


func test_palette() -> void:
	var colors: Poster = Poster.palette()
	for color: Color in [colors.paper, colors.ink, colors.main, colors.second]:
		_check(color.h < 0.17, "encre chaude, entre rouge et jaune : %s" % color.to_html(false))


func test_apparence() -> void:
	var colors: Poster = Poster.palette()
	for list: String in ["skins", "tints", "colors"]:
		var all: Array = range(Poster.looks[list].size()).map(func(i: int) -> Color: return colors.dye(list, i))
		_check(all.size() >= 8 and all.all(func(c: Color) -> bool: return c.h < 0.17), "au moins huit couleurs, toutes chaudes : %s" % list)
	# Une partie d'avant le choix des couleurs garde son boxeur.
	var old: Dictionary = {"hair": 3, "face": 0, "shorts": 1, "color": 0}
	_check(Figure._ink("skin", old, colors) == colors.paper and Figure._ink("hair", old, colors) == colors.ink
		and Figure._ink("shorts", old, colors) == colors.main, "un ancien boxeur garde ses couleurs")
	var crest: Callable = func(look: Dictionary) -> String:
		return Figure.build(Vector2.ZERO, 1.0, 1.0, Figure.pose(""), look).parts.filter(func(q: Dictionary) -> bool: return q.id == "hair")[0].mat
	_check(crest.call(old) == "dye" and crest.call(old.merged({"tint": 5})) == "hair", "l'ancienne crête reste rouge, la nouvelle se teint")
	var gap: Callable = func(a: Color, b: Color) -> float: return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()
	for i in Poster.looks.skins.size():
		_check(gap.call(colors.dye("skins", i), colors.second) > 0.2, "peau distincte de l'adversaire : %s" % Poster.looks.skins[i][0])
	for i in Poster.looks.colors.size():
		var foe: Color = Figure._ink("shorts", {"skin": 1, "color": Poster.looks.colors[i][2]}, colors)
		_check(gap.call(colors.dye("colors", i), foe) > 0.4, "shorts opposés : %s" % Poster.looks.colors[i][0])
	var create: CreateScreen = CreateScreen.new()
	create.colors = colors
	root.add_child(create)
	await process_frame
	var peach: Array = create.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.tooltip_text == "Cuivre")
	peach[0].button_pressed = true
	peach[0].pressed.emit()
	_check(create.identity.look.tone == 5 and create._poster.look.tone == 5, "une pastille change le boxeur et son aperçu")
	var career: Career = Career.start(_world(3), {"first_name": "Jean", "last_name": "Essai", "country": 0, "style": 0, "look": create.identity.look}, 0.0, [])
	_check(Career.from_dict(career.to_dict()).look.tone == 5, "la sauvegarde garde les couleurs")
	_check(career.retire().entry.look.tone == 5, "la lignée aussi")
	create.free()


func test_dossier_de_sauvegarde() -> void:
	# Le jeu a changé de nom, pas le dossier des parties en cours.
	var key: String = "application/config/custom_user_dir_name"
	_check(ProjectSettings.get_setting(key) == "Godot/app_userdata/Boxe Idle", "dossier de sauvegarde inchangé sous Windows")
	# Le web et Linux distinguent les majuscules, et Godot y écrit son dossier en minuscules.
	_check(ProjectSettings.get_setting(key + ".web") == "godot/app_userdata/Boxe Idle", "inchangé sur le web")
	_check(OS.get_user_data_dir().ends_with("/godot/app_userdata/Boxe Idle"), "inchangé sous Linux")


func test_drapeaux() -> void:
	var missing: Array = Data.countries.filter(func(c: Dictionary) -> bool: return not FlagArt.book.flags.has(c.id))
	_check(missing.is_empty(), "un drapeau par pays")
	var broken: Array = []
	for country: Dictionary in Data.countries:
		for s: Array in FlagArt.shapes(country.id):
			if Geometry2D.triangulate_polygon(s[0]).is_empty():
				broken.append(country.id)
	_check(broken.is_empty(), "chaque forme s'imprime %s" % [broken])
	for scope: String in BeltArt.TIERS:
		var picture: Portrait = Portrait.create(Poster.palette(), {}, true)
		picture.celebrate(scope, "FRA")
		_check(picture.pose_name == ("flag" if scope == "nation" else "lift") and Figure.POSES.has(picture.pose_name), "une fête pour le titre : %s" % scope)
		picture.free()


func test_formule_rapide() -> void:
	# Les chances affichées doivent être celles du moteur détaillé.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var worst: float = 0.0
	for gap: float in [-8.0, -3.0, 0.0, 4.0, 10.0]:
		for holder in [-1, 0]:
			var expected: float = 0.0
			var wins: int = 0
			for n in 900:
				var a: Boxer = Boxer.new()
				var b: Boxer = Boxer.new()
				var base: float = rng.randf_range(15, 80)
				for i in Boxer.STAT_COUNT:
					a.stats[i] = base + gap + rng.randfn(0, 4)
					b.stats[i] = base + rng.randfn(0, 4)
				a.style = rng.randi() % 4
				b.style = rng.randi() % 4
				expected += FightFormula.win_chance(a, b, holder) / 900.0
				wins += int(FightEngine.simulate(a, b, 12 if holder == 0 else 6, rng, false, holder).winner == 0)
			worst = maxf(worst, absf(expected - wins / 900.0))
	_check(worst < 0.06, "écart maximal entre chances affichées et réelles : %.1f points" % (worst * 100))


func test_moteur_de_combat() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var a: Boxer = Boxer.new()
	var b: Boxer = Boxer.new()
	a.stats.fill(40)
	b.stats.fill(40)
	var total: float = 0.0
	var ordered: bool = true
	for n in 200:
		var r: FightEngine.Result = FightEngine.simulate(a, b, 6, rng)
		total += r.duration / 200.0
		for i in range(1, r.events.size()):
			ordered = ordered and r.events[i].t >= r.events[i - 1].t
		ordered = ordered and r.events[-1].t <= r.duration
	_check(total > 40 and total < 70, "durée moyenne d'environ une minute : %.0f s" % total)
	_check(ordered, "événements dans l'ordre et dans la durée")


func test_monde() -> void:
	var one: World = _world(11, 60)
	var two: World = _world(11, 60)
	_check(one.boxers.size() == int(Data.balance.world.population), "%d boxeurs" % one.boxers.size())
	_check(var_to_str(one.to_dict()) == var_to_str(two.to_dict()), "même graine, même monde")
	var copy: World = World.from_dict(bytes_to_var(var_to_bytes(one.to_dict())))
	for i in 30:
		one.tick()
		copy.tick()
	_check(var_to_str(one.to_dict()) == var_to_str(copy.to_dict()), "un monde rechargé continue à l'identique")
	var sound: bool = true
	for i in one.belts.size():
		var holder: int = one.belts[i].holder
		sound = sound and (holder < 0 or (one.by_id.has(holder) and one.by_id[holder].belt == i))
	_check(sound, "chaque ceinture et son tenant sont d'accord")


func _guests_in(world: World) -> Array:
	return Data.names.guests.map(func(g: Dictionary) -> int:
		return world.boxers.filter(func(b: Boxer) -> bool:
			return b.full_name() == "%s %s" % [g.first, g.last] and Data.countries[b.country].id == g.country).size())


## Demandé par le directeur créatif : les noms les plus portés de chaque pays, sans toujours revoir les mêmes.
func test_noms() -> void:
	var twice: Array = []
	var short: Array = []
	for id: String in Data.names.pools:
		for list: Array in [Data.names.pools[id].first, Data.names.pools[id].last]:
			for word: String in list:
				if list.count(word) > 1 or word != word.strip_edges() or word.length() > 14:
					twice.append(word)
	for i in Data.countries.size():
		var lasts: int = 0
		for id: String in Data.countries[i].names:
			lasts += Data.names.pools[id].last.size()
		if lasts < 35:
			short.append(Data.countries[i].id)
	_check(twice.is_empty(), "aucun nom en double ou trop long dans une liste %s" % [twice])
	_check(short.is_empty(), "au moins 35 noms par pays %s" % [short])
	var world: World = _world(31)
	var full: Dictionary = {}
	var mixed: Array = []
	var foreign: Array = []
	var most: Dictionary = {}
	for b in world.boxers:
		full["%s %d" % [b.full_name(), b.country]] = true
		most[[b.last_name, b.country]] = most.get([b.last_name, b.country], 0) + 1
		var pools: Array = Data.countries[b.country].names.map(func(id: String) -> Dictionary: return Data.names.pools[id])
		if Data.names.guests.any(func(g: Dictionary) -> bool: return world._is_guest(b, g)):
			continue
		if not pools.any(func(p: Dictionary) -> bool: return b.last_name in p.last):
			foreign.append(b.full_name())
		elif not pools.any(func(p: Dictionary) -> bool: return b.first_name in p.first and b.last_name in p.last):
			mixed.append(b.full_name())
	_check(foreign.is_empty() and mixed.is_empty(), "chacun porte un nom de son pays, d'une seule langue %s %s" % [foreign, mixed])
	_check(full.size() == world.boxers.size(), "4 000 boxeurs, aucun homonyme dans un pays")
	_check(most.values().max() <= 2, "un nom de famille sert deux fois au plus par pays (%d)" % most.values().max())
	for week in 520:
		world.tick()
	var kept: Array[Dictionary] = world._worn.duplicate(true)
	world._recount()
	_check(range(kept.size()).all(func(i: int) -> bool: return kept[i].recursive_equal(world._worn[i], 1)), "le compte des noms portés reste juste en dix ans")


## Une partie d'avant la 1.5.1 : personne ne change de nom, et ses anciens noms tiennent dans un code.
func test_majuscules() -> void:
	for pair: Array in [["jean dupont", "Jean Dupont"], ["JEAN DUPONT", "Jean Dupont"], ["jEaN-pAUL o'neil", "Jean-Paul O'Neil"],
			["élodie D’ARTAGNAN", "Élodie D’Artagnan"], ["conor MCGREGOR", "Conor McGregor"], ["mc", "Mc"], ["  zoé  ", "  Zoé  "], ["", ""]]:
		_check(Names.tidy(pair[0]) == pair[1], "« %s » devient « %s » : %s" % [pair[0], pair[1], Names.tidy(pair[0])])
	var create: CreateScreen = CreateScreen.new()
	create.colors = Poster.palette()
	root.add_child(create)
	await process_frame
	create._name.text = ""
	create._name.grab_focus()
	for letter in "MARCEL o'neil":
		create._name.insert_text_at_caret(letter)
		create._name.text_changed.emit(create._name.text)
	_check(create._name.text == "Marcel O'Neil" and create._poster_name.text == "Marcel O'Neil", "les majuscules se mettent pendant la frappe")
	create._name.caret_column = 3
	create._name.insert_text_at_caret("X")
	create._name.text_changed.emit(create._name.text)
	_check(create._name.text == "Marxcel O'Neil" and create._name.caret_column == 4, "corriger au milieu ne déplace pas le curseur")
	create.free()
	# Une partie d'avant : le joueur, ses anciens et leurs règnes.
	var career: Career = Career.start(_world(3), _identity().merged({"first_name": "jean", "last_name": "essai"}, true), 0.0, [])
	career.lineage = [{"name": "LE VIEUX"}, {"name": "Jan van der Berg"}]
	career.world.history.append({"belt": 0, "id": -5, "name": "le vieux", "country": 0, "from": 0, "to": 1, "defenses": 0, "player": true})
	var saved: Dictionary = career.to_dict().duplicate(true)
	var again: Career = Career.from_dict(saved)
	_check(again.player.full_name() == "Jean Essai" and again.lineage[0].name == "Le Vieux" and again.lineage[1].name == "Jan van der Berg"
		and again.world.history[-1].name == "Le Vieux", "une partie d'avant prend ses majuscules, « van der » reste")


func test_anciens_noms() -> void:
	var career: Career = Career.start(_world(32, 60), _identity())
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for b in career.world.boxers:
		if not b.is_player:
			var pool: Dictionary = Names.shelves(b.country)[0]
			b.first_name = pool.first[rng.randi() % pool.first.size()]
			b.last_name = pool.last[rng.randi() % pool.last.size()]
	var names: Callable = func(c: Career) -> Array: return c.world.ranking.map(func(b: Boxer) -> String: return b.full_name())
	var back: Career = Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict())))
	for g: Dictionary in Data.names.guests:
		career.world._absent.append(g)
	career.world.welcome_guests()
	var same: int = 0
	for b in back.world.boxers:
		same += int(b.full_name() == career.world.by_id[b.id].full_name())
	_check(same >= back.world.boxers.size() - 14, "chacun garde son nom (%d sur %d)" % [same, back.world.boxers.size()])
	var code: String = SaveCode.write(back.to_dict())
	_check(code.length() < 65000 and names.call(Career.from_dict(SaveCode.read(code).data)) == names.call(back), "le code les garde aussi (%d lettres)" % code.length())
	var france: Array = Names.shelves(0)
	_check(Names.at(france, "last", 3, true) == "Moulinard" and Names.at(france, "last", Names.numbers(0, "last")["Martin"], false) == "Martin", "un code d'avant se lit avec l'ancienne liste")


## Les clins d'œil du directeur créatif : des noms, sans aucun avantage.
func test_invites() -> void:
	var everyone: Array = Data.names.guests.map(func(_g: Dictionary) -> int: return 1)
	var world: World = _world(21)
	_check(_guests_in(world) == everyone, "les sept invités sont dans un monde neuf, une fois chacun %s" % [_guests_in(world)])
	var always: bool = true
	for week in 2080:
		world.tick()
		always = always and (week % 4 != 0 or _guests_in(world) == everyone)
	_check(always, "en 40 ans, aucun ne manque jamais, même quand l'un se retire")
	var career: Career = Career.start(_world(22, 520), _identity())
	var old: Dictionary = career.to_dict()
	old.world.erase("guests")
	# Un monde d'avant : personne ne porte encore ces noms.
	for a: Array in old.world.boxers:
		if Data.names.guests.any(func(g: Dictionary) -> bool: return g.last == a[2]):
			a[1] = "Yvon"
			a[2] = "Poulain"
	old = bytes_to_var(var_to_bytes(old))
	var young: Array = old.world.boxers.filter(func(a: Array) -> bool: return Data.countries[a[4]].id == "CAN" and not a[20])
	# Le joueur a croisé presque tout le pays : sept inconnus à peine lui restent.
	young.sort_custom(func(a: Array, b: Array) -> bool: return a[6] > b[6])
	old.met = {}
	var names: Dictionary = {}
	for a: Array in young.slice(0, -7):
		old.met[a[0]] = Career._new_tally("%s %s" % [a[1], a[2]])
		names[a[0]] = a[1] + a[2]
	var back: Career = Career.from_dict(old)
	_check(_guests_in(back.world) == everyone, "ils entrent dans une partie déjà commencée")
	_check(names.keys().all(func(id: int) -> bool: return back.world.by_id[id].first_name + back.world.by_id[id].last_name == names[id]),
		"sans rebaptiser quelqu'un que le joueur connaît")
	var crowded: Career = Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict())))
	for b in crowded.world.boxers:
		crowded.met[b.id] = Career._new_tally(b.full_name())
	for b: Boxer in crowded.world.boxers.filter(func(b: Boxer) -> bool: return b.last_name == Data.names.guests[1].last):
		crowded.world.retire(b)
	_check(_guests_in(crowded.world) == everyone, "même quand le joueur connaît tout le monde")
	_check(crowded.met.keys().all(func(id: int) -> bool: return not crowded.world.by_id.has(id) or crowded.met[id].name == crowded.world.by_id[id].full_name()),
		"et son carnet suit le nouveau nom")
	_check(var_to_str(back.world.boxers.map(func(b: Boxer) -> PackedFloat32Array: return b.stats))
		== var_to_str(old.world.boxers.map(func(a: Array) -> PackedFloat32Array: return a[7])), "les stats de personne ne bougent")
	_check(not World.from_dict(bytes_to_var(var_to_bytes(back.world.to_dict()))).guests_changed, "une seule fois")


## Demandé par le directeur créatif : un nul reste nul, un excellent reste excellent.
func test_fourchettes() -> void:
	var world: World = _world(14)
	var width: float = Data.balance.world.stat_range
	var low: Dictionary = {}
	var high: Dictionary = {}
	var first: Dictionary = {}
	var ups: int = 0
	var downs: int = 0
	for week in 780:
		for boxer in world.boxers:
			if not first.has(boxer.id):
				first[boxer.id] = boxer.level()
				low[boxer.id] = boxer.stats.duplicate()
				high[boxer.id] = boxer.stats.duplicate()
			for i in Boxer.STAT_COUNT:
				low[boxer.id][i] = minf(low[boxer.id][i], boxer.stats[i])
				high[boxer.id][i] = maxf(high[boxer.id][i], boxer.stats[i])
		var before: float = world.boxers[0].stats[0]
		var id: int = world.boxers[0].id
		world.tick()
		if world.boxers[0].id == id:
			ups += int(world.boxers[0].stats[0] > before)
			downs += int(world.boxers[0].stats[0] < before)
	var widest: float = 0.0
	for id: int in low:
		for i in Boxer.STAT_COUNT:
			widest = maxf(widest, high[id][i] - low[id][i])
	_check(widest <= width + 0.01 and widest > width * 0.8, "en 15 ans, aucune stat ne sort de sa fourchette : %.1f points au plus" % widest)
	_check(ups > 10 and downs > 10, "les stats montent et descendent : %d hausses, %d baisses" % [ups, downs])
	var total: int = int(Data.balance.world.population)
	var wanted: Array = Data.balance.world.stat_bands.map(func(b: Array) -> int: return roundi(b[1] * total / 100.0))
	_check(Array(world.count_bands(world.boxers)) == wanted, "après 15 ans, la courbe des niveaux n'a pas bougé : %s" % [world.count_bands(world.boxers)])
	_check(world.boxers.all(func(b: Boxer) -> bool:
		return range(Boxer.STAT_COUNT).all(func(i: int) -> bool: return b.stats[i] >= b.low(i) and b.stats[i] <= b.caps[i] and int(b.caps[i]) % 10 == 0)),
		"toutes les stats sont dans leur dizaine")
	# Chaque pays a ses boxeurs de niveau national, chaque continent les siens.
	for entry: Array in [[60.0, "nation"], [70.0, "nation"], [80.0, "continent"]]:
		var counts: PackedInt32Array = []
		counts.resize(Data.countries.size() if entry[1] == "nation" else Data.continents.size())
		for b in world.boxers:
			if b.low(0) == entry[0]:
				counts[world._region(b, entry[1])] += 1
		_check(Array(counts).max() - Array(counts).min() <= 1, "les %d-%d répartis à égalité : %s" % [entry[0], entry[0] + 10, counts])
	_check(world.belts.all(func(b: Dictionary) -> bool: return b.holder < 0 or world.by_id[b.holder].low(0) <= Data.balance.titles.top_band[b.scope]),
		"les plus forts laissent les petites ceintures")
	# Une sauvegarde d'avant la courbe : fourchettes quelconques, autour de 70.
	var old: Dictionary = bytes_to_var(var_to_bytes(world.to_dict()))
	old.erase("stat_bands")
	for a: Array in old.boxers:
		for i in Boxer.STAT_COUNT:
			a[7][i] = a[7][i] * 0.5 + 30.0
			a[8][i] = a[7][i] + 5.0
	var back: World = World.from_dict(old)
	_check(back.redealt and Array(back.count_bands(back.boxers)) == wanted, "une ancienne sauvegarde passe à la nouvelle courbe")
	var strongest: Boxer = world.boxers.reduce(func(a: Boxer, b: Boxer) -> Boxer: return a if a.level() > b.level() else b)
	_check(back.by_id[strongest.id].low(0) == 90.0, "et le plus fort y reste parmi les plus forts")
	_check(not World.from_dict(bytes_to_var(var_to_bytes(back.to_dict()))).redealt, "une seule fois")


func test_affiches() -> void:
	# Demandé par le directeur créatif : un niveau égal, un classement égal, un difficile, un libre.
	var career: Career = Career.start(_world(15, 260), _identity())
	var world: World = career.world
	var roles: Dictionary = Data.balance.career.offer_roles
	var count: Callable = func(chances: Array) -> int:
		return career.offers.filter(func(o: Dictionary) -> bool: return o.chance >= chances[0] and o.chance <= chances[1]).size()
	var small: int = range(Data.countries.size()).reduce(func(a: int, b: int) -> int: return b if world.nation_ranking[b].size() < world.nation_ranking[a].size() else a)
	for country: int in [0, small]:
		career.player.country = country
		for level: float in [30.0, 55.0, 75.0]:
			for from: float in [0.2, 0.8]:
				career.player.stats.fill(level)
				var list: Array = world.nation_ranking[country]
				career.player.points = list[int(list.size() * from)].points + 0.5
				world.refresh()
				career.refresh_offers()
				var close: int = career.offers.map(func(o: Dictionary) -> int: return absi(world.rank_world(o.boxer) - world.rank_world(career.player))).min()
				_check(count.call(roles.even) >= 1 and count.call(roles.hard) >= 1 and count.call([roles.easy[0], 1.0]) >= 1 and career.offers.size() >= 4 and career.offers.size() <= 5 and close < 400,
					"%s, niveau %d : chances %s, voisin à %d places du monde" % [Data.countries[country].id, level, career.offers.map(func(o: Dictionary) -> int: return roundi(o.chance * 100.0)), close])
	career.player.country = 0
	career.player.stats.fill(6)
	world.refresh()
	career.refresh_offers()
	_check(career.offers.any(func(o: Dictionary) -> bool: return o.fair and o.chance >= 0.5), "trop faible pour tous : la kermesse")
	for rank: int in [0, world.nation_ranking[0].size() - 1]:
		career.player.points = 9000.0 if rank == 0 else 0.0
		world.refresh()
		career.refresh_offers()
		_check(career.offers.size() >= 4 and career.offers.size() <= 6, "au rang %d aussi, %d affiches" % [rank + 1, career.offers.size()])
	var money: float = career.money
	career.add_test_money()
	_check(career.money == money + Data.balance.test.money, "le bouton de test donne de l'argent")


func test_reputation() -> void:
	var world: World = _world(12, 260)
	var size: int = world.ranking.size()
	var mean: Callable = func(from: int, to: int) -> float:
		return world.ranking.slice(from, to).reduce(func(sum: float, b: Boxer) -> float: return sum + b.reputation, 0.0) / (to - from)
	_check(mean.call(0, 10) > 85.0, "le top 10 mondial est célèbre : %.0f" % mean.call(0, 10))
	_check(mean.call(size - size * 3 / 10, size) < 25.0, "le bas du classement est inconnu : %.0f" % mean.call(size - size * 3 / 10, size))
	var old: Dictionary = world.to_dict()
	old.boxers = old.boxers.map(func(a: Array) -> Array: return a.slice(0, 21))
	var back: World = World.from_dict(old)
	_check(back.ranking[0].reputation > 85.0 and back.ranking[-1].reputation < 25.0, "une sauvegarde sans réputation en retrouve une")
	var career: Career = Career.start(world, _identity())
	_check(career.player.reputation == 0.0, "le joueur débute inconnu")
	var foe: Boxer = world.ranking[size / 2]
	var known: float = foe.reputation
	world.record_result(career.player, foe, true)
	_check(career.player.reputation > 0.0 and foe.reputation < known, "battre plus connu que soi fait parler")
	var fame: float = career.player.reputation
	world.record_result(foe, career.player, false)
	_check(career.player.reputation <= fame and career.player.reputation > 0.0, "une défaite n'efface pas tout")


## Tout se compte en euros, tout s'affiche dans la monnaie du pays.
func test_monnaies() -> void:
	var at: Callable = func(id: String) -> int: return Data.countries.find_custom(func(c: Dictionary) -> bool: return c.id == id)
	for entry: Array in [["FRA", 5000.0, "5 000 €"], ["USA", 100.0, "110 $"], ["GBR", 23.0, "19,32 £"], ["GBR", 100.0, "84 £"],
			["JPN", 5000.0, "850 K ¥"], ["SEN", 10000.0, "6,6 M FCFA"], ["VNM", 464000.0, "12,9 Md dongs"], ["FRA", 0.0, "0 €"],
			["FRA", 999999.9, "999 K €"], ["FRA", 1000000.0, "1 M €"], ["FRA", 1234567.0, "1,23 M €"], ["FRA", 30500000.0, "30,5 M €"],
			["FRA", 99999.9, "99 999 €"], ["FRA", 100000.0, "100 K €"], ["IRN", 5000.0, "11 Md rials"], ["IRN", 1000000.0, "2,2 T rials"]]:
		var shown: String = Money.text(entry[1], at.call(entry[0])).replace(Money.NBSP, " ")
		_check(shown == entry[2], "%d € en %s : %s" % [entry[1], entry[0], shown])
	var career: Career = Career.start(_world(12), _identity(at.call("JPN")))
	_check(career.cash(career.money).ends_with("¥") and career.money == Career.start(_world(12), _identity()).money,
		"la monnaie change l'affichage, pas la somme")


## Une partie d'avant les 193 pays : mille boxeurs, 27 pays, 33 ceintures.
func test_monde_agrandi() -> void:
	var balance: Dictionary = Data.balance.world
	var kept: Array = [balance.population, balance.stat_bands]
	balance.population = 1000
	balance.stat_bands = [[10, 5], [20, 6], [30, 8], [40, 12], [50, 50], [60, 8, "nation"], [70, 6, "nation"], [80, 3, "continent"], [90, 2]]
	var career: Career = Career.start(_world(33, 260), _identity(13))
	balance.population = kept[0]
	balance.stat_bands = kept[1]
	var world: World = career.world
	for b in world.boxers:
		if not b.is_player and b.country >= 27:
			b.country = b.country % 27
	career.player.points = world.ranking[1].points + 0.5
	world.refresh()
	world.settle_title(6 + 13, career.player, world.nation_ranking[13][1])
	world.belts = world.belts.slice(0, 33)
	for b in world.boxers:
		if b.belt >= 33:
			b.belt = -1
	world.history = world.history.filter(func(r: Dictionary) -> bool: return r.belt < 33)
	career.refresh_offers()
	var old: Dictionary = bytes_to_var(var_to_bytes(career.to_dict()))
	var before: Dictionary = {}
	for a: Array in old.world.boxers:
		before[a[0]] = var_to_str(a.slice(4))
	var back: Career = Career.from_dict(old)
	_check(back.world.boxers.size() == int(kept[0]) + 1, "le monde passe à %d boxeurs" % (back.world.boxers.size() - 1))
	_check(back.world.belts.size() == 199 and back.world.belts[6 + 100].of == Data.countries[100].of, "une ceinture par pays")
	_check(before.keys().all(func(id: int) -> bool: return var_to_str(back.world.by_id[id].to_array().slice(4)) == before[id]), "personne n'a changé parmi les anciens")
	_check(back.player.belt == 19 and back.world.belts[19].holder == back.player.id, "le joueur garde sa ceinture")
	_check(back.world.rank_world(back.player) <= 12, "et sa place parmi les meilleurs : n° %d" % back.world.rank_world(back.player))
	_check(back.offers.size() == career.offers.size() and not back.world.redealt, "les affiches signées tiennent")
	_check(Array(back.world._crowd).min() >= int(balance.min_per_country), "aucun pays vide : %d boxeurs au moins" % Array(back.world._crowd).min())
	_check(_guests_in(back.world).all(func(n: int) -> bool: return n == 1), "les invités sont toujours là, une fois chacun")
	var again: World = World.from_dict(bytes_to_var(var_to_bytes(back.world.to_dict())))
	_check(again.boxers.size() == back.world.boxers.size() and not again.redealt, "une seule fois")
	for i in 60:
		back.world.tick()
	_check(back.world.belts.slice(33).filter(func(b: Dictionary) -> bool: return b.holder >= 0).size() > 150, "les nouveaux pays ont vite leur champion")


func test_popularite() -> void:
	var career: Career = Career.start(_world(12, 104), _identity())
	var levels: Array = Data.balance.reputation.levels
	_check(career.popularity_name() == "Inconnu" and career.popularity_progress() == 0.0, "on débute inconnu")
	var reached: Array = []
	for level: Dictionary in levels:
		career.player.reputation = level.from
		reached.append(career.popularity_name() == level.name)
	_check(false not in reached and career.popularity_name() == "Star mondiale", "sept niveaux jusqu'à star mondiale")
	_check(career.popularity_progress() == 1.0 and career.popularity_name(levels.size()) == "", "rien au-dessus")
	# Le défaut signalé par le directeur créatif : travailler sans combattre gonflait les bourses.
	career.player.reputation = 0.0
	var purse: Callable = func(chance: float) -> float: return career._popular_purse() * career._risk_factor(chance)
	var before: float = purse.call(0.4)
	career.refresh_offers()
	var top: float = career.offers.map(func(o: Dictionary) -> float: return o.purse).max()
	career.gear.fill(15)
	for i in 30:
		career.work()
		career.live(3600.0)
	var ceiling: float = purse.call(Data.balance.career.purse_chance_range[0])
	_check(career.player.level() > 45.0 and career.player.reputation == 0.0 and purse.call(0.4) == before,
		"trente missions rendent fort, pas connu, et la bourse ne bouge pas")
	_check(career.offers.all(func(o: Dictionary) -> bool: return o.belt >= 0 or o.purse <= maxf(top, ceiling)),
		"les affiches non plus : %s" % [career.offers.map(func(o: Dictionary) -> float: return o.purse)])
	career.player.reputation = 50.0
	_check(purse.call(0.4) > before * 5.0, "une vedette nationale est bien mieux payée")
	var heir: Career = Career.start(_world(13), _identity(), 6.0)
	_check(heir.popularity_level() > 0 and heir.popularity_level() < 4, "l'élève d'un ancien débute : %s" % heir.popularity_name())
	var old: Dictionary = bytes_to_var(var_to_bytes(career.to_dict()))
	old.erase("popularity")
	var back: Career = Career.from_dict(old)
	_check(back.player.reputation < 10.0 and back.offers.size() >= 3, "une ancienne sauvegarde retrouve la popularité de son rang")


func _view(a: float, b: float) -> FightView:
	var view: FightView = FightView.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6
	for i in 2:
		var boxer: Boxer = Boxer.new()
		boxer.first_name = "Essai"
		boxer.stats.fill(40)
		view.fighters.append(boxer)
		view.looks.append({"hair": 0, "face": 0, "shorts": 0, "color": i, "skin": i})
	view.colors = Poster.palette()
	view.fame = [a, b]
	view.result = FightEngine.simulate(view.fighters[0], view.fighters[1], 6, rng)
	view.size = Vector2(1280, 720)
	return view


func test_salle_et_blessures() -> void:
	var voices: Array = []
	for pair: Array in [[0, 0], [0, 80], [95, 95]]:
		var view: FightView = _view(pair[0], pair[1])
		root.add_child(view)
		var flashes: int = 0
		var heard: PackedInt32Array = [0, 0]
		var worse: bool = true
		while not view._done:
			var before: float = view._wounds[0].face
			var latest: float = view._bubbles[-1].at if not view._bubbles.is_empty() else -9.0
			view._process(0.05)
			for bubble: Dictionary in view._bubbles:
				if bubble.at > latest:
					heard[bubble.side] += 1
			flashes = maxi(flashes, view._flashes.size())
			worse = worse and view._wounds[0].face >= before
		_check(worse and view._wounds[0].face > 0.0, "les blessures suivent les PV sans jamais guérir")
		voices.append({"hall": view.attendance(), "heard": heard, "people": view._people.size(), "flashes": flashes})
		var skipped: FightView = _view(pair[0], pair[1])
		skipped.skip()
		_check(skipped._wounds == view._wounds, "passer le combat laisse les mêmes blessures")
		skipped.free()
		view.free()
	print("  ", voices)
	_check(voices[0].hall < 0.15 and voices[2].hall > 0.9, "salle vide pour deux inconnus, pleine pour deux vedettes")
	_check(voices[0].people == 2 and voices[0].flashes == 0, "deux inconnus : deux spectateurs, aucun flash")
	_check(voices[2].people > 200 and voices[2].flashes > 2, "deux superstars : %d spectateurs et des flashs" % voices[2].people)
	_check(voices[1].heard[1] > voices[1].heard[0] * 2, "la vedette est plus encouragée que l'inconnu")
	_check(voices[0].heard[0] + voices[0].heard[1] < voices[2].heard[0] + voices[2].heard[1], "deux inconnus sont peu encouragés")


func test_realisme() -> void:
	var d: Dictionary = WorldReport.run(2, 25)
	_check(WorldReport.quantile(d.champion_level, 0.5) >= 95, "champion du monde médian à 95+ : %.1f" % WorldReport.quantile(d.champion_level, 0.5))
	_check(WorldReport.share_above(d.champion_level, 95) >= 0.7, "champion à 95+ %.0f %% du temps" % (100 * WorldReport.share_above(d.champion_level, 95)))
	var age: float = WorldReport.quantile(d.champion_age, 0.5)
	_check(age > 26 and age < 34, "âge médian du champion : %.1f ans" % age)
	_check(d.countries.size() >= 6, "champions de %d pays différents" % d.countries.size())
	_check(d.per_country.values().min() >= 8, "aucun pays désert")
	_check(d.ms_per_week < 20, "%.1f ms par semaine" % d.ms_per_week)


func test_carriere() -> void:
	var world: World = _world(21, 104)
	var career: Career = Career.start(world, _identity())
	_check(world.boxers.size() == int(Data.balance.world.population) + 1 and world.player == career.player, "le joueur entre dans le monde")
	_check(career.offers.size() >= 3 and career.offers.size() <= 5, "%d adversaires proposés" % career.offers.size())
	var before: float = career.player.stats[0]
	var week: int = world.week
	career.live(20.0)
	_check(career.player.stats[0] > before, "la stat choisie progresse")
	career.live(3600.0)
	_check(world.week == week, "s'entraîner ne fait pas avancer le calendrier")
	_check(is_equal_approx(career.player.stats[0], career.stat_cap(0)), "elle s'arrête au plafond du matériel")
	_check(career.all_capped(), "puis l'entraînement enchaîne les autres stats jusqu'à leur plafond")
	career.train(2)
	career.live(60.0)
	_check(career.training == 2, "tout au plafond, on choisit encore son entraînement")
	career.player.stats[4] -= 1.0
	career.live(1.0)
	_check(career.training == 2 and career.improving_stat() == 4 and career.player.stats[4] > career.stat_cap(4) - 1.0,
		"une stat au plafond choisie à la main reste à l'affiche, une autre progresse")
	_check(Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict()))).held, "ce choix est sauvegardé")
	career.train(4)
	career.player.stats[5] -= 1.0
	career.live(3600.0)
	_check(career.training == 5 and career.all_capped(), "une stat qui atteint son plafond passe toujours le relais")
	_check(not career.buy(0) or career.money >= 0, "pas d'achat à crédit")
	var cap: float = career.stat_cap(0)
	career.money = 0
	_check(not career.buy(0), "sans argent, rien")
	career.money = 1e6
	_check(career.buy(0) and is_equal_approx(career.stat_cap(0), Career.gear_cap(career.gear[0])) and career.stat_cap(0) > cap, "le matériel relève le plafond")
	while career.buy(0):
		pass
	_check(is_equal_approx(career.stat_cap(0), Data.equipment.tiers[-1].cap) and career.tier(0) == 6 and career.upgrade_cost(0) < 0.0, "le matériel s'arrête à la fin du palier 6")
	career.train(1)
	career.player.stats[1] = 10
	career.recovery = 120.0
	career.live_offline(3600)
	_check(world.week == week, "hors ligne, le calendrier ne bouge pas")
	_check(career.player.stats[1] > 10 and career.recovery == 0.0, "hors ligne, stats et récupération avancent")
	career.gear[1] = 9
	var promised: float = career.offers[0].chance
	career.live(600.0)
	_check(career.offers[0].chance > promised, "se préparer améliore les chances affichées")
	var offer: Dictionary = career.offers[0]
	var money: float = career.money
	var outcome: Dictionary = career.fight(offer)
	_check(career.money > money and career.recovery > 0 and not career.can_fight(), "un combat paie et fatigue")
	_check(world.week == week + outcome.weeks and outcome.weeks >= offer.weeks, "un combat fait passer %d semaines" % outcome.weeks)
	_check(not outcome.reasons.is_empty(), "le résumé explique le résultat")
	_check(SaveGame.write(career), "sauvegarde écrite")
	var loaded: Career = SaveGame.read().career
	_check(loaded.player.stats == career.player.stats and loaded.money == career.money and loaded.world.week == world.week,
		"sauvegarde relue à l'identique")
	var summary: Callable = func(o: Dictionary) -> Array: return [o.boxer.full_name(), o.chance, o.purse, o.weeks, o.belt]
	_check(loaded.offers.map(summary) == career.offers.map(summary), "recharger ne change pas les affiches")


func test_travail() -> void:
	var career: Career = Career.start(_world(23, 104), _identity())
	var week: int = career.world.week
	var money: float = career.money
	var pay: float = career.wage()
	_check(career.work() and not career.can_fight() and not career.work(), "au travail, ni combat ni second emploi")
	_check(career.world.week == week + int(Data.balance.career.work.weeks), "travailler fait passer des semaines")
	_check(career.money == money, "la paie n'arrive qu'à la fin")
	var before: float = career.player.stats[career.training]
	career.live(30.0)
	_check(career.player.stats[career.training] > before, "l'entraînement continue au ralenti")
	var ended: Array = []
	career.shift_ended.connect(func(sum: float, promoted: bool) -> void: ended.append([sum, promoted]))
	SaveGame.write(career)
	var loaded: Career = SaveGame.read().career
	loaded.live_offline(3600.0)
	_check(loaded.money == money + pay and loaded.shifts == 1, "une journée sauvegardée se termine jeu fermé")
	career.live(3600.0)
	_check(career.money == money + pay and career.can_fight() and ended == [[pay, true]], "paie versée une fois, avec promotion")
	var last: float = 0.0
	var rising: bool = true
	for job: Dictionary in Data.work.jobs:
		career.shifts = int(job.shifts)
		rising = rising and career.job() == job and career.wage() > last
		last = career.wage()
	_check(rising and career.shifts_to_promotion() == 0, "chaque grade paie mieux que le précédent")
	career.player.reputation = 100.0
	_check(career.wage() == 5000.0, "une star mondiale au dernier grade touche 5 000 € au plus")
	career.shifts = 0
	_check(career.wage() < 5000.0, "et moins au premier grade")
	career.player.reputation = 0.0
	career.shifts = int(Data.work.jobs[-1].shifts)
	var old: Dictionary = career.to_dict()
	for key: String in ["shift", "shift_length", "shift_pay", "shifts"]:
		old.erase(key)
	var before_work: Career = Career.from_dict(bytes_to_var(var_to_bytes(old)))
	old.merge({"prototype": true, "gear": PackedInt32Array([9, 4, 0, 0, 0, 0]), "money": 8000.0}, true)
	var opened: Career = Career.from_dict(bytes_to_var(var_to_bytes(old)))
	var fits: bool = opened.money == 2000.0 and opened.gear[0] == 9
	for i in Boxer.STAT_COUNT:
		fits = fits and Career.gear_cap(opened.gear[i]) >= opened.player.stats[i]
	_check(fits, "une sauvegarde du prototype s'ouvre aux six stats")
	_check(before_work != null and before_work.shifts == 0 and before_work.can_fight(), "une sauvegarde d'avant le travail reste lisible")
	# La règle du directeur créatif, vérifiée sur les affiches d'une carrière entière.
	var bot: Bot = Bot.new()
	bot.career = Career.start(_world(24, 104), _identity(5))
	var easy: Array = []
	var hard: Array = []
	while not bot.career.is_finished():
		bot.play_step()
		for offer in bot.career.offers:
			if offer.belt < 0 and offer.chance >= 0.74:
				if bot.career.wage() < bot.career.job().max:
					easy.append(offer.purse < bot.career.wage())
			elif offer.belt < 0 and not offer.fair and offer.chance < 0.5:
				hard.append(offer.purse > bot.career.wage())
	_check(not easy.is_empty() and easy.count(true) == easy.size(), "sous son maximum, le travail paie mieux qu'un combat facile : %d fois sur %d" % [easy.count(true), easy.size()])
	_check(hard.count(true) == hard.size(), "et moins qu'un combat difficile : %d fois sur %d" % [hard.count(true), hard.size()])


func test_age() -> void:
	var career: Career = Career.start(_world(22, 10), _identity())
	career.gear.fill(20)
	career.player.birth_week = career.world.week - 36 * 52
	_check(career.stat_cap(0) < Career.gear_cap(20) - 5.0, "l'âge abaisse le plafond du matériel")
	career.live(36000.0)
	_check(career.player.stats[0] <= career.stat_cap(0) + 0.01, "attendre ne rajeunit pas")


## Demandé par le directeur créatif : à chaque génération son titre.
func test_difficulte() -> void:
	var peaks: Dictionary = {"moyen": [], "expert": []}
	for strategy: String in peaks:
		for n in 2:
			var bot: Bot = Bot.new()
			bot.strategy = strategy
			bot.patient = strategy == "expert"
			var m: Dictionary = bot.play_career(Career.start(_world(50 + n, 104), _identity(n * 5, n)))
			peaks[strategy].append(m.peak)
			_check(m.stall < 12, "%s : jamais plus de %d combats sans progrès" % [strategy, m.stall])
			_check(not m.titles.has("continent") and not m.titles.has("world"), "%s, premier boxeur : titres %s" % [strategy, m.titles.keys()])
	_check(peaks.moyen.min() > 30.0 and peaks.moyen.max() < peaks.expert.min(), "niveaux de pointe : %s" % [peaks])
	# Au dernier matériel, les chances de prendre et de garder chaque ceinture.
	var world: World = _world(52, 260)
	var odds: Array = []
	for generation in 6:
		var career: Career = Career.start(world, _identity(), 0.0, range(generation).map(func(_i: int) -> Dictionary: return _ancestor()))
		career.coach_points = generation * 3.0
		career.player.stats.fill((Data.equipment.tiers[-1].cap + career.coaching()) * career.prestige_factor())
		var bot: Bot = Bot.new()
		bot.career = career
		var row: Dictionary = {"nation": [], "continent": [], "world": []}
		# Tous les pays et tous les styles : un seul champion ne dit rien.
		for country in Data.countries.size():
			for style in Data.styles.size():
				career.player.country = country
				career.player.style = style
				bot._note_odds(row)
		career.player.country = 0
		for scope: String in row:
			row[scope] = range(2).map(func(i: int) -> float:
				return snappedf(row[scope].reduce(func(sum: float, pair: Array) -> float: return sum + pair[i], 0.0) / row[scope].size(), 0.01))
		odds.append(row)
		world.retire(career.player)
		world.refresh()
	print("  ", odds)
	var ladder: Array = ["nation", "continent", "world"]
	_check(odds[0].nation[0] < 0.5 and odds[0].continent[0] < 0.1, "1er : le pays est dur, le continent hors d'atteinte")
	for i in 3:
		var scope: String = ladder[i]
		_check(odds[i + 1][scope][0] > 0.2 and odds[i + 1][scope][1] < 0.995, "boxeur %d, %s : se prend, se garde à la roulette russe" % [i + 2, scope])
		_check(odds[i + 2][scope][1] > odds[i + 1][scope][1], "et le suivant le garde mieux")
	_check(odds[1].world[0] < 0.05 and odds[2].world[0] < 0.2, "le monde attend le 4e")
	_check(odds[5].world[0] > 0.85 and odds[5].world[1] > 0.95, "6e : le titre mondial se garde très facilement")


func test_carriere_perdue() -> void:
	# Un joueur qui perd tout ne doit jamais se retrouver sans combat jouable.
	var career: Career = Career.start(_world(31, 52), _identity(3))
	var blocked: int = 0
	for i in 60:
		career.recovery = 0.0
		career.offers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.chance < b.chance)
		career.fight(career.offers[0], false)
		var best: float = 0.0
		for offer in career.offers:
			best = maxf(best, offer.chance)
		if best < 0.5 or career.offers.size() < 3:
			blocked += 1
	_check(blocked == 0, "toujours un adversaire à portée après 60 combats suicidaires (%d blocages)" % blocked)


func test_titres() -> void:
	var career: Career = Career.start(_world(61, 260), _identity())
	var world: World = career.world
	var belts: PackedInt32Array = world.belts_for(career.player)
	_check(career.defense_weeks_left() == -1, "sans ceinture, rien à défendre")
	# Imbattable, pour gravir les trois ceintures.
	career.player.stats.fill(100)
	career.player.points = 9000
	for i in 3:
		var index: int = belts[i]
		var offer: Dictionary = {}
		var beaten: Dictionary = {}
		# Une ceinture non défendue peut tomber pendant les essais manqués.
		var held: int = -1
		for n in 12:
			career.recovery = 0.0
			world.refresh()
			var foe: Boxer = world.by_id.get(world.belts[index].holder)
			if foe == null:
				foe = world.contenders(index, 1)[0]
			offer = {"boxer": foe, "chance": 0.9, "belt": index, "holder": 1 if foe.belt == index else -1, "fair": false,
				"purse": 1.0, "purse_loss": 1.0, "weeks": 10, "risk": 0, "rival": false}
			held = career.player.belt
			beaten = career.fight(offer, false)
			if beaten.won:
				break
		_check(beaten.title == "won" and career.player.belt == index, "ceinture gagnée : %s" % world.belts[index].name)
		_check(beaten.bill.begins_with("Championnat"), "affiche : %s" % beaten.bill)
		_check((beaten.given_up != "") == (held >= 0), "une ceinture supérieure libère l'ancienne")
		_check(world.reigns(index)[0].player and world.reigns(index)[0].to < 0, "le règne en cours ouvre le palmarès")
	_check(world.reigns(belts[0]).any(func(r: Dictionary) -> bool: return r.player), "l'ancien règne reste au palmarès")
	_check(career.defense_weeks_left() > 0, "%d semaines pour défendre" % career.defense_weeks_left())
	var expired: Array = []
	career.title_expired.connect(func(of: String) -> void: expired.append(of))
	for i in 8:
		career.shift = 0.0
		career.recovery = 0.0
		career.work()
	_check(expired == ["du monde"] and career.player.belt < 0, "une ceinture non défendue se perd, et le jeu le dit")


func test_rivaux() -> void:
	var career: Career = Career.start(_world(62, 104), _identity())
	var foe: Boxer = career.world.nation_ranking[0][3]
	_check(career.taunt(foe.id) == "" and career.rivals().is_empty(), "un inconnu n'est pas un rival")
	var offer: Dictionary = {"boxer": foe, "belt": -1, "holder": -1, "fair": false}
	_check(career.bill(offer) == "", "pas d'affiche spéciale au premier combat")
	career._note_meeting(foe, false, true, false)
	_check(career.is_rival(foe.id) and career.bill(offer) == "La revanche", "une défaite crée un rival et une revanche")
	_check(career.taunt(foe.id) in Data.rivals.before.ko_by_him, "il parle du K.-O. : %s" % career.taunt(foe.id))
	career._note_meeting(foe, true, false, false)
	_check(career.bill(offer) == "La belle" and career.score(foe.id) == PackedInt32Array([1, 1]), "à égalité, la belle")
	career._follow_rivals()
	career.world.news.clear()
	for i in 40:
		career.world.tick()
	_check(career.world.news.any(func(n: Dictionary) -> bool: return n.rival), "la gazette suit les rivaux")
	career._retire_rivals()
	_check(not career.is_former_rival(foe.id), "à égalité, il y croit encore")
	var tally: Dictionary = career.met[foe.id].duplicate()
	var stats: PackedFloat32Array = career.player.stats.duplicate()
	career.player.stats.fill(100)
	for i in 3:
		career._note_meeting(foe, true, false, false)
	_check(career.is_former_rival(foe.id) and career.former_rivals() == [foe] and career.rivals().is_empty() and career._reply(foe, true, true) in Data.rivals.after.quit,
		"trop dominé, il devient un ancien rival : %s" % career._reply(foe, true, true))
	_check(career.nemesis().name == foe.full_name(), "mais il compte encore dans la carrière")
	var seen: bool = false
	for i in 20:
		career.refresh_offers()
		seen = seen or career.offers.any(func(o: Dictionary) -> bool: return o.boxer == foe and o.belt < 0)
	_check(not seen, "et on ne le revoit plus dans les affiches")
	_check(Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict()))).is_former_rival(foe.id), "la sauvegarde s'en souvient")
	career._note_meeting(foe, false, false, false)
	_check(career.is_rival(foe.id), "s'il gagne enfin, la rivalité repart")
	career.met[foe.id] = tally
	career.player.stats = stats
	career.refresh_offers()
	SaveGame.write(career)
	var loaded: Career = SaveGame.read().career
	_check(loaded.met == career.met and loaded.world.followed == career.world.followed, "les rivaux survivent à la sauvegarde")
	var old: Dictionary = career.to_dict()
	old.met = {foe.id: [3, 2]}
	var back: Career = Career.from_dict(bytes_to_var(var_to_bytes(old)))
	_check(back.score(foe.id) == PackedInt32Array([1, 2]) and back.taunt(foe.id) != "", "une ancienne sauvegarde garde ses rivaux")
	_check(career.nemesis().name == foe.full_name(), "le grand rival est connu à la retraite")


## Provoquer un boxeur du classement, demandé par le directeur créatif pour la 1.6.
func test_provocations() -> void:
	var career: Career = Career.start(_world(63, 260), _identity())
	var world: World = career.world
	var me: Boxer = career.player
	var champion: Boxer = world.by_id[world.belts[0].holder]
	me.reputation = 0.0
	_check(Callouts.chance(career, champion) == 0.0 and Callouts.call_out(career, champion).is_empty() and career.call_week < 0, "un débutant n'a aucune chance avec le champion du monde, et ne perd rien à regarder")
	me.stats.fill(champion.level())
	me.reputation = 20.0
	var little: float = Callouts.chance(career, champion)
	me.reputation = 80.0
	_check(little > 0.0 and Callouts.chance(career, champion) > little, "fort et un peu connu, c'est possible ; plus connu, plus souvent (%.2f, %.2f)" % [little, Callouts.chance(career, champion)])
	var free: Array = world.nation_ranking[0].filter(func(b: Boxer) -> bool: return not b.is_player and b.belt < 0 and not career.offers.any(func(o: Dictionary) -> bool: return o.boxer == b))
	var foe: Boxer = free[0]
	me.stats.fill(foe.level())
	var even: float = Callouts.chance(career, foe)
	me.stats.fill(foe.level() + 30.0)
	_check(Callouts.chance(career, foe) < even and Callouts.chance(career, foe) > 0.0, "trop fort, il a piscine")
	me.stats.fill(foe.level())
	# Assez d'essais pour voir les deux réponses.
	var yes: int = 0
	var said: Dictionary = {}
	for i in 200:
		career.offers.assign(career.offers.filter(func(o: Dictionary) -> bool: return not o.has("called")))
		career.call_week = -1
		var answer: Dictionary = Callouts.call_out(career, foe)
		yes += int(answer.accepted)
		said[answer.accepted] = answer.line
	_check(absf(yes / 200.0 - even) < 0.12 and said.size() == 2, "il accepte %d fois sur 200, annoncé %.2f : %s" % [yes, even, said])
	career.offers.assign(career.offers.filter(func(o: Dictionary) -> bool: return not o.has("called")))
	_check(Callouts.weeks_left(career) == int(Callouts.data.every_weeks) and Callouts.call_out(career, free[1]).is_empty(), "une seule provocation à la fois")
	var belt: int = world.belts_for(me)[0]
	var holder: Boxer = world.by_id[world.belts[belt].holder]
	career.offers.assign(career.offers.filter(func(o: Dictionary) -> bool: return o.boxer != holder))
	_check(Callouts.stake(career, holder) == belt, "le champion du pays remet sa ceinture en jeu")
	var abroad: Boxer = world.by_id[world.belts[world.belts.size() - 1].holder]
	_check(Callouts.stake(career, abroad) == -1 or abroad.belt == 0, "pas celui d'un autre pays")
	Callouts._sign(career, holder, world.week + 20)
	career.refresh_offers()
	_check(career.offers.any(func(o: Dictionary) -> bool: return o.boxer == holder and o.belt == belt), "le combat accepté survit aux nouvelles affiches")
	career.call_week = world.week
	var back: Career = Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict())))
	_check(back.call_week == career.call_week and Callouts.pending(back).get("called", 0) == Callouts.pending(career).get("called", 0) and not Callouts.pending(back).is_empty(), "et à la sauvegarde")
	career.auto.on = true
	career.auto.chance = 20
	Callouts.pending(career).chance = 0.5
	_check(career.auto.pick(career) == Callouts.pending(career), "l'auto honore d'abord le combat accepté")
	Callouts.pending(career).chance = 0.1
	_check(career.auto.pick(career) != Callouts.pending(career), "mais pas sous sa barre")
	career.auto.on = false
	me.stats.fill(150.0)
	var beaten: Dictionary = {}
	for i in 5:
		beaten = career.fight(Callouts.pending(career), false)
		if beaten.won or Callouts.pending(career).is_empty():
			break
	_check(beaten.title == "won" and me.belt == belt and Callouts.pending(career).is_empty(), "gagné, la ceinture est prise et le contrat rempli")
	_check(Callouts.stake(career, holder) == -1, "l'ancien champion n'a plus rien à mettre en jeu")
	var other: Boxer = world.nation_ranking[0].filter(func(b: Boxer) -> bool: return not b.is_player and not career.offers.any(func(o: Dictionary) -> bool: return o.boxer == b))[0]
	Callouts._sign(career, other, world.week + 1)
	career._pass_weeks(1)
	career.refresh_offers()
	_check(Callouts.pending(career).is_empty(), "il n'attend pas toujours")
	# Un appui sur une ligne ouvre le panneau, un glissement fait défiler.
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.career = career
	career.arrival = false
	career.call_week = -1
	career.auto.told = 9
	main.show_camp()
	main.screen.show_tab(2)
	await process_frame
	await process_frame
	var list: RankingList = main.screen.find_children("*", "RankingList", true, false)[0]
	var row: int = 0 if not list.entries[0].is_player else 1
	var at: Vector2 = Vector2(100, (row + 0.5) * RankingList.row_height())
	for slip: float in [40.0, 0.0]:
		for pressed: bool in [true, false]:
			var click: InputEventMouseButton = InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.position = at + (Vector2.ZERO if pressed else Vector2(0, slip))
			list._gui_input(click)
		_check(main._has_modal() == (slip == 0.0), "glisser ne provoque personne" if slip > 0.0 else "toucher un nom ouvre le panneau")
	_check(main._modal is CalloutPanel and main._modal.foe == list.entries[row], "le bon boxeur")
	main.queue_free()
	await process_frame
	if SaveGame.exists():
		DirAccess.remove_absolute(SaveGame.path)


func test_partie_simulee() -> void:
	var career: Career = Career.start(_world(41, 104), _identity())
	var bot: Bot = Bot.new()
	var m: Dictionary = bot.play_career(career)
	_check(career.is_finished() and m.fights > 50, "carrière entière : %d combats" % m.fights)
	_check(not m.goal.is_empty() and m.goal[1] > 10, "porte du titre national atteinte en [âge, combats, heures] : %s" % [m.goal])
	var end: Dictionary = career.retire()
	_check(career.world.boxers.size() == int(Data.balance.world.population) and career.world.player == null, "la retraite libère la place")
	var heir: Career = Career.start(career.world, _identity(), end.coach, end.lineage)
	_check(heir.prestige() == 1 and heir.training_rate(0) > Career.start(_world(42), _identity()).training_rate(0) * 1.1, "l'élève profite de l'héritage")


## Demandé par le directeur créatif : le style de départ doit se sentir toute la carrière.
func test_style_de_depart() -> void:
	var world: World = _world(44)
	for style in Data.styles.size():
		var career: Career = Career.start(world, _identity(0, style))
		var gifted: Array = range(Boxer.STAT_COUNT).filter(func(i: int) -> bool: return Career.favored(style, i))
		var other: int = range(Boxer.STAT_COUNT).filter(func(i: int) -> bool: return i not in gifted)[0]
		var felt: bool = gifted.size() == 2
		var smooth: bool = true
		var before: float = 0.0
		for level in Data.equipment.tiers.size() * int(Data.equipment.levels_per_tier) - 1:
			career.gear.fill(level)
			for i: int in gifted:
				felt = felt and career.training_rate(i) > career.training_rate(other) * 1.5 and career.upgrade_cost(i) < career.upgrade_cost(other) * 0.75
			var cost: float = career.upgrade_cost(other)
			smooth = smooth and (before == 0.0 or (cost > before * 1.1 and cost < before * 1.35))
			before = cost
		_check(felt, "%s : deux stats plus rapides et moins chères à chaque niveau" % Data.styles[style].id)
		_check(smooth, "%s : les prix montent sans mur ni baisse" % Data.styles[style].id)


func test_prestige() -> void:
	var world: World = _world(43, 52)
	var first: Career = Career.start(world, _identity())
	_check(first.prestige_factor() == 1.0 and is_equal_approx(first.stat_cap(0), Career.gear_cap(0)), "première carrière sans bonus")
	first.peak_level = 80.0
	var plain: float = first.heritage_points()
	first.best_merit = Career.MERIT_TOP
	var past: Array = first.retire().lineage
	past.append(past[0])
	var heir: Career = Career.start(world, _identity(), 0.0, past)
	_check(is_equal_approx(heir.prestige_factor(), 1.2) and Career.bonus_text(Career.lineage_bonus(past)) == "+20 %", "deux retraites donnent +20 %")
	for i in Boxer.STAT_COUNT:
		_check(is_equal_approx(heir.player.stats[i], first.player.stats[i] * 1.2)
			and is_equal_approx(heir.stat_cap(i), first.stat_cap(i) * 1.2)
			and is_equal_approx(heir.training_rate(i), first.training_rate(i) * 1.2 * Career.tempo(2)), "bonus sur %s : départ, plafond, rythme" % Data.stat_ids[i])
	_check(heir.upgrade_cost(0) == first.upgrade_cost(0), "le matériel garde son prix")
	heir.peak_level = 96.0
	_check(is_equal_approx(heir.heritage_points(), plain), "le bonus ne gonfle pas l'héritage suivant")
	_check(heir.shift_seconds() < first.shift_seconds() and Career.tempo_text(2) == "×1,9", "et tout va plus vite")
	past.append_array([past[0], past[0]])
	heir = Career.start(world, _identity(), 0.0, past)
	heir.gear.fill(29)
	heir.live(360000.0)
	var top: float = Data.equipment.tiers[-1].cap * 1.4
	_check(is_equal_approx(heir.player.level(), top) and top > 100.0, "au dernier matériel, le cinquième boxeur dépasse 100 : %.1f" % heir.player.level())
	_check(heir._fair_opponent().level() <= 100.0, "les adversaires de kermesse restent sous 100")
	var saved: Dictionary = bytes_to_var(var_to_bytes(heir.to_dict()))
	_check(is_equal_approx(Career.from_dict(saved).player.level(), top), "le bonus survit à la sauvegarde, sans se compter deux fois")
	var old: Dictionary = bytes_to_var(var_to_bytes(heir.to_dict()))
	old.erase("prestige")
	_check(is_equal_approx(Career.from_dict(old).player.level(), top), "un ancien élève ne dépasse pas le plafond de son matériel")
	# Lire une sauvegarde consomme ses affiches : on repart d'une copie.
	old = bytes_to_var(var_to_bytes(heir.to_dict()))
	old.erase("prestige")
	for a: Array in old.world.boxers:
		if a[20]:
			a[7].fill(10.0)
	_check(is_equal_approx(Career.from_dict(old).player.level(), 14.0), "un élève d'avant le prestige reçoit son bonus")


## Demandé par le directeur créatif : le bonus se mérite en battant le record de la lignée.
func test_merite() -> void:
	var world: World = _world(45, 52)
	var elder: Callable = func(merit: int) -> Dictionary: return _ancestor().merged({"merit": merit, "bonus": 0.0})
	# Record de la lignée, palier du boxeur, bonus légué.
	for row: Array in [[0, 0, 0.0], [0, 1, 0.1], [2, 1, 0.0], [2, 2, 0.05], [2, 3, 0.1], [2, 6, 0.1], [6, 5, 0.0], [6, 6, 0.1]]:
		var heir: Career = Career.start(world, _identity(), 0.0, [elder.call(row[0]), elder.call(0)])
		heir.best_merit = row[1]
		_check(is_equal_approx(heir.merit_bonus(), row[2]) and heir.merit_hint() != "", "record %d, palier %d : %s" % [row[0], row[1], heir.merit_hint()])
	# Ne faire que travailler, dans un pays où il y a peu de monde.
	var small: int = range(Data.countries.size()).filter(func(i: int) -> bool: return world.nation_ranking[i].size() <= 13)[0]
	var worker: Career = Career.start(_world(46, 104), _identity(small))
	worker.player.points = 5000.0
	worker.world.refresh()
	while not worker.is_finished():
		worker.work()
		worker.live(1000.0)
	_check(worker.best_merit == 0 and worker.nation_places() < 10, "travailler ne donne aucun palier, même bien classé")
	var end: Dictionary = worker.retire()
	var next: Career = Career.start(worker.world, _identity(small), end.coach, end.lineage)
	_check(end.gained == 0.0 and next.prestige() == 1 and next.prestige_factor() == 1.0 and next.coaching() == 0.0, "et ne lègue rien à l'élève")
	# Un combat de classement gagné suffit alors à faire compter la place.
	next.player.points = 5000.0
	next.player.stats.fill(400.0)
	next.world.refresh()
	next.refresh_offers()
	next.fight(next.offers.filter(func(o: Dictionary) -> bool: return not o.fair)[0], false)
	_check(next.best_merit >= 1, "un combat gagné valide le palier : %s" % Career.merit_name(next.best_merit, next.nation_places()))
	_check(Career.from_dict(bytes_to_var(var_to_bytes(next.to_dict()))).best_merit == next.best_merit, "la sauvegarde s'en souvient")
	# Une partie d'avant : les anciens gardent leur bonus entier, les titres font le record.
	var old: Dictionary = bytes_to_var(var_to_bytes(Career.start(_world(47), _identity(), 0.0, [_ancestor(), _ancestor()]).to_dict()))
	old.erase("merit")
	old.titles.continent = 1
	for a: Array in old.world.boxers:
		if a[20]:
			a[13] = 12
	var back: Career = Career.from_dict(old)
	_check(is_equal_approx(back.prestige_factor(), 1.2) and back.family_merit() == 2, "les bonus déjà gagnés restent")
	_check(back.best_merit == 4, "une carrière en cours garde ses titres : palier %d" % back.best_merit)


## Un ancien d'avant la salle des trophées : son bilan n'est qu'écrit.
func _ancestor() -> Dictionary:
	return {"name": "Émile Ancien", "record": "40 V - 12 D (21 KO)", "age": 35, "best_nation": 3, "best_world": 90,
		"titles": {"nation": 1, "continent": 0, "world": 0}, "nemesis": {}}


func test_gazette() -> void:
	var words: Dictionary = {"a": "Antoine", "b": "Bruno", "of": "de France", "n": 3, "record": "1 V"}
	var broken: Array = []
	for key: String in Data.news.kinds:
		var kind: Dictionary = Data.news.kinds[key]
		for i in kind.lines.size() * kind.heads.size() * 7:
			var item: Dictionary = Gazette.article(key, i, words)
			if (item.head + item.text).contains("{"):
				broken.append(item)
	_check(broken.is_empty(), "aucune phrase à trous %s" % [broken])
	_check(Gazette.fill("Débuts de {a}, élève de {b}", words) == "Débuts d'Antoine, élève de Bruno", "élision devant une voyelle")
	var career: Career = Career.start(_world(71, 104), _identity())
	_check(career.world.news[-1].kind == "debut_player", "la gazette annonce les débuts")
	_check(Gazette.front(career.world.news, career.world.week).kind == "debut_player", "et les met à la une")
	var random: int = career.world.rng.state
	career.world.report("echo", career.player, career.player)
	_check(career.world.rng.state == random, "écrire une nouvelle ne change pas l'histoire du monde")
	for i in 260:
		career.world.tick()
	var kinds: Dictionary = {}
	for item in career.world.news:
		kinds[item.kind] = true
	_check(kinds.size() >= 6, "la gazette varie : %s" % [kinds.keys()])
	_check(career.world.awards.size() >= 4, "un boxeur de l'année par an")
	var texts: Array = career.world.news.filter(func(n: Dictionary) -> bool: return n.kind == "echo").slice(-10).map(func(n: Dictionary) -> String: return n.text)
	_check(texts.size() == 10 and texts.all(func(t: String) -> bool: return texts.count(t) == 1), "dix échos de suite sans répétition")


func test_vie() -> void:
	var career: Career = Career.start(_world(72, 104), _identity())
	var known: Dictionary = Life.facts(career)
	var life: Dictionary = Data.life
	var unknown: Array = []
	var missing: String = ""
	for entry: Dictionary in life.milestones + life.events + life.nicknames + Life.all_trophies() + life.farewells:
		for key: String in entry.get("when", {}).keys() + entry.get("below", {}).keys():
			if not known.has(key):
				unknown.append(key)
		for c: String in entry.get("title", entry.get("name", "")):
			if c not in "{}" and not Poster.FONT.has_char(c.unicode_at(0)):
				missing += c
	for kind: Dictionary in Data.news.kinds.values():
		for head: String in kind.heads:
			for c: String in head:
				if c not in "{}" and not Poster.FONT.has_char(c.unicode_at(0)):
					missing += c
	_check(unknown.is_empty(), "toutes les conditions portent sur un fait connu %s" % [unknown])
	_check(missing == "", "la police d'affiche couvre tous les titres %s" % missing)
	var sum: float = life.events.reduce(func(t: float, e: Dictionary) -> float: return t + e.get("money", 0.0), 0.0)
	_check(absf(sum) < 0.5, "les imprévus ne rapportent rien en moyenne : %.2f paie" % sum)
	_check(life.events.all(func(e: Dictionary) -> bool: return absf(e.get("money", 0.0)) <= 0.3), "ni ne ruinent personne")
	var steps: Callable = func(context: Dictionary) -> Array:
		career.cards.clear()
		Life.step(career, context)
		return career.cards.map(func(c: Dictionary) -> String: return c.id)
	career.player.wins = 1
	_check(steps.call({"fight": 1, "won": 1}) == ["victoire", "victoire"], "première victoire : une étape et un trophée")
	_check("victoire" not in steps.call({"fight": 1, "won": 1}), "une seule fois")
	life.chance = 1.0
	career.money = 0.0
	var ids: Dictionary = {}
	var free: Array = life.events.filter(func(e: Dictionary) -> bool: return Life.holds(e, Life.facts(career, {"fight": 1})))
	for i in free.size():
		steps.call({"fight": 1})
		ids[career.cards[-1].id] = true
	_check(ids.size() == free.size(), "%d imprévus vus une fois chacun avant de revenir" % ids.size())
	_check(career.money >= 0.0, "jamais de dette")
	for i in 80:
		steps.call({"work": 1})
	_check(career.journal.size() <= int(life.journal_kept), "le carnet reste court")
	life.chance = 0.0
	var loaded: Career = Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict())))
	_check(loaded.journal == career.journal and loaded.trophies == career.trophies and loaded.told == career.told, "carnet et trophées sont sauvegardés")
	# Une carrière d'avant : le passé est rangé sans bruit.
	var old: Dictionary = bytes_to_var(var_to_bytes(career.to_dict()))
	for key: String in ["cards", "journal", "told", "trophies", "steps"]:
		old.erase(key)
	loaded = Career.from_dict(old)
	_check(loaded.cards.is_empty() and Life.room(loaded).has("victoire") and loaded.told.has("victoire"), "une ancienne sauvegarde retrouve ses trophées sans défilé")
	_check(Life.tally(_ancestor()) == PackedInt32Array([40, 12, 21]), "le bilan écrit d'un ancien se relit")
	var end: Dictionary = career.retire()
	_check(end.entry.journal == career.journal and end.entry.farewell != "", "l'ancien garde son carnet")
	var heir: Career = Career.start(career.world, _identity(), end.coach, [_ancestor()] + end.lineage)
	var room: Dictionary = Life.room(heir)
	_check(room.victoire.name == "Jean Essai" and room.has("relais") and room.has("nation"), "l'élève hérite de la salle : %s" % [room.keys()])
	_check(heir.trophies.all(func(t: Dictionary) -> bool: return t.id != "victoire"), "sans regagner les mêmes trophées")
	life.chance = 0.34


func test_ecrans() -> void:
	if SaveGame.exists():
		DirAccess.remove_absolute(SaveGame.path)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	_check(main.screen is TitleScreen, "titre au démarrage")
	main.screen.new_requested.emit()
	await process_frame
	main.screen._on_start()
	for i in 2000:
		if main.screen is StoryScreen:
			break
		await process_frame
	_check(main.screen is StoryScreen and main.screen.scene == "intro", "création puis Rocco")
	main.load_career()
	await process_frame
	_check(main.screen is StoryScreen, "quitter pendant le dialogue ne le fait pas perdre")
	var lines: int = 0
	while main.screen is StoryScreen and lines < 99:
		# Un clic finit la réplique, le suivant passe à la prochaine.
		main.screen.advance()
		main.screen.advance()
		lines += 1
		await process_frame
	_check(lines == StoryScreen.data.scenes.intro.size() and main.screen is CampScreen, "au bout des répliques, le camp")
	_check(not SaveGame.read().career.arrival, "l'introduction ne se joue qu'une fois")
	for i in main.screen.TABS.size():
		main.screen.show_tab(i)
		await process_frame
	main.screen.show_tab(CampScreen.TROPHIES)
	for page in TrophyTab.ORDER:
		main.screen._body.get_child(0).select(page)
		await process_frame
	Life._show(main.career, {"art": "coupe", "title": "Essai", "text": "Essai", "effect": "", "trophy": true})
	await process_frame
	_check(main.screen._card == null, "dans la salle des trophées, les cartes attendent")
	main.screen.show_tab(3)
	for rubric: String in NewsTab.RUBRICS:
		main.screen._body.get_child(0).select(rubric)
		await process_frame
	_check(main.screen._card != null, "une carte se pose sur l'affiche")
	main.screen._card.closed.emit()
	await process_frame
	_check(main.career.cards.is_empty() and main.screen._card == null, "et se range")
	main.screen.show_tab(2)
	for scope in 4:
		for history in 2:
			main.screen._body.get_child(0).select(scope, history == 1)
			await process_frame
	main.screen._body.get_child(0).kept.stats = true
	for scope in 3:
		main.screen._body.get_child(0).select(scope)
		await process_frame
	main.career._note_meeting(main.career.offers[0].boxer, false, true, false)
	main.screen.show_tab(1)
	main.start_fight(main.career.offers[0])
	await process_frame
	_check(main.screen is FightScreen, "combat lancé")
	main.screen._skip()
	await process_frame
	if not main.screen._view._done:
		main.screen._skip()
	await process_frame
	main.screen.closed.emit()
	await process_frame
	_check(main.screen is CampScreen and main.career.recovery > 0.0, "retour du combat en récupération")
	_check(main.screen.tab == 1, "après un combat, l'onglet Combats reste ouvert")
	main.career.recovery = 0.0
	main.screen.work_requested.emit()
	await process_frame
	_check(main.career.shift > 0.0 and main.screen._view.stat == "travail", "au travail, l'affiche montre le déménagement")
	_check(main.screen.tab == 1, "au travail, l'onglet Combats reste ouvert")
	main.career.live(main.career.shift)
	_check(main.screen._notice.visible and main.screen._notice.text.contains("Paie"), "la paie est annoncée")
	main.load_career()
	await process_frame
	_check(main.screen is CampScreen, "reprise de la sauvegarde")
	main.career.best_merit = 1
	main.retire()
	await process_frame
	main.screen.next_requested.emit()
	await process_frame
	_check(main.screen is CreateScreen and main._coach > 0.0, "passage de flambeau")
	main._lineage = [_ancestor(), _ancestor().merged({"name": "Jean Ancien", "titles": {"nation": 2, "continent": 1, "world": 0}}, true)]
	main.start_career(_identity())
	await process_frame
	_check(main.screen is StoryScreen and main.screen.scene == "continent" and main.screen.coach_name == "Jean Ancien", "l'ancien passe les clés selon son plus haut titre")
	_check(not main._has_modal(), "l'annonce du mode auto attend la fin du dialogue")
	main.screen.close()
	await process_frame
	_check(main.screen is CampScreen and main._has_modal(), "puis elle s'affiche au camp")
	main.replay_intro()
	await process_frame
	_check(main.screen is StoryScreen and main.screen.scene == "intro" and main.screen.hero_name == "Émile Ancien", "l'introduction se revoit depuis l'accueil")
	main.screen.close()
	await process_frame
	_check(main.screen is TitleScreen and SaveGame.exists(), "sans toucher à la partie")
	var old: FileAccess = FileAccess.open(SaveGame.path, FileAccess.WRITE)
	old.store_var({"version": 1, "saved_at": 0.0})
	old.close()
	main.load_career()
	await process_frame
	_check(main.screen is CreateScreen and main.screen.notice != "", "une ancienne sauvegarde mène à une création expliquée")
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(SaveGame.path)


func test_mode_auto() -> void:
	var world: World = _world(8, 520)
	var second: Career = Career.start(world, _identity(), 0.0, [_ancestor()])
	_check(second.auto.news(second) == "fights", "les combats auto n'attendent pas la retraite")
	second.auto.launch()
	second.auto.wait = 0.0
	second.auto.patient = true
	second.auto.chance = 60
	for offer in second.offers:
		offer.chance = 0.5
	_check(second.auto.next_fight(second, 60.0).is_empty() and not second.auto.should_work(second), "sans combat à son goût, la version simple attend")
	second.offers[0].chance = 0.7
	_check(not second.auto.next_fight(second, 1.0).is_empty(), "et combat sans attendre la fin de l'entraînement")
	_check(second.auto.news(second) == "", "qui l'a trouvé seul n'a pas besoin d'annonce")
	var rookie: Career = Career.start(_world(8), _identity())
	var early: String = rookie.auto.news(rookie)
	rookie.player.wins = 2
	_check(early == "" and rookie.auto.news(rookie) == "fights", "l'auto se présente après deux combats")
	world.retire(second.player)
	var third: Career = Career.start(world, _identity(), 0.0, [_ancestor(), _ancestor()])
	var auto: AutoMode = third.auto
	_check(auto.news(third) == "train" and not auto.on, "deux retraites débloquent l'entraînement d'abord, à l'arrêt")
	for offer in third.offers:
		offer.chance = 0.5
		offer.belt = -1
	third.offers[0].chance = 0.595
	third.offers[0].purse = 100.0
	third.offers[1].chance = 0.9
	third.offers[1].purse = 50.0
	_check(auto.pick(third) == third.offers[0], "60 % affichés passent une barre à 60 %, et la grosse bourse l'emporte")
	third.offers[1].belt = 0
	_check(auto.pick(third) == third.offers[1], "un titre passe avant l'argent")
	third.offers[1].holder = 0
	third.player.belt = 0
	world.belts[0].next = world.week + 40
	_check(auto.pick(third) == third.offers[0], "mais défendre sa ceinture attend quand rien ne presse")
	world.belts[0].next = world.week + third.longest_weeks(third.offers[0])
	_check(auto.pick(third) == third.offers[1], "et passe devant quand un autre combat pourrait la faire perdre")
	third.offers[1].chance = 0.3
	_check(auto.pick(third) == third.offers[1], "même sous la barre")
	third.player.belt = -1
	third.offers[1].chance = 0.9
	third.offers[1].holder = -1
	third.offers[1].belt = -1
	var best: Dictionary = third.offers.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary:
		return b if world.rank_world(b.boxer) < world.rank_world(a.boxer) else a)
	for offer in third.offers:
		offer.fair = false
		offer.purse = 10.0 if offer == best else 100.0
		offer.chance = 0.9
	auto.climbing = true
	_check(auto.pick(third) == best, "au choix du joueur, le mieux classé passe avant l'argent")
	best.fair = true
	_check(auto.pick(third) != best, "sauf une affiche hors classement")
	best.fair = false
	auto.climbing = false
	_check(auto.pick(third) != best, "sinon, le meilleur pactole")
	for offer in third.offers:
		offer.chance = 0.5
	third.offers[0].chance = 0.595
	third.offers[0].purse = 100.0
	third.offers[1].chance = 0.9
	third.offers[1].purse = 50.0
	auto.climbing = true
	_check(auto.next_fight(third, 60.0).is_empty(), "en pause, rien ne part")
	auto.launch()
	auto.rest()
	_check(auto.next_fight(third, 14.9).is_empty() and not auto.next_fight(third, 0.2).is_empty(), "15 secondes entre deux combats")
	third.recovery = 5.0
	_check(auto.next_fight(third, 60.0).is_empty(), "jamais sans avoir récupéré")
	third.recovery = 0.0
	auto.patient = true
	_check(auto.next_fight(third, 60.0).is_empty(), "patient, il finit l'entraînement d'abord")
	auto.patient = false
	auto.chance = 95
	_check(auto.next_fight(third, 60.0).is_empty(), "aucune affiche au-dessus de la barre : pas de combat")
	auto.buying = true
	_check(not auto.should_work(third) and auto.is_stuck(third) and AutoMode.best_chance(third) == 90, "avant quatre retraites, il attend au lieu de travailler, et sait dire pourquoi")
	auto.buying = false
	auto.chance = 60
	_check(not auto.is_stuck(third), "un combat qui convient le débloque")
	auto.chance = 95
	auto.shift_chance(1)
	var top: int = auto.chance
	auto.shift_chance(-100)
	_check(top == 95 and auto.chance == 20, "la barre reste dans ses bornes")
	auto.buying = true
	third.money = 1e5
	_check(auto.shop(third, 60.0) < 0, "pas d'achat automatique avant quatre retraites")
	auto.wait = 0.0
	third.fight(third.offers[0], false)
	_check(auto.wait == Data.balance.auto.pause_seconds, "le compte à rebours repart après un combat")

	auto.told = 2
	third.recovery = 0.0
	var saved: Career = Career.from_dict(bytes_to_var(var_to_bytes(third.to_dict())))
	_check(saved.auto.to_dict() == auto.to_dict(), "les réglages sont sauvegardés")
	var end: Dictionary = third.retire()
	var past: Array = [_ancestor(), _ancestor(), _ancestor(), _ancestor()]
	var fifth: Career = Career.start(world, _identity(), 0.0, past, end.auto)
	_check(fifth.auto.on and fifth.auto.chance == 20 and fifth.auto.news(fifth) == "buy", "le boxeur suivant les garde, et débloque les achats")
	fifth.money = fifth.upgrade_cost(fifth.cheapest_upgrade())
	var bought: int = fifth.auto.shop(fifth, 60.0)
	fifth.recovery = 0.0
	fifth.auto.chance = 95
	fifth.auto.wait = 0.0
	fifth.auto.patient = false
	for offer in fifth.offers:
		offer.chance = 0.5
	_check(fifth.auto.should_work(fifth) and not fifth.auto.is_stuck(fifth), "avec les achats, il va aussi travailler")
	fifth.auto.buying = false
	_check(not fifth.auto.should_work(fifth) and fifth.auto.is_stuck(fifth), "sans les achats, jamais : il tournerait en rond")
	fifth.auto.buying = true
	fifth.offers[0].chance = 0.96
	_check(not fifth.auto.should_work(fifth), "ni quand un combat convient")
	fifth.offers[0].chance = 0.5
	var held: Dictionary = fifth.offers[0]
	held.belt = 0
	held.holder = 0
	fifth.player.belt = 0
	world.belts[0].next = world.week + fifth.work_weeks()
	_check(fifth.auto.pick(fifth) == held and not fifth.auto.should_work(fifth), "ni quand la mission coûterait sa ceinture")
	fifth.player.belt = -1
	_check(bought >= 0 and fifth.gear[bought] > 0 and fifth.money < 1.0, "il achète le moins cher")
	_check(fifth.auto.shop(fifth, 60.0) < 0, "sans argent, il n'achète rien")
	fifth.auto.pause()
	fifth.money = 1e5
	_check(fifth.auto.shop(fifth, 60.0) < 0, "en pause, il n'achète rien")
	var old: Dictionary = bytes_to_var(var_to_bytes(fifth.to_dict()))
	old.erase("auto")
	var restored: Career = Career.from_dict(old)
	_check(not restored.auto.on and restored.auto.news(restored) == "buy", "une ancienne sauvegarde reçoit le mode auto, en pause")
	_check(AutoMode.from_dict({"announced": 2}).told == 2 and AutoMode.from_dict({"announced": 0}).told == -1, "les annonces déjà vues ne reviennent pas")


func test_ecrans_auto() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var world: World = _world(9, 520)
	main.career = Career.start(world, _identity(), 0.0, [_ancestor()])
	main.show_camp()
	await process_frame
	_check(main._modal is AutoPanel and main._modal.news == "fights" and main._modal._patient.disabled
		and main._modal._patient.tooltip_text.contains("2 fois"), "l'auto se présente, l'entraînement grisé avec son info-bulle")
	main._modal.queue_free()
	await process_frame
	main.screen._auto.pressed.emit()
	await process_frame
	main.open_auto_settings()
	await process_frame
	main._modal._climbing.button_pressed = true
	_check(main.career.auto.climbing and main._modal._climbing.text.contains("mieux classé"), "la priorité se règle dès la première carrière")
	main._modal._climbing.button_pressed = false
	_check(not main.career.auto.climbing and main._modal._climbing.text.contains("pactole"), "et revient au meilleur pactole")
	main._modal.queue_free()
	await process_frame
	_check(main.career.auto.on and main.screen._auto.running, "un clic lance les combats auto")
	main.screen._auto.pressed.emit()
	_check(not main.career.auto.on, "un autre les arrête")
	world.retire(main.career.player)
	main.career = Career.start(world, _identity(), 0.0, [_ancestor(), _ancestor()])
	var career: Career = main.career
	main.show_camp()
	await process_frame
	_check(main._modal is AutoPanel and main._modal.news == "train", "le déblocage s'annonce")
	career.auto.launch()
	career.auto.wait = 0.0
	career.auto.chance = 20
	career.offers[0].chance = 0.9
	await process_frame
	_check(main.screen is CampScreen, "un panneau ouvert retient l'auto")
	main._modal.queue_free()
	await process_frame
	await process_frame
	_check(main.screen is FightScreen and main.screen.auto_close > 0.0, "l'auto lance le combat")
	main.screen.auto_close = 0.05
	main.screen._skip()
	await process_frame
	if main.screen is FightScreen and not main.screen._view._done:
		main.screen._skip()
	await create_timer(0.3).timeout
	_check(main.screen is CampScreen and career.recovery > 0.0, "le résumé se referme seul")
	_check(not main._has_modal(), "le déblocage ne s'annonce qu'une fois")
	career.recovery = 0.0
	career.auto.chance = 95
	career.auto.wait = 0.0
	for offer in career.offers:
		offer.chance = 0.5
	await process_frame
	await process_frame
	_check(career.shift == 0.0 and main.screen._auto.text == "Auto en attente" and main.screen._status.text.contains("95 %")
		and main.screen._status.text.contains("le meilleur combat"), "sans combat à son goût, l'auto dit pourquoi il attend")
	career.lineage.append_array([_ancestor(), _ancestor()])
	career.auto.told = 9
	await process_frame
	_check(career.shift == 0.0 and main.screen._status.text.contains("achat auto"), "après quatre retraites, il propose l'achat auto")
	career.auto.buying = true
	await process_frame
	await process_frame
	_check(career.shift > 0.0 and main.screen is CampScreen, "qui l'envoie aussi travailler")
	career.cards.clear()
	for i in 3:
		Life._show(career, {"id": "essai", "art": "coupe", "title": "Essai", "text": "Essai", "effect": "", "trophy": true})
	if main.screen._card != null:
		main.screen._clear_card()
	await process_frame
	await process_frame
	main.screen._card.all_closed.emit()
	await process_frame
	_check(career.cards.is_empty() and main.screen._card == null, "tout passer range toutes les cartes")
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(SaveGame.path)


## Les défis de carrière, demandés par le directeur créatif pour la 1.6.
func test_defis() -> void:
	var arts: Array = []
	for code in Lang.CODES:
		for dare: Dictionary in Data.read("dares", code).list:
			if dare.name.length() > 24 or dare.line.length() > 80 or dare.done.length() > 70:
				arts.append("%s %s" % [code, dare.name])
	_check(arts.is_empty(), "noms, phrases et réussites tiennent sur un téléphone %s" % [arts])
	var world: World = _world(61, 104)
	var career: Career = Career.start(world, _identity())
	var ids: Callable = func() -> Array: return Dares.shown(career).map(func(o: Dictionary) -> String: return o.id)
	_check(ids.call() == ["consigne", "gala", "serie"], "trois défis dès le départ")
	_check(Dares.shown(career).all(func(o: Dictionary) -> bool: return Dares.progress(o) == 0.0), "tous à zéro")
	career.enter(career.offers[0], false)
	career.settle()
	_check("consigne" in ids.call(), "un combat sans consigne ne suffit pas")
	career.recovery = 0.0
	career.enter(career.offers[0], false)
	career.order("knockout", 10.0, false)
	career.cards.clear()
	var outcome: Dictionary = career.settle()
	_check(career.dares.done.has("consigne") and outcome.dares.size() >= 1 and career.recovery == 0.0, "changer de consigne relève le premier et offre la récupération")
	_check(career.cards.any(func(c: Dictionary) -> bool: return c.has("dare") and c.effect == "Récupération offerte"), "une carte l'annonce")
	_check(ids.call().size() == 3 and "consigne" not in ids.call(), "un autre prend sa place : %s" % [ids.call()])
	Lang.use("en")
	career.retell()
	_check(career.cards.any(func(c: Dictionary) -> bool: return c.title == "Plan B" and c.effect == "Free recovery"), "la carte se lit en anglais")
	Lang.use("fr")
	career.retell()
	# Le premier gala, gratuit : perdu ou gagné, il compte, et le défi paie.
	career.steps = 6
	career.refresh_offers()
	var money: float = career.money
	outcome = career.settle() if not career.bout.is_empty() else career.fight(career.offers[0], false)
	_check(outcome.offer.has("special") and career.dares.done.has("gala") and career.money > money + outcome.purse, "le premier gala paie son défi")
	# Au camp sur PC, titre et défis compris, tout tient, même avec un long nom de pays et la retraite en vue.
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.career = career
	career.arrival = false
	career.cards.clear()
	var shape: Vector2i = root.size
	root.size = Vector2i(1280, 720)
	var home: int = career.player.country
	var long: int = 0
	for i in Data.countries.size():
		if Data.countries[i].of.length() > Data.countries[long].of.length():
			long = i
	var weeks: int = career.world.week
	for ripe in [false, true]:
		career.player.country = long
		career.world.week = weeks + (52 * 17 if ripe else 0)
		main.show_camp()
		for i in 3:
			await process_frame
		var body: Control = main.screen._body
		_check(body.get_combined_minimum_size().y <= body.size.y and body.get_global_rect().end.y <= 720.0, "le camp tient sous les défis (%d sur %d, bas à %d, retraite %s)" % [body.get_combined_minimum_size().y, body.size.y, body.get_global_rect().end.y, career.can_retire()])
	career.player.country = home
	career.world.week = weeks
	root.size = shape
	main.queue_free()
	# Chaque condition, une à une.
	var facts: Dictionary = {"won": 1, "ko_won": 0, "gala": 0, "switches": 0, "brave": 1, "odds": 50, "health": 0.5, "sponsored": 0, "ranked": 1}
	var alone: Callable = func(id: String, changes: Dictionary) -> bool:
		career.dares.done.erase(id)
		career.dares.open = [Dares._open(career, Dares.find(id))]
		Dares._step(career, facts.merged(changes, true))
		return career.dares.done.has(id)
	_check(not alone.call("outsider", {}) and not alone.call("outsider", {"odds": 49, "brave": 0}) and alone.call("outsider", {"odds": 49}), "l'outsider : sous 50 %, sans prudence")
	_check(not alone.call("points", {"ko_won": 1}) and not alone.call("points", {"won": 0}) and alone.call("points", {}), "aux points")
	_check(not alone.call("fil", {}) and not alone.call("fil", {"health": 0.2, "won": 0}) and alone.call("fil", {"health": 0.2}), "sur le fil")
	_check(not alone.call("sponsor", {}) and alone.call("sponsor", {"sponsored": 1}), "avec un sponsor")
	_check(not alone.call("grade", {}) and alone.call("grade", {"promoted": 1}), "un grade de plus")
	career.dares = {"open": [Dares._open(career, Dares.find("serie"))], "done": []}
	for i in 3:
		Dares._step(career, facts)
	_check(Dares.progress_text(career.dares.open[0]) == "K.-O. 0 / 1", "trois victoires sans K.-O. : il en manque un")
	Dares._step(career, facts.merged({"ko_won": 1, "ranked": 0}, true))
	_check(career.dares.done.is_empty(), "celui d'une kermesse ne compte pas")
	Dares._step(career, facts.merged({"ko_won": 1}, true))
	_check(career.dares.done == ["serie"], "un vrai, et c'est gagné")
	career.dares = {"open": [Dares._open(career, Dares.find("remontee"))], "done": ["points", "outsider"]}
	var climb: Dictionary = career.dares.open[0]
	_check(climb.from >= 15 and Dares.goal_text(career, climb) == "Gagner 10 places au classement de France", "la remontée part du rang au pays")
	climb.from = climb.now + 10
	Dares._step(career, {})
	_check(career.dares.done.has("remontee"), "dix places, et c'est gagné")
	# Rangés dans la sauvegarde, puis dans la lignée.
	var loaded: Career = Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict())))
	_check(loaded.dares == career.dares, "les défis sont sauvegardés")
	var old: Dictionary = bytes_to_var(var_to_bytes(career.to_dict()))
	old.erase("dares")
	loaded = Career.from_dict(old)
	_check(Dares.shown(loaded).size() == 3 and not Dares.shown(loaded).any(func(o: Dictionary) -> bool: return o.id == "gala"), "une partie d'avant reçoit trois défis possibles")
	career.dares.done.append_array(["consigne", "gala"])
	var heir: Career = Career.start(world, _identity(), 0.0, career.retire().lineage)
	var given: Array = Dares.shown(heir).map(func(o: Dictionary) -> String: return o.id)
	_check(given.size() == 3 and "serie" in given and "consigne" not in given and "gala" not in given, "l'élève en a d'autres : %s" % [given])
	heir.dares = {"open": [], "done": Dares.data.list.map(func(d: Dictionary) -> String: return d.id)}
	Dares.deal(heir)
	_check(Dares.shown(heir).is_empty(), "tous relevés, plus rien à l'affiche")


## Le bilan de la séance auto : dans un coin, sans rien retenir.
func test_seance_auto() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.career = Career.start(_world(62, 60), _identity())
	var career: Career = main.career
	career.auto.told = 9
	main.show_camp()
	await process_frame
	_check(not main.screen._tally.visible, "rien avant l'auto")
	career.fight(career.offers[0], false)
	_check(career.auto.session.is_empty(), "un combat à la main ne compte pas")
	career.auto.launch()
	career.auto.wait = 999.0
	var money: float = career.money
	career.recovery = 0.0
	var won: int = int(career.fight(career.offers[-1], false).won)
	var s: Dictionary = career.auto.session
	_check(s.fights == 1 and s.wins == won and s.money > 0.0 and s.money <= career.money - money + 0.01 + 100.0, "l'auto note son combat")
	career.recovery = 0.0
	career.work()
	career.live(career.shift)
	_check(career.auto.session.shifts == 1, "et sa mission")
	career.auto.wait = 999.0
	await process_frame
	var tally: AutoTally = main.screen._tally
	_check(tally.visible and tally._bouts.text.contains("1 combat, ") and tally._bouts.text.contains("1 mission") and not main._has_modal(), "le bilan se pose dans le coin")
	_check(main.screen._view.get_rect().encloses(tally.get_rect()) and main.screen.picture().position.y >= tally.get_rect().end.y, "sur l'affiche, au propre")
	tally.pressed.emit()
	await process_frame
	_check(not tally._lines.visible and tally.visible, "un clic le plie")
	main.screen.show_tab(CampScreen.TROPHIES)
	await process_frame
	_check(not tally.visible, "il laisse la place à la vitrine")
	career.auto.pause()
	main.screen.show_tab(0)
	await process_frame
	_check(tally.visible, "l'auto arrêté, le bilan reste à lire")
	career.recovery = 0.0
	career.fight(career.offers[0], false)
	await process_frame
	_check(not tally.visible, "jusqu'à ce que le joueur reprenne la main")
	career.auto.launch()
	career.recovery = 0.0
	career.fight(career.offers[0], false)
	var heir: Career = Career.start(career.world, _identity(), 0.0, career.retire().lineage, career.auto)
	_check(heir.auto.session.is_empty(), "un nouveau boxeur repart d'une séance vide")
	main.career = null
	main.queue_free()
	await process_frame
	if SaveGame.exists():
		DirAccess.remove_absolute(SaveGame.path)


## Sur téléphone, rien ne sort de l'écran par le côté, et chaque bouton se touche au doigt.
func test_telephone() -> void:
	var before: Vector2i = root.size
	Phone.forced = true
	for shape: Vector2i in [Vector2i(360, 640), Vector2i(412, 860), Vector2i(844, 390), Vector2i(667, 331)]:
		for code in Lang.CODES:
			Lang.use(code)
			root.size = shape
			await _phone_tour("%d × %d, %s" % [shape.x, shape.y, code])
	Lang.use("fr")
	# Tourner le téléphone garde le nom tiré au hasard, puis le combat en cours.
	root.size = Vector2i(412, 860)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._prepare_world()
	main.show_create()
	await process_frame
	var drawn: String = main.screen._name.text
	root.size = Vector2i(844, 390)
	await process_frame
	await process_frame
	_check(Phone.on and not Phone.tall and main.screen._name.text == drawn, "tourner le téléphone garde le nom")
	main.career = Career.start(_world(9, 520), _identity(), 0.0, [])
	main.career.auto.told = 9
	main.show_camp()
	main.start_fight(main.career.offers[0])
	var fight: FightScreen = main.screen
	root.size = Vector2i(412, 860)
	await process_frame
	await process_frame
	_check(Phone.tall and main.screen == fight and fight._view.size.x == 600.0, "et le combat en cours")
	fight._view.skip()
	root.size = Vector2i(844, 390)
	await process_frame
	await process_frame
	_check(main.screen == fight and fight._summary.get_meta("page") == [true, false], "et son résumé")
	Phone.forced = false
	root.size = before if before.x > before.y else Vector2i(1280, 720)
	await process_frame
	_check(not Phone.on and root.content_scale_size == Vector2i(1280, 720), "un PC garde sa mise en page")
	main.queue_free()
	await process_frame
	if SaveGame.exists():
		DirAccess.remove_absolute(SaveGame.path)


func _phone_tour(label: String) -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var wrong: Array = []
	await _spill(main, "accueil", wrong)
	UpdateCheck.newer = "9.10.12"
	main.screen.show_update()
	UpdateCheck.newer = ""
	await _spill(main, "mise à jour", wrong)
	main._open(UpdatePanel.new())
	await _spill(main, "annonce de mise à jour", wrong)
	main._modal.free()
	main.toggle_settings()
	await _spill(main, "réglages", wrong)
	main.open_trouble()
	await _spill(main, "souci", wrong)
	main._modal.queue_free()
	main.show_create()
	await _spill(main, "création", wrong)
	var who: Dictionary = _identity().merged({"first_name": "Maximilien", "last_name": "Vandenberghe"}, true)
	main.career = Career.start(_world(82, 60), who, 0.0, [_ancestor(), _ancestor()])
	main._lineage = main.career.lineage
	var career: Career = main.career
	career.auto.told = 9
	career.money = 987654.0
	_court_all(career)
	main.show_arrival()
	await _spill(main, "arrivée", wrong)
	career.arrival = false
	main.show_camp()
	Sponsors.sign(career, "sardines")
	career.deal.merge({"left": 0, "earned": 98765.0, "last": {"paid": true, "prime": 12345.0}}, true)
	for i in main.screen.TABS.size():
		main.screen.show_tab(i)
		await _spill(main, "onglet %d" % i, wrong)
	var plain: Array = career.offers.duplicate()
	career.offers.assign([Specials.offer(career, Specials.find("ours")), Specials.offer(career, Specials.find("mamie"))])
	main.screen.show_tab(1)
	await _spill(main, "affiches spéciales", wrong)
	career.offers.assign(plain)
	main.screen.show_tab(2)
	for scope in 4:
		main.screen._body.get_child(0).select(scope, scope == 1)
		await _spill(main, "classement %d" % scope, wrong)
	await _callout_tour(main, _spill.bind(wrong))
	main.screen.show_tab(4)
	for page in TrophyTab.ORDER:
		main.screen._body.get_child(0).select(page)
		await _spill(main, "trophées %d" % page, wrong)
	main.screen.show_tab(0)
	career.cards.clear()
	for i in 3:
		Life._show(career, {"id": "essai", "art": "coupe", "title": "Essai", "text": "Essai", "effect": "Essai", "trophy": true})
	await process_frame
	await _spill(main, "carte", wrong)
	main.open_auto_settings("train")
	await _spill(main, "auto", wrong)
	main._modal.queue_free()
	for at in [0, 3, 6]:
		career.dares.open = Dares.data.list.slice(at, at + 3).map(func(d: Dictionary) -> Dictionary: return Dares._open(career, d))
		main.screen.show_tab(0)
		await _spill(main, "défis %d" % at, wrong)
		main.open_dares()
		await _spill(main, "panneau des défis %d" % at, wrong)
		main._modal.queue_free()
	career.auto.session = {"fights": 142, "wins": 131, "shifts": 112, "money": 98765432.0, "from": 4000, "folded": false}
	career.auto.lasted = 40000.0
	await _spill(main, "séance auto", wrong)
	career.auto.clear_session()
	main.open_word()
	await _spill(main, "mot de Rocco", wrong)
	main._word.free()
	main.open_news(WhatsNew.data)
	await _spill(main, "nouveautés", wrong)
	main._modal.queue_free()
	await _share_tour(main, _spill.bind(wrong))
	main.start_fight(career.offers[0])
	await _spill(main, "combat", wrong)
	main.screen._view.skip()
	await _spill(main, "résumé", wrong)
	main.screen.closed.emit()
	await process_frame
	main.retire()
	await _spill(main, "adieux", wrong)
	_check(wrong.is_empty(), "%s : tout tient dans la largeur %s" % [label, wrong.slice(0, 6)])
	main.queue_free()
	await process_frame


## Provoquer : le panneau, toutes ses réponses et le combat obtenu.
func _callout_tour(main: Control, inspect: Callable) -> void:
	var career: Career = main.career
	var foe: Boxer = career.world.by_id[career.world.belts[career.world.belts_for(career.player)[1]].holder]
	main.open_callout(foe)
	await inspect.call(main, "provoquer")
	career.call_week = career.world.week
	main.open_callout(foe)
	await inspect.call(main, "provoquer trop tôt")
	for lines: Array in [Callouts.data.accepts] + Callouts.data.refusals.values():
		for line: String in lines:
			main.open_callout(foe, {"accepted": lines == Callouts.data.accepts, "line": line})
			await inspect.call(main, "réponse")
	main._modal.free()
	Callouts._sign(career, foe, career.world.week + 20)
	for i in [2, 1]:
		main.screen.show_tab(i)
		await inspect.call(main, "combat accepté, onglet %d" % i)
	career.offers.pop_front()
	career.call_week = -1


## Bilan d'absence, code et affiche, passés à la même inspection que les autres écrans.
func _share_tour(main: Control, inspect: Callable) -> void:
	var report: Dictionary = {"seconds": 50 * 3600.0, "gains": [12.3, 0.0, 4.0, 5.0, 6.0, 107.8], "pay": 4870.0, "promoted": true}
	main._open_report(report)
	await inspect.call(main, "absence")
	SaveGame.write(main.career)
	main.open_saves()
	await inspect.call(main, "code")
	SaveGame.set_aside()
	main.toggle_settings()
	main.toggle_settings()
	await inspect.call(main, "réglages, avec une carrière effacée")
	main.open_erased()
	await inspect.call(main, "carrière effacée")
	main.ask_new_career()
	await inspect.call(main, "nouvelle carrière")
	main._modal.queue_free()
	main.open_word(BackupWord.new())
	await inspect.call(main, "rappel de sauvegarde")
	main._word.free()
	main.open_saves()
	for refusal in SavePanel.REFUSALS + SavePanel.FILE_REFUSALS:
		main._modal._show_choice(Lang.t(refusal))
		await inspect.call(main, "refus")
	main.receive_code(SaveGame.to_code())
	await inspect.call(main, "code lu")
	var panel: SharePanel = SharePanel.new()
	panel.image = Image.create_empty(108, 135, false, Image.FORMAT_RGB8)
	panel.file = "essai.jpg"
	main._open(panel)
	await inspect.call(main, "affiche")
	main._modal.queue_free()
	await process_frame


## Ajoute à wrong ce qui dépasse sur le côté, et les boutons trop petits pour un doigt.
func _spill(main: Control, where: String, wrong: Array) -> void:
	await process_frame
	await process_frame
	var wide: float = root.get_visible_rect().size.x
	var who_: String = main.career.player.full_name() if main.career != null else ""
	for c: Control in main.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or not (c is Label or c is BaseButton or c is PanelContainer):
			continue
		var area: Rect2 = c.get_global_rect()
		if area.position.x < -1.0 or area.end.x > wide + 1.0:
			wrong.append("%s : %s dépasse, %s" % [where, c.get("text") if c.get("text") else c.get_class(), area])
		elif (c is Label or c is Button) and c.clip_text and c.text != who_ and _width(c, c.text) > area.size.x + 1.0 \
				and (c is Button or c.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING):
			wrong.append("%s : « %s » coupé, %d sur %d" % [where, c.text, _width(c, c.text), area.size.x])
		elif c is BaseButton and minf(area.size.x, area.size.y) < 35.0:
			wrong.append("%s : bouton %s trop petit, %s" % [where, c.text, area.size])


func test_sons() -> void:
	var d: Dictionary = Sound.data
	var missing: Array = []
	var files: Array = ["foule"]
	for id: String in d.sounds:
		files.append(d.sounds[id].get("file", id))
	for list: Array in d.moods.values():
		files.append_array(list)
	for file: String in files:
		if not ResourceLoader.exists("res://assets/audio/%s.ogg" % file) and not ResourceLoader.exists("res://assets/audio/%s.wav" % file):
			missing.append(file)
	_check(missing.is_empty(), "chaque son a son fichier %s" % [missing])
	var unknown: Array = []
	var silent: Array = []
	for stat: String in Data.stat_ids + ["travail"]:
		var wanted: int = Data.work.jobs.size() if stat == "travail" else Data.equipment.tiers.size()
		if d.training[stat].size() != wanted:
			silent.append(stat)
		for beats: Array in d.training[stat]:
			if beats.is_empty():
				silent.append(stat)
			for beat: Dictionary in beats:
				if not d.sounds.has(beat.sound):
					unknown.append(beat.sound)
	_check(silent.is_empty() and unknown.is_empty(), "un bruit connu par palier et par métier %s %s" % [silent, unknown])

	Sound.play("clic")
	Sound.mood("combat")
	Sound.training("force", 0, 0.0, 9.0)
	_check(Sound.node() == null, "sans nœud, les appels ne font rien")
	Sound.path = "user://tests_son.cfg"
	DirAccess.remove_absolute(Sound.path)
	var host: Node = Node.new()
	root.add_child(host)
	Sound.start(host)
	await process_frame
	var sound: Sound = Sound.node()
	Sound.history.clear()
	for i in 50:
		Sound.play("paie")
	_check(Sound.history.size() == 1, "cinquante paies d'affilée ne sonnent qu'une fois")
	Sound.history.clear()
	var button: Button = Button.new()
	host.add_child(button)
	button.pressed.emit()
	_check("clic" in Sound.history, "un bouton clique sans rien demander")
	Sound.history.clear()
	Sound.training("force", 1, 1.0, 1.05)
	var before: int = Sound.history.size()
	Sound.training("force", 1, 1.05, 1.1)
	_check(before == 0 and "hache" in Sound.history, "la hache sonne à l'instant du coup")

	sound._wish = "camp_1"
	sound._follow_mood(0.02)
	var tracks: Dictionary = {}
	for i in 300:
		# À ×300, une mission dure moins d'une seconde.
		sound._wish = "travail" if (i / 20) % 2 == 0 else "camp_1"
		sound._follow_mood(0.02)
		tracks[sound._track] = true
	_check(tracks.keys() == ["systeme_d"], "à ×300, la musique ne change pas à chaque mission %s" % [tracks.keys()])
	for i in 200:
		sound._wish = "travail"
		sound._follow_mood(0.02)
	_check(sound._track == "travail", "une vraie mission a sa musique")
	for i in 200:
		sound._wish = "camp_1"
		sound._follow_mood(0.02)
	_check(sound._track == "systeme_d" and sound._played > 5.0, "de retour au camp, le morceau reprend où il en était")
	sound._played = 1e6
	sound._wish = "camp_1"
	sound._follow_mood(0.02)
	_check(sound._track == "titre", "un long séjour fait tourner les morceaux")

	sound.set_volume("music", 0.3)
	sound.set_volume("effects", 0.0)
	sound.set_muted(true)
	_check(AudioServer.is_bus_mute(0) and AudioServer.is_bus_mute(AudioServer.get_bus_index("effects")), "couper et mettre à zéro rendent muet")
	sound.volumes = {}
	sound.muted = false
	sound._load_settings()
	_check(is_equal_approx(sound.volumes.music, 0.3) and sound.volumes.effects == 0.0 and sound.muted, "les réglages sont gardés")
	# Deux réglages d'avant la 1.6 : gardés, le curseur montre le plus fort, et le bouger règle les deux.
	var older: ConfigFile = ConfigFile.new()
	older.set_value("son", "effects", 0.0)
	older.set_value("son", "training", 0.6)
	older.save(Sound.path)
	sound._load_settings()
	_check(sound.volumes.effects == 0.0 and is_equal_approx(sound.volumes.training, 0.6) and is_equal_approx(sound.knob("effects"), 0.6), "deux réglages d'avant restent tels quels")
	sound.set_volume("effects", 0.0)
	_check(sound.knob("effects") == 0.0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("training")), "un seul curseur coupe aussi l'entraînement")
	sound.set_muted(false)
	sound._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var away: bool = AudioServer.is_bus_mute(0)
	sound._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_check(away and not AudioServer.is_bus_mute(0), "en arrière-plan le jeu se tait, puis reprend")
	host.queue_free()
	await process_frame
	_check(Sound.node() == null, "le nœud parti, tout se tait")
	DirAccess.remove_absolute(Sound.path)


func test_histoire() -> void:
	var d: Dictionary = StoryScreen.data
	var cued: Array = StoryScene.CUES.map(func(c: Array) -> String: return c[0])
	var known: Array = cued + ["seat", "carry", "guard", "enter"]
	var wrong: Array = []
	for scene: String in d.scenes:
		for line: Dictionary in d.scenes[scene]:
			if not line.who in ["", "coach", "hero"] or (line.has("act") and not line.act in known) or line.text == "":
				wrong.append(line)
	_check(wrong.is_empty(), "chaque réplique a une voix et un geste connus %s" % [wrong])
	_check(StoryScene.CUES.all(func(c: Array) -> bool: return Sound.data.sounds.has(c[2])), "chaque geste a son bruit")
	var view: StoryView = StoryView.new()
	view.say({"who": "coach", "act": "jab"})
	view.clock = 0.1
	_check(view._story._bounce(0.1) >= 0.0 and view.since("jab") < 0.0, "Rocco fait rebondir sa balle, puis la rattrape avant de boxer")
	view.clock = 1.5
	_check(view._story._bounce(1.5) < 0.0 and view.since("jab") > 0.0, "et boxe les mains libres")
	view.say({"who": "hero"})
	_check(view._story._bounce(1.6) < 0.0, "il garde la balle en main quand l'autre parle")
	view.free()
	_check(d.scenes.keys() == d.scene_names.keys(), "cinq scènes, toutes accessibles en relecture")
	_check(StoryScreen.scene_of({}) == "none" and StoryScreen.scene_of({"nation": 3, "continent": 0, "world": 0}) == "nation"
		and StoryScreen.scene_of({"nation": 1, "continent": 1, "world": 1}) == "world", "la scène suit le plus haut titre")


## L'entraîneur : une place dans chaque affiche, des répliques qui tiennent dans leur bulle.
func test_entraineur() -> void:
	var placed: bool = Data.stat_ids.all(func(s: String) -> bool: return CornerScene.PLACES[s].size() == Data.equipment.tiers.size())
	_check(placed and CornerScene.PLACES.travail.size() == Data.work.jobs.size(), "une place à chaque palier et à chaque métier")
	var wrong: Array = []
	for code in Lang.CODES:
		for line: String in _strings(Data.read("coach", code)):
			var rows: PackedStringArray = CornerScene.rows_of(line)
			if rows.size() > 3 or " ".join(rows) != line:
				wrong.append(line)
			for letter in line:
				if not Poster.FONT.has_char(letter.unicode_at(0)):
					wrong.append(letter)
	_check(wrong.is_empty(), "chaque réplique tient en trois lignes %s" % [wrong])
	_check(["rocco", "none", "nation", "continent", "world", "capped", "wake", "won", "lost", "work"].all(func(k: String) -> bool: return CornerScene.data.lines[k].size() > 3), "une voix par palmarès et par événement")
	var career: Career = Career.start(_world(5, 60), _identity(), 0.0, [])
	_check(StoryScreen.coach_of(career) == StoryScreen.data.rocco.look and CornerScene.voice_of(career.lineage) == "rocco", "Rocco pour le premier boxeur")
	var look: Dictionary = {"hair": 2, "face": 1, "shorts": 0, "color": 3, "tone": 5, "tint": 4}
	career.lineage = [_ancestor(), _ancestor().merged({"look": look, "titles": {"nation": 2, "continent": 1, "world": 0}}, true)]
	var coach: Dictionary = StoryScreen.coach_of(career)
	_check(coach.tone == 5 and coach.hair == 2 and coach.outfit.old and not look.has("outfit"), "puis l'ancien, avec sa peau et des cheveux blancs")
	_check(CornerScene.voice_of(career.lineage) == "continent", "qui parle selon son plus haut titre")
	career.auto.told = 9
	var camp: CampScreen = CampScreen.new()
	camp.career = career
	camp.colors = Poster.palette()
	camp.bout = {"won": false, "wounds": {"face": 0.6, "body": 0.2}}
	career.recovery = 60.0
	root.add_child(camp)
	await process_frame
	await process_frame
	var view: TrainingView = camp._view
	_check(view.stat == "salle" and view.corner.line_ in CornerScene.data.lines.lost, "après un combat, la vieille salle")
	_check(view.kin.size() == 2 and view.belts.nation == 3 and view.belts.continent == 1, "les anciens au mur, leurs ceintures en vitrine")
	camp._after_choice()
	await process_frame
	await process_frame
	_check(view.stat == Data.stat_ids[career.training], "choisir une stat renvoie à l'entraînement")
	career.player.stats[0] = career.stat_cap(0)
	await process_frame
	await process_frame
	_check(view.corner.line_ in CornerScene.data.lines.capped, "un plafond atteint le fait sauter de joie")
	view.corner.tick(CornerScene.data.times.sleep + 1.0)
	_check(view.corner.is_asleep(), "le joueur parti, il s'endort")
	view._input(InputEventMouseMotion.new())
	_check(view.corner.is_asleep(), "bouger la souris ne suffit pas")
	for i in 4:
		await process_frame
	var bed: Rect2 = view.corner.spot_of_sleeper()
	_click(view, Vector2(bed.end.x + 200.0, bed.position.y))
	_check(not view.corner.is_asleep() and career.feats.get("woken", 0) == 0, "cliquer ailleurs le réveille, sans plus")
	view.corner.tick(CornerScene.data.times.sleep + 1.0)
	_click(view, bed.get_center())
	_check(career.feats.get("woken", 0) == 1 and Life.room(career).has("secret_reveil"), "le toucher en pleine sieste révèle un secret")
	var woken: String = view.corner.line_
	_click(view, bed.get_center())
	_check(career.feats.get("woken", 0) == 1, "éveillé, il ne compte plus")
	for i in 10:
		_check(not Life.room(career).has("secret_caresses"), "caresse %d" % (i + 1))
		_click(view, view.turtle.get_center())
	_check(career.feats.get("petted", 0) == 10 and Life.room(career).has("secret_caresses"), "dix caresses à Gisèle")
	_check(woken in CornerScene.data.lines.wake and view.corner.line_ in CornerScene.data.lines.wake, "et se réveille en sursaut")
	for age in 7:
		view.kin = range(age).map(func(_i: int) -> Dictionary: return look)
		view._shown = ""
		camp._rest = 9.0
		await process_frame
		await process_frame
	camp.queue_free()
	await process_frame


## Un clic tel que Godot le distribue : d'abord à tous, puis au dessin visé.
func _click(view: TrainingView, at: Vector2) -> void:
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	view._input(press)
	view._gui_input(press)


## Les trophées secrets : leur condition, l'affiche, et ce qui passe d'un boxeur à l'autre.
func test_secrets() -> void:
	var list: Array = Data.hidden.trophies
	_check(list.size() == 10 and range(1, 11).all(func(n: int) -> bool: return list.any(func(t: Dictionary) -> bool: return t.rare == n)), "dix secrets, dix rangs de rareté")
	var long: Array = []
	for code in Lang.CODES:
		for t: Dictionary in Data.read("hidden", code).trophies:
			if t.name.length() > 24 or t.text.length() > 80 or t.hint.length() > 70:
				long.append(t.name)
	_check(long.is_empty(), "des textes courts %s" % [long])
	var career: Career = Career.start(_world(72, 104), _identity())
	var has: Callable = func(id: String) -> bool: return Life.room(career).has("secret_" + id)
	_check(Life.found(career).is_empty(), "rien au départ")
	var politeness: Dictionary = Life.trophy_of("secret_politesse").below
	var flash: Dictionary = Life.trophy_of("secret_eclair").below
	var near: Dictionary = {"fight": 1, "won": 1, "ko_won": 1, "health": politeness.health, "seconds": flash.seconds, "switches": 4}
	var spent: Dictionary = {"health": politeness.health - 0.01}
	var quick: Dictionary = {"seconds": flash.seconds - 0.1}
	Life.step(career, near)
	_check(Life.found(career).is_empty(), "à la limite, toujours rien")
	Life.step(career, near.merged({"won": 0, "lost": 1, "ko_won": 0}, true).merged(spent, true).merged(quick, true))
	_check(Life.found(career).is_empty(), "ni en perdant")
	Life.step(career, near.merged(quick, true))
	_check(has.call("eclair") and career.cards.any(func(c: Dictionary) -> bool: return c.get("hidden", false)), "un K.-O. éclair")
	Life.step(career, near.merged({"ko_won": 0}, true).merged(spent, true))
	_check(has.call("politesse"), "une victoire sur un fil")
	_check(Career._switches([[1.0, "careful"], [2.0, "careful"], [3.0, "normal"], [4.0, "knockout"]]) == 3 and Career._switches([[1.0, "normal"]]) == 0, "les changements de consigne se comptent sans les répétitions")
	career.offers.assign([Specials.offer(career, Specials.find("ours"))])
	career.offers[0].free = true
	career.enter(career.offers[0])
	for i in 5:
		career.order(["careful", "knockout"][i % 2], i * 0.5)
	career.bout.result.winner = 1
	career.settle()
	_check(has.call("girouette") and has.call("accueil"), "cinq consignes, et le premier gala perdu")
	for i in 5:
		_check(not has.call("missions"), "mission %d" % (i + 1))
		career.recovery = 0.0
		career.work()
		career.live(career.shift)
	_check(has.call("missions"), "cinq missions de suite")
	career.live_offline(11.9 * 3600.0)
	_check(not has.call("absence"), "presque une nuit")
	career.live_offline(12.0 * 3600.0)
	_check(has.call("absence"), "une demi-journée d'absence")
	career.deal = {"id": "sardines", "left": 1, "fights": 4, "earned": 0.0, "last": {}}
	Life.award(career)
	_check(not has.call("sardines"), "un contrat en cours")
	career.deal.left = 0
	Life.award(career)
	_check(has.call("sardines"), "un contrat tenu")
	var loaded: Career = Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict())))
	_check(loaded.feats == career.feats and Life.found(loaded).size() == 7, "tout est sauvegardé")
	var ranks: Array = Life.found(career).map(func(t: Dictionary) -> int: return t.rare)
	_check(range(1, ranks.size()).all(func(i: int) -> bool: return ranks[i] < ranks[i - 1]), "le plus rare d'abord")
	Lang.use("en")
	career.retell()
	var told: Array = career.cards.filter(func(c: Dictionary) -> bool: return c.id == "secret_absence")
	_check(told.size() == 1 and told[0].title == Life.trophy_of("secret_absence").name and told[0].title != Data.read("hidden", "fr").trophies[8].name, "la carte suit la langue")
	Lang.use("fr")
	var titled: Career = Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict())))
	titled.titles_won.nation = 1
	_check(not titled.retire().entry.trophies.any(func(t: Dictionary) -> bool: return t.id == "secret_depart"), "raccrocher avec un titre ne révèle rien")
	var end: Dictionary = career.retire()
	var heir: Career = Career.start(career.world, _identity(), end.coach, end.lineage)
	_check(end.entry.trophies[-1].id == "secret_depart" and heir.cards.any(func(c: Dictionary) -> bool: return c.id == "secret_depart"), "sans titre, l'élève trouve la carte")
	_check(Life.found(heir).size() == 8 and heir.feats.is_empty(), "les secrets restent à la lignée, les compteurs non")
	var wide: Array = []
	for code in Lang.CODES:
		for t: Dictionary in Data.read("hidden", code).trophies:
			var rows: PackedStringArray = TitlePoster.secret_rows(t.name)
			if rows.size() > 3 or Array(rows).any(func(row: String) -> bool: return Poster.FONT.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x > TitlePoster.SECRET_ROOM):
				wide.append(t.name)
	_check(wide.is_empty(), "les noms tiennent sur l'affiche %s" % [wide])


## Le carnet des rencontres : chaque combat spécial, pour toute la lignée.
func test_visites() -> void:
	var career: Career = Career.start(_world(72, 60), _identity())
	_check(Specials.visits(career).is_empty(), "personne au départ")
	for winner in [0, 1, 0]:
		career.recovery = 0.0
		career.enter(Specials.offer(career, Specials.find("ours")), false)
		career.bout.result.winner = winner
		career.settle()
	_check(career.visits == {"ours": [2, 1]}, "l'ours, premier gala compris %s" % career.visits)
	career = Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict())))
	var end: Dictionary = career.retire()
	var heir: Career = Career.start(career.world, _identity(), end.coach, [_ancestor().merged({"legends": ["mamie"], "secrets": {"mamie": true, "baron": true}})] + end.lineage)
	_check(Specials.visits(heir) == {"mamie": [1, 0], "baron": [0, 0], "ours": [2, 1]}, "toute la lignée, même d'avant la 1.6 %s" % Specials.visits(heir))
	var tab: TrophyTab = TrophyTab.create(heir, Poster.palette(), {"page": TrophyTab.GUESTS})
	root.add_child(tab)
	await process_frame
	var faces: Array = tab.find_children("*", "Portrait", true, false)
	_check(faces.size() == 6 and faces.filter(func(p: Portrait) -> bool: return p.shadow).size() == 3, "trois portraits, trois silhouettes")
	tab.free()


## La presse : les ceintures toujours, un rival seulement entre gens connus.
func test_conference_de_presse() -> void:
	var known: float = Data.press.rival_fame
	var case: Callable = func(belt: int, bill: String, a: float, b: float) -> bool:
		return Career.draws_press({"offer": {"belt": belt}, "bill": bill, "reputation": [a, b]})
	_check(case.call(4, "Championnat", 0.0, 0.0), "toute ceinture attire la presse")
	_check(case.call(-1, "La belle", known, known) and not case.call(-1, "La belle", 100.0, known - 1.0) and not case.call(-1, "La belle", known - 1.0, 100.0),
		"un rival, seulement si les deux sont connus")
	_check(not case.call(-1, "", 100.0, 100.0), "un combat ordinaire, jamais")
	var wrong: Array = []
	for code in Lang.CODES:
		var book: Dictionary = Data.read("press", code)
		for kind: String in ["nation", "continent", "world", "defense", "rival"]:
			for exchange: Dictionary in book[kind]:
				if code == "fr" and kind != "rival" and not exchange.who in ["hero", "foe"]:
					wrong.append(exchange)
				# Une bulle tient en deux lignes sur le plus petit téléphone.
				for line: String in _strings([exchange.ask, exchange.get("say", exchange.ask)]):
					if CornerScene.rows_of(line, 390.0 * CornerScene.LETTERS / PressConference.LETTERS).size() > 2 \
							or Array(line.split("")).any(func(c: String) -> bool: return not Poster.FONT.has_char(c.unicode_at(0))):
						wrong.append(line)
	_check(wrong.is_empty(), "chaque réplique a une voix et tient dans sa bulle %s" % [wrong])
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var career: Career = Career.start(_world(9, 104), _identity(), 0.0, [])
	career.auto.told = 9
	main.career = career
	career.player.stats.fill(150.0)
	for turn in 3:
		career.recovery = 0.0
		career.auto.on = turn == 0
		var offer: Dictionary = career.offers[0]
		offer.merge({"belt": career.world.belts_for(career.player)[0], "fair": false, "holder": -1}, true)
		main.show_camp()
		main.start_fight(offer)
		var card: VersusCard = main.screen._versus
		await process_frame
		if turn == 0:
			_check(card is PressConference and card.ask != "" and card.say != "", "un titre : une question et une réponse")
			card.clock = Data.press.times.end
			await process_frame
			await process_frame
			_check(main.screen._versus == null, "la conférence se finit seule")
		else:
			main.screen._skip()
			await process_frame
			_check(main.screen._versus == null and not main.screen._view._done, "elle se passe sans passer le combat")
		main.screen._skip()
		await process_frame
		main.screen.closed.emit()
		await process_frame
		_check(not main._has_modal(), "un titre ne demande pas d'avis")
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(SaveGame.path)


## Rocco demande un avis après un K.-O. et un quart d'heure de jeu, une seule fois, et attend une vraie réponse.
func test_demande_d_avis() -> void:
	if FileAccess.file_exists(WordPanel.path):
		DirAccess.remove_absolute(WordPanel.path)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var career: Career = Career.start(_world(9, 104), _identity(), 0.0, [_ancestor().merged({"played": 500.0})])
	main.career = career
	career.arrival = false
	career.auto.told = 9
	career.auto.on = true
	# Chronométrée : sinon la retraite de l'ancien appelle le rappel de sauvegarde.
	career.timed = true
	var knockout: Dictionary = {"won": true, "ko": true, "wounds": {}}
	career.played = 390.0
	main.show_camp("", knockout)
	_check(main._word == null, "pas avant un quart d'heure de jeu, lignée comprise")
	career.played = 401.0
	_check(Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict()))).time_played() == 901.0, "le temps de jeu est sauvegardé")
	for bout: Dictionary in [{}, {"won": true, "ko": false, "wounds": {}}, {"won": false, "ko": true, "wounds": {}}]:
		main.show_camp("", bout)
		_check(main._word == null, "rien après %s" % [bout])
	career.recovery = 0.0
	var before: float = career.played
	main.start_fight(career.offers[0])
	await process_frame
	await process_frame
	_check(career.played > before and main._word == null, "jamais pendant un combat, qui compte comme du temps de jeu")
	while not main.screen._view._done:
		main.screen._skip()
		await process_frame
	main.screen.outcome.won = true
	main.screen.outcome.result.method = "ko"
	main.screen.closed.emit()
	await process_frame
	var word: WordPanel = main._word
	_check(main.screen is CampScreen and word != null, "après le résultat d'un K.-O. gagné, le mot de Rocco")
	main.toggle_settings()
	word.dismiss()
	main._last_seen -= 600.0
	await create_timer(0.3).timeout
	_check(is_instance_valid(word) and not (main._modal is SettingsPanel), "ni Échap, ni un clic à côté, ni une veille ne répondent à la place du joueur")
	if main._has_modal():
		main._modal.free()
	career.recovery = 0.0
	career.auto.wait = 0.0
	career.auto.chance = 20
	career.offers[0].chance = 0.9
	await process_frame
	await process_frame
	_check(main.screen is FightScreen and is_instance_valid(word) and main.get_child(-1) == word, "l'auto enchaîne derrière, la demande reste devant")
	while not main.screen._view._done:
		main.screen._skip()
		await process_frame
	main.screen.closed.emit()
	await process_frame
	main.show_camp("", knockout)
	_check(main._word == word, "un autre K.-O. n'en ouvre pas une deuxième")
	word._answer()
	await process_frame
	main.show_camp("", knockout)
	_check(not is_instance_valid(main._word), "une réponse, et plus jamais")
	main.retire()
	await process_frame
	main.screen.next_requested.emit()
	await process_frame
	_check(main._lineage[-1].played > 400.0 and main.screen is CreateScreen, "la retraite ne demande rien, et garde le temps de jeu")
	main.queue_free()
	await process_frame
	for path: String in [WordPanel.path, SaveGame.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## « Signaler un souci » donne la version et la durée, sans rien du joueur.
func test_souci() -> void:
	var career: Career = Career.start(_world(9, 20), _identity(), 0.0, [_ancestor()])
	var said: String = TroublePanel.note(career)
	_check(said.contains(ProjectSettings.get_setting("application/config/version")) and said.contains("boxeur n° 2") and said.contains("Jeu ouvert depuis"), "version, partie et durée")
	_check(not said.contains("Essai") and not TroublePanel.note(null).contains("Partie"), "sans le nom du boxeur, et sans partie sur l'accueil")


## Le jeu téléchargé signale une version sortie, et se tait dans tous les autres cas.
func test_mise_a_jour() -> void:
	var body: String = FileAccess.get_file_as_string("res://web/released.json")
	var out: Variant = JSON.parse_string(body)
	_check(out is Dictionary and out.has("windows") and out.values().all(func(v: Variant) -> bool: return UpdateCheck._numbers(str(v)).size() == 3), "web/released.json se lit")
	var now: String = ProjectSettings.get_setting("application/config/version")
	_check(UpdateCheck.read(body, "windows", now) == "", "la version sortie ne dépasse pas celle du dépôt")
	var said: String = '{"windows": "1.10.0"}'
	_check(UpdateCheck.read(said, "windows", "1.9.3") == "1.10.0", "1.10 vient après 1.9")
	_check(UpdateCheck.read(said, "windows", "1.10.0") == "" and UpdateCheck.read(said, "windows", "1.10.1") == "", "à jour ou en avance : rien")
	_check(UpdateCheck.read(said, "android", "1.0.0") == "", "rien pour un appareil absent du fichier")
	var odd: Array = ["", "404: Not Found", "[]", "null", '{"windows": 2}', '{"windows": "2.0"}', '{"windows": "2.0.0 gratuit"}', '{"windows": null}']
	_check(odd.all(func(text: String) -> bool: return UpdateCheck.read(text, "windows", "1.0.0") == ""), "une réponse bizarre ne dit rien")
	_check(UpdateCheck.platform() == "", "ni l'éditeur ni les tests ne vont sur le réseau")
	# Un petit serveur local, puis une adresse où personne ne répond.
	var server: TCPServer = TCPServer.new()
	server.listen(0, "127.0.0.1")
	var port: int = server.get_local_port()
	for case: Array in [["200 OK", "9.0.0"], ["404 Not Found", ""]]:
		_check(await _ask_update(server, port, case[0]) == case[1], "réponse %s" % case[0])
	server.stop()
	_check(await _ask_update(null, port, "") == "", "hors ligne : rien")
	UpdateCheck.newer = "9.0.0"
	var title: TitleScreen = TitleScreen.new()
	title.colors = Poster.palette()
	root.add_child(title)
	_check(title._foot.visible and title.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text.contains("9.0.0")), "l'accueil propose de la télécharger")
	title.free()
	# La pop-up du lancement : après le mot de Rocco, une fois, à l'accueil comme au camp.
	SaveGame.write(Career.start(_world(9, 60), _identity(), 0.0, []))
	DirAccess.remove_absolute(WhatsNew.path)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 3:
		await process_frame
	_check(main._modal is WhatsNew, "le mot de Rocco passe d'abord")
	WhatsNew.mark()
	main._modal.dismiss()
	for i in 3:
		await process_frame
	_check(main._modal is UpdatePanel, "puis la mise à jour")
	main.show_title()
	for i in 3:
		await process_frame
	_check(main._modal is UpdatePanel, "sans réponse, elle revient")
	_press(main._modal, "Plus tard")
	for i in 3:
		await process_frame
	main.show_title()
	for i in 3:
		await process_frame
	_check(not main._has_modal() and main.screen._foot.get_child(0).text.contains("9.0.0"), "« Plus tard » la ferme pour de bon, le bouton reste")
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(SaveGame.path)
	UpdateCheck.told = false
	UpdateCheck.newer = ""


func _ask_update(server: TCPServer, port: int, status: String) -> String:
	UpdateCheck.newer = ""
	# Lancé seul, ce test commence avant que l'arbre soit prêt.
	await process_frame
	var check: UpdateCheck = UpdateCheck.new()
	root.add_child(check)
	var done: Array = []
	check.request_completed.connect(func(_r: int, _c: int, _h: PackedStringArray, _b: PackedByteArray) -> void: done.append(true))
	check.fetch("http://127.0.0.1:%d/" % port, "windows")
	var peer: StreamPeerTCP
	var answered: bool = false
	var until: int = Time.get_ticks_msec() + 15000
	while done.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
		if server != null and peer == null and server.is_connection_available():
			peer = server.take_connection()
		if peer != null and not answered:
			peer.poll()
			if peer.get_available_bytes() > 0:
				peer.get_data(peer.get_available_bytes())
				var body: String = '{"windows": "9.0.0"}'
				peer.put_data(("HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [status, body.length(), body]).to_utf8_buffer())
				answered = true
	_check(not done.is_empty(), "la demande se termine")
	await process_frame
	check.free()
	var newer: String = UpdateCheck.newer
	UpdateCheck.newer = ""
	return newer


## Le compteur : quelles parties, quelles étapes, dans quel ordre, et le silence quand rien ne répond.
func test_compteur() -> void:
	var address: String = StepCounter.data.address
	StepCounter.path = "user://tests.compteur"
	StepCounter.refuse(false)
	var worker: String = FileAccess.get_file_as_string("res://counter/worker.js")
	_check(StepCounter.STEPS.all(func(id: String) -> bool: return worker.contains("'%s'" % id)), "le jeu et le compteur en ligne connaissent les mêmes étapes")
	_check(address == "" or (address.begins_with("https://") and not address.ends_with("/")), "adresse vide ou bien écrite")
	StepCounter.data.address = "http://127.0.0.1:1"
	_check(StepCounter.open().is_empty(), "les outils et les tests ne comptent pas")
	_check(["menather.github.io", "localhost", ""].all(StepCounter.is_beta) and not StepCounter.is_beta("html-classic.itch.zone"), "la bêta non plus, itch.io oui")
	StepCounter.forced = true
	StepCounter.data.address = ""
	_check(StepCounter.open().is_empty(), "sans adresse, rien")
	var server: TCPServer = TCPServer.new()
	server.listen(0, "127.0.0.1")
	StepCounter.data.address = "http://127.0.0.1:%d" % server.get_local_port()
	var career: Career = Career.start(_world(9, 60), _identity(), 0.0, [])
	var counter: StepCounter = StepCounter.new()
	await process_frame
	root.add_child(counter)
	counter.follow(career, 0.0)
	_check(career.count.is_empty() and not counter._busy, "une partie d'avant cette version ne compte pas")
	var now: String = ProjectSettings.get_setting("application/config/version")
	career.count = StepCounter.open()
	_check(StepCounter.reached(career) == ["start"], "au départ, une seule étape")
	var asked: Array = await _serve_steps(server, counter, career, "503 No", 1)
	_check(asked == ["POST /%s/start HTTP/1.1" % now] and career.count.sent.is_empty() and counter._wait > 0.0, "refusé : l'étape reste à compter")
	_check(await _serve_steps(server, counter, career, "204 No Content", 1, 0.3) == [], "sans insister tout de suite")
	# Tout arrive pendant la coupure ; les étapes partent ensuite dans l'ordre.
	career.steps = 1
	career.played = 16.0 * 60.0
	counter._wait = 0.0
	asked = await _serve_steps(server, counter, career, "204 No Content", 4)
	_check(asked.map(func(line: String) -> String: return line.get_slice(" ", 1).get_file()) == ["start", "fight", "min5", "min15"], "puis dans l'ordre %s" % [asked])
	_check(career.count.sent == career.count.reached, "tout est compté")
	career.shifts = 1
	_check("fight" not in StepCounter.reached(career), "une mission n'est pas un combat")
	career.welcomed = true
	career.dares.done = ["ko"]
	career.titles_won.nation = 1
	career.played = 0.0
	career.lineage = [_ancestor().merged({"played": 1800.0}, true)]
	_check(StepCounter.reached(career) == ["start", "min5", "min15", "min30", "gala", "dare", "title"], "temps de la lignée, gala, défi, titre")
	var saved: Career = Career.from_dict(career.to_dict())
	_check(saved.count == career.count, "le compte est dans la sauvegarde")
	server.stop()
	counter._wait = 0.0
	counter.follow(career, 0.0)
	var until: int = Time.get_ticks_msec() + 15000
	while counter._busy and Time.get_ticks_msec() < until:
		await process_frame
	_check(not counter._busy and counter._wait > 0.0 and career.count.sent.size() == 4, "hors ligne : rien ne casse, rien n'est perdu")
	StepCounter.refuse(true)
	counter.follow(career, 0.0)
	_check(career.count.is_empty() and StepCounter.open().is_empty(), "refuser sort la partie du compte")
	StepCounter.refuse(false)
	_check(not StepCounter.open().is_empty(), "accepter de nouveau vaut pour la partie suivante")
	counter.free()
	await _count_in_main()
	StepCounter.forced = false
	StepCounter.data.address = address


## Répond aux envois du compteur ; renvoie leur première ligne. Aucun autre en-tête ne doit parler du joueur.
func _serve_steps(server: TCPServer, counter: StepCounter, career: Career, status: String, wanted: int, seconds: float = 15.0) -> Array:
	var lines: Array = []
	var until: int = Time.get_ticks_msec() + int(seconds * 1000)
	while (lines.size() < wanted or counter._busy) and Time.get_ticks_msec() < until:
		counter.follow(career, 0.0)
		await process_frame
		if server.is_connection_available():
			var peer: StreamPeerTCP = server.take_connection()
			while peer.get_available_bytes() == 0 and Time.get_ticks_msec() < until:
				OS.delay_msec(5)
				peer.poll()
			var said: String = peer.get_utf8_string(peer.get_available_bytes())
			_check(said.to_lower().contains("content-length: 0") and not said.to_lower().contains("cookie"), "un envoi vide")
			lines.append(said.get_slice("\r\n", 0))
			peer.put_data(("HTTP/1.1 %s\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" % status).to_utf8_buffer())
			for i in 5:
				OS.delay_msec(2)
				await process_frame
	return lines


## Dans le jeu : le compte s'ouvre avec la partie, suit la lignée, et se refuse dans les réglages.
func _count_in_main() -> void:
	StepCounter.data.address = "http://127.0.0.1:1"
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._world = _world(9, 60)
	main.start_career(_identity())
	_check(main.career.count.reached == ["start"], "une nouvelle partie ouvre son compte")
	main.career.played = 301.0
	var count: Dictionary = main.career.count
	main.retire()
	_check("min5" in count.reached, "la dernière étape est notée avant la retraite")
	main._world = main._world if main._world != null else _world(9, 60)
	main.start_career(_identity())
	_check(main.career.count == count and main.career.prestige() == 1, "l'élève continue le même compte")
	main.toggle_settings()
	main._modal._count.button_pressed = false
	await process_frame
	await process_frame
	_check(StepCounter.is_refused() and main.career.count.is_empty(), "refusé d'un bouton")
	main._modal._count.button_pressed = true
	_check(not StepCounter.is_refused(), "et accepté de nouveau")
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(SaveGame.path)


## Rocco annonce chaque version, une fois, à qui avait déjà une partie.
func test_nouveautes() -> void:
	var now: String = ProjectSettings.get_setting("application/config/version")
	_check(WhatsNew.data[0].version == now, "la version %s a son mot de Rocco dans data/whatsnew.json" % now)
	var wrong: Array = []
	for code in Lang.CODES:
		for entry: Dictionary in Data.read("whatsnew", code):
			if entry.points.is_empty() or entry.points.size() > WhatsNew.MOST:
				wrong.append(entry)
			# Une petite nouveauté tient sur une ligne, sur PC.
			for line: String in entry.get("small", []):
				if line.length() > 72:
					wrong.append(line)
			for text: String in _strings(entry.points.map(func(p: Dictionary) -> String: return p.title)):
				if Array(text.split("")).any(func(c: String) -> bool: return not Poster.FONT.has_char(c.unicode_at(0))):
					wrong.append(text)
	_check(wrong.is_empty(), "quelques nouveautés par version, lisibles %s" % [wrong])
	for path: String in [WhatsNew.path, SaveGame.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	_check(not main._has_modal(), "un nouveau joueur ne voit rien")
	_check(not FileAccess.file_exists(WhatsNew.path), "rien ne s'écrit au démarrage : sur le web, cela retarde les écritures suivantes")
	main._world = _world(9, 60)
	main.start_career(_identity())
	main.show_title()
	_check(not main._has_modal(), "même une fois sa partie commencée")
	DirAccess.remove_absolute(WhatsNew.path)
	main.show_title()
	await process_frame
	_check(main._modal is WhatsNew, "une partie d'une version d'avant : Rocco annonce")
	main.show_title()
	await process_frame
	_check(main._modal is WhatsNew, "personne devant l'écran : il attend")
	# Ce que notait chaque version d'avant. Les numéros 1.5.1 à 1.5.3 ont servi à des essais :
	# celui qui les a vus doit voir la version sortie sous le même numéro.
	for seen: String in ["1.5.0", "1.5.1", "1.5.2", "1.5.3"]:
		var tried: FileAccess = FileAccess.open(WhatsNew.path, FileAccess.WRITE)
		tried.store_string(seen)
		tried.close()
		main.show_title()
		await process_frame
		var latest: int = WhatsNew.data.find_custom(func(entry: Dictionary) -> bool: return entry.version == "1.5.0")
		_check(main._modal is WhatsNew and WhatsNew.unseen().size() == (latest if seen == "1.5.0" else WhatsNew.data.size()), "qui a vu la %s voit la suite" % seen)
	main._modal._input(InputEventMouseMotion.new())
	main.show_title()
	await process_frame
	_check(not main._has_modal(), "vu une fois, plus jamais")
	WhatsNew.data.push_front({"version": "99.0.0", "hello": "", "points": []})
	_check(WhatsNew.unseen().size() == 1, "la version suivante n'annonce que ce qui manque")
	WhatsNew.data.pop_front()
	var whole: Array = [{"version": "3", "covers": ["2"], "points": [3]}, {"version": "2", "points": [2]}, {"version": "1", "points": [1]}]
	_check(WhatsNew.points(whole) == [3, 1], "une version qui en raconte une autre ne la répète pas")
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(SaveGame.path)
	WhatsNew.mark()


# --- Emporter et partager ----------------------------------------------------

## Une partie entière passe par un code sans rien perdre de ce que le joueur connaît.
func test_code() -> void:
	var past: Array = []
	for i in 5:
		past.append(_ancestor().merged({"name": "Ancien %d" % i, "journal": [], "look": _identity().look}, true))
	var career: Career = Career.start(_world(61, 156), _identity(), 40.0, past)
	var chance: float = Data.life.chance
	Data.life.chance = 1.0
	for i in 90:
		career.live(1200.0)
		if i % 3 == 0:
			career.work()
		elif career.can_fight():
			career.fight(career.offers[i % career.offers.size()], false)
	Data.life.chance = chance
	for entry: Dictionary in past:
		entry.journal = career.journal.duplicate(true)
	# Le mérite, et ce que chaque ancien a légué : rien, la moitié, le tout, ou une carrière d'avant cette règle.
	career.best_merit = 3
	var gifts: Array = [[0, 0.0], [2, 0.1], [2, 0.05], [4, 0.1]]
	for i in gifts.size():
		past[i].merge({"merit": gifts[i][0], "bonus": gifts[i][1], "places": 7}, true)
	var data: Dictionary = career.to_dict()
	data.saved_at = 1000.0
	# Ce qu'une version suivante ajouterait à la partie ou à la lignée voyage aussi.
	data.novelty = {"record": 3}
	past[0].novelty = 7
	var before: Dictionary = bytes_to_var(var_to_bytes(data))
	var code: String = SaveCode.write(data)
	_check(var_to_bytes(data) == var_to_bytes(before), "écrire un code ne touche pas à la partie")
	_check(career.journal.size() > 30 and code.length() < 65000, "six générations tiennent dans un message (%d lettres)" % code.length())
	var found: Dictionary = SaveCode.read(code)
	_check(found.error == SaveCode.OK_ and found.data.novelty.record == 3 and found.data.lineage[0].novelty == 7, "un champ inconnu voyage aussi")
	var other: Career = Career.from_dict(found.data)
	var again: Dictionary = other.to_dict()
	var lost: Array = []
	for key: String in career.to_dict():
		if key not in ["world", "offers", "lineage"] and JSON.stringify(again[key]) != JSON.stringify(before[key]):
			lost.append(key)
	_check(lost.is_empty(), "le boxeur revient à l'identique %s" % [lost])
	var legacy: Callable = func(c: Career) -> Array: return [c.best_merit, c.family_merit(), c.merit_bonus(), c.prestige_factor(), c.coach_points,
		c.lineage.map(func(e: Dictionary) -> Array: return [e.get("merit"), e.get("bonus"), e.get("places")])]
	_check(legacy.call(other) == legacy.call(career) and other.best_merit == 3 and other.lineage[2].bonus == 0.05, "le mérite et les bonus légués aussi")
	var pages: Callable = func(c: Career) -> Array: return c.lineage.map(func(e: Dictionary) -> Array: return e.journal.map(func(l: Dictionary) -> String: return l.title + l.text))
	_check(pages.call(other) == pages.call(career), "les carnets de la lignée aussi")
	_check(other.offers.map(func(o: Dictionary) -> String: return o.boxer.full_name()) == career.offers.map(func(o: Dictionary) -> String: return o.boxer.full_name()), "mêmes affiches")
	var a: World = career.world
	var b: World = other.world
	_check(b.boxers.size() == a.boxers.size() and [b.rank_world(other.player), b.rank_continent(other.player), b.rank_nation(other.player)]
		== [a.rank_world(career.player), a.rank_continent(career.player), a.rank_nation(career.player)], "même place dans les trois classements")
	var moved: int = 0
	for i in 1000:
		moved += int(a.ranking[i].full_name() != b.ranking[i].full_name() or a.ranking[i].country != b.ranking[i].country or a.ranking[i].wins != b.ranking[i].wins)
	_check(moved == 0, "les mille premiers mondiaux dans le même ordre (%d écarts)" % moved)
	_check(b.count_bands(b.boxers) == a.count_bands(a.boxers) and not b.redealt, "même courbe des niveaux")
	var holders: Callable = func(w: World) -> Array: return w.belts.map(func(belt: Dictionary) -> Array:
		return [belt.name, w.by_id[belt.holder].full_name() if w.by_id.has(belt.holder) else "", belt.since, belt.defenses, belt.next])
	_check(holders.call(a) == holders.call(b), "mêmes champions")
	_check(b.belts.all(func(belt: Dictionary) -> bool: return belt.holder < 0 or b.by_id[belt.holder].belt == b.belts.find(belt)), "chacun avec sa ceinture")
	var ids: Dictionary = {}
	for boxer in b.boxers:
		ids[boxer.id] = true
	_check(ids.size() == b.boxers.size() and Array(ids.keys()).max() < b.next_id, "aucun numéro en double")
	for i in 30:
		b.tick()
	_check(b.boxers.size() == a.boxers.size(), "le monde repart")

	var wrapped: String = "Salut !\n> "
	for i in range(0, code.length(), 70):
		wrapped += code.substr(i, 70) + "\r\n> "
	_check(SaveCode.read(wrapped + "\nEnvoyé de mon téléphone").error == SaveCode.OK_, "un code cité dans un courriel se lit")
	_check(SaveCode.read("bonjour").error == SaveCode.NOT_A_CODE and SaveCode.read("").error == SaveCode.NOT_A_CODE, "un texte quelconque est refusé")
	_check(SaveCode.read(code.left(20000)).error == SaveCode.DAMAGED, "un code coupé aussi")
	var middle: int = code.length() / 2
	_check(SaveCode.read(code.left(middle) + ("A" if code[middle] != "A" else "B") + code.substr(middle + 1)).error == SaveCode.DAMAGED, "une lettre changée aussi")
	_check(SaveCode.read(code.replace("ROUND%d-" % SaveCode.FORMAT, "ROUND9-")).error == SaveCode.TOO_RECENT, "un code du futur aussi")


## Le code remplace la partie d'ici, seulement après accord, et l'absence compte.
func test_changer_d_appareil() -> void:
	var far: Career = Career.start(_world(62, 60), _identity().merged({"first_name": "Loin"}, true), 0.0, [])
	far.arrival = false
	far.auto.told = 9
	far.money = 4321.0
	SaveGame.write(far, Time.get_unix_time_from_system() - 3600.0)
	var code: String = SaveGame.to_code()
	var near: Career = Career.start(_world(63, 60), _identity().merged({"first_name": "Ici"}, true), 0.0, [])
	near.arrival = false
	near.auto.told = 9
	SaveGame.write(near)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.load_career()
	await process_frame
	_check(not main._has_modal(), "sans absence, pas de bilan")
	main.receive_code(code.left(500))
	_check(main._modal is SavePanel and main._modal._said.visible, "un mauvais code s'explique")
	main.receive_code(code)
	_check(SaveGame.read().career.player.first_name == "Ici" and main.career.player.first_name == "Ici", "coller ne remplace rien")
	var accept: Array = main._modal.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Remplacer ma carrière")
	accept[0].pressed.emit()
	await process_frame
	_check(main.career.player.first_name == "Loin" and main.career.money == 4321.0, "accepter la remplace")
	_check(main._modal is AwayPanel and absf(main._modal.report.seconds - 3600.0) < 30.0 and main._modal.report.gains.max() > 1.0, "et l'heure du voyage a servi à s'entraîner")
	main.save()
	_check(SaveGame.read().career.player.first_name == "Loin", "la nouvelle partie est enregistrée")
	# Le bilan attend le joueur, sauf si l'auto tourne.
	main._modal.queue_free()
	await process_frame
	main.career.auto.on = true
	main._return_to_camp(7200.0)
	_check(main._modal.auto_close > 0.0, "en auto, le bilan se referme seul")
	main.career.auto.on = false
	main.career.auto.told = -1
	main.career.player.wins = 9
	main.show_camp("", {}, main._catch_up(7200.0))
	_check(main._modal is AwayPanel, "le bilan passe avant l'annonce de l'auto")
	main._modal.queue_free()
	await process_frame
	await process_frame
	_check(main._modal is AutoPanel, "qui vient ensuite")
	main.career.shift = 30.0
	main.career.shift_pay = 100.0
	main._return_to_camp(120.0)
	_check(not main._modal is AwayPanel and main.screen.notice.contains("Pendant ton absence"), "deux minutes tiennent en une ligne")
	main.open_saves()
	main._last_seen -= 600.0
	await process_frame
	_check(main._modal is SavePanel and not main._modal.is_queued_for_deletion(), "aller chercher un code ne ferme pas le panneau")
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(SaveGame.path)


## Boutons d'un panneau ou d'un écran, par leur texte.
func _press(from: Node, words: String) -> void:
	from.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == words)[0].pressed.emit()


## Les sauvegardes des versions publiées, écrites par ces versions, se lisent pour toujours.
func test_anciennes_sauvegardes() -> void:
	for version: String in ["1.4.0", "1.5.0", "1.5.1"]:
		var found: Dictionary = SaveGame.from_code(FileAccess.get_file_as_string("res://tests/saves/%s.txt" % version))
		_check(found.error == SaveCode.OK_ and found.career.player.full_name() == "Marcel Vieux" and found.career.prestige() == 1 and found.career.player.wins >= 12,
			"un code de la %s se lit" % version)
	var written: PackedByteArray = FileAccess.get_file_as_bytes("res://tests/saves/1.5.1.save.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var file: FileAccess = FileAccess.open(SaveGame.path, FileAccess.WRITE)
	file.store_buffer(written)
	file.close()
	file = FileAccess.open(SaveGame.path, FileAccess.READ)
	var before: Dictionary = file.get_var()
	file.close()
	var career: Career = SaveGame.read().career
	var after: Dictionary = career.to_dict()
	var lost: Array = before.keys().filter(func(k: String) -> bool: return k != "saved_at" and JSON.stringify(before[k]) != JSON.stringify(after.get(k)))
	_check(lost.is_empty(), "une partie de la 1.5.1 s'ouvre sans rien perdre %s" % [lost])
	_check(not career.timed and SavePanel.playtime(career) == "Au moins 2 h 46 de jeu", "son temps de jeu est un minimum")
	DirAccess.remove_absolute(SaveGame.path)


func _career(first: String, world_seed: int, played: float) -> Career:
	var career: Career = Career.start(_world(world_seed, 60), _identity().merged({"first_name": first}, true), 0.0, [])
	career.arrival = false
	career.auto.told = 9
	career.played = played
	return career


## Nouvelle carrière : demander, ne rien effacer avant l'arrivée du nouveau, et pouvoir revenir.
func test_carriere_effacee() -> void:
	if SaveGame.has_erased():
		DirAccess.remove_absolute(SaveGame.erased_path())
	SaveGame.write(_career("Précieux", 71, 9000.0))
	var kept: PackedByteArray = FileAccess.get_file_as_bytes(SaveGame.path)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var shape: Vector2i = root.size
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(360, 640), Vector2i(412, 860), Vector2i(844, 390), Vector2i(667, 331)]:
		Phone.forced = size.x != 1280
		root.size = size
		await process_frame
		await process_frame
		main.show_title()
		await process_frame
		await process_frame
		var buttons: Array = main.screen.find_children("*", "Button", true, false)
		var again: Button = buttons.filter(func(b: Button) -> bool: return b.text == "Nouvelle carrière")[0]
		var resume: Button = buttons.filter(func(b: Button) -> bool: return b.text == "Reprendre la carrière")[0]
		var place: Rect2 = again.get_global_rect()
		var apart: bool = place.position.y - resume.get_global_rect().end.y > 40.0 and place.get_area() < resume.get_global_rect().get_area() * 0.6
		again.pressed.emit()
		await process_frame
		await process_frame
		var erase: Button = main._modal.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Recommencer à zéro")[0]
		_check(apart and main._modal is NewCareerPanel and not erase.get_global_rect().grow(8.0).intersects(place), "%s : bouton petit, à l'écart, et la confirmation ailleurs" % size)
		_press(main._modal, "Garder ma carrière")
		await process_frame
	Phone.forced = false
	root.size = shape
	await process_frame
	await process_frame
	_check(main.screen is TitleScreen and not main._has_modal() and FileAccess.get_file_as_bytes(SaveGame.path) == kept, "« Garder » n'efface rien")
	main.ask_new_career()
	main._modal.dismiss()
	await process_frame
	_check(main.screen is TitleScreen and FileAccess.get_file_as_bytes(SaveGame.path) == kept, "Échap ou un clic à côté non plus")
	main.ask_new_career()
	_press(main._modal, "Recommencer à zéro")
	await process_frame
	_check(main.screen is CreateScreen and FileAccess.get_file_as_bytes(SaveGame.path) == kept and not SaveGame.has_erased(), "à la création, l'ancienne est encore là")
	_press(main.screen, "Retour")
	await process_frame
	_check(main.screen is TitleScreen and main.screen.can_continue, "et « Retour » y ramène")
	main._world = _world(72, 60)
	main.start_career(_identity().merged({"first_name": "Bébé"}, true))
	await process_frame
	_check(SaveGame.read().career.player.first_name == "Bébé" and FileAccess.get_file_as_bytes(SaveGame.erased_path()) == kept, "le nouveau commence, l'ancienne est gardée à l'identique")
	main.show_title()
	main._world = _world(73, 60)
	main.career = null
	main._lineage = []
	main.start_career(_identity().merged({"first_name": "Second"}, true))
	_check(SaveGame.read(SaveGame.erased_path()).career.player.first_name == "Précieux", "une carrière à peine commencée ne chasse pas la vraie")
	main.career.arrival = false
	main.show_camp()
	main.toggle_settings()
	_press(main._modal, "Carrière effacée")
	await process_frame
	_check(main._modal is SavePanel and main._modal.erased and SaveGame.read().career.player.first_name == "Second", "les réglages la montrent, sans rien changer")
	_press(main._modal, "Annuler")
	await process_frame
	_check(not main._has_modal() and SaveGame.read().career.player.first_name == "Second", "« Annuler » non plus")
	main.open_erased()
	_press(main._modal, "Remplacer ma carrière")
	await process_frame
	_check(main.career.player.first_name == "Précieux" and main.career.time_played() >= 9000.0 and SaveGame.read().career.player.first_name == "Précieux", "elle se récupère")
	_check(SaveGame.read(SaveGame.erased_path()).career.player.first_name == "Second", "et celle d'ici prend sa place")
	# Une partie illisible : on repart de zéro, mais le fichier reste.
	DirAccess.remove_absolute(SaveGame.erased_path())
	var broken: FileAccess = FileAccess.open(SaveGame.path, FileAccess.WRITE)
	broken.store_var({"version": 1, "saved_at": 0.0})
	broken.close()
	main.load_career()
	main._world = _world(74, 60)
	main.start_career(_identity())
	_check(SaveGame.has_erased(), "une partie illisible est mise de côté, pas écrasée")
	main.open_erased()
	_check(main._modal._said.text.contains("plus lisible"), "et la récupérer s'explique")
	# Une retraite ne remplace pas une carrière : elle la continue.
	DirAccess.remove_absolute(SaveGame.erased_path())
	main.career.arrival = false
	main.retire()
	main.show_create()
	_check(not main.screen.can_leave, "après une retraite, pas de retour en arrière")
	main.start_career(_identity())
	_check(not SaveGame.has_erased(), "et rien n'est effacé")
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(SaveGame.path)


## Le fichier de sauvegarde : vérifié, résumé, accepté, et rien ne bouge s'il est abîmé.
func test_fichier_de_sauvegarde() -> void:
	if SaveGame.has_erased():
		DirAccess.remove_absolute(SaveGame.erased_path())
	SaveGame.write(_career("Loin", 75, 4000.0))
	var content: String = SaveGame.to_file()
	_check(content.contains("format %d" % SaveCode.FORMAT) and content.contains("ROUND%d-" % SaveCode.FORMAT), "le fichier dit son numéro de version")
	_check(SaveGame.file_name().begins_with("one-round-at-a-time-loin-essai-20") and SaveGame.file_name().ends_with(".txt"), "et porte le nom du boxeur, %s" % SaveGame.file_name())
	SaveGame.write(_career("Ici", 76, 4000.0))
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.load_career()
	main.open_saves()
	var path: String = "user://tests_copie.txt"
	main._modal._write_file(path, content)
	_check(main._modal._said.text.contains("Rangé ici") and FileAccess.get_file_as_string(path) == content, "enregistré")
	var middle: int = content.length() / 2
	var noise: PackedByteArray = []
	for i in 5000:
		noise.append((i * 7919) % 256)
	var before: String = JSON.stringify([main.career.money, main.career.player.first_name])
	var kept: PackedByteArray = FileAccess.get_file_as_bytes(SaveGame.path)
	for bad: Array in [["coupé", content.left(middle).to_utf8_buffer(), "abîmé"], ["une lettre changée", (content.left(middle) + ("A" if content[middle] != "A" else "B") + content.substr(middle + 1)).to_utf8_buffer(), "abîmé"],
			["vide", PackedByteArray(), "pas une sauvegarde"], ["une image", noise, "pas une sauvegarde"], ["du futur", content.replace("ROUND%d-" % SaveCode.FORMAT, "ROUND9-").to_utf8_buffer(), "plus récente"]]:
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(bad[1])
		file.close()
		main._modal._read_file(path)
		_check(main._modal._said.text.contains(bad[2]) and FileAccess.get_file_as_bytes(SaveGame.path) == kept and not SaveGame.has_erased()
			and JSON.stringify([main.career.money, main.career.player.first_name]) == before, "fichier refusé, rien ne bouge : %s" % bad[0])
	main._modal._write_file(path, content)
	main._modal._read_file(path)
	var said: String = " ".join(main._modal.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	_check(said.contains("Loin Essai") and said.contains("Génération 1. 1 h 06 de jeu.") and said.contains("Ici Essai"), "un résumé des deux carrières")
	_check(FileAccess.get_file_as_bytes(SaveGame.path) == kept, "avant l'accord, rien n'est remplacé")
	# Le panneau survit à la fin d'un combat, qui change d'écran.
	main.show_camp()
	await process_frame
	_check(main._modal is SavePanel and main._has_modal(), "ni refermé par un changement d'écran")
	_press(main._modal, "Remplacer ma carrière")
	await process_frame
	_check(main.career.player.first_name == "Loin" and SaveGame.read().career.player.first_name == "Loin", "accepté, il remplace")
	_check(SaveGame.read(SaveGame.erased_path()).career.player.first_name == "Ici", "la partie remplacée est récupérable")
	main.queue_free()
	await process_frame
	for file_path: String in [path, SaveGame.path, SaveGame.erased_path()]:
		DirAccess.remove_absolute(file_path)


## Rocco rappelle de sauvegarder après une heure, une seule fois, et mène droit à l'export.
func test_rappel_de_sauvegarde() -> void:
	if FileAccess.file_exists(BackupWord.note):
		DirAccess.remove_absolute(BackupWord.note)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.career = _career("Jean", 77, 3590.0)
	main.show_camp()
	_check(main._word == null, "pas avant une heure")
	main.career.played = 3601.0
	main.show_camp()
	_check(main._word is BackupWord, "après une heure, le rappel")
	main.career.auto.on = true
	main.show_camp()
	_check(main._word is BackupWord and not main._has_modal(), "il reste, sans arrêter l'auto")
	_press(main._word, "Sauvegarder")
	await process_frame
	_check(main._modal is SavePanel and not is_instance_valid(main._word), "son bouton ouvre l'export")
	main._modal.queue_free()
	await process_frame
	main.show_camp()
	_check(not is_instance_valid(main._word), "et plus jamais")
	DirAccess.remove_absolute(BackupWord.note)
	main.career.timed = false
	main.career.played = 0.0
	_check(not BackupWord.is_time(main.career), "une carrière d'avant, sans chronomètre : on ne sait pas")
	main.career.lineage = [_ancestor()]
	_check(BackupWord.is_time(main.career), "sauf après une retraite")
	main.queue_free()
	await process_frame
	for path: String in [WordPanel.path, SaveGame.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func test_affiche_de_champion() -> void:
	_check(TitlePoster.best_title({"nation": 2, "continent": 1, "world": 0}) == "continent" and TitlePoster.best_title({"nation": 0, "continent": 0, "world": 0}) == "", "le plus haut titre")
	var entry: Dictionary = _ancestor().merged({"name": "Al Dente", "look": _identity().look, "country": 0, "titles": {"nation": 1, "continent": 0, "world": 0}}, true)
	var poster: TitlePoster = TitlePoster.of_entry(entry, 1)
	_check(poster.headline == "Champion de France" and poster.lines[0].contains("2e de la lignée"), "titre et place dans la lignée")
	_check(poster.file_name() == "al-dente-champion-de-france.jpg" and poster.message().contains("itch.io"), "nom du fichier et adresse du jeu")
	poster.free()
	var old: TitlePoster = TitlePoster.of_entry(entry.merged({"country": -1}, true), 0)
	_check(old.headline == "Champion", "un ancien sans pays")
	old.free()
	var wide: Array = []
	for code in Lang.CODES:
		Lang.use(code)
		for i in 1 + Data.continents.size() + Data.countries.size():
			var line: String = Lang.t("Toujours champion %s !") % Data.belt_of(i)
			if Poster.FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x > TitlePoster.AREA.x - 70.0:
				wide.append(line)
	Lang.use("fr")
	_check(wide.is_empty(), "chaque titre se lit de loin %s" % [wide])


# --- Langue ------------------------------------------------------------------

## Chaque texte français a son anglais, avec les mêmes trous à remplir.
func test_langues() -> void:
	var lost: Array[String] = []
	for name_ in DirAccess.get_files_at("res://data"):
		if name_.ends_with(".json"):
			_compare(name_.get_basename(), Data.read(name_.get_basename(), "fr"), Data.read(name_.get_basename(), "en"), lost)
	_check(lost.is_empty(), "data/en/ suit data/ %s" % [lost.slice(0, 8)])
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/en/ui.json"))
	var spoken: RegEx = RegEx.create_from_string("Lang\\.t\\((\"(?:[^\"\\\\]|\\\\.)*\")")
	var said: int = 0
	lost = []
	for path in _scripts("res://scripts"):
		for found in spoken.search_all(FileAccess.get_file_as_string(path)):
			said += 1
			if not words.has(found.get_string(1).c_unescape().trim_prefix("\"").trim_suffix("\"")):
				lost.append(found.get_string(1))
	_check(said > 200 and lost.is_empty(), "%d textes du code, tous dans data/en/ui.json %s" % [said, lost])
	lost.assign(words.keys().filter(func(k: String) -> bool: return words[k] == "" or _holes(k) != _holes(words[k])))
	_check(lost.is_empty(), "mêmes trous dans les deux langues %s" % [lost])
	_check(Lang.guess("fr") == "fr" and Lang.guess("en") == "en" and Lang.guess("de") == "en", "le français aux francophones, l'anglais aux autres")
	_check(JSON.stringify(Data.read("story", "en")).contains("Gisèle"), "Gisèle garde son nom")

	var before: Array = [Data.countries[0].name, Data.names.nicknames[3], Data.stat_labels[0], Data.work.jobs[1].name, Data.countries.map(func(c: Dictionary) -> String: return c.of)]
	Lang.use("en")
	for key: String in ["id", "name", "of"]:
		var seen: Dictionary = {}
		for country: Dictionary in Data.countries:
			seen[country[key]] = true
		_check(seen.size() == 193, "pays tous différents en anglais : %s" % key)
	_check(Data.countries[0].of == "French" and Lang.among(Data.countries[1]) == "in the United Kingdom", "French, in the United Kingdom")
	_check([Lang.ordinal(1), Lang.ordinal(2), Lang.ordinal(3), Lang.ordinal(11), Lang.ordinal(22)] == ["1st", "2nd", "3rd", "11th", "22nd"], "1st, 2nd, 3rd, 11th, 22nd")
	_check([Money.text(1234.0, 0), Money.text(1730000.0, 0), Money.text(2.5e9, 0)] == ["€1,234", "€1.73M", "€2.5B"], "montants anglais")
	var broken: Array = []
	for key: String in Data.news.kinds:
		var kind: Dictionary = Data.news.kinds[key]
		for i in kind.lines.size() * kind.heads.size() * 7:
			var item: Dictionary = Gazette.article(key, i, {"a": "Antoine", "b": "Bruno", "of": {"belt": 0}, "n": {"nth": 2}, "record": {"record": [3, 1, 2]}})
			if (item.head + item.text).contains("{"):
				broken.append(item)
	_check(broken.is_empty(), "aucune phrase anglaise à trous %s" % [broken])
	var missing: String = ""
	for text: String in _strings([Data.life.events.map(func(e: Dictionary) -> String: return e.title), Data.life.milestones.map(func(e: Dictionary) -> String: return e.title),
			Life.all_trophies().map(func(e: Dictionary) -> String: return e.name), Data.news.kinds.values().map(func(k: Dictionary) -> Array: return k.heads),
			Data.countries.map(func(c: Dictionary) -> String: return c.name), Data.equipment, Data.work, words.values()]):
		for c in text:
			if c not in "{}\n" and not Poster.FONT.has_char(c.unicode_at(0)) and c not in missing:
				missing += c
	_check(missing == "", "la police d'affiche couvre l'anglais %s" % missing)
	Lang.use("fr")
	_check(before == [Data.countries[0].name, Data.names.nicknames[3], Data.stat_labels[0], Data.work.jobs[1].name, Data.countries.map(func(c: Dictionary) -> String: return c.of)],
		"l'aller-retour rend les textes d'origine")


## Une partie change de langue, avec tout ce qu'elle garde d'écrit.
func test_langue_des_parties() -> void:
	var career: Career = Career.start(_world(81, 104), _identity(), 0.0, [_ancestor()])
	for i in 30:
		career.world.tick()
	var chance: float = Data.life.chance
	Data.life.chance = 1.0
	career.player.wins = 1
	for i in 40:
		Life.step(career, {"fight": 1, "won": 1})
	Data.life.chance = chance
	career.money = 1234.0
	var french: Dictionary = bytes_to_var(var_to_bytes(career.to_dict()))
	var told: Array = _told(career)
	Lang.use("en")
	career.retell()
	var english: Array = _told(career)
	var kept: Array = range(told.size()).filter(func(i: int) -> bool: return told[i] == english[i])
	_check(told.size() > 100 and kept.is_empty(), "gazette, carnet, cartes, ceintures et surnoms passent en anglais (%d textes) %s" % [told.size(), kept.slice(0, 5).map(func(i: int) -> String: return told[i])])
	Lang.use("fr")
	career.retell()
	_check(_told(career) == told, "et reviennent mot pour mot")
	# Une sauvegarde d'avant l'anglais : seulement des phrases françaises, sans leurs mots.
	for item: Dictionary in french.world.news:
		item.erase("words")
		item.erase("pick")
	for line: Dictionary in french.journal + french.cards:
		line.erase("words")
		line.erase("effects")
	Lang.use("en")
	var old: Career = Career.from_dict(french)
	var read: Array = _told(old)
	kept = range(told.size()).filter(func(i: int) -> bool: return told[i] == read[i])
	_check(kept.size() <= 1, "une ancienne sauvegarde se relit en anglais %s" % [kept.slice(0, 5).map(func(i: int) -> String: return told[i])])
	kept = range(told.size()).filter(func(i: int) -> bool: return english[i] != read[i])
	_check(kept.size() <= told.size() / 50, "avec les mêmes phrases %s" % [kept.slice(0, 5).map(func(i: int) -> String: return read[i])])
	Lang.use("fr")


## Galas, légendes et surnoms, demandés par le directeur créatif pour la 1.5.
func test_speciaux() -> void:
	var career: Career = Career.start(_world(33, 104), _identity())
	career.gear.fill(24)
	career.player.stats.fill(50.0)
	career.player.reputation = 95.0
	career.world.refresh()
	career.welcomed = true
	var seen: Dictionary = {}
	var galas: int = 0
	for step in 120:
		career.steps = step
		career.refresh_offers()
		var names: Array = career.offers.filter(func(o: Dictionary) -> bool: return o.has("special")).map(func(o: Dictionary) -> String: return o.special)
		_check_quiet(names.size() <= 2 and career.offers.size() <= 8, "trop d'affiches au pas %d" % step)
		if not Specials.gala_now(career).is_empty():
			galas += 1
			seen[Specials.gala_now(career).id] = true
	_check(galas >= 17 and galas <= 20 and seen.size() == 3, "un gala tous les six combats, chacun son tour (%d, %s)" % [galas, seen.keys()])
	_check(Specials.legend_now(career).id == "mamie", "la première légende d'abord")
	for foe: Dictionary in Specials.foes("gala") + Specials.foes("legend"):
		var offer: Dictionary = Specials.offer(career, foe)
		_check(absf(offer.chance - foe.chance) < 0.03 and offer.purse > 0.0, "%s : %d %% annoncés" % [foe.name, roundi(offer.chance * 100.0)])
		if not foe.has("weak"):
			continue
		var wins: Array[int] = [0, 0]
		var orders: Array = [[1.0, foe.weak.order]] if foe.weak.order != "switch" else range(12).map(func(i: int) -> Array: return [1.0 + i * 6.0, FightEngine.ORDERS[(i + 2) % 3]])
		for n in 300:
			for k in 2:
				var rng: RandomNumberGenerator = RandomNumberGenerator.new()
				rng.seed = n
				var r: FightEngine.Result = FightEngine.simulate(career.player, offer.boxer, 8, rng, false, -1, orders if k == 1 else [], foe.weak)
				wins[k] += int(r.winner == 0)
		_check(wins[0] < 90 and wins[1] > 180, "%s : %d victoires sur 300 sans son point faible, %d avec" % [foe.name, wins[0], wins[1]])
	career.steps = 30
	career.legend_from = 0
	career.refresh_offers()
	var legend: Dictionary = career.offers.filter(func(o: Dictionary) -> bool: return Specials.is_legend(o))[0]
	career.auto.on = true
	career.auto.chance = 20
	_check(not Specials.is_legend(career.auto.pick(career)), "l'auto laisse les légendes au joueur")
	career.auto.on = false
	var before: Array = [career.player.fights(), career.player.points]
	career.enter(legend)
	_check(career.bout.bill != "" and career.bout.taunt != "" and not Career.draws_press(career.bout), "une affiche et une pique, sans la presse")
	career.order("careful", 5.0)
	_check(career.bout.result.events.filter(func(e: Dictionary) -> bool: return e.type == "weak").size() == 1, "le point faible se voit une fois à l'écran")
	var back: Career = Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict())))
	_check(back.bout.result.winner == career.bout.result.winner and back.bout.offer.special == "mamie", "un combat de légende survit à la fermeture")
	Lang.use("en")
	back.retell()
	_check(back.offers.any(func(o: Dictionary) -> bool: return o.boxer.full_name() == "Granny Wallop"), "et parle anglais")
	Lang.use("fr")
	var outcome: Dictionary = career.settle()
	_check(outcome.found and career.knows_weakness("mamie") and outcome.reply != "", "le point faible est retenu")
	_check(before == [career.player.fights(), career.player.points] and career.best_merit == 0, "hors classement et hors mérite")
	_check(career.legend_from > career.steps and Specials.legend_now(career).is_empty(), "la légende se fait attendre")
	career.legends = ["mamie"]
	career.legend_from = 0
	_check(Specials.legend_now(career).id == "baron", "battue, elle laisse sa place")
	var coded: Dictionary = SaveCode.read(SaveCode.write(career.to_dict().merged({"saved_at": 0.0})))
	_check(coded.error == SaveCode.OK_ and Career.from_dict(coded.data).secrets.has("mamie"), "le code emporte les secrets")

	career.cards.clear()
	career.nickname = ""
	career.ways = {"kos_taken": 4}
	Life.step(career, {"fight": 1})
	_check(career.nickname == "", "quatre K.-O. subis : pas encore")
	career.ways.kos_taken = 5
	Life.step(career, {"fight": 1})
	_check(Career.nickname_text(career.nickname) == "La Serpillière" and career.cards.any(func(c: Dictionary) -> bool: return c.id == career.nickname), "cinq K.-O. subis : La Serpillière")
	var end: Dictionary = career.retire()
	var heir: Career = Career.start(career.world, _identity(), end.coach, end.lineage)
	_check(end.entry.nickname == "surnom_serpilliere" and heir.nickname == "" and heir.legends.is_empty() and heir.knows_weakness("mamie"),
		"l'élève repart sans surnom, mais l'ancien lui souffle le point faible")
	for foe: Dictionary in Specials.foes("gala") + Specials.foes("legend"):
		var skin: String = foe.look.get("hide", "paper")
		_check(Color(Poster.inks.get(skin, skin)).h < 0.17, "%s en encres chaudes" % foe.name)


## Le guide en ligne recalcule quelques nombres du jeu : ils doivent rester les mêmes. Et ses textes
## doivent tenir avec les données du moment, dans les deux langues.
func test_guide() -> void:
	var tool: String = ProjectSettings.globalize_path("res://tools/make_guide.py")
	var out: Array = []
	_check(OS.execute("python3", [tool, "--numbers"], out) == 0, "guide : les nombres se calculent")
	var said: Variant = JSON.parse_string(out[0]) if not out.is_empty() else null
	if not said is Dictionary:
		_check(false, "guide : nombres illisibles")
		return
	var career: Career = Career.start(_world(3), _identity())
	var same: bool = true
	for i in Data.balance.reputation.levels.size():
		career.player.reputation = Data.balance.reputation.levels[i].from
		for j in 3:
			same = same and is_equal_approx(Career._round_money(career._popular_purse() * career._risk_factor([0.75, 0.5, 0.25][j])), said.purses[i][j])
	_check(same, "guide : les pactoles sont ceux du jeu")
	var own: int = range(Boxer.STAT_COUNT).filter(func(i: int) -> bool: return Career.favored(0, i))[0]
	var other: int = range(Boxer.STAT_COUNT).filter(func(i: int) -> bool: return not Career.favored(0, i))[0]
	for i in said.prices.size():
		career.gear.fill(i)
		same = same and is_equal_approx(career.upgrade_cost(other), said.prices[i]) and is_equal_approx(career.upgrade_cost(own), said.favored[i])
	_check(same and said.prices.size() == Data.equipment.tiers.size() * int(Data.equipment.levels_per_tier) - 1, "guide : les prix du matériel sont ceux du jeu")
	var past: Array = []
	career.gear.fill(said.prices.size())
	for i in said.limits.size():
		career.lineage = past
		career.coach_points = 99.0 if i > 0 else 0.0
		same = same and is_equal_approx(career.stat_cap(0), said.limits[i])
		past.append({"bonus": Data.balance.career.heritage.merit.record})
	_check(same, "guide : les plafonds par génération sont ceux du jeu")
	var a: Boxer = Boxer.new()
	var b: Boxer = Boxer.new()
	a.stats.fill(50.0)
	b.stats.fill(50.0)
	_check(is_equal_approx(FightFormula.win_chance(a, b, 0), said.holder), "guide : l'avantage du tenant est celui du jeu")
	for i in Boxer.STAT_COUNT:
		a.stats[i] = 60.0
		same = same and is_equal_approx(FightFormula.win_chance(a, b), said.ten[i])
		a.stats[i] = 50.0
	a.style = 0
	b.style = range(4).filter(func(i: int) -> bool: return Data.style_beats[0] == i)[0]
	_check(same and is_equal_approx(FightFormula.win_chance(a, b), said.style), "guide : l'effet des stats et des styles est celui du jeu")
	out.clear()
	var version: String = ProjectSettings.get_setting("application/config/version")
	_check(OS.execute("python3", [tool, OS.get_user_data_dir() + "/tests_guide", "--version", version], out, true) == 0, "guide : la page de la version %s se fabrique%s" % [version, "" if out.is_empty() or out[0].begins_with("GUIDE " + version) else " : " + out[0]])


## Le premier gala, vers le troisième combat : l'ours ou le facteur, sans rien à perdre.
func test_premier_gala() -> void:
	var met: Dictionary = {}
	var beaten: Dictionary = {}
	# Un seul monde, recopié : le faire vivre deux ans à chaque fois serait trop long.
	var start: PackedByteArray = var_to_bytes(_world(33, 104).to_dict())
	for n in 10:
		var career: Career = Career.start(World.from_dict(bytes_to_var(start)), _identity().merged({"first_name": "Essai%d" % n}, true))
		_check_quiet(Specials.gala_now(career).is_empty(), "pas de gala avant le premier combat")
		for i in 2:
			career.recovery = 0.0
			career.fight(career.offers.filter(func(o: Dictionary) -> bool: return not o.fair)[0], false)
		career.cards.clear()
		var offer: Dictionary = career.offers.filter(func(o: Dictionary) -> bool: return o.has("special"))[0]
		_check_quiet(offer.special in ["ours", "facteur"] and offer.free and offer.weeks == 0, "l'ours ou le facteur au troisième combat")
		met[offer.special] = true
		career.recovery = 0.0
		career.enter(offer, false)
		career = Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict())))
		var before: Array = [career.world.week, career.player.fights(), career.player.points, career.player.reputation, career.player.streak]
		var ways: Dictionary = career.ways.duplicate()
		var money: float = career.money
		var outcome: Dictionary = career.settle()
		beaten[outcome.won] = true
		_check_quiet(career.recovery == 0.0 and outcome.weeks == 0 and career.can_fight(), "ni récupération, ni semaines")
		_check_quiet(before == [career.world.week, career.player.fights(), career.player.points, career.player.reputation, career.player.streak], "rien n'a bougé")
		if not outcome.won:
			_check_quiet(career.ways == ways and career.cards.all(func(c: Dictionary) -> bool: return c.id == "secret_accueil" or c.has("dare")), "une défaite ne laisse pas de trace, sauf un secret et un défi")
			_check_quiet(career.money > money, "et paie un peu")
		_check_quiet(career.welcomed and not career.offers.any(func(o: Dictionary) -> bool: return o.get("free", false)), "une seule fois")
		career.steps = 6
		while Specials.gala_now(career).is_empty():
			career.steps += 1
		_check_quiet(Specials.gala_now(career).id != offer.special, "le gala suivant change d'adversaire")
		_check_quiet(Specials.offer(career, Specials.find("ours")).weeks > 0, "les suivants prennent du temps")
	_check(met.size() == 2 and beaten.size() == 2, "premier gala : l'ours et le facteur, gagné et perdu")
	var old: Career = Career.start(World.from_dict(bytes_to_var(start)), _identity())
	var data: Dictionary = old.to_dict()
	data.erase("welcomed")
	data.steps = 3
	_check(not Career.from_dict(data).welcomed, "un débutant de la 1.5.1 a encore droit au premier gala")
	data = old.to_dict()
	data.erase("welcomed")
	data.steps = 40
	_check(Career.from_dict(data).welcomed, "une vieille partie l'a dépassé")


func _check_quiet(condition: bool, label: String) -> void:
	if not condition:
		_check(false, label)


## Tous les écrans en anglais : rien d'oublié, rien qui dépasse de sa place.
func test_ecrans_anglais() -> void:
	Lang.use("en")
	Lang.missing.clear()
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _look(main, "titre")
	UpdateCheck.newer = "9.10.12"
	main.screen.show_update()
	UpdateCheck.newer = ""
	await _look(main, "mise à jour")
	main._open(UpdatePanel.new())
	await _look(main, "annonce de mise à jour")
	main._modal.free()
	main.toggle_settings()
	await _look(main, "réglages")
	main.open_trouble()
	await _look(main, "souci")
	main._modal.queue_free()
	main.show_create()
	await _look(main, "création")
	main.career = Career.start(_world(82, 520), _identity(), 0.0, [_ancestor(), _ancestor()])
	main._lineage = main.career.lineage
	var career: Career = main.career
	main.career.arrival = false
	career.auto.told = 9
	career.cards.clear()
	main.show_camp()
	for i in main.screen.TABS.size():
		main.screen.show_tab(i)
		await _look(main, "onglet %d" % i)
	_court_all(career)
	main.screen.show_tab(CampScreen.SPONSORS)
	await _look(main, "sponsors")
	for sponsor: Dictionary in Sponsors.data.list:
		career.deal = {}
		Sponsors.sign(career, sponsor.id)
		career.deal.merge({"left": 0, "earned": 98765.0, "last": {"paid": not sponsor.has("miss"), "prime": 12345.0}}, true)
		main.screen.show_tab(CampScreen.SPONSORS)
		await _look(main, "contrat %s" % sponsor.id)
	main.screen.show_tab(2)
	for scope in 4:
		for history in 2:
			main.screen._body.get_child(0).select(scope, history == 1)
			await _look(main, "classement %d %d" % [scope, history])
	main.screen.show_tab(4)
	for page in TrophyTab.ORDER:
		main.screen._body.get_child(0).select(page)
		await _look(main, "trophées %d" % page)
	for at in [0, 3, 6]:
		career.dares.open = Dares.data.list.slice(at, at + 3).map(func(d: Dictionary) -> Dictionary: return Dares._open(career, d))
		main.screen.show_tab(0)
		await _look(main, "défis %d" % at)
		main.open_dares()
		await _look(main, "panneau des défis %d" % at)
		main._modal.queue_free()
	career.auto.session = {"fights": 1, "wins": 0, "shifts": 2, "money": 98765432.0, "from": 4000, "folded": false}
	await _look(main, "séance auto")
	career.auto.clear_session()
	# Chaque matériel et chaque métier, dans la légende et sur les boutons d'achat.
	main.screen.show_tab(0)
	for level in Data.equipment.tiers.size() * int(Data.equipment.levels_per_tier):
		career.gear.fill(level)
		career.training = level % Boxer.STAT_COUNT
		await _look(main, "matériel %d" % level)
	var spot: Label = main.screen._caption_text
	var wide: Array = []
	var lines: Array = Data.work.jobs.duplicate()
	for stat: String in Data.equipment["items"]:
		lines.append_array(Data.equipment["items"][stat])
	for line: Dictionary in lines:
		if _width(spot, line.text) > spot.size.x:
			wide.append(line.text)
	_check(spot.size.x > 300.0 and wide.is_empty(), "les légendes tiennent sur leur ligne %s" % [wide])
	spot = main.screen._caption
	wide = Data.work.jobs.filter(func(j: Dictionary) -> bool: return _width(spot, j.name) > spot.size.x)
	_check(wide.is_empty(), "les métiers aussi %s" % [wide])
	main.screen.show_tab(1)
	career.shift = 30.0
	for job: Dictionary in Data.work.jobs:
		career.shifts = int(job.shifts)
		await _look(main, "métier %s" % job.name)
	career.shift = 0.0
	career.recovery = 30.0
	await _look(main, "récupération")
	career.recovery = 0.0
	var tall: Array = []
	for entry: Dictionary in Data.life.events + Data.life.milestones + Data.life.nicknames:
		career.cards.clear()
		if main.screen._card != null:
			main.screen._clear_card()
		Life._tell(career, entry, [["fame", 1.1], ["rest", 0.5]])
		await _look(main, "carte %s" % entry.id)
		if main.screen._card == null or main.screen._card.size.y > 230.0:
			tall.append(entry.id)
	_check(tall.is_empty(), "les cartes gardent une taille raisonnable %s" % [tall])
	career.cards.clear()
	for news: String in ["", "fights", "train", "buy"]:
		main.open_auto_settings(news)
		await _look(main, "auto %s" % news)
		main._modal.queue_free()
		await process_frame
	main.open_word()
	await _look(main, "mot de Rocco")
	main._word.free()
	await _callout_tour(main, _look)
	await _share_tour(main, _look)
	var plain: Array = career.offers.duplicate()
	for foe: Dictionary in Specials.foes("gala") + Specials.foes("legend"):
		career.offers.assign([Specials.offer(career, foe)])
		for known: bool in [false, true]:
			career.secrets = {foe.id: true} if known else {}
			main.show_camp()
			main.screen.show_tab(1)
			await _look(main, "affiche %s" % foe.id)
	career.offers.assign(plain)
	career.secrets = {}
	main.show_camp()
	main.start_fight(career.offers[0])
	await _look(main, "combat")
	_check(not main.can_change_language(), "pas de changement de langue en plein combat")
	main.screen._skip()
	await process_frame
	if not main.screen._view._done:
		main.screen._skip()
	await _look(main, "résumé")
	main.screen.closed.emit()
	await process_frame
	main.retire()
	await _look(main, "adieux")
	main.change_language("fr")
	await process_frame
	_check(main.screen is RetireScreen and Lang.code == "fr", "on change de langue pendant les adieux")
	main.change_language("en")
	main.show_create()
	main.screen._name.text = "Bob Test"
	main.screen._name.text_changed.emit("Bob Test")
	main.change_language("fr")
	await process_frame
	_check(main.screen is CreateScreen and main.screen._name.text == "Bob Test", "à la création, sans perdre le nom tapé")
	main.replay_intro()
	main.change_language("en")
	await process_frame
	_check(main.screen is StoryScreen and main.screen.replay, "pendant un dialogue")
	_check(FileAccess.get_file_as_string(Lang.path) == "en", "le choix est retenu")
	_check(Lang.missing.is_empty(), "aucun texte oublié %s" % [Lang.missing.keys()])
	_check(_overflows.is_empty(), "rien ne dépasse %s" % ["\n".join(_overflows)])
	main.queue_free()
	await process_frame
	Lang.use("fr")
	for path in [Lang.path, SaveGame.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


var _overflows: Array[String] = []


## Laisse l'écran se poser, puis relève les textes plus larges que leur place.
func _look(main: Control, place: String) -> void:
	for i in 3:
		await process_frame
	var frame: Rect2 = Rect2(Vector2.ZERO, main.size).grow(1.0)
	for node: Node in main.find_children("*", "Control", true, false):
		var spot: Control = node
		if not (spot is Label or spot is Button) or not spot.is_visible_in_tree() or spot.text == "":
			continue
		var cut: bool = spot.get("autowrap_mode") == TextServer.AUTOWRAP_OFF and _width(spot, spot.text) > spot.size.x + 1.0
		var box: Rect2 = spot.get_global_rect()
		var out: bool = box.position.x < -1.0 or box.end.x > frame.end.x
		if cut or out:
			var line: String = "%s : « %s » %d sur %d" % [place, spot.text, _width(spot, spot.text), spot.size.x]
			if not _overflows.any(func(o: String) -> bool: return o.contains("« %s »" % spot.text)):
				_overflows.append(line)


func _width(spot: Control, text: String) -> float:
	return spot.get_theme_font("font").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, spot.get_theme_font_size("font_size")).x


## Tout ce qu'une partie garde d'écrit.
func _told(career: Career) -> Array:
	var texts: Array = []
	for item in career.world.news:
		texts.append_array([item.head, item.text])
	for line: Dictionary in career.journal + career.cards:
		texts.append_array([line.title, line.text])
	for belt: Dictionary in career.world.belts:
		texts.append(belt.name)
	for i in 50:
		texts.append(career.world.boxers[i].called())
	return texts.filter(func(text: String) -> bool: return text != "" and text != "Sauron")


## Compare un livre et son calque anglais : rien en trop, mêmes trous, et tout texte écrit
## pour être lu est traduit.
const READ_KEYS: Array[String] = ["name", "text", "title", "of", "head", "heads", "lines", "label", "labels", "levels", "nicknames", "description", "clause", "miss", "hint"]

func _compare(at: String, french: Variant, english: Variant, lost: Array[String]) -> void:
	if french is Dictionary:
		if not english is Dictionary:
			return lost.append(at)
		for key: String in english:
			if not french.has(key) and key != "in":
				lost.append("%s.%s en trop" % [at, key])
		for key: String in french:
			if english.has(key):
				_compare("%s.%s" % [at, key], french[key], english[key], lost)
			elif key in READ_KEYS and not _strings(french[key]).is_empty() and french[key] is not Dictionary and at.get_slice(".", 0) not in ["flags", "sounds"] and french[key] is not float:
				if str(french[key]) != "Rocco":
					lost.append("%s.%s" % [at, key])
	elif french is Array:
		if not english is Array or (english.size() != french.size() and not french.is_empty() and french[0] is not float and at.get_slice(".", 0) != "looks"):
			return lost.append("%s : taille" % at)
		for i in english.size():
			_compare("%s.%d" % [at, i], french[i], english[i], lost)
	elif french is String:
		if not english is String or english.strip_edges() == "" and french != "" or _marks(french) != _marks(english) or (at.ends_with(".id") and french != english):
			lost.append("%s : %s" % [at, english])


func _strings(book: Variant) -> Array:
	if book is String:
		return [book]
	var all: Array = []
	if book is Dictionary or book is Array:
		for part: Variant in (book.values() if book is Dictionary else book):
			all.append_array(_strings(part))
	return all


## Les mots entre accolades, sans ordre ni majuscule.
func _marks(text: String) -> Array:
	var all: Dictionary = {}
	for found in RegEx.create_from_string("\\{(\\w+)\\}").search_all(text):
		all[found.get_string(1).to_lower()] = true
	var marks: Array = all.keys()
	marks.sort()
	return marks


## Les %d et %s, dans l'ordre.
func _holes(text: String) -> Array:
	return RegEx.create_from_string("%[+0-9.]*[a-z%]").search_all(text).map(func(m: RegExMatch) -> String: return m.get_string())


func _scripts(folder: String) -> Array[String]:
	var all: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			all.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		all.append_array(_scripts(folder.path_join(sub)))
	return all


# --- Le coin du ring ---------------------------------------------------------

## Tous les sponsors s'intéressent au boxeur.
func _court_all(career: Career) -> void:
	for sponsor: Dictionary in Sponsors.data.list:
		career.courted[sponsor.id] = Sponsors.NEW


func test_sponsors() -> void:
	var broken: Array = []
	for sponsor: Dictionary in Sponsors.data.list:
		if SponsorArt.shapes(sponsor.id).is_empty() or SponsorArt.shapes(sponsor.id).any(func(s: Array) -> bool: return Geometry2D.triangulate_polygon(PackedVector2Array(s[0])).is_empty()):
			broken.append("%s : emblème" % sponsor.id)
		if not (sponsor.has("cost") or sponsor.has("need")) or sponsor.has("need") != sponsor.has("miss"):
			broken.append("%s : contrainte" % sponsor.id)
		if Sponsors.clause_text(sponsor).contains("{") or Sponsors.gain_text(sponsor).contains("%s"):
			broken.append("%s : texte" % sponsor.id)
		for c in sponsor.name + Data.read("sponsors", "en").list[Sponsors.data.list.find(sponsor)].name:
			if not Poster.FONT.has_char(c.unicode_at(0)):
				broken.append("%s : lettre %s" % [sponsor.id, c])
	_check(broken.is_empty(), "chaque sponsor a son emblème, sa contrainte et ses textes %s" % [broken])
	for id: String in Data.stat_ids:
		_check(Sponsors.data.list.any(func(s: Dictionary) -> bool: return s.when.get("stat", [""])[0] == id), "un sponsor attiré par la stat : %s" % id)

	var career: Career = Career.start(_world(61, 104), _identity())
	_check(career.courted.is_empty() and not Sponsors.sign(career, "sardines"), "personne ne s'intéresse à un débutant")
	career.player.wins = 1
	Sponsors.scout(career)
	_check(career.courted == {"sardines": Sponsors.NEW}, "la première victoire attire les sardines")
	career.player.reputation = 9.0
	career.player.stats[Data.stat_ids.find("force")] = 41.0
	Sponsors.scout(career)
	career.player.reputation = 0.0
	career.player.stats[Data.stat_ids.find("force")] = 5.0
	Sponsors.scout(career)
	_check(career.courted.has("matelas") and career.courted.has("demolition"), "la popularité et les stats en attirent d'autres, pour de bon")
	_check(Sponsors.sign(career, "sardines") and career.look.sponsor == "sardines", "le contrat signé, le logo est sur le short")
	_check(not Sponsors.sign(career, "matelas") and not Sponsors.leave(career), "un seul contrat, jusqu'au bout de l'engagement")
	var plain: Dictionary = Figure.build(Vector2.ZERO, 1.0, 1.0, Figure.pose(""), {"hair": 1})
	var dressed: Dictionary = Figure.build(Vector2.ZERO, 1.0, 1.0, Figure.pose(""), career.look)
	_check(plain.parts.all(func(p: Dictionary) -> bool: return p.id != "patch") and dressed.parts.any(func(p: Dictionary) -> bool: return p.id == "patch"), "l'écusson se dessine")

	# Une même carrière, avec et sans contrat : seuls la prime et la contrainte changent.
	var saved: PackedByteArray = var_to_bytes(career.to_dict())
	var signed_: Career = Career.from_dict(bytes_to_var(saved))
	var bare: Career = Career.from_dict(bytes_to_var(saved))
	bare.deal = {}
	_check(signed_.deal == career.deal and signed_.courted == career.courted, "la sauvegarde garde le contrat")
	var offer: int = signed_.offers.find_custom(func(o: Dictionary) -> bool: return not o.fair)
	var with_: Dictionary = signed_.fight(signed_.offers[offer], false)
	var without: Dictionary = bare.fight(bare.offers[offer], false)
	_check(with_.won == without.won and with_.purse == without.purse and signed_.deal.last.prime > 0.0, "le contrat ne change ni le combat ni la bourse")
	_check(is_equal_approx(with_.recovery, without.recovery * 1.2), "l'odeur de sardine rallonge la récupération")
	_check(signed_.deal.left == int(Sponsors.data.engagement) - 1 and signed_.deal.earned == signed_.deal.last.prime, "le combat compte dans l'engagement")
	_check(Sponsors.report(signed_).contains("+"), "et la prime s'annonce : %s" % Sponsors.report(signed_))
	signed_.deal.left = 0
	_check(Sponsors.sign(signed_, "matelas") and signed_.look.sponsor == "matelas", "l'engagement tenu, on signe ailleurs")
	signed_.deal.left = 0
	_check(Sponsors.leave(signed_) and not signed_.look.has("sponsor") and signed_.deal.is_empty(), "ou nulle part")

	# Chaque condition, dans les deux sens. Le combat : [vainqueur, fin, tapis, PV, chances, combats].
	var cases: Dictionary = {"canvas": [[0, "points", 1, 90, 0.5, 1], [0, "points", 0, 90, 0.5, 1]], "hurt": [[0, "points", 0, 20, 0.5, 1], [0, "points", 0, 90, 0.5, 1]],
		"safe": [[0, "points", 0, 90, 0.5, 1], [0, "points", 0, 20, 0.5, 1]], "points": [[1, "points", 0, 90, 0.5, 1], [0, "tko", 1, 90, 0.5, 1]],
		"ko": [[0, "ko", 1, 90, 0.5, 1], [1, "ko", 1, 0, 0.5, 1]], "risk": [[0, "points", 0, 90, 0.3, 1], [0, "points", 0, 90, 0.7, 1]],
		"won": [[0, "points", 0, 90, 0.5, 1], [1, "points", 0, 90, 0.5, 1]], "turn": [[0, "points", 0, 90, 0.5, 1], [0, "points", 0, 90, 0.5, 2]]}
	var met: Callable = func(need: Dictionary, c: Array) -> bool:
		var r: FightEngine.Result = FightEngine.Result.new()
		r.winner = c[0]
		r.method = c[1]
		r.knockdowns = [0, c[2]]
		r.health = [c[3], 50]
		return Sponsors._is_met(need, {"result": r, "offer": {"chance": c[4]}}, c[5])
	var wrong: Array = Sponsors.data.list.filter(func(s: Dictionary) -> bool:
		return s.has("need") and not (met.call(s.need, cases[s.need.keys()[0]][0]) and not met.call(s.need, cases[s.need.keys()[0]][1])))
	_check(wrong.is_empty(), "chaque condition paie quand il faut, et pas autrement %s" % [wrong])

	_court_all(career)
	career.deal = {}
	var usual: float = career.training_rate(Data.stat_ids.find("vitesse"))
	Sponsors.sign(career, "raclette")
	_check(is_equal_approx(career.training_rate(Data.stat_ids.find("vitesse")), usual * 0.5), "la raclette alourdit les jambes")
	career.deal = {}
	Sponsors.sign(career, "cafe")
	_check(is_equal_approx(career.training_rate(Data.stat_ids.find("vitesse")), usual * 1.2), "le café accélère l'entraînement")
	career.player.reputation = 40.0
	Sponsors._dim(career, 30.0, 0.4)
	_check(is_equal_approx(career.player.reputation, 36.0), "la perruque cache une part de la gloire")
	var old: Dictionary = career.to_dict()
	old.erase("deal")
	old.erase("courted")
	_check(Career.from_dict(bytes_to_var(var_to_bytes(old))).courted.has("sardines"), "une ancienne partie s'ouvre, sponsors compris")
	_check(career.retire().lineage[-1].look.sponsor == "cafe", "l'ancien garde son logo sur la photo")


func test_consignes() -> void:
	var a: Boxer = Boxer.new()
	var b: Boxer = Boxer.new()
	a.stats.fill(50)
	b.stats.fill(50)
	var play: Callable = func(n: int, orders: Array) -> FightEngine.Result:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = n
		return FightEngine.simulate(a, b, 8, rng, true, -1, orders)
	var same: bool = true
	var changed: int = 0
	var wins: Dictionary = {"careful": 0, "normal": 0, "knockout": 0}
	var kos: Dictionary = wins.duplicate()
	var hurt: Dictionary = {"careful": 0.0, "normal": 0.0, "knockout": 0.0}
	for n in 500:
		for plan: String in FightEngine.ORDERS:
			var r: FightEngine.Result = play.call(n, [[-1.0, plan]])
			wins[plan] += int(r.winner == 0)
			kos[plan] += int(r.winner == 0 and r.method != "points")
			hurt[plan] += r.damage[0]
		if n < 60:
			var free: FightEngine.Result = play.call(n, [])
			same = same and free.events == play.call(n, [[-1.0, "normal"]]).events
			var late: FightEngine.Result = play.call(n, [[20.0, "knockout"], [35.0, "careful"]])
			var past: Callable = func(e: Dictionary) -> bool: return e.t <= 20.0
			same = same and free.events.filter(past) == late.events.filter(past) and late.duration >= 20.0
			changed += int(free.events != late.events)
	_check(same, "« normal » est le combat d'avant, et une consigne ne touche pas au passé")
	_check(changed > 50, "mais elle change la suite")
	_check(kos.knockout > kos.normal * 2 and hurt.knockout > hurt.normal, "K.-O. : plus d'arrêts, plus de coups pris %s" % [kos])
	_check(hurt.careful < hurt.normal * 0.93, "prudent : moins de coups pris")
	_check(absi(wins.careful - wins.normal) < 45 and absi(wins.knockout - wins.normal) < 45, "aucune consigne ne fait gagner à coup sûr %s" % [wins])

	var career: Career = Career.start(_world(21, 60), _identity(), 0.0, [])
	var offer: Dictionary = career.offers[0]
	var before: Array = [career.money, career.world.week, career.player.fights()]
	career.enter(offer)
	_check(not career.can_fight() and career.plan() == "normal" and before == [career.money, career.world.week, career.player.fights()], "rien n'est réglé avant la fin")
	career.order("knockout", 12.0)
	_check(career.plan() == "knockout", "la consigne est retenue")
	career.miss(120.0)
	_check(career.player.fights() == before[2] and career.bout.away == 120.0, "l'absence attend la fin du combat")
	var winner: int = career.bout.result.winner
	var back: Career = Career.from_dict(bytes_to_var(var_to_bytes(career.to_dict())))
	_check(back.bout.result.winner == winner and back.bout.orders == career.bout.orders, "un combat quitté en route garde son issue")
	var coded: Dictionary = SaveCode.read(SaveCode.write(career.to_dict().merged({"saved_at": 0.0})))
	_check(coded.error == SaveCode.OK_ and not Career.from_dict(coded.data).bout.is_empty(), "et voyage dans un code")
	var outcome: Dictionary = career.settle()
	_check(career.bout.is_empty() and career.world.week > before[1] and outcome.won == (winner == 0), "puis tout tombe d'un coup")
	_check(back.settle().won == outcome.won, "des deux côtés")


func test_coin_du_ring() -> void:
	var wrong: Array = []
	var font: Font = ThemeDB.fallback_font
	for code in Lang.CODES:
		var book: Dictionary = Data.read("ringside", code)
		for line: String in _strings([book.own, book.corner, book.coaches.map(func(c: Dictionary) -> Array: return c.lines)]):
			line = line.format({"nom": "Maximilien"})
			if CornerScene.rows_of(line).size() > 3:
				wrong.append(line)
			for letter in line:
				if not Poster.FONT.has_char(letter.unicode_at(0)):
					wrong.append(letter)
		for kind: String in book.air:
			for pair: Array in book.air[kind]:
				if pair.size() != 2:
					wrong.append(pair)
				for line: String in pair:
					line = line.format({"nom": "Maximilien", "autre": "Barthélemy", "toi": "Jean", "coup": "coup au corps"})
					# La place la plus étroite : entre les boutons, sur PC.
					if line.contains("{") or Booth.fit_line(line, 418.0, 41.0, 21)[0] < 14:
						wrong.append(line)
		# Un cri plus large que les gradins à côté du ring ne s'afficherait jamais.
		var cries: Dictionary = Data.read("phrases", code)
		for kind: String in cries:
			if kind.begins_with("cheer"):
				for line: String in cries[kind]:
					if Poster.FONT.get_string_size(line.format({"nom": "Gaspard"}), HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 26.0 > 1280 * 0.5 - 285.0 - 14.0:
						wrong.append(line)
	_check(wrong.is_empty(), "chaque réplique tient dans sa bulle ou sa cabine %s" % [wrong])
	var seen: Dictionary = {}
	for i in 60:
		var foe: Boxer = Boxer.new()
		foe.first_name = "Essai %d" % i
		seen[RingCorners.stranger(foe).lines[0]] = true
	_check(seen.size() == RingCorners.data.coaches.size(), "tous les entraîneurs adverses se croisent")

	var view: FightView = _view(60, 60)
	view.coaches = [{"look": StoryScreen.data.rocco.look, "lines": RingCorners.data.own.rocco}, RingCorners.data.coaches[2]]
	root.add_child(view)
	await process_frame
	var spoke: Array[Dictionary] = [{}, {}]
	var aired: Array[Dictionary] = [{}, {}]
	var hidden: bool = false
	while not view._done:
		view._process(0.05)
		for side in 2:
			if view.corners.line_of(side) != "":
				spoke[side][view.corners.line_of(side)] = true
			for bubble: Dictionary in view._bubbles:
				hidden = hidden or bubble.box.intersects(view.corners.bubble_box(side))
		var said: Dictionary = view.booth.now()
		if not said.is_empty():
			aired[said.who][said.line] = true
	_check(spoke[0].size() > 1 and spoke[1].size() > 1, "les deux entraîneurs parlent : %d et %d répliques" % [spoke[0].size(), spoke[1].size()])
	_check(aired[0].size() > 3 and aired[1].size() > 3, "les deux commentateurs aussi : %d et %d" % [aired[0].size(), aired[1].size()])
	_check(not hidden, "le public ne parle jamais par-dessus un entraîneur")
	view.free()

	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.career = Career.start(_world(22, 60), _identity(), 0.0, [])
	main.career.auto.told = 9
	main.career.arrival = false
	main.show_camp()
	main.start_fight(main.career.offers[0])
	var fight: FightScreen = main.screen
	if fight._versus != null:
		fight._skip()
	await process_frame
	_check(fight._view.corners.line_of(0) in RingCorners.data.corner.first, "au premier combat, Rocco explique la consigne")
	fight._orders.get_child(2).pressed.emit()
	_check(main.career.plan() == "knockout" and fight._view.corners.line_of(0) in RingCorners.data.corner.knockout, "l'entraîneur crie la consigne choisie")
	_check(fight._view.result == main.career.bout.result, "et le combat à l'écran la suit")
	main.save()
	main.load_career()
	_check(main.screen is CampScreen and main.career.steps == 1 and main.screen.notice != "", "fermer le jeu en plein combat ne l'annule pas : %s" % main.screen.notice)
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(SaveGame.path)
