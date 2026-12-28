extends Node
## Review pictures of the townspeople beside Ember, and how tall things are. Needs a window for pictures.
##   ./godot --resolution 1280x720 --disable-vsync --path . res://tools/shots_folk.tscn -- play row <first> <count>    a row out of FolkLooks.PEOPLE
##   ... -- play face <index> [<index> ...]      close to, in twos and threes
##   ... -- play turn <index>                    from the front, the side, behind, walking and talking
##   ... -- play zoom <index> <bearing/10> <height cm> <distance cm>
##   ... -- play in <area> [night] [near] [flag=1] <n> ...       the n-th person of a place (in the order they were put there), with Ember beside them
## Pictures go to screens/folk_<mode>_<n>.png.

var cam: Camera3D
var stage: Node3D


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a != "play")
	var mode: String = args[0]
	if mode == "in":
		await _in(args[1], args.slice(2))
		get_tree().quit()
		return
	_studio()
	var n: Array = args.slice(1).map(func(a: String) -> int: return int(a))
	match mode:
		"row":
			await _row(n[0], n[1])
		"face":
			await _faces(n)
		"zoom":          # who, bearing (tenths of a radian), height (cm), how far (cm)
			_somebody(n[0], 0.0, n[1] * 0.1)
			cam.look_at_from_position(Vector3(0, n[2] * 0.01 + 0.1, n[3] * 0.01), Vector3(0, n[2] * 0.01, 0))
			await _shot("zoom")
		"turn":
			await _turn(n[0])
	get_tree().quit()


func _studio() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.52, 0.58)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.74, 0.74)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 32, 0)
	sun.light_energy = 1.0
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 28.0
	add_child(cam)
	cam.make_current()
	stage = Node3D.new()
	add_child(stage)
	var ground := Node3D.new()
	add_child(ground)
	WorldProps.part(ground, MeshKit.column([[-0.1, 9.0, 9.0], [0.0, 9.0, 9.0]], 40), Mats.toon(Color(0.52, 0.60, 0.44), {"outline": 0.0}))
	for k in 9:                 # a rule every quarter metre behind them
		WorldProps.part(ground, MeshKit.round_box(Vector3(9.0, 0.012 if k % 4 else 0.03, 0.01), 0.002), Mats.toon(Color(0.36, 0.42, 0.48), {"outline": 0.0}), Vector3(0, k * 0.25, -1.4))


func _somebody(i: int, x: float, yaw: float = 0.0) -> Villager:
	var e: Array = FolkLooks.PEOPLE[i % FolkLooks.PEOPLE.size()]
	var look: Dictionary = {"robe": e[0], "hair": e[1]}
	# as the places ask for them
	var said: Dictionary = {"Elder Cael": {"beard": true, "staff": true, "hat": "crest", "scale": 1.15}, "Pip": {"scale": 0.8}, "Wren": {"scale": 0.7}, "Old Tolle": {"hat": "straw"}, "Orra": {"apron": true}, "Brandt": {"hat": "straw"}, "Dalla": {"apron": true, "hat": "straw"}, "Bram": {"beard": true, "apron": true}, "Hesta": {"apron": true}, "Granny Hesta": {"hat": "hood"}, "Oda": {"apron": true, "hat": "cap"}, "Quill": {"hat": "cap"}, "Harrow": {"beard": true, "staff": true}, "Petra": {"hat": "cap", "basket": true}, "Draper Lune": {"hat": "hood"}, "Moll": {"hat": "hood"}, "Eben": {"beard": true, "hat": "hood"}, "Gate Guard": {"hat": "cap"}, "Lorcan": {"hat": "straw", "basket": true}, "Magda": {"apron": true}, "Greta": {"apron": true}, "Rolf": {"apron": true, "beard": true}, "Brill": {"apron": true, "beard": true}, "Vessa / Voss": {"apron": true}, "Anwen": {"basket": true}, "Old Abel": {"beard": true, "staff": true}}
	look.merge(said.get(e[2].get("who", ""), {"scale": 0.72} if e[2].get("do", "") in ["pigtails", "mop", "bob"] else {}))
	var v := Villager.new(look, [])
	v.position = Vector3(x, 0, 0)
	v.rotation.y = yaw
	stage.add_child(v)
	v._rest_yaw = yaw
	return v


func _clear() -> void:
	for c in stage.get_children():
		c.queue_free()


func _shot(file: String, wait: int = 40) -> void:
	for i in wait:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/folk_%s.png" % file)
	print("saved folk_", file)


