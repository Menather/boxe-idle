class_name DefenseScene
extends TrainingScene


func _init(view: TrainingView, actors_layer: CanvasItem) -> void:
	super(view, actors_layer)
	places = [0.42, 0.42, 0.4, 0.36, 0.38, 0.5]


func backdrop(tier: int) -> void:
	match tier:
		1:
			outdoor()
			suburb()
			ground()
			_basket(size.x - 110, g + 40)
		2: _rooftop()
		3:
			club()
			placard(size.x - 150, 160, Lang.t("Esquive"), 0.04)
		4:
			arena()
			_ropes()
		5:
			lab()
			_stuck_balls()
		6:
			station()
	shadow(spot() + Vector2(6, 4), 125, bg)


func actors(tier: int) -> void:
	match tier:
		1: _laundry()
		2: _elastic_ball()
		3: _double_end()
		4: _sparring()
		5: _launcher()
		6: _drones()


## Esquive : fond de garde vers une pose basse. w de 0 à 1.
func _dodge(w: float, back: bool = false) -> Dictionary:
	var low: Dictionary = Figure.pose("slip")
	if back:
		low.merge({"hip": Vector2(-22, 14), "lean": -0.34, "head": Vector2(-12, 4), "gf": Vector2(34, -204), "gb": Vector2(12, -210)}, true)
	return Figure.blend(Figure.GUARD, low, w)


# --- Palier 1 : le linge qui sèche -------------------------------------------

func _basket(x: float, y: float) -> void:
	shadow(Vector2(x, y), 84, bg)
	deco(Press.smooth([Vector2(x - 56, y - 50), Vector2(x - 30, y - 78), Vector2(x + 6, y - 66), Vector2(x + 34, y - 82), Vector2(x + 58, y - 50)]), colors.paper, 0.6)
	deco([Vector2(x - 66, y - 54), Vector2(x + 66, y - 54), Vector2(x + 50, y), Vector2(x - 50, y)], colors.main, 0.8)
	for i in 5:
		bg.draw_line(Vector2(x - 48 + i * 24, y - 46), Vector2(x - 38 + i * 19, y - 8), colors.ink, 4, true)


func _laundry() -> void:
	var at: Vector2 = spot()
	var top: float = at.y - 408
	var wind: float = 1.0 if tempo > 0.0 else 0.25
	var t: float = Time.get_ticks_msec() * 0.001 if tempo <= 0.0 else clock
	# Poteaux et fils.
	for x: float in [24.0, size.x - 44]:
		form(Press.box(x, top - 26, 16, g + 20 - top + 26), colors.ink, 0.7)
		form(Press.box(x - 26, top - 18, 68, 11), colors.ink, 0.5)
	line([Vector2(30, top + 26), Vector2(size.x * 0.5, top + 44), Vector2(size.x - 36, top + 26)], colors.ink, 4)
	# Au fond : chaussettes, caleçon à pois, maillot.
	for i in 3:
		_sock(Vector2(76 + i * 40, top + 30 + i * 3), sin(t * 4.0 + i) * 0.28 * wind, colors.main if i % 2 else colors.paper)
	_drawers(Vector2(size.x - 150, top + 33), sin(t * 3.2) * 0.12 * wind)
	var gust: float = sin(clock * 2.3)
	var dodge: float = smoothstep(0.1, 0.8, gust) if tempo > 0.0 else 0.0
	var p: Dictionary = _dodge(dodge) if tempo > 0.0 else idle_pose()
	var f: Dictionary = person(at, p)
	line([Vector2(30, top - 6), Vector2(size.x * 0.5, top + 12), Vector2(size.x - 36, top - 6)], colors.ink, 5)
	# Le grand drap claque vers sa tête, puis repart.
	_sheet(Vector2(at.x + 108, top + 8), 168, 230, gust * wind)
	if dodge > 0.6:
		for i in 3:
			line([f.points.head + Vector2(30 + i * 14, -74 + i * 16), f.points.head + Vector2(74 + i * 14, -84 + i * 18)], colors.ink, 4)


