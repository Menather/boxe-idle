class_name VersusCard
extends Control
## Affiche de face-à-face, avant un combat de titre ou les retrouvailles avec un rival.
## Le décor s'imprime une fois ; les deux boxeurs entrent en glissant sur un calque à part.

signal closed

const SLIDE: float = 0.45

var colors: Poster
var looks: Array[Dictionary] = []
var names: Array[String] = ["", ""]
var headline: String = ""
## Portée de la ceinture en jeu, vide pour un simple rival.
var scope: String = ""
## Bilan entre les deux, vide pour une première rencontre.
var score: PackedInt32Array = []
var taunt: String = ""
## Place des boutons sous la réplique, sur téléphone couché.
var reserve: float = 0.0
var speed: float = 1.0
var clock: float = 0.0

## Bandeaux du haut et du bas.
var _top: float:
	get: return 84.0 if _narrow() else 104.0
var _bottom: float:
	get: return _foot()
var _faces: Control
var _center: Control


func _init() -> void:
	clip_contents = true
	material = Press.material()
	_faces = _layer(_draw_faces)
	_center = _layer(_draw_center)


func _layer(action: Callable) -> Control:
	var c: Control = Control.new()
	c.use_parent_material = true
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.draw.connect(action)
	add_child(c)
	return c


func _process(delta: float) -> void:
	var before: float = clock
	clock += delta * speed
	if before == 0.0:
		Sound.play("esquive", 6.0)
	if before < SLIDE and clock >= SLIDE:
		Sound.play("tampon")
	if before < 1.2:
		_faces.queue_redraw()
		_center.queue_redraw()
	if clock > Data.rivals.versus_seconds:
		close()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()


func close() -> void:
	if is_processing():
		set_process(false)
		closed.emit()


func picture() -> Rect2:
	return Rect2(0, _top, size.x, size.y - _top - _bottom)


## Hauteur du bandeau du bas.
func _foot() -> float:
	return 196.0 if _narrow() else 164.0


## Téléphone debout : l'adversaire en haut, le héros en bas.
func _narrow() -> bool:
	return size.x < size.y


## Bord du partage en biais, à une hauteur donnée.
func _split(y: float) -> float:
	return size.x * 0.5 + (size.y * 0.5 - y) * 0.22


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), colors.second)
	Press.rays(self, Vector2(size.x * 0.76, size.y * (0.25 if _narrow() else 0.46)), 22, Press.dots(colors.main, 0.45))
	_draw_half(self)


## Milieu de l'image, entre les bandeaux.
func _middle() -> float:
	return _top + (size.y - _top - _bottom) * 0.5


## Le côté du héros, sur `ci`.
func _draw_half(ci: Control) -> void:
	var half: PackedVector2Array = [Vector2.ZERO, Vector2(_split(0), 0), Vector2(_split(size.y), size.y), Vector2(0, size.y)]
	var at: Vector2 = Vector2(size.x * 0.24, size.y * 0.46)
	if _narrow():
		half = [Vector2(0, _middle() - 50), Vector2(size.x, _middle() + 50), size, Vector2(0, size.y)]
		at.y = size.y * 0.62
	Press.flat(ci, half, colors.main)
	# Rayons du côté du héros, coupés au ras du partage.
	for i in 22:
		var a: float = TAU * i / 22.0 + 0.05
		var ray: PackedVector2Array = [at + Vector2.from_angle(a) * 40, at + Vector2.from_angle(a) * 1500, at + Vector2.from_angle(a + PI / 22) * 1500]
		for q: PackedVector2Array in Geometry2D.intersect_polygons(ray, half):
			Press.fill(ci, q, Press.dots(colors.ink, 0.4))


func _draw_faces() -> void:
	if _narrow():
		_draw_stacked_faces()
		return
	var s: float = (size.y - _top - _bottom) / 152.0
	for i: int in [1, 0]:
		var facing: float = 1.0 if i == 0 else -1.0
		var off: float = (1.0 - ease(clampf(clock / SLIDE, 0.0, 1.0), 0.3)) * size.x * 0.5
		var p: Dictionary = Figure.pose("")
		p.merge({"gf": Vector2(70, -150), "gb": Vector2(30, -140)}, true)
		Figure.draw(_faces, Vector2(size.x * (0.23 if i == 0 else 0.77) - facing * (20 * s + off), _top + 312 * s), s, facing, p, looks[i], colors)
	# Le partage passe devant les épaules.
	_faces.draw_line(Vector2(_split(_top), _top), Vector2(_split(size.y), size.y), colors.ink, 18.0, true)
	_faces.draw_line(Vector2(_split(_top), _top), Vector2(_split(size.y), size.y), colors.paper, 7.0, true)


