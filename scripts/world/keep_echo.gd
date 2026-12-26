class_name KeepEcho
extends Node3D
## Somebody the fire left standing: a shape of ash where a person was that evening, still saying the last
## ordinary thing they said. Not a ghost, and not a body. Nothing here can hurt her or be hurt.
##
## look: robe, apron, helm, hood, cap, bun, sit (bools), spear, broom, ladle, shears, pail (bools: in the right hand),
##       left / right (Vector3: where the hands are), lean (float), scale (float)

var who: String
var says: Callable                     # what happens when she listens
var inter: Interactable
var body: MeshInstance3D
var leading: KeepEcho = null
var sway := 1.0
var _t := 0.0
var _puff: CPUParticles3D

static var _mat: ShaderMaterial
static var _bodies: Dictionary = {}


func _init(p_who: String, look: Dictionary, p_says: Callable, prompt: String = "Listen") -> void:
	who = p_who
	says = p_says
	name = "Echo" + p_who
	add_to_group("keep_echo")
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/keep_ash.gdshader")
	body = MeshInstance3D.new()
	var key: String = str(look)
	if not _bodies.has(key):
		_bodies[key] = shape(look)
	body.mesh = _bodies[key]
	body.material_override = _mat
	body.scale = Vector3.ONE * float(look.get("scale", 1.0))
	add_child(body)
	inter = Interactable.new(prompt, 2.5, func() -> void: says.call())
	inter.position = Vector3(0, 1.0, 0)
	add_child(inter)
	_puff = FoeKit.motes(Color(0.72, 0.70, 0.70), 9, 0.35, 0.05, 2.6)
	_puff.position.y = 0.9
	_puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_puff.emission_sphere_radius = 0.35
	_puff.visibility_range_end = 45.0
	_puff.gravity = Vector3(0, 0.12, 0)
	add_child(_puff)
	_t = hash(p_who) % 100 * 0.1


