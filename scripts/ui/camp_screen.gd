class_name CampScreen
extends Control
## Écran principal : affiche d'entraînement à gauche, décisions à droite.

signal fight_requested(offer: Dictionary)
signal work_requested
signal retire_requested

## Hauteur du cartouche sous l'affiche.
const CAPTION: float = 112.0
const TROPHIES: int = 4
## Largeur pour laquelle les affiches d'entraînement sont dessinées.
const POSTER_WIDTH: float = 716.0
## Hauteur qu'il leur faut pour montrer le boxeur de la tête aux pieds.
const POSTER_HEIGHT: float = 470.0
const TABS: Array[String] = ["Camp", "Combats", "Classement", "Actus", "Trophées", "Sponsors"]
const SPONSORS: int = 5
## Ordre des onglets à l'écran, par numéro dans TABS.
const ORDER: Array[int] = [0, 1, SPONSORS, 2, 3, TROPHIES]

var career: Career
var colors: Poster
var speed: float = 1.0
var tab: int = 0
var notice: String = ""
## Le combat dont on revient, `won` et `wounds` : le boxeur souffle d'abord dans la salle.
var bout: Dictionary = {}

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
## Secondes à passer encore dans la salle, et stats déjà au plafond.
var _rest: float = 0.0
var _full: Array = []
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
var _plate: PanelContainer
var _phone_bar: Control
## Place des listes sur téléphone, où acheter ou travailler reconstruit tout l'onglet.
var _places: Dictionary = {}
var _side: VBoxContainer
var _auto_gear: GearButton
## Bilan de la séance auto, en haut à droite de l'affiche.
var _tally: AutoTally
var _recovering_lines: Array = Data._load("phrases").recovering


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build()
	career.shift_ended.connect(_on_shift_ended)
	career.title_expired.connect(func(of: String) -> void: announce(Lang.cap(Lang.t("Ceinture %s perdue : pas défendue à temps") % of)))


func _build() -> void:
	if Phone.on:
		_build_phone()
		return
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
	_make_header_labels()
	line.add_child(_header)
	if career.prestige() > 0:
		line.add_child(Poster.title(Lang.t("Prestige %d : %s") % [career.prestige(), Career.bonus_text(Career.lineage_bonus(career.lineage))], 24, colors.second))
	line.add_child(_date)
	line.add_child(_money)
	_add_tools(line)
	line.add_child(SettingsPanel.button())

	_make_view()
	_view.anchor_right = 0.56
	_view.anchor_bottom = 1.0
	_view.offset_top = 66
	_view.margin = CAPTION + 42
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
	_make_plate()
	_plate.anchor_top = 1.0
	_plate.anchor_right = 0.56
	_plate.anchor_bottom = 1.0
	_plate.offset_top = -CAPTION
	_make_notice()
	_notice.position = Vector2(36, 100)
	_make_tally()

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
	side.add_child(_make_tabs())
	side.add_child(_make_body())
	show_tab(tab)


func _make_header_labels() -> void:
	_header = Poster.title(career.player.full_name(), Phone.pick(34, 28, 24), colors.paper)
	_header.size_flags_horizontal = SIZE_EXPAND_FILL
	_header.clip_text = true
	_date = Poster.title("", Phone.pick(24, 20), colors.paper)
	_money = Poster.title("", Phone.pick(30, 28, 26), colors.second)


## Vitesse et argent, dans l'atelier seulement.
func _add_tools(line: Container) -> void:
	_speed = Poster.button("", _cycle_speed)
	_speed.custom_minimum_size = Vector2(150, 0)
	_speed.size_flags_vertical = SIZE_SHRINK_CENTER
	_speed.tooltip_text = Lang.t("Accélère l'entraînement et la récupération, pour les tests. Le calendrier, lui, n'avance qu'en combattant ou en travaillant.")
	line.add_child(_speed)
	var gift: Button = Poster.button("+%s" % career.cash(Data.balance.test.money), career.add_test_money)
	gift.size_flags_vertical = SIZE_SHRINK_CENTER
	gift.tooltip_text = Lang.t("De l'argent tombé du ciel, pour les tests.")
	line.add_child(gift)
	for tool: Button in [_speed, gift]:
		tool.visible = Data.workshop


