class_name StrikerBody
extends KeeperBody
## THE STRIKER, to look at: the smith's helper, still waiting to be told to stop. A trip-hammer that was given legs because
## it was wanted in two places. A boiler for a body, black and riveted and patched; an anvil for a head, with a slot cut
## under the horn to see through; one arm a hammer, and one a pair of jaws for holding the work. Bellows heave on its back,
## a train of gears goes round on its side, and there is a grate in its belly that drops open when it has run out of wind.

const IRON := Color(0.26, 0.25, 0.29)
const BLACK := Color(0.11, 0.10, 0.13)
const STEEL := Color(0.62, 0.64, 0.72)
const RUST := Color(0.45, 0.20, 0.10)
const BRASS := Color(0.86, 0.60, 0.22)
const LEATHER := Color(0.36, 0.17, 0.10)

var _plate: ShaderMaterial
var _worn: ShaderMaterial
var _coal: ShaderMaterial
var _brass: ShaderMaterial
var _hide: ShaderMaterial
var _bright: ShaderMaterial
var _slot: ShaderMaterial
var _gate: Node3D
var _gears: Array = []               # [node, how fast]
var _lungs: Node3D
var _folds: Array[Node3D] = []
var _light: OmniLight3D
var _sparks: CPUParticles3D
var _smoke: CPUParticles3D
var _turning := 0.0


func _init() -> void:
	super()
	most = 9
	shoulder = Vector3(1.04, 0.80, 0.0)
	wake_time = 1.0
	_plate = stone({"cracks": 0.30, "crack_scale": 1.6, "chips": 0.55, "grain": 0.42, "bands": 0.0, "wet": 0.25, "grime": Color(0.06, 0.04, 0.04), "grime_amount": 0.5, "moss": Color(0.50, 0.22, 0.10), "moss_amount": 0.32, "rim_color": Color(1.0, 0.65, 0.35)}, 0.020)
	_worn = stone({"cracks": 0.24, "crack_scale": 2.2, "chips": 0.65, "grain": 0.30, "bands": 0.0, "wet": 0.6, "grime_amount": 0.35, "rim_color": Color(1.0, 0.75, 0.5)}, 0.020)
	_coal = core({"scale": 4.0, "speed": 0.7})
	_brass = Mats.toon(Color.WHITE, {"spec": 0.9, "rim": 0.5, "outline": 0.010})
	_hide = Mats.toon(Color.WHITE, {"rim": 0.3, "outline": 0.012})
	_bright = Mats.toon(Color.WHITE, {"spec": 1.0, "rim": 0.6, "outline": 0.012})
	_slot = Mats.toon(Color(1.0, 0.55, 0.15), {"emission": Color(0, 0, 0), "outline": 0.0})
	_parts()
	_make_hips()
	_make_chest()
	_make_head()
	_make_hammer()
	_make_jaws()
	for sx: float in [1.0, -1.0]:
		_make_leg(sx)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.48, 0.14)
	_light.omni_range = 6.5
	_light.position = Vector3(0, 0.35, 1.2)
	chest.add_child(_light)
	_sparks = FoeKit.motes(Color(1.0, 0.62, 0.18), 34, 3.2, 0.06, 0.9)
	_sparks.gravity = Vector3(0, -5.0, 0)
	_sparks.position = Vector3(0, 0.30, 0.8)
	chest.add_child(_sparks)
	_smoke = FoeKit.motes(Color(0.46, 0.43, 0.44), 22, 1.4, 0.40, 2.0)
	_smoke.gravity = Vector3(0, 1.2, 0)
	_smoke.position = Vector3(-0.42, 1.95, -0.46)
	_smoke.emission_sphere_radius = 0.08
	chest.add_child(_smoke)


static func _girth(v: float) -> Vector2:
	var w: float = 0.62 + 0.40 * sin(clampf(v * 0.92 + 0.06, 0.0, 1.0) * PI)
	return Vector2(w, w * 0.88)


## Rivets along the edges of a piece of plate, and the seam inside them.
static func _riveted(u: float, v: float, across: float = 5.0, up: float = 4.0) -> float:
	var e: float = minf(minf(u, 1.0 - u) * across, minf(v, 1.0 - v) * up)
	return 0.020 * exp(-pow((e - 0.95) / 0.10, 2.0))


static func _heads(a0: float, a1: float, y0: float, y1: float, way: Callable, n: int, m: int, c: Color) -> Array:
	var b: Array = []
	for i in n + 1:
		for q: float in [0.09, 0.91]:
			b.append([lerpf(0.05, 0.95, float(i) / n), q])
	for i in range(1, m):
		for q: float in [0.05, 0.95]:
			b.append([q, float(i) / m])
	var out: Array = []
	for e: Array in b:
		var a: float = lerpf(a0, a1, e[0])
		var r: Vector2 = way.call(float(e[1]))
		out.append(FoeKit.lump(Vector3(sin(a) * (r.x + 0.025), lerpf(y0, y1, e[1]), cos(a) * (r.y + 0.025)), Vector3.ONE * 0.034, c, Color(-1, 0, 0), 0.03))
	return out


func _shell(id: String, mid: Vector3, make: Callable) -> Mesh:
	return FoeKit.shape("striker_" + id, func() -> Array:
		var b: Array = make.call()
		for e: Array in b:
			e[1] = (e[1] as Transform3D).translated(-mid)
		return b, 0.25)


