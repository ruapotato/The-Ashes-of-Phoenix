class_name ShoreBoat
extends CharacterBody3D
## The Dabchick: a little clinker boat with one sail, for anybody to use. Step in; push the stick where you want to go;
## tap jump (or use) to step out, onto a jetty or a beach if there is one, else over the side. Leave her anywhere.
## Any jetty's whistle brings her back, and so does Ember's own, from anywhere at the water's edge.
##
## She is a mount as far as EmberPlayer is concerned (set_mount, eject). She never leaves the water: what the keel can
## not float over she slides along, and if she is ever wedged she puts herself back where she last had room.

const SPEED := 8.4
const RED_SPEED := 11.2                    # under the red sail
const TURN := 1.75
const DRAUGHT := 0.55
const LANES := 512                         # a layer only the boat feels: the piles under Slackwater
const SIT := 0.80                          # how far Ember's origin hangs under the thwart's top
const EYE := 7.4                           # the camera's distance (before the riding zoom)

signal boarded
signal left

var s: FarShore
var rider: EmberPlayer
var speed := 0.0
var heading := 0.0
var drive_override: Variant = null         # tests: a world direction instead of the stick
var wind := Vector2(0.55, 0.83)            # which way it blows, over the water
var calling := false
var _come_to := Vector2.INF
var _lie := 0.0                            # which way she will lie when she gets there
var _hull: Node3D
var _boom: Node3D
var _sail: MeshInstance3D
var _sail_mat: ShaderMaterial
var _tiller: Node3D
var _it: Interactable
var _wake: MeshInstance3D
var _trail: Array = []                     # [where, across, age, how fast she was going]
var _trail_t := 0.0
var _bow: CPUParticles3D
var _lamp: OmniLight3D
var _lamp_mat: ShaderMaterial
var _last_good: Array[Vector2] = []
var _good_t := 0.0
var _stuck := 0.0
var _heel := 0.0
var _pitch := 0.0
var _yaw_rate := 0.0
var _t := 0.0
var _in := 0.0                             # 0 .. 1, climbing in
var _from := Vector3.ZERO
var _out := -1.0
var _out_to := Vector3.ZERO
var _rig_yaw := INF
var _look_t := 0.0
var _rig_was: Array = []
var _call_t := 0.0
var _hud_said := false


func _init(shore: FarShore) -> void:
	s = shore
	name = "Boat"
	add_to_group("shore_boat")
	collision_layer = 2
	collision_mask = 1 | LANES
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	process_physics_priority = -1             # (she hears a whistle before Ember has finished blowing it)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.78
	cap.height = 4.0
	cs.shape = cap
	cs.rotation.x = PI * 0.5
	cs.position = Vector3(0, 0.55, 0.1)
	add_child(cs)
	_build()
	_it = Interactable.new("Step into the boat", 3.4, func() -> void: board(get_tree().get_first_node_in_group("player") as EmberPlayer))
	_it.position = Vector3(0, 0.9, 0)
	_it.set_meta("sunken", true)            # she can be climbed into from the water
	add_child(_it)
	var at: Vector2 = FarShore.boat_at if FarShore.boat_at != Vector2.INF else home()
	position = Vector3(at.x, s.tide, at.y)
	heading = 2.2
	rotation.y = heading


static func home() -> Vector2:
	return Vector2(39.6, -69.0)


