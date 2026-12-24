extends SceneTree
## La vieille salle à chaque génération, le travail, puis les humeurs de l'entraîneur :
## xvfb-run -a godot --path . --script res://tools/shots_corner.gd -- dossier

const CELL: Vector2 = Vector2(717, 654)
const LOOKS: Array[Dictionary] = [{"hair": 2, "face": 0, "shorts": 1, "color": 1, "tone": 6}, {"hair": 3, "face": 3, "shorts": 0, "color": 3, "tone": 1, "tint": 4},
	{"hair": 4, "face": 1, "shorts": 2, "color": 0, "tone": 3}, {"hair": 5, "face": 2, "shorts": 0, "color": 6, "tone": 7}, {"hair": 0, "face": 1, "shorts": 3, "color": 2, "tone": 4}]
const VOICES: Array[String] = ["rocco", "none", "nation", "continent", "world", "world"]

var folder: String = "build/shots"


func _initialize() -> void:
	if Lang.args().size() > 0:
		folder = Lang.args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	seed(4)
	_run()


func _run() -> void:
	await _sheet("salle", range(6).map(func(i: int) -> TrainingView: return _view("salle", 1, i, ["lost", "won"][i % 2])))
	await _sheet("salle_repos", range(6).map(func(i: int) -> TrainingView:
		var view: TrainingView = _view("salle", 1, 5 - i, "")
		# Un débutant déjà champion a la vitrine et les affiches de Rocco ensemble.
		view.belts = {} if i < 5 else {"nation": 1}
		return view))
	await _sheet("travail_coin", range(3).map(func(i: int) -> TrainingView: return _view("travail", i * 2, i, "work")))
	var moods: Array = []
	for i in 6:
		var view: TrainingView = _view(["force", "defense", "vitesse", "endurance", "endurance", "force"][i], [3, 2, 1, 4, 6, 3][i], [0, 1, 2, 3, 4, 5][i], "")
		if i < 3:
			view.corner._idle = 1e6
		else:
			view.corner.cheer()
			view.corner._joy_at -= 0.2
		moods.append(view)
	await _sheet("humeurs", moods)
	quit()


func _view(stat: String, tier: int, age: int, kind: String) -> TrainingView:
	var view: TrainingView = TrainingView.new()
	view.stat = stat
	view.tier = tier
	view.colors = Poster.palette()
	view.look = {"hair": 1, "face": 0, "shorts": 1, "color": 0}
	view.kin = LOOKS.slice(0, age)
	view.voice = VOICES[age]
	view.coach = StoryScreen.data.rocco.look if age == 0 else StoryScreen.retired(LOOKS[age - 1])
	view.belts = [{}, {}, {"nation": 1}, {"nation": 3, "continent": 1}, {"nation": 4, "continent": 2, "world": 1}, {"nation": 5, "continent": 3, "world": 7}][age]
	view.wounds = {"face": 0.55, "body": 0.4}
	view.margin = 154
	view.clock = 7.35
	view.size = CELL
	if kind != "":
		view.corner.say(kind)
	return view


func _sheet(name_: String, views: Array) -> void:
	var place: SubViewport = SubViewport.new()
	place.size = Vector2i(CELL * Vector2(3, ceili(views.size() / 3.0)))
	place.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(place)
	for i in views.size():
		views[i].position = Vector2(i % 3, i / 3) * CELL
		place.add_child(views[i])
	for i in 4:
		await process_frame
	place.get_texture().get_image().save_png("%s/%s.png" % [folder, name_])
	place.queue_free()
