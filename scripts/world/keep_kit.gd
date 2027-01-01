class_name KeepKit
extends RefCounted
## What the Burnt Keep is built from. Almost nothing here is a box: walls are drawn along a line that may curve,
## with a crest that sags and crumbles and arched openings cut through; whatever got hot enough has run.

static var _mats: Dictionary = {}
static var _nz: FastNoiseLite


static func mat(id: String) -> ShaderMaterial:
	if _mats.has(id):
		return _mats[id]
	var m: ShaderMaterial
	match id:
		"wall":
			m = _stone({"soot": 0.42, "melt": 0.30, "ember": 0.8, "lichen_amount": 0.24})
		"wall_dark":
			m = _stone({"soot": 0.78, "melt": 0.55, "ember": 1.0, "lichen_amount": 0.15})
		"scorched":
			m = _stone({"stone_a": Color(0.13, 0.115, 0.125), "stone_b": Color(0.085, 0.075, 0.085), "soot": 0.9, "melt": 0.2, "ember": 0.25, "lichen_amount": 0.0})
		"wall_pale":
			m = _stone({"stone_a": Color(0.62, 0.59, 0.55), "stone_b": Color(0.48, 0.46, 0.46), "soot": 0.26, "melt": 0.0, "lichen_amount": 0.8, "course": 0.42})
		"block":
			m = _stone({"soot": 0.40, "melt": 0.25, "ember": 0.6, "lichen_amount": 0.28, "by_world": 1.0, "course": 0.46}, 0.014)
		"flag":
			m = _stone({"stone_a": Color(0.52, 0.50, 0.49), "stone_b": Color(0.40, 0.39, 0.41), "soot": 0.30, "melt": 0.1, "lichen_amount": 0.25, "by_world": 1.0, "course": 0.85})
		"grave":
			m = _stone({"stone_a": Color(0.66, 0.64, 0.60), "stone_b": Color(0.50, 0.50, 0.50), "soot": 0.16, "melt": 0.0, "lichen_amount": 1.0, "course": 0.0}, 0.014)
		"slag":
			m = _stone({"stone_a": Color(0.20, 0.18, 0.20), "stone_b": Color(0.12, 0.11, 0.13), "soot": 0.2, "melt": 1.0, "ember": 0.9, "lichen_amount": 0.0, "course": 0.0}, 0.012)
		"glaze":
			m = _stone({"stone_a": Color(0.34, 0.31, 0.33), "stone_b": Color(0.24, 0.22, 0.25), "soot": 0.5, "melt": 0.9, "ember": 0.6, "lichen_amount": 0.1, "course": 0.0}, 0.012)
		"char":
			m = _stone({"stone_a": Color(0.20, 0.165, 0.155), "stone_b": Color(0.115, 0.10, 0.105), "soot": 0.35, "melt": 0.0, "ember": 0.6, "lichen_amount": 0.0, "course": 0.0, "stretch": Vector3(2.2, 2.2, 2.2)}, 0.012)
		"oak":
			m = _stone({"stone_a": Color(0.25, 0.215, 0.20), "stone_b": Color(0.13, 0.115, 0.12), "soot": 0.45, "melt": 0.0, "ember": 1.5, "lichen_amount": 0.0, "course": 0.0, "stretch": Vector3(1.5, 0.35, 1.5)}, 0.03)
		"ash":
			m = Mats.toon(Color(0.63, 0.61, 0.62), {"kind": "sand", "color2": Color(0.76, 0.74, 0.74), "gradient": 1.0, "outline": 0.0, "grain": 0.16, "grain_scale": 1.4, "shade_soft": 0.35, "rim": 0.0})
		"hedge":
			m = Mats.toon(Color(0.12, 0.10, 0.095), {"color2": Color(0.22, 0.18, 0.165), "gradient": 1.0, "outline": 0.0, "grain": 0.6, "grain_scale": 5.5, "shade_soft": 0.12})
		"bronze":
			m = Mats.toon(Color(0.62, 0.46, 0.26), {"kind": "metal", "color2": Color(0.36, 0.52, 0.43), "gradient": 0.8, "outline": 0.014, "spec": 0.5, "grain": 0.35, "grain_scale": 2.4})
		"rust":
			m = Mats.toon(Color(0.36, 0.22, 0.16), {"kind": "metal", "outline": 0.010, "grain": 0.45, "grain_scale": 5.0})
		"green":
			m = Mats.toon(Color(0.36, 0.62, 0.24), {"color2": Color(0.62, 0.80, 0.34), "gradient": 1.0, "outline": 0.012, "grain": 0.3, "grain_scale": 4.0, "emission": Color(0.03, 0.06, 0.01)})
		"leaves":
			m = Foliage.mat(Color(0.42, 0.66, 0.26), {"emission": Color(0.03, 0.06, 0.01)})
		"clean":
			m = Mats.toon(Color(0.84, 0.78, 0.68), {"kind": "plaster", "outline": 0.0, "grain": 0.18, "grain_scale": 3.0, "rim": 0.0, "emission": Color(0.14, 0.125, 0.11)})
		"soot":
			m = Mats.toon(Color(0.075, 0.065, 0.075), {"outline": 0.0, "grain": 0.35, "grain_scale": 2.0, "rim": 0.0})
		"dark":
			m = Mats.toon(Color(0.03, 0.025, 0.035), {"outline": 0.0, "rim": 0.0})
		_:
			m = Mats.toon(Color.MAGENTA)
	_mats[id] = m
	return m


