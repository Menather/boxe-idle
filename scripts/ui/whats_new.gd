class_name WhatsNew
extends Modal
## Rocco annonce les nouveautés, sur l'accueil, au premier lancement d'une nouvelle version.
## Une fois par version et par appareil, seulement à qui a déjà une partie. Noté hors de la sauvegarde.

const FILE: String = "user://nouveautes.txt"
## Après plusieurs versions manquées, seulement le plus récent.
const MOST: int = 6

## De la plus récente à la plus ancienne ; la première est celle qui tourne.
static var data: Array = Data._load("whatsnew")
## Un autre fichier pour les tests ; vide, FILE.
static var path: String


static func _file() -> String:
	return FILE if path == "" else path


## Ce qui se note une fois la version vue : son numéro, ou mark quand ce numéro a déjà servi à un essai.
static func _name_of(entry: Dictionary) -> String:
	return entry.get("mark", entry.version)


## Les versions que ce joueur n'a pas encore vues.
static func unseen() -> Array:
	var seen: String = FileAccess.get_file_as_string(_file()) if FileAccess.file_exists(_file()) else ""
	var known: int = data.find_custom(func(entry: Dictionary) -> bool: return _name_of(entry) == seen)
	return data if known < 0 else data.slice(0, known)


static func is_due() -> bool:
	return SaveGame.exists() and not unseen().is_empty()


static func mark() -> void:
	if unseen().is_empty():
		return
	var file: FileAccess = FileAccess.open(_file(), FileAccess.WRITE)
	if file != null:
		file.store_string(_name_of(data[0]))
		file.close()


## Les nouveautés à raconter : points, les grandes, ou small, les petites, une ligne chacune.
## covers : les versions qu'une entrée raconte déjà, à ne pas répéter.
static func points(missed: Array, kind: String = "points") -> Array:
	var told: Array = []
	var all: Array = []
	for entry: Dictionary in missed:
		if not told.has(entry.version):
			all.append_array(entry.get(kind, []))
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
	face.custom_minimum_size = Vector2(92, 112)
	face.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(face)
	var words: VBoxContainer = VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	words.add_child(Poster.title(Lang.t("Quoi de neuf ?"), Phone.pick(40, 30), colors.main))
	words.add_child(Poster.text(Lang.t("« %s »") % entries[0].hello, Phone.pick(19, 17), true))
	words.add_child(Poster.text(Lang.t("%s, version %s") % [rocco.name, entries[0].version], 15, true))
	var news: GridContainer = _grid(column, Phone.pick(10, 9))
	for point: Dictionary in points(entries):
		var part: VBoxContainer = VBoxContainer.new()
		part.size_flags_horizontal = SIZE_EXPAND_FILL
		part.add_theme_constant_override("separation", 0)
		part.add_child(Poster.title(point.title, Phone.pick(26, 22)))
		part.add_child(_words(point.text, 17))
		news.add_child(part)
	var small: Array = points(entries, "small")
	if not small.is_empty():
		column.add_child(Poster.title(Lang.t("Et aussi"), Phone.pick(22, 20), colors.main))
		var lines: GridContainer = _grid(column, 2)
		for line: String in small:
			lines.add_child(_words("• " + line, 15))
	var close: Button = Poster.button(Lang.t("Compris, coach !"), queue_free, true)
	close.custom_minimum_size.y = 54
	column.add_child(close)


## Deux colonnes sur PC, pour tout voir sans défiler ; une seule au téléphone.
func _grid(column: VBoxContainer, gap: int) -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = Phone.pick(2, 1)
	grid.add_theme_constant_override("h_separation", 32)
	grid.add_theme_constant_override("v_separation", gap)
	column.add_child(grid)
	return grid


func _words(text: String, size_: int) -> Label:
	var label: Label = Poster.text(text, size_, true)
	label.custom_minimum_size.x = Phone.pick(530, 0)
	return label


## Un geste du joueur : il est là, il l'a vu.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventKey or event is InputEventScreenTouch:
		mark()
