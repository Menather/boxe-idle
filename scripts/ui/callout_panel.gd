class_name CalloutPanel
extends Modal
## Provoquer un boxeur du classement : qui il est, ses chances d'accepter, puis sa réponse.

var career: Career
var foe: Boxer
## Ce que rend Callouts.call_out, vide tant que rien n'est joué.
var answer: Dictionary = {}

var _column: VBoxContainer


func _fill(column: VBoxContainer) -> void:
	_column = column
	column.add_theme_constant_override("separation", Phone.pick(12, 8))
	_write()


func _write() -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	var title: Label = Poster.title(Lang.t("Provoquer"), Phone.pick(48, 36, 30), colors.main)
	if not answer.is_empty():
		title.text = Lang.t("Il accepte !") if answer.accepted else Lang.t("Il refuse")
	_column.add_child(title)
	_column.add_child(_card())
	if answer.is_empty():
		_ask()
	else:
		_reply()


func _card() -> PanelContainer:
	var world: World = career.world
	var panel: PanelContainer = PanelContainer.new()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var face: Portrait = Portrait.create(colors, Poster.look_of(foe), false, -1.0)
	face.custom_minimum_size = Phone.pick(Vector2(92, 112), Vector2(74, 88))
	row.add_child(face)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override("separation", 1)
	row.add_child(middle)
	var name_: Label = Poster.title(foe.full_name(), Phone.pick(32, 26))
	Poster.fit(name_, 15)
	middle.add_child(name_)
	var facts: Array[String] = [
		Lang.t("« %s », n° %d %s") % [foe.called(), world.rank_nation(foe), Lang.among(Data.countries[foe.country])],
		Lang.t("%s, %d ans, %s") % [Data.styles[foe.style].name, int(foe.age(world.week)), foe.record()]]
	for fact in facts:
		var label: Label = Poster.text(fact, 16)
		Poster.fit(label, 11)
		middle.add_child(label)
	if foe.belt >= 0 and answer.get("accepted", true):
		var stakes: String = Lang.t("Sa ceinture %s est en jeu.") if Callouts.stake(career, foe) >= 0 else Lang.t("Champion %s, mais sa ceinture n'est pas en jeu.")
		middle.add_child(Poster.text(Lang.cap(stakes % world.belts[foe.belt].of), 16, true))
	return panel


func _ask() -> void:
	var odds: HBoxContainer = HBoxContainer.new()
	odds.add_theme_constant_override("separation", 12)
	_column.add_child(odds)
	odds.add_child(_number(Lang.t("Qu'il accepte"), Callouts.chance(career, foe), colors.main))
	odds.add_child(_number(Lang.t("Que tu gagnes"), Callouts.win_chance(career, foe), colors.ink))
	var obstacle: String = Callouts.obstacle(career, foe)
	var every: int = int(Callouts.data.every_weeks)
	_column.add_child(Poster.text(obstacle if obstacle != "" else
		Lang.t("Il dit plus souvent oui si tu es connu et de son niveau. Une seule provocation toutes les %d semaines, même s'il refuse.") % every, 16, true))
	var go: Button = Poster.button(Lang.t("Provoquer"), _call_out, true)
	go.disabled = obstacle != ""
	_buttons([Poster.button(Lang.t("Fermer"), queue_free), go])


func _reply() -> void:
	var line: Label = Poster.title(Lang.t("« %s »") % answer.line, Phone.pick(28, 23))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(line)
	if not answer.accepted:
		var left: int = Callouts.weeks_left(career)
		_column.add_child(Poster.text(Lang.t("Prochaine provocation dans %d semaine%s.") % [left, Lang.s(left)], 16, true))
		_buttons([Poster.button(Lang.t("Fermer"), queue_free, true)])
		return
	_column.add_child(Poster.text(Lang.t("Le combat est dans l'onglet Combats. Il t'attend %d semaines.") % int(Callouts.data.stands_weeks), 16, true))
	_buttons([Poster.button(Lang.t("Fermer"), queue_free), Poster.button(Lang.t("Voir le combat"), func() -> void:
		get_tree().call_group("main", "show_fights")
		queue_free(), true)])


func _number(caption: String, value: float, color: Color) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	var cell: VBoxContainer = VBoxContainer.new()
	cell.add_theme_constant_override("separation", 0)
	panel.add_child(cell)
	for label: Label in [Poster.text(caption, 16), Poster.title(Lang.percent(roundi(value * 100.0)), Phone.pick(46, 36, 30), color)]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(label)
	return panel


func _buttons(list: Array) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_column.add_child(row)
	for b: Button in list:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = Phone.pick(52, 50, 44)
		row.add_child(b)


func _call_out() -> void:
	answer = Callouts.call_out(career, foe)
	if answer.is_empty():
		return
	# Fermer le jeu ne rend pas la réponse.
	get_tree().call_group("main", "save")
	Sound.play("clameur" if answer.accepted else "ooh")
	_write()
