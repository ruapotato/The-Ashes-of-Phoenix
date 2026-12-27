class_name HollowKingBody
extends Node3D
## What the Hollow King looks like: a tall long-handed figure of grey ash in a robe that is only more ash, crowned
## with burnt twigs, with nothing in his face. Faces +Z, his hem at y = 0, about 3.4 m to the top of his head.
## pose(name) says how he should be standing; tick() gets him there.

const ELBOW := 0.86
const HAND := 0.80

## sq how far his robe has sunk down on itself; bow, turn (torso); nod (head); then each arm: shoulder and elbow, and
## how far the fingers are shut. (Arms hang down -Y at rest; x swings them forward when negative.)
const POSES := {
	"stand": {"sq": 0.0, "bow": 0.10, "turn": 0.0, "nod": 0.12, "l": Vector3(-0.12, 0.0, 0.16), "le": -0.28, "r": Vector3(-0.12, 0.0, -0.16), "re": -0.28, "f": 0.25},
	"seat": {"sq": 0.86, "bow": 0.42, "turn": 0.0, "nod": 0.36, "l": Vector3(-1.00, 0.12, 0.10), "le": -0.35, "r": Vector3(-0.92, -0.12, -0.10), "re": -0.40, "f": 0.1},
	"sweep_up": {"sq": 0.12, "bow": 0.05, "turn": -0.95, "nod": 0.0, "l": Vector3(-0.4, 0.0, 0.35), "le": -0.9, "r": Vector3(-1.35, 0.0, -1.05), "re": -0.10, "f": 0.0},
	"sweep": {"sq": 0.18, "bow": 0.32, "turn": 1.05, "nod": 0.0, "l": Vector3(0.3, 0.0, 0.5), "le": -0.4, "r": Vector3(-1.25, 0.0, 0.25), "re": -0.05, "f": 0.0},
	"slam_up": {"sq": -0.06, "bow": -0.22, "turn": 0.0, "nod": -0.25, "l": Vector3(-2.75, 0.0, 0.22), "le": -0.30, "r": Vector3(-2.75, 0.0, -0.22), "re": -0.30, "f": 0.7},
	"slam": {"sq": 0.50, "bow": 0.85, "turn": 0.0, "nod": 0.2, "l": Vector3(-1.05, 0.0, 0.12), "le": -0.05, "r": Vector3(-1.05, 0.0, -0.12), "re": -0.05, "f": 0.9},
	"hover": {"sq": -0.10, "bow": 0.16, "turn": 0.0, "nod": 0.42, "l": Vector3(-0.55, 0.0, 1.10), "le": -0.35, "r": Vector3(-0.55, 0.0, -1.10), "re": -0.35, "f": 0.1},
	"drop": {"sq": -0.10, "bow": 0.42, "turn": 0.0, "nod": 0.3, "l": Vector3(-1.30, 0.0, 0.35), "le": -0.1, "r": Vector3(-1.30, 0.0, -0.35), "re": -0.1, "f": 0.0},
	"fallen": {"sq": 0.95, "bow": 1.02, "turn": 0.10, "nod": 0.30, "l": Vector3(-0.72, 0.0, 0.55), "le": -0.55, "r": Vector3(-0.85, 0.0, -0.45), "re": -0.45, "f": 0.0},
	"baked": {"sq": 0.10, "bow": 0.22, "turn": 0.22, "nod": 0.0, "l": Vector3(-0.9, 0.0, 0.5), "le": -1.2, "r": Vector3(-0.5, 0.0, -0.7), "re": -0.9, "f": 0.5},
	"reach_up": {"sq": 0.0, "bow": -0.10, "turn": -0.25, "nod": 0.05, "l": Vector3(-0.2, 0.0, 0.2), "le": -0.4, "r": Vector3(-2.35, 0.0, -0.15), "re": -0.20, "f": 0.0},
	"grab": {"sq": 0.22, "bow": 0.52, "turn": 0.15, "nod": 0.0, "l": Vector3(-0.2, 0.0, 0.3), "le": -0.5, "r": Vector3(-1.45, 0.0, 0.0), "re": 0.0, "f": 1.0},
	"hold": {"sq": 0.62, "bow": 0.46, "turn": 0.0, "nod": 0.50, "l": Vector3(-1.25, 0.45, 0.10), "le": -0.75, "r": Vector3(-1.25, -0.45, -0.10), "re": -0.75, "f": 0.8},
	"want": {"sq": 0.04, "bow": 0.24, "turn": 0.0, "nod": 0.0, "l": Vector3(-1.38, 0.0, 0.18), "le": -0.12, "r": Vector3(-1.38, 0.0, -0.18), "re": -0.12, "f": 0.0},
	"snuff": {"sq": 0.20, "bow": 0.52, "turn": 0.0, "nod": 0.4, "l": Vector3(-0.3, 0.0, 0.3), "le": -0.6, "r": Vector3(-1.20, 0.0, 0.0), "re": -0.1, "f": 0.6},
	"still": {"sq": 0.80, "bow": 0.20, "turn": 0.0, "nod": 0.05, "l": Vector3(-1.02, 0.0, 0.14), "le": -0.42, "r": Vector3(-1.02, 0.0, -0.14), "re": -0.42, "f": 0.0},
}

