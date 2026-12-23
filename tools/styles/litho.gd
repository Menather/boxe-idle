extends "res://tools/styles/style.gd"
## Affiche lithographiée : quatre encres, grandes ombres noires, trames de points.
## Une couleur dessinée avec une opacité partielle devient une trame.

const PAPER: Color = Color("f3e2bd")
const INK: Color = Color("14202e")
const RED: Color = Color("cf3420")
const GOLD: Color = Color("eba42b")

const SCREEN: String = "
shader_type canvas_item;
varying float dens;
void vertex() { dens = COLOR.a; }
void fragment() {
	if (dens < 0.98) {
		vec2 p = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819)) * (FRAGCOORD.xy / 11.0);
		float d = length(fract(p) - 0.5);
		float r = sqrt(dens / 3.1416) * 1.08;
		COLOR.a = 1.0 - smoothstep(r - 0.05, r + 0.05, d);
	}
}"
const PRINT: String = "
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i), hash(i+vec2(1,0)), f.x), mix(hash(i+vec2(0,1)), hash(i+vec2(1,1)), f.x), f.y); }
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE; vec2 f = FRAGCOORD.xy;
	vec2 wob = (vec2(noise(f / 5.0), noise(f / 5.0 + 40.0)) - 0.5) * 2.2;
	vec3 a = texture(scr, SCREEN_UV + wob * px).rgb;
	vec3 b = texture(scr, SCREEN_UV + (wob + vec2(3.0, 2.0)) * px).rgb;
	vec3 col = vec3(a.r, mix(a.g, b.g, 0.6), b.b);
	float wear = noise(f / 3.0) * 0.6 + noise(f / 60.0) * 0.5;
	col = mix(col, vec3(0.953, 0.886, 0.741), smoothstep(0.86, 0.98, wear) * 0.55);
	col *= 1.0 - hash(floor(f / 2.0)) * 0.08 - noise(f / vec2(40.0, 3.0)) * 0.05;
	COLOR = vec4(col, 1.0);
}"

const MATS: Dictionary = {"sack": "p", "potato": "g", "wood": "g", "wood2": "i", "dark": "i", "awning": "r", "awning2": "p", "apple": "r", "lemon": "g", "leek": "p",
	"hen": "p", "hen2": "g", "comb": "r", "beak": "g", "white": "p", "ink": "i", "rope": "i", "mark": "i", "post": "i", "pad": "r", "pad2": "g", "rope1": "p", "rope2": "r",
	"wrap": "p", "boot": "i", "sole": "p", "hair": "i", "hairlight": "g", "belt": "p", "stripe": "p", "cuff": "p"}


func setup() -> void:
	foe_x = 756.0
	body = {"bulk": 1.12, "leg_bulk": 1.08, "chest": 1.12}
	foe_body.merge({"bulk": 1.26, "leg_bulk": 1.12, "chest": 1.2}, true)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = SCREEN
	layer(_paint_world, m)
	layer(ui, m)
	post(PRINT)


func tint(mat: String) -> Color:
	match mat:
		"skin", "nose", "ear":
			return PAPER if who == "hero" else GOLD
		"glove", "shorts":
			return RED if who == "hero" else PAPER
		"belt", "stripe", "cuff":
			return PAPER if who == "hero" else RED
	return {"g": GOLD, "r": RED, "p": PAPER, "i": INK}[MATS.get(mat, "i")]


func paint(poly: PackedVector2Array, mat: String, id: String = "") -> void:
	var col: Color = tint(mat)
	if id in ["mark", "face", "shine", "eye", "pupil", "lace", "stripe", "potato"]:
		fill(poly, col)
		return
	var person: bool = who != ""
	var night: bool = shot == "fight"
	fill(moved(grown(poly, 3.0), Vector2(1.0, 1.6)), INK)
	fill(poly, col)
	if id == "ear":
		return
	if col == INK:
		for q: PackedVector2Array in crescent(poly, Vector2(5, 3)):
			fill(q, PAPER if person else Color(GOLD, 0.6))
		return
	var k: float = 1.0 if person else 0.75
	# La lumière vient de la gauche : une trame rouge, puis l'encre pleine.
	var away: float = -1.0 if not night or who == "hero" else 1.0
	if night and who == "hero":
		away = 1.0
	if night and who == "foe":
		away = -1.0
	for q: PackedVector2Array in crescent(poly, Vector2(17 * away, -9) * k):
		fill(q, Color(INK if col == RED else RED, 0.42))
	for q: PackedVector2Array in crescent(poly, Vector2(8 * away, -5) * k):
		fill(q, INK)
	if person and mat in ["glove", "shorts"]:
		for q: PackedVector2Array in crescent(grown(poly, -4), Vector2(-4 * away, 5)):
			fill(q, PAPER if col == RED else GOLD)


