extends CrowdView
## C. Les trognes du premier rang : peu de monde, mais de vrais personnages.

const CAST: Array[String] = ["mamie", "photo", "punk", "saucisson", "cigare", "photo", "diva", "gamin", "dormeur"]
const PLACES: Array[float] = [52, 206, 322, 470, 640, 800, 948, 1066, 1226]

var _stars: Array[Dictionary] = []
var _back: Control


func _ready() -> void:
	# Derrière, une foule en silhouettes.
	for row in 5:
		for i in 34:
			var s: int = i * 31 + row * 171
			var x: float = i * 40 - 10 + row * 13
			if Press.noise(s) < fill() * 1.02:
				people.append({"at": Vector2(x, 126 + row * 38 - Press.noise(s + 2) * 14.0), "g": 13.0 + row * 1.5, "s": s, "side": side_of(x, s), "row": row})
	for i in CAST.size():
		var here: bool = Press.noise(i * 7 + 2) < fill() * 1.2
		if fill() < 0.05:
			here = i in [0, 8]
		if here:
			_stars.append({"at": Vector2(PLACES[i], 304 - 14 * Press.noise(i + 60)), "g": 42.0, "s": i, "side": side_of(PLACES[i], i), "who": CAST[i], "row": 9})
	if fill() < 0.05:
		_stars[0].at = Vector2(222, 300)
		_stars[0].side = 0
		_stars[1].at = Vector2(1050, 304)
		_stars[1].side = 1
	for row in 5:
		crowd_layer(_draw_back.bind(row))
	for i in _stars.size():
		crowd_layer(_draw_star.bind(i))
	if fill() < 0.05:
		people.assign(_stars)


func _draw() -> void:
	super()
	if fill() < 0.05:
		for i in 14:
			var p: Vector2 = Vector2(i * 98 - 20, 430)
			_draw_chair(self, p, 0)


func _draw_back(row: int) -> void:
	for q: Dictionary in people:
		if q.row == row:
			CrowdPeople.bust(layers[row], q.at, q.g, q.s, colors, colors.main if row < 3 else colors.second, colors.ink, 0.8 * fill(), 6.0)


func flash_spot() -> Vector2:
	var press: Array = _stars.filter(func(q: Dictionary) -> bool: return q.who == "photo")
	if not press.is_empty() and randf() < 0.3:
		var q: Dictionary = press[randi() % press.size()]
		return q.at + Vector2(1.1 * 26.0, 14 - 1.55 * 26.0)
	return super()


func flash_size(spot: Vector2) -> float:
	return 2.6 if spot.y > 296.0 else 1.0


func move_crowd() -> void:
	for i in layers.size():
		var k: float = 1.0 if i < 5 else 1.6
		layers[i].position.y = -absf(sin(clock * (2.6 + _fervor * 3.0) + i * 1.3)) * k * (1.0 + 3.0 * fill() + 9.0 * _fervor)
		if i >= 5 and _stars[i - 5].who == "dormeur":
			layers[i].position.y = sin(clock * 1.4) * 4.0