## A wheel with teeth, lying in XY.
static func _gear(r: float, teeth: int, thick: float, c: Color) -> Array:
	var pts := PackedVector2Array()
	for i in teeth:
		for e: Array in [[0.0, 0.86], [0.18, 1.0], [0.50, 1.0], [0.68, 0.86]]:
			var a: float = TAU * (i + float(e[0])) / teeth
			pts.append(Vector2(cos(a), sin(a)) * r * float(e[1]))
	var b: Array = [FoeKit.bit(BossBody.cut(pts, thick, 0.10), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c, c.lightened(0.1))]
	b.append(FoeKit.bit(MeshKit.ring(r * 0.55, r * 0.55, Vector2(r * 0.06, thick * 0.3), 20, 6), Vector3(0, 0, thick * 0.5), Vector3.ONE, Vector3(PI * 0.5, 0, 0), BLACK))
	b.append(FoeKit.lump(Vector3(0, 0, thick * 0.55), Vector3(r * 0.20, r * 0.20, thick * 0.5), BRASS))
	for i in 5:
		var a: float = TAU * i / 5.0
		b.append(FoeKit.lump(Vector3(cos(a), sin(a), 0) * r * 0.55 + Vector3(0, 0, thick * 0.5), Vector3.ONE * r * 0.09, BLACK))
	return b


func _make_hips() -> void:
	FoeKit.part(hips, FoeKit.shape("striker_core_hips", func() -> Array: return [FoeKit.lump(Vector3(0, -0.02, 0), Vector3(0.50, 0.30, 0.42), Color.WHITE)], 0.0), _coal)
	FoeKit.part(hips, FoeKit.shape("striker_hips", func() -> Array:
		var way := func(v: float) -> Vector2: return Vector2(0.72, 0.60).lerp(Vector2(0.62, 0.52), v)
		var b: Array = []
		for i in 4:
			var a: float = TAU * i / 4.0 + PI * 0.25
			b.append(FoeKit.bit(BossBody.slab(a - 0.76, a + 0.76, -0.34, 0.14, way, 0.08, 20 + i, _riveted.bind(4.0, 3.0)), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, BLACK if i % 2 else IRON, IRON))
			b.append_array(_heads(a - 0.76, a + 0.76, -0.34, 0.14, way, 4, 2, STEEL.darkened(0.3)))
		return b, 0.3), _plate)
	# a smith's apron, that somebody tied on it for a joke and never took off again
	var ap: Node3D = FoeKit.pivot(hips, Vector3(0, 0.12, 0.60))
	hang(ap, 0.5)
	FoeKit.part(ap, FoeKit.shape("striker_apron", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 4
		var b: Array = [FoeKit.bit(BossBody.cut(PackedVector2Array([Vector2(0.36, -0.52), Vector2(0.40, -0.20), Vector2(0.34, 0.0), Vector2(-0.34, 0.0), Vector2(-0.40, -0.20), Vector2(-0.38, -0.60), Vector2(-0.24, -0.70), Vector2(-0.16, -0.58), Vector2(-0.02, -0.74), Vector2(0.12, -0.60), Vector2(0.24, -0.68)]), 0.045, 0.06), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, LEATHER.darkened(0.45), LEATHER)]
		for i in 8:          # burns
			b.append(FoeKit.lump(Vector3(g.randf_range(-0.30, 0.30), g.randf_range(-0.52, -0.08), 0.022), Vector3(0.035, 0.030, 0.006) * g.randf_range(0.6, 1.5), Color(0.07, 0.04, 0.03)))
		b.append(FoeKit.bit(MeshKit.ring(0.66, 0.05, Vector2(0.03, 0.045), 24, 6), Vector3(0, 0.0, -0.05), Vector3(0.62, 1, 1), Vector3.ZERO, LEATHER.darkened(0.3)))
		return b, 0.35), _hide)
	for e: Array in [[0.44, "tongs"], [-0.46, "punch"]]:      # and its tools on hooks
		var h: Node3D = FoeKit.pivot(hips, Vector3(float(e[0]), 0.08, 0.50))
		hang(h, 1.1)
		FoeKit.part(h, FoeKit.shape("striker_" + str(e[1]), func() -> Array:
			var b: Array = BossBody.chain(2, 0.042, STEEL.darkened(0.4))
			if str(e[1]) == "tongs":
				for s: float in [1.0, -1.0]:
					b.append(FoeKit.stick(Vector3(s * 0.02, -0.14, 0), Vector3(-s * 0.06, -0.36, 0), 0.018, 0.016, STEEL.darkened(0.2), Vector3(s * 0.03, 0, 0), 6))
					b.append(FoeKit.stick(Vector3(-s * 0.06, -0.36, 0), Vector3(-s * 0.02, -0.50, 0), 0.016, 0.020, STEEL.darkened(0.2), Vector3(-s * 0.05, 0, 0), 6))
				b.append(FoeKit.lump(Vector3(0, -0.27, 0), Vector3.ONE * 0.030, BRASS))
			else:
				b.append(FoeKit.bit(MeshKit.column([[-0.46, 0.012, 0.012], [-0.40, 0.030, 0.030], [-0.20, 0.036, 0.036], [-0.16, 0.050, 0.050], [-0.12, 0.030, 0.030]], 8), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, STEEL, STEEL.darkened(0.3)))
			return b, 0.3), _bright)


