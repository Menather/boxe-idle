class_name Bot
extends RefCounted
## Joueur automatique : enchaîne des carrières entières avec les mêmes actions que le
## joueur, et mesure les titres, le temps réel et les blocages.

const STEP_SECONDS: float = 15.0
const WORK_UNTIL_AGE: float = 26.0
## Ce que vaut, en missions de travail, un combat gagné contre bien mieux classé que soi.
const CLIMB_VALUE: float = 5.0

## equilibre : meilleur gain par semaine, place au classement comprise. farm : combats sûrs. risque : gros coups.
## travail : ne fait que travailler jusqu'à 26 ans, puis joue comme equilibre. moyen : choisit au flair parmi les affiches jouables.
## usine : ne fait que travailler, toute sa carrière, comme un joueur qui n'attend que le prestige.
## expert : pèse les semaines perdues sur K.-O. et achète ce qui fait le plus gagner par euro.
var strategy: String = "equilibre"
## Patient : attend que toutes les stats soient au plafond avant de combattre.
var patient: bool = true
## Chances minimales du mode auto, 0 pour ne jamais s'en servir. Il prend la main dès la première carrière.
var auto_chance: int = 0
## Le mode auto préfère l'adversaire le mieux classé à l'affiche la mieux payée.
var climbing: bool = false
## Consigne donnée à chaque combat, ou « malin » : K.-O. pour un combat mal parti, prudent s'il est facile.
var order: String = "normal"
## Sponsor : aucun si vide, « mieux » pour le plus rentable, sinon toujours celui de ce nom.
var sponsor: String = ""
## Provoque un boxeur dès que possible : la ceinture la plus prenable, sinon celui qui fait le plus grimper.
var provoking: bool = false
## Part des combats où chaque condition est remplie, à peu près, pour choisir au mieux.
const LUCK: Dictionary = {"canvas": 0.35, "hurt": 0.5, "safe": 0.25, "points": 0.85, "ko": 0.15, "risk": 0.2, "won": 0.6, "turn": 0.5}
var career: Career
var seconds: float = 0.0
var _measures: Dictionary = {}
var _purses: float = 0.0
var _primes: float = 0.0


## Achète, s'entraîne, récupère, puis combat une fois.
func play_step() -> void:
	_sign()
	if auto_chance > 0:
		_play_auto()
		return
	# La paie tombe à la fin du travail : elle se dépense avant de se préparer.
	while not career.can_fight():
		_choose_training()
		career.live(STEP_SECONDS)
		seconds += STEP_SECONDS
	_buy()
	while not career.can_fight() or (patient and not _all_capped()):
		_choose_training()
		career.live(STEP_SECONDS)
		seconds += STEP_SECONDS
	_provoke()
	var offer: Dictionary = _choose_offer()
	if offer.is_empty():
		career.work()
		return
	seconds += Data.balance.fight_engine.duration_seconds
	_note_bout(offer, career.fight(offer, false, _order(offer)))


func _sign() -> void:
	if sponsor == "" or not Sponsors.is_free(career):
		return
	var best: String = sponsor
	if sponsor == "mieux":
		var top: float = 0.0
		for s: Dictionary in Sponsors.data.list.filter(func(s: Dictionary) -> bool: return career.courted.has(s.id)):
			var worth: float = s.gain.get("money", 0.0) * (LUCK[s.need.keys()[0]] if s.has("need") else 1.0)
			# Une semaine de plus ou une popularité freinée mangent une part du gain.
			worth -= s.get("cost", {}).get("weeks", 0.0) * 0.11 + s.get("cost", {}).get("fame", 0.0) * 0.25
			if worth > top:
				top = worth
				best = s.id
	Sponsors.sign(career, best)


## Le meilleur joueur possible : il connaît les chances de tous les boxeurs du classement.
func _provoke() -> void:
	if not provoking or Callouts.weeks_left(career) > 0 or not Callouts.pending(career).is_empty():
		return
	var best: Boxer = null
	var top: float = 0.0
	for foe: Boxer in career.world.ranking:
		if foe.is_player or (foe.points < career.player.points and Callouts.stake(career, foe) < 0):
			continue
		var win: float = Callouts.win_chance(career, foe)
		var odds: float = 1.0 / (1.0 + pow(10.0, (foe.points - career.player.points) / Data.balance.ranking.scale))
		var worth: float = win * 10.0 if Callouts.stake(career, foe) >= 0 and win >= 0.2 else win - odds
		if worth <= 0.0:
			continue
		worth *= Callouts.chance(career, foe)
		if worth > top and Callouts.obstacle(career, foe) == "":
			top = worth
			best = foe
	if best == null:
		return
	var answer: Dictionary = Callouts.call_out(career, best)
	_measures.calls = _measures.get("calls", 0) + 1
	_measures.accepted = _measures.get("accepted", 0) + int(answer.accepted)


