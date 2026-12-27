class_name LastFireBody
extends BossBody
## THE LAST FIRE, to look at. The smith could not put it out, so she shut it in, and it has been in there long enough to
## have made itself somebody: a tall flame with shoulders, standing in a bowl of its own slag. What it burned last it wears -
## a mask of clinker with one eye in it, horned like an anvil at both ends - and it has two hands, and they are round the
## bars. Four chains hold it by the waist. Every time it is hurt it loses some of the mask, and once in a while a chain.
##
## Asleep it is a heap of coals with the mask lying on top. Breathing in, it draws everything to the middle and goes dark
## red; and then it lets go. Spent, it is down in the bowl, blue, with the mask hanging open and its heart showing.

const SLAG := Color(0.14, 0.11, 0.12)
const CLINKER := Color(0.34, 0.24, 0.21)
const IRON := Color(0.24, 0.22, 0.25)
const HALF := 2.95                      # where the bars are

var _rise: Node3D                       # all of it that is fire, from the bowl up
var _neck: Node3D
var _mask: Node3D
var _jaw: Node3D
var _lid: Array[Node3D] = []
var _eye: Node3D
var _heart: Node3D
var _tongues: Array = []                # [mesh, home, size, phase]
var _arms: Array = []                   # [upper, lower, hand]
var _hand: Array[Vector3] = [Vector3(0.6, 0.4, 0.4), Vector3(-0.6, 0.4, 0.4)]
var _chains: Array = []                 # [node, wounds it goes at, its corner]
var _slag: ShaderMaterial
var _iron: ShaderMaterial
var _body: ShaderMaterial               # the fire of it
var _soul: ShaderMaterial
var _pupil: ShaderMaterial
var _embers: CPUParticles3D
var _glow: OmniLight3D
var _up := 0.0
var _blue := 0.0
var _tall := 0.0
var _wide := 1.0
var _bend_ := 0.0
var _wounds := 99
var _start := 0.0
var _down := -1.0
var _look_ := 0.0


