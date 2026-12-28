extends Node
## Audit probes for the Hollow (headless):  ./godot --headless --fixed-fps 60 --path . res://tools/audit_hollow.tscn -- play [reach] [kin] [other] [king]

var main: Node
var p: EmberPlayer
var f: TheHollow
var space: PhysicsDirectSpaceState3D


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(40)
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true, "wand": true, "breath": true}
	GameState.max_hearts = 9
	GameState.heal_full()
	var args: Array = Array(OS.get_cmdline_user_args())
	if args.has("reach"):
		await _enter(["stair"])
		for e: Array in [["black", f.BLACK], ["kin", f.KIN], ["bottom", f.BOTTOM]]:
			var line := ""
			for ai in 72:
				var a: float = TAU * ai / 72.0
				var r := 4.0
				while r < 24.0 and _free((e[1] as Vector3) + Vector3(cos(a) * r, 0, sin(a) * r)):
					r += 0.1
				line += "%.1f " % (r - 0.1)
			print("REACH %s every 5 degrees: %s" % [e[0], line])
	if args.has("bars"):
		await _enter(["stair"])
		for e: Array in [["bars", Vector3(-30, 40, -52), Vector3(-30, 40, -62)], ["glass", Vector3(28, 10, -82), Vector3(28, 10, -92)], ["gate", Vector3(-28, 20, -79), Vector3(-28, 20, -88)]]:
			var from: Vector3 = e[1]
			var seen := {Vector2i.ZERO: true}
			var todo: Array[Vector2i] = [Vector2i.ZERO]
			var got := Vector3.INF
			while not todo.is_empty() and seen.size() < 30000:
				var at: Vector2i = todo.pop_back()
				for st: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n: Vector2i = at + st
					var w: Vector3 = from + Vector3(n.x, 0, n.y) * 0.2
					if not seen.has(n) and absf(w.x - from.x) < 16.0 and absf(w.z - from.z) < 14.0 and _free(w):
						seen[n] = true
						todo.append(n)
						if w.distance_to(e[2]) < 0.3:
							got = w
			print("ROUND %s: from one side to the other on foot: %s" % [e[0], "NO" if got == Vector3.INF else "YES"])
	if args.has("other"):
		await _enter(["stair"])
		p.global_position = f.BLACK + Vector3(0, 0.1, 8.0)
		await _frames(30)
		print("OTHER begun: state %d door open %s" % [f.other_state, f.is_open(f.black_in)])
		# back against the wall, at the furthest clear place
		var far := 0.0
		var at := Vector3.ZERO
		for ai in 180:
			var a: float = TAU * ai / 180.0
			var r := 4.0
			while r < 24.0 and _free(f.BLACK + Vector3(cos(a) * r, 0, sin(a) * r)):
				r += 0.1
			if absf(angle_difference(a, PI)) < 0.4 or absf(angle_difference(a, 1.92)) < 0.4:
				continue                # (the two doorways)
			if r > far:
				far = r
				at = f.BLACK + Vector3(cos(a) * (r - 0.15), 0.1, sin(a) * (r - 0.15))
		for i in 30:
			p.global_position = at
			p.velocity = Vector3.ZERO
			GameState.hearts = GameState.max_hearts
			await _frames(1)
		print("OTHER with her back to the wall at %.1f m: state %d (1 = still fighting), door open %s, room '%s'" % [f.flat_dist(p.global_position, f.BLACK), f.other_state, f.is_open(f.black_in), f.here])
	if args.has("kin"):
		await _enter(["stair"])
		p.global_position = f.KIN + Vector3(0, 0.1, 8.0)
		await _frames(30)
		print("KIN begun: wave %d door open %s" % [f.kin_wave, f.is_open(f.kin_in)])
		GameState.hearts = 0
		main.respawn()
		GameState.heal_full()
		await _frames(90)
		print("KIN after a defeat: she is at %s in room '%s' (here '%s'); wave %d, door open %s, alive %d" % [p.global_position.snappedf(0.1), f.room_at(p.global_position), f.here, f.kin_wave, f.is_open(f.kin_in), f.alive(f._kin)])
	if args.has("king"):
		# as far out as she can get, in eight places, without a finger lifted: does he get to her there, in each part?
		for part in [1, 3, 4]:
			for ai in 8:
				await _enter(["great", "stair"] + (["king%d" % part] if part > 1 else []))
				GameState.max_hearts = 12
				GameState.heal_full()
				p.global_position = f.BOTTOM + Vector3(0, 0.1, 12.0)
				await _frames(20)
				var a: float = TAU * (ai + 0.3) / 8.0
				var o := Vector3(cos(a), 0, sin(a))
				var r := 13.0
				while r < 22.0 and _free(f.BOTTOM + o * (r + 0.05)):
					r += 0.05
				var at: Vector3 = f.BOTTOM + o * r + Vector3(0, 0.05, 0)
				var before: float = GameState.hearts
				var first := -1.0
				for i in 60 * 30:
					p.global_position = Vector3(at.x, p.global_position.y, at.z)
					p.velocity.x = 0.0
					p.velocity.z = 0.0
					await _frames(1)
					if first < 0.0 and GameState.hearts < before:
						first = i / 60.0
					if GameState.hearts < 3:
						break
				print("KING part %d, she stands %.2f m out at %d degrees: lost %.1f hearts in 30 s, the first after %.1f s; he is %.2f m out, %.2f from her, '%s'" % [part, r, int(rad_to_deg(a)), before - GameState.hearts, first, f.flat_dist(f.king.global_position, f.BOTTOM), f.flat_dist(f.king.global_position, p.global_position), f.king.state])
	get_tree().quit()


func _enter(marks: Array) -> void:
	var rec: Dictionary = {}
	for m: String in marks:
		rec[m] = true
	GameState.flags["dng_thehollow"] = rec
	await main.goto("thehollow", true)
	await _frames(20)
	f = main.area
	p = main.player
	space = p.get_world_3d().direct_space_state


func _frames(n: int) -> void:
	for i in n:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func _free(at: Vector3) -> bool:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform.origin = at + Vector3(0, 0.95, 0)
	q.collision_mask = 5
	var ex: Array[RID] = [p.get_rid()]
	q.exclude = ex
	for hit: Dictionary in space.intersect_shape(q, 4):
		if hit["collider"] is StaticBody3D:
			return false
	return true
