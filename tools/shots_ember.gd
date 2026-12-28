extends Node
## Ember from five sides (front, three-quarter front, side, back, three-quarter back) in the middle of each thing she does:
## one sheet for each, a row for each moment. For looking hard at joints, shoulders above all. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --path . res://tools/shots_ember.tscn -- play [close] [bare] run sword1 shield ...
##   states: idle walk run sword1 sword2 sword3 shield shieldwalk stab jumpstrike jump fall glide ledge climb swim tread
##           ride hurt collapse push drink whistle use item bolt flare hop backflip
## Pictures go to screens/ember_<state>[_close].png.

const VIEWS: Array[float] = [0.0, 42.0, 90.0, 180.0, 222.0]
const DT := 1.0 / 60.0

var _vps: Array[SubViewport] = []
var _cams: Array[Camera3D] = []
var _stage: Node3D
var _holder: Node3D
var ember: EmberModel
var _size := Vector2i(320, 420)
var _close := false
var _bare := false


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args: Array = Array(OS.get_cmdline_user_args())
	args.erase("play")
	_close = args.has("close")
	_bare = args.has("bare")
	args.erase("close")
	args.erase("bare")
	if _close:
		_size = Vector2i(320, 330)
	_studio()
	for s: String in args:
		await _shoot(s)
	get_tree().quit()


func _studio() -> void:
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
	env.background_color = Color(0.40, 0.45, 0.52)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.72, 0.74)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-50, 200, 0)
	fill.light_energy = 0.55
	root.add_child(fill)
	_stage = Node3D.new()
	root.add_child(_stage)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.44, 0.46)
	ground.material_override = gm
	_stage.add_child(ground)
	ground.name = "ground"


## What one state is: [seconds to run before the first picture, the moments (seconds after that) to take pictures at].
func _plan(s: String) -> Array:
	match s:
		"run":
			return [1.0, [0.0, 0.07, 0.14, 0.21]]
		"walk":
			return [1.0, [0.0, 0.15, 0.30, 0.45]]
		"sword1":
			return [0.5, [0.08, 0.16, 0.24, 0.34]]
		"sword2":
			return [0.5 + 0.42, [0.08, 0.16, 0.24, 0.34]]
		"sword3":
			return [0.5 + 0.84, [0.08, 0.16, 0.24, 0.34]]
		"stab", "use", "bolt":
			return [0.5, [0.05, 0.12, 0.2, 0.3]]
		"jumpstrike":
			return [0.5, [0.1, 0.3, 0.5, 0.62]]
		"ledge":
			return [0.5, [0.05, 0.16, 0.5]]
		"climb":
			return [1.0, [0.08, 0.2, 0.32, 0.46]]
		"swim":
			return [1.2, [0.0, 0.3, 0.6, 0.9]]
		"hurt":
			return [0.5, [0.03, 0.1, 0.2, 0.4]]
		"collapse":
			return [0.5, [0.2, 0.5, 0.8, 1.0]]
		"hop", "backflip":
			return [0.5, [0.08, 0.2, 0.35, 0.5]]
		"item", "drink", "whistle", "flare":
			return [0.5, [0.2, 0.6, 1.0]]
	return [1.2, [0.0, 0.4]]


func _shoot(s: String) -> void:
	if _holder != null:
		_holder.queue_free()
	_holder = Node3D.new()
	_stage.add_child(_holder)
	ember = EmberModel.new()
	_holder.add_child(ember)
	ember.sword.visible = not _bare
	ember.shield.visible = not _bare
	ember.set_grip(not _bare, not _bare, not _bare)
	var high: bool = s in ["glide", "ledge", "climb", "jump", "fall", "swim", "tread"]
	_holder.position.y = 1.6 if high else 0.0
	for i in 40:
		ember.animate(DT, 0.0)
	var plan: Array = _plan(s)
	var t := 0.0
	var tiles: Array = []
	var moments: Array = plan[1]
	var last: float = float(plan[0]) + float(moments[moments.size() - 1])
	var k := 0
	while t <= last + DT:
		_drive(s, t)
		if k < moments.size() and t >= float(plan[0]) + float(moments[k]):
			k += 1
			var mid: Vector3 = ember.hips.global_position * 0.5 + ember.head.global_position * 0.5 if _close else ember.hips.global_position
			if _close:
				mid = ember.torso.global_position + Vector3(0, 0.33, 0)
			for i in VIEWS.size():
				var b: float = deg_to_rad(VIEWS[i])
				var far: float = 1.75 if _close else 4.4
				_cams[i].position = mid + Vector3(sin(b), 0.10, cos(b)) * far
				_cams[i].look_at(mid)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var row: Array = []
			for i in VIEWS.size():
				row.append(_vps[i].get_texture().get_image())
			tiles.append(row)
		t += DT
	var first: Image = tiles[0][0]
	var sheet := Image.create(_size.x * VIEWS.size(), _size.y * tiles.size(), false, first.get_format())
	for r in tiles.size():
		for i in VIEWS.size():
			sheet.blit_rect(tiles[r][i], Rect2i(Vector2i.ZERO, _size), Vector2i(i * _size.x, r * _size.y))
	var path: String = "res://screens/ember_%s%s%s.png" % [s, "_close" if _close else "", "_bare" if _bare else ""]
	sheet.save_png(path)
	print("saved ", path)