func _build() -> void:
	_hull = Node3D.new()
	add_child(_hull)
	var teal: ShaderMaterial = ShoreKit.moving(Color(0.13, 0.46, 0.52), Color(0.94, 0.86, 0.66), true, 9.0)
	var wood: ShaderMaterial = ShoreKit.moving(Color(0.68, 0.48, 0.29))
	var pale: ShaderMaterial = ShoreKit.moving(Color(0.86, 0.72, 0.50))
	_put(_hull, ShoreKit.hull(2.35, 0.95, 0.76, 0.42, 0.62, 22, 6), teal, Vector3(0, 0.62, 0))
	_put(_hull, ShoreKit.sole(2.35, 0.95, 0.76, 0.43, 0.62), ShoreKit.moving(Color(0.52, 0.38, 0.25)), Vector3(0, 0.62, 0))
	for sg: float in [-1.0, 1.0]:
		var line: PackedVector3Array = ShoreKit.rail(2.35, 0.965, 0.42, sg, 0.62)
		_put(_hull, MeshKit.tube(line, ShoreKit.even(line.size(), 0.045), 6), wood, Vector3(0, 0.63, 0))
	# bottom boards, thwarts, stem and transom
	for k in 5:
		_put(_hull, MeshKit.round_box(Vector3(0.22, 0.05, 2.7), 0.02, 0.01, k), pale, Vector3(-0.48 + k * 0.24, 0.205, -0.1))
	_put(_hull, MeshKit.round_box(Vector3(1.52, 0.07, 0.42), 0.03, 0.01, 6), wood, Vector3(0, 0.55, -1.15))
	_put(_hull, MeshKit.round_box(Vector3(1.60, 0.07, 0.30), 0.03, 0.01, 7), wood, Vector3(0, 0.50, 0.55))
	_put(_hull, MeshKit.tube(PackedVector3Array([Vector3(0, -0.12, 1.7), Vector3(0, 0.30, 2.22), Vector3(0, 1.05, 2.42), Vector3(0, 1.20, 2.40)]), [0.05, 0.065, 0.06, 0.05], 7), wood)
	# a coil of rope and a bailer, because somebody lives with this boat
	for k2 in 3:
		_put(_hull, MeshKit.ring(0.19 - k2 * 0.03, 0.19 - k2 * 0.03, Vector2(0.028, 0.028), 16, 5), ShoreKit.moving(Color(0.80, 0.68, 0.46)), Vector3(0.30, 0.25 + k2 * 0.05, 1.05))
	_put(_hull, MeshKit.column([[0.0, 0.09, 0.09], [0.14, 0.12, 0.12], [0.13, 0.10, 0.10]], 12), ShoreKit.moving(Color(0.85, 0.40, 0.24)), Vector3(-0.34, 0.22, 0.95), Vector3(0, 0, 0.4))
	# mast, boom and sail
	var mast_z := 0.72
	_put(_hull, MeshKit.tube(PackedVector3Array([Vector3(0, 0.1, mast_z), Vector3(0, 2.4, mast_z), Vector3(0, 4.35, mast_z - 0.05)]), [0.065, 0.055, 0.03], 8), wood)
	_boom = Node3D.new()
	_boom.position = Vector3(0, 1.55, mast_z - 0.06)
	_hull.add_child(_boom)
	_put(_boom, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0.02), Vector3(0, 0.05, -1.95)]), [0.035, 0.028], 6), wood)
	_put(_boom, MeshKit.tube(PackedVector3Array([Vector3(0, 1.35, 0.42), Vector3(0, 2.62, -0.55), Vector3(0, 3.05, -1.0)]), [0.03, 0.03, 0.02], 6), wood)
	_sail_mat = ShoreKit.mat("sail").duplicate(true)
	_sail = MeshInstance3D.new()
	_boom.add_child(_sail)
	set_red(GameState.flag("sh_sail"))
	_put(_hull, MeshKit.tube(PackedVector3Array([Vector3(0, 4.2, mast_z), Vector3(0, 1.0, 2.36)]), [0.012, 0.012], 4), wood)
	# a pennant, to show the wind
	_tiller = Node3D.new()
	_tiller.position = Vector3(0, 0.74, -2.28)
	_hull.add_child(_tiller)
	_put(_tiller, MeshKit.tube(PackedVector3Array([Vector3(0, 0.05, 0), Vector3(0, 0.22, 0.45), Vector3(0, 0.30, 0.86)]), [0.035, 0.03, 0.035], 6), wood)
	_put(_tiller, MeshKit.round_box(Vector3(0.06, 1.15, 0.34), 0.02), wood, Vector3(0, -0.35, -0.16))
	_lamp_mat = Mats.toon(Color(1.0, 0.74, 0.34), {"emission": Color(0.7, 0.3, 0.05), "outline": 0.004})
	_put(_hull, ShoreKit.lantern_mesh(), _lamp_mat, Vector3(0, 1.40, 2.44))
	_put(_hull, ShoreKit.lantern_cage(), ShoreKit.moving(Color(0.2, 0.18, 0.2)), Vector3(0, 1.40, 2.44))
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.70, 0.36)
	_lamp.omni_range = 13.0
	_lamp.light_energy = 0.0
	_lamp.position = Vector3(0, 1.6, 2.5)
	_hull.add_child(_lamp)
	# the wake: two lines of foam that spread and fade behind her
	_wake = MeshInstance3D.new()
	_wake.mesh = ImmediateMesh.new()
	_wake.top_level = true
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wake.extra_cull_margin = 60.0
	var foam := StandardMaterial3D.new()
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.cull_mode = BaseMaterial3D.CULL_DISABLED
	foam.vertex_color_use_as_albedo = true
	foam.render_priority = 1
	_wake.material_override = foam
	add_child(_wake)
	_bow = FoeKit.motes(Color(0.95, 1.0, 1.0, 0.9), 46, 2.6, 0.13, 0.6)
	_bow.local_coords = true
	_bow.gravity = Vector3(0, -7.0, -3.0)
	_bow.spread = 62.0
	_bow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_bow.emission_box_extents = Vector3(0.45, 0.03, 0.3)
	_bow.position = Vector3(0, 0.12, 1.75)
	add_child(_bow)


