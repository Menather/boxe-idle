class_name AutoPanel
extends Modal
## Réglages du mode auto. Sert aussi d'annonce quand un prestige débloque quelque chose.

var career: Career
## Ce qui vient d'être débloqué, voir AutoMode.news. Vide pour de simples réglages.
var news: String = ""

var _chance: Label
var _count: Label
var _less: Button
var _more: Button
var _patient: Button
var _buying: Button


## Pourquoi un bouton est grisé : « Prends ta retraite 2 fois pour... ».
static func locked_text(from_prestige: float, what: String) -> String:
	return "Prends ta retraite %d fois pour débloquer %s" % [int(from_prestige), what]


func _fill(column: VBoxContainer) -> void:
	var auto: Dictionary = Data.balance.auto
	column.add_child(Poster.title({"fights": "Mode auto débloqué !", "buy": "Achats auto débloqués !"}.get(news, "Le mode auto"), 54, colors.main))
	if news == "fights":
		column.add_child(Poster.text("Deux retraites, ça ouvre des portes : ton entraîneur prend le téléphone et signe les combats à ta place.", 17, true))
	elif news == "buy":
		column.add_child(Poster.text("Quatre retraites : le marchand de matériel a maintenant ta signature. L'auto peut faire les courses.", 17, true))

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	var name_: Label = Poster.title("Chances minimales", 28)
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(name_)
	_less = _step_button("-", -1)
	row.add_child(_less)
	_chance = Poster.title("", 40, colors.main)
	_chance.custom_minimum_size.x = 110
	_chance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_chance)
	_more = _step_button("+", 1)
	row.add_child(_more)
	_count = Poster.text("", 16, true)
	column.add_child(_count)

	_patient = Poster.button("", Callable())
	_patient.toggle_mode = true
	_patient.button_pressed = career.auto.patient
	_patient.toggled.connect(func(on: bool) -> void:
		career.auto.patient = on
		_refresh())
	column.add_child(_patient)
	column.add_child(Poster.text("Oui : il attend que toutes tes stats soient au plafond. Plus lent, mais tu montes bien plus haut.", 16, true))
	_buying = Poster.button("", Callable())
	_buying.toggle_mode = true
	_buying.button_pressed = career.auto.buying
	_buying.disabled = not AutoMode.buying_unlocked(career)
	_buying.tooltip_text = locked_text(auto.buy_from_prestige, "l'achat automatique") if _buying.disabled else ""
	_buying.toggled.connect(func(on: bool) -> void:
		career.auto.buying = on
		_refresh())
	column.add_child(_buying)
	column.add_child(Poster.text(_buying.tooltip_text + "." if _buying.disabled
		else "Tant que l'auto tourne, il achète le matériel le moins cher dès que tu peux le payer.", 16, true))
	column.add_child(Poster.text("Entre deux combats : %d secondes au moins, et le temps de récupérer. L'auto ne combat que si le jeu est ouvert." % int(auto.pause_seconds), 15, true))

	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	column.add_child(foot)
	foot.add_child(_foot_button("Fermer" if news == "" else "Plus tard", queue_free, false))
	if career.auto.on:
		foot.add_child(_foot_button("Mettre en pause", _close_with.bind(career.auto.pause), true))
	else:
		foot.add_child(_foot_button("Lancer l'auto", _close_with.bind(career.auto.launch), true))
	_refresh()


func _close_with(action: Callable) -> void:
	action.call()
	queue_free()


func _step_button(sign_: String, steps: int) -> Button:
	var b: Button = Poster.button(sign_, func() -> void:
		career.auto.shift_chance(steps)
		_refresh())
	b.custom_minimum_size = Vector2(56, 48)
	b.add_theme_font_size_override("font_size", 32)
	return b


func _foot_button(words: String, action: Callable, primary: bool) -> Button:
	var b: Button = Poster.button(words, action, primary)
	b.custom_minimum_size.y = 52
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	return b


func _process(_delta: float) -> void:
	# Les chances montent pendant qu'on règle.
	_count_offers()


func _refresh() -> void:
	var auto: AutoMode = career.auto
	_chance.text = "%d %%" % auto.chance
	_less.disabled = auto.chance <= int(Data.balance.auto.chance.min)
	_more.disabled = auto.chance >= int(Data.balance.auto.chance.max)
	_patient.text = "S'entraîner d'abord : %s" % ("oui" if auto.patient else "non")
	_buying.text = "Achat automatique : %s" % ("oui" if auto.buying and not _buying.disabled else "non")
	_count_offers()


func _count_offers() -> void:
	var count: int = career.offers.filter(career.auto.accepts).size()
	var total: int = career.offers.size()
	if count == 0:
		_count.text = "Aucune des %d affiches du moment ne passe la barre : l'auto ira travailler." % total
	else:
		_count.text = "%d affiche%s sur %d passe%s la barre en ce moment. L'auto prend un titre d'abord, sinon la mieux payée." % [
			count, "s" if count > 1 else "", total, "nt" if count > 1 else ""]
