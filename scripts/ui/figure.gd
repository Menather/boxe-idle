class_name Figure
extends RefCounted
## Boxeur articulé dessiné par code : aplats d'encre découpés par un filet de papier.
## Repère : origine entre les pieds, y vers le haut négatif, environ 300 px de haut,
## regard vers la droite.

const UPPER_ARM: float = 52.0
const FOREARM: float = 50.0
const THIGH: float = 74.0
const SHIN: float = 74.0
const EDGE: float = 3.5

## hip : décalage du bassin. lean : inclinaison du buste. head : décalage de la tête.
## gf, gb : gants avant et arrière. ff, fb : pieds avant et arrière. rot, drop : chute.
const GUARD: Dictionary = {"hip": Vector2(0, 0), "lean": 0.1, "head": Vector2(0, 0), "gf": Vector2(56, -226),
	"gb": Vector2(34, -232), "ff": Vector2(38, 0), "fb": Vector2(-38, 0), "rot": 0.0, "drop": 0.0}
const POSES: Dictionary = {
	"jab": {"hip": Vector2(8, 2), "lean": 0.18, "gf": Vector2(122, -236), "ff": Vector2(48, 0)},
	"cross": {"hip": Vector2(16, 6), "lean": 0.34, "gb": Vector2(134, -230), "gf": Vector2(40, -214), "fb": Vector2(-30, 0), "ff": Vector2(48, 0)},
	"hook": {"hip": Vector2(12, 6), "lean": 0.22, "gf": Vector2(98, -250), "head": Vector2(-4, 2), "ff": Vector2(46, 0)},
	"uppercut": {"hip": Vector2(16, -6), "lean": 0.02, "gb": Vector2(92, -272), "gf": Vector2(38, -212), "ff": Vector2(46, 0)},
	"body": {"hip": Vector2(14, 26), "lean": 0.5, "gb": Vector2(126, -166), "gf": Vector2(66, -196), "ff": Vector2(56, 0)},
	"hit": {"hip": Vector2(-12, 4), "lean": -0.26, "head": Vector2(-14, 4), "gf": Vector2(44, -200), "gb": Vector2(16, -204), "fb": Vector2(-50, 0)},
	"hit_body": {"hip": Vector2(-14, 8), "lean": 0.46, "head": Vector2(4, 8), "gf": Vector2(46, -176), "gb": Vector2(36, -170), "fb": Vector2(-50, 0)},
	"block": {"hip": Vector2(-6, 10), "lean": 0.16, "head": Vector2(-6, 8), "gf": Vector2(40, -244), "gb": Vector2(28, -244)},
	"slip": {"hip": Vector2(-8, 26), "lean": 0.34, "head": Vector2(-12, 12), "gf": Vector2(48, -200), "gb": Vector2(30, -206)},
	"down": {"hip": Vector2(0, 0), "lean": -0.1, "head": Vector2(-6, 2), "gf": Vector2(50, -160), "gb": Vector2(-46, -170), "ff": Vector2(34, -4), "fb": Vector2(2, 0), "rot": -1.5, "drop": -34.0},
	"kneel": {"hip": Vector2(-6, 62), "lean": 0.42, "head": Vector2(4, 8), "gf": Vector2(64, -76), "gb": Vector2(10, -120), "ff": Vector2(44, 0), "fb": Vector2(-74, 0)},
	"win": {"hip": Vector2(0, 0), "lean": -0.08, "head": Vector2(0, -2), "gf": Vector2(48, -336), "gb": Vector2(-42, -334), "ff": Vector2(30, 0), "fb": Vector2(-30, 0)},
	"tired": {"hip": Vector2(-4, 10), "lean": 0.3, "head": Vector2(4, 8), "gf": Vector2(46, -150), "gb": Vector2(24, -152)},
	"stand": {"hip": Vector2(0, 0), "lean": 0.0, "gf": Vector2(26, -132), "gb": Vector2(-22, -134), "ff": Vector2(20, 0), "fb": Vector2(-20, 0)},
}


static func pose(name: String) -> Dictionary:
	var p: Dictionary = GUARD.duplicate()
	if POSES.has(name):
		p.merge(POSES[name], true)
	return p


static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var p: Dictionary = {}
	for key: String in a:
		p[key] = lerp(a[key], b[key], t)
	return p