func _init() -> void:
	super()
	_slag = stone({"cracks": 0.72, "crack_scale": 2.6, "chips": 0.35, "grain": 0.45, "bands": 0.04, "grime_amount": 0.3}, 0.018)
	_iron = stone({"cracks": 0.20, "chips": 0.55, "grain": 0.35, "bands": 0.0, "wet": 0.35}, 0.014)
	_soul = core({"scale": 3.0, "speed": 1.4, "crust": Color(0.45, 0.08, 0.01)})
	_body = _flame()
	_pupil = Mats.toon(Color(1.0, 0.95, 0.75), {"emission": Color(0, 0, 0), "outline": 0.0})
	# the bowl it stands in: slag run down and set, in lips, one over another
	FoeKit.part(self, FoeKit.shape("lastfire_bowl", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.column([[0.0, 1.42, 1.42], [0.05, 1.46, 1.46], [0.16, 1.28, 1.28], [0.28, 1.12, 1.12], [0.40, 1.10, 1.10], [0.46, 1.02, 1.02], [0.36, 0.86, 0.86], [0.24, 0.40, 0.40]], 30, false, false), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, SLAG, CLINKER)]
		var g := RandomNumberGenerator.new()
		g.seed = 6
		for i in 22:
			var a: float = TAU * i / 22.0 + g.randf_range(-0.1, 0.1)
			var r: float = g.randf_range(1.05, 1.55)
			b.append(FoeKit.bit(MeshKit.blob(200 + i, 0.32, 1.8, 0.4), Vector3(cos(a) * r, 0.04 + (1.5 - r) * 0.5, sin(a) * r), Vector3(g.randf_range(0.16, 0.36), g.randf_range(0.10, 0.24), g.randf_range(0.16, 0.34)), Vector3(0, a, 0), SLAG, CLINKER))
		return b, 0.3), _slag)
	FoeKit.part(self, WorldProps.mesh("lastfire_bed", func() -> Mesh: return MeshKit.blob(27, 0.30, 2.2)), _soul, Vector3(0, 0.26, 0), Vector3(0.92, 0.20, 0.92))
	_rise = FoeKit.pivot(self, Vector3(0, 0.34, 0))
	# its trunk, and the tongues that go up all round it
	FoeKit.part(_rise, WorldProps.mesh("lastfire_trunk", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0, 0.30, 0), Vector3(0, 0.72, 0), Vector3(0, 1.20, 0), Vector3(0, 1.62, 0), Vector3(0, 1.95, 0.03), Vector3(0, 2.16, 0.06)]), [0.66, 0.60, 0.44, 0.50, 0.60, 0.36, 0.16], 24)), _body)
	_heart = FoeKit.pivot(_rise, Vector3(0, 1.22, 0.16))
	FoeKit.part(_heart, WorldProps.mesh("lastfire_heart", func() -> Mesh: return MeshKit.blob(21, 0.20, 1.6)), _soul, Vector3.ZERO, Vector3(0.36, 0.42, 0.36))
	var n := 0
	for ring_ in 3:
		var many: int = [9, 8, 6][ring_]
		for i in many:
			var a: float = TAU * (i + 0.5 * ring_) / many
			var r: float = [0.56, 0.46, 0.40][ring_]
			var y: float = [0.05, 0.75, 1.45][ring_]
			var long: float = [1.10, 0.95, 0.80][ring_]
			var m: MeshInstance3D = FoeKit.part(_rise, WorldProps.mesh("lastfire_tongue%d" % (i % 3), func() -> Mesh:
				var s: float = [1.0, 0.78, 1.18][i % 3]
				return MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.05, 0.32 * s, 0.10), Vector3(-0.08, 0.66 * s, 0.04), Vector3(0.05, 1.0 * s, -0.10), 11), MeshKit.taper(12, Vector2(0.17, 0.11), Vector2(0.23, 0.14), 0.32), 8)), _body, Vector3(sin(a) * r, y, cos(a) * r), Vector3.ONE * long, Vector3(0, a, 0))
			m.set_instance_shader_parameter("fire_phase", n * 1.3)
			_tongues.append([m, m.position, long, n * 0.9])
			n += 1
	_make_mask()
	for sx: float in [1.0, -1.0]:
		_make_arm(sx)
	# the iron it was put in: a girdle with four rings, and a chain from each to its corner
	FoeKit.part(_rise, FoeKit.shape("lastfire_girdle", func() -> Array:
		var b: Array = []
		for y: float in [0.64, 0.80]:
			b.append(FoeKit.bit(MeshKit.ring(0.60, 0.60, Vector2(0.045, 0.050), 30, 7), Vector3(0, y, 0), Vector3.ONE, Vector3(0.03, 0, 0.04), IRON))
		for i in 8:
			var a: float = TAU * i / 8.0
			b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.10, 0.24, 0.07), 0.02, 0.01, i), Vector3(sin(a) * 0.62, 0.72, cos(a) * 0.62), Vector3.ONE, Vector3(0, a, 0), IRON.lightened(0.08)))
		return b, 0.35), _iron)
	for i in 4:
		var a: float = PI * 0.25 + PI * 0.5 * i
		var corner := Vector3(sin(a), 0, cos(a)) * HALF * 1.36 + Vector3(0, 3.0 if i % 2 == 0 else 0.5, 0)
		var c: Node3D = FoeKit.pivot(self, Vector3.ZERO)
		FoeKit.part(c, FoeKit.shape("lastfire_chain", func() -> Array: return BossBody.chain(20, 0.105, IRON.lightened(0.05)), 0.3), _iron)
		_chains.append([c, [6, 3, 8, 1][i], corner, a])
	_embers = FoeKit.motes(Color(1.0, 0.60, 0.16), 70, 3.2, 0.085, 1.6)
	_embers.gravity = Vector3(0, 1.6, 0)
	_embers.emission_sphere_radius = 0.8
	_embers.position.y = 1.2
	add_child(_embers)
	_glow = OmniLight3D.new()
	_glow.omni_range = 9.0
	_glow.light_color = Color(1.0, 0.5, 0.15)
	_glow.position = Vector3(0, 2.0, 0)
	add_child(_glow)


