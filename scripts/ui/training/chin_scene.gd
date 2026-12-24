class_name ChinScene
extends TrainingScene


func _init(view: TrainingView, actors_layer: CanvasItem) -> void:
	super(view, actors_layer)
	places = [0.42, 0.4, 0.5, 0.36, 0.5, 0.36]


func backdrop(tier: int) -> void:
	match tier:
		1: _garden()
		2: _courtyard()
		3:
			club()
			placard(36, 150, Lang.t("Bois"))
			placard(size.x - 150, 158, Lang.t("Tiens bon"), 0.04)
			shadow(Vector2(size.x * 0.5, g + 30), 260, bg)
			return
		4: arena()
		5: lab()
		6: station()
	shadow(spot() + Vector2(6, 4), 125, bg)


func actors(tier: int) -> void:
	match tier:
		1: _little_brother()
		2: _medicine_ball()
		3: _plank()
		4: _masseur()
		5: _vest()
		6: _force_field()


## Pose de celui qui reçoit : mains sur les hanches, le ventre offert. hit de 0 à 1.
func _taking(hit: float, hands: String = "hips") -> Dictionary:
	var p: Dictionary = pose({"hip": Vector2(-hit * 12, 4 + hit * 5), "lean": hit * 0.16 - 0.03, "head": Vector2(hit * 6, hit * 5), "ff": Vector2(40, 0), "fb": Vector2(-40, 0),
		"gf": Vector2(40, -158), "gb": Vector2(-34, -158)})
	if hands == "head":
		p.gf = Vector2(86, -306)
		p.gb = Vector2(-52, -328)
	return p


# --- Palier 1 : le petit frère énervé ----------------------------------------

func _garden() -> void:
	outdoor()
	suburb()
	for i in 14:
		var x: float = i * 54 - 10
		deco([Vector2(x, g), Vector2(x, g - 92), Vector2(x + 21, g - 112), Vector2(x + 42, g - 92), Vector2(x + 42, g)], colors.paper, 0.5)
	bg.draw_rect(Rect2(0, g - 74, size.x, 9), colors.ink)
	bg.draw_rect(Rect2(0, g - 30, size.x, 9), colors.ink)
	ground()
	# Ballon, cartable et tricycle abandonnés.
	shadow(Vector2(82, g + 34), 60, bg)
	deco(Press.smooth([Vector2(38, g + 34), Vector2(34, g - 20), Vector2(56, g - 38), Vector2(108, g - 38), Vector2(130, g - 20), Vector2(126, g + 34)], 4), colors.main, 0.8)
	deco(Press.box(44, g - 6, 76, 20), colors.second, 0.4)
	for x: float in [58.0, 98.0]:
		deco(Press.box(x, g - 14, 11, 22), colors.paper, 0.3)
	deco(Press.ellipse(Vector2(size.x - 70, g + 26), 27, 27), colors.paper, 0.8)
	bg.draw_arc(Vector2(size.x - 70, g + 26), 14, 0, TAU, 5, colors.ink, 5, true)


func _little_brother() -> void:
	var at: Vector2 = spot()
	var beat: float = clock * 3.4
	var i: int = int(beat)
	var t: float = fmod(beat, 1.0)
	var moving: bool = tempo > 0.0
	var w: float = pow(maxf(0.0, sin(t * PI)), 0.7) if moving else 0.0
	# Tous les six coups, il prend son élan et vise mieux.
	var big: bool = i % 6 == 5
	var p: Dictionary = _taking(w * (1.0 if big else 0.25)) if moving else idle_pose()
	if not big and i % 12 < 5 and moving:
		# Bâillement poli.
		p.gf = Vector2(36, -268 + sin(clock * 10) * 4)
		p.head = Vector2(-4, -4)
	var f: Dictionary = person(at, p)
	var there: Vector2 = at + Vector2(146 + (1.0 - w) * (22 if big else 4), 6)
	shadow(there, 64)
	var fists: Array[Vector2] = [Vector2(118, -262), Vector2(52, -226)]
	var kid: Dictionary = pose({"hip": Vector2(0, 4), "lean": 0.24, "head": Vector2(2, 2), "ff": Vector2(48, 0), "fb": Vector2(-46, 0),
		"gf": fists[1].lerp(fists[0], w if i % 2 == 0 or big else 0.0), "gb": fists[1].lerp(fists[0], w if i % 2 and not big else 0.0)})
	if not moving:
		kid = Figure.pose("tired")
	person(there, kid, 0.68, -1.0, {"hair": 3, "face": 0, "shorts": 3, "color": 1, "skin": 0}, true)
	if moving:
		burst(at + Vector2(44, -210), (t - 0.3) * 3.0, 40 if big else 15)
	if big and w > 0.3:
		for k in 3:
			var d: Vector2 = Vector2.from_angle(-2.3 + k * 0.5)
			line([f.points.head + d * 48, f.points.head + d * 72], colors.ink, 6)


