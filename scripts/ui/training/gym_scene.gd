class_name GymScene
extends RoomScene
## La vieille salle, au retour d'un combat : le boxeur souffle, l'entraîneur commente.
## Elle s'arrange d'une génération à l'autre : photos des anciens, ceintures en vitrine,
## mobilier. La fuite reste, mais tombe dans de plus en plus beau.

const HERO_X: float = 0.41
const PIPE_X: float = 0.94
const PHOTOS: int = 5


func backdrop(_tier: int) -> void:
	var age: int = v.kin.size()
	bricks()
	if age == 0:
		# La vitrine monte jusque sous l'annonce : l'affiche, plus haute, lui laisse la place.
		var cased: bool = not v.belts.is_empty()
		wanted(28 if cased else 182, g - 396)
		placard(190 if cased else 28, g - (446 if cased else 408), "ROCCO", 0.03)
		# Un clou, en attendant la première photo.
		Press.flat(bg, Press.ellipse(Vector2(size.x * 0.5, g - 350), 5, 5), colors.ink)
	else:
		hang(self, Vector2(30, g - 398), Vector2(62, 74), 71, PHOTOS)
	pipe(size.x * PIPE_X)
	ground()
	if age >= 3:
		var rug: Vector2 = Vector2(size.x * 0.6, g + 24)
		Press.fill(bg, Press.ellipse(rug, 250, 22, 0, 40), colors.main)
		Press.outline(bg, Press.ellipse(rug, 250, 22, 0, 40), colors.ink, 4)
		Press.outline(bg, Press.ellipse(rug, 226, 17, 0, 40), colors.paper, 3)
	if age == 0 and v.belts.is_empty():
		_boxes()
	else:
		_cabinet()


## Les cartons de Rocco : rien n'a jamais été rangé.
func _boxes() -> void:
	Press.shadow(bg, Vector2(82, g + 16), 92, colors)
	for b: Array in [[20, 62, 116, 74], [38, 116, 84, 54]]:
		deco(Press.box(b[0], g + 14 - b[1] - (12 if b[1] < 100 else 14), b[2], b[3]), colors.second, 0.6)
		bg.draw_rect(Rect2(b[0] + b[2] * 0.42, g + 14 - b[1] - 12, b[2] * 0.16, b[3]), colors.paper)
	words(bg, Vector2(78, g - 26), Lang.t("Divers"), 26, colors.ink, 100)


## La vitrine : une étagère par ceinture, vide tant qu'elle n'est pas gagnée.
func _cabinet() -> void:
	var x: float = 22.0
	var wide: float = 158.0
	var top: float = g - 282
	Press.shadow(bg, Vector2(x + wide * 0.5, g + 16), wide * 0.62, colors)
	deco(Press.box(x, top, wide, g + 14 - top), colors.ink, 0.8)
	bg.draw_rect(Rect2(x + 10, top + 10, wide - 20, g - 12 - top), colors.paper)
	Press.fill(bg, [Vector2(x + 10, top + 90), Vector2(x + 90, top + 10), Vector2(x + 128, top + 10), Vector2(x + 10, top + 128)], Press.dots(colors.second, 0.35))
	var scopes: Array[String] = ["world", "continent", "nation"]
	for i in 3:
		var c: Vector2 = Vector2(x + wide * 0.5, top + 58 + i * 92)
		bg.draw_rect(Rect2(x + 6, c.y + 32, wide - 12, 9), colors.ink)
		var won: int = int(v.belts.get(scopes[i], 0))
		if won == 0:
			Press.fill(bg, Press.box(c.x - 52, c.y - 6, 104, 15), Press.dots(colors.ink, 0.2))
			Press.fill(bg, Press.ellipse(c, 18, 18), Press.dots(colors.ink, 0.2))
			continue
		BeltArt.paint(bg, scopes[i], Transform2D(0.0, Vector2.ONE * 0.44, 0.0, c), colors)
		if won > 1:
			Press.flat(bg, Press.ellipse(c + Vector2(50, 20), 19, 14), colors.main)
			words(bg, c + Vector2(50, 20), "×%d" % won, 20, colors.paper, 32)


