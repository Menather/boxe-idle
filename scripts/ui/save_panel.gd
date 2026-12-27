class_name SavePanel
extends Modal
## Ma sauvegarde : la partie en fichier ou en code, à garder ou à emporter ; un fichier ou un code
## à la place de la partie ; et la dernière carrière effacée. Rien n'est remplacé avant d'avoir
## montré les deux carrières et demandé.

## Pourquoi un code ou un fichier est refusé, dans l'ordre de SaveCode.
const REFUSALS: Array[String] = ["", "Ce texte n'est pas un code du jeu. Copie-le en entier, de ROUND à KO.",
	"Il manque un morceau du code. Recopie-le en entier, de ROUND à KO.",
	"Ce code vient d'une version plus récente du jeu. Mets celui-ci à jour, puis recommence."]
const FILE_REFUSALS: Array[String] = ["", "Ce fichier n'est pas une sauvegarde du jeu. Ta partie n'a pas bougé.",
	"Ce fichier est abîmé, il en manque un morceau. Ta partie n'a pas bougé.",
	"Ce fichier vient d'une version plus récente du jeu. Mets celui-ci à jour, puis recommence."]
## Bien plus long qu'une sauvegarde : inutile de lire un film en entier.
const FILE_LIMIT: int = 2000000

## Vrai pour ne montrer que la dernière carrière effacée.
var erased: bool = false

var _column: VBoxContainer
var _said: Label
var _dialog: FileDialog


## Le même panneau, quand l'écran se remet en page.
func again() -> SavePanel:
	var panel: SavePanel = SavePanel.new()
	panel.erased = erased
	return panel


func _fill(column: VBoxContainer) -> void:
	_column = column
	if erased:
		_show_erased()
	else:
		_show_choice()


func _clear(title: String = Lang.t("Ma sauvegarde")) -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	_column.add_child(Poster.title(title, Phone.pick(46, 34), colors.main))


func _show_choice(said: String = "") -> void:
	_clear()
	var files: bool = not OS.has_feature("web") or PageSheet.can_file()
	var exists: bool = SaveGame.exists()
	if exists:
		_column.add_child(Poster.text(Lang.t("Mets ta carrière à l'abri, ou emporte-la sur un autre appareil. Un fichier se range, un code se colle dans un message : les deux contiennent tout."), 17, true))
		_pair([_button(Lang.t("Enregistrer un fichier"), _give_file, true)] if files else [], _button(Lang.t("Copier mon code"), _give, not files))
		_column.add_child(Poster.text(Lang.t("Pour reprendre une carrière, d'ici ou d'ailleurs :"), 17, true))
	else:
		_column.add_child(Poster.text(Lang.t("Sur l'appareil où tu as déjà joué : Réglages, puis Ma sauvegarde. Enregistre un fichier ou copie le code, puis reviens ici."), 17, true))
	_pair([_button(Lang.t("Ouvrir un fichier"), _take_file, not exists)] if files else [], _button(Lang.t("Coller un code"), _take, not exists and not files))
	_add_said(said)
	_column.add_child(_button(Lang.t("Fermer"), queue_free))


func _add_said(said: String = "") -> void:
	_said = Poster.title("", 20, colors.main)
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(_said)
	_say(said)


func _button(words: String, action: Callable, primary: bool = false) -> Button:
	var b: Button = Poster.button(words, action, primary)
	b.custom_minimum_size.y = 52
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	return b


## Le fichier et le code côte à côte, ou le code seul.
func _pair(first: Array, second: Button) -> void:
	var row: BoxContainer = BoxContainer.new()
	row.vertical = Phone.tall
	row.add_theme_constant_override("separation", 10)
	_column.add_child(row)
	for b: Button in first + [second]:
		row.add_child(b)


func _say(words: String) -> void:
	_said.text = words
	_said.visible = words != ""


# --- Emporter ----------------------------------------------------------------

func _give() -> void:
	# L'instant présent, pas la dernière sauvegarde automatique.
	get_tree().call_group("main", "save")
	var code: String = SaveGame.to_code()
	if code == "":
		_say(Lang.t("Cette partie est trop ancienne pour être emportée."))
	elif PageSheet.is_there():
		PageSheet.give(code)
	else:
		DisplayServer.clipboard_set(code)
		_say(Lang.t("Copié ! Colle-le dans le jeu, sur l'autre appareil."))


func _give_file() -> void:
	get_tree().call_group("main", "save")
	var content: String = SaveGame.to_file()
	if content == "":
		_say(Lang.t("Cette partie est trop ancienne pour être emportée."))
	elif PageSheet.is_there():
		PageSheet.give_file(content, SaveGame.file_name())
	else:
		_browse(FileDialog.FILE_MODE_SAVE_FILE, func(path: String) -> void: _write_file(path, content))


