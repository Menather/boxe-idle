extends SceneTree
## Durée des premiers défis, avec un débutant qui joue comme un vrai : il change de consigne à son
## premier combat, n'attend pas toujours le plafond, et met un moment à lire et à choisir.
## godot --headless --path . --script res://tools/sim_dares.gd -- parties=12 graine=1 lecture=25 [heures=1]
## Affiche, pour chaque défi, la part des parties où il est relevé et la médiane en minutes, puis
## les quartiles. lecture : secondes passées à l'écran autour de chaque combat ou mission.

const STEP: float = 5.0


func _initialize() -> void:
	var o: Dictionary = {"parties": 12, "graine": 1, "lecture": 25, "heures": 1}
	for arg in Lang.args():
		o[arg.get_slice("=", 0)] = int(arg.get_slice("=", 1))
	var world: World = World.new()
	world.setup(int(o.graine))
	for i in int(Data.balance.world.burn_in_years) * 52:
		world.tick()
	var kept: PackedByteArray = var_to_bytes(world.to_dict())
	var found: Dictionary = {}
	for n in int(o.parties):
		var copy: World = World.from_dict(bytes_to_var(kept))
		copy.rng.seed = int(o.graine) * 1000 + n
		_play(Career.start(copy, {"first_name": "Test%d" % n, "last_name": "Défi", "style": n % 4, "country": copy.rng.randi() % Data.countries.size()}), o, found)
	for dare: Dictionary in Dares.data.list:
		var times: Array = found.get(dare.id, [])
		var share: int = 100 * times.size() / int(o.parties)
		# Pas encore relevé : plus long que la partie.
		while times.size() < int(o.parties):
			times.append(INF)
		times.sort()
		var at: Callable = func(q: float) -> String: return "%.0f" % (times[int(q * (times.size() - 1))] / 60.0)
		print("DEFI %-10s %3d %%  médiane %s min  (%s à %s)" % [dare.id, share, at.call(0.5), at.call(0.25), at.call(0.75)])
	quit()


func _play(career: Career, o: Dictionary, found: Dictionary) -> void:
	# L'accueil, la création et le dialogue de Rocco.
	var clock: float = 60.0
	var bot: Bot = Bot.new()
	bot.career = career
	while clock < int(o.heures) * 3600.0:
		while not career.can_fight():
			career.live(STEP)
			clock += STEP
		bot._buy()
		bot.sponsor = "mieux"
		bot._sign()
		career.live(int(o.lecture))
		clock += int(o.lecture)
		# Le premier gala saute aux yeux ; sinon, une affiche jouable au hasard, ou une mission sur quatre.
		var free: Array = career.offers.filter(func(offer: Dictionary) -> bool: return Specials.is_free(offer))
		var offers: Array = free if not free.is_empty() else career.offers.filter(func(offer: Dictionary) -> bool: return offer.chance >= 0.35)
		if offers.is_empty() or (free.is_empty() and career.steps > 0 and career.world.rng.randf() < 0.25):
			career.work()
		else:
			clock += Data.balance.fight_engine.duration_seconds
			career.enter(offers[career.world.rng.randi() % offers.size()], false)
			if career.world.rng.randf() < 0.5:
				career.order("knockout", 20.0, false)
			career.settle()
		for id: String in career.dares.done:
			if not found.has(id):
				found[id] = []
			if not career.has_meta(id):
				career.set_meta(id, true)
				found[id].append(clock)
