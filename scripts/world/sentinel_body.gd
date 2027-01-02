class_name SentinelBody
extends BossBody
## THE PYRE SENTINEL, to look at. A kiln somebody taught to stand: plates of fired clay, carved with feathers and rimmed like
## roof tiles, hung about a fire that has never been let go out. Its shoulders are wings, folded. It wears a crown of clay
## flames with a real one in it, a face with a beard of the same, and the four signs - ash, egg, wing, flame - on its breast,
## its fists and its banner. There is a door in its chest. When it has spent itself on a blow the door falls open.
##
## Until it is woken it is a pillar. Every wound shows: plates come off it, and there is more fire behind each one.

const CLAY := Color(0.50, 0.27, 0.19)
const PALE := Color(0.92, 0.80, 0.62)
const DARK := Color(0.25, 0.15, 0.14)
const SOOT := Color(0.12, 0.11, 0.13)
const GLAZE := Color(0.05, 0.36, 0.38)      # the old blue-green, where it has not worn off
const GILT := Color(0.92, 0.66, 0.24)
const UPPER := 1.02
const FORE := 1.18

var hips: Node3D
var chest: Node3D
var head: Node3D
var jaw: Node3D
var doors: Array[Node3D] = []
var _arms_: Array = []              # [upper, lower] nodes, the +X one first
var _hand: Array[Vector3] = [Vector3(1.3, 1.0, 0.4), Vector3(-1.3, 1.0, 0.4)]
var _fire: Node3D
var _heart: Node3D
var _eyes: ShaderMaterial
var _light: OmniLight3D
var _embers: CPUParticles3D
var _smoke: CPUParticles3D
var _clay: ShaderMaterial
var _dark: ShaderMaterial
var _molten: ShaderMaterial
var _gilt: ShaderMaterial
var _up := 0.0                      # 0 a pillar, 1 awake
var _turn := 0.0                    # how far the pillar has turned its head
var _roar := -1.0
var _down := -1.0                   # seconds since its last wound
var _wounds := 99
var _dip := 0.0
var _last := ""
var _open := 0.0
var _crown := 0.0
var _thumped := false
var _seen := 0
var _push := Vector3.BACK
var _stood := 0.0


func _init() -> void:
	super()
	_clay = stone({"cracks": 0.62, "crack_scale": 2.2, "chips": 0.45, "grain": 0.34, "bands": 0.14, "grime_amount": 0.45, "moss_amount": 0.0}, 0.022)
	_dark = stone({"cracks": 0.72, "crack_scale": 2.8, "chips": 0.30, "grain": 0.42, "bands": 0.05, "grime_amount": 0.3}, 0.022)
	_molten = core({"scale": 3.2, "speed": 0.45})
	_gilt = Mats.toon(Color.WHITE, {"spec": 0.9, "rim": 0.6, "outline": 0.010, "emission": Color(0.10, 0.055, 0.01)})
	_eyes = Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(0, 0, 0), "outline": 0.0})
	hips = FoeKit.pivot(self, Vector3(0, 1.30, 0))
	chest = FoeKit.pivot(hips, Vector3(0, 0.22, 0))
	_make_hips()
	_make_chest()
	_make_head()
	for sx: float in [1.0, -1.0]:
		_make_arm(sx)
		_make_shoulder(sx)
		_make_leg(sx)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.50, 0.16)
	_light.omni_range = 7.0
	_light.light_energy = 0.0
	_light.position = Vector3(0, 0.55, 1.15)
	chest.add_child(_light)
	_embers = FoeKit.motes(Color(1.0, 0.55, 0.14), 40, 2.0, 0.075, 1.5)
	_embers.gravity = Vector3(0, 1.4, 0)
	_embers.emission_sphere_radius = 0.95
	_embers.position = Vector3(0, 0.6, 0)
	chest.add_child(_embers)
	_smoke = FoeKit.motes(Color(0.30, 0.27, 0.27), 22, 1.1, 0.46, 2.0)
	_smoke.gravity = Vector3(0, 0.9, 0)
	_smoke.emission_sphere_radius = 0.10
	_smoke.position = Vector3(0, 1.62, -0.66)
	chest.add_child(_smoke)


# ---------------------------------------------------------------- the making of it

static func _girth(v: float) -> Vector2:
	# the kiln: narrow at the waist, great in the chest, drawn in to the neck
	var w: float = lerpf(0.60, 0.98, smoothstep(0.0, 0.55, v)) - 0.40 * smoothstep(0.72, 1.0, v)
	return Vector2(w, w * 0.78)


## Feathers cut into clay: rows of scallops, each with its quill.
static func _feathered(u: float, v: float, rows: float = 4.0, across: float = 3.0) -> float:
	var row: float = floorf(v * rows)
	var x: float = fposmod(u * across + 0.5 * fposmod(row, 2.0), 1.0) - 0.5
	var y: float = fposmod(v * rows, 1.0)
	var curve: float = y - (0.16 + 0.62 * (1.0 - sqrt(maxf(0.0, 1.0 - 4.0 * x * x))))
	var line: float = exp(-pow(curve / 0.075, 2.0))
	var quill: float = exp(-pow(x / 0.045, 2.0)) * smoothstep(0.35, 0.6, y)
	return 0.034 * maxf(line, quill * 0.6)


## Turns round the axis of the kiln, cut in as the thrower's fingers left them, with a wave between.
static func _waved(u: float, v: float) -> float:
	var a: float = exp(-pow((v - 0.22) / 0.022, 2.0)) + exp(-pow((v - 0.80) / 0.022, 2.0))
	var b: float = exp(-pow((v - 0.51 - 0.13 * sin(u * TAU * 2.0)) / 0.030, 2.0))
	return 0.030 * maxf(a, b)


## A piece of the shell, and whatever is set in it, moved so that it turns about its own middle: [mesh, where that is].
func _shell(id: String, mid: Vector3, make: Callable) -> Mesh:
	return FoeKit.shape("sentinel_" + id, func() -> Array:
		var b: Array = make.call()
		for e: Array in b:
			e[1] = (e[1] as Transform3D).translated(-mid)
		return b, 0.16)


