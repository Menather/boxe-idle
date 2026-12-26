class_name World
extends RefCounted
## Le monde de la boxe : population, combats hebdomadaires, classements, ceintures,
## actualités. Avance d'une semaine par tick(), sans rien savoir de l'interface.

signal title_changed(belt: Dictionary, winner: Boxer, loser: Boxer)

var week: int = 0
var boxers: Array[Boxer] = []
var by_id: Dictionary[int, Boxer] = {}
var next_id: int = 1
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Classements par points décroissants, reconstruits chaque semaine.
var ranking: Array[Boxer] = []
var nation_ranking: Array[Array] = []
var continent_ranking: Array[Array] = []
## Ceintures : 0 = monde, puis continents, puis pays.
var belts: Array[Dictionary] = []
var history: Array[Dictionary] = []
var news: Array[Dictionary] = []
## Boxeurs de l'année, du plus ancien au plus récent : week, id, name, player.
var awards: Array[Dictionary] = []
## Le joueur, s'il existe : ses combats sont décidés par Career.
var player: Boxer = null
var fights_last_week: int = 0
## Rivaux du joueur : la gazette suit leurs combats. Rempli par Career, jamais sauvegardé.
var followed: Dictionary[int, bool] = {}

## Premier mondial de la semaine passée, pour annoncer un changement. Jamais sauvegardé.
var _leader: int = -1
## Vrai quand la sauvegarde lue suivait une autre courbe des niveaux. Jamais sauvegardé.
var redealt: bool = false

## Vrai quand la sauvegarde lue ne connaissait pas tous les invités. Jamais sauvegardé.
var guests_changed: bool = false

## Adversaires que le joueur a croisés, tenus par Career : id -> bilan. Jamais sauvegardé.
var known: Dictionary = {}

## Invités (data/names.json > guests) absents du monde, le temps de leur trouver une place.
## Déduit de la population, jamais sauvegardé.
var _absent: Array = Data.names.guests.duplicate()

## Boxeurs du monde par pays : au total, et par bas de fourchette. Tenus à jour à chaque
## entrée et départ, jamais sauvegardés : recompter des milliers de boxeurs coûte cher.
var _crowd: PackedInt32Array = _zeros()
## Par pays : prénom ou nom porté -> par combien de boxeurs.
var _worn: Array[Dictionary] = _nobody()
var _peers: Dictionary[int, PackedInt32Array] = {}

var _c: Dictionary = Data.balance.world
var _r: Dictionary = Data.balance.ranking
var _t: Dictionary = Data.balance.titles
var _f: Dictionary = Data.balance.reputation
var _year: int = int(Data.balance.time.weeks_per_year)
var _range: float = _c.stat_range
var _drift_step: float = _c.drift_step
var _streak_bias: float = _c.drift_streak_bias
## Pente de chaque stat selon le style, dans l'ordre de Data.styles.
var _style_bias: Array = Data.styles.map(func(style: Dictionary) -> PackedFloat64Array:
	return PackedFloat64Array(Data.stat_ids.map(func(id: String) -> float: return _c.drift_style_bias[int(id in style.stats)])))


func setup(world_seed: int) -> void:
	rng.seed = world_seed
	belts.append(_new_belt("world", 0))
	for i in Data.continents.size():
		belts.append(_new_belt("continent", i))
	for i in Data.countries.size():
		belts.append(_new_belt("nation", i))
	_name_belts()
	# Population de départ proportionnelle aux poids des pays, à tous les âges.
	var bands: PackedFloat32Array = _deal_bands(int(_c.population))
	for i in bands.size():
		# Tirage sans remise : la courbe est exacte, et l'ordre au hasard.
		var pick: int = rng.randi_range(i, bands.size() - 1)
		var band: float = bands[pick]
		bands[pick] = bands[i]
		var country: int = _home(band)
		var boxer: Boxer = _create_boxer(country, band)
		_settle(boxer)
	welcome_guests()
	_rebuild_rankings()


## Donne à un boxeur du premier jour un âge et une place au classement.
func _settle(boxer: Boxer) -> void:
	var years: float = rng.randf_range(0.0, 15.0)
	boxer.birth_week -= int(years * _year)
	# Les anciens ont déjà trouvé leur place au classement, les jeunes la cherchent.
	boxer.points = lerpf(boxer.points, _starting_points(boxer.level()), minf(1.0, years / _c.settled_after_years))
	boxer.reputation = _standing(boxer)
	boxer.next_fight = rng.randi_range(0, int(_c.rest_weeks[1]))


