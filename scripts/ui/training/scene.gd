class_name TrainingScene
extends RefCounted
## Décors et animations d'une stat. Chaque stat a sa classe : `backdrop` imprime le décor
## fixe sur `bg`, `actors` redessine les acteurs sur `fg` à chaque image.
## Repère : g est la ligne de sol ; les pieds du boxeur sont 20 px plus bas.

const SCALE: float = TrainingView.SCALE

var v: TrainingView
var bg: CanvasItem
var fg: CanvasItem
var colors: Poster:
	get: return v.colors
var look: Dictionary:
	get: return v.look
var clock: float:
	get: return v.clock
var tempo: float:
	get: return v.tempo
var size: Vector2:
	get: return v.size
var g: float:
	get: return v.size.y - v.margin
## Place du boxeur par palier, en fraction de la largeur.
var places: Array = [0.5, 0.5, 0.5, 0.5, 0.5, 0.5]


func _init(view: TrainingView, actors_layer: CanvasItem) -> void:
	v = view
	bg = view
	fg = actors_layer


func spot() -> Vector2:
	return Vector2(size.x * places[v.tier - 1], g + 20)


func backdrop(_tier: int) -> void:
	pass


func actors(_tier: int) -> void:
	pass


func ground(ci: CanvasItem = bg) -> void:
	ci.draw_rect(Rect2(0, g - 8, size.x, size.y), colors.second)
	ci.draw_rect(Rect2(0, g - 8, size.x, 4), colors.ink)
	for i in 3:
		Press.fill(ci, Press.box(0, g + 34 + i * 26, size.x, 26 if i < 2 else 400), Press.dots(colors.main, 0.2 + i * 0.17))


func form(poly: PackedVector2Array, color: Color, k: float = 0.55, ci: CanvasItem = fg) -> void:
	Press.form(ci, poly, color, colors, k)


func idle_pose() -> Dictionary:
	var p: Dictionary = Figure.pose("stand")
	p.hip = Vector2(0, sin(Time.get_ticks_msec() * 0.002) * 2.0)
	return p


func draw_idle() -> Dictionary:
	return Figure.draw(fg, spot(), SCALE, 1, idle_pose(), look, colors, false)


## Faubourg : toits et cheminées d'usine.
func suburb() -> void:
	var x: float = -20
	var i: int = 0
	while x < size.x:
		var w: float = 54 + Press.noise(i) * 54
		var y: float = g - 66 - Press.noise(i + 30) * 80
		Press.flat(bg, [Vector2(x, g), Vector2(x, y), Vector2(x + w * 0.5, y - 26), Vector2(x + w, y), Vector2(x + w, g)], colors.ink)
		if i % 4 == 2:
			Press.flat(bg, [Vector2(x + 12, y - 110), Vector2(x + 30, y - 110), Vector2(x + 34, y), Vector2(x + 8, y)], colors.ink)
			for s in 4:
				Press.fill(bg, Press.ellipse(Vector2(x + 26 + s * 20, y - 126 - s * 16), 13 + s * 6, 10 + s * 5), colors.ink if s == 0 else Press.dots(colors.ink, 0.6 - s * 0.12))
		for r in 2:
			if Press.noise(i * 7 + r) > 0.35:
				bg.draw_rect(Rect2(x + 14 + r * 22, y + 18 + r * 8, 10, 15), colors.second)
		x += w
		i += 1


func stride(phase: float) -> Vector2:
	return Vector2(cos(phase) * 66.0 - 6, minf(0.0, sin(phase) * 56.0))


