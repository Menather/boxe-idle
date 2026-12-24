class_name TechniqueScene
extends TrainingScene

const DRILL: Array[String] = ["jab", "cross", "slip", "hook", "uppercut"]


func _init(view: TrainingView, actors_layer: CanvasItem) -> void:
	super(view, actors_layer)
	places = [0.34, 0.34, 0.36, 0.34, 0.32, 0.34]


func backdrop(tier: int) -> void:
	match tier:
		1: _garage()
		2: _living_room()
		3:
			club()
			placard(14, 150, Lang.t("Ce soir"))
		4:
			arena()
			_big_screen()
		5: _studio()
		6:
			station()
	shadow(spot() + Vector2(6, 4), 125, bg)


func actors(tier: int) -> void:
	match tier:
		1: _cracked_mirror()
		2: _tapes()
		3: _mitts()
		4: _replay()
		5: _capture()
		6: _hologram()


func _drill(rate: float = 1.5) -> Dictionary:
	return combo(DRILL, rate)[0] if tempo > 0.0 else idle_pose()


# --- Palier 1 : le miroir fêlé du garage -------------------------------------

func _garage() -> void:
	bg.draw_rect(Rect2(Vector2.ZERO, size), colors.main)
	for i in 14:
		bg.draw_rect(Rect2(i * 56, 0, 3, g), colors.ink)
		Press.fill(bg, Press.box(i * 56 + 3, 0, 12, g), Press.dots(colors.ink, 0.35))
	spotlight(200)
	# Panneau d'outils, ombres dessinées comprises.
	deco(Press.box(22, 74, 196, 128), colors.second, 0.6)
	line([Vector2(56, 96), Vector2(56, 176)], colors.ink, 10, bg)
	deco(Press.box(34, 88, 46, 22), colors.ink, 0.4)
	line([Vector2(104, 108), Vector2(104, 180)], colors.ink, 13, bg)
	bg.draw_arc(Vector2(104, 100), 14, 2.2, 7.2, 16, colors.ink, 9, true)
	deco([Vector2(134, 92), Vector2(206, 108), Vector2(206, 122), Vector2(134, 134)], colors.paper, 0.4)
	for i in 7:
		Press.fill(bg, [Vector2(136 + i * 10, 134 - i * 1.6), Vector2(146 + i * 10, 133 - i * 1.6), Vector2(141 + i * 10, 141 - i * 1.6)], colors.ink)
	ground()
	# Pneus et bidon.
	for i in 3:
		deco(Press.smooth([Vector2(14, g + 18 - i * 32), Vector2(8, g + 4 - i * 32), Vector2(16, g - 12 - i * 32), Vector2(110, g - 12 - i * 32), Vector2(118, g + 4 - i * 32), Vector2(110, g + 18 - i * 32)], 4), colors.ink, 0.9)


func _cracked_mirror() -> void:
	var at: Vector2 = spot()
	var x: float = size.x * 0.61
	var top: float = at.y - 400
	var glass: Rect2 = Rect2(x, top, 216, 384)
	shadow(Vector2(glass.get_center().x, g + 24), 140)
	form(Press.box(x - 18, top - 18, 252, 424), colors.ink, 1.0)
	fg.draw_rect(glass, colors.paper)
	Press.fill(fg, [Vector2(x + 20, top), Vector2(x + 100, top), Vector2(x, top + 170), Vector2(x, top + 34)], Press.dots(colors.second, 0.45))
	Press.fill(fg, [Vector2(x + 216, top + 180), Vector2(x + 216, top + 260), Vector2(x + 120, top + 384), Vector2(x + 70, top + 384)], Press.dots(colors.second, 0.45))
	# Le reflet garde toujours les mains hautes, lui.
	var twin: Dictionary = look.duplicate()
	twin.mirror = true
	var calm: Dictionary = Figure.pose("block" if fmod(clock, 3.0) > 1.5 else "")
	calm.hip = calm.hip + Vector2(0, sin(clock * 3) * 3)
	person(Vector2(x + 112, top + 376), calm if tempo > 0.0 else idle_pose(), 1.1, -1.0, twin)
	var c: Vector2 = Vector2(x + 150, top + 96)
	for i in 7:
		var d: Vector2 = Vector2.from_angle(TAU * i / 7.0 + 0.3)
		var crack: PackedVector2Array = [c]
		for k in 3:
			var q: Vector2 = c + d.rotated((Press.noise(i * 5 + k) - 0.5) * 0.7) * (34 + k * 44)
			crack.append(Vector2(clampf(q.x, x, x + 216), clampf(q.y, top, top + 384)))
		line(crack, colors.ink, 3.5)
	# Ruban adhésif.
	form(Transform2D(0.5, Vector2(x + 34, top + 12)) * Press.box(-34, -10, 68, 20), colors.main, 0.3)
	person(at, _drill())