## Le nom vient ensuite, voir _name_belts.
func _new_belt(scope: String, key: int) -> Dictionary:
	return {"scope": scope, "key": key, "name": "", "of": "", "holder": -1, "since": 0, "defenses": 0, "next": 0}


func _name_belts() -> void:
	for i in belts.size():
		belts[i].of = Data.belt_of(i)
		belts[i].name = Lang.cap(Lang.t("Champion %s") % belts[i].of)


## Remet les ceintures et la gazette dans la langue du jeu.
func retell() -> void:
	_name_belts()
	for item in news:
		Gazette.retell(item)


# --- Semaine -----------------------------------------------------------------

func tick() -> void:
	week += 1
	fights_last_week = 0
	var every: int = int(_c.drift_every_weeks)
	for boxer in boxers:
		if (boxer.id + week) % every == 0 and not boxer.is_player:
			_drift(boxer)
	_run_titles()
	_run_regular_fights()
	_run_retirements()
	_rebuild_rankings()
	_run_gazette()


## Bas de fourchette de chaque boxeur, du plus faible au plus fort, selon la courbe stat_bands
## (bas de la fourchette, part de la population en pour cent).
func _deal_bands(count: int) -> PackedFloat32Array:
	var bands: PackedFloat32Array = []
	var share: float = 0.0
	for band: Array in _c.stat_bands:
		share += band[1]
		while bands.size() < roundi(share / 100.0 * count):
			bands.append(band[0])
	return bands


## Portée où une fourchette est répartie à égalité, vide pour les autres : chaque pays a
## ses boxeurs de niveau national, chaque continent les siens. Aucun titre n'est plus facile.
func _shared_by(band: float) -> String:
	for entry: Array in _c.stat_bands:
		if entry[0] == band and entry.size() > 2:
			return entry[2]
	return ""


## Pays d'un nouveau venu : là où sa fourchette manque le plus si elle est partagée, sinon
## dans un pays trop peu peuplé, sinon au hasard des nations de boxe.
func _home(band: float) -> int:
	var scope: String = _shared_by(band)
	if scope == "":
		var least: int = Array(_crowd).min()
		return _crowd.find(least) if least < int(_c.min_per_country) else _pick_country(band)
	if not _peers.has(int(band)):
		_peers[int(band)] = _zeros()
	var peers: PackedInt32Array = _peers[int(band)]
	if scope == "nation":
		return _rarest(peers)
	var by_continent: PackedInt32Array = []
	by_continent.resize(Data.continents.size())
	for i in peers.size():
		by_continent[Data.continent_of[i]] += peers[i]
	return _pick_country(band, _rarest(by_continent))


static func _zeros() -> PackedInt32Array:
	var counts: PackedInt32Array = []
	counts.resize(Data.countries.size())
	return counts


static func _nobody() -> Array[Dictionary]:
	var worn: Array[Dictionary] = []
	for i in Data.countries.size():
		worn.append({})
	return worn


## Inscrit ou raye un boxeur des comptes par pays.
func _count(boxer: Boxer, step: int) -> void:
	_crowd[boxer.country] += step
	_wear(boxer, step)
	if boxer.is_player:
		return
	var band: int = roundi(boxer.low(0))
	if not _peers.has(band):
		_peers[band] = _zeros()
	_peers[band][boxer.country] += step


## Tient le compte des prénoms et des noms portés dans un pays, pour varier les suivants.
func _wear(boxer: Boxer, step: int) -> void:
	var names: Dictionary = _worn[boxer.country]
	for name_: String in [boxer.first_name, boxer.last_name]:
		names[name_] = names.get(name_, 0) + step
		if names[name_] <= 0:
			names.erase(name_)


func _recount() -> void:
	_worn = _nobody()
	_crowd = _zeros()
	_peers.clear()
	for boxer in boxers:
		_count(boxer, 1)


## Une des cases les moins remplies, au hasard.
func _rarest(counts: PackedInt32Array) -> int:
	var least: int = Array(counts).min()
	var open: Array = range(counts.size()).filter(func(i: int) -> bool: return counts[i] == least)
	return open[rng.randi() % open.size()]


## Combien de boxeurs du monde dans chaque fourchette, dans l'ordre de stat_bands.
func count_bands(list: Array) -> PackedInt32Array:
	var counts: PackedInt32Array = []
	for band: Array in _c.stat_bands:
		counts.append(list.filter(func(b: Boxer) -> bool: return not b.is_player and is_equal_approx(b.low(0), band[0])).size())
	return counts


func _follows_curve() -> bool:
	var bands: PackedFloat32Array = _deal_bands(boxers.size() - int(player != null))
	var counts: PackedInt32Array = count_bands(boxers)
	return range(counts.size()).all(func(k: int) -> bool: return counts[k] == bands.count(_c.stat_bands[k][0]))


