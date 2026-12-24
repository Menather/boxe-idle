extends SceneTree
## Planches des fêtes de titre et de tous les drapeaux :
## xvfb-run -a godot --path . --script res://tools/shots_podium.gd -- dossier

const PER_PAGE: int = 35


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() > 0 else "build/shots"
	DirAccess.make_dir_recursive_absolute(folder)
	_run(folder)


func _run(folder: String) -> void:
	await process_frame
	var colors: Poster = Poster.palette()
	var row: HBoxContainer = HBoxContainer.new()
	root.add_child(row)
	for scope: String in ["nation", "continent", "world"]:
		var picture: Portrait = Portrait.create(colors, {"hair": 1, "face": 0, "shorts": 1, "color": 0, "wounds": {"face": 0.5, "body": 0.4}}, true)
		picture.celebrate(scope, "FRA")
		picture.custom_minimum_size = Vector2(400, 710)
		row.add_child(picture)
	await _shot(folder + "/podium.png")
	row.queue_free()
	for page in ceili(Data.countries.size() / float(PER_PAGE)):
		await _flags(folder, colors, page)
	quit()


func _flags(folder: String, colors: Poster, page: int) -> void:
	var sheet: Control = Control.new()
	sheet.material = Press.material()
	sheet.draw.connect(func() -> void:
		sheet.draw_rect(Rect2(0, 0, 1280, 720), colors.second)
		for i in range(page * PER_PAGE, mini(Data.countries.size(), (page + 1) * PER_PAGE)):
			var cell: int = i % PER_PAGE
			var at: Vector2 = Vector2(24 + cell % 7 * 180, 20 + cell / 7 * 140)
			FlagArt.paint(sheet, Data.countries[i].id, Transform2D(0.0, Vector2.ONE * 4.8, 0.0, at), i * 0.7, colors)
			sheet.draw_string(Poster.FONT, at + Vector2(0, 124), Data.countries[i].name, HORIZONTAL_ALIGNMENT_LEFT, 170, 20, colors.ink)
		)
	root.add_child(sheet)
	await _shot(folder + "/drapeaux_%d.png" % (page + 1))
	sheet.queue_free()


func _shot(path: String) -> void:
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(path)