static func _flame() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
// Fire with somebody in it. It climbs; it is thin at the edges and white where it is deep; it can be drawn in, and go blue.
uniform vec3 low : source_color = vec3(0.86, 0.10, 0.01);
uniform vec3 mid : source_color = vec3(1.0, 0.42, 0.04);
uniform vec3 high : source_color = vec3(1.0, 0.88, 0.42);
uniform float power = 1.0;
uniform float flash = 0.0;
instance uniform float fire_phase = 0.0;
varying vec3 at;
float h(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n(vec3 x) { vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = UV.y;
	float t = TIME * (3.0 + power) + fire_phase;
	VERTEX.x += (sin(t * 1.9 + UV.y * 7.0) * 0.07 + sin(t * 3.7 + UV.y * 15.0) * 0.03) * w;
	VERTEX.z += (cos(t * 1.6 + UV.y * 6.0) * 0.07 + sin(t * 3.1 + UV.y * 12.0) * 0.03) * w;
	VERTEX += NORMAL * (n(at * 4.0 - vec3(0, TIME * 3.0, 0)) - 0.5) * 0.10;
}
void fragment() {
	float lick = n(at * vec3(3.2, 1.7, 3.2) - vec3(0.0, TIME * (2.2 + power), 0.0)) * 0.65 + n(at * vec3(7.5, 4.0, 7.5) - vec3(0.0, TIME * (4.2 + power), 0.0)) * 0.35;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float deep = face * 0.62 + lick * 0.62 + (power - 1.0) * 0.07 - UV.y * 0.10;
	if (deep < 0.36 + 0.10 * UV.y) { discard; }
	vec3 c = mix(low, mid, smoothstep(0.42, 0.62, deep));
	c = mix(c, high, smoothstep(0.70, 0.86, deep));
	ALBEDO = c * (1.0 + 0.32 * power) + vec3(flash);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _make_mask() -> void:
	_neck = FoeKit.pivot(_rise, Vector3(0, 1.98, 0.06))
	_mask = FoeKit.pivot(_neck, Vector3(0, 0.24, 0.16))
	# the back of its head is only fire
	for k in 7:
		var a: float = (k - 3) * 0.42
		var m: MeshInstance3D = FoeKit.part(_neck, WorldProps.mesh("lastfire_tongue%d" % (k % 3), func() -> Mesh: return MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.05, 0.32, 0.10), Vector3(-0.08, 0.66, 0.04), Vector3(0.05, 1.0, -0.10), 11), MeshKit.taper(12, Vector2(0.17, 0.11), Vector2(0.23, 0.14), 0.32), 8)), _body, Vector3(sin(a) * 0.26, 0.05, -0.06), Vector3.ONE * (1.25 - 0.13 * absf(k - 3.0)), Vector3(-0.34, 0, -a * 0.55))
		m.set_instance_shader_parameter("fire_phase", 20.0 + k * 1.1)
		_tongues.append([m, m.position, 1.25 - 0.13 * absf(k - 3.0), 20.0 + k])
	var way := func(v: float) -> Vector2: return Vector2(0.46, 0.40) * (0.72 + 0.36 * sin(clampf(v, 0.0, 1.0) * 2.7 + 0.2))
	var gouge := func(u: float, v: float) -> float:
		# the socket is one long almond across it, and the lines run away from that
		var du: float = (u - 0.5) / 0.30
		var dv: float = (v - 0.46) / (0.20 * sqrt(maxf(0.02, 1.0 - minf(1.0, du * du))) + 0.001)
		var hole: float = 0.12 * smoothstep(1.0, 0.7, maxf(absf(du), absf(dv)))
		var rays: float = 0.022 * exp(-pow((fposmod(atan2(v - 0.46, (u - 0.5) * 1.6) * 2.9, 1.0) - 0.5) / 0.14, 2.0)) * smoothstep(0.30, 0.42, Vector2((u - 0.5) * 1.5, v - 0.46).length())
		return maxf(hole, rays)
	# in three pieces, so that it can lose them
	for e: Array in [["l", 0.05, 1.45, 6], ["r", -0.05, -1.45, 3]]:
		var a0: float = e[1]
		var a1: float = e[2]
		var s: float = signf(a1)
		var mid := Vector3(s * 0.26, 0.06, 0.24)
		var m: Mesh = FoeKit.shape("lastfire_mask_" + str(e[0]), func() -> Array:
			var b: Array = [FoeKit.bit(BossBody.slab(a0, a1, -0.30, 0.46, way, 0.09, 15 if s > 0.0 else 16, func(u: float, v: float) -> float: return float(gouge.call(0.5 + 0.5 * u, v)), 0.05, 0.03, 34, 34), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, SLAG, CLINKER)]
			# half of an anvil for a brow, with its horn
			b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(s * 0.03, 0.34, 0.41), Vector3(s * 0.26, 0.40, 0.36), Vector3(s * 0.52, 0.50, 0.20), Vector3(s * 0.78, 0.74, 0.06), Vector3(s * 0.90, 1.02, 0.02)]), [Vector2(0.085, 0.10), Vector2(0.10, 0.11), Vector2(0.10, 0.10), Vector2(0.065, 0.065), Vector2(0.008, 0.008)], 11), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, CLINKER, SLAG))
			for k in 3:
				b.append(FoeKit.bit(MeshKit.ring(0.105 - 0.012 * k, 0.105 - 0.012 * k, Vector2(0.018, 0.026), 14, 5), Vector3(s * (0.40 + 0.13 * k), 0.45 + 0.085 * k, 0.27 - 0.08 * k), Vector3.ONE, Vector3(0, 0, -s * (1.0 - 0.2 * k)), SLAG))
			for f in b:
				f[1] = (f[1] as Transform3D).translated(-mid)
			return b, 0.3)
		plate(_mask, m, _slag, mid, int(e[3]))
	FoeKit.part(_mask, FoeKit.shape("lastfire_nose", func() -> Array: return [FoeKit.bit(BossBody.cut(PackedVector2Array([Vector2(0.075, -0.18), Vector2(0.05, 0.06), Vector2(-0.05, 0.06), Vector2(-0.075, -0.18), Vector2(0.0, -0.24)]), 0.10, 0.45, 0.05), Vector3(0, -0.10, 0.455), Vector3.ONE, Vector3(-0.12, 0, 0), CLINKER, CLINKER)], 0.3), _slag)
	_eye = FoeKit.pivot(_mask, Vector3(0, 0.055, 0.33))
	FoeKit.part(_eye, WorldProps.ball(), _soul, Vector3.ZERO, Vector3(0.27, 0.155, 0.10))
	FoeKit.part(_eye, WorldProps.ball(), _pupil, Vector3(0, 0, 0.082), Vector3(0.050, 0.125, 0.030))
	for s: float in [1.0, -1.0]:          # lids: it opens like one
		var l: Node3D = FoeKit.pivot(_mask, Vector3(0, 0.055, 0.30))
		FoeKit.part(l, FoeKit.shape("lastfire_lid%d" % int(s), func() -> Array:
			var pts := PackedVector2Array()
			for k in 11:
				var a: float = PI * k / 10.0
				pts.append(Vector2(cos(a) * 0.31, sin(a) * 0.19))
			return [FoeKit.bit(BossBody.cut(pts, 0.07, 0.25, 0.05), Vector3(0, 0, 0.10), Vector3.ONE, Vector3(0, 0, 0.0 if s > 0.0 else PI), CLINKER.darkened(0.2), SLAG)], 0.3), _slag)
		_lid.append(l)
	_jaw = FoeKit.pivot(_mask, Vector3(0, -0.24, 0.10))
	FoeKit.part(_jaw, FoeKit.shape("lastfire_jaw", func() -> Array:
		var w2 := func(v: float) -> Vector2: return Vector2(0.36, 0.33) * (0.66 + 0.36 * v)
		var b: Array = [FoeKit.bit(BossBody.slab(-1.2, 1.2, -0.24, 0.02, w2, 0.08, 18, Callable(), 0.06, 0.03), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, SLAG, CLINKER)]
		for k in 7:
			var a: float = (k - 3) * 0.27
			b.append(FoeKit.bit(BossBody.cut(BossBody.leaf(0.16 + 0.05 * (k % 2), 0.085, 0.0, 0.3), 0.06, 0.4), Vector3(sin(a) * 0.35, 0.0, cos(a) * 0.32), Vector3.ONE, Vector3(-0.15, a, 0), CLINKER, Color(0.62, 0.50, 0.42)))
		return b, 0.3), _slag)