func _make_view() -> void:
	_view = TrainingView.new()
	_view.colors = colors
	_view.look = career.look
	var family: Array = TrophyTab.family(career)
	_view.kin = family.slice(0, -1).map(func(e: Dictionary) -> Dictionary: return e.look)
	for entry: Dictionary in family:
		for scope: String in entry.titles:
			if int(entry.titles[scope]) > 0:
				_view.belts[scope] = int(_view.belts.get(scope, 0)) + int(entry.titles[scope])
	_view.coach = StoryScreen.coach_of(career)
	_view.voice = CornerScene.voice_of(career.lineage)
	_full = _full_stats()
	if not bout.is_empty() and career.recovery > 0.0:
		_rest = CornerScene.data.times.rest
		_view.wounds = bout.wounds
		_view.corner.say("won" if bout.won else "lost")
	_view.coach_woken.connect(career.wake_coach)
	_view.turtle_petted.connect(career.pet_turtle)
	add_child(_view)


func _full_stats() -> Array:
	return range(Boxer.STAT_COUNT).filter(func(stat: int) -> bool: return career.is_capped(stat))


## L'entraîneur fête une stat qui vient d'atteindre son plafond.
func _watch_caps() -> void:
	var full: Array = _full_stats()
	if full.any(func(stat: int) -> bool: return not stat in _full):
		_view.corner.cheer()
	_full = full


## Le cartouche : ce que fait le boxeur, où il en est, et les combats auto.
func _make_plate() -> void:
	_plate = PanelContainer.new()
	_plate.add_theme_stylebox_override("panel", Poster.box(colors.ink, colors.ink, 0, Phone.pick(18, 12)))
	add_child(_plate)
	var caption: VBoxContainer = VBoxContainer.new()
	caption.add_theme_constant_override("separation", Phone.pick(0, 5))
	_plate.add_child(caption)
	_caption = Poster.title("", Phone.pick(28, 25, 22), colors.second)
	_caption_text = Poster.text("", 16)
	_status = Poster.text("", 16)
	for l: Label in [_caption_text, _status]:
		l.add_theme_color_override("font_color", colors.paper)
	_recovery_bar = ProgressBar.new()
	_recovery_bar.show_percentage = false
	_recovery_bar.custom_minimum_size.y = 12
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var words: VBoxContainer = VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	for l: Label in [_caption, _caption_text]:
		l.clip_text = true
		words.add_child(l)
	if Phone.on:
		# Trop étroit pour tout mettre de front ; deux lignes réservées, pour que rien ne saute.
		_caption_text.visible = false
		_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_status.custom_minimum_size.y = 46
		_status.max_lines_visible = 2
		_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.add_child(words)
		caption.add_child(_status)
		caption.add_child(_recovery_bar)
		caption.add_child(top)
		_build_auto(top)
		_auto.size_flags_horizontal = SIZE_EXPAND_FILL
		_auto.custom_minimum_size.y = 50
		_auto_gear.custom_minimum_size = Vector2(60, 50)
		return
	caption.add_child(top)
	top.add_child(words)
	_build_auto(top)
	caption.add_child(_status)
	caption.add_child(_recovery_bar)


func _make_notice() -> void:
	_notice = Poster.title(notice, 20, colors.paper)
	_notice.add_theme_stylebox_override("normal", Poster.box(colors.main, colors.ink, 3))
	_notice.z_index = 1
	add_child(_notice)
	announce(notice)


func _make_tally() -> void:
	_tally = AutoTally.create(career, colors)
	add_child(_tally)


