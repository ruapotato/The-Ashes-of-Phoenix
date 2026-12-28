extends Node
## Where she is put: for every room of the dungeons built on the keep's kit, is the place a fall or a defeat returns her to
## (Room.back) clear floor inside that room, and does standing in the middle of the room and then dying put her on her
## feet there? Then: a save made deep inside loads her on the floor at the entrance.
##   ./godot --headless --fixed-fps 60 --path . res://tools/check_spots.tscn -- play [keep|aerie|understair|thehollow ...]
## Prints BACK / DIE / LOAD lines, "ok" or "BAD", and RESULT at the end.

var main: Node
var bad := 0


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	var tmp: String = "user://check_spots_%d.json" % OS.get_process_id()
	GameState.save_path = tmp
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true, "wand": true, "breath": true}
	GameState.max_hearts = 9
	GameState.heal_full()
	var args: Array = Array(OS.get_cmdline_user_args())
	for id: String in ["keep", "aerie", "understair", "thehollow"]:
		if args.size() > 1 and not args.has(id):
			continue
		await main.goto(id, true)
		await _frames(20)
		var d: Dungeon = main.area
		var p: EmberPlayer = main.player
		var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
		var rooms: Dictionary = d.get("rooms")
		for k: String in rooms:
			var r: Variant = rooms[k]
			var back: Vector3 = r.back
			if back == Vector3.INF:
				print("BACK %s %s: none (keeps the last room's)" % [id, k])
			else:
				var why: String = _stand(space, p, back)
				var inside: String = d.call("room_at", back)
				if inside != k and not (inside == "" and bool(d.call("in_keep", back))):
					why += " in room '%s'" % inside
				_say("BACK %s %s %s" % [id, k, str(back)], why)
			# stand her in the middle (or the nearest clear floor), let her settle, kill her
			var mid: Vector3 = _clear_near(space, p, r.c)
			if mid == Vector3.INF:
				print("DIE  %s %s: no floor near the middle" % [id, k])
				continue
			p.frozen = false
			p.global_position = mid + Vector3(0, 0.15, 0)
			p.velocity = Vector3.ZERO
			GameState.hearts = GameState.max_hearts
			for e in get_tree().get_nodes_in_group("enemy"):
				if e is Node3D:
					(e as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
			await _frames(25)
			var was: Vector3 = p.global_position
			main.respawn()
			await _frames(30)
			var at: Vector3 = p.global_position
			var why2: String = _stand(space, p, at, 0.3)
			if not p.is_on_floor():
				why2 += " not on the floor"
			var now: String = d.call("room_at", at)
			if now != k:
				why2 += " (room '%s', she stood at %s)" % [now, str(was.snappedf(0.1))]
			_say("DIE  %s %s -> %s" % [id, k, str(at.snappedf(0.1))], why2 if not (why2.begins_with(" (room") and back == Vector3.INF) else "")
		# a save from deep inside, then Continue
		d.save_progress()
		var okl: bool = GameState.load_game()
		await main.goto(GameState.dungeon if GameState.dungeon != "" else GameState.area, true)
		await _frames(40)
		var d2: Dungeon = main.area
		var at2: Vector3 = main.player.global_position
		var w: String = "" if okl and main.area_name == id else " did not load into %s (%s)" % [id, main.area_name]
		w += _stand(main.player.get_world_3d().direct_space_state, main.player, at2, 0.3)
		if not main.player.is_on_floor():
			w += " not on the floor"
		if str(d2.call("room_at", at2)) == "":
			w += " in no room"
		_say("LOAD %s -> %s in '%s'" % [id, str(at2.snappedf(0.1)), d2.call("room_at", at2)], w)
		Dungeon.forget(id)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp + ".bak"))
	print("RESULT: %s" % ("ALL PASS" if bad == 0 else "%d BAD" % bad))
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func _say(what: String, why: String) -> void:
	if why != "":
		bad += 1
	print("%s: %s" % [what, "ok" if why == "" else "BAD" + why])


## "" if she can stand at `at` (feet), else what is wrong.
func _stand(space: PhysicsDirectSpaceState3D, p: EmberPlayer, at: Vector3, lift: float = 0.0) -> String:
	var why := ""
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform.origin = at + Vector3(0, 0.95 + lift, 0)
	q.collision_mask = 1
	var ex: Array[RID] = [p.get_rid()]
	q.exclude = ex
	for hit: Dictionary in space.intersect_shape(q, 4):
		if hit["collider"] is StaticBody3D:
			why += " inside %s" % str((hit["collider"] as Node).get_path()).right(46)
			break
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at + Vector3(0, -1.2, 0), 1)
	ray.exclude = ex
	if space.intersect_ray(ray).is_empty():
		why += " nothing under her"
	return why


func _clear_near(space: PhysicsDirectSpaceState3D, p: EmberPlayer, c: Vector3) -> Vector3:
	for ring in 14:
		for ix in range(-ring, ring + 1):
			for iz in range(-ring, ring + 1):
				if maxi(absi(ix), absi(iz)) == ring:
					var at: Vector3 = c + Vector3(ix, 0, iz) * 0.5
					if _stand(space, p, at, 0.1) == "":
						return at
	return Vector3.INF
