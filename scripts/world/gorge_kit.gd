class_name GorgeKit
extends RefCounted
## What the gorge floor is furnished with: slate, ledges, caves and round chambers, stones of the old bridge, green things
## that hang, and what the Trestles knock together out of sixty years of fallen planks.

const L := preload("res://scripts/world/gorge_land.gd")
const C := preload("res://scripts/world/canyon_kit.gd")

static var _mats: Dictionary = {}
static var _hulls: Dictionary = {}


static func mat(id: String) -> ShaderMaterial:
	if _mats.has(id):
		return _mats[id]
	var m: ShaderMaterial
	match id:
		"wall":
			m = _rock({"painted": 1.0, "moss": 0.62})
		"floor":
			m = _rock({"painted": 1.0, "moss": 0.95})
		"ledge":
			m = _rock({"painted": 1.0, "moss": 0.55})
		"rock":
			m = _rock({"moss": 0.70})
		"loose":
			m = _rock({"moss": 0.62, "small": 1.0}, 0.016)
		"river":
			m = _rock({"moss": 0.12, "small": 0.6}, 0.014)
		"lip":
			m = _rock({"moss": 0.85})
		"cave":
			m = _rock({"moss": 0.0, "cave": 1.0})
		"cave_loose":
			m = _rock({"moss": 0.0, "cave": 0.6, "small": 1.0}, 0.014)
		"old":                           # the first bridge, the stone one
			m = _rock({"dressed": 1.0, "moss": 0.55, "course": Vector2(9.0, 9.0)}, 0.018)
		"wall_old":
			m = _rock({"dressed": 1.0, "moss": 0.30, "course": Vector2(0.62, 0.34)})
		"quay":
			m = _rock({"dressed": 1.0, "moss": 0.10, "cave": 0.4, "course": Vector2(0.95, 0.62)})
		"block":
			m = _rock({"dressed": 1.0, "moss": 0.0, "course": Vector2(9.0, 9.0)}, 0.014)
		"face":
			m = _rock({"moss": 0.30, "small": 0.55, "worked": 1.0})
		"fern":
			m = _leaf(Color(0.04, 0.13, 0.05), Color(0.30, 0.50, 0.14), 0.05)
		"fern_pale":
			m = _leaf(Color(0.07, 0.17, 0.05), Color(0.50, 0.62, 0.20), 0.05)
		"fern_blue":
			m = _leaf(Color(0.03, 0.12, 0.10), Color(0.18, 0.42, 0.28), 0.05)
		"reed":
			m = _leaf(Color(0.10, 0.18, 0.06), Color(0.52, 0.58, 0.24), 0.10)
		"vine":
			m = _leaf(Color(0.06, 0.15, 0.05), Color(0.26, 0.46, 0.13), 0.22, 0.9)
		"vine_red":
			m = _leaf(Color(0.16, 0.12, 0.05), Color(0.44, 0.15, 0.08), 0.22, 0.9)
		"ivy":
			m = _leaf(Color(0.05, 0.16, 0.06), Color(0.16, 0.36, 0.12), 0.03)
		"petal_pink":
			m = _leaf(Color(0.12, 0.26, 0.10), Color(0.86, 0.34, 0.56), 0.10)
			m.set_shader_parameter("shine", Color(0.10, 0.03, 0.06))
		"petal_white":
			m = _leaf(Color(0.12, 0.28, 0.10), Color(0.92, 0.92, 0.80), 0.10)
			m.set_shader_parameter("shine", Color(0.10, 0.10, 0.08))
		"petal_blue":
			m = _leaf(Color(0.10, 0.24, 0.12), Color(0.36, 0.44, 0.90), 0.10)
			m.set_shader_parameter("shine", Color(0.03, 0.04, 0.12))
		"glow":
			m = _leaf(Color(0.05, 0.20, 0.20), Color(0.30, 0.80, 0.68), 0.02)
			m.set_shader_parameter("shine", Color(0.20, 1.0, 0.8))
		"pad":
			m = Mats.toon(Color(0.17, 0.36, 0.13), {"color2": Color(0.34, 0.50, 0.18), "gradient": 1.0, "outline": 0.0, "double_sided": true, "shade_soft": 0.4})
		"trunk":
			m = Mats.toon(Color(0.20, 0.17, 0.13), {"kind": "bark", "color2": Color(0.30, 0.32, 0.18), "gradient": 0.8, "outline": 0.014, "grain": 0.5, "grain_scale": 3.4})
		"plank":
			m = Mats.toon(Color(0.47, 0.36, 0.24), {"kind": "wood", "color2": Color(0.36, 0.33, 0.27), "gradient": 0.6, "outline": 0.011, "grain": 0.42, "grain_scale": 6.0})
		"grey_plank":
			m = Mats.toon(Color(0.42, 0.40, 0.36), {"kind": "wood", "color2": Color(0.32, 0.33, 0.30), "gradient": 0.6, "outline": 0.011, "grain": 0.42, "grain_scale": 6.0})
		"prop":
			m = Mats.toon(Color(0.40, 0.29, 0.19), {"kind": "wood", "color2": Color(0.33, 0.26, 0.18), "gradient": 1.0, "outline": 0.016, "grain": 0.45, "grain_scale": 3.0})
		"red":
			m = Mats.toon(Color(0.66, 0.16, 0.10), {"kind": "paint", "outline": 0.010, "grain": 0.3, "grain_scale": 5.0})
		"cream":
			m = Mats.toon(Color(0.86, 0.80, 0.64), {"kind": "paint", "outline": 0.010, "grain": 0.25, "grain_scale": 5.0})
		"blue":
			m = Mats.toon(Color(0.20, 0.38, 0.48), {"kind": "paint", "outline": 0.010, "grain": 0.3, "grain_scale": 5.0})
		"rust":
			m = Mats.toon(Color(0.42, 0.20, 0.11), {"kind": "metal", "color2": Color(0.28, 0.15, 0.11), "gradient": 1.0, "outline": 0.012, "grain": 0.5, "grain_scale": 5.0})
		"bronze":
			m = Mats.toon(Color(0.60, 0.44, 0.22), {"kind": "metal", "color2": Color(0.30, 0.50, 0.42), "gradient": 0.6, "outline": 0.012, "spec": 0.5, "grain": 0.35, "grain_scale": 3.0})
		"dark":
			m = Mats.toon(Color(0.015, 0.022, 0.026), {"outline": 0.0, "rim": 0.0})
		"warm":
			m = Mats.toon(Color(1.0, 0.80, 0.44), {"emission": Color(1.3, 0.80, 0.30), "outline": 0.0})
		_:
			m = Mats.toon(Color.MAGENTA)
	_mats[id] = m
	return m