func _make_arm(sx: float) -> void:
	var up: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	var low: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	up.top_level = true
	low.top_level = true
	for e: Array in [[up, 0.24, 0.17, 0.0], [low, 0.18, 0.13, 3.0]]:
		var m: MeshInstance3D = FoeKit.part(e[0], WorldProps.mesh("lastfire_limb%d" % int(float(e[1]) * 100.0), func() -> Mesh:
			var pts := PackedVector3Array()
			var r: Array = []
			for k in 9:
				pts.append(Vector3(0.03 * sin(k * 1.4), -1.45 * k / 8.0, 0.03 * cos(k * 1.7)))
				r.append(lerpf(e[1], e[2], k / 8.0) * (1.0 + 0.12 * sin(k * 2.1)))
			return MeshKit.tube(pts, r, 12)), _body)
		m.set_instance_shader_parameter("fire_phase", 40.0 + sx * 3.0 + float(e[3]))
	# slag, where the fire has cooled on what it held
	FoeKit.part(low, FoeKit.shape("lastfire_bracer", func() -> Array:
		var way := func(v: float) -> Vector2: return Vector2.ONE * lerpf(0.25, 0.20, v)
		var b: Array = []
		for k in 3:
			var a: float = TAU * k / 3.0
			b.append(FoeKit.bit(BossBody.slab(a - 0.80, a + 0.80, -1.28, -0.78, way, 0.06, 30 + k), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, SLAG, CLINKER))
		return b, 0.3), _slag)
	var hand: Node3D = FoeKit.pivot(low, Vector3(0, -1.45, 0))
	FoeKit.part(hand, FoeKit.shape("lastfire_hand%d" % int(sx), func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.blob(31, 0.22, 1.7), Vector3(0, -0.06, 0), Vector3(0.20, 0.17, 0.15), Vector3.ZERO, SLAG, CLINKER)]
		for f in 4:          # long fingers, hooked
			var x: float = (f - 1.5) * 0.105
			var k1 := Vector3(x * 1.25, -0.30, 0.07)
			var k2 := Vector3(x * 1.35, -0.42, 0.24)
			b.append(FoeKit.stick(Vector3(x, -0.14, 0.02), k1, 0.052, 0.042, CLINKER, Vector3.ZERO, 7, SLAG))
			b.append(FoeKit.lump(k1, Vector3.ONE * 0.050, SLAG))
			b.append(FoeKit.stick(k1, k2, 0.042, 0.034, SLAG, Vector3.ZERO, 7, CLINKER))
			b.append(FoeKit.blade(k2, k2 + Vector3(0, 0.05, 0.17), 0.034, CLINKER, Color(0.75, 0.62, 0.52), Vector3.ZERO, Vector3.RIGHT, 0.030, 0.15))
		b.append(FoeKit.stick(Vector3(-sx * 0.15, -0.05, 0.06), Vector3(-sx * 0.24, -0.20, 0.22), 0.05, 0.034, CLINKER, Vector3(-sx * 0.03, 0, 0), 7, SLAG))
		return b, 0.3), _slag)
	_arms.append([up, low, hand])


