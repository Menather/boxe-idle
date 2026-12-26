class_name Modal
extends Control
## Panneau par-dessus n'importe quel écran. Un clic à côté le ferme.

var colors: Poster


func _ready() -> void:
	add_to_group("modal")
	# Au-dessus de l'annonce du camp.
	z_index = 2
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var veil: ColorRect = ColorRect.new()
	veil.color = Color(colors.ink, 0.72)
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	veil.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			dismiss())
	add_child(veil)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	center.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = 620
	panel.add_theme_stylebox_override("panel", Poster.box(colors.paper, colors.ink, 6, Phone.pick(30, 18)))
	center.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	if Phone.on:
		# Plus haut que l'écran, le contenu défile.
		var parts: Array = Phone.list(12)
		panel.add_child(parts[0])
		column = parts[1]
		var room: Callable = func() -> void:
			panel.custom_minimum_size.x = minf(620.0, size.x - 20.0)
			parts[0].custom_minimum_size.y = minf(column.get_combined_minimum_size().y, size.y - 60.0)
		column.minimum_size_changed.connect(room)
		resized.connect(room)
		room.call()
	else:
		column.add_theme_constant_override("separation", 16)
		panel.add_child(column)
	_fill(column)


## Un clic à côté, ou Échap. Un panneau qui attend une vraie réponse n'en tient pas compte.
func dismiss() -> void:
	queue_free()


## Contenu du panneau, écrit par chaque panneau.
func _fill(_column: VBoxContainer) -> void:
	pass
