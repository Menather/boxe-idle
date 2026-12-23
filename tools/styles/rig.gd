extends RefCounted
## Boxeur articulé des essais de style. Construit des contours lisses, rangés de
## l'arrière vers l'avant, que chaque style peint à sa façon.
## Même repère et mêmes poses que `Figure` : environ 300 px de haut, regard à droite.

const POSES: Dictionary = {
	"guard": {"hip": Vector2(0, 4), "lean": 0.12, "head": Vector2(2, 2), "gf": Vector2(64, -218), "gb": Vector2(44, -230), "ff": Vector2(44, 0), "fb": Vector2(-44, 0)},
	"punch": {"hip": Vector2(24, 10), "lean": 0.34, "head": Vector2(-4, 6), "gf": Vector2(162, -238), "gb": Vector2(62, -216), "ff": Vector2(70, 0), "fb": Vector2(-62, 0)},
	"jab": {"hip": Vector2(12, 6), "lean": 0.2, "head": Vector2(0, 4), "gf": Vector2(132, -232), "gb": Vector2(46, -230), "ff": Vector2(56, 0), "fb": Vector2(-46, 0)},
	"hit": {"hip": Vector2(-16, 6), "lean": -0.27, "head": Vector2(-10, 2), "gf": Vector2(44, -160), "gb": Vector2(6, -146), "ff": Vector2(46, 0), "fb": Vector2(-62, 0)},
	"slip": {"hip": Vector2(-6, 26), "lean": 0.42, "head": Vector2(-8, 8), "gf": Vector2(66, -188), "gb": Vector2(48, -196), "ff": Vector2(50, 0), "fb": Vector2(-50, 0)},
	"lift_low": {"hip": Vector2(0, 26), "lean": 0.04, "head": Vector2(6, -5), "gf": Vector2(84, -240), "gb": Vector2(-62, -240), "ff": Vector2(42, 0), "fb": Vector2(-44, 0)},
	"lift_high": {"hip": Vector2(0, 0), "lean": -0.03, "head": Vector2(6, -8), "gf": Vector2(76, -318), "gb": Vector2(-66, -318), "ff": Vector2(42, 0), "fb": Vector2(-44, 0)},
}
## Proportions de référence. Chaque style les déforme.
const BODY: Dictionary = {"bulk": 1.0, "leg_bulk": 1.0, "head": 1.0, "glove": 1.0, "boot": 1.0, "chest": 1.0, "belly": 0.0,
	"legs": 1.0, "face": "hero", "hair": "banane", "gloves": true, "split": false}


static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var p: Dictionary = {}
	for key: String in a:
		p[key] = lerp(a[key], b[key], t)
	return p


static func smooth(points: PackedVector2Array, steps: int = 5) -> PackedVector2Array:
	var out: PackedVector2Array = []
	var n: int = points.size()
	for i in n:
		for k in steps:
			out.append(points[i].cubic_interpolate(points[(i + 1) % n], points[(i - 1 + n) % n], points[(i + 2) % n], float(k) / steps))
	return out


static func ellipse(c: Vector2, rx: float, ry: float, turn: float = 0.0, n: int = 28) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i in n:
		out.append(c + Vector2(cos(TAU * i / n) * rx, sin(TAU * i / n) * ry).rotated(turn))
	return out


static func area(p: PackedVector2Array) -> float:
	var s: float = 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return s * 0.5


