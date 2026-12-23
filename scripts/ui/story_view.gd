class_name StoryView
extends TrainingView
## La salle le soir, où se jouent les dialogues d'arrivée. Mêmes outils de dessin que les
## entraînements, mais des gestes déclenchés par les répliques au lieu d'une boucle.

## Scène de data/story.json : intro, none, nation, continent ou world.
var scene: String = "intro"
var coach: Dictionary = {}
## Qui parle : « coach », « hero » ou vide pour le narrateur.
var speaker: String = ""
## Instant où la réplique a commencé, et son geste.
var spoke: float = 0.0
var gesture: String = ""

## Geste -> instant où il a commencé.
var _acts: Dictionary = {}
var _story: StoryScene


func _init() -> void:
	super()
	_story = StoryScene.new(self, _actors)
	stat = "histoire"
	_scenes = {stat: _story}
	margin = 112.0


func _process(delta: float) -> void:
	var before: float = clock
	clock += delta
	_story.sounds(before)
	_since += delta
	if _since >= FRAME:
		_since = fmod(_since, FRAME)
		_actors.queue_redraw()


func say(line: Dictionary) -> void:
	speaker = line.who
	gesture = line.get("act", "")
	spoke = clock
	if gesture != "":
		_acts[gesture] = clock + _story.delay(gesture)


## Secondes depuis le début du geste, négatif s'il n'a pas eu lieu.
func since(name_: String, now: float = clock) -> float:
	return maxf(now - _acts[name_], -1.0) if _acts.has(name_) else -1.0


## Où pointe la bulle de celui qui parle.
func mouth(who: String) -> Vector2:
	return _story.mouth(who)
