class_name BossBody
extends Node3D
## What a great one looks like, kept apart from how it fights: its body is hung in the fighter and reads what that is doing
## (look()), and nothing the body does is ever felt by the fight. Tools they are all built with: slabs of carved shell, cut
## plates, chains, the four signs; legs that take real steps and arms that reach for real places; plates that come off.
##
## It goes on breathing while she reads a message (the fighter does not).

const G := 14.0

var host: Node3D                    # who it is the body of
var hot := 0.4                      # how much of the fire shows, now
var want_hot := 0.4
var flash := 0.0
var stones: Array[ShaderMaterial] = []
var cores: Array[ShaderMaterial] = []
var t := 0.0
var drift := Vector3.ZERO           # how it is moving, in its own terms, smoothed
var hung: Array = []                # what dangles: [node, how far it swings, angle, speed of it]
var legs: Array = []
var dying := false
var _plates: Array = []             # [node, mesh, material, gone below this many wounds]
var _rng := RandomNumberGenerator.new()
var _was_at := Vector3.INF
var _was_yaw := 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	delta = minf(delta, 0.05)
	t += delta
	flash = maxf(0.0, flash - delta * 6.0)
	hot = lerpf(hot, want_hot, 1.0 - exp(-7.0 * delta))
	for m in stones:
		m.set_shader_parameter("heat", hot)
		m.set_shader_parameter("flash", flash)
	for m in cores:
		m.set_shader_parameter("heat", hot)
		m.set_shader_parameter("flash", flash)
	if _was_at == Vector3.INF:
		_was_at = global_position
		_was_yaw = global_rotation.y
	var went: Vector3 = global_basis.inverse() * (global_position - _was_at) / maxf(delta, 0.001)
	if went.length() > 30.0:
		went = Vector3.ZERO
	drift = drift.lerp(went, 1.0 - exp(-8.0 * delta))
	var spun: float = wrapf(global_rotation.y - _was_yaw, -PI, PI) / maxf(delta, 0.001)
	_was_at = global_position
	_was_yaw = global_rotation.y
	look(delta)
	for h: Array in hung:
		_swing(h, delta, spun)


## How it stands this frame.
func look(_delta: float) -> void:
	pass


# ---------------------------------------------------------------- what it is made of

static var _skins: Array[WeakRef] = []


## These skins are dear to draw, so they follow the graphics setting: every material made with them is told here.
static func skin(m: ShaderMaterial) -> ShaderMaterial:
	m.set_shader_parameter("detail", Settings.graphics)
	_skins.append(weakref(m))
	return m


## The graphics setting has been changed (see Settings.apply_graphics).
static func retune() -> void:
	var kept: Array[WeakRef] = []
	for w in _skins:
		var m := w.get_ref() as ShaderMaterial
		if m != null:
			m.set_shader_parameter("detail", Settings.graphics)
			kept.append(w)
	_skins = kept

func stone(opts: Dictionary = {}, outline: float = 0.02) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/boss_stone.gdshader")
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	if outline > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://shaders/outline.gdshader")
		o.set_shader_parameter("width", outline)
		o.set_shader_parameter("color", opts.get("outline_color", Color(0.10, 0.04, 0.03)))
		m.next_pass = o
	stones.append(skin(m))
	return m


