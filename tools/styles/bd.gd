extends "res://tools/styles/style.gd"
## Bande dessinée : gros nez, gros gants, trait d'encre modulé, couleurs franches.

const INK: Color = Color("241521")
const SHADE: Color = Color("6a4a8c")
const MATS: Dictionary = {"sack": "d9b27a", "potato": "a8743c", "rope": "8a5a30", "wood": "c98a4b", "wood2": "9c5f34", "dark": "5b3427", "awning": "e2483a", "awning2": "fff4de",
	"apple": "e5402f", "lemon": "f7c52d", "leek": "7dbb45", "hen": "fff7e8", "hen2": "f0d3a4", "comb": "e2362c", "beak": "f5a623", "white": "ffffff", "ink": "241521", "mark": "241521",
	"wrap": "fbf3df", "sole": "fff4de", "belt": "fff4de", "stripe": "fff4de", "cuff": "fff4de", "post": "d9dde0", "pad": "e2483a", "pad2": "2f7fc1", "rope1": "f4efe2", "rope2": "e2483a"}


func setup() -> void:
	grip = 1.24
	body = {"bulk": 0.92, "leg_bulk": 0.72, "chest": 1.04, "legs": 0.86, "head": 1.34, "glove": 1.34, "boot": 1.18, "face": "bd"}
	foe_body = {"face": "bd", "hair": "moustache", "bulk": 1.3, "leg_bulk": 0.78, "chest": 1.32, "belly": 16.0, "legs": 0.8, "head": 1.24, "glove": 1.28, "boot": 1.2}
	layer(_paint_world)
	layer(ui)


func tint(mat: String) -> Color:
	var a: bool = who != "foe"
	match mat:
		"skin", "ear":
			return Color("f6b98a") if a else Color("eda084")
		"nose":
			return Color("f08a6a") if a else Color("e06a5c")
		"glove":
			return Color("e2362c") if a else Color("2f7fc1")
		"shorts":
			return Color("e8432f") if a else Color("2a9d8f")
		"boot":
			return Color("3d4a6b") if a else Color("4a3a34")
		"hair":
			return Color("5b2f1f") if a else Color("2c2230")
		"hairlight":
			return Color("b0683c")
	return Color(MATS.get(mat, "ff00ff"))


func paint(poly: PackedVector2Array, mat: String, id: String = "") -> void:
	var col: Color = tint(mat)
	if id in ["mark", "face", "shine", "pupil", "lace", "stripe", "gap", "potato"]:
		fill(poly, Color(col, 0.75) if id == "mark" else col)
		return
	var big: float = 3.0 if who != "" else 2.2
	if id in ["eye", "mouth", "brow", "sole"]:
		big = 1.5
	# Trait plus épais du côté de l'ombre.
	fill(moved(grown(poly, big), Vector2(1.1, 1.5)), INK)
	fill(poly, col)
	if id in ["eye", "mouth", "brow", "sole", "leg", "beak"]:
		return
	var k: float = 1.0 if who != "" else 0.7
	for q: PackedVector2Array in crescent(poly, Vector2(-11, -9) * k):
		fill(q, col.lerp(SHADE, 0.36))
	if mat in ["glove", "nose", "boot", "hair", "apple", "lemon"]:
		for q: PackedVector2Array in crescent(grown(poly, -4 if who != "" else -2), Vector2(4, 5) * k):
			fill(q, col.lightened(0.5))


func ink_line(points: PackedVector2Array, width: float) -> void:
	c.draw_polyline(points, INK, width, true)


func cloud(x: float, y: float, s: float) -> void:
	for p: Vector3 in [Vector3(0, 0, 34), Vector3(38, -14, 42), Vector3(82, -4, 36), Vector3(116, 6, 24), Vector3(-30, 8, 22)]:
		fill(Rig.ellipse(Vector2(x + p.x * s, y + p.y * s), p.z * s, p.z * s), Color("fffaf0"))
	fill(rect(x - 48 * s, y + 6 * s, 186 * s, 26 * s), Color("fffaf0"))


