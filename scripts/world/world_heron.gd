class_name WorldHeron
extends Node3D
## The heron of Heron's Watch. Stands very still on its perch; lifts off and circles when Ember climbs close,
## and comes back when she has gone.

var perch := Vector3.ZERO
var centre := Vector3.ZERO       # what it circles
var radius := 26.0
var flying := false
var _t := 0.0
var _neck: Node3D
var _wings: Array[Node3D] = []
var _blend := 0.0                # 0 on the perch, 1 circling
var _ang := 0.0


func _init() -> void:
	var grey := Mats.toon(Color(0.62, 0.68, 0.76), {"color2": Color(0.90, 0.92, 0.95), "gradient": 1.0, "outline": 0.012})
	var dark := Mats.toon(Color(0.20, 0.24, 0.32), {"outline": 0.01})
	var beak := Mats.toon(Color(0.95, 0.70, 0.20), {"outline": 0.008})
	WorldProps.part(self, WorldProps.ball(), grey, Vector3(0, 0.95, 0), Vector3(0.20, 0.24, 0.40), Vector3(-0.35, 0, 0))
	for sx: float in [1.0, -1.0]:
		WorldProps.part(self, MeshKit.column([[0.0, 0.018, 0.018], [0.8, 0.022, 0.022]], 5), beak, Vector3(sx * 0.07, 0, 0.02))
		var w := Node3D.new()
		w.position = Vector3(sx * 0.14, 1.05, 0.0)
		w.scale.x = sx
		add_child(w)
		_wings.append(w)
		WorldProps.part(w, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0.05), Vector3(0.6, 0.05, 0), Vector3(1.3, 0, -0.15)]), [Vector2(0.3, 0.02), Vector2(0.28, 0.02), Vector2(0.04, 0.01)], 6, Vector3.BACK), dark)
	_neck = Node3D.new()
	_neck.position = Vector3(0, 1.1, 0.25)
	add_child(_neck)
	WorldProps.part(_neck, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0, 0.3, 0.18), Vector3(0, 0.45, -0.08), Vector3(0, 0.72, 0.06), 7), [0.07, 0.055, 0.05, 0.045, 0.045, 0.05, 0.06, 0.07], 8), grey)
	WorldProps.part(_neck, WorldProps.ball(), grey, Vector3(0, 0.74, 0.10), Vector3(0.07, 0.065, 0.10))
	WorldProps.part(_neck, MeshKit.column([[0.0, 0.03, 0.025], [0.34, 0.004, 0.004]], 5), beak, Vector3(0, 0.73, 0.18), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	WorldProps.part(_neck, MeshKit.column([[0.0, 0.015, 0.015], [0.3, 0.003, 0.003]], 4), dark, Vector3(0, 0.78, 0.04), Vector3.ONE, Vector3(-2.0, 0, 0))
	for sx: float in [1.0, -1.0]:
		WorldProps.part(_neck, WorldProps.ball(), dark, Vector3(sx * 0.05, 0.76, 0.14), Vector3.ONE * 0.014)


func _ready() -> void:
	perch = position
	rotation.y = atan2(centre.x - perch.x, centre.z - perch.z)


func _process(delta: float) -> void:
	_t += delta
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember:
		var d: float = ember.global_position.distance_to(perch)
		if d > 90.0 and not flying and _blend <= 0.0:
			return
		if not flying and d < 6.0:
			flying = true
			_ang = atan2(perch.x - centre.x, perch.z - centre.z)
			Sfx.play("swing", -12.0, 0.6)
		elif flying and d > 30.0 and _blend > 0.99:
			# only head home when the circle brings it round near the perch
			var here := centre + Vector3(sin(_ang), 0, cos(_ang)) * radius
			if Vector2(here.x - perch.x, here.z - perch.z).length() < radius * 0.5 + 6.0:
				flying = false
	_blend = move_toward(_blend, 1.0 if flying else 0.0, delta * 0.45)
	if _blend <= 0.0:
		position = perch
		_neck.rotation.x = sin(_t * 0.4) * 0.06
		_neck.rotation.y = sin(_t * 0.23) * 0.5
		for w in _wings:
			w.rotation = Vector3(0, 0, -1.35)
			w.scale.y = 1.0
		return
	_ang += delta * 0.32
	var circle: Vector3 = centre + Vector3(sin(_ang) * radius, 9.0 + sin(_t * 0.5) * 1.5, cos(_ang) * radius)
	var e: float = smoothstep(0.0, 1.0, _blend)
	var want: Vector3 = perch.lerp(circle, e) + Vector3(0, sin(e * PI) * 3.0, 0)
	var vel: Vector3 = want - position
	position = want
	if vel.length() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(vel.x, vel.z), 1.0 - exp(-4.0 * delta))
	_neck.rotation.x = 0.7 * e
	_neck.rotation.y = 0.0
	var flap: float = sin(_t * 5.0) * 0.5
	for w in _wings:
		w.rotation = Vector3(0, 0, lerpf(-1.35, flap, e))
