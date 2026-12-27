class_name StillwaterBody
extends KeeperBody
## THE STILLWATER WARDEN, to look at. It was a garden lantern once, the kind that stands in a pool: drums of stone one on
## another, a lamp-house for a head and a wide roof over it with its corners turned up. It has been standing in the water so
## long that the water has moved in. Moss and fern on the roof, reeds in the cracks, weed for a beard, a bronze bell at its
## belt; and out of every joint of it the mere runs, and runs, and is never less.
##
## Its breast is a pair of shutters. Behind them is the light it keeps, which is cold. What will take fire is only that.

const STONE := Color(0.40, 0.48, 0.50)
const PALE := Color(0.66, 0.74, 0.72)
const DEEP := Color(0.19, 0.25, 0.29)
const SILT := Color(0.12, 0.15, 0.17)
const VERD := Color(0.24, 0.55, 0.47)
const BRONZE := Color(0.52, 0.40, 0.20)
const WEED := Color(0.20, 0.34, 0.16)
const REED := Color(0.52, 0.56, 0.26)

var _rock: ShaderMaterial
var _deep: ShaderMaterial
var _lit: ShaderMaterial
var _lamp: ShaderMaterial
var _verd: ShaderMaterial
var _green: ShaderMaterial
var _water: ShaderMaterial
var _shutters: Array[Node3D] = []
var _heart: Node3D
var _flames: Node3D
var _falls: Array = []                # [mesh, how much of it runs]
var _light: OmniLight3D
var _drops: CPUParticles3D
var _steam: CPUParticles3D
var _run := 1.0


func _init() -> void:
	super()
	most = 12
	shoulder = Vector3(1.02, 0.86, 0.0)
	wake_time = 1.4
	_rock = stone({"cracks": 0.40, "crack_scale": 1.9, "chips": 0.40, "grain": 0.40, "bands": 0.05, "wet": 0.55, "moss_amount": 0.85, "moss": Color(0.20, 0.36, 0.14), "grime": Color(0.05, 0.09, 0.09), "grime_amount": 0.55, "heat_color": Color(0.25, 0.85, 1.0), "rim_color": Color(0.6, 0.95, 1.0), "outline_color": Color(0.03, 0.06, 0.08)}, 0.022)
	_deep = stone({"cracks": 0.50, "crack_scale": 2.6, "chips": 0.25, "grain": 0.42, "bands": 0.12, "wet": 0.7, "moss_amount": 0.30, "moss": Color(0.18, 0.32, 0.14), "grime": Color(0.04, 0.07, 0.07), "heat_color": Color(0.25, 0.85, 1.0), "rim_color": Color(0.6, 0.95, 1.0), "outline_color": Color(0.03, 0.06, 0.08)}, 0.022)
	_lit = core({"crust": Color(0.03, 0.09, 0.12), "hot": Color(0.10, 0.62, 0.80), "white": Color(0.75, 1.0, 1.0), "scale": 2.6, "speed": -0.5})
	_lamp = Mats.toon(Color(0.7, 0.95, 1.0), {"emission": Color(0, 0, 0), "outline": 0.0})
	_verd = Mats.toon(Color.WHITE, {"spec": 0.5, "rim": 0.5, "outline": 0.012, "outline_color": Color(0.03, 0.06, 0.08)})
	_green = Mats.toon(Color.WHITE, {"outline": 0.008, "rim": 0.3, "double_sided": true, "outline_color": Color(0.03, 0.07, 0.05)})
	_water = _running()
	_parts()
	_make_hips()
	_make_chest()
	_make_head()
	for sx: float in [1.0, -1.0]:
		_make_arm(sx)
		_make_leg(sx)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.45, 0.88, 1.0)
	_light.omni_range = 7.5
	_light.position = Vector3(0, 0.5, 1.2)
	chest.add_child(_light)
	_drops = FoeKit.motes(Color(0.70, 0.92, 1.0), 60, 0.7, 0.07, 0.8)
	_drops.gravity = Vector3(0, -9.0, 0)
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_drops.emission_ring_axis = Vector3.UP
	_drops.emission_ring_radius = 1.15
	_drops.emission_ring_inner_radius = 0.95
	_drops.emission_ring_height = 0.05
	_drops.position = Vector3(0, 0.80, 0)
	head.add_child(_drops)
	_steam = FoeKit.motes(Color(0.85, 0.92, 0.95), 30, 1.8, 0.42, 1.3)
	_steam.gravity = Vector3(0, 1.6, 0)
	_steam.position = Vector3(0, 0.6, 0.6)
	chest.add_child(_steam)


