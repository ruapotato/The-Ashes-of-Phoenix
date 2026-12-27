class_name CanyonKit
extends RefCounted
## What the Rising Canyon is furnished with: water-cut rock, caves, hanging bridges, cloth of every kind, kites.

const L := preload("res://scripts/world/canyon_land.gd")
const DYES: Array[Color] = [Color(0.80, 0.24, 0.14), Color(0.95, 0.72, 0.24), Color(0.93, 0.88, 0.76), Color(0.20, 0.47, 0.52), Color(0.36, 0.52, 0.30), Color(0.55, 0.28, 0.42)]

static var _mats: Dictionary = {}
static var _nz: FastNoiseLite


static func mat(id: String) -> ShaderMaterial:
	if _mats.has(id):
		return _mats[id]
	var m: ShaderMaterial
	match id:
		"rock":
			m = _rock({})
		"rock_out":
			m = _rock({}, 0.03)
		"loose":
			m = _rock({"small": 1.0}, 0.016)
		"slot":
			m = _rock({"violet": 1.0})
		"slot_loose":
			m = _rock({"violet": 1.0, "small": 1.0}, 0.016)
		"garden":
			m = _rock({"moss": 0.75})
		"cave":
			m = _rock({"smoke": 0.35})
		"pale":
			m = _rock({"bleach": 1.0, "small": 1.0}, 0.03)
		"passage":
			m = _rock({"smoke": 1.0})
		"plaster":
			m = Mats.toon(Color(0.72, 0.52, 0.36), {"kind": "plaster", "unit": -1.0, "outline": 0.0, "grain": 0.4, "grain_scale": 2.2, "shade_soft": 0.3})
		"carved":
			m = Mats.toon(Color(0.80, 0.64, 0.44), {"kind": "stone", "color2": Color(0.86, 0.73, 0.54), "gradient": 1.0, "outline": 0.016, "grain": 0.15, "grain_scale": 5.0, "shade_soft": 0.08})
		"carved_rock":
			m = _rock({"bleach": 0.7, "small": 1.0})
		"blue":
			m = Mats.toon(Color(0.22, 0.46, 0.50), {"kind": "paint", "outline": 0.008, "grain": 0.4, "grain_scale": 5.0})
		"red":
			m = Mats.toon(Color(0.70, 0.20, 0.12), {"kind": "paint", "outline": 0.008, "grain": 0.4, "grain_scale": 5.0})
		"white":
			m = Mats.toon(Color(0.90, 0.85, 0.74), {"kind": "paint", "outline": 0.008, "grain": 0.3, "grain_scale": 5.0})
		"bronze":
			m = Mats.toon(Color(0.66, 0.44, 0.22), {"kind": "metal", "color2": Color(0.34, 0.52, 0.44), "gradient": 0.7, "outline": 0.012, "spec": 0.5, "grain": 0.35, "grain_scale": 3.0})
		"line":
			m = Mats.toon(Color(0.80, 0.72, 0.56), {"outline": 0.0, "shade_soft": 0.4})
		"dark":
			m = Mats.toon(Color(0.05, 0.03, 0.035), {"outline": 0.0, "rim": 0.0})
		"fern":
			m = Mats.toon(Color(0.17, 0.36, 0.12), {"color2": Color(0.46, 0.62, 0.22), "gradient": 1.0, "outline": 0.0, "double_sided": true, "shade_soft": 0.3})
		"sage":
			m = Mats.toon(Color(0.33, 0.40, 0.25), {"color2": Color(0.62, 0.62, 0.40), "gradient": 1.0, "outline": 0.0, "double_sided": true, "shade_soft": 0.3})
		"dry":
			m = Mats.toon(Color(0.60, 0.42, 0.20), {"color2": Color(0.86, 0.70, 0.40), "gradient": 1.0, "outline": 0.0, "double_sided": true, "shade_soft": 0.3})
		"cloth":
			m = _cloth({"reach": 0.13})
		"cloth_still":
			m = _cloth({"blow": 0.0})
		"sail":
			m = _cloth({"reach": 0.10, "rate": 2.4})
		"tail":
			m = _cloth({"reach": 0.45, "rate": 4.0})
		_:
			m = Mats.toon(Color.MAGENTA)
	_mats[id] = m
	return m


