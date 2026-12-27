extends SceneTree
## Captures du guide en ligne (`guide/img/`), à refaire quand un écran montré a changé :
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 --script res://tools/shots_guide.gd -- build/captures --lang=fr
## Puis `python3 tools/make_guide.py --images build/captures fr`. Lancer sur le code de la version sortie.
## Images publiques : ni outils de test, ni invités.

const HEIRS: Array[Dictionary] = [
	{"first_name": "Gaspard", "last_name": "Poulain", "country": 0, "style": 0, "look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}},
	{"first_name": "Ernest", "last_name": "Bobine", "country": 0, "style": 2, "look": {"hair": 2, "face": 1, "shorts": 1, "color": 2, "tone": 3}},
]

var main: Control
var folder: String = "build/captures"


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_guide_%s.save" % Lang.code
	if SaveGame.exists():
		DirAccess.remove_absolute(SaveGame.path)
	Data.workshop = false
	Data.names.guests = []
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
	main.show_create()
	await _shot("creation")
	_begin(0)
	_live(22.0)
	main.career.train(1)
	main.show_camp()
	await _wait(0.9)
	await _shot("entrainement")
	main.screen.show_tab(1)
	await _shot("combats")
	main.screen.show_tab(CampScreen.SPONSORS)
	await _shot("sponsors")
	main.screen.show_tab(2)
	await _shot("classement")
	main.start_fight(main.career.offers[main.career.offers.size() / 2])
	if main.screen._versus != null:
		main.screen._skip()
	var view: FightView = main.screen._view
	while view.clock < view.result.duration * 0.4:
		view._process(0.05)
	await _shot("combat")
	view.skip()
	main.screen.closed.emit()
	main.career.cards.clear()
	main.show_camp()
	main.open_auto_settings()
	await _shot("auto")
	main._modal.queue_free()
	_live(35.0)
	main.retire()
	await _shot("retraite")
	main.show_create()
	_begin(1)
	_live(26.0)
	main.show_camp()
	main.screen.show_tab(4)
	await _shot("trophees")
	DirAccess.remove_absolute(SaveGame.path)
	quit()


func _begin(who: int) -> void:
	main.start_career(HEIRS[who])
	main.screen.close()


## Joue vite et bien jusqu'à cet âge, puis attend que plus rien n'encombre l'écran.
func _live(until: float) -> void:
	var bot: Bot = Bot.new()
	bot.strategy = "expert"
	bot.career = main.career
	while not main.career.is_finished() and main.career.age() < until:
		bot.play_step()
	main.career.recovery = 0.0
	main.career.shift = 0.0
	main.career.cards.clear()
	main.career.auto.told = 9
	main.career.refresh_offers()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(label: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, label])