## La poule. nod : elle lève la tête. step : phase de course, négatif à l'arrêt.
func hen(at: Vector2, s: float, facing: float, nod: float = 0.0, step: float = -1.0) -> void:
	var run: bool = step >= 0.0
	var hop: float = absf(sin(step)) * 9.0 if run else 0.0
	var f: Transform2D = Transform2D(0.12 * facing if run else 0.0, Vector2(s * facing, s), 0.0, at + Vector2(0, -hop * s))
	for i in 2:
		var x: float = -6.0 + i * 14
		var swing: float = sin(step + i * PI) * 16.0 if run else 0.0
		fg.draw_line(f * Vector2(x, -24), f * Vector2(x + swing, -3), colors.ink, 6 * s, true)
		fg.draw_line(f * Vector2(x + swing - 2, -2), f * Vector2(x + swing + 11, -2), colors.ink, 5 * s, true)
	var k: float = 0.5
	form(f * Press.smooth([Vector2(-30, -46), Vector2(-54, -78), Vector2(-46, -86), Vector2(-52, -98), Vector2(-34, -92), Vector2(-20, -62)]), colors.second, k)
	form(f * Press.smooth([Vector2(-34, -48), Vector2(-16, -62), Vector2(8, -62), Vector2(16, -84), Vector2(22, -100 - nod * 5), Vector2(36, -100 - nod * 5), Vector2(40, -84), Vector2(36, -50), Vector2(20, -24), Vector2(-8, -18), Vector2(-28, -28)]), colors.paper, k)
	var flap: float = sin(step * 2.0) * 0.5 if run else 0.0
	form(f * Transform2D(flap, Vector2(8, -48)) * Press.smooth([Vector2(-26, -2), Vector2(0, -2), Vector2(-2, 14), Vector2(-22, 16), Vector2(-36, 8)]), colors.second, k * 0.8)
	var h: Transform2D = f * Transform2D(-0.55 * nod, Vector2(28, -96 - nod * 5))
	form(h * Press.smooth([Vector2(-6, -8), Vector2(-7, -20), Vector2(0, -15), Vector2(3, -23), Vector2(8, -14), Vector2(13, -16), Vector2(10, -6)]), colors.main, 0.3)
	form(h * PackedVector2Array([Vector2(8, -6), Vector2(25, 1), Vector2(8, 7)]), colors.second, 0.25)
	Press.flat(fg, h * Press.ellipse(Vector2(2, 0), 11.5, 10.5), colors.paper)
	Press.flat(fg, h * Press.ellipse(Vector2(6, -2), 2.8, 2.8, 0, 12), colors.ink)


## Gisèle, tortue. at : sous ses pattes. rate : son appétit. facing : 1 vers la gauche.
func gisele(at: Vector2, s: float, rate: float = 2.5, facing: float = 1.0) -> void:
	var f: Transform2D = Transform2D(0.0, Vector2(-s * facing, s), 0.0, at)
	var chew: float = absf(sin(clock * rate))
	for x: float in [-30.0, 22.0]:
		form(f * Press.smooth([Vector2(x - 9, -16), Vector2(x + 9, -16), Vector2(x + 13, 0), Vector2(x - 9, 0)]), colors.paper, 0.35)
	form(f * Press.smooth([Vector2(-40, -14), Vector2(-60, -5), Vector2(-40, -6)]), colors.paper, 0.3)
	# La salade, puis la tête qui y va.
	var leaf: Vector2 = Vector2(90, -26)
	form(f * Press.smooth([leaf + Vector2(-10, 10), leaf + Vector2(-2, -14), leaf + Vector2(12, -20), leaf + Vector2(20, -6), leaf + Vector2(30, 2), leaf + Vector2(18, 16), leaf + Vector2(8, 26)]), colors.second, 0.35)
	line(f * PackedVector2Array([leaf + Vector2(-4, 6), leaf + Vector2(18, 0)]), colors.ink, 2.5 * s)
	form(f * Press.smooth([Vector2(28, -14), Vector2(44, -34), Vector2(56, -50 + chew * 3), Vector2(74, -50 + chew * 3), Vector2(85, -38 + chew * 4), Vector2(80, -26 + chew * 5), Vector2(62, -24 + chew * 3), Vector2(46, -8)]), colors.paper, 0.45)
	Press.flat(fg, f * Press.ellipse(Vector2(70, -41 + chew * 3), 3.4, 4.2, 0, 12), colors.ink)
	line(f * PackedVector2Array([Vector2(85, -32 + chew * 4), Vector2(72, -30 + chew * 2)]), colors.ink, 2.5 * s)
	form(f * Press.smooth([Vector2(-46, -10), Vector2(-42, -36), Vector2(-20, -58), Vector2(8, -60), Vector2(32, -42), Vector2(42, -12), Vector2(0, -6)]), colors.main, 0.7)
	for c: Vector2 in [Vector2(-22, -30), Vector2(-2, -42), Vector2(18, -28)]:
		form(f * Press.ellipse(c, 10, 9, 0.0, 6), colors.second, 0.3)


