class_name TrophyRoom
extends Control
## La salle des trophées de la lignée, à la place de l'affiche d'entraînement : les anciens
## au mur, les trois ceintures, puis la vitrine. Dessinée une fois, rien n'y bouge.

const FRAMES: int = 6
const SHELF: int = 9
const SCOPES: Array[String] = ["nation", "continent", "world"]

var career: Career
var colors: Poster
## Hauteur réservée en bas à la légende.
var margin: float = 112.0

## Zones à survoler : Rect2 -> texte.
var _hints: Dictionary = {}


static func create(career_: Career, palette: Poster) -> TrophyRoom:
	var room: TrophyRoom = TrophyRoom.new()
	room.career = career_
	room.colors = palette
	room.clip_contents = true
	room.material = Press.material()
	return room


func _ready() -> void:
	# Les portraits sont des nœuds : le mur montre les derniers boxeurs, l'actuel à droite.
	var family: Array = TrophyTab.family(career)
	var shown: Array = family.slice(maxi(0, family.size() - FRAMES))
	var step: float = 104.0
	for i in FRAMES:
		var box: Panel = Panel.new()
		box.add_theme_stylebox_override("panel", Poster.box(colors.second, colors.ink, 7))
		box.size = Vector2(88, 100)
		box.anchor_left = 0.5
		box.anchor_right = 0.5
		box.offset_left = (i - FRAMES * 0.5) * step + 8
		box.offset_right = box.offset_left + 88
		box.offset_top = 24 + (i % 2) * 8
		box.offset_bottom = box.offset_top + 100
		add_child(box)
		if i >= shown.size():
			var wait: Label = Poster.title("?", 52, Color(colors.ink, 0.35))
			wait.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			wait.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			box.add_child(wait)
			box.tooltip_text = Lang.t("Un clou, un cadre vide : la place du suivant.")
			continue
		var face: Portrait = Portrait.create(colors, shown[i].look)
		face.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 7)
		face.mouse_filter = MOUSE_FILTER_IGNORE
		box.add_child(face)
		box.tooltip_text = "%s\n%s" % [shown[i].name, Life.record_of(shown[i])]


func _draw() -> void:
	_hints.clear()
	var floor_: float = size.y - margin
	draw_rect(Rect2(Vector2.ZERO, size), colors.main)
	Press.rays(self, Vector2(size.x * 0.5, 0), 18, Press.dots(colors.second, 0.45), 0.05, 1200)
	# La vitrine : montants, fond papier, trois étagères.
	var left: float = maxf(20.0, size.x * 0.5 - 330)
	var wide: float = size.x - left * 2
	var top: float = 146.0
	draw_rect(Rect2(left, top, wide, floor_ - top), colors.ink)
	draw_rect(Rect2(left + 10, top + 10, wide - 20, floor_ - top - 18), colors.paper)
	Press.fill(self, Press.box(left + 10, top + 10, wide - 20, 26), Press.dots(colors.ink, 0.35))
	var belts: float = 92.0
	for i in 3:
		var scope: String = SCOPES[i]
		var at: Vector2 = Vector2(left + wide * (i * 2 + 1) / 6.0, top + 10 + belts * 0.55)
		var count: int = career.lineage.reduce(func(sum: int, e: Dictionary) -> int: return sum + int(e.titles[scope]), int(career.titles_won[scope]))
		if count > 0:
			BeltArt.paint(self, scope, Transform2D(0.0, Vector2.ONE * 0.66, 0.0, at), colors)
		else:
			Press.fill(self, Press.ellipse(at, 32, 32), Press.dots(colors.ink, 0.2))
			Press.fill(self, Press.box(at.x - 92, at.y - 11, 184, 24), Press.dots(colors.ink, 0.2))
		_hints[Rect2(at - Vector2(95, 38), Vector2(190, 76))] = [Lang.t("Titre national : %s"), Lang.t("Titre continental : %s"), Lang.t("Titre mondial : %s")][i] % (
			Lang.t("encore à gagner") if count == 0 else Lang.t("gagné %d fois") % count)
	var all: Array = Life.all_trophies()
	var rows: int = ceili(float(all.size()) / SHELF)
	var shelf_top: float = top + 10 + belts
	var tall: float = (floor_ - 8 - shelf_top) / rows
	var won: Dictionary = Life.room(career)
	for r in rows:
		_plank(left + 10, shelf_top + r * tall, wide - 20)
	_plank(left + 10, floor_ - 8, wide - 20)
	var cell: float = (wide - 20) / SHELF
	for i in all.size():
		var trophy: Dictionary = all[i]
		var got: bool = won.has(trophy.id)
		var secret: bool = Life.is_hidden(trophy) and not got
		var s: float = minf(0.94, (tall - 16) / 98.0)
		var at: Vector2 = Vector2(left + 10 + cell * (i % SHELF + 0.5), shelf_top + (i / SHELF + 1) * tall - 47 * s)
		PropArt.paint(self, "secret" if secret else trophy.shape, Transform2D(0.0, Vector2(s, s), 0.0, at), colors, not got)
		_hints[Rect2(at - Vector2(cell, tall) * 0.5, Vector2(cell, tall))] = "%s\n%s" % ["???" if secret else trophy.name, Lang.t("« %s »") % trophy.hint if secret else Life.trophy_text(career, trophy)]


func _plank(x: float, y: float, w: float) -> void:
	draw_rect(Rect2(x, y, w, 9), colors.ink)
	draw_rect(Rect2(x, y + 2, w, 3), colors.second)


func _get_tooltip(at: Vector2) -> String:
	for area: Rect2 in _hints:
		if area.has_point(at):
			return _hints[area]
	return ""