# --- Palier 2 : les cassettes vidéo ------------------------------------------

func _living_room() -> void:
	bg.draw_rect(Rect2(Vector2.ZERO, size), colors.second)
	# Papier peint d'époque.
	for i in 9:
		for k in 7:
			var c: Vector2 = Vector2(i * 88 + (44 if k % 2 else 0), k * 80 + 10)
			bg.draw_circle(c, 34, colors.main, true, -1.0, true)
			bg.draw_circle(c, 23, colors.second, true, -1.0, true)
			bg.draw_circle(c, 10, colors.main, true, -1.0, true)
	var sun: Vector2 = Vector2(spot().x, g - 165)
	bg.draw_circle(sun, 196, colors.paper, true, -1.0, true)
	bg.draw_arc(sun, 207, 0, TAU, 80, colors.paper, 4, true)
	deco(Press.box(-10, g - 22, size.x + 20, 20), colors.paper, 0.5)
	ground()
	# Tapis à franges.
	Press.fill(bg, Press.ellipse(Vector2(spot().x + 20, g + 28), 210, 24, 0, 40), colors.main)
	Press.outline(bg, Press.ellipse(Vector2(spot().x + 20, g + 28), 210, 24, 0, 40), colors.ink, 4)
	Press.outline(bg, Press.ellipse(Vector2(spot().x + 20, g + 28), 184, 18, 0, 40), colors.paper, 3)


func _tapes() -> void:
	var at: Vector2 = spot()
	var x: float = size.x * 0.6
	var y: float = g - 128
	# Meuble, magnétoscope, pile de cassettes.
	shadow(Vector2(x + 126, g + 26), 170)
	form(Press.box(x - 12, y + 10, 278, 138), colors.main, 1.0)
	Press.flat(fg, Press.box(x + 4, y + 26, 246, 104), colors.ink)
	form(Press.box(x + 22, y + 78, 150, 46), colors.paper, 0.6)
	Press.flat(fg, Press.box(x + 34, y + 90, 78, 14), colors.ink)
	words(fg, Vector2(x + 142, y + 100), "%02d" % (int(clock) % 60), 25, colors.main)
	for i in 4:
		form(Press.box(x + 186 + (i % 2) * 5, y + 106 - i * 20, 54, 17), colors.second if i % 2 else colors.paper, 0.3)
	# Téléviseur ventru et antennes.
	line([Vector2(x + 96, y - 206), Vector2(x + 40, y - 292)], colors.ink, 6)
	line([Vector2(x + 112, y - 206), Vector2(x + 190, y - 286)], colors.ink, 6)
	form(Press.smooth([Vector2(x - 8, y + 8), Vector2(x - 14, y - 100), Vector2(x - 4, y - 206), Vector2(x + 128, y - 212), Vector2(x + 256, y - 206), Vector2(x + 268, y - 100), Vector2(x + 260, y + 8), Vector2(x + 128, y + 12)], 4), colors.ink, 1.1)
	var screen: PackedVector2Array = Press.smooth([Vector2(x + 12, y - 14), Vector2(x + 6, y - 100), Vector2(x + 14, y - 186), Vector2(x + 100, y - 192), Vector2(x + 190, y - 186), Vector2(x + 198, y - 100), Vector2(x + 192, y - 14), Vector2(x + 100, y - 8)], 5)
	Press.flat(fg, screen, colors.paper)
	Press.fill(fg, screen, Press.dots(colors.second, 0.3))
	for i in 2:
		form(Press.ellipse(Vector2(x + 230, y - 160 + i * 48), 17, 17), colors.paper, 0.5)
		line([Vector2(x + 230, y - 160 + i * 48), Vector2(x + 238, y - 172 + i * 48)], colors.ink, 5)
	for i in 4:
		line([Vector2(x + 214, y - 62 + i * 12), Vector2(x + 246, y - 62 + i * 12)], colors.paper, 4)
	# Le champion de la bande, un temps d'avance sur l'élève.
	var hero: Dictionary = {"hair": 3, "face": 3, "shorts": 1, "color": 0, "skin": 1}
	var ahead: float = (clock + 0.22) * 1.3
	var w: float = pow(maxf(0.0, sin(fmod(ahead, 1.0) * PI)), 0.7)
	var show: Dictionary = Figure.blend(Figure.GUARD, Figure.pose(DRILL[int(ahead) % DRILL.size()]), w)
	person(Vector2(x + 104, y - 16), show, 0.53, 1.0, hero, true)
	# Parasites : bandes qui descendent.
	for i in 3:
		var band: float = y - 188 + fposmod(clock * 62.0 + i * 61.0, 168.0)
		Press.fill(fg, Press.box(x + 12, band, 182, 6 + i * 3), colors.paper)
		Press.fill(fg, Press.box(x + 12, band + 3, 182, 5), Press.dots(colors.ink, 0.5))
	if tempo > 0.0:
		words(fg, Vector2(x + 54, y - 170), Data.equipment.signs.tape, 26, colors.main)
	person(at, combo(DRILL, 1.3)[0] if tempo > 0.0 else idle_pose())


