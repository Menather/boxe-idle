class_name Career
extends RefCounted
## Carrière du joueur : entraînement, matériel, combats, récupération, héritage.
## L'interface et le joueur automatique n'agissent que par les fonctions publiques.
## Deux horloges : l'entraînement et la récupération suivent le temps réel (live), le
## calendrier n'avance qu'avec les combats et le travail (fight, work). L'argent fixe les plafonds.

## Fin d'une journée de travail : la paie vient d'être versée.
signal shift_ended(pay: float, promoted: bool)

const SAVE_VERSION: int = 2

var world: World
var player: Boxer
var look: Dictionary = {}
var money: float = 0.0
## Niveau de matériel par stat, à partir de 0. Chaque palier compte levels_per_tier niveaux.
var gear: PackedInt32Array = [0, 0, 0, 0, 0, 0]
var training: int = 0
## Secondes réelles de récupération restantes.
var recovery: float = 0.0
## Secondes réelles de travail restantes, durée totale et paie promise.
var shift: float = 0.0
var shift_length: float = 0.0
var shift_pay: float = 0.0
## Missions terminées : elles font monter en grade.
var shifts: int = 0
var offers: Array[Dictionary] = []
## Adversaires déjà croisés : id -> [combats, défaites du joueur].
var met: Dictionary = {}
var titles_won: Dictionary = {"nation": 0, "continent": 0, "world": 0}
var best_nation_rank: int = 9999
var best_world_rank: int = 9999
var peak_level: float = 0.0
## Points d'entraîneur hérités des boxeurs précédents, et leur palmarès.
var coach_points: float = 0.0
var lineage: Array = []

var _c: Dictionary = Data.balance.career
var _time: Dictionary = Data.balance.time


## identity : first_name, last_name, country, style, look.
static func start(new_world: World, identity: Dictionary, coach: float = 0.0, past: Array = []) -> Career:
	var career: Career = Career.new()
	career.world = new_world
	career.coach_points = coach
	career.lineage = past
	var b: Boxer = Boxer.new()
	b.is_player = true
	b.first_name = identity.first_name
	b.last_name = identity.last_name
	b.country = identity.country
	b.style = identity.style
	b.birth_week = new_world.week - int(career._time.start_age * career._time.weeks_per_year)
	career.gear.fill(int(minf(coach * career._c.heritage.gear_per_point, career._c.heritage.gear_max)))
	for i in Boxer.STAT_COUNT:
		b.stats[i] = career._c.start_stat + (career._c.style_start_bonus if career._favored(b.style, i) else 0.0)
	b.points = new_world._starting_points(b)
	career.player = b
	career.look = identity.get("look", {})
	career.money = career._c.start_money + coach * career._c.heritage.money_per_point
	new_world.add_boxer(b)
	new_world.refresh()
	career._note_progress()
	career.refresh_offers()
	return career


func _favored(style: int, stat: int) -> bool:
	return Data.stat_ids[stat] in Data.styles[style].stats


# --- Temps -------------------------------------------------------------------

## Temps réel : entraînement et récupération. Le calendrier ne bouge pas.
func live(seconds: float) -> void:
	var resting: float = minf(seconds, recovery)
	recovery -= resting
	var working: float = minf(seconds - resting, shift)
	var effort: float = resting * _c.training_while_recovering + working * _c.work.training + (seconds - resting - working)
	if working > 0.0:
		shift -= working
		if shift <= 0.0:
			_end_shift()
	if _train_for(effort / 60.0):
		_update_chances()


## Travaille la stat choisie jusqu'à son plafond, puis enchaîne sur la plus faible qui a
## encore de la marge. Renvoie vrai si une stat a progressé.
func _train_for(minutes: float) -> bool:
	var progress: bool = false
	while minutes > 0.0:
		if is_capped(training):
			var next: int = _weakest_open_stat()
			if next < 0:
				break
			training = next
		var rate: float = training_rate(training)
		var needed: float = (stat_cap(training) - player.stats[training]) / rate
		player.stats[training] = stat_cap(training) if minutes >= needed else player.stats[training] + rate * minutes
		minutes -= needed
		progress = true
	return progress


func _weakest_open_stat() -> int:
	var best: int = -1
	for i in Boxer.STAT_COUNT:
		if not is_capped(i) and (best < 0 or player.stats[i] < player.stats[best]):
			best = i
	return best


func all_capped() -> bool:
	return _weakest_open_stat() < 0


func live_offline(seconds: float) -> void:
	live(clampf(seconds, 0.0, _time.offline_max_hours * 3600.0))


