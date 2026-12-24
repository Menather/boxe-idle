class_name StoryScene
extends TrainingScene
## La salle à la fermeture : une ampoule, un sac fatigué, une fuite, et Gisèle.

const HERO_X: float = 0.31
const COACH_X: float = 0.71
const MIDDLE: float = 0.51
const BAG_X: float = 0.1
## Vol du trousseau, en secondes, et temps de marche de l'ancien champion.
const FLIGHT: float = 0.5
const WALK: float = 2.4
## Bruits des gestes : [geste, secondes, son].
const CUES: Array = [["lamp", 0.1, "ampoule"], ["lamp", 1.5, "ampoule"], ["chew", 0.3, "croque"], ["chew", 1.4, "croque"],
	["jab", 0.35, "esquive"], ["show", 0.3, "cles"], ["throw", 0.3, "esquive"], ["throw", 0.8, "coup_moyen"], ["throw", 0.85, "cles"],
	["place", 0.7, "cles"], ["give", 0.3, "esquive"], ["give", 0.8, "cles"], ["leak", 0.1, "drap"]]

## La balle de Rocco : durée d'un rebond, et rebonds par réplique. Un geste à deux mains
## attend qu'il l'ait rattrapée.
const BOUNCE: float = 0.62
const BOUNCES: int = 4
const BOUNCES_BEFORE: int = 2
const TWO_HANDS: Array[String] = ["jab", "carry", "guard"]

var _view: StoryView:
	get: return v
var _bigger: float:
	get: return 1.1 if _view.scene == "world" else 1.0


func delay(gesture: String) -> float:
	return BOUNCE * BOUNCES_BEFORE if _view.scene == "intro" and gesture in TWO_HANDS else 0.0


## Rebonds écoulés depuis le début de la réplique, négatif quand la balle est en main.
func _bounce(now: float) -> float:
	if _view.scene != "intro" or _view.speaker != "coach":
		return -1.0
	var t: float = (now - _view.spoke) / BOUNCE
	return t if t < (BOUNCES_BEFORE if _view.gesture in TWO_HANDS else BOUNCES) else -1.0


func sounds(before: float) -> void:
	var ball: float = _bounce(clock)
	if ball >= 0.0 and floorf(ball + 0.5) > floorf(maxf(_bounce(before), 0.0) + 0.5):
		Sound.play("rebond")
	for cue: Array in CUES:
		var now: float = _view.since(cue[0])
		if now >= cue[1] and _view.since(cue[0], before) < cue[1]:
			Sound.play(cue[2])


func mouth(who: String) -> Vector2:
	var hero: bool = who == "hero"
	var tall: float = SCALE * (1.0 if hero else _bigger)
	return Vector2(size.x * (HERO_X if hero else COACH_X), g + 20 - 322 * tall)


# --- Décor -------------------------------------------------------------------

func backdrop(_tier: int) -> void:
	bg.draw_rect(Rect2(Vector2.ZERO, size), colors.main)
	for row in maxi(19, int(g / 34.0) + 1):
		var y: float = g - 34 * (row + 1)
		bg.draw_rect(Rect2(0, y, size.x, 2.5), colors.ink)
		for k in int(size.x / 78.0) + 2:
			var x: float = k * 78 - (39 if row % 2 else 0)
			bg.draw_rect(Rect2(x, y, 2.5, 34), colors.ink)
			if Press.noise(row * 31 + k) > 0.75:
				Press.fill(bg, Press.box(x + 3, y + 3, 75, 31), Press.dots(colors.ink, 0.35))
	# Le soir gagne par les bords.
	for i in 3:
		var w: float = size.x * (0.27 - i * 0.075)
		for x: float in [0.0, size.x - w]:
			Press.fill(bg, Press.box(x, 0, w, g), Press.dots(colors.ink, 0.3))
	_window(size.x * 0.2, g - 372)
	placard(size.x * 0.855, g - 330, "ROCCO", 0.03)
	_wanted(size.x * 0.15, g - 232)
	_pipe(size.x * 0.955)
	ground()


