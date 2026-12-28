class_name SunreachBuild
extends RefCounted
## What the outer quarters of Sunreach are put together from: walls that hold back a terrace, flights of steps, bridges,
## and houses. `c` is the SunreachCity (or anything with height_at). A house faces its own +Z and stands at y = 0 of its
## frame; every roof she can get to is solid where it is seen.

const L := preload("res://scripts/world/sunreach_land.gd")

static var _boxes: Dictionary = {}
static var _mats: Dictionary = {}


static func mat(id: String) -> ShaderMaterial:
	if _mats.has(id):
		return _mats[id]
	var m: ShaderMaterial
	match id:
		"hill":            # the terraces: big warm blocks
			m = Mats.toon(Color(0.78, 0.68, 0.55), {"outline": 0.03, "tile_size": 1.15, "grain": 0.30, "grain_scale": 1.3, "moss_amount": 0.7, "shade_soft": 0.06})
		"quay":
			m = Mats.toon(Color(0.58, 0.58, 0.56), {"outline": 0.025, "tile_size": 0.9, "grain": 0.30, "grain_scale": 1.6, "moss_amount": 1.0, "shade_soft": 0.06})
		"trim":
			m = Mats.toon(Color(0.86, 0.79, 0.68), {"kind": "stone", "outline": 0.018, "grain": 0.32, "grain_scale": 2.6, "moss_amount": 0.4, "shade_soft": 0.07})
		"step":
			m = Mats.toon(Color(0.74, 0.67, 0.58), {"kind": "stone", "outline": 0.014, "grain": 0.32, "grain_scale": 2.4, "moss_amount": 0.5, "shade_soft": 0.07})
		"lime":
			m = Mats.toon(Color(0.97, 0.93, 0.84), {"kind": "plaster", "outline": 0.02, "grain": 0.20, "grain_scale": 2.2, "moss_amount": 0.35, "shade_soft": 0.08})
		"honey":
			m = Mats.toon(Color(0.93, 0.76, 0.50), {"kind": "plaster", "outline": 0.02, "grain": 0.22, "grain_scale": 2.2, "moss_amount": 0.35, "shade_soft": 0.08})
		"rose":
			m = Mats.toon(Color(0.88, 0.60, 0.50), {"kind": "plaster", "outline": 0.02, "grain": 0.22, "grain_scale": 2.2, "moss_amount": 0.35, "shade_soft": 0.08})
		"sky":
			m = Mats.toon(Color(0.56, 0.72, 0.78), {"kind": "plaster", "outline": 0.02, "grain": 0.22, "grain_scale": 2.2, "moss_amount": 0.4, "shade_soft": 0.08})
		"mint":
			m = Mats.toon(Color(0.66, 0.78, 0.62), {"kind": "plaster", "outline": 0.02, "grain": 0.22, "grain_scale": 2.2, "moss_amount": 0.4, "shade_soft": 0.08})
		"brick":
			m = Mats.toon(Color(0.62, 0.34, 0.26), {"outline": 0.02, "tile_size": 0.34, "grain": 0.34, "grain_scale": 2.0, "moss_amount": 0.4, "shade_soft": 0.06})
		"soot":
			m = Mats.toon(Color(0.40, 0.27, 0.25), {"outline": 0.02, "tile_size": 0.34, "grain": 0.38, "grain_scale": 1.8, "moss_amount": 0.3, "shade_soft": 0.06})
		"deck":
			m = Mats.toon(Color(0.80, 0.56, 0.42), {"kind": "flags", "outline": 0.0, "tile_size": 0.5, "grain": 0.30, "grain_scale": 2.4})
		"copper":
			m = Mats.toon(Color(0.40, 0.66, 0.58), {"kind": "metal", "color2": Color(0.28, 0.46, 0.44), "gradient": 1.0, "outline": 0.02, "grain": 0.35, "grain_scale": 2.0, "spec": 0.2})
		"pane":
			m = Mats.toon(Color(1.0, 0.82, 0.45), {"emission": Color(1.1, 0.66, 0.24), "outline": 0.0, "rim": 0.0})
		"lamp":
			m = Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(0.7, 0.3, 0.05), "outline": 0.006})
		"leaf":
			m = Foliage.mat(Color(0.34, 0.54, 0.21), {"flutter": 0.02})
		"pot":
			m = Mats.toon(Color(0.76, 0.42, 0.25), {"kind": "pottery", "outline": 0.012, "grain": 0.3, "grain_scale": 5.0})
		"soil":
			m = Mats.toon(Color(0.33, 0.22, 0.15), {"kind": "earth", "outline": 0.0, "grain": 0.5, "grain_scale": 5.0})
		_:
			return VillageHomes.mat(id)          # a colour by its html name
	_mats[id] = m
	return m


## A block. The same size is the same mesh: a street of windows is a handful of shapes.
static func bx(p: Node3D, size: Vector3, pos: Vector3, m: Material, rot: Vector3 = Vector3.ZERO, rough: float = 0.025) -> MeshInstance3D:
	var s := Vector3(_near(size.x), _near(size.y), _near(size.z))
	var key: String = "%s|%.3f" % [s, rough]
	if not _boxes.has(key):
		var sd: int = int(absf(s.x * 31.0 + s.y * 17.0 + s.z * 7.0))
		var round_: float = minf(0.09, minf(s.x, minf(s.y, s.z)) * 0.28)
		_boxes[key] = MeshKit.round_box(s, round_, rough, sd) if rough >= 0.04 else _block(s, round_, rough, sd)
	return WorldProps.part(p, _boxes[key], m, pos, Vector3.ONE, rot)


