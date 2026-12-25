class_name TruePhoenix
extends CharacterBody3D
## Wandering true phoenix. Harmless... as long as you leave them alone.

var model: PhoenixModel
var _dir := Vector3.ZERO
var _timer := 0.0
var _home := Vector3.ZERO
var _flap := 0.0
var _angry := 0.0
var _peck := 0.0


func _ready() -> void:
	add_to_group("phoenix")
	collision_mask = 5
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


## Strike a true phoenix and every one of them nearby remembers it.
func take_hit(_from: Node3D, _dmg: int) -> void:
	velocity.y = 5.0
	get_tree().call_group("phoenix", "enrage", 9.0)


func enrage(seconds: float) -> void:
	_angry = seconds


func _physics_process(delta: float) -> void:
	if _angry > 0.0:
		_angry -= delta
		_peck = maxf(0.0, _peck - delta)
		var target: Node3D = get_tree().get_first_node_in_group("player")
		if target:
			var to: Vector3 = target.global_position - global_position
			var dist: float = to.length()
			to.y = 0.0
			var chase: Vector3 = to.normalized() * 6.2
			velocity.x = move_toward(velocity.x, chase.x, 30.0 * delta)
			velocity.z = move_toward(velocity.z, chase.z, 30.0 * delta)
			if is_on_floor():
				velocity.y = 3.5
			else:
				velocity.y -= 14.0 * delta
			move_and_slide()
			rotation.y = lerp_angle(rotation.y, atan2(velocity.x, velocity.z), 1.0 - exp(-12.0 * delta))
			if dist < 0.9 and _peck <= 0.0 and target.has_method("hurt"):
				_peck = 0.9
				target.hurt(1, global_position)
		model.animate(delta, 3.0, 1.0)
		return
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
	# scurry away from Ember when she runs close
	var flee := false
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember and ember.global_position.distance_to(global_position) < 1.6:
		var away: Vector3 = global_position - ember.global_position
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