# ---------------------------------------------------------------- how it burns

func perish() -> void:
	_down = 0.0
	dying = true
	host = null
	add_to_group("falling")


func look(delta: float) -> void:
	if _down >= 0.0:
		_go_out(delta)
		return
	var w := host as ForgeBoss
	if w == null or not is_instance_valid(w):
		return
	var state: String = w.state
	var awake: bool = state != "sleep"
	_up = move_toward(_up, 1.0 if awake else 0.0, delta / 1.3)
	var up: float = smoothstep(0.0, 1.0, _up)
	if w.hp < _wounds and _wounds != 99:
		flash = 1.0
		if w.hp in [6, 5, 4, 3, 2, 1]:
			_start = 1.0
		var her := get_tree().get_first_node_in_group("player") as Node3D
		shed(w.hp, (global_position - her.global_position) if her != null else Vector3.BACK)
	elif w.hp > _wounds:
		for e: Array in _plates:       # it has slept, and is whole again
			(e[0] as Node3D).visible = true
	_wounds = w.hp
	_start = maxf(0.0, _start - delta * 0.8)
	var hurt: float = 1.0 - float(w.hp) / ForgeBoss.MAX_HP
	var her2 := get_tree().get_first_node_in_group("player") as Node3D
	var to: Vector3 = (her2.global_position - global_position) if her2 != null else Vector3.BACK
	to.y = 0.0
	var yaw: float = atan2(to.x, to.z)
	_look_ = lerp_angle(_look_, yaw, 1.0 - exp(-(3.4 if state != "spent" else 0.6) * delta))
	var tall := 1.0 + 0.04 * sin(t * 2.3)
	var wide := 1.0
	var lean := 0.10 + 0.05 * sin(t * 1.4)
	var bite := 0.08 + 0.05 * sin(t * 2.2)
	var lids := 1.0
	var power: float = 1.0 + 0.25 * hurt
	var blue := 0.0
	var nod := 0.10
	# its hands are on the bars, one high and one low, and it shifts its hold
	var side: Vector3 = Vector3(cos(_look_), 0, -sin(_look_))
	var ahead: Vector3 = Vector3(sin(_look_), 0, cos(_look_))
	var shift: float = sin(t * 0.8)
	var ha: Vector3 = _bar(ahead * 2.0 + side * (1.15 + 0.15 * shift)) + Vector3(0, 2.35 + 0.25 * shift, 0)
	var hb: Vector3 = _bar(ahead * 2.0 - side * (1.15 - 0.15 * shift)) + Vector3(0, 1.75 - 0.25 * shift, 0)
	want_hot = 1.0 + 0.3 * hurt
	match state:
		"idle":
			if w._gob < 0.42 and w._gob > 0.0:         # it is about to spit
				var k: float = 1.0 - w._gob / 0.42
				bite = 0.9 * k
				nod = -0.35 * k
				lean -= 0.14 * k
				power += 0.5 * k
			elif w._gob > 0.95:
				bite = 0.5
				lean += 0.16
				nod = 0.25
		"inhale":
			var k: float = clampf(1.0 - w._timer / 2.0, 0.0, 1.0)
			tall = 1.0 - 0.20 * sin(minf(k * 2.0, 1.0) * PI * 0.5) + 0.34 * smoothstep(0.6, 1.0, k)
			wide = 1.0 - 0.26 * smoothstep(0.0, 0.6, k) + 0.30 * smoothstep(0.75, 1.0, k)
			lean = -0.26 * k
			nod = -0.45 * k
			bite = 0.35 + 0.65 * k + 0.05 * sin(t * 40.0) * k
			power = 0.65 + 1.4 * smoothstep(0.55, 1.0, k)
			ha = side * (0.8 + 0.7 * k) + Vector3(0, 1.4 + 1.2 * k, 0) + ahead * 0.5
			hb = -side * (0.8 + 0.7 * k) + Vector3(0, 1.4 + 1.2 * k, 0) + ahead * 0.5
			want_hot = 1.0 + 0.9 * k
		"flood":
			tall = 1.06 + 0.05 * sin(t * 21.0)
			wide = 1.34
			lean = 0.05
			nod = -0.40
			bite = 1.05
			power = 1.5
			ha = side * 2.0 + Vector3(0, 2.95 + 0.15 * sin(t * 17.0), 0)
			hb = -side * 2.0 + Vector3(0, 2.95 + 0.15 * cos(t * 19.0), 0)
			want_hot = 2.0
		"spent":
			var pant: float = sin(t * 7.0)
			tall = 0.56 + 0.04 * pant
			wide = 1.16 - 0.05 * pant
			lean = 0.34
			nod = 0.28 + 0.05 * pant
			bite = 0.75 + 0.12 * pant
			lids = 0.45
			power = 0.55
			blue = 1.0
			ha = side * 0.95 + ahead * 0.95 + Vector3(0, 0.42, 0)
			hb = -side * 0.95 + ahead * 0.80 + Vector3(0, 0.42, 0)
			want_hot = 1.5
	if _start > 0.0:
		lean -= 0.4 * _start * sin(_start * 24.0)
		bite = maxf(bite, _start)
	# asleep: coals, and the mask lying on them with its eye shut
	tall = lerpf(0.13, tall, up)
	wide = lerpf(1.10, wide, up)
	lean = lerpf(0.0, lean, up)
	nod = lerpf(-1.15, nod, up)
	bite *= up
	lids *= smoothstep(0.55, 0.9, _up)
	power = lerpf(0.30, power, up)
	want_hot = lerpf(0.30, want_hot, up)
	ha = (side * 0.7 + ahead * 0.55 + Vector3(0, 0.36, 0)).lerp(ha, up)
	hb = (-side * 0.7 + ahead * 0.55 + Vector3(0, 0.36, 0)).lerp(hb, up)
	_burn(delta, 7.0 if state != "flood" else 16.0, tall, wide, lean, nod, bite, lids, power, blue, ha, hb)
	_embers.emitting = awake
	_embers.speed_scale = 0.8 + 0.5 * power


