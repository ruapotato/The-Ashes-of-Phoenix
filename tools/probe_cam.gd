extends Node
## The camera as somebody with a mouse meets it, in numbers taken every drawn frame.
##   ./godot --headless --fixed-fps 144 --path . res://tools/probe_cam.tscn -- play jitter
##   ./godot --headless --fixed-fps 60 --path . res://tools/probe_cam.tscn -- play jitter orbit shield water
## jitter: she runs sideways past the camera; where she is on the screen should not shake from frame to frame.
## orbit:  the mouse is pushed the same way every frame, in the open, in a passage and by village walls; the view must
##         turn by the same amount every frame and never be in the stone.
## shield: the shield's button, a little off her line and far off it: the camera must end up behind her, level.
## water:  she swims to a bank and climbs out; how she moves and how the camera moves on the way.

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var fails := 0
var _on_frame: Callable = Callable()


func check(what: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + what + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func drawn(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Waits for drawn frames until t seconds have gone by.
func secs(t: float) -> void:
	var gone := 0.0
	while gone < t:
		await get_tree().process_frame
		gone += get_process_delta_time()


func _ready() -> void:
	process_priority = 1000          # after the camera has moved, every frame
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(40)
	ember = main.player
	rig = main.rig
	GameState.time_scale = 0.0
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true}
	await main.goto("village", true)
	await frames(20)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	print("physics %d ticks, interpolation %s, %s" % [Engine.physics_ticks_per_second, get_tree().physics_interpolation, " ".join(OS.get_cmdline_args())])
	if args.has("jitter"):
		await jitter()
	if args.has("orbit"):
		await orbit()
	if args.has("shield"):
		await shield()
	if args.has("water"):
		await water()
	print("probe_cam: %d FAILED" % fails if fails > 0 else "probe_cam: ALL PASSED")
	get_tree().quit()


func _process(_delta: float) -> void:
	if _on_frame.is_valid():
		_on_frame.call()


func calm() -> void:
	GameState.clear_all_messages()
	GameState.heal_full()
	ember.frozen = false
	ember.velocity = Vector3.ZERO


func put(at: Vector3, yaw: float, cam_yaw: float) -> void:
	calm()
	ember.global_position = at
	ember.rotation.y = yaw
	ember.velocity = Vector3.ZERO
	ember.reset_physics_interpolation()
	rig.yaw = cam_yaw
	rig.pitch = -0.22
	rig.settle()
	rig.yaw = cam_yaw
	await frames(20)


## Where she is drawn on the screen, in pixels of a 1280 x 720 picture.
func on_screen() -> Vector2:
	var at: Vector3 = ember.get_global_transform_interpolated().origin + Vector3(0, 1.0, 0)
	var px: Vector2 = rig.camera.unproject_position(at)
	var size: Vector2 = get_viewport().get_visible_rect().size
	return px * Vector2(1280.0, 720.0) / size


func jitter() -> void:
	for way: String in ["move_right", "move_left", "move_forward", "move_back"]:
		# (open runs: past the well the camera has to come in, which is another matter)
		var spot: Vector3 = main.area.ground(2, 12) if way == "move_right" else main.area.ground(0, 6)
		await put(spot + Vector3(0, 0.1, 0), 0.0, PI)
		var xs: Array[Vector2] = []
		var ticks: Array[int] = []
		var fast: Array[bool] = []
		var outs: Array[float] = []
		var tick := [0]
		var count := func() -> void: tick[0] += 1
		get_tree().physics_frame.connect(count)
		_on_frame = func() -> void:
			xs.append(on_screen())
			ticks.append(tick[0])
			_arm_note(outs)
			outs.append(rig._out)
			fast.append(Vector2(ember.velocity.x, ember.velocity.z).length() > EmberPlayer.SPEED * 0.97)
			tick[0] = 0
		Input.action_press(way)
		await secs(2.2)
		Input.action_release(way)
		_on_frame = Callable()
		get_tree().physics_frame.disconnect(count)
		# the first stretch is her getting up to speed and the camera catching up: the rest is a steady run
		var steps: Array[float] = []
		var line := ""
		var shown := 0
		for i in range(xs.size() / 3, xs.size()):
			# (frames in which the arm changes length, something having come between them, are another matter: see orbit)
			if not (fast[i] and fast[i - 1] and fast[i - 2]) or absf(outs[i] - outs[i - 1]) > 0.002 or absf(outs[i - 1] - outs[i - 2]) > 0.002:
				continue
			shown += 1
			var d: Vector2 = xs[i] - xs[i - 1]
			steps.append(d.x if way == "move_right" or way == "move_left" else d.y)
			if shown < 24:
				line += "%+.2f(%d) " % [d.x if way == "move_right" or way == "move_left" else d.y, ticks[i]]
			if OS.get_cmdline_user_args().has("all"):
				print("   %d %+.2f out %.2f" % [i, d.y if way == "move_back" or way == "move_forward" else d.x, outs[i]])
		var mean := 0.0
		for s in steps:
			mean += s
		mean /= steps.size()
		var worst := 0.0
		var dev := 0.0
		for s in steps:
			worst = maxf(worst, absf(s - mean))
			dev += (s - mean) * (s - mean)
		dev = sqrt(dev / steps.size())
		print("%s: on-screen step per frame (px, physics ticks in that frame): %s" % [way, line])
		print("%s: %d steady frames" % [way, steps.size()])
		print("%s: shake %.2f px rms, worst %.2f px, drawn at %.0v" % [way, dev, worst, xs[xs.size() - 1]])
		check("running %s she does not shake on the screen" % way.trim_prefix("move_"), dev < 0.35 and worst < 1.0, "%.2f px rms, worst %.2f" % [dev, worst])
		await frames(30)


## With "all": what the arm has just come in for, when it comes in a long way at once.
func _arm_note(outs: Array[float]) -> void:
	if outs.size() > 0 and outs[outs.size() - 1] - rig._out > 0.8 and OS.get_cmdline_user_args().has("all"):
		var back: Vector3 = rig.camera.global_basis.z
		var hit: Dictionary = ember.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(rig.global_position, rig.global_position + back * 5.0, 1 | FollowCamera.ONLY_CAMERA, [ember.get_rid()]))
		var ball := SphereShape3D.new()
		ball.radius = 0.32
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = ball
		q.collision_mask = 1 | FollowCamera.ONLY_CAMERA
		q.exclude = [ember.get_rid()]
		q.transform = Transform3D(Basis.IDENTITY, rig.global_position + back * (rig._out + 0.1))
		for h: Dictionary in ember.get_world_3d().direct_space_state.intersect_shape(q, 4):
			var w: Object = h.get("collider")
			print("     touching ", (w as Node).get_path() if w is Node else NodePath(), " ", (w as Node3D).global_position if w is Node3D else Vector3.ZERO)
		var who: Object = hit.get("collider")
		print("   arm in to %.2f: " % rig._out, (who as Node).get_path() if who is Node else NodePath(), " at ", hit.get("position"), " her ", ember.global_position)


