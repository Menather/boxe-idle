class_name TrainingView
extends Control
## Affiche d'entraînement : décor, matériel et animation selon la stat et le palier.
## Le décor fixe n'est imprimé qu'une fois ; seul le calque des acteurs est animé.

const SIZE: float = 1.18
## Cadence de l'animation : quelques images par seconde, comme une affiche qui bouge.
const FRAME: float = 1.0 / 30.0

var colors: Poster
var look: Dictionary = {}
var stat: String = "force"
var tier: int = 1
## 1 en pleine forme, moins en récupération, 0 quand le plafond est atteint.
var tempo: float = 1.0
var clock: float = 0.0
## Hauteur réservée en bas à la légende.
var margin: float = 70.0

var _actors: Control
var _scene: String = ""
var _since: float = 0.0


func _init() -> void:
	clip_contents = true
	material = Press.material()
	_actors = Control.new()
	_actors.use_parent_material = true
	_actors.mouse_filter = MOUSE_FILTER_IGNORE
	_actors.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_actors.draw.connect(_draw_actors)
	add_child(_actors)


func _process(delta: float) -> void:
	clock += delta * tempo
	_since += delta
	var now: String = "%s%d" % [stat, tier]
	if now != _scene:
		_scene = now
		queue_redraw()
		_since = FRAME
	if _since >= FRAME:
		_since = fmod(_since, FRAME)
		_actors.queue_redraw()


func _ground() -> float:
	return size.y - margin


## Place du boxeur.
func _at() -> Vector2:
	return Vector2(size.x * {"force1": 0.55, "force2": 0.45, "vitesse1": 0.4, "vitesse2": 0.5}.get(_scene, 0.5), _ground() + 20)


func _draw() -> void:
	var g: float = _ground()
	if stat == "travail":
		_street(g)
		return
	var sun: Vector2 = Vector2(_at().x, g - 270)
	match _scene:
		"vitesse2":
			_yard(g)
		_:
			Press.sky(self, Rect2(Vector2.ZERO, size), sun, 250, colors)
			match _scene:
				"force1": _suburb(g)
				"force2": _forest(g)
				"vitesse1": pass
				_: _suburb(g)
	if _scene != "vitesse1":
		_floor(self, g)
	match _scene:
		"force1":
			Press.shadow(self, Vector2(150, g + 8), 190, colors)
			Press.shadow(self, Vector2(size.x - 80, g + 24), 130, colors)
			_stall(24, g)
			_sack(self, Vector2(size.x - 72, g - 14), 0.95, 0.03)
			_sack(self, Vector2(size.x - 50, g - 72), 0.88, -0.1)
		"force2":
			_log_pile(g)
	Press.shadow(self, _at() + Vector2(6, 4), 125, colors)


func _draw_actors() -> void:
	if stat == "travail":
		_moving()
		return
	match _scene:
		"force1": _market()
		"force2": _woodcutting()
		"vitesse1": _chickens()
		"vitesse2": _rope()
		_: _shadow_boxing()


func _floor(ci: CanvasItem, g: float) -> void:
	ci.draw_rect(Rect2(0, g - 8, size.x, size.y), colors.second)
	ci.draw_rect(Rect2(0, g - 8, size.x, 4), colors.ink)
	for i in 3:
		Press.fill(ci, Press.box(0, g + 34 + i * 26, size.x, 26 if i < 2 else 400), Press.dots(colors.main, 0.2 + i * 0.17))


func _form(poly: PackedVector2Array, color: Color, k: float = 0.55, ci: CanvasItem = _actors) -> void:
	Press.form(ci, poly, color, colors, k)


func _idle_pose() -> Dictionary:
	var p: Dictionary = Figure.pose("stand")
	p.hip = Vector2(0, sin(Time.get_ticks_msec() * 0.002) * 2.0)
	return p


func _draw_idle() -> Dictionary:
	return Figure.draw(_actors, _at(), SIZE, 1, _idle_pose(), look, colors, false)


# --- Décors ------------------------------------------------------------------

