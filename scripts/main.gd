extends Control
## Enchaîne les écrans, fait vivre le camp en temps réel et sauvegarde.

## Au-delà de ce trou entre deux images, le jeu était en veille : règle du hors ligne.
const SLEEP_GAP: float = 5.0
const WARMUP_BUDGET_USEC: int = 12000
## Une fois la création validée, plus rien à garder fluide.
const WARMUP_BUDGET_WAITING_USEC: int = 120000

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
## Panneau ouvert par-dessus l'écran : réglages du son ou du mode auto.
var _modal: Modal
## La demande d'avis, au-dessus de tout : elle reste d'un écran à l'autre, et le jeu tourne derrière.
var _word: WordPanel
var _auto: AutoMode
## Dernière carrière terminée, voir Career.retire(), et son boxeur.
var _end: Dictionary = {}
var _end_look: Dictionary = {}
## Le compte des étapes suit la lignée d'un boxeur à l'autre.
var _counter: StepCounter = StepCounter.new()
var _count: Dictionary = {}


func _ready() -> void:
	add_to_group("main")
	if PageSheet.is_carrying():
		set_process(false)
		PageSheet.carry()
		return
	Phone.fit(get_window())
	get_window().size_changed.connect(_on_window_resized)
	if DisplayServer.is_touchscreen_available():
		get_tree().node_added.connect(Phone.let_scroll)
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
	add_child(_counter)
	_counter.counted.connect(save)
	show_title()
	_look_for_update()
	_lift_curtain()
	print("BOOT_OK")
	print("LANG ", Lang.code)


## Sur le web, l'affiche de chargement (web/shell.template.html) reste jusqu'à la première image.
func _lift_curtain() -> void:
	if OS.has_feature("web"):
		await RenderingServer.frame_post_draw
		JavaScriptBridge.eval("window.gameReady && window.gameReady()")


## Le jeu téléchargé demande s'il est à jour ; le joueur a pu quitter l'accueil avant la réponse.
func _look_for_update() -> void:
	var check: UpdateCheck = UpdateCheck.new()
	check.found.connect(func() -> void:
		if screen is TitleScreen:
			screen.show_update())
	add_child(check)
	check.ask()


## Après le mot de Rocco ou le bilan d'absence, jamais par-dessus, ni pendant un combat.
func _announce_update() -> void:
	if UpdateCheck.newer != "" and not UpdateCheck.told and (screen is TitleScreen or screen is CampScreen) and not _has_modal() and not is_instance_valid(_word):
		_open(UpdatePanel.new())


## Téléphone tourné, ou fenêtre passée d'une forme à l'autre : tout se remet en page.
func _on_window_resized() -> void:
	if not Phone.fit(get_window()):
		return
	theme = colors.theme()
	var panel: Modal = _modal if _has_modal() else null
	if screen.has_method("adapt"):
		screen.adapt()
	elif screen is CreateScreen and screen.is_waiting():
		# Le monde se prépare déjà : l'écran suivant arrive dans un instant.
		pass
	else:
		var drawn: String = screen.drawn_name() if screen is CreateScreen else ""
		_reprint()
		if drawn != "":
			screen.suggest(drawn)
	if is_instance_valid(_word):
		open_word(_word.get_script().new())
	if panel == null:
		return
	if panel is SettingsPanel:
		_open(SettingsPanel.new())
	elif panel is AutoPanel:
		open_auto_settings(panel.news)
	elif panel is DaresPanel:
		open_dares()
	elif panel is CalloutPanel:
		open_callout(panel.foe, panel.answer)
	elif panel is SavePanel:
		_open(panel.again())
	elif panel is NewCareerPanel:
		ask_new_career()
	elif panel is AwayPanel:
		_open_report(panel.report)
	elif panel is TroublePanel:
		open_trouble()
	elif panel is UpdatePanel:
		_open(UpdatePanel.new())
	elif panel is WhatsNew:
		open_news(panel.entries)
	elif panel is SharePanel:
		var again: SharePanel = SharePanel.new()
		again.image = panel.image
		again.file = panel.file
		_open(again)


func _show(next: Control) -> void:
	if screen != null:
		screen.queue_free()
	var stays: bool = _has_modal() and _modal is SavePanel
	if is_instance_valid(_modal) and not stays:
		_modal.queue_free()
	screen = next
	add_child(screen)
	if stays:
		move_child(_modal, -1)
	_raise_word()
	print("SCREEN ", next.get_script().get_global_name())


# --- Écrans ------------------------------------------------------------------

