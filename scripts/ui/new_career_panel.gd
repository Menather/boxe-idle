class_name NewCareerPanel
extends Modal
## « Nouvelle carrière » alors qu'une partie existe : montrer ce qui sera remplacé, et demander.
## Le bouton qui remplace n'est jamais là où était « Nouvelle carrière » : un double clic ne coûte rien.

signal accepted


func _fill(column: VBoxContainer) -> void:
	column.add_child(Poster.title(Lang.t("Remplacer ta carrière ?"), Phone.pick(46, 32), colors.main))
	var saved: Dictionary = SaveGame.read()
	if not saved.is_empty():
		column.add_child(SavePanel.card(colors, Lang.t("Ta carrière en cours"), saved.career))
	column.add_child(Poster.text(Lang.t("Un nouveau boxeur prend sa place, une fois monté sur le ring. Si tu changes d'avis, la dernière carrière effacée se récupère dans les réglages."), 17, true))
	var foot: BoxContainer = BoxContainer.new()
	foot.vertical = Phone.tall
	foot.add_theme_constant_override("separation", 12)
	column.add_child(foot)
	for b: Button in [Poster.button(Lang.t("Recommencer à zéro"), func() -> void: accepted.emit()),
			Poster.button(Lang.t("Garder ma carrière"), queue_free, true)]:
		b.custom_minimum_size.y = 54
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		foot.add_child(b)
