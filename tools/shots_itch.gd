extends SceneTree
## Captures de la page itch.io, en 1920 × 1080, sur une lignée qui a vraiment boxé :
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 --script res://tools/shots_itch.gd -- dossier [graine]
## Ni outils de test, ni invités (`guests` de data/names.json) : ces images sont publiques.

const HEIRS: Array[Dictionary] = [
	{"first_name": "Gaspard", "last_name": "Poulain", "country": 0, "style": 0, "look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}},
	{"first_name": "Ernest", "last_name": "Bobine", "country": 0, "style": 2, "look": {"hair": 2, "face": 1, "shorts": 1, "color": 2, "tone": 3}},
	{"first_name": "Anatole", "last_name": "Poulain", "country": 0, "style": 1, "look": {"hair": 4, "face": 2, "shorts": 0, "color": 4, "tone": 1}},
	{"first_name": "Marcel", "last_name": "Lachaise", "country": 0, "style": 3, "look": {"hair": 3, "face": 3, "shorts": 1, "color": 1, "tone": 5}},
	{"first_name": "Gaspard", "last_name": "Bobine", "country": 0, "style": 0, "look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}},
]

var main: Control
var folder: String = "build/itch"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures_itch.save"
	if SaveGame.exists():
		DirAccess.remove_absolute(SaveGame.path)
	Data.balance.test.enabled = false
	Data.names.guests = []
	seed(int(args[1]) if args.size() > 1 else 4)
	_run()


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._prepare_world()
	for i in main._warmup_left:
		main._world.tick()
	main._warmup_left = 0
	main.start_career(HEIRS[0])
	await _story()
	main.screen.close()
	await _train("camp_debut", 0)
	for i in range(1, HEIRS.size()):
		_live(38.0)
		main.retire()
		main.screen.next_requested.emit()
		if i == 1:
			await _wait(0.4)
			await _shot("creation")
		main.start_career(HEIRS[i])
		main.screen.close()
		if i == 1:
			# En pleine carrière : du matériel à acheter et de vrais choix de combats.
			_live(23.0)
			_rest()
			await _train("milieu_vitesse", 1)
			await _train("milieu_encaissement", 5)
			main.screen.show_tab(1)
			await _shot("combats")
	_live(27.0)
	_rest()
	await _train("camp_endurance", 2)
	main.screen.show_tab(3)
	await _shot("gazette")
	main.screen.show_tab(4)
	main.screen._body.get_child(0).select(1)
	await _shot("trophees")
	await _title_fight()
	DirAccess.remove_absolute(SaveGame.path)
	quit()


func _story() -> void:
	for i in StoryScreen.data.scenes[StoryScreen.data.scenes.keys()[0]].size() - 1:
		await _wait(0.6)
		main.screen._shown = 999.0
		await _shot("histoire_%02d" % i)
		main.screen.advance()


func _train(label: String, stat: int) -> void:
	main.career.train(stat)
	main.show_camp()
	for i in 3:
		await _wait(0.45)
		await _shot("%s_%d" % [label, i])


## Le championnat du monde, salle comble.
func _title_fight() -> void:
	var career: Career = main.career
	var belt: int = career.world.belts_for(career.player)[2]
	var foe: Boxer = career.world.by_id.get(career.world.belts[belt].holder)
	if foe == null or foe.is_player:
		foe = career.world.contenders(belt, 2).filter(func(b: Boxer) -> bool: return not b.is_player)[0]
	career.player.reputation = 95.0
	career.player.stats.fill(110)
	main.start_fight({"boxer": foe, "chance": 0.55, "belt": belt, "holder": 1 if foe.belt == belt else 0, "fair": false,
		"purse": 900000.0, "purse_loss": 135000.0, "weeks": 10, "risk": 2, "rival": career.is_rival(foe.id)})
	await _wait(1.6)
	await _shot("face_a_face")
	main.screen._skip()
	var view: FightView = main.screen._view
	for at in range(1, 13):
		while view.clock < view.result.duration * at / 13.0:
			view._process(0.05)
		await _shot("championnat_%02d" % at)
	view.skip()
	await _wait(0.8)
	await _shot("titre_mondial")


## Joue vite et bien jusqu'à cet âge.
func _live(until: float) -> void:
	var bot: Bot = Bot.new()
	bot.strategy = "expert"
	bot.career = main.career
	while not main.career.is_finished() and main.career.age() < until:
		bot.play_step()


## Plus rien en attente à l'écran : ni imprévu, ni récupération.
func _rest() -> void:
	main.career.recovery = 0.0
	main.career.shift = 0.0
	main.career.cards.clear()
	main.career.refresh_offers()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(label: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, label])
