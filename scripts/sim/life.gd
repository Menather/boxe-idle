class_name Life
extends RefCounted
## La vie autour du ring : événements, étapes de carrière et trophées de la lignée. Tout est
## dans data/life.json. Rien ne demande un choix : une carte raconte, l'effet est déjà appliqué.
##
## `when` compare des faits (voir facts) à un minimum ; toutes les conditions doivent tenir.
## Effets : money en part d'une paie, fame et rest en multiplicateurs de la popularité et de la
## récupération, train en minutes d'entraînement offertes. Les argents s'annulent à peu près.

const CONTEXT: Array[String] = ["fight", "work", "won", "lost", "ko_won", "ko_lost", "underdog", "payback"]


## Après un combat ou une mission : étapes, trophées, puis parfois un imprévu.
static func step(career: Career, context: Dictionary) -> void:
	career.steps += 1
	var known: Dictionary = facts(career, context)
	var quiet: bool = true
	for entry: Dictionary in Data.life.milestones:
		if not career.told.has(entry.id) and holds(entry, known):
			career.told[entry.id] = true
			_tell(career, entry, "")
			quiet = false
	award(career, known)
	if quiet and career.steps > int(Data.life.first_after) and career.world.rng.randf() < Data.life.chance:
		_surprise(career, known)


## Un imprévu parmi ceux que la lignée a le moins vus.
static func _surprise(career: Career, known: Dictionary) -> void:
	var seen: Dictionary = {}
	for page: Array in [career.journal] + career.lineage.map(func(e: Dictionary) -> Array: return e.get("journal", [])):
		for line: Dictionary in page:
			seen[line.id] = seen.get(line.id, 0) + 1
	var pool: Array = []
	var fewest: int = 9999
	for entry: Dictionary in Data.life.events:
		var count: int = seen.get(entry.id, 0)
		if count > fewest or not holds(entry, known):
			continue
		if count < fewest:
			fewest = count
			pool.clear()
		pool.append(entry)
	if pool.is_empty():
		return
	var picked: Dictionary = pool[career.world.rng.randi() % pool.size()]
	_tell(career, picked, _apply(career, picked))


## Applique l'effet et renvoie ce qu'il faut en dire, vide si rien n'a changé.
static func _apply(career: Career, entry: Dictionary) -> String:
	var said: PackedStringArray = []
	if entry.has("money"):
		var sum: float = maxf(-floorf(career.money), roundf(career.wage() * entry.money))
		career.money += sum
		if sum != 0.0:
			said.append(("+" if sum > 0.0 else "-") + career.cash(absf(sum)))
	if entry.has("fame"):
		var b: Boxer = career.player
		var least: float = Data.balance.reputation.title_floor[career.world.belts[b.belt].scope] if b.belt >= 0 else 0.0
		b.reputation = clampf(b.reputation * entry.fame, minf(least, b.reputation), 100.0)
		said.append("Popularité en légère %s" % ("hausse" if entry.fame > 1.0 else "baisse"))
	if entry.has("rest") and career.recovery > 0.0:
		career.recovery *= entry.rest
		said.append("Récupération plus %s" % ("courte" if entry.rest < 1.0 else "longue"))
	if entry.has("train") and career._train_for(entry.train):
		said.append("%d minutes d'entraînement gagnées" % entry.train)
	return ". ".join(said)


static func _tell(career: Career, entry: Dictionary, effect: String) -> void:
	var foes: Array[Boxer] = career.rivals()
	var words: Dictionary = {"rival": foes[0].full_name() if not foes.is_empty() else "ton rival",
		"coach": career.lineage[-1].name if not career.lineage.is_empty() else "ton entraîneur"}
	var line: Dictionary = {"id": entry.id, "art": entry.art, "title": Gazette.fill(entry.title, words),
		"text": Gazette.fill(entry.text, words), "week": career.world.week, "age": int(career.age())}
	career.journal.append(line)
	if career.journal.size() > int(Data.life.journal_kept):
		career.journal.remove_at(0)
	_show(career, line.merged({"effect": effect, "trophy": false}))


## Ce qu'il faut faire pour un trophée. {sum} : la somme demandée, en monnaie du pays.
static func trophy_text(career: Career, trophy: Dictionary) -> String:
	return trophy.text.replace("{sum}", career.cash(trophy.when.get("money", 0.0)))


static func _show(career: Career, card: Dictionary) -> void:
	career.cards.append(card)
	if career.cards.size() > int(Data.life.queue):
		career.cards.remove_at(0)


# --- Faits -------------------------------------------------------------------