static func _rock(opts: Dictionary, outline: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/canyon_rock.gdshader")
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	if outline > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://shaders/outline.gdshader")
		o.set_shader_parameter("width", outline)
		o.set_shader_parameter("color", Color(0.16, 0.06, 0.04))
		m.next_pass = o
	return m


static func _cloth(opts: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/canyon_cloth.gdshader")
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	return m


static func rnd(x: float, y: float = 0.0, z: float = 0.0) -> float:
	if _nz == null:
		_nz = FastNoiseLite.new()
		_nz.seed = 77
		_nz.frequency = 0.16
		_nz.fractal_octaves = 2
	return _nz.get_noise_3d(x, y, z)


# ---------------------------------------------------------------- rock

## Takes any smooth mesh and lets the weather at it: every point moved in or out by where it is, in beds.
static func weathered(mesh: ArrayMesh, amp: float, at: Vector3 = Vector3.ZERO, fine: float = 1.0) -> ArrayMesh:
	var arr: Array = mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		var w: Vector3 = (v[i] + at) * fine
		var bed: float = L._hash(floorf((w.y + w.z * 0.02) / 1.3)) - 0.5
		v[i] += n[i] * amp * (rnd(w.x * 1.5, w.y * 1.8, w.z * 1.5) * 1.5 + bed * 0.7 * (1.0 - absf(n[i].y)))
	return MeshKit.weld(MeshKit.build(v, arr[Mesh.ARRAY_TEX_UV], arr[Mesh.ARRAY_INDEX]), v)


## A turned shape whose profile [height, radius] may go up AND back down again (a bowl, a pipe's mouth): MeshKit.column
## can only climb. UV.y runs along the profile.
static func lathe(prof: Array, segs: int = 20) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in prof.size():
		for j in segs:
			var a: float = TAU * j / segs
			v.append(Vector3(cos(a) * float(prof[i][1]), prof[i][0], sin(a) * float(prof[i][1])))
			uv.append(Vector2(float(j) / segs, float(i) / (prof.size() - 1)))
	for i2 in prof.size() - 1:
		for j2 in segs:
			var a0: int = i2 * segs + j2
			var b0: int = i2 * segs + (j2 + 1) % segs
			idx.append_array(PackedInt32Array([a0, b0, a0 + segs, b0, b0 + segs, a0 + segs]))
	return MeshKit.build(v, uv, idx)


## Puts a mesh in the world with a collider of exactly its shape.
static func stand(parent: Node3D, mesh: ArrayMesh, material: Material, pos: Vector3 = Vector3.ZERO, solid: bool = true) -> MeshInstance3D:
	var mi := WorldProps.part(parent, mesh, material, pos)
	if solid:
		var cs := CollisionShape3D.new()
		var sh: ConcavePolygonShape3D = mesh.create_trimesh_shape()
		sh.backface_collision = true
		cs.shape = sh
		cs.position = pos
		parent.add_child(cs)
	return mi


## A free-standing pillar of rock: waists where the beds are soft, brows where they are hard, flat enough on top to
## land on. prof: [how high (0..1), how wide (of r)].
static func stack(area: Node3D, foot: Vector3, h: float, r: float, prof: Array, material: String = "rock", amp: float = 0.55) -> StaticBody3D:
	var b := WorldProps.body(area, foot)
	var rows: int = maxi(8, int(h / 0.95))
	var pts := PackedVector3Array()
	var radii: Array = []
	for i in rows + 1:
		var f: float = float(i) / rows
		var y: float = h * f
		var wide: float = r * L.tab(prof, f)
		if i == rows:
			wide *= 0.86
		pts.append(Vector3(rnd(foot.x, y * 0.4, 3.0) * r * 0.5 * sin(f * PI), y, rnd(foot.z, y * 0.4, 9.0) * r * 0.5 * sin(f * PI)))
		radii.append(Vector2(wide, wide * (0.92 + 0.1 * sin(foot.x))))
	stand(b, weathered(MeshKit.tube(pts, radii, 20), amp, foot), mat(material))
	return b


## A boulder with a flat side down, sat in the ground.
static func boulder(area: Node3D, p: Vector3, s: float, material: String = "loose", solid: bool = true) -> void:
	var b := WorldProps.body(area, p - Vector3(0, s * 0.22, 0), p.x * 3.0 + p.z)
	var k: int = int(absf(p.x * 7.0 + p.z * 3.0)) % 5
	var m: Mesh = WorldProps.mesh("cn_boulder%d" % k, func() -> Mesh: return weathered(MeshKit.round_box(Vector3(2.0, 1.3, 1.6), 0.34, 0.3, 30 + k), 0.30, Vector3(k * 9.0, 0, 0), 2.0))
	WorldProps.part(b, m, mat(material), Vector3(0, s * 0.5, 0), Vector3.ONE * s, Vector3(rnd(p.x, 4.0) * 0.4, 0, rnd(p.z, 8.0) * 0.4))
	if solid:
		WorldProps.collider(b, Vector3(1.75, 1.15, 1.4) * s, Vector3(0, s * 0.5, 0), Vector3(rnd(p.x, 4.0) * 0.4, 0, rnd(p.z, 8.0) * 0.4))


## A shelf of rock standing out of a cliff, just big enough to land on.
static func shelf(area: Node3D, wall: int, s: float, y: float, r: float) -> Vector3:
	var f: Array = L.face(wall, s, y)
	var p: Vector3 = f[0]
	var n: Vector3 = f[1]
	var b := WorldProps.body(area, p, atan2(n.x, n.z))
	var pts := PackedVector3Array()
	var radii: Array = []
	for e: Array in [[-3.6, 0.12, -0.9], [-2.4, 0.45, -0.5], [-1.2, 0.80, -0.1], [-0.5, 1.0, 0.2], [-0.12, 1.0, 0.3], [0.0, 0.92, 0.3]]:
		pts.append(Vector3(0, e[0], e[2]))
		radii.append(Vector2(r * 1.25, r) * float(e[1]))
	stand(b, weathered(MeshKit.tube(pts, radii, 18), 0.22, p), mat("rock"))
	return p + n * r * 0.55 + Vector3(0, 0.05, 0)


## A hollow behind an opening in a wall (CanyonLand.HOLES): a tunnel with a flat floor that follows `path` (points on its
## floor, in the opening's own frame: x along the wall, y up, -z into the rock), and a weathered frame round its mouth.
## sizes: [half width, height] at each point.
static func hollow(area: Node3D, id: String, path: PackedVector3Array, sizes: Array, material: String, frame: String = "rock", rough: float = 0.35, end: bool = true) -> StaticBody3D:
	var h: Array = L.HOLES[id]
	var wall: int = h[0]
	var fc: Array = mouth(id)
	var b := WorldProps.body(area, fc[0], fc[1])
	var sh := KeepKit.Sheet.new()
	var ring := 23
	var prev: Array = []
	var run := 0.0
	for i in path.size():
		var ahead: Vector3 = path[mini(i + 1, path.size() - 1)] - path[maxi(0, i - 1)]
		ahead.y = 0.0
		ahead = ahead.normalized()
		if i == 0:
			ahead = Vector3(0, 0, -1)
		var side := Vector3(-ahead.z, 0, ahead.x)
		var hw: float = sizes[i][0]
		var hh: float = sizes[i][1]
		var row: Array = []
		for k in ring + 1:
			var f: float = k / float(ring) * 2.0 - 1.0
			# denser toward the sides, where the arch is steep
			var u: float = signf(f) * (1.0 - pow(1.0 - absf(f), 2.5))
			var p: Vector3 = path[i] + side * u * hw + Vector3(0, L.arch(u) * hh, 0)
			var nn: Vector3 = (path[i] + Vector3(0, hh * 0.4, 0) - p).normalized()
			if i == 0:
				p = Vector3(p.x * (hw + 0.45) / hw, p.y * (hh + 0.5) / hh, -0.45 - p.y * L.BATTER)          # tucked in behind the frame, which leans back with the cliff
			elif i < path.size():
				var g: Vector3 = b.transform * p
				p -= nn * (rnd(g.x * 2.0, g.y * 2.4, g.z * 2.0) + 0.25 + 0.5 * (L._hash(floorf(g.y / 0.9)) - 0.5)) * rough * smoothstep(0.02, 0.28, L.arch(u))
			row.append([p, nn])
		if i > 0:
			run += path[i].distance_to(path[i - 1])
			for k2 in ring:
				sh.quad(prev[k2][0], row[k2][0], row[k2 + 1][0], prev[k2 + 1][0], prev[k2][1], row[k2][1], Vector2(0, run), Vector2(1, run))
			# the floor
			sh.quad(prev[0][0], row[0][0], row[ring][0], prev[ring][0], Vector3.UP, Vector3.UP, Vector2.ZERO, Vector2.ONE)
		else:
			# a sill that comes up out of the ledge, so that nobody (and no ash) stubs a toe on its edge
			sh.quad(Vector3(-hw - 0.4, -0.45, 1.7), Vector3(-hw - 0.4, -0.01, 0.3), Vector3(hw + 0.4, -0.01, 0.3), Vector3(hw + 0.4, -0.45, 1.7), Vector3.UP, Vector3.UP, Vector2.ZERO, Vector2.ONE)
			sh.quad(Vector3(-hw - 0.4, -0.01, 0.3), Vector3(-hw - 0.4, 0.0, -0.5), Vector3(hw + 0.4, 0.0, -0.5), Vector3(hw + 0.4, -0.01, 0.3), Vector3.UP, Vector3.UP, Vector2.ZERO, Vector2.ONE)
		prev = row
	if end:                         # a flat back wall, to paint on
		var mid: Vector3 = path[path.size() - 1] + Vector3(0, float(sizes[path.size() - 1][1]) * 0.45, 0)
		var back: Vector3 = (path[path.size() - 2] - path[path.size() - 1]).normalized()
		for k3 in ring:
			sh.quad(prev[k3][0], prev[k3 + 1][0], mid, mid, back, back, Vector2.ZERO, Vector2.ONE)
		sh.quad(prev[0][0], prev[ring][0], mid, mid, back, back, Vector2.ZERO, Vector2.ONE)
	KeepKit.stand(b, sh, mat(material))
	# the frame: a fat lip of rock that the opening is worn through
	var w: float = float(h[3])
	var tall: float = float(h[4])
	var fat: float = clampf(w * 0.28, 1.0, 1.7)
	var pts := PackedVector3Array()
	var radii: Array = []
	for k4 in 25:
		var a: float = PI * k4 / 24.0
		var u2: float = -cos(a)
		var y: float = tall * pow(sin(a), 0.72)
		var o := Vector2(u2 * w * 1.0, y)
		var push: Vector2 = Vector2(u2, sin(a) * 0.9).normalized() * fat * 0.62
		pts.append(Vector3(o.x + push.x, o.y + push.y - (0.8 if k4 == 0 or k4 == 24 else 0.0), -0.35 - y * L.BATTER))
		radii.append(Vector2(fat * (1.0 + 0.22 * rnd(k4 * 3.0, w * 5.0)), fat * 0.92))
	stand(b, weathered(MeshKit.tube(pts, radii, 12, Vector3(0, 0, 1)), 0.28, fc[0]), mat(frame))
	return b


## Where an opening is: [middle of its sill, which way it looks out (yaw)].
static func mouth(id: String) -> Array:
	var h: Array = L.HOLES[id]
	var spot := func(z: float) -> Vector3:
		match id:
			"garden", "slot":
				return L.bench(L.EAST, 0, z, 1.0)
			"room", "gallery":
				return L.bench(L.EAST, 1, z, 1.0)
			"door":
				return L.bench(L.HEAD, 1, z, 1.0)
		return L.at(h[0], z, L.foot(z), h[2])
	# square to the wall, which is hardly ever square to anything else
	var w: float = float(h[3])
	var a: Vector3 = spot.call(float(h[1]) - w)
	var b: Vector3 = spot.call(float(h[1]) + w)
	var p: Vector3 = (spot.call(float(h[1])) as Vector3).lerp((a + b) * 0.5, 0.5)
	p.y = float(h[2]) + (0.27 if id != "still" else 0.02)
	var d: Vector3 = b - a
	var yaw: float = 0.0
	match int(h[0]):
		L.WEST:
			yaw = atan2(d.z, -d.x)
		L.EAST:
			yaw = atan2(-d.z, d.x)
	return [p, yaw]


# ---------------------------------------------------------------- cloth

## Collects pieces of dyed cloth into one mesh. UV.x is how loose a point is, UV.y runs across.
class Cloth extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()

	## A strip from edge a0-a1 to edge b0-b1 (b loose), `steps` pieces long, sagging by `sag`.
	func strip(a0: Vector3, a1: Vector3, b0: Vector3, b1: Vector3, dye: Color, steps: int = 4, sag: float = 0.0, l0: float = 0.0, l1: float = 1.0, dye2: Color = Color(-1, 0, 0)) -> void:
		var nn: Vector3 = (b0 - a0 + b1 - a1).cross(a1 - a0).normalized()
		if nn == Vector3.ZERO:
			nn = Vector3.UP
		for i in steps:
			var f0: float = float(i) / steps
			var f1: float = float(i + 1) / steps
			var s0 := Vector3(0, -sin(f0 * PI) * sag, 0)
			var s1 := Vector3(0, -sin(f1 * PI) * sag, 0)
			var d: Color = dye if dye2.r < 0.0 or i % 2 == 0 else dye2
			var k: int = v.size()
			v.append_array(PackedVector3Array([a0.lerp(b0, f0) + s0, a1.lerp(b1, f0) + s0, a0.lerp(b0, f1) + s1, a1.lerp(b1, f1) + s1]))
			for q in 4:
				n.append(nn)
				c.append(d)
			uv.append_array(PackedVector2Array([Vector2(lerpf(l0, l1, f0), 0), Vector2(lerpf(l0, l1, f0), 1), Vector2(lerpf(l0, l1, f1), 0), Vector2(lerpf(l0, l1, f1), 1)]))
			idx.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))

	func tri(a: Vector3, b: Vector3, d: Vector3, dye: Color, looseness: float = 0.0) -> void:
		var nn: Vector3 = (b - a).cross(d - a).normalized()
		var k: int = v.size()
		v.append_array(PackedVector3Array([a, b, d]))
		for q in 3:
			n.append(nn)
			c.append(dye)
		uv.append_array(PackedVector2Array([Vector2(0, 0.2), Vector2(0, 0.8), Vector2(looseness, 0.5)]))
		idx.append_array(PackedInt32Array([k, k + 1, k + 2]))

	func mesh() -> ArrayMesh:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


