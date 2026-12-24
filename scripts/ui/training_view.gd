class_name TrainingView
extends Control
## Affiche d'entraînement : décor, matériel et animation selon la stat et le palier.
## Le décor fixe n'est imprimé qu'une fois ; seul le calque des acteurs est animé.
## Les dessins sont dans scripts/ui/training/, une classe par stat.

const SCALE: float = 1.18
## Cadence de l'animation : quelques images par seconde, comme une affiche qui bouge.
const FRAME: float = 1.0 / 30.0

var colors: Poster
var look: Dictionary = {}
var stat: String = "force"
## Palier de 1 à 6 ; au travail, grade à partir de 0.
var tier: int = 1
## 1 en pleine forme, moins en récupération.
var tempo: float = 1.0
var clock: float = 0.0
## Hauteur réservée en bas à la légende.
var margin: float = 70.0
## Apparence de l'entraîneur, vide pour s'en passer, et la voix qu'il prend dans data/coach.json.
var coach: Dictionary = {}
var voice: String = "rocco"
## La lignée au mur : apparence des anciens, et ceintures gagnées par portée.
var kin: Array = []
var belts: Dictionary = {}
## Marques du dernier combat, montrées dans la salle.
var wounds: Dictionary = {}
var corner: CornerScene

var _actors: Control
var _corner: Control
var _talk: Control
var _scenes: Dictionary = {}
var _shown: String = ""
var _since: float = 0.0
var _odd: bool = false
var _late: bool = false


func _init() -> void:
	clip_contents = true
	material = Press.material()
	_corner = _layer(func() -> void: corner.actors(tier))
	_actors = _layer(func() -> void: _scenes[stat].actors(tier))
	_talk = _layer(func() -> void: corner.talk(_talk))
	corner = CornerScene.new(self, _corner)
	_scenes = {"force": ForceScene.new(self, _actors), "vitesse": SpeedScene.new(self, _actors),
		"endurance": EnduranceScene.new(self, _actors), "defense": DefenseScene.new(self, _actors),
		"technique": TechniqueScene.new(self, _actors), "encaissement": ChinScene.new(self, _actors),
		"travail": WorkScene.new(self, _actors), "salle": GymScene.new(self, _actors)}


func _layer(paint: Callable) -> Control:
	var layer: Control = Control.new()
	layer.use_parent_material = true
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layer.draw.connect(paint)
	add_child(layer)
	return layer


## Un geste du joueur, n'importe où, réveille l'entraîneur.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventKey or event is InputEventScreenTouch:
		corner.wake()


func _process(delta: float) -> void:
	var before: float = clock
	clock += delta * tempo
	if stat != "salle":
		Sound.training(stat, Sound.training_id(stat, tier), before, clock)
	if not coach.is_empty():
		corner.tick(delta)
	if _late:
		_late = false
		_corner.queue_redraw()
		_talk.queue_redraw()
	_since += delta
	var now: String = "%s%d" % [stat, tier]
	if now != _shown:
		_shown = now
		queue_redraw()
		# Il passe devant un décor qui défile, derrière le reste.
		move_child(_corner, 1 if corner.is_over() else 0)
		_since = FRAME
	if _since >= FRAME:
		_since = fmod(_since, FRAME)
		_actors.queue_redraw()
		# Le coin bouge moins vite que le boxeur : une image sur deux suffit, sauf en route.
		# Il se dessine juste après lui, pour ne pas charger la même image.
		_odd = not _odd
		if corner.is_over():
			_corner.queue_redraw()
			_talk.queue_redraw()
		elif _odd:
			_late = true


func _draw() -> void:
	_scenes[stat].backdrop(tier)
