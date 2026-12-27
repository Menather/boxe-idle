extends SceneTree
## Bilan au retour, sauvegarde, carrière effacée, rappel de Rocco et affiches de champion, sur PC et téléphone :
## xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_share.gd -- dossier

const SHAPES: Dictionary = {"pc": Vector2i(1280, 720), "debout": Vector2i(360, 640), "couche": Vector2i(667, 331)}

var folder: String = "build/shots"


func _initialize() -> void:
	if Lang.args().size() > 0:
		folder = Lang.args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_partage.save"
	BackupWord.note = "user://captures_partage.rappel"
	WhatsNew.path = "user://captures_partage.nouveautes"
	WhatsNew.mark()
	_run()


func _run() -> void:
	await process_frame
	seed(4)
	var world: World = World.new()
	world.setup(4)
	for i in 104:
		world.tick()
	var look: Dictionary = {"hair": 2, "face": 1, "shorts": 1, "color": 0, "tone": 3}
	var past: Array = [{"name": "Al Dente", "record": "", "wins": 41, "losses": 12, "kos": 20, "age": 36, "titles": {"nation": 2, "continent": 0, "world": 0},
		"best_nation": 1, "best_world": 212, "nemesis": {}, "look": look, "country": 0, "farewell": "", "journal": [], "trophies": []}]
	var career: Career = Career.start(world, {"first_name": "Maximilien", "last_name": "Vandenberghe", "country": 0, "style": 0, "look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}}, 0.0, past)
	career.arrival = false
	career.auto.told = 9
	career.shifts = 4
	career.shift = 20.0
	career.shift_length = 60.0
	career.shift_pay = 240.0
	SaveGame.write(career)
	# Pour tools/check_share.js : une lignée qui a déjà un champion.
	FileAccess.open(folder + "/code.txt", FileAccess.WRITE).store_string(SaveGame.to_code())
	for shape: String in SHAPES:
		Phone.forced = shape != "pc"
		root.size = SHAPES[shape]
		await process_frame
		var main: Control = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		await _shot(shape, "titre")
		main.career = Career.from_dict(career.to_dict())
		main._return_to_camp(3.4 * 3600)
		await _shot(shape, "absence")
		main._modal.queue_free()
		await process_frame
		main._return_to_camp(50 * 3600)
		await _shot(shape, "absence_longue")
		main.toggle_settings()
		main.toggle_settings()
		await _shot(shape, "reglages")
		main.open_saves()
		await _shot(shape, "code")
		main._modal._give()
		await _shot(shape, "code_copie")
		main._modal.receive("bonjour")
		await _shot(shape, "code_refuse")
		main.receive_code(SaveGame.to_code())
		await _shot(shape, "code_lu")
		main._modal.queue_free()
		await process_frame
		main.screen.show_tab(4)
		main.screen._body.get_child(0).select(1)
		await _shot(shape, "lignee")
		var offer: Dictionary = main.career.offers[0]
		offer.belt = main.career.world.belts_for(main.career.player)[0]
		offer.holder = -1
		offer.fair = false
		main.career.player.stats.fill(99.0)
		main.start_fight(offer)
		main.screen._skip()
		if main.screen._versus == null and not main.screen._view._done:
			main.screen._view.skip()
		await _shot(shape, "resume")
		main.screen._share()
		await _shot(shape, "affiche")
		main._modal.queue_free()
		SaveGame.set_aside()
		main.show_title()
		main.open_erased()
		await _shot(shape, "effacee")
		main._modal.queue_free()
		main.toggle_settings()
		await _shot(shape, "reglages_effacee")
		main.ask_new_career()
		await _shot(shape, "nouvelle")
		main._modal.accepted.emit()
		await _shot(shape, "creation")
		main.show_camp()
		main.open_word(BackupWord.new())
		await _shot(shape, "rappel")
		main.queue_free()
		await process_frame
	for scope: String in ["nation", "continent", "world"]:
		var poster: TitlePoster = TitlePoster.of_entry(past[0].merged({"titles": {"nation": 1, "continent": int(scope != "nation"), "world": int(scope == "world")}}, true), 2)
		(await poster.print_out(root)).save_jpg("%s/affiche_%s.jpg" % [folder, scope], TitlePoster.QUALITY)
	for path: String in [SaveGame.path, SaveGame.erased_path()]:
		DirAccess.remove_absolute(path)
	quit()


func _shot(shape: String, what: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/partage_%s_%s.png" % [folder, shape, what])
