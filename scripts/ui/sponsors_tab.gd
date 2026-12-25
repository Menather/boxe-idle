class_name SponsorsTab
extends VBoxContainer
## Onglet Sponsors : le contrat en cours, les sponsors intéressés, puis ceux qui attendent mieux.

var career: Career
var colors: Poster
## Où en était la liste, voir Phone.keep_scroll.
var places: Dictionary = {}


static func create(career_: Career, palette: Poster) -> SponsorsTab:
	var tab: SponsorsTab = SponsorsTab.new()
	tab.career = career_
	tab.colors = palette
	tab.size_flags_vertical = SIZE_EXPAND_FILL
	tab.add_theme_constant_override("separation", 10)
	return tab


## Change avec tout ce que l'onglet montre.
static func signature(career_: Career) -> Array:
	return [career_.deal.duplicate(), career_.courted.size(), career_.world.week]


func _ready() -> void:
	var fresh: Array = Sponsors.waiting(career, Sponsors.TOLD)
	Sponsors.mark(career, Sponsors.SEEN)
	var parts: Array = Phone.list(8)
	var list: VBoxContainer = parts[1]
	# Téléphone couché : pas la place de garder quoi que ce soit hors de la liste.
	var top: VBoxContainer = list if Phone.on and not Phone.tall else self
	top.add_child(_deal_card())
	add_child(parts[0])
	Phone.keep_scroll(parts[0], places, "sponsors")
	var open: Array = Sponsors.data.list.filter(func(s: Dictionary) -> bool: return career.courted.has(s.id) and s.id != career.deal.get("id", ""))
	# Les derniers venus et les plus gros d'abord.
	open.reverse()
	for sponsor: Dictionary in open:
		list.add_child(_card(sponsor, sponsor in fresh))
	for sponsor: Dictionary in Sponsors.data.list:
		if not career.courted.has(sponsor.id):
			list.add_child(_locked(sponsor))


## Le contrat en cours, ou l'invitation à en signer un.
func _deal_card() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Poster.box(colors.second, colors.ink, 3, 12))
	if career.deal.is_empty():
		var words: VBoxContainer = _column(null)
		panel.add_child(words)
		words.add_child(Poster.title(Lang.t("Ton short est à louer"), 25))
		words.add_child(Poster.text(Lang.t("Un seul contrat à la fois, pour au moins %d combats. Lis bien les petites lignes.") % Sponsors.data.engagement, 15, true))
		return panel
	var sponsor: Dictionary = Sponsors.current(career)
	var row: HBoxContainer = _row(panel, sponsor, false)
	var column: VBoxContainer = _column(row)
	_head(column, sponsor)
	var left: int = career.deal.left
	column.add_child(Poster.text(Lang.t("Encore %d combat%s sous contrat.") % [left, Lang.s(left)] if left > 0 else Lang.t("Engagement tenu : tu peux rester, ou signer ailleurs."), 15, true))
	var last: String = Sponsors.report(career)
	if last != "":
		column.add_child(Poster.text(Lang.t("Dernier combat. %s") % last, 15, true))
	if career.deal.earned > 0.0:
		column.add_child(Poster.title(Lang.t("Déjà touché : %s") % career.cash(career.deal.earned), 19))
	if Sponsors.is_free(career):
		column.add_child(_button(Lang.t("Rompre"), func() -> void: Sponsors.leave(career)))
	return panel


func _card(sponsor: Dictionary, fresh: bool) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	if fresh:
		panel.add_theme_stylebox_override("panel", colors.active_box())
	var row: HBoxContainer = _row(panel, sponsor, false)
	var column: VBoxContainer = _column(row)
	_head(column, sponsor)
	column.add_child(Poster.text(Lang.t("« %s »") % sponsor.text, 14, true))
	var go: Button = _button(Lang.t("Signer"), func() -> void: Sponsors.sign(career, sponsor.id))
	go.theme_type_variation = "Primary"
	go.disabled = not Sponsors.can_sign(career, sponsor.id)
	(column if Phone.on else row).add_child(go)
	return panel


func _locked(sponsor: Dictionary) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var column: VBoxContainer = _column(_row(panel, sponsor, true))
	column.modulate.a = 0.7
	var name_: Label = Poster.title(sponsor.name, 22)
	Poster.fit(name_, 16)
	column.add_child(name_)
	column.add_child(Poster.text(Sponsors.when_text(career, sponsor), 14, true))
	return panel


## Nom, ce qu'il apporte, et la contrainte.
func _head(column: VBoxContainer, sponsor: Dictionary) -> void:
	var name_: Label = Poster.title(sponsor.name, 25)
	Poster.fit(name_, 16)
	column.add_child(name_)
	var gain: Label = Poster.title(Sponsors.gain_text(sponsor), 21, colors.main if sponsor.id != career.deal.get("id", "") else colors.ink)
	Poster.fit(gain, 14)
	column.add_child(gain)
	column.add_child(Poster.text(Sponsors.clause_text(sponsor), 15, true))


func _row(panel: PanelContainer, sponsor: Dictionary, ghost: bool) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var side: float = 58.0 if ghost else Phone.pick(88.0, 74.0)
	row.add_child(SponsorArt.create(colors, sponsor.id, Vector2(side, side), ghost))
	return row


func _column(row: HBoxContainer) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 1)
	if row != null:
		row.add_child(column)
	return column


func _button(label: String, action: Callable) -> Button:
	var b: Button = Poster.button(label, action)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.size_flags_horizontal = SIZE_SHRINK_END if not Phone.on else SIZE_FILL
	b.custom_minimum_size.x = 104
	return b