static func _stone(opts: Dictionary, outline: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/keep_stone.gdshader")
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	m.set_meta("ember", float(opts.get("ember", 0.0)))
	if outline > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://shaders/outline.gdshader")
		o.set_shader_parameter("width", outline)
		o.set_shader_parameter("color", Color(0.07, 0.05, 0.06))
		m.next_pass = o
	return m


## How much fire is left in the cracks of everything (0 once the keep is at peace).
static func set_embers(k: float) -> void:
	for id: String in _mats:
		var m: ShaderMaterial = _mats[id]
		if m.has_meta("ember"):
			m.set_shader_parameter("ember", float(m.get_meta("ember")) * k)


static func rnd(x: float, y: float = 0.0, z: float = 0.0) -> float:
	if _nz == null:
		_nz = FastNoiseLite.new()
		_nz.seed = 88
		_nz.frequency = 0.16
		_nz.fractal_octaves = 2
	return _nz.get_noise_3d(x, y, z)


## Quads put together by hand: every corner brings its own normal, so faces are smooth along and crisp across.
class Sheet extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	## a-b along the bottom, d-c above them.
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, ua: Vector2, uc: Vector2) -> void:
		var k: int = v.size()
		v.append_array(PackedVector3Array([a, b, c, d]))
		n.append_array(PackedVector3Array([na, nb, nb, na]))
		uv.append_array(PackedVector2Array([ua, Vector2(uc.x, ua.y), uc, Vector2(ua.x, uc.y)]))
		if (c - a).cross(b - a).dot(na + nb) + (d - a).cross(c - a).dot(na + nb) >= 0.0:
			idx.append_array(PackedInt32Array([k, k + 1, k + 2, k, k + 2, k + 3]))
		else:
			idx.append_array(PackedInt32Array([k, k + 2, k + 1, k, k + 3, k + 2]))

	## The same, when the two bottom corners (or the two top ones) are not level: the courses must not shear.
	func quad4(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, u0: float, u1: float, ys: Array) -> void:
		var k: int = uv.size()
		quad(a, b, c, d, na, nb, Vector2(u0, ys[0]), Vector2(u1, ys[2]))
		uv[k + 1].y = ys[1]
		uv[k + 3].y = ys[3]

	func mesh() -> ArrayMesh:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

	func shape() -> CollisionShape3D:
		var f := PackedVector3Array()
		f.resize(idx.size())
		for i in idx.size():
			f[i] = v[idx[i]]
		var s := ConcavePolygonShape3D.new()
		s.backface_collision = true
		s.set_faces(f)
		var cs := CollisionShape3D.new()
		cs.shape = s
		return cs


# ---------------------------------------------------------------- walls

## Lines a wall can be drawn along: each gives [where, which way it faces] at `s` metres.
static func straight(length: float) -> Callable:
	return func(s: float) -> Array: return [Vector3(s - length * 0.5, 0, 0), Vector3(0, 0, 1)]


static func bowed(length: float, bow: float) -> Callable:
	return func(s: float) -> Array:
		var f: float = s / length * 2.0 - 1.0
		return [Vector3(f * length * 0.5, 0, (1.0 - f * f) * bow), Vector3(f * bow * 4.0 / length, 0, 1).normalized()]


