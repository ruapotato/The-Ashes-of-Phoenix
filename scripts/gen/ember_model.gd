class_name EmberModel
extends Node3D
## Ember, the half-phoenix heroine. Built entirely from code; faces +Z, feet at y = 0.
## Tweak the palette and proportions below - nothing here comes from an asset file.

const SKIN := Color(0.98, 0.72, 0.58)
const HAIR_ROOT := Color(0.78, 0.05, 0.03)
const HAIR_TIP := Color(1.0, 0.42, 0.05)
const TUNIC := Color(0.74, 0.11, 0.10)
const TUNIC_DARK := Color(0.50, 0.06, 0.09)
const GOLD := Color(1.0, 0.74, 0.22)
const LEGGING := Color(0.27, 0.17, 0.20)
const BOOT := Color(0.36, 0.19, 0.11)
const LEATHER := Color(0.45, 0.25, 0.14)

const HIP_Y := 1.01
const EYE_W := 0.0225
const EYE_H := 0.0205

var hips: Node3D
var torso: Node3D
var head: Node3D
var arms: Array[Node3D] = []    # [right(+x is her left, index 0), other]
var elbows: Array[Node3D] = []
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var hair_back: Array[Node3D] = []
var hair_front: Array[Node3D] = []
var tail: Array[Node3D] = []
var eyes: Array[MeshInstance3D] = []

var _ball_mesh: SphereMesh
var _m_skin: ShaderMaterial
var _m_tunic: ShaderMaterial
var _m_gold: ShaderMaterial
var _m_hair: ShaderMaterial
var _m_fringe: ShaderMaterial
var _m_lower: ShaderMaterial
var _cache_key := ""
var _rng := RandomNumberGenerator.new()

var _time := 0.0
var _phase := 0.0
var _run := 0.0
var _air := 0.0
var _blink := 2.0

# ---- spring bones (secondary motion). Stiffness = how fast it snaps back, damping = how quickly
# the bounce dies out, limit = maximum travel in metres. Tune freely.
const SWORD_REST_TILT := 0.95       # how far the blade droops toward the ground when she is not using it
const SHIELD_MOUNT := Vector2(0.014, 0.135)   # shield centre: stand-off from the forearm, distance down it
const HAND_SCALE := 1.42           # hands were modelled small; scaled up about the wrist
const GUARD_POS := Vector3(0.015, 0.255, 0.275)   # shield centre while guarding, in torso space
const UPPER_ARM := 0.255
const FOREARM := 0.238
const HAIR_FIRE := 1.0            # 0 = ordinary hair, 1 = living flame (ripple, heat bands, sparks)
const HAIR_SPRING := [70.0, 7.0]
const HAIR_SWING := 2.6          # how far the locks swing per metre of spring offset
const BUST_SPRING := [105.0, 6.0]
const BUST_LIMIT := 0.036
const BUST_CENTER := Vector3(0.056, 0.350, 0.060)

var _m_torso: ShaderMaterial
var sword: Node3D
var flick: PhoenixModel          # her companion, nesting in her hair
var cast := -1.0                 # 0..1 while she is casting with the wand, otherwise < 0
var _wand_hand: Node3D
var _wand_belt: Node3D
var _has_wand := false
var _flick_pop := 0.0
var _hands_open: Array[MeshInstance3D] = []
var _shield_arm_feathers: Array[MeshInstance3D] = []
var _shield_rest: Transform3D
var _shield_fittings: Node3D
var _has_shield := true
var _hands_fist: Array[MeshInstance3D] = []
var shield: Node3D
var wings: Array[Node3D] = []
var _hair_springs: Array[Spring3] = []
var _hair_back_out: Array[Vector3] = []
var _hair_front_out: Array[Vector3] = []
var _last_speed := 0.0
var _lean := 0.0
var _glide := 0.0
var _guard := 0.0
var _bust_springs: Array[Spring3] = []



func _init() -> void:
	_rng.seed = 7
	_ball_mesh = SphereMesh.new()
	_ball_mesh.radius = 1.0
	_ball_mesh.height = 2.0
	_ball_mesh.radial_segments = 28
	_ball_mesh.rings = 14
	_m_skin = Mats.toon(SKIN, {"rim": 0.35, "rim_color": Color(1.0, 0.75, 0.6), "outline_color": Color(0.35, 0.12, 0.08)})
	_m_tunic = Mats.toon(TUNIC, {"rim": 0.3})
	_m_gold = Mats.toon(GOLD, {"spec": 0.8, "rim": 0.5, "emission": Color(0.25, 0.14, 0.0)})
	_m_hair = Mats.flame(HAIR_ROOT, HAIR_TIP, 0.9)
	_m_hair.set_shader_parameter("grad_pow", 2.2)
	for m: ShaderMaterial in [_m_hair, _m_hair.next_pass]:
		m.set_shader_parameter("fire", HAIR_FIRE)
	_m_fringe = Mats.toon(HAIR_ROOT, {"color2": Color(0.95, 0.22, 0.04), "gradient": 0.8, "grad_pow": 2.0, "rim": 0.5, "rim_color": Color(1.0, 0.6, 0.3), "outline_color": Color(0.30, 0.03, 0.02)})
	_build_body()
	_build_head()
	_build_hair()
	_build_tail()
	_build_gear()
	set_grip(true, true)
	_build_flick()
	if HAIR_FIRE > 0.0:
		_build_sparks()


# ---------------------------------------------------------------- helpers

