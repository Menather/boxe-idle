extends SceneTree
## Dessine l'affiche de chargement et fabrique la page web :
## xvfb-run -a godot --path . --script res://tools/make_splash.gd
## Sorties : assets/splash/boot.png (démarrage du .exe), assets/splash/icon.png et
## web/shell.html (page de l'export web : affiche, police et conseils y sont incrustés).
## À relancer après un changement de data/tips.json, de data/en/tips.json, de web/shell.template.html ou du dessin.

const WEB_SIZE: Vector2i = Vector2i(1600, 900)
const BOOT_SIZE: Vector2i = Vector2i(1280, 720)
const ICON_SIZE: Vector2i = Vector2i(256, 256)
const WEB_QUALITY: float = 0.72


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://assets/splash")
	var art: SplashArt = SplashArt.new()
	var poster: Image = await _print(art, WEB_SIZE, 720.0)
	art.standalone = true
	art.queue_redraw()
	_lighten(await _print(art, BOOT_SIZE, 720.0)).save_png("res://assets/splash/boot.png")
	var icon: SplashArt = SplashArt.new()
	icon.icon = true
	(await _print(icon, ICON_SIZE, 256.0)).save_png("res://assets/splash/icon.png")
	var page: String = FileAccess.get_file_as_string("res://web/shell.template.html")
	page = page.replace("@@POSTER@@", Marshalls.raw_to_base64(poster.save_webp_to_buffer(true, WEB_QUALITY)))
	page = page.replace("@@FONT@@", Marshalls.raw_to_base64(FileAccess.get_file_as_bytes("res://assets/fonts/affiche.ttf")))
	for code in Lang.CODES:
		page = page.replace("@@TIPS_%s@@" % code.to_upper(), JSON.stringify(Data.read("tips", code)))
	for ink: String in Poster.inks:
		page = page.replace("@@%s@@" % ink.to_upper(), "#" + Poster.inks[ink])
	FileAccess.open("res://web/shell.html", FileAccess.WRITE).store_string(page)
	print("Page web : %d Ko" % (page.length() / 1024))
	quit()


## Moins de teintes : le grain du papier pèse sinon trois fois plus lourd en PNG, et le
## moteur glisse cette image jusque dans l'export web.
func _lighten(image: Image) -> Image:
	var bytes: PackedByteArray = image.get_data()
	for i in bytes.size():
		bytes[i] = mini(255, roundi(bytes[i] / 14.0) * 14)
	return Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGB8, bytes)


## Une image à la taille voulue, usure de l'impression comprise. unit : hauteur de référence.
func _print(art: Control, area: Vector2i, unit: float) -> Image:
	var view: SubViewport = SubViewport.new()
	view.size = area
	view.size_2d_override = Vector2i(roundi(area.x * unit / area.y), int(unit))
	view.size_2d_override_stretch = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(art)
	var layer: CanvasLayer = CanvasLayer.new()
	var grain: ColorRect = ColorRect.new()
	grain.size = view.size_2d_override
	var wear: ShaderMaterial = ShaderMaterial.new()
	wear.shader = preload("res://assets/impression.gdshader")
	wear.set_shader_parameter("paper", Color(Poster.inks.paper))
	# Le bandeau des conseils et la barre restent nets.
	wear.set_shader_parameter("picture", Vector4(0, 0, 1, 1 if unit < 700.0 else 0.725))
	grain.material = wear
	layer.add_child(grain)
	view.add_child(layer)
	for i in 4:
		await process_frame
	var image: Image = view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	view.remove_child(art)
	view.queue_free()
	return image


