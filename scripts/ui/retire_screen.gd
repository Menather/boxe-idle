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
	var column: VBoxContainer
	var foot: VBoxContainer
	if Phone.on:
		foot = Phone.split(self, _hero, Phone.pick(0.0, 0.33, 0.34))
		var parts: Array = Phone.list(9)
		foot.add_child(parts[0])
		column = parts[1]
	else:
		_hero.anchor_right = 0.42
		_hero.anchor_bottom = 1.0
		add_child(_hero)
		column = VBoxContainer.new()
		column.anchor_left = 0.47
		column.anchor_right = 0.95
		column.anchor_bottom = 1.0
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_theme_constant_override("separation", 9)
		add_child(column)
		foot = column
	var entry: Dictionary = summary.entry
	column.add_child(Poster.title(Lang.t("Dernier coup de cloche"), 30, colors.main))
	var name_: Label = Poster.title(entry.name, Phone.pick(68, 48) if entry.name.length() < 20 else Phone.pick(46, 36))
	name_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(name_)
	var called: String = Career.nickname_text(entry.nickname)
	if called != "":
		column.add_child(Poster.title(Lang.t("« %s »") % called, 30, colors.main))
	column.add_child(Poster.text(Lang.t("Il raccroche les gants à %d ans. %s") % [entry.age, Data.twin(entry.farewell)], 18, true))
	column.add_child(Poster.title(Life.record_of(entry), 30))
	column.add_child(Poster.title(Lang.t("Au mieux n° %d de son pays, n° %d mondial") % [entry.best_nation, entry.best_world], Phone.pick(26, 22)))
	column.add_child(_cabinet(entry.titles))
	var foe: Dictionary = entry.nemesis
	if not foe.is_empty():
		column.add_child(Poster.text(Lang.t("Son grand rival : %s. Bilan : %d à %d.") % [foe.name, foe.fights - foe.losses, foe.losses], 18, true))
	if not entry.trophies.is_empty():
		var names: Array = entry.trophies.map(func(t: Dictionary) -> String:
			return Data.life.trophies.filter(func(d: Dictionary) -> bool: return d.id == t.id)[0].name)
		var more: int = names.size() - TROPHIES_SHOWN
		column.add_child(Poster.text(Lang.t("Dans la vitrine : %s%s.") % [", ".join(names.slice(-TROPHIES_SHOWN)), Lang.t(" et %d de plus") % more if more > 0 else ""], 18, true))
	column.add_child(Poster.title(Lang.t("Prestige %d : %s à chaque stat") % [summary.prestige, Career.bonus_text(Career.lineage_bonus(summary.lineage))], Phone.pick(30, 26), colors.main))
	var merit: String = Career.merit_name(entry.merit, entry.places)
	var gift: String = Lang.t("%s : il lègue %s à son élève.") % [merit, Career.bonus_text(entry.bonus)] if entry.bonus > 0.0 else Lang.t("%s : il ne lègue aucun bonus.") % merit
	column.add_child(Poster.text("%s %s" % [gift, Lang.t("Il devient entraîneur, et tout ira plus vite (%s).") % Career.tempo_text(summary.prestige)], 18, true))
	var next: Button = Poster.button(Lang.t("Former le suivant"), func() -> void: next_requested.emit(), true)
	next.custom_minimum_size.y = 64
	foot.add_child(next)


## Les ceintures gagnées, ou l'étagère vide.
func _cabinet(titles: Dictionary) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", Phone.pick(22, 10))
	for scope: String in ["nation", "continent", "world"]:
		if titles[scope] == 0:
			continue
		var cell: VBoxContainer = VBoxContainer.new()
		cell.add_child(BeltArt.create(colors, scope, Phone.pick(Vector2(164, 62), Vector2(132, 50))))
		var label: Label = Poster.title(Lang.t("%s × %d") % [{"nation": Lang.t("National"), "continent": Lang.t("Continental"), "world": Lang.t("Mondial")}[scope], titles[scope]], 20)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(label)
		row.add_child(cell)
	if row.get_child_count() == 0:
		row.add_child(Poster.text(Lang.t("Pas de ceinture. Son pantalon a toujours tenu quand même."), 18, Phone.on))
	return row


## Zone illustrée, où l'impression est usée.
func picture() -> Rect2:
	return _hero.get_rect()
