extends Node
## Pictures of the big halls: from the player's own view, and from high in a corner. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 1280x720 --path . res://tools/shots_big.tscn -- play shrine|understair [view ...]
## Saves screens/big_<dungeon>_<view>.png and prints how long the picture took the GPU and the CPU to draw (milliseconds).
## A view: [name, where the player (or the camera) stands, what it looks at, "p" player's view / "c" camera, what to do first]

const VIEWS := {
	"shrine": [
		["treasury", Vector3(-12.4, 0, -3.4), Vector3(-30, 1, 5), "p"], ["treasury_corner", Vector3(-29, 5.6, 10), Vector3(-14, 0.5, -6), "c"],
		["lamps", Vector3(17.5, 0, -33), Vector3(27, 1, -18), "p"], ["lamps_corner", Vector3(15.4, 6.6, -14.4), Vector3(30, -1, -34), "c"],
		["reflection", Vector3(-17.5, 0, -33), Vector3(-27, 1, -18), "p"],
		["reeds", Vector3(20.6, 0, -42.5), Vector3(40, 1, -60), "p"], ["reeds_corner", Vector3(43.6, 7.4, -64), Vector3(24, 0, -44), "c"],
		["nook", Vector3(51.6, 0, -45), Vector3(66, 1, -57), "p"], ["nook_corner", Vector3(70.6, 6.4, -41), Vector3(56, -1, -58), "c"],
		["weir", Vector3(61, 0, -33), Vector3(50, 2, -18), "p"], ["weir_corner", Vector3(46, 7.6, -33), Vector3(60, 0, -17), "c"],
		["cistern", Vector3(4, 0, -39.6), Vector3(-1, 0, -56), "p"], ["cistern_corner", Vector3(11.6, 7.2, -60), Vector3(-4, -1, -42), "c"], ["cistern_low", Vector3(3, 0, -39.6), Vector3(-1, -4, -56), "p", "low"],
		["sluice", Vector3(-15, 0, -61), Vector3(-15, 1, -75), "p"],
		["crypt", Vector3(3, -4.3, -68), Vector3(-7, -2, -80), "p", "low"], ["crypt_corner", Vector3(12.6, 5.6, -84.6), Vector3(-6, -4, -69), "c", "low"],
		["lilypassage", Vector3(-15, -4.3, -84), Vector3(-15, -3.3, -98), "p", "low"], ["lily", Vector3(-19, -4.3, -101), Vector3(-30, -2, -106), "p", "low"],
		["loft", Vector3(20, 0, -78), Vector3(36, 1, -88), "p"], ["loft_corner", Vector3(40.4, 6.2, -92.8), Vector3(24, 0, -76), "c"],
		["span", Vector3(-19.6, 0, -76), Vector3(-34, 0, -86), "p"], ["span_corner", Vector3(-44, 7, -73), Vector3(-24, -2, -90), "c"],
		["pike", Vector3(-42, 0, -65.6), Vector3(-28, 0, -48), "p"], ["pike_corner", Vector3(-19.6, 8.0, -40.6), Vector3(-36, -1, -60), "c"],
		["well", Vector3(2, -4.3, -94), Vector3(-6, -3, -108), "p", "low"], ["well_corner", Vector3(12.6, 5.8, -93.6), Vector3(-6, -4, -112), "c", "low"],
		["cells", Vector3(23.4, -4.3, -49), Vector3(38, -3.3, -55), "p", "low"], ["cells_corner", Vector3(44.6, -1.9, -40.4), Vector3(28, -4, -58), "c", "low"], ["mill", Vector3(50, -4.3, -66), Vector3(64, 0, -78), "p", "low"], ["mill_corner", Vector3(69, 8.4, -66.5), Vector3(54, -3, -84), "c", "low"],
		["threedoors", Vector3(20, 0, -104), Vector3(38, 1, -122), "p"], ["threedoors_corner", Vector3(43.4, 7.6, -102), Vector3(26, 0, -124), "c"], ["threedoors_tablet", Vector3(32, 0, -110), Vector3(32, 1.5, -127), "p"],
		["longwater", Vector3(36, 0, -132.6), Vector3(30, 0, -150), "p"], ["longwater_corner", Vector3(22.4, 8.4, -157.6), Vector3(38, -1, -136), "c"],
		["warden", Vector3(32, 0, -165), Vector3(32, 1, -184), "p"], ["warden_corner", Vector3(18, 9.6, -167), Vector3(40, 0, -192), "c"], ["warden_side", Vector3(17, 0, -190), Vector3(38, 2, -174), "p"]],
	"understair": [
		["street", Vector3(0, 18, -9.4), Vector3(2, 19, -28), "p"], ["street_corner", Vector3(8.6, 24.6, -30), Vector3(-6, 18, -12), "c"],
		["tallow", Vector3(18.6, 18, -20), Vector3(33, 19, -22), "p"], ["tallow_corner", Vector3(36.4, 25, -11.6), Vector3(23, 18.6, -28), "c"],
		["dipping", Vector3(47, 18, -15.4), Vector3(58, 18, -4), "p"], ["dipping_corner", Vector3(63, 24, 1), Vector3(48, 17.4, -14), "c"],
		["court", Vector3(29, 18, -0.6), Vector3(14, 18.6, 10), "p"], ["court_corner", Vector3(12, 25.4, 14), Vector3(27, 18.4, -1), "c"],
		["eggshell", Vector3(-28, 9, -30.6), Vector3(-29, 9, -14), "p"], ["eggshell_corner", Vector3(-19, 14, -12.8), Vector3(-34, 8, -28), "c"],
		["quiet", Vector3(-28, 9, -67), Vector3(-34, 10, -84), "p"], ["quiet_corner", Vector3(-22, 16, -88), Vector3(-38, 9, -70), "c"],
		["garden", Vector3(17.6, 9, -47.6), Vector3(34, 10, -40), "p"], ["garden_corner", Vector3(37.4, 16.6, -35), Vector3(22, 9, -53), "c"],
		["lantern", Vector3(28, 9, -68.6), Vector3(28, 10, -86), "p"], ["lantern_corner", Vector3(37.4, 15.6, -69), Vector3(22, 9, -85), "c"],
		["walk", Vector3(0, 9, -64.4), Vector3(0.6, 10, -96), "p"], ["walk_corner", Vector3(-6, 14.6, -100), Vector3(3, 9, -76), "c"],
		["shaft", Vector3(16, 9, -99.6), Vector3(29, 8, -103), "p"], ["shaft0", Vector3(24.6, 0, -93), Vector3(25, 2, -110), "p"], ["shaft0_corner", Vector3(33.6, 7, -94), Vector3(19, 0, -108), "c"],
		["bearers", Vector3(0, 0, -29.6), Vector3(0.6, 1, -8), "p"], ["bearers_corner", Vector3(-10, 8, -26.6), Vector3(5, 0, -10), "c"],
		["scales", Vector3(-28, 0, -67), Vector3(-34, 1, -84), "p"], ["scales_corner", Vector3(-21.6, 7.4, -87.4), Vector3(-38, 0, -70), "c"],
		["works", Vector3(20, 0, -56.4), Vector3(31, 0, -44), "p"], ["quench", Vector3(18, -9, -44.4), Vector3(34, -9, -52), "p"],
		["stage", Vector3(-18, -9, -47.6), Vector3(-34, -8, -49), "p"], ["stage_corner", Vector3(-20, -5.0, -56.0), Vector3(-35, -9, -41), "c"],
		["farbank", Vector3(-30.4, -9, -100), Vector3(-31, -8, -116), "p"], ["farbank_corner", Vector3(-22.6, -2, -117), Vector3(-37, -9, -102), "c"],
		["sleep", Vector3(0, -9, -67), Vector3(1, -7, -90), "p"], ["sleep_corner", Vector3(12.4, 3.4, -70), Vector3(-6, -8, -92), "c"], ["sleep_side", Vector3(-13, -9, -76), Vector3(8, -8, -88), "p"],
		["root", Vector3(0, -9, -105), Vector3(0, -8, -116), "p"]],
}