static func hang(parent: Node3D, cloth: Cloth, material: String = "cloth", see: float = 0.0) -> MeshInstance3D:
	var mi := WorldProps.part(parent, cloth.mesh(), mat(material))
	mi.set_meta("nobake", true)
	mi.extra_cull_margin = 1.0
	if see > 0.0:
		mi.visibility_range_end = see
	return mi


## A line of small flags from a to b, hanging in a curve.
static func flags(parent: Node3D, cloth: Cloth, a: Vector3, b: Vector3, sag: float, big: float = 0.42, every: float = 0.8) -> void:
	var ln := PackedVector3Array()
	var fat: Array = []
	for k in 17:
		var f: float = k / 16.0
		ln.append(a.lerp(b, f) - Vector3(0, sin(f * PI) * sag, 0))
		fat.append(0.018)
	WorldProps.part(parent, MeshKit.tube(ln, fat, 4), mat("line"))
	var count: int = int(a.distance_to(b) / every)
	var along: Vector3 = (b - a).normalized()
	for i in range(1, count):
		var f2: float = float(i) / count
		var p: Vector3 = a.lerp(b, f2) - Vector3(0, sin(f2 * PI) * sag, 0)
		var dye: Color = DYES[(i * 2 + int(absf(a.x))) % 5].darkened(0.10 * absf(sin(i * 2.7)))
		var h: float = big * (0.9 + 0.35 * absf(sin(i * 1.9)))
		cloth.strip(p - along * big * 0.40, p + along * big * 0.40, p - along * big * 0.38 - Vector3(0, h, 0), p + along * big * 0.38 - Vector3(0, h, 0), dye, 3)