func show_title() -> void:
	var title: TitleScreen = TitleScreen.new()
	title.colors = colors
	title.can_continue = SaveGame.exists()
	print("SAVE ", title.can_continue)
	title.continue_requested.connect(load_career)
	title.intro_requested.connect(replay_intro)
	title.new_requested.connect(ask_new_career)
	_show(title)
	if WhatsNew.is_due():
		open_news(WhatsNew.unseen())


## Avec une carrière en cours, demander d'abord.
func ask_new_career() -> void:
	if not SaveGame.exists():
		_new_career()
		return
	var panel: NewCareerPanel = NewCareerPanel.new()
	panel.accepted.connect(_new_career, CONNECT_ONE_SHOT)
	_open(panel)


## La carrière enregistrée reste en place jusqu'à start_career.
func _new_career(notice: String = "") -> void:
	_coach = 0.0
	_lineage = []
	_auto = null
	_prepare_world()
	show_create(notice)


func _prepare_world() -> void:
	_world = World.new()
	_world.setup(randi())
	_warmup_left = int(Data.balance.world.burn_in_years * Data.balance.time.weeks_per_year)


## identity et draft reprennent une création en cours.
func show_create(notice: String = "", identity: Dictionary = {}, draft: String = "") -> void:
	var create: CreateScreen = CreateScreen.new()
	create.colors = colors
	create.prestige = _lineage.size()
	create.bonus = Career.lineage_bonus(_lineage)
	create.mentor = _lineage[-1].name if not _lineage.is_empty() else ""
	create.notice = notice
	# L'élève vient d'abord du pays de son ancien ; les plus vieilles lignées ne le disent pas.
	if not _lineage.is_empty():
		create.identity.country = maxi(0, _lineage[-1].get("country", 0))
	create.identity.merge(identity, true)
	create.draft = draft
	create.can_leave = _lineage.is_empty() and SaveGame.exists()
	create.cancelled.connect(show_title)
	create.confirmed.connect(start_career)
	_show(create)


func start_career(identity: Dictionary) -> void:
	# Sans lignée, une autre carrière va être remplacée : elle reste récupérable.
	if _lineage.is_empty() and not SaveGame.set_aside():
		push_error("Ancienne partie non gardée")
	career = Career.start(_world, identity, _coach, _lineage, _auto)
	career.count = StepCounter.open() if _lineage.is_empty() else _count
	_world = null
	_tab = 0
	show_arrival()
	save()
	# Un nouveau joueur découvre tout : rien n'est « nouveau » pour lui.
	WhatsNew.mark()


func load_career() -> void:
	var data: Dictionary = SaveGame.read()
	if data.is_empty():
		_new_career(Lang.t("Les règles du jeu ont changé : ton ancienne carrière n'est plus lisible. On repart de zéro, comme les vrais."))
		return
	career = data.career
	if career.arrival:
		show_arrival()
		return
	# Parti en plein combat : il s'est fini sans le joueur, avec sa dernière consigne.
	var news: String = ""
	if not career.bout.is_empty():
		var foe: String = career.bout.offer.boxer.full_name()
		news = (Lang.t("Le combat s'est fini sans toi : victoire contre %s.") if career.settle().won else Lang.t("Le combat s'est fini sans toi : défaite contre %s.")) % foe
	_return_to_camp(data.away, news)


## Premier jour à la salle : Rocco pour le premier boxeur, l'ancien pour les suivants.
func show_arrival() -> void:
	_last_seen = Time.get_unix_time_from_system()
	var story: StoryScreen = StoryScreen.new()
	story.colors = colors
	story.hero = career.look
	story.hero_name = career.player.full_name()
	if not career.lineage.is_empty():
		# Par family : les plus anciennes lignées n'ont pas gardé d'apparence.
		story.follow(TrophyTab.family(career)[-2])
	story.closed.connect(func() -> void:
		career.arrival = false
		show_camp()
		save(), CONNECT_ONE_SHOT)
	_show(story)


## L'introduction revue depuis l'accueil, avec le premier boxeur de la partie en cours.
func replay_intro() -> void:
	var story: StoryScreen = StoryScreen.new()
	story.colors = colors
	story.replay = true
	var saved: Dictionary = SaveGame.read()
	if not saved.is_empty():
		var first: Dictionary = TrophyTab.family(saved.career)[0]
		story.hero = first.look
		story.hero_name = first.name
	story.closed.connect(show_title, CONNECT_ONE_SHOT)
	_show(story)


