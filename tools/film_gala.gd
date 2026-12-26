extends SceneTree
## Filme le GIF du gala contre l'ours (640 × 360, page itch.io et Reddit). Lancé par tools/make_gifs.sh :
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --fixed-fps 15 --write-movie dossier/f.png --script res://tools/film_gala.gd -- [adversaire] --lang=en
## Un vrai combat du jeu, monté en trois plans. Seul le cadre change : on zoome sur l'écran, trame et grain compris.
## Affiche « FILM premier dernier » : les images du film à garder.

const FOE: String = "ours"
## Cadre de chaque plan : son coin haut gauche et sa largeur, dans l'écran de 1280 × 720.
## Le ring laisse à droite la place des « POW ! » du boxeur.
const RING: Rect2 = Rect2(236, 134, 924, 520)
## Plus large : les bras levés du vainqueur et le verdict tiennent dedans.
const KNOCKOUT: Rect2 = Rect2(196, 99, 984, 553)
const COACH: Rect2 = Rect2(0, 172, 752, 423)
## Durée de chaque plan, en secondes.
const EXCHANGE: float = 2.0
const TALK: float = 2.2
## Le coup décisif : ce qu'on voit avant, la chute et le début du compte, puis le verdict.
const BEFORE: float = 0.6
const FALL: float = 1.3
const VERDICT: float = 1.2
const LINE: int = 2
## La foule garde sa place pendant ce nombre d'images.
const HOLD: int = 5
## Premier combat essayé : celui du film, trouvé d'avance pour ne pas chercher à chaque fois.
const SEED: int = 11732

var main: Control
var ink: Shader = Press.TRAME
var trame: String = ink.code


func _initialize() -> void:
	SaveGame.path = "user://film_gala.save"
	WordPanel.path = "user://film_gala_mot.txt"
	WhatsNew.path = "user://film_gala_nouveautes.txt"
	Data.workshop = false
	Data.names.guests = []
	_run()


