class_name EarwigModel
extends Node3D
## Pinch, the giant earwig Ember rides. Built and animated entirely from code; faces +Z, feet at y = 0.
##
## Nothing is a baked clip:
##   - the abdomen is a chain of plates dragged behind the thorax (it lags and curls through turns),
##   - six legs step in an alternating tripod gait, each foot planted on the terrain and solved with
##     a two-bone IK, the cadence matched to how fast the body really moves,
##   - antennae and pincers ride on springs, the tail can whip round and snap,
##   - standing still she twitches, grooms an antenna, clacks her pincers and watches Ember.
##
## The owner (scripts/world/earwig.gd, or a test) moves this node, then calls animate() once a frame.

signal footfall(strength: float)     # a tripod of feet has just landed
signal snapped(at: Vector3)          # the pincers have just shut (world position of the tips)

const CHESTNUT := Color(0.44, 0.16, 0.07)
const CHESTNUT_DARK := Color(0.25, 0.08, 0.05)
const AMBER := Color(0.98, 0.60, 0.14)
const HONEY := Color(1.0, 0.80, 0.40)
const CREAM := Color(0.98, 0.86, 0.62)
const SADDLE := Color(0.72, 0.13, 0.11)
const BLANKET := Color(0.13, 0.42, 0.44)
const GOLD := Color(1.0, 0.74, 0.22)

const BODY_Y := 0.56                 # height of the thorax's centre line over the ground
const N_SEG := 8                     # abdomen plates
const SEAT := Vector3(0.0, 0.228, 0.56)   # top of the saddle, in thorax space
const L_FEMUR := 0.56
const L_TIBIA := 0.76
const SWING := 0.40                  # part of a stride a foot spends in the air
const SEG_W: Array[float] = [0.262, 0.300, 0.325, 0.332, 0.318, 0.288, 0.248, 0.202]
const SEG_H: Array[float] = [0.156, 0.170, 0.180, 0.182, 0.172, 0.156, 0.136, 0.116]
const SEG_LEN: Array[float] = [0.180, 0.188, 0.192, 0.192, 0.186, 0.178, 0.170, 0.180]
const TAIL_ANCHOR := Vector3(0.0, 0.0, -0.06)     # where the abdomen joins the thorax
const BIT := Vector3(0.150, 0.015, 0.275)          # where a rein meets the bridle, in head space
const REIN_REST := Vector3(0.075, 0.262, 0.80)    # where the reins lie when nobody holds them (thorax space)


class Leg:
	var side := 1.0
	var pair := 0
	var anchor := Vector3.ZERO       # thorax space
	var home := Vector3.ZERO         # model space, on the ground
	var off := 0.0                   # place in the stride
	var femur: Node3D
	var tibia: Node3D
	var tarsus: Node3D
	var cur := Vector3.ZERO          # where the foot is (world)
	var from := Vector3.ZERO
	var planted := true
	var tip := Vector3.ZERO          # where the drawn foot ended up (world)
	var over := Vector3.ZERO         # a pose that overrides the step (model space), e.g. grooming
	var over_w := 0.0


## A damped scalar spring.
class Spr:
	var x := 0.0
	var v := 0.0

	func step(target: float, k: float, d: float, dt: float) -> float:
		dt = minf(dt, 0.05)
		var h: float = dt / 3.0
		for i in 3:
			v += ((target - x) * k - v * d) * h
			x += v * h
		return x


var ground: Callable                 # (x, z) -> height of the ground in the world; flat if unset
var body: Node3D                     # the thorax: saddle, legs and head hang off this
var head: Node3D
var seat: Node3D
var ridden := false
var alarm := 0.0                     # 0 calm .. 1 frightened: tail up, pincers wide, antennae back
var gaze := Vector3.ZERO             # something to look at (world)
var gaze_w := 0.0
var air := 0.0                       # 1 while she is off the ground
var rein_hands: Array[Vector3] = []  # world positions of the rider's fists (two), or empty
var phase := 0.0                     # the stride, 0..1 (read by the rider so she moves with the gait)
var cadence := 0.0                   # strides per second
var bounce := 0.0                    # how far the saddle is from rest (m), for the rider
var lean := 0.0                      # roll into a turn (rad)
var pincer_open := 0.12              # what the pincers return to
var foot_error := 0.0                # worst gap between a planted foot and the ground this frame (m)
var idle_enabled := true

var _legs: Array[Leg] = []
var _seg: Array[Node3D] = []
var _chain: Array[Vector3] = []
var _chain_ok := false
var _legs_ok := false
var _cerci: Array[Node3D] = []
var _ant: Array = []                 # per antenna: Array of joint nodes
var _ant_spring: Array[Spring3] = []
var _ant_twitch: Array[Spr] = []
var _eyes: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _jaws: Array[Node3D] = []
var _reins: Array[MeshInstance3D] = []
var _rein_knot: MeshInstance3D
var _ball: SphereMesh
var _rng := RandomNumberGenerator.new()

var _time := 0.0
var _speed := 0.0
var _stepping := false
var _settle := 0.0
var _squash := Spr.new()
var _lean := Spr.new()
var _head_yaw := Spr.new()
var _head_pitch := Spr.new()
var _pincer := Spr.new()
var _pincer_goal := 0.12
var _tail_up := Spr.new()
var _tail_wag := 0.0
var _was_air := false
var _blink := 2.0
var _lid := 0.0
var _jaw := 0.0
var _chitter := 0.0
# the whip
var _whip_t := -1.0
var _whip_side := 1.0
var _whip_snapped := false
# idle
var _idle_t := 0.0
var _next_idle := 2.5
var _idle := ""
var _idle_clock := 0.0
var _idle_len := 0.0
var _idle_side := 0
var _look := Vector2.ZERO
var _look_timer := 1.0
var _eat := 0.0
var _rein_sag := 0.035
var _crouch := 0.0


func _init() -> void:
	_rng.seed = 4242
	_ball = SphereMesh.new()
	_ball.radius = 1.0
	_ball.height = 2.0
	_ball.radial_segments = 24
	_ball.rings = 12
	_pincer.x = 0.12
	_build()


# ---------------------------------------------------------------- building