static func _running() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Water coming down over something: ropes of it, breaking up as it goes. UV.y is 0 at the top.
uniform float run = 1.0;
uniform vec3 tint : source_color = vec3(0.62, 0.90, 1.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { VERTEX.x += sin(TIME * 5.0 + UV.y * 9.0) * 0.012 * UV.y; }
void fragment() {
	float ropes = n(vec2(UV.x * 9.0, UV.y * 1.6 - TIME * 2.6)) * 0.65 + n(vec2(UV.x * 23.0, UV.y * 4.0 - TIME * 4.1)) * 0.35;
	float a = smoothstep(0.42 + 0.25 * UV.y, 0.62 + 0.2 * UV.y, ropes + 0.35 * (run - 0.5));
	a *= smoothstep(1.0, 0.75, UV.y) * smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x) * clamp(run * 1.5, 0.0, 1.0);
	ALBEDO = mix(tint * 0.75, vec3(1.0), smoothstep(0.66, 0.84, ropes));
	ALPHA = a * 0.72;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


## A sheet of water `wide` across that falls `long`.
func _fall(parent: Node3D, at: Vector3, wide: float, long: float, yaw: float = 0.0, out: float = 0.06) -> void:
	var m: Mesh = WorldProps.mesh("still_fall_%d_%d" % [int(wide * 100), int(long * 100)], func() -> Mesh:
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var ix := PackedInt32Array()
		for i in 9:
			for k in 5:
				var a: float = k / 4.0
				var b: float = i / 8.0
				v.append(Vector3((a - 0.5) * wide * (1.0 - 0.25 * b), -b * long, out * sin(minf(b * 3.0, 1.0) * PI * 0.5) + 0.03 * sin(a * PI)))
				uv.append(Vector2(a, b))
		for i in 8:
			for k in 4:
				var q: int = i * 5 + k
				ix.append_array(PackedInt32Array([q, q + 1, q + 6, q, q + 6, q + 5]))
		return MeshKit.build(v, uv, ix))
	var mi: MeshInstance3D = FoeKit.part(parent, m, _water, at, Vector3.ONE, Vector3(0, yaw, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_falls.append(mi)


# ---------------------------------------------------------------- the making of it

static func _girth(v: float) -> Vector2:
	# two drums and a waist between: a lantern's shaft, a lantern's lamp
	var w: float = 0.70 + 0.30 * smoothstep(0.10, 0.34, v) - 0.26 * smoothstep(0.80, 1.0, v)
	return Vector2(w, w * 0.84)


static func _waves(u: float, v: float, rows: float = 3.0, across: float = 3.0) -> float:
	# the mere, as masons draw it: hoops inside hoops, each row standing on the shoulders of the last
	var row: float = floorf(v * rows)
	var x: float = fposmod(u * across + 0.5 * fposmod(row, 2.0), 1.0) - 0.5
	var y: float = fposmod(v * rows, 1.0)
	var r: float = sqrt(x * x + y * y * 0.42)
	var cut_ := 0.0
	for ring_: float in [0.20, 0.33, 0.46]:
		cut_ = maxf(cut_, exp(-pow((r - ring_) / 0.032, 2.0)))
	return 0.032 * cut_


static func _drum(_u: float, v: float) -> float:
	return 0.030 * maxf(exp(-pow((v - 0.18) / 0.03, 2.0)), exp(-pow((v - 0.82) / 0.03, 2.0)))


func _shell(id: String, mid: Vector3, make: Callable) -> Mesh:
	return FoeKit.shape("still_" + id, func() -> Array:
		var b: Array = make.call()
		for e: Array in b:
			e[1] = (e[1] as Transform3D).translated(-mid)
		return b, 0.2)


## A tuft of something green.
static func _tuft(at: Vector3, tall: float, n: int, seed_: int, c: Color, c2: Color, droop: float = 0.0) -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var b: Array = []
	for i in n:
		var a: float = g.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a)) * g.randf_range(0.15, 0.45) * tall
		b.append(FoeKit.blade(at + out * 0.15, at + out + Vector3(0, tall * g.randf_range(0.6, 1.1) * (1.0 - droop * 2.0), 0), 0.035, c, c2, Vector3(0, tall * 0.25, 0), Vector3(-sin(a), 0, cos(a)), 0.008, 0.4))
	return b


func _make_hips() -> void:
	FoeKit.part(hips, FoeKit.shape("still_core_hips", func() -> Array: return [FoeKit.lump(Vector3(0, -0.05, 0), Vector3(0.50, 0.34, 0.44), Color.WHITE)], 0.0), _lit)
	# the foot of the lantern: a bell of stone lotus leaves
	FoeKit.part(hips, FoeKit.shape("still_lotus", func() -> Array:
		var b: Array = []
		for row in 2:
			var n: int = 9
			for i in n:
				var a: float = TAU * (i + 0.5 * row) / n
				var out := Vector3(sin(a), 0, cos(a))
				b.append(FoeKit.bit(BossBody.cut(BossBody.leaf(0.62 - 0.10 * row, 0.50, 0.0, 0.45), 0.10, 0.22, 0.05), out * (0.52 + 0.05 * row) * Vector3(1, 0, 0.88) + Vector3(0, 0.10 - 0.02 * row, 0), Vector3.ONE, (Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI - 0.34 - 0.16 * row)).get_euler(), PALE if row else STONE, STONE if row else DEEP))
		b.append(FoeKit.bit(MeshKit.ring(0.66, 0.57, Vector2(0.085, 0.10), 32, 8), Vector3(0, 0.12, 0), Vector3.ONE, Vector3.ZERO, DEEP))
		return b, 0.25), _rock)
	# a bronze belt with a frog for a clasp, and a bell
	FoeKit.part(hips, FoeKit.shape("still_belt", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.ring(0.735, 0.645, Vector2(0.026, 0.060), 36, 7), Vector3(0, 0.12, 0), Vector3.ONE, Vector3.ZERO, VERD)]
		for i in 16:
			var a: float = TAU * i / 16.0
			b.append(FoeKit.lump(Vector3(sin(a) * 0.755, 0.12, cos(a) * 0.665), Vector3.ONE * 0.030, BRONZE))
		b.append(FoeKit.lump(Vector3(0, 0.13, 0.70), Vector3(0.17, 0.10, 0.10), VERD, BRONZE, 0.05, 4))
		for sx: float in [1.0, -1.0]:
			b.append(FoeKit.lump(Vector3(sx * 0.085, 0.215, 0.73), Vector3(0.050, 0.055, 0.050), VERD))
			b.append(FoeKit.lump(Vector3(sx * 0.090, 0.225, 0.775), Vector3(0.026, 0.030, 0.018), Color(0.9, 0.75, 0.3)))
			b.append(FoeKit.stick(Vector3(sx * 0.14, 0.09, 0.70), Vector3(sx * 0.26, 0.02, 0.72), 0.045, 0.030, VERD, Vector3(0, 0.05, 0.03), 7))
			b.append(FoeKit.lump(Vector3(sx * 0.28, 0.01, 0.73), Vector3(0.060, 0.018, 0.045), VERD))
		b.append(FoeKit.stick(Vector3(-0.10, 0.115, 0.795), Vector3(0.10, 0.115, 0.795), 0.010, 0.010, SILT, Vector3(0, -0.03, 0.01), 5))
		return b, 0.45), _verd)
	var bell: Node3D = FoeKit.pivot(hips, Vector3(-0.50, 0.04, 0.50))
	hang(bell, 1.3)
	FoeKit.part(bell, FoeKit.shape("still_bell", func() -> Array:
		var b: Array = BossBody.chain(3, 0.045, BRONZE)
		b.append(FoeKit.bit(MeshKit.column([[-0.30, 0.17, 0.17], [-0.27, 0.165, 0.165], [-0.14, 0.12, 0.12], [-0.03, 0.105, 0.105], [0.02, 0.05, 0.05]], 18), Vector3(0, -0.22, 0), Vector3.ONE, Vector3.ZERO, VERD, BRONZE))
		b.append(FoeKit.bit(MeshKit.ring(0.145, 0.145, Vector2(0.012, 0.014), 20, 5), Vector3(0, -0.42, 0), Vector3.ONE, Vector3.ZERO, BRONZE))
		b.append(FoeKit.lump(Vector3(0, -0.53, 0), Vector3.ONE * 0.04, SILT))
		return b, 0.4), _verd)
	for i in 5:          # weed off the belt
		var a: float = [0.6, 1.9, 2.8, 3.7, 4.6][i]
		var w: Node3D = FoeKit.pivot(hips, Vector3(sin(a) * 0.72, 0.06, cos(a) * 0.62))
		hang(w, 1.0)
		_weed(w, i % 3, 0.75, a)


