class_name AutoPanel
extends Modal
## Réglages des combats auto. Sert aussi à les présenter, puis à annoncer chaque étape.

const NEWS: Dictionary = {
	"fights": "Bien joué, tu sais te battre. Maintenant, ton entraîneur peut signer les combats à ta place : dis-lui à partir de quelles chances de victoire, et lance.",
	"train": "Deux retraites, ça ouvre des portes : l'auto peut maintenant finir ton entraînement avant chaque combat.",
	"buy": "Quatre retraites : le marchand de matériel a ta signature, et Lapoigne ton numéro. L'auto peut faire les courses, et partir travailler quand aucun combat ne te convient."}

var career: Career
## Ce qui vient d'être débloqué, voir AutoMode.news. Vide pour de simples réglages.
var news: String = ""

var _chance: Label
var _count: Label
var _less: Button
var _more: Button
var _climbing: Button
var _patient: Button
var _buying: Button


## Pourquoi un bouton est grisé. what : « Prends ta retraite %d fois pour... ».
static func locked_text(from_prestige: float, what: String) -> String:
	return what % int(from_prestige)


func _fill(column: VBoxContainer) -> void:
	var auto: Dictionary = Data.balance.auto
	column.add_child(Poster.title({"train": Lang.t("Entraînement débloqué !"), "buy": Lang.t("Achats et travail auto !")}.get(news, Lang.t("Combats auto")), Phone.pick(54, 36), colors.main))
	if news != "":
		column.add_child(Poster.text(Lang.t(NEWS[news]), 17, true))

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	var name_: Label = Poster.title(Lang.t("Chances minimales"), Phone.pick(28, 21))
	name_.size_flags_vertical = SIZE_SHRINK_CENTER
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(name_)
	_less = _step_button("-", -1)
	row.add_child(_less)
	_chance = Poster.title("", 40, colors.main)
	_chance.custom_minimum_size.x = Phone.pick(110, 84)
	_chance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_chance)
	_more = _step_button("+", 1)
	row.add_child(_more)
	_count = Poster.text("", 16, true)
	column.add_child(_count)

	# Au premier contact, l'essentiel seulement : les options grisées attendent la roue crantée.
	var options: VBoxContainer = VBoxContainer.new()
	options.add_theme_constant_override("separation", Phone.pick(10, 14))
	options.visible = news != "fights"
	column.add_child(options)
	if news == "fights":
		column.add_child(Poster.text(Lang.t("Mets-le en pause quand tu veux finir ton entraînement : tu monteras plus haut. La roue crantée rouvre ces réglages."), 16, true))
	_climbing = Poster.button("", Callable())
	_climbing.toggle_mode = true
	_climbing.button_pressed = career.auto.climbing
	_climbing.toggled.connect(func(on: bool) -> void:
		career.auto.climbing = on
		_refresh())
	options.add_child(_climbing)
	options.add_child(Poster.text(Lang.t("Une nouvelle ceinture passe toujours devant. La tienne est défendue juste avant d'être perdue."), 16, true))
	_patient = Poster.button("", Callable())
	_patient.toggle_mode = true
	_patient.button_pressed = career.auto.patient
	_patient.disabled = not AutoMode.patience_unlocked(career)
	_patient.tooltip_text = locked_text(auto.train_from_prestige, Lang.t("Prends ta retraite %d fois pour débloquer l'entraînement d'abord")) if _patient.disabled else ""
	_patient.toggled.connect(func(on: bool) -> void:
		career.auto.patient = on
		_refresh())
	options.add_child(_patient)
	options.add_child(Poster.text(_patient.tooltip_text + ". " + Lang.t("D'ici là, mets l'auto en pause pour finir ton entraînement : tu monteras plus haut.") if _patient.disabled
		else Lang.t("Oui : il attend que toutes tes stats soient au plafond. Plus lent, mais tu montes bien plus haut."), 16, true))
	_buying = Poster.button("", Callable())
	_buying.toggle_mode = true
	_buying.button_pressed = career.auto.buying
	_buying.disabled = not AutoMode.buying_unlocked(career)
	_buying.tooltip_text = locked_text(auto.buy_from_prestige, Lang.t("Prends ta retraite %d fois pour débloquer l'achat et le travail automatiques")) if _buying.disabled else ""
	_buying.toggled.connect(func(on: bool) -> void:
		career.auto.buying = on
		_refresh())
	options.add_child(_buying)
	options.add_child(Poster.text(_buying.tooltip_text + "." if _buying.disabled
		else Lang.t("Tant que l'auto tourne, il achète le matériel le moins cher dès que tu peux le payer, et part travailler quand aucun combat ne passe la barre."), 16, true))
	if news == "":
		column.add_child(Poster.text(Lang.t("Entre deux combats : %d secondes au moins, et le temps de récupérer. L'auto ne combat que si le jeu est ouvert.") % int(auto.pause_seconds), 15, true))

	var foot: BoxContainer = BoxContainer.new()
	foot.vertical = Phone.tall
	foot.add_theme_constant_override("separation", 10)
	column.add_child(foot)
	foot.add_child(_foot_button(Lang.t("Fermer") if news == "" else Lang.t("Plus tard"), queue_free, false))
	if career.auto.on:
		foot.add_child(_foot_button(Lang.t("Mettre en pause"), _close_with.bind(career.auto.pause), true))
	else:
		foot.add_child(_foot_button(Lang.t("Lancer les combats auto"), _close_with.bind(career.auto.launch), true))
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
	_chance.text = Lang.percent(auto.chance)
	_less.disabled = auto.chance <= int(Data.balance.auto.chance.min)
	_more.disabled = auto.chance >= int(Data.balance.auto.chance.max)
	_climbing.text = Lang.t("Priorité : le mieux classé") if auto.climbing else Lang.t("Priorité : le meilleur pactole")
	_patient.text = Lang.t("S'entraîner d'abord : oui") if auto.patient and not _patient.disabled else Lang.t("S'entraîner d'abord : non")
	_buying.text = Lang.t("Achat automatique : oui") if auto.buying and not _buying.disabled else Lang.t("Achat automatique : non")
	_count_offers()


func _count_offers() -> void:
	var count: int = career.offers.filter(career.auto.takes).size()
	var total: int = career.offers.size()
	if count == 0:
		_count.text = (Lang.t("Aucune des %d affiches du moment ne passe la barre : l'auto ira travailler.") if career.auto.works(career)
			else Lang.t("Aucune des %d affiches du moment ne passe la barre : l'auto attendra.")) % total
	else:
		_count.text = (Lang.t("%d affiche sur %d passe la barre en ce moment.") if count == 1
			else Lang.t("%d affiches sur %d passent la barre en ce moment.")) % [count, total]