## report : le bilan d'une absence, à lire avant tout le reste.
func show_camp(notice: String = "", bout: Dictionary = {}, report: Dictionary = {}) -> void:
	_last_seen = Time.get_unix_time_from_system()
	var camp: CampScreen = CampScreen.new()
	camp.career = career
	camp.colors = colors
	camp.speed = _speed
	camp.tab = _tab
	camp.notice = notice
	camp.bout = bout
	camp.fight_requested.connect(start_fight)
	camp.work_requested.connect(start_work)
	camp.retire_requested.connect(retire)
	_show(camp)
	if not report.is_empty():
		_open_report(report)
		return
	# Une sauvegarde en cours d'export ou d'import reste ouverte d'un écran à l'autre.
	if not _has_modal():
		_announce_unlock()
	if is_instance_valid(_word):
		return
	if WordPanel.is_due(career, bout):
		open_word()
	elif BackupWord.is_time(career):
		open_word(BackupWord.new())


## Retour au camp après une absence : quelques mots, ou le bilan complet si elle a duré.
func _return_to_camp(seconds: float, news: String = "") -> void:
	var report: Dictionary = _catch_up(seconds)
	if seconds < Data.balance.time.report_after_seconds:
		show_camp(news if news != "" else _sum_up(report))
		return
	show_camp(news, {}, report)


func start_fight(offer: Dictionary) -> void:
	if not career.can_fight() or not screen is CampScreen:
		return
	_remember_camp()
	var fight: FightScreen = FightScreen.new()
	fight.colors = colors
	fight.career = career
	fight.foe_look = Poster.look_of(offer.boxer) if not offer.has("special") else Specials.look(Specials.of(offer))
	# Les deux boxeurs portent des couleurs opposées.
	fight.foe_look.color = int(Poster.looks.colors[int(career.look.get("color", 0))][2])
	fight.foe_look.skin = 1
	var known: int = career.popularity_level()
	fight.outcome = career.enter(offer)
	if career.auto.on:
		fight.auto_close = Data.balance.auto.summary_seconds
	fight.settled.connect(save, CONNECT_ONE_SHOT)
	fight.closed.connect(func() -> void: show_camp(_after_fight(known), {"won": fight.outcome.won, "ko": fight.outcome.result.method == "ko", "wounds": fight.marks()}), CONNECT_ONE_SHOT)
	save()
	_show(fight)


## Le bandeau au retour d'un combat : la popularité si elle a bougé, sinon le mot du sponsor.
func _after_fight(known: int) -> String:
	var news: String = _popularity_news(known)
	return news if news != "" else Sponsors.report(career)


## Ce que la rue pense du dernier combat. Vide si le niveau de popularité n'a pas bougé.
func _popularity_news(before: int) -> String:
	var now: int = career.popularity_level()
	if now == before:
		return ""
	return Lang.t("Popularité en hausse : %s !" if now > before else "On t'oublie un peu : %s") % career.popularity_name().to_lower()


func start_work() -> void:
	if not career.work():
		return
	save()
	# Les semaines de travail peuvent mener à la retraite : _process s'en charge.
	# On reste sur l'onglet, pour enchaîner sans détour.
	screen.show_tab(screen.tab)


func retire() -> void:
	_counter.follow(career, 0.0)
	save()
	var look: Dictionary = career.look
	_count = career.count
	var end: Dictionary = career.retire()
	_coach = end.coach
	_lineage = end.lineage
	_auto = end.auto
	_world = career.world
	_warmup_left = 0
	career = null
	_end = end
	_end_look = look
	show_farewell()


func show_farewell() -> void:
	var farewell: RetireScreen = RetireScreen.new()
	farewell.colors = colors
	farewell.look = _end_look
	farewell.summary = _end
	farewell.next_requested.connect(func() -> void: show_create())
	_show(farewell)


# --- Langue ------------------------------------------------------------------

## Un combat a déjà imprimé son affiche et son résumé : il se finit dans sa langue.
func can_change_language() -> bool:
	return not screen is FightScreen and not (screen is CreateScreen and screen.is_waiting())


## Change la langue, y compris de ce que la partie garde d'écrit, puis refait l'écran.
func change_language(code: String) -> void:
	if code == Lang.code or not can_change_language():
		return
	var settings: bool = _has_modal() and _modal is SettingsPanel
	Lang.choose(code)
	if career != null:
		career.retell()
	else:
		if _world != null:
			_world.retell()
		Life.retell_journals(_lineage)
	_reprint()
	if settings:
		_open(SettingsPanel.new())


func _reprint() -> void:
	if screen is TitleScreen:
		show_title()
	elif screen is CampScreen:
		_remember_camp()
		show_camp()
	elif screen is CreateScreen:
		show_create("", screen.identity, screen.typed_name())
	elif screen is StoryScreen:
		if screen.replay:
			replay_intro()
		else:
			show_arrival()
	elif screen is RetireScreen:
		show_farewell()