func _put(p: Node3D, m: Mesh, mat: Material, at: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = at
	mi.rotation = rot
	p.add_child(mi)
	return mi


func set_red(v: bool) -> void:
	_sail.mesh = _cloth(1.0)
	_sail.material_override = ShoreKit.mat("sail_red") if v else ShoreKit.mat("sail")


## The sail: four corners, bellied to one side, in seamed panels.
func _cloth(belly: float) -> ArrayMesh:
	var key: String = "shore_sail_%d" % int(signf(belly))
	return WorldProps.mesh(key, func() -> Mesh:
		var n := 12
		var m := 9
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		var tack := Vector3(0, 0.10, -0.06)
		var clew := Vector3(0, 0.14, -1.90)
		var throat := Vector3(0, 1.36, 0.36)
		var peak := Vector3(0, 3.0, -0.97)
		for j in m + 1:
			var v: float = float(j) / m
			for i in n + 1:
				var u: float = float(i) / n
				var p: Vector3 = tack.lerp(clew, u).lerp(throat.lerp(peak, u), v)
				var out: float = sin(u * PI) * sin((0.12 + v * 0.80) * PI) * 0.42 * belly
				p.x += out + 0.012 * float(i % 3 == 0)
				p.z -= sin(v * PI) * u * 0.10
				verts.append(p)
				uvs.append(Vector2(u, v))
		for j2 in m:
			for i2 in n:
				var a: int = j2 * (n + 1) + i2
				idx.append_array(PackedInt32Array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]))
		return MeshKit.build(verts, uvs, idx)) as ArrayMesh


# ---------------------------------------------------------------- in and out

func board(p: EmberPlayer) -> void:
	if p == null or rider != null or p.is_mounted() or _out >= 0.0:
		return
	calling = false
	_come_to = Vector2.INF
	rider = p
	_in = 0.0
	_from = p.global_position
	p.set_mount(self)
	_rig_was.clear()
	var rig: FollowCamera = _rig()
	if rig != null:
		_rig_was = [rig.distance, rig.camera.fov]
	Sfx.play("step_wood", -6.0, 0.8)
	boarded.emit()
	if not GameState.flag("sh_sailed"):
		GameState.flags["sh_sailed"] = true
		GameState.toast("{move} where you want to go    {jump} to step out")


func _rig() -> FollowCamera:
	for n in get_tree().get_nodes_in_group("main"):
		if "rig" in n:
			return n.get("rig") as FollowCamera
	return null


func _seat() -> Transform3D:
	var x: Transform3D = _hull.global_transform
	return Transform3D(x.basis.orthonormalized(), x * Vector3(0.0, 0.585 - SIT, -1.12))