func _joint(parent: Node3D, pos: Vector3, joint_name: String = "") -> Node3D:
	var j := Node3D.new()
	if joint_name != "":
		j.name = joint_name
	j.position = pos
	parent.add_child(j)
	return j


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _ball(parent: Node3D, mat: Material, pos: Vector3, scl: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	return _mesh(parent, _ball_mesh, mat, pos, rot, scl)


# ---------------------------------------------------------------- body

func _build_body() -> void:
	hips = _joint(self, Vector3(0, HIP_Y, 0), "Hips")
	torso = _joint(hips, Vector3.ZERO, "Torso")
	var m_legging := Mats.toon(LEGGING, {"rim": 0.9, "rim_color": Color(0.85, 0.6, 0.7), "outline": 0.004})
	var m_legging_soft := Mats.toon(LEGGING, {"rim": 0.9, "rim_color": Color(0.85, 0.6, 0.7), "outline": 0.0})
	var m_boot := Mats.toon(BOOT, {"rim": 0.2})
	var m_leather := Mats.toon(LEATHER)
	var m_sole := Mats.toon(Color(0.16, 0.09, 0.06))

	# Waist, hips, seat and thighs are ONE continuous surface, generated from blended volumes
	# (see _lower_body_field) and bent with each thigh by the toon shader's hip skinning.
	_m_lower = Mats.toon(LEGGING, {"rim": 0.9, "rim_color": Color(0.85, 0.6, 0.7), "outline": 0.004})
	for m: ShaderMaterial in [_m_lower, _m_lower.next_pass]:
		m.set_shader_parameter("hip_skin", 1.0)
	var key: String = str(hash(FileAccess.get_file_as_string("res://scripts/gen/ember_model.gd") + FileAccess.get_file_as_string("res://scripts/gen/sdf_mesher.gd")))
	var lower: ArrayMesh = SdfMesher.cached("ember_lower", key, func() -> ArrayMesh:
		return _skin_lower_body(SdfMesher.mesh(_lower_body_field, AABB(Vector3(-0.22, -0.56, -0.19), Vector3(0.44, 0.78, 0.34)), 0.0065)))
	lower.custom_aabb = AABB(Vector3(-0.6, -0.7, -0.6), Vector3(1.2, 1.0, 1.2))
	_mesh(hips, lower, _m_lower)
	# Ribcage, waist, bust and shoulders as one blended surface.
	_m_torso = Mats.toon(TUNIC, {"rim": 0.3})
	_setup_jiggle(_m_torso, BUST_CENTER, 0.075)
	for i in 2:
		_bust_springs.append(Spring3.new(BUST_SPRING[0], BUST_SPRING[1]))
	for i in 3:
		_hair_springs.append(Spring3.new(HAIR_SPRING[0] * (1.0 + i * 0.35), HAIR_SPRING[1] * (1.0 + i * 0.2)))
	_mesh(torso, _sdf("ember_torso", _torso_field, AABB(Vector3(-0.22, 0.04, -0.13), Vector3(0.44, 0.50, 0.28)), 0.006), _m_torso)
	# Bare neck, widening into the shoulders above the tunic's neckline.
	_mesh(torso, MeshKit.column([[0.40, 0.085, 0.060], [0.445, 0.066, 0.052], [0.475, 0.046, 0.043], [0.52, 0.036, 0.036], [0.60, 0.036, 0.037]], 16), _m_skin)
	_mesh(torso, MeshKit.ring(0.074, 0.058, Vector2(0.007, 0.006), 24), _m_gold, Vector3(0, 0.452, 0.002), Vector3(0.16, 0, 0))
	# Chest emblem: a little sunstone clasp.
	_mesh(torso, MeshKit.gem(6, 0.5, 0.7, 0.9, 0.05), Mats.toon(Color(1.0, 0.55, 0.1), {"emission": Color(1.6, 0.6, 0.05), "spec": 1.0, "outline": 0.004}),
		Vector3(0, 0.395, 0.094), Vector3(0.1, 0, 0), Vector3(0.026, 0.030, 0.014))
	# Belt with buckle, and a short sash at one hip (leaves her silhouette clear).
	_mesh(torso, MeshKit.ring(0.110, 0.089, Vector2(0.018, 0.009)), m_leather, Vector3(0, 0.140, 0))
	_ball(torso, _m_gold, Vector3(0, 0.140, 0.092), Vector3(0.022, 0.022, 0.009))

	# Legs: full thigh tapering to the knee, shaped calf, heeled knee-high boots.
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var leg := _joint(hips, Vector3(sx * 0.089, -0.035, 0), "Leg%d" % i)
		leg.scale.y = 1.10
		leg.rotation.z = sx * -0.035
		legs.append(leg)
		var knee := _joint(leg, Vector3(0, -0.41, 0), "Knee%d" % i)
		knee.rotation.z = sx * 0.035
		knees.append(knee)
		# knee and shin carry no ink outline: where they overlap the thigh, outlines would draw a hard ring
		_ball(knee, m_legging_soft, Vector3.ZERO, Vector3(0.0495, 0.054, 0.051))
		# shin and calf in leggings, down to the top of the boot
		_mesh(knee, MeshKit.shaped_column([
			[-0.300, 0.036, 0.037, 0.043], [-0.230, 0.044, 0.043, 0.057], [-0.140, 0.050, 0.046, 0.067],
			[-0.075, 0.0495, 0.048, 0.059], [-0.030, 0.0495, 0.0495, 0.053], [0.005, 0.049, 0.049, 0.050], [0.030, 0.030, 0.030, 0.030],
		], 18), m_legging_soft)
		# mid-calf boot
		_mesh(knee, MeshKit.shaped_column([
			[-0.440, 0.034, 0.038, 0.036], [-0.400, 0.033, 0.036, 0.036], [-0.330, 0.037, 0.039, 0.043], [-0.250, 0.044, 0.043, 0.056],
			[-0.170, 0.050, 0.047, 0.067], [-0.135, 0.052, 0.048, 0.069], [-0.125, 0.036, 0.036, 0.040],
		], 18), m_boot)
		# folded boot cuff + gold trim
		_mesh(knee, MeshKit.shaped_column([[-0.228, 0.046, 0.045, 0.058], [-0.222, 0.054, 0.052, 0.068], [-0.185, 0.057, 0.054, 0.074], [-0.142, 0.059, 0.056, 0.077], [-0.132, 0.050, 0.048, 0.066]], 20),
			Mats.toon(BOOT.lightened(0.12), {"double_sided": true}))
		_mesh(knee, MeshKit.ring(0.060, 0.067, Vector2(0.006, 0.006), 20), _m_gold, Vector3(0, -0.140, -0.010))
		# shaped foot (heel, arch, toe) with a sole
		_mesh(knee, _sdf("ember_foot", _foot_field, AABB(Vector3(-0.06, -0.49, -0.07), Vector3(0.12, 0.15, 0.23)), 0.004), m_boot)
		_mesh(knee, _sdf("ember_sole", _sole_field, AABB(Vector3(-0.06, -0.49, -0.07), Vector3(0.12, 0.04, 0.23)), 0.003), m_sole)

	# Arms.
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var arm := _joint(torso, Vector3(sx * 0.158, 0.425, 0), "Arm%d" % i)
		arm.rotation.z = sx * 0.09
		arms.append(arm)
		_mesh(arm, _sdf("ember_upper_arm", _upper_arm_field, AABB(Vector3(-0.07, -0.30, -0.07), Vector3(0.14, 0.36, 0.14)), 0.005), _m_skin)
		# short puffed sleeve with gold edge
		_ball(arm, _m_tunic, Vector3(0, -0.004, 0), Vector3(0.053, 0.052, 0.053))
		_mesh(arm, MeshKit.ring(0.049, 0.050, Vector2(0.006, 0.006), 18), _m_gold, Vector3(0, -0.050, 0))
		var elbow := _joint(arm, Vector3(0, -0.255, 0), "Elbow%d" % i)
		elbows.append(elbow)
		_ball(elbow, _m_skin, Vector3.ZERO, Vector3(0.033, 0.034, 0.034))
		_mesh(elbow, MeshKit.column([[0.01, 0.031, 0.032], [-0.08, 0.034, 0.035], [-0.20, 0.025, 0.026], [-0.235, 0.022, 0.02]], 14), _m_skin)
		# bracer
		_mesh(elbow, MeshKit.column([[-0.055, 0.040, 0.041], [-0.12, 0.037, 0.038], [-0.20, 0.030, 0.031]], 14), m_leather)
		_mesh(elbow, MeshKit.ring(0.041, 0.042, Vector2(0.006, 0.006), 18), _m_gold, Vector3(0, -0.055, 0))
		_mesh(elbow, MeshKit.ring(0.031, 0.032, Vector2(0.006, 0.006), 18), _m_gold, Vector3(0, -0.20, 0))
		# bracer feathers (her phoenix blood showing)
		for k in 3:
			var f_pts := MeshKit.bezier(Vector3.ZERO, Vector3(0, 0.03, -0.04), Vector3(0, 0.07, -0.08), Vector3(0, 0.13 - k * 0.012, -0.10 - k * 0.01), 6)
			var fm := _mesh(elbow, MeshKit.tube(f_pts, MeshKit.taper(7, Vector2(0.008, 0.004), Vector2(0.017, 0.005)), 8, Vector3.RIGHT), _m_hair,
				Vector3(sx * 0.012, -0.17 + k * 0.045, -0.025), Vector3(0, sx * 0.5, 0))
			fm.scale = Vector3.ONE * (1.0 - k * 0.1)
			if i == 0:
				_shield_arm_feathers.append(fm)
		# hand with fingers and thumb
		var hand_field: Callable = _hand_field.bind(sx)
		var open_hand := _mesh(elbow, _sdf("ember_hand_%d" % i, hand_field, AABB(Vector3(-0.045, -0.375, -0.04), Vector3(0.09, 0.15, 0.10)), 0.0025), _m_skin)
		var fist := _mesh(elbow, _sdf("ember_fist_%d" % i, _fist_field.bind(sx), AABB(Vector3(-0.05, -0.34, -0.045), Vector3(0.10, 0.13, 0.10)), 0.0025), _m_skin)
		for hand: MeshInstance3D in [open_hand, fist]:
			hand.scale = Vector3.ONE * HAND_SCALE
			hand.position = Vector3(0, -0.238 * (1.0 - HAND_SCALE), 0)
		open_hand.visible = false
		_hands_open.append(open_hand)
		_hands_fist.append(fist)


func _setup_jiggle(mat: ShaderMaterial, center: Vector3, radius: float) -> void:
	for m: ShaderMaterial in [mat, mat.next_pass]:
		m.set_shader_parameter("jiggle_center", center)
		m.set_shader_parameter("jiggle_radius", radius)


## Steps a left/right pair of spring bones and feeds their offsets to the material.
func _jiggle(mat: ShaderMaterial, parent: Node3D, center: Vector3, springs: Array[Spring3], limit: float, delta: float) -> void:
	if not parent.is_inside_tree():
		return
	var inv: Basis = parent.global_basis.inverse()
	for i in 2:
		var c := Vector3(center.x if i == 0 else -center.x, center.y, center.z)
		var off: Vector3 = (inv * springs[i].step(parent.global_transform * c, delta)).limit_length(limit)
		for m: ShaderMaterial in [mat, mat.next_pass]:
			m.set_shader_parameter("jiggle_a" if i == 0 else "jiggle_b", off)


func _sdf(mesh_name: String, field: Callable, box: AABB, cell: float) -> ArrayMesh:
	if _cache_key == "":
		_cache_key = str(hash(FileAccess.get_file_as_string("res://scripts/gen/ember_model.gd") + FileAccess.get_file_as_string("res://scripts/gen/sdf_mesher.gd")))
	return SdfMesher.cached(mesh_name, _cache_key, func() -> ArrayMesh: return SdfMesher.mesh(field, box, cell))


## Torso in torso space (origin at the hips, y up). Symmetric in x.
func _torso_field(p: Vector3) -> float:
	var q := Vector3(absf(p.x), p.y, p.z)
	var ribs: float = SdfMesher.ellipsoid(p, Vector3(0, 0.320, -0.002), Vector3(0.124, 0.150, 0.090))
	var belly: float = SdfMesher.ellipsoid(p, Vector3(0, 0.170, 0.004), Vector3(0.104, 0.115, 0.081))
	var d: float = SdfMesher.smin(ribs, belly, 0.06)
	# shoulder girdle sloping from the neck out to the arm
	d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(0.055, 0.440, -0.006), Vector3(0.150, 0.426, -0.004), 0.040, 0.044), 0.040)
	# bust: sits on the ribcage at mid upper-arm height, blended so it reads as part of the chest
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(q, Vector3(0.056, 0.350, 0.054), Vector3(0.050, 0.052, 0.044)), 0.035)
	return d


