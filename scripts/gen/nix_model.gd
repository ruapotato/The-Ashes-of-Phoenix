class_name NixModel
extends Node3D
## Nix, the half-phoenix heroine. Built entirely from code; faces +Z, feet at y = 0.
## Tweak the palette and proportions below - nothing here comes from an asset file.

const SKIN := Color(0.98, 0.72, 0.58)
const HAIR_ROOT := Color(0.78, 0.05, 0.03)
const HAIR_TIP := Color(1.0, 0.42, 0.05)
const TUNIC := Color(0.74, 0.11, 0.10)
const TUNIC_DARK := Color(0.50, 0.06, 0.09)
const GOLD := Color(1.0, 0.74, 0.22)
const LEGGING := Color(0.22, 0.14, 0.16)
const BOOT := Color(0.36, 0.19, 0.11)
const LEATHER := Color(0.45, 0.25, 0.14)

const HIP_Y := 1.01
const EYE_W := 0.0300
const EYE_H := 0.0300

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
var _rng := RandomNumberGenerator.new()

var _time := 0.0
var _phase := 0.0
var _run := 0.0
var _air := 0.0
var _blink := 2.0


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
	_m_fringe = Mats.toon(HAIR_ROOT, {"color2": Color(0.95, 0.22, 0.04), "gradient": 0.8, "grad_pow": 2.0, "rim": 0.5, "rim_color": Color(1.0, 0.6, 0.3), "outline_color": Color(0.30, 0.03, 0.02)})
	_build_body()
	_build_head()
	_build_hair()
	_build_tail()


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
	var m_legging := Mats.toon(LEGGING, {"rim": 0.45, "rim_color": Color(0.8, 0.5, 0.6), "outline": 0.004, "shade_soft": 0.10})
	var m_legging_soft := Mats.toon(LEGGING, {"rim": 0.45, "rim_color": Color(0.8, 0.5, 0.6), "outline": 0.0})
	var m_boot := Mats.toon(BOOT, {"rim": 0.2})
	var m_leather := Mats.toon(LEATHER)
	var m_sole := Mats.toon(Color(0.16, 0.09, 0.06))

	# Hips and seat sculpted as one continuous mesh (y relative to hips).
	_mesh(hips, MeshKit.shaped_column([
		[-0.180, 0.020, 0.015, 0.015], [-0.158, 0.110, 0.050, 0.080, 0.0, 0.34], [-0.125, 0.154, 0.078, 0.128, 0.0, 0.36],
		[-0.085, 0.166, 0.094, 0.154, 0.0, 0.32], [-0.040, 0.171, 0.106, 0.160, 0.0, 0.24], [0.010, 0.164, 0.110, 0.144, 0.0, 0.12],
		[0.070, 0.138, 0.102, 0.108, 0.0, 0.03], [0.135, 0.104, 0.084, 0.084], [0.165, 0.085, 0.066, 0.066],
	], 36), m_legging)
	_mesh(torso, MeshKit.column([
		[0.10, 0.09, 0.07], [0.135, 0.100, 0.082], [0.21, 0.106, 0.086], [0.30, 0.126, 0.094], [0.385, 0.140, 0.090],
		[0.45, 0.134, 0.080], [0.492, 0.072, 0.058], [0.51, 0.04, 0.04],
	], 24), _m_tunic)
	_ball(torso, _m_tunic, Vector3(0.056, 0.322, 0.050), Vector3(0.052, 0.048, 0.046))
	_ball(torso, _m_tunic, Vector3(-0.056, 0.322, 0.050), Vector3(0.052, 0.048, 0.046))
	# Neck and collar.
	_mesh(torso, MeshKit.column([[0.46, 0.046, 0.044], [0.52, 0.040, 0.040], [0.60, 0.041, 0.042]], 14), _m_skin)
	_mesh(torso, MeshKit.ring(0.062, 0.052, Vector2(0.012, 0.012)), _m_gold, Vector3(0, 0.495, 0.0), Vector3(0.12, 0, 0))
	# Chest emblem: a little sunstone clasp.
	_mesh(torso, MeshKit.gem(6, 0.5, 0.7, 0.9, 0.05), Mats.toon(Color(1.0, 0.55, 0.1), {"emission": Color(1.6, 0.6, 0.05), "spec": 1.0, "outline": 0.004}),
		Vector3(0, 0.395, 0.094), Vector3(0.1, 0, 0), Vector3(0.026, 0.030, 0.014))
	# Belt with buckle, and a short sash at one hip (leaves her silhouette clear).
	_mesh(torso, MeshKit.ring(0.108, 0.088, Vector2(0.020, 0.009)), m_leather, Vector3(0, 0.125, 0))
	_ball(torso, _m_gold, Vector3(0, 0.125, 0.091), Vector3(0.024, 0.024, 0.009))

	# Legs.
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var leg := _joint(hips, Vector3(sx * 0.082, -0.035, 0), "Leg%d" % i)
		leg.scale.y = 1.10
		legs.append(leg)
		_mesh(leg, MeshKit.column([[0.05, 0.05, 0.05], [0.0, 0.082, 0.088], [-0.07, 0.086, 0.092], [-0.16, 0.079, 0.084], [-0.30, 0.060, 0.063], [-0.41, 0.050, 0.052], [-0.43, 0.03, 0.03]], 16), m_legging)
		var knee := _joint(leg, Vector3(0, -0.41, 0), "Knee%d" % i)
		knees.append(knee)
		_ball(knee, m_boot, Vector3.ZERO, Vector3(0.054, 0.056, 0.056))
		_mesh(knee, MeshKit.column([[0.02, 0.050, 0.052], [-0.10, 0.057, 0.064], [-0.24, 0.045, 0.048], [-0.38, 0.038, 0.042], [-0.42, 0.036, 0.04]], 16), m_boot)
		# boot cuff + gold trim
		_mesh(knee, MeshKit.column([[0.065, 0.066, 0.068], [0.0, 0.060, 0.062], [-0.04, 0.056, 0.060]], 16, false, false),
			Mats.toon(BOOT.lightened(0.12), {"double_sided": true}))
		_mesh(knee, MeshKit.ring(0.067, 0.069, Vector2(0.007, 0.007), 20), _m_gold, Vector3(0, 0.065, 0))
		# foot
		_ball(knee, m_boot, Vector3(0, -0.435, 0.045), Vector3(0.046, 0.040, 0.098))
		_ball(knee, m_sole, Vector3(0, -0.462, 0.04), Vector3(0.048, 0.014, 0.100))

	# Arms.
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var arm := _joint(torso, Vector3(sx * 0.158, 0.425, 0), "Arm%d" % i)
		arm.rotation.z = sx * 0.13
		arms.append(arm)
		_mesh(arm, MeshKit.column([[0.02, 0.036, 0.038], [-0.03, 0.043, 0.045], [-0.14, 0.038, 0.040], [-0.25, 0.032, 0.033], [-0.27, 0.02, 0.02]], 14), _m_skin)
		# short puffed sleeve with gold edge
		_ball(arm, _m_tunic, Vector3(0, 0.0, 0), Vector3(0.052, 0.050, 0.052))
		_mesh(arm, MeshKit.ring(0.044, 0.046, Vector2(0.006, 0.006), 18), _m_gold, Vector3(0, -0.045, 0))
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
		# hand
		_ball(elbow, _m_skin, Vector3(0, -0.27, 0.004), Vector3(0.020, 0.046, 0.030))
		_ball(elbow, _m_skin, Vector3(sx * -0.004, -0.262, 0.03), Vector3(0.011, 0.026, 0.012), Vector3(-0.5, 0, 0))


