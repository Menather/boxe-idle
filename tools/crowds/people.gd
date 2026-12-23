class_name CrowdPeople
extends RefCounted
## Spectateurs de face, à la manière de l'affiche. Une graine donne toujours la même personne.

## Buste : g est le rayon de la tête. joy de 0 (ennui) à 1 (délire).
static func bust(ci: CanvasItem, p: Vector2, g: float, s: int, c: Poster, skin: Color, coat: Color, joy: float, tall: float = 3.4) -> void:
	var line: Color = c.ink
	var w: float = maxf(1.5, g * 0.11)
	var body: PackedVector2Array = Press.smooth([p + Vector2(-2.0, tall) * g, p + Vector2(-1.75, 1.75) * g, p + Vector2(-0.6, 1.1) * g,
		p + Vector2(0.6, 1.1) * g, p + Vector2(1.75, 1.75) * g, p + Vector2(2.0, tall) * g], 3)
	if Press.noise(s + 33) < joy * 0.55:
		var both: bool = Press.noise(s + 34) < 0.5
		for a: float in ([-1.0, 1.0] if both else [1.0 if Press.noise(s + 35) < 0.5 else -1.0]):
			arm(ci, p, g, a, c, skin, coat, w)
	Press.flat(ci, body, coat)
	Press.outline(ci, body, line, w)
	if g > 15.0 and coat != c.ink:
		Press.shade(ci, body, Press.dots(c.ink, 0.4), Vector2(g * 0.5, -g * 0.1))
	head(ci, p, g, s, c, skin, joy, w)


static func arm(ci: CanvasItem, p: Vector2, g: float, a: float, c: Poster, skin: Color, coat: Color, w: float) -> void:
	var up: PackedVector2Array = Figure.limb(p + Vector2(a * 1.55, 2.1) * g, p + Vector2(a * 1.85, -1.3) * g, [[0.0, g * 0.45, g * 0.45], [1.0, g * 0.32, g * 0.32]], 1.0)
	Press.flat(ci, up, coat)
	Press.outline(ci, up, c.ink, w)
	var fist: PackedVector2Array = Press.ellipse(p + Vector2(a * 1.88, -1.6) * g, g * 0.45, g * 0.5, 0.0, 12)
	Press.flat(ci, fist, skin)
	Press.outline(ci, fist, c.ink, w)


static func head(ci: CanvasItem, p: Vector2, g: float, s: int, c: Poster, skin: Color, joy: float, w: float) -> void:
	var hat: Color = c.main if skin != c.main else c.second
	var kind: int = int(Press.noise(s + 5) * 9.0)
	# Volumes derrière la tête.
	if kind == 6:
		Press.flat(ci, Press.ellipse(p + Vector2(0, -0.25) * g, g * 1.45, g * 1.4, 0.0, 20), c.ink)
	elif kind == 7:
		Press.flat(ci, Press.ellipse(p + Vector2(0, -1.35) * g, g * 0.5, g * 0.45, 0.0, 14), c.ink)
		Press.flat(ci, Press.ellipse(p + Vector2(0, -0.2) * g, g * 1.1, g * 1.2, 0.0, 18), c.ink)
	var face: PackedVector2Array = Press.ellipse(p, g * 0.92, g * 1.12, 0.0, 18)
	Press.flat(ci, face, skin)
	if g > 12.0:
		Press.shade(ci, face, Press.dots(c.main if skin != c.main else c.ink, 0.45), Vector2(g * 0.4, -g * 0.15))
	Press.outline(ci, face, c.ink, w)
	features(ci, p, g, s, c, joy, w)
	match kind:
		0, 1: # Feutre
			Press.flat(ci, [p + Vector2(-0.85, -1.75) * g, p + Vector2(0.8, -1.85) * g, p + Vector2(0.95, -0.6) * g, p + Vector2(-0.95, -0.6) * g], c.ink)
			Press.flat(ci, [p + Vector2(-0.93, -1.0) * g, p + Vector2(0.93, -1.02) * g, p + Vector2(0.95, -0.68) * g, p + Vector2(-0.95, -0.68) * g], hat)
			Press.flat(ci, Press.ellipse(p + Vector2(0, -0.6) * g, g * 1.6, g * 0.22, 0.0, 16), c.ink)
		2: # Casquette
			var cap: PackedVector2Array = Press.smooth([p + Vector2(-1.0, -0.45) * g, p + Vector2(-0.8, -1.25) * g, p + Vector2(0.5, -1.35) * g, p + Vector2(1.0, -0.5) * g], 3)
			Press.flat(ci, cap, hat)
			Press.outline(ci, cap, c.ink, w)
			Press.flat(ci, Press.ellipse(p + Vector2(0.45, -0.48) * g, g * 1.1, g * 0.17, 0.0, 14), c.ink)
		3: # Béret
			var beret: PackedVector2Array = Press.ellipse(p + Vector2(0.15, -0.95) * g, g * 1.2, g * 0.45, -0.18, 16)
			Press.flat(ci, beret, hat)
			Press.outline(ci, beret, c.ink, w)
		4, 7: # Raie
			Press.flat(ci, Press.smooth([p + Vector2(-1.0, -0.1) * g, p + Vector2(-0.9, -1.1) * g, p + Vector2(0.1, -1.4) * g, p + Vector2(0.95, -0.95) * g, p + Vector2(1.0, -0.2) * g, p + Vector2(0.55, -0.7) * g, p + Vector2(-0.45, -0.65) * g], 3), c.ink)
		6: # Permanente
			Press.flat(ci, Press.ellipse(p + Vector2(0, -0.95) * g, g * 1.0, g * 0.45, 0.0, 14), c.ink)
		8: # Bandeau et brosse
			Press.flat(ci, [p + Vector2(-0.9, -0.5) * g, p + Vector2(-0.95, -1.5) * g, p + Vector2(0.95, -1.5) * g, p + Vector2(0.9, -0.5) * g], c.ink)
			Press.flat(ci, [p + Vector2(-0.95, -0.85) * g, p + Vector2(0.95, -0.85) * g, p + Vector2(0.95, -0.5) * g, p + Vector2(-0.95, -0.5) * g], hat)


