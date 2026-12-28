extends Node
## The Heartwood: what happens when she hatches while the egg is still under a wall, in a sap channel.
##   ./godot --headless --fixed-fps 60 --path . res://tools/audit_heartwood.tscn -- play
## She must come out somewhere she can stand and walk away from: in the room the egg was going to, with nothing in her.

var main: Node
var fails := 0


func check(name_: String, ok: bool, note: String = "") -> void:
	if not ok:
		fails += 1
	print(("PASS  " if ok else "FAIL  ") + name_ + ("   [" + note + "]" if note != "" else ""))


func steps(n: int) -> void:
	for i in n:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await steps(40)
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "ashform": true, "egg": true, "wand": true}
	GameState.max_hearts = 6
	GameState.heal_full()
	await main.goto("heartwood", true)
	await steps(30)
	var f: Heartwood = main.area
	var ember: EmberPlayer = main.player
	f.mark("tap1")
	f._live = false
	f.gates = [true, true, false]
	f._flow()
	f._live = true
	await steps(10)
	# [what, where she stands, where the egg lies (in the channel, under the wall)]
	var cases: Array = [
		["cistern to lamp cell", Vector3(-26, -20.9, -40), Vector3(-30, -21.3, -47.2), "lampcell"],
		["sluice room to amber hall", Vector3(-8, -8.9, -52), Vector3(-15.2, -9.3, -54.5), "amber"],
		["the hollow log in the amber hall", Vector3(-26, -8.9, -60), Vector3(-36.0, -9.3, -54.5), "weigh"],
		["amber hall to weigh room", Vector3(-26, -8.9, -60), Vector3(-44.4, -9.3, -54.5), "weigh"],
		["pool to store", Vector3(8, -8.9, -24), Vector3(15.6, -9.3, -28.0), "store"],
		["sluice room to pool", Vector3(-8, -8.9, -52), Vector3(4.6, -9.3, -45.5), "sluice"],
		["the middle twig of the whistling hollow", Vector3(-28, 9.1, -34), Vector3(-23.0, 9.15, -44.6), ""]]      # (the east gate is shut, nothing runs there: the nearer end)
	var space: PhysicsDirectSpaceState3D = ember.get_world_3d().direct_space_state
	for c: Array in cases:
		ember.global_position = c[1]
		ember.velocity = Vector3.ZERO
		await steps(20)
		var old: PhoenixEgg = PhoenixEgg.out(get_tree())
		if old != null:
			old.take_back()
			await steps(3)
		var egg := PhoenixEgg.new()
		egg.position = c[2]
		f.add_child(egg)
		await steps(8)
		var lay: Vector3 = egg.global_position
		ember.use_egg()
		await steps(90)
		var p: Vector3 = ember.global_position
		var cap := CapsuleShape3D.new()
		cap.radius = 0.26
		cap.height = 1.4
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.transform.origin = p + Vector3(0, 0.9, 0)
		q.collision_mask = 1
		var out: Array[RID] = [ember.get_rid()]
		q.exclude = out
		var inside := ""
		for hit: Dictionary in space.intersect_shape(q, 4):
			if hit["collider"] is StaticBody3D:
				inside = str((hit["collider"] as Node).get_path()).right(50)
		check("%s: hatched under the wall, nothing is in her" % c[0], inside == "", "egg at %s, she at %s, in %s" % [lay, p, inside])
		check("%s: ...and she is in the room the egg was going to" % c[0], f.room_at(p) == c[3] or (c[3] == "" and f.room_at(p) != ""), "%s room '%s'" % [p, f.room_at(p)])
		# and can she walk out of wherever that is?
		var got := f.room_at(ember.global_position) != "" and ember.is_on_floor() and ember.global_position.y > (c[1] as Vector3).y - 0.4
		for act: String in ["move_forward", "move_back", "move_left", "move_right"]:
			if got:
				break
			Input.action_press(act)
			for i in 200:
				if i % 40 == 20:
					Input.action_press("jump")
				if i % 40 == 26:
					Input.action_release("jump")
				await get_tree().physics_frame
				GameState.clear_all_messages()
			Input.action_release(act)
			got = f.room_at(ember.global_position) != "" and ember.global_position.y > (c[1] as Vector3).y - 0.4
		if got:          # (walk a little anyway: the keys must be seen to move her)
			var was: Vector3 = ember.global_position
			Input.action_press("move_forward")
			await steps(40)
			Input.action_release("move_forward")
			got = ember.global_position.distance_to(was) > 0.5 or ember.velocity.length() > 0.5
		check("%s: ...and she can walk off from there" % c[0], got, "%s room '%s'" % [ember.global_position, f.room_at(ember.global_position)])
	print("audit_heartwood: %d FAILED" % fails if fails > 0 else "audit_heartwood: ALL PASSED")
	get_tree().quit()
