class_name TroublePanel
extends Modal
## « Signaler un souci » : version, appareil et durée de jeu, à copier dans un commentaire.
## Rien ne part tout seul : le joueur lit ce qu'il copie, et le colle lui-même.

## Vide hors d'une partie, sur l'accueil par exemple.
var career: Career

var _said: Label


## Pour comprendre un souci sans revenir poser dix questions au joueur.
static func note(from: Career) -> String:
	var minutes: int = Time.get_ticks_msec() / 60000
	var lines: PackedStringArray = ["One Round at a Time %s" % ProjectSettings.get_setting("application/config/version"),
		Lang.t("Jeu ouvert depuis : %d h %02d min") % [minutes / 60, minutes % 60]]
	if from != null:
		lines.append(Lang.t("Partie : boxeur n° %d, %d ans, semaine %d du monde") % [from.prestige() + 1, int(from.age()), from.world.week])
	lines.append(Lang.t("Appareil : %s") % _device())
	var window: Vector2i = DisplayServer.window_get_size()
	lines.append(Lang.t("Écran : %d × %d, %d images par seconde") % [window.x, window.y, roundi(Engine.get_frames_per_second())])
	lines.append(Lang.t("Carte graphique : %s") % RenderingServer.get_video_adapter_name())
	return "\n".join(lines)


static func _device() -> String:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("navigator.userAgent"))
	return "%s %s" % [OS.get_name(), OS.get_version()]


func _fill(column: VBoxContainer) -> void:
	column.add_child(Poster.title(Lang.t("Signaler un souci"), Phone.pick(50, 34), colors.main))
	column.add_child(Poster.text(Lang.t("Copie ces lignes, puis colle-les dans un commentaire sur la page du jeu, avec ce qui s'est passé. Rien n'est envoyé tout seul."), 17, true))
	var card: PanelContainer = PanelContainer.new()
	column.add_child(card)
	card.add_child(Poster.text(note(career), 15, true))
	_said = Poster.title("", 20, colors.main)
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.visible = false
	column.add_child(_said)
	var row: BoxContainer = BoxContainer.new()
	row.vertical = Phone.tall
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	for b: Button in [Poster.button(Lang.t("Copier"), _copy, true), Poster.button(Lang.t("Ouvrir la page"), _visit), Poster.button(Lang.t("Fermer"), queue_free)]:
		b.custom_minimum_size.y = 52
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(b)


func _copy() -> void:
	if PageSheet.is_there():
		PageSheet.give_note(note(career))
		return
	DisplayServer.clipboard_set(note(career))
	_said.text = Lang.t("Copié ! Colle-le dans un commentaire, et raconte ce qui s'est passé.")
	_said.visible = true


func _visit() -> void:
	PageSheet.visit("https://" + TitlePoster.ADDRESS)
