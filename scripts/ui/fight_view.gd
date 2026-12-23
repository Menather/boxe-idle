class_name FightView
extends Control
## Rejoue un combat déjà calculé, événement par événement.

signal finished

const SIZE: float = 1.24

var colors: Poster
var fighters: Array[Boxer] = []
var looks: Array[Dictionary] = []
var result: FightEngine.Result
var headline: String = ""
var speed: float = 1.0
var clock: float = -1.6

var _phrases: Dictionary = Data._load("phrases")
var _next: int = 0
var _health: PackedFloat32Array = [100, 100]
var _shown: PackedFloat32Array = [100, 100]
var _energy: PackedFloat32Array = [1, 1]
var _moves: Array[Dictionary] = [{"name": "", "at": -9.0, "length": 0.1}, {"name": "", "at": -9.0, "length": 0.1}]
var _down: Array[Dictionary] = [{}, {}]
var _impact: Dictionary = {}
var _round: int = 1
var _round_at: float = -1.6
var _comment: String = ""
var _comment_at: float = -9.0
var _done: bool = false


func skip() -> void:
	if not _done:
		_done = true
		finished.emit()


func _process(delta: float) -> void:
	clock += delta * speed
	while _next < result.events.size() and result.events[_next].t <= clock:
		_play(result.events[_next])
		_next += 1
	for i in 2:
		_shown[i] = lerpf(_shown[i], maxf(0.0, _health[i]), 1.0 - exp(-delta * 9.0 * speed))
	if clock > result.duration + 2.6:
		skip()
	queue_redraw()


func _play(e: Dictionary) -> void:
	match e.type:
		"round":
			_round = e.round
			_round_at = clock
			_down = [{}, {}]
			if e.round > 1:
				_say(_pick("round"))
		"punch":
			var foe: int = 1 - e.who
			_health = e.health
			_energy = e.energy
			_moves[e.who] = {"name": e.kind, "at": clock, "length": 0.36}
			var reply: String = ("hit_body" if e.kind == "body" else "hit") if e.hit else ("slip" if _next % 2 == 0 else "block")
			_moves[foe] = {"name": reply, "at": clock + 0.08, "length": 0.4}
			if e.hit:
				_impact = {"at": clock + 0.08, "on": foe, "body": e.kind == "body", "big": e.damage > 5.0, "word": _pick("impact")}
				if e.damage > 6.5:
					_say(_pick("hit").format({"nom": fighters[e.who].first_name, "coup": Data.balance.fight_engine.punches[e.kind].label}))
			elif e.kind in ["hook", "uppercut"] and clock - _comment_at > 5.0:
				_say(_pick("miss").format({"nom": fighters[e.who].first_name}))
		"down":
			_health = e.health
			_down[e.who] = {"at": clock, "up": e.up}
			_say(_pick("down").format({"nom": fighters[e.who].first_name}))


func _pick(kind: String) -> String:
	var list: Array = _phrases[kind]
	return list[(_next * 7 + int(clock)) % list.size()]


func _say(line: String) -> void:
	_comment = line
	_comment_at = clock


func _pose(i: int) -> Dictionary:
	var over: bool = clock > result.duration + 0.4
	var bob: Dictionary = Figure.GUARD.duplicate()
	var tired: float = 1.0 - _energy[i]
	var beat: float = clock * (5.2 - tired * 2.0) + i * 1.3
	bob = Figure.blend(bob, Figure.pose("tired"), clampf(tired - 0.35, 0.0, 0.6))
	bob.hip += Vector2(sin(beat * 0.5) * 4, absf(sin(beat)) * 5)
	bob.gf += Vector2(0, sin(beat) * 4)
	bob.gb += Vector2(0, cos(beat) * 4)
	if not _down[i].is_empty():
		var since: float = clock - _down[i].at
		var fall: float = smoothstep(0.0, 0.45, since)
		if not _down[i].up:
			return Figure.blend(bob, Figure.pose("down"), fall)
		if since < 1.5:
			return Figure.blend(bob, Figure.pose("down"), fall)
		if since < 2.4:
			return Figure.blend(Figure.pose("down"), Figure.pose("kneel"), smoothstep(1.5, 2.0, since))
		if since < 2.9:
			return Figure.blend(Figure.pose("kneel"), bob, smoothstep(2.4, 2.9, since))
	if over:
		return Figure.blend(bob, Figure.pose("win" if result.winner == i else "tired"), smoothstep(0.4, 0.8, clock - result.duration))
	var move: Dictionary = _moves[i]
	var t: float = (clock - move.at) / move.length
	if t <= 0.0 or t >= 1.0 or move.name == "":
		return bob
	var w: float = smoothstep(0.0, 0.28, t) * (1.0 - smoothstep(0.45, 1.0, t))
	return Figure.blend(bob, Figure.pose(move.name), w)


