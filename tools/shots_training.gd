extends SceneTree
## Planches de tous les entraînements : une par stat et par moment de l'animation.
## xvfb-run -a godot --path . --script res://tools/shots_training.gd -- dossier [stat] [palier]
## Avec un palier : huit images d'un même mouvement.

const CELL: Vector2 = Vector2(717, 654)


func _initialize() -> void:
	var args: PackedStringArray = Lang.args()
	var folder: String = args[0] if args.size() > 0 else "build/shots"
	DirAccess.make_dir_recursive_absolute(folder)
	_run(folder, args.slice(1))


func _run(folder: String, only: PackedStringArray) -> void:
	var stats: Array = [only[0]] if only.size() > 0 else Data.stat_ids
	for stat: String in stats:
		if only.size() > 1:
			await _sheet("%s/%s_%s.png" % [folder, stat, only[1]], stat, [int(only[1])], 8)
		else:
			await _sheet("%s/%s.png" % [folder, stat], stat, [1, 2, 3, 4, 5, 6], 1)
			await _sheet("%s/%s_repos.png" % [folder, stat], stat, [1, 2, 3, 4, 5, 6], 0)
	quit()


## moments : images par palier, 0 pour la pose au repos.
func _sheet(path: String, stat: String, tiers: Array, moments: int) -> void:
	var count: int = tiers.size() * maxi(1, moments)
	var columns: int = 3 if moments <= 1 else 4
	var place: SubViewport = SubViewport.new()
	place.size = Vector2i(CELL * Vector2(columns, ceili(float(count) / columns)))
	place.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(place)
	for i in count:
		var view: TrainingView = TrainingView.new()
		view.stat = stat
		view.tier = tiers[i / maxi(1, moments)]
		view.colors = Poster.palette()
		view.coach = StoryScreen.data.rocco.look
		view.corner._idle = 0.0
		if i % 2 == 0:
			view.corner.say(["rocco", "none", "nation", "world"][i / 2 % 4])
		view.look = {"hair": 1, "face": 0, "shorts": 1, "color": 0}
		view.margin = 154
		view.tempo = 1.0 if moments > 0 else 0.0
		view.clock = 7.35 + (i * 0.17 if moments > 1 else 0.0)
		view.size = CELL
		view.position = Vector2(i % columns, i / columns) * CELL
		place.add_child(view)
	for i in 4:
		await process_frame
	place.get_texture().get_image().save_png(path)
	place.queue_free()
