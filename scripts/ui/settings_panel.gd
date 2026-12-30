class_name SettingsPanel
extends Modal
## Réglages de la langue et du son, par-dessus n'importe quel écran. Échap ouvre et ferme, M coupe tout.

var _mute: Button
var _background: Button
## Absent tant que le compteur n'a pas d'adresse.
var _count: Button


## Bouton « Réglages » à poser sur un écran.
static func button() -> Button:
	var b: Button = Poster.button(Lang.t("Réglages"), Callable())
	b.tooltip_text = Lang.t("Langue, volumes de la musique et des effets sonores (Échap). M coupe tout.")
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: b.get_tree().call_group("main", "toggle_settings"))
	return b


func _fill(column: VBoxContainer) -> void:
	column.add_child(Poster.title(Lang.t("Réglages"), Phone.pick(54, 40), colors.main))
	_add_languages(column)
	for bus in Sound.KNOBS:
		column.add_child(_volume_row(bus))
	var sound: Sound = Sound.node()
	var toggles: BoxContainer = BoxContainer.new()
	toggles.vertical = Phone.tall
	toggles.add_theme_constant_override("separation", 10)
	column.add_child(toggles)
	_mute = _toggle(toggles, sound.muted, sound.set_muted)
	_background = _toggle(toggles, sound.background, sound.set_background)
	if StepCounter.exists():
		_count = _toggle(column, not StepCounter.is_refused(), func(on: bool) -> void: StepCounter.refuse(not on))
		column.add_child(Poster.text(Lang.t("Le jeu compte combien de parties atteignent chaque étape, comme le premier combat. Ni nom ni identifiant ne partent."), 15, true))
	refresh()
	# Sur un téléphone, ni Échap ni M.
	if not Phone.on:
		column.add_child(Poster.text(Lang.t("Effets sonores : combat, public, entraînement et boutons. Échap ouvre ce panneau partout, M coupe tout."), 15, true))
	var saves: HBoxContainer = HBoxContainer.new()
	saves.add_theme_constant_override("separation", 10)
	column.add_child(saves)
	var copies: Array = [Poster.button(Lang.t("Ma sauvegarde"), func() -> void: get_tree().call_group("main", "open_saves"))]
	if SaveGame.has_erased():
		copies.append(Poster.button(Lang.t("Carrière effacée"), func() -> void: get_tree().call_group("main", "open_erased")))
	for b: Button in copies:
		b.custom_minimum_size.y = 52
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		saves.add_child(b)
	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	column.add_child(foot)
	for b: Button in [Poster.button(Lang.t("Signaler un souci"), func() -> void: get_tree().call_group("main", "open_trouble")),
			Poster.button(Lang.t("Fermer"), queue_free, true)]:
		b.custom_minimum_size.y = 52
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		foot.add_child(b)


## Le jeu refait l'écran dans l'autre langue, puis rouvre ce panneau.
func _add_languages(column: VBoxContainer) -> void:
	var main: Node = get_tree().get_first_node_in_group("main")
	var free: bool = main == null or main.can_change_language()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	var name_: Label = Poster.title(Lang.t("Langue"), 28)
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(name_)
	for code: String in Lang.CODES:
		var b: Button = Poster.button(Lang.LABELS[code], func() -> void: get_tree().call_group("main", "change_language", code), code == Lang.code)
		b.custom_minimum_size.x = Phone.pick(145, 120)
		b.disabled = not free and code != Lang.code
		row.add_child(b)
	if not free:
		column.add_child(Poster.text(Lang.t("La langue se change hors du combat."), 15, true))


func _volume_row(bus: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var name_: Label = Poster.title(Sound.data.labels[bus], Phone.pick(28, 24))
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(name_)
	var bar: VolumeBar = VolumeBar.new()
	bar.colors = colors
	bar.custom_minimum_size.x = Phone.pick(300.0, 230.0)
	bar.value = Sound.node().knob(bus)
	bar.changed.connect(func(value: float) -> void: Sound.node().set_volume(bus, value))
	# Un exemple au nouveau volume dès qu'on lâche.
	bar.released.connect(func() -> void:
		Sound.node().save_settings()
		Sound.play(Sound.data.tests[bus]))
	row.add_child(bar)
	return row


func _toggle(row: Container, on: bool, action: Callable) -> Button:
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
	_mute.text = Lang.t("Son coupé") if sound.muted else Lang.t("Tout couper")
	_background.text = Lang.t("En arrière-plan : oui") if sound.background else Lang.t("En arrière-plan : non")
	if _count != null:
		_count.text = Lang.t("Compter mes parties : non") if StepCounter.is_refused() else Lang.t("Compter mes parties : oui")