## Upper arm in shoulder space, hanging down -Y to the elbow at y = -0.255.
func _upper_arm_field(p: Vector3) -> float:
	var d: float = SdfMesher.cone(p, Vector3.ZERO, Vector3(0, -0.255, 0), 0.040, 0.030)
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(p, Vector3(0, -0.035, 0), Vector3(0.045, 0.070, 0.046)), 0.03)
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(p, Vector3(0, -0.130, 0.006), Vector3(0.035, 0.085, 0.036)), 0.03)
	return d


## Hand in elbow space (wrist at y = -0.238). Palm faces the body; thumb points forward (+Z).
func _hand_field(p: Vector3, sx: float) -> float:
	var q := Vector3(p.x * sx, p.y, p.z)
	var d: float = SdfMesher.cone(q, Vector3(0, -0.225, 0.0), Vector3(0, -0.262, 0.002), 0.021, 0.017)
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(q, Vector3(-0.002, -0.284, 0.004), Vector3(0.011, 0.030, 0.025)), 0.012)
	var zs: Array[float] = [-0.013, -0.0045, 0.0045, 0.013]
	var lens: Array[float] = [0.040, 0.050, 0.047, 0.038]
	for f in 4:
		var a := Vector3(-0.002, -0.306, zs[f] + 0.004)
		var mid := a + Vector3(-0.004, -lens[f] * 0.55, 0.002)
		var tip := mid + Vector3(-0.010, -lens[f] * 0.45, 0.003)
		d = SdfMesher.smin(d, SdfMesher.cone(q, a, mid, 0.0064, 0.0056), 0.006)
		d = SdfMesher.smin(d, SdfMesher.cone(q, mid, tip, 0.0056, 0.0046), 0.004)
	var t0 := Vector3(-0.003, -0.268, 0.022)
	var t1 := Vector3(-0.008, -0.292, 0.038)
	var t2 := Vector3(-0.012, -0.315, 0.042)
	d = SdfMesher.smin(d, SdfMesher.cone(q, t0, t1, 0.0085, 0.0070), 0.010)
	d = SdfMesher.smin(d, SdfMesher.cone(q, t1, t2, 0.0070, 0.0055), 0.004)
	return d


## Closed fist in elbow space: fingers curled into the palm, thumb locked across them.
func _fist_field(p: Vector3, sx: float) -> float:
	var q := Vector3(p.x * sx, p.y, p.z)
	var d: float = SdfMesher.cone(q, Vector3(0, -0.225, 0.0), Vector3(0, -0.262, 0.002), 0.021, 0.018)
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(q, Vector3(-0.003, -0.286, 0.004), Vector3(0.016, 0.026, 0.026)), 0.012)
	for f in 4:
		var z: float = [-0.014, -0.005, 0.004, 0.013][f] + 0.004
		var knuckle := Vector3(0.006, -0.307, z)
		var fold := Vector3(-0.016, -0.312, z)
		var tip := Vector3(-0.019, -0.290, z)
		d = SdfMesher.smin(d, SdfMesher.cone(q, knuckle, fold, 0.0072, 0.0064), 0.005)
		d = SdfMesher.smin(d, SdfMesher.cone(q, fold, tip, 0.0064, 0.0056), 0.004)
	d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(-0.002, -0.268, 0.024), Vector3(-0.016, -0.286, 0.028), 0.0085, 0.0075), 0.008)
	d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(-0.016, -0.286, 0.028), Vector3(-0.024, -0.300, 0.014), 0.0075, 0.006), 0.004)
	return d


## Rotation that points a limb (which hangs along -Y at rest) in direction `dir`, twisted so that its
## local +X (the back of the hand, on the left arm) leans toward `x_hint`.
func _aim_basis(dir: Vector3, x_hint: Vector3) -> Basis:
	var y: Vector3 = -dir.normalized()
	var x: Vector3 = x_hint - y * x_hint.dot(y)
	if x.length() < 0.01:
		x = Vector3.RIGHT - y * y.x
	x = x.normalized()
	return Basis(x, y, x.cross(y))


## Close a hand into a fist when it is holding something (left = shield arm, right = sword arm).
func set_grip(left: bool, right: bool, wand: bool = false) -> void:
	_has_wand = wand
	for i in 2:
		var closed: bool = left if i == 0 else right
		_hands_fist[i].visible = closed
		_hands_open[i].visible = not closed
	_has_shield = left
	# the bracer feathers on the shield arm would poke through the shield
	for f in _shield_arm_feathers:
		f.visible = not left


## Boot foot in knee space (ankle around y = -0.40, ground at y = -0.476).
func _foot_shape(p: Vector3) -> float:
	var d: float = SdfMesher.cone(p, Vector3(0, -0.36, 0.0), Vector3(0, -0.425, 0.0), 0.037, 0.036)
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(p, Vector3(0, -0.440, -0.014), Vector3(0.035, 0.040, 0.040)), 0.02)
	d = SdfMesher.smin(d, SdfMesher.cone(p, Vector3(0, -0.432, 0.010), Vector3(0, -0.452, 0.095), 0.036, 0.027), 0.02)
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(p, Vector3(0, -0.456, 0.112), Vector3(0.034, 0.022, 0.036)), 0.02)
	return d


func _foot_field(p: Vector3) -> float:
	return maxf(_foot_shape(p), -(p.y + 0.470))


func _sole_field(p: Vector3) -> float:
	# thin slab following the footprint, slightly thicker under the heel
	var thick: float = 0.006 + 0.008 * (1.0 - smoothstep(-0.03, 0.02, p.z))
	return maxf(_foot_shape(p) - 0.003, absf(p.y + 0.470 + thick * 0.5 - 0.006) - thick * 0.5 - 0.003)


