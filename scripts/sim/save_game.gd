class_name SaveGame
extends RefCounted
## Sauvegarde unique, écrite d'abord à côté pour ne jamais laisser un fichier coupé.

static var path: String = "user://carriere.save"


static func exists() -> bool:
	return FileAccess.file_exists(path)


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
static func read() -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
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


## Lit un code sans rien enregistrer. Renvoie {error}, et {career, away, saved_at} s'il est bon.
static func from_code(code: String) -> Dictionary:
	var found: Dictionary = SaveCode.read(code)
	return {"error": found.error}.merged(_open(found.data) if found.error == SaveCode.OK_ else {})