func _make_chest() -> void:
	FoeKit.part(chest, FoeKit.shape("striker_core_chest", func() -> Array:
		var pts := PackedVector3Array()
		var r: Array = []
		for i in 11:
			var v: float = i / 10.0
			pts.append(Vector3(0, -0.12 + v * 1.20, 0))
			r.append(_girth(v) - Vector2(0.11, 0.10))
		return [FoeKit.bit(MeshKit.tube(pts, r, 26), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color.WHITE)], 0.0), _coal)
	var i := 0
	for e: Array in [["front_l", 0.50, 1.42, 0.10, 0.92, 6, IRON], ["front_r", -0.50, -1.42, 0.10, 0.92, 3, RUST.lerp(IRON, 0.5)], ["side_l", 1.50, 2.36, 0.06, 0.96, -1, BLACK.lightened(0.05)], ["side_r", -1.50, -2.36, 0.06, 0.96, 8, IRON], ["rear", 2.44, TAU - 2.44, 0.06, 0.96, -1, BLACK.lightened(0.04)], ["bib", -0.42, 0.42, 0.76, 1.08, -1, IRON], ["sill", -0.95, 0.95, -0.13, 0.10, -1, BLACK]]:
		i += 1
		var a0: float = e[1]
		var a1: float = e[2]
		var y0: float = e[3]
		var y1: float = e[4]
		var c: Color = e[6]
		var way := func(k: float) -> Vector2: return _girth((lerpf(y0, y1, k) + 0.12) / 1.20) + Vector2.ONE * 0.02 * (i % 2)
		var a: float = (a0 + a1) * 0.5
		var w: Vector2 = way.call(0.5)
		var mid := Vector3(sin(a) * w.x, (y0 + y1) * 0.5, cos(a) * w.y)
		var m: Mesh = _shell(str(e[0]), mid, func() -> Array:
			var b: Array = [FoeKit.bit(BossBody.slab(a0, a1, y0, y1, way, 0.10, 40 + i, _riveted, 0.02, 0.02), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c.darkened(0.2), c)]
			b.append_array(_heads(a0, a1, y0, y1, way, 4, 4, STEEL.darkened(0.25)))
			return b)
		if int(e[5]) >= 0:
			plate(chest, m, _plate, mid, int(e[5]))
		else:
			FoeKit.part(chest, m, _plate, mid)
	# hoops, a patch, and a gauge that has been at the top of the red for years
	FoeKit.part(chest, FoeKit.shape("striker_hoops", func() -> Array:
		var b: Array = []
		for y: float in [1.02, 1.10]:
			var w: Vector2 = _girth((y + 0.12) / 1.20)
			b.append(FoeKit.bit(MeshKit.ring(w.x + 0.02, w.y + 0.02, Vector2(0.040, 0.050), 34, 7), Vector3(0, y, 0), Vector3.ONE, Vector3.ZERO, STEEL.darkened(0.35)))
		b.append(FoeKit.bit(BossBody.cut(PackedVector2Array([Vector2(0.17, -0.14), Vector2(0.19, 0.12), Vector2(-0.15, 0.16), Vector2(-0.18, -0.11)]), 0.05, 0.12), Vector3(0.78, 0.40, 0.52), Vector3.ONE, Vector3(0, 0.98, 0.2), RUST, RUST.lightened(0.1)))
		return b, 0.35), _worn)
	FoeKit.part(chest, FoeKit.shape("striker_gauge", func() -> Array:
		var at := Vector3(0.0, 0.925, 0.90)
		var b: Array = [FoeKit.bit(MeshKit.ring(0.125, 0.125, Vector2(0.026, 0.040), 22, 7), at, Vector3.ONE, Vector3(PI * 0.5 - 0.25, 0, 0), BRASS), FoeKit.bit(BossBody.cut(BossBody.disc(0.115, 18), 0.03), at, Vector3.ONE, Vector3(-0.25, 0, 0), Color(0.90, 0.86, 0.74))]
		b.append(FoeKit.bit(BossBody.cut(PackedVector2Array([Vector2(0.012, -0.02), Vector2(0.004, 0.092), Vector2(-0.004, 0.092), Vector2(-0.012, -0.02)]), 0.02), at + Vector3(0, 0.005, 0.025), Vector3.ONE, Vector3(-0.25, 0, -1.9), Color(0.75, 0.10, 0.06)))
		for sx: float in [1.0, -1.0]:       # pipes up the front of it
			b.append(FoeKit.bit(MeshKit.tube(MeshKit.bezier(Vector3(sx * 0.12, 0.92, 0.86), Vector3(sx * 0.36, 0.94, 0.94), Vector3(sx * 0.50, 0.74, 0.86), Vector3(sx * 0.52, 0.42, 0.84), 10), FoeElite.radii(10, 0.030, 0.034, 0.034), 7), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, BRASS.darkened(0.25), BRASS))
			b.append(FoeKit.lump(Vector3(sx * 0.52, 0.42, 0.84), Vector3.ONE * 0.055, BRASS))
		return b, 0.25), _brass)
	# the grate, hinged at the foot: it falls open
	FoeKit.part(chest, FoeKit.shape("striker_hearth", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.round_box(Vector3(0.86, 0.13, 0.16), 0.03, 0.015, 4), Vector3(0, 0.70, 0.82), Vector3.ONE, Vector3.ZERO, STEEL.darkened(0.4)), FoeKit.bit(MeshKit.round_box(Vector3(0.86, 0.11, 0.18), 0.03, 0.015, 5), Vector3(0, 0.12, 0.82), Vector3.ONE, Vector3.ZERO, STEEL.darkened(0.4))]
		for sx: float in [1.0, -1.0]:
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.13, 0.62, 0.17), 0.03, 0.015, 6), Vector3(sx * 0.40, 0.41, 0.82), Vector3.ONE, Vector3(0, sx * 0.1, 0), STEEL.darkened(0.45)))
		return b, 0.35), _worn)
	FoeKit.part(chest, WorldProps.mesh("striker_coals", func() -> Mesh: return MeshKit.blob(19, 0.30, 2.0)), core({"scale": 5.0, "speed": 0.9}), Vector3(0, 0.36, 0.66), Vector3(0.34, 0.24, 0.16))
	_gate = FoeKit.pivot(chest, Vector3(0, 0.17, 0.90))
	FoeKit.part(_gate, FoeKit.shape("striker_gate", func() -> Array:
		var b: Array = []
		for k in 6:
			b.append(FoeKit.stick(Vector3((k - 2.5) * 0.118, 0.0, 0), Vector3((k - 2.5) * 0.118, 0.48, 0), 0.026, 0.026, BLACK.lightened(0.06), Vector3(0, 0, 0.05), 7))
		for y: float in [0.02, 0.25, 0.47]:
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.70, 0.052, 0.055), 0.015, 0.01, 8), Vector3(0, y, 0.03 if y > 0.1 and y < 0.4 else 0.0), Vector3.ONE, Vector3.ZERO, STEEL.darkened(0.5)))
		b.append(FoeKit.lump(Vector3(0, 0.47, 0.05), Vector3(0.06, 0.045, 0.05), BRASS))
		return b, 0.35), _worn)
	# the train of gears on its left side
	for e: Array in [[Vector3(0.93, 0.62, 0.10), 0.25, 14, 1.0], [Vector3(0.90, 0.24, 0.32), 0.17, 10, -1.4], [Vector3(0.88, 0.26, -0.14), 0.20, 11, -1.27]]:
		var g: Node3D = FoeKit.pivot(chest, e[0])
		g.rotation = Vector3(0, PI * 0.5 - 0.10, 0)
		var wheel: Node3D = FoeKit.pivot(g, Vector3.ZERO)
		FoeKit.part(wheel, FoeKit.shape("striker_gear%d" % int(e[2]), func() -> Array: return _gear(float(e[1]), int(e[2]), 0.075, STEEL.darkened(0.25) if int(e[2]) != 10 else BRASS.darkened(0.1)), 0.3), _bright)
		_gears.append([wheel, e[3]])
	# bellows, on its back; and a chimney with a hat
	_lungs = FoeKit.pivot(chest, Vector3(0.12, 0.55, -0.92))
	for k in 6:
		var f: Node3D = FoeKit.pivot(_lungs, Vector3(0, 0, -0.07 * k))
		FoeKit.part(f, FoeKit.shape("striker_fold%d" % (k % 2), func() -> Array:
			var r: float = 0.44 if k % 2 else 0.36
			return [FoeKit.bit(MeshKit.ring(r * 0.52, r * 0.70, Vector2(r * 0.40, 0.055), 22, 8), Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0), LEATHER if k % 2 else LEATHER.darkened(0.4))], 0.35), _hide)
		_folds.append(f)
	var lid: Node3D = FoeKit.pivot(_folds[5], Vector3(0, 0, -0.06))
	FoeKit.part(lid, FoeKit.shape("striker_board", func() -> Array:
		var b: Array = [FoeKit.bit(BossBody.cut(BossBody.leaf(1.0, 0.80, 0.0, 0.45), 0.07, 0.08), Vector3(0, -0.50, 0), Vector3.ONE, Vector3(0, PI, 0), Color(0.42, 0.27, 0.15), Color(0.55, 0.38, 0.22))]
		for q in 7:
			var a: float = TAU * q / 7.0
			b.append(FoeKit.lump(Vector3(cos(a) * 0.30, sin(a) * 0.36, -0.045), Vector3.ONE * 0.026, BRASS))
		b.append(FoeKit.stick(Vector3(0, 0.44, 0), Vector3(0, 0.80, -0.05), 0.034, 0.028, Color(0.42, 0.27, 0.15), Vector3.ZERO, 7))
		return b, 0.35), _hide)
	FoeKit.part(chest, FoeKit.shape("striker_chimney", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.column([[0.0, 0.17, 0.17], [0.06, 0.135, 0.135], [0.46, 0.125, 0.125], [0.50, 0.15, 0.15], [0.54, 0.125, 0.125], [0.86, 0.120, 0.120], [0.90, 0.155, 0.155], [0.94, 0.12, 0.12]], 14), Vector3(-0.42, 0.98, -0.46), Vector3.ONE, Vector3(-0.06, 0, 0.05), BLACK.lightened(0.05), RUST)]
		b.append(FoeKit.bit(MeshKit.column([[0.0, 0.23, 0.23], [0.03, 0.24, 0.24], [0.14, 0.03, 0.03]], 12), Vector3(-0.46, 2.02, -0.52), Vector3.ONE, Vector3(0.10, 0, 0.12), RUST, IRON))
		for q in 3:
			var a: float = TAU * q / 3.0
			b.append(FoeKit.stick(Vector3(-0.465 + cos(a) * 0.12, 1.90, -0.515 + sin(a) * 0.12), Vector3(-0.465 + cos(a) * 0.17, 2.05, -0.515 + sin(a) * 0.17), 0.014, 0.014, BLACK, Vector3.ZERO, 5))
		return b, 0.35), _plate)