## Somewhere to stand: the nearest boards, beach or rock within a long step, or Vector3.INF (over the side, then).
func landing() -> Vector3:
	var space := get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_s := 1e9
	for r: float in [1.7, 2.3, 2.9, 3.5]:
		for k in 20:
			var a: float = TAU * k / 20.0
			var p: Vector3 = global_position + Vector3(sin(a), 0, cos(a)) * r
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, s.tide + 2.6, p.z), Vector3(p.x, s.tide - 0.7, p.z), 1, [get_rid()])
			var hit: Dictionary = space.intersect_ray(q)
			if hit.is_empty() or (hit["normal"] as Vector3).y < 0.75:
				continue
			var at: Vector3 = hit["position"]
			if at.y > s.tide + 1.9:
				continue
			var room := PhysicsShapeQueryParameters3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = 0.28
			cap.height = 1.6
			room.shape = cap
			room.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.95, 0))
			room.collision_mask = 5
			room.exclude = [get_rid(), rider.get_rid()] if rider != null else [get_rid()]
			if not space.intersect_shape(room, 1).is_empty():
				continue
			var score: float = r + (0.0 if at.y > s.tide + 0.3 else 2.0) + (0.0 if at.y > s.tide else 2.0)
			if score < best_s:
				best_s = score
				best = at
	return best


func leave() -> void:
	if rider == null or _in < 1.0 or _out >= 0.0:
		return
	var at: Vector3 = landing()
	if at == Vector3.INF:
		at = global_position + global_basis.x.normalized() * 1.7
		at.y = s.tide - 1.0
	_from = rider.global_position
	_out_to = at + Vector3(0, 0.05, 0)
	_out = 0.0


## Out at once (she has been knocked down, or the area is going away).
func eject() -> void:
	if rider == null:
		return
	var p: EmberPlayer = rider
	rider = null
	_out = -1.0
	_let_go(p)
	p.global_position = global_position + global_basis.x.normalized() * 1.7 - Vector3(0, 0.9, 0)


func _let_go(p: EmberPlayer) -> void:
	p.model.anim.ride_w = 0.0
	p.model.anim.ride_reins.clear()
	p.rotation = Vector3(0, heading, 0)
	p.set_mount(null)
	var rig: FollowCamera = _rig()
	if rig != null and not _rig_was.is_empty():
		rig.distance = _rig_was[0]
		rig.camera.fov = _rig_was[1]
	_rig_was.clear()
	_rig_yaw = INF
	FarShore.boat_at = Vector2(global_position.x, global_position.z)
	left.emit()


func _exit_tree() -> void:
	if rider != null and is_instance_valid(rider):
		var p: EmberPlayer = rider
		rider = null
		p.model.anim.ride_w = 0.0
		p.model.anim.ride_reins.clear()
		p.set_mount(null)
		for n in p.get_parent().get_children():
			if n is FollowCamera and not _rig_was.is_empty():
				(n as FollowCamera).distance = _rig_was[0]
				(n as FollowCamera).camera.fov = _rig_was[1]
	FarShore.boat_at = Vector2(position.x, position.z)


# ---------------------------------------------------------------- being called

## Comes to the water nearest this point.
func come(to: Vector3) -> void:
	if rider != null:
		return
	var at: Vector2 = _berth(Vector2(to.x, to.z))
	if at == Vector2.INF:
		return
	_come_to = at
	calling = true
	_call_t = 0.0
	var here := Vector2(global_position.x, global_position.z)
	if here.distance_to(at) > 26.0:
		# from a long way off she is simply already on her way: out in the open, a little beyond the berth
		var best := here
		var score := -1e9
		for k in 16:
			var a: float = TAU * k / 16.0
			var p: Vector2 = at + Vector2(sin(a), cos(a)) * 20.0
			if not _floats(p, a + PI) or p.length() > 122.0:
				continue
			var clear := 0.0
			for m in 8:
				clear += 1.0 if _floats(p.lerp(at, m / 8.0), a + PI) else -3.0
			clear += (p - at).normalized().dot((here - at).normalized())
			if clear > score:
				score = clear
				best = p
		global_position = Vector3(best.x, s.tide, best.y)
		heading = atan2(at.x - best.x, at.y - best.y)
		reset_physics_interpolation()


func _berth(near: Vector2) -> Vector2:
	var best := Vector2.INF
	var best_d := 1e9
	for r: float in [2.4, 3.2, 4.2, 5.5, 7.5, 10.0, 13.0]:
		for k in 24:
			var a: float = TAU * k / 24.0
			var p: Vector2 = near + Vector2(sin(a), cos(a)) * r
			if _floats(p, a + PI * 0.5) and p.distance_to(near) + absf(p.length() - 60.0) * 0.002 < best_d:
				best_d = p.distance_to(near)
				best = p
				_lie = a + PI * 0.5
		if best != Vector2.INF:
			return best
	return best


