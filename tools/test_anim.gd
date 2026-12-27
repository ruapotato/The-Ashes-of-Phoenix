extends Node
## Renders every one of Ember's animations from a three-quarter FRONT view and from BEHIND.
## Usage: ./godot --path . res://tools/test_anim.tscn -- [all | name,name...] [cols] [frame_width] [t0] [t1]
##        ... -- measure   prints numbers: breathing rate, chest spring travel, run bob, sword edge alignment
##   -> screens/anim_<name>.png (contact sheet: front row over rear row) and, for "all", screens/anim_all.mp4
## The optional time window (t0, t1 in seconds) zooms the contact sheet in on part of a clip.

const OUT := "res://screens/"
const SIM_HZ := 60.0
const NAMES: Array[String] = ["idle", "fidgets", "fidgets_bare", "run", "jump", "sword", "sword_run", "shield", "bolt", "flare", "glide", "ash", "chest", "item_sword", "interact", "hurt", "tired",
	"jump_attack", "hops", "backflip", "sleep"]
const LENGTH := {"idle": 12.0, "fidgets": 15.0, "fidgets_bare": 9.5, "run": 4.2, "jump": 4.4, "sword": 2.6, "sword_run": 2.4, "shield": 3.2, "bolt": 2.4, "flare": 3.2,
	"glide": 4.0, "ash": 2.2, "chest": 4.6, "item_sword": 3.2, "interact": 7.0, "hurt": 3.6, "tired": 5.0,
	"jump_attack": 2.2, "hops": 2.4, "backflip": 2.6, "sleep": 5.6}

var _vps: Array[SubViewport] = []
var _cams: Array[Camera3D] = []
var _stage: Node3D
var _label: Label
var _size := Vector2i(320, 440)
var _frame_no := 0
var _frames_dir := ""

# the stand-in for the player controller
var ember: EmberModel
var pos := Vector3.ZERO
var yaw := 0.0
var speed := 0.0
var vy := 0.0
var airborne := false
var attack_t := -1.0
var charge := 0.0
var guard := 0.0
var glide := 0.0
var floor_y := 0.0
var chest: Chest


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # keeps captures fast when the window is hidden
	var args := OS.get_cmdline_user_args()
	var which: String = args[0] if args.size() > 0 else "all"
	var cols: int = int(args[1]) if args.size() > 1 else 8
	if args.size() > 2:
		_size = Vector2i(int(args[2]), int(int(args[2]) * 1.375))
	var t0: float = float(args[3]) if args.size() > 3 else 0.0
	var t1: float = float(args[4]) if args.size() > 4 else -1.0
	var list: Array[String] = []
	if which == "game":
		await _game()
		get_tree().quit()
		return
	if which == "probe":
		await _probe()
		get_tree().quit()
		return
	if which == "measure":
		await _measure()
		get_tree().quit()
		return
	if which == "all":
		list = NAMES
	else:
		for n in which.split(","):
			list.append(n)
	var movie: bool = which == "all"
	if movie:
		_frames_dir = ProjectSettings.globalize_path("user://anim_frames/")
		DirAccess.make_dir_recursive_absolute(_frames_dir)
		for f in DirAccess.get_files_at(_frames_dir):
			DirAccess.remove_absolute(_frames_dir + f)
	for n in list:
		await _record(n, cols, t0, t1, movie)
	if movie:
		var out: String = ProjectSettings.globalize_path(OUT + "anim_all.mp4")
		var code: int = OS.execute("ffmpeg", ["-y", "-loglevel", "error", "-framerate", "30", "-i", _frames_dir + "%05d.png", "-pix_fmt", "yuv420p", "-crf", "20", out])
		print("saved ", out, " (ffmpeg exit ", code, ", ", _frame_no, " frames)")
	get_tree().quit()


