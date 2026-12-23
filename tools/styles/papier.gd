extends "res://tools/styles/style.gd"
## Théâtre de papier : pantins découpés, attaches parisiennes, ombres portées.

const INK: Color = Color("2b2a3a")
const TEX: String = "
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i), hash(i+vec2(1,0)), f.x), mix(hash(i+vec2(0,1)), hash(i+vec2(1,1)), f.x), f.y); }
float pulp(vec2 p) { return noise(p / 3.0) * 0.5 + noise(p / vec2(14.0, 4.0)) * 0.3 + noise(p / vec2(5.0, 22.0)) * 0.3; }
void fragment() {
	vec2 f = FRAGCOORD.xy;
	vec3 col = texture(scr, SCREEN_UV).rgb;
	float relief = pulp(f) - pulp(f + vec2(2.0, 2.0));
	col *= 1.0 + relief * 0.20 + (pulp(f + 300.0) - 0.55) * 0.07;
	vec2 v = SCREEN_UV - vec2(0.45, 0.4);
	col *= 1.06 - dot(v, v) * 0.42;
	COLOR = vec4(col, 1.0);
}"
const MATS: Dictionary = {"sack": "d8b98c", "potato": "a9774a", "rope": "8d5a3b", "wood": "c58f5e", "wood2": "95623f", "dark": "5a3a30", "awning": "dd5b47", "awning2": "f7ecd7", "apple": "d9483b", "lemon": "f0bd45", "leek": "7fae7b",
	"hen": "faf3e3", "hen2": "e6cfa8", "comb": "d9483b", "beak": "eda53b", "white": "fffaf0", "ink": "2b2a3a", "mark": "2b2a3a", "wrap": "fffaf0", "sole": "fffaf0", "belt": "f0bd45", "stripe": "f7ecd7", "cuff": "f7ecd7",
	"post": "f0e3c8", "pad": "dd5b47", "pad2": "3f7f94", "rope1": "f7ecd7", "rope2": "dd5b47"}


func setup() -> void:
	grip = 1.08
	body = {"bulk": 1.0, "leg_bulk": 0.95, "chest": 1.12, "head": 1.22, "glove": 1.24, "boot": 1.08, "legs": 0.93, "face": "paper", "split": true}
	foe_body = {"face": "paper", "hair": "moustache", "bulk": 1.2, "leg_bulk": 1.0, "chest": 1.3, "belly": 8.0, "head": 1.2, "glove": 1.24, "boot": 1.1, "legs": 0.92, "split": true}
	layer(_paint_world)
	layer(ui)
	post(TEX)


func tint(mat: String) -> Color:
	var a: bool = who != "foe"
	match mat:
		"skin", "nose":
			return Color("f0b48c") if a else Color("a8694c")
		"ear":
			return Color("e09a74") if a else Color("8f553c")
		"glove", "shorts":
			return Color("d9402f") if a else Color("35758c")
		"boot":
			return Color("3a4a5e")
		"hair":
			return Color("3b2a33")
		"hairlight":
			return Color("6a4a55")
	return Color(MATS.get(mat, "ffffff"))


## Une feuille : ombre portée douce, tranche claire, tranche sombre.
func sheet(poly: PackedVector2Array, col: Color, lift_: float) -> void:
	for k in 3:
		fill(moved(grown(poly, k * lift_ * 0.28), Vector2(0.8, 1.0) * lift_), Color(0.13, 0.07, 0.16, 0.15))
	fill(poly, col)
	var e: float = clampf(lift_ * 0.28, 0.8, 1.8)
	for q: PackedVector2Array in crescent(poly, Vector2(-e, -e)):
		fill(q, col.darkened(0.22))
	for q: PackedVector2Array in crescent(poly, Vector2(e, e)):
		fill(q, col.lightened(0.38))


func paint(poly: PackedVector2Array, mat: String, id: String = "") -> void:
	if id == "mark" and who != "":
		return
	if id in ["pupil", "mark", "lace"]:
		fill(poly, tint(mat))
		return
	var h: float = 6.0 if who != "" else 5.0
	if id in ["eye", "mouth", "ear", "shine", "belt", "stripe", "potato", "tie", "gap"]:
		h = 1.8
	sheet(poly, tint(mat), h)


