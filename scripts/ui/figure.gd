class_name Figure
extends RefCounted
## Boxeur articulé de l'affiche : contours galbés construits par code, puis modelés
## par la presse. Repère : origine entre les pieds, y vers le haut négatif, environ
## 300 px de haut, regard vers la droite.

## hip : décalage du bassin. lean : inclinaison du buste. head : décalage de la tête.
## gf, gb : poings avant et arrière. ff, fb : pieds avant et arrière. rot, drop : chute.
const GUARD: Dictionary = {"hip": Vector2(0, 4), "lean": 0.12, "head": Vector2(2, 2), "gf": Vector2(64, -218),
	"gb": Vector2(44, -230), "ff": Vector2(44, 0), "fb": Vector2(-44, 0), "rot": 0.0, "drop": 0.0}
const POSES: Dictionary = {
	"jab": {"hip": Vector2(18, 8), "lean": 0.26, "head": Vector2(-2, 5), "gf": Vector2(152, -236), "gb": Vector2(50, -226), "ff": Vector2(64, 0), "fb": Vector2(-54, 0)},
	"cross": {"hip": Vector2(26, 10), "lean": 0.4, "head": Vector2(-2, 6), "gb": Vector2(160, -236), "gf": Vector2(58, -196), "ff": Vector2(66, 0), "fb": Vector2(-58, 0)},
	"hook": {"hip": Vector2(24, 10), "lean": 0.32, "head": Vector2(-6, 6), "gf": Vector2(140, -246), "gb": Vector2(56, -220), "ff": Vector2(66, 0), "fb": Vector2(-56, 0)},
	"uppercut": {"hip": Vector2(26, -2), "lean": 0.06, "gf": Vector2(118, -262), "gb": Vector2(46, -216), "ff": Vector2(62, 0), "fb": Vector2(-50, 0)},
	"body": {"hip": Vector2(22, 32), "lean": 0.52, "head": Vector2(-4, 6), "gf": Vector2(152, -168), "gb": Vector2(72, -190), "ff": Vector2(72, 0), "fb": Vector2(-58, 0)},
	"hit": {"hip": Vector2(-16, 6), "lean": -0.27, "head": Vector2(-10, 2), "gf": Vector2(44, -160), "gb": Vector2(6, -146), "ff": Vector2(46, 0), "fb": Vector2(-62, 0)},
	"hit_body": {"hip": Vector2(-18, 14), "lean": 0.5, "head": Vector2(6, 10), "gf": Vector2(58, -160), "gb": Vector2(44, -152), "fb": Vector2(-60, 0)},
	"block": {"hip": Vector2(-8, 12), "lean": 0.18, "head": Vector2(-6, 8), "gf": Vector2(52, -238), "gb": Vector2(40, -240), "fb": Vector2(-52, 0)},
	"slip": {"hip": Vector2(-6, 26), "lean": 0.42, "head": Vector2(-8, 8), "gf": Vector2(66, -188), "gb": Vector2(48, -196), "ff": Vector2(50, 0), "fb": Vector2(-50, 0)},
	"down": {"hip": Vector2(0, 0), "lean": -0.08, "head": Vector2(-6, 2), "gf": Vector2(66, -170), "gb": Vector2(-26, -152), "ff": Vector2(38, -4), "fb": Vector2(-2, 0), "rot": -1.5, "drop": -46.0},
	"kneel": {"hip": Vector2(-6, 62), "lean": 0.42, "head": Vector2(4, 6), "gf": Vector2(72, -84), "gb": Vector2(30, -120), "ff": Vector2(48, 0), "fb": Vector2(-78, 0)},
	"win": {"hip": Vector2(0, 0), "lean": -0.06, "head": Vector2(2, -4), "gf": Vector2(78, -312), "gb": Vector2(-70, -312), "ff": Vector2(40, 0), "fb": Vector2(-40, 0)},
	"flag": {"hip": Vector2(0, 0), "lean": -0.03, "head": Vector2(2, -2), "gf": Vector2(96, -262), "gb": Vector2(-84, -286), "ff": Vector2(40, 0), "fb": Vector2(-40, 0)},
	"lift": {"hip": Vector2(0, 0), "lean": -0.03, "head": Vector2(2, -2), "gf": Vector2(80, -345), "gb": Vector2(-84, -345), "ff": Vector2(44, 0), "fb": Vector2(-44, 0)},
	"tired": {"hip": Vector2(-4, 12), "lean": 0.34, "head": Vector2(6, 10), "gf": Vector2(54, -146), "gb": Vector2(34, -144)},
	"stand": {"hip": Vector2(0, 0), "lean": 0.0, "gf": Vector2(38, -136), "gb": Vector2(-36, -138), "ff": Vector2(28, 0), "fb": Vector2(-28, 0)},
}
## Carrure de l'affiche.
const BODY: Dictionary = {"bulk": 1.12, "leg_bulk": 1.08, "chest": 1.12, "head": 1.06, "glove": 1.0, "boot": 1.0}
## Détails trop petits pour être modelés : simples aplats.
const FLAT: Array[String] = ["mark", "shine", "lace", "stripe", "face", "sore", "guise", "kit", "patch"]
## Ce qu'une tenue de ville cache.
const BARE: Array[String] = ["mark", "stripe", "shine", "belt", "patch"]
## Tout ce qui se repeint pour garder un visage lisible devant un éclat.
const HEAD: Array[String] = ["head", "face", "bruise", "bump", "sore", "drip", "beard", "hair", "shine", "band", "guise"]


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