# --- Palier 2 : le médecine-ball ---------------------------------------------

func _courtyard() -> void:
	outdoor(240)
	# Immeuble de tata Odile, à droite, avec son balcon.
	var x: float = size.x * 0.66
	deco(Press.box(x, -20, size.x - x + 40, g + 20), colors.main, 1.0)
	for row in 14:
		bg.draw_rect(Rect2(x + (row % 2) * 30, 20 + row * 36, 44, 4), colors.ink)
		bg.draw_rect(Rect2(x + 120 + (row % 3) * 26, 34 + row * 36, 40, 4), colors.ink)
	bg.draw_rect(Rect2(x + 54, 40, 122, 208), colors.ink)
	bg.draw_rect(Rect2(x + 64, 50, 102, 198), colors.second)
	deco(Press.box(x + 48, 322, 74, g - 322), colors.ink, 0.8)
	var pane: Rect2 = Rect2(x + 152, 332, 66, 84)
	bg.draw_rect(pane.grow(7), colors.ink)
	bg.draw_rect(pane, colors.paper)
	bg.draw_rect(Rect2(pane.get_center().x - 2, pane.position.y, 5, pane.size.y), colors.ink)
	# Fil à linge et poubelles à gauche.
	for i in 5:
		Press.flat(bg, Press.box(i * 58 - 20, g - 60 - Press.noise(i + 3) * 90, 60, 200), colors.ink)
	ground()
	for i in 2:
		deco(Press.smooth([Vector2(20 + i * 62, g + 18), Vector2(14 + i * 62, g - 52), Vector2(70 + i * 62, g - 52), Vector2(64 + i * 62, g + 18)], 2), colors.paper, 0.7)
		deco(Press.smooth([Vector2(8 + i * 62, g - 50), Vector2(14 + i * 62, g - 66), Vector2(70 + i * 62, g - 66), Vector2(76 + i * 62, g - 50)], 3), colors.second, 0.5)


