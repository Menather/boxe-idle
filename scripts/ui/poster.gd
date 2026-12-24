class_name Poster
extends RefCounted
## Direction artistique : la palette de quatre encres, la même partout, police d'affiche, thème.

const FONT: FontFile = preload("res://assets/fonts/affiche.ttf")

static var inks: Dictionary = Data._load("palette")
static var looks: Dictionary = Data._load("looks")

var paper: Color
var ink: Color
var main: Color
var second: Color


static func palette() -> Poster:
	var p: Poster = Poster.new()
	p.paper = Color(inks.paper)
	p.ink = Color(inks.ink)
	p.main = Color(inks.main)
	p.second = Color(inks.second)
	return p


## Couleur d'un boxeur : `skins`, `tints` (cheveux) ou `colors` (short) de data/looks.json.
func dye(list: String, i: int) -> Color:
	var value: String = looks[list][clampi(i, 0, looks[list].size() - 1)][1]
	return get(value) if value in inks else Color(value)


static func box(fill: Color, border: Color = Color.TRANSPARENT, width: int = 0, margin: int = 10) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin * 0.6
	s.content_margin_bottom = margin * 0.6
	return s


## Carte mise en avant : épais filet rouge à gauche.
func active_box() -> StyleBoxFlat:
	var s: StyleBoxFlat = box(paper.lightened(0.35), main, 4, 12)
	s.border_width_left = 12
	s.content_margin_left = 24
	return s


func theme() -> Theme:
	var t: Theme = Theme.new()
	# Un doigt demande des boutons plus hauts qu'une souris.
	var high: float = Phone.pick(0.0, 6.0)
	t.default_font_size = 17
	t.set_color("font_color", "Label", ink)
	for type: String in ["Button", "OptionButton"]:
		t.set_font("font", type, FONT)
		t.set_font_size("font_size", type, 22)
		for state: String in ["font_color", "font_focus_color"]:
			t.set_color(state, type, ink)
		t.set_color("font_hover_color", type, ink)
		t.set_color("font_pressed_color", type, paper)
		t.set_color("font_hover_pressed_color", type, paper)
		t.set_color("font_disabled_color", type, Color(ink, 0.45))
		t.set_stylebox("normal", type, box(paper, ink, 3))
		t.set_stylebox("hover", type, box(second, ink, 3))
		t.set_stylebox("pressed", type, box(ink, ink, 3))
		t.set_stylebox("disabled", type, box(paper, Color(ink, 0.35), 3))
		t.set_stylebox("focus", type, box(Color.TRANSPARENT, main, 3))
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			_heighten(t.get_stylebox(state, type), high)
	t.set_type_variation("Primary", "Button")
	t.set_color("font_color", "Primary", paper)
	t.set_color("font_focus_color", "Primary", paper)
	t.set_color("font_hover_color", "Primary", paper)
	t.set_stylebox("normal", "Primary", box(main, ink, 3))
	t.set_stylebox("hover", "Primary", box(ink, ink, 3))
	for state: String in ["normal", "hover"]:
		_heighten(t.get_stylebox(state, "Primary"), high)
	# Onglets : simple filet sous le mot, bloc d'encre pour l'onglet ouvert.
	t.set_type_variation("Tab", "Button")
	var under: StyleBoxFlat = box(Color.TRANSPARENT, ink, 0)
	under.border_width_bottom = 4
	t.set_stylebox("normal", "Tab", under)
	var hover: StyleBoxFlat = box(second, ink, 0)
	hover.border_width_bottom = 4
	t.set_stylebox("hover", "Tab", hover)
	if Phone.on:
		# Au doigt, le survol resterait allumé sur le dernier bouton touché.
		for type: String in ["Button", "OptionButton", "Primary", "Tab"]:
			t.set_stylebox("hover", type, t.get_stylebox("normal", type))
	t.set_stylebox("normal", "LineEdit", box(paper, ink, 3))
	t.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, main, 3))
	t.set_font("font", "LineEdit", FONT)
	t.set_font_size("font_size", "LineEdit", 24)
	t.set_color("font_color", "LineEdit", ink)
	t.set_color("caret_color", "LineEdit", main)
	t.set_color("font_placeholder_color", "LineEdit", Color(ink, 0.5))
	t.set_stylebox("panel", "PanelContainer", box(paper, ink, 3, 12))
	t.set_stylebox("panel", "PopupMenu", box(paper, ink, 3))
	t.set_stylebox("hover", "PopupMenu", box(second))
	t.set_color("font_color", "PopupMenu", ink)
	t.set_color("font_hover_color", "PopupMenu", ink)
	t.set_font_size("font_size", "PopupMenu", 18)
	for state: String in ["normal", "focus"]:
		_heighten(t.get_stylebox(state, "LineEdit"), high)
	t.set_stylebox("background", "ProgressBar", box(paper, ink, 3, 0))
	t.set_stylebox("fill", "ProgressBar", box(main, ink, 3, 0))
	t.set_stylebox("panel", "TooltipPanel", box(paper, ink, 3, 8))
	t.set_color("font_color", "TooltipLabel", ink)
	t.set_font_size("font_size", "TooltipLabel", 16)
	var grabber: StyleBoxFlat = box(ink, ink, 0, 4)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", grabber)
	t.set_stylebox("scroll", "VScrollBar", box(Color(ink, 0.15), ink, 0, 4))
	return t


