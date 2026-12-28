class_name RankingList
extends Control
## Classement dessiné d'un bloc : des milliers de lignes sans créer de nœuds. Seules les
## lignes visibles dans le défilement sont imprimées.

## Un boxeur touché, sauf le joueur.
signal picked(boxer: Boxer)

## Au-delà, le doigt fait défiler la liste au lieu de choisir.
const SLIP: float = 10.0

var colors: Poster
var world: World
var entries: Array = []
var belt: int = -1
## Identifiants à signaler dans la liste.
var rivals: Dictionary = {}
## Dernier rang qui peut défier le champion : un trait le marque. 0 pour aucun.
var cut: int = 0
## Outil de test : stats du moment et fourchette à la place de l'âge, du bilan et des points.
var detailed: bool = false
## Les lignes se touchent.
var pickable: bool = false

var _pressed_at: Vector2 = Vector2.INF
var _hovered: int = -1


## Hauteur d'une ligne : sur téléphone, le détail passe sous le nom.
static func row_height() -> float:
	return Phone.pick(34.0, 48.0)


func show_ranking(list: Array) -> void:
	entries = list
	custom_minimum_size.y = row_height() * list.size()
	queue_redraw()


func _ready() -> void:
	var scroll: ScrollContainer = get_parent() as ScrollContainer
	if scroll != null:
		scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: queue_redraw())
		scroll.resized.connect(queue_redraw)