# --- Acteurs -----------------------------------------------------------------

func actors(_tier: int) -> void:
	_glow()
	_leak()
	var age: int = v.kin.size()
	var seat: Vector2 = Vector2(size.x * HERO_X, g + 18)
	if age >= 4:
		_armchair(seat)
	else:
		chair(seat)
	_hero(seat)
	var turtle: Vector2 = Vector2(size.x * 0.625, g + 22)
	if age >= 1:
		form(Press.smooth([turtle + Vector2(-54, 4), turtle + Vector2(-50, -13), turtle + Vector2(50, -13), turtle + Vector2(54, 4)], 3), colors.paper, 0.4)
		turtle.y -= 12
	gisele(turtle, 0.62)
	if age >= 5:
		var c: Vector2 = turtle + Vector2(-43, -32)
		form([c + Vector2(-11, 0), c + Vector2(-14, -17), c + Vector2(-5, -9), c + Vector2(0, -20), c + Vector2(5, -9), c + Vector2(14, -17), c + Vector2(11, 0)], colors.second, 0.3)
	_lamp(age)


func _glow() -> void:
	var x: float = size.x * 0.61
	var top: float = g - 372
	Press.fill(fg, [Vector2(x - 20, top), Vector2(x + 20, top), Vector2(x + 260, g - 8), Vector2(x - 260, g - 8)], colors.second)
	Press.fill(fg, [Vector2(x - 14, top), Vector2(x + 14, top), Vector2(x + 160, g - 8), Vector2(x - 160, g - 8)], Press.dots(colors.paper, 0.5))


## Ampoule nue, puis abat-jour, puis lustre.
func _lamp(age: int) -> void:
	var at: Vector2 = Vector2(size.x * 0.61 + sin(clock * 0.9) * 3.0, g - 372)
	line([Vector2(size.x * 0.61, -10), at + Vector2(0, -20)], colors.ink, 5)
	form(Press.ellipse(at, 17, 19), colors.paper, 0.4)
	if age >= 5:
		line([at + Vector2(-54, -4), at + Vector2(-34, 14), at + Vector2(34, 14), at + Vector2(54, -4)], colors.ink, 13)
		line([at + Vector2(-54, -4), at + Vector2(-34, 14), at + Vector2(34, 14), at + Vector2(54, -4)], colors.second, 6)
		for x: float in [-54.0, 54.0]:
			form(Press.ellipse(at + Vector2(x, -16), 9, 14), colors.paper, 0.3)
		for i in 5:
			form(Press.ellipse(at + Vector2(-32 + i * 16, 28 + (5 if i == 2 else 0)), 5, 9), colors.paper, 0.25)
	elif age >= 2:
		form(Press.smooth([at + Vector2(-14, -32), at + Vector2(14, -32), at + Vector2(50, 4), at + Vector2(0, 9), at + Vector2(-50, 4)], 3), colors.main, 0.5)
	else:
		form(Press.box(at.x - 9, at.y - 34, 18, 17), colors.ink, 0.4)


## La goutte tombe dans le seau, puis dans l'aquarium, puis dans une coupe.
func _leak() -> void:
	var x: float = size.x * PIPE_X
	var age: int = v.kin.size()
	drip(x)
	if age < 2:
		bucket(x)
	elif age < 4:
		form(Press.box(x - 44, g - 74, 88, 88), colors.paper, 0.6)
		fg.draw_rect(Rect2(x - 37, g - 50, 74, 57), colors.second)
		var swim: float = sin(clock * 0.8)
		var fish: Transform2D = Transform2D(0.0, Vector2(signf(cos(clock * 0.8)), 1.0), 0.0, Vector2(x + swim * 16, g - 22 + sin(clock * 2.3) * 5))
		form(fish * Press.smooth([Vector2(15, 0), Vector2(3, -9), Vector2(-9, 0), Vector2(-20, -9), Vector2(-20, 9), Vector2(-9, 0), Vector2(3, 9)], 3), colors.main, 0.25)
	else:
		PropArt.paint(fg, "coupe", Transform2D(0.0, Vector2.ONE * 1.1, 0.0, Vector2(x, g - 36)), colors)


