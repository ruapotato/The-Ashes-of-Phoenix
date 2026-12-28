extends Node
## The Sanctum, as a doubting player: does the camera stay on her side of a door that slams behind her, and can she
## climb out of a fight's reach?
##   ./godot --headless --fixed-fps 60 --path . res://tools/audit_sanctum.tscn -- play

var main: Node
var fails := 0


func check(name_: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name_ + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func steps(n: int) -> void:
	for i in n:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await steps(40)
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true}
	GameState.max_hearts = 20
	# [fight, where she stands outside its door, which way she walks in]
	for e: Array in [["cinders", Vector3(-10.5, 0.1, -27), Vector3(-1, 0, 0)], ["niche", Vector3(-10.5, 0.1, -64), Vector3(-1, 0, 0)], ["crown", Vector3(0, 0.1, -98.5), Vector3(0, 0, -1)], ["undercroft", Vector3(-40.0, -4.4, -55.5), Vector3(-1, 0, 0)]]:
		Dungeon.forget("sanctum")
		await main.goto("sanctum", true)
		await steps(20)
		var d: Sanctum = main.area
		for l: Dictionary in d._locks:
			d._set_door(l["door"], true)
		d._set_door(d._door_riddle, true)
		d._set_door(d._door_bed, true)
		var p: EmberPlayer = main.player
		var way: Vector3 = e[2]
		GameState.heal_full()
		p.global_position = e[1]
		p.velocity = Vector3.ZERO
		p.rotation.y = atan2(way.x, way.z)
		main.rig.yaw = atan2(-way.x, -way.z)
		main.rig.settle()
		main.rig.yaw = atan2(-way.x, -way.z)
		Input.action_press("move_forward")
		var n := 0
		while int(d.fight(e[0])["state"]) != 1 and n < 400:
			n += 1
			await steps(1)
		Input.action_release("move_forward")
		check("%s: walking in at its door begins the fight" % e[0], n < 400)
		var worst := 0
		for i in 90:           # the door comes up behind her: the camera must not be left on the far side of it
			await steps(1)
			GameState.heal_full()
			var cam: Vector3 = (main.rig.camera as Camera3D).global_position
			var head: Vector3 = p.global_position + Vector3(0, 1.35, 0)
			var hit: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(head, cam, 1, [p.get_rid()]))
			if i > 60 and not hit.is_empty() and hit["collider"] is StaticBody3D:
				worst += 1
		check("%s: with the door shut behind her the camera sees her" % e[0], worst == 0, "%d of 30 frames something stood between" % worst)
	# things to stand on in the rooms with a fight: nothing she can get on top of may be out of a walker's reach
	Dungeon.forget("sanctum")
	await main.goto("sanctum", true)
	await steps(20)
	var space: PhysicsDirectSpaceState3D = main.player.get_world_3d().direct_space_state
	for f: Dictionary in (main.area as Sanctum)._fights:
		var r: Rect2 = f["rect"]
		var y0: float = -4.5 if f["id"] == "undercroft" else 0.0
		var high: Array = []
		var x: float = r.position.x + 0.5
		while x < r.end.x:
			var z: float = r.position.y + 0.5
			while z < r.end.y:
				var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y0 + 1.85, z), Vector3(x, y0 + 0.3, z), 1))
				if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.8 and not hit["collider"] is CharacterBody3D:
					high.append("%.1f,%.1f top %.2f" % [x, z, (hit["position"] as Vector3).y - y0])
				z += 0.5
			x += 0.5
		print("%s: flat tops between 0.3 and 1.85 m up: %s" % [f["id"], str(high)])
	print("audit_sanctum: %d FAILED" % fails if fails > 0 else "audit_sanctum: ALL PASSED")
	get_tree().quit()
