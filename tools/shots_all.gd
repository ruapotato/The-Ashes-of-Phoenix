extends Node
## Three pictures of every room of the dungeons built on the keep's kit: from the player's own view just inside the door she
## comes in by, and from two opposite corners. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 1280x720 --path . res://tools/shots_all.tscn -- play keep|aerie|understair|thehollow [out=<folder>] [room ...]
## Saves <folder>/<dungeon>_<room>_<door|ne|sw>.png (the folder is screens/ unless given).

var main: Node
var cam: Camera3D
var out := "res://screens"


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
	var only: Array = []
	var ids: Array = []
	for a: String in args:
		if a.begins_with("out="):
			out = a.substr(4)
		elif a in ["keep", "aerie", "understair", "thehollow"]:
			ids.append(a)
		elif a != "play":
			only.append(a)
	for id: String in ids:
		await main.goto(id, true)
		var d: Node3D = main.area
		main.hud.visible = false
		var rooms: Dictionary = d.get("rooms")
		for k: String in rooms:
			if not only.is_empty() and not only.has(k):
				continue
			var r: Variant = rooms[k]
			var c: Vector3 = r.c
			# the door she comes in by: the first way in the plan that touches this room
			var door := Vector3.INF
			for o: Dictionary in r.openings:
				if str(o.get("kind", "hall")) == "hall":
					var e: Vector2 = r.edge(r.angle_at(o["side"], o["g"]), -2.6)
					door = Vector3(e.x, c.y, e.y)
					break
			if door != Vector3.INF:
				await _shot(id, k, "door", door, c + Vector3(0, 1.0, 0), true)
			var hi: float = minf(float(r.h) * 0.6, 4.2)
			await _shot(id, k, "ne", c + Vector3(r.rx * 0.6, hi, -r.rz * 0.6), c + Vector3(-r.rx * 0.2, 0.6, r.rz * 0.2), false)
			await _shot(id, k, "sw", c + Vector3(-r.rx * 0.6, hi, r.rz * 0.6), c + Vector3(r.rx * 0.2, 0.6, -r.rz * 0.2), false)
	get_tree().quit()


func _shot(id: String, room: String, view: String, at: Vector3, to: Vector3, as_player: bool) -> void:
	var p: EmberPlayer = main.player
	p.frozen = true
	p.visible = as_player
	var way: Vector3 = (to - at) * Vector3(1, 0, 1)
	if as_player:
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
	for i in 36:
		p.global_position = at + Vector3(0, 0.02, 0) if as_player else Vector3(at.x, to.y - 0.3, at.z)
		p.velocity = Vector3.ZERO
		GameState.hearts = GameState.max_hearts
		GameState.clear_all_messages()
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is Node3D:
				(e as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
		await get_tree().physics_frame
	await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s_%s.png" % [out, id, room, view])
	print("PIC %s %s %s" % [id, room, view])
