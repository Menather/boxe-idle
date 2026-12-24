class_name Money
extends RefCounted
## Montants dans la monnaie du pays. Le jeu compte tout en euros : seul l'affichage est
## converti, au cours fixe de data/currencies.json, donc l'équilibrage est le même partout.

const NBSP: String = "\u00a0"
## À partir d'ici, on écrit en millions, puis en milliards : un combat coréen reste lisible.
const MILLION: float = 1e6
const BILLION: float = 1e9


static func of(country: int) -> Dictionary:
	return Data.currencies[Data.countries[country].currency]


## Un montant en euros, tel qu'on l'écrit dans ce pays. Toujours arrondi vers le bas : on
## n'affiche jamais plus que ce que l'on a.
static func text(euros: float, country: int) -> String:
	var currency: Dictionary = of(country)
	# Le petit ajout rattrape les flottants : 100 × 1,1 doit rester 110.
	var value: float = euros * currency.rate + 1e-6
	var number: String
	if value >= BILLION:
		number = _short(value / BILLION) + NBSP + "Md"
	elif value >= MILLION:
		number = _short(value / MILLION) + NBSP + "M"
	elif currency.rate < 1.0 and value < 1000.0 and value - floorf(value) >= 0.01:
		number = ("%.2f" % (floorf(value * 100.0) / 100.0)).replace(".", ",")
	else:
		number = _spaced(floorf(value))
	return number + NBSP + currency.sign


## Quatre chiffres utiles, sans zéros inutiles : 1,234 ou 98,5.
static func _short(value: float) -> String:
	var decimals: int = maxi(0, 3 - int(floorf(log(value) / log(10.0) + 1e-9)))
	var step: float = pow(10.0, decimals)
	var digits: String = str(int(floorf(value * step + 1e-6))).pad_zeros(decimals + 1)
	var tail: String = digits.right(decimals).rstrip("0") if decimals > 0 else ""
	return _spaced(floorf(value + 1e-6)) + ("," + tail if tail != "" else "")


static func _spaced(value: float) -> String:
	var digits: String = "%.0f" % value
	var out: String = ""
	while digits.length() > 3:
		out = NBSP + digits.right(3) + out
		digits = digits.left(-3)
	return digits + out
