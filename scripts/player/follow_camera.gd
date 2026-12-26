class_name FollowCamera
extends Node3D
## Third-person orbit camera: mouse or right stick.

var target: Node3D
var yaw := 0.3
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

var _zoom := 1.0
var _arm: SpringArm3D
var camera: Camera3D


func _init() -> void:
	_arm = SpringArm3D.new()
	_arm.spring_length = distance
	var sh := SphereShape3D.new()
	sh.radius = 0.25
	_arm.shape = sh
	_arm.margin = 0.1
	_arm.collision_mask = 1 | ONLY_CAMERA
	add_child(_arm)
	camera = Camera3D.new()
	camera.fov = 58.0
	camera.far = 600.0
	_arm.add_child(camera)


func _ready() -> void:
	if target is CollisionObject3D:
		_arm.add_excluded_object(target.get_rid())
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
		yaw -= event.relative.x * 0.0032 * Settings.cam_sens
		pitch = clampf(pitch - event.relative.y * 0.0032 * Settings.cam_sens * inv, -1.2, 0.5)
	elif event is InputEventMouseButton and event.pressed and capture_mouse:
		_clicked_in = true          # _sync_mouse takes the pointer from here


func _process(delta: float) -> void:
	var stick: Vector2 = Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	var inv_y: float = -1.0 if Settings.invert_y else 1.0
	yaw -= stick.x * 2.6 * Settings.cam_sens * delta
	pitch = clampf(pitch - stick.y * 1.8 * Settings.cam_sens * inv_y * delta, -1.2, 0.5)
	var riding := false
	if target:
		riding = target.has_method("is_mounted") and target.call("is_mounted")
		var goal: Vector3 = target.global_position + Vector3(0, 1.35 + (0.25 if riding else 0.0), 0)
		global_position = global_position.lerp(goal, 1.0 - exp(-12.0 * delta))
	# in the saddle the camera pulls back to take in the whole mount
	_zoom = lerpf(_zoom, RIDE_ZOOM if riding else 1.0, 1.0 - exp(-3.0 * delta))
	_arm.spring_length = distance * _zoom
	rotation = Vector3(pitch, yaw, 0)
