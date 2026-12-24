class_name RetireScreen
extends Control
## Fin de carrière : palmarès, puis passage du flambeau.

signal next_requested

const TROPHIES_SHOWN: int = 3

var colors: Poster
var look: Dictionary
var summary: Dictionary

var _hero: Portrait


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_hero = Portrait.create(colors, look, true)
	_hero.pose_name = "win"
	_hero.anchor_right = 0.42
	_hero.anchor_bottom = 1.0
	add_child(_hero)
	var column: VBoxContainer = VBoxContainer.new()
	column.anchor_left = 0.47
	column.anchor_right = 0.95
	column.anchor_bottom = 1.0
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 9)
	add_child(column)
	var entry: Dictionary = summary.entry
	column.add_child(Poster.title(Lang.t("Dernier coup de cloche"), 30, colors.main))
	var name_: Label = Poster.title(entry.name, 68 if entry.name.length() < 20 else 46)
	name_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(name_)
	column.add_child(Poster.text(Lang.t("Il raccroche les gants à %d ans. %s") % [entry.age, Data.twin(entry.farewell)], 18, true))
	column.add_child(Poster.title(Life.record_of(entry), 30))
	column.add_child(Poster.title(Lang.t("Au mieux n° %d de son pays, n° %d mondial") % [entry.best_nation, entry.best_world], 26))
	column.add_child(_cabinet(entry.titles))
	var foe: Dictionary = entry.nemesis
	if not foe.is_empty():
		column.add_child(Poster.text(Lang.t("Son grand rival : %s. Bilan : %d à %d.") % [foe.name, foe.fights - foe.losses, foe.losses], 18, true))
	if not entry.trophies.is_empty():
		var names: Array = entry.trophies.map(func(t: Dictionary) -> String:
			return Data.life.trophies.filter(func(d: Dictionary) -> bool: return d.id == t.id)[0].name)
		var more: int = names.size() - TROPHIES_SHOWN
		column.add_child(Poster.text(Lang.t("Dans la vitrine : %s%s.") % [", ".join(names.slice(-TROPHIES_SHOWN)), Lang.t(" et %d de plus") % more if more > 0 else ""], 18, true))
	column.add_child(Poster.title(Lang.t("Prestige %d : %s à chaque stat") % [summary.prestige, Career.prestige_text(summary.prestige)], 30, colors.main))
	column.add_child(Poster.text(Lang.t("Il devient entraîneur. Son élève sera plus fort que lui à matériel égal, et tout ira plus vite (%s).") % Career.tempo_text(summary.prestige), 18, true))
	var next: Button = Poster.button(Lang.t("Former le suivant"), func() -> void: next_requested.emit(), true)
	next.custom_minimum_size.y = 64
	column.add_child(next)


## Les ceintures gagnées, ou l'étagère vide.
func _cabinet(titles: Dictionary) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	for scope: String in ["nation", "continent", "world"]:
		if titles[scope] == 0:
			continue
		var cell: VBoxContainer = VBoxContainer.new()
		cell.add_child(BeltArt.create(colors, scope, Vector2(164, 62)))
		var label: Label = Poster.title(Lang.t("%s × %d") % [{"nation": Lang.t("National"), "continent": Lang.t("Continental"), "world": Lang.t("Mondial")}[scope], titles[scope]], 20)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(label)
		row.add_child(cell)
	if row.get_child_count() == 0:
		row.add_child(Poster.text(Lang.t("Pas de ceinture. Son pantalon a toujours tenu quand même."), 18))
	return row


## Zone illustrée, où l'impression est usée.
func picture() -> Rect2:
	return _hero.get_rect()
