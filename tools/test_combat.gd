extends SceneTree
## Combat: the jump strike, shield hops, and the sword reaching low things on flat and sloping ground.
##   ./godot --headless --fixed-fps 60 -s tools/test_combat.gd -- play
## Everything is driven with real input actions on a bare floor built far above the village.
## (Run with -s there are no autoloads at compile time, so game classes are loaded by path and left untyped.)

const Y := 500.0

var fails := 0
var main: Node
var gs: Node
var ember: CharacterBody3D
var rig: Node3D
var arena: Node3D


## Something to hit that writes down what hit it.
class Dummy extends StaticBody3D:
	var hits: Array[int] = []

	func _init(height: float = 1.0, radius: float = 0.3) -> void:
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = radius
		cyl.height = height
		cs.shape = cyl
		cs.position.y = height * 0.5
		add_child(cs)

	func take_hit(_from: Node3D, dmg: int) -> void:
		hits.append(dmg)


func check(name: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func release_all() -> void:
	for a: String in ["move_forward", "move_back", "move_left", "move_right", "jump", "attack", "block"]:
		Input.action_release(a)


func tap(a: String) -> void:
	Input.action_press(a)
	await frames(2)
	Input.action_release(a)


## Stands her at a spot on the floor, facing yaw, with the camera behind her, and lets her settle.
func place(pos: Vector3, yaw: float = 0.0) -> void:
	release_all()
	gs.clear_all_messages()
	ember._end_moves()
	ember.frozen = false
	ember._invuln = 0.0
	ember._ignore_input = 0.0
	ember.global_position = pos
	ember.rotation.y = yaw
	ember.velocity = Vector3.ZERO
	rig.yaw = yaw + PI
	rig.pitch = -0.22
	rig.global_position = pos + Vector3(0, 1.35, 0)
	await frames(12)


func box(pos: Vector3, size: Vector3, tilt: float = 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	arena.add_child(b)
	b.global_position = pos
	b.rotation.x = tilt
	return b


## The height of the ground under a point.
func ground(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, Y + 20.0, z), Vector3(x, Y - 20.0, z), 1, [ember.get_rid()])
	var hit: Dictionary = root.world_3d.direct_space_state.intersect_ray(q)
	return (hit["position"] as Vector3).y if not hit.is_empty() else Y


## A cinderling that stands still (its own hopping is switched off) so that distances are exact.
func cinder(pos: Vector3) -> CharacterBody3D:
	var c: CharacterBody3D = (load("res://scripts/world/cinderling.gd") as GDScript).new()
	arena.add_child(c)
	c.global_position = pos
	c.set_physics_process(false)
	return c


func new_pot(pos: Vector3) -> Node3D:
	var p: Node3D = (load("res://scripts/world/pot.gd") as GDScript).new()
	arena.add_child(p)
	p.global_position = pos
	return p


func angle_off(a: float, b: float) -> float:
	return absf(angle_difference(a, b))


func alive(n: Variant) -> bool:
	return n != null and is_instance_valid(n) and not (n as Node).is_queued_for_deletion()


func _run() -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await frames(40)
	gs = root.get_node("GameState")
	ember = get_first_node_in_group("player") as CharacterBody3D
	rig = main.get("rig") as Node3D
	gs.clear_all_messages()
	gs.items["emberblade"] = true
	gs.items["wingshield"] = true
	arena = Node3D.new()
	root.add_child(arena)
	box(Vector3(0, Y - 0.5, 0), Vector3(60, 1, 60))
	# two ramps, well apart: a slight one and a steeper one (they rise toward -z)
	box(Vector3(100, Y, 0), Vector3(14, 1, 30), deg_to_rad(10.0))
	box(Vector3(140, Y, 0), Vector3(14, 1, 30), deg_to_rad(22.0))
	await frames(5)

	# ---------------------------------------------------------------- bindings
	var axes := {}
	var clash := ""
	for a: StringName in InputMap.get_actions():
		if str(a).begins_with("ui_"):
			continue
		for e: InputEvent in InputMap.action_get_events(a):
			var k := ""
			if e is InputEventJoypadMotion:
				k = "axis %d %+d" % [(e as InputEventJoypadMotion).axis, int(signf((e as InputEventJoypadMotion).axis_value))]
			elif e is InputEventJoypadButton:
				k = "button %d" % (e as InputEventJoypadButton).button_index
			elif e is InputEventKey:
				k = "key %d" % (e as InputEventKey).physical_keycode
			elif e is InputEventMouseButton:
				k = "mouse %d" % (e as InputEventMouseButton).button_index
			if k == "":
				continue
			if axes.has(k) and axes[k] != a:
				clash += "%s: %s/%s  " % [k, axes[k], a]
			axes[k] = a
	check("no key, button, trigger or stick direction does two things", clash == "", clash)
	var lt := ""
	for e: InputEvent in InputMap.action_get_events("block"):
		if e is InputEventJoypadButton:
			lt += "button %d " % (e as InputEventJoypadButton).button_index
		elif e is InputEventJoypadMotion:
			lt += "axis %d " % (e as InputEventJoypadMotion).axis
	check("the shield is still on RB and the left trigger", lt.contains("button %d" % JOY_BUTTON_RIGHT_SHOULDER) and lt.contains("axis %d" % JOY_AXIS_TRIGGER_LEFT), lt)
	check("there is no lock-on action", not InputMap.has_action("target"))

	# ---------------------------------------------------------------- the sword on low things, flat ground
	await place(Vector3(0, Y, 0), 0.0)
	var from := Vector3.ZERO
	var moved := Vector3.ZERO
	var pot: Node3D = new_pot(Vector3(0, Y, 1.5))
	await frames(3)
	await tap("attack")
	await frames(30)
	check("flat ground: one swing breaks a pot 1.5 m in front", not alive(pot))
	await place(Vector3(0, Y, 0), 0.0)
	var foe: CharacterBody3D = cinder(Vector3(0, Y, 1.6))
	await frames(3)
	await tap("attack")
	await frames(30)
	check("flat ground: one swing hits a cinderling for 1", alive(foe) and foe.hp == 1, "hp %s" % (str(foe.hp) if alive(foe) else "gone"))
	if alive(foe):
		foe.queue_free()
	await place(Vector3(0, Y, 0), 0.0)
	var stub := Dummy.new(0.15, 0.2)          # a stud on the floor, ankle high
	arena.add_child(stub)
	stub.global_position = Vector3(0.5, Y, 1.5)
	await frames(3)
	await tap("attack")
	await frames(30)
	check("flat ground: a 15 cm stud on the floor is struck, once, for 1", stub.hits == [1], str(stub.hits))
	stub.queue_free()

	# ---------------------------------------------------------------- ... and on slopes, both ways
	for ramp: Array in [[100.0, "a 10 degree slope"], [140.0, "a 22 degree slope"]]:
		var rx: float = ramp[0]
		for way: Array in [[0.0, "downhill"], [PI, "uphill"]]:
			var yaw: float = way[0]
			var fz: float = cos(yaw)
			await place(Vector3(rx, ground(rx, 0.0) + 0.05, 0.0), yaw)
			await frames(20)
			var ez: float = ember.global_position.z
			pot = new_pot(Vector3(rx - 0.4, ground(rx - 0.4, ez + fz * 1.5), ez + fz * 1.5))
			foe = cinder(Vector3(rx + 0.5, ground(rx + 0.5, ez + fz * 1.6), ez + fz * 1.6))
			var dy: float = pot.global_position.y - ember.global_position.y
			await frames(3)
			await tap("attack")
			await frames(30)
			var pot_ok: bool = not alive(pot)
			var foe_ok: bool = alive(foe) and foe.hp == 1
			check("%s, %s: one swing breaks the pot and hits the cinderling" % [ramp[1], way[1]], pot_ok and foe_ok and ember.is_on_floor(), "pot %s, cinderling %s, they stand %+.2f m from her feet" % ["broken" if pot_ok else "MISSED", "hit" if foe_ok else "MISSED", dy])
			if alive(pot):
				pot.queue_free()
			if alive(foe):
				foe.queue_free()
			await frames(2)

	# ---------------------------------------------------------------- the jump strike
	await place(Vector3(0, Y, 0), 0.0)
	var post := Dummy.new(1.0)
	arena.add_child(post)
	post.global_position = Vector3(0, Y, 3.4)
	foe = cinder(Vector3(0.7, Y, 3.2))
	var foe_died := [false]
	foe.died.connect(func() -> void: foe_died[0] = true)
	await frames(3)
	Input.action_press("move_forward")
	await frames(6)
	await tap("jump")
	await frames(8)
	var up_y: float = ember.global_position.y
	Input.action_release("move_forward")
	await tap("attack")
	check("attack in the air starts the jump strike", ember.jump_attack == 1 and up_y > Y + 0.5 and not ember.is_on_floor(), "state %d, height %.2f" % [ember.jump_attack, up_y - Y])
	var landed := false
	for i in 90:
		await physics_frame
		if ember.jump_attack == 2:
			landed = true
			break
	check("she comes down and lands it", landed and ember.is_on_floor())
	await frames(4)
	check("the jump strike does double damage, once", post.hits == [2], str(post.hits))
	check("... which puts out a cinderling in one blow", foe_died[0])
	await frames(40)
	check("and she is ready again afterwards", ember.jump_attack == 0 and ember._attack < 0.0)
	# for comparison, the plain swing at the same post
	post.hits.clear()
	await place(Vector3(0, Y, 2.2), 0.0)
	await tap("attack")
	await frames(30)
	check("a standing swing does 1", post.hits == [1], str(post.hits))
	# a jump strike cannot be used to cross more than a jump does
	await place(Vector3(-20, Y, -20), 0.0)
	Input.action_press("move_forward")
	await frames(20)
	var z0: float = ember.global_position.z
	await tap("jump")
	for i in 90:
		await physics_frame
		if ember.is_on_floor():
			break
	var plain: float = ember.global_position.z - z0
	await place(Vector3(-20, Y, -20), 0.0)
	Input.action_press("move_forward")
	await frames(20)
	z0 = ember.global_position.z
	await tap("jump")
	await frames(3)
	await tap("attack")
	for i in 90:
		await physics_frame
		if ember.is_on_floor():
			break
	var lunge: float = ember.global_position.z - z0
	Input.action_release("move_forward")
	check("a jump strike carries her no further than a jump", lunge <= plain + 0.05 and lunge > 1.0, "jump %.2f m, jump strike %.2f m" % [plain, lunge])
	post.queue_free()
	await frames(45)

	# ---------------------------------------------------------------- hops
	# her left is +x and the camera is behind her when she faces +z
	for mode: String in ["block"]:
		for hop: Array in [["move_left", "hop_left", Vector3(1, 0, 0)], ["move_right", "hop_right", Vector3(-1, 0, 0)], ["move_back", "backflip", Vector3(0, 0, -1)]]:
			await place(Vector3(0, Y, 0), 0.0)
			Input.action_press(mode)
			await frames(12)
			var held_ok: bool = ember.guarding
			from = ember.global_position
			Input.action_press(str(hop[0]))
			await frames(6)                   # a push of the stick, then jump: she has begun to turn that way
			held_ok = held_ok and ember.guarding
			Input.action_press("jump")
			await frames(3)
			Input.action_release("jump")
			var got: String = ember.hop
			var air := false
			var hop_yaw := 9.0
			for i in 120:
				await physics_frame
				air = air or not ember.is_on_floor()
				if ember.hop == "":
					break
				hop_yaw = ember.rotation.y        # where she is looking as she comes down
			Input.action_release(str(hop[0]))
			moved = ember.global_position - from
			var along: float = moved.dot(hop[2] as Vector3)
			var across: float = (moved - (hop[2] as Vector3) * along).length()
			check("%s held, walking %s + jump: %s" % [mode, str(hop[0]).trim_prefix("move_"), hop[1]], held_ok and got == str(hop[1]) and air and ember.hop == "" and along > 2.0 and across < 0.6 and angle_off(hop_yaw, 0.0) < 0.05, "held %s, hop '%s', went %.2f m that way (%.2f off it), facing %.2f rad off where she was looking" % [str(held_ok), got, along, across, hop_yaw])
			release_all()
			await frames(6)
		# forward is the ordinary jump, and it goes somewhere
		await place(Vector3(0, Y, 0), 0.0)
		Input.action_press(mode)
		await frames(12)
		from = ember.global_position
		Input.action_press("move_forward")
		await frames(10)
		Input.action_press("jump")
		await frames(3)
		Input.action_release("jump")
		var no_hop: bool = ember.hop == ""
		var vy: float = ember.velocity.y
		for i in 120:
			await physics_frame
			if ember.is_on_floor():
				break
		Input.action_release("move_forward")
		moved = ember.global_position - from
		check("%s held, walking forward + jump: an ordinary jump forward" % mode, no_hop and vy > 5.0 and moved.z > 2.0, "hop '%s', vy %.1f, went %.2f m" % [ember.hop, vy, moved.z])
		release_all()
		await frames(6)
	# shield up and walking one way for a while, she has turned to face it: the jump is a leap that way
	await place(Vector3(0, Y, 0), 0.0)
	Input.action_press("block")
	await frames(12)
	from = ember.global_position
	Input.action_press("move_left")
	await frames(50)
	var turned: float = angle_off(ember.rotation.y, PI * 0.5)
	var at: Vector3 = ember.global_position
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	var leap: bool = ember.hop == "" and ember.velocity.y > 5.0
	for i in 120:
		await physics_frame
		if ember.is_on_floor():
			break
	moved = ember.global_position - at
	check("shield up, walking left for a while: she turns with it (the shield is aimed by walking), and jump leaps that way", turned < 0.05 and leap and moved.x > 2.5 and absf(moved.z) < 0.5, "facing off %.2f, leapt %s" % [turned, str(moved)])
	release_all()
	await frames(6)
	# and with neither held, a jump is just a jump whichever way she walks
	await place(Vector3(0, Y, 0), 0.0)
	Input.action_press("move_left")
	await frames(10)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	check("no shield: walking sideways + jump is the ordinary jump", ember.hop == "" and ember.velocity.y > 5.0, "hop '%s', vy %.1f" % [ember.hop, ember.velocity.y])
	release_all()
	await frames(60)
	check("nothing is left held or half-done", ember.hop == "" and ember.jump_attack == 0 and ember._attack < 0.0)
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
