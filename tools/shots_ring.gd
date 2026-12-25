extends SceneTree
## Le bord du ring en vrai combat, consignes comprises, sur PC et en quatre tailles de téléphone (rapide) :
## xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_ring.gd -- dossier [forme]

const SHAPES: Dictionary = {"pc": Vector2i(1280, 720), "debout": Vector2i(412, 860), "petit": Vector2i(360, 640), "couche": Vector2i(844, 390), "bas": Vector2i(667, 331)}

var folder: String = "build/shots"


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_ring.save"
	_run(args[1] if args.size() > 1 else "")


func _run(only: String) -> void:
	await process_frame
	var world: World = World.new()
	world.setup(3)
	for i in 60:
		world.tick()
	for shape: String in SHAPES:
		if only != "" and only != shape:
			continue
		seed(5)
		Phone.forced = shape != "pc"
		root.size = SHAPES[shape]
		await process_frame
		var main: Control = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		main.career = Career.start(world, {"first_name": "Gaspard", "last_name": "Poulain", "country": 0, "style": 0,
			"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}}, 0.0, [])
		main.career.auto.told = 9
		main.career.player.reputation = 60.0
		main.show_camp()
		main.start_fight(main.career.offers[0])
		var fight: FightScreen = main.screen
		if fight._versus != null:
			fight._skip()
		await _shot(shape, "debut", fight, 0.6)
		for i in 3:
			fight._orders.get_child([2, 0, 1][i]).button_pressed = true
			fight._orders.get_child([2, 0, 1][i]).pressed.emit()
			await _shot(shape, FightEngine.ORDERS[[2, 0, 1][i]], fight, 0.7)
			await _shot(shape, "suite_%d" % i, fight, 9.0)
		await _shot(shape, "fin", fight, fight._view.result.duration - fight._view.clock + 1.4)
		main.queue_free()
		await process_frame
	if SaveGame.exists():
		DirAccess.remove_absolute(SaveGame.path)
	quit()


## Avance par petits pas, puis imprime.
func _shot(shape: String, what: String, fight: FightScreen, seconds: float) -> void:
	var until: float = fight._view.clock + seconds
	while fight._view.clock < until and not fight._view._done:
		fight._view._process(0.05)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/ring_%s_%s.png" % [folder, shape, what])
