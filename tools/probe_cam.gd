extends Node
## The camera as somebody with a mouse meets it, in numbers taken every drawn frame.
##   ./godot --headless --fixed-fps 144 --path . res://tools/probe_cam.tscn -- play jitter
##   ./godot --headless --fixed-fps 60 --path . res://tools/probe_cam.tscn -- play jitter orbit shield water cost dungeon=sanctum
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
	for a: String in args:
		if a.begins_with("dungeon="):
			await main.goto(a.trim_prefix("dungeon="), true)
			await frames(30)
			await orbit(a.trim_prefix("dungeon="))
	if args.has("cost"):
		await cost()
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
		print("%s: shake %.2f px rms, worst %.2f px, drawn at %.0v, arm %.2f, turned %.2f by itself" % [way, dev, worst, xs[xs.size() - 1], rig._out, angle_difference(PI, rig.yaw)])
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


func orbit(in_dungeon: String = "") -> void:
	rig.pretend_held = true
	var v: Node3D = main.area
	var spots: Array = [] if in_dungeon != "" else [["in the open", v.ground(0, 6) + Vector3(0, 0.1, 0)]]
	if in_dungeon != "":
		await _orbit_spots(spots, _corridors())
		rig.pretend_held = false
		return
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
	await _orbit_spots(spots, [])
	rig.pretend_held = false


## Narrow passages of the dungeon she is in: floor under foot, walls close on two sides, open along.
func _corridors() -> Array:
	var got: Array = []
	var space := ember.get_world_3d().direct_space_state
	var skip: Array[RID] = [ember.get_rid()]
	for gz in range(0, -180, -2):
		for gx in range(-90, 90, 2):
			if got.size() >= 3:
				return got
			var top := Vector3(gx, 2.2, gz)
			var down: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top - Vector3(0, 3.0, 0), 1, skip))
			if down.is_empty() or (down["normal"] as Vector3).y < 0.9:
				continue
			var eye: Vector3 = (down["position"] as Vector3) + Vector3(0, 1.0, 0)
			var d: Array[float] = []
			for w: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
				var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + w * 12.0, 1, skip))
				d.append(12.0 if hit.is_empty() else eye.distance_to(hit["position"]))
			var across: float = minf(d[0] + d[1], d[2] + d[3])
			var along: float = maxf(d[0] + d[1], d[2] + d[3])
			if across < 3.2 and along > 8.0 and minf(minf(d[0], d[1]), minf(d[2], d[3])) > 0.5:
				var far_enough := true
				for g: Array in got:
					far_enough = far_enough and (g[1] as Vector3).distance_to(eye) > 10.0
				if far_enough:
					got.append(["in a %s passage %.1f m wide" % [main.area_name, across], (down["position"] as Vector3) + Vector3(0, 0.1, 0)])
	return got


## Controls on the screen that would take mouse motion for themselves where the held pointer sits.
func _catchers() -> Array[String]:
	var got: Array[String] = []
	var mid: Vector2 = get_viewport().get_visible_rect().size * 0.5
	for n in get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_global_rect().has_point(mid):
			got.append("%s (%s)" % [c.get_path(), c.get_class()])
	return got


