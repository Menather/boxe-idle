class_name Specials
extends RefCounted
## Les affiches hors du monde, tout est dans data/specials.json. Un gala, pour rire et pour la
## bourse : un ours, un robot, le facteur. Une légende, un seul combat gagné par carrière, avec un
## point faible à découvrir : une consigne du coin (voir weak dans FightEngine.simulate).
##
## Leur niveau suit celui du joueur : `chance` est ce qu'il a de gagner le jour où l'affiche est
## posée, `stats` la silhouette des forces et des faiblesses autour de ce niveau.


static func foes(kind: String) -> Array:
	return Data.specials[kind].foes


static func find(id: String) -> Dictionary:
	for foe: Dictionary in foes("gala") + foes("legend"):
		if foe.id == id:
			return foe
	return {}


static func of(offer: Dictionary) -> Dictionary:
	return find(offer.special) if offer.has("special") else {}


static func is_legend(offer: Dictionary) -> bool:
	return of(offer).has("weak")


## Le gala du moment, vide la plupart du temps : une fois par tranche de `every` combats ou
## missions, chacun son tour. Ne touche pas au hasard du monde.
static func gala_now(career: Career) -> Dictionary:
	var g: Dictionary = Data.specials.gala
	if not career.welcomed:
		return _first(career)
	if career.steps < int(g.after):
		return {}
	var salt: int = absi(hash([career.player.first_name, career.player.birth_week]))
	var lap: int = career.steps / int(g.every)
	if career.steps % int(g.every) != absi(hash([salt, lap])) % int(g.every):
		return {}
	return g.foes[(salt + lap) % g.foes.size()]


## Le premier gala d'une carrière, pour rire dès le début : gratuit, il attend d'être disputé.
## Jamais le même que le gala suivant.
static func _first(career: Career) -> Dictionary:
	var g: Dictionary = Data.specials.gala
	if career.player.fights() < int(g.first.fights) and career.steps < int(g.after):
		return {}
	var salt: int = absi(hash([career.player.first_name, career.player.birth_week]))
	var next: Dictionary = g.foes[(salt + 1) % g.foes.size()]
	for i in g.first.foes.size():
		var id: String = g.first.foes[(salt + i) % g.first.foes.size()]
		if id != next.id:
			return find(id)
	return {}


## Vrai pour le premier gala : ni semaines, ni récupération, ni défaite au compteur.
static func is_free(offer: Dictionary) -> bool:
	return offer.get("free", false)


## La prochaine légende à battre, dès que le joueur est assez connu. Vide s'il n'y en a pas.
static func legend_now(career: Career) -> Dictionary:
	if career.steps < maxi(int(Data.specials.legend.after), career.legend_from):
		return {}
	for foe: Dictionary in foes("legend"):
		if not career.legends.has(foe.id):
			return foe if career.player.reputation >= foe.from else {}
	return {}


## L'affiche complète, au format de Career.offers.
static func offer(career: Career, foe: Dictionary) -> Dictionary:
	var rules: Dictionary = Data.specials["legend" if foe.has("weak") else "gala"]
	var b: Boxer = _build(career, foe)
	var purse: float = Career._round_money(career._popular_purse() * career._risk_factor(foe.chance) * rules.purse)
	var free: bool = not career.welcomed and foe.has("first")
	return {"boxer": b, "free": free, "chance": FightFormula.win_chance(career.player, b), "belt": -1, "holder": -1, "fair": true, "special": foe.id,
		"purse": purse, "purse_loss": Career._round_money(purse * rules.loss), "weeks": 0 if free else int(rules.weeks), "risk": career.risk_of(b), "rival": false}


static func _build(career: Career, foe: Dictionary) -> Boxer:
	var b: Boxer = Boxer.new()
	b.id = -1
	b.country = career.player.country
	# Même style que le joueur : seuls ses chiffres et son point faible comptent.
	b.style = career.player.style
	b.birth_week = career.world.week - int(foe.age * Data.balance.time.weeks_per_year)
	b.reputation = foe.fame
	name_it(b, foe)
	var level: float = career.player.level()
	var k: float = clampf(level / Data.specials.scale.full_level, Data.specials.scale.least, 1.0)
	for i in Boxer.STAT_COUNT:
		b.stats[i] = maxf(1.0, level + foe.stats[i] * k)
	# Tout monte ou descend ensemble, jusqu'aux chances voulues.
	var weight: float = Data.balance.fight_formula.weights.reduce(func(sum: float, w: float) -> float: return sum + w, 0.0)
	var wanted: float = log(foe.chance / (1.0 - foe.chance))
	for turn in 4:
		var shift: float = (FightFormula.advantage(career.player, b) - wanted) / weight
		for i in Boxer.STAT_COUNT:
			b.stats[i] = maxf(1.0, b.stats[i] + shift)
	return b


## Son nom dans la langue du jeu.
static func name_it(b: Boxer, foe: Dictionary) -> void:
	b.first_name = foe.name.get_slice(" ", 0)
	b.last_name = foe.name.trim_prefix(b.first_name).strip_edges()
	b.nickname = foe.title


static func look(foe: Dictionary) -> Dictionary:
	return foe.look.merged({"color": 1, "skin": 1})


## Une réplique de `list` (before, won, lost, hints, found), la même tant que rien n'a bougé.
static func line(career: Career, foe: Dictionary, list: String) -> String:
	var lines: Array = foe[list].lines
	return lines[(career.steps / 3 + career.prestige()) % lines.size()]


## Ce que la lignée a vécu avec chacun : id -> [victoires, défaites]. Avant la 1.6, seules les
## légendes battues ou percées à jour ont laissé une trace.
static func visits(career: Career) -> Dictionary:
	var all: Dictionary = {}
	for page: Dictionary in career.lineage + [{"visits": career.visits, "legends": career.legends, "secrets": career.secrets}]:
		var seen: Dictionary = page.get("visits", {})
		for id: String in seen:
			var tally: Array = all.get_or_add(id, [0, 0])
			tally[0] += seen[id][0]
			tally[1] += seen[id][1]
		for id: String in page.get("legends", []):
			if not seen.has(id):
				all.get_or_add(id, [0, 0])[0] += 1
		for id: String in page.get("secrets", {}):
			all.get_or_add(id, [0, 0])
	return all