func _medicine_ball() -> void:
	var at: Vector2 = spot()
	var x: float = size.x * 0.66
	var moving: bool = tempo > 0.0
	var t: float = fmod(clock * 0.62, 1.0) if moving else 0.95
	var belly: Vector2 = at + Vector2(66, -178 * SCALE)
	var perch: Vector2 = Vector2(x + 40, 150)
	# Chute, réception, renvoi, prise d'élan de tata.
	var fall: float = clampf(t / 0.3, 0.0, 1.0)
	var back: float = clampf((t - 0.46) / 0.3, 0.0, 1.0)
	var hit: float = smoothstep(0.27, 0.33, t) * (1.0 - smoothstep(0.36, 0.5, t))
	var wind_up: float = smoothstep(0.76, 0.9, t) * (1.0 - smoothstep(0.96, 1.0, t))
	var ball: Vector2
	if t < 0.3:
		ball = perch.lerp(belly, fall) - Vector2(0, sin(fall * PI) * 46)
	elif t < 0.46:
		ball = belly + Vector2(-hit * 12, 0)
	else:
		ball = belly.lerp(perch, back) - Vector2(0, sin(back * PI) * 96)
	# Tata Odile, chignon et tablier, derrière sa rambarde.
	var aunt: Dictionary = {"hair": 2, "face": 0, "shorts": 2, "color": 0, "skin": 1}
	var reach: Vector2 = Vector2(96, -236).lerp(Vector2(20, -322), wind_up) if t > 0.7 or t < 0.08 else Vector2(66, -190)
	var o: Dictionary = person(Vector2(x + 116, 292), pose({"lean": 0.14 - wind_up * 0.3, "gf": reach, "gb": reach + Vector2(-12, 6)}), 0.68, -1.0, aunt)
	var waist: Vector2 = Vector2(x + 116, 292) + Vector2(4, -146) * 0.68
	form(Press.smooth([o.points.chest + Vector2(17, -14), o.points.chest + Vector2(-15, -10), o.points.chest + Vector2(-20, 12), waist + Vector2(-20, 0), waist + Vector2(-34, 62), waist + Vector2(34, 62), waist + Vector2(20, 0), o.points.chest + Vector2(26, 12)], 4), colors.main, 0.6)
	Figure.paint(fg, o, colors, ["arm_f", "wrap_f", "fist_f"])
	var bun: Vector2 = o.points.head + Vector2(16, -30)
	form(Press.ellipse(bun, 13, 12), colors.ink, 0.5)
	for i in 6:
		form(Press.box(x + 22 + i * 32, 186, 8, 68), colors.ink, 0.4)
	form(Press.box(x + 8, 176, 196, 13), colors.paper, 0.6)
	form(Press.box(x + 2, 252, 206, 18), colors.paper, 0.7)
	form(Press.box(x + 158, 150, 34, 26), colors.main, 0.4)
	for i in 3:
		line([Vector2(x + 166 + i * 9, 150), Vector2(x + 160 + i * 14, 128)], colors.ink, 4)
		Press.flat(fg, Press.ellipse(Vector2(x + 160 + i * 14, 126), 7, 7), colors.paper)
	var p: Dictionary = _taking(hit)
	var ready_: float = smoothstep(0.04, 0.22, t) * (1.0 - back)
	p.gf = p.gf.lerp(Vector2(88, -196), ready_)
	p.gb = p.gb.lerp(Vector2(74, -158), ready_)
	if t > 0.42 and t < 0.6:
		var toss: float = sin((t - 0.42) / 0.18 * PI)
		p.gf = Vector2(88, -196).lerp(Vector2(94, -286), toss)
		p.gb = Vector2(74, -158).lerp(Vector2(76, -280), toss)
	if not moving:
		p = idle_pose()
	var f: Dictionary = Figure.build(at, SCALE, 1, p, look, false)
	Figure.paint(fg, f, colors)
	form(Press.ellipse(ball, 33, 33, 0, 32), colors.main, 0.9)
	var spin: Transform2D = Transform2D(clock * 4.0, ball)
	line(spin * PackedVector2Array([Vector2(-32, 0), Vector2(0, 7), Vector2(32, 0)]), colors.ink, 4)
	line(spin * PackedVector2Array([Vector2(0, -32), Vector2(7, 0), Vector2(0, 32)]), colors.ink, 4)
	if t > 0.28 and t < 0.6 and moving:
		Figure.paint(fg, f, colors, ["fist_f"])
	burst(belly + Vector2(-6, -34), (t - 0.29) * 6.0, 40)


# --- Palier 3 : le gainage lesté ---------------------------------------------

