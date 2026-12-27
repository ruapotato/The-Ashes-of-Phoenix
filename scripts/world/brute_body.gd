class_name BruteBody
extends BossBody
## THE CINDER BRUTE, to look at. "A heap of slag unfolds, and keeps unfolding": a great squat toad of a thing, all jaw. It is
## clinker outside, in scales that ride over one another when it moves, and a furnace behind its teeth. Three chimneys have
## grown out of its back. It gets about on its knuckles. Before it jumps it sinks right down (so does a kettle).
##
## (It is made of plain parts, none of them loose from it, so that it can be thrown about when it is beaten.)

const CLINK := Color(0.32, 0.21, 0.18)
const ASH := Color(0.56, 0.48, 0.44)
const COAL := Color(0.12, 0.09, 0.10)
const TOOTH := Color(0.80, 0.66, 0.50)

var _trunk: Node3D
var _jaw: Node3D
var _arms: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _stacks: Array[Node3D] = []
var _rock: ShaderMaterial
var _lit: ShaderMaterial
var _eyes: ShaderMaterial
var _light: OmniLight3D
var _squash := 0.0
var _squash_v := 0.0
var _was_floor := true
var _bite := 0.0
var _wounds := -1
var _first := 7


func _init() -> void:
	super()
	_rock = stone({"cracks": 0.70, "crack_scale": 1.9, "chips": 0.40, "grain": 0.42, "bands": 0.0, "grime_amount": 0.4}, 0.020)
	_lit = core({"scale": 3.4, "speed": 0.8})
	_eyes = Mats.toon(Color(1.0, 0.85, 0.3), {"emission": Color(3.2, 1.6, 0.25), "outline": 0.0})
	_trunk = FoeKit.pivot(self, Vector3(0, 0.95, 0))
	FoeKit.part(_trunk, FoeKit.shape("brute_core", func() -> Array: return [FoeKit.lump(Vector3(0, -0.04, -0.02), Vector3(0.78, 0.62, 0.72), Color.WHITE, Color(-1, 0, 0), 0.05)], 0.0), _lit)
	# scales of clinker, from the tail up over the back to the brow, each row lying on the one behind
	FoeKit.part(_trunk, FoeKit.shape("brute_scales", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 21
		var b: Array = []
		for row in 7:
			var v: float = row / 6.0
			var pitch: float = lerpf(-0.35, 2.55, v)          # round from behind to over the eyes
			var n: int = [5, 7, 8, 8, 8, 7, 5][row]
			for i in n:
				var a: float = (float(i) / (n - 1) - 0.5) * lerpf(2.5, 2.9, sin(v * PI))
				var dir: Vector3 = Basis(Vector3.BACK, -a) * Vector3(0, sin(pitch), -cos(pitch))
				if row > 0 and row < 6:
					dir = Vector3(sin(a) * 1.0, cos(a) * sin(pitch), -cos(pitch)).normalized()
				var at: Vector3 = dir * Vector3(0.90, 0.72, 0.84)
				if at.z > 0.35 and at.y < 0.22:
					continue                 # that is where the mouth is
				var s: float = g.randf_range(0.24, 0.34)
				var face := Basis.looking_at(-dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.BACK)
				b.append(FoeKit.bit(MeshKit.blob(300 + row * 9 + i, 0.30, 1.7), at, Vector3(s * 1.15, s * 0.95, 0.13), (face * Basis(Vector3.RIGHT, 0.22) * Basis(Vector3.BACK, g.randf_range(-0.4, 0.4))).get_euler(), CLINK if (row + i) % 3 else COAL, ASH if (row + i) % 4 == 0 else CLINK))
		# the belly, and a sagging chin of slag that ran and set
		b.append(FoeKit.bit(MeshKit.blob(41, 0.20, 1.5), Vector3(0, -0.34, -0.10), Vector3(0.84, 0.42, 0.74), Vector3.ZERO, COAL, CLINK))
		return b, 0.3), _rock)
	# loose ones, which it loses
	for e: Array in [[Vector3(0.62, 0.62, 0.10), 5, 0.7], [Vector3(-0.50, 0.70, -0.30), 4, -0.5], [Vector3(-0.78, 0.32, 0.28), 2, -1.1], [Vector3(0.44, 0.68, -0.48), 1, 0.4]]:
		plate(_trunk, FoeKit.shape("brute_loose%d" % int(e[1]), func() -> Array: return [FoeKit.bit(MeshKit.blob(380 + int(e[1]), 0.34, 1.6), Vector3.ZERO, Vector3(0.36, 0.17, 0.33), Vector3.ZERO, CLINK, ASH)], 0.3), _rock, e[0], int(e[1]), Vector3(-0.25, 0, -float(e[2])))
	# the face: a brow like a lintel, two small eyes far apart under it, nostrils
	FoeKit.part(_trunk, FoeKit.shape("brute_brow", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(-0.72, 0.34, 0.42), Vector3(-0.40, 0.42, 0.72), Vector3(0, 0.36, 0.84), Vector3(0.40, 0.42, 0.72), Vector3(0.72, 0.34, 0.42)]), [Vector2(0.10, 0.10), Vector2(0.17, 0.14), Vector2(0.15, 0.13), Vector2(0.17, 0.14), Vector2(0.10, 0.10)], 11, Vector3.UP), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, CLINK, ASH)]
		for sx: float in [1.0, -1.0]:
			b.append(FoeKit.bit(BossBody.cut(BossBody.leaf(0.46, 0.24, sx * 0.10, 0.35), 0.17, 0.35, 0.05), Vector3(sx * 0.52, 0.44, 0.52), Vector3.ONE, Vector3(-0.5, 0, -sx * 0.55), COAL, ASH))
			b.append(FoeKit.lump(Vector3(sx * 0.11, 0.20, 0.83), Vector3(0.10, 0.075, 0.07), CLINK, COAL, 0.10, 6))
			b.append(FoeKit.lump(Vector3(sx * 0.12, 0.195, 0.885), Vector3(0.040, 0.030, 0.02), Color(0.03, 0.02, 0.02)))
			b.append(FoeKit.lump(Vector3(sx * 0.45, 0.24, 0.70), Vector3(0.15, 0.13, 0.08), Color(0.04, 0.03, 0.03)))
		# the upper jaw, and what stands in it
		b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(-0.78, 0.06, 0.22), Vector3(-0.52, 0.06, 0.66), Vector3(0, 0.07, 0.82), Vector3(0.52, 0.06, 0.66), Vector3(0.78, 0.06, 0.22)]), [Vector2(0.10, 0.12), Vector2(0.115, 0.13), Vector2(0.12, 0.14), Vector2(0.115, 0.13), Vector2(0.10, 0.12)], 10, Vector3.UP), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, CLINK, CLINK))
		for i in 9:
			var a: float = (i - 4) * 0.27
			b.append(FoeKit.bit(BossBody.cut(BossBody.leaf(0.17 + 0.09 * (i % 2), 0.115, 0.0, 0.25), 0.09, 0.4), Vector3(sin(a) * 0.76, 0.03, cos(a) * 0.80), Vector3.ONE, Vector3(0, a, PI), TOOTH.darkened(0.3), TOOTH))
		return b, 0.3), _rock)
	for sx: float in [1.0, -1.0]:
		FoeKit.part(_trunk, WorldProps.ball(), _eyes, Vector3(sx * 0.45, 0.235, 0.755), Vector3(0.125, 0.088, 0.045), Vector3(0, sx * 0.4, -sx * 0.25))
	_jaw = FoeKit.pivot(_trunk, Vector3(0, -0.06, -0.02))
	FoeKit.part(_jaw, FoeKit.shape("brute_tongue", func() -> Array: return [FoeKit.lump(Vector3(0, -0.10, 0.40), Vector3(0.50, 0.13, 0.36), Color.WHITE)], 0.0), _lit)
	FoeKit.part(_jaw, FoeKit.shape("brute_jaw", func() -> Array:
		var b: Array = [FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(-0.80, -0.06, 0.12), Vector3(-0.60, -0.20, 0.64), Vector3(0, -0.24, 0.92), Vector3(0.60, -0.20, 0.64), Vector3(0.80, -0.06, 0.12)]), [Vector2(0.12, 0.12), Vector2(0.18, 0.17), Vector2(0.21, 0.19), Vector2(0.18, 0.17), Vector2(0.12, 0.12)], 11, Vector3.UP), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, CLINK, CLINK)]
		b.append(FoeKit.bit(MeshKit.blob(43, 0.22, 1.6), Vector3(0, -0.32, 0.36), Vector3(0.62, 0.20, 0.52), Vector3.ZERO, COAL, CLINK))
		for i in 8:
			var a: float = (i - 3.5) * 0.29
			var tusk: bool = i == 1 or i == 6
			b.append(FoeKit.bit(BossBody.cut(BossBody.leaf(0.44 if tusk else 0.20 + 0.05 * (i % 2), 0.17 if tusk else 0.12, 0.05 * signf(a) if tusk else 0.0, 0.25), 0.10, 0.4), Vector3(sin(a) * 0.80, -0.14, cos(a) * 0.86), Vector3.ONE, Vector3(-0.10, a, 0), TOOTH.darkened(0.35), TOOTH))
		for i in 5:       # slag that ran down off its chin
			var x: float = (i - 2) * 0.17
			b.append(FoeKit.blade(Vector3(x, -0.34, 0.88 - 0.06 * absf(i - 2.0)), Vector3(x * 1.05, -0.60 - 0.09 * (i % 2), 0.80), 0.055, CLINK, COAL, Vector3(0, 0, 0.05), Vector3.RIGHT, 0.045, 0.35))
		return b, 0.3), _rock)
	# chimneys
	var fm: ShaderMaterial = Mats.flame(Color(1.0, 0.28, 0.03), Color(1.0, 0.88, 0.35), 2.2, 0.0)
	fm.set_shader_parameter("fire", 2.0)
	for i in 3:
		var st: Node3D = FoeKit.pivot(_trunk, [Vector3(0.02, 0.62, -0.18), Vector3(0.40, 0.50, -0.42), Vector3(-0.38, 0.48, -0.48)][i])
		st.rotation = [Vector3(-0.25, 0, 0.0), Vector3(-0.45, 0, -0.40), Vector3(-0.50, 0, 0.42)][i]
		var tall: float = [0.52, 0.38, 0.42][i]
		FoeKit.part(st, FoeKit.shape("brute_stack%d" % i, func() -> Array:
			var b: Array = [FoeKit.bit(MeshKit.column([[-0.12, 0.25, 0.25], [0.05, 0.20, 0.20], [tall * 0.55, 0.155, 0.155], [tall * 0.90, 0.17, 0.17], [tall, 0.15, 0.15], [tall - 0.05, 0.10, 0.10]], 10, true, false), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, CLINK, COAL)]
			for k in 4:
				var a: float = TAU * k / 4.0 + i
				b.append(FoeKit.bit(MeshKit.blob(400 + k + i * 4, 0.32, 1.8), Vector3(cos(a) * 0.19, 0.06 + 0.10 * k, sin(a) * 0.19), Vector3(0.12, 0.10, 0.10), Vector3(0, a, 0), COAL, ASH))
			return b, 0.3), _rock)
		for k in 2:
			var f: MeshInstance3D = FoeKit.part(st, WorldProps.mesh("brute_flame", func() -> Mesh: return MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.05, 0.18, 0.02), Vector3(-0.06, 0.38, 0.0), Vector3(0.03, 0.60, -0.04), 9), MeshKit.taper(10, Vector2(0.08, 0.08), Vector2(0.12, 0.12), 0.3), 7)), fm, Vector3(0.03 * (k * 2 - 1), tall - 0.10, 0), Vector3.ONE * (1.0 - 0.25 * k), Vector3(0, k * 2.0, 0))
			f.set_instance_shader_parameter("fire_phase", i * 2.0 + k)
		_stacks.append(st)
	for sx: float in [1.0, -1.0]:
		var arm: Node3D = FoeKit.pivot(self, Vector3(sx * 0.80, 0.98, 0.22))
		FoeKit.part(arm, FoeKit.shape("brute_arm%d" % int(sx), func() -> Array:
			var elbow := Vector3(sx * 0.32, -0.36, -0.10)
			var fist := Vector3(sx * 0.22, -0.80, 0.24)
			var b: Array = [FoeKit.bit(MeshKit.blob(51, 0.26, 1.6), Vector3(sx * 0.06, 0.02, 0), Vector3(0.30, 0.28, 0.30), Vector3.ZERO, CLINK, ASH)]
			b.append(FoeKit.stick(Vector3.ZERO, elbow, 0.17, 0.16, COAL, Vector3(sx * 0.05, 0, 0), 9, CLINK))
			b.append(FoeKit.bit(MeshKit.blob(52, 0.26, 1.7), elbow, Vector3(0.20, 0.20, 0.20), Vector3.ZERO, CLINK, ASH))
			b.append(FoeKit.stick(elbow, fist, 0.17, 0.21, CLINK, Vector3.ZERO, 9, COAL))
			b.append(FoeKit.bit(MeshKit.blob(53, 0.20, 1.6), fist, Vector3(0.27, 0.19, 0.25), Vector3.ZERO, COAL, CLINK))
			for f in 3:
				b.append(FoeKit.bit(MeshKit.blob(54 + f, 0.24, 1.7), fist + Vector3((f - 1) * 0.16, -0.05, 0.20), Vector3(0.095, 0.10, 0.13), Vector3.ZERO, CLINK, ASH))
			return b, 0.3), _rock)
		_arms.append(arm)
		var foot: Node3D = FoeKit.pivot(self, Vector3(sx * 0.46, 0.40, -0.30))
		FoeKit.part(foot, FoeKit.shape("brute_foot%d" % int(sx), func() -> Array:
			var b: Array = [FoeKit.bit(MeshKit.blob(57, 0.22, 1.5), Vector3(sx * 0.10, 0.0, 0.0), Vector3(0.32, 0.30, 0.34), Vector3.ZERO, COAL, CLINK), FoeKit.bit(MeshKit.blob(58, 0.18, 1.5), Vector3(sx * 0.16, -0.28, 0.14), Vector3(0.25, 0.12, 0.34), Vector3.ZERO, CLINK, ASH)]
			for f in 3:
				b.append(FoeKit.blade(Vector3(sx * 0.16 + (f - 1) * 0.13, -0.30, 0.38), Vector3(sx * 0.18 + (f - 1) * 0.17, -0.385, 0.60), 0.055, COAL, TOOTH, Vector3(0, 0.04, 0), Vector3.RIGHT, 0.05, 0.25))
			return b, 0.3), _rock)
		_feet.append(foot)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.48, 0.14)
	_light.omni_range = 4.5
	_light.position = Vector3(0, 0.75, 1.1)
	add_child(_light)