func sack_mark(f: Transform2D) -> void:
	stencil(f, INK)


func rays(at: Vector2, n: int, color: Color, turn: float) -> void:
	for i in n:
		var a: float = TAU * i / n + turn
		c.draw_colored_polygon([at + Vector2.from_angle(a) * 40, at + Vector2.from_angle(a) * 1500, at + Vector2.from_angle(a + PI / n) * 1500], color)


func back_camp() -> void:
	var sun: Vector2 = Vector2(440, 330)
	fill(rect(0, 0, W, H), RED)
	rays(sun, 22, Color(GOLD, 0.5), 0.05)
	fill(Rig.ellipse(sun, 262, 262, 0, 90), GOLD)
	for k in 3:
		c.draw_arc(sun, 276 + k * 14, 0, TAU, 90, GOLD, 5 - k * 1.5)
	# Faubourg : toits et cheminées d'usine.
	var x: float = -20
	var i: int = 0
	while x < 860:
		var w: float = 54 + rnd(i) * 54
		var h: float = 70 + rnd(i + 30) * 80
		var y: float = 604 - h
		fill([Vector2(x, 604), Vector2(x, y), Vector2(x + w * 0.5, y - 26), Vector2(x + w, y), Vector2(x + w, 604)], INK)
		if i % 4 == 2:
			fill(quad(x + 12, y - 110, x + 30, y - 110, x + 34, y, x + 8, y), INK)
			for s in 4:
				fill(Rig.ellipse(Vector2(x + 26 + s * 20, y - 126 - s * 16), 13 + s * 6, 10 + s * 5), INK if s == 0 else Color(INK, 0.6 - s * 0.12))
		for r in 2:
			if rnd(i * 7 + r) > 0.35:
				fill(rect(x + 14 + r * 22, y + 18 + r * 8, 10, 15), GOLD)
		x += w
		i += 1
	fill(rect(0, 596, W, 130), GOLD)
	fill(rect(0, 596, W, 5), INK)
	for k in 3:
		fill(rect(0, 648 + k * 26, W, 26), Color(RED, 0.2 + k * 0.17))
	fill(Rig.ellipse(Vector2(500, 632), 190, 13), INK)
	fill(Rig.ellipse(Vector2(200, 612), 200, 12), INK)
	fill(Rig.ellipse(Vector2(720, 628), 120, 11), INK)


func back_fight() -> void:
	var at: Vector2 = Vector2(690, 260)
	fill(rect(0, 0, W, H), RED)
	rays(at, 26, INK, 0.03)
	for r: Array in [[470, 0.25], [390, 0.4], [320, 0.6]]:
		fill(Rig.ellipse(at, r[0], r[0], 0, 80), Color(GOLD, r[1]))
	fill(Rig.ellipse(at, 262, 262, 0, 90), GOLD)
	# Public en chapeaux.
	for row in 3:
		for i in 23:
			var s: int = i * 13 + row * 57
			var bob: float = sin(TAU * t / 2.4 * 2 + s) * 2.5
			var p: Vector2 = Vector2(i * 60 - 20 + row * 26 % 60, 404 + row * 46 - rnd(s) * 16 + bob)
			var col: Color = INK
			var g: float = 19 + row * 2
			fill(moved(Rig.ellipse(p, g, g * 1.15), Vector2(-3, -2)), RED if row < 2 else GOLD)
			fill(Rig.smooth([p + Vector2(-42, 110), p + Vector2(-36, 34), p + Vector2(-10, 20), p + Vector2(10, 20), p + Vector2(36, 34), p + Vector2(42, 110)]), col)
			fill(Rig.ellipse(p, g, g * 1.15), col)
			if rnd(s + 5) > 0.45:
				fill(Rig.ellipse(p + Vector2(0, -11), g * 1.7, 5), col)
				fill(quad(p.x - g * 0.9, p.y - 32, p.x + g * 0.8, p.y - 34, p.x + g, p.y - 10, p.x - g, p.y - 10), col)
				fill(quad(p.x - g * 0.95, p.y - 18, p.x + g * 0.95, p.y - 19, p.x + g, p.y - 13, p.x - g, p.y - 13), RED if s % 2 == 0 else PAPER)
	fill([Vector2(110, 520), Vector2(1170, 520), Vector2(1400, 652), Vector2(-120, 652)], PAPER)
	fill([Vector2(110, 520), Vector2(1170, 520), Vector2(1200, 540), Vector2(76, 540)], Color(INK, 0.5))
	fill([Vector2(-60, 616), Vector2(1340, 616), Vector2(1400, 652), Vector2(-120, 652)], Color(RED, 0.35))
	ring(530, 130, 1150)
	fill(rect(0, 648, W, 80), INK)
	fill(rect(0, 648, W, 6), RED)
	fill(Rig.ellipse(Vector2(470, 620), 150, 14), INK)
	fill(Rig.ellipse(Vector2(780, 616), 150, 14), INK)


