extends "res://tools/styles/style.gd"
## Nuit 80 : contre-jours magenta et cyan, fumée, enseignes au néon, sol mouillé.

const PINK: Color = Color("ff3d9a")
const CYAN: Color = Color("35e0ff")
const GOLD: Color = Color("ffc04d")
const NIGHT: Color = Color("0b0720")
const GLOW: String = "
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec3 col = texture(scr, SCREEN_UV).rgb;
	vec3 sum = vec3(0.0); float tot = 0.0;
	float a0 = hash(FRAGCOORD.xy) * 6.283;
	for (int i = 1; i < 34; i++) {
		float r = float(i) / 33.0; float a = a0 + float(i) * 2.39996;
		vec2 o = vec2(cos(a), sin(a)) * r * r * 74.0 * SCREEN_PIXEL_SIZE;
		vec3 s = texture(scr, SCREEN_UV + o).rgb;
		float w = 1.0 - r * 0.75;
		sum += max(s - 0.42, 0.0) * w; tot += w;
	}
	col += sum / tot * 1.35;
	float ca = 2.2;
	col.r = max(col.r, texture(scr, SCREEN_UV + vec2(ca, 0.0) * SCREEN_PIXEL_SIZE).r * 0.96);
	col.b = max(col.b, texture(scr, SCREEN_UV - vec2(ca, 0.0) * SCREEN_PIXEL_SIZE).b * 0.96);
	vec2 v = SCREEN_UV - 0.5;
	col *= 1.0 - dot(v, v) * 0.55;
	col *= 0.965 + 0.035 * sin(FRAGCOORD.y * 1.05);
	col += (hash(FRAGCOORD.xy + 9.0) - 0.5) * 0.035;
	COLOR = vec4(col, 1.0);
}"
const MATS: Dictionary = {"sack": "8a5a7a", "potato": "c98a5a", "wood": "5a3566", "wood2": "3a2050", "dark": "140a28", "awning": "c22a72", "awning2": "4a3a8a", "apple": "e03a5a", "lemon": "ffb03a", "leek": "2aa58a",
	"hen": "a89ad8", "hen2": "6a55a8", "comb": "ff3d6a", "beak": "ffb03a", "white": "ffffff", "ink": "0b0720", "mark": "0b0720", "rope": "2a1840", "wrap": "c8c0f0", "sole": "d8d0ff", "belt": "ffe0a0", "stripe": "ffe0a0", "cuff": "e8e0ff",
	"post": "2a1a50", "pad": "a01e66", "pad2": "1a6a98", "rope1": "ff3d9a", "rope2": "35e0ff"}

var mirror: bool = false
var _slant: FontVariation


func setup() -> void:
	_slant = FontVariation.new()
	_slant.base_font = FONT
	_slant.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.24, 1), Vector2.ZERO)
	foe_x = 756.0
	body = {"bulk": 1.16, "leg_bulk": 1.08, "chest": 1.14, "head": 0.96}
	foe_body.merge({"bulk": 1.26, "leg_bulk": 1.12, "chest": 1.2, "head": 0.98}, true)
	layer(_paint_world)
	post(GLOW)
	layer(ui)


func tint(mat: String) -> Color:
	var a: bool = who != "foe"
	match mat:
		"skin", "nose", "ear":
			return Color("d86a80") if a else Color("6a62c8")
		"glove":
			return Color("e0203a") if a else Color("1a7ac0")
		"shorts":
			return Color("c01a48") if a else Color("1c5a9a")
		"boot":
			return Color("2a1a48")
		"hair":
			return Color("1a0e34")
		"hairlight":
			return PINK
	return Color(MATS.get(mat, "ffffff"))


## Aplat dégradé : clair en haut, noyé dans la nuit en bas.
func shaded(poly: PackedVector2Array, a: Color, b: Color, top: float, bottom: float) -> void:
	if poly.size() < 3 or absf(Rig.area(poly)) < 0.5 or Geometry2D.triangulate_polygon(poly).is_empty():
		return
	var cols: PackedColorArray = []
	for p: Vector2 in poly:
		cols.append(a.lerp(b, clampf(inverse_lerp(top, bottom, p.y), 0.0, 1.0)))
	c.draw_polygon(poly, cols)


