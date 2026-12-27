class_name FightScreen
extends Control
## Combat automatique, puis résumé qui explique le résultat.

signal closed
## Le combat est réglé : outcome est complet, voir Career.settle.
signal settled

var colors: Poster
var career: Career
## D'abord Career.enter, puis Career.settle quand le combat finit.
var outcome: Dictionary
var foe_look: Dictionary
## Secondes avant que le résumé se referme seul, 0 pour attendre le joueur.
var auto_close: float = 0.0

var _view: FightView
var _versus: VersusCard
var _controls: HBoxContainer
## Les trois consignes du coin, dans l'ordre de FightEngine.ORDERS.
var _orders: HBoxContainer
var _summary: Control
var _countdown: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var offer: Dictionary = outcome.offer
	_view = FightView.new()
	_view.colors = colors
	_view.fighters = [career.player, offer.boxer]
	_view.looks = [career.look, foe_look]
	_view.result = outcome.result
	_view.fame = outcome.reputation
	_view.at_home = offer.fair and not offer.has("special")
	_view.called[0] = Career.nickname_text(career.nickname)
	if Specials.is_legend(offer):
		_view.legend = Specials.of(offer)
	_view.headline = outcome.bill if outcome.bill != "" else Lang.t("Que le meilleur gagne")
	_view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_view.coaches = [{"look": StoryScreen.coach_of(career), "lines": RingCorners.data.own[CornerScene.voice_of(career.lineage)]}, RingCorners.stranger(offer.boxer)]
	_view.finished.connect(_settle)
	add_child(_view)
	if outcome.bill != "":
		_show_versus()
	_controls = HBoxContainer.new()
	_controls.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	add_child(_controls)
	_controls.add_child(SettingsPanel.button())
	var fast: Button = Poster.button(Lang.t("Vitesse ×2"), Callable())
	fast.toggle_mode = true
	fast.toggled.connect(func(on: bool) -> void:
		_view.speed = 2.0 if on else 1.0
		if _versus != null:
			_versus.speed = _view.speed)
	fast.size_flags_horizontal = SIZE_EXPAND_FILL
	_controls.add_child(fast)
	var skip: Button = Poster.button(Lang.t("Passer"), _skip)
	skip.size_flags_horizontal = SIZE_EXPAND_FILL
	_controls.add_child(skip)
	_build_orders()
	resized.connect(adapt)
	adapt()
	if career.player.fights() == 0:
		_view.corners.say(0, "first")
	elif not _view.legend.is_empty():
		# Le point faible se devine, sauf si la lignée l'a déjà trouvé.
		var known: bool = career.knows_weakness(_view.legend.id)
		_view.corners.shout(_view.legend.weak.text if known else Specials.line(career, _view.legend, "hints"))


func _build_orders() -> void:
	_orders = HBoxContainer.new()
	_orders.add_theme_constant_override("separation", 6)
	_orders.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	add_child(_orders)
	var group: ButtonGroup = ButtonGroup.new()
	var labels: Array[String] = [Lang.t("Prudent"), Lang.t("Normal"), Lang.t("K.-O.")]
	for i in FightEngine.ORDERS.size():
		var button: Button = Poster.button(labels[i], _give_order.bind(FightEngine.ORDERS[i]))
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = FightEngine.ORDERS[i] == career.plan()
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		# Sur la bande noire, le noir des boutons enfoncés disparaîtrait.
		for state: String in ["pressed", "hover_pressed"]:
			var red: StyleBox = colors.theme().get_stylebox("normal", "Primary").duplicate()
			red.border_color = colors.paper
			button.add_theme_stylebox_override(state, red)
		_orders.add_child(button)


## La suite du combat est rejouée avec la nouvelle consigne ; ce qui est passé ne bouge pas.
func _give_order(plan: String) -> void:
	if plan == career.plan() or _view.is_over() or career.bout.is_empty():
		return
	career.order(plan, _view.clock)
	_view.result = career.bout.result
	_view.call_order(plan)


func _process(_delta: float) -> void:
	if _orders != null:
		_orders.visible = _versus == null
		for button: Button in _orders.get_children():
			button.disabled = _view.is_over()