## Dans le coin de l'affiche, sous l'annonce quand il y en a une.
func _place_tally() -> void:
	_tally.refresh()
	if not _view.is_visible_in_tree():
		_tally.visible = false
		return
	var art: Rect2 = Rect2(_view.position, _view.size * _view.scale)
	_tally.position = art.position + Vector2(art.size.x - _tally.size.x - 10.0, 10.0)
	if _notice.visible and _notice.get_rect().intersects(_tally.get_rect()):
		_tally.position.y = _notice.position.y + _notice.size.y + 6.0


func _make_tabs() -> HBoxContainer:
	var tabs: HBoxContainer = HBoxContainer.new()
	var group: ButtonGroup = ButtonGroup.new()
	_tab_buttons.resize(TABS.size())
	for i in ORDER:
		var b: Button = Poster.button(Lang.t(TABS[i]), show_tab.bind(i))
		b.theme_type_variation = "Tab"
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == tab
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		tabs.add_child(b)
		_tab_buttons[i] = b
	return tabs


func _make_body() -> VBoxContainer:
	_body = VBoxContainer.new()
	_body.size_flags_vertical = SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	return _body


# --- Téléphone ---------------------------------------------------------------

## Debout : affiche et cartouche au-dessus du camp seulement, onglets sous le pouce.
## Couché : comme sur PC, affiche à gauche et onglets à droite.
func _build_phone() -> void:
	_phone_bar = PanelContainer.new()
	_phone_bar.add_theme_stylebox_override("panel", Poster.box(colors.ink, colors.ink, 0, 12))
	add_child(_phone_bar)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	_phone_bar.add_child(rows)
	_make_header_labels()
	var first: HBoxContainer = HBoxContainer.new()
	var second: HBoxContainer = HBoxContainer.new() if Phone.tall else first
	for line: HBoxContainer in ([first, second] if Phone.tall else [first]):
		line.add_theme_constant_override("separation", 12)
		rows.add_child(line)
	first.add_child(_header)
	if Phone.tall:
		first.add_child(_money)
		_date.size_flags_horizontal = SIZE_EXPAND_FILL
		second.add_child(_date)
	else:
		first.add_child(_date)
		first.add_child(_money)
	_add_tools(second)
	for tool: Button in [_speed, second.get_child(-1)]:
		tool.custom_minimum_size.x = 0
		tool.add_theme_font_size_override("font_size", 16)
	second.add_child(SettingsPanel.button())
	_make_view()
	_view.margin = 56.0
	_make_plate()
	_make_notice()
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_make_tally()
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 8)
	add_child(_side)
	var tabs: HBoxContainer = _make_tabs()
	tabs.add_theme_constant_override("separation", 0)
	if not Phone.tall:
		_side.add_child(tabs)
	_side.add_child(_make_body())
	if Phone.tall:
		_side.add_child(tabs)
	for b: Button in _tab_buttons:
		b.add_theme_font_size_override("font_size", 19)
		b.clip_text = true
		# Six onglets : chacun prend la place de son mot, et le camp celle de ses cartes en attente.
		var word: String = Lang.t("Camp (%d)") % 9 if b == _tab_buttons[0] else b.text
		b.size_flags_stretch_ratio = Poster.FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 10.0
		b.custom_minimum_size.y = Phone.pick(0, 58, 48)
		for state: String in ["normal", "hover", "pressed"]:
			var style: StyleBoxFlat = b.get_theme_stylebox(state).duplicate()
			style.content_margin_left = 2
			style.content_margin_right = 2
			b.add_theme_stylebox_override(state, style)
	resized.connect(_place_phone)
	_phone_bar.minimum_size_changed.connect(_place_phone)
	_plate.minimum_size_changed.connect(_place_phone)
	show_tab(tab)