var main: Node
var cam: Camera3D
var low := false


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true, "wand": true, "breath": true}
	GameState.max_hearts = 9
	GameState.heal_full()
	cam = Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	var args: Array = Array(OS.get_cmdline_user_args())
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for id: String in VIEWS:
		if not args.has(id):
			continue
		await main.goto(id, true)
		var d: Node3D = main.area
		main.hud.visible = false
		for v: Array in VIEWS[id]:
			if args.size() > 2 and not args.has(v[0]):
				continue
			await _first(d, str(v[4]) if v.size() > 4 else "")
			var at: Vector3 = v[1]
			var to: Vector3 = v[2]
			var p: EmberPlayer = main.player
			p.frozen = true
			p.visible = v[3] == "p"
			var way: Vector3 = (to - at) * Vector3(1, 0, 1)
			if v[3] == "p":
				main.rig.camera.make_current()
				p.rotation.y = atan2(way.x, way.z)
				main.rig.yaw = atan2(-way.x, -way.z)
				main.rig.pitch = -0.24
				p.global_position = at
				main.rig.settle()
				main.rig.yaw = atan2(-way.x, -way.z)
			else:
				cam.look_at_from_position(at, to)
				cam.make_current()
			for i in 60:
				p.global_position = at + Vector3(0, 0.02, 0)
				p.velocity = Vector3.ZERO
				GameState.hearts = GameState.max_hearts
				GameState.clear_all_messages()
				for e in get_tree().get_nodes_in_group("enemy"):
					if e is Node3D:
						(e as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
				await get_tree().physics_frame
			await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://screens/big_%s_%s.png" % [id, v[0]])
			print("PIC %s %s   gpu %.2f  cpu %.2f  draws %d" % [id, v[0], RenderingServer.viewport_get_measured_render_time_gpu(vp), RenderingServer.viewport_get_measured_render_time_cpu(vp), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


func _first(d: Node3D, what: String) -> void:
	if d is Shrine and (what == "low") == (d as Shrine)._tide_high:
		(d as Shrine)._toggle_tide()
		for i in 460:
			GameState.clear_all_messages()
			await get_tree().physics_frame