func _make_hips() -> void:
	FoeKit.part(hips, FoeKit.shape("sentinel_core_hips", func() -> Array: return [FoeKit.lump(Vector3(0, -0.04, 0), Vector3(0.52, 0.34, 0.42), Color.WHITE)], 0.0), _molten)
	FoeKit.part(hips, FoeKit.shape("sentinel_hips", func() -> Array:
		var b: Array = []
		var way := func(v: float) -> Vector2: return Vector2(0.80, 0.64).lerp(Vector2(0.60, 0.50), v)
		for i in 7:          # a kilt of tiles
			var a: float = TAU * i / 7.0 + PI / 7.0
			b.append(FoeKit.bit(BossBody.slab(a - 0.41, a + 0.41, -0.46, 0.10, way, 0.09, 40 + i, _feathered.bind(2.0, 2.0)), Vector3(0, 0.012 * (i % 2), 0), Vector3.ONE * (1.0 + 0.03 * (i % 2)), Vector3.ZERO, GLAZE.lerp(DARK, 0.2 * (i % 3)), GLAZE.lerp(PALE, 0.25 * (i % 2))))
		b.append(FoeKit.bit(MeshKit.ring(0.64, 0.53, Vector2(0.075, 0.095), 34, 8), Vector3(0, 0.12, 0), Vector3.ONE, Vector3.ZERO, DARK))
		return b, 0.16), _clay)
	FoeKit.part(hips, FoeKit.shape("sentinel_belt", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.ring(0.70, 0.585, Vector2(0.022, 0.030), 36, 6), Vector3(0, 0.17, 0), Vector3.ONE, Vector3.ZERO, GILT), FoeKit.bit(MeshKit.ring(0.70, 0.585, Vector2(0.022, 0.030), 36, 6), Vector3(0, 0.07, 0), Vector3.ONE, Vector3.ZERO, GILT)]
		for i in 14:
			var a: float = TAU * i / 14.0
			b.append(FoeKit.lump(Vector3(sin(a) * 0.72, 0.12, cos(a) * 0.605), Vector3(0.034, 0.034, 0.034), GILT))
		return b, 0.2), _gilt)
	# the banner: the four signs, one under another, on what is left of the red
	var red := WorldProps.cloth(Color(0.50, 0.07, 0.06))
	var from: Node3D = FoeKit.pivot(hips, Vector3(0, 0.06, 0.66))
	hang(from, 0.55)
	for i in 3:
		FoeKit.part(from, FoeKit.shape("sentinel_banner%d" % i, func() -> Array:
			var w: float = 0.30 - 0.02 * i
			var pts := PackedVector2Array([Vector2(w - 0.015, -0.34), Vector2(w, 0.0), Vector2(-w, 0.0), Vector2(-w + 0.015, -0.34)]) if i < 2 else PackedVector2Array([Vector2(0.10, -0.40), Vector2(0.18, -0.24), Vector2(w - 0.01, -0.44), Vector2(w, 0.0), Vector2(-w, 0.0), Vector2(-w + 0.03, -0.30), Vector2(-0.15, -0.50), Vector2(-0.05, -0.30)])
			return [FoeKit.bit(BossBody.cut(pts, 0.035, 0.05), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.50, 0.07, 0.06).darkened(0.12 * i), Color(0.62, 0.11, 0.08).darkened(0.12 * i))], 0.35), _cloth())
		FoeKit.part(from, FoeKit.shape("sentinel_banner_sign%d" % i, func() -> Array:
			var b: Array = BossBody.sign_(["ash", "egg", "wing"][i], Vector3(0, -0.17, 0.035), 0.24, GILT)
			for sx: float in [1.0, -1.0]:
				b.append(FoeKit.stick(Vector3(sx * (0.255 - 0.02 * i), -0.01, 0.022), Vector3(sx * (0.245 - 0.02 * i), -0.33 if i < 2 else -0.24, 0.022), 0.011, 0.011, GILT))
			return b, 0.25), _gilt)
		if i < 2:
			var next: Node3D = FoeKit.pivot(from, Vector3(0, -0.335, 0))
			hang(next, 0.35)
			from = next
	for sx: float in [1.0, -1.0]:       # and a chain at either hip
		var ch: Node3D = FoeKit.pivot(hips, Vector3(sx * 0.50, 0.04, 0.44))
		hang(ch, 0.8)
		FoeKit.part(ch, FoeKit.shape("sentinel_chain6", func() -> Array: return BossBody.chain(6, 0.055, Color(0.30, 0.27, 0.26)), 0.3), _gilt)


static var _red: ShaderMaterial

static func _cloth() -> ShaderMaterial:
	if _red == null:
		_red = Mats.toon(Color.WHITE, {"outline": 0.010, "rim": 0.25, "double_sided": true})
	return _red