func _armchair(at: Vector2) -> void:
	shadow(at, 96)
	form(Press.smooth([at + Vector2(-86, -10), at + Vector2(-92, -170), at + Vector2(-70, -206), at + Vector2(-34, -200), at + Vector2(-24, -90), at + Vector2(-20, -10)], 4), colors.main, 0.8)
	form(Press.box(at.x - 60, at.y - 96, 124, 34), colors.second, 0.6)
	form(Press.box(at.x - 80, at.y - 66, 152, 56), colors.main, 0.8)
	for x: float in [-66.0, 50.0]:
		form(Press.box(at.x + x, at.y - 12, 12, 14), colors.ink, 0.3)


## Assis, une poche de glace sur la tête, avec les marques du combat.
func _hero(seat: Vector2) -> void:
	var breath: float = sin(clock * 3.2)
	var p: Dictionary = pose({"hip": Vector2(-4, 56 + breath), "lean": 0.1 + breath * 0.02, "head": Vector2(4, 8), "ff": Vector2(66, 0), "fb": Vector2(42, 0),
		"gf": Vector2(56, -98 + breath), "gb": Vector2(18, -236 + breath)})
	var f: Dictionary = person(seat + Vector2(-6, 2), p, SCALE, 1.0, look.merged({"wounds": v.wounds}))
	var ice: Vector2 = f.points.head + Vector2(-14, -40)
	form(Press.smooth([ice + Vector2(-26, 8), ice + Vector2(-20, -12), ice + Vector2(0, -20), ice + Vector2(22, -13), ice + Vector2(27, 7), ice + Vector2(0, 13)], 4), colors.paper, 0.4)
	form(Press.box(ice.x - 7, ice.y - 30, 14, 13), colors.main, 0.3)


# --- Les photos --------------------------------------------------------------

## Les derniers anciens, chacun dans son cadre un peu de travers. Sert aussi au club.
static func hang(scene: TrainingScene, from: Vector2, frame: Vector2, step: float, most: int) -> void:
	var kin: Array = scene.v.kin
	var shown: Array = kin.slice(maxi(0, kin.size() - most))
	for i in shown.size():
		_photo(scene, Rect2(from + Vector2(i * step, (i % 2) * 7), frame), shown[i])


## Un portrait coupé aux bords du cadre.
static func _photo(scene: TrainingScene, frame: Rect2, who: Dictionary) -> void:
	var colors: Poster = scene.colors
	var bg: CanvasItem = scene.bg
	bg.draw_line(frame.position + Vector2(frame.size.x * 0.5, -14), frame.position + Vector2(8, 0), colors.ink, 2.5, true)
	bg.draw_line(frame.position + Vector2(frame.size.x * 0.5, -14), frame.position + Vector2(frame.size.x - 8, 0), colors.ink, 2.5, true)
	bg.draw_rect(frame, colors.second)
	var inside: PackedVector2Array = Press.box(frame.position.x, frame.position.y, frame.size.x, frame.size.y)
	var s: float = frame.size.y / 124.0
	var f: Dictionary = Figure.build(frame.get_center() + Vector2(-28 * s, 276 * s), s, 1.0, scene.pose({"gf": Vector2(70, -150), "gb": Vector2(30, -140)}, ""), who, false)
	var kept: Array[Dictionary] = []
	for part: Dictionary in f.parts:
		for poly: PackedVector2Array in Geometry2D.intersect_polygons(part.poly, inside):
			kept.append(part.merged({"poly": poly}, true))
	f.parts = kept
	Figure.paint(bg, f, colors)
	bg.draw_rect(frame, colors.ink, false, 7)
	bg.draw_rect(frame.grow(2), colors.paper, false, 2)
