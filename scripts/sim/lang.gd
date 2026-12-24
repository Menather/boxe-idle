class_name Lang
extends RefCounted
## Langue du jeu : français ou anglais. Le français est écrit dans le code et dans data/,
## l'anglais dans data/en/ : ui.json pour les textes du code, puis un calque par fichier.
## Au premier lancement, la langue du navigateur ou de Windows ; ensuite, le choix du joueur.
## `-- --lang=en` ou `--lang=fr` l'impose, pour les outils et les captures.

const CODES: Array[String] = ["fr", "en"]
const LABELS: Dictionary = {"fr": "Français", "en": "English"}
## La page de chargement lit le même choix avant que le jeu démarre (web/shell.template.html).
const WEB_KEY: String = "one-round-lang"
const FILE: String = "user://langue.txt"

## Un autre fichier pour les tests ; vide, FILE.
static var path: String
## Sans valeur de départ : Data peut demander la langue avant que cette classe soit prête.
static var code: String:
	get:
		if code == "":
			code = _detect()
		return code
## Textes demandés en anglais et absents de ui.json, pour les tests.
static var missing: Dictionary = {}
static var _words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/en/ui.json"))


static func _detect() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lang=") and arg.get_slice("=", 1) in CODES:
			return arg.get_slice("=", 1)
	var kept: String = FileAccess.get_file_as_string(_file()) if FileAccess.file_exists(_file()) else ""
	return kept if kept in CODES else guess(OS.get_locale_language())


static func _file() -> String:
	return FILE if path == "" else path


## Les arguments d'un outil, sans celui de la langue.
static func args() -> PackedStringArray:
	return Array(OS.get_cmdline_user_args()).filter(func(arg: String) -> bool: return not arg.begins_with("--lang="))


## Le français aux francophones, l'anglais à tous les autres.
static func guess(language: String) -> String:
	return "fr" if language == "fr" else "en"


## Change la langue des textes de data/. Qui tient une carrière appelle aussi Career.retell().
static func use(next: String) -> void:
	if next != code:
		code = next
		Data.retell()


## Le choix du joueur : appliqué et retenu.
static func choose(next: String) -> void:
	use(next)
	var file: FileAccess = FileAccess.open(_file(), FileAccess.WRITE)
	if file != null:
		file.store_string(next)
		file.close()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { localStorage.setItem('%s', '%s') } catch (e) {}" % [WEB_KEY, next])


## Un texte écrit en français dans le code, dans la langue du jeu.
static func t(french: String) -> String:
	if code == "fr" or french == "":
		return french
	if not _words.has(french):
		missing[french] = true
	return _words.get(french, french)


# --- Règles de chaque langue --------------------------------------------------

## Marque du pluriel : « 0 place » en français, "0 places" en anglais.
static func s(count: int) -> String:
	return "s" if count > 1 or (count == 0 and code == "en") else ""


static func cap(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## Virgule ou point décimal.
static func decimal(text: String) -> String:
	return text.replace(".", ",") if code == "fr" else text


static func percent(value: int) -> String:
	return t("%d %%") % value


## 1er ou 1re, 2e ; 1st, 2nd, 3rd.
static func ordinal(n: int, feminine: bool = false) -> String:
	if code == "fr":
		return ("1re" if feminine else "1er") if n == 1 else "%de" % n
	var tail: String = "th" if n % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
	return "%d%s" % [n, tail]


## Où l'on est classé : « de France », "in France". place : un pays ou un continent.
static func among(place: Dictionary) -> String:
	return place.of if code == "fr" else "in " + place.get("in", place.name)
