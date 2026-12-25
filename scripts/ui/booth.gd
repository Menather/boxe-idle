class_name Booth
extends Control
## Les deux commentateurs, de mauvaise foi chacun pour son boxeur : le premier pour le joueur,
## le second pour l'autre. Une phrase, une réplique. Textes et durées dans data/ringside.json.

## Rayon d'une tête, et graines de Spectator pour des visages qui ne changent pas.
const HEAD: float = 17.0
const FACES: Array[int] = [277, 80]

static var data: Dictionary = Data._load("ringside")

var view: FightView
var colors: Poster:
	get: return view.colors

## Répliques à venir ou en cours : at, who, line.
var _lines: Array[Dictionary] = []
var _busy_until: float = -9.0
var _last: Dictionary = {}


## kind : une liste de `air`. side : le boxeur que défend celui qui parle le premier.
## words complète les phrases ; nom et autre sont le boxeur défendu et son adversaire.
func tell(kind: String, side: int, words: Dictionary = {}, urgent: bool = false) -> void:
	if view.clock < _busy_until and not urgent:
		return
	var pairs: Array = data.air[kind]
	var pick: int = randi() % pairs.size()
	if _last.get(kind, -1) == pick:
		pick = (pick + 1) % pairs.size()
	_last[kind] = pick
	var reply: float = 1.2 if view.is_over() else float(data.times.reply)
	_lines = []
	for i in 2:
		var who: int = side if i == 0 else 1 - side
		_lines.append({"at": view.clock + i * reply, "who": who, "line": pairs[pick][i].format(words.merged(
			{"nom": view.fighters[side].first_name, "autre": view.fighters[1 - side].first_name, "toi": data.first_names[1 - who]}))})
	_busy_until = view.clock + reply + data.times.rest


## La réplique à l'écran : who et line, ou vide.
func now() -> Dictionary:
	var found: Dictionary = {}
	for l: Dictionary in _lines:
		if view.clock >= l.at and view.clock < l.at + data.times.comment:
			found = l
	return found


func _draw() -> void:
	var r: Rect2 = view.booth_rect()
	var g: float = HEAD * (1.3 if view.is_narrow() else 1.0)
	var said: Dictionary = now()
	# Leurs épaules s'arrêtent au bord de leur place, au-dessus des boutons.
	var low: float = r.end.y if Phone.on else size.y + 4.0
	for who in 2:
		var x: float = r.position.x + g * 2.2 if who == 0 else r.end.x - g * 2.2
		_draw_man(Vector2(x, r.position.y + r.size.y * 0.5 + 2.0), g, who, not said.is_empty() and said.who == who, low)
	if said.is_empty():
		return
	var room: float = r.size.x - g * 9.4
	var middle: float = r.get_center().x
	# Téléphone couché : une seule ligne, la flèche suffit à dire qui parle.
	var title: int = 20 if view.is_narrow() else Phone.pick(17, 0)
	var name_: String = data.commentators[said.who]
	var wide: float = Poster.FONT.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(title, 1)).x
	if title > 0:
		draw_string(Poster.FONT, Vector2(middle - wide * 0.5, r.position.y + title), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, title, colors.main if said.who == 0 else colors.second)
	var fit: Array = fit_line(said.line, room, r.size.y - title - 6.0, Phone.pick(21, 26, 29))
	var font: Font = ThemeDB.fallback_font
	var tall: float = font.get_height(fit[0])
	var top: float = r.position.y + title + 4.0 + maxf(0.0, (r.size.y - title - 6.0 - tall * fit[1]) * 0.5)
	draw_multiline_string(font, Vector2(middle - room * 0.5, top + font.get_ascent(fit[0])), said.line, HORIZONTAL_ALIGNMENT_CENTER, room, fit[0], -1, colors.paper)
	# La flèche montre qui parle.
	var way: float = -1.0 if said.who == 0 else 1.0
	var tip: Vector2 = Vector2(middle + way * (room * 0.5 + 12.0), r.get_center().y)
	Press.flat(self, [tip, tip + Vector2(-way * 9, -7), tip + Vector2(-way * 9, 7)], colors.main if said.who == 0 else colors.second)


## Taille des lettres et nombre de lignes qui tiennent dans la place.
static func fit_line(line: String, room: float, tall: float, largest: int) -> Array:
	var font: Font = ThemeDB.fallback_font
	var fit: int = largest
	while true:
		var box: Vector2 = font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, room, fit)
		if (box.y <= tall and box.x <= room + 1.0) or fit <= 10:
			return [fit, roundi(box.y / font.get_height(fit))]
		fit -= 1
	return []


func _draw_man(at: Vector2, g: float, who: int, talking: bool, low: float) -> void:
	var beat: float = view.clock * 9.0
	var p: Vector2 = at + (Vector2(0, -absf(sin(beat)) * 3.0) if talking else Vector2.ZERO)
	var coat: Color = colors.main if who == 0 else colors.second
	var foot: float = minf(p.y + 3.0 * g, low)
	var body: PackedVector2Array = Press.smooth([Vector2(p.x - 1.9 * g, foot), p + Vector2(-1.7, 1.75) * g, p + Vector2(-0.6, 1.1) * g, p + Vector2(0.6, 1.1) * g,
		p + Vector2(1.7, 1.75) * g, Vector2(p.x + 1.9 * g, foot)], 3)
	Press.flat(self, body, coat)
	Press.outline(self, body, colors.paper, 2.0)
	var face: Color = colors.second if who == 0 else colors.paper
	# Un liseré clair le détache de la bande noire.
	Press.flat(self, Press.ellipse(p + Vector2(0, -0.1) * g, g * 1.14, g * 1.42), colors.paper)
	Spectator.head(self, p, g, FACES[who], colors, face, 1.0 if talking and sin(beat * 1.7) > -0.2 else 0.3, 2.0)
	# Le casque et son micro.
	draw_arc(p + Vector2(0, -0.1) * g, g * 1.16, PI, TAU, 20, colors.main if who == 1 else colors.paper, g * 0.22, true)
	for x: float in [-1.12, 1.12]:
		Press.flat(self, Press.ellipse(p + Vector2(x, 0) * g, g * 0.3, g * 0.46, 0.0, 14), colors.main)
		Press.outline(self, Press.ellipse(p + Vector2(x, 0) * g, g * 0.3, g * 0.46, 0.0, 14), colors.ink, 1.5)
	var way: float = 1.0 if who == 0 else -1.0
	draw_polyline([p + Vector2(way * 1.15, 0.35) * g, p + Vector2(way * 1.0, 1.05) * g, p + Vector2(way * 0.5, 1.12) * g], colors.ink, 2.5, true)
	Press.flat(self, Press.ellipse(p + Vector2(way * 0.45, 1.1) * g, g * 0.24, g * 0.2, 0.0, 12), colors.ink)
