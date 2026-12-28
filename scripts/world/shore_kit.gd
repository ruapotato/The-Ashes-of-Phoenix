class_name ShoreKit
extends RefCounted
## What the Far Shore is built from: clinker hulls (which are boats one way up and roofs the other), crags, planked
## decks on stilts, and rock hollowed out of a field (ShoreRock) for the places one can go inside.

static var _mats: Dictionary = {}
static var _nz: FastNoiseLite


static func mat(id: String) -> ShaderMaterial:
	if _mats.has(id):
		return _mats[id]
	var m: ShaderMaterial
	match id:
		"plank":
			m = Mats.toon(Color(0.62, 0.53, 0.42), {"kind": "wood", "outline": 0.010, "grain": 0.32, "grain_scale": 5.0, "shade_soft": 0.1})
		"stilt":
			m = Mats.toon(Color(0.40, 0.31, 0.24), {"kind": "wood", "outline": 0.012, "grain": 0.4, "grain_scale": 4.0, "moss": Color(0.16, 0.24, 0.14), "moss_amount": 0.9})
		"tar":
			m = Mats.toon(Color(0.20, 0.17, 0.18), {"kind": "wood", "outline": 0.012, "grain": 0.35, "grain_scale": 5.0})
		"net":
			m = Mats.toon(Color(0.30, 0.46, 0.44), {"kind": "net", "outline": 0.0, "double_sided": true})
		"cork":
			m = Mats.toon(Color(0.86, 0.50, 0.24), {"kind": "stone", "outline": 0.006, "grain": 0.3, "grain_scale": 12.0})
		"sail":
			m = Mats.toon(Color(0.95, 0.90, 0.78), {"kind": "cloth", "color2": Color(0.86, 0.76, 0.58), "gradient": 1.0, "outline": 0.010, "double_sided": true, "shade_soft": 0.35})
		"sail_red":
			m = Mats.toon(Color(0.84, 0.25, 0.15), {"kind": "cloth", "color2": Color(0.60, 0.13, 0.12), "gradient": 1.0, "outline": 0.010, "double_sided": true, "shade_soft": 0.35})
		"lamp":
			m = Mats.toon(Color(1.0, 0.74, 0.34), {"emission": Color(0.7, 0.3, 0.05), "outline": 0.004})
		"chain":
			m = Mats.toon(Color(0.36, 0.26, 0.22), {"kind": "metal", "outline": 0.008, "grain": 0.4, "grain_scale": 6.0, "spec": 0.3})
		"white":
			m = Mats.toon(Color(0.94, 0.92, 0.86), {"kind": "plaster", "unit": -1.0, "outline": 0.02, "grain": 0.16, "grain_scale": 1.6, "shade_soft": 0.08})
		"rock":
			m = rock({})
		"crag":
			m = rock({"turf_amount": 1.0, "turf_from": 1.4})
		"gannet":
			m = rock({"turf_amount": 1.0, "turf_from": 20.0, "guano": 0.62, "guano_from": 8.0, "pale": Color(0.84, 0.76, 0.62)})
		"throat":
			m = rock({"turf_amount": 0.9, "turf_from": 9.0, "pale": Color(0.58, 0.54, 0.52), "dark": Color(0.34, 0.31, 0.34), "seam": Color(0.44, 0.33, 0.33), "bed": 2.3})
		"black":
			m = Mats.toon(Color(0.02, 0.03, 0.04), {"outline": 0.0, "rim": 0.0})
		_:
			m = Mats.toon(Color.MAGENTA)
	_mats[id] = m
	return m


## Boat paint, by colour: planks painted once a year by somebody with opinions.
static func paint(c: Color, inside: Color = Color(-1, 0, 0)) -> ShaderMaterial:
	var key: String = "paint_" + c.to_html() + inside.to_html()
	if not _mats.has(key):
		var o: Dictionary = {"kind": "paint", "outline": 0.014, "double_sided": true, "grain": 0.26, "grain_scale": 3.5, "shade_soft": 0.1}
		if inside.r >= 0.0:
			o["color2"] = inside
			o["gradient"] = 1.0
			o["grad_pow"] = 5.0
		_mats[key] = Mats.toon(c, o)
	return _mats[key]


