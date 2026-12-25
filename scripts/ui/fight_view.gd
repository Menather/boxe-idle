class_name FightView
extends Control
## Rejoue un combat déjà calculé, événement par événement.

signal finished

const SIZE: float = 1.42
## Demi-distance entre les boxeurs.
const SPREAD: float = 146.0
## De combien un boxeur tombe vers le milieu : couché, il tient sur le tapis.
const FALL_IN: float = 132.0
## Image par image, comme une affiche qui bouge.
const FRAME: float = 1.0 / 30.0
## Dégâts au corps qui couvrent les côtes de bleus.
const BODY_FULL: float = 26.0
## Rangs de gradins, du plafond au bord du ring.
const TIERS: int = 9
## En dessous de cette affluence, il n'y a que les deux fidèles.
const QUIET: float = 0.15
const FLASH_TIME: float = 0.26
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

## Place des boutons de FightScreen, en bas à droite, et de la consigne, en bas à gauche.
var reserve: float = 374.0
var reserve_left: float = 0.0
## Surnom que le public crie, par côté, vide sans surnom.
var called: PackedStringArray = ["", ""]
## Une légende, voir Specials : le coin parle de son point faible. Vide sinon.
var legend: Dictionary = {}
## Apparence et répliques des deux entraîneurs, voir RingCorners.setup. Vide : personne au bord du ring.
var coaches: Array[Dictionary] = []
var corners: RingCorners
var booth: Booth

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
var _done: bool = false
var _found: bool = false
var _crowd: Array[Control] = []
## Spectateurs présents : at, g (rayon de la tête), s (graine), side (son idole), row.
var _people: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _flash_layer: Control
var _next_flash: float = 0.0
## Rafale de flashs après un gros coup ou une chute.
var _burst: float = 0.0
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
var _odd: bool = false
## Sons à venir, calés sur l'image : at, id, db.
var _cues: Array[Dictionary] = []


func wounds(who: int) -> Dictionary:
	return _wounds[who]


func skip() -> void:
	if not _done:
		_done = true
		# Les coups non montrés laissent quand même leurs traces.
		for i in range(_next, result.events.size()):
			_bruise(result.events[i])
		finished.emit()


func _process(delta: float) -> void:
	if _people.is_empty():
		_seat_people()
		booth.tell("open", 0)
	clock += delta * speed
	while _next < result.events.size() and result.events[_next].t <= clock:
		_play(result.events[_next])
		_next += 1
	for i in 2:
		_shown[i] = lerpf(_shown[i], maxf(0.0, _health[i]), 1.0 - exp(-delta * 9.0 * speed))
	if clock >= result.duration and clock - delta * speed < result.duration:
		_cue("cloche_fin")
		booth.tell("points" if result.method == "points" else "ko", 1 - result.winner, {}, true)
		_react("clameur")
	_play_cues()
	Sound.crowd(_filled() * (0.45 + 0.55 * _fervor))
	if clock > result.duration + 2.6:
		skip()
	_fervor = maxf(0.0, _fervor - delta * speed * 0.7)
	for i in TIERS:
		_crowd[i].position.y = sin(clock * (4.0 + _fervor * 5.0) + i * 1.9) * (0.6 + 2.0 * _filled() + 7.0 * _fervor)
	_cheer()
	corners.tick()
	_shoot(delta)
	_since += delta
	if _since >= FRAME:
		_since = fmod(_since, FRAME)
		_boxers.queue_redraw()
		_flash_layer.queue_redraw()
		_voices.queue_redraw()
		_words.queue_redraw()
		booth.queue_redraw()
		# Les entraîneurs se contentent d'une image sur deux.
		_odd = not _odd
		if _odd:
			corners.queue_redraw()
			corners.talk.queue_redraw()


## Le joueur a changé la consigne : son entraîneur la crie, la cabine la commente.
func call_order(plan: String) -> void:
	corners.say(0, plan, true)
	Sound.play("consigne")
	if plan != "normal":
		booth.tell(plan, 0, {}, true)


