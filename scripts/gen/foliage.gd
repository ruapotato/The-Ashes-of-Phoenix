class_name Foliage
extends RefCounted
## Leaves. A crown, a bush or a hedge is a lumpy dark mass with a few hundred real blades standing on it, so that it has
## a broken edge, dark gaps, and leaves with the outline of a leaf. No textures, nothing see-through, no outline pass:
## each blade is a small fan of triangles with the ink drawn on it (shaders/leaves.gdshader).
##
## `clump` fills the same ball that MeshKit.blob does (radius 1, lower half flattened), so either stands in for the other
## and the colliders fit both. `leaf` is a blade's length in those units: a clump made for a big crown wants a smaller one.

const BROAD := 0         # an oval blade: oak, beech, bushes
const LOBED := 1         # three points, like the leaves under the Roost
const WILLOW := 2        # long strings that hang
const BLOSSOM := 3       # round petals among a few leaves
const NEEDLE := 4        # sprays of a pine
const KITE := 5          # four corners only: for crowns far off

## Rim of each blade, (how far along, how far to the side); the other side is its mirror.
const RIMS: Array = [
	[Vector2(0, 0), Vector2(0.20, 0.84), Vector2(0.50, 1.0), Vector2(0.80, 0.55), Vector2(1, 0)],
	[Vector2(0, 0), Vector2(0.10, 0.62), Vector2(0.50, 1.0), Vector2(0.50, 0.46), Vector2(0.74, 0.44), Vector2(1, 0)],
	[Vector2(0, 0), Vector2(0.22, 1.0), Vector2(0.30, 0.35), Vector2(0.52, 1.0), Vector2(0.60, 0.35), Vector2(1, 0)],
	[Vector2(0, 0), Vector2(0.25, 0.95), Vector2(0.85, 0.85), Vector2(0.92, 0)],
	[Vector2(0, 0.10), Vector2(0.28, 0.95), Vector2(0.30, 0.45), Vector2(0.52, 1.0), Vector2(0.53, 0.42), Vector2(0.76, 0.72), Vector2(0.77, 0.28), Vector2(1, 0)],
	[Vector2(0, 0), Vector2(0.42, 1.0), Vector2(1, 0)],
]
const WIDE: Array[float] = [0.30, 0.50, 0.085, 0.42, 0.165, 0.36]      # half a blade's width, for a length of 1

static var _made: Dictionary = {}


## Blades gathered here become one mesh.
class Sheaf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()

	## One blade: held at `root`, running `along`, its face toward `face`; `glow` is the way the crown faces there.
	func blade(kind: int, root: Vector3, along: Vector3, face: Vector3, length: float, glow: Vector3, col: Color, droop: float = 0.18) -> void:
		var rim: Array = Foliage.RIMS[kind]
		var side: Vector3 = along.cross(face).normalized()
		face = side.cross(along).normalized()
		var w: float = Foliage.WIDE[kind] * length
		var at: int = v.size()
		var pale := Color(col.r, col.g, col.b, 1.0)
		var dim := Color(col.r * 0.80, col.g * 0.84, col.b * 0.86, 1.0)
		var last: int = rim.size() - 1
		var hump: float = length * 0.07
		_put(root + along * length * 0.46 + face * hump - Vector3(0, droop * length * 0.21, 0), glow, Vector2(0, 0.46), pale)
		for k in rim.size():
			var q: Vector2 = rim[k]
			_put(root + along * length * q.x + side * w * q.y - Vector3(0, droop * length * q.x * q.x, 0), glow, Vector2(1, q.x), pale)
		for k in range(last - 1, 0, -1):
			var q: Vector2 = rim[k]
			_put(root + along * length * q.x - side * w * q.y - Vector3(0, droop * length * q.x * q.x, 0), glow, Vector2(1, q.x), dim)
		var rounds: int = v.size() - at - 1
		for k in rounds:
			idx.append(at)
			idx.append(at + 1 + k)
			idx.append(at + 1 + (k + 1) % rounds)

	func _put(p: Vector3, nn: Vector3, t: Vector2, col: Color) -> void:
		v.append(p)
		n.append(nn)
		uv.append(t)
		c.append(col)

	## The dark inside: any mesh, shrunk and marked as what the leaves stand on.
	func mass(m: Mesh, xf: Transform3D, shade: float = 0.6) -> void:
		var a: Array = m.surface_get_arrays(0)
		var at: int = v.size()
		var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in vv.size():
			_put(xf * vv[i], (xf.basis * nn[i]).normalized(), Vector2.ZERO, Color(shade, shade, shade, 0.0))
		for i: int in a[Mesh.ARRAY_INDEX]:
			idx.append(at + i)

	func mesh() -> ArrayMesh:
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m


