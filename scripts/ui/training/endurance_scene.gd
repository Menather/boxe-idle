class_name EnduranceScene
extends TrainingScene

## Marche de l'escalier : largeur et hauteur.
const STEP: Vector2 = Vector2(104, 62)


func _init(view: TrainingView, actors_layer: CanvasItem) -> void:
	super(view, actors_layer)
	places = [0.45, 0.56, 0.5, 0.56, 0.5, 0.42]


func backdrop(tier: int) -> void:
	match tier:
		1: _stairwell()
		2: outdoor()
		3: _baths()
		4: _peaks()
		5:
			lab()
			monitor(20, 44, 130, 96, 2)
			monitor(size.x - 150, 44, 130, 96, 1)
		6: _mars()


func actors(tier: int) -> void:
	match tier:
		1: _groceries()
		2: _postman()
		3: _swim()
		4: _altitude()
		5: _pod()
		6: _mars_run()


# --- Palier 1 : les courses de la voisine ------------------------------------

func _stairwell() -> void:
	bg.draw_rect(Rect2(Vector2.ZERO, size), colors.main)
	for i in 22:
		Press.fill(bg, Press.box(i * 36, 0, 14, size.y), Press.dots(colors.ink, 0.22))
	spotlight(210, 190)
	# Fenêtre du palier et compteur.
	var w: Rect2 = Rect2(38, 60, 120, 168)
	bg.draw_rect(w.grow(8), colors.ink)
	bg.draw_rect(w, colors.paper)
	Press.fill(bg, [w.position, w.position + Vector2(120, 0), w.position + Vector2(0, 168)], Press.dots(colors.second, 0.6))
	bg.draw_rect(Rect2(w.get_center().x - 3, w.position.y, 6, w.size.y), colors.ink)
	bg.draw_rect(Rect2(w.position.x, w.get_center().y - 3, w.size.x, 6), colors.ink)
	deco(Press.box(28, 236, 140, 13), colors.paper, 0.5)


func _groceries() -> void:
	var at: Vector2 = spot() + Vector2(0, -40)
	# Une foulée complète monte deux marches ; chaque pied posé descend avec l'escalier.
	var cycle: float = clock * 0.85
	var climbed: float = cycle * 2.0
	var slide: float = fposmod(climbed, 1.0)
	var flight: PackedVector2Array = []
	for i in range(-6, 7):
		var corner: Vector2 = at + Vector2((i - slide + 0.02) * STEP.x, (-i + slide) * STEP.y)
		flight.append(corner + Vector2(-STEP.x * 0.5, 0))
		flight.append(corner + Vector2(STEP.x * 0.5, 0))
	# Portes et numéros d'étage, au fond, qui défilent moins vite.
	for i in 3:
		var d: float = fposmod(i - climbed / 6.0, 3.0)
		var door: Vector2 = Vector2(size.x * (d * 0.62 - 0.25), at.y - 130 - (size.x * (d * 0.62 - 0.25) - at.x) * STEP.y / STEP.x)
		form(Press.box(door.x - 40, door.y - 150, 80, 170), colors.ink, 0.8)
		fg.draw_circle(door + Vector2(26, -62), 5, colors.second, true, -1.0, true)
		form(Press.box(door.x - 22, door.y - 130, 44, 36), colors.paper, 0.4)
		words(fg, door + Vector2(0, -112), str(posmod(int(floorf(climbed / 6.0 + d)), 6) + 1), 32, colors.main)
	var solid: PackedVector2Array = flight.duplicate()
	solid.append(Vector2(flight[-1].x, size.y + 400))
	solid.append(Vector2(flight[0].x, size.y + 400))
	Press.fill(fg, solid, colors.second)
	Press.fill(fg, Transform2D(0.0, Vector2(0, 40)) * solid, Press.dots(colors.main, 0.4))
	fg.draw_polyline(flight, colors.ink, 9, true)
	for i in range(1, flight.size() - 1, 2):
		fg.draw_line(flight[i - 1] + Vector2(-4, 6), flight[i] + Vector2(4, 6), colors.paper, 5, true)
	# Le chat du quatrième.
	var c: int = posmod(int(floorf(climbed)), 9)
	if c >= 3:
		_cat(at + Vector2((9 - c - slide + 0.3 - 2) * STEP.x, (c - 9 + slide + 2) * STEP.y))
	if tempo <= 0.0:
		var rest: Dictionary = idle_pose()
		rest.gf = Vector2(40, -140)
		rest.gb = Vector2(-40, -140)
		rest.ff = Vector2(STEP.x * 0.5 - 6 - slide * STEP.x * 0.4, 0) / SCALE
		var still: Dictionary = Figure.build(at, SCALE, 1, rest, look, false)
		_pack(still.points.back, 0.0)
		Figure.paint(fg, still, colors)
		_pack(still.points.front, 0.0)
		return
	var feet: Array[Vector2] = []
	for k in 2:
		var u: float = fposmod(cycle + k * 0.5, 1.0)
		var foot: Vector2
		if u < 0.5:
			foot = Vector2(lerpf(0.5, -0.5, u * 2), lerpf(-0.5, 0.5, u * 2))
		else:
			var t: float = smoothstep(0.0, 1.0, (u - 0.5) * 2)
			foot = Vector2(lerpf(-0.5, 0.5, t), lerpf(0.5, -0.5, t) - sin(t * PI) * 0.55)
		feet.append(foot * STEP / SCALE)
	var p: Dictionary = pose({"hip": Vector2(6, 2 - absf(sin(cycle * TAU)) * 10), "lean": 0.22, "head": Vector2(4, 4), "ff": feet[0], "fb": feet[1],
		"gf": Vector2(58 + sin(cycle * TAU) * 8, -132), "gb": Vector2(-20 - sin(cycle * TAU) * 8, -136)})
	var f: Dictionary = Figure.build(at, SCALE, 1, p, look, false)
	_pack(f.points.back, sin(cycle * TAU) * 0.08)
	Figure.paint(fg, f, colors)
	_pack(f.points.front, -sin(cycle * TAU) * 0.1)
	Figure.paint(fg, f, colors, ["fist_f"])
	sweat(f.points.head)