static func features(ci: CanvasItem, p: Vector2, g: float, s: int, c: Poster, joy: float, w: float) -> void:
	var glasses: bool = Press.noise(s + 11) < 0.2
	for a: float in [-0.36, 0.36]:
		if glasses:
			Press.flat(ci, Press.ellipse(p + Vector2(a, -0.05) * g, g * 0.3, g * 0.25, 0.0, 10), c.ink)
		elif joy < 0.2:
			ci.draw_line(p + Vector2(a - 0.17, -0.02) * g, p + Vector2(a + 0.17, -0.02) * g, c.ink, w, true)
		else:
			Press.flat(ci, Press.ellipse(p + Vector2(a, -0.05) * g, g * 0.11, g * 0.16, 0.0, 8), c.ink)
	if Press.noise(s + 13) < 0.28:
		Press.flat(ci, Press.smooth([p + Vector2(-0.6, 0.55) * g, p + Vector2(0, 0.24) * g, p + Vector2(0.6, 0.55) * g, p + Vector2(0, 0.46) * g], 3), c.ink)
	if Press.noise(s + 15) < joy:
		grin(ci, p + Vector2(0, 0.42) * g, g * 0.42, c)
	else:
		ci.draw_line(p + Vector2(-0.28, 0.62) * g, p + Vector2(0.28, 0.62) * g, c.ink, w, true)


## Grand sourire ouvert, dents du haut comprises.
static func grin(ci: CanvasItem, at: Vector2, r: float, c: Poster) -> void:
	var lips: PackedVector2Array = []
	for i in 9:
		lips.append(at + Vector2.from_angle(PI * i / 8.0) * Vector2(r, r * 1.05))
	Press.flat(ci, lips, c.ink)
	Press.flat(ci, Press.box(at.x - r * 0.68, at.y + r * 0.08, r * 1.36, r * 0.26), c.paper)


## Éclair de flash. k va de 1 (plein feu) à 0.
static func flash(ci: CanvasItem, at: Vector2, r: float, k: float, turn: float, c: Poster) -> void:
	Press.fill(ci, Press.ellipse(at, r * 1.7, r * 1.7, 0.0, 28), Press.dots(c.paper, 0.5 * k + 0.12))
	Press.flat(ci, Press.star(at, 4, r * (0.8 + 1.3 * k), 0.16, turn, 0.0), c.paper)
	Press.flat(ci, Press.star(at, 7, r * (0.5 + 0.55 * k), 0.45, turn + 0.3, 0.5), c.paper)


## Appareil photo à ampoule, vu de face.
static func camera(ci: CanvasItem, at: Vector2, g: float, c: Poster) -> void:
	Press.form(ci, Press.box(at.x - g, at.y - g * 0.62, g * 2.0, g * 1.25), c.paper, c, 0.5)
	Press.flat(ci, Press.ellipse(at, g * 0.55, g * 0.55), c.ink)
	Press.flat(ci, Press.ellipse(at, g * 0.33, g * 0.33), c.second)
	Press.flat(ci, Press.box(at.x + g * 1.0, at.y - g * 1.2, g * 0.22, g * 1.7), c.ink)
	Press.form(ci, Press.ellipse(at + Vector2(1.1, -1.55) * g, g * 0.62, g * 0.62), c.paper, c, 0.5)
	Press.flat(ci, Press.ellipse(at + Vector2(1.1, -1.55) * g, g * 0.2, g * 0.2), c.ink)