## A streamer on a pole. It shows which way the wind goes, and whether there is any. Returns [cloth mesh, its material].
static func streamer(area: Node3D, p: Vector3, tall: float, dye: Color, way: Vector3, long_: float = 2.6) -> Array:
	var b := WorldProps.body(area, p)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.03, tall * 0.5, 0), Vector3(0, tall, 0)]), [0.075, 0.06, 0.04], 7), WorldProps.mat("pale_wood"))
	WorldProps.part(b, WorldProps.ball(), mat("bronze"), Vector3(0, tall + 0.05, 0), Vector3.ONE * 0.09)
	WorldProps.cyl(b, 0.09, tall)
	var c := Cloth.new()
	var up := Vector3(0, 0.26, 0)
	var top := Vector3(0, tall - 0.35, 0)
	var tip: Vector3 = top + way.normalized() * long_ - Vector3(0, 0.25, 0)
	c.strip(top - up, top + up, tip - up * 0.25, tip + up * 0.25, dye, 9, 0.0, 0.0, 1.0, dye.lerp(DYES[2], 0.75) if dye.s > 0.2 else dye.lightened(0.12))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/canyon_cloth.gdshader")
	m.set_shader_parameter("reach", 0.40)
	var mi := WorldProps.part(b, c.mesh(), m)
	mi.set_meta("nobake", true)
	mi.extra_cull_margin = 1.0
	return [mi, m, top]