## Pack d'eau tenu par sa poignée.
func _pack(hand: Vector2, turn: float) -> void:
	var f: Transform2D = Transform2D(turn, hand)
	line(f * PackedVector2Array([Vector2(-22, 20), Vector2(-9, 0), Vector2(9, 0), Vector2(22, 20)]), colors.ink, 6)
	for i in 3:
		var x: float = -26 + i * 26
		form(f * Press.smooth([Vector2(x - 12, 100), Vector2(x - 12, 40), Vector2(x - 5, 27), Vector2(x - 5, 16), Vector2(x + 5, 16), Vector2(x + 5, 27), Vector2(x + 12, 40), Vector2(x + 12, 100)], 3), colors.paper, 0.5)
		Press.flat(fg, f * Press.box(x - 6, 11, 12, 9), colors.main)
	form(f * Press.box(-40, 54, 80, 26), colors.main, 0.4)


func _cat(at: Vector2) -> void:
	var tail: float = sin(clock * 3.0) * 10
	line([at + Vector2(-20, -4), at + Vector2(-38, -10), at + Vector2(-42 + tail * 0.4, -34), at + Vector2(-32 + tail, -46)], colors.ink, 8)
	Press.flat(fg, Press.smooth([at + Vector2(-24, 0), at + Vector2(-22, -28), at + Vector2(-6, -46), at + Vector2(10, -34), at + Vector2(14, 0)]), colors.ink)
	Press.flat(fg, Press.ellipse(at + Vector2(4, -52), 17, 14), colors.ink)
	for x: float in [-7.0, 13.0]:
		Press.flat(fg, [at + Vector2(x - 6, -58), at + Vector2(x, -76), at + Vector2(x + 7, -58)], colors.ink)
		Press.flat(fg, Press.ellipse(at + Vector2(x * 0.7 + 1, -53), 4, 5), colors.second)


# --- Palier 2 : le vélo du facteur -------------------------------------------

