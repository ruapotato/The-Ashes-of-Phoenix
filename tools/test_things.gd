extends Node
## The things she touches: cages that break under blows, plants that can be cut, birds that can be picked up, foes that go to
## ash in one go, and clouds that keep out of the sun's shadow map. Real inputs throughout.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_things.tscn -- play [cage] [plants] [birds] [ash] [clouds]

var main: Node
var ember: EmberPlayer
var fails := 0


func check(what: String, ok: bool, more: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + what + ("" if more == "" else "   (%s)" % more))
	fails += 0 if ok else 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func press(act: String) -> void:
	Input.action_press(act)
	await frames(2)
	Input.action_release(act)
	await frames(1)


func read() -> String:
	var all := ""
	for i in 40:
		if GameState.message_text == "":
			break
		all += GameState.message_text + "\n"
		GameState.clear_message()
		await get_tree().process_frame
	return all


func put(at: Vector3, face: Vector3) -> void:
	ember.velocity = Vector3.ZERO
	ember.global_position = at
	ember.rotation.y = atan2(face.x - at.x, face.z - at.z)
	await frames(20)
	await read()


func fresh(area: String) -> void:
	GameState.new_game()
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	WorldLife.weather = "clear"
	WorldLife.weather_left = 9999.0
	GameState.items = {"emberblade": true, "wingshield": true}
	await main.goto(area, true)
	await frames(30)
	await read()


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(40)
	ember = main.player
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var parts: Array = ["cage", "plants", "birds", "ash", "clouds"]
	var asked: Array = parts.filter(func(p: String) -> bool: return args.has(p))
	for p: String in (parts if asked.is_empty() else asked):
		print("--- ", p)
		await call("_part_" + p)
	print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


func _village_cage() -> CagedPhoenix:
	for n in main.area.get_children():
		if n is CagedPhoenix:
			return n
	return null


func _part_cage() -> void:
	await fresh("village")
	var c: CagedPhoenix = _village_cage()
	var p: Vector3 = c.global_position
	# without a blade
	GameState.items = {}
	await put(p + Vector3(1.4, 0.2, 0.2), p)
	await frames(50)
	check("with bare hands she can only look at it", GameState.prompt_text == "Look at the cage", GameState.prompt_text)
	await press("interact")
	await read()
	check("...and it stays shut", c.hp == CagedPhoenix.STRENGTH and not GameState.flag("freed_village"))
	GameState.items = {"emberblade": true}
	await frames(60)
	check("with a sword there is nothing to press", not GameState.prompt_text.to_lower().contains("cage"), GameState.prompt_text)
	# three swings
	var bird: PhoenixModel = c._bird
	var swings := 0
	var dented: Array[int] = []
	while c.hp > 0 and swings < 6:
		await put(p + Vector3(1.4, 0.2, 0.2), p)
		await press("attack")
		await frames(30)
		swings += 1
		dented.append(c._dents.filter(func(d: Vector2) -> bool: return d.length() > 0.02).size())
	check("it takes three swings, and its bars bend", swings == 3 and dented[0] > 1, "%d swings, bent %s" % [swings, dented])
	check("the bird is out, and still there to be seen", is_instance_valid(bird) and c._bird == bird)
	check("nothing of the cage is in her way", c.collision_layer == 0 and c.get_children().filter(func(n: Node) -> bool: return n is CollisionShape3D).is_empty())
	await frames(110)
	check("a shard lies where the bird was sitting, and she has not got it yet", c.shard != null and c.shard.global_position.distance_to(p) < 0.3 and GameState.shards == 0)
	await frames(70)
	var said: String = await read()
	check("Flick says thank you, and nothing explains what she has just seen", GameState.flag("freed_village") and said.contains("Bramble") and not said.contains("cage"), said.left(60))
	await main.goto("field", true)
	await main.goto("village", true)
	c = _village_cage()
	check("left behind, it is still there when she comes back", c._bird == null and c.shard != null and GameState.shards == 0)
	await frames(50)
	await put(p + Vector3(1.8, 0.2, 0.0), p)
	main.rig.yaw = PI * 0.5
	Input.action_press("move_forward")
	await frames(20)
	said = await read()          # (the shard stops her for a word)
	await frames(40)
	Input.action_release("move_forward")
	check("she walks straight over where it stood", ember.global_position.x < p.x - 0.8 and absf(ember.global_position.y - main.area.height_at(ember.global_position.x, ember.global_position.z)) < 0.2, str(ember.global_position - p))
	check("and picks the shard up on the way, once", GameState.shards == 1 and said.count("EMBER SHARD") == 1, said.left(60))
	await frames(160)
	check("the wreck and the bird are gone", c._bird == null and c.find_children("*", "CageWreck", true, false).is_empty())
	await main.goto("field", true)
	await main.goto("village", true)
	check("and it is still broken when she comes back", _village_cage()._bird == null and _village_cage().get_child_count() == 0)
	# two leaps with the blade
	await fresh("village")
	c = _village_cage()
	var leaps := 0
	while c.hp > 0 and leaps < 4:
		await put(p + Vector3(2.2, 0.2, 0.0), p)
		Input.action_press("jump")
		await frames(12)
		Input.action_release("jump")
		await press("attack")
		await frames(50)
		leaps += 1
	check("a leap with the blade does the work of two", leaps == 2, "%d leaps" % leaps)
	# fire
	await fresh("village")
	c = _village_cage()
	GameState.items = {"emberblade": true, "wand": true}
	await put(p + Vector3(3.6, 0.2, 0.0), p)
	for k in 3:
		await press("flare")
		await frames(50)
	check("so do three bolts from the wand", c.hp <= 0, "hp %d" % c.hp)
	# called away before a word is said
	await fresh("village")
	c = _village_cage()
	c._free()
	await main.goto("field", true)
	await read()
	await main.goto("village", true)
	await put(p + Vector3(0.3, 0.2, 0.0), p)
	await frames(130)
	await read()
	check("leaving at once costs her nothing: the shard waits for her", GameState.flag("freed_village") and GameState.shards == 1 and not GameState.flag("left_village"), "%d" % GameState.shards)


