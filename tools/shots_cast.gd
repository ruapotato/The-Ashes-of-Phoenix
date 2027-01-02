extends Node
## Pictures of who is in the dungeons' rooms now (each dungeon its own cast): a room as she comes to its door, its
## company already there and still, then a moment after she has walked in. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 960x540 --path . res://tools/shots_cast.tscn -- play [name ...] [tag]
## Pictures: screens/pt11_rooms_<name>_<tag>.png, two panels side by side (tag: "after" unless given).

## name: [area, chapter, where she waits outside, where she walks to, camera from, camera at, kit room id or ""]
const ROOMS: Dictionary = {
	"coffer": ["sanctum", 0, Vector3(75.0, 0.3, -27.0), Vector3(66.0, 0.3, -30.0), Vector3(74.0, 3.6, -26.0), Vector3(62.0, 0.5, -40.0), ""],
	"shutters": ["sanctum", 1, Vector3(-11.0, 0.3, -88.0), Vector3(-17.0, 0.3, -88.0), Vector3(-15.0, 3.6, -80.0), Vector3(-27.0, 0.5, -91.0), ""],
	"court": ["forge", 2, Vector3(0, 0.3, -21.0), Vector3(0, 0.3, -27.0), Vector3(-9.0, 3.4, -25.0), Vector3(2.0, 0.4, -38.0), ""],
	"lamps": ["shrine", 1, Vector3(12.0, 0.3, -24.0), Vector3(17.0, 0.3, -26.0), Vector3(21.2, 3.6, -14.2), Vector3(22.0, -0.6, -30.0), ""],
	"cinder": ["keep", 6, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "cinder"],
	"ledge2": ["thehollow", 10, Vector3.ZERO, Vector3.ZERO, Vector3(40.5, 33.6, -64.5), Vector3(31.0, 30.2, -53.5), "ledge2"],
	"amber": ["heartwood", 4, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "amber"],
	"backcourt": ["understair", 9, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "court"],
}

var main: Node
var ember: EmberPlayer
var cam: Camera3D
var tag := "after"
var _panels: Array[Image] = []


func frames(n: int) -> void:
	for i in n:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func grab() -> void:
	await RenderingServer.frame_post_draw
	var im: Image = get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	_panels.append(im)


func save(what: String) -> void:
	var w: int = _panels[0].get_width()
	var h: int = _panels[0].get_height()
	var out := Image.create(w * _panels.size(), h, false, Image.FORMAT_RGB8)
	for i in _panels.size():
		out.blit_rect(_panels[i], Rect2i(0, 0, w, h), Vector2i(w * i, 0))
	out.save_png("res://screens/pt11_rooms_%s_%s.png" % [what, tag])
	print("saved screens/pt11_rooms_%s_%s.png" % [what, tag])
	_panels.clear()


func put(at: Vector3) -> void:
	ember.global_position = at
	ember.velocity = Vector3.ZERO
	ember.reset_physics_interpolation()


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args: Array = Array(OS.get_cmdline_user_args())
	for a: String in args:
		if a in ["before", "after"]:
			tag = a
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	ember = main.player
	cam = Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	for name_: String in ROOMS:
		if args.has(name_) or not ROOMS.keys().any(func(k: String) -> bool: return args.has(k)):
			await shoot(name_, ROOMS[name_])
	get_tree().quit()


func shoot(name_: String, e: Array) -> void:
	Chapters.begin(int(e[1]))
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	GameState.max_hearts = 20
	GameState.heal_full()
	await main.goto(str(e[0]), true)
	await frames(30)
	var f: Node3D = main.area
	var outside: Vector3 = e[2]
	var inside: Vector3 = e[3]
	var from: Vector3 = e[4]
	var at: Vector3 = e[5]
	var rid: String = e[6]
	if rid != "":
		# a room of the shared kit: she stands in its way in; the camera looks across it from the side she came in by
		var r: Variant = f.call("R", rid)
		var c: Vector3 = r.c
		var back: Vector3 = r.back
		var way: Vector3 = ((back - c) * Vector3(1, 0, 1)).normalized()
		var rad: float = minf(float(r.rx), float(r.rz))
		outside = back
		inside = c + way * rad * 0.25
		if from == Vector3.ZERO:
			from = c + way * rad * 0.85 + way.cross(Vector3.UP) * rad * 0.3 + Vector3(0, 4.2, 0)
			at = c - way * rad * 0.3 + Vector3(0, 0.4, 0)
	for i in 60:
		put(outside)
		await frames(1)
	cam.look_at_from_position(from, at)
	cam.make_current()
	await frames(6)
	await grab()
	# she walks in; a moment later
	put(inside)
	var rig: FollowCamera = main.rig
	rig.yaw = atan2(-(at.x - inside.x), -(at.z - inside.z))
	await frames(100)
	cam.look_at_from_position(from, at)
	await frames(2)
	await grab()
	save(name_)
	cam.current = false
