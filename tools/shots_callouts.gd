extends SceneTree
## Provoquer un boxeur : classement, panneau, réponses et combat obtenu, PC puis téléphone :
## xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_callouts.gd -- build/shots [pc, debout, petit, couche ou bas] --lang=fr

const SHAPES: Dictionary = {"pc": Vector2i(1280, 720), "debout": Vector2i(412, 860), "petit": Vector2i(360, 640), "couche": Vector2i(844, 390), "bas": Vector2i(667, 331)}

var main: Control
var folder: String = "build/shots"
var shape: String = ""


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_provoquer.save"
	_run(args[1] if args.size() > 1 else "")


func _run(only: String) -> void:
	# Rien à dessiner pendant que le monde se prépare et que le temps passe.
	RenderingServer.render_loop_enabled = false
	await process_frame
	var world: World = World.new()
	world.setup(4)
	for i in 260:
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
	career.welcomed = true
	var holder: Boxer = world.by_id[world.belts[world.belts_for(career.player)[0]].holder]
	# Quelques années de métier : presque du niveau du champion, pas encore prétendant.
	career.player.stats.fill(holder.level() - 1.0)
	career.gear.fill(17)
	career.player.points = world.nation_ranking[0][11].points + 1.0
	career.player.reputation = 62.0
	career.player.wins = 23
	career.player.losses = 9
	world.refresh()
	for foe: Boxer in [world.nation_ranking[0][3], world.nation_ranking[0][8]]:
		career._note_meeting(foe, false, true, false)
	career.refresh_offers()
	main.show_camp()
	main.screen.show_tab(2)
	await _shot("classement")
	main.screen._body.get_child(0).select(3)
	await _shot("rivaux")
	main.screen._body.get_child(0).select(0)
	main.open_callout(holder)
	await _shot("panneau_champion")
	main.open_callout(world.by_id[world.belts[0].holder])
	await _shot("panneau_impossible")
	career.call_week = world.week
	main.open_callout(holder, {"accepted": false, "line": Callouts.data.refusals.champion[0]})
	await _shot("refus")
	main.open_callout(holder, {"accepted": true, "line": Callouts.data.accepts[2]})
	await _shot("accord")
	main._modal.free()
	await _shot("attente")
	Callouts._sign(career, holder, world.week + int(Callouts.data.stands_weeks))
	main.show_fights()
	await _shot("combats")
	main.queue_free()
	await process_frame


func _shot(label: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [folder, shape, label])
	RenderingServer.render_loop_enabled = false