func _window(x: float, y: float) -> void:
	deco(Press.box(x - 70, y, 140, 112), colors.paper, 0.6)
	bg.draw_rect(Rect2(x - 60, y + 10, 120, 92), colors.ink)
	bg.draw_circle(Vector2(x + 26, y + 40), 19, colors.paper, true, -1.0, true)
	bg.draw_circle(Vector2(x + 18, y + 35), 17, colors.ink, true, -1.0, true)
	for i in 7:
		bg.draw_circle(Vector2(x - 52 + Press.noise(i + 5) * 60, y + 18 + Press.noise(i + 40) * 74), 1.8, colors.paper, true, -1.0, true)
	bg.draw_rect(Rect2(x - 3, y + 10, 6, 92), colors.paper)
	bg.draw_rect(Rect2(x - 60, y + 53, 120, 6), colors.paper)


## L'annonce que tout le monde a mal lue.
func _wanted(x: float, y: float) -> void:
	var f: Transform2D = Transform2D(-0.05, Vector2(x, y))
	deco(f * Press.box(0, 0, 138, 86), colors.paper, 0.4)
	bg.draw_set_transform_matrix(f)
	words(bg, Vector2(69, 27), Lang.t("Cherche"), 27, colors.ink, 118)
	words(bg, Vector2(69, 60), Lang.t("plombier"), 32, colors.main, 118)
	bg.draw_set_transform_matrix(Transform2D.IDENTITY)
	Press.flat(bg, Press.ellipse(f * Vector2(69, 4), 5, 5), colors.ink)


func _pipe(x: float) -> void:
	deco(Press.box(x - 9, -10, 18, g - 250), colors.paper, 0.5)
	deco(Press.box(x - 15, g - 272, 30, 18), colors.second, 0.5)


# --- Acteurs -----------------------------------------------------------------

func actors(_tier: int) -> void:
	var lit: bool = _lit()
	_glow(lit)
	_bag()
	_drip()
	var intro: bool = _view.scene == "intro"
	var points: Dictionary = {}
	if intro:
		_chair(Vector2(size.x * MIDDLE, g + 18))
		gisele(Vector2(size.x * MIDDLE + 4, g - 78), 1.0)
		_hero()
		points = _coach()
	else:
		_hero()
		points = _coach()
		_counter()
	_keys(points)
	_bulb(lit)


## L'ampoule hésite au début, puis de temps en temps.
func _lit() -> bool:
	var t: float = clock if clock < 2.2 else fposmod(clock, 7.0) - 6.4
	return t < 0.0 or sin(t * 31.0) + sin(t * 47.0) > -0.5


func _lamp() -> Vector2:
	var bump: float = _view.since("enter") - WALK * 0.85
	var swing: float = sin(bump * 5.0) * 26.0 * exp(-bump * 0.8) if bump > 0.0 and _view.scene == "world" else 0.0
	return Vector2(size.x * MIDDLE + 14 + swing + sin(clock * 0.9) * 3.0, g - 352)


func _glow(lit: bool) -> void:
	if not lit:
		Press.fill(fg, Press.box(0, 0, size.x, g - 8), Press.dots(colors.ink, 0.45))
		return
	var at: Vector2 = _lamp()
	var foot: float = g - 8
	Press.fill(fg, [at + Vector2(-26, 0), at + Vector2(26, 0), Vector2(at.x + 420, foot), Vector2(at.x - 420, foot)], colors.second)
	Press.fill(fg, [at + Vector2(-16, 0), at + Vector2(16, 0), Vector2(at.x + 250, foot), Vector2(at.x - 250, foot)], Press.dots(colors.paper, 0.5))


func _bulb(lit: bool) -> void:
	var at: Vector2 = _lamp()
	line([Vector2(size.x * MIDDLE + 14, -10), at + Vector2(0, -34)], colors.ink, 5)
	if lit:
		for i in 8:
			var d: Vector2 = Vector2.from_angle(TAU * i / 8 + 0.2)
			line([at + d * 30, at + d * (40 + 5 * sin(clock * 9 + i * 2))], colors.paper, 4)
	form(Press.ellipse(at, 19, 21), colors.paper if lit else colors.ink, 0.4)
	form(Press.box(at.x - 10, at.y - 36, 20, 18), colors.ink, 0.4)


