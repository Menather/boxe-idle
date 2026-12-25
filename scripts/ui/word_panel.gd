class_name WordPanel
extends Modal
## Le mot de Rocco après le premier titre : dire ce qu'on pense du jeu, sur sa page.
## Une seule fois par appareil, même d'une partie à l'autre, donc noté hors de la sauvegarde.

const FILE: String = "user://mot_de_rocco.txt"

## Un autre fichier pour les tests ; vide, FILE.
static var path: String

## Secondes avant de se refermer seul, 0 pour attendre le joueur. L'auto ne doit pas rester bloqué.
var auto_close: float = 0.0


## La lignée a un titre, et Rocco n'a encore rien dit.
static func is_due(career: Career) -> bool:
	if FileAccess.file_exists(_file()):
		return false
	return ([career.titles_won] + career.lineage.map(func(e: Dictionary) -> Dictionary: return e.get("titles", {}))).any(
		func(titles: Dictionary) -> bool: return StoryScreen.scene_of(titles) != "none")


static func _file() -> String:
	return FILE if path == "" else path


func _fill(column: VBoxContainer) -> void:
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
	words.add_child(Poster.title(rocco.name, Phone.pick(25, 21), colors.main))
	var line: Label = Poster.title(Lang.t("« %s »") % Lang.t("Dis-leur ce que t'en penses, gamin."), Phone.pick(34, 26))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(line)
	column.add_child(Poster.text(Lang.t("Une note ou un commentaire sur la page du jeu, même pour râler. Rocco lit tout, et fait la lecture à Gisèle."), 17, true))
	column.add_child(Poster.text(TitlePoster.ADDRESS, 16, true))
	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	column.add_child(foot)
	var no: Button = Poster.button(Lang.t("Non merci"), queue_free)
	for b: Button in [Poster.button(Lang.t("Laisser un mot"), _visit, true), no]:
		b.custom_minimum_size.y = 54
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		foot.add_child(b)
	if auto_close > 0.0:
		var countdown: Tween = create_tween()
		countdown.tween_method(func(left: float) -> void: no.text = Lang.t("Non merci (%d)") % ceili(left), auto_close, 0.0, auto_close)
		countdown.tween_callback(queue_free)


## Un geste du joueur : il est là, il l'a vu. Sinon l'auto a gagné sans lui, et Rocco attendra.
func _input(event: InputEvent) -> void:
	if (event is InputEventMouse or event is InputEventKey or event is InputEventScreenTouch) and not FileAccess.file_exists(_file()):
		var file: FileAccess = FileAccess.open(_file(), FileAccess.WRITE)
		if file != null:
			file.store_string("1")
			file.close()


func _visit() -> void:
	PageSheet.visit("https://" + TitlePoster.ADDRESS)
	queue_free()
