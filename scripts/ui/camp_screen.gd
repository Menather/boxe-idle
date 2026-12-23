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
var _throttle: float = 0.0
var _recovering_lines: Array = Data._load("phrases").recovering


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build()
	career.shift_ended.connect(_on_shift_ended)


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
		1: _build_fights()
		2: _build_ranking()
		3: _build_news()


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
	_speed.text = "Vitesse ×%d" % int(speed)
	# L'entraînement enchaîne seul les stats : l'encre suit, sans déranger un autre onglet.
	if tab == 0 and career.tier(career.training) != colors.tier:
		palette_changed.emit(career.tier(career.training))
		return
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
		_status.text = "Plafond atteint partout. Il faut du matériel, donc de l'argent : combats ou travaille." if capped else "En pleine forme. Un combat t'attend."
	_throttle -= delta
	if _throttle <= 0.0:
		_throttle = 0.4
		if _signature() != _seen:
			show_tab(tab)
	for update in _live:
		update.call()


func _cycle_speed() -> void:
	var speeds: Array = Data.balance.test_speeds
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
	if career.can_retire():
		foot.add_child(Poster.button("Raccrocher les gants", func() -> void: retire_requested.emit()))


func _goal_text() -> String:
	var goal: Dictionary = career.goal()
	var country: Dictionary = Data.countries[career.player.country]
	var title: String = {"nation": "le titre national", "continent": "le titre continental", "world": "le titre mondial", "": ""}[goal.scope]
	var place: String = {"nation": country.of, "continent": Data.continents[Data.continent_of[career.player.country]].of}.get(goal.scope, "mondial")
	if goal.scope == "":
		return "Champion du monde ! Reste à le rester. N° %d mondial." % goal.rank
	if goal.rank <= goal.target:
		return "N° %d %s. Objectif : %s, il est à ta portée." % [goal.rank, place, title]
	return "N° %d %s. Objectif : %s, ouvert au top %d." % [goal.rank, place, title, goal.target]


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
	var cap: Label = Poster.title("/ %s" % ("%.1f" % career.stat_cap(stat)).trim_suffix(".0").replace(".", ","), 20)
	cap.size_flags_vertical = SIZE_SHRINK_END
	top.add_child(cap)
	var gauge: ProgressBar = ProgressBar.new()
	gauge.show_percentage = false
	gauge.max_value = career.stat_cap(stat)
	gauge.step = 0.0
	gauge.custom_minimum_size.y = 16
	gauge.size_flags_vertical = SIZE_EXPAND | SIZE_SHRINK_END
	gauge.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(gauge)
	var cost: float = career.upgrade_cost(stat)
	var buy: Button = Poster.button("", func() -> void:
		if career.buy(stat):
			career.train(stat)
			_after_choice())
	buy.custom_minimum_size = Vector2(238, 74)
	row.add_child(buy)
	if cost < 0.0:
		buy.text = "Rien de mieux n'existe"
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
		var price: Label = Poster.title(Poster.money(cost), 23, colors.main)
		lines.add_child(price)
		for label: Label in [item, price]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_live.append(func() -> void:
			buy.disabled = career.money < cost
			lines.modulate.a = 0.5 if buy.disabled else 1.0)
	_live.append(func() -> void:
		value.text = ("%.1f" % career.player.stats[stat]).replace(".", ",")
		gauge.value = career.player.stats[stat]
		train.disabled = active or career.is_capped(stat))
	return row


func _after_choice() -> void:
	palette_changed.emit(career.tier(career.training))
	show_tab(0)


# --- Onglet combats ----------------------------------------------------------

func _build_fights() -> void:
	var ready_: bool = career.can_fight()
	var info: Label = Poster.text("", 16, true)
	_body.add_child(info)
	_live.append(func() -> void:
		if ready_:
			info.text = "Seuls combats et travail font passer les semaines. Prépare-toi."
		else:
			info.text = "%s encore %s. Tu peux déjà étudier les affiches." % ["Tu travailles" if career.shift > 0.0 else "Tu récupères",
				Poster.duration(maxf(career.shift, career.recovery))])
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for offer in career.offers:
		list.add_child(_offer_card(offer, ready_))
	_body.add_child(_work_card(ready_))


## Le travail, toujours visible sous les affiches : payé à coup sûr, sans gloire.
func _work_card(ready_: bool) -> PanelContainer:
	var job: Dictionary = career.job()
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", colors.active_box())
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var icon: Loads = Loads.create(colors, job.load)
	icon.custom_minimum_size = Vector2(96, 88)
	row.add_child(icon)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 1)
	row.add_child(middle)
	var name_: Label = Poster.title(job.name, 25)
	name_.clip_text = true
	middle.add_child(name_)
	var left: int = career.shifts_to_promotion()
	for line: String in ["Ni gloire, ni bleus",
			"Promotion dans %d mission%s" % [left, "s" if left > 1 else ""] if left > 0 else "Au sommet du métier",
			"%d semaines, %s de travail" % [int(Data.balance.career.work.weeks), Poster.duration(job.seconds)]]:
		var label: Label = Poster.text(line, 14)
		label.clip_text = true
		middle.add_child(label)
	var right: VBoxContainer = VBoxContainer.new()
	right.custom_minimum_size.x = 140
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(right)
	var pay: Label = Poster.title("", 24, colors.main)
	_live.append(func() -> void: pay.text = Poster.money(career.wage()))
	pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_captioned("Paie sûre", pay))
	var go: Button = Poster.button("Travailler", func() -> void: work_requested.emit(), true)
	go.disabled = not ready_
	right.add_child(go)
	return panel