func _make_head() -> void:
	head = FoeKit.pivot(chest, Vector3(0, 1.10, 0.20))
	# an anvil: the foot of it for a neck, the horn for a nose, the heel standing out behind
	FoeKit.part(head, FoeKit.shape("striker_anvil", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.column([[0.0, 0.36, 0.30], [0.08, 0.34, 0.28], [0.14, 0.22, 0.20], [0.26, 0.20, 0.19], [0.34, 0.27, 0.26]], 20), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, BLACK, IRON)]
		b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.54, 0.30, 0.66), 0.06, 0.03, 12), Vector3(0, 0.50, -0.04), Vector3.ONE, Vector3.ZERO, IRON, STEEL.darkened(0.15)))
		b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(0, 0.52, 0.22), Vector3(0, 0.53, 0.46), Vector3(0, 0.56, 0.66), Vector3(0, 0.60, 0.82)]), [Vector2(0.25, 0.135), Vector2(0.19, 0.115), Vector2(0.105, 0.075), Vector2(0.02, 0.02)], 14), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, IRON, STEEL))
		b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.44, 0.13, 0.34), 0.04, 0.02, 13), Vector3(0, 0.585, -0.48), Vector3.ONE, Vector3(-0.05, 0, 0), IRON, STEEL.darkened(0.2)))
		for k in 7:         # the face of it, dinted by ten thousand blows
			b.append(FoeKit.lump(Vector3(0.18 * sin(k * 2.3), 0.652, -0.05 + 0.24 * cos(k * 1.7)), Vector3(0.055, 0.008, 0.045), BLACK.lightened(0.12)))
		return b, 0.3), _worn)
	FoeKit.part(head, FoeKit.shape("striker_slot", func() -> Array: return [FoeKit.bit(MeshKit.round_box(Vector3(0.50, 0.085, 0.10), 0.02, 0.0, 3), Vector3(0, 0.375, 0.235), Vector3.ONE, Vector3.ZERO, Color(0.03, 0.02, 0.02))], 0.0), _hide)
	for sx: float in [1.0, -1.0]:
		FoeKit.part(head, WorldProps.ball(), _slot, Vector3(sx * 0.125, 0.375, 0.285), Vector3(0.050, 0.028, 0.016))
		FoeKit.part(head, FoeKit.shape("striker_brow%d" % int(sx), func() -> Array: return [FoeKit.bit(MeshKit.round_box(Vector3(0.30, 0.07, 0.10), 0.02, 0.01, 14), Vector3(sx * 0.15, 0.435, 0.29), Vector3.ONE, Vector3(0, 0, sx * 0.20), STEEL.darkened(0.3)), FoeKit.lump(Vector3(sx * 0.27, 0.45, 0.10), Vector3(0.05, 0.075, 0.075), BRASS)], 0.3), _worn)
	jaw = FoeKit.pivot(head, Vector3(0, 0.24, 0.06))
	FoeKit.part(jaw, FoeKit.shape("striker_jaw", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.round_box(Vector3(0.46, 0.13, 0.36), 0.05, 0.02, 15), Vector3(0, -0.03, 0.16), Vector3.ONE, Vector3(0.05, 0, 0), IRON, RUST)]
		for k in 6:
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.052, 0.085, 0.045), 0.012, 0.01, k), Vector3((k - 2.5) * 0.070, 0.055, 0.315), Vector3.ONE, Vector3.ZERO, STEEL))
		return b, 0.3), _worn)


