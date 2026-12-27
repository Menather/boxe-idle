class_name DaresPanel
extends Modal
## Les défis de Rocco en entier : l'objectif, son commentaire, où l'on en est et la récompense.

var career: Career


func _fill(column: VBoxContainer) -> void:
	column.add_theme_constant_override("separation", 10)
	var top: HBoxContainer = HBoxContainer.new()
	column.add_child(top)
	var title: Label = Poster.title(Lang.t("Les défis de Rocco"), Phone.pick(48, 34), colors.main)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(title)
	var done: int = career.dares.done.size()
	if done > 0:
		var count: Label = Poster.title(Lang.t("%d relevé%s") % [done, Lang.s(done)], Phone.pick(22, 18))
		count.size_flags_vertical = SIZE_SHRINK_CENTER
		top.add_child(count)
	for open: Dictionary in Dares.shown(career):
		column.add_child(_card(open))
	column.add_child(Poster.text(Lang.t("Un défi relevé laisse sa place au suivant. Rien ne presse."), 16, true))
	var close: Button = Poster.button(Lang.t("Fermer"), queue_free, true)
	close.custom_minimum_size.y = 52
	column.add_child(close)


func _card(open: Dictionary) -> Control:
	var dare: Dictionary = Dares.find(open.id)
	var panel: PanelContainer = PanelContainer.new()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var art: PropArt = PropArt.create(colors, dare.art, Phone.pick(Vector2(92, 92), Vector2(64, 64)))
	art.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(art)
	var words: VBoxContainer = VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	var head: HBoxContainer = HBoxContainer.new()
	words.add_child(head)
	var name_: Label = Poster.title(dare.name, Phone.pick(25, 22), colors.main)
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	Poster.fit(name_, 15)
	head.add_child(name_)
	head.add_child(Poster.title(Dares.progress_text(open), Phone.pick(22, 19)))
	var goal: Label = Poster.title(Dares.goal_text(career, open), Phone.pick(20, 18))
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(goal)
	words.add_child(Poster.text(dare.line, 16, true))
	words.add_child(Poster.text(Lang.t("Récompense : %s") % Dares.reward_text(career, dare), 16, true))
	return panel
