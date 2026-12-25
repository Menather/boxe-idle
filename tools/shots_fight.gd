extends SceneTree
## Captures du combat seul, sans passer par une carrière : blessures par tranche de PV, puis
## salles de l'inconnu à la vedette.
## xvfb-run -a godot --path . --script res://tools/shots_fight.gd -- dossier

const STEPS: Array[float] = [0.0, 0.15, 0.3, 0.45, 0.55, 0.7, 0.85, 1.0]
## Réputations des deux boxeurs.
const HALLS: Array[Array] = [[0, 0], [8, 5], [30, 25], [55, 10], [8, 85], [100, 95]]

var folder: String = "build/shots"


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	seed(4)
	_run()


func _run() -> void:
	var sheet: Control = Control.new()
	sheet.material = Press.material()
	sheet.draw.connect(_draw_wounds.bind(sheet))
	root.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _shot("blessures")
	sheet.queue_free()
	for hall: Array in HALLS:
		await _hall(hall)
	quit()


func _draw_wounds(sheet: Control) -> void:
	var colors: Poster = Poster.palette()
	sheet.draw_rect(Rect2(0, 0, 1280, 720), colors.second.lightened(0.3))
	for i in STEPS.size():
		for foe in 2:
			var look: Dictionary = {"hair": i % 6, "face": i % 4, "shorts": 0, "color": foe, "skin": foe, "wounds": {"face": STEPS[i], "body": STEPS[i]}}
			var pose: Dictionary = Figure.pose("")
			Figure.draw(sheet, Vector2(75 + i * 160, 470 + foe * 350), 1.42, 1.0, pose, look, colors)


func _hall(hall: Array) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8
	var view: FightView = FightView.new()
	for i in 2:
		var b: Boxer = Boxer.new()
		b.id = i + 40
		b.first_name = ["Gaspard", "Norbert"][i]
		b.last_name = ["Poulain", "Vigile"][i]
		b.stats.fill(40)
		view.fighters.append(b)
		view.looks.append({"hair": 1 + i * 3, "face": i, "shorts": 1, "color": i, "skin": i})
	view.colors = Poster.palette()
	view.fame = [hall[0], hall[1]]
	view.headline = "Que le meilleur gagne"
	view.result = FightEngine.simulate(view.fighters[0], view.fighters[1], 6, rng)
	view.coaches = [{"look": StoryScreen.data.rocco.look, "lines": RingCorners.data.own.rocco}, RingCorners.data.coaches[HALLS.find(hall)]]
	view.reserve_left = 328.0
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(view)
	for at: float in [0.0, 0.25, 0.6, 0.95, 1.02]:
		# Avance rapide par petits pas, pour que le public vive comme dans un vrai combat.
		while view.clock < view.result.duration * at:
			view._process(0.05)
		view.call_order(["normal", "careful", "knockout"][int(at * 4.0) % 3])
		view.corners.say(1)
		for i in 6:
			view._process(0.05)
		await _shot("salle_%d_%d_%d" % [hall[0], hall[1], at * 100])
	view.queue_free()


func _shot(label: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, label])