func _orbit_spots(spots: Array, more: Array) -> void:
	print("  controls that catch the mouse in the middle of the screen: ", _catchers())
	GameState.toast("Hearthvale")
	GameState.show_message("It won't open.")
	await frames(30)
	print("  ...with a message and a toast up: ", _catchers())
	GameState.clear_all_messages()
	await frames(10)
	spots.append_array(more)
	var v: Node3D = main.area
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
			if ember.global_position.distance_to(s[1]) > 1.0:
				print("  (%s: she does not stay there, skipped)" % s[0])
				break
			var turns: Array[float] = []
			var last := [view_yaw()]
			var inside := [0]
			var outs: Array[float] = []
			var pitches: Array[float] = []
			_on_frame = func() -> void:
				var y: float = view_yaw()
				turns.append(angle_difference(last[0], y))
				last[0] = y
				_arm_note(outs)
				outs.append(rig._out)
				q.transform = Transform3D(Basis.IDENTITY, rig.camera.global_position)
				var got: Array[Dictionary] = space.intersect_shape(q, 1)
				if not got.is_empty():
					inside[0] += 1
					var w: Object = got[0].get("collider")
					print("    in %s at %.2v, arm %.2f, yaw %.2f, rig at %.2v, she at %.2v" % [(w as Node).get_path() if w is Node else NodePath(), rig.camera.global_position, rig._out, rig.yaw, rig.global_position, ember.global_position])
				pitches.append(maxf(rig.pitch + rig._lift, -1.35))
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
			var plo := INF
			var phi := -INF
			var pstep := 0.0
			for i in range(1, pitches.size()):
				plo = minf(plo, pitches[i])
				phi = maxf(phi, pitches[i])
				pstep = maxf(pstep, absf(pitches[i] - pitches[i - 1]))
			print("    looking down %.2f..%.2f, at most %.3f rad in a frame" % [plo, phi, pstep])
			check("%s, %.0f px a frame: it does not tip up and down by itself while turned" % [s[0], speed], phi - plo < 0.02, "%.2f..%.2f" % [plo, phi])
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
			# going out it must gather speed, not leap: the change from one frame's step to the next stays small
			var jerk := 0.0
			for i in range(2, outs.size()):
				var a1: float = outs[i] - outs[i - 1]
				var a0: float = outs[i - 1] - outs[i - 2]
				if a1 >= 0.0 and a0 >= 0.0:
					jerk = maxf(jerk, a1 - a0)          # (stopping short against something is no leap)
			check("%s, %.0f px a frame: the arm comes out again smoothly" % [s[0], speed], outj < 0.25 and jerk < 0.06, "%.2f m in one frame, speed changes by %.3f m a frame" % [outj, jerk])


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
	# a hand resting on the mouse: it twitches a pixel or two back and forth while the button is pressed
	rig.pretend_held = true
	for off: float in [0.06, 0.4]:
		await put(spot, 0.0, PI + off)
		rig.pitch = -0.6
		await drawn(10)
		Input.action_press("block")
		for i in 12:
			var e := InputEventMouseMotion.new()
			e.relative = Vector2(2.0 if i % 2 == 0 else -2.0, 1.0 if i % 2 == 0 else -1.0)
			e.screen_relative = e.relative
			Input.parse_input_event(e)
			await get_tree().process_frame
		await secs(0.5)
		var err: float = absf(angle_difference(view_yaw(), ember.rotation.y))
		Input.action_release("block")
		check("shield %.2f rad off with the mouse twitching: still behind her and level" % off, err < 0.02 and absf(rig.pitch + 0.22) < 0.03, "yaw off %.3f, pitch %.2f" % [err, rig.pitch])
	rig.pretend_held = false


## What the camera costs a frame (its own _process, timed) in a dungeon room and in the village, turning and running about.
func cost() -> void:
	for place: Array in [["sanctum", Vector3(0, 0.1, -88)], ["village", Vector3(0, 0.1, 8)]]:
		if main.area_name != place[0]:
			await main.goto(place[0], true)
		await put(place[1], 0.0, PI)
		var own := 0
		Input.action_press("move_forward")
		for i in 400:
			if i % 100 == 50:
				Input.action_release("move_forward")
				Input.action_press("move_right")
			rig.yaw += 0.01
			var t0: int = Time.get_ticks_usec()
			rig._process(0.0)
			own += Time.get_ticks_usec() - t0
			await get_tree().process_frame
		Input.action_release("move_forward")
		Input.action_release("move_right")
		print("cost in %s: the camera %.3f ms a frame" % [place[0], own / 400.0 / 1000.0])


## Holds the keys that walk her that way (in the world), whichever way the camera looks.
func _steer(w: Vector3) -> void:
	var f: Vector3 = -FollowCamera.steering(rig.camera).z
	f.y = 0.0
	var r: Vector3 = FollowCamera.steering(rig.camera).x
	r.y = 0.0
	var x: float = w.dot(r.normalized())
	var y: float = -w.dot(f.normalized())
	for a: String in ["move_forward", "move_back", "move_left", "move_right"]:
		Input.action_release(a)
	if x > 0.0:
		Input.action_press("move_right", x)
	elif x < 0.0:
		Input.action_press("move_left", -x)
	if y > 0.0:
		Input.action_press("move_back", y)
	elif y < 0.0:
		Input.action_press("move_forward", -y)


