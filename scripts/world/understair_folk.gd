class_name UnderStairFolk
extends Node3D
## The people under the city, as they were: each is a shape you could tell across a dark room. They stand in the
## chapel's procession, lie as bones in their niches (Remains.of(UnderStairFolk.new("baker"))), and hold up statues.
##   kinds: porter, baker, widow, child, ringer, ferryman, bearer, dog, girl (the one with the lamp)

const TALL := {"porter": 1.75, "baker": 1.7, "widow": 1.65, "child": 1.05, "ringer": 1.85, "ferryman": 1.8, "bearer": 1.9, "dog": 0.7, "girl": 1.7}

var kind := ""
var _m: Dictionary = {}
var arms: Array[Node3D] = []
var head: Node3D
var empty := false            # nothing in the hand


func _init(p_kind: String = "porter", grey: float = 0.55, p_empty: bool = false) -> void:
	kind = p_kind
	empty = p_empty
	if kind == "dog":
		_dog(grey)
		return
	var h: float = float(TALL.get(kind, 1.7)) / 1.7
	var coat: Color = {"porter": Color(0.34, 0.26, 0.38), "baker": Color(0.62, 0.40, 0.24), "widow": Color(0.16, 0.14, 0.22), "child": Color(0.62, 0.30, 0.22), "ringer": Color(0.20, 0.26, 0.42), "ferryman": Color(0.18, 0.36, 0.32), "bearer": Color(0.24, 0.23, 0.28), "girl": Color(0.22, 0.24, 0.42)}.get(kind, Color(0.4, 0.4, 0.4))
	var cloth := _toon("coat", coat, grey)
	var dark := _toon("dark", coat.darkened(0.45), grey)
	var face := _toon("face", Color(0.76, 0.70, 0.66), grey)
	var trim := _toon("trim", Color(0.80, 0.62, 0.30), grey * 0.4)
	var wide: float = {"baker": 1.35, "widow": 1.05, "child": 0.95, "bearer": 1.15}.get(kind, 1.0)
	# boots and legs, seen where the coat stops short
	for sx: float in [-1.0, 1.0]:
		_p(self, MeshKit.column([[0.0, 0.075, 0.13], [0.10, 0.075, 0.12], [0.16, 0.06, 0.07], [0.62, 0.08, 0.08]], 10), dark, Vector3(sx * 0.10, 0, 0.02) * h, Vector3.ONE * h)
	var hem: float = {"widow": 0.03, "child": 0.36, "baker": 0.30, "girl": 0.16, "ringer": 0.18}.get(kind, 0.26)
	_p(self, MeshKit.column([[hem, 0.31 * wide, 0.27 * wide], [hem + 0.03, 0.29 * wide, 0.25 * wide], [0.62, 0.21 * wide, 0.18 * wide], [0.88, 0.18 * wide, 0.15 * wide], [1.10, 0.22 * wide, 0.16 * wide], [1.30, 0.20 * wide, 0.14 * wide], [1.38, 0.08, 0.08]], 16), cloth, Vector3.ZERO, Vector3.ONE * h)
	_p(self, MeshKit.ring(0.195 * wide, 0.165 * wide, Vector2(0.022, 0.035), 20, 6), trim, Vector3(0, 0.86, 0) * h, Vector3.ONE * h)
	for k in 4:
		_p(self, WorldProps.ball(), trim, Vector3(0, 0.98 + k * 0.09, (0.155 + 0.004 * k) * wide) * h, Vector3.ONE * 0.017 * h)
	head = Node3D.new()
	head.position.y = 1.40 * h
	add_child(head)
	_p(head, MeshKit.column([[-0.06, 0.055, 0.055], [0.04, 0.06, 0.06]], 8), face, Vector3.ZERO, Vector3.ONE * h)
	_p(head, WorldProps.ball(), face, Vector3(0, 0.14, 0.01) * h, Vector3(0.112, 0.135, 0.12) * h * (1.15 if kind == "child" else 1.0))
	_p(head, WorldProps.ball(), face, Vector3(0, 0.12, 0.125) * h, Vector3(0.020, 0.028, 0.026) * h)
	for sx: float in [-1.0, 1.0]:
		# asleep, or very nearly: two closed lids
		_p(head, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.022, 0.150, 0.118), Vector3(sx * 0.046, 0.140, 0.120), Vector3(sx * 0.072, 0.150, 0.104)]), [0.004, 0.007, 0.004], 5), dark, Vector3.ZERO, Vector3.ONE * h)
	for sx: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(sx * 0.205 * wide, 1.24, 0) * h
		add_child(arm)
		arms.append(arm)
		var hand := Vector3(sx * 0.05, -0.50, 0.12)
		if kind == "girl" and sx > 0.0:
			hand = Vector3(0.16, 0.50, 0.10)
		elif kind == "bearer":
			hand = Vector3(sx * 0.02, 0.24, 0.16)
		elif kind in ["baker", "ferryman"] and sx > 0.0:
			hand = Vector3(0.10, -0.18, 0.28)
		var elbow: Vector3 = hand * 0.5 + Vector3(sx * 0.08, -0.05, -0.03)
		_p(arm, MeshKit.tube(PackedVector3Array([Vector3.ZERO, elbow, hand]), [0.062, 0.055, 0.045], 9), cloth, Vector3.ZERO, Vector3.ONE * h)
		_p(arm, WorldProps.ball(), face, hand * h, Vector3(0.045, 0.055, 0.045) * h)
		if sx > 0.0 and not empty:
			_held(arm, hand * h, h, trim, dark, face)
	_hat(h, cloth, dark, trim, face)


