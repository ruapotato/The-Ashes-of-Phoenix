class_name Stones
extends RefCounted
## Loose rocks: thirteen that nobody would take for each other, and the way any rock is laid IN the ground.
##
## Every one of these is about a metre from its middle to its edge, with local y = 0 where the ground should come to; below
## that it goes on down for half a metre, darker and mossier as it nears the soil. `seat` turns a mesh to the slope and lets
## it down until no part of its underside is out of the ground. The colliders are the hulls of what shows.

const KINDS: Array[String] = ["boulder", "egg", "split", "slab", "ledge", "outcrop", "cluster", "chiselled", "tooth", "table", "twins", "scree", "whale"]
const GOOD_FOR_BIG: Array[int] = [0, 2, 4, 5, 6, 7, 9, 10, 12]     # those that hold up at three metres

static var _made: Dictionary = {}       # kind -> [mesh, hulls: Array[PackedVector3Array], its underside: PackedVector3Array]
static var _mat: ShaderMaterial


static func mat() -> ShaderMaterial:
	if _mat == null:
		_mat = Mats.toon(Color(0.60, 0.565, 0.54), {"outline": 0.02, "outline_color": Color(0.12, 0.09, 0.09), "rim": 0.2, "shade_soft": 0.06, "grain": 0.33, "grain_scale": 2.4})
	return _mat


static func count() -> int:
	return KINDS.size()


static func mesh(k: int) -> ArrayMesh:
	return _kind(k)[0]


static func hulls(k: int) -> Array:
	return _kind(k)[1]


# ---------------------------------------------------------------- the shapes