func _plank() -> void:
	var moving: bool = tempo > 0.0
	var shake: float = sin(clock * 31.0) * 1.8 if moving else 0.0
	var at: Vector2 = Vector2(size.x * 0.5 - 178, g - 22)
	# Tapis.
	form(Press.smooth([Vector2(at.x - 56, g + 34), Vector2(at.x - 40, g + 14), Vector2(at.x + 400, g + 14), Vector2(at.x + 416, g + 34)], 2), colors.main, 0.6)
	var tilt: float = 1.41
	var p: Dictionary = pose({"rot": tilt, "hip": Vector2(shake * 0.8, 0), "lean": 0.03, "head": Vector2(-2, 4), "ff": Vector2(4, 0), "fb": Vector2(-8, 0),
		"gf": Vector2(86, -262), "gb": Vector2(80, -236)})
	if not moving:
		# Tombé à plat ventre, le plombier n'a pas bougé.
		at.y = g - 2
		tilt = 1.52
		p.rot = tilt
		p.gf = Vector2(34, -330)
		p.gb = Vector2(28, -330)
	var f: Dictionary = person(at, p)
	# Le plombier : casquette, moustache, sandwich.
	var turn: Transform2D = Transform2D(tilt, at)
	var saddle: Vector2 = turn * (Vector2(-30, -178) * SCALE)
	var s: float = 0.86
	var seat: Vector2 = saddle + Vector2(-26, 126 * s + shake)
	var bite: float = smoothstep(0.55, 0.8, sin(clock * 1.7))
	var plumber: Dictionary = {"hair": 0, "face": 3, "shorts": 2, "color": 1, "skin": 1}
	var sit: Dictionary = pose({"lean": -0.04, "ff": Vector2(84, -74), "fb": Vector2(70, -66), "gf": Vector2(72, -196).lerp(Vector2(46, -262), bite), "gb": Vector2(22, -150)})
	var q: Dictionary = person(seat, sit, s, 1.0, plumber)
	var h: Vector2 = q.points.head
	form(Press.smooth([h + Vector2(-24, -10), h + Vector2(-22, -30), h + Vector2(0, -38), h + Vector2(20, -30), h + Vector2(44, -16), h + Vector2(42, -9), h + Vector2(18, -14)], 4), colors.main, 0.5)
	var bread: Transform2D = Transform2D(-0.3, q.points.front + Vector2(8, -8))
	form(bread * Press.smooth([Vector2(-20, 2), Vector2(-16, -10), Vector2(18, -10), Vector2(24, 2)], 3), colors.paper, 0.4)
	Press.flat(fg, bread * Press.box(-20, 0, 44, 5), colors.main)
	form(bread * Press.smooth([Vector2(-20, 6), Vector2(24, 6), Vector2(18, 15), Vector2(-16, 15)], 3), colors.paper, 0.4)
	Figure.paint(fg, {"parts": q.parts, "look": q.look, "size": q.size, "facing": q.facing}, colors, ["fist_f"])
	# Sa caisse, sur les épaules de l'autre.
	var box: Vector2 = turn * (Vector2(-46, -244) * SCALE) + Vector2(6, shake)
	line([box + Vector2(-26, -44), box + Vector2(-22, -62), box + Vector2(22, -62), box + Vector2(26, -44)], colors.ink, 8)
	form(Press.box(box.x - 48, box.y - 46, 96, 46), colors.main, 0.8)
	Press.flat(fg, Press.box(box.x - 48, box.y - 30, 96, 5), colors.ink)
	Press.flat(fg, Press.box(box.x - 9, box.y - 35, 18, 14), colors.paper)
	# Chronomètre de la planche.
	var c: Vector2 = Vector2(size.x - 92, g - 236)
	if moving:
		form(Press.box(c.x - 62, c.y + 28 + 70, 124, 52), colors.ink, 0.7)
		words(fg, c + Vector2(0, 125), "%d:%02d" % [int(clock) / 60 % 60, int(clock) % 60], 40, colors.main)
		sweat(f.points.head, 2.2)
		var pool: float = 12 + fmod(clock, 20.0)
		Press.flat(fg, Press.ellipse(Vector2(f.points.head.x + 4, g + 28), pool, 4), colors.paper)


# --- Palier 4 : le préparateur aux mains lourdes -----------------------------

func _masseur() -> void:
	var at: Vector2 = spot()
	var moving: bool = tempo > 0.0
	var beat: float = clock * 0.85
	var i: int = int(beat)
	var t: float = fmod(beat, 1.0)
	var cocked: float = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(0.54, 0.62, t))
	var hit: float = smoothstep(0.54, 0.62, t) * (1.0 - smoothstep(0.7, 1.0, t)) if moving else 0.0
	var f: Dictionary = person(at, _taking(hit, "head") if moving else idle_pose())
	# Une armoire à glace : même dessin, une tête et demie de plus.
	var there: Vector2 = at + Vector2(292 - hit * 22, 10)
	shadow(there, 180)
	var fist: Vector2 = Vector2(46, -170).lerp(Vector2(-20, -196), cocked).lerp(Vector2(142, -158), hit)
	var pro: Dictionary = pose({"hip": Vector2(hit * 16 - cocked * 8, 10), "lean": 0.08 - cocked * 0.16 + hit * 0.28, "head": Vector2(2, 4), "ff": Vector2(54, 0), "fb": Vector2(-54, 0),
		"gf": fist if i % 2 == 0 else Vector2(52, -164), "gb": Vector2(40, -170) if i % 2 == 0 else fist})
	if not moving:
		pro = pose({"gf": Vector2(44, -158), "gb": Vector2(-40, -158), "ff": Vector2(44, 0), "fb": Vector2(-44, 0)})
	var big: Dictionary = person(there, pro, 1.5, -1.0, {"hair": 0, "face": 2, "shorts": 1, "color": 1, "skin": 1})
	# Serviette d'éponge autour du cou.
	var n: Vector2 = (big.points.shoulder_f + big.points.shoulder_b) * 0.5
	form(Press.smooth([n + Vector2(-44, -30), n + Vector2(40, -38), n + Vector2(54, -16), n + Vector2(44, 74), n + Vector2(16, 78), n + Vector2(18, 0), n + Vector2(-22, -6), n + Vector2(-26, 66), n + Vector2(-54, 60)], 3), colors.paper, 0.7)
	if moving:
		burst(at + Vector2(54, -222), (t - 0.57) * 3.2, 58)
		if hit > 0.4:
			for k in 4:
				var d: Vector2 = Vector2.from_angle(-2.5 + k * 0.45)
				line([f.points.head + d * 52, f.points.head + d * 80], colors.ink, 6)