func back_camp() -> void:
	c.draw_polygon(rect(0, 0, W, H), [Color("5fc3e4"), Color("5fc3e4"), Color("fde9b8"), Color("fde9b8")])
	cloud(120 + t * 0.0, 130, 0.9)
	cloud(620, 170, 1.1)
	# Rue du faubourg.
	var x: float = -30
	var walls: Array = ["f2c98f", "e79a78", "f6dfb0", "d98b6a", "f0b98a", "e9d3a6", "dd9a7e"]
	for i in 7:
		var w: float = 118 + rnd(i) * 34
		var y: float = 330 + rnd(i + 11) * 80 - (40 if i % 2 == 0 else 0)
		var wall: Color = Color(walls[i])
		var line: Color = Color("8a5a5a")
		fill(rect(x - 2, y - 2, w + 4, 280), line)
		fill(rect(x, y, w, 280), wall)
		fill(rect(x + w * 0.8, y, w * 0.2, 280), wall.lerp(SHADE, 0.2))
		var roof: PackedVector2Array = [Vector2(x - 12, y + 4), Vector2(x + 16, y - 48), Vector2(x + w - 16, y - 48), Vector2(x + w + 12, y + 4)]
		fill(grown(roof, 2.4), line)
		fill(roof, Color("b5533f") if i % 2 == 0 else Color("6f7f96"))
		for k in 5:
			c.draw_line(roof[0].lerp(roof[3], (k + 1) / 6.0), roof[1].lerp(roof[2], (k + 1) / 6.0), Color(line, 0.5), 2.0, true)
		fill(rect(x + w * 0.62, y - 82, 20, 42), line)
		fill(rect(x + w * 0.62 + 2, y - 80, 16, 40), Color("c96f55"))
		for r in 3:
			for k in 2:
				var q: Rect2 = Rect2(x + 20 + k * w * 0.42, y + 24 + r * 72, 26, 38)
				c.draw_rect(q.grow(4), Color("fff4de"))
				c.draw_rect(q, Color("4e6d8c") if (r + k + i) % 3 else Color("ffd86b"))
				c.draw_rect(Rect2(q.position.x - 15, q.position.y - 2, 10, 42), Color("5f9a86"))
				c.draw_rect(Rect2(q.end.x + 5, q.position.y - 2, 10, 42), Color("5f9a86"))
		x += w
	# Linge qui sèche entre deux façades.
	var rope: PackedVector2Array = []
	for i in 17:
		var u: float = i / 16.0
		rope.append(Vector2(300 + u * 520, 318 + sin(u * PI) * 26))
	c.draw_polyline(rope, Color("8a5a5a"), 2.5, true)
	for i: int in [10, 12, 14]:
		var q: Vector2 = rope[i]
		var sway: float = sin(PI * t + i) * 4
		var cloth: PackedVector2Array = quad(q.x - 14, q.y, q.x + 18, q.y + 1, q.x + 20 + sway, q.y + 42, q.x - 14 + sway, q.y + 40)
		fill(grown(cloth, 1.6), Color("8a5a5a"))
		fill(cloth, [Color("fff4de"), Color("e2483a"), Color("7cc6c0")][int(i / 2.0) % 3])
	c.draw_polygon(rect(0, 590, W, 130), [Color("d9b48c"), Color("d9b48c"), Color("a97f6b"), Color("a97f6b")])
	fill(rect(0, 588, W, 4), Color("8a5a5a"))
	for r in 4:
		for i in 18:
			var y: float = 604 + r * 30
			fill(Rig.smooth([Vector2(i * 56 + r % 2 * 28, y), Vector2(i * 56 + 40 + r % 2 * 28, y), Vector2(i * 56 + 42 + r % 2 * 28, y + 14), Vector2(i * 56 - 2 + r % 2 * 28, y + 14)], 3), Color("c49a7a"))
	for e: Array in [[440, 628, 128], [172, 612, 160], [704, 632, 120], [588, 634, 44]]:
		fill(Rig.ellipse(Vector2(e[0], e[1]), e[2], 11), Color(SHADE, 0.5))