static func _kind(k: int) -> Array:
	k = posmod(k, KINDS.size())
	if _made.has(k):
		return _made[k]
	var g := RandomNumberGenerator.new()
	g.seed = 7100 + k * 31
	var lumps: Array = []          # [middle, half size, turn, faces to cut, how deep they cut, roughness]
	match KINDS[k]:
		"boulder":
			lumps = [[Vector3(0, 0.12, 0), Vector3(1.0, 0.72, 0.92), Vector3(0.1, 0.4, 0.05), 5, 0.90, 0.10]]
		"egg":
			lumps = [[Vector3(0, 0.22, 0), Vector3(0.78, 0.95, 0.72), Vector3(0.12, 0.9, 0.38), 3, 0.94, 0.07]]
		"split":
			lumps = [[Vector3(-0.50, 0.14, 0.02), Vector3(0.50, 0.78, 0.86), Vector3(0, 0.12, 0.16), 6, 0.80, 0.08], [Vector3(0.50, 0.04, -0.06), Vector3(0.44, 0.64, 0.80), Vector3(0.05, 0.30, -0.20), 6, 0.80, 0.08]]
		"slab":
			lumps = [[Vector3(0, 0.0, 0), Vector3(1.15, 0.34, 0.78), Vector3(0.10, 0.2, 0.17), 9, 0.80, 0.05]]
		"ledge":
			lumps = [[Vector3(0, -0.08, 0), Vector3(1.10, 0.34, 0.86), Vector3(0, 0.1, 0.04), 9, 0.80, 0.05], [Vector3(-0.14, 0.27, -0.05), Vector3(0.88, 0.24, 0.70), Vector3(0.03, 0.42, 0.06), 9, 0.80, 0.05], [Vector3(-0.27, 0.56, 0.02), Vector3(0.58, 0.20, 0.50), Vector3(0.05, 0.9, 0.02), 8, 0.80, 0.05]]
		"outcrop":
			lumps = [[Vector3(-0.30, -0.10, 0), Vector3(0.95, 0.52, 0.52), Vector3(0.1, 0.12, -0.16), 8, 0.80, 0.07], [Vector3(0.52, -0.12, 0.12), Vector3(0.70, 0.40, 0.44), Vector3(0, 0.35, -0.14), 8, 0.80, 0.07], [Vector3(0.10, -0.18, -0.42), Vector3(0.60, 0.36, 0.36), Vector3(0.1, -0.1, -0.1), 7, 0.80, 0.07]]
		"cluster":
			lumps = [[Vector3(-0.25, 0.10, -0.15), Vector3(0.66, 0.60, 0.60), Vector3(0.1, 0.5, 0.1), 6, 0.84, 0.09], [Vector3(0.56, -0.03, 0.16), Vector3(0.40, 0.36, 0.44), Vector3(0.2, 1.1, 0), 6, 0.82, 0.09], [Vector3(0.02, -0.08, 0.62), Vector3(0.30, 0.26, 0.26), Vector3(0, 0.3, 0.2), 6, 0.82, 0.09]]
			for j in 6:
				var a: float = 0.4 + j * 0.8
				lumps.append([Vector3(cos(a) * g.randf_range(0.92, 1.12), -0.05, sin(a) * g.randf_range(0.86, 1.10)), Vector3.ONE * g.randf_range(0.08, 0.15), Vector3(j, j * 2.0, 0), 0, 0.9, 0.12])
		"chiselled":
			lumps = [[Vector3(0, 0.14, 0), Vector3(0.96, 0.82, 0.88), Vector3(0.2, 0.7, -0.12), 11, 0.72, 0.03]]
		"tooth":
			lumps = [[Vector3(0.05, 0.36, 0), Vector3(0.56, 1.10, 0.46), Vector3(0.10, 0.3, -0.24), 8, 0.74, 0.05], [Vector3(0.48, -0.05, 0.22), Vector3(0.36, 0.42, 0.34), Vector3(0, 0.5, -0.5), 7, 0.78, 0.06]]
		"table":
			lumps = [[Vector3(0, -0.06, 0), Vector3(0.78, 0.56, 0.70), Vector3(0, 0.2, 0), 7, 0.80, 0.06], [Vector3(0.04, 0.46, 0.0), Vector3(1.0, 0.24, 0.84), Vector3(0.05, 0.6, -0.07), 9, 0.80, 0.05]]
		"twins":
			lumps = [[Vector3(-0.46, 0.10, 0.10), Vector3(0.60, 0.62, 0.64), Vector3(0, 0.4, 0.1), 4, 0.90, 0.10], [Vector3(0.52, -0.02, -0.14), Vector3(0.52, 0.44, 0.50), Vector3(0.1, 1.4, 0), 4, 0.90, 0.10]]
		"scree":
			for j in 11:
				var a: float = j * 2.4
				var q: float = 1.0 * sqrt((j + 0.4) / 11.0)
				var s: float = lerpf(0.36, 0.13, q) * g.randf_range(0.8, 1.2)
				lumps.append([Vector3(cos(a) * q, -0.02, sin(a) * q * 0.85), Vector3(s * 1.2, s, s), Vector3(j, j * 1.7, j * 0.6), 6, 0.80, 0.08])
		"whale":
			lumps = [[Vector3(0, -0.10, 0), Vector3(1.30, 0.50, 0.66), Vector3(0.05, 0.1, 0.10), 3, 0.94, 0.08], [Vector3(-1.02, -0.10, 0.44), Vector3(0.24, 0.20, 0.22), Vector3(0, 0.6, 0), 5, 0.84, 0.08]]
	var v := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var hull: Array = []
	var under := PackedVector3Array()
	var n := 0
	for l: Array in lumps:
		n += 1
		var size: Vector3 = l[1]
		var small: bool = size.x < 0.2
		var segs: int = 7 if small else (16 if lumps.size() < 4 else 12)
		var rings: int = 4 if small else (9 if lumps.size() < 4 else 6)
		var one: Array = _lump(g, segs, rings, int(l[3]), float(l[4]), float(l[5]), 9000 + k * 100 + n)
		var turn := Basis.from_euler(l[2])
		var at: int = v.size()
		var shows := PackedVector3Array()
		for p0: Vector3 in one[0]:
			var p: Vector3 = turn * (p0 * size) + (l[0] as Vector3)
			var deep: float = -0.50 if not small else -0.30
			p.y = maxf(p.y, deep) if p.y > -0.12 else minf(p.y, deep)          # every one goes well down into the soil
			v.append(p)
			if p.y > -0.16:
				shows.append(p)
			else:
				under.append(p)
			# damp and mossy where it comes out of the ground, bare and paler on top, a little of its own colour
			var h: float = p.y
			var tone: float = lerpf(0.88, 1.0, smoothstep(0.1, 0.7, h)) * (0.94 + 0.06 * sin(n * 2.1 + k))
			var c := Color(tone, tone, tone * (0.97 + 0.03 * sin(k * 1.7)))
			var ragged: float = 0.05 * sin(p.x * 9.0 + k) + 0.05 * cos(p.z * 8.0 + n)
			c = c.lerp(Color(0.52, 0.66, 0.34), 0.75 * (1.0 - smoothstep(0.02, 0.17, h + ragged)))
			c = c.lerp(Color(0.34, 0.36, 0.26), 1.0 - smoothstep(-0.10, 0.06, h + ragged * 0.6))
			col.append(c.srgb_to_linear())
		for i: int in one[1]:
			idx.append(at + i)
		if not small:
			hull.append(_few(shows))
	var uv := PackedVector2Array()
	uv.resize(v.size())
	_made[k] = [MeshKit.build(v, uv, idx, col), hull, under]
	return _made[k]