static func circle(r: float, a0: float = 0.0) -> Callable:
	return func(s: float) -> Array:
		var o := Vector3(sin(a0 + s / r), 0, cos(a0 + s / r))
		return [o * r, o]


## Through points in the world, softened at the corners.
static func along(area: Node3D, pts: Array, sink: float = 0.4) -> Array:
	var curve := Curve2D.new()
	for i in pts.size():
		var p: Vector2 = pts[i]
		var before: Vector2 = pts[maxi(0, i - 1)]
		var after: Vector2 = pts[mini(pts.size() - 1, i + 1)]
		var t: Vector2 = (after - before) * 0.17
		curve.add_point(p, -t, t)
	var ln: float = curve.get_baked_length()
	return [func(s: float) -> Array:
		var p: Vector2 = curve.sample_baked(s)
		var q: Vector2 = curve.sample_baked(minf(ln, s + 0.2)) - curve.sample_baked(maxf(0.0, s - 0.2))
		return [Vector3(p.x, area.height_at(p.x, p.y) - sink, p.y), Vector3(q.y, 0, -q.x).normalized()], ln, curve]


## A crest that is `h` high and has been falling down for a hundred years: ragged by `rag`, and sagging where
## it is told to: dips are [where, how wide, how deep].
static func crest(h: float, rag: float = 0.5, seed_: float = 0.0, dips: Array = []) -> Callable:
	return func(s: float) -> float:
		var y: float = h + rnd(s * 3.0 + seed_ * 17.0, seed_) * rag * 2.0
		y += (floorf(rnd(floorf(s / 0.9) * 9.0, seed_ * 5.0 + 40.0) * 4.0) / 4.0) * rag
		for d: Array in dips:
			y -= float(d[2]) * (1.0 - smoothstep(0.0, 1.0, absf(s - float(d[0])) / float(d[1])))
		return maxf(0.3, y)