func _toon(id: String, c: Color, grey: float) -> ShaderMaterial:
	if not _m.has(id):
		var g: float = c.get_luminance() * 0.8 + 0.10
		var d: Color = c.lerp(Color(g, g, g * 1.06), grey)
		_m[id] = Mats.toon(d, {"color2": d.lightened(0.18), "gradient": 1.0, "outline": 0.010, "grain": 0.35, "grain_scale": 7.0, "shade_soft": 0.12})
	return _m[id]


func _p(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return WorldProps.part(parent, mesh, mat, pos, scl, rot)


func _held(arm: Node3D, at: Vector3, h: float, trim: Material, dark: Material, pale: Material) -> void:
	match kind:
		"baker":       # the peel, for getting loaves out of an oven
			_p(arm, MeshKit.tube(PackedVector3Array([Vector3(0, -1.0, 0), Vector3(0, 1.0, 0)]), [0.022, 0.022], 7), dark, at)
			_p(arm, MeshKit.round_box(Vector3(0.30, 0.42, 0.03), 0.03, 0.01), pale, at + Vector3(0, 1.18, 0))
		"ferryman":
			_p(arm, MeshKit.tube(PackedVector3Array([Vector3(0, -1.0, 0), Vector3(0.02, 0.2, 0), Vector3(0, 1.35, 0)]), [0.024, 0.028, 0.02], 7), dark, at)
			_p(arm, MeshKit.tube(PackedVector3Array([Vector3(0, 1.25, 0), Vector3(0.12, 1.38, 0), Vector3(0.08, 1.52, 0)]), [0.02, 0.02, 0.006], 6), trim, at)
		"child":       # a hoop
			_p(arm, MeshKit.ring(0.30, 0.30, Vector2(0.016, 0.016), 24, 6), trim, at + Vector3(0.05, -0.02, 0.10), Vector3.ONE, Vector3(0, 0, PI * 0.5))
		"ringer":
			_p(arm, MeshKit.column([[-0.16, 0.095, 0.095], [-0.12, 0.08, 0.08], [-0.02, 0.05, 0.05], [0.0, 0.02, 0.02], [0.12, 0.018, 0.018]], 12), trim, at + Vector3(0, -0.06, 0.03))
		"girl":
			_p(arm, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2), Mats.toon(Color(1.0, 0.7, 0.3), {"emission": Color(1.4, 0.7, 0.2), "outline": 0.0}), at + Vector3(0, 0.14, 0), Vector3.ONE * 0.16)
			_p(arm, MeshKit.ring(0.09, 0.09, Vector2(0.012, 0.012), 14, 5), trim, at + Vector3(0, 0.05, 0))
		"porter":
			_p(arm, MeshKit.ring(0.10, 0.10, Vector2(0.012, 0.012), 16, 5), trim, at + Vector3(0, -0.10, 0.02), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
			for k in 3:
				_p(arm, MeshKit.round_box(Vector3(0.025, 0.16, 0.015), 0.005), trim, at + Vector3(-0.05 + k * 0.05, -0.26, 0.03), Vector3.ONE, Vector3(0, 0, (k - 1) * 0.25))


func _hat(h: float, cloth: Material, dark: Material, trim: Material, face: Material) -> void:
	match kind:
		"baker":
			_p(head, MeshKit.column([[0.18, 0.115, 0.12], [0.26, 0.115, 0.12], [0.30, 0.17, 0.17], [0.40, 0.19, 0.19], [0.47, 0.12, 0.12], [0.49, 0.02, 0.02]], 14), face, Vector3.ZERO, Vector3.ONE * h)
			_p(self, MeshKit.shield_face(0.24, 0.10, 0.62, 0.05), face, Vector3(0, 0.92, 0.215) * h)
		"widow":
			_p(head, MeshKit.column([[-0.42, 0.27, 0.23], [-0.2, 0.22, 0.19], [0.10, 0.145, 0.15], [0.24, 0.125, 0.14], [0.31, 0.05, 0.06]], 16, false), cloth, Vector3(0, 0, -0.055) * h, Vector3.ONE * h)
			_p(head, MeshKit.ring(0.132, 0.145, Vector2(0.012, 0.02), 20, 5), trim, Vector3(0, 0.215, -0.01) * h, Vector3.ONE * h)
		"child":
			_p(head, MeshKit.column([[0.17, 0.145, 0.15], [0.22, 0.14, 0.145], [0.29, 0.09, 0.09], [0.31, 0.01, 0.01]], 12), dark, Vector3.ZERO, Vector3.ONE * h)
			_p(head, WorldProps.ball(), trim, Vector3(0, 0.33, 0) * h, Vector3.ONE * 0.04)
		"ringer":
			_p(head, MeshKit.column([[0.20, 0.20, 0.22], [0.22, 0.20, 0.22], [0.225, 0.12, 0.13], [0.42, 0.11, 0.12], [0.43, 0.01, 0.01]], 16), dark, Vector3.ZERO, Vector3.ONE * h)
			_p(head, MeshKit.ring(0.122, 0.132, Vector2(0.01, 0.02), 18, 5), trim, Vector3(0, 0.25, 0) * h, Vector3.ONE * h)
			for sx: float in [-1.0, 1.0]:
				_p(head, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.02, 0.085, 0.13), Vector3(sx * 0.09, 0.07, 0.12), Vector3(sx * 0.14, 0.10, 0.09)]), [0.022, 0.018, 0.004], 6), face, Vector3.ZERO, Vector3.ONE * h)
		"ferryman":
			_p(head, MeshKit.column([[0.16, 0.27, 0.27], [0.18, 0.27, 0.27], [0.25, 0.15, 0.15], [0.36, 0.03, 0.03]], 14), dark, Vector3.ZERO, Vector3.ONE * h)
			_p(head, MeshKit.tube(PackedVector3Array([Vector3(0, 0.06, 0.10), Vector3(0, -0.10, 0.13), Vector3(0.02, -0.30, 0.12)]), [0.06, 0.055, 0.01], 8), face, Vector3.ZERO, Vector3.ONE * h)
		"girl":
			var hair := Mats.toon(Color(0.86, 0.26, 0.08), {"color2": Color(1.0, 0.55, 0.15), "gradient": 1.0, "outline": 0.008})
			for k in 7:
				var a: float = (k - 3) * 0.42
				_p(head, MeshKit.tube(MeshKit.bezier(Vector3(sin(a) * 0.08, 0.22, -0.02), Vector3(sin(a) * 0.17, 0.30, -0.12), Vector3(sin(a) * 0.24, 0.10, -0.22), Vector3(sin(a) * 0.30, -0.16 + 0.10 * (k % 2), -0.20), 6), MeshKit.taper(7, Vector2(0.04, 0.04), Vector2(0.075, 0.05), 0.4), 7), hair, Vector3.ZERO)
			_p(head, WorldProps.ball(), hair, Vector3(0, 0.19, -0.02), Vector3(0.125, 0.115, 0.13))
		_:
			_p(head, MeshKit.column([[0.18, 0.128, 0.135], [0.24, 0.13, 0.14], [0.30, 0.10, 0.11], [0.32, 0.01, 0.01]], 12), dark, Vector3.ZERO, Vector3.ONE * h)
			_p(head, MeshKit.shield_face(0.11, 0.03, 0.09, 0.02), dark, Vector3(0, 0.20, 0.14), Vector3.ONE, Vector3(-1.2, 0, 0))


