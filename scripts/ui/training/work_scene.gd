class_name WorkScene
extends TrainingScene
## Le travail, dessiné comme un entraînement : la charge dépend du grade.


## Rue du déménagement : l'immeuble à vider à gauche, le camion à remplir à droite.
func backdrop(_tier: int) -> void:
	Press.sky(bg, Rect2(Vector2.ZERO, size), Vector2(size.x * 0.42, g - 250), 230, colors)
	suburb()
	ground(bg)
	var w: float = size.x * 0.2
	form(Press.box(-20, -20, w + 20, g + 30), colors.main, 0.9, bg)
	for row in 2:
		var pane: Rect2 = Rect2(26, g - 420 + row * 112, w - 58, 74)
		bg.draw_rect(pane.grow(6), colors.ink)
		bg.draw_rect(pane, colors.paper if row == 0 else colors.second)
		bg.draw_rect(Rect2(pane.get_center().x - 2, pane.position.y, 4, pane.size.y), colors.ink)
		form(Press.box(pane.position.x - 12, pane.end.y + 4, pane.size.x + 24, 10), colors.paper, 0.4, bg)
	form(Press.box(24, g - 186, w - 48, 196), colors.ink, 0.7, bg)
	Press.shadow(bg, Vector2(size.x * 0.86, g + 30), 190, colors)


## Aller chargé, lancer dans le camion, retour les mains vides.
func actors(tier: int) -> void:
	var item: String = Data.work.jobs[tier].load
	var phase: float = fmod(clock / 5.2, 1.0)
	var door: float = size.x * 0.13
	var tail: float = size.x * 0.52
	var going: bool = phase < 0.56
	var walk: float = clampf(phase / 0.46, 0.0, 1.0) if going else 1.0 - clampf((phase - 0.6) / 0.4, 0.0, 1.0)
	var at: Vector2 = Vector2(lerpf(door, tail, walk), g + 24)
	var throwing: float = clampf((phase - 0.46) / 0.12, 0.0, 1.0)
	var c: float = clock * (7.0 if going else 9.5)
	var stepping: bool = walk > 0.0 and walk < 1.0
	Press.shadow(fg, at + Vector2(4, 4), 100, colors)
	var p: Dictionary = Figure.pose("stand")
	if stepping:
		p.merge({"hip": Vector2(2, 8 - absf(sin(c)) * 8), "lean": 0.08 if going else 0.14, "ff": stride(c) * 0.75, "fb": stride(c + PI) * 0.75,
			"gf": Vector2(34 - cos(c) * 40, -160 - cos(c) * 12), "gb": Vector2(4 + cos(c) * 40, -160 + cos(c) * 12)}, true)
	if going:
		p.merge({"gf": Vector2(66, -312).lerp(Vector2(128, -250), throwing), "gb": Vector2(-60, -312).lerp(Vector2(70, -262), throwing),
			"lean": 0.04 + throwing * 0.3}, true)
	var f: Dictionary = Figure.build(at, 1.0, 1.0 if going else -1.0, p, look, false)
	Figure.paint(fg, f, colors)
	if phase < 0.6:
		var held: Vector2 = Vector2(at.x + 4, at.y - 310 + p.hip.y)
		var bed: Vector2 = Vector2(size.x * 0.88, g - 84)
		var fly: float = clampf((phase - 0.5) / 0.1, 0.0, 1.0)
		var spot: Vector2 = held.lerp(bed, fly) - Vector2(0, sin(fly * PI) * 40)
		Loads.paint(fg, item, Transform2D(sin(c) * 0.04 if stepping else fly * 0.25, spot), colors)
		if throwing <= 0.0:
			Figure.paint(fg, f, colors, ["fist_f"])
	_truck()


func _truck() -> void:
	var x: float = size.x * 0.69
	var w: float = size.x - x + 30
	for cx: float in [x + 74, x + 190]:
		Press.flat(fg, Press.ellipse(Vector2(cx, g - 4), 40, 40, 0, 32), colors.ink)
		Press.flat(fg, Press.ellipse(Vector2(cx, g - 4), 17, 17, 0, 22), colors.paper)
	form(Press.box(x, g - 330, w, 280), colors.paper, 0.9)
	form(Press.box(x - 12, g - 60, w + 12, 18), colors.ink, 0.5)
	fg.draw_rect(Rect2(x, g - 116, w, 18), colors.main)
	var room: int = int(size.x - x - 26)
	fg.draw_string(Poster.FONT, Vector2(x + 16, g - 246), Lang.t("Déménagements"), HORIZONTAL_ALIGNMENT_LEFT, room, 28, colors.ink)
	fg.draw_string(Poster.FONT, Vector2(x + 16, g - 186), Lang.t("Lapoigne"), HORIZONTAL_ALIGNMENT_LEFT, room, 52, colors.main)
	fg.draw_string(Poster.FONT, Vector2(x + 16, g - 146), Lang.t("On casse, on recolle"), HORIZONTAL_ALIGNMENT_LEFT, room, 21, colors.ink)
