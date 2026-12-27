class_name Life
extends RefCounted
## La vie autour du ring : événements, étapes de carrière et trophées de la lignée. Tout est
## dans data/life.json. Rien ne demande un choix : une carte raconte, l'effet est déjà appliqué.
##
## `when` compare des faits (voir facts) à un minimum, `below` à une valeur à ne pas atteindre ;
## toutes les conditions doivent tenir.
## Effets : money en part d'une paie, fame et rest en multiplicateurs de la popularité et de la
## récupération, train en minutes d'entraînement offertes. Les argents s'annulent à peu près.

## Listes de life.json dont une ligne du carnet peut venir.
const TOLD: Array[String] = ["milestones", "events", "nicknames"]
const CONTEXT: Array[String] = ["fight", "work", "won", "lost", "ko_won", "ko_lost", "underdog", "payback",
	"gala_lost", "switches", "health", "seconds", "retired"]
## Hors d'un combat : ni à bout de forces, ni expédié.
const UNFOUGHT: Dictionary = {"health": 1.0, "seconds": INF}


## Après un combat ou une mission : étapes, trophées, puis parfois un imprévu.
static func step(career: Career, context: Dictionary) -> void:
	career.steps += 1
	var known: Dictionary = facts(career, context)
	var quiet: bool = true
	for entry: Dictionary in Data.life.milestones:
		if not career.told.has(entry.id) and holds(entry, known):
			career.told[entry.id] = true
			_tell(career, entry)
			quiet = false
	for entry: Dictionary in Data.life.nicknames:
		if not career.told.has(entry.id) and holds(entry, known):
			# Un seul à la fois : le dernier gagné est celui qu'on crie.
			career.told[entry.id] = true
			career.nickname = entry.id
			_tell(career, entry)
			quiet = false
			break
	award(career, known)
	# Le premier gala ne coûte rien : pas d'imprévu non plus.
	if quiet and not context.get("free", false) and career.steps > int(Data.life.first_after) and career.world.rng.randf() < Data.life.chance:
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


## Applique l'effet et renvoie ce qui a changé, voir say_effects : [genre, valeur].
static func _apply(career: Career, entry: Dictionary) -> Array:
	var said: Array = []
	if entry.has("money"):
		var sum: float = maxf(-floorf(career.money), roundf(career.wage() * entry.money))
		career.money += sum
		if sum != 0.0:
			said.append(["money", sum])
	if entry.has("fame"):
		var b: Boxer = career.player
		var least: float = Data.balance.reputation.title_floor[career.world.belts[b.belt].scope] if b.belt >= 0 else 0.0
		b.reputation = clampf(b.reputation * entry.fame, minf(least, b.reputation), 100.0)
		said.append(["fame", entry.fame])
	if entry.has("rest") and career.recovery > 0.0:
		career.recovery *= entry.rest
		said.append(["rest", entry.rest])
	if entry.has("train") and career._train_for(entry.train):
		said.append(["train", entry.train])
	return said


static func say_effects(career: Career, effects: Array) -> String:
	var said: PackedStringArray = []
	for effect: Array in effects:
		match effect[0]:
			"money":
				said.append(("+" if effect[1] > 0.0 else "-") + career.cash(absf(effect[1])))
			"fame":
				said.append(Lang.t("Popularité en hausse") if effect[1] >= 2.0 else Lang.t("Popularité en légère hausse" if effect[1] > 1.0 else "Popularité en légère baisse"))
			"rest":
				said.append(Lang.t("Récupération offerte") if effect[1] == 0.0 else Lang.t("Récupération plus courte" if effect[1] < 1.0 else "Récupération plus longue"))
			"train":
				said.append(Lang.t("%d minutes d'entraînement gagnées") % effect[1])
	return ". ".join(said)


static func _tell(career: Career, entry: Dictionary, effects: Array = []) -> void:
	var foes: Array[Boxer] = career.rivals()
	var line: Dictionary = {"id": entry.id, "art": entry.art, "week": career.world.week, "age": int(career.age()),
		"words": {"rival": foes[0].full_name() if not foes.is_empty() else "",
			"coach": career.lineage[-1].name if not career.lineage.is_empty() else ""}}
	_write(line, entry)
	career.journal.append(line)
	if career.journal.size() > int(Data.life.journal_kept):
		career.journal.remove_at(0)
	_show(career, line.merged({"effects": effects, "effect": say_effects(career, effects), "trophy": false}))


## Écrit une ligne du carnet dans la langue du jeu. Un nom absent devient « ton rival ».
static func _write(line: Dictionary, entry: Dictionary) -> void:
	var words: Dictionary = {"rival": line.words.rival if line.words.rival != "" else Lang.t("ton rival"),
		"coach": line.words.coach if line.words.coach != "" else Lang.t("ton entraîneur")}
	line.title = Gazette.fill(entry.title, words)
	line.text = Gazette.fill(entry.text, words)


