class_name PhoenixModel
extends Node3D
## A true phoenix: the small, plump, proud firebirds that roam the world.
## Faces +Z, feet at y = 0, roughly 0.6 m tall.

var head: Node3D
var wings: Array[Node3D] = []
var tail: Array[Node3D] = []
var legs: Array[Node3D] = []
var body: Node3D
var eyes: Array[MeshInstance3D] = []     # the dark of each eye, and its glint
var _eye_scale: Array[Vector3] = []
var _time := 0.0
var _phase := 0.0


func _init() -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 20
	ball.rings = 10
	var m_body := Mats.toon(Color(0.90, 0.16, 0.04), {"color2": Color(1.0, 0.70, 0.18), "gradient": 1.0, "grad_pow": 1.6, "rim": 0.5, "rim_color": Color(1.0, 0.7, 0.3), "emission": Color(0.18, 0.04, 0.0)})
	var m_gold := Mats.toon(Color(1.0, 0.72, 0.15), {"spec": 0.6})
	var m_flame := Mats.flame(Color(0.92, 0.14, 0.03), Color(1.0, 0.75, 0.15), 1.5, 0.005)
	var m_dark := Mats.toon(Color(0.08, 0.03, 0.03), {"outline": 0.0})
	var m_white := Mats.toon(Color(1, 1, 1), {"outline": 0.0, "emission": Color(0.6, 0.6, 0.6)})

	body = Node3D.new()
	body.position.y = 0.30
	add_child(body)
	_part(body, ball, m_body, Vector3.ZERO, Vector3(0.19, 0.18, 0.23), Vector3(-0.25, 0, 0))
	# chest fluff
	_part(body, ball, m_body, Vector3(0, -0.01, 0.10), Vector3(0.15, 0.15, 0.14))

	head = Node3D.new()
	head.position = Vector3(0, 0.20, 0.15)
	body.add_child(head)
	_part(head, ball, m_body, Vector3.ZERO, Vector3(0.105, 0.10, 0.105))
	# beak
	var beak := MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.008, 0.05), Vector3(0, -0.03, 0.085)]), [Vector2(0.034, 0.028), Vector2(0.022, 0.018), 0.002], 8)
	_part(head, beak, m_gold, Vector3(0, -0.012, 0.085))
	for sx: float in [1.0, -1.0]:
		eyes.append(_part(head, ball, m_dark, Vector3(sx * 0.072, 0.02, 0.062), Vector3(0.022, 0.026, 0.022)))
		eyes.append(_part(head, ball, m_white, Vector3(sx * 0.082, 0.032, 0.072), Vector3(0.008, 0.008, 0.008)))
	for e in eyes:
		_eye_scale.append(e.scale)
	# flame crest
	for k in 3:
		var a: float = (k - 1) * 0.5
		var pts := MeshKit.bezier(Vector3.ZERO, Vector3(0, 0.07, -0.01), Vector3(0, 0.13, -0.05), Vector3(0, 0.17 - absf(a) * 0.08, -0.12), 7)
		var c := _part(head, MeshKit.tube(pts, MeshKit.taper(8, Vector2(0.012, 0.008), Vector2(0.03, 0.012), 0.4), 8), m_flame, Vector3(0, 0.08, 0.02 - k * 0.03))
		c.rotation.x = (k - 1) * 0.35

	# wings
	for sx: float in [1.0, -1.0]:
		var w := Node3D.new()
		w.position = Vector3(sx * 0.17, 0.05, 0.02)
		body.add_child(w)
		wings.append(w)
		_part(w, ball, m_body, Vector3(sx * 0.01, -0.05, -0.05), Vector3(0.035, 0.12, 0.17), Vector3(-0.5, 0, 0))
		for k in 3:
			var pts := MeshKit.bezier(Vector3.ZERO, Vector3(0, -0.03, -0.08), Vector3(0, -0.07, -0.15), Vector3(0, -0.07 - k * 0.03, -0.24 + k * 0.03), 6)
			_part(w, MeshKit.tube(pts, MeshKit.taper(7, Vector2(0.008, 0.02), Vector2(0.01, 0.04), 0.5), 8), m_flame, Vector3(sx * 0.025, -0.02 - k * 0.03, -0.06))

	# tail of flame plumes
	for k in 5:
		var a: float = (k - 2) * 0.32
		var piv := Node3D.new()
		piv.position = Vector3(0, 0.07, -0.19)
		piv.rotation.y = a
		body.add_child(piv)
		tail.append(piv)
		var length: float = 0.42 - absf(k - 2) * 0.06
		var pts := MeshKit.bezier(Vector3.ZERO, Vector3(0, 0.16, -0.10), Vector3(0, 0.30, -length * 0.8), Vector3(0, 0.16, -length * 1.35), 10)
		_part(piv, MeshKit.tube(pts, MeshKit.taper(11, Vector2(0.014, 0.008), Vector2(0.042, 0.010), 0.6), 8), m_flame)

	# legs
	for sx: float in [1.0, -1.0]:
		var l := Node3D.new()
		l.position = Vector3(sx * 0.075, 0.16, 0.0)
		add_child(l)
		legs.append(l)
		_part(l, MeshKit.column([[0.0, 0.016, 0.016], [-0.14, 0.012, 0.012]], 6), m_gold)
		for t in 3:
			var ta: float = (t - 1) * 0.6
			var toe := MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(sin(ta) * 0.07, 0, cos(ta) * 0.07)]), [0.011, 0.004], 6, Vector3.UP)
			_part(l, toe, m_gold, Vector3(0, -0.145, 0))


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, scl := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func animate(delta: float, speed: float, flap: float = 0.0) -> void:
	_time += delta
	var walk: float = clampf(speed / 1.2, 0.0, 1.5)
	_phase += delta * 14.0 * walk
	var s: float = sin(_phase)
	body.position.y = 0.30 + absf(s) * 0.02 * walk + sin(_time * 2.5) * 0.004
	body.rotation.z = s * 0.06 * walk
	head.position.z = 0.15 + sin(_phase * 2.0) * 0.025 * walk
	head.rotation.y = sin(_time * 0.9) * 0.35 * (1.0 - minf(walk, 1.0))
	head.rotation.x = maxf(0.0, sin(_time * 0.6 + 1.0) - 0.8) * 3.0 * (1.0 - minf(walk, 1.0))
	legs[0].rotation.x = -s * 0.7 * walk
	legs[1].rotation.x = s * 0.7 * walk
	var f: float = sin(_time * 30.0) * flap
	wings[0].rotation.z = 0.05 + (0.9 + f * 0.8) * flap
	wings[1].rotation.z = -0.05 - (0.9 + f * 0.8) * flap
	for i in tail.size():
		tail[i].rotation.x = sin(_time * 2.2 + i * 0.9) * 0.08


## Settles the bird down asleep (k = 1) or not at all (0), over whatever animate() just posed: sunk onto its belly with
## its legs tucked away, head drawn down into its feathers and turned aside, eyes shut. Call it after animate().
func rest(k: float) -> void:
	body.position.y -= 0.125 * k
	body.rotation.x = 0.10 * k
	head.position.y = 0.20 - 0.065 * k
	head.position.z -= 0.055 * k
	head.rotation.x = lerpf(head.rotation.x, 0.42, k)
	head.rotation.y = lerpf(head.rotation.y, 0.55, k)
	for l in legs:
		l.scale = Vector3(1.0, maxf(1.0 - 0.9 * k, 0.05), 1.0)
		l.position.y = 0.16 - 0.06 * k
	for i in eyes.size():
		eyes[i].scale = Vector3(_eye_scale[i].x, _eye_scale[i].y * (1.0 - 0.88 * k), _eye_scale[i].z)
	for i in tail.size():
		tail[i].rotation.x -= 0.35 * k
