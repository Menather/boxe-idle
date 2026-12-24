class_name SpeedScene
extends TrainingScene


func _init(view: TrainingView, actors_layer: CanvasItem) -> void:
	super(view, actors_layer)
	places = [0.4, 0.5, 0.36, 0.4, 0.4, 0.42]


func backdrop(tier: int) -> void:
	match tier:
		1:
			outdoor()
			return
		2:
			_yard()
			ground()
		3:
			_stadium()
			return
		4:
			arena()
		5:
			_tunnel()
		6:
			station()
	shadow(spot() + Vector2(6, 4), 125, bg)


func actors(tier: int) -> void:
	match tier:
		1: _chickens()
		2: _rope()
		3: _track()
		4: _speed_ball()
		5: _wind()
		6: _treadmill()


# --- Palier 3 : piste d'athlétisme -------------------------------------------

func _stadium() -> void:
	outdoor()
	# Tribune et public clairsemé, toit porté par des poteaux.
	Press.flat(bg, [Vector2(-10, g), Vector2(-10, g - 190), Vector2(size.x + 10, g - 128), Vector2(size.x + 10, g)], colors.ink)
	for row in 4:
		for i in 26:
			var x: float = i * 29 + (row % 2) * 14
			var y: float = g - 164 + row * 32 + x * 0.075
			if Press.noise(row * 50 + i) > 0.35:
				var shirt: Color = [colors.main, colors.second, colors.paper][(i * 7 + row) % 3]
				Press.fill(bg, Press.smooth([Vector2(x - 11, y + 22), Vector2(x - 9, y + 8), Vector2(x + 9, y + 8), Vector2(x + 11, y + 22)], 3), shirt)
				bg.draw_circle(Vector2(x, y), 7, colors.paper, true, -1.0, true)
	for i in 7:
		var x: float = 40 + i * 116
		var y: float = g - 180 + x * 0.085
		bg.draw_line(Vector2(x, y), Vector2(x, y - 74), colors.ink, 5, true)
		Press.flat(bg, [Vector2(x, y - 74), Vector2(x + 44, y - 62), Vector2(x, y - 48)], colors.paper if i % 2 else colors.main)


func _track() -> void:
	var speed: float = clock * 520.0
	fg.draw_rect(Rect2(0, g - 34, size.x, size.y), colors.main)
	fg.draw_rect(Rect2(0, g - 38, size.x, 6), colors.ink)
	for i in 4:
		var y: float = g - 14 + i * i * 9 + i * 12
		fg.draw_rect(Rect2(0, y, size.x, 3 + i), colors.paper)
	for i in 5:
		var x: float = fposmod(i * 260.0 - speed, size.x + 420) - 200
		Press.fill(fg, [Vector2(x, g - 14), Vector2(x + 8, g - 14), Vector2(x - 46, g + 100), Vector2(x - 62, g + 100)], colors.paper)
	var at: Vector2 = spot()
	shadow(at + Vector2(6, 4), 115)
	if tempo <= 0.0:
		draw_idle()
		hen(at + Vector2(210, 2), 1.1, -1.0)
		return
	person(at, run_pose(clock * 12.0, 0.42, 1.15))
	# La poule championne, dossard compris : elle a gardé la corde.
	var lead: Vector2 = at + Vector2(262 + sin(clock * 1.3) * 34, 4)
	shadow(lead, 54)
	hen(lead, 1.25, 1.0, 0.0, clock * 19.0)
	var hop: float = absf(sin(clock * 19.0)) * 9.0
	var bib: Transform2D = Transform2D(0.12, lead + Vector2(-2, -50 - hop) * 1.25)
	form(bib * Press.box(-20, -15, 36, 30), colors.paper, 0.3)
	fg.draw_set_transform_matrix(bib)
	words(fg, Vector2(-2, 0), "1", 30, colors.main)
	fg.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 5:
		var x: float = fposmod(i * 173.0 - speed * 1.4, size.x + 200) - 100
		fg.draw_line(Vector2(x, g - 250 + i * 47), Vector2(x + 70, g - 250 + i * 47), colors.paper, 4, true)


# --- Palier 4 : poire de vitesse électronique --------------------------------