func _part(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, scl := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _joint(parent: Node3D, pos := Vector3.ZERO) -> Node3D:
	var j := Node3D.new()
	j.position = pos
	parent.add_child(j)
	return j


## A body section swept along Z. profile entries: [z, half width, half height, y offset = 0].
func _hull(profile: Array, segs: int = 22) -> ArrayMesh:
	var pts := PackedVector3Array()
	var radii: Array = []
	for e: Array in profile:
		var y: float = e[3] if e.size() > 3 else 0.0
		pts.append(Vector3(0.0, y, float(e[0])))
		radii.append(Vector2(float(e[1]), float(e[2])))
	return MeshKit.tube(pts, radii, segs, Vector3.RIGHT)


func _build() -> void:
	var shell := Mats.toon(CHESTNUT, {"spec": 0.30, "rim": 0.55, "rim_color": Color(1.0, 0.62, 0.30), "outline": 0.011, "outline_color": Color(0.13, 0.04, 0.03), "shade_soft": 0.10})
	var shell_dark := Mats.toon(CHESTNUT_DARK, {"spec": 0.30, "rim": 0.5, "rim_color": Color(1.0, 0.55, 0.25), "outline": 0.010})
	var plate := Mats.toon(CHESTNUT, {"color2": AMBER, "gradient": 1.0, "grad_pow": 4.0, "spec": 0.28, "rim": 0.55, "rim_color": Color(1.0, 0.62, 0.30), "outline": 0.011, "shade_soft": 0.10})
	var amber := Mats.toon(AMBER, {"spec": 0.9, "rim": 0.5, "rim_color": Color(1.0, 0.9, 0.6), "outline": 0.009, "outline_color": Color(0.30, 0.10, 0.03)})
	var case_mat := Mats.toon(Color(0.86, 0.50, 0.20), {"color2": Color(0.62, 0.28, 0.10), "gradient": 1.0, "grad_pow": 1.2, "spec": 0.3, "rim": 0.5, "rim_color": Color(1.0, 0.8, 0.5), "outline": 0.010, "outline_color": Color(0.25, 0.08, 0.03)})
	var honey := Mats.toon(HONEY, {"color2": AMBER, "gradient": 1.0, "grad_pow": 1.6, "spec": 0.3, "rim": 0.45, "outline": 0.008, "outline_color": Color(0.35, 0.14, 0.04)})
	var cream := Mats.toon(CREAM, {"rim": 0.3, "outline": 0.008, "outline_color": Color(0.35, 0.16, 0.06), "under_shade": 0.42})
	var leg_mat := Mats.toon(Color(1.0, 0.70, 0.26), {"color2": AMBER.darkened(0.15), "gradient": 1.0, "grad_pow": 1.3, "spec": 0.8, "rim": 0.45, "outline": 0.008, "outline_color": Color(0.32, 0.12, 0.04)})
	var shin_mat := Mats.toon(AMBER, {"color2": CHESTNUT, "gradient": 1.0, "grad_pow": 1.5, "spec": 0.8, "rim": 0.45, "outline": 0.008, "outline_color": Color(0.20, 0.06, 0.03)})
	var gold := Mats.toon(GOLD, {"spec": 0.9, "rim": 0.5, "emission": Color(0.25, 0.14, 0.0), "outline": 0.006})
	var leather := Mats.toon(SADDLE, {"color2": SADDLE.darkened(0.35), "gradient": 1.0, "spec": 0.35, "rim": 0.4, "outline": 0.008})
	var strap := Mats.toon(Color(0.40, 0.21, 0.12), {"outline": 0.005})
	var cloth := Mats.toon(BLANKET, {"color2": BLANKET.darkened(0.3), "gradient": 1.0, "rim": 0.3, "outline": 0.008})

	body = _joint(self, Vector3(0, BODY_Y, 0))

	# ---- thorax: the shield behind the head (pronotum), then the part that carries the wing-cases
	_part(body, _hull([[0.47, 0.10, 0.09], [0.50, 0.215, 0.140], [0.60, 0.245, 0.152], [0.74, 0.238, 0.150], [0.86, 0.185, 0.128], [0.93, 0.115, 0.098], [0.97, 0.06, 0.06]]), shell)
	# a pale border under the shield, peeping out all round - earwigs really have one
	_part(body, _hull([[0.49, 0.20, 0.05], [0.56, 0.272, 0.062], [0.74, 0.264, 0.062], [0.87, 0.205, 0.055], [0.945, 0.12, 0.045]], 20), honey, Vector3(0, 0.012, 0))
	_part(body, _hull([[-0.20, 0.12, 0.09], [-0.14, 0.235, 0.140], [0.0, 0.258, 0.150], [0.22, 0.262, 0.150], [0.42, 0.250, 0.146], [0.52, 0.19, 0.12]]), shell_dark)
	# belly: paler, and a little lower, so she is two-toned from the side
	_part(body, _hull([[-0.22, 0.10, 0.06], [-0.10, 0.19, 0.10], [0.30, 0.20, 0.105], [0.70, 0.18, 0.10], [0.92, 0.09, 0.07]], 18), cream, Vector3(0, -0.062, 0))
	# neck: a soft amber collar
	_part(body, _hull([[0.90, 0.105, 0.088], [0.98, 0.098, 0.082], [1.06, 0.105, 0.088]], 16), honey)
	# wing-cases: two short leathery covers, with the tips of the folded wings showing behind them
	for sx: float in [1.0, -1.0]:
		var case_pts := MeshKit.bezier(Vector3(sx * 0.105, 0.118, 0.43), Vector3(sx * 0.125, 0.150, 0.34), Vector3(sx * 0.130, 0.150, 0.16), Vector3(sx * 0.110, 0.120, 0.035), 8)
		_part(body, MeshKit.tube(case_pts, MeshKit.taper(9, Vector2(0.085, 0.022), Vector2(0.128, 0.040), 0.45, 0.03), 14, Vector3.RIGHT), case_mat)
		var wing_pts := MeshKit.bezier(Vector3(sx * 0.10, 0.122, 0.08), Vector3(sx * 0.105, 0.138, 0.0), Vector3(sx * 0.10, 0.136, -0.08), Vector3(sx * 0.085, 0.120, -0.150), 6)
		_part(body, MeshKit.tube(wing_pts, MeshKit.taper(7, Vector2(0.05, 0.010), Vector2(0.066, 0.018), 0.4, 0.012), 10, Vector3.RIGHT), honey)
	_build_saddle(leather, cloth, gold, strap)
	_build_head(shell, amber, honey, shin_mat, gold, strap)
	_build_abdomen(plate, amber, cream)
	_build_legs(leg_mat, shin_mat, shell)
	_build_reins(strap)


func _build_saddle(leather: Material, cloth: Material, gold: Material, strap: Material) -> void:
	# a blanket cinched round the shield, a padded seat with a raised back, a bedroll behind
	_part(body, _hull([[0.415, 0.232, 0.150], [0.44, 0.262, 0.166], [0.60, 0.268, 0.170], [0.76, 0.258, 0.166], [0.83, 0.215, 0.148], [0.85, 0.19, 0.134]], 22), cloth, Vector3(0, 0.004, 0))
	for z: float in [0.425, 0.838]:
		var rw: float = 0.250 if z < 0.6 else 0.212
		var rh: float = 0.162 if z < 0.6 else 0.148
		_part(body, MeshKit.ring(rw, rh, Vector2(0.012, 0.012), 28, 6), gold, Vector3(0, 0.004, z), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	# seat: low in the middle, rising to the cantle
	_part(body, _hull([[0.36, 0.06, 0.03, 0.262], [0.40, 0.150, 0.060, 0.240], [0.47, 0.172, 0.050, 0.196], [0.58, 0.166, 0.040, 0.186], [0.70, 0.130, 0.034, 0.184], [0.79, 0.070, 0.026, 0.180], [0.82, 0.02, 0.012, 0.178]], 18), leather)
	_part(body, MeshKit.tube(PackedVector3Array([Vector3(-0.150, 0.215, 0.405), Vector3(-0.09, 0.288, 0.385), Vector3(0, 0.310, 0.378), Vector3(0.09, 0.288, 0.385), Vector3(0.150, 0.215, 0.405)]), [0.018, 0.020, 0.021, 0.020, 0.018], 8, Vector3.BACK), gold)
	# bedroll
	_part(body, MeshKit.tube(PackedVector3Array([Vector3(-0.21, 0.205, 0.27), Vector3(0.21, 0.205, 0.27)]), [0.062, 0.062], 14, Vector3.UP), cloth)
	for sx: float in [1.0, -1.0]:
		_part(body, MeshKit.ring(0.064, 0.064, Vector2(0.010, 0.006), 16, 6), strap, Vector3(sx * 0.12, 0.205, 0.27), Vector3.ONE, Vector3(0, 0, PI / 2.0))
		# stirrup: a strap from the front of the blanket down to a gold hoop beside the neck
		var top := Vector3(sx * 0.215, 0.085, 0.80)
		var hoop := Vector3(sx * 0.315, -0.215, 0.925)
		_part(body, MeshKit.tube(PackedVector3Array([top, top.lerp(hoop, 0.5) + Vector3(sx * 0.02, 0, 0), hoop + Vector3(0, 0.07, 0)]), [Vector2(0.006, 0.016), Vector2(0.006, 0.014), Vector2(0.006, 0.012)], 6, Vector3.RIGHT), strap)
		_part(body, MeshKit.ring(0.062, 0.070, Vector2(0.010, 0.010), 16, 6), gold, hoop, Vector3.ONE, Vector3(0.0, 0.0, PI / 2.0))
		_part(body, MeshKit.tube(PackedVector3Array([hoop + Vector3(0, -0.062, -0.06), hoop + Vector3(0, -0.062, 0.07)]), [Vector2(0.030, 0.008), Vector2(0.030, 0.008)], 6, Vector3.RIGHT), gold)
		# tassels on the blanket's corners
		_part(body, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.262, -0.02, 0.44), Vector3(sx * 0.272, -0.08, 0.44), Vector3(sx * 0.270, -0.13, 0.445)]), [0.012, 0.016, 0.004], 6), gold)
	seat = _joint(body, SEAT)


