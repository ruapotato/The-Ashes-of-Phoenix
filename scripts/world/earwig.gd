class_name Earwig
extends CharacterBody3D
## Pinch, Ember's mount: a giant earwig. This is the creature in the world - how she moves, how Ember
## gets on and off and rides her, the honeydrop sprint, the fence jump, what she refuses, the pincer
## attack, coming when whistled for, and the little HUD. The body itself is scripts/gen/earwig_model.gd.
##
## Riding controls (all read here, from the ordinary input actions):
##   move      steer and go (camera-relative, like Ember on foot)
##   block     spur: spends a honeydrop for a burst of gallop
##   attack    the tail whips round and the pincers snap
##   interact  dismount (or use whatever is in reach from the saddle)
##   jump      dismount
##   whistle   (H / d-pad down, added here) on foot: call her

enum State { WILD, WAIT, FOLLOW, COME, MOUNTING, RIDDEN, DISMOUNTING }

const NAME := "Pinch"
const WALK := 4.2
const CANTER := 11.0                 # twice Ember's 5.5 m/s run
const GALLOP := 15.5
const ACCEL := 9.0
const BRAKE := 17.0
const DROPS := 5                     # honeydrops: one buys a burst of gallop
const SPUR_TIME := 2.6
const DROP_REFILL := 2.4             # seconds to grow one back
const JUMP_V := 7.6
const GRAVITY := 21.0
const SIT := 0.915                   # how far Ember's feet-origin hangs below the top of the saddle
const MOUNT_TIME := 0.62
const DISMOUNT_TIME := 0.55
const SNAP_REACH := 3.4
const SNAP_DAMAGE := 2
const REIN_GRIP := Vector3(0.082, 0.275, 0.335)   # where her fists hold the reins, in seat space
const DOOR_WORDS: Array[String] = ["Enter", "Descend", "Go down", "Go in", "Climb down"]

signal mounted
signal dismounted
signal pincers_hit(count: int)

static var _area_id := 0
static var _rode_out := false        # she was in the saddle when the last area went away

var model: EarwigModel
var state: int = State.WAIT
var tame := false                    # hers: comes when whistled for and follows her from area to area
var mountable := true
var rider: EmberPlayer
var speed := 0.0
var drops := float(DROPS)
var drive_override: Variant = null   # a Vector3: steer by a world direction instead of the pad (tests, cut-scenes)
var hud_visible := true
var hud_text := ""                   # a line under the honeydrops (the ride challenge uses it)
var refused := ""                    # why she last dug her feet in: "water", "cliff" or "door"
var jumps := 0                       # fences cleared
var last_hits := 0                   # things struck by the last snap
var goal := Vector3.ZERO             # where an unridden earwig is going
var goal_speed := 0.0
var goal_arrive := 1.5
var has_goal := false

var _area: Node
var _height: Callable
var _grid_size := 0.0
var _grid_res := 0
var _grid: Dictionary = {}
var _flat_y := 0.0
var _inter: Interactable
var _hud: DropsHud
var _sfx: EarwigSfx
var _spur_t := 0.0
var _refill_wait := 0.0
var _gallop_w := 0.0
var _atk_cd := 0.0
var _atk_side := 1.0
var _atk_t := -1.0
var _next_side := 1.0
var _balk_cd := 0.0
var _air_t := 0.0
var _last_pos := Vector3.ZERO
var _last_yaw := 0.0
var _mt := 0.0
var _from := Transform3D.IDENTITY
var _to := Vector3.ZERO
var _rider_at := Vector3.ZERO
var _come_t := 0.0
var _stuck := 0.0
var _yaw_rate := 0.0
var _sparks: CPUParticles3D
var _shove := Vector3.ZERO
var _was_floor := true
var _greet := 0.0
var _water_y := 0.0


# ---------------------------------------------------------------- set-up

## Adds the whistle to the input map (the map is built in code; this is the mount's own action).
static func setup_input() -> void:
	if InputMap.has_action("whistle"):
		return
	InputMap.add_action("whistle", 0.25)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_H
	InputMap.action_add_event("whistle", key)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_DOWN
	InputMap.action_add_event("whistle", pad)


## Called by Ember every physics frame: when she turns up in a new area, her earwig is there too.
static func watch(p: EmberPlayer) -> void:
	var main: Node = p.get_parent()
	if main == null:
		return
	var a: Variant = main.get("area")
	if typeof(a) != TYPE_OBJECT or not is_instance_valid(a):
		return
	if not (a is Node) or not (a as Node).is_inside_tree():
		return
	var id: int = (a as Node).get_instance_id()
	if id == _area_id:
		return
	_area_id = id
	on_area(p, a as Node)


