class_name FightView
extends Control
## Rejoue un combat déjà calculé, événement par événement.

signal finished

const SIZE: float = 1.42
## Demi-distance entre les boxeurs.
const SPREAD: float = 146.0
## Image par image, comme une affiche qui bouge.
const FRAME: float = 1.0 / 30.0
## Dégâts au corps qui couvrent les côtes de bleus.
const BODY_FULL: float = 26.0
## Écart entre deux sièges, et nombre de rangs.
const SEAT: float = 60.0
const ROWS: int = 3
const BUBBLE_TIME: float = 2.8
## Durée de chute d'une goutte.
const FALL: float = 0.55

var colors: Poster
var fighters: Array[Boxer] = []
var looks: Array[Dictionary] = []
var result: FightEngine.Result
var headline: String = ""
## Réputation de chacun avant le combat. Jamais écrite : elle remplit la salle.
var fame: PackedFloat32Array = [0, 0]
## Combat de kermesse : l'adversaire a ses collègues dans la salle.
var at_home: bool = false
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
var _crowd: Array[Control] = []
var _ring: Control
var _stains: Control
var _drops: Array[Dictionary] = []
var _wounds: Array[Dictionary] = [{"face": 0.0, "body": 0.0}, {"face": 0.0, "body": 0.0}]
var _fervor: float = 0.0
var _voices: Control
var _bubbles: Array[Dictionary] = []
var _next_cheer: PackedFloat32Array = [1.2, 3.0]
var _said: Dictionary = {}
var _boxers: Control
var _words: Control
var _since: float = 0.0


func skip() -> void:
	if not _done:
		_done = true
		# Les coups non montrés laissent quand même leurs traces.
		for i in range(_next, result.events.size()):
			_bruise(result.events[i])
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
	_fervor = maxf(0.0, _fervor - delta * speed * 0.7)
	for i in ROWS:
		_crowd[i].position.y = sin(clock * (5.0 + _fervor * 5.0) + i * 1.9) * (1.0 + 2.5 * attendance() + 7.0 * _fervor)
	_cheer()
	_since += delta
	if _since >= FRAME:
		_since = fmod(_since, FRAME)
		_boxers.queue_redraw()
		_voices.queue_redraw()
		_words.queue_redraw()


func _play(e: Dictionary) -> void:
	match e.type:
		"round":
			_round = e.round
			_round_at = clock
			_down = [{}, {}]
			if e.round > 1:
				_say(_pick("round" if attendance() > 0.35 else "round_empty"))
		"punch":
			var foe: int = 1 - e.who
			_health = e.health
			_energy = e.energy
			_moves[e.who] = {"name": e.kind, "at": clock, "length": 0.36}
			var reply: String = ("hit_body" if e.kind == "body" else "hit") if e.hit else ("slip" if _next % 2 == 0 else "block")
			_bruise(e)
			_moves[foe] = {"name": reply, "at": clock + 0.08, "length": 0.4}
			if e.hit:
				_impact = {"at": clock + 0.08, "on": foe, "body": e.kind == "body", "big": e.damage > 5.0, "word": _pick("impact"),
					"arm": "b" if e.kind == "cross" else "f"}
				if e.kind != "body" and _wounds[foe].face > 0.2:
					_bleed(foe, 2 + int(_wounds[foe].face * 4.0) + (3 if e.damage > 5.0 else 0))
				if e.damage > 6.5:
					_fervor = maxf(_fervor, 0.6 * attendance())
					_shout(e.who, "cheer_hit")
				if e.damage > 6.5:
					_say(_pick("hit").format({"nom": fighters[e.who].first_name, "coup": Data.balance.fight_engine.punches[e.kind].label}))
			elif e.kind in ["hook", "uppercut"] and clock - _comment_at > 5.0:
				_say(_pick("miss").format({"nom": fighters[e.who].first_name}))
		"down":
			_health = e.health
			_down[e.who] = {"at": clock, "up": e.up}
			_fervor = attendance()
			_shout(e.who, "cheer_down")
			_shout(1 - e.who, "cheer_hit")
			_say(_pick("down").format({"nom": fighters[e.who].first_name}))


