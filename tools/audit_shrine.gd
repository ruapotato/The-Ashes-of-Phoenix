extends Node
## The Shrine keeps its own list of places to put her back (it has two floors and a tide): each must be clear floor,
## at both tides, and lie in the zone it stands for.
##   ./godot --headless --fixed-fps 60 --path . res://tools/audit_shrine.tscn -- play

var main: Node
var space: PhysicsDirectSpaceState3D
var fails := 0


func check(name_: String, ok: bool, note: String = "") -> void:
	if not ok:
		fails += 1
	if not ok or OS.get_cmdline_user_args().has("all"):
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
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true}
	GameState.max_hearts = 9
	GameState.heal_full()
	await main.goto("shrine", true)
	await steps(30)
	var d: Shrine = main.area
	var p: EmberPlayer = main.player
	space = p.get_world_3d().direct_space_state
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var n := 0
	for z: Array in d._safe_zones:
		_spot("dry ledge %s" % [z[0]], z[1], z[0])
		n += 1
	# standing there really makes it the place she comes back to, and the water gives her back to it
	for z: Array in d._safe_zones:
		var at: Vector3 = z[1]
		p.global_position = at
		p.velocity = Vector3.ZERO
		await steps(20)
		check("on ledge %s she stays on it" % [z[0]], p.global_position.distance_to(at) < 1.2 and p.is_on_floor(), str(p.global_position))
		check("ledge %s is where she comes back to" % [z[0]], d.checkpoint.distance_to(at) < 0.01, str(d.checkpoint))
	d._toggle_tide()
	await steps(460)
	for z: Array in d._low_zones:
		_spot("low floor %s" % [z[0]], z[1], z[0])
		n += 1
	for z: Array in d._low_zones:
		var at: Vector3 = z[1]
		p.global_position = at
		p.velocity = Vector3.ZERO
		await steps(20)
		check("low floor %s: she stays on it" % [z[0]], p.global_position.distance_to(at) < 1.2 and p.is_on_floor(), str(p.global_position))
		check("low floor %s is where she comes back to" % [z[0]], d.checkpoint.distance_to(at) < 0.01, str(d.checkpoint))
	# the water comes back while she is down there: she is put on a dry ledge, not on the bottom
	var low: Vector3 = d._low_zones[0][1]
	p.global_position = low
	await steps(10)
	d._toggle_tide()
	await steps(460)
	check("the tide coming in puts her on a dry ledge", p.global_position.y > -0.5 and p.is_on_floor(), str(p.global_position))
	print("shrine: %d places looked at" % n)
	print("audit_shrine: %d FAILED" % fails if fails > 0 else "audit_shrine: ALL PASSED")
	get_tree().quit()


func _spot(what: String, at: Vector3, rect: Rect2) -> void:
	check("%s: %s lies in it" % [what, at], rect.grow(0.01).has_point(Vector2(at.x, at.z)))
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform.origin = at + Vector3(0, 0.95, 0)
	q.collision_mask = 1
	var out: Array[RID] = [main.player.get_rid()]
	q.exclude = out
	var inside := ""
	for hit: Dictionary in space.intersect_shape(q, 4):
		if hit["collider"] is StaticBody3D or hit["collider"] is AnimatableBody3D:
			inside = str((hit["collider"] as Node).get_path()).right(60)
	check("%s at %s: nothing in her" % [what, at], inside == "", inside)
	var down: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at - Vector3(0, 1.2, 0), 1, out))
	check("%s at %s: a floor under her" % [what, at], not down.is_empty())
	for a in 8:
		var dir := Vector3(cos(a * TAU / 8.0), 0, sin(a * TAU / 8.0))
		var side: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.7, 0), at + Vector3(0, 0.7, 0) + dir * 0.8, 1, out))
		if not side.is_empty() and (side["collider"] is StaticBody3D or side["collider"] is AnimatableBody3D):
			check("%s at %s: room round her" % [what, at], false, str((side["collider"] as Node).get_path()).right(60))
			break