func _arm_common(up: Node3D, sx: float) -> void:
	FoeKit.part(up, FoeKit.shape("striker_upper%d" % int(sx), func() -> Array:
		var b: Array = []
		for k in 3:          # lames over the shoulder
			b.append(FoeKit.bit(MeshKit.blob(80 + k, 0.03, 1.2), Vector3(sx * (0.02 + 0.05 * k), 0.10 - 0.13 * k, 0), Vector3(0.44 - 0.035 * k, 0.20, 0.42 - 0.03 * k), Vector3(0, 0, -sx * 0.35), IRON if k % 2 else BLACK.lightened(0.05), STEEL.darkened(0.35)))
			for q in 5:
				var a: float = (q - 2) * 0.5
				b.append(FoeKit.lump(Vector3(sx * (0.02 + 0.05 * k) + sx * cos(a) * (0.42 - 0.035 * k), 0.02 - 0.13 * k - 0.05, sin(a) * (0.40 - 0.03 * k)), Vector3.ONE * 0.030, STEEL.darkened(0.2)))
		b.append(FoeKit.stick(Vector3(0, -0.20, 0), Vector3(0, -upper, 0), 0.145, 0.13, BLACK.lightened(0.04), Vector3.ZERO, 14))
		b.append(FoeKit.lump(Vector3(0, -upper, 0), Vector3(0.23, 0.21, 0.21), IRON, STEEL.darkened(0.3)))
		return b, 0.3), _plate)
	FoeKit.part(up, FoeKit.shape("striker_ram%d" % int(sx), func() -> Array:      # a piston down the back of it
		return [FoeKit.stick(Vector3(sx * 0.02, -0.28, -0.24), Vector3(0, -0.66, -0.21), 0.075, 0.075, BRASS.darkened(0.2), Vector3.ZERO, 10), FoeKit.stick(Vector3(0, -0.64, -0.21), Vector3(0, -0.96, -0.17), 0.038, 0.038, STEEL, Vector3.ZERO, 8), FoeKit.lump(Vector3(0, -0.97, -0.17), Vector3.ONE * 0.06, STEEL)], 0.2), _bright)