func brad(at: Vector2, r: float = 5.5) -> void:
	fill(Rig.ellipse(at + Vector2(1.5, 2.2), r, r, 0, 18), Color(0.13, 0.07, 0.16, 0.45))
	fill(Rig.ellipse(at, r, r, 0, 18), Color("c98f2c"))
	fill(Rig.ellipse(at + Vector2(-0.8, -0.8), r * 0.72, r * 0.72, 0, 18), Color("f2c65a"))
	fill(Rig.ellipse(at + Vector2(-1.6, -1.6), r * 0.26, r * 0.26, 0, 10), Color("fff6d8"))


func figure(f: Dictionary, name_: String) -> void:
	super(f, name_)
	for k: String in ["shoulder_f", "elbow_f", "knee_f", "knee_b"]:
		brad(f.points[k], 6.5)


func hills(y: float, amp: float, col: Color, seed_: int, step: float) -> void:
	var p: PackedVector2Array = [Vector2(-20, 740)]
	var x: float = -20
	var i: int = 0
	while x < W + 60:
		p.append(Vector2(x, y - rnd(seed_ + i) * amp))
		x += step
		i += 1
	p.append(Vector2(W + 40, 740))
	sheet(p, col, 9)


func curtains() -> void:
	for s: float in [0.0, 1.0]:
		var side: float = 1.0 if s == 0.0 else -1.0
		var edge: float = 0.0 if s == 0.0 else (W if shot == "fight" else 806.0)
		for k in 3:
			var w: float = 30.0
			var x: float = edge + side * (62 - k * 26)
			var p: PackedVector2Array = [Vector2(edge - side * 40, 40), Vector2(x + side * w * 0.6, 40)]
			for q in 9:
				p.append(Vector2(x + side * (w * 0.6 - sin(q / 8.0 * PI * 0.9) * 22), 60 + q * 74))
			p.append(Vector2(edge - side * 40, 652))
			sheet(p, Color("b23a34").lerp(Color("d9533f"), k / 2.0), 8)
	var right: float = W if shot == "fight" else 806.0
	var n: int = 9 if shot == "fight" else 6
	for i in n:
		var a: float = i * right / n
		var p: PackedVector2Array = [Vector2(a - 4, 30)]
		for q in 11:
			p.append(Vector2(a + q * (right / n) / 10.0, (96 if shot == "fight" else 62) + sin(q / 10.0 * PI) * 34))
		p.append(Vector2(a + right / n + 4, 30))
		sheet(p, Color("c8453a") if i % 2 else Color("b23a34"), 7)


func back_camp() -> void:
	fill(rect(0, 0, W, H), Color("f6d9a4"))
	for k in 5:
		sheet(Rig.ellipse(Vector2(440, 330), 420 - k * 72, 420 - k * 72, 0, 70), Color("f4c987").lerp(Color("ee8a5a"), k / 4.0), 6)
	for i in 3:
		var x: float = 130 + i * 260
		sheet(Rig.smooth([Vector2(x, 210 + i % 2 * 40), Vector2(x + 20, 186 + i % 2 * 40), Vector2(x + 54, 190 + i % 2 * 40), Vector2(x + 84, 176 + i % 2 * 40), Vector2(x + 116, 196 + i % 2 * 40), Vector2(x + 130, 214 + i % 2 * 40), Vector2(x + 60, 220 + i % 2 * 40)]), Color("fff7e6"), 6)
	for row in 3:
		var x: float = -40 - row * 18
		var i: int = 0
		var cols: Array = [["9fb8a8", "b4c6b0", "8caa9e"], ["d9896a", "e6a27c", "c97860"], ["5f8290", "7096a0", "547684"]][row]
		while x < 860:
			var w: float = 70 + rnd(i + row * 9) * 50
			var h: float = 250 - row * 62 + rnd(i * 5 + row) * 70
			var y: float = 606 - h
			sheet([Vector2(x, 612), Vector2(x, y), Vector2(x + w / 2, y - 36), Vector2(x + w, y), Vector2(x + w, 612)], Color(cols[i % 3]), 7)
			for q in 4:
				if rnd(q + i * 7 + row) > 0.3:
					var wy: float = y + 18 + int(q / 2.0) * 44
					fill(rect(x + 14 + (q % 2) * (w - 46), wy, 17, 24), Color("fbe3a0") if q % 3 else Color(cols[i % 3]).darkened(0.35))
			x += w - 6
			i += 1
	sheet(rect(-10, 598, W + 20, 140), Color("c99a6b"), 9)
	sheet([Vector2(-10, 652), Vector2(200, 646), Vector2(430, 656), Vector2(640, 648), Vector2(860, 655), Vector2(860, 740), Vector2(-10, 740)], Color("b28057"), 7)
	curtains()


