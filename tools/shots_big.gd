extends Node
## Pictures of the rooms of the Forge and the Heartwood, from her own camera and from up in a corner. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 1280x720 --path . res://tools/shots_big.tscn -- play forge|heartwood [room ...]
## screens/big_<dungeon>_<room>.png (her view) and big_<dungeon>_<room>_corner.png. Also prints how long a frame takes to draw.

## name, where she stands, where she looks, where the corner camera hangs, what it looks at
const FORGE: Array = [
	["court", Vector3(0, 0, -23.5), Vector3(0, 0, -40), Vector3(-17.5, 6.5, -42.5), Vector3(4, 0, -30)],
	["wall", Vector3(-35.5, 0, -39.5), Vector3(-44, 0, -28), Vector3(-48.8, 6.0, -21.2), Vector3(-34, 0, -36)],
	["wall_east", Vector3(-24.6, 0, -25.0), Vector3(-29, 0, -33), Vector3(-24.0, 6.0, -21.0), Vector3(-30, 1, -36)],
	["rest", Vector3(-34, 0, -47.5), Vector3(-34, 0, -58), Vector3(-43.0, 5.2, -47.0), Vector3(-31, 0, -58)],
	["tub", Vector3(-49.6, 0, -53), Vector3(-60, 0, -58), Vector3(-49.0, 6.0, -47.0), Vector3(-60, 0, -60)],
	["yard", Vector3(-38, 0, -65.5), Vector3(-29, 0, -80), Vector3(-21.0, 9.5, -65.0), Vector3(-34, 0, -80)],
	["furnace", Vector3(54, 0, -52), Vector3(66, 0, -70), Vector3(76.6, 7.5, -51.4), Vector3(60, 0, -70)],
	["furnace_board", Vector3(61.0, 0, -70.0), Vector3(61.0, 0, -78), Vector3(51.4, 7.5, -76.6), Vector3(70, 0, -58)],
	["coal", Vector3(74, 0, -46.5), Vector3(68, 0, -36), Vector3(81.0, 5.6, -47.0), Vector3(66, 0, -37)],
	["temper", Vector3(83.5, 0, -66), Vector3(95, 0, -66), Vector3(83.0, 6.0, -74.0), Vector3(94, 0, -62)],
	["casting", Vector3(54, 0, -94), Vector3(40, 0, -94), Vector3(48.0, 7.4, -83.6), Vector3(40, 0, -98)],
	["striker", Vector3(43, 0, -72.5), Vector3(32, 0, -58), Vector3(46.8, 7.2, -47.4), Vector3(30, 0, -64)],
	["cell", Vector3(13.5, 0, -16), Vector3(26, 0, -8), Vector3(13.0, 6.0, 1.0), Vector3(26, 0, -12)],
	["bellows", Vector3(-55.5, 0, -33), Vector3(-79, 2, -33), Vector3(-55.0, 9.5, -24.8), Vector3(-72, 2, -36)],
	["crucible", Vector3(0, 0, -65.6), Vector3(0, 0, -82), Vector3(-16.4, 9.5, -65.6), Vector3(4, 0, -86)],
	["pit", Vector3(44, -4, -18.5), Vector3(51, -4, -4), Vector3(61.4, 2.4, 5.4), Vector3(46, -4, -10)],
	["vault", Vector3(89.2, -4, -13), Vector3(98, -4, -13), Vector3(89.4, 1.4, -17.8), Vector3(98, -4, -9)],
	["flues", Vector3(-79, 4.5, -63.5), Vector3(-79, 4.5, -80), Vector3(-69.2, 10.8, -63.2), Vector3(-82, 4.5, -80)],
	["gallery", Vector3(-63, 9, -98), Vector3(-78, 9, -106), Vector3(-88.6, 15.6, -93.4), Vector3(-72, 9, -108)],
	["winch", Vector3(-54.5, 9, -98), Vector3(-42, 9, -101), Vector3(-39.0, 14.6, -91.0), Vector3(-48, 9, -101)],
	["crane", Vector3(56, 6.5, -28), Vector3(40, 6.5, -28), Vector3(54.0, 9.6, -40.6), Vector3(38, 4, -27)]]

var main: Node
var cam: Camera3D


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await steps(40)
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true}
	cam = Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	var args := OS.get_cmdline_user_args()
	var id := "heartwood" if args.has("heartwood") else "forge"
	await main.goto(id, true)
	await steps(20)
	main.area.set_process(false)          # (nothing wakes, nobody is thrown back)
	main.hud.visible = false
	var list: Array = FORGE if id == "forge" else main.area.call("shots_list")
	var only: Array = Array(args).filter(func(a: String) -> bool: return list.any(func(r: Array) -> bool: return r[0] == a))
	for r: Array in list:
		if not only.is_empty() and not only.has(r[0]):
			continue
		var at: Vector3 = r[1]
		var to: Vector3 = r[2]
		main.player.visible = true
		main.player.frozen = true
		main.player.global_position = at + Vector3(0, 0.05, 0)
		main.player.rotation.y = atan2(to.x - at.x, to.z - at.z)
		main.player.reset_physics_interpolation()
		main.rig.yaw = atan2(at.x - to.x, at.z - to.z)
		main.rig.pitch = -0.22
		main.rig.settle()
		main.rig.yaw = atan2(at.x - to.x, at.z - to.z)
		(main.rig.find_children("*", "Camera3D", true, false)[0] as Camera3D).make_current()
		await steps(24)
		await snap("big_%s_%s" % [id, r[0]])
		var t0: int = Time.get_ticks_usec()
		for i in 60:
			await RenderingServer.frame_post_draw
		var ms: float = (Time.get_ticks_usec() - t0) / 60000.0
		if r.size() > 3:
			main.player.visible = false
			cam.look_at_from_position(r[3], r[4])
			cam.make_current()
			await steps(8)
			await snap("big_%s_%s_corner" % [id, r[0]])
		print("%s %s: %.1f ms a frame, %d draw calls" % [id, r[0], ms, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	get_tree().quit()


func steps(n: int) -> void:
	for i in n:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func snap(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/%s.png" % name_)
