class_name Dares
extends RefCounted
## Les défis de carrière, tout est dans data/dares.json. Trois sont à l'affiche ; un défi relevé paie
## sa petite récompense et laisse la place au suivant possible, dans l'ordre du fichier. Chacun une
## fois par carrière, ou par lignée avec `once`.
##
## `needs` compte les combats et missions dont les faits (voir _facts) atteignent `when` et restent
## sous `below`, à partir du jour où le défi est posé. `climb` compte des places au classement, depuis
## la plus mauvaise de ce jour ; `room` est le rang qu'il faut encore avoir devant soi pour le proposer.
## Récompenses : money en part d'une paie, fame en points de popularité, rest pour la récupération.
##
## Career.dares : open, la liste des défis à l'affiche ({id, counts} ou {id, belt, from, now}), et
## done, les ids relevés.

static var data: Dictionary = Data._load("dares")


static func find(id: String) -> Dictionary:
	for dare: Dictionary in data.list:
		if dare.id == id:
			return dare
	return {}


## Les défis à l'affiche, dans l'ordre où ils ont été posés.
static func shown(career: Career) -> Array:
	return career.dares.open


static func is_done(career: Career, id: String) -> bool:
	return id in career.dares.done


## Remplit les places libres avec les prochains défis possibles.
static func deal(career: Career) -> void:
	for dare: Dictionary in data.list:
		if shown(career).size() >= int(data.shown):
			return
		if not is_done(career, dare.id) and not shown(career).any(func(o: Dictionary) -> bool: return o.id == dare.id) and _is_possible(career, dare):
			shown(career).append(_open(career, dare))


static func _is_possible(career: Career, dare: Dictionary) -> bool:
	if dare.get("once", false) and career.lineage.any(func(entry: Dictionary) -> bool: return dare.id in entry.get("dares", [])):
		return false
	match dare.id:
		"gala": return not career.welcomed
		"sponsor": return not career.courted.is_empty() or not career.deal.is_empty()
		"grade": return career.shifts_to_promotion() > 0
	return not dare.has("climb") or _ladder(career, dare) >= 0


static func _open(career: Career, dare: Dictionary) -> Dictionary:
	if dare.has("climb"):
		var belt: int = _ladder(career, dare)
		var rank: int = _rank(career, belt)
		return {"id": dare.id, "belt": belt, "from": rank, "now": rank}
	var counts: Array = []
	counts.resize(dare.needs.size())
	counts.fill(0)
	return {"id": dare.id, "counts": counts}


## Le classement à remonter : son pays, sinon son continent, sinon le monde. -1 en haut de tous.
static func _ladder(career: Career, dare: Dictionary) -> int:
	for belt in career.world.belts_for(career.player):
		if _rank(career, belt) >= int(dare.room):
			return belt
	return -1


static func _rank(career: Career, belt: int) -> int:
	match career.world.belts[belt].scope:
		"nation": return career.world.rank_nation(career.player)
		"continent": return career.world.rank_continent(career.player)
	return career.world.rank_world(career.player)


# --- Progrès -----------------------------------------------------------------

## Un combat vient d'être réglé. card : voir Career.bout ; sponsored : un sponsor sur le short.
## Renvoie les cartes des défis relevés.
static func after_bout(career: Career, card: Dictionary, sponsored: bool) -> Array:
	var r: FightEngine.Result = card.result
	var won: bool = r.winner == 0
	return _step(career, {"won": int(won), "ranked": int(not card.offer.fair), "ko_won": int(won and r.method != "points"), "gala": int(card.offer.has("special") and not Specials.is_legend(card.offer)),
		"switches": Career._switches(card.orders), "brave": int(card.orders.all(func(o: Array) -> bool: return o[1] != "careful")),
		"odds": roundi(card.offer.chance * 100.0), "health": r.health[0] / Data.balance.fight_engine.health, "sponsored": int(sponsored)})


## Une mission vient de finir.
static func after_work(career: Career, promoted: bool) -> void:
	_step(career, {"promoted": int(promoted)})