func _make_chest() -> void:
	FoeKit.part(chest, FoeKit.shape("sentinel_core_chest", func() -> Array:
		var pts := PackedVector3Array()
		var r: Array = []
		for i in 11:
			var v: float = i / 10.0
			var w: Vector2 = _girth(v) - Vector2(0.13, 0.11)
			pts.append(Vector3(0, -0.14 + v * 1.36, 0))
			r.append(w)
		return [FoeKit.bit(MeshKit.tube(pts, r, 26), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color.WHITE)], 0.0), _molten)
	var piece := func(id: String, a0: float, a1: float, y0: float, y1: float, carve: Callable, c: Color, c2: Color, left: int, mat: ShaderMaterial, extra: Callable = Callable(), out: float = 0.0) -> void:
		var v: float = ((y0 + y1) * 0.5 + 0.14) / 1.36
		var a: float = (a0 + a1) * 0.5
		var w: Vector2 = _girth(v)
		var mid := Vector3(sin(a) * w.x, (y0 + y1) * 0.5, cos(a) * w.y)
		var m: Mesh = _shell(id, mid, func() -> Array:
			var way := func(k: float) -> Vector2: return _girth((lerpf(y0, y1, k) + 0.14) / 1.36) + Vector2(out, out)
			var b: Array = [FoeKit.bit(BossBody.slab(a0, a1, y0, y1, way, 0.12, hash(id) % 1000, carve), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c, c2)]
			if extra.is_valid():
				b.append_array(extra.call())
			return b)
		if left >= 0:
			plate(chest, m, mat, mid, left)
		else:
			FoeKit.part(chest, m, mat, mid)
	# the breast, in two halves with the door between them: feathers, laid from the middle outwards
	piece.call("breast_l", 0.42, 1.30, 0.16, 1.06, _feathered.bind(4.0, 3.0), CLAY, PALE, 11, _clay, Callable(), 0.04)
	piece.call("breast_r", -0.42, -1.30, 0.16, 1.06, _feathered.bind(4.0, 3.0), CLAY, PALE, 6, _clay, Callable(), 0.04)
	piece.call("flank_l", 1.38, 2.10, 0.06, 0.98, _waved, DARK.lerp(CLAY, 0.4), CLAY, 4, _clay)
	piece.call("flank_r", -1.38, -2.10, 0.06, 0.98, _waved, DARK.lerp(CLAY, 0.4), CLAY, 9, _clay)
	piece.call("back_l", 2.18, 3.08, 0.10, 1.08, _feathered.bind(5.0, 3.0), CLAY, PALE.lerp(CLAY, 0.4), -1, _clay, Callable(), 0.03)
	piece.call("back_r", -2.18, -3.08, 0.10, 1.08, _feathered.bind(5.0, 3.0), CLAY, PALE.lerp(CLAY, 0.4), 3, _clay, Callable(), 0.03)
	piece.call("belly_l", 0.05, 1.05, -0.12, 0.16, _waved, SOOT, DARK, -1, _dark, Callable(), 0.02)
	piece.call("belly_r", -0.05, -1.05, -0.12, 0.16, _waved, SOOT, DARK, 2, _dark, Callable(), 0.02)
	piece.call("belly_b", 1.15, TAU - 1.15, -0.12, 0.10, _waved, SOOT, DARK, -1, _dark)
	piece.call("collar", -0.62, 0.62, 0.99, 1.24, Callable(), SOOT, DARK, -1, _dark, Callable(), 0.10)
	piece.call("collar_b", 0.75, TAU - 0.75, 0.98, 1.22, Callable(), SOOT, DARK, -1, _dark, Callable(), 0.05)
	# the frame of the door, and two of the signs beside it; the other two are on its fists
	FoeKit.part(chest, FoeKit.shape("sentinel_frame", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.ring(0.375, 0.375, Vector2(0.050, 0.085), 34, 8), Vector3(0, 0.56, 0.745), Vector3.ONE, Vector3(PI * 0.5 - 0.06, 0, 0), GILT)]
		for i in 12:         # rays, like the sun on the gate
			var a: float = TAU * i / 12.0
			b.append(FoeKit.bit(BossBody.cut(BossBody.leaf(0.21 if i % 2 == 0 else 0.13, 0.11), 0.05), Vector3(sin(a) * 0.40, 0.56 + cos(a) * 0.40, 0.735 - 0.07 * absf(sin(a))), Vector3.ONE, Vector3(-0.06, sin(a) * 0.35, -a), GILT, GILT.lightened(0.2)))
		for sx: float in [1.0, -1.0]:
			for y: float in [0.34, 0.78]:
				b.append(FoeKit.lump(Vector3(sx * 0.40, y, 0.735), Vector3(0.05, 0.065, 0.05), GILT.darkened(0.2)))
		b.append_array(BossBody.sign_("ash", Vector3(0.63, 0.92, 0.625), 0.26, GILT, Vector3(-0.22, 0.72, 0)))
		b.append_array(BossBody.sign_("egg", Vector3(-0.63, 0.92, 0.625), 0.26, GILT, Vector3(-0.22, -0.72, 0)))
		return b, 0.2), _gilt)
	# what is behind the door
	_heart = FoeKit.pivot(chest, Vector3(0, 0.56, 0.58))
	FoeKit.part(_heart, WorldProps.mesh("sentinel_heart", func() -> Mesh: return MeshKit.blob(12, 0.16, 1.8)), core({"scale": 4.5, "speed": 1.1}), Vector3.ZERO, Vector3(0.33, 0.33, 0.13))
	var fm: ShaderMaterial = Mats.flame(Color(1.0, 0.36, 0.05), Color(1.0, 0.92, 0.5), 2.6, 0.0)
	fm.set_shader_parameter("fire", 1.6)
	for k in 5:
		var fl: MeshInstance3D = FoeKit.part(_heart, WorldProps.mesh("sentinel_lick", func() -> Mesh: return MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.03, 0.14, 0.03), Vector3(-0.03, 0.30, 0.04), Vector3(0.0, 0.46, 0.0), 8), MeshKit.taper(9, Vector2(0.05, 0.05), Vector2(0.075, 0.075), 0.3), 7)), fm, Vector3((k - 2) * 0.105, -0.16 - 0.03 * absf(k - 2.0), 0.08))
		fl.set_instance_shader_parameter("fire_phase", k * 1.9)
	for sx: float in [1.0, -1.0]:
		var d: Node3D = FoeKit.pivot(chest, Vector3(sx * 0.36, 0.56, 0.745))
		FoeKit.part(d, FoeKit.shape("sentinel_door%d" % int(sx), func() -> Array:
			var pts := PackedVector2Array()
			for i in 13:
				var a: float = -PI * 0.5 + PI * i / 12.0
				pts.append(Vector2(cos(a) * 0.345, sin(a) * 0.345))
			if sx < 0.0:
				var back := PackedVector2Array()
				for i in 13:
					back.append(Vector2(-pts[12 - i].x, pts[12 - i].y))
				pts = back
			var b: Array = [FoeKit.bit(BossBody.cut(pts, 0.10, 0.10), Vector3(-sx * 0.36, 0, 0), Vector3.ONE, Vector3.ZERO, SOOT.lightened(0.05), DARK)]
			for i in 3:      # half a rosette on each leaf
				b.append(FoeKit.bit(BossBody.cut(BossBody.leaf(0.24, 0.12), 0.05), Vector3(-sx * 0.34, 0, 0.05), Vector3.ONE, Vector3(0, 0, -sx * (0.45 + i * 0.75)), CLAY, PALE))
			return b, 0.2), _dark)
		doors.append(d)
	# the flue: a stack of pots up its back
	FoeKit.part(chest, FoeKit.shape("sentinel_flue", func() -> Array:
		var b: Array = []
		for i in 4:
			var r0: float = 0.25 - 0.018 * i
			b.append(FoeKit.bit(MeshKit.column([[0.0, r0 * 0.82, r0 * 0.82], [0.05, r0, r0], [0.24, r0 * 1.04, r0 * 1.04], [0.30, r0 * 0.86, r0 * 0.86], [0.33, r0 * 0.7, r0 * 0.7]], 14), Vector3(0.03 * (i % 2) - 0.015, 0.20 + i * 0.32, -0.74 + 0.02 * i), Vector3.ONE, Vector3(0.05 * (i % 2), i * 0.6, 0.04 - 0.08 * (i % 2)), DARK if i % 2 else CLAY, CLAY if i % 2 else PALE))
		b.append(FoeKit.bit(MeshKit.ring(0.20, 0.20, Vector2(0.045, 0.045), 18, 7), Vector3(0, 1.50, -0.68), Vector3.ONE, Vector3.ZERO, SOOT))
		return b, 0.2), _clay)