## Faubourg : toits et cheminées d'usine.
func _suburb(g: float) -> void:
	var x: float = -20
	var i: int = 0
	while x < size.x:
		var w: float = 54 + Press.noise(i) * 54
		var y: float = g - 66 - Press.noise(i + 30) * 80
		Press.flat(self, [Vector2(x, g), Vector2(x, y), Vector2(x + w * 0.5, y - 26), Vector2(x + w, y), Vector2(x + w, g)], colors.ink)
		if i % 4 == 2:
			Press.flat(self, [Vector2(x + 12, y - 110), Vector2(x + 30, y - 110), Vector2(x + 34, y), Vector2(x + 8, y)], colors.ink)
			for s in 4:
				Press.fill(self, Press.ellipse(Vector2(x + 26 + s * 20, y - 126 - s * 16), 13 + s * 6, 10 + s * 5), colors.ink if s == 0 else Press.dots(colors.ink, 0.6 - s * 0.12))
		for r in 2:
			if Press.noise(i * 7 + r) > 0.35:
				draw_rect(Rect2(x + 14 + r * 22, y + 18 + r * 8, 10, 15), colors.second)
		x += w
		i += 1


func _forest(g: float) -> void:
	for row in 2:
		for i in 9 - row * 2:
			var x: float = size.x * (0.0 + i * (0.13 if row == 0 else 0.17)) + Press.noise(i + row * 9) * 30
			# Le bûcheron reste détaché sur le soleil.
			if row == 1 and absf(x - _at().x) < 110:
				continue
			var tall: float = (210.0 if row == 0 else 330.0) + Press.noise(i * 3 + row) * 70
			var tree: PackedVector2Array = [Vector2(x, g - tall)]
			for k in 4:
				var half: float = tall * (0.09 + k * 0.05)
				var y: float = g - tall * (0.76 - k * 0.2)
				tree.append(Vector2(x + half, y))
				if k < 3:
					tree.append(Vector2(x + half * 0.5, y - 6))
			tree.append(Vector2(x + 8, g - tall * 0.14))
			tree.append(Vector2(x + 8, g))
			var left: PackedVector2Array = []
			for q: Vector2 in tree:
				left.append(Vector2(2 * x - q.x, q.y))
			left.reverse()
			tree.append_array(left.slice(0, -1))
			if row == 0:
				Press.fill(self, tree, colors.second)
				Press.fill(self, tree, Press.dots(colors.ink, 0.5))
			else:
				Press.flat(self, tree, colors.ink)
				for q: PackedVector2Array in Geometry2D.clip_polygons(tree, Transform2D(0.0, Vector2(-7, 5)) * tree):
					Press.fill(self, q, Press.dots(colors.second, 0.55))


func _log_pile(g: float) -> void:
	Press.shadow(self, Vector2(90, g + 14), 130, colors)
	for row in 3:
		for k in 4 - row:
			var c: Vector2 = Vector2(28 + k * 50 + row * 25, g - 14 - row * 43)
			_form(Press.ellipse(c, 25, 25), colors.paper, 0.5, self)
			draw_arc(c, 15, 0.3, TAU, 24, colors.main, 3, true)
			draw_arc(c, 7, 0, 5.0, 16, colors.main, 3, true)


func _stall(x: float, y: float) -> void:
	for dx: float in [14.0, 238.0]:
		_form(Press.box(x + dx, y - 330, 12, 330), colors.ink, 0.6, self)
	_form(Press.box(x + 4, y - 122, 258, 14), colors.second, 0.5, self)
	_crate(x + 24, y - 122, 104, 44, colors.main)
	_crate(x + 138, y - 122, 104, 44, colors.paper)
	_crate(x + 18, y, 112, 56, colors.second)
	_crate(x + 138, y, 112, 56, colors.main)
	for i in 7:
		var a: float = x - 16 + i * 42.0
		var top: float = x + 14 + i * 34.0
		var strip: PackedVector2Array = [Vector2(top, y - 392), Vector2(top + 34, y - 392), Vector2(a + 42, y - 326)]
		for k in 7:
			strip.append(Vector2(a + 21 + cos(PI * k / 6.0) * 21, y - 324 + sin(PI * k / 6.0) * 17))
		strip.append(Vector2(a, y - 326))
		_form(strip, colors.main if i % 2 == 0 else colors.paper, 0.6, self)
	_form(Press.box(x + 8, y - 400, 250, 11), colors.ink, 0.6, self)


