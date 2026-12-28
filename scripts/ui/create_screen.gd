class_name CreateScreen
extends Control
## Création du boxeur. Le monde se simule en arrière-plan pendant ce temps.

signal confirmed(identity: Dictionary)
## Retour à l'accueil : la carrière d'avant n'a pas bougé.
signal cancelled

var colors: Poster
## Boxeurs déjà partis à la retraite dans la lignée.
var prestige: int = 0
## Bonus qu'ils lui ont légué, 0.2 pour +20 %.
var bonus: float = 0.0
## L'ancien boxeur, qui passe dans le coin.
var mentor: String = ""
var notice: String = ""
## Avancement de la préparation du monde, de 0 à 1.
var progress: float = 0.0
## Nom déjà tapé, quand l'écran est refait dans l'autre langue.
var draft: String = ""

var identity: Dictionary = {"first_name": "", "last_name": "", "country": 0, "style": 0,
	"look": {"hair": 1, "face": 0, "shorts": 1, "color": 0, "tone": 0, "tint": 0}}

var _name: LineEdit
var _poster: Portrait
var _poster_name: Label
var _style_text: Label
var _country_text: Label
var _countries: OptionButton
## Pays du continent choisi, dans l'ordre de la liste : index dans Data.countries.
var _listed: Array = []
var _flag: Control
## Vrai quand le joueur a tapé son nom : changer de pays n'y touche plus.
var _own_name: bool = false
var _start: Button
## Bouton du continent, sur téléphone : une vraie liste à toucher remplace les menus.
var _continent_button: Button
var _country_button: Button
var _waiting: bool = false
## Vrai quand une carrière attend encore à l'accueil.
var can_leave: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_poster = Portrait.create(colors, identity.look, true)
	_poster_name = Poster.title("", 54)
	_poster_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_poster_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_poster_name.clip_text = true
	var form: VBoxContainer
	var foot: VBoxContainer
	if Phone.on:
		foot = Phone.split(self, _poster, Phone.pick(0.0, 0.27, 0.34))
		var parts: Array = Phone.list(9)
		foot.add_child(parts[0])
		_poster_name.visible = false
		add_child(_poster_name)
		form = parts[1]
	else:
		_poster.position = Vector2(36, 36)
		_poster.anchor_right = 0.42
		_poster.anchor_bottom = 1.0
		_poster.offset_left = 32
		_poster.offset_top = 32
		_poster.offset_bottom = -132
		add_child(_poster)
		_poster_name.anchor_top = 1.0
		_poster_name.anchor_bottom = 1.0
		_poster_name.anchor_right = 0.42
		_poster_name.offset_left = 32
		_poster_name.offset_top = -122
		_poster_name.offset_bottom = -30
		add_child(_poster_name)
		form = VBoxContainer.new()
		form.anchor_left = 0.47
		form.anchor_right = 0.965
		form.anchor_bottom = 1.0
		form.offset_top = 20
		form.offset_bottom = -20
		form.alignment = BoxContainer.ALIGNMENT_CENTER
		form.add_theme_constant_override("separation", 9)
		add_child(form)
		foot = form
	form.add_child(Poster.title(Lang.t("Qui monte sur le ring ?"), Phone.pick(46, 34)))
	if notice != "":
		form.add_child(Poster.text(notice, 17, true))
	if prestige > 0:
		var lines: Array = Data._load("phrases").heirs
		form.add_child(Poster.title(Lang.t("Prestige %d : %s à chaque stat") % [prestige, Career.bonus_text(bonus)], 26, colors.main))
		# Ce que l'élève peut viser dépend du bonus, pas du nombre d'anciens.
		var step: int = mini(int(bonus / Data.balance.career.heritage.merit.record + 0.01), lines.size())
		form.add_child(Poster.text(Lang.t("%s l'entraîne. Rythme %s : moins d'attente partout. %s") % [mentor, Career.tempo_text(prestige), lines[step - 1] if step > 0 else ""], 17, true))
	_name = LineEdit.new()
	_name.placeholder_text = Lang.t("Nom du boxeur")
	_name.max_length = 24
	_name.text = draft if draft != "" else _random_name()
	_own_name = draft != ""
	_name.text_changed.connect(func(typed: String) -> void:
		_own_name = true
		var tidy: String = Names.tidy(typed)
		if tidy != typed:
			var caret: int = _name.caret_column
			_name.text = tidy
			_name.caret_column = caret
		_refresh())
	var dice: Button = Poster.button(Lang.t("Au hasard"), func() -> void:
		_name.text = _random_name()
		_own_name = false
		_refresh())
	_row(form, Lang.t("Nom"), [_name, dice])
	if TouchName.is_needed():
		add_child(TouchName.create(_name, dice))
	var continents: OptionButton = OptionButton.new()
	for continent: Dictionary in Data.continents:
		continents.add_item(continent.name)
	continents.select(Data.continent_of[identity.country])
	continents.item_selected.connect(func(i: int) -> void:
		_list_countries(i)
		_choose_country(_listed[0]))
	_countries = OptionButton.new()
	_countries.clip_text = true
	_countries.fit_to_longest_item = false
	_countries.get_popup().max_size.y = 420
	_countries.item_selected.connect(func(i: int) -> void: _choose_country(_listed[i]))
	_list_countries(Data.continent_of[identity.country])
	_flag = Control.new()
	_flag.material = Press.material()
	_flag.custom_minimum_size = Vector2(62, 40)
	_flag.draw.connect(func() -> void:
		FlagArt.paint(_flag, Data.countries[identity.country].id, Transform2D(0.0, Vector2.ONE * 1.8, 0.0, Vector2(5, 2)), 0.0, colors))
	if Phone.on:
		_add_country_buttons(form, continents)
	else:
		_row(form, Lang.t("Pays"), [continents, _countries, _flag])
	continents.size_flags_stretch_ratio = 0.62
	_country_text = Poster.text("", 15, true)
	form.add_child(_country_text)
	var styles: HBoxContainer = HBoxContainer.new()
	styles.size_flags_horizontal = SIZE_EXPAND_FILL
	var group: ButtonGroup = ButtonGroup.new()
	for i in Data.styles.size():
		var b: Button = Poster.button(Data.styles[i].name, func() -> void:
			identity.style = i
			_refresh())
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == identity.style
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		styles.add_child(b)
	if Phone.on:
		styles.add_theme_constant_override("separation", 6)
		form.add_child(styles)
	else:
		_row(form, Lang.t("Style"), [styles])
	_style_text = Poster.text("", 15, true)
	_style_text.custom_minimum_size.y = 44
	form.add_child(_style_text)
	if Phone.on:
		form.add_child(Poster.title(Lang.t("Peau"), 24))
		form.add_child(_swatches("tone", "skins")[0])
	else:
		_row(form, Lang.t("Peau"), _swatches("tone", "skins"))
	_cycler(form, Lang.t("Cheveux"), "hair", Poster.looks.hair, _swatches("tint", "tints"))
	_cycler(form, Lang.t("Barbe"), "face", Poster.looks.face)
	_cycler(form, Lang.t("Short"), "shorts", Poster.looks.shorts, _swatches("color", "colors"))
	_start = Poster.button(Lang.t("Monter sur le ring"), _on_start, true)
	_start.custom_minimum_size.y = 62
	if can_leave:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		foot.add_child(row)
		var back: Button = Poster.button(Lang.t("Retour"), func() -> void: cancelled.emit())
		back.custom_minimum_size.x = Phone.pick(120, 92)
		row.add_child(back)
		_start.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(_start)
	else:
		foot.add_child(_start)
	_refresh()