func _postman() -> void:
	var speed: float = clock * 300.0
	# Maisons, boîtes aux lettres et route.
	for i in 6:
		var x: float = fposmod(i * 190.0 - speed * 0.35, 1140.0) - 200
		var tall: float = 120 + Press.noise(i) * 60
		form(Press.box(x, g - tall, 128, tall), [colors.main, colors.ink, colors.paper][i % 3], 0.8)
		form([Vector2(x - 14, g - tall), Vector2(x + 64, g - tall - 62), Vector2(x + 142, g - tall)], colors.ink, 0.8)
		var wall: Color = colors.second if i % 3 < 2 else colors.main
		fg.draw_rect(Rect2(x + 18, g - tall + 26, 32, 38), wall)
		fg.draw_rect(Rect2(x + 78, g - tall + 26, 32, 38), wall)
		fg.draw_rect(Rect2(x + 48, g - 62, 34, 62), wall)
	ground(fg)
	for i in 4:
		var x: float = fposmod(i * 260.0 - speed, 1040.0) - 140
		form(Press.box(x, g - 62, 9, 66), colors.ink, 0.3)
		form(Press.smooth([Vector2(x - 20, g - 62), Vector2(x - 20, g - 88), Vector2(x - 8, g - 98), Vector2(x + 26, g - 98), Vector2(x + 34, g - 88), Vector2(x + 34, g - 62)], 3), colors.second, 0.5)
		fg.draw_line(Vector2(x, g + 62), Vector2(x + 90, g + 62), colors.ink, 6, true)
	var at: Vector2 = spot()
	var moving: bool = tempo > 0.0
	var bob: float = sin(clock * 9.0) * 1.5 if moving else 0.0
	# Trois des douze chiens.
	for i in 3:
		var dog: Vector2 = Vector2(at.x - 200 - i * 98 + sin(clock * 1.4 + i) * 16, g + 14 + (i % 2) * 12)
		shadow(dog, 50)
		_dog(dog, 1.0 - i * 0.1, clock * 14.0 + i * 2 if moving else -1.0, [colors.paper, colors.main, colors.ink][i])
	shadow(at + Vector2(10, 6), 150)
	var back: Vector2 = at + Vector2(-86, -50)
	var front: Vector2 = at + Vector2(118, -50)
	var crank: Vector2 = at + Vector2(8, -56)
	var seat: Vector2 = at + Vector2(-26, -190 + bob)
	var bar: Vector2 = at + Vector2(88, -226 + bob)
	for hub: Vector2 in [back, front]:
		fg.draw_arc(hub, 48, 0, TAU, 44, colors.ink, 11, true)
		fg.draw_arc(hub, 48, 0, TAU, 44, colors.paper, 3, true)
		for i in 5:
			var d: Vector2 = Vector2.from_angle(clock * 6.0 + PI * i / 5.0) * 44
			fg.draw_line(hub - d, hub + d, colors.ink, 2, true)
	var turn: float = clock * 4.5
	var pedals: Array[Vector2] = [Vector2.from_angle(turn) * 25, Vector2.from_angle(turn + PI) * 25]
	line([crank, crank + pedals[1]], colors.ink, 8)
	# Sacoche derrière la selle.
	line([back, seat + Vector2(-34, 40), crank], colors.ink, 10)
	var p: Dictionary = pose({"hip": (seat - at) / SCALE + Vector2(4, 134), "lean": 0.42, "head": Vector2(0, 6),
		"ff": (crank + pedals[0] - at) / SCALE + Vector2(-8, -2), "fb": (crank + pedals[1] - at) / SCALE + Vector2(-8, -2),
		"gf": (bar - at) / SCALE, "gb": (bar - at) / SCALE + Vector2(-6, -4)})
	var f: Dictionary = Figure.build(at, SCALE, 1, p, look, false)
	Figure.paint(fg, f, colors, ["arm_b", "wrap_b", "fist_b", "leg_b", "boot_b", "sole_b", "shorts_b"])
	for tube: Array in [[back, crank], [crank, seat], [crank, bar + Vector2(6, 44)], [seat + Vector2(4, 24), bar + Vector2(4, 34)], [bar, bar + Vector2(6, 44), front]]:
		line(PackedVector2Array(tube), colors.ink, 14)
		line(PackedVector2Array(tube), colors.main, 7)
	form(Press.smooth([seat + Vector2(-34, 2), seat + Vector2(28, -2), seat + Vector2(20, 12), seat + Vector2(-26, 16)], 3), colors.ink, 0.4)
	form(Press.smooth([back + Vector2(-44, -92), back + Vector2(36, -92), back + Vector2(42, -34), back + Vector2(-40, -30)], 3), colors.second, 0.7)
	form(Press.box(back.x - 16, back.y - 104, 34, 24), colors.paper, 0.4)
	line([back + Vector2(-42, -72), back + Vector2(-2, -58), back + Vector2(38, -72)], colors.ink, 4)
	Figure.paint(fg, f, colors, ["torso", "mark", "head", "face", "beard", "hair", "shine", "band", "leg_f", "boot_f", "sole_f", "lace", "shorts_f", "stripe", "belt"])
	fg.draw_circle(crank, 13, colors.ink, true, -1.0, true)
	fg.draw_circle(crank, 7, colors.paper, true, -1.0, true)
	line([bar + Vector2(-14, -4), bar, bar + Vector2(20, -8)], colors.ink, 10)
	Figure.paint(fg, f, colors, ["arm_f", "wrap_f", "fist_f"])
	if moving:
		# Le courrier s'envole un peu.
		for i in 3:
			var t: float = fposmod(clock * 0.6 + i / 3.0, 1.0)
			var o: Transform2D = Transform2D(t * 5 + i, back + Vector2(-20 - t * 250, -110 - sin(t * 3) * 70 + i * 12))
			form(o * Press.box(-15, -10, 30, 20), colors.paper, 0.3)
			line(o * PackedVector2Array([Vector2(-15, -10), Vector2(0, 3), Vector2(15, -10)]), colors.ink, 2.5)


func _dog(at: Vector2, s: float, step: float, coat: Color) -> void:
	var run: bool = step >= 0.0
	var hop: float = absf(sin(step)) * 10 if run else 0.0
	var f: Transform2D = Transform2D(sin(step) * 0.08 if run else 0.0, Vector2(s, s), 0.0, at + Vector2(0, -hop))
	for i in 4:
		var x: float = -30.0 + (i / 2) * 48 + (i % 2) * 9
		var swing: float = sin(step + (i / 2) * 2.4 + (i % 2) * 0.7) * 20 if run else 0.0
		line(f * PackedVector2Array([Vector2(x, -34), Vector2(x + swing * 0.3, -18), Vector2(x + swing, -2)]), colors.ink, 11 * s)
	line(f * PackedVector2Array([Vector2(-38, -50), Vector2(-54, -66), Vector2(-52 + sin(clock * 20) * 6, -84)]), colors.ink, 9 * s)
	form(f * Press.smooth([Vector2(-44, -34), Vector2(-40, -58), Vector2(-8, -56), Vector2(24, -64), Vector2(38, -46), Vector2(28, -26), Vector2(-10, -32), Vector2(-34, -24)]), coat, 0.6)
	var bark: float = maxf(0.0, sin(clock * 8.0 + at.x)) * 8 if run else 0.0
	form(f * Press.smooth([Vector2(20, -58), Vector2(30, -84), Vector2(50, -88), Vector2(62, -76), Vector2(84, -72 - bark), Vector2(84, -62 - bark), Vector2(58, -60), Vector2(76, -54 + bark * 0.5), Vector2(70, -47 + bark * 0.5), Vector2(44, -48), Vector2(28, -44)], 3), coat, 0.6)
	Press.flat(fg, f * Press.smooth([Vector2(30, -86), Vector2(42, -88), Vector2(36, -62), Vector2(24, -60)], 3), colors.ink if coat != colors.ink else colors.second)
	Press.flat(fg, f * Press.ellipse(Vector2(56, -76), 3.5, 3.5), colors.ink if coat != colors.ink else colors.paper)
	Press.flat(fg, f * Press.ellipse(Vector2(85, -70 - bark), 5, 5), colors.ink)


