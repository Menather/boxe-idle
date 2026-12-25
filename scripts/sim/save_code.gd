class_name SaveCode
extends RefCounted
## Une partie entière en un code à copier, pour changer d'appareil ou la mettre à l'abri.
##
## Le code part de Career.to_dict() : un champ ajouté à la sauvegarde voyage donc sans rien
## écrire ici. Le monde et les carnets sont tassés, pour qu'un message WhatsApp (65 536
## lettres) suffise. Les boxeurs que le joueur connaît (croisés, à l'affiche, invités) passent
## en entier ; les autres gardent nom, pays, âge, palmarès, niveau, ceinture et place exacte
## au classement. Leur style, leur surnom et leur forme du moment, jamais vus, sont retirés au sort.

enum {OK_, NOT_A_CODE, DAMAGED, TOO_RECENT}

## Ce qui entoure le code, pour le retrouver au milieu d'un message.
const HEAD: String = "ROUND"
const TAIL: String = "KO"
const FORMAT: int = 1
const LIMIT: int = 16 * 1024 * 1024
## Colonnes d'un boxeur ordinaire, dans l'ordre d'écriture.
const COLUMNS: Array[String] = ["country", "first", "last", "band", "birth", "points", "wins", "losses", "kos"]
## L'âge voyage au semestre près.
const AGE_STEP: int = 26
## Règnes gardés par ceinture : celles que le joueur peut viser, puis celles des autres.
const NEAR_REIGNS: int = 20
const FAR_REIGNS: int = 1
const NEWS_KEPT: int = 40
const AWARDS_KEPT: int = 10
## Ce que contient une ligne de carnet ; une ligne plus riche voyage telle quelle.
const JOURNAL_LISTS: Array[String] = ["milestones", "events"]
const LINE_KEYS: Array[String] = ["id", "art", "week", "age", "words", "title", "text"]


static func write(data: Dictionary) -> String:
	var packed: Dictionary = data.duplicate()
	packed.world = _pack_world(data)
	packed.journal = _pack_journal(data.journal)
	packed.lineage = data.lineage.map(func(entry: Dictionary) -> Dictionary:
		return entry.merged({"journal": _pack_journal(entry.journal)}, true) if entry.has("journal") else entry)
	var raw: PackedByteArray = var_to_bytes(packed)
	var body: PackedByteArray = []
	body.resize(8)
	body.encode_u32(0, raw.size())
	body.append_array(raw.compress(FileAccess.COMPRESSION_ZSTD))
	body.encode_u32(4, _sum(body))
	return "%s%d-%s-%s" % [HEAD, FORMAT, Marshalls.raw_to_base64(body), TAIL]


## Renvoie {error, data} ; data est vide en cas d'erreur. Le code peut être entouré de texte,
## coupé en lignes ou cité dans un courriel.
static func read(text: String) -> Dictionary:
	# Une citation de courriel ajoute « > » au début des lignes.
	text = RegEx.create_from_string("[\\s>\\x{200B}\\x{FEFF}]+").sub(text, "", true)
	var found: RegExMatch = RegEx.create_from_string(HEAD + "(\\d+)-([A-Za-z0-9+/=]*)(-" + TAIL + ")?").search(text)
	if found == null:
		return _refuse(NOT_A_CODE)
	if int(found.get_string(1)) > FORMAT:
		return _refuse(TOO_RECENT)
	if found.get_string(3) == "" or found.get_string(2).length() % 4 != 0:
		return _refuse(DAMAGED)
	var body: PackedByteArray = Marshalls.base64_to_raw(found.get_string(2))
	if body.size() <= 8 or body.decode_u32(4) != _sum(body) or body.decode_u32(0) > LIMIT:
		return _refuse(DAMAGED)
	var data: Variant = bytes_to_var(body.slice(8).decompress(body.decode_u32(0), FileAccess.COMPRESSION_ZSTD))
	if not data is Dictionary or not data.has("world"):
		return _refuse(DAMAGED)
	if data.get("version", 0) != Career.SAVE_VERSION:
		return _refuse(TOO_RECENT)
	data.world = _unpack_world(data.world)
	data.journal = _unpack_journal(data.journal)
	for entry: Dictionary in data.lineage:
		if entry.has("journal"):
			entry.journal = _unpack_journal(entry.journal)
	return {"error": OK_, "data": data}


static func _refuse(error: int) -> Dictionary:
	return {"error": error, "data": {}}


## Somme de contrôle de la taille et du contenu : une lettre perdue se voit.
static func _sum(body: PackedByteArray) -> int:
	var hashing: HashingContext = HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(body.slice(0, 4))
	hashing.update(body.slice(8))
	return hashing.finish().decode_u32(0)


# --- Textes ------------------------------------------------------------------