## A block with its edges taken off, in 44 triangles: there are some eight thousand of them out here, and MeshKit's rounded
## one has 300. The faces keep their own normals, so the bevel between two of them is shaded round.
static func _block(size: Vector3, r: float, rough: float, seed_: int) -> ArrayMesh:
	var h: Vector3 = size * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 11
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var uv2 := PackedVector2Array()
	var tan := PackedFloat32Array()
	var lay: Array = [MeshKit.box_face(size, 0), MeshKit.box_face(size, 1), MeshKit.box_face(size, 2)]          # (which way its boards run: MeshKit)
	var at := func(c: int, axis: int) -> int: return c * 3 + axis
	for c in 8:
		var s := Vector3(1.0 if c & 1 else -1.0, 1.0 if c & 2 else -1.0, 1.0 if c & 4 else -1.0)
		var off := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * rough * 0.5
		for axis in 3:
			var p: Vector3 = (h - Vector3(r, r, r)) * s
			p[axis] = h[axis] * s[axis]
			v.append(p + off)
			var n := Vector3.ZERO
			n[axis] = s[axis]
			nn.append(n)
			uv.append(Vector2(p.x / maxf(size.x, 0.01) + 0.5, p.y / maxf(size.y, 0.01) + 0.5))
			var la: int = lay[axis][0]
			var lb: int = lay[axis][1]
			uv2.append(MeshKit._code(lay[axis][2], seed_ + axis + int(s[axis]), size[lb], size[la]) + MeshKit._in(p[la] / size[la] + 0.5, p[lb] / size[lb] + 0.5))
			tan.append_array([float(la == 0), float(la == 1), float(la == 2), 1.0])
	var tri := func(a: int, b: int, c: int, out: Vector3) -> void:
		if (v[c] - v[a]).cross(v[b] - v[a]).dot(out) < 0.0:
			idx.append_array(PackedInt32Array([a, c, b]))
		else:
			idx.append_array(PackedInt32Array([a, b, c]))
	for axis in 3:
		var u: int = 1 << ((axis + 1) % 3)
		var w: int = 1 << ((axis + 2) % 3)
		for side in 2:
			var base: int = (1 << axis) if side == 1 else 0
			var out := Vector3.ZERO
			out[axis] = 1.0 if side == 1 else -1.0
			var q: Array = [at.call(base, axis), at.call(base | u, axis), at.call(base | u | w, axis), at.call(base | w, axis)]
			tri.call(q[0], q[1], q[2], out)
			tri.call(q[0], q[2], q[3], out)
		# the four edges that run along this axis lie between the faces of the other two
		for e in 4:
			var c0: int = (u if e & 1 else 0) | (w if e & 2 else 0)
			var c1: int = c0 | (1 << axis)
			var a1: int = (axis + 1) % 3
			var a2: int = (axis + 2) % 3
			var out2 := Vector3.ZERO
			out2[a1] = 1.0 if e & 1 else -1.0
			out2[a2] = 1.0 if e & 2 else -1.0
			tri.call(at.call(c0, a1), at.call(c1, a1), at.call(c1, a2), out2)
			tri.call(at.call(c0, a1), at.call(c1, a2), at.call(c0, a2), out2)
	for c2 in 8:
		tri.call(c2 * 3, c2 * 3 + 1, c2 * 3 + 2, Vector3(1.0 if c2 & 1 else -1.0, 1.0 if c2 & 2 else -1.0, 1.0 if c2 & 4 else -1.0))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_TANGENT] = tan
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh_ := ArrayMesh.new()
	mesh_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh_


## Big stones may be a few centimetres off if that makes them the same as the next one.
static func _near(x: float) -> float:
	return snappedf(x, 0.02 if x < 0.6 else (0.05 if x < 2.0 else 0.1))


static func body(c: Node3D, pos: Vector3, yaw: float = 0.0) -> StaticBody3D:
	return WorldProps.body(c, pos, yaw)


## Yaw that turns +Z toward the fountain (or away from it).
static func inward(p: Vector2) -> float:
	return atan2(-p.x, -p.y)


# ---------------------------------------------------------------- walls, steps, bridges

## A wall holding back a terrace, along `pts`: its top is ground for whoever lives above. `down` is the side it looks
## over (+1 = to the right of the way the points run, seen from above). A low parapet follows that side except at `gaps`
## ([middle, half width] in metres on the plan).
static func terrace_wall(c: Node3D, pts: Array, top: float, foot: float, down: float, gaps: Array = [], m: String = "hill", seed_: int = 1, parapet: bool = true) -> void:
	var stone: ShaderMaterial = mat(m)
	var trim: ShaderMaterial = mat("trim")
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var mid: Vector2 = (a + b) * 0.5
		var far: float = a.distance_to(b)
		# in its own frame the wall runs along x and looks out over +z
		var along: Vector2 = (b - a).normalized()
		var out: Vector2 = Vector2(-along.y, along.x) * down
		var w := body(c, Vector3(mid.x, 0, mid.y), atan2(out.x, out.y))
		var tall: float = top - foot + 1.2
		var size := Vector3(far + 0.5, tall, L.THICK)
		bx(w, size, Vector3(0, top - tall * 0.5, 0), stone, Vector3.ZERO, 0.05)
		WorldProps.collider(w, size, Vector3(0, top - tall * 0.5, 0))
		bx(w, Vector3(far + 0.4, 0.26, 0.5), Vector3(0, top - 0.42, L.THICK * 0.5), trim)
		bx(w, Vector3(far + 0.5, 0.9, 0.5), Vector3(0, foot + 0.2, L.THICK * 0.5), stone, Vector3.ZERO, 0.05)
		if (k + seed_) % 2 == 0 and top - foot > 2.5:
			# a stepped pier, and every so often a spout with a stain of moss under it
			bx(w, Vector3(1.0, tall - 1.5, 0.8), Vector3(0, foot + (tall - 1.5) * 0.5 - 0.6, L.THICK * 0.5 + 0.15), stone, Vector3.ZERO, 0.05)
			bx(w, Vector3(1.15, 0.24, 0.9), Vector3(0, foot + tall - 2.0, L.THICK * 0.5 + 0.15), trim)
		elif (k * 7 + seed_) % 5 < 2 and top - foot > 2.5 and parapet:
			Masonry.ivy(w, Vector3((k % 3 - 1) * 0.8, foot, L.THICK * 0.5 + 0.06), 0.0, far * 0.7, (top - foot) * 0.95, seed_ * 31 + k, 150)
		if not parapet:
			continue
		# the parapet, stone by stone, so that a gap can be anywhere
		var n: int = maxi(1, int(round(far / 1.5)))
		for i in n:
			var x: float = ((i + 0.5) / n - 0.5) * far
			var world: Vector2 = mid + Vector2(w.basis.x.x, w.basis.x.z) * x + out * (L.THICK * 0.5 - 0.25)
			var open := false
			for g: Array in gaps:
				open = open or world.distance_to(g[0]) < float(g[1])
			if open:
				continue
			var hgt: float = 0.72 + 0.05 * sin(i * 2.3 + k)
			var at := Vector3(x, top + hgt * 0.5 - 0.02, L.THICK * 0.5 - 0.25)
			bx(w, Vector3(far / n - 0.05, 0.75, 0.42), at, stone, Vector3(0, 0.02 * sin(i * 3.0), 0))
			bx(w, Vector3(far / n + 0.02, 0.14, 0.56), at + Vector3(0, hgt * 0.5 + 0.04, 0), trim)
			WorldProps.collider(w, Vector3(far / n, 0.92, 0.46), at + Vector3(0, 0.05, 0))


