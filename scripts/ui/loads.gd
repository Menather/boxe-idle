class_name Loads
extends Control
## Les charges du déménageur, une par grade. Repère : origine au milieu de la base,
## posée sur les mains. Sert aussi de vignette sur la carte du travail.

var colors: Poster
var load_id: String = "carton"


static func create(palette: Poster, id: String) -> Loads:
	var icon: Loads = Loads.new()
	icon.colors = palette
	icon.load_id = id
	icon.material = Press.material()
	return icon


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), colors.second)
	paint(self, load_id, Transform2D(0.0, Vector2.ONE * 0.44, 0.0, Vector2(size.x * 0.5, size.y - 9)), colors)
	draw_rect(Rect2(Vector2.ZERO, size), colors.ink, false, 3)


static func paint(ci: CanvasItem, id: String, f: Transform2D, colors: Poster) -> void:
	var k: float = 0.55 * f.get_scale().y
	var form: Callable = func(poly: PackedVector2Array, color: Color, depth: float = 1.0) -> void:
		Press.form(ci, f * poly, color, colors, k * depth)
	var flat: Callable = func(poly: PackedVector2Array, color: Color) -> void:
		Press.flat(ci, f * poly, color)
	match id:
		"fauteuil":
			form.call(Press.smooth([Vector2(-44, -30), Vector2(-46, -104), Vector2(-28, -122), Vector2(28, -122), Vector2(46, -104), Vector2(44, -30)]), colors.main)
			form.call(Press.box(-46, -52, 92, 26), colors.paper, 0.7)
			for side: float in [-1.0, 1.0]:
				form.call(Press.smooth([Vector2(side * 40, -8), Vector2(side * 38, -64), Vector2(side * 56, -76), Vector2(side * 72, -62), Vector2(side * 68, -8)]), colors.main, 0.8)
				flat.call(Press.box(side * 52 - 5, -9, 10, 9), colors.ink)
			form.call(Press.box(-46, -30, 92, 22), colors.main, 0.6)
			for i in 3:
				flat.call(Press.ellipse(Vector2(-22 + i * 22, -92), 4, 4, 0, 12), colors.ink)
		"frigo":
			form.call(Press.smooth([Vector2(-38, 0), Vector2(-38, -132), Vector2(-28, -140), Vector2(28, -140), Vector2(38, -132), Vector2(38, 0)], 2), colors.paper)
			flat.call(Press.box(-38, -94, 76, 5), colors.ink)
			flat.call(Press.box(-30, -122, 6, 20), colors.ink)
			flat.call(Press.box(-30, -80, 6, 32), colors.ink)
			flat.call(Press.box(-8, -76, 18, 14), colors.main)
			flat.call(Press.ellipse(Vector2(12, -40), 6, 6, 0, 14), colors.main)
		"armoire":
			form.call(Press.box(-58, -124, 116, 116), colors.main)
			form.call([Vector2(-68, -124), Vector2(-56, -138), Vector2(0, -152), Vector2(56, -138), Vector2(68, -124)] as PackedVector2Array, colors.main, 0.7)
			for side: float in [-1.0, 1.0]:
				form.call(Press.smooth([Vector2(side * 28 - 20, -18), Vector2(side * 28 - 20, -100), Vector2(side * 28, -114), Vector2(side * 28 + 20, -100), Vector2(side * 28 + 20, -18)], 3), colors.second, 0.5)
				flat.call(Press.ellipse(Vector2(side * 5, -60), 3, 6, 0, 12), colors.ink)
				flat.call(Press.box(side * 48 - 7, -9, 14, 9), colors.ink)
			flat.call(Press.box(-1.5, -124, 3, 116), colors.ink)
		"piano":
			form.call(Press.box(-78, -112, 156, 104), colors.ink)
			form.call(Press.box(-84, -120, 168, 12), colors.ink, 0.7)
			flat.call(Press.box(-60, -100, 120, 30), Press.dots(colors.second, 0.5))
			form.call(Press.box(-84, -62, 168, 20), colors.paper, 0.4)
			for i in 14:
				if i % 7 not in [2, 6]:
					flat.call(Press.box(-76 + i * 11.6, -62, 6, 11), colors.ink)
			for x: float in [-76.0, 64.0]:
				flat.call(Press.box(x, -9, 12, 9), colors.ink)
		"coffre":
			form.call(Press.box(-60, -118, 120, 110), colors.ink)
			form.call(Press.box(-48, -106, 96, 86), colors.second, 0.6)
			form.call(Press.ellipse(Vector2(4, -63), 26, 26, 0, 28), colors.paper, 0.7)
			for i in 12:
				var d: Vector2 = Vector2.from_angle(TAU * i / 12)
				flat.call([Vector2(4, -63) + d * 18 + d.orthogonal() * 1.5, Vector2(4, -63) + d * 23, Vector2(4, -63) + d * 18 - d.orthogonal() * 1.5] as PackedVector2Array, colors.ink)
			flat.call(Press.ellipse(Vector2(4, -63), 8, 8, 0, 18), colors.main)
			flat.call(Press.box(-42, -84, 7, 42), colors.ink)
			for x: float in [-52.0, 36.0]:
				flat.call(Press.box(x, -9, 16, 9), colors.ink)
		"statue":
			# Vénus de quincaillerie : couchée sur le dos, sans bras.
			form.call(Press.box(74, -48, 24, 48), colors.second, 0.6)
			form.call(Press.smooth([Vector2(76, -8), Vector2(20, -5), Vector2(-20, -10), Vector2(-52, -8), Vector2(-60, -18), Vector2(-56, -34),
				Vector2(-42, -46), Vector2(-26, -36), Vector2(-4, -34), Vector2(24, -46), Vector2(52, -38), Vector2(76, -40)]), colors.paper)
			flat.call(Press.smooth([Vector2(-6, -12), Vector2(10, -26), Vector2(40, -20), Vector2(74, -26), Vector2(40, -16), Vector2(10, -20)], 3), colors.ink)
			form.call(Press.ellipse(Vector2(-76, -24), 19, 15, 0.1), colors.paper, 0.7)
			form.call(Press.smooth([Vector2(-80, -10), Vector2(-98, -14), Vector2(-100, -32), Vector2(-86, -42), Vector2(-72, -38), Vector2(-84, -28)], 3), colors.main, 0.5)
		"voiture":
			form.call(Press.smooth([Vector2(-58, -56), Vector2(-40, -92), Vector2(24, -94), Vector2(52, -56)], 3), colors.main, 0.8)
			flat.call([Vector2(-44, -58), Vector2(-32, -84), Vector2(-8, -84), Vector2(-8, -58)] as PackedVector2Array, colors.paper)
			flat.call([Vector2(0, -58), Vector2(0, -84), Vector2(20, -84), Vector2(38, -58)] as PackedVector2Array, colors.paper)
			form.call(Press.smooth([Vector2(-98, -18), Vector2(-98, -50), Vector2(-70, -60), Vector2(60, -60), Vector2(98, -48), Vector2(100, -18)], 3), colors.main)
			flat.call(Press.ellipse(Vector2(90, -42), 7, 7, 0, 16), colors.paper)
			flat.call(Press.box(-104, -22, 208, 6), colors.ink)
			for x: float in [-58.0, 56.0]:
				flat.call(Press.ellipse(Vector2(x, -18), 20, 20, 0, 26), colors.ink)
				flat.call(Press.ellipse(Vector2(x, -18), 9, 9, 0, 18), colors.paper)
		_:
			form.call(Press.box(-52, -76, 104, 76), colors.second)
			flat.call(Press.box(-8, -76, 16, 76), colors.paper)
			flat.call(Press.box(-52, -56, 104, 3), colors.ink)
			ci.draw_set_transform_matrix(f)
			ci.draw_string(Poster.FONT, Vector2(-Poster.FONT.get_string_size(Lang.t("Fragile"), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x / 2, -18), Lang.t("Fragile"), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, colors.ink)
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