## Sur téléphone, la salle et le face-à-face sont réduits. Le combat continue si l'écran tourne.
func adapt() -> void:
	if _summary != null:
		if _summary.get_meta("page") != [Phone.on, Phone.tall]:
			_build_summary()
		return
	_controls.offset_left = Phone.pick(-350, 12.0 - size.x, -370)
	_controls.offset_top = Phone.pick(-58, -62, -60)
	_controls.offset_right = Phone.pick(-16, -12)
	_controls.offset_bottom = Phone.pick(-12, -8)
	_orders.offset_left = Phone.pick(16, 12)
	_orders.offset_right = Phone.pick(316, size.x - 12.0, 330)
	_orders.offset_top = Phone.pick(-58, -124, -60)
	_orders.offset_bottom = Phone.pick(-12, -70, -8)
	for drawing: Control in [_view, _versus]:
		if drawing == null:
			continue
		if not Phone.on:
			drawing.scale = Vector2.ONE
			drawing.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			continue
		drawing.set_anchors_preset(PRESET_TOP_LEFT)
		var area: Rect2 = Rect2(Vector2.ZERO, size - Vector2(0, (128.0 if drawing == _view else 66.0) if Phone.tall else 0.0))
		Phone.shrink(drawing, area, Phone.pick(0, 600.0 if drawing == _view else size.x, size.x * (733.0 if drawing == _view else 640.0) / size.y))
	_view.reserve_left = 328.0
	_view.reserve = 374.0 if not Phone.on else 385.0 / _view.scale.x
	if _versus != null:
		_versus.reserve = 385.0 / _versus.scale.x if Phone.on and not Phone.tall else 0.0
	_view.queue_redraw()


## Les blessures du joueur, qu'il ramène à la salle.
func marks() -> Dictionary:
	return _view.wounds(0)


## Titre ou rival : la conférence de presse ou l'affiche du face-à-face d'abord, le combat ensuite.
func _show_versus() -> void:
	var offer: Dictionary = outcome.offer
	_versus = PressConference.of_fight(career, outcome) if Career.draws_press(outcome) else VersusCard.new()
	_versus.colors = colors
	_versus.looks = [career.look, foe_look]
	_versus.names = [career.player.full_name(), offer.boxer.full_name()]
	_versus.headline = outcome.bill
	_versus.scope = career.world.belts[offer.belt].scope if offer.belt >= 0 else ""
	_versus.score = outcome.score_before if outcome.score_before[0] + outcome.score_before[1] > 0 else PackedInt32Array()
	_versus.taunt = outcome.taunt
	_versus.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_versus.closed.connect(func() -> void:
		_versus.queue_free()
		_versus = null
		_view.process_mode = PROCESS_MODE_INHERIT)
	_view.process_mode = PROCESS_MODE_DISABLED
	add_child(_versus)


## La zone illustrée d'un dessin peut-être réduit.
func _area(drawing: Control) -> Rect2:
	var area: Rect2 = drawing.picture()
	return Rect2(area.position * drawing.scale, area.size * drawing.scale)


## Passe l'affiche si elle est là, sinon le combat.
func _skip() -> void:
	if _versus != null:
		_versus.close()
	else:
		_view.skip()


func _settle() -> void:
	outcome = career.settle()
	settled.emit()
	_show_summary()


func _show_summary() -> void:
	_controls.queue_free()
	_orders.queue_free()
	_orders = null
	Sound.play({"won": "ceinture"}.get(outcome.title, "victoire") if outcome.won else "defaite")
	_view.set_process(false)
	_build_summary()


