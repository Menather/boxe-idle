class_name FightFormula
extends RefCounted
## Formule rapide : probabilité de victoire. Ses poids sont ajustés sur le moteur
## détaillé par tools/calibrate.gd, pour que les chances affichées soient vraies.

static var _weights: PackedFloat32Array = PackedFloat32Array(Data.balance.fight_formula.weights)
static var _style_bonus: float = Data.balance.fight_formula.style_bonus
## L'aura du tenant : une ceinture se prend, elle ne se ramasse pas.
static var _holder_bonus: float = Data.balance.fight_formula.holder_bonus


static func advantage(a: Boxer, b: Boxer) -> float:
	var sum: float = 0.0
	for i in Boxer.STAT_COUNT:
		sum += _weights[i] * (a.stats[i] - b.stats[i])
	return sum + _style_bonus * style_edge(a, b)


## holder : 0 si a défend sa ceinture, 1 si c'est b, -1 sinon.
static func win_chance(a: Boxer, b: Boxer, holder: int = -1) -> float:
	var edge: float = 0.0 if holder < 0 else (_holder_bonus if holder == 0 else -_holder_bonus)
	return 1.0 / (1.0 + exp(-advantage(a, b) - edge))


## 1 si le style de a domine celui de b, -1 pour l'inverse, 0 sinon.
static func style_edge(a: Boxer, b: Boxer) -> int:
	if Data.style_beats[a.style] == b.style:
		return 1
	if Data.style_beats[b.style] == a.style:
		return -1
	return 0


static func ko_chance(winner: Boxer, loser: Boxer) -> float:
	var c: Dictionary = Data.balance.fight_formula
	return clampf(c.ko_base + c.ko_per_point * (winner.stats[0] - loser.stats[5]), 0.05, 0.9)
