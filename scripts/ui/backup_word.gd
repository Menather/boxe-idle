class_name BackupWord
extends WordPanel
## Le rappel de sauvegarde de Rocco, après une heure de jeu : une seule fois par appareil,
## noté hors de la partie comme la demande d'avis, et avec les mêmes règles d'affichage.

const NOTE: String = "user://rappel_de_sauvegarde.txt"

## Un autre fichier pour les tests ; vide, NOTE.
static var note: String


## Une carrière d'avant la 1.5.2 n'est pas chronométrée en entier : une retraite prouve l'heure de jeu.
static func is_time(career: Career) -> bool:
	return (career.time_played() >= Data.balance.time.backup_after_seconds or (not career.timed and career.prestige() > 0)) \
		and not FileAccess.file_exists(_note())


static func _note() -> String:
	return NOTE if note == "" else note


func _memo() -> String:
	return _note()


func _fill(column: VBoxContainer) -> void:
	_speak(column, Lang.t("J'ai perdu une ceinture dans un déménagement. Toi, garde une copie."),
		[Lang.t("Ta carrière ne vit que sur cet appareil. Un cache vidé, un téléphone dans la soupe, et plus rien. Un fichier ou un code la met à l'abri."),
		Lang.t("Plus tard, tu retrouveras ça dans Réglages, Ma sauvegarde.")],
		[Poster.button(Lang.t("Sauvegarder"), _save, true), Poster.button(Lang.t("Je prends le risque"), _answer)])


func _save() -> void:
	_answer()
	get_tree().call_group("main", "open_saves")
