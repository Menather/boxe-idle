class_name Career
extends RefCounted
## Carrière du joueur : entraînement, matériel, combats, récupération, héritage.
## L'interface et le joueur automatique n'agissent que par les fonctions publiques.
## Deux horloges : l'entraînement et la récupération suivent le temps réel (live), le
## calendrier n'avance qu'avec les combats et le travail (fight, work). L'argent fixe les plafonds.

## Fin d'une journée de travail : la paie vient d'être versée.
signal shift_ended(pay: float, promoted: bool)
## Ceinture perdue faute de l'avoir défendue à temps. of : « de France ».
signal title_expired(of: String)

const SAVE_VERSION: int = 2
## Paliers d'une carrière : dans les premiers, puis champion, de son pays, de son continent, du monde.
const MERIT_TOP: int = 6
const WAYS: Array[String] = ["kos_taken", "points_won", "points_lost", "fast_kos", "late_kos", "comebacks", "upsets", "galas"]
## woken : l'entraîneur réveillé en pleine sieste. petted : caresses à la tortue. row_shifts :
## missions de suite sans boxer. away : la plus longue absence, en heures.
const FEATS: Array[String] = ["woken", "petted", "row_shifts", "away"]

var world: World
var player: Boxer
var look: Dictionary = {}
var money: float = 0.0
## Niveau de matériel par stat, à partir de 0. Chaque palier compte levels_per_tier niveaux.
var gear: PackedInt32Array = [0, 0, 0, 0, 0, 0]
## Stat choisie, celle que montre l'affiche.
var training: int = 0
## Stat choisie à la main alors qu'elle est au plafond : elle reste à l'affiche.
var held: bool = false
## Secondes réelles de récupération restantes.
var recovery: float = 0.0
## Secondes réelles de travail restantes, durée totale et paie promise.
var shift: float = 0.0
var shift_length: float = 0.0
var shift_pay: float = 0.0
## Missions terminées : elles font monter en grade.
var shifts: int = 0
var offers: Array[Dictionary] = []
## Combat commencé dont rien n'est encore réglé, vide sinon : offer, seed, orders (voir
## FightEngine.simulate), et ce que l'écran du combat montre. Voir enter, order et settle.
var bout: Dictionary = {}
## Adversaires déjà croisés : id -> bilan, voir _new_tally().
var met: Dictionary = {}
var titles_won: Dictionary = {"nation": 0, "continent": 0, "world": 0}
var best_nation_rank: int = 9999
var best_world_rank: int = 9999
var peak_level: float = 0.0
## Meilleur palier de la carrière, de 0 à MERIT_TOP, voir _merit_now().
var best_merit: int = 0
## Points d'entraîneur hérités des boxeurs précédents, et leur palmarès.
var coach_points: float = 0.0
var lineage: Array = []
## Cartes à montrer au camp, de la plus ancienne à la plus récente, voir Life.
var cards: Array = []
## Le carnet de la carrière : id, title, text, art, week, age.
var journal: Array = []
## Étapes déjà passées dans cette carrière : id -> true.
var told: Dictionary = {}
## Trophées gagnés par ce boxeur pour la lignée : id, week, age.
var trophies: Array = []
## Vraies secondes passées avec ce boxeur, jeu ouvert. Comptées depuis la 1.5.1.
var played: float = 0.0
## Vrai quand toute la lignée a été chronométrée ; avant la 1.5.2, played ne dit qu'un minimum.
var timed: bool = false
## Compte anonyme des étapes de la lignée : version, reached et sent. Vide, elle ne compte pas (StepCounter).
var count: Dictionary = {}
## Combats et missions terminés.
var steps: int = 0
## Façons de gagner et de perdre, en nombre de combats : clés de WAYS. Elles font les surnoms.
var ways: Dictionary = {}
## Ce que comptent les trophées secrets, voir FEATS.
var feats: Dictionary = {}
## Dernier surnom gagné, id de life.json > nicknames, vide au début.
var nickname: String = ""
## Légendes battues dans cette carrière (ids), points faibles trouvés (id -> true), et nombre
## de combats et de missions à partir duquel la suivante peut se montrer.
var legends: Array = []
## Galas et légendes croisés sur le ring : id -> [victoires, défaites], voir Specials.visits.
var visits: Dictionary = {}
var secrets: Dictionary = {}
var legend_from: int = 0
## Le premier gala, gratuit, est passé : les autres suivent leur calendrier (Specials.gala_now).
var welcomed: bool = false
## Le dialogue d'arrivée (Rocco, ou l'ancien boxeur) reste à voir.
var arrival: bool = false
## Mode auto, transmis au boxeur suivant avec ses réglages.
var auto: AutoMode = AutoMode.new()
## Contrat en cours et sponsors intéressés, voir Sponsors.
var deal: Dictionary = {}
var courted: Dictionary = {}
## Défis de carrière : open (à l'affiche) et done (relevés), voir Dares.
var dares: Dictionary = {"open": [], "done": []}

## Semaine de la dernière provocation, -1 avant la première, voir Callouts.
var call_week: int = -1

var _c: Dictionary = Data.balance.career
var _time: Dictionary = Data.balance.time


## identity : first_name, last_name, country, style, look.
static func start(new_world: World, identity: Dictionary, coach: float = 0.0, past: Array = [], auto_: AutoMode = null) -> Career:
	var career: Career = Career.new()
	if auto_ != null:
		career.auto = auto_
		career.auto.rest()
		career.auto.clear_session()
	career.world = new_world
	career.coach_points = coach
	career.lineage = past
	career.timed = past.is_empty() or past[-1].get("timed", false)
	var b: Boxer = Boxer.new()
	b.is_player = true
	b.first_name = identity.first_name
	b.last_name = identity.last_name
	b.country = identity.country
	b.style = identity.style
	b.birth_week = new_world.week - int(career._time.start_age * career._time.weeks_per_year)
	career.gear.fill(int(minf(coach * career._c.heritage.gear_per_point, career._c.heritage.gear_max)))
	for i in Boxer.STAT_COUNT:
		b.stats[i] = (career._c.start_stat + (career._c.style_start_bonus if favored(b.style, i) else 0.0)) * career.prestige_factor()
	b.points = new_world._starting_points(b.level())
	b.reputation = minf(coach * career._c.heritage.fame_per_point, career._c.heritage.fame_max)
	career.player = b
	career.look = identity.get("look", {})
	career.arrival = true
	career.money = career._c.start_money + coach * career._c.heritage.money_per_point
	new_world.add_boxer(b)
	new_world.followed.clear()
	new_world.known = career.met
	new_world.refresh()
	career._note_progress()
	career.refresh_offers()
	if past.is_empty():
		new_world.report("debut_player", b, null, {"n": int(career.age())})
	else:
		new_world.report("debut_heir", b, null, {"n": int(career.age()), "b": past[-1].name})
	Life.award(career)
	Dares.deal(career)
	Life.see_off(career)
	return career


