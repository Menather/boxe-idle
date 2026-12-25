class_name Guise
extends RefCounted
## Têtes et tenues des adversaires hors du monde (`look.guise`, data/specials.json), ajoutées aux
## parties de Figure. Même repère que lui : `sh` place une liste de points autour de la tête, `tr`
## un point du buste (de côté, puis vers le haut). La matière d'une partie est une encre de Poster.
## Une partie d'id « guise » est un aplat repeint avec la tête, « kit » un aplat du corps.


## Remplace la tête entière. Renvoie faux si la tête habituelle convient.
static func head(kind: String, add: Callable, sh: Callable) -> bool:
	match kind:
		"bear":
			for ear: Array in [[-24, 24], [8, 30]]:
				var e: PackedVector2Array = _disc(sh, ear[0], ear[1], 12)
				add.call("head", e, "skin")
				add.call("guise", _disc(sh, ear[0] + 1, ear[1] - 1, 6), "second")
			add.call("head", sh.call([-14, -26, -30, -8, -30, 12, -18, 27, 2, 30, 18, 22, 25, 8, 27, -10, 18, -27, 2, -32]), "skin")
			add.call("head", sh.call([10, 2, 24, 4, 39, -3, 42, -14, 34, -25, 18, -27, 8, -18, 6, -7]), "second")
			add.call("guise", sh.call([31, 3, 41, 1, 45, -6, 38, -10, 31, -5], 3), "ink")
			add.call("guise", sh.call([38, -10, 36, -17, 24, -19, 14, -14, 24, -16, 34, -15], 3), "ink")
			add.call("guise", _disc(sh, 14, 9, 4), "ink")
			add.call("guise", sh.call([5, 17, 20, 13, 20, 16, 7, 21], 2), "ink")
			return true
		"robot":
			add.call("head", sh.call([-3, 30, 2, 30, 2, 52, -3, 52], 1), "ink")
			add.call("head", _disc(sh, -0.5, 54, 6), "main")
			add.call("head", _block(sh, -34, -4, 10, 14), "second")
			add.call("head", _block(sh, -27, -30, 54, 62), "skin")
			add.call("guise", _block(sh, -2, 2, 31, 15), "ink")
			add.call("guise", _block(sh, 13, 6, 10, 7), "main")
			add.call("guise", _block(sh, 2, -23, 25, 13), "ink")
			for i in 4:
				add.call("guise", _block(sh, 4 + i * 6, -21, 3, 9), "second")
			for at: Array in [[-21, 25], [21, 25], [-21, -23]]:
				add.call("guise", _disc(sh, at[0], at[1], 2.6), "ink")
			return true
	return false


## Ce qui se pose par-dessus une tête ordinaire : coiffure, chapeau, lunettes.
static func hat(kind: String, add: Callable, sh: Callable) -> void:
	match kind:
		"postman":
			add.call("hair", sh.call([-27, 13, -29, 30, -14, 43, 10, 45, 27, 37, 26, 21, 0, 15]), "main")
			add.call("guise", sh.call([-28, 14, -27, 21, 0, 24, 27, 28, 27, 20, 0, 15], 2), "ink")
			add.call("hair", sh.call([14, 20, 30, 24, 47, 17, 44, 12, 28, 14, 14, 13], 3), "ink")
			add.call("guise", _disc(sh, 14, 33, 6), "second")
			add.call("guise", sh.call([9, 34, 14, 29, 20, 35, 14, 32], 1), "ink")
		"granny":
			add.call("hair", _disc(sh, -20, 42, 15), "paper")
			add.call("hair", sh.call([-9, 0, -24, -14, -31, 4, -29, 24, -14, 37, 8, 38, 22, 29, 24, 17, 10, 21, -1, 12]), "paper")
			add.call("guise", sh.call([-34, 50, -5, 38, -4, 41, -33, 54], 1), "main")
			_glasses(add, sh, "second")
			add.call("guise", _disc(sh, -6, -9, 4), "second")
		"baron":
			# Une crinière de cinéma, plus haute et plus longue que tout le reste.
			add.call("hair", sh.call([-7, 0, -11, -20, -20, -38, -34, -50, -52, -48, -46, -40, -60, -30, -50, -26, -62, -10, -48, -6, -54, 12, -44, 32, -28, 50, -6, 60, 18, 62, 36, 54, 42, 40, 36, 29, 27, 27, 30, 36, 20, 40, 8, 34, 2, 22, -4, 12], 4), "hair")
			add.call("shine", sh.call([-34, 26, -20, 42, 0, 51, 22, 53, 32, 46, 18, 48, 0, 44, -18, 34], 3), "paper")
			add.call("shine", sh.call([-46, -34, -38, -20, -32, 4, -28, -6, -32, -24], 3), "paper")
			add.call("guise", sh.call([14, 13, 28, 14, 30, 0, 17, -2]), "second")
			add.call("guise", sh.call([17, 10, 25, 11, 27, 3, 19, 1]), "paper")
			add.call("guise", _disc(sh, 23, 5, 2), "ink")
		"professor":
			add.call("hair", sh.call([-8, 2, -14, -16, -30, -20, -44, -6, -38, 4, -48, 14, -34, 20, -36, 32, -20, 28, -13, 16]), "paper")
			add.call("hair", sh.call([3, 27, -2, 38, 8, 35, 14, 44, 18, 33, 26, 34, 18, 24], 3), "paper")
			_glasses(add, sh, "ink")
			add.call("guise", sh.call([-18, 14, 12, 21, 13, 24, -18, 17], 1), "main")


