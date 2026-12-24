class_name SdfMesher
extends RefCounted
## Turns a signed-distance field into one continuous smooth mesh (naive surface nets).
## Used for organic forms where separate primitives would show seams.


static func smin(a: float, b: float, k: float) -> float:
	var h: float = maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


static func ellipsoid(p: Vector3, c: Vector3, r: Vector3) -> float:
	var q: Vector3 = p - c
	var k0: float = (q / r).length()
	var k1: float = (q / (r * r)).length()
	return k0 * (k0 - 1.0) / k1 if k1 > 0.0001 else -minf(r.x, minf(r.y, r.z))


## Capsule whose radius tapers from ra to rb.
static func cone(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ab: Vector3 = b - a
	var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return (p - (a + ab * t)).length() - lerpf(ra, rb, t)


static func mesh(field: Callable, box: AABB, cell: float) -> ArrayMesh:
	var nx: int = int(ceil(box.size.x / cell)) + 1
	var ny: int = int(ceil(box.size.y / cell)) + 1
	var nz: int = int(ceil(box.size.z / cell)) + 1
	var vals := PackedFloat32Array()
	vals.resize(nx * ny * nz)
	var o: Vector3 = box.position
	for k in nz:
		for j in ny:
			for i in nx:
				vals[(k * ny + j) * nx + i] = field.call(o + Vector3(i, j, k) * cell)
	var cx: int = nx - 1
	var cy: int = ny - 1
	var cz: int = nz - 1
	var cell_vert := PackedInt32Array()
	cell_vert.resize(cx * cy * cz)
	cell_vert.fill(-1)
	var verts := PackedVector3Array()
	var corner: Array[Vector3] = [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(0, 1, 1), Vector3(1, 1, 1)]
	var edges: Array = [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
	var cv: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for k in cz:
		for j in cy:
			for i in cx:
				var base: int = (k * ny + j) * nx + i
				cv[0] = vals[base]
				cv[1] = vals[base + 1]
				cv[2] = vals[base + nx]
				cv[3] = vals[base + nx + 1]
				cv[4] = vals[base + nx * ny]
				cv[5] = vals[base + nx * ny + 1]
				cv[6] = vals[base + nx * ny + nx]
				cv[7] = vals[base + nx * ny + nx + 1]
				var neg: int = 0
				for c in 8:
					if cv[c] < 0.0:
						neg += 1
				if neg == 0 or neg == 8:
					continue
				var sum := Vector3.ZERO
				var count: int = 0
				for e: Array in edges:
					var va: float = cv[e[0]]
					var vb: float = cv[e[1]]
					if (va < 0.0) != (vb < 0.0):
						sum += corner[e[0]].lerp(corner[e[1]], va / (va - vb))
						count += 1
				cell_vert[(k * cy + j) * cx + i] = verts.size()
				verts.append(o + (Vector3(i, j, k) + sum / count) * cell)
	# normals from the field gradient
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	var eps: float = cell * 0.5
	for v in verts.size():
		var p: Vector3 = verts[v]
		normals[v] = Vector3(
			field.call(p + Vector3(eps, 0, 0)) - field.call(p - Vector3(eps, 0, 0)),
			field.call(p + Vector3(0, eps, 0)) - field.call(p - Vector3(0, eps, 0)),
			field.call(p + Vector3(0, 0, eps)) - field.call(p - Vector3(0, 0, eps))).normalized()
	# one quad per grid edge that crosses the surface
	var idx := PackedInt32Array()
	var steps: Array[int] = [1, nx, nx * ny]
	for k in range(1, cz):
		for j in range(1, cy):
			for i in range(1, cx):
				var s0: float = vals[(k * ny + j) * nx + i]
				for axis in 3:
					var s1: float = vals[(k * ny + j) * nx + i + steps[axis]]
					if (s0 < 0.0) == (s1 < 0.0):
						continue
					var q: Array[int] = []
					for d: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
						var ci: int = i
						var cj: int = j
						var ck: int = k
						if axis == 0:
							cj -= d[0]
							ck -= d[1]
						elif axis == 1:
							ci -= d[0]
							ck -= d[1]
						else:
							ci -= d[0]
							cj -= d[1]
						q.append(cell_vert[(ck * cy + cj) * cx + ci])
					if q.has(-1):
						continue
					for t: Array in [[0, 1, 2], [0, 2, 3]]:
						var a: int = q[t[0]]
						var b: int = q[t[1]]
						var c: int = q[t[2]]
						var fn: Vector3 = (verts[c] - verts[a]).cross(verts[b] - verts[a])
						if fn.dot(normals[a] + normals[b] + normals[c]) < 0.0:
							idx.append_array(PackedInt32Array([a, c, b]))
						else:
							idx.append_array(PackedInt32Array([a, b, c]))
	var uvs := PackedVector2Array()
	uvs.resize(verts.size())
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Meshes are cached on disk, keyed by a string (usually a hash of the source that defines the field).
static func cached(name: String, key: String, build: Callable) -> ArrayMesh:
	var dir := "user://sdf_cache"
	DirAccess.make_dir_recursive_absolute(dir)
	var path := "%s/%s_%s.res" % [dir, name, key]
	if ResourceLoader.exists(path):
		var m: ArrayMesh = ResourceLoader.load(path)
		if m:
			return m
	var t0: int = Time.get_ticks_msec()
	var mesh_out: ArrayMesh = build.call()
	ResourceSaver.save(mesh_out, path)
	print("SdfMesher: built %s in %d ms" % [name, Time.get_ticks_msec() - t0])
	return mesh_out