func back_fight() -> void:
	c.draw_polygon(rect(0, 0, W, H), [Color("3a2459"), Color("3a2459"), Color("c2543f"), Color("c2543f")])
	for i in 5:
		var x: float = 160 + i * 240
		c.draw_polygon([Vector2(x - 14, 92), Vector2(x + 14, 92), Vector2(x + 150, 560), Vector2(x - 150, 560)], [Color(1, 0.9, 0.6, 0.4), Color(1, 0.9, 0.6, 0.4), Color(1, 0.9, 0.6, 0.0), Color(1, 0.9, 0.6, 0.0)])
	# Public : chacun sa tête, tous un avis.
	var skins: Array = ["f6c39a", "e0a077", "b8764c", "8a5638", "f3b78e"]
	var tops: Array = ["4fa3a5", "e8b23a", "c9534a", "6a7fc0", "8cab5c", "d98a4a"]
	for row in 3:
		for i in 17:
			var s: int = i * 17 + row * 41
			var jump: float = absf(sin(TAU * t / 2.4 * 2 + s)) * 7 * (1.0 + hurt())
			var p: Vector2 = Vector2(i * 82 - 20 + (row % 2) * 41, 350 + row * 62 - rnd(s) * 14 - jump)
			var fade: Color = Color("5a2f55")
			var dim: float = 0.52 - row * 0.12
			var skin: Color = Color(skins[s % 5]).lerp(fade, dim)
			var line: Color = Color("3a1c3a")
			var top: PackedVector2Array = Rig.smooth([p + Vector2(-38, 90), p + Vector2(-34, 36), p + Vector2(0, 22), p + Vector2(34, 36), p + Vector2(38, 90)])
			fill(grown(top, 2), line)
			fill(top, Color(tops[s % 6]).lerp(fade, dim))
			if rnd(s + 9) > 0.62:
				var arm: PackedVector2Array = Rig.limb(p + Vector2(26, 40), p + Vector2(40, -26), [[0, 8, 8], [1, 7, 7], [1.2, 9, 9]], 1.0)
				fill(grown(arm, 2), line)
				fill(Rig.ellipse(p + Vector2(41, -36), 13, 13), line)
				fill(arm, skin)
				fill(Rig.ellipse(p + Vector2(41, -36), 11, 11), skin)
			fill(Rig.ellipse(p, 24, 27), line)
			fill(Rig.ellipse(p, 22, 25), skin)
			var look: float = 3.0 if p.x < 660 else -3.0
			for e: float in [-7.0, 7.0]:
				fill(Rig.ellipse(p + Vector2(e + look, -4), 5, 6, 0, 14), Color("fff4de").lerp(fade, dim * 0.8))
				fill(Rig.ellipse(p + Vector2(e + look * 1.5, -4), 2.2, 2.6, 0, 10), line)
			fill(Rig.ellipse(p + Vector2(look * 1.6, 5), 6, 4.5, 0, 14), skin.lerp(Color("e2483a"), 0.35))
			fill(Rig.ellipse(p + Vector2(look, 15), 7, 3.5 + 3 * hurt(), 0, 14), line)
			match s % 4:
				0:
					fill(Rig.smooth([p + Vector2(-27, -10), p + Vector2(-20, -30), p + Vector2(8, -34), p + Vector2(25, -18), p + Vector2(34, -11)]), Color(tops[(s + 2) % 6]).lerp(fade, dim))
				1:
					fill(Rig.smooth([p + Vector2(-25, 4), p + Vector2(-26, -20), p + Vector2(0, -36), p + Vector2(26, -20), p + Vector2(24, 0), p + Vector2(12, -16), p + Vector2(-12, -16)]), Color("4a2a22").lerp(fade, dim))
				2:
					fill(Rig.ellipse(p + Vector2(0, -28), 12, 10), Color("e9dccb").lerp(fade, dim))
	fill([Vector2(108, 518), Vector2(1172, 518), Vector2(1400, 652), Vector2(-120, 652)], INK)
	c.draw_polygon([Vector2(110, 521), Vector2(1170, 521), Vector2(1400, 648), Vector2(-120, 648)], [Color("bcd6d2"), Color("bcd6d2"), Color("e9f1e2"), Color("e9f1e2")])
	fill(Rig.ellipse(Vector2(640, 588), 330, 34, 0, 60), Color("d3e3d8"))
	ring(530, 130, 1150)
	fill(rect(0, 648, W, 72), Color("e2483a"))
	fill(rect(0, 648, W, 5), INK)
	fill(rect(0, 700, W, 20), Color("a62f33"))
	fill(Rig.ellipse(Vector2(470, 620), 140, 12), Color(SHADE, 0.55))
	fill(Rig.ellipse(Vector2(806, 614), 140, 12), Color(SHADE, 0.55))


func hit_fx(at: Vector2, k: float) -> void:
	var r: float = 128 * (0.8 + 0.25 * k)
	var a: Vector2 = at + Vector2(-14, 0)
	fill(star(a, 12, r + 7, 0.62, 0.15, 0.5), INK)
	fill(star(a, 12, r, 0.6, 0.15, 0.5), Color("ffd23f"))
	fill(star(a, 12, r * 0.68, 0.6, 0.35, 0.4), Color("fff7e0"))
	for list: Array in [[foe, "foe", ["head", "eye", "pupil", "brow", "nose", "mouth", "ear", "hair"]], [hero, "hero", ["cuff_f", "glove_f", "thumb_f"]]]:
		who = list[1]
		for part: Dictionary in list[0].parts:
			if part.id in list[2]:
				paint(part.poly, part.mat, part.id)
	who = ""
	# Gouttes, dent et onomatopée.
	for i in 6:
		var d: Vector2 = Vector2.from_angle(-1.5 + i * 0.34) * (110 + 70 * k + rnd(i) * 40)
		var q: Vector2 = foe.points.head + d
		var ang: float = d.angle()
		var drop: PackedVector2Array = Transform2D(ang, q) * Rig.smooth([Vector2(-16, 0), Vector2(2, -6), Vector2(9, 0), Vector2(2, 6)])
		fill(grown(drop, 2.2), INK)
		fill(drop, Color("8fe0f5"))
	bounce("PAF !", Vector2(1082, 262), 118, Color("ffd23f"), -0.14)