func _pick(kind: String) -> String:
	var list: Array = _phrases[kind]
	return list[(_next * 7 + int(clock)) % list.size()]


func _say(line: String) -> void:
	_comment = line
	_comment_at = clock


# --- Blessures ---------------------------------------------------------------

## Le visage suit les PV au plus bas : la minute de repos ne referme pas les plaies.
func _bruise(e: Dictionary) -> void:
	if e.type == "round":
		return
	for i in 2:
		_wounds[i].face = maxf(_wounds[i].face, clampf(1.0 - e.health[i] / 100.0, 0.0, 1.0))
	if e.type == "punch" and e.hit and e.kind == "body":
		_wounds[1 - e.who].body = minf(1.0, _wounds[1 - e.who].body + e.damage / BODY_FULL)


## Apparence du boxeur avec ses blessures du moment.
func battered(i: int) -> Dictionary:
	return looks[i].merged({"wounds": _wounds[i]}, true)


## Gouttes qui partent du visage touché et tachent le tapis.
func _bleed(foe: int, count: int) -> void:
	var away: float = -1.0 if foe == 0 else 1.0
	var from: Vector2 = Vector2(size.x * 0.5 + sin(clock * 0.6) * 46.0 + away * (SPREAD - 30.0), _ground() - 270.0)
	for i in count:
		_drops.append({"at": clock + 0.08, "from": from, "to": Vector2(from.x + away * randf_range(10, 210), _ground() + randf_range(-30, 50)),
			"r": randf_range(2.5, 6.0), "fell": false})
	if _drops.size() > 70:
		_drops = _drops.slice(_drops.size() - 70)


func _draw_stains() -> void:
	for d: Dictionary in _drops:
		if d.fell:
			Press.flat(_stains, Press.ellipse(d.to, d.r * 1.9, d.r * 0.6, 0.0, 12), colors.main)


func _draw_flying() -> void:
	for d: Dictionary in _drops:
		var t: float = (clock - d.at) / FALL
		if d.fell or t < 0.0:
			continue
		if t >= 1.0:
			d.fell = true
			_stains.queue_redraw()
			continue
		var p: Vector2 = d.from.lerp(d.to, t) - Vector2(0, sin(t * PI) * 60.0)
		Press.flat(_boxers, Press.ellipse(p, d.r + 1.5, d.r + 1.5, 0.0, 10), colors.ink)
		Press.flat(_boxers, Press.ellipse(p, d.r, d.r, 0.0, 10), colors.main)


# --- Public ------------------------------------------------------------------

## Part des sièges occupés. La vedette remplit la salle, l'autre complète.
func attendance() -> float:
	var top: float = maxf(fame[0], fame[1])
	var low: float = minf(fame[0], fame[1])
	return clampf(0.07 + 0.95 * pow((top * 0.75 + low * 0.25) / 100.0, 0.8), 0.0, 1.0)


func _seat(row: int, i: int) -> Vector2:
	return Vector2(i * SEAT - 40 + row * 26, _ground() - 184 + row * 46 - Press.noise(i * 13 + row * 57) * 16)


func _seats() -> int:
	return int(size.x / SEAT) + 3


## Occupant d'un siège : 0 ou 1 selon son idole, -1 si le siège est vide.
func _fan(row: int, i: int) -> int:
	var s: int = i * 31 + row * 211 + fighters[0].id * 7 + fighters[1].id * 3
	# Même devant une salle vide, chacun a amené quelqu'un.
	if row == 1 and i == 3:
		return 0
	if row == 1 and i == _seats() - 5:
		return 1
	if Press.noise(s) > attendance():
		return -1
	var share: float = (fame[0] + 4.0) / (fame[0] + fame[1] + 8.0)
	# Chaque camp s'assoit plutôt derrière son boxeur, la vedette déborde chez l'autre.
	return 0 if (i + 0.5) / _seats() * 0.6 + Press.noise(s + 9) * 0.4 < share else 1


