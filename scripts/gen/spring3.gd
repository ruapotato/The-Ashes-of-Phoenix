class_name Spring3
extends RefCounted
## A point on a damped spring that chases a moving target - the "spring bone" used for secondary
## motion (hair, soft tissue). Damping acts on velocity relative to the target, so steady movement
## causes no lag; only accelerations (steps, landings, turns, stops) make it bounce.

var stiffness: float
var damping: float
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var _last_target := Vector3.ZERO
var _started := false


func _init(k: float, d: float) -> void:
	stiffness = k
	damping = d


## Advances the spring and returns its offset from the target (world space).
func step(target: Vector3, dt: float) -> Vector3:
	if not _started or pos.distance_to(target) > 0.6 or dt <= 0.0:
		pos = target
		vel = Vector3.ZERO
		_last_target = target
		_started = true
		return Vector3.ZERO
	dt = minf(dt, 0.05)
	var target_vel: Vector3 = (target - _last_target) / dt
	_last_target = target
	var h: float = dt / 3.0
	for i in 3:
		vel += ((target - pos) * stiffness - (vel - target_vel) * damping) * h
		pos += vel * h
	return pos - target