## Le vieux sac, rapiécé. Il finit par perdre son rembourrage.
func _bag() -> void:
	var leak: float = _view.since("leak")
	var turn: float = sin(clock * 1.3) * 0.025
	var f: Transform2D = Transform2D(turn, Vector2(size.x * BAG_X, -20))
	var low: float = g - 60
	line([f * Vector2(0, 0), f * Vector2(0, low - 230)], colors.ink, 7)
	line([f * Vector2(-34, low - 196), f * Vector2(0, low - 232), f * Vector2(34, low - 196)], colors.ink, 6)
	form(f * Press.smooth([Vector2(-42, low - 200), Vector2(0, low - 206), Vector2(42, low - 200), Vector2(46, low - 90), Vector2(44, low - 4),
		Vector2(0, low + 8), Vector2(-46, low - 4), Vector2(-45, low - 90)]), colors.main, 0.9)
	form(f * Transform2D(0.2, Vector2(-14, low - 150)) * Press.box(-18, -16, 36, 32), colors.second, 0.4)
	form(f * Transform2D(-0.15, Vector2(16, low - 40)) * Press.box(-16, -14, 32, 28), colors.paper, 0.4)
	var seam: Vector2 = f * Vector2(20, low - 104)
	if leak < 0.0:
		line([seam + Vector2(-4, -26), seam + Vector2(4, 26)], colors.ink, 4)
		for i in 5:
			line([seam + Vector2(-10, -20 + i * 10), seam + Vector2(8, -23 + i * 10)], colors.ink, 3)
		return
	var open: float = clampf(leak * 3.0, 0.2, 1.0)
	Press.flat(fg, Press.smooth([seam + Vector2(-4, -30), seam + Vector2(13 * open, 0), seam + Vector2(2, 30), seam + Vector2(-13 * open, 2)]), colors.ink)
	form(Press.ellipse(seam + Vector2(4, 4), 11 * open, 13 * open), colors.paper, 0.4)
	var floor_: float = g + 26
	for i in 16:
		var age: float = leak - i * 0.22
		if age < 0.0:
			break
		var x: float = seam.x + 12 + minf(age, 1.0) * (18 + Press.noise(i) * 60)
		var y: float = minf(seam.y + age * 26 + age * age * 210, floor_ - Press.noise(i + 9) * 16)
		form(Press.ellipse(Vector2(x, y), 9 + Press.noise(i + 3) * 6, 7 + Press.noise(i + 6) * 4, i), colors.paper, 0.3)


## La fuite, dans son seau. Aucun plombier n'est jamais venu.
func _drip() -> void:
	var x: float = size.x * 0.955
	var fall: float = fposmod(clock * 0.8, 1.0)
	var top: float = g - 250
	Press.flat(fg, Press.smooth([Vector2(x, top + fall * fall * 210 - 12), Vector2(x + 6, top + fall * fall * 210), Vector2(x, top + fall * fall * 210 + 7), Vector2(x - 6, top + fall * fall * 210)]), colors.paper)
	form([Vector2(x - 34, g - 48), Vector2(x + 34, g - 48), Vector2(x + 25, g + 14), Vector2(x - 25, g + 14)], colors.second, 0.6)
	Press.flat(fg, Press.ellipse(Vector2(x, g - 48), 34, 7), colors.ink)
	Press.flat(fg, Press.ellipse(Vector2(x, g - 47), 27, 4), colors.paper)


func _chair(at: Vector2) -> void:
	shadow(at, 70)
	for x: float in [-42.0, 34.0]:
		form(Press.box(at.x + x, at.y - 84, 9, 84), colors.ink, 0.3)
	form(Press.box(at.x - 56, at.y - 98, 112, 16), colors.main, 0.5)


func _counter() -> void:
	var x: float = size.x * MIDDLE
	var top: float = _counter_top()
	form(Press.box(x - 118, top, 236, g + 24 - top), colors.ink, 0.6)
	for i in 3:
		form(Press.box(x - 106 + i * 73, top + 24, 66, g + 8 - top - 24), colors.main, 0.5)
	form(Press.box(x - 130, top - 6, 260, 18), colors.paper, 0.5)
	gisele(Vector2(x - 74, top - 6), 0.72)
	var placed: float = _view.since("place")
	if _view.scene == "nation" and placed >= 0.0:
		var drop: float = clampf((placed - 0.4) / 0.3, 0.0, 1.0)
		if drop > 0.0:
			BeltArt.paint(fg, "nation", Transform2D(0.0, Vector2.ONE * 0.56, 0.0, Vector2(x + 34, top - 34 - (1.0 - drop * drop) * 60)), colors)