func _weed(on: Node3D, kind: int, long: float, yaw: float) -> void:
	FoeKit.part(on, FoeKit.shape("still_weed%d" % kind, func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 60 + kind
		var b: Array = []
		for i in 6:
			var x: float = (i - 2.5) * 0.052
			b.append(FoeKit.blade(Vector3(x, 0, 0), Vector3(x + g.randf_range(-0.07, 0.07), -g.randf_range(0.55, 1.0), g.randf_range(-0.02, 0.06)), 0.045, WEED, WEED.lerp(REED, g.randf() * 0.5), Vector3(g.randf_range(-0.07, 0.07), 0, 0.05), Vector3.RIGHT, 0.008, 0.6))
		return b, 0.4), _green, Vector3.ZERO, Vector3(1, long, 1), Vector3(0, yaw, 0))


func _make_chest() -> void:
	FoeKit.part(chest, FoeKit.shape("still_core_chest", func() -> Array:
		var pts := PackedVector3Array()
		var r: Array = []
		for i in 11:
			var v: float = i / 10.0
			pts.append(Vector3(0, -0.14 + v * 1.26, 0))
			r.append(_girth(v) - Vector2(0.13, 0.12))
		return [FoeKit.bit(MeshKit.tube(pts, r, 26), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color.WHITE)], 0.0), _lit)
	var piece := func(id: String, a0: float, a1: float, y0: float, y1: float, carve: Callable, c: Color, c2: Color, left: int, mat: ShaderMaterial, out: float = 0.0) -> void:
		var a: float = (a0 + a1) * 0.5
		var w: Vector2 = _girth(((y0 + y1) * 0.5 + 0.14) / 1.26)
		var mid := Vector3(sin(a) * w.x, (y0 + y1) * 0.5, cos(a) * w.y)
		var m: Mesh = _shell(id, mid, func() -> Array:
			var way := func(k: float) -> Vector2: return _girth((lerpf(y0, y1, k) + 0.14) / 1.26) + Vector2(out, out)
			return [FoeKit.bit(BossBody.slab(a0, a1, y0, y1, way, 0.13, hash(id) % 1000, carve), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c, c2)])
		if left >= 0:
			plate(chest, m, mat, mid, left)
		else:
			FoeKit.part(chest, m, mat, mid)
	piece.call("side_l", 0.52, 1.50, 0.20, 0.98, _waves, STONE, PALE, 7, _rock, 0.03)
	piece.call("side_r", -0.52, -1.50, 0.20, 0.98, _waves, STONE, PALE, 3, _rock, 0.03)
	piece.call("rear_l", 1.58, 2.52, 0.18, 1.00, _waves, DEEP, STONE, 10, _rock)
	piece.call("rear_m", 2.60, 3.68, 0.20, 0.98, _waves, STONE, PALE, -1, _rock, 0.03)
	piece.call("rear_r", -1.58, -2.52, 0.18, 1.00, _waves, DEEP, STONE, 5, _rock)
	piece.call("shaft", -PI + 0.02, PI - 0.02, -0.12, 0.20, _drum, SILT, DEEP, -1, _deep, 0.03)
	piece.call("yoke_l", 0.16, PI - 0.05, 0.94, 1.16, _drum, DEEP, STONE, -1, _deep, 0.13)
	piece.call("yoke_r", -0.16, -PI + 0.05, 0.94, 1.16, _drum, DEEP, STONE, -1, _deep, 0.13)
	# the window of the lamp: posts of stone, a sill and a lintel, bronze at the corners
	FoeKit.part(chest, FoeKit.shape("still_window", func() -> Array:
		var b: Array = []
		for sx: float in [1.0, -1.0]:
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.13, 0.80, 0.16), 0.03, 0.02, 5), Vector3(sx * 0.47, 0.58, 0.74), Vector3.ONE, Vector3(0, sx * 0.25, 0), DEEP, STONE))
		for y: float in [0.19, 0.97]:
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(1.10, 0.13, 0.20), 0.04, 0.02, 6), Vector3(0, y, 0.77), Vector3.ONE, Vector3(0.04, 0, 0), STONE, PALE))
		return b, 0.25), _deep)
	FoeKit.part(chest, FoeKit.shape("still_corners", func() -> Array:
		var b: Array = []
		for sx: float in [1.0, -1.0]:
			for y: float in [0.22, 0.94]:
				b.append(FoeKit.bit(BossBody.cut(BossBody.disc(0.095, 8), 0.05, 0.3, 0.02), Vector3(sx * 0.48, y, 0.865), Vector3.ONE, Vector3.ZERO, VERD, BRONZE))
		return b, 0.4), _verd)
	_heart = FoeKit.pivot(chest, Vector3(0, 0.58, 0.55))
	FoeKit.part(_heart, WorldProps.mesh("still_heart", func() -> Mesh: return MeshKit.gem(8, 0.5, 1.0, 1.0, 0.22)), core({"crust": Color(0.05, 0.25, 0.34), "hot": Color(0.25, 0.85, 1.0), "white": Color(0.9, 1.0, 1.0), "scale": 3.6, "speed": 0.5}), Vector3.ZERO, Vector3(0.62, 0.36, 0.30))
	_flames = FoeKit.pivot(_heart, Vector3(0, -0.10, 0.10))
	var fm: ShaderMaterial = Mats.flame(Color(1.0, 0.34, 0.05), Color(1.0, 0.90, 0.45), 2.6, 0.0)
	fm.set_shader_parameter("fire", 2.0)
	for k in 7:
		var fl: MeshInstance3D = FoeKit.part(_flames, WorldProps.mesh("still_flame", func() -> Mesh: return MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.05, 0.22, 0.04), Vector3(-0.05, 0.46, 0.06), Vector3(0.02, 0.74, 0.02), 9), MeshKit.taper(10, Vector2(0.08, 0.08), Vector2(0.12, 0.12), 0.3), 7)), fm, Vector3((k - 3) * 0.105, -0.10 + 0.02 * absf(k - 3.0), 0.10 * (k % 2)))
		fl.set_instance_shader_parameter("fire_phase", k * 2.1)
	_flames.visible = false
	for sx: float in [1.0, -1.0]:
		var d: Node3D = FoeKit.pivot(chest, Vector3(sx * 0.41, 0.58, 0.77))
		FoeKit.part(d, FoeKit.shape("still_shutter%d" % int(sx), func() -> Array:
			# each shutter has half a moon cut through it, and the water marks below that
			var b: Array = []
			for i in 5:
				b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.40 - (0.13 if i in [2, 3] else 0.0), 0.128, 0.075), 0.02, 0.015, 60 + i), Vector3(-sx * (0.205 - (0.065 if i in [2, 3] else 0.0)), -0.26 + i * 0.133, 0), Vector3.ONE, Vector3(0, 0, 0.012 * (i % 2)), PALE if i % 2 else STONE, STONE))
			for k in 2:
				b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(-sx * 0.03, -0.17 - k * 0.09, 0.045), Vector3(-sx * 0.14, -0.13 - k * 0.09, 0.052), Vector3(-sx * 0.25, -0.18 - k * 0.09, 0.052), Vector3(-sx * 0.37, -0.14 - k * 0.09, 0.045)]), [0.012, 0.018, 0.018, 0.012], 6), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, VERD, VERD))
			return b, 0.25), _rock)
		_shutters.append(d)
	_fall(chest, Vector3(0, 0.12, 0.86), 0.90, 1.15)
	_fall(chest, Vector3(0.78, 0.92, 0.42), 0.40, 1.5, 1.05)
	_fall(chest, Vector3(-0.80, 0.92, 0.38), 0.40, 1.5, -1.1)
	_fall(chest, Vector3(0, 0.95, -0.92), 0.70, 1.6, PI)
	# what has seeded itself across its shoulders
	FoeKit.part(chest, FoeKit.shape("still_garden", func() -> Array:
		var b: Array = _tuft(Vector3(0.70, 1.14, -0.36), 0.62, 11, 3, WEED, REED)
		b.append_array(_tuft(Vector3(-0.78, 1.12, -0.22), 0.44, 9, 4, WEED, WEED.lerp(REED, 0.5), 0.2))
		b.append_array(_tuft(Vector3(-0.35, 1.12, -0.62), 0.36, 8, 5, WEED, REED, 0.25))
		for i in 4:      # bulrushes
			var at := Vector3(0.62 + 0.08 * i, 1.12, -0.42 + 0.06 * (i % 2))
			var top: Vector3 = at + Vector3(0.10 * i - 0.08, 0.78 + 0.13 * (i % 3), -0.12)
			b.append(FoeKit.stick(at, top, 0.014, 0.010, REED, Vector3(0.03, 0, 0), 5))
			b.append(FoeKit.lump(top + Vector3(0, 0.02, 0), Vector3(0.036, 0.105, 0.036), Color(0.36, 0.20, 0.10), Color(0.28, 0.15, 0.08)))
		return b, 0.35), _green)


