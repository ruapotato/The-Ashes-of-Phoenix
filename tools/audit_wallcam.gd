extends Node
## The camera with her back to things: in a few great rooms she is stood against every wall, pier and hearth that a ring of
## rays from the middle finds, facing the room and then along the wall, and the picture must never go to one flat colour.
## Then the camera, looking at the wall from the room, is asked round behind her (what the shield's button does): it must not
## hang inside the wall or beyond it on the way (four frames of sixty a second are let pass).
## Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 640x360 --path . res://tools/audit_wallcam.tscn -- play [dungeon ...] [room=x,z ...] [out=<folder for the flattest>]

## dungeon, where the rays start
const ROOMS: Array = [
	["sanctum", Vector3(0, 0, -30)], ["sanctum", Vector3(-27, 0, -24)], ["sanctum", Vector3(0, 0, -88)], ["sanctum", Vector3(0, 0, -128)], ["sanctum", Vector3(66, 0, -34)],
	["shrine", Vector3(3, 0, -27)], ["shrine", Vector3(30, 0, -80)], ["shrine", Vector3(32, 0, -114)], ["shrine", Vector3(32, 0, -172)], ["shrine", Vector3(-32, 0, -44)],
	["forge", Vector3(4, 0, -36)], ["forge", Vector3(64, 0, -66)], ["forge", Vector3(34, 0, -58)], ["forge", Vector3(0, 0, -72)], ["forge", Vector3(43, 0, -90)], ["forge", Vector3(-79, 4.5, -72)], ["forge", Vector3(50, -4, -6)],
	["heartwood", Vector3(8, 0, -40)], ["heartwood", Vector3(0, -21, -36)], ["heartwood", Vector3(24, -21, -55)], ["heartwood", Vector3(-27, 9, -58)], ["heartwood", Vector3(-28, 9, -30)], ["heartwood", Vector3(-25, -21, -8)]]
const FLAT := 0.92          # this much of the screen in one colour is a blank screen

var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "ashform": true, "egg": true}
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out := ""
	for a: String in args:
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	var named: Array = ROOMS.filter(func(r: Array) -> bool: return args.has(r[0]) or args.has("room=%d,%d" % [int(r[1].x), int(r[1].z)]))
	var fails := 0
	for r: Array in (named if not named.is_empty() else ROOMS):
		if main.area_name != r[0]:
			await main.goto(r[0], true)
			main.hud.visible = false
		var p: EmberPlayer = main.player
		p.frozen = true
		var c: Vector3 = r[1]
		await _stand(p, c, 0.0, 20)
		var space := p.get_world_3d().direct_space_state
		var worst := 0.0
		var tried := 0
		var longest := 0
		var bad := 0
		for k in 20:
			var out_ := Vector3(sin(k * TAU / 20.0), 0, cos(k * TAU / 20.0))
			var eye: Vector3 = c + Vector3(0, 0.9, 0)
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + out_ * 40.0, 1, [p.get_rid()]))
			if hit.is_empty() or absf((hit["normal"] as Vector3).y) > 0.5:
				continue
			var n: Vector3 = (hit["normal"] as Vector3) * Vector3(1, 0, 1)
			n = n.normalized()
			var at: Vector3 = (hit["position"] as Vector3) + n * 0.46
			at.y = c.y
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.9, 0), at - Vector3(0, 0.8, 0), 1, [p.get_rid()])).is_empty():
				continue          # (water or a pit at its foot)
			var lost: int = await _swing_round(p, at, atan2(n.x, n.z))
			longest = maxi(longest, lost)
			if lost > 4:
				fails += 1
				print("  %d frames behind the stone: %s, she at %.1v" % [lost, r[0], at])
			for turn: float in [0.0, 1.2, -1.2]:
				var way: Vector3 = n.rotated(Vector3.UP, turn)
				await _stand(p, at, atan2(way.x, way.z), 45)
				await RenderingServer.frame_post_draw
				var img: Image = get_viewport().get_texture().get_image()
				var f: float = _flatness(img)
				tried += 1
				worst = maxf(worst, f)
				# (the brown of the dark edges is on the screen in any quantity only from inside of one)
				if f > FLAT or (f > 0.5 and _edge(img) > 0.5):
					fails += 1
					bad += 1
				if out != "" and f > 0.72:
					img.save_png("%s/wallcam_%s_%d_%d_%d.png" % [out, r[0], int(c.x), k, int(turn * 10.0)])
				if f > 0.72:
					print("  %.2f of the screen in one colour: %s, she at %.1v, facing %.2f, camera %.1v" % [f, r[0], at, atan2(way.x, way.z), main.rig.camera.global_position])
					for t: String in _around(main.rig.camera.global_position):
						print("      inside " + t)
		print("%s  %s %s: %d stands, the flattest %.2f, longest behind the stone %d frames" % ["PASS" if bad == 0 and tried > 0 and longest <= 4 else "FAIL", r[0], c, tried, worst, longest])
		if tried == 0:
			fails += 1
	print("audit_wallcam: %d FAILED" % fails if fails > 0 else "audit_wallcam: ALL PASSED")
	get_tree().quit()


