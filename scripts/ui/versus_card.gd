class_name VersusCard
extends Control
## Affiche de face-à-face, avant un combat de titre ou les retrouvailles avec un rival.
## Le décor s'imprime une fois ; les deux boxeurs entrent en glissant sur un calque à part.

signal closed

## Bandeaux du haut et du bas.
const TOP: float = 104.0
const BOTTOM: float = 164.0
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
var speed: float = 1.0
var clock: float = 0.0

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
	return Rect2(0, TOP, size.x, size.y - TOP - BOTTOM)


## Bord du partage en biais, à une hauteur donnée.
func _split(y: float) -> float:
	return size.x * 0.5 + (size.y * 0.5 - y) * 0.22


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), colors.second)
	Press.rays(self, Vector2(size.x * 0.76, size.y * 0.46), 22, Press.dots(colors.main, 0.45))
	Press.flat(self, [Vector2.ZERO, Vector2(_split(0), 0), Vector2(_split(size.y), size.y), Vector2(0, size.y)], colors.main)
	# Rayons du côté du héros, coupés au ras du partage.
	var half: PackedVector2Array = [Vector2.ZERO, Vector2(_split(0), 0), Vector2(_split(size.y), size.y), Vector2(0, size.y)]
	var at: Vector2 = Vector2(size.x * 0.24, size.y * 0.46)
	for i in 22:
		var a: float = TAU * i / 22.0 + 0.05
		var ray: PackedVector2Array = [at + Vector2.from_angle(a) * 40, at + Vector2.from_angle(a) * 1500, at + Vector2.from_angle(a + PI / 22) * 1500]
		for q: PackedVector2Array in Geometry2D.intersect_polygons(ray, half):
			Press.fill(self, q, Press.dots(colors.ink, 0.4))


func _draw_faces() -> void:
	var s: float = (size.y - TOP - BOTTOM) / 152.0
	for i: int in [1, 0]:
		var facing: float = 1.0 if i == 0 else -1.0
		var off: float = (1.0 - ease(clampf(clock / SLIDE, 0.0, 1.0), 0.3)) * size.x * 0.5
		var p: Dictionary = Figure.pose("")
		p.merge({"gf": Vector2(70, -150), "gb": Vector2(30, -140)}, true)
		Figure.draw(_faces, Vector2(size.x * (0.23 if i == 0 else 0.77) - facing * (20 * s + off), TOP + 312 * s), s, facing, p, looks[i], colors)
	# Le partage passe devant les épaules.
	_faces.draw_line(Vector2(_split(TOP), TOP), Vector2(_split(size.y), size.y), colors.ink, 18.0, true)
	_faces.draw_line(Vector2(_split(TOP), TOP), Vector2(_split(size.y), size.y), colors.paper, 7.0, true)


func _draw_center() -> void:
	var ci: Control = _center
	ci.draw_rect(Rect2(0, 0, size.x, TOP), colors.ink)
	ci.draw_rect(Rect2(0, TOP - 5, size.x, 5), colors.paper)
	var fit: int = 66
	while fit > 30 and Poster.FONT.get_string_size(headline, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > size.x - 80:
		fit -= 4
	_text(ci, headline, Vector2(size.x * 0.5, TOP * 0.5 + fit * 0.34), fit, colors.paper)
	var y: float = size.y - BOTTOM
	ci.draw_rect(Rect2(0, y, size.x, BOTTOM), colors.ink)
	ci.draw_rect(Rect2(0, y, size.x, 5), colors.paper)
	for i in 2:
		ci.draw_string(Poster.FONT, Vector2(36 if i == 0 else size.x * 0.5 + 60, y + 50), names[i],
			HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT, size.x * 0.5 - 96, 42, colors.paper if i == 0 else colors.second)
	if not score.is_empty():
		_text(ci, "%d - %d" % [score[0], score[1]], Vector2(size.x * 0.5, y + 52), 46, colors.paper)
	if taunt != "":
		ci.draw_string(ThemeDB.fallback_font, Vector2(36, y + 88), Lang.t("« %s »") % taunt, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 72, 23, colors.paper)
	var pop: float = clampf((clock - SLIDE) / 0.18, 0.0, 1.0)
	if pop <= 0.0:
		return
	var k: float = 1.0 + (1.0 - pop) * 0.8
	var mid: Vector2 = Vector2(size.x * 0.5, TOP + (size.y - TOP - BOTTOM) * (0.36 if scope != "" else 0.5))
	Press.flat(ci, Press.star(mid, 13, 118 * k, 0.62, 0.1, 0.4), colors.ink)
	Press.flat(ci, Press.star(mid, 13, 104 * k, 0.6, 0.1, 0.4), colors.paper)
	_text(ci, "VS", mid + Vector2(0, 30 * k), int(84 * k), colors.main)
	if scope != "":
		BeltArt.paint(ci, scope, Transform2D(-0.03, Vector2.ONE * 1.45 * k, 0.0, Vector2(size.x * 0.5, y - 92)), colors)


func _text(ci: Control, content: String, at: Vector2, font_size: int, color: Color) -> void:
	var wide: float = Poster.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	ci.draw_string(Poster.FONT, at - Vector2(wide * 0.5, 0), content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
