extends SceneTree
## Tests headless : godot --headless --path . --script res://tests/run_tests.gd [-- filtre]
## Le filtre ne garde que les groupes dont le nom le contient.

var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	SaveGame.path = "user://tests.save"
	_run()


func _run() -> void:
	var filter: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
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


func test_donnees() -> void:
	_check(Data.countries.size() >= 20, "au moins 20 pays")
	for id: String in Data.stat_ids:
		_check(Data.equipment["items"][id].size() == Data.equipment.tiers.size(), "6 paliers de matériel pour %s" % id)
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
		for c: String in country.name:
			if not Poster.FONT.has_char(c.unicode_at(0)):
				missing += c
	for pool: Dictionary in Data.names.pools.values():
		for word: String in pool.first + pool.last:
			for c: String in word:
				if not Poster.FONT.has_char(c.unicode_at(0)):
					missing += c
	_check(missing == "", "la police d'affiche couvre tous les noms %s" % missing)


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
	_check(one.boxers.size() == 1000, "1000 boxeurs")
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


func test_realisme() -> void:
	var d: Dictionary = WorldReport.run(2, 25)
	_check(WorldReport.quantile(d.champion_level, 0.5) >= 95, "champion du monde médian à 95+ : %.1f" % WorldReport.quantile(d.champion_level, 0.5))
	_check(WorldReport.share_above(d.champion_level, 95) >= 0.7, "champion à 95+ %.0f %% du temps" % (100 * WorldReport.share_above(d.champion_level, 95)))
	var age: float = WorldReport.quantile(d.champion_age, 0.5)
	_check(age > 26 and age < 34, "âge médian du champion : %.1f ans" % age)
	_check(d.countries.size() >= 6, "champions de %d pays différents" % d.countries.size())
	_check(d.per_country.values().min() >= 8, "aucun pays désert")
	_check(d.ms_per_week < 15, "%.1f ms par semaine" % d.ms_per_week)


func test_carriere() -> void:
	var world: World = _world(21, 104)
	var career: Career = Career.start(world, _identity(), true)
	_check(world.boxers.size() == 1001 and world.player == career.player, "le joueur entre dans le monde")
	_check(career.offers.size() >= 3 and career.offers.size() <= 5, "%d adversaires proposés" % career.offers.size())
	var before: float = career.player.stats[0]
	career.advance(1.0)
	_check(career.player.stats[0] > before, "la stat choisie progresse")
	career.advance(40.0)
	_check(is_equal_approx(career.player.stats[0], career.stat_cap(0)), "elle s'arrête au plafond du matériel")
	_check(not career.buy(0) or career.money >= 0, "pas d'achat à crédit")
	career.money = 1000
	_check(career.buy(0) and career.stat_cap(0) == 50, "le matériel relève le plafond")
	_check(not career.buy(0), "le prototype s'arrête au palier 2")
	var week: int = world.week
	career.train(1)
	career.player.stats[1] = 10
	career.recovery = 2.0
	career.advance_offline(3600)
	_check(world.week == week, "hors ligne, le calendrier ne bouge pas")
	_check(career.player.stats[1] > 10 and career.recovery == 0.0, "hors ligne, stats et récupération avancent")
	var offer: Dictionary = career.offers[0]
	var money: float = career.money
	var outcome: Dictionary = career.fight(offer)
	_check(career.money > money and career.recovery > 0 and not career.can_fight(), "un combat paie et fatigue")
	_check(not outcome.reasons.is_empty(), "le résumé explique le résultat")
	_check(SaveGame.write(career), "sauvegarde écrite")
	var loaded: Career = SaveGame.read().career
	_check(loaded.player.stats == career.player.stats and loaded.money == career.money and loaded.world.week == world.week,
		"sauvegarde relue à l'identique")


func test_carriere_perdue() -> void:
	# Un joueur qui perd tout ne doit jamais se retrouver sans combat jouable.
	var career: Career = Career.start(_world(31, 52), _identity(3), true)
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


func test_partie_simulee() -> void:
	var career: Career = Career.start(_world(41, 104), _identity(), true)
	var bot: Bot = Bot.new()
	var m: Dictionary = bot.play_career(career)
	_check(career.is_finished() and m.fights > 50, "carrière entière au prototype : %d combats" % m.fights)
	_check(m.goal > 0.0 and m.goal < 20.0, "objectif national atteint en %.1f h" % m.goal)
	var end: Dictionary = career.retire()
	_check(career.world.boxers.size() == 1000 and career.world.player == null, "la retraite libère la place")
	var heir: Career = Career.start(career.world, _identity(), true, end.coach, end.lineage)
	_check(heir.player.stats[2] > Data.balance.career.start_stat, "l'élève part de plus haut")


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
		if main.screen is CampScreen:
			break
		await process_frame
	_check(main.screen is CampScreen, "création puis camp")
	for i in 4:
		main.screen.show_tab(i)
		await process_frame
	main.start_fight(main.career.offers[0])
	await process_frame
	_check(main.screen is FightScreen, "combat lancé")
	main.screen._view.skip()
	await process_frame
	main.screen.closed.emit()
	await process_frame
	_check(main.screen is CampScreen and main.career.recovery > 0.0, "retour au camp en récupération")
	main.load_career()
	await process_frame
	_check(main.screen is CampScreen, "reprise de la sauvegarde")
	main.retire()
	await process_frame
	main.screen.next_requested.emit()
	await process_frame
	_check(main.screen is CreateScreen and main._coach > 0.0, "passage de flambeau")
	main.queue_free()
	DirAccess.remove_absolute(SaveGame.path)
