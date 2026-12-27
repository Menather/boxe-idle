class_name TitlePoster
extends Control
## L'affiche d'un champion, à garder ou à partager : 1080 × 1350, le format des réseaux.
## Imprimée hors de l'écran par print_out(), avec l'usure du papier comme le reste du jeu.

const AREA: Vector2i = Vector2i(1080, 1350)
const HEAD: float = 214.0
const FOOT: float = 300.0
## Bandeau des trophées secrets, seulement si la lignée en a trouvé, et combien il en montre.
const STRIP: float = 158.0
const SHOWN: int = 3
## Largeur et lettres d'un nom de secret.
const SECRET_ROOM: float = 190.0
const SECRET_LETTERS: int = 40
const QUALITY: float = 0.9
const ADDRESS: String = "menather.itch.io/one-round-at-a-time"

var colors: Poster = Poster.palette()
var look: Dictionary = {}
## Portée de la ceinture et numéro du pays, pour le geste et le drapeau.
var scope: String = "nation"
var country: int = 0
var headline: String = ""
var who: String = ""
var lines: Array[String] = []
## Deux lignes dans l'éclat, vide pour s'en passer.
var stamp: Array[String] = []
## Trophées secrets de la lignée, le plus rare d'abord, voir Life.found.
var secrets: Array = []


## Après un combat de titre gagné. outcome : voir Career.fight.
static func of_fight(career: Career, outcome: Dictionary, look_: Dictionary) -> TitlePoster:
	var poster: TitlePoster = TitlePoster.new()
	var belt: Dictionary = career.world.belts[outcome.offer.belt]
	poster.look = look_
	poster.scope = belt.scope
	poster.country = career.player.country
	poster.headline = Lang.cap((Lang.t("Champion %s !") if outcome.title == "won" else Lang.t("Toujours champion %s !")) % belt.of)
	poster.who = career.player.full_name()
	var result: FightEngine.Result = outcome.result
	poster.lines = [Lang.t("Vainqueur de %s") % outcome.offer.boxer.full_name(), _facts(int(career.age()), career.player.record(), career.prestige())]
	poster.stamp = [Lang.t("Aux points") if result.method == "points" else Lang.t("K.-O."), Lang.t("round %d") % result.last_round]
	poster.secrets = Life.found(career)
	return poster


## Un boxeur de la lignée, voir TrophyTab.family, sous son plus haut titre. place : à partir de 0.
static func of_entry(entry: Dictionary, place: int, found: Array = []) -> TitlePoster:
	var poster: TitlePoster = TitlePoster.new()
	poster.look = entry.look
	poster.secrets = found
	poster.country = maxi(0, entry.country)
	poster.scope = best_title(entry.titles)
	var belt: int = {"world": 0, "continent": 1 + Data.continent_of[poster.country], "nation": 1 + Data.continents.size() + poster.country}[poster.scope]
	# Les plus vieilles lignées n'ont pas gardé leur pays.
	poster.headline = Lang.cap(Lang.t("Champion %s") % Data.belt_of(belt)) if entry.country >= 0 or belt == 0 else Lang.t("Champion")
	poster.who = entry.name
	poster.lines = [_facts(entry.age, Life.record_of(entry), place)]
	var kos: int = Life.tally(entry)[2]
	if kos > 0:
		poster.stamp = [str(kos), Lang.t("K.-O.")]
	return poster


## Le plus haut titre gagné, vide sans ceinture.
static func best_title(titles: Dictionary) -> String:
	for scope_: String in ["world", "continent", "nation"]:
		if int(titles.get(scope_, 0)) > 0:
			return scope_
	return ""


static func _facts(age: int, record: String, place: int) -> String:
	var facts: String = Lang.t("%d ans, %s") % [age, record]
	return facts + (Lang.t(", %s de la lignée") % Lang.ordinal(place + 1) if place > 0 else "")


func file_name() -> String:
	return ("%s-%s" % [who, headline]).to_lower().validate_filename().replace(" ", "-").trim_suffix("-!") + ".jpg"


## Ce qui accompagne l'image dans un message.
func message() -> String:
	return "%s : %s https://%s" % [who, headline, ADDRESS]


func _init() -> void:
	size = AREA
	material = Press.material()


func _ready() -> void:
	var hero: Portrait = Portrait.create(colors, look, true)
	hero.celebrate(scope, Data.countries[country].id)
	hero.position = Vector2(0, HEAD - 6)
	hero.size = Vector2(AREA.x, AREA.y - HEAD - FOOT - strip() + 12)
	hero.show_behind_parent = true
	add_child(hero)