var want := "stand"
var pace := 0.0                 # how fast he is going (his hem trails)
var _p: Dictionary = {}
var _t := 0.0
var _skirt: Node3D
var _torso: Node3D
var _head: Node3D
var crown: Node3D
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _fingers: Array = [[], []]
var _parts: Array[MeshInstance3D] = []
var hands: Array[Node3D] = []


func _init() -> void:
	var hem: ShaderMaterial = HollowKit.ash_mat("kinghem", 3.1, 0.20, Color(0.27, 0.275, 0.31), Color(0.055, 0.058, 0.074))
	var ash: ShaderMaterial = HollowKit.ash_mat("king", 3.1, 0.0, Color(0.29, 0.295, 0.33), Color(0.065, 0.068, 0.085))
	var twig := Mats.toon(Color(0.050, 0.044, 0.048), {"color2": Color(0.15, 0.125, 0.12), "gradient": 1.0, "outline": 0.008, "grain": 0.6, "grain_scale": 7.0, "rim": 0.3, "rim_color": Color(0.7, 0.75, 0.9)})
	var pit := Mats.toon(Color(0.012, 0.012, 0.018), {"outline": 0.0, "rim": 0.0})
	_skirt = Node3D.new()
	add_child(_skirt)
	_piece(_skirt, robe([[0.0, 1.10, 1.00], [0.10, 1.00, 0.90], [0.45, 0.80, 0.72], [0.95, 0.63, 0.55], [1.40, 0.53, 0.44], [1.78, 0.47, 0.37], [2.02, 0.44, 0.34]], 13, 0.20, 0.0), hem)
	# strips of it that hang, and never quite reach the ground
	for k in 9:
		var a: float = TAU * k / 9.0 + 0.2
		var o := Vector3(cos(a), 0, sin(a) * 0.86)
		_piece(_skirt, MeshKit.tube(PackedVector3Array([o * 0.36 + Vector3(0, 1.80, 0), o * 0.56 + Vector3(0, 1.15, 0), o * 0.78 + Vector3(0, 0.62, 0), o * (0.96 + 0.06 * sin(k * 2.0)) + Vector3(0, 0.16 + 0.10 * absf(sin(k * 1.7)), 0)]), [Vector2(0.10, 0.03), Vector2(0.13, 0.025), Vector2(0.11, 0.02), Vector2(0.01, 0.01)], 7, o.cross(Vector3.UP)), ash)
	_torso = Node3D.new()
	add_child(_torso)
	_piece(_torso, robe([[-0.20, 0.42, 0.31], [0.30, 0.40, 0.28], [0.80, 0.44, 0.27], [1.04, 0.30, 0.20], [1.16, 0.14, 0.13], [1.42, 0.105, 0.105]], 9, 0.10, 0.4), ash)
	# a mantle from his neck to his elbows, in deep folds, and longer behind than before
	_piece(_torso, robe([[-0.42, 0.74, 0.50], [-0.05, 0.74, 0.48], [0.40, 0.71, 0.43], [0.76, 0.62, 0.36], [0.96, 0.46, 0.29], [1.08, 0.27, 0.21], [1.17, 0.155, 0.150]], 12, 0.24, 1.1), HollowKit.ash_mat("kingcape", 3.1, 0.0, Color(0.24, 0.245, 0.28), Color(0.050, 0.053, 0.068)))
	_piece(_torso, MeshKit.tube(PackedVector3Array([Vector3(-0.15, 1.20, 0.02), Vector3(-0.17, 1.10, 0.13), Vector3(0, 1.02, 0.24), Vector3(0.17, 1.10, 0.13), Vector3(0.15, 1.20, 0.02), Vector3(0, 1.24, -0.15), Vector3(-0.15, 1.20, 0.02)]), [0.055, 0.06, 0.07, 0.06, 0.055, 0.06, 0.055], 8, Vector3.UP), ash)
	_piece(_torso, MeshKit.tube(PackedVector3Array([Vector3(0, 1.14, -0.14), Vector3(0, 0.7, -0.30), Vector3(0.03, 0.05, -0.40), Vector3(-0.02, -0.9, -0.62), Vector3(0.04, -1.62, -0.98)]), [Vector2(0.30, 0.06), Vector2(0.46, 0.06), Vector2(0.48, 0.05), Vector2(0.40, 0.04), Vector2(0.10, 0.02)], 12, Vector3.RIGHT), ash)
	_head = Node3D.new()
	_head.position = Vector3(0, 1.44, 0.04)
	_torso.add_child(_head)
	_piece(_head, MeshKit.column([[-0.10, 0.09, 0.10], [-0.02, 0.135, 0.15], [0.10, 0.185, 0.20], [0.26, 0.205, 0.225], [0.40, 0.185, 0.21], [0.50, 0.12, 0.14], [0.545, 0.03, 0.03]], 20), ash)
	# where a face would be there is only the front of him, gone in: a hollow, deep, with nothing at the back of it
	_solid.append([_piece(_head, WorldProps.ball(), pit, Vector3(0, 0.225, 0.140), Vector3(0.128, 0.190, 0.112)), Vector3(0.128, 0.190, 0.112)])
	_piece(_head, MeshKit.tube(PackedVector3Array([Vector3(0, 0.425, 0.165), Vector3(0.10, 0.375, 0.172), Vector3(0.138, 0.23, 0.165), Vector3(0.105, 0.09, 0.160), Vector3(0, 0.030, 0.150), Vector3(-0.105, 0.09, 0.160), Vector3(-0.138, 0.23, 0.165), Vector3(-0.10, 0.375, 0.172), Vector3(0, 0.425, 0.165)]), [0.030, 0.032, 0.034, 0.030, 0.028, 0.030, 0.034, 0.032, 0.030], 7, Vector3.BACK), ash)
	crown = Node3D.new()
	crown.position = Vector3(0, 0.40, 0)
	_head.add_child(crown)
	for k in 3:
		_loose(crown, MeshKit.ring(0.205 + 0.012 * k, 0.225 + 0.012 * k, Vector2(0.026, 0.020), 26, 6), twig, Vector3(0, 0.02 * k, 0)).rotation = Vector3(0.07 * sin(k * 2.0), k * 0.9, 0.07 * cos(k * 3.0))
	for k in 13:
		var a: float = TAU * k / 13.0
		var tall: float = 0.48 + 0.34 * absf(sin(k * 1.9)) + (0.14 if k % 4 == 0 else 0.0)
		var o := Vector3(cos(a) * 0.21, 0, sin(a) * 0.23)
		var tip: Vector3 = o * 1.62 + Vector3(0, tall, 0) + Vector3(sin(k * 3.0), 0, cos(k * 2.0)) * 0.05
		_loose(crown, MeshKit.tube(PackedVector3Array([o, o * 1.12 + Vector3(0.02 * sin(k), tall * 0.4, 0), o.lerp(tip, 0.72) + Vector3(0, tall * 0.02, 0.02), tip]), [0.030, 0.024, 0.015, 0.004], 6), twig, Vector3.ZERO)
		if k % 2 == 0:
			var from: Vector3 = o.lerp(tip, 0.55)
			_loose(crown, MeshKit.tube(PackedVector3Array([from, from + Vector3(cos(a + 1.0) * 0.07, 0.09, sin(a + 1.0) * 0.07), from + Vector3(cos(a + 1.2) * 0.11, 0.20, sin(a + 1.2) * 0.11)]), [0.014, 0.010, 0.003], 5), twig, Vector3.ZERO)
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var sh := Node3D.new()
		sh.position = Vector3(sx * 0.45, 0.94, 0.0)
		_torso.add_child(sh)
		_arms.append(sh)
		_piece(sh, MeshKit.tube(PackedVector3Array([Vector3(0, 0.05, 0), Vector3(sx * 0.02, -0.30, 0), Vector3(0, -ELBOW, 0)]), [0.165, 0.150, 0.140], 11), ash)
		var el := Node3D.new()
		el.position.y = -ELBOW
		sh.add_child(el)
		_elbows.append(el)
		_piece(el, WorldProps.ball(), ash, Vector3.ZERO, Vector3.ONE * 0.082)
		_piece(el, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.40, 0.01), Vector3(0, -HAND, 0)]), [0.076, 0.062, 0.044], 10), ash)
		# a sleeve that falls open below the elbow
		_piece(el, robe([[-0.70, 0.26, 0.34], [-0.46, 0.21, 0.26], [-0.12, 0.155, 0.17], [0.10, 0.135, 0.14]], 7, 0.16, i * 1.3, false), ash)
		var hand := Node3D.new()
		hand.position.y = -HAND
		el.add_child(hand)
		hands.append(hand)
		_piece(hand, WorldProps.ball(), ash, Vector3(0, -0.10, 0), Vector3(0.082, 0.13, 0.042))
		for f in 5:
			var fing := Node3D.new()
			var thumb: bool = f == 4
			fing.position = Vector3((f - 1.5) * 0.042, -0.20, 0.0) if not thumb else Vector3(-sx * 0.075, -0.08, 0.02)
			fing.rotation.z = (f - 1.5) * 0.09 if not thumb else -sx * 0.75
			hand.add_child(fing)
			var ln: float = [0.25, 0.30, 0.29, 0.23, 0.17][f]
			_piece(fing, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -ln * 0.5, 0.012), Vector3(0, -ln, 0.0)]), [0.024, 0.020, 0.012], 7), ash)
			var tip2 := Node3D.new()
			tip2.position.y = -ln
			fing.add_child(tip2)
			_piece(tip2, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -ln * 0.45, 0.008), Vector3(0, -ln * 0.85, 0.0)]), [0.014, 0.011, 0.003], 6), ash)
			(_fingers[i] as Array).append([fing, tip2])
	_dress()
	_p = (POSES["stand"] as Dictionary).duplicate()
	_settle(1.0)