func _cheer() -> void:
	_bubbles = _bubbles.filter(func(b: Dictionary) -> bool: return clock - b.at < BUBBLE_TIME)
	for i in 2:
		if clock >= _next_cheer[i]:
			var f: float = pow(fame[i] / 100.0, 0.7)
			_next_cheer[i] = clock + lerpf(15.0, 1.3, f) * randf_range(0.7, 1.3)
			var kind: String = "cheer" if randf() > fame[i] / 130.0 else "cheer_star"
			if fame[i] < 25.0 and randf() < 0.6:
				kind = "cheer_fair" if at_home and i == 1 else "cheer_unknown"
			_speak(i, kind)


## Réaction à chaud : plus l'idole est connue, plus il y a de chances que ça crie.
func _shout(i: int, kind: String) -> void:
	if randf() < 0.25 + fame[i] / 100.0:
		_speak(i, kind)


func _speak(side: int, kind: String) -> void:
	if _bubbles.size() >= 2 + int(attendance() * 5.0) or clock > result.duration + 2.0:
		return
	var lines: Array = _phrases[kind]
	var pick: int = randi() % lines.size()
	if _said.get(kind, -1) == pick:
		pick = (pick + 1) % lines.size()
	_said[kind] = pick
	var line: String = lines[pick].format({"nom": fighters[side].first_name})
	var wide: float = Poster.FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 26.0
	var seats: Array[Vector2] = []
	for row in 2:
		for i in _seats():
			if _fan(row, i) == side:
				seats.append(_seat(row, i))
	seats.shuffle()
	for seat: Vector2 in seats:
		var x: float = clampf(seat.x - wide * 0.5, 14.0, size.x - wide - 14.0)
		var box: Rect2 = Rect2(x, seat.y - 90.0, wide, 41.0)
		# Jamais derrière les boxeurs, ni sur une autre bulle.
		if seat.x < 24.0 or seat.x > size.x - 24.0 or (box.end.x > size.x * 0.5 - 285.0 and box.position.x < size.x * 0.5 + 285.0):
			continue
		if _bubbles.any(func(b: Dictionary) -> bool: return b.box.grow(8.0).intersects(box)):
			continue
		_bubbles.append({"at": clock, "box": box, "seat": seat, "line": line, "side": side})
		return


func _draw_voices() -> void:
	for b: Dictionary in _bubbles:
		var t: float = clock - b.at
		var k: float = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(BUBBLE_TIME - 0.15, BUBBLE_TIME, t))
		var tip: Vector2 = b.seat + Vector2(0, -36)
		_voices.draw_set_transform(tip * (1.0 - k), 0.0, Vector2(k, k))
		var o: Rect2 = b.box
		var foot: float = clampf(tip.x, o.position.x + 16, o.end.x - 16)
		var shape: PackedVector2Array = [o.position + Vector2(5, 0), Vector2(o.end.x - 5, o.position.y), Vector2(o.end.x, o.position.y + 5), o.end - Vector2(0, 5), o.end - Vector2(5, 0),
			Vector2(foot + 8, o.end.y), tip, Vector2(foot - 6, o.end.y), Vector2(o.position.x + 5, o.end.y), Vector2(o.position.x, o.end.y - 5), o.position + Vector2(0, 5)]
		Press.outline(_voices, shape, colors.ink, 5.0)
		Press.flat(_voices, shape, colors.paper)
		_voices.draw_rect(Rect2(o.position.x + 4, o.end.y - 6, o.size.x - 8, 4), colors.main if b.side == 0 else colors.second)
		_voices.draw_string(Poster.FONT, Vector2(o.position.x + 13, o.position.y + 27), b.line, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, colors.ink)
	_voices.draw_set_transform(Vector2.ZERO)


# --- Dessin ------------------------------------------------------------------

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


func _init() -> void:
	material = Press.material()
	clip_contents = true
	for row in ROWS:
		_crowd.append(_layer(_draw_row.bind(row)))
	_ring = _layer(_draw_ring)
	_stains = _layer(_draw_stains)
	_voices = _layer(_draw_voices)
	_boxers = _layer(_draw_boxers)
	_words = _layer(_draw_words_layer)


## Calque imprimé à part, pour ne redessiner que ce qui bouge.
func _layer(action: Callable) -> Control:
	var c: Control = Control.new()
	c.use_parent_material = true
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.draw.connect(action)
	add_child(c)
	return c