func _sheet(at: Vector2, w: float, h: float, gust: float) -> void:
	var left: PackedVector2Array = []
	var right: PackedVector2Array = []
	for i in 9:
		var u: float = i / 8.0
		var push: float = -gust * u * u * 128.0 + sin(clock * 8.0 - u * 5.0) * 9.0 * u
		var rise: float = maxf(0.0, gust) * u * u * 86.0
		left.append(at + Vector2(push, u * h - rise))
		right.append(at + Vector2(w + push * 0.72, u * h - rise * 0.7))
	var hem: PackedVector2Array = []
	for i in range(1, 8):
		var u: float = i / 8.0
		hem.append(left[8].lerp(right[8], u) + Vector2(0, sin(u * 12.0 + clock * 6.0) * 8))
	var poly: PackedVector2Array = left + hem
	right.reverse()
	poly.append_array(right)
	form(poly, colors.paper, 1.0)
	right.reverse()
	for k in 2:
		var fold: PackedVector2Array = []
		for i in range(1, 8):
			fold.append(left[i].lerp(right[i], 0.36 + k * 0.3))
		line(fold, colors.ink, 3.5)
	for x: float in [10.0, w * 0.5, w - 10]:
		form(Press.box(at.x + x - 5, at.y - 14, 10, 26), colors.main, 0.3)
	Press.flat(fg, Press.box(at.x + 8, at.y + 26, 34, 26), colors.main)


func _sock(at: Vector2, turn: float, color: Color) -> void:
	var f: Transform2D = Transform2D(turn, at)
	form(f * Press.smooth([Vector2(-11, 0), Vector2(11, 0), Vector2(11, 42), Vector2(30, 56), Vector2(26, 70), Vector2(4, 68), Vector2(-11, 54)], 4), color, 0.5)
	Press.flat(fg, f * Press.box(-11, 7, 22, 7), colors.ink)


func _drawers(at: Vector2, turn: float) -> void:
	var f: Transform2D = Transform2D(turn, at)
	form(f * PackedVector2Array([Vector2(-46, 0), Vector2(46, 0), Vector2(56, 76), Vector2(8, 80), Vector2(0, 44), Vector2(-8, 80), Vector2(-56, 76)]), colors.paper, 0.6)
	for i in 8:
		Press.flat(fg, f * Press.ellipse(Vector2(-36 + (i % 4) * 24, 20 + (i / 4) * 34 + (i % 2) * 5), 5.5, 5.5), colors.main)
	Press.flat(fg, f * Press.box(-46, 0, 92, 8), colors.ink)


# --- Palier 2 : la balle à élastique -----------------------------------------

func _rooftop() -> void:
	outdoor()
	# Toits voisins, château d'eau et antennes.
	for i in 9:
		var x: float = i * 92 - 30
		var tall: float = 46 + Press.noise(i + 7) * 120
		if absf(x + 40 - spot().x) < 120:
			tall *= 0.5
		Press.flat(bg, Press.box(x, g - tall, 84, tall), colors.ink)
		for k in int(tall / 30.0):
			for c in 3:
				if Press.noise(i * 20 + k * 3 + c) > 0.45:
					bg.draw_rect(Rect2(x + 12 + c * 23, g - tall + 12 + k * 30, 13, 15), colors.second)
		if i % 2:
			bg.draw_line(Vector2(x + 30, g - tall), Vector2(x + 30, g - tall - 64), colors.ink, 4, true)
			for k in 3:
				bg.draw_line(Vector2(x + 12 + k * 4, g - tall - 60 + k * 13), Vector2(x + 48 - k * 4, g - tall - 60 + k * 13), colors.ink, 3.5, true)
	var w: Vector2 = Vector2(size.x * 0.84, g)
	for dx: float in [-52.0, 0.0, 52.0]:
		bg.draw_line(w + Vector2(dx, 0), w + Vector2(dx * 0.8, -150), colors.ink, 9, true)
	bg.draw_line(w + Vector2(-50, -20), w + Vector2(44, -140), colors.ink, 5, true)
	bg.draw_line(w + Vector2(50, -20), w + Vector2(-44, -140), colors.ink, 5, true)
	deco(Press.box(w.x - 66, w.y - 290, 132, 144), colors.main, 0.9)
	for i in 5:
		bg.draw_line(w + Vector2(-44 + i * 24, -286), w + Vector2(-44 + i * 24, -150), colors.ink, 2.5, true)
	deco([w + Vector2(-78, -286), w + Vector2(0, -348), w + Vector2(78, -286)], colors.ink, 0.9)
	deco(Press.box(-10, g - 44, size.x + 20, 44), colors.main, 0.7)
	deco(Press.box(-10, g - 54, size.x + 20, 14), colors.paper, 0.5)
	ground()