# ---------------------------------------------------------------- what he has kept

var _wings: Array[Node3D] = []
var _quills: Array = []            # [node, how it hangs, phase]
var _spark: ShaderMaterial
var _falling: Array[CPUParticles3D] = []
var _faces: Array = []             # [node, its size]: they do not go flat when his robe sinks
var _solid: Array = []             # [node, its size]: what is not ash, and has to go when the ash does


## Every time she burned a little was left over, and he is all of it: so there are faces in his robe, all the one face, asleep.
## A collar of dead feathers; what remains of a pair of wings; and where a heart would be, ribs, with a spark behind them
## that has not quite gone out. There are three bits of gold among the twigs of his crown.
func _dress() -> void:
	var down: ShaderMaterial = HollowKit.ash_mat("kingdown", 3.6, 0.0, Color(0.44, 0.445, 0.48), Color(0.10, 0.105, 0.125))
	var bone: ShaderMaterial = HollowKit.ash_mat("kingbone", 9.0, 0.0, Color(0.50, 0.49, 0.50), Color(0.16, 0.155, 0.17))
	var faces: ShaderMaterial = HollowKit.ash_mat("kingface", 12.0, 0.0, Color(0.40, 0.40, 0.435), Color(0.11, 0.112, 0.135))
	for m: ShaderMaterial in [down, bone, faces]:
		m.set_shader_parameter("paint", 1.0)
	# the collar: four rows of feathers, the lowest as long as a hand and the highest standing up round his neck
	for row in 4:
		var n: int = [17, 15, 13, 11][row]
		var collar: Mesh = FoeKit.shape("king_collar%d" % row, func() -> Array:
			var g := RandomNumberGenerator.new()
			g.seed = 70 + row
			var b: Array = []
			for i in n:
				var a: float = TAU * (i + 0.5 * (row % 2)) / n
				var out := Vector3(sin(a), 0, cos(a))
				var r := Vector2([0.55, 0.47, 0.36, 0.21][row], [0.35, 0.30, 0.24, 0.18][row])
				var long: float = ([0.62, 0.48, 0.36, 0.34][row] as float) * g.randf_range(0.80, 1.18)
				var over: float = [PI - 0.42, PI - 0.62, PI - 0.95, 0.50][row]
				var way: Basis = Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, over) * Basis(Vector3.BACK, g.randf_range(-0.16, 0.16))
				var at := Vector3(out.x * r.x, [0.84, 0.95, 1.06, 1.12][row], out.z * r.y)
				b.append(FoeKit.bit(BossBody.cut(BossBody.leaf(long, 0.19, g.randf_range(-0.05, 0.05), 0.45), 0.035, 0.25, 0.018), at, Vector3.ONE, way.get_euler(), Color(0.55, 0.55, 0.55), Color(1.0, 1.0, 1.0)))
				b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(0, 0.02, 0.022), Vector3(0, long * 0.5, 0.030), Vector3(0, long * 0.92, 0.018)]), [0.011, 0.009, 0.003], 5), at, Vector3.ONE, way.get_euler(), Color(0.35, 0.35, 0.36)))
			return b, 0.35)
		_piece(_torso, collar, down)
	# wings, or the want of them
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var w := Node3D.new()
		w.position = Vector3(sx * 0.17, 0.92, -0.24)
		_torso.add_child(w)
		_wings.append(w)
		var arm := MeshKit.bezier(Vector3.ZERO, Vector3(sx * 0.42, 0.62, -0.22), Vector3(sx * 0.95, 0.86, -0.30), Vector3(sx * 1.18, 0.22, -0.34), 14)
		_piece(w, FoeKit.shape("king_wingbone%d" % i, func() -> Array:
			var b: Array = [FoeKit.bit(MeshKit.tube(arm, FoeElite.radii(14, 0.060, 0.042, 0.018), 8), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color.WHITE)]
			b.append(FoeKit.lump(arm[8], Vector3.ONE * 0.062, Color(0.9, 0.9, 0.9)))
			b.append(FoeKit.stick(arm[8], arm[8] + Vector3(sx * 0.10, 0.24, 0.03), 0.030, 0.006, Color(0.8, 0.8, 0.8), Vector3(sx * 0.03, 0, 0), 6))
			for k in 3:
				b.append(FoeKit.stick(arm[13], arm[13] + Vector3(sx * (0.05 + 0.10 * k), -0.42 + 0.10 * k, -0.02 * k), 0.020, 0.004, Color(0.8, 0.8, 0.8), Vector3(sx * 0.04, 0, 0), 5))
			return b, 0.4), bone)
		var kept: Array = [1, 2, 3, 5, 6, 7, 8, 10, 11, 13] if i == 0 else [1, 2, 4, 5, 6, 8, 9, 12, 13]
		for k: int in kept:
			var q := Node3D.new()
			q.position = arm[k]
			w.add_child(q)
			var u: float = k / 13.0
			var long: float = lerpf(0.75, 1.75, sin(u * 2.2)) * (0.82 + 0.25 * absf(sin(k * 2.7)))
			var hang := Vector3(0.16, 0, sx * (0.10 + 0.55 * u))
			_quills.append([q, hang, k * 0.7 + i])
			_piece(q, FoeKit.shape("king_quill%d_%d" % [i, k], func() -> Array:
				# burnt down one side, most of them, and some only the rib of a feather
				var g := RandomNumberGenerator.new()
				g.seed = 300 + k * 3 + i
				var pts := PackedVector2Array()
				var steps := 12
				for s in steps:
					var f: float = float(s) / steps
					pts.append(Vector2(0.115 * sin(minf(f * 1.25, 1.0) * PI * 0.62 + 0.25) * (1.0 - 0.45 * g.randf() * f), -long * f))
				pts.append(Vector2(0.01, -long))
				for s in steps:
					var f: float = 1.0 - float(s + 1) / steps
					pts.append(Vector2(-0.085 * sin(minf(f * 1.25, 1.0) * PI * 0.62 + 0.25) * (1.0 - 0.8 * g.randf() * f), -long * f))
				pts.reverse()
				var b: Array = [FoeKit.bit(BossBody.cut(pts, 0.026, 0.14), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.38, 0.38, 0.40), Color(0.95, 0.95, 0.95))]
				b.append(FoeKit.stick(Vector3(0, 0.03, 0.018), Vector3(0.01, -long * 1.04, 0.012), 0.015, 0.004, Color(1, 1, 1), Vector3.ZERO, 5))
				return b, 0.35), down)
	# the faces
	for k in 7:
		var a: float = [0.0, 0.62, -0.58, 1.34, -1.30, 2.35, -2.42][k]
		var y: float = [1.12, 0.78, 0.86, 1.18, 0.62, 0.95, 1.05][k]
		var r: float = lerpf(0.86, 0.50, smoothstep(0.30, 1.50, y))
		var m := _piece(_skirt, FoeKit.shape("king_face", func() -> Array:
			var b: Array = [FoeKit.lump(Vector3.ZERO, Vector3(0.118, 0.165, 0.085), Color.WHITE, Color(-1, 0, 0), 0.02, 5)]
			b.append(FoeKit.bit(BossBody.cut(PackedVector2Array([Vector2(0.024, -0.045), Vector2(0.011, 0.045), Vector2(-0.011, 0.045), Vector2(-0.024, -0.045)]), 0.05, 0.4, 0.018), Vector3(0, -0.005, 0.082), Vector3.ONE, Vector3(-0.10, 0, 0), Color.WHITE))
			for sx: float in [1.0, -1.0]:
				b.append(FoeKit.lump(Vector3(sx * 0.047, 0.030, 0.064), Vector3(0.030, 0.019, 0.016), Color(0.86, 0.86, 0.86)))
				b.append(FoeKit.stick(Vector3(sx * 0.018, 0.020, 0.083), Vector3(sx * 0.080, 0.022, 0.060), 0.0055, 0.004, Color(0.18, 0.18, 0.2), Vector3(0, -0.012, 0.004), 5))
				b.append(FoeKit.stick(Vector3(sx * 0.016, 0.066, 0.082), Vector3(sx * 0.084, 0.060, 0.056), 0.008, 0.004, Color(0.6, 0.6, 0.6), Vector3(0, 0.014, 0.002), 5))
				b.append(FoeKit.blade(Vector3(sx * 0.02, 0.165, 0.02), Vector3(sx * 0.17, -0.24, -0.02), 0.075, Color(0.45, 0.45, 0.47), Color(0.75, 0.75, 0.77), Vector3(sx * 0.09, 0.02, 0.02), Vector3.RIGHT, 0.05, 0.35))
			b.append(FoeKit.lump(Vector3(0, -0.084, 0.072), Vector3(0.026, 0.0095, 0.011), Color(0.84, 0.80, 0.80)))
			return b, 0.15), faces, Vector3(sin(a) * r, y, cos(a) * r * 0.88), Vector3.ONE * lerpf(1.55, 1.15, smoothstep(0.6, 1.2, y)))
		_faces.append([m, m.scale])
		m.rotation = Vector3(-0.24, a, [0.05, -0.20, 0.24, 0.12, -0.30, 0.2, -0.1][k])
	# ribs, and what is behind them
	var ribs := Node3D.new()
	ribs.position = Vector3(0, 0.50, 0.38)
	_torso.add_child(ribs)
	var behind := _loose(ribs, WorldProps.ball(), Mats.toon(Color(0.012, 0.012, 0.018), {"outline": 0.0, "rim": 0.0}), Vector3.ZERO)
	behind.scale = Vector3(0.155, 0.235, 0.085)
	_solid.append([behind, behind.scale])
	_spark = Mats.toon(Color(1.0, 0.5, 0.15), {"emission": Color(1.4, 0.45, 0.08), "outline": 0.0})
	var spark := _loose(ribs, WorldProps.mesh("king_spark", func() -> Mesh: return MeshKit.blob(9, 0.30, 2.0)), _spark, Vector3(0.01, 0.01, 0.055))
	spark.scale = Vector3(0.040, 0.050, 0.035)
	_solid.append([spark, spark.scale])
	_piece(ribs, FoeKit.shape("king_ribs", func() -> Array:
		var b: Array = [FoeKit.stick(Vector3(0, 0.20, 0.080), Vector3(0, -0.13, 0.115), 0.020, 0.014, Color.WHITE, Vector3.ZERO, 6)]
		for sx: float in [1.0, -1.0]:
			for k in 5:
				var y: float = 0.165 - 0.075 * k
				b.append(FoeKit.bit(MeshKit.tube(MeshKit.bezier(Vector3(sx * 0.005, y, 0.10), Vector3(sx * 0.085, y + 0.02, 0.135), Vector3(sx * 0.165, y - 0.02, 0.09), Vector3(sx * 0.180, y - 0.055, 0.0), 8), FoeElite.radii(8, 0.013, 0.015, 0.008), 6), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color.WHITE, Color(0.7, 0.7, 0.7)))
			b.append(FoeKit.blade(Vector3(sx * 0.10, 0.27, 0.05), Vector3(sx * 0.20, -0.34, 0.02), 0.085, Color(0.5, 0.5, 0.5), Color(0.8, 0.8, 0.8), Vector3(sx * 0.10, 0, 0.05), Vector3.RIGHT, 0.03, 0.5))
		return b, 0.3), bone)
	# what there is of the gold
	var gold := Mats.toon(Color(0.80, 0.56, 0.20), {"spec": 0.9, "outline": 0.006, "emission": Color(0.10, 0.05, 0.0)})
	for k in 3:
		var a0: float = [0.2, 2.5, 4.4][k]
		var pts := PackedVector3Array()
		for s in 7:
			var a: float = a0 + s * [0.16, 0.11, 0.09][k]
			pts.append(Vector3(sin(a) * 0.232, 0.045 + 0.012 * sin(s * 2.0 + k), cos(a) * 0.252))
		_loose(crown, MeshKit.tube(pts, [Vector2(0.010, 0.030), Vector2(0.012, 0.036), Vector2(0.012, 0.038), Vector2(0.012, 0.038), Vector2(0.012, 0.038), Vector2(0.012, 0.034), Vector2(0.006, 0.016)], 6, Vector3.UP), gold, Vector3.ZERO)
		var mid: Vector3 = pts[3]
		_loose(crown, BossBody.cut(BossBody.leaf(0.20 + 0.05 * k, 0.075, 0.02), 0.022), gold, mid).rotation = Vector3(0.10, a0 + 0.4, 0.1 * k)
	# he is always coming away a little
	for e: Array in [[_torso, Vector3(0, 0.9, 0), 0.55, 26], [_skirt, Vector3(0, 0.5, 0), 0.95, 22]]:
		var p: CPUParticles3D = FoeKit.motes(Color(0.52, 0.53, 0.58, 0.8), e[3], 0.35, 0.085, 2.4)
		p.gravity = Vector3(0.12, 0.35, 0)
		p.emission_sphere_radius = e[2]
		p.position = e[1]
		(e[0] as Node3D).add_child(p)
		p.ready.connect(func() -> void: p.emitting = true)
		_falling.append(p)


