class_name FollowCamera
extends Node3D
## Third-person orbit camera: mouse or right stick.

var target: Node3D
var yaw := 0.3:
	set(v):
		yaw = v
		drift = 0.0           # (whoever turns it from outside means it: what is forward turns with it)
## How far it has swung round by itself while she was being steered. Her way does not swing with it: until the stick is
## let go or pushed another way, forward is where it was (see `steering`).
var drift := 0.0
var _push := Vector2.ZERO    # which way the stick was held when that began
var pitch := -0.22
var distance := 5.0
var capture_mouse := true    # false in tests and tools: the pointer is then never touched
## Test hook for "is the window focused": -1 asks the window, 0 / 1 force the answer.
var focus_override := -1
## What the pointer was last told: true = held by the game.
var mouse_held := false
var _clicked_in := false     # she clicked in the window: counts as focus even if the window manager never said so

const ONLY_CAMERA := 256      # a collision layer nothing but the camera feels (ceilings nobody can touch)
const RIDE_ZOOM := 1.5       # how much further back the camera sits while she rides
# with a wall at its back the camera does not come up against her: it climbs, and swings round to where there is room
const ROOM := 2.9            # closer than this is too close
const SQUEEZED := 1.5
const TOO_NEAR := 1.05       # no room anywhere: this near she is not drawn, or she would be all there is to see
const EMBER_LAYER := 1 << 19
const BALL := 0.25
const HANDS_OFF := 0.9       # seconds after the player last turned it, before it swings by itself

var _zoom := 1.0
var _hold: Node3D            # where it hangs: turned by the pitch and what it has climbed
var camera: Camera3D
var _out := 5.0              # how far back it is now
var _lift := 0.0             # how much steeper it looks down than asked
var _lift_to := 0.0
var _swing := 0.0            # how far it still means to swing round
var _look_t := 0.0
var _side := 0.0             # which way round it last chose to go: it does not change its mind at every step
var _side_t := 0.0
var _cut_t := 0.0            # how long something has stood right in front of it
var _mine_t := 9.0           # since the player last turned it
var _align := INF            # the yaw it is turning to on request
var _shape := SphereShape3D.new()
var _pea := SphereShape3D.new()
var _skip: Array[RID] = []


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF     # it moves every drawn frame by itself
	_shape.radius = BALL
	_pea.radius = 0.09
	_hold = Node3D.new()
	add_child(_hold)
	camera = Camera3D.new()
	camera.fov = 58.0
	camera.far = 600.0
	camera.position.z = distance
	_hold.add_child(camera)


func _ready() -> void:
	if target is CollisionObject3D:
		_skip = [(target as CollisionObject3D).get_rid()]
	# the pointer is looked after every frame, paused or not (see _sync_mouse)
	get_tree().process_frame.connect(_sync_mouse)
	if target:
		global_position = target.global_position + Vector3(0, 1.35, 0)


func _exit_tree() -> void:
	if get_tree().process_frame.is_connected(_sync_mouse):
		get_tree().process_frame.disconnect(_sync_mouse)
	if capture_mouse and mouse_held:
		mouse_held = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clicked_in = false


func window_focused() -> bool:
	if focus_override >= 0:
		return focus_override == 1
	return _clicked_in or get_window().has_focus()


## True when the game should hold the pointer: play is running (not paused, no menu or title up)
## and the window has the focus.
func mouse_wanted() -> bool:
	return capture_mouse and is_inside_tree() and not get_tree().paused and not Settings.menu_open and window_focused()


