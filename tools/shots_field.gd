extends Node
## Sunreach Field from a few places, as the player sees it, with the time a frame takes on the graphics card.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 1280x720 --path . res://tools/shots_field.tscn -- play [name]
## -> screens/field_<name>_<n>.png

const SPOTS: Array = [[Vector2(-330, 0), 1.6], [Vector2(-150, 60), 0.4], [Vector2(60, -60), 2.6], [Vector2(180, -190), 0.9], [Vector2(-160, -110), 3.6], [Vector2(20, 180), 4.4]]


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true}
	await main.goto("field", true)
	GameState.set_time(10.0)
	WorldLife.weather = "clear"
	WorldLife.weather_left = 9999.0
	main.hud.visible = false
	var args := OS.get_cmdline_user_args()
	var tag: String = args[1] if args.size() > 1 else "now"
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var n := 0
	for s: Array in SPOTS:
		var p: Vector2 = s[0]
		main.player.global_position = Vector3(p.x, FieldLand.height(p.x, p.y) + 0.3, p.y)
		main.player.rotation.y = float(s[1])
		main.player.frozen = true
		main.rig.yaw = float(s[1]) + PI
		main.rig.pitch = -0.16
		main.rig.settle()
		for i in 60:
			GameState.clear_all_messages()
			await get_tree().process_frame
		var ms := 0.0
		for i in 40:
			await get_tree().process_frame
			ms += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 40.0
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screens/field_%s_%d.png" % [tag, n])
		print("FIELD %s %d at %s: %.2f ms on the card, %d draws" % [tag, n, p, ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		n += 1
	get_tree().quit()
