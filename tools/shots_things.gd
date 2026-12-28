extends Node
## Pictures of the things she touches: a cage being broken, foes going to ash, hearts, plants to cut, a bird in her arms,
## the shade of a cloud. Needs a window.
##   ./godot --fixed-fps 60 --resolution 1280x720 --disable-vsync --path . res://tools/shots_things.tscn -- play [cage] [deaths] [hearts] [plants] [bird] [fps] [fell] [bush]
## They go to screens/things_*.png

var main: Node
var ember: EmberPlayer
var cam: Camera3D


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func snap(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/things_%s.png" % name_)


func look(from: Vector3, at: Vector3, fov: float = 45.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, at)
	cam.make_current()


func press(act: String, n: int = 2) -> void:
	Input.action_press(act)
	await frames(n)
	Input.action_release(act)


func put(at: Vector3, face: Vector3) -> void:
	ember.velocity = Vector3.ZERO
	ember.global_position = at
	ember.rotation.y = atan2(face.x - at.x, face.z - at.z)


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute("res://screens")
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(40)
	ember = main.player
	GameState.time_scale = 0.0
	WorldLife.weather = "clear"
	WorldLife.weather_left = 99999.0
	GameState.items = {"emberblade": true, "wingshield": true}
	GameState.set_time(10.0)
	cam = Camera3D.new()
	cam.far = 600.0
	add_child(cam)
	await main.goto("village", true)
	for part: String in ["cage", "deaths", "hearts", "plants", "bird", "fps", "fell", "bush"]:
		if args.has(part):
			await call("_" + part)
	get_tree().quit()


func _cage() -> void:
	main.hud.visible = false
	var c: CagedPhoenix = null
	for n in main.area.get_children():
		if n is CagedPhoenix:
			c = n
	var p: Vector3 = c.global_position
	put(p + Vector3(1.55, 0.1, 0.8), p)
	await frames(30)
	look(p + Vector3(1.2, 1.5, 4.0), p + Vector3(0.2, 0.75, 0))
	await snap("cage_0")
	for k in 3:
		GameState.clear_all_messages()
		press("attack")
		var hp: int = c.hp
		while c.hp == hp:
			await frames(1)
		await frames(3)
		await snap("cage_%d_blow" % (k + 1))
		if k < 2:
			await frames(32)
			await snap("cage_%d_after" % (k + 1))
	look(p + Vector3(-1.0, 1.3, 3.6), p + Vector3(0.2, 0.75, 0))
	for k in 14:
		await frames(5 if k < 6 else 16)
		GameState.clear_all_messages()
		await snap("cage_free_%02d" % k)


func _hearts() -> void:
	var p: Vector3 = main.area.ground(0, 14)
	put(p + Vector3(0, 0.1, 6), p)
	GameState.max_hearts = 8
	GameState.hearts = 5
	main.hud.visible = true
	for k in 4:
		var h := HeartPickup.new()
		main.area.add_child(h)
		h.global_position = p + Vector3(-0.75 + k * 0.5, 0, 0)
		h._t = [0.0, 0.35, 0.8, 2.7][k]
	GameState.chips = 1
	GameState.changed.emit()
	await frames(4)
	GameState.clear_all_messages()
	look(p + Vector3(0, 0.95, 2.6), p + Vector3(0, 0.5, 0), 40.0)
	await snap("hearts")
	for c in 4:
		GameState.chips = c
		GameState.changed.emit()
		await frames(3)
		await snap("hud_%d" % c)
	GameState.chips = 0


func _bird() -> void:
	main.hud.visible = false
	var b: TruePhoenix = null
	for n in get_tree().get_nodes_in_group("phoenix"):
		if (n as TruePhoenix)._use != null:
			b = n
			break
	var p: Vector3 = main.area.ground(-1.0, 13.0)
	b.global_position = p + Vector3(0, 0.1, 0)
	put(p + Vector3(0, 0.1, 1.1), p)
	await frames(12)
	GameState.clear_all_messages()
	print("prompt: ", GameState.prompt_text)
	press("interact")
	var views: Array = [["front", Vector3(0.7, 1.35, -2.1)], ["side", Vector3(2.2, 1.35, -0.3)], ["other", Vector3(-1.9, 1.35, -0.9)], ["back", Vector3(-1.3, 1.6, 2.2)]]
	await frames(40)
	for v: Array in views:
		var e: Vector3 = ember.global_position
		look(e + (v[1] as Vector3).rotated(Vector3.UP, 0.0), e + Vector3(0, 1.0, 0), 42.0)
		await frames(6)
		await snap("bird_" + str(v[0]))
	Input.action_press("move_left")
	for k in 3:
		await frames(9)
		var e: Vector3 = ember.global_position
		look(e + ember.global_basis * Vector3(1.6, 1.4, 1.9), e + Vector3(0, 1.0, 0), 45.0)
		await snap("bird_walk_%d" % k)
	Input.action_release("move_left")
	await frames(20)
	press("attack")
	for k in 4:
		await frames(8)
		var e: Vector3 = ember.global_position
		look(e + ember.global_basis * Vector3(4.0, 1.6, 1.6), e + ember.global_basis.z * 1.2 + Vector3(0, 0.9, 0), 45.0)
		await snap("bird_throw_%d" % k)


func _plants() -> void:
	main.hud.visible = false
	var t: WorldTufts = main.area.find_children("*", "WorldTufts", true, false)[0]
	print("plants in Hearthvale: ", t.alive.count(true), " of ", t.spots.size())
	var s: Array = main.area.spawn_for("")
	put(s[0], s[0] + Vector3(sin(s[1]), 0, cos(s[1])))
	await frames(40)
	GameState.clear_all_messages()
	main.rig.camera.make_current()
	await frames(20)
	await snap("plants_start")
	# one of each kind, close to
	if OS.get_cmdline_user_args().has("far"):
		await _far_plants()
		return
	var open_: Vector3 = main.area.ground(-1.0, 14.5)
	for kind in 3:
		var one := WorldTufts.new(main.area, [Vector2(open_.x, open_.z), Vector2(open_.x + 0.9, open_.z + 0.2), Vector2(open_.x - 0.9, open_.z + 0.1)])
		one._kind.assign([kind, kind, kind])
		for n in one._batch.size():
			(one._batch[n][0] as MultiMesh).mesh = WorldTufts.plant(kind)
		main.area.add_child(one)
		put(open_ + Vector3(0.1, 0.1, 1.45), open_)
		look(open_ + Vector3(2.3, 1.3, 2.0), open_ + Vector3(0, 0.5, 0.3), 45.0)
		await frames(30)
		GameState.clear_all_messages()
		await snap("plant_%d" % kind)
		press("attack")
		for w in 40:
			if one.cut_count > 0:
				break
			await frames(1)
		await frames(7)
		await snap("plant_%d_cut" % kind)
		await frames(20)
		await snap("plant_%d_down" % kind)
		one.queue_free()
	look(main.area.ground(0, 34) + Vector3(0, 9, 0), main.area.ground(0, 8), 60.0)
	await frames(10)
	await snap("plants_wide")
	await _far_plants()


func _far_plants() -> void:
	for where: String in ["hollow", "field", "nestwood", "shore"]:
		await main.goto(where, true)
		main.hud.visible = false
		await frames(30)
		GameState.clear_all_messages()
		var u: WorldTufts = main.area.find_children("*", "WorldTufts", true, false)[0]
		print("plants in ", where, ": ", u.alive.count(true), " of ", u.spots.size())
		main.rig.camera.make_current()
		await frames(20)
		await snap("plants_" + where)


## Run this one without --fixed-fps. Frames a second, looking across Hearthvale and along a road of the field.
func _fps() -> void:
	main.hud.visible = false
	Engine.max_fps = 0
	for e: Array in [["village", Vector3(0, 0, 32), Vector3(0, 0, 0)], ["village", Vector3(-8, 0, 10.2), Vector3(0, 0, -10)], ["field", Vector3(-200, 0, 4), Vector3(-160, 0, 4)], ["field", Vector3(-58, 0, 34), Vector3(0, 0, 0)]]:
		if main.area_name != e[0]:
			await main.goto(e[0], true)
		main.hud.visible = false
		var at: Vector3 = main.area.ground((e[1] as Vector3).x, (e[1] as Vector3).z)
		var to: Vector3 = main.area.ground((e[2] as Vector3).x, (e[2] as Vector3).z)
		put(at + Vector3(0, 0.1, 0), to)
		look(at + Vector3(0, 3.0, 0), to + Vector3(0, 1.0, 0), 60.0)
		for i in 200:
			GameState.clear_all_messages()
			await get_tree().process_frame
		# with the plants and the clouds' shade, and without, turn about (the machine may be busy with other things)
		var spent := [0.0, 0.0]
		var tufts: Array = main.area.find_children("*", "WorldTufts", true, false)
		var life: WorldLife = main.area.find_children("*", "WorldLife", true, false)[0]
		for turn in 12:
			for t: Node3D in tufts:
				t.visible = turn % 2 == 0
			for c in life._clouds:
				c.visible = turn % 2 == 0          # (their shade goes with them)
			for i in 10:
				await get_tree().process_frame
			var t0: int = Time.get_ticks_usec()
			for i in 120:
				await get_tree().process_frame
			spent[turn % 2] += (Time.get_ticks_usec() - t0) / 1000.0 / 720.0
		print("%s from %s: %.2f ms a frame (%.0f fps); without them %.2f ms (%.0f fps)" % [e[0], e[1], spent[0], 1000.0 / spent[0], spent[1], 1000.0 / spent[1]])


## A tree on its way down, and a big bush in three blows.
func _fell() -> void:
	var t: WoodTree = null
	for n in main.area.get_children():
		if n is WoodTree and Vector2((n as Node3D).position.x, (n as Node3D).position.z).length() < 42.0 and (t == null or (n as WoodTree).girth() > t.girth()):
			t = n
	var p: Vector3 = t.global_position
	var out := Vector3(-p.x, 0, -p.z).normalized()
	var side := Vector3(out.z, 0, -out.x)
	put(main.area.ground(p.x + out.x * 1.6, p.z + out.z * 1.6) + Vector3(0, 0.1, 0), p)
	look(p + out * 4.5 + side * 8.0 + Vector3(0, 2.6, 0), p + Vector3(0, 2.2, 0) - out * 1.0, 55.0)
	await frames(20)
	await snap("fell_0")
	while t.hp > 1:
		put(main.area.ground(p.x + out.x * 1.6, p.z + out.z * 1.6) + Vector3(0, 0.1, 0), p)
		await press("attack")
		await frames(12)
		if t.hp == 3:
			await snap("fell_1")
			look(p + out * 2.2 + side * 1.9 + Vector3(0, 1.2, 0), p + Vector3(0, 0.75, 0), 45.0)
			await frames(2)
			await snap("fell_notch")
			look(p + out * 4.5 + side * 8.0 + Vector3(0, 2.6, 0), p + Vector3(0, 2.2, 0) - out * 1.0, 55.0)
		await frames(24)
	await press("attack")
	for k in 9:
		await frames(18)
		await snap("fell_%d" % (k + 2))
	look(p + out * 2.6 + side * 2.0 + Vector3(0, 1.4, 0), p + Vector3(0, 0.2, 0), 45.0)
	await frames(120)
	await snap("fell_stump")


func _bush() -> void:
	var b: Bush = null
	for n in main.area.get_children():
		if n is Bush and (n as Bush).hp == 3 and Vector2((n as Node3D).position.x, (n as Node3D).position.z).length() < 45.0:
			b = n
	var p: Vector3 = b.global_position
	put(main.area.ground(p.x + 1.7, p.z) + Vector3(0, 0.1, 0), p)
	look(p + Vector3(2.4, 1.9, 3.6), p + Vector3(0.4, 0.5, 0), 50.0)
	await frames(20)
	await snap("bush_0")
	for k in 3:
		await press("attack")
		await frames(13)
		await snap("bush_%d" % (k + 1))
		await frames(30)
