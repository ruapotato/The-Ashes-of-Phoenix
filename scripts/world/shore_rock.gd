class_name ShoreRock
extends RefCounted
## Rock with an inside: a field of rounded shapes, added and taken away, meshed in chunks on the worker threads.
## Shapes (applied in order):
##   {"at": Vector3, "r": Vector3}                                 an ellipsoid
##   {"a": Vector3, "b": Vector3, "ra": float, "rb": float}        a tapering bar
##   any may have "floor": y (cut flat below it), "roof": y (cut flat above), "k": blend width, "cut": true (takes away),
##   "rough": how much noise bites into it (default 1)
## carve(shapes, box, cell, hollow): `hollow` = the shapes are the AIR (a cave) rather than the rock.

const CHUNK := 18


static func _shape(s: Dictionary, p: Vector3) -> float:
	var d: float
	if s.has("at"):
		var q: Vector3 = p - (s["at"] as Vector3)
		var r: Vector3 = s["r"]
		var k0: float = (q / r).length()
		var k1: float = (q / (r * r)).length()
		d = k0 * (k0 - 1.0) / k1 if k1 > 0.0001 else -minf(r.x, minf(r.y, r.z))
	else:
		var a: Vector3 = s["a"]
		var ab: Vector3 = (s["b"] as Vector3) - a
		var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = p.distance_to(a + ab * t) - lerpf(float(s["ra"]), float(s["rb"]), t)
	return d


static func _bounds(s: Dictionary) -> AABB:
	var b: AABB
	if s.has("at"):
		b = AABB((s["at"] as Vector3) - (s["r"] as Vector3), (s["r"] as Vector3) * 2.0)
	else:
		var r: float = maxf(float(s["ra"]), float(s["rb"]))
		b = AABB(s["a"], Vector3.ZERO).expand(s["b"]).grow(r)
	return b.grow(2.6 + float(s.get("k", 1.2)))


static func _chunk(shapes: Array, o: Vector3, n: Vector3i, cell: float, hollow: bool, lump: float) -> Array:
	var nz := FastNoiseLite.new()
	nz.seed = 404
	nz.frequency = 0.16
	nz.fractal_octaves = 3
	var nx: int = n.x
	var ny: int = n.y
	var nzz: int = n.z
	var vals := PackedFloat32Array()
	vals.resize(nx * ny * nzz)
	vals.fill(9.0)
	var here := AABB(o, Vector3(nx - 1, ny - 1, nzz - 1) * cell)
	for s: Dictionary in shapes:
		var b: AABB = _bounds(s)
		if not b.intersects(here):
			continue
		var lo: Vector3 = ((b.position - o) / cell).floor()
		var hi: Vector3 = ((b.end - o) / cell).ceil()
		var i0: int = clampi(int(lo.x), 0, nx - 1)
		var i1: int = clampi(int(hi.x), 0, nx - 1)
		var j0: int = clampi(int(lo.y), 0, ny - 1)
		var j1: int = clampi(int(hi.y), 0, ny - 1)
		var k0: int = clampi(int(lo.z), 0, nzz - 1)
		var k1: int = clampi(int(hi.z), 0, nzz - 1)
		var kk: float = float(s.get("k", 1.2))
		var cut: bool = s.get("cut", false)
		var rough: float = float(s.get("rough", 1.0)) * lump
		var fl: float = float(s.get("floor", -1e6))
		var rf: float = float(s.get("roof", 1e6))
		for k in range(k0, k1 + 1):
			for j in range(j0, j1 + 1):
				var row: int = (k * ny + j) * nx
				for i in range(i0, i1 + 1):
					var p: Vector3 = o + Vector3(i, j, k) * cell
					var d: float = _shape(s, p)
					if d > 2.6 + kk:
						continue
					if d > -3.0:
						d += nz.get_noise_3dv(p) * rough
					d = maxf(d, maxf(fl - p.y, p.y - rf))
					var v: float = vals[row + i]
					if cut:
						vals[row + i] = maxf(v, -d)
					else:
						var h: float = maxf(kk - absf(v - d), 0.0) / kk
						# (a level floor is never blended: it would sag where two rooms meet)
						vals[row + i] = minf(v, d) - (0.0 if d == fl - p.y else h * h * kk * 0.25)
	var cx: int = nx - 1
	var cy: int = ny - 1
	var cz: int = nzz - 1
	var at := PackedInt32Array()
	at.resize(cx * cy * cz)
	at.fill(-1)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var sheet: int = nx * ny
	var sg: float = -1.0 if hollow else 1.0
	for k in cz:
		for j in cy:
			for i in cx:
				var q: int = k * sheet + j * nx + i
				var c0: float = vals[q]
				var c1: float = vals[q + 1]
				var c2: float = vals[q + nx]
				var c3: float = vals[q + nx + 1]
				var c4: float = vals[q + sheet]
				var c5: float = vals[q + sheet + 1]
				var c6: float = vals[q + sheet + nx]
				var c7: float = vals[q + sheet + nx + 1]
				if c0 < 0.0:
					if c1 < 0.0 and c2 < 0.0 and c3 < 0.0 and c4 < 0.0 and c5 < 0.0 and c6 < 0.0 and c7 < 0.0:
						continue
				elif c1 >= 0.0 and c2 >= 0.0 and c3 >= 0.0 and c4 >= 0.0 and c5 >= 0.0 and c6 >= 0.0 and c7 >= 0.0:
					continue
				var sum := Vector3.ZERO
				var m := 0
				if (c0 < 0.0) != (c1 < 0.0):
					sum += Vector3(c0 / (c0 - c1), 0, 0)
					m += 1
				if (c2 < 0.0) != (c3 < 0.0):
					sum += Vector3(c2 / (c2 - c3), 1, 0)
					m += 1
				if (c4 < 0.0) != (c5 < 0.0):
					sum += Vector3(c4 / (c4 - c5), 0, 1)
					m += 1
				if (c6 < 0.0) != (c7 < 0.0):
					sum += Vector3(c6 / (c6 - c7), 1, 1)
					m += 1
				if (c0 < 0.0) != (c2 < 0.0):
					sum += Vector3(0, c0 / (c0 - c2), 0)
					m += 1
				if (c1 < 0.0) != (c3 < 0.0):
					sum += Vector3(1, c1 / (c1 - c3), 0)
					m += 1
				if (c4 < 0.0) != (c6 < 0.0):
					sum += Vector3(0, c4 / (c4 - c6), 1)
					m += 1
				if (c5 < 0.0) != (c7 < 0.0):
					sum += Vector3(1, c5 / (c5 - c7), 1)
					m += 1
				if (c0 < 0.0) != (c4 < 0.0):
					sum += Vector3(0, 0, c0 / (c0 - c4))
					m += 1
				if (c1 < 0.0) != (c5 < 0.0):
					sum += Vector3(1, 0, c1 / (c1 - c5))
					m += 1
				if (c2 < 0.0) != (c6 < 0.0):
					sum += Vector3(0, 1, c2 / (c2 - c6))
					m += 1
				if (c3 < 0.0) != (c7 < 0.0):
					sum += Vector3(1, 1, c3 / (c3 - c7))
					m += 1
				at[(k * cy + j) * cx + i] = verts.size()
				verts.append(o + (Vector3(i, j, k) + sum / m) * cell)
				var g := Vector3(c1 + c3 + c5 + c7 - c0 - c2 - c4 - c6, c2 + c3 + c6 + c7 - c0 - c1 - c4 - c5, c4 + c5 + c6 + c7 - c0 - c1 - c2 - c3)
				normals.append(g.normalized() * sg)
	var idx := PackedInt32Array()
	for k in range(1, cz):
		for j in range(1, cy):
			for i in range(1, cx):
				var q2: int = k * sheet + j * nx + i
				var s0: bool = vals[q2] < 0.0
				var e: int = (k * cy + j) * cx + i
				if s0 != (vals[q2 + 1] < 0.0):
					_quad(idx, at[e], at[e - cx], at[e - cx - cx * cy], at[e - cx * cy], s0 != hollow)
				if s0 != (vals[q2 + nx] < 0.0):
					_quad(idx, at[e], at[e - cx * cy], at[e - 1 - cx * cy], at[e - 1], s0 != hollow)
				if s0 != (vals[q2 + sheet] < 0.0):
					_quad(idx, at[e], at[e - 1], at[e - 1 - cx], at[e - cx], s0 != hollow)
	return [verts, normals, idx]