static func on_area(p: EmberPlayer, area: Node) -> void:
	var rode: bool = _rode_out
	_rode_out = false
	if p.mount != null and not is_instance_valid(p.mount):
		p.set_mount(null)
	if not area.has_method("height_at") or not GameState.flags.get("earwig", false):
		return
	for n in p.get_tree().get_nodes_in_group("earwig"):
		if n is Earwig and (n as Earwig).tame and area.is_ancestor_of(n):
			return
	var e := Earwig.new()
	e.tame = true
	area.add_child(e)
	if rode:
		e.global_position = p.global_position
		e.rotation.y = p.rotation.y
		e.seat_now(p)
	else:
		var side: Vector3 = p.global_basis.x.normalized() * 2.4 - p.global_basis.z.normalized() * 2.2
		e.global_position = e._dry_spot(p.global_position + side, p.global_position)
		e.rotation.y = p.rotation.y
		e.state = State.FOLLOW


## Ember whistles. If she has an earwig in this area it comes running.
static func whistle(p: EmberPlayer) -> void:
	EarwigSfx.of(p).play("whistle", -3.0)
	p.model.play("whistle")
	var best: Earwig = null
	for n in p.get_tree().get_nodes_in_group("earwig"):
		var e := n as Earwig
		if e != null and e.tame and e.is_inside_tree():
			best = e
	if best != null:
		best.come(p)
	elif not GameState.flags.get("earwig", false) and not GameState.flags.get("earwig_whistled", false):
		GameState.flags["earwig_whistled"] = true
		GameState.show_message("Flick: \"Lovely tune. Nobody's coming. Who exactly were you expecting - a horse?\"")


func _init() -> void:
	add_to_group("earwig")
	collision_layer = 2                 # nothing bumps into her; she walks on the world
	collision_mask = 1
	floor_snap_length = 0.5
	floor_max_angle = deg_to_rad(56.0)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.1
	cs.shape = cap
	cs.position = Vector3(0, 0.55, 0.3)
	add_child(cs)
	model = EarwigModel.new()
	add_child(model)
	model.snapped.connect(_on_snap)
	model.footfall.connect(_on_footfall)
	_inter = Interactable.new("Ride " + NAME, 2.7, func() -> void:
		var p := get_tree().get_first_node_in_group("player") as EmberPlayer
		if p != null:
			begin_mount(p))
	_inter.position = Vector3(0, 0.9, 0.5)
	add_child(_inter)
	# a burst of amber sparks where the pincers meet
	_sparks = CPUParticles3D.new()
	_sparks.top_level = true
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.explosiveness = 1.0
	_sparks.amount = 22
	_sparks.lifetime = 0.32
	_sparks.spread = 180.0
	_sparks.initial_velocity_min = 1.5
	_sparks.initial_velocity_max = 4.5
	_sparks.gravity = Vector3(0, -8.0, 0)
	_sparks.scale_amount_min = 0.8
	_sparks.scale_amount_max = 2.0
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	_sparks.scale_amount_curve = shrink
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
	ramp.set_color(1, Color(1.0, 0.5, 0.08, 0.0))
	_sparks.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.vertex_color_use_as_albedo = true
	sm.albedo_color = Color(2.6, 1.8, 0.7)
	var dot_ramp := Gradient.new()
	dot_ramp.set_color(0, Color(1, 1, 1, 1))
	dot_ramp.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = dot_ramp
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 32
	dot.height = 32
	sm.albedo_texture = dot
	quad.material = sm
	_sparks.mesh = quad
	add_child(_sparks)


func _ready() -> void:
	setup_input()
	_sfx = EarwigSfx.of(self)
	_area = get_parent()
	while _area != null and not _area.has_method("height_at"):
		_area = _area.get_parent()         # she may live inside something the area owns (the ranch)
	if _area != null:
		_height = Callable(_area, "height_at")
		# the ground she stands on is the terrain MESH, a grid of triangles laid over height_at()
		var sz: Variant = _area.get("size")
		var rs: Variant = _area.get("res")
		if sz == null:
			var consts: Dictionary = (_area.get_script() as Script).get_script_constant_map()
			sz = consts.get("SIZE")
			rs = consts.get("RES")
		if sz != null and rs != null and float(sz) > 0.0 and int(rs) > 0:
			_grid_size = float(sz)
			_grid_res = int(rs)
	model.ground = ground_at
	_flat_y = global_position.y
	_last_pos = global_position
	_last_yaw = rotation.y
	if hud_visible:
		var layer := CanvasLayer.new()
		layer.layer = 2
		_hud = DropsHud.new()
		_hud.bug = self
		layer.add_child(_hud)
		add_child(layer)


# ---------------------------------------------------------------- the ground

func _vertex_h(i: int, j: int) -> float:
	var key: int = j * 100000 + i
	if _grid.has(key):
		return _grid[key]
	var h: float = _height.call((float(i) / _grid_res - 0.5) * _grid_size, (float(j) / _grid_res - 0.5) * _grid_size)
	if _grid.size() > 60000:
		_grid.clear()
	_grid[key] = h
	return h


