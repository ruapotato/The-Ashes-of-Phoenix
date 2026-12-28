extends Node
## Every room of a dungeon twice: as the player sees it from where she would wake in it, and across it from high in a
## corner. Pictures go to screens/big_<dungeon>_<room>.png and ..._corner.png.
##   ./godot --disable-vsync --resolution 1280x720 --path . res://tools/shots_big.tscn -- play <dungeon> [room ...] [calm]

var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.time_scale = 0.0
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var id: String = args[1]
	GameState.flags["dng_" + id] = {"quarter": true, "kin": true}          # (nobody shuts a door on the camera)
	await main.goto(id, true)
	var d: Node3D = main.area
	var ember: EmberPlayer = main.player
	var rig: FollowCamera = main.rig
	for pk: Dictionary in d.get("_packs"):
		pk["done"] = true
	for s: Dictionary in d.get("_says"):
		s["done"] = true
	d.set_process(true)
	var eye := Camera3D.new()
	eye.fov = 78.0
	add_child(eye)
	var names: Array = []
	for k: String in d.get("rooms"):
		if args.size() < 3 or args.has(k):
			names.append(k)
	for k: String in names:
		var r: Variant = d.get("rooms")[k]
		var at: Vector3 = r.back if r.back != Vector3.ZERO else r.c + Vector3(0, 0.3, r.rz * 0.75)
		var to: Vector3 = r.c - at
		var yaw: float = atan2(-to.x, -to.z)
		for f: Dictionary in d.get("_fight_pots"):          # a sealed fight: from inside, not from outside its door
			var p: Vector3 = f["spots"][0]
			if absf(p.y - r.c.y) < 2.0 and absf(p.x - r.c.x) < r.rx and absf(p.z - r.c.z) < r.rz:
				at = r.c + Vector3(0.6, 0.3, r.rz * 0.6)
				yaw = 0.06
		for s: Array in [["boss_state", 3], ["quarter_state", 2], ["other_state", 2]]:
			if d.get(s[0]) != null:
				d.set(s[0], s[1])
		ember._invuln = 99.0
		rig.pitch = -0.12
		ember.global_position = at
		ember.velocity = Vector3.ZERO
		ember.rotation.y = yaw + PI
		rig.yaw = yaw
		rig.global_position = at + Vector3(0, 1.35, 0)
		for i in 30:
			GameState.clear_all_messages()
			ember._invuln = 9.0
			await get_tree().physics_frame
		await _save("big_%s_%s" % [id, k], d.get("here"))
		var old: Camera3D = get_viewport().get_camera_3d()
		var a: float = yaw + PI * 0.75
		eye.global_position = r.c + Vector3(sin(a) * r.rx * 0.80, minf(r.h * 0.62, 7.5), cos(a) * r.rz * 0.80)
		eye.look_at(r.c + Vector3(0, 0.6, 0))
		eye.current = true
		await _save("big_%s_%s_corner" % [id, k], d.get("here"))
		old.current = true
	get_tree().quit()


func _save(name_: String, here: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/%s.png" % name_)
	print("saved ", name_, "  in ", here, "  fps ", Engine.get_frames_per_second(), "  draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