func look(delta: float) -> void:
	var c: Cinderling = host as Cinderling if is_instance_valid(host) else null
	if c == null or c.is_queued_for_deletion():
		want_hot = 0.0                 # beaten: it is being thrown about, and it is going out
		_eyes.set_shader_parameter("emission", Color(3.2, 1.6, 0.25) * clampf(hot - 0.3, 0.0, 1.0))
		_light.light_energy = hot * 0.6
		return
	var s: float = c.size / 2.4
	scale = Vector3.ONE * s
	if _wounds < 0:
		_first = maxi(1, c.hp)
		_wounds = c.hp
	if c.hp < _wounds:
		flash = 1.0
		_wounds = c.hp
		_squash_v = -7.0
		var by := get_tree().get_first_node_in_group("player") as Node3D
		shed(c.hp, (global_position - by.global_position) if by != null else Vector3.BACK)
	var floor_: bool = c.is_on_floor()
	if floor_ and not _was_floor:
		_squash_v = -9.0
		FoeKit.puff_in(c.get_parent(), global_position + Vector3(0, 0.1, 0), Color(0.5, 0.45, 0.42), 14, 3.4, 0.26)
		Sfx.play("stone", -9.0, 1.9)
	_was_floor = floor_
	# springs, like anything heavy that lands
	_squash_v += (-_squash * 150.0 - _squash_v * 11.0) * delta
	_squash += _squash_v * delta
	var crouch := 0.0
	var up := 0.0
	if floor_:
		crouch = smoothstep(0.45, 0.05, c._hop)
	else:
		up = clampf(c.velocity.y * 0.10, -1.0, 1.0)
	_bite = maxf(_bite - delta * 3.2, 0.0)
	if c._bite > 0.45:
		_bite = 1.0
	var her := get_tree().get_first_node_in_group("player") as Node3D
	var near: float = 1.0 - smoothstep(2.0, 5.0, her.global_position.distance_to(global_position)) if her != null else 0.0
	var breath: float = sin(t * 2.6)
	var hurt: float = 1.0 - float(c.hp) / _first
	want_hot = 0.55 + 0.45 * hurt + 0.8 * crouch + 0.4 * absf(up) + 0.06 * breath
	var press: float = _squash * 0.55 + up * 0.10 - crouch * 0.16
	_trunk.position = Vector3(0, 0.95 + press * 0.9 + 0.02 * breath, 0.05 * crouch)
	_trunk.scale = Vector3(1.0 - press * 0.45, 1.0 + press, 1.0 - press * 0.45) + Vector3(0.012, -0.010, 0.012) * breath
	_trunk.rotation.x = lerpf(_trunk.rotation.x, 0.14 * crouch - 0.34 * maxf(0.0, up) + 0.30 * maxf(0.0, -up), 1.0 - exp(-12.0 * delta))
	var gape: float = 0.20 + 0.05 * breath + 0.38 * near * (1.0 - crouch) + 0.62 * maxf(0.0, -up)
	if _bite > 0.0:
		gape = 0.9 * _bite * _bite
	_jaw.rotation.x = lerpf(_jaw.rotation.x, gape, 1.0 - exp(-18.0 * delta))
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		_arms[i].position.y = 0.98 + press * 0.7
		_arms[i].rotation = _arms[i].rotation.lerp(Vector3(-0.9 * maxf(0.0, up) - 1.5 * maxf(0.0, -up) + 0.28 * crouch, 0, sx * (0.35 * absf(up) + 0.25 * crouch)), 1.0 - exp(-13.0 * delta))
		_feet[i].rotation.x = lerpf(_feet[i].rotation.x, 0.85 * maxf(0.0, up) - 0.4 * maxf(0.0, -up), 1.0 - exp(-13.0 * delta))
	for i in 3:
		var k: float = 0.75 + 0.5 * hurt + 0.9 * crouch + 0.10 * sin(t * 9.0 + i)
		for f: Node in _stacks[i].get_children():
			if (f as MeshInstance3D).material_override != _rock:
				(f as Node3D).scale = Vector3(0.9, k, 0.9)
	_eyes.set_shader_parameter("emission", Color(3.2, 1.6, 0.25) * (0.0 if fmod(t, 3.7) < 0.10 else 1.0))
	_light.light_energy = 0.5 + 0.9 * hot + 0.6 * _jaw.rotation.x
