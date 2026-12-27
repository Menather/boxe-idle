class_name CornerScene
extends TrainingScene
## Le coin de l'entraîneur : Rocco ou l'ancien boxeur, et Gisèle, derrière celui qui
## s'entraîne. Il chronomètre, conseille, s'endort si le joueur s'absente et saute de joie
## quand une stat atteint son plafond. Il n'apporte aucun bonus. Répliques dans data/coach.json.

## Place par entraînement et par palier : part de la largeur, pieds au-dessus de g, taille,
## puis de quoi il se sert. Sans rien, il est debout.
const PLACES: Dictionary = {
	"force": [[0.1, 0, 0.74, ""], [0.1, 0, 0.74, ""], [0.1, 0, 0.74, ""], [0.09, 0, 0.62, ""], [0.09, 0, 0.74, ""], [0.1, 0, 0.74, ""]],
	"vitesse": [[0.17, -8, 0.68, "moped"], [0.12, 0, 0.74, ""], [0.14, -8, 0.6, "moped"], [0.1, 0, 0.74, ""], [0.1, 0, 0.74, ""], [0.08, 0, 0.7, ""]],
	"endurance": [[0.12, 60, 0.7, "lift"], [0.92, 0, 0.55, "moped"], [0.1, 122, 0.62, ""], [0.0, 0, 0.62, "yak"], [0.08, 0, 0.7, ""], [0.0, 0, 0.62, "rover"]],
	"defense": [[0.12, 0, 0.74, ""], [0.12, 0, 0.74, ""], [0.1, 0, 0.74, ""], [0.08, 0, 0.74, ""], [0.1, 0, 0.74, ""], [0.1, 0, 0.74, ""]],
	"technique": [[0.09, 76, 0.74, "seat"], [0.1, 0, 0.74, ""], [0.0, 0, 0.0, "mitts"], [0.08, 0, 0.74, ""], [0.09, 0, 0.74, ""], [0.09, 0, 0.74, ""]],
	"encaissement": [[0.1, 40, 0.74, "seat"], [0.1, 64, 0.74, "seat"], [0.09, 0, 0.74, ""], [0.08, 0, 0.74, ""], [0.17, 0, 0.5, ""], [0.07, 0, 0.62, ""]],
	"salle": [[0.8, -16, 1.06, "gym"]],
	"travail": [[0.88, 318, 0.56, "roof"], [0.88, 318, 0.56, "roof"], [0.88, 318, 0.56, "roof"], [0.88, 318, 0.56, "roof"],
		[0.88, 318, 0.56, "roof"], [0.88, 318, 0.56, "roof"], [0.88, 318, 0.56, "roof"], [0.88, 318, 0.56, "roof"]],
}
## Montures dessinées par-dessus un décor qui défile, donc devant lui.
const OVER: Array[String] = ["gym", "moped", "lift", "yak", "rover"]
const EDGES: Array[String] = ["hat", "brim", "hair", "head", "torso", "arm_f", "arm_b", "leg_f", "leg_b", "shorts_f", "shorts_b", "hem"]
## Largeur d'une ligne de bulle, et lettres.
const ROOM: float = 236.0
const LETTERS: int = 26

static var data: Dictionary = Data._load("coach")

var line_: String = ""

## Horloge en vraies secondes : ni la fatigue du boxeur ni la vitesse de test ne la changent.
var _now: float = 0.0
var _said_at: float = -100.0
var _next_at: float = 5.0
var _joy_at: float = -100.0
var _last_line: int = -1
var _idle: float = 0.0
var _head: Vector2 = Vector2.INF


## Ce qu'il dit selon sa carrière : « rocco », puis le plus haut titre de l'ancien.
static func voice_of(lineage: Array) -> String:
	return "rocco" if lineage.is_empty() else StoryScreen.scene_of(lineage[-1].get("titles", {}))


func place() -> Array:
	return PLACES[v.stat][v.tier - (0 if v.stat == "travail" else 1)]


func is_over() -> bool:
	return PLACES.has(v.stat) and place()[3] in OVER


func is_asleep() -> bool:
	return _idle > data.times.sleep


## Le joueur est là : l'entraîneur ne s'endort pas. Une fois endormi, il en faut plus.
func stir() -> void:
	if not is_asleep():
		_idle = 0.0


## Où le toucher pour le réveiller ; vide quand il n'est pas dessiné.
func spot_of_sleeper() -> Rect2:
	if not is_asleep() or _head == Vector2.INF:
		return Rect2()
	var s: float = place()[2]
	return Rect2(_head + Vector2(-80, -80) * s, Vector2(170, 270) * s)


## Le joueur a cliqué : l'entraîneur se réveille en sursaut.
func wake() -> void:
	var slept: bool = is_asleep()
	_idle = 0.0
	if slept:
		say("wake")