# --- Palier 3 : la piscine municipale ----------------------------------------

func _surface() -> float:
	return g - 96


func _baths() -> void:
	bg.draw_rect(Rect2(Vector2.ZERO, size), colors.paper)
	var top: float = _surface() - 90
	for i in 18:
		for k in 8:
			bg.draw_rect(Rect2(i * 44, top - 44 * (k + 1), 44, 44), colors.second, false, 2.5)
			if Press.noise(i * 9 + k) > 0.84:
				Press.fill(bg, Press.box(i * 44 + 3, top - 44 * (k + 1) + 3, 39, 39), Press.dots(colors.second, 0.5))
	# Baies en demi-lune, comme dans toutes les piscines de l'époque.
	for i in 3:
		var c: Vector2 = Vector2(size.x * (0.2 + i * 0.3), top - 84)
		var arch: PackedVector2Array = [c + Vector2(-84, 40), c + Vector2(84, 40)]
		for k in 17:
			arch.append(c + Vector2(cos(PI * k / 16.0) * 84, -sin(PI * k / 16.0) * 96))
		deco(arch, colors.main, 0.9)
		Press.fill(bg, Transform2D(0, Vector2(0.86, 0.86), 0, c * 0.14 + Vector2(0, 4)) * arch, Press.dots(colors.second, 0.5))
		for k in 3:
			bg.draw_line(c + Vector2(0, 38), c + Vector2(cos(PI * (k + 1) / 4.0) * 80, -sin(PI * (k + 1) / 4.0) * 92), colors.ink, 5, true)
	deco(Press.box(-10, top, size.x + 20, 34), colors.main, 0.6)
	bg.draw_rect(Rect2(0, top + 34, size.x, 60), colors.paper)
	Press.fill(bg, Press.box(0, top + 34, size.x, 16), Press.dots(colors.ink, 0.4))
	# Horloge des longueurs.
	bg.draw_rect(Rect2(0, _surface(), size.x, size.y), colors.second)


func _swim() -> void:
	var y: float = _surface()
	var speed: float = clock * 150.0
	var moving: bool = tempo > 0.0
	# Ligne d'eau du fond.
	for i in 17:
		var x: float = fposmod(i * 46.0 - speed, 782.0) - 40
		_float(Vector2(x, y + 12 + sin(x * 0.02 + clock * 2) * 3), Vector2(19, 9), i)
	# Le papi, bonnet et moustache, qui ne se poussera pas.
	var papi: Vector2 = Vector2(size.x * 0.93 + sin(clock * 0.7) * 14, y + 36 + sin(clock * 2.2) * 5)
	var old: Dictionary = {"hair": 0, "face": 2, "shorts": 0, "color": 1, "skin": 0}
	var stroke: float = clock * 2.4
	person(papi + Vector2(-290, 30), pose({"rot": 1.38, "lean": -0.1, "head": Vector2(-8, 8), "gf": Vector2(52 + sin(stroke) * 26, -280), "gb": Vector2(50, -300 + sin(stroke) * 20)}), 1.0, 1.0, old)
	var cap: Vector2 = papi + Vector2(4, -18)
	form(Press.smooth([cap + Vector2(-26, 4), cap + Vector2(-20, -18), cap + Vector2(4, -26), cap + Vector2(26, -12), cap + Vector2(28, 2), cap + Vector2(0, -4)], 4), colors.main, 0.5)
	# Le nageur : crawl, à plat, tête hors de l'eau.
	var c: float = clock * 5.0
	var at: Vector2 = Vector2(size.x * 0.5 - 350, y + 78 + sin(c * 2.0) * 3)
	var arm: Vector2 = Vector2.from_angle(c)
	var p: Dictionary = pose({"rot": 1.3, "lean": -0.12 + sin(c) * 0.05, "head": Vector2(-8, 10), "ff": Vector2(sin(c * 3.0) * 20, 0), "fb": Vector2(-sin(c * 3.0) * 20, 4),
		"gf": Vector2(14, -236) + Vector2(-arm.x * 90, -arm.y * 100), "gb": Vector2(-20, -236) + Vector2(arm.x * 90, arm.y * 100)})
	if not moving:
		# Au bord, il flotte et réfléchit.
		p = pose({"rot": 1.45, "gf": Vector2(30, -336), "gb": Vector2(16, -332), "head": Vector2(-8, 8)})
	var f: Dictionary = Figure.build(at, SCALE, 1, p, look, false)
	Figure.paint(fg, f, colors)
	# L'eau passe devant : trame puis vagues.
	var wave: PackedVector2Array = [Vector2(-10, size.y), Vector2(-10, y + 40)]
	for i in 41:
		var x: float = i * size.x / 40.0
		wave.append(Vector2(x, y + 50 + sin(x * 0.035 + clock * 3.0) * 6 + sin(x * 0.011 - clock * 2.0) * 5))
	wave.append(Vector2(size.x + 10, size.y))
	Press.fill(fg, wave, colors.second)
	Press.fill(fg, wave, Press.dots(colors.ink, 0.16))
	fg.draw_polyline(wave.slice(1, -1), colors.ink, 5, true)
	fg.draw_polyline(Transform2D(0, Vector2(0, 8)) * wave.slice(2, -1), colors.paper, 4, true)
	for i in 9:
		var x: float = fposmod(i * 107.0 - speed * 1.3, size.x + 160) - 80
		var d: float = y + 82 + (i * 37) % 70
		line([Vector2(x, d), Vector2(x + 18, d - 7), Vector2(x + 36, d), Vector2(x + 54, d - 7)], colors.paper, 4)
	for i in 9:
		var x: float = fposmod(i * 92.0 - speed * 1.6, 828.0) - 50
		_float(Vector2(x, size.y - v.margin + 40), Vector2(36, 15), i)
	if moving:
		# Gerbes à l'entrée de la main et aux pieds.
		var dip: float = fposmod(c / TAU + 0.02, 1.0)
		for i in 7:
			var t: float = fposmod(dip + i * 0.05, 1.0)
			var from: Vector2 = Vector2(at.x + 420, y + 46)
			Press.flat(fg, Press.ellipse(from + Vector2(i * 11 - 30, -sin(t * PI) * (34 + i % 3 * 18)), 5, 7), colors.paper)
			var kick: float = fposmod(clock * 2.6 + i * 0.21, 1.0)
			var drop: Vector2 = Vector2(at.x + 8 - i * 9, y + 46 - sin(kick * PI) * (30 + (i % 3) * 22))
			Press.flat(fg, Press.ellipse(drop, 6, 8), colors.paper)
			Press.outline(fg, Press.ellipse(drop, 6, 8), colors.ink, 2)


