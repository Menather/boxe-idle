extends Node2D
## Base des essais de style : mêmes scènes, mêmes textes, mêmes poses. Chaque style
## redéfinit la peinture des formes, les fonds et l'habillage de l'interface.

const Rig = preload("res://tools/styles/rig.gd")
const FONT: FontFile = preload("res://assets/fonts/affiche.ttf")
const W: float = 1280.0
const H: float = 720.0

var shot: String = "camp"
var t: float = 0.0
var c: CanvasItem          ## calque en cours de dessin
var layers: Array[Node2D] = []
var hero: Dictionary = {}
var foe: Dictionary = {}
var who: String = ""       ## "hero", "foe" ou "" pour le décor
var body: Dictionary = {}
var foe_body: Dictionary = {"face": "hero", "hair": "moustache", "bulk": 1.18, "chest": 1.12, "belly": 5.0, "head": 1.04}
var impact_at: float = 1.15
var foe_x: float = 802.0
var grip: float = 1.0        ## écart des mains sur le sac


func setup() -> void:
	layer(_paint_world)


func layer(action: Callable, mat: Material = null) -> Node2D:
	var n: Node2D = Node2D.new()
	n.material = mat
	add_child(n)
	n.draw.connect(func() -> void:
		c = n
		action.call())
	layers.append(n)
	return n


## Traitement de l'image déjà dessinée.
func post(code: String) -> void:
	var r: ColorRect = ColorRect.new()
	r.size = Vector2(W, H)
	var s: Shader = Shader.new()
	s.code = code
	r.material = ShaderMaterial.new()
	r.material.shader = s
	add_child(r)


func at_time(value: float) -> void:
	t = value
	_poses()
	for n: Node2D in layers:
		n.queue_redraw()


func period() -> float:
	return 2.0 if shot == "camp" else 2.4


func _ramp(a: float, b: float, d: float, e: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(d, e, t))


func lift() -> float:
	return _ramp(0.25, 0.75, 1.1, 1.75)


func hurt() -> float:
	return _ramp(1.12, 1.24, 1.5, 2.2)


func hero_frame() -> Transform2D:
	if shot == "camp":
		return Transform2D(0.0, Vector2(1.2, 1.2), 0.0, Vector2(440, 624))
	return Transform2D(0.0, Vector2(1.5, 1.5), 0.0, Vector2(455, 618))


func foe_frame() -> Transform2D:
	return Transform2D(0.0, Vector2(-1.5, 1.5), 0.0, Vector2(foe_x + hurt() * 14, 612))


func _poses() -> void:
	var P: Dictionary = Rig.POSES
	if shot == "camp":
		var a: Dictionary = Rig.blend(P.lift_low, P.lift_high, lift())
		a.gf.x *= grip
		a.gb.x *= grip
		hero = Rig.build(a, body.merged({"gloves": false}, true), hero_frame())
		return
	var beat: float = TAU * t / period() * 2.0
	var g: Dictionary = P.guard.duplicate()
	g.hip += Vector2(sin(beat * 0.5) * 3, absf(sin(beat)) * 5)
	g.gf += Vector2(0, sin(beat) * 4)
	g.gb += Vector2(0, cos(beat) * 4)
	var a: Dictionary = Rig.blend(g, P.jab, _ramp(0.3, 0.42, 0.48, 0.75))
	a = Rig.blend(a, P.punch, _ramp(0.98, 1.16, 1.34, 1.8))
	hero = Rig.build(a, body, hero_frame())
	var h: Dictionary = P.guard.duplicate()
	h.hip += Vector2(cos(beat * 0.5) * 3 - 3, absf(cos(beat)) * 5)
	h = Rig.blend(h, P.slip, _ramp(0.3, 0.45, 0.55, 0.85))
	h = Rig.blend(h, P.hit, hurt())
	foe = Rig.build(h, foe_body, foe_frame())


# --- Outils de peinture ---

func fill(poly: PackedVector2Array, color: Color) -> void:
	if poly.size() < 3 or absf(Rig.area(poly)) < 0.5:
		return
	if Geometry2D.triangulate_polygon(poly).size() > 0:
		c.draw_colored_polygon(poly, color)
		return
	for q: PackedVector2Array in Geometry2D.offset_polygon(poly, 0.05):
		if Rig.area(q) * Rig.area(poly) > 0 and Geometry2D.triangulate_polygon(q).size() > 0:
			c.draw_colored_polygon(q, color)


