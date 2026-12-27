class_name FightEngine
extends RefCounted
## Combat détaillé, échange par échange. Tout dépend d'écarts de stats, jamais de
## valeurs absolues : un écart de 10 points pèse autant chez les débutants que chez
## les champions, ce qui permet à la formule rapide de le résumer.

const FORCE: int = 0
const SPEED: int = 1
const STAMINA: int = 2
const DEFENSE: int = 3
const TECHNIQUE: int = 4
const CHIN: int = 5
## Consignes du coin, noms de fight_engine.orders. « normal » ne change rien au combat.
const ORDERS: Array[String] = ["careful", "normal", "knockout"]
## Coups que la consigne K.-O. cherche et que la prudence évite.
const HEAVY: Array[String] = ["hook", "uppercut"]


class Result:
	extends RefCounted
	var winner: int = 0
	## "ko", "tko" ou "points".
	var method: String = "points"
	var rounds: int = 0
	var last_round: int = 0
	var thrown: PackedInt32Array = [0, 0]
	var landed: PackedInt32Array = [0, 0]
	var damage: PackedFloat32Array = [0, 0]
	var knockdowns: PackedInt32Array = [0, 0]
	var health: PackedFloat32Array = [0, 0]
	var energy: PackedFloat32Array = [1, 1]
	var form: PackedFloat32Array = [0, 0]
	## Total des trois juges.
	var cards: Array = [[0, 0], [0, 0], [0, 0]]
	var events: Array[Dictionary] = []
	var duration: float = 0.0
	## Instant du dernier coup d'un K.-O., avant le compte ; la durée entière aux points.
	var ended: float = 0.0
	## Échanges joués alors que le point faible de b était touché.
	var exposed: int = 0


static func round_count(level: float, is_title: bool) -> int:
	var c: Dictionary = Data.balance.fight_engine
	if is_title:
		return int(c.title_rounds)
	var count: int = 0
	for step: Array in c.rounds_by_level:
		if level >= step[0]:
			count = int(step[1])
	return count