## For things that move (the grain is pinned to the world and would crawl over them).
static func moving(c: Color, c2: Color = Color(-1, 0, 0), both: bool = true, high: float = 2.5) -> ShaderMaterial:
	var o: Dictionary = {"outline": 0.012, "double_sided": both, "shade_soft": 0.1}
	if c2.r >= 0.0:
		o["color2"] = c2
		o["gradient"] = 1.0
		o["grad_pow"] = high
	return Mats.toon(c, o)


static func rock(opts: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/shore_rock.gdshader")
	m.set_shader_parameter("unit", 0.85)          # how large the facets are that the sea has broken it into
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	return m


static func weed(root: Color, tip: Color, bend: float, slow: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/shore_weed.gdshader")
	m.set_shader_parameter("root_color", root)
	m.set_shader_parameter("tip_color", tip)
	m.set_shader_parameter("bend", bend)
	m.set_shader_parameter("slow", slow)
	return m


static func noise() -> FastNoiseLite:
	if _nz == null:
		_nz = FastNoiseLite.new()
		_nz.seed = 31
		_nz.frequency = 0.09
		_nz.fractal_octaves = 3
	return _nz


# ---------------------------------------------------------------- hulls

## Half the beam of a hull at t = -1 (stern) .. 1 (stem), as a share of its widest. `transom`: how wide the stern is cut.
static func beam(t: float, transom: float = 0.0) -> float:
	if t < 0.0:
		return lerpf(pow(maxf(0.0, 1.0 - pow(-t, 2.4)), 0.62), 1.0 - (1.0 - transom) * pow(-t, 2.2), 1.0 if transom > 0.0 else 0.0)
	return pow(maxf(0.0, 1.0 - pow(t, 2.2)), 0.74)


## A clinker-built hull along z, stem at +z: gunwales at y = 0 amidships, keel below. Half length, half beam, depth,
## how far the ends sweep up. UV.y runs from the keel to the gunwale.
static func hull(half: float, wide: float, deep: float, sheer: float, transom: float = 0.0, stations: int = 22, strakes: int = 6) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var per: int = strakes * 4 + 2
	for s in stations + 1:
		var t: float = -1.0 + 2.0 * s / stations
		var b: float = maxf(0.015, wide * beam(t, transom))
		var gun: float = sheer * (t * t if t > 0.0 else t * t * 0.7)
		var d: float = deep * (1.0 - 0.30 * pow(absf(t), 3.0)) + gun * 0.85
		for side in 2:
			var sg: float = -1.0 if side == 0 else 1.0
			for k in strakes:
				for e in 2:
					var kk: int = k if side == 0 else strakes - 1 - k
					var ee: int = e if side == 0 else 1 - e
					var u: float = (float(kk) + ee) / strakes          # 0 at the gunwale, 1 at the keel
					var a: float = u * PI * 0.5
					var lap: float = 0.028 * (1.0 - ee) * minf(1.0, wide) * smoothstep(0.0, 0.45, b / wide)
					verts.append(Vector3(sg * (b * pow(cos(a), 0.72) + lap * (1.0 if kk > 0 else 0.4)), gun - d * pow(sin(a), 1.15) - lap * 0.4, t * half))
					uvs.append(Vector2(float(s) / stations, 1.0 - u))
	per = strakes * 4
	for s2 in stations:
		for k2 in per - 1:
			var i: int = s2 * per + k2
			idx.append_array(PackedInt32Array([i, i + per, i + 1, i + 1, i + per, i + per + 1]))
	if transom > 0.0:
		var c: int = verts.size()
		verts.append(Vector3(0, -deep * 0.25, -half))
		uvs.append(Vector2(0, 0.6))
		for k3 in per - 1:
			idx.append_array(PackedInt32Array([c, k3, k3 + 1]))
		idx.append_array(PackedInt32Array([c, per - 1, 0]))
	return MeshKit.build(verts, uvs, idx)


## The line of a hull's rail, port or starboard, for the capping.
static func rail(half: float, wide: float, sheer: float, sg: float, transom: float = 0.0, n: int = 16) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s in n + 1:
		var t: float = -1.0 + 2.0 * s / n
		out.append(Vector3(sg * wide * beam(t, transom), sheer * (t * t if t > 0.0 else t * t * 0.7), t * half))
	return out


## A flat floor for a hull, `low` under its rail, planked fore and aft.
static func sole(half: float, wide: float, deep: float, low: float, transom: float = 0.0) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var k: float = pow(cos(asin(clampf(pow(low / deep, 1.0 / 1.15), 0.0, 1.0))), 0.72)
	for s in 15:
		var t: float = -0.97 + 1.86 * s / 14.0
		var w: float = wide * beam(t, transom) * k * 0.92 * (1.0 - 0.25 * pow(absf(t), 3.0))
		for x: float in [-1.0, 1.0]:
			verts.append(Vector3(x * w, -low, t * half))
			uvs.append(Vector2(0, 0))
	for s2 in 14:
		var i: int = s2 * 2
		idx.append_array(PackedInt32Array([i, i + 2, i + 1, i + 1, i + 2, i + 3]))
	return MeshKit.build(verts, uvs, idx)


static func even(n: int, r: Variant) -> Array:
	var out: Array = []
	for i in n:
		out.append(r)
	return out


# ---------------------------------------------------------------- crags

## A stack or cliff: rings at the given [height, radius] stations, pushed in and out by noise, with ledges where the
## beds of the rock stand proud. Closed on top. Returns the body.
static func crag(area: Node3D, at: Vector3, profile: Array, seed_: int, lump: float, material: Material, squash: Vector2 = Vector2.ONE, segs: int = 44) -> StaticBody3D:
	var nz := FastNoiseLite.new()
	nz.seed = seed_
	nz.frequency = 0.5
	nz.fractal_octaves = 3
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var rings: int = profile.size()
	for r in rings:
		var y: float = profile[r][0]
		var rad: float = profile[r][1]
		var ledge: float = 0.35 * sin(y * 1.9 + seed_) + 0.25 * sin(y * 4.3)
		for k in segs:
			var a: float = TAU * k / segs
			var d := Vector2(sin(a), cos(a))
			var w: float = nz.get_noise_3d(d.x * 2.2, y * 0.10, d.y * 2.2) * 1.4 + nz.get_noise_3d(d.x * 6.0, y * 0.35, d.y * 6.0) * 0.6
			var q: float = maxf(0.05, rad + (w * lump + ledge * lump * 0.16) * minf(1.0, rad / (lump * 2.0 + 0.01)))
			verts.append(Vector3(d.x * q * squash.x, y + nz.get_noise_2d(a * 3.0, y) * lump * 0.10, d.y * q * squash.y))
			uvs.append(Vector2(float(k) / segs, float(r) / rings))
	for r2 in rings - 1:
		for k2 in segs:
			var a0: int = r2 * segs + k2
			var a1: int = r2 * segs + (k2 + 1) % segs
			idx.append_array(PackedInt32Array([a0, a0 + segs, a1, a1, a0 + segs, a1 + segs]))
	var top: int = verts.size()
	verts.append(Vector3(0, float(profile[rings - 1][0]) + 0.1, 0))
	uvs.append(Vector2(0.5, 1.0))
	for k3 in segs:
		idx.append_array(PackedInt32Array([top, (rings - 1) * segs + (k3 + 1) % segs, (rings - 1) * segs + k3]))
	var mesh: ArrayMesh = MeshKit.build(verts, uvs, idx)
	return stone_body(area, at, mesh, material)


static func stone_body(area: Node3D, at: Vector3, mesh: ArrayMesh, material: Material) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = at
	b.set_meta("nobake", true)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	b.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh: ConcavePolygonShape3D = mesh.create_trimesh_shape()
	sh.backface_collision = true
	cs.shape = sh
	b.add_child(cs)
	area.add_child(b)
	return b


## A shelf of rock wide enough to walk, along a line: its outer edge breaks away underneath.
static func shelf(body: StaticBody3D, line: PackedVector3Array, inward: Callable, wide: float, material: Material) -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var nz: FastNoiseLite = noise()
	for i in line.size():
		var p: Vector3 = line[i]
		var o: Vector3 = inward.call(p)
		var w: float = wide + nz.get_noise_2d(i * 6.0, 3.0) * 0.8
		var lip := Vector3(0, nz.get_noise_2d(i * 9.0, 40.0) * 0.16, 0)
		for v: Vector3 in [p + o * 2.6, p, p - o * w + lip, p - o * (w + 0.12) - Vector3(0, 0.5, 0), p - o * w * 0.45 - Vector3(0, 1.3 + nz.get_noise_2d(i * 8.0, 80.0), 0), p + o * 2.2 - Vector3(0, 2.6, 0)]:
			verts.append(v)
			uvs.append(Vector2(0, float(i) / line.size()))
	for i2 in line.size() - 1:
		for k in 5:
			var a: int = i2 * 6 + k
			idx.append_array(PackedInt32Array([a, a + 1, a + 6, a + 1, a + 7, a + 6]))
	var mesh: ArrayMesh = MeshKit.build(verts, uvs, idx)
	# (wound whichever way the line runs: the top has to face up)
	var nrm: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	if nrm[7].y < 0.0:
		for t in range(0, idx.size(), 3):
			var s: int = idx[t]
			idx[t] = idx[t + 1]
			idx[t + 1] = s
		mesh = MeshKit.build(verts, uvs, idx)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh: ConcavePolygonShape3D = mesh.create_trimesh_shape()
	sh.backface_collision = true
	cs.shape = sh
	body.add_child(cs)


# ---------------------------------------------------------------- decks on stilts

static func plank_mesh(i: int) -> Mesh:
	return WorldProps.mesh("shore_plank_%d" % (i % 5), func() -> Mesh: return MeshKit.round_box(Vector3(1.0, 0.10, 0.36), 0.03, 0.02, 40 + i % 5))


static func stilt(b: Node3D, x: float, z: float, top: float, bed: float, r: float = 0.13) -> void:
	var lean: float = noise().get_noise_2d(x * 9.0, z * 9.0) * 0.25
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(x + lean, bed - 0.6, z - lean), Vector3(x + lean * 0.4, (top + bed) * 0.5, z), Vector3(x, top, z)]), [r * 1.15, r, r * 0.92], 7), mat("stilt"))


