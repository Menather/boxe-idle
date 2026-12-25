extends SceneTree
## Ce que change la consigne du coin, à stats égales puis avec un écart partout :
## godot --headless --path . --script res://tools/sim_orders.gd [-- nombre_de_combats]
## « suivi » : un joueur attentif, prudent quand il mène, au K.-O. quand il est mené.

const GAPS: Array[float] = [-12.0, -8.0, -4.0, 0.0, 4.0, 8.0, 12.0]
## Écart de PV à partir duquel le joueur attentif change de consigne.
const LEAD: float = 12.0


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	var count: int = int(args[0]) if args.size() > 0 else 4000
	print("écart  consigne   victoires  par K.-O.  subit  battu par K.-O.")
	for gap in GAPS:
		for order: String in FightEngine.ORDERS + ["suivi"]:
			var wins: int = 0
			var kos: int = 0
			var hurt: float = 0.0
			var stopped: int = 0
			for n in count:
				var r: FightEngine.Result = _bout(gap, order, n)
				wins += int(r.winner == 0)
				kos += int(r.winner == 0 and r.method != "points")
				stopped += int(r.winner == 1 and r.method != "points")
				hurt += r.damage[0]
			print("%+4d   %-9s  %5.1f %%    %5.1f %%   %5.1f   %5.1f %%" % [gap, order, 100.0 * wins / count, 100.0 * kos / count, hurt / count, 100.0 * stopped / count])
	quit()


func _bout(gap: float, order: String, seed_: int) -> FightEngine.Result:
	var a: Boxer = Boxer.new()
	var b: Boxer = Boxer.new()
	a.stats.fill(55 + gap * 0.5)
	b.stats.fill(55 - gap * 0.5)
	var orders: Array = [[-1.0, order]] if order != "suivi" else []
	if order != "suivi":
		return _play(a, b, seed_, orders)
	var r: FightEngine.Result = _play(a, b, seed_, orders)
	var now: String = "normal"
	var i: int = 0
	while i < r.events.size():
		var e: Dictionary = r.events[i]
		i += 1
		if not e.has("health"):
			continue
		var lead: float = e.health[0] - e.health[1]
		var wish: String = "careful" if lead > LEAD else ("knockout" if lead < -LEAD else "normal")
		if wish != now:
			now = wish
			orders.append([e.t, wish])
			r = _play(a, b, seed_, orders)
	return r


func _play(a: Boxer, b: Boxer, seed_: int, orders: Array) -> FightEngine.Result:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_ + 1
	return FightEngine.simulate(a, b, 8, rng, true, -1, orders)