func _studio() -> void:
	for vp in _vps:
		vp.queue_free()
	_vps.clear()
	_cams.clear()
	for i in 2:
		var vp := SubViewport.new()
		vp.size = _size
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if i == 0:
			vp.own_world_3d = true
		add_child(vp)
		if i == 1:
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
	# a floor with lines every half metre, so sliding feet show
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.44, 0.46)
	ground.material_override = gm
	_stage.add_child(ground)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.30, 0.32, 0.35)
	for k in range(-40, 41):
		for axis in 2:
			var line := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.012, 0.002, 40.0) if axis == 0 else Vector3(40.0, 0.002, 0.012)
			line.mesh = bm
			line.material_override = lm
			line.position = Vector3(k * 0.5, 0.001, 0) if axis == 0 else Vector3(0, 0.001, k * 0.5)
			_stage.add_child(line)
	_label = Label.new()
	_label.position = Vector2(8, 6)
	_label.add_theme_font_size_override("font_size", 15)
	_vps[0].add_child(_label)


func _gear(sword: bool, shield: bool, wand: bool) -> void:
	ember.sword.visible = sword
	ember.shield.visible = shield
	ember.set_grip(shield, sword, wand)


func _at(t: float, when: float) -> bool:
	return t >= when and t - 1.0 / SIM_HZ < when


func _record(anim: String, cols: int, t0: float, t1: float, movie: bool) -> void:
	_studio()
	ember = EmberModel.new()
	_stage.add_child(ember)
	pos = Vector3.ZERO
	yaw = 0.0
	speed = 0.0
	vy = 0.0
	airborne = false
	attack_t = -1.0
	charge = 0.0
	guard = 0.0
	glide = 0.0
	floor_y = 0.0
	_landed = false
	chest = null
	_gear(true, true, true)
	_setup(anim)
	_label.text = anim
	var length: float = LENGTH[anim]
	_dist = 5.4 if anim in ["glide", "sword", "sword_run", "flare", "item_sword", "fidgets", "fidgets_bare", "jump", "jump_attack", "hops", "backflip"] else 4.5
	if t1 < 0.0 or t1 > length:
		t1 = length
	var dt: float = 1.0 / SIM_HZ
	var steps: int = int(length * SIM_HZ)
	# settle the springs before the clip starts
	for i in 30:
		ember.position = pos
		ember.animate(dt, 0.0)
	var picks: Array[int] = []
	for k in cols:
		picks.append(int(lerpf(t0, t1, (k + 0.5) / cols) * SIM_HZ))
	var tiles_front: Array[Image] = []
	var tiles_rear: Array[Image] = []
	var look := Vector3(0, 0.95, 0)
	for f in steps:
		var t: float = f * dt
		_drive(anim, t, dt)
		ember.position = pos
		ember.rotation.y = yaw
		var want: Vector3 = pos + Vector3(0, 0.95, 0)
		look = want if f == 0 else look.lerp(want, 0.2)
		# cameras stay at fixed bearings in the world: one ahead and to her left, one behind
		var bearing: float = deg_to_rad(105.0 if anim == "chest" else 32.0)
		_cams[0].position = look + Vector3(sin(bearing), 0.07, cos(bearing)) * _dist
		_cams[0].look_at(look)
		_cams[1].position = look + Vector3(sin(deg_to_rad(194.0)), 0.20, cos(deg_to_rad(194.0))) * _dist
		_cams[1].look_at(look)
		var pick: bool = picks.has(f)
		if pick or (movie and f % 2 == 0):
			await RenderingServer.frame_post_draw
			var a: Image = _vps[0].get_texture().get_image()
			var b: Image = _vps[1].get_texture().get_image()
			if pick:
				for n in picks.count(f):
					tiles_front.append(a)
					tiles_rear.append(b)
			if movie and f % 2 == 0:
				var both := Image.create(_size.x * 2, _size.y, false, a.get_format())
				both.blit_rect(a, Rect2i(Vector2i.ZERO, _size), Vector2i.ZERO)
				both.blit_rect(b, Rect2i(Vector2i.ZERO, _size), Vector2i(_size.x, 0))
				both.save_png(_frames_dir + "%05d.png" % _frame_no)
				_frame_no += 1
	var sheet := Image.create(_size.x * cols, _size.y * 2, false, tiles_front[0].get_format())
	for i in tiles_front.size():
		sheet.blit_rect(tiles_front[i], Rect2i(Vector2i.ZERO, _size), Vector2i(i * _size.x, 0))
		sheet.blit_rect(tiles_rear[i], Rect2i(Vector2i.ZERO, _size), Vector2i(i * _size.x, _size.y))
	sheet.save_png(OUT + "anim_%s.png" % anim)
	print("saved ", OUT + "anim_%s.png" % anim)
	ember.queue_free()