func _make_head() -> void:
	head = FoeKit.pivot(chest, Vector3(0, 1.20, 0.24))
	FoeKit.part(head, FoeKit.shape("sentinel_core_head", func() -> Array: return [FoeKit.lump(Vector3(0, 0.22, 0.02), Vector3(0.23, 0.32, 0.23), Color.WHITE)], 0.0), _molten)
	# a mask, cut by somebody who had seen a stern face once and never forgotten it
	FoeKit.part(head, FoeKit.shape("sentinel_mask", func() -> Array:
		var way := func(v: float) -> Vector2: return Vector2(0.285, 0.31) * (0.80 + 0.26 * sin(clampf(v, 0.0, 1.0) * 2.5 + 0.25))
		var b: Array = [FoeKit.bit(BossBody.slab(-1.35, 1.35, 0.13, 0.56, way, 0.07, 7, func(u: float, v: float) -> float:
			# the sockets, and three lines across the brow
			var s := 0.0
			for sx: float in [0.33, 0.67]:
				s = maxf(s, 0.085 * exp(-pow((u - sx) / 0.075, 2.0) - pow((v - 0.44) / 0.13, 2.0)))
			return maxf(s, 0.016 * exp(-pow((fposmod(v * 9.0, 1.0) - 0.5) / 0.16, 2.0)) * smoothstep(0.70, 0.76, v)), 0.03, 0.015, 40, 34), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, PALE.darkened(0.12), PALE)]
		b.append(FoeKit.bit(BossBody.cut(PackedVector2Array([Vector2(0.075, -0.17), Vector2(0.048, 0.02), Vector2(0.042, 0.15), Vector2(-0.042, 0.15), Vector2(-0.048, 0.02), Vector2(-0.075, -0.17), Vector2(0.0, -0.205)]), 0.10, 0.45, 0.055), Vector3(0, 0.33, 0.345), Vector3.ONE, Vector3(-0.16, 0, 0), PALE, PALE.lightened(0.05)))
		for sx: float in [1.0, -1.0]:
			# brows like eaves; cheeks; and ears that are the scrolls of a capital
			b.append(FoeKit.blade(Vector3(sx * 0.025, 0.415, 0.375), Vector3(sx * 0.30, 0.50, 0.185), 0.050, PALE, CLAY, Vector3(sx * 0.02, 0.055, 0.05), Vector3.UP, 0.055, 0.35))
			b.append(FoeKit.blade(Vector3(sx * 0.07, 0.235, 0.345), Vector3(sx * 0.275, 0.33, 0.17), 0.060, PALE, CLAY, Vector3(sx * 0.03, 0.0, 0.055), Vector3.UP, 0.040, 0.45))
			for k in 3:
				b.append(FoeKit.bit(MeshKit.ring(0.125 - 0.042 * k, 0.125 - 0.042 * k, Vector2(0.026, 0.050), 18, 6), Vector3(sx * (0.315 + 0.006 * k), 0.30, 0.0), Vector3.ONE, Vector3(0, 0, PI * 0.5), CLAY.lerp(DARK, 0.3 * k)))
		return b, 0.18), _clay)
	for sx: float in [1.0, -1.0]:
		FoeKit.part(head, WorldProps.ball(), Mats.toon(Color(0.03, 0.02, 0.02), {"outline": 0.0}), Vector3(sx * 0.118, 0.325, 0.262), Vector3(0.066, 0.040, 0.03), Vector3(0, sx * 0.35, sx * 0.22))
		FoeKit.part(head, WorldProps.ball(), _eyes, Vector3(sx * 0.115, 0.325, 0.284), Vector3(0.034, 0.024, 0.016), Vector3(0, sx * 0.35, sx * 0.22))
	jaw = FoeKit.pivot(head, Vector3(0, 0.16, 0.06))
	FoeKit.part(jaw, FoeKit.shape("sentinel_jaw", func() -> Array:
		var way := func(v: float) -> Vector2: return Vector2(0.245, 0.285) * (0.74 + 0.30 * v)
		var b: Array = [FoeKit.bit(BossBody.slab(-1.15, 1.15, -0.17, 0.02, way, 0.06, 9, Callable(), 0.03, 0.02), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, DARK, CLAY)]
		for i in 9:          # a beard of clay flames
			var k: float = (i - 4) / 4.0
			var a: float = k * 1.05
			var long: float = 0.42 - 0.20 * absf(k) + 0.05 * (i % 2)
			b.append(FoeKit.bit(BossBody.cut(BossBody.leaf(long, 0.135, 0.05 * (1.0 if i % 2 else -1.0)), 0.070, 0.35, 0.03), Vector3(sin(a) * 0.22, -0.07, cos(a) * 0.265), Vector3.ONE, Vector3(-0.12 + 0.05 * (i % 2), a * 0.9, PI + k * 0.30), CLAY if i % 2 else PALE, DARK))
		for i in 6:          # and teeth, which are only bricks
			var a: float = (i - 2.5) * 0.20
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.052, 0.060, 0.045), 0.012, 0.01, i), Vector3(sin(a) * 0.235, 0.025, cos(a) * 0.265), Vector3.ONE, Vector3(0, a, 0), PALE))
		return b, 0.2), _clay)
	# the helm, and the crown on it
	plate(head, _shell("helm_l", Vector3(0.20, 0.62, -0.02), func() -> Array:
		var way := func(v: float) -> Vector2: return Vector2(0.335, 0.35) * cos(clampf(v, 0.0, 1.0) * 1.05)
		return [FoeKit.bit(BossBody.slab(0.03, PI - 0.03, 0.46, 0.80, way, 0.07, 71, _feathered.bind(2.0, 5.0), 0.04, 0.025), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, GLAZE, GLAZE.darkened(0.3))]), _dark, Vector3(0.20, 0.62, -0.02), 3)
	FoeKit.part(head, FoeKit.shape("sentinel_helm_r", func() -> Array:
		var way := func(v: float) -> Vector2: return Vector2(0.335, 0.35) * cos(clampf(v, 0.0, 1.0) * 1.05)
		var b: Array = [FoeKit.bit(BossBody.slab(-0.03, -PI + 0.03, 0.46, 0.80, way, 0.07, 72, _feathered.bind(2.0, 5.0), 0.04, 0.025), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, GLAZE, GLAZE.darkened(0.3))]
		b.append(FoeKit.bit(BossBody.slab(PI - 0.75, PI + 0.75, -0.02, 0.48, func(v: float) -> Vector2: return Vector2(0.36 - 0.05 * v, 0.40 - 0.06 * v), 0.07, 73, _feathered.bind(3.0, 3.0)), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, DARK, SOOT))
		return b, 0.2), _dark)
	FoeKit.part(head, FoeKit.shape("sentinel_circlet", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.ring(0.345, 0.365, Vector2(0.030, 0.058), 32, 8), Vector3(0, 0.545, 0), Vector3.ONE, Vector3.ZERO, GILT)]
		b.append(FoeKit.bit(MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), Vector3(0, 0.56, 0.40), Vector3(0.13, 0.12, 0.09), Vector3.ZERO, Color(0.95, 0.30, 0.10)))
		return b, 0.2), _gilt)
	for i in 9:
		var a: float = TAU * i / 9.0
		var long: float = 0.66 if i == 0 else [0.42, 0.54][i % 2]
		var at := Vector3(sin(a) * 0.335, 0.56, cos(a) * 0.355)
		var m: Mesh = FoeKit.shape("sentinel_point%d" % (0 if i == 0 else 1 + i % 2), func() -> Array:
			return [FoeKit.bit(BossBody.cut(BossBody.leaf(long, 0.215, 0.05), 0.075, 0.30, 0.03), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, CLAY, PALE), FoeKit.bit(BossBody.cut(BossBody.leaf(long * 0.62, 0.095, 0.03), 0.10, 0.25), Vector3(0, 0.05, 0.012), Vector3.ONE, Vector3.ZERO, GILT.darkened(0.25), GILT)], 0.15)
		var rot := Vector3(0.24, a, 0.0)
		if i in [2, 5, 6]:
			plate(head, m, _clay, at, [7, 0, 0, 7, 5][i - 2], rot)
		else:
			FoeKit.part(head, m, _clay, at, Vector3.ONE, rot)
	_fire = FoeKit.pivot(head, Vector3(0, 0.62, 0))
	var fm: ShaderMaterial = Mats.flame(Color(1.0, 0.28, 0.03), Color(1.0, 0.88, 0.40), 2.4, 0.0)
	fm.set_shader_parameter("fire", 2.4)
	for k in 7:
		var a: float = TAU * k / 6.0
		var r: float = 0.0 if k == 6 else 0.16
		var fl: MeshInstance3D = FoeKit.part(_fire, WorldProps.mesh("sentinel_blaze%d" % (k % 3), func() -> Mesh:
			var w: float = [0.10, 0.13, 0.085][k % 3]
			var tall_: float = [0.72, 0.95, 0.60][k % 3]
			return MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.05, tall_ * 0.3, 0.02), Vector3(-0.06, tall_ * 0.65, -0.03), Vector3(0.04, tall_, 0), 10), MeshKit.taper(11, Vector2(w * 0.7, w * 0.7), Vector2(w, w), 0.28), 8)), fm, Vector3(cos(a) * r, 0, sin(a) * r), Vector3.ONE, Vector3(sin(a) * 0.18, a, -cos(a) * 0.18))
		fl.set_instance_shader_parameter("fire_phase", k * 1.7)