## A wall along `path`, with openings [middle, half width, sill, spring, rise] cut through it.
static func panel(path: Callable, length: float, top: Callable, thick: float, openings: Array = [], rough: float = 0.10, foot: float = 0.0) -> Sheet:
	var sh := Sheet.new()
	var cuts: Array[float] = []
	var step := 0.8
	var count: int = maxi(1, int(ceil(length / step)))
	for i in count + 1:
		var s: float = length * i / count
		var free := true
		for o: Array in openings:
			if absf(s - float(o[0])) < float(o[1]) + 0.12:
				free = false
		if free:
			cuts.append(s)
	for o2: Array in openings:
		for k in 9:
			cuts.append(clampf(float(o2[0]) - cos(PI * k / 8.0) * float(o2[1]), 0.0, length))
	cuts.sort()
	var head := func(o: Array, s: float) -> float:
		var u: float = clampf(absf(s - float(o[0])) / float(o[1]), 0.0, 1.0)
		return float(o[3]) + float(o[4]) * (1.0 - pow(u, 1.8))
	var at: Array = []
	for s2: float in cuts:
		var e: Array = path.call(s2)
		# (at the edge of an opening, and at the ends, the face runs true: neighbours there are cut into different
		# rows, and would show daylight between them if it did not)
		var free2: bool = s2 > 0.001 and s2 < length - 0.001
		for o5: Array in openings:
			if absf(absf(s2 - float(o5[0])) - float(o5[1])) < 0.001:
				free2 = false
		at.append([e[0], e[1], top.call(s2), rough if free2 else 0.0, foot if free2 else 0.0])
	for i in cuts.size() - 1:
		if cuts[i + 1] - cuts[i] < 0.001:
			continue
		var mid: float = (cuts[i] + cuts[i + 1]) * 0.5
		var hole: Array = []
		for o3: Array in openings:
			if absf(mid - float(o3[0])) < float(o3[1]):
				hole = o3
		var a: Array = at[i]
		var b: Array = at[i + 1]
		var bands: Array = []           # [low at a, low at b, high at a, high at b, has a ceiling below it]
		if hole.is_empty():
			bands.append([0.0, 0.0, a[2], b[2], false])
		else:
			if float(hole[2]) > 0.0:
				bands.append([0.0, 0.0, float(hole[2]), float(hole[2]), false])
			var ha: float = head.call(hole, cuts[i])
			var hb: float = head.call(hole, cuts[i + 1])
			if float(a[2]) > ha + 0.1 or float(b[2]) > hb + 0.1:
				bands.append([ha, hb, maxf(ha + 0.05, a[2]), maxf(hb + 0.05, b[2]), true])
		for bd: Array in bands:
			for side: float in [1.0, -1.0]:
				var na: Vector3 = (a[1] as Vector3) * side
				var nb: Vector3 = (b[1] as Vector3) * side
				var rr: int = 4 if hole.is_empty() else 2
				for r in rr:
					var f0: float = float(r) / rr
					var f1: float = float(r + 1) / rr
					var ya0: float = lerpf(bd[0], bd[2], f0)
					var ya1: float = lerpf(bd[0], bd[2], f1)
					var yb0: float = lerpf(bd[1], bd[3], f0)
					var yb1: float = lerpf(bd[1], bd[3], f1)
					sh.quad4(_face(a, na, ya0, thick, a[3], a[4]), _face(b, nb, yb0, thick, b[3], b[4]), _face(b, nb, yb1, thick, b[3], b[4]), _face(a, na, ya1, thick, a[3], a[4]), na, nb, cuts[i], cuts[i + 1], [ya0, yb0, yb1, ya1])
			sh.quad(_face(a, a[1], bd[2], thick, a[3], a[4]), _face(b, b[1], bd[3], thick, b[3], b[4]), _face(b, -(b[1] as Vector3), bd[3], thick, b[3], b[4]), _face(a, -(a[1] as Vector3), bd[2], thick, a[3], a[4]), Vector3.UP, Vector3.UP, Vector2(cuts[i], 0), Vector2(cuts[i + 1], thick))
			if bd[4]:
				sh.quad(_face(a, a[1], bd[0], thick, a[3], a[4]), _face(b, b[1], bd[1], thick, b[3], b[4]), _face(b, -(b[1] as Vector3), bd[1], thick, b[3], b[4]), _face(a, -(a[1] as Vector3), bd[0], thick, a[3], a[4]), Vector3.DOWN, Vector3.DOWN, Vector2(cuts[i], 0), Vector2(cuts[i + 1], thick))
	# the cheeks of the openings, and the two ends
	var cheeks: Array = [[0.0, 0.0, top.call(0.0), -1.0], [length, 0.0, top.call(length), 1.0]]
	for o4: Array in openings:
		cheeks.append([float(o4[0]) - float(o4[1]), float(o4[2]), minf(float(o4[3]), top.call(float(o4[0]) - float(o4[1]))), 1.0])
		cheeks.append([float(o4[0]) + float(o4[1]), float(o4[2]), minf(float(o4[3]), top.call(float(o4[0]) + float(o4[1]))), -1.0])
	for c: Array in cheeks:
		if float(c[2]) - float(c[1]) < 0.05:
			continue
		var e2: Array = path.call(float(c[0]))
		var w: Array = [e2[0], e2[1], 0.0]
		var out: Vector3 = (e2[1] as Vector3).cross(Vector3.UP).normalized()
		var ahead: Array = path.call(clampf(float(c[0]) + 0.1, 0.0, length))
		var behind: Array = path.call(clampf(float(c[0]) - 0.1, 0.0, length))
		if out.dot((ahead[0] as Vector3) - (behind[0] as Vector3)) < 0.0:
			out = -out
		out *= float(c[3])
		sh.quad(_face(w, w[1], c[1], thick, 0.0, 0.0), _face(w, -(w[1] as Vector3), c[1], thick, 0.0, 0.0), _face(w, -(w[1] as Vector3), c[2], thick, 0.0, 0.0), _face(w, w[1], c[2], thick, 0.0, 0.0), out, out, Vector2(0, c[1]), Vector2(thick, c[2]))
	return sh


static func _face(e: Array, nrm: Vector3, y: float, thick: float, rough: float, foot: float) -> Vector3:
	var p: Vector3 = e[0]
	var out: float = thick * 0.5 + rnd(p.x * 2.0 + nrm.x * 9.0, y * 3.0 + p.y, p.z * 2.0 + nrm.z * 9.0) * rough * 2.0 + foot * maxf(0.0, 1.0 - y / 1.6)
	return Vector3(p.x, p.y + y, p.z) + nrm * out


