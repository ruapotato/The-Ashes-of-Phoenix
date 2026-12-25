class_name WorldRings
extends Node3D
## The Kite Hill run: a string of hoops hung in the air. Glide through every one, in order, before time is up.

signal finished(won: bool)

var points: Array[Vector3] = []
var time_limit := 40.0
var running := false
var next := 0
var time_left := 0.0
var best := 0.0
var _hoops: Array[MeshInstance3D] = []
var _idle: ShaderMaterial
var _live: ShaderMaterial
var _done: ShaderMaterial


func _init(p_points: Array[Vector3], p_time: float = 40.0) -> void:
	points = p_points
	time_limit = p_time
	_idle = Mats.toon(Color(0.80, 0.62, 0.30), {"outline": 0.01, "emission": Color(0.15, 0.1, 0.02)})
	_live = Mats.toon(Color(1.0, 0.80, 0.25), {"outline": 0.0, "emission": Color(2.6, 1.6, 0.3)})
	_done = Mats.toon(Color(0.45, 0.80, 0.40), {"outline": 0.0, "emission": Color(0.3, 0.9, 0.3)})
	var hoop: Mesh = MeshKit.ring(1.9, 1.9, Vector2(0.11, 0.11), 28, 6)
	for i in points.size():
		var h := WorldProps.part(self, hoop, _idle, points[i])
		var ahead: Vector3 = (points[i + 1] - points[i]) if i < points.size() - 1 else (points[i] - points[i - 1])
		h.rotation = Vector3(PI / 2.0, atan2(ahead.x, ahead.z), 0)
		h.rotation_order = EULER_ORDER_YXZ
		_hoops.append(h)
		# a kite-string down to a peg, so the hoops read as tethered kites
		var ribbon := WorldSway.new()
		ribbon.position = points[i] + Vector3(0, -1.9, 0)
		ribbon.amount = 0.3
		add_child(ribbon)
		WorldProps.part(ribbon, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.1, -0.7, 0), Vector3(-0.1, -1.5, 0)]), [Vector2(0.01, 0.10), Vector2(0.01, 0.08), Vector2(0.01, 0.01)], 5, Vector3.RIGHT), WorldProps.cloth([Color(0.85, 0.25, 0.2), Color(0.25, 0.5, 0.8), Color(0.95, 0.8, 0.3)][i % 3]))


func start() -> void:
	running = true
	next = 0
	time_left = time_limit
	for h in _hoops:
		h.material_override = _idle
	_hoops[0].material_override = _live
	Sfx.play("ring", -10.0, 0.8)


func stop(won: bool) -> void:
	running = false
	GameState.set_banner("")
	for h in _hoops:
		h.material_override = _idle
	finished.emit(won)


func _physics_process(delta: float) -> void:
	if not running:
		return
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	if GameState.message_text == "":
		time_left -= delta
	GameState.set_banner("Kite Hill run   ring %d of %d   %.1f s" % [next + 1, points.size(), maxf(0.0, time_left)])
	if (ember.global_position + Vector3(0, 0.9, 0)).distance_to(points[next]) < 2.1:
		_hoops[next].material_override = _done
		Sfx.play("ring", -8.0, 1.0 + next * 0.06)
		next += 1
		if next >= points.size():
			best = time_limit - time_left
			stop(true)
			return
		_hoops[next].material_override = _live
	if time_left <= 0.0:
		stop(false)