## A wing, folded over the joint: a dome, and three rows of clay feathers going up and away from it.
func _make_shoulder(sx: float) -> void:
	var sh: Node3D = FoeKit.pivot(chest, Vector3(sx * 0.98, 0.98, -0.02))
	sh.name = "shoulder%d" % int(sx)
	FoeKit.part(sh, FoeKit.shape("sentinel_cap%d" % int(sx), func() -> Array:
		var b: Array = [FoeKit.lump(Vector3(sx * 0.02, -0.02, 0), Vector3(0.40, 0.34, 0.42), DARK, SOOT, 0.05, 5)]
		for i in 3:
			b.append(FoeKit.bit(MeshKit.ring(0.40 - 0.05 * i, 0.42 - 0.05 * i, Vector2(0.030, 0.050), 26, 7), Vector3(sx * (0.02 + 0.04 * i), -0.10 + 0.13 * i, 0), Vector3.ONE, Vector3(0, 0, -sx * 0.30), CLAY if i % 2 else SOOT))
		return b, 0.2), _dark)
	# rows from the back of it forward: long pinions, then coverts, then a cuff of small ones
	for row in 3:
		var n: int = [5, 5, 4][row]
		for i in n:
			var k: float = float(i) / (n - 1)
			var a: float = lerpf(-1.15, 1.05, k)            # from behind it to in front
			var long: float = ([0.98, 0.66, 0.42][row] as float) * (1.0 - 0.34 * absf(k - 0.35))
			var at := Vector3(sx * (0.16 - 0.03 * row), 0.10 + 0.05 * (2 - row) - 0.10 * absf(a), sin(a) * (0.30 + 0.03 * row))
			var out: float = [0.62, 0.95, 1.30][row]          # how far over it lies
			var rot := Basis(Vector3.UP, -sx * a * 0.55) * Basis(Vector3.BACK, -sx * (out + 0.22 * k)) * Basis(Vector3.UP, sx * PI * 0.5) * Basis(Vector3.UP, a * 0.7)
			var id: String = "sentinel_feather%d_%d" % [row, i]
			var m: Mesh = FoeKit.shape(id, func() -> Array:
				var wide: float = [0.235, 0.215, 0.185][row]
				var b: Array = [FoeKit.bit(BossBody.cut(BossBody.leaf(long, wide, 0.03 * (i - 2), 0.45), 0.085, 0.24, 0.03), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, [GLAZE, CLAY, GLAZE.darkened(0.2)][row], ([GLAZE.lerp(PALE, 0.35), PALE, PALE] as Array)[row].lerp(CLAY, 0.15 * (i % 3)))]
				b.append(FoeKit.stick(Vector3(0, 0.04, 0.050), Vector3(0.03 * (i - 2) * 0.8, long * 0.86, 0.050), 0.020, 0.008, PALE.darkened(0.15), Vector3.ZERO, 5))
				return b, 0.22)
			var gone := -1
			if sx > 0.0:
				gone = {"0_1": 8, "0_3": 12, "1_2": 10, "2_1": 8}.get("%d_%d" % [row, i], -1)
			else:
				gone = {"0_0": 5, "0_2": 7, "1_1": 5, "1_3": 13, "2_2": 2}.get("%d_%d" % [row, i], -1)
			if gone > 0:
				plate(sh, m, _clay, at, gone, rot.get_euler())
			else:
				FoeKit.part(sh, m, _clay, at, Vector3.ONE, rot.get_euler())
	var ch: Node3D = FoeKit.pivot(sh, Vector3(sx * 0.12, -0.26, 0.34))
	hang(ch, 1.1)
	FoeKit.part(ch, FoeKit.shape("sentinel_chain5", func() -> Array:
		var b: Array = BossBody.chain(5, 0.06, Color(0.30, 0.27, 0.26))
		b.append(FoeKit.bit(BossBody.cut(BossBody.leaf(0.24, 0.15), 0.05), Vector3(0, -0.50, 0), Vector3.ONE, Vector3(0, 0, PI), GILT))
		return b, 0.3), _gilt)


func _make_arm(sx: float) -> void:
	var up: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	var low: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	up.top_level = true
	low.top_level = true
	_arms_.append([up, low])
	FoeKit.part(up, FoeKit.shape("sentinel_core_arm", func() -> Array: return [FoeKit.stick(Vector3.ZERO, Vector3(0, -UPPER, 0), 0.17, 0.15, Color.WHITE, Vector3.ZERO, 12), FoeKit.lump(Vector3(0, -UPPER, 0), Vector3(0.20, 0.19, 0.20), Color.WHITE)], 0.0), _molten)
	FoeKit.part(up, FoeKit.shape("sentinel_upper", func() -> Array:
		var b: Array = []
		for i in 4:          # drums, not quite in line
			b.append(FoeKit.bit(MeshKit.column([[-0.085, 0.19, 0.19], [-0.06, 0.235, 0.235], [0.06, 0.245, 0.245], [0.085, 0.20, 0.20]], 14), Vector3(0.012 * (i % 2), -0.26 - i * 0.185, 0.012 * ((i + 1) % 2)), Vector3.ONE * (1.03 - 0.05 * i), Vector3(0.05 * (i % 2), i * 0.8, 0.04), CLAY if i % 2 else DARK, PALE if i % 2 else CLAY))
		return b, 0.2), _clay)
	FoeKit.part(low, FoeKit.shape("sentinel_core_fore", func() -> Array: return [FoeKit.stick(Vector3(0, 0.02, 0), Vector3(0, -0.95, 0), 0.19, 0.27, Color.WHITE, Vector3.ZERO, 12)], 0.0), _molten)
	# the gauntlet: four staves of clay round the fire, bound with iron, and one of the signs on the back of it
	var way := func(v: float) -> Vector2: return Vector2.ONE * lerpf(0.37, 0.235, smoothstep(0.0, 1.0, v))
	for i in 4:
		var a: float = i * PI * 0.5
		var mid := Vector3(sin(a) * 0.31, -0.46, cos(a) * 0.31)
		var m: Mesh = _shell("stave%d" % i, mid, func() -> Array: return [FoeKit.bit(BossBody.slab(a - 0.72, a + 0.72, -0.84, -0.08, way, 0.09, 90 + i, _waved if i % 2 else _feathered.bind(4.0, 2.0)), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, CLAY, PALE.lerp(CLAY, 0.3 * (i % 2)))])
		var gone: int = ({1: 6, 2: 1} if sx > 0.0 else {3: 10, 0: 3}).get(i, -1)
		if gone > 0:
			plate(low, m, _clay, mid, gone)
		else:
			FoeKit.part(low, m, _clay, mid)
	FoeKit.part(low, FoeKit.shape("sentinel_bands%d" % int(sx), func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.ring(0.265, 0.265, Vector2(0.030, 0.045), 26, 7), Vector3(0, -0.11, 0), Vector3.ONE, Vector3.ZERO, GILT), FoeKit.bit(MeshKit.ring(0.395, 0.395, Vector2(0.034, 0.050), 28, 7), Vector3(0, -0.80, 0), Vector3.ONE, Vector3.ZERO, GILT)]
		for i in 8:
			var a: float = TAU * i / 8.0
			b.append(FoeKit.lump(Vector3(sin(a) * 0.425, -0.80, cos(a) * 0.425), Vector3.ONE * 0.034, GILT.lightened(0.1)))
		b.append_array(BossBody.sign_("wing" if sx > 0.0 else "flame", Vector3(0, -0.43, 0.385), 0.34, GILT, Vector3(-0.17, 0, PI)))
		return b, 0.2), _gilt)
	FoeKit.part(low, FoeKit.shape("sentinel_fist%d" % int(sx), func() -> Array:
		var y := -1.06
		var b: Array = [FoeKit.bit(MeshKit.round_box(Vector3(0.60, 0.44, 0.52), 0.15, 0.05, 17), Vector3(0, y, 0.0), Vector3.ONE, Vector3.ZERO, SOOT, DARK)]
		for f in 4:          # knuckles like the ends of beams, and the fingers folded in under
			var x: float = (f - 1.5) * 0.150
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.138, 0.20, 0.30), 0.045, 0.025, 20 + f), Vector3(x, y - 0.13, 0.17), Vector3.ONE, Vector3(0.25, 0, 0.03 * (f - 1.5)), DARK, CLAY))
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.130, 0.17, 0.24), 0.045, 0.025, 30 + f), Vector3(x, y - 0.25, 0.02), Vector3.ONE, Vector3(-0.15, 0, 0), SOOT, DARK))
			b.append(FoeKit.lump(Vector3(x, y - 0.03, 0.30), Vector3(0.056, 0.050, 0.050), CLAY, PALE, 0.12, 3 + f))
		b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.17, 0.30, 0.20), 0.06, 0.03, 40), Vector3(-sx * 0.33, y - 0.05, 0.13), Vector3.ONE, Vector3(0.5, 0, sx * 0.25), DARK, CLAY))
		return b, 0.25), _dark)


