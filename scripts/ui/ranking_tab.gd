class_name RankingTab
extends VBoxContainer
## Onglet Classement : pays, continent, monde et leurs ceintures, puis les rivaux.

const RIVALS: int = 3

var career: Career
var colors: Poster
## Choix gardés quand l'onglet se reconstruit : scope, history, scroll.
var kept: Dictionary = {}


static func create(career_: Career, palette: Poster, kept_: Dictionary) -> RankingTab:
	var tab: RankingTab = RankingTab.new()
	tab.career = career_
	tab.colors = palette
	tab.kept = kept_
	tab.size_flags_vertical = SIZE_EXPAND_FILL
	tab.add_theme_constant_override("separation", 9)
	return tab


func _ready() -> void:
	_build()


func select(scope: int, history: bool = false) -> void:
	kept.merge({"scope": scope, "history": history}, true)
	kept.erase("scroll")
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var scope: int = kept.get("scope", 0)
	var country: Dictionary = Data.countries[career.player.country]
	var row: HBoxContainer = HBoxContainer.new()
	add_child(row)
	var labels: Array[String] = [country.name if country.name.length() <= 14 else Lang.t("Ton pays"), Data.continents[Data.continent_of[career.player.country]].name, Lang.t("Monde"), Lang.t("Rivaux")]
	for i in labels.size():
		var b: Button = _toggle(labels[i], scope == i, select.bind(i))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.clip_text = true
		row.add_child(b)
	if scope == RIVALS:
		_build_rivals()
	else:
		_build_belt(career.world.belts_for(career.player)[scope])


func _toggle(content: String, on: bool, action: Callable) -> Button:
	var b: Button = Poster.button(content, action)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	b.add_theme_font_size_override("font_size", Phone.pick(19, 18))
	return b


func _scroll() -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = Phone.SLACK
	add_child(scroll)
	return scroll


# --- Ceinture et classement --------------------------------------------------

func _build_belt(index: int) -> void:
	var world: World = career.world
	var belt: Dictionary = world.belts[index]
	var history: bool = kept.get("history", false)
	var detailed: bool = kept.get("stats", false) and not history and Data.workshop
	var ranked: Array = world.scope_ranking(index)
	add_child(_curve_card(ranked) if detailed else _champion_card(index))
	var rank: int = ranked.find(career.player) + 1
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	add_child(line)
	var reigns: Array[Dictionary] = world.reigns(index)
	var note: Label = Poster.text(_record_line(reigns) if history else _standing(index, rank), 15, true)
	note.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(note)
	var flip: Button = _toggle(Lang.t("Classement") if history else Lang.t("Palmarès"), false, func() -> void: select(kept.get("scope", 0), not history))
	flip.custom_minimum_size.x = 130
	flip.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(flip)
	if Data.workshop and not history:
		var stats: Button = _toggle(Lang.t("Stats"), detailed, func() -> void:
			kept.stats = not detailed
			_build())
		stats.custom_minimum_size.x = 80
		stats.size_flags_vertical = SIZE_SHRINK_CENTER
		line.add_child(stats)
	if not history and not detailed:
		add_child(_callout_line())
	if detailed:
		add_child(_stats_header())
	var list: RankingList = ReignList.new() if history else RankingList.new()
	list.colors = colors
	list.world = world
	list.belt = index
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	var scroll: ScrollContainer = _scroll()
	if history:
		list.show_ranking(reigns)
	else:
		list.detailed = detailed
		list.cut = world.title_cut(index)
		for rival in career.rivals():
			list.rivals[rival.id] = true
		list.pickable = true
		list.mouse_filter = MOUSE_FILTER_PASS
		list.picked.connect(_provoke)
		list.show_ranking(ranked)
	scroll.add_child(list)
	var start: float = kept.get("scroll", 0.0 if history else maxf(0.0, (rank - 6) * RankingList.row_height()))
	# La barre ne connaît sa longueur qu'après la mise en page.
	await get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.scroll_vertical = int(start)
		scroll.get_v_scroll_bar().value_changed.connect(func(v: float) -> void: kept.scroll = v)


func _provoke(foe: Boxer) -> void:
	get_tree().call_group("main", "open_callout", foe)