func _draw() -> void:
	var wide: float = AREA.x
	for band: Rect2 in [Rect2(0, 0, wide, HEAD), Rect2(0, AREA.y - FOOT, wide, FOOT)]:
		draw_rect(band, colors.ink)
	draw_rect(Rect2(0, HEAD - 8, wide, 8), colors.paper)
	draw_rect(Rect2(0, AREA.y - FOOT, wide, 8), colors.paper)
	if not secrets.is_empty():
		_draw_secrets()
	_line(headline, HEAD * 0.5 - 4, 150, colors.second)
	var y: float = AREA.y - FOOT
	# Une seule ligne de faits laisse la place à un nom plus grand.
	var spare: float = 44.0 * (2 - lines.size())
	_line(who, y + 72 + spare * 0.5, 104 + int(spare * 0.6), colors.paper)
	for i in lines.size():
		_line(lines[i], y + 150 + spare + i * 44, 38, colors.second)
	_line("One Round at a Time  ·  " + ADDRESS, AREA.y - 34, 30, colors.paper)
	if not stamp.is_empty():
		var at: Vector2 = Vector2(wide - 166, HEAD + 170)
		Press.flat(self, Press.star(at, 14, 150, 0.8, 0.1, 0.12), colors.ink)
		Press.flat(self, Press.star(at, 14, 136, 0.8, 0.1, 0.12), colors.paper)
		draw_set_transform(at, -0.14)
		_line(stamp[0], -20, 100, colors.main, 0.0, 190.0)
		_line(stamp[1], 48, 48, colors.ink, 0.0, 180.0)
		draw_set_transform(Vector2.ZERO)


## Hauteur prise par les secrets.
func strip() -> float:
	return 0.0 if secrets.is_empty() else STRIP


## Un nom coupé en lignes, à côté de son objet.
static func secret_rows(title: String) -> PackedStringArray:
	return CornerScene.rows_of(title, SECRET_ROOM * CornerScene.LETTERS / SECRET_LETTERS)


## Les plus rares, avec leur nom, et le compte de tous.
func _draw_secrets() -> void:
	var top: float = AREA.y - FOOT - STRIP
	draw_rect(Rect2(0, top, AREA.x, STRIP), colors.paper)
	draw_rect(Rect2(0, top, AREA.x, 8), colors.ink)
	_line(str(secrets.size()), top + 62, 96, colors.main, 74.0, 110.0)
	_line("/ %d" % Data.hidden.trophies.size(), top + 62, 48, colors.ink, 152.0, 80.0)
	_line(Lang.t("secrets"), top + 124, 38, colors.ink, 108.0, 180.0)
	var shown: Array = secrets.slice(0, SHOWN)
	var step: float = (AREA.x - 216.0) / SHOWN
	for i in shown.size():
		var x: float = 216.0 + i * step
		draw_rect(Rect2(x, top + 26, 4, STRIP - 44), colors.ink)
		PropArt.paint(self, shown[i].shape, Transform2D(0.0, Vector2.ONE * 0.86, 0.0, Vector2(x + 64, top + 84)), colors)
		var rows: PackedStringArray = secret_rows(shown[i].name)
		for r in rows.size():
			_line(rows[r], top + 84 + (r - (rows.size() - 1) * 0.5) * 42.0, SECRET_LETTERS, colors.ink, x + 200, SECRET_ROOM)


## Une ligne centrée, aussi grande que la place le permet. y : son milieu.
func _line(content: String, y: float, largest: int, color: Color, x: float = AREA.x * 0.5, room: float = AREA.x - 70.0) -> void:
	var fit: int = largest
	while fit > 16 and Poster.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > room:
		fit -= 2
	var wide: float = Poster.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x
	draw_string(Poster.FONT, Vector2(x - wide * 0.5, y + fit * 0.36), content, HORIZONTAL_ALIGNMENT_LEFT, -1, fit, color)


## L'image finie. host : un nœud de l'arbre, le temps de l'imprimer.
func print_out(host: Node) -> Image:
	var view: SubViewport = SubViewport.new()
	view.size = AREA
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(view)
	view.add_child(self)
	var layer: CanvasLayer = CanvasLayer.new()
	var grain: ColorRect = ColorRect.new()
	grain.size = AREA
	var wear: ShaderMaterial = ShaderMaterial.new()
	wear.shader = preload("res://assets/impression.gdshader")
	wear.set_shader_parameter("paper", colors.paper)
	wear.set_shader_parameter("lines", 720.0)
	# Les bandeaux se lisent au propre.
	wear.set_shader_parameter("picture", Vector4(0, HEAD / AREA.y, 1, 1.0 - (FOOT + strip()) / AREA.y))
	grain.material = wear
	layer.add_child(grain)
	view.add_child(layer)
	for i in 3:
		await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	view.queue_free()
	return image