## Height of the ground under (x, z): the terrain mesh where the area has one, else flat.
func ground_at(x: float, z: float) -> float:
	if not _height.is_valid():
		return _flat_y
	if _grid_res <= 0:
		return _height.call(x, z)
	var u: float = (x / _grid_size + 0.5) * _grid_res
	var v: float = (z / _grid_size + 0.5) * _grid_res
	var i: int = clampi(int(floor(u)), 0, _grid_res - 1)
	var j: int = clampi(int(floor(v)), 0, _grid_res - 1)
	u = clampf(u - i, 0.0, 1.0)
	v = clampf(v - j, 0.0, 1.0)
	# each cell is two triangles split along the diagonal from (i+1, j) to (i, j+1)
	if u + v <= 1.0:
		var h00: float = _vertex_h(i, j)
		return h00 + (_vertex_h(i + 1, j) - h00) * u + (_vertex_h(i, j + 1) - h00) * v
	var h11: float = _vertex_h(i + 1, j + 1)
	return h11 + (_vertex_h(i, j + 1) - h11) * (1.0 - u) + (_vertex_h(i + 1, j) - h11) * (1.0 - v)


## Is there water too deep for her at this point?
func _deep_water(p: Vector3) -> bool:
	if _area == null:
		return false
	var zones: Variant = _area.get("water_zones")
	if not (zones is Array):
		return false
	for wz: Array in zones:
		var c: Vector2 = wz[0]
		if Vector2(p.x - c.x, p.z - c.y).length() < float(wz[1]) and ground_at(p.x, p.z) < float(wz[2]) - 0.35:
			_water_y = float(wz[2])
			return true
	return false


## Why she will not go forward from here, or "" if the way is clear.
func blocked_ahead() -> String:
	if not _height.is_valid():
		return ""
	var f := Vector3(global_basis.z.x, 0.0, global_basis.z.z).normalized()
	var here: float = global_position.y if is_on_floor() else ground_at(global_position.x, global_position.z)
	var probes: Array[float] = [1.9, 3.0 + maxf(speed, 0.0) * 0.24]
	for k in probes.size():
		var p: Vector3 = global_position + f * probes[k]
		var drop: float = 2.2 if k == 0 else 4.6
		var why: String = ""
		if _deep_water(p):
			why = "water"
		elif ground_at(p.x, p.z) < here - drop:
			why = "cliff"
		if why != "":
			# unless something solid spans it: a bridge, a dock
			var floor_y: float = _water_y if why == "water" else here - drop
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, maxf(here, floor_y) + 1.2, p.z), Vector3(p.x, floor_y, p.z), 1)
			q.exclude = [get_rid()]
			if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				return why
	return ""


## A dry, level-ish place to stand near `want`, looking outward from `around` if `want` will not do.
func _dry_spot(want: Vector3, around: Vector3) -> Vector3:
	var best: Vector3 = want
	for k in 24:
		var p: Vector3 = want
		if k > 0:
			var a: float = k * 2.4
			p = around + Vector3(sin(a), 0.0, cos(a)) * (3.0 + k * 0.5)
		if _height.is_valid():
			p.y = ground_at(p.x, p.z)
		if not _deep_water(p) and absf(p.y - around.y) < 3.5:
			best = p
			break
	return best + Vector3(0, 0.15, 0)


# ---------------------------------------------------------------- getting on and off

func is_ridden() -> bool:
	return state == State.RIDDEN or state == State.MOUNTING or state == State.DISMOUNTING


## Where Ember's own origin goes when she is seated.
func _seat_target() -> Transform3D:
	var seat: Transform3D = model.seat_xform()
	var b: Basis = seat.basis.orthonormalized()
	return Transform3D(b, seat.origin - b.y * SIT)


## Ember vaults into the saddle.
func begin_mount(p: EmberPlayer) -> void:
	if is_ridden() or not mountable or p.is_mounted():
		return
	rider = p
	state = State.MOUNTING
	_mt = 0.0
	_from = p.global_transform
	p.set_mount(self)
	has_goal = false
	_sfx.play("chitter", -9.0, 1.1)


## Puts her in the saddle at once (arriving in a new area already riding; tests).
func seat_now(p: EmberPlayer) -> void:
	rider = p
	state = State.RIDDEN
	p.set_mount(self)
	p.model.anim.ride_w = 1.0
	_rider_at = p.global_position
	_rode_out = true


