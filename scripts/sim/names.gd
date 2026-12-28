class_name Names
extends RefCounted
## Noms des boxeurs : les prénoms et noms les plus portés de chaque pays (data/names.json).
##
## Un pays a une ou plusieurs listes, quand plusieurs langues s'y côtoient (`names` de
## data/countries.json). Prénom et nom sortent toujours de la même.

## Les noms de l'ancienne liste, que portent encore des boxeurs des parties commencées avant
## la 1.5.1. Ils ne servent plus qu'aux codes de sauvegarde. Ne jamais y toucher.
static var _before: Dictionary = {}


## Ce qui sépare deux mots d'un nom : la lettre qui suit prend une majuscule.
const BREAKS: String = " -'’‘.\"(«"


## Un nom tapé par le joueur, avec ses majuscules : « jean-paul O'NEIL mcgregor » devient
## « Jean-Paul O'Neil McGregor ». Autant de lettres qu'avant, donc le curseur ne bouge pas.
static func tidy(typed: String) -> String:
	var out: String = ""
	var start: int = 0
	for i in typed.length():
		var letter: String = typed[i]
		if BREAKS.contains(letter):
			start = i + 1
		var capital: bool = i == start or (i == start + 2 and out.substr(start) == "Mc")
		out += letter.to_upper() if capital else letter.to_lower()
	return out


## Pour une partie d'avant la 1.6 : le nom resté tout en minuscules ou tout en majuscules est
## repris. Les autres ne bougent pas, un nom tiré au hasard garde son « van der ».
static func mend(old: String) -> String:
	return tidy(old) if old == old.to_lower() or old == old.to_upper() else old


## [prénom, nom] d'un boxeur de ce pays. worn : ce que portent déjà ses compatriotes, à éviter
## tant qu'il reste du choix. Tire deux nombres au hasard, jamais plus : le monde n'en dépend pas.
static func draw(country: int, rng: RandomNumberGenerator, worn: Dictionary = {}) -> PackedStringArray:
	var ids: Array = Data.countries[country].names
	var first: int = rng.randi()
	var last: int = rng.randi()
	var total: int = 0
	for id: String in ids:
		total += Data.names.pools[id].last.size()
	last %= total
	for id: String in ids:
		var pool: Dictionary = Data.names.pools[id]
		if last < pool.last.size():
			return [_free(pool.first, first % pool.first.size(), worn), _free(pool.last, last, worn)]
		last -= pool.last.size()
	return ["", ""]


## Le nom tiré, ou le premier suivant que personne ne porte.
static func _free(list: Array, from: int, worn: Dictionary) -> String:
	for i in list.size():
		var name_: String = list[(from + i) % list.size()]
		if not worn.has(name_):
			return name_
	return list[from]


## Listes d'un pays pour un code de sauvegarde : l'ancienne d'abord, puis celles d'aujourd'hui.
static func shelves(country: int) -> Array:
	if _before.is_empty():
		_before = Data.read("names_before", "fr")
	var row: Dictionary = Data.countries[country]
	var lists: Array = row.names.map(func(id: String) -> Dictionary: return Data.names.pools[id])
	if _before.countries.has(row.id):
		lists.push_front(_before.pools[_before.countries[row.id]])
	else:
		lists.push_front({"first": [], "last": []})
	return lists


## Numéro de chaque nom d'un pays, "first" ou "last" : place dans sa liste × nombre de listes +
## numéro de la liste. Un nom ajouté à la fin d'une liste ne décale donc aucun numéro.
static func numbers(country: int, key: String) -> Dictionary:
	var lists: Array = shelves(country)
	var found: Dictionary = {}
	for k in lists.size():
		for i in lists[k][key].size():
			if not found.has(lists[k][key][i]):
				found[lists[k][key][i]] = i * lists.size() + k
	return found


## Le nom qui porte ce numéro. old : un code d'avant la 1.5.1, sur l'ancienne liste seule.
static func at(lists: Array, key: String, number: int, old: bool) -> String:
	var list: Array = lists[0 if old else number % lists.size()][key]
	return "" if list.is_empty() else list[(number if old else number / lists.size()) % list.size()]
