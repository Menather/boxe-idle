class_name Sound
extends Node
## Tout le son du jeu : musique, bruitages, ambiance de salle et réglages.
## On l'appelle de partout par ses fonctions statiques ; sans nœud (tests), elles ne font rien.
## Sons, niveaux, cadences et playlists sont dans data/sounds.json, les fichiers dans assets/audio/.
##
## Musique et foule sont demandées à chaque image : dès qu'on ne les demande plus, elles s'éteignent.

const BUSES: Array[String] = ["music", "effects", "training"]
## Les curseurs des réglages. Celui des effets règle aussi les bruits d'entraînement.
const KNOBS: Array[String] = ["music", "effects"]

static var data: Dictionary = Data._load("sounds")
static var path: String = "user://reglages.cfg"
## Derniers sons joués, pour les tests et les outils.
static var history: PackedStringArray = []
static var _node: Sound

var volumes: Dictionary = {}
var muted: bool = false
## Continuer à jouer quand la fenêtre n'est plus au premier plan.
var background: bool = false

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _last: Dictionary = {}
var _jingle: AudioStreamPlayer
var _crowd: AudioStreamPlayer
var _crowd_wish: float = 0.0
## Deux platines, pour passer d'un morceau à l'autre en fondu.
var _decks: Array[AudioStreamPlayer] = []
var _deck: int = 0
var _wish: String = ""
var _wish_db: float = 0.0
var _mood: String = ""
var _settling: float = 0.0
var _track: String = ""
## Temps écoulé dans le morceau, et où reprendre chacun.
var _played: float = 0.0
var _resume: Dictionary = {}
var _duck: float = 1.0
var _away: bool = false


static func start(host: Node) -> void:
	if _node == null:
		_node = Sound.new()
		host.add_child(_node)


static func node() -> Sound:
	return _node


## Joue un son. Le même son ne se répète pas plus vite que son `gap`.
static func play(id: String, db: float = 0.0) -> void:
	if _node != null:
		_node._play(id, db)


## Ambiance voulue en ce moment, « camp_2 » ou « combat ». Vide : silence.
static func mood(id: String, db: float = 0.0) -> void:
	if _node != null:
		_node._wish = id
		_node._wish_db = db


## Foule présente en ce moment, de 0 à 1.
static func crowd(level: float) -> void:
	if _node != null:
		_node._crowd_wish = clampf(level, 0.0, 1.0)


## Bruits d'un entraînement ou d'un travail entre deux instants de son animation.
static func training(stat: String, tier: int, from: float, to: float) -> void:
	if _node == null:
		return
	for beat: Dictionary in data.training[stat][tier]:
		var turn: int = floori(to * beat.rate - beat.at)
		if turn == floori(from * beat.rate - beat.at):
			continue
		if not beat.has("every") or float(posmod(turn, int(beat.every))) in beat.on:
			play(beat.sound)


static func training_id(stat: String, tier: int) -> int:
	return tier if stat == "travail" else tier - 1


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for id in BUSES:
		if AudioServer.get_bus_index(id) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, id)
	_load_settings()
	for i in int(data.voices):
		_voices.append(_player("effects"))
	_jingle = _player("music")
	_crowd = _player("effects")
	_crowd.stream = _stream("foule")
	for i in 2:
		_decks.append(_player("music"))
	# Tous les boutons du jeu cliquent, d'où qu'ils viennent.
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is BaseButton:
			n.pressed.connect(_play.bind("clic", 0.0)))


func _exit_tree() -> void:
	if _node == self:
		_node = null


func _player(bus: String) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _stream(file: String) -> AudioStream:
	if not _streams.has(file):
		var music: String = "res://assets/audio/%s.ogg" % file
		var stream: AudioStream = load(music if ResourceLoader.exists(music) else "res://assets/audio/%s.wav" % file)
		if stream is AudioStreamWAV and file == "foule":
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
		_streams[file] = stream
	return _streams[file]


func _play(id: String, db: float) -> void:
	var s: Dictionary = data.sound_defaults.merged(data.sounds[id], true)
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last.get(id, -99.0) < s.gap:
		return
	_last[id] = now
	history.append(id)
	if history.size() > 2000:
		history = history.slice(1000)
	var p: AudioStreamPlayer = _jingle if s.bus == "music" else _free_voice()
	p.stream = _stream(s.get("file", id))
	p.bus = s.bus
	p.volume_db = s.db + db
	p.pitch_scale = 1.0 + randf_range(-s.pitch, s.pitch)
	p.play()


## Une voix libre, sinon la plus ancienne.
func _free_voice() -> AudioStreamPlayer:
	var pick: int = 0
	for i in _voices.size():
		if not _voices[i].playing:
			pick = i
			break
	var p: AudioStreamPlayer = _voices.pop_at(pick)
	_voices.append(p)
	return p