## Où en sont les provocations : comment faire, ou ce qu'il faut attendre.
func _callout_line() -> Label:
	var waiting: Dictionary = Callouts.pending(career)
	var left: int = Callouts.weeks_left(career)
	var words: String = Lang.t("Touche un boxeur pour le provoquer.")
	if not waiting.is_empty():
		words = Lang.t("%s attend ton combat.") % waiting.boxer.full_name()
	elif left > 0:
		words = Lang.t("Prochaine provocation dans %d semaine%s.") % [left, Lang.s(left)]
	var line: Label = Poster.title(words, Phone.pick(20, 19), colors.main)
	Poster.fit(line, 14)
	return line


func _champion_card(index: int) -> PanelContainer:
	var world: World = career.world
	var belt: Dictionary = world.belts[index]
	var holder: Boxer = world.by_id.get(belt.holder)
	var panel: PanelContainer = PanelContainer.new()
	if holder != null and not holder.is_player:
		panel.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		panel.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
				_provoke(holder))
	panel.add_theme_stylebox_override("panel", Poster.box(colors.second, colors.ink, 3, 12))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	if Phone.on and not Phone.tall:
		# Couché, une seule ligne : la place va au classement.
		var line: Label = Poster.title("%s : %s" % [belt.name, Lang.t("Titre vacant") if holder == null else holder.full_name()], 21)
		line.size_flags_horizontal = SIZE_EXPAND_FILL
		Poster.fit(line, 14)
		row.add_child(line)
		return panel
	if holder != null:
		var look: Dictionary = career.look if holder.is_player else Poster.look_of(holder)
		var face: Portrait = Portrait.create(colors, look)
		face.custom_minimum_size = Phone.pick(Vector2(74, 88), Vector2(64, 76))
		row.add_child(face)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override("separation", 1)
	row.add_child(middle)
	middle.add_child(_clipped(belt.name))
	var name_: Label = Poster.title(Lang.t("Titre vacant") if holder == null else holder.full_name(), 27)
	Poster.fit(name_, 14)
	middle.add_child(name_)
	if holder == null:
		middle.add_child(Poster.text(Lang.t("Les deux premiers vont se le disputer."), 14, true))
	else:
		middle.add_child(_clipped(Lang.t("Depuis %s, %s") % [Poster.span(world.week - belt.since, true), Poster.defenses(belt.defenses)]))
	row.add_child(BeltArt.create(colors, belt.scope, Phone.pick(Vector2(176, 88), Vector2(116, 58))))
	return panel


## Outil de test : combien de boxeurs dans chaque fourchette, sur le classement affiché.
func _curve_card(ranked: Array) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Poster.box(colors.second, colors.ink, 3, 8))
	var chart: Control = Control.new()
	chart.custom_minimum_size.y = 96
	panel.add_child(chart)
	var counts: PackedInt32Array = career.world.count_bands(ranked)
	var most: int = maxi(1, Array(counts).max())
	chart.draw.connect(func() -> void:
		var font: Font = ThemeDB.fallback_font
		var step: float = chart.size.x / counts.size()
		for i in counts.size():
			var low: int = int(Data.balance.world.stat_bands[i][0])
			var tall: float = 58.0 * counts[i] / most
			chart.draw_rect(Rect2(i * step + 5, 78 - tall, step - 10, tall), colors.main)
			chart.draw_string(font, Vector2(i * step, 74 - tall), str(counts[i]), HORIZONTAL_ALIGNMENT_CENTER, step, 14, colors.ink)
			chart.draw_string(font, Vector2(i * step, 94), "%d-%d" % [low, low + int(Data.balance.world.stat_range)], HORIZONTAL_ALIGNMENT_CENTER, step, 13, colors.ink))
	return panel


func _stats_header() -> Control:
	var header: Control = Control.new()
	header.custom_minimum_size.y = 16
	header.draw.connect(func() -> void:
		var font: Font = ThemeDB.fallback_font
		# La liste, au-dessous, laisse la place de la barre de défilement.
		var width: float = header.size.x - 8.0
		for i in Boxer.STAT_COUNT + 1:
			var label: String = Data.balance.stats.labels[i].left(3) if i < Boxer.STAT_COUNT else Lang.t("Min-max")
			header.draw_string(font, Vector2(RankingList.column(width, i) - 70.0, 13), label, HORIZONTAL_ALIGNMENT_RIGHT, 70, 13, colors.ink))
	return header


