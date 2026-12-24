class_name Gazette
extends RefCounted
## La plume de la gazette : choisit une phrase dans data/news.json et y met les noms.

const VOWELS: String = "AEIOUYÉÈÊËÀÂÎÏÔÖÛÜ"


## Titre et texte d'une nouvelle. pick choisit parmi les phrases ; words.line l'impose.
static func article(key: String, pick: int, words: Dictionary) -> Dictionary:
	var kind: Dictionary = Data.news.kinds[key]
	var heads: Array = kind.heads
	var lines: Array = kind.lines
	return {"head": fill(heads[pick / 7 % heads.size()], words), "text": fill(lines[int(words.get("line", pick)) % lines.size()], words)}


## Récrit une nouvelle déjà parue dans la langue du jeu. Celles d'avant l'anglais n'ont que
## leur texte français : on y retrouve la phrase et ses mots.
static func retell(item: Dictionary) -> void:
	if not Data.news.kinds.has(item.kind) or not item.has("head"):
		return
	if not item.has("words"):
		_recover(item)
	if item.has("words"):
		item.merge(article(item.kind, item.pick, item.words), true)


static func _recover(item: Dictionary) -> void:
	var kind: Dictionary = Data.read("news", "fr").kinds[item.kind]
	for i in kind.lines.size():
		var words: Dictionary = {}
		if not unfill(kind.lines[i], item.text, words):
			continue
		for h in kind.heads.size():
			if unfill(kind.heads[h], item.head, words):
				item.merge({"pick": h * 7, "words": _typed(words).merged({"line": i})})
				return


## Rend leur sens aux mots lus dans une phrase française, voir say().
static func _typed(words: Dictionary) -> Dictionary:
	if words.has("of"):
		var book: Dictionary = Data.read("countries", "fr")
		var all: Array = ["du monde"] + (book.continents + book.countries).map(func(place: Dictionary) -> String: return place.of)
		words.of = {"belt": maxi(0, all.find(words.of))}
	if words.has("record"):
		words.record = {"record": Life.tally({"record": words.record})}
	if words.has("n"):
		words.n = int(words.n) if words.n.is_valid_int() else {"nth": int(words.n)}
	return words


## Un mot tel qu'il s'écrit : une ceinture, un rang et un bilan dépendent de la langue.
static func say(word: Variant) -> String:
	if not word is Dictionary:
		return str(word)
	if word.has("belt"):
		return Data.belt_of(word.belt)
	if word.has("nth"):
		return Lang.ordinal(word.nth, true)
	return Boxer.tally_text(word.record[0], word.record[1], word.record[2])


## Remplace {a}, {b}, {of}... et fait l'élision : « de Antoine » devient « d'Antoine ».
## {Of} met la majuscule, pour l'anglais.
static func fill(line: String, words: Dictionary) -> String:
	for key: String in words:
		var word: String = say(words[key])
		if Lang.code == "fr" and word != "" and VOWELS.contains(word[0].to_upper()):
			line = line.replace("de {%s}" % key, "d'{%s}" % key)
		line = line.replace("{%s}" % key, word).replace("{%s}" % Lang.cap(key), Lang.cap(word))
	return line


## L'inverse de fill, en français : retrouve dans text les mots du modèle line. Faux si text
## n'en vient pas.
static func unfill(line: String, text: String, words: Dictionary) -> bool:
	var pattern: String = "^"
	var known: Array[String] = []
	for part: String in line.split("{"):
		var key: String = part.get_slice("}", 0) if part.contains("}") else ""
		var after: String = part.get_slice("}", 1) if key != "" else part
		if key in known:
			pattern += "\\k<%s>" % key
		elif key != "":
			known.append(key)
			pattern += "(?<%s>.+?)" % key
		pattern += _escaped(after)
	var found: RegExMatch = RegEx.create_from_string(pattern.replace("de (?<", "(?:de |d')(?<") + "$").search(text)
	if found == null:
		return false
	for key in known:
		words[key] = found.get_string(key)
	return true


static func _escaped(text: String) -> String:
	for sign_: String in "\\.?*+()[]^$|":
		text = text.replace(sign_, "\\" + sign_)
	return text


## Rubrique : you, title, ring ou echo. Les anciennes sauvegardes ont d'autres genres.
static func rubric(item: Dictionary) -> String:
	if item.player or item.get("rival", false):
		return "you"
	if Data.news.kinds.has(item.kind):
		return Data.news.kinds[item.kind].rubric
	return "title" if item.kind == "title" else "ring"


## La nouvelle à mettre à la une : la plus forte des dernières semaines. Vide sans nouvelle.
static func front(news: Array[Dictionary], week: int) -> Dictionary:
	var best: Dictionary = {}
	var top: float = -INF
	for item in news:
		var ago: int = week - item.week
		if ago > int(Data.news.front_weeks) or not item.has("head"):
			continue
		var weight: float = Data.news.kinds[item.kind].weight * (1.0 - float(ago) / (Data.news.front_weeks + 1.0))
		if weight >= top:
			top = weight
			best = item
	return best