## Réglages, ouverts par leur bouton ou par Échap.
func toggle_settings() -> void:
	if is_instance_valid(_word):
		return
	if _has_modal():
		_modal.dismiss()
		return
	_open(SettingsPanel.new())


## Réglages du mode auto, ouverts par la roue crantée. news : ce qui vient d'être débloqué.
func open_auto_settings(news: String = "") -> void:
	var panel: AutoPanel = AutoPanel.new()
	panel.career = career
	panel.news = news
	_open(panel)


## Les défis de Rocco, ouverts depuis le camp.
func open_dares() -> void:
	var panel: DaresPanel = DaresPanel.new()
	panel.career = career
	_open(panel)


## Provoquer un boxeur, depuis l'onglet Classement.
func open_callout(foe: Boxer, answer: Dictionary = {}) -> void:
	var panel: CalloutPanel = CalloutPanel.new()
	panel.career = career
	panel.foe = foe
	panel.answer = answer
	_open(panel)


## Le combat qu'on vient d'obtenir.
func show_fights() -> void:
	if screen is CampScreen:
		screen.show_tab(1)


## Rocco propose de laisser un avis sur la page du jeu, ou de sauvegarder.
func open_word(word: WordPanel = WordPanel.new()) -> void:
	if is_instance_valid(_word):
		_word.queue_free()
	_word = word
	_word.colors = colors
	add_child(_word)


## Ce qui s'ouvre après la demande d'avis passe dessous.
func _raise_word() -> void:
	if is_instance_valid(_word):
		move_child(_word, -1)


## Ce qu'il faut savoir pour comprendre un souci, à copier.
func open_trouble() -> void:
	var panel: TroublePanel = TroublePanel.new()
	panel.career = career
	_open(panel)


## Rocco annonce ce qui a changé depuis la dernière version vue.
func open_news(entries: Array) -> void:
	var panel: WhatsNew = WhatsNew.new()
	panel.entries = entries
	_open(panel)


func _open_report(report: Dictionary) -> void:
	var panel: AwayPanel = AwayPanel.new()
	panel.career = career
	panel.report = report
	if career.auto.on:
		panel.auto_close = Data.balance.auto.summary_seconds
	panel.tree_exited.connect(func() -> void:
		if career != null and screen is CampScreen and not _has_modal() and is_inside_tree():
			_announce_unlock(), CONNECT_DEFERRED)
	_open(panel)


# --- Changer d'appareil, partager --------------------------------------------

func open_saves() -> void:
	_open(SavePanel.new())


## La dernière carrière effacée, à reprendre.
func open_erased() -> void:
	var panel: SavePanel = SavePanel.new()
	panel.erased = true
	_open(panel)


## Un code collé dans la page web : le panneau a pu se fermer entre-temps.
func receive_code(code: String) -> void:
	if not _has_modal() or not _modal is SavePanel:
		open_saves()
	_modal.receive(code)


func receive_file(content: String) -> void:
	if not _has_modal() or not _modal is SavePanel:
		open_saves()
	_modal.receive(content, true)


## Une partie reçue ou récupérée, acceptée par le joueur, prend la place de celle d'ici, qui
## passe dans l'emplacement des parties effacées. Renvoie faux, sans rien changer, si
## l'enregistrement est impossible.
func adopt(found: Dictionary, recovered: bool = false) -> bool:
	save()
	if not SaveGame.set_aside(recovered) or not SaveGame.write(found.career, found.saved_at):
		return false
	# La partie d'avant ne doit plus rien enregistrer.
	career = null
	_world = null
	_tab = 0
	if _has_modal():
		_modal.queue_free()
	load_career()
	return true


## Imprime une affiche de champion et la propose au joueur.
func share(poster: TitlePoster) -> void:
	var file: String = poster.file_name()
	var message: String = poster.message()
	var image: Image = await poster.print_out(self)
	if PageSheet.is_there():
		PageSheet.picture(image.save_jpg_to_buffer(TitlePoster.QUALITY), file, message)
		return
	var panel: SharePanel = SharePanel.new()
	panel.image = image
	panel.file = file
	_open(panel)


func _has_modal() -> bool:
	return is_instance_valid(_modal) and not _modal.is_queued_for_deletion()


func _open(panel: Modal) -> void:
	if _has_modal():
		_modal.queue_free()
	_modal = panel
	_modal.colors = colors
	add_child(_modal)
	_raise_word()
	print("PANEL ", panel.get_script().get_global_name())


