class_name Sponsors
extends RefCounted
## Les sponsors : un seul contrat à la fois, avec sa contrainte. Tout est dans data/sponsors.json.
##
## when : ce qui attire le sponsor, une fois pour la carrière. wins, fame (niveau de popularité) ou
## stat [nom, valeur].
## gain : money (part de la bourse touchée), rest (récupération en moins) ou train (rythme en plus).
## need : ce que le combat doit donner pour qu'il paie, voir _is_met. Sans need, il paie toujours.
## cost : ce que le contrat coûte à chaque combat, payé ou non : rest, weeks, fame, stat [nom, part].
## La kermesse ne compte pas : personne n'y filme.
##
## État gardé par la carrière : deal (id, left, fights, earned, last), vide sans contrat, et
## courted (id -> NEW, TOLD ou SEEN), les sponsors intéressés. look.sponsor porte le logo.

enum {NEW, TOLD, SEEN}

static var data: Dictionary = Data._load("sponsors")


static func find(id: String) -> Dictionary:
	for sponsor: Dictionary in data.list:
		if sponsor.id == id:
			return sponsor
	return {}


## Le sponsor sous contrat, vide sans contrat.
static func current(career: Career) -> Dictionary:
	return find(career.deal.get("id", ""))


# --- Se faire remarquer ------------------------------------------------------

## Note les sponsors que la carrière vient d'intéresser. Ils le restent, même si la gloire passe.
static func scout(career: Career) -> void:
	for sponsor: Dictionary in data.list:
		if not career.courted.has(sponsor.id) and _is_drawn(career, sponsor.when):
			career.courted[sponsor.id] = NEW


static func _is_drawn(career: Career, when: Dictionary) -> bool:
	if when.has("stat"):
		return career.player.stats[Data.stat_ids.find(when.stat[0])] >= when.stat[1]
	if when.has("fame"):
		return career.popularity_level() >= int(when.fame)
	return career.player.wins >= int(when.wins)


## Les sponsors intéressés à cette étape ou avant : NEW pour ceux qu'il faut encore annoncer.
static func waiting(career: Career, stage: int) -> Array:
	return data.list.filter(func(s: Dictionary) -> bool: return career.courted.get(s.id, SEEN) <= stage)


static func mark(career: Career, stage: int) -> void:
	for id: String in career.courted:
		career.courted[id] = maxi(career.courted[id], stage)


# --- Contrat -----------------------------------------------------------------

## Libre de signer ailleurs : sans contrat, ou une fois l'engagement tenu.
static func is_free(career: Career) -> bool:
	return career.bout.is_empty() and career.deal.get("left", 0) <= 0


static func can_sign(career: Career, id: String) -> bool:
	return is_free(career) and career.courted.has(id) and career.deal.get("id", "") != id


static func sign(career: Career, id: String) -> bool:
	if not can_sign(career, id):
		return false
	career.deal = {"id": id, "left": int(data.engagement), "fights": 0, "earned": 0.0, "last": {}}
	career.look.sponsor = id
	return true


static func leave(career: Career) -> bool:
	if career.deal.is_empty() or not is_free(career):
		return false
	career.deal = {}
	career.look.erase("sponsor")
	return true


## Ce que le contrat change au rythme d'entraînement d'une stat.
static func pace(career: Career, stat: int) -> float:
	if career.deal.is_empty():
		return 1.0
	var sponsor: Dictionary = current(career)
	var factor: float = 1.0 + sponsor.gain.get("train", 0.0)
	var slowed: Array = sponsor.get("cost", {}).get("stat", [])
	if not slowed.is_empty() and Data.stat_ids[stat] == slowed[0]:
		factor *= 1.0 - slowed[1]
	return factor