func core(opts: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/boss_core.gdshader")
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	cores.append(skin(m))
	return m


## A piece of shell standing round an upright axis: from angle a0 to a1 (0 is straight ahead), and from y0 to y1; `way(v)` is
## how far out it stands at each height (v 0 to 1), as Vector2(sideways, forward). Its rim stands proud, its edges are bitten,
## and `carve(u, v)` cuts into its face (metres, inwards).
static func slab(a0: float, a1: float, y0: float, y1: float, way: Callable, thick: float, seed_: int, carve: Callable = Callable(), ragged: float = 0.05, rim_: float = 0.035, nu: int = 0, nv: int = 0) -> ArrayMesh:
	if nu == 0:
		nu = 30 if carve.is_valid() else 14
		nv = 26 if carve.is_valid() else 12
	var noise := FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = 3.0
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var put := func(u: float, v: float, lift: float) -> Vector3:
		# the outline wanders, and has had pieces knocked out of it
		var j: float = maxf(0.0, 1.0 - minf(minf(u, 1.0 - u), minf(v, 1.0 - v)) * 4.0)
		var uu: float = u + noise.get_noise_2d(v * 2.0 + 9.0, u * 0.4) * ragged * j
		var vv: float = v + noise.get_noise_2d(u * 2.0 - 4.0, v * 0.4 + 3.0) * ragged * j
		var a: float = lerpf(a0, a1, uu)
		var r: Vector2 = way.call(clampf(vv, 0.0, 1.0))
		return Vector3(sin(a) * (r.x + lift), lerpf(y0, y1, vv), cos(a) * (r.y + lift))
	var right: bool = a1 > a0
	var sheet := func(n: int, m: int, face: bool) -> void:
		var base: int = verts.size()
		for i in m + 1:
			for k in n + 1:
				var u: float = float(k) / n
				var v: float = float(i) / m
				var lift: float = -thick
				var shade := 0.45
				if face:
					var edge: float = minf(minf(u, 1.0 - u) * absf(a1 - a0), minf(v, 1.0 - v) * absf(y1 - y0))
					var proud: float = smoothstep(0.0, 0.035, edge) - smoothstep(0.09, 0.13, edge)
					lift = rim_ * proud - thick * 0.35 * (1.0 - smoothstep(0.0, 0.04, edge))
					lift += noise.get_noise_2d(u * 1.7, v * 1.7 + 20.0) * 0.022
					shade = 0.92 + 0.22 * proud
					if carve.is_valid():
						var deep: float = float(carve.call(u, v)) * smoothstep(0.08, 0.14, edge)
						lift -= deep
						shade *= 1.0 - 0.62 * clampf(deep / 0.030, 0.0, 1.0)
				verts.append(put.call(u, v, lift))
				uvs.append(Vector2(u, v))
				cols.append(Color(shade, shade, shade))
		var w: int = n + 1
		for i in m:
			for k in n:
				var q: int = base + i * w + k
				if face == right:
					idx.append_array(PackedInt32Array([q, q + w, q + w + 1, q, q + w + 1, q + 1]))
				else:
					idx.append_array(PackedInt32Array([q, q + w + 1, q + w, q, q + 1, q + w + 1]))
	sheet.call(nu, nv, true)
	sheet.call(6, 5, false)
	# the walls between face and back, with corners of their own so that the edge stays an edge
	var ring_: Array[Vector2] = []
	for k in 12:
		ring_.append(Vector2(k / 12.0, 0.0))
	for i in 10:
		ring_.append(Vector2(1.0, i / 10.0))
	for k in 12:
		ring_.append(Vector2(1.0 - k / 12.0, 1.0))
	for i in 10:
		ring_.append(Vector2(0.0, 1.0 - i / 10.0))
	var b: int = verts.size()
	for p in ring_:
		verts.append(put.call(p.x, p.y, -thick * 0.30))
		verts.append(put.call(p.x, p.y, -thick))
		uvs.append(p)
		uvs.append(p)
		cols.append(Color(0.8, 0.8, 0.8))
		cols.append(Color(0.4, 0.4, 0.4))
	var n: int = ring_.size()
	for i in n:
		var o0: int = b + i * 2
		var o1: int = b + ((i + 1) % n) * 2
		if right:
			idx.append_array(PackedInt32Array([o0, o1, o0 + 1, o1, o1 + 1, o0 + 1]))
		else:
			idx.append_array(PackedInt32Array([o0, o0 + 1, o1, o1, o0 + 1, o1 + 1]))
	return MeshKit.build(verts, uvs, idx, cols)


## A plate cut out along an outline (going round anticlockwise as seen from in front, +Z), bevelled, its face a little domed.
static func cut(outline: PackedVector2Array, thick: float, bevel: float = 0.18, dome: float = 0.0) -> ArrayMesh:
	var mid := Vector2.ZERO
	for p in outline:
		mid += p
	mid /= outline.size()
	var n: int = outline.size()
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var top := -INF
	var low := INF
	for p in outline:
		top = maxf(top, p.y)
		low = minf(low, p.y)
	var add := func(p: Vector2, z: float) -> int:
		verts.append(Vector3(p.x, p.y, z))
		uvs.append(Vector2(0.5, (p.y - low) / maxf(0.001, top - low)))
		return verts.size() - 1
	var quad := func(a: Vector2, za: float, b_: Vector2, zb: float) -> void:
		for i in n:
			var i2: int = (i + 1) % n
			var p0: Vector2 = mid + (outline[i] - mid) * a.x
			var p1: Vector2 = mid + (outline[i2] - mid) * a.x
			var q0: Vector2 = mid + (outline[i] - mid) * b_.x
			var q1: Vector2 = mid + (outline[i2] - mid) * b_.x
			var v0: int = add.call(p0, za)
			var v1: int = add.call(p1, za)
			var v2: int = add.call(q1, zb)
			var v3: int = add.call(q0, zb)
			idx.append_array(PackedInt32Array([v0, v2, v1, v0, v3, v2]))
	var h: float = thick * 0.5
	quad.call(Vector2(1.0, 0), -h, Vector2(1.0, 0), h * 0.4)
	quad.call(Vector2(1.0, 0), h * 0.4, Vector2(1.0 - bevel, 0), h)
	for side in 2:
		var s: float = 1.0 - bevel if side == 0 else 1.0
		var z: float = h if side == 0 else -h
		var c: int = add.call(mid, z + (dome if side == 0 else 0.0))
		var first: int = verts.size()
		for p in outline:
			add.call(mid + (p - mid) * s, z)
		for i in n:
			if side == 0:
				idx.append_array(PackedInt32Array([c, first + (i + 1) % n, first + i]))
			else:
				idx.append_array(PackedInt32Array([c, first + i, first + (i + 1) % n]))
	return MeshKit.build(verts, uvs, idx)


## An outline drawn as a leaf or a feather or a flame: from the root at the origin up to (lean, long), `wide` across.
static func leaf(long: float, wide: float, lean: float = 0.0, belly: float = 0.35, n: int = 9) -> PackedVector2Array:
	var out := PackedVector2Array()
	var half := func(k: float) -> float:
		return wide * 0.5 * (pow(sin(PI * pow(k, log(0.5) / log(belly))), 0.75) * 0.9 + 0.22 * (1.0 - k))
	for i in n:                # up the right side
		var k: float = float(i) / n
		out.append(Vector2(lean * k * k + float(half.call(k)), long * k))
	out.append(Vector2(lean, long))
	for i in n:                # and down the left
		var k: float = 1.0 - float(i + 1) / n
		out.append(Vector2(lean * k * k - float(half.call(k)), long * k))
	return out


static func disc(r: float, n: int = 20, squash: float = 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a: float = TAU * i / n
		out.append(Vector2(cos(a) * r, sin(a) * r * squash))
	return out


## One of the four signs of the Sanctum, lying in the XY plane, about `s` high: pieces for FoeKit.shape.
static func sign_(id: String, at: Vector3, s: float, c: Color, turn: Vector3 = Vector3.ZERO) -> Array:
	var b: Array = []
	var way := Basis.from_euler(turn)
	var put := func(m: Mesh, p: Vector3, r: float = 0.0) -> void:
		b.append(FoeKit.bit(m, at + way * (p * s), Vector3(s, s, s), (way * Basis(Vector3.BACK, r)).get_euler(), c))
	match id:
		"ash":                 # a heap, and what is still coming down
			put.call(cut(PackedVector2Array([Vector2(-0.46, -0.40), Vector2(0.46, -0.40), Vector2(0.30, -0.16), Vector2(0.12, -0.02), Vector2(0.0, 0.04), Vector2(-0.12, -0.02), Vector2(-0.30, -0.16)]), 0.10), Vector3.ZERO)
			for p: Vector2 in [Vector2(-0.18, 0.18), Vector2(0.10, 0.28), Vector2(-0.03, 0.46), Vector2(0.24, 0.12)]:
				put.call(cut(disc(0.055, 8), 0.10), Vector3(p.x, p.y, 0))
		"egg":
			put.call(MeshKit.ring(0.33, 0.44, Vector2(0.05, 0.055), 28, 6), Vector3.ZERO)
			(b[-1] as Array)[1] = Transform3D(way * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * s), at)
			put.call(cut(disc(0.17, 16, 1.3), 0.10), Vector3(0, -0.04, 0))
		"wing":
			for i in 5:
				put.call(cut(leaf(0.86 - 0.11 * i, 0.17, 0.10), 0.09), Vector3(-0.34 + i * 0.05, -0.42 + 0.03 * i, 0.01 * i), 0.10 - 0.36 * i)
		"flame":
			put.call(cut(leaf(0.98, 0.50, 0.08, 0.30), 0.09), Vector3(0, -0.46, 0))
			put.call(cut(leaf(0.62, 0.26, -0.10, 0.32), 0.09), Vector3(0.24, -0.44, 0.02), -0.34)
			put.call(cut(leaf(0.55, 0.24, 0.10, 0.32), 0.09), Vector3(-0.24, -0.44, 0.02), 0.34)
	return b


## Links hanging straight down from the origin.
static func chain(links: int, size: float, c: Color) -> Array:
	var b: Array = []
	for i in links:
		b.append(FoeKit.bit(MeshKit.ring(size * 0.62, size, Vector2(size * 0.17, size * 0.17), 14, 6), Vector3(0, -size * 0.8 - i * size * 1.52, 0), Vector3.ONE, Vector3(PI * 0.5, PI * 0.5 * (i % 2), 0), c))
	return b


# ---------------------------------------------------------------- hanging, stepping, reaching

## Whatever hangs from here on swings: with its walk, with its turning, and on its own account.
func hang(n: Node3D, how: float = 1.0) -> void:
	hung.append([n, how, Vector2.ZERO, Vector2.ZERO, n.rotation])


func _swing(h: Array, delta: float, spun: float) -> void:
	var a: Vector2 = h[2]
	var v: Vector2 = h[3]
	var want := Vector2(clampf(drift.z * 0.16, -0.8, 0.8), clampf(-drift.x * 0.16 + spun * 0.14, -0.8, 0.8)) * float(h[1])
	want += Vector2(sin(t * 1.3 + hash(h[0]) % 7), cos(t * 1.1 + hash(h[0]) % 5)) * 0.025
	v += (want - a) * 46.0 * delta
	v *= exp(-3.2 * delta)
	a += v * delta
	h[2] = a
	h[3] = v
	(h[0] as Node3D).rotation = (h[4] as Vector3) + Vector3(a.x, 0, a.y)


## A leg: `thigh` and `shin` are nodes whose meshes hang down their own -Y, `long` and `short` metres of them; `foot` stands on
## the floor. `hip` and `rest` are where they belong, in the body's own space.
func leg(thigh: Node3D, shin: Node3D, foot: Node3D, hip_of: Node3D, hip: Vector3, rest: Vector3, long: float, short: float) -> void:
	for n: Node3D in [thigh, shin, foot]:
		n.top_level = true
	legs.append({"thigh": thigh, "shin": shin, "foot": foot, "of": hip_of, "hip": hip, "rest": rest, "a": long, "b": short, "at": Vector3.INF, "yaw": 0.0, "from": Vector3.ZERO, "to": Vector3.ZERO, "k": 1.0, "yaw0": 0.0})


## Sets every foot down where it was, and lifts it when it has been left too far behind. Returns how hard a foot has just landed.
func step(delta: float, stride: float = 0.42, quick: float = 0.36, high: float = 0.34) -> float:
	var down := 0.0
	var yaw: float = global_rotation.y
	var busy := false
	for l: Dictionary in legs:
		busy = busy or float(l["k"]) < 1.0
	for l: Dictionary in legs:
		var home: Vector3 = global_transform * (l["rest"] as Vector3)
		if l["at"] == Vector3.INF or (l["at"] as Vector3).distance_to(home) > 2.5:
			l["at"] = home
			l["yaw"] = yaw
			l["k"] = 1.0
		if float(l["k"]) >= 1.0:
			var off: Vector3 = home + global_basis * Vector3(drift.x, 0, drift.z) * 0.16 - (l["at"] as Vector3)
			off.y = 0.0
			if not busy and (off.length() > stride or absf(wrapf(yaw - float(l["yaw"]), -PI, PI)) > 0.55):
				l["from"] = l["at"]
				l["to"] = (l["at"] as Vector3) + off * 1.55
				l["yaw0"] = l["yaw"]
				l["k"] = 0.0
				busy = true
		else:
			var k: float = minf(1.0, float(l["k"]) + delta / quick)
			l["k"] = k
			var s: float = smoothstep(0.0, 1.0, k)
			var p: Vector3 = (l["from"] as Vector3).lerp(l["to"], s)
			p.y = lerpf((l["from"] as Vector3).y, global_position.y, s) + sin(k * PI) * high
			l["at"] = p
			l["yaw"] = lerp_angle(l["yaw0"], yaw, s)
			if k >= 1.0:
				down = 1.0
		_plant(l)
	return down


func _plant(l: Dictionary) -> void:
	var foot: Node3D = l["foot"]
	var lift: float = sin(float(l["k"]) * PI) * 0.35 if float(l["k"]) < 1.0 else 0.0
	var way := Basis(Vector3.UP, float(l["yaw"])) * Basis(Vector3.RIGHT, lift)
	foot.global_transform = Transform3D(way.scaled(global_basis.get_scale()), l["at"])
	var hip: Vector3 = (l["of"] as Node3D).global_transform * (l["hip"] as Vector3)
	reach(l["thigh"], l["shin"], hip, foot.global_transform * Vector3(0, 0.26, -0.02), global_basis.z * 1.0 + global_basis.x * signf((l["hip"] as Vector3).x) * 0.35, l["a"], l["b"])


## Two bones from a to b, bending towards `bow`. Their meshes hang down their own -Y, faces towards `bow`.
func reach(upper: Node3D, lower: Node3D, a: Vector3, b: Vector3, bow: Vector3, long: float, short: float) -> void:
	var s: float = global_basis.get_scale().y
	long *= s
	short *= s
	var d: Vector3 = b - a
	var far: float = clampf(d.length(), absf(long - short) + 0.01, long + short - 0.004)
	var dir: Vector3 = d.normalized() if d.length() > 0.001 else Vector3.DOWN
	var out: Vector3 = (bow - dir * bow.dot(dir)).normalized()
	var x: float = (long * long - short * short + far * far) / (2.0 * far)
	var knee: Vector3 = a + dir * x + out * sqrt(maxf(0.0, long * long - x * x))
	var end: Vector3 = a + dir * far
	upper.global_transform = Transform3D(_hang_from(a, knee, out).scaled(Vector3.ONE * s), a)
	lower.global_transform = Transform3D(_hang_from(knee, end, out).scaled(Vector3.ONE * s), knee)


static func _hang_from(a: Vector3, b: Vector3, face: Vector3) -> Basis:
	var y: Vector3 = (a - b).normalized()
	var x: Vector3 = y.cross(face).normalized()
	return Basis(x, y, x.cross(y))


# ---------------------------------------------------------------- rings that run across a floor

## Tongues of fire, or curls of water, standing along a ring as it runs. (It is still the ring that is felt, not they.)
static func crest(mat: Material, kind: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = WorldProps.mesh("crest_" + kind, func() -> Mesh:
		if kind == "curl":
			return MeshKit.tube(MeshKit.bezier(Vector3(-0.10, 0, 0), Vector3(-0.04, 0.24, 0.0), Vector3(0.05, 0.42, 0.0), Vector3(0.24, 0.30, 0), 8), MeshKit.taper(9, Vector2(0.10, 0.09), Vector2(0.09, 0.07), 0.2), 7, Vector3.BACK)
		return MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.05, 0.16, 0.0), Vector3(-0.05, 0.36, 0.02), Vector3(0.03, 0.56, 0), 7), MeshKit.taper(8, Vector2(0.10, 0.07), Vector2(0.14, 0.09), 0.3), 6))
	mm.instance_count = 72
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.top_level = true
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-18, -1, -18), Vector3(36, 4, 36))
	n.set_meta("lean", 0.0 if kind == "curl" else 0.45)
	return n


