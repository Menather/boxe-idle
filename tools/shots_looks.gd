extends SceneTree
## Couleurs du boxeur : chaque peau, chevelure et short face à un adversaire, puis un
## entraînement par peau et l'écran de création.
## xvfb-run -a godot --path . --script res://tools/shots_looks.gd -- dossier

var folder: String = "build/shots"


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	_run()


func _look(i: int) -> Dictionary:
	return {"hair": [1, 2, 3, 4, 5, 1, 3, 0][i], "face": i % 4, "shorts": i % 4, "tone": i, "tint": (i * 3) % 8, "color": (i * 5) % 8}


func _run() -> void:
	var colors: Poster = Poster.palette()
	for hurt: float in [0.0, 0.9]:
		var sheet: Control = Control.new()
		sheet.material = Press.material()
		sheet.draw.connect(func() -> void:
			sheet.draw_rect(Rect2(0, 0, 1280, 720), colors.second.lightened(0.3))
			for i in 8:
				var at: Vector2 = Vector2(90 + i % 4 * 320, 350 + i / 4 * 355)
				var look: Dictionary = _look(i).merged({"wounds": {"face": hurt, "body": hurt}})
				var foe: Dictionary = {"hair": (i + 1) % 6, "face": 0, "shorts": 0, "skin": 1, "color": Poster.looks.colors[look.color][2]}
				Figure.draw(sheet, at + Vector2(140, 0), 1.0, -1.0, Figure.pose(""), foe, colors)
				Figure.draw(sheet, at, 1.0, 1.0, Figure.pose(""), look, colors))
		await _shot(sheet, "couleurs_%d" % int(hurt * 10))
	for page in 2:
		var row: Control = Control.new()
		for i in 4:
			var view: TrainingView = TrainingView.new()
			view.stat = Data.stat_ids[(i + page * 4) % 6]
			view.tier = [1, 3, 5, 2, 3, 4, 3, 1][i + page * 4]
			view.colors = colors
			view.look = _look(i + page * 4)
			view.margin = 100
			view.tempo = 1.0
			view.clock = 7.35
			view.size = Vector2(640, 360) * 1.6
			view.scale = Vector2.ONE / 1.6
			view.position = Vector2(i % 2 * 640, i / 2 * 360)
			row.add_child(view)
		await _shot(row, "salle_%d" % page)
	for prestige: int in [0, 6]:
		var create: CreateScreen = CreateScreen.new()
		create.colors = colors
		create.theme = colors.theme()
		create.prestige = prestige
		create.bonus = prestige * 0.1
		create.mentor = "Gaspard-Emmanuel Vandenbroucke"
		create.identity.look = _look(4 if prestige else 3)
		await _shot(create, "creation_%d" % prestige)
	quit()


func _shot(screen: Control, label: String) -> void:
	root.add_child(screen)
	if not screen is CreateScreen:
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, label])
	screen.free()
