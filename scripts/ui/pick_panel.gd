class_name PickPanel
extends Modal
## Choix dans une longue liste, un grand bouton par ligne : remplace les menus sur téléphone.

signal picked(index: int)

var title: String = ""
var items: Array[String] = []
var chosen: int = -1


func _fill(column: VBoxContainer) -> void:
	column.add_child(Poster.title(title, 36, colors.main))
	var current: Button
	for i in items.size():
		var b: Button = Poster.button(items[i], func() -> void:
			picked.emit(i)
			queue_free(), i == chosen)
		column.add_child(b)
		if i == chosen:
			current = b
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(current):
		(column.get_parent().get_parent() as ScrollContainer).ensure_control_visible(current)