## Ce qu'on peut dire de la carrière et de la lignée, pour les conditions.
static func facts(career: Career, context: Dictionary = {}) -> Dictionary:
	var b: Boxer = career.player
	var known: Dictionary = {}
	for key in CONTEXT:
		known[key] = context.get(key, 0)
	var best_reign: int = 0
	var best_world_reign: int = 0
	var reigns: Array[Dictionary] = career.world.history.filter(func(r: Dictionary) -> bool: return r.id == b.id)
	if b.belt >= 0:
		reigns.append({"belt": b.belt, "defenses": career.world.belts[b.belt].defenses})
	for reign in reigns:
		best_reign = maxi(best_reign, reign.defenses)
		if career.world.belts[reign.belt].scope == "world":
			best_world_reign = maxi(best_world_reign, reign.defenses)
	var same_foe: int = 0
	for id: int in career.met:
		same_foe = maxi(same_foe, career.met[id].fights)
	var past_kos: int = 0
	var titles: Dictionary = career.titles_won.duplicate()
	for entry: Dictionary in career.lineage:
		past_kos += tally(entry)[2]
		for scope: String in titles:
			titles[scope] += int(entry.titles[scope])
	known.merge({"wins": b.wins, "losses": b.losses, "kos": b.kos, "streak": maxi(0, b.streak), "loss_streak": maxi(0, -b.streak),
		"age": career.age(), "fame": b.reputation, "money": career.money, "shifts": career.shifts, "prestige": career.prestige(),
		"belt": career.world.belt_tier(b.belt) if b.belt >= 0 else -1, "rivals": career.rivals().size(), "same_foe": same_foe,
		"best_reign": best_reign, "best_world_reign": best_world_reign, "best_stat": Array(b.stats).max(),
		"full_gear": int(range(Boxer.STAT_COUNT).all(func(i: int) -> bool: return career.upgrade_cost(i) < 0.0)),
		"awards": career.world.awards.filter(func(a: Dictionary) -> bool: return a.id == b.id).size(),
		"all_kos": b.kos + past_kos})
	for scope: String in titles:
		known["%s_titles" % scope] = career.titles_won[scope]
		known["all_%s_titles" % scope] = titles[scope]
	return known


static func holds(entry: Dictionary, known: Dictionary) -> bool:
	for key: String in entry.get("when", {}):
		if known[key] < entry.when[key]:
			return false
	return true


## Victoires, défaites et K.-O. d'un ancien. Les premiers n'ont que leur bilan écrit.
static func tally(entry: Dictionary) -> PackedInt32Array:
	if entry.has("wins"):
		return [entry.wins, entry.losses, entry.kos]
	var found: PackedInt32Array = []
	for part in entry.record.replace("(", "").split(" "):
		if part.is_valid_int():
			found.append(int(part))
	return found


# --- Trophées ----------------------------------------------------------------

## Trophées de toute la lignée : id -> name (le gagnant), age.
static func room(career: Career) -> Dictionary:
	var won: Dictionary = {}
	for entry: Dictionary in career.lineage + [{"name": career.player.full_name(), "trophies": career.trophies}]:
		for trophy: Dictionary in entry.get("trophies", []):
			won[trophy.id] = {"name": entry.name, "age": trophy.age}
	return won


## Remet les trophées mérités, une seule fois par lignée.
static func award(career: Career, known: Dictionary = facts(career), silent: bool = false) -> void:
	var won: Dictionary = room(career)
	for trophy: Dictionary in Data.life.trophies:
		if won.has(trophy.id) or not holds(trophy, known):
			continue
		career.trophies.append({"id": trophy.id, "week": career.world.week, "age": int(career.age())})
		if not silent:
			_show(career, {"id": trophy.id, "art": trophy.shape, "title": trophy.name, "text": trophy_text(career, trophy), "effect": "", "trophy": true})


## Carrière commencée avant tout ceci : le passé est rangé sans défilé de cartes.
static func catch_up(career: Career) -> void:
	var known: Dictionary = facts(career, {"fight": 1, "ko_lost": int(career.player.losses > 0)})
	for entry: Dictionary in Data.life.milestones:
		if holds(entry, known):
			career.told[entry.id] = true
	award(career, known, true)


## Le mot de la fin, selon la carrière.
static func farewell(career: Career) -> String:
	var known: Dictionary = facts(career)
	for entry: Dictionary in Data.life.farewells:
		if holds(entry, known):
			return entry.lines[absi(hash(career.player.full_name())) % entry.lines.size()]
	return ""
