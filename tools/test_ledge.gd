extends Node
## Catching edges, and steering on the wing.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_ledge.tscn -- play [shots]

var fails := 0
var main: Node
var ember: EmberPlayer
var arena: Node3D
var cam: Camera3D
const Y := 400.0


func check(what: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + what + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func box(pos: Vector3, size: Vector3, meta: String = "") -> void:
	var b := StaticBody3D.new()
	b.position = pos
	if meta != "":
		b.set_meta(meta, true)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.round_box(size, 0.05)
	mi.material_override = WorldProps.mat("stone")
	b.add_child(mi)
	arena.add_child(b)


func put(p: Vector3) -> void:
	for a: String in ["move_forward", "move_back", "move_left", "move_right", "jump"]:
		Input.action_release(a)
	GameState.clear_all_messages()
	ember._end_moves()
	ember._grab_wait = 0.0
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	ember.rotation.y = PI
	main.rig.yaw = 0.0
	await frames(20)


## Runs north from p, jumps after `run` frames. Returns the highest she stands within two seconds.
func leap(p: Vector3, run: int, shot: String = "") -> bool:
	await put(p)
	var caught := false
	var go: String = "move_right" if shot != "" else "move_forward"       # (steering goes by the camera, which looks west in the pictures)
	Input.action_press(go)
	await frames(run)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	var out: Image
	for i in 130:
		await get_tree().physics_frame
		if ember._grab_t >= 0.0:
			caught = true
			if shot != "" and int(ember._grab_t * 60.0) in [8, 17, 24, 29, 34, 40]:
				var at: int = [8, 17, 24, 29, 34, 40].find(int(ember._grab_t * 60.0))
				await RenderingServer.frame_post_draw
				var im: Image = get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				var w: int = im.get_height() * 6 / 10
				if out == null:
					out = Image.create(w * 6, im.get_height(), false, Image.FORMAT_RGB8)
				out.blit_rect(im, Rect2i((im.get_width() - w) / 2, 0, w, im.get_height()), Vector2i(w * at, 0))
			if ember._grab_mode == "hang" and ember._grab_t > 0.35:
				Input.action_press("jump")
			elif ember._grab_mode == "climb":
				Input.action_release("jump")
		elif caught or (i > 20 and ember.is_on_floor() and ember.global_position.y > Y + 0.9):
			Input.action_release(go)
	Input.action_release(go)
	if out:
		out.save_png("res://screens/ledge.png")
	return caught


func _ready() -> void:
	var shots: bool = OS.get_cmdline_user_args().has("shots")
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	ember = main.player
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true}
	arena = Node3D.new()
	add_child(arena)
	box(Vector3(0, Y - 0.5, 0), Vector3(60, 1, 60))
	var k := 0
	for h: float in [1.1, 1.5, 1.7, 2.0, 1.5]:
		box(Vector3(-20 + k * 8.0, Y + h * 0.5, -8), Vector3(4, h, 4), "no_grab" if k == 4 else "")
		k += 1
	if shots:
		cam = Camera3D.new()
		cam.fov = 40.0
		add_child(cam)
		cam.look_at_from_position(Vector3(-5.6, Y + 2.0, -4.4), Vector3(-12, Y + 1.75, -6.0))
		cam.make_current()
		await leap(Vector3(-12, Y + 0.1, -3.4), 6, "climb")
		var strip: Image
		for w in 3:
			await put(Vector3(10, Y + 0.1, 10))
			cam.look_at_from_position(Vector3(11.6, Y + 1.5, 15.2), Vector3(10, Y + 0.85, 9.6))
			await frames(3)
			ember.rotation.y = 0.0
			Input.action_press("block")
			await frames(20)
			# (she faces the camera, so walking away from it is walking backward)
			Input.action_press(["move_forward", "move_left", "move_right"][w])
			await frames([44, 22, 22][w])
			await RenderingServer.frame_post_draw
			var im: Image = get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			if strip == null:
				strip = Image.create(1800, 720, false, Image.FORMAT_RGB8)
			strip.blit_rect(im, Rect2i(340, 0, 600, 720), Vector2i(600 * w, 0))
			for a: String in ["move_forward", "move_left", "move_right", "block"]:
				Input.action_release(a)
		strip.save_png("res://screens/shieldwalk.png")
		await put(Vector3(0, Y + 30, 20))
		Input.action_press("jump")
		Input.action_press("move_forward")
		await frames(70)
		Input.action_release("move_forward")
		Input.action_press("move_right")
		await frames(14)
		cam.look_at_from_position(ember.global_position + Vector3(0.5, 0.8, 4.5), ember.global_position + Vector3(0, 0.8, 0))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screens/glide_turn.png")
		get_tree().quit()
		return
	var tops: Array = []
	k = 0
	for h: float in [1.1, 1.5, 1.7, 2.0, 1.5]:
		var caught: bool = await leap(Vector3(-20 + k * 8.0, Y + 0.1, -3.4), 6)
		tops.append([h, caught, ember.global_position.y - Y])
		k += 1
	check("1.5 m: she catches the edge and climbs it", tops[1][1] and absf(tops[1][2] - 1.5) < 0.1, str(tops[1]))
	check("so she does at 1.7 m", tops[2][1] and absf(tops[2][2] - 1.7) < 0.1, str(tops[2]))
	# ---- hanging: a jump climbs, anything else lets go
	for way: String in ["move_back", "attack", "none"]:
		# (falling past the edge of a two-metre block she came off, as at the rim of the well)
		await put(Vector3(4, Y + 0.1, -5.6))
		Input.action_press("move_forward")
		ember.global_position = Vector3(4, Y + 1.15, -5.72)
		ember.velocity = Vector3(0, -0.5, 0)
		ember._floor_y = Y + 2.0
		ember._coyote = 0.0
		for i in 60:
			await get_tree().physics_frame
			if ember._grab_mode == "hang":
				break
		Input.action_release("move_forward")
		await frames(40)
		var held: bool = ember._grab_mode == "hang"
		if way != "none":
			Input.action_press(way)
			await frames(3)
			Input.action_release(way)
		await frames(40)
		check("she hangs there; %s" % ("and goes on hanging" if way == "none" else "%s lets go" % way), held and ((ember._grab_mode == "hang") == (way == "none")) and (way == "none" or ember.is_on_floor() and ember.global_position.y < Y + 0.1), "%s %s" % [ember._grab_mode, ember.global_position])
	# what moves she may step up on, but not hang from
	var lift := AnimatableBody3D.new()
	var lcs := CollisionShape3D.new()
	var lsh := BoxShape3D.new()
	lsh.size = Vector3(4, 2, 4)
	lcs.shape = lsh
	lift.add_child(lcs)
	arena.add_child(lift)
	lift.global_position = Vector3(24, Y + 1.0, -8)
	await put(Vector3(24, Y + 0.1, -5.6))
	Input.action_press("move_forward")
	ember.global_position = Vector3(24, Y + 1.15, -5.72)
	ember.velocity = Vector3(0, -0.5, 0)
	ember._floor_y = Y + 2.0
	ember._coyote = 0.0
	var hung := false
	for i in 40:
		await get_tree().physics_frame
		hung = hung or ember._grab_mode == "hang"
	Input.action_release("move_forward")
	check("she does not hang from a thing that moves", not hung and ember.is_on_floor())
	check("1.1 m is an ordinary jump", absf(tops[0][2] - 1.1) < 0.1, str(tops[0]))
	check("2.0 m is out of reach", not tops[3][1] and tops[3][2] < 0.2, str(tops[3]))
	check("what is marked no_grab cannot be caught", not tops[4][1] and tops[4][2] < 0.2, str(tops[4]))

	# ---- on the wing
	await put(Vector3(0, Y + 25, 20))
	Input.action_press("jump")
	Input.action_press("move_forward")
	await frames(80)
	check("(she is gliding north)", ember.gliding and ember.velocity.z < -4.5, str(ember.velocity))
	Input.action_release("move_forward")
	Input.action_press("move_right")
	var worst := 0.0
	var last := Vector2(ember.velocity.x, ember.velocity.z)
	var yaw: float = ember.rotation.y
	var worst_yaw := 0.0
	var quarter := 0
	for i in 90:
		await get_tree().physics_frame
		var now := Vector2(ember.velocity.x, ember.velocity.z)
		worst = maxf(worst, absf(rad_to_deg(last.angle_to(now))))
		worst_yaw = maxf(worst_yaw, absf(rad_to_deg(angle_difference(yaw, ember.rotation.y))))
		last = now
		yaw = ember.rotation.y
		if quarter == 0 and now.normalized().x > 0.95:
			quarter = i
	check("a turn on the wing is a curve", worst < 5.5 and worst_yaw < 5.0 and quarter > 25 and quarter < 70, "%.1f deg a frame at most, body %.1f, a quarter turn in %.2f s" % [worst, worst_yaw, quarter / 60.0])
	Input.action_release("move_right")
	Input.action_press("move_left")
	var x0: float = ember.global_position.x
	var far := 0.0
	var back := 0
	for i in 150:
		await get_tree().physics_frame
		far = maxf(far, ember.global_position.x - x0)
		if back == 0 and ember.velocity.x < -4.0:
			back = i
	check("pulled back, she slows and then comes round", back > 40 and back < 110 and far < 4.0, "%.2f s, carried on %.1f m" % [back / 60.0, far])
	# ---- behind the shield
	for way: Array in [["move_back", Vector3(0, 0, 1)], ["move_left", Vector3(-1, 0, 0)], ["move_right", Vector3(1, 0, 0)]]:
		await put(Vector3(20, Y + 0.1, 15))
		Input.action_press("block")
		await frames(12)
		var p0: Vector3 = ember.global_position
		Input.action_press(way[0])
		await frames(80)
		var went: Vector3 = ember.global_position - p0
		check("shield up, %s: she goes that way and keeps facing north" % way[0], went.normalized().dot(way[1]) > 0.98 and went.length() > 1.0 and absf(angle_difference(ember.rotation.y, PI)) < 0.03 and ember.guarding, "%s, facing off by %.2f" % [went, angle_difference(ember.rotation.y, PI)])
		Input.action_release(way[0])
		Input.action_release("block")
		await frames(5)
	print("test_ledge: %d failures" % fails)
	get_tree().quit(1 if fails > 0 else 0)