## Would she float here, lying this way, touching nothing?
func _floats(p: Vector2, yaw: float) -> bool:
	var f := Vector2(sin(yaw), cos(yaw))
	for o: float in [-2.0, 0.0, 2.0]:
		var q: Vector2 = p + f * o
		if L_h(q) > s.tide - DRAUGHT - 0.1:
			return false
	if not is_inside_tree():
		return true
	var sh := PhysicsShapeQueryParameters3D.new()
	var box := SphereShape3D.new()
	box.radius = 1.15
	sh.shape = box
	sh.collision_mask = 1 | LANES
	sh.exclude = [get_rid()]
	for o2: float in [-1.3, 0.0, 1.3]:
		sh.transform = Transform3D(Basis.IDENTITY, Vector3(p.x + f.x * o2, s.tide + 0.9, p.y + f.y * o2))
		if not get_world_3d().direct_space_state.intersect_shape(sh, 1).is_empty():
			return false
	return true


func L_h(q: Vector2) -> float:
	return s.height_at(q.x, q.y)


# ---------------------------------------------------------------- the frame

func _physics_process(delta: float) -> void:
	_t += delta
	if rider != null and not is_instance_valid(rider):
		rider = null
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	var dir := Vector3.ZERO
	if rider != null and _in >= 1.0 and _out < 0.0:
		# (put somewhere else by the game: respawned)
		if rider.global_position.distance_to(_seat().origin) > 6.0:
			var where: Vector3 = rider.global_position
			eject()
			ember.global_position = where
			return
		dir = _steer(delta)
	elif calling:
		dir = _homing(delta)
	elif rider == null and ember != null and not ember.is_mounted() and ember.input_ready() and Input.is_action_just_pressed("whistle"):
		_whistled(ember)
	_sail_on(dir, delta)
	_pose(delta)
	if rider != null:
		_carry(delta)
	_it.enabled = rider == null and _out < 0.0
	_it.prompt = "Climb into the boat" if ember != null and ember.swimming else "Step into the boat"


## Her own whistle works wherever there is water by.
func _whistled(ember: EmberPlayer) -> void:
	come(ember.global_position)
	if calling and not GameState.flag("earwig"):
		GameState.flags["earwig_whistled"] = true      # (somebody IS coming, so Flick need not ask who)


func _homing(delta: float) -> Vector3:
	_call_t += delta
	var to: Vector2 = _come_to - Vector2(global_position.x, global_position.z)
	if to.length() < 0.7 or _call_t > 14.0:
		if to.length() >= 0.7:
			global_position = Vector3(_come_to.x, s.tide, _come_to.y)
		calling = false
		speed = 0.0
		velocity = Vector3.ZERO
		create_tween().tween_property(self, "heading", heading + angle_difference(heading, _lie), 1.4).set_trans(Tween.TRANS_SINE)
		Sfx.play("splash", -16.0, 1.4)
		FarShore.boat_at = Vector2(global_position.x, global_position.z)
		return Vector3.ZERO
	return Vector3(to.x, 0, to.y).normalized() * clampf(to.length() / 6.0, 0.22, 1.0)


func _steer(_delta: float) -> Vector3:
	if drive_override is Vector3:
		return drive_override
	if not rider.input_ready():
		return Vector3.ZERO
	var near: Interactable = rider._nearest_interactable()
	if near != null and near.has_meta("ashore"):
		near = null
	GameState.set_prompt(near.prompt if near != null else ("Step out" if speed < 1.5 and landing() != Vector3.INF else ""))
	if Input.is_action_just_pressed("jump"):
		leave()
		return Vector3.ZERO
	if Input.is_action_just_pressed("interact"):
		if near != null:
			rider._ignore_input = 0.25
			near.action.call()
		elif speed < 1.5:
			leave()
		return Vector3.ZERO
	if Input.is_action_just_pressed("hint"):
		GameState.show_message(FarShore.hint())
	var iv: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or iv.length() < 0.05:
		return Vector3.ZERO
	var f: Vector3 = -FollowCamera.steering(cam).z
	f.y = 0.0
	var r: Vector3 = FollowCamera.steering(cam).x
	r.y = 0.0
	return (r.normalized() * iv.x - f.normalized() * iv.y).limit_length(1.0)


