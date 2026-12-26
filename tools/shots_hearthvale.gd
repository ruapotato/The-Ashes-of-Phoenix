extends Node
## Review images of Hearthvale and Northvale's opening: interiors, the well, the pond, the barrow, the courses,
## both sides of the north gate. Usage: ./godot --path . res://tools/shots_hearthvale.tscn -- play [name ...]
## With no name, every view is rendered into res://screens/hv_<name>.png.

const OUT := "res://screens/"

var main: Node
var ember: EmberPlayer
var rig: FollowCamera


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var want: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a != "play":
			want.append(a)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	ember = main.player
	rig = main.rig
	for v: Array in _views():
		if not want.is_empty() and not want.has(str(v[0])):
			continue
		await _view(v)
	get_tree().quit()


## [name, area, Ember's position (y < -100: on the ground), camera yaw, pitch, distance, items]
func _views() -> Array:
	var both: Array = ["emberblade", "wingshield"]
	return [
		["spawn", "village", Vector3(-8.0, -999, 10.2), atan2(8.0, -20.2) + PI, -0.22, 5.0, []],
		["flowers", "village", Vector3(6.5, -999, -15.5), 0.6, -0.55, 3.2, []],
		["roost_climb", "village", Vector3(-7.5, -999, -15.0), -2.2, -0.05, 9.0, []],
		["roost_top", "village", Vector3(1.4, 5.3, -7.1), 2.6, -0.45, 6.0, []],
		["well", "village", Vector3(-0.2, -999, 8.0), 0.75, -0.42, 5.5, []],
		["well_rim", "village", Vector3(-3.17 + 2.3, -999, 4.75 + 2.0), 0.85, -0.95, 3.0, []],
		["pond", "village", Vector3(21.5, -999, 24.5), 0.0, -0.32, 7.5, []],
		["pond_wade", "village", Vector3(18.8, -1.3, 15.6), 0.9, -0.5, 4.5, []],
		["pond_posts", "village", Vector3(21.8, 0.1, 20.0), 0.15, -0.5, 5.0, []],
		["roofs_stack", "village", Vector3(-20.5, -999, 6.0), -2.0, -0.2, 6.5, []],
		["roofs_run", "village", Vector3(-11.6, 3.0, 13.5), -2.75, -0.42, 6.5, []],
		["roofs_far", "village", Vector3(-7.0, 6.5, 25.0), 0.4, -0.5, 7.0, []],
		["house_ember", "village", Vector3(-7.6, -999, 13.4), 1.05, -0.08, 5.5, []],
		["house_maren", "village", Vector3(6.4, -999, 6.2), -1.55, -0.08, 5.0, []],
		["house_children", "village", Vector3(-11.8, -999, -3.6), 1.35, -0.08, 5.5, []],
		["house_smithy", "village", Vector3(8.2, -999, -8.6), -1.1, -0.06, 6.0, []],
		["house_birds", "village", Vector3(-4.6, -999, 17.4), 2.9, -0.08, 5.5, []],
		["house_tolle", "village", Vector3(6.4, -999, 16.6), -2.75, -0.08, 6.0, []],
		["plaza_north", "village", Vector3(1.0, -999, 8.0), -0.55, -0.05, 6.0, []],
		["plaza_south", "village", Vector3(1.0, -999, 3.0), 3.14, -0.05, 6.0, []],
		["shrine_plinth", "village", Vector3(-26.4, -999, -20.7), 0.89, -0.4, 3.2, []],
		["barrow_door", "village", Vector3(-18.4, -999, -12.4), 0.785, -0.05, 4.5, []],
		["gate_shut", "village", Vector3(-0.6, -999, -56.5), 0.0, -0.12, 7.0, []],
		["gate_open", "village", Vector3(0.0, -999, -57.5), 0.0, -0.12, 7.0, both],
		["gate_from_north", "village", Vector3(0.0, -999, -60.0), PI, -0.1, 5.0, both],
		["northvale_gate", "hollow", Vector3(0.0, -999, 64.5), PI, -0.12, 7.0, both],
		["northvale_arrive", "hollow", Vector3(0.0, -999, 68.0), 0.0, -0.1, 5.0, both],
		["northvale_road", "hollow", Vector3(0.0, -999, 40.0), 0.0, -0.3, 9.0, both],
		["granny", "village", Vector3(26.2, -999, 18.0), -2.2, -0.2, 4.5, []],
		["washing", "village", Vector3(1.0, -999, 29.5), 0.2, -0.2, 6.0, []],
		["in_home", "home", Vector3(0.0, 0.1, 2.6), 0.0, -0.3, 4.5, []],
		["in_home_bed", "home", Vector3(-0.8, 0.1, -0.8), -0.9, -0.3, 4.0, []],
		["in_smithy", "smithy", Vector3(0.0, 0.1, 2.4), 0.0, -0.25, 4.5, []],
		["in_smithy_sold", "smithy", Vector3(0.6, 0.1, 0.5), 0.2, -0.3, 3.0, both],
		["shop_menu", "smithy", Vector3(0.0, 0.1, 0.6), 0.0, -0.25, 4.5, [], 57, 0],
		["shop_menu_poor", "smithy", Vector3(0.0, 0.1, 0.6), 0.0, -0.25, 4.5, [], 4, 1],
		["shop_menu_sold", "smithy", Vector3(0.0, 0.1, 0.6), 0.0, -0.25, 4.5, both, 12, 2],
		["shop_vessa", "town", Vector3(4.0, -999, -7.0), 0.0, -0.25, 4.5, [], 57, 1],
		["shop_cuthbert", "pyre", Vector3(36.0, -999, 0.0), 0.0, -0.25, 4.5, [], 75, 0],
		["shop_merrin", "shore", Vector3(-16.0, 1.5, -78.0), 0.0, -0.25, 4.5, [], 75, 0],
		["shop_gil", "canyon", Vector3(0.0, 80.0, 0.0), 0.0, -0.25, 4.5, [], 75, 0],
		["in_maren", "house_maren", Vector3(0.0, 0.1, 2.6), 0.0, -0.3, 4.5, []],
		["in_pip", "house_pip", Vector3(0.0, 0.1, 2.6), 0.3, -0.3, 4.5, []],
		["in_tolle", "house_tolle", Vector3(0.0, 0.1, 2.6), -0.3, -0.3, 4.5, []],
		["barrow_well", "barrow", Vector3(1.8, 0.1, -1.6), -2.6, -0.1, 5.0, []],
		["barrow_cistern", "barrow", Vector3(0.0, 0.1, -6.6), 0.0, -0.42, 6.0, []],
		["barrow_watchers", "barrow", Vector3(-1.2, 0.1, -31.2), -0.15, -0.3, 6.0, []],
		["barrow_ledge", "barrow", Vector3(4.4, 1.9, -33.2), -0.9, -0.35, 4.5, []],
		["barrow_rest", "barrow", Vector3(-1.8, 0.1, -48.2), -0.7, -0.3, 4.5, []],
	]


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _view(v: Array) -> void:
	GameState.items = {}
	for id: String in v[6]:
		GameState.items[id] = true
	GameState.set_time(10.0)
	Barrow.arrival = "well"
	await main.goto(str(v[1]), true)
	await _frames(10)
	GameState.clear_all_messages()
	var p: Vector3 = v[2]
	if p.y < -100.0:
		p.y = main.area.height_at(p.x, p.z) + 0.3
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	rig.yaw = float(v[3])
	rig.pitch = float(v[4])
	rig.distance = float(v[5])
	ember.rotation.y = float(v[3]) + PI
	await _frames(40)
	GameState.clear_all_messages()
	await _frames(3)
	if v.size() > 7:                 # a shop: [... , what is in her purse, which ware is chosen]
		GameState.sunstones = int(v[7])
		GameState.max_hearts = 4
		GameState.hearts = 2
		GameState.chips = 1
		match str(v[1]):
			"smithy":
				(main.area as Interior).orra_shop()
			"town":
				(main.area as Town).open_vessa()
			"pyre":
				(main.area as MountPyre).town.open_shop()
			"shore":
				(main.area as FarShore).tale.open_shop()
			"canyon":
				(main.area as Canyon).camp.open_shop()
		ShopMenu.current.sel = int(v[8])
		for i in 30:
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "hv_" + str(v[0]) + ".png")
	print("saved hv_", v[0], ".png")
	if ShopMenu.is_open():
		ShopMenu.current.leave()
		await _frames(20)
