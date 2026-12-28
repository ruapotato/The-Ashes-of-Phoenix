extends Node
## A board of faces: everybody from the front, three-quarters and the side, close to, put together into one picture.
## Needs a window.
##   ./godot --resolution 400x440 --disable-vsync --path . res://tools/face_board.tscn -- play board <name> <who> [<who> ...] [dim] [blink=1] [jaw=1]
##        who: "ember", a number in FolkLooks.PEOPLE, or part of a name there ("Orra", "Old_Abel"). Goes to screens/faces_<name>.png
##        also "grey" (the Hollow's likeness of Ember) and "hidden" (Ember with her eyes put away, as in the last scene)
##   ... -- play crowd <n>      how long a frame takes with so many people in it
##   ... -- play close <name> <who> <bearing, degrees> [<height, cm> <far, cm>] [dim] ...      one picture as large as the window

const VIEWS: Array[float] = [0.0, 0.70, 1.5708]
var cam: Camera3D
var stage: Node3D
var sun: DirectionalLight3D
var env: Environment
var opts: Dictionary = {}


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args: Array = []
	for a: String in OS.get_cmdline_user_args():
		if a == "dim":
			opts["dim"] = 1.0
		elif a.contains("="):
			opts[a.get_slice("=", 0)] = float(a.get_slice("=", 1))
		elif a != "play":
			args.append(a)
	_studio()
	if args[0] == "crowd":
		await _crowd(int(args[1]))
	elif args[0] == "board":
		await _board(args[1], args.slice(2))
	else:
		await _close(args[1], args.slice(2))
	get_tree().quit()


func _studio() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.52, 0.58) if not opts.has("dim") else Color(0.07, 0.08, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.74, 0.74) if not opts.has("dim") else Color(0.42, 0.50, 0.80)
	env.ambient_light_energy = 0.5 if not opts.has("dim") else 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, float(opts.get("sun", 32.0)), 0)
	sun.light_energy = 0.8
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.shadow_enabled = true
	add_child(sun)
	if opts.has("dim"):              # moonlight, and a fire somewhere to one side
		sun.light_energy = 0.22
		sun.light_color = Color(0.6, 0.7, 1.0)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.62, 0.30)
		lamp.light_energy = 0.8
		lamp.omni_range = 6.0
		lamp.position = Vector3(1.4, 1.6, 1.2)
		add_child(lamp)
	cam = Camera3D.new()
	cam.fov = 18.0
	cam.near = 0.02
	add_child(cam)
	cam.make_current()
	stage = Node3D.new()
	add_child(stage)


## [the model, how high the middle of the face is]
func _put(who: String) -> Array:
	for c in stage.get_children():
		stage.remove_child(c)
		c.free()
	if who == "ember" or who == "grey" or who == "hidden":      # her; the Hollow's likeness of her; her with the eyes put away (asleep)
		var e := EmberModel.new()
		if who == "grey":
			HollowGirl.drain(e)
		stage.add_child(e)
		if opts.has("bare"):
			for c in e.head.get_children():
				(c as Node3D).visible = c.name == "Face"
		e.set_grip(false, false)
		e.sword.visible = false
		e.shield.visible = false
		e._shield_fittings.visible = false
		e.flick.visible = false
		for i in 90:
			e.animate(1.0 / 60.0, 0.0)
			e.anim._blink = 2.0
		if opts.has("blink"):
			for k in e.eyes.size():
				e.eyes[k].scale.y = EmberModel.EYE_H * (1.0 - 0.95 * float(opts["blink"]))
		if who == "hidden":
			for x in e.eyes:
				x.visible = false
		return [e, (e.head.global_transform * Vector3(0, 0.125, 0)).y]
	var tool: Node = load("res://tools/shots_folk.gd").new()
	tool.stage = stage
	var at := -1
	for i in FolkLooks.PEOPLE.size():
		if who == str(i) or not who.is_valid_int() and str(FolkLooks.PEOPLE[i][2].get("who", "")).to_lower().contains(who.to_lower().replace("_", " ")):
			at = i
			break
	assert(at >= 0, "nobody called " + who)
	var v: Villager = tool._somebody(at, 0.0)
	tool.free()
	v.set_process(false)
	v._look_yaw = 0.0
	v._look_pitch = 0.0
	v._pose()
	if opts.has("bare"):
		v._mat.set_shader_parameter("bare", 1.0)
	v._mat.set_shader_parameter("blink", opts.get("blink", 0.0))
	v._mat.set_shader_parameter("jaw", opts.get("jaw", 0.0))
	var hs: float = v._m["head"] * float(v._m["scale"])
	return [v, v.tall - (FolkMesh.CROWN - 0.125) * hs]


func _look(y: float, bearing: float, far: float) -> void:
	cam.look_at_from_position(Vector3(sin(bearing) * far, y + 0.02, cos(bearing) * far), Vector3(0, y, 0))


func _shoot() -> Image:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _board(file: String, who: Array) -> void:
	var size: Vector2i = (await _shoot()).get_size()
	var per: int = mini(who.size(), int(opts.get("per", 6.0)))
	var rows: int = ceili(float(who.size()) / per)
	var out := Image.create(size.x * per, size.y * 3 * rows, false, Image.FORMAT_RGB8)
	for i in who.size():
		var p: Array = _put(who[i])
		for k in 3:
			_look(p[1], VIEWS[k], float(opts.get("far", 125.0)) * 0.01)
			var im: Image = await _shoot()
			im.convert(Image.FORMAT_RGB8)
			out.blit_rect(im, Rect2i(Vector2i.ZERO, size), Vector2i(i % per * size.x, (floori(float(i) / per) * 3 + k) * size.y))
	out.save_png("res://screens/faces_%s.png" % file)
	print("saved faces_", file)


## How long a frame takes with this many people before the camera, all looking and blinking.
func _crowd(many: int) -> void:
	var verts := 0
	var tool: Node = load("res://tools/shots_folk.gd").new()
	tool.stage = stage
	for i in many:
		var v: Villager = tool._somebody(i, (i % 10 - 4.5) * 0.8)
		v.position.z = -float(i / 10) * 1.1
		verts += (v._skel.get_node("Person") as MeshInstance3D).mesh.surface_get_array_len(0)
	tool.free()
	cam.fov = 60.0
	cam.look_at_from_position(Vector3(0, 1.7, 4.5), Vector3(0, 1.0, -1.0))
	for i in 60:
		await get_tree().process_frame
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var gpu := 0.0
	var t := Time.get_ticks_usec()
	for i in 600:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	print("saved face crowd: %d people, %d vertices each, %.2f ms a frame, %.2f of it the graphics card" % [many, verts / many, (Time.get_ticks_usec() - t) / 600000.0, gpu / 600.0])


func _close(file: String, a: Array) -> void:
	var p: Array = _put(a[0])
	_look(float(p[1]) + (float(a[2]) * 0.01 if a.size() > 2 else 0.0), deg_to_rad(float(a[1]) if a.size() > 1 else 0.0), float(a[3]) * 0.01 if a.size() > 3 else 1.2)
	var im: Image = await _shoot()
	im.save_png("res://screens/faces_%s.png" % file)
	print("saved faces_", file)