func tick(delta: float) -> void:
	_now += delta
	_idle += delta
	if is_asleep() or not PLACES.has(v.stat):
		return
	if _now > _next_at:
		say("work" if v.stat == "travail" and randf() < 0.6 else v.voice)


## Une réplique au hasard, jamais deux fois de suite la même.
func say(kind: String) -> void:
	var lines: Array = data.lines[kind]
	var pick: int = randi() % lines.size()
	if lines[pick].hash() == _last_line:
		pick = (pick + 1) % lines.size()
	_last_line = lines[pick].hash()
	line_ = lines[pick]
	_said_at = _now
	_next_at = _now + data.times.between * randf_range(0.8, 1.3)


func cheer() -> void:
	_idle = 0.0
	_joy_at = _now
	say("capped")


func is_talking() -> bool:
	return _now - _said_at < data.times.talk


# --- L'entraîneur ------------------------------------------------------------

func actors(_tier: int) -> void:
	_head = Vector2.INF
	if v.coach.is_empty() or not PLACES.has(v.stat):
		return
	var spot_: Array = place()
	var s: float = spot_[2]
	var at: Vector2 = Vector2(size.x * spot_[0], g + 4 - spot_[1])
	match spot_[3]:
		"":
			var pool: bool = v.stat == "endurance" and v.tier == 3
			if not pool:
				shadow(at, 74 * s)
			_stand(at, s)
			# À la piscine, le nageur passerait devant elle.
			gisele(at + (Vector2(-46, 4) if pool else Vector2(74, 14)), 0.42, 2.5, -1.0)
		"gym":
			shadow(at, 74)
			_stand(at, s, -1.0)
		"mitts":
			# Ici, c'est lui qui tient les pattes d'ours.
			gisele(Vector2(size.x * 0.1, g + 18), 0.42, 2.5, -1.0)
		"seat":
			_sit(at, s, 0.0, Vector2(62, spot_[1] / s - 4))
			gisele(Vector2(at.x + 72, g + 18), 0.42, 2.5, -1.0)
		"roof":
			# Assis sur le camion, il dirige ; plus petit quand le ciel manque.
			s = minf(s, (at.y - 6) / 172.0)
			_sit(at, s, -0.1, Vector2(64, 40))
			gisele(at + Vector2(-86, -10), 0.42)
		"moped":
			_moped(at, s)
		"lift":
			_lift(at, s)
		"yak":
			var x: float = size.x * 0.56 - 236 + sin(clock * 0.8) * 10
			var back: Vector2 = Vector2(x - 6, g + 20 + 236 * 0.16 - 126 - absf(sin(clock * 6.0)) * 4 * signf(tempo))
			_sit(back, s, -0.05, Vector2(42, 74))
			gisele(back + Vector2(-50, 12), 0.4)
		"rover":
			var x: float = size.x * 0.42 - 206 + sin(clock * 0.9) * 12
			var deck: Vector2 = Vector2(x - 14, g - 42 - absf(sin(clock * 7.0)) * 3)
			_sit(deck, s, -0.05, Vector2(54, 44))
			_helmet(_head, 62 * s)
			gisele(Vector2(x + 100, g + 26), 0.42, 2.5, -1.0)
			_helmet(Vector2(x + 128, g + 9), 17)


## Pose du moment : endormi, fou de joie, bavard, ou l'œil sur le chronomètre.
func _mood(p: Dictionary) -> Dictionary:
	var joy: float = _now - _joy_at
	p.hip += Vector2(0, sin(_now * 2.0) * 1.6)
	if is_asleep():
		p.merge({"lean": p.lean + 0.2 + sin(_now * 1.1) * 0.03, "head": Vector2(12, 20 + sin(_now * 1.1) * 3), "gf": Vector2(44, -128) + p.hip * 0.8, "gb": Vector2(16, -124) + p.hip * 0.8}, true)
	elif joy < data.times.joy:
		var beat: float = absf(sin(joy * 7.0))
		p.merge({"gf": Vector2(72, -300 + beat * 20) + p.hip, "gb": Vector2(-66, -304 + beat * 20) + p.hip, "head": Vector2(0, -4)}, true)
	elif is_talking():
		p.gf = Vector2(96 + sin(_now * 6.0) * 12, -214 + cos(_now * 7.5) * 14) + p.hip
		p.head = Vector2(3 + sin(_now * 9.0) * 2, 0)
	else:
		# Il suit le chronomètre, puis lève les yeux.
		var look_down: float = 1.0 if fmod(_now, 6.0) < 4.0 else 0.0
		p.gf = Vector2(66, -204 + sin(_now * 2.0) * 2) + p.hip
		p.head = Vector2(4, 5 * look_down)
	return p


