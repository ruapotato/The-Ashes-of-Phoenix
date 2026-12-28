extends Node
## Sets her down on a grid of points over a place and says where that goes wrong: she falls out of the world or through the
## land, cannot move, hangs in the air, or is hurt by standing there. Prints a map, north at the top.
##   ./godot --headless --fixed-fps 60 --path . res://tools/drop_grid.tscn -- play area=pyre box=-124,-118,124,126 step=6 [flags=a,b]
##   . fine   ^ on something well above the land   ~ swimming   h hurt   S cannot move   A hangs in the air
##   U under the land   F fell out (was put back)   space: nothing to stand on within reach (not tried)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.set_time(11.0)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true}
	var area := "pyre"
	var box := PackedFloat64Array([-100, -100, 100, 100])
	var step := 6.0
	var high := 0.0                      # for places with no land of their own: drop from this height
	for a in OS.get_cmdline_user_args():
		if a.begins_with("area="):
			area = a.substr(5)
		elif a.begins_with("box="):
			box = a.substr(4).split_floats(",")
		elif a.begins_with("step="):
			step = float(a.substr(5))
		elif a.begins_with("high="):
			high = float(a.substr(5))
		elif a.begins_with("flags="):
			for f in a.substr(6).split(","):
				GameState.flags[f] = true
	await main.goto(area, true)
	await frames(20)
	var e: EmberPlayer = main.player
	var land: bool = main.area.has_method("height_at")
	var space := e.get_world_3d().direct_space_state
	var counts := {}
	var z: float = box[1]
	print("==== %s, every %.0f m, x %.0f..%.0f (west to east), z %.0f..%.0f (down the page)" % [area, step, box[0], box[2], box[1], box[3]])
	while z <= box[3] + 0.01:
		var row := ""
		var x: float = box[0]
		while x <= box[2] + 0.01:
			var top: float = (float(main.area.call("height_at", x, z)) + 30.0) if land else high
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, top - 140.0, z), 1)
			q.exclude = [e.get_rid()]
			var hit: Dictionary = space.intersect_ray(q)
			var c := " "
			if not hit.is_empty():
				var at: Vector3 = hit["position"] + Vector3(0, 0.6, 0)
				GameState.max_hearts = 12
				GameState.heal_full()
				GameState.clear_all_messages()
				e.global_position = at
				e.velocity = Vector3.ZERO
				var floor_for := 0
				for i in 70:
					await get_tree().physics_frame
					GameState.clear_all_messages()
					floor_for = floor_for + 1 if e.is_on_floor() else 0
					if floor_for > 8:
						break
				var p: Vector3 = e.global_position
				var flat := Vector2(p.x - x, p.z - z).length()
				c = "."
				if flat > 7.0 and not bool(e.get("swimming")):
					c = "F"
				elif land and p.y < float(main.area.call("height_at", p.x, p.z)) - 1.5:
					c = "U"
				elif GameState.hearts < 12:
					c = "h"
				elif bool(e.get("swimming")):
					c = "~"
				elif floor_for == 0:
					c = "A"
				else:
					var free := false
					for k in 8:
						var d := Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * 0.4
						if not e.test_move(e.global_transform, d) or not e.test_move(Transform3D(e.global_basis, p + Vector3(0, 0.35, 0)), d):
							free = true
							break
					if not free:
						c = "S"
					elif land and p.y > float(main.area.call("height_at", p.x, p.z)) + 2.0:
						c = "^"
				if c in ["F", "U", "S", "A", "h"]:
					print("  %s at %.1f, %.1f (set down at y %.1f, ended %s, hearts %d)" % [c, x, z, at.y, p, GameState.hearts])
				counts[c] = int(counts.get(c, 0)) + 1
			row += c
			x += step
		print("|" + row + "|")
		z += step
	print("==== %s: %s" % [area, counts])
	get_tree().quit()