## Points along a curve given as Callable(bearing) -> radius.
static func arc(from: float, to: float, step: float, r_of: Callable) -> Array:
	var n: int = maxi(1, int(ceil(absf(to - from) / step)))
	var out: Array = []
	for k in n + 1:
		var a: float = lerpf(from, to, float(k) / n)
		out.append(L.polar(a, r_of.call(a)))
	return out


## Steps from `a` (foot, at y0) to `b` (head, at y1), then a landing `rest` metres long. One smooth slope to walk on.
## `rail`: +1 / -1 for the side with a balustrade, 0 for both, 2 for none.
static func stairs(c: Node3D, a: Vector2, b: Vector2, y0: float, y1: float, wide: float, rest: float = 1.8, rail: int = 0, m: String = "step") -> void:
	var run: Vector2 = b - a
	var far: float = run.length()
	var s := body(c, Vector3(a.x, y0, a.y), atan2(run.x, run.y))
	var rise: float = y1 - y0
	var n: int = maxi(2, int(ceil(rise / 0.24)))
	var stone: ShaderMaterial = mat(m)
	for k in n:
		var h: float = rise * (k + 1) / n
		bx(s, Vector3(wide, h + 0.5, far / n + 0.03), Vector3(0, h * 0.5 - 0.25, far * (k + 0.5) / n), stone, Vector3.ZERO, 0.015)
	if rest > 0.0:
		bx(s, Vector3(wide, rise + 0.5, rest), Vector3(0, rise * 0.5 - 0.25, far + rest * 0.5), stone)
		WorldProps.collider(s, Vector3(wide, rise + 0.5, rest), Vector3(0, rise * 0.5 - 0.25, far + rest * 0.5))
	var hw: float = wide * 0.5
	Masonry.hull(s, PackedVector3Array([Vector3(-hw, 0, -rise / n), Vector3(hw, 0, -rise / n), Vector3(-hw, 0, far), Vector3(hw, 0, far), Vector3(-hw, rise, far), Vector3(hw, rise, far)]), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		if rail == 2 or (rail != 0 and signf(rail) != side):
			continue
		var x: float = side * (hw - 0.14)
		var posts: int = maxi(2, int(far / 1.3))
		for k2 in posts + 1:
			var f: float = float(k2) / posts
			bx(s, Vector3(0.2, 0.95, 0.2), Vector3(x, rise * f + 0.45, far * f), mat("trim"))
		var slope: float = atan2(rise, far)
		bx(s, Vector3(0.26, 0.14, Vector2(far, rise).length() + 0.3), Vector3(x, rise * 0.5 + 0.95, far * 0.5), mat("trim"), Vector3(-slope, 0, 0))
		WorldProps.collider(s, Vector3(0.22, 1.0, Vector2(far, rise).length()), Vector3(x, rise * 0.5 + 0.5, far * 0.5), Vector3(-slope, 0, 0))
		if rest > 0.0:
			bx(s, Vector3(0.26, 0.14, rest + 0.1), Vector3(x, rise + 0.95, far + rest * 0.5), mat("trim"))
			bx(s, Vector3(0.2, 0.95, 0.2), Vector3(x, rise + 0.45, far + rest - 0.1), mat("trim"))
			WorldProps.collider(s, Vector3(0.22, 1.0, rest), Vector3(x, rise + 0.5, far + rest * 0.5))
		# round at either end: a flat end stopped dead whoever ran into it
		for e: Vector3 in [Vector3(x, 0.5, 0.0), Vector3(x, rise + 0.5, far + maxf(rest, 0.0))]:
			var post := CylinderShape3D.new()
			post.radius = 0.16
			post.height = 1.0
			var nose := CollisionShape3D.new()
			nose.shape = post
			nose.position = e
			s.add_child(nose)


## A stone bridge from bank to bank, humped in the middle.
static func hump_bridge(c: Node3D, a: Vector2, b: Vector2, y: float, rise: float, wide: float, m: String = "quay") -> void:
	var run: Vector2 = b - a
	var far: float = run.length()
	var s := body(c, Vector3((a.x + b.x) * 0.5, y, (a.y + b.y) * 0.5), atan2(run.x, run.y))
	var n := 14
	var hw: float = wide * 0.5
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var uvs := PackedVector2Array()
	var top := func(f: float) -> float: return rise * (0.5 - 0.5 * cos(f * TAU)) * 0.9 + rise * 0.1 * sin(f * PI) + 0.03
	var faces := VillageHomes.Faces.new()
	for k in n:
		var f0: float = float(k) / n
		var f1: float = float(k + 1) / n
		var z0: float = (f0 - 0.5) * far
		var z1: float = (f1 - 0.5) * far
		var u0: float = -1.6 + 1.9 * sqrt(maxf(0.0, 1.0 - pow(minf(1.0, absf(f0 - 0.5) / 0.33), 2.0)))
		var u1: float = -1.6 + 1.9 * sqrt(maxf(0.0, 1.0 - pow(minf(1.0, absf(f1 - 0.5) / 0.33), 2.0)))
		var t0: float = top.call(f0)
		var t1: float = top.call(f1)
		for sx: float in [-1.0, 1.0]:
			faces.poly([Vector3(sx * hw, t0, z0), Vector3(sx * hw, t1, z1), Vector3(sx * hw, u1, z1), Vector3(sx * hw, u0, z0)], Vector3(sx, 0, 0), Color.WHITE)
		faces.poly([Vector3(-hw, t0, z0), Vector3(hw, t0, z0), Vector3(hw, t1, z1), Vector3(-hw, t1, z1)], Vector3.UP, Color.WHITE)
		faces.poly([Vector3(-hw, u0, z0), Vector3(hw, u0, z0), Vector3(hw, u1, z1), Vector3(-hw, u1, z1)], Vector3.DOWN, Color.WHITE)
		var slope: float = atan2(t1 - t0, z1 - z0)
		var long: float = Vector2(t1 - t0, z1 - z0).length() + 0.04
		for sx2: float in [-1.0, 1.0]:
			var at := Vector3(sx2 * (hw - 0.16), (t0 + t1) * 0.5 + 0.36, (z0 + z1) * 0.5)
			bx(s, Vector3(0.32, 0.8, long), at, mat(m), Vector3(-slope, 0, 0))
			bx(s, Vector3(0.44, 0.14, long), at + Vector3(0, 0.44, 0), mat("trim"), Vector3(-slope, 0, 0))
			WorldProps.collider(s, Vector3(0.36, 0.95, long), at, Vector3(-slope, 0, 0))
	var mesh: ArrayMesh = faces.plain()
	WorldProps.part(s, mesh, mat(m))
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	(cs.shape as ConcavePolygonShape3D).backface_collision = true
	s.add_child(cs)
	for sx3: float in [-1.0, 1.0]:                  # the ring of the arch, picked out
		for k3 in 19:
			var q: float = PI * (k3 + 0.5) / 19.0
			bx(s, Vector3(0.16, 0.36, 0.60), Vector3(sx3 * (hw + 0.01), -1.6 + sin(q) * 2.06, cos(q) * far * 0.342), mat("trim"), Vector3(atan2(2.06 * cos(q), far * 0.342 * sin(q)), 0, 0), 0.012)


## Planks from one place to another, with or without a hand-rope. `a` and `b` are the middles of its ends.
static func planks(c: Node3D, a: Vector3, b: Vector3, wide: float, ropes: bool = true, posts: bool = false) -> void:
	var run: Vector3 = b - a
	var flat := Vector2(run.x, run.z)
	var far: float = flat.length()
	var s := body(c, a, atan2(flat.x, flat.y))
	var tilt: float = atan2(run.y, far)
	var n: int = maxi(3, int(far / 0.34))
	var wood: Array = [WorldProps.mat("pale_wood"), WorldProps.mat("wood")]
	for k in n:
		var f: float = (k + 0.5) / n
		bx(s, Vector3(wide + 0.10 * sin(k * 2.7), 0.09, far / n - 0.03), Vector3(0.04 * sin(k * 1.9), run.y * f - 0.045, far * f), wood[1 if k % 4 == 1 else 0], Vector3(-tilt, 0.03 * sin(k * 3.1), 0))
	for sx: float in [-1.0, 1.0]:
		bx(s, Vector3(0.16, 0.22, Vector2(far, run.y).length()), Vector3(sx * wide * 0.36, run.y * 0.5 - 0.19, far * 0.5), WorldProps.mat("dark_wood"), Vector3(-tilt, 0, 0))
	WorldProps.collider(s, Vector3(wide, 0.24, Vector2(far, run.y).length()), Vector3(0, run.y * 0.5 - 0.12, far * 0.5), Vector3(-tilt, 0, 0))
	if ropes:
		var m: int = maxi(1, int(far / 2.2))
		for sx2: float in [-1.0, 1.0]:
			var line := PackedVector3Array()
			for k2 in m + 1:
				var f2: float = float(k2) / m
				bx(s, Vector3(0.12, 1.0, 0.12), Vector3(sx2 * (wide * 0.5 - 0.05), run.y * f2 + 0.42, far * f2), wood[1])
				line.append(Vector3(sx2 * (wide * 0.5 - 0.05), run.y * f2 + 0.86, far * f2))
				if k2 < m:
					line.append(Vector3(sx2 * (wide * 0.5 - 0.05), run.y * (f2 + 0.5 / m) + 0.72, far * (f2 + 0.5 / m)))
			var thick: Array = []
			for k3 in line.size():
				thick.append(0.03)
			WorldProps.part(s, MeshKit.tube(line, thick, 5), WorldProps.mat("rope"))
			WorldProps.collider(s, Vector3(0.1, 0.9, Vector2(far, run.y).length()), Vector3(sx2 * (wide * 0.5 - 0.02), run.y * 0.5 + 0.45, far * 0.5), Vector3(-tilt, 0, 0))
	if posts:
		for f3: float in [0.3, 0.7]:
			for sx3: float in [-1.0, 1.0]:
				WorldProps.part(s, MeshKit.column([[-5.0, 0.17, 0.17], [-0.1, 0.14, 0.14]], 8), WorldProps.mat("dark_wood"), Vector3(sx3 * wide * 0.4, run.y * f3, far * f3))


# ---------------------------------------------------------------- the parts of a house

static func window(n: Node3D, pos: Vector3, w: float, h: float, frame: Material, shut: String = "", box: bool = false, turn: float = 0.0) -> void:
	var o := Basis(Vector3.UP, turn)
	var r := Vector3(0, turn, 0)
	bx(n, Vector3(w, h, 0.08), pos, mat("pane"), r, 0.0)
	bx(n, Vector3(0.07, h, 0.12), pos + o * Vector3(0, 0, 0.02), frame, r, 0.0)
	bx(n, Vector3(w, 0.07, 0.12), pos + o * Vector3(0, h * 0.12, 0.02), frame, r, 0.0)
	bx(n, Vector3(w + 0.28, 0.16, 0.2), pos + o * Vector3(0, h * 0.5 + 0.06, 0.04), frame, r)
	bx(n, Vector3(w + 0.34, 0.13, 0.30), pos + o * Vector3(0, -h * 0.5 - 0.05, 0.08), frame, r)
	for sx: float in [-1.0, 1.0]:
		bx(n, Vector3(0.12, h, 0.16), pos + o * Vector3(sx * (w * 0.5 + 0.04), 0, 0.03), frame, r)
		if shut != "":
			bx(n, Vector3(w * 0.46, h + 0.04, 0.06), pos + o * Vector3(sx * (w * 0.74 + 0.10), 0, 0.10), mat(shut), r + Vector3(0, -sx * 0.22, 0))
			for ky: float in [-0.25, 0.25]:
				bx(n, Vector3(w * 0.40, 0.06, 0.05), pos + o * Vector3(sx * (w * 0.74 + 0.10), h * ky, 0.15), WorldProps.mat("dark_wood"), r + Vector3(0, -sx * 0.22, 0))
	if box:
		bx(n, Vector3(w + 0.2, 0.2, 0.28), pos + o * Vector3(0, -h * 0.5 - 0.2, 0.24), mat("pot"), r)
		for k in 4:
			var at: Vector3 = pos + o * Vector3((k - 1.5) * w * 0.28, -h * 0.5 - 0.04, 0.26)
			WorldProps.part(n, _tuft(), mat("leaf"), at, Vector3.ONE * (0.15 + 0.02 * (k % 2)), Vector3(0, k, 0))
			WorldProps.part(n, _bloom(), mat(["d8402c", "f2c23a", "e88ab0", "f4efe2"][(k + int(absf(pos.x * 7.0))) % 4]), at + Vector3(0.03, 0.12, 0.03), Vector3.ONE * 0.06)


static func _tuft() -> Mesh:
	return Foliage.clump(17, Foliage.BROAD, 0.62, 34, 0.34, 2.2, 0.4)


static func _bloom() -> Mesh:
	return WorldProps.mesh("sr_bloom", func() -> Mesh: return MeshKit.gem(5, 1.0, 0.5, 0.5, 0.3))


## A door of planks under a round head, its step, its knocker.
static func door(n: Node3D, pos: Vector3, col: String, frame: Material, w: float = 1.05) -> void:
	bx(n, Vector3(w, 1.95, 0.12), pos + Vector3(0, 0.98, 0), mat(col))
	for k in 3:
		bx(n, Vector3(0.03, 1.8, 0.03), pos + Vector3((k - 1) * w * 0.26, 1.0, 0.07), WorldProps.mat("dark_wood"), Vector3.ZERO, 0.0)
	for y: float in [0.5, 1.55]:
		bx(n, Vector3(w * 0.8, 0.09, 0.05), pos + Vector3(-w * 0.06, y, 0.08), WorldProps.mat("iron"), Vector3.ZERO, 0.0)
	var arch := PackedVector3Array([Vector3(-w * 0.5 - 0.09, 0, 0), Vector3(-w * 0.5 - 0.09, 1.7, 0)])
	for k2 in 7:
		var a: float = PI - PI * (k2 + 1) / 8.0
		arch.append(Vector3(cos(a) * (w * 0.5 + 0.09), 1.75 + sin(a) * 0.52, 0))
	arch.append_array(PackedVector3Array([Vector3(w * 0.5 + 0.09, 1.7, 0), Vector3(w * 0.5 + 0.09, 0, 0)]))
	var fat: Array = []
	for k3 in arch.size():
		fat.append(Vector2(0.13, 0.13))
	WorldProps.part(n, MeshKit.tube(arch, fat, 6, Vector3.BACK), frame, pos + Vector3(0, 0, 0.05))
	WorldProps.part(n, MeshKit.column([[0.0, w * 0.5, 0.04], [0.02, w * 0.5, 0.04]], 12), mat("pane"), pos + Vector3(0, 1.95, 0.02), Vector3(1, 1, 1), Vector3(PI * 0.5, 0, 0)).scale = Vector3(1.0, 1.0, 6.0)
	bx(n, Vector3(w + 0.6, 0.18, 0.7), pos + Vector3(0, 0.05, 0.32), mat("step"))
	WorldProps.part(n, WorldProps.ball(), WorldProps.mat("gold"), pos + Vector3(w * 0.34, 0.95, 0.1), Vector3.ONE * 0.055)


## A stack with a pot on it; returns the top of the pot.
static func chimney(n: Node3D, foot: Vector3, tall: float, m: Material, pots: int = 1) -> Vector3:
	var w: float = 0.5 + 0.32 * pots
	bx(n, Vector3(w, tall, 0.72), foot + Vector3(0, tall * 0.5, 0), m, Vector3.ZERO, 0.03)
	WorldProps.collider(n, Vector3(w, tall, 0.72), foot + Vector3(0, tall * 0.5, 0))
	bx(n, Vector3(w + 0.2, 0.15, 0.92), foot + Vector3(0, tall + 0.03, 0), mat("trim"))
	for k in pots:
		WorldProps.part(n, WorldProps.mesh("sr_cpot", func() -> Mesh: return MeshKit.column([[0.0, 0.15, 0.15], [0.35, 0.11, 0.11], [0.42, 0.15, 0.15], [0.46, 0.15, 0.15]], 10)), mat("pot"), foot + Vector3((k - (pots - 1) * 0.5) * 0.34, tall + 0.08, 0))
	return foot + Vector3(0, tall + 0.5, 0)


## A tub or trough of green stuff.
static func planter(n: Node3D, pos: Vector3, size: Vector3, seed_: int, tall: float = 0.5) -> void:
	bx(n, size, pos + Vector3(0, size.y * 0.5, 0), mat("pot") if seed_ % 2 == 0 else WorldProps.mat("pale_wood"))
	WorldProps.collider(n, size, pos + Vector3(0, size.y * 0.5, 0))
	bx(n, Vector3(size.x - 0.12, 0.06, size.z - 0.12), pos + Vector3(0, size.y, 0), mat("soil"))
	var k := 0
	var x: float = -size.x * 0.5 + 0.22
	while x < size.x * 0.5 - 0.1:
		var g: float = tall * (0.75 + 0.35 * absf(sin(seed_ * 1.7 + k * 2.1)))
		WorldProps.part(n, _tuft(), mat("leaf"), pos + Vector3(x, size.y + g * 0.4, 0.06 * sin(k * 2.0)), Vector3(0.24, g * 0.62, 0.24), Vector3(0, k * 1.3, 0.1 * sin(k)))
		if (k + seed_) % 2 == 0:
			WorldProps.part(n, _bloom(), mat(["d8402c", "f2c23a", "e88ab0", "8a5cc0"][(k + seed_) % 4]), pos + Vector3(x + 0.07, size.y + g * 0.92, 0.12), Vector3.ONE * 0.085)
		x += 0.36
		k += 1


static func awning(n: Node3D, pos: Vector3, w: float, out: float, dye: Color) -> void:
	WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(0, 0.5, 0), Vector3(0, 0.24, out * 0.5), Vector3(0, 0.0, out)]), [Vector2(w * 0.5, 0.03), Vector2(w * 0.51, 0.03), Vector2(w * 0.52, 0.03)], 8, Vector3.RIGHT), WorldProps.cloth(dye, Color(0.96, 0.92, 0.80)), pos)
	for sx: float in [-1.0, 1.0]:
		WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(sx * w * 0.48, -0.35, 0), Vector3(sx * w * 0.48, 0.0, out - 0.05)]), [0.03, 0.03], 5), WorldProps.mat("iron"), pos)