## Ce qui habille le buste, sous le bras avant.
static func chest(kind: String, add: Callable, tr: Callable) -> void:
	match kind:
		"bear":
			add.call("kit", Press.smooth([tr.call(30, 66), tr.call(8, 62), tr.call(4, 40), tr.call(14, 18), tr.call(27, 22), tr.call(31, 46)]), "second")
		"robot":
			add.call("plate", PackedVector2Array([tr.call(-38, 92), tr.call(35, 92), tr.call(38, 24), tr.call(-34, 24)]), "skin")
			add.call("kit", PackedVector2Array([tr.call(-4, 82), tr.call(30, 82), tr.call(31, 58), tr.call(-3, 58)]), "ink")
			for i in 3:
				add.call("kit", Press.ellipse(tr.call(4 + i * 11, 70), 4, 4, 0.0, 12), ["main", "second", "paper"][i])
			add.call("kit", Press.ellipse(tr.call(14, 41), 11, 11), "ink")
			add.call("kit", Press.ellipse(tr.call(14, 41), 8, 8), "second")
			add.call("kit", PackedVector2Array([tr.call(13, 40), tr.call(20, 47), tr.call(15, 39)]), "ink")
			for at: Array in [[-31, 86], [-29, 31]]:
				add.call("kit", Press.ellipse(tr.call(at[0], at[1]), 3, 3, 0.0, 10), "ink")
		"postman":
			# La bandoulière et ses lettres.
			add.call("kit", PackedVector2Array([tr.call(-26, 98), tr.call(-15, 101), tr.call(28, 18), tr.call(20, 12)]), "ink")
			add.call("kit", PackedVector2Array([tr.call(24, 82), tr.call(34, 80), tr.call(33, 70), tr.call(25, 71)]), "second")
		"granny":
			add.call("shawl", Press.smooth([tr.call(-37, 98), tr.call(4, 104), tr.call(30, 92), tr.call(38, 66), tr.call(14, 52), tr.call(-16, 46), tr.call(-42, 60)]), "second")
			for i in 5:
				add.call("kit", Press.ellipse(tr.call(4 + i * 6, 96 - i * i * 0.9), 4.2, 4.2, 0.0, 12), "paper")
		"baron":
			add.call("shawl", Press.smooth([tr.call(-2, 100), tr.call(26, 96), tr.call(36, 78), tr.call(24, 74), tr.call(32, 60), tr.call(16, 62), tr.call(12, 48), tr.call(4, 66), tr.call(-6, 76), tr.call(4, 84)]), "paper")
			add.call("kit", Press.ellipse(tr.call(17, 88), 6, 6, 0.0, 14), "main")
		"professor":
			add.call("kit", PackedVector2Array([tr.call(24, 92), tr.call(34, 82), tr.call(38, 48), tr.call(30, 38), tr.call(27, 52), tr.call(27, 78)]), "main")


## Ce qui tombe de la taille, devant les jambes.
static func skirt(kind: String, add: Callable, hip: Vector2) -> void:
	match kind:
		"granny":
			var hem: PackedVector2Array = [hip + Vector2(-27, -18), hip + Vector2(0, -23), hip + Vector2(27, -18), hip + Vector2(42, 30), hip + Vector2(54, 78),
				hip + Vector2(30, 86), hip + Vector2(8, 80), hip + Vector2(-16, 87), hip + Vector2(-44, 78), hip + Vector2(-38, 30)]
			add.call("skirt", Press.smooth(hem), "main")
			for at: Array in [[-20, 14], [4, 2], [24, 22], [-4, 34], [-28, 48], [18, 52], [38, 56], [-8, 64]]:
				add.call("kit", Press.ellipse(hip + Vector2(at[0], at[1]), 5, 5, 0.0, 14), "paper")
		"postman":
			add.call("bag", Press.smooth([hip + Vector2(6, -14), hip + Vector2(48, -10), hip + Vector2(50, 34), hip + Vector2(8, 32)], 3), "second")
			add.call("letter", PackedVector2Array([hip + Vector2(14, -24), hip + Vector2(38, -20), hip + Vector2(37, -4), hip + Vector2(13, -6)]), "paper")
			add.call("bag", PackedVector2Array([hip + Vector2(5, -10), hip + Vector2(49, -6), hip + Vector2(45, 12), hip + Vector2(9, 10)]), "second")


static func _glasses(add: Callable, sh: Callable, ink: String) -> void:
	add.call("guise", sh.call([-12, 6, 13, 7, 13, 4, -12, 3], 1), ink)
	add.call("guise", _disc(sh, 19, 4, 9), ink)
	add.call("guise", _disc(sh, 19, 4, 6.3), "paper")
	add.call("guise", _disc(sh, 21, 3.5, 2.4), "ink")


static func _disc(sh: Callable, x: float, y: float, r: float) -> PackedVector2Array:
	var list: Array = []
	for i in 8:
		list.append_array([x + cos(TAU * i / 8.0) * r, y + sin(TAU * i / 8.0) * r])
	return sh.call(list, 3)


static func _block(sh: Callable, x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return sh.call([x, y, x + w, y, x + w, y + h, x, y + h], 1)