## Gives every lower-body vertex a weight for each thigh (stored in UV2). Weights start as a hard
## left/right split and are then relaxed ALONG THE SURFACE, so the groin blends smoothly while the
## two inner thighs - close in space, far apart on the surface - stay independent.
func _skin_lower_body(m: ArrayMesh) -> ArrayMesh:
	var arr: Array = m.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var n: int = verts.size()
	var w := PackedVector2Array()
	w.resize(n)
	var pinned := PackedByteArray()
	pinned.resize(n)
	for i in n:
		var v: Vector3 = verts[i]
		var wy: float = 1.0 - smoothstep(-0.20, 0.02, v.y)
		w[i] = Vector2(wy, 0.0) if v.x > 0.0 else Vector2(0.0, wy)
		pinned[i] = 1 if (v.y < -0.27 or v.y > 0.05) else 0
	var nbrs: Array[PackedInt32Array] = []
	nbrs.resize(n)
	for t in range(0, idx.size(), 3):
		for e in 3:
			var a: int = idx[t + e]
			var b: int = idx[t + (e + 1) % 3]
			nbrs[a].append(b)
			nbrs[b].append(a)
	for it in 36:
		var next := PackedVector2Array()
		next.resize(n)
		for i in n:
			if pinned[i] == 1 or nbrs[i].is_empty():
				next[i] = w[i]
				continue
			var sum := Vector2.ZERO
			for j in nbrs[i]:
				sum += w[j]
			next[i] = w[i].lerp(sum / nbrs[i].size(), 0.7)
		w = next
	arr[Mesh.ARRAY_TEX_UV2] = w
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


## Signed distance to Ember's lower body in hip space (metres). Symmetric in x.
## Each volume is an anatomical mass; smooth unions make them flow into one another.
func _lower_body_field(p: Vector3) -> float:
	var q := Vector3(absf(p.x), p.y, p.z)
	# thigh: full at the top, tapering to the knee (matches the leg joint and knee positions)
	var hip := Vector3(0.082, -0.035, 0.0)
	var mid := Vector3(0.080, -0.270, 0.004)
	var knee := Vector3(0.073, -0.490, 0.0)
	var upper := Vector3(0.082, -0.165, 0.008)
	var thigh: float = SdfMesher.smin(SdfMesher.cone(q, hip, upper, 0.076, 0.063), SdfMesher.cone(q, upper, mid, 0.064, 0.058), 0.03)
	thigh = SdfMesher.smin(thigh, SdfMesher.cone(q, mid, knee, 0.057, 0.050), 0.03)
	thigh = SdfMesher.smin(thigh, SdfMesher.ellipsoid(q, Vector3(0.087, -0.230, 0.008), Vector3(0.056, 0.135, 0.060)), 0.035)
	# gluteal mass: round and lifted, sitting behind the hip joint. It joins the thigh with a tight
	# blend so the cheek overhangs the back of the leg with a clear fold underneath...
	var glute: float = SdfMesher.ellipsoid(q, Vector3(0.074, -0.055, -0.050), Vector3(0.066, 0.079, 0.073))
	thigh = SdfMesher.smin(thigh, SdfMesher.ellipsoid(q, Vector3(0.084, -0.270, -0.016), Vector3(0.048, 0.100, 0.044)), 0.035)
	# crisp fold under the inner part of the cheek, fading to a smooth merge toward the outside of the leg
	var leg: float = SdfMesher.smin(thigh, glute, lerpf(0.006, 0.060, smoothstep(0.060, 0.108, q.x)))
	# ...while a flank volume bridges the outside of the cheek into the outer thigh, so the side is seamless
	leg = SdfMesher.smin(leg, SdfMesher.ellipsoid(q, Vector3(0.106, -0.075, -0.008), Vector3(0.041, 0.105, 0.044)), 0.040)
	# pelvis / lower belly, flank, and waist rising into the bodice
	var pelvis: float = SdfMesher.ellipsoid(p, Vector3(0, -0.010, 0.004), Vector3(0.141, 0.118, 0.096))
	var waist: float = SdfMesher.ellipsoid(p, Vector3(0, 0.080, 0.004), Vector3(0.108, 0.085, 0.082))
	var core: float = SdfMesher.smin(pelvis, waist, 0.05)
	# The blend with the pelvis widens toward the top, so each cheek rises smoothly out of the lower
	# back and upper hip (no ledge on top) while the fold underneath stays crisp.
	var rear: float = smoothstep(0.0, -0.05, p.z) * (1.0 - smoothstep(0.078, 0.132, absf(p.x)))
	# ...but not along the centre line, so the round cheeks still meet in a natural cleft
	rear *= smoothstep(0.010, 0.050, absf(p.x))
	var k_top: float = lerpf(0.022, 0.085, smoothstep(-0.085, -0.005, p.y) * rear)
	return SdfMesher.smin(leg, core, k_top)


# ---------------------------------------------------------------- head# ---------------------------------------------------------------- head

func _build_head() -> void:
	head = _joint(torso, Vector3(0, 0.535, 0), "Head")
	head.scale = Vector3.ONE * 0.93
	var c := Vector3(0, 0.115, 0.004)  # centre of the skull relative to the neck joint
	var face := _joint(head, c, "Face")
	# Anime-style head: round cranium, soft cheeks, face plane kept upright down to a small pointed chin.
	var m_face := Mats.toon(SKIN, {"rim": 0.25, "rim_color": Color(1.0, 0.75, 0.6), "outline_color": Color(0.35, 0.12, 0.08), "shade_soft": 0.55, "outline": 0.005})
	_mesh(face, MeshKit.shaped_column([
		[-0.128, 0.010, 0.008, 0.009, 0.066], [-0.122, 0.024, 0.018, 0.021, 0.060], [-0.110, 0.042, 0.035, 0.039, 0.049],
		[-0.092, 0.060, 0.054, 0.058, 0.035], [-0.062, 0.076, 0.073, 0.078, 0.019], [-0.026, 0.091, 0.089, 0.096, 0.008],
		[0.015, 0.099, 0.098, 0.108], [0.060, 0.100, 0.098, 0.112], [0.095, 0.090, 0.088, 0.102], [0.120, 0.068, 0.066, 0.078],
		[0.138, 0.036, 0.036, 0.042], [0.146, 0.010, 0.010, 0.010],
	], 32), m_face)
	for sx: float in [1.0, -1.0]:
		_ball(face, _m_skin, Vector3(sx * 0.097, -0.020, -0.004), Vector3(0.011, 0.024, 0.016), Vector3(0, 0, sx * -0.15))
	var m_lash := Mats.toon(Color(0.16, 0.03, 0.03), {"outline": 0.0, "rim": 0.0})
	var m_brow := Mats.toon(Color(0.55, 0.06, 0.03), {"outline": 0.0})
	for sx: float in [1.0, -1.0]:
		# large expressive eyes set at the middle of the head
		var eye_pos := Vector3(sx * 0.0425, -0.024, 0.0885)
		var eye_rot := Vector3(0.0, sx * 0.42, sx * 0.07)
		var e := _ball(face, Mats.eye(sx), eye_pos, Vector3(EYE_W, EYE_H, 0.0075), eye_rot)
		eyes.append(e)
		var holder := _joint(face, eye_pos)
		holder.rotation = eye_rot
		var lp := PackedVector3Array()
		var lr: Array = []
		for k in 9:
			var u: float = lerpf(-1.0, 1.0, k / 8.0)
			lp.append(Vector3(sx * u * EYE_W * 1.02, EYE_H * 0.90 * sqrt(1.0 - u * u * 0.92) - 0.001, 0.0065 - u * u * 0.004))
			lr.append(lerpf(0.0014, 0.0036, smoothstep(-1.0, 0.6, u)))
		lp.append(Vector3(sx * EYE_W * 1.26, EYE_H * 0.50, 0.0005))
		lr.append(0.0006)
		_mesh(holder, MeshKit.tube(lp, lr, 6, Vector3.BACK), m_lash)
		var brow := MeshKit.tube(PackedVector3Array([
			Vector3(sx * 0.018, 0.020, 0.1000), Vector3(sx * 0.040, 0.029, 0.0935),
			Vector3(sx * 0.060, 0.030, 0.0825), Vector3(sx * 0.074, 0.023, 0.0705)]),
			[Vector2(0.0018, 0.003), Vector2(0.0018, 0.0034), Vector2(0.0016, 0.0026), 0.0008], 6, Vector3.BACK)
		_mesh(face, brow, m_brow)
	# button nose
	var m_nose := Mats.toon(SKIN, {"outline": 0.0, "rim": 0.25, "rim_color": Color(1.0, 0.75, 0.6), "shade_soft": 0.55, "under_shade": 0.32})
	# bridge sloping out to a small rounded, slightly upturned tip, with soft wings
	_mesh(face, MeshKit.tube(PackedVector3Array([Vector3(0, -0.012, 0.0935), Vector3(0, -0.034, 0.0970), Vector3(0, -0.052, 0.1015)]),
		[Vector2(0.0042, 0.0035), Vector2(0.0052, 0.0050), Vector2(0.0064, 0.0062)], 10), m_nose)
	_ball(face, m_nose, Vector3(0, -0.0545, 0.1010), Vector3(0.0076, 0.0070, 0.0078))
	for sx: float in [1.0, -1.0]:
		_ball(face, m_nose, Vector3(sx * 0.0066, -0.0585, 0.0950), Vector3(0.0048, 0.0044, 0.0056))
	# small soft smile
	var m_lip := Mats.toon(Color(0.86, 0.38, 0.38), {"outline": 0.0, "rim": 0.2})
	var mouth := MeshKit.tube(PackedVector3Array([
		Vector3(-0.020, -0.0815, 0.0880), Vector3(-0.010, -0.0848, 0.0902), Vector3(0, -0.0855, 0.0912),
		Vector3(0.010, -0.0848, 0.0902), Vector3(0.020, -0.0815, 0.0880)]),
		[0.0010, Vector2(0.0022, 0.0030), Vector2(0.0022, 0.0034), Vector2(0.0022, 0.0030), 0.0010], 6, Vector3.BACK)
	_mesh(face, mouth, m_lip)
	_ball(face, m_lip, Vector3(0, -0.0898, 0.0893), Vector3(0.0080, 0.0030, 0.0035))