## La forme du moment : chaque stat monte ou descend au hasard dans sa fourchette, sans
## jamais en sortir. Gagner tire un peu vers le haut, perdre vers le bas.
func _drift(boxer: Boxer) -> void:
	var streak: float = signf(boxer.streak) * _streak_bias
	var bias: PackedFloat64Array = _style_bias[boxer.style]
	# Copie locale : des milliers de boxeurs passent ici chaque mois.
	var stats: PackedFloat32Array = boxer.stats
	var caps: PackedFloat32Array = boxer.caps
	for i in Boxer.STAT_COUNT:
		var top: float = caps[i]
		stats[i] = clampf(stats[i] + (rng.randf_range(-1.0, 1.0) + (streak + bias[i])) * _drift_step, top - _range, top)
	boxer.stats = stats


## Sauvegarde d'avant la courbe actuelle : chacun garde sa place dans l'ordre des niveaux et
## sa forme du moment, seule sa fourchette change.
func _redeal_bands() -> void:
	var order: Array[Boxer] = boxers.filter(func(b: Boxer) -> bool: return not b.is_player)
	order.sort_custom(func(a: Boxer, b: Boxer) -> bool:
		return a.level() < b.level() if a.level() != b.level() else a.id < b.id)
	var bands: PackedFloat32Array = _deal_bands(order.size())
	var dealt: Dictionary = {}
	# Du plus fort au plus faible, en gardant les parts de chaque pays et continent.
	for n in range(bands.size() - 1, -1, -1):
		var scope: String = _shared_by(bands[n])
		var pick: int = order.size() - 1
		var fewest: int = 9999
		if scope != "":
			for i in range(order.size() - 1, -1, -1):
				var count: int = dealt.get([bands[n], _region(order[i], scope)], 0)
				if count < fewest:
					fewest = count
					pick = i
		var boxer: Boxer = order.pop_at(pick)
		var region: Array = [bands[n], _region(boxer, scope)]
		dealt[region] = dealt.get(region, 0) + 1
		for i in Boxer.STAT_COUNT:
			var form: float = clampf((boxer.stats[i] - boxer.low(i)) / _c.stat_range, 0.0, 1.0)
			boxer.caps[i] = bands[n] + _c.stat_range
			boxer.stats[i] = bands[n] + form * _c.stat_range
	# Un tenant devenu trop fort pour sa ceinture la rend.
	for index in belts.size():
		var holder: Boxer = by_id.get(belts[index].holder)
		if holder != null and _too_big(holder, index):
			vacate(index)


## Partie commencée dans un monde plus petit : les pays manquants reçoivent leur ceinture,
## et les boxeurs manquants arrivent avec l'âge, les points et le palmarès d'un ancien de
## même niveau : le joueur garde son rang, à l'échelle du monde. Les anciens ne bougent pas.
func _grow() -> void:
	for i in range(belts.size() - 1 - Data.continents.size(), Data.countries.size()):
		belts.append(_new_belt("nation", i))
		belts[-1].next = week + rng.randi_range(1, int(_t.vacancy_weeks))
	_name_belts()
	var wanted: PackedInt32Array = []
	var bands: PackedFloat32Array = _deal_bands(int(_c.population))
	for entry: Array in _c.stat_bands:
		wanted.append(bands.count(entry[0]))
	var present: PackedInt32Array = count_bands(boxers)
	var elders: Array[Boxer] = boxers.filter(func(b: Boxer) -> bool: return not b.is_player)
	var missing: int = int(_c.population) - Array(present).reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	for k in wanted.size():
		var band: float = _c.stat_bands[k][0]
		var twins: Array[Boxer] = elders.filter(func(b: Boxer) -> bool: return is_equal_approx(b.low(0), band))
		for n in clampi(wanted[k] - present[k], 0, missing):
			missing -= 1
			var boxer: Boxer = _create_boxer(_home(band), band)
			if twins.is_empty():
				continue
			var twin: Boxer = twins[rng.randi() % twins.size()]
			boxer.birth_week = twin.birth_week
			boxer.retire_age = maxf(boxer.retire_age, twin.age(week))
			boxer.points = maxf(0.0, twin.points + rng.randf_range(-1.0, 1.0) * _c.twin_points)
			boxer.reputation = _standing(boxer)
			boxer.wins = twin.wins
			boxer.losses = twin.losses
			boxer.kos = twin.kos
			boxer.next_fight = week + rng.randi_range(0, int(_c.rest_weeks[1]))


func _region(boxer: Boxer, scope: String) -> int:
	return boxer.country if scope == "nation" else Data.continent_of[boxer.country]