## A board on a bracket at right angles to the wall, a picture on both faces (pic builds it, facing +Z, 0.6 m tall).
static func sign_board(n: Node3D, pos: Vector3, pic: Callable, dye: String = "e8d3a2") -> void:
	WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.08, 0.6), Vector3(0, 0.0, 1.25)]), [0.045, 0.04, 0.035], 6), WorldProps.mat("iron"), pos)
	var s := Node3D.new()
	s.position = pos + Vector3(0, -0.5, 0.72)
	s.rotation.y = PI * 0.5
	n.add_child(s)
	bx(s, Vector3(0.95, 0.85, 0.08), Vector3.ZERO, WorldProps.mat("dark_wood"))
	bx(s, Vector3(0.83, 0.73, 0.11), Vector3.ZERO, mat(dye), Vector3.ZERO, 0.01)
	for turn: float in [0.0, PI]:
		var f := Node3D.new()
		f.rotation.y = turn
		s.add_child(f)
		var e := Node3D.new()
		e.position.z = 0.075
		f.add_child(e)
		pic.call(e)


# ---------------------------------------------------------------- houses

## A house. spec (all optional): w, d, h (walls, from the ground to the eaves or the roof's floor), wall, frame, roof
## ("flat", "gable", "ridge", "turret"), low / high (slate colours), door, shut, boxes, jetty, chimney (count of pots),
## awning (Color), vine, garden, hoist, side (a window in each side), stack_x, seed. Returns the body; its meta "roof" is
## the height of what she would stand on, meta "chimney" the top of its chimney, meta "door" where the door is.
static func house(c: Node3D, p: Vector2, yaw: float, spec: Dictionary) -> StaticBody3D:
	var w: float = spec.get("w", 5.4)
	var d: float = spec.get("d", 5.0)
	var h: float = spec.get("h", 5.6)
	var sd: int = spec.get("seed", 1)
	var wall: Material = mat(spec.get("wall", "lime"))
	var frame: Material = WorldProps.mat(spec.get("frame", "dark_wood")) if spec.get("frame", "dark_wood") != "trim" else mat("trim")
	var shut: String = spec.get("shut", "")
	var boxes: bool = spec.get("boxes", false)
	var b := body(c, Vector3(p.x, c.height_at(p.x, p.y), p.y), yaw)
	var floors: int = maxi(1, int(round(h / 2.75)))
	var fh: float = h / floors
	var hz: float = d * 0.5
	bx(b, Vector3(w + 0.16, 1.7, d + 0.16), Vector3(0, -0.25, 0), mat("quay" if sd % 3 == 0 else "hill"), Vector3.ZERO, 0.04)
	var jet: float = 0.35 if spec.get("jetty", false) and floors > 1 else 0.0
	if jet > 0.0:
		bx(b, Vector3(w, fh + 0.4, d), Vector3(0, fh * 0.5 - 0.2, 0), mat("quay"), Vector3.ZERO, 0.04)
		bx(b, Vector3(w + 0.3, h - fh, d + jet * 2.0), Vector3(0, fh + (h - fh) * 0.5, 0), wall, Vector3.ZERO, 0.04)
		hz += jet
		var timber: Material = WorldProps.mat("dark_wood")
		for sz: float in [-1.0, 1.0]:
			bx(b, Vector3(w + 0.5, 0.24, 0.2), Vector3(0, fh, sz * hz), timber)
			bx(b, Vector3(w + 0.5, 0.2, 0.18), Vector3(0, h - 0.1, sz * hz), timber)
			for sx: float in [-1.0, 1.0]:
				bx(b, Vector3(0.22, h - fh, 0.22), Vector3(sx * (w * 0.5 + 0.1), fh + (h - fh) * 0.5, sz * hz), timber)
				bx(b, Vector3(0.14, 1.5, 0.12), Vector3(sx * w * 0.36, fh + 0.75, sz * (hz + 0.02)), timber, Vector3(0, 0, sx * sz * 0.62))
				bx(b, Vector3(0.18, 0.18, 0.7), Vector3(sx * w * 0.38, fh - 0.18, sz * (d * 0.5 + 0.12)), timber, Vector3(sz * 0.6, 0, 0))
	else:
		bx(b, Vector3(w, h + 0.4, d), Vector3(0, h * 0.5 - 0.2, 0), wall, Vector3.ZERO, 0.04)
		if spec.get("frame", "") == "trim":
			# dressed corners and a string course
			for sx2: float in [-1.0, 1.0]:
				var y: float = 0.6
				var q := 0
				while y < h - 0.3:
					bx(b, Vector3(0.62 if q % 2 == 0 else 0.4, 0.42, 0.2), Vector3(sx2 * (w * 0.5 - (0.28 if q % 2 == 0 else 0.17)), y + 0.2, hz), mat("trim"))
					y += 0.46
					q += 1
			for k in range(1, floors):
				bx(b, Vector3(w + 0.1, 0.2, 0.2), Vector3(0, fh * k, hz), mat("trim"))
	WorldProps.collider(b, Vector3(w + (0.3 if jet > 0.0 else 0.0), h + 1.0, d + jet * 2.0), Vector3(0, h * 0.5 - 0.5, 0))
	# the front: a door to one side, windows wherever there is room
	var dx: float = [-0.24, 0.24, 0.0][sd % 3] * w
	if spec.has("door_x"):
		dx = spec["door_x"]
	if not spec.get("no_door", false):
		door(b, Vector3(dx, 0.0, d * 0.5 + 0.02), spec.get("door", "3a6b5c"), frame)
	b.set_meta("door", Vector3(dx, 0.0, d * 0.5))
	for f in floors:
		var z: float = d * 0.5 + 0.02 if f == 0 else hz + 0.02
		var wy: float = fh * f + 1.62
		var ww: float = 0.72
		var wh: float = 1.0 if f < floors - 1 or floors == 1 else 0.86
		var cols: int = maxi(1, int(w / 2.0))
		for k2 in cols:
			var x: float = ((k2 + 0.5) / cols - 0.5) * w * 0.94
			if f == 0 and absf(x - dx) < 1.25 and not spec.get("no_door", false):
				continue
			window(b, Vector3(x, wy, z), ww, wh, frame, shut if cols * 1.9 < w + 0.5 or f > 0 and cols < 3 else "", boxes and (k2 + f + sd) % 2 == 0)
		if f > 0 or sd % 2 == 0:
			window(b, Vector3(0.6 * (1 if sd % 2 == 0 else -1), wy, -(d * 0.5 if f == 0 else hz) - 0.02), ww, wh, frame, "", false, PI)
		if spec.get("side", true) and f > 0:
			for sx3: float in [-1.0, 1.0]:
				window(b, Vector3(sx3 * (w * 0.5 + (0.17 if jet > 0.0 else 0.02)), wy, 0.4), ww, wh, frame, "", false, sx3 * PI * 0.5)
	if spec.has("awning"):
		awning(b, Vector3(-dx * 0.8, fh - 0.35, d * 0.5 + 0.05), w * 0.5, 1.2, spec["awning"])
	if spec.get("vine", false):
		Masonry.ivy(b, Vector3((-0.3 if dx > 0.0 else 0.3) * w, 0.1, d * 0.5 + 0.05), 0.0, w * 0.5, h * 0.9, sd * 7, 200)
	var top: float = h
	var stone: Material = mat("quay") if sd % 2 == 0 else mat("brick")
	var stack: Vector3 = Vector3(float(spec.get("stack_x", w * 0.30 * (1.0 if dx <= 0.0 else -1.0))), h - 0.1, -d * 0.22)
	var pots: int = spec.get("chimney", 1)
	match spec.get("roof", "flat"):
		"flat":
			bx(b, Vector3(w + 0.1, 0.16, d + jet * 2.0 + 0.1), Vector3(0, h + 0.02, 0), mat("deck"), Vector3.ZERO, 0.0)
			top = h + 0.1
			WorldProps.collider(b, Vector3(w + 0.1, 0.3, d + jet * 2.0 + 0.1), Vector3(0, h - 0.05, 0))
			for e: Array in [[Vector3(w + 0.3, 0.34, 0.38), Vector3(0, h + 0.17, hz - 0.05)], [Vector3(w + 0.3, 0.34, 0.38), Vector3(0, h + 0.17, -hz + 0.05)], [Vector3(0.38, 0.34, d + jet * 2.0), Vector3(w * 0.5 - 0.05, h + 0.17, 0)], [Vector3(0.38, 0.34, d + jet * 2.0), Vector3(-w * 0.5 + 0.05, h + 0.17, 0)]]:
				bx(b, e[0], e[1], wall)
				bx(b, (e[0] as Vector3) * Vector3(1, 0, 1) + Vector3(0.1, 0.1, 0.1), (e[1] as Vector3) + Vector3(0, 0.2, 0), mat("trim"))
				WorldProps.collider(b, (e[0] as Vector3) + Vector3(0, 0.1, 0), (e[1] as Vector3) + Vector3(0, 0.05, 0))
			if spec.get("garden", sd % 2 == 0):
				planter(b, Vector3(-w * 0.18, top, hz - 0.62), Vector3(w * 0.44, 0.34, 0.5), sd, 0.55)
				planter(b, Vector3(-signf(stack.x) * (w * 0.5 - 0.6), top, -hz * 0.25), Vector3(0.62, 0.42, 0.62), sd + 1, 0.8)
		"gable":           # the pointed end to the street
			Masonry.gable(b, Vector3(0, h, hz), w + (0.3 if jet > 0.0 else 0.0), w * float(spec.get("pitch", 0.62)), d + jet * 2.0, wall, mat("trim"), spec.get("low", Color(0.52, 0.20, 0.13)), spec.get("high", Color(0.78, 0.36, 0.22)), true)
			window(b, Vector3(0, h + w * 0.2, hz + 0.04), 0.6, 0.8, frame)
			stack.y = h
			top = h + w * float(spec.get("pitch", 0.62))
			if spec.get("hoist", false):
				bx(b, Vector3(0.2, 0.24, 1.7), Vector3(0, h + w * 0.42, hz + 0.6), WorldProps.mat("dark_wood"))
				WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, h + w * 0.42, hz + 1.3), Vector3(0.02, h - 1.3, hz + 1.3)]), [0.025, 0.025], 5), WorldProps.mat("rope"))
				WorldProps.part(b, MeshKit.ring(0.1, 0.1, Vector2(0.03, 0.03), 10), WorldProps.mat("iron"), Vector3(0.02, h - 1.4, hz + 1.3), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
		"ridge":           # the long side to the street
			_ridge_roof(b, w + 0.9, hz + 0.55, h, d * float(spec.get("pitch", 0.52)), wall, w, spec.get("low", Color(0.52, 0.20, 0.13)), spec.get("high", Color(0.78, 0.36, 0.22)), sd)
			stack.y = h
			top = h + d * float(spec.get("pitch", 0.52))
			if spec.get("dormer", false):
				var dz: float = hz * 0.45
				bx(b, Vector3(1.3, 1.5, 1.6), Vector3(-stack.x * 0.6, h + 0.75, dz), wall)
				window(b, Vector3(-stack.x * 0.6, h + 0.85, dz + 0.82), 0.66, 0.8, frame)
				bx(b, Vector3(1.0, 0.12, 2.1), Vector3(-stack.x * 0.6 - 0.42, h + 1.72, dz), mat("deck"), Vector3(0, 0, 0.62))
				bx(b, Vector3(1.0, 0.12, 2.1), Vector3(-stack.x * 0.6 + 0.42, h + 1.72, dz), mat("deck"), Vector3(0, 0, -0.62))
				WorldProps.collider(b, Vector3(1.3, 1.9, 1.6), Vector3(-stack.x * 0.6, h + 0.95, dz))
	if pots > 0:
		var tall: float = 1.7 if spec.get("roof", "flat") == "flat" else (top - h) + 0.7
		b.set_meta("chimney", chimney(b, stack, tall, stone, pots))
	b.set_meta("roof", top)
	return b


## A two-pitch slate roof with its ridge along x.
static func _ridge_roof(b: Node3D, long: float, hd: float, y: float, rise: float, wall: Material, w: float, low: Color, high: Color, seed_: int) -> void:
	var f := VillageHomes.Faces.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 13 + 5
	var hw: float = long * 0.5
	for sz: float in [1.0, -1.0]:
		var eave := Vector3(-hw * sz, y - 0.2, sz * hd)
		var up := Vector3(0, rise + 0.2, -sz * hd)
		Masonry.slates(f, eave, Vector3(long * sz, 0, 0), up, Vector3(0, hd, sz * rise).normalized(), 0.6, 0.6, rng, low, high)
		f.poly([eave, eave + Vector3(long * sz, 0, 0), eave + Vector3(long * sz, 0, 0) + up, eave + up], Vector3(0, -hd, -sz * rise), Color(0.14, 0.10, 0.09))
	WorldProps.part(b, f.mesh(), Masonry.mat("slate"))
	var g := VillageHomes.Faces.new()
	for sx: float in [-1.0, 1.0]:
		g.poly([Vector3(sx * w * 0.5, y - 0.2, -hd + 0.5), Vector3(sx * w * 0.5, y - 0.2, hd - 0.5), Vector3(sx * w * 0.5, y + rise * 0.92, 0)], Vector3(sx, 0, 0), Color.WHITE)
	WorldProps.part(b, g.plain(), wall)
	for sx2: float in [-1.0, 1.0]:                # barge boards
		for sz2: float in [-1.0, 1.0]:
			bx(b, Vector3(0.12, 0.26, Vector2(hd, rise).length() + 0.1), Vector3(sx2 * hw, y + rise * 0.5 - 0.02, sz2 * hd * 0.5), WorldProps.mat("dark_wood"), Vector3(sz2 * atan2(rise + 0.2, hd), 0, 0))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-hw, y + rise + 0.12, 0), Vector3(0, y + rise + 0.05, 0), Vector3(hw, y + rise + 0.12, 0)]), [0.15, 0.14, 0.15], 7), mat("trim"))
	Masonry.hull(b, PackedVector3Array([Vector3(-hw, y - 0.12, -hd), Vector3(hw, y - 0.12, -hd), Vector3(-hw, y - 0.12, hd), Vector3(hw, y - 0.12, hd), Vector3(-hw, y + rise + 0.1, 0), Vector3(hw, y + rise + 0.1, 0)]), Vector3.ZERO)


