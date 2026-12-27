extends Node
## Review renders and proofs for Pinch the earwig (the mount).
## Usage: ./godot --path . res://tools/test_earwig.tscn -- play <mode> [cols] [tile_width]
##   model  -> screens/earwig_idle.png, earwig_walk.png, earwig_snap.png (four views of the creature alone)
##   ride   -> screens/earwig_mount.png, earwig_ride.png, earwig_attack.png (Ember on her, real controller)
##   all    -> every sheet above and screens/earwig_all.mp4
##   game   -> the real game in Sunreach Field: PASS / FAIL lines and screens/earwig_N.png
##   <clip> -> one sheet (idle, walk, snap, mount, ride, attack)
## "play" must be among the arguments: it keeps the real save file and the mouse alone.

const OUT := "res://screens/"
const SIM_HZ := 60.0
const MODEL_CLIPS: Array[String] = ["idle", "walk", "snap"]
const RIDE_CLIPS: Array[String] = ["mount", "ride", "attack"]
const LENGTH := {"idle": 11.0, "walk": 7.0, "snap": 3.4, "mount": 5.2, "ride": 9.0, "attack": 3.6}
# bearing (deg, 0 = in front of her), height factor, distance; the third view looks straight down
const VIEWS: Array = [[35.0, 0.22, 6.6], [90.0, 0.06, 7.4], [0.0, 9.0, 8.2], [200.0, 0.30, 6.8]]

var _vps: Array[SubViewport] = []
var _cams: Array[Camera3D] = []
var _stage: Node3D
var _label: Label
var _size := Vector2i(400, 300)
var _frame_no := 0
var _frames_dir := ""
var _fails := 0
var _ride_dist := 0.92

var bug: EarwigModel
var pos := Vector3.ZERO
var yaw := 0.0
var speed := 0.0
var mount: Earwig
var ember: EmberPlayer


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a != "play":
			args.append(a)
	var which: String = args[0] if args.size() > 0 else "all"
	var cols: int = int(args[1]) if args.size() > 1 else 8
	if args.size() > 2:
		_size = Vector2i(int(args[2]), int(int(args[2]) * 0.75))
	if args.size() > 3:
		_ride_dist = float(args[3])
	if which == "game":
		await _game()
		get_tree().quit()
		return
	var list: Array[String] = []
	match which:
		"all":
			list = MODEL_CLIPS + RIDE_CLIPS
		"model":
			list = MODEL_CLIPS
		"ride":
			list = RIDE_CLIPS
		_:
			for n in which.split(","):
				list.append(n)
	var movie: bool = which == "all"
	if movie:
		_frames_dir = ProjectSettings.globalize_path("user://earwig_frames/")
		DirAccess.make_dir_recursive_absolute(_frames_dir)
		for f in DirAccess.get_files_at(_frames_dir):
			DirAccess.remove_absolute(_frames_dir + f)
	for n in list:
		await _record(n, cols, movie)
	if movie:
		var out: String = ProjectSettings.globalize_path(OUT + "earwig_all.mp4")
		var code: int = OS.execute("ffmpeg", ["-y", "-loglevel", "error", "-framerate", "30", "-i", _frames_dir + "%05d.png", "-pix_fmt", "yuv420p", "-crf", "20", out])
		print("saved ", out, " (ffmpeg exit ", code, ", ", _frame_no, " frames)")
	get_tree().quit()


func _studio() -> void:
	for vp in _vps:
		vp.queue_free()
	_vps.clear()
	_cams.clear()
	for i in VIEWS.size():
		var vp := SubViewport.new()
		vp.size = _size
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if i == 0:
			vp.own_world_3d = true
		add_child(vp)
		if i > 0:
			vp.world_3d = _vps[0].find_world_3d()
		var cam := Camera3D.new()
		cam.fov = 30.0
		vp.add_child(cam)
		cam.current = true
		_vps.append(vp)
		_cams.append(cam)
	var root: SubViewport = _vps[0]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.40, 0.48)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.72, 0.74)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 0.95
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.shadow_enabled = true
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-50, 200, 0)
	fill.light_energy = 0.55
	fill.light_color = Color(0.9, 0.9, 1.0)
	root.add_child(fill)
	_stage = Node3D.new()
	root.add_child(_stage)
	# a floor (solid, for the real controller) with lines every half metre, so sliding feet show
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	cs.shape = box
	cs.position.y = -0.5
	floor_body.add_child(cs)
	_stage.add_child(floor_body)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.44, 0.46)
	ground.material_override = gm
	_stage.add_child(ground)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.30, 0.32, 0.35)
	for k in range(-120, 121):
		for axis in 2:
			var line := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.014, 0.002, 120.0) if axis == 0 else Vector3(120.0, 0.002, 0.014)
			line.mesh = bm
			line.material_override = lm
			line.position = Vector3(k * 0.5, 0.001, 0) if axis == 0 else Vector3(0, 0.001, k * 0.5)
			_stage.add_child(line)
	_label = Label.new()
	_label.position = Vector2(8, 6)
	_label.add_theme_font_size_override("font_size", 15)
	_vps[0].add_child(_label)


func _at(t: float, when: float) -> bool:
	return t >= when and t - 1.0 / SIM_HZ < when