## Flotteur de ligne d'eau. Trop nombreux pour être modelés à chaque image.
func _float(at: Vector2, radius: Vector2, i: int) -> void:
	Press.fill(fg, Press.ellipse(at + Vector2(-2, 3), radius.x + 2, radius.y + 2, 0, 16), colors.ink)
	Press.fill(fg, Press.ellipse(at, radius.x, radius.y, 0, 16), colors.main if i % 2 else colors.paper)


# --- Palier 4 : le stage en altitude -----------------------------------------

func _peaks() -> void:
	outdoor(230)
	for peak: Array in [[0.12, 330, 250], [0.86, 390, 280], [0.42, 210, 260], [0.66, 180, 200]]:
		var c: Vector2 = Vector2(size.x * peak[0], g - peak[1])
		var w: float = peak[2]
		Press.flat(bg, [c, Vector2(c.x + w, g + 60), Vector2(c.x - w, g + 60)], colors.ink)
		var k: float = 0.3
		Press.flat(bg, [c, c + Vector2(w, peak[1] + 60) * k, c + Vector2(w * 0.16, peak[1] * 0.22), c + Vector2(w * 0.05, peak[1] * 0.38), c + Vector2(-w * 0.1, peak[1] * 0.24), c + Vector2(-w, peak[1] + 60) * Vector2(k * 0.9, k * 0.9)], colors.paper)
		Press.fill(bg, [c, c + Vector2(-w, peak[1] + 60) * k * 0.9, c + Vector2(-w * 0.1, peak[1] * 0.24)], Press.dots(colors.main, 0.4))


