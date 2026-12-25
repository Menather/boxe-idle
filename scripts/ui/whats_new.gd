class_name WhatsNew
extends Modal
## Rocco annonce les nouveautés, sur l'accueil, au premier lancement d'une nouvelle version.
## Une fois par version et par appareil, seulement à qui a déjà une partie. Noté hors de la sauvegarde.

const FILE: String = "user://nouveautes.txt"
## Après plusieurs versions manquées, seulement le plus récent.
const MOST: int = 5

## De la plus récente à la plus ancienne ; la première est celle qui tourne.
static var data: Array = Data._load("whatsnew")
## Un autre fichier pour les tests ; vide, FILE.
static var path: String


static func _file() -> String:
	return FILE if path == "" else path


## Les versions que ce joueur n'a pas encore vues.
static func unseen() -> Array:
	var seen: String = FileAccess.get_file_as_string(_file()) if FileAccess.file_exists(_file()) else ""
	var known: int = data.find_custom(func(entry: Dictionary) -> bool: return entry.version == seen)
	return data if known < 0 else data.slice(0, known)


static func is_due() -> bool:
	return SaveGame.exists() and not unseen().is_empty()


static func mark() -> void:
	if unseen().is_empty():
		return
	var file: FileAccess = FileAccess.open(_file(), FileAccess.WRITE)
	if file != null:
		file.store_string(data[0].version)
		file.close()


## Les nouveautés à raconter. covers : les versions qu'une entrée raconte déjà, à ne pas répéter.
static func points(missed: Array) -> Array:
	var told: Array = []
	var all: Array = []
	for entry: Dictionary in missed:
		if not told.has(entry.version):
			all.append_array(entry.points)
		told.append_array(entry.get("covers", []))
	return all.slice(0, MOST)


## Ce qu'il y a à dire, gardé par le panneau : il doit pouvoir se refaire une fois noté comme vu.
var entries: Array = unseen()


func _fill(column: VBoxContainer) -> void:
	column.add_theme_constant_override("separation", Phone.pick(12, 9))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	var rocco: Dictionary = StoryScreen.data.rocco
	var face: Portrait = Portrait.create(colors, rocco.look)
	face.gloves = false
	face.custom_minimum_size = Phone.pick(Vector2(130, 158), Vector2(92, 112))
	face.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(face)
	var words: VBoxContainer = VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	words.add_child(Poster.title(Lang.t("Quoi de neuf ?"), Phone.pick(40, 30), colors.main))
	words.add_child(Poster.text(Lang.t("« %s »") % entries[0].hello, Phone.pick(19, 17), true))
	words.add_child(Poster.text(Lang.t("%s, version %s") % [rocco.name, entries[0].version], 15, true))
	for point: Dictionary in points(entries):
		var part: VBoxContainer = VBoxContainer.new()
		part.add_theme_constant_override("separation", 0)
		part.add_child(Poster.title(point.title, Phone.pick(26, 22)))
		part.add_child(Poster.text(point.text, 17, true))
		column.add_child(part)
	var close: Button = Poster.button(Lang.t("Compris, coach !"), queue_free, true)
	close.custom_minimum_size.y = 54
	column.add_child(close)


## Un geste du joueur : il est là, il l'a vu.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventKey or event is InputEventScreenTouch:
		mark()
