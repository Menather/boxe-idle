class_name Phone
extends RefCounted
## Mise en page pour téléphone : debout (`tall`) ou couché. Sur PC, `on` reste faux et rien ne change.
## main lit la fenêtre à chaque changement de taille et refait l'écran quand la mise en page change.

## Taille d'un pixel du jeu sur l'écran d'un téléphone, en pixels de page web : un texte
## de 17 en fait 14, un bouton de 54 en fait 44, la taille d'un doigt.
const ZOOM: float = 0.81
## En dessous de ces tailles, la mise en page déborde : tout rétrécit.
const TALL_WIDTH: float = 480.0
const WIDE: Vector2 = Vector2(800, 420)
## Au-delà, une tablette debout agrandit plutôt que d'étaler.
const TALL_WIDEST: float = 640.0
## Petit côté d'un téléphone couché, en pixels de page web.
const SHORT_SIDE: float = 500.0
const SLACK: int = 10

static var on: bool = false
static var tall: bool = false
## Pour les captures et les tests, qui n'ont pas d'écran tactile.
static var forced: bool = false


## Adapte le jeu à la fenêtre. Renvoie vrai quand la mise en page a changé.
static func fit(window: Window) -> bool:
	var before: Array = [on, tall]
	var page: Vector2 = Vector2(window.size) / maxf(DisplayServer.screen_get_scale(window.current_screen), 1.0)
	tall = page.y > page.x * 1.1
	on = tall or (page.y < SHORT_SIDE and (forced or DisplayServer.is_touchscreen_available()))
	var base: Vector2 = Vector2(1280, 720)
	if on:
		base = page / ZOOM
		base *= maxf(1.0, TALL_WIDTH / base.x if tall else maxf(WIDE.x / base.x, WIDE.y / base.y))
		if tall:
			base *= minf(1.0, TALL_WIDEST / base.x)
	if window.content_scale_size != Vector2i(base.round()):
		window.content_scale_size = Vector2i(base.round())
	return before != [on, tall]


## La valeur de la mise en page du moment. wide : téléphone couché, comme debout si absent.
static func pick(desk: Variant, tall_: Variant, wide: Variant = null) -> Variant:
	if not on:
		return desk
	return tall_ if tall or wide == null else wide


## Pose un dessin réglé pour un PC dans une zone plus petite : il se croit large de `width`.
## Avec `height`, il se croit au moins aussi haut, quitte à rétrécir encore.
static func shrink(drawing: Control, area: Rect2, width: float, height: float = 0.0) -> void:
	width = maxf(width, height * area.size.x / area.size.y)
	var k: float = area.size.x / width
	drawing.scale = Vector2(k, k)
	drawing.position = area.position
	drawing.size = area.size / k


## Un doigt posé sur un bouton ou une carte doit aussi pouvoir faire défiler la liste.
static func let_scroll(node: Node) -> void:
	if node is Control and node.mouse_filter == Control.MOUSE_FILTER_STOP and not node is ScrollBar and not node is VolumeBar:
		var parent: Node = node.get_parent()
		while parent is Control:
			if parent is ScrollContainer:
				node.mouse_filter = Control.MOUSE_FILTER_PASS
				return
			parent = parent.get_parent()


## Liste qui défile, au doigt ou à la molette, et sa colonne.
static func list(gap: int) -> Array:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = SLACK
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", gap)
	if on:
		# L'ascenseur ne colle pas aux boutons.
		var room: MarginContainer = MarginContainer.new()
		room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		room.add_theme_constant_override("margin_right", 8)
		room.add_child(column)
		scroll.add_child(room)
	else:
		scroll.add_child(column)
	return [scroll, column]


## Remet une liste reconstruite là où elle était, puis retient où on l'emmène.
static func keep_scroll(scroll: ScrollContainer, kept: Dictionary, key: String) -> void:
	# La barre ne connaît sa longueur qu'après la mise en page.
	await scroll.get_tree().process_frame
	if is_instance_valid(scroll) and scroll.is_inside_tree():
		scroll.scroll_vertical = int(kept.get(key, 0))
		scroll.get_v_scroll_bar().value_changed.connect(func(v: float) -> void: kept[key] = v)


## Écran en deux parts : le dessin en haut et le reste dessous, ou côte à côte, téléphone couché.
## share : part du dessin, 0 pour ce que laisse le reste. Renvoie la colonne du reste.
static func split(screen: Control, picture: Control, share: float) -> VBoxContainer:
	var halves: BoxContainer = BoxContainer.new()
	halves.vertical = tall
	halves.add_theme_constant_override("separation", 0)
	halves.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(halves)
	var room: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, 18 if side in ["left", "right"] else 12)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	room.add_child(column)
	for half: Control in [picture, room]:
		half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		half.size_flags_vertical = Control.SIZE_EXPAND_FILL
		halves.add_child(half)
	picture.size_flags_stretch_ratio = maxf(share, 0.01)
	room.size_flags_stretch_ratio = 1.0 - share
	if share == 0.0:
		picture.size_flags_stretch_ratio = 1.0
		room.size_flags_vertical = Control.SIZE_FILL
	return column