static func shape(look: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball: SphereMesh = WorldProps.ball()
	var add := func(m: Mesh, at: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> void:
		st.append_from(m, 0, Transform3D(Basis.from_euler(rot) * Basis.from_scale(scl), at))
	var sit: bool = look.get("sit", false)
	var hip: float = 0.52 if sit else 0.88
	var lean: float = look.get("lean", 0.0)
	var chest := Vector3(0, hip + 0.40, lean * 0.40)
	var neck := Vector3(0, hip + 0.58, lean * 0.58)
	# trunk
	if look.get("robe", false):
		add.call(MeshKit.column([[0.0, 0.30, 0.26], [0.06, 0.34, 0.30], [hip * 0.6, 0.25, 0.21], [hip + 0.05, 0.16, 0.13]], 14))
	else:
		for sx: float in [-1.0, 1.0]:
			var knee := Vector3(sx * 0.13, 0.47, 0.42) if sit else Vector3(sx * 0.12, 0.46, 0.04)
			var foot := Vector3(sx * 0.13, 0.05, 0.40) if sit else Vector3(sx * 0.13, 0.05, -0.01)
			add.call(MeshKit.tube(PackedVector3Array([Vector3(sx * 0.09, hip, 0), knee, foot]), [0.105, 0.085, 0.065], 8))
			if not (sx < 0.0 and look.get("one_boot", false)):
				add.call(ball, foot + Vector3(0, 0.0, 0.07), Vector3(0.075, 0.06, 0.14))
				add.call(MeshKit.column([[0.0, 0.085, 0.085], [0.26, 0.10, 0.10]], 9), foot)
		add.call(MeshKit.column([[-0.28, 0.23, 0.18], [-0.05, 0.19, 0.15], [0.10, 0.17, 0.13]], 12), Vector3(0, hip, 0))      # the skirt of a jerkin
	add.call(MeshKit.tube(PackedVector3Array([Vector3(0, hip, 0), Vector3(0, hip + 0.22, lean * 0.2), chest, neck]), [Vector2(0.165, 0.125), Vector2(0.17, 0.13), Vector2(0.205, 0.135), Vector2(0.07, 0.07)], 12))
	add.call(MeshKit.ring(0.175, 0.14, Vector2(0.03, 0.025), 16, 5), Vector3(0, hip + 0.04, 0))
	# arms: shoulder, elbow, hand
	var hands: Array[Vector3] = [look.get("left", Vector3(0.27, hip - 0.05, 0.08)), look.get("right", Vector3(-0.27, hip - 0.05, 0.08))]
	for k in 2:
		var sx2: float = 1.0 if k == 0 else -1.0
		var sh := Vector3(sx2 * 0.20, hip + 0.46, lean * 0.46)
		var hand: Vector3 = hands[k]
		var elbow: Vector3 = (sh + hand) * 0.5 + Vector3(sx2 * 0.09, -0.08, -0.05)
		add.call(ball, sh, Vector3(0.09, 0.085, 0.085))
		add.call(MeshKit.tube(PackedVector3Array([sh, elbow, hand]), [0.072, 0.058, 0.045], 8))
		add.call(ball, hand, Vector3(0.055, 0.06, 0.055))
	# head
	var head: Vector3 = neck + Vector3(0, 0.16, 0.03 + lean * 0.1)
	add.call(ball, head, Vector3(0.115, 0.135, 0.125))
	add.call(ball, head + Vector3(0, -0.015, 0.12), Vector3(0.022, 0.03, 0.028))
	if look.get("helm", false):
		add.call(MeshKit.column([[-0.04, 0.215, 0.23], [0.0, 0.205, 0.22], [0.03, 0.14, 0.15], [0.11, 0.12, 0.13], [0.19, 0.03, 0.03]], 14), head + Vector3(0, 0.05, 0))
	elif look.get("hood", false):
		add.call(MeshKit.column([[-0.18, 0.20, 0.18], [-0.05, 0.15, 0.16], [0.08, 0.14, 0.155], [0.18, 0.04, 0.05]], 12), head + Vector3(0, 0.02, -0.04))
	elif look.get("cap", false):
		add.call(MeshKit.column([[0.0, 0.135, 0.145], [0.08, 0.16, 0.16], [0.15, 0.05, 0.05]], 12), head + Vector3(0, 0.05, -0.02))
	else:
		add.call(MeshKit.blob(17, 0.16, 1.7), head + Vector3(0, 0.045, -0.03), Vector3(0.135, 0.12, 0.135))
		if look.get("bun", false):
			add.call(ball, head + Vector3(0, 0.12, -0.12), Vector3(0.075, 0.07, 0.07))
	if look.get("apron", false):
		add.call(MeshKit.column([[-0.5, 0.20, 0.03], [0.0, 0.16, 0.03], [0.34, 0.11, 0.03]], 10), Vector3(0, hip, 0.17))
	var r: Vector3 = hands[1]
	if look.get("spear", false):
		add.call(MeshKit.column([[-r.y, 0.022, 0.022], [1.15, 0.02, 0.02]], 6), r)
		add.call(MeshKit.gem(4, 0.5, 2.2, 0.8, 0.05), r + Vector3(0, 1.25, 0), Vector3(0.11, 0.11, 0.05))
	if look.get("broom", false):
		add.call(MeshKit.tube(PackedVector3Array([r + Vector3(0.1, 0.55, -0.1), r, r + Vector3(-0.16, -r.y + 0.2, 0.2)]), [0.02, 0.02, 0.02], 6))
		add.call(MeshKit.tube(PackedVector3Array([r + Vector3(-0.14, -r.y + 0.36, 0.17), r + Vector3(-0.19, -r.y + 0.02, 0.24)]), [Vector2(0.05, 0.04), Vector2(0.16, 0.08)], 8))
	if look.get("ladle", false):
		add.call(MeshKit.tube(PackedVector3Array([r + Vector3(0, 0.2, -0.05), r, r + Vector3(0.05, -0.45, 0.14)]), [0.016, 0.016, 0.016], 6))
	if look.get("shears", false):
		for s: float in [-1.0, 1.0]:
			add.call(MeshKit.tube(PackedVector3Array([r + Vector3(0.12 * s, 0, 0), r + Vector3(0.12, 0, 0.2), r + Vector3(0.12 - s * 0.10, 0.06, 0.62)]), [0.02, 0.022, 0.008], 5))
	if look.get("pail", false):
		add.call(MeshKit.column([[-0.42, 0.10, 0.10], [-0.14, 0.15, 0.15], [-0.15, 0.12, 0.12], [-0.36, 0.08, 0.08]], 10), r)
		add.call(MeshKit.tube(PackedVector3Array([r + Vector3(-0.14, -0.15, 0), r, r + Vector3(0.14, -0.15, 0)]), [0.01, 0.01, 0.01], 4))
	return st.commit()


func _ready() -> void:
	_puff.emitting = true


func _process(delta: float) -> void:
	_t += delta
	body.rotation.z = sin(_t * 0.8) * 0.018 * sway
	body.rotation.x = sin(_t * 0.57 + 1.0) * 0.014 * sway


## Lets go of its shape, and is gone up into the air in sparks.
func blow_away(wait: float = 0.0) -> void:
	inter.enabled = false
	remove_from_group("keep_echo")
	var tw := create_tween()
	tw.tween_interval(wait)
	tw.tween_callback(func() -> void:
		_puff.emitting = false
		var p: CPUParticles3D = FoeKit.motes(Color(1.0, 0.62, 0.25), 60, 1.6, 0.09, 1.8)
		p.position = Vector3(0, 0.9, 0)
		p.one_shot = true
		p.gravity = Vector3(0, 1.4, 0)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.5
		add_child(p)
		p.restart())
	tw.tween_method(func(k: float) -> void: body.set_instance_shader_parameter("gone", k), 0.0, 1.0, 1.9)
	tw.tween_callback(func() -> void: body.visible = false)
	tw.tween_interval(1.5)
	tw.tween_callback(queue_free)
