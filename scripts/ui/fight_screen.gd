class_name FightScreen
extends Control
## Combat automatique, puis résumé qui explique le résultat.

signal closed

var colors: Poster
var career: Career
var outcome: Dictionary
var foe_look: Dictionary

var _view: FightView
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
	_view.headline = "Championnat %s" % career.world.belts[offer.belt].of if offer.belt >= 0 else "Que le meilleur gagne"
	_view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_view.finished.connect(_show_summary)
	add_child(_view)
	_controls = HBoxContainer.new()
	_controls.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	_controls.offset_left = -270
	_controls.offset_top = -58
	_controls.offset_right = -16
	_controls.offset_bottom = -12
	add_child(_controls)
	var fast: Button = Poster.button("Vitesse ×2", Callable())
	fast.toggle_mode = true
	fast.toggled.connect(func(on: bool) -> void: _view.speed = 2.0 if on else 1.0)
	fast.size_flags_horizontal = SIZE_EXPAND_FILL
	_controls.add_child(fast)
	var skip: Button = Poster.button("Passer", _view.skip)
	skip.size_flags_horizontal = SIZE_EXPAND_FILL
	_controls.add_child(skip)


func _show_summary() -> void:
	_controls.queue_free()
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
	picture.custom_minimum_size = Vector2(270, 430)
	row.add_child(picture)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 9)
	row.add_child(column)
	column.add_child(Poster.title("Victoire !" if won else "Défaite", 76, colors.main))
	var how: String = {"ko": "par K.-O. au round %d" % r.last_round, "tko": "par arrêt de l'arbitre au round %d" % r.last_round, "points": "aux points"}[r.method]
	column.add_child(Poster.text("%s %s, %s." % ["Contre" if not won else "Face à", outcome.offer.boxer.full_name(), how], 18, true))
	column.add_child(Poster.title("Pourquoi", 26))
	for reason: String in outcome.reasons:
		column.add_child(Poster.text("• " + reason, 17, true))
	if outcome.advice != "":
		column.add_child(Poster.text(outcome.advice, 17, true))
	column.add_child(Poster.text("Coups touchés : %d sur %d, contre %d sur %d pour lui." % [r.landed[0], r.thrown[0], r.landed[1], r.thrown[1]], 16, true))
	var rank: String = "Rang national : n° %d" % outcome.rank_after
	if outcome.offer.fair:
		rank = "Hors classement"
	elif outcome.rank_after != outcome.rank_before:
		var move: int = outcome.rank_before - outcome.rank_after
		rank += " (%s%d place%s)" % ["+" if move > 0 else "", move, "s" if absi(move) > 1 else ""]
	column.add_child(Poster.title(rank, 24))
	column.add_child(Poster.title("Bourse : %s" % Poster.money(outcome.purse), 24))
	column.add_child(Poster.title("%d semaines ont passé" % outcome.weeks, 24))
	column.add_child(Poster.text("Récupération : %s. Tu as %d ans." % [Poster.duration(career.recovery), int(career.age())], 17, true))
	var back: Button = Poster.button("Retour au camp", func() -> void: closed.emit(), true)
	back.custom_minimum_size.y = 56
	column.add_child(back)


## Zone illustrée, où l'impression est usée. Le résumé, lui, se lit au propre.
func picture() -> Rect2:
	return _view.picture() if _view.is_processing() else Rect2()