## The nearest place on the bars to a point.
func _bar(p: Vector3) -> Vector3:
	var big: float = maxf(absf(p.x), absf(p.z))
	return Vector3(p.x, 0, p.z) * (HALF / maxf(big, 0.01)) * 0.985


func _burn(delta: float, rate: float, tall: float, wide: float, lean: float, nod: float, bite: float, lids: float, power: float, blue: float, ha: Vector3, hb: Vector3) -> void:
	var q: float = 1.0 - exp(-rate * delta)
	_tall = lerpf(_tall, tall, q)
	_wide = lerpf(_wide, wide, q)
	_bend_ = lerpf(_bend_, lean, q)
	_blue = lerpf(_blue, blue, 1.0 - exp(-6.0 * delta))
	_rise.scale = Vector3(_wide, _tall, _wide)
	_rise.rotation = Vector3(_bend_, 0, 0.04 * sin(t * 1.9))
	_rise.transform.basis = Basis(Vector3.UP, _look_) * Basis.from_euler(Vector3(_bend_, 0, 0.04 * sin(t * 1.9))) * Basis.from_scale(Vector3(_wide, _tall, _wide))
	# (its face is not fire: it does not stretch)
	_neck.scale = Vector3(1.0 / _wide, 1.0 / maxf(0.13, _tall), 1.0 / _wide)
	_heart.scale = _neck.scale * (1.0 + 0.10 * sin(t * 6.0)) * (1.0 + 0.45 * _blue)
	_mask.rotation.x = lerpf(_mask.rotation.x, nod, q)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, bite * 0.75, 1.0 - exp(-14.0 * delta))
	var shut: float = 1.0 - lids * (0.0 if fmod(t, 5.3) < 0.09 else 1.0)
	_lid[0].rotation.x = lerpf(_lid[0].rotation.x, -1.15 * (1.0 - shut), 1.0 - exp(-20.0 * delta))
	_lid[1].rotation.x = lerpf(_lid[1].rotation.x, 1.15 * (1.0 - shut), 1.0 - exp(-20.0 * delta))
	_pupil.set_shader_parameter("emission", Color(4.0, 3.0, 1.1).lerp(Color(1.4, 2.6, 4.2), _blue) * lids)
	for e: Array in _tongues:
		var m: MeshInstance3D = e[0]
		var k: float = 0.86 + 0.24 * sin(t * 5.0 + float(e[3]) * 2.0)
		m.scale = Vector3(1.0, k * (0.75 + 0.35 * power), 1.0) * float(e[2])
	_body.set_shader_parameter("power", power)
	_body.set_shader_parameter("flash", flash)
	_body.set_shader_parameter("low", Color(0.86, 0.10, 0.01).lerp(Color(0.05, 0.10, 0.55), _blue))
	_body.set_shader_parameter("mid", Color(1.0, 0.42, 0.04).lerp(Color(0.12, 0.42, 1.0), _blue))
	_body.set_shader_parameter("high", Color(1.0, 0.88, 0.42).lerp(Color(0.70, 0.92, 1.0), _blue))
	_soul.set_shader_parameter("hot", Color(1.0, 0.30, 0.04).lerp(Color(0.15, 0.50, 1.0), _blue))
	_soul.set_shader_parameter("white", Color(1.0, 0.86, 0.45).lerp(Color(0.80, 0.96, 1.0), _blue))
	for m in stones:
		m.set_shader_parameter("heat_color", Color(1.0, 0.36, 0.07).lerp(Color(0.2, 0.55, 1.0), _blue))
	_glow.light_color = Color(1.0, 0.5, 0.15).lerp(Color(0.35, 0.6, 1.0), _blue)
	_glow.light_energy = (0.8 + 1.6 * power) * (0.92 + 0.08 * sin(t * 19.0)) * smoothstep(0.1, 0.5, _tall)
	_hand[0] = ease_to(_hand[0], ha, rate, delta)
	_hand[1] = ease_to(_hand[1], hb, rate, delta)
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var from: Vector3 = _rise.global_transform * Vector3(sx * 0.52, 1.62, 0.05)
		reach(_arms[i][0], _arms[i][1], from, global_transform * _hand[i], Basis(Vector3.UP, _look_) * Vector3(sx, 0.2, -0.6), 1.45, 1.52)
	for e: Array in _chains:
		var c: Node3D = e[0]
		var a: float = e[3]
		var hold: Vector3 = _rise.global_transform * (Basis(Vector3.UP, a - _look_) * Vector3(0, 0.72, 0.62))
		var far: Vector3 = global_position + (e[2] as Vector3)
		if _wounds <= int(e[1]):      # broken: it hangs off its corner of the cage
			c.global_transform = Transform3D(Basis(Vector3.RIGHT, 0.05 * sin(t * 1.7 + a)).scaled(Vector3(1, clampf((far.y - global_position.y) / 3.3, 0.12, 0.9), 1)), far)
		else:
			var d: Vector3 = far - hold
			var y: Vector3 = -d.normalized()
			var x: Vector3 = y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
			c.global_transform = Transform3D(Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3(1, d.length() / 3.27, 1)), hold)