func _counter_top() -> float:
	return g - 112


## Gisèle, tortue. at : sous ses pattes. Elle mâche plus fort quand on parle d'elle.
func gisele(at: Vector2, s: float) -> void:
	var f: Transform2D = Transform2D(0.0, Vector2(-s, s), 0.0, at)
	var chew: float = absf(sin(clock * (7.0 if _view.speaker == "" and _view.since("chew") >= 0.0 else 2.5)))
	for x: float in [-30.0, 22.0]:
		form(f * Press.smooth([Vector2(x - 9, -16), Vector2(x + 9, -16), Vector2(x + 13, 0), Vector2(x - 9, 0)]), colors.paper, 0.35)
	form(f * Press.smooth([Vector2(-40, -14), Vector2(-60, -5), Vector2(-40, -6)]), colors.paper, 0.3)
	# La salade, puis la tête qui y va.
	var leaf: Vector2 = Vector2(90, -26)
	form(f * Press.smooth([leaf + Vector2(-10, 10), leaf + Vector2(-2, -14), leaf + Vector2(12, -20), leaf + Vector2(20, -6), leaf + Vector2(30, 2), leaf + Vector2(18, 16), leaf + Vector2(8, 26)]), colors.second, 0.35)
	line(f * PackedVector2Array([leaf + Vector2(-4, 6), leaf + Vector2(18, 0)]), colors.ink, 2.5 * s)
	form(f * Press.smooth([Vector2(28, -14), Vector2(44, -34), Vector2(56, -50 + chew * 3), Vector2(74, -50 + chew * 3), Vector2(85, -38 + chew * 4), Vector2(80, -26 + chew * 5), Vector2(62, -24 + chew * 3), Vector2(46, -8)]), colors.paper, 0.45)
	Press.flat(fg, f * Press.ellipse(Vector2(70, -41 + chew * 3), 3.4, 4.2, 0, 12), colors.ink)
	line(f * PackedVector2Array([Vector2(85, -32 + chew * 4), Vector2(72, -30 + chew * 2)]), colors.ink, 2.5 * s)
	form(f * Press.smooth([Vector2(-46, -10), Vector2(-42, -36), Vector2(-20, -58), Vector2(8, -60), Vector2(32, -42), Vector2(42, -12), Vector2(0, -6)]), colors.main, 0.7)
	for c: Vector2 in [Vector2(-22, -30), Vector2(-2, -42), Vector2(18, -28)]:
		form(f * Press.ellipse(c, 10, 9, 0.0, 6), colors.second, 0.3)


# --- Les deux boxeurs --------------------------------------------------------

func _talking(p: Dictionary, who: String) -> Dictionary:
	var on: bool = _view.speaker == who
	p.hip += Vector2(0, sin(clock * (5.0 if on else 2.0) + (0.0 if who == "hero" else 1.4)) * 2.0)
	if on:
		p.gf += Vector2(34 + sin(clock * 3.1) * 12, -46 + cos(clock * 4.3) * 14)
		p.head += Vector2(sin(clock * 5.0) * 2.0, 0)
	return p


func _hero() -> void:
	var at: Vector2 = Vector2(size.x * HERO_X, g + 20)
	var p: Dictionary = _talking(Figure.pose("stand"), "hero")
	var seat: float = _view.since("seat")
	if seat >= 0.0 and seat < 3.4:
		# Il va pour s'asseoir, puis revient à sa place.
		var go: float = smoothstep(0.3, 1.1, seat) - smoothstep(1.9, 2.7, seat)
		at.x += go * size.x * 0.075
		p = Figure.blend(p, pose({"hip": Vector2(-14, 26), "lean": 0.3}), go)
	var hit: float = _view.since("throw") - 0.8
	if hit >= 0.0:
		p = Figure.blend(Figure.pose("hit"), p, smoothstep(0.7, 1.6, hit))
	var catch: float = _view.since("give")
	if catch >= 0.0:
		var up: float = smoothstep(0.2, 0.75, catch)
		p.gf = p.gf.lerp(Vector2(86, -232), up * (1.0 - smoothstep(1.4, 2.2, catch) * 0.35))
	shadow(at, 62)
	person(at, p)
	_hand = at + p.gf * SCALE
	if hit >= 0.0 and hit < 0.5:
		burst(at + Vector2(6, -292) * SCALE, hit / 0.5, 46)


