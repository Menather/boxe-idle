class_name UpdatePanel
extends Modal
## Au lancement : une version plus récente est sortie. Télécharger, ou plus tard.
## Une fois par lancement ; le bouton de l'accueil reste ensuite.


func _fill(column: VBoxContainer) -> void:
	column.add_child(Poster.title(Lang.t("Nouvelle version !"), Phone.pick(50, 36), colors.main))
	column.add_child(Poster.text(Lang.t("La version %s est sortie sur itch.io. Tu joues à la %s.") % [UpdateCheck.newer, ProjectSettings.get_setting("application/config/version")], 19, true))
	column.add_child(Poster.text(Lang.t("Télécharge-la et ouvre-la à la place de celle-ci : ta carrière reste en place."), 17, true))
	var foot: BoxContainer = BoxContainer.new()
	foot.vertical = Phone.tall
	foot.add_theme_constant_override("separation", 12)
	column.add_child(foot)
	for b: Button in [Poster.button(Lang.t("Télécharger"), _download, true), Poster.button(Lang.t("Plus tard"), dismiss)]:
		b.custom_minimum_size.y = 54
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		foot.add_child(b)


func _download() -> void:
	PageSheet.visit("https://" + TitlePoster.ADDRESS)
	dismiss()


func dismiss() -> void:
	UpdateCheck.told = true
	super()
