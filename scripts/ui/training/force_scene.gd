class_name ForceScene
extends TrainingScene


func _init(view: TrainingView, actors_layer: CanvasItem) -> void:
	super(view, actors_layer)
	places = [0.55, 0.45, 0.5, 0.36, 0.36, 0.5]


func backdrop(tier: int) -> void:
	match tier:
		1:
			outdoor()
			suburb()
			ground()
			shadow(Vector2(150, g + 8), 190, bg)
			shadow(Vector2(size.x - 80, g + 24), 130, bg)
			_stall(24, g)
			_sack(bg, Vector2(size.x - 72, g - 14), 0.95, 0.03)
			_sack(bg, Vector2(size.x - 50, g - 72), 0.88, -0.1)
		2:
			outdoor()
			_forest()
			ground()
			_log_pile()
		3:
			club()
			placard(32, 160, Lang.t("Du muscle"))
			_rack(size.x - 176, g + 6)
		4:
			arena()
			_mirror()
		5:
			lab()
			monitor(18, 40, 128, 92)
		6:
			station()
	shadow(spot() + Vector2(6, 4), 125, bg)


func actors(tier: int) -> void:
	match tier:
		1: _market()
		2: _woodcutting()
		3: _dumbbells()
		4: _barbell()
		5: _piston()
		6: _exoskeleton()


# --- Palier 3 : haltères en fonte --------------------------------------------

func _dumbbell(at: Vector2, s: float, angle: float = 0.0, ci: CanvasItem = fg) -> void:
	var f: Transform2D = Transform2D(angle, Vector2(s, s), 0.0, at)
	form(f * Press.box(-30, -5, 60, 10), colors.paper, 0.3, ci)
	for side: float in [-1.0, 1.0]:
		form(f * Press.smooth([Vector2(side * 22, -24), Vector2(side * 36, -24), Vector2(side * 36, 24), Vector2(side * 22, 24)], 3), colors.ink, 0.7, ci)
		form(f * Press.smooth([Vector2(side * 37, -16), Vector2(side * 47, -16), Vector2(side * 47, 16), Vector2(side * 37, 16)], 3), colors.main, 0.5, ci)


func _rack(x: float, y: float) -> void:
	shadow(Vector2(x + 80, y + 2), 110, bg)
	for dx: float in [0.0, 142.0]:
		deco(Press.box(x + dx, y - 170, 14, 170), colors.ink, 0.6)
	for row in 2:
		deco(Press.box(x - 8, y - 66 - row * 82, 174, 12), colors.paper, 0.5)
		for i in 2:
			_dumbbell(Vector2(x + 38 + i * 80, y - 90 - row * 82), 0.86 - row * 0.12, 0.0, bg)


func _dumbbells() -> void:
	if tempo <= 0.0:
		draw_idle()
		_dumbbell(spot() + Vector2(120, -22), 1.1)
		_dumbbell(spot() + Vector2(-130, -14), 1.1)
		return
	var a: float = smoothstep(-0.7, 0.8, sin(clock * 2.7))
	var b: float = smoothstep(-0.7, 0.8, sin(clock * 2.7 + PI))
	var p: Dictionary = pose({"hip": Vector2(0, 6), "lean": lerpf(0.08, -0.08, a), "ff": Vector2(42, 0), "fb": Vector2(-42, 0),
		"gf": Vector2(58, -140).lerp(Vector2(74, -236), a) + Vector2(sin(a * PI) * 28, 0), "gb": Vector2(-44, -140).lerp(Vector2(34, -232), b) + Vector2(sin(b * PI) * 14, 0)})
	var f: Dictionary = Figure.build(spot(), SCALE, 1, p, look, false)
	_dumbbell(f.points.back, 1.0, -b * 0.5)
	Figure.paint(fg, f, colors)
	_dumbbell(f.points.front, 1.12, -a * 0.6)
	Figure.paint(fg, f, colors, ["fist_f"])
	if a > 0.8:
		sweat(f.points.head)


# --- Palier 4 : barre et miroir ----------------------------------------------