var _hand: Vector2


func _coach() -> Dictionary:
	var scene: String = _view.scene
	var s: float = SCALE * _bigger
	var at: Vector2 = Vector2(size.x * COACH_X, g + 20)
	var p: Dictionary = _talking(Figure.pose("stand"), "coach")
	var enter: float = _view.since("enter")
	if scene in ["continent", "world"]:
		var t: float = clampf(enter / WALK, 0.0, 1.0)
		if t < 1.0:
			at.x += (1.0 - t) * size.x * 0.42
			var c: float = clock * 7.0
			p = run_pose(c, 0.08, 0.5)
			if scene == "continent":
				# Une jambe raide, un sourire crispé.
				p.hip.y += maxf(0.0, sin(c)) * 16.0
				p.lean = 0.08 + maxf(0.0, sin(c)) * 0.16
	p = _gesture(p)
	var ball: float = _bounce(clock)
	# Hauteur de la balle, de 0 au sol à 1 dans la main.
	var high: float = 1.0 - pow(1.0 - absf(fposmod(ball, 1.0) * 2.0 - 1.0), 2.0) if ball >= 0.0 else 1.0
	if ball >= 0.0:
		p.gb = Vector2(110, -138 + (high - 0.6) * -30.0)
	shadow(at, 72 * _bigger)
	var f: Dictionary = person(at, p, s, -1.0, _view.coach)
	var q: Dictionary = f.points
	match scene:
		"intro":
			# Quand il boxe ou lance les clés, la balle est dans sa poche.
			if ball >= 0.0:
				_ball(q.hand_b, ball, high)
			elif _view.speaker != "coach" and (_view.since("throw") < 0.0 or _view.since("throw") > 1.1):
				_ball(q.hand_f, ball, high)
		"none":
			_flea_belt(q.waist, s)
		"continent":
			BeltArt.paint(fg, "continent", Transform2D(-1.12, Vector2.ONE * 0.5, 0.0, q.shoulder_f + Vector2(8, 34)), colors)
		"world":
			BeltArt.paint(fg, "world", Transform2D(0.0, Vector2.ONE * s * 0.52, 0.0, q.waist), colors, 62.0)
	if scene in ["none", "world"]:
		Figure.paint(fg, f, colors, ["arm_f", "wrap_f", "fist_f"])
	return q


## Le geste en cours, par-dessus la pose. Repère du boxeur : devant lui, x est positif.
func _gesture(p: Dictionary) -> Dictionary:
	var t: float = _view.since("jab")
	if t >= 0.0 and t < 1.8:
		var w: float = pow(maxf(0.0, sin(fmod(t / 0.6, 1.0) * PI)), 0.7)
		p = Figure.blend(Figure.GUARD, Figure.pose("jab" if int(t / 0.6) % 2 == 0 else "cross"), w)
	t = _view.since("carry")
	if t >= 0.0 and t < 2.6:
		# Un frigo invisible, mais lourd.
		var w: float = smoothstep(0.0, 0.4, t) - smoothstep(2.1, 2.6, t)
		p = Figure.blend(p, pose({"hip": Vector2(-6, 16 + sin(t * 9) * 3), "lean": -0.12, "gf": Vector2(92, -176), "gb": Vector2(84, -226)}), w)
	t = _view.since("guard")
	if t >= 0.0 and t < 1.6:
		p = Figure.blend(p, Figure.pose("block"), smoothstep(0.0, 0.3, t) - smoothstep(1.2, 1.6, t))
	t = _view.since("show")
	if t >= 0.0 and _view.since("throw") < 0.0:
		p.gf = Vector2(70, -236)
	t = _view.since("place")
	if t >= 0.0 and t < 1.4:
		p = Figure.blend(p, pose({"lean": 0.36, "gf": Vector2(118, -138), "gb": Vector2(96, -146)}), smoothstep(0.0, 0.5, t) - smoothstep(0.9, 1.4, t))
	for id: String in ["throw", "give"]:
		t = _view.since(id)
		if t >= 0.0 and t < 1.1:
			p = Figure.blend(p, Figure.pose("cross"), smoothstep(0.05, 0.3, t) - smoothstep(0.6, 1.1, t))
	return p