func _sail_on(dir: Vector3, delta: float) -> void:
	var was: float = heading
	var push: float = dir.length()
	var top: float = RED_SPEED if GameState.flag("sh_sail") else SPEED
	var f := Vector3(sin(heading), 0, cos(heading))
	# the wind: a little faster with it, a little slower into it, never enough to stop her
	top *= 1.0 + 0.16 * wind.dot(Vector2(f.x, f.z))
	var want := 0.0
	if push > 0.05:
		var diff: float = angle_difference(heading, atan2(dir.x, dir.z))
		var rate: float = TURN * lerpf(1.25, 0.85, clampf(speed / SPEED, 0.0, 1.0))
		heading += clampf(diff, -rate * delta, rate * delta)
		want = top * push * clampf(1.15 - absf(diff) / 2.0, 0.22, 1.0)
	speed = move_toward(speed, want, (4.8 if want > speed else (6.0 if push < 0.05 else 4.5)) * delta)
	f = Vector3(sin(heading), 0, cos(heading))
	var go: Vector3 = f * speed
	# far out, she is carried home like everything else
	var off := Vector3(global_position.x, 0, global_position.z)
	var away: Vector3 = off.normalized()
	go -= away * maxf(0.0, go.dot(away)) * smoothstep(114.0, 126.0, off.length()) * (0.0 if off.z < -100.0 and absf(off.x) < 20.0 else 1.0)
	go += s.current_at(global_position) * smoothstep(118.0, 128.0, off.length())
	# the keel: no going where there is not the depth for it; she slides along the shoal instead
	var here := Vector2(global_position.x, global_position.z)
	for o: float in [2.0, 0.0, -1.9]:
		var q: Vector2 = here + Vector2(f.x, f.z) * o
		var next: Vector2 = q + Vector2(go.x, go.z) * maxf(delta, 0.05)
		if L_h(next) > s.tide - DRAUGHT:
			var g := Vector2(L_h(q + Vector2(0.6, 0)) - L_h(q - Vector2(0.6, 0)), L_h(q + Vector2(0, 0.6)) - L_h(q - Vector2(0, 0.6)))
			if g.length() > 0.001:
				var up := Vector3(g.x, 0, g.y).normalized()
				go -= up * maxf(0.0, go.dot(up))
				if L_h(q) > s.tide - DRAUGHT + 0.05:
					go -= up * 1.2                         # already on it: she slips back off
	velocity = go
	velocity.y = clampf((s.wave(global_position.x, global_position.z) - global_position.y) / maxf(delta, 0.001), -3.0, 3.0)
	var before: Vector3 = global_position
	move_and_slide()
	global_position.y = move_toward(global_position.y, s.wave(global_position.x, global_position.z), 2.0 * delta)
	var real: float = Vector2(global_position.x - before.x, global_position.z - before.z).length() / maxf(delta, 0.001)
	if go.length() > 1.0 and real < speed * 0.7:
		if speed > 4.0 and get_slide_collision_count() > 0:
			Sfx.play("step_wood", -4.0, 0.5)
		speed = move_toward(speed, real, 26.0 * delta)
	_yaw_rate = lerpf(_yaw_rate, angle_difference(was, heading) / maxf(delta, 0.001), 1.0 - exp(-8.0 * delta))
	rotation = Vector3(0, heading, 0)
	# remember where there was room; go back there if she is wedged and being pushed
	_good_t -= delta
	if _good_t <= 0.0:
		_good_t = 0.7
		if _floats(here, heading):
			_last_good.append(here)
			if _last_good.size() > 8:
				_last_good.pop_front()
	_stuck = _stuck + delta if push > 0.4 and real < 0.35 else maxf(0.0, _stuck - delta * 2.0)
	if _stuck > 2.4 and not _last_good.is_empty():
		_stuck = 0.0
		var back: Vector2 = _last_good[maxi(0, _last_good.size() - 3)]
		_last_good.resize(maxi(1, _last_good.size() - 2))
		global_position = Vector3(back.x, global_position.y, back.y)
		reset_physics_interpolation()
		speed = 0.0
	# anything skating about on the water gets out of the way, or does not
	if speed > 4.5:
		for e in get_tree().get_nodes_in_group("enemy"):
			var k := e as FoeSkimmer
			if k != null and k.state != "flipped" and k.global_position.distance_to(global_position + f * 1.4) < 1.9:
				k.go("flipped")
				k._dir = (k.global_position - global_position).normalized()
				k._speed = speed
				k.take_hit(self, 1)
				Sfx.play("block", -4.0, 0.9)