# ---------------------------------------------------------------- head

func _build_head() -> void:
	head = _joint(torso, Vector3(0, 0.535, 0), "Head")
	head.scale = Vector3.ONE * 0.93
	var c := Vector3(0, 0.115, 0.004)  # centre of the skull relative to the neck joint
	var face := _joint(head, c, "Face")
	# Anime-style head: round cranium, soft cheeks, small chin set forward.
	_mesh(face, MeshKit.shaped_column([
		[-0.126, 0.012, 0.014, 0.012, 0.046], [-0.114, 0.034, 0.032, 0.030, 0.040], [-0.092, 0.057, 0.050, 0.052, 0.030],
		[-0.062, 0.077, 0.072, 0.076, 0.018], [-0.026, 0.091, 0.089, 0.096, 0.008], [0.015, 0.099, 0.098, 0.108],
		[0.060, 0.100, 0.098, 0.112], [0.095, 0.090, 0.088, 0.102], [0.120, 0.068, 0.066, 0.078],
		[0.138, 0.036, 0.036, 0.042], [0.146, 0.010, 0.010, 0.010],
	], 32), _m_skin)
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
	_ball(face, Mats.toon(SKIN, {"outline": 0.0}), Vector3(0, -0.058, 0.0905), Vector3(0.0065, 0.008, 0.009), Vector3(-0.3, 0, 0))
	# small soft smile
	var m_lip := Mats.toon(Color(0.86, 0.38, 0.38), {"outline": 0.0, "rim": 0.2})
	var mouth := MeshKit.tube(PackedVector3Array([
		Vector3(-0.020, -0.0820, 0.0780), Vector3(-0.010, -0.0855, 0.0815), Vector3(0, -0.0862, 0.0828),
		Vector3(0.010, -0.0855, 0.0815), Vector3(0.020, -0.0820, 0.0780)]),
		[0.0010, Vector2(0.0022, 0.0030), Vector2(0.0022, 0.0034), Vector2(0.0022, 0.0030), 0.0010], 6, Vector3.BACK)
	_mesh(face, mouth, m_lip)
	_ball(face, m_lip, Vector3(0, -0.0905, 0.0800), Vector3(0.0085, 0.0032, 0.0045))