func _order(offer: Dictionary) -> String:
	if order != "malin":
		return order
	return "knockout" if offer.chance < 0.45 else ("careful" if offer.chance > 0.75 else "normal")


func _note_bout(offer: Dictionary, outcome: Dictionary) -> void:
	_purses += outcome.purse
	if not career.deal.is_empty() and not offer.fair:
		_primes += career.deal.last.prime
	if offer.belt >= 0 and not _measures.is_empty():
		var bout: String = ("keep " if offer.holder == 0 else "take ") + career.world.belts[offer.belt].scope
		var tally: Array = _measures.bouts.get_or_add(bout, [0, 0])
		tally[0] += 1
		tally[1] += int(outcome.won)


## Laisse faire le mode auto. Avant les achats auto, il attendrait toujours si rien ne
## passe la barre alors que tout est au plafond : le joueur revient et travaille une fois.
func _play_auto() -> void:
	var auto: AutoMode = career.auto
	auto.chance = auto_chance
	auto.buying = true
	auto.on = true
	auto.patient = patient
	auto.climbing = climbing
	while true:
		if AutoMode.buying_unlocked(career):
			while auto.shop(career, Data.balance.auto.buy_seconds) >= 0:
				pass
		else:
			_buy()
		career.live(1.0)
		seconds += 1.0
		var offer: Dictionary = auto.next_fight(career, 1.0)
		if not offer.is_empty():
			seconds += Data.balance.fight_engine.duration_seconds + Data.balance.auto.summary_seconds
			_note_bout(offer, career.fight(offer, false, _order(offer)))
			return
		var stuck: bool = not AutoMode.buying_unlocked(career) and auto.wait <= 0.0 and career.can_fight() and _all_capped()
		if stuck:
			_measures.stuck = _measures.get("stuck", 0) + 1
		if stuck or auto.should_work(career):
			career.work()
			return


## Achète toujours le niveau suivant le moins cher, ou le plus rentable pour l'expert.
func _buy() -> void:
	while true:
		var best: int = _next_buy()
		if best < 0 or not career.buy(best):
			return


## Stat à équiper ensuite, -1 quand tout est au maximum.
func _next_buy() -> int:
	var best: int = -1
	for i in Boxer.STAT_COUNT:
		if career.upgrade_cost(i) >= 0.0 and (best < 0 or _price(i) < _price(best)):
			best = i
	return best


func _price(stat: int) -> float:
	var cost: float = career.upgrade_cost(stat)
	if strategy != "expert":
		return cost
	var gain: float = Career.gear_cap(career.gear[stat] + 1) - Career.gear_cap(career.gear[stat])
	return cost / (gain * Data.balance.fight_formula.weights[stat])


func _choose_training() -> void:
	var best: int = -1
	for i in Boxer.STAT_COUNT:
		if not career.is_capped(i) and (best < 0 or career.player.stats[i] < career.player.stats[best]):
			best = i
	if best >= 0:
		career.train(best)


func _all_capped() -> bool:
	for i in Boxer.STAT_COUNT:
		if not career.is_capped(i):
			return false
	return true


## Un choix vide veut dire : aller travailler.
func _choose_offer() -> Dictionary:
	if strategy == "usine":
		return {}
	var best: Dictionary = {}
	var score: float = -INF
	match strategy:
		"equilibre", "expert":
			score = career.wage() / Data.balance.career.work.weeks
		"moyen":
			score = career.world.rng.randf()
		"travail":
			score = 1e8 if career.age() < WORK_UNTIL_AGE else career.wage() / Data.balance.career.work.weeks
	# Matériel au complet : l'argent ne sert plus à rien, seul le rang compte.
	if strategy != "moyen" and score > 0.0 and _next_buy() < 0:
		score = -INF
	# Il a demandé ce combat : il y va.
	var called: Dictionary = Callouts.pending(career)
	if not called.is_empty():
		return called
	for offer in career.offers:
		var value: float = (offer.purse * offer.chance + offer.purse_loss * (1.0 - offer.chance)) / maxf(1.0, offer.weeks)
		if strategy == "expert":
			value = _expert_value(offer)
		elif strategy == "moyen":
			value = career.world.rng.randf() if offer.chance >= 0.2 else 0.0
		elif strategy == "farm":
			value = offer.chance
		elif strategy == "risque" and offer.chance >= 0.15:
			value = 1000.0 - offer.chance
		elif offer.fair:
			value *= 0.7
		elif strategy in ["equilibre", "travail"]:
			value += _climb_value(offer) / maxf(1.0, offer.weeks)
		if strategy != "moyen" and offer.belt >= 0 and offer.chance >= 0.3:
			value = 1e9 + offer.purse
		if value > score:
			score = value
			best = offer
	return best