func _play(e: Dictionary) -> void:
	match e.type:
		"round":
			_round = e.round
			_round_at = clock
			_down = [{}, {}]
			_cue("cloche")
			if e.round > 1 and _filled() == 0.0:
				_cue("toux" if e.round % 2 == 0 else "deux_fideles", 0.0, 1.2)
			if e.round > 1:
				_talk_between_rounds()
		"punch":
			var foe: int = 1 - e.who
			_health = e.health
			_energy = e.energy
			_moves[e.who] = {"name": e.kind, "at": clock, "length": 0.36}
			var reply: String = ("hit_body" if e.kind == "body" else "hit") if e.hit else ("slip" if _next % 2 == 0 else "block")
			_bruise(e)
			_punch_sound(e, reply)
			_moves[foe] = {"name": reply, "at": clock + 0.08, "length": 0.4}
			if e.hit:
				_impact = {"at": clock + 0.08, "on": foe, "body": e.kind == "body", "big": e.damage > 5.0, "word": _pick("impact"),
					"arm": "b" if e.kind == "cross" else "f"}
				if e.kind != "body" and _wounds[foe].face > 0.2:
					_bleed(foe, 2 + int(_wounds[foe].face * 4.0) + (3 if e.damage > 5.0 else 0))
				if e.damage > 6.5:
					_fervor = maxf(_fervor, 0.6 * attendance())
				if e.damage > 5.0:
					_burst = _filled()
					_shout(e.who, "cheer_hit")
					corners.on_hit(e.who)
				if e.damage > 6.5:
					booth.tell("hit", e.who, {"coup": Data.balance.fight_engine.punches[e.kind].label})
			elif e.kind in ["hook", "uppercut"]:
				booth.tell("miss", e.who)
		"down":
			_health = e.health
			_down[e.who] = {"at": clock, "up": e.up}
			_fervor = attendance()
			_burst = _filled()
			_fall_sound(e.up)
			_shout(e.who, "cheer_down")
			_shout(1 - e.who, "cheer_hit")
			corners.on_down(e.who)
			booth.tell("down", e.who, {}, true)
		"weak":
			# Ne se rejoue pas quand la consigne change encore.
			if not _found:
				_found = true
				_fervor = 1.0
				Sound.play("ooh")
				corners.shout(legend.found.lines.pick_random())
				booth.tell("weak", 0, {}, true)


func _pick(kind: String) -> String:
	var list: Array = _phrases[kind]
	return list[(_next * 7 + int(clock)) % list.size()]


## Entre deux rounds : le commentateur du mené n'a rien vu, sinon ils bavardent.
func _talk_between_rounds() -> void:
	var gap: float = _health[0] - _health[1]
	if absf(gap) > Booth.data.times.behind and _round % 2 == 0:
		booth.tell("behind", 0 if gap < 0.0 else 1)
	else:
		booth.tell("round" if attendance() > 0.35 else "empty", _round % 2)


func is_over() -> bool:
	return clock > result.duration


# --- Sons --------------------------------------------------------------------

func _cue(id: String, db: float = 0.0, after: float = 0.0) -> void:
	_cues.append({"at": clock + after, "id": id, "db": db})


func _play_cues() -> void:
	for c: Dictionary in _cues:
		# Trop en retard, le combat est en accéléré : tant pis pour ce son.
		if clock >= c.at and clock - c.at < 0.4:
			Sound.play(c.id, c.db)
	_cues = _cues.filter(func(c: Dictionary) -> bool: return clock < c.at)


## La salle réagit : rien si elle est vide, de plus en plus fort quand elle se remplit.
func _react(id: String) -> void:
	if _filled() > 0.0:
		_cue(id, linear_to_db(0.25 + 0.75 * _filled()), 0.12)
	elif id == "clameur":
		_cue("deux_fideles", 4.0, 0.5)


