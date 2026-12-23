class_name CampScreen
extends Control
## Écran principal : affiche d'entraînement à gauche, décisions à droite.

signal fight_requested(offer: Dictionary)
signal work_requested
signal retire_requested
signal palette_changed(tier: int)

## Hauteur du cartouche sous l'affiche.
const CAPTION: float = 112.0
const TABS: Array[String] = ["Camp", "Combats", "Classement", "Actus"]

var career: Career
var colors: Poster
var speed: float = 1.0
var tab: int = 0
var notice: String = ""

var _view: TrainingView
var _header: Label
var _money: Label
var _date: Label
var _speed: Button
var _tab_buttons: Array[Button] = []
var _body: VBoxContainer
var _caption: Label
var _caption_text: Label
var _status: Label
var _recovery_bar: ProgressBar
var _notice: Label
## Mises à jour légères de l'onglet affiché, appelées à chaque image.
var _live: Array[Callable] = []
var _seen: Variant = null
## Ce que montrait l'onglet Classement, pour le retrouver tel quel.
var _ranking_view: Dictionary = {}
var _throttle: float = 0.0
var _recovering_lines: Array = Data._load("phrases").recovering


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build()
	career.shift_ended.connect(_on_shift_ended)
	career.title_expired.connect(func(of: String) -> void: announce("Ceinture %s perdue : pas défendue à temps" % of))


## Reconstruit tout, après un changement de palette par exemple.
func rebuild(palette: Poster) -> void:
	colors = palette
	for child in get_children():
		child.queue_free()
	_tab_buttons.clear()
	_build()


func _build() -> void:
	var bar: ColorRect = ColorRect.new()
	bar.color = colors.ink
	bar.anchor_right = 1.0
	bar.offset_bottom = 62
	add_child(bar)
	var line: HBoxContainer = HBoxContainer.new()
	line.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	line.offset_left = 20
	line.offset_right = -14
	line.add_theme_constant_override("separation", 26)
	bar.add_child(line)
	_header = Poster.title(career.player.full_name(), 34, colors.paper)
	_header.size_flags_horizontal = SIZE_EXPAND_FILL
	_header.clip_text = true
	line.add_child(_header)
	_date = Poster.title("", 24, colors.paper)
	line.add_child(_date)
	_money = Poster.title("", 30, colors.second)
	line.add_child(_money)
	_speed = Poster.button("", _cycle_speed)
	_speed.custom_minimum_size = Vector2(196, 0)
	_speed.size_flags_vertical = SIZE_SHRINK_CENTER
	_speed.tooltip_text = "Accélère l'entraînement et la récupération, pour les tests. Le calendrier, lui, n'avance qu'en combattant ou en travaillant."
	line.add_child(_speed)

	_view = TrainingView.new()
	_view.colors = colors
	_view.look = career.look
	_view.anchor_right = 0.56
	_view.anchor_bottom = 1.0
	_view.offset_top = 66
	_view.margin = CAPTION + 42
	add_child(_view)
	for place: Rect2 in [Rect2(0, 0, 1, 0), Rect2(0.56, 0, 0, 1)]:
		var rule: ColorRect = ColorRect.new()
		rule.color = colors.main if place.size.x > 0 else colors.ink
		rule.anchor_left = place.position.x
		rule.anchor_right = place.end.x
		rule.anchor_bottom = place.end.y
		rule.offset_top = 62 if place.size.x > 0 else 67
		rule.offset_bottom = 67 if place.size.x > 0 else 0
		rule.offset_right = 0 if place.size.x > 0 else 6
		add_child(rule)
	var plate: PanelContainer = PanelContainer.new()
	plate.add_theme_stylebox_override("panel", Poster.box(colors.ink, colors.ink, 0, 18))
	plate.anchor_top = 1.0
	plate.anchor_right = 0.56
	plate.anchor_bottom = 1.0
	plate.offset_top = -CAPTION
	add_child(plate)
	var caption: VBoxContainer = VBoxContainer.new()
	caption.add_theme_constant_override("separation", 0)
	plate.add_child(caption)
	_caption = Poster.title("", 28, colors.second)
	_caption_text = Poster.text("", 16)
	_status = Poster.text("", 16)
	for l: Label in [_caption_text, _status]:
		l.add_theme_color_override("font_color", colors.paper)
	_recovery_bar = ProgressBar.new()
	_recovery_bar.show_percentage = false
	_recovery_bar.custom_minimum_size.y = 12
	caption.add_child(_caption)
	caption.add_child(_caption_text)
	caption.add_child(_status)
	caption.add_child(_recovery_bar)
	_notice = Poster.title(notice, 20, colors.paper)
	_notice.add_theme_stylebox_override("normal", Poster.box(colors.main, colors.ink, 3))
	_notice.position = Vector2(36, 100)
	add_child(_notice)
	announce(notice)

	var side: VBoxContainer = VBoxContainer.new()
	side.anchor_left = 0.56
	side.anchor_right = 1.0
	side.anchor_bottom = 1.0
	side.offset_left = 20
	side.offset_right = -20
	side.offset_top = 84
	side.offset_bottom = -16
	side.add_theme_constant_override("separation", 12)
	add_child(side)
	var tabs: HBoxContainer = HBoxContainer.new()
	side.add_child(tabs)
	var group: ButtonGroup = ButtonGroup.new()
	for i in TABS.size():
		var b: Button = Poster.button(TABS[i], show_tab.bind(i))
		b.theme_type_variation = "Tab"
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == tab
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		tabs.add_child(b)
		_tab_buttons.append(b)
	_body = VBoxContainer.new()
	_body.size_flags_vertical = SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	side.add_child(_body)
	show_tab(tab)


