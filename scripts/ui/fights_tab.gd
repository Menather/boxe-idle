class_name FightsTab
extends VBoxContainer
## Onglet Combats : les affiches proposées, titres et rivaux en tête d'affiche, et le travail.

signal fight_requested(offer: Dictionary)
signal work_requested

var career: Career
var colors: Poster

## Où en était la liste, voir Phone.keep_scroll.
var places: Dictionary = {}

var _live: Array[Callable] = []


static func create(career_: Career, palette: Poster) -> FightsTab:
	var tab: FightsTab = FightsTab.new()
	tab.career = career_
	tab.colors = palette
	tab.size_flags_vertical = SIZE_EXPAND_FILL
	tab.add_theme_constant_override("separation", 10)
	return tab


func _process(_delta: float) -> void:
	for update in _live:
		update.call()


func _ready() -> void:
	var ready_: bool = career.can_fight()
	var parts: Array = Phone.list(8)
	var list: VBoxContainer = parts[1]
	# Téléphone couché : pas la place de garder quoi que ce soit hors de la liste.
	var top: VBoxContainer = list if Phone.on and not Phone.tall else self
	top.add_child(_popularity_strip())
	var info: Label = Poster.text("", 16, true)
	top.add_child(info)
	_live.append(func() -> void:
		if ready_:
			info.text = _advice()
		else:
			info.text = (Lang.t("Tu travailles encore %s. Tu peux déjà étudier les affiches.") if career.shift > 0.0 else Lang.t("Tu récupères encore %s. Tu peux déjà étudier les affiches.")) % [
				Poster.duration(maxf(career.shift, career.recovery))])
	add_child(parts[0])
	if Phone.on:
		Phone.keep_scroll(parts[0], places, "fights")
	for offer in career.offers:
		list.add_child(_offer_card(offer, ready_))
	top.add_child(_work_card(ready_))


## Popularité du joueur : son niveau, le chemin vers le suivant et ce qu'elle rapporte.
func _popularity_strip() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Poster.box(colors.second, colors.ink, 3, 12))
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	panel.add_child(column)
	var line: HBoxContainer = HBoxContainer.new()
	column.add_child(line)
	var name_: Label = Poster.title(career.popularity_name(), 25)
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	name_.clip_text = true
	line.add_child(name_)
	var next: String = career.popularity_name(career.popularity_level() + 1)
	line.add_child(Poster.text(Lang.t("Ensuite : %s") % next.to_lower() if next != "" else Lang.t("Tout le monde connaît ton nom"), 14))
	var gauge: ProgressBar = ProgressBar.new()
	gauge.show_percentage = false
	gauge.max_value = 1.0
	gauge.step = 0.0
	gauge.value = career.popularity_progress()
	gauge.custom_minimum_size.y = 12
	column.add_child(gauge)
	# L'explication laisse sa place aux affiches une fois la leçon apprise.
	panel.tooltip_text = Lang.t("Ta popularité fait tes pactoles. Elle monte quand tu grimpes au classement.")
	if career.popularity_level() < 2:
		column.add_child(Poster.text(panel.tooltip_text, 14, Phone.on))
	return panel


## Le champion est pressé, les autres se préparent.
func _advice() -> String:
	var left: int = career.defense_weeks_left()
	if left < 0:
		return Lang.t("Seuls combats et travail font passer les semaines. Prépare-toi.")
	return Lang.cap(Lang.t("Champion %s : %s pour défendre ta ceinture.") % [career.world.belts[career.player.belt].of, Poster.span(left)])


