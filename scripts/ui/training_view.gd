class_name TrainingView
extends Control
## Affiche d'entraînement : décor, matériel et animation selon la stat et le palier.

var colors: Poster
var look: Dictionary = {}
var stat: String = "force"
var tier: int = 1
## 1 en pleine forme, moins en récupération, 0 quand le plafond est atteint.
var tempo: float = 1.0
var clock: float = 0.0

const SIZE: float = 1.02


func _init() -> void:
	clip_contents = true


func _process(delta: float) -> void:
	clock += delta * tempo
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), colors.paper)
	var ground: float = size.y - 70.0
	_burst(Vector2(size.x * 0.5, ground - 190.0))
	match "%s%d" % [stat, tier]:
		"force1": _market(ground)
		"force2": _woodcutting(ground)
		"vitesse1": _chickens(ground)
		"vitesse2": _rope(ground)
		_: _shadow_boxing(ground)
	draw_rect(Rect2(Vector2.ZERO, size), colors.ink, false, 6.0)


func _burst(center: Vector2) -> void:
	var rays: int = 14
	for i in rays:
		var a: float = TAU * i / rays + 0.1
		var b: float = a + TAU / rays * 0.5
		draw_colored_polygon([center, center + Vector2.from_angle(a) * 900, center + Vector2.from_angle(b) * 900], colors.second)


func _floor(ground: float, color: Color) -> void:
	draw_rect(Rect2(0, ground, size.x, size.y - ground), color)


func _idle_pose() -> Dictionary:
	var p: Dictionary = Figure.pose("stand")
	p.hip = Vector2(0, sin(Time.get_ticks_msec() * 0.002) * 2.0)
	return p


# --- Force -------------------------------------------------------------------

func _market(ground: float) -> void:
	_floor(ground, colors.ink)
	# Étal du maraîcher : store rayé et cageots.
	var left: float = size.x * 0.05
	draw_rect(Rect2(left + 10, ground - 300, 10, 300), colors.ink)
	draw_rect(Rect2(left + 220, ground - 300, 10, 300), colors.ink)
	for i in 6:
		var x: float = left - 6 + i * 42
		var c: Color = colors.main if i % 2 == 0 else colors.paper
		draw_rect(Rect2(x, ground - 340, 42, 58), c)
		draw_circle(Vector2(x + 21, ground - 282), 21, c, true, -1.0, true)
	draw_rect(Rect2(left - 6, ground - 344, 252, 8), colors.ink)
	for i in 2:
		_crate(Vector2(left + 24 + i * 100, ground - 66))
	_crate(Vector2(left + 70, ground - 132))
	for i in 3:
		_sack(Vector2(size.x * 0.84 + (i % 2) * 48 - i * 14, ground - 30 - (i / 2) * 58), 1.0, colors.paper)
	var at: Vector2 = Vector2(size.x * 0.55, ground)
	if tempo <= 0.0:
		_sack(at + Vector2(90, -30), 1.0, colors.main)
		Figure.draw(self, at, SIZE, 1, _idle_pose(), look, colors, false)
		return
	var lift: float = smoothstep(-0.55, 0.75, sin(clock * 2.6))
	var p: Dictionary = Figure.pose("stand")
	p.merge({"hip": Vector2(-10, 44).lerp(Vector2(0, 0), lift), "lean": lerpf(0.62, -0.05, lift), "ff": Vector2(34, 0), "fb": Vector2(-34, 0),
		"gf": Vector2(72, -118).lerp(Vector2(38, -330), lift), "gb": Vector2(44, -112).lerp(Vector2(-22, -330), lift)}, true)
	var middle: Vector2 = Vector2(p.gf + p.gb) * 0.5
	_sack(at + (middle + Vector2(8, lerpf(0.0, -34.0, lift))) * SIZE, 1.15, colors.main)
	Figure.draw(self, at, SIZE, 1, p, look, colors, false)


func _crate(at: Vector2) -> void:
	draw_rect(Rect2(at, Vector2(90, 64)), colors.paper)
	draw_rect(Rect2(at, Vector2(90, 64)), colors.ink, false, 4)
	for k in 2:
		draw_line(at + Vector2(0, 22 + k * 21), at + Vector2(90, 22 + k * 21), colors.ink, 4)
	for k in 4:
		draw_circle(at + Vector2(14 + k * 21, -3), 11, colors.main, true, -1.0, true)


