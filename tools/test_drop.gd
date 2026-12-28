extends Node
## Sets her down on a grid of points all over an area and tries to walk away from each, four ways, jumping. Says where she
## falls through the ground, and where nothing moves her.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_drop.tscn -- play area=village [step=8] [reach=70] [top=80] [x0= x1= z0= z1=]
## `reach`: only points this near the middle. `top`: how high the line down to the ground begins (under a roof or a rim). Prints one FOUND line per place and a count at the end.

var main: Node
var ember: EmberPlayer


func _ready() -> void:
	var area := "village"
	var step := 8.0
	var reach := 70.0
	var box := [-1e9, 1e9, -1e9, 1e9]
	var top := 80.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("area="):
			area = a.substr(5)
		elif a.begins_with("step="):
			step = float(a.substr(5))
		elif a.begins_with("top="):
			top = float(a.substr(4))
		elif a.begins_with("reach="):
			reach = float(a.substr(6))
		for k in 4:
			if a.begins_with(["x0=", "x1=", "z0=", "z1="][k]):
				box[k] = float(a.substr(3))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true}
	await main.goto(area, true)
	ember = main.player
	var space := ember.get_world_3d().direct_space_state
	var found := 0
	var tried := 0
	var x: float = maxf(-reach, box[0])
	while x <= minf(reach, box[1]):
		var z: float = maxf(-reach, box[2])
		while z <= minf(reach, box[3]):
			z += step
			var p := Vector2(x, z - step)
			if p.length() > reach:
				continue
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, top, p.y), Vector3(p.x, -40.0, p.y), 1, [ember.get_rid()]))
			if hit.is_empty():
				continue
			if main.area_name != area or main._busy:
				for i in 200:
					await get_tree().physics_frame
					if not main._busy:
						break
				await main.goto(area, true)
				ember = main.player
				space = ember.get_world_3d().direct_space_state
			tried += 1
			var at: Vector3 = (hit["position"] as Vector3) + Vector3(0, 0.3, 0)
			GameState.clear_all_messages()
			GameState.heal_full()
			ember.frozen = false
			ember.global_position = at
			ember.velocity = Vector3.ZERO
			for i in 25:
				await get_tree().physics_frame
			if main.area_name != area:
				continue
			var rest: Vector3 = ember.global_position
			if rest.y < at.y - 3.0 and not ember.swimming and rest.distance_to(at) < 40.0:
				# is there something over her now that was under her before?
				var over: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(rest + Vector3(0, 0.5, 0), Vector3(rest.x, at.y + 1.0, rest.z), 1, [ember.get_rid()]))
				if not over.is_empty():
					found += 1
					print("FOUND fell through at %s: set down at y %.1f, now at %s under %s" % [p, at.y, rest.snappedf(0.1), (over["collider"] as Node).name])
			var far := 0.0
			for way: String in ["move_forward", "move_back", "move_left", "move_right"]:
				Input.action_press(way)
				for i in 26:
					if i == 6 or i == 18:
						Input.action_press("jump")
					elif i == 9 or i == 21:
						Input.action_release("jump")
					await get_tree().physics_frame
				Input.action_release(way)
				Input.action_release("jump")
				far = maxf(far, ember.global_position.distance_to(rest))
				if far > 1.0 or main.area_name != area:
					break
			if far < 0.6 and main.area_name == area and not ember.frozen:
				found += 1
				print("FOUND cannot move at %s (y %.1f, floor %s, swimming %s): %.2f m in four tries, standing on %s" % [p, rest.y, ember.is_on_floor(), ember.swimming, far, (hit["collider"] as Node).name])
		x += step
	print("==== %s: %d places tried, %d found" % [area, tried, found])
	get_tree().quit()
