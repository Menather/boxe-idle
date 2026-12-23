class_name Bot
extends RefCounted
## Joueur automatique : enchaîne des carrières entières avec les mêmes actions que le
## joueur, et mesure les titres, le temps réel et les blocages.

const STEP_SECONDS: float = 15.0

## equilibre : meilleur gain par semaine. farm : combats sûrs. risque : gros coups.
var strategy: String = "equilibre"
## Patient : attend que toutes les stats soient au plafond avant de combattre.
var patient: bool = true
var career: Career
var seconds: float = 0.0


## Achète, s'entraîne, récupère, puis combat une fois.
func play_step() -> void:
	_buy()
	while not career.can_fight() or (patient and not _all_capped()):
		_choose_training()
		career.live(STEP_SECONDS)
		seconds += STEP_SECONDS
	seconds += Data.balance.fight_engine.duration_seconds
	career.fight(_choose_offer(), false)


## Achète toujours le niveau suivant le moins cher.
func _buy() -> void:
	while true:
		var best: int = -1
		for i in career.trainable:
			if career.upgrade_cost(i) >= 0.0 and (best < 0 or career.upgrade_cost(i) < career.upgrade_cost(best)):
				best = i
		if best < 0 or not career.buy(best):
			return


func _choose_training() -> void:
	var best: int = -1
	for i in career.trainable:
		if not career.is_capped(i) and (best < 0 or career.player.stats[i] < career.player.stats[best]):
			best = i
	if best >= 0:
		career.train(best)


func _all_capped() -> bool:
	for i in career.trainable:
		if not career.is_capped(i):
			return false
	return true


func _choose_offer() -> Dictionary:
	var best: Dictionary = {}
	var score: float = -INF
	for offer in career.offers:
		var value: float = (offer.purse * offer.chance + offer.purse_loss * (1.0 - offer.chance)) / offer.weeks
		if strategy == "farm":
			value = offer.chance
		elif strategy == "risque" and offer.chance >= 0.15:
			value = 1000.0 - offer.chance
		elif offer.fair:
			value *= 0.7
		if offer.belt >= 0 and offer.chance >= 0.3:
			value = 1e9 + offer.purse
		if value > score:
			score = value
			best = offer
	return best


## Joue une carrière jusqu'à la retraite forcée et renvoie ses mesures.
## Les titres sont notés [âge, combats, heures réelles].
func play_career(new_career: Career) -> Dictionary:
	career = new_career
	seconds = 0.0
	var m: Dictionary = {"titles": {}, "goal": [], "full_gear": [], "stall": 0, "levels": {}, "ranks": {},
		"country": Data.countries[career.player.country].id, "strategy": strategy}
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
		if m.goal.is_empty() and career.world.rank_nation(career.player) <= career.goal_rank():
			m.goal = now
		var gear: int = 0
		var full: bool = true
		for i in career.trainable:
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
		if year % 4 == 0:
			m.levels[year] = int(career.player.level())
			m.ranks[year] = career.world.rank_world(career.player)
	m.peak = snappedf(career.peak_level, 0.1)
	m.fights = count
	m.wins = career.player.wins
	m.best_nation = career.best_nation_rank
	m.best_world = career.best_world_rank
	m.hours = snappedf(seconds / 3600.0, 0.1)
	return m