## She swings down on whichever side has room.
func begin_dismount() -> void:
	if state != State.RIDDEN or rider == null:
		return
	state = State.DISMOUNTING
	_mt = 0.0
	_from = rider.global_transform
	var best: Vector3 = global_position
	var best_score := -1e9
	for sx: float in [1.0, -1.0]:
		var p: Vector3 = global_position + global_basis.x.normalized() * sx * 1.45 + global_basis.z.normalized() * 0.45
		p.y = ground_at(p.x, p.z)
		var score: float = -absf(p.y - global_position.y) * 2.0 + (0.1 if sx > 0.0 else 0.0)
		if _deep_water(p):
			score -= 100.0
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), p + Vector3(0, 1.0, 0), 1)
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			score -= 50.0
		if score > best_score:
			best_score = score
			best = p
	_to = best
	_rode_out = false


## Throws her off at once (she has fallen in battle, or the world is being swapped).
func eject() -> void:
	if rider == null:
		return
	var p: EmberPlayer = rider
	rider = null
	state = State.WAIT
	_rode_out = false
	p.model.anim.ride_w = 0.0
	p.model.anim.ride_reins.clear()
	model.rein_hands.clear()
	p.set_mount(null)
	var at: Vector3 = global_position + global_basis.x.normalized() * 1.4
	at.y = ground_at(at.x, at.z) + 0.1
	p.global_position = at
	p.rotation = Vector3(0, rotation.y, 0)
	dismounted.emit()


# ---------------------------------------------------------------- what she can do

## Spends a honeydrop on a burst of gallop. False if there is none to spend.
func spur() -> bool:
	if state != State.RIDDEN:
		return false
	if drops < 1.0:
		_sfx.play("balk", -9.0, 1.2)
		model.startle()
		return false
	drops -= 1.0
	_spur_t = SPUR_TIME
	_refill_wait = 1.2
	speed = minf(speed + 2.5, GALLOP)
	model.hop()
	_sfx.play("chitter", -7.0, 1.35)
	return true


## The tail whips round and the pincers snap. side: +1 her left, -1 her right, 0 = wherever a target is.
func pincer_attack(side: float = 0.0) -> bool:
	if _atk_cd > 0.0 or model.is_snapping():
		return false
	if side == 0.0:
		side = _next_side
		var best_d := 99.0
		for t in _targets(1.0, true):
			var local: Vector3 = global_transform.affine_inverse() * (t as Node3D).global_position
			if local.length() < best_d and absf(local.x) > 0.25:
				best_d = local.length()
				side = signf(local.x)
		_next_side = -side
	_atk_side = side
	_atk_cd = 0.95
	_atk_t = 0.0
	model.snap(side)
	_sfx.play("whip", -8.0, randf_range(0.95, 1.1))
	return true


## Everything the pincers can reach on a snap to `side` (any = both sides): enemies, pots, brambles.
func _targets(side: float, any: bool = false) -> Array:
	var out: Array = []
	var q := PhysicsShapeQueryParameters3D.new()
	var probe := SphereShape3D.new()
	probe.radius = SNAP_REACH
	q.shape = probe
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0, 0.7, 0) - global_basis.z.normalized() * 0.2)
	q.collision_mask = 0xFFFFFFFF
	var ex: Array[RID] = [get_rid()]
	if rider != null:
		ex.append(rider.get_rid())
	q.exclude = ex
	var inv: Transform3D = global_transform.affine_inverse()
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 32):
		var who: Object = hit["collider"]
		if who == null or not (who is Node3D) or out.has(who) or not who.has_method("take_hit") or who is Earwig:
			continue
		var local: Vector3 = inv * (who as Node3D).global_position
		# the tail sweeps one whole flank and ends beside the head; a little grace in front
		if any or local.x * side > -0.9 or local.z > 0.3:
			out.append(who)
	return out


func _on_snap(at: Vector3) -> void:
	_sfx.play("snap", -2.0, randf_range(0.94, 1.06))
	_sparks.global_position = at
	_sparks.restart()
	last_hits = 0
	for t in _targets(_atk_side):
		if is_instance_valid(t):
			(t as Object).call("take_hit", self, SNAP_DAMAGE)
			last_hits += 1
	get_tree().call_group("pincer_target", "on_pincer", at, self)
	pincers_hit.emit(last_hits)


func _on_footfall(strength: float) -> void:
	if speed < 1.5 and is_on_floor():
		_sfx.play("tick", lerpf(-26.0, -16.0, strength), randf_range(0.9, 1.15))


## Come to Ember, from wherever she is in this area.
func come(p: EmberPlayer) -> void:
	if is_ridden():
		_sfx.play("chitter", -8.0)
		return
	rider = null
	var to: Vector3 = global_position - p.global_position
	to.y = 0.0
	if to.length() > 42.0:
		# too far to wait for: she is already on her way, just out of sight
		var at: Vector3 = p.global_position + to.normalized() * 30.0
		global_position = _dry_spot(at, p.global_position + to.normalized() * 24.0)
		rotation.y = atan2(-to.x, -to.z)
		speed = CANTER
	state = State.COME
	_come_t = 0.0
	_stuck = 0.0
	_sfx.play("chitter", -12.0, 0.9)


