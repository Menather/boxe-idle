class_name TrophyTab
extends VBoxContainer
## Onglet Trophées : la vitrine en détail, la lignée, puis le carnet d'un boxeur.

const TROPHIES: int = 0
const FAMILY: int = 1
const DIARY: int = 2
const SECRETS: int = 3
const GUESTS: int = 4
## Ordre des pages à l'écran.
const ORDER: Array[int] = [TROPHIES, SECRETS, GUESTS, FAMILY, DIARY]

var career: Career
var colors: Poster
## Choix gardés quand l'onglet se reconstruit : page, who (place dans la lignée).
var kept: Dictionary = {}


static func create(career_: Career, palette: Poster, kept_: Dictionary) -> TrophyTab:
	var tab: TrophyTab = TrophyTab.new()
	tab.career = career_
	tab.colors = palette
	tab.kept = kept_
	tab.size_flags_vertical = SIZE_EXPAND_FILL
	tab.add_theme_constant_override("separation", 9)
	return tab


## Les boxeurs de la lignée, du premier à l'actuel, tous dans le format de Career.retire().
static func family(career_: Career) -> Array:
	var list: Array = []
	for entry: Dictionary in career_.lineage:
		var h: int = hash(entry.name)
		# Les anciens d'avant la salle des trophées n'ont pas laissé de photo.
		list.append({"look": {"hair": h % Poster.looks.hair.size(), "face": (h >> 5) % Poster.looks.face.size(), "shorts": 0, "color": 0},
			"journal": [], "farewell": "", "country": -1}.merged(entry, true).merged({"now": false}))
	list.append({"name": career_.player.full_name(), "record": career_.player.record(), "age": int(career_.age()), "look": career_.look,
		"titles": career_.titles_won, "best_nation": career_.best_nation_rank, "best_world": career_.best_world_rank,
		"nemesis": career_.nemesis(), "journal": career_.journal, "country": career_.player.country, "farewell": "", "nickname": career_.nickname, "now": true})
	return list


func _ready() -> void:
	_build()


func select(page: int, who: int = -1) -> void:
	kept.merge({"page": page, "who": who}, true)
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var page: int = kept.get("page", TROPHIES)
	var row: HBoxContainer = HBoxContainer.new()
	add_child(row)
	var labels: Array[String] = [Lang.t("Vitrine"), Lang.t("Lignée"), Lang.t("Carnet"), Lang.t("Secrets"), Lang.t("Visites")]
	for i in ORDER:
		var b: Button = Poster.button(labels[i], select.bind(i))
		b.toggle_mode = true
		b.set_pressed_no_signal(page == i)
		b.add_theme_font_size_override("font_size", 19)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(b)
		if Phone.on:
			b.add_theme_font_size_override("font_size", 17)
			for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
				var style: StyleBox = b.get_theme_stylebox(state).duplicate()
				style.content_margin_left = 4
				style.content_margin_right = 4
				b.add_theme_stylebox_override(state, style)
	match page:
		TROPHIES: _build_trophies()
		FAMILY: _build_family()
		DIARY: _build_diary()
		SECRETS: _build_secrets()
		GUESTS: _build_guests()


func _list() -> VBoxContainer:
	var parts: Array = Phone.list(7)
	add_child(parts[0])
	return parts[1]


func _build_trophies() -> void:
	var won: Dictionary = Life.room(career)
	var all: Array = Data.life.trophies
	var count: int = won.size() - Life.found(career).size()
	add_child(Poster.title((Lang.t("%d trophée sur %d") if Lang.s(count) == "" else Lang.t("%d trophées sur %d")) % [count, all.size()], 27))
	var list: VBoxContainer = _list()
	# Les trophées gagnés d'abord, puis ce qui reste à faire.
	for got: bool in [true, false]:
		for trophy: Dictionary in all:
			if won.has(trophy.id) == got:
				list.add_child(_trophy_row(trophy, won.get(trophy.id, {})))