func _stand(p: EmberPlayer, at: Vector3, yaw: float, n: int) -> void:
	for i in n:
		p.global_position = at + Vector3(0, 0.04, 0)
		p.velocity = Vector3.ZERO
		p.rotation.y = yaw
		main.rig.yaw = yaw + PI
		if i == 0:
			p.reset_physics_interpolation()
			main.rig.settle()
			main.rig.yaw = yaw + PI
		GameState.hearts = GameState.max_hearts
		GameState.clear_all_messages()
		for e in get_tree().get_nodes_in_group("enemy"):
			(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
		await get_tree().physics_frame


## What the camera is inside of, or near enough: every mesh whose own box holds it.
func _around(at: Vector3) -> Array[String]:
	var got: Array[String] = []
	for n in main.area.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var box: AABB = m.mesh.get_aabb().grow(0.05)
		if box.has_point(m.global_transform.affine_inverse() * at) and box.get_longest_axis_size() < 14.0:
			got.append("a thing %.1v big at %.1v" % [box.size, m.global_transform * box.get_center()])
	return got


## How many frames in a row something solid stands between her head and the camera as it comes round behind her.
func _swing_round(p: EmberPlayer, at: Vector3, yaw: float) -> int:
	await _stand(p, at, yaw + PI, 30)
	p.rotation.y = yaw
	main.rig.face_her_way()
	var run := 0
	var most := 0
	var space := p.get_world_3d().direct_space_state
	for i in 60:
		p.global_position = at + Vector3(0, 0.04, 0)
		p.velocity = Vector3.ZERO
		p.rotation.y = yaw
		GameState.clear_all_messages()
		await get_tree().physics_frame
		var head: Vector3 = p.global_position + Vector3(0, 1.35, 0)
		var q := PhysicsRayQueryParameters3D.create(head, main.rig.camera.global_position, 1, [p.get_rid()])
		run = run + 1 if not space.intersect_ray(q).is_empty() else 0
		most = maxi(most, run)
	return most


func _edge(img: Image) -> float:
	var small: Image = img.duplicate()
	small.resize(48, 27, Image.INTERPOLATE_NEAREST)
	var n := 0
	for y in 27:
		for x in 48:
			var c: Color = small.get_pixel(x, y)
			if absf(c.r - 0.157) < 0.02 and absf(c.g - 0.051) < 0.02 and absf(c.b - 0.039) < 0.02:
				n += 1
	return n / (48.0 * 27.0)


## The share of the screen that is within a hair of its commonest colour.
func _flatness(img: Image) -> float:
	var small: Image = img.duplicate()
	small.resize(48, 27, Image.INTERPOLATE_BILINEAR)
	var seen: Dictionary = {}
	var cols: Array[Color] = []
	for y in 27:
		for x in 48:
			var col: Color = small.get_pixel(x, y)
			cols.append(col)
			var key := Vector3i(int(col.r * 14.0), int(col.g * 14.0), int(col.b * 14.0))
			seen[key] = int(seen.get(key, 0)) + 1
	var best := Vector3i.ZERO
	for key: Vector3i in seen:
		if int(seen[key]) > int(seen.get(best, 0)):
			best = key
	var mid := Color((best.x + 0.5) / 14.0, (best.y + 0.5) / 14.0, (best.z + 0.5) / 14.0)
	var near := 0
	for col in cols:
		if absf(col.r - mid.r) < 0.07 and absf(col.g - mid.g) < 0.07 and absf(col.b - mid.b) < 0.07:
			near += 1
	return near / float(cols.size())