func _run_regular_fights() -> void:
	var ready: Array[Boxer] = []
	for boxer in ranking:
		if boxer.next_fight <= week and boxer.belt < 0 and not boxer.is_player:
			ready.append(boxer)
	var window: int = int(_c.pairing_window)
	while ready.size() >= 2:
		var a: Boxer = ready.pop_back()
		var from: int = ready.size() - 1
		var pick: int = maxi(0, from - rng.randi_range(0, window - 1))
		if ready[pick].id == a.last_opponent and ready.size() > 1:
			pick = pick - 1 if pick > 0 else pick + 1
		var b: Boxer = ready[pick]
		ready.remove_at(pick)
		var winner: Boxer = quick_fight(a, b)
		_follow_rival(winner, b if winner == a else a)


## Ce que devient un rival entre deux retrouvailles.
func _follow_rival(winner: Boxer, loser: Boxer) -> void:
	if followed.has(winner.id):
		report("rival_win", winner, loser, {"n": winner.wins})
	elif followed.has(loser.id):
		report("rival_loss", loser, winner)


## Combat entre deux boxeurs du monde par la formule rapide. Renvoie le vainqueur.
func quick_fight(a: Boxer, b: Boxer, holder: int = -1) -> Boxer:
	var a_wins: bool = rng.randf() < FightFormula.win_chance(a, b, holder)
	var winner: Boxer = a if a_wins else b
	var loser: Boxer = b if a_wins else a
	var ko: bool = rng.randf() < FightFormula.ko_chance(winner, loser)
	record_result(winner, loser, ko)
	return winner


## Palmarès, points et repos. Sert aussi aux combats du joueur.
func record_result(winner: Boxer, loser: Boxer, ko: bool) -> void:
	fights_last_week += 1
	var expected: float = 1.0 / (1.0 + pow(10.0, (loser.points - winner.points) / _r.scale))
	var upset: bool = expected < 0.2 and loser.points > 0 and week > 0
	winner.points += _k(winner) * (1.0 - expected)
	loser.points = maxf(0.0, loser.points - _k(loser) * (1.0 - expected))
	_spread_word(winner, loser, ko)
	_forget(loser)
	winner.wins += 1
	winner.kos += int(ko)
	winner.streak = maxi(1, winner.streak + 1)
	loser.losses += 1
	loser.streak = mini(-1, loser.streak - 1)
	winner.last_opponent = loser.id
	loser.last_opponent = winner.id
	var rest: Array = _c.rest_weeks
	winner.next_fight = week + rng.randi_range(rest[0], rest[1])
	loser.next_fight = week + rng.randi_range(rest[0], rest[1]) + (int(_c.rest_after_ko) if ko else 0)
	if upset and rank_world(loser) in range(1, 31):
		report("upset", winner, loser, {"n": rank_world(loser)})
	elif not winner.is_player and not loser.is_player:
		_report_form(winner, loser)


## La popularité rattrape la place au classement, victoire après victoire, plus vite par
## K.-O. Battre plus connu que soi fait parler avant même de grimper.
func _spread_word(winner: Boxer, loser: Boxer, ko: bool) -> void:
	var share: float = _f.ko_share if ko else _f.win_share
	var target: float = maxf(_standing(winner), loser.reputation)
	winner.reputation = maxf(winner.reputation, lerpf(winner.reputation, target, share))


## Une défaite fait oublier doucement celui qui était plus connu que son rang.
func _forget(loser: Boxer) -> void:
	loser.reputation = minf(loser.reputation, lerpf(loser.reputation, _standing(loser), _f.loss_share))


## Popularité que mérite un boxeur d'après ses points au classement.
func _standing(boxer: Boxer) -> float:
	return clampf((boxer.points - _f.points_from) / (_f.points_to - _f.points_from), 0.0, 1.0) * 100.0


## Remet chacun à la popularité de son rang, pour les anciennes sauvegardes.
func settle_reputations() -> void:
	for boxer in boxers:
		var floor_: float = _f.title_floor[belts[boxer.belt].scope] if boxer.belt >= 0 else 0.0
		boxer.reputation = maxf(_standing(boxer), floor_)


func _k(boxer: Boxer) -> float:
	return _r.k_new if boxer.fights() < _r.settled_after_fights else _r.k_settled


# --- Ceintures ---------------------------------------------------------------

