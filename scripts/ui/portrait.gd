class_name Portrait
extends Control
## Buste ou silhouette entière sur fond d'affiche.

var colors: Poster
var look: Dictionary = {}
var full: bool = false
var facing: float = 1.0
var pose_name: String = ""


static func create(colors_: Poster, look_: Dictionary, full_: bool = false, facing_: float = 1.0) -> Portrait:
	var p: Portrait = Portrait.new()
	p.colors = colors_
	p.look = look_
	p.full = full_
	p.facing = facing_
	p.clip_contents = true
	return p


func _process(_delta: float) -> void:
	if full:
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), colors.second if int(look.get("color", 0)) == 0 else colors.paper)
	var center: Vector2 = Vector2(size.x * 0.5, size.y * 0.42)
	var ray: Color = colors.paper if int(look.get("color", 0)) == 0 else colors.second
	for i in 10:
		var a: float = TAU * i / 10.0
		draw_colored_polygon([center, center + Vector2.from_angle(a) * 900, center + Vector2.from_angle(a + TAU / 20.0) * 900], ray)
	var p: Dictionary = Figure.pose(pose_name)
	if full:
		p.hip += Vector2(0, sin(Time.get_ticks_msec() * 0.004) * 4.0)
		p.gf += Vector2(0, cos(Time.get_ticks_msec() * 0.004) * 4.0)
		var s: float = minf(size.y / (420.0 if pose_name == "win" else 350.0), size.x / 210.0)
		Figure.draw(self, Vector2(size.x * 0.5 - 8 * facing, size.y - 24), s, facing, p, look, colors)
	else:
		var s: float = size.y / 120.0
		Figure.draw(self, Vector2(size.x * 0.44, size.y * 0.42 + 268 * s), s, facing, p, look, colors)
	draw_rect(Rect2(Vector2.ZERO, size), colors.ink, false, 5.0 if full else 4.0)