func _offer_card(offer: Dictionary, ready_: bool) -> PanelContainer:
	var b: Boxer = offer.boxer
	var panel: PanelContainer = PanelContainer.new()
	if offer.belt >= 0:
		panel.add_theme_stylebox_override("panel", Poster.box(colors.second, colors.ink, 3, 12))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var face: Portrait = Portrait.create(colors, Poster.look_of(b), false, -1.0)
	face.custom_minimum_size = Vector2(74, 88)
	row.add_child(face)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 1)
	row.add_child(middle)
	var name_: Label = Poster.title(b.full_name() if not offer.fair else "%s, %s" % [b.first_name, b.nickname], 25)
	name_.clip_text = true
	middle.add_child(name_)
	var tag: String = "Kermesse, hors classement"
	if offer.belt >= 0:
		tag = ("Défense du titre %s" if offer.holder == 0 else "Pour le titre %s") % career.world.belts[offer.belt].of
	elif offer.rival:
		tag = "Rival : vous avez un compte à régler"
	elif not offer.fair:
		tag = "« %s », n° %d %s" % [b.nickname, career.world.rank_nation(b), Data.countries[b.country].of]
	var tag_label: Label = Poster.text(tag, 14)
	tag_label.clip_text = true
	middle.add_child(tag_label)
	middle.add_child(Poster.text("%s, %d ans, %s" % [Data.styles[b.style].name, int(b.age(career.world.week)),
		b.record() if not offer.fair else "palmarès inconnu"], 14))
	middle.add_child(Poster.text("Risque %s, %d semaines" % [["faible", "moyen", "élevé"][offer.risk], offer.weeks], 14))
	var right: VBoxContainer = VBoxContainer.new()
	right.custom_minimum_size.x = 140
	right.add_theme_constant_override("separation", 0)
	row.add_child(right)
	var odds: Label = Poster.title("", 32, colors.main if offer.belt < 0 else colors.ink)
	_live.append(func() -> void: odds.text = "%d %%" % roundi(offer.chance * 100))
	odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_captioned("Chances", odds))
	var purse: Label = Poster.title(Poster.money(offer.purse), 21)
	purse.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_captioned("Bourse", purse))
	right.add_child(_captioned("Si défaite", Poster.text(Poster.money(offer.purse_loss), 14)))
	var go: Button = Poster.button("Combattre", func() -> void: fight_requested.emit(offer), true)
	go.disabled = not ready_
	right.add_child(go)
	return panel


func _captioned(caption: String, value: Label) -> HBoxContainer:
	var line: HBoxContainer = HBoxContainer.new()
	var name_: Label = Poster.text(caption, 13)
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(name_)
	line.add_child(value)
	return line


# --- Onglets classement et actus ---------------------------------------------

func _build_ranking() -> void:
	var world: World = career.world
	var country: Dictionary = Data.countries[career.player.country]
	var index: int = world.belts_for(career.player)[0]
	_body.add_child(Poster.title("Classement %s" % country.of, 32))
	var holder: Boxer = world.by_id.get(world.belts[index].holder)
	_body.add_child(Poster.text("Titre vacant : les deux premiers vont se le disputer." if holder == null
		else "Champion : %s, avec %d défense%s." % [holder.full_name(), world.belts[index].defenses, "s" if world.belts[index].defenses > 1 else ""], 16, true))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var list: RankingList = RankingList.new()
	list.colors = colors
	list.world = world
	list.belt = index
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.show_ranking(world.nation_ranking[career.player.country])
	scroll.add_child(list)
	var rank: int = world.rank_nation(career.player)
	var kept: float = get_meta("ranking_scroll", maxf(0.0, (rank - 7) * RankingList.ROW))
	scroll.set_deferred("scroll_vertical", int(kept))
	# Rétablit la position après la mise en page, puis suit les gestes du joueur.
	await get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.scroll_vertical = int(kept)
		scroll.get_v_scroll_bar().value_changed.connect(func(v: float) -> void: set_meta("ranking_scroll", v))


func _build_news() -> void:
	_body.add_child(Poster.title("La gazette du ring", 32))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	var news: Array[Dictionary] = career.world.news
	for i in range(news.size() - 1, maxi(-1, news.size() - 31), -1):
		var item: Dictionary = news[i]
		var row: HBoxContainer = HBoxContainer.new()
		var ago: int = career.world.week - item.week
		var when: Label = Poster.title("Cette sem." if ago == 0 else "Il y a %d sem." % ago, 17, colors.main)
		when.custom_minimum_size.x = 112
		row.add_child(when)
		var line: Label = Poster.text(item.text, 16, true)
		if item.player:
			line.add_theme_stylebox_override("normal", Poster.box(colors.second, Color.TRANSPARENT, 0, 6))
		row.add_child(line)
		list.add_child(row)
	if news.is_empty():
		list.add_child(Poster.text("Rien à signaler. Le rédacteur est à la pêche.", 16))
