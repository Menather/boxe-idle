class_name SponsorArt
extends Control
## L'emblème d'un sponsor : en vignette dans son onglet, et cousu sur le short du boxeur.
## Repère : origine au centre, environ 100 px de côté, y vers le bas. Sans lettres, car le
## boxeur se retourne.

var colors: Poster
var id: String = ""
## Pas encore intéressé : une ombre tramée.
var ghost: bool = false


static func create(palette: Poster, id_: String, area: Vector2, ghost_: bool = false) -> SponsorArt:
	var art: SponsorArt = SponsorArt.new()
	art.colors = palette
	art.id = id_
	art.ghost = ghost_
	art.custom_minimum_size = area
	art.size_flags_vertical = SIZE_SHRINK_CENTER
	art.clip_contents = true
	art.material = Press.material()
	art.mouse_filter = MOUSE_FILTER_IGNORE
	return art


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), colors.paper if ghost else colors.main)
	if not ghost:
		Press.rays(self, size * 0.5, 9, Press.dots(colors.second, 0.5), 0.2, 300)
	var s: float = minf(size.x, size.y) / 124.0
	var f: Transform2D = Transform2D(0.0, Vector2(s, s), 0.0, size * 0.5)
	if not ghost:
		Press.form(self, f * Press.ellipse(Vector2.ZERO, 54, 54), colors.paper, colors, 0.62 * s)
	for shape: Array in shapes(id):
		if ghost:
			Press.fill(self, f * PackedVector2Array(shape[0]), Press.dots(colors.ink, 0.2))
		else:
			Press.flat(self, f * PackedVector2Array(shape[0]), colors.get(shape[1]))
	draw_rect(Rect2(Vector2.ZERO, size), colors.ink, false, 5.0)


