class_name GearButton
extends Button
## Bouton à roue crantée : le signe n'existe pas dans les polices du web, il est dessiné.

const TEETH: int = 8

var colors: Poster


static func create(palette: Poster, action: Callable) -> GearButton:
	var b: GearButton = GearButton.new()
	b.colors = palette
	b.custom_minimum_size = Vector2(46, 42)
	b.pressed.connect(action)
	return b


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var ink: Color = Color(colors.ink, 0.45) if disabled else (colors.paper if is_pressed() else colors.ink)
	var wheel: PackedVector2Array = []
	for i in TEETH:
		for corner: Array in [[-0.30, 9.5], [-0.17, 14.0], [0.17, 14.0], [0.30, 9.5]]:
			wheel.append(c + Vector2.from_angle(TAU * i / TEETH + corner[0]) * corner[1])
	# Le moyeu est un vrai trou : une demi-roue de chaque côté.
	for side: float in [0.0, PI]:
		var half: PackedVector2Array = [c + Vector2(60, 0).rotated(side), c + Vector2(60, 60).rotated(side),
			c + Vector2(-60, 60).rotated(side), c + Vector2(-60, 0).rotated(side)]
		for part: PackedVector2Array in Geometry2D.intersect_polygons(wheel, half):
			for piece: PackedVector2Array in Geometry2D.clip_polygons(part, Press.ellipse(c, 4.8, 4.8)):
				Press.fill(self, piece, ink)
