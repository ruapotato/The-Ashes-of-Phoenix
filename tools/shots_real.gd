extends Node
## Pictures out of the real game, by its own camera and with the real buttons: her fall to ash and her rebirth, her wake,
## and what she holds up. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 960x600 --path . res://tools/shots_real.tscn -- play [death] [wake] [items] [glide] [ash]
##       [opening] [hop] [crawl]   (the opening under the Roost; a jump with Flick shaken off; a swim, a frame at a time)
## They go to screens/real_<what>_<n>.png

var main: Node
var ember: EmberPlayer


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func snap(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/real_%s.png" % name_)


func put(at: Vector3, yaw: float) -> void:
	ember.velocity = Vector3.ZERO
	ember.global_position = at
	ember.rotation.y = yaw
	main.rig.yaw = yaw + PI
	main.rig.rotation.y = main.rig.yaw
	await frames(40)
	GameState.clear_all_messages()


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(40)
	ember = main.player
	GameState.save_path = ""
	GameState.time_scale = 0.0
	WorldLife.weather = "clear"
	WorldLife.weather_left = 99999.0
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "ashform": true, "wand": true}
	GameState.set_time(10.0)
	await main.goto("village", true)
	await frames(30)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for part: String in ["death", "wake", "items", "glide", "ash", "opening", "hop", "crawl"]:
		if args.has(part):
			await call("_" + part)
	get_tree().quit()


func _death() -> void:
	await put(main.area.ground(0, 14) + Vector3(0, 0.1, 0), 0.6)
	EmberPlayer.quick_death = false
	GameState.flags["rose_again"] = true
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + ember.global_basis.z)
	var t := 0
	var k := 0
	while ember.dying and t < 700:
		if t % 14 == 0:
			await snap("death_%02d" % k)
			k += 1
		await get_tree().physics_frame
		t += 1
	print("dying took %.2f s, %d pictures" % [t / 60.0, k])
	await frames(20)
	await snap("death_%02d" % k)
	EmberPlayer.quick_death = true


func _wake() -> void:
	var best: Vector3 = _deep_water()
	if best == Vector3.INF:
		return
	await put(best, PI * 0.5)
	await snap("wake_still")
	Input.action_press("move_forward")
	for k in 3:
		await frames(50)
		await snap("wake_%d" % k)
	Input.action_press("move_right", 0.6)
	await frames(60)
	await snap("wake_turn")
	Input.action_release("move_right")
	Input.action_release("move_forward")


## Swimming on from where the river is deep, a picture every eighth of a second or so.
func _crawl() -> void:
	var best: Vector3 = _deep_water()
	if best == Vector3.INF:
		return
	await put(best + Vector3(4.0, 0, 0), -PI * 0.5)
	Input.action_press("move_forward")
	await frames(30)
	for k in 12:
		await snap("crawl_%02d" % k)
		await frames(7)
	Input.action_release("move_forward")
	await frames(70)
	for k in 4:
		await snap("crawl_tread_%d" % k)
		await frames(10)


## The opening: asleep under the Roost with Flick beside her; he speaks, she wakes, and he goes up to her head.
func _opening() -> void:
	GameState.items = {}
	ember.model.set_grip(false, false, false)
	ember.model.sword.visible = false
	ember.model.shield.visible = false
	main.hud.fade = 1.0
	ember.frozen = true
	main.call("_wake_up")
	var t := 0
	var k := 0
	var spoken := false
	while ember.frozen or t < 30:
		if t % 30 == 0 or (spoken and t % 10 == 0 and k < 40):
			await snap("opening_%02d" % k)
			k += 1
		if t == 240 and GameState.message_text != "":
			GameState.clear_message()
			spoken = true
		await get_tree().physics_frame
		t += 1
		if t > 1500:
			break
	await snap("opening_%02d" % k)


## A running jump on open ground: Flick is shaken off as she comes down and flies back.
func _hop() -> void:
	await put(main.area.ground(0, 14) + Vector3(0, 0.1, 0), 0.6)
	Input.action_press("move_forward")
	await frames(30)
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	for k in 16:
		await snap("hop_%02d" % k)
		await frames(4)
	Input.action_release("move_forward")
	await frames(30)
	await snap("hop_%02d" % 16)


func _deep_water() -> Vector3:
	# where the river is deep and longest
	var best := Vector3.INF
	var run := 0
	for z in range(-60, 60, 2):
		for x in range(-60, 60, 2):
			var p := Vector3(x, 0, z)
			var y: float = ember.water_here(p)
			if y == -INF:
				continue
			var n := 0
			for k in 14:
				var q: Vector3 = p + Vector3(k, 0, 0)
				var hit: Dictionary = ember.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, y + 0.5, q.z), Vector3(q.x, y - 3.0, q.z), 1))
				if ember.water_here(q) != -INF and (hit.is_empty() or (hit["position"] as Vector3).y < y - 1.5):
					n += 1
				else:
					break
			if n > run:
				run = n
				best = Vector3(x, y - 1.3, z)
	print("deep water at %s, %d m of it" % [best, run])
	return best


func _items() -> void:
	await put(main.area.ground(0, 14) + Vector3(0, 0.1, 0), 0.6)
	var cam := Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	cam.make_current()
	for id: String in ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "brightblade", "mirror", "tide_pearl"]:
		GameState.clear_all_messages()
		ember.model.release()
		await frames(50)
		ember.model.held_item = str({"brightblade": "emberblade", "mirror": "wingshield"}.get(id, id))
		if id in ["brightblade", "mirror"]:
			GameState.items[id] = true
		ember.model.play("item")
		await frames(66)
		var at: Vector3 = ember.global_position + Vector3(0, 1.35, 0)
		cam.look_at_from_position(at + ember.global_basis.z * 4.2 + ember.global_basis.x * 0.9 + Vector3(0, 0.1, 0), at)
		await snap("item_" + id)
	cam.queue_free()
	main.rig.camera.make_current()


func _glide() -> void:
	await put(main.area.ground(0, 14) + Vector3(0, 9.0, 0), 0.6)
	ember.global_position.y += 10.0
	Input.action_press("jump")
	Input.action_press("move_forward")
	await frames(60)
	await snap("glide")
	Input.action_release("jump")
	Input.action_release("move_forward")
	await frames(90)


func _ash() -> void:
	await put(main.area.ground(0, 14) + Vector3(0, 0.1, 0), 0.6)
	ember.ash_form()
	for k in 9:
		await snap("ash_%d" % k)
		await frames(16)
