extends Node
## Motion strips: Ember (and Flick) a frame at a time through one move, a column for each moment and a row for each
## side she is seen from. For judging a stroke, a kick or a flight as motion, not as one still. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --path . res://tools/shots_motion.tscn -- play swim tread jump drop sleep wake [tag=x]
## The water strips have the surface where it is in the game (EmberPlayer.FLOAT_DEPTH above her feet).
## Pictures go to screens/motion_<state>[_<tag>].png.

const DT := 1.0 / 60.0
var TILE := Vector2i(300, 300)

var _vp: SubViewport
var _cam: Camera3D
var _stage: Node3D
var _holder: Node3D
var _water: MeshInstance3D
var _ground: MeshInstance3D
var _ledge: MeshInstance3D
var ember: EmberModel
var _tag := ""


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args: Array = Array(OS.get_cmdline_user_args())
	args.erase("play")
	for a: String in args.duplicate():
		if a.begins_with("tag="):
			_tag = "_" + a.substr(4)
			args.erase(a)
	_studio()
	for s: String in args:
		await _shoot(s)
	get_tree().quit()


func _studio() -> void:
	_vp = SubViewport.new()
	_vp.size = TILE
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.fov = 34.0
	_vp.add_child(_cam)
	_cam.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.40, 0.45, 0.52)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.72, 0.74)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	_vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-50, 200, 0)
	fill.light_energy = 0.55
	_vp.add_child(fill)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_ground = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	_ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.44, 0.40)
	_ground.material_override = gm
	_stage.add_child(_ground)
	_water = MeshInstance3D.new()
	var wp := PlaneMesh.new()
	wp.size = Vector2(80, 80)
	_water.mesh = wp
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.20, 0.45, 0.60, 0.55)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	wm.roughness = 0.2
	_water.material_override = wm
	_water.position.y = EmberPlayer.FLOAT_DEPTH
	_stage.add_child(_water)
	_ledge = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(6.0, 3.0, 6.0)
	_ledge.mesh = bm
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.50, 0.46, 0.40)
	_ledge.material_override = lm
	_ledge.position = Vector3(0, -1.5, -3.0)
	_stage.add_child(_ledge)


## [views (degrees round her; 0 = in front), camera distance, height of the camera over its mark, moments (s)]
func _plan(s: String) -> Array:
	match s:
		"swim":
			var t: Array = []
			for k in 10:
				t.append(2.0 + k * 0.125)
			return [[Vector2(90.0, 0.25), Vector2(180.0, 1.4), Vector2(30.0, 0.5)], 3.2, 1.3, t]
		"swimclose":
			return [[Vector2(20.0, 0.3), Vector2(-40.0, 0.5)], 1.7, 0.5, [2.27, 2.38, 2.52, 2.9]]
		"tread":
			var t2: Array = []
			for k in 8:
				t2.append(2.0 + k * 0.1)
			return [[Vector2(90.0, 0.75), Vector2(160.0, 1.5)], 4.0, 0.6, t2]
		"jumpclose":
			var t6: Array = []
			for k in 10:
				t6.append(0.80 + k * 0.07)
			return [[Vector2(110.0, 0.3)], 1.6, 0.5, t6]
		"jump":
			var t3: Array = []
			for k in 14:
				t3.append(0.62 + k * 0.08)
			return [[90.0, 200.0], 4.2, 0.5, t3]
		"drop":
			var t4: Array = []
			for k in 11:
				t4.append(0.50 + k * 0.09)
			return [[90.0, 200.0], 4.0, 0.6, t4]
		"sleep":
			return [[Vector2(264.0, 0.75), Vector2(330.0, 0.9), Vector2(20.0, 0.9)], 2.6, 0.8, [1.0, 2.0, 2.6, 3.2]]
		"wake":
			var t5: Array = []
			for k in 12:
				t5.append(4.6 + k * 0.12)
			return [[300.0, 20.0], 3.4, 0.5, t5]
	return [[0.0], 3.0, 0.5, [1.0]]