static func _rock(opts: Dictionary, outline: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/gorge_rock.gdshader")
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	if outline > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://shaders/outline.gdshader")
		o.set_shader_parameter("width", outline)
		o.set_shader_parameter("color", Color(0.05, 0.07, 0.08))
		m.next_pass = o
	return m


static func _leaf(root: Color, tip: Color, sway: float, rate: float = 1.2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/gorge_leaf.gdshader")
	m.set_shader_parameter("root_color", root)
	m.set_shader_parameter("tip_color", tip)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("rate", rate)
	return m


static func water(opts: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/gorge_water.gdshader")
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	return m


static func rnd(x: float, y: float = 0.0, z: float = 0.0) -> float:
	return C.rnd(x, y, z)


# ---------------------------------------------------------------- rock

## A mesh knocked about, with a collider of its own shape.
static func lump(parent: Node3D, mesh: ArrayMesh, material: String, at: Vector3 = Vector3.ZERO, solid: bool = true) -> MeshInstance3D:
	return C.stand(parent, mesh, mat(material), at, solid)


## A stone with flat sides worn on it: a ball, cut by a few planes and knocked about. All of a piece, so that its outline is too.
static func hewn(seed_: int, size: Vector3) -> ArrayMesh:
	var src := SphereMesh.new()
	src.radius = 1.0
	src.height = 2.0
	src.radial_segments = 22
	src.rings = 13
	var arr: Array = src.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var planes: Array = [[Vector3.DOWN, 0.52], [Vector3(0.12, 1.0, 0.08).normalized(), 0.62]]
	for k in 7:
		var a: float = TAU * L.hash1(seed_ * 3.1 + k * 1.7)
		planes.append([Vector3(cos(a), L.hash1(seed_ + k * 5.3) * 0.9 - 0.25, sin(a)).normalized(), 0.60 + 0.24 * L.hash1(seed_ * 7.0 + k)])
	for i in v.size():
		var p: Vector3 = v[i].normalized()
		for e: Array in planes:
			var over: float = p.dot(e[0]) - float(e[1])
			if over > 0.0:
				p -= (e[0] as Vector3) * over * 0.92
		p *= 1.0 + 0.07 * rnd(p.x * 7.0 + seed_, p.y * 7.0, p.z * 7.0)
		v[i] = p * size * 0.62
	return MeshKit.weld(MeshKit.build(v, arr[Mesh.ARRAY_TEX_UV], arr[Mesh.ARRAY_INDEX]), v)


## A boulder sat in the ground, one of six shapes: slabs and wedges, not balls.
static func boulder(area: Node3D, p: Vector3, s: float, material: String = "loose", solid: bool = true) -> void:
	var k: int = int(absf(p.x * 7.0 + p.z * 3.0)) % 6
	var b := WorldProps.body(area, p - Vector3(0, s * 0.30, 0), p.x * 3.0 + p.z)
	var m: Mesh = WorldProps.mesh("gg_boulder%d" % k, func() -> Mesh:
		var size: Vector3 = [Vector3(2.1, 1.3, 1.5), Vector3(1.6, 1.8, 1.4), Vector3(2.5, 0.9, 1.8), Vector3(1.4, 1.5, 1.7), Vector3(2.2, 1.1, 1.2), Vector3(1.8, 1.4, 2.0)][k]
		return hewn(130 + k, size))
	var tilt := Vector3(rnd(p.x, 4.0) * 0.7, 0, 0.22 + rnd(p.z, 8.0) * 0.4)
	WorldProps.part(b, m, mat(material), Vector3(0, s * 0.55, 0), Vector3.ONE * s, tilt)
	if solid:
		var cs := CollisionShape3D.new()
		if not _hulls.has(k):
			_hulls[k] = m.create_convex_shape(true, false)
		cs.shape = _hulls[k]
		cs.transform = Transform3D(Basis.from_euler(tilt).scaled(Vector3.ONE * s), Vector3(0, s * 0.55, 0))
		b.add_child(cs)


## A ledge along a wall. `line`: [station, height, how deep]. The top is level across and trodden down the middle.
## Returns the walking line, lip side in: PackedVector3Array.
static func ledge(area: Node3D, side: int, line: Array, material: String = "ledge") -> PackedVector3Array:
	var z0: float = line[0][0]
	var z1: float = line[line.size() - 1][0]
	var n: int = maxi(4, int(absf(z1 - z0) / 0.7))
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var walk := PackedVector3Array()
	var sg: float = -1.0 if side == L.WEST else 1.0
	var us := PackedFloat32Array()
	var flip: bool = (side == L.WEST) == (z1 > z0)
	var ys: Array = []
	var ds: Array = []
	for e: Array in line:
		ys.append([e[0], e[1]])
		ds.append([e[0], e[2]])
	if z1 < z0:
		ys.reverse()
		ds.reverse()
	for i in n + 1:
		var z: float = lerpf(z0, z1, float(i) / n)
		us.append(L.ledge_u(side, z, L.tab(ys, z, false)))
	var rows := 9
	for i2 in n + 1:
		var f: float = float(i2) / n
		var z2: float = lerpf(z0, z1, f)
		var y: float = L.tab(ys, z2, false)
		# (the line of it is smoother than the wall behind it)
		var u := 0.0
		var ws := 0.0
		for d in range(-3, 4):
			var w: float = 4.0 - absf(d)
			u += us[clampi(i2 + d, 0, n)] * w
			ws += w
		u /= ws
		var deep: float = L.tab(ds, z2)
		var rough: float = 0.22 * rnd(z2 * 1.3, y, side * 9.0)
		var lip: float = u - deep + rough
		var under: float = 1.6 + deep * 0.5 + rnd(z2 * 0.9, 3.0) * 0.8
		for r: Array in [[u + 3.2, 0.0, 0.0], [u - deep * 0.25, 0.0, 0.5], [u - deep * 0.55, 0.0, 1.0], [lip + 0.42, 0.0, 0.4], [lip + 0.06, -0.10, 0.0], [lip, -0.36, 0.0], [lip + 0.22 + rough, -0.8, 0.0], [u - deep * 0.35, -under, 0.0], [u + 3.2, -under - 1.8, 0.0]]:
			v.append(Vector3(L.centre(z2) + sg * float(r[0]), y + float(r[1]), z2))
			uv.append(Vector2(float(r[0]), z2))
			col.append(Color(r[2], 0.0, 0.3 if float(r[1]) < -0.05 else 0.0, 1.0))
		walk.append(Vector3(L.centre(z2) + sg * (u - deep * 0.5), y, z2))
		if i2 > 0:
			for k in rows - 1:
				var a: int = (i2 - 1) * rows + k
				if flip:
					idx.append_array(PackedInt32Array([a, a + rows, a + 1, a + rows, a + rows + 1, a + 1]))
				else:
					idx.append_array(PackedInt32Array([a, a + 1, a + rows, a + rows, a + 1, a + rows + 1]))
	for cap: Array in [[0, not flip], [n, flip]]:
		var o: int = int(cap[0]) * rows
		for k2 in range(1, rows - 1):
			idx.append_array(PackedInt32Array([o, o + k2, o + k2 + 1] if cap[1] else [o, o + k2 + 1, o + k2]))
	var b := WorldProps.body(area, Vector3.ZERO)
	var mesh: ArrayMesh = MeshKit.build(v, uv, idx, col)
	if (mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL] as PackedVector3Array)[rows * 2 + 2].y < 0.0:
		for t in range(0, idx.size(), 3):
			var q: int = idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = q
		mesh = MeshKit.build(v, uv, idx, col)
	C.stand(b, mesh, mat(material))
	return walk


## Slabs laid on a path that climbs, each a little proud of it.
static func treads(area: Node3D, walk: PackedVector3Array, wide: float, every: float = 0.85, material: String = "loose") -> void:
	var b := WorldProps.body(area, Vector3.ZERO)
	var run := 0.0
	var k := 0
	for i in range(1, walk.size()):
		var d: Vector3 = walk[i] - walk[i - 1]
		run += d.length()
		if run < every or absf(d.y) < 0.03:
			continue
		run = 0.0
		k += 1
		var id: int = k % 4
		var m: Mesh = WorldProps.mesh("gg_tread%d_%d" % [id, int(wide * 10.0)], func() -> Mesh: return MeshKit.round_box(Vector3(wide * (0.86 + 0.06 * id), 0.20, 0.66 - 0.04 * id), 0.06, 0.08, 40 + id))
		WorldProps.part(b, m, mat(material), walk[i] - Vector3(0, 0.055, 0), Vector3.ONE, Vector3(-atan2(d.y, Vector2(d.x, d.z).length()) * 0.55, atan2(d.x, d.z) + 0.07 * sin(k * 2.3), 0.03 * sin(k * 3.1)))


## A cave behind an opening, or any passage: `path` is points on its floor in the frame `xf` (-z goes in), `sizes` the half
## width and height at each. `lip` > 0 puts a fat worn frame round the mouth.
static func tunnel(area: Node3D, xf: Transform3D, path: PackedVector3Array, sizes: Array, material: String, lip: float = 1.2, rough: float = 0.35, end: bool = true, lip_mat: String = "lip") -> StaticBody3D:
	var b := StaticBody3D.new()
	b.transform = xf
	b.set_meta("nobake", true)
	area.add_child(b)
	var sh := KeepKit.Sheet.new()
	var ring := 21
	var prev: Array = []
	for i in path.size():
		var ahead: Vector3 = path[mini(i + 1, path.size() - 1)] - path[maxi(0, i - 1)]
		ahead.y = 0.0
		ahead = ahead.normalized()
		if i == 0 and lip > 0.0:
			ahead = Vector3(0, 0, -1)
		var side := Vector3(-ahead.z, 0, ahead.x)
		var hw: float = sizes[i][0]
		var hh: float = sizes[i][1]
		var row: Array = []
		for k in ring + 1:
			var f: float = k / float(ring) * 2.0 - 1.0
			var u: float = signf(f) * (1.0 - pow(1.0 - absf(f), 2.4))
			var p: Vector3 = path[i] + side * u * hw + Vector3(0, L.arch(u) * hh, 0)
			var nn: Vector3 = (path[i] + Vector3(0, hh * 0.4, 0) - p).normalized()
			if i == 0 and lip > 0.0:
				p = Vector3(p.x * (hw + 0.35) / hw, p.y * (hh + 0.4) / hh, p.z)
			else:
				var g: Vector3 = xf * p
				p -= nn * (rnd(g.x * 2.0, g.y * 2.4, g.z * 2.0) + 0.15 + 0.6 * (L.hash1(floorf((g.y + g.z * 0.2) / 0.7)) - 0.5)) * rough * smoothstep(0.02, 0.3, L.arch(u))
			row.append([p, nn])
		if i > 0:
			for k2 in ring:
				sh.quad(prev[k2][0], row[k2][0], row[k2 + 1][0], prev[k2 + 1][0], prev[k2][1], row[k2][1], Vector2.ZERO, Vector2.ONE)
			sh.quad(prev[0][0], row[0][0], row[ring][0], prev[ring][0], Vector3.UP, Vector3.UP, Vector2.ZERO, Vector2.ONE)
		elif lip > 0.0:
			var o: float = hw + 0.35
			sh.quad(path[0] + Vector3(-o, -0.5, 1.0), path[0] + Vector3(-o, 0.0, 0.0), path[0] + Vector3(o, 0.0, 0.0), path[0] + Vector3(o, -0.5, 1.0), Vector3.UP, Vector3.UP, Vector2.ZERO, Vector2.ONE)
		prev = row
	if end:
		var last: int = path.size() - 1
		var mid: Vector3 = path[last] + Vector3(0, float(sizes[last][1]) * 0.45, 0)
		var back: Vector3 = (path[last - 1] - path[last]).normalized()
		for k3 in ring:
			sh.quad(prev[k3][0], prev[k3 + 1][0], mid, mid, back, back, Vector2.ZERO, Vector2.ONE)
		sh.quad(prev[0][0], prev[ring][0], mid, mid, back, back, Vector2.ZERO, Vector2.ONE)
	KeepKit.stand(b, sh, mat(material))
	_cast_both(b)
	if lip > 0.0:
		frame(b, path[0], float(sizes[0][0]), float(sizes[0][1]), lip, lip_mat, xf.origin)
	return b


## The fat lip of rock an opening is worn through.
static func frame(b: Node3D, at: Vector3, w: float, tall: float, fat: float, material: String, seed_: Vector3) -> void:
	var pts := PackedVector3Array()
	var radii: Array = []
	for k in 27:
		var a: float = PI * k / 26.0
		var u: float = -cos(a)
		var o := Vector2(u * w, tall * pow(maxf(0.0, sin(a)), 0.7))
		var push: Vector2 = Vector2(u, sin(a) * 0.9).normalized() * fat * 0.66
		pts.append(at + Vector3(o.x + push.x, o.y + push.y - (1.0 if k == 0 or k == 26 else 0.0), -0.1))
		radii.append(Vector2(fat * (1.0 + 0.28 * rnd(k * 3.0, w * 5.0)), fat * (0.92 + 0.2 * rnd(k * 2.0, 40.0 + w))))
	C.stand(b, C.weathered(MeshKit.tube(pts, radii, 12, Vector3(0, 0, 1)), 0.24, seed_), mat(material))


## Rooms are drawn from the inside: the sun has to be stopped by their backs as well.
static func _cast_both(b: Node3D) -> void:
	for c in b.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED


## A round chamber. `profile(a)` gives, for a bearing a, the line from the middle of the floor out and up to the crown:
## PackedVector2Array of [metres out, height], the same number for every bearing. `gaps`: [bearing, half width in metres,
## foot, height] where the wall is left open. Bearing 0 looks along +x, PI/2 along +z.
static func chamber(area: Node3D, at: Vector3, profile: Callable, gaps: Array, material: String = "cave", segs: int = 72, rough: float = 0.45, smooth_below: int = 0) -> StaticBody3D:
	var b := WorldProps.body(area, at)
	b.set_meta("nobake", true)
	# bearings: even all round, and close together where there is an opening to be cut
	var turns := PackedFloat32Array()
	for s0 in segs:
		turns.append(TAU * s0 / segs)
	var probe: PackedVector2Array = profile.call(0.7)
	for gap0: Array in gaps:
		var r0: float = probe[smooth_below].x
		var w0: float = (float(gap0[1]) + 0.5) / r0
		var m: int = int(float(gap0[1]) * 2.0 / 0.3)
		for s1 in m + 1:
			turns.append(fposmod(float(gap0[0]) + lerpf(-w0, w0, float(s1) / m), TAU))
	turns.sort()
	segs = turns.size()
	# and the walls are cut finer than they are described
	var cuts := PackedInt32Array()
	for k0 in probe.size() - 1:
		cuts.append(1 if k0 < smooth_below else maxi(1, int(probe[k0].distance_to(probe[k0 + 1]) / 0.75)))
	var low := smooth_below
	var grid: Array = []
	for s in segs + 1:
		var a: float = turns[s % segs]
		var rough_line: PackedVector2Array = profile.call(a)
		var line := PackedVector2Array()
		for k1 in rough_line.size() - 1:
			for c in cuts[k1]:
				line.append(rough_line[k1].lerp(rough_line[k1 + 1], float(c) / cuts[k1]))
		line.append(rough_line[rough_line.size() - 1])
		var row := PackedVector3Array()
		var o := Vector3(cos(a), 0, sin(a))
		for k in line.size():
			var p: Vector3 = o * line[k].x + Vector3(0, line[k].y, 0)
			if k >= low and k < line.size() - 1:
				var g: Vector3 = p + at
				var r: float = rough * (rnd(g.x * 1.6, g.y * 1.9, g.z * 1.6) + 0.5 * (L.hash1(floorf((g.y + g.z * 0.2) / 0.8)) - 0.5))
				for gap: Array in gaps:
					var off: float = absf(wrapf(a - float(gap[0]), -PI, PI)) * line[k].x - float(gap[1])
					if p.y < float(gap[2]) + float(gap[3]) + 1.0:
						r *= smoothstep(0.4, 3.0, off)
				p += o * r
			row.append(p)
		grid.append(row)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var n: int = (grid[0] as PackedVector3Array).size()
	# every ring is drawn twice over where the line turns sharply, so that quays keep their edges
	for s2 in segs:
		for k2 in n - 1:
			var p0: Vector3 = grid[s2][k2]
			var p1: Vector3 = grid[s2 + 1][k2]
			var p2: Vector3 = grid[s2 + 1][k2 + 1]
			var p3: Vector3 = grid[s2][k2 + 1]
			if _in_gap(gaps, (p0 + p1 + p2 + p3) * 0.25, k2 >= low - 1, absf(p3.y - p0.y) > 0.3):
				continue
			var q: int = v.size()
			v.append_array(PackedVector3Array([p0, p1, p2, p3]))
			for e in 4:
				uv.append(Vector2(0.5, 0.5))
			idx.append_array(PackedInt32Array([q, q + 2, q + 1, q, q + 3, q + 2]))
	var nn := PackedVector3Array()
	nn.resize(v.size())
	# normals: shared along a ring and up the walls, broken at every hard turn
	var acc: Dictionary = {}
	for t in range(0, v.size(), 4):
		var fn: Vector3 = (v[t + 1] - v[t]).cross(v[t + 2] - v[t])
		if fn.length_squared() < 1e-10:
			fn = (v[t + 2] - v[t]).cross(v[t + 3] - v[t])
		fn = fn.normalized()
		for e2 in 4:
			nn[t + e2] = fn
			var key := Vector3i((v[t + e2] * 200.0).round())
			if not acc.has(key):
				acc[key] = []
			(acc[key] as Array).append(fn)
	for i in v.size():
		var sum := Vector3.ZERO
		for f2: Vector3 in acc[Vector3i((v[i] * 200.0).round())]:
			if f2.dot(nn[i]) > 0.55:
				sum += f2
		nn[i] = sum.normalized() if sum != Vector3.ZERO else nn[i]
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	C.stand(b, mesh, mat(material))
	_cast_both(b)
	return b


## `wall`: is this piece above the floor of the room? Below it only an opening marked (a fifth entry, true) as drowned is cut.
static func _in_gap(gaps: Array, p: Vector3, wall: bool, steep: bool) -> bool:
	for g: Array in gaps:
		if not wall and (g.size() < 5 or not steep):
			continue
		var o := Vector3(cos(float(g[0])), 0, sin(float(g[0])))
		var side := Vector3(-o.z, 0, o.x)
		if p.dot(o) < 2.0:
			continue
		var h: float = p.y - float(g[2])
		if h > 0.02 and h < L.arch(clampf(p.dot(side) / float(g[1]), -1.0, 1.0)) * float(g[3]) and absf(p.dot(side)) < float(g[1]):
			return true
	return false


# ---------------------------------------------------------------- the old bridges

## Stones of the old arch, each one cut to its place: from angle a0 to a1 (0 to PI, springing to springing) of a half ring
## of radius r, standing in the frame of the body. Some are missing.
static func voussoirs(b: Node3D, r: float, thick: float, wide: float, a0: float, a1: float, seed_: int = 1, gone: Array = [], solid: bool = true) -> void:
	var each: float = 1.05 / r
	var n: int = maxi(1, int((a1 - a0) / each))
	for k in n:
		if gone.has(k):
			continue
		var a: float = lerpf(a0, a1, (k + 0.5) / n)
		var long: float = (a1 - a0) / n * (r + thick * 0.5) - 0.05
		var m: Mesh = WorldProps.mesh("gg_vous%d_%d_%d_%d" % [k % 4, int(long * 20.0), int(thick * 20.0), int(wide * 10.0)], func() -> Mesh: return MeshKit.round_box(Vector3(thick, long, wide), 0.09, 0.10, 60 + k % 4))
		var out := Vector3(-cos(a), sin(a), 0)
		var jog: float = 0.05 * sin(k * 2.7 + seed_)
		var rot := Vector3(0.012 * sin(k * 1.9 + seed_), 0, PI - a)
		var at: Vector3 = out * (r + thick * 0.5 + jog)
		WorldProps.part(b, m, mat("old"), at + Vector3(0, 0, jog), Vector3.ONE, rot)
		if solid:
			WorldProps.collider(b, Vector3(thick, long, wide), at, rot)


## A plank nailed on by somebody with a great many planks.
static func plank(parent: Node3D, a: Vector3, b: Vector3, wide: float = 0.24, thick: float = 0.05, material: String = "plank", up: Vector3 = Vector3.UP) -> MeshInstance3D:
	var d: Vector3 = b - a
	var z: Vector3 = d.normalized()
	var x: Vector3 = up.cross(z).normalized() if absf(up.dot(z)) < 0.98 else Vector3.RIGHT
	var k: int = int(absf(a.x * 13.0 + a.y * 7.0 + a.z * 5.0)) % 3
	var m: Mesh = WorldProps.mesh("gg_plank%d_%d_%d_%d" % [k, int(d.length() * 10.0), int(wide * 100.0), int(thick * 100.0)], func() -> Mesh: return MeshKit.round_box(Vector3(wide * (0.92 + 0.08 * k), thick, d.length()), 0.02, 0.02, 21 + k))
	var mi := WorldProps.part(parent, m, mat(material), (a + b) * 0.5)
	mi.basis = Basis(x, z.cross(x), z)
	return mi


## A length of timber, round, from a to b.
static func pole(parent: Node3D, a: Vector3, b: Vector3, r: float = 0.09, material: String = "prop", solid: bool = false) -> void:
	var mid: Vector3 = (a + b) * 0.5 + Vector3(rnd(a.x, a.z), 0, rnd(b.x, b.z)) * r * 0.8
	WorldProps.part(parent, MeshKit.tube(PackedVector3Array([a, mid, b]), [r * 1.08, r, r * 0.9], 8), mat(material))
	if solid:
		Outdoor.limb_collider(parent, a, b, r)


## A lashing of rope round a pole at p.
static func lashing(parent: Node3D, p: Vector3, along: Vector3, r: float) -> void:
	var q := Quaternion(Vector3.UP, along.normalized())
	for k in 3:
		var mi := WorldProps.part(parent, MeshKit.ring(r + 0.02, r + 0.02, Vector2(0.030, 0.034), 12, 5), WorldProps.mat("rope"), p + along.normalized() * (k - 1) * 0.06)
		mi.quaternion = q


## A lamp in a cage, hanging. It comes on at dusk (or always, inside).
static func lamp(area: Outdoor, at: Vector3, drop: float = 0.5, always: bool = false, reach: float = 9.0) -> void:
	var b := Node3D.new()
	b.position = at
	area.add_child(b)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -drop, 0)]), [0.012, 0.012], 4), WorldProps.mat("rope"))
	var c := Vector3(0, -drop - 0.17, 0)
	for y: float in [0.16, -0.16]:
		WorldProps.part(b, MeshKit.ring(0.10, 0.10, Vector2(0.018, 0.018), 12, 5), mat("rust"), c + Vector3(0, y, 0))
	for k in 5:
		var a: float = TAU * k / 5.0
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([c + Vector3(cos(a) * 0.10, -0.16, sin(a) * 0.10), c + Vector3(cos(a) * 0.135, 0, sin(a) * 0.135), c + Vector3(cos(a) * 0.10, 0.16, sin(a) * 0.10)]), [0.010, 0.010, 0.010], 4), mat("rust"))
	WorldProps.part(b, MeshKit.column([[0.16, 0.13, 0.13], [0.24, 0.05, 0.05], [0.27, 0.02, 0.02]], 10), mat("rust"), c)
	if always:
		WorldProps.part(b, WorldProps.ball(), mat("warm"), c, Vector3(0.075, 0.115, 0.075))
		light(area, at + c, Color(1.0, 0.70, 0.36), 1.5, reach)
	else:
		var g := Mats.toon(Color(1.0, 0.72, 0.30), {"emission": Color(0.7, 0.3, 0.05), "outline": 0.0})
		WorldProps.part(b, WorldProps.ball(), g, c, Vector3(0.075, 0.115, 0.075))
		area.lamp_light(b, c, g, reach)


