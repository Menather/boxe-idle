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


## Remplace {a}, {b}, {of}... et fait l'élision : « de Antoine » devient « d'Antoine ».
static func fill(line: String, words: Dictionary) -> String:
	for key: String in words:
		var word: String = str(words[key])
		if word != "" and VOWELS.contains(word[0].to_upper()):
			line = line.replace("de {%s}" % key, "d'{%s}" % key)
		line = line.replace("{%s}" % key, word)
	return line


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