func _run_titles() -> void:
	for index in belts.size():
		var belt: Dictionary = belts[index]
		if week < belt.next:
			continue
		var holder: Boxer = by_id.get(belt.holder)
		if holder == null:
			var pair: Array[Boxer] = contenders(index, 2)
			if pair.size() == 2:
				_title_bout(index, pair[0], pair[1])
		elif holder.is_player:
			report("title_vacant", holder, null, {"of": {"belt": index}})
			vacate(index)
		else:
			var challenger: Boxer = challenger_for(index)
			if challenger != null:
				_title_bout(index, holder, challenger)


## Dernier rang parmi les prétendants qui donne droit au titre.
func contender_rank(index: int) -> int:
	return int(_t.contender_rank[belts[index].scope])


## Prétendant tiré au sort, plus souvent parmi les mieux classés. Joueur et monde pareils.
func challenger_for(index: int) -> Boxer:
	var list: Array[Boxer] = contenders(index, contender_rank(index))
	return list[rng.rand_weighted(PackedFloat32Array(_t.contender_weights).slice(0, list.size()))] if not list.is_empty() else null


## Meilleurs prétendants à une ceinture, sans le joueur ni les tenants de titres
## supérieurs ou égaux.
func contenders(index: int, count: int) -> Array[Boxer]:
	var result: Array[Boxer] = []
	for boxer: Boxer in scope_ranking(index):
		if not boxer.is_player and can_challenge(boxer, index):
			result.append(boxer)
			if result.size() == count:
				break
	return result


## Les meilleurs du monde visent plus haut : ils laissent les petites ceintures aux autres.
func can_challenge(boxer: Boxer, index: int) -> bool:
	return (boxer.belt < 0 or belt_tier(boxer.belt) < belt_tier(index)) and not _too_big(boxer, index)


func _too_big(boxer: Boxer, index: int) -> bool:
	return not boxer.is_player and boxer.low(0) > _t.top_band[belts[index].scope]


## Place d'un boxeur parmi ceux qui se disputent une ceinture, à partir de 1.
func title_rank(boxer: Boxer, index: int) -> int:
	var rank: int = 1
	for other: Boxer in scope_ranking(index):
		if other == boxer:
			break
		rank += int(other.belt == index or can_challenge(other, index))
	return rank


## Nombre de lignes du classement jusqu'au dernier prétendant.
func title_cut(index: int) -> int:
	var left: int = contender_rank(index)
	var list: Array = scope_ranking(index)
	for i in list.size():
		left -= int(list[i].belt == index or can_challenge(list[i], index))
		if left == 0:
			return i + 1
	return list.size()


func belt_tier(index: int) -> int:
	return {"nation": 0, "continent": 1, "world": 2}[belts[index].scope]


func scope_ranking(index: int) -> Array:
	var belt: Dictionary = belts[index]
	match belt.scope:
		"world":
			return ranking
		"continent":
			return continent_ranking[belt.key]
	return nation_ranking[belt.key]


## Ceintures accessibles à un boxeur : [nation, continent, monde].
func belts_for(boxer: Boxer) -> PackedInt32Array:
	return [1 + Data.continents.size() + boxer.country, 1 + Data.continent_of[boxer.country], 0]


func _title_bout(index: int, a: Boxer, b: Boxer) -> void:
	var winner: Boxer = quick_fight(a, b, 0 if belts[index].holder == a.id else -1)
	settle_title(index, winner, b if winner == a else a)


## Applique le résultat d'un combat pour une ceinture.
func settle_title(index: int, winner: Boxer, loser: Boxer) -> void:
	var belt: Dictionary = belts[index]
	var wait: Array = _t.defense_weeks
	if belt.holder == winner.id:
		belt.defenses += 1
		if belt.scope != "nation" or winner.is_player or followed.has(winner.id):
			report("title_keep_player" if winner.is_player else "title_keep", winner, loser, {"of": {"belt": index}, "n": {"nth": belt.defenses}})
	else:
		var key: String = "title_win_player" if winner.is_player else "title_win_%s" % belt.scope
		if loser.is_player and belt.holder == loser.id:
			key = "title_lost_player"
		if belt.holder >= 0:
			vacate(index)
		if winner.belt >= 0:
			vacate(winner.belt)
		belt.holder = winner.id
		belt.since = week
		belt.defenses = 0
		winner.belt = index
		# Les ceintures des pays lointains rempliraient la gazette à elles seules.
		if belt.scope != "nation" or player == null or belt.key == player.country or followed.has(winner.id):
			report(key, winner, loser, {"of": {"belt": index}})
		title_changed.emit(belt, winner, loser)
	winner.reputation = maxf(winner.reputation, _f.title_floor[belt.scope])
	belt.next = week + (int(_t.player_defense_deadline) if winner.is_player else rng.randi_range(wait[0], wait[1]))