func paint(poly: PackedVector2Array, mat: String, id: String = "") -> void:
	var col: Color = tint(mat)
	var person: bool = who != ""
	if id in ["mark", "face", "lace", "stripe", "potato", "pupil", "gap", "rope", "mouth"]:
		fill(poly, Color(NIGHT, 0.7) if id in ["mark", "face"] else col)
		return
	if id == "shine":
		fill(poly, PINK)
		return
	fill(grown(poly, 1.8), NIGHT)
	var deep: Color = col.lerp(NIGHT, 0.72)
	var lit: Color = col.lerp(NIGHT, 0.12 if person else 0.38)
	shaded(poly, deep, deep.lerp(NIGHT, 0.4), 120, 640)
	# Lumière chaude à gauche, large, puis deux liserés de contre-jour.
	var flip: float = 1.0
	if shot == "fight" and who == "foe":
		flip = -1.0
	var k: float = 1.0 if person else 0.7
	for q: PackedVector2Array in crescent(poly, Vector2(19 * flip, 13) * k):
		shaded(q, lit, lit.lerp(NIGHT, 0.45), 120, 640)
	var left: Color = PINK if flip > 0 else CYAN
	var right: Color = CYAN if flip > 0 else PINK
	for q: PackedVector2Array in crescent(poly, Vector2(-4.2 * flip, 1.4) * k):
		fill(q, right.lerp(Color.WHITE, 0.15) if person else Color(right, 0.6))
	for q: PackedVector2Array in crescent(poly, Vector2(3.2 * flip, 3.0) * k):
		fill(q, left.lerp(Color.WHITE, 0.45) if person else Color(left, 0.75))


func sack_mark(f: Transform2D) -> void:
	stencil(f, Color("ffc890"))


func beam(a: Vector2, b: Vector2, wa: float, wb: float, col: Color, force: float) -> void:
	for k in 3:
		var g: float = 1.0 - k * 0.3
		c.draw_polygon([a - Vector2(wa, 0) * g, a + Vector2(wa, 0) * g, b + Vector2(wb, 0) * g, b - Vector2(wb, 0) * g],
			[Color(col, force), Color(col, force), Color(col, 0), Color(col, 0)])


func blob(at: Vector2, rx: float, ry: float, col: Color, force: float) -> void:
	var pts: PackedVector2Array = Rig.ellipse(at, rx, ry, 0, 40)
	for i in 40:
		c.draw_polygon([at, pts[i], pts[(i + 1) % 40]], [Color(col, force), Color(col, 0), Color(col, 0)])


func tube(points: PackedVector2Array, col: Color, w: float = 4.0) -> void:
	c.draw_polyline(points, Color(col, 0.35), w * 3.0, true)
	c.draw_polyline(points, col, w * 1.5, true)
	c.draw_polyline(points, col.lerp(Color.WHITE, 0.75), w * 0.6, true)


func sign_(s: String, pos: Vector2, size: float, col: Color, align: float = 0.0) -> void:
	halo(s, pos, size, Color(col, 0.25), 18, align, _slant)
	halo(s, pos, size, col, 5, align, _slant)
	words(s, pos, size, col.lerp(Color.WHITE, 0.82), align, _slant)