func _run() -> void:
	await process_frame
	seed(5)
	var world: World = World.new()
	world.setup(3)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var career: Career = Career.start(world, {"first_name": "Gaspard", "last_name": "Poulain", "country": 0, "style": 0,
		"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}}, 0.0, [])
	career.arrival = false
	career.auto.told = 9
	career.player.stats.fill(40.0)
	career.player.reputation = 96.0
	main.career = career
	var id: String = Lang.args()[0] if Lang.args().size() > 0 else FOE
	var offer: Dictionary = Specials.offer(career, Specials.find(id))
	offer.boxer.reputation = 70.0
	var cut: Dictionary = _pick_fight(career, offer)
	main.show_camp()
	main.start_fight(offer)
	var fight: FightScreen = main.screen
	if fight._versus != null:
		fight._skip()
		await process_frame
	fight._controls.hide()
	fight._orders.modulate.a = 0.0
	var view: FightView = fight._view
	view.set_process(false)
	# Premier plan, en plein échange.
	_run_to(view, cut.exchange)
	view._flashes.clear()
	view._bubbles.clear()
	view.corners._men[0].said = -99.0
	_frame(RING)
	var first: int = Engine.get_process_frames()
	await _film(view, EXCHANGE)
	# Rocco crie la consigne.
	_run_to(view, cut.end - BEFORE - TALK - 0.4)
	view.corners._speak(0, RingCorners.data.corner.knockout[LINE], true)
	view._process(0.15)
	_frame(COACH)
	await _film(view, TALK, true)
	# Le coup décisif.
	_run_to(view, cut.end - BEFORE)
	view.corners._men[0].said = -99.0
	view._bubbles.clear()
	_frame(KNOCKOUT)
	await _film(view, BEFORE + FALL)
	_run_to(view, view.result.duration + 0.62)
	await _film(view, VERDICT)
	print("FILM %d %d" % [first, Engine.get_process_frames() - 1])
	for path: String in [SaveGame.path, WordPanel.path, WhatsNew.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	quit()


## Cherche un combat gagné par K.-O. sur un beau coup à la tête, avec un échange nourri avant.
func _pick_fight(career: Career, offer: Dictionary) -> Dictionary:
	for s: int in range(SEED, SEED + 60000):
		career.world.rng.seed = s
		career.enter(offer)
		var r: FightEngine.Result = career.bout.result
		career.bout = {}
		if r.method != "ko" or r.winner != 0 or r.events.size() < 20:
			continue
		var last: Dictionary = {}
		var end: float = 0.0
		for e: Dictionary in r.events:
			if e.type == "punch" and e.hit and e.who == 0:
				last = e
			if e.type == "down" and e.who == 1 and not e.up:
				end = last.t
		if last.is_empty() or not last.kind in ["uppercut", "hook", "cross"] or end - last.t > 0.2 or last.damage < 5.8:
			continue
		# Rocco doit être lu sans qu'un « POW ! » passe derrière sa bulle.
		if r.events.any(func(e: Dictionary) -> bool: return e.type == "round" and absf(e.t - end + 1.6) < 2.4 or e.type == "punch" and e.damage > 5.0 and e.t > end - BEFORE - TALK - 1.0 and e.t < end - 0.05 and e != last):
			continue
		var from: float = _busy(r, end)
		if from < 0.0:
			continue
		career.world.rng.seed = s
		print("COMBAT graine %d, %s, échange à %.2f, fin à %.2f sur %.2f" % [s, last.kind, from, end, r.duration])
		return {"exchange": from, "end": end}
	push_error("Aucun combat assez beau")
	return {}


## Le début de deux secondes où les deux se touchent fort, juste avant un coup, sans chute ni gong.
func _busy(r: FightEngine.Result, end: float) -> float:
	for i in range(1, r.events.size()):
		var e: Dictionary = r.events[i]
		if e.type != "punch" or e.t - r.events[i - 1].t < 0.55 or e.t > end - 7.0 or e.t < 4.0 or e.t > 26.0:
			continue
		var from: float = e.t - 0.12
		var hits: PackedInt32Array = [0, 0]
		var big: int = 0
		var clean: bool = true
		for o: Dictionary in r.events:
			if o.t > from - 3.0 and o.t < from + EXCHANGE and o.type != "punch":
				clean = false
			if o.type == "punch" and o.hit and o.t > from and o.t < from + EXCHANGE - 0.2:
				hits[o.who] += 1
				big += int(o.damage > 5.0)
				# Le mot d'un gros coup de l'ours sortirait du cadre.
				if o.who == 1 and o.damage > 5.0:
					clean = false
		if clean and hits[0] >= 2 and hits[1] >= 1 and big >= 1:
			return from
	return -1.0


func _run_to(view: FightView, at: float) -> void:
	while view.clock < at - 0.05:
		view._process(0.05)
	view._process(maxf(0.001, at - view.clock))


func _film(view: FightView, seconds: float, talk: bool = false) -> void:
	var seats: Array = []
	for i in roundi(seconds * 15.0):
		await process_frame
		# Quatre petits pas, comme à soixante images par seconde : les flashs partent au même rythme.
		for k in 4:
			view._process(1.0 / 60.0)
		# Les bulles du public seraient coupées par le cadre.
		view._bubbles.clear()
		view.corners._men[1].said = -99.0
		if not talk:
			view.corners._men[0].said = -99.0
		# La foule sautille une image sur cinq : sinon elle pèse à elle seule plus que tout le reste.
		if i % HOLD == 0:
			seats = view._crowd.map(func(row: Control) -> float: return row.position.y)
		for row in seats.size():
			view._crowd[row].position.y = roundf(seats[row])


## Zoome sur une partie de l'écran. Les points d'encre et le grain grossissent avec elle.
func _frame(area: Rect2) -> void:
	var zoom: float = 1280.0 / area.size.x
	root.canvas_transform = Transform2D(0.0, Vector2(zoom, zoom), 0.0, -area.position * zoom)
	ink.code = trame.replace("5.5", "%.3f" % (5.5 * zoom))
	main._print.set_shader_parameter("lines", 720.0 / zoom)
	main.set_process(false)
	main._print.set_shader_parameter("picture", Vector4(0, 0, 1, 1))
