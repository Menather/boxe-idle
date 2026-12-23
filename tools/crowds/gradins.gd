extends CrowdView
## A. Le mur de visages : des gradins jusqu'au plafond.

const TIERS: int = 9


func _row_y(row: int) -> float:
	return 132.0 + row * 34.0 + row * row * 1.3


func _row_g(row: int) -> float:
	return 11.0 + row * 1.25


func _ready() -> void:
	for row in TIERS:
		var g: float = _row_g(row)
		var step: float = g * 3.1
		for i in int(size.x / step) + 2:
			var s: int = i * 31 + row * 211 + 5
			var x: float = i * step + (row % 2) * step * 0.5
			if Press.noise(s) < fill() * 1.02:
				people.append({"at": Vector2(x, _row_y(row) - Press.noise(s + 2) * g * 0.35), "g": g, "s": s, "side": side_of(x, s), "row": row})
	if fill() < 0.05:
		people = [{"at": Vector2(212, _row_y(4)), "g": 25.0, "s": 43, "side": 0, "row": 4}, {"at": Vector2(1048, _row_y(5)), "g": 26.0, "s": 2, "side": 1, "row": 5}]
	for row in TIERS:
		crowd_layer(_draw_tier.bind(row))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), colors.ink)
	for row in TIERS:
		var y: float = _row_y(row)
		var g: float = _row_g(row)
		# Marche : dessus clair, contremarche tramée.
		draw_rect(Rect2(0, y + g * 1.6, size.x, 4.0), colors.main)
		draw_rect(Rect2(0, y + g * 1.6 + 4.0, size.x, 60), colors.ink)
		Press.fill(self, Press.box(0, y + g * 1.6 + 4.0, size.x, 60), Press.dots(colors.main, 0.12 + row * 0.05))
	# Allées.
	for x: float in [-1.0, 1.0]:
		var c: float = size.x * 0.5
		Press.fill(self, [Vector2(c + x * 300, 97), Vector2(c + x * 326, 97), Vector2(c + x * 470, 520), Vector2(c + x * 424, 520)], colors.ink)


func _draw_tier(row: int) -> void:
	var ci: Control = layers[row]
	for q: Dictionary in people:
		if q.row != row:
			continue
		var pick: float = Press.noise(q.s + 41)
		# Derrière les boxeurs, la foule passe à l'ombre : ils restent lisibles.
		var shade: bool = Vector2((q.at.x - size.x * 0.5) / 330.0, (q.at.y - 400.0) / 330.0).length() < 1.0 or row < 3
		var skin: Color = colors.main if shade else (colors.second if pick < 0.5 and fill() > 0.05 else colors.paper)
		var coat: Color = colors.ink if pick < 0.5 or shade else (colors.main if pick < 0.85 else colors.second)
		CrowdPeople.bust(ci, q.at, q.g, q.s, colors, skin, coat, 0.85 * fill())

