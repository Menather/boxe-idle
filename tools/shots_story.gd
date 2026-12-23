extends SceneTree
## Les cinq dialogues d'arrivée, une image par réplique :
## xvfb-run -a godot --path . --script res://tools/shots_story.gd -- dossier [scène]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_run(args[0] if args.size() > 0 else "build/shots", args[1] if args.size() > 1 else "")


func _run(folder: String, only: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://captures.save"
	if SaveGame.exists():
		DirAccess.remove_absolute(SaveGame.path)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for scene: String in StoryScreen.data.scenes:
		if only != "" and scene != only:
			continue
		main.replay_intro()
		main.screen.hero_name = "Gaspard Poulain"
		main.screen._switch(scene)
		for i in StoryScreen.data.scenes[scene].size():
			# Deux instants pour les gestes, un seul pour le reste.
			for wait: float in ([0.95, 1.1] if main.screen.line().has("act") else [0.31]):
				await create_timer(wait).timeout
				if wait != 0.95:
					main.screen._shown = 999.0
					await process_frame
				root.get_texture().get_image().save_png("%s/histoire_%s_%02d_%d.png" % [folder, scene, i, int(wait != 0.95)])
			if i + 1 < StoryScreen.data.scenes[scene].size():
				main.screen._shown = 999.0
				main.screen.advance()
	quit()