func _crate(x: float, y: float, w: float, h: float, fruit: Color) -> void:
	for row in 2:
		for i in int(w / 22):
			_form(Press.ellipse(Vector2(x + 14 + i * 22 + row * 5, y - h - 10 + row * 11), 12.5, 12, 0, 18), fruit, 0.5, self)
	draw_rect(Rect2(x + 3, y - h, w - 6, h), colors.ink)
	for i in 3:
		_form(Press.box(x, y - h + i * h / 3.0 + 1, w, h / 3.0 - 5), colors.second, 0.3, self)
	for dx: float in [5.0, w - 17.0]:
		_form(Press.box(x + dx, y - h - 1, 12, h + 1), colors.second, 0.4, self)


## Cour d'école : mur de briques, horloge, fenêtre et marelle.
func _yard(g: float) -> void:
	var sun: Vector2 = Vector2(_at().x, g - 270)
	Press.sky(self, Rect2(Vector2.ZERO, size), sun, 250, colors)
	var wall: float = g - 236
	_form([Vector2(-20, g), Vector2(-20, wall), Vector2(size.x + 20, wall), Vector2(size.x + 20, g)], colors.main, 0.8, self)
	for row in 8:
		var y: float = wall + row * 30
		draw_rect(Rect2(0, y, size.x, 2.5), colors.ink)
		for k in int(size.x / 70.0) + 1:
			var x: float = k * 70 + (35 if row % 2 else 0)
			draw_rect(Rect2(x, y, 2.5, 30), colors.ink)
			if Press.noise(row * 31 + k) > 0.72:
				Press.fill(self, Press.box(x + 3, y + 3, 67, 27), Press.dots(colors.ink, 0.35))
	draw_circle(sun + Vector2(0, 110), 172, colors.second, true, -1.0, true)
	draw_arc(sun + Vector2(0, 110), 184, 0, TAU, 80, colors.second, 4, true)
	_form(Press.box(-20, wall - 16, size.x + 40, 16), colors.ink, 0.6, self)
	var c: Vector2 = Vector2(size.x * 0.14, wall + 76)
	_form(Press.ellipse(c, 48, 48, 0, 40), colors.ink, 0.8, self)
	Press.flat(self, Press.ellipse(c, 38, 38, 0, 36), colors.paper)
	for i in 12:
		draw_line(c + Vector2.from_angle(TAU * i / 12) * 30, c + Vector2.from_angle(TAU * i / 12) * 35, colors.ink, 3, true)
	draw_line(c, c + Vector2(0, -25), colors.ink, 5, true)
	draw_line(c, c + Vector2(17, 8), colors.main, 5, true)
	var w: Rect2 = Rect2(size.x * 0.77, wall + 34, 118, 134)
	draw_rect(w, colors.ink)
	for i in 4:
		var pane: Rect2 = Rect2(w.position + Vector2(8 + (i % 2) * 54, 8 + int(i / 2.0) * 61), Vector2(48, 57))
		draw_rect(pane, colors.paper)
		Press.fill(self, [pane.position, pane.position + Vector2(48, 0), pane.position + Vector2(0, 57)], Press.dots(colors.second, 0.6))
	_form(Press.box(w.position.x - 8, w.end.y, w.size.x + 16, 12), colors.paper, 0.5, self)


## Rue du déménagement : l'immeuble à vider à gauche, le camion à remplir à droite.
func _street(g: float) -> void:
	Press.sky(self, Rect2(Vector2.ZERO, size), Vector2(size.x * 0.42, g - 250), 230, colors)
	_suburb(g)
	_floor(self, g)
	var w: float = size.x * 0.2
	_form(Press.box(-20, -20, w + 20, g + 30), colors.main, 0.9, self)
	for row in 2:
		var pane: Rect2 = Rect2(26, g - 420 + row * 112, w - 58, 74)
		draw_rect(pane.grow(6), colors.ink)
		draw_rect(pane, colors.paper if row == 0 else colors.second)
		draw_rect(Rect2(pane.get_center().x - 2, pane.position.y, 4, pane.size.y), colors.ink)
		_form(Press.box(pane.position.x - 12, pane.end.y + 4, pane.size.x + 24, 10), colors.paper, 0.4, self)
	_form(Press.box(24, g - 186, w - 48, 196), colors.ink, 0.7, self)
	Press.shadow(self, Vector2(size.x * 0.86, g + 30), 190, colors)