func _make_head() -> void:
	head = FoeKit.pivot(chest, Vector3(0, 1.20, 0.16))
	FoeKit.part(head, FoeKit.shape("still_core_head", func() -> Array: return [FoeKit.lump(Vector3(0, 0.42, 0), Vector3(0.30, 0.36, 0.28), Color.WHITE)], 0.0), _lit)
	# the lamp-house: a face, if you like. A brow, two windows with a light in each, and a sill like a lip
	FoeKit.part(head, FoeKit.shape("still_house", func() -> Array:
		var way := func(v: float) -> Vector2: return Vector2(0.42, 0.40) * (1.0 + 0.10 * absf(v - 0.5))
		var b: Array = [FoeKit.bit(BossBody.slab(-PI + 0.02, PI - 0.02, 0.0, 0.80, way, 0.09, 8, func(u: float, v: float) -> float:
			var s := 0.0
			for e: float in [0.432, 0.568]:
				s = maxf(s, 0.085 * smoothstep(1.0, 0.75, maxf(absf(u - e) / 0.040, absf(v - 0.55) / 0.17)))
			return s, 0.02, 0.012, 64, 26), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, STONE, PALE)]
		b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.60, 0.085, 0.16), 0.03, 0.02, 9), Vector3(0, 0.60, 0.42), Vector3.ONE, Vector3(0.18, 0, 0), DEEP, STONE))
		b.append(FoeKit.bit(BossBody.cut(PackedVector2Array([Vector2(0.065, -0.13), Vector2(0.035, 0.13), Vector2(-0.035, 0.13), Vector2(-0.065, -0.13), Vector2(0, -0.17)]), 0.12, 0.4, 0.05), Vector3(0, 0.38, 0.44), Vector3.ONE * 1.25, Vector3(-0.10, 0, 0), PALE, PALE))
		for sx: float in [1.0, -1.0]:
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.24, 0.05, 0.10), 0.02, 0.01, 10), Vector3(sx * 0.19, 0.60, 0.45), Vector3.ONE, Vector3(0.1, sx * 0.4, -sx * 0.22), STONE, PALE))
		return b, 0.25), _rock)
	for sx: float in [1.0, -1.0]:
		FoeKit.part(head, WorldProps.ball(), Mats.toon(Color(0.02, 0.04, 0.05), {"outline": 0.0}), Vector3(sx * 0.175, 0.445, 0.350), Vector3(0.105, 0.100, 0.04), Vector3(0, sx * 0.45, 0))
		FoeKit.part(head, WorldProps.ball(), _lamp, Vector3(sx * 0.170, 0.445, 0.384), Vector3(0.056, 0.062, 0.018), Vector3(0, sx * 0.45, 0))
	jaw = FoeKit.pivot(head, Vector3(0, 0.06, 0.10))
	FoeKit.part(jaw, FoeKit.shape("still_jaw", func() -> Array:
		var way := func(v: float) -> Vector2: return Vector2(0.39, 0.37) * (0.82 + 0.2 * v)
		return [FoeKit.bit(BossBody.slab(-1.2, 1.2, -0.20, 0.0, way, 0.07, 12, Callable(), 0.03, 0.02), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, DEEP, STONE)], 0.25), _deep)
	for i in 5:
		var a: float = (i - 2) * 0.42
		var b_: Node3D = FoeKit.pivot(jaw, Vector3(sin(a) * 0.35, -0.10, cos(a) * 0.35))
		hang(b_, 0.7)
		_weed(b_, i % 3, 0.66 - 0.10 * absf(i - 2.0), a)
	_fall(jaw, Vector3(0, -0.04, 0.32), 0.22, 0.8)
	# the roof: six leaves of stone, hipped, with their corners turned up like the prows of boats
	for i in 6:
		var a: float = TAU * i / 6.0 + PI / 6.0
		var mid := Vector3(sin(a) * 0.62, 0.96, cos(a) * 0.62)
		var m: Mesh = _shell("roof%d" % i, mid, func() -> Array: return _roof_leaf(a, i))
		var gone: int = [-1, 9, -1, 4, 11, -1][i]
		if gone > 0:
			plate(head, m, _rock, mid, gone)
		else:
			FoeKit.part(head, m, _rock, mid)
	FoeKit.part(head, FoeKit.shape("still_finial", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.column([[0.0, 0.17, 0.17], [0.05, 0.21, 0.21], [0.10, 0.13, 0.13], [0.16, 0.17, 0.17], [0.27, 0.20, 0.20], [0.38, 0.12, 0.12], [0.50, 0.02, 0.02]], 14), Vector3(0, 1.26, 0), Vector3.ONE, Vector3(0.04, 0, 0.05), DEEP, PALE)]
		return b, 0.25), _rock)
	# a heron of bronze, that has been standing on one leg up there all this time
	FoeKit.part(head, FoeKit.shape("still_heron", func() -> Array:
		var b: Array = []
		var at := Vector3(0.02, 1.72, 0)
		b.append(FoeKit.stick(at, at + Vector3(0, 0.24, 0), 0.012, 0.012, BRONZE, Vector3(0, 0, -0.01), 5))
		b.append(FoeKit.lump(at + Vector3(0, 0.32, -0.03), Vector3(0.060, 0.070, 0.125), VERD, BRONZE, 0.04, 4, Vector3(-0.4, 0, 0)))
		b.append(FoeKit.bit(MeshKit.tube(MeshKit.bezier(at + Vector3(0, 0.36, 0.06), at + Vector3(0, 0.46, 0.17), at + Vector3(0, 0.52, 0.0), at + Vector3(0, 0.62, 0.07), 8), [0.034, 0.030, 0.026, 0.024, 0.022, 0.022, 0.023, 0.026, 0.028], 7), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, VERD, VERD))
		b.append(FoeKit.blade(at + Vector3(0, 0.63, 0.08), at + Vector3(0, 0.60, 0.30), 0.024, BRONZE, BRONZE.lightened(0.3), Vector3.ZERO, Vector3.RIGHT, 0.022, 0.15))
		b.append(FoeKit.blade(at + Vector3(0, 0.34, -0.10), at + Vector3(0, 0.22, -0.28), 0.06, VERD, BRONZE, Vector3.ZERO, Vector3.RIGHT, 0.02, 0.4))
		return b, 0.4), _verd)
	FoeKit.part(head, FoeKit.shape("still_fern", func() -> Array:
		var b: Array = _tuft(Vector3(0.42, 1.12, 0.30), 0.30, 9, 13, WEED, REED, 0.3)
		b.append_array(_tuft(Vector3(-0.46, 1.10, -0.20), 0.36, 9, 14, WEED, WEED.lerp(REED, 0.4), 0.25))
		b.append_array(_tuft(Vector3(-0.10, 1.14, 0.40), 0.22, 7, 15, WEED, REED, 0.3))
		return b, 0.35), _green)