## A lamp on an iron arm, from a wall (or, with `post`, on a post of its own). `town` registers its light for the dusk.
static func lamp(town: Outdoor, n: Node3D, pos: Vector3, post: float = 0.0, reach: float = 9.0) -> void:
	if post > 0.0:
		WorldProps.part(n, WorldProps.mesh("sr_post%.1f" % post, func() -> Mesh: return MeshKit.column([[-0.3, 0.16, 0.16], [0.15, 0.15, 0.15], [0.3, 0.07, 0.07], [post, 0.055, 0.055]], 9)), WorldProps.mat("iron"), pos)
		WorldProps.cyl(n, 0.1, post, pos)
		pos.y += post
	else:
		WorldProps.part(n, WorldProps.mesh("sr_arm", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(0, 0.1, -0.5), Vector3(0, 0.42, -0.2), Vector3(0, 0.38, 0.0)]), [0.035, 0.03, 0.025], 6)), WorldProps.mat("iron"), pos)
	WorldProps.part(n, WorldProps.mesh("sr_gem", func() -> Mesh: return MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2)), mat("lamp"), pos + Vector3(0, 0.2, 0), Vector3(0.2, 0.22, 0.2))
	WorldProps.part(n, WorldProps.mesh("sr_cap", func() -> Mesh: return MeshKit.column([[0.0, 0.2, 0.2], [0.16, 0.03, 0.03]], 8)), WorldProps.mat("iron"), pos + Vector3(0, 0.38, 0))
	town.lamp_light(n, pos + Vector3(0, 0.2, 0), mat("lamp"), reach)