## Le bruit tombe avec l'impact à l'image, plus fort et plus grave avec les dégâts.
func _punch_sound(e: Dictionary, reply: String) -> void:
	var f: Dictionary = Sound.data.fight
	if not e.hit:
		_cue("garde" if reply == "block" else "esquive", 0.0, 0.08)
		return
	var loud: float = lerpf(f.quietest_db, 0.0, clampf(e.damage / f.loudest, 0.0, 1.0))
	var id: String = "coup_lourd" if e.damage > f.heavy else ("coup_moyen" if e.damage > f.medium else "coup_leger")
	_cue("coup_corps" if e.kind == "body" else id, loud, 0.08)
	if e.damage > f.loudest * 0.8:
		_react("ooh")


## Chute, clameur, puis l'arbitre qui frappe le tapis à chaque chiffre affiché.
func _fall_sound(up: bool) -> void:
	_cue("chute", 0.0, 0.3)
	_react("clameur")
	for i in 6 if up else 8:
		_cue("compte", 0.0, 0.5 + i / 3.2)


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
	var from: Vector2 = Vector2(size.x * 0.5 + sin(clock * 0.6) * 46.0 + away * (SPREAD - 30.0), ground() - 270.0)
	for i in count:
		_drops.append({"at": clock + 0.08, "from": from, "to": Vector2(from.x + away * randf_range(10, 210), ground() + randf_range(-30, 50)),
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


## Part des gradins occupés, hors fidèles.
func _filled() -> float:
	return clampf((attendance() - QUIET) / (0.93 - QUIET), 0.0, 1.0)


## Téléphone debout : la salle est plus haute que large, le commentaire passe sous le ring.
func is_narrow() -> bool:
	return size.x < size.y


## Où sont assis les commentateurs : entre les boutons, ou au-dessus d'eux sur un téléphone.
func booth_rect() -> Rect2:
	if is_narrow():
		return Rect2(8, ground() + 74, size.x - 16, size.y - ground() - 96)
	if Phone.on:
		return Rect2(size.x * 0.5 - 600, ground() + 70, 1200, 50)
	return Rect2(reserve_left, ground() + 67, size.x - reserve - reserve_left, 64)


## Une bulle d'entraîneur chasse celles du public.
func clear_bubbles(box: Rect2) -> void:
	_bubbles = _bubbles.filter(func(b: Dictionary) -> bool: return not b.box.grow(8.0).intersects(box))


## Agrandit les gradins d'une salle tout en hauteur.
func _rise() -> float:
	return clampf((ground() - 130.0) / 456.0, 1.0, 1.4) if is_narrow() else 1.0


func _tier_y(row: int) -> float:
	return ground() + (-456.0 + row * 34.0 + row * row * 1.3) * _rise()


func _tier_g(row: int) -> float:
	return (11.0 + row * 1.25) * _rise()


## Installe le public. Même devant une salle vide, chacun a amené quelqu'un.
func _seat_people() -> void:
	_people.clear()
	var filled: float = _filled()
	for i in 2:
		var row: int = (2 if is_narrow() else 4) + i
		var side: float = minf(428.0 - i * 20.0, size.x * 0.5 - 70.0)
		_people.append({"at": Vector2(size.x * 0.5 + (-side if i == 0 else side), _tier_y(row)), "g": lerpf(25.0, _tier_g(row), minf(1.0, filled * 3.0)),
			"s": 43 if i == 0 else 2, "side": i, "row": row})
	var share: float = (fame[0] + 4.0) / (fame[0] + fame[1] + 8.0)
	for row in TIERS:
		var g: float = _tier_g(row)
		for i in int(size.x / (g * 3.1)) + 2:
			var s: int = i * 31 + row * 211 + fighters[0].id * 7 + fighters[1].id * 3
			var at: Vector2 = Vector2((i + (row % 2) * 0.5) * g * 3.1, _tier_y(row) - Press.noise(s + 2) * g * 0.35)
			if Press.noise(s) >= filled or (absi(row - 4) < 3 and _people.slice(0, 2).any(func(q: Dictionary) -> bool: return at.distance_to(q.at) < g * 1.6 + q.g)):
				continue
			# Chaque camp s'assoit plutôt derrière son boxeur, la vedette déborde chez l'autre.
			_people.append({"at": at, "g": g, "s": s, "side": 0 if at.x / size.x * 0.6 + Press.noise(s + 9) * 0.4 < share else 1, "row": row})
	for layer: Control in _crowd:
		layer.queue_redraw()


## Flashs d'appareils photo : rien pour des inconnus, un crépitement pour des superstars.
func _shoot(delta: float) -> void:
	_burst = maxf(0.0, _burst - delta * speed * 1.4)
	_flashes = _flashes.filter(func(f: Dictionary) -> bool: return clock - f.at < FLASH_TIME)
	if _filled() > 0.2 and clock > _next_flash:
		_next_flash = clock + randf_range(0.6, 1.4) / (1.0 + 11.0 * _filled() + 20.0 * _burst)
		Sound.play("flash")
		_flashes.append({"at": clock, "spot": _people.pick_random().at + Vector2(14, -4), "r": randf_range(18, 36), "turn": randf_range(-0.3, 0.3)})


func _draw_flashes() -> void:
	for f: Dictionary in _flashes:
		var k: float = 1.0 - (clock - f.at) / FLASH_TIME
		Press.fill(_flash_layer, Press.ellipse(f.spot, f.r * 1.7, f.r * 1.7), Press.dots(colors.paper, 0.5 * k + 0.12))
		Press.flat(_flash_layer, Press.star(f.spot, 4, f.r * (0.8 + 1.3 * k), 0.16, f.turn), colors.paper)
		Press.flat(_flash_layer, Press.star(f.spot, 7, f.r * (0.5 + 0.55 * k), 0.45, f.turn + 0.3, 0.5), colors.paper)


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
	var line: String = lines[pick].format({"nom": _idol(side, randi())})
	var wide: float = Poster.FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 26.0
	var seats: Array[Vector2] = []
	for q: Dictionary in _people:
		# Les bulles du dernier rang passeraient sous le bandeau des noms.
		if q.side == side and q.at.y > 200.0:
			seats.append(q.at + Vector2(0, 36.0 - q.g * 1.9))
	seats.shuffle()
	for seat: Vector2 in seats:
		var x: float = clampf(seat.x - wide * 0.5, 14.0, size.x - wide - 14.0)
		var box: Rect2 = Rect2(x, seat.y - 90.0, wide, 41.0)
		# Jamais derrière les boxeurs, ni sur une autre bulle.
		var beside: bool = is_narrow() and box.end.y < ground() - 330.0
		if seat.x < 24.0 or seat.x > size.x - 24.0 or (not beside and box.end.x > size.x * 0.5 - 285.0 and box.position.x < size.x * 0.5 + 285.0):
			continue
		if _bubbles.any(func(b: Dictionary) -> bool: return b.box.grow(8.0).intersects(box)) or corners.hides(box):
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
	for row in TIERS:
		_crowd.append(_layer(_draw_tier.bind(row)))
	_flash_layer = _layer(_draw_flashes)
	_ring = _layer(_draw_ring)
	_stains = _layer(_draw_stains)
	corners = _join(RingCorners.new())
	_voices = _layer(_draw_voices)
	_boxers = _layer(_draw_boxers)
	_words = _layer(_draw_words_layer)
	booth = _join(Booth.new())
	corners.talk = _layer(corners.draw_talk)


func _ready() -> void:
	if not coaches.is_empty():
		corners.setup(coaches[0], coaches[1])
	resized.connect(_on_resized)
	_on_resized()


## Salle étroite : les entraîneurs passent derrière le ring, qui leur cache les jambes.
func _on_resized() -> void:
	move_child(corners, _ring.get_index() if is_narrow() else _stains.get_index())
	_seat_people()


func _join(layer: Control) -> Control:
	layer.view = self
	layer.use_parent_material = true
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(layer)
	return layer


## Calque imprimé à part, pour ne redessiner que ce qui bouge.
func _layer(action: Callable) -> Control:
	var c: Control = Control.new()
	c.use_parent_material = true
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.draw.connect(action)
	add_child(c)
	return c


func ground() -> float:
	return size.y - (240.0 if is_narrow() else Phone.pick(132.0, 225.0))


## Zone illustrée, entre le bandeau des noms et celui des commentaires.
func picture() -> Rect2:
	return Rect2(0, 98, size.x, ground() + 62 - 98)


## Gradins vides : marches tramées de plus en plus claires vers le ring, deux allées.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), colors.ink)
	for row in TIERS:
		var y: float = _tier_y(row) + _tier_g(row) * 1.6
		draw_rect(Rect2(0, y, size.x, 4), colors.main)
		var tall: float = 60.0 * _rise()
		draw_rect(Rect2(0, y + 4, size.x, tall), colors.ink)
		Press.fill(self, Press.box(0, y + 4, size.x, tall), Press.dots(colors.main, 0.12 + row * 0.05))
	var c: float = size.x * 0.5
	if is_narrow():
		_draw_lamps()
		_draw_floor(self)
		return
	for x: float in [-1.0, 1.0]:
		Press.fill(self, [Vector2(c + x * 300, 97), Vector2(c + x * 326, 97), Vector2(c + x * 470, ground() - 68), Vector2(c + x * 424, ground() - 68)], colors.ink)


## Projecteurs au plafond d'une salle tout en hauteur, au-dessus des gradins.
func _draw_lamps() -> void:
	var roof: float = _tier_y(0) - 40.0
	if roof < 150.0:
		return
	draw_rect(Rect2(0, 118, size.x, 7), colors.main)
	for i in 3:
		var x: float = size.x * (0.2 + i * 0.3)
		Press.fill(self, [Vector2(x - 26, 150), Vector2(x + 26, 150), Vector2(x + 105, roof + 40), Vector2(x - 105, roof + 40)], Press.dots(colors.second, 0.42))
		Press.form(self, [Vector2(x - 20, 122), Vector2(x + 20, 122), Vector2(x + 32, 154), Vector2(x - 32, 154)], colors.main, colors, 0.5)
		Press.flat(self, Press.ellipse(Vector2(x, 154), 27, 7), colors.paper)


## Un rang de spectateurs, imprimé une fois d'un seul bloc, puis il sautille.
func _draw_tier(row: int) -> void:
	var ci: Control = _crowd[row]
	var filled: float = _filled()
	var signs: Array[Dictionary] = []
	Press.gather()
	for q: Dictionary in _people:
		if q.row != row:
			continue
		var pick: float = Press.noise(q.s + 41)
		# Derrière les boxeurs et tout en haut, la foule passe à l'ombre : les boxeurs restent lisibles.
		var shade: bool = filled > 0.0 and (row < 3 or Vector2(q.at.x - size.x * 0.5, q.at.y - ground() + 188.0).length() < 330.0)
		var skin: Color = colors.main if shade else (colors.second if pick < 0.5 and filled > 0.0 else colors.paper)
		var coat: Color = colors.ink if pick < 0.5 or shade or filled == 0.0 else (colors.main if pick < 0.85 else colors.second)
		Spectator.draw(ci, q.at, q.g, q.s, colors, skin, coat, 0.85 * filled)
		# Les vedettes ont droit aux pancartes.
		if row > 2 and not shade and Press.noise(q.s + 21) < maxf(0.0, fame[q.side] - 25.0) / 900.0:
			signs.append(q)
	Press.release(ci)
	for q: Dictionary in signs:
		_draw_sign(ci, q.at, q.side, q.s)


## Comment la foule appelle son idole : son prénom, ou une fois sur deux son surnom.
func _idol(side: int, pick: int) -> String:
	return called[side] if called[side] != "" and pick % 2 == 0 else fighters[side].first_name


## Pancarte au prénom de l'idole.
func _draw_sign(ci: Control, p: Vector2, side: int, s: int) -> void:
	var word: String = _idol(side, s)
	var wide: float = Poster.FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 18.0
	Press.flat(ci, Press.box(p.x + 27, p.y - 62, 5, 110), colors.ink)
	ci.draw_set_transform(p + Vector2(30, -68), (Press.noise(s + 2) - 0.5) * 0.22)
	Press.form(ci, Press.box(-wide * 0.5, -17, wide, 34), colors.paper if side == 0 else colors.second, colors, 0.5)
	ci.draw_string(Poster.FONT, Vector2(-wide * 0.5 + 9, 9), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, colors.main if side == 0 else colors.ink)
	ci.draw_set_transform(Vector2.ZERO)


## Demi-largeur du tapis, au fond puis devant. Les entraîneurs restent à côté, au sol.
func ring_half() -> Vector2:
	return Vector2(size.x * 0.5 - 92.0, size.x * 0.5 + 34.0) if is_narrow() else Vector2(404, 498)


## La salle autour du ring, le tapis surélevé et son tablier, puis les poteaux et les cordes.
func _draw_ring() -> void:
	var ci: Control = _ring
	var c: float = size.x * 0.5
	var g: float = ground()
	var back: float = ring_half().x
	var front: float = ring_half().y
	if not is_narrow():
		_draw_floor(ci)
	Press.flat(ci, [Vector2(c - back, g - 68), Vector2(c + back, g - 68), Vector2(c + front, g + 42), Vector2(c - front, g + 42)], colors.paper)
	var slope: float = (front - back) / 110.0
	Press.fill(ci, [Vector2(c - back, g - 68), Vector2(c + back, g - 68), Vector2(c + back + slope * 20, g - 48), Vector2(c - back - slope * 20, g - 48)], Press.dots(colors.ink, 0.5))
	Press.fill(ci, [Vector2(c - front + slope * 26, g + 16), Vector2(c + front - slope * 26, g + 16), Vector2(c + front, g + 42), Vector2(c - front, g + 42)], Press.dots(colors.main, 0.35))
	Press.form(ci, Press.box(c - front - 6, g + 40, front * 2 + 12, 24), colors.second, colors, 0.5)
	for s: float in [-1.0, 1.0]:
		_draw_post(ci, Vector2(c + s * (back - 8), g - 54), 1.0, s)
	for i in 3:
		var high: float = 88.0 + i * 56.0
		var ink: Color = colors.main if i == 1 else colors.paper
		Press.form(ci, Press.box(c - back + 8, g - 54 - high, back * 2 - 16, 7), ink, colors, 0.45)
		for s: float in [-1.0, 1.0]:
			var from: Vector2 = Vector2(c + s * (back - 8), g - 54 - high)
			var to: Vector2 = Vector2(c + s * (front - 14), g + 34 - high * 1.12)
			Press.form(ci, [from, to, to + Vector2(0, 9), from + Vector2(0, 7)], ink, colors, 0.45)
	for s: float in [-1.0, 1.0]:
		_draw_post(ci, Vector2(c + s * (front - 14), g + 40), 1.12, s)
	ci.draw_rect(Rect2(0, g + 60, size.x, size.y), colors.ink)
	ci.draw_rect(Rect2(0, g + 60, size.x, 6), colors.main)


func _draw_floor(ci: Control) -> void:
	var g: float = ground()
	ci.draw_rect(Rect2(0, g - 56, size.x, 120), colors.ink)
	Press.fill(ci, Press.box(0, g - 56, size.x, 120), Press.dots(colors.second, 0.3))
	ci.draw_rect(Rect2(0, g - 58, size.x, 5), colors.second)


## Poteau et son coussin. at : son pied, side : -1 pour notre coin, 1 pour l'autre.
func _draw_post(ci: Control, at: Vector2, k: float, side: float) -> void:
	Press.form(ci, Press.box(at.x - 13 * k, at.y - 240 * k, 26 * k, 240 * k), colors.ink, colors, 0.9, -side)
	Press.form(ci, Press.box(at.x - 18 * k, at.y - 226 * k, 36 * k, 128 * k), colors.main if side < 0 else colors.second, colors, 0.75, -side)


func _draw_boxers() -> void:
	var g: float = ground()
	var center: float = size.x * 0.5
	var shake: Vector2 = Vector2.ZERO
	if not _impact.is_empty() and _impact.big and clock > _impact.at and clock - _impact.at < 0.22:
		shake = Vector2(sin(clock * 90) * 6, 0)
	var sway: float = sin(clock * 0.6) * 46.0
	var built: Array[Dictionary] = [{}, {}]
	for i: int in [1, 0]:
		var x: float = center + sway + (-SPREAD if i == 0 else SPREAD)
		if not _down[i].is_empty() and (clock - _down[i].at < 3.0 or not _down[i].up):
			x += (FALL_IN if i == 0 else -FALL_IN) * smoothstep(0.0, 0.4, clock - _down[i].at)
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
		_boxers.draw_set_transform(Vector2(size.x * 0.5 - facing * minf(410.0, size.x * 0.5 - 130.0), ground() - (440.0 if is_narrow() else 330.0)), -0.13)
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
		var fit: int = 30
		while Phone.on and fit > 17 and Poster.FONT.get_string_size(fighters[i].full_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > width:
			fit -= 1
		_words.draw_string(Poster.FONT, Vector2(x, 36), fighters[i].full_name(), align, width, fit, colors.paper)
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
		_banner(headline, center, ground() + 6)
	elif intro < 0.9:
		_banner("Round %d" % _round, center, ground() + 6)
	for i in 2:
		if not _down[i].is_empty():
			var since: float = clock - _down[i].at
			if since > 0.5 and (since < 2.4 or (not _down[i].up and since < 3.0)):
				_center_text(Lang.t("%d !") % (int((since - 0.5) * 3.2) + 1), Vector2(center + (170.0 if i == 1 else -170.0), ground() - 420.0 if is_narrow() else 260.0), 120, colors.paper, colors.ink, _words, 22)
	if clock > result.duration + 0.5:
		_banner({"ko": Lang.t("K.-O. !"), "tko": Lang.t("Arrêt de l'arbitre"), "points": Lang.t("Décision des juges")}[result.method], center, ground() + 6)
		_center_text(Lang.t("Vainqueur : %s") % fighters[result.winner].full_name(), Vector2(center, ground() - 66), 34, colors.paper, colors.ink)


func _banner(content: String, center: float, y: float) -> void:
	var fit: int = 72
	while fit > 30 and Poster.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > size.x - 150.0:
		fit -= 2
	var width: float = Poster.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x
	var flag: PackedVector2Array = [Vector2(center - width / 2 - 46, y - 48), Vector2(center + width / 2 + 60, y - 58), Vector2(center + width / 2 + 40, y + 46), Vector2(center - width / 2 - 60, y + 54)]
	Press.form(_words, flag, colors.main, colors, 1.0)
	_center_text(content, Vector2(center, y + fit * 0.35), fit, colors.paper)


func _center_text(content: String, at: Vector2, font_size: int, color: Color, outline: Variant = null, ci: Control = _words, thick: int = 14) -> void:
	var width: float = Poster.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var from: Vector2 = at - Vector2(width / 2, 0)
	if outline != null:
		ci.draw_string_outline(Poster.FONT, from, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, thick, outline)
	ci.draw_string(Poster.FONT, from, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
