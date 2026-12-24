class_name AutoPanel
extends Modal
## Réglages des combats auto. Sert aussi à les présenter, puis à annoncer chaque étape.

const NEWS: Dictionary = {
	"fights": "Bien joué, tu sais te battre. Maintenant, ton entraîneur peut signer les combats à ta place : dis-lui à partir de quelles chances de victoire, et lance.",
	"full": "Deux retraites, ça ouvre des portes : l'auto peut finir ton entraînement avant de combattre, et il va travailler quand aucun combat ne te convient.",
	"buy": "Quatre retraites : le marchand de matériel a maintenant ta signature. L'auto peut faire les courses."}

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
	column.add_child(Poster.title({"full": "Auto complet débloqué !", "buy": "Achats auto débloqués !"}.get(news, "Combats auto"), 54, colors.main))
	if news != "":
		column.add_child(Poster.text(NEWS[news], 17, true))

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

	# Au premier contact, l'essentiel seulement : les options grisées attendent la roue crantée.
	var options: VBoxContainer = VBoxContainer.new()
	options.add_theme_constant_override("separation", 16)
	options.visible = news != "fights"
	column.add_child(options)
	if news == "fights":
		column.add_child(Poster.text("Mets-le en pause quand tu veux finir ton entraînement : tu monteras plus haut. La roue crantée rouvre ces réglages.", 16, true))
	_patient = Poster.button("", Callable())
	_patient.toggle_mode = true
	_patient.button_pressed = career.auto.patient
	_patient.disabled = not AutoMode.full_unlocked(career)
	_patient.tooltip_text = locked_text(auto.full_from_prestige, "l'entraînement et le travail auto") if _patient.disabled else ""
	_patient.toggled.connect(func(on: bool) -> void:
		career.auto.patient = on
		_refresh())
	options.add_child(_patient)
	options.add_child(Poster.text(_patient.tooltip_text + ". D'ici là, mets l'auto en pause pour finir ton entraînement : tu monteras plus haut." if _patient.disabled
		else "Oui : il attend que toutes tes stats soient au plafond. Plus lent, mais tu montes bien plus haut.", 16, true))
	_buying = Poster.button("", Callable())
	_buying.toggle_mode = true
	_buying.button_pressed = career.auto.buying
	_buying.disabled = not AutoMode.buying_unlocked(career)
	_buying.tooltip_text = locked_text(auto.buy_from_prestige, "l'achat automatique") if _buying.disabled else ""
	_buying.toggled.connect(func(on: bool) -> void:
		career.auto.buying = on
		_refresh())
	options.add_child(_buying)
	options.add_child(Poster.text(_buying.tooltip_text + "." if _buying.disabled
		else "Tant que l'auto tourne, il achète le matériel le moins cher dès que tu peux le payer.", 16, true))
	column.add_child(Poster.text("Entre deux combats : %d secondes au moins, et le temps de récupérer. L'auto ne combat que si le jeu est ouvert." % int(auto.pause_seconds), 15, true))

	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	column.add_child(foot)
	foot.add_child(_foot_button("Fermer" if news == "" else "Plus tard", queue_free, false))
	if career.auto.on:
		foot.add_child(_foot_button("Mettre en pause", _close_with.bind(career.auto.pause), true))
	else:
		foot.add_child(_foot_button("Lancer les combats auto", _close_with.bind(career.auto.launch), true))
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
	_patient.text = "S'entraîner d'abord : %s" % ("oui" if auto.patient and not _patient.disabled else "non")
	_buying.text = "Achat automatique : %s" % ("oui" if auto.buying and not _buying.disabled else "non")
	_count_offers()


func _count_offers() -> void:
	var count: int = career.offers.filter(career.auto.accepts).size()
	var total: int = career.offers.size()
	if count == 0:
		_count.text = "Aucune des %d affiches du moment ne passe la barre : l'auto %s." % [total, "ira travailler" if AutoMode.full_unlocked(career) else "attendra"]
	else:
		_count.text = "%d affiche%s sur %d passe%s la barre en ce moment. L'auto prend un titre d'abord, sinon la mieux payée." % [
			count, "s" if count > 1 else "", total, "nt" if count > 1 else ""]
