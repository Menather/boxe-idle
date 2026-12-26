extends SceneTree
## Captures de tous les écrans sur téléphone, debout puis couché :
## xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_phone.gd -- dossier [forme]
## forme : debout, petit, couche ou bas ; sans elle, les quatre.

const SHAPES: Dictionary = {"debout": Vector2i(412, 860), "petit": Vector2i(360, 640), "couche": Vector2i(844, 390), "bas": Vector2i(667, 331)}

var main: Control
var folder: String = "build/shots"
var shape: String = ""


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_telephone.save"
	Phone.forced = true
	_run(args[1] if args.size() > 1 else "")


func _run(only: String) -> void:
	await process_frame
	for name_: String in SHAPES:
		if only == "" or only == name_:
			await _tour(name_)
	if SaveGame.exists():
		DirAccess.remove_absolute(SaveGame.path)
	quit()


func _tour(name_: String) -> void:
	seed(4)
	shape = name_
	if SaveGame.exists():
		DirAccess.remove_absolute(SaveGame.path)
	root.size = SHAPES[name_]
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _shot("titre")
	main.toggle_settings()
	await _shot("reglages")
	main._modal.queue_free()
	main.screen.new_requested.emit()
	await _shot("creation")
	main.screen._country_button.pressed.emit()
	await _wait(0.2)
	await _shot("pays")
	main._modal.queue_free()
	while main.screen.progress < 1.0:
		await process_frame
	main.start_career({"first_name": "Maximilien", "last_name": "Vandenberghe", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}})
	for i in 4:
		await _wait(1.6)
		await _shot("histoire_%d" % i)
		main.screen.advance()
		main.screen.advance()
	main.screen.close()
	var career: Career = main.career
	career.auto.told = 9
	await _wait(0.4)
	await _shot("camp")
	Life._show(career, Data.life.events[0].merged({"trophy": false, "effect": "+120 €", "art": Data.life.events[0].art, "title": Data.life.events[0].title, "text": Data.life.events[0].text}))
	await _wait(0.3)
	await _shot("camp_carte")
	career.cards.clear()
	if main.screen._card != null:
		main.screen._clear_card()
	career.money = 12345
	career.live(3000)
	for i in 3:
		career.buy(i)
	for i in Boxer.STAT_COUNT:
		main.screen.show_tab(0)
	main.screen.announce(Lang.t("Popularité en hausse : %s !") % career.popularity_name())
	main.open_auto_settings("fights")
	await _shot("auto")
	main._modal.queue_free()
	await process_frame
	main.open_auto_settings()
	await _shot("auto_reglages")
	main._modal.queue_free()
	for i in range(1, 5):
		main.screen.show_tab(i)
		await _wait(0.2)
		await _shot("onglet_%d" % i)
	main.screen.show_tab(4)
	main.screen._body.get_child(0).select(1)
	await _shot("lignee")
	career._note_meeting(career.offers[0].boxer, false, true, false)
	main.screen.show_tab(2)
	for scope: int in [2, 3]:
		main.screen._body.get_child(0).select(scope)
		await _shot("classement_%d" % scope)
	main.screen._body.get_child(0).select(0, true)
	await _shot("palmares")
	# Un titre en jeu : le face-à-face, le combat, puis la fête.
	var offer: Dictionary = career.offers[0]
	offer.belt = career.world.belts_for(career.player)[0]
	offer.holder = 1
	offer.fair = false
	career.player.reputation = 78.0
	offer.boxer.reputation = 70.0
	main.start_fight(offer)
	await _wait(1.2)
	await _shot("face_a_face")
	if main.screen._versus != null:
		main.screen._skip()
	var view: FightView = main.screen._view
	await _wait(0.6)
	await _shot("combat_intro")
	for i in 3:
		view.speed = 20.0
		await _wait(0.33)
		view.speed = 1.0
		await _wait(0.3)
		await _shot("combat_%d" % i)
	view._down[1] = {"at": view.clock, "up": false}
	await _wait(0.9)
	await _shot("combat_tapis")
	view.skip()
	await _wait(0.2)
	await _shot("resume")
	main.screen.closed.emit()
	await _wait(0.3)
	await _shot("camp_apres")
	main.screen.show_tab(1)
	career.recovery = 0.0
	main.screen.work_requested.emit()
	await _wait(0.4)
	await _shot("travail")
	career.player.birth_week = career.world.week - 35 * 52
	main.screen.show_tab(0)
	await _wait(0.2)
	await _shot("camp_35ans")
	main.retire()
	await _shot("retraite")
	main.queue_free()
	await process_frame


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(what: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [folder, shape, what])
