class_name TitleScreen
extends Control

signal continue_requested
signal new_requested
signal intro_requested

var colors: Poster
var can_continue: bool = false
var _new: Button
var _hero: Portrait


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_hero = Portrait.create(colors, {"hair": 1, "face": 0, "shorts": 1, "color": 0}, true)
	_hero.pose_name = "win"
	_hero.anchor_right = 0.46
	_hero.anchor_bottom = 1.0
	add_child(_hero)
	var column: VBoxContainer = VBoxContainer.new()
	column.anchor_left = 0.5
	column.anchor_right = 0.95
	column.anchor_bottom = 1.0
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var name_: Label = Poster.title("One Round\nat a Time", 124)
	name_.add_theme_constant_override("line_spacing", -14)
	column.add_child(name_)
	column.add_child(Poster.title("From nobody to somebody.", 40, colors.main))
	column.add_child(Poster.text(Lang.t("Un outsider, des poules, un sac de patates et vingt ans pour devenir champion."), 20, true))
	column.add_child(_gap(10))
	if can_continue:
		var resume: Button = Poster.button(Lang.t("Reprendre la carrière"), func() -> void: continue_requested.emit(), true)
		resume.custom_minimum_size.y = 64
		column.add_child(resume)
	_new = Poster.button(Lang.t("Nouvelle carrière"), _on_new, not can_continue)
	_new.custom_minimum_size.y = 64
	column.add_child(_new)
	var sound: Button = SettingsPanel.button()
	sound.custom_minimum_size.x = 150
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(sound)
	# Dans l'autre langue, pour qui ne lit pas celle-ci.
	for code: String in Lang.CODES:
		if code != Lang.code:
			row.add_child(Poster.button(Lang.LABELS[code], func() -> void: get_tree().call_group("main", "change_language", code)))
	if can_continue:
		row.add_child(Poster.button(Lang.t("Revoir l'introduction"), func() -> void: intro_requested.emit()))
	column.add_child(row)
	column.add_child(_gap(10))
	column.add_child(Poster.text(Lang.t("Six stats, trois ceintures, des rivaux rancuniers. Version %s%s.") % [ProjectSettings.get_setting("application/config/version"), Lang.t(", atelier") if Data.workshop else ""], 15, true))


## Une carrière existante ne s'efface qu'au second clic.
func _on_new() -> void:
	if can_continue and not _new.has_meta("sure"):
		_new.set_meta("sure", true)
		_new.text = Lang.t("Effacer l'ancienne carrière ?")
		return
	new_requested.emit()


func _gap(height: float) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size.y = height
	return c


## Zone illustrée, où l'impression est usée.
func picture() -> Rect2:
	return _hero.get_rect()