## A turned shape whose skin is gathered into folds. prof: [y, half width, half depth].
static func robe(prof: Array, folds: int, deep: float, turn: float, ragged: bool = true) -> ArrayMesh:
	var segs := 66
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var y0: float = prof[0][0]
	var y1: float = prof[prof.size() - 1][0]
	var rows: int = prof.size() * 3 - 2
	for r in rows:
		var u: float = r / 3.0
		var i: int = mini(int(u), prof.size() - 2)
		var f: float = smoothstep(0.0, 1.0, u - i)
		var y: float = lerpf(prof[i][0], prof[i + 1][0], u - i)
		var w: float = lerpf(prof[i][1], prof[i + 1][1], f)
		var d: float = lerpf(prof[i][2], prof[i + 1][2], f)
		var low: float = 1.0 - (y - y0) / (y1 - y0)
		for s in segs + 1:
			var a: float = TAU * s / segs
			var g: float = pow(absf(sin(a * folds * 0.5 + turn + 0.6 * sin(a * 2.0) + (1.0 - low) * 0.5)), 0.75)
			var k: float = 1.0 - deep * (1.0 - g) * (0.35 + 0.9 * low)
			var yy: float = y + (0.10 * low * sin(a * 7.0 + turn) * sin(a * 3.0) if ragged and r == 0 else 0.0)
			verts.append(Vector3(cos(a) * w * k, maxf(yy, 0.0) if ragged and y0 == 0.0 else yy, sin(a) * d * k))
			uvs.append(Vector2(float(s) / segs, 1.0 - low))
	for r in rows - 1:
		for s in segs:
			var p0: int = r * (segs + 1) + s
			var p1: int = p0 + segs + 1
			idx.append_array(PackedInt32Array([p0, p0 + 1, p1, p1, p0 + 1, p1 + 1]))
	for i in range(0, idx.size(), 3):
		var c: Vector3 = (verts[idx[i]] + verts[idx[i + 1]] + verts[idx[i + 2]]) / 3.0
		var fn: Vector3 = (verts[idx[i + 2]] - verts[idx[i]]).cross(verts[idx[i + 1]] - verts[idx[i]])
		if fn.dot(Vector3(c.x, 0, c.z)) < 0.0:
			var t: int = idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = t
	return MeshKit.build(verts, uvs, idx)