static func _roof_leaf(a: float, i: int) -> Array:
	# from the ridge down and out, dished between, up again at the corners; tiled in rows
	var noise := FastNoiseLite.new()
	noise.seed = 31 + i
	noise.frequency = 2.2
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var cols := PackedColorArray()
	var ix := PackedInt32Array()
	const N := 16
	for side in 2:
		for q in N + 1:
			for k in N + 1:
				var u: float = float(k) / N
				var w: float = float(q) / N                    # 0 at the ridge
				var th: float = a + (u - 0.5) * (TAU / 6.0) * 0.965
				var corner: float = pow(absf(u - 0.5) * 2.0, 3.0)
				var r: float = lerpf(0.14, 1.04 + 0.12 * corner, w) / lerpf(1.0, cos((u - 0.5) * TAU / 6.0), 0.85)
				var y: float = 1.30 - 0.56 * pow(w, 0.72) + corner * 0.24 * w * w + noise.get_noise_2d(u * 2.0, w * 2.0) * 0.03
				var row: float = fposmod(w * 5.0, 1.0)
				var tile: float = 0.030 * row + 0.022 * absf(sin(u * PI * 5.0))
				var bite: float = maxf(0.0, noise.get_noise_2d(u * 5.0 + 7.0, 3.0)) * 0.22 * smoothstep(0.86, 1.0, w)
				r -= bite
				if side == 0:
					y += tile
				else:
					y -= 0.10
				v.append(Vector3(sin(th) * r, y, cos(th) * r))
				uv.append(Vector2(u, 1.0 - w))
				var sh: float = (0.72 + 0.40 * row) * (0.8 + 0.3 * absf(sin(u * PI * 5.0))) if side == 0 else 0.45
				cols.append(Color(sh, sh, sh))
	var n: int = N + 1
	for side in 2:
		var o: int = side * n * n
		for q in N:
			for k in N:
				var p: int = o + q * n + k
				if side == 0:
					ix.append_array(PackedInt32Array([p, p + 1, p + n + 1, p, p + n + 1, p + n]))
				else:
					ix.append_array(PackedInt32Array([p, p + n + 1, p + 1, p, p + n, p + n + 1]))
	# its edges
	var rim_: Array[int] = []
	for k in N:
		rim_.append(k)
	for q in N:
		rim_.append(q * n + N)
	for k in N:
		rim_.append(N * n + N - k)
	for q in N:
		rim_.append((N - q) * n)
	var b0: int = v.size()
	for p: int in rim_:
		v.append(v[p])
		v.append(v[p + n * n])
		uv.append(uv[p])
		uv.append(uv[p])
		cols.append(Color(0.9, 0.9, 0.9))
		cols.append(Color(0.5, 0.5, 0.5))
	for e in rim_.size():
		var o0: int = b0 + e * 2
		var o1: int = b0 + ((e + 1) % rim_.size()) * 2
		ix.append_array(PackedInt32Array([o0, o0 + 1, o1, o1, o0 + 1, o1 + 1]))
	return [FoeKit.bit(MeshKit.build(v, uv, ix, cols), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, DEEP, STONE)]


