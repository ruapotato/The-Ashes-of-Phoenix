extends Node
## Does everything that ought to stand on something stand on something? Goes through every area and dungeon and
## feels under (and into) each pot, chest, cage, cache, villager, foe and brazier.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_rest.tscn -- play [area ...]

const AREAS: Array[String] = ["village", "hollow", "field", "town", "nestwood", "grounds", "canyon", "pyre", "mine", "shore", "seacave", "aerie", "understair", "thehollow", "ashlands", "glasshouse", "gorge", "home", "smithy", "house_maren", "house_pip", "house_tolle", "barrow", "sanctum", "shrine", "forge", "heartwood", "keep"]

var fails := 0
var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.time_scale = 0.0
	GameState.set_time(11.0)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true}
	var asked: Array = Array(OS.get_cmdline_user_args()).filter(func(x: String) -> bool: return x in AREAS)
	for a: String in (AREAS if asked.is_empty() else asked):
		await main.goto(a, true)
		for i in 60:
			GameState.clear_all_messages()
			await get_tree().physics_frame
		var things: Array = []
		_gather(main.area, things)
		var bad: Array[String] = []
		for t: Node3D in things:
			var why: String = _look(t)
			if why != "":
				bad.append("%s at (%.1f, %.1f, %.1f): %s" % [_kind(t), t.global_position.x, t.global_position.y, t.global_position.z, why])
		print(("PASS  " if bad.is_empty() else "FAIL  ") + "%s: %d things, all standing on something" % [a, things.size()])
		for b in bad:
			print("        ", b)
		fails += 1 if not bad.is_empty() else 0
	print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


func _kind(t: Node) -> String:
	var s: Script = t.get_script()
	return str(s.get_global_name()) if s else t.get_class()


func _gather(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Pot or c is Chest or c is CagedPhoenix or c is WorldCache or c is Villager or c is FireTarget or c is Cinderling or c is WorldThornback or c is EggPlate \
				or (c is FoeKit and not c is FoeSkimmer and not c is FoeDropnest and not c is FoeHuffer and not c is ShoreFoeBlinker):
			if (c as Node3D).is_visible_in_tree():
				out.append(c)
		_gather(c, out)


func _look(t: Node3D) -> String:
	var space := t.get_world_3d().direct_space_state
	var up: Vector3 = t.global_basis.y.normalized()
	if up.y < 0.7:
		return ""                      # lying about on purpose
	var skip: Array[RID] = []
	if t is CollisionObject3D:
		skip.append((t as CollisionObject3D).get_rid())
	for c in t.find_children("*", "CollisionObject3D", true, false):
		skip.append((c as CollisionObject3D).get_rid())
	for c in main.area.find_children("*", "StaticBody3D", true, false).filter(func(n: Node) -> bool: return n is FoeTwigling.Coal) + main.area.find_children("*", "CharacterBody3D", true, false):
		skip.append((c as CollisionObject3D).get_rid())          # (what somebody is holding is not a wall)
	var at: Vector3 = t.global_position
	if main.area is Ashlands and main.area.ash_at(at.x, at.z) > 1.0 and at.y < main.area.height_at(at.x, at.z) - 0.9:
		return ""                      # under the ash, for the moment
	if t is Villager and t.get_parent() is Node3D and not t.find_parent("ShoreFerry") == null:
		return ""                      # sitting in a boat
	if t is Villager and (t as Villager).seat_h > 0.0:
		return ""                      # sitting on a bench, her knees over its edge (Villager.seat_on)
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.45, 0), at - Vector3(0, 6.0, 0), 5)
	q.exclude = skip
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return "nothing under it for six metres"
	var gap: float = at.y - (hit["position"] as Vector3).y
	if t is FireTarget and gap > 2.0:
		return ""                      # on a plinth with no collision of its own (the Forge's brazier in the slag)
	if gap > 0.16:
		return "hangs %.2f m above what is under it" % gap
	if gap < -0.22:
		return "sunk %.2f m into what is under it" % -gap
	# is its middle inside a wall?
	var p := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.10
	p.shape = ball
	p.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.55, 0))
	p.collision_mask = 1
	p.exclude = skip
	for h: Dictionary in space.intersect_shape(p, 4):
		var who: Object = h["collider"]
		if not (who is CharacterBody3D):
			return "its middle is inside something solid"
	return ""