## Fait passer des semaines de calendrier : le monde combat, le corps vieillit.
func _pass_weeks(weeks: int) -> void:
	for i in weeks:
		if is_finished():
			break
		world.tick()
		_age_body()
		_note_progress()


## Points gagnés par minute réelle de pleine forme.
func training_rate(stat: int) -> float:
	var rate: float = Data.equipment.tiers[tier(stat) - 1].gain_per_minute
	if _favored(player.style, stat):
		rate *= 1.0 + _c.style_training_bonus
	return rate * (1.0 + minf(coach_points * _c.heritage.training_per_point, _c.heritage.training_max))


## Plafond actuel : celui du matériel, moins l'usure de l'âge.
func stat_cap(stat: int) -> float:
	return maxf(1.0, gear_cap(gear[stat]) - age_loss(stat))


func age_loss(stat: int) -> float:
	return maxf(0.0, age() - _c.decline_age) * _c.decline_per_year[stat]


func is_capped(stat: int) -> bool:
	return player.stats[stat] >= stat_cap(stat) - 0.01


func _age_body() -> void:
	if age() < _c.decline_age:
		return
	for i in Boxer.STAT_COUNT:
		player.stats[i] = minf(player.stats[i], stat_cap(i))


func age() -> float:
	return player.age(world.week)


func can_retire() -> bool:
	return age() >= _time.retire_from_age


func is_finished() -> bool:
	return age() >= _time.retire_forced_age


func _note_progress() -> void:
	best_nation_rank = mini(best_nation_rank, world.rank_nation(player))
	best_world_rank = mini(best_world_rank, world.rank_world(player))
	peak_level = maxf(peak_level, player.level())


## Prochaine étape de la carrière : portée du titre visé, rang actuel et rang qui en ouvre
## la porte. La portée est vide une fois le titre mondial gagné.
func goal() -> Dictionary:
	var contender: int = int(Data.balance.titles.contender_rank)
	if titles_won.nation == 0 and titles_won.continent == 0 and titles_won.world == 0:
		return {"scope": "nation", "rank": world.rank_nation(player), "target": contender}
	if titles_won.continent == 0 and titles_won.world == 0:
		return {"scope": "continent", "rank": world.rank_continent(player), "target": contender}
	if titles_won.world == 0:
		return {"scope": "world", "rank": world.rank_world(player), "target": contender}
	return {"scope": "", "rank": world.rank_world(player), "target": 1}


# --- Matériel ----------------------------------------------------------------

func train(stat: int) -> void:
	training = stat


## Palier de matériel, de 1 à 6 : il fixe l'équipement, le décor et le rythme.
func tier(stat: int) -> int:
	return gear[stat] / int(Data.equipment.levels_per_tier) + 1


## Niveau dans le palier, à partir de 1.
func tier_level(stat: int) -> int:
	return gear[stat] % int(Data.equipment.levels_per_tier) + 1


## Plafond donné par un niveau de matériel, avant l'usure de l'âge.
static func gear_cap(level: int) -> float:
	var per_tier: int = int(Data.equipment.levels_per_tier)
	var top: float = Data.equipment.tiers[level / per_tier].cap
	var bottom: float = Data.equipment.tiers[level / per_tier - 1].cap if level >= per_tier else Data.equipment.base_cap
	return lerpf(bottom, top, float(level % per_tier + 1) / per_tier)


## Nom du matériel d'une stat à un niveau donné, par défaut l'actuel.
func gear_name(stat: int, level: int = -1) -> String:
	var at: int = gear[stat] if level < 0 else level
	var per_tier: int = int(Data.equipment.levels_per_tier)
	return Data.equipment["items"][Data.stat_ids[stat]][at / per_tier].levels[at % per_tier]


## Prix du niveau suivant, ou -1 s'il n'y en a plus.
func upgrade_cost(stat: int) -> float:
	var next: int = gear[stat] + 1
	var per_tier: int = int(Data.equipment.levels_per_tier)
	if next >= Data.equipment.tiers.size() * per_tier:
		return -1.0
	var cost: Dictionary = _c.gear_cost
	var price: float = cost.base * exp(cost.growth * gear_cap(next))
	if next % per_tier == 0:
		price *= cost.new_tier_factor
	return _round_money(price * (1.0 - minf(coach_points * _c.heritage.discount_per_point, _c.heritage.discount_max)))


func buy(stat: int) -> bool:
	var cost: float = upgrade_cost(stat)
	if cost < 0.0 or money < cost:
		return false
	money -= cost
	gear[stat] += 1
	return true


# --- Adversaires -------------------------------------------------------------

