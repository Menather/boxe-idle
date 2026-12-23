extends SceneTree
## Tests headless : godot --headless --path . --script res://tests/run_tests.gd

var failures: int = 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	_check(main.counter_label.text == "Clics : 0", "compteur à zéro au démarrage")
	for i in 100:
		main.test_button.pressed.emit()
	_check(main.clicks == 100, "100 clics comptés")
	_check(main.counter_label.text == "Clics : 100", "affichage à jour après 100 clics")
	print("TESTS %s (%d échec(s))" % ["OK" if failures == 0 else "KO", failures])
	quit(mini(failures, 1))


func _check(condition: bool, label: String) -> void:
	print("  [%s] %s" % ["ok" if condition else "ÉCHEC", label])
	if not condition:
		failures += 1