static func _quad(idx: PackedInt32Array, a: int, b: int, c: int, d: int, way: bool) -> void:
	if a < 0 or b < 0 or c < 0 or d < 0:
		return
	if way:
		idx.append_array(PackedInt32Array([a, c, b, a, d, c]))
	else:
		idx.append_array(PackedInt32Array([a, b, c, a, c, d]))


## The meshes, one to a chunk (empty chunks left out).
static func carve(shapes: Array, box: AABB, cell: float, hollow: bool = false, lump: float = 0.9) -> Array[ArrayMesh]:
	var jobs: Array = []
	var total := Vector3i((box.size / cell).ceil())
	for k in range(0, total.z, CHUNK):
		for j in range(0, total.y, CHUNK):
			for i in range(0, total.x, CHUNK):
				jobs.append(box.position + Vector3(i, j, k) * cell)
	var got: Array = []
	got.resize(jobs.size())
	var n := Vector3i(CHUNK + 2, CHUNK + 2, CHUNK + 2)
	var id: int = WorkerThreadPool.add_group_task(func(q: int) -> void: got[q] = _chunk(shapes, jobs[q], n, cell, hollow, lump), jobs.size(), -1, true, "shore rock")
	WorkerThreadPool.wait_for_group_task_completion(id)
	var out: Array[ArrayMesh] = []
	for g: Array in got:
		if (g[2] as PackedInt32Array).is_empty():
			continue
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = g[0]
		arr[Mesh.ARRAY_NORMAL] = g[1]
		arr[Mesh.ARRAY_INDEX] = g[2]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.append(m)
	return out


## The same, as one solid body standing in `parent`.
static func body(parent: Node3D, meshes: Array[ArrayMesh], material: Material) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.set_meta("nobake", true)
	for m in meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = material
		b.add_child(mi)
		var cs := CollisionShape3D.new()
		# (one-sided on purpose: a feeler that starts inside the rock must not find the far side of a hollow and call
		# it a bank to climb out on)
		var sh: ConcavePolygonShape3D = m.create_trimesh_shape()
		cs.shape = sh
		b.add_child(cs)
	parent.add_child(b)
	return b