static func light(parent: Node3D, p: Vector3, col: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.3
	l.position = p
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 15.0
	parent.add_child(l)
	return l


static var _puff: StandardMaterial3D


## Soft wet air: spray, smoke, drip-mist. `up` is how fast it leaves.
static func mist(col: Color, amount: int, up: float, big: float, life: float) -> CPUParticles3D:
	if _puff == null:
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 1))
		ramp.add_point(0.5, Color(1, 1, 1, 0.38))
		ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
		var dot := GradientTexture2D.new()
		dot.gradient = ramp
		dot.fill = GradientTexture2D.FILL_RADIAL
		dot.fill_from = Vector2(0.5, 0.5)
		dot.fill_to = Vector2(1.0, 0.5)
		dot.width = 48
		dot.height = 48
		_puff = StandardMaterial3D.new()
		_puff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_puff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_puff.vertex_color_use_as_albedo = true
		_puff.albedo_texture = dot
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 45.0
	p.initial_velocity_min = up * 0.4
	p.initial_velocity_max = up
	p.gravity = Vector3(0, -1.2, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(col, 0.0))
	fade.add_point(0.2, col)
	fade.set_color(fade.get_point_count() - 1, Color(col, 0.0))
	p.color_ramp = fade
	var q := QuadMesh.new()
	q.size = Vector2.ONE * big
	q.material = _puff
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


