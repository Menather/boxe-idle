class_name AutoTally
extends Button
## Le bilan de la séance auto, dans un coin de l'affiche : combats, argent, places. Il ne retient
## jamais le jeu ; un clic le plie en une ligne, où ne reste que l'argent, un autre le rouvre. Voir AutoMode.session.

var career: Career
var colors: Poster

var _title: Label
var _lines: VBoxContainer
var _bouts: Label
var _money: Label
var _places: Label


static func create(career_: Career, palette: Poster) -> AutoTally:
	var tally: AutoTally = AutoTally.new()
	tally.career = career_
	tally.colors = palette
	return tally


func _ready() -> void:
	tooltip_text = Lang.t("Ce que l'auto a fait depuis son lancement. Touche pour plier ou déplier.")
	pressed.connect(func() -> void: career.auto.session.folded = not career.auto.session.folded)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = MOUSE_FILTER_IGNORE
	column.position = Vector2(10, 5)
	add_child(column)
	_title = Poster.title("", 19, colors.main)
	column.add_child(_title)
	_lines = VBoxContainer.new()
	_lines.add_theme_constant_override("separation", -2)
	_lines.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(_lines)
	_bouts = Poster.text("", 15)
	_money = Poster.text("", 15)
	_places = Poster.text("", 15)
	for label: Label in [_bouts, _money, _places]:
		_lines.add_child(label)
	refresh()


func refresh() -> void:
	var session: Dictionary = career.auto.session
	visible = not session.is_empty()
	if session.is_empty():
		return
	if not session.has("folded"):
		# Sur un téléphone, ouvert, il cacherait le boxeur.
		session.folded = Phone.on
	_title.text = Lang.t("Séance auto : %s") % (career.cash(session.money) if session.folded else AwayPanel._span(career.auto.lasted))
	_lines.visible = not session.folded
	var said: PackedStringArray = []
	if session.fights > 0:
		said.append(Lang.t("%d combat%s, %d gagné%s") % [session.fights, Lang.s(session.fights), session.wins, Lang.s(session.wins)])
	if session.shifts > 0:
		said.append(Lang.t("%d mission%s") % [session.shifts, Lang.s(session.shifts)])
	_bouts.text = ", ".join(said)
	_money.text = Lang.t("Gagné : %s") % career.cash(session.money)
	var climbed: int = session.from - career.world.rank_world(career.player)
	_places.visible = climbed != 0
	_places.text = Lang.t("%s%d place%s au mondial") % ["+" if climbed > 0 else "-", absi(climbed), Lang.s(absi(climbed))]
	var column: Control = get_child(0)
	column.size = column.get_combined_minimum_size()
	size = Vector2(column.size.x + 20.0, maxf(column.size.y + 12.0, Phone.pick(32.0, 40.0)))
