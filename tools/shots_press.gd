extends SceneTree
## Conférence de presse, moment par moment, puis le mot de Rocco et ses nouveautés, sur PC et téléphone :
## xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_press.gd -- dossier [--lang=fr]

const SHAPES: Dictionary = {"pc": Vector2i(1280, 720), "debout": Vector2i(412, 860), "petit": Vector2i(360, 640), "couche": Vector2i(844, 390)}
## Instants photographiés : question, réponse, choc, éclat.
const MOMENTS: Array[float] = [1.4, 3.2, 5.6, 6.35]
const CASES: Array[Dictionary] = [{"id": "pays", "belt": 0, "fame": 40.0}, {"id": "monde", "belt": 2, "fame": 95.0}, {"id": "rival", "belt": -1, "fame": 60.0}]

var folder: String = "build/shots"


func _initialize() -> void:
	if Lang.args().size() > 0:
		folder = Lang.args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_presse.save"
	WordPanel.path = "user://captures_presse.txt"
	WhatsNew.path = "user://captures_nouveautes.txt"
	Phone.forced = true
	seed(4)
	_run()


func _run() -> void:
	var world: World = World.new()
	world.setup(4)
	for i in 104:
		world.tick()
	for shape: String in SHAPES:
		root.size = SHAPES[shape]
		var main: Control = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		var career: Career = Career.start(world, {"first_name": "Maximilien", "last_name": "Vandenberghe", "country": 0, "style": 0,
			"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}}, 0.0, [])
		career.auto.told = 9
		main.career = career
		for case: Dictionary in CASES:
			career.recovery = 0.0
			career.player.stats.fill(150.0)
			career.player.reputation = case.fame
			var offer: Dictionary = career.offers[0]
			offer.fair = false
			offer.holder = -1
			offer.belt = world.belts_for(career.player)[case.belt] if case.belt >= 0 else -1
			offer.boxer.reputation = case.fame
			if case.belt < 0:
				career._note_meeting(offer.boxer, false, true, false)
			main.show_camp()
			main.start_fight(offer)
			var card: PressConference = main.screen._versus
			card.set_process(false)
			for i in MOMENTS.size():
				# Le film avance par petits pas, pour que les flashs aient le temps de partir.
				while card.clock < MOMENTS[i]:
					card._process(1.0 / 30.0)
					card._view._process(1.0 / 30.0)
				await _shot("presse_%s_%s_%d" % [shape, case.id, i])
			main.screen._skip()
			main.screen._view.skip()
			await process_frame
		main.screen.closed.emit()
		main.open_word()
		await _shot("mot_%s" % shape)
		main._word.free()
		main.show_title()
		main.open_news(WhatsNew.data)
		await _shot("nouveautes_%s" % shape)
		world.retire(career.player)
		main.queue_free()
		await process_frame
	for path: String in [SaveGame.path, WordPanel.path, WhatsNew.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	quit()


func _shot(what: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, what])
