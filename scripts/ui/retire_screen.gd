class_name RetireScreen
extends Control
## Fin de carrière : palmarès, puis passage du flambeau.

signal next_requested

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
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var entry: Dictionary = summary.entry
	column.add_child(Poster.title("Dernier coup de cloche", 30, colors.main))
	var name_: Label = Poster.title(entry.name, 68)
	name_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(name_)
	column.add_child(Poster.text("Il raccroche les gants à %d ans." % entry.age, 20))
	column.add_child(Poster.title(entry.record, 30))
	column.add_child(Poster.title("Meilleur rang national : n° %d" % entry.best_nation, 30))
	column.add_child(Poster.title("Titres nationaux gagnés : %d" % entry.titles.nation, 30))
	column.add_child(Poster.text("Il devient entraîneur. Son élève apprendra plus vite, héritera de vieux matériel et paiera le reste au prix des copains.", 18, true))
	var next: Button = Poster.button("Former le suivant", func() -> void: next_requested.emit(), true)
	next.custom_minimum_size.y = 64
	column.add_child(next)


## Zone illustrée, où l'impression est usée.
func picture() -> Rect2:
	return _hero.get_rect()
