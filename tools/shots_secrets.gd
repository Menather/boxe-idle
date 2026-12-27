extends SceneTree
## Trophées secrets et carnet des rencontres : objets, pages de l'onglet, salle, cartes, entraîneur endormi, caresse et affiche,
## sur PC et téléphone :
## xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_secrets.gd -- dossier --lang=fr

const SHAPES: Dictionary = {"pc": Vector2i(1280, 720), "debout": Vector2i(360, 640), "couche": Vector2i(667, 331)}

var folder: String = "build/shots"


func _initialize() -> void:
	if Lang.args().size() > 0:
		folder = Lang.args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_secrets.save"
	WhatsNew.path = "user://captures_secrets.nouveautes"
	WhatsNew.mark()
	_run()


func _run() -> void:
	await process_frame
	seed(4)
	var colors: Poster = Poster.palette()
	var grid: GridContainer = GridContainer.new()
	grid.columns = 6
	root.add_child(grid)
	for ghost: bool in [false, true]:
		for trophy: Dictionary in Data.hidden.trophies + [{"shape": "secret"}]:
			grid.add_child(PropArt.create(colors, trophy.shape, Vector2(170, 170), ghost))
	await _shot("objets")
	grid.free()
	var world: World = World.new()
	world.setup(4)
	for i in 104:
		world.tick()
	var career: Career = Career.start(world, {"first_name": "Maximilien", "last_name": "Vandenberghe", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}})
	career.arrival = false
	career.auto.told = 9
	career.cards.clear()
	var ids: Array = Data.hidden.trophies.map(func(t: Dictionary) -> String: return t.id)
	for id: String in ["victoire", "ko"] + ids.slice(1, 5):
		career.trophies.append({"id": id, "week": world.week, "age": 21})
	for shape: String in SHAPES:
		Phone.forced = shape != "pc"
		root.size = SHAPES[shape]
		await process_frame
		var main: Control = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		main.career = Career.from_dict(career.to_dict())
		main.show_camp()
		await _shot(shape + "_camp")
		var view: TrainingView = main.screen._view
		view._petted.append(0.3)
		await _shot(shape + "_caresse")
		view.corner._idle = 1e6
		await _shot(shape + "_dodo")
		view.corner._idle = 0.0
		Life._show_trophy(main.career, Life.trophy_of("secret_accueil"))
		await _shot(shape + "_carte")
		main.career.cards.clear()
		main.screen._clear_card()
		main.screen.show_tab(CampScreen.TROPHIES)
		await _shot(shape + "_vitrine")
		main.screen._body.get_child(0).select(TrophyTab.SECRETS)
		await _shot(shape + "_secrets")
		main.career.visits = {"ours": [1, 2], "facteur": [0, 1], "mamie": [1, 3]}
		main.screen._body.get_child(0).select(TrophyTab.GUESTS)
		await _shot(shape + "_visites")
		main.queue_free()
		await process_frame
	var entry: Dictionary = TrophyTab.family(career)[0].merged({"titles": {"nation": 1, "continent": 0, "world": 0}}, true)
	for count: int in [1, 4, 10]:
		career.trophies = ids.slice(0, count).map(func(id: String) -> Dictionary: return {"id": id, "week": 0, "age": 20})
		(await TitlePoster.of_entry(entry, 0, Life.found(career)).print_out(root)).save_png("%s/secrets_affiche_%d.png" % [folder, count])
	quit()


func _shot(what: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/secrets_%s.png" % [folder, what])