func _draw() -> void:
	var ground: float = size.y - 150.0
	var center: float = size.x * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), colors.second)
	# Projecteurs.
	for i in 5:
		var x: float = size.x * (0.1 + 0.2 * i)
		draw_colored_polygon([Vector2(x - 20, 0), Vector2(x + 20, 0), Vector2(center + (i - 2) * 190 + 130, ground), Vector2(center + (i - 2) * 190 - 130, ground)], colors.paper)
	_crowd(ground)
	# Ring : tapis, poteaux, cordes.
	draw_colored_polygon([Vector2(center - 480, ground - 26), Vector2(center + 480, ground - 26), Vector2(center + 640, ground + 60), Vector2(center - 640, ground + 60)], colors.paper)
	draw_polyline([Vector2(center - 480, ground - 26), Vector2(center + 480, ground - 26)], colors.ink, 4)
	draw_rect(Rect2(0, ground + 60, size.x, size.y), colors.ink)
	draw_rect(Rect2(0, ground + 60, size.x, 12), colors.main)
	for k in 3:
		var y: float = ground - 78 - k * 50
		draw_line(Vector2(center - 480, y), Vector2(center + 480, y), colors.ink, 9)
		draw_line(Vector2(center - 480, y), Vector2(center + 480, y), colors.main if k != 1 else colors.paper, 5)
	for s in [-1, 1]:
		draw_rect(Rect2(center + s * 480 - 13, ground - 204, 26, 184), colors.ink)
		draw_rect(Rect2(center + s * 480 - 9, ground - 184, 18, 122), colors.main if s < 0 else colors.second)
	var shake: Vector2 = Vector2.ZERO
	if not _impact.is_empty() and _impact.big and clock - _impact.at < 0.22:
		shake = Vector2(sin(clock * 90) * 5, 0)
	var spread: float = 90.0 * SIZE
	var sway: float = sin(clock * 0.6) * 46.0
	var anchors: Array[Dictionary] = [{}, {}]
	var order: Array = [1, 0] if _down[1].is_empty() else [1, 0]
	for i: int in order:
		var x: float = center + sway + (-spread if i == 0 else spread)
		if not _down[i].is_empty() and clock - _down[i].at < 3.0 or (not _down[i].is_empty() and not _down[i].up):
			x += (50.0 if i == 0 else -50.0) * smoothstep(0.0, 0.4, clock - _down[i].at)
		anchors[i] = Figure.draw(self, Vector2(x, ground + 22) + shake, SIZE, 1.0 if i == 0 else -1.0, _pose(i), looks[i], colors)
	_draw_impact(anchors)
	_draw_bars()
	_draw_words(center, ground)


func _crowd(ground: float) -> void:
	for row in 2:
		for i in int(size.x / 46.0) + 2:
			var seed_: int = (i * 73 + row * 31) % 17
			var x: float = i * 46 - row * 23
			var y: float = ground - 128 + row * 46 - (seed_ % 5) * 5 + sin(clock * 3.0 + seed_) * 3.0
			var c: Color = colors.ink if row == 0 or seed_ % 6 != 0 else colors.main
			draw_circle(Vector2(x, y), 15, c, true, -1.0, true)
			draw_rect(Rect2(x - 24, y + 13, 48, 120), c)