## Un carnet sans ses phrases, que Life.retell récrit : numéros, dates et noms cités. Tel
## quel si une ligne ne sait pas se récrire.
static func _pack_journal(lines: Array) -> Variant:
	var ids: Array = []
	var names: Array = []
	var bytes: PackedByteArray = []
	var week: int = 0
	for line: Dictionary in lines:
		if not line.has("words") or Life._entry(Data.life, JOURNAL_LISTS, line.id).is_empty() or line.week < week or not line.keys().all(func(k: String) -> bool: return k in LINE_KEYS):
			return lines
		if not line.id in ids:
			ids.append(line.id)
		for value: int in [ids.find(line.id), line.week - week, line.age]:
			_push(bytes, value)
		for key: String in ["rival", "coach"]:
			if not line.words[key] in names:
				names.append(line.words[key])
			_push(bytes, names.find(line.words[key]))
		week = line.week
	return {"ids": ids, "names": names, "lines": bytes}


static func _unpack_journal(packed: Variant) -> Array:
	if packed is Array:
		return packed
	var n: PackedInt32Array = _numbers(packed.lines)
	var lines: Array = []
	var week: int = 0
	for i in range(0, n.size(), 5):
		week += n[i + 1]
		var entry: Dictionary = Life._entry(Data.life, JOURNAL_LISTS, packed.ids[n[i]])
		if entry.is_empty():
			continue
		lines.append({"id": entry.id, "art": entry.art, "week": week, "age": n[i + 2],
			"words": {"rival": packed.names[n[i + 3]], "coach": packed.names[n[i + 4]]}, "title": "", "text": ""})
	return lines


static func _strip_news(item: Dictionary) -> Dictionary:
	if not item.has("words") or not Data.news.kinds.has(item.kind):
		return item
	return item.merged({"head": "", "text": ""}, true)


# --- Monde -------------------------------------------------------------------

static func _pack_world(data: Dictionary) -> Dictionary:
	var world: Dictionary = data.world.duplicate()
	var known: Dictionary = data.met.duplicate()
	for offer: Dictionary in data.offers + ([data.bout.offer] if not data.get("bout", {}).is_empty() else []):
		if not offer.fair:
			known[offer.boxer] = true
	var pools: Dictionary = {}
	for list: String in Data.names.pools:
		pools[list] = [_places(Data.names.pools[list].first), _places(Data.names.pools[list].last)]
	var full: Array = []
	var crowd: Array[Boxer] = []
	var home: int = 0
	for a: Array in world.boxers:
		var b: Boxer = Boxer.from_array(a)
		if b.is_player:
			home = b.country
		if b.is_player or known.has(b.id) or not _fits(b, world.week, pools):
			full.append(a)
		else:
			crowd.append(b)
	# Du dernier au premier du classement : chaque écart de points est petit, et l'ordre
	# d'arrivée départage les ex æquo comme avant (World._rebuild_rankings).
	var order: PackedInt64Array = []
	for i in crowd.size():
		order.append(int(crowd[i].points * 100.0) << 16 | i)
	order.sort()
	var columns: Dictionary = {}
	for name_ in COLUMNS:
		columns[name_] = PackedByteArray()
	var ids: Dictionary = {}
	var points: int = 0
	for key in order:
		var b: Boxer = crowd[key & 0xFFFF]
		ids[b.id] = world.next_id + ids.size()
		var pool: Array = pools[Data.countries[b.country].names]
		var row: Array = [b.country, pool[0][b.first_name], pool[1][b.last_name], roundi(b.low(0)), (world.week - b.birth_week) / AGE_STEP,
			(key >> 16) - points, b.wins, b.losses, b.kos]
		points = key >> 16
		for c in COLUMNS.size():
			_push(columns[COLUMNS[c]], row[c])
	world.boxers = full
	world.crowd = columns
	world.belts = _pack_belts(world.belts, ids)
	world.history = _pack_history(world.history, home)
	world.news = world.news.slice(-NEWS_KEPT).map(func(item: Dictionary) -> Dictionary:
		return _strip_news(item).merged({"who": ids.get(item.who, item.who)} if item.has("who") else {}, true))
	var from: int = world.awards.size() - AWARDS_KEPT
	world.awards = range(world.awards.size()).filter(func(i: int) -> bool: return i >= from or world.awards[i].player).map(func(i: int) -> Dictionary: return world.awards[i])
	return world


## Un boxeur ordinaire. Un invité, ou un nom d'une ancienne liste, passe en entier.
static func _fits(b: Boxer, week: int, pools: Dictionary) -> bool:
	var pool: Array = pools[Data.countries[b.country].names]
	return pool[0].has(b.first_name) and pool[1].has(b.last_name) and b.low(0) >= 0.0 and b.birth_week <= week


static func _unpack_world(packed: Dictionary) -> Dictionary:
	var world: Dictionary = packed.duplicate()
	world.erase("crowd")
	world.belts = _unpack_belts(packed.belts)
	world.history = _unpack_history(packed.history)
	var holding: Dictionary = {}
	for i in world.belts.size():
		if world.belts[i].holder >= 0:
			holding[world.belts[i].holder] = i
	var columns: Array = COLUMNS.map(func(name_: String) -> PackedInt32Array: return _numbers(packed.crowd[name_]))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([world.week, world.next_id])
	var points: int = 0
	for i in columns[0].size():
		var row: Dictionary = {}
		for c in COLUMNS.size():
			row[COLUMNS[c]] = columns[c][i]
		points += row.points
		row.points = points
		world.boxers.append(_unpack_boxer(world.next_id, row, world.week, holding.get(world.next_id, -1), rng))
		world.next_id += 1
	return world


