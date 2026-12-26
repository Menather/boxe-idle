extends SceneTree
## Fabrique les images de la page itch.io, avec le dessin de l'affiche de chargement :
## xvfb-run -a godot --path . --script res://tools/make_itch.gd -- dossier
## Sorties : couverture.png (630 × 500), banniere.png (1920 × 640), fond.png (motif répété).

const COVER_SIZE: Vector2i = Vector2i(630, 500)
const BANNER_SIZE: Vector2i = Vector2i(1920, 640)
const TILE_SIZE: Vector2i = Vector2i(240, 240)
## Les images sont dessinées plus grandes, puis réduites : les trames restent nettes.
const COVER_OVERSAMPLE: int = 2


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var args: PackedStringArray = Lang.args()
	var folder: String = args[0] if args.size() > 0 else "build/itch"
	DirAccess.make_dir_recursive_absolute(folder)
	var cover: ItchArt = ItchArt.new()
	cover.view = Rect2(-20, -300, 1290, 1290 / 1.26)
	var image: Image = await _print(cover, COVER_SIZE * COVER_OVERSAMPLE)
	image.resize(COVER_SIZE.x, COVER_SIZE.y, Image.INTERPOLATE_LANCZOS)
	image.save_png(folder + "/couverture.png")
	var banner: ItchArt = ItchArt.new()
	banner.banner = true
	banner.view = Rect2(0, 150, 1672, 1672 / 3.0)
	# Imprimée depuis le haut de l'affiche, puis coupée : Godot n'affiche plus un dessin dont
	# l'origine sort de l'image.
	var above: int = roundi(150.0 * BANNER_SIZE.x / 1672.0)
	image = await _print(banner, BANNER_SIZE + Vector2i(0, above), Vector2(0, above))
	image.get_region(Rect2i(Vector2i(0, above), BANNER_SIZE)).save_png(folder + "/banniere.png")
	_tile().save_png(folder + "/fond.png")
	quit()


func _print(art: ItchArt, area: Vector2i, shift: Vector2 = Vector2.ZERO) -> Image:
	var view: SubViewport = SubViewport.new()
	view.size = area
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	# L'affiche se dessine à 720 / 941 de son repère : on cadre en déplaçant le nœud.
	var zoom: float = area.x / art.view.size.x
	art.scale = Vector2.ONE * zoom * ItchArt.FRAME.y / 720.0
	art.position = shift - art.view.position * zoom
	view.add_child(art)
	var layer: CanvasLayer = CanvasLayer.new()
	var grain: ColorRect = ColorRect.new()
	grain.size = area
	var wear: ShaderMaterial = ShaderMaterial.new()
	wear.shader = preload("res://assets/impression.gdshader")
	wear.set_shader_parameter("paper", Color(Poster.inks.paper))
	wear.set_shader_parameter("picture", Vector4(0, 0, 1, 1))
	grain.material = wear
	layer.add_child(grain)
	view.add_child(layer)
	for i in 4:
		await process_frame
	var image: Image = view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	view.queue_free()
	return image


## Trame discrète, brun sur brun, qui se répète sans raccord.
func _tile() -> Image:
	var ink: Color = Color(Poster.inks.ink)
	var dot: Color = ink.lerp(Color(Poster.inks.main), 0.16)
	var image: Image = Image.create(TILE_SIZE.x, TILE_SIZE.y, false, Image.FORMAT_RGB8)
	for y in TILE_SIZE.y:
		for x in TILE_SIZE.x:
			var near: float = INF
			for center: Vector2 in [Vector2(6, 6), Vector2(0, 0), Vector2(12, 0), Vector2(0, 12), Vector2(12, 12)]:
				near = minf(near, center.distance_to(Vector2(x % 12, y % 12)))
			image.set_pixel(x, y, ink.lerp(dot, clampf(3.2 - near, 0.0, 1.0)))
	return image


## La même affiche, recadrée, sans les bandeaux du chargement.
class ItchArt extends "res://tools/make_splash.gd".SplashArt:
	var banner: bool = false
	## Les rayons tournent dans tools/film_cover.gd.
	var spin: float = 0.0
	## Zone montrée, dans le repère de l'affiche.
	var view: Rect2

	func _draw() -> void:
		var k: Vector2 = Vector2.ONE * 720.0 / FRAME.y
		draw_set_transform(Vector2.ZERO, 0.0, k)
		draw_rect(view.grow(20), colors.main)
		Press.rays(self, Vector2(800 if banner else 640, 560), 15, Press.dots(colors.second, 0.62), 0.12 + spin, 1700.0)
		if not banner:
			# Le format presque carré rapproche la ceinture du boxeur.
			draw_set_transform(Vector2(-420, 0) * k, 0.0, k)
		_landscape()
		draw_set_transform(Vector2.ZERO, 0.0, k)
		_ring()
		_boxer()
		if banner:
			_write("One Round", Vector2(910, 296), 150, colors.paper, -0.035, 0.16, 9.0)
			_write("at a Time", Vector2(922, 412), 150, colors.paper, -0.035, 0.16, 9.0)
		else:
			_write("One Round", Vector2(615, -50), 305, colors.paper, -0.035, 0.16, 16.0)
			_write("at a Time", Vector2(715, 180), 305, colors.paper, -0.035, 0.16, 16.0)
		_frame()

	## Marge de papier rongée, comme sur l'affiche, autour de la zone montrée.
	func _frame() -> void:
		var corners: Array[Vector2] = [view.position, Vector2(view.end.x, view.position.y), view.end, Vector2(view.position.x, view.end.y)]
		for c in 4:
			var from: Vector2 = corners[c]
			var to: Vector2 = corners[(c + 1) % 4]
			var n: int = int(from.distance_to(to) / 7.0)
			var into: Vector2 = -(to - from).normalized().orthogonal()
			for i in n:
				var a: Vector2 = from.lerp(to, float(i) / n)
				var b: Vector2 = from.lerp(to, float(i + 1) / n)
				Press.fill(self, [a, b, b + into * _edge(i + 1, n, c), a + into * _edge(i, n, c)], colors.paper)