func _make_leg(sx: float) -> void:
	var th: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	var shin: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	var foot: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	FoeKit.part(th, FoeKit.shape("sentinel_core_thigh", func() -> Array: return [FoeKit.stick(Vector3.ZERO, Vector3(0, -0.60, 0), 0.23, 0.17, Color.WHITE, Vector3.ZERO, 12), FoeKit.lump(Vector3(0, -0.60, 0), Vector3(0.20, 0.17, 0.20), Color.WHITE)], 0.0), _molten)
	FoeKit.part(th, FoeKit.shape("sentinel_thigh", func() -> Array:
		var way := func(v: float) -> Vector2: return Vector2.ONE * lerpf(0.255, 0.36, v)
		var b: Array = []
		for i in 3:
			var a: float = TAU * i / 3.0
			b.append(FoeKit.bit(BossBody.slab(a - 0.92, a + 0.92, -0.52, 0.04, way, 0.08, 55 + i, _waved), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, DARK, CLAY))
		return b, 0.2), _clay)
	FoeKit.part(shin, FoeKit.shape("sentinel_shin", func() -> Array:
		var way := func(v: float) -> Vector2: return Vector2.ONE * (lerpf(0.36, 0.27, v) + 0.03 * sin(v * PI))
		var b: Array = [FoeKit.stick(Vector3.ZERO, Vector3(0, -0.60, 0), 0.17, 0.22, SOOT, Vector3.ZERO, 12)]
		for i in 3:
			var a: float = TAU * i / 3.0
			b.append(FoeKit.bit(BossBody.slab(a - 0.95, a + 0.95, -0.62, -0.06, way, 0.08, 60 + i, _feathered.bind(3.0, 2.0) if i == 0 else _waved), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, CLAY, PALE if i == 0 else CLAY))
		b.append(FoeKit.bit(BossBody.cut(BossBody.leaf(0.44, 0.34, 0.0, 0.4), 0.13, 0.35, 0.05), Vector3(0, -0.17, 0.27), Vector3.ONE, Vector3(-0.10, 0, 0), DARK, PALE))      # the knee
		return b, 0.2), _clay)
	FoeKit.part(shin, FoeKit.shape("sentinel_anklet", func() -> Array: return [FoeKit.bit(MeshKit.ring(0.375, 0.375, Vector2(0.030, 0.042), 26, 7), Vector3(0, -0.58, 0), Vector3.ONE, Vector3.ZERO, GILT)], 0.2), _gilt)
	FoeKit.part(foot, FoeKit.shape("sentinel_foot%d" % int(sx), func() -> Array:
		# three talons before and one behind: it is a bird, underneath, as everything here is
		var b: Array = [FoeKit.lump(Vector3(0, 0.19, 0.0), Vector3(0.34, 0.20, 0.36), SOOT, DARK, 0.10, 6)]
		for i in 4:
			var a: float = [0.0, 0.62, -0.62, PI][i]
			var out := Vector3(sin(a), 0, cos(a))
			var long: float = 0.58 if i < 3 else 0.42
			b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([out * 0.12 + Vector3(0, 0.20, 0), out * long * 0.62 + Vector3(0, 0.17, 0), out * long + Vector3(0, 0.10, 0)]), [0.15, 0.135, 0.085], 10), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, DARK, CLAY))
			b.append(FoeKit.lump(out * long * 0.62 + Vector3(0, 0.19, 0), Vector3(0.145, 0.125, 0.145), CLAY, DARK, 0.10, 9 + i))
			b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([out * (long - 0.02) + Vector3(0, 0.13, 0), out * (long + 0.13) + Vector3(0, 0.10, 0), out * (long + 0.22) + Vector3(0, 0.01, 0)]), [0.075, 0.055, 0.008], 8), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, GILT.darkened(0.45), GILT.darkened(0.2)))
		return b, 0.25), _dark)
	leg(th, shin, foot, hips, Vector3(sx * 0.36, -0.10, 0), Vector3(sx * 0.58, 0, 0.06 if sx > 0.0 else -0.10), 0.60, 0.60)


# ---------------------------------------------------------------- how it stands

func roar() -> void:
	_roar = 0.0
	Sfx.play("stone", 0.0, 0.55)
	Sfx.play("flare", -3.0, 0.4)


## Its last wound. It is nobody's any more: it does this by itself.
func perish(push: Vector3) -> void:
	_down = 0.0
	dying = true
	_push = push
	host = null
	add_to_group("falling")