## Temps de jeu cumulé de toute la lignée, en vraies secondes.
func time_played() -> float:
	return lineage.reduce(func(sum: float, entry: Dictionary) -> float: return sum + entry.get("played", 0.0), played)


## Nombre de boxeurs déjà partis à la retraite dans la lignée.
func prestige() -> int:
	return lineage.size()


## Part ajoutée à chaque stat par une lignée : 0.2 pour +20 %. Chaque ancien lègue ce que
## sa carrière a mérité ; ceux d'avant cette règle gardent le bonus entier.
static func lineage_bonus(past: Array) -> float:
	var total: float = 0.0
	for entry: Dictionary in past:
		total += entry.get("bonus", Data.balance.career.heritage.merit.record)
	return total


## Un bonus tel qu'il s'affiche : « +20 % ».
static func bonus_text(bonus: float) -> String:
	return "+" + Lang.percent(roundi(bonus * 100.0))


## Les stats du joueur contiennent déjà le bonus : départ, rythme et plafonds sont
## multipliés ensemble. Atteindre un plafond prend donc le même temps, et 100 se dépasse.
func prestige_factor() -> float:
	return 1.0 + lineage_bonus(lineage)


## Rythme de la lignée : entraînement, récupération et travail prennent moins de temps réel
## à chaque génération. Le calendrier n'en dépend pas.
static func tempo(count: int) -> float:
	return 1.0 + count * float(Data.balance.career.heritage.tempo_per_prestige)


## Le rythme tel qu'il s'affiche : « ×1,7 ».
static func tempo_text(count: int) -> String:
	return "×" + Lang.decimal(("%.1f" % tempo(count)).trim_suffix(".0"))


## Vrai si le style favorise cette stat : elle progresse plus vite et s'équipe moins cher.
static func favored(style: int, stat: int) -> bool:
	return Data.stat_ids[stat] in Data.styles[style].stats


## Rythme des deux stats du style, tel qu'il s'affiche : « ×2 ».
static func style_speed_text() -> String:
	return "×" + Lang.decimal(("%.1f" % Data.balance.career.style_training_factor).trim_suffix(".0"))


## Remise du style sur le matériel de ses deux stats : « -33 % ».
static func style_discount_text() -> String:
	return "-" + Lang.percent(roundi(Data.balance.career.style_gear_discount * 100.0))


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
		Sponsors.scout(self)


## Travaille la stat choisie jusqu'à son plafond, puis enchaîne sur la plus faible qui a
## encore de la marge. Une stat tenue à l'affiche y reste, mais l'effort profite quand même
## à la plus faible. Renvoie vrai si une stat a progressé.
func _train_for(minutes: float) -> bool:
	var progress: bool = false
	while minutes > 0.0:
		var stat: int = improving_stat()
		if stat < 0:
			break
		if stat == training:
			held = false
		elif not held:
			training = stat
		var rate: float = training_rate(stat)
		var needed: float = (stat_cap(stat) - player.stats[stat]) / rate
		player.stats[stat] = stat_cap(stat) if minutes >= needed else player.stats[stat] + rate * minutes
		minutes -= needed
		progress = true
	return progress


## Stat qui profite de l'entraînement, ou -1 si toutes sont au plafond.
func improving_stat() -> int:
	return _weakest_open_stat() if is_capped(training) else training


func _weakest_open_stat() -> int:
	var best: int = -1
	for i in Boxer.STAT_COUNT:
		if not is_capped(i) and (best < 0 or player.stats[i] < player.stats[best]):
			best = i
	return best


func all_capped() -> bool:
	return _weakest_open_stat() < 0


func live_offline(seconds: float) -> void:
	feats.away = maxf(feats.get("away", 0.0), seconds / 3600.0)
	live(clampf(seconds, 0.0, _time.offline_max_hours * 3600.0))
	Life.award(self)


## Des gestes au camp, sans effet sur la carrière : ils ne comptent que pour les trophées secrets.
func wake_coach() -> void:
	_count("woken")
	Life.award(self)


func pet_turtle() -> void:
	_count("petted")
	Life.award(self)


func _count(feat: String) -> void:
	feats[feat] = feats.get(feat, 0) + 1


## Fait passer des semaines de calendrier : le monde combat, le corps vieillit.
func _pass_weeks(weeks: int) -> void:
	var held: int = player.belt
	for i in weeks:
		if is_finished():
			break
		world.tick()
		_age_body()
		_note_progress()
	if held >= 0 and player.belt < 0:
		title_expired.emit(world.belts[held].of)


## Points gagnés par minute réelle de pleine forme.
func training_rate(stat: int) -> float:
	var rate: float = Data.equipment.tiers[tier(stat) - 1].gain_per_minute * prestige_factor() * tempo(prestige()) * Sponsors.pace(self, stat)
	if favored(player.style, stat):
		rate *= _c.style_training_factor
	return rate * (1.0 + minf(coach_points * _c.heritage.training_per_point, _c.heritage.training_max))


## Plafond actuel : celui du matériel, un peu mieux exploité avec un entraîneur
## d'expérience, moins l'usure de l'âge, plus le bonus de prestige.
func stat_cap(stat: int) -> float:
	return maxf(1.0, gear_cap(gear[stat]) + coaching() - age_loss(stat)) * prestige_factor()


## Points de plafond dus à l'expérience de l'entraîneur, 0 pour un premier boxeur.
func coaching() -> float:
	return minf(coach_points * _c.heritage.cap_per_point, _c.heritage.cap_max)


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


## Places à gagner parmi les prétendants avant de pouvoir jouer un titre, 0 si c'est fait.
func places_to_title(index: int) -> int:
	return maxi(0, world.title_rank(player, index) - world.contender_rank(index))


## Où compte le rang pour une ceinture : « de France », « du monde ».
func among(index: int) -> String:
	match world.belts[index].scope:
		"nation":
			return Lang.among(Data.countries[player.country])
		"continent":
			return Lang.among(Data.continents[Data.continent_of[player.country]])
	return Lang.t("mondial")


## Prochaine étape de la carrière : portée du titre visé, rang actuel et places à gagner
## pour le jouer. La portée est vide une fois le titre mondial gagné.
func goal() -> Dictionary:
	var belts: PackedInt32Array = world.belts_for(player)
	if titles_won.nation == 0 and titles_won.continent == 0 and titles_won.world == 0:
		return {"scope": "nation", "rank": world.rank_nation(player), "places": places_to_title(belts[0])}
	if titles_won.continent == 0 and titles_won.world == 0:
		return {"scope": "continent", "rank": world.rank_continent(player), "places": places_to_title(belts[1])}
	if titles_won.world == 0:
		return {"scope": "world", "rank": world.rank_world(player), "places": places_to_title(belts[2])}
	return {"scope": "", "rank": world.rank_world(player), "places": 0}