func _setup(anim: String) -> void:
	match anim:
		"fidgets_bare":
			_gear(false, false, false)
		"glide":
			floor_y = 2.6
			pos.y = 2.6
			var block := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(3.0, 2.6, 3.0)
			block.mesh = bm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.5, 0.47, 0.44)
			block.material_override = mat
			block.position = Vector3(0, 1.3, -0.9)
			_stage.add_child(block)
		"chest":
			chest = Chest.new("", "")
			chest.position = Vector3(0, 0, 0.98)
			chest.rotation.y = PI
			_stage.add_child(chest)
		"tired":
			ember.tired = true


## Plays the part of ember_player.gd: same speeds, gravity, swing length and wand timings.
func _drive(anim: String, t: float, dt: float) -> void:
	var want_speed: float = 0.0
	var jump := false
	var attack := false
	var hold_wand := false
	var hold_glide := false
	var block := false
	var side_speed := 0.0      # speed the controller reports that is not along her facing
	var air_was: bool = airborne
	match anim:
		"idle", "tired":
			pass
		"fidgets":
			for k in 4:
				if _at(t, 0.3 + k * 3.7):
					ember.play(["look", "flick", "stretch", "blade"][k])
		"fidgets_bare":
			if _at(t, 0.3):
				ember.play("hip")
			if _at(t, 5.0):
				ember.play("stretch")
		"run":
			want_speed = 5.5 if (t > 0.4 and t < 2.7) else 0.0
			if t > 1.3 and t < 2.1:
				yaw += 2.2 * dt
		"jump":
			jump = _at(t, 0.4) or _at(t, 2.4)
			want_speed = 5.5 if (t > 1.8 and t < 3.4) else 0.0
		"sword":
			attack = _at(t, 0.3) or _at(t, 0.3 + 0.47) or _at(t, 0.3 + 0.94)
		"sword_run":
			want_speed = 5.5 if t > 0.2 and t < 1.9 else 0.0
			attack = _at(t, 0.9)
		"shield":
			block = t > 0.3 and t < 2.4
			if _at(t, 1.0) or _at(t, 1.7):
				ember.play("block")
				pos -= Vector3(sin(yaw), 0, cos(yaw)) * 0.0
		"bolt":
			hold_wand = (t > 0.3 and t < 0.38) or (t > 1.2 and t < 1.30)
		"flare":
			hold_wand = t > 0.3 and t < 1.35
		"glide":
			want_speed = 5.5 if t > 0.2 and t < 3.3 else 0.0
			jump = _at(t, 0.5)
			hold_glide = t > 0.6 and t < 2.3
		"ash":
			if _at(t, 0.4):
				ember.play("ash_out")
			if _at(t, 1.0):
				ember.play("ash_in")
			ember.visible = not (t > 0.4 + 0.14 and t < 1.0)
			want_speed = 5.5 * 1.4 if (t > 0.4 and t < 1.0) else 0.0
		"chest":
			if _at(t, 0.4):
				ember.play("chest")
				create_tween().tween_property(chest.get("_lid"), "rotation:x", -1.9, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				ember.held_item = "phoenix_plume"
				ember.play("item")
			if _at(t, 3.6):
				ember.release()
		"item_sword":
			if _at(t, 0.3):
				ember.held_item = "emberblade"
				ember.play("item")
			if _at(t, 2.3):
				ember.release()
		"interact":
			if _at(t, 0.3):
				ember.play("use")
			if _at(t, 1.2):
				ember.play("read")
			if _at(t, 2.6):
				ember.release()
			if _at(t, 3.2):
				ember.play("talk")
			if _at(t, 4.4):
				ember.release()
			if _at(t, 5.0):
				ember.play("flicktalk")
			if _at(t, 6.2):
				ember.release()
		"hurt":
			for hit: Array in [[0.4, Vector3(0, 0, 1)], [2.0, Vector3(1, 0, 0.2)]]:
				if _at(t, hit[0]):
					var from: Vector3 = hit[1]
					ember.play("hurt", from.normalized())
					vy = 4.5
					airborne = true
					speed = -6.0 if absf(from.z) > 0.5 else 0.0
					_knock = Vector3(-from.x, 0, 0) * 6.0
		"jump_attack":    # a running jump; the sword goes up in the air and comes down as she lands
			want_speed = 5.5 if (t > 0.1 and airborne) or (t > 0.1 and t < 0.45) else 0.0
			jump = _at(t, 0.4)
			if _at(t, 0.5):
				ember.play("jump_attack")
			if _landed and t > 0.5:
				ember.play("jump_attack_land")
				speed = 0.0
		"hops":           # guard up; a hop to her left (slid along the ground), then one to her right
			block = t > 0.2 and t < 2.2
			for hop: Array in [[0.6, "hop_left", 1.0], [1.4, "hop_right", -1.0]]:
				if _at(t, hop[0]):
					ember.play(hop[1])
					if float(hop[2]) < 0.0:      # the second one with a real hop under it, as the player does it
						vy = 4.6
						airborne = true
				if t >= float(hop[0]) and t < float(hop[0]) + 0.44:
					pos += Vector3(cos(yaw), 0, -sin(yaw)) * float(hop[2]) * 7.0 * dt
					side_speed = 7.0
		"sleep":
			if _at(t, 0.0):
				ember.play("sleep")
			if _at(t, 2.4):
				ember.play("wake")
		"backflip":       # first on the ground (the move lifts her itself), then with a real jump under it
			if _at(t, 0.3) or _at(t, 1.5):
				ember.play("backflip")
			if _at(t, 1.5):
				vy = 5.4
				airborne = true
			if (t >= 0.38 and t < 0.80) or (t >= 1.5 and t < 2.0):
				pos -= Vector3(sin(yaw), 0, cos(yaw)) * 3.0 * dt
				side_speed = 3.0
	_knock = _knock.move_toward(Vector3.ZERO, 32.0 * dt) if not airborne else _knock
	pos += _knock * dt

	# movement, as the player does it
	var accel: float = 32.0 if not airborne else 32.0 * 0.35
	speed = move_toward(speed, want_speed, accel * dt)
	pos += Vector3(sin(yaw), 0, cos(yaw)) * speed * dt
	if jump and not airborne:
		vy = 7.2
		airborne = true
	if airborne:
		vy -= 21.0 * dt
		glide = 0.0
		if hold_glide and vy < 0.0:
			vy = maxf(vy, -1.6)
			glide = 1.0
		pos.y += vy * dt
		var ground: float = floor_y if (anim != "glide" or pos.z < 0.6) else 0.0
		if pos.y <= ground and vy < 0.0:
			pos.y = ground
			airborne = false
			vy = -0.5
	elif anim == "glide" and pos.z >= 0.6 and pos.y > 0.01:
		airborne = true
		vy = 0.0
	if not airborne:
		glide = 0.0
	# sword: 0.42 s a swing
	if attack and attack_t < 0.0:
		attack_t = 0.0
	var attack_p: float = -1.0
	if attack_t >= 0.0:
		attack_t += dt
		attack_p = attack_t / 0.42
		if attack_t >= 0.42:
			attack_t = -1.0
	# wand: tap = bolt, hold 0.45 s and release = flare
	if hold_wand:
		charge = maxf(charge, 0.001) + dt
	elif charge > 0.0:
		ember.play("flare" if charge >= 0.45 else "bolt")
		charge = 0.0
	ember.charge = charge
	guard = 1.0 if (block and not airborne and attack_t < 0.0) else 0.0
	_landed = air_was and not airborne
	ember.animate(dt, maxf(absf(speed), side_speed), airborne, vy, attack_p, glide, guard)


var _knock := Vector3.ZERO
var _landed := false       # she touched down on the last step
var _dist := 4.5


## Numbers instead of pictures: how far the planted feet wander and how fast joints move while idle.
func _probe() -> void:
	_studio()
	ember = EmberModel.new()
	_stage.add_child(ember)
	_gear(true, true, true)
	var dt: float = 1.0 / SIM_HZ
	for i in 120:
		ember.animate(dt, 0.0)
	var lo: Array[Vector3] = [Vector3.ONE * 9.0, Vector3.ONE * 9.0]
	var hi: Array[Vector3] = [Vector3.ONE * -9.0, Vector3.ONE * -9.0]
	var max_knee_step := 0.0
	var last_knee := [0.0, 0.0]
	var knee_range := [Vector2(9, -9), Vector2(9, -9)]
	for f in 1500:
		if f == 600:
			ember.play("stretch")
		ember.animate(dt, 0.0)
		for i in 2:
			var sole: Vector3 = (ember.knees[i].get_node("Ankle%d" % i) as Node3D).global_transform * Vector3(0, -0.071, 0)
			lo[i] = lo[i].min(sole)
			hi[i] = hi[i].max(sole)
			var k: float = ember.knees[i].rotation.x
			if f > 0:
				max_knee_step = maxf(max_knee_step, absf(k - float(last_knee[i])))
			last_knee[i] = k
			var kr: Vector2 = knee_range[i]
			knee_range[i] = Vector2(minf(kr.x, k), maxf(kr.y, k))
	for i in 2:
		print("foot ", i, " sole wander (m): ", hi[i] - lo[i], "  lowest y ", lo[i].y, "  knee range ", knee_range[i])
	print("largest knee change in one frame (rad): ", max_knee_step)


func _fresh() -> void:
	if ember:
		ember.queue_free()
	ember = EmberModel.new()
	_stage.add_child(ember)
	pos = Vector3.ZERO
	yaw = 0.0
	speed = 0.0
	vy = 0.0
	airborne = false
	attack_t = -1.0
	charge = 0.0
	guard = 0.0
	glide = 0.0
	floor_y = 0.0
	_knock = Vector3.ZERO
	_landed = false
	_gear(true, true, true)
	for i in 60:
		ember.position = pos
		ember.animate(1.0 / SIM_HZ, 0.0)


func _tick(anim: String, t: float) -> void:
	_drive(anim, t, 1.0 / SIM_HZ)
	ember.position = pos
	ember.rotation.y = yaw


## The chest spring bones' offset (left side), in world axes: x = sideways, y = up, z = forward for yaw 0.
func _bust() -> Vector3:
	var off: Vector3 = ember._m_torso.get_shader_parameter("jiggle_a")
	return ember.torso.global_basis * off


## Breaths per minute (from how fast the breathing phase turns) and the deepest rise of the ribcage, over `secs`.
func _breaths(secs: float, spd: float) -> Vector2:
	var dt: float = 1.0 / SIM_HZ
	var turned := 0.0
	var peak := 0.0
	var was: float = ember.anim._breath_ph
	for f in int(secs * SIM_HZ):
		ember.animate(dt, spd)
		turned += fposmod(ember.anim._breath_ph - was, TAU)
		was = ember.anim._breath_ph
		peak = maxf(peak, absf(ember.torso.position.y))
	return Vector2(turned / TAU * 60.0 / secs, peak)


## Numbers for the things that are hard to judge from stills. Usage: -- measure
func _measure() -> void:
	_studio()
	var dt: float = 1.0 / SIM_HZ
	# ---- breathing: breaths per minute and depth (1 = a resting breath), from the rise of the ribcage.
	# The clock is put five minutes in first, as it would be in play.
	_fresh()
	ember.anim.time = 300.0
	var rest: Vector2 = _breaths(30.0, 0.0)
	print("breathing at rest: ", snappedf(rest.x, 0.1), " breaths/min, ribcage rise ", snappedf(rest.y * 1000.0, 0.01), " mm")
	for f in int(10.0 * SIM_HZ):
		ember.animate(dt, 5.5)
	for win in 4:
		var w: Vector2 = _breaths(2.5, 0.0)
		print("breathing ", win * 2.5, "-", win * 2.5 + 2.5, " s after a 10 s run: ", snappedf(w.x, 0.1), " breaths/min, depth x", snappedf(w.y / rest.y, 0.01))
	# ---- chest spring bones: a run that stops dead, and a standing jump
	_fresh()
	var hmax := 0.0
	var vmax := 0.0
	for f in int(4.2 * SIM_HZ):
		_tick("run", f * dt)
		if f * dt > 2.7:
			var o: Vector3 = _bust()
			hmax = maxf(hmax, Vector2(o.x, o.z).length())
			if f * dt > 3.2:
				vmax = maxf(vmax, absf(o.y))
	print("chest springs, stopping from a run: forward/back+sideways peak ", snappedf(hmax * 1000.0, 0.01), " mm, vertical, from 0.5 s after the stop, ", snappedf(vmax * 1000.0, 0.01), " mm")
	_fresh()
	hmax = 0.0
	var lo := 0.0
	var hi := 0.0
	var late := 0.0
	var land_f := -1
	for f in int(2.4 * SIM_HZ):
		_tick("jump", f * dt)
		var o2: Vector3 = _bust()
		hmax = maxf(hmax, Vector2(o2.x, o2.z).length())
		lo = minf(lo, o2.y)
		hi = maxf(hi, o2.y)
		if f * dt > 0.6 and not airborne and land_f < 0:
			land_f = f
		if land_f >= 0 and f - land_f > int(0.35 * SIM_HZ) and f * dt < 1.75:
			late = maxf(late, absf(o2.y))
	print("chest springs, standing jump: vertical ", snappedf(lo * 1000.0, 0.01), " .. ", snappedf(hi * 1000.0, 0.01), " mm (travel ", snappedf((hi - lo) * 1000.0, 0.01),
		" mm), still moving 0.35 s after landing ", snappedf(late * 1000.0, 0.01), " mm, horizontal peak ", snappedf(hmax * 1000.0, 0.01), " mm")
	# ---- the run: how far head and hips rise and fall with each step
	_fresh()
	var head_r := Vector2(9, -9)
	var hips_r := Vector2(9, -9)
	var nod_r := Vector2(9, -9)
	var bust_r := Vector2(9, -9)
	for f in int(3.4 * SIM_HZ):
		speed = 5.5
		ember.animate(dt, 5.5)
		if f * dt > 1.5:
			var by: float = _bust().y
			bust_r = Vector2(minf(bust_r.x, by), maxf(bust_r.y, by))
			var hy: float = (ember.head.global_transform * Vector3(0, 0.12, 0)).y
			head_r = Vector2(minf(head_r.x, hy), maxf(head_r.y, hy))
			var py: float = ember.hips.global_position.y
			hips_r = Vector2(minf(hips_r.x, py), maxf(hips_r.y, py))
			var nx: float = ember.head.global_basis.get_euler().x
			nod_r = Vector2(minf(nod_r.x, nx), maxf(nod_r.y, nx))
	print("run: head rises and falls ", snappedf((head_r.y - head_r.x) * 100.0, 0.01), " cm a step, hips ", snappedf((hips_r.y - hips_r.x) * 100.0, 0.01),
		" cm, head nod ", snappedf(rad_to_deg(nod_r.y - nod_r.x), 0.1), " deg, steps/s ", snappedf(2.0 * EmberAnim._cadence(5.5), 0.01),
		", chest springs ", snappedf(bust_r.x * 1000.0, 0.1), " .. ", snappedf(bust_r.y * 1000.0, 0.1), " mm")
	# ---- the feet: how fast a foot slides while it is on the ground, and how far it dips into it
	for v: float in [1.0, 1.93, 3.5, 5.5]:
		_fresh()
		var was: Array[Vector3] = [Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE]
		var slid := 0.0
		var on := 0
		var deep := 0.0
		for f in int(3.0 * SIM_HZ):
			pos.z += v * dt
			ember.position = pos
			ember.animate(dt, v)
			for q in 4:
				var heel_toe := Vector3(0, -0.071, -0.05 if q % 2 == 0 else 0.105)
				var w: Vector3 = (ember.knees[q / 2].get_node("Ankle%d" % (q / 2)) as Node3D).global_transform * heel_toe
				if f * dt > 1.0:
					deep = minf(deep, w.y)
					if w.y < 0.012 and was[q].y < 0.012:
						slid += Vector2(w.x - was[q].x, w.z - was[q].z).length() / dt
						on += 1
				was[q] = w
		print("feet at ", v, " m/s: slide on the ground ", snappedf(slid / maxf(on, 1), 0.01), " m/s, deepest ", snappedf(deep * 1000.0, 0.1), " mm")
	# ---- the sword: is the edge leading? The blade's edges are the sword's own +-Y, its flats +-X.
	# 1.00 = the edge points straight along the tip's path, 0 = she is slapping with the flat.
	var highest := -9.0
	for clip: String in ["sword", "jump_attack"]:
		_fresh()
		var tip_was := Vector3.ZERO
		var arcs: Dictionary = {}
		for f in int(2.2 * SIM_HZ):
			var t: float = f * dt
			_tick(clip, t)
			var sx: Transform3D = ember.global_transform.affine_inverse() * ember.sword.global_transform
			var tip: Vector3 = sx * Vector3(0, 0, 0.80)
			var v: Vector3 = (tip - tip_was) / dt
			tip_was = tip
			var live: bool = false
			var arc: String = ""
			if clip == "sword":
				var p: float = attack_t / 0.42
				live = attack_t >= 0.0 and p >= 0.22 and p <= 0.70
				arc = "arc %d" % (ember.anim._atk_combo + 1)
				if attack_t >= 0.0:
					highest = maxf(highest, tip.y - (ember.global_transform.affine_inverse() * ember.head.global_transform * Vector3(0, 0.27, 0)).y)
			else:
				live = ember.anim._act == "jump_attack_land" and ember.anim._act_t > 0.02 and ember.anim._act_t <= 0.15
				arc = "jump strike"
			if not live or f == 0:
				continue
			if not arcs.has(arc):
				arcs[arc] = [1.0, 0.0, 0.0, 0.0, 0.0]
			var a: Array = arcs[arc]
			var e: float = absf(sx.basis.y.normalized().dot(v.normalized()))
			var fl: float = absf(sx.basis.x.normalized().dot(v.normalized()))
			a[0] = minf(a[0], e)
			a[1] += e * v.length()
			a[2] += v.length()
			a[3] = maxf(a[3], fl)
			a[4] = maxf(a[4], v.length())
		for arc: String in arcs:
			var a: Array = arcs[arc]
			print("sword ", arc, ": edge . tip direction  worst ", snappedf(a[0], 0.001), "  speed-weighted mean ", snappedf(a[1] / maxf(a[2], 0.001), 0.001),
				"   flat . tip direction worst ", snappedf(a[3], 0.001), "   tip speed peak ", snappedf(a[4], 0.1), " m/s")
	print("ordinary cuts: the point of the blade is at most ", snappedf(highest, 0.01), " m above her crown")
	print("measure finished")


func _pf(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _tap(action: String, frames: int) -> void:
	Input.action_press(action)
	await _pf(frames)
	Input.action_release(action)


## Runs the real game and player controller through every action, to prove the hooks in
## ember_player.gd work (and raise no script errors). Prints what the animation layer was doing.
func _game() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await _pf(50)
	GameState.clear_all_messages()
	var p: EmberPlayer = main.get("player")
	var a: EmberAnim = p.model.anim
	p.global_position = main.get("area").call("ground", 2.0, 6.0) + Vector3(0, 0.3, 0)
	await _pf(40)
	print("idle -> ik weight ", snappedf(a._ik_w, 0.01), " on floor ", p.is_on_floor())
	# a find: item + message in one go, as chests and the sword stone do
	GameState.give_item("test_find")
	GameState.show_message("You took the TEST FIND.")
	await _pf(30)
	print("item get -> action '", a._act, "' holding '", p.model.held_item, "' hold reached ", a._act_t >= 0.7)
	GameState.clear_all_messages()
	await _pf(50)
	print("message closed -> action '", a._act, "'")
	GameState.show_message("Flick: \"Cheep.\"")
	await _pf(20)
	print("Flick speaks -> action '", a._act, "'")
	GameState.clear_all_messages()
	await _pf(40)
	# three swings in a row
	GameState.give_item("emberblade")
	GameState.clear_all_messages()
	await _pf(90)
	var combos: Array = []
	for k in 3:
		await _tap("attack", 2)
		await _pf(3)
		combos.append(a._atk_combo)
		await _pf(24)
	print("three swings -> arcs ", combos, "  swing time ", EmberPlayer.ATTACK_TIME)
	await _pf(40)
	GameState.give_item("wingshield")
	GameState.give_item("wand")
	GameState.give_item("phoenix_plume")
	GameState.give_item("ashform")
	await _pf(5)
	print("items given silently -> action '", a._act, "' (no pose expected)")
	Input.action_press("block")
	await _pf(25)
	p.hurt(1, p.global_position + p.global_basis.z * 2.0)
	await _pf(3)
	print("blocked hit -> hearts ", GameState.hearts, " guard ", snappedf(a.guard_w, 0.01), " recoil ", snappedf(a._recoil.x, 0.01))
	Input.action_release("block")
	await _pf(40)
	p.hurt(1, p.global_position + p.global_basis.z * 2.0)
	await _pf(4)
	print("hurt from the front -> hearts ", GameState.hearts, " flinch z ", snappedf(a._flinch_z.x, 0.01), " (negative = thrown back)")
	await _pf(90)
	await _tap("flare", 4)
	await _pf(4)
	print("wand tap -> wand state ", a._wand, " (2 = bolt) in hand ", snappedf(a._wand_in, 0.01))
	await _pf(70)
	print("after bolt -> wand state ", a._wand, " in hand ", snappedf(a._wand_in, 0.01))
	Input.action_press("flare")
	await _pf(40)
	print("holding wand -> state ", a._wand, " (1 = charge) charge ", snappedf(p.model.charge, 0.01))
	Input.action_release("flare")
	await _pf(6)
	print("released -> state ", a._wand, " (3 = flare)")
	await _pf(180)
	await _tap("jump", 2)
	await _pf(10)
	print("jump -> air ", snappedf(a.air, 0.01), " vy ", snappedf(p.velocity.y, 0.1))
	Input.action_press("jump")
	await _pf(30)
	print("holding jump while falling -> glide ", snappedf(a._gl.x, 0.01))
	Input.action_release("jump")
	await _pf(60)
	print("landed -> on floor ", p.is_on_floor(), " air ", snappedf(a.air, 0.01))
	await _tap("ash", 2)
	await _pf(3)
	print("ash -> visible ", p.model.visible, " mode ", a._ash_mode, " ash left ", snappedf(float(p.get("_ash")), 0.01))
	await _pf(12)
	print("ash a moment later -> visible ", p.model.visible)
	await _pf(110)
	print("re-formed -> visible ", p.model.visible, " mode ", a._ash_mode, " scale ", snappedf(p.model.hips.scale.x, 0.01))
	await _pf(60)
	# a chest, opened through the real interact key
	var chest2 := Chest.new("test_trinket", "You found a TEST TRINKET.")
	main.get("area").add_child(chest2)
	chest2.global_position = p.global_position + p.global_basis.z * 1.0 - Vector3(0, 0.05, 0)
	await _pf(10)
	await _tap("interact", 2)
	await _pf(30)
	print("chest -> action '", a._act, "' queued '", a._queued, "' sword stowed ", snappedf(a._stow, 0.01))
	await _pf(80)
	print("chest later -> action '", a._act, "' holding '", p.model.held_item, "'")
	GameState.clear_all_messages()
	await _pf(60)
	print("closed -> action '", a._act, "' sword stowed ", snappedf(a._stow, 0.01))
	GameState.hearts = 1
	await _pf(60)
	print("one heart -> tired ", snappedf(a._tired, 0.01))
	print("game run finished")