func refresh_offers() -> void:
	offers.clear()
	_add_title_offers()
	var used: Array = offers.map(func(o: Dictionary) -> int: return o.boxer.id)
	var pool: Array[Boxer] = []
	for boxer in _opponent_pool():
		if boxer.belt < 0 and not boxer.is_player and boxer.id != player.last_opponent and boxer.id not in used:
			pool.append(boxer)
	var chances: PackedFloat32Array = []
	for boxer in pool:
		chances.append(FightFormula.win_chance(player, boxer))
	var rival: int = _pick_rival(pool, chances)
	if rival >= 0:
		_add_offer(pool[rival], -1)
		pool.remove_at(rival)
		chances.remove_at(rival)
	var best: float = 0.0
	for target: float in _c.offer_chances:
		if pool.is_empty() or offers.size() >= 4:
			break
		var pick: int = 0
		var distance: float = INF
		for i in pool.size():
			# Un peu de hasard pour ne pas revoir toujours les mêmes têtes.
			var d: float = absf(chances[i] - target) + world.rng.randf() * 0.08
			if d < distance:
				distance = d
				pick = i
		# Un choix trop loin de la cible n'apporte rien si l'offre existe déjà.
		if distance < 0.2 or offers.size() < 2:
			best = maxf(best, chances[pick])
			_add_offer(pool[pick], -1)
			pool.remove_at(pick)
			chances.remove_at(pick)
	# Jamais bloqué : un combat de kermesse, hors classement, reste toujours jouable.
	if best < _c.fair_offer_min_chance or offers.size() < 3:
		_add_offer(_fair_opponent(), -1, true)
	offers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.chance > b.chance)


func _opponent_pool() -> Array[Boxer]:
	var pool: Array[Boxer] = []
	pool.assign(world.nation_ranking[player.country])
	var continent: int = Data.continent_of[player.country]
	if world.rank_nation(player) <= int(_c.continent_from_nation_rank):
		pool.assign(world.continent_ranking[continent])
	if world.rank_continent(player) <= int(_c.world_from_continent_rank):
		pool.assign(world.ranking)
	return pool


func _add_title_offers() -> void:
	for index in world.belts_for(player):
		var belt: Dictionary = world.belts[index]
		if belt.holder == player.id:
			var challengers: Array[Boxer] = world.contenders(index, int(Data.balance.titles.contender_rank))
			if not challengers.is_empty():
				_add_offer(challengers[world.rng.randi() % challengers.size()], index)
		elif world.can_challenge(player, index):
			var rank: int = world.scope_ranking(index).find(player) + 1
			if rank > int(Data.balance.titles.contender_rank):
				continue
			var holder: Boxer = world.by_id.get(belt.holder)
			if holder == null:
				var list: Array[Boxer] = world.contenders(index, 1)
				holder = list[0] if not list.is_empty() else null
			if holder != null:
				_add_offer(holder, index)


func _pick_rival(pool: Array[Boxer], chances: PackedFloat32Array) -> int:
	for i in pool.size():
		if is_rival(pool[i].id) and chances[i] > 0.12 and chances[i] < 0.88 and world.rng.randf() < 0.5:
			return i
	return -1


func is_rival(id: int) -> bool:
	return met.has(id) and (met[id][0] >= int(_c.rival_after_fights) or met[id][1] > 0)


func _fair_opponent() -> Boxer:
	var b: Boxer = world.generate(player.country)
	var parts: PackedStringArray = Data.names.fair[world.rng.randi() % Data.names.fair.size()].split(", ")
	b.first_name = parts[0]
	b.last_name = ""
	b.nickname = parts[1]
	b.id = -1
	# Même style que le joueur : pas de mauvaise surprise dans le combat de secours.
	b.style = player.style
	b.birth_week = world.week - world.rng.randi_range(24, 44) * int(_time.weeks_per_year)
	b.points = 0.0
	for i in Boxer.STAT_COUNT:
		b.stats[i] = maxf(1.0, player.level() + _c.fair_level_offset + world.rng.randf_range(-2, 2))
	return b


func _add_offer(boxer: Boxer, belt: int, fair: bool = false) -> void:
	var holder: int = -1
	if belt >= 0:
		holder = 0 if player.belt == belt else (1 if boxer.belt == belt else -1)
	var chance: float = FightFormula.win_chance(player, boxer, holder)
	var factor: float = (_c.fair_purse_factor if fair else 1.0) * _risk_factor(chance)
	if belt >= 0:
		factor = _c.purse_title_factor[world.belts[belt].scope]
	var purse: float = _round_money(_level_purse(_capped_level(boxer)) * factor)
	var weeks: float = _c.weeks_title if belt >= 0 else (_c.weeks_fair if fair else _c.weeks_fight)
	offers.append({"boxer": boxer, "chance": chance, "belt": belt, "holder": holder, "fair": fair,
		"purse": purse, "purse_loss": _round_money(purse * _c.purse_loss_factor), "weeks": int(weeks),
		"risk": risk_of(boxer), "rival": is_rival(boxer.id)})


