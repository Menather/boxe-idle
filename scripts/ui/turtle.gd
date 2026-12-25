class_name Turtle
extends RefCounted
## Gisèle, la tortue de la salle et sa feuille de salade.

## at : sous ses pattes. chew : mâchoire, de 0 à 1. facing : 1 vers la gauche.
static func draw(ci: CanvasItem, colors: Poster, at: Vector2, s: float, chew: float, facing: float = 1.0) -> void:
	var f: Transform2D = Transform2D(0.0, Vector2(-s * facing, s), 0.0, at)
	for x: float in [-30.0, 22.0]:
		Press.form(ci, f * Press.smooth([Vector2(x - 9, -16), Vector2(x + 9, -16), Vector2(x + 13, 0), Vector2(x - 9, 0)]), colors.paper, colors, 0.35)
	Press.form(ci, f * Press.smooth([Vector2(-40, -14), Vector2(-60, -5), Vector2(-40, -6)]), colors.paper, colors, 0.3)
	# La salade, puis la tête qui y va.
	var leaf: Vector2 = Vector2(90, -26)
	Press.form(ci, f * Press.smooth([leaf + Vector2(-10, 10), leaf + Vector2(-2, -14), leaf + Vector2(12, -20), leaf + Vector2(20, -6), leaf + Vector2(30, 2), leaf + Vector2(18, 16), leaf + Vector2(8, 26)]), colors.second, colors, 0.35)
	ci.draw_polyline(f * PackedVector2Array([leaf + Vector2(-4, 6), leaf + Vector2(18, 0)]), colors.ink, 2.5 * s, true)
	Press.form(ci, f * Press.smooth([Vector2(28, -14), Vector2(44, -34), Vector2(56, -50 + chew * 3), Vector2(74, -50 + chew * 3), Vector2(85, -38 + chew * 4), Vector2(80, -26 + chew * 5), Vector2(62, -24 + chew * 3), Vector2(46, -8)]), colors.paper, colors, 0.45)
	Press.flat(ci, f * Press.ellipse(Vector2(70, -41 + chew * 3), 3.4, 4.2, 0, 12), colors.ink)
	ci.draw_polyline(f * PackedVector2Array([Vector2(85, -32 + chew * 4), Vector2(72, -30 + chew * 2)]), colors.ink, 2.5 * s, true)
	Press.form(ci, f * Press.smooth([Vector2(-46, -10), Vector2(-42, -36), Vector2(-20, -58), Vector2(8, -60), Vector2(32, -42), Vector2(42, -12), Vector2(0, -6)]), colors.main, colors, 0.7)
	for c: Vector2 in [Vector2(-22, -30), Vector2(-2, -42), Vector2(18, -28)]:
		Press.form(ci, f * Press.ellipse(c, 10, 9, 0.0, 6), colors.second, colors, 0.3)