func _part_plants() -> void:
	seed(5)
	for area: String in ["village", "hollow", "field"]:
		await fresh(area)
		var t: WorldTufts = main.area.find_children("*", "WorldTufts", true, false)[0]
		check("%s: there are plenty of them" % area, t.alive.count(true) > 60, "%d" % t.alive.count(true))
		var on_path := 0
		for s in t.spots:
			if main.area.has_method("path_at") and main.area.path_at(s.x, s.z) > 0.4:
				on_path += 1
		check("%s: none on the way" % area, on_path == 0, "%d" % on_path)
		var s0: Array = main.area.spawn_for("")
		var near := 1e9
		for i in t.spots.size():
			if t.alive[i]:
				near = minf(near, t.spots[i].distance_to(s0[0]))
		check("%s: some close to where she begins" % area, near > 1.2 and near < 20.0, "%.1f m" % near)
	await fresh("village")
	var v: WorldTufts = main.area.find_children("*", "WorldTufts", true, false)[0]
	for h: Array in Village.HUTS:
		var door := Vector2(float(h[0]) + sin(float(h[2])) * 4.2, float(h[1]) + cos(float(h[2])) * 4.2)
		for i in v.spots.size():
			if v.alive[i] and Vector2(v.spots[i].x, v.spots[i].z).distance_to(door) < 1.4:
				check("none on a doorstep", false, str(v.spots[i]))
	var one := 0
	while not v.alive[one]:
		one += 1
	var at: Vector3 = v.spots[one]
	await put(at + Vector3(0, 0.2, 1.1), at)
	check("she does not trip over them", ember.is_on_floor())
	await press("attack")
	await frames(24)
	check("a swing of the sword cuts one", not v.alive[one] and v.cut_count > 0)
	var had: int = v.alive.count(true)
	var stones := 0
	var hearts := 0
	for c in main.area.get_children():
		if c is Sunstone or c is HeartPickup:
			c.queue_free()
	await frames(2)
	for i in v.spots.size():
		if v.alive[i]:
			v._cut(i, v.spots[i])
	for c in main.area.get_children():
		stones += 1 if c is Sunstone and not c.is_queued_for_deletion() else 0
		hearts += 1 if c is HeartPickup and not c.is_queued_for_deletion() else 0
	check("about a third hide a sunstone, a few a heart", stones > had * 0.2 and stones < had * 0.5 and hearts > 0 and hearts < had * 0.2, "%d stones and %d hearts in %d" % [stones, hearts, had])
	await main.goto("field", true)
	await main.goto("village", true)
	await frames(10)
	v = main.area.find_children("*", "WorldTufts", true, false)[0]
	check("they have grown again when she comes back", v.alive.count(true) >= had, "%d" % v.alive.count(true))


func _bird() -> TruePhoenix:
	for n in get_tree().get_nodes_in_group("phoenix"):
		if (n as TruePhoenix)._use != null and not n.is_queued_for_deletion():
			return n
	return null


func _lift(b: TruePhoenix, where: Vector3) -> bool:
	await put(where + Vector3(0, 0.15, 0), where + Vector3(0, 0, -1))
	for k in 5:
		b.global_position = where + Vector3(0, 0.2, -1.2)
		b.velocity = Vector3.ZERO
		b._scare = 0.0
		b._timer = 1.0
		b._dir = Vector3.ZERO
		await frames(8)
		await read()
		if GameState.prompt_text == "Pick up":
			await press("interact")
			await frames(20)
		if ember.carried == b:
			return true
	return false