func _level_purse(level: float) -> float:
	return _c.purse_base * exp(_c.purse_growth * level)


## Le risque paie de plus en plus : un combat à pile ou face vaut bien mieux qu'un facile.
func _risk_factor(chance: float) -> float:
	return 1.0 + _c.purse_risk_bonus * pow(1.0 - chance, _c.purse_risk_power)


## La bourse est signée, mais les chances suivent les progrès du joueur.
func _update_chances() -> void:
	for offer in offers:
		offer.chance = FightFormula.win_chance(player, offer.boxer, offer.holder)
		offer.risk = risk_of(offer.boxer)


## Un adversaire très au-dessus du joueur ne fait pas exploser la bourse.
func _capped_level(boxer: Boxer) -> float:
	return minf(boxer.level(), player.level() + 12.0)


static func _round_money(value: float) -> float:
	var step: float = pow(10.0, maxf(0.0, floorf(log(value) / log(10.0)) - 1.0))
	return roundf(value / step) * step


## Risque de blessure : 0 faible, 1 moyen, 2 élevé. Dépend de la force reçue.
func risk_of(boxer: Boxer) -> int:
	var gap: float = boxer.stats[FightEngine.FORCE] - player.stats[FightEngine.CHIN] + (boxer.level() - player.level()) * 0.5
	return 0 if gap < -4.0 else (1 if gap < 6.0 else 2)


# --- Combat ------------------------------------------------------------------

func can_fight() -> bool:
	return recovery <= 0.0 and shift <= 0.0 and not is_finished()


## Joue le combat et applique tout de suite ses conséquences.
func fight(offer: Dictionary, record: bool = true) -> Dictionary:
	var foe: Boxer = offer.boxer
	var is_title: bool = offer.belt >= 0
	var before: int = world.rank_nation(player)
	var world_before: int = world.rank_world(player)
	# La salle se remplit selon la réputation d'avant le combat.
	var fame: PackedFloat32Array = [player.reputation, maxf(0.0, foe.reputation)]
	var rounds: int = FightEngine.round_count(minf(player.level(), foe.level()), is_title)
	var result: FightEngine.Result = FightEngine.simulate(player, foe, rounds, world.rng, record, offer.holder)
	var won: bool = result.winner == 0
	var ko: bool = result.method != "points"
	var reasons: Dictionary = FightSummary.explain(player, foe, result, offer.holder)
	if offer.fair:
		player.last_opponent = -1
	else:
		var tally: Array = met.get(foe.id, [0, 0])
		met[foe.id] = [tally[0] + 1, tally[1] + int(not won)]
		world.record_result(player if won else foe, foe if won else player, ko)
	if is_title:
		if won and player.belt != offer.belt:
			titles_won[world.belts[offer.belt].scope] += 1
		world.settle_title(offer.belt, player if won else foe, foe if won else player)
	elif not offer.fair:
		world.add_news("player", ("%s bat %s" if won else "%s s'incline face à %s") % [player.full_name(), foe.full_name()]
			+ (" avant la limite." if ko else " aux points."), player, foe)
	world.refresh()
	_note_progress()
	var after: int = world.rank_nation(player)
	var world_after: int = world.rank_world(player)
	var purse: float = offer.purse if won else offer.purse_loss
	money += purse
	var knocked_out: bool = ko and not won
	recovery = _c.recovery_base + _c.recovery_per_level * foe.level() + _c.recovery_per_damage * result.damage[0]
	var weeks: int = offer.weeks + int(_c.weeks_per_damage * result.damage[0])
	if knocked_out:
		recovery += _c.recovery_ko
		weeks += int(_c.weeks_ko)
	_pass_weeks(weeks)
	refresh_offers()
	return {"won": won, "result": result, "purse": purse, "recovery": recovery, "weeks": weeks, "reasons": reasons.reasons,
		"advice": reasons.advice, "rank_before": before, "rank_after": after,
		"world_before": world_before, "world_after": world_after, "offer": offer, "reputation": fame}


# --- Travail -----------------------------------------------------------------

## Grade actuel, index dans Data.work.jobs.
func job_index() -> int:
	var index: int = 0
	for i in Data.work.jobs.size():
		if shifts >= int(Data.work.jobs[i].shifts):
			index = i
	return index


func job() -> Dictionary:
	return Data.work.jobs[job_index()]


