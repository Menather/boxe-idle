class_name SavePanel
extends Modal
## Changer d'appareil : la partie en un code à copier, ou un code à coller à la place de la partie.

## Pourquoi un code est refusé, dans l'ordre de SaveCode.
const REFUSALS: Array[String] = ["", "Ce texte n'est pas un code du jeu. Copie-le en entier, de ROUND à KO.",
	"Il manque un morceau du code. Recopie-le en entier, de ROUND à KO.",
	"Ce code vient d'une version plus récente du jeu. Mets celui-ci à jour, puis recommence."]

var _column: VBoxContainer
var _said: Label


func _fill(column: VBoxContainer) -> void:
	_column = column
	_show_choice()


func _clear() -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	_column.add_child(Poster.title(Lang.t("Changer d'appareil"), Phone.pick(50, 34), colors.main))


func _show_choice(said: String = "") -> void:
	_clear()
	if SaveGame.exists():
		_column.add_child(Poster.text(Lang.t("Toute ta carrière tient dans un code : copie-le ici, colle-le dans le jeu sur ton téléphone ou ton ordinateur. Garde-le aussi en lieu sûr, c'est ta copie de secours."), 17, true))
		_column.add_child(_button(Lang.t("Copier mon code"), _give, true))
		_column.add_child(Poster.text(Lang.t("Ta partie reste ici aussi. Ensuite, chaque appareil vit sa vie : joue sur un seul à la fois."), 16, true))
	else:
		_column.add_child(Poster.text(Lang.t("Sur l'appareil où tu as déjà joué : Réglages, puis Changer d'appareil. Copie le code et colle-le ici."), 17, true))
	_column.add_child(_button(Lang.t("Coller un code"), _take, not SaveGame.exists()))
	_said = Poster.title(said, 20, colors.main)
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.visible = said != ""
	_column.add_child(_said)
	_column.add_child(_button(Lang.t("Fermer"), queue_free))


func _button(words: String, action: Callable, primary: bool = false) -> Button:
	var b: Button = Poster.button(words, action, primary)
	b.custom_minimum_size.y = 52
	return b


func _say(words: String) -> void:
	_said.text = words
	_said.visible = true


func _give() -> void:
	# L'instant présent, pas la dernière sauvegarde automatique.
	get_tree().call_group("main", "save")
	var code: String = SaveGame.to_code()
	if code == "":
		_say(Lang.t("Cette partie est trop ancienne pour être emportée."))
	elif PageSheet.is_there():
		PageSheet.give(code)
	else:
		DisplayServer.clipboard_set(code)
		_say(Lang.t("Copié ! Colle-le dans le jeu, sur l'autre appareil."))


func _take() -> void:
	if PageSheet.is_there():
		PageSheet.take(get_tree().get_first_node_in_group("main"))
	else:
		receive(DisplayServer.clipboard_get())


## Un code vient d'être collé. Rien n'est remplacé avant l'accord du joueur.
func receive(code: String) -> void:
	var found: Dictionary = SaveGame.from_code(code)
	if not found.has("career"):
		_show_choice(Lang.t(REFUSALS[found.error if found.error > 0 else SaveCode.TOO_RECENT]))
		return
	_clear()
	# Téléphone couché : côte à côte, pour que le bouton reste à l'écran.
	var pair: BoxContainer = BoxContainer.new()
	pair.vertical = Phone.pick(true, true, false)
	pair.add_theme_constant_override("separation", 10)
	_column.add_child(pair)
	pair.add_child(_card(Lang.t("Dans ce code"), found.career))
	var here: Dictionary = SaveGame.read()
	if not here.is_empty():
		pair.add_child(_card(Lang.t("Ici, à remplacer"), here.career))
	_column.add_child(_button(Lang.t("Reprendre la partie du code") if here.is_empty() else Lang.t("Remplacer par la partie du code"),
		func() -> void: get_tree().call_group("main", "adopt", found), true))
	_column.add_child(_button(Lang.t("Annuler"), _show_choice))


## De quoi reconnaître une carrière d'un coup d'œil.
func _card(title: String, career: Career) -> Control:
	var block: VBoxContainer = VBoxContainer.new()
	block.size_flags_horizontal = SIZE_EXPAND_FILL
	block.add_child(Poster.title(title, 24))
	var panel: PanelContainer = PanelContainer.new()
	block.add_child(panel)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var face: Portrait = Portrait.create(colors, career.look)
	face.custom_minimum_size = Vector2(76, 96)
	row.add_child(face)
	var words: VBoxContainer = VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 1)
	row.add_child(words)
	var name_: Label = Poster.title(career.player.full_name(), 26)
	name_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(name_)
	words.add_child(Poster.text(Lang.t("%d ans. %s. %s.") % [int(career.age()), career.player.record(), career.cash(career.money)], 16, true))
	var place: String = Lang.t("N° %d mondial") % career.world.rank_world(career.player)
	if career.player.belt >= 0:
		place = career.world.belts[career.player.belt].name
	if career.prestige() > 0:
		place += Lang.t(", %s de la lignée") % Lang.ordinal(career.prestige() + 1)
	words.add_child(Poster.text(place + ".", 16, true))
	return block