## L'affiche, dans un repère de 1672 × 941.
class SplashArt extends Control:
	const FRAME: Vector2 = Vector2(1672, 941)
	var colors: Poster = Poster.palette()
	## Sans page web autour : le texte du chargement est imprimé sur l'affiche.
	var standalone: bool = false
	var icon: bool = false
	## Le petit coup du gant, dans le repère de l'affiche : zéro partout, sauf dans tools/film_cover.gd.
	var jab: Vector2 = Vector2.ZERO
	var jab_turn: float = 0.0

	func _init() -> void:
		material = Press.material()

	func _draw() -> void:
		if icon:
			_draw_icon()
			return
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 720.0 / FRAME.y)
		draw_rect(Rect2(Vector2.ZERO, FRAME), colors.main)
		Press.rays(self, Vector2(800, 560), 15, Press.dots(colors.second, 0.62), 0.12, 1300.0)
		_landscape()
		_ring()
		_boxer()
		_title()
		_panels()
		_border()

	func _smooth(list: Array, steps: int = 5) -> PackedVector2Array:
		var points: PackedVector2Array = []
		for i in range(0, list.size(), 2):
			points.append(Vector2(list[i], list[i + 1]))
		return Press.smooth(points, steps) if steps > 1 else points

	func _form(poly: PackedVector2Array, color: Color, k: float = 1.3) -> void:
		Press.form(self, poly, color, colors, k)

	# --- Le rêve, à droite : la ville, la route et la ceinture --------------------

	func _landscape() -> void:
		Press.flat(self, Press.union(Press.ellipse(Vector2(1125, 560), 215, 222, 0.0, 60), Press.ellipse(Vector2(1455, 430), 212, 210, 0.0, 60)), colors.second)
		Press.flat(self, Press.box(14, 600, 1650, 100), colors.second)
		var ink: Color = colors.ink
		# x, sommet, largeur ; le pied suit la colline.
		for b: Array in [[900, 583, 40], [943, 548, 52], [1030, 545, 62], [1086, 556, 40], [1112, 553, 24], [1139, 512, 54], [1196, 446, 26], [1222, 488, 32], [1254, 494, 25]]:
			Press.flat(self, Press.box(b[0], b[1], b[2], 110), ink)
			for row in int((590 - b[1]) / 17.0):
				for col in int((b[2] - 8) / 13.0):
					if Press.noise(b[0] + row * 7 + col * 3) > 0.38:
						Press.fill(self, Press.box(b[0] + 7 + col * 13, b[1] + 8 + row * 17, 6, 9), colors.second)
		Press.flat(self, Press.box(1207, 425, 4, 24), ink)
		Press.flat(self, _smooth([994, 560, 997, 516, 1007, 516, 1010, 560], 1), ink)
		Press.flat(self, _smooth([1000, 513, 1003, 500, 1018, 494, 1030, 484, 1046, 486, 1056, 477, 1072, 480, 1074, 492, 1060, 499, 1046, 496, 1034, 505, 1018, 506, 1010, 514], 3), ink)
		var hill: PackedVector2Array = _smooth([890, 604, 1000, 602, 1120, 590, 1230, 556, 1330, 520, 1440, 486, 1530, 468, 1600, 470, 1680, 482, 1690, 600, 1690, 720, 1300, 720, 890, 720])
		Press.flat(self, hill, ink)
		Press.flat(self, _smooth([1130, 700, 1190, 640, 1290, 590, 1400, 556, 1462, 534, 1440, 520, 1412, 508, 1440, 494, 1522, 477, 1528, 482, 1462, 503, 1448, 510, 1484, 520, 1500, 534, 1450, 562, 1360, 600, 1280, 648, 1220, 700], 6), colors.second)
		# Le panneau : la ceinture mondiale, celle du jeu.
		for x: float in [1378.0, 1555.0]:
			Press.flat(self, Press.box(x, 400, 11, 105 if x < 1400 else 75), ink)
		draw_line(Vector2(1512, 468), Vector2(1555, 415), ink, 4.0, true)
		draw_line(Vector2(1424, 486), Vector2(1384, 440), ink, 4.0, true)
		var f: Transform2D = Transform2D(-0.115, Vector2(1470, 374))
		Press.flat(self, f * Press.box(-146, -64, 292, 128), ink)
		Press.outline(self, f * Press.box(-137, -55, 274, 110), colors.second, 3.0)
		_belt(f)
		for i in 5:
			var way: Vector2 = Vector2.from_angle(-PI / 2 - 0.115 + (i - 2) * 0.27)
			var from: Vector2 = Vector2(1462, 480) + way * 186
			var side: Vector2 = way.orthogonal() * 4.5
			Press.flat(self, [from, from + way * 36 + side, from + way * 36 - side], ink)

	## Ceinture en aplats : à cette taille, celle de BeltArt a trop de détails.
	func _belt(f: Transform2D) -> void:
		var gold: Color = colors.second
		for side: float in [-1.0, 1.0]:
			var m: Transform2D = f * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO)
			Press.flat(self, m * _smooth([30, -22, 56, -20, 84, -13, 84, 17, 56, 22, 30, 22], 1), gold)
			Press.flat(self, m * Press.box(55, -10, 17, 21), colors.ink)
			Press.flat(self, m * Press.box(59, -6, 9, 13), colors.paper)
			for i in 5:
				var a: float = -1.0 + i * 0.45
				var stem: Vector2 = Vector2(84 + cos(a) * 26.0, sin(a) * 36.0)
				Press.flat(self, m * Press.ellipse(stem + Vector2(7, -3), 9, 4.2, a + 0.9, 12), gold)
				Press.flat(self, m * Press.ellipse(stem + Vector2(-6, -2), 8, 3.8, a + 2.3, 12), gold)
		Press.flat(self, f * Press.ellipse(Vector2.ZERO, 42, 42, 0.0, 40), colors.ink)
		Press.flat(self, f * Press.star(Vector2.ZERO, 20, 40, 0.9), gold)
		Press.flat(self, f * Press.ellipse(Vector2.ZERO, 28, 28, 0.0, 36), colors.ink)
		Press.flat(self, f * Press.star(Vector2(0, 1), 5, 24, 0.42, -PI / 2), colors.paper)

	# --- Le coin du ring ------------------------------------------------------------

	func _rope(a: Vector2, b: Vector2, width: float) -> void:
		var side: Vector2 = Vector2(0, width * 0.5)
		Press.flat(self, [a - side, b - side, b + side, a + side], colors.ink)
		Press.flat(self, [a - side * 0.62, b - side * 0.62, b + side * 0.16, a + side * 0.16], colors.paper)
		Press.fill(self, [a - side * 0.25, b - side * 0.25, b + side * 0.16, a + side * 0.16], Press.dots(colors.main, 0.55))

	func _ring() -> void:
		_form(Press.box(648, 590, 44, 130), colors.main, 1.2)
		_rope(Vector2(60, 572), Vector2(1690, 664), 34.0)

	## Le poteau, en encre pleine : rouge et arrondi, il passait pour un gant géant.
	func _post(top: float) -> void:
		Press.flat(self, Press.box(26, top, 52, 830 - top), colors.ink)
		Press.flat(self, Press.box(34, top, 6, 830 - top), colors.paper)
		if top < 500.0:
			Press.flat(self, Press.box(16, top - 18, 72, 24), colors.ink)
			Press.flat(self, Press.box(24, top - 12, 56, 5), colors.paper)

	# --- Lui -------------------------------------------------------------------------

	## Le bras suit le gant, de plus en plus en approchant du poignet.
	func _reach(points: PackedVector2Array) -> PackedVector2Array:
		if jab != Vector2.ZERO:
			for i in points.size():
				points[i] += jab * smoothstep(540.0, 750.0, points[i].x)
		return points

	func _boxer() -> void:
		_post(440.0)
		var skin: Color = colors.paper
		var torso: PackedVector2Array = _smooth([318, 352, 306, 388, 262, 408, 226, 432, 206, 470, 212, 520, 232, 570, 244, 622, 246, 720, 474, 720, 478, 640, 500, 580, 530, 520, 552, 470, 546, 424, 506, 402, 462, 388, 436, 360])
		var left: PackedVector2Array = _smooth([290, 412, 256, 409, 214, 420, 182, 446, 160, 478, 150, 510, 154, 566, 188, 560, 224, 532, 252, 480])
		var right: PackedVector2Array = _reach(_smooth([478, 394, 520, 394, 560, 408, 590, 436, 624, 470, 668, 484, 716, 488, 772, 512, 768, 580, 716, 584, 664, 574, 610, 556, 566, 536, 524, 520, 486, 470]))
		var cuff: PackedVector2Array = _smooth([758, 504, 780, 506, 802, 516, 806, 550, 794, 588, 772, 588, 752, 580, 760, 542], 4)
		var glove: PackedVector2Array = _smooth([796, 512, 836, 514, 872, 540, 894, 584, 896, 630, 876, 668, 838, 684, 802, 672, 784, 640, 784, 600, 788, 552])
		var hair: PackedVector2Array = _smooth([326, 380, 312, 352, 304, 322, 284, 306, 270, 280, 276, 250, 300, 232, 336, 224, 372, 228, 398, 214, 436, 212, 460, 226, 462, 248, 446, 262, 424, 266, 410, 272, 402, 292, 396, 306, 380, 308, 378, 334, 384, 352, 372, 376, 350, 386])
		var head: PackedVector2Array = _smooth([344, 300, 360, 262, 400, 254, 440, 256, 452, 276, 456, 294, 470, 318, 464, 326, 458, 330, 462, 340, 456, 348, 458, 362, 446, 378, 420, 380, 398, 366, 384, 384, 352, 390])
		var towel: PackedVector2Array = _smooth([382, 398, 420, 388, 462, 388, 474, 396, 446, 420, 430, 462, 424, 520, 418, 590, 410, 634, 392, 632, 376, 644, 352, 640, 330, 622, 304, 624, 272, 612, 276, 566, 288, 500, 308, 446, 344, 412])
		# L'autre main pend de l'autre côté : le même gant, en miroir et un peu plus loin.
		var mirror: Transform2D = Transform2D(Vector2(-0.88, 0), Vector2(0, 0.88), Vector2(834, 46))
		var near: Transform2D = Transform2D.IDENTITY
		if jab != Vector2.ZERO:
			var wrist: Vector2 = Vector2(765, 545)
			near = Transform2D(jab_turn, wrist + jab) * Transform2D(0.0, -wrist)
		# Le halo jaune qui le détache de l'affiche, d'une seule pièce.
		var aura: PackedVector2Array = torso
		for part: PackedVector2Array in [left, right, head, hair, near * cuff, near * glove, mirror * cuff, mirror * glove]:
			aura = Press.union(aura, part)
		for q: PackedVector2Array in Geometry2D.offset_polygon(aura, 17.0, Geometry2D.JOIN_ROUND):
			if not Geometry2D.is_polygon_clockwise(q):
				Press.flat(self, q, colors.second)
		_rope(Vector2(60, 572), Vector2(1690, 664), 34.0)
		_form(Press.union(Press.union(torso, left), right), skin, 1.7)
		# Le bas du dos est dans l'ombre du projecteur.
		for q: PackedVector2Array in Geometry2D.intersect_polygons(torso, _smooth([200, 520, 300, 570, 400, 610, 480, 570, 560, 480, 560, 730, 200, 730])):
			Press.fill(self, q, Press.dots(colors.main, 0.5))
		for q: PackedVector2Array in Geometry2D.intersect_polygons(torso, _smooth([200, 640, 300, 652, 400, 664, 500, 640, 500, 730, 200, 730])):
			Press.fill(self, q, colors.main)
		var ink: Color = colors.ink
		for line: Array in [[234, 470, 258, 500, 262, 540, 246, 566, 252, 536, 246, 502], [262, 470, 284, 482, 300, 476, 286, 494, 266, 486],
				[470, 470, 492, 492, 496, 520, 482, 548, 486, 520, 482, 496], [476, 420, 500, 440, 512, 468, 500, 452, 484, 436], [238, 600, 262, 616, 282, 640, 260, 628, 242, 620]]:
			Press.flat(self, _smooth(line, 4), ink)
		Press.flat(self, _smooth([528, 430, 556, 452, 572, 486, 604, 508, 570, 500, 552, 470], 4), ink)
		Press.flat(self, _reach(_smooth([640, 508, 680, 524, 730, 528, 684, 536, 646, 524], 4)), ink)
		for q: PackedVector2Array in Geometry2D.intersect_polygons(right, _reach(_smooth([480, 470, 560, 500, 640, 536, 760, 548, 780, 600, 640, 600, 480, 560]))):
			Press.fill(self, q, Press.dots(colors.main, 0.42))
		# Le deltoïde, puis le creux de l'aisselle.
		Press.flat(self, _smooth([494, 404, 482, 432, 488, 468, 508, 500, 540, 526, 504, 508, 478, 474, 474, 430], 4), ink)
		_form(towel, skin, 1.4)
		for line: Array in [[404, 402, 366, 440, 340, 520, 332, 612, 326, 612, 332, 516, 356, 436], [440, 400, 404, 440, 386, 530, 380, 632, 373, 632, 378, 526, 394, 436]]:
			Press.flat(self, _smooth(line, 5), ink)
		for q: PackedVector2Array in Geometry2D.intersect_polygons(towel, _smooth([270, 590, 430, 604, 430, 616, 270, 602], 1)):
			Press.flat(self, q, colors.main)
		_face(head, hair)
		_hand(near, cuff, glove)
		_hand(mirror, cuff, glove)

	func _hand(f: Transform2D, cuff: PackedVector2Array, glove: PackedVector2Array) -> void:
		_form(f * cuff, colors.paper, 1.0)
		for y: float in [0.0, 13.0]:
			Press.flat(self, f * _smooth([765 + y, 512 + y * 0.1, 771 + y, 513 + y * 0.1, 768 + y, 584, 761 + y, 583], 1), colors.main)
		_form(f * glove, colors.main, 1.7)
		_form(f * _smooth([796, 562, 776, 580, 764, 608, 770, 636, 790, 644, 808, 630, 812, 604, 812, 576]), colors.main, 1.1)
		Press.flat(self, f * _smooth([834, 530, 858, 552, 872, 584, 862, 578, 846, 556], 4), colors.paper)

	func _face(head: PackedVector2Array, hair: PackedVector2Array) -> void:
		var ink: Color = colors.ink
		_form(head, colors.paper, 1.0)
		for q: PackedVector2Array in Geometry2D.intersect_polygons(head, _smooth([350, 340, 392, 344, 416, 352, 444, 362, 460, 384, 350, 396])):
			Press.fill(self, q, Press.dots(colors.main, 0.5))
		# Arcade, œil plissé, joue creuse, bouche fermée.
		Press.flat(self, _smooth([420, 290, 440, 286, 457, 293, 458, 300, 440, 296, 424, 298], 4), ink)
		Press.flat(self, _smooth([434, 303, 454, 304, 452, 310, 438, 308], 3), ink)
		Press.flat(self, _smooth([444, 318, 464, 322, 456, 330, 446, 327], 3), colors.main)
		Press.flat(self, _smooth([440, 343, 460, 343, 459, 347, 442, 347], 3), ink)
		Press.flat(self, _smooth([410, 318, 424, 336, 424, 360, 416, 346], 4), ink)
		Press.outline(self, head, ink, 5.0)
		Press.flat(self, hair, ink)
		_form(_smooth([380, 306, 394, 304, 402, 316, 400, 334, 390, 346, 380, 338, 378, 322], 4), colors.paper, 0.8)
		Press.flat(self, _smooth([386, 314, 395, 316, 394, 330, 388, 334, 390, 322], 3), ink)
		Press.flat(self, _smooth([310, 262, 330, 242, 362, 236, 336, 252, 318, 274], 4), colors.second)
		Press.flat(self, _smooth([384, 238, 412, 222, 442, 222, 452, 234, 430, 230, 408, 236], 4), colors.second)
		Press.flat(self, _smooth([400, 250, 424, 243, 446, 246, 424, 250], 3), colors.second)

	# --- Lettres ---------------------------------------------------------------------

	## Ligne de texte penchée, centrée sur `at` (ligne de base).
	func _write(text: String, at: Vector2, size_: int, color: Color, turn: float, slant: float, shadow: float = 0.0) -> void:
		var base: Transform2D = Transform2D(0.0, Vector2.ONE * 720.0 / FRAME.y, 0.0, Vector2.ZERO)
		var f: Transform2D = base * Transform2D(turn, Vector2.ONE, 0.0, at)
		f = f * Transform2D(Vector2(1, 0), Vector2(-slant, 1), Vector2.ZERO)
		draw_set_transform_matrix(f)
		var width: float = Poster.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
		if shadow > 0.0:
			for i in 8:
				draw_string(Poster.FONT, Vector2(-width / 2, 0) + Vector2(1, 1) * shadow * (i + 1) / 8.0, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, colors.ink)
		draw_string(Poster.FONT, Vector2(-width / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, color)
		draw_set_transform_matrix(base)

	func _title() -> void:
		_write("One Round", Vector2(842, 146), 170, colors.paper, -0.035, 0.16, 9.0)
		_write("at a Time", Vector2(856, 278), 170, colors.paper, -0.035, 0.16, 9.0)
		_write("From nobody to somebody.", Vector2(836, 338), 54, colors.paper, -0.035, 0.16, 4.0)
		for x: float in [424.0, 1266.0]:
			var star: PackedVector2Array = Press.star(Vector2(x, 78), 5, 40, 0.42, -PI / 2 + (0.1 if x < 800 else -0.1))
			Press.flat(self, Transform2D(0.0, Vector2(5, 5)) * star, colors.ink)
			Press.flat(self, star, colors.paper)

	# --- Bas de l'affiche ------------------------------------------------------------

	func _panels() -> void:
		Press.flat(self, Press.box(0, 700, 1672, 241), colors.main)
		Press.fill(self, Press.box(0, 692, 1672, 26), Press.dots(colors.ink, 0.45))
		_post(692.0)
		var bar: PackedVector2Array = _smooth([128, 686, 1540, 686, 1556, 702, 1534, 774, 1518, 788, 120, 788, 104, 772], 1)
		Press.flat(self, Transform2D(0.0, Vector2(8, 8)) * bar, colors.ink)
		Press.flat(self, bar, colors.paper)
		for side: float in [-1.0, 1.0]:
			Press.flat(self, [Vector2(836 + side * 90, 824), Vector2(836 + side * 440, 829), Vector2(836 + side * 90, 832)], colors.paper)
			Press.flat(self, [Vector2(836 + side * 90, 838), Vector2(836 + side * 330, 841), Vector2(836 + side * 90, 843)], colors.paper)
		var tip: PackedVector2Array = _smooth([232, 856, 1440, 856, 1424, 874, 1432, 890, 1452, 906, 1448, 941, 224, 941, 220, 906, 240, 890, 248, 874], 1)
		Press.flat(self, tip, colors.paper)
		for x: float in [282.0, 1390.0]:
			Press.flat(self, Press.star(Vector2(x, 892), 5, 17, 0.42, -PI / 2), colors.ink)
		_mitt(Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2(798, 828)))
		_mitt(Transform2D(0.0, Vector2(1, 1), 0.0, Vector2(874, 828)))
		if standalone:
			# Une seule image de démarrage pour les deux langues.
			_write("Loading...   Chargement...", Vector2(832, 757), 66, colors.ink, 0.0, 0.16)
			_write("One round at a time.", Vector2(836, 906), 38, colors.ink, 0.0, 0.16)

	## Petit gant de face-à-face, poing vers la gauche.
	func _mitt(f: Transform2D) -> void:
		var glove: PackedVector2Array = f * _smooth([-34, -4, -28, -24, -4, -30, 18, -20, 30, 2, 24, 16, 4, 22, -20, 18], 4)
		var cuff: PackedVector2Array = f * _smooth([22, 14, 32, -2, 44, 10, 38, 30, 26, 32], 3)
		for part: PackedVector2Array in [glove, cuff]:
			Press.outline(self, part, colors.paper, 15.0)
		Press.form(self, cuff, colors.paper, colors, 0.6)
		Press.form(self, glove, colors.main, colors, 0.8)
		Press.flat(self, f * _smooth([-14, 4, 2, -2, 10, 6, 2, 12, 4, 5], 3), colors.ink)

	## Marge de papier aux bords rongés.
	func _border() -> void:
		var corners: Array[Vector2] = [Vector2(0, 0), Vector2(1672, 0), Vector2(1672, 941), Vector2(0, 941)]
		for c in 4:
			var from: Vector2 = corners[c]
			var to: Vector2 = corners[(c + 1) % 4]
			var n: int = int(from.distance_to(to) / 7.0)
			var into: Vector2 = Vector2.ZERO - (to - from).normalized().orthogonal()
			for i in n:
				var a: float = _edge(i, n, c)
				var b: float = _edge(i + 1, n, c)
				Press.fill(self, [from.lerp(to, float(i) / n), from.lerp(to, float(i + 1) / n), from.lerp(to, float(i + 1) / n) + into * b, from.lerp(to, float(i) / n) + into * a], colors.paper)
		# Manques d'encre près des coins.
		for i in 900:
			var c: Vector2 = corners[i % 4]
			var reach: Vector2 = Vector2(pow(Press.noise(i), 2.4) * 330.0, pow(Press.noise(i + 4000), 2.4) * 260.0)
			var at: Vector2 = c + reach * Vector2(1 if c.x < 800 else -1, 1 if c.y < 400 else -1)
			var r: float = 0.8 + 2.6 * pow(Press.noise(i + 9000), 3.0)
			Press.fill(self, Press.ellipse(at, r, r * 0.8, i, 7), colors.paper)

	## Largeur de la marge, plus rongée vers les coins.
	func _edge(i: int, n: int, side: int) -> float:
		return 11.0 + Press.noise(i + side * 500) * (3.0 + 18.0 * pow(absf(float(i) / n - 0.5) * 2.0, 10.0))

	# --- Icône ------------------------------------------------------------------------

	func _draw_icon() -> void:
		Press.flat(self, Press.box(0, 0, 256, 256), colors.main)
		Press.rays(self, Vector2(128, 128), 9, colors.second, 0.1, 260.0)
		draw_circle(Vector2(128, 128), 96, colors.second, true, -1.0, true)
		var fist: PackedVector2Array = _smooth([84, 170, 62, 136, 58, 92, 74, 54, 112, 36, 156, 42, 188, 70, 194, 112, 180, 150, 168, 176, 124, 182], 6)
		var thumb: PackedVector2Array = _smooth([88, 150, 58, 138, 40, 108, 48, 84, 68, 82, 82, 102, 108, 112, 122, 128, 114, 146], 6)
		var cuff: PackedVector2Array = _smooth([82, 168, 126, 178, 172, 168, 182, 218, 126, 230, 76, 218], 5)
		for part: PackedVector2Array in [fist, thumb, cuff]:
			Press.outline(self, part, colors.ink, 14.0)
		_form(cuff, colors.paper, 1.8)
		_form(fist, colors.main, 2.0)
		_form(thumb, colors.main, 1.6)
		Press.flat(self, _smooth([84, 78, 98, 58, 122, 50, 108, 66, 94, 84], 4), colors.paper)
