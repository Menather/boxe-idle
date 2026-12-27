class_name Portrait
extends Control
## Buste ou silhouette entière sur fond d'affiche.

var colors: Poster
var look: Dictionary = {}
var full: bool = false
var facing: float = 1.0
var gloves: bool = true
var pose_name: String = ""
## Pas encore rencontré : tout à l'encre, seule la silhouette se devine.
var shadow: bool = false
## Portée de la ceinture portée à la taille, en pied seulement.
var belt: String = ""
## Pays du drapeau brandi avec la pose « flag ».
var country: String = ""

var _boxer: Control


static func create(colors_: Poster, look_: Dictionary, full_: bool = false, facing_: float = 1.0) -> Portrait:
	var p: Portrait = Portrait.new()
	p.colors = colors_
	p.look = look_
	p.full = full_
	p.facing = facing_
	return p


## Fête un titre : drapeau du pays, ou ceinture soulevée pour un continent et le monde.
func celebrate(scope: String, country_: String) -> void:
	belt = scope
	country = country_
	pose_name = "flag" if scope == "nation" else "lift"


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
	if full and pose_name in ["flag", "lift"]:
		_draw_champion(p)
	elif full:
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
		var at: Vector2 = Vector2(size.x * 0.5 - 28 * s * facing, size.y * 0.5 + 276 * s)
		if shadow:
			for part: Dictionary in Figure.build(at, s, facing, p, look, gloves).parts:
				Press.flat(_boxer, part.poly, colors.ink)
		else:
			Figure.draw(_boxer, at, s, facing, p, look, colors, gloves)
	_boxer.draw_rect(Rect2(Vector2.ZERO, size), colors.ink, false, 5.0 if full else 4.0)


func _draw_champion(p: Dictionary) -> void:
	var clock: float = Time.get_ticks_msec() * 0.001
	var sway: float = sin(clock * 4.0) * 4.0
	p.hip += Vector2(0, sway)
	p.gf += Vector2(0, sway)
	p.gb += Vector2(0, sway)
	var s: float = minf((size.y - 60) / {"nation": 455.0, "continent": 432.0, "world": 462.0}[belt], size.x / 262.0)
	var f: Dictionary = Figure.build(Vector2(size.x * 0.5, size.y - 28), s, 1.0, p, look)
	if belt == "world":
		_confetti(clock)
	Figure.paint(_boxer, f, colors)
	var left: Vector2 = f.points.hand_b
	var right: Vector2 = f.points.hand_f
	if pose_name == "flag":
		BeltArt.paint(_boxer, belt, Transform2D(0.0, Vector2.ONE * s * 0.5, 0.0, f.points.waist), colors, 62.0)
		var grip: Vector2 = left + Vector2(4, 18) * s
		var pole: Vector2 = Vector2(-0.05, -1).normalized()
		var top: Vector2 = grip + pole * 158 * s
		var side: Vector2 = pole.orthogonal() * 3.4 * s
		var low: Vector2 = grip - pole * 44 * s
		FlagArt.paint(_boxer, country, Transform2D(pole.angle() + PI / 2, Vector2.ONE * s * 6.6, 0.0, top - pole * 10 * s + side), clock * 3.5, colors)
		Press.form(_boxer, [low - side, top - side, top + side, low + side], colors.paper, colors, 0.5 * s)
		Press.form(_boxer, Press.ellipse(top, 7 * s, 7 * s), colors.second, colors, 0.5 * s)
	else:
		var world: bool = belt == "world"
		var middle: Vector2 = (left + right) * 0.5 + Vector2(0, -20 if world else 2) * s
		BeltArt.paint(_boxer, belt, Transform2D(sin(clock * 2.0) * 0.03, Vector2.ONE * s * (1.08 if world else 0.72), 0.0, middle), colors, 116.0 if world else 144.0)
		if world:
			_glints(middle, s, clock)
	Figure.paint(_boxer, f, colors, ["glove_b", "thumb_b", "glove_f", "thumb_f"])


## Éclats qui s'allument tour à tour sur la ceinture mondiale.
func _glints(at: Vector2, s: float, clock: float) -> void:
	var spots: Array[Vector2] = [Vector2(-78, -38), Vector2(32, -62), Vector2(88, 6), Vector2(-30, 42), Vector2(2, -4)]
	for i in spots.size():
		var r: float = maxf(0.0, sin(clock * 2.6 + i * TAU / spots.size())) * 19.0 * s
		if r > 2.0:
			var shine: PackedVector2Array = Press.star(at + spots[i] * s, 4, r, 0.2, -PI / 2)
			Press.outline(_boxer, shine, colors.ink, 3.0 * s)
			Press.flat(_boxer, shine, colors.paper)


func _confetti(clock: float) -> void:
	var ground: float = size.y - 46
	for i in 34:
		var y: float = fposmod(Press.noise(i) * ground + clock * (34 + 30 * Press.noise(i + 50)), ground)
		var at: Vector2 = Vector2(Press.noise(i + 100) * size.x + sin(clock * 2 + i) * 7, y)
		var turn: Transform2D = Transform2D(clock * 2 + i, at)
		Press.fill(_boxer, turn * Press.box(-5, -3, 10, 6), [colors.paper, colors.ink, colors.paper, colors.main][i % 4])
