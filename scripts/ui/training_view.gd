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

var _actors: Control
var _scenes: Dictionary = {}
var _shown: String = ""
var _since: float = 0.0


func _init() -> void:
	clip_contents = true
	material = Press.material()
	_actors = Control.new()
	_actors.use_parent_material = true
	_actors.mouse_filter = MOUSE_FILTER_IGNORE
	_actors.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_actors.draw.connect(func() -> void: _scenes[stat].actors(tier))
	add_child(_actors)
	_scenes = {"force": ForceScene.new(self, _actors), "vitesse": SpeedScene.new(self, _actors),
		"endurance": EnduranceScene.new(self, _actors), "defense": DefenseScene.new(self, _actors),
		"technique": TechniqueScene.new(self, _actors), "encaissement": ChinScene.new(self, _actors),
		"travail": WorkScene.new(self, _actors)}


func _process(delta: float) -> void:
	var before: float = clock
	clock += delta * tempo
	Sound.training(stat, Sound.training_id(stat, tier), before, clock)
	_since += delta
	var now: String = "%s%d" % [stat, tier]
	if now != _shown:
		_shown = now
		queue_redraw()
		_since = FRAME
	if _since >= FRAME:
		_since = fmod(_since, FRAME)
		_actors.queue_redraw()


func _draw() -> void:
	_scenes[stat].backdrop(tier)
