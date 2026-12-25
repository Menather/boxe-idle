class_name PressScene
extends TrainingScene
## La conférence de presse : deux boxeurs en costume derrière une table, la ceinture ou Gisèle
## au milieu, les photographes de dos au premier plan. À la fin, ils se lèvent front contre front.

const FLASH_TIME: float = 0.22
## Du milieu de la table au bassin de chacun, à la fin, en repère du boxeur : les fronts se touchent.
const CLASH: float = 84.0

var _flashes: Array[Dictionary] = []
var _next_flash: float = 0.2
var _times: Dictionary = Data.press.times
var _press: PressView:
	get: return v


func _table() -> float:
	return size.y * 0.63


## Taille des boxeurs, et des journalistes devant eux.
func _scale() -> float:
	return minf(size.y * 0.0026, size.x / 390.0)


## Avancée d'un moment du film, de 0 à 1.
func _step(from: String, to: String) -> float:
	return smoothstep(_times[from], _times[to], clock)


# --- Décor -------------------------------------------------------------------

## Mur de sponsors, ou ce qu'on a trouvé qui y ressemble.
func backdrop(_tier: int) -> void:
	bg.draw_rect(Rect2(Vector2.ZERO, size), colors.main)
	var cell: Vector2 = Vector2(212, 74)
	var names: Array[String] = [Lang.t("Lapoigne"), "ONE ROUND", Lang.t("Chez Gisèle")]
	for row in int(size.y / cell.y) + 1:
		for i in int(size.x / cell.x) + 3:
			var at: Vector2 = Vector2((i - 0.5 - 0.5 * (row % 2)) * cell.x, (row + 0.5) * cell.y)
			if (i + row) % 2 == 0:
				Press.fill(bg, Press.box(at.x - cell.x * 0.5, at.y - cell.y * 0.5, cell.x, cell.y), Press.dots(colors.ink, 0.28))
			words(bg, at, names[(i + row * 2) % 3], 32, colors.ink if (i + row) % 2 else colors.second, 170)


# --- Film --------------------------------------------------------------------

func actors(_tier: int) -> void:
	for i: int in [1, 0]:
		_boxer(i)
	_furniture()
	_pack()
	for f: Dictionary in _flashes:
		var k: float = 1.0 - (clock - f.at) / FLASH_TIME
		Press.fill(fg, Press.ellipse(f.spot, f.r * 1.7, f.r * 1.7), Press.dots(colors.paper, 0.5 * clampf(k, 0.0, 1.0) + 0.12))
		Press.flat(fg, Press.star(f.spot, 4, f.r * (0.8 + 1.3 * k), 0.16, f.turn), colors.paper)
		Press.flat(fg, Press.star(f.spot, 7, f.r * (0.5 + 0.55 * k), 0.45, f.turn + 0.3, 0.5), colors.paper)


func _seat(i: int) -> Vector2:
	var s: float = _scale()
	var x: float = size.x * (0.24 if i == 0 else 0.76)
	return Vector2(x, _table() + 128 * s)


func _boxer(i: int) -> void:
	var s: float = _scale()
	var facing: float = 1.0 if i == 0 else -1.0
	var up: float = _step("rise", "clash")
	var at: Vector2 = _seat(i)
	at.x = lerpf(at.x, size.x * 0.5 - facing * CLASH * s, up)
	at.y -= up * 40 * s
	var talking: bool = _press.speaker == ("hero" if i == 0 else "foe")
	var p: Dictionary = pose({"gf": Vector2(62, -128), "gb": Vector2(30, -124), "lean": 0.05})
	p.hip += Vector2(0, sin(clock * 2.1 + i * 1.7) * 1.4)
	if talking:
		p.gf = Vector2(94 + sin(clock * 6.0) * 12, -192 + cos(clock * 7.5) * 14)
		p.head = Vector2(3 + sin(clock * 11.0) * 2.0, sin(clock * 9.0) * 1.5)
	if up > 0.0:
		# Une fois front contre front, chacun pousse un peu, et personne ne cède.
		var push: float = sin(clock * 17.0) * 2.5 * _step("clash", "blank")
		p = Figure.blend(p, pose({"lean": 0.3, "head": Vector2(4 + push * facing, 2), "gf": Vector2(20, -128), "gb": Vector2(-34, -132)}), up)
	person(at, p, s, facing, _press.suits[i])


