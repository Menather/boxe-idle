class_name AutoMode
extends RefCounted
## Mode auto : enchaîne combats et travail, et plus tard les achats, à la place du joueur. Réglages
## (combats dès la première carrière, entraînement d'abord, puis achats et travail après des retraites)
## gardés d'un boxeur à l'autre ; nombres dans balance.json > auto. Une seconde est ici une
## vraie seconde : ni le rythme de la lignée ni la vitesse de test ne la raccourcissent.

var on: bool = false
## Chances minimales pour accepter un combat, en pour cent.
var chance: int = int(Data.balance.auto.chance.start)
var buying: bool = false
## Attend que toutes les stats soient au plafond du matériel avant de combattre.
var patient: bool = false
## Entre plusieurs affiches possibles : l'adversaire le mieux classé, sinon la mieux payée.
var climbing: bool = false
## Dernière étape annoncée au joueur, voir step(). -1 : il ne connaît pas encore l'auto.
var told: int = -1
## Secondes avant que l'auto ait le droit de lancer un combat.
var wait: float = 0.0
## Bilan depuis le dernier lancement : fights, wins, shifts, money, from (rang mondial
## au départ), et folded, posé par AutoTally. Vide tant que rien n'est fini. Il s'efface quand le joueur reprend la main,
## et n'est pas sauvegardé : une séance finit avec le jeu.
var session: Dictionary = {}
## Vraies secondes de la séance.
var lasted: float = 0.0

var _shop_wait: float = 0.0


## Finir l'entraînement avant de combattre.
static func patience_unlocked(career: Career) -> bool:
	return career.prestige() >= int(Data.balance.auto.train_from_prestige)


## Acheter le matériel, et travailler faute de combat : l'un ne va pas sans l'autre.
static func buying_unlocked(career: Career) -> bool:
	return career.prestige() >= int(Data.balance.auto.buy_from_prestige)


func is_buying(career: Career) -> bool:
	return on and works(career)


## Il ne part travailler que s'il dépense aussi : sinon il enchaînerait les missions pour rien,
## sans jamais devenir plus fort.
func works(career: Career) -> bool:
	return buying and buying_unlocked(career)


func launch() -> void:
	on = true
	clear_session()
	told = maxi(told, 0)
	wait = Data.balance.auto.launch_seconds


func pause() -> void:
	on = false


## Avant de régler un combat ou une mission : la séance commence, ou s'efface si l'auto est arrêté.
func note_start(rank: int) -> void:
	if not on:
		clear_session()
	elif session.is_empty():
		session = {"fights": 0, "wins": 0, "shifts": 0, "money": 0.0, "from": rank}


func clear_session() -> void:
	session = {}
	lasted = 0.0


## Ajoute à la séance ce que le combat ou la mission vient de donner.
func note(gains: Dictionary) -> void:
	if session.is_empty():
		return
	for key: String in gains:
		session[key] += gains[key]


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


## Une légende se bat à la main : son point faible demande de changer de consigne.
func takes(offer: Dictionary) -> bool:
	return accepts(offer) and not Specials.is_legend(offer)


## Le combat que l'auto choisirait. Vide si aucune affiche ne passe la barre.
## Une ceinture se défend juste avant l'échéance : quand le combat ou la mission d'après la
## ferait perdre par abandon, même si le prétendant est sous la barre.
func pick(career: Career) -> Dictionary:
	var best: Dictionary = _favorite(career)
	if best.is_empty() and not works(career):
		return best
	var weeks: int = career.work_weeks() if best.is_empty() else career.longest_weeks(best)
	if career.player.belt >= 0 and weeks >= career.defense_weeks_left():
		for offer in career.offers:
			if offer.holder == 0:
				return offer
	return best


## Le boxeur que le joueur a provoqué d'abord, une nouvelle ceinture, puis l'affiche que le joueur préfère : la mieux payée, ou le
## mieux classé. Sans classement (gala, kermesse), une affiche passe alors en dernier.
func _favorite(career: Career) -> Dictionary:
	var best: Dictionary = {}
	var top: Array = []
	for offer in career.offers:
		if not takes(offer):
			continue
		var rank: int = -1000000 if offer.fair else -career.world.rank_world(offer.boxer)
		var score: Array = [int(offer.has("called")), int(offer.belt >= 0 and offer.holder != 0), rank if climbing else 0, offer.purse]
		if best.is_empty() or score > top:
			best = offer
			top = score
	return best


## Vrai quand le combat attend la fin de l'entraînement.
func is_training(career: Career) -> bool:
	return patient and patience_unlocked(career) and not career.all_capped()


## Vrai si un combat ou une mission partira dès la fin du compte à rebours.
func is_coming(career: Career) -> bool:
	return not is_training(career) and (works(career) or not pick(career).is_empty())


## Vrai quand l'auto n'a rien à faire et que seul le joueur peut le débloquer.
func is_stuck(career: Career) -> bool:
	return on and not is_training(career) and not works(career) and pick(career).is_empty()


## Les meilleures chances du moment, en pour cent, sans compter les légendes.
static func best_chance(career: Career) -> int:
	var best: int = 0
	for offer in career.offers:
		if not Specials.is_legend(offer):
			best = maxi(best, roundi(offer.chance * 100.0))
	return best


## Fait passer le temps du camp. Renvoie le combat à lancer, ou un dictionnaire vide.
func next_fight(career: Career, seconds: float) -> Dictionary:
	if not on:
		return {}
	wait = maxf(0.0, wait - seconds)
	return pick(career) if _is_ready(career) else {}


## Vrai quand aucune affiche ne passe la barre : autant gagner sa vie en attendant mieux.
func should_work(career: Career) -> bool:
	return on and works(career) and _is_ready(career) and pick(career).is_empty()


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


## Étape atteinte, en retraites : 0 pour les combats, puis l'entraînement d'abord, puis les achats et le travail.
## -1 tant que le joueur n'a pas livré ses premiers combats à la main.
func step(career: Career) -> int:
	if buying_unlocked(career):
		return int(Data.balance.auto.buy_from_prestige)
	if patience_unlocked(career):
		return int(Data.balance.auto.train_from_prestige)
	return 0 if career.prestige() > 0 or career.player.fights() >= int(Data.balance.auto.intro_after_fights) else -1


## Ce qu'il faut annoncer au joueur : « fights », « train », « buy », ou rien.
func news(career: Career) -> String:
	var reached: int = step(career)
	if reached <= told:
		return ""
	return "fights" if reached == 0 else ("buy" if buying_unlocked(career) else "train")


func to_dict() -> Dictionary:
	return {"on": on, "chance": chance, "buying": buying, "patient": patient, "climbing": climbing, "told": told}


static func from_dict(d: Dictionary) -> AutoMode:
	var auto: AutoMode = AutoMode.new()
	auto.on = d.get("on", false)
	auto.chance = d.get("chance", auto.chance)
	auto.buying = d.get("buying", false)
	auto.patient = d.get("patient", false)
	auto.climbing = d.get("climbing", false)
	# Avant, l'auto n'existait qu'après deux retraites, et seule son annonce était notée.
	var before: int = d.get("announced", 0)
	auto.told = d.get("told", before if before > 0 else -1)
	auto.rest()
	return auto