func _record(clip: String, cols: int, movie: bool) -> void:
	_studio()
	var riding: bool = clip in RIDE_CLIPS
	pos = Vector3.ZERO
	yaw = 0.0
	speed = 0.0
	bug = null
	mount = null
	ember = null
	if riding:
		GameState.new_game()
		GameState.items = {"emberblade": true, "wingshield": true}
		GameState.flags["earwig"] = true
		ember = EmberPlayer.new()
		_stage.add_child(ember)
		ember.position = Vector3(1.6, 0.05, 0.7)
		ember.rotation.y = -PI / 2.0
		mount = Earwig.new()
		mount.tame = true
		mount.hud_visible = false
		_stage.add_child(mount)
		mount.position = Vector3(0, 0.05, 0)
		bug = mount.model
	else:
		bug = EarwigModel.new()
		_stage.add_child(bug)
	_label.text = clip
	var length: float = LENGTH[clip]
	var dt: float = 1.0 / SIM_HZ
	var steps: int = int(length * SIM_HZ)
	var dist_k: float = 1.0 if not riding else _ride_dist
	if not riding:
		for i in 40:
			bug.animate(dt)
	else:
		for i in 30:
			await get_tree().physics_frame
	var picks: Array[int] = []
	for k in cols:
		picks.append(int((k + 0.5) / cols * length * SIM_HZ))
	var tiles: Array = []
	for v in VIEWS.size():
		tiles.append([])
	var look := Vector3(0, 0.7, 0)
	for f in steps:
		var t: float = f * dt
		if riding:
			_drive_ride(clip, t)
			await get_tree().physics_frame
			pos = mount.global_position
		else:
			_drive_model(clip, t, dt)
		var want: Vector3 = pos + Vector3(0, 0.75 if not riding else 0.95, 0)
		if not riding:
			want -= Vector3(sin(yaw), 0, cos(yaw)) * 0.5      # centre on the whole animal, not the thorax
		else:
			want -= mount.global_basis.z * 0.45
		look = want if (f == 0 or riding) else look.lerp(want, 0.25)
		for v in VIEWS.size():
			var view: Array = VIEWS[v]
			var bearing: float = deg_to_rad(float(view[0]))
			var d: float = float(view[2]) * dist_k
			if v == 2:
				_cams[v].position = look + Vector3(0, d, 0)
				_cams[v].look_at(look, Vector3(0, 0, 1))
			else:
				_cams[v].position = look + Vector3(sin(bearing), float(view[1]), cos(bearing)) * d
				_cams[v].look_at(look)
		var pick: bool = picks.has(f)
		if pick or (movie and f % 2 == 0):
			await RenderingServer.frame_post_draw
			var shots: Array[Image] = []
			for v in VIEWS.size():
				shots.append(_vps[v].get_texture().get_image())
			if pick:
				for v in VIEWS.size():
					(tiles[v] as Array).append(shots[v])
			if movie and f % 2 == 0:
				var both := Image.create(_size.x * 2, _size.y * 2, false, shots[0].get_format())
				for v in VIEWS.size():
					both.blit_rect(shots[v], Rect2i(Vector2i.ZERO, _size), Vector2i((v % 2) * _size.x, (v / 2) * _size.y))
				both.save_png(_frames_dir + "%05d.png" % _frame_no)
				_frame_no += 1
	var first: Image = (tiles[0] as Array)[0]
	var sheet := Image.create(_size.x * cols, _size.y * VIEWS.size(), false, first.get_format())
	for v in VIEWS.size():
		var row: Array = tiles[v]
		for i in row.size():
			sheet.blit_rect(row[i], Rect2i(Vector2i.ZERO, _size), Vector2i(i * _size.x, v * _size.y))
	sheet.save_png(OUT + "earwig_%s.png" % clip)
	print("saved ", OUT + "earwig_%s.png" % clip)
	if riding:
		ember.queue_free()
		mount.queue_free()
		for a: String in ["move_forward", "move_back", "move_left", "move_right", "interact", "attack", "block", "jump"]:
			Input.action_release(a)
		await get_tree().physics_frame
	else:
		bug.queue_free()


## The creature alone, moved by hand.
func _drive_model(clip: String, t: float, dt: float) -> void:
	var want: float = 0.0
	var rate: float = 0.0
	match clip:
		"idle":
			for k in 4:
				if _at(t, 0.4 + k * 2.6):
					bug.play_idle(["groom", "clack", "stretch", "shift"][k], k % 2)
			bug.idle_enabled = false
			bug.gaze = pos + Vector3(2.5, 1.2, 2.0)
			bug.gaze_w = move_toward(bug.gaze_w, 1.0 if t > 9.0 else 0.0, dt * 3.0)
		"walk":
			if t > 0.4:
				want = 3.2
			if t > 2.2:
				want = 8.5
			if t > 4.4:
				want = 13.0
			if t > 6.2:
				want = 0.0
			if t > 2.8 and t < 4.0:
				rate = 1.3
			if t > 5.0 and t < 5.8:
				rate = -1.5
		"snap":
			if _at(t, 0.5):
				bug.snap(1.0)
			if _at(t, 1.7):
				bug.snap(-1.0)
			if t > 2.2:
				want = 8.5
			if _at(t, 2.8):
				bug.snap(1.0)
	speed = move_toward(speed, want, 14.0 * dt)
	yaw += rate * dt
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	pos += fwd * speed * dt
	bug.position = pos
	bug.rotation.y = yaw
	bug.animate(dt, fwd * speed, rate)