func back_fight() -> void:
	fill(rect(0, 0, W, H), Color("23405a"))
	for k in 5:
		sheet(Rig.ellipse(Vector2(640, 300), 600 - k * 98, 440 - k * 70, 0, 70), Color("2f5670").lerp(Color("f3cf86"), k / 4.0), 7)
	var tops: Array = ["dd5b47", "f0bd45", "7fae7b", "f7ecd7", "8a6a9a", "4f8ea0"]
	var skins: Array = ["f0b48c", "c98a64", "8a5a44", "f6cfae"]
	for row in 3:
		for i in 14:
			var s: int = i * 17 + row * 41
			var p: Vector2 = Vector2(i * 100 - 20 + row % 2 * 50, 372 + row * 58 - rnd(s) * 18 - absf(sin(TAU * t / 2.4 * 2 + s)) * 7)
			var dark: float = 0.45 - row * 0.15
			sheet([p + Vector2(-34, 90), p + Vector2(-32, 38), p + Vector2(-14, 24), p + Vector2(14, 24), p + Vector2(32, 38), p + Vector2(34, 90)], Color(tops[s % 6]).lerp(Color("23405a"), dark), 5)
			sheet(Rig.ellipse(p, 22, 25, 0, 20), Color(skins[s % 4]).lerp(Color("23405a"), dark), 4)
			for e: float in [-7.0, 7.0]:
				fill(Rig.ellipse(p + Vector2(e, -2), 2.6, 2.6, 0, 10), INK)
			fill(rect(p.x - 5, p.y + 10, 10, 3 + 5 * hurt()), INK)
			if s % 3 == 0:
				sheet(quad(p.x - 20, p.y - 38, p.x + 20, p.y - 38, p.x + 24, p.y - 12, p.x - 24, p.y - 12), Color(tops[(s + 1) % 6]).lerp(Color("23405a"), dark), 3)
			elif s % 3 == 1:
				sheet([p + Vector2(-24, -4), p + Vector2(-20, -28), p + Vector2(4, -34), p + Vector2(24, -20), p + Vector2(23, -6), p + Vector2(6, -14)], Color("3b2a33").lerp(Color("23405a"), dark), 3)
	sheet([Vector2(110, 520), Vector2(1170, 520), Vector2(1400, 652), Vector2(-120, 652)], Color("f3e6cb"), 8)
	sheet([Vector2(260, 545), Vector2(1020, 545), Vector2(1100, 630), Vector2(180, 630)], Color("e7d3ae"), 2)
	ring(530, 150, 1130)
	sheet(rect(-10, 648, W + 20, 90), Color("b23a34"), 8)


func front_fight() -> void:
	curtains()


func hit_fx(at: Vector2, k: float) -> void:
	var a: Vector2 = at + Vector2(-10, 0)
	var r: float = 124 * (0.85 + 0.2 * k)
	sheet(star(a, 11, r, 0.62, 0.15, 0.3), Color("dd5b47"), 7)
	sheet(star(a, 11, r * 0.76, 0.62, 0.4, 0.3), Color("f0bd45"), 6)
	sheet(star(a, 9, r * 0.5, 0.6, 0.1, 0.3), Color("fffaf0"), 5)
	for list: Array in [[foe, "foe", ["head", "eye", "pupil", "mouth", "ear", "hair"]], [hero, "hero", ["cuff_f", "glove_f", "thumb_f"]]]:
		who = list[1]
		for part: Dictionary in list[0].parts:
			if part.id in list[2]:
				paint(part.poly, part.mat, part.id)
	who = ""
	tiles("BOUM !", Vector2(1072, 232), 74, -0.1)


