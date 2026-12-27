class_name SaveGame
extends RefCounted
## Sauvegarde unique, écrite d'abord à côté pour ne jamais laisser un fichier coupé. Une partie
## remplacée passe dans un second emplacement, d'où les réglages la ressortent.

static var path: String = "user://carriere.save"


static func exists() -> bool:
	return FileAccess.file_exists(path)


## La dernière partie remplacée, par une nouvelle carrière ou par une autre sauvegarde.
static func erased_path() -> String:
	return path + ".effacee"


static func has_erased() -> bool:
	return FileAccess.file_exists(erased_path())


## Copie la partie enregistrée dans l'emplacement des parties effacées, juste avant de la
## remplacer. Une partie à peine commencée, ou illisible, n'en chasse pas une vraie, sauf avec
## always. Renvoie faux si la copie a échoué : il ne faut alors rien remplacer.
static func set_aside(always: bool = false) -> bool:
	if not exists() or (not always and has_erased() and _is_nothing()):
		return true
	var spare: String = erased_path() + ".tmp"
	return DirAccess.copy_absolute(path, spare) == OK and DirAccess.rename_absolute(spare, erased_path()) == OK


static func _is_nothing() -> bool:
	var saved: Dictionary = read()
	if saved.is_empty():
		return true
	var career: Career = saved.career
	return career.timed and career.lineage.is_empty() and career.player.wins == 0 and career.time_played() < Data.balance.time.keep_after_seconds


## saved_at : l'heure de la partie, maintenant par défaut. Elle fait compter l'absence.
static func write(career: Career, saved_at: float = Time.get_unix_time_from_system()) -> bool:
	var file: FileAccess = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	var data: Dictionary = career.to_dict()
	data.saved_at = saved_at
	file.store_var(data)
	file.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


## Renvoie {career, away, saved_at} avec away en secondes, ou un dictionnaire vide.
static func read(from: String = path) -> Dictionary:
	var file: FileAccess = FileAccess.open(from, FileAccess.READ)
	if file == null:
		return {}
	var data: Variant = file.get_var()
	if not data is Dictionary:
		return {}
	return _open(data)


static func _open(data: Dictionary) -> Dictionary:
	var saved_at: float = data.saved_at
	var career: Career = Career.from_dict(data)
	if career == null:
		return {}
	return {"career": career, "away": maxf(0.0, Time.get_unix_time_from_system() - saved_at), "saved_at": saved_at}


## La partie enregistrée, en un code à emporter. Vide sans partie lisible.
static func to_code() -> String:
	var saved: Dictionary = read()
	if saved.is_empty():
		return ""
	var data: Dictionary = saved.career.to_dict()
	data.saved_at = saved.saved_at
	return SaveCode.write(data)


## Le même code dans un fichier texte. Le numéro de format est celui du code (ROUND2-) : une
## version plus récente du jeu lit toujours les anciens.
static func to_file() -> String:
	var code: String = to_code()
	if code == "":
		return ""
	return "\n".join(["One Round at a Time", Lang.t("Version %s, format %d") % [ProjectSettings.get_setting("application/config/version"), SaveCode.FORMAT],
		Lang.t("Garde ce fichier en lieu sûr. Pour reprendre ta carrière : Réglages, Ma sauvegarde, Ouvrir un fichier."), "", code, ""])


static func file_name() -> String:
	var saved: Dictionary = read()
	var who: String = saved.career.player.full_name() if not saved.is_empty() else ""
	return ("one-round-at-a-time-%s-%s.txt" % [who, Time.get_date_string_from_system()]).to_lower().validate_filename().replace(" ", "-")


## Lit un code sans rien enregistrer. Renvoie {error}, et {career, away, saved_at} s'il est bon.
static func from_code(code: String) -> Dictionary:
	var found: Dictionary = SaveCode.read(code)
	return {"error": found.error}.merged(_open(found.data) if found.error == SaveCode.OK_ else {})
