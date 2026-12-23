class_name FlagArt
extends RefCounted
## Les drapeaux des pays, seule entorse aux quatre encres : ils gardent leurs vraies
## couleurs pour être reconnus. Formes et teintes dans data/flags.json, sur 30 × 20.

const SIZE: Vector2 = Vector2(30, 20)

static var book: Dictionary = Data._load("flags")
static var _cache: Dictionary = {}


## Formes d'un drapeau, découpées à ses bords : [contour, couleur].
static func shapes(country: String) -> Array:
	if not _cache.has(country):
		_cache[country] = _cut(country, Transform2D.IDENTITY)
	return _cache[country]


static func _cut(country: String, f: Transform2D) -> Array:
	var out: Array = []
	var edge: PackedVector2Array = f * Press.box(0, 0, SIZE.x, SIZE.y)
	for s: Array in book.flags[country]:
		if s[0] == "flag":
			out.append_array(_cut(s[1], f * Transform2D(0.0, Vector2.ONE * s[4], 0.0, Vector2(s[2], s[3]))))
			continue
		for q: PackedVector2Array in Geometry2D.intersect_polygons(f * _shape(s), edge):
			out.append([_dense(q), Color(book.inks[s[1]])])
	return out


static func _shape(s: Array) -> PackedVector2Array:
	var at: Vector2 = Vector2(s[2], s[3])
	match s[0]:
		"box":
			return Press.box(s[2], s[3], s[4], s[5])
		"bar":
			return Transform2D(deg_to_rad(s[6]), at) * Press.box(-s[4] * 0.5, -s[5] * 0.5, s[4], s[5])
		"disc":
			return Press.ellipse(at, s[4], s[4])
		"star":
			var n: int = int(s[5]) if s.size() > 5 else 5
			return Press.star(at, n, s[4], 0.4 if n == 5 else 0.55, -PI / 2)
	var poly: PackedVector2Array = []
	for i in range(2, s.size(), 2):
		poly.append(Vector2(s[i], s[i + 1]))
	return poly


## Ajoute des points sur les longs bords, pour que l'étoffe puisse onduler.
static func _dense(poly: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i in poly.size():
		var next: Vector2 = poly[(i + 1) % poly.size()]
		var n: int = maxi(1, ceili(absf(next.x - poly[i].x) / 1.5))
		for k in n:
			out.append(poly[i].lerp(next, float(k) / n))
	return out


## Étoffe au vent, hampe à gauche. f place le repère 30 × 20 à l'écran.
static func paint(ci: CanvasItem, country: String, f: Transform2D, clock: float, colors: Poster) -> void:
	var cloth: Callable = func(poly: PackedVector2Array) -> PackedVector2Array:
		var out: PackedVector2Array = []
		for p: Vector2 in poly:
			var free: float = p.x / SIZE.x
			out.append(f * (p + Vector2(-0.8 * free * absf(sin(p.x * 0.3 - clock)), sin(p.x * 0.3 - clock) * 1.5 * free + free * free * 0.8)))
		return out
	var edge: PackedVector2Array = cloth.call(_dense(Press.box(0, 0, SIZE.x, SIZE.y)))
	var k: float = f.get_scale().x
	Press.gather()
	Press.outline(ci, edge, colors.paper, 1.9 * k)
	for s: Array in shapes(country):
		Press.flat(ci, cloth.call(s[0]), s[1])
	# Les creux de l'étoffe, en trame, suivent l'onde.
	for i in range(-1, 3):
		var x: float = (fposmod(clock, TAU) + i * TAU + 0.5) / 0.3
		var a: float = clampf(x, 0.0, SIZE.x)
		var b: float = clampf(x + 6.0, 0.0, SIZE.x)
		if b - a > 0.5:
			Press.fill(ci, cloth.call(_dense(Press.box(a, 0, b - a, SIZE.y))), Press.dots(colors.ink, 0.1))
	Press.outline(ci, edge, colors.ink, 0.75 * k)
	Press.release(ci)