# --- Matériel ----------------------------------------------------------------

func train(stat: int) -> void:
	training = stat
	held = is_capped(stat)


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
	if next >= Data.equipment.tiers.size() * int(Data.equipment.levels_per_tier):
		return -1.0
	# Même hausse à chaque niveau, changement de palier compris.
	var price: float = _c.gear_cost.base * pow(_c.gear_cost.growth, next)
	if favored(player.style, stat):
		price *= 1.0 - _c.style_gear_discount
	return _round_money(price)


## Stat dont le niveau suivant est le moins cher, -1 quand tout est au maximum.
func cheapest_upgrade() -> int:
	var best: int = -1
	for i in Boxer.STAT_COUNT:
		if upgrade_cost(i) >= 0.0 and (best < 0 or upgrade_cost(i) < upgrade_cost(best)):
			best = i
	return best


## Un montant dans la monnaie du pays du joueur.
func cash(euros: float) -> String:
	return Money.text(euros, player.country)


## Outil de test, visible seulement dans la version atelier (Data.workshop).
func add_test_money() -> void:
	money += Data.balance.test.money


func buy(stat: int) -> bool:
	var cost: float = upgrade_cost(stat)
	if cost < 0.0 or money < cost:
		return false
	money -= cost
	gear[stat] += 1
	# Seul un matériel complet peut valoir un trophée.
	if upgrade_cost(stat) < 0.0:
		Life.award(self)
	return true


# --- Adversaires -------------------------------------------------------------

## Quatre places, demandées par le directeur créatif : un niveau à peu près égal, un
## classement à peu près égal, un combat difficile mais jouable, et le rival ou une affiche
## libre. Un combat accessible s'ajoute quand aucun des autres ne l'est.
func refresh_offers() -> void:
	var called: Dictionary = Callouts.pending(self)
	offers.clear()
	_retire_rivals()
	_add_title_offers()
	var used: Array = offers.map(func(o: Dictionary) -> int: return o.boxer.id)
	if Callouts.stands(self, called):
		used.append(called.boxer.id)
	var circuit: Array[Boxer] = _opponent_pool()
	# Dans un classement plus long, les mêmes écarts de niveau couvrent plus de places.
	var spread: float = maxf(1.0, circuit.size() / float(_c.offer_pool[_circuit_scope()]))
	var roles: Dictionary = _c.offer_roles
	for chances: Array in [roles.even, roles.hard]:
		var found: Boxer = _search(circuit, chances, used)
		_offer_to(found if found != null else _closest_chance(circuit, (chances[0] + chances[1]) / 2.0, used), used)
	if offers.size() < 5:
		_offer_to(_neighbor(circuit, -roles.rank_places, roles.rank_places, spread, used), used)
	if offers.size() < 5:
		_offer_to(_pick_rival(circuit, used), used)
	# Toujours un combat accessible, sinon le mode auto attendrait pour rien. Quand tout le
	# monde est trop fort, c'est une kermesse, hors classement.
	if offers.all(func(o: Dictionary) -> bool: return o.chance < roles.easy[0]):
		var easy: Boxer = _search(circuit, roles.easy, used)
		if easy != null:
			_offer_to(easy, used)
		else:
			_add_offer(_fair_opponent(), -1, true)
	elif offers.size() < 4:
		var slot: Array = _c.offer_places[world.rng.randi() % _c.offer_places.size()]
		_offer_to(_neighbor(circuit, slot[0], slot[1], spread, used), used)
	offers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.chance > b.chance)
	Callouts.carry(self, called)
	# Hors du monde et en plus des autres, en tête de liste.
	for foe: Dictionary in [Specials.gala_now(self), Specials.legend_now(self)]:
		if not foe.is_empty():
			offers.push_front(Specials.offer(self, foe))


## Le plus proche au classement dans une fourchette de chances, de plus en plus loin du pays.
func _search(circuit: Array[Boxer], chances: Array, used: Array) -> Boxer:
	for list: Array in [circuit, world.continent_ranking[Data.continent_of[player.country]], world.ranking]:
		var found: Boxer = _nearest_within(list, chances, used)
		if found != null:
			return found
	return null


func _offer_to(boxer: Boxer, used: Array) -> void:
	if boxer != null:
		_add_offer(boxer, -1)
		used.append(boxer.id)


func _is_available(boxer: Boxer, used: Array) -> bool:
	return not boxer.is_player and boxer.belt < 0 and boxer.id != player.last_opponent and boxer.id not in used and not is_former_rival(boxer.id)


## Boxeur libre le plus proche au classement dont les chances tombent dans la fourchette.
func _nearest_within(list: Array, chances: Array, used: Array) -> Boxer:
	var place: int = list.find(player)
	for gap in range(1, list.size()):
		for i: int in [place + gap, place - gap]:
			if i < 0 or i >= list.size():
				continue
			var chance: float = FightFormula.win_chance(player, list[i])
			if chance >= chances[0] and chance <= chances[1] and _is_available(list[i], used):
				return list[i]
	return null


## Boxeur libre dont les chances approchent le plus d'une valeur.
func _closest_chance(list: Array, wanted: float, used: Array) -> Boxer:
	var best: Boxer = null
	var best_gap: float = INF
	for boxer: Boxer in list:
		var gap: float = absf(FightFormula.win_chance(player, boxer) - wanted)
		if gap < best_gap and _is_available(boxer, used):
			best = boxer
			best_gap = gap
	return best


## Voisin tiré au sort entre deux écarts de places, sans regarder ses stats. Négatif : mieux classé.
func _neighbor(list: Array, from: int, to: int, spread: float, used: Array) -> Boxer:
	var target: int = list.find(player) + roundi(world.rng.randi_range(from, to) * spread)
	var best: Boxer = null
	var best_gap: int = list.size() * 2
	for i in list.size():
		if absi(i - target) < best_gap and _is_available(list[i], used):
			best = list[i]
			best_gap = absi(i - target)
	return best


## Où se cherchent les adversaires : au pays, puis sur le continent, puis dans le monde.
func _circuit_scope() -> String:
	if world.rank_continent(player) <= int(_c.world_from_continent_rank):
		return "world"
	return "continent" if world.rank_nation(player) <= int(_c.continent_from_nation_rank) else "nation"


