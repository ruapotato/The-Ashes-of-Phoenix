extends Node
## Pictures from any spot in a dungeon, and how long a frame takes there. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --path . res://tools/shots_at.tscn -- play <dungeon> <list> [name ...]
## The list is a text file, a line to a picture:   name  cam|her  x y z  to-x to-y to-z  [fight]
## "cam" looks from the first spot at the second; "her" stands Ember there, facing the second, seen as the player sees her.
## Saves screens/<name>.png. With "fight" at the end, foes are left as they are; otherwise the room is kept quiet.

var main: Node
var cam: Camera3D


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true}
	GameState.max_hearts = 12
	GameState.heal_full()
	cam = Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	var args: Array = Array(OS.get_cmdline_user_args())
	var only: Array = args.slice(3)
	await main.goto(str(args[1]), true)
	for i in 30:
		await get_tree().physics_frame
	for line: String in FileAccess.get_file_as_string(str(args[2])).split("\n", false):
		var w: PackedStringArray = line.split(" ", false)
		if w.size() < 8 or w[0].begins_with("#") or not only.is_empty() and not only.has(w[0]):
			continue
		await _one(w[0], w[1] == "her", Vector3(float(w[2]), float(w[3]), float(w[4])), Vector3(float(w[5]), float(w[6]), float(w[7])), w.size() > 8)
	get_tree().quit()


func _one(name_: String, her: bool, at: Vector3, to: Vector3, fight: bool) -> void:
	var p: EmberPlayer = main.player
	main.hud.visible = false
	p.visible = her
	p.frozen = not fight
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	var d: Vector3 = to - at
	if her:
		p.rotation.y = atan2(d.x, d.z)
		main.rig.yaw = atan2(-d.x, -d.z)
		main.rig.settle()
		main.rig.yaw = atan2(-d.x, -d.z)
		(main.rig.find_children("*", "Camera3D", true, false)[0] as Camera3D).make_current()
	else:
		cam.look_at_from_position(at, to)
		cam.make_current()
	for i in (150 if fight else 45):
		if not her:
			p.global_position = at
			p.velocity = Vector3.ZERO
		GameState.heal_full()
		GameState.clear_all_messages()
		if not fight:
			for e: Node in get_tree().get_nodes_in_group("enemy"):
				(e as Node3D).visible = false
				e.process_mode = Node.PROCESS_MODE_DISABLED
		await get_tree().physics_frame
	var t0: int = Time.get_ticks_usec()
	for i in 60:
		await get_tree().process_frame
	print("SHOT %s  %.1f ms a frame, %d draws" % [name_, (Time.get_ticks_usec() - t0) / 60000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/%s.png" % name_)
