class_name EarwigBramble
extends StaticBody3D
## Ironbriar: a thicket of black, thorned canes across a path. A sword skids off it; fire only
## blackens it. An earwig's pincers go through it like shears - two snaps and the way is open.
##
## Reusable: add EarwigBramble.new(width, "some_flag") anywhere, facing along its local X. If a flag
## name is given the thicket stays cut for good (GameState.flags, which is saved).

signal cleared

const HEIGHT := 2.7
const DEPTH := 1.3

var width := 4.0
var flag := ""
var cuts := 0                        # snaps taken so far (two clear it)
var bounced := 0                     # blows that did nothing (sword, wand)
var _canes: Array[Node3D] = []
var _shape: CollisionShape3D
var _leaves: CPUParticles3D
var _rng := RandomNumberGenerator.new()


func _init(p_width: float = 4.0, p_flag: String = "") -> void:
	width = p_width
	flag = p_flag
	_rng.seed = int(p_width * 977.0) + p_flag.hash() % 1000
	var cane := Mats.toon(Color(0.17, 0.10, 0.16), {"color2": Color(0.34, 0.14, 0.20), "gradient": 1.0, "spec": 0.5, "rim": 0.5, "rim_color": Color(0.8, 0.4, 0.6), "outline": 0.012})
	var thorn := Mats.toon(Color(0.80, 0.70, 0.62), {"color2": Color(0.30, 0.12, 0.14), "gradient": 1.0, "outline": 0.006})
	var leaf := Mats.toon(Color(0.42, 0.10, 0.20), {"color2": Color(0.85, 0.22, 0.25), "gradient": 1.0, "outline": 0.008, "double_sided": true})
	var berry := Mats.toon(Color(1.0, 0.55, 0.12), {"emission": Color(0.9, 0.35, 0.05), "spec": 1.0, "outline": 0.006})
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 10
	ball.rings = 5
	var n: int = int(width * 3.2)
	for k in n:
		var piv := Node3D.new()
		var x0: float = lerpf(-width * 0.5, width * 0.5, (k + _rng.randf()) / n)
		piv.position = Vector3(x0, -0.1, _rng.randf_range(-0.35, 0.35))
		add_child(piv)
		# each cane arches up and over to root again a stride away
		var span: float = _rng.randf_range(0.9, 2.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
		var x1: float = clampf(x0 + span, -width * 0.5, width * 0.5) - x0
		var top: float = _rng.randf_range(1.3, HEIGHT)
		var z1: float = _rng.randf_range(-0.5, 0.5)
		var pts := MeshKit.bezier(Vector3.ZERO, Vector3(x1 * 0.1, top * 1.25, z1 * 0.3), Vector3(x1 * 0.9, top * 1.25, z1 * 0.7), Vector3(x1, 0.0, z1), 12)
		var r: float = _rng.randf_range(0.045, 0.085)
		var radii: Array = []
		for i in pts.size():
			radii.append(r * (1.0 - 0.35 * sin(float(i) / (pts.size() - 1) * PI)))
		_m(piv, MeshKit.tube(pts, radii, 7), cane)
		for i in range(1, pts.size() - 1):
			if _rng.randf() < 0.75:
				var out := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 1), _rng.randf_range(-1, 1)).normalized()
				_m(piv, MeshKit.tube(PackedVector3Array([pts[i], pts[i] + out * 0.09, pts[i] + out * 0.17]), [0.022, 0.012, 0.001], 5), thorn)
			if _rng.randf() < 0.28:
				var lf := _m(piv, ball, leaf, pts[i] + Vector3(_rng.randf_range(-0.1, 0.1), 0.06, _rng.randf_range(-0.1, 0.1)))
				lf.scale = Vector3(0.11, 0.02, 0.07)
				lf.rotation = Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf() * TAU, _rng.randf_range(-0.6, 0.6))
			if _rng.randf() < 0.10:
				_m(piv, ball, berry, pts[i] + Vector3(0, -0.07, 0)).scale = Vector3.ONE * 0.05
		_canes.append(piv)
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, HEIGHT + 1.5, DEPTH)
	_shape.shape = box
	_shape.position.y = (HEIGHT + 1.5) * 0.5 - 0.3
	add_child(_shape)
	# a puff of cut leaves
	_leaves = CPUParticles3D.new()
	_leaves.emitting = false
	_leaves.one_shot = true
	_leaves.explosiveness = 0.95
	_leaves.amount = 40
	_leaves.lifetime = 0.9
	_leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_leaves.emission_box_extents = Vector3(width * 0.4, 0.8, 0.4)
	_leaves.position.y = 1.1
	_leaves.direction = Vector3.UP
	_leaves.spread = 70.0
	_leaves.initial_velocity_min = 1.5
	_leaves.initial_velocity_max = 4.0
	_leaves.gravity = Vector3(0, -7.0, 0)
	_leaves.angle_max = 360.0
	_leaves.scale_amount_min = 0.6
	_leaves.scale_amount_max = 1.4
	var quad := QuadMesh.new()
	quad.size = Vector2(0.12, 0.07)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.70, 0.16, 0.22)
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = lm
	_leaves.mesh = quad
	add_child(_leaves)


