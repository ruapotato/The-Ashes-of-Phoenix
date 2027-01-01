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
## Test hook: mouse motion turns it as if the pointer were held (a window with no screen cannot hold one).
var pretend_held := false
var _clicked_in := false     # she clicked in the window: counts as focus even if the window manager never said so
var _grab_t := 0             # frames since the pointer was taken, while that is still too fresh to trust

const ONLY_CAMERA := 256      # a collision layer nothing but the camera feels (ceilings nobody can touch)
const RIDE_ZOOM := 1.5       # how much further back the camera sits while she rides
# with a wall at its back the camera does not come up against her: it climbs, and swings round to where there is room
const ROOM := 2.9            # closer than this is too close
const SQUEEZED := 1.5
const TOO_NEAR := 1.05       # no room anywhere: this near she is not drawn, or she would be all there is to see
const EMBER_LAYER := 1 << 19
const BALL := 0.25
const WET_LIFT := 0.45       # how far above the water it hangs while she swims at the top
const JUMPED := 6.0          # further than this from where it was following her, and she did not run there
const HANDS_OFF := 0.9       # seconds after the player last turned it, before it swings by itself

var _zoom := 1.0
var _hold: Node3D            # where it hangs: turned by the pitch and what it has climbed
var camera: Camera3D
var _out := 5.0              # how far back it is now
var _out_v := 0.0            # and how fast it is going out
const OUT_PULL := 6.0        # how briskly it goes out again once the way is clear
var _lift := 0.0             # how much steeper it looks down than asked
var _lift_to := 0.0
var _swing := 0.0            # how far it still means to swing round
var _look_t := 0.0
var _side := 0.0             # which way round it last chose to go: it does not change its mind at every step
var _side_t := 0.0
var _cut_t := 0.0            # how long something has stood right in front of it
var _mine_t := 9.0           # since the player last turned it
var _align := INF            # the yaw it is turning to on request
var _align_pitch := -0.22    # and the pitch
const LEVEL := -0.22         # how it looks down at her when it is put behind her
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
	_grab_t = maxi(0, _grab_t - 1)
	if want and (not mouse_held or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_grab_t = 2           # (the pointer jumping to the middle as it is taken is no turn of the camera)
	elif not want and (mouse_held or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	mouse_held = want


## The mouse turns it here, before anything on the screen can take the motion for itself (a panel under the middle of
## the screen, where the held pointer sits, would otherwise now and then swallow it and the camera would stop dead).
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or pretend_held) and _grab_t == 0:
		var inv: float = -1.0 if Settings.invert_y else 1.0
		# (in pixels of the screen, not of the stretched picture: the same push turns it as far at any window size)
		var rel: Vector2 = (event as InputEventMouseMotion).screen_relative
		_turn_by(-rel.x * 0.0032 * Settings.cam_sens, -rel.y * 0.0032 * Settings.cam_sens * inv)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and capture_mouse:
		_clicked_in = true          # _sync_mouse takes the pointer from here


## The player turns it. While it is still swinging round behind her, the turn is added to where it is going, so that a
## hand resting on the mouse does not stop the swing half way (and a real turn still turns it at once).
func _turn_by(dyaw: float, dpitch: float) -> void:
	if dyaw == 0.0 and dpitch == 0.0:
		return
	_mine_t = 0.0
	yaw += dyaw
	pitch = clampf(pitch + dpitch, -1.2, 0.5)
	if _align != INF:
		_align += dyaw
		_align_pitch = clampf(_align_pitch + dpitch, -1.2, 0.5)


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
		_align_pitch = LEVEL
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
	_out_v = 0.0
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


## Is the spot that far back along the arm out of everything?
func _clear(along: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _pea
	q.collision_mask = 1 | ONLY_CAMERA
	q.exclude = _skip
	q.transform = Transform3D(Basis.IDENTITY, global_position + Basis.from_euler(Vector3(maxf(pitch + _lift, -1.35), yaw, 0)) * Vector3(0, 0, along))
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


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
	if stick.x != 0.0 and _align == INF:
		_turn_alone(-stick.x * 2.6 * Settings.cam_sens * delta)
		drift = move_toward(drift + stick.x * 2.6 * Settings.cam_sens * delta, 0.0, 3.0 * delta)
	elif stick.x != 0.0:
		_turn_by(-stick.x * 2.6 * Settings.cam_sens * delta, 0.0)
	var held: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if held.length() < 0.3 or (drift != 0.0 and held.normalized().dot(_push) < 0.8):
		drift = 0.0
	if drift == 0.0:
		_push = held.normalized()
	_mine_t += delta
	_turn_by(0.0, -stick.y * 1.8 * Settings.cam_sens * inv_y * delta)
	if stick.length() > 0.1:
		_mine_t = 0.0
	# raising the shield (or pressing its button before she has one) puts the camera behind her, looking where she looks
	if not get_tree().paused and Input.is_action_just_pressed("block") and not (target and target.has_method("is_mounted") and target.call("is_mounted")) and not (target and target.get("swimming") == true):
		face_her_way()          # (in the water the same button takes her down)
	if _align != INF:
		# quick and smooth, and all the way: however little it has to turn, it also levels out, and it does not stop short
		var k: float = 1.0 - exp(-12.0 * delta)
		var dy: float = angle_difference(yaw, _align)
		var dp: float = _align_pitch - pitch
		var ty: float = signf(dy) * minf(absf(dy), maxf(absf(dy) * k, 0.6 * delta))
		var tp: float = signf(dp) * minf(absf(dp), maxf(absf(dp) * k, 0.4 * delta))
		yaw += ty
		pitch += tp
		_mine_t = 0.0
		if absf(dy - ty) < 0.0005 and absf(dp - tp) < 0.0005:
			_align = INF
	var riding := false
	if target:
		riding = target.has_method("is_mounted") and target.call("is_mounted")
		# where she is drawn this frame, between two physics steps (EmberPlayer._init): following the step itself, she
		# would shake on the screen whenever the screen is not drawn exactly once a step
		var goal: Vector3 = target.get_global_transform_interpolated().origin + Vector3(0, 1.35 + (0.25 if riding else 0.0), 0)
		# swimming at the top, her head is at the surface and so would the camera's pivot be: it would dip under with
		# every little thing that brings it nearer her. It hangs a little above the water instead.
		if target.get("swimming") == true and target.get("under") == false and target.get("diving") == false:
			goal.y = maxf(goal.y, float(target.get("_surface")) + WET_LIFT)
		if global_position.distance_squared_to(goal) > JUMPED * JUMPED:
			# she has been put somewhere else (a fall into a pit, a respawn) without a word to the camera: it is there at
			# once, rather than flying to her through whatever lies between
			global_position = goal
			_out = _reach(yaw, maxf(pitch + _lift, -1.35), distance * _zoom)
			_out_v = 0.0
		else:
			global_position = global_position.lerp(goal, 1.0 - exp(-12.0 * delta))
	# in the saddle the camera pulls back to take in the whole mount
	_zoom = lerpf(_zoom, RIDE_ZOOM if riding else 1.0, 1.0 - exp(-3.0 * delta))
	if camera.current:
		_look_t -= delta
		# While the player turns it (mouse, stick, or the shield's swing) it goes where it is turned, at the pace it is
		# turned, and nothing else: something in the way only brings it nearer along its arm. Climbing over a wall or
		# swinging round it by itself is for when nobody is turning it.
		var turned: bool = _mine_t < HANDS_OFF
		if _look_t <= 0.0 and turned:
			_look_t = 0.12
			_lift_to = _lift
			_swing = 0.0
		elif _look_t <= 0.0:
			_look_t = 0.12
			_lift_to = 0.0
			_swing = 0.0
			# (while she stands still it only gives way if it is right on top of her, and never by turning)
			var need: float = ROOM if held.length() > 0.3 else SQUEEZED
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
		if not turned:
			_lift = lerpf(_lift, _lift_to, 1.0 - exp(-5.0 * delta))
		if _mine_t > HANDS_OFF and _swing != 0.0:
			var turn: float = move_toward(0.0, _swing, 3.0 * delta)
			_turn_alone(turn)
			_swing -= turn
		var far: float = _reach(yaw, maxf(pitch + _lift, -1.35), distance * _zoom)
		# (a post going by between them is let go by: it is no reason to rush up to her and back again)
		# (only while where it is now is clear: it never waits inside the post, or a roof's edge taken for one)
		_cut_t = _cut_t + delta if far < 1.8 and far > 0.0 and far < _out - 0.8 and _align == INF and _slim() and _clear(_out) else 0.0
		if far >= _out:
			# out again on a spring: it gathers speed and slows as it gets there, no jump at the start
			_out_v += (OUT_PULL * OUT_PULL * (far - _out) - 2.0 * OUT_PULL * _out_v) * delta
			var to: float = _out + maxf(0.0, _out_v) * delta
			if to >= far:
				_out_v = 0.0       # (come up against something on the way: it starts again from rest)
			_out = minf(far, to)
		elif _cut_t == 0.0 or _cut_t > 0.28:
			_out = far
			_out_v = 0.0
	_place()
