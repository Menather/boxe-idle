extends SceneTree
## Galas, légendes et surnoms, PC et téléphone (rapide) :
## xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --script res://tools/shots_specials.gd -- dossier [planche, premier, pc, debout ou couche] --lang=fr

const SHAPES: Dictionary = {"pc": Vector2i(1280, 720), "debout": Vector2i(412, 860), "couche": Vector2i(844, 390)}

var folder: String = "build/shots"


## Les six de la tête aux pieds, dans quatre poses, le dernier rang bien amoché.
class Sheet:
	extends Control
	var colors: Poster = Poster.palette()

	func _init() -> void:
		material = Press.material()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), colors.second.lerp(colors.paper, 0.5))
		var all: Array = Specials.foes("gala") + Specials.foes("legend")
		for row in 4:
			for i in all.size():
				var look: Dictionary = Specials.look(all[i])
				if row > 1:
					look.wounds = {"face": 0.9, "body": 0.8}
				Figure.draw(self, Vector2(130 + i * 205, 305 + row * 310), 0.86, -1.0, Figure.pose(["", "jab", "hit", "win"][row]), look, colors)


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_specials.save"
	_run(args[1] if args.size() > 1 else "")


func _run(only: String) -> void:
	await process_frame
	if only in ["", "planche"]:
		root.size = Vector2i(1280, 1280)
		root.content_scale_size = Vector2i(1280, 1280)
		var sheet: Sheet = Sheet.new()
		sheet.size = Vector2(1280, 1280)
		root.add_child(sheet)
		await _print("planche")
		sheet.queue_free()
		root.content_scale_size = Vector2i(1280, 720)
	var world: World = World.new()
	if only != "planche":
		world.setup(3)
	if only in ["", "premier"]:
		for shape: String in SHAPES:
			await _first(shape, world)
	for shape: String in SHAPES:
		if only == "" or only == shape:
			await _tour(shape, world)
	if SaveGame.exists():
		DirAccess.remove_absolute(SaveGame.path)
	quit()


## Le premier gala d'un débutant : son affiche, puis son bilan, perdu et gagné.
func _first(shape: String, world: World) -> void:
	Phone.forced = shape != "pc"
	root.size = SHAPES[shape]
	await process_frame
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var career: Career = Career.start(world, {"first_name": "Gaspard", "last_name": "Poulain", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}}, 0.0, [])
	main.career = career
	career.arrival = false
	career.auto.told = 9
	for id: String in Data.specials.gala.first.foes:
		for won: bool in [false, true]:
			career.cards.clear()
			career.welcomed = false
			career.refresh_offers()
			var offer: Dictionary = Specials.offer(career, Specials.find(id))
			career.offers.push_front(offer)
			main.show_camp()
			main.screen.show_tab(1)
			await _print("%s_premier_%s" % [shape, id])
			# Le résultat voulu, quoi que dise le hasard.
			offer.boxer.stats.fill(1.0 if won else 90.0)
			main.start_fight(offer)
			main.screen._skip()
			main.screen._skip()
			await _print("%s_premier_%s_%s" % [shape, id, "gagne" if won else "perdu"])
	main.queue_free()
	await process_frame


func _tour(shape: String, world: World) -> void:
	seed(5)
	Phone.forced = shape != "pc"
	root.size = SHAPES[shape]
	await process_frame
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var career: Career = Career.start(world, {"first_name": "Gaspard", "last_name": "Poulain", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}}, 0.0, [])
	main.career = career
	career.arrival = false
	career.auto.told = 9
	career.player.reputation = 60.0
	career.player.stats.fill(50.0)
	career.secrets["baron"] = true
	Life._tell(career, Data.life.nicknames[0])
	career.nickname = Data.life.nicknames[0].id
	main.show_camp()
	await _print("%s_surnom" % shape)
	career.cards.clear()
	for id: String in ["ours", "mamie", "baron"]:
		career.offers.push_front(Specials.offer(career, Specials.find(id)))
	main.show_camp()
	main.screen.show_tab(1)
	await _print("%s_affiches" % shape)
	for foe: Dictionary in Specials.foes("gala") + Specials.foes("legend"):
		career.recovery = 0.0
		career.cards.clear()
		main.show_camp()
		main.start_fight(Specials.offer(career, foe))
		var fight: FightScreen = main.screen
		await _wait(1.6)
		await _print("%s_%s_affiche" % [shape, foe.id])
		fight._skip()
		await _play(fight, 3.0)
		await _print("%s_%s_debut" % [shape, foe.id])
		if foe.has("weak"):
			for plan: String in ["careful", "knockout"]:
				fight._give_order("knockout" if foe.weak.order == "switch" else foe.weak.order)
			await _play(fight, 1.6)
			await _print("%s_%s_trouve" % [shape, foe.id])
		await _play(fight, 14.0)
		await _print("%s_%s_suite" % [shape, foe.id])
		fight._skip()
		await _print("%s_%s_bilan" % [shape, foe.id])
	main.queue_free()
	await process_frame


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _play(fight: FightScreen, seconds: float) -> void:
	var until: float = fight._view.clock + seconds
	while fight._view.clock < until and not fight._view._done:
		fight._view._process(0.05)


func _print(what: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/special_%s.png" % [folder, what])