## Le travail, toujours visible sous les affiches : payé à coup sûr, sans gloire.
func _work_card(ready_: bool) -> PanelContainer:
	var job: Dictionary = career.job()
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", colors.active_box())
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var icon: Loads = Loads.create(colors, job.load)
	icon.custom_minimum_size = Phone.pick(Vector2(96, 88), Vector2(76, 88))
	row.add_child(icon)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 1)
	row.add_child(middle)
	var name_: Label = Poster.title(job.name, 25)
	Poster.fit(name_, 16)
	middle.add_child(name_)
	var left: int = career.shifts_to_promotion()
	var facts: Array[String] = [Lang.t("Ni gloire, ni bleus"),
			Lang.t("Promotion dans %d mission%s") % [left, Lang.s(left)] if left > 0 else Lang.t("Au sommet du métier"),
			Lang.t("%d semaines, %s de travail") % [int(Data.balance.career.work.weeks), Poster.duration(career.shift_seconds())]]
	for line: String in facts.slice(Phone.pick(0, 1)):
		var label: Label = Poster.text(line, 14)
		Poster.fit(label, 11)
		middle.add_child(label)
	var right: VBoxContainer = VBoxContainer.new()
	right.custom_minimum_size.x = Phone.pick(140, 132)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(right)
	var pay: Label = Poster.title("", 24, colors.main)
	_live.append(func() -> void: pay.text = career.cash(career.wage()))
	pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_captioned(Lang.t("Paie sûre") if not Phone.on else "", pay))
	var go: Button = Poster.button(Lang.t("Travailler"), func() -> void: work_requested.emit(), true)
	go.disabled = not ready_
	right.add_child(go)
	return panel


func _offer_card(offer: Dictionary, ready_: bool) -> PanelContainer:
	var b: Boxer = offer.boxer
	var panel: PanelContainer = PanelContainer.new()
	var special: Dictionary = Specials.of(offer)
	if offer.belt >= 0 or not special.is_empty():
		panel.add_theme_stylebox_override("panel", Poster.box(colors.second, colors.ink, 3, 12))
	var card: VBoxContainer = VBoxContainer.new()
	card.add_theme_constant_override("separation", 6)
	panel.add_child(card)
	if career.bill(offer) != "" or offer.has("called"):
		card.add_child(_billing(offer))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var face: Portrait = Portrait.create(colors, Poster.look_of(b) if special.is_empty() else Specials.look(special), false, -1.0)
	face.custom_minimum_size = Vector2(74, 88)
	if not special.is_empty():
		# Sa carte est plus haute : le portrait garde sa taille.
		face.size_flags_vertical = SIZE_SHRINK_BEGIN
	row.add_child(face)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 1)
	row.add_child(middle)
	var name_: Label = Poster.title(b.full_name() if not offer.fair else "%s, %s" % [b.first_name, b.called()], 25)
	if not special.is_empty():
		name_.text = special.name
	Poster.fit(name_, 16)
	middle.add_child(name_)
	var tag: String = Lang.t("Kermesse, hors classement")
	if offer.belt >= 0:
		tag = {0: Lang.t("Prétendant, n° %d %s"), 1: Lang.t("Champion en titre, %s"), -1: Lang.t("Titre vacant, il le veut aussi")}[offer.holder]
		if offer.holder == 0:
			tag = tag % [career.world.scope_ranking(offer.belt).find(b) + 1, career.among(offer.belt)]
		elif offer.holder == 1:
			tag = tag % Poster.defenses(career.world.belts[offer.belt].defenses)
	elif not special.is_empty():
		tag = Lang.cap(special.title)
	elif not offer.fair:
		tag = Lang.t("« %s », n° %d %s") % [b.called(), career.world.rank_nation(b), Lang.among(Data.countries[b.country])]
	var tag_label: Label = Poster.text(tag, 14)
	Poster.fit(tag_label, 11)
	middle.add_child(tag_label)
	var facts: Label = Poster.text(Lang.t("%s, %d ans, %s") % [Data.styles[b.style].name, int(b.age(career.world.week)),
		b.record() if not offer.fair else Lang.t("palmarès inconnu")], 14)
	if not special.is_empty():
		facts.text = Lang.t("Hors classement, à battre une fois") if special.has("weak") else Lang.t("Hors classement, pour rire")
	Poster.fit(facts, 11)
	middle.add_child(facts)
	if Specials.is_free(offer):
		middle.add_child(Poster.text(Lang.t("Rien à perdre, même battu"), 14, true))
	else:
		middle.add_child(Poster.text([Lang.t("Risque faible, %d semaines"), Lang.t("Risque moyen, %d semaines"), Lang.t("Risque élevé, %d semaines")][offer.risk] % offer.weeks, 14))
	var words: String = career.taunt(b.id)
	if not special.is_empty():
		words = Specials.line(career, special, "before")
	if words != "":
		middle.add_child(Poster.text(Lang.t("« %s »") % words, 14, true))
	if special.has("weak"):
		middle.add_child(Poster.text(special.weak.text if career.knows_weakness(special.id) else Lang.t("Point faible : à découvrir avec les consignes du coin."), 14, true))
	var odds: Label = Poster.title("", Phone.pick(32, 28), colors.main if offer.belt < 0 and special.is_empty() else colors.ink)
	_live.append(func() -> void: odds.text = Lang.percent(roundi(offer.chance * 100)))
	var purse: Label = Poster.title(career.cash(offer.purse), 21)
	var loss: Label = Poster.text(career.cash(offer.purse_loss), 14)
	var go: Button = Poster.button(Lang.t("Combattre"), func() -> void: fight_requested.emit(offer), true)
	go.disabled = not ready_
	if Phone.on:
		# Les chiffres et le bouton sous le portrait, pour laisser le nom respirer.
		var foot: HBoxContainer = HBoxContainer.new()
		foot.add_theme_constant_override("separation", 14)
		card.add_child(foot)
		for cell: Array in [["Chances", odds], ["Pactole", purse], ["Si défaite", loss]]:
			foot.add_child(_cell(Lang.t(cell[0]), cell[1]))
		go.size_flags_horizontal = SIZE_EXPAND_FILL
		go.size_flags_vertical = SIZE_SHRINK_END
		foot.add_child(go)
		return panel
	var right: VBoxContainer = VBoxContainer.new()
	right.custom_minimum_size.x = 140
	right.add_theme_constant_override("separation", 0)
	row.add_child(right)
	for label: Label in [odds, purse]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_captioned(Lang.t("Chances"), odds))
	right.add_child(_captioned(Lang.t("Pactole"), purse))
	right.add_child(_captioned(Lang.t("Si défaite"), loss))
	right.add_child(go)
	return panel