func set_goal(at: Vector3, how_fast: float, arrive: float = 1.5) -> void:
	goal = at
	goal_speed = how_fast
	goal_arrive = arrive
	has_goal = true


# ---------------------------------------------------------------- the frame

func _physics_process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	_atk_cd = maxf(0.0, _atk_cd - delta)
	_balk_cd = maxf(0.0, _balk_cd - delta)
	_spur_t = maxf(0.0, _spur_t - delta)
	if _spur_t <= 0.0:
		_refill_wait -= delta
		if _refill_wait <= 0.0:
			drops = minf(float(DROPS), drops + delta / DROP_REFILL)
	_gallop_w = move_toward(_gallop_w, 1.0 if (_spur_t > 0.0 and speed > CANTER * 0.8) else 0.0, delta * 3.0)
	# something outside moved her rider (a respawn): go with her
	if state == State.RIDDEN and rider != null and rider.global_position.distance_to(_rider_at) > 4.0:
		global_position = rider.global_position + Vector3(0, 0.2, 0)
		speed = 0.0
		velocity = Vector3.ZERO

	var dir := Vector3.ZERO
	var top: float = CANTER
	match state:
		State.RIDDEN:
			_rode_out = true
			dir = _ride_input()
			if _spur_t > 0.0:
				top = GALLOP
				if dir.length() < 0.3:
					dir = global_basis.z.normalized() * 0.7      # a spurred earwig runs on
		State.MOUNTING, State.DISMOUNTING:
			pass
		_:
			var ai: Array = _ai(delta, ember)
			dir = ai[0]
			top = ai[1]
	_steer(dir, top, delta)
	_move(delta)
	_pose(delta, ember)
	_ride(delta)
	_sfx.skitter(model.cadence if is_on_floor() else 0.0, clampf(speed / GALLOP, 0.0, 1.0) * (1.0 if speed > 1.5 else 0.0))
	_inter.enabled = mountable and not is_ridden()
	_inter.prompt = "Ride " + NAME


## Reads the pad while Ember is in the saddle. Returns where she wants to go (world, length 0..1).
func _ride_input() -> Vector3:
	var p: EmberPlayer = rider
	var can: bool = p.input_ready()
	var dir := Vector3.ZERO
	if drive_override is Vector3:
		dir = drive_override
	elif can:
		var iv: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam and iv.length() > 0.01:
			var f: Vector3 = -cam.global_basis.z
			f.y = 0.0
			var r: Vector3 = cam.global_basis.x
			r.y = 0.0
			dir = (r.normalized() * iv.x - f.normalized() * iv.y).limit_length(1.0)
	if not can:
		return dir if drive_override is Vector3 else Vector3.ZERO
	var near: Interactable = p._nearest_interactable()
	var door: bool = false
	if near != null:
		for w in DOOR_WORDS:
			if near.prompt.begins_with(w):
				door = true
	if near != null:
		GameState.set_prompt(NAME + " will not go in - {jump} to dismount" if door else near.prompt)
	else:
		GameState.set_prompt("Dismount" if speed < 1.0 else "")
	if Input.is_action_just_pressed("block"):
		spur()
	if Input.is_action_just_pressed("attack"):
		pincer_attack()
	if Input.is_action_just_pressed("whistle"):
		_sfx.play("chitter", -7.0, 1.2)
		model.chitter()
	if Input.is_action_just_pressed("jump"):
		begin_dismount()
	elif Input.is_action_just_pressed("interact"):
		if near != null and door:
			refuse("door")
		elif near != null:
			p._ignore_input = 0.25
			near.action.call()
		else:
			begin_dismount()
	return dir


## She digs her feet in and says no. Flick explains, the first time.
func refuse(why: String) -> void:
	refused = why
	if _balk_cd > 0.0 and why != "door":
		return
	_balk_cd = 1.6
	model.startle()
	model.chitter()
	_sfx.play("balk", -5.0)
	var said: String = "earwig_no_" + why
	if rider != null and not GameState.flags.get(said, false):
		GameState.flags[said] = true
		match why:
			"water":
				GameState.show_message("Flick: \"She won't swim. Six legs and not one of them a paddle. Honestly it's the most sensible thing anyone here has done all day.\"")
			"cliff":
				GameState.show_message("Flick: \"That's a cliff. %s can count the drop in body-lengths and she doesn't like the answer. You'll have to get down and do something reckless on your own.\"" % NAME)
			"door":
				GameState.show_message("Flick: \"%s doesn't do doors. Or stairs. Or dark holes full of things that bite. Get down ({jump}) - she'll wait out here, and come when you whistle.\"" % NAME)