## A boardwalk from a to b (their y is the height of the boards). `ropes`: -1, 0, 1 or 2 (both): which side is roped.
static func walk(area: Outdoor, a: Vector3, b: Vector3, wide: float = 2.0, ropes: int = 0, stilts: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	area.add_child(body)
	var along: Vector3 = b - a
	var n: int = maxi(1, int(along.length() / 0.40))
	var yaw: float = atan2(along.x, along.z)
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var nz: FastNoiseLite = noise()
	for i in n:
		var p: Vector3 = a + along * ((i + 0.5) / n)
		var j: float = nz.get_noise_2d(p.x * 21.0, p.z * 21.0)
		var w: float = wide + j * 0.34
		WorldProps.part(body, plank_mesh(i), mat("plank"), p + side * j * 0.10 + Vector3(0, -0.05 + j * 0.02, 0), Vector3(w, 1.0, 1.0), Vector3(-atan2(along.y, Vector2(along.x, along.z).length()) + j * 0.05, yaw + j * 0.09, j * 0.04))
	WorldProps.collider(body, Vector3(wide, 0.24, along.length() + 0.1), (a + b) * 0.5 - Vector3(0, 0.12, 0), Vector3(-atan2(along.y, Vector2(along.x, along.z).length()), yaw, 0))
	for sg: float in [-1.0, 1.0]:
		WorldProps.part(body, MeshKit.tube(PackedVector3Array([a + side * sg * wide * 0.36 - Vector3(0, 0.19, 0), b + side * sg * wide * 0.36 - Vector3(0, 0.19, 0)]), [0.08, 0.08], 6), mat("stilt"))
	var posts: int = maxi(1, int(along.length() / 3.4))
	for k in posts + 1:
		var q: Vector3 = a + along * (float(k) / posts)
		for sg2: float in [-1.0, 1.0]:
			var at: Vector3 = q + side * sg2 * (wide * 0.5 - 0.02)
			var roped: bool = ropes == 2 or float(ropes) == sg2
			if stilts:
				stilt(body, at.x, at.z, q.y + (0.95 if roped else 0.0), area.height_at(at.x, at.z))
			if roped and k > 0:
				var q0: Vector3 = a + along * (float(k - 1) / posts) + side * sg2 * (wide * 0.5 - 0.02)
				WorldProps.part(body, MeshKit.tube(MeshKit.bezier(q0 + Vector3(0, 0.88, 0), q0.lerp(at, 0.3) + Vector3(0, 0.62, 0), q0.lerp(at, 0.7) + Vector3(0, 0.62, 0), at + Vector3(0, 0.88, 0), 6), even(7, 0.028), 5), WorldProps.mat("rope"))
	return body


## A round deck, planked straight across, on a ring of stilts.
static func deck(area: Outdoor, c: Vector3, r: float, yaw: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	area.add_child(body)
	var nz: FastNoiseLite = noise()
	var n: int = int(r * 2.0 / 0.40)
	var f := Vector3(sin(yaw), 0, cos(yaw))
	for i in n:
		var o: float = -r + (i + 0.5) * (2.0 * r / n)
		var half: float = sqrt(maxf(0.1, r * r - o * o))
		var j: float = nz.get_noise_2d(c.x * 5.0 + i * 13.0, c.z)
		var p: Vector3 = c + f * o + Vector3(0, -0.05 + j * 0.02, 0)
		WorldProps.part(body, plank_mesh(i), mat("plank"), p, Vector3(half * 2.0 + j * 0.5, 1.0, 1.0), Vector3(0, yaw + j * 0.03, j * 0.012))
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = 0.24
	cs.shape = cyl
	cs.position = c - Vector3(0, 0.12, 0)
	body.add_child(cs)
	WorldProps.part(body, MeshKit.ring(r - 0.25, r - 0.25, Vector2(0.09, 0.10), 26, 5), mat("stilt"), c - Vector3(0, 0.2, 0))
	var posts: int = maxi(5, int(r * 1.7))
	for k in posts:
		var a: float = TAU * k / posts + 0.3
		stilt(body, c.x + sin(a) * (r - 0.25), c.z + cos(a) * (r - 0.25), c.y - 0.05, area.height_at(c.x + sin(a) * r, c.z + cos(a) * r), 0.15)
	return body


## Steps down into the water, so that there is always a way out of it, whatever the tide is doing.
static func steps(area: Outdoor, top: Vector3, yaw: float, wide: float = 2.0, low: float = -1.9) -> void:
	var body := StaticBody3D.new()
	area.add_child(body)
	var f := Vector3(sin(yaw), 0, cos(yaw))
	top += f * 0.28                  # (clear of the deck's own edge, or there is a lip to trip on)
	var n: int = int(ceil((top.y - low) / 0.30))
	for i in n:
		var p: Vector3 = top + f * (0.18 + i * 0.42) - Vector3(0, 0.30 * (i + 1) - 0.12, 0)
		WorldProps.part(body, plank_mesh(i), mat("plank"), p - Vector3(0, 0.05, 0), Vector3(wide, 1.3, 1.25), Vector3(0, yaw, noise().get_noise_1d(i * 30.0) * 0.05))
	var run: float = n * 0.42
	var drop: float = n * 0.30
	WorldProps.collider(body, Vector3(wide, 0.2, sqrt(run * run + drop * drop)), top + f * run * 0.5 - Vector3(0, drop * 0.5 + 0.10, 0), Vector3(atan2(drop, run), yaw, 0))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	for sg: float in [-1.0, 1.0]:
		WorldProps.part(body, MeshKit.tube(PackedVector3Array([top + side * sg * wide * 0.46 - Vector3(0, 0.12, 0), top + side * sg * wide * 0.46 + f * run - Vector3(0, drop + 0.12, 0)]), [0.07, 0.07], 6), mat("stilt"))
		var e: Vector3 = top + side * sg * wide * 0.5 + f * 0.1
		stilt(body, e.x, e.z, top.y + 0.8, area.height_at(e.x, e.z), 0.12)


# ---------------------------------------------------------------- huts

## A hut under an upturned boat. Oval, planked, with a stove pipe, a porthole or two and an arched door on local +z.
## Returns the body; its floor is at y = 0 and stands on whatever deck is there.
static func hut(area: Node3D, at: Vector3, yaw: float, long: float, wide: float, tall: float, colour: Color, stripe: Color, wall: Color, lamp: ShaderMaterial, pipe: bool = true) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = at
	b.rotation.y = yaw
	area.add_child(b)
	# the boat lies across the door: its length is local x
	var turn := Vector3(0, PI * 0.5, 0)
	var segs := 40
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var pts := PackedVector3Array()
	for r in 4:
		var y: float = [-0.1, 0.35, tall * 0.6, tall + 0.35][r]
		for k in segs + 1:
			var a: float = TAU * k / segs
			var o := Vector2(sin(a), cos(a))
			var sq: float = pow(pow(absf(o.x), 2.8) + pow(absf(o.y), 2.8), -1.0 / 2.8)
			var out: float = 1.0 + 0.012 * (k % 2) - 0.03 * r / 3.0
			var p := Vector3(o.x * sq * long * 0.80 * out, y, o.y * sq * wide * 0.80 * out)
			verts.append(p)
			uvs.append(Vector2(float(k) / segs, r / 3.0))
			if r == 0 or r == 3:
				pts.append(p)
	for r2 in 3:
		for k2 in segs:
			var i: int = r2 * (segs + 1) + k2
			idx.append_array(PackedInt32Array([i, i + segs + 1, i + 1, i + 1, i + segs + 1, i + segs + 2]))
	WorldProps.part(b, MeshKit.build(verts, uvs, idx), paint(wall.darkened(0.12), wall))
	var cs := CollisionShape3D.new()
	var cv := ConvexPolygonShape3D.new()
	cv.points = pts
	cs.shape = cv
	b.add_child(cs)
	# posts at the corners of the oval, and a sill
	for k3 in 8:
		var a3: float = TAU * (k3 + 0.5) / 8.0
		var o3 := Vector2(sin(a3), cos(a3))
		var sq3: float = pow(pow(absf(o3.x), 2.8) + pow(absf(o3.y), 2.8), -1.0 / 2.8)
		WorldProps.part(b, MeshKit.column([[-0.1, 0.10, 0.10], [tall + 0.3, 0.075, 0.075]], 7), mat("stilt"), Vector3(o3.x * sq3 * long * 0.81, 0, o3.y * sq3 * wide * 0.81))
	# the roof
	var up := tall + 0.05
	var roof: Mesh = hull(long, wide, wide * 0.92, -0.42, 0.0, 20, 6)
	WorldProps.part(b, roof, paint(colour, stripe), Vector3(0, up, 0), Vector3(1, -1, 1), turn)
	for sg: float in [-1.0, 1.0]:
		var line := PackedVector3Array()
		for p2: Vector3 in rail(long, wide * 1.01, -0.42, sg):
			line.append(Vector3(p2.z, up - p2.y, p2.x))
		WorldProps.part(b, MeshKit.tube(line, even(line.size(), 0.075), 6), mat("plank"))
	var keel := PackedVector3Array()
	for k4 in 13:
		var t: float = -1.0 + k4 / 6.0
		keel.append(Vector3(t * long * 1.01, up + wide * 0.92 * (1.0 - 0.30 * pow(absf(t), 3.0)) + 0.42 * (t * t if t > 0.0 else t * t * 0.7) * -0.15 + 0.05, 0))
	WorldProps.part(b, MeshKit.tube(keel, even(13, Vector2(0.10, 0.07)), 6), mat("tar"))
	var rv := PackedVector3Array()
	for v: Vector3 in roof.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		rv.append(Vector3(v.z, up - v.y, v.x))
	var rc := CollisionShape3D.new()
	var rs := ConvexPolygonShape3D.new()
	rs.points = rv
	rc.shape = rs
	b.add_child(rc)
	# the door: planks under an arch, with a rope handle
	var zf: float = wide * 0.80 + 0.03
	WorldProps.part(b, _door_mesh(), paint(stripe.darkened(0.1)), Vector3(0, 0, zf - 0.02))
	var arch := PackedVector3Array()
	for k5 in 13:
		var a5: float = PI * k5 / 12.0
		arch.append(Vector3(-cos(a5) * 0.56, 1.52 + sin(a5) * 0.56, zf + 0.03))
	arch.insert(0, Vector3(-0.56, 0, zf + 0.03))
	arch.append(Vector3(0.56, 0, zf + 0.03))
	WorldProps.part(b, MeshKit.tube(arch, even(15, 0.07), 6, Vector3.BACK), mat("tar"))
	WorldProps.part(b, MeshKit.ring(0.09, 0.09, Vector2(0.018, 0.018), 12, 5), WorldProps.mat("rope"), Vector3(0.28, 0.95, zf + 0.08), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for sx: float in [-1.0, 1.0]:
		var x: float = sx * long * 0.50
		WorldProps.part(b, MeshKit.ring(0.27, 0.27, Vector2(0.06, 0.07), 18, 6), mat("tar"), Vector3(x, tall * 0.62, zf - 0.02), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
		WorldProps.part(b, MeshKit.column([[-0.03, 0.25, 0.25], [0.03, 0.24, 0.24]], 16), lamp, Vector3(x, tall * 0.62, zf - 0.02), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	if pipe:
		var px: float = long * 0.42
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(px, tall + 0.4, -0.2), Vector3(px, tall + wide * 0.92 + 0.55, -0.2), Vector3(px + 0.12, tall + wide * 0.92 + 0.75, -0.2), Vector3(px + 0.4, tall + wide * 0.92 + 0.8, -0.2)]), even(4, 0.11), 8), WorldProps.mat("iron"))
	return b


static func _door_mesh() -> Mesh:
	return WorldProps.mesh("shore_door", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 5:
			var x: float = -0.40 + i * 0.20
			var h: float = 1.52 + sqrt(maxf(0.0, 0.27 - x * x))
			st.append_from(MeshKit.round_box(Vector3(0.19, h, 0.09), 0.025, 0.012, 60 + i), 0, Transform3D(Basis.IDENTITY, Vector3(x, h * 0.5 + 0.02, 0)))
		for y: float in [0.45, 1.45]:
			st.append_from(MeshKit.round_box(Vector3(0.92, 0.12, 0.05), 0.02, 0.01, 70), 0, Transform3D(Basis.IDENTITY, Vector3(0, y, 0.06)))
		return st.commit())


## Nets hung to dry between two poles, sagging, with corks along the top.
static func nets(area: Node3D, a: Vector3, b: Vector3, tall: float = 2.0) -> void:
	var body := StaticBody3D.new()
	area.add_child(body)
	for p: Vector3 in [a, b]:
		WorldProps.part(body, MeshKit.column([[0.0, 0.07, 0.07], [tall + 0.15, 0.05, 0.05]], 7), mat("stilt"), p)
		WorldProps.cyl(body, 0.08, tall, p)
	var n := 14
	var m := 7
	var grid: Array = []
	for i in n + 1:
		var u: float = float(i) / n
		var col := PackedVector3Array()
		for j in m + 1:
			var v: float = float(j) / m
			var sag: float = sin(u * PI) * (0.30 + 0.35 * v)
			var gather: float = lerpf(u, 0.5 + (u - 0.5) * 0.82, v)
			col.append(a.lerp(b, gather) + Vector3(0, tall - sag - v * (tall - 0.55) * (0.86 + 0.14 * sin(u * 9.0)), 0) + (b - a).cross(Vector3.UP).normalized() * sin(u * 11.0 + v * 2.0) * 0.10 * v)
		grid.append(col)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i2 in n + 1:
		st.append_from(MeshKit.tube(grid[i2], even(m + 1, 0.011), 3), 0, Transform3D.IDENTITY)
	for j2 in m + 1:
		var row := PackedVector3Array()
		for i3 in n + 1:
			row.append(grid[i3][j2])
		st.append_from(MeshKit.tube(row, even(n + 1, 0.026 if j2 == 0 else 0.011), 3), 0, Transform3D.IDENTITY)
	WorldProps.part(body, st.commit(), mat("net"))
	for i4 in range(1, n, 2):
		WorldProps.part(body, WorldProps.ball(), mat("cork"), (grid[i4] as PackedVector3Array)[0], Vector3(0.07, 0.05, 0.05))


## A lamp on a crooked post; registers itself with the area's lamps.
static func lamp(area: Outdoor, at: Vector3, yaw: float) -> void:
	var b := StaticBody3D.new()
	b.position = at
	b.rotation.y = yaw
	area.add_child(b)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.04, 1.2, 0), Vector3(-0.02, 2.2, 0), Vector3(0.16, 2.5, 0), Vector3(0.45, 2.5, 0)]), [0.08, 0.07, 0.06, 0.05, 0.04], 7), mat("stilt"))
	var m: ShaderMaterial = Mats.toon(Color(1.0, 0.74, 0.34), {"emission": Color(0.7, 0.3, 0.05), "outline": 0.004})
	WorldProps.part(b, lantern_mesh(), m, Vector3(0.45, 2.12, 0))
	WorldProps.part(b, lantern_cage(), WorldProps.mat("iron"), Vector3(0.45, 2.12, 0))
	WorldProps.cyl(b, 0.09, 2.3)
	area.lamp_light(b, Vector3(0.45, 2.1, 0), m, 10.0)


