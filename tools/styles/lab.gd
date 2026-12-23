extends SceneTree
## Essais de style, hors du jeu. Une image ou une boucle par style et par scène :
## xvfb-run -a godot --path . --resolution 2560x1440 --script res://tools/styles/lab.gd -- dossier style scene [images]

const NAMES: Array = ["litho", "bd", "neon", "papier"]


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	root.content_scale_size = Vector2i(1280, 720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	DirAccess.make_dir_recursive_absolute(a[0])
	_run(a[0], NAMES if a[1] == "tous" else [a[1]], ["camp", "fight"] if a[2] == "tous" else [a[2]], int(a[3]) if a.size() > 3 else 0)


func _run(folder: String, styles: Array, shots: Array, frames: int) -> void:
	for s: String in styles:
		for shot: String in shots:
			var n: Node2D = load("res://tools/styles/%s.gd" % s).new()
			n.shot = shot
			root.add_child(n)
			n.setup()
			for i in maxi(1, frames):
				n.at_time((0.95 if shot == "camp" else 1.21) if frames == 0 else n.period() * i / frames)
				await process_frame
				await process_frame
				var img: Image = root.get_texture().get_image()
				if frames == 0:
					img.save_png("%s/%s_%s.png" % [folder, s, shot])
				else:
					img.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
					img.save_jpg("%s/%s_%s_%03d.jpg" % [folder, s, shot, i], 0.95)
			n.free()
	quit()
