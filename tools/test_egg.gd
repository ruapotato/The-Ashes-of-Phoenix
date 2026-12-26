extends Node
## The phoenix egg, with real inputs, in a bare room and in the open.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_egg.tscn -- play

var fails := 0
var main: Node
var ember: EmberPlayer


class Tank extends Node3D:
	var mood := "day"
	func water_level(p: Vector3) -> float:
		return 0.0 if p.x > 6.0 and p.x < 20.0 else -INF
	func current_at(_p: Vector3) -> Vector3:
		return Vector3(1.6, 0, 0)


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


func _put(p: Vector3, yaw: float = PI * 0.5) -> void:
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	ember.rotation.y = yaw
	await _frames(15)


func _egg() -> PhoenixEgg:
	return PhoenixEgg.out(get_tree())


func _box(root: Node3D, size: Vector3, at: Vector3, layer: int = 1) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	WorldProps.collider(b, size, Vector3.ZERO)
	b.position = at
	root.add_child(b)


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(40)
	ember = main.player
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	# a tank high above the village: a floor, a channel of water, a floor beyond a low gap
	var tank := Tank.new()
	tank.position = Vector3(0, 0, 0)
	var keep: Node3D = main.area
	keep.process_mode = Node.PROCESS_MODE_DISABLED
	main.remove_child(keep)
	main.area = tank
	main.add_child(tank)
	tank.add_to_group("swim_area")
	_box(tank, Vector3(16, 1, 12), Vector3(-2, -0.5, 0))
	_box(tank, Vector3(14, 1, 12), Vector3(13, -4.5, 0))
	_box(tank, Vector3(14, 1, 12), Vector3(27, -1.0, 0))
	_box(tank, Vector3(1, 6, 12), Vector3(14, 3.7, 0))          # a wall whose foot stops 0.7 m over the water
	_box(tank, Vector3(0.2, 4, 12), Vector3(-6, 2, 0), 4)       # bars
	await _put(Vector3(0, 0.2, 0))

	await _press("egg")
	check("no egg, no trick", _egg() == null)
	GameState.items["egg"] = true
	await _frames(3)
	GameState.clear_all_messages()
	await _press("egg")
	await _frames(10)
	check("she sets it down in front of her", _egg() != null and absf(_egg().global_position.x - 0.62) < 0.15 and _egg().is_on_floor(), "at %s" % (_egg().global_position if _egg() != null else Vector3.INF))
	await _press("egg")
	check("pressing again beside it picks it up", _egg() == null)

	await _press("egg")
	var plate := EggPlate.new(0.8, true)
	plate.position = Vector3(0.6, 0, 0)
	tank.add_child(plate)
	var target := FireTarget.new()
	target.position = Vector3(0.6, 0, 1.6)
	tank.add_child(target)
	await _put(Vector3(-4.5, 0.2, 0))
	check("its weight holds a plate down", plate.down)
	var where: Vector3 = _egg().global_position
	await _press("egg")
	await _frames(40)
	check("she burns up and hatches where it lay", ember.global_position.distance_to(where) < 0.7 and ember.model.visible and not ember.frozen, "%s" % ember.global_position)
	check("the egg is back in her bag and the plate is up", _egg() == null and not plate.down)
	check("the hatching lights what is near", target.lit)
	target.queue_free()

	await _put(Vector3(-4.5, 0.2, 0))
	await _press("egg")
	await _put(Vector3(2.0, 0.2, 0))
	await _press("egg", 45)
	await _frames(20)
	check("held, it comes home and she stays", _egg() == null and ember.global_position.distance_to(Vector3(2, 0, 0)) < 0.3)

	# adrift: under the wall and out at the far side
	await _put(Vector3(5.6, 0.2, 0))
	await _press("egg")
	if _egg().global_position.x < 6.1:
		_egg().global_position.x = 6.6
	await _frames(60)
	check("in the water it floats", _egg().afloat and absf(_egg().global_position.y + 0.24) < 0.15, "y %.2f" % _egg().global_position.y)
	await _put(Vector3(-2, 0.2, 0))
	await _frames(420)
	check("the current takes it under the wall", _egg() != null and _egg().global_position.x > 15.0, "x %.1f" % _egg().global_position.x)
	await _press("egg")
	await _frames(40)
	check("...and she hatches on the far side", ember.global_position.x > 15.0)

	await _put(Vector3(-4.6, 0.2, 0), -PI * 0.5)
	await _press("egg")
	check("it does not go through bars", _egg() != null and _egg().global_position.x > -5.95)
	_egg().global_position = Vector3(0, -40, 40)
	await _frames(5)
	check("lost over an edge, it is back in her bag", _egg() == null)
	GameState.clear_all_messages()

	# a lift
	await _put(Vector3(0, 0.2, 4))
	await _press("egg")
	var lift := AnimatableBody3D.new()
	WorldProps.collider(lift, Vector3(2, 0.4, 2), Vector3(0, -0.2, 0))
	lift.position = Vector3(3, 0.05, 4)
	tank.add_child(lift)
	_egg().global_position = Vector3(3, 0.15, 4)
	await _frames(10)
	for i in 180:
		lift.position.y += 0.03
		await get_tree().physics_frame
	check("a rising floor carries it", _egg().global_position.y > 5.0, "y %.2f" % _egg().global_position.y)
	await _press("egg")
	await _frames(40)
	check("...and she arrives on top", ember.global_position.y > 5.0)
	keep.free()
	print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))
