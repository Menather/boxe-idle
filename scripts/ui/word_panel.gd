class_name WordPanel
extends Modal
## Le mot de Rocco après une victoire par K.-O. : dire ce qu'on pense du jeu, sur sa page.
## Il attend une réponse, que rien ne donne à la place du joueur, et le jeu continue derrière. Une seule fois par appareil,
## même d'une partie à l'autre, donc noté hors de la sauvegarde.

const FILE: String = "user://mot_de_rocco.txt"

## Un autre fichier pour les tests ; vide, FILE.
static var path: String


## Première victoire par K.-O. une fois le temps de jeu atteint. Avant la 1.5.1, Rocco parlait
## après un titre : cela compte aussi.
static func is_due(career: Career, bout: Dictionary) -> bool:
	return bout.get("won", false) and bout.get("ko", false) and career.time_played() >= Data.balance.time.word_after_seconds \
		and not FileAccess.file_exists(_file())


static func _file() -> String:
	return FILE if path == "" else path


func _fill(column: VBoxContainer) -> void:
	_speak(column, Lang.t("Dis-leur ce que t'en penses, gamin."), [Lang.t("Une note ou un commentaire sur la page du jeu, même pour râler. Rocco lit tout, et fait la lecture à Gisèle."), TitlePoster.ADDRESS],
		[Poster.button(Lang.t("Laisser un mot"), _visit, true), Poster.button(Lang.t("Non merci"), _answer)])


## Rocco, sa réplique, ce qu'elle veut dire et les réponses possibles.
func _speak(column: VBoxContainer, said: String, notes: Array, answers: Array) -> void:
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
	var line: Label = Poster.title(Lang.t("« %s »") % said, Phone.pick(34, 26))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(line)
	for i in notes.size():
		column.add_child(Poster.text(notes[i], 17 if i == 0 else 16, true))
	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	column.add_child(foot)
	for b: Button in answers:
		b.custom_minimum_size.y = 54
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		foot.add_child(b)


func dismiss() -> void:
	pass


## Où se note la réponse, pour ne plus jamais redemander.
func _memo() -> String:
	return _file()


func _answer() -> void:
	var file: FileAccess = FileAccess.open(_memo(), FileAccess.WRITE)
	if file != null:
		file.store_string("1")
		file.close()
	queue_free()


func _visit() -> void:
	PageSheet.visit("https://" + TitlePoster.ADDRESS)
	_answer()