func _ground() -> float:
	return size.y - 132.0


## Zone illustrée, entre le bandeau des noms et celui des commentaires.
func picture() -> Rect2:
	return Rect2(0, 98, size.x, _ground() + 62 - 98)


func _draw() -> void:
	var at: Vector2 = Vector2(size.x * 0.54, _ground() - 330)
	draw_rect(Rect2(Vector2.ZERO, size), colors.main)
	Press.rays(self, at, 26, colors.ink, 0.03)
	for r: Array in [[470, 0.25], [390, 0.4], [320, 0.6]]:
		Press.fill(self, Press.ellipse(at, r[0], r[0], 0, 80), Press.dots(colors.second, r[1]))
	draw_circle(at, 262, colors.second, true, -1.0, true)


## Public en chapeaux et chaises vides. Chaque rang est imprimé une fois, puis sautille
## d'un bloc.
func _draw_row(row: int) -> void:
	var ci: Control = _crowd[row]
	for i in _seats():
		var s: int = i * 17 + row * 59
		var p: Vector2 = _seat(row, i)
		var side: int = _fan(row, i)
		if side < 0:
			_draw_chair(ci, p + Vector2(0, 34), row)
			continue
		var g: float = 19 + row * 2
		var flag: Color = colors.main if side == 0 else colors.second
		# Les vedettes ont droit aux pancartes et aux bras levés.
		if Press.noise(s + 21) < maxf(0.0, fame[side] - 25.0) / 420.0:
			_draw_sign(ci, p, side, s)
		elif Press.noise(s + 33) < fame[side] / 220.0:
			for a: float in [-1.0, 1.0]:
				Press.flat(ci, Figure.limb(p + Vector2(a * 30, 42), p + Vector2(a * 34, -34), [[0.0, 9, 9], [1.0, 6, 6]], 1.0), colors.ink)
				Press.flat(ci, Press.ellipse(p + Vector2(a * 34, -38), 8, 9, 0.0, 12), colors.ink)
		Press.flat(ci, Press.ellipse(p + Vector2(-3, -2), g, g * 1.15), colors.main if row < 2 else colors.second)
		Press.flat(ci, Press.smooth([p + Vector2(-42, 130), p + Vector2(-36, 34), p + Vector2(-10, 20), p + Vector2(10, 20), p + Vector2(36, 34), p + Vector2(42, 130)]), colors.ink)
		Press.flat(ci, Press.ellipse(p, g, g * 1.15), colors.ink)
		if Press.noise(s + 5) > 0.45:
			Press.flat(ci, Press.ellipse(p + Vector2(0, -11), g * 1.7, 5), colors.ink)
			Press.flat(ci, [p + Vector2(-g * 0.9, -32), p + Vector2(g * 0.8, -34), p + Vector2(g, -10), p + Vector2(-g, -10)], colors.ink)
			Press.flat(ci, [p + Vector2(-g * 0.95, -18), p + Vector2(g * 0.95, -19), p + Vector2(g, -13), p + Vector2(-g, -13)], flag)


## Chaise pliante vide : un dossier, deux montants.
func _draw_chair(ci: Control, p: Vector2, row: int) -> void:
	var back: Color = colors.second if row == 1 else colors.paper
	for a: float in [-1.0, 1.0]:
		Press.flat(ci, Press.box(p.x + a * 20 - 2.5, p.y - 4, 5, 110), colors.ink)
	Press.form(ci, Press.box(p.x - 23, p.y, 46, 22), back, colors, 0.45)
	Press.form(ci, Press.box(p.x - 25, p.y + 44, 50, 10), back, colors, 0.4)


## Pancarte au prénom de l'idole.
func _draw_sign(ci: Control, p: Vector2, side: int, s: int) -> void:
	var word: String = fighters[side].first_name
	var wide: float = Poster.FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 18.0
	Press.flat(ci, Press.box(p.x + 27, p.y - 62, 5, 110), colors.ink)
	ci.draw_set_transform(p + Vector2(30, -68), (Press.noise(s + 2) - 0.5) * 0.22)
	Press.form(ci, Press.box(-wide * 0.5, -17, wide, 34), colors.paper if side == 0 else colors.second, colors, 0.5)
	ci.draw_string(Poster.FONT, Vector2(-wide * 0.5 + 9, 9), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, colors.main if side == 0 else colors.ink)
	ci.draw_set_transform(Vector2.ZERO)


