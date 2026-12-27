extends SceneTree
## La pop-up et l'accueil quand une nouvelle version est sortie, avec et sans partie, sur PC et téléphone :
## xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_update.gd -- dossier [--lang=fr]

const SHAPES: Dictionary = {"pc": Vector2i(1280, 720), "debout": Vector2i(412, 860), "petit": Vector2i(360, 640), "couche": Vector2i(844, 390)}


func _initialize() -> void:
	var folder: String = Lang.args()[0] if Lang.args().size() > 0 else "build/shots"
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_maj.save"
	Phone.forced = true
	UpdateCheck.newer = "1.7.0"
	_run(folder)


func _run(folder: String) -> void:
	for shape: String in SHAPES:
		root.size = SHAPES[shape]
		var main: Control = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		UpdateCheck.told = false
		for i in 5:
			await process_frame
		await _shot("%s/maj_%s_popup" % [folder, shape])
		UpdateCheck.told = true
		for known: bool in [false, true]:
			var title: TitleScreen = TitleScreen.new()
			title.colors = main.colors
			title.can_continue = known
			main._show(title)
			await _shot("%s/maj_%s_%s" % [folder, shape, "partie" if known else "neuf"])
		main.queue_free()
		await process_frame
	quit()


func _shot(path: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path + ".png")