func _stand(at: Vector2, s: float, facing: float = 1.0) -> void:
	var joy: float = _now - _joy_at
	var p: Dictionary = pose({"gb": Vector2(-34, -140)})
	if joy < data.times.joy:
		var air: float = absf(sin(joy * 7.0)) * 34
		at.y -= air * s
		p.ff = Vector2(30, -air * 0.2)
	elif is_asleep():
		p.ff = Vector2(44, 0)
	_paint(at, s, _mood(p), facing)


## Assis : at est sous ses fesses. feet : pieds, à partir de là, en avant et en dessous.
func _sit(at: Vector2, s: float, lean: float, feet: Vector2) -> void:
	var joy: float = _now - _joy_at
	if joy < data.times.joy:
		at.y -= absf(sin(joy * 7.0)) * 12
	var p: Dictionary = pose({"hip": Vector2(0, 124), "lean": lean, "ff": feet, "fb": feet - Vector2(20, 4), "gb": Vector2(-20, -20)})
	_paint(at, s, _mood(p))


func _paint(at: Vector2, s: float, p: Dictionary, facing: float = 1.0) -> void:
	var f: Dictionary = Figure.build(at, s, facing, p, v.coach, false)
	if v.tier in [4, 6] and v.stat not in ["travail", "salle"]:
		# Sur un décor d'encre, un liseré clair le détache.
		for part: Dictionary in f.parts:
			if part.id in EDGES:
				Press.outline(fg, part.poly, colors.paper, 9.0 * s)
	Figure.paint(fg, f, colors)
	_head = f.points.head
	towel(f.points.shoulder_f, s)
	if is_asleep():
		for i in 3:
			var t: float = fposmod(_now * 0.3 + i / 3.0, 1.0)
			var z: Vector2 = _head + Vector2(18 + t * 34 + sin(t * 7.0) * 6, -34 - t * 78)
			words(fg, z + Vector2(2, 2), "Z", int(20 + t * 22), colors.ink)
			words(fg, z, "Z", int(20 + t * 22), colors.paper)
	elif _now - _joy_at >= data.times.joy:
		_stopwatch(f.points.hand_f, s)


func _stopwatch(at: Vector2, s: float) -> void:
	var c: Vector2 = at + Vector2(10, -12) * s
	form(Press.box(c.x - 5 * s, c.y - 26 * s, 10 * s, 12 * s), colors.second, 0.3)
	form(Press.ellipse(c, 19 * s, 19 * s), colors.second, 0.35)
	Press.flat(fg, Press.ellipse(c, 13 * s, 13 * s), colors.paper)
	line([c, c + Vector2.from_angle(_now * TAU / 4.0) * 11 * s], colors.main, 4 * s)


func _helmet(at: Vector2, r: float) -> void:
	if at == Vector2.INF:
		return
	Press.fill(fg, Press.ellipse(at, r, r, 0, 36), Press.dots(colors.paper, 0.14))
	Press.outline(fg, Press.ellipse(at, r, r, 0, 36), colors.ink, 7)
	Press.outline(fg, Press.ellipse(at, r, r, 0, 36), colors.paper, 3)


# --- Ses moyens de transport -------------------------------------------------

## La mobylette du club, Gisèle dans le panier.
func _moped(at: Vector2, s: float) -> void:
	var rolling: bool = tempo > 0.0
	at.y += 22 + (sin(clock * 23.0) * 1.2 if rolling else 0.0)
	var f: Transform2D = Transform2D(0.0, Vector2(s, s), 0.0, at)
	shadow(at + Vector2(0, 2), 118 * s)
	for x: float in [-72.0, 84.0]:
		fg.draw_arc(f * Vector2(x, -30), 26 * s, 0, TAU, 28, colors.ink, 13 * s, true)
		fg.draw_arc(f * Vector2(x, -30), 26 * s, 0, TAU, 28, colors.paper, 3 * s, true)
		for i in 3:
			var d: Vector2 = Vector2.from_angle(clock * 9.0 + PI * i / 3.0) * 24
			line([f * (Vector2(x, -30) - d), f * (Vector2(x, -30) + d)], colors.ink, 3 * s)
	line([f * Vector2(84, -30), f * Vector2(58, -128)], colors.ink, 13 * s)
	form(f * Press.smooth([Vector2(-96, -52), Vector2(-92, -84), Vector2(-20, -84), Vector2(4, -40), Vector2(38, -40), Vector2(56, -110), Vector2(70, -108), Vector2(58, -20), Vector2(-24, -18), Vector2(-50, -52)], 3), colors.main, 0.6)
	form(f * Press.box(-80, -98, 74, 16), colors.ink, 0.4)
	var p: Dictionary = pose({"hip": Vector2(-22, 34), "lean": 0.1, "ff": Vector2(34, -36), "fb": Vector2(16, -36)})
	p = _mood(p)
	if _now - _joy_at >= data.times.joy and not is_asleep():
		p.gb = Vector2(62, -138)
	var hold: Vector2 = f * Vector2(66, -134)
	line([f * Vector2(58, -126), hold], colors.ink, 9 * s)
	_paint(at, s, p)
	form(f * Press.ellipse(Vector2(84, -112), 13, 15), colors.second, 0.3)
	# Le panier arrière et sa passagère.
	gisele(f * Vector2(-118, -96), 0.42)
	form(f * PackedVector2Array([Vector2(-158, -116), Vector2(-84, -116), Vector2(-92, -72), Vector2(-150, -72)]), colors.second, 0.4)
	if rolling:
		for i in 3:
			var t: float = fposmod(clock * 1.4 + i / 3.0, 1.0)
			Press.fill(fg, Press.ellipse(f * Vector2(-112 - t * 60, -34 - t * 22), 5 + t * 12, 4 + t * 10, 0, 14), Press.dots(colors.ink, 0.6 - t * 0.4))


