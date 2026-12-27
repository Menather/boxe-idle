class_name Data
extends RefCounted
## Accès aux fichiers de data/. Aucune valeur d'équilibrage ne vit dans le code.
## Les textes suivent la langue du jeu : ceux de data/en/ se posent sur les français.

## Fichiers déjà lus, partagés : changer de langue change leurs textes sur place.
static var _books: Dictionary = {}
## Textes de l'autre langue -> ceux de la langue du jeu, voir twin().
static var _twins: Dictionary = {}
static var balance: Dictionary = _load("balance")
static var styles: Array = _load("styles")
static var equipment: Dictionary = _load("equipment")
static var work: Dictionary = _load("work")
static var rivals: Dictionary = _load("rivals")
static var press: Dictionary = _load("press")
static var news: Dictionary = _load("news")
static var life: Dictionary = _load("life")
## Les trophées secrets : `mark` est leur repère, `rare` leur rang, 1 pour le plus courant.
static var hidden: Dictionary = _load("hidden")
static var specials: Dictionary = _load("specials")
static var geography: Dictionary = _load("countries")
static var currencies: Dictionary = _load("currencies")
static var names: Dictionary = _load("names")
static var countries: Array = geography.countries
static var continents: Array = geography.continents
static var stat_ids: Array = balance.stats.ids
static var stat_labels: Array = balance.stats.labels
## Index du continent de chaque pays, et du style battu par chaque style.
static var continent_of: PackedInt32Array = _index_continents()
static var style_beats: PackedInt32Array = _index_styles()
## Outils de test : cachés aux joueurs, ouverts par `-- --atelier` (tools/release.sh).
static var workshop: bool = balance.test.enabled or "--atelier" in OS.get_cmdline_user_args()


static func _load(file: String) -> Variant:
	if not _books.has(file):
		_books[file] = read(file, "fr")
		if Lang.code != "fr":
			_lay(_books[file], read(file, Lang.code))
	return _books[file]


## Un fichier tel qu'écrit dans une langue : complet en français, les textes seuls en anglais.
## Vide si rien n'est à traduire.
static func read(file: String, language: String) -> Variant:
	var path: String = "res://data/%s.json" % (file if language == "fr" else language + "/" + file)
	if language != "fr" and not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed != null, "Fichier de données illisible : %s" % path)
	return parsed


## Remet tous les textes déjà lus dans la langue du jeu.
static func retell() -> void:
	for file: String in _books:
		_lay(_books[file], read(file, Lang.code))
	_twins.clear()


## Pose les textes de words sur book, sans toucher au reste.
static func _lay(book: Variant, words: Variant) -> void:
	for key: Variant in (words if words is Dictionary else range(mini(words.size(), book.size()))):
		if words[key] is String:
			book[key] = words[key]
		elif (words[key] is Dictionary or words[key] is Array) and (book is Array or book.has(key)):
			_lay(book[key], words[key])


## Un surnom, un métier ou un mot d'adieu gardé par une sauvegarde, peut-être dans l'autre
## langue. Un texte inconnu revient tel quel.
static func twin(text: String) -> String:
	if _twins.is_empty():
		var other: String = "en" if Lang.code == "fr" else "fr"
		var from: Array = _kept_texts(read("names", other), read("life", other))
		var to: Array = _kept_texts(names, life)
		for i in from.size():
			_twins[from[i]] = to[i]
	return _twins.get(text, text)


static func _kept_texts(names_: Dictionary, life_: Dictionary) -> Array:
	var texts: Array = names_.nicknames.duplicate()
	texts.append_array(names_.fair.map(func(who: String) -> String: return who.get_slice(", ", 1)))
	for entry: Dictionary in life_.farewells:
		texts.append_array(entry.lines)
	return texts


## À qui est une ceinture, par son numéro dans World.belts : « du monde », « de France ».
static func belt_of(index: int) -> String:
	if index == 0:
		return Lang.t("du monde")
	return continents[index - 1].of if index <= continents.size() else countries[index - 1 - continents.size()].of


static func _index_continents() -> PackedInt32Array:
	var ids: Array = continents.map(func(c: Dictionary) -> String: return c.id)
	var result: PackedInt32Array = []
	for country: Dictionary in countries:
		result.append(ids.find(country.continent))
	return result


static func _index_styles() -> PackedInt32Array:
	var ids: Array = styles.map(func(s: Dictionary) -> String: return s.id)
	var result: PackedInt32Array = []
	for style: Dictionary in styles:
		result.append(ids.find(style.beats))
	return result
