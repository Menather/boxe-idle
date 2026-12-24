class_name AwayPanel
extends Modal
## « Pendant ton absence » : ce que l'entraînement, la récupération et le travail ont donné, jeu fermé.

var career: Career
## Voir main._catch_up.
var report: Dictionary
## Secondes avant de se refermer seul, 0 pour attendre le joueur. L'auto ne doit pas rester bloqué.
var auto_close: float = 0.0

var _close: Button


func _fill(column: VBoxContainer) -> void:
	column.add_theme_constant_override("separation", 9)
	column.add_child(Poster.title(Lang.t("Pendant ton absence"), Phone.pick(48, 34), colors.main))
	column.add_child(_greeting())
	var most: float = Data.balance.time.offline_max_hours * 3600.0
	if report.seconds > most:
		column.add_child(Poster.text(Lang.t("Au-delà de %d heures, tout le monde rentre se coucher : la suite ne compte pas.") % int(Data.balance.time.offline_max_hours), 15, true))
	var moved: bool = false
	for stat in Boxer.STAT_COUNT:
		if report.gains[stat] >= 0.05:
			column.add_child(_stat_row(stat))
			moved = true
	if not moved:
		column.add_child(Poster.text(Lang.t("Aucune stat n'a bougé."), 17, true))
	if report.pay > 0.0:
		column.add_child(Poster.title(Lang.t("Paie : +%s%s") % [career.cash(report.pay), Lang.t(". Promotion : %s !") % career.job().name.to_lower() if report.promoted else ""], 23))
	column.add_child(Poster.text(_advice(), 17, true))
	_close = Poster.button(Lang.t("Au boulot !"), queue_free, true)
	_close.custom_minimum_size.y = 54
	column.add_child(_close)
	if auto_close > 0.0:
		var countdown: Tween = create_tween()
		countdown.tween_method(func(left: float) -> void: _close.text = Lang.t("Au boulot ! (%d)") % ceili(left), auto_close, 0.0, auto_close)
		countdown.tween_callback(queue_free)


## L'entraîneur, la durée de l'absence et son mot d'accueil.
func _greeting() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var face: Portrait = Portrait.create(colors, StoryScreen.coach_of(career))
	face.gloves = false
	face.custom_minimum_size = Phone.pick(Vector2(104, 126), Vector2(84, 102))
	face.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(face)
	var words: VBoxContainer = VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	words.add_child(Poster.title(_span(report.seconds), Phone.pick(36, 28)))
	var lines: Array = CornerScene.data.lines.back
	words.add_child(Poster.text(Lang.t("« %s »") % lines[int(report.seconds) % lines.size()], 18, true))
	return row


static func _span(seconds: float) -> String:
	var minutes: int = int(seconds / 60.0)
	if minutes < 60:
		return Lang.t("%d minutes") % minutes
	if minutes < 48 * 60:
		return Lang.t("%d h %02d") % [minutes / 60, minutes % 60]
	return Lang.t("%d jours") % (minutes / 1440)


## Le gain en rouge, sur ce qui était déjà acquis.
func _stat_row(stat: int) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name_: Label = Poster.title(Data.stat_labels[stat], Phone.pick(24, 20))
	name_.custom_minimum_size.x = Phone.pick(150, 118)
	row.add_child(name_)
	var now: float = career.player.stats[stat]
	var cap: float = maxf(career.stat_cap(stat), 1.0)
	var bar: Control = Control.new()
	bar.custom_minimum_size.y = 18
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.draw.connect(func() -> void:
		var from: float = clampf((now - report.gains[stat]) / cap, 0.0, 1.0) * bar.size.x
		bar.draw_rect(Rect2(0, 0, from, bar.size.y), colors.second)
		bar.draw_rect(Rect2(from, 0, clampf(now / cap, 0.0, 1.0) * bar.size.x - from, bar.size.y), colors.main)
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), colors.ink, false, 3.0))
	row.add_child(bar)
	var gain: Label = Poster.title("+" + Lang.decimal("%.1f" % report.gains[stat]), Phone.pick(24, 20), colors.main)
	gain.custom_minimum_size.x = Phone.pick(66, 54)
	gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(gain)
	var end: Label = Poster.title(Lang.t("Plafond") if career.is_capped(stat) else Lang.decimal("%.1f" % now), Phone.pick(20, 17))
	end.custom_minimum_size.x = Phone.pick(76, 62)
	end.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(end)
	return row


## Ce qu'il y a à faire maintenant.
func _advice() -> String:
	if career.shift > 0.0:
		return Lang.t("Encore au travail : %s avant la paie.") % Poster.duration(career.shift)
	if career.recovery > 0.0:
		return Lang.t("Encore un peu courbaturé : %s de récupération.") % Poster.duration(career.recovery)
	if career.all_capped():
		return Lang.t("Tout est au plafond. Il te faut du matériel, donc un combat ou du travail.")
	return Lang.t("Tu es en pleine forme. Les affiches t'attendent.")
