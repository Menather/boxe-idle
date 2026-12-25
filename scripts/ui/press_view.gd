class_name PressView
extends TrainingView
## La salle de presse, avec les outils de dessin des entraînements. PressConference tient l'horloge.

## Apparences en costume, le héros d'abord, et leurs pays.
var suits: Array[Dictionary] = [{}, {}]
var countries: Array[String] = ["", ""]
## Portée de la ceinture sur la table, vide pour un simple rival.
var belt: String = ""
## Popularité du plus connu, de 0 à 1 : elle fait venir les journalistes.
var fame: float = 0.0
## Qui répond en ce moment : « hero », « foe » ou vide.
var speaker: String = ""

var _room: PressScene


func _init() -> void:
	super()
	_room = PressScene.new(self, _actors)
	stat = "presse"
	_scenes = {stat: _room}


## Le costume du héros est noir, celui d'en face clair : on les distingue de loin.
func dress(looks: Array[Dictionary]) -> void:
	for i in 2:
		suits[i] = looks[i].duplicate()
		suits[i].outfit = [{"top": "ink", "legs": "ink", "jacket": "paper"}, {"top": "paper", "legs": "paper", "jacket": "ink"}][i]


func _process(delta: float) -> void:
	_room.shoot(delta)
	_since += delta
	if _since >= FRAME:
		_since = fmod(_since, FRAME)
		_actors.queue_redraw()


func mouth(who: String) -> Vector2:
	return _room.mouth(who)


## Le journaliste qui pose la question.
func asker() -> Vector2:
	return _room.asker()
