class_name SettingsPanel
extends Control
## Réglages du son, par-dessus n'importe quel écran. Échap ouvre et ferme, M coupe tout.

var colors: Poster

var _mute: Button
var _background: Button


## Bouton « Son » à poser sur un écran.
static func button() -> Button:
	var b: Button = Poster.button("Son", Callable())
	b.tooltip_text = "Volumes de la musique et des bruitages (Échap). M coupe tout."
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: b.get_tree().call_group("main", "toggle_settings"))
	return b


func _ready() -> void:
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
	column.add_child(Poster.title("Le son", 54, colors.main))
	for bus in Sound.BUSES:
		column.add_child(_volume_row(bus))
	var sound: Sound = Sound.node()
	var toggles: HBoxContainer = HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 10)
	column.add_child(toggles)
	_mute = _toggle(toggles, sound.muted, sound.set_muted)
	_background = _toggle(toggles, sound.background, sound.set_background)
	refresh()
	column.add_child(Poster.text("Bruitages : combat, public et boutons. Entraînement : les bruits de l'affiche du camp. Échap ouvre ce panneau partout, M coupe tout.", 15, true))
	var close: Button = Poster.button("Fermer", queue_free, true)
	close.custom_minimum_size.y = 52
	column.add_child(close)


func _volume_row(bus: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var name_: Label = Poster.title(Sound.data.labels[bus], 28)
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(name_)
	var bar: VolumeBar = VolumeBar.new()
	bar.colors = colors
	bar.value = Sound.node().volumes[bus]
	bar.changed.connect(func(value: float) -> void: Sound.node().set_volume(bus, value))
	# Un exemple au nouveau volume dès qu'on lâche.
	bar.released.connect(func() -> void:
		Sound.node().save_settings()
		Sound.play(Sound.data.tests[bus]))
	row.add_child(bar)
	return row


func _toggle(row: HBoxContainer, on: bool, action: Callable) -> Button:
	var b: Button = Poster.button("", Callable())
	b.toggle_mode = true
	b.button_pressed = on
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.toggled.connect(func(pressed: bool) -> void:
		action.call(pressed)
		refresh())
	row.add_child(b)
	return b


func refresh() -> void:
	var sound: Sound = Sound.node()
	_mute.set_pressed_no_signal(sound.muted)
	_mute.text = "Son coupé" if sound.muted else "Tout couper"
	_background.text = "En arrière-plan : %s" % ("oui" if sound.background else "non")
