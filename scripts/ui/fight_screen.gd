class_name FightScreen
extends Control
## Combat automatique, puis résumé qui explique le résultat.

signal closed

var colors: Poster
var career: Career
var outcome: Dictionary
var foe_look: Dictionary
## Secondes avant que le résumé se referme seul, 0 pour attendre le joueur.
var auto_close: float = 0.0

var _view: FightView
var _versus: VersusCard
var _controls: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var offer: Dictionary = outcome.offer
	_view = FightView.new()
	_view.colors = colors
	_view.fighters = [career.player, offer.boxer]
	_view.looks = [career.look, foe_look]
	_view.result = outcome.result
	_view.fame = outcome.reputation
	_view.at_home = offer.fair
	_view.headline = outcome.bill if outcome.bill != "" else Lang.t("Que le meilleur gagne")
	_view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_view.finished.connect(_show_summary)
	add_child(_view)
	if outcome.bill != "":
		_show_versus()
	_controls = HBoxContainer.new()
	_controls.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	_controls.offset_left = -350
	_controls.offset_top = -58
	_controls.offset_right = -16
	_controls.offset_bottom = -12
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


## Titre ou rival : l'affiche du face-à-face d'abord, le combat ensuite.
func _show_versus() -> void:
	var offer: Dictionary = outcome.offer
	_versus = VersusCard.new()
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


## Passe l'affiche si elle est là, sinon le combat.
func _skip() -> void:
	if _versus != null:
		_versus.close()
	else:
		_view.skip()


func _show_summary() -> void:
	_controls.queue_free()
	Sound.play({"won": "ceinture"}.get(outcome.title, "victoire") if outcome.won else "defaite")
	_view.set_process(false)
	var won: bool = outcome.won
	var r: FightEngine.Result = outcome.result
	var veil: ColorRect = ColorRect.new()
	veil.color = Color(colors.ink, 0.72)
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(veil)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = 860
	panel.add_theme_stylebox_override("panel", Poster.box(colors.paper, colors.ink, 6, 26))
	center.add_child(panel)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	panel.add_child(row)
	var picture: Portrait = Portrait.create(colors, _view.battered(0), true)
	picture.pose_name = "win" if won else "tired"
	if outcome.title in ["won", "kept"]:
		picture.celebrate(career.world.belts[outcome.offer.belt].scope, Data.countries[career.player.country].id)
	picture.custom_minimum_size = Vector2(270, 430)
	row.add_child(picture)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 9)
	row.add_child(column)
	column.add_child(_verdict())
	var how: String = {"ko": Lang.t("par K.-O. au round %d") % r.last_round, "tko": Lang.t("par arrêt de l'arbitre au round %d") % r.last_round, "points": Lang.t("aux points")}[r.method]
	column.add_child(Poster.text((Lang.t("Contre %s, %s.") if not won else Lang.t("Face à %s, %s.")) % [outcome.offer.boxer.full_name(), how], 18, true))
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
	column.add_child(Poster.title(Lang.t("Bourse : %s") % career.cash(outcome.purse), 24))
	column.add_child(Poster.title(Lang.t("%d semaines ont passé") % outcome.weeks, 24))
	column.add_child(Poster.text(Lang.t("Récupération : %s. Tu as %d ans.") % [Poster.duration(career.recovery), int(career.age())], 17, true))
	var back: Button = Poster.button(Lang.t("Retour aux affiches"), func() -> void: closed.emit(), true)
	back.custom_minimum_size.y = 56
	column.add_child(back)
	if auto_close > 0.0:
		var countdown: Tween = create_tween()
		countdown.tween_method(func(left: float) -> void: back.text = Lang.t("Retour aux affiches (%d)") % ceili(left), auto_close, 0.0, auto_close)
		countdown.tween_callback(closed.emit)


## Le mot de la fin, à la taille qui tient dans la colonne.
func _verdict() -> Label:
	var words: String = Lang.t("Victoire !") if outcome.won else Lang.t("Défaite")
	if outcome.title != "":
		var of: String = career.world.belts[outcome.offer.belt].of
		words = {"won": Lang.t("Champion %s !"), "kept": Lang.t("Toujours champion %s !"), "lost": Lang.t("Titre %s perdu"), "missed": Lang.t("Le titre %s attendra")}[outcome.title] % of
		words = Lang.cap(words)
	var fit: int = 76
	while fit > 30 and Poster.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > 505:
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
	if outcome.reply != "":
		var s: PackedInt32Array = outcome.score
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
		return _versus.picture()
	return _view.picture() if _view.is_processing() else Rect2()
