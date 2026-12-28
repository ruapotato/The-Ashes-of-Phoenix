extends Node
## Two things for going over an outdoor area by the metre.
##   ./godot --headless --fixed-fps 60 --path . res://tools/audit_grid.tscn -- play area=field grid=12[,x0,z0,x1,z1]
## drops a stand-in for Ember (her capsule, speed, jump and floor angle) on every point of a grid and reports where
## there is no ground under her (HOLE), where she ends up far under the land (FELL), and where she lands and can
## neither walk nor jump out in any of eight directions (STUCK).
##   ./godot --fixed-fps 60 --disable-vsync --path . res://tools/audit_grid.tscn -- play area=field [hour=22] [out=name] her=x,z,bearing ...
## stands her at each spot (bearing in degrees, 0 = looking north, toward -z) and saves what the player sees to
## screens/<out>_<area>_<n>.png. Needs a window. `ride` lifts the camera to where it is on Pinch's back.

var main: Node


class Dummy extends CharacterBody3D:
	var walk := Vector3.ZERO
	var hop := false

	func _init() -> void:
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.26
		cap.height = 1.7
		cs.shape = cap
		cs.position.y = 0.85
		add_child(cs)
		floor_snap_length = 0.3
		floor_max_angle = deg_to_rad(50.0)

	func _physics_process(delta: float) -> void:
		velocity.x = walk.x
		velocity.z = walk.z
		if is_on_floor():
			velocity.y = 7.2 if hop else -0.5
			hop = false
		else:
			velocity.y = maxf(velocity.y - 21.0 * delta, -60.0)
		move_and_slide()


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true}
	var area := "field"
	var out := "aud"
	var shots: Array = []
	var grid := PackedFloat64Array()
	var ride := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("area="):
			area = a.substr(5)
		elif a.begins_with("hour="):
			GameState.set_time(float(a.substr(5)))
		elif a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("her="):
			shots.append(a.substr(4).split_floats(","))
		elif a.begins_with("grid="):
			grid = a.substr(5).split_floats(",")
		elif a.begins_with("flags="):
			for f in a.substr(6).split(","):
				GameState.flags[f] = true
		elif a == "ride":
			ride = true
	await main.goto(area, true)
	for i in 30:
		await get_tree().physics_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("hide="):          # a child of the area, by name: to find out what something in a picture is
			var gone: Node = main.area.get_node_or_null(a.substr(5))
			if gone is Node3D:
				(gone as Node3D).visible = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("what="):          # what=x,z[,radius]: every solid thing within a short way of a spot, to its script and its parent
			var w: PackedFloat64Array = a.substr(5).split_floats(",")
			var q := PhysicsShapeQueryParameters3D.new()
			var ball := SphereShape3D.new()
			ball.radius = w[2] if w.size() > 2 else 0.4
			q.shape = ball
			q.transform = Transform3D(Basis.IDENTITY, Vector3(w[0], float(main.area.call("height_at", w[0], w[1])) + 0.6, w[1]))
			for h: Dictionary in main.player.get_world_3d().direct_space_state.intersect_shape(q, 16):
				var n := h["collider"] as Node3D
				print("WHAT %s  at %s  script %s  children %d" % [n.get_path(), n.global_position.snapped(Vector3.ONE * 0.1), str(n.get_script().get_global_name()) if n.get_script() else "-", n.get_child_count()])
	if OS.get_cmdline_user_args().has("big"):
		# every mesh more than a hundred metres across, and what it is drawn with
		for n: Node in main.area.find_children("*", "GeometryInstance3D", true, false):
			var gi := n as GeometryInstance3D
			var box: AABB = gi.global_transform * gi.get_aabb()
			if box.get_longest_axis_size() > 100.0:
				var m: Material = gi.material_override
				print("BIG %s  %s  at %s size %s  %s" % [gi.get_path(), gi.get_class(), box.position.round(), box.size.round(), (m as ShaderMaterial).shader.resource_path if m is ShaderMaterial else str(m)])
	if not grid.is_empty():
		await _grid(grid)
	for n in shots.size():
		await _shot("%s_%s_%d" % [out, area, n], shots[n], ride)
	get_tree().quit()