func _make_hammer() -> void:
	var ab: Array = add_arm()
	_arm_common(ab[0], 1.0)
	var low: Node3D = ab[1]
	FoeKit.part(low, FoeKit.shape("striker_haft", func() -> Array:
		var b: Array = [FoeKit.stick(Vector3(0, 0.05, 0), Vector3(0, -0.88, 0), 0.155, 0.185, Color(0.34, 0.21, 0.12), Vector3.ZERO, 14, Color(0.24, 0.14, 0.08))]
		for k in 4:
			b.append(FoeKit.bit(MeshKit.ring(0.175 + 0.008 * k, 0.175 + 0.008 * k, Vector2(0.030, 0.045), 22, 7), Vector3(0, -0.12 - 0.21 * k, 0), Vector3.ONE, Vector3.ZERO, STEEL.darkened(0.3)))
		return b, 0.35), _worn)
	# the tup: a block of iron as big as a pig, its two faces polished by what they have hit
	var mid := Vector3(0, -1.08, 0)
	FoeKit.part(low, FoeKit.shape("striker_tup", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.round_box(Vector3(0.62, 0.50, 0.96), 0.09, 0.03, 22), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, BLACK, IRON)]
		for s: float in [1.0, -1.0]:
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.72, 0.60, 0.20), 0.07, 0.035, 23), Vector3(0, 0, s * 0.50), Vector3.ONE, Vector3.ZERO, IRON, STEEL))
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.66, 0.11, 0.09), 0.02, 0.01, 24), Vector3(0, 0, s * 0.26), Vector3(1, 5.2, 1), Vector3.ZERO, BRASS.darkened(0.45), BRASS.darkened(0.2)))
		return b, 0.35), _worn, mid)
	FoeKit.part(low, FoeKit.shape("striker_mark", func() -> Array: return [FoeKit.bit(BossBody.cut(BossBody.leaf(0.36, 0.20, 0.05, 0.3), 0.04), Vector3(0.325, -0.18, 0), Vector3.ONE, Vector3(0, PI * 0.5, 0), BRASS), FoeKit.bit(BossBody.cut(BossBody.leaf(0.36, 0.20, 0.05, 0.3), 0.04), Vector3(-0.325, -0.18, 0), Vector3.ONE, Vector3(0, -PI * 0.5, 0), BRASS)], 0.2), _brass, mid)


func _make_jaws() -> void:
	var ab: Array = add_arm()
	_arm_common(ab[0], -1.0)
	var low: Node3D = ab[1]
	var way := func(v: float) -> Vector2: return Vector2.ONE * lerpf(0.34, 0.24, v)
	for k in 3:
		var a: float = TAU * k / 3.0
		var mid := Vector3(sin(a) * 0.29, -0.40, cos(a) * 0.29)
		var m: Mesh = _shell("vambrace%d" % k, mid, func() -> Array:
			var b: Array = [FoeKit.bit(BossBody.slab(a - 0.98, a + 0.98, -0.74, -0.06, way, 0.08, 66 + k, _riveted.bind(4.0, 4.0), 0.02, 0.02), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, IRON, RUST if k == 1 else IRON)]
			b.append_array(_heads(a - 0.98, a + 0.98, -0.74, -0.06, way, 3, 3, STEEL.darkened(0.25)))
			return b)
		if k == 1:
			plate(low, m, _plate, mid, 5)
		else:
			FoeKit.part(low, m, _plate, mid)
	FoeKit.part(low, FoeKit.shape("striker_core_fore", func() -> Array: return [FoeKit.stick(Vector3(0, 0, 0), Vector3(0, -0.82, 0), 0.17, 0.22, Color.WHITE, Vector3.ZERO, 12)], 0.0), _coal)
	FoeKit.part(low, FoeKit.shape("striker_vice", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.round_box(Vector3(0.66, 0.24, 0.44), 0.06, 0.03, 31), Vector3(0, -0.88, 0), Vector3.ONE, Vector3.ZERO, BLACK, IRON)]
		for s: float in [1.0, -1.0]:      # two jaws like a vice's, toothed inside
			b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(s * 0.26, -0.90, 0), Vector3(s * 0.36, -1.08, 0.02), Vector3(s * 0.28, -1.28, 0.03), Vector3(s * 0.09, -1.38, 0.03)]), [Vector2(0.13, 0.19), Vector2(0.125, 0.18), Vector2(0.10, 0.16), Vector2(0.045, 0.12)], 12, Vector3.RIGHT), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, IRON, STEEL))
			for q in 4:
				b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.08, 0.05, 0.26), 0.012, 0.01, 50 + q), Vector3(s * (0.20 - 0.028 * q), -1.05 - 0.075 * q, 0.02), Vector3.ONE, Vector3(0, 0, s * 0.25), STEEL.darkened(0.2)))
		b.append(FoeKit.stick(Vector3(-0.42, -0.88, 0), Vector3(0.42, -0.88, 0), 0.055, 0.055, STEEL, Vector3.ZERO, 10))
		return b, 0.3), _worn)