## Gain attendu par semaine, convalescence comprise. Une ceinture vaut aussi ses
## défenses, bien payées.
func _expert_value(offer: Dictionary) -> float:
	var c: Dictionary = Data.balance.career
	var ko: float = (1.0 - offer.chance) * FightFormula.ko_chance(offer.boxer, career.player)
	var value: float = offer.purse * offer.chance + offer.purse_loss * (1.0 - offer.chance)
	if offer.belt >= 0 and offer.holder != 0:
		value += offer.purse * offer.chance
	value += _climb_value(offer)
	return value / maxf(1.0, offer.weeks + c.weeks_ko * ko)


## Le rang fait la popularité, qui fait les bourses : grimper vaut de l'argent.
func _climb_value(offer: Dictionary) -> float:
	if offer.fair:
		return 0.0
	var odds: float = 1.0 / (1.0 + pow(10.0, (offer.boxer.points - career.player.points) / Data.balance.ranking.scale))
	return (offer.chance - odds) * CLIMB_VALUE * career.wage()


## Chances de prendre puis de garder chaque ceinture au niveau du moment, que le joueur
## y ait droit ou non : [prendre au tenant, garder face aux prétendants].
func _note_odds(odds: Dictionary) -> void:
	var world: World = career.world
	for index in world.belts_for(career.player):
		var rivals: Array[Boxer] = world.contenders(index, world.contender_rank(index))
		var holder: Boxer = world.by_id.get(world.belts[index].holder)
		if holder == null or holder.is_player:
			holder = rivals[0]
		var keep: float = 0.0
		var total: float = 0.0
		for i in rivals.size():
			var weight: float = Data.balance.titles.contender_weights[i]
			keep += FightFormula.win_chance(career.player, rivals[i], 0) * weight
			total += weight
		keep /= total
		odds[world.belts[index].scope].append([snappedf(FightFormula.win_chance(career.player, holder, 1), 0.01), snappedf(keep, 0.01)])


## Joue une carrière jusqu'à la retraite forcée et renvoie ses mesures.
## Les titres sont notés [âge, combats, heures réelles].
func play_career(new_career: Career) -> Dictionary:
	career = new_career
	seconds = 0.0
	_purses = 0.0
	_primes = 0.0
	var m: Dictionary = {"titles": {}, "goal": [], "full_gear": [], "stall": 0, "levels": {}, "ranks": {},
		"country": Data.countries[career.player.country].id, "strategy": strategy,
		"bouts": {}, "odds": {"nation": [], "continent": [], "world": []}}
	_measures = m
	m.lost = 0
	career.title_expired.connect(func(_of: String) -> void: m.lost += 1)
	var count: int = 0
	var last_gain: int = 0
	var best_gear: int = -1
	var best_points: float = career.player.points
	while not career.is_finished():
		play_step()
		count += 1
		var now: Array = [snappedf(career.age(), 0.1), count, snappedf(seconds / 3600.0, 0.1)]
		for scope: String in career.titles_won:
			if career.titles_won[scope] > 0 and not m.titles.has(scope):
				m.titles[scope] = now
		if m.goal.is_empty() and career.places_to_title(career.world.belts_for(career.player)[0]) == 0:
			m.goal = now
		var gear: int = 0
		var full: bool = true
		for i in Boxer.STAT_COUNT:
			gear += career.gear[i]
			full = full and career.upgrade_cost(i) < 0.0
		if full and m.full_gear.is_empty():
			m.full_gear = now
		# Blocage : combats d'affilée sans achat ni gain de points, avant le déclin.
		if gear > best_gear or career.player.points > best_points + 5.0:
			best_gear = maxi(best_gear, gear)
			best_points = maxf(best_points, career.player.points)
			last_gain = count
		elif career.age() < Data.balance.career.decline_age and not full:
			m.stall = maxi(m.stall, count - last_gain)
		var year: int = int(career.age())
		if year >= 26 and year < 34 and m.odds.nation.size() < year - 25:
			_note_odds(m.odds)
		if year % 4 == 0:
			m.levels[year] = int(career.player.level())
			m.ranks[year] = career.world.rank_world(career.player)
	m.peak = snappedf(career.peak_level, 0.1)
	m.fights = count - career.shifts
	m.shifts = career.shifts
	m.primes = snappedf(_primes / maxf(_purses, 1.0), 0.001)
	m.wins = career.player.wins
	m.merit = career.best_merit
	m.record = career.family_merit()
	m.bonus = career.merit_bonus()
	m.factor = career.prestige_factor()
	m.nicknames = career.told.keys().filter(func(id: String) -> bool: return id.begins_with("surnom_")).map(func(id: String) -> String: return id.trim_prefix("surnom_"))
	m.galas = career.ways.get("galas", 0)
	m.legends = career.legends
	m.best_nation = career.best_nation_rank
	m.best_world = career.best_world_rank
	m.hours = snappedf(seconds / 3600.0, 0.1)
	return m