## Lettrage de bande dessinée : chaque lettre danse un peu.
func bounce(s: String, at: Vector2, size: float, col: Color, turn: float) -> void:
	var x: float = -font_width(s, size) * 0.5 - s.length() * 2.0
	for pass_ in 3:
		var px: float = x
		for i in s.length():
			var ch: String = s[i]
			var f: Transform2D = Transform2D(turn, at) * Transform2D((rnd(i + 3) - 0.5) * 0.26, Vector2(px, (rnd(i) - 0.5) * size * 0.16))
			c.draw_set_transform_matrix(f)
			match pass_:
				0:
					c.draw_string_outline(FONT, Vector2(5, 7), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), 26, INK)
				1:
					c.draw_string_outline(FONT, Vector2.ZERO, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), 22, INK)
				2:
					c.draw_string_outline(FONT, Vector2.ZERO, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), 6, col)
					c.draw_string(FONT, Vector2.ZERO, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), col)
			px += font_width(ch, size) + 4.0
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func ui() -> void:
	if shot == "camp":
		fill(rect(806, 0, W - 806, H), Color("fff1d0"))
		fill(rect(802, 0, 5, H), INK)
		for r in 18:
			for i in 12:
				fill(Rig.ellipse(Vector2(830 + i * 40 + r % 2 * 20, 70 + r * 38), 4, 4, 0, 10), Color("fbe2ac"))
		ui_camp()
	else:
		ui_fight()


func round_box(r: Rect2, col: Color, radius: int, edge: float = 3.0, drop: float = 4.0) -> void:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = INK
	s.set_corner_radius_all(radius)
	s.corner_detail = 10
	if drop > 0:
		c.draw_style_box(s, Rect2(r.position + Vector2(0, drop), r.size))
	s.bg_color = col
	s.border_color = INK
	s.set_border_width_all(int(edge))
	c.draw_style_box(s, r)


func card(r: Rect2, kind: String) -> void:
	match kind:
		"header":
			fill(rect(0, 0, W, r.size.y), Color("2f5d8a"))
			fill(rect(0, r.size.y - 4, W, 4), INK)
		"caption":
			round_box(r, Color("ffe08a"), 6)
		"goal":
			round_box(r, Color("ffd23f"), 14)
		"active":
			round_box(r, Color("ffffff"), 14, 5)
		"panel":
			round_box(r, Color("ffffff"), 14)
		"tab_on":
			round_box(r, Color("e2483a"), 10)
		"tab":
			round_box(r, Color("ffffff"), 10)
		"button":
			round_box(r, Color("3fa35b"), 10)
		"button_off":
			round_box(r, Color("e6dcc6"), 10, 2, 0)


func role(name_: String) -> Color:
	return {"header": Color.WHITE, "money": Color("ffd23f"), "tab_on": Color.WHITE, "accent": Color("d63a2c"), "button": Color.WHITE, "button_off": Color("75665c")}.get(name_, INK)


func title(s: String, pos: Vector2, size: float, r: String = "ink", align: float = 0.0) -> void:
	if r in ["header", "money", "tab_on", "button"]:
		halo(s, pos + Vector2(0, 1.5), size, INK, 7, align)
	halo(s, pos, size, role(r), 1.5, align)
	words(s, pos, size, role(r), align)


func note(s: String, pos: Vector2, size: float, r: String = "ink", align: float = 0.0) -> void:
	plain(s, pos, size, role(r), align)


func bar(r: Rect2, ratio: float, r_: String) -> void:
	var rad: int = int(r.size.y / 2)
	var small: bool = r.size.y < 12
	round_box(r, Color("cdbfae"), rad, 2 if small else 3, 0)
	var g: Rect2 = r.grow(-2 if small else -3)
	var w: float = g.size.x * ratio
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color("2f9fd6") if r_ == "foe" else Color("f0572f")
	s.set_corner_radius_all(rad - 2)
	c.draw_style_box(s, Rect2(g.position.x if r_ != "foe" else g.end.x - w, g.position.y, w, g.size.y))
	if not small:
		s.bg_color = Color(1, 1, 1, 0.45)
		s.set_corner_radius_all(2)
		c.draw_style_box(s, Rect2((g.position.x if r_ != "foe" else g.end.x - w) + 6, g.position.y + 3, w - 12, 4))