func _sack(at: Vector2, s: float, color: Color) -> void:
	var shape: PackedVector2Array = []
	for v: Vector2 in [Vector2(-46, 26), Vector2(-54, 4), Vector2(-40, -22), Vector2(-10, -28), Vector2(28, -26), Vector2(48, -30),
			Vector2(58, -38), Vector2(60, -14), Vector2(50, 2), Vector2(50, 24), Vector2(30, 32), Vector2(-24, 32)]:
		shape.append(at + v * s)
	Figure._shape(self, shape, color, colors.ink, 2.5)
	draw_line(at + Vector2(46, -30) * s, at + Vector2(48, -4) * s, colors.ink, 4)
	for k in 3:
		draw_circle(at + Vector2(-24 + k * 20, 4 + (k % 2) * 8) * s, 3.5, colors.ink)


func _woodcutting(ground: float) -> void:
	# Lisière de sapins, tas de bûches, souche.
	for i in 7:
		var x: float = size.x * (0.02 + i * 0.165)
		var tall: float = 300.0 + (i * 83 % 5) * 26
		for k in 3:
			var y: float = ground - tall * (0.25 + 0.25 * k)
			var half: float = 74.0 - k * 17
			draw_colored_polygon([Vector2(x - half, y), Vector2(x, y - tall * 0.42), Vector2(x + half, y)], colors.ink if i % 2 == 0 else colors.second)
		draw_rect(Rect2(x - 7, ground - tall * 0.26, 14, tall * 0.26), colors.ink)
	_floor(ground, colors.ink)
	for row in 3:
		for k in 4 - row:
			var c: Vector2 = Vector2(size.x * 0.08 + k * 46 + row * 23, ground - 22 - row * 40)
			draw_circle(c, 23, colors.ink, true, -1.0, true)
			draw_circle(c, 19, colors.paper, true, -1.0, true)
			draw_arc(c, 11, 0, TAU, 24, colors.main, 3, true)
	var at: Vector2 = Vector2(size.x * 0.5, ground)
	var stump: Vector2 = at + Vector2(172, 0)
	draw_rect(Rect2(stump + Vector2(-46, -52), Vector2(92, 56)), colors.paper)
	draw_rect(Rect2(stump + Vector2(-46, -52), Vector2(92, 56)), colors.ink, false, 4)
	var phase: float = fmod(clock * 0.62, 1.0)
	# Montée lente, frappe sèche, reprise.
	var up: float = smoothstep(0.0, 0.55, phase) if phase < 0.6 else 1.0 - smoothstep(0.6, 0.68, phase)
	var split: float = clampf((phase - 0.67) / 0.33, 0.0, 1.0) if phase > 0.67 else 0.0
	if tempo <= 0.0:
		split = 0.0
	if split <= 0.0:
		_log(stump + Vector2(0, -90), 0.0, 1.0)
	else:
		var fly: float = split * 130.0
		var fall: float = split * split * 150.0
		_log(stump + Vector2(-14 - fly * 0.5, -90 - split * 60 + fall), -split * 2.6, 0.5)
		_log(stump + Vector2(14 + fly, -90 - split * 80 + fall), split * 3.0, 0.5)
	if tempo <= 0.0:
		_axe(at + Vector2(66, -6), at + Vector2(80, -150))
		Figure.draw(self, at, SIZE, 1, _idle_pose(), look, colors, false)
		return
	var p: Dictionary = Figure.pose("stand")
	p.merge({"hip": Vector2(10, 26).lerp(Vector2(-4, 0), up), "lean": lerpf(0.55, -0.16, up), "ff": Vector2(40, 0), "fb": Vector2(-36, 0),
		"gf": Vector2(98, -146).lerp(Vector2(6, -338), up), "gb": Vector2(78, -138).lerp(Vector2(-26, -318), up)}, true)
	var hand: Vector2 = at + Vector2(p.gf) * SIZE
	_axe(hand + Vector2.from_angle(lerpf(2.7, 1.2, up)) * 34, hand + Vector2.from_angle(lerpf(0.12, -2.3, up)) * 92)
	Figure.draw(self, at, SIZE, 1, p, look, colors, false)


func _log(at: Vector2, angle: float, half: float) -> void:
	draw_set_transform(at, angle)
	draw_rect(Rect2(-21 * half, -38, 42 * half, 76), colors.main)
	draw_rect(Rect2(-21 * half, -38, 42 * half, 76), colors.ink, false, 4)
	draw_set_transform(Vector2.ZERO)


func _axe(grip: Vector2, head: Vector2) -> void:
	draw_line(grip, head, colors.paper, 15, true)
	draw_line(grip, head, colors.ink, 9, true)
	var along: Vector2 = (head - grip).normalized()
	var blade: Vector2 = Vector2(-along.y, along.x)
	if grip.x > head.x and along.y < 0:
		blade = blade * 1.0
	Figure._shape(self, [head - along * 16 - blade * 8, head + along * 10 - blade * 8, head + along * 20 + blade * 38, head - along * 28 + blade * 38],
		colors.main, colors.ink, 2.5)


