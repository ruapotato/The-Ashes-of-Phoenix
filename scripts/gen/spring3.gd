class_name Spring3
extends RefCounted
## A point on a damped spring that chases a moving target - the "spring bone" used for secondary
## motion (hair, soft tissue). Damping acts on velocity relative to the target, so steady movement
## causes no lag; only accelerations (steps, landings, turns, stops) make it bounce.

var stiffness: float
var damping: float
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var vertical := false     # true = it can only move straight up and down (world Y); it never lags sideways
var limit := 0.0          # > 0 = it is stopped (not just drawn) at this distance from its target, so it cannot wind up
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
	if vertical:
		pos.x = target.x
		pos.z = target.z
		vel.x = target_vel.x
		vel.z = target_vel.z
	if limit > 0.0:
		var off: Vector3 = pos - target
		if off.length() > limit:
			# against the stop: held there, and it keeps none of the speed that was carrying it past
			var n: Vector3 = off.normalized()
			pos = target + n * limit
			var out: float = (vel - target_vel).dot(n)
			if out > 0.0:
				vel -= n * out
	return pos - target