## What an unridden earwig wants to do this frame: [direction (world, 0..1), top speed].
func _ai(delta: float, ember: EmberPlayer) -> Array:
	var target := Vector3.ZERO
	var top: float = WALK
	var arrive: float = 1.5
	var going := false
	match state:
		State.WILD:
			if has_goal:
				target = goal
				top = goal_speed
				arrive = goal_arrive
				going = true
		State.COME:
			if ember != null:
				target = ember.global_position
				var d: float = Vector2(target.x - global_position.x, target.z - global_position.z).length()
				top = GALLOP if d > 14.0 else lerpf(WALK, CANTER, clampf((d - 4.0) / 8.0, 0.0, 1.0))
				arrive = 3.4
				going = true
				_come_t += delta
				if d < arrive + 0.3:
					state = State.FOLLOW
					_greet = 1.2
					model.clack()
					_sfx.play("purr", -8.0)
				elif blocked_ahead() != "" or (speed < 0.6 and _come_t > 1.0):
					_stuck += delta
					if _stuck > 1.4:
						# no way through on foot: she finds another way round, off-screen
						global_position = _dry_spot(target + (global_position - target).normalized() * 9.0, target)
						_stuck = 0.0
				else:
					_stuck = 0.0
		State.FOLLOW:
			if ember != null and not ember.is_mounted():
				target = ember.global_position
				var d: float = Vector2(target.x - global_position.x, target.z - global_position.z).length()
				if d > 46.0:
					state = State.WAIT        # left behind: she waits to be whistled for
				elif d > 7.5:
					top = CANTER if d > 16.0 else WALK
					arrive = 5.0
					going = true
	if not going:
		return [Vector3.ZERO, WALK]
	var to := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if to.length() <= arrive:
		if state == State.WILD:
			has_goal = false
		return [Vector3.ZERO, top]
	return [to.normalized() * clampf((to.length() - arrive) / 2.0 + 0.25, 0.25, 1.0), top]


func _steer(dir: Vector3, top: float, delta: float) -> void:
	var target: float = 0.0
	var throttle: float = clampf(dir.length(), 0.0, 1.0)
	if throttle > 0.05 and state != State.MOUNTING and state != State.DISMOUNTING:
		var diff: float = angle_difference(rotation.y, atan2(dir.x, dir.z))
		# a turning circle: quick on the spot, wide at a gallop
		var rate: float = lerpf(3.6, 1.55, clampf(speed / GALLOP, 0.0, 1.0))
		rotation.y += clampf(diff, -rate * delta, rate * delta)
		target = top * throttle * clampf(1.3 - absf(diff) / 1.3, 0.12, 1.0)
	var why: String = blocked_ahead() if (target > 0.0 or speed > 0.5) else ""
	if why != "":
		target = 0.0
		if speed > 1.2 or (state == State.RIDDEN and throttle > 0.5 and _balk_cd <= 0.0):
			refuse(why)
		speed = move_toward(speed, 0.0, 60.0 * delta)
	speed = move_toward(speed, target, (ACCEL if target > speed else BRAKE) * delta)


func _move(delta: float) -> void:
	var f := Vector3(global_basis.z.x, 0.0, global_basis.z.z).normalized()
	var on_floor: bool = is_on_floor()
	if on_floor:
		_air_t = 0.0
		velocity.y = -0.5
		_flat_y = global_position.y
		# a low fence or log ahead, and enough speed: over it
		if speed > 7.0 and state != State.WILD and _fence_ahead(f):
			velocity.y = JUMP_V
			jumps += 1
			model.hop()
			_sfx.play("chitter", -10.0, 1.5)
	else:
		_air_t += delta
		velocity.y -= GRAVITY * delta
	# Ember standing in her: she shuffles aside
	_shove = _shove.move_toward(Vector3.ZERO, 6.0 * delta)
	if not is_ridden() and speed < 0.5:
		var ember := get_tree().get_first_node_in_group("player") as Node3D
		if ember != null:
			var local: Vector3 = global_transform.affine_inverse() * ember.global_position
			if absf(local.x) < 0.62 and local.z > -1.7 and local.z < 1.5 and absf(local.y) < 1.2:
				_shove = -global_basis.x.normalized() * (1.0 if local.x >= 0.0 else -1.0) * 1.6
	velocity.x = f.x * speed + _shove.x
	velocity.z = f.z * speed + _shove.z
	move_and_slide()
	if is_on_floor() and not _was_floor and state == State.RIDDEN and rider != null:
		rider.model.anim._squash.v += 2.2       # she takes the landing in her seat
	_was_floor = is_on_floor()
	# a wall takes her speed
	var real: Vector3 = get_real_velocity()
	speed = minf(speed, Vector2(real.x, real.z).length() + 1.2)


