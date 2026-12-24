class_name StoryScreen
extends Control
## Dialogue d'arrivée à la salle : Rocco accueille le premier boxeur, puis chaque retraité
## passe les clés au suivant. Répliques et gestes dans data/story.json.

signal closed

## Largeur de salle montrée sur un téléphone debout.
const NARROW: float = 700.0
## Barre du bas, et hauteur réservée aux bulles.
const BAR: float = 72.0
const TALK: float = 216.0

static var data: Dictionary = Data._load("story")

var colors: Poster
var hero: Dictionary = {"hair": 1, "face": 0, "shorts": 1, "color": 0}
var hero_name: String = Lang.t("Toi")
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
	coach = retired(entry.look)


## Un ancien en tenue d'entraîneur, les cheveux blancs.
static func retired(look: Dictionary) -> Dictionary:
	var old: Dictionary = look.duplicate()
	old.erase("wounds")
	old.outfit = data.retired_outfit
	return old


## L'entraîneur d'une carrière : Rocco pour le premier boxeur, son ancien ensuite.
static func coach_of(career: Career) -> Dictionary:
	return data.rocco.look if career.lineage.is_empty() else retired(TrophyTab.family(career)[-2].look)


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
	_text = Poster.text("", _letters())
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	for label: Label in [_name, _text]:
		_talk.add_child(label)
	_add_bar()
	resized.connect(adapt)
	adapt()
	advance()


## Sur téléphone, la salle est réduite pour garder les deux boxeurs à l'image.
func adapt() -> void:
	if Phone.on:
		_view.set_anchors_preset(PRESET_TOP_LEFT)
		_view.margin = 70.0
		var area: Rect2 = Rect2(0, 0, size.x, size.y - BAR)
		Phone.shrink(_view, area, NARROW if Phone.tall else area.size.x / minf(1.0, area.size.y / 740.0))
	else:
		_view.scale = Vector2.ONE
		_view.margin = 112.0
		_view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_view.queue_redraw()
	_text.add_theme_font_size_override("font_size", _letters())
	_place()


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
	if replay and Data.workshop:
		for id: String in data.scene_names:
			row.add_child(_button(data.scene_names[id], _switch.bind(id)))
	var gap: Control = Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(gap)
	row.add_child(_button(Lang.t("Passer"), close))
	_next = _button(Lang.t("Suite"), advance, true)
	_next.custom_minimum_size.x = Phone.pick(190, 150)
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
	_next.text = Lang.t("Suite")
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
	_view.say(line())
	if _index + 1 == data.scenes[scene].size():
		_next.text = Lang.t("Entrer dans la salle") if not replay else Lang.t("Fin")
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
	var room: float = minf(600.0, size.x - 80.0)
	var wide: float = minf(room, font.get_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters()).x + 6)
	wide = maxf(wide, _name.get_combined_minimum_size().x if who != "" else 0.0)
	var tall: float = font.get_multiline_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, wide, _letters()).y + 6
	var head: float = 34.0 if who != "" else 0.0
	var pad: Vector2 = Vector2(26, 14)
	var box: Vector2 = Vector2(wide, tall + head) + pad * 2.0
	var mouth: Vector2 = _view.mouth(who) * _view.scale
	var x: float = size.x * 0.5 if who == "" else mouth.x
	# Sur téléphone, la bulle descend jusqu'à celui qui parle.
	var top: float = maxf(18.0, (TALK - 26.0 - box.y) * 0.5)
	if Phone.on:
		top = maxf(10.0, mouth.y - 60.0 - box.y if who != "" else 40.0)
	var at: Vector2 = Vector2(clampf(x - box.x * 0.5, 20.0, size.x - box.x - 20.0), top)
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


## Couché, une bulle trop haute cacherait celui qui parle.
func _letters() -> int:
	return Phone.pick(23, 23, 20)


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
	var top: float = TALK
	if Phone.on:
		top = _view.mouth("coach").y * _view.scale.y - 30.0
	return Rect2(0, top, size.x, size.y - top - BAR)