# --- Accessoires -------------------------------------------------------------

func _sack(ci: CanvasItem, at: Vector2, s: float, turn: float = 0.0, squash: float = 1.0) -> void:
	var f: Transform2D = Transform2D(turn, Vector2(s, s * squash), 0.0, at)
	_form(f * Press.smooth([Vector2(66, -34), Vector2(86, -62), Vector2(102, -52), Vector2(92, -22), Vector2(80, -14)]), colors.paper, 0.75, ci)
	_form(f * Press.smooth([Vector2(-78, 4), Vector2(-74, -28), Vector2(-44, -42), Vector2(0, -38), Vector2(44, -44), Vector2(78, -30), Vector2(84, 2), Vector2(74, 32), Vector2(30, 40), Vector2(-24, 37), Vector2(-68, 34)]), colors.paper, 0.75, ci)
	Press.flat(ci, f * PackedVector2Array([Vector2(66, -38), Vector2(72, -42), Vector2(88, -14), Vector2(81, -11)]), colors.ink)
	ci.draw_set_transform_matrix(f)
	ci.draw_string(Poster.FONT, Vector2(-Poster.FONT.get_string_size("Patates", HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x / 2, 13), "Patates", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, colors.ink)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## La poule. nod : elle lève la tête. step : phase de course, négatif à l'arrêt.
func _hen(at: Vector2, s: float, facing: float, nod: float = 0.0, step: float = -1.0) -> void:
	var run: bool = step >= 0.0
	var hop: float = absf(sin(step)) * 9.0 if run else 0.0
	var f: Transform2D = Transform2D(0.12 * facing if run else 0.0, Vector2(s * facing, s), 0.0, at + Vector2(0, -hop * s))
	for i in 2:
		var x: float = -6.0 + i * 14
		var swing: float = sin(step + i * PI) * 16.0 if run else 0.0
		_actors.draw_line(f * Vector2(x, -24), f * Vector2(x + swing, -3), colors.ink, 6 * s, true)
		_actors.draw_line(f * Vector2(x + swing - 2, -2), f * Vector2(x + swing + 11, -2), colors.ink, 5 * s, true)
	var k: float = 0.5
	_form(f * Press.smooth([Vector2(-30, -46), Vector2(-54, -78), Vector2(-46, -86), Vector2(-52, -98), Vector2(-34, -92), Vector2(-20, -62)]), colors.second, k)
	_form(f * Press.smooth([Vector2(-34, -48), Vector2(-16, -62), Vector2(8, -62), Vector2(16, -84), Vector2(22, -100 - nod * 5), Vector2(36, -100 - nod * 5), Vector2(40, -84), Vector2(36, -50), Vector2(20, -24), Vector2(-8, -18), Vector2(-28, -28)]), colors.paper, k)
	var flap: float = sin(step * 2.0) * 0.5 if run else 0.0
	_form(f * Transform2D(flap, Vector2(8, -48)) * Press.smooth([Vector2(-26, -2), Vector2(0, -2), Vector2(-2, 14), Vector2(-22, 16), Vector2(-36, 8)]), colors.second, k * 0.8)
	var h: Transform2D = f * Transform2D(-0.55 * nod, Vector2(28, -96 - nod * 5))
	_form(h * Press.smooth([Vector2(-6, -8), Vector2(-7, -20), Vector2(0, -15), Vector2(3, -23), Vector2(8, -14), Vector2(13, -16), Vector2(10, -6)]), colors.main, 0.3)
	_form(h * PackedVector2Array([Vector2(8, -6), Vector2(25, 1), Vector2(8, 7)]), colors.second, 0.25)
	Press.flat(_actors, h * Press.ellipse(Vector2(2, 0), 11.5, 10.5), colors.paper)
	Press.flat(_actors, h * Press.ellipse(Vector2(6, -2), 2.8, 2.8, 0, 12), colors.ink)


# --- Travail -----------------------------------------------------------------

## Aller chargé, lancer dans le camion, retour les mains vides.
func _moving() -> void:
	var g: float = _ground()
	var item: String = Data.work.jobs[tier].load
	var phase: float = fmod(clock / 5.2, 1.0)
	var door: float = size.x * 0.13
	var tail: float = size.x * 0.52
	var going: bool = phase < 0.56
	var walk: float = clampf(phase / 0.46, 0.0, 1.0) if going else 1.0 - clampf((phase - 0.6) / 0.4, 0.0, 1.0)
	var at: Vector2 = Vector2(lerpf(door, tail, walk), g + 24)
	var throwing: float = clampf((phase - 0.46) / 0.12, 0.0, 1.0)
	var c: float = clock * (7.0 if going else 9.5)
	var stepping: bool = walk > 0.0 and walk < 1.0
	Press.shadow(_actors, at + Vector2(4, 4), 100, colors)
	var p: Dictionary = Figure.pose("stand")
	if stepping:
		p.merge({"hip": Vector2(2, 8 - absf(sin(c)) * 8), "lean": 0.08 if going else 0.14, "ff": _stride(c) * 0.75, "fb": _stride(c + PI) * 0.75,
			"gf": Vector2(34 - cos(c) * 40, -160 - cos(c) * 12), "gb": Vector2(4 + cos(c) * 40, -160 + cos(c) * 12)}, true)
	if going:
		p.merge({"gf": Vector2(66, -312).lerp(Vector2(128, -250), throwing), "gb": Vector2(-60, -312).lerp(Vector2(70, -262), throwing),
			"lean": 0.04 + throwing * 0.3}, true)
	var f: Dictionary = Figure.build(at, 1.0, 1.0 if going else -1.0, p, look, false)
	Figure.paint(_actors, f, colors)
	if phase < 0.6:
		var held: Vector2 = Vector2(at.x + 4, at.y - 310 + p.hip.y)
		var bed: Vector2 = Vector2(size.x * 0.88, g - 84)
		var fly: float = clampf((phase - 0.5) / 0.1, 0.0, 1.0)
		var spot: Vector2 = held.lerp(bed, fly) - Vector2(0, sin(fly * PI) * 40)
		Loads.paint(_actors, item, Transform2D(sin(c) * 0.04 if stepping else fly * 0.25, spot), colors)
		if throwing <= 0.0:
			Figure.paint(_actors, f, colors, ["fist_f"])
	_truck(g)


func _truck(g: float) -> void:
	var x: float = size.x * 0.69
	var w: float = size.x - x + 30
	for cx: float in [x + 74, x + 190]:
		Press.flat(_actors, Press.ellipse(Vector2(cx, g - 4), 40, 40, 0, 32), colors.ink)
		Press.flat(_actors, Press.ellipse(Vector2(cx, g - 4), 17, 17, 0, 22), colors.paper)
	_form(Press.box(x, g - 330, w, 280), colors.paper, 0.9)
	_form(Press.box(x - 12, g - 60, w + 12, 18), colors.ink, 0.5)
	_actors.draw_rect(Rect2(x, g - 116, w, 18), colors.main)
	var room: int = int(size.x - x - 26)
	_actors.draw_string(Poster.FONT, Vector2(x + 16, g - 246), "Déménagements", HORIZONTAL_ALIGNMENT_LEFT, room, 28, colors.ink)
	_actors.draw_string(Poster.FONT, Vector2(x + 16, g - 186), "Lapoigne", HORIZONTAL_ALIGNMENT_LEFT, room, 52, colors.main)
	_actors.draw_string(Poster.FONT, Vector2(x + 16, g - 146), "On casse, on recolle", HORIZONTAL_ALIGNMENT_LEFT, room, 21, colors.ink)


# --- Force -------------------------------------------------------------------

func _market() -> void:
	var at: Vector2 = _at()
	if tempo <= 0.0:
		_draw_idle()
		_sack(_actors, at + Vector2(118, -30), 1.0)
		_hen(at + Vector2(118, -66), 0.9, -1.0)
		return
	var lift: float = smoothstep(-0.55, 0.75, sin(clock * 2.6))
	_hen(at + Vector2(128, 14), 0.92, -1.0, lift)
	var p: Dictionary = Figure.pose("stand")
	p.merge({"hip": Vector2(0, 28).lerp(Vector2.ZERO, lift), "lean": lerpf(0.04, -0.03, lift), "head": Vector2(6, -6), "ff": Vector2(42, 0), "fb": Vector2(-44, 0),
		"gf": Vector2(84, -240).lerp(Vector2(76, -318), lift), "gb": Vector2(-62, -240).lerp(Vector2(-66, -318), lift)}, true)
	var f: Dictionary = Figure.build(at, SIZE, 1, p, look, false)
	Figure.paint(_actors, f, colors)
	_sack(_actors, (f.points.front + f.points.back) * 0.5 + Vector2(2, -44), 1.2, sin(clock * 2.6) * 0.03, 1.0 - 0.06 * lift)
	Figure.paint(_actors, f, colors, ["fist_f"])


func _woodcutting() -> void:
	var at: Vector2 = _at()
	var stump: Vector2 = at + Vector2(196, 0)
	Press.shadow(_actors, stump + Vector2(0, 4), 90, colors)
	_form(Press.smooth([stump + Vector2(-56, 4), stump + Vector2(-46, -20), stump + Vector2(-46, -56), stump + Vector2(46, -56), stump + Vector2(46, -20), stump + Vector2(58, 4), stump + Vector2(0, 8)], 3), colors.second, 0.8)
	_form(Press.ellipse(stump + Vector2(0, -56), 47, 11, 0, 30), colors.paper, 0.3)
	_actors.draw_arc(stump + Vector2(0, -56), 6, 0, TAU, 16, colors.main, 3, true)
	var phase: float = fmod(clock * 0.62, 1.0)
	# Montée lente, frappe sèche, reprise.
	var up: float = smoothstep(0.0, 0.55, phase) if phase < 0.6 else 1.0 - smoothstep(0.6, 0.68, phase)
	var split: float = clampf((phase - 0.67) / 0.33, 0.0, 1.0) if phase > 0.67 and tempo > 0.0 else 0.0
	if tempo <= 0.0:
		_log(stump + Vector2(0, -98), 0.0, 1.0)
		var points: Dictionary = Figure.build(at, SIZE, 1, _idle_pose(), look, false).points
		_axe(at + Vector2(points.front.x - at.x + 8, -2), points.front + Vector2(6, -30))
		_draw_idle()
		return
	var p: Dictionary = Figure.pose("stand")
	p.merge({"hip": Vector2(12, 28).lerp(Vector2(-4, 0), up), "lean": lerpf(0.55, -0.12, up), "head": Vector2(2, -2), "ff": Vector2(46, 0), "fb": Vector2(-42, 0),
		"gf": Vector2(118, -156).lerp(Vector2(38, -322), up), "gb": Vector2(98, -146).lerp(Vector2(18, -306), up)}, true)
	var f: Dictionary = Figure.build(at, SIZE, 1, p, look, false)
	var along: float = lerpf(0.25, -2.2, up)
	_axe(f.points.front - Vector2.from_angle(along) * 40, f.points.front + Vector2.from_angle(along) * 96)
	Figure.paint(_actors, f, colors)
	if split <= 0.0:
		_log(stump + Vector2(0, -98), 0.0, 1.0)
		return
	var fall: float = split * split * 170.0
	_log(stump + Vector2(-12 - split * 60, -98 - split * 70 + fall), -split * 2.6, 0.5)
	_log(stump + Vector2(14 + split * 130, -98 - split * 90 + fall), split * 3.0, 0.5)
	if split < 0.35:
		var blast: Vector2 = stump + Vector2(-4, -74)
		Press.flat(_actors, Press.star(blast, 9, 46 + split * 60, 0.45, 0.2, 0.6), colors.ink)
		Press.flat(_actors, Press.star(blast, 9, 38 + split * 60, 0.42, 0.2, 0.6), colors.paper)
	for i in 7:
		var d: Vector2 = Vector2.from_angle(-0.4 - i * 0.36) * (50 + 130 * split * (0.5 + Press.noise(i)))
		var c: Vector2 = stump + Vector2(0, -74 + fall * 0.7) + d
		Press.flat(_actors, Transform2D(i + split * 7, c) * PackedVector2Array([Vector2(-7, 0), Vector2(0, -3), Vector2(8, 1), Vector2(0, 4)]), colors.paper if i % 2 else colors.ink)


func _log(at: Vector2, angle: float, half: float) -> void:
	var f: Transform2D = Transform2D(angle, at)
	_form(f * Press.box(-24 * half, -40, 48 * half, 80), colors.main, 0.6)
	_form(f * Press.ellipse(Vector2(0, -40), 24 * half, 7, 0, 20), colors.paper, 0.2)


func _axe(grip: Vector2, head: Vector2) -> void:
	var along: Vector2 = (head - grip).normalized()
	var n: Vector2 = along.orthogonal()
	_form([grip + n * 5, head + n * 4, head - n * 4, grip - n * 5], colors.second, 0.4)
	var b: Vector2 = -n
	_form(Press.smooth([head - along * 13 - b * 10, head + along * 11 - b * 10, head + along * 11 + b * 8, head + along * 25 + b * 44, head + along * 2 + b * 49, head - along * 25 + b * 42, head - along * 13 + b * 8], 3), colors.paper, 0.55)


# --- Vitesse -----------------------------------------------------------------

func _chickens() -> void:
	var g: float = _ground()
	var speed: float = clock * 360.0
	# Collines, ferme au loin, clôture et mottes qui défilent.
	var hills: PackedVector2Array = [Vector2(-10, g)]
	for i in 25:
		var x: float = i * size.x / 23.0 - 10
		hills.append(Vector2(x, g - 96 - sin((x + speed * 0.05) * 0.013) * 28 - sin((x + speed * 0.05) * 0.031) * 10))
	hills.append(Vector2(size.x + 30, g))
	Press.fill(_actors, hills, colors.ink)
	var far: float = fposmod(-speed * 0.15 + 520, size.x + 420) - 300
	_form(Press.box(far, g - 178, 190, 178), colors.main, 0.9)
	_form([Vector2(far - 24, g - 172), Vector2(far + 14, g - 236), Vector2(far + 95, g - 268), Vector2(far + 176, g - 236), Vector2(far + 214, g - 172)], colors.ink, 1.0)
	_form(Press.box(far + 62, g - 108, 66, 108), colors.paper, 0.5)
	_actors.draw_line(Vector2(far + 62, g - 108), Vector2(far + 128, g), colors.ink, 5, true)
	_actors.draw_line(Vector2(far + 128, g - 108), Vector2(far + 62, g), colors.ink, 5, true)
	_floor(_actors, g)
	var shift: float = fposmod(-speed * 0.5, 96.0)
	for y: float in [82.0, 46.0]:
		_form(Press.box(-10, g - y, size.x + 20, 13), colors.paper, 0.4)
	for i in int(size.x / 96.0) + 3:
		var x: float = shift + (i - 1) * 96
		_form([Vector2(x, g), Vector2(x, g - 100), Vector2(x + 9, g - 112), Vector2(x + 18, g - 100), Vector2(x + 18, g)], colors.paper, 0.5)
	for i in 10:
		var x: float = fposmod(i * 131.0 - speed, size.x + 80) - 40
		var y: float = g + 18 + (i * 37) % 60
		Press.fill(_actors, [Vector2(x, y), Vector2(x + 14, y - 7), Vector2(x + 40, y)], colors.ink)
	var at: Vector2 = _at()
	Press.shadow(_actors, at + Vector2(6, 4), 115, colors)
	if tempo <= 0.0:
		_draw_idle()
		_hen(at + Vector2(140, 4), 1.1, -1.0)
		_hen(at + Vector2(262, 0), 0.9, 1.0)
		return
	var c: float = clock * 11.0
	var p: Dictionary = Figure.pose("stand")
	p.merge({"hip": Vector2(6, 6 - absf(sin(c)) * 12), "lean": 0.34, "head": Vector2(4, 0), "ff": _stride(c), "fb": _stride(c + PI),
		"gf": Vector2(64 - cos(c) * 48, -186 - cos(c) * 28), "gb": Vector2(48 + cos(c) * 48, -186 + cos(c) * 28)}, true)
	Figure.draw(_actors, at, SIZE, 1, p, look, colors, false)
	var near: Vector2 = at + Vector2(222 + sin(clock * 1.7) * 30, 6)
	var ahead: Vector2 = at + Vector2(338 + sin(clock * 1.1 + 2.0) * 24, -4)
	Press.shadow(_actors, ahead, 46, colors)
	_hen(ahead, 0.95, 1.0, 0.0, clock * 19.0 + 1)
	Press.shadow(_actors, near, 54, colors)
	_hen(near, 1.2, 1.0, 0.0, clock * 17.0)
	for i in 4:
		var age: float = fposmod(clock * 0.8 + i * 0.25, 1.0)
		var o: Vector2 = at + Vector2(230 - age * 380 + i * 20, -90 - sin(age * 3.0) * 90 + i * 16)
		_form(Transform2D(age * 7 + i, o) * Press.smooth([Vector2(-13, 0), Vector2(0, -5), Vector2(14, -1), Vector2(0, 5)], 3), colors.paper, 0.2)


func _stride(phase: float) -> Vector2:
	return Vector2(cos(phase) * 66.0 - 6, minf(0.0, sin(phase) * 56.0))


func _rope() -> void:
	var at: Vector2 = _at()
	for i in 5:
		_actors.draw_rect(Rect2(size.x * 0.68 + i * 44, _ground() + 26, 40, 26), colors.ink, false, 3)
	if tempo <= 0.0:
		var idle: Dictionary = _draw_idle()
		_cord([idle.front, idle.front + Vector2(24, 60), at + Vector2(84, -8), at + Vector2(140, -2)])
		return
	var turn: float = clock * 9.0
	# Le saut culmine quand la corde passe sous les pieds.
	var air: float = maxf(0.0, cos(turn)) * 28.0
	var p: Dictionary = Figure.pose("stand")
	var kick: float = 10.0 if int(turn / TAU) % 2 == 0 else -10.0
	p.merge({"hip": Vector2(0, 8 - air), "lean": 0.05, "ff": Vector2(22 + kick, -air), "fb": Vector2(-18 + kick, -air),
		"gf": Vector2(76, -152 - air * 0.6) + Vector2.from_angle(turn) * 7, "gb": Vector2(-66, -152 - air * 0.6) + Vector2.from_angle(turn) * 7}, true)
	var f: Dictionary = Figure.build(at, SIZE, 1, p, look, false)
	var reach: float = (182.0 if cos(turn) > 0.0 else 232.0) * cos(turn) * SIZE
	var points: PackedVector2Array = []
	for i in 25:
		var t: float = i / 24.0
		var bulge: float = pow(sin(t * PI), 0.55)
		points.append(f.points.back.lerp(f.points.front, t) + Vector2((t - 0.5) * 70.0 * bulge, reach * bulge))
	if sin(turn) <= 0.0:
		_cord(points)
	Figure.paint(_actors, f, colors)
	if sin(turn) > 0.0:
		_cord(points)


func _cord(points: PackedVector2Array) -> void:
	_actors.draw_polyline(points, colors.ink, 11, true)
	_actors.draw_polyline(points, colors.paper, 5, true)


func _shadow_boxing() -> void:
	var names: Array[String] = ["jab", "cross", "slip", "hook", "uppercut"]
	var phase: float = clock * 1.6
	var w: float = pow(maxf(0.0, sin(fmod(phase, 1.0) * PI)), 0.7)
	Figure.draw(_actors, _at(), SIZE, 1, Figure.blend(Figure.GUARD, Figure.pose(names[int(phase) % names.size()]), w), look, colors, true)
