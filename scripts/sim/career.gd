class_name Career
extends RefCounted
## Carrière du joueur : entraînement, matériel, combats, récupération, héritage.
## L'interface et le joueur automatique n'agissent que par les fonctions publiques.

signal week_passed

const SAVE_VERSION: int = 1

var world: World
var player: Boxer
var look: Dictionary = {}
var money: float = 0.0
## Palier de matériel par stat, de 1 à 6.
var tiers: PackedInt32Array = [1, 1, 1, 1, 1, 1]
var training: int = 0
## Semaines de récupération restantes.
var recovery: float = 0.0
var week_progress: float = 0.0
var offers: Array[Dictionary] = []
var offers_week: int = 0
## Adversaires déjà croisés : id -> [combats, défaites du joueur].
var met: Dictionary = {}
var titles_won: Dictionary = {"nation": 0, "continent": 0, "world": 0}
var best_nation_rank: int = 9999
var best_world_rank: int = 9999
var peak_level: float = 0.0
## Points d'entraîneur hérités des boxeurs précédents, et leur palmarès.
var coach_points: float = 0.0
var lineage: Array = []
var prototype: bool = false
## Stats que le joueur peut travailler ; les autres suivent (prototype).
var trainable: PackedInt32Array = [0, 1, 2, 3, 4, 5]
var max_tier: int = 6

var _c: Dictionary = Data.balance.career
var _time: Dictionary = Data.balance.time


## identity : first_name, last_name, country, style, look.
static func start(new_world: World, identity: Dictionary, is_prototype: bool, coach: float = 0.0, past: Array = []) -> Career:
	var career: Career = Career.new()
	career.world = new_world
	career.coach_points = coach
	career.lineage = past
	career._set_prototype(is_prototype)
	var b: Boxer = Boxer.new()
	b.is_player = true
	b.first_name = identity.first_name
	b.last_name = identity.last_name
	b.country = identity.country
	b.style = identity.style
	b.birth_week = new_world.week - int(career._time.start_age * career._time.weeks_per_year)
	var bonus: float = minf(coach * career._c.heritage.stat_per_point, career._c.heritage.stat_max)
	for i in Boxer.STAT_COUNT:
		b.stats[i] = career._c.start_stat + bonus + (career._c.style_start_bonus if career._favored(b.style, i) else 0.0)
	b.points = new_world._starting_points(b)
	career.player = b
	career.look = identity.get("look", {})
	career.money = career._c.start_money + coach * career._c.heritage.money_per_point
	career.training = career.trainable[0]
	new_world.add_boxer(b)
	new_world.refresh()
	career._note_progress()
	career.refresh_offers()
	return career


func _set_prototype(value: bool) -> void:
	prototype = value
	if value:
		trainable = []
		for id: String in Data.balance.prototype.stats:
			trainable.append(Data.stat_ids.find(id))
		max_tier = int(Data.balance.prototype.max_tier)


func _favored(style: int, stat: int) -> bool:
	return Data.stat_ids[stat] in Data.styles[style].stats


# --- Temps -------------------------------------------------------------------

## Avance le calendrier, semaine entière par semaine entière.
func advance(weeks: float) -> void:
	while weeks > 0.0 and not is_finished():
		var step: float = minf(weeks, 1.0 - week_progress)
		_live(step)
		weeks -= step
		week_progress += step
		if week_progress >= 0.99999:
			week_progress = 0.0
			world.tick()
			_age_body()
			_note_progress()
			if world.week - offers_week >= int(_c.offer_refresh_weeks):
				refresh_offers()
			week_passed.emit()


## Hors ligne : entraînement et récupération seulement, calendrier en pause.
## Renvoie le nombre de semaines d'entraînement gagnées.
func advance_offline(seconds: float) -> float:
	var weeks: float = clampf(seconds, 0.0, _time.offline_max_hours * 3600.0) / _time.seconds_per_week
	_live(weeks)
	return weeks


func _live(weeks: float) -> void:
	var resting: float = minf(weeks, recovery)
	recovery -= resting
	var effort: float = resting * _c.training_while_recovering + (weeks - resting)
	var cap: float = stat_cap(training)
	if player.stats[training] < cap:
		player.stats[training] = minf(cap, player.stats[training] + training_rate(training) * effort)
	_follow()


## Points gagnés par semaine de pleine forme.
func training_rate(stat: int) -> float:
	var rate: float = Data.equipment.tiers[tiers[stat] - 1].gain_per_week
	if _favored(player.style, stat):
		rate *= 1.0 + _c.style_training_bonus
	return rate * (1.0 + minf(coach_points * _c.heritage.training_per_point, _c.heritage.training_max))


func stat_cap(stat: int) -> float:
	return Data.equipment.tiers[tiers[stat] - 1].cap