func _mirror() -> void:
	var x: float = size.x * 0.655
	deco(Press.box(x - 10, g - 372, size.x - x + 30, 372), colors.ink, 0.8)
	bg.draw_rect(Rect2(x, g - 362, size.x - x, 352), colors.paper)
	for i in 3:
		Press.fill(bg, [Vector2(x + 30 + i * 60, g - 362), Vector2(x + 70 + i * 60, g - 362), Vector2(x + i * 60 - 40 if i > 0 else x, g - 10 - 100), Vector2(maxf(x, x + i * 60 - 80), g - 110)], Press.dots(colors.second, 0.4))


func _weight_bar(f: Dictionary, s: float, bend: float) -> void:
	var mid: Vector2 = (f.points.front + f.points.back) * 0.5
	var curve: PackedVector2Array = []
	for i in 13:
		var t: float = i / 6.0 - 1.0
		curve.append(mid + Vector2(t * 168 * s, t * t * bend * s - 4))
	fg.draw_polyline(curve, colors.ink, 13 * s, true)
	fg.draw_polyline(curve, colors.paper, 6 * s, true)
	for side: float in [-1.0, 1.0]:
		var tip: Vector2 = curve[0] if side < 0 else curve[12]
		for k in 3:
			var h: float = (46.0 - k * 10) * s
			form(Press.smooth([tip + Vector2(side * (k * 15 - 14) * s, -h), tip + Vector2(side * (k * 15 - 1) * s, -h), tip + Vector2(side * (k * 15 - 1) * s, h), tip + Vector2(side * (k * 15 - 14) * s, h)], 3), [colors.main, colors.second, colors.ink][k], 0.6 * s)


func _barbell() -> void:
	var beat: float = fmod(clock * 0.42, 1.0) if tempo > 0.0 else 0.0
	# Accroupi, debout, épaulé-jeté, tenu, retour.
	var up: float = smoothstep(0.12, 0.3, beat) * (1.0 - smoothstep(0.86, 1.0, beat))
	var push: float = smoothstep(0.36, 0.5, beat) * (1.0 - smoothstep(0.74, 0.86, beat))
	var shake: float = sin(clock * 34.0) * 2.0 * push
	var p: Dictionary = pose({"hip": Vector2(-18, 62).lerp(Vector2(0, 6), up), "lean": lerpf(0.3, -0.03, up), "head": Vector2(6, -2), "ff": Vector2(48, 0), "fb": Vector2(-46, 0),
		"gf": Vector2(66, -168).lerp(Vector2(66, -238), up).lerp(Vector2(76 + shake, -332), push), "gb": Vector2(-40, -168).lerp(Vector2(-50, -238), up).lerp(Vector2(-66 + shake, -332), push)})
	if tempo <= 0.0:
		p = idle_pose()
	# Le reflet, plus petit et de l'autre côté du miroir.
	var ghost: Dictionary = look.duplicate()
	ghost.mirror = true
	for twin in 2:
		var s: float = 0.72 if twin == 0 else SCALE
		var at: Vector2 = Vector2(size.x * 0.84, g - 14) if twin == 0 else spot()
		var f: Dictionary = Figure.build(at, s, -1.0 if twin == 0 else 1.0, p, ghost if twin == 0 else look, false)
		if tempo <= 0.0:
			f.points.front = at + Vector2(0, -44 * s)
			f.points.back = f.points.front
			Figure.paint(fg, f, colors)
			_weight_bar(f, s if twin else s * 0.62, 0)
			continue
		if push < 0.5:
			_weight_bar(f, s if twin else s * 0.62, 14)
			Figure.paint(fg, f, colors)
		else:
			Figure.paint(fg, f, colors)
			_weight_bar(f, s if twin else s * 0.62, 26 + shake * 3)
		Figure.paint(fg, f, colors, ["fist_f", "fist_b"])
		if twin == 1 and push > 0.9:
			sweat(f.points.head, 1.8)


# --- Palier 5 : presse isocinétique ------------------------------------------