func _part_birds() -> void:
	await fresh("village")
	var open_: Vector3 = main.area.ground(-1.0, 14.0)
	var b: TruePhoenix = _bird()
	check("near a calm one there is a prompt, and she lifts it", await _lift(b, open_), GameState.prompt_text)
	check("...in both arms", b.global_position.distance_to(ember.global_position + Vector3(0, 0.95, 0)) < 0.6 and ember.model.anim._hug_w > 0.9)
	Input.action_press("block")
	await frames(10)
	check("no shield while she has it", not ember.guarding)
	Input.action_release("block")
	main.rig.yaw = 0.0
	Input.action_press("move_right")
	await frames(30)
	var pace: float = Vector2(ember.velocity.x, ember.velocity.z).length()
	Input.action_release("move_right")
	check("she walks slower", pace > 3.0 and pace < 4.4, "%.1f m/s" % pace)
	await frames(15)
	await press("interact")
	await frames(30)
	check("the same button sets it down", ember.carried == null and b.held_by == null and b.is_on_floor() and b.collision_layer != 0 and b.global_position.distance_to(ember.global_position) < 2.5, str(b.global_position - ember.global_position))
	check("lift it again", await _lift(b, open_))
	await press("attack")
	check("the sword's button throws it, and no sword is swung", ember.carried == null and ember._attack < 0.0 and b.velocity.length() > 2.0)
	await frames(150)
	check("...and it comes down unhurt, and nobody is angry", is_instance_valid(b) and b.is_on_floor() and not b.is_angry() and TruePhoenix.strikes == 0)
	# a fall
	var drops: Array[int] = []
	for with_it: bool in [false, true]:
		if with_it:
			await _lift(b, open_)
		ember.global_position = open_ + Vector3(0, 5.0, 0)
		ember.velocity = Vector3.ZERO
		var n := 0
		while n < 300:
			await get_tree().physics_frame
			n += 1
			if ember.is_on_floor() and n > 5:
				break
		drops.append(n)
	check("it bears her up for a moment", ember.carried == b and drops[1] > drops[0] + 25 and drops[1] < drops[0] + 110, "%s frames" % [drops])
	ember.hurt(1, ember.global_position + Vector3(0, 0, 1))
	await frames(3)
	check("struck, she drops it", ember.carried == null and b.held_by == null)
	await frames(90)
	await _lift(b, open_)
	ember.frozen = true
	await frames(3)
	ember.frozen = false
	check("a scene begins: she lets go", ember.carried == null)
	await frames(60)
	await _lift(b, open_)
	var pond := Vector3(Village.POND.x, VillageBuild.WATER_Y, Village.POND.y)
	ember.global_position = pond + Vector3(0, -1.0, 0)
	await frames(30)
	check("in the water too (if it is deep enough to swim)", ember.carried == null or not ember.swimming)
	if ember.carried != null:
		ember.carried.let_go()
	await frames(60)
	check("one more time", await _lift(b, open_))
	await main.goto("field", true)
	await frames(20)
	check("it does not come through a door", ember.carried == null and ember.model.anim.hug == 0.0)
	GameState.items = {"emberblade": true, "wingshield": true}
	await press("attack")
	check("...and her hands are her own again", ember._attack >= 0.0)
	await fresh("village")
	b = _bird()
	await _lift(b, open_)
	b.retaliate()
	await frames(3)
	check("an angry one is nobody's to hold", ember.carried == null)
	get_tree().call_group("phoenix", "forgive")


func _part_ash() -> void:
	await fresh("field")
	var at: Vector3 = main.area.ground(-58.0, 34.0)
	await put(at + Vector3(0, 0.2, 1.4), at)
	for id: String in ["cinderling", "thornback", "wisp", "moth"]:
		var f: Node3D = {"cinderling": Cinderling, "thornback": WorldThornback, "wisp": WorldWisp, "moth": Moth}[id].new()
		main.area.add_child(f)
		f.global_position = at + Vector3(0, 0.3 if not id in ["wisp", "moth"] else 1.2, 0)
		await frames(3)
		f.set("hp", 1)
		f.call("take_hit", ember, 2)
		var n := 0
		var bits := 0
		while n < 300 and not get_tree().get_nodes_in_group("falling").is_empty():
			await get_tree().physics_frame
			n += 1
			bits = maxi(bits, main.area.find_children("*", "WorldBreak", true, false).size())
		check("%s: a blow, and then ash, all in one" % id, n > 20 and n < 60 and bits == 0, "%.2f s" % (n / 60.0))
		ember._invuln = 0.0
		GameState.heal_full()


func _part_clouds() -> void:
	await fresh("field")
	var life: WorldLife = main.area.find_children("*", "WorldLife", true, false)[0]
	check("no cloud is in the sun's shadow map", life._clouds.all(func(c: GeometryInstance3D) -> bool: return c.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
	await frames(240)
	check("each lays a soft shade instead", life._shades.size() == life._clouds.size() and life._shades.all(func(d: Decal) -> bool: return d.visible))
	GameState.set_time(23.0)
	await frames(240)
	check("not at night", life._shades.all(func(d: Decal) -> bool: return not d.visible))
