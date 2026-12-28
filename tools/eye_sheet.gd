extends Node
## Pictures as the player sees things, many at a time. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 640x360 --path . res://tools/eye_sheet.tscn -- play out=/abs/dir [hour=11] [flags=a,b] ...
##   exit=area<prev            arrive in `area` from `prev` as the game does it, and look through the game's own camera
##   grid=area:x0,z0,x1,z1,step  set her down every `step` metres and look at her from five metres behind, turning as it goes
##   at=area:x,z,yaw[,y]       one place (y: set down from this height instead of from above the land)
## Files are <out>/<kind>_<area>_<...>.png; put them together with `montage`.

var main: Node
var out := "res://screens"


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		GameState.clear_all_messages()


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.set_time(11.0)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true}
	var jobs: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("hour="):
			GameState.set_time(float(a.substr(5)))
		elif a.begins_with("flags="):
			for f in a.substr(6).split(","):
				GameState.flags[f] = true
		elif a.contains("="):
			jobs.append(a)
	var e: EmberPlayer = main.player
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 900.0
	add_child(cam)
	for j: String in jobs:
		var kind: String = j.get_slice("=", 0)
		var what: String = j.get_slice("=", 1)
		if kind == "exit":
			var area: String = what.get_slice("<", 0)
			var prev: String = what.get_slice("<", 1)
			await main.goto(prev, true)
			await frames(10)
			await main.goto(area, true)
			cam.clear_current(true)
			main.hud.visible = false
			await frames(90)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/exit_%s_from_%s.png" % [out, area, prev])
			print("exit %s<%s: she stands at %s, facing %.2f" % [area, prev, e.global_position, e.rotation.y])
			continue
		var area2: String = what.get_slice(":", 0)
		var n: PackedFloat64Array = what.get_slice(":", 1).split_floats(",")
		if main.area_name != area2:
			await main.goto(area2, true)
			await frames(20)
		main.hud.visible = false
		var pts: Array = []
		if kind == "at":
			pts.append([n[0], n[1], n[2], n[3] if n.size() > 3 else 1e9])
		else:
			var k := 0
			var z: float = n[1]
			while z <= n[3] + 0.01:
				var x: float = n[0]
				while x <= n[2] + 0.01:
					pts.append([x, z, k * 2.4, 1e9])
					k += 1
					x += n[4]
				z += n[4]
		for p: Array in pts:
			var x2: float = p[0]
			var z2: float = p[1]
			var top: float = float(p[3]) if float(p[3]) < 1e8 else float(main.area.call("height_at", x2, z2)) + 30.0
			var q := PhysicsRayQueryParameters3D.create(Vector3(x2, top, z2), Vector3(x2, top - 140.0, z2), 1)
			q.exclude = [e.get_rid()]
			var hit: Dictionary = e.get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty():
				continue
			e.global_position = hit["position"] + Vector3(0, 0.4, 0)
			e.velocity = Vector3.ZERO
			e.rotation.y = float(p[2])
			e.frozen = false
			await frames(40)
			var at: Vector3 = e.global_position
			if Vector2(at.x - x2, at.z - z2).length() > 6.0:
				continue                         # (she was put back: not a place)
			e.rotation.y = float(p[2])
			var f: Vector3 = Vector3(sin(float(p[2])), 0, cos(float(p[2])))
			var from: Vector3 = at - f * 5.0 + Vector3(0, 2.3, 0)
			# (the game's camera does not go into the ground or a wall either)
			var q2 := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.5, 0), from, 1)
			q2.exclude = [e.get_rid()]
			var h2: Dictionary = e.get_world_3d().direct_space_state.intersect_ray(q2)
			if not h2.is_empty():
				from = (h2["position"] as Vector3).lerp(at + Vector3(0, 1.5, 0), 0.15)
			cam.look_at_from_position(from, at + Vector3(0, 1.45, 0) + f * 2.0)
			cam.make_current()
			await frames(6)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s_%+04d_%+04d.png" % [out, kind, area2, int(round(x2)), int(round(z2))])
	print("eye sheet done")
	get_tree().quit()
