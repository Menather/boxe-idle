class_name WorldReport
extends RefCounted
## Mesures de réalisme du monde, partagées par tools/sim_world.gd et les tests.


static func run(world_seed: int, years: int) -> Dictionary:
	var world: World = World.new()
	world.setup(world_seed)
	var year: int = int(Data.balance.time.weeks_per_year)
	for i in int(Data.balance.world.burn_in_years) * year:
		world.tick()
	var data: Dictionary = {"champion_level": [], "champion_age": [], "top10_level": [], "top10_age": [],
		"mean_level": [], "nation_level": [], "by_belt": {}, "continent_level": [], "fights": 0, "worst_week_ms": 0.0,
		"countries": {}, "reigns": [], "defenses": [], "crowned_age": [], "vacant_weeks": 0}
	world.title_changed.connect(func(belt: Dictionary, winner: Boxer, _loser: Boxer) -> void:
		if belt.scope == "world":
			data.crowned_age.append(winner.age(world.week))
			var id: String = Data.countries[winner.country].id
			data.countries[id] = data.countries.get(id, 0) + 1)
	var start: int = Time.get_ticks_usec()
	var first_week: int = world.week
	for i in years * year:
		var before: int = Time.get_ticks_usec()
		world.tick()
		data.worst_week_ms = maxf(data.worst_week_ms, (Time.get_ticks_usec() - before) / 1000.0)
		data.fights += world.fights_last_week
		var champion: Boxer = world.by_id.get(world.belts[0].holder)
		if champion == null:
			data.vacant_weeks += 1
		if i % 13 != 0:
			continue
		if champion != null:
			data.champion_level.append(champion.level())
			data.champion_age.append(champion.age(world.week))
		for belt in world.belts:
			var holder: Boxer = world.by_id.get(belt.holder)
			if holder != null and belt.scope != "world":
				data[belt.scope + "_level"].append(holder.level())
				data.by_belt.get_or_add(belt.of, []).append(holder.level())
		for boxer: Boxer in world.ranking.slice(0, 10):
			data.top10_level.append(boxer.level())
			data.top10_age.append(boxer.age(world.week))
		data.mean_level.append(average(world.boxers.map(func(b: Boxer) -> float: return b.level())))
	data.ms = (Time.get_ticks_usec() - start) / 1000.0
	data.ms_per_week = data.ms / (years * year)
	for reign in world.history:
		if reign.belt == 0 and reign.from >= first_week:
			data.reigns.append((reign.to - reign.from) / float(year))
			data.defenses.append(reign.defenses)
	data.population = world.boxers.size()
	data.per_country = {}
	for i in Data.countries.size():
		data.per_country[Data.countries[i].id] = world.nation_ranking[i].size()
	data.world = world
	return data


static func average(values: Array) -> float:
	var total: float = 0.0
	for v: float in values:
		total += v
	return total / maxi(1, values.size())


static func quantile(values: Array, q: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted: Array = values.duplicate()
	sorted.sort()
	return sorted[mini(sorted.size() - 1, int(q * sorted.size()))]


static func share_above(values: Array, limit: float) -> float:
	return values.filter(func(v: float) -> bool: return v >= limit).size() / float(maxi(1, values.size()))


static func describe(d: Dictionary) -> String:
	var spread: Callable = func(values: Array) -> String:
		return "médiane %.1f (10 %% : %.1f, 90 %% : %.1f)" % [quantile(values, 0.5), quantile(values, 0.1), quantile(values, 0.9)]
	return "\n".join([
		"Champion du monde, niveau : %s, à 95+ %.0f %% du temps" % [spread.call(d.champion_level), 100 * share_above(d.champion_level, 95)],
		"Champion du monde, âge : %s" % spread.call(d.champion_age),
		"Âge au sacre : %s" % spread.call(d.crowned_age),
		"Top 10 mondial, niveau : %s" % spread.call(d.top10_level),
		"Top 10 mondial, âge : %s" % spread.call(d.top10_age),
		"Champions continentaux, niveau : %s" % spread.call(d.continent_level),
		"Champions nationaux, niveau : %s" % spread.call(d.nation_level),
		"Niveau médian du champion, par ceinture : %s" % [d.by_belt.keys().map(func(of: String) -> String: return "%s %.0f" % [of, quantile(d.by_belt[of], 0.5)])],
		"Niveau moyen de la population : %s" % spread.call(d.mean_level),
		"Boxeurs par fourchette, de 10-20 à 90-100 : %s" % [d.world.count_bands(d.world.boxers)],
		"Règnes mondiaux : %d, durée en années : %s, défenses max %d" % [d.reigns.size(), spread.call(d.reigns), d.defenses.max() if d.defenses else 0],
		"Titre mondial vacant : %d semaines" % d.vacant_weeks,
		"Sacres mondiaux par pays : %s" % d.countries,
		"Boxeurs par pays : %s (total %d)" % [d.per_country, d.population],
		"Combats : %d, %.2f ms par semaine, pire semaine %.1f ms, total %.1f s" % [d.fights, d.ms_per_week, d.worst_week_ms, d.ms / 1000],
	])
