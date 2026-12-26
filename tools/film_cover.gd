extends SceneTree
## Filme la couverture animée de la page itch.io (630 × 500, filmée deux fois plus grande). Lancé par tools/make_gifs.sh :
## Movie Maker filme à la taille du projet : le script lui en prête un de 1260 × 1000.
## L'affiche de make_itch.gd : les rayons tournent d'un cran, le gant donne un petit coup, puis tout revient à la première image.
## Affiche « FILM premier dernier » : les images du film à garder.

const SIZE: Vector2i = Vector2i(1260, 1000)
const FPS: int = 25
const LENGTH: float = 3.0
## Écart entre deux rayons : après ce tour-là, l'affiche est la même.
const NOTCH: float = TAU / 15.0
const JAB: Vector2 = Vector2(58, -40)
const JAB_TURN: float = -0.16
## Recul, coup, retour : instant en secondes et part du coup.
const KEYS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(1.27, -0.3), Vector2(1.47, 1.0), Vector2(1.6, 1.0), Vector2(2.13, 0.0)]


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var art: Control = load("res://tools/make_itch.gd").ItchArt.new()
	art.view = Rect2(-20, -300, 1290, 1290 / 1.26)
	var zoom: float = float(SIZE.x) / art.view.size.x
	art.scale = Vector2.ONE * zoom * art.FRAME.y / 720.0
	art.position = -art.view.position * zoom
	root.add_child(art)
	var layer: CanvasLayer = CanvasLayer.new()
	var grain: ColorRect = ColorRect.new()
	grain.size = SIZE
	var wear: ShaderMaterial = ShaderMaterial.new()
	wear.shader = preload("res://assets/impression.gdshader")
	wear.set_shader_parameter("paper", Color(Poster.inks.paper))
	wear.set_shader_parameter("picture", Vector4(0, 0, 1, 1))
	grain.material = wear
	layer.add_child(grain)
	root.add_child(layer)
	for i in 4:
		await process_frame
	var first: int = Engine.get_process_frames()
	for i in roundi(LENGTH * FPS):
		await process_frame
		art.spin = NOTCH * i / (LENGTH * FPS)
		var push: float = _push(float(i) / FPS)
		art.jab = JAB * push
		art.jab_turn = JAB_TURN * push
		art.queue_redraw()
	print("FILM %d %d" % [first + 1, Engine.get_process_frames()])
	await process_frame
	quit()


func _push(at: float) -> float:
	for i in range(1, KEYS.size()):
		if at >= KEYS[i - 1].x and at < KEYS[i].x:
			return lerpf(KEYS[i - 1].y, KEYS[i].y, smoothstep(KEYS[i - 1].x, KEYS[i].x, at))
	return 0.0