func _m(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _ready() -> void:
	if flag != "" and GameState.flags.get(flag, false):
		queue_free()


func _physics_process(_delta: float) -> void:
	if cuts < 2:
		_prick(Vector3(width * 0.5, HEIGHT, DEPTH * 0.5))


## Thorns are thorns: walking into them costs her a quarter of a heart and a step back.
func _prick(half: Vector3) -> void:
	var e := get_tree().get_first_node_in_group("player") as EmberPlayer
	if e == null or e.global_position.distance_squared_to(global_position) > 144.0:
		return
	var p: Vector3 = to_local(e.global_position)
	if absf(p.x) < half.x + 0.34 and absf(p.z) < half.z + 0.34 and p.y > -1.6 and p.y < half.y:
		var side: float = 1.0 if p.z >= 0.0 else -1.0
		var push := Vector3(0, 0, side)
		if absf(p.x) > half.x and absf(p.x) - half.x > absf(p.z) - half.z:
			push = Vector3(signf(p.x), 0, 0)
		e.prick(1, global_basis.orthonormalized() * push)


func is_cleared() -> bool:
	return cuts >= 2


## A blow lands. Only an earwig's pincers do anything.
func take_hit(from: Node3D, _dmg: int) -> void:
	if cuts >= 2:
		return
	if not (from is Earwig):
		bounced += 1
		Sfx.play("block", -8.0, 0.7)
		if not GameState.flags.get("briar_seen", false):
			GameState.flags["briar_seen"] = true
			if GameState.flags.get("earwig", false):
				GameState.show_message("Your sword cannot cut these black thorns. They are IRONBRIAR.\n\nFlick: \"Your sword doesn't work, but Pinch has really strong pincers. Let's get her to do it.\"")
			else:
				GameState.show_message("Your sword cannot cut these black thorns. They are IRONBRIAR.\n\nFlick: \"Your sword just bounces off. We need something much stronger to cut this, like giant scissors.\"")
		return
	cuts += 1
	_leaves.restart()
	Sfx.play("hit", -4.0, 0.6)
	# half the canes fall to the first snap, the rest to the second
	for i in _canes.size():
		if cuts >= 2 or i % 2 == 0:
			var c: Node3D = _canes[i]
			if c.scale.y < 0.9:
				continue
			var tw := create_tween()
			tw.tween_interval(_rng.randf() * 0.12)
			tw.tween_property(c, "rotation:x", _rng.randf_range(-1.3, 1.3), 0.28).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(c, "scale", Vector3(1.0, 0.02, 1.0), 0.32).set_ease(Tween.EASE_IN)
	if cuts >= 2:
		_shape.set_deferred("disabled", true)
		if flag != "":
			GameState.flags[flag] = true
			GameState.save_game()
		cleared.emit()
		create_tween().tween_callback(queue_free).set_delay(1.4)