func _write_file(path: String, content: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	var done: bool = file != null and file.store_string(content)
	if file != null:
		file.close()
	_say((Lang.t("Rangé ici : %s") if done else Lang.t("Impossible d'enregistrer ici : %s")) % path)


## La fenêtre de Windows pour choisir un fichier, ou celle de Godot là où il n'y en a pas.
func _browse(mode: FileDialog.FileMode, action: Callable) -> void:
	var dialog: FileDialog = FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.file_mode = mode
	dialog.add_filter("*.txt", Lang.t("Sauvegarde du jeu"))
	var folder: String = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if folder != "" and DirAccess.dir_exists_absolute(folder):
		dialog.current_dir = folder
	if mode == FileDialog.FILE_MODE_SAVE_FILE:
		dialog.title = Lang.t("Enregistrer un fichier")
		dialog.current_file = SaveGame.file_name()
	else:
		dialog.title = Lang.t("Ouvrir un fichier")
	dialog.file_selected.connect(action)
	# Pas libérée quand elle se cache : celle de Windows n'est jamais « visible » pour Godot.
	if is_instance_valid(_dialog):
		_dialog.queue_free()
	_dialog = dialog
	add_child(dialog)
	dialog.popup_centered_ratio(0.8)


# --- Reprendre ---------------------------------------------------------------

func _take() -> void:
	if PageSheet.is_there():
		PageSheet.take(get_tree().get_first_node_in_group("main"))
	else:
		receive(DisplayServer.clipboard_get())


func _take_file() -> void:
	if PageSheet.is_there():
		PageSheet.take_file(get_tree().get_first_node_in_group("main"))
	else:
		_browse(FileDialog.FILE_MODE_OPEN_FILE, _read_file)


func _read_file(path: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	# Le code n'a que des lettres simples : un fichier quelconque se lit ainsi sans erreur.
	receive(file.get_buffer(mini(file.get_length(), FILE_LIMIT)).get_string_from_ascii() if file != null else "", true)


## Un code vient d'être collé, ou un fichier ouvert. Rien n'est remplacé avant l'accord du joueur.
func receive(code: String, from_file: bool = false) -> void:
	erased = false
	var found: Dictionary = SaveGame.from_code(code)
	if not found.has("career"):
		_show_choice(Lang.t((FILE_REFUSALS if from_file else REFUSALS)[found.error if found.error > 0 else SaveCode.TOO_RECENT]))
		return
	_offer(Lang.t("Dans ce fichier") if from_file else Lang.t("Dans ce code"), found, _show_choice)


func _show_erased() -> void:
	var found: Dictionary = SaveGame.read(SaveGame.erased_path())
	if found.is_empty():
		_clear(Lang.t("Carrière effacée"))
		_add_said(Lang.t("Cette carrière n'est plus lisible."))
		_column.add_child(_button(Lang.t("Fermer"), queue_free))
		return
	_offer(Lang.t("Dernière carrière effacée"), found, queue_free)


## Montre la carrière proposée et celle d'ici, puis demande.
func _offer(title: String, found: Dictionary, cancel: Callable) -> void:
	_clear(Lang.t("Carrière effacée") if erased else Lang.t("Ma sauvegarde"))
	# Téléphone couché : sans titre et côte à côte, pour que les boutons restent à l'écran.
	_column.get_child(0).visible = Phone.pick(true, true, false)
	var pair: BoxContainer = BoxContainer.new()
	pair.vertical = Phone.pick(true, true, false)
	pair.add_theme_constant_override("separation", 10)
	_column.add_child(pair)
	pair.add_child(card(colors, title, found.career))
	var here: Dictionary = SaveGame.read()
	if not here.is_empty():
		pair.add_child(card(colors, Lang.t("Ici, à remplacer"), here.career))
		_column.add_child(Poster.text(Lang.t("Celle d'ici se récupère ensuite dans Réglages, Carrière effacée."), 16, true))
	_add_said()
	var row: BoxContainer = BoxContainer.new()
	row.vertical = Phone.tall
	row.add_theme_constant_override("separation", 10)
	_column.add_child(row)
	row.add_child(_button(Lang.t("Reprendre cette carrière") if here.is_empty() else Lang.t("Remplacer ma carrière"), func() -> void:
		if not get_tree().get_first_node_in_group("main").adopt(found, erased):
			_say(Lang.t("Impossible d'enregistrer sur cet appareil. Ta partie n'a pas bougé.")), true))
	row.add_child(_button(Lang.t("Annuler"), cancel))


## De quoi reconnaître une carrière d'un coup d'œil.
static func card(palette: Poster, title: String, career: Career) -> Control:
	var block: VBoxContainer = VBoxContainer.new()
	block.size_flags_horizontal = SIZE_EXPAND_FILL
	block.add_child(Poster.title(title, 24))
	var panel: PanelContainer = PanelContainer.new()
	block.add_child(panel)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var face: Portrait = Portrait.create(palette, career.look)
	face.custom_minimum_size = Vector2(76, 96)
	face.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(face)
	var words: VBoxContainer = VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 1)
	row.add_child(words)
	var name_: Label = Poster.title(career.player.full_name(), 26)
	name_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(name_)
	words.add_child(Poster.text(Lang.t("Génération %d. %s.") % [career.prestige() + 1, playtime(career)], 16, true))
	words.add_child(Poster.text(Lang.t("%d ans. %s. %s.") % [int(career.age()), career.player.record(), career.cash(career.money)], 16, true))
	var place: String = Lang.t("N° %d mondial") % career.world.rank_world(career.player)
	if career.player.belt >= 0:
		place = career.world.belts[career.player.belt].name
	words.add_child(Poster.text(place + ".", 16, true))
	return block


## Le temps de jeu de toute la lignée. Une carrière d'avant la 1.5.2 n'en connaît qu'une partie.
static func playtime(career: Career) -> String:
	var minutes: int = int(career.time_played() / 60.0)
	if not career.timed and minutes == 0:
		return Lang.t("Temps de jeu inconnu")
	var span: String = Lang.t("%d min") % minutes if minutes < 60 else Lang.t("%d h %02d") % [minutes / 60, minutes % 60]
	return (Lang.t("%s de jeu") if career.timed else Lang.t("Au moins %s de jeu")) % span