## A low obstacle she can clear: something solid at shin height, nothing at head height, level ground beyond.
func _fence_ahead(f: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var reach: float = 1.9 + speed * 0.16
	var from: Vector3 = global_position + Vector3(0, 0.42, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + f * reach, 1)
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return false
	var at: Vector3 = hit["position"]
	if _height.is_valid() and ground_at(at.x, at.z) > at.y - 0.15:
		return false                    # that is only the hill
	var high: Vector3 = global_position + Vector3(0, 1.45, 0)
	var q2 := PhysicsRayQueryParameters3D.create(high, high + f * (reach + 2.6), 1)
	q2.exclude = [get_rid()]
	if not space.intersect_ray(q2).is_empty():
		return false                    # too tall to jump
	var beyond: Vector3 = at + f * 3.0
	return absf(ground_at(beyond.x, beyond.z) - global_position.y) < 1.2 and not _deep_water(beyond)


func _pose(delta: float, ember: EmberPlayer) -> void:
	var dt: float = maxf(delta, 0.0001)
	var f := Vector3(global_basis.z.x, 0.0, global_basis.z.z).normalized()
	var r := Vector3(global_basis.x.x, 0.0, global_basis.x.z).normalized()
	var pitch := 0.0
	var roll := 0.0
	var sink := 0.0
	if is_on_floor() or _air_t < 0.08:
		var p: Vector3 = global_position
		var front: float = ground_at(p.x + f.x * 1.0, p.z + f.z * 1.0)
		var rear: float = ground_at(p.x - f.x * 0.9, p.z - f.z * 0.9)
		pitch = -atan2(front - rear, 1.9)
		roll = atan2(ground_at(p.x + r.x * 0.5, p.z + r.z * 0.5) - ground_at(p.x - r.x * 0.5, p.z - r.z * 0.5), 1.0) * 0.7
		sink = clampf((front * 0.45 + rear * 0.55) - p.y, -0.35, 0.35) if _height.is_valid() else 0.0
	else:
		pitch = clampf(-velocity.y * 0.035, -0.28, 0.30)
	var k: float = 1.0 - exp(-10.0 * delta)
	model.rotation.x = lerp_angle(model.rotation.x, clampf(pitch, -0.7, 0.7), k)
	model.rotation.z = lerp_angle(model.rotation.z, clampf(roll, -0.4, 0.4), k)
	model.position.y = lerpf(model.position.y, sink, k)
	model.air = 0.0 if (is_on_floor() or _air_t < 0.08) else 1.0
	model.ridden = rider != null and state == State.RIDDEN
	# she watches Ember when Ember is near
	if ember != null and not is_ridden():
		var d: float = ember.global_position.distance_to(global_position)
		model.gaze = ember.global_position + Vector3(0, 1.3, 0)
		model.gaze_w = move_toward(model.gaze_w, 1.0 if (d < 10.0 and speed < 1.0) else 0.0, delta * 2.5)
	else:
		model.gaze_w = move_toward(model.gaze_w, 0.0, delta * 3.0)
	_greet = maxf(0.0, _greet - delta)
	var vel: Vector3 = (global_position - _last_pos) / dt
	_yaw_rate = lerpf(_yaw_rate, angle_difference(_last_yaw, rotation.y) / dt, 1.0 - exp(-14.0 * delta))
	_last_pos = global_position
	_last_yaw = rotation.y
	model.animate(delta, vel, _yaw_rate)


## Moves and poses Ember: vaulting on, seated, or swinging down.
func _ride(delta: float) -> void:
	if rider == null or not is_instance_valid(rider):
		rider = null
		if is_ridden():
			state = State.WAIT
		return
	var p: EmberPlayer = rider
	var a: EmberAnim = p.model.anim
	var seat: Transform3D = _seat_target()
	var xf: Transform3D = seat
	var airborne := false
	var vy := 0.0
	match state:
		State.MOUNTING:
			_mt += delta
			var u: float = clampf(_mt / MOUNT_TIME, 0.0, 1.0)
			var e: float = u * u * (3.0 - 2.0 * u)
			var q: Quaternion = _from.basis.get_rotation_quaternion().slerp(seat.basis.get_rotation_quaternion(), e)
			xf = Transform3D(Basis(q), _from.origin.lerp(seat.origin, e) + Vector3(0, sin(u * PI) * 0.50, 0))
			a.ride_w = smoothstep(0.45, 1.0, u)
			airborne = u < 0.80
			vy = cos(u * PI) * 4.5
			if u >= 1.0:
				state = State.RIDDEN
				_rode_out = true
				model.hop()
				a._squash.v += 1.6
				mounted.emit()
		State.RIDDEN:
			a.ride_w = 1.0
		State.DISMOUNTING:
			_mt += delta
			var u: float = clampf(_mt / DISMOUNT_TIME, 0.0, 1.0)
			var e: float = u * u * (3.0 - 2.0 * u)
			var flat := Basis(Vector3.UP, rotation.y)
			var q: Quaternion = seat.basis.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), e)
			xf = Transform3D(Basis(q), seat.origin.lerp(_to, e) + Vector3(0, sin(u * PI) * 0.34, 0))
			a.ride_w = 1.0 - smoothstep(0.0, 0.45, u)
			airborne = u > 0.12 and u < 0.92
			vy = lerpf(2.5, -6.0, u)
			if u >= 1.0:
				rider = null
				state = State.FOLLOW if tame else State.WAIT
				a.ride_w = 0.0
				a.ride_reins.clear()
				model.rein_hands.clear()
				model.draw_reins()
				p.global_transform = Transform3D(flat, _to)
				p.set_mount(null)
				p.model.animate(delta, 0.0)
				dismounted.emit()
				return
	p.global_transform = xf
	_rider_at = xf.origin
	a.ride_phase = model.phase * TAU
	a.ride_speed = speed / CANTER
	a.ride_gallop = _gallop_w
	a.ride_lean = model.lean
	a.ride_turn = clampf(_yaw_rate / 2.4, -1.0, 1.0)
	a.ride_snap = 0.0
	if _atk_t >= 0.0:
		_atk_t += delta
		a.ride_snap = _atk_side * sin(clampf(_atk_t / 0.75, 0.0, 1.0) * PI)
		if _atk_t > 0.75:
			_atk_t = -1.0
	var sx: Transform3D = model.seat_xform()
	var pull: float = sin(model.phase * TAU * 2.0) * 0.012 * clampf(speed / CANTER, 0.0, 1.0)
	a.ride_reins = [sx * (REIN_GRIP + Vector3(0, pull, _gallop_w * 0.08 - pull)), sx * (REIN_GRIP * Vector3(-1, 1, 1) + Vector3(0, -pull, _gallop_w * 0.08 + pull))]
	p.model.animate(delta, 0.0, airborne, vy)
	if a.ride_w > 0.7:
		model.rein_hands = [p.model.elbows[0].global_transform * EmberAnim.GRIP, p.model.elbows[1].global_transform * EmberAnim.GRIP]
	else:
		model.rein_hands.clear()
	model.draw_reins()


