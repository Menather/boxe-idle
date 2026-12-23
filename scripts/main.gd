extends Control
## Enchaîne les écrans, fait vivre le camp en temps réel et sauvegarde.

## Au-delà de ce trou entre deux images, le jeu était en veille : règle du hors ligne.
const SLEEP_GAP: float = 5.0
const WARMUP_BUDGET_USEC: int = 12000
## Une fois la création validée, plus rien à garder fluide.
const WARMUP_BUDGET_WAITING_USEC: int = 60000

var career: Career
var screen: Control
var colors: Poster = Poster.palette()

var _background: ColorRect
var _print: ShaderMaterial
var _speed: float = 1.0
var _tab: int = 0
var _last_seen: float = 0.0
var _since_save: float = 0.0
## Monde en préparation pour la prochaine carrière.
var _world: World
var _warmup_left: int = 0
var _coach: float = 0.0
var _lineage: Array = []
var _ear: Ear = Ear.new()
var _settings: SettingsPanel


func _ready() -> void:
	add_to_group("main")
	Sound.start(self)
	_background = ColorRect.new()
	_background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_background)
	var layer: CanvasLayer = CanvasLayer.new()
	var grain: ColorRect = ColorRect.new()
	grain.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	grain.mouse_filter = MOUSE_FILTER_IGNORE
	_print = ShaderMaterial.new()
	_print.shader = preload("res://assets/impression.gdshader")
	grain.material = _print
	layer.add_child(grain)
	add_child(layer)
	theme = colors.theme()
	_background.color = colors.paper
	_print.set_shader_parameter("paper", colors.paper)
	show_title()
	print("BOOT_OK")


func _show(next: Control) -> void:
	if screen != null:
		screen.queue_free()
	if is_instance_valid(_settings):
		_settings.queue_free()
	screen = next
	add_child(screen)
	print("SCREEN ", next.get_script().get_global_name())


# --- Écrans ------------------------------------------------------------------

func show_title() -> void:
	var title: TitleScreen = TitleScreen.new()
	title.colors = colors
	title.can_continue = SaveGame.exists()
	print("SAVE ", title.can_continue)
	title.continue_requested.connect(load_career)
	title.new_requested.connect(func() -> void:
		_coach = 0.0
		_lineage = []
		_prepare_world()
		show_create())
	_show(title)


func _prepare_world() -> void:
	_world = World.new()
	_world.setup(randi())
	_warmup_left = int(Data.balance.world.burn_in_years * Data.balance.time.weeks_per_year)


func show_create(notice: String = "") -> void:
	var create: CreateScreen = CreateScreen.new()
	create.colors = colors
	create.prestige = _lineage.size()
	create.mentor = _lineage[-1].name if not _lineage.is_empty() else ""
	create.notice = notice
	create.confirmed.connect(start_career)
	_show(create)


func start_career(identity: Dictionary) -> void:
	career = Career.start(_world, identity, _coach, _lineage)
	_world = null
	_tab = 0
	show_camp()
	save()


func load_career() -> void:
	var data: Dictionary = SaveGame.read()
	if data.is_empty():
		_coach = 0.0
		_lineage = []
		_prepare_world()
		show_create("Les règles du jeu ont changé : ton ancienne carrière n'est plus lisible. On repart de zéro, comme les vrais.")
		return
	career = data.career
	show_camp(_catch_up(data.away))


func show_camp(notice: String = "") -> void:
	_last_seen = Time.get_unix_time_from_system()
	var camp: CampScreen = CampScreen.new()
	camp.career = career
	camp.colors = colors
	camp.speed = _speed
	camp.tab = _tab
	camp.notice = notice
	camp.fight_requested.connect(start_fight)
	camp.work_requested.connect(start_work)
	camp.retire_requested.connect(retire)
	_show(camp)


func start_fight(offer: Dictionary) -> void:
	if not career.can_fight() or not screen is CampScreen:
		return
	_remember_camp()
	var fight: FightScreen = FightScreen.new()
	fight.colors = colors
	fight.career = career
	fight.foe_look = Poster.look_of(offer.boxer)
	# Les deux boxeurs portent des couleurs opposées.
	fight.foe_look.color = 1 - int(career.look.get("color", 0))
	fight.foe_look.skin = 1
	var known: int = career.popularity_level()
	fight.outcome = career.fight(offer)
	fight.closed.connect(show_camp.bind(_popularity_news(known)))
	save()
	_show(fight)


