extends Node
## Three pictures of any room: from her own camera where she stands, and from two opposite corners under the ceiling.
## The corners are found by feeling for the walls from the spot she looks at. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 1280x720 --path . res://tools/audit_rooms.tscn -- play <dungeon> views=<file> out=<folder> [room ...]
## The file has a line for each view: name  x y z (where she stands)  x y z (what she looks at)  [low] [walk]
## ("low": the Shrine at low water; "walk": only her own view). Saves <folder>/<dungeon>_<name>_{door,c1,c2}.png and
## prints the room it felt out: ROOM name | x0 x1 | z0 z1 | ceiling.

var main: Node
var cam: Camera3D
var space: PhysicsDirectSpaceState3D


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await steps(40)
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true, "wand": true, "breath": true}
	GameState.max_hearts = 9
	GameState.heal_full()
	cam = Camera3D.new()
	cam.fov = 72.0
	add_child(cam)
	var args: Array = Array(OS.get_cmdline_user_args())
	var id: String = args[1]
	var file := ""
	var out := "res://screens"
	var only: Array = []
	for a: String in args.slice(2):
		if a.begins_with("views="):
			file = a.trim_prefix("views=")
		elif a.begins_with("out="):
			out = a.trim_prefix("out=")
		else:
			only.append(a)
	await main.goto(id, true)
	await steps(20)
	var d: Node3D = main.area
	main.hud.visible = false
	space = main.player.get_world_3d().direct_space_state
	for line: String in FileAccess.get_file_as_string(file).split("\n"):
		var w: PackedStringArray = line.strip_edges().split(" ", false)
		if w.size() < 7 or line.begins_with("#") or (not only.is_empty() and not only.has(w[0])):
			continue
		var at := Vector3(float(w[1]), float(w[2]), float(w[3]))
		var to := Vector3(float(w[4]), float(w[5]), float(w[6]))
		var flags: Array = Array(w.slice(7))
		if d is Shrine and flags.has("low") == (d as Shrine)._tide_high:
			(d as Shrine)._toggle_tide()
			await steps(460)
		var p: EmberPlayer = main.player
		p.frozen = true
		p.visible = true
		var way: Vector3 = (to - at) * Vector3(1, 0, 1)
		p.global_position = at + Vector3(0, 0.05, 0)
		p.rotation.y = atan2(way.x, way.z)
		p.reset_physics_interpolation()
		if d.has_method("room_at") and d.has_method("_show_rooms"):
			d.set("here", d.call("room_at", at))
			d.call("_show_rooms")
		main.rig.camera.make_current()
		main.rig.yaw = atan2(-way.x, -way.z)
		main.rig.pitch = -0.22
		main.rig.settle()
		main.rig.yaw = atan2(-way.x, -way.z)
		await hold(p, at, 50)
		await snap(out, "%s_%s_door" % [id, w[0]])
		if flags.has("walk"):
			continue
		# feel for the walls from what she looks at, at head height
		var eye := Vector3(to.x, at.y + 1.5, to.z)
		var x1: float = eye.x + _reach(eye, Vector3.RIGHT)
		var x0: float = eye.x - _reach(eye, Vector3.LEFT)
		var z1: float = eye.z + _reach(eye, Vector3.BACK)
		var z0: float = eye.z - _reach(eye, Vector3.FORWARD)
		var up: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + Vector3(0, 14, 0), 1))
		var top: float = ((up["position"] as Vector3).y - at.y) if not up.is_empty() else 14.0
		print("ROOM %s | %.1f %.1f | %.1f %.1f | %.1f" % [w[0], x0, x1, z0, z1, top])
		var hy: float = at.y + minf(top - 0.5, 5.2)
		p.visible = false
		var k := 1
		for c: Array in [[Vector3(x0 + 1.0, hy, z1 - 1.0), Vector3(x1, at.y, z0)], [Vector3(x1 - 1.0, hy, z0 + 1.0), Vector3(x0, at.y, z1)]]:
			var from: Vector3 = c[0]
			var aim: Vector3 = (c[1] as Vector3).lerp(Vector3((x0 + x1) * 0.5, at.y, (z0 + z1) * 0.5), 0.45)
			cam.look_at_from_position(from, aim)
			cam.make_current()
			await hold(p, at, 10)
			await snap(out, "%s_%s_c%d" % [id, w[0], k])
			k += 1
	get_tree().quit()


## How far the wall is that way: the middle one of five rays side by side (a pillar or a doorway does not fool it).
func _reach(eye: Vector3, dir: Vector3) -> float:
	var side: Vector3 = dir.cross(Vector3.UP)
	var got: Array[float] = []
	for o: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		var a: Vector3 = eye + side * o
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + dir * 45.0, 1, [main.player.get_rid()]))
		got.append(a.distance_to(hit["position"]) if not hit.is_empty() else 45.0)
	got.sort()
	return got[2]


func hold(p: EmberPlayer, at: Vector3, n: int) -> void:
	for i in n:
		p.global_position = at + Vector3(0, 0.02, 0)
		p.velocity = Vector3.ZERO
		GameState.hearts = GameState.max_hearts
		GameState.clear_all_messages()
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is Node3D:
				(e as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
		await get_tree().physics_frame


func steps(n: int) -> void:
	for i in n:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func snap(out: String, name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name_])