## A kite, its frame and tail, face along +z, about `s` metres across. pattern 0..4; 9 is the old one.
static func kite_mesh(s: float, pattern: int) -> Cloth:
	var c := Cloth.new()
	var a: Color = DYES[pattern % 5]
	var b2: Color = DYES[(pattern + 2) % 5]
	if pattern == 9:
		a = Color(0.93, 0.88, 0.76)
		b2 = a
	var top := Vector3(0, 0.62, 0) * s
	var low := Vector3(0, -0.88, 0) * s
	var lf := Vector3(-0.56, 0.16, 0) * s
	var rt := Vector3(0.56, 0.16, 0) * s
	var o := Vector3(0, 0.16, 0.10) * s
	c.tri(top, o, lf, a)
	c.tri(o, top, rt, b2)
	c.tri(o, low, lf, b2)
	c.tri(low, o, rt, a)
	if pattern == 9:
		# somebody sewed a girl on it: arms out, a blue dress, and hair that took a whole red coat. Every patch lies on the
		# cloth, one half to each side of the ridge.
		var lie := func(x: float, y: float, over: float) -> Vector3:
			var fall: float = absf(x) / 0.56 + (absf(y - 0.16) / (0.46 if y > 0.16 else 1.04))
			return Vector3(x, y, 0.10 * (1.0 - fall) + over) * s
		for sd: float in [-1.0, 1.0]:
			for pt: Array in [[Vector2(0, 0.10), Vector2(0.17, -0.50), Vector2(0, -0.50), Color(0.20, 0.47, 0.52), 0.030],
					[Vector2(0, 0.10), Vector2(0.44, 0.17), Vector2(0, 0.01), Color(0.95, 0.60, 0.20), 0.040],
					[Vector2(0, 0.46), Vector2(0.17, 0.34), Vector2(0, 0.10), Color(0.80, 0.20, 0.09), 0.045], [Vector2(0.17, 0.34), Vector2(0.21, 0.14), Vector2(0, 0.24), Color(0.80, 0.20, 0.09), 0.045],
					[Vector2(0, 0.30), Vector2(0.075, 0.22), Vector2(0, 0.13), Color(0.90, 0.68, 0.50), 0.055],
					[Vector2(0, 0.62), Vector2(0.07, 0.56), Vector2(0, 0.52), Color(0.80, 0.20, 0.09), 0.012], [Vector2(0.56, 0.16), Vector2(0.49, 0.10), Vector2(0.47, 0.19), Color(0.80, 0.20, 0.09), 0.012]]:
				var q: Array = [0, 1, 2].map(func(i: int) -> Vector3: return lie.call((pt[i] as Vector2).x * sd, (pt[i] as Vector2).y, float(pt[4])))
				if sd > 0.0:
					c.tri(q[0], q[1], q[2], pt[3])
				else:
					c.tri(q[0], q[2], q[1], pt[3])
	var at: Vector3 = low
	for k in 7:
		var next: Vector3 = low + Vector3(sin(k * 1.1) * 0.10, -0.34 * (k + 1), -0.05 * k) * s
		c.strip(at + Vector3(-0.018, 0, 0) * s, at + Vector3(0.018, 0, 0) * s, next + Vector3(-0.018, 0, 0) * s, next + Vector3(0.018, 0, 0) * s, DYES[2], 1, 0.0, k / 7.0, (k + 1) / 7.0)
		if k % 2 == 1:
			c.tri(next, next + Vector3(-0.17, 0.06, 0) * s, next + Vector3(-0.17, -0.07, 0) * s, DYES[(k + pattern) % 5], 0.0)
			c.tri(next, next + Vector3(0.17, -0.06, 0) * s, next + Vector3(0.17, 0.07, 0) * s, DYES[(k + pattern) % 5], 0.0)
		at = next
	return c