func _place_phone() -> void:
	if size.x <= 0.0:
		return
	var top: float = _phone_bar.get_combined_minimum_size().y
	var caption: float = _plate.get_combined_minimum_size().y
	_phone_bar.position = Vector2.ZERO
	_phone_bar.size = Vector2(size.x, top)
	_notice.position = Vector2(10, top + 8)
	var art: Rect2
	if Phone.tall:
		var trophies: bool = tab == TROPHIES
		art = Rect2(0, top, size.x, clampf(size.y * (0.34 if trophies else 0.29), 190.0, 340.0))
		_plate.position = Vector2(0, art.end.y)
		_plate.size = Vector2(size.x, caption)
		var from: float = top if tab != 0 else _plate.position.y + caption
		if trophies:
			from = art.end.y
		elif tab != 0 and _notice.visible:
			# Rien à cacher sous l'annonce : la liste lui fait de la place.
			from = _notice.position.y + _notice.size.y
		_side.position = Vector2(12, from + 8)
	else:
		var wide: float = roundf(size.x * 0.42)
		art = Rect2(0, top, wide, size.y - top - caption)
		_plate.position = Vector2(0, art.end.y)
		_plate.size = Vector2(wide, caption)
		_side.position = Vector2(wide + 12, top + 6)
	_side.size = Vector2(size.x - _side.position.x - 12, size.y - _side.position.y - 6)
	for drawing: Control in [_view, _room]:
		if drawing != null:
			Phone.shrink(drawing, art, POSTER_WIDTH, POSTER_HEIGHT if drawing == _view else 0.0)
	_view.visible = tab == 0 or (not Phone.tall and tab != TROPHIES)
	_plate.visible = tab == 0 or not Phone.tall
	if _card != null:
		_place_card()


## Debout, une carte attend qu'on revienne au camp : ailleurs, elle cacherait la liste.
func _place_card() -> void:
	_card.visible = _view.visible
	var wide: float = (size.x if Phone.tall else _side.position.x - 12.0) - 16.0
	_card.anchor_top = 0.0
	_card.anchor_right = 0.0
	_card.anchor_bottom = 0.0
	_card.grow_vertical = GROW_DIRECTION_END
	_card.size = Vector2(wide, 0)
	_card.position = Vector2(8, maxf(_phone_bar.size.y + 6.0, _plate.position.y + _plate.size.y - _card.get_combined_minimum_size().y - 8.0))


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
	if offer.is_empty() and not career.auto.works(career):
		return (Lang.t("l'entraînement, puis il attendra, aucun combat à %d %%.") if career.auto.is_training(career) else Lang.t("aucun combat à %d %% pour l'instant.")) % career.auto.chance
	if offer.is_empty():
		return (Lang.t("l'entraînement, puis au travail, aucune affiche à %d %%.") if career.auto.is_training(career) else Lang.t("au travail, aucune affiche à %d %%.")) % career.auto.chance
	var foe: Boxer = offer.boxer
	var before: String = Lang.t("l'entraînement, puis ") if career.auto.is_training(career) else ""
	if offer.holder == 0:
		before += Lang.t("ta ceinture contre ")
	return Lang.t("%s%s (%d %%)") % [before, foe.first_name if offer.fair else foe.full_name(), roundi(offer.chance * 100.0)]


## Pourquoi l'auto ne fait rien, puis ce que le joueur peut y faire.
func _auto_excuse() -> String:
	var auto: AutoMode = career.auto
	if career.offers.any(auto.accepts):
		return Lang.t("Seule une légende passe ta barre de %d %%. Elle se boxe à la main : à toi !") % auto.chance
	var way: String = Lang.t("Achète, travaille ou baisse ta barre.")
	if AutoMode.buying_unlocked(career):
		way = Lang.t("Active l'achat auto : il ira travailler.")
	elif not career.all_capped():
		way = Lang.t("Entraîne-toi : tes chances montent.")
	return Lang.t("Ta barre est à %d %%, le meilleur combat à %d %%.") % [auto.chance, AutoMode.best_chance(career)] + Phone.pick("\n", " ") + way


