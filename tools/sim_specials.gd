extends SceneTree
## Galas et légendes, victoires sur 100 selon le niveau du joueur et sa consigne :
## godot --headless --path . --script res://tools/sim_specials.gd -- 600
## « juste » touche le point faible dès le début, « trouvé » à la vingtième seconde.


func _initialize() -> void:
	var count: int = int(Lang.args()[0]) if Lang.args().size() > 0 else 600
	var world: World = World.new()
	world.setup(4)
	var career: Career = Career.start(world, {"first_name": "Jean", "last_name": "Essai", "country": 0, "style": 0, "look": {}})
	for foe: Dictionary in Specials.foes("gala") + Specials.foes("legend"):
		print("%s, affiché %d %%" % [foe.name, roundi(foe.chance * 100.0)])
		for level: float in [15.0, 35.0, 60.0, 76.0, 120.0]:
			career.player.stats.fill(level)
			var b: Boxer = Specials.offer(career, foe).boxer
			var plans: Dictionary = {"normal": [], "prudent": [[-1.0, "careful"]], "K.-O.": [[-1.0, "knockout"]]}
			if foe.has("weak"):
				plans["juste"] = _right(foe.weak, 1.0)
				plans["trouvé"] = _right(foe.weak, 20.0)
			var said: PackedStringArray = []
			for plan: String in plans:
				var wins: int = 0
				for n in count:
					var rng: RandomNumberGenerator = RandomNumberGenerator.new()
					rng.seed = n
					var r: FightEngine.Result = FightEngine.simulate(career.player, b, FightEngine.round_count(level, false), rng, false, -1, plans[plan], foe.get("weak", {}))
					wins += int(r.winner == 0)
				said.append("%s %d" % [plan, roundi(wins * 100.0 / count)])
			print("  niveau %d : %s   stats %s" % [level, ", ".join(said), Array(b.stats).map(func(v: float) -> int: return roundi(v))])
	quit()


func _right(weak: Dictionary, from: float) -> Array:
	if weak.order != "switch":
		return [[from, weak.order]]
	var orders: Array = []
	for i in 12:
		orders.append([from + i * weak.seconds, FightEngine.ORDERS[(i + 2) % 3]])
	return orders