static func kite_frame(parent: Node3D, s: float) -> void:
	for e: Array in [[Vector3(0, 0.64, -0.012) * s, Vector3(0, -0.90, -0.012) * s], [Vector3(-0.58, 0.16, -0.012) * s, Vector3(0.58, 0.16, -0.012) * s]]:
		WorldProps.part(parent, MeshKit.tube(PackedVector3Array([e[0], ((e[0] as Vector3) + (e[1] as Vector3)) * 0.5 + Vector3(0, 0, 0.03) * s, e[1]]), [0.012 * s, 0.015 * s, 0.012 * s], 5), WorldProps.mat("dark_wood"))


## A kite flying from a peg: the whole of it, line and all, leans about in the wind. `lean`: which way it is blown.
static func kite(area: Node3D, peg: Vector3, line: float, lean: Vector3, pattern: int, s: float = 1.3) -> Node3D:
	var sw := WorldSway.new()
	sw.position = peg
	sw.axis = lean.normalized().cross(Vector3.UP).normalized()
	sw.amount = 0.07
	sw.rate = 0.7 + 0.13 * (pattern % 4)
	area.add_child(sw)
	var top: Vector3 = lean.normalized() * line * 0.62 + Vector3(0, line * 0.78, 0)
	var pts := MeshKit.bezier(Vector3.ZERO, top * 0.33 - Vector3(0, line * 0.10, 0), top * 0.7 - Vector3(0, line * 0.07, 0), top, 10)
	var fat: Array = []
	for k in pts.size():
		fat.append(0.012)
	var string := WorldProps.part(sw, MeshKit.tube(pts, fat, 3), mat("line"))
	string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var k2 := WorldSway.new()
	k2.position = top
	k2.axis = Vector3(0, 0, 1)
	k2.amount = 0.16
	k2.rate = 1.1 + 0.2 * (pattern % 3)
	k2.rotation = Vector3(-0.55, atan2(-lean.x, -lean.z), 0)
	sw.add_child(k2)
	hang(k2, kite_mesh(s, pattern), "tail")
	kite_frame(k2, s)
	return sw