## Puts a sheet into the world: mesh, and a collider of exactly its shape.
static func stand(parent: Node3D, sh: Sheet, material: Material, solid: bool = true) -> MeshInstance3D:
	var mi := WorldProps.part(parent, sh.mesh(), material)
	if solid:
		parent.add_child(sh.shape())
	return mi


## A run of ring wall with a walk along its top. at(a) gives [foot, outward normal, height of the walk above the
## foot]; the parapet stands on the outer edge. Bearings run from a0 to a1.
static func ring_wall(at: Callable, a0: float, a1: float, radius: float, thick: float, parapet: float) -> Sheet:
	var sh := Sheet.new()
	var count: int = maxi(2, int(ceil(absf(a1 - a0) * radius / 1.3)))
	var prev: Array = []
	var t: float = thick * 0.5
	for i in count + 1:
		var a: float = lerpf(a0, a1, float(i) / count)
		var e: Array = at.call(a)
		var p: Vector3 = e[0]
		var o: Vector3 = e[1]
		var top: float = e[2]
		var broken: float = parapet * clampf(0.75 + rnd(a * radius * 1.6, 7.0) * 1.7, 0.12, 1.25) if parapet > 0.0 else 0.0
		var bulge := func(y: float, side: float) -> float: return rnd(p.x * 1.6 + side * 9.0, y * 1.4, p.z * 1.6) * 0.5
		var nin := (-o + Vector3(0, 0.12, 0)).normalized()
		var nout := (o + Vector3(0, 0.12, 0)).normalized()
		# [across, up, normal, v]
		var line: Array = []
		var add := func(across: float, y: float, nn: Vector3) -> void: line.append([p + o * across + Vector3(0, y, 0), nn])
		add.call(-t - 0.55 + bulge.call(0.0, -1.0), 0.0, nin)
		add.call(-t - 0.15 + bulge.call(1.6, -1.0), minf(1.6, top * 0.3), nin)
		add.call(-t + bulge.call(top * 0.5, -1.0), top * 0.55, nin)
		add.call(-t - 0.02, top - 0.55, nin)
		add.call(-t - 0.02, top - 0.55, Vector3.DOWN)
		add.call(-t - 0.24, top - 0.42, Vector3.DOWN)
		add.call(-t - 0.24, top - 0.42, -o)
		add.call(-t - 0.22, top, -o)
		add.call(-t - 0.22, top, Vector3.UP)
		add.call(t - 0.5, top + rnd(p.x, 3.0, p.z) * 0.1, Vector3.UP)
		if parapet > 0.0:
			add.call(t - 0.5, top, -o)
			add.call(t - 0.46, top + broken, -o)
			add.call(t - 0.46, top + broken, Vector3.UP)
			add.call(t + 0.14, top + broken, Vector3.UP)
			add.call(t + 0.14, top + broken, o)
			add.call(t + 0.14, top - 0.5, o)
		else:
			add.call(t + 0.14, top, Vector3.UP)
			add.call(t + 0.14, top, o)
			add.call(t + 0.14, top - 0.5, o)
		add.call(t - 0.04, top - 0.7, nout)
		add.call(t + bulge.call(top * 0.5, 1.0), top * 0.5, nout)
		add.call(t + 0.75 + bulge.call(0.0, 1.0), 0.0, nout)
		var u: float = a * radius
		if i > 0:
			for k in line.size() - 1:
				var v0: float = (prev[k][0] as Vector3).y
				var v1: float = (prev[k + 1][0] as Vector3).y
				if (line[k][1] as Vector3).dot(line[k + 1][1]) < 0.3:
					continue                       # the crease between two faces
				var was: float = u - (a1 - a0) * radius / count
				if (line[k][1] as Vector3).y > 0.9:
					sh.quad(prev[k][0], line[k][0], line[k + 1][0], prev[k + 1][0], prev[k][1], line[k][1], Vector2(was, 0), Vector2(u, (prev[k][0] as Vector3).distance_to(prev[k + 1][0])))
				else:
					sh.quad4(prev[k][0], line[k][0], line[k + 1][0], prev[k + 1][0], prev[k][1], line[k][1], was, u, [v0, (line[k][0] as Vector3).y, (line[k + 1][0] as Vector3).y, v1])
		if i == 0 or i == count:
			var end: Vector3 = o.cross(Vector3.UP).normalized() * (1.0 if i == 0 else -1.0) * signf(a1 - a0)
			var hub: Vector3 = p + Vector3(0, top * 0.5, 0)
			for k2 in line.size() - 1:
				var ea: Vector3 = line[k2][0]
				var eb: Vector3 = line[k2 + 1][0]
				sh.quad(hub, ea, eb, hub, end, end, Vector2(0, hub.y), Vector2(1.5, eb.y))
		prev = line
	return sh