# --- Vitesse -----------------------------------------------------------------

func _chickens(ground: float) -> void:
	var speed: float = clock * 330.0
	# Ferme au loin, clôture et mottes qui défilent.
	var far: float = fposmod(-speed * 0.15, size.x + 420) - 300
	draw_rect(Rect2(far, ground - 220, 210, 220), colors.main)
	draw_colored_polygon([Vector2(far - 24, ground - 214), Vector2(far + 105, ground - 320), Vector2(far + 234, ground - 214)], colors.ink)
	draw_rect(Rect2(far + 70, ground - 120, 72, 120), colors.ink)
	draw_line(Vector2(far + 70, ground - 120), Vector2(far + 142, ground), colors.paper, 5)
	draw_line(Vector2(far + 142, ground - 120), Vector2(far + 70, ground), colors.paper, 5)
	var shift: float = fposmod(-speed * 0.5, 90.0)
	for y in [86.0, 48.0]:
		draw_rect(Rect2(0, ground - y, size.x, 12), colors.paper)
		draw_rect(Rect2(0, ground - y, size.x, 12), colors.ink, false, 2)
	for i in int(size.x / 90.0) + 3:
		var post: Rect2 = Rect2(shift + (i - 1) * 90, ground - 108, 16, 108)
		draw_rect(post, colors.paper)
		draw_rect(post, colors.ink, false, 3)
	_floor(ground, colors.ink)
	for i in 9:
		var x: float = fposmod(i * 131.0 - speed, size.x + 80) - 40
		draw_line(Vector2(x, ground + 20 + (i * 37) % 36), Vector2(x + 34, ground + 20 + (i * 37) % 36), colors.paper, 4)
	var at: Vector2 = Vector2(size.x * 0.4, ground)
	if tempo <= 0.0:
		_chicken(at + Vector2(130, 0), 0.0, 1.1)
		_chicken(at + Vector2(230, 0), 1.0, 0.9)
		Figure.draw(self, at, SIZE, 1, _idle_pose(), look, colors, false)
		return
	var c: float = clock * 11.0
	var p: Dictionary = Figure.pose("stand")
	p.merge({"hip": Vector2(6, 6 - absf(sin(c)) * 12), "lean": 0.34, "ff": _stride(c), "fb": _stride(c + PI),
		"gf": Vector2(56 - cos(c) * 44, -186 - cos(c) * 26), "gb": Vector2(46 + cos(c) * 44, -186 + cos(c) * 26)}, true)
	Figure.draw(self, at, SIZE, 1, p, look, colors, false)
	_chicken(at + Vector2(212 + sin(clock * 1.7) * 30, 0), clock * 17.0, 1.15)
	_chicken(at + Vector2(330 + sin(clock * 1.1 + 2.0) * 24, 0), clock * 19.0 + 1, 0.9)
	for i in 3:
		var age: float = fposmod(clock * 0.8 + i * 0.33, 1.0)
		var f: Vector2 = at + Vector2(200 - age * 330 + i * 20, -90 - sin(age * 3.0) * 70 + i * 16)
		draw_line(f, f + Vector2.from_angle(age * 9 + i) * 16, colors.paper, 6, true)


func _stride(phase: float) -> Vector2:
	return Vector2(cos(phase) * 62.0 - 6, minf(0.0, sin(phase) * 52.0))


func _chicken(at: Vector2, step: float, s: float) -> void:
	var hop: float = absf(sin(step)) * 8.0
	var o: Vector2 = at + Vector2(0, -hop) * s
	for k in 2:
		var swing: float = sin(step + k * PI) * 14.0
		draw_line(o + Vector2(-4 + k * 8, -24) * s, at + Vector2(swing, 0) * s, colors.main, 5, true)
	var body: PackedVector2Array = []
	for v: Vector2 in [Vector2(-46, -72), Vector2(-30, -58), Vector2(-4, -56), Vector2(16, -66), Vector2(20, -88), Vector2(34, -92), Vector2(42, -80),
			Vector2(34, -56), Vector2(26, -34), Vector2(6, -20), Vector2(-18, -22), Vector2(-36, -40)]:
		body.append(o + v * s)
	Figure._shape(self, body, colors.paper, colors.ink, 3.0)
	Figure._shape(self, [o + Vector2(18, -92) * s, o + Vector2(20, -106) * s, o + Vector2(27, -97) * s, o + Vector2(34, -106) * s, o + Vector2(36, -92) * s], colors.main, colors.ink, 1.5)
	Figure._shape(self, [o + Vector2(41, -86) * s, o + Vector2(56, -79) * s, o + Vector2(41, -75) * s], colors.second, colors.ink, 1.5)
	draw_circle(o + Vector2(32, -83) * s, 3.0 * s, colors.ink)
	draw_line(o + Vector2(-20, -46) * s, o + Vector2(8, -40 + sin(step * 2) * 8) * s, colors.ink, 4, true)