# --- Palier 3 : pattes d'ours et vieil entraîneur ----------------------------

func _mitts() -> void:
	var at: Vector2 = spot()
	var c: Array = combo(["jab", "cross", "hook", "uppercut"], 1.8)
	var w: float = c[1] if tempo > 0.0 else 0.0
	var hit: String = c[2]
	var high: Dictionary = {"jab": Vector2(92, -240), "cross": Vector2(88, -236), "hook": Vector2(96, -250), "uppercut": Vector2(104, -224)}
	var held: Dictionary = pose({"hip": Vector2(0, 14 + w * 4), "lean": 0.16 - w * 0.1, "head": Vector2(4, 4), "ff": Vector2(42, 0), "fb": Vector2(-40, 0),
		"gf": high[hit] - Vector2(w * 12, 0), "gb": Vector2(76, -196)})
	var old: Dictionary = {"hair": 5, "face": 2, "shorts": 2, "color": 1, "skin": 1}
	var there: Vector2 = at + Vector2(292, 0)
	shadow(there, 120)
	var f: Dictionary = Figure.build(there, SCALE, -1.0, held, old, false)
	_mitt(f.points.back, -0.1)
	Figure.paint(fg, f, colors)
	# Serviette sur l'épaule.
	var s: Vector2 = f.points.shoulder_f
	form(Press.smooth([s + Vector2(-8, -24), s + Vector2(28, -26), s + Vector2(36, 48), s + Vector2(12, 52)], 3), colors.paper, 0.6)
	_mitt(f.points.front, 0.1)
	var me: Dictionary = person(at, c[0] if tempo > 0.0 else idle_pose(), SCALE, 1.0, {}, tempo > 0.0)
	if tempo > 0.0:
		burst(f.points.front + Vector2(-26, 0), (fmod(clock * 1.8, 1.0) - 0.34) * 4.0, 36)
		var lines: Array = Data.equipment.signs.coach
		if fmod(clock, 4.0) < 2.4:
			bubble(there + Vector2(20, -418), lines[int(clock / 4.0) % lines.size()], -1.0)
		if w > 0.8:
			sweat(me.points.head)


func _mitt(at: Vector2, turn: float) -> void:
	var f: Transform2D = Transform2D(turn, at + Vector2(-14, -4))
	form(f * Press.smooth([Vector2(-14, -36), Vector2(8, -38), Vector2(18, 0), Vector2(8, 38), Vector2(-14, 36), Vector2(-22, 0)], 4), colors.main, 0.8)
	Press.flat(fg, f * Press.ellipse(Vector2(-10, 0), 6, 17), colors.paper)


