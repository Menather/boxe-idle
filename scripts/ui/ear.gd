class_name Ear
extends RefCounted
## Écoute la carrière et sonorise ce qui change, sans que les écrans aient à y penser.

var _career: Career
var _gear: int = 0
var _tiers: int = 0
var _fame: int = 0
var _recovering: bool = false


## À appeler à chaque image passée au camp.
func follow(career: Career) -> void:
	if career != _career:
		_career = career
		career.shift_ended.connect(_on_shift_ended)
		career.title_expired.connect(func(_of: String) -> void: Sound.play("defaite"))
		_remember()
		return
	var gear: int = _total_gear()
	var tiers: int = _total_tiers()
	if tiers > _tiers:
		Sound.play("achat")
		Sound.play("promotion")
	elif gear > _gear:
		Sound.play("achat")
	if career.popularity_level() > _fame:
		Sound.play("promotion")
	if _recovering and career.recovery <= 0.0:
		Sound.play("pret")
	_remember()


func _remember() -> void:
	_gear = _total_gear()
	_tiers = _total_tiers()
	_fame = _career.popularity_level()
	_recovering = _career.recovery > 0.0


func _total_gear() -> int:
	var total: int = 0
	for level: int in _career.gear:
		total += level
	return total


func _total_tiers() -> int:
	var total: int = 0
	for stat in Boxer.STAT_COUNT:
		total += _career.tier(stat)
	return total


func _on_shift_ended(_pay: float, promoted: bool) -> void:
	Sound.play("paie")
	if promoted:
		Sound.play("promotion")


## Musique qui va avec l'écran affiché.
static func mood_of(screen: Control) -> String:
	if screen is TitleScreen:
		return "titre"
	if screen is CreateScreen:
		return "titre" if screen.prestige == 0 else "adieux"
	if screen is FightScreen:
		return screen.mood()
	if screen is CampScreen:
		var career: Career = screen.career
		if career.shift > 0.0:
			return "travail"
		return "camp_%d" % ((career.tier(career.training) - 1) / int(Sound.data.tiers_per_mood) + 1)
	return "adieux" if screen is RetireScreen or screen is StoryScreen else ""