# ---------------------------------------------------------------- hair

## Point on the scalp. theta: azimuth from the face (+Z) toward +X. phi: elevation.
func _scalp(theta: float, phi: float, push: float = 0.0) -> Vector3:
	var r := Vector3(0.104 + push, 0.134 + push, 0.114 + push)
	return Vector3(0, 0.125, -0.004) + Vector3(r.x * cos(phi) * sin(theta), r.y * sin(phi), r.z * cos(phi) * cos(theta))


func _lock(parent: Node3D, pts: PackedVector3Array, root: Vector2, mid: Vector2, hint: Vector3, peak := 0.35) -> MeshInstance3D:
	var mi := _mesh(parent, MeshKit.tube(pts, MeshKit.taper(pts.size(), root, mid, peak), 10, hint), _m_hair)
	mi.set_instance_shader_parameter("fire_phase", _rng.randf() * TAU)
	return mi


func _curl(piv: Node3D, p1: Vector3, p2: Vector3, p3: Vector3, out: Vector3, amp: float, turns: float, r: float) -> void:
	var n: int = 24
	var pts := PackedVector3Array()
	var ph: float = _rng.randf() * TAU
	for i in n + 1:
		var t: float = float(i) / n
		var g: Vector3 = Vector3.ZERO.bezier_interpolate(p1, p2, p3, t)
		var tan: Vector3 = Vector3.ZERO.bezier_derivative(p1, p2, p3, t).normalized()
		var a: Vector3 = (out - tan * out.dot(tan)).normalized()
		var b: Vector3 = tan.cross(a)
		var k: float = amp * smoothstep(0.0, 0.3, t) * (1.0 + t * 0.6)
		pts.append(g + (a * cos(ph + t * turns * TAU) + b * sin(ph + t * turns * TAU)) * k)
	_mesh(piv, MeshKit.tube(pts, MeshKit.taper(pts.size(), Vector2(r * 0.8, r * 0.6), Vector2(r * 1.25, r * 0.85), 0.6), 8, out), _m_hair).set_instance_shader_parameter("fire_phase", _rng.randf() * TAU)


func _build_hair() -> void:
	var m_cap := Mats.toon(HAIR_ROOT, {"rim": 0.4, "rim_color": Color(1.0, 0.5, 0.2), "outline_color": Color(0.30, 0.03, 0.02)})
	# skull cap
	_ball(head, m_cap, Vector3(0, 0.150, -0.024), Vector3(0.114, 0.126, 0.124))

	# Fringe: wisps swept outward from an off-centre part, longer toward the temples.
	var part: float = -0.28
	for th: float in [-1.24, -1.04, -0.84, -0.66, -0.50, -0.36, -0.20, -0.04, 0.12, 0.28, 0.44, 0.60, 0.78, 0.96, 1.12, 1.26]:
		var away: float = th - part
		var p0 := _scalp(part + away * 0.35, 1.18, 0.004)
		var p1 := _scalp(part + away * 0.75, 0.86, 0.030)
		var p2 := _scalp(th, 0.50, 0.030)
		var p3 := _scalp(th + signf(away) * 0.10, 0.26 - absf(away) * 0.24 + _rng.randf_range(-0.04, 0.04), 0.014)
		var hint := Vector3(cos(th), 0, -sin(th))
		_lock(head, MeshKit.bezier(p0, p1, p2, p3, 10), Vector2(0.020, 0.012), Vector2(0.024, 0.011), hint, 0.40).material_override = _m_fringe
	# Slim wavy locks framing the face, resting on the collarbones.
	for sx: float in [1.0, -1.0]:
		for k in 2:
			var th: float = sx * (1.28 + k * 0.20)
			var out := Vector3(sin(th), 0, cos(th))
			var piv := _joint(head, _scalp(th, 0.55, 0.0))
			hair_front.append(piv)
			_hair_front_out.append(out)
			var length: float = 0.33 + k * 0.08
			_curl(piv, out * 0.035 + Vector3(0, -0.03, 0), out * 0.030 + Vector3(0, -length * 0.55, 0.015),
				out * 0.045 + Vector3(0, -length, 0.045 - k * 0.03), out, 0.010, length / 0.20, 0.017)

	# Wild, flowing mane of curls: big volume, falling to the shoulder blades.
	var total: int = 44
	for k in total:
		var u: float = fposmod(k * 0.6180339, 1.0)
		var th: float = lerpf(1.55, TAU - 1.55, u)
		var phi: float = lerpf(0.05, 1.30, fposmod(k * 0.381966 + 0.13, 1.0))
		var out := Vector3(sin(th), 0, cos(th))
		var p0 := _scalp(th, phi, -0.006)
		var frontness: float = maxf(0.0, cos(th))   # locks near the face stay shorter
		var sideness: float = clampf(1.0 + cos(th), 0.0, 1.0)   # 1 beside the face, 0 at the back
		var length: float = (0.40 + 0.11 * phi / 1.3 + _rng.randf_range(-0.05, 0.07) - frontness * 0.16) * lerpf(1.0, 0.50, sideness * sideness)
		var backness: float = clampf(-cos(th), 0.0, 1.0)
		var puff: float = (0.07 + 0.05 * _rng.randf() + 0.03 * sin(phi)) * (0.45 + 0.55 * backness)
		var p1 := out * puff + Vector3(0, 0.05, 0)
		var p2 := out * (puff + 0.07) + Vector3(0, -length * 0.45, -0.01)
		var p3 := out * (puff + 0.02 + _rng.randf() * 0.07) + Vector3(_rng.randf_range(-0.04, 0.04), -length, -0.03 + frontness * 0.06)
		var piv := _joint(head, p0)
		hair_back.append(piv)
		_hair_back_out.append(out)
		_curl(piv, p1, p2, p3, out, _rng.randf_range(0.022, 0.034), length / _rng.randf_range(0.19, 0.25), _rng.randf_range(0.030, 0.040))