## Dessine le boxeur. Renvoie les points utiles aux accessoires, en repère écran.
static func draw(ci: CanvasItem, at: Vector2, size: float, facing: float, p: Dictionary, look: Dictionary,
		colors: Poster, gloves: bool = true) -> Dictionary:
	var frame: Transform2D = Transform2D(0.0, Vector2(facing * size, size), 0.0, at + Vector2(0, p.drop * size))
	frame = frame * Transform2D(p.rot, Vector2.ZERO)
	ci.draw_set_transform_matrix(frame)
	var hip: Vector2 = Vector2(0, -146) + p.hip
	var up: Vector2 = Vector2(sin(p.lean), -cos(p.lean))
	var side: Vector2 = Vector2(-up.y, up.x)
	var chest: Vector2 = hip + up * 82.0
	var neck: Vector2 = hip + up * 102.0
	var head: Vector2 = hip + up * 130.0 + side * 6.0 + p.head
	var shoulder_f: Vector2 = chest + side * 12.0 + up * 8.0
	var shoulder_b: Vector2 = chest - side * 16.0 + up * 8.0
	var trunk: Color = colors.main if int(look.get("color", 0)) == 0 else colors.second
	var hand_b: Vector2 = _arm(ci, shoulder_b, p.gb, trunk, colors, gloves)
	_leg(ci, hip - side * 9.0, p.fb, trunk, colors, look)
	# Buste en V, taille marquée.
	var torso: PackedVector2Array = [hip - side * 21, hip - side * 23 + up * 30, chest - side * 35 + up * 4, chest - side * 28 + up * 22,
		neck - side * 11, neck + side * 13, chest + side * 27 + up * 20, chest + side * 33 - up * 4, hip + side * 24 + up * 34, hip + side * 21]
	_shape(ci, torso, colors.ink, colors.paper)
	_limb(ci, neck - up * 6, head, 12.0, 11.0, colors.ink, colors.paper, false)
	_head(ci, head, up, side, look, colors)
	_leg(ci, hip + side * 8.0, p.ff, trunk, colors, look)
	# Ceinture du short par-dessus les deux cuisses.
	var wide: bool = int(look.get("shorts", 0)) == 2
	var waist: PackedVector2Array = [hip - side * 28 - up * (4 if wide else 14), hip - side * 25 + up * 18, hip + side * 27 + up * 18, hip + side * 30 - up * (4 if wide else 14)]
	if wide:
		_shape(ci, waist, colors.paper, colors.ink, 2.0)
	else:
		_fill(ci, waist, trunk)
		ci.draw_line(waist[1] - up * 9, waist[2] - up * 9, colors.ink, 2.5, true)
	var hand_f: Vector2 = _arm(ci, shoulder_f, p.gf, trunk, colors, gloves)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return {"front": frame * hand_f, "back": frame * hand_b, "head": frame * head, "chest": frame * chest,
		"shoulder": frame * (shoulder_b + up * 16)}


static func _arm(ci: CanvasItem, shoulder: Vector2, target: Vector2, trunk: Color, colors: Poster, gloves: bool) -> Vector2:
	var joint: Array[Vector2] = _bend(shoulder, target, UPPER_ARM, FOREARM, 1.0)
	_limb(ci, shoulder, joint[0], 15.5, 11.5, colors.ink, colors.paper)
	_limb(ci, joint[0], joint[1], 11.5, 8.5, colors.ink, colors.paper)
	_disc(ci, joint[0], 10.5, colors.ink)
	var along: Vector2 = (joint[1] - joint[0]).normalized()
	if gloves:
		_limb(ci, joint[1] - along * 6, joint[1] + along * 2, 11.0, 11.0, colors.paper, colors.ink, true, 2.0)
		_limb(ci, joint[1] + along * 9, joint[1] + along * 19, 17.0, 15.0, trunk, colors.ink, true, 2.5)
		_disc(ci, joint[1] + along * 11 + Vector2(along.y, -along.x) * 13.0, 7.0, trunk)
		return joint[1] + along * 16
	_limb(ci, joint[1] - along * 7, joint[1], 9.0, 9.5, colors.paper, colors.ink, true, 1.5)
	_disc(ci, joint[1] + along * 9, 11.5, colors.ink)
	return joint[1] + along * 9


static func _leg(ci: CanvasItem, hip: Vector2, foot: Vector2, trunk: Color, colors: Poster, look: Dictionary) -> void:
	var ankle: Vector2 = foot + Vector2(-4, -14)
	var joint: Array[Vector2] = _bend(hip, ankle, THIGH, SHIN, -1.0)
	_limb(ci, joint[0], joint[1], 13.5, 8.0, colors.ink, colors.paper)
	_limb(ci, hip, joint[0], 21.0, 13.5, colors.ink, colors.paper)
	_disc(ci, joint[0], 12.5, colors.ink)
	# Chaussure montante.
	var a: Vector2 = joint[1]
	_shape(ci, [a + Vector2(-10, -22), a + Vector2(9, -22), a + Vector2(11, -2), a + Vector2(27, 6), a + Vector2(28, 14), a + Vector2(-12, 14)],
		colors.ink, colors.paper, 2.5)
	ci.draw_line(a + Vector2(-11, -17), a + Vector2(9, -17), colors.paper, 3.0)
	# Jambe de short.
	var down: Vector2 = (joint[0] - hip).normalized()
	var out: Vector2 = Vector2(-down.y, down.x)
	var hem: Vector2 = hip + down * 58.0
	var cloth: PackedVector2Array = [hip + out * 22 - down * 8, hem + out * 25, hem - out * 24, hip - out * 22 - down * 8]
	_shape(ci, cloth, trunk, colors.ink, 2.0)
	match int(look.get("shorts", 0)):
		1:
			ci.draw_line(hip - down * 6, hem, colors.paper, 7.0)
		3:
			for k in [-13.0, 1.0, 15.0]:
				ci.draw_line(hip + out * k * 0.9 - down * 4, hem + out * k, colors.paper, 4.0)


