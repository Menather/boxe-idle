class_name DareStrip
extends Button
## Les défis à l'affiche, dans l'onglet Camp : l'objectif et où il en est. Un clic les raconte en
## entier (DaresPanel). Un bandeau les annonce, puis chacun a sa case et son compte : côte à côte sur
## PC, une ligne chacun sur téléphone.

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
	var sheet: VBoxContainer = VBoxContainer.new()
	sheet.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sheet.offset_bottom = -3
	sheet.add_theme_constant_override("separation", 0)
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(sheet)
	sheet.add_child(_banner())
	var slots: BoxContainer = BoxContainer.new()
	slots.vertical = Phone.on
	slots.size_flags_vertical = SIZE_EXPAND_FILL
	slots.add_theme_constant_override("separation", 0)
	slots.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.add_child(slots)
	for open: Dictionary in Dares.shown(career):
		if slots.get_child_count() > 0:
			slots.add_child(_rule())
		slots.add_child(_slot(_line(open) if Phone.on else _ticket(open)))
	# Un bouton ne grandit pas seul avec ce qu'on y pose.
	var grow: Callable = func() -> void: custom_minimum_size.y = maxf(48.0, sheet.get_combined_minimum_size().y + 3.0)
	sheet.minimum_size_changed.connect(grow)
	grow.call()


## Le titre, en clair sur l'encre, et de quoi savoir qu'on peut toucher.
func _banner() -> Control:
	var band: PanelContainer = PanelContainer.new()
	var ground: StyleBoxFlat = Poster.box(colors.ink, Color.TRANSPARENT, 0, 11)
	ground.content_margin_top = Phone.pick(1, 3)
	ground.content_margin_bottom = ground.content_margin_top
	band.add_theme_stylebox_override("panel", ground)
	band.mouse_filter = MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	band.add_child(row)
	var title: Label = _quiet(Poster.title(Lang.t("Les défis de Rocco"), 20, colors.second))
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(_quiet(Poster.title(Lang.t("Détails"), 16, colors.paper)))
	return band


## Une case par défi, toutes de la même largeur.
func _slot(content: Control) -> Control:
	var slot: MarginContainer = MarginContainer.new()
	slot.size_flags_horizontal = SIZE_EXPAND_FILL
	slot.custom_minimum_size.x = 1
	slot.mouse_filter = MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		slot.add_theme_constant_override("margin_" + side, Phone.pick(9, 11))
	for side: String in ["top", "bottom"]:
		slot.add_theme_constant_override("margin_" + side, Phone.pick(3, 4))
	slot.add_child(content)
	return slot


func _rule() -> Control:
	var rule: ColorRect = ColorRect.new()
	rule.color = colors.ink
	rule.custom_minimum_size = Vector2(2, 2)
	rule.mouse_filter = MOUSE_FILTER_IGNORE
	return rule


## Son nom et son compte, puis l'objectif sur deux lignes.
func _ticket(open: Dictionary) -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = MOUSE_FILTER_IGNORE
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(top)
	var name_: Label = _quiet(Poster.title(Dares.find(open.id).name, 17, colors.main))
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	Poster.fit(name_, 12)
	top.add_child(name_)
	top.add_child(_count(open, 16))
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
	row.add_child(_count(open, 17))
	return row


func _count(open: Dictionary, size_: int) -> Label:
	var count: Label = _quiet(Poster.title(Dares.progress_text(open), size_))
	var chip: StyleBoxFlat = Poster.box(colors.main, Color.TRANSPARENT, 0, 6)
	chip.content_margin_top = 0
	chip.content_margin_bottom = 0
	count.add_theme_stylebox_override("normal", chip)
	count.add_theme_color_override("font_color", colors.paper)
	count.size_flags_vertical = SIZE_SHRINK_CENTER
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
