extends CrowdView
## D. Le soleil de têtes : les rayons de l'affiche sont faits de spectateurs, qui font la ola.

const RAYS: int = 12

var _sun: Vector2


func _ray(p: Vector2) -> int:
	return int(fposmod((p - _sun).angle() - 0.03, TAU) / (TAU / RAYS * 0.5)) % (RAYS * 2)


func _ready() -> void:
	_sun = Vector2(size.x * 0.54, _ground() - 330)
	for ring in 13:
		var r: float = 296.0 + ring * 41.0
		var g: float = 14.5 + ring * 0.5
		var n: int = int(TAU * r / (g * 2.75))
		for i in n:
			var p: Vector2 = _sun + Vector2.from_angle(TAU * (i + (ring % 2) * 0.5) / n) * r
			var s: int = i * 31 + ring * 97
			if p.x < -30 or p.x > size.x + 30 or p.y < 90 or p.y > 545:
				continue
			if Press.noise(s) < fill() * 1.02:
				people.append({"at": p, "g": g, "s": s, "side": side_of(p.x, s), "ray": _ray(p)})
	if fill() < 0.05:
		people = [{"at": Vector2(222, 362), "g": 25.0, "s": 43, "side": 0, "ray": 0}, {"at": Vector2(1064, 362), "g": 25.0, "s": 2, "side": 1, "ray": 21}]
	people.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.y < b.at.y)
	for ray in RAYS * 2:
		crowd_layer(_draw_ray.bind(ray))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), colors.main)
	Press.rays(self, _sun, 26 if fill() < 0.05 else RAYS, colors.ink, 0.03)
	if fill() < 0.05:
		for r: Array in [[470, 0.25], [390, 0.4], [320, 0.6]]:
			Press.fill(self, Press.ellipse(_sun, r[0], r[0], 0, 80), Press.dots(colors.second, r[1]))
	draw_circle(_sun, 262, colors.second, true, -1.0, true)


func _draw_ray(ray: int) -> void:
	for q: Dictionary in people:
		if q.ray != ray:
			continue
		var dark: bool = ray % 2 == 0
		var skin: Color = colors.main if dark and fill() > 0.05 else (colors.second if dark else colors.paper)
		CrowdPeople.bust(layers[ray], q.at, q.g, q.s, colors, skin, colors.ink if dark else colors.main, 0.8 * fill(), 3.6 if fill() < 0.05 else 2.2)


## Ola : une bosse fait le tour du soleil.
func move_crowd() -> void:
	for ray in layers.size():
		var a: float = TAU * (ray + 0.5) / layers.size()
		var wave: float = pow(maxf(0.0, cos(a - clock * 1.9)), 6.0) + pow(maxf(0.0, cos(a - clock * 1.9 + PI)), 6.0)
		layers[ray].position = Vector2.from_angle(a) * (wave * 13.0 * fill() + _fervor * 8.0 * absf(sin(clock * 9.0 + ray))) + Vector2(0, sin(clock * 3.0 + ray) * 1.5)