# ---------------------------------------------------------------- smaller things

## Stone that got up and ran: a tongue down the face of something, thickest at its foot.
static func run(parent: Node3D, from: Vector3, out: Vector3, fall: float, fat: float, seed_: int, material: String = "glaze") -> void:
	var side: Vector3 = out.cross(Vector3.UP)
	var pts := PackedVector3Array()
	var radii: Array = []
	for k in 7:
		var f: float = k / 6.0
		pts.append(from + Vector3(0, -fall * f, 0) + out * (0.05 + sin(f * PI) * 0.06 + f * f * 0.12) + side * sin(f * 3.0 + seed_) * 0.12)
		radii.append(Vector2(fat * lerpf(0.8, 1.0, f) * (0.7 + 0.3 * sin(f * 7.0 + seed_ * 2.0)) * (1.25 if k == 5 else 1.0) * (0.55 if k == 6 else 1.0), fat * 0.55))
	WorldProps.part(parent, MeshKit.tube(pts, radii, 7, side), mat(material))


## A beam that fell: charred, thinner where it burned longest.
static func beam(parent: Node3D, a: Vector3, b: Vector3, r: float = 0.2, solid: bool = true) -> void:
	var m: Vector3 = (a + b) * 0.5
	var w: float = 0.5 + 0.5 * absf(rnd(a.x * 3.0, b.y * 3.0, a.z))
	WorldProps.part(parent, MeshKit.tube(PackedVector3Array([a, a.lerp(b, 0.3) + Vector3(0, 0.03, 0), m + Vector3(0, -0.06, 0.04), a.lerp(b, 0.8), b]), [r, r * 1.02, r * lerpf(0.72, 0.95, w), r * 0.85, r * 0.45], 7), mat("char"))
	if solid:
		Outdoor.limb_collider(parent, a, b, r * 0.9)


static func _pebble(k: int) -> Mesh:
	return WorldProps.mesh("keep_pebble%d" % (k % 5), func() -> Mesh: return MeshKit.round_box(Vector3(1.0, 0.7, 0.8), 0.16, 0.22, 60 + k % 5))


## A heap of fallen stones with a crown she can stand on.
static func heap(area: Node3D, x: float, z: float, r: float, h: float, material: String = "block") -> void:
	var b := WorldProps.body(area, WorldProps.gnd(area, x, z), x + z)
	for k in int(8 + r * 7.0):
		var a: float = k * 2.4
		var f: float = sqrt((k + 0.5) / (8.0 + r * 7.0))
		var s: float = lerpf(0.95, 0.42, f) * (0.8 + 0.4 * absf(rnd(k * 9.0, x)))
		WorldProps.part(b, _pebble(k), mat(material), Vector3(cos(a) * r * f, h * (1.0 - f * f) * 0.86 - 0.05, sin(a) * r * f), Vector3(s, s, s) * minf(1.3, 0.6 + r * 0.2), Vector3(rnd(k * 5.0, z) * 2.0, a, rnd(k * 7.0, x) * 2.0))
	Outdoor.dome_collider(b, r * 0.95, h)
	# the whole heap lies along the slope, and its rim is let into it
	var at: Vector3 = b.position
	b.basis = Stones.turned(area, x, z, r * 0.8, x + z)
	var down := 0.0
	for j in 12:
		var w: Vector3 = b.basis * Vector3(cos(j * TAU / 12.0) * r, 0, sin(j * TAU / 12.0) * r) + at
		down = maxf(down, w.y - Stones.ground(area, w.x, w.z))
	b.position.y = at.y - down


## Ash that has drifted against something. Soft; she walks through it.
static func drift(area: Node3D, x: float, z: float, r: float, h: float, yaw: float = 0.0) -> void:
	var b := WorldProps.body(area, WorldProps.gnd(area, x, z) - Vector3(0, 0.05, 0), yaw)
	WorldProps.part(b, WorldProps.mesh("keep_drift%d" % (int(absf(x * 7.0)) % 3), func() -> Mesh: return MeshKit.blob(30 + int(absf(x * 7.0)) % 3, 0.10, 0.9, 0.9)), mat("ash"), Vector3.ZERO, Vector3(r, h, r * 0.62))