# ---------------------------------------------------------------- tail feathers

## Sparks that drift up off her hair and are left behind as she moves.
func _build_sparks() -> void:
	var sparks := CPUParticles3D.new()
	sparks.position = Vector3(0, 0.10, -0.10)
	sparks.amount = 140
	sparks.lifetime = 0.9
	sparks.local_coords = false
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.22
	sparks.direction = Vector3.UP
	sparks.spread = 35.0
	sparks.initial_velocity_min = 0.25
	sparks.initial_velocity_max = 0.9
	sparks.gravity = Vector3(0, 1.4, 0)
	sparks.scale_amount_min = 0.4
	sparks.scale_amount_max = 1.2
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	sparks.scale_amount_curve = shrink
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.9, 0.5, 1.0))
	ramp.set_color(1, Color(1.0, 0.25, 0.02, 0.0))
	sparks.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(0.011, 0.011)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.vertex_color_use_as_albedo = true
	# soft round motes rather than square flecks
	var dot_ramp := Gradient.new()
	dot_ramp.set_color(0, Color(1, 1, 1, 1))
	dot_ramp.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = dot_ramp
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 32
	dot.height = 32
	sm.albedo_texture = dot
	sm.albedo_color = Color(2.5, 1.4, 0.4)
	quad.material = sm
	sparks.mesh = quad
	head.add_child(sparks)


func _build_wand(parent: Node3D) -> void:
	_mesh(parent, MeshKit.tube(PackedVector3Array([Vector3(0, 0, -0.06), Vector3(0, 0, 0.10), Vector3(0, 0, 0.27)]), [0.011, 0.009, 0.007], 8), Mats.toon(Color(0.36, 0.22, 0.14), {"outline": 0.004}))
	_mesh(parent, MeshKit.ring(0.012, 0.012, Vector2(0.004, 0.004), 12), _m_gold, Vector3(0, 0, 0.02), Vector3(PI / 2.0, 0, 0))
	_mesh(parent, MeshKit.gem(6, 0.5, 1.0, 0.8, 0.1), Mats.toon(Color(1.0, 0.72, 0.15), {"emission": Color(2.4, 1.1, 0.15), "spec": 1.0, "outline": 0.003}),
		Vector3(0, 0, 0.30), Vector3(PI / 2.0, 0, 0), Vector3(0.032, 0.032, 0.032))


## Flick: a fledgling true phoenix who lives in Ember's hair and has opinions.
func _build_flick() -> void:
	flick = PhoenixModel.new()
	flick.scale = Vector3.ONE * 0.22
	flick.position = Vector3(0.035, 0.255, -0.02)
	flick.rotation.y = 0.3
	head.add_child(flick)


## Flick hops up out of her hair for a moment (called when he speaks).
func flick_pop() -> void:
	_flick_pop = 1.6


func _build_gear() -> void:
	# The Sunstone Wand: on her belt until she casts, then in her sword hand.
	_wand_belt = _joint(hips, Vector3(-0.150, 0.10, 0.02), "WandBelt")
	_wand_belt.rotation = Vector3(1.75, 0.0, 0.15)
	_build_wand(_wand_belt)
	_wand_hand = _joint(elbows[1], Vector3(0.004, -0.306, 0.014), "WandHand")
	_wand_hand.rotation.x = 0.1
	_build_wand(_wand_hand)
	_wand_hand.visible = false
	_wand_belt.visible = false

	# The Emberblade, carried in her right hand (blade runs along +Z of the hand).
	sword = _joint(elbows[1], Vector3(0.004, -0.306, 0.014), "Sword")
	sword.rotation.x = 0.30
	var m_blade := Mats.toon(Color(1.0, 0.86, 0.55), {"color2": Color(1.0, 0.45, 0.1), "gradient": 1.0, "emission": Color(0.9, 0.35, 0.05), "spec": 1.0, "rim": 0.8, "outline": 0.004})
	var blade_pts := PackedVector3Array([Vector3(0, 0, 0.05), Vector3(0, 0, 0.30), Vector3(0, 0, 0.66), Vector3(0, 0, 0.80)])
	_mesh(sword, MeshKit.tube(blade_pts, [Vector2(0.026, 0.006), Vector2(0.030, 0.006), Vector2(0.024, 0.005), Vector2(0.001, 0.001)], 8, Vector3.UP), m_blade)
	_mesh(sword, MeshKit.tube(PackedVector3Array([Vector3(0, -0.075, 0.045), Vector3(0, 0.075, 0.045)]), [0.010, 0.010], 8), _m_gold)
	_mesh(sword, MeshKit.tube(PackedVector3Array([Vector3(0, 0, -0.085), Vector3(0, 0, 0.045)]), [0.011, 0.011], 8), Mats.toon(LEATHER))
	_mesh(sword, MeshKit.gem(6, 0.5, 0.8, 0.8, 0.1), Mats.toon(Color(1.0, 0.55, 0.1), {"emission": Color(1.6, 0.6, 0.05), "outline": 0.003}),
		Vector3(0, 0, -0.10), Vector3(PI / 2.0, 0, 0), Vector3(0.03, 0.03, 0.03))
	# The Wingshield, strapped to the outside of her left forearm.
	shield = _joint(elbows[0], Vector3(SHIELD_MOUNT.x, -SHIELD_MOUNT.y, 0.0), "Shield")
	shield.rotation = Vector3(0.0, PI / 2.0, 0.0)
	shield.scale = Vector3.ONE * 0.80
	build_shield(shield)
	_shield_rest = shield.transform
	_shield_fittings = _joint(elbows[0], Vector3.ZERO, "ShieldFittings")
	var strap := Mats.toon(LEATHER, {"outline": 0.004})
	for y: float in [-0.085, -0.185]:
		_mesh(_shield_fittings, MeshKit.ring(0.044, 0.045, Vector2(0.020, 0.007), 18), strap, Vector3(0, y, 0))
		_ball(_shield_fittings, _m_gold, Vector3(-0.046, y, 0.0), Vector3(0.008, 0.012, 0.012))
		# tabs that run from the strap out to the back of the shield
		_mesh(_shield_fittings, MeshKit.tube(PackedVector3Array([Vector3(0.036, y, 0.0), Vector3(_shield_back_x(y, 0.0), y, 0.0)]), [Vector2(0.006, 0.020), Vector2(0.006, 0.024)], 6, Vector3.UP), strap)
	# hand grip: a bar through the fist, bracketed to the shield
	_mesh(_shield_fittings, MeshKit.tube(PackedVector3Array([Vector3(-0.006, -0.306, -0.062), Vector3(-0.006, -0.306, 0.072)]), [0.0095, 0.0095], 8), strap)
	for z: float in [-0.058, 0.068]:
		_mesh(_shield_fittings, MeshKit.tube(PackedVector3Array([Vector3(-0.006, -0.306, z), Vector3(_shield_back_x(-0.300, z), -0.300, z)]), [0.007, 0.008], 6), _m_gold)

	# Wings of flame: hidden until she glides (granted by the Phoenix Plume).
	var m_wing := Mats.flame(Color(0.95, 0.20, 0.03), Color(1.0, 0.80, 0.25), 2.0, 0.004)
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var w := _joint(torso, Vector3(sx * 0.07, 0.40, -0.085), "Wing%d" % i)
		wings.append(w)
		for k in 7:
			var t: float = k / 6.0
			var tip := Vector3(sx * lerpf(0.95, 0.35, t), lerpf(0.30, -0.55, t), -0.10 - 0.10 * sin(t * PI))
			var pts := MeshKit.bezier(Vector3.ZERO, Vector3(sx * 0.25, 0.22 - t * 0.2, -0.10), tip * 0.7 + Vector3(0, 0.08, -0.05), tip, 8)
			_mesh(w, MeshKit.tube(pts, MeshKit.taper(9, Vector2(0.018, 0.006), Vector2(0.075, 0.008), 0.55), 8, Vector3.UP), m_wing)
		w.scale = Vector3.ZERO
		w.visible = false