func _opponent_pool() -> Array[Boxer]:
	var pool: Array[Boxer] = []
	var continent: Array = world.continent_ranking[Data.continent_of[player.country]]
	match _circuit_scope():
		"world":
			pool.assign(world.ranking)
		"continent":
			pool.assign(continent)
		_:
			pool.assign(world.nation_ranking[player.country])
			var missing: int = int(_c.offer_pool.nation) - pool.size()
			if missing > 0:
				# Un petit pays complète ses galas avec des voisins, toujours les mêmes.
				var step: int = maxi(1, continent.size() / missing)
				pool.assign(continent.filter(func(b: Boxer) -> bool: return b.country == player.country or b.id % step == 0))
	return pool


func _add_title_offers() -> void:
	for index in world.belts_for(player):
		var belt: Dictionary = world.belts[index]
		if belt.holder == player.id:
			var challenger: Boxer = world.challenger_for(index)
			if challenger != null:
				_add_offer(challenger, index)
		elif world.can_challenge(player, index):
			if places_to_title(index) > 0:
				continue
			var holder: Boxer = world.by_id.get(belt.holder)
			if holder == null:
				var list: Array[Boxer] = world.contenders(index, 1)
				holder = list[0] if not list.is_empty() else null
			if holder != null:
				_add_offer(holder, index)


## Un rival revient tant qu'il reste dans les parages au classement et qu'il y croit encore.
func _pick_rival(list: Array, used: Array) -> Boxer:
	var place: int = list.find(player)
	for boxer in rivals():
		var i: int = list.find(boxer)
		if i >= 0 and absi(i - place) <= int(Data.rivals.return_places) and _is_available(boxer, used) and world.rng.randf() < Data.rivals.return_chance:
			return boxer
	return null


func _fair_opponent() -> Boxer:
	var b: Boxer = world.generate(player.country, 0.0)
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
		b.stats[i] = clampf(player.level() + _c.fair_level_offset + world.rng.randf_range(-2, 2), 1.0, 100.0)
	return b


func _add_offer(boxer: Boxer, belt: int, fair: bool = false) -> void:
	var holder: int = -1
	if belt >= 0:
		holder = 0 if player.belt == belt else (1 if boxer.belt == belt else -1)
	var chance: float = FightFormula.win_chance(player, boxer, holder)
	var factor: float = (_c.fair_purse_factor if fair else 1.0) * _risk_factor(chance)
	if belt >= 0:
		factor = _c.purse_title_factor[world.belts[belt].scope]
	var purse: float = _round_money(_popular_purse() * factor)
	var weeks: float = _c.weeks_title if belt >= 0 else (_c.weeks_fair if fair else _c.weeks_fight)
	offers.append({"boxer": boxer, "chance": chance, "belt": belt, "holder": holder, "fair": fair,
		"purse": purse, "purse_loss": _round_money(purse * _c.purse_loss_factor), "weeks": int(weeks),
		"risk": risk_of(boxer), "rival": is_rival(boxer.id)})


## Ce que vaut l'affiche du joueur : seule sa popularité remplit la caisse, jamais son
## niveau. Travailler et s'entraîner ne fait donc pas monter les bourses.
func _popular_purse() -> float:
	return _c.purse_unknown * pow(_c.purse_star / _c.purse_unknown, pow(player.reputation / 100.0, _c.purse_fame_power))


## Le risque paie de plus en plus : un combat à pile ou face vaut bien mieux qu'un facile.
func _risk_factor(chance: float) -> float:
	var c: float = clampf(chance, _c.purse_chance_range[0], _c.purse_chance_range[1])
	return pow((1.0 - c) / c, _c.purse_gap_power) * (1.0 + _c.purse_risk_bonus * pow(1.0 - c, _c.purse_risk_power))


## La bourse est signée, mais les chances suivent les progrès du joueur.
func _update_chances() -> void:
	for offer in offers:
		offer.chance = FightFormula.win_chance(player, offer.boxer, offer.holder)
		offer.risk = risk_of(offer.boxer)


static func _round_money(value: float) -> float:
	var step: float = pow(10.0, maxf(0.0, floorf(log(value) / log(10.0)) - 1.0))
	return roundf(value / step) * step


## Risque de blessure : 0 faible, 1 moyen, 2 élevé. Dépend de la force reçue.
func risk_of(boxer: Boxer) -> int:
	var gap: float = boxer.stats[FightEngine.FORCE] - player.stats[FightEngine.CHIN] + (boxer.level() - player.level()) * 0.5
	return 0 if gap < -4.0 else (1 if gap < 6.0 else 2)


# --- Popularité --------------------------------------------------------------

## Niveau de popularité, index dans balance.json > reputation > levels.
func popularity_level() -> int:
	var levels: Array = Data.balance.reputation.levels
	var index: int = 0
	for i in levels.size():
		if player.reputation >= levels[i].from:
			index = i
	return index


## Nom du niveau de popularité, par défaut l'actuel. Vide au-delà du dernier.
func popularity_name(level: int = popularity_level()) -> String:
	var levels: Array = Data.balance.reputation.levels
	return levels[level].name if level < levels.size() else ""


## Chemin parcouru vers le niveau suivant, de 0 à 1. Plein au sommet.
func popularity_progress() -> float:
	var levels: Array = Data.balance.reputation.levels
	var level: int = popularity_level()
	if level + 1 == levels.size():
		return 1.0
	return inverse_lerp(levels[level].from, levels[level + 1].from, player.reputation)


# --- Rivaux ------------------------------------------------------------------

## Bilan face à un adversaire. won, ko et week décrivent le dernier combat.
static func _new_tally(foe_name: String) -> Dictionary:
	return {"name": foe_name, "fights": 0, "losses": 0, "kos": 0, "titles": 0, "won": false, "ko": false, "week": 0}


func is_rival(id: int) -> bool:
	return _has_history(id) and not is_former_rival(id)


func _has_history(id: int) -> bool:
	return met.has(id) and (met[id].fights >= int(Data.rivals.after_fights) or met[id].losses > 0)


## Rivaux encore en activité, du plus brûlant au plus tiède.
func rivals() -> Array[Boxer]:
	var list: Array[Boxer] = []
	for id: int in met:
		if is_rival(id) and world.by_id.has(id):
			list.append(world.by_id[id])
	list.sort_custom(func(a: Boxer, b: Boxer) -> bool:
		var gap: float = _heat(met[a.id]) - _heat(met[b.id])
		return gap > 0.0 if gap != 0.0 else a.id < b.id)
	return list


func _heat(tally: Dictionary) -> float:
	var h: Dictionary = Data.rivals.heat
	return tally.fights * h.fight + tally.losses * h.loss + tally.kos * h.ko + tally.titles * h.title \
		- float(world.week - tally.week) / _time.weeks_per_year * h.cooling_per_year


func _follow_rivals() -> void:
	world.followed.clear()
	for boxer in rivals().slice(0, int(Data.rivals.shown)):
		world.followed[boxer.id] = true