# ---------------------------------------------------------------- green things

## A creeper hanging `long` metres from the origin: a stem that wavers, with leaves in pairs down it.
static func vine(k: int, long: float) -> Mesh:
	return WorldProps.mesh("gg_vine%d_%d" % [k, int(long * 10.0)], func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in 3:
			var o := Vector3(sin(s * 2.1 + k) * 0.35, 0, cos(s * 2.1 + k) * 0.35) * (0.0 if s == 0 else 1.0)
			var l: float = long * [1.0, 0.72, 0.5][s]
			var n: int = int(l / 0.24)
			var was := o
			for i in range(1, n + 1):
				var f: float = float(i) / n
				var p: Vector3 = o + Vector3(sin(f * 5.0 + k + s) * 0.14, -l * f, cos(f * 4.0 + k * 2.0 + s) * 0.14)
				var side := Vector3(0.014, 0, 0.008) * (1.0 - f * 0.6)
				for q: Array in [[was - side, f - 1.0 / n], [p - side, f], [was + side, f - 1.0 / n], [was + side, f - 1.0 / n], [p - side, f], [p + side, f]]:
					st.set_normal(Vector3.BACK)
					st.set_uv(Vector2(0.5, float(q[1]) * 0.8))
					st.add_vertex(q[0])
				var a: float = i * 2.4 + s
				for m in 2:
					var out := Vector3(cos(a + m * PI), -0.55, sin(a + m * PI)).normalized()
					var wide: Vector3 = out.cross(Vector3.UP).normalized() * 0.075
					var big: float = 0.24 * (1.0 - 0.5 * f) * (0.8 + 0.4 * absf(sin(i * 3.0 + m)))
					for q2: Vector3 in [p, p + out * big * 0.5 + wide, p + out * big, p, p + out * big, p + out * big * 0.5 - wide]:
						st.set_normal((Vector3.UP + out).normalized())
						st.set_uv(Vector2(0.5, clampf(f * 0.8 + 0.2 * (q2 - p).length() / 0.24, 0.0, 1.0)))
						st.add_vertex(q2)
				was = p
		st.index()
		return st.commit())