func _make_arm(sx: float) -> void:
	var ab: Array = add_arm()
	var up: Node3D = ab[0]
	var low: Node3D = ab[1]
	FoeKit.part(up, FoeKit.shape("still_core_arm", func() -> Array: return [FoeKit.stick(Vector3.ZERO, Vector3(0, -upper, 0), 0.18, 0.15, Color.WHITE, Vector3.ZERO, 12), FoeKit.lump(Vector3(0, -upper, 0), Vector3(0.21, 0.20, 0.21), Color.WHITE)], 0.0), _lit)
	# shoulders like boulders that a stream has been over; then posts, square once
	FoeKit.part(up, FoeKit.shape("still_upper%d" % int(sx), func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.blob(31 + int(sx), 0.16, 1.5), Vector3(sx * 0.05, 0.02, 0), Vector3(0.46, 0.38, 0.46), Vector3.ZERO, STONE, PALE)]
		b.append(FoeKit.bit(MeshKit.blob(35 + int(sx), 0.20, 1.7), Vector3(sx * 0.20, 0.22, -0.12), Vector3(0.28, 0.20, 0.30), Vector3(0, 0.6, 0), DEEP, STONE))
		for i in 2:
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.44 - 0.03 * i, 0.27, 0.42 - 0.03 * i), 0.09, 0.04, 14 + i), Vector3(0.015 * i, -0.47 - i * 0.30, 0), Vector3.ONE, Vector3(0.04, 0.5 * i + 0.2, 0.03), DEEP if i else STONE, STONE if i else PALE))
		return b, 0.25), _rock)
	FoeKit.part(low, FoeKit.shape("still_core_fore", func() -> Array: return [FoeKit.stick(Vector3(0, 0.02, 0), Vector3(0, -0.98, 0), 0.19, 0.28, Color.WHITE, Vector3.ZERO, 12)], 0.0), _lit)
	var way := func(v: float) -> Vector2: return Vector2.ONE * lerpf(0.42, 0.245, smoothstep(0.0, 0.9, v))
	for i in 3:
		var a: float = i * TAU / 3.0
		var mid := Vector3(sin(a) * 0.33, -0.47, cos(a) * 0.33)
		var m: Mesh = _shell("stave%d" % i, mid, func() -> Array: return [FoeKit.bit(BossBody.slab(a - 0.96, a + 0.96, -0.88, -0.06, way, 0.10, 90 + i, _waves.bind(3.0, 2.0)), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, STONE, PALE if i == 0 else STONE)])
		var gone: int = ({1: 6} if sx > 0.0 else {2: 8, 0: 2}).get(i, -1)
		if gone > 0:
			plate(low, m, _rock, mid, gone)
		else:
			FoeKit.part(low, m, _rock, mid)
	FoeKit.part(low, FoeKit.shape("still_cuff", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.ring(0.45, 0.45, Vector2(0.034, 0.065), 28, 7), Vector3(0, -0.84, 0), Vector3.ONE, Vector3.ZERO, VERD), FoeKit.bit(MeshKit.ring(0.28, 0.28, Vector2(0.030, 0.045), 24, 7), Vector3(0, -0.08, 0), Vector3.ONE, Vector3.ZERO, VERD)]
		for i in 9:
			var a: float = TAU * i / 9.0
			b.append(FoeKit.lump(Vector3(sin(a) * 0.485, -0.84, cos(a) * 0.485), Vector3.ONE * 0.036, BRONZE))
		return b, 0.45), _verd)
	FoeKit.part(low, FoeKit.shape("still_fist%d" % int(sx), func() -> Array:
		var y := -1.08
		var b: Array = [FoeKit.bit(MeshKit.blob(41, 0.12, 1.4), Vector3(0, y, 0), Vector3(0.38, 0.27, 0.33), Vector3.ZERO, DEEP, STONE)]
		for f in 4:
			var x: float = (f - 1.5) * 0.165
			b.append(FoeKit.bit(MeshKit.blob(50 + f, 0.16, 1.6), Vector3(x, y - 0.13, 0.20), Vector3(0.095, 0.135, 0.165), Vector3(0.3, 0, 0), STONE, PALE))
			b.append(FoeKit.bit(MeshKit.blob(56 + f, 0.16, 1.6), Vector3(x, y - 0.25, 0.03), Vector3(0.088, 0.105, 0.135), Vector3.ZERO, DEEP, STONE))
		b.append(FoeKit.bit(MeshKit.blob(63, 0.16, 1.5), Vector3(-sx * 0.36, y - 0.06, 0.13), Vector3(0.11, 0.18, 0.13), Vector3(0.5, 0, sx * 0.3), STONE, PALE))
		# the mere's own jewellery: limpets, and a mussel or two
		var g := RandomNumberGenerator.new()
		g.seed = 8
		for i in 9:
			var p := Vector3(g.randf_range(-0.30, 0.30), y + 0.16 + g.randf_range(-0.05, 0.08), g.randf_range(-0.26, 0.28))
			b.append(FoeKit.bit(MeshKit.column([[0.0, 0.05, 0.05], [0.03, 0.035, 0.035], [0.055, 0.006, 0.006]], 9), p, Vector3.ONE * g.randf_range(0.7, 1.2), Vector3(g.randf_range(-0.4, 0.4), 0, g.randf_range(-0.4, 0.4)), PALE, Color(0.85, 0.82, 0.70)))
		return b, 0.3), _deep)
	var w: Node3D = FoeKit.pivot(low, Vector3(sx * 0.20, -0.80, -0.28))
	_weed(w, 1, 0.55, sx * 2.4)
	_fall(low, Vector3(0, -0.10, -0.32), 0.34, 0.95, PI)


