class_name SaveGame
extends RefCounted
## Sauvegarde unique, écrite d'abord à côté pour ne jamais laisser un fichier coupé.

static var path: String = "user://carriere.save"


static func exists() -> bool:
	return FileAccess.file_exists(path)


static func write(career: Career) -> bool:
	var file: FileAccess = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	var data: Dictionary = career.to_dict()
	data.saved_at = Time.get_unix_time_from_system()
	file.store_var(data)
	file.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


## Renvoie {career, away} avec away en secondes, ou un dictionnaire vide.
static func read() -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var data: Variant = file.get_var()
	if not data is Dictionary:
		return {}
	var career: Career = Career.from_dict(data)
	if career == null:
		return {}
	return {"career": career, "away": maxf(0.0, Time.get_unix_time_from_system() - data.saved_at)}