func _elastic_ball() -> void:
	var at: Vector2 = spot()
	var beat: float = clock * 1.5
	var out: float = absf(sin(beat * PI)) if tempo > 0.0 else 0.0
	var hit: int = int(beat) % 4
	var near: float = pow(1.0 - out, 2.0)
	var p: Dictionary = Figure.blend(Figure.GUARD, Figure.pose("jab") if hit != 2 else Figure.pose("slip"), near)
	if tempo <= 0.0:
		p = idle_pose()
	var f: Dictionary = person(at, p, SCALE, 1.0, {}, tempo > 0.0)
	var h: Vector2 = f.points.head
	# Bandeau d'où part l'élastique.
	form(Press.smooth([h + Vector2(-34, -10), h + Vector2(-32, -22), h + Vector2(0, -30), h + Vector2(29, -27), h + Vector2(30, -15), h + Vector2(0, -17)], 3), colors.main, 0.3)
	var from: Vector2 = h + Vector2(28, -21)
	var ball: Vector2 = from + Vector2(38, 118)
	if tempo > 0.0:
		ball = Vector2(lerpf(at.x + 186, at.x + 350, out), at.y - 278 + sin(beat * PI * 0.5) * 36 - out * 30)
		if hit == 2:
			ball = Vector2(lerpf(h.x - 40, at.x + 350, out), at.y - 366 + out * 60)
	var sag: Vector2 = Vector2(0, (1.0 - out) * 46)
	var band: PackedVector2Array = []
	for i in 13:
		var t: float = i / 12.0
		band.append(from.lerp(ball, t) + sag * sin(t * PI) + Vector2(0, sin(t * 26.0 + clock * 30.0) * 4 * (1.0 - out)))
	line(band, colors.ink, 5)
	for i in 3:
		var trail: float = 0.0 if tempo <= 0.0 else cos(beat * PI) * signf(sin(beat * PI)) * (i + 1) * 17
		if i > 0:
			Press.outline(fg, Press.ellipse(ball - Vector2(trail, 0), 19 - i * 4, 19 - i * 4), colors.ink, 2.5)
	form(Press.ellipse(ball, 21, 21), colors.paper, 0.6)
	fg.draw_arc(ball + Vector2(-19, 0), 17, -0.9, 0.9, 12, colors.main, 4, true)
	if hit != 2 and tempo > 0.0:
		burst(ball - Vector2(16, 0), fmod(beat, 1.0) * 5.0, 28)


# --- Palier 3 : le sac à double attache --------------------------------------