## Dessine le boxeur. Renvoie les points utiles aux accessoires, en repère écran.
static func draw(ci: CanvasItem, at: Vector2, size: float, facing: float, p: Dictionary, look: Dictionary,
		colors: Poster, gloves: bool = true) -> Dictionary:
	var f: Dictionary = build(at, size, facing, p, look, gloves)
	paint(ci, f, colors)
	return f.points


## Peint un boxeur construit, ou seulement certaines de ses parties.
static func paint(ci: CanvasItem, f: Dictionary, colors: Poster, only: Array = []) -> void:
	var k: float = f.size * 0.7
	var outfit: Dictionary = f.look.get("outfit", {})
	for part: Dictionary in f.parts:
		if not only.is_empty() and not part.id in only:
			continue
		if not outfit.is_empty() and part.id in BARE:
			continue
		var color: Color = _cloth(part.id, outfit, colors, _ink(part.mat, f.look, colors))
		if part.id in FLAT:
			Press.flat(ci, part.poly, color)
			continue
		if part.id == "bruise":
			Press.fill(ci, part.poly, Press.dots(color, 0.5))
			continue
		if part.mat == "blood":
			Press.outline(ci, part.poly, colors.ink, 2.4)
			Press.flat(ci, part.poly, color)
			continue
		Press.form(ci, part.poly, color, colors, k, f.facing)
		if part.mat in ["glove", "shorts"] and part.id != "shorts_b":
			for q: PackedVector2Array in Geometry2D.offset_polygon(part.poly, -4.0 * f.size):
				Press.shade(ci, q, colors.paper if color == colors.main else colors.second if color == colors.paper else colors.paper, Vector2(-3.0 * f.facing, 3.6) * f.size)


## Tenue de ville, par-dessus l'encre habituelle. outfit : `top` et `legs`, noms d'encres de
## Poster ; `jacket`, tricot sous une veste ouverte ; `hat`, chapeau mou ; `old`, cheveux blancs ; `belly`, de 0 à 1.
static func _cloth(id: String, outfit: Dictionary, colors: Poster, usual: Color) -> Color:
	if id in ["torso", "arm_f", "arm_b"] and outfit.has("top"):
		return colors.get(outfit.top)
	if id in ["leg_f", "leg_b", "shorts_f", "shorts_b"] and outfit.has("legs"):
		return colors.get(outfit.legs)
	if id in ["hair", "beard"] and outfit.get("old", false):
		return colors.paper
	if id in ["hat", "brim"]:
		return colors.get(outfit.hat)
	if id == "shirt":
		return colors.get(outfit.jacket)
	if id in ["hem", "collar"]:
		return colors.get(outfit.top)
	return usual