func _altitude() -> void:
	var speed: float = clock * 170.0
	var at: Vector2 = spot()
	# Le sentier monte vers la droite ; tout défile le long de la pente.
	var slope: float = -0.16
	var on_path: Callable = func(x: float, below: float = 0.0) -> Vector2: return Vector2(x, at.y + (x - at.x) * slope + below)
	var snow: PackedVector2Array = [Vector2(-10, size.y + 10)]
	for i in 25:
		var x: float = i * (size.x + 20) / 24.0 - 10
		snow.append(on_path.call(x, -10 + sin((x + speed) * 0.045) * 3))
	snow.append(Vector2(size.x + 10, size.y + 10))
	Press.fill(fg, snow, colors.paper)
	Press.fill(fg, Transform2D(0, Vector2(0, 58)) * snow, Press.dots(colors.second, 0.4))
	fg.draw_polyline(snow.slice(1, -1), colors.ink, 6, true)
	for i in 3:
		var x: float = fposmod(i * 340.0 - speed, 1020.0) - 150
		var o: Vector2 = on_path.call(x, -8)
		if i == 0:
			form(Press.box(o.x - 6, o.y - 120, 12, 122), colors.ink, 0.4)
			form([o + Vector2(-88, -146), o + Vector2(66, -146), o + Vector2(94, -122), o + Vector2(66, -98), o + Vector2(-88, -98)], colors.main, 0.6)
			words(fg, o + Vector2(-8, -122), Data.equipment.signs.stay, 27, colors.paper, 140)
		else:
			form(Press.smooth([o + Vector2(-44, 6), o + Vector2(-36, -24), o + Vector2(-6, -42), o + Vector2(28, -30), o + Vector2(46, 6)], 3), colors.ink, 0.8)
			Press.flat(fg, Press.smooth([o + Vector2(-34, -24), o + Vector2(-6, -42), o + Vector2(28, -30), o + Vector2(8, -24), o + Vector2(-10, -28)], 3), colors.paper)
	var moving: bool = tempo > 0.0
	_yak(on_path.call(at.x - 236 + sin(clock * 0.8) * 10), clock * 6.0 if moving else 0.0, slope)
	if not moving:
		person(at, idle_pose())
		return
	var c: float = clock * 8.0
	var p: Dictionary = run_pose(c, 0.42, 0.9)
	p.ff.y += p.ff.x * slope
	p.fb.y += p.fb.x * slope
	var f: Dictionary = person(at, p)
	# Bonnet à pompon.
	var h: Vector2 = f.points.head
	form(Press.smooth([h + Vector2(-32, -6), h + Vector2(-30, -34), h + Vector2(-4, -54), h + Vector2(24, -44), h + Vector2(34, -18), h + Vector2(2, -18)], 4), colors.main, 0.5)
	form(Press.smooth([h + Vector2(-34, 0), h + Vector2(-32, -14), h + Vector2(2, -28), h + Vector2(36, -24), h + Vector2(36, -12), h + Vector2(2, -14)], 3), colors.paper, 0.3)
	form(Press.ellipse(h + Vector2(-8, -60), 12, 12), colors.paper, 0.3)
	for i in 3:
		var t: float = fposmod(clock * 1.1 + i / 3.0, 1.0)
		var o: Vector2 = h + Vector2(46 + t * 30 - t * 90, -4 - t * 34)
		Press.outline(fg, Press.ellipse(o, 6 + t * 13, 5 + t * 10), colors.paper, 5 * (1 - t) + 1)
	for i in 16:
		var q: Vector2 = Vector2(fposmod(Press.noise(i) * 800 - clock * (150 + i * 9), size.x), fposmod(Press.noise(i + 50) * 600 + clock * (60 + i * 5), g))
		fg.draw_circle(q, 3.0 + (i % 3), colors.paper, true, -1.0, true)


func _yak(at: Vector2, step: float, slope: float) -> void:
	var f: Transform2D = Transform2D(slope, at + Vector2(0, -absf(sin(step)) * 4))
	for i in 4:
		var x: float = -58.0 + (i / 2) * 84 + (i % 2) * 16
		line(f * PackedVector2Array([Vector2(x, -50), Vector2(x + sin(step + i * 1.7) * 13, -2)]), colors.ink, 16)
	form(f * Press.smooth([Vector2(-84, -56), Vector2(-88, -104), Vector2(-54, -128), Vector2(10, -132), Vector2(46, -150), Vector2(70, -120), Vector2(60, -66), Vector2(52, -26), Vector2(38, -44), Vector2(24, -22), Vector2(6, -42), Vector2(-14, -20), Vector2(-32, -42), Vector2(-52, -20), Vector2(-66, -42)], 4), colors.main, 0.9)
	line(f * PackedVector2Array([Vector2(-84, -98), Vector2(-104, -80), Vector2(-100, -46)]), colors.ink, 10)
	# Un fromage par flanc.
	form(f * Press.ellipse(Vector2(-22, -92), 32, 30), colors.second, 0.6)
	Press.flat(fg, f * PackedVector2Array([Vector2(-22, -92), Vector2(12, -106), Vector2(14, -84)]), colors.ink)
	for hole: Vector2 in [Vector2(-34, -102), Vector2(-28, -80), Vector2(-14, -110)]:
		Press.flat(fg, f * Press.ellipse(hole, 4.5, 4.5), colors.ink)
	var h: Transform2D = f * Transform2D(sin(step * 0.5) * 0.06, Vector2(78, -112))
	form(h * Press.smooth([Vector2(-6, -24), Vector2(-14, -52), Vector2(4, -68), Vector2(4, -48), Vector2(12, -24)], 3), colors.paper, 0.4)
	form(h * Press.smooth([Vector2(-24, -20), Vector2(4, -30), Vector2(28, -14), Vector2(46, 14), Vector2(38, 32), Vector2(16, 28), Vector2(-14, 24)]), colors.main, 0.7)
	form(h * Press.ellipse(Vector2(36, 20), 14, 12), colors.paper, 0.4)
	Press.flat(fg, h * Press.ellipse(Vector2(12, -4), 4, 5), colors.ink)
	Press.flat(fg, h * Press.smooth([Vector2(-12, -26), Vector2(12, -30), Vector2(20, -12), Vector2(6, -14), Vector2(-4, -8)], 3), colors.ink)


# --- Palier 5 : le caisson hypoxique -----------------------------------------

