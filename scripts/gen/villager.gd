class_name Villager
extends StaticBody3D
## A small, round townsperson built from a handful of shapes. Turns to face Amber and talks.
## look: robe, hair, skin (Colors), hat ("", "straw", "crest"), beard (bool), staff (bool), scale (float)

var lines: Array
var _line := 0
var _body: Node3D
var _head: Node3D
var _t := 0.0
var _rest_yaw := 0.0


func _init(look: Dictionary = {}, p_lines: Array = []) -> void:
	lines = p_lines
	_t = randf() * 10.0
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 18
	ball.rings = 9
	var robe: Color = look.get("robe", Color(0.30, 0.50, 0.65))
	var skin: Color = look.get("skin", Color(0.98, 0.76, 0.62))
	var hair: Color = look.get("hair", Color(0.45, 0.25, 0.12))
	var m_robe := Mats.toon(robe, {"color2": robe.darkened(0.3), "gradient": 1.0, "outline": 0.012})
	var m_skin := Mats.toon(skin, {"outline": 0.01, "shade_soft": 0.4})
	var m_hair := Mats.toon(hair, {"outline": 0.012})
	var m_dark := Mats.toon(Color(0.12, 0.06, 0.06), {"outline": 0.0})
	var m_gold := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "outline": 0.008})
	_body = Node3D.new()
	_body.scale = Vector3.ONE * float(look.get("scale", 1.0))
	add_child(_body)
	_p(_body, MeshKit.column([[0.0, 0.26, 0.22], [0.06, 0.33, 0.28], [0.55, 0.25, 0.21], [0.88, 0.18, 0.15], [0.98, 0.09, 0.09]], 16), m_robe)
	_p(_body, MeshKit.ring(0.235, 0.20, Vector2(0.03, 0.02), 20), m_gold, Vector3(0, 0.62, 0))
	for sx: float in [1.0, -1.0]:
		_p(_body, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.17, 0.90, 0), Vector3(sx * 0.27, 0.72, 0.03), Vector3(sx * 0.25, 0.52, 0.10)]), [0.07, 0.06, 0.05], 8), m_robe)
		_p(_body, ball, m_skin, Vector3(sx * 0.25, 0.49, 0.11), Vector3(0.055, 0.06, 0.055))
		_p(_body, ball, m_dark, Vector3(sx * 0.12, 0.03, 0.08), Vector3(0.09, 0.05, 0.13))
	_head = Node3D.new()
	_head.position = Vector3(0, 1.16, 0)
	_body.add_child(_head)
	_p(_head, ball, m_skin, Vector3.ZERO, Vector3(0.20, 0.19, 0.19))
	_p(_head, MeshKit.blob(int(hair.r * 100.0), 0.14, 1.6), m_hair, Vector3(0, 0.05, -0.03), Vector3(0.215, 0.19, 0.21))
	for sx: float in [1.0, -1.0]:
		_p(_head, ball, m_dark, Vector3(sx * 0.075, 0.0, 0.172), Vector3(0.026, 0.036, 0.016))
		_p(_head, ball, Mats.toon(Color.WHITE, {"outline": 0.0, "emission": Color(0.5, 0.5, 0.5)}), Vector3(sx * 0.082, 0.012, 0.186), Vector3(0.008, 0.008, 0.005))
		_p(_head, ball, Mats.toon(Color(1.0, 0.6, 0.55), {"outline": 0.0, "rim": 0.0}), Vector3(sx * 0.12, -0.05, 0.14), Vector3(0.035, 0.022, 0.02))
	_p(_head, ball, m_skin, Vector3(0, -0.03, 0.19), Vector3(0.022, 0.02, 0.02))
	if look.get("beard", false):
		_p(_head, MeshKit.blob(3, 0.18, 1.8), Mats.toon(Color(0.95, 0.94, 0.90), {"outline": 0.012}), Vector3(0, -0.20, 0.10), Vector3(0.15, 0.24, 0.11))
	match look.get("hat", ""):
		"straw":
			_p(_head, MeshKit.column([[0.10, 0.36, 0.36], [0.14, 0.20, 0.20], [0.30, 0.03, 0.03]], 16), Mats.toon(Color(0.86, 0.72, 0.40), {"outline": 0.012, "grain": 0.3, "grain_scale": 14.0}))
		"crest":
			var m_f := Mats.flame(Color(0.9, 0.2, 0.04), Color(1.0, 0.8, 0.25), 1.2, 0.006)
			for k in 5:
				var a: float = (k - 2) * 0.32
				var tip := Vector3(sin(a) * 0.30, 0.42 - absf(a) * 0.12, -0.10)
				_p(_head, MeshKit.tube(MeshKit.bezier(Vector3(0, 0.12, 0), tip * 0.4 + Vector3(0, 0.12, 0), tip * 0.8, tip, 6), MeshKit.taper(7, Vector2(0.02, 0.01), Vector2(0.06, 0.012), 0.5), 6, Vector3.BACK), m_f)
	if look.get("staff", false):
		_p(_body, MeshKit.column([[0.0, 0.03, 0.03], [1.65, 0.025, 0.025]], 8), Mats.toon(Color(0.42, 0.27, 0.16), {"outline": 0.01}), Vector3(-0.30, 0, 0.14))
		_p(_body, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.15), Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(2.0, 0.8, 0.1), "outline": 0.006}), Vector3(-0.30, 1.75, 0.14), Vector3(0.14, 0.14, 0.14))
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.36
	cyl.height = 1.4
	cs.shape = cyl
	cs.position.y = 0.7
	add_child(cs)
	if not lines.is_empty():
		var it := Interactable.new("Talk", 2.4, _talk)
		it.position = Vector3(0, 1.0, 0)
		add_child(it)


func _p(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)


func _ready() -> void:
	_rest_yaw = rotation.y


func _talk() -> void:
	var entry: Variant = lines[_line]
	_line = mini(_line + 1, lines.size() - 1)
	# a line may be plain text, or a Callable that returns the text (so it can react to progress)
	GameState.show_message(entry.call() if entry is Callable else str(entry))


func _process(delta: float) -> void:
	_t += delta
	_body.position.y = sin(_t * 2.2) * 0.012
	_head.rotation.z = sin(_t * 0.9) * 0.05
	var amber: Node3D = get_tree().get_first_node_in_group("player")
	var want: float = _rest_yaw
	if amber and amber.global_position.distance_to(global_position) < 5.5:
		var to: Vector3 = amber.global_position - global_position
		want = atan2(to.x, to.z)
	rotation.y = lerp_angle(rotation.y, want, 1.0 - exp(-5.0 * delta))