# --- Palier 4 : l'analyse vidéo ----------------------------------------------

func _big_screen() -> void:
	var x: float = size.x * 0.56
	for dx: float in [40.0, 230.0]:
		bg.draw_line(Vector2(x + dx, -10), Vector2(x + dx, 90), colors.ink, 6, true)
	deco(Press.box(x - 12, 78, 306, 250), colors.ink, 1.0)
	bg.draw_rect(Rect2(x, 90, 282, 226), colors.paper)
	Press.fill(bg, Press.box(x, 90, 282, 226), Press.dots(colors.second, 0.3))
	for i in 5:
		bg.draw_line(Vector2(x, 126 + i * 42), Vector2(x + 282, 126 + i * 42), Color(colors.ink, 0.25), 2)


func _replay() -> void:
	var at: Vector2 = spot()
	var x: float = size.x * 0.56
	# Arrêt sur image : la faute du moment, entourée et fléchée.
	var faults: Array = [["jab", Vector2(120, 246), Vector2(-20, -52)], ["hit", Vector2(108, 142), Vector2(44, -34)], ["tired", Vector2(152, 252), Vector2(50, 36)]]
	var fault: Array = faults[int(clock / 3.2) % 3]
	var age: float = fmod(clock, 3.2)
	var twin: Dictionary = look.duplicate()
	twin.mirror = true
	var f: Dictionary = person(Vector2(x + 92, 308), Figure.pose(fault[0]), 0.66, 1.0, twin, true)
	var focus: Vector2 = [f.points.back, f.points.face, f.points.front][int(clock / 3.2) % 3]
	var drawn: float = clampf(age / 0.7, 0.0, 1.0)
	fg.draw_arc(focus, 33, -1.0, -1.0 + TAU * drawn, 32, colors.main, 7, true)
	if drawn >= 1.0:
		var d: Vector2 = Vector2(0.8, -0.6)
		var nudge: float = absf(sin(clock * 6.0)) * 8
		var tip: Vector2 = focus + d * (40 + nudge)
		if tip.x + 62 > x + 282:
			d.x = -0.8
			tip = focus + d * (40 + nudge)
		line([tip + d * 14, tip + d * 66], colors.main, 12)
		Press.flat(fg, [tip, tip + d * 28 + d.orthogonal() * 20, tip + d * 28 - d.orthogonal() * 20], colors.main)
	# Barre de lecture.
	fg.draw_rect(Rect2(x + 12, 298, 258, 8), colors.ink)
	fg.draw_rect(Rect2(x + 12, 298, 258 * age / 3.2, 8), colors.main)
	fg.draw_circle(Vector2(x + 12 + 258 * age / 3.2, 302), 9, colors.main, true, -1.0, true)
	person(at, _drill(1.2), SCALE, 1.0, {}, tempo > 0.0)
	# Deux analystes à lunettes qui ne sont jamais d'accord.
	for i in 2:
		var nod: float = sin(clock * 5.0 + i * PI) * 5
		var c: Vector2 = Vector2(size.x * (0.69 + i * 0.19), g - 40 + nod)
		var side: float = 1.0 if i == 0 else -1.0
		form(Press.smooth([c + Vector2(-60, 130), c + Vector2(-54, 54), c + Vector2(-18, 34), c + Vector2(18, 34), c + Vector2(54, 54), c + Vector2(60, 130)], 4), colors.paper if i else colors.main, 0.9)
		form(Press.smooth([c + Vector2(-30, 8), c + Vector2(-28, -26), c + Vector2(0, -40), c + Vector2(28, -26), c + Vector2(30, 8), c + Vector2(14, 38), c + Vector2(-14, 38)], 4), colors.second, 0.7)
		if i == 0:
			Press.flat(fg, Press.smooth([c + Vector2(-34, 0), c + Vector2(-34, -32), c + Vector2(0, -52), c + Vector2(34, -32), c + Vector2(28, -20), c + Vector2(0, -28), c + Vector2(-22, -18)], 4), colors.ink)
		else:
			for k in 3:
				line([c + Vector2(-14 + k * 14, -38), c + Vector2(-18 + k * 16, -52)], colors.ink, 4)
		for e: float in [-1.0, 1.0]:
			var eye: Vector2 = c + Vector2(side * 6 + e * 13, -4)
			Press.flat(fg, Press.ellipse(eye, 11, 11), colors.paper)
			Press.outline(fg, Press.ellipse(eye, 11, 11), colors.ink, 4)
			fg.draw_circle(eye + Vector2(side * 4, 0), 3.5, colors.ink, true, -1.0, true)
		var talk: float = absf(sin(clock * 9.0 + i * 1.5)) * 7 if int(clock * 1.2) % 2 == i else 1.0
		Press.flat(fg, Press.ellipse(c + Vector2(side * 7, 21), 9, 2 + talk), colors.ink)