## The material for any of these. opts: dark (the inside), flutter, emission, ink, near_fade.
static func mat(c: Color, opts: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/leaves.gdshader")
	m.set_shader_parameter("albedo", c)
	for k: String in ["dark", "flutter", "emission", "ink", "near_fade"]:
		if opts.has(k):
			m.set_shader_parameter(k, opts[k])
	return m


## A clump, made once and kept.
static func clump(seed_: int, kind: int = BROAD, leaf: float = 0.26, count: int = 280, lump: float = 0.17, freq: float = 1.0, flat: float = 0.35) -> ArrayMesh:
	var key := "%d_%d_%.3f_%d_%.2f_%.2f_%.2f" % [seed_, kind, leaf, count, lump, freq, flat]
	if not _made.has(key):
		var s := Sheaf.new()
		_lump(s, [Transform3D.IDENTITY], 0, seed_, kind, leaf, count, lump, freq, flat)
		_made[key] = s.mesh()
	return _made[key]


## Several lumps as one crown (`at`: where each unit ball goes). Blades that would be buried in a neighbour are left out.
static func crown(at: Array[Transform3D], seed_: int, kind: int = BROAD, leaf: float = 0.26, count: int = 280, lump: float = 0.17, flat: float = 0.35) -> ArrayMesh:
	var s := Sheaf.new()
	for k in at.size():
		_lump(s, at, k, seed_ + k, kind, leaf, count, lump, 1.0, flat)
	return s.mesh()


static func _lump(s: Sheaf, all: Array[Transform3D], me: int, seed_: int, kind: int, leaf: float, count: int, lump: float, freq: float, flat: float) -> void:
	var xf: Transform3D = all[me]
	var nz := FastNoiseLite.new()
	nz.seed = seed_
	nz.frequency = freq
	nz.fractal_octaves = 2
	var g := RandomNumberGenerator.new()
	g.seed = seed_ * 977 + kind
	var core: ArrayMesh = _core(seed_, lump, freq, flat, 6 if kind == KITE else 10)
	s.mass(core, xf * Transform3D(Basis.from_scale(Vector3.ONE * (0.84 if kind == KITE else 0.70)), Vector3.ZERO))
	var back: Array[Transform3D] = []
	for t: Transform3D in all:
		back.append(t.affine_inverse())
	var big: float = pow(absf(xf.basis.determinant()), 1.0 / 3.0)
	var low := 1e9
	var high := -1e9
	for t: Transform3D in all:
		low = minf(low, t.origin.y - t.basis.y.length() * (1.0 - flat))
		high = maxf(high, t.origin.y + t.basis.y.length())
	for i in count:
		# evenly round the ball, each a little out of place
		var y: float = 1.0 - 2.0 * (i + 0.5) / count
		var a: float = i * 2.399963 + g.randf_range(-0.25, 0.25)
		var r: float = sqrt(maxf(0.0, 1.0 - y * y))
		var d := Vector3(cos(a) * r, y + g.randf_range(-0.06, 0.06), sin(a) * r).normalized()
		var p: Vector3 = d * (1.0 + nz.get_noise_3dv(d) * lump * 2.0)
		if p.y < 0.0:
			p.y *= 1.0 - flat
		var out: float = g.randf_range(0.80, 1.0) + (0.08 if i % 7 == 0 else 0.0)
		var root: Vector3 = xf * (p * out)
		var hid := false
		for k in all.size():
			if k != me and (back[k] * root).length() < 0.74:
				hid = true
				break
		if hid:
			continue
		var norm: Vector3 = (xf.basis.inverse().transposed() * d).normalized()
		# it lies over the ones below it like a tile, turned any way a leaf might, its tip lifted off the crown
		var down: Vector3 = (Vector3.DOWN - norm * Vector3.DOWN.dot(norm))
		if down.length() < 0.3:
			down = Vector3(cos(a), 0, sin(a))
		down = down.normalized().rotated(norm, g.randf_range(-1.1, 1.1))
		var along: Vector3 = (down + norm * g.randf_range(0.05, 0.55 if i % 5 else 1.1)).normalized()
		var face: Vector3 = (norm + Vector3(g.randf_range(-0.45, 0.45), g.randf_range(-0.25, 0.25), g.randf_range(-0.45, 0.45))).normalized()
		if d.y < -0.25 and kind != WILLOW:
			along = (along * 0.7 + Vector3.DOWN * g.randf_range(0.1, 1.0)).normalized()      # underneath they hang
			face = (Vector3(d.x, 0.1, d.z).normalized().rotated(Vector3.UP, g.randf_range(-1.2, 1.2)) + norm * 0.5).normalized()
		var len_: float = leaf * big * g.randf_range(0.78, 1.25)
		var glow: Vector3 = (norm + Vector3(g.randf_range(-0.42, 0.42), g.randf_range(-0.3, 0.5), g.randf_range(-0.42, 0.42))).normalized()
		var h: float = clampf((root.y - low) / maxf(0.01, high - low), 0.0, 1.0)
		var br: float = lerpf(0.46, 0.80, smoothstep(0.05, 0.9, h)) * g.randf_range(0.84, 1.16)
		var warm: float = g.randf_range(-0.10, 0.10)
		var col := Color(clampf(br * (1.0 + warm), 0.0, 1.0), clampf(br, 0.0, 1.0), clampf(br * (1.0 - warm), 0.0, 1.0))
		var droop := 0.22
		if kind == WILLOW:
			along = (Vector3.DOWN + norm * 0.30 + Vector3(g.randf_range(-0.12, 0.12), 0, g.randf_range(-0.12, 0.12))).normalized()
			face = Vector3(d.x, 0.15, d.z).normalized().rotated(Vector3.UP, g.randf_range(-0.6, 0.6))
			len_ *= lerpf(2.4, 5.2, g.randf()) * (0.5 + 0.5 * smoothstep(-0.4, 0.5, d.y))
			root += norm * leaf * 0.2
			droop = 0.0
		elif kind == BLOSSOM and i % 4 == 0:
			s.blade(BROAD, root, along, face, len_ * 1.1, glow, Color(br * 0.42, br * 0.72, br * 0.34), droop)
			continue
		s.blade(kind, root, along, face, len_, glow, col, droop)


static func _core(seed_: int, lump: float, freq: float, flat: float, segs: int) -> ArrayMesh:
	var nz := FastNoiseLite.new()
	nz.seed = seed_
	nz.frequency = freq
	nz.fractal_octaves = 2
	var src := SphereMesh.new()
	src.radius = 1.0
	src.height = 2.0
	src.radial_segments = segs
	src.rings = segs / 2
	var arr: Array = src.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		var p: Vector3 = vs[i].normalized()
		p *= 1.0 + nz.get_noise_3dv(p) * lump * 2.0
		if p.y < 0.0:
			p.y *= 1.0 - flat
		vs[i] = p
	return MeshKit.build(vs, arr[Mesh.ARRAY_TEX_UV], arr[Mesh.ARRAY_INDEX])


## A pine from `foot` to a little over 1 in height, `wide` across the lowest boughs, in tiers of drooping sprays.
## `squash` divides x and z afterwards (WorldVeg stretches one mesh to every height).
static func pine(seed_: int, wide: float = 0.21, foot: float = 0.24, tiers: int = 8, squash: float = 1.0, far: bool = false) -> ArrayMesh:
	var key := "pine_%d_%.2f_%.2f_%d_%.2f_%s" % [seed_, wide, foot, tiers, squash, far]
	if _made.has(key):
		return _made[key]
	var s := Sheaf.new()
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var top := 1.06
	s.mass(MeshKit.column([[foot + 0.03, wide * 0.10, wide * 0.10], [foot + 0.07, wide * 0.50, wide * 0.50], [top - 0.10, 0.004, 0.004]], 6 if far else 8, true, true), Transform3D.IDENTITY, 0.34)
	for t in tiers:
		var u: float = float(t) / tiers
		var y: float = lerpf(foot + 0.05, top - 0.07, u)
		var r: float = wide * (1.0 - u) * (1.0 + 0.09 * sin(t * 2.3 + seed_)) + wide * 0.10
		var n: int = maxi(4 if far else 7, int((8.0 if far else 22.0) * (1.0 - u * 0.62)))
		for k in n * (1 if far else 2):
			# each tier is a skirt of boughs over a shorter, steeper one that fills in under it
			var under: bool = k >= n
			var a: float = TAU * (k + (0.5 if under else 0.0) + 0.37 * t + g.randf_range(-0.22, 0.22)) / n
			var o := Vector3(cos(a), 0, sin(a))
			var len_: float = r * g.randf_range(0.78, 1.0) * (0.72 if under else 1.0)
			var root: Vector3 = o * r * 0.14 + Vector3(0, y + g.randf_range(-0.010, 0.010) + (0.012 if under else 0.035), 0)
			var br: float = lerpf(0.52, 0.80, u) * g.randf_range(0.84, 1.16) * (0.62 if under else 1.0)
			var fall: float = (0.80 if under else 0.42) + g.randf_range(-0.08, 0.08)
			s.blade(NEEDLE if not far else KITE, root, (o + Vector3(0, -fall, 0)).normalized(), Vector3(o.x * 0.45, 1.0, o.z * 0.45).rotated(o, g.randf_range(-0.3, 0.3)).normalized(), len_ * (1.0 if not far else 1.15), (o * 0.8 + Vector3(0, 0.7, 0)).normalized(), Color(br, br, br * 0.95), 0.10)
	if not far:
		for k in 5:
			var a: float = TAU * k / 5.0
			var o := Vector3(cos(a), 0, sin(a))
			s.blade(NEEDLE, Vector3(0, top - 0.11, 0), (o * 0.30 + Vector3(0, 1, 0)).normalized(), o, wide * 0.55, (o + Vector3(0, 0.6, 0)).normalized(), Color(0.85, 0.85, 0.8), 0.0)
	if squash != 1.0:
		for i in s.v.size():
			s.v[i] = Vector3(s.v[i].x / squash, s.v[i].y, s.v[i].z / squash)
			s.n[i] = Vector3(s.n[i].x * squash, s.n[i].y, s.n[i].z * squash).normalized()
	_made[key] = s.mesh()
	return _made[key]