func _draw_impact(anchors: Array[Dictionary]) -> void:
	if _impact.is_empty():
		return
	var t: float = (clock - _impact.at) / 0.3
	if t < 0.0 or t > 1.0:
		return
	var facing: float = 1.0 if _impact.on == 0 else -1.0
	var at: Vector2 = anchors[_impact.on]["chest" if _impact.body else "head"] + Vector2(facing * 26, 0)
	var r: float = (54.0 if _impact.big else 26.0) * (0.6 + 0.4 * t)
	var star: PackedVector2Array = []
	for i in 18:
		star.append(at + Vector2.from_angle(TAU * i / 18.0 + 0.2) * (r if i % 2 == 0 else r * 0.55))
	Figure._shape(self, star, colors.paper, colors.ink, 3.0)
	if _impact.big:
		_center_text(_impact.word, at + Vector2(facing * 70, -70), 46, colors.main, colors.paper)


func _draw_bars() -> void:
	var width: float = minf(430.0, size.x * 0.36)
	draw_rect(Rect2(0, 0, size.x, 96), colors.ink)
	for i in 2:
		var x: float = 28.0 if i == 0 else size.x - 28.0 - width
		var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		draw_string(Poster.FONT, Vector2(x, 36), fighters[i].full_name(), align, width, 30, colors.paper)
		var ratio: float = clampf(_shown[i] / 100.0, 0.0, 1.0)
		draw_rect(Rect2(x, 46, width, 22), colors.paper)
		var fill: float = (width - 6) * ratio
		draw_rect(Rect2(x + 3 + (0.0 if i == 0 else width - 6 - fill), 49, fill, 16), colors.main if i == 0 else colors.second)
		var breath: float = width * clampf(_energy[i], 0.0, 1.0)
		draw_rect(Rect2(x + (0.0 if i == 0 else width - breath), 74, breath, 7), colors.paper)
	_center_text("%d / %d" % [_round, result.rounds], Vector2(size.x * 0.5, 40), 38, colors.paper)
	_center_text("Round", Vector2(size.x * 0.5, 74), 22, colors.second)


func _draw_words(center: float, ground: float) -> void:
	var intro: float = clock - _round_at
	if clock < 0.0:
		_banner(headline, center, 168)
	elif intro < 0.9:
		_banner("Round %d" % _round, center, 168)
	for i in 2:
		if not _down[i].is_empty():
			var since: float = clock - _down[i].at
			if since > 0.5 and (since < 2.4 or (not _down[i].up and since < 3.0)):
				_center_text("%d !" % (int((since - 0.5) * 3.2) + 1), Vector2(center, 230), 110, colors.main, colors.paper)
	if clock > result.duration + 0.5:
		_banner({"ko": "K.-O. !", "tko": "Arrêt de l'arbitre", "points": "Décision des juges"}[result.method], center, 168)
		_center_text("Vainqueur : %s" % fighters[result.winner].full_name(), Vector2(center, 262), 34, colors.ink, colors.paper)
	if clock - _comment_at < 4.0:
		draw_string(ThemeDB.fallback_font, Vector2(0, ground + 108), _comment, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, colors.paper)


func _banner(content: String, center: float, y: float) -> void:
	var width: float = Poster.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x
	Figure._shape(self, [Vector2(center - width / 2 - 46, y - 48), Vector2(center + width / 2 + 60, y - 58), Vector2(center + width / 2 + 40, y + 46), Vector2(center - width / 2 - 60, y + 54)],
		colors.main, colors.ink, 4.0)
	_center_text(content, Vector2(center, y + 25), 72, colors.paper)


func _center_text(content: String, at: Vector2, font_size: int, color: Color, outline: Variant = null) -> void:
	var width: float = Poster.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var from: Vector2 = at - Vector2(width / 2, 0)
	if outline != null:
		draw_string_outline(Poster.FONT, from, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 14, outline)
	draw_string(Poster.FONT, from, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