func _speed_ball() -> void:
	var at: Vector2 = spot()
	var hook: Vector2 = at + Vector2(118, -392)
	# Potence, plateau et compteur.
	form(Press.box(size.x * 0.86, hook.y - 60, 34, g + 24 - hook.y + 60), colors.ink, 0.8)
	form(Press.box(hook.x - 74, hook.y - 22, size.x * 0.86 - hook.x + 90, 22), colors.paper, 0.7)
	form(Press.box(size.x * 0.86 - 24, g + 6, 84, 20), colors.ink, 0.7)
	var beat: float = clock * 5.2
	form(Press.box(size.x * 0.68, hook.y + 170, 128, 74), colors.ink, 0.8)
	words(fg, Vector2(size.x * 0.68 + 64, hook.y + 208), "%04d" % (int(beat) % 1000) if tempo > 0.0 else Lang.t("Pfff"), 48, colors.main, 112)
	var swing: float = sin(beat * TAU) * 0.95 if tempo > 0.0 else 0.0
	var f: Transform2D = Transform2D(-swing, hook)
	fg.draw_line(hook, f * Vector2(0, 30), colors.ink, 9, true)
	form(f * Press.smooth([Vector2(-6, 22), Vector2(6, 22), Vector2(17, 52), Vector2(29, 84), Vector2(20, 112), Vector2(0, 121), Vector2(-20, 112), Vector2(-29, 84), Vector2(-17, 52)]), colors.main, 0.8)
	Press.fill(fg, f * Press.ellipse(Vector2(10, 78), 5, 14, 0.2), colors.paper)
	if tempo <= 0.0:
		draw_idle()
		return
	var a: float = beat * PI
	var p: Dictionary = pose({"hip": Vector2(4, 4 + sin(a) * 3), "lean": 0.08, "head": Vector2(-4, 4), "ff": Vector2(40, 0), "fb": Vector2(-40, 0),
		"gf": Vector2(70, -256) + Vector2.from_angle(a) * 22, "gb": Vector2(62, -250) + Vector2.from_angle(a + PI) * 22}, "")
	person(at, p, SCALE, 1.0, {}, true)
	burst(f * Vector2(-24, 88), fmod(beat, 1.0) * 3.0, 20)


# --- Palier 5 : soufflerie à capteurs ----------------------------------------

func _tunnel() -> void:
	bg.draw_rect(Rect2(Vector2.ZERO, size), colors.second)
	var c: Vector2 = Vector2(size.x * 0.46, g - 190)
	for i in 6:
		var r: float = 560 - i * 78
		var ring: PackedVector2Array = Press.ellipse(c, r, r * 0.74, 0, 60)
		Press.fill(bg, ring, colors.paper if i % 2 else colors.second)
		if i % 2 == 0:
			Press.fill(bg, ring, Press.dots(colors.ink, 0.12 + i * 0.05))
		Press.outline(bg, ring, colors.ink, 3.5)
	for i in 12:
		var d: Vector2 = Vector2.from_angle(TAU * i / 12.0 + 0.1) * Vector2(1, 0.74)
		bg.draw_line(c + d * 170, c + d * 640, colors.ink, 3, true)
	Press.fill(bg, Press.ellipse(c, 168, 156, 0, 50), colors.main)
	Press.fill(bg, Press.ellipse(c, 150, 140, 0, 50), colors.paper)
	ground()