## A long low dog with a grey muzzle, who has been told to stay.
func _dog(grey: float) -> void:
	var fur := _toon("fur", Color(0.52, 0.34, 0.20), grey)
	var pale := _toon("pale", Color(0.86, 0.78, 0.64), grey)
	var dark := _toon("dark", Color(0.18, 0.12, 0.10), grey)
	_p(self, MeshKit.tube(PackedVector3Array([Vector3(0, 0.36, -0.36), Vector3(0, 0.39, -0.12), Vector3(0, 0.38, 0.14), Vector3(0, 0.44, 0.32)]), [0.10, 0.135, 0.15, 0.10], 12), fur, Vector3.ZERO)
	for e: Array in [[-0.08, 0.22], [0.08, 0.22], [-0.08, -0.28], [0.08, -0.28]]:
		_p(self, MeshKit.tube(PackedVector3Array([Vector3(e[0], 0.34, e[1]), Vector3(float(e[0]) * 1.1, 0.17, float(e[1]) - 0.03), Vector3(float(e[0]) * 1.1, 0.03, e[1])]), [0.065, 0.045, 0.04], 8), fur, Vector3.ZERO)
		_p(self, WorldProps.ball(), pale, Vector3(float(e[0]) * 1.1, 0.03, float(e[1]) + 0.03), Vector3(0.048, 0.03, 0.07))
	head = Node3D.new()
	head.position = Vector3(0, 0.52, 0.38)
	add_child(head)
	_p(head, WorldProps.ball(), fur, Vector3(0, 0.03, 0.02), Vector3(0.105, 0.10, 0.12))
	_p(head, MeshKit.tube(PackedVector3Array([Vector3(0, 0.0, 0.08), Vector3(0, -0.02, 0.20), Vector3(0, -0.03, 0.27)]), [0.068, 0.052, 0.036], 10), pale, Vector3.ZERO)
	_p(head, WorldProps.ball(), dark, Vector3(0, 0.0, 0.295), Vector3(0.026, 0.020, 0.018))
	for sx: float in [-1.0, 1.0]:
		_p(head, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.07, 0.09, 0.0), Vector3(sx * 0.13, 0.05, 0.02), Vector3(sx * 0.14, -0.09, 0.05)]), [Vector2(0.03, 0.02), Vector2(0.055, 0.018), Vector2(0.03, 0.01)], 7), dark, Vector3.ZERO)
		_p(head, WorldProps.ball(), dark, Vector3(sx * 0.045, 0.055, 0.115), Vector3(0.014, 0.010, 0.010))
	_p(self, MeshKit.tube(MeshKit.bezier(Vector3(0, 0.40, -0.40), Vector3(0, 0.46, -0.52), Vector3(0.03, 0.60, -0.56), Vector3(0.05, 0.70, -0.50), 6), [0.035, 0.034, 0.03, 0.026, 0.02, 0.014, 0.006], 7), fur, Vector3.ZERO)
	_p(self, MeshKit.ring(0.115, 0.105, Vector2(0.014, 0.02), 16, 5), _toon("collar", Color(0.75, 0.16, 0.10), 0.0), Vector3(0, 0.455, 0.31), Vector3.ONE, Vector3(0.9, 0, 0))