func look(delta: float) -> void:
	if _down >= 0.0:
		_go_down(delta)
		return
	var w := host as SanctumSentinel
	if w == null or not is_instance_valid(w):
		return
	var state: String = w._state
	var left: float = w._timer
	# it is a pillar while she reads what is written about it; then it is not
	if GameState.message_text != "" and _up < 0.02:
		_turn = minf(1.0, _turn + delta * 0.55)
	else:
		_up = minf(1.0, _up + delta / 1.15)
		_turn = 1.0
	if _up > 0.05 and not _thumped:
		_thumped = true
		Sfx.play("stone", -2.0, 1.1)
		Sfx.play("flare", -6.0, 0.7)
		for i in 8:
			FoeKit.puff_in(w.get_parent(), global_position + Vector3(cos(i * 0.785), 0.3 + 0.35 * i, sin(i * 0.785)), Color(0.62, 0.54, 0.48), 9, 2.2, 0.34)
	# wounds
	if _wounds == 99:
		_wounds = w.hp
	if w.hp < _wounds:
		flash = 1.0
		_dip = maxf(_dip, 0.35)
		if w.enraged() and _wounds * 2 > SanctumSentinel.HP:
			roar()
		_wounds = w.hp
		var by: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		shed(w.hp, (global_position - by.global_position) if by != null else -global_basis.z)
	var hurt: float = 1.0 - float(w.hp) / SanctumSentinel.HP
	var awake: float = smoothstep(0.0, 1.0, _up)
	var breath: float = sin(t * (1.7 + hurt * 1.6))
	_dip = maxf(0.0, _dip - delta * 1.7)
	if step(delta) > 0.0 and awake > 0.5:
		_dip = maxf(_dip, 0.16)
		Sfx.play("stone", -15.0, 2.3)
		FoeKit.puff_in(w.get_parent(), global_position + global_basis.z * 0.2 + Vector3(0, 0.08, 0), Color(0.6, 0.55, 0.5), 6, 1.6, 0.22)
	# ---- standing, and coming on
	var sway: float = sin(t * 2.6) * minf(1.0, absf(drift.z) * 0.6)
	var low: float = 1.30 + 0.02 * breath
	var lean := Vector3(0.06 + 0.05 * minf(1.0, absf(drift.z)), 0.10 * sway, 0.05 * sway)
	var tip := Vector3(0.05, -0.16 * sway, -0.04 * sway)
	var nod := Vector3(-0.04, 0, 0)
	var bite := 0.06 + 0.03 * breath
	var door := 0.0
	var rate := 9.0
	var ha := Vector3(1.42, 0.98 + 0.06 * sway, 0.42 + 0.30 * sway)
	var hb := Vector3(-1.42, 0.98 - 0.06 * sway, 0.42 - 0.30 * sway)
	want_hot = 0.42 + 0.55 * hurt + 0.05 * breath
	var blaze: float = 0.75 + 0.45 * hurt
	match state:
		"windup":
			var k: float = clampf(1.0 - left / 0.9, 0.0, 1.0)
			var s: float = smoothstep(0.0, 0.55, k)
			low += 0.14 * s
			lean = Vector3(-0.22 * s, 0, 0)
			tip = Vector3(-0.26 * s, 0, sin(t * 60.0) * 0.010 * k)
			nod = Vector3(0.34 * s, 0, 0)
			bite = 0.42 * s
			ha = Vector3(1.42, 0.98, 0.42).lerp(Vector3(0.42, 4.30, -0.30), s) + Vector3(0.9 * sin(s * PI), 0, 0.25 * sin(s * PI))
			hb = Vector3(-ha.x, ha.y, ha.z)
			door = 0.22 * smoothstep(0.35, 0.9, k)          # it is drawing on the fire: there is light round the edges
			want_hot += 0.75 * k
			blaze += 0.9 * k
			rate = 15.0
		"slam":
			low = 0.94
			lean = Vector3(0.42, 0, 0)
			tip = Vector3(0.52, 0, 0)
			nod = Vector3(-0.60, 0, 0)
			bite = 0.55
			ha = Vector3(0.46, 0.46, 1.72)
			hb = Vector3(-0.46, 0.46, 1.72)
			want_hot += 0.9
			blaze += 0.5
			rate = 38.0
		"recover":
			# spent, with its knuckles on the floor and its door hanging open; and up again off them at the end
			var up: float = smoothstep(0.42, 0.0, left)
			var heave: float = sin(t * 6.2)
			low = lerpf(0.80 + 0.03 * heave, 1.25, up)
			lean = Vector3(lerpf(0.16, 0.08, up), 0, 0)
			tip = Vector3(lerpf(0.10 + 0.05 * heave, 0.05, up), 0, 0)
			nod = Vector3(lerpf(0.30 + 0.07 * heave, 0.0, up), 0.10 * sin(t * 2.1), 0)
			bite = 0.36 + 0.12 * heave
			ha = Vector3(1.22, 0.42, 1.02).lerp(Vector3(1.40, 1.0, 0.5), up)
			hb = Vector3(-1.22, 0.42, 1.02).lerp(Vector3(-1.40, 1.0, 0.5), up)
			# cracked by its own pyre, the door hangs open on the heart; otherwise the clay holds
			var cracked: bool = w.heart_open()
			door = (1.0 - up) if cracked else 0.1
			want_hot += (1.0 if cracked else 0.2) * (1.0 - up)
			blaze *= 1.7 if cracked else 0.6
			rate = 20.0 if left > 1.7 else 9.0
	# ---- half its wounds gone, and it lets go of what it was keeping back
	if _roar >= 0.0:
		_roar += delta
		var r: float = smoothstep(0.0, 0.15, _roar) * smoothstep(1.4, 1.0, _roar)
		tip.x -= 0.34 * r
		nod.x = lerpf(nod.x, -0.55, r)
		bite = lerpf(bite, 0.75 + 0.06 * sin(t * 50.0), r)
		tip.z += sin(t * 55.0) * 0.02 * r
		want_hot += 1.0 * r
		blaze += 1.3 * r
		if fmod(_roar, 0.09) < delta and r > 0.4:
			FoeKit.puff_in(w.get_parent(), head.global_transform * Vector3(0, 0.5, 0.4), Color(1.0, 0.6, 0.2), 9, 5.0, 0.18)
		if _roar > 1.4:
			_roar = -1.0
	# ---- the pillar: straight up and down, its arms laid along it, and only the head comes round
	if awake < 1.0:
		low = lerpf(1.36, low, awake)
		lean *= awake
		tip *= awake
		ha = Vector3(0.52, 1.72, 0.80).lerp(ha, smoothstep(0.1, 0.9, _up))
		hb = Vector3(-0.52, 1.46, 0.84).lerp(hb, smoothstep(0.0, 0.8, _up))
		nod = Vector3(0.30 * (1.0 - _turn), (1.0 - smoothstep(0.35, 1.0, _turn)) * -0.9, 0).lerp(nod, awake)
		bite *= awake
		want_hot *= 0.10 + 0.90 * awake
		blaze *= smoothstep(0.25, 1.0, _up)
		rate = maxf(rate, 7.0)
	else:
		# it never takes its eyes off her
		var her: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		if her != null and state != "recover":
			var to: Vector3 = chest.global_transform.affine_inverse() * (her.global_position + Vector3(0, 1.1, 0)) - head.position
			nod.y += clampf(atan2(to.x, to.z), -0.7, 0.7)
			nod.x += clampf(-atan2(to.y, Vector2(to.x, to.z).length()) - chest.rotation.x * 0.0, -0.25, 0.45) * (0.7 if state == "chase" else 0.0)
	_stand(delta, rate, low - _dip * 0.35, lean, tip, nod, bite, door, ha, hb, blaze)
	_eyes.set_shader_parameter("emission", Color(3.4, 1.5, 0.25) * (smoothstep(0.5, 0.9, _turn) * (0.8 + 0.25 * hot) * (0.0 if fmod(t, 4.3) < 0.09 else 1.0)))
	_embers.emitting = awake > 0.6
	_embers.speed_scale = 0.7 + hurt * 0.6 + (0.5 if state != "chase" else 0.0)
	_smoke.emitting = awake > 0.3