# --- Outils de dessin --------------------------------------------------------

## Forme modelée dans le décor.
func deco(poly: PackedVector2Array, color: Color, k: float = 0.6) -> void:
	Press.form(bg, poly, color, colors, k)


func shadow(at: Vector2, half: float, ci: CanvasItem = fg) -> void:
	Press.shadow(ci, at, half, colors)


## Mots en lettres d'affiche, centrés sur `at`.
func words(ci: CanvasItem, at: Vector2, text: String, height: int, color: Color, room: float = -1.0) -> void:
	var wide: float = Poster.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	var fit: int = int(height * minf(1.0, room / wide)) if room > 0.0 else height
	wide *= float(fit) / height
	ci.draw_string(Poster.FONT, at + Vector2(-wide / 2, fit * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fit, color)


func line(points: PackedVector2Array, color: Color, width: float, ci: CanvasItem = fg) -> void:
	ci.draw_polyline(points, color, width, true)


## Câble : trait clair cerné d'encre.
func cable(points: PackedVector2Array, width: float = 5.0, ci: CanvasItem = fg) -> void:
	ci.draw_polyline(points, colors.ink, width + 6, true)
	ci.draw_polyline(points, colors.paper, width, true)


func person(at: Vector2, p: Dictionary, scale: float = SCALE, facing: float = 1.0, who: Dictionary = {}, gloves: bool = false) -> Dictionary:
	var f: Dictionary = Figure.build(at, scale, facing, p, look if who.is_empty() else who, gloves)
	Figure.paint(fg, f, colors)
	return f


## Pose debout modifiée.
func pose(changes: Dictionary, from: String = "stand") -> Dictionary:
	var p: Dictionary = Figure.pose(from)
	p.merge(changes, true)
	return p


## Course sur place : c est la phase, lean l'inclinaison.
func run_pose(c: float, lean: float = 0.3, reach: float = 1.0) -> Dictionary:
	return pose({"hip": Vector2(6, 6 - absf(sin(c)) * 12), "lean": lean, "head": Vector2(4, 0), "ff": stride(c) * reach, "fb": stride(c + PI) * reach,
		"gf": Vector2(64 - cos(c) * 48, -186 - cos(c) * 28), "gb": Vector2(48 + cos(c) * 48, -186 + cos(c) * 28)})


## Suite de coups : renvoie la pose et l'avancée du coup, de 0 à 1.
func combo(names: Array, rate: float) -> Array:
	var phase: float = clock * rate
	var w: float = pow(maxf(0.0, sin(fmod(phase, 1.0) * PI)), 0.7)
	return [Figure.blend(Figure.GUARD, Figure.pose(names[int(phase) % names.size()]), w), w, names[int(phase) % names.size()]]


## Impact : une étoile qui grossit puis disparaît. age de 0 à 1.
func burst(at: Vector2, age: float, radius: float = 34.0) -> void:
	if age < 0.0 or age > 1.0:
		return
	Press.flat(fg, Press.star(at, 9, radius * (0.7 + age * 0.6) + 7, 0.45, 0.2, 0.6), colors.ink)
	Press.flat(fg, Press.star(at, 9, radius * (0.7 + age * 0.6), 0.42, 0.2, 0.6), colors.paper)


## Bulle de texte, pointe vers le bas du côté `side`.
func bubble(at: Vector2, text: String, side: float = 1.0) -> void:
	var half: float = Poster.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x / 2 + 16
	var poly: PackedVector2Array = Press.smooth([at + Vector2(-half, -20), at + Vector2(0, -25), at + Vector2(half, -20), at + Vector2(half + 6, 0), at + Vector2(half, 20), at + Vector2(0, 24), at + Vector2(-half, 20), at + Vector2(-half - 6, 0)], 4)
	poly = Press.union(poly, PackedVector2Array([at + Vector2(side * half * 0.3, 14), at + Vector2(side * half * 0.75, 48), at + Vector2(side * half * 0.65, 14)]))
	Press.flat(fg, poly, colors.paper)
	Press.outline(fg, poly, colors.ink, 4)
	words(fg, at, text, 26, colors.ink)


## Serviette sur l'épaule.
func towel(shoulder: Vector2, s: float = SCALE) -> void:
	var k: float = s / SCALE
	form(Press.smooth([shoulder + Vector2(-8, -24) * k, shoulder + Vector2(28, -26) * k, shoulder + Vector2(36, 48) * k, shoulder + Vector2(12, 52) * k], 3), colors.paper, 0.6 * k)


## Gouttes de sueur qui giclent de la tête.
func sweat(head: Vector2, rate: float = 1.3) -> void:
	for i in 3:
		var age: float = fposmod(clock * rate + i * 0.33, 1.0)
		var d: Vector2 = Vector2.from_angle(-2.6 + i * 0.45) * (38 + age * 46) + Vector2(0, age * age * 40)
		Press.flat(fg, Press.ellipse(head + d, 4.5, 7.5, 0.5 - i * 0.3, 12), colors.paper)
		Press.outline(fg, Press.ellipse(head + d, 4.5, 7.5, 0.5 - i * 0.3, 12), colors.ink, 2)


## Gant de boxe seul, tourné vers `angle`.
func glove(at: Vector2, angle: float, s: float = 1.0, color: Variant = null) -> void:
	var f: Transform2D = Transform2D(angle, Vector2(s, s if absf(angle) < PI / 2 else -s), 0.0, at)
	form(f * Press.box(-24, -13, 14, 26), colors.paper, 0.4)
	form(f * Press.smooth([Vector2(-12, -14), Vector2(0, -21), Vector2(18, -22), Vector2(31, -13), Vector2(33, 2), Vector2(25, 15), Vector2(4, 18), Vector2(-12, 13)]), colors.main if color == null else color, 0.6)
	form(f * Press.smooth([Vector2(-8, -12), Vector2(0, -23), Vector2(13, -22), Vector2(15, -12), Vector2(4, -7)]), colors.main if color == null else color, 0.4)


func gull(at: Vector2, s: float, flap: float) -> void:
	var tip: float = sin(flap) * 13.0
	for width: float in [11.0, 5.0]:
		line([at + Vector2(-32, -tip) * s, at + Vector2(-15, -11 + tip * 0.3) * s, at, at + Vector2(15, -11 + tip * 0.3) * s, at + Vector2(32, -tip) * s], colors.ink if width > 6 else colors.paper, width * s)
	Press.flat(fg, Press.ellipse(at + Vector2(0, 1) * s, 11 * s, 6 * s), colors.ink)
	Press.flat(fg, Press.ellipse(at + Vector2(1, 0) * s, 8 * s, 3.6 * s), colors.paper)


# --- Lieux partagés ----------------------------------------------------------

func outdoor(radius: float = 250.0) -> void:
	Press.sky(bg, Rect2(Vector2.ZERO, size), Vector2(spot().x, g - 270), radius, colors)


## Rond de lumière sur un mur : il détache le boxeur du décor.
func spotlight(radius: float = 190.0, rise: float = 165.0) -> void:
	var c: Vector2 = Vector2(spot().x, g - rise)
	bg.draw_circle(c, radius, colors.second, true, -1.0, true)
	bg.draw_arc(c, radius + 12, 0, TAU, 80, colors.second, 4, true)


## Club : cave de briques, soupiraux, tuyau et banc de vestiaire.
func club() -> void:
	bg.draw_rect(Rect2(Vector2.ZERO, size), colors.main)
	for row in 17:
		var y: float = g - 34 * (row + 1)
		bg.draw_rect(Rect2(0, y, size.x, 2.5), colors.ink)
		for k in int(size.x / 78.0) + 2:
			var x: float = k * 78 - (39 if row % 2 else 0)
			bg.draw_rect(Rect2(x, y, 2.5, 34), colors.ink)
			if Press.noise(row * 31 + k) > 0.7:
				Press.fill(bg, Press.box(x + 3, y + 3, 75, 31), Press.dots(colors.ink, 0.35))
	spotlight(205)
	for x: float in [size.x * 0.06, size.x * 0.78]:
		bg.draw_rect(Rect2(x - 8, 12, 136, 78), colors.ink)
		bg.draw_rect(Rect2(x, 20, 120, 62), colors.second)
		for i in 3:
			bg.draw_rect(Rect2(x + 27 + i * 30, 20, 6, 62), colors.ink)
		Press.fill(bg, [Vector2(x, 20), Vector2(x + 60, 20), Vector2(x, 70)], Press.dots(colors.paper, 0.6))
	# Les anciens de la salle, entre les soupiraux.
	GymScene.hang(self, Vector2(size.x * 0.27, 18), Vector2(56, 66), 68, 5)
	deco(Press.box(-10, 104, size.x + 20, 14), colors.paper, 0.5)
	for x: float in [size.x * 0.24, size.x * 0.7]:
		deco(Press.box(x, 98, 22, 26), colors.paper, 0.5)
	ground()


## Affiche collée au mur.
func placard(x: float, y: float, text: String, turn: float = -0.03) -> void:
	var f: Transform2D = Transform2D(turn, Vector2(x, y))
	deco(f * Press.box(0, 0, 118, 156), colors.paper, 0.5)
	Press.flat(bg, f * Press.box(8, 8, 102, 92), colors.main)
	Press.flat(bg, f * Press.ellipse(Vector2(59, 58), 34, 34), colors.second)
	Press.flat(bg, f * Press.smooth([Vector2(42, 100), Vector2(40, 70), Vector2(48, 60), Vector2(46, 40), Vector2(60, 32), Vector2(72, 42), Vector2(70, 60), Vector2(80, 70), Vector2(78, 100)], 3), colors.ink)
	bg.draw_set_transform_matrix(f)
	words(bg, Vector2(59, 126), text, 34, colors.ink, 100)
	bg.draw_set_transform_matrix(Transform2D.IDENTITY)


## Salle professionnelle : grande baie vitrée sur la ville, casiers et parquet.
func arena() -> void:
	Press.sky(bg, Rect2(Vector2.ZERO, size), Vector2(spot().x, g - 200), 215, colors)
	for i in 15:
		var x: float = i * 56 - 20 + Press.noise(i) * 14
		var tall: float = 70 + Press.noise(i + 60) * 190
		# La ville s'efface derrière le boxeur.
		if absf(x + 24 - spot().x) < 120:
			tall *= 0.45
		Press.flat(bg, Press.box(x, g - tall, 46, tall), colors.ink)
		if i % 3 == 0:
			bg.draw_line(Vector2(x + 23, g - tall), Vector2(x + 23, g - tall - 30), colors.ink, 4, true)
		for k in int(tall / 24.0):
			for c in 2:
				if Press.noise(i * 40 + k * 2 + c) > 0.5:
					bg.draw_rect(Rect2(x + 9 + c * 17, g - tall + 12 + k * 24, 10, 12), colors.second)
	for i in 4:
		deco(Press.box(i * size.x / 3.0 - 8, -10, 16, g + 10), colors.paper, 0.5)
	deco(Press.box(-10, 60, size.x + 20, 10), colors.paper, 0.4)
	deco(Press.box(-10, g - 34, size.x + 20, 30), colors.paper, 0.5)
	ground()
	for i in 9:
		var x: float = size.x / 2 + (i - 4) * 90
		bg.draw_line(Vector2(x, g - 4), Vector2(x + (i - 4) * 70, size.y), colors.ink, 2.5, true)


## Laboratoire : murs de panneaux, gros hublot, écrans et bande de danger.
func lab() -> void:
	bg.draw_rect(Rect2(Vector2.ZERO, size), colors.second)
	for i in 7:
		for k in 5:
			var at: Vector2 = Vector2(i * 112 - 30, k * 112 - 60)
			bg.draw_rect(Rect2(at, Vector2(112, 112)), colors.ink, false, 2.5)
			if (i + k) % 2 == 0:
				Press.fill(bg, Press.box(at.x + 2, at.y + 2, 108, 108), Press.dots(colors.paper, 0.4))
			for c: Vector2 in [Vector2(10, 10), Vector2(102, 10), Vector2(10, 102), Vector2(102, 102)]:
				bg.draw_circle(at + c, 3, colors.ink)
	var c: Vector2 = Vector2(spot().x, g - 185)
	deco(Press.ellipse(c, 222, 222, 0, 60), colors.ink, 1.0)
	bg.draw_circle(c, 204, colors.main, true, -1.0, true)
	Press.rays(bg, c, 18, Press.dots(colors.paper, 0.45), 0.05, 200)
	bg.draw_circle(c, 150, colors.paper, true, -1.0, true)
	bg.draw_arc(c, 163, 0, TAU, 70, colors.paper, 4, true)
	for i in 16:
		bg.draw_circle(c + Vector2.from_angle(TAU * i / 16) * 213, 4, colors.paper, true, -1.0, true)
	bg.draw_rect(Rect2(0, g - 40, size.x, 40), colors.paper)
	for i in int(size.x / 44.0) + 2:
		Press.fill(bg, [Vector2(i * 44 - 20, g - 8), Vector2(i * 44, g - 36), Vector2(i * 44 + 22, g - 36), Vector2(i * 44 + 2, g - 8)], colors.ink)
	bg.draw_rect(Rect2(0, g - 42, size.x, 5), colors.ink)
	ground()


## Écran mural avec une courbe.
func monitor(x: float, y: float, w: float, h: float, wave: int = 1) -> void:
	deco(Press.box(x, y, w, h), colors.paper, 0.6)
	bg.draw_rect(Rect2(x + 9, y + 9, w - 18, h - 18), colors.ink)
	var curve: PackedVector2Array = []
	for i in 21:
		var t: float = i / 20.0
		curve.append(Vector2(x + 16 + t * (w - 32), y + h * 0.5 - sin(t * TAU * (1 + wave)) * h * 0.22 * (1.0 if i % 5 else 1.7)))
	bg.draw_polyline(curve, colors.main, 4, true)


## Station : nuit étoilée, grosse planète à anneau, membrures et sol quadrillé.
func station(planet: bool = true) -> void:
	bg.draw_rect(Rect2(Vector2.ZERO, size), colors.ink)
	for i in 70:
		var p: Vector2 = Vector2(Press.noise(i) * size.x, Press.noise(i + 100) * g)
		bg.draw_circle(p, 1.2 + Press.noise(i + 200) * 1.8, colors.paper, true, -1.0, true)
	if planet:
		var c: Vector2 = Vector2(spot().x, g - 190)
		bg.draw_circle(c, 200, colors.second, true, -1.0, true)
		for q: PackedVector2Array in Geometry2D.clip_polygons(Press.ellipse(c, 200, 200, 0, 60), Press.ellipse(c + Vector2(46, -30), 205, 205, 0, 60)):
			Press.fill(bg, q, colors.main)
		for q: PackedVector2Array in Geometry2D.clip_polygons(Press.ellipse(c, 200, 200, 0, 60), Press.ellipse(c + Vector2(80, -52), 215, 215, 0, 60)):
			Press.fill(bg, q, Press.dots(colors.ink, 0.45))
		for i in 3:
			bg.draw_arc(c, 214 + i * 13, 0, TAU, 90, colors.main, 4.5 - i * 1.3, true)
	ground()
	for i in 13:
		var x: float = size.x / 2 + (i - 6) * 70
		bg.draw_line(Vector2(x, g - 4), Vector2(x + (i - 6) * 90, size.y), colors.ink, 2.5, true)
	for y: float in [g + 16, g + 46]:
		bg.draw_line(Vector2(0, y), Vector2(size.x, y), colors.ink, 2.5)
	for side: float in [0.0, 1.0]:
		var x: float = side * size.x
		var d: float = 1.0 - side * 2.0
		deco([Vector2(x - d * 10, -10), Vector2(x + d * 66, -10), Vector2(x + d * 30, g * 0.45), Vector2(x + d * 58, g), Vector2(x - d * 10, g)], colors.paper, 0.9)
		for k in 4:
			bg.draw_circle(Vector2(x + d * 16, 60 + k * 120), 6, colors.main, true, -1.0, true)