## Règnes d'une ceinture, du plus récent au plus ancien, celui en cours compris.
func reigns(index: int) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var belt: Dictionary = belts[index]
	var holder: Boxer = by_id.get(belt.holder)
	if holder != null:
		list.append({"belt": index, "id": holder.id, "name": holder.full_name(), "country": holder.country,
			"from": belt.since, "to": -1, "defenses": belt.defenses, "player": holder.is_player})
	for i in range(history.size() - 1, -1, -1):
		if history[i].belt == index:
			list.append(history[i])
	return list


## Clôt le règne en cours et l'inscrit dans l'historique.
func vacate(index: int) -> void:
	var belt: Dictionary = belts[index]
	var holder: Boxer = by_id.get(belt.holder)
	if holder != null:
		holder.belt = -1
		history.append({"belt": index, "id": holder.id, "name": holder.full_name(), "country": holder.country,
			"from": belt.since, "to": week, "defenses": belt.defenses, "player": holder.is_player})
		_trim_history(index)
	belt.holder = -1
	belt.defenses = 0
	belt.next = week + int(_t.vacancy_weeks)


## La ceinture mondiale garde tout son historique, les autres les règnes récents. Les pays
## où le joueur n'est pas en gardent peu : ils sont près de deux cents.
func _trim_history(index: int) -> void:
	if belts[index].scope == "world":
		return
	var home: bool = belts[index].scope == "continent" or (player != null and belts[index].key == player.country)
	var kept: int = int(_c.history_kept_per_belt if home else _c.history_kept_abroad)
	var count: int = 0
	var oldest: int = -1
	for i in history.size():
		if history[i].belt == index:
			count += 1
			if oldest < 0 and not history[i].player:
				oldest = i
	if count > kept and oldest >= 0:
		history.remove_at(oldest)


# --- Population --------------------------------------------------------------

func _run_retirements() -> void:
	# Chacun fait le point une fois par trimestre, les derniers arrivés d'abord.
	var due: Array[Boxer] = []
	var now: int = week
	for boxer: Boxer in boxers:
		if (boxer.id + now) % 13 == 0 and not boxer.is_player:
			due.append(boxer)
	due.reverse()
	for boxer in due:
		var age: float = boxer.age(week)
		if age >= boxer.retire_age or (age >= _c.retire_loss_streak_age and boxer.streak <= -int(_c.retire_loss_streak)):
			retire(boxer)


## Retire un boxeur et fait entrer un débutant de la même fourchette : la courbe des niveaux
## ne bouge jamais.
func retire(boxer: Boxer) -> void:
	var rank: int = rank_world(boxer)
	if boxer.is_player or rank in range(1, 16) or followed.has(boxer.id) or (boxer.belt >= 0 and belts[boxer.belt].scope != "nation"):
		report("retire_player" if boxer.is_player else "retire", boxer, null, {"n": int(boxer.age(week)), "record": {"record": [boxer.wins, boxer.losses, boxer.kos]}})
	if boxer.belt >= 0:
		vacate(boxer.belt)
	boxers.erase(boxer)
	_count(boxer, -1)
	by_id.erase(boxer.id)
	_absent.append_array(Data.names.guests.filter(func(g: Dictionary) -> bool: return _is_guest(boxer, g)))
	if boxer == player:
		player = null
		return
	_create_boxer(_home(boxer.low(0)), boxer.low(0))
	# Un invité qui se retire revient aussitôt : ils sont toujours tous là.
	welcome_guests()


## Les grandes nations de boxe donnent plus de forts, les autres plus de faibles.
func _pick_country(band: float, continent: int = -1) -> int:
	var lean: float = (band - _c.stat_bands[_c.stat_bands.size() / 2][0]) / _c.country_level_scale
	var weights: PackedFloat32Array = []
	var total: float = 0.0
	for i in Data.countries.size():
		var country: Dictionary = Data.countries[i]
		var open: bool = continent < 0 or Data.continent_of[i] == continent
		weights.append(country.weight * exp(country.level * lean) if open else 0.0)
		total += weights[-1]
	var roll: float = rng.randf() * total
	for i in weights.size():
		roll -= weights[i]
		if roll < 0.0:
			return i
	return Data.countries.size() - 1


func _create_boxer(country: int, band: float) -> Boxer:
	var b: Boxer = generate(country, band)
	var ages: Array = _c.newcomer_age
	b.birth_week = week - int(rng.randf_range(ages[0], ages[1]) * _year)
	b.next_fight = week + rng.randi_range(1, 8)
	for guest: Dictionary in _absent:
		if _is_from(b, guest):
			_name_guest(b, guest)
			break
	add_boxer(b)
	return b


# --- Invités -----------------------------------------------------------------