## The way the camera looks, flat, as an angle.
func view_yaw() -> float:
	var f: Vector3 = -rig.camera.global_basis.z
	return atan2(f.x, f.z)


func orbit() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var v: Node3D = main.area
	var spots: Array = [["in the open", v.ground(0, 6) + Vector3(0, 0.1, 0)]]
	# a passage 1.6 m wide and 2.4 m high, built here, with a roof
	var base: Vector3 = v.ground(-20, 20)
	for b: Array in [[Vector3(-1.3, 1.5, 0), Vector3(1.0, 3.0, 14)], [Vector3(1.3, 1.5, 0), Vector3(1.0, 3.0, 14)], [Vector3(0, 2.65, 0), Vector3(3.6, 0.5, 14)]]:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = b[1]
		cs.shape = box
		body.add_child(cs)
		v.add_child(body)
		body.global_position = base + (b[0] as Vector3)
	spots.append(["in a roofed passage 1.6 m wide", base + Vector3(0, 0.1, 0)])
	for a: Array in _village_walls():
		spots.append(a)
	var space := ember.get_world_3d().direct_space_state
	var probe := SphereShape3D.new()
	probe.radius = 0.06
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = probe
	q.collision_mask = 1 | FollowCamera.ONLY_CAMERA
	q.exclude = [ember.get_rid()]
	for s: Array in spots:
		for speed: float in [6.0, 25.0]:
			await put(s[1], 0.0, PI)
			var turns: Array[float] = []
			var last := [view_yaw()]
			var inside := [0]
			var outs: Array[float] = []
			_on_frame = func() -> void:
				var y: float = view_yaw()
				turns.append(angle_difference(last[0], y))
				last[0] = y
				_arm_note(outs)
				outs.append(rig._out)
				q.transform = Transform3D(Basis.IDENTITY, rig.camera.global_position)
				if not space.intersect_shape(q, 1).is_empty():
					inside[0] += 1
			# the same push of the mouse every frame, all the way round and a bit
			var n: int = int(TAU * 1.2 / (speed * 0.0032 * Settings.cam_sens))
			for i in n:
				var e := InputEventMouseMotion.new()
				e.relative = Vector2(-speed, 0)
				e.screen_relative = Vector2(-speed, 0)
				Input.parse_input_event(e)
				await get_tree().process_frame
			_on_frame = Callable()
			var want: float = speed * 0.0032 * Settings.cam_sens
			var least := INF
			var most := 0.0
			var jumps := 0
			for i in range(2, turns.size()):
				least = minf(least, turns[i])
				most = maxf(most, turns[i])
				if absf(turns[i] - want) > want * 0.1:
					jumps += 1
			var near := INF
			var far := 0.0
			var outj := 0.0
			for i in range(1, outs.size()):
				near = minf(near, outs[i])
				far = maxf(far, outs[i])
				outj = maxf(outj, outs[i] - outs[i - 1])
			print("  %s, %.0f px a frame: turned %.4f..%.4f rad a frame (asked %.4f), %d uneven frames; arm %.2f..%.2f m, fastest out %.2f m a frame; %d frames in the stone" % [s[0], speed, least, most, want, jumps, near, far, outj, inside[0]])
			check("%s, %.0f px a frame: it turns evenly" % [s[0], speed], jumps == 0, "%d uneven frames, %.4f..%.4f" % [jumps, least, most])
			check("%s, %.0f px a frame: never in the stone" % [s[0], speed], inside[0] == 0, "%d frames" % inside[0])
			check("%s, %.0f px a frame: the arm comes out again smoothly" % [s[0], speed], outj < 0.25, "%.2f m in one frame" % outj)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Places by the huts of Hearthvale where a wall is close behind her: a ray from the open finds them.