func back_camp() -> void:
	c.draw_polygon(rect(0, 0, W, 610), [Color("170b3d"), Color("170b3d"), Color("d0367e"), Color("d0367e")])
	c.draw_polygon(rect(0, 380, W, 230), [Color(1, 0.6, 0.3, 0), Color(1, 0.6, 0.3, 0), Color(1, 0.62, 0.3, 0.75), Color(1, 0.62, 0.3, 0.75)])
	for i in 60:
		fill(Rig.ellipse(Vector2(rnd(i) * 860, 60 + rnd(i + 99) * 230), 1.2, 1.2, 0, 6), Color(1, 1, 1, 0.3 + rnd(i + 5) * 0.6))
	var moon: Vector2 = Vector2(452, 300)
	blob(moon, 420, 420, PINK, 0.55)
	c.draw_polygon(Rig.ellipse(moon, 205, 205, 0, 80), PackedColorArray(Array(Rig.ellipse(moon, 205, 205, 0, 80)).map(func(p: Vector2) -> Color: return Color("ffe07a").lerp(Color("ff3d8a"), clampf((p.y - 130) / 330, 0, 1)))))
	for k in 6:
		for q: PackedVector2Array in Geometry2D.intersect_polygons(Rig.ellipse(moon, 206, 206, 0, 80), rect(230, 330 + k * 30, 450, 4 + k * 2.6)):
			fill(q, Color("a82a72"))
	# Trois rangs d'immeubles, fenêtres allumées.
	for row in 3:
		var x: float = -30
		var i: int = 0
		while x < 900:
			var w: float = 46 + rnd(i + row * 50) * 60
			var h: float = 230 - row * 50 + rnd(i * 3 + row) * 110
			var tone: Color = Color("6a2470").lerp(Color("120828"), row / 2.0)
			fill(rect(x, 606 - h, w, h), tone)
			if row > 0:
				for q in int(w / 14) * int(h / 22):
					if rnd(q * 3 + i * 17 + row) > 0.68:
						fill(rect(x + 6 + (q % int(w / 14)) * 14, 606 - h + 10 + int(q / int(w / 14)) * 22, 5, 9), GOLD if q % 3 else CYAN)
			x += w + 4
			i += 1
	c.draw_polygon(rect(0, 602, W, 120), [Color("3a1550"), Color("3a1550"), Color("0a0518"), Color("0a0518")])
	# Bitume mouillé : reflets étirés.
	for i in 26:
		var x: float = rnd(i + 70) * 820
		var col: Color = [PINK, GOLD, CYAN][i % 3]
		var w: float = 8 + rnd(i) * 40
		c.draw_polygon(rect(x, 606 + rnd(i + 20) * 30, w, 80), [Color(col, 0.30), Color(col, 0.30), Color(col, 0), Color(col, 0)])
	fill(rect(0, 601, W, 2.5), Color(PINK, 0.8))
	blob(Vector2(440, 640), 300, 34, GOLD, 0.45)
	for e: Array in [[440, 628, 120], [172, 612, 160], [704, 632, 120], [588, 634, 40]]:
		fill(Rig.ellipse(Vector2(e[0], e[1]), e[2], 9), Color(NIGHT, 0.75))
	tube(rect(66, 126, 210, 62) + PackedVector2Array([Vector2(66, 126)]), PINK, 3)
	sign_("PRIMEURS", Vector2(171, 172), 40, CYAN, 0.5)


func back_fight() -> void:
	c.draw_polygon(rect(0, 0, W, H), [Color("0a0522"), Color("0a0522"), Color("4a1460"), Color("4a1460")])
	blob(Vector2(400, 330), 620, 380, PINK, 0.5)
	blob(Vector2(960, 330), 560, 380, CYAN, 0.36)
	for i in 7:
		var x: float = 80 + i * 187
		var sway: float = sin(TAU * t / 2.4 + i) * 26
		beam(Vector2(x, 92), Vector2(x + (640 - x) * 0.35 + sway, 600), 9, 100, PINK if i % 2 == 0 else CYAN, 0.38)
		blob(Vector2(x, 98), 40, 26, Color.WHITE, 0.9)
	sign_("BOXE CLUB DU PORT", Vector2(262, 214), 46, GOLD, 0.5)
	for row in 3:
		for i in 25:
			var s: int = i * 13 + row * 57
			var p: Vector2 = Vector2(i * 56 - 30 + row * 24, 396 + row * 44 - rnd(s) * 16 + sin(TAU * t / 1.2 + s) * 2.5)
			var bodyc: Color = Color("4a1a6a").lerp(NIGHT, 0.35 + row * 0.3)
			var man: PackedVector2Array = Rig.union(Rig.ellipse(p, 18, 21), Rig.smooth([p + Vector2(-38, 110), p + Vector2(-32, 34), p + Vector2(-9, 12), p + Vector2(9, 12), p + Vector2(32, 34), p + Vector2(38, 110)]))
			for q: PackedVector2Array in crescent(man, Vector2(0, 0)):
				fill(q, bodyc)
			fill(man, bodyc)
			for q: PackedVector2Array in crescent(man, Vector2(0, 3)):
				fill(q, Color(PINK if p.x < 640 else CYAN, 0.75 - row * 0.12))
			if rnd(s + int(t * 5) * 31) > 0.955:
				blob(p + Vector2(20, 4), 46, 46, Color.WHITE, 1.0)
	c.draw_polygon([Vector2(110, 520), Vector2(1170, 520), Vector2(1400, 652), Vector2(-120, 652)], [Color("2a1250"), Color("12284e"), Color("14306a"), Color("5a1660")])
	blob(Vector2(460, 606), 300, 40, PINK, 0.85)
	blob(Vector2(800, 602), 300, 40, CYAN, 0.7)
	ring(530, 130, 1150)
	fill(rect(0, 648, W, 72), Color("07041a"))
	tube([Vector2(0, 650), Vector2(W, 650)], PINK, 3)
	fill(Rig.ellipse(Vector2(470, 620), 150, 11), Color(NIGHT, 0.75))
	fill(Rig.ellipse(Vector2(780, 614), 150, 11), Color(NIGHT, 0.75))


