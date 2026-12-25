class_name RingCorners
extends Control
## Les deux entraîneurs à côté du ring, jamais dessus (demandé par le directeur créatif) : Rocco ou l'ancien boxeur à gauche, un inconnu tiré au
## hasard à droite. Ils crient, sautent et s'arrachent les cheveux, sans rien changer au combat.
## Répliques, apparences et durées dans data/ringside.json.

const LETTERS: int = 26
const ROW: float = 28.0

static var data: Dictionary = Data._load("ringside")

var view: FightView
var colors: Poster:
	get: return view.colors
## Bulles, sur un calque au-dessus des boxeurs.
var talk: Control

## Par côté : look et lines, puis line, said, shout (une consigne), joy et fear (instants).
var _men: Array[Dictionary] = []
var _next: PackedFloat32Array = [3.0, 6.0]
var _said: Dictionary = {}


## L'entraîneur d'un adversaire : au hasard, mais toujours le même pour le même boxeur.
static func stranger(boxer: Boxer) -> Dictionary:
	return data.coaches[boxer.full_name().hash() % data.coaches.size()]


## ours : {look, lines}, voir FightScreen.
func setup(ours: Dictionary, theirs: Dictionary) -> void:
	for man: Dictionary in [ours, theirs]:
		_men.append({"look": man.look, "lines": man.lines, "line": "", "said": -99.0, "shout": false, "joy": -99.0, "fear": -99.0})
	_men[1].look = _men[1].look.merged({"skin": 1})


## Une réplique. kind : une liste de `corner`, ou vide pour le bavardage de chacun.
func say(side: int, kind: String = "", shout_: bool = false) -> void:
	if _men.is_empty():
		return
	var man: Dictionary = _men[side]
	# Une consigne criée reste à l'écran : seule une autre la remplace.
	if man.shout and not shout_ and view.clock - man.said < data.times.talk:
		return
	var lines: Array = data.corner[kind] if kind != "" else man.lines
	var key: String = kind + str(side)
	var pick: int = randi() % lines.size()
	if _said.get(key, -1) == pick:
		pick = (pick + 1) % lines.size()
	_said[key] = pick
	_speak(side, lines[pick].format({"nom": view.fighters[side].first_name}), shout_)


func _speak(side: int, line: String, shout_: bool) -> void:
	var man: Dictionary = _men[side]
	man.line = line
	man.said = view.clock
	man.shout = shout_
	_next[side] = view.clock + data.times.between * randf_range(0.7, 1.4)
	view.clear_bubbles(bubble_box(side))


## Une phrase écrite ailleurs, criée par notre entraîneur comme une consigne.
func shout(line: String) -> void:
	if not _men.is_empty():
		_speak(0, line, true)


## Chute d'un boxeur : l'un saute de joie, l'autre se prend la tête.
func on_down(side: int) -> void:
	if _men.is_empty():
		return
	_men[side].fear = view.clock
	_men[1 - side].joy = view.clock
	say(side, "down")
	if randf() < 0.5:
		say(1 - side, "foe_down")


## Gros coup donné par `side`.
func on_hit(side: int) -> void:
	if _men.is_empty() or view.clock < maxf(_men[0].said, _men[1].said) + data.times.talk + data.times.pause:
		return
	if randf() < 0.5:
		say(side, "hit")
	else:
		say(1 - side, "hurt")


func tick() -> void:
	if view.is_over():
		return
	for side in _men.size():
		if view.clock > _next[side] and not is_talking(1 - side):
			say(side)


func is_talking(side: int) -> bool:
	return not _men.is_empty() and view.clock - _men[side].said < data.times.talk


func line_of(side: int) -> String:
	return _men[side].line if is_talking(side) else ""


# --- Dessin ------------------------------------------------------------------

func _scale() -> float:
	return 0.72 if view.is_narrow() else 0.9


## Sous ses pieds, au sol de la salle. Salle étroite : au coin du fond, le tapis lui cache les jambes.
func _spot(side: int) -> Vector2:
	var way: float = -1.0 if side == 0 else 1.0
	if view.is_narrow():
		return Vector2(size.x * 0.5 + way * (size.x * 0.5 - 46.0), view.ground() + 14.0)
	return Vector2(size.x * 0.5 + way * minf(600.0, size.x * 0.5 - 52.0), view.ground() + 48.0)


func _pose(side: int) -> Dictionary:
	var man: Dictionary = _men[side]
	var now: float = view.clock + side * 1.7
	var p: Dictionary = Figure.pose("stand")
	p.hip = Vector2(0, sin(now * 2.2) * 2.0)
	var joy: float = view.clock - man.joy
	var won: bool = view.is_over() and view.result.winner == side
	if won or (joy >= 0.0 and joy < data.times.joy):
		var beat: float = absf(sin(now * 7.0))
		p.merge({"gf": Vector2(70, -306 + beat * 22), "gb": Vector2(-64, -308 + beat * 22), "head": Vector2(0, -4)}, true)
	elif view.is_over() or view.clock - man.fear < data.times.fear:
		# Les deux mains sur la tête.
		p.merge({"lean": 0.1, "head": Vector2(2, 8 + sin(now * 5.0) * 2), "gf": Vector2(40, -286), "gb": Vector2(-22, -290)}, true)
	elif is_talking(side):
		var wild: float = 1.6 if man.shout else 1.0
		p.lean = 0.16 * wild
		# Une main en porte-voix, l'autre qui montre.
		p.gb = Vector2(58, -240) + p.hip
		p.gf = Vector2(112 + sin(now * 8.0) * 12 * wild, -226 + cos(now * 9.0) * 18 * wild) + p.hip
		p.head = Vector2(6 + sin(now * 11.0) * 2, 2)
	else:
		p.lean = 0.12
		p.gf = Vector2(72, -168 + sin(now * 2.2) * 4)
		p.gb = Vector2(50, -160)
	return p