## Where the back of the carried shield is, measured out from the forearm at a point (y, z) in elbow
## space. Fittings are built to exactly this length so they meet the shield with no gap.
func _shield_back_x(y: float, z: float) -> float:
	var sc: float = 0.80
	var ly: float = (y + SHIELD_MOUNT.y) / sc
	var lx: float = -z / sc
	var t: float = clampf((0.30 - ly) / 0.70, 0.0, 1.0)
	return SHIELD_MOUNT.x + sc * 0.06 * (1.0 - pow(lx / 0.24, 2.0)) * (1.0 - 0.3 * t) + 0.003


## Builds the Wingshield under `parent` (also used for the one on display at the smithy).
func build_shield(parent: Node3D) -> void:
	var face := Mats.toon(Color(0.70, 0.10, 0.10), {"color2": Color(0.38, 0.04, 0.08), "gradient": 1.0, "double_sided": true, "spec": 0.4, "rim": 0.5, "outline": 0.0})
	var trim := Mats.toon(GOLD, {"spec": 0.9, "rim": 0.5, "emission": Color(0.25, 0.14, 0.0), "outline": 0.006})
	_mesh(parent, MeshKit.shield_face(), face)
	_mesh(parent, MeshKit.shield_rim(), trim)
	# emblem: a sunstone with a phoenix's wings spread either side and tail plumes below
	_mesh(parent, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), Mats.toon(Color(1.0, 0.55, 0.1), {"emission": Color(1.8, 0.7, 0.05), "spec": 1.0, "outline": 0.004}),
		Vector3(0, 0.07, 0.066), Vector3.ZERO, Vector3(0.085, 0.085, 0.03))
	for sx: float in [1.0, -1.0]:
		for k in 4:
			var tip := Vector3(sx * (0.19 - k * 0.022), 0.20 - k * 0.075, 0.03)
			var pts := MeshKit.bezier(Vector3(sx * 0.03, 0.07, 0.062), Vector3(sx * 0.09, 0.10 + (3 - k) * 0.02, 0.058), tip * Vector3(0.8, 1.0, 1.0) + Vector3(0, 0.02, 0.015), tip, 6)
			_mesh(parent, MeshKit.tube(pts, MeshKit.taper(7, Vector2(0.008, 0.004), Vector2(0.022, 0.005), 0.5), 6, Vector3.UP), trim)
	for k in 3:
		var a: float = (k - 1) * 0.28
		var tip := Vector3(sin(a) * 0.13, -0.26 + absf(a) * 0.12, 0.022)
		_mesh(parent, MeshKit.tube(MeshKit.bezier(Vector3(0, 0.02, 0.066), Vector3(sin(a) * 0.03, -0.06, 0.06), tip * 0.8 + Vector3(0, 0, 0.02), tip, 6), MeshKit.taper(7, Vector2(0.008, 0.004), Vector2(0.020, 0.005), 0.55), 6, Vector3.RIGHT), trim)


func _build_tail() -> void:
	pass  # reserved: phoenix tail plumes may return as a dungeon reward


# ---------------------------------------------------------------- animation

## Drive the procedural animation. speed in m/s, vel_y for jump/fall posing.
func _swing_lock(piv: Node3D, out: Vector3, d: Vector2) -> void:
	# d = desired tip displacement per unit length (x, z) in head space. A lock may swing outward
	# and sideways freely but not inward, so it never passes through the head, neck or shoulders.
	var o := Vector2(out.x, out.z)
	var radial: float = d.dot(o)
	if radial < -0.02:
		d -= o * (radial + 0.02)
	d = d.limit_length(0.95)
	piv.rotation.x = -d.y
	piv.rotation.z = d.x