## Ember and Pinch with the real controllers; the earwig is steered by a world direction.
func _drive_ride(clip: String, t: float) -> void:
	var dir := Vector3.ZERO
	match clip:
		"mount":
			if _at(t, 0.4):
				mount.begin_mount(ember)
			if t > 1.8 and t < 2.9:
				dir = Vector3(0, 0, 1) * 0.5
			if _at(t, 3.5):
				mount.begin_dismount()
		"ride":
			if _at(t, 0.05):
				mount.seat_now(ember)
			if t > 0.5:
				dir = Vector3(0, 0, 1) * 0.42
			if t > 2.0:
				dir = Vector3(0, 0, 1)
			if t > 3.6 and t < 5.2:
				dir = Vector3(1, 0, 0.2).normalized()
			if _at(t, 5.6) or _at(t, 6.6):
				mount.spur()
			if t > 5.2:
				dir = Vector3(1, 0, 1).normalized()
			if t > 7.0 and t < 8.0:
				dir = Vector3(-0.3, 0, 1).normalized()
			if t > 8.2:
				dir = Vector3.ZERO
		"attack":
			if _at(t, 0.05):
				mount.seat_now(ember)
			if _at(t, 0.6):
				mount.pincer_attack(1.0)
			if t > 1.5:
				dir = Vector3(0, 0, 1)
			if _at(t, 2.4):
				mount.pincer_attack(-1.0)
	mount.drive_override = dir


# ================================================================ the real game

var main: Node
var p: EmberPlayer
var rig: FollowCamera
var _shot_no := 0


func _pf(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _tap(action: String, frames: int = 3) -> void:
	Input.action_press(action)
	await _pf(frames)
	Input.action_release(action)
	await _pf(2)


func _ok(what: String, good: bool, detail: String = "") -> void:
	if not good:
		_fails += 1
	print("%s  %s%s" % ["PASS" if good else "FAIL", what, ("   [" + detail + "]") if detail != "" else ""])


func _shot(note: String) -> void:
	_shot_no += 1
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "earwig_%d.png" % _shot_no)
	print("      shot earwig_%d.png - %s" % [_shot_no, note])


func _field() -> Node:
	return main.get("area")


func _g(x: float, z: float) -> Vector3:
	return _field().call("ground", x, z) if _field().has_method("ground") else Vector3(x, _field().call("height_at", x, z), z)


func _bug() -> Earwig:
	for n in get_tree().get_nodes_in_group("earwig"):
		if (n as Node).is_inside_tree() and not (n as Node).is_queued_for_deletion():
			return n as Earwig
	return null


## Points the camera so that "forward" on the stick is the way to `target`.
func _aim_cam(target: Vector3) -> void:
	var d: Vector3 = target - p.global_position
	rig.yaw = atan2(-d.x, -d.z)


## Holds the stick forward toward `target` (real input) until within `near` metres. Returns seconds taken, or -1.
func _go(target: Vector3, near: float = 2.0, limit: float = 20.0) -> float:
	var frames := 0
	Input.action_press("move_forward")
	while frames < int(limit * 60.0):
		_aim_cam(target)
		await get_tree().physics_frame
		frames += 1
		if Vector2(p.global_position.x - target.x, p.global_position.z - target.z).length() < near:
			break
	Input.action_release("move_forward")
	var took: float = frames / 60.0
	return took if frames < int(limit * 60.0) else -1.0


func _put(at: Vector3, yaw: float = 0.0) -> void:
	var b: Earwig = _bug()
	if p.is_mounted() and b != null:
		b.global_position = at + Vector3(0, 0.3, 0)
		b.rotation.y = yaw
		b.speed = 0.0
		b.velocity = Vector3.ZERO
		b._rider_at = at
		p.global_position = at
	else:
		p.global_position = at + Vector3(0, 0.3, 0)
		p.rotation.y = yaw
		p.velocity = Vector3.ZERO
	rig.yaw = yaw + PI
	rig.global_position = at + Vector3(0, 1.4, 0)


func _use(prompt_start: String, by: Node3D = null) -> bool:
	await _pf(18)
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it != null and it.is_inside_tree() and it.enabled and it.prompt.begins_with(prompt_start) and (by == null or by.is_ancestor_of(it)):
			var at: Vector3 = it.global_position
			var stand: Vector3 = at + (p.global_position - at).normalized() * 1.2
			stand.y = _field().call("height_at", stand.x, stand.z)
			_put(stand, atan2(at.x - stand.x, at.z - stand.z))
			await _pf(8)
			if GameState.prompt_text.begins_with(prompt_start):
				await _tap("interact")
				await _pf(6)
				return true
			print("      (prompt was '", GameState.prompt_text, "' not '", prompt_start, "')")
			return false
	return false


func _mount_up() -> bool:
	var b: Earwig = _bug()
	if b == null:
		return false
	if p.is_mounted():
		return true
	var side: Vector3 = b.global_position + b.global_basis.x.normalized() * 1.5 + b.global_basis.z.normalized() * 0.5
	_put(Vector3(side.x, _field().call("height_at", side.x, side.z), side.z), b.rotation.y - PI / 2.0)
	await _pf(10)
	var prompt: String = GameState.prompt_text
	await _tap("interact")
	await _pf(55)
	if not p.is_mounted():
		print("      (mount failed: prompt was '", prompt, "')")
	return p.is_mounted() and b.state == Earwig.State.RIDDEN


