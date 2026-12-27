class_name UpdateCheck
extends HTTPRequest
## Le jeu téléchargé regarde, une fois par lancement, si une version plus récente est sortie sur itch.io.
## Il lit web/released.json, tenu à la main sur main : l'essai en ligne sur github.io n'y est pas annoncé.
## Rien n'est envoyé, et sans réseau ou devant une réponse bizarre, rien ne se passe.

signal found

const SOURCE: String = "https://raw.githubusercontent.com/Menather/boxe-idle/main/web/released.json"
const WAIT_SECONDS: float = 10.0
const MOST_BYTES: int = 4096

## La version à télécharger ; vide, rien à dire.
static var newer: String = ""
## Le joueur a répondu à UpdatePanel, au moins jusqu'au prochain lancement.
static var told: bool = false
static var _asked: bool = false


## Les seuls jeux qui se téléchargent : la page web est toujours à jour.
static func platform() -> String:
	for id: String in ["windows", "android"]:
		if OS.has_feature(id) and not OS.has_feature("web") and not OS.has_feature("editor"):
			return id
	return ""


## À appeler une fois dans l'arbre ; la réponse sert jusqu'à la fermeture du jeu.
func ask() -> void:
	if _asked or platform() == "":
		return
	_asked = true
	fetch(SOURCE, platform())


func fetch(url: String, id: String) -> void:
	timeout = WAIT_SECONDS
	body_size_limit = MOST_BYTES
	request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		if result == RESULT_SUCCESS and code == 200:
			newer = read(body.get_string_from_utf8(), id, ProjectSettings.get_setting("application/config/version"))
		if newer != "":
			found.emit(), CONNECT_ONE_SHOT)
	request(url)


## La version sortie pour cet appareil, si elle est plus récente que celle qui tourne ; sinon, vide.
static func read(body: String, id: String, current: String) -> String:
	var json: JSON = JSON.new()
	if json.parse(body) != OK or not json.data is Dictionary:
		return ""
	var said: Variant = json.data.get(id)
	if not said is String:
		return ""
	var there: PackedInt32Array = _numbers(said)
	var here: PackedInt32Array = _numbers(current)
	if there.is_empty() or here.is_empty():
		return ""
	for i in 3:
		if there[i] != here[i]:
			return said if there[i] > here[i] else ""
	return ""


## « 1.10.2 » : trois nombres, pour que 1.10 passe après 1.9. Vide pour tout le reste.
static func _numbers(version: String) -> PackedInt32Array:
	var numbers: PackedInt32Array = []
	var shape: RegExMatch = RegEx.create_from_string("^(\\d{1,4})\\.(\\d{1,4})\\.(\\d{1,4})$").search(version)
	if shape != null:
		for i in 3:
			numbers.append(int(shape.get_string(i + 1)))
	return numbers