func _standing(index: int, rank: int) -> String:
	var belt: Dictionary = career.world.belts[index]
	var places: int = career.places_to_title(index)
	if belt.holder == career.player.id:
		return Lang.t("La ceinture est à toi. Défends-la avant %s.") % Poster.span(career.defense_weeks_left())
	var place: String = Lang.t("Tu es n° %d. ") % rank
	if not career.world.can_challenge(career.player, index):
		return place + Lang.t("Tu portes déjà une ceinture au-dessus de celle-ci.")
	if places == 0:
		return place + Lang.t("Tu peux jouer le titre : l'affiche est dans Combats.")
	return place + Lang.t("Encore %d place%s pour jouer le titre, au-dessus du trait.") % [places, Lang.s(places)] \
		+ ("" if belt.scope == "world" or (Phone.on and not Phone.tall) else Lang.t(" Les stars, elles, visent plus haut."))


func _record_line(reigns: Array[Dictionary]) -> String:
	if reigns.is_empty():
		return Lang.t("Personne n'a encore porté cette ceinture.")
	var best: Dictionary = reigns[0]
	for r in reigns:
		if r.defenses > best.defenses:
			best = r
	return Lang.t("Record : %s, %s. En couleur, les tiens.") % [best.name, Poster.defenses(best.defenses)]


# --- Rivaux ------------------------------------------------------------------

func _build_rivals() -> void:
	var found: Array[Boxer] = career.rivals().slice(0, int(Data.rivals.shown))
	var former: Array[Boxer] = career.former_rivals().slice(0, int(Data.rivals.shown))
	if found.is_empty() and former.is_empty():
		add_child(Poster.title(Lang.t("Personne ne t'en veut"), 30))
		add_child(Poster.text(Lang.t("Un rival, c'est quelqu'un qui t'a battu, ou que tu as croisé deux fois. Ça viendra vite."), 16, true))
		return
	var scroll: ScrollContainer = _scroll()
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for boxer in found:
		list.add_child(_rival_card(boxer))
	if not former.is_empty():
		list.add_child(Poster.title(Lang.t("Anciens rivaux"), 24))
		list.add_child(Poster.text(Lang.t("Trop souvent battus, ils ne te défient plus."), 14, true))
	for boxer in former:
		list.add_child(_rival_card(boxer))


func _rival_card(b: Boxer) -> PanelContainer:
	var world: World = career.world
	var tally: Dictionary = career.met[b.id]
	var panel: PanelContainer = PanelContainer.new()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var face: Portrait = Portrait.create(colors, Poster.look_of(b), false, -1.0)
	face.custom_minimum_size = Vector2(80, 104)
	row.add_child(face)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 1)
	row.add_child(middle)
	var name_: Label = Poster.title(b.full_name(), 25)
	Poster.fit(name_, 14)
	middle.add_child(name_)
	var status: String = Lang.t("%s, %d ans, n° %d %s") % [Data.styles[b.style].name, int(b.age(world.week)), world.rank_nation(b), Lang.among(Data.countries[b.country])]
	if b.belt >= 0:
		status = Lang.t("%s, %d ans") % [world.belts[b.belt].name, int(b.age(world.week))]
	for fact: String in [status, Lang.t("Il y a %s : %s") % [Poster.span(world.week - tally.week, true), [[Lang.t("défaite aux points"), Lang.t("défaite avant la limite")], [Lang.t("victoire aux points"), Lang.t("victoire avant la limite")]][int(tally.won)][int(tally.ko)]]]:
		var label: Label = Poster.text(fact, 14)
		Poster.fit(label, 11)
		middle.add_child(label)
	var words: String = career.taunt(b.id)
	if words != "":
		middle.add_child(Poster.text(Lang.t("« %s »") % words, 15, true))
	var right: VBoxContainer = VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.custom_minimum_size.x = 92
	right.add_theme_constant_override("separation", 0)
	row.add_child(right)
	var s: PackedInt32Array = career.score(b.id)
	for label: Label in [Poster.title(Lang.t("%d à %d") % [s[0], s[1]], 36, colors.main), Poster.text(Lang.t("toi, puis lui"), 13)]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		right.add_child(label)
	var go: Button = _toggle(Lang.t("Provoquer"), false, _provoke.bind(b))
	go.toggle_mode = false
	right.add_child(go)
	return panel


func _clipped(content: String) -> Label:
	var label: Label = Poster.text(content, 14)
	label.clip_text = true
	return label
