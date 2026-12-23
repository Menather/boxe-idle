extends SceneTree
## Ajuste la formule rapide sur le moteur détaillé (régression logistique) :
## godot --headless --path . --script res://tools/calibrate.gd [-- nombre_de_combats]
## Recopier les valeurs affichées dans data/balance.json > fight_formula.


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = int(args[0]) if args.size() > 0 else 30000
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var rows: Array[PackedFloat32Array] = []
	var outcomes: PackedFloat32Array = []
	var a: Boxer = Boxer.new()
	var b: Boxer = Boxer.new()
	var kos: int = 0
	var duration: float = 0.0
	for n in count:
		var base: float = rng.randf_range(15, 88)
		var gap: float = rng.randfn(0, 6)
		for i in Boxer.STAT_COUNT:
			a.stats[i] = clampf(base + gap + rng.randfn(0, 7), 0, 100)
			b.stats[i] = clampf(base - gap + rng.randfn(0, 7), 0, 100)
		a.style = rng.randi() % 4
		b.style = rng.randi() % 4
		var result: FightEngine.Result = FightEngine.simulate(a, b, FightEngine.round_count(base, false), rng, false)
		var row: PackedFloat32Array = []
		for i in Boxer.STAT_COUNT:
			row.append((a.stats[i] - b.stats[i]) / 10.0)
		row.append(FightFormula.style_edge(a, b))
		rows.append(row)
		outcomes.append(1.0 - result.winner)
		kos += int(result.method != "points")
		duration += result.duration
	var w: PackedFloat32Array = [0, 0, 0, 0, 0, 0, 0]
	for pass_index in 60:
		var grad: PackedFloat32Array = [0, 0, 0, 0, 0, 0, 0]
		for n in count:
			var z: float = 0.0
			for i in 7:
				z += w[i] * rows[n][i]
			var error: float = outcomes[n] - 1.0 / (1.0 + exp(-z))
			for i in 7:
				grad[i] += error * rows[n][i]
		for i in 7:
			w[i] += grad[i] / count * 1.6
	var weights: Array = []
	var total: float = 0.0
	for i in Boxer.STAT_COUNT:
		weights.append(snappedf(w[i] / 10.0, 0.0001))
		total += w[i] / 10.0
	print("weights: ", weights, "\nstyle_bonus: ", snappedf(w[6], 0.01))
	print("10 points d'écart partout : %.0f %% de victoires" % (100.0 / (1.0 + exp(-total * 10))))
	print("Arrêts avant la limite : %.0f %%, durée moyenne : %.0f s" % [100.0 * kos / count, duration / count])
	quit()