func _is_from(b: Boxer, guest: Dictionary) -> bool:
	return Data.countries[b.country].id == guest.country


func _is_guest(b: Boxer, guest: Dictionary) -> bool:
	return not b.is_player and b.first_name == guest.first and b.last_name == guest.last and _is_from(b, guest)


## Le nom seul change : stats, style et place au classement restent ceux du hasard.
func _name_guest(b: Boxer, guest: Dictionary) -> void:
	var listed: bool = by_id.has(b.id) and by_id[b.id] == b
	if listed:
		_wear(b, -1)
	b.first_name = guest.first
	b.last_name = guest.last
	if listed:
		_wear(b, 1)
	b.nickname = guest.get("nickname", b.nickname)
	_absent.erase(guest)
	_tell_known(b)


func _note_absent() -> void:
	_absent = Data.names.guests.filter(func(g: Dictionary) -> bool:
		return not boxers.any(func(b: Boxer) -> bool: return _is_guest(b, g)))


## Fait entrer tout de suite les invités absents, sous le nom d'un boxeur de leur pays. Le
## tirage ne touche pas au hasard du monde : seuls des noms changent.
func welcome_guests() -> void:
	for guest: Dictionary in _absent.duplicate():
		var best: Boxer = null
		var lowest: float = INF
		for b in boxers:
			if b.is_player or not _is_from(b, guest) or Data.names.guests.any(func(g: Dictionary) -> bool: return _is_guest(b, g)):
				continue
			# Champions et têtes connues du joueur en dernier recours, anciens juste avant.
			var rank: float = 4.0 * float(b.belt >= 0) + 2.0 * float(known.has(b.id)) + float(b.age(week) > _c.guest_age_max) \
				+ (hash([b.id, guest.last]) % 1000) / 1001.0
			if rank < lowest:
				lowest = rank
				best = b
		if best != null:
			_name_guest(best, guest)


func _tell_known(b: Boxer) -> void:
	if known.has(b.id):
		known[b.id].name = b.full_name()


func add_boxer(b: Boxer) -> void:
	b.id = next_id
	next_id += 1
	boxers.append(b)
	_count(b, 1)
	by_id[b.id] = b
	if b.is_player:
		player = b


## Fabrique un débutant, sans l'inscrire au classement. Son niveau est déjà celui de toute
## sa carrière, mais personne ne le connaît : il part de bas et grimpe à sa vraie place.
func generate(country: int, band: float) -> Boxer:
	var b: Boxer = Boxer.new()
	var full: PackedStringArray = Names.draw(country, rng, _worn[country])
	b.country = country
	b.first_name = full[0]
	b.last_name = full[1]
	b.nickname = Data.names.nicknames[rng.randi() % Data.names.nicknames.size()]
	b.style = rng.randi() % Data.styles.size()
	b.retire_age = rng.randf_range(_c.retire_age[0], _c.retire_age[1])
	for i in Boxer.STAT_COUNT:
		b.caps[i] = band + _c.stat_range
		b.stats[i] = band + rng.randf() * _c.stat_range
	b.points = _starting_points(b.level() * rng.randf_range(_c.newcomer_fame[0], _c.newcomer_fame[1]))
	return b


## Points d'un boxeur classé à la place de ce niveau.
func _starting_points(level: float) -> float:
	return maxf(0.0, _r.start_points + (level - _r.start_level) * _r.points_per_level)


# --- Classements -------------------------------------------------------------

func _rebuild_rankings() -> void:
	# Tri natif sur des entiers (points puis index), bien plus rapide que sort_custom.
	var count: int = boxers.size()
	var keys: PackedInt64Array = []
	keys.resize(count)
	var at: int = 0
	for boxer: Boxer in boxers:
		keys[at] = (int(boxer.points * 100.0) << 16) | at
		at += 1
	keys.sort()
	ranking.resize(count)
	nation_ranking.clear()
	continent_ranking.clear()
	for i in Data.countries.size():
		nation_ranking.append([])
	for i in Data.continents.size():
		continent_ranking.append([])
	var continent_of: PackedInt32Array = Data.continent_of
	for place in count:
		var boxer: Boxer = boxers[keys[count - 1 - place] & 0xFFFF]
		var country: int = boxer.country
		ranking[place] = boxer
		boxer.rank = place + 1
		nation_ranking[country].append(boxer)
		continent_ranking[continent_of[country]].append(boxer)


func refresh() -> void:
	_rebuild_rankings()


## Rangs à partir de 1 ; 0 si absent.
func rank_world(b: Boxer) -> int:
	return b.rank


func rank_continent(b: Boxer) -> int:
	return continent_ranking[Data.continent_of[b.country]].find(b) + 1