## A ball with faces struck off it.
static func _lump(g: RandomNumberGenerator, segs: int, rings: int, faces: int, deep: float, rough: float, seed_: int) -> Array:
	var src := SphereMesh.new()
	src.radius = 1.0
	src.height = 2.0
	src.radial_segments = segs
	src.rings = rings
	var nz := FastNoiseLite.new()
	nz.seed = seed_
	nz.frequency = 1.1
	nz.fractal_octaves = 2
	var cuts: Array = []
	for i in faces:
		var y: float = 1.0 - 1.5 * (i + 0.5) / faces
		var a: float = i * 2.4 + g.randf_range(-0.3, 0.3)
		var r: float = sqrt(maxf(0.0, 1.0 - y * y))
		cuts.append([Vector3(cos(a) * r, y, sin(a) * r).normalized(), deep * g.randf_range(0.90, 1.08)])
	var arr: Array = src.get_mesh_arrays()
	var out: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in out.size():
		var d: Vector3 = out[i].normalized()
		var r2: float = 1.0 + nz.get_noise_3dv(d) * rough * 2.0
		for c: Array in cuts:
			var f: float = d.dot(c[0])
			if f > 0.05:
				r2 = minf(r2, float(c[1]) / f)
		out[i] = d * r2
	return [out, arr[Mesh.ARRAY_INDEX]]


## A couple of dozen points that hold the same shape as many.
static func _few(p: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 26:
		var y: float = 1.0 - 1.25 * (i + 0.5) / 26.0
		var r: float = sqrt(maxf(0.0, 1.0 - y * y))
		var d := Vector3(cos(i * 2.4) * r, y, sin(i * 2.4) * r)
		var best := Vector3.ZERO
		var most := -1e9
		for q in p:
			if q.dot(d) > most:
				most = q.dot(d)
				best = q
		if not out.has(best):
			out.append(best)
	# and down into the ground under the rim, so that nothing catches on an edge
	for i2 in out.size():
		if out[i2].y < 0.1:
			out.append(Vector3(out[i2].x * 0.95, -0.4, out[i2].z * 0.95))
	return out


# ---------------------------------------------------------------- laying them in the land

## The ground as it is drawn.
static func ground(area: Node, x: float, z: float) -> float:
	if area.has_method("surface_y"):
		return area.call("surface_y", x, z)
	if area.has_method("drawn_at"):
		return area.call("drawn_at", x, z)
	return area.call("height_at", x, z)


## The way the ground faces round a spot, taken over `r` metres.
static func normal(area: Node, x: float, z: float, r: float) -> Vector3:
	r = maxf(r, 0.4)
	return Vector3(ground(area, x - r, z) - ground(area, x + r, z), 2.0 * r, ground(area, x, z - r) - ground(area, x, z + r)).normalized()


## Turned to the slope: `share` of it, and a little of its own lean.
static func turned(area: Node, x: float, z: float, r: float, yaw: float, share: float = 0.88, lean: Vector2 = Vector2.ZERO) -> Basis:
	var n: Vector3 = Vector3.UP.lerp(normal(area, x, z, r), share).normalized()
	var b := Basis(Vector3.UP, yaw)
	if n.y < 0.9999:
		b = Basis(Quaternion(Vector3.UP, n)) * b
	return b * Basis.from_euler(Vector3(lean.x, 0, lean.y))


## Where a rock of kind k and size `s` lies at (x, z): its transform, sunk until its underside is in the ground all round. The
## last thing returned is how much further than its own waterline that took: over about 0.3 of its size it does not belong there.
static func seat(area: Node, k: int, x: float, z: float, s: Vector3, yaw: float, lean: Vector2 = Vector2.ZERO) -> Array:
	var b: Basis = turned(area, x, z, (s.x + s.z) * 0.45, yaw, 0.88, lean).scaled_local(s)
	var at := Vector3(x, ground(area, x, z), z)
	var down: float = _clear(area, _kind(k)[2], b, at)
	at.y -= down
	return [Transform3D(b, at), down / maxf(s.y, 0.01)]


## The same for any mesh: `b` is how it is turned and sized; it is let down from `at` until everything in its lower third is buried.
static func sink(area: Node, m: Mesh, b: Basis, at: Vector3) -> Vector3:
	var key := "low_%d" % m.get_instance_id()
	if not _made.has(key):
		var box: AABB = m.get_aabb()
		var low := PackedVector3Array()
		for p: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y < box.position.y + box.size.y * 0.30:
				low.append(p)
		_made[key] = low
	return at - Vector3(0, _clear(area, _made[key], b, at), 0)


## How far a set of points has to come down to be under the ground, every one.
static func _clear(area: Node, pts: PackedVector3Array, b: Basis, at: Vector3) -> float:
	var most := 0.0
	var rough: bool = area.has_meta("rough_ground")          # its ground is drawn in bigger pieces than it is reckoned in
	for p in pts:
		var w: Vector3 = b * p + at
		var g: float = ground(area, w.x, w.z)
		if rough:
			for d: Vector2 in [Vector2(0.9, 0), Vector2(-0.9, 0), Vector2(0, 1.6), Vector2(0, -1.6)]:
				g = minf(g, ground(area, w.x + d.x, w.z + d.y))
		most = maxf(most, w.y - g + 0.05)
	return most


## Its colliders, for a body standing where the mesh does (a hull is made to measure: shapes are not to be scaled).
static func colliders(body: Node3D, k: int, xf: Transform3D) -> void:
	for h: PackedVector3Array in hulls(k):
		var pts := PackedVector3Array()
		for p in h:
			pts.append(xf.basis * p)
		var sh := ConvexPolygonShape3D.new()
		sh.points = pts
		var cs := CollisionShape3D.new()
		cs.shape = sh
		cs.position = xf.origin
		body.add_child(cs)


## How rocks differ in proportion from one of their kind to the next.
static func sized(s: float, rng: RandomNumberGenerator) -> Vector3:
	return Vector3(s * rng.randf_range(0.85, 1.2), s * rng.randf_range(0.75, 1.15), s * rng.randf_range(0.85, 1.2))


## A rock with a body of its own, laid at (x, z); null where the ground is too broken for one to lie. On a steep place it is one
## of the low kinds, that look like the hill coming through.
static func lay(area: Node, x: float, z: float, s: float, material: Material) -> StaticBody3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x * 731.0) * 7919 + int(z * 517.0)
	var got: Array = choose(area, x, z, s, rng)
	if got.is_empty():
		return null
	var xf: Transform3D = got[1]
	var b := StaticBody3D.new()
	b.position = xf.origin
	var local := Transform3D(xf.basis, Vector3.ZERO)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(got[0])
	mi.material_override = material
	mi.transform = local
	b.add_child(mi)
	colliders(b, got[0], local)
	return b