func _build_head(shell: Material, amber: Material, honey: Material, shin_mat: Material, gold: Material, strap: Material) -> void:
	head = _joint(body, Vector3(0, 0.0, 1.03))
	head.scale = Vector3.ONE * 1.22
	# a heart-shaped head: broad across the eyes, tapering to the mouth
	_part(head, _hull([[-0.05, 0.05, 0.05], [-0.02, 0.135, 0.095], [0.06, 0.196, 0.118], [0.17, 0.208, 0.120], [0.27, 0.172, 0.104, -0.006], [0.35, 0.115, 0.078, -0.016], [0.405, 0.060, 0.048, -0.026], [0.425, 0.02, 0.02, -0.03]], 22), shell)
	# cheeks and a soft pale muzzle
	_part(head, _ball, honey, Vector3(0, -0.045, 0.335), Vector3(0.088, 0.052, 0.085))
	for sx: float in [1.0, -1.0]:
		# big glossy eyes, set wide and a little forward
		var eye := _joint(head, Vector3(sx * 0.158, 0.050, 0.190))
		eye.rotation = Vector3(-0.10, sx * 0.62, 0)
		_eyes.append(eye)
		_part(eye, _ball, Mats.toon(Color(0.07, 0.025, 0.03), {"spec": 1.0, "rim": 0.9, "rim_color": Color(1.0, 0.55, 0.25), "outline": 0.007, "shade_soft": 0.3}), Vector3.ZERO, Vector3(0.074, 0.082, 0.070))
		# a warm ring and two catch-lights
		_part(eye, _ball, Mats.toon(Color(0.60, 0.20, 0.05), {"outline": 0.0, "rim": 0.6, "emission": Color(0.25, 0.07, 0.0)}), Vector3(0, -0.004, 0.012), Vector3(0.060, 0.066, 0.062))
		_part(eye, _ball, Mats.toon(Color(0.05, 0.02, 0.02), {"outline": 0.0, "spec": 1.0}), Vector3(0, -0.004, 0.030), Vector3(0.044, 0.050, 0.048))
		var white := Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 0.0, "emission": Color(0.9, 0.9, 0.9)})
		_part(eye, _ball, white, Vector3(-sx * 0.016, 0.026, 0.066), Vector3(0.017, 0.019, 0.010))
		_part(eye, _ball, white, Vector3(sx * 0.014, -0.014, 0.072), Vector3(0.007, 0.008, 0.005))
		# eyelid: a shell that rolls down over the eye
		var lid := _joint(eye)
		var dome := SphereMesh.new()
		dome.radius = 1.0
		dome.height = 1.0
		dome.is_hemisphere = true
		dome.radial_segments = 20
		dome.rings = 6
		_part(lid, dome, shell, Vector3.ZERO, Vector3(0.080, 0.088, 0.076))
		_lids.append(lid)
		# little jaws that open when she chitters or eats
		var jaw := _joint(head, Vector3(sx * 0.030, -0.052, 0.385))
		_part(jaw, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(sx * 0.020, -0.004, 0.022), Vector3(sx * 0.018, -0.008, 0.048), Vector3(-sx * 0.012, -0.012, 0.060), 5), [0.014, 0.013, 0.011, 0.009, 0.006, 0.002], 6), amber)
		_jaws.append(jaw)
		# bridle ring where the rein clips on
		_part(head, MeshKit.ring(0.020, 0.020, Vector2(0.005, 0.005), 12, 6), gold, Vector3(sx * BIT.x, BIT.y, BIT.z), Vector3.ONE, Vector3(0, 0, PI / 2.0))
		# antennae: long, beaded, sprung
		var joints: Array[Node3D] = []
		var parent: Node3D = head
		var seg_len: float = 0.215
		for k in 5:
			var j := _joint(parent, Vector3(sx * 0.066, 0.068, 0.345) if k == 0 else Vector3(0, 0, seg_len))
			var r0: float = lerpf(0.019, 0.007, k / 5.0)
			var r1: float = lerpf(0.019, 0.007, (k + 1) / 5.0)
			_part(j, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, seg_len * 0.5), Vector3(0, 0, seg_len)]), [r0, (r0 + r1) * 0.5, r1 * (0.3 if k == 4 else 1.0)], 7), shin_mat if k >= 3 else amber)
			_part(j, _ball, amber, Vector3.ZERO, Vector3.ONE * (r0 * 1.45))
			joints.append(j)
			parent = j
		_ant.append(joints)
		_ant_spring.append(Spring3.new(46.0, 5.0))
		_ant_twitch.append(Spr.new())
	# bridle: a strap across the brow and one under the chin
	_part(head, MeshKit.tube(PackedVector3Array([Vector3(-BIT.x, BIT.y, BIT.z), Vector3(-0.10, 0.098, 0.285), Vector3(0, 0.112, 0.290), Vector3(0.10, 0.098, 0.285), Vector3(BIT.x, BIT.y, BIT.z)]), [Vector2(0.012, 0.005), Vector2(0.012, 0.005), Vector2(0.012, 0.005), Vector2(0.012, 0.005), Vector2(0.012, 0.005)], 6, Vector3.BACK), strap)
	_part(head, MeshKit.gem(6, 0.5, 0.7, 0.7, 0.1), Mats.toon(Color(1.0, 0.55, 0.1), {"emission": Color(1.6, 0.6, 0.05), "spec": 1.0, "outline": 0.004}), Vector3(0, 0.118, 0.292), Vector3(0.036, 0.020, 0.036))


