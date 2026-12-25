extends SceneTree
## Emblèmes, short et onglet des sponsors, PC et téléphone :
## xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_sponsors.gd -- dossier

const SHAPES: Dictionary = {"pc": Vector2i(1280, 720), "debout": Vector2i(412, 860), "couche": Vector2i(844, 390)}

var folder: String = "build/shots"


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_sponsors.save"
	seed(4)
	_run()


func _run() -> void:
	root.size = SHAPES.pc
	await process_frame
	await _emblems()
	await _trunks()
	var world: World = World.new()
	world.setup(4)
	for i in 104:
		world.tick()
	var career: Career = Career.start(world, {"first_name": "Gaspard", "last_name": "Vandenbroucke", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 1, "shorts": 1, "color": 0}})
	career.arrival = false
	career.auto.told = 9
	Phone.forced = true
	for shape: String in SHAPES:
		root.size = SHAPES[shape]
		await process_frame
		var main: Control = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		main.career = career
		career.deal = {}
		career.courted = {}
		career.look.erase("sponsor")
		career.player.wins = 0
		career.player.reputation = 0.0
		career.player.stats.fill(18.0)
		await _tab(main, shape + "_debut")
		career.player.reputation = 55.0
		career.player.wins = 9
		career.player.stats = PackedFloat32Array([46, 47, 44, 40, 41, 43])
		Sponsors.scout(career)
		main.show_camp()
		await _shot(shape + "_bandeau")
		await _tab(main, shape + "_choix")
		Sponsors.sign(career, "matelas")
		await _tab(main, shape + "_signe")
		career.deal.merge({"left": 0, "earned": 4830.0, "last": {"paid": false, "prime": 0.0}}, true)
		await _tab(main, shape + "_fin")
		if shape == "pc":
			career.recovery = 0.0
			main.start_fight(career.offers[0])
			await create_timer(4.0).timeout
			await _shot("combat")
			main.screen._view.skip()
			await _shot("resume")
			main.screen.closed.emit()
			await process_frame
			await _shot("retour")
		main.free()
	quit()


func _tab(main: Control, label: String) -> void:
	main.show_camp()
	main.screen.show_tab(CampScreen.SPONSORS)
	await _shot(label)


func _emblems() -> void:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 7
	root.add_child(grid)
	for sponsor: Dictionary in Sponsors.data.list:
		grid.add_child(SponsorArt.create(Poster.palette(), sponsor.id, Vector2(170, 170)))
	for sponsor: Dictionary in Sponsors.data.list.slice(0, 7):
		grid.add_child(SponsorArt.create(Poster.palette(), sponsor.id, Vector2(58, 58), true))
	await _shot("emblemes")
	grid.free()


func _trunks() -> void:
	var colors: Poster = Poster.palette()
	var sheet: Control = Control.new()
	sheet.material = Press.material()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.draw.connect(func() -> void:
		sheet.draw_rect(Rect2(0, 0, 1280, 720), colors.second.lightened(0.3))
		for i in Sponsors.data.list.size():
			var look: Dictionary = {"hair": 1, "face": 0, "shorts": i % 4, "color": i % 8, "sponsor": Sponsors.data.list[i].id}
			var pose: String = ["", "win", "jab", "stand", "tired", "down", "kneel"][i % 7]
			Figure.draw(sheet, Vector2(90 + i % 7 * 180, 350 + i / 7 * 350), 1.0, 1.0 if i % 2 == 0 else -1.0, Figure.pose(pose), look, colors))
	root.add_child(sheet)
	await _shot("shorts")
	sheet.free()


func _shot(label: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/sponsors_%s.png" % [folder, label])