# ---------------------------------------------------------------- HUD

## Honeydrops, bottom left, while she rides. Drawn from its own layer so the game's HUD is untouched.
class DropsHud:
	extends Control

	var bug: Earwig
	var _show := 0.0
	var _pulse := 0.0
	var _last := 5.0

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if bug == null or not is_instance_valid(bug):
			return
		_show = move_toward(_show, 1.0 if (bug.is_ridden() and GameState.message_text == "") else 0.0, delta * 4.0)
		if bug.drops < _last - 0.5:
			_pulse = 1.0
		_last = bug.drops
		_pulse = maxf(0.0, _pulse - delta * 3.0)
		queue_redraw()

	func _drop(c: Vector2, s: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 28:
			var t: float = TAU * i / 28.0
			# a teardrop: round below, drawn up to a point
			var r: float = s * (0.62 + 0.38 * pow(maxf(0.0, -cos(t)), 3.0))
			pts.append(c + Vector2(sin(t) * s * 0.62 * (1.0 - 0.75 * pow(maxf(0.0, -cos(t)), 1.5)), cos(t) * r + s * 0.1))
		draw_colored_polygon(pts, col)

	func _draw() -> void:
		if _show <= 0.01 or bug == null or not is_instance_valid(bug):
			return
		var y: float = size.y - 58.0
		for i in Earwig.DROPS:
			var c := Vector2(52.0 + i * 38.0, y)
			var fill: float = clampf(bug.drops - i, 0.0, 1.0)
			var grow: float = 1.0 + (_pulse * 0.25 if i == int(bug.drops) else 0.0)
			_drop(c, 19.0 * grow, Color(0.22, 0.09, 0.02, _show))
			_drop(c, 15.0 * grow, Color(0.42, 0.22, 0.08, 0.75 * _show))
			if fill > 0.02:
				_drop(c + Vector2(0, (1.0 - fill) * 5.0), 15.0 * grow * (0.45 + 0.55 * fill), Color(1.0, 0.70, 0.12, _show) if fill >= 1.0 else Color(0.85, 0.52, 0.10, _show))
				if fill >= 1.0:
					draw_circle(c + Vector2(-4.0, 3.0), 3.2, Color(1.0, 0.95, 0.75, 0.9 * _show))
		if bug.hud_text != "":
			var font: Font = ThemeDB.fallback_font
			var pos := Vector2(40.0, y - 40.0)
			draw_string_outline(font, pos, bug.hud_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, Color(0.15, 0.05, 0.0, _show))
			draw_string(font, pos, bug.hud_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.93, 0.7, _show))