func _build_abdomen(plate: Material, amber: Material, cream: Material) -> void:
	for i in N_SEG:
		var s := _joint(self)
		var w: float = SEG_W[i]
		var h: float = SEG_H[i]
		var l: float = SEG_LEN[i]
		# each plate tucks under the one in front and flares to an amber lip at the back
		_part(s, _hull([[0.075, w * 0.70, h * 0.72], [0.03, w * 0.86, h * 0.86], [-l * 0.30, w * 0.94, h * 0.93], [-l * 0.70, w * 0.99, h * 0.99], [-l * 0.94, w * 1.04, h * 1.05], [-l - 0.012, w * 1.0, h * 1.0], [-l - 0.018, w * 0.6, h * 0.6]], 22), plate)
		_part(s, _hull([[0.03, w * 0.74, h * 0.70], [-l * 0.5, w * 0.80, h * 0.74], [-l, w * 0.76, h * 0.70]], 14), cream, Vector3(0, -h * 0.36, 0))
		_seg.append(s)
	# the pincers: two great curved claws that close like callipers
	var last: Node3D = _seg[N_SEG - 1]
	var tail_len: float = SEG_LEN[N_SEG - 1]
	var claw := Mats.toon(AMBER, {"color2": CHESTNUT_DARK, "gradient": 1.0, "grad_pow": 1.7, "spec": 1.0, "rim": 0.6, "rim_color": Color(1.0, 0.8, 0.5), "outline": 0.011, "outline_color": Color(0.16, 0.05, 0.03)})
	_part(last, _ball, amber, Vector3(0, 0, -tail_len - 0.01), Vector3(0.150, 0.092, 0.075))
	for sx: float in [1.0, -1.0]:
		var piv := _joint(last, Vector3(sx * 0.082, 0.0, -tail_len - 0.02))
		var pts := MeshKit.bezier(Vector3.ZERO, Vector3(sx * 0.215, 0.0, -0.20), Vector3(sx * 0.235, 0.012, -0.58), Vector3(-sx * 0.050, 0.0, -0.76), 14)
		var radii: Array = []
		for k in pts.size():
			var t: float = float(k) / (pts.size() - 1)
			var r: float = lerpf(0.062, 0.040, smoothstep(0.0, 0.55, t)) * (1.0 - pow(t, 2.6)) + 0.006
			radii.append(Vector2(r, r * 1.05))
		_part(piv, MeshKit.tube(pts, radii, 12, Vector3.RIGHT), claw)
		# a tooth on the inner edge
		_part(piv, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.105, 0, -0.20), Vector3(sx * 0.060, 0, -0.235), Vector3(sx * 0.030, 0, -0.275)]), [0.026, 0.018, 0.003], 7), amber)
		_part(piv, _ball, amber, Vector3.ZERO, Vector3(0.070, 0.062, 0.070))
		_cerci.append(piv)


func _build_legs(leg_mat: Material, shin_mat: Material, shell: Material) -> void:
	var femur_mesh: ArrayMesh = MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.012, L_FEMUR * 0.30), Vector3(0, 0.006, L_FEMUR * 0.72), Vector3(0, 0, L_FEMUR)]), [0.058, 0.090, 0.070, 0.046], 10)
	var tibia_mesh: ArrayMesh = MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, L_TIBIA * 0.22), Vector3(0, 0, L_TIBIA * 0.70), Vector3(0, 0, L_TIBIA)]), [0.046, 0.054, 0.034, 0.021], 9)
	var foot_mesh: ArrayMesh = MeshKit.tube(PackedVector3Array([Vector3(0, 0.022, -0.03), Vector3(0, 0.020, 0.06), Vector3(0, 0.014, 0.13), Vector3(0, 0.030, 0.165)]), [0.022, 0.021, 0.015, 0.003], 7)
	var anchors: Array[Vector3] = [Vector3(0.175, -0.095, 0.655), Vector3(0.215, -0.105, 0.300), Vector3(0.205, -0.105, 0.0)]
	var homes: Array[Vector3] = [Vector3(0.94, 0.0, 0.94), Vector3(1.08, 0.0, 0.22), Vector3(0.98, 0.0, -0.58)]
	for pair in 3:
		for s in 2:
			var leg := Leg.new()
			leg.side = 1.0 if s == 0 else -1.0
			leg.pair = pair
			leg.anchor = anchors[pair] * Vector3(leg.side, 1, 1)
			leg.home = homes[pair] * Vector3(leg.side, 1, 1)
			# two tripods: left-front, right-middle, left-hind against the other three
			leg.off = (0.0 if (pair + s) % 2 == 0 else 0.5) + pair * 0.02
			leg.femur = _joint(self)
			_part(leg.femur, femur_mesh, leg_mat)
			_part(leg.femur, _ball, shell, Vector3.ZERO, Vector3(0.074, 0.074, 0.074))
			leg.tibia = _joint(self)
			_part(leg.tibia, tibia_mesh, shin_mat)
			_part(leg.tibia, _ball, shell, Vector3.ZERO, Vector3(0.060, 0.060, 0.060))
			leg.tarsus = _joint(self)
			_part(leg.tarsus, foot_mesh, shell)
			_legs.append(leg)