## Sur téléphone : un bouton par choix, qui ouvre une liste en plein écran.
func _add_country_buttons(form: VBoxContainer, continents: OptionButton) -> void:
	for menu: OptionButton in [continents, _countries]:
		menu.visible = false
		add_child(menu)
	_continent_button = Poster.button("", func() -> void: _pick_from(Lang.t("Continent"), continents))
	_country_button = Poster.button("", func() -> void: _pick_from(Lang.t("Pays"), _countries))
	_flag.size_flags_vertical = SIZE_SHRINK_CENTER
	for b: Button in [_continent_button, _country_button]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_row(form, Lang.t("Continent"), [_continent_button])
	_row(form, Lang.t("Pays"), [_country_button, _flag])


func _pick_from(title: String, menu: OptionButton) -> void:
	var panel: PickPanel = PickPanel.new()
	panel.title = title
	panel.chosen = menu.selected
	for i in menu.item_count:
		panel.items.append(menu.get_item_text(i))
	panel.picked.connect(func(i: int) -> void:
		menu.select(i)
		menu.item_selected.emit(i))
	get_tree().call_group("main", "_open", panel)


## Les pays d'un continent, par ordre alphabétique, accents compris.
func _list_countries(continent: int) -> void:
	_listed = range(Data.countries.size()).filter(func(i: int) -> bool: return Data.continent_of[i] == continent)
	_listed.sort_custom(func(a: int, b: int) -> bool: return _sort_key(a) < _sort_key(b))
	_countries.clear()
	for i: int in _listed:
		_countries.add_item(Data.countries[i].name)
	_countries.select(maxi(0, _listed.find(identity.country)))


static func _sort_key(country: int) -> String:
	var key: String = Data.countries[country].name.to_lower()
	for pair: String in ["ée", "èe", "îi", "ïi", "ôo"]:
		key = key.replace(pair[0], pair[1])
	return key


func _choose_country(country: int) -> void:
	identity.country = country
	if not _own_name:
		_name.text = _random_name()
	_flag.queue_redraw()
	_refresh()


