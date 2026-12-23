class_name Bot
extends RefCounted
## Joueur automatique : enchaîne des carrières entières avec les mêmes actions que le
## joueur, et mesure les temps jusqu'aux titres et les blocages.

## Nombre de semaines entre deux passages du joueur (1 : assidu, 8 : semi-idle).
var attention: int = 1
var career: Career


func play_step() -> void:
	_buy()
	_choose_training()
	if career.can_fight():
		var offer: Dictionary = _choose_offer()
		if not offer.is_empty():
			career.fight(offer, false)
			_buy()
			_choose_training()


## Achète pour la stat la plus basse, sans jamais acheter plus haut qu'elle.
func _buy() -> void:
	while true:
		var best: int = -1
		for i in career.trainable:
			if career.upgrade_cost(i) >= 0.0 and (best < 0 or career.tiers[i] < career.tiers[best]):
				best = i
		if best < 0 or not career.buy(best):
			return


func _choose_training() -> void:
	var best: int = -1
	for i in career.trainable:
		if career.player.stats[i] < career.stat_cap(i) - 0.01 and (best < 0 or career.player.stats[i] < career.player.stats[best]):
			best = i
	if best >= 0:
		career.train(best)


func is_capped() -> bool:
	return career.player.stats[career.training] >= career.stat_cap(career.training) - 0.01


func _choose_offer() -> Dictionary:
	var best: Dictionary = {}
	var score: float = 0.0
	for offer in career.offers:
		var value: float = offer.purse * (offer.chance + 0.4 * (1.0 - offer.chance))
		if offer.belt >= 0 and offer.chance >= 0.35:
			value *= 5.0
		elif offer.chance < 0.5:
			value *= 0.3
		if value > score:
			score = value
			best = offer
	return best


## Joue une carrière jusqu'à la retraite forcée et renvoie ses mesures.
func play_career(new_career: Career) -> Dictionary:
	career = new_career
	var m: Dictionary = {"titles": {}, "tiers": {}, "idle_weeks": 0, "stall": 0, "stall_at": 0.0, "goal": -1.0,
		"country": Data.countries[career.player.country].id, "ranks": {}, "levels": {}}
	var first_week: int = career.world.week
	var last_gain: int = first_week
	var best_level: float = career.player.level()
	var best_points: float = career.player.points
	while not career.is_finished():
		if (career.world.week - first_week) % attention == 0:
			play_step()
		career.advance(1.0)
		var hours: float = (career.world.week - first_week) * Data.balance.time.seconds_per_week / 3600.0
		for scope: String in career.titles_won:
			if career.titles_won[scope] > 0 and not m.titles.has(scope):
				m.titles[scope] = hours
		var tier: int = 6
		for i in career.trainable:
			tier = mini(tier, career.tiers[i])
		if tier > 1 and not m.tiers.has(tier):
			m.tiers[tier] = hours
		if m.goal < 0.0 and career.world.rank_nation(career.player) <= career.goal_rank():
			m.goal = hours
		m.idle_weeks += int(is_capped())
		# Blocage : ni le niveau ni les points ne progressent, avant le déclin physique.
		if career.player.level() > best_level + 0.5 or career.player.points > best_points + 5.0:
			best_level = maxf(best_level, career.player.level())
			best_points = maxf(best_points, career.player.points)
			last_gain = career.world.week
		elif career.age() < Data.balance.career.decline_age and career.world.week - last_gain > m.stall and career.best_world_rank > 10:
			m.stall = career.world.week - last_gain
			m.stall_at = hours
		if is_equal_approx(fmod(hours, 5.0), 0.0):
			m.levels[int(hours)] = int(career.player.level())
			m.ranks[int(hours)] = career.world.rank_world(career.player)
	m.fights = career.player.fights()
	m.wins = career.player.wins
	m.best_nation = career.best_nation_rank
	m.best_world = career.best_world_rank
	m.hours = (career.world.week - first_week) * Data.balance.time.seconds_per_week / 3600.0
	return m