func _make_leg(sx: float) -> void:
	var th: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	var shin: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	var foot: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	FoeKit.part(th, FoeKit.shape("striker_thigh", func() -> Array:
		var way := func(v: float) -> Vector2: return Vector2.ONE * lerpf(0.23, 0.31, v)
		var b: Array = [FoeKit.stick(Vector3.ZERO, Vector3(0, -0.60, 0), 0.17, 0.15, BLACK, Vector3.ZERO, 12), FoeKit.lump(Vector3(0, -0.60, 0), Vector3(0.21, 0.19, 0.21), STEEL.darkened(0.35))]
		for s: float in [0.0, PI]:
			b.append(FoeKit.bit(BossBody.slab(s - 1.35, s + 1.35, -0.50, 0.02, way, 0.07, 71, _riveted.bind(4.0, 3.0), 0.02, 0.02), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, IRON, BLACK.lightened(0.08)))
			b.append_array(_heads(s - 1.35, s + 1.35, -0.50, 0.02, way, 4, 2, STEEL.darkened(0.3)))
		return b, 0.3), _plate)
	FoeKit.part(shin, FoeKit.shape("striker_shin", func() -> Array:
		var b: Array = [FoeKit.stick(Vector3(0, 0, -0.05), Vector3(0, -0.60, -0.03), 0.10, 0.12, BLACK, Vector3.ZERO, 12)]
		var way := func(v: float) -> Vector2: return Vector2.ONE * (lerpf(0.33, 0.25, v))
		b.append(FoeKit.bit(BossBody.slab(-1.7, 1.7, -0.64, 0.02, way, 0.08, 74, _riveted.bind(5.0, 4.0), 0.02, 0.02), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, IRON, RUST.lerp(IRON, 0.6)))
		b.append_array(_heads(-1.7, 1.7, -0.64, 0.02, way, 6, 3, STEEL.darkened(0.25)))
		return b, 0.3), _plate)
	FoeKit.part(shin, FoeKit.shape("striker_spring", func() -> Array:
		var pts := PackedVector3Array()
		for k in 41:
			var a: float = k * 0.80
			pts.append(Vector3(cos(a) * 0.105, -0.08 - k * 0.0125, -0.20 + sin(a) * 0.105))
		var r: Array = []
		for k in 41:
			r.append(0.024)
		return [FoeKit.bit(MeshKit.tube(pts, r, 6), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, STEEL, STEEL)], 0.2), _bright)
	FoeKit.part(foot, FoeKit.shape("striker_foot", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.round_box(Vector3(0.62, 0.20, 0.92), 0.06, 0.03, 81), Vector3(0, 0.10, 0.08), Vector3.ONE, Vector3.ZERO, BLACK, IRON), FoeKit.bit(MeshKit.round_box(Vector3(0.44, 0.20, 0.50), 0.07, 0.03, 82), Vector3(0, 0.25, -0.04), Vector3.ONE, Vector3.ZERO, IRON, STEEL.darkened(0.4))]
		b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.66, 0.16, 0.17), 0.05, 0.02, 83), Vector3(0, 0.12, 0.52), Vector3.ONE, Vector3.ZERO, STEEL.darkened(0.3), STEEL))
		for k in 5:
			b.append(FoeKit.lump(Vector3((k - 2) * 0.13, 0.205, 0.36), Vector3.ONE * 0.034, STEEL.darkened(0.15)))
		return b, 0.35), _worn)
	leg(th, shin, foot, hips, Vector3(sx * 0.36, -0.10, 0), Vector3(sx * 0.56, 0, 0.0), 0.60, 0.60)


# ---------------------------------------------------------------- what it does with all that

func _ground() -> Node:
	return host.get_parent() if host != null and is_instance_valid(host) else get_parent()


func on_wake() -> void:
	Sfx.play("block", -1.0, 0.35)
	Sfx.play("flare", -5.0, 0.5)
	for k in 6:
		FoeKit.puff_in(_ground(), global_position + Vector3(cos(k * 1.05) * 0.7, 0.4 + 0.4 * k, sin(k * 1.05) * 0.7), Color(0.25, 0.22, 0.22), 9, 2.0, 0.36)


func on_step() -> void:
	Sfx.play("block", -19.0, 0.42)
	Sfx.play("stone", -14.0, 2.0)
	FoeKit.puff_in(_ground(), global_position + global_basis.z * 0.3 + Vector3(0, 0.08, 0), Color(0.45, 0.40, 0.38), 6, 1.8, 0.22)


