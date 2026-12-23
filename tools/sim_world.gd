extends SceneTree
## Simule le monde sans interface et mesure son réalisme :
## godot --headless --path . --script res://tools/sim_world.gd [-- années première_graine dernière_graine]
## Pour essayer un réglage sans toucher aux données : world.potential_mean=54 world.drift_step=1


func _initialize() -> void:
	var args: Array[String] = []
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			var path: PackedStringArray = arg.get_slice("=", 0).split(".")
			Data.balance[path[0]][path[1]] = JSON.parse_string(arg.get_slice("=", 1))
		else:
			args.append(arg)
	var years: int = int(args[0]) if args.size() > 0 else 50
	var first: int = int(args[1]) if args.size() > 1 else 1
	var last: int = int(args[2]) if args.size() > 2 else first
	for s in range(first, last + 1):
		var report: Dictionary = WorldReport.run(s, years)
		print("\n=== Graine %d, %d ans ===\n%s" % [s, years, WorldReport.describe(report)])
	quit()