## Du nouveau derrière un onglet : il passe au jaune.
func _light_tab(index: int, on: bool) -> void:
	var style: StyleBoxFlat = _tab_buttons[index].get_theme_stylebox("normal")
	var fill: Color = colors.second if on else Color.TRANSPARENT
	if style.bg_color != fill:
		style = style.duplicate()
		style.bg_color = fill
		_tab_buttons[index].add_theme_stylebox_override("normal", style)


## Les sponsors qui viennent de remarquer le boxeur, une fois le bandeau libre.
func _announce_sponsors() -> void:
	_light_tab(SPONSORS, tab != SPONSORS and not Sponsors.waiting(career, Sponsors.TOLD).is_empty())
	if notice != "" or tab == SPONSORS:
		return
	var fresh: Array = Sponsors.waiting(career, Sponsors.NEW)
	if not fresh.is_empty():
		Sponsors.mark(career, Sponsors.TOLD)
		announce(Lang.t("Un sponsor s'intéresse à toi : %s") % fresh[0].name if fresh.size() == 1 else Lang.t("%d sponsors s'intéressent à toi") % fresh.size())


## Où en est la salle, d'une génération à l'autre.
func _gym_text() -> String:
	return [Lang.t("Un seau, une fuite, une tortue. Tout ce qu'il faut."), Lang.t("Une photo au mur. Ça cache une fissure."),
		Lang.t("Un abat-jour ! On se croirait dans un palace."), Lang.t("Un tapis. Pour une fois, on est content d'y être."),
		Lang.t("Un vrai fauteuil. Le ressort est d'époque."), Lang.t("Un lustre et une fuite. Le grand luxe.")][mini(career.prestige(), 5)]


## Bandeau passager en haut de l'affiche.
func announce(message: String) -> void:
	notice = message
	_notice.text = message
	_notice.reset_size()
	if Phone.on:
		_notice.size = Vector2(size.x - 20.0, 0) if Phone.tall else Vector2(size.x * 0.42 - 20.0, 0)
		if _side != null:
			_place_phone()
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
	if Phone.on:
		if not _view.visible:
			return Rect2()
		var art: Rect2 = Rect2(_view.position, _view.size * _view.scale)
		if _card != null and _card.visible:
			art.size.y = clampf(_card.position.y - art.position.y, 0.0, art.size.y)
		return _below_tally(art)
	var bottom: float = _card.position.y if _card != null and _card.visible else _view.position.y + _view.size.y - CAPTION
	return _below_tally(Rect2(_view.position, Vector2(_view.size.x, bottom - _view.position.y)))


## Le bilan de la séance se lit aussi : l'usure commence en dessous.
func _below_tally(art: Rect2) -> Rect2:
	if not _tally.visible:
		return art
	var top: float = minf(_tally.position.y + _tally.size.y, art.end.y)
	return Rect2(art.position.x, top, art.size.x, art.end.y - top)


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
	if Phone.on:
		_place_phone()
	match tab:
		0: _build_camp()
		1:
			var fights: FightsTab = FightsTab.create(career, colors)
			fights.fight_requested.connect(func(offer: Dictionary) -> void: fight_requested.emit(offer))
			fights.work_requested.connect(func() -> void: work_requested.emit())
			fights.places = _places
			_body.add_child(fights)
		2: _body.add_child(RankingTab.create(career, colors, _ranking_view))
		3: _body.add_child(NewsTab.create(career, colors, _news_view))
		SPONSORS:
			var sponsors: SponsorsTab = SponsorsTab.create(career, colors)
			sponsors.places = _places
			_body.add_child(sponsors)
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
		if Phone.on:
			_room.margin = 0.0
			add_child(_room)
			move_child(_room, _view.get_index() + 1)
			return
		_room.anchor_right = _view.anchor_right
		_room.anchor_bottom = _view.anchor_bottom
		_room.offset_top = _view.offset_top
		_room.margin = CAPTION
		add_child(_room)
		move_child(_room, _view.get_index() + 1)


