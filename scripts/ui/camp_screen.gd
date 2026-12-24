class_name CampScreen
extends Control
## Écran principal : affiche d'entraînement à gauche, décisions à droite.

signal fight_requested(offer: Dictionary)
signal work_requested
signal retire_requested

## Hauteur du cartouche sous l'affiche.
const CAPTION: float = 112.0
const TROPHIES: int = 4
const TABS: Array[String] = ["Camp", "Combats", "Classement", "Actus", "Trophées"]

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
var _news_view: Dictionary = {}
var _trophy_view: Dictionary = {}
var _throttle: float = 0.0
## Salle des trophées, à la place de l'affiche tant que son onglet est ouvert.
var _room: TrophyRoom
var _card: EventCard
var _auto: AutoButton
var _auto_gear: GearButton
var _recovering_lines: Array = Data._load("phrases").recovering


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build()
	career.shift_ended.connect(_on_shift_ended)
	career.title_expired.connect(func(of: String) -> void: announce(Lang.cap(Lang.t("Ceinture %s perdue : pas défendue à temps") % of)))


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
	line.add_theme_constant_override("separation", 18)
	bar.add_child(line)
	_header = Poster.title(career.player.full_name(), 34, colors.paper)
	_header.size_flags_horizontal = SIZE_EXPAND_FILL
	_header.clip_text = true
	line.add_child(_header)
	if career.prestige() > 0:
		line.add_child(Poster.title(Lang.t("Prestige %d : %s") % [career.prestige(), Career.prestige_text(career.prestige())], 24, colors.second))
	_date = Poster.title("", 24, colors.paper)
	line.add_child(_date)
	_money = Poster.title("", 30, colors.second)
	line.add_child(_money)
	_speed = Poster.button("", _cycle_speed)
	_speed.custom_minimum_size = Vector2(150, 0)
	_speed.size_flags_vertical = SIZE_SHRINK_CENTER
	_speed.tooltip_text = Lang.t("Accélère l'entraînement et la récupération, pour les tests. Le calendrier, lui, n'avance qu'en combattant ou en travaillant.")
	line.add_child(_speed)
	var gift: Button = Poster.button("+%s" % career.cash(Data.balance.test.money), career.add_test_money)
	gift.size_flags_vertical = SIZE_SHRINK_CENTER
	gift.tooltip_text = Lang.t("De l'argent tombé du ciel, pour les tests.")
	line.add_child(gift)
	line.add_child(SettingsPanel.button())
	for tool: Button in [_speed, gift]:
		tool.visible = Data.workshop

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
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	caption.add_child(top)
	var words: VBoxContainer = VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	top.add_child(words)
	for l: Label in [_caption, _caption_text]:
		l.clip_text = true
		words.add_child(l)
	_build_auto(top)
	caption.add_child(_status)
	caption.add_child(_recovery_bar)
	_notice = Poster.title(notice, 20, colors.paper)
	_notice.add_theme_stylebox_override("normal", Poster.box(colors.main, colors.ink, 3))
	_notice.position = Vector2(36, 100)
	_notice.z_index = 1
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
		var b: Button = Poster.button(Lang.t(TABS[i]), show_tab.bind(i))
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


## Lancer ou mettre en pause les combats auto, et leurs réglages.
func _build_auto(row: HBoxContainer) -> void:
	_auto = AutoButton.create(colors, func() -> void:
		if career.auto.on:
			career.auto.pause()
		else:
			career.auto.launch())
	_auto_gear = GearButton.create(colors, func() -> void: get_tree().call_group("main", "open_auto_settings"))
	_auto_gear.tooltip_text = Lang.t("Réglages des combats auto")
	for b: Button in [_auto, _auto_gear]:
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(b)


## Ce que prépare le mode auto, avec les chances du moment.
func _auto_plan() -> String:
	var offer: Dictionary = career.auto.pick(career)
	if offer.is_empty() and not AutoMode.full_unlocked(career):
		return Lang.t("aucun combat à %d %%. Entraîne-toi, travaille ou baisse la barre.") % career.auto.chance
	if offer.is_empty():
		return (Lang.t("l'entraînement, puis au travail, aucune affiche à %d %%.") if career.auto.is_training(career) else Lang.t("au travail, aucune affiche à %d %%.")) % career.auto.chance
	var foe: Boxer = offer.boxer
	return Lang.t("%s%s (%d %%)") % [Lang.t("l'entraînement, puis ") if career.auto.is_training(career) else "", foe.first_name if offer.fair else foe.full_name(), roundi(offer.chance * 100.0)]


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
	announce(Lang.t("Paie : +%s%s") % [career.cash(pay), Lang.t(". Promotion : %s !") % career.job().name.to_lower() if promoted else ""])