func _piece(parent: Node3D, m: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := _loose(parent, m, mat, pos)
	mi.scale = scl
	if mat.shader == load("res://shaders/hollow_ash.gdshader"):
		_parts.append(mi)
	return mi


func _loose(parent: Node3D, m: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func param(what: String, v: float) -> void:
	for p in _parts:
		p.set_instance_shader_parameter(what, v)
	if what == "hold":
		for e: Array in _solid:
			(e[0] as Node3D).scale = (e[1] as Vector3) * maxf(0.001, smoothstep(0.35, 0.95, v))
		for p in _falling:
			p.emitting = v > 0.98


func head_at() -> Vector3:
	return _head.global_position


func pose(name_: String) -> void:
	want = name_


func tick(delta: float, rate: float = 7.0) -> void:
	_t += delta
	var k: float = 1.0 - exp(-rate * delta)
	var q: Dictionary = POSES[want]
	for key: String in q:
		if q[key] is Vector3:
			_p[key] = (_p[key] as Vector3).lerp(q[key], k)
		else:
			_p[key] = lerpf(float(_p[key]), float(q[key]), k)
	_settle(delta)


func _settle(_delta: float) -> void:
	var sq: float = _p["sq"]
	var breath: float = sin(_t * 1.1)
	var h: float = 1.0 - 0.60 * sq
	_skirt.scale = Vector3(1.0 + 0.34 * maxf(sq, 0.0), h, 1.0 + 0.40 * maxf(sq, 0.0))
	for e: Array in _faces:
		(e[0] as Node3D).scale = (e[1] as Vector3) * Vector3(1.0 / _skirt.scale.x, 1.0 / lerpf(1.0, h, 0.85), 1.0 / _skirt.scale.z)
	_skirt.rotation = Vector3(-0.10 * pace, 0.05 * sin(_t * 0.7), 0.03 * sin(_t * 1.3) * (1.0 + pace))
	_torso.position = Vector3(0, 1.80 * h + 0.012 * breath, 0.0)
	_torso.rotation = Vector3(float(_p["bow"]) + 0.02 * breath + 0.05 * pace, float(_p["turn"]), 0.02 * sin(_t * 0.8))
	_head.rotation = Vector3(float(_p["nod"]) - float(_p["bow"]) * 0.35, 0.06 * sin(_t * 0.6), 0.05 * sin(_t * 0.9))
	for i in 2:
		var s: Vector3 = _p["l" if i == 0 else "r"]
		_arms[i].rotation = s + Vector3(0.03 * sin(_t * 1.0 + i * 2.0), 0, 0.02 * sin(_t * 0.9 + i))
		_elbows[i].rotation.x = float(_p["le" if i == 0 else "re"]) + 0.03 * sin(_t * 1.2 + i)
		var f: float = _p["f"]
		for n in (_fingers[i] as Array).size():
			var e: Array = _fingers[i][n]
			(e[0] as Node3D).rotation.x = -0.12 - f * 1.15 + 0.06 * sin(_t * 1.7 + n * 0.9 + i)
			(e[1] as Node3D).rotation.x = -0.18 - f * 1.25
	# what is left of the wings goes up with his hands, and only droops when he does
	var lift: float = clampf(-sq * 10.0, 0.0, 1.0)
	var droop: float = clampf(sq, 0.0, 1.0)
	for i in _wings.size():
		var sx: float = 1.0 if i == 0 else -1.0
		_wings[i].rotation = Vector3(-0.10 + 0.22 * droop - 0.25 * lift, sx * (0.42 - 0.62 * lift + 0.04 * sin(_t * 1.3 + i)), sx * (-0.42 + 0.72 * lift - 0.40 * droop + 0.03 * breath))
	for q: Array in _quills:
		(q[0] as Node3D).rotation = (q[1] as Vector3) * (1.0 + 0.5 * lift) + Vector3(0.05 * sin(_t * 1.6 + float(q[2])) - 0.10 * pace, 0, 0.05 * sin(_t * 1.2 + float(q[2]) * 1.7))
	if _spark != null:
		_spark.set_shader_parameter("emission", Color(1.5, 0.48, 0.08) * (0.75 + 0.45 * sin(_t * 1.9)))