## Mot composé de lettres découpées dans des papiers différents.
func tiles(s: String, at: Vector2, size: float, turn: float) -> void:
	var cols: Array = ["dd5b47", "f7ecd7", "3f7f94", "f0bd45", "f7ecd7", "dd5b47"]
	var x: float = -font_width(s, size) * 0.5 - s.length() * 9
	for i in s.length():
		var w: float = font_width(s[i], size)
		if s[i] != " ":
			var f: Transform2D = Transform2D(turn, at) * Transform2D((rnd(i + 2) - 0.5) * 0.3, Vector2(x + w / 2, (rnd(i + 8) - 0.5) * 22))
			sheet(f * quad(-w / 2 - 9, -size * 0.86, w / 2 + 10, -size * 0.82, w / 2 + 8, size * 0.14, -w / 2 - 10, size * 0.1), Color(cols[i % 6]), 6)
			c.draw_set_transform_matrix(f)
			c.draw_string(FONT, Vector2(-w / 2, 0), s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), INK if i % 3 != 0 or i == 3 else Color("fffaf0"))
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
		x += w + 18 if s[i] != " " else 4.0


func ui() -> void:
	if shot == "camp":
		sheet(rect(806, -10, W, H + 20), Color("4f8ea0"), 12)
		ui_camp()
	else:
		ui_fight()


func torn(r: Rect2, col: Color, h: float, skew: float = 1.5) -> void:
	var p: PackedVector2Array = []
	var k: int = int(r.position.x + r.position.y)
	p.append(r.position + Vector2(rnd(k), rnd(k + 1)) * skew)
	p.append(Vector2(r.end.x, r.position.y) + Vector2(-rnd(k + 2), rnd(k + 3)) * skew)
	p.append(r.end - Vector2(rnd(k + 4), rnd(k + 5)) * skew)
	p.append(Vector2(r.position.x, r.end.y) + Vector2(rnd(k + 6), -rnd(k + 7)) * skew)
	sheet(p, col, h)


func card(r: Rect2, kind: String) -> void:
	match kind:
		"header":
			sheet(rect(-10, -10, W + 20, r.size.y + 10), Color("2b3a4c"), 8)
		"caption":
			torn(r, Color("fffaf0"), 7, 5)
			fill(rect(r.position.x + r.size.x * 0.5 - 40, r.position.y - 9, 80, 18), Color(0.97, 0.85, 0.5, 0.8))
		"goal":
			torn(r, Color("f0bd45"), 7, 5)
			brad(r.position + Vector2(16, 31))
			brad(r.position + Vector2(r.size.x - 16, 31))
		"active":
			torn(Rect2(r.position - Vector2(6, 5), r.size + Vector2(12, 10)), Color("dd5b47"), 7, 4)
			torn(r, Color("fffaf0"), 3, 4)
		"panel":
			torn(r, Color("f7ecd7"), 5, 4)
		"tab_on":
			torn(Rect2(r.position - Vector2(0, 4), r.size + Vector2(0, 8)), Color("dd5b47"), 6, 4)
		"tab":
			torn(r, Color("f7ecd7"), 4, 4)
		"button":
			torn(r, Color("3f7f94"), 4, 3)
		"button_off":
			torn(r, Color("e2d3b6"), 1.5, 3)


func role(name_: String) -> Color:
	return {"header": Color("fffaf0"), "money": Color("f7cf62"), "tab_on": Color("fffaf0"), "accent": Color("c23a2c"), "button": Color("fffaf0"), "button_off": Color("6f6455")}.get(name_, INK)


func title(s: String, pos: Vector2, size: float, r: String = "ink", align: float = 0.0) -> void:
	words(s, pos, size, role(r), align)


func note(s: String, pos: Vector2, size: float, r: String = "ink", align: float = 0.0) -> void:
	plain(s, pos, size, role(r), align)


func bar(r: Rect2, ratio: float, r_: String) -> void:
	fill(rect(r.position.x, r.position.y, r.size.x, r.size.y), Color("a99a80") if r_ != "hero" and r_ != "foe" else Color("16202c"))
	var w: float = r.size.x * ratio
	sheet(rect(r.position.x if r_ != "foe" else r.end.x - w, r.position.y - 1, w, r.size.y + 2), Color("4f9ab0") if r_ == "foe" else Color("dd5b47"), 2.5)