func _make_leg(sx: float) -> void:
	var th: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	var shin: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	var foot: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	FoeKit.part(th, FoeKit.shape("still_thigh", func() -> Array:
		return [FoeKit.bit(MeshKit.blob(71, 0.12, 1.4), Vector3(0, -0.10, 0), Vector3(0.36, 0.30, 0.36), Vector3.ZERO, DEEP, STONE), FoeKit.bit(MeshKit.round_box(Vector3(0.46, 0.34, 0.44), 0.10, 0.04, 21), Vector3(0, -0.42, 0), Vector3.ONE, Vector3(0, 0.3, 0.04), STONE, DEEP)], 0.3), _rock)
	FoeKit.part(shin, FoeKit.shape("still_shin", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.blob(73, 0.14, 1.5), Vector3(0, -0.02, 0.05), Vector3(0.27, 0.23, 0.27), Vector3.ZERO, STONE, PALE)]
		for i in 2:
			b.append(FoeKit.bit(MeshKit.column([[0.0, 0.31, 0.31], [0.04, 0.35, 0.35], [0.20, 0.33, 0.33], [0.24, 0.27, 0.27]], 14), Vector3(0.015 * i, -0.62 + i * 0.25, 0), Vector3.ONE * (1.0 - 0.06 * i), Vector3(0.03 * i, i * 0.7, 0), DEEP if i else STONE, STONE if i else DEEP))
		return b, 0.3), _rock)
	FoeKit.part(foot, FoeKit.shape("still_foot", func() -> Array:
		# broad and webbed, for standing on silt
		var b: Array = [FoeKit.bit(MeshKit.blob(77, 0.12, 1.4), Vector3(0, 0.17, -0.02), Vector3(0.36, 0.19, 0.36), Vector3.ZERO, DEEP, STONE)]
		for i in 5:
			var a: float = (i - 2) * 0.42
			var out := Vector3(sin(a), 0, cos(a))
			b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([out * 0.10 + Vector3(0, 0.20, 0), out * 0.44 + Vector3(0, 0.15, 0), out * 0.74 + Vector3(0, 0.055, 0)]), [0.115, 0.095, 0.060], 9), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, STONE, PALE))
			if i < 4:
				var a2: float = a + 0.21
				b.append(FoeKit.bit(BossBody.cut(PackedVector2Array([Vector2(0.17, 0.58), Vector2(0.0, 0.52), Vector2(-0.17, 0.58), Vector2(-0.05, 0.10), Vector2(0.05, 0.10)]), 0.05, 0.2), Vector3(0, 0.10, 0), Vector3.ONE, (Basis(Vector3.UP, a2) * Basis(Vector3.RIGHT, PI * 0.5)).get_euler(), DEEP, DEEP))
		return b, 0.3), _deep)
	leg(th, shin, foot, hips, Vector3(sx * 0.38, -0.12, 0), Vector3(sx * 0.58, 0, 0.04), 0.60, 0.60)


# ---------------------------------------------------------------- what it does with all that

func on_wake() -> void:
	Sfx.play("splash", 0.0, 0.5)
	Sfx.play("stone", -3.0, 0.8)
	_splash(global_position, 26, 4.5)


func on_step() -> void:
	Sfx.play("splash", -14.0, 0.8)
	Sfx.play("stone", -17.0, 2.0)
	_splash(global_position + global_basis.z * 0.3, 7, 2.6)


