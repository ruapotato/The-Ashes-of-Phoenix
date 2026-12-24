class_name NixPlayer
extends CharacterBody3D
## Player controller for Nix. Movement is camera-relative.

const SPEED := 5.5
const ACCEL := 32.0
const JUMP := 7.2
const GRAVITY := 21.0

var model: NixModel
var _coyote := 0.0


func _init() -> void:
	add_to_group("player")
	model = NixModel.new()
	add_child(model)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)


func _physics_process(delta: float) -> void:
	var iv: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := Vector3.ZERO
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam and iv.length() > 0.01:
		var f: Vector3 = -cam.global_basis.z
		f.y = 0.0
		f = f.normalized()
		var r: Vector3 = cam.global_basis.x
		r.y = 0.0
		r = r.normalized()
		dir = r * iv.x - f * iv.y
	var target: Vector3 = dir * SPEED
	var accel: float = ACCEL if is_on_floor() else ACCEL * 0.35
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)

	if is_on_floor():
		_coyote = 0.12
		velocity.y = -0.5
	else:
		_coyote -= delta
		velocity.y -= GRAVITY * delta
	if Input.is_action_just_pressed("jump") and _coyote > 0.0:
		velocity.y = JUMP
		_coyote = 0.0
	move_and_slide()

	var hs: float = Vector2(velocity.x, velocity.z).length()
	if dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-14.0 * delta))
	model.animate(delta, hs, not is_on_floor() and _coyote <= 0.0, velocity.y)
	if global_position.y < -30.0:
		global_position = Vector3(0, 3, 0)
		velocity = Vector3.ZERO