## Bandeau passager en haut de l'affiche.
func announce(message: String) -> void:
	notice = message
	_notice.text = message
	_notice.reset_size()
	_notice.visible = message != ""
	if message != "":
		get_tree().create_timer(8.0).timeout.connect(func() -> void:
			if is_inside_tree() and notice == message:
				announce(""))


func _on_shift_ended(pay: float, promoted: bool) -> void:
	announce("Paie : +%s%s" % [Poster.money(pay), ". Promotion : %s !" % career.job().name.to_lower() if promoted else ""])


## Zone illustrée, où l'impression est usée.
func picture() -> Rect2:
	return Rect2(_view.position, _view.size - Vector2(0, CAPTION)) if is_instance_valid(_view) else Rect2()


func show_tab(index: int) -> void:
	tab = index
	for i in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(i == index)
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_live.clear()
	_seen = _signature()
	match tab:
		0: _build_camp()
		1:
			var fights: FightsTab = FightsTab.create(career, colors)
			fights.fight_requested.connect(func(offer: Dictionary) -> void: fight_requested.emit(offer))
			fights.work_requested.connect(func() -> void: work_requested.emit())
			_body.add_child(fights)
		2: _body.add_child(RankingTab.create(career, colors, _ranking_view))
		3: _body.add_child(NewsTab.create(career.world, colors))


## Ce qui, en changeant, oblige à reconstruire l'onglet.
func _signature() -> Variant:
	match tab:
		0: return [career.gear.duplicate(), career.training, career.can_retire()]
		1: return [career.offers.map(func(o: Dictionary) -> int: return o.boxer.id), career.can_fight(), career.world.week, career.shifts]
		2: return career.world.week
	return [career.world.news.size(), career.world.news[-1] if not career.world.news.is_empty() else null]


func _process(delta: float) -> void:
	var week: int = career.world.week
	var player: Boxer = career.player
	_date.text = "%d ans · %s" % [int(career.age()), "semaine %d" % (week % 52 + 1)]
	_money.text = Poster.money(career.money)
	_header.text = player.full_name() + (", champion %s" % career.world.belts[player.belt].of if player.belt >= 0 else "")
	_speed.text = "Vitesse ×%d" % int(speed)
	var tier: int = career.tier(career.training)
	var stat: String = Data.stat_ids[career.training]
	var capped: bool = career.is_capped(career.training)
	var working: bool = career.shift > 0.0
	_view.stat = "travail" if working else stat
	_view.tier = career.job_index() if working else tier
	_view.tempo = 1.0 if working else (0.0 if capped else (0.55 if career.recovery > 0.0 else 1.0))
	var item: Dictionary = career.job() if working else Data.equipment["items"][stat][tier - 1]
	_caption.text = item.name if working else career.gear_name(career.training)
	_caption_text.text = item.text
	_recovery_bar.visible = working or career.recovery > 0.0
	if working:
		_recovery_bar.max_value = career.shift_length
		_recovery_bar.value = career.shift_length - career.shift
		_status.text = "Au travail : %s. Paie à la fin : %s. %s" % [Poster.duration(career.shift), Poster.money(career.shift_pay),
			"" if capped else "%s au ralenti, le soir." % Data.stat_labels[career.training]]
	elif career.recovery > 0.0:
		_recovery_bar.max_value = maxf(_recovery_bar.max_value if _recovery_bar.max_value != 100.0 else 0.0, career.recovery)
		_recovery_bar.value = _recovery_bar.max_value - career.recovery
		_status.text = "Récupération : %s. %s" % [Poster.duration(career.recovery), _recovering_lines[player.fights() % _recovering_lines.size()]]
	else:
		_recovery_bar.max_value = 100.0
		_status.text = _capped_text() if capped else "En pleine forme. Un combat t'attend."
	_throttle -= delta
	if _throttle <= 0.0:
		_throttle = 0.4
		if _signature() != _seen:
			show_tab(tab)
	for update in _live:
		update.call()