## Pose la prochaine carte sur le bas de l'affiche, si aucune n'est déjà là.
func _deal_card() -> void:
	if career.cards.is_empty() or _card != null or tab == TROPHIES or (Phone.tall and tab != 0):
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
	if Phone.on:
		_card.minimum_size_changed.connect(_place_card)
		_place_card()
	Sound.play("trophee" if career.cards[0].trophy or career.cards[0].has("dare") else "evenement")


func _clear_card() -> void:
	_card.queue_free()
	_card = null


## Ce qui, en changeant, oblige à reconstruire l'onglet.
func _signature() -> Variant:
	match tab:
		0: return [career.gear.duplicate(), career.training, career.can_retire(), Dares.shown(career).map(func(o: Dictionary) -> String: return o.id)]
		1: return [career.offers.map(func(o: Dictionary) -> int: return o.boxer.id), career.can_fight(), career.world.week, career.shifts]
		2: return [career.world.week, career.call_week]
		SPONSORS: return SponsorsTab.signature(career)
		TROPHIES: return [career.trophies.size(), career.journal.size(), career.player.fights()]
	return [career.world.news.size(), career.world.news[-1] if not career.world.news.is_empty() else null]


func _process(delta: float) -> void:
	var week: int = career.world.week
	var player: Boxer = career.player
	_date.text = Lang.t("%d ans · %s") % [int(career.age()), Lang.t("semaine %d") % (week % 52 + 1)]
	_money.text = career.cash(career.money)
	var called: String = Career.nickname_text(career.nickname)
	_header.text = player.full_name() + (Lang.t(", champion %s") % career.world.belts[player.belt].of if player.belt >= 0 else (Lang.t(", « %s »") % called if called != "" else ""))
	_speed.text = Lang.t("Vitesse ×%d") % int(speed)
	var tier: int = career.tier(career.training)
	var stat: String = Data.stat_ids[career.training]
	var improving: int = career.improving_stat()
	var auto: bool = career.auto.on
	_auto.running = auto
	_auto.stuck = career.auto.is_stuck(career)
	var working: bool = career.shift > 0.0
	if _view.visible:
		_rest = maxf(0.0, _rest - delta)
	var resting: bool = _rest > 0.0 and career.recovery > 0.0 and not working
	_view.stat = "travail" if working else ("salle" if resting else stat)
	_view.tier = career.job_index() if working else (1 if resting else tier)
	_watch_caps()
	_view.tempo = 1.0 if working else (0.55 if career.recovery > 0.0 else 1.0)
	var item: Dictionary = career.job() if working else Data.equipment["items"][stat][tier - 1]
	_caption.text = item.name if working else career.gear_name(career.training)
	_caption_text.text = item.text
	if resting:
		_caption.text = Lang.t("La vieille salle")
		_caption_text.text = _gym_text()
	_recovery_bar.visible = working or career.recovery > 0.0
	# Sur PC, l'explication de l'auto prend deux lignes : la légende lui laisse la place.
	if not Phone.on:
		_caption_text.visible = not _auto.stuck or _recovery_bar.visible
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
		if career.auto.is_stuck(career):
			_status.text = _auto_excuse()
		elif auto:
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
	_place_tally()
	_announce_sponsors()
	if Phone.tall:
		_tab_buttons[0].text = Lang.t("Camp") if career.cards.is_empty() or tab == 0 else Lang.t("Camp (%d)") % career.cards.size()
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
	var list: VBoxContainer = _body
	if Phone.on:
		var parts: Array = Phone.list(6)
		_body.add_child(parts[0])
		list = parts[1]
		Phone.keep_scroll(parts[0], _places, "camp")
	if not Dares.shown(career).is_empty():
		var dares: DareStrip = DareStrip.create(career, colors)
		list.add_child(dares)
		_live.append(dares.refresh)
	for stat in Boxer.STAT_COUNT:
		list.add_child(_stat_row(stat))
	var foot: BoxContainer = BoxContainer.new()
	foot.vertical = Phone.on
	list.add_child(foot)
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Poster.box(colors.second, colors.ink, 3, 12))
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	foot.add_child(panel)
	# Sur PC, écrit plus petit quand les défis prennent leur place : le plus souvent, une seule ligne.
	var label: Label = Poster.title("", 21 if Phone.on or Dares.shown(career).is_empty() else 18)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(label)
	_live.append(func() -> void: label.text = _goal_text())
	var advice: String = career.merit_hint() if career.can_retire() else Lang.t("Touche une stat pour la travailler. Au plafond, les progrès vont à une autre.")
	var note: Label = Poster.text(advice, 14, true)
	list.add_child(note)
	if career.can_retire():
		var bonus: float = career.merit_bonus()
		var promise: String = Lang.t("Raccrocher les gants\nTon élève : %s partout") % Career.bonus_text(bonus) if bonus > 0.0 else Lang.t("Raccrocher les gants\nTon élève : aucun bonus")
		foot.add_child(Poster.button(promise, func() -> void: retire_requested.emit()))
		# La liste est plus longue que l'écran : la retraite passe devant.
		if Phone.on:
			list.move_child(foot, 0)
			list.move_child(note, 1)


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
	# Sur PC, les défis prennent un peu de hauteur à chaque stat, et le bouton de retraite aussi.
	var slim: bool = not Phone.on and not Dares.shown(career).is_empty()
	var high: float = (58.0 if career.can_retire() else 62.0) if slim else Phone.pick(74.0, 70.0)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var train: Button = Poster.button("", func() -> void:
		career.train(stat)
		_after_choice())
	train.custom_minimum_size = Vector2(0, high)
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
	column.offset_top = 3 if slim else 7
	column.offset_bottom = -7 if slim else -10
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = MOUSE_FILTER_IGNORE
	train.add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(top)
	var name_: Label = Poster.title(Data.stat_labels[stat], Phone.pick(27, 22))
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	name_.clip_text = true
	top.add_child(name_)
	var value: Label = Poster.title("", Phone.pick(27, 22), colors.main)
	top.add_child(value)
	var cap: Label = Poster.title("/ %s" % Lang.decimal(("%.1f" % career.stat_cap(stat)).trim_suffix(".0")), Phone.pick(20, 17))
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
	# Les deux stats du style : l'étoile et leur rythme, puis la remise à côté du prix.
	var gifted: bool = Career.favored(career.player.style, stat)
	if gifted:
		bottom.add_child(Poster.title("★ " + Career.style_speed_text(), 18, colors.main))
	# Le bonus est déjà compté dans la valeur et le plafond affichés.
	if career.prestige() > 0:
		bottom.add_child(Poster.title(Career.bonus_text(Career.lineage_bonus(career.lineage)), 18, colors.main))
	var cost: float = career.upgrade_cost(stat)
	var buy: Button = Poster.button("", func() -> void:
		if career.buy(stat):
			career.train(stat)
			_after_choice())
	buy.custom_minimum_size = Vector2(Phone.pick(238, 186), high)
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
		if gifted:
			var pay: HBoxContainer = HBoxContainer.new()
			pay.alignment = BoxContainer.ALIGNMENT_CENTER
			pay.add_theme_constant_override("separation", 8)
			pay.mouse_filter = MOUSE_FILTER_IGNORE
			pay.add_child(price)
			var off: Label = Poster.title(Career.style_discount_text(), 17)
			off.size_flags_vertical = SIZE_SHRINK_CENTER
			pay.add_child(off)
			lines.add_child(pay)
		else:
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
	# Choisir une stat ou du matériel, c'est déjà repartir s'entraîner.
	_rest = 0.0
	show_tab(0)