## Victoires du joueur, puis de l'adversaire.
func score(id: int) -> PackedInt32Array:
	var tally: Dictionary = met.get(id, _new_tally(""))
	return [tally.fights - tally.losses, tally.losses]


## Trop dominé, un rival devient un ancien rival, demandé par le directeur créatif : il n'est
## plus proposé, sauf pour une ceinture. Il ne redevient rival qu'en battant le joueur.
func _retire_rivals() -> void:
	for boxer in rivals():
		var s: PackedInt32Array = score(boxer.id)
		if s[0] - s[1] >= int(Data.rivals.quit.lead) and FightFormula.win_chance(player, boxer) >= Data.rivals.quit.chance:
			met[boxer.id].former = true


func is_former_rival(id: int) -> bool:
	return met.has(id) and met[id].get("former", false)


## Anciens rivaux encore en activité, du plus récent au plus lointain.
func former_rivals() -> Array[Boxer]:
	var list: Array[Boxer] = []
	for id: int in met:
		if is_former_rival(id) and world.by_id.has(id):
			list.append(world.by_id[id])
	list.sort_custom(func(a: Boxer, b: Boxer) -> bool: return met[a.id].week > met[b.id].week)
	return list


## Réaction de l'adversaire après le combat, vide s'il n'est pas un rival.
func _reply(foe: Boxer, won: bool, was_rival: bool) -> String:
	if was_rival and is_former_rival(foe.id):
		return _line(Data.rivals.after.quit, foe.id)
	return _line(Data.rivals.after["won" if won else "lost"], foe.id) if is_rival(foe.id) else ""


## Ce qu'un rival a à dire avant le prochain combat. Stable tant qu'on ne s'est pas revus.
func taunt(id: int) -> String:
	if not is_rival(id):
		return ""
	var tally: Dictionary = met[id]
	var s: PackedInt32Array = score(id)
	var mood: String = "even" if s[0] == s[1] else ("i_lead" if s[0] > s[1] else "he_leads")
	if tally.ko:
		mood = "ko_by_me" if tally.won else "ko_by_him"
	return _line(Data.rivals.before[mood], id)


func _line(lines: Array, id: int) -> String:
	return lines[(id + int(met[id].fights)) % lines.size()]


## Titre de l'affiche, vide pour un combat ordinaire.
func bill(offer: Dictionary) -> String:
	if offer.has("special"):
		return Lang.t("Adversaire de légende" if Specials.is_legend(offer) else "Combat de gala")
	if offer.belt >= 0:
		return Lang.cap(Lang.t("Défense du titre %s" if offer.holder == 0 else "Championnat %s") % world.belts[offer.belt].of)
	if offer.fair or not is_rival(offer.boxer.id):
		return ""
	var s: PackedInt32Array = score(offer.boxer.id)
	match s[0] + s[1]:
		1:
			return Lang.t("La revanche")
		2:
			return Lang.t("La belle" if s[0] == s[1] else "Jamais deux sans trois")
	return Lang.t("Acte %d") % (s[0] + s[1] + 1)


## La presse se déplace pour une ceinture, et pour un rival si les deux boxeurs sont connus.
## outcome : ce que rend `fight`, dont l'affiche et les deux popularités d'avant le combat.
static func draws_press(outcome: Dictionary) -> bool:
	if outcome.offer.has("special"):
		return false
	if outcome.offer.belt >= 0:
		return true
	return outcome.bill != "" and minf(outcome.reputation[0], outcome.reputation[1]) >= Data.press.rival_fame


func _note_meeting(foe: Boxer, won: bool, ko: bool, is_title: bool) -> void:
	var tally: Dictionary = met.get(foe.id, _new_tally(foe.full_name()))
	tally.fights += 1
	tally.losses += int(not won)
	tally.kos += int(ko)
	tally.titles += int(is_title)
	tally.won = won
	tally.ko = ko
	tally.week = world.week
	if not won:
		tally.erase("former")
	met[foe.id] = tally
	_retire_rivals()


## Le rival d'une vie, même déjà retraité. Vide si personne n'a compté.
func nemesis() -> Dictionary:
	var best: Dictionary = {}
	for id: int in met:
		if _has_history(id) and (best.is_empty() or _heat(met[id]) > _heat(best)):
			best = met[id]
	return best


# --- Combat ------------------------------------------------------------------

## Semaines restantes pour défendre sa ceinture, -1 sans ceinture.
func defense_weeks_left() -> int:
	return maxi(0, world.belts[player.belt].next - world.week) if player.belt >= 0 else -1


## Semaines que ce combat peut prendre au pire : mal fini, il se paie en convalescence.
func longest_weeks(offer: Dictionary) -> int:
	return offer.weeks + int(_c.weeks_ko) + int(_c.weeks_per_damage * Data.balance.auto.worst_damage) + Sponsors.extra_weeks(self)


## Semaines d'une mission de travail.
func work_weeks() -> int:
	return int(_c.work.weeks)


func can_fight() -> bool:
	return bout.is_empty() and recovery <= 0.0 and shift <= 0.0 and not is_finished()


## Joue un combat d'un bloc, sous une seule consigne : pour le joueur automatique et les tests.
func fight(offer: Dictionary, record: bool = true, plan: String = "normal") -> Dictionary:
	enter(offer, record)
	if plan != "normal":
		order(plan, -1.0, record)
	return settle()


## Monte sur le ring. Le combat est déjà calculé, mais une consigne peut encore en changer la
## suite : ses conséquences attendent settle(). Renvoie bout, qui n'a ni vainqueur ni bourse.
func enter(offer: Dictionary, record: bool = true) -> Dictionary:
	var foe: Boxer = offer.boxer
	# La salle se remplit selon la réputation d'avant le combat.
	bout = {"offer": offer, "seed": world.rng.randi(), "orders": [], "bill": bill(offer),
		"taunt": Specials.line(self, Specials.of(offer), "before") if offer.has("special") else taunt(foe.id),
		"score_before": score(foe.id), "reputation": PackedFloat32Array([player.reputation, maxf(0.0, foe.reputation)])}
	_play_bout(record)
	return bout


## La consigne crie à l'instant at du combat : les échanges suivants sont rejoués, pas les autres.
func order(plan: String, at: float, record: bool = true) -> void:
	bout.orders.append([at, plan])
	_play_bout(record)


func _play_bout(record: bool) -> void:
	var offer: Dictionary = bout.offer
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = bout.seed
	var rounds: int = FightEngine.round_count(minf(player.level(), offer.boxer.level()), offer.belt >= 0)
	bout.result = FightEngine.simulate(player, offer.boxer, rounds, rng, record, offer.holder, bout.orders, Specials.of(offer).get("weak", {}))


