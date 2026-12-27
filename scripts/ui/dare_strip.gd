class_name DareStrip
extends Button
## Les défis à l'affiche, dans l'onglet Camp : l'objectif et où il en est. Un clic les raconte en
## entier (DaresPanel). Sur PC, un billet par défi ; sur téléphone, une ligne chacun.

var career: Career
var colors: Poster

var _counts: Array[Label] = []


static func create(career_: Career, palette: Poster) -> DareStrip:
	var strip: DareStrip = DareStrip.new()
	strip.career = career_
	strip.colors = palette
	strip.pressed.connect(func() -> void: strip.get_tree().call_group("main", "open_dares"))
	return strip


func _ready() -> void:
	size_flags_horizontal = SIZE_EXPAND_FILL
	tooltip_text = Lang.t("Les défis de Rocco. Touche pour les lire.")
	var slots: BoxContainer = BoxContainer.new()
	slots.vertical = Phone.on
	slots.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	slots.offset_left = Phone.pick(10, 12)
	slots.offset_right = -slots.offset_left
	slots.offset_top = 7
	slots.offset_bottom = -7
	slots.add_theme_constant_override("separation", Phone.pick(14, 1))
	slots.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(slots)
	if Phone.on:
		slots.add_child(_quiet(Poster.title(Lang.t("Défis"), 19, colors.main)))
	for open: Dictionary in Dares.shown(career):
		slots.add_child(_line(open) if Phone.on else _ticket(open))
	# Un bouton ne grandit pas seul avec ce qu'on y pose.
	var grow: Callable = func() -> void: custom_minimum_size.y = maxf(Phone.pick(66.0, 48.0), slots.get_combined_minimum_size().y + 14.0)
	slots.minimum_size_changed.connect(grow)
	grow.call()


## Son nom et son compte, puis l'objectif sur deux lignes.
func _ticket(open: Dictionary) -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = 1.0
	column.custom_minimum_size.x = 1
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = MOUSE_FILTER_IGNORE
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(top)
	var name_: Label = _quiet(Poster.title(Dares.find(open.id).name, 18, colors.main))
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	Poster.fit(name_, 12)
	top.add_child(name_)
	top.add_child(_count(open, 17))
	var goal: Label = _quiet(Poster.text(Dares.goal_text(career, open), 13, true))
	goal.add_theme_constant_override("line_spacing", -2)
	column.add_child(goal)
	return column


func _line(open: Dictionary) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	var goal: Label = _quiet(Poster.text(Dares.goal_text(career, open), 16))
	goal.size_flags_horizontal = SIZE_EXPAND_FILL
	Poster.fit(goal, 14)
	row.add_child(goal)
	row.add_child(_count(open, 18))
	return row


func _count(open: Dictionary, size_: int) -> Label:
	var count: Label = _quiet(Poster.title(Dares.progress_text(open), size_))
	count.set_meta("open", open)
	_counts.append(count)
	return count


func _quiet(label: Label) -> Label:
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


## Le classement bouge sans que l'onglet soit refait.
func refresh() -> void:
	for count in _counts:
		count.text = Dares.progress_text(count.get_meta("open"))