## Dans le prototype, les stats non travaillées suivent la moyenne des autres.
func _follow() -> void:
	if trainable.size() == Boxer.STAT_COUNT:
		return
	var mean: float = 0.0
	for i in trainable:
		mean += player.stats[i] / trainable.size()
	for i in Boxer.STAT_COUNT:
		if i not in trainable:
			player.stats[i] = maxf(player.stats[i], mean)


func _age_body() -> void:
	if age() < _c.decline_age:
		return
	for i in Boxer.STAT_COUNT:
		player.stats[i] = maxf(1.0, player.stats[i] - _c.decline_per_year[i] / _time.weeks_per_year)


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


## Rang national à atteindre dans le prototype, selon la taille du pays.
func goal_rank() -> int:
	return maxi(5, int(world.nation_ranking[player.country].size() * Data.balance.prototype.goal_nation_share))


# --- Matériel ----------------------------------------------------------------

func train(stat: int) -> void:
	if stat in trainable:
		training = stat


## Prix du palier suivant, ou -1 s'il n'y en a plus.
func upgrade_cost(stat: int) -> float:
	if stat not in trainable or tiers[stat] >= max_tier:
		return -1.0
	return Data.equipment.tiers[tiers[stat]].cost


func buy(stat: int) -> bool:
	var cost: float = upgrade_cost(stat)
	if cost < 0.0 or money < cost:
		return false
	money -= cost
	tiers[stat] += 1
	return true


# --- Adversaires -------------------------------------------------------------

func refresh_offers() -> void:
	offers_week = world.week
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
	if prototype and Data.balance.prototype.nation_only:
		return pool
	var continent: int = Data.continent_of[player.country]
	if world.rank_nation(player) <= int(_c.continent_from_nation_rank):
		pool.assign(world.continent_ranking[continent])
	if world.rank_continent(player) <= int(_c.world_from_continent_rank):
		pool.assign(world.ranking)
	return pool


func _add_title_offers() -> void:
	for index in world.belts_for(player):
		var belt: Dictionary = world.belts[index]
		if prototype and Data.balance.prototype.nation_only and belt.scope != "nation":
			continue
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
	var factor: float = _c.fair_purse_factor if fair else 1.0
	if belt >= 0:
		factor = _c.purse_title_factor[world.belts[belt].scope]
	offers.append({"boxer": boxer, "chance": chance, "belt": belt, "holder": holder, "fair": fair,
		"purse": _round_money(_c.purse_base * exp(_c.purse_growth * _capped_level(boxer)) * factor),
		"risk": risk_of(boxer), "rival": is_rival(boxer.id)})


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
	return recovery <= 0.0 and not is_finished()


## Joue le combat et applique tout de suite ses conséquences.
func fight(offer: Dictionary, record: bool = true) -> Dictionary:
	var foe: Boxer = offer.boxer
	var is_title: bool = offer.belt >= 0
	var before: int = world.rank_nation(player)
	var world_before: int = world.rank_world(player)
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
	var purse: float = offer.purse if won else _round_money(offer.purse * _c.purse_loss_factor)
	money += purse
	recovery = _c.recovery_base + _c.recovery_per_level * foe.level() + _c.recovery_per_damage * result.damage[0]
	if ko and not won:
		recovery += _c.recovery_ko
	refresh_offers()
	return {"won": won, "result": result, "purse": purse, "recovery": recovery, "reasons": reasons.reasons,
		"advice": reasons.advice, "rank_before": before, "rank_after": world.rank_nation(player),
		"world_before": world_before, "world_after": world.rank_world(player), "offer": offer}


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
	return {"version": SAVE_VERSION, "world": world.to_dict(), "look": look, "money": money, "tiers": tiers,
		"training": training, "recovery": recovery, "week_progress": week_progress, "met": met, "titles": titles_won,
		"best_nation": best_nation_rank, "best_world": best_world_rank, "peak": peak_level, "coach": coach_points,
		"lineage": lineage, "prototype": prototype}


static func from_dict(d: Dictionary) -> Career:
	if d.get("version", 0) != SAVE_VERSION:
		return null
	var career: Career = Career.new()
	career.world = World.from_dict(d.world)
	career.player = career.world.player
	if career.player == null:
		return null
	career._set_prototype(d.prototype)
	career.look = d.look
	career.money = d.money
	career.tiers = d.tiers
	career.training = d.training
	career.recovery = d.recovery
	career.week_progress = d.week_progress
	career.met = d.met
	career.titles_won = d.titles
	career.best_nation_rank = d.best_nation
	career.best_world_rank = d.best_world
	career.peak_level = d.peak
	career.coach_points = d.coach
	career.lineage = d.lineage
	career.refresh_offers()
	return career