func _build_reins(strap: Material) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.0065
	cyl.bottom_radius = 0.0065
	cyl.height = 1.0
	cyl.radial_segments = 6
	cyl.rings = 1
	for i in 4:
		var r := MeshInstance3D.new()
		r.mesh = cyl
		r.material_override = strap
		add_child(r)
		_reins.append(r)


# ---------------------------------------------------------------- queries

func _gy(x: float, z: float) -> float:
	if ground.is_valid():
		return ground.call(x, z)
	return global_position.y if is_inside_tree() else 0.0


## Where the rider sits (world): origin on the saddle's top, Z forward.
func seat_xform() -> Transform3D:
	return seat.global_transform


func is_snapping() -> bool:
	return _whip_t >= 0.0


## World position of the pincer tips.
func pincer_tip() -> Vector3:
	return _seg[N_SEG - 1].global_transform * Vector3(0, 0, -SEG_LEN[N_SEG - 1] - 0.72)


## World position of each planted foot as drawn (for tests).
func planted_feet() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for leg in _legs:
		if leg.planted and leg.over_w < 0.01:
			out.append(leg.tip)
	return out


func feet() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for leg in _legs:
		out.append(leg.tip)
	return out


# ---------------------------------------------------------------- events

## The tail whips round to one side (+1 = her left, -1 = her right) and the pincers snap.
func snap(side: float) -> void:
	if _whip_t >= 0.0:
		return
	_whip_t = 0.0
	_whip_side = 1.0 if side >= 0.0 else -1.0
	_whip_snapped = false
	_end_idle()


## A little clack of the pincers where they are (pleased, or showing off).
func clack() -> void:
	_pincer.x = maxf(_pincer.x, 0.55)
	_pincer.v = -9.0
	_tail_wag = 1.0


func chitter() -> void:
	_chitter = 0.55


func startle() -> void:
	_squash.v -= 2.2
	_blink = 0.9
	_lid = 0.0
	for s in _ant_twitch:
		s.v += 7.0
	_end_idle()


## Takes something offered and chews it.
func eat() -> void:
	_eat = 1.6
	_end_idle()


func hop() -> void:
	_squash.v -= 3.2


func _end_idle() -> void:
	_idle = ""
	_idle_t = 0.0


# ---------------------------------------------------------------- the frame

static func _aim(z_dir: Vector3, up: Vector3) -> Basis:
	var z: Vector3 = z_dir.normalized()
	var x: Vector3 = up.cross(z)
	if x.length() < 0.001:
		x = Vector3.RIGHT.cross(z)
	x = x.normalized()
	return Basis(x, z.cross(x), z)


