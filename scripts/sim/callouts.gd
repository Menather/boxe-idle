class_name Callouts
extends RefCounted
## Provoquer un boxeur du classement, demandé par le directeur créatif : il accepte ou non, sur un
## tirage dont les chances s'affichent avant. Nombres et répliques dans data/callouts.json. Une
## provocation toutes les `every_weeks`, acceptée ou non. Le mode auto n'en lance jamais.
##
## Un combat accepté rejoint Career.offers avec `called`, la semaine où il expire : il survit aux
## changements d'affiches (Career.refresh_offers) jusque-là.

static var data: Dictionary = Data._load("callouts")


## Ceinture que ce boxeur mettrait en jeu, -1 si aucune : celle d'un autre pays, ou une plus
## petite que la sienne, n'intéresse pas le joueur.
static func stake(career: Career, foe: Boxer) -> int:
	if foe.belt < 0 or not foe.belt in career.world.belts_for(career.player):
		return -1
	return foe.belt if career.world.can_challenge(career.player, foe.belt) else -1


## Ce qui pèse sur sa réponse, chacun de 0 à 1 : weak, le joueur est trop faible ; strong, trop
## fort ; unknown, trop peu connu à côté de lui.
static func _doubts(career: Career, foe: Boxer) -> Dictionary:
	var gap: float = foe.level() - career.player.level()
	var fame: float = maxf(0.0, foe.reputation - career.player.reputation)
	# Un champion ne risque sa ceinture que face à quelqu'un de son niveau : une génération trop tôt, c'est non.
	var reach: Array = data.belt_weaker if stake(career, foe) >= 0 else data.weaker
	return {"weak": 1.0 - clampf(inverse_lerp(reach[0], reach[1], gap), 0.0, 1.0),
		"strong": lerpf(1.0, data.stronger_least, clampf(inverse_lerp(data.stronger[0], data.stronger[1], -gap), 0.0, 1.0)),
		"unknown": pow(clampf(1.0 - fame / data.fame_reach, 0.0, 1.0), data.fame_power)}


## Chances qu'il accepte, au centième comme à l'écran : zéro affiché veut dire zéro, et la moindre
## chance se voit.
static func chance(career: Career, foe: Boxer) -> float:
	var doubts: Dictionary = _doubts(career, foe)
	var value: float = data.most * doubts.weak * doubts.strong * doubts.unknown * lerpf(data.unknown_share, 1.0, career.player.reputation / 100.0)
	value *= data.belt if stake(career, foe) >= 0 else 1.0
	return maxf(0.01, snappedf(value, 0.01)) if value > 0.0 else 0.0


## Chances de le battre, sa ceinture comprise.
static func win_chance(career: Career, foe: Boxer) -> float:
	return FightFormula.win_chance(career.player, foe, 1 if stake(career, foe) >= 0 else -1)


## Semaines avant de pouvoir provoquer à nouveau.
static func weeks_left(career: Career) -> int:
	return maxi(0, career.call_week + int(data.every_weeks) - career.world.week) if career.call_week >= 0 else 0


## Le combat accepté qui attend encore, vide sinon.
static func pending(career: Career) -> Dictionary:
	for offer in career.offers:
		if offer.has("called"):
			return offer
	return {}


## Pourquoi le joueur ne peut pas provoquer ce boxeur maintenant, vide s'il peut.
static func obstacle(career: Career, foe: Boxer) -> String:
	var waiting: Dictionary = pending(career)
	if not waiting.is_empty():
		return Lang.t("%s t'attend déjà : le combat est dans l'onglet Combats.") % waiting.boxer.full_name()
	if career.offers.any(func(o: Dictionary) -> bool: return o.boxer == foe):
		return Lang.t("Inutile : il est déjà dans l'onglet Combats.")
	var left: int = weeks_left(career)
	if left > 0:
		return Lang.t("Prochaine provocation dans %d semaine%s.") % [left, Lang.s(left)]
	if chance(career, foe) <= 0.0:
		return Lang.t("Aucune chance : il est bien trop fort pour toi.") if _doubts(career, foe).weak <= _doubts(career, foe).unknown else Lang.t("Aucune chance : il est bien trop connu pour toi.")
	return ""


## Provoque un boxeur. Renvoie accepted et line, sa réponse ; vide si c'est impossible.
static func call_out(career: Career, foe: Boxer) -> Dictionary:
	if foe.is_player or not career.bout.is_empty() or obstacle(career, foe) != "":
		return {}
	var accepted: bool = career.world.rng.randf() < chance(career, foe)
	var lines: Array = data.accepts if accepted else data.refusals[_mood(career, foe)]
	career.call_week = career.world.week
	if accepted:
		_sign(career, foe, career.world.week + int(data.stands_weeks))
	return {"accepted": accepted, "line": lines[(foe.id + career.world.week) % lines.size()]}


## La raison qui pèse le plus fait la réplique.
static func _mood(career: Career, foe: Boxer) -> String:
	var doubts: Dictionary = _doubts(career, foe)
	var worst: String = "weak"
	for mood: String in doubts:
		if doubts[mood] < doubts[worst]:
			worst = mood
	if doubts[worst] < data.mood_under:
		return worst
	return "champion" if stake(career, foe) >= 0 else "any"


static func _sign(career: Career, foe: Boxer, until: int) -> void:
	career._add_offer(foe, stake(career, foe))
	var offer: Dictionary = career.offers.pop_back()
	offer.called = until
	career.offers.push_front(offer)


## Remet le combat accepté en tête des nouvelles affiches, sauf s'il a expiré, si l'adversaire a
## raccroché ou s'il est déjà proposé. Une ceinture gagnée ou perdue entre-temps change le contrat.
static func carry(career: Career, offer: Dictionary) -> void:
	if not stands(career, offer):
		return
	if offer.belt == stake(career, offer.boxer):
		offer.rival = career.is_rival(offer.boxer.id)
		career.offers.push_front(offer)
	else:
		_sign(career, offer.boxer, offer.called)


static func stands(career: Career, offer: Dictionary) -> bool:
	return not offer.is_empty() and career.world.week < offer.called and career.world.by_id.has(offer.boxer.id) \
		and not career.offers.any(func(o: Dictionary) -> bool: return o.boxer == offer.boxer)


## Le combat a eu lieu : le contrat est rempli.
static func close(career: Career, foe: Boxer) -> void:
	var offer: Dictionary = pending(career)
	if not offer.is_empty() and offer.boxer.id == foe.id:
		career.offers.erase(offer)
