class_name PropArt
extends Control
## Petits objets d'affiche : vignettes des événements et formes des trophées.
## Repère : origine au centre, environ 100 px de côté, y vers le bas.

## Hauteur du point d'interrogation d'un secret.
const LETTER: float = 104.0

var colors: Poster
var prop: String = ""
## Trophée pas encore gagné : une ombre tramée.
var ghost: bool = false


static func create(palette: Poster, prop_: String, area: Vector2, ghost_: bool = false) -> PropArt:
	var art: PropArt = PropArt.new()
	art.colors = palette
	art.prop = prop_
	art.ghost = ghost_
	art.custom_minimum_size = area
	art.clip_contents = true
	art.material = Press.material()
	art.mouse_filter = MOUSE_FILTER_IGNORE
	return art


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), colors.paper if ghost else colors.main)
	if not ghost:
		Press.rays(self, size * 0.5, 9, Press.dots(colors.second, 0.5), 0.2, 300)
	var s: float = minf(size.x, size.y) / 124.0
	paint(self, prop, Transform2D(0.0, Vector2(s, s), 0.0, size * 0.5), colors, ghost)
	draw_rect(Rect2(Vector2.ZERO, size), colors.ink, false, 5.0)


static func paint(ci: CanvasItem, prop_: String, f: Transform2D, colors: Poster, ghost_: bool = false) -> void:
	var k: float = 0.62 * f.get_scale().y
	var gray: Color = Press.dots(colors.ink, 0.2)
	var form: Callable = func(poly: PackedVector2Array, color: Color, depth: float = 1.0) -> void:
		if ghost_:
			Press.fill(ci, f * poly, gray)
		else:
			Press.form(ci, f * poly, color, colors, k * depth)
	var flat: Callable = func(poly: PackedVector2Array, color: Color) -> void:
		if not ghost_:
			Press.flat(ci, f * poly, color)
	var star: Callable = func(at: Vector2, r: float, color: Color) -> void:
		flat.call(Press.star(at, 5, r, 0.42, -PI / 2), color)
	match prop_:
		"coupe":
			for side: float in [-1.0, 1.0]:
				form.call(_ring(Vector2(side * 27, -20), 15, 8), colors.second, 0.5)
			form.call(Press.box(-7, 10, 14, 24), colors.second, 0.6)
			form.call(Press.box(-24, 32, 48, 14), colors.ink, 0.6)
			form.call(Press.smooth([Vector2(-30, -42), Vector2(0, -44), Vector2(30, -42), Vector2(27, -10), Vector2(12, 14), Vector2(-12, 14), Vector2(-27, -10)]), colors.second)
			star.call(Vector2(0, -16), 13, colors.main)
		"medaille":
			form.call([Vector2(-26, -46), Vector2(-6, -46), Vector2(10, 4), Vector2(-8, 8)], colors.paper, 0.6)
			form.call([Vector2(26, -46), Vector2(6, -46), Vector2(-10, 4), Vector2(8, 8)], colors.ink, 0.6)
			form.call(Press.ellipse(Vector2(0, 20), 27, 27), colors.second)
			star.call(Vector2(0, 21), 16, colors.main)
		"gant":
			form.call(Press.smooth([Vector2(-24, 14), Vector2(-32, -14), Vector2(-20, -40), Vector2(10, -46), Vector2(32, -30), Vector2(33, -4), Vector2(20, 16)]), colors.second if not ghost_ else colors.ink)
			form.call(Press.smooth([Vector2(-26, 8), Vector2(-40, -6), Vector2(-36, -22), Vector2(-24, -22), Vector2(-10, -6), Vector2(-12, 8)]), colors.second, 0.7)
			form.call(Press.box(-22, 16, 42, 28), colors.paper, 0.7)
			flat.call(Press.box(-22, 26, 42, 5), colors.ink)
		"etoile":
			form.call(Press.box(-24, 34, 48, 12), colors.ink, 0.6)
			form.call(Press.box(-4, 18, 8, 18), colors.ink, 0.4)
			form.call(Press.star(Vector2(0, -10), 5, 40, 0.45, -PI / 2), colors.second)
			star.call(Vector2(0, -9), 17, colors.paper)
		"bocal":
			form.call(Press.smooth([Vector2(-24, -28), Vector2(24, -28), Vector2(30, -8), Vector2(29, 36), Vector2(20, 45), Vector2(-20, 45), Vector2(-29, 36), Vector2(-30, -8)]), colors.paper)
			flat.call(Press.smooth([Vector2(-23, 6), Vector2(0, 10), Vector2(23, 6), Vector2(22, 34), Vector2(-22, 34)]), colors.main)
			form.call(Press.box(-25, -44, 50, 17), colors.second, 0.6)
			for i in 3:
				flat.call(Press.ellipse(Vector2(-12 + i * 12, 20 - (i % 2) * 7), 5, 5, 0.0, 12), colors.paper)
		"chaussure":
			form.call(Press.smooth([Vector2(-26, -44), Vector2(8, -44), Vector2(8, -4), Vector2(34, 8), Vector2(42, 26), Vector2(38, 34), Vector2(-26, 34), Vector2(-28, 0)]), colors.second)
			form.call(Press.box(-29, 33, 72, 10), colors.ink, 0.5)
			for i in 4:
				flat.call(f_box(-4 + i * 3, -34 + i * 11, 17, 4), colors.paper)
		"carton":
			form.call(Press.box(-36, -22, 72, 62), colors.second)
			form.call([Vector2(-36, -22), Vector2(-46, -40), Vector2(-8, -40), Vector2(0, -22)], colors.paper, 0.6)
			form.call([Vector2(36, -22), Vector2(46, -40), Vector2(8, -40), Vector2(0, -22)], colors.paper, 0.6)
			flat.call(Press.box(-6, -20, 12, 58), colors.main)
		"plaque":
			form.call(Press.box(-40, -40, 80, 78), colors.ink)
			form.call(Press.box(-29, -30, 58, 56), colors.second, 0.6)
			star.call(Vector2(0, -8), 16, colors.main)
			for i in 2:
				flat.call(Press.box(-20 + i * 4, 10 + i * 7, 40 - i * 8, 3), colors.ink)
		"lettre":
			form.call(Press.box(-46, -30, 92, 62), colors.paper)
			flat.call([Vector2(-45, -29), Vector2(45, -29), Vector2(0, 10)], colors.second)
			Press.outline(ci, f * PackedVector2Array([Vector2(-45, -29), Vector2(45, -29), Vector2(0, 10)]), colors.ink, 3.5 * k)
			form.call(Press.ellipse(Vector2(0, 8), 11, 11), colors.main, 0.5)
		"piece":
			for i in 3:
				form.call(Press.ellipse(Vector2(-22, 34 - i * 12), 26, 9), colors.second, 0.5)
			form.call(Press.ellipse(Vector2(14, -10), 32, 32), colors.second)
			flat.call(Press.ellipse(Vector2(14, -10), 23, 23), colors.paper)
			star.call(Vector2(14, -9), 17, colors.main)
		"photo":
			form.call(Press.box(-46, -22, 92, 60), colors.ink)
			form.call(Press.box(-20, -38, 34, 17), colors.ink, 0.6)
			form.call(Press.ellipse(Vector2(0, 8), 24, 24), colors.paper)
			flat.call(Press.ellipse(Vector2(0, 8), 14, 14), colors.ink)
			flat.call(Press.ellipse(Vector2(-5, 3), 4, 4, 0.0, 12), colors.paper)
			form.call(Press.star(Vector2(34, -36), 8, 20, 0.5), colors.second, 0.5)
		"poule":
			form.call(Press.smooth([Vector2(-30, 8), Vector2(-48, -26), Vector2(-28, -20), Vector2(-6, -8), Vector2(10, -30), Vector2(22, -42), Vector2(36, -34), Vector2(36, -6), Vector2(20, 22), Vector2(-14, 26)]), colors.paper)
			form.call(Press.smooth([Vector2(-20, 0), Vector2(6, -2), Vector2(2, 14), Vector2(-18, 14)]), colors.second, 0.6)
			form.call(Press.smooth([Vector2(16, -40), Vector2(16, -54), Vector2(24, -48), Vector2(30, -56), Vector2(34, -40)]), colors.main if not ghost_ else colors.ink, 0.4)
			form.call([Vector2(35, -32), Vector2(50, -25), Vector2(35, -20)], colors.second, 0.4)
			flat.call(Press.ellipse(Vector2(28, -30), 3, 3, 0.0, 10), colors.ink)
			for x: float in [-6.0, 10.0]:
				flat.call(Press.box(x, 25, 5, 18), colors.ink)
				flat.call(Press.box(x, 41, 14, 5), colors.ink)
		"sandwich":
			form.call(Press.smooth([Vector2(-46, 14), Vector2(46, 14), Vector2(42, 34), Vector2(-42, 34)]), colors.second)
			form.call(Press.smooth([Vector2(-50, 4), Vector2(-20, 14), Vector2(0, 5), Vector2(22, 15), Vector2(50, 4), Vector2(44, -4), Vector2(-44, -4)]), colors.paper, 0.6)
			form.call(Press.box(-44, -12, 88, 10), colors.ink, 0.5)
			form.call(Press.smooth([Vector2(-46, -12), Vector2(-38, -34), Vector2(0, -42), Vector2(38, -34), Vector2(46, -12)]), colors.second)
			for i in 5:
				flat.call(Press.ellipse(Vector2(-26 + i * 13, -26 - (i % 2) * 6), 3, 2, 0.4, 10), colors.ink)
		"glace":
			form.call(Press.smooth([Vector2(-20, -28), Vector2(20, -28), Vector2(38, -4), Vector2(36, 28), Vector2(14, 42), Vector2(-14, 42), Vector2(-36, 28), Vector2(-38, -4)]), colors.second)
			form.call(Press.box(-16, -46, 32, 19), colors.ink, 0.6)
			form.call(Press.box(-14, -4, 28, 28), colors.paper, 0.6)
			flat.call(Press.box(-3, 1, 6, 18), colors.main)
			flat.call(Press.box(-9, 7, 18, 6), colors.main)
		"camion":
			form.call(Press.box(-50, -34, 64, 56), colors.paper)
			form.call([Vector2(14, -16), Vector2(36, -16), Vector2(50, 4), Vector2(50, 22), Vector2(14, 22)], colors.second)
			flat.call([Vector2(22, -9), Vector2(33, -9), Vector2(41, 4), Vector2(22, 4)], colors.ink)
			flat.call(Press.box(-42, -8, 48, 7), colors.main)
			for x: float in [-30.0, 30.0]:
				form.call(Press.ellipse(Vector2(x, 26), 13, 13), colors.ink, 0.5)
				flat.call(Press.ellipse(Vector2(x, 26), 5, 5, 0.0, 12), colors.paper)
		"radio":
			flat.call([Vector2(20, -26), Vector2(40, -54), Vector2(44, -52), Vector2(26, -24)], colors.ink)
			form.call(Press.box(-48, -26, 96, 62), colors.second)
			for x: float in [-26.0, 26.0]:
				form.call(Press.ellipse(Vector2(x, 10), 17, 17), colors.ink, 0.5)
				flat.call(Press.ellipse(Vector2(x, 10), 7, 7, 0.0, 14), colors.paper)
			flat.call(Press.box(-34, -18, 68, 8), colors.paper)
			flat.call(Press.box(8, -20, 4, 12), colors.main)
		"os":
			for side: float in [-1.0, 1.0]:
				for y: float in [-10.0, 10.0]:
					form.call(Press.ellipse(Vector2(side * 34, y), 13, 13), colors.paper, 0.5)
			form.call(Press.box(-34, -9, 68, 18), colors.paper, 0.5)
			flat.call(Press.box(-36, -6, 72, 12), colors.paper)
		"gateau":
			form.call(Press.box(-42, 4, 84, 34), colors.second)
			form.call(Press.smooth([Vector2(-44, -10), Vector2(44, -10), Vector2(43, 10), Vector2(24, 20), Vector2(10, 10), Vector2(-8, 21), Vector2(-24, 10), Vector2(-43, 14)]), colors.paper, 0.6)
			for i in 3:
				form.call(Press.box(-26 + i * 22, -32, 8, 24), colors.ink, 0.3)
				flat.call(Press.smooth([Vector2(-22 + i * 22, -48), Vector2(-16 + i * 22, -38), Vector2(-22 + i * 22, -32), Vector2(-28 + i * 22, -38)]), colors.second)
		"horloge":
			for x: float in [-24.0, 24.0]:
				form.call(Press.ellipse(Vector2(x, -34), 14, 11, signf(x) * 0.6), colors.second, 0.5)
				flat.call(Press.box(x - 4, 28, 8, 16), colors.ink)
			form.call(Press.ellipse(Vector2(0, 2), 37, 37), colors.ink)
			flat.call(Press.ellipse(Vector2(0, 2), 27, 27), colors.paper)
			flat.call(Press.box(-2.5, -20, 5, 24), colors.ink)
			flat.call(Press.box(-2, 0, 18, 5), colors.main)
		"secret":
			var wide: float = Poster.FONT.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(LETTER)).x
			ci.draw_set_transform_matrix(f)
			ci.draw_string(Poster.FONT, Vector2(-wide * 0.5, LETTER * 0.36), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(LETTER), Color(colors.ink, 0.4))
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		"sommeil":
			form.call(Press.smooth([Vector2(-46, 14), Vector2(-40, -4), Vector2(0, 2), Vector2(40, -4), Vector2(46, 14), Vector2(42, 38), Vector2(0, 34), Vector2(-42, 38)]), colors.paper)
			for z: Array in [[Vector2(-26, -14), 20.0], [Vector2(2, -28), 27.0], [Vector2(32, -30), 34.0]]:
				var r: float = z[1] * 0.5
				form.call(Transform2D(0.0, z[0]) * PackedVector2Array([Vector2(-r, -r), Vector2(r, -r), Vector2(r, -r * 0.45), Vector2(-r * 0.2, r * 0.45), Vector2(r, r * 0.45),
					Vector2(r, r), Vector2(-r, r), Vector2(-r, r * 0.45), Vector2(r * 0.2, -r * 0.45), Vector2(-r, -r * 0.45)]), colors.second, 0.4)
		"pansement":
			for turn: float in [-0.75, 0.75]:
				var strip: Transform2D = Transform2D(turn, Vector2.ZERO)
				form.call(strip * Press.smooth([Vector2(-50, -13), Vector2(50, -13), Vector2(56, 0), Vector2(50, 13), Vector2(-50, 13), Vector2(-56, 0)]), colors.second, 0.6)
				for x: float in [-40.0, -28.0, 28.0, 40.0]:
					flat.call(strip * Press.ellipse(Vector2(x, 0), 2.6, 2.6, 0.0, 10), colors.ink)
			form.call(Transform2D(0.75, Vector2.ZERO) * Press.box(-15, -13, 30, 26), colors.paper, 0.5)
		"megaphone":
			form.call([Vector2(-14, 8), Vector2(4, 8), Vector2(12, 42), Vector2(-4, 42)], colors.ink, 0.5)
			form.call([Vector2(-30, -14), Vector2(26, -42), Vector2(26, 34), Vector2(-30, 12)], colors.second)
			form.call(Press.box(-46, -14, 18, 27), colors.ink, 0.5)
			form.call(Press.ellipse(Vector2(27, -4), 9, 39), colors.paper, 0.5)
			for i in 3:
				flat.call(Transform2D((i - 1) * 0.5, Vector2(34, -4)) * Press.box(8, -2.5, 15, 5), colors.ink)
		"tortue":
			if ghost_:
				form.call(Press.ellipse(Vector2(0, 4), 44, 30), colors.paper)
			else:
				Turtle.draw(ci, colors, f * Vector2(-20, 32), 0.58 * f.get_scale().y, 0.4, -1.0)
		"chrono":
			form.call(Press.box(-7, -52, 14, 18), colors.ink, 0.5)
			form.call(Transform2D(0.7, Vector2(30, -28)) * Press.box(-6, -7, 12, 14), colors.ink, 0.4)
			form.call(Press.ellipse(Vector2(0, 6), 39, 39), colors.second)
			flat.call(Press.ellipse(Vector2(0, 6), 29, 29), colors.paper)
			for i in 12:
				flat.call(Transform2D(TAU * i / 12.0, Vector2(0, 6)) * Press.box(22, -1.5, 5, 3), colors.ink)
			flat.call([Vector2(0, 6), Vector2(0, -21), Vector2(16, -14)], colors.main)
			flat.call(Press.ellipse(Vector2(0, 6), 5, 5, 0.0, 12), colors.ink)
		"boite":
			form.call(Press.smooth([Vector2(-50, 6), Vector2(-40, -10), Vector2(40, -10), Vector2(50, 6), Vector2(50, 26), Vector2(38, 40), Vector2(-38, 40), Vector2(-50, 26)]), colors.second)
			flat.call(Press.smooth([Vector2(-42, 6), Vector2(-34, -4), Vector2(34, -4), Vector2(42, 6), Vector2(34, 15), Vector2(-34, 15)]), colors.ink)
			for i in 3:
				var at: Vector2 = Vector2(-22 + i * 22, 3)
				form.call(Press.smooth([at + Vector2(0, -26), at + Vector2(9, -14), at + Vector2(7, 6), at + Vector2(-7, 6), at + Vector2(-9, -14)]), colors.paper, 0.4)
				flat.call(Press.ellipse(at + Vector2(-2, -14), 2.6, 2.6, 0.0, 10), colors.ink)
			form.call(Press.box(-50, -46, 100, 17), colors.main if not ghost_ else colors.ink, 0.5)
		"valise":
			form.call(_ring(Vector2(0, -24), 16, 9), colors.ink, 0.4)
			form.call(Press.box(-46, -24, 92, 62), colors.second)
			for x: float in [-30.0, 20.0]:
				flat.call(Press.box(x, -22, 10, 58), colors.ink)
			form.call(Press.ellipse(Vector2(2, 10), 14, 11, -0.2), colors.paper, 0.4)


static func f_box(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return Transform2D(0.2, Vector2(x, y)) * Press.box(0, 0, w, h)


## Anneau en un seul contour, pour les anses.
static func _ring(at: Vector2, outer: float, inner: float) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i in 25:
		out.append(at + Vector2.from_angle(TAU * i / 24.0 * 0.999) * outer)
	for i in 25:
		out.append(at + Vector2.from_angle(-TAU * i / 24.0 * 0.999) * inner)
	return out
