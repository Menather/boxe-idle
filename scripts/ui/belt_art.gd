class_name BeltArt
extends Control
## Les ceintures : ronde pour un pays, en écu pour un continent, en globe pour le monde.
## Dessinées à plat, sanglées autour d'une taille ou posées sur une carte.

const TIERS: Dictionary = {"nation": 0, "continent": 1, "world": 2}

var colors: Poster
var scope: String = "nation"


static func create(palette: Poster, scope_: String, area: Vector2) -> BeltArt:
	var art: BeltArt = BeltArt.new()
	art.colors = palette
	art.scope = scope_
	art.custom_minimum_size = area
	art.material = Press.material()
	art.mouse_filter = MOUSE_FILTER_IGNORE
	return art


func _draw() -> void:
	paint(self, scope, Transform2D(0.0, Vector2.ONE * minf(size.x / 300.0, size.y / 112.0), 0.0, size * 0.5), colors)


## Repère : origine au centre de la plaque, 300 de large, 112 de haut. strap : longueur
## visible de la sangle de chaque côté.
static func paint(ci: CanvasItem, scope_: String, f: Transform2D, colors: Poster, strap: float = 144.0) -> void:
	var tier: int = TIERS[scope_]
	var k: float = 0.6 * f.get_scale().y
	var form: Callable = func(poly: PackedVector2Array, color: Color, depth: float = 1.0) -> void:
		Press.form(ci, f * poly, color, colors, k * depth)
	var flat: Callable = func(poly: PackedVector2Array, color: Color) -> void:
		Press.flat(ci, f * poly, color)
	# Sangle, un peu tombante, bordée de papier pour ressortir sur l'encre.
	var band: PackedVector2Array = [Vector2(-strap, -14), Vector2(-60, -24), Vector2(60, -24), Vector2(strap, -14),
		Vector2(strap, 22), Vector2(60, 24), Vector2(-60, 24), Vector2(-strap, 22)]
	Press.outline(ci, f * band, colors.paper, 7.0 * k)
	form.call(band, colors.main if tier == 0 else colors.ink)
	# Plaques de côté : une de plus par rang.
	for side: float in [-1.0, 1.0]:
		for i in tier + 1:
			var x: float = side * (76.0 + i * 27.0)
			if absf(x) + 11.0 < strap:
				form.call(Press.box(x - 10, -13 + i, 20, 27), colors.second, 0.6)
				flat.call(Press.ellipse(Vector2(x, 1 + i), 4, 4, 0.0, 10), colors.ink)
	match tier:
		0:
			form.call(Press.ellipse(Vector2.ZERO, 46, 46, 0.0, 36), colors.second)
			form.call(Press.ellipse(Vector2.ZERO, 33, 33, 0.0, 32), colors.paper, 0.6)
			flat.call(Press.star(Vector2(0, 1), 5, 25, 0.42, -PI / 2), colors.main)
		1:
			form.call(Press.smooth([Vector2(-50, -38), Vector2(-24, -44), Vector2(0, -52), Vector2(24, -44), Vector2(50, -38), Vector2(50, 6),
				Vector2(30, 38), Vector2(0, 54), Vector2(-30, 38), Vector2(-50, 6)]), colors.second)
			form.call(Press.smooth([Vector2(-34, -26), Vector2(0, -36), Vector2(34, -26), Vector2(33, 4), Vector2(18, 26), Vector2(0, 38), Vector2(-18, 26), Vector2(-33, 4)]), colors.main, 0.6)
			for i in 3:
				flat.call(Press.star(Vector2((i - 1) * 20, -8 if i != 1 else -14), 5, 10, 0.42, -PI / 2), colors.paper)
			flat.call(Press.star(Vector2(0, 14), 5, 13, 0.42, -PI / 2), colors.paper)
		2:
			form.call(Press.star(Vector2.ZERO, 16, 60, 0.84), colors.second)
			var globe: PackedVector2Array = Press.ellipse(Vector2.ZERO, 38, 38, 0.0, 36)
			form.call(globe, colors.paper, 0.8)
			for ring: float in [38.0, 16.0]:
				_line(ci, f * Press.ellipse(Vector2.ZERO, ring, 38, 0.0, 30), colors.ink, 3.4 * k)
			for y: float in [-19.0, 0.0, 19.0]:
				var half: float = sqrt(38.0 * 38.0 - y * y)
				flat.call(Press.box(-half, y - 1.4, half * 2, 2.8), colors.ink)
			flat.call(Press.star(Vector2.ZERO, 5, 24, 0.42, -PI / 2), colors.ink)
			flat.call(Press.star(Vector2.ZERO, 5, 18, 0.42, -PI / 2), colors.main)


static func _line(ci: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	ci.draw_polyline(closed, color, width, true)