## Quelle encre pour quelle matière. L'adversaire est imprimé dans la seconde encre, comme
## le reflet (`mirror`) d'un héros couleur papier, qui se perdrait dans la glace.
static func _ink(mat: String, look: Dictionary, colors: Poster) -> Color:
	var foe: bool = int(look.get("skin", 0)) == 1
	var trunk: Color = colors.dye("colors", int(look.get("color", 0)))
	if foe:
		trunk = colors.main if int(look.get("color", 0)) == 0 else colors.paper
	match mat:
		"paper", "main", "second":
			return colors.get(mat)
		"skin":
			if look.has("hide"):
				return Color(Poster.inks.get(look.hide, look.hide))
			var tone: int = int(look.get("tone", 0))
			return colors.second if foe or (tone == 0 and look.has("mirror")) else colors.dye("skins", tone)
		"hair":
			return colors.dye("tints", int(look.get("tint", 0)))
		"brow":
			# Un sourcil trop proche de la peau disparaîtrait.
			var hair: Color = _ink("hair", look, colors)
			return hair if absf(hair.get_luminance() - _ink("skin", look, colors).get_luminance()) > 0.2 else colors.ink
		"glove", "shorts":
			return trunk
		"trim":
			return colors.paper if trunk != colors.paper else colors.main
		"wrap", "sole":
			return colors.paper
		"band":
			return colors.paper if _ink("hair", look, colors) == colors.main else colors.main
		"blood" when look.get("guise", "") == "robot":
			# Un robot saigne de l'huile.
			return colors.ink
		"dye", "blood":
			return colors.main
		"gold":
			return colors.second
		"shine":
			return colors.second if _ink("hair", look, colors).get_luminance() < 0.3 else colors.paper
	return colors.ink


## Membre galbé : profil [position, épaisseur côté gauche, épaisseur côté droit].
static func limb(a: Vector2, b: Vector2, profile: Array, k: float) -> PackedVector2Array:
	var d: Vector2 = b - a
	var n: Vector2 = Vector2(-d.y, d.x).normalized() * k
	var pts: PackedVector2Array = []
	for row: Array in profile:
		pts.append(a + d * row[0] + n * row[1])
	for i in range(profile.size() - 1, -1, -1):
		pts.append(a + d * profile[i][0] - n * profile[i][2])
	return Press.smooth(pts, 4)