func _wind() -> void:
	var at: Vector2 = spot()
	var fan: Vector2 = Vector2(size.x * 0.89, g - 176)
	for i in 9:
		var x: float = fposmod(-clock * (640 + i * 40) + i * 190.0, size.x + 260) - 130
		var y: float = 60 + i * 47
		fg.draw_line(Vector2(x, y), Vector2(x + 90 + i * 8, y), colors.ink, 3.5, true)
	# Le ventilateur, vu de trois quarts.
	form(Press.box(fan.x - 24, fan.y + 150, 48, g + 24 - fan.y - 150), colors.ink, 0.8)
	form(Press.box(fan.x - 70, g + 8, 150, 18), colors.ink, 0.8)
	form(Press.ellipse(fan, 84, 190, 0, 50), colors.main, 1.0)
	Press.flat(fg, Press.ellipse(fan + Vector2(-8, 0), 68, 168, 0, 50), colors.ink)
	for i in 5:
		var a: float = TAU * i / 5.0 + clock * 9.0
		var tip: Vector2 = Vector2(cos(a) * 62, sin(a) * 158)
		var side: Vector2 = Vector2(cos(a + 0.42) * 56, sin(a + 0.42) * 142)
		Press.fill(fg, [fan + Vector2(-8, 0), fan + Vector2(-8, 0) + tip, fan + Vector2(-8, 0) + side], colors.second)
	form(Press.ellipse(fan + Vector2(-12, 0), 17, 27, 0, 24), colors.paper, 0.5)
	for k in 3:
		Press.outline(fg, Press.ellipse(fan + Vector2(-10, 0), 25 + k * 21, 62 + k * 50, 0, 40), colors.paper, 3)
	if tempo <= 0.0:
		draw_idle()
		gull(at + Vector2(-150, -330), 1.2, 0.6)
		return
	var c: float = clock * 10.0
	var p: Dictionary = run_pose(c, 0.62)
	p.hip.x = 22
	p.head = Vector2(-2, 6)
	var f: Dictionary = person(at, p)
	# Capteurs et leurs fils, couchés par le vent.
	for key: String in ["chest", "elbow_f", "knee_f"]:
		var q: Vector2 = f.points[key]
		cable([q, q + Vector2(-60, 6 + sin(clock * 13.0) * 9), q + Vector2(-130, -8 + sin(clock * 13.0 + 1) * 16), q + Vector2(-210, 4 + sin(clock * 13 + 2) * 20)], 2.0)
		fg.draw_circle(q, 10, colors.ink, true, -1.0, true)
		fg.draw_circle(q, 6.5, colors.main, true, -1.0, true)
	for i in 3:
		var t: float = fposmod(clock * 0.34 + i / 3.0, 1.0)
		gull(Vector2(size.x * (0.86 - t * 1.05), 62 + i * 42 + sin(clock * 3 + i) * 16), 1.25 - i * 0.2, clock * 11.0 + i * 2)
	# Le parapluie de quelqu'un.
	var u: float = fposmod(clock * 0.27, 1.0)
	var o: Transform2D = Transform2D(u * 9.0, Vector2(size.x * (0.84 - u * 1.15), g - 300 + sin(u * 9.0) * 50))
	form(o * Press.smooth([Vector2(-44, 4), Vector2(-30, -26), Vector2(0, -38), Vector2(30, -26), Vector2(44, 4), Vector2(22, -4), Vector2(0, 4), Vector2(-22, -4)], 3), colors.main, 0.5)
	line(o * PackedVector2Array([Vector2(0, 0), Vector2(0, 44), Vector2(6, 52), Vector2(13, 46)]), colors.ink, 5)


# --- Palier 6 : tapis de course piloté par IA --------------------------------

func _treadmill() -> void:
	var deck: float = g - 14
	var at: Vector2 = Vector2(spot().x, deck - 22)
	var left: float = at.x - 190
	var right: float = at.x + 236
	var speed: float = clock * 460.0
	# Pupitre et visage de la machine, qui ne le quitte pas des yeux.
	form([Vector2(right - 40, deck), Vector2(right + 6, deck), Vector2(right + 34, deck - 252), Vector2(right + 8, deck - 252)], colors.paper, 0.8)
	var c: Vector2 = Vector2(right + 6, deck - 306 + sin(clock * 2.0) * 3)
	form(Press.smooth([c + Vector2(-70, -48), c + Vector2(66, -54), c + Vector2(74, 46), c + Vector2(-66, 52)], 4), colors.paper, 1.0)
	Press.flat(fg, Press.smooth([c + Vector2(-56, -36), c + Vector2(52, -41), c + Vector2(58, 35), c + Vector2(-53, 39)], 4), colors.ink)
	var bored: bool = tempo <= 0.0
	var blink: float = 0.15 if fmod(clock, 3.1) > 2.95 or bored else 1.0
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = c + Vector2(-8 + side * 25, -8)
		Press.flat(fg, Press.ellipse(eye, 15, 17 * blink + 1), colors.second)
		if blink == 1.0:
			fg.draw_circle(eye + Vector2(-6, 2 + sin(clock * 12) * 3), 6.5, colors.ink, true, -1.0, true)
		# Sourcil sévère.
		line([eye + Vector2(-side * 16, -14), eye + Vector2(side * 16, -24)], colors.main, 6)
	line([c + Vector2(-24, 24), c + Vector2(-6, 19), c + Vector2(14, 23)], colors.main, 5)
	line([Vector2(right + 2, deck - 236), Vector2(right - 60, deck - 224), Vector2(right - 84, deck - 212)], colors.ink, 14)
	line([Vector2(right + 2, deck - 236), Vector2(right - 60, deck - 224), Vector2(right - 84, deck - 212)], colors.main, 7)
	form(Press.smooth([Vector2(left, deck - 20), Vector2(right, deck - 20), Vector2(right + 26, deck), Vector2(right, deck + 24), Vector2(left, deck + 24), Vector2(left - 26, deck)], 4), colors.ink, 1.0)
	for i in 10:
		var x: float = left + fposmod(i * 43.0 - speed, right - left)
		Press.fill(fg, [Vector2(x, deck - 18), Vector2(x + 16, deck - 18), Vector2(x + 10, deck - 8), Vector2(x - 6, deck - 8)], colors.second)
	form(Press.box(left - 10, deck + 4, right - left + 20, 32), colors.paper, 0.6)
	words(fg, Vector2((left + right) / 2, deck + 20), "MkV", 30, colors.main)
	if tempo <= 0.0:
		person(at, idle_pose())
		return
	var f: Dictionary = person(at, run_pose(clock * 13.0, 0.34, 1.1))
	sweat(f.points.head, 1.8)
	for i in 4:
		var y: float = at.y - 60 - i * 70
		var x: float = at.x - 120 - fposmod(speed * 0.8 + i * 57, 130)
		fg.draw_line(Vector2(x, y), Vector2(x - 54, y), colors.paper, 5, true)