func _build_summary() -> void:
	if _summary != null:
		_summary.queue_free()
	_summary = Control.new()
	_summary.set_meta("page", [Phone.on, Phone.tall])
	_summary.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_summary)
	var won: bool = outcome.won
	var r: FightEngine.Result = outcome.result
	var veil: ColorRect = ColorRect.new()
	veil.color = Color(colors.ink, 0.72)
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_summary.add_child(veil)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_summary.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = 860
	panel.add_theme_stylebox_override("panel", Poster.box(colors.paper, colors.ink, 6, Phone.pick(26, 14)))
	if Phone.on:
		panel.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
		panel.custom_minimum_size.x = 0
		_summary.add_child(panel)
	else:
		center.add_child(panel)
	var row: BoxContainer = BoxContainer.new()
	row.vertical = Phone.tall
	row.add_theme_constant_override("separation", Phone.pick(26, 12))
	panel.add_child(row)
	var picture: Portrait = Portrait.create(colors, _view.battered(0), true)
	picture.pose_name = "win" if won else "tired"
	if outcome.title in ["won", "kept"]:
		picture.celebrate(career.world.belts[outcome.offer.belt].scope, Data.countries[career.player.country].id)
	picture.custom_minimum_size = Phone.pick(Vector2(270, 430), Vector2(0, size.y * 0.27), Vector2(210, 0))
	row.add_child(picture)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 9)
	var foot: VBoxContainer = column
	if Phone.on:
		foot.size_flags_vertical = SIZE_EXPAND_FILL
		var parts: Array = Phone.list(9)
		foot.add_child(parts[0])
		column = parts[1]
	row.add_child(foot)
	column.add_child(_verdict())
	var how: String = {"ko": Lang.t("par K.-O. au round %d") % r.last_round, "tko": Lang.t("par arrêt de l'arbitre au round %d") % r.last_round, "points": Lang.t("aux points")}[r.method]
	column.add_child(Poster.text((Lang.t("Contre %s, %s.") if not won else Lang.t("Face à %s, %s.")) % [outcome.offer.boxer.full_name(), how], 18, true))
	if Specials.is_free(outcome.offer) and not won:
		column.add_child(Poster.text(Specials.of(outcome.offer).first.text, 17, true))
	column.add_child(Poster.title(Lang.t("Pourquoi"), 26))
	for reason: String in outcome.reasons:
		column.add_child(Poster.text("• " + reason, 17, true))
	if outcome.advice != "":
		column.add_child(Poster.text(outcome.advice, 17, true))
	column.add_child(Poster.text(Lang.t("Coups touchés : %d sur %d, contre %d sur %d pour lui.") % [r.landed[0], r.thrown[0], r.landed[1], r.thrown[1]], 16, true))
	for line: String in _stakes():
		column.add_child(Poster.text(line, 17, true))
	var rank: String = Lang.t("Rang national : n° %d") % outcome.rank_after
	if outcome.offer.fair:
		rank = Lang.t("Hors classement")
	elif outcome.rank_after != outcome.rank_before:
		var move: int = outcome.rank_before - outcome.rank_after
		rank += Lang.t(" (%s%d place%s)") % ["+" if move > 0 else "", move, Lang.s(absi(move))]
	if not outcome.offer.fair:
		rank += Lang.t(", mondial : n° %d") % outcome.world_after
	column.add_child(Poster.title(rank, 24))
	var doubt: String = _rank_note()
	if doubt != "":
		column.add_child(Poster.text(doubt, 16, true))
	column.add_child(Poster.title(Lang.t("Pactole : %s") % career.cash(outcome.purse), 24))
	for dare: Dictionary in outcome.dares:
		column.add_child(Poster.text(Lang.t("Défi relevé : %s. %s.") % [dare.title, dare.effect], 17, true))
	if Specials.is_free(outcome.offer):
		column.add_child(Poster.title(Lang.t("Ça ne t'a rien coûté"), 24))
		column.add_child(Poster.text(Lang.t("Pas une semaine de passée, pas un bleu à soigner. Tu peux remonter sur le ring."), 17, true))
	else:
		column.add_child(Poster.title(Lang.t("%d semaines ont passé") % outcome.weeks, 24))
		column.add_child(Poster.text(Lang.t("Récupération : %s. Tu as %d ans.") % [Poster.duration(career.recovery), int(career.age())], 17, true))
	var back: Button = Poster.button(Lang.t("Retour aux affiches"), func() -> void: closed.emit(), true)
	back.custom_minimum_size.y = 56
	if outcome.title in ["won", "kept"]:
		var choices: HBoxContainer = HBoxContainer.new()
		choices.add_theme_constant_override("separation", 10)
		foot.add_child(choices)
		var share: Button = Poster.button(Lang.t("Affiche à partager"), _share)
		for b: Button in [share, back]:
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			b.custom_minimum_size.y = 56
			b.add_theme_font_size_override("font_size", Phone.pick(22, 18))
			choices.add_child(b)
	else:
		foot.add_child(back)
	if auto_close > 0.0:
		if _countdown != null:
			_countdown.kill()
		_countdown = create_tween()
		_countdown.tween_method(func(left: float) -> void: back.text = Lang.t("Retour aux affiches (%d)") % ceili(left), auto_close, 0.0, auto_close)
		_countdown.tween_callback(closed.emit)


