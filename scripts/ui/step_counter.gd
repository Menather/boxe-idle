class_name StepCounter
extends HTTPRequest
## Compte, sans savoir qui joue, combien de parties atteignent chaque étape. Le jeu envoie la version
## où la partie a commencé et le nom de l'étape, rien d'autre, à counter/worker.js.
## Seules comptent les parties commencées ici depuis cette version : Career.count, vide pour les autres.
## Une partie est toute une lignée. Une étape part après la précédente ; un envoi raté se retente plus tard,
## et le joueur n'en voit rien. Jamais compté : la bêta, l'atelier, l'éditeur et les outils.

## Une étape vient d'être comptée : à enregistrer, pour ne jamais la compter deux fois.
signal counted

const STEPS: Array[String] = ["start", "fight", "min5", "min15", "min30", "gala", "dare", "title"]
## Existe quand le joueur refuse. Absent au départ : rien ne s'écrit au démarrage.
const FILE: String = "user://compteur_refuse.txt"

static var data: Dictionary = Data._load("counter")
## Un autre fichier pour les tests ; vide, FILE.
static var path: String
## Les tests envoient à leur propre serveur.
static var forced: bool = false

var _busy: bool = false
var _wait: float = 0.0
var _pause: float = data.retry_seconds


static func _file() -> String:
	return FILE if path == "" else path


## Faux tant que le compteur n'a pas d'adresse : ni envoi, ni bouton dans les réglages.
static func exists() -> bool:
	return data.address != ""


static func is_refused() -> bool:
	return FileAccess.file_exists(_file())


static func refuse(on: bool) -> void:
	if on:
		var file: FileAccess = FileAccess.open(_file(), FileAccess.WRITE)
		if file != null:
			file.store_string("non")
			file.close()
	elif is_refused():
		DirAccess.remove_absolute(_file())


## Vrai dans le jeu des joueurs : ni outils, ni atelier, ni bêta.
static func _is_public() -> bool:
	if forced:
		return true
	if OS.has_feature("editor") or Data.workshop:
		return false
	return not OS.has_feature("web") or not is_beta(str(JavaScriptBridge.eval("location.hostname")))


## github.io, ou un essai sur l'ordinateur du studio.
static func is_beta(host: String) -> bool:
	return host.ends_with("github.io") or host in ["", "localhost", "127.0.0.1"]


static func can_count() -> bool:
	return exists() and not is_refused() and _is_public()


## Le compte d'une partie qui commence, à ranger dans Career.count.
static func open() -> Dictionary:
	return {"version": ProjectSettings.get_setting("application/config/version"), "reached": ["start"], "sent": []} if can_count() else {}


## Les étapes que cette carrière a passées. Le temps est celui de toute la lignée.
static func reached(career: Career) -> Array:
	var minutes: float = career.time_played() / 60.0
	var known: Dictionary = {"start": true, "fight": career.steps > career.shifts, "gala": career.welcomed,
		"dare": not career.dares.done.is_empty(), "title": career.titles_won.values().any(func(n: int) -> bool: return n > 0)}
	for id: String in data.minutes:
		known[id] = minutes >= data.minutes[id]
	return STEPS.filter(func(id: String) -> bool: return known[id])


func _ready() -> void:
	timeout = data.wait_seconds
	max_redirects = 0
	# Sans threads sur le web ; ailleurs, la connexion ne doit pas accrocher l'image.
	use_threads = not OS.has_feature("web")


## À appeler souvent, tant qu'une carrière est là.
func follow(career: Career, delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	if career.count.is_empty():
		return
	if is_refused():
		# Refuser vaut pour toute la partie : elle sort du compte pour de bon.
		career.count = {}
		return
	if not can_count():
		return
	for id: String in reached(career):
		if id not in career.count.reached:
			career.count.reached.append(id)
	if not _busy and _wait <= 0.0 and career.count.sent.size() < career.count.reached.size():
		_send(career.count)


func _send(count: Dictionary) -> void:
	var id: String = count.reached[count.sent.size()]
	_busy = true
	request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
		_busy = false
		if result == RESULT_SUCCESS and code == 204:
			count.sent.append(id)
			_pause = data.retry_seconds
			counted.emit()
		else:
			_give_up(), CONNECT_ONE_SHOT)
	# Un navigateur l'écrit lui-même ; sans lui, des serveurs refusent un envoi vide.
	var headers: PackedStringArray = [] if OS.has_feature("web") else ["Content-Length: 0"]
	if request("%s/%s/%s" % [data.address, count.version, id], headers, HTTPClient.METHOD_POST) != OK:
		request_completed.emit(RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())


## Hors ligne ou bloqué : de plus en plus rarement, jusqu'au prochain lancement.
func _give_up() -> void:
	_wait = _pause
	_pause *= 2.0