## Missions restantes avant la promotion, 0 au sommet.
func shifts_to_promotion() -> int:
	var next: int = job_index() + 1
	return int(Data.work.jobs[next].shifts) - shifts if next < Data.work.jobs.size() else 0


## Paie d'une mission : entre la bourse d'un combat facile et celle d'un combat difficile
## au niveau du joueur, de plus en plus près du second avec le grade.
func wage() -> float:
	return roundf(lerpf(_typical_purse(_c.work.easy_chance), _typical_purse(_c.work.hard_chance), job().share))


## Bourse d'un adversaire classé contre qui le joueur aurait ces chances.
func _typical_purse(chance: float) -> float:
	var total: float = 0.0
	for weight: float in Data.balance.fight_formula.weights:
		total += weight
	return _level_purse(player.level() - log(chance / (1.0 - chance)) / total) * _risk_factor(chance)


## Le travail prend la place d'un combat : des semaines au calendrier, puis un temps de
## travail réel au lieu de la récupération. La paie tombe à la fin.
func work() -> bool:
	if not can_fight():
		return false
	shift_pay = wage()
	shift_length = job().seconds
	shift = shift_length
	_pass_weeks(int(_c.work.weeks))
	refresh_offers()
	return true


func _end_shift() -> void:
	shift = 0.0
	var before: int = job_index()
	shifts += 1
	money += shift_pay
	shift_ended.emit(shift_pay, job_index() > before)


# --- Fin de carrière ---------------------------------------------------------

func heritage_points() -> float:
	var h: Dictionary = _c.heritage
	var total: float = peak_level * h.points_per_level
	for scope: String in titles_won:
		total += h.points[scope] * mini(titles_won[scope], 1)
	return total


## Retire le joueur du monde. La carrière suivante reprend ce monde et ces bonus.
func retire() -> Dictionary:
	var entry: Dictionary = {"name": player.full_name(), "record": player.record(), "age": int(age()),
		"titles": titles_won.duplicate(), "best_nation": best_nation_rank, "best_world": best_world_rank}
	var past: Array = lineage.duplicate()
	past.append(entry)
	var gained: float = heritage_points()
	world.retire(player)
	world.refresh()
	return {"entry": entry, "gained": gained, "coach": coach_points + gained, "lineage": past}


# --- Sauvegarde --------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "world": world.to_dict(), "look": look, "money": money, "gear": gear,
		"training": training, "recovery": recovery,
		"shift": shift, "shift_length": shift_length, "shift_pay": shift_pay, "shifts": shifts, "met": met, "titles": titles_won,
		"best_nation": best_nation_rank, "best_world": best_world_rank, "peak": peak_level, "coach": coach_points,
		"lineage": lineage, "offers": offers.map(_pack_offer)}


## Sauvegarde du prototype à deux stats : les quatre autres reçoivent le matériel qui
## correspond à leur niveau, et l'argent revient à l'échelle des prix actuels.
func _open_all_stats() -> void:
	money *= _c.prototype_money_factor
	for i in Boxer.STAT_COUNT:
		while gear_cap(gear[i]) < player.stats[i]:
			gear[i] += 1


## Un adversaire classé est retrouvé par son id, un adversaire de kermesse est écrit en entier.
func _pack_offer(offer: Dictionary) -> Dictionary:
	var packed: Dictionary = offer.duplicate()
	packed.boxer = offer.boxer.to_array() if offer.fair else offer.boxer.id
	return packed


static func from_dict(d: Dictionary) -> Career:
	if d.get("version", 0) != SAVE_VERSION:
		return null
	var career: Career = Career.new()
	career.world = World.from_dict(d.world)
	career.player = career.world.player
	if career.player == null:
		return null
	career.look = d.look
	career.money = d.money
	career.gear = d.gear
	career.training = d.training
	career.recovery = d.recovery
	# Absents des sauvegardes d'avant le travail.
	career.shift = d.get("shift", 0.0)
	career.shift_length = d.get("shift_length", 0.0)
	career.shift_pay = d.get("shift_pay", 0.0)
	career.shifts = d.get("shifts", 0)
	career.met = d.met
	career.titles_won = d.titles
	career.best_nation_rank = d.best_nation
	career.best_world_rank = d.best_world
	career.peak_level = d.peak
	career.coach_points = d.coach
	career.lineage = d.lineage
	if d.get("prototype", false):
		career._open_all_stats()
	for packed: Dictionary in d.offers:
		packed.boxer = Boxer.from_array(packed.boxer) if packed.fair else career.world.by_id[packed.boxer]
		career.offers.append(packed)
	return career