func _row(first: int, count: int) -> void:
	var ember := EmberModel.new()
	stage.add_child(ember)
	ember.set_grip(false, false)
	ember.set_upgrades(false, false)
	ember.sword.visible = false
	ember.shield.visible = false
	ember._shield_fittings.visible = false
	ember.position.x = -(count * 0.5) * 0.78
	for i in 60:
		ember.animate(1.0 / 60.0, 0.0)
	for k in count:
		var t := Time.get_ticks_usec()
		var v := _somebody(first + k, -(count * 0.5) * 0.78 + (k + 1) * 0.78)
		print("%s: %.2f m, %.1f ms, %d vertices" % [FolkLooks.PEOPLE[(first + k) % FolkLooks.PEOPLE.size()][2].get("who", "?"), v.tall, (Time.get_ticks_usec() - t) / 1000.0, ((v._skel.get_node("Person") as MeshInstance3D).mesh.surface_get_array_len(0))])
	cam.look_at_from_position(Vector3(0, 1.25, 1.35 + count * 1.12), Vector3(0, 0.95, 0))
	print("Ember: crown %.2f, hip %.2f" % [(ember.head.global_transform * Vector3(0, 0.261, 0)).y, ember.hips.global_position.y])
	await _shot("row_%d" % first)


func _faces(n: Array) -> void:
	for k in n.size():
		_somebody(n[k], (k - (n.size() - 1) * 0.5) * 0.62)
	var h: float = 0.0
	for c in stage.get_children():
		h += (c as Villager).tall / n.size()
	cam.look_at_from_position(Vector3(0.15, h - 0.08, 0.75 + n.size() * 0.62), Vector3(0, h - 0.20, 0))
	await _shot("face_%d" % n[0])


func _turn(i: int) -> void:
	for k in 4:
		var v := _somebody(i, (k - 1.5) * 0.95, [0.6, PI * 0.5, PI, 0.9][k])
		if k == 3:
			v.set_process(false)
			v._go = 1.0
			v._stride = 1.1
			v._pose()
		if k == 0:
			v.set_process(false)
			v._gest = 1.0
			v._t = 1.0 - v._seed + 2.3 * 5
			v._pose()
	cam.look_at_from_position(Vector3(0, 1.25, 5.4), Vector3(0, 0.95, 0))
	await _shot("turn_%d" % i)


func _in(area: String, who: Array) -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.time_scale = 0.0
	GameState.set_time(22.0 if who.has("night") else 11.0)
	who.erase("night")
	var near: bool = who.has("near")       # close, as one stands when talking
	who.erase("near")
	for w: String in who.duplicate():           # "trade=5" and the like: how things stand
		if w.contains("="):
			GameState.flags[w.get_slice("=", 0)] = int(w.get_slice("=", 1))
			if w.begins_with("q_"):
				GameState.set_quest(w.get_slice("=", 0).substr(2), int(w.get_slice("=", 1)))
			who.erase(w)
	await main.goto(area, true)
	main.hud.visible = false
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.far = 500.0
	add_child(cam)
	var folk: Array[Villager] = []
	var stack: Array = [main.area]
	while not stack.is_empty():
		var x: Node = stack.pop_front()
		if x is Villager:
			folk.append(x)
		stack.append_array(x.get_children())
	for k in folk.size():
		print(k, " ", folk[k].style.get("who", folk[k].name), " %.2f m" % folk[k].tall, "" if folk[k].is_visible_in_tree() else " (not here now)")
	for w: String in who:
		var v: Villager = folk[int(w)]
		var f := Vector3(sin(v.rotation.y), 0, cos(v.rotation.y))
		var side := Vector3(f.z, 0, -f.x)
		var yaw: float = v.rotation.y
		for i in 50:
			v.rotation.y = yaw
			main.player.global_position = v.global_position + side * 0.95 + f * 0.10 + Vector3(0, 0.06, 0)
			main.player.velocity = Vector3.ZERO
			main.player.rotation.y = v.rotation.y - 0.25
			v._rest_yaw = v.rotation.y
			GameState.clear_all_messages()
			await get_tree().physics_frame
			var at: Vector3 = v.global_position + side * 0.45
			cam.look_at_from_position(at + f * 3.9 - side * 0.7 + Vector3(0, 1.55, 0), at + Vector3(0, 0.98, 0))
			if near:
				cam.fov = 34.0
				cam.look_at_from_position(at + f * 2.1 - side * 0.25 + Vector3(0, v.tall * 0.5 + 0.85, 0), at + Vector3(0, v.tall * 0.42 + 0.76, 0))
			cam.make_current()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screens/folk_%s%s_%s.png" % [area, "_near" if near else "", w])
	print("saved")