## Du temps réel passé sans jouer. En plein combat, il compte après : les stats ne bougent pas sur le ring.
func miss(seconds: float) -> void:
	if bout.is_empty():
		live_offline(seconds)
	else:
		bout.away = bout.get("away", 0.0) + seconds


## La consigne en cours.
func plan() -> String:
	return bout.orders[-1][1] if not bout.get("orders", []).is_empty() else "normal"


## Le combat est fini : applique toutes ses conséquences.
func settle() -> Dictionary:
	var card: Dictionary = bout
	bout = {}
	var offer: Dictionary = card.offer
	var foe: Boxer = offer.boxer
	var is_title: bool = offer.belt >= 0
	var was_rival: bool = is_rival(foe.id)
	var payback: bool = met.has(foe.id) and met[foe.id].ko and not met[foe.id].won
	Callouts.close(self, foe)
	var held: int = player.belt
	var sponsored: bool = not deal.is_empty()
	var funds: float = money
	auto.note_start(world.rank_world(player))
	var before: int = world.rank_nation(player)
	var world_before: int = world.rank_world(player)
	var result: FightEngine.Result = card.result
	var won: bool = result.winner == 0
	var ko: bool = result.method != "points"
	var reasons: Dictionary = FightSummary.explain(player, foe, result, offer.holder)
	var special: Dictionary = Specials.of(offer)
	var word: String = Specials.line(self, special, "won" if won else "lost") if not special.is_empty() else ""
	var found: bool = result.exposed > 0 and not knows_weakness(special.id)
	_note_ways(offer, result)
	feats.row_shifts = 0
	if offer.has("special"):
		var tally: Array = visits.get_or_add(offer.special, [0, 0])
		tally[0 if won else 1] += 1
	if offer.fair:
		player.last_opponent = -1
	else:
		_note_meeting(foe, won, ko, is_title)
		world.record_result(player if won else foe, foe if won else player, ko)
	var title: String = ""
	if is_title:
		title = ("kept" if offer.holder == 0 else "won") if won else ("lost" if offer.holder == 0 else "missed")
		if won and player.belt != offer.belt:
			titles_won[world.belts[offer.belt].scope] += 1
		world.settle_title(offer.belt, player if won else foe, foe if won else player)
	elif not offer.fair:
		var key: String = ("player_win" if won else "player_loss") + ("_ko" if ko else "")
		world.report("player_upset" if won and offer.chance < _c.upset_chance else key, player, foe)
	# Une ceinture supérieure libère l'ancienne.
	var given_up: String = world.belts[held].of if title == "won" and held >= 0 else ""
	var now_held: int = player.belt
	_follow_rivals()
	world.refresh()
	_note_progress()
	# Un palier se gagne sur le ring : ni en travaillant, ni à la kermesse.
	if won and not offer.fair:
		best_merit = maxi(best_merit, _merit_now())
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
	if Specials.is_free(offer):
		recovery = 0.0
		weeks = 0
		welcomed = true
	recovery /= tempo(prestige())
	weeks += Sponsors.after_bout(self, card, purse)
	auto.rest()
	auto.note({"fights": 1, "wins": int(won), "money": money - funds})
	_pass_weeks(weeks)
	var harmless: bool = Specials.is_free(offer) and not won
	Life.step(self, {"fight": 1, "won": int(won), "lost": int(not won and not harmless), "ko_won": int(ko and won), "ko_lost": int(knocked_out and not harmless),
		"underdog": 1.0 - offer.chance, "payback": int(payback), "free": Specials.is_free(offer),
		"gala_lost": int(harmless), "switches": _switches(card.orders), "health": result.health[0] / Data.balance.fight_engine.health, "seconds": result.ended})
	var dared: Array = Dares.after_bout(self, card, sponsored)
	refresh_offers()
	live_offline(card.get("away", 0.0))
	return card.merged({"won": won, "purse": purse, "recovery": recovery, "weeks": weeks, "reasons": reasons.reasons,
		"advice": reasons.advice, "rank_before": before, "rank_after": after,
		"world_before": world_before, "world_after": world_after, "score": score(foe.id), "title": title, "given_up": given_up,
		"expired": world.belts[now_held].of if now_held >= 0 and player.belt < 0 else "",
		"dares": dared, "new_rival": is_rival(foe.id) and not was_rival,
		"found": found, "reply": word if word != "" else _reply(foe, won, was_rival), "quit": was_rival and is_former_rival(foe.id)})


## Changements de consigne, sans compter celles qui répètent la précédente.
static func _switches(orders: Array) -> int:
	var count: int = 0
	var last: String = "normal"
	for given: Array in orders:
		count += int(given[1] != last)
		last = given[1]
	return count


## Compte ce que ce combat dit du boxeur, et ce qu'il a appris d'une légende.
func _note_ways(offer: Dictionary, r: FightEngine.Result) -> void:
	var won: bool = r.winner == 0
	var ko: bool = r.method != "points"
	if Specials.is_free(offer) and not won:
		return
	var seen: Dictionary = {"kos_taken": ko and not won, "points_won": won and not ko, "points_lost": not won and not ko,
		"fast_kos": won and ko and r.last_round == 1, "late_kos": won and ko and r.last_round == r.rounds,
		"comebacks": won and r.knockdowns[0] > 0, "upsets": won and offer.chance < _c.upset_chance,
		"galas": won and offer.has("special") and not Specials.is_legend(offer)}
	for way: String in WAYS:
		ways[way] = ways.get(way, 0) + int(seen[way])
	if Specials.is_legend(offer):
		legend_from = steps + 1 + int(Data.specials.legend.again)
		if r.exposed > 0:
			secrets[offer.special] = true
		if won and not legends.has(offer.special):
			legends.append(offer.special)


## Vrai si ce boxeur, ou un ancien de la lignée, a trouvé le point faible d'une légende.
func knows_weakness(id: String) -> bool:
	return secrets.has(id) or lineage.any(func(entry: Dictionary) -> bool: return entry.get("secrets", {}).has(id))


## Le surnom gagné sur le ring, sans guillemets, vide au début.
static func nickname_text(id: String) -> String:
	return Life._entry(Data.life, ["nicknames"], id).get("name", "")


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
## à sa popularité, de plus en plus près du second avec le grade, sans dépasser le maximum
## du grade : une vedette gagne sa vie sur le ring.
func wage() -> float:
	var pay: float = lerpf(_typical_purse(_c.work.easy_chance), _typical_purse(_c.work.hard_chance), job().share)
	return roundf(minf(pay, job().max))


## Durée réelle d'une mission.
func shift_seconds() -> float:
	return job().seconds / tempo(prestige())


## Bourse d'un combat classé que le joueur aurait ces chances de gagner.
func _typical_purse(chance: float) -> float:
	return _popular_purse() * _risk_factor(chance)