static func run_crest(n: MultiMeshInstance3D, r: float, far: float = 15.0) -> void:
	var mm: MultiMesh = n.multimesh
	var lean: float = n.get_meta("lean")
	for i in mm.instance_count:
		var a: float = TAU * i / mm.instance_count
		var tall: float = (1.05 + 0.7 * absf(sin(i * 2.4 + r * 3.1))) * smoothstep(far, far * 0.73, r)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3(1.5 + r * 0.05, maxf(0.01, tall), 1.3 + r * 0.16)), Vector3(cos(a) * r, 0.0, sin(a) * r)))


# ---------------------------------------------------------------- coming apart

## A piece that comes off when it has no more than `left` wounds in it. (Its mesh is made round its own middle, `at`.)
func plate(parent: Node3D, m: Mesh, mat: Material, at: Vector3, left: int, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var n: MeshInstance3D = FoeKit.part(parent, m, mat, at, Vector3.ONE, rot)
	_plates.append([n, m, mat, left])
	return n


## Lets go of everything that should be gone by now. Returns how many pieces fell.
func shed(left: int, push: Vector3) -> int:
	var n := 0
	for e: Array in _plates:
		var p: MeshInstance3D = e[0]
		if p.visible and left <= int(e[3]):
			p.visible = false
			n += 1
			throw_off(p, e[1], e[2], push)
	return n


func throw_off(p: Node3D, m: Mesh, mat: Material, push: Vector3) -> void:
	var where: Node = host.get_parent() if host != null and is_instance_valid(host) else get_parent()
	if where == null:
		return
	var from: Vector3 = p.global_position - push.normalized()
	WorldBreak.burst(where, p.global_position, p.global_basis, [[m, Vector3.ZERO]], mat, from, Color(0.5, 0.42, 0.38), {"speed": 2.6, "up": 3.2, "rest": 0.22, "hold": 2.6, "low": 0.10, "floor": global_position.y - p.global_position.y, "dust": 1.0})
	Sfx.play("stone", -4.0, 1.9)
	FoeKit.puff_in(where, p.global_position, Color(1.0, 0.6, 0.25), 14, 3.6, 0.12)


## Runs a point (in a frame that only turns, not leans) from where it is to where it should be.
static func ease_to(a: Vector3, b: Vector3, rate: float, delta: float) -> Vector3:
	return a.lerp(b, 1.0 - exp(-rate * delta))