## Ce que la rue pense du dernier combat. Vide si le niveau de popularité n'a pas bougé.
func _popularity_news(before: int) -> String:
	var now: int = career.popularity_level()
	if now == before:
		return ""
	return ("Popularité en hausse : %s !" if now > before else "On t'oublie un peu : %s") % career.popularity_name().to_lower()


func start_work() -> void:
	if not career.work():
		return
	save()
	# Les semaines de travail peuvent mener à la retraite : _process s'en charge.
	# On reste sur l'onglet, pour enchaîner sans détour.
	screen.show_tab(screen.tab)


func retire() -> void:
	save()
	var look: Dictionary = career.look
	var end: Dictionary = career.retire()
	_coach = end.coach
	_lineage = end.lineage
	_world = career.world
	_warmup_left = 0
	career = null
	var farewell: RetireScreen = RetireScreen.new()
	farewell.colors = colors
	farewell.look = look
	farewell.summary = end
	farewell.next_requested.connect(show_create)
	_show(farewell)


## Réglages du son, ouverts par un bouton « Son » ou par Échap.
func toggle_settings() -> void:
	if is_instance_valid(_settings) and not _settings.is_queued_for_deletion():
		_settings.queue_free()
		return
	_settings = SettingsPanel.new()
	_settings.colors = colors
	add_child(_settings)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.keycode == KEY_ESCAPE:
		toggle_settings()
	elif event.keycode == KEY_M:
		Sound.node().set_muted(not Sound.node().muted)
		if is_instance_valid(_settings):
			_settings.refresh()


func _remember_camp() -> void:
	_speed = screen.speed
	_tab = screen.tab


# --- Temps -------------------------------------------------------------------

func _process(delta: float) -> void:
	# Les réglages se lisent au propre, même par-dessus une affiche.
	var area: Rect2 = Rect2() if is_instance_valid(_settings) else screen.picture()
	_print.set_shader_parameter("picture", Vector4(area.position.x / size.x, area.position.y / size.y, area.end.x / size.x, area.end.y / size.y))
	Sound.mood(Ear.mood_of(screen), Sound.data.fight.music_db if screen is FightScreen else 0.0)
	if screen is CreateScreen:
		_warm_up()
		return
	if career == null:
		return
	_since_save += delta
	if _since_save > Data.balance.time.autosave_seconds:
		save()
	if not screen is CampScreen:
		_last_seen = Time.get_unix_time_from_system()
		return
	var now: float = Time.get_unix_time_from_system()
	var gap: float = now - _last_seen
	_last_seen = now
	if gap > SLEEP_GAP:
		_remember_camp()
		show_camp(_catch_up(gap))
		return
	career.live(delta * screen.speed)
	_ear.follow(career)
	if career.is_finished():
		retire()


## Prépare le monde par tranches courtes, sans figer l'écran de création.
func _warm_up() -> void:
	var total: float = Data.balance.world.burn_in_years * Data.balance.time.weeks_per_year
	var start: int = Time.get_ticks_usec()
	var budget: int = WARMUP_BUDGET_WAITING_USEC if screen.is_waiting() else WARMUP_BUDGET_USEC
	while _warmup_left > 0 and Time.get_ticks_usec() - start < budget:
		_world.tick()
		_warmup_left -= 1
	screen.progress = 1.0 - _warmup_left / total


func _catch_up(seconds: float) -> String:
	var before: PackedFloat32Array = career.player.stats.duplicate()
	var money: float = career.money
	career.live_offline(seconds)
	var pay: float = career.money - money
	if seconds < 60.0:
		return "Paie : +%s" % Poster.money(pay) if pay > 0.0 else ""
	var gains: PackedStringArray = []
	var total: float = 0.0
	for i in Boxer.STAT_COUNT:
		var gain: float = career.player.stats[i] - before[i]
		total += gain
		if gain >= 1.0:
			gains.append("+%d en %s" % [int(gain), Data.stat_labels[i].to_lower()])
	# Au-delà de deux stats, le détail ne tient plus dans le bandeau.
	var trained: String = ", ".join(gains) if gains.size() in [1, 2] else "+%d points d'entraînement" % int(total)
	return "Pendant ton absence : %s%s" % [trained, " et %s de paie" % Poster.money(pay) if pay > 0.0 else ""]


func save() -> void:
	_since_save = 0.0
	if career != null:
		SaveGame.write(career)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		save()
