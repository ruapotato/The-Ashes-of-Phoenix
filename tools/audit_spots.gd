extends Node
## Where a dungeon sets her down: the door, every place a fall or a defeat returns her to, and where a save made inside
## it loads her. Each must be clear floor (nothing in her, something under her), inside the place it belongs to.
##   ./godot --headless --fixed-fps 60 --path . res://tools/audit_spots.tscn -- play [sanctum shrine forge heartwood ...] [saves]
## "saves": also saves while standing in each such place, loads, and looks where she stands and that progress came back.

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
	var args: Array = Array(OS.get_cmdline_user_args())
	for id: String in ["sanctum", "shrine", "forge", "heartwood", "keep", "aerie", "understair", "thehollow"]:
		if not args.has(id):
			continue
		GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true, "wand": true, "breath": true}
		await main.goto(id, true)
		await steps(30)
		var d: Dungeon = main.area
		space = main.player.get_world_3d().direct_space_state
		var spots: Array = [["door", d.spawn_for("")[0], null]]
		for z: Array in d._zones:
			spots.append(["zone %s" % [z[0]], z[1], z[0]])
		if d.get("_revives") is Array:
			for z: Array in d.get("_revives"):
				spots.append(["rise %s" % [z[0]], z[1], null])
		if d.get("room_list") is Array:
			for r: Variant in d.get("room_list"):
				if (r.back as Vector3).is_finite():
					spots.append(["room " + str(r.id), r.back, null])
		for s: Array in spots:
			_spot(id, s[0], s[1])
		print("%s: %d places looked at" % [id, spots.size()])
		if args.has("saves"):
			await _saves(id, spots)
	print("audit_spots: %d FAILED" % fails if fails > 0 else "audit_spots: ALL PASSED")
	get_tree().quit()


## Is there room for her here, and a floor?
func _spot(id: String, what: String, at: Vector3) -> void:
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
		if hit["collider"] is StaticBody3D:
			inside = str((hit["collider"] as Node).get_path()).right(60)
	check("%s %s at %s: nothing in her" % [id, what, at], inside == "", inside)
	var down: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at - Vector3(0, 1.5, 0), 1, out))
	check("%s %s at %s: a floor under her" % [id, what, at], not down.is_empty(), "")
	# room to stand: nothing solid within 0.8 m at knee height
	for a in 8:
		var dir := Vector3(cos(a * TAU / 8.0), 0, sin(a * TAU / 8.0))
		var side: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.7, 0), at + Vector3(0, 0.7, 0) + dir * 0.8, 1, out))
		if not side.is_empty() and side["collider"] is StaticBody3D:
			check("%s %s at %s: room round her" % [id, what, at], false, str((side["collider"] as Node).get_path()).right(60))
			break


func _saves(id: String, spots: Array) -> void:
	var path := "user://audit_dun1_%s.json" % id
	var n := 0
	for s: Array in spots:
		if not (s[2] is Rect2) and not str(s[0]).begins_with("room"):
			continue
		var at: Vector3 = s[1]
		if s[2] is Rect2:
			var c: Vector2 = (s[2] as Rect2).get_center()
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(c.x, at.y + 1.2, c.y), Vector3(c.x, at.y - 3.0, c.y), 1))
			if not hit.is_empty():
				at = (hit["position"] as Vector3) + Vector3(0, 0.1, 0)
		main.player.global_position = at
		main.player.velocity = Vector3.ZERO
		await steps(12)
		GameState.save_path = path
		GameState.save_game()
		var before: Dictionary = GameState.flags.duplicate(true)
		var ok: bool = GameState.load_game()
		GameState.save_path = ""
		await main.goto(GameState.dungeon if GameState.dungeon != "" else GameState.area, true)
		await steps(40)
		var d: Dungeon = main.area as Dungeon
		space = main.player.get_world_3d().direct_space_state
		var p: Vector3 = main.player.global_position
		var door: Vector3 = d.spawn_for("")[0] if d != null else Vector3.INF
		check("%s saved at %s: loads" % [id, s[0]], ok and main.area_name == id, main.area_name)
		check("%s saved at %s: she stands on the floor by the door" % [id, s[0]], d != null and main.player.is_on_floor() and p.distance_to(door) < 1.5, "%s, door %s" % [p, door])
		check("%s saved at %s: what was done is kept" % [id, s[0]], str(before.get("dng_" + id)) == str(GameState.flags.get("dng_" + id)))
		n += 1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".bak"))
	print("%s: saved and loaded in %d places" % [id, n])