func _draw_star(i: int) -> void:
	var ci: Control = layers[i + 5]
	var q: Dictionary = _stars[i]
	var c: Poster = colors
	var g: float = q.g
	var p: Vector2 = q.at
	var skin: Color = c.paper if i % 2 == 0 else c.second
	var coat: Color = {"mamie": c.main, "photo": c.ink, "punk": c.ink, "saucisson": c.paper, "cigare": c.ink, "diva": c.main, "gamin": c.second, "dormeur": c.main}[q.who]
	if q.who in ["punk", "gamin"]:
		CrowdPeople.arm(ci, p, g, 1.0, c, skin, coat, 5.0)
	var body: PackedVector2Array = Press.smooth([p + Vector2(-1.75, 6.5) * g, p + Vector2(-1.6, 1.75) * g, p + Vector2(-0.6, 1.05) * g, p + Vector2(0.6, 1.05) * g, p + Vector2(1.6, 1.75) * g, p + Vector2(1.75, 6.5) * g])
	Press.form(ci, body, coat, c, 1.0)
	_clothes(ci, q.who, p, g)
	# Cheveux de derrière.
	match q.who:
		"diva":
			Press.form(ci, Press.ellipse(p + Vector2(0, -0.2) * g, g * 1.6, g * 1.6), c.ink, c, 1.0)
		"mamie":
			Press.form(ci, Press.ellipse(p + Vector2(0, -1.45) * g, g * 0.55, g * 0.5), c.paper, c, 0.6)
			Press.form(ci, Press.ellipse(p + Vector2(0, -0.3) * g, g * 1.15, g * 1.15), c.paper, c, 0.6)
		"punk":
			for k in 5:
				var a: float = -PI / 2 + (k - 2) * 0.26
				Press.form(ci, [p + Vector2.from_angle(a - 0.16) * g, p + Vector2.from_angle(a) * g * 2.4, p + Vector2.from_angle(a + 0.16) * g], c.second, c, 0.5)
	Press.form(ci, Press.ellipse(p, g * 0.92, g * 1.12), skin, c, 0.9)
	for a: float in [-1.0, 1.0]:
		var eye: Vector2 = p + Vector2(a * 0.36, -0.08) * g
		match q.who:
			"cigare", "diva":
				Press.flat(ci, Press.ellipse(eye, g * 0.32, g * 0.25), c.ink)
				ci.draw_line(eye + Vector2(-7, -3), eye + Vector2(0, -6), c.paper, 2.5, true)
			"dormeur":
				ci.draw_arc(eye, g * 0.18, 0.2, PI - 0.2, 10, c.ink, 4.0, true)
			"photo":
				pass
			_:
				Press.flat(ci, Press.ellipse(eye, g * 0.2, g * 0.24), c.paper)
				Press.outline(ci, Press.ellipse(eye, g * 0.2, g * 0.24), c.ink, 2.5)
				Press.flat(ci, Press.ellipse(eye + Vector2(signf(size.x * 0.5 - p.x) * 3, 1), g * 0.1, g * 0.12), c.ink)
				if q.who == "mamie":
					ci.draw_arc(eye, g * 0.32, 0, TAU, 20, c.ink, 3.0, true)
	Press.flat(ci, Press.smooth([p + Vector2(-0.12, 0.1) * g, p + Vector2(0.12, 0.1) * g, p + Vector2(0.2, 0.34) * g, p + Vector2(-0.2, 0.34) * g], 3), c.ink)
	Press.flat(ci, Press.smooth([p + Vector2(-0.07, 0.02) * g, p + Vector2(0.07, 0.02) * g, p + Vector2(0.13, 0.27) * g, p + Vector2(-0.13, 0.27) * g], 3), skin)
	var mouth: Vector2 = p + Vector2(0, 0.68) * g
	match q.who:
		"punk", "gamin", "saucisson":
			CrowdPeople.grin(ci, mouth - Vector2(0, g * 0.18), g * 0.42, c)
		"dormeur":
			Press.flat(ci, Press.ellipse(mouth, g * 0.13, g * 0.16), c.ink)
			for k in 3:
				ci.draw_string(Poster.FONT, p + Vector2(1.1 + k * 0.45, -1.0 - k * 0.6) * g, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, 26 + k * 9, c.ink)
		"diva":
			Press.flat(ci, Press.ellipse(mouth, g * 0.26, g * 0.14), c.main)
		_:
			ci.draw_arc(mouth + Vector2(0, -8), g * 0.3, 0.3, PI - 0.3, 12, c.ink, 4.0, true)
	match q.who:
		"saucisson", "dormeur":
			Press.flat(ci, Press.smooth([p + Vector2(-0.75, 0.6) * g, p + Vector2(0, 0.3) * g, p + Vector2(0.75, 0.6) * g, p + Vector2(0, 0.52) * g]), c.ink)
			Press.form(ci, Press.ellipse(p + Vector2(0.15, -0.95) * g, g * 1.25, g * 0.42, -0.15), c.main if q.who == "saucisson" else c.ink, c, 0.7)
		"photo":
			_fedora(ci, p, g)
			Press.form(ci, Press.box(p.x + g * 0.3, p.y - g * 1.5, g * 0.5, g * 0.42), c.paper, c, 0.3)
			for a: float in [-1.0, 1.0]:
				Press.form(ci, Figure.limb(p + Vector2(a * 1.4, 2.4) * g, p + Vector2(a * 0.75, 0.5) * g, [[0.0, g * 0.36, g * 0.36], [1.0, g * 0.26, g * 0.26]], 1.0), c.ink, c, 0.6)
			CrowdPeople.camera(ci, p + Vector2(0, 14), 26, c)
		"cigare":
			_fedora(ci, p, g)
			Press.form(ci, Press.box(mouth.x + 4, mouth.y - 5, g * 0.9, 11), c.main, c, 0.3)
			Press.flat(ci, Press.box(mouth.x + 4 + g * 0.9, mouth.y - 5, 8, 11), c.paper)
			Press.form(ci, [p + Vector2(-0.25, 1.2) * g, p + Vector2(0.25, 1.2) * g, p + Vector2(0.4, 2.6) * g, p + Vector2(0, 3) * g, p + Vector2(-0.4, 2.6) * g], c.main, c, 0.5)
		"gamin":
			Press.form(ci, Press.smooth([p + Vector2(-1.0, -0.4) * g, p + Vector2(-0.8, -1.3) * g, p + Vector2(0.6, -1.35) * g, p + Vector2(1.0, -0.4) * g]), c.main, c, 0.6)
			Press.form(ci, Press.ellipse(p + Vector2(0.4, -0.45) * g, g * 1.1, g * 0.16), c.main, c, 0.4)
		"mamie":
			# Le tricot ne s'arrête jamais.
			Press.form(ci, Press.box(p.x - g * 0.7, p.y + g * 2.1, g * 1.4, g * 1.5), c.second, c, 0.7)
			for a: float in [-1.0, 1.0]:
				Press.outline(ci, [p + Vector2(a * 1.25, 1.3) * g, p + Vector2(-a * 0.4, 2.3) * g, p + Vector2(a * 1.25, 1.3) * g], c.ink, 7.0)
				Press.form(ci, Press.ellipse(p + Vector2(a * 0.75, 2.05) * g, g * 0.32, g * 0.3), skin, c, 0.5)
		"diva":
			Press.form(ci, Press.ellipse(p + Vector2(0, -1.0) * g, g * 1.05, g * 0.5), c.ink, c, 0.8)
			for k in 5:
				Press.form(ci, Press.ellipse(p + Vector2((k - 2) * 0.27, 1.35 + 0.12 * (2 - absi(k - 2))) * g, 6, 6), c.paper, c, 0.3)