func _splash(at: Vector3, n: int, speed: float) -> void:
	var p: Node = host.get_parent() if host != null and is_instance_valid(host) else get_parent()
	FoeKit.puff_in(p, at + Vector3(0, 0.15, 0), Color(0.75, 0.93, 1.0), n, speed, 0.11)


func breast_open(state: String, left: float) -> float:
	var w := host as ShrineWarden
	if w.burning > 0.0 or w.kindled:
		return 1.0
	if not w.core_open():
		return 0.0
	return smoothstep(0.75, 0.35, left) if state == "windup" else 1.0


func part_doors(k: float) -> void:
	_shutters[0].rotation.y = 2.1 * k
	_shutters[1].rotation.y = -2.1 * k
	_heart.scale = Vector3.ONE * (0.80 + 0.28 * k + 0.05 * sin(t * 5.0))


func kindle(delta: float, state: String, hurt: float) -> void:
	var w := host as ShrineWarden
	var burning: bool = w.burning > 0.0 or w.kindled
	fire = lerpf(fire, 1.0 if w.burning > 0.0 else (0.45 if w.kindled else 0.0), 1.0 - exp(-7.0 * delta))
	want_hot = (0.22 + 0.45 * hurt + 0.9 * opened) * smoothstep(0.0, 1.0, awake) + 0.8 * fire
	_paint(fire)
	_flames.visible = fire > 0.04
	_flames.scale = Vector3(1.0, 0.15 + 1.0 * fire, 1.0)
	_lamp.set_shader_parameter("emission", Color(1.0, 2.4, 3.0).lerp(Color(3.2, 1.5, 0.4), fire) * (smoothstep(0.3, 1.0, awake) * (0.0 if fmod(t, 5.1) < 0.10 else 1.0)))
	_light.light_energy = (0.5 + 2.4 * opened + 1.2 * fire) * smoothstep(0.0, 1.0, awake)
	# rearing up, it draws the pool into itself, and it all comes down again with its fists
	_run = lerpf(_run, 0.15 if state == "windup" or w.burning > 0.0 else (1.6 if state == "slam" or state == "recover" else 0.9 + 0.4 * hurt), 1.0 - exp(-6.0 * delta))
	_water.set_shader_parameter("run", _run)
	_drops.emitting = awake > 0.2
	_steam.emitting = burning
	if state == "slam" and w._timer > 0.12:
		_splash(global_position + global_basis.z * 1.6, 10, 5.5)


## From cold to burning: everything that shines in it goes over together.
func _paint(k: float) -> void:
	for m in stones:
		m.set_shader_parameter("heat_color", Color(0.25, 0.85, 1.0).lerp(Color(1.0, 0.40, 0.08), k))
	for m in cores:
		m.set_shader_parameter("hot", Color(0.12, 0.66, 0.85).lerp(Color(1.0, 0.36, 0.06), k))
		m.set_shader_parameter("white", Color(0.78, 1.0, 1.0).lerp(Color(1.0, 0.88, 0.5), k))
	_light.light_color = Color(0.45, 0.88, 1.0).lerp(Color(1.0, 0.55, 0.2), k)


## The fire in its breast goes out. It bows - and it comes apart like a held breath let go.
func fall_apart(delta: float, s: float, past: Callable) -> bool:
	var bow: float = smoothstep(0.7, 1.7, s)
	var gone: float = smoothstep(2.35, 2.75, s)
	fire = 1.0 - smoothstep(0.1, 1.3, s)
	_paint(fire)
	_flames.visible = fire > 0.04
	_flames.scale = Vector3(1.0, 0.15 + fire, 1.0)
	want_hot = lerpf(1.6, 0.15, smoothstep(0.2, 2.0, s))
	_lamp.set_shader_parameter("emission", Color(1.0, 2.4, 3.0) * (1.0 - smoothstep(1.7, 2.2, s)))
	_light.light_energy = 2.0 * (1.0 - smoothstep(0.5, 2.3, s))
	_steam.emitting = s < 1.6
	_drops.emitting = s < 2.3
	_run = lerpf(_run, 2.2, 1.0 - exp(-2.0 * delta))
	_water.set_shader_parameter("run", _run * (1.0 - gone))
	if past.call(0.1):
		Sfx.play("flame", -2.0, 0.6)
		shed(6, push)
	for l: Dictionary in legs:
		_plant(l)
	stand(delta, 5.0, stands - 0.18 * bow, Vector3(0.10 - 0.10 * (1.0 - bow) + 0.22 * bow, 0, 0), Vector3(0.44 * bow, 0, 0), Vector3(0.50 * bow, 0, 0), 0.1, 1.0 - smoothstep(1.2, 2.0, s), Vector3(1.15, 0.92, 0.55).lerp(Vector3(0.34, 1.10, 1.15), bow), Vector3(-1.15, 0.92, 0.55).lerp(Vector3(-0.34, 1.10, 1.15), bow))
	if past.call(2.35):
		shed(-1, push)
		_let_go()
		Sfx.play("splash", 2.0, 0.45)
		Sfx.play("stone", 0.0, 1.4)
		_splash(global_position + Vector3(0, 1.0, 0), 80, 6.0)
		_splash(global_position + Vector3(0, 2.2, 0), 50, 4.0)
	return s < 5.4


## Every stone of it, on its own.
func _let_go() -> void:
	for e: Array in _plates:
		e[3] = -1
	var n := 0
	for part_: Node in find_children("*", "MeshInstance3D", true, false):
		var m := part_ as MeshInstance3D
		if not m.is_visible_in_tree() or m.mesh == null:
			continue
		if m.material_override in [_rock, _deep, _verd] and n < 34:
			n += 1
			WorldBreak.burst(get_parent(), m.global_position, m.global_basis, [[m.mesh, Vector3.ZERO]], m.material_override, m.global_position - Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)), Color(0.6, 0.7, 0.72), {"speed": 1.5, "up": 1.6, "rest": 0.12, "hold": 1.9, "low": 0.12, "floor": global_position.y - m.global_position.y, "dust": 0.25})
	visible = false