func _pose(delta: float) -> void:
	var p: Vector3 = global_position
	var f := Vector3(sin(heading), 0, cos(heading))
	var r := Vector3(cos(heading), 0, -sin(heading))
	var bob_p: float = atan2(s.wave(p.x + f.x * 2.0, p.z + f.z * 2.0) - s.wave(p.x - f.x * 2.0, p.z - f.z * 2.0), 4.0)
	var bob_r: float = atan2(s.wave(p.x + r.x, p.z + r.z) - s.wave(p.x - r.x, p.z - r.z), 2.0)
	var go: float = speed / SPEED
	# the sail goes to the side the wind sends it, and draws when she is under way
	var local: float = angle_difference(heading, atan2(wind.x, wind.y))
	var side: float = 1.0 if sin(local) >= 0.0 else -1.0
	var out: float = lerpf(0.12, 1.05, clampf(0.5 + 0.5 * cos(local), 0.0, 1.0)) * side
	if go < 0.05 and rider == null:
		out = 0.15 * sin(_t * 0.6)
	_boom.rotation.y = lerp_angle(_boom.rotation.y, -out, 1.0 - exp(-3.0 * delta))
	_sail.scale.x = lerpf(_sail.scale.x, side * (0.35 + 0.75 * clampf(go, 0.0, 1.0)) + 0.05 * sin(_t * 7.0) * (1.0 - clampf(go, 0.0, 0.8)), 1.0 - exp(-5.0 * delta))
	if absf(_sail.scale.x) < 0.03:
		_sail.scale.x = 0.03 * side
	_heel = lerpf(_heel, clampf(_yaw_rate * 0.10 * go - side * go * 0.05, -0.24, 0.24), 1.0 - exp(-4.0 * delta))
	_pitch = lerpf(_pitch, -0.055 * go, 1.0 - exp(-3.0 * delta))
	_hull.rotation = Vector3(-bob_p + _pitch, 0, bob_r + _heel)
	_tiller.rotation.y = lerpf(_tiller.rotation.y, clampf(-_yaw_rate * 0.35, -0.5, 0.5), 1.0 - exp(-8.0 * delta))
	_foam(delta)
	_bow.emitting = speed > 3.5
	var night: bool = GameState.daylight() < 0.5
	_lamp.light_energy = move_toward(_lamp.light_energy, 2.0 if night else 0.0, delta * 2.0)
	_lamp_mat.set_shader_parameter("emission", Color(3.0, 1.3, 0.25) if night else Color(0.7, 0.3, 0.05))


const WAKE := 3.4

func _foam(delta: float) -> void:
	_trail_t -= delta
	for e: Array in _trail:
		e[2] = float(e[2]) + delta
	while not _trail.is_empty() and float(_trail[0][2]) > WAKE:
		_trail.pop_front()
	var f := Vector3(sin(heading), 0, cos(heading))
	if _trail_t <= 0.0 and (speed > 0.8 or not _trail.is_empty()):
		_trail_t = 0.10
		_trail.append([global_position - f * 1.7, Vector3(f.z, 0, -f.x), 0.0, clampf(speed / SPEED, 0.0, 1.2) if speed > 0.8 else 0.0])
	var im := _wake.mesh as ImmediateMesh
	im.clear_surfaces()
	if _trail.size() < 2:
		return
	var day: float = lerpf(0.45, 1.0, GameState.daylight())
	for side: float in [-1.0, 1.0, 0.0]:
		for edge: float in [-1.0, 1.0]:           # (each line is drawn from its middle out, and dies away at the edge)
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in _trail.size():
				var t: Array = _trail[i]
				var k: float = float(t[2]) / WAKE
				var c: Vector3 = t[0]
				var out: Vector3 = t[1]
				var wob: float = 0.5 + 0.5 * sin(c.x * 2.9 + c.z * 3.7)
				var mid: float = (0.55 + k * 2.6) * side
				var half: float = (0.16 + 0.42 * k) * (0.6 + 0.8 * wob) if side != 0.0 else 0.55 + 0.6 * k
				var a: float = (1.0 - k) * smoothstep(0.0, 0.10, k) * float(t[3]) * ((0.45 + 0.5 * wob) if side != 0.0 else 0.45 * (1.0 - k) * wob)
				for q: float in [0.0, 1.0]:
					var p: Vector3 = c + out * (mid + q * half * edge)
					p.y = s.wave(p.x, p.z) + 0.035
					im.surface_set_color(Color(0.95 * day, 0.99 * day, day, clampf(a, 0.0, 0.9) * (1.0 - q)))
					im.surface_add_vertex(p)
			im.surface_end()