static func _heighten(style: StyleBox, by: float) -> void:
	style.content_margin_top += by
	style.content_margin_bottom += by


## Texte courant. Jamais plus petit que 16 sur un téléphone.
static func text(content: String, size: int = 17, wrap: bool = false) -> Label:
	size = maxi(size, Phone.pick(0, 16))
	var l: Label = Label.new()
	l.text = content
	l.add_theme_font_size_override("font_size", size)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Titre en lettres d'affiche.
static func title(content: String, size: int = 32, color: Variant = null) -> Label:
	var l: Label = text(content, size)
	l.add_theme_font_override("font", FONT)
	if color != null:
		l.add_theme_color_override("font_color", color)
	return l


## Rétrécit une ligne trop longue pour sa place, plutôt que d'en couper la fin.
static func fit(label: Label, smallest: int) -> void:
	smallest = maxi(smallest, Phone.pick(0, 14))
	var full: int = label.get_theme_font_size("font_size")
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.resized.connect(func() -> void:
		var size: int = full
		while size > smallest and label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > label.size.x:
			size -= 1
		if size != label.get_theme_font_size("font_size"):
			label.add_theme_font_size_override("font_size", size))


static func button(content: String, action: Callable, primary: bool = false) -> Button:
	var b: Button = Button.new()
	b.text = content
	if action.is_valid():
		b.pressed.connect(action)
	if primary:
		b.theme_type_variation = "Primary"
	return b


## Durée réelle, en minutes et secondes.
static func duration(seconds: float) -> String:
	var total: int = int(ceilf(seconds))
	return Lang.t("%d min %02d") % [total / 60, total % 60]


## Durée au calendrier : des semaines, puis des années.
static func span(weeks: int, short: bool = false) -> String:
	if weeks < 52 and short:
		return Lang.t("%d sem.") % weeks
	if weeks < 52:
		return Lang.t("%d semaine%s") % [weeks, Lang.s(weeks)]
	return Lang.t("%d an%s") % [weeks / 52, Lang.s(weeks / 52)]


static func defenses(count: int) -> String:
	return Lang.t("aucune défense") if count == 0 else Lang.t("%d défense%s") % [count, Lang.s(count)]


## Apparence des boxeurs du monde, stable car tirée de leur identifiant.
static func look_of(b: Boxer) -> Dictionary:
	var h: int = hash(b.last_name + str(b.id))
	return {"hair": h % looks.hair.size(), "face": (h >> 5) % looks.face.size(),
		"shorts": (h >> 9) % looks.shorts.size(), "color": 1, "skin": 1}