## Après un combat, avant que les semaines passent : la prime, la contrainte, et qui s'intéresse
## au boxeur. card : le combat, voir Career.settle. Renvoie les semaines à ajouter.
static func after_bout(career: Career, card: Dictionary, purse: float) -> int:
	scout(career)
	if career.deal.is_empty():
		return 0
	if card.offer.fair:
		career.deal.last = {}
		return 0
	var sponsor: Dictionary = current(career)
	var deal: Dictionary = career.deal
	deal.fights += 1
	deal.left = maxi(0, deal.left - 1)
	var paid: bool = _is_met(sponsor.get("need", {}), card, deal.fights)
	var prime: float = Career._round_money(purse * sponsor.gain.money) if paid and sponsor.gain.has("money") else 0.0
	career.money += prime
	deal.earned += prime
	deal.last = {"paid": paid, "prime": prime}
	var cost: Dictionary = sponsor.get("cost", {})
	career.recovery *= 1.0 + cost.get("rest", 0.0) - (sponsor.gain.get("rest", 0.0) if paid else 0.0)
	if cost.has("fame"):
		_dim(career, card.reputation[0], cost.fame)
	return int(cost.get("weeks", 0))


## Semaines que le contrat ajoute à chaque combat.
static func extra_weeks(career: Career) -> int:
	return int(0 if career.deal.is_empty() else current(career).get("cost", {}).get("weeks", 0))


static func _is_met(need: Dictionary, card: Dictionary, fights: int) -> bool:
	var r: FightEngine.Result = card.result
	var health: float = r.health[0] / Data.balance.fight_engine.health
	match need.keys()[0] if not need.is_empty() else "":
		"canvas": return r.knockdowns[0] + r.knockdowns[1] > 0
		"hurt": return health < need.hurt
		"safe": return health > need.safe
		"points": return r.method == "points"
		"ko": return r.winner == 0 and r.method != "points"
		"risk": return r.winner == 0 and card.offer.chance < need.risk
		"won": return r.winner == 0
		"turn": return fights % 2 == 1
	return true


## Retire une part de la popularité gagnée, sans passer sous ce que garantit une ceinture.
static func _dim(career: Career, before: float, share: float) -> void:
	var b: Boxer = career.player
	var least: float = Data.balance.reputation.title_floor[career.world.belts[b.belt].scope] if b.belt >= 0 else 0.0
	if b.reputation > before:
		b.reputation = maxf(lerpf(b.reputation, before, share), minf(least, b.reputation))


# --- Textes ------------------------------------------------------------------

## Ce que le sponsor apporte : « +15 % de pactole ».
static func gain_text(sponsor: Dictionary) -> String:
	var kind: String = sponsor.gain.keys()[0]
	return {"money": Lang.t("+%s de pactole"), "rest": Lang.t("Récupération %s plus courte"), "train": Lang.t("Entraînement %s plus rapide")}[kind] % _share(sponsor.gain[kind])


## La contrainte. {n} : le nombre qui va avec, pour ne l'écrire qu'une fois.
static func clause_text(sponsor: Dictionary) -> String:
	var n: Variant = sponsor.get("cost", sponsor.get("need", {})).values()[0]
	if n is Array:
		n = n[1]
	return sponsor.clause.replace("{n}", _share(n) if n < 1.0 else str(int(n)))


static func _share(part: float) -> String:
	return Lang.percent(roundi(part * 100.0))


## Ce qu'il faut pour l'intéresser.
static func when_text(career: Career, sponsor: Dictionary) -> String:
	var when: Dictionary = sponsor.when
	if when.has("stat"):
		var stat: int = Data.stat_ids.find(when.stat[0])
		return Lang.t("Il attend de toi : %s à %d (%d pour l'instant)") % [Data.stat_labels[stat].to_lower(), when.stat[1], int(career.player.stats[stat])]
	if when.has("fame"):
		return Lang.t("Il attend de toi : %s") % career.popularity_name(int(when.fame)).to_lower()
	return Lang.t("Il attend ta première victoire")


## Le dernier combat vu par le sponsor, vide s'il n'y a rien à en dire.
static func report(career: Career) -> String:
	var sponsor: Dictionary = current(career)
	if sponsor.is_empty() or career.deal.last.is_empty() or sponsor.gain.has("train"):
		return ""
	var last: Dictionary = career.deal.last
	if not last.paid:
		return Lang.t("%s : %s") % [sponsor.name, sponsor.miss]
	return Lang.t("%s : %s") % [sponsor.name, "+" + career.cash(last.prime) if last.prime > 0.0 else gain_text(sponsor).to_lower()]