# ---------------------------------------------------------------- hair

## Point on the scalp. theta: azimuth from the face (+Z) toward +X. phi: elevation.
func _scalp(theta: float, phi: float, push: float = 0.0) -> Vector3:
	var r := Vector3(0.104 + push, 0.134 + push, 0.114 + push)
	return Vector3(0, 0.125, -0.004) + Vector3(r.x * cos(phi) * sin(theta), r.y * sin(phi), r.z * cos(phi) * cos(theta))


func _lock(parent: Node3D, pts: PackedVector3Array, root: Vector2, mid: Vector2, hint: Vector3, peak := 0.35) -> MeshInstance3D:
	return _mesh(parent, MeshKit.tube(pts, MeshKit.taper(pts.size(), root, mid, peak), 10, hint), _m_hair)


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
	_mesh(piv, MeshKit.tube(pts, MeshKit.taper(pts.size(), Vector2(r * 0.8, r * 0.6), Vector2(r * 1.25, r * 0.85), 0.6), 8, out), _m_hair)


func _build_hair() -> void:
	var m_cap := Mats.toon(HAIR_ROOT, {"rim": 0.4, "rim_color": Color(1.0, 0.5, 0.2), "outline_color": Color(0.30, 0.03, 0.02)})
	# skull cap
	_ball(head, m_cap, Vector3(0, 0.150, -0.024), Vector3(0.114, 0.126, 0.124))

	# Fringe: swept locks over the forehead.
	var fringe: Array = [[-1.05, 0.25], [-0.72, 0.18], [-0.40, 0.14], [-0.10, 0.20], [0.22, -0.16], [0.52, -0.2], [0.82, -0.18], [1.08, -0.22]]
	for f: Array in fringe:
		var th: float = f[0]
		var sweep: float = f[1]
		var p0 := _scalp(th * 0.55, 1.15, 0.004)
		var p1 := _scalp(th * 0.9, 0.80, 0.030)
		var p2 := _scalp(th + sweep * 0.5, 0.42, 0.030)
		var p3 := _scalp(th + sweep, 0.10 + absf(th) * 0.05 - _rng.randf() * 0.08, 0.016)
		var hint := Vector3(cos(th), 0, -sin(th))
		_lock(head, MeshKit.bezier(p0, p1, p2, p3, 9), Vector2(0.030, 0.014), Vector2(0.034, 0.013), hint, 0.45).material_override = _m_fringe

	# Wild, flowing mane of curls: big volume, falling to the shoulder blades.
	var total: int = 44
	for k in total:
		var u: float = fposmod(k * 0.6180339, 1.0)
		var th: float = lerpf(1.05, TAU - 1.05, u)
		var phi: float = lerpf(0.05, 1.30, fposmod(k * 0.381966 + 0.13, 1.0))
		var out := Vector3(sin(th), 0, cos(th))
		var p0 := _scalp(th, phi, -0.006)
		var frontness: float = maxf(0.0, cos(th))   # locks near the face stay shorter
		var length: float = 0.40 + 0.11 * phi / 1.3 + _rng.randf_range(-0.05, 0.07) - frontness * 0.16
		var puff: float = 0.07 + 0.05 * _rng.randf() + 0.03 * sin(phi)
		var p1 := out * puff + Vector3(0, 0.05, 0)
		var p2 := out * (puff + 0.07) + Vector3(0, -length * 0.45, -0.01)
		var p3 := out * (puff + 0.02 + _rng.randf() * 0.07) + Vector3(_rng.randf_range(-0.04, 0.04), -length, -0.03 + frontness * 0.06)
		var piv := _joint(head, p0)
		if frontness > 0.2:
			hair_front.append(piv)
		else:
			hair_back.append(piv)
		_curl(piv, p1, p2, p3, out, _rng.randf_range(0.022, 0.034), length / _rng.randf_range(0.19, 0.25), _rng.randf_range(0.030, 0.040))

	# Phoenix crest feathers sweeping back from each temple.
	var m_crest := Mats.flame(Color(0.85, 0.10, 0.03), Color(1.0, 0.70, 0.15), 1.0)
	for sx: float in [1.0, -1.0]:
		for k in 3:
			var th: float = sx * (1.45 + k * 0.10)
			var p0 := _scalp(th, 0.38 + k * 0.16, 0.012)
			var dir := Vector3(sx * (0.07 + k * 0.012), 0.05 + k * 0.045, -0.16 + k * 0.02)
			var pts := MeshKit.bezier(p0, p0 + dir * 0.35 + Vector3(sx * 0.02, 0, 0), p0 + dir * 0.75 + Vector3(sx * 0.015, 0.02, 0), p0 + dir * (1.25 - k * 0.12), 8)
			_mesh(head, MeshKit.tube(pts, MeshKit.taper(9, Vector2(0.010, 0.004), Vector2(0.024, 0.005), 0.4), 8, Vector3.UP), m_crest)