# ---------------------------------------------------------------- wood and rope

## A hanging bridge between two points. If `into` is given, its parts go in there (a Broken's whole), three boards at a time.
static func bridge(area: Node3D, a: Vector3, b: Vector3, sag: float, cloth: Cloth = null, into: StaticBody3D = null) -> StaticBody3D:
	var body: StaticBody3D = into if into != null else WorldProps.body(area, a)
	var span: Vector3 = b - a
	var flat := Vector3(span.x, 0, span.z)
	var side: Vector3 = flat.normalized().cross(Vector3.UP)
	var steps: int = int(flat.length() / 0.46)
	var yaw: float = atan2(flat.x, flat.z)
	var pts := PackedVector3Array()
	var sides := PackedVector3Array()
	var rail_l := PackedVector3Array()
	var rail_r := PackedVector3Array()
	var fat: Array = []
	var at := func(f: float) -> Vector3: return Vector3(span.x * f, span.y * smoothstep(0.03, 0.97, f), span.z * f) - Vector3(0, pow(sin(f * PI), 1.8) * sag, 0)
	var group: Array = []
	for k in steps + 1:
		var f: float = float(k) / steps
		var p: Vector3 = at.call(f)
		pts.append(p)
		sides.append(side)
		var next: Vector3 = at.call(minf(1.0, f + 0.02))
		var prev: Vector3 = at.call(maxf(0.0, f - 0.02))
		var tilt: float = -atan2(next.y - prev.y, Vector2(next.x - prev.x, next.z - prev.z).length())
		if k < steps:
			var board: Mesh = WorldProps.mesh("cn_board%d" % (k % 4), func() -> Mesh: return MeshKit.round_box(Vector3(1.62 + (k % 4) * 0.09, 0.08, 0.35), 0.03, 0.035, 21 + k % 4))
			group.append([board, Transform3D(Basis.from_euler(Vector3(tilt, yaw + sin(k * 2.3) * 0.03, sin(k * 2.9) * 0.025)), p + Vector3(sin(k * 4.1) * 0.03, -0.045, 0))])
			if group.size() == 4 or k == steps - 1:
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				var home: Vector3 = (group[0][1] as Transform3D).origin
				for e: Array in group:
					st.append_from(e[0], 0, Transform3D((e[1] as Transform3D).basis, (e[1] as Transform3D).origin - home))
				WorldProps.part(body, st.commit(), WorldProps.mat("pale_wood" if (k / 4) % 3 == 0 else "wood"), home)
				group.clear()
		if k % 4 == 0 or k == steps:
			var lift: float = 0.95 - sin(f * PI) * 0.08
			fat.append(0.032)
			for i in 2:
				var s: float = -1.0 if i == 0 else 1.0
				if i == 0:
					rail_l.append(p + side * s * 0.88 + Vector3(0, lift, 0))
				else:
					rail_r.append(p + side * s * 0.88 + Vector3(0, lift, 0))
				WorldProps.part(body, MeshKit.tube(PackedVector3Array([p + side * s * 0.78, p + side * s * 0.88 + Vector3(0, lift, 0)]), [0.016, 0.016], 4), WorldProps.mat("rope"))
	for r: PackedVector3Array in [rail_l, rail_r]:
		WorldProps.part(body, MeshKit.tube(r, fat, 6), WorldProps.mat("rope"))
		for k2 in r.size() - 1:
			WorldProps.collider(body, Vector3(0.08, 1.0, r[k2].distance_to(r[k2 + 1])), (r[k2] + r[k2 + 1]) * 0.5 - Vector3(0, 0.45, 0), Vector3(-atan2(r[k2 + 1].y - r[k2].y, flat.length() / (r.size() - 1)), yaw, 0))
		if cloth != null:
			for k3 in r.size() - 1:
				var q: Vector3 = (r[k3] + r[k3 + 1]) * 0.5
				var d: Vector3 = flat.normalized() * 0.2
				cloth.strip(q - d, q + d, q - d - Vector3(0, 0.36, 0), q + d - Vector3(0, 0.36, 0), DYES[(k3 + int(absf(a.x))) % 5], 2)
	body.add_child(NestwoodVillage.strip_shape(pts, sides, 0.88))
	return body