func _double_end() -> void:
	var at: Vector2 = spot()
	var phase: float = fmod(clock * 0.9, 1.0)
	var foot: Vector2 = Vector2(at.x + 208, g + 34)
	var hook: Vector2 = Vector2(foot.x, -10)
	# Frappe, le sac part, revient plus vite que prévu, et on esquive.
	var struck: float = clampf(phase / 0.16, 0.0, 1.0) * (1.0 - smoothstep(0.16, 0.34, phase))
	var swing: float = 0.0
	if tempo > 0.0 and phase > 0.14:
		var t: float = (phase - 0.14) / 0.86
		swing = sin(t * TAU * 1.5) * 118.0 * (1.0 - t * 0.55)
	var duck: float = clampf(-swing / 70.0, 0.0, 1.0)
	var p: Dictionary = Figure.blend(Figure.blend(Figure.GUARD, Figure.pose("cross"), struck), Figure.pose("slip"), duck * (1.0 - struck))
	form(Press.ellipse(foot, 40, 12), colors.ink, 0.5)
	var bag: Vector2 = Vector2(foot.x + swing, at.y - 272 + absf(swing) * 0.12)
	person(at, p if tempo > 0.0 else idle_pose(), SCALE, 1.0, {}, tempo > 0.0)
	cable([hook, bag + Vector2(-swing * 0.05, -44)], 5)
	cable([bag + Vector2(0, 44), foot], 5)
	form(Transform2D(swing * 0.004, bag) * Press.smooth([Vector2(-13, -50), Vector2(13, -50), Vector2(39, -20), Vector2(42, 12), Vector2(22, 46), Vector2(-22, 46), Vector2(-42, 12), Vector2(-39, -20)]), colors.paper, 0.9)
	# Il a mauvais caractère : un pansement et deux yeux.
	for side: float in [-1.0, 1.0]:
		line([bag + Vector2(-8 + side * 14 - 8, -10 - side * 3), bag + Vector2(-8 + side * 14 + 8, -10 + side * 3)], colors.ink, 6)
	line([bag + Vector2(-18, 18), bag + Vector2(-6, 12), bag + Vector2(6, 18)], colors.ink, 5)
	if tempo > 0.0:
		burst(bag + Vector2(-34, 4), (phase - 0.12) * 5.0, 38)


# --- Palier 4 : les sparring-partners ----------------------------------------

func _ropes() -> void:
	for x: float in [38.0, size.x - 58]:
		deco(Press.box(x, g - 210, 22, 214), colors.ink, 0.8)
		deco(Press.box(x - 6, g - 200, 34, 60), colors.main, 0.6)
	for i in 3:
		var y: float = g - 60 - i * 62
		bg.draw_line(Vector2(0, y), Vector2(size.x, y), colors.ink, 11, true)
		bg.draw_line(Vector2(0, y - 1), Vector2(size.x, y - 1), colors.paper if i % 2 else colors.main, 5, true)


func _headgear(f: Dictionary) -> void:
	var h: Vector2 = f.points.head
	var d: float = f.facing
	var ring: PackedVector2Array = []
	for q: Vector2 in [Vector2(8, 40), Vector2(-18, 38), Vector2(-36, 18), Vector2(-36, -10), Vector2(-24, -30), Vector2(-8, -30), Vector2(6, -34), Vector2(10, -20), Vector2(4, -4), Vector2(6, 12), Vector2(29, 14), Vector2(30, 26)]:
		ring.append(h + Vector2(q.x * d, -q.y) * f.size)
	form(Press.smooth(ring, 3), colors.main, 0.6)
	fg.draw_circle(h + Vector2(-14 * d, 0) * f.size, 6 * f.size, colors.ink, true, -1.0, true)


func _sparring() -> void:
	var at: Vector2 = spot()
	var names: Array[String] = ["jab", "cross", "jab", "hook"]
	var beat: float = clock * 1.15 if tempo > 0.0 else 0.0
	var i: int = int(beat)
	var w: float = pow(maxf(0.0, sin(fmod(beat, 1.0) * PI)), 1.4)
	var step: float = sin(clock * 1.2) * 14 if tempo > 0.0 else 0.0
	var answer: Dictionary = [_dodge(w), _dodge(w, true), Figure.blend(Figure.GUARD, Figure.pose("block"), w), _dodge(w)][i % 4]
	var foe_at: Vector2 = at + Vector2(264 + step, 0)
	shadow(foe_at, 120)
	var mate: Dictionary = {"hair": 0, "face": 3 if i % 8 < 4 else 2, "shorts": 2, "color": 1, "skin": 1}
	var sparring: Dictionary = person(foe_at, Figure.blend(Figure.GUARD, Figure.pose(names[i % 4]), w) if tempo > 0.0 else Figure.pose("tired"), SCALE, -1.0, mate, true)
	_headgear(sparring)
	var f: Dictionary = person(at + Vector2(step * 0.6, 0), answer if tempo > 0.0 else idle_pose(), SCALE, 1.0, {}, true)
	if i % 4 == 2 and tempo > 0.0:
		burst(f.points.front + Vector2(20, -8), (fmod(beat, 1.0) - 0.4) * 4.0, 30)
	elif w > 0.7:
		for k in 3:
			line([sparring.points.front + Vector2(34, -14 + k * 14), sparring.points.front + Vector2(86, -16 + k * 16)], colors.paper, 5)