func _draw() -> void:
	for side in _men.size():
		var at: Vector2 = _spot(side)
		var s: float = _scale()
		var facing: float = 1.0 if side == 0 else -1.0
		var joy: float = view.clock - _men[side].joy
		var lift: float = 0.0
		if (joy >= 0.0 and joy < data.times.joy) or (view.is_over() and view.result.winner == side):
			lift = absf(sin(view.clock * 7.0)) * 26.0 * s
		Press.shadow(self, at, 70.0 * s, colors)
		if side == 0 and not view.is_narrow():
			Turtle.draw(self, colors, at + Vector2(74, 9), 0.46, absf(sin(view.clock * 2.5)), -1.0)
		var f: Dictionary = Figure.build(at - Vector2(0, lift), s, facing, _pose(side), _men[side].look, false)
		for part: Dictionary in f.parts:
			if part.id in CornerScene.EDGES:
				Press.outline(self, part.poly, colors.paper, 8.0 * s)
		Figure.paint(self, f, colors)
		_men[side].mouth = f.points.face
		var shoulder: Vector2 = f.points.shoulder_f
		Press.form(self, Press.smooth([shoulder + Vector2(-14, -18) * s, shoulder + Vector2(16, -20) * s, shoulder + Vector2(22, 46) * s, shoulder + Vector2(-2, 50) * s], 3), colors.paper, colors, 0.45)


## La place d'une bulle, même vide : le public n'écrit pas dessous.
func bubble_box(side: int) -> Rect2:
	if not is_talking(side):
		return Rect2()
	var rows: PackedStringArray = CornerScene.rows_of(_men[side].line)
	var wide: float = 0.0
	for row: String in rows:
		wide = maxf(wide, Poster.FONT.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x)
	var box: Vector2 = Vector2(wide + 34.0, rows.size() * ROW + 20.0)
	var at: Vector2 = _spot(side)
	var bottom: float = view.ground() - 415.0 if view.is_narrow() else at.y - 348.0 * _scale()
	var x: float = clampf(at.x - box.x * 0.5, 20.0, size.x - box.x - 20.0)
	return Rect2(Vector2(x, maxf(bottom - box.y, 104.0)), box)


## Vrai si une bulle du public cacherait un entraîneur ou ce qu'il dit.
func hides(box: Rect2) -> bool:
	for side in _men.size():
		var at: Vector2 = _spot(side)
		var tall: float = 300.0 * _scale()
		if box.intersects(Rect2(at.x - 50.0, at.y - tall, 100.0, tall)) or box.intersects(bubble_box(side).grow(12.0)):
			return true
	return false


func draw_talk() -> void:
	for side in _men.size():
		if not is_talking(side) or not _men[side].has("mouth"):
			continue
		var man: Dictionary = _men[side]
		var box: Rect2 = bubble_box(side)
		var since: float = view.clock - man.said
		var k: float = smoothstep(0.0, 0.12, since) * (1.0 - smoothstep(data.times.talk - 0.15, data.times.talk, since))
		var mouth: Vector2 = man.mouth
		var tip: Vector2 = Vector2(mouth.x, minf(mouth.y - 44.0 * _scale(), box.end.y + 24.0))
		if view.is_narrow():
			# Les boxeurs passent devant lui : la queue longe le bord de l'écran.
			tip = Vector2(_spot(side).x + (-14.0 if side == 0 else 14.0), mouth.y - 62.0 * _scale())
		var foot: float = clampf(tip.x, box.position.x + 26.0, box.end.x - 26.0)
		talk.draw_set_transform(tip * (1.0 - k), 0.0, Vector2(k, k))
		var c: Vector2 = box.get_center()
		var half: Vector2 = box.size * 0.5
		var shape: PackedVector2Array
		if man.shout:
			# Une consigne se crie : bulle en éclats.
			for i in 26:
				var a: float = TAU * i / 26.0
				var edge: Vector2 = Vector2(cos(a), sin(a))
				var reach: float = 1.0 / maxf(absf(edge.x), absf(edge.y))
				shape.append(c + edge * reach * half + edge * (13.0 if i % 2 == 0 else 2.0))
		else:
			shape = Press.smooth([box.position, c - Vector2(0, half.y + 4), Vector2(box.end.x, box.position.y), c + Vector2(half.x + 6, 0), box.end,
				c + Vector2(0, half.y + 4), Vector2(box.position.x, box.end.y), c - Vector2(half.x + 6, 0)], 4)
		shape = Press.union(shape, PackedVector2Array([Vector2(foot - 11, box.end.y - 8), tip, Vector2(foot + 11, box.end.y - 8)]))
		var ink: Color = colors.main if man.shout else colors.paper
		Press.outline(talk, shape, colors.ink, 7.0)
		Press.flat(talk, shape, ink)
		var rows: PackedStringArray = CornerScene.rows_of(man.line)
		for i in rows.size():
			var wide: float = Poster.FONT.get_string_size(rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x
			talk.draw_string(Poster.FONT, Vector2(c.x - wide * 0.5, box.position.y + 10.0 + ROW * i + 21.0), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS,
				colors.paper if man.shout else colors.ink)
	talk.draw_set_transform(Vector2.ZERO)