func _piston() -> void:
	var at: Vector2 = spot()
	var push: float = 0.5 + 0.5 * sin(clock * 1.9) if tempo > 0.0 else 0.0
	var shake: float = sin(clock * 40.0) * 1.6 if tempo > 0.0 else 0.0
	var p: Dictionary = pose({"hip": Vector2(-30, 26).lerp(Vector2(14, 12), push), "lean": lerpf(0.34, 0.5, push), "head": Vector2(-2, 6), "ff": Vector2(50, 0), "fb": Vector2(-74, 0),
		"gf": Vector2(82, -226).lerp(Vector2(150, -214), push), "gb": Vector2(74, -206).lerp(Vector2(142, -190), push)})
	var f: Dictionary = Figure.build(at, SCALE, 1, idle_pose() if tempo <= 0.0 else p, look, false)
	var y: float = at.y - 212 * SCALE
	var plate: float = (f.points.front.x if tempo > 0.0 else at.x + 150) + 14 + shake
	var body: float = size.x * 0.73
	shadow(Vector2(body + 120, g + 22), 190)
	form(Press.box(plate + 14, y - 17, body - plate + 20, 34), colors.paper, 0.8)
	for i in 3:
		form(Press.box(lerpf(plate + 30, body - 6, i / 3.0), y - 24, 12, 48), colors.main, 0.5)
	form(Press.box(plate, y - 62, 20, 124), colors.main, 0.8)
	form([Vector2(body, y - 90), Vector2(size.x + 20, y - 90), Vector2(size.x + 20, g + 22), Vector2(body - 26, g + 22), Vector2(body - 26, g - 20), Vector2(body, g - 40)], colors.paper, 1.0)
	form(Press.box(body - 16, y - 34, 40, 68), colors.ink, 0.8)
	# Le cadran et sa note, sans indulgence.
	var dial: Vector2 = Vector2((body + size.x) * 0.5 + 20, y - 24)
	form(Press.ellipse(dial, 52, 52, 0, 36), colors.ink, 0.7)
	Press.flat(fg, Press.ellipse(dial, 42, 42, 0, 36), colors.second)
	for i in 7:
		var d: Vector2 = Vector2.from_angle(PI + PI * i / 6.0)
		fg.draw_line(dial + d * 30, dial + d * 39, colors.ink, 4, true)
	fg.draw_line(dial, dial + Vector2.from_angle(PI * (1.05 + 0.85 * push)) * 34 + Vector2(shake, 0), colors.main, 6, true)
	fg.draw_circle(dial, 7, colors.ink, true, -1.0, true)
	form(Press.box(dial.x - 52, dial.y + 66, 104, 44), colors.ink, 0.6)
	words(fg, dial + Vector2(0, 89), "%d/20" % int(6 + push * 5.9), 34, colors.main)
	for i in 3:
		Press.flat(fg, Press.box(dial.x - 50, dial.y + 126 + i * 20, 100, 9), colors.ink)
	Figure.paint(fg, f, colors)
	if push > 0.75:
		sweat(f.points.head, 2.0)


# --- Palier 6 : exosquelette à gravité variable ------------------------------