## Zone illustrée, où l'impression est usée.
func picture() -> Rect2:
	if not is_instance_valid(_view):
		return Rect2()
	# Une carte se lit : l'usure s'arrête au-dessus d'elle.
	var bottom: float = _card.position.y if _card != null and _card.visible else _view.position.y + _view.size.y - CAPTION
	return Rect2(_view.position, Vector2(_view.size.x, bottom - _view.position.y))


func show_tab(index: int) -> void:
	tab = index
	for i in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(i == index)
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_live.clear()
	_seen = _signature()
	_show_room(tab == TROPHIES)
	match tab:
		0: _build_camp()
		1:
			var fights: FightsTab = FightsTab.create(career, colors)
			fights.fight_requested.connect(func(offer: Dictionary) -> void: fight_requested.emit(offer))
			fights.work_requested.connect(func() -> void: work_requested.emit())
			_body.add_child(fights)
		2: _body.add_child(RankingTab.create(career, colors, _ranking_view))
		3: _body.add_child(NewsTab.create(career, colors, _news_view))
		TROPHIES: _body.add_child(TrophyTab.create(career, colors, _trophy_view))


func _show_room(on: bool) -> void:
	if _room != null:
		_room.queue_free()
		_room = null
	_view.visible = not on
	# Une carte cacherait la vitrine : elle attend le retour à l'affiche.
	if _card != null:
		_card.visible = not on
	if on:
		_room = TrophyRoom.create(career, colors)
		_room.anchor_right = _view.anchor_right
		_room.anchor_bottom = _view.anchor_bottom
		_room.offset_top = _view.offset_top
		_room.margin = CAPTION
		add_child(_room)
		move_child(_room, _view.get_index() + 1)


## Pose la prochaine carte sur le bas de l'affiche, si aucune n'est déjà là.
func _deal_card() -> void:
	if career.cards.is_empty() or _card != null or tab == TROPHIES:
		return
	_card = EventCard.create(colors, career.cards[0], career.cards.size() - 1)
	_card.anchor_top = 1.0
	_card.anchor_right = _view.anchor_right
	_card.anchor_bottom = 1.0
	_card.grow_vertical = GROW_DIRECTION_BEGIN
	_card.offset_left = 26
	_card.offset_right = -24
	_card.offset_top = -CAPTION - 20
	_card.offset_bottom = -CAPTION - 20
	_card.closed.connect(func() -> void:
		career.cards.pop_front()
		_clear_card())
	_card.all_closed.connect(func() -> void:
		career.cards.clear()
		_clear_card())
	add_child(_card)
	Sound.play("trophee" if career.cards[0].trophy else "evenement")


func _clear_card() -> void:
	_card.queue_free()
	_card = null


## Ce qui, en changeant, oblige à reconstruire l'onglet.
func _signature() -> Variant:
	match tab:
		0: return [career.gear.duplicate(), career.training, career.can_retire()]
		1: return [career.offers.map(func(o: Dictionary) -> int: return o.boxer.id), career.can_fight(), career.world.week, career.shifts]
		2: return career.world.week
		TROPHIES: return [career.trophies.size(), career.journal.size(), career.player.fights()]
	return [career.world.news.size(), career.world.news[-1] if not career.world.news.is_empty() else null]


