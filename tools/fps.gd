extends Node
## Frame time at a few places, turning once round, with the graphics card's own time and how much is drawn.
##   ./godot --path . --resolution 1280x720 res://tools/fps.tscn -- play [village hollow town field nestwood gorge sanctum shrine forge heartwood]
## Needs a window and, for numbers that mean anything, a quiet machine.

const SPOTS: Array = [["village", Vector3(0, 0, 8), PI], ["village", Vector3(-16, 0, 2), 0.8], ["hollow", Vector3(0, 0, 40), 0.0], ["town", Vector3(-30, 0, 0), -PI / 2.0], ["field", Vector3(-300, 0, 0), -PI / 2.0], ["field", Vector3(250, 0, 250), 0.0], ["nestwood", Vector3(0, 0, 20), 0.0], ["gorge", Vector3(0, 0, 0), 0.0],
	["sanctum", Vector3(0, 0, -88), 0.0, true], ["shrine", Vector3(32, 0, -114), 0.0, true], ["forge", Vector3(64, 0, -64), 0.0, true], ["heartwood", Vector3(-28, 9, -30), 0.0, true],
	["keep", Vector3(0, 0.1, -2.2), 0.0, true], ["aerie", Vector3(0, 0.1, 34.2), 0.0, true], ["understair", Vector3(0, 18.1, 2.0), 0.0, true],
	["thehollow", Vector3(4, 40, -24), 0.0, true], ["thehollow", Vector3(-31, 0, -52), 0.0, true]]          # (true: the height is given too, for a place with floors above floors)


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var want: PackedStringArray = OS.get_cmdline_user_args()
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 30:
		await get_tree().process_frame
	for a: String in want:
		if a.begins_with("g="):                       # g=0 Low, g=1 Medium, g=2 High (the tests' own default)
			Settings.graphics = clampi(int(a.get_slice("=", 1)), 0, 2)
			Settings.apply_graphics()
			want.remove_at(want.find(a))
			print("FPS graphics: %s" % Settings.GRAPHICS_NAMES[Settings.graphics])
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for e: Array in SPOTS:
		if want.size() > 1 and not want.has(str(e[0])):
			continue
		await main.goto(e[0], true)
		var p: Vector3 = e[1]
		p.y = (p.y if e.size() > 3 else float(main.area.call("height_at", p.x, p.z))) + 0.2
		main.player.global_position = p
		main.rig.yaw = e[2]
		for i in 260:
			await get_tree().process_frame
		GameState.clear_all_messages()
		var worst := 0.0
		var gpu := 0.0
		var prims := 0.0
		var t0: int = Time.get_ticks_usec()
		for i in 300:
			main.rig.yaw += TAU / 300.0
			var t1: int = Time.get_ticks_usec()
			await get_tree().process_frame
			worst = maxf(worst, (Time.get_ticks_usec() - t1) / 1000.0)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 300.0
			prims += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 300.0e6
		var ms: float = (Time.get_ticks_usec() - t0) / 300000.0
		print("FPS %-8s %s  %.1f ms (%.0f fps), worst %.1f ms, card %.2f ms, %.2f M triangles, draws %d" % [e[0], p.round(), ms, 1000.0 / ms, worst, gpu, prims, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()
