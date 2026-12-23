class_name Press
extends RefCounted
## La presse : dessine des formes à la manière d'une affiche lithographiée.
## Aplat, ombre d'encre pleine, puis bande de points (voir trame.gdshader).

const TRAME: Shader = preload("res://assets/trame.gdshader")


## Matière à poser sur tout élément qui imprime des trames.
static func material() -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = TRAME
	return m


## Encre tramée : à passer comme couleur, densité de 0 à 1.
static func dots(color: Color, density: float) -> Color:
	return Color(color.r, color.g, color.b, 2.0 + density)


# --- Contours ----------------------------------------------------------------

static func smooth(points: PackedVector2Array, steps: int = 4) -> PackedVector2Array:
	var out: PackedVector2Array = []
	var n: int = points.size()
	for i in n:
		for k in steps:
			out.append(points[i].cubic_interpolate(points[(i + 1) % n], points[i - 1], points[(i + 2) % n], float(k) / steps))
	return out


static func ellipse(c: Vector2, rx: float, ry: float, turn: float = 0.0, n: int = 28) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i in n:
		out.append(c + Vector2(cos(TAU * i / n) * rx, sin(TAU * i / n) * ry).rotated(turn))
	return out


static func box(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return [Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]


static func star(at: Vector2, n: int, r: float, inner: float, turn: float = 0.0, wild: float = 0.0) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i in n * 2:
		var k: float = r * (1.0 + wild * (noise(i) - 0.5)) if i % 2 == 0 else r * inner
		out.append(at + Vector2.from_angle(TAU * i / (n * 2.0) + turn) * k)
	return out


static func area(p: PackedVector2Array) -> float:
	var s: float = 0.0
	for i in p.size():
		s += p[i - 1].cross(p[i])
	return s * 0.5


static func union(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var best: PackedVector2Array = a
	var top: float = 0.0
	for q: PackedVector2Array in Geometry2D.merge_polygons(a, b):
		var s: float = absf(area(q))
		if s > top:
			top = s
			best = q
	return best


## Hasard stable, de 0 à 1.
static func noise(i: int) -> float:
	return fposmod(sin(i * 127.1 + 3.7) * 43758.5453, 1.0)


# --- Impression --------------------------------------------------------------

static func fill(ci: CanvasItem, poly: PackedVector2Array, color: Color) -> void:
	var index: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	if not index.is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), index, poly, [color])


static func outline(ci: CanvasItem, poly: PackedVector2Array, color: Color, width: float) -> void:
	var loop: PackedVector2Array = poly.duplicate()
	loop.append(poly[0])
	loop.append(poly[1])
	ci.draw_polyline(loop, color, width, true)


## Aplat net, bord lissé.
static func flat(ci: CanvasItem, poly: PackedVector2Array, color: Color) -> void:
	fill(ci, poly, color)
	outline(ci, poly, color, 1.0)


## Forme modelée. k : échelle de l'ombre. light : 1 lumière à droite, -1 à gauche.
static func form(ci: CanvasItem, poly: PackedVector2Array, color: Color, colors: Poster, k: float = 0.7, light: float = 1.0) -> void:
	fill(ci, poly, color)
	if color == colors.ink:
		shade(ci, poly, colors.paper, Vector2(-light * 4.5, 3.0) * k)
	else:
		shade(ci, poly, dots(colors.ink if color == colors.main else colors.main, 0.42), Vector2(17 * light, -9) * k)
		shade(ci, poly, colors.ink, Vector2(8 * light, -5) * k)
	# Le trait passe en dernier : il lisse aussi le bord des aplats.
	outline(ci, Transform2D(0.0, Vector2(0.5, 0.9) * k) * poly, colors.ink, 4.0 * maxf(k, 0.5))


## Croissant de la forme, du côté opposé à `by`.
static func shade(ci: CanvasItem, poly: PackedVector2Array, color: Color, by: Vector2) -> void:
	for q: PackedVector2Array in Geometry2D.clip_polygons(poly, Transform2D(0.0, by) * poly):
		if q.size() > 2:
			fill(ci, q, color)


static func rays(ci: CanvasItem, at: Vector2, n: int, color: Color, turn: float = 0.05, reach: float = 1500.0) -> void:
	for i in n:
		var a: float = TAU * i / n + turn
		fill(ci, [at + Vector2.from_angle(a) * 40, at + Vector2.from_angle(a) * reach, at + Vector2.from_angle(a + PI / n) * reach], color)


## Ciel d'affiche : fond, rayons tramés, grand soleil cerclé.
static func sky(ci: CanvasItem, area_: Rect2, sun: Vector2, radius: float, colors: Poster) -> void:
	ci.draw_rect(area_, colors.main)
	rays(ci, sun, 22, dots(colors.second, 0.5))
	ci.draw_circle(sun, radius, colors.second, true, -1.0, true)
	for i in 3:
		ci.draw_arc(sun, radius + 14 + i * 14, 0, TAU, 90, colors.second, 5 - i * 1.5, true)


static func shadow(ci: CanvasItem, at: Vector2, half: float, colors: Poster) -> void:
	fill(ci, ellipse(at, half, half * 0.075), colors.ink)