func _at(t: float, when: float) -> bool:
	return t >= when and t - DT < when


## Plays the part of ember_player.gd for one frame of a state.
func _drive(s: String, t: float) -> void:
	var a: EmberAnim = ember.anim
	match s:
		"idle":
			ember.animate(DT, 0.0)
		"run":
			ember.animate(DT, 5.5)
		"walk":
			ember.animate(DT, 2.0)
		"sword1", "sword2", "sword3":
			var p := -1.0
			if t >= 0.5 and t < 0.5 + 0.42 * 3.0:
				p = fmod(t - 0.5, 0.42) / 0.42
			ember.animate(DT, 0.0, false, 0.0, p)
		"shield":
			ember.animate(DT, 0.0, false, 0.0, -1.0, 0.0, 1.0)
		"shieldwalk":
			a.step_yaw = 1.57
			ember.animate(DT, 5.5 * 0.35, false, 0.0, -1.0, 0.0, 1.0)
		"stab":
			if _at(t, 0.5):
				ember.play("stab")
			ember.animate(DT, 0.0, false, 0.0, -1.0, 0.0, 1.0)
		"jumpstrike":
			if _at(t, 0.5):
				ember.play("jump_attack")
			if _at(t, 1.0):
				ember.play("jump_attack_land")
			ember.animate(DT, 0.0, t >= 0.5 and t < 1.0, 2.0 - (t - 0.5) * 12.0)
		"jump":
			ember.animate(DT, 3.0, true, 4.0)
		"fall":
			ember.animate(DT, 3.0, true, -6.0)
		"glide":
			ember.animate(DT, 5.5, true, -1.6, -1.0, 1.0)
		"ledge":
			if _at(t, 0.5):
				ember.play("ledge")
			ember.animate(DT, 0.0, true, 0.0)
		"climb":
			if _at(t, 0.3):
				ember.play("ledge")
			if _at(t, 1.0):
				ember.release()
			ember.animate(DT, 0.0, t < 1.48, 0.0)
		"swim", "tread":
			var tilt: float = 1.22 if s == "swim" else 0.10
			var lie := Basis(Vector3.RIGHT, tilt)
			var pivot := Vector3(0, 1.2, 0)
			ember.basis = lie
			ember.position = pivot - lie * pivot
			ember.set_swim(DT, true, 1.0 if s == "swim" else 0.0)
			ember.animate(DT, 0.0)
		"ride":
			a.ride_w = 1.0
			a.ride_speed = 1.0
			a.ride_phase = t * 9.0
			ember.animate(DT, 0.0)
		"hurt":
			if _at(t, 0.5):
				ember.play("hurt", Vector3(0, 0, 1))
			ember.animate(DT, 0.0)
		"collapse", "drink", "whistle", "use", "bolt", "flare":
			if _at(t, 0.5):
				ember.play(s)
			ember.animate(DT, 0.0)
		"push":
			a.push = 1.0
			ember.animate(DT, 1.2)
		"item":
			if _at(t, 0.5):
				ember.held_item = "phoenix_plume"
				ember.play("item")
			ember.animate(DT, 0.0)
		"hop":
			if _at(t, 0.5):
				ember.play("hop_left")
			ember.animate(DT, 4.0, t > 0.5 and t < 1.1, 4.6 - (t - 0.5) * 21.0, -1.0, 0.0, 1.0)
		"backflip":
			if _at(t, 0.5):
				ember.play("backflip")
			ember.animate(DT, 4.0, t > 0.5 and t < 1.1, 6.6 - (t - 0.5) * 21.0)
		_:
			ember.animate(DT, 0.0)