# --- Palier 5 : le gilet à impacts programmables -----------------------------

func _vest() -> void:
	var at: Vector2 = spot()
	var moving: bool = tempo > 0.0
	var programs: Array = Data.equipment.signs.impact
	var level: int = int(clock / 4.0) % programs.size()
	var force: float = float(level + 1) / programs.size()
	var beat: float = clock * 1.25
	var side: float = 1.0 if int(beat) % 2 == 0 else -1.0
	var t: float = fmod(beat, 1.0)
	var hit: float = smoothstep(0.22, 0.32, t) * (1.0 - smoothstep(0.4, 0.85, t)) if moving else 0.0
	var p: Dictionary = pose({"hip": Vector2(-side * hit * 26 * force, 6 + hit * 14 * force), "lean": (0.2 if side > 0 else -0.18) * hit * force, "head": Vector2(side * hit * 12 * force, hit * 6), "ff": Vector2(44, 0), "fb": Vector2(-44, 0),
		"gf": Vector2(74, -262 + hit * 30), "gb": Vector2(-66, -262 + hit * 30)}) if moving else idle_pose()
	var f: Dictionary = Figure.build(at, SCALE, 1, p, look, false)
	Figure.paint(fg, f, colors)
	# Le gilet : plastron et témoins lumineux.
	var c: Vector2 = f.points.chest + Vector2(-12, 26)
	var tilt: Transform2D = Transform2D(p.lean, c)
	form(tilt * Press.smooth([Vector2(-44, -44), Vector2(-16, -52), Vector2(0, -36), Vector2(18, -52), Vector2(46, -44), Vector2(42, 10), Vector2(33, 50), Vector2(-28, 50), Vector2(-40, 8)], 4), colors.ink, 0.9)
	for k in 6:
		var lamp: Vector2 = tilt * Vector2(-18 + (k % 2) * 34, -22 + (k / 2) * 25)
		Press.flat(fg, Press.ellipse(lamp, 12, 9), colors.main if hit > 0.1 and k <= level + 1 else colors.second)
	Figure.paint(fg, f, colors, ["arm_f", "wrap_f", "fist_f"])
	# Deux gants sur bras extensibles, un par mur.
	for d: float in [-1.0, 1.0]:
		var wall: Vector2 = Vector2(size.x * 0.5 + d * (size.x * 0.5 - 26), at.y - 196)
		var out: float = smoothstep(0.08, 0.27, t) * (1.0 - smoothstep(0.42, 0.95, t)) if moving and d == side else 0.0
		var tip: Vector2 = Vector2(lerpf(wall.x - d * 96, c.x + d * 74, out), wall.y)
		for k in 6:
			var a: float = lerpf(wall.x, tip.x, k / 6.0)
			var b: float = lerpf(wall.x, tip.x, (k + 1) / 6.0)
			var h: float = 30 - out * 14
			for y: float in [-1.0, 1.0]:
				line([Vector2(a, wall.y - y * h), Vector2(b, wall.y + y * h)], colors.ink, 11)
				line([Vector2(a, wall.y - y * h), Vector2(b, wall.y + y * h)], colors.paper, 5)
		form(Press.box(wall.x - 26, wall.y - 62, 52, 124), colors.paper, 0.9)
		glove(tip, 0.0 if d < 0 else PI, 1.0 + force * 0.6)
		if d == side and moving:
			burst(Vector2(c.x + d * 56, wall.y - 30), (t - 0.26) * 3.5, 26 + 34 * force)
	# Programme en cours.
	form(Press.box(at.x - 118, 26, 236, 66), colors.ink, 0.9)
	words(fg, Vector2(at.x, 59), programs[level], 44, colors.main, 210)


