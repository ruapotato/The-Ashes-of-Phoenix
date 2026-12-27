extends Node
## Is it still the same fight? Plays one keeper against the same blind, repeating moves and prints everything that is felt:
## every change of state, every blow given and taken, where it stands. Two versions of its looks must print the same.
##   ./godot --headless --fixed-fps 60 --path . res://tools/fightlog.tscn -- play sentinel|stillwater|striker|brute
var hearts := 0
var hp := 0
var was := ""


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	seed(5)
	var ember: EmberPlayer = main.player
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true}
	GameState.max_hearts = 90
	GameState.heal_full()
	var floor_ := StaticBody3D.new()
	WorldProps.collider(floor_, Vector3(80, 1, 80), Vector3.ZERO)
	add_child(floor_)
	floor_.global_position = Vector3(0, 499.5, 0)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var b: CharacterBody3D
	if "stillwater" in args:
		b = ShrineWarden.new()
	elif "striker" in args:
		b = ForgeStriker.new()
	elif "brute" in args:
		b = Cinderling.new()
		(b as Cinderling).make_brute()
		(b as Cinderling)._rng.seed = 4
		(b as Cinderling)._hop = 0.6
	else:
		b = SanctumSentinel.new()
	b.position = Vector3(0, 500.1, -8)
	add_child(b)
	ember.global_position = Vector3(0, 500.1, 0)
	hearts = GameState.hearts
	hp = b.get("hp")
	for i in 3600:
		GameState.clear_all_messages()
		# round and round a small ring, jumping by the clock, cutting by the clock
		ember.global_position = Vector3(sin(i * 0.004) * 2.6, ember.global_position.y, cos(i * 0.004) * 2.6)
		if ember.global_position.y < 499.0:
			ember.global_position.y = 500.1
		ember.velocity = Vector3(0, ember.velocity.y, 0)
		if i % 97 == 0 and ember.is_on_floor():
			ember.velocity.y = 7.0
		if not is_instance_valid(b) or b.is_queued_for_deletion():
			print("%d gone" % i)
			break
		if i % 41 == 0 and b.global_position.distance_to(ember.global_position) < 3.4:
			if b is ShrineWarden and i % 3 == 0:
				b.call("on_flare", b.global_position + Vector3(0, 1.8, 0))
			b.call("take_hit", ember, 1)
		await get_tree().physics_frame
		if not is_instance_valid(b):
			print("%d gone" % i)
			break
		var st: String = str(b.get("_state")) if b.get("_state") != null else str(b.is_on_floor())
		if st != was or GameState.hearts != hearts or int(b.get("hp")) != hp or i % 300 == 0:
			was = st
			hearts = GameState.hearts
			hp = b.get("hp")
			print("%d %s hearts %d hp %d at %.3f %.3f %.3f" % [i, st, hearts, hp, b.global_position.x, b.global_position.y, b.global_position.z])
	get_tree().quit()