func _process(delta: float) -> void:
	var week: int = career.world.week
	var player: Boxer = career.player
	_date.text = Lang.t("%d ans · %s") % [int(career.age()), Lang.t("semaine %d") % (week % 52 + 1)]
	_money.text = career.cash(career.money)
	_header.text = player.full_name() + (Lang.t(", champion %s") % career.world.belts[player.belt].of if player.belt >= 0 else "")
	_speed.text = Lang.t("Vitesse ×%d") % int(speed)
	var tier: int = career.tier(career.training)
	var stat: String = Data.stat_ids[career.training]
	var improving: int = career.improving_stat()
	var auto: bool = career.auto.on
	_auto.running = auto
	var working: bool = career.shift > 0.0
	_view.stat = "travail" if working else stat
	_view.tier = career.job_index() if working else tier
	_view.tempo = 1.0 if working else (0.55 if career.recovery > 0.0 else 1.0)
	var item: Dictionary = career.job() if working else Data.equipment["items"][stat][tier - 1]
	_caption.text = item.name if working else career.gear_name(career.training)
	_caption_text.text = item.text
	_recovery_bar.visible = working or career.recovery > 0.0
	if working:
		_recovery_bar.max_value = career.shift_length
		_recovery_bar.value = career.shift_length - career.shift
		_status.text = Lang.t("Au travail : %s. Paie à la fin : %s. %s") % [Poster.duration(career.shift), career.cash(career.shift_pay),
			"" if improving < 0 else Lang.t("%s au ralenti, le soir.") % Data.stat_labels[improving]]
	elif career.recovery > 0.0:
		_recovery_bar.max_value = maxf(_recovery_bar.max_value if _recovery_bar.max_value != 100.0 else 0.0, career.recovery)
		_recovery_bar.value = _recovery_bar.max_value - career.recovery
		_status.text = Lang.t("Récupération : %s. %s") % [Poster.duration(career.recovery),
			Lang.t("Auto : %s") % _auto_plan() if auto else _recovering_lines[player.fights() % _recovering_lines.size()]]
	else:
		_recovery_bar.max_value = 100.0
		if auto:
			_status.text = Lang.t("Auto%s : %s") % [Lang.t(" dans %d s") % ceili(career.auto.wait) if career.auto.wait > 0.0 and career.auto.is_coming(career) else "", _auto_plan()]
		elif improving < 0:
			_status.text = Lang.t("Plafond atteint partout. Il faut du matériel, donc de l'argent : combats ou travaille.")
		elif improving != career.training:
			_status.text = Lang.t("%s au plafond : tu fais le beau, et c'est %s qui progresse.") % [Data.stat_labels[career.training], Data.stat_labels[improving]]
		else:
			_status.text = Lang.t("En pleine forme. Un combat t'attend.")
	if tab == TROPHIES:
		var won: int = Life.room(career).size()
		_caption.text = Lang.t("La salle des trophées")
		_caption_text.text = Lang.t("Vitrine d'occasion. Le verre a déjà encaissé un crochet.") if won > 0 else Lang.t("Pour l'instant, on y range surtout la poussière.")
	_deal_card()
	_throttle -= delta
	if _throttle <= 0.0:
		_throttle = 0.4
		if _signature() != _seen:
			show_tab(tab)
	for update in _live:
		update.call()


func _cycle_speed() -> void:
	var speeds: Array = Data.balance.test.speeds
	speed = speeds[(speeds.find(speed) + 1) % speeds.size()]


# --- Onglet camp -------------------------------------------------------------

func _build_camp() -> void:
	_body.add_theme_constant_override("separation", 6)
	for stat in Boxer.STAT_COUNT:
		_body.add_child(_stat_row(stat))
	var foot: HBoxContainer = HBoxContainer.new()
	_body.add_child(foot)
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Poster.box(colors.second, colors.ink, 3, 12))
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	foot.add_child(panel)
	var label: Label = Poster.title("", 21)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(label)
	_live.append(func() -> void: label.text = _goal_text())
	_body.add_child(Poster.text(Lang.t("Touche une stat pour la travailler. Au plafond, les progrès vont à une autre."), 14, true))
	if career.can_retire():
		foot.add_child(Poster.button(Lang.t("Raccrocher les gants\nLe suivant : %s partout") % Career.prestige_text(career.prestige() + 1), func() -> void: retire_requested.emit()))