## Les trophées secrets : trouvés, ou l'indice de Rocco.
func _build_secrets() -> void:
	var won: Dictionary = Life.room(career)
	var count: int = Life.found(career).size()
	add_child(Poster.title(Lang.t("%d / %d secrets") % [count, Data.hidden.trophies.size()], 27))
	if count < Data.hidden.trophies.size():
		add_child(Poster.text(Lang.t("Rocco sait des choses. Il ne donne que des indices."), 15, true))
	var list: VBoxContainer = _list()
	for got: bool in [true, false]:
		for trophy: Dictionary in Data.hidden.trophies:
			if won.has(trophy.id) == got:
				list.add_child(_trophy_row(trophy, won[trophy.id]) if got else _secret_row(trophy))


## Le carnet des rencontres : galas et légendes croisés, une silhouette pour les autres.
func _build_guests() -> void:
	var visits: Dictionary = Specials.visits(career)
	var all: Array = Specials.foes("gala") + Specials.foes("legend")
	add_child(Poster.title(Lang.t("%d / %d rencontres") % [visits.size(), all.size()], 27))
	add_child(Poster.text(Lang.t("Gisèle note tous ceux qui passent la porte. Même le facteur."), 15, true))
	var list: VBoxContainer = _list()
	for foe: Dictionary in all:
		list.add_child(_guest_card(foe, visits.get(foe.id, [])))


## tally : victoires et défaites, vide si personne de la lignée ne l'a croisé.
func _guest_card(foe: Dictionary, tally: Array) -> PanelContainer:
	var known: bool = not tally.is_empty()
	var legend: bool = foe.has("weak")
	var panel: PanelContainer = PanelContainer.new()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var face: Portrait = Portrait.create(colors, Specials.look(foe), false, -1.0)
	face.shadow = not known
	face.custom_minimum_size = Vector2(74, 88)
	face.size_flags_vertical = SIZE_SHRINK_BEGIN
	row.add_child(face)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 1)
	row.add_child(column)
	column.add_child(Poster.title(Lang.t("Adversaire de légende") if legend else Lang.t("Combat de gala"), 17, colors.main))
	column.add_child(Poster.title(foe.name if known else "???", 24))
	if not known:
		column.add_child(Poster.text(Lang.t("Une légende ne se dérange que pour un nom connu.") if legend else Lang.t("Passera un soir de gala. Ou pas."), 14, true))
		return panel
	column.add_child(Poster.text(Lang.cap(foe.title), 14, true))
	if tally[0] + tally[1] > 0:
		column.add_child(Poster.title(Lang.t("Toi %d, %s %d") % [tally[0], foe.name, tally[1]], 17))
	var said: Array = foe["won" if tally[0] > 0 else "lost"].lines
	column.add_child(Poster.text(Lang.t("« %s »") % said[(tally[0] + tally[1]) % said.size()], 14, true))
	if legend:
		column.add_child(Poster.text(foe.weak.text if career.knows_weakness(foe.id) else Lang.t("Point faible : à découvrir avec les consignes du coin."), 14, true))
	return panel


func _secret_row(trophy: Dictionary) -> HBoxContainer:
	return _row("secret", "???", Lang.t("« %s »") % trophy.hint, {})


func _trophy_row(trophy: Dictionary, winner: Dictionary) -> HBoxContainer:
	return _row(trophy.shape, trophy.name, Life.trophy_text(career, trophy), winner)


func _row(shape: String, head: String, words: String, winner: Dictionary) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(PropArt.create(colors, shape, Vector2(58, 58), winner.is_empty()))
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)
	column.add_child(Poster.title(head, 23))
	column.add_child(Poster.text(words, 15, true))
	if winner.is_empty():
		column.modulate.a = 0.62
	else:
		column.add_child(Poster.title(Lang.t("%s, à %d ans") % [winner.name, winner.age], 17, colors.main))
	return row


func _build_family() -> void:
	var all: Array = family(career)
	add_child(Poster.title(Lang.t("Une lignée de %d boxeurs") % all.size() if all.size() > 1 else Lang.t("Le premier de la lignée"), 27))
	if all.size() == 1:
		add_child(Poster.text(Lang.t("Un jour, tu raccrocheras et tu formeras un élève. Vos portraits finiront au mur, côte à côte."), 15, true))
	add_child(Poster.text(career.merit_hint(), 15, true))
	var list: VBoxContainer = _list()
	for i in range(all.size() - 1, -1, -1):
		list.add_child(_ancestor_card(all[i], i))