## La balle en caoutchouc : au creux de la main, ou entre la main et le plancher.
func _ball(hand: Vector2, ball: float, high: float) -> void:
	var at: Vector2 = hand + Vector2(-12, 4)
	var flat: float = 0.0
	if ball >= 0.0:
		var foot: float = g + 4
		at = Vector2(hand.x - 4, lerpf(foot, hand.y + 20, high))
		flat = maxf(0.0, 1.0 - high * 8.0) * 0.3
		shadow(Vector2(at.x, foot + 14), 9 + 9 * (1.0 - high))
	form(Press.ellipse(at, 18 * (1.0 + flat), 18 * (1.0 - flat)), colors.main, 0.4)


## La ceinture de brocante : du carton doré, et le prix encore dessus.
func _flea_belt(at: Vector2, s: float) -> void:
	var f: Transform2D = Transform2D(0.06, Vector2.ONE * s, 0.0, at)
	form(f * Press.box(-34, -8, 68, 17), colors.second, 0.4)
	form(f * Press.ellipse(Vector2(-4, 1), 20, 17), colors.paper, 0.5)
	fg.draw_set_transform_matrix(f)
	words(fg, Vector2(-4, 1), Lang.t("N° 1"), 15, colors.ink)
	fg.draw_set_transform_matrix(Transform2D.IDENTITY)
	var tag: Transform2D = f * Transform2D(0.25 + sin(clock * 2.2) * 0.12, Vector2(26, 8))
	line([tag * Vector2.ZERO, tag * Vector2(0, 14)], colors.ink, 2.5)
	form(tag * Press.box(-15, 14, 30, 22), colors.paper, 0.3)
	fg.draw_set_transform_matrix(tag)
	words(fg, Vector2(0, 25), Lang.t("3 sous"), 11, colors.main)
	fg.draw_set_transform_matrix(Transform2D.IDENTITY)


## Le trousseau : dans la main de l'ancien, sur le comptoir, en vol, puis chez le nouveau.
func _keys(coach: Dictionary) -> void:
	var intro: bool = _view.scene == "intro"
	var t: float = _view.since("throw" if intro else "give") - 0.3
	var on_counter: Vector2 = Vector2(size.x * MIDDLE + 84, _counter_top() - 18)
	var from: Vector2 = coach.hand_f
	if _view.scene == "none" and _view.since("place") > 0.7:
		from = on_counter
	if t < 0.0:
		if not intro or _view.since("show") >= 0.0:
			_bunch(from, sin(clock * 3.0) * 0.12)
		return
	var face: Vector2 = Vector2(size.x * HERO_X, g + 20) + Vector2(24, -292) * SCALE
	var goal: Vector2 = face if intro else _hand
	if t < FLIGHT:
		var k: float = t / FLIGHT
		_bunch(from.lerp(goal, k) + Vector2(0, -sin(k * PI) * 46), k * 12.0)
	elif intro:
		# Après le nez, le plancher.
		var fall: float = minf(1.0, (t - FLIGHT) / 0.55)
		_bunch(goal.lerp(Vector2(face.x + 84, g + 2), fall) + Vector2(0, -sin(fall * PI) * 50 * (1.0 - fall)), fall * 7.0)
	else:
		_bunch(_hand, sin(clock * 3.0) * 0.12)


func _bunch(at: Vector2, turn: float) -> void:
	for i in 3:
		var f: Transform2D = Transform2D(turn + (i - 1) * 0.55, at)
		var color: Color = [colors.second, colors.paper, colors.second][i]
		form(f * PackedVector2Array([Vector2(-4, 24), Vector2(4, 24), Vector2(4, 58), Vector2(14, 58), Vector2(14, 51), Vector2(4, 51), Vector2(4, 45), Vector2(11, 45), Vector2(11, 39), Vector2(4, 39)]), color, 0.3)
		form(f * Press.ellipse(Vector2(0, 20), 10, 10), color, 0.3)
	fg.draw_arc(at, 13, 0, TAU, 30, colors.ink, 8, true)
	fg.draw_arc(at, 13, 0, TAU, 30, colors.paper, 3, true)