## The two stout posts a bridge hangs from.
static func gateposts(area: Node3D, p: Vector3, way: Vector3) -> void:
	var b := WorldProps.body(area, p, atan2(way.x, way.z))
	for sx: float in [-1.0, 1.0]:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 1.02, -0.8, 0), Vector3(sx * 0.98, 0.9, 0.02), Vector3(sx * 1.05, 2.5, -0.05)]), [0.17, 0.14, 0.11], 8), WorldProps.mat("dark_wood"))
		WorldProps.part(b, MeshKit.ring(0.16, 0.16, Vector2(0.05, 0.06), 12, 6), WorldProps.mat("rope"), Vector3(sx * 0.99, 0.95, 0))
		WorldProps.part(b, MeshKit.ring(0.155, 0.155, Vector2(0.05, 0.06), 12, 6), WorldProps.mat("rope"), Vector3(sx * 0.99, 1.06, 0))
		WorldProps.part(b, WorldProps.ball(), mat("red"), Vector3(sx * 1.05, 2.52, -0.05), Vector3(0.16, 0.13, 0.16))
		WorldProps.cyl(b, 0.16, 2.5, Vector3(sx * 1.0, 0, 0))


## A rope from one place to another, by way of a sag.
static func rope(parent: Node3D, a: Vector3, b: Vector3, sag: float, r: float = 0.03) -> void:
	var pts := PackedVector3Array()
	var fat: Array = []
	for k in 11:
		var f: float = k / 10.0
		pts.append(a.lerp(b, f) - Vector3(0, sin(f * PI) * sag, 0))
		fat.append(r)
	WorldProps.part(parent, MeshKit.tube(pts, fat, 5), WorldProps.mat("rope"))


# ---------------------------------------------------------------- green things

## A plant of `n` arching leaves. Returned as one mesh, root at the origin, about a metre tall.
static func plant(id: String, n: int, h: float, w: float, droop: float) -> Mesh:
	return WorldProps.mesh("cn_plant_" + id, func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in n:
			var a: float = k * 2.4
			var o := Vector3(sin(a), 0, cos(a))
			var tall: float = h * (0.7 + 0.3 * absf(sin(k * 3.7)))
			var far: float = h * droop * (0.6 + 0.5 * absf(sin(k * 1.7)))
			var side := Vector3(o.z, 0, -o.x)
			var was: Array = []
			for i in 6:
				var f: float = i / 5.0
				var p: Vector3 = o * far * f + Vector3(0, tall * (f * 1.6 - f * f * (0.6 + droop * 0.6)), 0)
				var wide: float = w * sin(clampf(f * 0.85 + 0.12, 0.0, 1.0) * PI)
				var now: Array = [p - side * wide, p + side * wide]
				if i > 0:
					var nn: Vector3 = ((p - (was[0] as Vector3)).cross(side)).normalized()
					if nn.y < 0.0:
						nn = -nn
					for q: Array in [[was[0], f - 0.2], [now[0], f], [was[1], f - 0.2], [was[1], f - 0.2], [now[0], f], [now[1], f]]:
						st.set_normal((nn + Vector3.UP * 0.6).normalized())
						st.set_uv(Vector2(0.5, q[1]))
						st.add_vertex(q[0])
				was = now
		st.index()
		return st.commit())


## A shaft of light: [from above] to a floor, soft at its edges.
static func light_shaft(parent: Node3D, top: Vector3, foot: Vector3, r0: float, r1: float, col: Color) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/canyon_shaft.gdshader")
	m.set_shader_parameter("tint", col)
	var mi := WorldProps.part(parent, MeshKit.tube(PackedVector3Array([top, foot]), [r0, r1], 20, Vector3.RIGHT, false, false), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("nobake", true)
	return mi


## A painting on a wall: `kind` 0 the four pipes, 1 the girl who flew, 2 hands and birds.
static func painting(parent: Node3D, pos: Vector3, yaw: float, size: Vector2, kind: int, tilt: float = 0.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/canyon_paint.gdshader")
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("aspect", size.x / size.y)
	var mi := WorldProps.part(parent, q, m, pos, Vector3.ONE, Vector3(tilt, yaw, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("nobake", true)
	return mi
