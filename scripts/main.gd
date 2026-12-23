extends Control
## Écran de test de la chaîne de build. Sera remplacé par le jeu.

var clicks: int = 0

@onready var version_label: Label = %VersionLabel
@onready var counter_label: Label = %CounterLabel
@onready var test_button: Button = %TestButton


func _ready() -> void:
	version_label.text = "Godot %s" % Engine.get_version_info().string
	test_button.pressed.connect(_on_test_button_pressed)
	_refresh()
	print("BOOT_OK")


func _on_test_button_pressed() -> void:
	clicks += 1
	_refresh()
	print("CLICKS=%d" % clicks)


func _refresh() -> void:
	counter_label.text = "Clics : %d" % clicks