func moved(poly: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * poly


func grown(poly: PackedVector2Array, by: float) -> PackedVector2Array:
	var p: PackedVector2Array = poly
	if Rig.area(p) < 0:
		p = p.duplicate()
		p.reverse()
	var best: PackedVector2Array = p
	var top: float = 0.0
	for q: PackedVector2Array in Geometry2D.offset_polygon(p, by, Geometry2D.JOIN_ROUND):
		if absf(Rig.area(q)) > top:
			top = absf(Rig.area(q))
			best = q
	return best


## Croissant de la forme, du côté opposé à `by`.
func crescent(poly: PackedVector2Array, by: Vector2) -> Array:
	return Geometry2D.clip_polygons(poly, moved(poly, by)).filter(func(q: PackedVector2Array) -> bool: return absf(Rig.area(q)) > 6.0)


func rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return [Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]


func quad(a: float, b: float, cc: float, d: float, e: float, f: float, g: float, h: float) -> PackedVector2Array:
	return [Vector2(a, b), Vector2(cc, d), Vector2(e, f), Vector2(g, h)]


func font_width(s: String, size: float, font: Font = FONT) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x


## Texte simple. align : 0 gauche, 0.5 centre, 1 droite.
func words(s: String, pos: Vector2, size: float, color: Color, align: float = 0.0, font: Font = FONT) -> void:
	c.draw_string(font, pos - Vector2(font_width(s, size, font) * align, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), color)


func halo(s: String, pos: Vector2, size: float, color: Color, width: float, align: float = 0.0, font: Font = FONT) -> void:
	c.draw_string_outline(font, pos - Vector2(font_width(s, size, font) * align, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), int(width), color)


func plain(s: String, pos: Vector2, size: float, color: Color, align: float = 0.0) -> void:
	words(s, pos, size, color, align, ThemeDB.fallback_font)


func rnd(i: int) -> float:
	return fposmod(sin(i * 127.1 + 3.7) * 43758.5453, 1.0)


func star(at: Vector2, n: int, r: float, inner: float, turn: float = 0.0, wild: float = 0.0) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i in n * 2:
		var k: float = r * (1.0 + wild * (rnd(i) - 0.5)) if i % 2 == 0 else r * inner
		out.append(at + Vector2.from_angle(TAU * i / (n * 2.0) + turn) * k)
	return out


# --- À redéfinir ---

func paint(_poly: PackedVector2Array, _mat: String, _id: String = "") -> void:
	pass


func back_camp() -> void:
	pass


func back_fight() -> void:
	pass


func hit_fx(_at: Vector2, _k: float) -> void:
	pass


func ui() -> void:
	pass


# --- Scènes communes ---

func figure(f: Dictionary, name_: String) -> void:
	who = name_
	for part: Dictionary in f.parts:
		paint(part.poly, part.mat, part.id)
		if part.id == "shorts_f":
			var a: Vector2 = f.points.stripe_a
			var b: Vector2 = f.points.stripe_b
			var n: Vector2 = (b - a).normalized().orthogonal() * 6.0
			paint([a + n, b + n * 1.3, b - n * 1.3, a - n], "stripe", "stripe")
	who = ""


func sack(at: Vector2, s: float, turn: float = 0.0, squash: float = 1.0) -> void:
	var f: Transform2D = Transform2D(turn, Vector2(s, s * squash), 0.0, at)
	paint(f * Rig.smooth([Vector2(66, -34), Vector2(86, -62), Vector2(102, -52), Vector2(92, -22), Vector2(80, -14)]), "sack", "sack")
	paint(f * Rig.smooth([Vector2(-78, 4), Vector2(-74, -28), Vector2(-44, -42), Vector2(0, -38), Vector2(44, -44), Vector2(78, -30), Vector2(84, 2), Vector2(74, 32), Vector2(30, 40), Vector2(-24, 37), Vector2(-68, 34)]), "sack", "sack")
	paint(f * quad(66, -38, 72, -42, 88, -14, 81, -11), "rope", "tie")
	sack_mark(f)


## Une pomme de terre brodée, pour qu'on comprenne tout de suite.
func sack_mark(f: Transform2D) -> void:
	paint(f * Rig.smooth([Vector2(-32, 0), Vector2(-20, -18), Vector2(6, -20), Vector2(28, -8), Vector2(26, 12), Vector2(2, 20), Vector2(-24, 16)]), "potato", "potato")
	for e: Vector2 in [Vector2(-10, -6), Vector2(10, 4), Vector2(-14, 9), Vector2(14, -10)]:
		paint(f * Rig.ellipse(e, 2.6, 2.0, 0.0, 10), "mark", "mark")


## Variante au pochoir.
func stencil(f: Transform2D, col: Color) -> void:
	c.draw_set_transform_matrix(f)
	words("PATATES", Vector2(0, 13), 40, col, 0.5)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func crate(x: float, y: float, w: float, h: float, fruit: String) -> void:
	for row in 2:
		for i in int(w / 22):
			paint(Rig.ellipse(Vector2(x + 14 + i * 22 + row * 5, y - h - 10 + row * 11), 12.5, 12, 0, 18), fruit, "fruit")
	paint(rect(x + 3, y - h, w - 6, h), "dark", "gap")
	for i in 3:
		paint(rect(x, y - h + i * h / 3.0 + 1, w, h / 3.0 - 5), "wood", "plank")
	for dx: float in [5.0, w - 17.0]:
		paint(rect(x + dx, y - h - 1, 12, h + 1), "wood2", "plank")


func stall(x: float, y: float) -> void:
	paint(rect(x + 14, y - 330, 12, 330), "wood2", "post")
	paint(rect(x + 238, y - 330, 12, 330), "wood2", "post")
	paint(rect(x + 4, y - 122, 258, 14), "wood", "plank")
	crate(x + 24, y - 122, 104, 44, "apple")
	crate(x + 138, y - 122, 104, 44, "leek")
	crate(x + 18, y, 112, 56, "lemon")
	crate(x + 138, y, 112, 56, "apple")
	for i in 7:
		var a: float = x - 16 + i * 42.0
		var top: float = x + 14 + i * 34.0
		var strip: PackedVector2Array = [Vector2(top, y - 392), Vector2(top + 34, y - 392), Vector2(a + 42, y - 326)]
		for k in 7:
			strip.append(Vector2(a + 21 + cos(PI * k / 6.0) * 21, y - 324 + sin(PI * k / 6.0) * 17))
		strip.append(Vector2(a, y - 326))
		paint(strip, "awning" if i % 2 == 0 else "awning2", "awning")
	paint(rect(x + 8, y - 400, 250, 11), "wood2", "post")


## La poule du marché, seul public pour l'instant. Elle suit la charge du regard.
func hen(at: Vector2, s: float) -> void:
	var k: float = lift()
	var f: Transform2D = Transform2D(0.0, Vector2(-s, s), 0.0, at)
	for x: float in [-6.0, 8.0]:
		paint(f * rect(x, -22, 3, 20), "beak", "leg")
		paint(f * PackedVector2Array([Vector2(x - 3, 0), Vector2(x + 1, -5), Vector2(x + 13, 0)]), "beak", "leg")
	paint(f * Rig.smooth([Vector2(-30, -46), Vector2(-54, -78), Vector2(-46, -86), Vector2(-52, -98), Vector2(-34, -92), Vector2(-20, -62)]), "hen2", "tail")
	paint(f * Rig.smooth([Vector2(-34, -48), Vector2(-16, -62), Vector2(8, -62), Vector2(16, -84), Vector2(22, -100 - k * 5), Vector2(36, -100 - k * 5), Vector2(40, -84), Vector2(36, -50), Vector2(20, -24), Vector2(-8, -18), Vector2(-28, -28)]), "hen", "hen")
	paint(f * Rig.smooth([Vector2(-18, -50), Vector2(8, -50), Vector2(6, -34), Vector2(-14, -32), Vector2(-28, -40)]), "hen2", "wing")
	var h: Transform2D = f * Transform2D(-0.55 * k, Vector2(28, -96 - k * 5))
	paint(h * Rig.smooth([Vector2(-6, -8), Vector2(-7, -20), Vector2(0, -15), Vector2(3, -23), Vector2(8, -14), Vector2(13, -16), Vector2(10, -6)]), "comb", "comb")
	paint(h * Rig.ellipse(Vector2(2, 0), 12, 11), "hen", "hen")
	paint(h * PackedVector2Array([Vector2(12, -5), Vector2(25, 1), Vector2(12, 6)]), "beak", "beak")
	paint(h * Rig.ellipse(Vector2(6, -2), 3.6, 3.6, 0, 14), "white", "eye")
	paint(h * Rig.ellipse(Vector2(7, -2.4), 1.8, 1.8, 0, 10), "ink", "pupil")


func _paint_world() -> void:
	if shot == "camp":
		back_camp()
		stall(38, 604)
		sack(Vector2(690, 590), 1.0, 0.03)
		sack(Vector2(724, 526), 0.92, -0.1)
		hen(Vector2(578, 634), 0.95)
		figure(hero, "hero")
		var mid: Vector2 = (hero.points.hand_f + hero.points.hand_b) * 0.5
		sack(mid + Vector2(2, -44), 1.22 * lerpf(1.0, grip, 0.7), sin(t * PI) * 0.03, 1.0 - 0.06 * lift())
		# Les poings repassent devant le sac.
		who = "hero"
		for part: Dictionary in hero.parts:
			if part.id == "fist_f":
				paint(part.poly, part.mat, part.id)
		who = ""
	else:
		back_fight()
		figure(foe, "foe")
		figure(hero, "hero")
		var k: float = (t - impact_at) / 0.34
		if k > 0.0 and k < 1.0:
			hit_fx(foe.points.face, k)
		front_fight()


func front_fight() -> void:
	pass


## Cordes et poteaux du ring.
func ring(y: float, left: float, right: float) -> void:
	for s: float in [left, right]:
		paint(rect(s - 13, y - 236, 26, 240), "post", "post")
		paint(rect(s - 18, y - 222, 36, 128), "pad" if s == left else "pad2", "pad")
	for k in 3:
		var yy: float = y - 84 - k * 56
		paint(rect(left, yy, right - left, 7), ["rope1", "rope2", "rope1"][k], "rope")


# --- Interface commune : textes et places, habillés par chaque style ---

func card(_r: Rect2, _kind: String) -> void:
	pass


func title(s: String, pos: Vector2, size: float, _role: String = "ink", align: float = 0.0) -> void:
	words(s, pos, size, Color.BLACK, align)


func note(s: String, pos: Vector2, size: float, _role: String = "ink", align: float = 0.0) -> void:
	plain(s, pos, size, Color.BLACK, align)


func bar(_r: Rect2, _ratio: float, _role: String) -> void:
	pass


func ui_camp() -> void:
	card(Rect2(0, 0, W, 58), "header")
	title("GASPARD POULAIN", Vector2(28, 41), 34, "header")
	title("N° 41 DE FRANCE", Vector2(1020, 40), 26, "header", 1.0)
	title("60 €", Vector2(1250, 41), 34, "money", 1.0)
	var tabs: Array = ["CAMP", "COMBATS", "RANG", "ACTUS"]
	for i in 4:
		var r: Rect2 = Rect2(832 + i * 106, 78, 100, 38)
		card(r, "tab_on" if i == 0 else "tab")
		title(tabs[i], r.position + Vector2(50, 28), 22, "tab_on" if i == 0 else "tab", 0.5)
	_stat(134, "FORCE", "10", 10 / 30.0, true, "EN COURS", "HACHE ET BÛCHES : 450 €")
	_stat(276, "VITESSE", "6", 6 / 30.0, false, "TRAVAILLER", "CORDE À SAUTER : 450 €")
	card(Rect2(832, 418, 418, 128), "panel")
	var others: Array = [["Endurance", 8], ["Défense", 8], ["Technique", 8], ["Encaissement", 10]]
	for i in 4:
		var x: float = 850 + (i % 2) * 208
		var y: float = 450 + int(i / 2.0) * 54
		note(others[i][0], Vector2(x, y), 17)
		title(str(others[i][1]), Vector2(x + 172, y + 2), 24, "ink", 1.0)
		bar(Rect2(x, y + 11, 172, 10), others[i][1] / 30.0, "small")
	card(Rect2(832, 564, 418, 62), "goal")
	title("OBJECTIF : LE TOP 23 NATIONAL", Vector2(1041, 604), 26, "goal", 0.5)
	card(Rect2(28, 640, 520, 66), "caption")
	title("SACS DE PATATES", Vector2(46, 668), 26, "caption")
	note("Le maraîcher paie en soupe. Les épaules suivent.", Vector2(46, 694), 17, "caption")


func _stat(y: float, name_: String, value: String, ratio: float, on: bool, left: String, right: String) -> void:
	card(Rect2(832, y, 418, 126), "active" if on else "panel")
	title(name_, Vector2(850, y + 36), 32)
	title(value, Vector2(1186, y + 36), 34, "accent", 1.0)
	title("/ 30", Vector2(1234, y + 36), 22, "ink", 1.0)
	bar(Rect2(850, y + 48, 384, 18), ratio, "main")
	card(Rect2(850, y + 78, 138, 36), "button_off" if on else "button")
	title(left, Vector2(919, y + 104), 21, "button_off" if on else "button", 0.5)
	card(Rect2(996, y + 78, 238, 36), "button_off")
	title(right, Vector2(1115, y + 104), 21, "button_off", 0.5)


func ui_fight() -> void:
	var life: float = 0.46 - 0.12 * smoothstep(1.16, 1.4, t)
	card(Rect2(0, 0, W, 92), "header")
	title("GASPARD POULAIN", Vector2(28, 38), 32, "header")
	title("BRUNO CASTAGNET", Vector2(1252, 38), 32, "header", 1.0)
	bar(Rect2(28, 50, 440, 24), 0.72, "hero")
	bar(Rect2(812, 50, 440, 24), life, "foe")
	title("ROUND 3 / 6", Vector2(640, 58), 40, "money", 0.5)
	card(Rect2(290, 662, 700, 44), "caption")
	note("Castagnet cherche ses dents. Elles vont bien, merci pour elles.", Vector2(640, 690), 19, "caption", 0.5)