## L'immeuble est sans ascenseur ; le monte-charge, lui, n'a rien dit à personne.
func _lift(at: Vector2, s: float) -> void:
	at.y += sin(clock * 1.7) * 5.0
	for x: float in [-58.0, 74.0]:
		line([Vector2(at.x + x, -10), at + Vector2(x, 0)], colors.ink, 8)
		line([Vector2(at.x + x, -10), at + Vector2(x, 0)], colors.paper, 3)
	_stand(at, s)
	gisele(at + Vector2(50, 0), 0.36)
	form(Press.box(at.x - 66, at.y - 2, 148, 14), colors.paper, 0.5)
	form(Press.box(at.x - 66, at.y + 12, 148, 8), colors.ink, 0.3)


# --- Sa bulle ----------------------------------------------------------------

## Dessinée à part, par-dessus tout le monde.
func talk(ci: CanvasItem) -> void:
	if _head == Vector2.INF or not is_talking() or is_asleep():
		return
	var rows: PackedStringArray = rows_of(line_)
	var wide: float = 0.0
	for row: String in rows:
		wide = maxf(wide, Poster.FONT.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x)
	var half: Vector2 = Vector2(wide * 0.5 + 15, rows.size() * 14.0 + 9)
	var c: Vector2 = Vector2(clampf(_head.x, half.x + 12, size.x - half.x - 12), maxf(_head.y - 62 - half.y, half.y + 10))
	var tip: Vector2 = Vector2(clampf(_head.x + 8, c.x - half.x + 24, c.x + half.x - 24), c.y + half.y + 20)
	var root: Array[Vector2] = [Vector2(tip.x - 11, c.y + half.y - 4), Vector2(tip.x + 11, c.y + half.y - 4)]
	if _head.y - half.y * 2.0 - 72.0 < 0.0:
		# Pas de place au-dessus de lui : la bulle passe à côté, vers le milieu.
		var way: float = 1.0 if _head.x < size.x * 0.5 else -1.0
		c = Vector2(_head.x + way * (half.x + 74), maxf(_head.y - 8, half.y + 10))
		tip = Vector2(_head.x + way * 46, c.y + 8)
		root = [Vector2(c.x - way * (half.x - 2), c.y - 9), Vector2(c.x - way * (half.x - 2), c.y + 13)]
	var poly: PackedVector2Array = Press.smooth([c + Vector2(-half.x, -half.y), c + Vector2(0, -half.y - 4), c + Vector2(half.x, -half.y), c + Vector2(half.x + 6, 0),
		c + half, c + Vector2(0, half.y + 4), c + Vector2(-half.x, half.y), c + Vector2(-half.x - 6, 0)], 4)
	poly = Press.union(poly, PackedVector2Array([root[0], tip, root[1]]))
	Press.flat(ci, poly, colors.paper)
	Press.outline(ci, poly, colors.ink, 4)
	for i in rows.size():
		words(ci, Vector2(c.x, c.y + (i - (rows.size() - 1) * 0.5) * 28.0), rows[i], LETTERS, colors.ink)


## Coupe une réplique en lignes de bulle, aussi égales que possible.
static func rows_of(text: String, widest: float = ROOM) -> PackedStringArray:
	var rows: PackedStringArray = _cut(text, widest)
	for room in range(int(widest) - 12, 60, -12):
		var tighter: PackedStringArray = _cut(text, room)
		if tighter.size() > rows.size():
			break
		rows = tighter
	return rows


static func _cut(text: String, room: float) -> PackedStringArray:
	var rows: PackedStringArray = [""]
	for word: String in text.split(" "):
		var longer: String = (rows[-1] + " " + word).strip_edges()
		if rows[-1] != "" and Poster.FONT.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x > room:
			rows.append(word)
		else:
			rows[-1] = longer
	return rows