# --- Palier 6 : le champ de force --------------------------------------------

func _force_field() -> void:
	var at: Vector2 = spot()
	var moving: bool = tempo > 0.0
	var c: Vector2 = at + Vector2(8, -176)
	var beat: float = clock * 0.62
	var t: float = fmod(beat, 1.0)
	var meet: float = 0.42
	var shock: float = clampf((t - meet) / 0.3, 0.0, 1.0) if moving and t > meet else 1.0
	# Le champ baisse un peu chaque jour : il scintille et se creuse à l'impact.
	var dent: float = (1.0 - shock) * 24.0
	var dome: PackedVector2Array = []
	for i in 48:
		var a: float = TAU * i / 48.0
		var r: float = 206.0 + sin(a * 6 + clock * 5.0) * 2.5
		r -= dent * exp(-pow(angle_difference(a, -0.25) / 0.45, 2.0)) * 2.2
		dome.append(c + Vector2.from_angle(a) * r)
	Press.fill(fg, dome, Press.dots(colors.paper, 0.16 + 0.05 * sin(clock * 6.0) + (1.0 - shock) * 0.2))
	var p: Dictionary = _taking(1.0 - shock if moving else 0.0) if moving else idle_pose()
	if moving:
		p.gf = Vector2(52, -196)
		p.gb = Vector2(34, -186)
	person(at, p)
	for width: float in [12.0, 5.0]:
		Press.outline(fg, dome, colors.ink if width > 6 else colors.main, width)
	fg.draw_arc(c, 184, -2.5, -1.9, 16, colors.paper, 7, true)
	for i in 3:
		if shock < 1.0:
			fg.draw_arc(c, 214 + shock * 70 + i * 16, -0.8, 0.35, 24, colors.main, 6.0 * (1.0 - shock) + 1.0, true)
	# Le canon à déménagement : tout y passe.
	var muzzle: Vector2 = Vector2(size.x + 10, at.y - 250)
	form([muzzle + Vector2(30, -78), muzzle + Vector2(-54, -64), muzzle + Vector2(-72, -78), muzzle + Vector2(-72, 78), muzzle + Vector2(-54, 64), muzzle + Vector2(30, 78)], colors.paper, 1.0)
	Press.flat(fg, Press.ellipse(muzzle + Vector2(-72, 0), 15, 74), colors.ink)
	if moving:
		# Les charges noires se perdraient dans la nuit.
		var items: Array = Data.work.jobs.map(func(job: Dictionary) -> String: return job.load).filter(func(id: String) -> bool: return id not in ["piano", "coffre"])
		var item: String = items[(int(beat) * 2 + 2) % items.size()]
		var edge: Vector2 = c + Vector2(248, -20)
		var spot_: Vector2
		var spin: float
		if t < meet:
			spot_ = (muzzle + Vector2(-60, 40)).lerp(edge, t / meet)
			spin = -t * 2.2
		else:
			var u: float = (t - meet) / (1.0 - meet)
			spot_ = edge + Vector2(u * 210, -sin(u * 2.4) * 220 + u * u * 430)
			spin = -meet * 2.2 + u * 6.0
		var scale: float = 0.95
		var f: Transform2D = Transform2D(spin, Vector2(scale, scale), 0.0, spot_)
		# La charge tourne autour de son milieu, pas de sa base.
		Loads.paint(fg, item, f * Transform2D(0.0, Vector2(0, 60)), colors)
		burst(edge + Vector2(-40, 0), (t - meet) * 5.0, 52)
	# Télécommande au sol, réglage du jour.
	var dial: Vector2 = Vector2(size.x - 150, g + 14)
	form(Press.smooth([dial + Vector2(-50, 8), dial + Vector2(-42, -58), dial + Vector2(42, -58), dial + Vector2(50, 8)], 2), colors.main, 0.8)
	Press.flat(fg, Press.box(dial.x - 32, dial.y - 46, 64, 34), colors.ink)
	words(fg, dial + Vector2(0, -28), "%d%%" % int(70 - fmod(clock, 24.0) * 2.5), 28, colors.second)