func _exoskeleton() -> void:
	var worlds: Array = Data.equipment.signs.gravity
	var turn: float = clock / 4.2
	var place: int = int(turn) % worlds.size()
	var heavy: float = float(place) / (worlds.size() - 1)
	var beat: float = 0.5 - 0.5 * cos(turn * TAU * 2.0)
	var lift: float = beat if tempo > 0.0 else 0.0
	var at: Vector2 = spot()
	# Sur la Lune, il décolle ; le lundi, il s'enfonce.
	at.y -= maxf(0.0, sin(turn * TAU * 2.0)) * 60.0 * maxf(0.0, 0.3 - heavy) / 0.3 if tempo > 0.0 else 0.0
	for i in 3:
		var pulse: float = fposmod(clock * 0.7 + i / 3.0, 1.0)
		var ring: PackedVector2Array = Press.ellipse(Vector2(at.x, g + 20), 60 + pulse * 120, 8 + pulse * 13, 0, 40)
		Press.outline(fg, ring, colors.main, 5.0 * (1.0 - pulse) + 1.0)
	var shake: float = sin(clock * 38.0) * 3.0 * heavy
	var deep: float = lerpf(26, 78, heavy)
	var p: Dictionary = pose({"hip": Vector2(-14, deep).lerp(Vector2(0, 4 + heavy * 26), lift), "lean": lerpf(0.16, -0.03, lift), "head": Vector2(6, -4), "ff": Vector2(48, 0), "fb": Vector2(-48, 0),
		"gf": Vector2(70, -248 + deep).lerp(Vector2(74 + shake, -328 + heavy * 26), lift), "gb": Vector2(-60, -248 + deep).lerp(Vector2(-66 + shake, -328 + heavy * 26), lift)})
	if tempo <= 0.0:
		p = idle_pose()
	var f: Dictionary = Figure.build(at, SCALE, 1, p, look, false)
	var q: Dictionary = f.points
	var hip: Vector2 = at + (Vector2(0, -146) + p.hip) * SCALE
	# La charge passe derrière la tête quand il est accroupi.
	if tempo > 0.0:
		var c: Vector2 = (q.front + q.back) * 0.5 + Vector2(0, -44)
		form(Press.smooth([c + Vector2(-112, -30), c + Vector2(112, -30), c + Vector2(118, 24), c + Vector2(94, 34), c + Vector2(-94, 34), c + Vector2(-118, 24)], 3), colors.paper, 0.9)
		Press.flat(fg, Press.box(c.x - 98, c.y - 20, 196, 42), colors.ink)
		words(fg, c + Vector2(0, 1), worlds[place], 36, colors.second, 180)
	_strut([hip + Vector2(-26, 0), q.knee_b + Vector2(-20, 0), q.foot_b + Vector2(-20, -14)])
	_strut([q.shoulder_b + Vector2(-20, 0), q.elbow_b + Vector2(-20, 4), q.back + Vector2(-12, 8)])
	Figure.paint(fg, f, colors)
	form(Press.smooth([hip + Vector2(-46, 8), q.shoulder_b + Vector2(-34, 20), q.shoulder_b + Vector2(-24, -26), q.shoulder_b + Vector2(-2, -18), hip + Vector2(-22, 6)], 3), colors.main, 0.7)
	_strut([hip + Vector2(8, 4), q.knee_f + Vector2(8, 0), q.foot_f + Vector2(-6, -14)])
	_strut([q.shoulder_f, q.elbow_f, q.front + Vector2(0, 10)])
	if tempo > 0.0:
		Figure.paint(fg, f, colors, ["fist_f", "fist_b"])
		if heavy > 0.7:
			sweat(q.head, 2.0)


## Tige d'exosquelette, avec ses rotules.
func _strut(points: PackedVector2Array) -> void:
	fg.draw_polyline(points, colors.ink, 15, true)
	fg.draw_polyline(points, colors.second, 8, true)
	for c: Vector2 in points:
		fg.draw_circle(c, 12, colors.ink, true, -1.0, true)
		fg.draw_circle(c, 8, colors.main, true, -1.0, true)


# --- Paliers 1 et 2 ----------------------------------------------------------

func _forest() -> void:
	for row in 2:
		for i in 9 - row * 2:
			var x: float = size.x * (0.0 + i * (0.13 if row == 0 else 0.17)) + Press.noise(i + row * 9) * 30
			# Le bûcheron reste détaché sur le soleil.
			if row == 1 and absf(x - spot().x) < 110:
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
				Press.fill(bg, tree, colors.second)
				Press.fill(bg, tree, Press.dots(colors.ink, 0.5))
			else:
				Press.flat(bg, tree, colors.ink)
				for q: PackedVector2Array in Geometry2D.clip_polygons(tree, Transform2D(0.0, Vector2(-7, 5)) * tree):
					Press.fill(bg, q, Press.dots(colors.second, 0.55))


func _log_pile() -> void:
	Press.shadow(bg, Vector2(90, g + 14), 130, colors)
	for row in 3:
		for k in 4 - row:
			var c: Vector2 = Vector2(28 + k * 50 + row * 25, g - 14 - row * 43)
			form(Press.ellipse(c, 25, 25), colors.paper, 0.5, bg)
			bg.draw_arc(c, 15, 0.3, TAU, 24, colors.main, 3, true)
			bg.draw_arc(c, 7, 0, 5.0, 16, colors.main, 3, true)