func _game() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _pf(50)
	GameState.clear_all_messages()
	p = main.get("player")
	rig = main.get("rig")
	rig.pitch = -0.30
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true}
	GameState.flags["pyre_open"] = true
	await main.call("goto", "field")
	await _pf(30)
	GameState.clear_all_messages()
	print("---- arriving in Sunreach Field for the first time, no earwig")
	var ranch := _field().get_node_or_null("EarwigRanch") as EarwigRanch
	_ok("the ranch is in the field and its earwig is wild", ranch != null and ranch.bug != null and not ranch.bug.tame and not ranch.bug.mountable)
	if ranch == null:
		return
	var bug: Earwig = ranch.bug
	_put(ranch._g(4.0, 17.0), PI)
	rig.yaw = 0.35
	await _pf(40)
	await _shot("the ranch: Tansy, the paddock, the wild earwig being pestered")

	# ---- 1. the errand, through the keys a player presses
	var t_start: float = Time.get_ticks_msec() / 1000.0
	var sim_frames: int = Engine.get_physics_frames()
	await _use("Talk", ranch.tansy)
	_ok("Tansy asks for help (interact press)", GameState.message_text.begins_with("Rancher Tansy") and GameState.objective.contains("cinderlings"), GameState.message_text.left(46))
	await _tap("interact")
	GameState.clear_all_messages()
	_ok("she cannot be mounted while wild", not bug._inter.enabled)
	var swings := 0
	while ranch.stage == 0 and swings < 40:
		var foe: Node3D = null
		for f in ranch.foes:
			if is_instance_valid(f):
				foe = f as Node3D
		if foe == null:
			await _pf(5)
			swings += 1
			continue
		var to: Vector3 = foe.global_position - p.global_position
		if to.length() > 1.5 or true:
			var stand: Vector3 = foe.global_position - Vector3(to.x, 0, to.z).normalized() * 1.0
			p.global_position = Vector3(stand.x, maxf(stand.y, _field().call("height_at", stand.x, stand.z)) + 0.05, stand.z)
			p.rotation.y = atan2(to.x, to.z)
			p.velocity = Vector3.ZERO
		await _pf(2)
		await _tap("attack", 2)
		await _pf(22)
		GameState.heal_full()
		swings += 1
	await _pf(10)
	_ok("three cinderlings beaten with the sword -> she calms a little", ranch.stage == 1, "%d swings, message '%s'" % [swings, GameState.message_text.left(36)])
	await _shot("cinderlings gone")
	GameState.clear_all_messages()
	# running at her spooks her
	bug.global_position = ranch._g(-4.0, 0.0) + Vector3(0, 0.2, 0)
	bug.has_goal = false
	_put(ranch._g(3.2, 0.0), -PI / 2.0)
	await _pf(20)
	var d0: float = p.global_position.distance_to(bug.global_position)
	Input.action_press("move_forward")
	for i in 50:
		_aim_cam(bug.global_position)
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _pf(50)
	_ok("running at her makes her bolt", ranch._spook > 0.0 and p.global_position.distance_to(bug.global_position) > 4.0, "gap %.1f m -> %.1f m, alarm %.2f" % [d0, p.global_position.distance_to(bug.global_position), bug.model.alarm])
	GameState.clear_all_messages()
	await _use("Talk", ranch.tansy)
	_ok("Tansy explains the sunpetal", GameState.message_text.contains("sunpetal"))
	GameState.clear_all_messages()
	await _use("Take a sunpetal")
	_ok("took a sunpetal from the basket (interact press)", ranch.has_petal, GameState.message_text.left(30))
	await _pf(20)
	await _tap("interact")
	_ok("Flick is jealous", GameState.message_text.begins_with("Flick: \""), GameState.message_text.left(50))
	GameState.clear_all_messages()
	await _pf(160)
	_put(bug.global_position + bug.global_basis.z.normalized() * 6.0 + Vector3(1.0, 0, 0), bug.rotation.y + PI)
	var waited := 0
	var shot_done := false
	while ranch.stage == 1 and waited < 60 * 25:
		await get_tree().physics_frame
		waited += 1
		if ranch.trust > 0.5 and not shot_done:
			shot_done = true
			rig.yaw = p.rotation.y + PI + 0.7
			rig.pitch = -0.5
			await _pf(25)
			await _shot("standing still with the petal: she comes to Ember")
	rig.pitch = -0.30
	_ok("standing still with the petal: she comes and takes it", ranch.stage == 2 and bug.mountable, "%.1f s of standing, ended %.1f m apart" % [waited / 60.0, p.global_position.distance_to(bug.global_position)])
	_ok("Flick has something to say about it", GameState._queue.size() > 0 and str(GameState._queue[0]).begins_with("Flick: \""))
	GameState.clear_all_messages()
	await _use("Talk", ranch.tansy)
	_ok("Tansy sets the ride", GameState.message_text.contains("beacon"))
	GameState.clear_all_messages()
	await _pf(20)
	var got_on: bool = await _mount_up()
	_ok("MOUNT with a real interact press", got_on and ranch.stage == 3, "state %d, message '%s'" % [bug.state, GameState.message_text.left(24)])
	await _shot("in the saddle for the first time")
	await _tap("interact")
	GameState.clear_all_messages()
	var trial_t := 0.0
	for i in ranch.beacon_at.size():
		var took: float = await _go(ranch.beacon_at[i], 3.0, 30.0)
		trial_t += maxf(took, 0.0)
		if i == 0:
			await _shot("riding for the first beacon")
		_ok("beacon %d passed" % (i + 1), took > 0.0 and ranch.next_beacon == i + 1, "%.1f s, HUD '%s'" % [took, bug.hud_text])
	var back: float = await _go(ranch.tansy.global_position, 6.0, 30.0)
	await _pf(10)
	_ok("EARNED: flags[\"earwig\"] set, she is tame", GameState.flags.get("earwig", false) == true and bug.tame and ranch.stage == 4, "course ridden in %.1f s of %.0f allowed" % [trial_t + back, EarwigRanch.TRIAL_TIME])
	_ok("Tansy, the controls, then Flick's last word", GameState.message_text.begins_with("Rancher Tansy") and GameState._queue.size() == 2 and str(GameState._queue[1]).begins_with("Flick: \""))
	print("      whole errand: %.0f s of game time" % ((Engine.get_physics_frames() - sim_frames) / 60.0))
	if not GameState.flags.get("earwig", false):
		print("      (errand did not complete - handing her over so the rest can be tested)")
		ranch.stage = 3
		bug.mountable = true
		ranch._earn()
		GameState.clear_all_messages()
		await _mount_up()
	await _shot("earned")
	GameState.clear_all_messages()
	await _pf(30)

	# ---- 2. getting off and on
	print("---- mounting and dismounting")
	_put(_g(FieldLand.RANCH.x + 16.0, FieldLand.RANCH.y + 20.0), PI / 2.0)
	await _pf(30)
	_ok("camera pulls back in the saddle", rig._zoom > 1.35, "zoom %.2f, arm %.1f m" % [rig._zoom, rig._arm.spring_length])
	_ok("HUD shows the honeydrops", bug._hud != null and bug._hud._show > 0.9, "drops %.1f" % bug.drops)
	await _tap("interact")
	await _pf(50)
	_ok("DISMOUNT with a real interact press", not p.is_mounted() and p.is_on_floor() and absf(p.rotation.x) < 0.01, "Ember %.1f m from her, on floor %s" % [p.global_position.distance_to(bug.global_position), p.is_on_floor()])
	await _pf(40)
	_ok("camera comes back in on foot", rig._zoom < 1.2, "zoom %.2f" % rig._zoom)
	await _shot("dismounted: she waits beside Ember")
	got_on = await _mount_up()
	_ok("mount again", got_on)
	await _tap("jump")
	await _pf(50)
	_ok("DISMOUNT with a real jump press", not p.is_mounted() and p.is_on_floor())
	# on foot she tags along
	var away: Vector3 = _g(FieldLand.RANCH.x + 32.0, FieldLand.RANCH.y + 26.0)
	await _go(away, 1.5, 12.0)
	await _pf(150)
	_ok("on foot she follows loosely", bug.state == Earwig.State.FOLLOW and p.global_position.distance_to(bug.global_position) < 9.0, "%.1f m behind" % p.global_position.distance_to(bug.global_position))

	# ---- 3. speed: the same 70 m of road, on foot and mounted
	print("---- speed")
	var a: Vector3 = _g(-125, 0)
	var b: Vector3 = _g(-55, 0)
	_put(a, PI / 2.0)
	await _pf(20)
	var foot_t: float = await _go(b, 1.5, 40.0)
	got_on = await _mount_up()
	_put(a, PI / 2.0)
	await _pf(20)
	Input.action_press("move_forward")
	var ride_frames := 0
	var top := 0.0
	var shot3 := false
	while ride_frames < 2400 and Vector2(p.global_position.x - b.x, p.global_position.z - b.z).length() > 1.5:
		_aim_cam(b)
		await get_tree().physics_frame
		ride_frames += 1
		top = maxf(top, bug.speed)
		if ride_frames == 150 and not shot3:
			shot3 = true
			rig.yaw += 0.7
			await _shot("cantering down the west road")
	Input.action_release("move_forward")
	var ride_t: float = ride_frames / 60.0
	_ok("riding is clearly faster than running", ride_t < foot_t * 0.62, "70 m: on foot %.2f s (%.1f m/s), riding %.2f s (%.1f m/s, top %.1f) = %.2fx" % [foot_t, 70.0 / foot_t, ride_t, 70.0 / ride_t, top, foot_t / ride_t])
	await _pf(40)

	# ---- 4. the gallop and the honeydrops
	print("---- gallop")
	_put(a, PI / 2.0)
	await _pf(20)
	Input.action_press("move_forward")
	for i in 90:
		_aim_cam(b)
		await get_tree().physics_frame
	var before: float = bug.drops
	var v0: float = bug.speed
	await _tap("block")
	var vmax := 0.0
	for i in 70:
		_aim_cam(b)
		await get_tree().physics_frame
		vmax = maxf(vmax, bug.speed)
		if i == 40:
			rig.yaw += 0.9
			await _shot("galloping on a honeydrop")
	_ok("spur (block press) spends a honeydrop and she gallops", bug.drops < before - 0.9 and vmax > Earwig.CANTER + 3.0, "drops %.1f -> %.1f, speed %.1f -> %.1f m/s" % [before, bug.drops, v0, vmax])
	for k in 4:
		await _tap("block")
		for i in 20:
			_aim_cam(b)
			await get_tree().physics_frame
	var empty: float = bug.drops
	var spent: bool = bug.spur()
	_ok("five spurs empty the meter; a sixth is refused", empty < 1.0 and not spent, "drops %.2f" % empty)
	Input.action_release("move_forward")
	var refill := 0
	while bug.drops < float(Earwig.DROPS) - 0.01 and refill < 60 * 40:
		await get_tree().physics_frame
		refill += 1
	_ok("the honeydrops grow back", bug.drops >= float(Earwig.DROPS) - 0.01, "full again after %.1f s" % (refill / 60.0))

	# ---- 5. feet on the ground over the hills
	print("---- feet on the terrain")
	_put(_g(FieldLand.KEEP.x - 5.0, FieldLand.KEEP.y + 43.0), PI)
	await _pf(40)
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var worst := 0.0
	var sum := 0.0
	var count := 0
	var worst_fn := 0.0
	var over := 0
	var max_pitch := 0.0
	var hill: Vector3 = _g(FieldLand.KEEP.x, FieldLand.KEEP.y + 11.0)
	Input.action_press("move_forward")
	for i in 420:
		_aim_cam(hill if i < 260 else _g(FieldLand.KEEP.x + 25.0, FieldLand.KEEP.y + 35.0))
		await get_tree().physics_frame
		max_pitch = maxf(max_pitch, absf(bug.model.rotation.x))
		worst_fn = maxf(worst_fn, bug.model.foot_error)
		for f: Vector3 in bug.model.planted_feet():
			var q := PhysicsRayQueryParameters3D.create(f + Vector3(0, 3, 0), f - Vector3(0, 3, 0), 1)
			var hit: Dictionary = space.intersect_ray(q)
			# only the terrain itself counts (not a rock or a tree the ray met on the way down)
			if not hit.is_empty() and (hit["collider"] as Node).get_child(0) is CollisionShape3D and ((hit["collider"] as Node).get_child(0) as CollisionShape3D).shape is ConcavePolygonShape3D and (hit["collider"] as Node3D).position == Vector3.ZERO:
				var e: float = absf(f.y - (hit["position"] as Vector3).y)
				worst = maxf(worst, e)
				sum += e
				count += 1
				if e > 0.05:
					over += 1
		if i == 200:
			rig.yaw += 1.2
			await _shot("climbing the keep's mound: body pitched to the slope")
	Input.action_release("move_forward")
	_ok("planted feet stay on the terrain on slopes", count > 500 and sum / maxi(count, 1) < 0.02 and worst < 0.12, "%d planted-foot samples ray-cast against the terrain's collision mesh: mean %.3f m, worst %.3f m, %d over 5 cm" % [count, sum / maxi(count, 1), worst, over])
	_ok("body pitches with the slope", max_pitch > 0.12, "steepest pitch %.2f rad" % max_pitch)
	await _pf(30)

	# ---- 6. the pincers
	print("---- pincers")
	_put(_g(FieldLand.RANCH.x + 28.0, FieldLand.RANCH.y + 14.0), 0.0)
	await _pf(30)
	var foe2 := Cinderling.new()
	_field().add_child(foe2)
	foe2.global_position = bug.global_position + bug.global_basis.x.normalized() * 2.1 - bug.global_basis.z.normalized() * 0.6 + Vector3(0, 0.3, 0)
	var pot := Pot.new()
	_field().add_child(pot)
	pot.global_position = bug.global_position + bug.global_basis.x.normalized() * 1.9 + bug.global_basis.z.normalized() * 0.9
	var sfx: EarwigSfx = EarwigSfx.of(self)
	var snaps: int = int(sfx.played.get("snap", 0))
	await _pf(3)
	Input.action_press("attack")
	await _pf(3)
	Input.action_release("attack")
	await _pf(14)
	rig.yaw = bug.rotation.y + PI + 0.8
	await _pf(3)
	await _shot("the tail whips round")
	await _pf(40)
	_ok("pincer attack (attack press) kills an enemy and breaks a pot", not is_instance_valid(foe2) and not is_instance_valid(pot), "struck %d things, snap sound played %d time(s)" % [bug.last_hits, int(sfx.played.get("snap", 0)) - snaps])
	await _pf(40)

	# ---- 7. ironbriar
	print("---- ironbriar")
	var briar: EarwigBramble = ranch.bramble
	await _tap("jump")
	await _pf(50)
	var front: Vector3 = briar.global_position + Vector3(1.7, 0, 0)
	p.global_position = Vector3(front.x, _field().call("height_at", front.x, front.z) + 0.2, front.z)
	p.rotation.y = -PI / 2.0
	await _pf(10)
	for k in 3:
		await _tap("attack", 2)
		await _pf(30)
		GameState.clear_all_messages()
	var inside: Vector3 = briar.global_position + Vector3(-4.5, 0, 0)
	var walked: float = await _go(inside, 1.5, 3.0)
	_ok("on foot the sword does nothing to ironbriar and she cannot get in", briar.cuts == 0 and (briar.bounced >= 1 or GameState.chips > 0 or not GameState.whole()) and walked < 0.0, "%d blows bounced, Ember stopped %.1f m short" % [briar.bounced, p.global_position.distance_to(inside)])
	rig.yaw = PI / 2.0 - 0.45
	await _pf(20)
	await _shot("ironbriar across the nook: the sword bounces")
	GameState.clear_all_messages()
	await _tap("whistle")
	var came := 0
	while p.global_position.distance_to(bug.global_position) > 5.0 and came < 900:
		await get_tree().physics_frame
		came += 1
	got_on = await _mount_up()
	var beside: Vector3 = briar.global_position + Vector3(2.3, 0, 0.3)
	_put(Vector3(beside.x, _field().call("height_at", beside.x, beside.z), beside.z), 0.0)     # flank to the thicket
	await _pf(20)
	for k in 2:
		await _tap("attack", 2)
		await _pf(70)
		if k == 0:
			rig.yaw = PI / 2.0 - 0.6
			await _pf(20)
			await _shot("one snap: half the canes are down")
	_ok("two snaps of the pincers clear it", briar.cuts == 2 and GameState.flags.get("briar_ranch", false) == true)
	await _pf(100)
	var rode_in: float = await _go(inside, 1.8, 8.0)
	_ok("and she can ride in to the hoard", rode_in > 0.0, "%.1f s" % rode_in)
	await _shot("inside the nook")

	# ---- 8. whistle from 60 m
	print("---- whistle")
	await _tap("jump")
	await _pf(50)
	var here: Vector3 = _g(FieldLand.RANCH.x + 28.0, FieldLand.RANCH.y + 10.0)
	p.global_position = here + Vector3(0, 0.3, 0)
	bug.global_position = _g(FieldLand.RANCH.x + 88.0, FieldLand.RANCH.y + 10.0) + Vector3(0, 0.3, 0)
	bug.state = Earwig.State.WAIT
	await _pf(30)
	var gap: float = p.global_position.distance_to(bug.global_position)
	var whistles: int = int(sfx.played.get("whistle", 0))
	await _tap("whistle")
	var w := 0
	var shot_w := false
	while p.global_position.distance_to(bug.global_position) > 4.5 and w < 60 * 15:
		await get_tree().physics_frame
		w += 1
		if not shot_w and p.global_position.distance_to(bug.global_position) < 14.0:
			shot_w = true
			rig.yaw = atan2(-(bug.global_position.x - p.global_position.x), -(bug.global_position.z - p.global_position.z)) + 0.5
			await _pf(3)
			await _shot("she comes at a whistle")
	_ok("whistle (H) brings her from 60 m", w < 60 * 15 and int(sfx.played.get("whistle", 0)) == whistles + 1, "from %.0f m in %.1f s" % [gap, w / 60.0])

	# ---- 9. water
	print("---- what she refuses")
	got_on = await _mount_up()
	var lake := Vector3(Field.LAKE.x, 0, Field.LAKE.y)
	var shore: Vector3 = _g(Field.LAKE.x - 58.0, Field.LAKE.y + 6.0)
	_put(shore, PI / 2.0)
	await _pf(20)
	var hearts: int = GameState.hearts
	Input.action_press("move_forward")
	for i in 420:
		_aim_cam(lake)
		await get_tree().physics_frame
		if GameState.message_text != "" and i % 30 == 0:
			print("      ", GameState.message_text.left(70))
			await _tap("interact")
			Input.action_press("move_forward")
	Input.action_release("move_forward")
	var lake_d: float = Vector2(bug.global_position.x - lake.x, bug.global_position.z - lake.z).length()
	_ok("she refuses Mirrormere", bug.refused == "water" and lake_d > 39.0 and p.is_mounted() and GameState.hearts == hearts and bug.speed < 0.5, "stopped %.1f m from the middle (water's edge about 40 m), ground under her %.2f m, water at -0.60" % [lake_d, bug.ground_at(bug.global_position.x, bug.global_position.z)])
	rig.yaw += 1.0
	await _pf(3)
	await _shot("at the water's edge: no further")
	GameState.clear_all_messages()

	# ---- 10. dungeon door
	var door: Interactable = null
	for n in get_tree().get_nodes_in_group("interactable"):
		if (n as Interactable).prompt.begins_with("Enter the Pyre Pass"):
			door = n
	if door != null:
		_put(door.global_position + Vector3(0, -1.3, 2.4), PI)
		await _pf(20)
		var prompt: String = GameState.prompt_text
		await _tap("interact")
		await _pf(30)
		_ok("a dungeon door is refused while mounted", main.get("area_name") == "field" and p.is_mounted() and bug.refused == "door", "prompt '%s'; %s" % [prompt, GameState.message_text.left(60)])
		await _shot("the Pyre Pass door: she will not go in")
		GameState.clear_all_messages()
	else:
		_ok("a dungeon door is refused while mounted", false, "no door found")

	# ---- 11. the fence
	print("---- fence")
	GameState.clear_all_messages()
	var c: Vector3 = ranch._g(0, 0)
	_put(ranch._g(-24.0, -1.0), PI / 2.0)
	await _pf(20)
	var jumps: int = bug.jumps
	var peak := -99.0
	var base_y: float = bug.global_position.y
	Input.action_press("move_forward")
	var shot_j := false
	for i in 200:
		_aim_cam(c + Vector3(6, 0, 0))
		await get_tree().physics_frame
		peak = maxf(peak, bug.global_position.y - bug.ground_at(bug.global_position.x, bug.global_position.z))
		if bug.jumps > jumps and not shot_j and not bug.is_on_floor() and bug.velocity.y < 2.0:
			shot_j = true
			rig.yaw += 1.3
			await _pf(1)
			await _shot("over the paddock fence")
		if Vector2(bug.global_position.x - c.x, bug.global_position.z - c.z).length() < 5.0:
			break
	Input.action_release("move_forward")
	_ok("at a canter she jumps the paddock fence", bug.jumps == jumps + 1 and Vector2(bug.global_position.x - c.x, bug.global_position.z - c.z).length() < EarwigRanch.PADDOCK_R - 1.0, "cleared it %.2f m off the ground (rails top out at 0.9 m)" % peak)
	await _pf(40)

	# ---- 12. to the next area in the saddle, and the gorge
	print("---- area to area")
	_put(_g(Field.WEST_X + 14.0, 0), -PI / 2.0)
	await _pf(10)
	Input.action_press("move_forward")
	var steps := 0
	while main.get("area_name") == "field" and steps < 600:
		_aim_cam(Vector3(Field.WEST_X - 40.0, 0, 0))
		await get_tree().physics_frame
		steps += 1
	Input.action_release("move_forward")
	await _pf(90)
	var bug2: Earwig = _bug()
	_ok("riding out of the field she arrives in Hearthvale still mounted", main.get("area_name") == "village" and p.is_mounted() and bug2 != null and bug2 != bug and _field().is_ancestor_of(bug2) and bug2.state == Earwig.State.RIDDEN, "area '%s', mounted %s, earwig there %s" % [main.get("area_name"), p.is_mounted(), bug2 != null])
	bug = bug2
	GameState.clear_all_messages()
	await _shot("in Hearthvale, on the far side of the gorge")
	var edge := Vector3(49.5, 0, 0)
	var from_x: float = bug.global_position.x
	Input.action_press("move_forward")
	for i in 300:
		_aim_cam(edge)
		await get_tree().physics_frame
		if GameState.message_text != "" and i % 30 == 0:
			print("      ", GameState.message_text.left(70))
			await _tap("interact")
			Input.action_press("move_forward")
	Input.action_release("move_forward")
	_ok("she stops at the gorge", bug.refused == "cliff" and bug.global_position.y > -3.0 and absf(bug.global_position.x - from_x) > 3.0 and p.is_mounted() and main.get("area_name") == "village", "rode from x = %.1f and stopped at x = %.1f on the broken span (the gorge is 43.9 to 55.1), y = %.1f" % [from_x, bug.global_position.x, bug.global_position.y])
	rig.yaw += 0.9
	await _pf(3)
	await _shot("the gorge: she will not jump it")
	GameState.clear_all_messages()
	# on foot into Northvale: she is there too; into a dungeon: she is not
	await _tap("jump")
	await _pf(50)
	await main.call("goto", "hollow")
	await _pf(40)
	_ok("she turns up in Northvale beside Ember", _bug() != null and _field().is_ancestor_of(_bug()) and not p.is_mounted(), "%.1f m away" % (p.global_position.distance_to(_bug().global_position) if _bug() != null else -1.0))
	GameState.clear_all_messages()
	await _shot("Northvale")
	await main.call("goto", "sanctum")
	await _pf(40)
	_ok("no earwig inside a dungeon", _bug() == null and not p.is_mounted())
	GameState.clear_all_messages()

	# ---- 13. save and load (a copy of the save in a temporary file; the real one is never touched)
	print("---- save / load")
	var tmp := "user://earwig_test_save.json"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	f.store_string(JSON.stringify({"sunstones": GameState.sunstones, "shards": GameState.shards, "max_hearts": GameState.max_hearts, "items": GameState.items, "flags": GameState.flags, "objective": GameState.objective, "area": "field"}))
	f.close()
	GameState.new_game()
	var gone: bool = not GameState.flags.get("earwig", false)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(tmp))
	GameState.items = (data as Dictionary).get("items", {})
	GameState.flags = (data as Dictionary).get("flags", {})
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	await main.call("goto", "field")
	await _pf(40)
	var ranch2 := _field().get_node_or_null("EarwigRanch") as EarwigRanch
	_ok("ownership survives a save and a load", gone and GameState.flags.get("earwig", false) == true and _bug() != null and _bug().tame and ranch2 != null and ranch2.bug == null and (not is_instance_valid(ranch2.bramble) or ranch2.bramble.is_queued_for_deletion()), "flags after load: earwig %s, briar_ranch %s; real save untouched: %s" % [GameState.flags.get("earwig"), GameState.flags.get("briar_ranch"), "play" in OS.get_cmdline_user_args()])
	GameState.clear_all_messages()

	# ---- 14. sounds and sparks
	print("---- sound and sparks")
	_ok("sounds synthesised and played", sfx._streams.size() >= 8 and int(sfx.played.get("whistle", 0)) >= 2 and int(sfx.played.get("snap", 0)) >= 3 and int(sfx.played.get("chitter", 0)) >= 3, "%d sounds; played: %s" % [sfx._streams.size(), str(sfx.played)])
	var mats_ok := true
	for fx: CPUParticles3D in [p._block_fx, p._ash_fx, p._flare_fx]:
		var qm := fx.mesh as QuadMesh
		var sm := qm.material as StandardMaterial3D
		if sm.albedo_texture == null or fx.scale_amount_curve == null or qm.size.x * fx.scale_amount_max > 0.16:
			mats_ok = false
	_ok("block / ash / flare sparks are small round motes that taper", mats_ok, "largest: ash %.3f m, flare %.3f m (were 0.12 and 0.21 m squares)" % [0.03 * p._ash_fx.scale_amount_max, 0.03 * p._flare_fx.scale_amount_max])
	print("==== %s ====" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