func _draw_stacked_faces() -> void:
	var s: float = minf((size.y - _top - _bottom) * 0.5 / 146.0, size.x / 190.0)
	for i: int in [1, 0]:
		var facing: float = 1.0 if i == 0 else -1.0
		var off: float = (1.0 - ease(clampf(clock / SLIDE, 0.0, 1.0), 0.3)) * size.x
		var p: Dictionary = Figure.pose("")
		p.merge({"gf": Vector2(70, -150), "gb": Vector2(30, -140)}, true)
		if i == 0:
			_draw_half(_faces)
		Figure.draw(_faces, Vector2(size.x * (0.36 if i == 0 else 0.64) - facing * (20 * s + off), (_middle() + 14 if i == 0 else _top + 6) + 312 * s), s, facing, p, looks[i], colors)
	for line: Array in [[colors.ink, 18.0], [colors.paper, 7.0]]:
		_faces.draw_line(Vector2(0, _middle() - 50), Vector2(size.x, _middle() + 50), line[0], line[1], true)


func _draw_center() -> void:
	_draw_bands()
	_draw_stamp()


## L'affiche en haut, les noms et le bilan en bas.
func _draw_bands() -> void:
	var ci: Control = _center
	ci.draw_rect(Rect2(0, 0, size.x, _top), colors.ink)
	ci.draw_rect(Rect2(0, _top - 5, size.x, 5), colors.paper)
	var fit: int = 66
	while fit > 30 and Poster.FONT.get_string_size(headline, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > size.x - (40 if _narrow() else 80):
		fit -= 4
	_text(ci, headline, Vector2(size.x * 0.5, _top * 0.5 + fit * 0.34), fit, colors.paper)
	var y: float = size.y - _bottom
	ci.draw_rect(Rect2(0, y, size.x, _bottom), colors.ink)
	ci.draw_rect(Rect2(0, y, size.x, 5), colors.paper)
	if _narrow():
		_draw_stacked_words(y)
	for i in 0 if _narrow() else 2:
		ci.draw_string(Poster.FONT, Vector2(36 if i == 0 else size.x * 0.5 + 60, y + 50), names[i],
			HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT, size.x * 0.5 - 96, 42, colors.paper if i == 0 else colors.second)
	if not score.is_empty() and not _narrow():
		_text(ci, "%d - %d" % [score[0], score[1]], Vector2(size.x * 0.5, y + 52), 46, colors.paper)
	if taunt != "" and not _narrow():
		ci.draw_string(ThemeDB.fallback_font, Vector2(36, y + 88), Lang.t("« %s »") % taunt, Phone.pick(HORIZONTAL_ALIGNMENT_RIGHT, HORIZONTAL_ALIGNMENT_LEFT), size.x - 72 - reserve, Phone.pick(23, 25), colors.paper)


func _draw_stamp() -> void:
	var ci: Control = _center
	var y: float = size.y - _bottom
	var pop: float = clampf((clock - SLIDE) / 0.18, 0.0, 1.0)
	if pop <= 0.0:
		return
	var k: float = (1.0 + (1.0 - pop) * 0.8) * (0.62 if _narrow() else 1.0)
	var mid: Vector2 = Vector2(size.x * 0.5, _middle() if _narrow() else _top + (size.y - _top - _bottom) * (0.36 if scope != "" else 0.5))
	Press.flat(ci, Press.star(mid, 13, 118 * k, 0.62, 0.1, 0.4), colors.ink)
	Press.flat(ci, Press.star(mid, 13, 104 * k, 0.6, 0.1, 0.4), colors.paper)
	_text(ci, "VS", mid + Vector2(0, 30 * k), int(84 * k), colors.main)
	if scope != "":
		BeltArt.paint(ci, scope, Transform2D(-0.03, Vector2.ONE * 1.45 * k, 0.0, Vector2(size.x * 0.5, y - 92)), colors)


func _draw_stacked_words(y: float) -> void:
	for i in 2:
		var fit: int = 34
		while fit > 20 and Poster.FONT.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > size.x - 130:
			fit -= 1
		_center.draw_string(Poster.FONT, Vector2(20, y + 42 + i * 40), names[i], HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT,
			size.x - 40, fit, colors.paper if i == 0 else colors.second)
	if not score.is_empty():
		_center.draw_string(Poster.FONT, Vector2(20, y + 46), "%d - %d" % [score[0], score[1]], HORIZONTAL_ALIGNMENT_RIGHT, size.x - 40, 36, colors.paper)
	if taunt != "":
		_center.draw_multiline_string(ThemeDB.fallback_font, Vector2(20, y + 118), Lang.t("« %s »") % taunt, HORIZONTAL_ALIGNMENT_CENTER, size.x - 40, 20, 3, colors.paper)


func _text(ci: Control, content: String, at: Vector2, font_size: int, color: Color) -> void:
	var wide: float = Poster.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	ci.draw_string(Poster.FONT, at - Vector2(wide * 0.5, 0), content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