## Récrit les carnets de la lignée et les cartes en attente dans la langue du jeu.
static func retell(career: Career) -> void:
	retell_journals(career.lineage)
	_retell_lines(career.journal)
	for card: Dictionary in career.cards:
		if card.has("dare"):
			Dares.retell(career, card)
			continue
		if card.trophy:
			var trophy: Dictionary = trophy_of(card.id)
			if not trophy.is_empty():
				card.merge({"title": trophy.name, "text": trophy_text(career, trophy)}, true)
			continue
		_retell_lines([card])
		if card.has("effects"):
			card.effect = say_effects(career, card.effects)


static func retell_journals(past: Array) -> void:
	for ancestor: Dictionary in past:
		_retell_lines(ancestor.get("journal", []))


static func _retell_lines(lines: Array) -> void:
	for line: Dictionary in lines:
		if not line.has("words"):
			_recover(line)
		var entry: Dictionary = _entry(Data.life, TOLD, line.id)
		if line.has("words") and not entry.is_empty():
			_write(line, entry)


## Les carnets d'avant l'anglais n'ont que leur texte français : on y retrouve les noms.
static func _recover(line: Dictionary) -> void:
	var entry: Dictionary = _entry(Data.read("life", "fr"), ["milestones", "events"], line.id)
	var words: Dictionary = {"rival": "", "coach": ""}
	if entry.is_empty() or not Gazette.unfill(entry.title, line.title, words) or not Gazette.unfill(entry.text, line.text, words):
		return
	line.words = {"rival": "" if words.rival == "ton rival" else words.rival, "coach": "" if words.coach == "ton entraîneur" else words.coach}


static func _entry(book: Dictionary, lists: Array[String], id: String) -> Dictionary:
	for list in lists:
		for entry: Dictionary in book[list]:
			if entry.id == id:
				return entry
	return {}


## Tous les trophées, les secrets à la fin.
static func all_trophies() -> Array:
	return Data.life.trophies + Data.hidden.trophies


static func trophy_of(id: String) -> Dictionary:
	return _entry({"all": all_trophies()}, ["all"], id)


static func is_hidden(trophy: Dictionary) -> bool:
	return trophy.has("hint")


## Les trophées secrets que la lignée a trouvés, le plus rare d'abord.
static func found(career: Career) -> Array:
	var won: Dictionary = room(career)
	var list: Array = Data.hidden.trophies.filter(func(t: Dictionary) -> bool: return won.has(t.id))
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rare > b.rare)
	return list


## Ce qu'il faut faire pour un trophée ; un secret trouvé n'a que son mot. {sum} : la somme demandée, en monnaie du pays.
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
		known[key] = context.get(key, UNFOUGHT.get(key, 0))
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
	for way: String in Career.WAYS:
		known[way] = career.ways.get(way, 0)
	for feat: String in Career.FEATS:
		known[feat] = career.feats.get(feat, 0)
	known.sardines = int(career.deal.get("id", "") == "sardines" and career.deal.left <= 0)
	var beaten: Dictionary = {}
	for id: String in career.legends + career.lineage.reduce(func(all: Array, e: Dictionary) -> Array: return all + e.get("legends", []), []):
		beaten[id] = true
	known.merge({"legends": career.legends.size(), "all_legends": beaten.size()})
	for scope: String in titles:
		known["%s_titles" % scope] = career.titles_won[scope]
		known["all_%s_titles" % scope] = titles[scope]
	return known


static func holds(entry: Dictionary, known: Dictionary) -> bool:
	for key: String in entry.get("when", {}):
		if known[key] < entry.when[key]:
			return false
	for key: String in entry.get("below", {}):
		if known[key] >= entry.below[key]:
			return false
	return true


## Le bilan d'un ancien, dans la langue du jeu.
static func record_of(entry: Dictionary) -> String:
	var t: PackedInt32Array = tally(entry)
	return Boxer.tally_text(t[0], t[1], t[2])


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
	for trophy: Dictionary in all_trophies():
		if won.has(trophy.id) or not holds(trophy, known):
			continue
		career.trophies.append({"id": trophy.id, "week": career.world.week, "age": int(career.age())})
		if not silent:
			_show_trophy(career, trophy)


static func _show_trophy(career: Career, trophy: Dictionary) -> void:
	_show(career, {"id": trophy.id, "art": trophy.shape, "title": trophy.name, "text": trophy_text(career, trophy), "effect": "", "trophy": true, "hidden": is_hidden(trophy)})


## Un secret gagné en raccrochant n'a plus de camp où s'afficher : l'élève trouve la carte.
static func see_off(career: Career) -> void:
	if career.lineage.is_empty():
		return
	for won: Dictionary in career.lineage[-1].get("trophies", []):
		var trophy: Dictionary = trophy_of(won.id)
		if trophy.get("when", {}).has("retired"):
			_show_trophy(career, trophy)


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
