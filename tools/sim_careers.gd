extends SceneTree
## Joueur automatique sur des carrières entières :
## godot --headless --path . --script res://tools/sim_careers.gd -- mondes=2 graine=1 lignee=2 strategie=equilibre [presse] [auto=60]
## strategie : equilibre, farm, risque, travail, usine, moyen ou expert. presse : combat sans attendre le plafond.
## auto : chances minimales du mode auto, qui joue dès qu'il est débloqué (0 : jamais). rang : il préfère le mieux classé au mieux payé.
## provoque : le joueur provoque un boxeur dès que possible (calls, accepted).
## lost : ceintures perdues par abandon.
## consigne : careful, normal, knockout ou malin, donnée à tous les combats.
## sponsor : « mieux » (le plus rentable) ou un nom de data/sponsors.json ; sans lui, aucun contrat. primes : leur part des bourses.
## style : numéro du style de départ pour toute la lignée, dans l'ordre de data/styles.json (sinon au hasard).
## lignee : nombre de carrières successives dans chaque monde, avec l'héritage.
## Pour essayer un réglage sans toucher aux données : world.drift_step=1, career.gear_cost.growth=0.1, equipment.tiers=[...]


func _initialize() -> void:
	var o: Dictionary = {"mondes": 2, "graine": 1, "lignee": 2, "auto": 0, "style": -1}
	var strategy: String = "equilibre"
	var order: String = "normal"
	var sponsor: String = ""
	var patient: bool = true
	var climbing: bool = false
	var provoking: bool = false
	for arg in Lang.args():
		if arg.begins_with("strategie="):
			strategy = arg.get_slice("=", 1)
		elif arg.begins_with("consigne="):
			order = arg.get_slice("=", 1)
		elif arg == "rang":
			climbing = true
		elif arg == "provoque":
			provoking = true
		elif arg.begins_with("sponsor="):
			sponsor = arg.get_slice("=", 1)
		elif "." in arg.get_slice("=", 0):
			var path: PackedStringArray = arg.get_slice("=", 0).split(".")
			var node: Variant = {"equipment": Data.equipment, "callouts": Callouts.data}.get(path[0], Data.balance.get(path[0]))
			for key in path.slice(1, -1):
				node = node[key]
			node[path[-1]] = JSON.parse_string(arg.get_slice("=", 1))
		elif "=" in arg:
			o[arg.get_slice("=", 0)] = int(arg.get_slice("=", 1))
		patient = patient and arg != "presse"
	for n in int(o.mondes):
		var world: World = World.new()
		world.setup(o.graine * 100 + n)
		for i in int(Data.balance.world.burn_in_years) * 52:
			world.tick()
		var coach: float = 0.0
		var past: Array = []
		for generation in int(o.lignee):
			var identity: Dictionary = {"first_name": "Test", "last_name": "Automatique", "style": world.rng.randi() % 4,
				"country": world.rng.randi() % Data.countries.size()}
			# L'expert lit l'écran de création : il choisit un petit pays.
			while strategy == "expert" and Data.countries[identity.country].weight >= 32:
				identity.country = world.rng.randi() % Data.countries.size()
			if int(o.style) >= 0:
				identity.style = int(o.style)
			var career: Career = Career.start(world, identity, coach, past)
			var bot: Bot = Bot.new()
			bot.strategy = strategy
			bot.patient = patient
			bot.order = order
			bot.sponsor = sponsor
			bot.climbing = climbing
			bot.provoking = provoking
			bot.auto_chance = int(o.auto)
			var m: Dictionary = bot.play_career(career)
			var end: Dictionary = career.retire()
			coach = end.coach
			past = end.lineage
			m.generation = generation + 1
			m.style = Data.styles[identity.style].id
			print("CARRIERE ", JSON.stringify(m))
	quit()
