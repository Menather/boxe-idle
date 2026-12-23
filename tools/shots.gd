extends SceneTree
## Captures de tous les écrans, à regarder avant chaque PR :
## xvfb-run -a godot --path . --script res://tools/shots.gd -- dossier

var main: Control
var folder: String = "build/shots"
var count: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures.save"
	if SaveGame.exists():
		DirAccess.remove_absolute(SaveGame.path)
	seed(4)
	_run()


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _shot("titre")
	main.screen.new_requested.emit()
	await _shot("creation")
	main.screen.identity.look = {"hair": 1, "face": 1, "shorts": 1, "color": 0}
	while main.screen.progress < 1.0:
		await process_frame
	main.start_career({"first_name": "Gaspard", "last_name": "Poulain", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}})
	await _wait(1.0)
	await _shot("histoire")
	main.screen.close()
	var career: Career = main.career
	for i in 5:
		await _wait(0.45)
		await _shot("force1_%d" % i)
	career.train(1)
	main.screen.show_tab(0)
	for i in 3:
		await _wait(0.4)
		await _shot("vitesse1_%d" % i)
	main.screen.show_tab(1)
	await _shot("combats")
	main.start_fight(career.offers[0])
	await _wait(0.6)
	await _shot("combat_intro")
	var view: FightView = main.screen._view
	for i in 7:
		view.speed = 20.0
		await _wait(0.33)
		view.speed = 1.0
		await _wait(0.3)
		await _shot("combat_%d" % i)
	# Un coup au tapis et un résumé, quel que soit le hasard du combat.
	view._down[1] = {"at": view.clock, "up": false}
	await _wait(0.9)
	await _shot("combat_tapis")
	view.skip()
	await _shot("resume")
	main.screen.closed.emit()
	await _shot("camp_apres_combat")
	main.screen.show_tab(1)
	await _shot("combats_apres")
	# La suite se passe au camp.
	main._tab = 0
	career.money = 20000
	career.live(3000)
	while career.tier(0) < 2 and career.buy(0):
		pass
	career.train(0)
	main.show_camp()
	for i in 5:
		await _wait(0.32)
		await _shot("force2_%d" % i)
	while career.tier(1) < 2 and career.buy(1):
		pass
	career.train(1)
	main.show_camp("Pendant ton absence : +12 en vitesse")
	for i in 4:
		await _wait(0.27)
		await _shot("vitesse2_%d" % i)
	# Un palier par stat, pour vérifier que les encres ne changent pas.
	career.money = 1e6
	for stat in range(2, 6):
		while career.tier(stat) < stat + 1:
			career.buy(stat)
		career.player.stats[stat] = career.stat_cap(stat) - 1.5
		career.train(stat)
		main.show_camp()
		await _wait(0.5)
		await _shot("camp_%s_palier%d" % [Data.stat_ids[stat], stat + 1])
	# Une stat au plafond choisie à la main, puis tout au plafond.
	career.train(3)
	career.player.stats[3] = career.stat_cap(3)
	career.train(3)
	main.show_camp()
	await _wait(0.5)
	await _shot("camp_plafond_choisi")
	career.live(36000.0)
	await _wait(0.5)
	await _shot("camp_plafond_partout")
	career.money = 12500
	career.recovery = 95.0
	main.screen.show_tab(2)
	await _wait(0.3)
	await _shot("classement")
	main.screen.show_tab(3)
	await _shot("actus")
	main.screen.show_tab(1)
	await _shot("combats_recup")
	career.recovery = 0.0
	career.gear[0] = 1
	main.screen.announce("")
	main.screen.show_tab(1)
	await _shot("combats_travail")
	main.screen.work_requested.emit()
	for i in 5:
		await _wait(0.75)
		await _shot("travail_%d" % i)
	for i in Data.work.jobs.size():
		career.shifts = int(Data.work.jobs[i].shifts)
		main.screen._view.clock = 1.4
		await _wait(0.1)
		await _shot("charge_%d" % i)
	career.shifts = 0
	main.screen.show_tab(1)
	await _shot("combats_au_travail")
	main.screen.show_tab(0)
	career.live(career.shift)
	await _shot("paie")
	career.player.birth_week = career.world.week - 35 * 52
	main.screen.show_tab(0)
	await _shot("camp_35ans")
	main.retire()
	await _shot("retraite")
	# L'élève, après douze retraites : le cas où les nombres sont les plus longs.
	main.screen.next_requested.emit()
	await _shot("creation_prestige")
	var past: Array = main._lineage
	for prestige: int in [1, 12]:
		main._lineage = []
		for i in prestige:
			main._lineage.append(past[0])
		if main._world == null:
			main._world = main.career.world
			main._world.retire(main.career.player)
			main._world.refresh()
		main.start_career({"first_name": "Gaspard-Emmanuel", "last_name": "Vandenbroucke", "country": 0, "style": 0,
			"look": {"hair": 2, "face": 0, "shorts": 0, "color": 0}})
		main.screen.close()
		if prestige > 1:
			main.career.gear.fill(29)
			main.career.live(360000.0)
			main.career.player.birth_week = main.career.world.week - 35 * 52
			main.show_camp()
		await _wait(0.4)
		await _shot("camp_prestige_%d" % prestige)
		main.screen.show_tab(1)
		await _shot("combats_prestige_%d" % prestige)
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(label: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [folder, count, label])
	count += 1