## Regarder son affiche prend du temps : le retour automatique attend.
func _share() -> void:
	auto_close = 0.0
	if _countdown != null:
		_countdown.kill()
	get_tree().call_group("main", "share", TitlePoster.of_fight(career, outcome, _view.battered(0)))


## Le mot de la fin, à la taille qui tient dans la colonne.
func _verdict() -> Label:
	var words: String = Lang.t("Victoire !") if outcome.won else Lang.t("Défaite")
	if Specials.is_free(outcome.offer) and not outcome.won:
		words = Specials.of(outcome.offer).first.verdict
	if outcome.title != "":
		var of: String = career.world.belts[outcome.offer.belt].of
		words = {"won": Lang.t("Champion %s !"), "kept": Lang.t("Toujours champion %s !"), "lost": Lang.t("Titre %s perdu"), "missed": Lang.t("Le titre %s attendra")}[outcome.title] % of
		words = Lang.cap(words)
	var fit: int = Phone.pick(76, 60)
	var room: float = Phone.pick(505.0, size.x - 70.0, size.x - 300.0)
	while fit > 24 and Poster.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > room:
		fit -= 2
	return Poster.title(words, fit, colors.main)


## Champion sans être premier : le rang se compte aux points, pas à la ceinture.
func _rank_note() -> String:
	if not outcome.title in ["won", "kept"]:
		return ""
	var world: World = career.world
	var index: int = outcome.offer.belt
	var place: int = {"nation": outcome.rank_after, "world": outcome.world_after}.get(world.belts[index].scope, world.scope_ranking(index).find(career.player) + 1)
	if place <= 1:
		return ""
	return Lang.t("Champion sans être n° 1 : le rang se compte aux points.") + " " + (Lang.t("Ceux de devant visent plus haut que cette ceinture.")
		if world.title_rank(career.player, index) == 1 else Lang.t("Défends ta ceinture pour monter encore."))


## Ceintures et rivaux : ce que le combat a changé.
func _stakes() -> Array[String]:
	var lines: Array[String] = []
	if outcome.given_up != "":
		lines.append(Lang.t("Une ceinture à la fois : tu rends celle %s.") % outcome.given_up)
	if outcome.expired != "":
		lines.append(Lang.t("Pas défendue à temps, la ceinture %s est repartie.") % outcome.expired)
	if outcome.offer.has("special"):
		var foe: Dictionary = Specials.of(outcome.offer)
		if not Specials.is_free(outcome.offer) or outcome.won:
			lines.append(Lang.t("%s : « %s »") % [foe.name, outcome.reply])
		if outcome.found:
			lines.append(Lang.t("Point faible trouvé ! %s") % foe.weak.text)
		elif Specials.is_legend(outcome.offer) and not outcome.won and not career.knows_weakness(foe.id):
			lines.append(Lang.t("Personne n'est sans point faible. Essaie une autre consigne du coin."))
		return lines
	if outcome.reply != "":
		var s: PackedInt32Array = outcome.score
		if outcome.quit:
			lines.append(Lang.t("Il devient un ancien rival. Lui : « %s »") % outcome.reply)
			return lines
		lines.append(Lang.t("Un rival est né. Lui : « %s »") % outcome.reply if outcome.new_rival
			else Lang.t("Toi %d, lui %d. Son commentaire : « %s »") % [s[0], s[1], outcome.reply])
	return lines


## Musique du combat ; le résumé la coupe pour laisser la place à la fanfare.
func mood() -> String:
	if not _view.is_processing() and _versus == null:
		return ""
	return "championnat" if outcome.offer.belt >= 0 else "combat"


## Zone illustrée, où l'impression est usée. Le résumé, lui, se lit au propre.
func picture() -> Rect2:
	if _versus != null:
		return _area(_versus)
	return _area(_view) if _view.is_processing() else Rect2()
