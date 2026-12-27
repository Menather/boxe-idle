class_name AutoButton
extends Button
## Marche et arrêt des combats auto. Rouge avec un signe lecture à l'arrêt, jaune avec un
## signe pause en marche ou en attente : le signe se dessine, il n'existe pas dans les polices du web.

const ICON: float = 40.0

var colors: Poster
var running: bool = false:
	set(on):
		if running != on or text == "":
			running = on
			_dress()
## Vrai quand il attend le joueur, voir AutoMode.is_stuck.
var stuck: bool = false:
	set(on):
		if stuck != on:
			stuck = on
			_dress()


static func create(palette: Poster, action: Callable) -> AutoButton:
	var b: AutoButton = AutoButton.new()
	b.colors = palette
	b.custom_minimum_size = Vector2(196, 46)
	b.pressed.connect(action)
	b.running = false
	return b


func _dress() -> void:
	text = (Lang.t("Auto en attente") if stuck else Lang.t("Combats auto : ON")) if running else Lang.t("Combats auto : OFF")
	tooltip_text = Lang.t("Met les combats auto en pause.") if running else Lang.t("Ton entraîneur choisit et lance les combats à ta place.")
	var ink: Color = colors.ink if running else colors.paper
	for state: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		add_theme_color_override(state, ink)
	for state: String in ["normal", "hover", "pressed"]:
		var fill: Color = colors.second if running else colors.main
		var box: StyleBoxFlat = Poster.box(fill.lightened(0.15) if state == "hover" else fill, colors.paper, 3)
		box.content_margin_left = ICON
		add_theme_stylebox_override(state, box)
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = Vector2(ICON * 0.5 + 3.0, size.y * 0.5)
	if running:
		for x: float in [-7.0, 2.0]:
			Press.flat(self, Press.box(c.x + x, c.y - 9, 5, 18), colors.ink)
	else:
		Press.flat(self, [c + Vector2(-7, -10), c + Vector2(10, 0), c + Vector2(-7, 10)], colors.paper)