## Un chiffre sous son titre, pour les cartes de téléphone.
func _cell(caption: String, value: Label) -> VBoxContainer:
	var cell: VBoxContainer = VBoxContainer.new()
	cell.add_theme_constant_override("separation", -2)
	cell.add_child(Poster.text(caption, 16))
	value.size_flags_vertical = SIZE_EXPAND | SIZE_SHRINK_END
	cell.add_child(value)
	return cell


## Bandeau d'un combat qui compte : la ceinture en jeu, ou les comptes avec un rival.
func _billing(offer: Dictionary) -> Control:
	var strip: PanelContainer = PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Poster.box(colors.ink, colors.ink, 0, 10))
	var line: HBoxContainer = HBoxContainer.new()
	strip.add_child(line)
	var words: String = career.bill(offer)
	if offer.has("called"):
		words = Lang.t("%s, il attend %s") % [words if words != "" else Lang.t("Tu l'as provoqué"), Poster.span(offer.called - career.world.week)]
	var name_: Label = Poster.title(words, 24, colors.paper)
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	Poster.fit(name_, 16)
	line.add_child(name_)
	if offer.rival:
		var s: PackedInt32Array = career.score(offer.boxer.id)
		line.add_child(Poster.title(Lang.t("Toi %d, lui %d") % [s[0], s[1]], 20, colors.second))
	if offer.belt >= 0:
		line.add_child(BeltArt.create(colors, career.world.belts[offer.belt].scope, Vector2(124, 40)))
	return strip


func _captioned(caption: String, value: Label) -> HBoxContainer:
	var line: HBoxContainer = HBoxContainer.new()
	var name_: Label = Poster.text(caption, 13)
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(name_)
	line.add_child(value)
	return line
