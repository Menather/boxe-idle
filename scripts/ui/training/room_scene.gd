class_name RoomScene
extends TrainingScene
## Ce que partagent les vues de la vieille salle : murs, annonce, chaise et fuite.


## Mur de briques, le soir gagnant par les bords.
func bricks() -> void:
	bg.draw_rect(Rect2(Vector2.ZERO, size), colors.main)
	for row in maxi(19, int(g / 34.0) + 1):
		var y: float = g - 34 * (row + 1)
		bg.draw_rect(Rect2(0, y, size.x, 2.5), colors.ink)
		for k in int(size.x / 78.0) + 2:
			var x: float = k * 78 - (39 if row % 2 else 0)
			bg.draw_rect(Rect2(x, y, 2.5, 34), colors.ink)
			if Press.noise(row * 31 + k) > 0.75:
				Press.fill(bg, Press.box(x + 3, y + 3, 75, 31), Press.dots(colors.ink, 0.35))
	# Le soir gagne par les bords.
	for i in 3:
		var w: float = size.x * (0.27 - i * 0.075)
		for x: float in [0.0, size.x - w]:
			Press.fill(bg, Press.box(x, 0, w, g), Press.dots(colors.ink, 0.3))


## L'annonce que tout le monde a mal lue.
func wanted(x: float, y: float) -> void:
	var f: Transform2D = Transform2D(-0.05, Vector2(x, y))
	deco(f * Press.box(0, 0, 138, 86), colors.paper, 0.4)
	bg.draw_set_transform_matrix(f)
	words(bg, Vector2(69, 27), Lang.t("Cherche"), 27, colors.ink, 118)
	words(bg, Vector2(69, 60), Lang.t("plombier"), 32, colors.main, 118)
	bg.draw_set_transform_matrix(Transform2D.IDENTITY)
	Press.flat(bg, Press.ellipse(f * Vector2(69, 4), 5, 5), colors.ink)


func pipe(x: float) -> void:
	deco(Press.box(x - 9, -10, 18, g - 250), colors.paper, 0.5)
	deco(Press.box(x - 15, g - 272, 30, 18), colors.second, 0.5)


## La goutte de la fuite. Aucun plombier n'est jamais venu.
func drip(x: float) -> void:
	var fall: float = fposmod(clock * 0.8, 1.0)
	var top: float = g - 250
	Press.flat(fg, Press.smooth([Vector2(x, top + fall * fall * 210 - 12), Vector2(x + 6, top + fall * fall * 210), Vector2(x, top + fall * fall * 210 + 7), Vector2(x - 6, top + fall * fall * 210)]), colors.paper)


func bucket(x: float) -> void:
	form([Vector2(x - 34, g - 48), Vector2(x + 34, g - 48), Vector2(x + 25, g + 14), Vector2(x - 25, g + 14)], colors.second, 0.6)
	Press.flat(fg, Press.ellipse(Vector2(x, g - 48), 34, 7), colors.ink)
	Press.flat(fg, Press.ellipse(Vector2(x, g - 47), 27, 4), colors.paper)


func chair(at: Vector2) -> void:
	shadow(at, 70)
	for x: float in [-42.0, 34.0]:
		form(Press.box(at.x + x, at.y - 84, 9, 84), colors.ink, 0.3)
	form(Press.box(at.x - 56, at.y - 98, 112, 16), colors.main, 0.5)
