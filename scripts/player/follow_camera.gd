class_name FollowCamera
extends Node3D
## Third-person orbit camera: mouse or right stick.

var target: Node3D
var yaw := 0.3
var pitch := -0.22
var distance := 5.0
var capture_mouse := true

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
	add_child(_arm)
	camera = Camera3D.new()
	camera.fov = 58.0
	camera.far = 600.0
	_arm.add_child(camera)


func _ready() -> void:
	if target is CollisionObject3D:
		_arm.add_excluded_object(target.get_rid())
	if capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if target:
		global_position = target.global_position + Vector3(0, 1.35, 0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0032
		pitch = clampf(pitch - event.relative.y * 0.0032, -1.2, 0.5)
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	var stick: Vector2 = Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	yaw -= stick.x * 2.6 * delta
	pitch = clampf(pitch - stick.y * 1.8 * delta, -1.2, 0.5)
	var riding := false
	if target:
		riding = target.has_method("is_mounted") and target.call("is_mounted")
		var goal: Vector3 = target.global_position + Vector3(0, 1.35 + (0.25 if riding else 0.0), 0)
		global_position = global_position.lerp(goal, 1.0 - exp(-12.0 * delta))
	# in the saddle the camera pulls back to take in the whole mount
	_zoom = lerpf(_zoom, RIDE_ZOOM if riding else 1.0, 1.0 - exp(-3.0 * delta))
	_arm.spring_length = distance * _zoom
	rotation = Vector3(pitch, yaw, 0)
