class_name Modal
extends Control
## Panneau par-dessus n'importe quel écran. Un clic à côté le ferme.

var colors: Poster


func _ready() -> void:
	add_to_group("modal")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var veil: ColorRect = ColorRect.new()
	veil.color = Color(colors.ink, 0.72)
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	veil.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			queue_free())
	add_child(veil)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	center.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = 620
	panel.add_theme_stylebox_override("panel", Poster.box(colors.paper, colors.ink, 6, 30))
	center.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	_fill(column)


## Contenu du panneau, écrit par chaque panneau.
func _fill(_column: VBoxContainer) -> void:
	pass
