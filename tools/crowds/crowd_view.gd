class_name CrowdView
extends FightView
## Base des essais de public : places, calques et flashs. Chaque style remplit `people`.

const FLASH_TIME: float = 0.26

## Spectateurs présents : at, g, s (graine), side, layer.
var people: Array[Dictionary] = []
var layers: Array[Control] = []
var flashes: Array[Dictionary] = []
var _flash_layer: Control
var _next_flash: float = -9.0
var _burst: float = 0.0


func _init() -> void:
	super()
	_flash_layer = _layer(_draw_flashes)
	move_child(_flash_layer, _ring.get_index())


## Calque de public, imprimé une fois puis seulement déplacé.
func crowd_layer(action: Callable) -> Control:
	var c: Control = _layer(action)
	move_child(c, _flash_layer.get_index())
	layers.append(c)
	return c


## Remplissage de 0 à 1 : nul pour deux inconnus, où seuls restent les deux fidèles.
func fill() -> float:
	return clampf((attendance() - 0.12) / 0.8, 0.0, 1.0)


func side_of(x: float, s: int) -> int:
	return 0 if x / size.x * 0.6 + Press.noise(s + 9) * 0.4 < (fame[0] + 4.0) / (fame[0] + fame[1] + 8.0) else 1


func _process(delta: float) -> void:
	super(delta)
	_burst = maxf(0.0, _burst - delta * speed * 1.4)
	flashes = flashes.filter(func(f: Dictionary) -> bool: return clock - f.at < FLASH_TIME)
	if fill() > 0.2 and clock > _next_flash and not people.is_empty():
		_next_flash = clock + randf_range(0.6, 1.4) / (1.0 + 11.0 * fill() + 20.0 * _burst)
		var spot: Vector2 = flash_spot()
		flashes.append({"at": clock, "spot": spot, "r": randf_range(18, 36) * flash_size(spot), "turn": randf_range(-0.3, 0.3)})
	_flash_layer.queue_redraw()
	move_crowd()


func _play(e: Dictionary) -> void:
	super(e)
	if e.type == "down" or (e.type == "punch" and e.hit and e.damage > 5.0):
		_burst = fill()


func flash_spot() -> Vector2:
	return people[randi() % people.size()].at + Vector2(14, -4)


func flash_size(_spot: Vector2) -> float:
	return 1.0


func move_crowd() -> void:
	for i in layers.size():
		layers[i].position.y = sin(clock * (4.0 + _fervor * 5.0) + i * 1.9) * (0.6 + 2.0 * fill() + 7.0 * _fervor)


func _draw_flashes() -> void:
	for f: Dictionary in flashes:
		CrowdPeople.flash(_flash_layer, f.spot, f.r, 1.0 - (clock - f.at) / FLASH_TIME, f.turn, colors)


# Les bulles partent des vrais spectateurs.
func _draw_row(_row: int) -> void:
	pass


func _seats() -> int:
	return people.size()


func _seat(_row: int, i: int) -> Vector2:
	return people[i].at + Vector2(0, 36.0 - people[i].g * 1.9)


func _fan(row: int, i: int) -> int:
	return people[i].side if row == 0 and people[i].at.y > 200.0 else -1
