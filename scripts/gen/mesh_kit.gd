class_name MeshKit
extends RefCounted
## Procedural mesh helpers. Every model in the game is assembled from these.


## Builds an indexed, smooth-shaded mesh; normals are computed here.
static func build(verts: PackedVector3Array, uvs: PackedVector2Array, idx: PackedInt32Array, colors: PackedColorArray = PackedColorArray()) -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for i in range(0, idx.size(), 3):
		var a: Vector3 = verts[idx[i]]
		var b: Vector3 = verts[idx[i + 1]]
		var c: Vector3 = verts[idx[i + 2]]
		var fn: Vector3 = (c - a).cross(b - a)
		normals[idx[i]] += fn
		normals[idx[i + 1]] += fn
		normals[idx[i + 2]] += fn
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length_squared() > 0.0 else Vector3.UP
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	if colors.size() == verts.size():
		arr[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## Sweeps an elliptical cross-section along a path.
## radii: one entry per point, float or Vector2(width, depth). Width lies along `hint`.
## UV.y runs 0 -> 1 from the first point to the last.
static func tube(points: PackedVector3Array, radii: Array, segs: int = 14, hint: Vector3 = Vector3.RIGHT, cap_start: bool = true, cap_end: bool = true) -> ArrayMesh:
	var n: int = points.size()
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var nrm := Vector3.ZERO
	for i in n:
		var t: Vector3
		if i == 0:
			t = points[1] - points[0]
		elif i == n - 1:
			t = points[i] - points[i - 1]
		else:
			t = points[i + 1] - points[i - 1]
		t = t.normalized()
		if i == 0:
			nrm = hint - t * hint.dot(t)
			if nrm.length() < 0.001:
				nrm = Vector3.FORWARD - t * Vector3.FORWARD.dot(t)
		else:
			nrm = nrm - t * nrm.dot(t)
		nrm = nrm.normalized()
		var bin: Vector3 = t.cross(nrm)
		var rv: Variant = radii[i]
		var r: Vector2 = rv if rv is Vector2 else Vector2(rv, rv)
		for j in segs:
			var a: float = TAU * j / segs
			verts.append(points[i] + nrm * cos(a) * r.x + bin * sin(a) * r.y)
			uvs.append(Vector2(float(j) / segs, float(i) / (n - 1)))
	for i in n - 1:
		for j in segs:
			var j2: int = (j + 1) % segs
			var a0: int = i * segs + j
			var b0: int = i * segs + j2
			var c0: int = (i + 1) * segs + j
			var d0: int = (i + 1) * segs + j2
			idx.append_array(PackedInt32Array([a0, c0, d0, a0, d0, b0]))
	if cap_start:
		verts.append(points[0])
		uvs.append(Vector2(0.5, 0.0))
		var ci: int = verts.size() - 1
		for j in segs:
			idx.append_array(PackedInt32Array([ci, j, (j + 1) % segs]))
	if cap_end:
		verts.append(points[n - 1])
		uvs.append(Vector2(0.5, 1.0))
		var ce: int = verts.size() - 1
		var base: int = (n - 1) * segs
		for j in segs:
			idx.append_array(PackedInt32Array([ce, base + (j + 1) % segs, base + j]))
	return build(verts, uvs, idx)


## Vertical lathe-like shape: profile entries are [y, width, depth].
static func column(profile: Array, segs: int = 20, cap_start: bool = true, cap_end: bool = true) -> ArrayMesh:
	var pts := PackedVector3Array()
	var radii: Array = []
	for e: Array in profile:
		pts.append(Vector3(0, e[0], 0))
		radii.append(Vector2(e[1], e[2]))
	return tube(pts, radii, segs, Vector3.RIGHT, cap_start, cap_end)


## Sculpted vertical shape with a different front / back depth per ring.
## profile entries: [y, half_width, front_depth, back_depth, z_offset = 0, cleft = 0, fullness = 2]
## The front half is an ellipse. The back half is a super-ellipse (fullness > 2 keeps the depth out
## toward the sides, giving two full rounded forms) with a narrow cleft cut down the centre line.
static func shaped_column(profile: Array, segs: int = 28) -> ArrayMesh:
	var n: int = profile.size()
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in n:
		var e: Array = profile[i]
		var zo: float = e[4] if e.size() > 4 else 0.0
		var cleft: float = e[5] if e.size() > 5 else 0.0
		var full: float = e[6] if e.size() > 6 else 2.0
		for j in segs:
			var a: float = TAU * j / segs
			var ca: float = cos(a)
			var sa: float = sin(a)
			var z: float = -sa * e[2]
			if sa > 0.0:
				var u: float = absf(ca)
				z = -e[3] * sqrt(maxf(0.0, 1.0 - pow(u, full))) * (1.0 - cleft * exp(-pow(u / 0.15, 2.0)))
			verts.append(Vector3(ca * e[1], e[0], zo + z))
			uvs.append(Vector2(float(j) / segs, float(i) / (n - 1)))
	for i in n - 1:
		for j in segs:
			var j2: int = (j + 1) % segs
			var a0: int = i * segs + j
			var b0: int = i * segs + j2
			var c0: int = (i + 1) * segs + j
			var d0: int = (i + 1) * segs + j2
			idx.append_array(PackedInt32Array([a0, c0, d0, a0, d0, b0]))
	var first: Array = profile[0]
	var last: Array = profile[n - 1]
	verts.append(Vector3(0, first[0], first[4] if first.size() > 4 else 0.0))
	uvs.append(Vector2(0.5, 0.0))
	var ci: int = verts.size() - 1
	for j in segs:
		idx.append_array(PackedInt32Array([ci, j, (j + 1) % segs]))
	verts.append(Vector3(0, last[0], last[4] if last.size() > 4 else 0.0))
	uvs.append(Vector2(0.5, 1.0))
	var ce: int = verts.size() - 1
	var base: int = (n - 1) * segs
	for j in segs:
		idx.append_array(PackedInt32Array([ce, base + (j + 1) % segs, base + j]))
	return build(verts, uvs, idx)


## Grass clump: thin curved blades fanned around a root.
## UV.y = root(0) -> tip(1); UV2.x = per-blade random; UV2.y = height above root (m).
static func grass_clump(blades: int = 9, segs: int = 2, height: float = 0.36, radius: float = 0.10, seed_: int = 1234, wide: float = 1.0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idx := PackedInt32Array()
	var sink: float = 0.03
	for b in blades:
		var ang: float = TAU * (float(b) + rng.randf_range(-0.3, 0.3)) / float(blades)
		var r: float = radius * sqrt(rng.randf_range(0.05, 1.0))
		var root := Vector3(cos(ang) * r, -sink, sin(ang) * r)
		var facing: float = rng.randf() * TAU
		var side := Vector3(cos(facing), 0.0, sin(facing))
		var face_n := Vector3(-side.z, 0.0, side.x)
		var out := Vector3(root.x, 0.0, root.z)
		out = out.normalized() if out.length() > 0.001 else face_n
		var lean_dir: Vector3 = (out * 0.7 + face_n * rng.randf_range(-0.6, 0.6)).normalized()
		var h: float = height * rng.randf_range(0.55, 1.0)
		var lean: float = h * rng.randf_range(0.15, 0.55)
		var w: float = rng.randf_range(0.009, 0.014) * wide
		var twist: float = rng.randf_range(-0.6, 0.6)
		var brand: float = rng.randf()
		var rows: int = segs + 1
		var base: int = verts.size()
		for i in rows + 1:
			var t: float = float(i) / float(rows)
			var p: Vector3 = root + Vector3(0.0, h * t, 0.0) + lean_dir * lean * t * t
			p.y -= lean * 0.35 * t * t
			var tangent: Vector3 = (Vector3(0.0, h, 0.0) + lean_dir * lean * 2.0 * t).normalized()
			var sd: Vector3 = side.rotated(Vector3.UP, twist * t)
			var nn: Vector3 = sd.cross(tangent).normalized()
			if nn.dot(lean_dir) < 0.0:
				nn = -nn
			if i == rows:
				verts.append(p)
				norms.append(nn)
				uvs.append(Vector2(0.5, 1.0))
				uv2s.append(Vector2(brand, p.y + sink))
			else:
				var hw: float = w * (1.0 - pow(t, 1.4) * 0.85)
				for k in 2:
					var sg: float = -1.0 if k == 0 else 1.0
					verts.append(p + sd * hw * sg)
					norms.append((nn + sd * sg * 0.35).normalized())
					uvs.append(Vector2(float(k), t))
					uv2s.append(Vector2(brand, p.y + sink))
		for i in segs:
			var a: int = base + i * 2
			idx.append_array(PackedInt32Array([a, a + 2, a + 1, a + 1, a + 2, a + 3]))
		var last: int = base + segs * 2
		idx.append_array(PackedInt32Array([last, last + 2, last + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = mesh.get_aabb().grow(0.2)
	return mesh


## Box with rounded, slightly uneven edges - dressed stone rather than a perfect cube.
## round = edge radius; rough = how far vertices are nudged in or out (irregular, hand-cut look).
## A plank along +x from the origin, w0 wide at the near end and w1 at the far one, its top edges eased.
static func shaped_plank(length: float, w0: float, w1: float, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(x: float, w: float) -> Array:
		var h: float = thick * 0.5
		var c: float = minf(0.025, w * 0.2)
		return [Vector3(x, h, -w * 0.5 + c), Vector3(x, h, w * 0.5 - c), Vector3(x, h - c, w * 0.5), Vector3(x, -h, w * 0.5), Vector3(x, -h, -w * 0.5), Vector3(x, h - c, -w * 0.5)]
	var a: Array = ring.call(0.0, w0)
	var b: Array = ring.call(length, w1)
	var quads: Array = []
	for i in 6:
		quads.append([a[i], b[i], b[(i + 1) % 6], a[(i + 1) % 6]])
	quads.append([b[0], b[5], b[2], b[1]])
	quads.append([b[5], b[4], b[3], b[2]])
	for q: Array in quads:
		var nrm: Vector3 = ((q[2] as Vector3) - (q[0] as Vector3)).cross((q[1] as Vector3) - (q[0] as Vector3)).normalized()
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nrm)
			st.set_uv(Vector2(0.5, 0.5))
			st.add_vertex(q[k])
	st.index()          # (merging mixes this with indexed meshes: an unindexed one would be dropped)
	return st.commit()


static func round_box(size: Vector3, round: float = 0.08, rough: float = 0.0, seed_: int = 1) -> ArrayMesh:
	var h: Vector3 = size * 0.5
	var r: float = minf(round, minf(h.x, minf(h.y, h.z)) * 0.9)
	var noise := FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = 0.9
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var axes: Array = [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]
	for f: Array in axes:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var hn: float = absf(n.dot(h))
		var hu: float = absf(u.dot(h))
		var hv: float = absf(v.dot(h))
		var us: Array[float] = [-hu, -(hu - r), -(hu - r) * 0.33, (hu - r) * 0.33, hu - r, hu]
		var vs: Array[float] = [-hv, -(hv - r), -(hv - r) * 0.33, (hv - r) * 0.33, hv - r, hv]
		var base: int = verts.size()
		for j in 6:
			for i in 6:
				var q: Vector3 = n * hn + u * us[i] + v * vs[j]
				var c := Vector3(clampf(q.x, -(h.x - r), h.x - r), clampf(q.y, -(h.y - r), h.y - r), clampf(q.z, -(h.z - r), h.z - r))
				var d: Vector3 = (q - c).normalized()
				var pnt: Vector3 = c + d * r
				if rough > 0.0:
					pnt += d * noise.get_noise_3dv(pnt * 3.0) * rough
				verts.append(pnt)
				normals.append(d)
				uvs.append(Vector2(i / 5.0, j / 5.0))
		for j in 5:
			for i in 5:
				var a0: int = base + j * 6 + i
				var b0: int = a0 + 1
				var c0: int = a0 + 6
				var d0: int = c0 + 1
				for t: Array in [[a0, b0, c0], [b0, d0, c0]]:
					var fn: Vector3 = (verts[t[2]] - verts[t[0]]).cross(verts[t[1]] - verts[t[0]])
					if fn.dot(n) < 0.0:
						idx.append_array(PackedInt32Array([t[0], t[2], t[1]]))
					else:
						idx.append_array(PackedInt32Array(t))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## Lumpy organic sphere (radius ~1): tree canopies, bushes, smooth boulders.
static func blob(seed_: int = 1, lump: float = 0.28, freq: float = 1.3, flat_bottom: float = 0.0) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = freq
	noise.fractal_octaves = 2
	var src := SphereMesh.new()
	src.radius = 1.0
	src.height = 2.0
	src.radial_segments = 20
	src.rings = 10
	var arr: Array = src.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var v: Vector3 = verts[i].normalized()
		var k: float = 1.0 + noise.get_noise_3dv(v) * lump * 2.0
		v *= k
		if flat_bottom > 0.0 and v.y < 0.0:
			v.y *= 1.0 - flat_bottom
		verts[i] = v
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	for i in uvs.size():
		uvs[i] = Vector2(uvs[i].x, clampf(0.5 - verts[i].y * 0.5, 0.0, 1.0))
	return build(verts, uvs, arr[Mesh.ARRAY_INDEX])


## Half-width of a heater shield at height y (top edge at y = top, point at y = -tip).
static func shield_half_width(y: float, half: float, top: float, tip: float) -> float:
	if y > top - 0.06:
		return half * sqrt(maxf(0.0, 1.0 - pow((y - (top - 0.06)) / 0.10, 2.0) * 0.35))
	if y > 0.0:
		return half
	return half * pow(clampf((y + tip) / tip, 0.0, 1.0), 0.62)


## Heater shield face: flat top, straight shoulders, sweeping to a point; gently domed toward the viewer (+Z).
## UV.y runs 0 at the top to 1 at the point. Use with a double-sided material.
static func shield_face(half: float = 0.24, top: float = 0.30, tip: float = 0.40, dome: float = 0.06) -> ArrayMesh:
	var rows: int = 18
	var cols: int = 10
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in rows + 1:
		var t: float = float(j) / rows
		var y: float = lerpf(top, -tip, t)
		var hw: float = shield_half_width(y, half, top, tip)
		for i in cols + 1:
			var u: float = lerpf(-1.0, 1.0, float(i) / cols)
			var x: float = u * hw
			verts.append(Vector3(x, y, dome * (1.0 - pow(x / half, 2.0)) * (1.0 - 0.3 * t)))
			uvs.append(Vector2(u * 0.5 + 0.5, t))
	for j in rows:
		for i in cols:
			var a0: int = j * (cols + 1) + i
			var b0: int = a0 + 1
			var c0: int = a0 + cols + 1
			var d0: int = c0 + 1
			for tri: Array in [[a0, b0, c0], [b0, d0, c0]]:
				var fn: Vector3 = (verts[tri[2]] - verts[tri[0]]).cross(verts[tri[1]] - verts[tri[0]])
				if fn.z < 0.0:
					idx.append_array(PackedInt32Array([tri[0], tri[2], tri[1]]))
				else:
					idx.append_array(PackedInt32Array(tri))
	return build(verts, uvs, idx)


## The rim that runs round a shield_face.
static func shield_rim(half: float = 0.24, top: float = 0.30, tip: float = 0.40, dome: float = 0.06, thick: float = 0.014) -> ArrayMesh:
	var pts := PackedVector3Array()
	var radii: Array = []
	var n: int = 22
	for side: float in [1.0, -1.0]:
		for j in n + 1:
			var t: float = float(j) / n if side > 0.0 else 1.0 - float(j) / n
			var y: float = lerpf(top, -tip, t)
			var hw: float = shield_half_width(y, half, top, tip)
			pts.append(Vector3(side * hw, y, dome * (1.0 - pow(hw / half, 2.0)) * (1.0 - 0.3 * t)))
			radii.append(thick)
	pts.append(pts[0])
	radii.append(thick)
	return tube(pts, radii, 6, Vector3.BACK, false, false)


## Elliptical band in the XZ plane (belts, hems, cuffs).
static func ring(rx: float, rz: float, thick: Vector2, n: int = 28, segs: int = 8) -> ArrayMesh:
	var pts := PackedVector3Array()
	var radii: Array = []
	for i in n + 1:
		var a: float = TAU * i / n
		pts.append(Vector3(cos(a) * rx, 0, sin(a) * rz))
		radii.append(thick)
	return tube(pts, radii, segs, Vector3.UP, false, false)


## Samples a cubic bezier.
static func bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: int = 10) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n + 1:
		out.append(p0.bezier_interpolate(p1, p2, p3, float(i) / n))
	return out


## Radii for a lock / feather / flame: swells to `mid` then tapers to a point.
static func taper(n: int, root: Vector2, mid: Vector2, peak: float = 0.35, tip: float = 0.002) -> Array:
	var out: Array = []
	for i in n:
		var t: float = float(i) / (n - 1)
		var r: Vector2
		if t < peak:
			r = root.lerp(mid, smoothstep(0.0, 1.0, t / peak))
		else:
			var k: float = (t - peak) / (1.0 - peak)
			r = mid * (1.0 - k * k) + Vector2(tip, tip)
		out.append(r)
	return out


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var nrm: Vector3 = (c - a).cross(b - a)
	if nrm.dot(a + b + c) < 0.0:
		var tmp: Vector3 = b
		b = c
		c = tmp
		nrm = -nrm
	nrm = nrm.normalized()
	for v: Vector3 in [a, b, c]:
		st.set_normal(nrm)
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(v)


## Faceted gem: a bipyramid with a flat-shaded girdle.
static func gem(sides: int = 6, radius: float = 0.5, top: float = 0.9, bottom: float = 0.9, girdle: float = 0.12) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var apex_t := Vector3(0, top, 0)
	var apex_b := Vector3(0, -bottom, 0)
	for j in sides:
		var a0: float = TAU * j / sides
		var a1: float = TAU * (j + 1) / sides
		var u0 := Vector3(cos(a0) * radius, girdle, sin(a0) * radius)
		var u1 := Vector3(cos(a1) * radius, girdle, sin(a1) * radius)
		var l0 := Vector3(u0.x, -girdle, u0.z)
		var l1 := Vector3(u1.x, -girdle, u1.z)
		_tri(st, apex_t, u0, u1)
		_tri(st, apex_b, l0, l1)
		_tri(st, u0, u1, l0)
		_tri(st, u1, l1, l0)
	st.index()          # (or merging it with indexed meshes would drop it)
	return st.commit()


## Lumpy flat-shaded boulder.
static func rock(rng: RandomNumberGenerator, rough: float = 0.25) -> ArrayMesh:
	var base: Array[Vector3] = [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]
	var faces: Array = [[0, 4, 3], [0, 3, 5], [0, 5, 2], [0, 2, 4], [1, 3, 4], [1, 5, 3], [1, 2, 5], [1, 4, 2]]
	var tris: Array = []
	for f: Array in faces:
		var a: Vector3 = base[f[0]]
		var b: Vector3 = base[f[1]]
		var c: Vector3 = base[f[2]]
		var ab: Vector3 = (a + b).normalized()
		var bc: Vector3 = (b + c).normalized()
		var ca: Vector3 = (c + a).normalized()
		tris.append_array([[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]])
	var jitter: Dictionary = {}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t: Array in tris:
		var out: Array[Vector3] = []
		for v: Vector3 in t:
			var key: Vector3i = Vector3i((v * 100.0).round())
			if not jitter.has(key):
				jitter[key] = 1.0 + rng.randf_range(-rough, rough)
			out.append(v * float(jitter[key]))
		_tri(st, out[0], out[1], out[2])
	st.index()          # (or merging it with indexed meshes would drop it)
	return st.commit()