func rank_nation(b: Boxer) -> int:
	return nation_ranking[b.country].find(b) + 1


# --- Gazette -----------------------------------------------------------------

## Publie une nouvelle. key : son modèle dans data/news.json. words : mots en plus des noms.
## La phrase ne touche pas au hasard du monde : lire la gazette ne change pas l'histoire.
func report(key: String, a: Boxer = null, b: Boxer = null, words: Dictionary = {}) -> void:
	var all: Dictionary = {"a": a.full_name() if a != null else "", "b": b.full_name() if b != null else ""}
	all.merge(words, true)
	var pick: int = hash([key, week, a.id if a != null else 0])
	news.append(Gazette.article(key, pick, all).merged({"week": week, "kind": key, "pick": pick, "words": all,
		"who": a.id if a != null else -1,
		"country": a.country if a != null else -1,
		"player": (a != null and a.is_player) or (b != null and b.is_player),
		"rival": (a != null and followed.has(a.id)) or (b != null and followed.has(b.id))}))
	if news.size() > int(_c.news_kept):
		news.remove_at(0)


## Séries, prodiges et vétérans parmi les boxeurs du monde.
func _report_form(winner: Boxer, loser: Boxer) -> void:
	var n: Dictionary = Data.news
	var age_: float = winner.age(week)
	if float(winner.streak) in n.streaks and rank_world(winner) <= int(n.streak_rank):
		report("streak", winner, loser, {"n": winner.streak})
	elif winner.losses == 0 and winner.wins == int(n.prodigy.fights) and age_ < n.prodigy.age:
		report("prodigy", winner, loser, {"n": int(age_)})
	elif age_ >= n.veteran.age and rank_world(winner) <= int(n.veteran.rank):
		report("veteran", winner, loser, {"n": int(age_)})
	elif loser.streak == -int(n.skid) and player != null and loser.country == player.country:
		report("skid", loser, winner, {"n": -loser.streak})


func _run_gazette() -> void:
	var first: Boxer = ranking[0]
	if first.id != _leader and _leader >= 0 and not news.any(func(item: Dictionary) -> bool:
			return item.kind == "number_one" and item.who == first.id):
		report("number_one", first)
	_leader = first.id
	if week % _year == 0:
		_elect()
	if week % int(Data.news.every_weeks) == 0:
		# Chaque écho passe une fois avant que la liste recommence.
		var turn: int = week / int(Data.news.every_weeks)
		var a: Boxer = ranking[hash(week) % 200]
		var b: Boxer = ranking[(hash(week) + 7) % 200]
		if a.is_player or b.is_player:
			return
		report("echo", a, b, {"line": turn * 7})


## Boxeur de l'année : la plus longue série en cours parmi les premiers mondiaux.
func _elect() -> void:
	var best: Boxer = null
	for boxer in ranking.slice(0, int(Data.news.award_rank)):
		if boxer.streak > (best.streak if best != null else 1):
			best = boxer
	if best == null:
		return
	awards.append({"week": week, "id": best.id, "name": best.full_name(), "player": best.is_player})
	report("award_player" if best.is_player else "award", best, null, {"n": best.streak})


# --- Sauvegarde --------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"week": week, "next_id": next_id, "seed": rng.seed, "state": rng.state,
		"boxers": boxers.map(func(b: Boxer) -> Array: return b.to_array()),
		"belts": belts, "history": history, "news": news, "awards": awards, "stat_bands": _c.stat_bands, "guests": Data.names.guests}


static func from_dict(d: Dictionary) -> World:
	var w: World = World.new()
	w.week = d.week
	w.next_id = d.next_id
	w.rng.seed = d.seed
	w.rng.state = d.state
	for a: Array in d.boxers:
		var b: Boxer = Boxer.from_array(a)
		if b.reputation < 0.0:
			b.reputation = w._standing(b)
		w.boxers.append(b)
		w.by_id[b.id] = b
		if b.is_player:
			w.player = b
	w.belts.assign(d.belts)
	w.history.assign(d.history)
	w.news.assign(d.news)
	w.awards.assign(d.get("awards", []))
	w._recount()
	w._note_absent()
	if w.belts.size() < 1 + Data.continents.size() + Data.countries.size():
		w._grow()
	# Une courbe d'avant : inutile d'y toucher si les nouveaux venus l'ont déjà complétée.
	if d.get("stat_bands") != w._c.stat_bands and not w._follows_curve():
		w._redeal_bands()
		w.redealt = true
		w._recount()
	w.guests_changed = d.get("guests") != Data.names.guests
	w._rebuild_rankings()
	w.retell()
	return w
