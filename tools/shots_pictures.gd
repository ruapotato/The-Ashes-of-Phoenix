extends Node
## Every painting, mural, drawing and carving somebody can look at, from where she would stand to look at it.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 960x540 --path . res://tools/shots_pictures.tscn -- play village field ...
## -> screens/picture_<area>_<n>.png, and a line for each with what it says it is. Also says what stands in the way.

const WORDS: Array[String] = ["paint", "picture", "mural", "drawing", "carving", "back wall", "portrait", "panel", "frieze"]


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true, "breath": true}
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 58.0
	add_child(cam)
	for area: String in OS.get_cmdline_user_args().slice(1):
		await main.goto(area, true)
		GameState.set_time(10.0)
		for i in 30:
			GameState.clear_all_messages()
			await get_tree().physics_frame
		var n := 0
		for it: Interactable in main.area.find_children("*", "Interactable", true, false):
			var p: String = it.prompt.to_lower()
			if not WORDS.any(func(w: String) -> bool: return p.contains(w)):
				continue
			n += 1
			var b: Basis = (it.get_parent() as Node3D).global_basis.orthonormalized()
			var at: Vector3 = it.global_position
			var eye: Vector3 = at + b.z * 2.6 + Vector3(0, 0.7, 0)
			var to: Vector3 = at - b.z * 0.9 + Vector3(0, 0.45, 0)
			main.player.global_position = eye + b.x * 6.0
			main.player.velocity = Vector3.ZERO
			main.player.visible = false
			main.player.frozen = true
			cam.look_at_from_position(eye, to)
			cam.make_current()
			for i in 24:
				GameState.clear_all_messages()
				main.player.global_position = eye
				await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://screens/picture_%s_%02d.png" % [area, n])
			var way: Array[String] = []
			for off: float in [-0.7, 0.0, 0.7]:
				var hit: Dictionary = cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye + b.z * 3.0 + b.x * off, at + b.x * off + b.z * 0.2, 1, [main.player.get_rid()]))
				if not hit.is_empty():
					way.append("%s at %.1f m" % [(hit["collider"] as Node).name, (hit["position"] as Vector3).distance_to(at)])
			print("PICTURE %s %02d | %s | %s | in the way: %s" % [area, n, it.prompt, at.round(), way])
	get_tree().quit()