func _pod() -> void:
	var c: Vector2 = Vector2(size.x * 0.5, g - 148)
	var breath: float = sin(clock * 2.2)
	shadow(Vector2(c.x, g + 26), 290)
	for x: float in [-190.0, 150.0]:
		form([Vector2(c.x + x, c.y + 90), Vector2(c.x + x + 44, c.y + 90), Vector2(c.x + x + 64, g + 26), Vector2(c.x + x - 20, g + 26)], colors.ink, 0.8)
	var shell: PackedVector2Array = Press.smooth([c + Vector2(-300, 40), c + Vector2(-286, -56), c + Vector2(-210, -116), c + Vector2(0, -132), c + Vector2(210, -116), c + Vector2(286, -56), c + Vector2(300, 40), c + Vector2(240, 104), c + Vector2(0, 114), c + Vector2(-240, 104)], 6)
	form(shell, colors.paper, 1.1)
	var glass: PackedVector2Array = Press.smooth([c + Vector2(-262, 34), c + Vector2(-246, -46), c + Vector2(-190, -90), c + Vector2(0, -102), c + Vector2(190, -90), c + Vector2(246, -46), c + Vector2(262, 34), c + Vector2(0, 44)], 6)
	Press.flat(fg, glass, colors.ink)
	Press.fill(fg, glass, Press.dots(colors.second, 0.35))
	form(Press.smooth([c + Vector2(-250, 46), c + Vector2(-240, 18), c + Vector2(240, 22), c + Vector2(250, 46)], 4), colors.main, 0.6)
	form(Press.smooth([c + Vector2(-232, 20), c + Vector2(-226, -8), c + Vector2(-140, -6), c + Vector2(-134, 22)], 4), colors.paper, 0.6)
	# Il dort, donc il travaille.
	var p: Dictionary = pose({"rot": -1.5, "lean": 0.02 + breath * 0.015, "head": Vector2(-6, 0), "gf": Vector2(38 + breath * 3, -196), "gb": Vector2(30 + breath * 3, -206), "ff": Vector2(8, 0), "fb": Vector2(-10, 0)})
	var f: Dictionary = person(c + Vector2(176, 0), p)
	var h: Vector2 = f.points.face
	form(Press.smooth([h + Vector2(-14, -16), h + Vector2(8, -18), h + Vector2(14, 0), h + Vector2(6, 14), h + Vector2(-16, 12)], 3), colors.second, 0.4)
	cable([h + Vector2(0, -14), h + Vector2(10, -44), h + Vector2(60, -58), h + Vector2(120, -74), h + Vector2(150, -96)], 6)
	# Reflets de la vitre.
	for i in 2:
		line([c + Vector2(110 + i * 34, -84), c + Vector2(60 + i * 34, -10)], colors.paper, 9 - i * 4)
	Press.outline(fg, glass, colors.ink, 6)
	for i in 9:
		fg.draw_circle(c + Vector2(-240 + i * 60, 78), 5, colors.ink, true, -1.0, true)
	form(Press.box(c.x - 64, c.y + 56, 128, 42), colors.ink, 0.5)
	words(fg, c + Vector2(0, 77), "%d m" % (int(6500 + breath * 400) / 10 * 10), 32, colors.main)
	# Tuyaux, manomètre et bulles de sommeil.
	cable([c + Vector2(-210, -112), c + Vector2(-226, -190), c + Vector2(-190, -250), c + Vector2(-196, -380)], 12)
	cable([c + Vector2(210, -112), c + Vector2(226, -190), c + Vector2(190, -250), c + Vector2(196, -380)], 12)
	var dial: Vector2 = c + Vector2(218, -186)
	form(Press.ellipse(dial, 32, 32), colors.paper, 0.6)
	fg.draw_line(dial, dial + Vector2.from_angle(-1.6 + breath * 0.8) * 24, colors.main, 5, true)
	if tempo > 0.0:
		for i in 3:
			var t: float = fposmod(clock * 0.3 + i / 3.0, 1.0)
			words(fg, c + Vector2(-150 + t * 60 + sin(t * 7) * 12, -124 - t * 160), "Z", int(26 + t * 40), colors.ink)


# --- Palier 6 : marathon martien ---------------------------------------------

func _mars() -> void:
	bg.draw_rect(Rect2(Vector2.ZERO, size), colors.ink)
	for i in 60:
		bg.draw_circle(Vector2(Press.noise(i) * size.x, Press.noise(i + 100) * g * 0.8), 1.2 + Press.noise(i + 200) * 1.8, colors.paper, true, -1.0, true)
	var c: Vector2 = Vector2(spot().x, g - 190)
	bg.draw_circle(c, 196, colors.second, true, -1.0, true)
	for i in 3:
		bg.draw_arc(c, 210 + i * 13, 0, TAU, 90, colors.second, 4.5 - i * 1.3, true)
	# La Terre, prochain ravitaillement.
	var earth: Vector2 = Vector2(size.x * 0.87, 92)
	deco(Press.ellipse(earth, 40, 40, 0, 40), colors.paper, 0.9)
	for land: Array in [[-12, -10, 15, 11], [14, 8, 11, 15], [-14, 20, 9, 6]]:
		Press.flat(bg, Press.smooth(Press.ellipse(earth + Vector2(land[0], land[1]), land[2], land[3], 0.4, 7), 3), colors.main)
	Press.flat(bg, Press.ellipse(Vector2(size.x * 0.1, 130), 17, 15), colors.paper)