## L'auto se présente après les premiers combats, puis à chaque étape : une seule fois.
func _announce_unlock() -> void:
	var news: String = career.auto.news(career)
	if news == "":
		return
	career.auto.told = career.auto.step(career)
	open_auto_settings(news)
	Sound.play("trophee")


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.keycode == KEY_ESCAPE:
		toggle_settings()
	elif event.keycode == KEY_M:
		Sound.node().set_muted(not Sound.node().muted)
		if _has_modal() and _modal is SettingsPanel:
			_modal.refresh()


func _remember_camp() -> void:
	_speed = screen.speed
	_tab = screen.tab


# --- Temps -------------------------------------------------------------------

func _process(delta: float) -> void:
	_announce_update()
	# Les réglages se lisent au propre, même par-dessus une affiche.
	var area: Rect2 = Rect2() if is_instance_valid(_modal) or is_instance_valid(_word) else screen.picture()
	_print.set_shader_parameter("lines", size.y)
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
	var now: float = Time.get_unix_time_from_system()
	var gap: float = now - _last_seen
	_last_seen = now
	# En veille, personne ne joue.
	if gap <= SLEEP_GAP:
		career.played += delta
		if career.auto.on:
			career.auto.lasted += delta
	_counter.follow(career, delta)
	if screen is StoryScreen:
		return
	if not screen is CampScreen:
		# En auto, on s'absente aussi pendant un combat : rien ne doit être perdu.
		if gap > SLEEP_GAP:
			career.miss(gap)
		return
	if gap > SLEEP_GAP:
		# Parti chercher un code dans un message : le panneau doit être là au retour.
		if _has_modal() and _modal is SavePanel:
			career.live_offline(gap)
			return
		_remember_camp()
		_return_to_camp(gap)
		return
	career.live(delta * screen.speed)
	_ear.follow(career)
	if career.is_finished():
		retire()
		return
	_play_auto(delta)


## Le mode auto agit au camp, en vraies secondes, et attend qu'un panneau ouvert se referme.
func _play_auto(delta: float) -> void:
	if _has_modal():
		return
	var bought: int = career.auto.shop(career, delta)
	if bought >= 0 and screen.notice == "":
		screen.announce(Lang.t("Achat auto : %s") % career.gear_name(bought))
	var offer: Dictionary = career.auto.next_fight(career, delta)
	if not offer.is_empty():
		start_fight(offer)
	elif career.auto.should_work(career):
		start_work()


## Prépare le monde par tranches courtes, sans figer l'écran de création.
func _warm_up() -> void:
	var total: float = Data.balance.world.burn_in_years * Data.balance.time.weeks_per_year
	var start: int = Time.get_ticks_usec()
	var budget: int = WARMUP_BUDGET_WAITING_USEC if screen.is_waiting() else WARMUP_BUDGET_USEC
	while _warmup_left > 0 and Time.get_ticks_usec() - start < budget:
		_world.tick()
		_warmup_left -= 1
	screen.progress = 1.0 - _warmup_left / total


## Rattrape une absence. Renvoie seconds, gains (par stat), pay et promoted.
func _catch_up(seconds: float) -> Dictionary:
	var before: PackedFloat32Array = career.player.stats.duplicate()
	var money: float = career.money
	var job: int = career.job_index()
	career.live_offline(seconds)
	var gains: Array = range(Boxer.STAT_COUNT).map(func(i: int) -> float: return career.player.stats[i] - before[i])
	return {"seconds": seconds, "gains": gains, "pay": career.money - money, "promoted": career.job_index() > job}


## Une courte absence, en une ligne.
func _sum_up(report: Dictionary) -> String:
	if report.seconds < 60.0:
		return Lang.t("Paie : +%s") % career.cash(report.pay) if report.pay > 0.0 else ""
	var gains: PackedStringArray = []
	var total: float = 0.0
	for i in Boxer.STAT_COUNT:
		total += report.gains[i]
		if report.gains[i] >= 1.0:
			gains.append(Lang.t("+%d en %s") % [int(report.gains[i]), Data.stat_labels[i].to_lower()])
	# Au-delà de deux stats, le détail ne tient plus dans le bandeau.
	var trained: String = ", ".join(gains) if gains.size() in [1, 2] else Lang.t("+%d points d'entraînement") % int(total)
	return Lang.t("Pendant ton absence : %s%s") % [trained, Lang.t(" et %s de paie") % career.cash(report.pay) if report.pay > 0.0 else ""]


func save() -> void:
	_since_save = 0.0
	if career != null:
		SaveGame.write(career)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		save()
