extends SceneTree
## Cinq captures de promotion en 1280 × 720, sans outils de test ni invités :
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tools/shots_promo.gd -- dossier --lang=en

var folder: String = "build/promo"
var main: Control


func _initialize() -> void:
	if Lang.args().size() > 0:
		folder = Lang.args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://promo.save"
	WordPanel.path = "user://promo_mot.txt"
	WhatsNew.path = "user://promo_nouveautes.txt"
	Data.workshop = false
	Data.names.guests = []
	seed(4)
	_run()


func _run() -> void:
	await process_frame
	var world: World = World.new()
	world.setup(4)
	for i in 104:
		world.tick()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var career: Career = Career.start(world, {"first_name": "Gaspard", "last_name": "Poulain", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}}, 0.0, [])
	career.arrival = false
	career.auto.told = 9
	main.career = career
	# Une vraie carrière, jouée vite, pour des chiffres et un matériel crédibles.
	var bot: Bot = Bot.new()
	bot.strategy = "expert"
	bot.career = career
	while career.gear[0] < 2 and not career.is_finished():
		bot.play_step()
	_rest(career)
	career.train(0)
	main.show_camp()
	for i in 8:
		await _wait(0.13)
		await _shot("entrainement-sac-de-patates-%d" % i)
	while career.age() < 26.0 and not career.is_finished():
		bot.play_step()
	_rest(career)
	Sponsors.scout(career)
	if career.deal.is_empty():
		Sponsors.sign(career, "raclette")
	main.show_camp()
	main.screen.show_tab(CampScreen.SPONSORS)
	await _shot("sponsors")
	var foe: Boxer = _champion(career)
	career.player.reputation = maxf(career.player.reputation, 72.0)
	foe.reputation = maxf(foe.reputation, 66.0)
	_title_fight(career, foe)
	var card: PressConference = main.screen._versus
	card.set_process(false)
	for at: float in [1.4, 3.2, 5.6]:
		while card.clock < at:
			card._process(1.0 / 30.0)
			card._view._process(1.0 / 30.0)
		await _shot("conference-de-presse-%s" % at)
	var fight: FightScreen = main.screen
	card.set_process(true)
	fight._skip()
	while fight._versus != null:
		await process_frame
	fight._view.set_process(false)
	var step: int = 0
	while fight._view.clock < fight._view.result.duration:
		var was: float = fight._view._impact.get("at", -9.0)
		fight._view._process(1.0 / 30.0)
		var hit: Dictionary = fight._view._impact
		if fight._view.clock > 12.0 and not hit.is_empty() and hit.big and was < fight._view.clock - 0.1 and fight._view.clock - was < 0.14 and step < 6:
			await _shot("combat-%d" % step)
			step += 1
	fight._view.set_process(true)
	fight._view.skip()
	await process_frame
	print("TITRE ", fight.outcome.title)
	(await TitlePoster.of_fight(career, fight.outcome, fight._view.battered(0)).print_out(root)).save_png(folder + "/affiche-seule.png")
	fight._share()
	await _wait(1.0)
	await _shot("affiche-de-carriere")
	for path: String in [SaveGame.path, WordPanel.path, WhatsNew.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	quit()


## Le tenant du titre national, ou son premier prétendant.
func _champion(career: Career) -> Boxer:
	var belt: int = career.world.belts_for(career.player)[0]
	var foe: Boxer = career.world.by_id.get(career.world.belts[belt].holder)
	if foe == null or foe.is_player:
		foe = career.world.contenders(belt, 2).filter(func(b: Boxer) -> bool: return not b.is_player)[0]
	return foe


## Le combat de titre, gagné : la suite montre l'affiche du champion.
func _title_fight(career: Career, foe: Boxer) -> void:
	for i in Boxer.STAT_COUNT:
		career.player.stats[i] = maxf(career.player.stats[i], foe.stats[i])
	var belt: int = career.world.belts_for(career.player)[0]
	var offer: Dictionary = {"boxer": foe, "chance": 0.55, "belt": belt, "holder": 1 if foe.belt == belt else 0, "fair": false,
		"purse": 24000.0, "purse_loss": 3600.0, "weeks": 10, "risk": 2, "rival": career.is_rival(foe.id)}
	for s in 3000:
		career.world.rng.seed = s
		career.enter(offer)
		var r: FightEngine.Result = career.bout.result
		career.bout = {}
		if r.winner == 0 and r.method == "ko":
			career.world.rng.seed = s
			break
	main.show_camp()
	main.start_fight(offer)


## Plus rien en attente à l'écran : ni imprévu, ni récupération.
func _rest(career: Career) -> void:
	career.recovery = 0.0
	career.shift = 0.0
	career.cards.clear()
	career.refresh_offers()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(what: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, what])