# ---------------------------------------------------------------- tail feathers

func _build_tail() -> void:
	pass  # reserved: phoenix tail plumes may return as a dungeon reward


# ---------------------------------------------------------------- animation

## Drive the procedural animation. speed in m/s, vel_y for jump/fall posing.
func animate(delta: float, speed: float, airborne: bool = false, vel_y: float = 0.0) -> void:
	_time += delta
	_run = lerpf(_run, clampf(speed / 5.5, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	_air = lerpf(_air, 1.0 if airborne else 0.0, 1.0 - exp(-12.0 * delta))
	_phase += delta * 11.5 * _run
	var s: float = sin(_phase)
	var c: float = cos(_phase)
	var g: float = _run * (1.0 - _air)
	var breath: float = sin(_time * 1.9)

	hips.position.y = HIP_Y + absf(c) * 0.035 * g - 0.02 * g + breath * 0.003
	hips.rotation.y = s * 0.10 * g
	torso.rotation = Vector3(0.16 * g + breath * 0.008 - _air * 0.1, -s * 0.22 * g, 0)
	head.rotation = Vector3(-0.10 * g + _air * 0.12, s * 0.10 * g + sin(_time * 0.5) * 0.04 * (1.0 - g), 0)

	for i in 2:
		var sg: float = 1.0 if i == 0 else -1.0
		var sw: float = s * sg
		legs[i].rotation.x = lerpf(-sw * 0.85 * g, -0.55 if i == 0 else 0.25, _air)
		knees[i].rotation.x = lerpf((0.12 + maxf(0.0, c * sg) * 1.25) * g, 0.95 if i == 0 else 0.45, _air)
		arms[i].rotation.x = lerpf(sw * 0.80 * g, -0.5, _air)
		arms[i].rotation.z = sg * lerpf(0.13 + 0.10 * g + breath * 0.01, 0.95, _air)
		elbows[i].rotation.x = lerpf(-0.18 - 0.85 * g, -0.5, _air)

	var lift: float = clampf(-vel_y * 0.04, -0.4, 0.6) * _air
	for i in hair_back.size():
		var ph: float = float(i) * 1.7
		hair_back[i].rotation.x = 0.03 * sin(_time * 1.6 + ph) + 0.55 * g + lift + 0.04 * sin(_phase * 2.0 + ph) * g
		hair_back[i].rotation.z = 0.03 * sin(_time * 1.3 + ph * 0.7)
	for i in hair_front.size():
		hair_front[i].rotation.x = 0.03 * sin(_time * 1.7 + i) + 0.22 * g + lift * 0.5
	for i in tail.size():
		tail[i].rotation.x = 0.05 * sin(_time * 2.0 + i * 1.3) + 0.45 * g + lift
		tail[i].rotation.y = (i - 1) * 0.42 + 0.06 * sin(_time * 1.4 + i)

	_blink -= delta
	if _blink < -0.12:
		_blink = _rng.randf_range(2.0, 5.0)
	var lid: float = 0.12 if _blink < 0.0 else 1.0
	for e in eyes:
		e.scale.y = EYE_H * lid