## A spire of bells (foxglove, near enough): a stalk, leaves at the foot, flowers down one side.
static func spire(k: int) -> Mesh:
	return WorldProps.mesh("gg_spire%d" % k, func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tri := func(a: Vector3, b: Vector3, c: Vector3, u0: float, u1: float) -> void:
			for q: Array in [[a, u0], [b, u1], [c, u1]]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.5, q[1]))
				st.add_vertex(q[0])
		var tall: float = 0.85 + 0.18 * k
		for s in 3:
			var o := Vector3(sin(s * 2.1) * 0.13, 0, cos(s * 2.1) * 0.13)
			var h: float = tall * [1.0, 0.75, 0.58][s]
			tri.call(o + Vector3(0.012, 0, 0), o + Vector3(-0.012, 0, 0), o + Vector3(0.03, h, 0), 0.0, 0.18)
			tri.call(o + Vector3(0, 0, 0.012), o + Vector3(0, 0, -0.012), o + Vector3(0.03, h, 0), 0.0, 0.18)
			for i in 11:
				var y: float = h * lerpf(0.38, 0.98, i / 10.0)
				var a: float = i * 1.9 + s
				var out := Vector3(cos(a), -0.45, sin(a)) * lerpf(0.105, 0.025, i / 10.0)
				var w: Vector3 = Vector3(-sin(a), 0, cos(a)) * lerpf(0.036, 0.010, i / 10.0)
				var p: Vector3 = o + Vector3(0.03 * y / h, y, 0)
				# a bell: four sides, flared at the lip
				var lipw: Vector3 = out.cross(w).normalized() * w.length()
				var rim: Array = [p + out + w, p + out * 0.94 + lipw, p + out - w, p + out * 1.04 - lipw]
				for c in 4:
					tri.call(p, rim[c], rim[(c + 1) % 4], 0.50, 1.0 - 0.10 * (c % 2))
			for m in 4:
				var b: float = m * TAU / 4.0 + s
				var d := Vector3(cos(b), 0.3, sin(b)) * 0.24
				var e: Vector3 = Vector3(-sin(b), 0, cos(b)) * 0.055
				tri.call(o, o + d * 0.6 + e, o + d * 0.6 - e, 0.0, 0.22)
				tri.call(o + d * 1.1 - Vector3(0, 0.05, 0), o + d * 0.6 + e, o + d * 0.6 - e, 0.3, 0.22)
		st.index()
		return st.commit())