static func _step(career: Career, known: Dictionary) -> Array:
	var cards: Array = []
	for open: Dictionary in shown(career).duplicate():
		var dare: Dictionary = find(open.id)
		if dare.has("climb"):
			open.now = _rank(career, open.belt)
			open.from = maxi(open.from, open.now)
		else:
			for i in dare.needs.size():
				open.counts[i] = mini(open.counts[i] + int(_holds(dare.needs[i], known)), int(dare.needs[i].times))
		if progress(open) >= 1.0:
			cards.append(_finish(career, open, dare))
	deal(career)
	return cards


static func _holds(need: Dictionary, known: Dictionary) -> bool:
	for key: String in need.when:
		if known.get(key, 0) < need.when[key]:
			return false
	for key: String in need.get("below", {}):
		if known.get(key, INF) >= need.below[key]:
			return false
	return true


static func _finish(career: Career, open: Dictionary, dare: Dictionary) -> Dictionary:
	shown(career).erase(open)
	career.dares.done.append(dare.id)
	var effects: Array = _pay(career, dare.reward)
	var card: Dictionary = {"id": dare.id, "dare": true, "art": dare.art, "trophy": false, "effects": effects}.merged(_words(career, dare, effects))
	Life._show(career, card)
	return card


static func _words(career: Career, dare: Dictionary, effects: Array) -> Dictionary:
	return {"title": dare.name, "text": Lang.t("« %s »") % dare.done, "effect": Life.say_effects(career, effects)}


## Une carte en attente, dans la langue du jeu.
static func retell(career: Career, card: Dictionary) -> void:
	card.merge(_words(career, find(card.id), card.effects), true)


## Donne la récompense et renvoie ce qui a changé, au format de Life.say_effects.
static func _pay(career: Career, reward: Dictionary) -> Array:
	if reward.has("fame"):
		career.player.reputation = minf(100.0, career.player.reputation + reward.fame)
		return [["fame", 2.0]]
	if reward.has("rest") and career.recovery > 0.0:
		career.recovery = 0.0
		return [["rest", 0.0]]
	# Rien à soigner, après le premier gala par exemple : un pactole à la place.
	var sum: float = _sum(career, reward.get("money", 1.0))
	career.money += sum
	return [["money", sum]]


static func _sum(career: Career, share: float) -> float:
	return Career._round_money(career.wage() * share)


# --- Textes ------------------------------------------------------------------

## Chemin parcouru, de 0 à 1.
static func progress(open: Dictionary) -> float:
	var dare: Dictionary = find(open.id)
	if dare.has("climb"):
		return clampf((open.from - open.now) / float(dare.climb), 0.0, 1.0)
	var done: float = 0.0
	var total: float = 0.0
	for i in dare.needs.size():
		done += open.counts[i]
		total += dare.needs[i].times
	return done / total


## Où en est le défi : « 1 / 3 », ou « K.-O. 0 / 1 » quand il ne manque que cela. Vide s'il se fait d'un coup.
static func progress_text(open: Dictionary) -> String:
	var dare: Dictionary = find(open.id)
	if dare.has("climb"):
		return "%d / %d" % [clampi(open.from - open.now, 0, int(dare.climb)), int(dare.climb)]
	if dare.needs.size() == 1 and int(dare.needs[0].times) == 1:
		return ""
	for i in dare.needs.size():
		if open.counts[i] < int(dare.needs[i].times):
			return ("%s %d / %d" % [dare.needs[i].get("label", ""), open.counts[i], int(dare.needs[i].times)]).strip_edges()
	return ""


static func goal_text(career: Career, open: Dictionary) -> String:
	var goal: String = find(open.id).goal
	return goal.replace("{place}", career.among(open.belt)) if open.has("belt") else goal


static func reward_text(career: Career, dare: Dictionary) -> String:
	if dare.reward.has("fame"):
		return Lang.t("Popularité en hausse")
	if dare.reward.has("rest"):
		return Lang.t("Récupération offerte")
	return "+" + career.cash(_sum(career, dare.reward.money))