# --- Palier 5 : la capture de mouvement --------------------------------------

func _studio() -> void:
	lab()
	var x: float = size.x * 0.6
	deco(Press.box(x - 14, 62, size.x - x + 30, g - 76), colors.paper, 1.0)
	bg.draw_rect(Rect2(x, 76, size.x - x - 14, g - 106), colors.ink)
	for i in 8:
		bg.draw_line(Vector2(x, 100 + i * 48), Vector2(size.x - 14, 100 + i * 48), Color(colors.second, 0.35), 2)
		bg.draw_line(Vector2(x + 18 + i * 34, 76), Vector2(x + 18 + i * 34, g - 30), Color(colors.second, 0.35), 2)


func _capture() -> void:
	var at: Vector2 = spot()
	var f: Dictionary = person(at, _drill(1.35))
	var q: Dictionary = f.points
	var hip: Vector2 = q.chest + Vector2(-14, 92)
	var dots: Array[Vector2] = [q.shoulder_f, q.elbow_f, q.front, q.knee_f, q.foot_f + Vector2(0, -14), q.knee_b, q.foot_b + Vector2(0, -14), hip, q.chest, q.head + Vector2(-8, -26), q.back]
	for c: Vector2 in dots:
		fg.draw_circle(c, 11, colors.ink, true, -1.0, true)
		fg.draw_circle(c, 7.5, colors.main, true, -1.0, true)
		fg.draw_circle(c + Vector2(2, -2), 2.5, colors.paper, true, -1.0, true)
	# Le double numérique, en fil de fer sur l'écran.
	var o: Vector2 = Vector2(size.x * 0.775, g - 44)
	var map: Callable = func(p: Vector2) -> Vector2: return o + (p - at) * Vector2(-0.86, 0.9)
	var bones: Array = [[q.head, q.chest + Vector2(-6, -24), hip], [q.shoulder_f, q.elbow_f, q.front], [q.shoulder_b, q.elbow_b, q.back], [q.shoulder_b, q.shoulder_f],
		[hip, q.knee_f, q.foot_f, q.foot_f + Vector2(36, 0)], [hip, q.knee_b, q.foot_b, q.foot_b + Vector2(36, 0)], [q.shoulder_f, hip, q.shoulder_b]]
	for bone: Array in bones:
		var path: PackedVector2Array = []
		for p: Vector2 in bone:
			path.append(map.call(p))
		line(path, colors.second, 7)
		for p: Vector2 in path:
			fg.draw_circle(p, 7, colors.paper, true, -1.0, true)
	Press.outline(fg, Press.ellipse(map.call(q.head), 28, 32), colors.second, 6)
	Press.outline(fg, Press.ellipse(o + Vector2(0, 4), 84, 9), colors.main, 4)
	# Balayage de l'écran.
	var scan: float = 80 + fposmod(clock * 130.0, g - 122)
	fg.draw_line(Vector2(size.x * 0.6 + 2, scan), Vector2(size.x - 16, scan), colors.main, 4, true)
	# Caméras infrarouges qui le suivent.
	for i in 2:
		var c: Vector2 = Vector2(46 + i * 330, 52)
		var aim: float = (at + Vector2(0, -240) - c).angle()
		var body: Transform2D = Transform2D(aim, c)
		line([c, Vector2(c.x, -10)], colors.ink, 9)
		form(body * Press.box(-26, -17, 48, 34), colors.paper, 0.6)
		form(body * Press.box(20, -11, 16, 22), colors.ink, 0.4)
		fg.draw_circle(body * Vector2(38, 0), 6 if fmod(clock, 1.0) < 0.5 else 4, colors.main, true, -1.0, true)


