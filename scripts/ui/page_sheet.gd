class_name PageSheet
extends RefCounted
## La fiche de la page web (`pageSheet`, web/shell.template.html) : copier ou coller un code,
## enregistrer ou ouvrir un fichier, partager une image. Un navigateur ne le permet que sur un vrai bouton de la page.

## Gardé ici : la page n'en tient qu'une référence, il disparaîtrait sinon.
static var _callback: JavaScriptObject


## Faux hors du web, et sur une page d'avant la 1.4.0 restée dans le cache.
static func is_there() -> bool:
	return OS.has_feature("web") and _page() != null


static func _page() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("pageSheet")


## Sur github.io, sans la clé de la bêta : le jeu ne démarre que pour rendre la partie à la page (web/gate.html).
static func is_carrying() -> bool:
	return OS.has_feature("web") and "--emporter" in OS.get_cmdline_user_args()


static func carry() -> void:
	var code: String = SaveGame.to_code()
	JavaScriptBridge.get_interface("betaGate").carry(code, SaveGame.to_file() if code != "" else "", SaveGame.file_name() if code != "" else "")


static func give(code: String) -> void:
	_copy(code, Lang.t("Ton code"), Lang.t("Copie-le en entier et envoie-le-toi, par message ou par courriel."),
		Lang.t("Copié ! Colle-le dans le jeu, sur l'autre appareil."))


## Faux aussi sur une page d'avant la 1.5.2 restée dans le cache.
static func can_file() -> bool:
	return is_there() and bool(JavaScriptBridge.eval("typeof pageSheet.keep === 'function'"))


static func give_file(content: String, file: String) -> void:
	_page().keep(JSON.stringify({"title": Lang.t("Ton fichier"), "first": Lang.t("Enregistrer"), "second": Lang.t("Partager"), "close": Lang.t("Fermer"),
		"text": Lang.t("Garde-le hors du navigateur : dans tes documents, ou envoyé par courriel."),
		"done": Lang.t("Enregistré, sans doute dans tes téléchargements. Vérifie qu'il y est.")}), content, file)


## Le contenu du fichier choisi arrive à main.receive_file.
static func take_file(main: Node) -> void:
	_callback = JavaScriptBridge.create_callback(func(args: Array) -> void: main.receive_file(str(args[0])))
	_page().load(JSON.stringify({"title": Lang.t("Ouvrir un fichier"), "first": Lang.t("Choisir le fichier"), "close": Lang.t("Annuler"),
		"text": Lang.t("Choisis le fichier de sauvegarde. Rien n'est remplacé sans te demander.")}), _callback)


static func give_note(note: String) -> void:
	_copy(note, Lang.t("Signaler un souci"), Lang.t("Copie ces lignes, puis colle-les dans un commentaire sur la page du jeu."),
		Lang.t("Copié ! Colle-le dans un commentaire, et raconte ce qui s'est passé."))


static func _copy(what: String, title: String, text: String, done: String) -> void:
	_page().give(JSON.stringify({"title": title, "first": Lang.t("Copier"), "close": Lang.t("Fermer"), "text": text, "done": done,
		"failed": Lang.t("Ton navigateur refuse la copie : sélectionne tout le texte et copie-le à la main.")}), what)


## Le code collé arrive à main.receive_code, même si l'écran a changé entre-temps.
static func take(main: Node) -> void:
	_callback = JavaScriptBridge.create_callback(func(args: Array) -> void: main.receive_code(str(args[0])))
	_page().take(JSON.stringify({"title": Lang.t("Coller un code"), "first": Lang.t("Valider"), "close": Lang.t("Annuler"),
		"text": Lang.t("Colle ici le code copié sur l'autre appareil. Rien n'est remplacé sans te demander.")}), _callback)


static func picture(jpg: PackedByteArray, file: String, message: String) -> void:
	_page().picture(JSON.stringify({"title": Lang.t("Affiche à partager"), "first": Lang.t("Partager"), "second": Lang.t("Enregistrer"), "close": Lang.t("Fermer"),
		"text": Lang.t("Sur téléphone, un appui long sur l'image marche aussi."), "message": message}), Marshalls.raw_to_base64(jpg), file)


## Ouvre une adresse dans un nouvel onglet. Un navigateur qui le refuse à un bouton dessiné
## par le jeu l'accepte d'un bouton de la page.
static func visit(url: String) -> void:
	if not is_there():
		OS.shell_open(url)
	elif JavaScriptBridge.eval("!window.open(%s, '_blank')" % JSON.stringify(url)):
		_page().visit(JSON.stringify({"title": Lang.t("La page du jeu"), "first": Lang.t("Ouvrir la page"), "close": Lang.t("Fermer"), "text": url.trim_prefix("https://")}), url)
