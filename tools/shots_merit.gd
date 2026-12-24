extends SceneTree
## Captures du bonus de retraite selon le palier atteint : bouton du camp, lignée, adieux, création.
## xvfb-run -a godot --path . --script res://tools/shots_merit.gd -- dossier [debout ou petit] [--lang=en]

const PHONES: Dictionary = {"debout": Vector2i(412, 860), "petit": Vector2i(360, 640)}
## Record de la lignée, palier du boxeur.
const CASES: Array = [[0, 1], [2, 2], [4, 2]]

var main: Control
var folder: String = "build/shots"


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_merite.save"
	Phone.forced = args.size() > 1
	seed(4)
	_run(args[1] if args.size() > 1 else "")


func _run(phone: String) -> void:
	await process_frame
	if phone != "":
		root.size = PHONES[phone]
		await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._prepare_world()
	for i in main._warmup_left:
		main._world.tick()
	main._warmup_left = 0
	var identity: Dictionary = {"first_name": "Gaspard-Emmanuel", "last_name": "Vandenbroucke", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 1, "shorts": 1, "color": 0}}
	main.start_career(identity)
	for row: Array in CASES:
		main.screen.close()
		var career: Career = main.career
		career.auto.told = 9
		career.cards.clear()
		career.best_merit = row[1]
		for entry: Dictionary in career.lineage:
			entry.merit = row[0]
		career.player.birth_week = career.world.week - 35 * 52
		main.show_camp()
		await _shot("camp_%d_%d" % row)
		main.screen.show_tab(4)
		main.screen._body.get_child(0).select(TrophyTab.FAMILY)
		await _shot("lignee_%d_%d" % row)
		main.retire()
		await _shot("retraite_%d_%d" % row)
		main.screen.next_requested.emit()
		await _shot("creation_%d_%d" % row)
		main.start_career(identity)
	DirAccess.remove_absolute(SaveGame.path)
	quit()


func _shot(label: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, label])