# --- Palier 5 : le lanceur de balles -----------------------------------------

## Impacts des balles esquivées, encore plantées dans le mur.
func _stuck_balls() -> void:
	for i in 9:
		var c: Vector2 = Vector2(18 + Press.noise(i + 4) * 78, g - 420 + i * 40)
		bg.draw_arc(c, 24, 0, TAU, 24, colors.ink, 3, true)
		for k in 5:
			var d: Vector2 = Vector2.from_angle(TAU * k / 5.0 + i)
			bg.draw_line(c + d * 18, c + d * (28 + Press.noise(i * 5 + k) * 12), colors.ink, 3, true)
		deco(Press.ellipse(c, 15, 15), colors.paper, 0.5)


func _launcher() -> void:
	var at: Vector2 = spot()
	var beat: float = clock * 1.25
	var i: int = int(beat)
	var t: float = fmod(beat, 1.0)
	var moving: bool = tempo > 0.0
	var mouth: Vector2 = Vector2(size.x * 0.8, at.y - 318)
	# Balle haute, on plonge ; balle basse, on se retire.
	var low: bool = i % 3 == 2
	var pass_at: float = 0.55
	var w: float = exp(-pow((t - pass_at) / 0.2, 2.0)) if moving else 0.0
	var p: Dictionary = _dodge(w, low)
	person(at, p if moving else idle_pose())
	# Le robot : œil unique, chenilles, tromblon.
	var kick: float = exp(-t * 9.0) * 12 if moving else 0.0
	var base: Vector2 = Vector2(size.x * 0.87 + kick, g + 26)
	shadow(base, 110)
	form(Press.smooth([base + Vector2(-78, -8), base + Vector2(-72, -46), base + Vector2(66, -46), base + Vector2(78, -8), base + Vector2(60, 0), base + Vector2(-60, 0)], 4), colors.ink, 0.9)
	for k in 4:
		fg.draw_circle(base + Vector2(-48 + k * 32, -22), 10, colors.paper, true, -1.0, true)
	form(Press.smooth([base + Vector2(-56, -46), base + Vector2(-64, -190), base + Vector2(-40, -236), base + Vector2(46, -236), base + Vector2(64, -190), base + Vector2(56, -46)], 4), colors.paper, 1.0)
	var aim: float = 0.16 if low else -0.02
	var gun: Transform2D = Transform2D(-aim, Vector2(base.x - 20, mouth.y + 50))
	form(gun * PackedVector2Array([Vector2(20, -24), Vector2(-54, -22), Vector2(-86, -38), Vector2(-86, 38), Vector2(-54, 22), Vector2(20, 24)]), colors.main, 0.9)
	Press.flat(fg, gun * Press.ellipse(Vector2(-87, 0), 9, 34), colors.ink)
	form(Press.smooth([base + Vector2(-44, -286), base + Vector2(-30, -350), base + Vector2(36, -350), base + Vector2(50, -286)], 4), colors.paper, 0.8)
	Press.flat(fg, Press.box(base.x - 36, base.y - 330, 74, 24), colors.ink)
	fg.draw_circle(base + Vector2(-18 + sin(clock * 2.0) * 10, -318), 9, colors.main, true, -1.0, true)
	form([base + Vector2(-48, -350), base + Vector2(56, -350), base + Vector2(82, -412), base + Vector2(-74, -412)], colors.second, 0.8)
	for k in 5:
		form(Press.ellipse(base + Vector2(-54 + k * 28, -416 - (k % 2) * 8 + sin(clock * 20 + k) * (2 if moving else 0)), 15, 15), colors.paper, 0.4)
	if not moving:
		return
	for k in 2:
		var age: float = t + k
		var u: float = age / pass_at
		var down: bool = (i - k) % 3 == 2
		var ball: Vector2 = Vector2(lerpf(base.x - 110, at.x + 20, u), lerpf(mouth.y + 50, at.y - (212 if down else 338), u))
		if ball.x < -40:
			continue
		for m in 3:
			line([ball + Vector2(24, -10 + m * 10), ball + Vector2(78 - absf(m - 1) * 20, -10 + m * 10)], colors.ink, 4)
		form(Press.ellipse(ball, 17, 17), colors.paper, 0.6)
	burst(gun * Vector2(-104, 0), t * 5.0, 30)


