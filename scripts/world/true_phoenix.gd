class_name TruePhoenix
extends CharacterBody3D
## Wandering true phoenix. Harmless... as long as you leave them alone.

var model: PhoenixModel
var _dir := Vector3.ZERO
var _timer := 0.0
var _home := Vector3.ZERO
var _flap := 0.0


func _ready() -> void:
	model = PhoenixModel.new()
	add_child(model)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.25
	cs.shape = sh
	cs.position.y = 0.27
	add_child(cs)
	_home = global_position
	_timer = randf() * 2.0
	rotation.y = randf() * TAU


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = randf_range(1.0, 3.5)
		if randf() < 0.45:
			_dir = Vector3.ZERO
		else:
			var a: float = randf() * TAU
			_dir = Vector3(sin(a), 0, cos(a))
			if global_position.distance_to(_home) > 6.0:
				_dir = (_home - global_position).normalized()
				_dir.y = 0
	# scurry away from Nix when she runs close
	var flee := false
	var nix: Node3D = get_tree().get_first_node_in_group("player")
	if nix and nix.global_position.distance_to(global_position) < 1.6:
		var away: Vector3 = global_position - nix.global_position
		away.y = 0
		_dir = away.normalized()
		_timer = 0.8
		flee = true
	var spd: float = 3.2 if flee else 1.1
	velocity.x = move_toward(velocity.x, _dir.x * spd, 12.0 * delta)
	velocity.z = move_toward(velocity.z, _dir.z * spd, 12.0 * delta)
	velocity.y = velocity.y - 20.0 * delta if not is_on_floor() else -0.5
	move_and_slide()
	var hs: float = Vector2(velocity.x, velocity.z).length()
	if hs > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(velocity.x, velocity.z), 1.0 - exp(-10.0 * delta))
	_flap = lerpf(_flap, 1.0 if flee or not is_on_floor() else 0.0, 1.0 - exp(-10.0 * delta))
	model.animate(delta, hs, _flap)