func _capped_text() -> String:
	for stat in career.trainable:
		if not career.is_capped(stat):
			return "Plafond atteint. Il reste à travailler : %s." % Data.stat_labels[stat].to_lower()
	return "Plafond atteint partout. Il faut du matériel, donc de l'argent : combats ou travaille."


func _cycle_speed() -> void:
	var speeds: Array = Data.balance.prototype.speeds
	speed = speeds[(speeds.find(speed) + 1) % speeds.size()]


# --- Onglet camp -------------------------------------------------------------

func _build_camp() -> void:
	for stat in career.trainable:
		_body.add_child(_stat_card(stat))
	var rest: PanelContainer = PanelContainer.new()
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	rest.add_child(grid)
	for stat in Boxer.STAT_COUNT:
		if stat in career.trainable:
			continue
		var row: HBoxContainer = HBoxContainer.new()
		row.size_flags_horizontal = SIZE_EXPAND_FILL
		var name_: Label = Poster.text(Data.stat_labels[stat], 16)
		name_.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(name_)
		var value: Label = Poster.title("", 22)
		row.add_child(value)
		grid.add_child(row)
		_live.append(func() -> void: value.text = str(int(career.player.stats[stat])))
	_body.add_child(rest)
	_body.add_child(Poster.text("Ces quatre stats suivent la moyenne des deux autres dans ce prototype.", 14, true))
	var goal: PanelContainer = PanelContainer.new()
	goal.add_theme_stylebox_override("panel", Poster.box(colors.second, colors.ink, 3, 12))
	var label: Label = Poster.title("", 24)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.add_child(label)
	_body.add_child(goal)
	_live.append(func() -> void:
		var rank: int = career.world.rank_nation(career.player)
		var target: int = career.goal_rank()
		label.text = "N° %d %s. %s" % [rank, Data.countries[career.player.country].of,
			"Objectif atteint ! Le titre attend les paliers suivants." if career.best_nation_rank <= target else "Objectif : le top %d." % target])
	if career.can_retire():
		_body.add_child(Poster.button("Raccrocher les gants", func() -> void: retire_requested.emit()))


func _stat_card(stat: int) -> PanelContainer:
	var active: bool = career.training == stat
	var panel: PanelContainer = PanelContainer.new()
	if active:
		panel.add_theme_stylebox_override("panel", colors.active_box())
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	column.add_child(top)
	var name_: Label = Poster.title(Data.stat_labels[stat], 34)
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(name_)
	var value: Label = Poster.title("", 34, colors.main)
	top.add_child(value)
	var cap: Label = Poster.title(" / %s" % ("%.1f" % career.stat_cap(stat)).trim_suffix(".0").replace(".", ","), 24)
	cap.size_flags_vertical = SIZE_SHRINK_END
	top.add_child(cap)
	var gauge: ProgressBar = ProgressBar.new()
	gauge.show_percentage = false
	gauge.max_value = career.stat_cap(stat)
	gauge.step = 0.0
	gauge.custom_minimum_size.y = 20
	column.add_child(gauge)
	var level: String = "%s, niveau %d sur %d" % [career.gear_name(stat),
		career.tier_level(stat), int(Data.equipment.levels_per_tier)]
	if career.age_loss(stat) >= 0.5:
		level += ". L'âge te coûte %d point%s" % [roundi(career.age_loss(stat)), "s" if roundi(career.age_loss(stat)) > 1 else ""]
	column.add_child(Poster.text(level, 15))
	var buttons: HBoxContainer = HBoxContainer.new()
	column.add_child(buttons)
	var train: Button = Poster.button("En cours" if active else "S'entraîner", func() -> void:
		career.train(stat)
		_after_choice(), not active)
	train.disabled = active
	train.size_flags_horizontal = SIZE_EXPAND_FILL
	train.size_flags_stretch_ratio = 0.6
	buttons.add_child(train)
	var cost: float = career.upgrade_cost(stat)
	var buy: Button = Poster.button("", func() -> void:
		if career.buy(stat):
			career.train(stat)
			_after_choice())
	buy.size_flags_horizontal = SIZE_EXPAND_FILL
	buttons.add_child(buy)
	if cost < 0.0:
		buy.text = "Suite au prochain jalon"
		buy.disabled = true
	else:
		var next_level: int = career.gear[stat] + 1
		var next: Dictionary = Data.equipment["items"][Data.stat_ids[stat]][next_level / int(Data.equipment.levels_per_tier)]
		buy.text = "%s : %s" % [career.gear_name(stat, next_level), Poster.money(cost)]
		buy.tooltip_text = next.text
	_live.append(func() -> void:
		value.text = ("%.1f" % career.player.stats[stat]).replace(".", ",")
		gauge.value = career.player.stats[stat]
		if cost >= 0.0:
			buy.disabled = career.money < cost)
	return panel


func _after_choice() -> void:
	palette_changed.emit(career.tier(career.training))
	show_tab(0)