# --- Palier 6 : le maître d'armes holographique ------------------------------

func _hologram() -> void:
	var at: Vector2 = spot()
	var base: Vector2 = Vector2(size.x * 0.76, g + 24)
	shadow(base, 120)
	form(Press.smooth([base + Vector2(-92, 0), base + Vector2(-78, -20), base + Vector2(78, -20), base + Vector2(92, 0), base + Vector2(0, 10)], 4), colors.paper, 0.7)
	Press.flat(fg, Press.ellipse(base + Vector2(0, -19), 66, 7), colors.main)
	Press.fill(fg, [base + Vector2(-62, -20), base + Vector2(62, -20), base + Vector2(128, -430), base + Vector2(-128, -430)], Press.dots(colors.main, 0.16 + 0.03 * sin(clock * 17.0)))
	# Trois leçons : estoc, moulinet, salut.
	var beat: float = clock * 0.9
	var w: float = pow(maxf(0.0, sin(fmod(beat, 1.0) * PI)), 1.2) if tempo > 0.0 else 0.0
	var lesson: int = int(beat) % 4
	var foil: Dictionary = pose({"hip": Vector2(-6, 14), "lean": 0.02, "gf": Vector2(72, -206), "gb": Vector2(-62, -262), "ff": Vector2(46, 0), "fb": Vector2(-40, 0)})
	var lunge: Dictionary = pose({"hip": Vector2(22, 34), "lean": 0.2, "gf": Vector2(140, -226), "gb": Vector2(-84, -200), "ff": Vector2(86, 0), "fb": Vector2(-66, 0)})
	var bow: Dictionary = pose({"hip": Vector2(-10, 4), "lean": 0.62, "head": Vector2(4, 10), "gf": Vector2(36, -120), "gb": Vector2(-60, -170), "ff": Vector2(30, 0), "fb": Vector2(-26, 0)})
	var stance: Dictionary = Figure.blend(foil, bow if lesson == 3 else lunge, w)
	var master: Dictionary = Figure.build(base + Vector2(0, -24 + sin(clock * 2) * 4), SCALE * 0.98, -1.0, stance, {"hair": 4, "face": 2, "shorts": 2, "color": 0, "skin": 0}, false)
	var jitter: float = 9.0 if fmod(clock, 2.7) < 0.09 else 0.0
	for part: Dictionary in master.parts:
		var ghost: PackedVector2Array = Transform2D(0, Vector2(jitter, 0)) * part.poly
		var dark: bool = part.mat in ["hair", "mark", "boot"]
		Press.fill(fg, ghost, colors.ink)
		Press.fill(fg, ghost, Press.dots(colors.second, 0.18 if dark else 0.62))
		Press.outline(fg, ghost, colors.second, 1.5 if part.id in Figure.FLAT else 3.0)
	var hand: Vector2 = master.points.front + Vector2(jitter, 0)
	var turn: float = PI + 0.12 - (sin(clock * 9.0) * 0.5 * (1.0 - w)) if lesson != 3 else PI * 0.72
	var blade: Vector2 = hand + Vector2.from_angle(turn) * 134
	line([hand, blade], colors.second, 6)
	line([hand, blade], colors.paper, 2.5)
	Press.outline(fg, Press.ellipse(hand + Vector2(-9, 0), 8, 17), colors.second, 5)
	# Lignes de balayage.
	for i in 12:
		var y: float = base.y - 26 - fposmod(i * 34.0 + clock * 26.0, 400.0)
		fg.draw_line(Vector2(base.x - 122, y), Vector2(base.x + 122, y), Color(colors.ink, 0.55), 3)
	var mine: Dictionary = Figure.blend(Figure.GUARD, bow if lesson == 3 else Figure.pose(["slip", "block", "slip"][lesson % 3]), w)
	person(at, mine if tempo > 0.0 else idle_pose())
	if lesson == 1 and tempo > 0.0:
		burst(blade, (fmod(beat, 1.0) - 0.4) * 4.0, 22)