func _stand(delta: float, rate: float, low: float, lean: Vector3, tip: Vector3, nod: Vector3, bite: float, door: float, ha: Vector3, hb: Vector3, blaze: float) -> void:
	hips.position.y = lerpf(hips.position.y, low, 1.0 - exp(-rate * delta))
	FoeElite.bend(hips, lean, rate, delta)
	FoeElite.bend(chest, tip, rate, delta)
	FoeElite.bend(head, nod, rate * 0.9, delta)
	FoeElite.bend(jaw, Vector3(bite * 0.7, 0, 0), 18.0, delta)
	_open = lerpf(_open, door, 1.0 - exp(-(16.0 if door > _open else 9.0) * delta))
	var hung_: float = _open + 0.05 * sin(t * 9.0) * _open
	doors[0].rotation.y = 2.05 * hung_
	doors[1].rotation.y = -2.05 * hung_
	_heart.scale = Vector3.ONE * (0.72 + 0.30 * _open + 0.05 * sin(t * 7.0))
	_crown = lerpf(_crown, blaze, 1.0 - exp(-6.0 * delta))
	_fire.visible = _crown > 0.03
	_fire.scale = Vector3(0.8 + 0.2 * _crown, maxf(0.02, _crown), 0.8 + 0.2 * _crown)
	_light.light_energy = (0.5 + 2.6 * _open + 0.8 * hot) * minf(1.0, hot * 2.0) * (0.92 + 0.08 * sin(t * 23.0))
	_hand[0] = ease_to(_hand[0], ha, rate, delta)
	_hand[1] = ease_to(_hand[1], hb, rate, delta)
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var from: Vector3 = chest.global_transform * Vector3(sx * 0.98, 0.94, -0.02)
		# (the hand is a fist's length further on than the wrist)
		var to: Vector3 = global_transform * _hand[i]
		reach(_arms_[i][0], _arms_[i][1], from, to, global_basis * Vector3(sx * 0.9, -0.15, -0.8 + 1.2 * smoothstep(2.2, 3.6, _hand[i].y)), UPPER, FORE)


## It kneels, as if it has finally recognised someone; and goes out like a lamp.
func _go_down(delta: float) -> void:
	var was: float = _down
	_down += delta
	var s: float = _down
	var past := func(at_: float) -> bool: return was < at_ and s >= at_
	var stagger: float = sin(clampf(s / 0.7, 0.0, 1.0) * PI)
	var knee: float = smoothstep(0.75, 1.25, s)
	var both: float = smoothstep(1.55, 2.05, s)
	var bow: float = smoothstep(2.3, 3.3, s)
	want_hot = 1.5 if s < 0.7 else lerpf(1.2, 0.0, smoothstep(0.9, 3.9, s))
	if was <= 0.0:
		flash = 1.5
		Sfx.play("stone", 0.0, 0.7)
	if past.call(0.55):
		shed(4, _push)
	if past.call(1.22) or past.call(2.02):
		Sfx.play("stone", 2.0, 1.25 if s < 1.6 else 1.0)
		Sfx.play("hit", 0.0, 0.32)
		_dip = 0.3
		for i in 6:
			FoeKit.puff_in(get_parent(), global_position + global_basis * Vector3(cos(i * 1.05) * 0.9, 0.1, sin(i * 1.05) * 0.9), Color(0.62, 0.56, 0.5), 10, 3.0, 0.32)
	if past.call(2.05):
		shed(1, _push)
	if past.call(3.55):
		Sfx.play("flame", -3.0, 1.9)
		Sfx.play("bell", -14.0, 0.5)
		FoeKit.puff_in(get_parent(), head.global_transform * Vector3(0, 0.9, 0), Color(0.42, 0.40, 0.42), 22, 1.3, 0.42)
	_dip = maxf(0.0, _dip - delta * 1.6)
	# the one leg goes, and then the other: the feet stay behind it and the knees come down
	for i in legs.size():
		var l: Dictionary = legs[i]
		if l["at"] == Vector3.INF:
			l["at"] = global_transform * (l["rest"] as Vector3)
		var k: float = knee if i == 0 else both
		var back: Vector3 = global_transform * ((l["rest"] as Vector3) + Vector3(0, 0, -0.52))
		l["k"] = 1.0
		l["at"] = (l["at"] as Vector3).lerp(back, (1.0 - exp(-7.0 * delta)) * k)
		_plant(l)
	var low: float = 1.30 - 0.30 * knee - 0.22 * both - 0.04 * bow
	var lean := Vector3(-0.16 * stagger + 0.06 * knee + 0.10 * bow, 0, 0.16 * knee * (1.0 - both))
	var tip := Vector3(-0.22 * stagger + 0.10 * both + 0.24 * bow, 0, -0.10 * knee * (1.0 - both))
	var nod := Vector3(-0.30 * stagger + 0.10 * both + 0.62 * bow, 0, 0)
	var ha: Vector3 = Vector3(1.5, 1.3 + 0.8 * stagger, 0.2).lerp(Vector3(1.02, 0.42, 0.62), both)
	# one hand on the floor, and the other laid over the door in its chest
	var hb: Vector3 = Vector3(-1.5, 1.4 + 0.6 * stagger, 0.2).lerp(Vector3(-0.26, 1.34 - 0.10 * bow, 0.98), both)
	_stand(delta, 11.0 if s < 0.8 else 7.0, low - _dip * 0.3, lean, tip, nod, 0.5 * stagger + 0.10 * (1.0 - bow), clampf(1.0 - bow, 0.0, 1.0) * 0.8, ha, hb, 1.5 * (1.0 - smoothstep(2.4, 3.5, s)))
	_eyes.set_shader_parameter("emission", Color(3.4, 1.5, 0.25) * (1.0 - smoothstep(3.0, 3.6, s)))
	_embers.emitting = s < 3.4
	_embers.speed_scale = 1.4
	_smoke.emitting = s < 6.0
	# it stays there a good while, one more statue in the hall. Then it is sand
	if s > 14.0:
		var f: float = smoothstep(14.0, 15.6, s)
		if was <= 14.0:
			_stood = position.y
		position.y = _stood - 2.9 * f
		if fmod(s, 0.12) < delta:
			FoeKit.puff_in(get_parent(), global_position + Vector3(0, 2.9 * f + 0.15, 0) + Vector3(_rng.randf_range(-0.9, 0.9), 0, _rng.randf_range(-0.9, 0.9)), Color(0.60, 0.54, 0.48), 12, 1.8, 0.34)
		if past.call(14.02):
			Sfx.play("rustle", -4.0, 0.4)
		if f >= 1.0:
			queue_free()
