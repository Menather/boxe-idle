extends SceneTree
## Joueur automatique sur des carrières entières :
## godot --headless --path . --script res://tools/sim_careers.gd -- mondes=2 graine=1 lignee=2 attention=1 [proto]
## lignee : nombre de carrières successives dans chaque monde, avec l'héritage.


func _initialize() -> void:
	var o: Dictionary = {"mondes": 2, "graine": 1, "lignee": 2, "attention": 1}
	var proto: bool = false
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			o[arg.get_slice("=", 0)] = int(arg.get_slice("=", 1))
		proto = proto or arg == "proto"
	for n in int(o.mondes):
		var world: World = World.new()
		world.setup(o.graine * 100 + n)
		for i in int(Data.balance.world.burn_in_years) * 52:
			world.tick()
		var coach: float = 0.0
		var past: Array = []
		for generation in int(o.lignee):
			var identity: Dictionary = {"first_name": "Test", "last_name": "Automatique", "style": world.rng.randi() % 4,
				"country": world.rng.randi() % Data.countries.size()}
			var career: Career = Career.start(world, identity, proto, coach, past)
			var bot: Bot = Bot.new()
			bot.attention = o.attention
			var m: Dictionary = bot.play_career(career)
			var end: Dictionary = career.retire()
			coach = end.coach
			past = end.lineage
			m.generation = generation + 1
			print("CARRIERE ", JSON.stringify(m))
	quit()