static func _head(ci: CanvasItem, c: Vector2, up: Vector2, side: Vector2, look: Dictionary, colors: Poster) -> void:
	var at: Callable = func(x: float, y: float) -> Vector2: return c + (side * x + up * y) * 1.12
	var hair: int = int(look.get("hair", 0))
	if hair == 2:
		_disc(ci, at.call(-5, 12), 31.0, colors.paper)
		_disc(ci, at.call(-5, 12), 28.0, colors.ink)
	if hair == 4:
		_shape(ci, [at.call(-14, 22), at.call(-24, 24), at.call(-44, 4), at.call(-46, -20), at.call(-34, -8), at.call(-18, 6)], colors.ink, colors.paper)
	# Profil : front, nez, menton volontaire.
	var skull: PackedVector2Array = [at.call(-17, -8), at.call(-20, 6), at.call(-16, 19), at.call(-4, 25), at.call(9, 23), at.call(17, 14),
		at.call(18, 6), at.call(25, -2), at.call(18, -5), at.call(19, -11), at.call(17, -20), at.call(4, -22), at.call(-8, -15)]
	_shape(ci, skull, colors.ink, colors.paper)
	# Silhouette pure : aucun trait de visage, seul le profil parle.
	match hair:
		1:
			_shape(ci, [at.call(-20, 8), at.call(-20, 24), at.call(-2, 32), at.call(24, 38), at.call(30, 26), at.call(16, 17), at.call(-8, 18)], colors.ink, colors.paper, 2.0)
		3:
			_shape(ci, [at.call(-22, 10), at.call(-26, 26), at.call(-12, 40), at.call(8, 42), at.call(18, 28), at.call(8, 22), at.call(-10, 20)], colors.main, colors.ink, 2.0)
		5:
			_shape(ci, [at.call(-21, 8), at.call(-19, 16), at.call(17, 17), at.call(18, 10)], colors.paper, colors.ink, 1.5)
	match int(look.get("face", 0)):
		1:
			_shape(ci, [at.call(14, -4), at.call(27, -5), at.call(32, -13), at.call(24, -10), at.call(15, -9)], colors.ink, colors.paper, 1.5)
		2:
			_shape(ci, [at.call(-10, -8), at.call(6, -11), at.call(23, -10), at.call(27, -26), at.call(12, -38), at.call(-6, -26)], colors.ink, colors.paper, 2.0)
		3:
			_shape(ci, [at.call(9, -17), at.call(21, -16), at.call(25, -34), at.call(13, -29)], colors.ink, colors.paper, 2.0)


## Cinématique inverse à deux os. Renvoie l'articulation et l'extrémité atteinte.
static func _bend(from: Vector2, to: Vector2, a: float, b: float, way: float) -> Array[Vector2]:
	var gap: Vector2 = to - from
	var d: float = clampf(gap.length(), absf(a - b) + 1.0, a + b - 0.5)
	var dir: Vector2 = gap.normalized() if gap.length() > 0.01 else Vector2.DOWN
	var along: float = (a * a - b * b + d * d) / (2.0 * d)
	var out: float = sqrt(maxf(0.0, a * a - along * along))
	return [from + dir * along + Vector2(-dir.y, dir.x) * out * way, from + dir * d]


static func _limb(ci: CanvasItem, a: Vector2, b: Vector2, ra: float, rb: float, fill: Color, edge: Color, outlined: bool = true, width: float = EDGE) -> void:
	if outlined:
		_capsule(ci, a, b, ra + width, rb + width, edge)
	_capsule(ci, a, b, ra, rb, fill)


static func _capsule(ci: CanvasItem, a: Vector2, b: Vector2, ra: float, rb: float, color: Color) -> void:
	var dir: Vector2 = (b - a).normalized()
	if dir != Vector2.ZERO:
		var n: Vector2 = Vector2(-dir.y, dir.x)
		_fill(ci, [a + n * ra, b + n * rb, b - n * rb, a - n * ra], color)
	_disc(ci, a, ra, color)
	_disc(ci, b, rb, color)


static func _disc(ci: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	ci.draw_circle(c, r, color, true, -1.0, true)


static func _shape(ci: CanvasItem, points: PackedVector2Array, fill: Color, edge: Color, width: float = EDGE) -> void:
	var loop: PackedVector2Array = points.duplicate()
	loop.append(points[0])
	loop.append(points[1])
	ci.draw_polyline(loop, edge, width * 2.0, true)
	_fill(ci, points, fill)


static func _fill(ci: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	ci.draw_colored_polygon(points, color)
	var loop: PackedVector2Array = points.duplicate()
	loop.append(points[0])
	ci.draw_polyline(loop, color, 1.2, true)
