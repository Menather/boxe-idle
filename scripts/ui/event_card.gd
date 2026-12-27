class_name EventCard
extends PanelContainer
## Carte posée sur l'affiche du camp : un imprévu, une étape ou un trophée. L'effet est déjà
## appliqué, il n'y a rien à choisir : on la range quand on l'a lue.

signal closed
## Ranger celle-ci et toutes celles qui attendent.
signal all_closed

var card: Dictionary
var colors: Poster
## Cartes qui attendent derrière celle-ci.
var waiting: int = 0


static func create(palette: Poster, card_: Dictionary, waiting_: int) -> EventCard:
	var c: EventCard = EventCard.new()
	c.colors = palette
	c.card = card_
	c.waiting = waiting_
	return c


func _ready() -> void:
	add_theme_stylebox_override("panel", Poster.box(colors.paper, colors.ink, 5, 14))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", Phone.pick(16, 10))
	add_child(row)
	var art: PropArt = PropArt.create(colors, card.art, Phone.pick(Vector2(128, 128), Vector2(84, 84), Vector2(64, 64)))
	art.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(art)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 3)
	row.add_child(column)
	if card.trophy:
		column.add_child(Poster.title(Lang.t("Trophée secret") if card.get("hidden", false) else Lang.t("Nouveau trophée"), 19, colors.main))
	elif card.has("dare"):
		column.add_child(Poster.title(Lang.t("Défi relevé"), 19, colors.main))
	elif card.get("id", "").begins_with("surnom_"):
		column.add_child(Poster.title(Lang.t("Nouveau surnom"), 19, colors.main))
	var name_: Label = Poster.title(card.title, Phone.pick(27, 23))
	name_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(name_)
	column.add_child(Poster.text(card.text, 16, true))
	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	column.add_child(foot)
	var effect: Label = Poster.title(card.effect, 20, colors.main)
	effect.size_flags_horizontal = SIZE_EXPAND_FILL
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(effect)
	if waiting > 0:
		var all: Button = Poster.button(Lang.t("Tout passer"), func() -> void: all_closed.emit())
		all.size_flags_vertical = SIZE_SHRINK_END
		foot.add_child(all)
	var next: Button = Poster.button(Lang.t("Ranger") if waiting == 0 else Lang.t("Suivante (%d)") % waiting, func() -> void: closed.emit())
	next.size_flags_vertical = SIZE_SHRINK_END
	foot.add_child(next)
	if Phone.on:
		foot.add_theme_constant_override("separation", 6)
		for b: Node in foot.get_children():
			if b is Button:
				b.add_theme_font_size_override("font_size", 18)