## Tapis, poteaux, cordes.
func _draw_ring() -> void:
	var ci: Control = _ring
	var c: float = size.x * 0.5
	var g: float = _ground()
	Press.flat(ci, [Vector2(c - 530, g - 68), Vector2(c + 530, g - 68), Vector2(c + 760, g + 62), Vector2(c - 760, g + 62)], colors.paper)
	Press.fill(ci, [Vector2(c - 530, g - 68), Vector2(c + 530, g - 68), Vector2(c + 560, g - 48), Vector2(c - 564, g - 48)], Press.dots(colors.ink, 0.5))
	Press.fill(ci, [Vector2(c - 700, g + 28), Vector2(c + 700, g + 28), Vector2(c + 760, g + 62), Vector2(c - 760, g + 62)], Press.dots(colors.main, 0.35))
	for s: float in [-1.0, 1.0]:
		var x: float = c + s * 510
		Press.form(ci, Press.box(x - 13, g - 294, 26, 240), colors.ink, colors, 0.9, -s)
		Press.form(ci, Press.box(x - 18, g - 280, 36, 128), colors.main if s < 0 else colors.second, colors, 0.75, -s)
	for i in 3:
		Press.form(ci, Press.box(c - 510, g - 142 - i * 56, 1020, 7), colors.main if i == 1 else colors.paper, colors, 0.45)
	ci.draw_rect(Rect2(0, g + 60, size.x, size.y), colors.ink)
	ci.draw_rect(Rect2(0, g + 60, size.x, 6), colors.main)


func _draw_boxers() -> void:
	var g: float = _ground()
	var center: float = size.x * 0.5
	var shake: Vector2 = Vector2.ZERO
	if not _impact.is_empty() and _impact.big and clock > _impact.at and clock - _impact.at < 0.22:
		shake = Vector2(sin(clock * 90) * 6, 0)
	var sway: float = sin(clock * 0.6) * 46.0
	var built: Array[Dictionary] = [{}, {}]
	for i: int in [1, 0]:
		var x: float = center + sway + (-SPREAD if i == 0 else SPREAD)
		if not _down[i].is_empty() and (clock - _down[i].at < 3.0 or not _down[i].up):
			x += (50.0 if i == 0 else -50.0) * smoothstep(0.0, 0.4, clock - _down[i].at)
		var at: Vector2 = Vector2(x, g + 30 - i * 5) + shake
		Press.shadow(_boxers, at + Vector2(0, 2), 150, colors)
		built[i] = Figure.build(at, SIZE, 1.0 if i == 0 else -1.0, _pose(i), battered(i))
	for i: int in [1, 0]:
		Figure.paint(_boxers, built[i], colors)
	_draw_flying()
	_draw_impact(built)


func _draw_impact(built: Array[Dictionary]) -> void:
	if _impact.is_empty():
		return
	var t: float = (clock - _impact.at) / 0.34
	if t < 0.0 or t > 1.0:
		return
	var foe: int = _impact.on
	var facing: float = 1.0 if foe == 0 else -1.0
	var at: Vector2 = built[foe].points["chest" if _impact.body else "face"] + Vector2(facing * (34 if _impact.body else 6), 0)
	var r: float = (95.0 if _impact.big else 46.0) * (0.75 + 0.35 * t)
	var turn: float = float(_next % 7) * 0.4
	Press.flat(_boxers, Press.star(at, 11, r * 1.12, 0.5, turn, 0.7), colors.ink)
	Press.flat(_boxers, Press.star(at, 11, r, 0.48, turn, 0.7), colors.paper)
	Press.flat(_boxers, Press.star(at, 9, r * 0.55, 0.5, turn + 0.3, 0.5), colors.main)
	# Le visage et le gant restent lisibles devant l'éclat.
	if not _impact.body:
		Figure.paint(_boxers, built[foe], colors, Figure.HEAD)
	Figure.paint(_boxers, built[1 - foe], colors, ["cuff_f", "glove_f", "thumb_f"] if _impact.arm == "f" else ["cuff_b", "glove_b", "thumb_b"])
	if _impact.big:
		_boxers.draw_set_transform(Vector2(size.x * 0.5 - facing * 410, _ground() - 330), -0.13)
		_center_text(_impact.word, Vector2.ZERO, 92, colors.paper, colors.ink, _boxers, 20)
		_boxers.draw_set_transform(Vector2.ZERO)