static func _places(list: Array) -> Dictionary:
	var places: Dictionary = {}
	for i in list.size():
		places[list[i]] = i
	return places


static func _unpack_boxer(id: int, row: Dictionary, week: int, belt: int, rng: RandomNumberGenerator) -> Array:
	var w: Dictionary = Data.balance.world
	var b: Boxer = Boxer.new()
	var pool: Dictionary = Data.names.pools[Data.countries[row.country].names]
	b.id = id
	b.country = row.country
	b.first_name = pool.first[row.first % pool.first.size()]
	b.last_name = pool.last[row.last % pool.last.size()]
	b.nickname = Data.names.nicknames[rng.randi() % Data.names.nicknames.size()]
	b.style = rng.randi() % Data.styles.size()
	b.birth_week = week - row.birth * AGE_STEP - rng.randi() % AGE_STEP
	b.points = (row.points + 0.5) / 100.0
	b.wins = row.wins
	b.losses = row.losses
	b.kos = row.kos
	b.next_fight = week + rng.randi_range(1, int(w.rest_weeks[1]))
	b.belt = belt
	# La popularité se déduit du rang, voir World.from_dict.
	b.reputation = -1.0
	b.retire_age = rng.randf_range(clampf(b.age(week), w.retire_age[0], w.retire_age[1]), w.retire_age[1])
	for i in Boxer.STAT_COUNT:
		b.caps[i] = row.band + w.stat_range
		b.stats[i] = row.band + rng.randf() * w.stat_range
	return b.to_array()


## Portée, pays et nom d'une ceinture se déduisent de sa place, voir World.belts.
static func _pack_belts(belts: Array, ids: Dictionary) -> PackedByteArray:
	var bytes: PackedByteArray = []
	for belt: Dictionary in belts:
		for value: int in [ids.get(belt.holder, belt.holder), belt.since, belt.defenses, belt.next]:
			_push(bytes, value + 1)
	return bytes


static func _unpack_belts(bytes: PackedByteArray) -> Array:
	var numbers: PackedInt32Array = _numbers(bytes)
	var belts: Array = []
	for i in numbers.size() / 4:
		var scope: String = "world" if i == 0 else ("continent" if i <= Data.continents.size() else "nation")
		belts.append({"scope": scope, "key": 0 if i == 0 else (i - 1 if scope == "continent" else i - 1 - Data.continents.size()),
			"name": "", "of": "", "holder": numbers[i * 4] - 1, "since": numbers[i * 4 + 1] - 1,
			"defenses": numbers[i * 4 + 2] - 1, "next": numbers[i * 4 + 3] - 1})
	return belts


## Les ceintures du monde, du continent et du pays du joueur gardent leurs règnes ; celles
## des autres, seulement les derniers.
static func _pack_history(history: Array, home: int) -> Dictionary:
	var near: Array[int] = [0, 1 + Data.continent_of[home], 1 + Data.continents.size() + home]
	var kept: Array = []
	var count: Dictionary = {}
	for i in range(history.size() - 1, -1, -1):
		var reign: Dictionary = history[i]
		count[reign.belt] = count.get(reign.belt, 0) + 1
		if reign.player or count[reign.belt] <= (NEAR_REIGNS if reign.belt in near else FAR_REIGNS):
			kept.append(reign)
	kept.reverse()
	var bytes: PackedByteArray = []
	for reign: Dictionary in kept:
		for value: int in [reign.belt, reign.id, reign.country, reign.from, reign.to - reign.from, reign.defenses, int(reign.player)]:
			_push(bytes, value)
	return {"names": "\n".join(kept.map(func(r: Dictionary) -> String: return r.name)), "numbers": bytes}


static func _unpack_history(packed: Dictionary) -> Array:
	var names: PackedStringArray = packed.names.split("\n")
	var n: PackedInt32Array = _numbers(packed.numbers)
	var history: Array = []
	for i in n.size() / 7:
		var at: int = i * 7
		history.append({"belt": n[at], "id": n[at + 1], "name": names[i], "country": n[at + 2], "from": n[at + 3],
			"to": n[at + 3] + n[at + 4], "defenses": n[at + 5], "player": n[at + 6] == 1})
	return history


# --- Nombres -----------------------------------------------------------------

## Écrit un nombre positif sur aussi peu d'octets que possible, sept bits à la fois.
static func _push(bytes: PackedByteArray, value: int) -> void:
	value = maxi(0, value)
	while value > 127:
		bytes.append(value & 127 | 128)
		value >>= 7
	bytes.append(value)


static func _numbers(bytes: PackedByteArray) -> PackedInt32Array:
	var numbers: PackedInt32Array = []
	var value: int = 0
	var shift: int = 0
	for byte in bytes:
		value |= (byte & 127) << shift
		shift += 7
		if byte < 128:
			numbers.append(value)
			value = 0
			shift = 0
	return numbers
