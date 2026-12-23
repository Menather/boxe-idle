class_name RankingList
extends Control
## Classement dessiné d'un bloc : des centaines de lignes sans créer de nœuds.

const ROW: float = 34.0

var colors: Poster
var world: World
var entries: Array = []
var belt: int = -1


func show_ranking(list: Array) -> void:
	entries = list
	custom_minimum_size.y = ROW * list.size()
	queue_redraw()


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	for i in entries.size():
		var b: Boxer = entries[i]
		var y: float = i * ROW
		var color: Color = colors.ink
		if b.is_player:
			draw_rect(Rect2(0, y, size.x, ROW), colors.main)
			color = colors.paper
		elif i % 2 == 1:
			draw_rect(Rect2(0, y, size.x, ROW), Color(colors.second, 0.35))
		draw_string(Poster.FONT, Vector2(8, y + 25), str(i + 1), HORIZONTAL_ALIGNMENT_RIGHT, 40, 22, color)
		if world.belts[belt].holder == b.id:
			draw_string(Poster.FONT, Vector2(52, y + 25), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, colors.main if not b.is_player else colors.paper)
		draw_string(font, Vector2(78, y + 23), b.full_name(), HORIZONTAL_ALIGNMENT_LEFT, size.x - 290, 17, color)
		draw_string(font, Vector2(size.x - 205, y + 23), "%d ans" % int(b.age(world.week)), HORIZONTAL_ALIGNMENT_RIGHT, 55, 15, color)
		draw_string(font, Vector2(size.x - 145, y + 23), "%d-%d" % [b.wins, b.losses], HORIZONTAL_ALIGNMENT_RIGHT, 62, 15, color)
		draw_string(Poster.FONT, Vector2(size.x - 78, y + 25), str(int(b.points)), HORIZONTAL_ALIGNMENT_RIGHT, 64, 20, color)
