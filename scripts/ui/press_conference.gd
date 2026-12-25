class_name PressConference
extends VersusCard
## Conférence de presse, à la place du face-à-face : une question, une réponse, puis front
## contre front sous les flashs. Une cinématique, pas un dialogue : elle avance seule et un
## clic la passe. Questions et durées dans data/press.json.

## Hauteur des lettres d'une bulle, et sa plus grande largeur.
const LETTERS: int = 30
const ROOM: float = 400.0

## La question, qui répond (« hero » ou « foe ») et ce qu'il dit.
var ask: String = ""
var who: String = "foe"
var say: String = ""

static var _last: String = ""

var _view: PressView
var _times: Dictionary = Data.press.times


static func of_fight(career: Career, outcome: Dictionary) -> PressConference:
	var c: PressConference = PressConference.new()
	var offer: Dictionary = outcome.offer
	c._view.countries = [Data.countries[career.player.country].id, Data.countries[offer.boxer.country].id]
	c._view.fame = maxf(outcome.reputation[0], outcome.reputation[1]) / 100.0
	var scope: String = career.world.belts[offer.belt].scope if offer.belt >= 0 else ""
	# Un rival répond toujours : sa pique est déjà écrite.
	c._choose("rival" if outcome.taunt != "" else ("defense" if offer.holder == 0 else scope), outcome.taunt)
	return c


func _init() -> void:
	super()
	_view = PressView.new()
	_view.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_view)
	move_child(_view, 0)


func _ready() -> void:
	_view.colors = colors
	_view.dress(looks)
	_view.belt = scope


## Une question au hasard, jamais deux fois de suite la même.
func _choose(kind: String, taunt_: String) -> void:
	var fresh: Array = Data.press[kind].filter(func(e: Dictionary) -> bool: return e.ask != _last)
	var exchange: Dictionary = fresh.pick_random()
	ask = exchange.ask
	_last = ask
	who = exchange.get("who", "foe")
	say = exchange.get("say", taunt_)


func _process(delta: float) -> void:
	var stage: Rect2 = picture()
	if _view.position != stage.position or _view.size != stage.size:
		_view.position = stage.position
		_view.size = stage.size
		_view.queue_redraw()
	var before: float = clock
	clock += delta * speed
	_view.clock = clock
	_view.speaker = who if _is_saying() else ""
	for cue: Array in [["ask", "toux"], ["clash", "tampon"], ["clash", "ooh"]]:
		if before < _times[cue[0]] and clock >= _times[cue[0]]:
			Sound.play(cue[1])
	_faces.queue_redraw()
	_center.queue_redraw()
	if clock > _times.end:
		close()


func _is_saying() -> bool:
	return clock >= _times.say and clock < _times.rise


## Les piques passent dans la bulle : le bandeau ne garde que les noms et le bilan.
func _foot() -> float:
	if _narrow():
		return 100.0
	return 164.0 if reserve > 0.0 else 124.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), colors.ink)


func _draw_center() -> void:
	# La réplique n'est plus à écrire en bas.
	var kept: String = taunt
	taunt = ""
	_draw_bands()
	taunt = kept


## Les bulles, puis l'éclat de flash qui mène au combat.
func _draw_faces() -> void:
	if clock >= _times.ask and clock < _times.say:
		_bubble(ask, _view.asker() + _view.position, clock - _times.ask)
	elif _is_saying():
		_bubble(say, _view.mouth(who) + _view.position, clock - _times.say)
	var blank: float = clampf((clock - _times.blank) / (_times.end - _times.blank), 0.0, 1.0)
	if blank > 0.0:
		var at: Vector2 = picture().get_center()
		Press.flat(_faces, Press.star(at, 12, size.length() * 1.4 * blank, 0.6, 0.1), colors.paper)


## Bulle au-dessus de celui qui parle. age : secondes depuis qu'elle est là, elle éclot.
func _bubble(text: String, mouth: Vector2, age: float) -> void:
	var rows: PackedStringArray = CornerScene.rows_of(text, minf(ROOM, size.x - 90.0) * CornerScene.LETTERS / LETTERS)
	var wide: float = 0.0
	for row: String in rows:
		wide = maxf(wide, Poster.FONT.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x)
	var half: Vector2 = Vector2(wide * 0.5 + 20, rows.size() * 17.0 + 10)
	var c: Vector2 = Vector2(clampf(mouth.x, half.x + 14, size.x - half.x - 14), maxf(mouth.y - 34 - half.y, _top + half.y + 12))
	var poly: PackedVector2Array = Press.smooth([c + Vector2(-half.x, -half.y), c + Vector2(0, -half.y - 4), c + Vector2(half.x, -half.y), c + Vector2(half.x + 7, 0),
		c + half, c + Vector2(0, half.y + 4), c + Vector2(-half.x, half.y), c + Vector2(-half.x - 7, 0)], 4)
	var root: float = clampf(mouth.x, c.x - half.x + 30, c.x + half.x - 30)
	poly = Press.union(poly, [Vector2(root - 13, c.y + half.y - 5), mouth, Vector2(root + 13, c.y + half.y - 5)])
	var pop: float = 1.0 - pow(1.0 - clampf(age / 0.14, 0.0, 1.0), 2.0)
	_faces.draw_set_transform(mouth * (1.0 - pop), 0.0, Vector2(pop, pop))
	Press.flat(_faces, Transform2D(0.0, Vector2(6, 6)) * poly, colors.ink)
	Press.flat(_faces, poly, colors.paper)
	Press.outline(_faces, poly, colors.ink, 4.5)
	for i in rows.size():
		_text(_faces, rows[i], Vector2(c.x, c.y + (i - (rows.size() - 1) * 0.5) * 34.0 + LETTERS * 0.36), LETTERS, colors.ink)
	_faces.draw_set_transform(Vector2.ZERO)