static func _ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## vel: how the body is really moving (world, m/s). yaw_rate: rad/s, positive = turning to her left.
func animate(delta: float, vel: Vector3 = Vector3.ZERO, yaw_rate: float = 0.0) -> void:
	if not is_inside_tree():
		return
	var dt: float = maxf(delta, 0.0001)
	_time += delta
	var flat := Vector3(vel.x, 0.0, vel.z)
	_speed = flat.length()
	var sn: float = clampf(_speed / 15.5, 0.0, 1.0)
	var still: float = 1.0 - _ss(0.1, 1.2, _speed)
	var xf: Transform3D = global_transform
	var inv: Transform3D = xf.affine_inverse()
	var fwd_speed: float = flat.dot(xf.basis.z.normalized())

	# ---- first frame, or she has been moved a long way: stand where she is
	if not _legs_ok or _legs[0].cur.distance_to(xf * _legs[0].home) > 3.5:
		_legs_ok = true
		_chain_ok = false
		for leg in _legs:
			leg.planted = true
			leg.cur = xf * leg.home
			leg.cur.y = _gy(leg.cur.x, leg.cur.z)

	# ---- take-off and landing
	if air > 0.5 and not _was_air:
		_was_air = true
	elif air < 0.5 and _was_air:
		_was_air = false
		_squash.v += 3.4
		footfall.emit(1.0)
		for leg in _legs:
			leg.planted = true
			leg.cur = xf * leg.home
			leg.cur.y = _gy(leg.cur.x, leg.cur.z)
	_squash.step(0.0, 130.0, 12.0, delta)

	# ---- the stride: its rate follows the ground actually covered, so feet never skate
	var worst := 0.0
	for leg in _legs:
		if leg.planted:
			var hw: Vector3 = xf * leg.home
			worst = maxf(worst, Vector2(leg.cur.x - hw.x, leg.cur.z - hw.z).length())
	var turning: bool = absf(yaw_rate) > 0.25
	if _speed > 0.12 or turning or worst > 0.17:
		_stepping = true
		_settle = 0.0
	var in_gap: bool = true
	for leg in _legs:
		if fposmod(phase + leg.off, 1.0) < SWING:
			in_gap = false
	var stride: float = lerpf(0.55, 1.70, sn)
	cadence = 0.0
	if _stepping:
		cadence = maxf(absf(_speed) / stride, 2.1 if (turning or worst > 0.08 or not in_gap) else 0.0)
		if _speed <= 0.12 and not turning:
			# standing: finish the step in hand, then one more pass if the feet are still out of place
			if in_gap and worst < 0.08:
				_stepping = false
				cadence = 0.0
	phase = fposmod(phase + cadence * delta, 1.0)
	var lead_t: float = (1.0 - SWING) / maxf(cadence, 1.0) * 0.5
	var lift: float = lerpf(0.08, 0.17, sn)
	var landed := false
	var short := -1.0
	var body_xf: Transform3D = body.transform
	foot_error = 0.0

	# ---- thorax: bob with the gait, sway, lean into turns, squash on landing
	_lean.step(clampf(-yaw_rate * (0.4 + _speed) * 0.016, -0.30, 0.30), 60.0, 11.0, delta)
	lean = _lean.x
	var g2: float = sin(phase * TAU * 2.0)
	var g1: float = sin(phase * TAU)
	var breath: float = sin(_time * 1.7)
	var move: float = _ss(0.2, 2.0, _speed)
	bounce = g2 * 0.016 * move * (0.6 + sn) - maxf(_squash.x, -0.25) * 0.20
	var idle_dip := 0.0
	var idle_roll := 0.0
	var idle_yaw := 0.0
	var groom_w := 0.0
	# ---- idle behaviour
	_idle_update(delta, still)
	if _idle != "":
		var u: float = _idle_clock / _idle_len
		var env: float = sin(clampf(u, 0.0, 1.0) * PI)
		match _idle:
			"shift":
				idle_roll = sin(u * TAU) * 0.05
				idle_yaw = sin(u * TAU) * 0.04
				idle_dip = -0.02 * env
			"stretch":
				idle_dip = -0.07 * env
				_tail_up.v += 16.0 * env * delta
			"groom":
				groom_w = _ss(0.0, 0.2, u) * (1.0 - _ss(0.8, 1.0, u))
			"clack":
				if _idle_clock > 0.25 and _idle_clock - delta <= 0.25:
					clack()
				if _idle_clock > 0.62 and _idle_clock - delta <= 0.62:
					clack()
	body.position = Vector3(g1 * 0.012 * move, BODY_Y + bounce + breath * 0.004 * still + idle_dip - alarm * 0.03 - _crouch, 0.0)
	body.rotation = Vector3(g2 * 0.012 * move - _squash.x * 0.05, -g1 * 0.045 * move + idle_yaw, lean + g1 * 0.022 * move + idle_roll)
	body_xf = body.transform

	# ---- legs
	for li in _legs.size():
		var leg: Leg = _legs[li]
		var lp: float = fposmod(phase + leg.off, 1.0)
		var home: Vector3 = leg.home
		if _whip_t >= 0.0 and leg.pair == 2 and leg.side == _whip_side:
			home += Vector3(leg.side * 0.10, 0.0, 0.30)       # the hind leg steps clear of the tail
		var tgt: Vector3 = xf * home + flat * lead_t
		if absf(yaw_rate) > 0.05:
			tgt = xf.origin + (tgt - xf.origin).rotated(Vector3.UP, yaw_rate * lead_t)
		tgt.y = _gy(tgt.x, tgt.z)
		if air > 0.5:
			# off the ground: legs gather under her, then reach for the landing
			var tuck := Vector3(home.x * 0.80, 0.16 + 0.05 * sin(_time * 9.0 + li), home.z * 0.9 + 0.08)
			leg.cur = leg.cur.lerp(xf * tuck, 1.0 - exp(-14.0 * delta))
			leg.planted = false
			leg.from = leg.cur
		elif lp < SWING and _stepping:
			if leg.planted:
				leg.planted = false
				leg.from = leg.cur
			var u: float = lp / SWING
			var e: float = u * u * (3.0 - 2.0 * u)
			leg.cur = leg.from.lerp(tgt, e)
			leg.cur.y = lerpf(leg.from.y, tgt.y, e) + sin(u * PI) * lift
		else:
			if not leg.planted:
				leg.planted = true
				leg.cur = Vector3(tgt.x, tgt.y, tgt.z) if lp < SWING + 0.2 else leg.cur
				landed = true
			leg.cur.y = _gy(leg.cur.x, leg.cur.z)
		# draw it: hip -> knee -> foot
		var a: Vector3 = body_xf * leg.anchor
		var f: Vector3 = inv * leg.cur
		# grooming: a front foot comes up to stroke an antenna
		var want_over: float = groom_w if (leg.pair == 0 and li % 2 == _idle_side) else 0.0
		leg.over_w = move_toward(leg.over_w, want_over, delta * 5.0)
		if leg.over_w > 0.001:
			leg.over = Vector3(leg.side * 0.30, BODY_Y + 0.05 + sin(_time * 7.0) * 0.05, 1.42 + sin(_time * 7.0 + 1.0) * 0.05)
			f = f.lerp(leg.over, _ss(0.0, 1.0, leg.over_w))
		var to: Vector3 = f - a
		if leg.planted:
			short = maxf(short, to.length() - (L_FEMUR + L_TIBIA - 0.02))
		var d: float = clampf(to.length(), absf(L_FEMUR - L_TIBIA) + 0.03, L_FEMUR + L_TIBIA - 0.004)
		var dir: Vector3 = to.normalized()
		var along: float = (L_FEMUR * L_FEMUR - L_TIBIA * L_TIBIA + d * d) / (2.0 * d)
		var out: float = sqrt(maxf(0.0, L_FEMUR * L_FEMUR - along * along))
		var pole := Vector3(leg.side * 0.25, 1.0, [0.10, 0.0, -0.14][leg.pair])
		pole = (pole - dir * pole.dot(dir)).normalized()
		var knee: Vector3 = a + dir * along + pole * out
		var tip: Vector3 = a + dir * d
		leg.femur.position = a
		leg.femur.basis = _aim(knee - a, Vector3.UP)
		leg.tibia.position = knee
		leg.tibia.basis = _aim(tip - knee, Vector3(leg.side, 0.2, 0.0))
		leg.tarsus.position = tip
		var toe := Vector3(leg.side * 0.75, 0.0, [0.65, 0.15, -0.55][leg.pair]).normalized()
		var raised: float = clampf((leg.cur.y - tgt.y) / 0.12, 0.0, 1.0) if not leg.planted else 0.0
		leg.tarsus.basis = _aim(toe + Vector3(0, -0.5 * raised - 0.9 * leg.over_w, 0), Vector3.UP)
		leg.tip = xf * tip
		if leg.planted and leg.over_w < 0.01:
			foot_error = maxf(foot_error, absf(leg.tip.y - _gy(leg.tip.x, leg.tip.z)))
	if landed:
		footfall.emit(clampf(0.35 + sn, 0.0, 1.0))
	# a foot that cannot reach the ground (steep or broken going): she crouches until it can
	_crouch = clampf(_crouch + (short * 6.0 if short > 0.0 else -0.25) * delta * 4.0, 0.0, 0.34)

	# ---- head: leads into turns, looks about, watches what interests her
	_look_timer -= delta
	if _look_timer < 0.0:
		_look_timer = _rng.randf_range(1.4, 3.6)
		_look = Vector2(_rng.randf_range(-0.45, 0.45), _rng.randf_range(-0.10, 0.12)) if _rng.randf() < 0.6 else Vector2.ZERO
	var want_yaw: float = _look.x * still + clampf(yaw_rate * 0.16, -0.40, 0.40)
	var want_pitch: float = _look.y * still - 0.05 * sn
	if gaze_w > 0.01:
		var g: Vector3 = (body.global_transform * Transform3D(Basis.IDENTITY, head.position)).affine_inverse() * gaze
		want_yaw = lerpf(want_yaw, clampf(atan2(g.x, g.z), -0.75, 0.75), gaze_w)
		want_pitch = lerpf(want_pitch, clampf(-atan2(g.y, Vector2(g.x, g.z).length()), -0.5, 0.4), gaze_w)
	if _eat > 0.0:
		_eat -= delta
		want_pitch += 0.16 + sin(_time * 16.0) * 0.05
	if groom_w > 0.0:
		want_yaw = lerpf(want_yaw, (0.30 if _idle_side == 0 else -0.30), groom_w)
		want_pitch = lerpf(want_pitch, 0.22, groom_w)
	_head_yaw.step(want_yaw, 60.0, 11.0, delta)
	_head_pitch.step(want_pitch, 60.0, 11.0, delta)
	head.rotation = Vector3(0.10 + _head_pitch.x + g2 * 0.02 * move, _head_yaw.x + g1 * 0.03 * move, -_head_yaw.x * 0.18 - lean * 0.4)
	head.position = Vector3(0.0, -0.012, 1.03 + g2 * 0.008 * move)

	# ---- eyes and jaws
	_blink -= delta
	if _blink < -0.12:
		_blink = _rng.randf_range(1.6, 4.5)
	var lid_goal: float = 1.0 if _blink < 0.0 else (0.34 if (ridden and still > 0.5) or _eat > 0.0 else 0.12)
	lid_goal = lerpf(lid_goal, 0.0, clampf(alarm * 1.5, 0.0, 1.0)) if _blink >= 0.0 else lid_goal
	_lid = lerpf(_lid, lid_goal, 1.0 - exp(-(50.0 if _blink < 0.0 else 18.0) * delta))
	for i in 2:
		# the dome sits behind the eye when open and rolls forward over it to close
		_lids[i].rotation.x = lerpf(-1.05, 1.25, _lid) - alarm * 0.25
	_chitter = maxf(0.0, _chitter - delta)
	var jaw_goal: float = 0.0
	if _chitter > 0.0:
		jaw_goal = 0.5 + 0.5 * sin(_time * 55.0)
	elif _eat > 0.0:
		jaw_goal = 0.5 + 0.5 * sin(_time * 18.0)
	_jaw = lerpf(_jaw, jaw_goal, 1.0 - exp(-40.0 * delta))
	for i in 2:
		_jaws[i].rotation.y = (1.0 if i == 0 else -1.0) * _jaw * 0.55

	# ---- antennae: long sprung feelers, forever testing the air
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var joints: Array = _ant[i]
		var base: Node3D = joints[0]
		var tip_rest: Vector3 = head.global_transform * Vector3(sx * 0.42, 0.42, 1.10)
		var off: Vector3 = (head.global_basis.inverse() * _ant_spring[i].step(tip_rest, delta)).limit_length(0.45)
		_ant_twitch[i].step(0.0, 90.0, 7.0, delta)
		var tw: float = _ant_twitch[i].x
		var feel: float = sin(_time * 2.3 + i * 1.9) * 0.10 + sin(_time * 5.1 + i * 4.0) * 0.04
		var back: float = clampf(alarm * 0.9 + sn * 0.55, 0.0, 1.2)       # swept back at speed or in fright
		var reach: float = (gaze_w * 0.25 if not ridden else 0.0) + (0.35 if (groom_w > 0.0 and i == _idle_side) else 0.0) * groom_w
		var pitch0: float = -0.78 - back * 0.10 + reach * 1.1 - off.y * 0.9 + feel * 0.6 * still
		var yaw0: float = sx * (0.50 + back * 0.55 - reach * 0.5) + off.x * 0.9 + tw * 0.35 * sx
		base.rotation = Vector3(pitch0 + off.z * 0.5, yaw0, 0.0)
		for k in range(1, joints.size()):
			var j: Node3D = joints[k]
			var whip: float = float(k) / joints.size()
			j.rotation = Vector3(0.17 - back * 0.10 - off.y * 1.6 * whip + feel * whip * (0.6 + still) + tw * 0.25 * whip + off.z * 0.9 * whip + reach * 0.25,
				sx * (0.07 + back * 0.10) + off.x * 1.6 * whip + sin(_time * 3.1 + k + i * 2.0) * 0.06 * whip, 0.0)
	if still > 0.5 and _rng.randf() < delta * 0.9:
		_ant_twitch[_rng.randi() % 2].v += _rng.randf_range(4.0, 9.0) * (1.0 if _rng.randf() < 0.5 else -1.0)

	# ---- abdomen: a chain of plates dragged behind the thorax
	_tail(delta, xf, inv, sn, move)

	_rein_sag = 0.035 + 0.02 * absf(g2) * move
	draw_reins()