func _stall(x: float, y: float) -> void:
	for dx: float in [14.0, 238.0]:
		form(Press.box(x + dx, y - 330, 12, 330), colors.ink, 0.6, bg)
	form(Press.box(x + 4, y - 122, 258, 14), colors.second, 0.5, bg)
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
		form(strip, colors.main if i % 2 == 0 else colors.paper, 0.6, bg)
	form(Press.box(x + 8, y - 400, 250, 11), colors.ink, 0.6, bg)


func _crate(x: float, y: float, w: float, h: float, fruit: Color) -> void:
	for row in 2:
		for i in int(w / 22):
			form(Press.ellipse(Vector2(x + 14 + i * 22 + row * 5, y - h - 10 + row * 11), 12.5, 12, 0, 18), fruit, 0.5, bg)
	bg.draw_rect(Rect2(x + 3, y - h, w - 6, h), colors.ink)
	for i in 3:
		form(Press.box(x, y - h + i * h / 3.0 + 1, w, h / 3.0 - 5), colors.second, 0.3, bg)
	for dx: float in [5.0, w - 17.0]:
		form(Press.box(x + dx, y - h - 1, 12, h + 1), colors.second, 0.4, bg)


func _sack(ci: CanvasItem, at: Vector2, s: float, turn: float = 0.0, squash: float = 1.0) -> void:
	var f: Transform2D = Transform2D(turn, Vector2(s, s * squash), 0.0, at)
	form(f * Press.smooth([Vector2(66, -34), Vector2(86, -62), Vector2(102, -52), Vector2(92, -22), Vector2(80, -14)]), colors.paper, 0.75, ci)
	form(f * Press.smooth([Vector2(-78, 4), Vector2(-74, -28), Vector2(-44, -42), Vector2(0, -38), Vector2(44, -44), Vector2(78, -30), Vector2(84, 2), Vector2(74, 32), Vector2(30, 40), Vector2(-24, 37), Vector2(-68, 34)]), colors.paper, 0.75, ci)
	Press.flat(ci, f * PackedVector2Array([Vector2(66, -38), Vector2(72, -42), Vector2(88, -14), Vector2(81, -11)]), colors.ink)
	ci.draw_set_transform_matrix(f)
	ci.draw_string(Poster.FONT, Vector2(-Poster.FONT.get_string_size(Lang.t("Patates"), HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x / 2, 13), Lang.t("Patates"), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, colors.ink)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func _market() -> void:
	var at: Vector2 = spot()
	if tempo <= 0.0:
		draw_idle()
		_sack(fg, at + Vector2(118, -30), 1.0)
		hen(at + Vector2(118, -66), 0.9, -1.0)
		return
	var lift: float = smoothstep(-0.55, 0.75, sin(clock * 2.6))
	hen(at + Vector2(128, 14), 0.92, -1.0, lift)
	var p: Dictionary = Figure.pose("stand")
	p.merge({"hip": Vector2(0, 28).lerp(Vector2.ZERO, lift), "lean": lerpf(0.04, -0.03, lift), "head": Vector2(6, -6), "ff": Vector2(42, 0), "fb": Vector2(-44, 0),
		"gf": Vector2(84, -240).lerp(Vector2(76, -318), lift), "gb": Vector2(-62, -240).lerp(Vector2(-66, -318), lift)}, true)
	var f: Dictionary = Figure.build(at, SCALE, 1, p, look, false)
	Figure.paint(fg, f, colors)
	_sack(fg, (f.points.front + f.points.back) * 0.5 + Vector2(2, -44), 1.2, sin(clock * 2.6) * 0.03, 1.0 - 0.06 * lift)
	Figure.paint(fg, f, colors, ["fist_f"])


func _woodcutting() -> void:
	var at: Vector2 = spot()
	var stump: Vector2 = at + Vector2(196, 0)
	Press.shadow(fg, stump + Vector2(0, 4), 90, colors)
	form(Press.smooth([stump + Vector2(-56, 4), stump + Vector2(-46, -20), stump + Vector2(-46, -56), stump + Vector2(46, -56), stump + Vector2(46, -20), stump + Vector2(58, 4), stump + Vector2(0, 8)], 3), colors.second, 0.8)
	form(Press.ellipse(stump + Vector2(0, -56), 47, 11, 0, 30), colors.paper, 0.3)
	fg.draw_arc(stump + Vector2(0, -56), 6, 0, TAU, 16, colors.main, 3, true)
	var phase: float = fmod(clock * 0.62, 1.0)
	# Montée lente, frappe sèche, reprise.
	var up: float = smoothstep(0.0, 0.55, phase) if phase < 0.6 else 1.0 - smoothstep(0.6, 0.68, phase)
	var split: float = clampf((phase - 0.67) / 0.33, 0.0, 1.0) if phase > 0.67 and tempo > 0.0 else 0.0
	if tempo <= 0.0:
		_log(stump + Vector2(0, -98), 0.0, 1.0)
		var points: Dictionary = Figure.build(at, SCALE, 1, idle_pose(), look, false).points
		_axe(at + Vector2(points.front.x - at.x + 8, -2), points.front + Vector2(6, -30))
		draw_idle()
		return
	var p: Dictionary = Figure.pose("stand")
	p.merge({"hip": Vector2(12, 28).lerp(Vector2(-4, 0), up), "lean": lerpf(0.55, -0.12, up), "head": Vector2(2, -2), "ff": Vector2(46, 0), "fb": Vector2(-42, 0),
		"gf": Vector2(118, -156).lerp(Vector2(38, -322), up), "gb": Vector2(98, -146).lerp(Vector2(18, -306), up)}, true)
	var f: Dictionary = Figure.build(at, SCALE, 1, p, look, false)
	var along: float = lerpf(0.25, -2.2, up)
	_axe(f.points.front - Vector2.from_angle(along) * 40, f.points.front + Vector2.from_angle(along) * 96)
	Figure.paint(fg, f, colors)
	if split <= 0.0:
		_log(stump + Vector2(0, -98), 0.0, 1.0)
		return
	var fall: float = split * split * 170.0
	_log(stump + Vector2(-12 - split * 60, -98 - split * 70 + fall), -split * 2.6, 0.5)
	_log(stump + Vector2(14 + split * 130, -98 - split * 90 + fall), split * 3.0, 0.5)
	if split < 0.35:
		var blast: Vector2 = stump + Vector2(-4, -74)
		Press.flat(fg, Press.star(blast, 9, 46 + split * 60, 0.45, 0.2, 0.6), colors.ink)
		Press.flat(fg, Press.star(blast, 9, 38 + split * 60, 0.42, 0.2, 0.6), colors.paper)
	for i in 7:
		var d: Vector2 = Vector2.from_angle(-0.4 - i * 0.36) * (50 + 130 * split * (0.5 + Press.noise(i)))
		var c: Vector2 = stump + Vector2(0, -74 + fall * 0.7) + d
		Press.flat(fg, Transform2D(i + split * 7, c) * PackedVector2Array([Vector2(-7, 0), Vector2(0, -3), Vector2(8, 1), Vector2(0, 4)]), colors.paper if i % 2 else colors.ink)


func _log(at: Vector2, angle: float, half: float) -> void:
	var f: Transform2D = Transform2D(angle, at)
	form(f * Press.box(-24 * half, -40, 48 * half, 80), colors.main, 0.6)
	form(f * Press.ellipse(Vector2(0, -40), 24 * half, 7, 0, 20), colors.paper, 0.2)


func _axe(grip: Vector2, head: Vector2) -> void:
	var along: Vector2 = (head - grip).normalized()
	var n: Vector2 = along.orthogonal()
	form([grip + n * 5, head + n * 4, head - n * 4, grip - n * 5], colors.second, 0.4)
	var b: Vector2 = -n
	form(Press.smooth([head - along * 13 - b * 10, head + along * 11 - b * 10, head + along * 11 + b * 8, head + along * 25 + b * 44, head + along * 2 + b * 49, head - along * 25 + b * 42, head - along * 13 + b * 8], 3), colors.paper, 0.55)