func water() -> void:
	var c: Vector2 = Village.POND
	var wy: float = VillageBuild.WATER_Y
	var pics: bool = OS.get_cmdline_user_args().has("pics")
	var tag: String = "after" if OS.get_cmdline_user_args().has("after") else "before"
	# up onto the lowest jetty post, and out up the pond's bank
	for run: Array in [["post", Vector3(c.x + 0.8, wy - 1.2, c.y + 3.2), Vector3(c.x + 0.8, 0, c.y + 5.0), 0.5], ["bank", Vector3(c.x - 3.2, wy - 1.42, c.y), Vector3(c.x - 9.5, 0, c.y), 1.5]]:
		await put(run[1], 0.0, 0.0)
		var to: Vector3 = run[2]
		var d0: Vector3 = to - ember.global_position
		rig.yaw = atan2(-d0.x, -d0.z) + float(run[3])         # from the side, as somebody would see it
		rig.settle()
		rig.yaw = atan2(-d0.x, -d0.z) + float(run[3])
		await frames(30)
		# (a lambda keeps its own copy of a number: what it changes lives in a dictionary)
		var st := {"y": ember.get_global_transform_interpolated().origin.y, "cam": rig.camera.global_position.y, "px": on_screen(), "k": 0,
			"wy": 0.0, "wc": 0.0, "wp": 0.0, "wa": 0.0, "vy": 0.0}
		var rows: Array[String] = []
		var out_at := -1
		_on_frame = func() -> void:
			var y: float = ember.get_global_transform_interpolated().origin.y
			var cy: float = rig.camera.global_position.y
			var px: Vector2 = on_screen()
			var dy: float = y - float(st["y"])
			var acc: float = dy - float(st["vy"])
			rows.append("%3d  y %+.3f (%+.3f)  swim %s climb %.2f  tilt %.2f  wet %.2f  act %-6s cam y %+.3f (%+.3f)  on screen %.0v" % [st["k"], y - wy, dy, "Y" if ember.swimming else "n", ember._climb_t, ember._swim_tilt, ember.model.anim.swim_w, ember.model.anim.get("_act"), cy, cy - float(st["cam"]), px])
			if int(st["k"]) > 1:
				st["wa"] = maxf(float(st["wa"]), absf(acc))
			st["wy"] = maxf(float(st["wy"]), absf(dy))
			st["wc"] = maxf(float(st["wc"]), absf(cy - float(st["cam"])))
			st["wp"] = maxf(float(st["wp"]), (px - (st["px"] as Vector2)).length())
			st["y"] = y
			st["vy"] = dy
			st["cam"] = cy
			st["px"] = px
			st["k"] = int(st["k"]) + 1
		for i in 150:
			var d: Vector3 = to - ember.global_position
			rig.yaw = atan2(-d.x, -d.z) + float(run[3])
			_steer(Vector3(d.x, 0, d.z).normalized())
			await get_tree().physics_frame
			if out_at < 0 and not ember.swimming:
				out_at = i
			if pics and (ember._climb_t >= 0.0 or (out_at >= 0 and i < out_at + 24) or (i % 6 == 0 and ember.swimming and Vector2(d.x, d.z).length() < 3.0)):
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("res://screens/pt11_cam_water_%s_%s_%03d.png" % [run[0], tag, i])
			if out_at >= 0 and i > out_at + 40:
				break
		for a: String in ["move_forward", "move_back", "move_left", "move_right"]:
			Input.action_release(a)
		_on_frame = Callable()
		print("-- out of the water by the %s (%s)" % [run[0], "out" if not ember.swimming else "STILL IN"])
		for r: String in rows:
			if OS.get_cmdline_user_args().has("all"):
				print(r)
		print("   most in one frame: her height %.3f m, its change from the frame before %.3f m, the camera's height %.3f m, on screen %.1f px" % [st["wy"], st["wa"], st["wc"], st["wp"]])
		check("out by the %s" % run[0], not ember.swimming)
	# floating still, facing the post: Jump takes her out
	for start: float in [3.9, 3.6, 3.3]:
		await put(Vector3(c.x + 0.8, wy - 1.42, c.y + start), 0.0, PI)
		await frames(30)
		if ember.swimming:
			break
	Input.action_press("jump")
	await frames(4)
	Input.action_release("jump")
	await frames(70)
	check("floating by the post, facing it, Jump takes her up onto it", not ember.swimming and ember.global_position.y > wy + 0.2, "y %.2f, swimming %s" % [ember.global_position.y - wy, ember.swimming])