## Ivy lying flat on a wall, a square metre and a half of it, facing +z.
static func ivy() -> Mesh:
	return WorldProps.mesh("gg_ivy", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 130:
			var a: float = i * 2.399
			var r: float = 1.05 * sqrt(L.hash1(i * 1.7)) * (0.62 + 0.30 * sin(a * 3.0 + 0.6) + 0.16 * sin(a * 7.0))
			var p := Vector3(cos(a) * r, sin(a) * r * 1.2, 0.05 + 0.13 * L.hash1(i * 3.1) * (1.0 - r * 0.6))
			var s: float = 0.075 + 0.06 * L.hash1(i * 5.3)
			var t: float = L.hash1(i * 7.7) * 1.6 - 0.8
			var d := Vector3(sin(t), -cos(t), 0.35) * s
			var e := Vector3(cos(t), sin(t), 0.1) * s * 0.62
			for q: Vector3 in [p, p + d * 0.5 + e, p + d * 1.3, p, p + d * 1.3, p + d * 0.5 - e]:
				st.set_normal(Vector3(0, 0.4, 1).normalized())
				st.set_uv(Vector2(0.5, clampf(0.35 + 0.65 * L.hash1(i * 2.3), 0.0, 1.0)))
				st.add_vertex(q)
		st.index()
		return st.commit())


## A lily pad with a bite out of it, a flower on some.
static func pad() -> Mesh:
	return WorldProps.mesh("gg_pad", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 13:
			var a: float = 0.25 + i * (TAU - 0.5) / 13.0
			var b: float = 0.25 + (i + 1) * (TAU - 0.5) / 13.0
			for q: Array in [[Vector3.ZERO, 0.2], [Vector3(cos(a), 0.05, sin(a)) * 0.5, 1.0], [Vector3(cos(b), 0.05, sin(b)) * 0.5, 1.0]]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.5, q[1]))
				st.add_vertex(q[0])
		st.index()
		return st.commit())