static func lantern_mesh() -> Mesh:
	return WorldProps.mesh("shore_lantern", func() -> Mesh: return MeshKit.column([[-0.17, 0.08, 0.08], [-0.12, 0.13, 0.13], [0.02, 0.15, 0.15], [0.12, 0.12, 0.12], [0.16, 0.07, 0.07]], 12))


static func lantern_cage() -> Mesh:
	return WorldProps.mesh("shore_lantern_cage", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(MeshKit.column([[0.15, 0.13, 0.13], [0.20, 0.10, 0.10], [0.28, 0.03, 0.03], [0.38, 0.015, 0.015]], 10), 0, Transform3D.IDENTITY)
		st.append_from(MeshKit.column([[-0.22, 0.10, 0.10], [-0.17, 0.12, 0.12]], 10), 0, Transform3D.IDENTITY)
		for k in 5:
			var a: float = TAU * k / 5.0
			var o := Vector3(sin(a), 0, cos(a))
			st.append_from(MeshKit.tube(PackedVector3Array([o * 0.12 - Vector3(0, 0.18, 0), o * 0.17, o * 0.12 + Vector3(0, 0.17, 0)]), even(3, 0.012), 4), 0, Transform3D.IDENTITY)
		return st.commit())


## A chain hanging (or lying) along a line: real links, every other one turned.
static func chain(parent: Node3D, line: PackedVector3Array, size: float = 0.16) -> void:
	var link: Mesh = WorldProps.mesh("shore_link", func() -> Mesh: return MeshKit.ring(0.55, 1.0, Vector2(0.20, 0.20), 14, 6))
	var gap: float = size * 1.45
	var carry: float = 0.0
	var k := 0
	var xf: Array[Transform3D] = []
	for i in line.size() - 1:
		var a: Vector3 = line[i]
		var d: Vector3 = line[i + 1] - a
		var l: float = d.length()
		var f: Vector3 = d / maxf(l, 0.001)
		var s: float = carry
		while s < l:
			var b := Basis.looking_at(-f, Vector3.UP if absf(f.y) < 0.95 else Vector3.RIGHT)
			b = b * Basis(Vector3.BACK, PI * 0.5 * (k % 2) + 0.4)
			xf.append(Transform3D(b.scaled_local(Vector3.ONE * size), a + f * s))
			k += 1
			s += gap
		carry = s - l
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = link
	mm.instance_count = xf.size()
	for i2 in xf.size():
		mm.set_instance_transform(i2, xf[i2])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat("chain")
	parent.add_child(mmi)