# --- Musique et foule --------------------------------------------------------

func _process(delta: float) -> void:
	_follow_mood(delta)
	var step: float = delta / float(data.fade_seconds)
	_duck = move_toward(_duck, float(data.ducked) if _jingle.playing else 1.0, step * 2.0)
	for i in 2:
		var on: bool = i == _deck and _track != ""
		var level: float = move_toward(_decks[i].get_meta("level", 0.0), 1.0 if on else 0.0, step)
		_decks[i].set_meta("level", level)
		if level > 0.0:
			_decks[i].volume_linear = level * _duck * db_to_linear(_wish_db)
		elif _decks[i].playing and not on:
			_decks[i].stop()
	var crowd_level: float = move_toward(_crowd.get_meta("level", 0.0), _crowd_wish, delta * 1.5)
	_crowd.set_meta("level", crowd_level)
	_crowd.volume_linear = crowd_level * db_to_linear(data.fight.crowd_db)
	if crowd_level > 0.0 and not _crowd.playing:
		_crowd.play()
	elif crowd_level <= 0.0 and _crowd.playing:
		_crowd.stop()
	_wish = ""
	_crowd_wish = 0.0


func _follow_mood(delta: float) -> void:
	if _track != "":
		_played += delta
	if _wish == _mood:
		_settling = 0.0
		var length: float = _stream(_track).get_length() if _track != "" else 0.0
		if _track != "" and _played > length * float(data.repeats):
			var list: Array = data.moods[_mood]
			if list.size() > 1:
				# Un long séjour au camp fait tourner les morceaux débloqués.
				_change(list[(list.find(_track) + 1) % list.size()], 0.0)
			else:
				_played = fmod(_played, length)
		return
	# D'un entraînement à l'autre, ou en travaillant à ×300, on ne change pas de disque à chaque instant.
	_settling += delta
	if _mood.begins_with("camp") or _mood == "travail":
		if (_wish.begins_with("camp") or _wish == "travail") and _settling < float(data.settle_seconds):
			return
	_mood = _wish
	_settling = 0.0
	var next: String = data.moods[_mood][0] if _mood != "" else ""
	if next != _track:
		_change(next, _resume.get(next, 0.0))


func _change(next: String, from: float) -> void:
	if _track != "":
		_resume[_track] = fmod(_played, _stream(_track).get_length())
	_track = next
	_played = from
	_deck = 1 - _deck
	if next == "":
		return
	var stream: AudioStreamOggVorbis = _stream(next)
	stream.loop = true
	_decks[_deck].stream = stream
	_decks[_deck].volume_linear = 0.0
	_decks[_deck].set_meta("level", 0.0)
	_decks[_deck].play(from)


# --- Réglages ----------------------------------------------------------------

func set_volume(bus: String, value: float) -> void:
	volumes[bus] = clampf(value, 0.0, 1.0)
	if bus == "effects":
		volumes.training = volumes.effects
	_apply()


## Ce que montre un curseur. Qui avait deux réglages différents avant la 1.6 les garde tant qu'il n'y
## touche pas : on montre le plus fort, pour que tout à gauche coupe vraiment tout.
func knob(bus: String) -> float:
	return maxf(volumes.effects, volumes.training) if bus == "effects" else volumes[bus]


func set_muted(on: bool) -> void:
	muted = on
	_apply()
	save_settings()


func set_background(on: bool) -> void:
	background = on
	save_settings()


func _apply() -> void:
	AudioServer.set_bus_mute(0, muted or (_away and not background))
	for id in BUSES:
		var bus: int = AudioServer.get_bus_index(id)
		# Au carré : l'oreille entre mieux une progression régulière.
		AudioServer.set_bus_volume_linear(bus, volumes[id] * volumes[id])
		AudioServer.set_bus_mute(bus, volumes[id] <= 0.0)


func _load_settings() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.load(path)
	for id in BUSES:
		volumes[id] = clampf(float(file.get_value("son", id, data.volumes[id])), 0.0, 1.0)
	muted = bool(file.get_value("son", "muted", false))
	background = bool(file.get_value("son", "background", false))
	_apply()


func save_settings() -> void:
	var file: ConfigFile = ConfigFile.new()
	for id in BUSES:
		file.set_value("son", id, volumes[id])
	file.set_value("son", "muted", muted)
	file.set_value("son", "background", background)
	file.save(path)


func _set_away(on: bool) -> void:
	if _away != on:
		_away = on
		_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_set_away(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_set_away(false)


## Un navigateur peut oublier de dire que le jeu est revenu devant : un clic le prouve.
func _input(event: InputEvent) -> void:
	if _away and (event is InputEventMouseButton or event is InputEventKey):
		_set_away(false)
