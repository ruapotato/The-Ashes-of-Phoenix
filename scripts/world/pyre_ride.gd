class_name PyreRide
extends Node3D
## Being carried: a bucket on a rope, or an ash-board down a gully. She is taken along a line of points, and whatever she
## rides in goes with her. She cannot fall off, and it always comes to an end.

signal arrived

var pts := PackedVector3Array()
var seconds := 10.0
var vessel: Node3D                       # goes where she goes (its origin at her feet)
var ease_ends := true
var tilts := false                       # lies to the slope (a board does; a bucket hangs level)
var going := false
var back := false                        # from the far end to the near one
var dust: CPUParticles3D
var _len := 0.0
var _s := 0.0
var _t := 0.0
var _hum := 0.0


func _init(line: PackedVector3Array, how_long: float, what: Node3D) -> void:
	pts = line
	seconds = how_long
	vessel = what
	for i in pts.size() - 1:
		_len += pts[i].distance_to(pts[i + 1])


func at(s: float) -> Vector3:
	for i in pts.size() - 1:
		var d: float = pts[i].distance_to(pts[i + 1])
		if s <= d or i == pts.size() - 2:
			return pts[i].lerp(pts[i + 1], clampf(s / d, 0.0, 1.0))
		s -= d
	return pts[0]


func start(backwards: bool = false) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if going or ember == null or ember.is_mounted() or ember.frozen:
		return
	going = true
	back = backwards
	_t = 0.0
	ember.frozen = true
	ember.velocity = Vector3.ZERO
	_place(ember, 0.0)
	if dust != null:
		PyreKit.wake(dust, true)


func _place(ember: EmberPlayer, f: float) -> void:
	var k: float = f
	if ease_ends:
		k = f * f * (3.0 - 2.0 * f)
	_s = _len * (1.0 - k if back else k)
	var p: Vector3 = at(_s)
	var way: Vector3 = at(minf(_len, _s + 0.7)) - at(maxf(0.0, _s - 0.7))
	if back:
		way = -way
	var yaw: float = atan2(way.x, way.z)
	ember.global_position = p + Vector3(0, 0.03, 0)
	ember.rotation.y = lerp_angle(ember.rotation.y, yaw + (0.9 if tilts else 0.0), 0.18)
	if vessel != null:
		vessel.global_position = p
		vessel.rotation = Vector3(-atan2(way.y, Vector2(way.x, way.z).length()) if tilts else 0.0, yaw, 0.0)


func _physics_process(delta: float) -> void:
	if not going:
		return
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	_t += delta
	_hum -= delta
	if _hum <= 0.0:
		_hum = 0.5
		Sfx.play("swing" if tilts else "stone", -20.0, 0.5 if tilts else 2.2)
	_place(ember, clampf(_t / seconds, 0.0, 1.0))
	if _t >= seconds:
		going = false
		ember.frozen = false
		ember.velocity = Vector3.ZERO
		if dust != null:
			PyreKit.wake(dust, false)
		arrived.emit()
