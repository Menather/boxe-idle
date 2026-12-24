class_name SharePanel
extends Modal
## L'affiche du champion sur ordinateur : la regarder, puis la ranger dans le dossier Images.
## Sur le web, la fiche de la page s'en charge (PageSheet.picture).

var image: Image
var file: String = ""

var _said: Label
var _keep: Button


func _fill(column: VBoxContainer) -> void:
	column.add_child(Poster.title(Lang.t("Affiche à partager"), Phone.pick(40, 32), colors.main))
	var view: TextureRect = TextureRect.new()
	view.texture = ImageTexture.create_from_image(image)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.custom_minimum_size.y = Phone.pick(430, 380, 200)
	column.add_child(view)
	_said = Poster.text("", 15, true)
	_said.visible = false
	column.add_child(_said)
	var row: BoxContainer = BoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	_keep = Poster.button(Lang.t("Enregistrer l'image"), _save, true)
	for b: Button in [_keep, Poster.button(Lang.t("Fermer"), queue_free)]:
		b.custom_minimum_size.y = 52
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(b)


func _save() -> void:
	var folder: String = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if folder == "" or not DirAccess.dir_exists_absolute(folder):
		folder = OS.get_user_data_dir()
	var path: String = folder.path_join(file)
	var done: bool = image.save_jpg(path, TitlePoster.QUALITY) == OK
	_said.text = Lang.t("Rangée ici : %s") % path if done else Lang.t("Impossible d'enregistrer l'image dans %s") % folder
	_said.visible = true
	_keep.disabled = done
	if done:
		OS.shell_show_in_file_manager(path)
