extends SceneTree
## Défis de carrière et bilan de l'auto, PC puis téléphone :
## xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_dares.gd -- build/shots [pc, debout, petit, couche ou bas] --lang=fr

const SHAPES: Dictionary = {"pc": Vector2i(1280, 720), "debout": Vector2i(412, 860), "petit": Vector2i(360, 640), "couche": Vector2i(844, 390), "bas": Vector2i(667, 331)}

var main: Control
var folder: String = "build/shots"
var shape: String = ""


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_defis.save"
	_run(args[1] if args.size() > 1 else "")


func _run(only: String) -> void:
	# Rien à dessiner pendant que le monde se prépare et que le temps passe.
	RenderingServer.render_loop_enabled = false
	await process_frame
	var world: World = World.new()
	world.setup(4)
	for i in 60:
		world.tick()
	var kept: PackedByteArray = var_to_bytes(world.to_dict())
	for name_: String in SHAPES:
		if only == "" or only == name_:
			await _tour(name_, World.from_dict(bytes_to_var(kept)))
	if FileAccess.file_exists(SaveGame.path):
		DirAccess.remove_absolute(SaveGame.path)
	quit()


func _tour(name_: String, world: World) -> void:
	shape = name_
	Phone.forced = name_ != "pc"
	root.size = SHAPES[name_]
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var career: Career = Career.start(world, {"first_name": "Gaspard", "last_name": "Poulain", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}})
	main.career = career
	career.arrival = false
	career.cards.clear()
	career.auto.told = 9
	main.show_camp()
	await _shot("depart")
	main.open_dares()
	await _shot("panneau")
	main._modal.queue_free()
	# Le combat où tombe le premier défi : le résumé, puis la carte.
	main.start_fight(career.offers[0])
	main.screen._give_order("knockout")
	main.screen._view.skip()
	await _shot("resume")
	career.cards = career.cards.filter(func(c: Dictionary) -> bool: return c.has("dare"))
	main._tab = 0
	main.screen.closed.emit()
	await _shot("carte")
	career.cards.clear()
	main.screen._clear_card()
	# Les autres défis, trois par trois, puis une longue séance.
	career.courted = {"sardines": Sponsors.TOLD}
	for ids: Array in [["sponsor", "outsider", "grade"], ["points", "remontee", "fil"]]:
		career.dares.open = ids.map(func(id: String) -> Dictionary: return Dares._open(career, Dares.find(id)))
		main.screen.show_tab(0)
		await _shot("defis_%s" % ids[0])
		main.open_dares()
		await _shot("panneau_%s" % ids[0])
		main._modal.queue_free()
	career.auto.launch()
	career.auto.wait = 999.0
	career.auto.session = {"fights": 42, "wins": 31, "shifts": 12, "money": 98650.0, "from": 3990}
	career.auto.lasted = 5000.0
	await _shot("seance")
	if Phone.on:
		main.screen._tally.pressed.emit()
		await _shot("seance_ouverte")
	main.screen.announce(Lang.t("Paie : +%s%s") % [career.cash(2200.0), Lang.t(". Promotion : %s !") % Data.work.jobs[3].name.to_lower()])
	await _shot("seance_annonce")
	main.screen.announce("")
	career.auto.session.folded = true
	await _shot("seance_pliee")
	# La fin de carrière ajoute le bouton de retraite sous les stats.
	career.auto.pause()
	world.week += 52 * 17
	main.show_camp()
	await _shot("retraite")
	main.queue_free()
	await process_frame


func _shot(what: String) -> void:
	for i in 3:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/defis_%s_%s.png" % [folder, shape, what])
	RenderingServer.render_loop_enabled = false
