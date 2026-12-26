extends SceneTree
## Captures du mode auto : présenté, annoncé, réglé, en marche, puis les cartes à passer :
## xvfb-run -a godot --path . --script res://tools/shots_auto.gd -- dossier

var main: Control
var folder: String = "build/shots"
var count: int = 0
var past: Array = []


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_auto.save"
	seed(4)
	_run()


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var world: World = World.new()
	world.setup(4)
	for i in int(Data.balance.world.burn_in_years) * 52:
		world.tick()
	_become(world, 0)
	main.career.cards.clear()
	await _shot("premiere_carriere")
	main.career.player.wins = 2
	main.show_camp()
	await _shot("presentation")
	main._modal.queue_free()
	main.career.auto.launch()
	main.career.auto.chance = 95
	await _shot("simple_attend")
	main.career.gear.fill(0)
	for i in Boxer.STAT_COUNT:
		main.career.player.stats[i] = main.career.stat_cap(i)
	await _shot("simple_attend_au_plafond")
	_become(main.career.world, 2)
	await _shot("annonce_entrainement")
	main._modal.queue_free()
	var career: Career = main.career
	await _shot("arret")
	career.auto.launch()
	career.auto.rest()
	main.screen.show_tab(1)
	await _shot("compte_a_rebours")
	career.auto.patient = true
	await _shot("entrainement_d_abord")
	career.auto.chance = 95
	await _shot("aucune_affiche")
	career.auto.patient = false
	career.recovery = 74.0
	career.auto.chance = 40
	await _shot("recuperation")
	main.open_auto_settings()
	await _shot("reglages")
	main._modal.queue_free()
	career.recovery = 0.0
	career.auto.wait = 0.0
	await process_frame
	await process_frame
	main.screen._skip()
	await process_frame
	if not main.screen._view._done:
		main.screen._skip()
	await create_timer(1.2).timeout
	await _shot("resume")
	main.screen.closed.emit()
	career.auto.pause()
	career.cards.clear()
	for entry: Dictionary in Data.life.events.slice(0, 3):
		Life._tell(career, entry, Life._apply(career, entry))
	main.show_camp()
	await _shot("cartes")
	_become(main.career.world, 4)
	await _shot("annonce_achats")
	main._modal.queue_free()
	main.career.auto.launch()
	main.career.auto.chance = 95
	await _shot("attend_les_achats")
	main.career.offers[0] = Specials.offer(main.career, Specials.foes("legend")[0])
	main.career.offers[0].chance = 0.99
	await _shot("attend_une_legende")
	main.toggle_settings()
	await _shot("reglages_du_jeu")
	main.open_trouble()
	await _shot("souci")
	DirAccess.remove_absolute(SaveGame.path)
	quit()


## Le même monde, avec un boxeur précédé de tant de retraités.
func _become(world: World, retired: int) -> void:
	if main.career != null:
		world.retire(main.career.player)
	past.clear()
	for i in retired:
		past.append({"name": "Émile Ancien", "record": "40 V - 12 D (21 KO)", "age": 35, "best_nation": 3, "best_world": 90,
			"titles": {"nation": 1, "continent": 0, "world": 0}, "nemesis": {}, "look": {"hair": 1, "face": 1, "shorts": 1, "color": 0}})
	var auto: AutoMode = main.career.auto if main.career != null else null
	main.career = Career.start(world, {"first_name": "Gaspard", "last_name": "Poulain", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}}, 0.0, past.duplicate(), auto)
	main.show_camp()


func _shot(label: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/auto%02d_%s.png" % [folder, count, label])
	count += 1