## damage[i] et knockdowns[i] sont subis par i ; thrown et landed sont donnés par i.
## orders : consignes données à a, [instant, nom], dans l'ordre. Une consigne vaut pour les échanges
## qui commencent après elle : avec la même graine, tout ce qui précède reste identique.
## weak : point faible de b, voir data/specials.json. `order` est la consigne qui le touche, ou
## « switch » pour les `seconds` qui suivent chaque changement. Vide : rien ne change.
static func simulate(a: Boxer, b: Boxer, rounds: int, rng: RandomNumberGenerator, record: bool = true,
		holder: int = -1, orders: Array = [], weak: Dictionary = {}) -> Result:
	var c: Dictionary = Data.balance.fight_engine
	var punches: Dictionary = c.punches
	var kinds: Array = punches.keys()
	var normal: PackedFloat32Array = _weights(punches, c.orders.normal)
	var weights: PackedFloat32Array = normal
	var plan: Dictionary = c.orders.normal
	var next_order: int = 0
	var r: Result = Result.new()
	r.rounds = rounds
	var s: Array[PackedFloat32Array] = [a.stats, b.stats]
	var health: PackedFloat32Array = [c.health, c.health]
	var energy: PackedFloat32Array = [1.0, 1.0]
	var edge: float = FightFormula.style_edge(a, b) * float(c.style_accuracy_points)
	var per_round: int = maxi(1, int(c.exchanges) / rounds)
	var step: float = float(c.duration_seconds) / (per_round * rounds)
	var base_logit: float = log(c.accuracy_base / (1.0 - c.accuracy_base))
	var time: float = 0.0
	# Le jour avec et le jour sans : ce qui garde une chance à l'outsider.
	r.form = [rng.randfn(0.0, c.form_deviation), rng.randfn(0.0, c.form_deviation)]
	if holder >= 0:
		r.form[holder] += c.holder_form

	for n in range(1, rounds + 1):
		r.last_round = n
		var round_damage: PackedFloat32Array = [0, 0]
		var round_downs: PackedInt32Array = [0, 0]
		if record:
			r.events.append({"t": time, "type": "round", "round": n})
		for x in per_round:
			while next_order < orders.size() and time > orders[next_order][0]:
				plan = c.orders[orders[next_order][1]]
				weights = _weights(punches, plan)
				next_order += 1
			var exposed: bool = not weak.is_empty() and _is_exposed(weak, orders, next_order, time)
			if exposed:
				if record and r.exposed == 0:
					r.events.append({"t": time, "type": "weak"})
				r.exposed += 1
			var tired: PackedFloat32Array = [(1.0 - energy[0]) * c.fatigue_points - r.form[0], (1.0 - energy[1]) * c.fatigue_points - r.form[1]]
			var lead: float = (s[0][SPEED] - tired[0] - s[1][SPEED] + tired[1]) / c.initiative_scale
			var who: int = 0 if rng.randf() < 1.0 / (1.0 + exp(-lead)) else 1
			var foe: int = 1 - who
			var hits: int = 1
			while hits < 4 and rng.randf() < c.combo_chance:
				hits += 1
			var skill: float = s[who][TECHNIQUE] * 0.75 + s[who][SPEED] * 0.25 - tired[who]
			var guard: float = s[foe][DEFENSE] * 0.85 + s[foe][SPEED] * 0.15 - tired[foe]
			var aim: float = base_logit + (skill - guard + (edge if who == 0 else -edge)) / c.accuracy_scale
			var power: float = exp((s[who][FORCE] - s[foe][CHIN]) / c.damage_scale)
			if who == 0:
				aim += plan.aim
				power *= plan.power
			else:
				aim -= plan.guard
			var effort: float = plan.energy if who == 0 else 1.0
			if exposed:
				if who == 0:
					aim += weak.aim
					power *= weak.power
				else:
					aim -= weak.guard
					effort *= weak.drain
			for h in hits:
				var kind: String = kinds[rng.rand_weighted(weights if who == 0 else normal)]
				var punch: Dictionary = punches[kind]
				var hit: bool = rng.randf() < 1.0 / (1.0 + exp(-(aim + punch.accuracy)))
				var dealt: float = 0.0
				r.thrown[who] += 1
				if hit:
					dealt = punch.damage * power * rng.randf_range(0.6, 1.4)
					r.landed[who] += 1
					health[foe] -= dealt
					r.damage[foe] += dealt
					round_damage[foe] += dealt
				energy[who] = maxf(0.0, energy[who] - effort * c.energy_cost * exp((s[foe][STAMINA] - s[who][STAMINA]) / c.energy_scale))
				if record:
					r.events.append({"t": time + step * h / hits, "type": "punch", "who": who, "kind": kind, "hit": hit,
						"damage": dealt, "health": health.duplicate(), "energy": energy.duplicate()})
				if not hit:
					continue
				var weakness: float = 1.0 - health[foe] / c.knockdown_health
				if health[foe] <= 0.0 or (weakness > 0.0 and rng.randf() < c.knockdown_chance * weakness * dealt / 4.0):
					r.knockdowns[foe] += 1
					round_downs[foe] += 1
					var stands: bool = health[foe] > 0.0 and rng.randf() < c.get_up_base + c.get_up_per_health * health[foe] + 0.3
					var stopped: bool = r.knockdowns[foe] >= int(c.max_knockdowns)
					if record:
						r.events.append({"t": time + step * h / hits + 0.1, "type": "down", "who": foe, "up": stands and not stopped,
							"health": health.duplicate(), "energy": energy.duplicate()})
					r.ended = time + step * h / hits
					time += c.count_seconds
					if not stands or stopped:
						r.winner = who
						r.method = "tko" if stands else "ko"
						r.health = health
						r.energy = energy
						r.duration = time
						return r
					break
			time += step
		for judge: Array in r.cards:
			var margin: float = round_damage[1] - round_damage[0] + rng.randfn(0.0, c.judge_noise)
			judge[0] += 10 - (0 if margin >= 0 else 1) - round_downs[0]
			judge[1] += 10 - (0 if margin < 0 else 1) - round_downs[1]
		if n < rounds:
			for i in 2:
				energy[i] = minf(1.0, energy[i] + c.energy_round_recovery)
				health[i] = minf(c.health, health[i] + c.health_round_recovery)
	var votes: int = 0
	for judge: Array in r.cards:
		votes += signi(judge[0] - judge[1])
	if votes == 0:
		votes = 1 if r.damage[1] >= r.damage[0] else -1
	r.winner = 0 if votes > 0 else 1
	r.health = health
	r.energy = energy
	r.duration = time
	r.ended = time
	return r


static func _is_exposed(weak: Dictionary, orders: Array, given: int, time: float) -> bool:
	if given == 0:
		return false
	return time - orders[given - 1][0] < weak.seconds if weak.order == "switch" else orders[given - 1][1] == weak.order


static func _weights(punches: Dictionary, plan: Dictionary) -> PackedFloat32Array:
	var list: PackedFloat32Array = []
	for kind: String in punches:
		list.append(punches[kind].weight * (plan.heavy if kind in HEAVY else 1.0))
	return list
