extends SceneTree
## Mesure le son du jeu en conditions réelles, sans haut-parleur : crête, niveau moyen, sons par seconde.
## godot --headless --path . --script res://tools/check_audio.gd -- [dossier] [scène...]
## Scènes : titre, camp, camp300, travail300, combat, stars. Chacune est aussi écrite en .wav.

const SCENES: Array[String] = ["titre", "camp", "camp300", "travail300", "combat", "stars"]
## Au-delà, le navigateur, qui n'a pas de limiteur, saturerait.
const CEILING_DB: float = -1.0

var main: Control
var capture: AudioEffectCapture
var folder: String = "build/audio"
var failures: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	SaveGame.path = "user://audio_%d.save" % OS.get_process_id()
	Sound.path = "user://audio_%d.cfg" % OS.get_process_id()
	_run(args.slice(1) if args.size() > 1 else PackedStringArray(SCENES))


func _run(scenes: PackedStringArray) -> void:
	seed(4)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	# Volumes à fond : le pire des cas.
	for bus in Sound.BUSES:
		Sound.node().set_volume(bus, 1.0)
	capture = AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0, capture)
	for scene in scenes:
		if scene != "titre" and main.career == null:
			var world: World = World.new()
			world.setup(3)
			for i in 60:
				world.tick()
			main._world = world
			main.start_career({"first_name": "Gaspard", "last_name": "Poulain", "country": 0, "style": 0, "look": {"hair": 1, "face": 0, "shorts": 1, "color": 0}})
			main.screen.close()
		await call("_" + scene)
	print("AUDIO %s" % ("OK" if failures == 0 else "KO"))
	quit(mini(failures, 1))


func _titre() -> void:
	await _measure("titre", 6.0)


func _camp() -> void:
	main.career.gear.fill(12)
	for stat in 3:
		main.career.train(stat * 2)
		main.show_camp()
		await _measure("camp_%s" % Data.stat_ids[stat * 2], 5.0)


func _camp300() -> void:
	main.show_camp()
	main.screen.speed = 300.0
	await _measure("camp300", 12.0, func() -> void:
		main.career.money = 1e6
		main.career.buy(randi() % 6))
	main.screen.speed = 1.0


func _travail300() -> void:
	main.show_camp()
	main.screen.speed = 300.0
	await _measure("travail300", 12.0, func() -> void:
		main.career.recovery = 0.0
		main.start_work())
	main.screen.speed = 1.0


func _combat() -> void:
	await _fight("combat", 5.0)


func _stars() -> void:
	await _fight("stars", 100.0)


## Un combat entier en vitesse ×2, puis son résumé.
func _fight(label: String, fame: float) -> void:
	var career: Career = main.career
	career.recovery = 0.0
	career.shift = 0.0
	career.player.reputation = fame
	career.refresh_offers()
	for offer: Dictionary in career.offers:
		offer.boxer.reputation = fame
	main.show_camp()
	main.start_fight(career.offers[0])
	if main.screen._versus != null:
		main.screen._versus.close()
	var view: FightView = main.screen._view
	view.speed = 2.0
	await _measure(label, 40.0, Callable(), func() -> bool: return view._done)
	await _measure(label + "_resume", 4.0)
	main.show_camp()


func _measure(label: String, seconds: float, each_frame: Callable = Callable(), until: Callable = Callable()) -> void:
	capture.clear_buffer()
	Sound.history.clear()
	var frames: PackedVector2Array = []
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < seconds * 1000.0 and not (until.is_valid() and until.call()):
		if each_frame.is_valid():
			each_frame.call()
		await process_frame
		frames.append_array(capture.get_buffer(capture.get_frames_available()))
	var peak: float = 0.0
	var power: float = 0.0
	var bytes: PackedByteArray = []
	bytes.resize(frames.size() * 4)
	for i in frames.size():
		var f: Vector2 = frames[i]
		peak = maxf(peak, maxf(absf(f.x), absf(f.y)))
		power += f.length_squared() * 0.5
		bytes.encode_s16(i * 4, int(clampf(f.x, -1, 1) * 32767))
		bytes.encode_s16(i * 4 + 2, int(clampf(f.y, -1, 1) * 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = int(AudioServer.get_mix_rate())
	wav.data = bytes
	wav.save_to_wav("%s/%s.wav" % [folder, label])
	var real: float = (Time.get_ticks_msec() - start) / 1000.0
	var peak_db: float = linear_to_db(peak)
	var ok: bool = peak_db < CEILING_DB and power > 0.0
	failures += 0 if ok else 1
	var counts: Dictionary = {}
	for id in Sound.history:
		counts[id] = counts.get(id, 0) + 1
	print("[%s] %s : %.1f s, crête %.1f dB, moyenne %.1f dB, %.1f sons par seconde, perte %d, %s" % ["ok" if ok else "ÉCHEC", label, real, peak_db,
		linear_to_db(sqrt(power / maxi(1, frames.size()))), Sound.history.size() / real, capture.get_discarded_frames(), counts])