## Which rock, and how: [kind, transform], or nothing if none will lie there. What is found is noted for tools/check_ground.
static func choose(area: Node, x: float, z: float, s: float, rng: RandomNumberGenerator) -> Array:
	var up: float = normal(area, x, z, s).y
	for go in 5:
		var k: int = rng.randi() % count()
		if up < 0.90:
			k = [3, 4, 5, 12][rng.randi() % 4]
		elif s > 1.5:
			k = GOOD_FOR_BIG[rng.randi() % GOOD_FOR_BIG.size()]
		var size: Vector3 = sized(s * (1.0 - go * 0.13), rng)
		var got: Array = seat(area, k, x, z, size, rng.randf() * TAU, Vector2(rng.randf_range(-0.10, 0.10), rng.randf_range(-0.10, 0.10)))
		if float(got[1]) < 0.30:
			note(area, _kind(k)[2], got[0])
			return [k, got[0]]
	return []


## Beds any other stone (the kits have their own): `under` of its height goes into the ground at `p`, and more where the land
## falls away. Returns where its mesh goes.
static func bed(area: Node, m: Mesh, p: Vector3, size: Vector3, yaw: float, lean: Vector2 = Vector2.ZERO, under: float = 0.33) -> Transform3D:
	var known: bool = area.has_method("height_at") and absf(float(area.call("height_at", p.x, p.z)) - p.y) < 1.2
	var box: AABB = m.get_aabb()
	var b: Basis = (turned(area, p.x, p.z, size.x * box.size.x * 0.45, yaw, 0.85, lean) if known else Basis(Vector3.UP, yaw) * Basis.from_euler(Vector3(lean.x, 0, lean.y))).scaled_local(size)
	var at: Vector3 = p - b * Vector3(box.get_center().x, box.position.y + box.size.y * under, box.get_center().z)
	if known:
		at = sink(area, m, b, at)
		note(area, _made["low_%d" % m.get_instance_id()], Transform3D(b, at))
	return Transform3D(b, at)


static func note(area: Node, under: PackedVector3Array, xf: Transform3D) -> void:
	if not area.has_meta("laid"):
		area.set_meta("laid", [])
	(area.get_meta("laid") as Array).append([under, xf])