## Reins: from the bridle rings to the rider's fists (rein_hands), or looped on the saddle. Called by
## animate(); the mount calls it again once the rider has been posed, so the reins meet her hands.
func draw_reins() -> void:
	var inv: Transform3D = global_transform.affine_inverse()
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var a: Vector3 = inv * (head.global_transform * Vector3(sx * BIT.x, BIT.y, BIT.z - 0.02))
		var b: Vector3 = body.transform * Vector3(sx * REIN_REST.x, REIN_REST.y, REIN_REST.z)
		if rein_hands.size() == 2:
			b = inv * rein_hands[i]
		var mid: Vector3 = a.lerp(b, 0.5) + Vector3(sx * 0.03, -_rein_sag, 0.0)
		_rein(_reins[i * 2], a, mid)
		_rein(_reins[i * 2 + 1], mid, b)


func _rein(r: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d: Vector3 = b - a
	var l: float = maxf(d.length(), 0.001)
	var y: Vector3 = d / l
	var x: Vector3 = y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	r.transform = Transform3D(Basis(x, y * l, x.cross(y)), (a + b) * 0.5)


func _idle_update(delta: float, still: float) -> void:
	if still < 0.9 or _whip_t >= 0.0 or alarm > 0.3 or not idle_enabled:
		_end_idle()
		return
	if _idle != "":
		_idle_clock += delta
		if _idle_clock >= _idle_len:
			_idle = ""
		return
	_idle_t += delta
	if _idle_t > _next_idle:
		_idle_t = 0.0
		_next_idle = _rng.randf_range(2.6, 5.0)
		var pool: Array[String] = ["shift", "groom", "clack", "stretch", "groom"]
		if ridden:
			pool = ["shift", "clack", "groom"]
		_idle = pool[_rng.randi() % pool.size()]
		_idle_clock = 0.0
		_idle_side = _rng.randi() % 2
		_idle_len = {"shift": 1.6, "groom": 2.4, "clack": 1.1, "stretch": 2.0}[_idle]


## Starts an idle behaviour now (tests and cut-scenes): "shift", "groom", "clack", "stretch".
func play_idle(kind: String, side: int = 0) -> void:
	_idle = kind
	_idle_clock = 0.0
	_idle_side = side
	_idle_len = {"shift": 1.6, "groom": 2.4, "clack": 1.1, "stretch": 2.0}[kind]


func _tail(delta: float, xf: Transform3D, inv: Transform3D, sn: float, move: float) -> void:
	var anchor: Vector3 = body.global_transform * TAIL_ANCHOR
	var back: Vector3 = -(body.global_basis.z).normalized()
	if not _chain_ok or _chain[0].distance_to(anchor) > 3.0:
		_chain.clear()
		var p: Vector3 = anchor
		_chain.append(p)
		for i in N_SEG:
			p += back * SEG_LEN[i]
			_chain.append(p)
		_chain_ok = true
	_chain[0] = anchor
	var lift0: float = anchor.y - (_gy(anchor.x, anchor.z) + BODY_Y)
	var prev: Vector3 = back
	var straighten: float = 1.0 - exp(-(2.2 + _speed * 0.35) * delta)
	for i in N_SEG:
		var d: Vector3 = _chain[i + 1] - _chain[i]
		d.y = 0.0
		var ph := Vector3(prev.x, 0.0, prev.z).normalized()
		d = d.normalized() if d.length() > 0.001 else ph
		# each joint only bends so far, and slowly straightens
		var ang: float = ph.signed_angle_to(d, Vector3.UP)
		ang = clampf(ang * (1.0 - straighten), -0.42, 0.42)
		d = ph.rotated(Vector3.UP, ang)
		var q: Vector3 = _chain[i] + d * SEG_LEN[i]
		var s: float = float(i + 1) / N_SEG
		q.y = _gy(q.x, q.z) + BODY_Y * (1.0 - 0.10 * s) + lift0 * (1.0 - 0.35 * s)
		# keep the plate its true length on a slope
		var dy: float = q.y - _chain[i].y
		var flat_len: float = sqrt(maxf(SEG_LEN[i] * SEG_LEN[i] - dy * dy, 0.0004))
		q = Vector3(_chain[i].x + d.x * flat_len, q.y, _chain[i].z + d.z * flat_len)
		_chain[i + 1] = q
		prev = d

	# ---- the whip: the tail coils round one flank and the pincers snap shut beside the head
	var whip_w := 0.0
	var theta := 0.0
	var just_snapped := false
	_pincer_goal = pincer_open + alarm * 0.75
	if _whip_t >= 0.0:
		_whip_t += delta
		var t: float = _whip_t
		if t < 0.14:
			theta = -0.45 * _ss(0.0, 0.14, t)
			_pincer_goal = 1.05
		elif t < 0.30:
			var u: float = (t - 0.14) / 0.16
			theta = lerpf(-0.45, 2.95, u * u)
			_pincer_goal = 1.05
		else:
			theta = 2.95 - 0.25 * _ss(0.30, 0.55, t)
			_pincer_goal = -0.06
			if not _whip_snapped:
				_whip_snapped = true
				just_snapped = true
				_pincer.x = -0.06
				_pincer.v = 0.0
		whip_w = _ss(0.0, 0.08, t) * (1.0 - _ss(0.50, 0.86, t))
		if t > 0.86:
			_whip_t = -1.0
	_tail_up.step(alarm * 0.9, 40.0, 7.0, delta)
	_tail_wag = maxf(0.0, _tail_wag - delta * 1.6)
	var up: float = clampf(_tail_up.x, -0.2, 1.3)
	var pts: Array[Vector3] = [anchor]
	var bxf: Transform3D = body.global_transform
	var cum := 0.0
	var q_local: Vector3 = TAIL_ANCHOR
	for i in N_SEG:
		var s: float = float(i + 1) / N_SEG
		var p: Vector3 = _chain[i + 1]
		# running: a ripple travels down her; pleased: the tail wags; alarmed or stretching: it arches up
		var side_dir: Vector3 = xf.basis.x.normalized()
		p += side_dir * (sin(phase * TAU - s * 3.6) * 0.045 * move * s + sin(_time * 11.0) * 0.10 * _tail_wag * s * s)
		p.y += up * 0.62 * pow(s, 1.7) + sin(_time * 1.3 + s * 2.0) * 0.008
		if whip_w > 0.0:
			cum = theta * pow((float(i) + 0.6) / N_SEG, 0.62)
			var dir := Vector3(sin(cum) * _whip_side, 0.0, -cos(cum))
			q_local += dir * SEG_LEN[i]
			var pose: Vector3 = bxf * (q_local + Vector3(0.0, sin(s * PI) * 0.20 - 0.10 * s * _ss(1.6, 2.9, theta), 0.0))
			p = p.lerp(pose, whip_w)
			_chain[i + 1] = _chain[i + 1].lerp(Vector3(pose.x, _chain[i + 1].y, pose.z), whip_w)
		pts.append(p)
	for i in N_SEG:
		var f: Vector3 = pts[i] - pts[i + 1]
		_seg[i].transform = inv * Transform3D(_aim(f, Vector3.UP), pts[i])
	if just_snapped:
		snapped.emit(pincer_tip())
	if _whip_t < 0.0:
		_whip_snapped = false
	_pincer.step(_pincer_goal, 260.0 if _pincer_goal < _pincer.x else 70.0, 16.0, delta)
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		_cerci[i].rotation.y = sx * (_pincer.x * 0.62 + sin(_time * 2.1 + i) * 0.015)