## Construit les parties, de l'arrière vers l'avant, en repère écran.
static func build(at: Vector2, size: float, facing: float, p: Dictionary, look: Dictionary, gloves: bool = true) -> Dictionary:
	var frame: Transform2D = Transform2D(0.0, Vector2(facing * size, size), 0.0, at + Vector2(0, p.drop * size)) * Transform2D(p.rot, Vector2.ZERO)
	var b: Dictionary = BODY.merged({"gloves": gloves, "look": look}).merged(look.get("build", {}), true)
	var guise: String = look.get("guise", "")
	var parts: Array[Dictionary] = []
	var points: Dictionary = {}
	var add: Callable = func(id: String, poly: PackedVector2Array, mat: String) -> void:
		parts.append({"id": id, "poly": frame * poly, "mat": mat})
	var hip: Vector2 = Vector2(0, -146) + p.hip
	var up: Vector2 = Vector2(sin(p.lean), -cos(p.lean))
	var side: Vector2 = Vector2(-up.y, up.x)
	var w: float = b.chest
	var tr: Callable = func(s: float, u: float) -> Vector2: return hip + side * s * w + up * u
	var sf: Vector2 = tr.call(14, 86)
	var sb: Vector2 = tr.call(-20, 86)
	_arm(add, points, "b", sb, p.gb, b)
	_leg(add, points, "b", hip - side * 11, p.fb, b)
	# Buste.
	var torso: PackedVector2Array = Press.smooth([tr.call(23, -8), tr.call(24, 14), tr.call(23, 34), tr.call(31, 52), tr.call(39, 68), tr.call(36, 84), tr.call(24, 96),
		tr.call(4, 102), tr.call(-20, 101), tr.call(-34, 90), tr.call(-39, 72), tr.call(-33, 46), tr.call(-25, 24), tr.call(-24, -8)])
	var hc: Vector2 = tr.call(10 / w, 130 + (b.head - 1.0) * 24) + p.head
	var neck: PackedVector2Array = limb(tr.call(0, 90), hc + Vector2(-4, 0), [[0.0, 24, 22], [0.35, 16, 14], [0.7, 13, 12], [1.0, 12, 11]], b.bulk)
	var belly: float = look.get("outfit", {}).get("belly", 0.0)
	if belly > 0.0:
		torso = Press.union(torso, Press.ellipse(tr.call(16, 26), 34 * belly, 38))
	add.call("torso", Press.union(torso, neck), "skin")
	var jacket: bool = look.get("outfit", {}).has("jacket")
	if jacket:
		add.call("shirt", Press.smooth([tr.call(18, 90), tr.call(33, 80), tr.call(37, 66), tr.call(31, 52), tr.call(18 + 30 * belly, 36), tr.call(18 + 32 * belly, 16),
			tr.call(24, -6), tr.call(16, 14), tr.call(20, 50)]), "wrap")
	# Modelé : pectoral, sternum, abdominaux.
	add.call("mark", Press.smooth([tr.call(36, 64), tr.call(25, 57), tr.call(8, 58), tr.call(-3, 66), tr.call(8, 61.5), tr.call(25, 61)]), "mark")
	for k in 3:
		var u: float = 46 - k * 13
		add.call("mark", Press.smooth([tr.call(21, u + 1), tr.call(14, u - 2), tr.call(5, u), tr.call(14, u + 1)], 3), "mark")
	add.call("mark", Press.smooth([tr.call(3, 54), tr.call(1.5, 34), tr.call(3, 14), tr.call(4.5, 34)], 3), "mark")
	Guise.chest(guise, add, tr)
	_body_wounds(add, tr, look.get("wounds", {}).get("body", 0.0))
	_head(add, points, hc, p.lean * 0.45, b)
	_leg(add, points, "f", hip + side * 10, p.ff, b)
	# Taille du short, élastique.
	var waist: PackedVector2Array = Press.smooth([tr.call(-26, 15), tr.call(-29, -4), tr.call(-28, -26), tr.call(0, -40), tr.call(28, -26), tr.call(29, -4), tr.call(26, 15)], 3)
	var last: Dictionary = parts.filter(func(q: Dictionary) -> bool: return q.id == "shorts_f")[0]
	last.poly = Press.union(last.poly, frame * waist)
	if int(look.get("shorts", 0)) == 2:
		add.call("belt", Press.smooth([tr.call(-28, -2), tr.call(-27.5, 8), tr.call(-26, 19), tr.call(0, 16.5), tr.call(24, 19), tr.call(26, 8), tr.call(27, -2), tr.call(0, -5)], 3), "trim")
	else:
		add.call("belt", Press.smooth([tr.call(-28, 5), tr.call(-27.5, 11), tr.call(-26, 17), tr.call(0, 14.5), tr.call(24, 17), tr.call(26, 11), tr.call(26.5, 5), tr.call(0, 2.5)], 3), "trim")
	Guise.skirt(guise, add, hip)
	if look.has("sponsor"):
		_patch(add, hip + side * 10, points.knee_f, look.sponsor)
	if jacket:
		# Le bas de la veste passe par-dessus la ceinture, le col par-dessus la nuque.
		add.call("hem", Press.smooth([tr.call(-31, 24), tr.call(-33, -14), tr.call(-6, -22), tr.call(19, -14), tr.call(17, 22), tr.call(-6, 28)], 3), "wrap")
		add.call("collar", Press.smooth([tr.call(-22, 98), tr.call(-14, 112), tr.call(8, 104), tr.call(27, 88), tr.call(27, 66), tr.call(14, 80), tr.call(-4, 92)], 3), "wrap")
	_arm(add, points, "f", sf, p.gf, b)
	var chest: Vector2 = tr.call(8, 74)
	for key: String in points:
		points[key] = frame * points[key]
	points["front"] = points.hand_f
	points["back"] = points.hand_b
	points["chest"] = frame * chest
	points["waist"] = frame * tr.call(1, 8)
	return {"parts": parts, "points": points, "look": look, "size": size, "facing": facing}