func _rope(ground: float) -> void:
	# Cour d'école : mur de briques, fenêtre, panier, marelle.
	var wall: float = ground - 250.0
	draw_rect(Rect2(0, wall, size.x, 250), colors.second)
	draw_rect(Rect2(0, wall - 14, size.x, 16), colors.ink)
	for row in 8:
		var y: float = wall + 6 + row * 31
		draw_line(Vector2(0, y), Vector2(size.x, y), colors.paper, 2)
		for k in int(size.x / 74.0) + 1:
			var x: float = k * 74 + (37 if row % 2 else 0)
			draw_line(Vector2(x, y), Vector2(x, y + 31), colors.paper, 2)
	var clock_at: Vector2 = Vector2(size.x * 0.15, wall + 74)
	draw_circle(clock_at, 44, colors.ink, true, -1.0, true)
	draw_circle(clock_at, 37, colors.paper, true, -1.0, true)
	draw_line(clock_at, clock_at + Vector2(0, -26), colors.ink, 5, true)
	draw_line(clock_at, clock_at + Vector2.from_angle(clock * 0.2) * 20, colors.main, 5, true)
	draw_rect(Rect2(size.x * 0.76, wall + 40, 120, 130), colors.ink)
	for k in 4:
		draw_rect(Rect2(size.x * 0.76 + 8 + (k % 2) * 54, wall + 48 + (k / 2) * 59, 50, 55), colors.paper)
	_floor(ground, colors.ink)
	for k in 5:
		draw_rect(Rect2(size.x * 0.66 + k * 44, ground + 22, 40, 26), colors.paper, false, 3)
	var at: Vector2 = Vector2(size.x * 0.47, ground)
	if tempo <= 0.0:
		var idle: Dictionary = Figure.draw(self, at, SIZE, 1, _idle_pose(), look, colors, false)
		draw_polyline([idle.front, idle.front + Vector2(20, 60), at + Vector2(80, -8), at + Vector2(130, -6)], colors.main, 6, true)
		return
	var turn: float = clock * 9.0
	# Le saut culmine quand la corde passe sous les pieds.
	var air: float = maxf(0.0, cos(turn)) * 26.0
	var p: Dictionary = Figure.pose("stand")
	var kick: float = 10.0 if int(turn / TAU) % 2 == 0 else -10.0
	p.merge({"hip": Vector2(0, 8 - air), "lean": 0.05, "ff": Vector2(16 + kick, -air), "fb": Vector2(-12 + kick, -air),
		"gf": Vector2(58, -150 - air * 0.6) + Vector2.from_angle(turn) * 7, "gb": Vector2(-44, -150 - air * 0.6) + Vector2.from_angle(turn) * 7}, true)
	var front: bool = sin(turn) > 0.0
	if not front:
		_rope_arc(at, p, turn)
	Figure.draw(self, at, SIZE, 1, p, look, colors, false)
	if front:
		_rope_arc(at, p, turn)


func _rope_arc(at: Vector2, p: Dictionary, turn: float) -> void:
	var a: Vector2 = at + (p.gb + Vector2(-6, 0)) * SIZE
	var b: Vector2 = at + (p.gf + Vector2(6, 0)) * SIZE
	var reach: float = (156.0 if cos(turn) > 0.0 else 205.0) * cos(turn) * SIZE
	var points: PackedVector2Array = []
	for i in 25:
		var t: float = i / 24.0
		var bulge: float = pow(sin(t * PI), 0.55)
		points.append(a.lerp(b, t) + Vector2((t - 0.5) * 90.0 * bulge, reach * bulge))
	draw_polyline(points, colors.paper, 11, true)
	draw_polyline(points, colors.main, 6, true)


func _shadow_boxing(ground: float) -> void:
	_floor(ground, colors.ink)
	var names: Array[String] = ["jab", "cross", "slip", "hook", "uppercut"]
	var phase: float = clock * 1.6
	var w: float = pow(maxf(0.0, sin(fmod(phase, 1.0) * PI)), 0.7)
	Figure.draw(self, Vector2(size.x * 0.48, ground), SIZE, 1,
		Figure.blend(Figure.GUARD, Figure.pose(names[int(phase) % names.size()]), w), look, colors, true)
