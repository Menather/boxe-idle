class_name StoryScreen
extends Control
## Dialogue d'arrivée à la salle : Rocco accueille le premier boxeur, puis chaque retraité
## passe les clés au suivant. Répliques et gestes dans data/story.json.

signal closed

## Barre du bas, et hauteur réservée aux bulles.
const BAR: float = 72.0
const TALK: float = 216.0

static var data: Dictionary = Data._load("story")

var colors: Poster
var hero: Dictionary = {"hair": 1, "face": 0, "shorts": 1, "color": 0}
var hero_name: String = "Toi"
var scene: String = "intro"
var coach: Dictionary = data.rocco.look
var coach_name: String = data.rocco.name
## Revu depuis l'accueil : avec les outils de test, une barre donne accès à toutes les scènes.
var replay: bool = false

var _index: int = -1
var _view: StoryView
var _talk: Control
var _name: Label
var _text: Label
var _next: Button
var _bubble: PackedVector2Array = []
var _shown: float = 0.0


## L'ancien boxeur remplace Rocco. entry : sa ligne dans la lignée.
func follow(entry: Dictionary) -> void:
	scene = scene_of(entry.get("titles", {}))
	coach_name = entry.name
	coach = entry.look.duplicate()
	coach.erase("wounds")
	coach.outfit = data.retired_outfit


## La scène d'un palmarès : son plus haut titre.
static func scene_of(titles: Dictionary) -> String:
	for scope: String in ["world", "continent", "nation"]:
		if int(titles.get(scope, 0)) > 0:
			return scope
	return "none"


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_view = StoryView.new()
	_view.colors = colors
	_view.look = hero
	_view.coach = coach
	_view.scene = scene
	_view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_view.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_view)
	_talk = Control.new()
	_talk.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_talk.mouse_filter = MOUSE_FILTER_IGNORE
	_talk.draw.connect(_draw_bubble)
	add_child(_talk)
	_name = Poster.title("", 25, colors.main)
	_text = Poster.text("", 23)
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	for label: Label in [_name, _text]:
		_talk.add_child(label)
	_add_bar()
	resized.connect(_place)
	advance()


func _add_bar() -> void:
	var bar: PanelContainer = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", Poster.box(colors.ink, colors.ink, 0, 14))
	bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	bar.offset_top = -BAR
	add_child(bar)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)
	row.add_child(SettingsPanel.button())
	if replay and Data.balance.test.enabled:
		for id: String in data.scene_names:
			row.add_child(_button(data.scene_names[id], _switch.bind(id)))
	var gap: Control = Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(gap)
	row.add_child(_button("Passer", close))
	_next = _button("Suite", advance, true)
	_next.custom_minimum_size.x = 190
	row.add_child(_next)


## Sans focus : Espace et Entrée passent toujours par l'écran.
func _button(content: String, action: Callable, primary: bool = false) -> Button:
	var b: Button = Poster.button(content, action, primary)
	b.focus_mode = FOCUS_NONE
	return b


## Change de scène pendant une relecture.
func _switch(id: String) -> void:
	scene = id
	coach = data.rocco.look
	coach_name = data.rocco.name
	if id != "intro":
		follow({"name": hero_name, "look": hero, "titles": {id: 1}})
	_view.scene = scene
	_view.coach = coach
	_view.clock = 0.0
	_view._acts.clear()
	_index = -1
	_next.text = "Suite"
	advance()


func line() -> Dictionary:
	return data.scenes[scene][_index]


## Un clic finit la réplique en cours, le suivant passe à la prochaine.
func advance() -> void:
	if _index >= 0 and _shown < _text.text.length():
		_shown = _text.text.length()
		return
	if _index + 1 >= data.scenes[scene].size():
		close()
		return
	_index += 1
	_shown = 0.0
	if line().has("act"):
		_view.act(line().act)
	_view.speaker = line().who
	if _index + 1 == data.scenes[scene].size():
		_next.text = "Entrer dans la salle" if not replay else "Fin"
	_place()


func close() -> void:
	if is_processing():
		set_process(false)
		closed.emit()


func _process(delta: float) -> void:
	_shown = minf(_shown + delta * data.letters_per_second, _text.text.length())
	_text.visible_characters = int(_shown)


## Met la réplique en page : bulle au-dessus de celui qui parle, bandeau pour le narrateur.
func _place() -> void:
	if _index < 0:
		return
	var who: String = line().who
	_name.text = {"coach": coach_name, "hero": hero_name}.get(who, "")
	_name.visible = who != ""
	_text.text = line().text
	_text.visible_characters = int(_shown)
	var font: Font = _text.get_theme_font("font")
	var room: float = 600.0
	var wide: float = minf(room, font.get_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 6)
	wide = maxf(wide, _name.get_combined_minimum_size().x if who != "" else 0.0)
	var tall: float = font.get_multiline_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, wide, 23).y + 6
	var head: float = 34.0 if who != "" else 0.0
	var pad: Vector2 = Vector2(26, 14)
	var box: Vector2 = Vector2(wide, tall + head) + pad * 2.0
	var mouth: Vector2 = _view.mouth(who)
	var x: float = size.x * 0.5 if who == "" else mouth.x
	var at: Vector2 = Vector2(clampf(x - box.x * 0.5, 20.0, size.x - box.x - 20.0), maxf(18.0, (TALK - 26.0 - box.y) * 0.5))
	_name.position = at + pad + Vector2(0, -4)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.position = at + pad + Vector2(0, head)
	_text.size = Vector2(wide, tall)
	_bubble = Press.box(at.x, at.y, box.x, box.y)
	if who != "":
		var side: float = 1.0 if who == "hero" else -1.0
		var root_: Vector2 = Vector2(mouth.x + side * 46, at.y + box.y)
		_bubble = Press.union(_bubble, [root_ + Vector2(-17, -6), root_ + Vector2(17, -6), Vector2(mouth.x + side * 30, mouth.y - 14)])
	_talk.queue_redraw()


func _draw_bubble() -> void:
	if _bubble.is_empty():
		return
	Press.flat(_talk, Transform2D(0.0, Vector2(7, 7)) * _bubble, colors.ink)
	Press.flat(_talk, _bubble, colors.paper if line().who != "" else colors.second)
	Press.outline(_talk, _bubble, colors.ink, 5.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Sound.play("clic")
		advance()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		advance()


## Zone illustrée, où l'impression est usée : sous les bulles, au-dessus de la barre.
func picture() -> Rect2:
	return Rect2(0, TALK, size.x, size.y - TALK - BAR)