static func _arm(add: Callable, points: Dictionary, k: String, s: Vector2, hand: Vector2, b: Dictionary) -> void:
	var j: Array[Vector2] = _bend(s, hand, 54, 52, -1.0 if k == "b" and hand.y < s.y and hand.x < s.x else 1.0)
	var m: float = b.bulk
	var upper: PackedVector2Array = limb(s, j[0], [[-0.12, 13, 13], [0.1, 20, 18], [0.45, 17, 20], [0.8, 13, 14], [1.08, 9, 10]], m)
	var fore: PackedVector2Array = limb(j[0], j[1], [[-0.14, 9, 9], [0.18, 16, 15], [0.45, 15, 13], [0.8, 10, 10], [1.05, 9, 9]], m)
	var delt: PackedVector2Array = Press.ellipse(s + (j[0] - s) * 0.08, 22 * m, 20 * m)
	add.call("arm_" + k, Press.union(Press.union(upper, delt), fore), "skin")
	if k == "f":
		_arm_wounds(add, s, j[0], b.look.get("wounds", {}))
	var d: Vector2 = (j[1] - j[0]).normalized()
	var n: Vector2 = Vector2(d.y, -d.x)
	# Pouce toujours du côté de la tête.
	if n.y > 0.35:
		n = -n
	var z: float = b.glove
	var at: Callable = func(x: float, y: float) -> Vector2: return j[1] + (d * x + n * y) * z
	if b.gloves:
		add.call("cuff_" + k, Press.smooth([at.call(-15, -12), at.call(-15, 12), at.call(-4, 13.5), at.call(5, 12), at.call(5, -12), at.call(-4, -13.5)], 3), "trim")
		add.call("glove_" + k, Press.smooth([at.call(1, -12), at.call(9, -18), at.call(25, -20), at.call(39, -14), at.call(43, 0), at.call(38, 13), at.call(24, 18), at.call(9, 15), at.call(1, 12)]), "glove")
		add.call("thumb_" + k, Press.smooth([at.call(4, 10), at.call(7, 19), at.call(19, 22), at.call(29, 17), at.call(27, 10), at.call(15, 9)]), "glove")
		points["hand_" + k] = at.call(38, 0)
	else:
		add.call("wrap_" + k, Press.smooth([at.call(-16, -10), at.call(-16, 10), at.call(3, 11), at.call(3, -11)], 3), "wrap")
		add.call("fist_" + k, Press.smooth([at.call(1, -11), at.call(14, -14), at.call(23, -9), at.call(24, 7), at.call(15, 13), at.call(1, 11)]), "skin")
		points["hand_" + k] = at.call(14, 0)
	points["elbow_" + k] = j[0]
	points["shoulder_" + k] = s