## Runs every frame, also while the tree is paused: holds the pointer during play and lets it go the moment
## a menu opens or the window loses focus - and takes it back by itself afterwards, with no click needed.
## (Capturing once at start-up is not enough: a grab asked for before the window has focus is refused.)
func _sync_mouse() -> void:
	if not capture_mouse:
		return
	var want: bool = mouse_wanted()
	if want and (not mouse_held or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not want and (mouse_held or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	mouse_held = want


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var inv: float = -1.0 if Settings.invert_y else 1.0
		_mine_t = 0.0
		_align = INF
		yaw -= event.relative.x * 0.0032 * Settings.cam_sens
		pitch = clampf(pitch - event.relative.y * 0.0032 * Settings.cam_sens * inv, -1.2, 0.5)
	elif event is InputEventMouseButton and event.pressed and capture_mouse:
		_clicked_in = true          # _sync_mouse takes the pointer from here


## What "forward" and "right" mean to somebody steering by this camera.
static func steering(cam: Camera3D) -> Basis:
	var rig := cam.get_node_or_null("../..") as FollowCamera
	return cam.global_basis if rig == null or rig.drift == 0.0 else Basis(Vector3.UP, -rig.drift) * cam.global_basis


## The way it has been pointed, whatever it has climbed since to see past something: what she looks at, she looks at by this.
static func looking(cam: Camera3D) -> Vector3:
	var rig := cam.get_node_or_null("../..") as FollowCamera
	return -cam.global_basis.z if rig == null else Basis.from_euler(Vector3(rig.pitch, rig.yaw - rig.drift, 0)) * Vector3.FORWARD


## Turns by itself, without turning her.
func _turn_alone(by: float) -> void:
	var was: float = drift
	yaw += by
	drift = was + by


## Turns to look the way she is facing.
func face_her_way() -> void:
	if target:
		var f: Vector3 = target.global_basis.z
		_align = atan2(f.x, f.z) + PI
		_swing = 0.0


## She has just been set down somewhere: the camera is where it wants to be at once, and not in the wall behind her.
func settle() -> void:
	if target == null:
		return
	_align = INF
	_swing = 0.0
	_lift = 0.0
	global_position = target.global_position + Vector3(0, 1.35, 0)
	_side = 0.0
	var best: Vector2 = _best_view(ROOM)
	yaw += best.x
	_lift = best.y
	_lift_to = best.y
	_mine_t = 9.0
	target.reset_physics_interpolation()
	_out = _reach(yaw, pitch + _lift, distance)
	_place()


## How far back it can go that way before something is in the way.
func _reach(y: float, p: float, far: float) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.collision_mask = 1 | ONLY_CAMERA
	q.exclude = _skip
	q.transform = Transform3D(Basis.IDENTITY, global_position)
	q.motion = Basis.from_euler(Vector3(p, y, 0)) * Vector3(0, 0, far)
	var free: float = get_world_3d().direct_space_state.cast_motion(q)[0] * far
	if free < 0.02:
		# she is so close to something that it already touches the ball: then every way looks shut. A smaller one gets out.
		q.shape = _pea
		free = get_world_3d().direct_space_state.cast_motion(q)[0] * far
	# (a ball that touches something from the start does not feel it at all, and would go straight on through: a ray does)
	var ray := PhysicsRayQueryParameters3D.create(global_position, global_position + q.motion, q.collision_mask, _skip)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		free = minf(free, global_position.distance_to(hit["position"]) - 0.09)
	free = maxf(0.0, free - 0.05)
	# (she may be standing half in a post that only the camera feels; it must not come to rest in there)
	if free > 0.0:
		var spot := PhysicsPointQueryParameters3D.new()
		spot.position = global_position + q.motion.normalized() * free
		spot.collision_mask = ONLY_CAMERA
		if not get_world_3d().direct_space_state.intersect_point(spot, 1).is_empty():
			return 0.0
	return free


## The least it has to turn (x) and climb (y) for a view from at least `need` away; failing that, the furthest there is.
func _best_view(need: float, may_turn: bool = true) -> Vector2:
	var best := Vector2.ZERO
	var best_cost := INF
	for up: float in [0.0, -0.3, -0.6, -0.9]:
		if up != 0.0 and pitch + up < -1.25:
			continue
		for side: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.5, -1.5]:
			# (looking down from over a roof shows mostly roof: it would sooner go round)
			if side != 0.0 and not may_turn:
				continue
			var cost: float = absf(side) + absf(up) * 1.7 + (1.6 if side * _side < 0.0 else 0.0)
			if cost >= best_cost:
				continue
			cost += maxf(0.0, need - _reach(yaw + side, pitch + up, distance * _zoom)) * 4.0
			if cost < best_cost:
				best_cost = cost
				best = Vector2(side, up)
	return best


## Is what has come between them only a post, with a clear view past it on one side or the other? (Behind a wall there is
## nothing to wait for: held out there, the camera would show the inside of the stone for a quarter of a second.)
func _slim() -> bool:
	for side: float in [0.45, -0.45]:
		if _reach(yaw + side, maxf(pitch + _lift, -1.35), distance * _zoom) > _out - 0.8:
			return true
	return false


func _place() -> void:
	rotation = Vector3(0, yaw, 0)
	_hold.rotation = Vector3(maxf(pitch + _lift, -1.35), 0, 0)
	camera.position = Vector3(0, 0, _out)
	# right up against her there is nothing to see but hair: then she is left out of the picture
	var near: bool = target != null and _out < TOO_NEAR and target.get("model") is Node3D
	if near and camera.cull_mask & EMBER_LAYER:
		for n: Node in (target.get("model") as Node3D).find_children("*", "VisualInstance3D", true, false):
			if not n is Light3D:
				(n as VisualInstance3D).layers = EMBER_LAYER
	camera.set_cull_mask_value(20, not near)


func _process(delta: float) -> void:
	var stick: Vector2 = Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	var inv_y: float = -1.0 if Settings.invert_y else 1.0
	if stick.x != 0.0:
		_turn_alone(-stick.x * 2.6 * Settings.cam_sens * delta)
		drift = move_toward(drift + stick.x * 2.6 * Settings.cam_sens * delta, 0.0, 3.0 * delta)
	var held: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if held.length() < 0.3 or (drift != 0.0 and held.normalized().dot(_push) < 0.8):
		drift = 0.0
	if drift == 0.0:
		_push = held.normalized()
	pitch = clampf(pitch - stick.y * 1.8 * Settings.cam_sens * inv_y * delta, -1.2, 0.5)
	_mine_t += delta
	if stick.length() > 0.1:
		_mine_t = 0.0
		_align = INF
	# raising the shield (or pressing its button before she has one) puts the camera behind her, looking where she looks
	if not get_tree().paused and Input.is_action_just_pressed("block") and not (target and target.has_method("is_mounted") and target.call("is_mounted")) and not (target and target.get("swimming") == true):
		face_her_way()          # (in the water the same button takes her down)
	if _align != INF:
		yaw = lerp_angle(yaw, _align, 1.0 - exp(-13.0 * delta))
		pitch = lerpf(pitch, -0.22, 1.0 - exp(-8.0 * delta))
		_mine_t = 0.0
		if absf(angle_difference(yaw, _align)) < 0.01:
			_align = INF
	var riding := false
	if target:
		riding = target.has_method("is_mounted") and target.call("is_mounted")
		# where she is drawn this frame, between two physics steps (EmberPlayer._init): following the step itself, she
		# would shake on the screen whenever the screen is not drawn exactly once a step
		var goal: Vector3 = target.get_global_transform_interpolated().origin + Vector3(0, 1.35 + (0.25 if riding else 0.0), 0)
		global_position = global_position.lerp(goal, 1.0 - exp(-12.0 * delta))
	# in the saddle the camera pulls back to take in the whole mount
	_zoom = lerpf(_zoom, RIDE_ZOOM if riding else 1.0, 1.0 - exp(-3.0 * delta))
	if camera.current:
		_look_t -= delta
		if _look_t <= 0.0:
			_look_t = 0.12
			_lift_to = 0.0
			_swing = 0.0
			# (while she stands still, or whoever plays is looking about, it only gives way if it is right on top of her, and never by turning)
			var need: float = ROOM if held.length() > 0.3 and _mine_t > HANDS_OFF else SQUEEZED
			if _reach(yaw, pitch, distance * _zoom) < need:
				var view: Vector2 = _best_view(need, need == ROOM)
				_lift_to = view.y
				_swing = view.x
				if view.x != 0.0:
					_side = signf(view.x)
					_side_t = 1.5
		_side_t -= delta
		if _side_t <= 0.0:
			_side = 0.0
		_lift = lerpf(_lift, _lift_to, 1.0 - exp(-5.0 * delta))
		if _mine_t > HANDS_OFF and _swing != 0.0:
			var turn: float = move_toward(0.0, _swing, 3.0 * delta)
			_turn_alone(turn)
			_swing -= turn
		var far: float = _reach(yaw, maxf(pitch + _lift, -1.35), distance * _zoom)
		# (a post going by between them is let go by: it is no reason to rush up to her and back again)
		_cut_t = _cut_t + delta if far < 1.8 and far > 0.0 and far < _out - 0.8 and _align == INF and _slim() else 0.0
		if far >= _out:
			_out = lerpf(_out, far, 1.0 - exp(-6.0 * delta))
		elif _cut_t == 0.0 or _cut_t > 0.28:
			_out = far
	_place()
