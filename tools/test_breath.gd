extends Node
## The Second Breath, with real inputs: healing, raising the fallen, what they do, and what they weigh.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_breath.tscn -- play       ("shots" with a window)

var fails := 0
var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var tank: Node3D


class Tank extends Node3D:
	var mood := "day"


func check(name_: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name_ + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func _frames(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func _press(a: String, hold: int = 3) -> void:
	Input.action_press(a)
	await _frames(hold)
	Input.action_release(a)
	await _frames(3)


func _put(p: Vector3) -> void:
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	await _frames(12)


func _foe(n: Node3D, at: Vector3) -> Node3D:
	n.position = at
	tank.add_child(n)
	return n


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(40)
	ember = main.player
	rig = main.rig
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	tank = Tank.new()
	var keep: Node3D = main.area
	main.remove_child(keep)
	main.area = tank
	main.add_child(tank)
	var b := StaticBody3D.new()
	WorldProps.box(b, Vector3(60, 1, 60), Vector3(0, -0.5, 0), WorldProps.mat("old_stone"))
	tank.add_child(b)
	await _put(Vector3(0, 0.2, 0))
	GameState.max_hearts = 6
	GameState.hearts = 1
	await _press("breath")
	check("without the gift, nothing", GameState.hearts == 1)
	GameState.items = {"emberblade": true, "wand": true, "breath": true}
	await _frames(3)
	GameState.clear_all_messages()
	await _press("breath")
	check("a tap heals three hearts, and spends the breath", GameState.hearts == 4 and ember.breath_left < 0.1)
	await _press("breath")
	check("not twice running", GameState.hearts == 4)
	ember._invuln = 1e6
	for i in 3:
		var f: Node3D = _foe(Cinderling.new(), Vector3(4.0 + i, 0.3, 3.0))
		await _frames(20)
		f.call("take_hit", ember, 9)
		await _frames(15)
	check("three foes put down fill it again", ember.breath_left >= 1.0, "%.2f" % ember.breath_left)
	check("and each leaves something", get_tree().get_nodes_in_group("remains").size() == 3, "%d" % get_tree().get_nodes_in_group("remains").size())
	await _put(Vector3(-4, 0.2, -2))
	await _press("breath", 40)
	check("too far off: nobody to raise", ember.raised == null and ember.breath_left >= 1.0)
	await _put(Vector3(3.6, 0.2, 1.6))
	await _press("breath", 40)
	await _frames(60)
	check("held beside one, it gets up", ember.raised != null and is_instance_valid(ember.raised) and get_tree().get_nodes_in_group("raised").size() == 1)
	if OS.get_cmdline_user_args().has("shots"):
		rig.yaw = PI
		rig.pitch = -0.25
		await _put(Vector3(3.0, 0.2, 0.2))
		await _frames(40)
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screens/breath_raised.png")
	var r: Raised = ember.raised
	await _put(Vector3(-8, 0.2, -6))
	await _frames(200)
	check("it keeps by her", r.global_position.distance_to(ember.global_position) < 3.5, "%.1f m" % r.global_position.distance_to(ember.global_position))
	var enemy := FoeTwigling.pack(tank, Vector3(-8, 0.1, 1), 2)[0]
	var hp0: int = enemy.hp
	await _frames(420)
	check("it goes for whatever is near her", r.struck > 0, "%d blows" % r.struck)
	check("and does harm", not is_instance_valid(enemy) or enemy.hp < hp0 or r.struck >= 2)
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	await _frames(10)
	if not is_instance_valid(r) or not r.is_in_group("raised"):
		ember.breath_left = 1.0
		var lay := Remains.new(Remains.likeness(Cinderling.new()))
		lay.position = ember.global_position + Vector3(1.5, 0, 0)
		tank.add_child(lay)
		await _press("breath", 40)
		await _frames(50)
		r = ember.raised
	var plate := EggPlate.new(1.0)
	plate.position = Vector3(10, 0, 10)
	tank.add_child(plate)
	r.life = 40.0
	r.global_position = Vector3(10, 0.2, 10)
	await _press("breath", 40)
	check("held again, it stays", r.staying)
	r.global_position = Vector3(10, 0.2, 10)
	await _put(Vector3(0, 0.2, 0))
	await _frames(60)
	check("and its weight holds a plate", plate.down and r.global_position.distance_to(plate.global_position) < 0.8)
	r.life = 0.2
	await _frames(80)
	check("spent, it falls in, and the plate comes up", not is_instance_valid(r) and not plate.down)
	var old := Remains.of(FoeDoorman.new())
	old.lasting = true
	old.position = Vector3(2, 0, 0)
	tank.add_child(old)
	for i in 2:
		ember.breath_left = 1.0
		await _put(Vector3(0, 0.2, 0))
		await _press("breath", 40)
		await _frames(50)
		var up: Raised = ember.raised
		check("one laid down by a place rises%s" % (" again" if i == 1 else ""), up != null and is_instance_valid(up) and not old._heap.visible)
		if i == 0 and OS.get_cmdline_user_args().has("shots"):
			for k in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://screens/breath_doorman.png")
		if up != null:
			up.let_go()
		await _frames(60)
	# (merging once dropped every crystal in the game without a word)
	var holder := Node3D.new()
	var gold := WorldProps.mat("gold")
	WorldProps.part(holder, MeshKit.ring(1, 1, Vector2(0.1, 0.1), 12, 5), gold)
	WorldProps.part(holder, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), gold)
	var want := 0
	for c in holder.get_children():
		want += (c as MeshInstance3D).mesh.get_faces().size()
	WorldProps.bake(holder)
	check("merging loses nothing", holder.get_child_count() == 1 and (holder.get_child(0) as MeshInstance3D).mesh.get_faces().size() == want)
	holder.free()
	keep.free()
	print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))