## attack: progress 0..1 of a sword swing, or < 0 when not attacking. glide: 0..1.
func animate(delta: float, speed: float, airborne: bool = false, vel_y: float = 0.0, attack: float = -1.0, glide: float = 0.0, guard: float = 0.0) -> void:
	_time += delta
	var accel: float = (speed - _last_speed) / maxf(delta, 0.001)
	_last_speed = speed
	_lean = lerpf(_lean, clampf(accel * 0.012, -0.22, 0.22), 1.0 - exp(-8.0 * delta))
	_run = lerpf(_run, clampf(speed / 5.5, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	_air = lerpf(_air, 1.0 if airborne else 0.0, 1.0 - exp(-12.0 * delta))
	_phase += delta * 11.5 * _run
	var s: float = sin(_phase)
	var c: float = cos(_phase)
	var g: float = _run * (1.0 - _air)
	var idle: float = (1.0 - _run) * (1.0 - _air)
	var breath: float = sin(_time * 1.9)
	var sway: float = sin(_time * 0.55)           # slow weight shift from foot to foot
	var drift: float = sin(_time * 0.37 + 1.3)

	# Hips bounce twice per stride, drop toward the swinging leg and ride over the planted foot.
	hips.position = Vector3(
		s * 0.018 * g + sway * 0.016 * idle,
		HIP_Y + (0.5 - 0.5 * cos(_phase * 2.0)) * 0.048 * g - 0.03 * g + breath * 0.003 - absf(sway) * 0.006 * idle,
		0.0)
	hips.rotation = Vector3(0.0, s * 0.16 * g, -s * 0.07 * g + sway * 0.04 * idle)
	# The torso counter-rotates against the hips, leans into acceleration and breathes.
	torso.rotation = Vector3(
		0.14 * g + _lean + breath * 0.012 - _air * 0.1,
		-s * 0.30 * g + drift * 0.04 * idle,
		s * 0.05 * g - sway * 0.055 * idle)
	torso.scale = Vector3(1.0 + breath * 0.006, 1.0, 1.0 + breath * 0.012)
	head.rotation = Vector3(
		-0.08 * g - _lean * 0.6 + _air * 0.12 + sin(_time * 0.8) * 0.02 * idle,
		s * 0.14 * g + sin(_time * 0.43) * 0.12 * idle,
		sway * 0.03 * idle - s * 0.03 * g)

	for i in 2:
		var sg: float = 1.0 if i == 0 else -1.0
		var sw: float = s * sg
		var relaxed: float = maxf(0.0, -sway * sg)   # the unweighted leg bends a little when idle
		legs[i].rotation.x = lerpf(-sw * 0.74 * g - 0.08 * g - relaxed * 0.10 * idle, -0.55 if i == 0 else 0.25, _air)
		knees[i].rotation.x = lerpf((0.14 + maxf(0.0, c * sg) * 1.35) * g + relaxed * 0.24 * idle, 0.95 if i == 0 else 0.45, _air)
		# Arms swing from the shoulder; the elbow folds more on the forward swing.
		arms[i].rotation.x = lerpf(sw * 0.95 * g + sin(_time * 0.9 + i * 2.0) * 0.04 * idle, -0.5, _air)
		arms[i].rotation.z = sg * lerpf(0.09 + 0.03 * g + breath * 0.012 + maxf(0.0, sway * sg) * 0.03 * idle, 0.95, _air)
		arms[i].rotation.y = -sg * 0.14 * g
		# set all three axes every frame: the guard IK writes a full orientation here and must not linger
		elbows[i].rotation = Vector3(lerpf(-0.28 * (1.0 - g) - (1.05 - 0.35 * sw) * g, -0.5, _air), 0.0, 0.0)

	if _has_shield and shield.visible:
		var carry: float = (1.0 - _air)
		arms[0].rotation.x = lerpf(arms[0].rotation.x, arms[0].rotation.x * 0.30, carry)
		arms[0].rotation.y = lerpf(arms[0].rotation.y, 0.0, carry)
		arms[0].rotation.z = lerpf(arms[0].rotation.z, 0.16, carry)
		elbows[0].rotation.x = lerpf(elbows[0].rotation.x, -0.16 - 0.10 * g, carry)

	# Gliding: arms and legs spread, wings of flame unfurl.
	_glide = lerpf(_glide, glide, 1.0 - exp(-10.0 * delta))
	if _glide > 0.01:
		for i in 2:
			var sg: float = 1.0 if i == 0 else -1.0
			arms[i].rotation = arms[i].rotation.lerp(Vector3(0.2, 0.0, sg * 1.25), _glide)
			elbows[i].rotation.x = lerpf(elbows[i].rotation.x, -0.15, _glide)
			legs[i].rotation.x = lerpf(legs[i].rotation.x, 0.35 + sg * 0.08, _glide)
			knees[i].rotation.x = lerpf(knees[i].rotation.x, 0.25, _glide)
			wings[i].rotation.z = sg * sin(_time * 5.0) * 0.08
		torso.rotation.x = lerpf(torso.rotation.x, 0.45, _glide)
		head.rotation.x = lerpf(head.rotation.x, -0.35, _glide)
	for w in wings:
		w.visible = _glide > 0.02
		w.scale = Vector3.ONE * _glide

	# Guard: the shield goes to a fixed, upright spot in front of her chest and the arm is solved
	# (two-bone IK) to reach it, so it is always centred and never passes through her body.
	_guard = lerpf(_guard, guard, 1.0 - exp(-16.0 * delta))
	shield.transform = _shield_rest
	_shield_fittings.visible = shield.visible
	if _guard > 0.01:
		torso.rotation.x += 0.14 * _guard
		hips.position.y -= 0.05 * _guard
		for i in 2:
			knees[i].rotation.x += 0.22 * _guard
			legs[i].rotation.x -= 0.12 * _guard
		var shoulder: Vector3 = arms[0].position
		var wrist: Vector3 = GUARD_POS + Vector3(-(FOREARM - SHIELD_MOUNT.y), 0.0, -SHIELD_MOUNT.x)
		var to: Vector3 = wrist - shoulder
		var d: float = minf(to.length(), UPPER_ARM + FOREARM - 0.01)
		var dir: Vector3 = to.normalized()
		var along: float = (UPPER_ARM * UPPER_ARM - FOREARM * FOREARM + d * d) / (2.0 * d)
		var out: float = sqrt(maxf(0.0, UPPER_ARM * UPPER_ARM - along * along))
		# the elbow goes where it must for the forearm to run level across the back of the shield
		var pole: Vector3 = GUARD_POS + Vector3(SHIELD_MOUNT.y, -0.04, -SHIELD_MOUNT.x) - shoulder
		pole = (pole - dir * pole.dot(dir)).normalized()
		var elbow_pos: Vector3 = shoulder + dir * along + pole * out
		var upper := _aim_basis(elbow_pos - shoulder, Vector3.RIGHT)
		var fore := _aim_basis(shoulder + dir * d - elbow_pos, Vector3.BACK)   # knuckles forward, into the shield
		arms[0].basis = Basis(arms[0].basis.get_rotation_quaternion().slerp(upper.get_rotation_quaternion(), _guard))
		var fore_local: Basis = upper.inverse() * fore
		elbows[0].basis = Basis(elbows[0].basis.get_rotation_quaternion().slerp(fore_local.get_rotation_quaternion(), _guard))
		# shield: blend from riding the forearm to its fixed guard position (given in torso space)
		var held := Transform3D(Basis.from_euler(Vector3(-0.08, 0.10, 0.0)).scaled(Vector3.ONE * 0.80), GUARD_POS)
		var in_elbow: Transform3D = (arms[0].transform * elbows[0].transform).affine_inverse() * held
		shield.transform = _shield_rest.interpolate_with(in_elbow, smoothstep(0.0, 1.0, _guard))

	# Sword arm: relaxed with the point low when idle; raised and ready beside her when she guards.
	var ready: float = _guard if attack < 0.0 else 0.0
	sword.rotation.x = lerpf(SWORD_REST_TILT, 0.25, maxf(ready, 1.0 if attack >= 0.0 else 0.0))
	if ready > 0.01:
		arms[1].rotation = arms[1].rotation.lerp(Vector3(0.20, -0.85, -0.05), ready)
		elbows[1].rotation.x = lerpf(elbows[1].rotation.x, -1.40, ready)

	# Casting: the wand is in her hand, thrust out in front of her.
	_wand_hand.visible = cast >= 0.0
	_wand_belt.visible = _has_wand and cast < 0.0
	if cast >= 0.0:
		var thrust: float = sin(clampf(cast, 0.0, 1.0) * PI)
		sword.visible = false
		arms[1].rotation = arms[1].rotation.lerp(Vector3(-1.45, 0.0, -0.10), thrust)
		elbows[1].rotation.x = lerpf(elbows[1].rotation.x, -0.12, thrust)
		torso.rotation.y += -0.25 * thrust

	# Flick rides in her hair; when he talks he hops up and flaps.
	_flick_pop = maxf(0.0, _flick_pop - delta)
	var up: float = sin(clampf(_flick_pop / 1.6, 0.0, 1.0) * PI)
	flick.position.y = 0.255 + up * 0.10 + absf(sin(_time * 9.0)) * 0.03 * up
	flick.rotation.y = 0.3 + sin(_time * 1.1) * 0.5
	flick.animate(delta, 0.0, up)

	# Sword swing: wind up over the shoulder, cut down and through.
	if attack >= 0.0:
		var cut: float = smoothstep(0.12, 0.55, attack)
		arms[1].rotation = Vector3(lerpf(-2.7, 0.45, cut), 0.0, -0.20)
		elbows[1].rotation.x = lerpf(-1.0, -0.10, cut)
		torso.rotation.y += lerpf(0.45, -0.40, cut)
		torso.rotation.x += lerpf(-0.12, 0.28, cut)
		arms[0].rotation.x = lerpf(-0.4, 0.5, cut)

	var hip_angles := Vector2(legs[0].rotation.x, legs[1].rotation.x)
	_m_lower.set_shader_parameter("hip_angle", hip_angles)
	(_m_lower.next_pass as ShaderMaterial).set_shader_parameter("hip_angle", hip_angles)

	# Hair: three spring bones of different stiffness hang off the head; each lock follows one.
	var lift: float = clampf(-vel_y * 0.04, -0.4, 0.6) * _air
	var swing: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	if head.is_inside_tree():
		var head_inv: Basis = head.global_basis.inverse()
		var anchor: Vector3 = head.global_transform * Vector3(0, 0.05, -0.05)
		for k in 3:
			swing[k] = (head_inv * _hair_springs[k].step(anchor, delta)).limit_length(0.22) * HAIR_SWING
	for i in hair_back.size():
		var ph: float = float(i) * 1.7
		var sp: Vector3 = swing[i % 3]
		var out: Vector3 = _hair_back_out[i]
		var d := Vector2(sp.x + 0.03 * sin(_time * 1.3 + ph * 0.7), sp.z - 0.30 * g - lift - 0.03 * sin(_time * 1.6 + ph))
		d += Vector2(out.x, out.z) * maxf(0.0, sp.y) * 0.7
		_swing_lock(hair_back[i], out, d)
	for i in hair_front.size():
		var sp: Vector3 = swing[i % 3] * 0.6
		_swing_lock(hair_front[i], _hair_front_out[i], Vector2(sp.x, sp.z - 0.10 * g - lift * 0.5 - 0.03 * sin(_time * 1.7 + i)))

	_jiggle(_m_torso, torso, BUST_CENTER, _bust_springs, BUST_LIMIT, delta)

	_blink -= delta
	if _blink < -0.12:
		_blink = _rng.randf_range(2.0, 5.0)
	var lid: float = 0.12 if _blink < 0.0 else 1.0
	for e in eyes:
		e.scale.y = EYE_H * lid