## Les formes de l'emblème, du fond vers l'avant : [contour, encre de Poster].
static func shapes(id_: String) -> Array:
	match id_:
		"sardines":
			return [[Press.smooth([Vector2(-22, 0), Vector2(-46, -20), Vector2(-40, 0), Vector2(-46, 20)], 3), "ink"],
				[Press.smooth([Vector2(-28, 0), Vector2(-4, -20), Vector2(26, -16), Vector2(44, 2), Vector2(26, 18), Vector2(-4, 20)]), "ink"],
				[Press.smooth([Vector2(-16, 1), Vector2(-2, -8), Vector2(10, -8), Vector2(5, 2), Vector2(10, 11), Vector2(-2, 10)]), "main"],
				[Press.ellipse(Vector2(27, -4), 5, 5, 0.0, 12), "paper"]]
		"matelas":
			return [[Press.smooth([Vector2(10, -44), Vector2(-26, -30), Vector2(-38, 4), Vector2(-20, 36), Vector2(14, 42), Vector2(36, 24), Vector2(8, 20), Vector2(-8, -6)]), "ink"],
				[Press.star(Vector2(24, -12), 5, 18, 0.45, -PI / 2), "main"]]
		"pansements":
			return [[_strip(0.75), "ink"], [_strip(-0.75), "main"],
				[Transform2D(-0.75, Vector2.ZERO) * Press.box(-11, -10, 22, 20), "paper"]]
		"raclette":
			return [[[Vector2(-44, 10), Vector2(34, -32), Vector2(44, 6)], "main"], [Press.box(-44, 9, 88, 26), "ink"],
				[Press.ellipse(Vector2(20, -8), 7, 6, 0.0, 12), "paper"], [Press.ellipse(Vector2(-20, 22), 7, 6, 0.0, 12), "paper"],
				[Press.ellipse(Vector2(12, 23), 9, 7, 0.0, 14), "paper"]]
		"colle":
			return [[[Vector2(-7, -46), Vector2(7, -46), Vector2(13, -22), Vector2(-13, -22)], "main"],
				[Press.smooth([Vector2(-16, -22), Vector2(16, -22), Vector2(28, -4), Vector2(27, 40), Vector2(-27, 40), Vector2(-28, -4)]), "ink"],
				[Press.smooth([Vector2(0, -2), Vector2(12, 16), Vector2(8, 28), Vector2(-8, 28), Vector2(-12, 16)]), "paper"]]
		"plomberie":
			return [[Press.box(-6, -40, 12, 22), "ink"], [Press.box(-22, -46, 44, 11), "main"],
				[Press.smooth([Vector2(-44, -20), Vector2(14, -20), Vector2(36, -8), Vector2(38, 12), Vector2(20, 12), Vector2(16, 2), Vector2(-44, 2)], 3), "ink"],
				[Press.smooth([Vector2(29, 16), Vector2(38, 32), Vector2(29, 42), Vector2(20, 32)]), "main"]]
		"demolition":
			return [[Transform2D(0.5, Vector2(14, -26)) * Press.box(-4, -26, 8, 40), "ink"],
				[Press.ellipse(Vector2(-6, 14), 28, 28), "ink"], [Press.ellipse(Vector2(-14, 5), 7, 5, -0.7, 14), "paper"],
				[Press.star(Vector2(32, 26), 6, 17, 0.42), "main"]]
		"cafe":
			return [[Press.ellipse(Vector2(24, 8), 17, 15), "ink"], [Press.ellipse(Vector2(25, 8), 8, 7, 0.0, 14), "paper"],
				[Press.smooth([Vector2(-34, -12), Vector2(26, -12), Vector2(20, 28), Vector2(8, 38), Vector2(-16, 38), Vector2(-28, 28)], 3), "ink"],
				[_wave(-18), "main"], [_wave(4), "main"]]
		"assurance":
			return [[Press.smooth([Vector2(-46, 2), Vector2(-34, -28), Vector2(0, -42), Vector2(34, -28), Vector2(46, 2), Vector2(30, -6), Vector2(15, 2), Vector2(0, -6), Vector2(-15, 2), Vector2(-30, -6)], 3), "main"],
				[Press.box(-3, -46, 6, 80), "ink"], [Press.smooth([Vector2(-3, 30), Vector2(3, 32), Vector2(10, 36), Vector2(16, 28), Vector2(21, 30), Vector2(12, 44), Vector2(0, 42)], 3), "ink"]]
		"perruques":
			return [[Press.smooth([Vector2(-40, 26), Vector2(-46, -4), Vector2(-28, -34), Vector2(6, -44), Vector2(36, -30), Vector2(46, 0), Vector2(36, 28), Vector2(24, 4), Vector2(4, -6), Vector2(-16, 2), Vector2(-24, 26)]), "ink"],
				[Press.smooth([Vector2(-26, -14), Vector2(-4, -32), Vector2(24, -24), Vector2(2, -22)], 3), "second"],
				[Press.smooth([Vector2(-18, 40), Vector2(0, 32), Vector2(18, 40), Vector2(0, 46)], 3), "main"]]
		"avion":
			return [[[Vector2(-46, -8), Vector2(46, -36), Vector2(-8, 12)], "ink"], [[Vector2(46, -36), Vector2(-8, 12), Vector2(-14, 40)], "main"],
				[[Vector2(46, -36), Vector2(2, 14), Vector2(22, 32)], "ink"]]
		"banque":
			return [[Press.smooth([Vector2(-16, -26), Vector2(-24, -46), Vector2(-6, -38), Vector2(8, -46), Vector2(22, -42), Vector2(16, -26), Vector2(38, 8), Vector2(34, 36), Vector2(0, 42), Vector2(-34, 36), Vector2(-38, 8)]), "ink"],
				[Press.box(-19, -28, 38, 7), "main"], [Press.ellipse(Vector2(0, 11), 17, 17), "second"]]
		"spa":
			return [[Press.smooth([Vector2(-46, -2), Vector2(-24, 6), Vector2(0, 4), Vector2(30, 2), Vector2(36, 18), Vector2(20, 34), Vector2(-20, 34), Vector2(-40, 20)]), "ink"],
				[Press.ellipse(Vector2(14, -16), 21, 21), "ink"], [Press.smooth([Vector2(32, -20), Vector2(50, -14), Vector2(32, -6)], 3), "main"],
				[Press.ellipse(Vector2(20, -21), 4.5, 4.5, 0.0, 12), "paper"], [Press.smooth([Vector2(-22, 12), Vector2(8, 11), Vector2(2, 25), Vector2(-14, 25)], 3), "second"]]
	return []


static func _strip(turn: float) -> PackedVector2Array:
	return Transform2D(turn, Vector2.ZERO) * Press.smooth([Vector2(-46, -9), Vector2(-40, -14), Vector2(40, -14), Vector2(46, -9), Vector2(46, 9), Vector2(40, 14), Vector2(-40, 14), Vector2(-46, 9)], 3)


static func _wave(x: float) -> PackedVector2Array:
	return Press.smooth([Vector2(x, -18), Vector2(x - 5, -30), Vector2(x + 3, -44), Vector2(x + 9, -45), Vector2(x + 3, -30), Vector2(x + 7, -18)], 3)
