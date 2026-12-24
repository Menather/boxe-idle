extends SceneTree
## Captures des classements, ceintures, combats de titre et rivaux, sur un joueur avancé :
## xvfb-run -a godot --path . --script res://tools/shots_titles.gd -- dossier

var main: Control
var folder: String = "build/shots"
var count: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_titres.save"
	seed(4)
	_run()


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._prepare_world()
	for i in main._warmup_left:
		main._world.tick()
	main._warmup_left = 0
	main.start_career({"first_name": "Gaspard", "last_name": "Poulain", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}})
	main.screen.close()
	var career: Career = main.career
	main.screen.show_tab(2)
	await _tab(3)
	await _shot("rivaux_vide")
	# Quelques années de métier : assez fort pour le titre national, pas pour le reste.
	career.player.stats.fill(72)
	career.gear.fill(17)
	career.player.points = career.world.nation_ranking[0][2].points + 1.0
	career.player.reputation = 58.0
	career.world.refresh()
	var foes: Array = career.world.nation_ranking[0].slice(8, 12)
	for i in 4:
		for n in i + 1:
			career._note_meeting(foes[i], (n + i) % 2 == 1, i % 2 == 0, i == 3)
	career._follow_rivals()
	career._pass_weeks(12)
	career.refresh_offers()
	main.show_camp()
	main.screen.show_tab(2)
	for scope in 3:
		await _tab(scope)
		await _shot("classement_%d" % scope)
		await _tab(scope, true)
		await _shot("palmares_%d" % scope)
	# L'outil de test : fourchettes et courbe.
	Data.workshop = true
	main.screen._body.get_child(0).kept.stats = true
	for scope: int in [0, 2]:
		await _tab(scope)
		await _shot("stats_%d" % scope)
	main.screen._body.get_child(0).kept.stats = false
	Data.workshop = false
	await _tab(3)
	await _shot("rivaux")
	main.screen.show_tab(3)
	await _shot("gazette")
	main.screen.show_tab(1)
	await _shot("affiches")
	var foe: Boxer = foes[0]
	main.start_fight(_offer(foe, -1))
	await _wait(1.6)
	await _shot("face_a_face_rival")
	main.screen._skip()
	await _shot("intro_rival")
	main.screen._skip()
	await _shot("resume_rival")
	for i in 3:
		var index: int = career.world.belts_for(career.player)[i]
		# Assez fort pour gagner à coup sûr, mais pas encore n° 1 de son pays au premier titre.
		career.player.stats.fill(150)
		career.player.points = 9000.0 if i > 0 else career.world.nation_ranking[0][4].points
		career.world.refresh()
		var holder: Boxer = career.world.by_id.get(career.world.belts[index].holder)
		if holder == null:
			holder = career.world.contenders(index, 1)[0]
		career.recovery = 0.0
		main.show_camp()
		main.start_fight(_offer(holder, index))
		await _wait(1.6)
		await _shot("face_a_face_titre_%d" % i)
		main.screen._skip()
		main.screen._skip()
		await _shot("resume_titre_%d" % i)
	career.recovery = 0.0
	career.refresh_offers()
	main.show_camp()
	main.screen.show_tab(1)
	await _shot("defense")
	main.show_camp(main._popularity_news(0))
	await _shot("popularite_en_hausse")
	main.screen.show_tab(2)
	await _tab(2, true)
	await _shot("palmares_champion")
	main.retire()
	await _shot("retraite")
	DirAccess.remove_absolute(SaveGame.path)
	quit()


func _offer(foe: Boxer, belt: int) -> Dictionary:
	return {"boxer": foe, "chance": 0.5, "belt": belt, "holder": 1 if belt >= 0 and foe.belt == belt else -1, "fair": false,
		"purse": 900.0, "purse_loss": 100.0, "weeks": 7, "risk": 1, "rival": main.career.is_rival(foe.id)}


func _tab(scope: int, history: bool = false) -> void:
	main.screen._body.get_child(0).select(scope, history)
	await process_frame
	await process_frame


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(label: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [folder, count, label])
	count += 1
