class_name NewsTab
extends VBoxContainer
## Onglet Actus : la gazette, où le joueur et ses rivaux ressortent.

const SHOWN: int = 40

var world: World
var colors: Poster


static func create(world_: World, palette: Poster) -> NewsTab:
	var tab: NewsTab = NewsTab.new()
	tab.world = world_
	tab.colors = palette
	tab.size_flags_vertical = SIZE_EXPAND_FILL
	tab.add_theme_constant_override("separation", 10)
	return tab


func _ready() -> void:
	add_child(Poster.title("La gazette du ring", 32))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	var news: Array[Dictionary] = world.news
	for i in range(news.size() - 1, maxi(-1, news.size() - 1 - SHOWN), -1):
		var item: Dictionary = news[i]
		var row: HBoxContainer = HBoxContainer.new()
		var ago: int = world.week - item.week
		var when: Label = Poster.title("Cette sem." if ago == 0 else "Il y a %d sem." % ago, 17, colors.main)
		when.custom_minimum_size.x = 112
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
		list.add_child(row)
	if news.is_empty():
		list.add_child(Poster.text("Rien à signaler. Le rédacteur est à la pêche.", 16))