## Le travail prend la place d'un combat : des semaines au calendrier, puis un temps de
## travail réel au lieu de la récupération. La paie tombe à la fin.
func work() -> bool:
	if not can_fight():
		return false
	shift_pay = wage()
	shift_length = shift_seconds()
	shift = shift_length
	_pass_weeks(work_weeks())
	refresh_offers()
	return true


func _end_shift() -> void:
	shift = 0.0
	var before: int = job_index()
	shifts += 1
	_count("row_shifts")
	money += shift_pay
	auto.rest()
	auto.note_start(world.rank_world(player))
	auto.note({"shifts": 1, "money": shift_pay})
	shift_ended.emit(shift_pay, job_index() > before)
	Life.step(self, {"work": 1})
	Dares.after_work(self, job_index() > before)


# --- Mérite ------------------------------------------------------------------

## Dernière place du pays qui compte pour le premier palier : dans un petit pays, être
## dixième sur douze ne demande aucun combat.
func nation_places() -> int:
	var m: Dictionary = _c.heritage.merit
	return mini(int(m.places), int(world.nation_ranking[player.country].size() * m.nation_share))


## Palier que vaut la carrière à cet instant. Les places se comptent parmi ceux qui se
## disputent la ceinture, comme pour y prétendre.
func _merit_now() -> int:
	if titles_won.world > 0:
		return 6
	var belts: PackedInt32Array = world.belts_for(player)
	var places: int = int(_c.heritage.merit.places)
	if world.title_rank(player, belts[2]) <= places:
		return 5
	if titles_won.continent > 0:
		return 4
	if world.title_rank(player, belts[1]) <= places:
		return 3
	if titles_won.nation > 0:
		return 2
	return int(world.title_rank(player, belts[0]) <= nation_places())


## Palier d'un ancien. Avant les paliers, seuls ses titres et ses meilleurs rangs sont connus.
static func merit_of(entry: Dictionary) -> int:
	if entry.has("merit"):
		return entry.merit
	var places: int = int(Data.balance.career.heritage.merit.places)
	if entry.titles.world > 0:
		return 6
	if entry.best_world <= places:
		return 5
	if entry.titles.continent > 0:
		return 4
	if entry.titles.nation > 0:
		return 2
	return int(entry.best_nation <= places)


## Meilleur palier des anciens de la lignée, 0 si aucun.
func family_merit() -> int:
	return lineage.reduce(func(best: int, entry: Dictionary) -> int: return maxi(best, merit_of(entry)), 0)


## Ce que l'élève gagnerait si la carrière s'arrêtait là, demandé par le directeur créatif :
## battre le record de la lignée paie plein, l'égaler moitié, le reste rien. Au sommet, il
## n'y a plus rien à battre : l'égaler paie plein.
func merit_bonus() -> float:
	var record: int = family_merit()
	if best_merit == 0 or best_merit < record:
		return 0.0
	return _c.heritage.merit.record if best_merit > record or best_merit == MERIT_TOP else _c.heritage.merit.equal


## places : la dernière place qui comptait dans son pays, voir nation_places().
static func merit_name(merit: int, places: int) -> String:
	var top: int = int(Data.balance.career.heritage.merit.places)
	match merit:
		1: return Lang.t("Top %d du pays") % places
		2: return Lang.t("Champion du pays")
		3: return Lang.t("Top %d du continent") % top
		4: return Lang.t("Champion du continent")
		5: return Lang.t("Top %d mondial") % top
		6: return Lang.t("Champion du monde")
	return Lang.t("Aucun palier")


## Ce qu'il reste à faire pour léguer davantage.
func merit_hint() -> String:
	var m: Dictionary = _c.heritage.merit
	var record: int = family_merit()
	var full: String = bonus_text(m.record)
	if merit_bonus() == m.record:
		return Lang.t("%s : ton élève aura %s partout, le maximum.") % [merit_name(best_merit, nation_places()), full]
	if best_merit == record:
		return Lang.t("Encore un palier pour léguer %s : %s.") % [full, merit_name(record + 1, nation_places())]
	var best: String = merit_name(record, nation_places())
	if record == MERIT_TOP:
		return Lang.t("Record de la lignée : %s. L'égaler lègue %s.") % [best, full]
	return Lang.t("Record de la lignée : %s. L'égaler lègue %s, le battre %s.") % [best, bonus_text(m.equal), full]


# --- Fin de carrière ---------------------------------------------------------

func heritage_points() -> float:
	var h: Dictionary = _c.heritage
	# Sans le bonus de prestige, qui sinon se nourrirait de lui-même.
	var total: float = peak_level / prestige_factor() * h.points_per_level
	for scope: String in titles_won:
		total += h.points[scope] * mini(titles_won[scope], 1)
	return total


## Retire le joueur du monde. La carrière suivante reprend ce monde et ces bonus.
func retire() -> Dictionary:
	Life.award(self, Life.facts(self, {"retired": 1}), true)
	var entry: Dictionary = {"name": player.full_name(), "record": player.record(), "age": int(age()),
		"titles": titles_won.duplicate(), "best_nation": best_nation_rank, "best_world": best_world_rank,
		"nemesis": nemesis().duplicate(), "look": look, "country": player.country, "style": player.style,
		"wins": player.wins, "losses": player.losses, "kos": player.kos, "shifts": shifts,
		"from": player.birth_week + int(_time.start_age * _time.weeks_per_year), "to": world.week,
		"journal": journal, "trophies": trophies, "farewell": Life.farewell(self),
		"merit": best_merit, "bonus": merit_bonus(), "places": nation_places(),
		"nickname": nickname, "legends": legends, "visits": visits, "secrets": secrets, "played": played, "timed": timed, "dares": dares.done}
	var past: Array = lineage.duplicate()
	past.append(entry)
	# Une carrière qui ne mérite rien ne lègue rien, ni bonus ni expérience d'entraîneur.
	var gained: float = heritage_points() if entry.bonus > 0.0 else 0.0
	world.retire(player)
	world.refresh()
	return {"entry": entry, "gained": gained, "coach": coach_points + gained, "lineage": past, "prestige": past.size(), "auto": auto}


# --- Sauvegarde --------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "world": world.to_dict(), "look": look, "money": money, "gear": gear,
		"training": training, "held": held, "recovery": recovery,
		"shift": shift, "shift_length": shift_length, "shift_pay": shift_pay, "shifts": shifts, "met": met, "titles": titles_won,
		"best_nation": best_nation_rank, "best_world": best_world_rank, "peak": peak_level, "merit": best_merit, "coach": coach_points,
		"lineage": lineage, "popularity": true, "prestige": true, "roles": true, "offers": offers.map(_pack_offer),
		"cards": cards, "journal": journal, "told": told, "trophies": trophies, "steps": steps, "auto": auto.to_dict(), "arrival": arrival,
		"ways": ways, "feats": feats, "nickname": nickname, "legends": legends, "visits": visits, "secrets": secrets, "legend_from": legend_from, "welcomed": welcomed,
		"deal": deal, "courted": courted, "dares": dares, "call_week": call_week, "played": played, "timed": timed, "count": count,
		"bout": {} if bout.is_empty() else {"offer": _pack_offer(bout.offer), "seed": bout.seed, "orders": bout.orders, "away": bout.get("away", 0.0)}}