## La table, ses micros, les drapeaux, et ce qui trône au milieu.
func _furniture() -> void:
	var s: float = _scale()
	var y: float = _table()
	# Le choc fait trembler la table.
	var hit: float = clock - _times.clash
	if hit > 0.0:
		y += sin(hit * 40.0) * 5.0 * exp(-hit * 5.0)
	form(Press.box(-20, y + 10, size.x + 40, size.y - y), colors.ink, 0.6)
	for i in int(size.x / 46.0) + 1:
		Press.fill(fg, Press.box(i * 46.0, y + 24, 15, size.y - y), Press.dots(colors.main, 0.4))
	form(Press.box(-20, y - 6, size.x + 40, 22), colors.paper, 0.6)
	for i in 2:
		var facing: float = 1.0 if i == 0 else -1.0
		var x: float = _seat(i).x
		_flag(_press.countries[i], Vector2(x, y + 24 + 26 * s), s)
		for k in 3:
			_mic(Vector2(x + facing * (54 + k * 15) * s, y - 6), Vector2(x + facing * (40 + k * 17) * s, y - (52 - k * 9) * s), s)
	var middle: float = size.x * 0.5
	if _press.belt != "":
		var k: float = minf(s, size.x / 640.0)
		form([Vector2(middle - 60 * k, y - 4), Vector2(middle - 44 * k, y - 22 * k), Vector2(middle + 44 * k, y - 22 * k), Vector2(middle + 60 * k, y - 4)], colors.main, 0.5)
		BeltArt.paint(fg, _press.belt, Transform2D(sin(clock * 1.3) * 0.02, Vector2.ONE * 0.84 * k, 0.0, Vector2(middle, y - 62 * k)), colors, 104.0)
		gisele(Vector2(maxf(size.x * 0.1, 34.0), y - 4), 0.42 * s, 2.5, -1.0)
	else:
		gisele(Vector2(middle - 12 * s, y - 4), 0.62 * s, 6.0)


func _mic(foot: Vector2, top: Vector2, s: float) -> void:
	line([foot, top], colors.ink, 6 * s)
	form(Press.ellipse(foot, 12 * s, 4 * s), colors.ink, 0.2)
	form(Press.ellipse(top, 8 * s, 10 * s), colors.second, 0.3)


## Le fanion du pays, à la place du nom : celui-ci est déjà en bas de l'affiche.
func _flag(country: String, at: Vector2, s: float) -> void:
	var k: float = 2.3 * s
	var f: Transform2D = Transform2D(0.0, Vector2(k, k), 0.0, at - FlagArt.SIZE * k * 0.5)
	Press.flat(fg, f * Press.box(-2, -2, FlagArt.SIZE.x + 4, FlagArt.SIZE.y + 4), colors.paper)
	for shape: Array in FlagArt.shapes(country):
		Press.flat(fg, f * shape[0], shape[1])


# --- Les journalistes --------------------------------------------------------

func _count() -> int:
	var crowd: Dictionary = Data.press.crowd
	return mini(int(lerpf(crowd.fewest, crowd.most, _press.fame)), int(size.x / 74.0))


## Où se tient un journaliste. Celui du milieu pose la question, et se dresse pour ça.
func _spot(i: int) -> Vector2:
	var n: int = _count()
	var x: float = size.x * (i + 0.5) / n + (Press.noise(i + 3) - 0.5) * 24.0
	var y: float = size.y - (12 + Press.noise(i + 11) * 26) * _scale() + sin(clock * (1.6 + Press.noise(i)) + i) * 3.0
	if i == n / 2:
		y -= 26.0 * (smoothstep(_times.ask - 0.3, _times.ask, clock) - smoothstep(_times.say, _times.say + 0.4, clock)) * _scale()
	return Vector2(x, y)


