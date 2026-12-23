extends CrowdView
## B. La salle obscure : une lampe, un cône de lumière, et des visages que seuls les flashs révèlent.

func _ready() -> void:
	for row in 8:
		var g: float = 13.0 + row * 1.7
		var step: float = g * 2.9
		for i in int(size.x / step) + 2:
			var s: int = i * 31 + row * 173 + 11
			var x: float = i * step + (row % 2) * step * 0.5
			if Press.noise(s) < fill() * 1.02:
				people.append({"at": Vector2(x, 160.0 + row * 42.0 - Press.noise(s + 2) * 9.0), "g": g, "s": s, "side": side_of(x, s), "row": row})
	if fill() < 0.05:
		people = [{"at": Vector2(214, 340), "g": 27.0, "s": 43, "side": 0, "row": 5}, {"at": Vector2(1066, 340), "g": 27.0, "s": 2, "side": 1, "row": 5}]
	for row in 8:
		crowd_layer(_draw_tier.bind(row))
	var beam: Control = crowd_layer(_draw_beam)
	layers.pop_back()
	move_child(beam, _ring.get_index() - 2)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), colors.ink)
	if fill() < 0.05:
		# Rangs vides et sortie de secours.
		for row in 3:
			for i in 24:
				var p: Vector2 = Vector2(i * 58 - 20 + row * 24, 404 + row * 40)
				Press.outline(self, Press.box(p.x, p.y, 40, 20), Press.dots(colors.second, 0.5), 3.0)
		draw_rect(Rect2(66, 196, 120, 44), colors.main)
		draw_string(Poster.FONT, Vector2(66, 229), "Sortie", HORIZONTAL_ALIGNMENT_CENTER, 120, 32, colors.paper)
		Press.fill(self, Press.box(74, 248, 104, 160), Press.dots(colors.main, 0.35))


func _draw_tier(row: int) -> void:
	var ci: Control = layers[row]
	for q: Dictionary in people:
		if q.row == row and fill() < 0.05:
			CrowdPeople.bust(ci, q.at + Vector2(signf(size.x * 0.5 - q.at.x) * 4.0, -3), q.g, q.s, colors, colors.main, colors.main, 0.0)
			CrowdPeople.bust(ci, q.at, q.g, q.s, colors, colors.second, colors.ink, 0.0)
		elif q.row == row:
			_shape(ci, q)


## Silhouette d'encre, ourlée du côté du ring.
func _shape(ci: Control, q: Dictionary) -> void:
	var toward: float = signf(size.x * 0.5 - q.at.x)
	var lit: Color = colors.main if q.s % 3 > 0 or fill() < 0.05 else colors.second
	var p: Vector2 = q.at
	var g: float = q.g
	for step: Array in [[Vector2(toward * 3.5, -2.5), lit], [Vector2.ZERO, colors.ink]]:
		var o: Vector2 = p + step[0]
		Press.flat(ci, Press.smooth([o + Vector2(-2.0, 3.6) * g, o + Vector2(-1.75, 1.75) * g, o + Vector2(-0.6, 1.1) * g, o + Vector2(0.6, 1.1) * g, o + Vector2(1.75, 1.75) * g, o + Vector2(2.0, 3.6) * g], 3), step[1])
		Press.flat(ci, Press.ellipse(o, g * 0.92, g * 1.12, 0.0, 18), step[1])
		if Press.noise(q.s + 5) < 0.45:
			Press.flat(ci, Press.ellipse(o + Vector2(0, -0.6) * g, g * 1.6, g * 0.22, 0.0, 14), step[1])
			Press.flat(ci, [o + Vector2(-0.85, -1.75) * g, o + Vector2(0.8, -1.85) * g, o + Vector2(0.95, -0.6) * g, o + Vector2(-0.95, -0.6) * g], step[1])


func _draw_beam() -> void:
	var ci: Control = get_child(_ring.get_index() - 2)
	var c: float = size.x * 0.5
	Press.fill(ci, [Vector2(c - 70, 140), Vector2(c + 70, 140), Vector2(c + 520, 530), Vector2(c - 520, 530)], Press.dots(colors.second, 0.4))
	Press.fill(ci, [Vector2(c - 58, 140), Vector2(c + 58, 140), Vector2(c + 380, 530), Vector2(c - 380, 530)], colors.second)
	Press.flat(ci, Press.box(c - 4, 96, 8, 26), colors.paper)
	Press.form(ci, [Vector2(c - 26, 118), Vector2(c + 26, 118), Vector2(c + 84, 152), Vector2(c - 84, 152)], colors.main, colors, 0.7)
	Press.flat(ci, Press.ellipse(Vector2(c, 154), 46, 10), colors.paper)


func _draw_flashes() -> void:
	for f: Dictionary in flashes:
		var k: float = 1.0 - (clock - f.at) / FLASH_TIME
		# Le flash révèle les voisins, en couleurs, le temps d'un éclair.
		if k > 0.35:
			Press.fill(_flash_layer, Press.ellipse(f.spot, 105, 95, 0.0, 30), Press.dots(colors.paper, 0.32))
			for q: Dictionary in people:
				if q.at.distance_to(f.spot) < 88.0:
					CrowdPeople.bust(_flash_layer, q.at, q.g, q.s, colors, colors.paper, colors.main if q.s % 2 == 0 else colors.second, 1.0, 2.6)
	super()
	# Bouts de cigarette dans le noir.
	for q: Dictionary in people:
		if fill() < 0.05 or q.s % 9 == 0:
			var glow: float = 0.5 + 0.5 * sin(clock * 1.7 + q.s)
			var tip: Vector2 = q.at + Vector2(signf(size.x * 0.5 - q.at.x) * q.g * 0.9, q.g * 0.6)
			Press.flat(_flash_layer, Press.ellipse(tip, 2.5 + glow * 2.5, 2.5 + glow * 2.5, 0.0, 10), colors.second.lerp(colors.main, 1.0 - glow))