func _shoot(s: String) -> void:
	if _holder != null:
		_holder.queue_free()
	_holder = Node3D.new()
	_stage.add_child(_holder)
	ember = EmberModel.new()
	_holder.add_child(ember)
	var bare: bool = s in ["sleep", "wake"]          # (she wakes with nothing: the sword and shield come later)
	ember.sword.visible = not bare
	ember.shield.visible = not bare
	ember.set_grip(not bare, not bare, not bare)
	_water.visible = s in ["swim", "swimclose", "tread"]
	_ground.visible = not _water.visible
	_ground.position.y = -3.0 if s == "drop" else 0.0
	_ledge.visible = s == "drop"
	if s == "drop":
		_holder.position.z = -1.5
	for i in 40:
		ember.animate(DT, 0.0)
	var plan: Array = _plan(s)
	var views: Array = plan[0]
	var moments: Array = plan[3]
	var frames: Array = []            # [the moment, Ember's transform, a look at point]
	var t := 0.0
	var k := 0
	var last: float = float(moments[moments.size() - 1])
	var grid: Array = []
	for v in views.size():
		grid.append([])
	while t <= last + DT:
		_drive(s, t)
		if s in ["jump", "jumpclose", "drop"] and ember.anim._fk_mode != 0:
			print("%s t=%.2f  Flick off her head by %.2f m (%s)" % [s, t, ember.anim._fk_off.length(), str(ember.anim._fk_off.snapped(Vector3.ONE * 0.01))])
		if k < moments.size() and t >= float(moments[k]):
			k += 1
			if s in ["swim", "swimclose", "tread"]:
				var face: Vector3 = ember.eyes[0].global_position
				var hands: Array = []
				for i in 2:
					hands.append("%.2f" % ((ember.elbows[i].global_transform * Vector3(0, -0.28, 0)).y - EmberPlayer.FLOAT_DEPTH))
				print("%s t=%.2f  eyes over water %.2f  crown %.2f  hands %s" % [s, t, face.y - EmberPlayer.FLOAT_DEPTH, (ember.head.global_transform * Vector3(0, 0.2, 0)).y - EmberPlayer.FLOAT_DEPTH, hands])
			var mark: Vector3 = _holder.global_position + Vector3(0, 1.2, 0)
			if s == "jumpclose":
				mark = ember.head.global_position + Vector3(0, 0.2, 0)
			if s in ["sleep", "wake"]:
				mark = _holder.global_position + Vector3(0, 0.25 if s == "sleep" else 0.75, 0)
			if s in ["swim", "swimclose", "tread"]:
				mark = _holder.global_position + Vector3(0, EmberPlayer.FLOAT_DEPTH - (0.55 if s == "tread" else 0.0), 0)
			for v in views.size():
				var view: Vector2 = views[v] if views[v] is Vector2 else Vector2(float(views[v]), float(plan[2]))
				var b: float = deg_to_rad(view.x) + _holder.rotation.y
				_cam.position = mark + Vector3(sin(b) * float(plan[1]), view.y, cos(b) * float(plan[1]))
				_cam.look_at(mark)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				(grid[v] as Array).append(_vp.get_texture().get_image())
		t += DT
	var first: Image = grid[0][0]
	var cols: int = (grid[0] as Array).size()
	var sheet := Image.create(TILE.x * cols, TILE.y * views.size(), false, first.get_format())
	for v in views.size():
		for c in cols:
			sheet.blit_rect(grid[v][c], Rect2i(Vector2i.ZERO, TILE), Vector2i(c * TILE.x, v * TILE.y))
	var path: String = "res://screens/motion_%s%s.png" % [s, _tag]
	sheet.save_png(path)
	print("saved ", path)
	frames.clear()


func _at(t: float, when: float) -> bool:
	return t >= when and t - DT < when


## Plays the part of ember_player.gd for one frame.
func _drive(s: String, t: float) -> void:
	match s:
		"swim", "swimclose", "tread":
			var tilt: float = 1.22 if s != "tread" else 0.10
			var lie := Basis(Vector3.RIGHT, tilt)
			var pivot := Vector3(0, 1.2, 0)
			ember.basis = lie
			ember.position = pivot - lie * pivot
			_holder.position.z += (0.0 if s == "tread" else EmberPlayer.SWIM_SPEED * DT)
			ember.set_swim(DT, true, 0.0 if s == "tread" else 1.0)
			ember.animate(DT, 0.0)
		"jump", "jumpclose":
			# a standing run, a jump at 0.5 s (EmberPlayer.JUMP, GRAVITY), and on after she lands
			var air: bool = t >= 0.5 and _holder.position.y + (EmberPlayer.JUMP - EmberPlayer.GRAVITY * (t - 0.5)) * DT > 0.0 and t < 1.5
			var vy := 0.0
			if air:
				vy = EmberPlayer.JUMP - EmberPlayer.GRAVITY * (t - 0.5)
				_holder.position.y = maxf(0.0, _holder.position.y + vy * DT)
			else:
				_holder.position.y = 0.0
			_holder.position.z += 3.0 * DT
			ember.animate(DT, 3.0, air, vy)
		"drop":
			# she runs off the edge of a block 3 m high
			_holder.position.z += 3.0 * DT
			var vy2 := 0.0
			var air2: bool = _holder.position.z > 0.0 and _holder.position.y > -3.0
			if _holder.position.z <= 0.0:
				_holder.position.y = 0.0
			if air2:
				var ft: float = _holder.position.z / 3.0
				vy2 = -EmberPlayer.GRAVITY * ft
				_holder.position.y = maxf(-3.0, -0.5 * EmberPlayer.GRAVITY * ft * ft)
			ember.animate(DT, 3.0, air2, vy2)
		"sleep", "wake":
			if _at(t, 0.05):
				ember.play("sleep")
			if _at(t, 2.2):
				ember.flick_pop()          # Flick's "Ember! Ember, wake up!"
			if s == "wake" and _at(t, 4.0):
				ember.play("wake")
			ember.animate(DT, 0.0)
		_:
			ember.animate(DT, 0.0)
