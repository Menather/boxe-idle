class_name Data
extends RefCounted
## Accès aux fichiers de data/. Aucune valeur d'équilibrage ne vit dans le code.

static var balance: Dictionary = _load("balance")
static var styles: Array = _load("styles")
static var equipment: Dictionary = _load("equipment")
static var work: Dictionary = _load("work")
static var rivals: Dictionary = _load("rivals")
static var news: Dictionary = _load("news")
static var life: Dictionary = _load("life")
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
	var text: String = FileAccess.get_file_as_string("res://data/%s.json" % file)
	var parsed: Variant = JSON.parse_string(text)
	assert(parsed != null, "Fichier de données illisible : %s" % file)
	return parsed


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