# --- Paliers 1 et 2 ----------------------------------------------------------

## Cour d'école : mur de briques, horloge, fenêtre et marelle.
func _yard() -> void:
	var sun: Vector2 = Vector2(spot().x, g - 270)
	Press.sky(bg, Rect2(Vector2.ZERO, size), sun, 250, colors)
	var wall: float = g - 236
	form([Vector2(-20, g), Vector2(-20, wall), Vector2(size.x + 20, wall), Vector2(size.x + 20, g)], colors.main, 0.8, bg)
	for row in 8:
		var y: float = wall + row * 30
		bg.draw_rect(Rect2(0, y, size.x, 2.5), colors.ink)
		for k in int(size.x / 70.0) + 1:
			var x: float = k * 70 + (35 if row % 2 else 0)
			bg.draw_rect(Rect2(x, y, 2.5, 30), colors.ink)
			if Press.noise(row * 31 + k) > 0.72:
				Press.fill(bg, Press.box(x + 3, y + 3, 67, 27), Press.dots(colors.ink, 0.35))
	bg.draw_circle(sun + Vector2(0, 110), 172, colors.second, true, -1.0, true)
	bg.draw_arc(sun + Vector2(0, 110), 184, 0, TAU, 80, colors.second, 4, true)
	form(Press.box(-20, wall - 16, size.x + 40, 16), colors.ink, 0.6, bg)
	var c: Vector2 = Vector2(size.x * 0.14, wall + 76)
	form(Press.ellipse(c, 48, 48, 0, 40), colors.ink, 0.8, bg)
	Press.flat(bg, Press.ellipse(c, 38, 38, 0, 36), colors.paper)
	for i in 12:
		bg.draw_line(c + Vector2.from_angle(TAU * i / 12) * 30, c + Vector2.from_angle(TAU * i / 12) * 35, colors.ink, 3, true)
	bg.draw_line(c, c + Vector2(0, -25), colors.ink, 5, true)
	bg.draw_line(c, c + Vector2(17, 8), colors.main, 5, true)
	var w: Rect2 = Rect2(size.x * 0.77, wall + 34, 118, 134)
	bg.draw_rect(w, colors.ink)
	for i in 4:
		var pane: Rect2 = Rect2(w.position + Vector2(8 + (i % 2) * 54, 8 + int(i / 2.0) * 61), Vector2(48, 57))
		bg.draw_rect(pane, colors.paper)
		Press.fill(bg, [pane.position, pane.position + Vector2(48, 0), pane.position + Vector2(0, 57)], Press.dots(colors.second, 0.6))
	form(Press.box(w.position.x - 8, w.end.y, w.size.x + 16, 12), colors.paper, 0.5, bg)


