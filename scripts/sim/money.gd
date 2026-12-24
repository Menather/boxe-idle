class_name Money
extends RefCounted
## Montants dans la monnaie du pays. Le jeu compte tout en euros : seul l'affichage est
## converti, au cours fixe de data/currencies.json, donc l'équilibrage est le même partout.

const NBSP: String = "\u00a0"
## Symboles qui passent devant le montant en anglais.
const LEADING: Array[String] = ["€", "£", "$", "¥"]
## Au-delà de cinq chiffres, on abrège : milliers, millions, milliards, puis billions (T).
## Pour chacun : à partir de combien, l'unité, la lettre.
const SCALES: Array = [[1e12, 1e12, "T"], [1e9, 1e9, "Md"], [1e6, 1e6, "M"], [1e5, 1e3, "K"]]


static func of(country: int) -> Dictionary:
	return Data.currencies[Data.countries[country].currency]


## Un montant en euros, tel qu'on l'écrit dans ce pays. Toujours arrondi vers le bas : on
## n'affiche jamais plus que ce que l'on a. En anglais, les symboles passent devant : €1,234.
static func text(euros: float, country: int) -> String:
	var currency: Dictionary = of(country)
	# Le petit ajout rattrape les flottants : 100 × 1,1 doit rester 110.
	var value: float = euros * currency.rate + 1e-6
	var number: String
	var scale: int = SCALES.find_custom(func(s: Array) -> bool: return value >= s[0])
	if scale >= 0:
		var letter: String = "B" if SCALES[scale][2] == "Md" and Lang.code == "en" else SCALES[scale][2]
		number = _short(value / SCALES[scale][1]) + ("" if Lang.code == "en" else NBSP) + letter
	elif currency.rate < 1.0 and value < 1000.0 and value - floorf(value) >= 0.01:
		number = Lang.decimal("%.2f" % (floorf(value * 100.0) / 100.0))
	else:
		number = _spaced(floorf(value))
	if Lang.code == "en" and currency.sign.right(1) in LEADING:
		return currency.sign + number
	return number + NBSP + currency.sign


## Trois chiffres utiles, sans zéros inutiles : 1,23 ou 98,5.
static func _short(value: float) -> String:
	var decimals: int = maxi(0, 2 - int(floorf(log(value) / log(10.0) + 1e-9)))
	var step: float = pow(10.0, decimals)
	var digits: String = str(int(floorf(value * step + 1e-6))).pad_zeros(decimals + 1)
	var tail: String = digits.right(decimals).rstrip("0") if decimals > 0 else ""
	return _spaced(floorf(value + 1e-6)) + (Lang.decimal(".") + tail if tail != "" else "")


static func _spaced(value: float) -> String:
	var digits: String = "%.0f" % value
	var out: String = ""
	while digits.length() > 3:
		out = ("," if Lang.code == "en" else NBSP) + digits.right(3) + out
		digits = digits.left(-3)
	return digits + out