## It goes out the way a held breath goes out: one rush at the bars, a gulp, another, less; and then the mask comes down.
func _go_out(delta: float) -> void:
	var was: float = _down
	_down += delta
	var s: float = _down
	var past := func(at_: float) -> bool: return was < at_ and s >= at_
	var gulp: float = absf(sin(s * 4.2)) * maxf(0.0, 1.0 - s / 3.0)
	var left: float = 1.0 - smoothstep(0.5, 3.0, s)
	var side: Vector3 = Vector3(cos(_look_), 0, -sin(_look_))
	var ahead: Vector3 = Vector3(sin(_look_), 0, cos(_look_))
	if past.call(0.02):
		Sfx.play("flare", 1.0, 0.5)
		FoeKit.puff_in(get_parent(), global_position + Vector3(0, 1.8, 0), Color(1.0, 0.55, 0.15), 60, 7.0, 0.3)
		_wounds = 0
	for k: float in [0.75, 1.5, 2.25]:
		if past.call(k):
			Sfx.play("flame", -4.0, 0.5 + 0.35 * k)
			FoeKit.puff_in(get_parent(), global_position + Vector3(0, 1.4, 0), Color(0.4, 0.38, 0.4), 16, 2.0, 0.4)
	want_hot = 1.6 * left
	var reach_: float = smoothstep(0.0, 0.3, s) * (1.0 - smoothstep(0.7, 2.6, s))
	var ha: Vector3 = (side * 0.6 + ahead * 0.6 + Vector3(0, 0.30, 0)).lerp(_bar(ahead * 2.0 + side * 0.9) + Vector3(0, 2.5, 0), reach_)
	var hb: Vector3 = (-side * 0.6 + ahead * 0.6 + Vector3(0, 0.30, 0)).lerp(_bar(ahead * 2.0 - side * 0.9) + Vector3(0, 2.2, 0), reach_)
	_burn(delta, 6.0, maxf(0.05, left * (0.9 + 0.5 * gulp)), 0.35 + 0.65 * left, 0.35 * reach_, -0.5 * reach_ - 1.2 * (1.0 - left), 0.9 * left, left, 0.35 + 1.1 * left * (0.6 + gulp), 0.0, ha, hb)
	_embers.emitting = s < 2.4
	for e: Array in _tongues:
		(e[0] as Node3D).visible = left > 0.06
	if past.call(3.0):
		shed(-1, Vector3.BACK)
		Sfx.play("stone", -4.0, 1.7)
		Sfx.play("ring", -10.0, 0.6)
	if s > 3.0:
		for e: Array in _arms:
			(e[0] as Node3D).visible = false
			(e[1] as Node3D).visible = false
	if s > 7.0:
		queue_free()