## Steps climbing along a line of points (their tops), each a separate worn stone, solid down to `low`.
## Bare: only the treads, hung on nothing much.
static func steps(parent: Node3D, pts: PackedVector3Array, wide: float, low: float, material: String = "block") -> void:
	var sides := PackedVector3Array()
	for i in pts.size():
		var d: Vector3 = pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]
		sides.append(Vector3(d.z, 0, -d.x).normalized())
	for i2 in pts.size() - 1:
		var a: Vector3 = pts[i2]
		var c: Vector3 = pts[i2 + 1]
		var m: Vector3 = (a + c) * 0.5
		var ln: float = Vector2(c.x - a.x, c.z - a.z).length()
		var tall: float = maxf(0.3, m.y - low)
		var yaw: float = atan2(c.x - a.x, c.z - a.z)
		var worn: float = absf(rnd(i2 * 7.0, a.x)) * 0.16
		WorldProps.box(parent, Vector3(wide - worn, tall, ln + 0.10), Vector3(m.x, m.y - tall * 0.5 + 0.02, m.z), mat(material), Vector3(0, yaw + rnd(i2 * 11.0, 4.0) * 0.08, 0), false, 0.05)
		if tall > 0.7:
			WorldProps.collider(parent, Vector3(wide - 0.05, tall - 0.3, ln + 0.05), Vector3(m.x, m.y - tall * 0.5 - 0.15, m.z), Vector3(0, yaw, 0))
	parent.add_child(NestwoodVillage.strip_shape(pts, sides, wide * 0.5))


## A cooking pot, a stool, a bucket: what people had about them.
## A three-legged stool; the sword breaks it (Breakable).
static func stool(parent: Node3D, at: Vector3, material: Material = null) -> void:
	var m: Material = material if material != null else mat("char")
	var b := Breakable.stand(parent, at, at.x * 2.3, "stool", Vector3(0.42, 0.48, 0.42))
	WorldProps.part(b, WorldProps.mesh("keep_stool", func() -> Mesh: return MeshKit.column([[0.0, 0.2, 0.2], [0.06, 0.2, 0.2]], 12)), m, Vector3(0, 0.42, 0))
	for k in 3:
		var a: float = TAU * k / 3.0
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.12, 0.44, sin(a) * 0.12), Vector3(cos(a) * 0.2, 0, sin(a) * 0.2)]), [0.03, 0.025], 5), m)
	WorldProps.cyl(b, 0.2, 0.48)


## A pail, standing or knocked over; the sword breaks it (Breakable).
static func bucket(parent: Node3D, at: Vector3, tilt: float = 0.0) -> void:
	var b := Breakable.stand(parent, at, 0.0, "bucket", Vector3(0.36, 0.32, 0.36))
	WorldProps.part(b, WorldProps.mesh("keep_bucket", func() -> Mesh: return MeshKit.column([[0.0, 0.13, 0.13], [0.3, 0.18, 0.18], [0.29, 0.15, 0.15], [0.06, 0.11, 0.11]], 12)), mat("rust"), Vector3.ZERO, Vector3.ONE, Vector3(tilt, at.x, 0))
	WorldProps.collider(b, Vector3(0.34, 0.3, 0.34), Vector3(0, 0.15, 0))


## A lettered stone or board to read.
static func tablet(area: Node3D, at: Vector3, yaw: float, prompt: String, text: Variant, material: String = "grave") -> void:
	var b := WorldProps.body(area, at, yaw)
	WorldProps.box(b, Vector3(1.1, 1.3, 0.16), Vector3(0, 0.75, 0), mat(material), Vector3(-0.10, 0, 0.03), true, 0.05)
	for k in 5:
		WorldProps.box(b, Vector3(0.74 - (k % 3) * 0.13, 0.045, 0.03), Vector3(0, 1.14 - k * 0.16, 0.12 - k * 0.016), mat("soot"), Vector3(-0.10, 0, 0.03), false, 0.0)
	WorldProps.plaque(b, Vector3(0, 0.9, 0.5), prompt, text, 2.3)