static func _leg(add: Callable, points: Dictionary, k: String, h: Vector2, foot: Vector2, b: Dictionary) -> void:
	var ankle: Vector2 = foot + Vector2(-4, -16)
	var j: Array[Vector2] = _bend(h, ankle, 74, 72, -1.0)
	var m: float = b.leg_bulk
	var thigh: PackedVector2Array = limb(h, j[0], [[-0.08, 20, 20], [0.2, 25, 26], [0.6, 19, 23], [0.92, 14, 16], [1.08, 11, 12]], m)
	var shin: PackedVector2Array = limb(j[0], j[1], [[-0.1, 11, 13], [0.25, 20, 14], [0.5, 17, 12], [0.8, 10, 9], [1.05, 8, 8]], m)
	add.call("leg_" + k, Press.union(thigh, shin), "skin")
	var z: float = b.boot
	var a: Vector2 = foot
	var at: Callable = func(x: float, y: float) -> Vector2: return a + Vector2(-4, 0) + Vector2(x, y) * z
	add.call("boot_" + k, Press.smooth([at.call(-12, -48), at.call(0, -45), at.call(12, -48), at.call(12, -28), at.call(20, -17), at.call(34, -12), at.call(38, -2), at.call(30, 0), at.call(-10, 0), at.call(-16, -4), at.call(-14, -22)], 4), "boot")
	add.call("sole_" + k, PackedVector2Array([at.call(-16, -4), at.call(38, -4), at.call(37, 1), at.call(-15, 1)]), "sole")
	for i in 3:
		add.call("lace", PackedVector2Array([at.call(3, -41 + i * 8), at.call(13, -43 + i * 8), at.call(13, -40 + i * 8), at.call(3, -38 + i * 8)]), "sole")
	points["knee_" + k] = j[0]
	points["foot_" + k] = foot
	var d: Vector2 = (j[0] - h).normalized()
	var n: Vector2 = Vector2(-d.y, d.x)
	var r: float = maxf(m, 1.0)
	var hem: Vector2 = h + d * 60
	var cloth: PackedVector2Array = Press.smooth([h + n * 25 * r - d * 12, h + n * 28 * r + d * 20, hem + n * 28 * r, hem + d * 3, hem - n * 28 * r, h - n * 28 * r + d * 20, h - n * 24 * r - d * 12], 4)
	if b.look.get("outfit", {}).has("legs"):
		# Un vrai pantalon, d'une pièce, qui tombe sur la chaussure.
		cloth = Press.union(Press.union(cloth, limb(h, j[0], [[0.0, 24, 24], [0.5, 26, 26], [1.1, 21, 21]], r)),
			limb(j[0], j[1], [[-0.12, 21, 21], [0.4, 21, 20], [0.9, 18, 18], [1.02, 18, 18]], r))
	add.call("shorts_" + k, cloth, "shorts")
	var style: int = int(b.look.get("shorts", 0))
	for x: float in ([0.0] if style == 1 and k == "f" else ([-14.0, 2.0, 18.0] if style == 3 else [])):
		var w: float = 6.0 if style == 1 else 3.4
		add.call("stripe", PackedVector2Array([h + n * (x * 0.8 + w) - d * 4, hem + n * (x + w * 1.3) + d, hem + n * (x - w * 1.3) + d, h + n * (x * 0.8 - w) - d * 4]), "trim")


## Écusson du sponsor, cousu sur la jambe avant du short et penché comme elle.
static func _patch(add: Callable, h: Vector2, knee: Vector2, sponsor: String) -> void:
	var f: Transform2D = Transform2D((knee - h).angle() - PI / 2, h + (knee - h).normalized() * 34)
	add.call("patch", f * Press.ellipse(Vector2.ZERO, 20.5, 20.5), "mark")
	add.call("patch", f * Press.ellipse(Vector2.ZERO, 18, 18), "wrap")
	for shape: Array in SponsorArt.shapes(sponsor):
		add.call("patch", f * Transform2D(0.0, Vector2.ONE * 0.32, 0.0, Vector2.ZERO) * PackedVector2Array(shape[0]), {"ink": "mark", "paper": "wrap", "main": "dye", "second": "gold"}[shape[1]])