## Sauvegarde du prototype à deux stats : les quatre autres reçoivent le matériel qui
## correspond à leur niveau, et l'argent revient à l'échelle des prix actuels.
func _open_all_stats() -> void:
	money *= _c.prototype_money_factor
	for i in Boxer.STAT_COUNT:
		while gear_cap(gear[i]) < player.stats[i] and upgrade_cost(i) >= 0.0:
			gear[i] += 1


## Un adversaire classé est retrouvé par son id, un adversaire de kermesse est écrit en entier.
func _pack_offer(offer: Dictionary) -> Dictionary:
	var packed: Dictionary = offer.duplicate()
	packed.boxer = offer.boxer.to_array() if offer.fair else offer.boxer.id
	return packed


static func _open_offer(from: World, packed: Dictionary) -> Dictionary:
	packed.boxer = Boxer.from_array(packed.boxer) if packed.fair else from.by_id[packed.boxer]
	_rename(packed)
	return packed


## Une affiche spéciale porte son nom dans la langue du jeu.
static func _rename(offer: Dictionary) -> void:
	if offer.has("special"):
		Specials.name_it(offer.boxer, Specials.of(offer))


## Un combat interrompu revient dans bout : à régler tout de suite, il ne se rejoue pas.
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
	career.held = d.get("held", false)
	career.recovery = d.recovery
	# Absents des sauvegardes d'avant le travail.
	career.shift = d.get("shift", 0.0)
	career.shift_length = d.get("shift_length", 0.0)
	career.shift_pay = d.get("shift_pay", 0.0)
	career.shifts = d.get("shifts", 0)
	career._read_meetings(d.met)
	career.world.known = career.met
	career.titles_won = d.titles
	career.best_nation_rank = d.best_nation
	career.best_world_rank = d.best_world
	career.peak_level = d.peak
	career.coach_points = d.coach
	career.lineage = d.lineage
	career._mend_names()
	if d.get("prototype", false):
		career._open_all_stats()
	# Un élève commencé avant le prestige reçoit son bonus tout de suite.
	if not d.get("prestige", false):
		for i in Boxer.STAT_COUNT:
			career.player.stats[i] *= career.prestige_factor()
	# Le matériel d'aujourd'hui mène moins haut que celui des premières sauvegardes.
	for i in Boxer.STAT_COUNT:
		career.player.stats[i] = minf(career.player.stats[i], career.stat_cap(i))
	# Partie commencée sans eux : les invités entrent, sans rebaptiser personne de connu.
	if career.world.guests_changed:
		career.world.welcome_guests()
	career._follow_rivals()
	# Avant la 1.5.2 : les débutants ont encore droit au premier gala, les autres l'ont dépassé.
	career.welcomed = d.get("welcomed", maxi(d.get("steps", 0), career.player.fights()) >= int(Data.specials.gala.after))
	for packed: Dictionary in d.offers:
		career.offers.append(_open_offer(career.world, packed))
	# Avant la popularité, les bourses suivaient le niveau : les affiches sont refaites.
	if not d.get("popularity", false):
		career.world.settle_reputations()
	# De même quand le monde vient de changer de courbe des niveaux, ou avant les quatre places.
	if not d.get("popularity", false) or not d.get("roles", false) or career.world.redealt:
		career.refresh_offers()
	career._update_chances()
	career.cards = d.get("cards", [])
	career.journal = d.get("journal", [])
	career.trophies = d.get("trophies", [])
	# Avant les paliers : les titres et les meilleurs rangs, pour qui a déjà gagné un combat.
	career.best_merit = d.get("merit", merit_of({"titles": d.titles, "best_nation": d.best_nation, "best_world": d.best_world}) if career.player.wins > 0 else 0)
	career.steps = d.get("steps", 0)
	career.played = d.get("played", 0.0)
	career.timed = d.get("timed", false)
	career.count = d.get("count", {})
	career.arrival = d.get("arrival", false)
	# Absents des sauvegardes d'avant les surnoms et les légendes.
	career.ways = d.get("ways", {})
	career.feats = d.get("feats", {})
	career.nickname = d.get("nickname", "")
	career.legends = d.get("legends", [])
	career.visits = d.get("visits", {})
	career.secrets = d.get("secrets", {})
	career.legend_from = d.get("legend_from", 0)
	career.auto = AutoMode.from_dict(d.get("auto", {}))
	career.call_week = d.get("call_week", -1)
	career.deal = d.get("deal", {})
	career.courted = d.get("courted", {})
	Sponsors.scout(career)
	career.dares = d.get("dares", career.dares)
	Dares.deal(career)
	if d.has("told"):
		career.told = d.told
	else:
		Life.catch_up(career)
	Life.retell(career)
	var left: Dictionary = d.get("bout", {})
	if not left.is_empty():
		career.enter(_open_offer(career.world, left.offer), false)
		career.bout.merge({"seed": left.seed, "orders": left.orders, "away": left.away}, true)
		career._play_bout(false)
	return career


## Avant la 1.6, un nom se gardait comme il était tapé : le joueur, ses anciens, leurs règnes et leurs prix.
func _mend_names() -> void:
	var before: String = player.full_name()
	# Prénom et nom ensemble : « JP Martin » n'est pas tout en majuscules.
	if Names.mend(before) != before:
		player.first_name = Names.tidy(player.first_name)
		player.last_name = Names.tidy(player.last_name)
	for entry: Dictionary in lineage + (world.history + world.awards).filter(func(row: Dictionary) -> bool: return row.get("player", false)):
		entry.name = Names.mend(entry.name)


## Remet tout ce que la carrière garde d'écrit dans la langue du jeu, après Lang.use.
func retell() -> void:
	world.retell()
	for offer in offers:
		_rename(offer)
	Life.retell(self)


## Les anciennes sauvegardes ne notaient que [combats, défaites].
func _read_meetings(saved: Dictionary) -> void:
	for id: int in saved:
		if saved[id] is Dictionary:
			met[id] = saved[id]
			continue
		var foe: Boxer = world.by_id.get(id)
		if foe != null:
			met[id] = _new_tally(foe.full_name()).merged({"fights": saved[id][0], "losses": saved[id][1],
				"won": saved[id][1] == 0, "week": world.week}, true)
