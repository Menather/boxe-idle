class_name Portrait
extends Control
## Buste ou silhouette entière sur fond d'affiche.

var colors: Poster
var look: Dictionary = {}
var full: bool = false
var facing: float = 1.0
var pose_name: String = ""
## Portée de la ceinture portée à la taille, en pied seulement.
var belt: String = ""

var _boxer: Control


static func create(colors_: Poster, look_: Dictionary, full_: bool = false, facing_: float = 1.0) -> Portrait:
	var p: Portrait = Portrait.new()
	p.colors = colors_
	p.look = look_
	p.full = full_
	p.facing = facing_
	return p


func _init() -> void:
	clip_contents = true
	material = Press.material()
	_boxer = Control.new()
	_boxer.use_parent_material = true
	_boxer.mouse_filter = MOUSE_FILTER_IGNORE
	_boxer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_boxer.draw.connect(_draw_boxer)
	add_child(_boxer)


func _process(_delta: float) -> void:
	if full and Engine.get_process_frames() % 2 == 0:
		_boxer.queue_redraw()


func _draw() -> void:
	var foe: bool = int(look.get("skin", 0)) == 1
	if full:
		var g: float = size.y - 46
		var sun: Vector2 = Vector2(size.x * 0.5, size.y * 0.46)
		Press.sky(self, Rect2(Vector2.ZERO, size), sun, minf(size.x * 0.42, size.y * 0.4), colors)
		draw_rect(Rect2(0, g, size.x, 60), colors.ink)
		draw_rect(Rect2(0, g, size.x, 4), colors.paper)
		Press.fill(self, Press.ellipse(Vector2(size.x * 0.5, g + 18), size.x * 0.36, 9), colors.main)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), colors.main if foe else colors.second)
		Press.rays(self, size * Vector2(0.5, 0.45), 9, Press.dots(colors.ink, 0.3), 0.2, 300)
	draw_rect(Rect2(Vector2.ZERO, size), colors.ink, false, 5.0 if full else 4.0)


func _draw_boxer() -> void:
	var p: Dictionary = Figure.pose(pose_name)
	if full:
		var beat: float = Time.get_ticks_msec() * 0.004
		p.hip += Vector2(0, sin(beat) * 4.0)
		p.gf += Vector2(0, cos(beat) * 4.0)
		var s: float = minf((size.y - 60) / (375.0 if pose_name == "win" else 318.0), size.x / 235.0)
		var points: Dictionary = Figure.draw(_boxer, Vector2(size.x * 0.5 - 6 * facing, size.y - 28), s, facing, p, look, colors)
		if belt != "":
			BeltArt.paint(_boxer, belt, Transform2D(0.0, Vector2.ONE * s * 0.5, 0.0, points.waist), colors, 62.0)
	else:
		var s: float = size.y / 124.0
		p.merge({"gf": Vector2(70, -150), "gb": Vector2(30, -140)}, true)
		Figure.draw(_boxer, Vector2(size.x * 0.5 - 28 * s * facing, size.y * 0.5 + 276 * s), s, facing, p, look, colors)
	_boxer.draw_rect(Rect2(Vector2.ZERO, size), colors.ink, false, 5.0 if full else 4.0)