func hit_fx(at: Vector2, k: float) -> void:
	var r: float = 95 * (0.75 + 0.35 * k)
	fill(star(at + Vector2(-6, 0), 11, r * 1.12, 0.5, 0.2, 0.7), INK)
	fill(star(at + Vector2(-6, 0), 11, r, 0.48, 0.2, 0.7), PAPER)
	fill(star(at + Vector2(-6, 0), 9, r * 0.55, 0.5, 0.5, 0.5), RED)
	# Le visage et le gant restent lisibles devant l'éclat.
	who = "foe"
	for part: Dictionary in foe.parts:
		if part.id in ["head", "face", "ear", "hair"]:
			paint(part.poly, part.mat, part.id)
	who = "hero"
	for part: Dictionary in hero.parts:
		if part.id in ["cuff_f", "glove_f", "thumb_f"]:
			paint(part.poly, part.mat, part.id)
	who = ""
	c.draw_set_transform(Vector2(1040, 236), -0.13)
	halo("BING !", Vector2.ZERO, 104, INK, 22, 0.5)
	words("BING !", Vector2.ZERO, 104, PAPER, 0.5)
	c.draw_set_transform(Vector2.ZERO)


func ui() -> void:
	if shot == "camp":
		fill(quad(806, 0, W, 0, W, H, 806, H), PAPER)
		fill(rect(800, 0, 7, H), INK)
		ui_camp()
	else:
		ui_fight()


func card(r: Rect2, kind: String) -> void:
	var p: PackedVector2Array = rect(r.position.x, r.position.y, r.size.x, r.size.y)
	match kind:
		"header":
			fill(p, INK)
			fill(rect(0, r.end.y, W, 5), RED)
		"caption":
			fill(p, INK)
		"goal":
			fill(p, GOLD)
			fill(rect(r.position.x, r.position.y, r.size.x, 4), INK)
			fill(rect(r.position.x, r.end.y - 4, r.size.x, 4), INK)
		"active":
			fill(p, INK)
			fill(rect(r.position.x + 5, r.position.y + 5, r.size.x - 10, r.size.y - 10), Color("f9edd0"))
			fill(rect(r.position.x, r.position.y, 9, r.size.y), RED)
		"panel":
			c.draw_rect(r.grow(-1.5), INK, false, 3)
		"tab_on":
			fill(p, INK)
		"tab":
			fill(rect(r.position.x, r.end.y - 4, r.size.x, 4), INK)
		"button":
			fill(p, RED)
		"button_off":
			c.draw_rect(r.grow(-1), Color("8c8573"), false, 2)


func role(name_: String) -> Color:
	return {"header": PAPER, "money": GOLD, "tab_on": PAPER, "caption": PAPER, "accent": RED, "button": PAPER, "button_off": Color("6d6a60")}.get(name_, INK)


func title(s: String, pos: Vector2, size: float, r: String = "ink", align: float = 0.0) -> void:
	words(s, pos, size, role(r), align)


func note(s: String, pos: Vector2, size: float, r: String = "ink", align: float = 0.0) -> void:
	plain(s, pos, size, role(r), align)


func bar(r: Rect2, ratio: float, r_: String) -> void:
	fill(rect(r.position.x, r.position.y, r.size.x, r.size.y), INK if r_ != "hero" and r_ != "foe" else PAPER)
	var g: float = 3.0 if r.size.y > 12 else 2.0
	var i: Rect2 = r.grow(-g)
	fill(rect(i.position.x, i.position.y, i.size.x, i.size.y), PAPER if r_ != "hero" and r_ != "foe" else INK)
	var w: float = i.size.x * ratio
	fill(rect(i.position.x if r_ != "foe" else i.end.x - w, i.position.y, w, i.size.y), GOLD if r_ == "foe" else RED)