static func _head(add: Callable, points: Dictionary, c: Vector2, tilt: float, b: Dictionary) -> void:
	var up: Vector2 = Vector2(sin(tilt), -cos(tilt))
	var sd: Vector2 = Vector2(-up.y, up.x)
	var z: float = b.head
	var sh: Callable = func(list: Array, steps: int = 4) -> PackedVector2Array:
		var pts: PackedVector2Array = []
		for i in range(0, list.size(), 2):
			pts.append(c + (sd * list[i] + up * list[i + 1]) * z)
		return Press.smooth(pts, steps)
	points["head"] = c
	points["face"] = c + (sd * 24 - up * 4) * z
	var hair: int = int(b.look.get("hair", 0))
	if hair == 2:
		add.call("hair", sh.call([-20, -14, -38, -4, -44, 16, -36, 38, -14, 50, 12, 48, 30, 36, 30, 18, 10, 6]), "hair")
	elif hair == 4:
		add.call("hair", sh.call([-14, 22, -26, 24, -44, 14, -54, -6, -56, -30, -44, -16, -34, -2, -20, 6]), "hair")
	var guise: String = b.look.get("guise", "")
	if Guise.head(guise, add, sh):
		_face_wounds(add, sh, b.look.get("wounds", {}).get("face", 0.0))
		return
	# Profil : front, arcade, nez, menton volontaire.
	add.call("head", sh.call([-14, -20, -23, -6, -25, 9, -18, 22, -5, 28, 9, 27, 18, 20, 21, 12, 23, 8, 21, 4, 26, -3, 29, -7, 22, -10, 24, -14, 21, -17, 23, -23, 19, -30, 9, -31, -2, -25]), "skin")
	add.call("face", sh.call([12, 9, 23, 10, 24, 6, 15, 5], 2), "brow")
	add.call("face", sh.call([14, 4.5, 21, 5, 20, 1.5, 16, 1], 2), "mark")
	add.call("face", sh.call([15, -15, 23, -13.5, 22, -16, 16, -17], 2), "mark")
	add.call("face", sh.call([5, 0, 8, -10, 2, -24, 12, -29, 4, -29, -3, -23, 3, -10], 3), "mark")
	var hurt: float = b.look.get("wounds", {}).get("face", 0.0)
	_face_wounds(add, sh, hurt)
	match int(b.look.get("face", 0)):
		1:
			add.call("beard", sh.call([12, -10, 24, -8, 31, -14, 34, -11, 31, -19, 22, -17, 12, -20, 7, -15], 3), "hair")
		2:
			add.call("beard", sh.call([-9, 2, -1, -4, 4, -14, 13, -17, 23, -16, 27, -26, 21, -37, 8, -38, -6, -28, -13, -14], 3), "hair")
		3:
			add.call("beard", sh.call([14, -21, 24, -20, 27, -32, 19, -41, 11, -31], 3), "hair")
	match hair:
		0:
			add.call("face", sh.call([-9, 5, -2, 6, -1, -2, -5, -9, -10, -4], 3), "mark")
			add.call("face", sh.call([-7, 3, -3.5, 4, -3, -1, -5.5, -5, -8, -2], 3), "skin")
		1:
			add.call("hair", sh.call([-9, 2, -17, -10, -25, -8, -29, 8, -25, 26, -10, 37, 10, 43, 28, 42, 35, 33, 30, 24, 18, 21, 6, 20, -2, 14, -5, 5]), "hair")
			add.call("shine", sh.call([-16, 25, -2, 34, 16, 37, 27, 35, 14, 33, 0, 28]), "shine")
		2:
			add.call("hair", sh.call([-8, -2, -20, -8, -30, 6, -28, 24, -14, 35, 8, 36, 22, 28, 20, 20, 6, 18, -3, 10], 3), "hair")
		3:
			add.call("hair", sh.call([-20, 6, -32, 22, -28, 28, -24, 40, -16, 40, -8, 51, 0, 46, 12, 50, 16, 40, 27, 38, 19, 24, 6, 27, -10, 23], 2), "hair" if b.look.has("tint") else "dye")
		4:
			add.call("hair", sh.call([-8, 0, -18, -6, -28, 8, -23, 25, -6, 32, 12, 31, 21, 22, 8, 19, -2, 12], 3), "hair")
		5:
			add.call("hair", sh.call([-8, -4, -19, -12, -28, 6, -23, 25, -6, 33, 12, 32, 22, 21, 8, 17, -3, 10], 3), "hair")
			add.call("band", sh.call([-28, 6, -26, 14, -4, 21, 21, 20, 22, 13, -2, 13], 2), "band")
			add.call("band", sh.call([-26, 10, -42, 4, -48, -8, -36, -4, -25, 4], 2), "band")
	Guise.hat(guise, add, sh)
	if b.look.get("outfit", {}).has("hat"):
		# Chapeau mou à ruban, un peu de travers, et un sparadrap sur le nez.
		add.call("hat", sh.call([-28, 14, -30, 36, -20, 51, -6, 47, 6, 53, 19, 47, 26, 20, 0, 14]), "hat")
		add.call("ribbon", sh.call([-30, 15, -30, 26, -2, 29, 25, 31, 27, 21, 0, 18], 3), "dye")
		add.call("brim", sh.call([-42, 10, -36, 18, -4, 21, 26, 25, 44, 22, 50, 14, 28, 15, 0, 12, -26, 5], 3), "hat")
		add.call("plaster", sh.call([19, 5, 25, 2, 27, -4, 21, -2], 2), "wrap")