## Un appui sans glisser choisit la ligne.
func _gui_input(event: InputEvent) -> void:
	if not pickable:
		return
	if event is InputEventMouseMotion:
		_hover(_row_at(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = get_global_transform() * event.position
		if event.pressed:
			_pressed_at = at
			return
		var row: int = _row_at(event.position)
		var still: bool = at.distance_to(_pressed_at) < SLIP
		_pressed_at = Vector2.INF
		if still and row >= 0:
			picked.emit(entries[row])


## La ligne sous le doigt, -1 pour aucune ou pour celle du joueur.
func _row_at(at: Vector2) -> int:
	var row: int = int(at.y / row_height())
	return row if at.y >= 0.0 and row < entries.size() and not entries[row].is_player else -1


func _hover(row: int) -> void:
	if row != _hovered and not Phone.on:
		_hovered = row
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if row >= 0 else CURSOR_ARROW
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover(-1)


func _draw() -> void:
	var tall: float = row_height()
	var first: int = 0
	var last: int = entries.size()
	var scroll: ScrollContainer = get_parent() as ScrollContainer
	if scroll != null:
		first = clampi(int(-position.y / tall), 0, entries.size())
		last = mini(entries.size(), first + int(scroll.size.y / tall) + 2)
	for i in range(first, last):
		_draw_row(i, i * tall)
	if cut > 0 and cut < entries.size():
		draw_rect(Rect2(0, cut * tall - 2, size.x, 4), colors.main)


## Fond de la ligne. Renvoie l'encre du texte.
func _stripe(i: int, y: float, mine: bool) -> Color:
	if mine:
		draw_rect(Rect2(0, y, size.x, row_height()), colors.main)
		return colors.paper
	if i == _hovered:
		draw_rect(Rect2(0, y, size.x, row_height()), colors.second)
	elif i % 2 == 1:
		draw_rect(Rect2(0, y, size.x, row_height()), Color(colors.second, 0.35))
	return colors.ink


## Écrit un nom, plus petit s'il est trop long pour sa place. Renvoie la largeur prise.
func _draw_name(name_: String, at: Vector2, room: float, letters: int, color: Color) -> float:
	var font: Font = ThemeDB.fallback_font
	var width: float = font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	while width > room and letters > 11:
		letters -= 1
		width = font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	draw_string(font, at, name_, HORIZONTAL_ALIGNMENT_LEFT, room, letters, color)
	return minf(room, width)


## Bord droit de la colonne d'une stat ; celle d'après les six stats est la fourchette.
static func column(width: float, stat: int) -> float:
	return width - 264.0 + stat * 36.0 if stat < Boxer.STAT_COUNT else width - 12.0


func _draw_stats(b: Boxer, y: float, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	_draw_name(b.full_name(), Vector2(78, y + 23), column(size.x, 0) - 36.0 - 78.0 - 6.0, 16, color)
	for i in Boxer.STAT_COUNT:
		draw_string(font, Vector2(column(size.x, i) - 36.0, y + 23), str(int(b.stats[i])), HORIZONTAL_ALIGNMENT_RIGHT, 36, 15, color)
	var band: String = Lang.t("libre") if b.is_player else "%d-%d" % [roundi(b.low(0)), roundi(b.caps[0])]
	draw_string(Poster.FONT, Vector2(column(size.x, Boxer.STAT_COUNT) - 80.0, y + 25), band, HORIZONTAL_ALIGNMENT_RIGHT, 80, 20, color)


## Nom et détail l'un sous l'autre, et un nombre à droite.
func _draw_phone_row(y: float, color: Color, name_: String, facts: String, tail: String, tag: String = "") -> void:
	var font: Font = ThemeDB.fallback_font
	var room: float = size.x - 78.0 - 14.0 - Poster.FONT.get_string_size(tail, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x - 10.0
	var width: float = _draw_name(name_, Vector2(78, y + 21), room - (58.0 if tag != "" else 0.0), 18, color)
	draw_string(font, Vector2(78, y + 41), facts, HORIZONTAL_ALIGNMENT_LEFT, room, 15, color)
	draw_string(Poster.FONT, Vector2(78, y + 31), tail, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 78.0 - 14.0, 20, color)
	if tag != "":
		var x: float = 86.0 + width
		draw_rect(Rect2(x, y + 6, 50, 19), colors.ink)
		draw_string(Poster.FONT, Vector2(x, y + 21), tag, HORIZONTAL_ALIGNMENT_CENTER, 50, 16, colors.paper)


func _draw_row(i: int, y: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var b: Boxer = entries[i]
	var color: Color = _stripe(i, y, b.is_player)
	var abroad: bool = world.belts[belt].scope != "nation"
	var drop: float = Phone.pick(0.0, 7.0)
	draw_string(Poster.FONT, Vector2(8, y + 25 + drop), str(i + 1), HORIZONTAL_ALIGNMENT_RIGHT, 40, 22, color)
	if world.belts[belt].holder == b.id:
		draw_string(Poster.FONT, Vector2(52, y + 25 + drop), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, colors.main if not b.is_player else colors.paper)
	if detailed:
		_draw_stats(b, y, color)
		return
	if Phone.on:
		var facts: String = "%s · %s" % [Lang.t("%d ans") % int(b.age(world.week)), "%d-%d" % [b.wins, b.losses]]
		if abroad:
			facts = "%s · %s" % [Data.countries[b.country].id, facts]
		_draw_phone_row(y, color, b.full_name(), facts, str(int(b.points)), Lang.t("Rival") if rivals.has(b.id) else "")
		return
	var room: float = size.x - (348.0 if abroad else 290.0)
	var tagged: bool = rivals.has(b.id)
	if tagged:
		room -= 58.0
	var width: float = _draw_name(b.full_name(), Vector2(78, y + 23), room, 17, color)
	if tagged:
		var x: float = 86.0 + width
		draw_rect(Rect2(x, y + 8, 50, 19), colors.ink)
		draw_string(Poster.FONT, Vector2(x, y + 23), Lang.t("Rival"), HORIZONTAL_ALIGNMENT_CENTER, 50, 16, colors.paper)
	if abroad:
		draw_string(Poster.FONT, Vector2(size.x - 262, y + 25), Data.countries[b.country].id, HORIZONTAL_ALIGNMENT_LEFT, 50, 18, color)
	draw_string(font, Vector2(size.x - 205, y + 23), Lang.t("%d ans") % int(b.age(world.week)), HORIZONTAL_ALIGNMENT_RIGHT, 55, 15, color)
	draw_string(font, Vector2(size.x - 145, y + 23), "%d-%d" % [b.wins, b.losses], HORIZONTAL_ALIGNMENT_RIGHT, 62, 15, color)
	draw_string(Poster.FONT, Vector2(size.x - 78, y + 25), str(int(b.points)), HORIZONTAL_ALIGNMENT_RIGHT, 64, 20, color)
