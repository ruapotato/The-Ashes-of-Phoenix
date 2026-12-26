extends Node
## Rekindling, with real inputs: one thing held at a time, and what can be stood on while it lasts.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_rekindle.tscn -- play       (add "shots" with a window)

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


func _press(a: String) -> void:
	Input.action_press(a)
	await _frames(3)
	Input.action_release(a)
	await _frames(3)


func _put(p: Vector3, yaw: float) -> void:
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	rig.yaw = yaw
	rig.pitch = -0.15
	rig.global_position = p + Vector3(0, 1.35, 0)
	await _frames(20)


func _floor(size: Vector3, at: Vector3) -> void:
	var b := StaticBody3D.new()
	WorldProps.box(b, size, Vector3.ZERO, WorldProps.mat("old_stone"))
	b.position = at
	tank.add_child(b)


func _bridge(id: String, at: Vector3) -> Broken:
	var b := Broken.new(id)
	for k in 8:
		WorldProps.part(b.whole, MeshKit.round_box(Vector3(2.0, 0.3, 0.95), 0.06, 0.04, k), WorldProps.mat("stone"), Vector3(0, -0.15, -3.5 + k))
	WorldProps.collider(b.whole, Vector3(2.0, 0.3, 8.0), Vector3(0, -0.15, 0))
	b.centre = Vector3(0, 0, 0)
	b.position = at
	tank.add_child(b)
	return b


func _pillar(id: String, at: Vector3, keeps: bool = false) -> Broken:
	var b := Broken.new(id, keeps)
	for k in 5:
		WorldProps.part(b.whole, MeshKit.column([[0.0, 0.5, 0.5], [0.08, 0.44, 0.44], [0.72, 0.44, 0.44], [0.8, 0.5, 0.5]], 14), WorldProps.mat("stone"), Vector3(0, k * 0.8, 0))
	WorldProps.cyl(b.whole, 0.5, 4.0)
	for k2 in 4:
		WorldProps.part(b.ruin, MeshKit.blob(k2 + 3, 0.3, 1.4, 0.4), WorldProps.mat("stone"), Vector3(cos(k2 * 1.7) * 0.6, 0.1, sin(k2 * 1.7) * 0.6), Vector3.ONE * 0.35)
	b.position = at
	tank.add_child(b)
	return b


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
	_floor(Vector3(14, 1, 10), Vector3(0, -0.5, 9))
	_floor(Vector3(14, 1, 10), Vector3(0, -0.5, -9))
	_floor(Vector3(14, 1, 8), Vector3(0, -6.5, 0))
	var bridge := _bridge("t_bridge", Vector3(0, 0, 0))
	var pillar := _pillar("t_pillar", Vector3(4, 0, 8))
	var kept := _pillar("t_kept", Vector3(-4, 0, 8), true)
	await _put(Vector3(0, 0.2, 8), 0.0)

	await _press("rekindle")
	check("without the gift, nothing", not bridge.on)
	GameState.items["rekindle"] = true
	await _frames(20)
	GameState.clear_all_messages()
	await _frames(20)
	check("she sees what it was before she mends it", bridge._ghosts[0].visible and not bridge.on)
	if OS.get_cmdline_user_args().has("shots"):
		await _snap("ghost")
	await _press("rekindle")
	if OS.get_cmdline_user_args().has("shots"):
		await _frames(18)
		await _snap("mending")
	await _frames(70)
	check("the bridge is whole", bridge.on and not bridge.busy and Broken.held == bridge and bridge.whole.collision_layer == 1)
	if OS.get_cmdline_user_args().has("shots"):
		await _snap("whole")
		get_tree().quit()
		return
	Input.action_press("move_forward")
	await _frames(180)
	Input.action_release("move_forward")
	check("and she can walk over it", ember.global_position.z < -4.5 and ember.global_position.y > -0.2, "%s" % ember.global_position)

	await _put(Vector3(4, 0.2, 11), 0.0)
	await _press("rekindle")
	await _frames(70)
	check("mending the pillar lets the bridge fall", pillar.on and not bridge.on and bridge.whole.collision_layer == 0 and Broken.held == pillar)
	await _press("rekindle")
	await _frames(50)
	check("pressing again lets it go", not pillar.on and Broken.held == null)
	await _press("rekindle")
	await _frames(70)
	await _put(Vector3(-4, 0.2, 11), 0.0)
	await _press("rekindle")
	await _frames(70)
	check("a thing that keeps does not use her one hold", kept.on and pillar.on and Broken.held == pillar)

	# a pillar that comes together round her
	if pillar.on:
		pillar.crumble()
	await _frames(50)
	await _put(Vector3(4.0, 0.2, 8.0), 0.0)
	pillar.mend()
	await _frames(80)
	var off: float = Vector2(ember.global_position.x - 4.0, ember.global_position.z - 8.0).length()
	check("mended round her, it sets her down beside it", off > 0.7 and off < 2.5 and ember.is_on_floor(), "%.2f m off" % off)
	# caught out in the middle
	bridge.mend()
	await _frames(70)
	await _put(Vector3(0, 0.2, 0), PI)
	check("she stands on the bridge", ember.is_on_floor() and ember.global_position.y > -0.2)
	bridge.crumble()
	await _frames(60)
	check("and falls when it does", ember.global_position.y < -4.0)
	bridge.refuse = "Not that one."
	await _put(Vector3(0, 0.2, 8), 0.0)
	await _press("rekindle")
	check("some things say no", not bridge.on and GameState.message_text == "Not that one.")
	GameState.clear_all_messages()
	bridge.set_whole(true)
	check("a save puts it back silently", bridge.on and bridge.whole.collision_layer == 1 and Broken.held == bridge)
	keep.free()
	main.remove_child(tank)
	tank.free()
	check("leaving forgets what she held", Broken.held == null)
	print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


func _snap(n: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/rekindle_%s.png" % n)