func _goal_text() -> String:
	var goal: Dictionary = career.goal()
	var title: String = {"nation": Lang.t("le titre national"), "continent": Lang.t("le titre continental"), "world": Lang.t("le titre mondial"), "": ""}[goal.scope]
	var place: String = career.among(career.world.belts_for(career.player)[["nation", "continent", "world"].find(goal.scope)])
	if goal.scope == "":
		return Lang.t("Champion du monde ! Reste à le rester. N° %d mondial.") % goal.rank
	if goal.places == 0:
		return Lang.t("N° %d %s. Objectif : %s, il est à ta portée.") % [goal.rank, place, title]
	return Lang.t("N° %d %s. Objectif : %s, encore %d place%s à gagner.") % [goal.rank, place, title, goal.places, Lang.s(goal.places)]


## Une stat par ligne : à gauche, la travailler ; à droite, acheter le matériel suivant.
func _stat_row(stat: int) -> HBoxContainer:
	var active: bool = career.training == stat
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var train: Button = Poster.button("", func() -> void:
		career.train(stat)
		_after_choice())
	train.custom_minimum_size = Vector2(0, 74)
	train.size_flags_horizontal = SIZE_EXPAND_FILL
	train.tooltip_text = career.gear_name(stat)
	train.disabled = active
	if active:
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			train.add_theme_stylebox_override(state, colors.active_box())
	row.add_child(train)
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	column.offset_left = 22 if active else 13
	column.offset_right = -13
	column.offset_top = 7
	column.offset_bottom = -10
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = MOUSE_FILTER_IGNORE
	train.add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(top)
	var name_: Label = Poster.title(Data.stat_labels[stat], 27)
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	name_.clip_text = true
	top.add_child(name_)
	var value: Label = Poster.title("", 27, colors.main)
	top.add_child(value)
	var cap: Label = Poster.title("/ %s" % Lang.decimal(("%.1f" % career.stat_cap(stat)).trim_suffix(".0")), 20)
	cap.size_flags_vertical = SIZE_SHRINK_END
	top.add_child(cap)
	var gauge: ProgressBar = ProgressBar.new()
	gauge.show_percentage = false
	gauge.max_value = career.stat_cap(stat)
	gauge.step = 0.0
	gauge.custom_minimum_size.y = 16
	gauge.size_flags_vertical = SIZE_SHRINK_CENTER
	gauge.size_flags_horizontal = SIZE_EXPAND_FILL
	gauge.mouse_filter = MOUSE_FILTER_IGNORE
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.size_flags_vertical = SIZE_EXPAND | SIZE_SHRINK_END
	bottom.mouse_filter = MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 8)
	bottom.add_child(gauge)
	column.add_child(bottom)
	# Le bonus est déjà compté dans la valeur et le plafond affichés.
	if career.prestige() > 0:
		bottom.add_child(Poster.title(Career.prestige_text(career.prestige()), 18, colors.main))
	var cost: float = career.upgrade_cost(stat)
	var buy: Button = Poster.button("", func() -> void:
		if career.buy(stat):
			career.train(stat)
			_after_choice())
	buy.custom_minimum_size = Vector2(238, 74)
	row.add_child(buy)
	if cost < 0.0:
		buy.text = Lang.t("Rien de mieux n'existe")
		buy.add_theme_font_size_override("font_size", 18)
		buy.disabled = true
	else:
		var next_level: int = career.gear[stat] + 1
		buy.tooltip_text = Data.equipment["items"][Data.stat_ids[stat]][next_level / int(Data.equipment.levels_per_tier)].text
		var lines: VBoxContainer = VBoxContainer.new()
		lines.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		lines.offset_left = 8
		lines.offset_right = -8
		lines.alignment = BoxContainer.ALIGNMENT_CENTER
		lines.add_theme_constant_override("separation", -1)
		lines.mouse_filter = MOUSE_FILTER_IGNORE
		buy.add_child(lines)
		var item: Label = Poster.title(career.gear_name(stat, next_level), 17)
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.add_theme_constant_override("line_spacing", -1)
		lines.add_child(item)
		var price: Label = Poster.title(career.cash(cost), 23, colors.main)
		lines.add_child(price)
		for label: Label in [item, price]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_live.append(func() -> void:
			buy.disabled = career.money < cost
			lines.modulate.a = 0.5 if buy.disabled else 1.0)
	_live.append(func() -> void:
		value.text = Lang.decimal("%.1f" % career.player.stats[stat])
		gauge.value = career.player.stats[stat])
	return row


func _after_choice() -> void:
	show_tab(0)
