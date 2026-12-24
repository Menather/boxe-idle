class_name NewsTab
extends VBoxContainer
## Onglet Actus : la une de la gazette, puis les brèves par rubrique.

const SHOWN: int = 40
const RUBRICS: Dictionary = {"": "Tout", "you": "Toi et eux", "title": "Titres", "ring": "Le ring", "echo": "Échos"}

var career: Career
var colors: Poster
## Choix gardé quand l'onglet se reconstruit : rubric.
var kept: Dictionary = {}


static func create(career_: Career, palette: Poster, kept_: Dictionary) -> NewsTab:
	var tab: NewsTab = NewsTab.new()
	tab.career = career_
	tab.colors = palette
	tab.kept = kept_
	tab.size_flags_vertical = SIZE_EXPAND_FILL
	tab.add_theme_constant_override("separation", 9)
	return tab


func _ready() -> void:
	_build()


func select(rubric: String) -> void:
	kept.rubric = rubric
	_build()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var world: World = career.world
	var line: HBoxContainer = HBoxContainer.new()
	line.visible = not Phone.on or Phone.tall
	add_child(line)
	var name_: Label = Poster.title(Lang.t("La gazette du ring"), 32)
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(name_)
	var issue: Label = Poster.title(Lang.t("N° %d") % world.week, 20, colors.main)
	issue.size_flags_vertical = SIZE_SHRINK_END
	line.add_child(issue)
	var front: Dictionary = Gazette.front(world.news, world.week)
	if not front.is_empty() and (not Phone.on or Phone.tall):
		add_child(_front_page(front))
	var row: HBoxContainer = HBoxContainer.new()
	add_child(row)
	var open: String = kept.get("rubric", "")
	for rubric: String in RUBRICS:
		var b: Button = Poster.button(Lang.t(RUBRICS[rubric]), select.bind(rubric))
		b.toggle_mode = true
		b.set_pressed_no_signal(rubric == open)
		b.add_theme_font_size_override("font_size", Phone.pick(18, 17))
		b.clip_text = Phone.on
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(b)
	var parts: Array = Phone.list(7)
	add_child(parts[0])
	var list: VBoxContainer = parts[1]
	# Couché, la une défile avec les brèves.
	if not front.is_empty() and Phone.on and not Phone.tall:
		list.add_child(_front_page(front))
	for i in range(world.news.size() - 1, -1, -1):
		var item: Dictionary = world.news[i]
		if not is_same(item, front) and (open == "" or Gazette.rubric(item) == open):
			list.add_child(_brief(item))
			if list.get_child_count() == SHOWN:
				break
	if list.get_child_count() == 0:
		list.add_child(Poster.text(Lang.t("Rien à signaler. Le rédacteur est à la pêche."), 16))


func _when(item: Dictionary) -> String:
	var ago: int = career.world.week - item.week
	return Lang.t("Cette sem.") if ago == 0 else Lang.t("Il y a %d sem.") % ago


func _front_page(item: Dictionary) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Poster.box(colors.second, colors.ink, 3, 12))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	# Un retraité a quitté le monde : la une paraît sans photo.
	var star: Boxer = career.world.by_id.get(item.who)
	if star != null:
		var face: Portrait = Portrait.create(colors, career.look if star.is_player else Poster.look_of(star))
		face.custom_minimum_size = Phone.pick(Vector2(92, 112), Vector2(76, 96))
		row.add_child(face)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 2)
	row.add_child(column)
	column.add_child(Poster.title(Lang.t("À la une. %s") % _when(item), 17, colors.main))
	var head: Label = Poster.title(item.head, Phone.pick(30, 25))
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(head)
	column.add_child(Poster.text(item.text, 16, true))
	return panel


func _brief(item: Dictionary) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var when: Label = Poster.title(_when(item), 17, colors.main)
	when.custom_minimum_size.x = Phone.pick(112, 104)
	row.add_child(when)
	var line: Label = Poster.text(item.text, 16, true)
	if item.player:
		line.add_theme_stylebox_override("normal", Poster.box(colors.second, Color.TRANSPARENT, 0, 6))
	elif item.get("rival", false):
		var edge: StyleBoxFlat = Poster.box(Color.TRANSPARENT, colors.main, 0, 6)
		edge.border_width_left = 5
		edge.content_margin_left = 12
		line.add_theme_stylebox_override("normal", edge)
	row.add_child(line)
	return row
