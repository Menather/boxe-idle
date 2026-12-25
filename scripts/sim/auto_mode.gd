class_name AutoMode
extends RefCounted
## Mode auto : enchaîne combats et travail, et plus tard les achats, à la place du joueur. Réglages
## (combats dès la première carrière, version complète et achats après des retraites)
## gardés d'un boxeur à l'autre ; nombres dans balance.json > auto. Une seconde est ici une
## vraie seconde : ni le rythme de la lignée ni la vitesse de test ne la raccourcissent.

var on: bool = false
## Chances minimales pour accepter un combat, en pour cent.
var chance: int = int(Data.balance.auto.chance.start)
var buying: bool = false
## Attend que toutes les stats soient au plafond du matériel avant de combattre.
var patient: bool = false
## Dernière étape annoncée au joueur, voir step(). -1 : il ne connaît pas encore l'auto.
var told: int = -1
## Secondes avant que l'auto ait le droit de lancer un combat.
var wait: float = 0.0

var _shop_wait: float = 0.0


## Version complète : finir l'entraînement d'abord, et travailler faute de combat. Avant,
## l'auto ne sait que combattre, et attend quand aucune affiche ne passe la barre.
static func full_unlocked(career: Career) -> bool:
	return career.prestige() >= int(Data.balance.auto.full_from_prestige)


static func buying_unlocked(career: Career) -> bool:
	return career.prestige() >= int(Data.balance.auto.buy_from_prestige)


func is_buying(career: Career) -> bool:
	return on and buying and buying_unlocked(career)


func launch() -> void:
	on = true
	told = maxi(told, 0)
	wait = Data.balance.auto.launch_seconds


func pause() -> void:
	on = false


## Laisse au joueur le temps de dépenser ce qu'il vient de gagner.
func rest() -> void:
	wait = Data.balance.auto.pause_seconds
	_shop_wait = Data.balance.auto.buy_seconds


## Monte ou descend la barre d'un cran.
func shift_chance(steps: int) -> void:
	var c: Dictionary = Data.balance.auto.chance
	chance = clampi(chance + steps * int(c.step), int(c.min), int(c.max))


## Compare le nombre affiché : 60 % à l'écran passe une barre à 60 %.
func accepts(offer: Dictionary) -> bool:
	return roundi(offer.chance * 100.0) >= chance


## Le combat que l'auto choisirait : un titre d'abord, puis la plus grosse bourse. Vide si
## aucune affiche ne passe la barre.
func pick(career: Career) -> Dictionary:
	var best: Dictionary = {}
	for offer in career.offers:
		# Une légende se bat à la main : son point faible demande de changer de consigne.
		if not accepts(offer) or Specials.is_legend(offer):
			continue
		var title: bool = offer.belt >= 0
		if best.is_empty() or (title and best.belt < 0) or (title == (best.belt >= 0) and offer.purse > best.purse):
			best = offer
	return best


## Vrai quand le combat attend la fin de l'entraînement.
func is_training(career: Career) -> bool:
	return patient and full_unlocked(career) and not career.all_capped()


## Vrai si un combat ou une mission partira dès la fin du compte à rebours.
func is_coming(career: Career) -> bool:
	return not is_training(career) and (full_unlocked(career) or not pick(career).is_empty())


## Fait passer le temps du camp. Renvoie le combat à lancer, ou un dictionnaire vide.
func next_fight(career: Career, seconds: float) -> Dictionary:
	if not on:
		return {}
	wait = maxf(0.0, wait - seconds)
	return pick(career) if _is_ready(career) else {}


## Vrai quand aucune affiche ne passe la barre : autant gagner sa vie en attendant mieux.
func should_work(career: Career) -> bool:
	return on and full_unlocked(career) and _is_ready(career) and pick(career).is_empty()


func _is_ready(career: Career) -> bool:
	return wait <= 0.0 and career.can_fight() and not is_training(career)


## Achète le niveau suivant le moins cher, un à la fois. Renvoie la stat équipée, ou -1.
func shop(career: Career, seconds: float) -> int:
	if not is_buying(career):
		return -1
	_shop_wait -= seconds
	if _shop_wait > 0.0:
		return -1
	_shop_wait = Data.balance.auto.buy_seconds
	var stat: int = career.cheapest_upgrade()
	return stat if stat >= 0 and career.buy(stat) else -1


## Étape atteinte, en retraites : 0 pour les combats, puis la version complète, puis les achats.
## -1 tant que le joueur n'a pas livré ses premiers combats à la main.
func step(career: Career) -> int:
	if buying_unlocked(career):
		return int(Data.balance.auto.buy_from_prestige)
	if full_unlocked(career):
		return int(Data.balance.auto.full_from_prestige)
	return 0 if career.prestige() > 0 or career.player.fights() >= int(Data.balance.auto.intro_after_fights) else -1


## Ce qu'il faut annoncer au joueur : « fights », « full », « buy », ou rien.
func news(career: Career) -> String:
	var reached: int = step(career)
	if reached <= told:
		return ""
	return "fights" if reached == 0 else ("buy" if buying_unlocked(career) else "full")


func to_dict() -> Dictionary:
	return {"on": on, "chance": chance, "buying": buying, "patient": patient, "told": told}


static func from_dict(d: Dictionary) -> AutoMode:
	var auto: AutoMode = AutoMode.new()
	auto.on = d.get("on", false)
	auto.chance = d.get("chance", auto.chance)
	auto.buying = d.get("buying", false)
	auto.patient = d.get("patient", false)
	# Avant, l'auto n'existait qu'après deux retraites, et seule son annonce était notée.
	var before: int = d.get("announced", 0)
	auto.told = d.get("told", before if before > 0 else -1)
	auto.rest()
	return auto
