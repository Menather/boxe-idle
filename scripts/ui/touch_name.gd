class_name TouchName
extends Node
## Saisie du nom au doigt, sur le web : dit à la page où est le champ, et reçoit ce qui est tapé.
## Le champ de la page (`nameField`, web/shell.template.html) ouvre le clavier du téléphone.

var _field: LineEdit
var _dice: Button
var _page: JavaScriptObject
## Gardé ici : la page n'en tient qu'une référence, il disparaîtrait sinon.
var _callback: JavaScriptObject
var _placed: Rect2 = Rect2(-1, -1, 0, 0)
var _shown: String = ""


## Une page d'avant la 1.1.1, restée dans le cache du navigateur, n'a pas ce champ.
static func is_needed() -> bool:
	return OS.has_feature("web") and JavaScriptBridge.get_interface("nameField") != null


## dice : le bouton qui tire un nom au hasard, le même que celui de l'écran.
static func create(field: LineEdit, dice: Button) -> TouchName:
	var node: TouchName = TouchName.new()
	node._field = field
	node._dice = dice
	return node


func _ready() -> void:
	_page = JavaScriptBridge.get_interface("nameField")
	_callback = JavaScriptBridge.create_callback(_on_page)
	_page.open(_callback, _field.placeholder_text, _dice.text, Lang.t("Valider"))
	# Touché au doigt, le champ du jeu ne s'ouvre pas : Godot reprendrait le clavier à la page.
	_field.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
			_field.accept_event()
			_field.release_focus())


func _exit_tree() -> void:
	_page.close()


func _process(_delta: float) -> void:
	var area: Rect2 = _area()
	if area != _placed:
		_placed = area
		_page.place(area.position.x, area.position.y, area.size.x, area.size.y)
	if _field.text != _shown:
		_show()


func _show() -> void:
	_shown = _field.text
	_page.show(_shown, get_parent().typed_name() != "")


## Le champ, en parts de l'écran. Vide s'il est caché par une liste ou un panneau.
func _area() -> Rect2:
	var view: Viewport = get_viewport()
	if not _field.is_visible_in_tree() or get_parent().is_waiting() or not view.get_embedded_subwindows().is_empty() \
			or get_tree().get_nodes_in_group("modal").size() > 0:
		return Rect2()
	var whole: Vector2 = view.get_visible_rect().size
	var area: Rect2 = _field.get_global_rect()
	# Seulement ce qui dépasse de la liste qui défile.
	var parent: Control = _field.get_parent_control()
	while parent != null:
		if parent is ScrollContainer:
			area = area.intersection(parent.get_global_rect())
		parent = parent.get_parent_control()
	return Rect2(area.position / whole, area.size / whole)


func _on_page(args: Array) -> void:
	if args[0] == "dice":
		_dice.pressed.emit()
	else:
		_field.text = str(args[1]).left(_field.max_length)
		_field.text_changed.emit(_field.text)
	_show()