func _chickens() -> void:
	var speed: float = clock * 360.0
	# Collines, ferme au loin, clôture et mottes qui défilent.
	var hills: PackedVector2Array = [Vector2(-10, g)]
	for i in 25:
		var x: float = i * size.x / 23.0 - 10
		hills.append(Vector2(x, g - 96 - sin((x + speed * 0.05) * 0.013) * 28 - sin((x + speed * 0.05) * 0.031) * 10))
	hills.append(Vector2(size.x + 30, g))
	Press.fill(fg, hills, colors.ink)
	var far: float = fposmod(-speed * 0.15 + 520, size.x + 420) - 300
	form(Press.box(far, g - 178, 190, 178), colors.main, 0.9)
	form([Vector2(far - 24, g - 172), Vector2(far + 14, g - 236), Vector2(far + 95, g - 268), Vector2(far + 176, g - 236), Vector2(far + 214, g - 172)], colors.ink, 1.0)
	form(Press.box(far + 62, g - 108, 66, 108), colors.paper, 0.5)
	fg.draw_line(Vector2(far + 62, g - 108), Vector2(far + 128, g), colors.ink, 5, true)
	fg.draw_line(Vector2(far + 128, g - 108), Vector2(far + 62, g), colors.ink, 5, true)
	ground(fg)
	var shift: float = fposmod(-speed * 0.5, 96.0)
	for y: float in [82.0, 46.0]:
		form(Press.box(-10, g - y, size.x + 20, 13), colors.paper, 0.4)
	for i in int(size.x / 96.0) + 3:
		var x: float = shift + (i - 1) * 96
		form([Vector2(x, g), Vector2(x, g - 100), Vector2(x + 9, g - 112), Vector2(x + 18, g - 100), Vector2(x + 18, g)], colors.paper, 0.5)
	for i in 10:
		var x: float = fposmod(i * 131.0 - speed, size.x + 80) - 40
		var y: float = g + 18 + (i * 37) % 60
		Press.fill(fg, [Vector2(x, y), Vector2(x + 14, y - 7), Vector2(x + 40, y)], colors.ink)
	var at: Vector2 = spot()
	Press.shadow(fg, at + Vector2(6, 4), 115, colors)
	if tempo <= 0.0:
		draw_idle()
		hen(at + Vector2(140, 4), 1.1, -1.0)
		hen(at + Vector2(262, 0), 0.9, 1.0)
		return
	var c: float = clock * 11.0
	var p: Dictionary = Figure.pose("stand")
	p.merge({"hip": Vector2(6, 6 - absf(sin(c)) * 12), "lean": 0.34, "head": Vector2(4, 0), "ff": stride(c), "fb": stride(c + PI),
		"gf": Vector2(64 - cos(c) * 48, -186 - cos(c) * 28), "gb": Vector2(48 + cos(c) * 48, -186 + cos(c) * 28)}, true)
	Figure.draw(fg, at, SCALE, 1, p, look, colors, false)
	var near: Vector2 = at + Vector2(222 + sin(clock * 1.7) * 30, 6)
	var ahead: Vector2 = at + Vector2(338 + sin(clock * 1.1 + 2.0) * 24, -4)
	Press.shadow(fg, ahead, 46, colors)
	hen(ahead, 0.95, 1.0, 0.0, clock * 19.0 + 1)
	Press.shadow(fg, near, 54, colors)
	hen(near, 1.2, 1.0, 0.0, clock * 17.0)
	for i in 4:
		var age: float = fposmod(clock * 0.8 + i * 0.25, 1.0)
		var o: Vector2 = at + Vector2(230 - age * 380 + i * 20, -90 - sin(age * 3.0) * 90 + i * 16)
		form(Transform2D(age * 7 + i, o) * Press.smooth([Vector2(-13, 0), Vector2(0, -5), Vector2(14, -1), Vector2(0, 5)], 3), colors.paper, 0.2)


func _rope() -> void:
	var at: Vector2 = spot()
	for i in 5:
		fg.draw_rect(Rect2(size.x * 0.68 + i * 44, g + 26, 40, 26), colors.ink, false, 3)
	if tempo <= 0.0:
		var idle: Dictionary = draw_idle()
		_cord([idle.front, idle.front + Vector2(24, 60), at + Vector2(84, -8), at + Vector2(140, -2)])
		return
	var turn: float = clock * 9.0
	# Le saut culmine quand la corde passe sous les pieds.
	var air: float = maxf(0.0, cos(turn)) * 28.0
	var p: Dictionary = Figure.pose("stand")
	var kick: float = 10.0 if int(turn / TAU) % 2 == 0 else -10.0
	p.merge({"hip": Vector2(0, 8 - air), "lean": 0.05, "ff": Vector2(22 + kick, -air), "fb": Vector2(-18 + kick, -air),
		"gf": Vector2(76, -152 - air * 0.6) + Vector2.from_angle(turn) * 7, "gb": Vector2(-66, -152 - air * 0.6) + Vector2.from_angle(turn) * 7}, true)
	var f: Dictionary = Figure.build(at, SCALE, 1, p, look, false)
	var reach: float = (182.0 if cos(turn) > 0.0 else 232.0) * cos(turn) * SCALE
	var points: PackedVector2Array = []
	for i in 25:
		var t: float = i / 24.0
		var bulge: float = pow(sin(t * PI), 0.55)
		points.append(f.points.back.lerp(f.points.front, t) + Vector2((t - 0.5) * 70.0 * bulge, reach * bulge))
	if sin(turn) <= 0.0:
		_cord(points)
	Figure.paint(fg, f, colors)
	if sin(turn) > 0.0:
		_cord(points)


func _cord(points: PackedVector2Array) -> void:
	fg.draw_polyline(points, colors.ink, 11, true)
	fg.draw_polyline(points, colors.paper, 5, true)
