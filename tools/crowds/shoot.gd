extends SceneTree
## Planches et films des essais de public.
## xvfb-run -a godot --path . --script res://tools/crowds/shoot.gd -- dossier style[,style] images

const HALLS: Dictionary = {"inconnus": [1, 1], "moyens": [38, 30], "superstars": [98, 94]}
const START: float = 20.4


func _initialize() -> void:
	_run()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var frames: int = int(args[2])
	DirAccess.make_dir_recursive_absolute(args[0])
	var layer: CanvasLayer = CanvasLayer.new()
	var grain: ColorRect = ColorRect.new()
	grain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wear: ShaderMaterial = ShaderMaterial.new()
	wear.shader = load("res://assets/impression.gdshader")
	wear.set_shader_parameter("paper", Poster.palette(1).paper)
	grain.material = wear
	layer.add_child(grain)
	root.add_child(layer)
	for style: String in args[1].split(","):
		for hall: String in HALLS:
			seed(4)
			var view: FightView = _view(style, HALLS[hall])
			var area: Rect2 = view.picture()
			wear.set_shader_parameter("picture", Vector4(area.position.x / 1280, area.position.y / 720, area.end.x / 1280, area.end.y / 720))
			view.set_process(false)
			while view.clock < START:
				view._process(0.05)
			for i in (1 if hall == "moyens" else frames):
				view._process(0.05)
				for k in (3 if i == 0 else 1):
					await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%s_%s_%03d.jpg" % [args[0], style, hall, i], 0.93)
			view.free()
	quit()


func _view(style: String, fame: Array) -> FightView:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 146
	var view: FightView = load("res://tools/crowds/%s.gd" % style).new()
	for i in 2:
		var b: Boxer = Boxer.new()
		b.id = i + 40
		b.first_name = ["Gaspard", "Norbert"][i]
		b.last_name = ["Poulain", "Vigile"][i]
		b.stats.fill(40)
		view.fighters.append(b)
		view.looks.append({"hair": 1 + i * 3, "face": i, "shorts": 1, "color": i, "skin": i})
	view.colors = Poster.palette(1)
	view.fame = [fame[0], fame[1]]
	view.headline = "Que le meilleur gagne"
	view.result = FightEngine.simulate(view.fighters[0], view.fighters[1], 6, rng)
	view.size = Vector2(1280, 720)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if OS.has_environment("EVENTS"):
		print(view.result.events.filter(func(e: Dictionary) -> bool: return e.type == "down" or (e.type == "punch" and e.hit and e.damage > 5.0)).map(func(e: Dictionary) -> String: return "%s %.1f" % [e.type, e.t]))
	root.add_child(view)
	return view