func _draw_words_layer() -> void:
	_draw_bars()
	_draw_words(size.x * 0.5)


func _draw_bars() -> void:
	var width: float = minf(430.0, size.x * 0.36)
	_words.draw_rect(Rect2(0, 0, size.x, 96), colors.ink)
	_words.draw_rect(Rect2(0, 92, size.x, 5), colors.main)
	for i in 2:
		var x: float = 28.0 if i == 0 else size.x - 28.0 - width
		var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		_words.draw_string(Poster.FONT, Vector2(x, 36), fighters[i].full_name(), align, width, 30, colors.paper)
		var ratio: float = clampf(_shown[i] / 100.0, 0.0, 1.0)
		_words.draw_rect(Rect2(x, 46, width, 22), colors.paper)
		_words.draw_rect(Rect2(x + 3, 49, width - 6, 16), colors.ink)
		var fill: float = (width - 6) * ratio
		_words.draw_rect(Rect2(x + 3 + (0.0 if i == 0 else width - 6 - fill), 49, fill, 16), colors.main if i == 0 else colors.second)
		var breath: float = width * clampf(_energy[i], 0.0, 1.0)
		_words.draw_rect(Rect2(x + (0.0 if i == 0 else width - breath), 74, breath, 7), colors.paper)
	_center_text("%d / %d" % [_round, result.rounds], Vector2(size.x * 0.5, 40), 38, colors.paper)
	_center_text("Round", Vector2(size.x * 0.5, 74), 22, colors.second)


func _draw_words(center: float) -> void:
	var intro: float = clock - _round_at
	if clock < 0.0:
		_banner(headline, center, _ground() + 6)
	elif intro < 0.9:
		_banner("Round %d" % _round, center, _ground() + 6)
	for i in 2:
		if not _down[i].is_empty():
			var since: float = clock - _down[i].at
			if since > 0.5 and (since < 2.4 or (not _down[i].up and since < 3.0)):
				_center_text("%d !" % (int((since - 0.5) * 3.2) + 1), Vector2(center + (170.0 if i == 1 else -170.0), 260), 120, colors.paper, colors.ink, _words, 22)
	if clock > result.duration + 0.5:
		_banner({"ko": "K.-O. !", "tko": "Arrêt de l'arbitre", "points": "Décision des juges"}[result.method], center, _ground() + 6)
		_center_text("Vainqueur : %s" % fighters[result.winner].full_name(), Vector2(center, _ground() - 66), 34, colors.paper, colors.ink)
	if clock - _comment_at < 4.0:
		_words.draw_string(ThemeDB.fallback_font, Vector2(0, _ground() + 106), _comment, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, colors.paper)


func _banner(content: String, center: float, y: float) -> void:
	var width: float = Poster.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x
	var flag: PackedVector2Array = [Vector2(center - width / 2 - 46, y - 48), Vector2(center + width / 2 + 60, y - 58), Vector2(center + width / 2 + 40, y + 46), Vector2(center - width / 2 - 60, y + 54)]
	Press.form(_words, flag, colors.main, colors, 1.0)
	_center_text(content, Vector2(center, y + 25), 72, colors.paper)


func _center_text(content: String, at: Vector2, font_size: int, color: Color, outline: Variant = null, ci: Control = _words, thick: int = 14) -> void:
	var width: float = Poster.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var from: Vector2 = at - Vector2(width / 2, 0)
	if outline != null:
		ci.draw_string_outline(Poster.FONT, from, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, thick, outline)
	ci.draw_string(Poster.FONT, from, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