func hit_fx(at: Vector2, k: float) -> void:
	var f: float = 1.0 - k
	blob(at, 260, 220, Color("ffd0a0"), 0.75 * f)
	for i in 26:
		var a: float = rnd(i) * TAU
		var r: float = 40 + rnd(i + 40) * 150 * (0.4 + k)
		var d: Vector2 = Vector2.from_angle(a)
		c.draw_line(at + d * r, at + d * (r + 12 + 34 * rnd(i + 80)), GOLD if i % 2 else Color.WHITE, 2.6 * (0.4 + f), true)
	fill(star(at + Vector2(-8, 0), 8, 70, 0.22, 0.2, 0.8), Color.WHITE)
	sign_("CRAC !", Vector2(1050, 268), 104, PINK, 0.5)


func ui() -> void:
	if shot == "camp":
		c.draw_polygon(rect(806, 0, W - 806, H), [Color("160a35"), Color("160a35"), Color("0a0518"), Color("0a0518")])
		for y in 24:
			c.draw_line(Vector2(806, y * 30), Vector2(W, y * 30), Color(CYAN, 0.045), 1)
		tube([Vector2(805, 0), Vector2(805, H)], PINK, 2)
		ui_camp()
	else:
		ui_fight()


func glow_box(r: Rect2, col: Color, back: Color, w: float) -> void:
	c.draw_rect(r, back)
	for k in 3:
		c.draw_rect(r.grow(k * 1.6), Color(col, 0.22), false, w + k * 3)
	c.draw_rect(r, col.lerp(Color.WHITE, 0.25), false, w)


func card(r: Rect2, kind: String) -> void:
	match kind:
		"header":
			fill(rect(0, 0, W, r.size.y), Color("0a0518"))
			tube([Vector2(0, r.size.y), Vector2(W, r.size.y)], CYAN, 2)
		"caption":
			c.draw_rect(r, Color(NIGHT, 0.88))
			c.draw_line(r.position, Vector2(r.position.x, r.end.y), PINK, 4)
		"goal":
			glow_box(r, GOLD, Color("2a1430"), 2)
		"active":
			glow_box(r, PINK, Color("2a0f3f"), 2.5)
		"panel":
			c.draw_rect(r, Color("1a0e3a"))
			c.draw_rect(r, Color("4a3a8a"), false, 1.5)
		"tab_on":
			c.draw_rect(r, PINK)
		"tab":
			c.draw_rect(r, Color("1f1245"))
		"button":
			glow_box(r, CYAN, Color("0e3a5a"), 2)
		"button_off":
			c.draw_rect(r, Color("4a3a8a"), false, 1.5)


func title(s: String, pos: Vector2, size: float, r: String = "ink", align: float = 0.0) -> void:
	var col: Color = {"money": GOLD, "accent": Color("ff7ab8"), "tab_on": NIGHT, "button_off": Color("a598dd"), "tab": Color("c8c0f0"), "goal": GOLD, "caption": Color("ff8ac4")}.get(r, Color.WHITE)
	if r in ["money", "accent", "goal"]:
		halo(s, pos, size, Color(col, 0.18), 10, align, _slant)
	words(s, pos, size, col, align, _slant)


func note(s: String, pos: Vector2, size: float, _r: String = "ink", align: float = 0.0) -> void:
	plain(s, pos, size, Color("e4dcff"), align)


func bar(r: Rect2, ratio: float, r_: String) -> void:
	c.draw_rect(r, Color("07041a"))
	var n: int = 30 if r.size.x > 200 else 15
	var w: float = r.size.x / n
	var a: Color = CYAN if r_ == "foe" else PINK
	for i in n:
		var on: bool = i < ratio * n
		var x: float = r.position.x + i * w if r_ != "foe" else r.end.x - (i + 1) * w
		c.draw_rect(Rect2(x + 1, r.position.y + 1, w - 2, r.size.y - 2), a.lerp(GOLD if r_ != "foe" else Color.WHITE, float(i) / n * 0.8) if on else Color("2a1c55"))
