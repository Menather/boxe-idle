class_name VolumeBar
extends Control
## Réglage de volume : dix barres qui montent, à cliquer ou à glisser. Tout à gauche, silence.

signal changed(value: float)
signal released

const STEPS: int = 10

var colors: Poster
var value: float = 0.5


func _init() -> void:
	custom_minimum_size = Vector2(300, 46)
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_set_from(event.position.x)
		else:
			released.emit()
		accept_event()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_set_from(event.position.x)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_set_value(value + (0.1 if event.is_action_pressed("ui_right") else -0.1))
		released.emit()
		accept_event()


func _set_from(x: float) -> void:
	_set_value(ceilf(x / size.x * STEPS - 0.3) / STEPS)


func _set_value(next: float) -> void:
	next = snappedf(clampf(next, 0.0, 1.0), 0.1)
	if next != value:
		value = next
		queue_redraw()
		changed.emit(value)


func _draw() -> void:
	var wide: float = size.x / STEPS
	for i in STEPS:
		var tall: float = lerpf(14.0, size.y - 6.0, i / float(STEPS - 1))
		var bar: Rect2 = Rect2(i * wide + 3, size.y - 3 - tall, wide - 6, tall)
		draw_rect(bar, colors.main if value >= (i + 0.5) / STEPS else colors.paper)
		draw_rect(bar, colors.ink, false, 3.0)
	if has_focus():
		draw_rect(Rect2(0, size.y - 1, size.x, 2), colors.main)