func _ancestor_card(entry: Dictionary, place: int) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	if entry.now:
		panel.add_theme_stylebox_override("panel", colors.active_box())
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var face: Portrait = Portrait.create(colors, entry.look)
	face.custom_minimum_size = Phone.pick(Vector2(84, 108), Vector2(70, 90))
	face.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(face)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 1)
	row.add_child(middle)
	var name_: Label = Poster.title("%s. %s" % [Lang.ordinal(place + 1), entry.name], 24 if entry.name.length() < 20 else 18)
	name_.clip_text = true
	middle.add_child(name_)
	var called: String = Career.nickname_text(entry.get("nickname", ""))
	if called != "":
		middle.add_child(Poster.title(Lang.t("« %s »") % called, 18, colors.main))
	var home: String = "" if entry.country < 0 else "%s, " % Data.countries[entry.country].name
	middle.add_child(Poster.text("%s%s" % [home, Lang.t("%d ans, en activité") % entry.age if entry.now else Lang.t("retiré à %d ans") % entry.age], 14, true))
	middle.add_child(Poster.text(Lang.t("%s. Au mieux n° %d au pays, n° %d mondial.") % [Life.record_of(entry), entry.best_nation, entry.best_world], 14, true))
	if entry.has("bonus"):
		var merit: String = Career.merit_name(entry.merit, entry.places)
		middle.add_child(Poster.text(Lang.t("%s : %s légués.") % [merit, Career.bonus_text(entry.bonus)] if entry.bonus > 0.0 else Lang.t("%s : aucun bonus légué.") % merit, 14, true))
	var foe: Dictionary = entry.nemesis
	if not foe.is_empty():
		middle.add_child(Poster.text(Lang.t("Grand rival : %s, %d à %d.") % [foe.name, foe.fights - foe.losses, foe.losses], 14, true))
	if entry.farewell != "":
		middle.add_child(Poster.text(Lang.t("« %s »") % Data.twin(entry.farewell), 14, true))
	var right: VBoxContainer = VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.custom_minimum_size.x = 104
	row.add_child(right)
	for scope: String in TrophyRoom.SCOPES:
		if entry.titles[scope] > 0:
			right.add_child(BeltArt.create(colors, scope, Vector2(100, 34)))
	if not entry.journal.is_empty():
		right.add_child(Poster.button(Lang.t("Carnet"), select.bind(DIARY, place)))
	if TitlePoster.best_title(entry.titles) != "":
		right.add_child(Poster.button(Lang.t("Affiche"), func() -> void: get_tree().call_group("main", "share", TitlePoster.of_entry(entry, place, Life.found(career)))))
	return panel


func _build_diary() -> void:
	var all: Array = family(career)
	var who: int = kept.get("who", -1)
	var entry: Dictionary = all[who if who in range(all.size()) else -1]
	var title: Label = Poster.title(Lang.t("Le carnet de %s") % entry.name if Gazette.VOWELS.find(entry.name[0].to_upper()) < 0 else Lang.t("Le carnet d'%s") % entry.name, 27)
	title.clip_text = true
	add_child(title)
	if entry.journal.is_empty():
		add_child(Poster.text(Lang.t("Pages blanches. La vie d'un boxeur commence rarement un lundi."), 16, true))
		return
	var list: VBoxContainer = _list()
	for i in range(entry.journal.size() - 1, -1, -1):
		var line: Dictionary = entry.journal[i]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var art: PropArt = PropArt.create(colors, line.art, Vector2(58, 58))
		art.size_flags_vertical = SIZE_SHRINK_BEGIN
		row.add_child(art)
		var column: VBoxContainer = VBoxContainer.new()
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 0)
		row.add_child(column)
		var head: Label = Poster.title(Lang.t("%d ans : %s") % [line.age, line.title], 21)
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(head)
		column.add_child(Poster.text(line.text, 15, true))
		list.add_child(row)