func _mars_run() -> void:
	var speed: float = clock * 250.0
	for layer in 2:
		var hills: PackedVector2Array = [Vector2(-10, size.y)]
		for i in 31:
			var x: float = i * size.x / 29.0 - 10
			var u: float = x + speed * (0.12 + layer * 0.2)
			hills.append(Vector2(x, g - 74 + layer * 44 - sin(u * 0.011) * 36 - sin(u * 0.037 + 2) * 12))
		hills.append(Vector2(size.x + 20, size.y))
		Press.fill(fg, hills, colors.main)
		Press.fill(fg, hills, Press.dots(colors.ink, 0.5 - layer * 0.3))
		fg.draw_polyline(hills.slice(1, -1), colors.ink, 5, true)
	fg.draw_rect(Rect2(0, g - 6, size.x, size.y), colors.main)
	fg.draw_rect(Rect2(0, g - 8, size.x, 5), colors.ink)
	Press.fill(fg, Press.box(0, g + 44, size.x, 200), Press.dots(colors.ink, 0.3))
	for i in 4:
		var x: float = fposmod(i * 230.0 - speed, 920.0) - 90
		var y: float = g + 14 + (i % 2) * 58
		Press.flat(fg, Press.ellipse(Vector2(x, y), 46, 10), colors.ink)
		Press.flat(fg, Press.ellipse(Vector2(x + 4, y + 3), 38, 6), colors.main)
	# Poteau indicateur, très optimiste.
	var post: float = fposmod(620.0 - speed, 1500.0) - 260
	form(Press.box(post, g - 150, 14, 156), colors.paper, 0.4)
	form([Vector2(post - 104, g - 196), Vector2(post + 122, g - 196), Vector2(post + 154, g - 168), Vector2(post + 122, g - 140), Vector2(post - 104, g - 140)], colors.paper, 0.6)
	words(fg, Vector2(post + 14, g - 168), Data.equipment.signs.refuel, 28, colors.ink, 206)
	# Petit robot qui porte l'eau, derrière lui.
	var at: Vector2 = spot()
	var rover: Vector2 = Vector2(at.x - 206 + sin(clock * 0.9) * 12, g + 22 - absf(sin(clock * 7)) * 3)
	shadow(rover + Vector2(0, 2), 70)
	form(Press.smooth([rover + Vector2(-54, -28), rover + Vector2(-50, -62), rover + Vector2(42, -62), rover + Vector2(54, -28)], 3), colors.paper, 0.7)
	line([rover + Vector2(24, -60), rover + Vector2(28, -104)], colors.ink, 7)
	form(Press.smooth([rover + Vector2(8, -104), rover + Vector2(8, -128), rover + Vector2(56, -128), rover + Vector2(56, -104)], 4), colors.second, 0.5)
	fg.draw_circle(rover + Vector2(44, -116), 7, colors.ink, true, -1.0, true)
	for i in 2:
		form(Press.smooth([rover + Vector2(-36 + i * 24, -62), rover + Vector2(-36 + i * 24, -86), rover + Vector2(-31 + i * 24, -96), rover + Vector2(-23 + i * 24, -96), rover + Vector2(-18 + i * 24, -86), rover + Vector2(-18 + i * 24, -62)], 3), colors.main, 0.4)
	for i in 3:
		fg.draw_circle(rover + Vector2(-38 + i * 38, -16), 17, colors.ink, true, -1.0, true)
		fg.draw_circle(rover + Vector2(-38 + i * 38, -16), 7, colors.paper, true, -1.0, true)
	# Pesanteur légère : longs bonds au ralenti.
	var moving: bool = tempo > 0.0
	var c: float = clock * 5.0
	var air: float = absf(sin(c)) * 46 if moving else 0.0
	shadow(at + Vector2(6, 4), 110 - air * 0.8)
	var p: Dictionary = run_pose(c, 0.26, 1.15) if moving else idle_pose()
	if moving:
		p.hip.y = 4
	var up: Vector2 = at - Vector2(0, air)
	var pack: Vector2 = up + Vector2(-34, -216) * SCALE
	form(Press.smooth([pack + Vector2(-26, -44), pack + Vector2(12, -50), pack + Vector2(20, 52), pack + Vector2(-18, 56)], 4), colors.paper, 0.8)
	var f: Dictionary = person(up, p)
	var h: Vector2 = f.points.head + Vector2(3, -2)
	cable([pack + Vector2(-6, -44), pack + Vector2(-4, -76), h + Vector2(-44, 22)], 6)
	Press.fill(fg, Press.ellipse(h, 53, 53, 0, 40), Press.dots(colors.paper, 0.14))
	Press.outline(fg, Press.ellipse(h, 53, 53, 0, 40), colors.ink, 9)
	Press.outline(fg, Press.ellipse(h, 53, 53, 0, 40), colors.paper, 4)
	fg.draw_arc(h, 42, -1.3, -0.4, 14, colors.paper, 6, true)
	form(Press.smooth([h + Vector2(-36, 40), h + Vector2(0, 50), h + Vector2(36, 38), h + Vector2(34, 54), h + Vector2(0, 64), h + Vector2(-36, 56)], 3), colors.main, 0.5)
