extends SceneTree
## Captures de la gazette, des cartes d'événement, de la salle des trophées et de la lignée :
## xvfb-run -a godot --path . --script res://tools/shots_life.gd -- dossier

var main: Control
var folder: String = "build/shots"
var count: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_vie.save"
	seed(4)
	_run()


func _run() -> void:
	await _props()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._prepare_world()
	for i in main._warmup_left:
		main._world.tick()
	main._warmup_left = 0
	main.start_career({"first_name": "Gaspard-Emmanuel", "last_name": "Vandenbroucke", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 1, "shorts": 1, "color": 0}})
	main.screen.close()
	main.screen.show_tab(3)
	await _shot("gazette_debut")
	await _trophies("debut")
	# Deux vraies carrières, pour une lignée qui a du vécu.
	for heir: Array in [["Ernest", "Bobine", 2], ["Anatole", "Vandenbroucke", 4]]:
		_live(39.0)
		main.retire()
		await _shot("retraite_%s" % heir[0].to_lower())
		main.screen.next_requested.emit()
		await _shot("creation_%s" % heir[0].to_lower())
		main.start_career({"first_name": heir[0], "last_name": heir[1], "country": 0, "style": 1,
			"look": {"hair": heir[2], "face": 2, "shorts": 0, "color": 0}})
		main.screen.close()
		await _shot("camp_%s" % heir[0].to_lower())
	_live(30.0)
	var career: Career = main.career
	career.recovery = 0.0
	career.shift = 0.0
	main.show_camp()
	main.screen.show_tab(3)
	for rubric: String in NewsTab.RUBRICS:
		main.screen._body.get_child(0).select(rubric)
		await _shot("gazette_%s" % rubric)
	await _trophies("lignee")
	main.screen.show_tab(4)
	main.screen._body.get_child(0).select(TrophyTab.DIARY, 0)
	await _shot("carnet_ancien")
	# La carte la plus bavarde de chaque sorte.
	career.money = 9000
	var wordy: Array = Data.life.events.duplicate()
	wordy.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.text.length() + a.title.length() > b.text.length() + b.title.length())
	for entry: Dictionary in wordy.slice(0, 3):
		career.cards.clear()
		career.recovery = 60.0
		Life._tell(career, entry, Life._apply(career, entry))
		main.show_camp("Paie : +2 200 €")
		await _shot("carte_%s" % entry.id)
	career.cards.clear()
	Life._show(career, {"art": "coupe", "title": "Roi du pays", "text": "Gagner le titre national.", "effect": "", "trophy": true})
	Life._show(career, {"art": "coupe", "title": "Autre", "text": "", "effect": "", "trophy": true})
	main.show_camp()
	await _shot("carte_trophee")
	DirAccess.remove_absolute(SaveGame.path)
	quit()


## Joue vite et bien jusqu'à cet âge.
func _live(until: float) -> void:
	var bot: Bot = Bot.new()
	bot.strategy = "expert"
	bot.career = main.career
	while not main.career.is_finished() and main.career.age() < until:
		bot.play_step()


func _trophies(label: String) -> void:
	main.screen.show_tab(4)
	for page in 3:
		main.screen._body.get_child(0).select(page)
		await _shot("trophees_%s_%d" % [label, page])


## Tous les objets dessinés sur une planche.
func _props() -> void:
	var colors: Poster = Poster.palette()
	var grid: GridContainer = GridContainer.new()
	grid.columns = 8
	root.add_child(grid)
	var names: Dictionary = {}
	for entry: Dictionary in Data.life.events + Data.life.milestones:
		names[entry.art] = true
	for shape: String in Data.life.shapes:
		names[shape] = true
	for prop: String in names:
		grid.add_child(PropArt.create(colors, prop, Vector2(150, 150)))
	for shape: String in Data.life.shapes:
		grid.add_child(PropArt.create(colors, shape, Vector2(150, 150), true))
	await _shot("objets")
	grid.free()


func _shot(label: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [folder, count, label])
	count += 1