## Blessures du visage, de 0 (frais) à 1 (à terre). Chacune s'ajoute aux précédentes.
static func _face_wounds(add: Callable, sh: Callable, hurt: float) -> void:
	if hurt > 0.12:
		add.call("bruise", sh.call([2, -4, 9, -2, 14, -6, 13, -13, 6, -15, 0, -10]), "blood")
	if hurt > 0.28:
		add.call("bruise", sh.call([8, 4, 14, 1, 21, 0, 23, -3, 16, -7, 9, -4]), "mark")
	if hurt > 0.42:
		# La bosse, juste sous les cheveux.
		add.call("bump", sh.call([15, 21, 20, 24, 28, 23, 31, 17, 28, 11, 21, 9, 17, 14]), "skin")
		add.call("bruise", sh.call([20, 20, 26, 21, 28, 17, 26, 13, 21, 14]), "blood")
	if hurt > 0.64:
		# Œil fermé, tout gonflé.
		add.call("bump", sh.call([11, 5, 17, 8, 25, 7, 28, 2, 24, -3, 16, -4, 11, 0]), "skin")
		add.call("bruise", sh.call([12, 4, 17, 7, 24, 6, 26, 2, 23, -2, 16, -3]), "blood")
		add.call("sore", sh.call([13, 2.5, 20, 1, 27, 3, 20, 3.5], 3), "mark")
	if hurt > 0.2:
		# Le nez coule, de plus en plus bas.
		var low: float = lerpf(-14, -27, clampf((hurt - 0.2) / 0.5, 0.0, 1.0))
		add.call("drip", sh.call([22.5, -9, 26, -9.5, 26, -13, 25, low, 23.5, low - 3, 22, low, 22, -13], 3), "blood")
	if hurt > 0.52:
		# Arcade ouverte : le filet contourne l'œil.
		add.call("drip", sh.call([9, 11, 15, 10, 21, 12, 15, 7.5, 11, 6, 10, -2, 10.5, -13, 9, -16, 7.5, -13, 7.5, -2, 7.5, 7], 3), "blood")
	if hurt > 0.78:
		add.call("drip", sh.call([14, -15, 22, -14.5, 21, -18, 18, -19, 18, -29, 16.5, -32, 15, -29, 15.5, -19], 3), "blood")


## Bleus aux côtes et au bras, puis sang tombé du visage sur l'épaule.
static func _body_wounds(add: Callable, tr: Callable, body: float) -> void:
	if body > 0.15:
		add.call("bruise", Press.ellipse(tr.call(-13, 42), 10, 14, 0.2), "blood")
		add.call("bruise", Press.ellipse(tr.call(22, 40), 11, 10), "blood")
	if body > 0.55:
		add.call("bruise", Press.ellipse(tr.call(-12, 40), 5, 8, 0.2), "mark")
		add.call("bruise", Press.ellipse(tr.call(24, 58), 11, 8), "blood")


static func _arm_wounds(add: Callable, s: Vector2, elbow: Vector2, wounds: Dictionary) -> void:
	if wounds.get("body", 0.0) > 0.35:
		add.call("bruise", Press.ellipse(s.lerp(elbow, 0.62), 9, 11, 0.4), "blood")
	if wounds.get("face", 0.0) > 0.7:
		for q: Array in [[8, -8, 2.6, 13], [1, -13, 2.0, 8], [13, 3, 2.0, 9]]:
			var c: Vector2 = s + Vector2(q[0], q[1])
			add.call("drip", Press.smooth([c + Vector2(-q[2], 0), c + Vector2(0, -3), c + Vector2(q[2], 0), c + Vector2(q[2] * 0.8, q[3]), c + Vector2(0, q[3] + 3), c + Vector2(-q[2] * 0.8, q[3])], 3), "blood")


## Cinématique inverse à deux os. Renvoie l'articulation et l'extrémité atteinte.
static func _bend(from: Vector2, to: Vector2, a: float, b: float, way: float) -> Array[Vector2]:
	var gap: Vector2 = to - from
	var d: float = clampf(gap.length(), absf(a - b) + 1.0, a + b - 0.5)
	var dir: Vector2 = gap.normalized() if gap.length() > 0.01 else Vector2.DOWN
	var along: float = (a * a - b * b + d * d) / (2.0 * d)
	var out: float = sqrt(maxf(0.0, a * a - along * along))
	return [from + dir * along + Vector2(-dir.y, dir.x) * out * way, from + dir * d]