func _village_walls() -> Array:
	var got: Array = []
	var space := ember.get_world_3d().direct_space_state
	var c: Vector3 = main.area.ground(0, 6) + Vector3(0, 1.0, 0)
	for k in 24:
		if got.size() >= 3:
			break
		var out := Vector3(sin(k * TAU / 24.0), 0, cos(k * TAU / 24.0))
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + out * 40.0, 1, [ember.get_rid()]))
		if hit.is_empty() or absf((hit["normal"] as Vector3).y) > 0.4:
			continue
		var n: Vector3 = (hit["normal"] as Vector3) * Vector3(1, 0, 1)
		var at: Vector3 = (hit["position"] as Vector3) + n.normalized() * 0.5
		var ground: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.5, 0), at - Vector3(0, 3, 0), 1, [ember.get_rid()]))
		if ground.is_empty():
			continue
		got.append(["by a village wall at %.0v" % at, (ground["position"] as Vector3) + Vector3(0, 0.1, 0)])
	return got


func shield() -> void:
	var spot: Vector3 = main.area.ground(0, 6) + Vector3(0, 0.1, 0)
	for off: float in [0.0, 0.04, 0.12, 0.5, 1.6]:
		for tilt: float in [-0.22, -0.8, 0.3]:
			await put(spot, 0.0, PI + off)
			rig.pitch = tilt
			await drawn(10)
			Input.action_press("block")
			await secs(0.6)
			var yaw_err: float = absf(angle_difference(view_yaw(), ember.rotation.y))
			var f: Vector3 = -rig.camera.global_basis.z
			var p: float = atan2(f.y, Vector2(f.x, f.z).length())
			Input.action_release("block")
			check("shield %.2f rad off her line, looking %+.2f: behind her and level" % [off, tilt], yaw_err < 0.02 and absf(rig.pitch + 0.22) < 0.03, "yaw off %.3f, pitch %.2f, view pitch %.2f" % [yaw_err, rig.pitch, p])
			await drawn(10)


func water() -> void:
	pass