static func union(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var best: PackedVector2Array = a
	var top: float = 0.0
	for q: PackedVector2Array in Geometry2D.merge_polygons(a, b):
		if absf(area(q)) > top:
			top = absf(area(q))
			best = q
	return best


## Membre galbé : profil [position, épaisseur côté gauche, épaisseur côté droit].
static func limb(a: Vector2, b: Vector2, profile: Array, k: float) -> PackedVector2Array:
	var d: Vector2 = b - a
	var n: Vector2 = Vector2(-d.y, d.x).normalized() * k
	var pts: PackedVector2Array = []
	for row: Array in profile:
		pts.append(a + d * row[0] + n * row[1])
	for i in range(profile.size() - 1, -1, -1):
		pts.append(a + d * profile[i][0] - n * profile[i][2])
	return smooth(pts, 4)


## Renvoie {parts: [{id, poly, mat}], points: {...}} en repère écran.
static func build(p: Dictionary, body: Dictionary, frame: Transform2D) -> Dictionary:
	var b: Dictionary = BODY.duplicate()
	b.merge(body, true)
	var parts: Array[Dictionary] = []
	var points: Dictionary = {}
	var add: Callable = func(id: String, poly: PackedVector2Array, mat: String) -> void:
		parts.append({"id": id, "poly": frame * poly, "mat": mat})
	var hip: Vector2 = Vector2(0, -146 * b.legs) + p.hip
	var up: Vector2 = Vector2(sin(p.lean), -cos(p.lean))
	var side: Vector2 = Vector2(-up.y, up.x)
	var w: float = b.chest
	var tr: Callable = func(s: float, u: float) -> Vector2: return hip + side * s * w + up * u
	var lift: Vector2 = Vector2(0, 146 * (1.0 - b.legs))
	var sf: Vector2 = tr.call(14, 86)
	var sb: Vector2 = tr.call(-20, 86)
	_arm(add, points, "b", sb, p.gb + lift, b)
	_leg(add, points, "b", hip - side * 11, p.fb, b)
	# Buste.
	var g: float = b.belly
	var torso: PackedVector2Array = smooth([tr.call(23, -8), tr.call(24 + g, 14), tr.call(23 + g, 34), tr.call(31, 52), tr.call(39, 68), tr.call(36, 84), tr.call(24, 96),
		tr.call(4, 102), tr.call(-20, 101), tr.call(-34, 90), tr.call(-39, 72), tr.call(-33, 46), tr.call(-25, 24), tr.call(-24, -8)])
	var hc: Vector2 = tr.call(10 / w, 130 + (b.head - 1.0) * 24) + p.head
	var neck: PackedVector2Array = limb(tr.call(0, 90), hc + Vector2(-4, 0), [[0.0, 24, 22], [0.35, 16, 14], [0.7, 13, 12], [1.0, 12, 11]], minf(b.bulk, 1.25))
	add.call("torso", union(torso, neck), "skin")
	# Modelé : pectoral, sternum, abdominaux.
	add.call("mark", smooth([tr.call(36, 64), tr.call(25, 57), tr.call(8, 58), tr.call(-3, 66), tr.call(8, 61.5), tr.call(25, 61)]), "mark")
	for k in 3:
		var u: float = 46 - k * 13
		add.call("mark", smooth([tr.call(21 + g * 0.8, u + 1), tr.call(14, u - 2), tr.call(5, u), tr.call(14, u + 1)], 3), "mark")
	add.call("mark", smooth([tr.call(3, 54), tr.call(1.5, 34), tr.call(3, 14), tr.call(4.5, 34)], 3), "mark")
	_head(add, points, hc, p.lean * 0.45, b)
	_leg(add, points, "f", hip + side * 10, p.ff, b)
	# Taille du short, élastique.
	var waist: PackedVector2Array = smooth([tr.call(-26, 15), tr.call(-29, -4), tr.call(-28, -26), tr.call(0, -40), tr.call(28 + g * 0.6, -26), tr.call(29 + g, -4), tr.call(26 + g, 15)], 3)
	var last: Dictionary = parts[-1]
	last.poly = union(last.poly, frame * waist)
	add.call("belt", smooth([tr.call(-28, 5), tr.call(-27.5, 11), tr.call(-26, 17), tr.call(0, 14.5), tr.call(24 + g, 17), tr.call(26 + g, 11), tr.call(26.5 + g, 5), tr.call(0, 2.5)], 3), "belt")
	_arm(add, points, "f", sf, p.gf + lift, b)
	for key: String in points:
		points[key] = frame * points[key]
	return {"parts": parts, "points": points}


static func _arm(add: Callable, points: Dictionary, k: String, s: Vector2, hand: Vector2, b: Dictionary) -> void:
	var j: Array[Vector2] = Figure._bend(s, hand, 54, 52, -1.0 if k == "b" and hand.y < s.y and hand.x < s.x else 1.0)
	var m: float = b.bulk
	var upper: PackedVector2Array = limb(s, j[0], [[-0.12, 13, 13], [0.1, 20, 18], [0.45, 17, 20], [0.8, 13, 14], [1.08, 9, 10]], m)
	var fore: PackedVector2Array = limb(j[0], j[1], [[-0.14, 9, 9], [0.18, 16, 15], [0.45, 15, 13], [0.8, 10, 10], [1.05, 9, 9]], m)
	var delt: PackedVector2Array = ellipse(s + (j[0] - s) * 0.08, 22 * m, 20 * m)
	if b.split:
		add.call("upper_" + k, union(upper, delt), "skin")
		add.call("fore_" + k, fore, "skin")
	else:
		add.call("arm_" + k, union(union(upper, delt), fore), "skin")
	var d: Vector2 = (j[1] - j[0]).normalized()
	var n: Vector2 = Vector2(d.y, -d.x)
	# Pouce toujours du côté de la tête.
	if n.y > 0.35:
		n = -n
	var z: float = b.glove
	var at: Callable = func(x: float, y: float) -> Vector2: return j[1] + (d * x + n * y) * z
	if b.gloves:
		add.call("cuff_" + k, smooth([at.call(-15, -12), at.call(-15, 12), at.call(-4, 13.5), at.call(5, 12), at.call(5, -12), at.call(-4, -13.5)], 3), "cuff")
		add.call("glove_" + k, smooth([at.call(1, -12), at.call(9, -18), at.call(25, -20), at.call(39, -14), at.call(43, 0), at.call(38, 13), at.call(24, 18), at.call(9, 15), at.call(1, 12)]), "glove")
		add.call("thumb_" + k, smooth([at.call(4, 10), at.call(7, 19), at.call(19, 22), at.call(29, 17), at.call(27, 10), at.call(15, 9)]), "glove")
		points["hand_" + k] = at.call(38, 0)
	else:
		add.call("wrap_" + k, smooth([at.call(-16, -10), at.call(-16, 10), at.call(3, 11), at.call(3, -11)], 3), "wrap")
		add.call("fist_" + k, smooth([at.call(1, -11), at.call(14, -14), at.call(23, -9), at.call(24, 7), at.call(15, 13), at.call(1, 11)]), "skin")
		points["hand_" + k] = at.call(14, 0)
	points["elbow_" + k] = j[0]
	points["shoulder_" + k] = s


static func _leg(add: Callable, points: Dictionary, k: String, h: Vector2, foot: Vector2, b: Dictionary) -> void:
	var ankle: Vector2 = foot + Vector2(-4, -16)
	var j: Array[Vector2] = Figure._bend(h, ankle, 74 * b.legs, 72 * b.legs, -1.0)
	var m: float = b.leg_bulk
	var thigh: PackedVector2Array = limb(h, j[0], [[-0.08, 20, 20], [0.2, 25, 26], [0.6, 19, 23], [0.92, 14, 16], [1.08, 11, 12]], m)
	var shin: PackedVector2Array = limb(j[0], j[1], [[-0.1, 11, 13], [0.25, 20, 14], [0.5, 17, 12], [0.8, 10, 9], [1.05, 8, 8]], m)
	if b.split:
		add.call("shin_" + k, shin, "skin")
		add.call("thigh_" + k, thigh, "skin")
	else:
		add.call("leg_" + k, union(thigh, shin), "skin")
	var z: float = b.boot
	var a: Vector2 = foot
	var at: Callable = func(x: float, y: float) -> Vector2: return a + Vector2(-4, 0) + Vector2(x, y) * z
	add.call("boot_" + k, smooth([at.call(-12, -48), at.call(0, -45), at.call(12, -48), at.call(12, -28), at.call(20, -17), at.call(34, -12), at.call(38, -2), at.call(30, 0), at.call(-10, 0), at.call(-16, -4), at.call(-14, -22)], 4), "boot")
	add.call("sole_" + k, PackedVector2Array([at.call(-16, -4), at.call(38, -4), at.call(37, 1), at.call(-15, 1)]), "sole")
	for i in 3:
		add.call("lace", PackedVector2Array([at.call(3, -41 + i * 8), at.call(13, -43 + i * 8), at.call(13, -40 + i * 8), at.call(3, -38 + i * 8)]), "sole")
	points["knee_" + k] = j[0]
	points["foot_" + k] = foot
	var d: Vector2 = (j[0] - h).normalized()
	var n: Vector2 = Vector2(-d.y, d.x)
	var r: float = maxf(m, 1.0)
	var hem: Vector2 = h + d * 60 * b.legs
	add.call("shorts_" + k, smooth([h + n * 25 * r - d * 12, h + n * 28 * r + d * 20, hem + n * 28 * r, hem + d * 3, hem - n * 28 * r, h - n * 28 * r + d * 20, h - n * 24 * r - d * 12], 4), "shorts")
	if k == "f":
		points["stripe_a"] = h - d * 6
		points["stripe_b"] = hem + d * 1


static func _head(add: Callable, points: Dictionary, c: Vector2, tilt: float, b: Dictionary) -> void:
	var up: Vector2 = Vector2(sin(tilt), -cos(tilt))
	var sd: Vector2 = Vector2(-up.y, up.x)
	var z: float = b.head
	var at: Callable = func(x: float, y: float) -> Vector2: return c + (sd * x + up * y) * z
	var sh: Callable = func(list: Array, steps: int = 4) -> PackedVector2Array:
		var pts: PackedVector2Array = []
		for i in range(0, list.size(), 2):
			pts.append(at.call(list[i], list[i + 1]))
		return smooth(pts, steps) if steps > 0 else pts
	points["head"] = c
	points["face"] = at.call(24, -4)
	var hair: String = b.hair
	match b.face:
		"hero":
			add.call("head", sh.call([-14, -20, -23, -6, -25, 9, -18, 22, -5, 28, 9, 27, 18, 20, 21, 12, 23, 8, 21, 4, 26, -3, 29, -7, 22, -10, 24, -14, 21, -17, 23, -23, 19, -30, 9, -31, -2, -25], 4), "skin")
			add.call("face", sh.call([12, 9, 23, 10, 24, 6, 15, 5], 2), "hair")
			add.call("face", sh.call([14, 4.5, 21, 5, 20, 1.5, 16, 1], 2), "mark")
			add.call("face", sh.call([15, -15, 23, -13.5, 22, -16, 16, -17], 2), "mark")
			add.call("face", sh.call([5, 0, 8, -10, 2, -24, 12, -29, 4, -29, -3, -23, 3, -10], 3), "mark")
			add.call("ear", sh.call([-9, 5, -2, 6, -1, -2, -5, -9, -10, -4], 4), "ear")
		"bd":
			add.call("head", sh.call([-14, -22, -22, -6, -23, 10, -16, 24, -3, 30, 10, 28, 18, 20, 20, 10, 19, -14, 27, -20, 30, -30, 22, -38, 8, -37, -4, -30], 4), "skin")
			add.call("eye", sh.call([7, 14, 14, 16, 19, 10, 18, 1, 12, -1, 7, 5], 4), "white")
			add.call("pupil", ellipse(at.call(15, 6), 2.8 * z, 4 * z), "ink")
			add.call("brow", sh.call([3, 17, 13, 22, 23, 17, 22, 12, 13, 16, 4, 12], 3), "hair")
			add.call("nose", sh.call([14, 3, 24, 6, 37, 2, 40, -8, 32, -15, 20, -14, 13, -7], 4), "nose")
			add.call("mouth", sh.call([8, -20, 16, -25, 24, -23, 23, -26, 15, -29, 7, -23], 3), "ink")
			add.call("ear", sh.call([-13, 6, -6, 8, -3, 0, -6, -9, -13, -8, -15, 0], 4), "ear")
		"paper":
			add.call("head", sh.call([-20, -20, -24, 6, -16, 24, 4, 28, 18, 20, 20, 8, 34, -8, 20, -11, 23, -30, 4, -32], 2), "skin")
			add.call("eye", ellipse(at.call(12, 5), 4.6 * z, 4.6 * z), "white")
			add.call("pupil", ellipse(at.call(13.5, 5), 2.3 * z, 2.3 * z), "ink")
			add.call("mouth", sh.call([9, -20, 21, -18, 21, -22, 10, -24], 0), "ink")
			add.call("ear", ellipse(at.call(-6, -2), 5.5 * z, 7.5 * z), "ear")
	match hair:
		"banane":
			add.call("hair", sh.call([-9, 2, -17, -10, -25, -8, -29, 8, -25, 26, -10, 37, 10, 43, 28, 42, 35, 33, 30, 24, 18, 21, 6, 20, -2, 14, -5, 5], 4), "hair")
			add.call("shine", sh.call([-16, 25, -2, 34, 16, 37, 27, 35, 14, 33, 0, 28], 4), "hairlight")
		"moustache":
			add.call("hair", sh.call([12, -10, 24, -8, 31, -14, 34, -11, 31, -19, 22, -17, 12, -20, 7, -15], 3), "hair")
			if b.face == "hero":
				add.call("hair", sh.call([-24, 8, -14, 9, -11, 0, -14, -10, -23, -8], 3), "hair")