# --- Palier 6 : l'essaim de drones gantés ------------------------------------

func _drones() -> void:
	var at: Vector2 = spot()
	var moving: bool = tempo > 0.0
	var beat: float = clock * 1.3
	var turn: int = int(beat) % 5
	var t: float = fmod(beat, 1.0)
	var w: float = pow(maxf(0.0, sin(t * PI)), 1.5) if moving else 0.0
	var target: Vector2 = at + Vector2(24, -330)
	var homes: Array[Vector2] = [Vector2(236, -350), Vector2(-240, -366), Vector2(250, -196), Vector2(-236, -210), Vector2(150, -444)]
	var p: Dictionary = [_dodge(w), _dodge(w, true), Figure.blend(Figure.GUARD, Figure.pose("block"), w), _dodge(w), _dodge(w)][turn]
	# Les drones du fond passent derrière lui.
	for i in 5:
		if homes[i].x < 0:
			_drone(at + homes[i], target, w if i == turn else 0.0, i)
	var f: Dictionary = person(at, p if moving else idle_pose(), SCALE, 1.0, {}, moving)
	for i in 5:
		if homes[i].x > 0:
			_drone(at + homes[i], target if i != 2 else f.points.front + Vector2(40, 0), w if i == turn else 0.0, i)
	if moving and turn == 2:
		burst(f.points.front + Vector2(24, 0), (t - 0.4) * 4.0, 32)


func _drone(home: Vector2, target: Vector2, attack: float, i: int) -> void:
	var c: Vector2 = home + Vector2(sin(clock * 1.7 + i * 2) * 16, cos(clock * 2.3 + i) * 12)
	var side: float = signf(target.x - c.x)
	c = c.lerp(target + Vector2(-side * 150, -30), attack * 0.45)
	# Bras à ressort et gant.
	var rest: Vector2 = c + Vector2(side * 30, 44)
	var fist: Vector2 = rest.lerp(target + Vector2(-side * 30, 0), attack)
	var spring: PackedVector2Array = []
	var along: Vector2 = fist - c
	for k in 10:
		spring.append(c + along * (k / 9.0) + along.normalized().orthogonal() * (8.0 if k % 2 else -8.0) * (0.0 if k in [0, 9] else 1.0))
	line(spring, colors.ink, 8)
	line(spring, colors.paper, 3)
	glove(fist, along.angle(), 0.82)
	for x: float in [-46.0, 46.0]:
		line([c, c + Vector2(x, -14)], colors.ink, 8)
		var blade: float = absf(cos(clock * 30.0 + i + x)) * 26 + 8
		Press.flat(fg, Press.ellipse(c + Vector2(x, -24), blade, 5), colors.paper)
		Press.outline(fg, Press.ellipse(c + Vector2(x, -24), blade, 5), colors.ink, 3)
	form(Press.smooth([c + Vector2(-32, 0), c + Vector2(-20, -19), c + Vector2(20, -19), c + Vector2(32, 0), c + Vector2(20, 17), c + Vector2(-20, 17)], 4), colors.second, 0.7)
	fg.draw_circle(c + Vector2(side * 9, 0), 10, colors.ink, true, -1.0, true)
	fg.draw_circle(c + Vector2(side * 11, 0), 5, colors.main, true, -1.0, true)
