extends "res://tools/test_ledge.gd"
## The shield attacks, a shin-high edge, pushing, and dying. Bots and pictures.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_moves.tscn -- play        (add `shots`, without --headless, for pictures)

class Post extends StaticBody3D:
	var hits: Array[int] = []
	func _init() -> void:
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.3
		cyl.height = 1.6
		cs.shape = cyl
		cs.position.y = 0.8
		add_child(cs)
	func take_hit(_from: Node3D, dmg: int) -> void:
		hits.append(dmg)


func film(name_: String, count: int, gap: int, from: Vector3, at: Vector3) -> void:
	var out: Image
	cam.look_at_from_position(from, at)
	for k in count:
		await RenderingServer.frame_post_draw
		var im: Image = get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var w: int = im.get_height() * 3 / 4
		if out == null:
			out = Image.create(w * count, im.get_height(), false, Image.FORMAT_RGB8)
		out.blit_rect(im, Rect2i((im.get_width() - w) / 2, 0, w, im.get_height()), Vector2i(w * k, 0))
		await frames(gap)
	out.save_png("res://screens/move_%s.png" % name_)


func _ready() -> void:
	var shots: bool = OS.get_cmdline_user_args().has("shots")
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	ember = main.player
	EmberPlayer.quick_death = false
	GameState.items = {"emberblade": true, "wingshield": true}
	arena = Node3D.new()
	add_child(arena)
	box(Vector3(0, Y - 0.5, 0), Vector3(60, 1, 60))
	box(Vector3(-20, Y + 0.8, -8), Vector3(4, 1.6, 4))
	if shots:
		main.hud.visible = false
		cam = Camera3D.new()
		cam.fov = 38.0
		add_child(cam)
		cam.look_at_from_position(Vector3(4, Y + 1.5, 3), Vector3(0, Y + 0.9, 0))
		cam.make_current()
		await put(Vector3(0, Y + 0.1, 0))
		ember.rotation.y = 0.0
		Input.action_press("block")
		await frames(15)
		ember.start_stab()
		await film("stab", 5, 4, Vector3(-3.6, Y + 1.5, 2.2), Vector3(0, Y + 0.9, 0.3))
		await frames(20)
		ember.hop = "hop_left"
		ember._hop_t = 0.0
		ember._hop_yaw = 0.0
		ember._lift = 0.1
		ember._hop_vel = Vector3(7, 0, 0)
		ember.velocity = Vector3(7, 4.6, 0)
		ember.model.play("hop_left")
		await film("side", 5, 6, Vector3(1.4, Y + 1.5, 6.4), Vector3(1.4, Y + 0.9, 0))
		await put(Vector3(0, Y + 0.1, 0))
		ember.rotation.y = 0.0
		ember.start_lunge()
		await film("lunge", 6, 7, Vector3(-6.4, Y + 1.7, 1.6), Vector3(0, Y + 1.0, 1.6))
		Input.action_release("block")
		await put(Vector3(0, Y + 0.1, 0))
		ember.rotation.y = 0.0
		for i in 30:
			ember.pushing = Vector3(0, 0, 1)
			ember.velocity = Vector3(0, 0, 1.2)
			await get_tree().physics_frame
		await film("push", 1, 1, Vector3(-3.4, Y + 1.4, 1.6), ember.global_position + Vector3(0, 0.8, 0.2))
		await put(Vector3(0, Y + 0.1, 0))
		ember.rotation.y = 0.0
		GameState.hearts = 1
		ember.hurt(1, ember.global_position + Vector3(0, 0, 1))
		await frames(12)
		await frames(36)
		await film("death", 7, 13, ember.global_position + Vector3(-1.6, 1.4, 3.6), ember.global_position + Vector3(0.45, 0.62, 0))
		get_tree().quit()
		return
	# ---- the thrust
	var post := Post.new()
	arena.add_child(post)
	post.global_position = Vector3(0, Y, -1.25)
	await put(Vector3(0, Y + 0.1, 0))
	Input.action_press("block")
	await frames(12)
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	var up := true
	for i in 25:
		await get_tree().physics_frame
		up = up and ember.guarding
	check("shield up and standing: a thrust lands once and the shield never drops", post.hits == [1] and up and ember.is_on_floor(), str(post.hits))
	# ---- the leap
	post.hits.clear()
	post.global_position = Vector3(0, Y, -4.2)
	await put(Vector3(0, Y + 0.1, 0))
	Input.action_press("block")
	await frames(12)
	Input.action_press("move_forward")
	await frames(4)
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	Input.action_release("move_forward")
	var top := 0.0
	for i in 70:
		await get_tree().physics_frame
		top = maxf(top, ember.global_position.y - Y)
	check("shield up and pressing forward: she leaps and brings the blade down, for two", post.hits == [2] and top > 0.4, "%s, %.2f m high, at %s" % [post.hits, top, ember.global_position])
	Input.action_release("block")
	post.queue_free()
	# ---- kerbs, walked into with no jump: up to her shins she goes up them as anybody would; a bench stops her
	for k in 8:
		var high: float = [0.05, 0.08, 0.10, 0.14, 0.20, 0.28, 0.36, 0.80][k]
		var kx: float = 12.0 + k * 2.0
		box(Vector3(kx, Y + high * 0.5, -8), Vector3(1.8, high, 4))
		await put(Vector3(kx, Y + 0.1, -4.5))
		Input.action_press("move_forward")
		await frames(50)
		Input.action_release("move_forward")
		await frames(8)
		var mounted: bool = absf(ember.global_position.y - (Y + high)) < 0.03 and ember.global_position.z < -6.0
		check("a kerb of %d cm: %s" % [roundi(high * 100.0), "she walks up it" if high < 0.4 else "it stops her"], mounted == (high < 0.4), "%.2f up, %.1f past the edge" % [ember.global_position.y - Y, -6.0 - ember.global_position.z])
	# ---- a shin-high edge: never down on the way up
	await put(Vector3(-20, Y + 0.1, -3.2))
	Input.action_press("move_forward")
	await frames(8)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	var modes := {}
	var low := INF
	var at_catch := INF
	for i in 80:
		await get_tree().physics_frame
		if ember._grab_t >= 0.0:
			modes[ember._grab_mode] = true
			at_catch = minf(at_catch, ember._grab_from.y)
			low = minf(low, ember.global_position.y)
		elif not modes.is_empty():
			break
	Input.action_release("move_forward")
	await frames(10)
	check("an edge at her shins: she steps up, and never sinks first", modes.keys() == ["step"] and low >= at_catch - 0.001 and ember.global_position.y > Y + 1.5, "%s, lowest %.2f of %.2f" % [modes.keys(), low - Y, at_catch - Y])
	# ---- death
	await put(Vector3(5, Y + 0.1, 5))
	GameState.flags.erase("rose_again")
	GameState.hearts = 1
	ember.hurt(1, ember.global_position + Vector3(0, 0, 1))
	check("at her last heart she starts to fall to ash", ember.dying and GameState.hearts == 0)
	var t := 0
	while ember.dying and t < 400:
		await get_tree().physics_frame
		t += 1
	check("and rises whole where the place says, some three seconds later", not ember.dying and GameState.whole() and t > 120 and t < 290 and ember.model.visible and not ember.frozen, "%.1f s, at %s" % [t / 60.0, ember.global_position])
	# ---- and in every place there is: she gets up again, whole, and can walk
	if OS.get_cmdline_user_args().has("everywhere"):
		for area: String in ["village", "hollow", "field", "town", "nestwood", "grounds", "canyon", "pyre", "shore", "ashlands", "gorge", "sanctum", "shrine", "forge", "heartwood", "keep", "aerie", "understair", "thehollow", "barrow", "seacave", "mine", "glasshouse"]:
			await main.goto(area, true)
			await frames(30)
			GameState.clear_all_messages()
			ember._invuln = 0.0
			ember._guard_t = 0.0
			GameState.hearts = 1
			ember.hurt(1, ember.global_position + ember.global_basis.z)
			var began: bool = ember.dying
			var n := 0
			while ember.dying and n < 400:
				await get_tree().physics_frame
				n += 1
			GameState.clear_all_messages()
			await frames(30)
			GameState.clear_all_messages()
			var p0: Vector3 = ember.global_position
			for way: String in ["move_forward", "move_back"]:
				Input.action_press(way)
				await frames(40)
				Input.action_release(way)
			check("%s: she falls to ash and rises" % area, began and not ember.dying and GameState.whole() and ember.model.visible and not ember.frozen and main.area_name == area and main.hud.fade < 0.05 and ember.is_on_floor(), "%.1f s, fade %.2f, floor %s, moved %.1f m" % [n / 60.0, main.hud.fade, ember.is_on_floor(), ember.global_position.distance_to(p0)])
	print("test_moves: %d failures" % fails)
	get_tree().quit(1 if fails > 0 else 0)