func _row(form: VBoxContainer, label: String, controls: Array) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l: Label = Poster.title(label, 24)
	l.custom_minimum_size.x = Phone.pick(110, 104)
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(l)
	for c: Control in controls:
		if c is LineEdit or c is OptionButton:
			c.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(c)
	form.add_child(row)


func _cycler(form: VBoxContainer, label: String, key: String, options: Array, extra: Array = []) -> void:
	var value: Label = Poster.title(options[identity.look[key]], 24)
	value.size_flags_horizontal = SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var move: Callable = func(step: int) -> void:
		identity.look[key] = posmod(identity.look[key] + step, options.size())
		value.text = options[identity.look[key]]
	var before: Button = Poster.button("«", move.bind(-1))
	var after: Button = Poster.button("»", move.bind(1))
	for b: Button in [before, after]:
		b.custom_minimum_size.x = 56 if extra.is_empty() else 40
	if not extra.is_empty():
		value.add_theme_font_size_override("font_size", 20)
		value.clip_text = true
	if Phone.on:
		for b: Button in [before, after]:
			b.custom_minimum_size.x = 64
		_row(form, label, [before, value, after])
		for row: Control in extra:
			form.add_child(row)
	else:
		_row(form, label, [before, value, after] + extra)


## Une pastille par couleur de data/looks.json ; celle qui est choisie s'entoure de rouge.
func _swatches(key: String, list: String) -> Array:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8 if key == "tone" or Phone.on else 2)
	var group: ButtonGroup = ButtonGroup.new()
	for i in Poster.looks[list].size():
		var ink: Color = colors.dye(list, i)
		var b: Button = Poster.button("", func() -> void: identity.look[key] = i)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == int(identity.look[key])
		b.tooltip_text = Poster.looks[list][i][0]
		b.custom_minimum_size = Vector2(57 if key == "tone" else 32, 38)
		if Phone.on:
			b.custom_minimum_size = Vector2(36, 48)
			b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("normal", Poster.box(ink, colors.ink, 3))
		b.add_theme_stylebox_override("hover", Poster.box(ink, colors.second, 5))
		for state: String in ["pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(state, Poster.box(ink, colors.paper, 4))
		b.draw.connect(func() -> void:
			if b.button_pressed:
				b.draw_rect(Rect2(Vector2(-1, -1), b.size + Vector2(2, 2)), colors.main, false, 5.0))
		row.add_child(b)
	return [row]


func _random_name() -> String:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	return " ".join(Names.draw(identity.country, rng))


func _refresh() -> void:
	_poster_name.text = _name.text if _name.text.strip_edges() != "" else Lang.t("Inconnu au bataillon")
	var style: Dictionary = Data.styles[identity.style]
	var ids: Array = Data.stat_ids
	var beaten: String = Data.styles[Data.style_beats[identity.style]].name.to_lower()
	_style_text.text = Lang.t("%s %s et %s : progrès %s, matériel %s, départ en avance. Gêne les %ss.") % [style.text,
		Data.stat_labels[ids.find(style.stats[0])], Data.stat_labels[ids.find(style.stats[1])].to_lower(),
		Career.style_speed_text(), Career.style_discount_text(), beaten]
	var country: Dictionary = Data.countries[identity.country]
	var continent: Dictionary = Data.continents[Data.continent_of[identity.country]]
	var crowd: String = Lang.t("Grande nation de boxe") if country.weight >= 60 else (Lang.t("Nation de boxe") if country.weight >= 32 else Lang.t("Petite nation de boxe"))
	if Phone.on:
		_continent_button.text = continent.name
		_country_button.text = country.name
	_country_text.text = Lang.t("%s. Monnaie : %s. Titres visés : champion %s, puis champion %s.") % [crowd, Money.of(identity.country).name, country.of, continent.of]


## Le nom tapé par le joueur, vide s'il vient du hasard.
func typed_name() -> String:
	return _name.text if _own_name else ""


## Remet un nom tiré au hasard, quand l'écran est refait.
func suggest(drawn: String) -> void:
	_name.text = drawn
	_refresh()


func drawn_name() -> String:
	return "" if _own_name else _name.text


func is_waiting() -> bool:
	return _waiting


func _on_start() -> void:
	_waiting = true
	_start.disabled = true


func _process(_delta: float) -> void:
	if not _waiting:
		return
	if progress < 1.0:
		_start.text = Lang.t("%d boxeurs s'échauffent... %d %%") % [int(Data.balance.world.population), int(progress * 100)]
		return
	_waiting = false
	var parts: PackedStringArray = _poster_name.text.strip_edges().split(" ", false, 1)
	identity.first_name = parts[0]
	identity.last_name = parts[1] if parts.size() > 1 else ""
	confirmed.emit(identity)


## Zone illustrée, où l'impression est usée.
func picture() -> Rect2:
	return _poster.get_rect()
