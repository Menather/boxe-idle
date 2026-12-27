class_name TitleScreen
extends Control

signal continue_requested
signal new_requested
signal intro_requested

var colors: Poster
var can_continue: bool = false
var _hero: Portrait
## La ligne du bas : « Nouvelle carrière » à droite, une mise à jour à gauche.
var _foot: HBoxContainer
var _version: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_hero = Portrait.create(colors, {"hair": 1, "face": 0, "shorts": 1, "color": 0}, true)
	_hero.pose_name = "win"
	var column: VBoxContainer
	if Phone.on:
		column = Phone.split(self, _hero, Phone.pick(0.0, 0.0, 0.4))
	else:
		_hero.anchor_right = 0.46
		_hero.anchor_bottom = 1.0
		add_child(_hero)
		column = VBoxContainer.new()
		column.anchor_left = 0.5
		column.anchor_right = 0.95
		column.anchor_bottom = 1.0
		add_child(column)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", Phone.pick(14, 10, 7))
	var name_: Label = Poster.title("One Round\nat a Time", Phone.pick(124, 112, 66))
	name_.add_theme_constant_override("line_spacing", -14)
	column.add_child(name_)
	column.add_child(Poster.title("From nobody to somebody.", Phone.pick(40, 36, 26), colors.main))
	if not Phone.on or Phone.tall:
		column.add_child(Poster.text(Lang.t("Un outsider, des poules, un sac de patates et vingt ans pour devenir champion."), Phone.pick(20, 18), true))
	column.add_child(_gap(Phone.pick(10, 2)))
	if can_continue:
		var resume: Button = Poster.button(Lang.t("Reprendre la carrière"), func() -> void: continue_requested.emit(), true)
		resume.custom_minimum_size.y = Phone.pick(64, 64, 54)
		column.add_child(resume)
	else:
		var start: Button = Poster.button(Lang.t("Nouvelle carrière"), func() -> void: new_requested.emit(), true)
		start.custom_minimum_size.y = Phone.pick(64, 64, 54)
		column.add_child(start)
	var sound: Button = SettingsPanel.button()
	sound.custom_minimum_size.x = Phone.pick(150, 120)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(sound)
	# Dans l'autre langue, pour qui ne lit pas celle-ci.
	for code: String in Lang.CODES:
		if code != Lang.code:
			row.add_child(Poster.button(Lang.LABELS[code], func() -> void: get_tree().call_group("main", "change_language", code)))
	if can_continue:
		row.add_child(Poster.button(Lang.t("Revoir l'introduction"), func() -> void: intro_requested.emit()))
	else:
		row.add_child(Poster.button(Lang.t("J'ai une sauvegarde"), func() -> void: get_tree().call_group("main", "open_saves")))
	column.add_child(row)
	_foot = HBoxContainer.new()
	_foot.visible = can_continue
	if can_continue:
		# Petit et loin de « Reprendre » : c'est le bouton qui peut coûter une carrière.
		column.add_child(_gap(Phone.pick(26, 22, 4)))
		var again: Button = Poster.button(Lang.t("Nouvelle carrière"), func() -> void: new_requested.emit())
		again.add_theme_font_size_override("font_size", 18)
		again.size_flags_horizontal = SIZE_SHRINK_END | SIZE_EXPAND
		_foot.add_child(again)
	column.add_child(_foot)
	column.add_child(_gap(Phone.pick(10, 0)))
	_version = Poster.text(Lang.t("Six stats, trois ceintures, des rivaux rancuniers. Version %s%s.") % [ProjectSettings.get_setting("application/config/version"), Lang.t(", atelier") if Data.workshop else ""], 15, true)
	column.add_child(_version)

	if UpdateCheck.newer != "":
		show_update()
	else:
		var check: UpdateCheck = UpdateCheck.new()
		check.found.connect(show_update)
		add_child(check)
		check.ask()


## Une version plus récente est sortie : un bouton de plus, rien qui bloque ni qui bouge.
func show_update() -> void:
	var get_it: Button = Poster.button(Lang.t("Télécharger la version %s") % UpdateCheck.newer, func() -> void: PageSheet.visit("https://" + TitlePoster.ADDRESS))
	get_it.add_theme_font_size_override("font_size", 18)
	_foot.add_child(get_it)
	_foot.move_child(get_it, 0)
	_foot.visible = true
	_version.text = Lang.t("Une mise à jour est sortie sur itch.io. Ta carrière reste en place.")


func _gap(height: float) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size.y = height
	return c


## Zone illustrée, où l'impression est usée.
func picture() -> Rect2:
	return _hero.get_rect()