## Open while it rears up (drawing on its fire), and hanging wide when a bolt has choked it. Not otherwise.
func breast_open(state: String, left: float) -> float:
	var w := host as ForgeStriker
	if w == null:
		return 0.0
	if state == "windup":
		return 0.55 * smoothstep(0.9, 0.6, left)
	if state == "recover" and w.choked:
		return 1.0 - smoothstep(0.42, 0.0, left)
	return 0.0


func part_doors(k: float) -> void:
	_gate.rotation.x = 1.95 * k + 0.05 * sin(t * 11.0) * k


func kindle(delta: float, state: String, hurt: float) -> void:
	var up: float = smoothstep(0.0, 1.0, awake)
	var work := 1.0
	match state:
		"windup": work = 3.4
		"slam": work = 0.0
		"recover": work = 0.35
	_turning = lerpf(_turning, work * up, 1.0 - exp(-5.0 * delta))
	for g: Array in _gears:
		(g[0] as Node3D).rotation.z += float(g[1]) * _turning * 2.4 * delta
	# the bellows: slow while it walks, quick when it is out of wind
	var pull: float = 0.5 + 0.5 * sin(t * (7.5 if state == "recover" else (13.0 if state == "windup" else 2.6)))
	for k in _folds.size():
		_folds[k].position.z = -lerpf(0.035, 0.105, pull * up) * k
	want_hot = (0.40 + 0.45 * hurt + (0.6 if state == "windup" else 0.0) + 0.9 * opened + 0.14 * pull) * up
	_slot.set_shader_parameter("emission", Color(3.2, 1.3, 0.2) * up * (0.8 + 0.4 * minf(1.0, hot)))
	_light.light_energy = (0.5 + 2.4 * opened + 0.5 * hot) * up
	_sparks.emitting = state == "windup" or opened > 0.3
	_smoke.emitting = awake > 0.3
	if state == "recover" and fmod(t, 0.42) < delta:
		FoeKit.puff_in(_ground(), chest.global_transform * Vector3(-1.0, 0.7, 0.2), Color(0.85, 0.85, 0.88), 8, 2.6, 0.24)


## It folds down onto its knees, slowly, like a tool being put away.
func fall_apart(delta: float, s: float, past: Callable) -> bool:
	var fold: float = smoothstep(0.5, 2.0, s)
	var last: float = smoothstep(2.0, 2.9, s)
	want_hot = lerpf(1.3, 0.0, smoothstep(0.2, 2.8, s))
	_turning = lerpf(_turning, 0.0, 1.0 - exp(-1.3 * delta))
	for g: Array in _gears:
		(g[0] as Node3D).rotation.z += float(g[1]) * _turning * 2.4 * delta
	for k in _folds.size():
		_folds[k].position.z = -lerpf(0.09, 0.03, fold) * k
	_slot.set_shader_parameter("emission", Color(3.2, 1.3, 0.2) * (1.0 - smoothstep(2.2, 2.8, s)))
	_light.light_energy = 2.0 * (1.0 - smoothstep(0.8, 2.8, s))
	_sparks.emitting = s < 0.8
	_smoke.emitting = s < 3.5
	if past.call(0.05):
		shed(2, push)
		Sfx.play("block", 0.0, 0.32)
	if past.call(1.55) or past.call(2.0):
		tremble = 0.6
		Sfx.play("stone", 0.0, 1.2)
		Sfx.play("block", -4.0, 0.30)
		for k in 5:
			FoeKit.puff_in(get_parent(), global_position + Vector3(cos(k * 1.26), 0.1, sin(k * 1.26)), Color(0.5, 0.45, 0.42), 9, 2.6, 0.3)
	if past.call(2.85):
		Sfx.play("flame", -5.0, 2.0)
		FoeKit.puff_in(get_parent(), chest.global_transform * Vector3(-0.42, 2.0, -0.5), Color(0.8, 0.8, 0.84), 20, 1.6, 0.4)
	for i in legs.size():
		var l: Dictionary = legs[i]
		if l["at"] == Vector3.INF:
			l["at"] = global_transform * (l["rest"] as Vector3)
		l["k"] = 1.0
		l["at"] = (l["at"] as Vector3).lerp(global_transform * ((l["rest"] as Vector3) + Vector3(0, 0, -0.42)), (1.0 - exp(-5.0 * delta)) * fold)
		_plant(l)
	stand(delta, 5.0, stands - 0.48 * fold - _dip * 0.3, Vector3(0.10 * fold, 0, 0), Vector3(0.30 * fold + 0.12 * last, 0, 0), Vector3(0.55 * last, 0, 0), 0.3 * (1.0 - last), 1.0 - 0.75 * last, Vector3(1.20, 0.90, 0.6).lerp(Vector3(0.80, 0.50, 0.95), fold), Vector3(-1.20, 0.90, 0.6).lerp(Vector3(-0.80, 0.50, 0.95), fold))
	if s > 11.0:
		position.y -= delta * 1.9
		if past.call(11.02):
			Sfx.play("rustle", -4.0, 0.4)
		if fmod(s, 0.12) < delta:
			FoeKit.puff_in(get_parent(), Vector3(global_position.x, global_position.y + 1.9 * (s - 11.0) + 0.1, global_position.z), Color(0.35, 0.30, 0.28), 10, 2.0, 0.34)
	return s < 12.6
