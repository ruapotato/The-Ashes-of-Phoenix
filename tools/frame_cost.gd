extends Node
## What a room costs to draw: stands her in it, turns her once about, and prints the graphics card's and the processor's
## time a frame (the middle one of many). Needs a window.
##   ./godot --disable-vsync --resolution 1280x720 --path . res://tools/frame_cost.tscn -- play forge "0,0,-24" "0,-4,-16" ...

var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	var args: Array = Array(OS.get_cmdline_user_args())
	var id: String = args[1]
	await main.goto(id, true)
	for i in 30:
		await get_tree().physics_frame
	main.area.set_process(false)
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for a: String in args.slice(2):
		var v: PackedStringArray = a.split(",")
		main.player.frozen = true
		main.player.global_position = Vector3(float(v[0]), float(v[1]) + 0.05, float(v[2]))
		if main.area.has_method("_show_rooms"):
			main.area.set("here", main.area.call("room_at", main.player.global_position))
			main.area.call("_show_rooms")
		main.rig.settle()
		var gpu: Array = []
		var cpu: Array = []
		var calls := 0
		for i in 160:
			main.rig.yaw = TAU * i / 160.0
			GameState.clear_all_messages()
			await get_tree().process_frame
			if i > 10:
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
				calls = maxi(calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		gpu.sort()
		cpu.sort()
		print("COST %s %-16s gpu %.2f ms (worst tenth %.2f)  cpu %.2f ms  at most %d draw calls" % [id, a, gpu[gpu.size() / 2], gpu[gpu.size() * 9 / 10], cpu[cpu.size() / 2], calls])
	get_tree().quit()