func asker() -> Vector2:
	return _spot(_count() / 2) - Vector2(0, 54 * _scale())


func mouth(who: String) -> Vector2:
	var s: float = _scale()
	return _seat(0 if who == "hero" else 1) - Vector2(0, 322 * s) + Vector2(10 if who == "hero" else -10, 0) * s


func _camera(i: int) -> Vector2:
	return _spot(i) + Vector2(44, -62 - 16 * _step("rise", "clash")) * _scale()


## De dos, à l'encre, cernés de jaune pour se détacher de la table.
func _pack() -> void:
	var s: float = _scale()
	for i in _count():
		var at: Vector2 = _spot(i)
		var hat: int = int(Press.noise(i + 21) * 4.0)
		var body: PackedVector2Array = Press.smooth([Vector2(-62, 90), Vector2(-54, 44), Vector2(-20, 24), Vector2(20, 24), Vector2(54, 44), Vector2(62, 90)], 3)
		var head: PackedVector2Array = Press.ellipse(Vector2.ZERO, 27, 32, 0.0, 22)
		var shapes: Array = [[body, colors.ink], [head, [colors.paper, colors.second][i % 2]]]
		# Les cheveux, vus de dos.
		shapes.append([Press.smooth([Vector2(-28, 2), Vector2(-26, -28), Vector2(0, -38), Vector2(26, -28), Vector2(28, 2), Vector2(14, 16), Vector2(-14, 16)], 3), colors.ink])
		if hat == 0:
			shapes.append([Press.smooth([Vector2(-27, -14), Vector2(-24, -44), Vector2(0, -40), Vector2(24, -44), Vector2(27, -14)], 2), colors.main])
			shapes.append([Press.ellipse(Vector2(0, -12), 44, 8, 0.0, 20), colors.main])
		if i == _count() / 2:
			# Le micro tendu de celui qui demande.
			shapes.append([Figure.limb(Vector2(44, 60), Vector2(60, -14), [[0.0, 13, 13], [1.0, 10, 10]], 1.0), colors.ink])
			shapes.append([Press.box(54, -44, 12, 34), colors.main])
			shapes.append([Press.ellipse(Vector2(60, -50), 11, 13, 0.0, 16), colors.paper])
		else:
			var lift: float = -16.0 * _step("rise", "clash")
			shapes.append([Figure.limb(Vector2(46, 60), Vector2(48, -18 + lift), [[0.0, 13, 13], [1.0, 10, 10]], 1.0), colors.ink])
			shapes.append([Press.box(22, -48 + lift, 46, 30), colors.main])
			shapes.append([Press.box(34, -64 + lift, 20, 16), colors.paper])
		for shape: Array in shapes:
			var poly: PackedVector2Array = Transform2D(0.0, Vector2(s, s), 0.0, at) * shape[0]
			Press.outline(fg, poly, colors.second if shape[1] == colors.ink else colors.ink, 7.0 * s)
			Press.flat(fg, poly, shape[1])


## Les flashs crépitent quand un boxeur parle, et surtout au front contre front.
func shoot(_delta: float) -> void:
	_flashes = _flashes.filter(func(f: Dictionary) -> bool: return clock - f.at < FLASH_TIME)
	if clock < _next_flash or size.x < 1.0:
		return
	var rush: float = 1.0 + 6.0 * _step("rise", "clash") + (1.5 if _press.speaker != "" else 0.0)
	_next_flash = clock + randf_range(0.25, 0.7) / (rush * (0.6 + _press.fame))
	var i: int = randi() % _count()
	if i == _count() / 2:
		return
	Sound.play("flash")
	_flashes.append({"at": clock, "spot": _camera(i), "r": randf_range(24, 42), "turn": randf_range(-0.3, 0.3)})