## Ember in the stern with the tiller under her arm; and the camera, which hangs back, looks a little further ahead the
## faster she goes, and drifts round behind the boat when it is left alone.
func _carry(delta: float) -> void:
	var p: EmberPlayer = rider
	var a: EmberAnim = p.model.anim
	var seat: Transform3D = _seat()
	var air := false
	var vy := 0.0
	if _out >= 0.0:
		_out += delta / 0.5
		var u: float = clampf(_out, 0.0, 1.0)
		var at: Vector3 = _from.lerp(_out_to, smoothstep(0.0, 1.0, u)) + Vector3(0, sin(u * PI) * (0.7 + maxf(0.0, _out_to.y - _from.y) * 0.4), 0)
		a.ride_w = 1.0 - smoothstep(0.0, 0.4, u)
		var way: Vector3 = _out_to - _from
		p.global_transform = Transform3D(Basis(Vector3.UP, lerp_angle(heading, atan2(way.x, way.z), u)), at)
		p.model.animate(delta, 0.0, u < 0.95, lerpf(4.0, -4.0, u))
		if u >= 1.0:
			rider = null
			_out = -1.0
			var yaw: float = atan2(way.x, way.z)
			_let_go(p)
			p.global_position = _out_to
			p.rotation.y = yaw
			if _out_to.y > s.tide - 0.2:
				Sfx.play("step_wood", -8.0)
		return
	if _in < 1.0:
		_in = minf(1.0, _in + delta / 0.55)
		var e: float = smoothstep(0.0, 1.0, _in)
		seat.origin = _from.lerp(seat.origin, e) + Vector3(0, sin(_in * PI) * 0.6, 0)
		air = _in < 0.85
		vy = cos(_in * PI) * 4.0
		a.ride_w = smoothstep(0.5, 1.0, _in)
		if _in >= 1.0:
			Sfx.play("splash", -14.0, 1.2)
	else:
		a.ride_w = 1.0
	p.global_transform = seat
	a.ride_phase = _t * 0.8
	a.ride_speed = clampf(speed / SPEED, 0.0, 1.0) * 0.25
	a.ride_gallop = 0.0
	a.ride_lean = -_heel * 0.8
	a.ride_turn = clampf(_yaw_rate / 2.0, -1.0, 1.0)
	a.ride_snap = 0.0
	# her right hand has the tiller, her left the sheet
	a.ride_reins = [_hull.global_transform * Vector3(0.40, 0.86, -0.72), _tiller.global_transform * Vector3(0.0, 0.30, 0.82)]
	p.model.animate(delta, 0.0, air, vy)
	var rig: FollowCamera = _rig()
	if rig == null:
		return
	var go: float = clampf(speed / SPEED, 0.0, 1.2)
	rig.distance = lerpf(rig.distance, EYE + go * 0.8, 1.0 - exp(-2.0 * delta))
	rig.camera.fov = lerpf(rig.camera.fov, 58.0 + go * 5.0, 1.0 - exp(-2.0 * delta))
	if _rig_yaw != INF and absf(angle_difference(_rig_yaw, rig.yaw)) > 0.004:
		_look_t = 1.6                                     # she is looking round: leave her be
	_look_t = maxf(0.0, _look_t - delta)
	if _look_t <= 0.0 and speed > 1.5 and drive_override == null:
		var off: float = angle_difference(rig.yaw, heading + PI)
		# (not when she means to come about: then the view holds still and the boat turns in it)
		if absf(off) < 2.3:
			rig.yaw += off * (1.0 - exp(-0.75 * go * delta))
		rig.pitch = lerpf(rig.pitch, -0.26, 1.0 - exp(-0.8 * delta))
	_rig_yaw = rig.yaw
