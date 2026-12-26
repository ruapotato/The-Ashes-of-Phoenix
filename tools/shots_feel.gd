extends Node
## Pictures of fires burning, a blow on the shield, a blow taken and the heart row. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --path . res://tools/shots_feel.tscn -- play
## Each picture is three moments side by side (screens/feel_*.png).

var main: Node
var ember: EmberPlayer
var cam: Camera3D


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func strip(name_: String, gap: int = 7) -> void:
	var out: Image
	for k in 3:
		await RenderingServer.frame_post_draw
		var im: Image = get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var w: int = mini(im.get_width(), int(im.get_height() * 0.9))
		if out == null:
			out = Image.create(w * 3, im.get_height(), false, Image.FORMAT_RGB8)
		out.blit_rect(im, Rect2i((im.get_width() - w) / 2, 0, w, im.get_height()), Vector2i(w * k, 0))
		await frames(gap)
	out.save_png("res://screens/feel_%s.png" % name_)


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)
	cam.make_current()


func _ready() -> void:
	if OS.get_cmdline_user_args().has("fires"):
		await fires()
		return
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	ember = main.player
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true}
	cam = Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	await main.goto("village", true)
	GameState.set_time(10.0)
	WorldProps.campfire(main.area, 0.0, 9.0)
	ember._fires_of = null
	var p: Vector3 = main.area.ground(0, 9)
	ember.global_position = p + Vector3(3, 0.1, 0)
	await frames(30)
	GameState.clear_all_messages()
	look(p + Vector3(0, 1.1, 3.0), p + Vector3(0, 0.45, 0))
	await strip("campfire")
	ember.global_position = p + Vector3(0, 0.1, 0)
	ember.rotation.y = 0.0
	GameState.hearts = 1
	await frames(40)
	look(p + Vector3(0.6, 1.5, 3.8), p + Vector3(0, 0.95, 0))
	await strip("standing")
	ember.global_position = p + Vector3(5, 0.1, 0)
	GameState.heal_full()
	Input.action_press("block")
	await frames(30)
	var q: Vector3 = ember.global_position
	look(q + Vector3(2.4, 1.6, 3.4), q + Vector3(0, 0.95, 0))
	ember.hurt(1, q + Vector3(0, 0, 1))
	await strip("blocked", 4)
	Input.action_release("block")
	await frames(60)
	q = ember.global_position
	look(q + Vector3(4.5, 1.6, 0.0), q + Vector3(0, 0.95, -1.0))
	ember.hurt(1, q + Vector3(0, 0, 1))
	await strip("hit", 8)
	await main.goto("home", true)
	await frames(20)
	GameState.clear_all_messages()
	look(Vector3(0, 1.3, -0.6), Vector3(0, 0.7, -4.0))
	await strip("hearth")
	await main.goto("sanctum", true)
	await frames(20)
	GameState.clear_all_messages()
	main.area._set_lit("flame", true)
	ember.global_position = Vector3(0, 0.2, -13)
	look(Vector3(-3.0, 1.9, -15.6), Vector3(-5, 1.7, -18))
	await frames(10)
	await strip("brazier")
	get_tree().quit()


## A few of the other fires of the game, wherever they stand.
func fires() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	ember = main.player
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true}
	cam = Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	for a: String in OS.get_cmdline_user_args().slice(2):
		await main.goto(a, true)
		await frames(20)
		GameState.clear_all_messages()
		var t0: int = Time.get_ticks_usec()
		ember._find_fires(main.area)
		print("%s: %d fires, %.1f ms to find them" % [a, ember._fires.size(), (Time.get_ticks_usec() - t0) / 1000.0])
		var n := 0
		for f: Array in ember._fires:
			var mi: Node3D = f[0][0]
			if not mi.is_visible_in_tree():
				continue
			var at: Vector3 = f[1]
			ember.frozen = true
			ember.visible = false
			ember.global_position = at + Vector3(0, 0.5, 0)
			var space := ember.get_world_3d().direct_space_state
			var from := Vector3.INF
			for k in 12:
				var c: Vector3 = at + Vector3(sin(k * TAU / 12.0) * 2.6, 0.9, cos(k * TAU / 12.0) * 2.6)
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(c, at + Vector3(0, 0.5, 0) + (c - at).normalized() * 0.9, 1)).is_empty():
					from = c
					break
			if from == Vector3.INF:
				continue
			look(from, at + Vector3(0, 0.35, 0))
			await frames(12)
			GameState.clear_all_messages()
			await strip("%s_%d" % [a, n], 6)
			n += 1
			if n == 2:
				break
	get_tree().quit()