func _shot(name_: String, e: PackedFloat64Array, ride: bool) -> void:
	var p: EmberPlayer = main.player
	main.hud.visible = false
	# a fourth number is the height to feel down from (indoors, or under a roof); otherwise from well above the land
	var g := Vector3(e[0], float(main.area.call("height_at", e[0], e[1])) if main.area.has_method("height_at") and e.size() < 4 else 0.0, e[1])
	var space := p.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 30 if e.size() < 4 else e[3], 0), g - Vector3(0, 12, 0), 1, [p.get_rid()]))
	if not hit.is_empty():
		g = hit["position"]
	var b: float = deg_to_rad(e[2])
	var d := Vector3(sin(b), 0, -cos(b))
	p.frozen = true
	p.visible = true
	p.global_position = g + Vector3(0, 0.05, 0)
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(d.x, d.z)
	p.reset_physics_interpolation()
	main.rig.yaw = atan2(-d.x, -d.z)
	main.rig.settle()
	main.rig.yaw = atan2(-d.x, -d.z)
	var cam: Camera3D = main.rig.find_children("*", "Camera3D", true, false)[0]
	cam.make_current()
	for i in 50:
		p.global_position = g + Vector3(0, 0.05, 0)
		p.velocity = Vector3.ZERO
		GameState.heal_full()
		GameState.clear_all_messages()
		for en: Node in get_tree().get_nodes_in_group("enemy"):
			en.process_mode = Node.PROCESS_MODE_DISABLED
		await get_tree().physics_frame
	if OS.get_cmdline_user_args().has("smash"):
		# the nearest barrel or crate gets its two blows, and the picture is taken while the pieces are in the air
		var best: Breakable = null
		for n: Node in get_tree().get_nodes_in_group("breakable"):
			if best == null or (n as Breakable).global_position.distance_to(g) < best.global_position.distance_to(g):
				best = n
		if best != null:
			best.take_hit(p, 1)
			best.take_hit(p, 1)
			for i in 14:
				await get_tree().physics_frame
	if ride:
		cam.global_position.y += 1.1
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/%s.png" % name_)
	print("SHOT %s at %.1f %.1f %.1f" % [name_, g.x, g.y, g.z])


func _grid(gr: PackedFloat64Array) -> void:
	var step: float = gr[0]
	var half: float = float(main.area.get("size")) * 0.5 if main.area.get("size") != null else 100.0
	var x0: float = gr[1] if gr.size() > 4 else -half
	var z0: float = gr[2] if gr.size() > 4 else -half
	var x1: float = gr[3] if gr.size() > 4 else half
	var z1: float = gr[4] if gr.size() > 4 else half
	var p: EmberPlayer = main.player
	p.frozen = true
	var space := p.get_world_3d().direct_space_state
	var pts: Array[Vector3] = []
	var holes := 0
	var x: float = x0
	while x <= x1:
		var z: float = z0
		while z <= z1:
			var g: float = float(main.area.call("height_at", x, z))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, g + 60.0, z), Vector3(x, g - 8.0, z), 1, [p.get_rid()]))
			if hit.is_empty():
				holes += 1
				if holes <= 40:
					print("HOLE  %.1f %.1f  (land says %.2f)" % [x, z, g])
			else:
				pts.append((hit["position"] as Vector3) + Vector3(0, 0.15, 0))
			z += step
		x += step
	print("grid: %d points with ground, %d without" % [pts.size(), holes])
	var stuck := 0
	var fell := 0
	var batch := 400
	for from in range(0, pts.size(), batch):
		var ds: Array[Dummy] = []
		for k in range(from, mini(from + batch, pts.size())):
			var d := Dummy.new()
			add_child(d)
			d.global_position = pts[k]
			# they do not collide with each other
			d.collision_layer = 0
			ds.append(d)
		for i in 30:
			await get_tree().physics_frame
		var rest: Array[Vector3] = []
		var far: Array[float] = []
		for d in ds:
			rest.append(d.global_position)
			far.append(0.0)
		for dir in 8:
			var w := Vector3(sin(dir * TAU / 8.0), 0, cos(dir * TAU / 8.0)) * 5.5
			for k in ds.size():
				ds[k].global_position = rest[k]
				ds[k].velocity = Vector3.ZERO
				ds[k].walk = w
				ds[k].hop = true
			for i in 40:
				await get_tree().physics_frame
			for k in ds.size():
				var m: Vector3 = ds[k].global_position - rest[k]
				far[k] = maxf(far[k], Vector2(m.x, m.z).length())
		for k in ds.size():
			var land_y: float = float(main.area.call("height_at", rest[k].x, rest[k].z))
			if rest[k].y < land_y - 6.0 or ds[k].global_position.y < float(main.area.call("height_at", ds[k].global_position.x, ds[k].global_position.z)) - 8.0:
				fell += 1
				if fell <= 40:
					print("FELL  from %.1f %.1f %.1f  to %.1f %.1f %.1f" % [pts[from + k].x, pts[from + k].y, pts[from + k].z, ds[k].global_position.x, ds[k].global_position.y, ds[k].global_position.z])
			elif far[k] < 0.8:
				stuck += 1
				if stuck <= 60:
					print("STUCK %.1f %.2f %.1f  (land %.2f, moved %.2f)" % [rest[k].x, rest[k].y, rest[k].z, land_y, far[k]])
			ds[k].queue_free()
	print("grid done: %d stuck, %d fell, %d holes" % [stuck, fell, holes])