func _fedora(ci: Control, p: Vector2, g: float) -> void:
	Press.form(ci, [p + Vector2(-0.85, -1.75) * g, p + Vector2(0.8, -1.85) * g, p + Vector2(0.95, -0.6) * g, p + Vector2(-0.95, -0.6) * g], colors.ink, colors, 0.7)
	Press.flat(ci, [p + Vector2(-0.93, -1.0) * g, p + Vector2(0.93, -1.02) * g, p + Vector2(0.95, -0.68) * g, p + Vector2(-0.95, -0.68) * g], colors.main)
	Press.form(ci, Press.ellipse(p + Vector2(0, -0.58) * g, g * 1.55, g * 0.2), colors.ink, colors, 0.6)


## Ce que chacun porte et tient.
func _clothes(ci: Control, who: String, p: Vector2, g: float) -> void:
	var c: Poster = colors
	match who:
		"punk":
			Press.flat(ci, [p + Vector2(-0.4, 1.2) * g, p + Vector2(0.4, 1.2) * g, p + Vector2(0.25, 4) * g, p + Vector2(-0.25, 4) * g], c.main)
			for k in 8:
				Press.flat(ci, Press.ellipse(p + Vector2(-1.2 + (k % 4) * 0.2 + (1.8 if k > 3 else 0.0), 1.75 - 0.06 * (k % 4)) * g, 3.5, 3.5, 0.0, 8), c.paper)
		"saucisson":
			for k in 5:
				Press.flat(ci, Press.box(p.x - g * 1.55, p.y + g * (1.9 + k * 0.5), g * 3.1, g * 0.2), c.main)
			ci.draw_set_transform(p + Vector2(-0.9, 2.1) * g, -0.5)
			Press.form(ci, Press.ellipse(Vector2.ZERO, g * 1.0, g * 0.36), c.second, c, 0.7)
			Press.flat(ci, Press.box(-g * 0.8, -3, g * 1.6, 6), c.main)
			ci.draw_set_transform(Vector2.ZERO)
			Press.form(ci, Press.ellipse(p + Vector2(-0.7, 2.35) * g, g * 0.34, g * 0.32), c.paper, c, 0.5)
		"cigare":
			Press.flat(ci, [p + Vector2(-0.5, 1.2) * g, p + Vector2(0.5, 1.2) * g, p + Vector2(0, 3.2) * g], c.paper)
		"diva":
			for k in 9:
				Press.flat(ci, Press.ellipse(p + Vector2(-1.1 + (k % 3) * 1.1, 2.3 + (k / 3) * 0.7) * g, 6, 6, 0.0, 10), c.paper)
		"gamin":
			Press.flat(ci, Press.box(p.x - 3, p.y + g * 1.3, 6, g * 3), c.ink)
			Press.form(ci, Press.box(p.x + g * 1.82, p.y - g * 4.0, 6, g * 2.4), c.ink, c, 0.3)
			Press.form(ci, [p + Vector2(1.95, -4.0) * g, p + Vector2(3.5, -3.6) * g, p + Vector2(1.95, -3.0) * g], c.main, c, 0.6)
		"dormeur":
			ci.draw_set_transform(p + Vector2(0, 2.7) * g, 0.08)
			Press.form(ci, Press.box(-g * 1.15, -g * 0.8, g * 2.3, g * 1.7), c.paper, c, 0.8)
			ci.draw_string(Poster.FONT, Vector2(-g * 0.95, -g * 0.15), "Gazette", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, c.ink)
			for k in 4:
				ci.draw_rect(Rect2(-g * 0.95, g * (0.05 + k * 0.18), g * 1.9, 3), c.ink)
			ci.draw_set_transform(Vector2.ZERO)
