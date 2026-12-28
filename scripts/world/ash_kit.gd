class_name AshKit
extends RefCounted
## What the Ashlands are furnished with: houses with their roofs half gone, a kiln, a boat, a hand, doors, chairs, a dead wood and
## the Snag. Everything has the ash settled on it (shaders/ashlands_dust.gdshader).

const L := preload("res://scripts/world/ash_land.gd")

static var _mats: Dictionary = {}
static var falls: Dictionary = {}           # the materials of every column of rising ash: it is not lit, so the hour has to be told to it


static func dust(tint: Color, tint2: Color, kind: int = 0, opts: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ashlands_dust.gdshader")
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("tint2", tint2)
	m.set_shader_parameter("kind", kind)
	for k: String in opts:
		if k != "outline":
			m.set_shader_parameter(k, opts[k])
	var w: float = opts.get("outline", 0.016)
	if w > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://shaders/outline.gdshader")
		o.set_shader_parameter("width", w)
		o.set_shader_parameter("color", Color(0.10, 0.09, 0.10))
		m.next_pass = o
	return m


static func mat(id: String) -> ShaderMaterial:
	if _mats.has(id):
		return _mats[id]
	var m: ShaderMaterial
	match id:
		"stone":
			m = dust(Color(0.52, 0.50, 0.50), Color(0.36, 0.34, 0.35), 1)
		"brick":
			m = dust(Color(0.50, 0.38, 0.34), Color(0.34, 0.26, 0.25), 1, {"scale": 1.6})
		"smooth":
			m = dust(Color(0.54, 0.52, 0.51), Color(0.43, 0.41, 0.415), 0, {"outline": 0.016, "scale": 1.6})
		"plaster":
			m = dust(Color(0.62, 0.585, 0.55), Color(0.44, 0.38, 0.35), 5)
		"plaster_blue":
			m = dust(Color(0.50, 0.55, 0.58), Color(0.42, 0.37, 0.35), 5)
		"plaster_rose":
			m = dust(Color(0.62, 0.52, 0.49), Color(0.42, 0.36, 0.34), 5)
		"boards":
			m = dust(Color(0.42, 0.37, 0.34), Color(0.27, 0.235, 0.225), 2)
		"beam":
			m = dust(Color(0.31, 0.27, 0.255), Color(0.19, 0.17, 0.17), 2, {"scale": 1.8, "outline": 0.012})
		"tiles":
			m = dust(Color(0.39, 0.36, 0.39), Color(0.27, 0.25, 0.28), 3, {"dust": 0.8})
		"tiles_red":
			m = dust(Color(0.48, 0.34, 0.31), Color(0.32, 0.245, 0.24), 3, {"dust": 0.8})
		"char":
			m = dust(Color(0.235, 0.22, 0.23), Color(0.125, 0.12, 0.13), 4, {"dust": 0.62, "outline": 0.0})
		"char_small":
			m = dust(Color(0.27, 0.25, 0.26), Color(0.15, 0.14, 0.15), 4, {"dust": 0.7, "scale": 2.6, "outline": 0.012})
		"packed":
			m = dust(Color(0.64, 0.62, 0.62), Color(0.50, 0.485, 0.49), 0, {"outline": 0.0, "scale": 1.5})
		"bone":
			m = dust(Color(0.70, 0.67, 0.62), Color(0.52, 0.49, 0.46), 0, {"dust": 0.6})
		"iron":
			m = dust(Color(0.235, 0.225, 0.235), Color(0.16, 0.13, 0.125), 0, {"dust": 0.55, "shine": 0.5, "outline": 0.010})
		"brass":
			m = dust(Color(0.62, 0.49, 0.28), Color(0.38, 0.32, 0.22), 0, {"dust": 0.45, "shine": 0.8, "outline": 0.010})
		"pane":
			m = dust(Color(0.085, 0.10, 0.115), Color(0.05, 0.055, 0.065), 0, {"dust": 0.25, "shine": 1.0, "outline": 0.0})
		"dark":
			m = dust(Color(0.05, 0.045, 0.05), Color(0.03, 0.03, 0.035), 0, {"dust": 0.0, "outline": 0.0})
		"grey_one":
			m = dust(Color(0.40, 0.40, 0.43), Color(0.22, 0.22, 0.245), 0, {"dust": 0.45, "scale": 2.2, "outline": 0.0})
		"gh_brick":
			m = dust(Color(0.52, 0.36, 0.30), Color(0.34, 0.23, 0.205), 1, {"scale": 1.5, "dust": 0.30, "outline": 0.0})
		"gh_floor":
			m = dust(Color(0.44, 0.41, 0.40), Color(0.31, 0.285, 0.285), 6, {"scale": 1.3, "dust": 0.22, "outline": 0.0})
		"gh_boards":
			m = dust(Color(0.45, 0.34, 0.26), Color(0.30, 0.22, 0.17), 6, {"scale": 1.9, "dust": 0.20, "outline": 0.0})
		"gh_plaster":
			m = dust(Color(0.62, 0.53, 0.42), Color(0.42, 0.34, 0.28), 5, {"dust": 0.25, "outline": 0.0})
		"gh_plaster_blue":
			m = dust(Color(0.44, 0.53, 0.58), Color(0.38, 0.32, 0.30), 5, {"dust": 0.25, "outline": 0.0})
		"gh_plaster_rose":
			m = dust(Color(0.62, 0.45, 0.40), Color(0.40, 0.30, 0.28), 5, {"dust": 0.25, "outline": 0.0})
		"red":
			m = Mats.toon(Color(0.80, 0.19, 0.09), {"kind": "paint", "outline": 0.008, "grain": 0.3, "grain_scale": 8.0})
		"leaf":
			m = Mats.toon(Color(0.26, 0.46, 0.18), {"color2": Color(0.42, 0.60, 0.24), "gradient": 1.0, "outline": 0.006, "double_sided": true})
		"clay":
			m = Mats.toon(Color(0.74, 0.40, 0.25), {"kind": "pottery", "outline": 0.010, "grain": 0.35, "grain_scale": 6.0})
		"lamp":
			m = Mats.toon(Color(1.0, 0.72, 0.34), {"emission": Color(1.9, 0.95, 0.28), "outline": 0.0})
		_:
			m = Mats.toon(Color.MAGENTA)
	_mats[id] = m
	return m


static func glass(clear_: float = 0.42, tint: Color = Color(0.52, 0.70, 0.66)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ashlands_glass.gdshader")
	m.set_shader_parameter("clear_", clear_)
	m.set_shader_parameter("tint", tint)
	return m


static func stand(parent: Node3D, mesh: ArrayMesh, material: Material, pos: Vector3 = Vector3.ZERO, solid: bool = true) -> MeshInstance3D:
	return CanyonKit.stand(parent, mesh, material, pos, solid)


## A round post's collider from a to b, for things that lean. (Round-ended: the lighthouse's gallery was first built of leaning
## cylinders, one on another, and she stuck fast on it. A single leaning cylinder does not do that; why those did is not known.)
static func post(b: Node3D, a: Vector3, c: Vector3, r: float) -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = r
	cap.height = maxf(a.distance_to(c), r * 2.0)
	cs.shape = cap
	var dir: Vector3 = (c - a).normalized()
	if absf(dir.x) + absf(dir.z) > 0.001:
		cs.basis = Basis(Quaternion(Vector3.UP, dir))
	cs.position = (a + c) * 0.5
	b.add_child(cs)


static func hash1(k: float) -> float:
	return fposmod(sin(k * 12.9898 + 4.1) * 43758.5453, 1.0)


static func tube(a: Vector3, b: Vector3, r0: float, r1: float, segs: int = 8, bend: Vector3 = Vector3.ZERO) -> ArrayMesh:
	return MeshKit.tube(PackedVector3Array([a, a.lerp(b, 0.35) + bend * 0.8, a.lerp(b, 0.7) + bend, b]), [r0, lerpf(r0, r1, 0.35), lerpf(r0, r1, 0.7), r1], segs)


# ---------------------------------------------------------------- houses

## A pitched roof, ridge along x, sagging in the middle and kicked out at the eaves, with a hole or two torn in it. Returns the
## mesh and a collider without the holes in it (what is under them is not a place to fall into).
static func roof(w: float, d: float, rise: float, seed_: float, holes: bool = true) -> Array:
	var sh := KeepKit.Sheet.new()
	var solid := KeepKit.Sheet.new()
	var nx := 26
	var nz := 11
	var at := func(i: int, j: int, side: float, low: float) -> Vector3:
		var f: float = float(i) / nx * 2.0 - 1.0
		var g: float = float(j) / nz                            # 0 at the ridge
		var x: float = f * w * 0.5 * (1.0 + 0.025 * g)
		var y: float = rise * (1.0 - pow(g, 0.92)) - 0.16 * (1.0 - f * f) * (1.0 - g * 0.5) * rise * 0.35
		y += 0.05 * sin(i * 1.3 + seed_ * 3.0) * sin(j * 1.1 + seed_) + 0.10 * g * g
		return Vector3(x, y - low, side * g * d * 0.5)
	for side: float in [-1.0, 1.0]:
		var hx: float = 6.0 + hash1(seed_ + side) * 13.0
		var hz: float = 3.0 + hash1(seed_ * 2.0 + side) * 5.0
		var big: bool = hash1(seed_ * 5.0 + side) > 0.35
		for i in nx:
			for j in nz:
				var a: Vector3 = at.call(i, j + 1, side, 0.0)
				var b: Vector3 = at.call(i + 1, j + 1, side, 0.0)
				var c: Vector3 = at.call(i + 1, j, side, 0.0)
				var e: Vector3 = at.call(i, j, side, 0.0)
				var n := Vector3(0, d * 0.5, side * rise).normalized()
				solid.quad(a, b, c, e, n, n, Vector2.ZERO, Vector2.ONE)
				if holes and big and Vector2((i - hx) * 0.8, (j - hz) * 1.15 + 0.35 * (i - hx)).length() + CanyonKit.rnd(i * 1.7 + seed_ * 9.0, j * 1.7) * 2.2 < 2.5:
					continue
				sh.quad(a, b, c, e, n, n, Vector2(i, j + 1), Vector2(i + 1, j))
				sh.quad(at.call(i, j + 1, side, 0.13), at.call(i + 1, j + 1, side, 0.13), at.call(i + 1, j, side, 0.13), at.call(i, j, side, 0.13), -n, -n, Vector2.ZERO, Vector2.ONE)
				if j == nz - 1:
					sh.quad(at.call(i, nz, side, 0.13), at.call(i + 1, nz, side, 0.13), b, a, Vector3(0, 0, side), Vector3(0, 0, side), Vector2.ZERO, Vector2.ONE)
		for j2 in nz:
			for e2: int in [0, nx]:
				var nn := Vector3(-1.0 if e2 == 0 else 1.0, 0, 0)
				sh.quad(at.call(e2, j2 + 1, side, 0.13), at.call(e2, j2, side, 0.13), at.call(e2, j2, side, 0.0), at.call(e2, j2 + 1, side, 0.0), nn, nn, Vector2.ZERO, Vector2.ONE)
	return [sh.mesh(), solid.shape()]


## One of the houses of Lamp Row. Its door is on +z. Returns the body; the doorstep is at meta "door" (local).
static func house(area: Node3D, p: Vector3, yaw: float, w: float, d: float, tall: float, seed_: float, wall: String, tiles: String) -> StaticBody3D:
	var b := WorldProps.body(area, p - Vector3(0, 0.35, 0), yaw)
	b.rotation.z = 0.035 * sin(seed_ * 3.0)
	b.rotation.x = 0.025 * sin(seed_ * 5.0)
	WorldProps.box(b, Vector3(w + 0.3, 1.25, d + 0.3), Vector3(0, 0.62, 0), mat("stone"), Vector3.ZERO, false, 0.08)
	WorldProps.box(b, Vector3(w, tall - 1.0, d), Vector3(0, 1.0 + (tall - 1.0) * 0.5, 0), mat(wall), Vector3.ZERO, false, 0.06)
	WorldProps.collider(b, Vector3(w + 0.1, tall, d + 0.1), Vector3(0, tall * 0.5, 0))
	# timbers, none of them straight any more
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			WorldProps.box(b, Vector3(0.24, tall - 1.1, 0.24), Vector3(sx * w * 0.5, 1.1 + (tall - 1.1) * 0.5, sz * d * 0.5), mat("beam"), Vector3(0, 0, 0.02 * sin(seed_ + sx)), false)
	for sz2: float in [-1.0, 1.0]:
		for y: float in [2.75, tall - 0.12]:
			WorldProps.box(b, Vector3(w + 0.2, 0.2, 0.18), Vector3(0, y, sz2 * (d * 0.5 + 0.03)), mat("beam"), Vector3(0, 0, 0.012 * sin(seed_ * 7.0 + y)), false)
		for k in 2:
			WorldProps.box(b, Vector3(0.15, tall - 3.0, 0.13), Vector3((k - 0.5) * w * 0.42, 2.8 + (tall - 3.0) * 0.5, sz2 * (d * 0.5 + 0.04)), mat("beam"), Vector3(0, 0, (k - 0.5) * 0.7), false)
	var rise: float = d * 0.66
	var r: Array = roof(w + 1.0, d + 1.3, rise, seed_)
	WorldProps.part(b, r[0], mat(tiles), Vector3(0, tall + 0.06, 0))
	var rc: CollisionShape3D = r[1]
	rc.position = Vector3(0, tall + 0.06, 0)
	b.add_child(rc)
	# rafters and a dark loft, to be seen through the holes; and the gable ends
	WorldProps.box(b, Vector3(w - 0.3, 0.12, d - 0.2), Vector3(0, tall + 0.02, 0), mat("dark"), Vector3.ZERO, false, 0.0)
	for k2 in 6:
		var x: float = (k2 / 5.0 - 0.5) * (w - 0.3)
		for sz3: float in [-1.0, 1.0]:
			WorldProps.part(b, tube(Vector3(x, tall + rise - 0.42, 0), Vector3(x, tall + 0.02, sz3 * (d * 0.5 + 0.2)), 0.07, 0.07, 5), mat("beam"))
	for sx2: float in [-1.0, 1.0]:
		var g := KeepKit.Sheet.new()
		for k3 in 6:
			var z0: float = (k3 / 6.0 - 0.5) * d
			var z1: float = ((k3 + 1) / 6.0 - 0.5) * d
			var y0: float = (rise - 0.35) * (1.0 - absf(z0) / (d * 0.5 + 0.35))
			var y1: float = (rise - 0.35) * (1.0 - absf(z1) / (d * 0.5 + 0.35))
			g.quad(Vector3(0, -0.1, z0), Vector3(0, -0.1, z1), Vector3(0, y1, z1), Vector3(0, y0, z0), Vector3(sx2, 0, 0), Vector3(sx2, 0, 0), Vector2.ZERO, Vector2.ONE)
		WorldProps.part(b, g.mesh(), mat(wall), Vector3(sx2 * w * 0.5, tall, 0))
	# door
	var dx: float = (hash1(seed_ * 9.0) - 0.5) * w * 0.34
	WorldProps.box(b, Vector3(1.12, 2.05, 0.12), Vector3(dx, 1.42, d * 0.5 + 0.12), mat("boards"), Vector3.ZERO, false, 0.02)
	for sx3: float in [-1.0, 1.0]:
		WorldProps.box(b, Vector3(0.18, 2.25, 0.30), Vector3(dx + sx3 * 0.66, 1.47, d * 0.5 + 0.12), mat("beam"), Vector3.ZERO, false)
	WorldProps.box(b, Vector3(1.62, 0.22, 0.36), Vector3(dx, 2.62, d * 0.5 + 0.14), mat("beam"), Vector3(0, 0, 0.02), false)
	WorldProps.box(b, Vector3(1.5, 0.30, 0.75), Vector3(dx, 0.30, d * 0.5 + 0.45), mat("stone"), Vector3.ZERO, true, 0.05)
	WorldProps.part(b, WorldProps.ball(), mat("brass"), Vector3(dx + 0.38, 1.38, d * 0.5 + 0.21), Vector3.ONE * 0.055)
	WorldProps.box(b, Vector3(0.36, 0.09, 0.03), Vector3(dx, 1.30, d * 0.5 + 0.19), mat("brass"), Vector3.ZERO, false, 0.0)
	b.set_meta("door", Vector3(dx, 0.45, d * 0.5 + 0.9))
	# windows
	var spots: Array = [[-0.31, 1.95, 1.0], [0.31, 1.95, 1.0], [-0.24, tall - 0.95, 1.0], [0.24, tall - 0.95, 1.0], [0.0, tall - 0.95, -1.0], [-0.3, 1.95, -1.0]]
	for s: Array in spots:
		var wx: float = float(s[0]) * w
		if float(s[2]) > 0.0 and float(s[1]) < 2.2 and absf(wx - dx) < 1.25:
			continue
		var z2: float = float(s[2]) * (d * 0.5 + 0.04)
		var out: float = float(s[2])
		WorldProps.box(b, Vector3(0.86, 0.98, 0.10), Vector3(wx, s[1], z2), mat("pane"), Vector3.ZERO, false, 0.0)
		WorldProps.box(b, Vector3(0.06, 0.98, 0.06), Vector3(wx, s[1], z2 + out * 0.06), mat("beam"), Vector3.ZERO, false)
		WorldProps.box(b, Vector3(0.86, 0.06, 0.06), Vector3(wx, float(s[1]) + 0.08, z2 + out * 0.06), mat("beam"), Vector3.ZERO, false)
		for e: Array in [[Vector3(0, 0.55, 0), Vector3(1.08, 0.13, 0.2)], [Vector3(0, -0.55, 0), Vector3(1.14, 0.12, 0.28)], [Vector3(-0.48, 0, 0), Vector3(0.11, 1.1, 0.17)], [Vector3(0.48, 0, 0), Vector3(0.11, 1.1, 0.17)]]:
			WorldProps.box(b, e[1], Vector3(wx, s[1], z2 + out * 0.04) + (e[0] as Vector3), mat("beam"), Vector3.ZERO, false)
		if hash1(seed_ + wx) > 0.4:                             # one shutter left, by one hinge
			WorldProps.box(b, Vector3(0.44, 1.02, 0.05), Vector3(wx - 0.80, float(s[1]) - 0.05, z2 + out * 0.10), mat("boards"), Vector3(0, 0, 0.16 * out), false)
	# a chimney, with its pots
	var cx: float = w * 0.27 * (1.0 if hash1(seed_ * 4.0) > 0.5 else -1.0)
	WorldProps.box(b, Vector3(0.95, rise + 1.9, 0.75), Vector3(cx, tall + (rise + 1.9) * 0.5 - 0.5, -d * 0.12), mat("brick"), Vector3(0, 0, 0.03 * sin(seed_)), true, 0.05)
	WorldProps.box(b, Vector3(1.18, 0.18, 0.98), Vector3(cx, tall + rise + 1.36, -d * 0.12), mat("stone"), Vector3(0, 0, 0.03 * sin(seed_)), false, 0.03)
	for k4 in 2:
		WorldProps.part(b, WorldProps.mesh("al_pot", func() -> Mesh: return MeshKit.column([[0.0, 0.17, 0.17], [0.42, 0.13, 0.13], [0.46, 0.17, 0.17], [0.54, 0.16, 0.16]], 10)), mat("brick"), Vector3(cx - 0.22 + k4 * 0.44, tall + rise + 1.42, -d * 0.12), Vector3.ONE, Vector3(0.06 * k4, 0, 0.05))
	return b


## The glassmaker's kiln: a brick bottle taller than any house in the Row, with a door in the foot of it on +z.
static func kiln(area: Node3D, p: Vector3) -> StaticBody3D:
	var b := WorldProps.body(area, p - Vector3(0, 0.5, 0))
	var prof: Array = [[0.0, 5.1], [0.5, 5.1], [0.55, 4.85], [3.0, 4.7], [5.5, 4.2], [8.0, 3.35], [10.5, 2.45], [12.5, 1.95], [14.2, 1.75], [14.4, 2.05], [14.9, 2.05], [15.0, 1.75], [15.0, 1.35], [12.0, 1.3]]
	stand(b, CanyonKit.weathered(CanyonKit.lathe(prof, 32), 0.10, p, 1.6), mat("brick"))
	for y: float in [2.6, 6.2, 9.7]:
		var r: float = 4.76 if y < 3.0 else (4.05 if y < 7.0 else 2.72)
		WorldProps.part(b, MeshKit.ring(r, r, Vector2(0.10, 0.09), 32, 6), mat("iron"), Vector3(0, y, 0))
	# the doorway stands out from the curve of it, under a round arch
	for sx: float in [-1.0, 1.0]:
		WorldProps.box(b, Vector3(0.62, 2.6, 1.3), Vector3(sx * 1.22, 1.5, 4.75), mat("stone"))
	var pts := PackedVector3Array()
	var fat: Array = []
	for k in 13:
		var a: float = PI * k / 12.0
		pts.append(Vector3(-cos(a) * 1.22, 2.65 + sin(a) * 1.05, 4.85))
		fat.append(Vector2(0.62, 0.34))
	WorldProps.part(b, MeshKit.tube(pts, fat, 8, Vector3(0, 0, 1)), mat("stone"))
	WorldProps.box(b, Vector3(2.1, 3.5, 0.5), Vector3(0, 1.9, 4.45), mat("dark"), Vector3.ZERO, true, 0.0)
	for sx2: float in [-1.0, 1.0]:
		WorldProps.box(b, Vector3(0.90, 2.75, 0.12), Vector3(sx2 * 0.47, 1.85, 4.80), mat("boards"), Vector3.ZERO, false, 0.02)
		for y2: float in [1.0, 2.5]:
			WorldProps.box(b, Vector3(0.78, 0.10, 0.05), Vector3(sx2 * 0.50, y2, 4.89), mat("iron"), Vector3.ZERO, false, 0.0)
		WorldProps.part(b, MeshKit.ring(0.10, 0.10, Vector2(0.018, 0.018), 12, 5), mat("brass"), Vector3(sx2 * 0.14, 1.65, 4.92), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.box(b, Vector3(2.6, 0.3, 1.0), Vector3(0, 0.38, 5.4), mat("stone"), Vector3.ZERO, true, 0.05)
	# a bottle for a sign, on an arm
	WorldProps.part(b, tube(Vector3(1.6, 4.35, 4.3), Vector3(1.6, 4.5, 6.2), 0.05, 0.04, 6), mat("iron"))
	WorldProps.part(b, MeshKit.column([[-0.55, 0.20, 0.20], [-0.50, 0.24, 0.24], [0.0, 0.24, 0.24], [0.20, 0.09, 0.09], [0.42, 0.08, 0.08], [0.45, 0.11, 0.11]], 14), glass(0.6), Vector3(1.6, 3.85, 5.95)).set_meta("nobake", true)
	return b


static func lamp_post(area: Node3D, p: Vector3, lean: float = 0.0) -> StaticBody3D:
	var b := WorldProps.body(area, p - Vector3(0, 0.3, 0), p.x)
	b.rotation.z = lean
	WorldProps.part(b, WorldProps.mesh("al_post", func() -> Mesh: return MeshKit.column([[0.0, 0.20, 0.20], [0.35, 0.17, 0.17], [0.42, 0.10, 0.10], [1.1, 0.075, 0.075], [1.16, 0.11, 0.11], [1.22, 0.075, 0.075], [3.5, 0.05, 0.05], [3.58, 0.13, 0.13], [3.64, 0.05, 0.05]], 10)), mat("iron"))
	WorldProps.part(b, WorldProps.mesh("al_arm", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(-0.42, 3.22, 0), Vector3(0, 3.25, 0), Vector3(0.42, 3.22, 0)]), [0.035, 0.03, 0.035], 6)), mat("iron"))
	WorldProps.part(b, WorldProps.mesh("al_lantern", func() -> Mesh: return MeshKit.column([[3.64, 0.13, 0.13], [4.08, 0.21, 0.21]], 6)), mat("pane"))
	for k in 6:
		var a: float = TAU * k / 6.0
		WorldProps.part(b, tube(Vector3(cos(a) * 0.14, 3.63, sin(a) * 0.14), Vector3(cos(a) * 0.225, 4.10, sin(a) * 0.225), 0.018, 0.018, 4), mat("iron"))
	WorldProps.part(b, WorldProps.mesh("al_cap", func() -> Mesh: return MeshKit.column([[4.08, 0.29, 0.29], [4.14, 0.26, 0.26], [4.34, 0.08, 0.08], [4.42, 0.05, 0.05], [4.50, 0.07, 0.07], [4.56, 0.01, 0.01]], 6)), mat("iron"))
	post(b, Vector3.ZERO, Vector3(0, 4.5, 0), 0.16)
	return b


## A door, in its frame, and nothing else. Faces +z.
static func door(parent: Node3D, p: Vector3, yaw: float, w: float, h: float, tint: Color, arch: bool, ajar: float = 0.0) -> StaticBody3D:
	var b := WorldProps.body(parent, p - Vector3(0, 0.15, 0), yaw)
	for sx: float in [-1.0, 1.0]:
		WorldProps.box(b, Vector3(0.17, h + 0.15, 0.22), Vector3(sx * (w * 0.5 + 0.08), h * 0.5, 0), mat("beam"), Vector3.ZERO, false)
	WorldProps.box(b, Vector3(w + 0.55, 0.2, 0.28), Vector3(0, h + 0.13, 0), mat("beam"), Vector3.ZERO, false)
	WorldProps.box(b, Vector3(w + 0.5, 0.18, 0.55), Vector3(0, 0.08, 0), mat("stone"), Vector3.ZERO, false, 0.04)
	if arch:
		WorldProps.part(b, CanyonKit.weathered(MeshKit.tube(MeshKit.bezier(Vector3(-w * 0.5 - 0.12, h + 0.2, 0), Vector3(-w * 0.4, h + 0.9, 0), Vector3(w * 0.4, h + 0.9, 0), Vector3(w * 0.5 + 0.12, h + 0.2, 0), 8), [0.13, 0.13, 0.13, 0.13, 0.13, 0.13, 0.13, 0.13, 0.13], 7), 0.02), mat("beam"))
	var leaf := Node3D.new()
	leaf.position = Vector3(-w * 0.5, 0.14, 0)
	leaf.rotation.y = -ajar
	b.add_child(leaf)
	var paint: ShaderMaterial = dust(tint, tint.darkened(0.35), 2, {"scale": 1.3, "dust": 0.75, "outline": 0.010})
	WorldProps.box(leaf, Vector3(w - 0.03, h - 0.1, 0.08), Vector3(w * 0.5, h * 0.5 - 0.02, 0), paint, Vector3.ZERO, false, 0.01)
	for y: float in [0.28, 0.70]:
		for sx2: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				WorldProps.box(leaf, Vector3(w * 0.32, h * 0.32, 0.03), Vector3(w * 0.5 + sx2 * w * 0.21, h * y, sz * 0.045), paint, Vector3.ZERO, false, 0.0)
	WorldProps.part(leaf, WorldProps.ball(), mat("brass"), Vector3(w * 0.88, h * 0.47, 0.09), Vector3.ONE * 0.05)
	WorldProps.part(leaf, WorldProps.ball(), mat("brass"), Vector3(w * 0.88, h * 0.47, -0.09), Vector3.ONE * 0.05)
	WorldProps.collider(b, Vector3(w + 0.3, h + 0.2, 0.24), Vector3(0, h * 0.5, 0))
	return b


## A chair: 0 kitchen, 1 ladder-back, 2 armchair, 3 stool, 4 a high seat with a carved back. Faces +z. One mesh.
static func chair(kind: int) -> Mesh:
	return WorldProps.mesh("al_chair%d" % kind, func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var add := func(m: Mesh, at: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
			st.append_from(m, 0, Transform3D(Basis.from_euler(rot), at))
		var bar := func(a: Vector3, b: Vector3, r: float) -> void:
			st.append_from(MeshKit.tube(PackedVector3Array([a, (a + b) * 0.5, b]), [r, r * 1.15, r], 6), 0, Transform3D.IDENTITY)
		var w: float = [0.21, 0.20, 0.31, 0.17, 0.30][kind]
		var h: float = [0.45, 0.46, 0.38, 0.52, 0.50][kind]
		add.call(MeshKit.round_box(Vector3(w * 2.0 + 0.06, 0.055 if kind != 2 else 0.20, w * 2.0 + 0.04), 0.03, 0.012, kind), Vector3(0, h - (0.0 if kind != 2 else 0.06), 0))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				bar.call(Vector3(sx * (w + 0.03), -0.12, sz * (w + 0.03)), Vector3(sx * w * 0.9, h, sz * w * 0.88), 0.024 if kind != 4 else 0.040)
			bar.call(Vector3(sx * w, h * 0.42, -w), Vector3(sx * w, h * 0.42, w), 0.013)
		if kind == 3:
			st.index()
			return st.commit()
		var top: float = [0.95, 1.12, 1.02, 0.0, 1.75][kind]
		for sx2: float in [-1.0, 1.0]:
			bar.call(Vector3(sx2 * w * 0.92, h, -w * 0.9), Vector3(sx2 * w * 0.98, top, -w - 0.11), 0.024 if kind != 4 else 0.042)
		match kind:
			0:
				for k in 4:
					bar.call(Vector3((k - 1.5) * 0.095, h, -w * 0.9), Vector3((k - 1.5) * 0.105, top - 0.04, -w - 0.10), 0.012)
				bar.call(Vector3(-w - 0.02, top, -w - 0.11), Vector3(w + 0.02, top, -w - 0.11), 0.036)
			1:
				for k2 in 4:
					add.call(MeshKit.round_box(Vector3(w * 1.9, 0.075, 0.022), 0.01), Vector3(0, h + 0.13 + k2 * 0.165, -w * 0.92 - 0.02 - k2 * 0.026), Vector3(-0.15, 0, 0))
			2:
				add.call(MeshKit.round_box(Vector3(w * 1.95, 0.72, 0.17), 0.07, 0.03, 4), Vector3(0, h + 0.32, -w - 0.02), Vector3(-0.17, 0, 0))
				for sx3: float in [-1.0, 1.0]:
					add.call(MeshKit.round_box(Vector3(0.13, 0.30, w * 2.0), 0.06, 0.02, 6), Vector3(sx3 * (w + 0.03), h + 0.14, 0))
			4:
				add.call(MeshKit.round_box(Vector3(w * 1.8, 1.05, 0.06), 0.03, 0.01, 4), Vector3(0, h + 0.66, -w - 0.05), Vector3(-0.09, 0, 0))
				for k3 in 3:
					st.append_from(MeshKit.gem(6, 0.5, 1.2, 0.8, 0.1), 0, Transform3D(Basis.from_scale(Vector3.ONE * (0.11 if k3 == 1 else 0.075)), Vector3((k3 - 1) * 0.22, top + 0.04 + (0.05 if k3 == 1 else 0.0), -w - 0.12)))
				for sx4: float in [-1.0, 1.0]:
					bar.call(Vector3(sx4 * w, h + 0.27, -w), Vector3(sx4 * (w + 0.03), h + 0.27, w), 0.035)
					bar.call(Vector3(sx4 * w * 0.98, h, w * 0.9), Vector3(sx4 * (w + 0.03), h + 0.27, w * 0.92), 0.028)
		st.index()
		return st.commit())


# ---------------------------------------------------------------- the dead

## A burnt trunk with the stubs of its branches, one unit tall, foot at the origin.
static func dead_tree(v: int) -> Mesh:
	return WorldProps.mesh("al_dead%d" % v, func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var lean := Vector3(0.07 * sin(v * 2.0), 0, 0.06 * cos(v * 3.0))
		var pts := MeshKit.bezier(Vector3(0, -0.05, 0), Vector3(0, 0.3, 0) - lean * 0.6, Vector3(0, 0.65, 0) + lean, Vector3(0, 1.0, 0) + lean * 1.3, 9)
		var fat: Array = [0.062, 0.043, 0.038, 0.034, 0.031, 0.027, 0.023, 0.018, 0.012, 0.004]
		st.append_from(CanyonKit.weathered(MeshKit.tube(pts, fat, 9), 0.006, Vector3(v * 7.0, 0, 0), 9.0), 0, Transform3D.IDENTITY)
		for k in 5:                                          # roots, let go of by the ground
			var a: float = TAU * k / 5.0 + v
			var o := Vector3(cos(a), 0, sin(a))
			st.append_from(MeshKit.tube(PackedVector3Array([Vector3(0, 0.07, 0) + o * 0.02, o * 0.075 + Vector3(0, 0.022, 0), o * 0.16 - Vector3(0, 0.03, 0)]), [0.024, 0.017, 0.006], 6), 0, Transform3D.IDENTITY)
		for k2 in 6 + v % 3:
			var f: float = 0.36 + 0.085 * k2
			var i: int = clampi(int(f * 9.0), 0, 8)
			var at: Vector3 = pts[i].lerp(pts[i + 1], f * 9.0 - i)
			var a2: float = k2 * 2.4 + v * 1.3
			var o2 := Vector3(cos(a2), 0, sin(a2))
			var long_: float = (0.26 - 0.14 * f) * (0.55 + 0.9 * hash1(k2 * 3.0 + v))
			var tip: Vector3 = at + o2 * long_ + Vector3(0, long_ * 0.55, 0)
			st.append_from(MeshKit.tube(PackedVector3Array([at, at + o2 * long_ * 0.45 + Vector3(0, long_ * 0.10, 0), tip]), [0.015, 0.010, 0.002], 5), 0, Transform3D.IDENTITY)
			if k2 % 2 == 0:
				var mid: Vector3 = at + o2 * long_ * 0.5 + Vector3(0, long_ * 0.13, 0)
				st.append_from(MeshKit.tube(PackedVector3Array([mid, mid + o2.rotated(Vector3.UP, 0.8) * long_ * 0.3 + Vector3(0, long_ * 0.3, 0), mid + o2.rotated(Vector3.UP, 1.0) * long_ * 0.5 + Vector3(0, long_ * 0.35, 0)]), [0.008, 0.005, 0.001], 4), 0, Transform3D.IDENTITY)
		st.index()
		return st.commit())


## Lightning, in glass, where it went into the ground and the ground was afterwards blown away. One unit tall.
static func fulgurite(v: int) -> Mesh:
	return WorldProps.mesh("al_fulg%d" % v, func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var grow := func(self_: Callable, at: Vector3, way: Vector3, len_: float, r: float, deep_: int, seed_: float) -> void:
			var pts := PackedVector3Array([at])
			var fat: Array = [r]
			var p: Vector3 = at
			for k in 5:
				var kink := Vector3(hash1(seed_ + k * 3.0) - 0.5, 0.0, hash1(seed_ + k * 5.0 + 1.0) - 0.5) * 0.9
				p += (way + kink).normalized() * len_ / 5.0
				pts.append(p)
				fat.append(r * (1.0 - 0.196 * (k + 1)) * (0.85 + 0.3 * hash1(seed_ + k)))
				if deep_ > 0 and k > 0 and k < 4:
					self_.call(self_, p, (way * 0.5 + Vector3(hash1(seed_ + k * 7.0) - 0.5, 0.25, hash1(seed_ + k * 11.0) - 0.5) * 1.8).normalized(), len_ * (0.55 - k * 0.07), r * 0.55, deep_ - 1, seed_ + k * 17.0 + 3.0)
			st.append_from(MeshKit.tube(pts, fat, 6), 0, Transform3D.IDENTITY)
		grow.call(grow, Vector3(0, -0.06, 0), Vector3.UP, 1.0, 0.045, 2, v * 31.0 + 2.0)
		st.index()
		return st.commit())


## One rib, standing in the ground: from its foot at the origin, up and over toward -x.
static func rib(tall: float, reach: float) -> ArrayMesh:
	var pts := MeshKit.bezier(Vector3(0, -1.2, 0), Vector3(0.9, tall * 0.55, 0), Vector3(0.3, tall * 1.08, 0), Vector3(-reach, tall, 0), 12)
	var fat: Array = []
	for k in 13:
		var f: float = k / 12.0
		fat.append(Vector2(0.20, 0.33) * (1.0 - 0.72 * f * f) * (1.0 + 0.10 * sin(k * 2.1)))
	return CanyonKit.weathered(MeshKit.tube(pts, fat, 9, Vector3(0, 0, 1)), 0.05, Vector3(tall, 0, 0), 2.0)


# ---------------------------------------------------------------- a boat

## A small wooden ship, bow toward -z, keel at y = 0, `len_` long. Planked, decked, and with a hole in her.
static func boat(b: StaticBody3D, len_: float, beam: float, deep_: float) -> void:
	var n := 18
	var m := 8
	var at := func(i: int, j: int, inner: float) -> Vector3:
		var t: float = float(i) / n * 2.0 - 1.0                # -1 at the bow
		var f: float = float(j) / m * 2.0 - 1.0                # -1 the port rail, 0 the keel
		var full: float = pow(maxf(0.0, 1.0 - pow(absf(t), 2.2 if t < 0.0 else 3.6)), 0.62)
		if t > 0.0:
			full = maxf(full, 0.52 * smoothstep(1.0, 0.98, t) + 0.50)
		var half: float = beam * 0.5 * full - inner
		var low: float = deep_ * (0.0 + 0.62 * pow(absf(t), 3.2)) + inner
		var top: float = deep_ * (1.0 + 0.28 * t * t)
		var u: float = pow(absf(f), 0.62)
		return Vector3(signf(f) * maxf(half, 0.02) * u, lerpf(low, top, pow(absf(f), 2.1)), t * len_ * 0.5)
	var sh := KeepKit.Sheet.new()
	for skin in 2:
		var inn: float = 0.0 if skin == 0 else 0.10
		for i in n:
			for j in m:
				if (i == 11 or i == 12) and (j == 5 or (j == 6 and i == 12)):
					continue
				var a: Vector3 = at.call(i, j, inn)
				var c: Vector3 = at.call(i + 1, j + 1, inn)
				var mid := Vector3(0, deep_ * 0.95, (a.z + c.z) * 0.5)
				var nn: Vector3 = ((a + c) * 0.5 - mid).normalized() * (1.0 if skin == 0 else -1.0)
				sh.quad(a, at.call(i + 1, j, inn), c, at.call(i, j + 1, inn), nn, nn, Vector2(i, j), Vector2(i + 1, j + 1))
	for j2 in m:                                            # the stern is cut off square
		var c0 := Vector3(0, deep_ * 1.26, len_ * 0.5)
		sh.quad(at.call(n, j2, 0.0), at.call(n, j2 + 1, 0.0), c0, c0, Vector3(0, 0, 1), Vector3(0, 0, 1), Vector2.ZERO, Vector2.ONE)
	KeepKit.stand(b, sh, mat("boards"))
	# rails, a rubbing strake, and the keel
	for side: int in [0, m]:
		var rail := PackedVector3Array()
		var strake := PackedVector3Array()
		var fat: Array = []
		for i2 in n + 1:
			rail.append(at.call(i2, side, -0.02))
			strake.append((at.call(i2, side, -0.03) as Vector3).lerp(at.call(i2, 1 if side == 0 else m - 1, -0.03), 0.55))
			fat.append(0.085)
		WorldProps.part(b, MeshKit.tube(rail, fat, 7), mat("beam"))
		WorldProps.part(b, MeshKit.tube(strake, fat, 6), mat("beam"))
	var keel := PackedVector3Array()
	var kf: Array = []
	for i3 in n + 1:
		keel.append((at.call(i3, m / 2, 0.0) as Vector3) - Vector3(0, 0.06, 0))
		kf.append(Vector2(0.10, 0.17))
	WorldProps.part(b, MeshKit.tube(keel, kf, 6), mat("beam"))
	# the deck
	var dk := KeepKit.Sheet.new()
	for i4 in n:
		var y: float = deep_ * 0.80
		var h0: float = _deck_half(at, i4, m, y)
		var h1: float = _deck_half(at, i4 + 1, m, y)
		var z0: float = (float(i4) / n * 2.0 - 1.0) * len_ * 0.5
		var z1: float = (float(i4 + 1) / n * 2.0 - 1.0) * len_ * 0.5
		dk.quad(Vector3(-h0, y, z0), Vector3(h0, y, z0), Vector3(h1, y, z1), Vector3(-h1, y, z1), Vector3.UP, Vector3.UP, Vector2.ZERO, Vector2.ONE)
	KeepKit.stand(b, dk, mat("boards"))


static func _deck_half(at: Callable, i: int, m: int, y: float) -> float:
	var was: Vector3 = at.call(i, m / 2, 0.06)
	for j in range(m / 2 + 1, m + 1):
		var p: Vector3 = at.call(i, j, 0.06)
		if p.y >= y:
			return lerpf(was.x, p.x, clampf((y - was.y) / maxf(0.01, p.y - was.y), 0.0, 1.0))
		was = p
	return was.x


# ---------------------------------------------------------------- shapes that have to be one piece

## A stone hand as big as a cart, palm up, fingers a little curled, wrist toward +z going down into the ground.
static func hand() -> ArrayMesh:
	return SdfMesher.cached("al_hand", "6", func() -> ArrayMesh:
		var fingers: Array = [
			[Vector3(-1.45, 1.05, -1.3), Vector3(-1.75, 1.55, -2.6), Vector3(-1.75, 2.45, -3.35), Vector3(-1.55, 3.15, -3.35), 0.44],
			[Vector3(-0.50, 1.10, -1.6), Vector3(-0.60, 1.45, -3.1), Vector3(-0.60, 2.35, -4.05), Vector3(-0.52, 3.20, -4.10), 0.48],
			[Vector3(0.50, 1.10, -1.6), Vector3(0.55, 1.40, -3.0), Vector3(0.55, 2.10, -4.05), Vector3(0.50, 2.95, -4.30), 0.46],
			[Vector3(1.40, 1.05, -1.2), Vector3(1.65, 1.35, -2.3), Vector3(1.75, 1.95, -3.05), Vector3(1.65, 2.60, -3.25), 0.38]]
		var field := func(p: Vector3) -> float:
			var d: float = SdfMesher.ellipsoid(p, Vector3(0, 0.55, -0.1), Vector3(2.15, 0.95, 2.15))
			d = SdfMesher.smin(d, SdfMesher.cone(p, Vector3(0, 0.45, 1.2), Vector3(0, -0.9, 5.0), 1.25, 1.05), 0.9)
			d = SdfMesher.smin(d, SdfMesher.ellipsoid(p, Vector3(1.55, 0.95, 0.55), Vector3(0.75, 0.60, 1.05)), 0.7)
			var th: float = SdfMesher.cone(p, Vector3(1.6, 0.95, 0.2), Vector3(2.75, 1.35, -0.7), 0.56, 0.48)
			d = SdfMesher.smin(d, SdfMesher.smin(th, SdfMesher.cone(p, Vector3(2.75, 1.35, -0.7), Vector3(3.05, 2.05, -1.65), 0.46, 0.36), 0.2), 0.45)
			for f: Array in fingers:
				var r: float = f[4]
				var g: float = SdfMesher.cone(p, f[0], f[1], r * 1.12, r)
				g = SdfMesher.smin(g, SdfMesher.cone(p, f[1], f[2], r * 1.02, r * 0.9), 0.14)
				g = SdfMesher.smin(g, SdfMesher.cone(p, f[2], f[3], r * 0.92, r * 0.74), 0.14)
				d = SdfMesher.smin(d, g, 0.42)
			# the hollow of it
			d = -SdfMesher.smin(-d, SdfMesher.ellipsoid(p, Vector3(-0.05, 2.0, -0.25), Vector3(1.55, 1.06, 1.55)), 0.35)
			return d
		return SdfMesher.mesh(field, AABB(Vector3(-2.7, -2.3, -5.1), Vector3(6.4, 6.0, 11.6)), 0.26))


## A bank of packed ash with the shape of somebody sitting pressed into it, and beside that a second, much smaller. Faces +z.
static func seats() -> ArrayMesh:
	return SdfMesher.cached("al_seats", "8", func() -> ArrayMesh:
		var sitter := func(p: Vector3, o: Vector3, s: float, crown: bool) -> float:
			var q: Vector3 = (p - o) / s
			var f := Vector3(q.x, q.y, minf(q.z, -0.02))       # (all of him but the legs is open to the front)
			var d: float = SdfMesher.cone(f, Vector3(0, 0.62, -0.10), Vector3(0, 1.32, -0.16), 0.30, 0.36)
			d = SdfMesher.smin(d, SdfMesher.ellipsoid(f, Vector3(0, 1.98, -0.10), Vector3(0.20, 0.27, 0.24)), 0.16)
			for sx: float in [-1.0, 1.0]:
				d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(sx * 0.17, 0.62, -0.1), Vector3(sx * 0.24, 0.66, 0.72), 0.22, 0.19), 0.10)
				d = SdfMesher.smin(d, SdfMesher.cone(Vector3(q.x, q.y, minf(q.z, 0.72)), Vector3(sx * 0.24, 0.62, 0.72), Vector3(sx * 0.26, 0.0, 0.74), 0.19, 0.17), 0.06)
				d = SdfMesher.smin(d, SdfMesher.cone(f, Vector3(sx * 0.42, 1.38, -0.12), Vector3(sx * 0.60, 0.98, -0.02), 0.14, 0.12), 0.10)
				d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(sx * 0.60, 1.02, -0.05), Vector3(sx * 0.58, 1.00, 0.62), 0.13, 0.12), 0.06)
			if crown:
				for k in 5:
					var a: float = (k - 2) * 0.36
					d = minf(d, SdfMesher.cone(f, Vector3(sin(a) * 0.17, 2.15, -0.10), Vector3(sin(a) * 0.36, 2.56 + 0.12 * (k % 2), -0.12), 0.125, 0.065))
			return d * s
		var field := func(p: Vector3) -> float:
			var d: float = SdfMesher.ellipsoid(p, Vector3(-0.75, 0.6, -0.9), Vector3(2.35, 3.75, 1.75))
			d = SdfMesher.smin(d, SdfMesher.ellipsoid(p, Vector3(1.75, 0.2, -0.7), Vector3(1.55, 2.25, 1.40)), 0.8)
			d = SdfMesher.smin(d, SdfMesher.ellipsoid(p, Vector3(0.2, -0.35, 0.0), Vector3(3.6, 0.75, 1.7)), 0.5)
			d += 0.05 * sin(p.x * 3.1 + p.y * 1.3) * sin(p.y * 4.3) * sin(p.z * 2.7 + 1.0)
			var big: float = sitter.call(p, Vector3(-0.75, 0.12, 0.05), 1.28, true)
			var small: float = sitter.call(p, Vector3(1.72, 0.10, 0.18), 0.80, false)
			return maxf(d, -minf(big, small))
		return SdfMesher.mesh(field, AABB(Vector3(-3.6, -0.6, -2.0), Vector3(7.2, 5.1, 3.5)), 0.17))


## A sheet of separate quads as one skin: corners that touch share a normal.
static func smooth(sh: KeepKit.Sheet) -> ArrayMesh:
	var at: Dictionary = {}
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in sh.idx:
		var key := Vector3i((sh.v[i] * 500.0).round())
		if not at.has(key):
			at[key] = v.size()
			v.append(sh.v[i])
		idx.append(at[key])
	var uv := PackedVector2Array()
	uv.resize(v.size())
	return MeshKit.build(v, uv, idx)


# ---------------------------------------------------------------- the Snag

## A tree as big as the Roost, and as dead as anything can be. Foot at the origin; the split between its roots faces `door`
## (an angle, x toward z). Inside it is hollow.
static func snag(area: Node3D, foot: Vector3, door: float) -> StaticBody3D:
	var b := WorldProps.body(area, foot)
	b.set_meta("nobake", true)
	var angles: Array[float] = []
	for k in 17:                                            # close together round the opening
		angles.append(door + lerpf(-0.42, 0.42, k / 16.0))
	for k2 in range(1, 44):
		angles.append(door + 0.42 + (TAU - 0.84) * k2 / 44.0)
	var ys: Array[float] = [-2.5, -0.6]
	for k3 in 15:
		ys.append(k3 * 0.36)
	for y: float in [5.8, 6.8, 8.2, 10.0, 12.4, 15.2, 18.6, 22.5, 27.0, 32.0, 37.5, 43.0, 48.0, 51.5, 53.0]:
		ys.append(y)
	var spine := func(y: float) -> Vector3:
		return Vector3(2.6 * sin(y * 0.055) - 1.2 * sin(y * 0.11), 0, -1.8 * sin(y * 0.048))
	var outer := func(a: float, y: float) -> Vector3:
		var r: float = 3.0 + 3.2 * exp(-y / 24.0) + 3.0 * exp(-maxf(y, -1.0) / 3.4)
		var roots: float = pow(absf(cos((a - door) * 3.5 + PI * 0.5)), 2.6)
		r += roots * 3.4 * exp(-maxf(y, -1.0) / 2.6) + roots * 0.55 * exp(-y / 14.0)
		r += CanyonKit.rnd(cos(a) * 9.0, y * 0.35, sin(a) * 9.0) * (0.9 + 0.5 * exp(-y / 8.0))
		r += 0.30 * sin(a * 19.0 + y * 0.12 + 2.0 * sin(y * 0.2))
		if y > 47.0:                                        # it was snapped off, a long time ago, and not cleanly
			r *= 1.0 - 0.45 * smoothstep(47.0, 53.0, y)
		var s: Vector3 = spine.call(maxf(y, 0.0))
		var up: float = y + (2.8 * absf(sin(a * 2.5 + 1.0)) - 1.0 + 1.6 * hash1(floorf(a * 5.0)) if y > 52.0 else 0.0)
		return s + Vector3(cos(a) * r, up, sin(a) * r)
	var inner := func(a: float, y: float) -> Vector3:
		var r: float = 4.55 + 0.35 * sin(a * 7.0 + y) + CanyonKit.rnd(cos(a) * 6.0, y, sin(a) * 6.0 + 40.0) * 0.8
		if y > 4.0:
			r *= sqrt(maxf(0.0, 1.0 - pow((y - 4.0) / 6.0, 2.0)))
		return Vector3(cos(a) * r, y, sin(a) * r)
	var gap := func(a: float, y: float) -> bool:
		var off: float = absf(angle_difference(a, door)) * 9.0
		return y > -0.7 and y < 4.3 * sqrt(maxf(0.0, 1.0 - pow(off / 2.15, 2.0)))
	var sh := KeepKit.Sheet.new()
	var na: int = angles.size()
	for j in ys.size() - 1:
		for i in na:
			var a0: float = angles[i]
			var a1: float = angles[(i + 1) % na]
			var am: float = a0 + angle_difference(a0, a1) * 0.5
			var n0 := Vector3(cos(a0), 0.08, sin(a0)).normalized()
			var n1 := Vector3(cos(a1), 0.08, sin(a1)).normalized()
			var ym: float = (ys[j] + ys[j + 1]) * 0.5
			if not gap.call(am, ym):
				sh.quad(outer.call(a0, ys[j]), outer.call(a1, ys[j]), outer.call(a1, ys[j + 1]), outer.call(a0, ys[j + 1]), n0, n1, Vector2.ZERO, Vector2.ONE)
				if ys[j] > -0.7 and ys[j + 1] <= 10.0:
					sh.quad(inner.call(a0, ys[j]), inner.call(a1, ys[j]), inner.call(a1, ys[j + 1]), inner.call(a0, ys[j + 1]), -n0, -n1, Vector2.ZERO, Vector2.ONE)
	# the way in is a burrow through the thickness of it, wider at both ends
	var way := Vector3(cos(door), 0, sin(door))
	var across := Vector3(-way.z, 0, way.x)
	var was: Array = []
	for st in 11:
		var f0: float = st / 10.0
		var out: float = lerpf(10.6, 3.7, f0)
		var wide: float = 1.42 + 0.75 * pow(absf(f0 * 2.0 - 1.0), 3.0)
		var high: float = 3.55 + 0.95 * pow(absf(f0 * 2.0 - 1.0), 3.0)
		var row: Array = []
		for q in 19:
			var u: float = -cos(PI * q / 18.0)
			var v: float = pow(sin(PI * q / 18.0), 0.75)
			var n2: Vector3 = (across * -u + Vector3(0, -v, 0)).normalized()
			var p2: Vector3 = way * out + across * (u * wide + 0.25 * sin(f0 * 5.0)) + Vector3(0, v * high - 0.5 * (1.0 - v), 0)
			p2 += n2 * (0.24 * CanyonKit.rnd(p2.x * 6.0, p2.y * 2.5, p2.z * 6.0) + 0.10 * sin(q * 2.6 + f0 * 2.0)) * v
			row.append([p2, n2])
		if st > 0:
			for q2 in 18:
				sh.quad(was[q2][0], row[q2][0], row[q2 + 1][0], was[q2 + 1][0], was[q2][1], row[q2][1], Vector2.ZERO, Vector2.ONE)
		was = row
	# its broken top is hollow too
	for i2 in na:
		var p0: Vector3 = outer.call(angles[i2], 53.0)
		var p1: Vector3 = outer.call(angles[(i2 + 1) % na], 53.0)
		var mid: Vector3 = (spine.call(44.0) as Vector3) + Vector3(0, 44.0, 0)
		sh.quad(p0, p1, mid, mid, Vector3.UP, Vector3.UP, Vector2.ZERO, Vector2.ONE)
	WorldProps.part(b, smooth(sh), mat("char"))
	b.add_child(sh.shape())
	# lips of bark, drawn back from the split
	for side: float in [-1.0, 1.0]:
		var lip := PackedVector3Array()
		var fat: Array = []
		for k4 in 9:
			var f: float = k4 / 8.0
			var y2: float = lerpf(-0.6, 4.5, f)
			var a3: float = door + side * (1.95 * sqrt(maxf(0.0, 1.0 - pow(clampf(y2 / 4.4, 0.0, 1.0), 2.4))) + 0.05) / 9.0
			lip.append((outer.call(a3, y2) as Vector3) + Vector3(cos(door), 0, sin(door)) * 0.1)
			fat.append(lerpf(0.85, 0.42, f) * (1.0 + 0.15 * sin(k4 * 2.0 + side)))
		WorldProps.part(b, CanyonKit.weathered(MeshKit.tube(lip, fat, 10), 0.10, foot, 1.5), mat("char"))
	# limbs: nine great ones, all ending in nothing
	var limb := func(self_: Callable, at: Vector3, way: Vector3, len_: float, r: float, deep_: int, seed_: float) -> void:
		var steps: int = 7 if deep_ > 0 else 5
		var pts := PackedVector3Array([at])
		var fat2: Array = [r]
		var p: Vector3 = at
		var w: Vector3 = way
		for k5 in steps:
			w = (w + Vector3(hash1(seed_ + k5 * 2.0) - 0.5, 0.16 + 0.35 * (hash1(seed_ + k5 * 3.0) - 0.5), hash1(seed_ + k5 * 5.0) - 0.5) * 0.75).normalized()
			p += w * len_ / steps
			pts.append(p)
			fat2.append(maxf(0.05, r * (1.0 - 0.93 * float(k5 + 1) / steps)))
			if deep_ > 0 and k5 >= 1:
				var off: Vector3 = w.cross(Vector3(hash1(seed_ + k5) - 0.5, 0.6, hash1(seed_ + k5 * 7.0) - 0.5)).normalized() * (1.0 if k5 % 2 == 0 else -1.0)
				self_.call(self_, p, (w * 0.75 + off * 0.8 + Vector3(0, 0.25, 0)).normalized(), len_ * (0.50 - 0.045 * k5), r * (0.50 - 0.05 * k5), deep_ - 1, seed_ + k5 * 13.0 + 5.0)
		WorldProps.part(b, CanyonKit.weathered(MeshKit.tube(pts, fat2, 11 if deep_ == 2 else (8 if deep_ == 1 else 5)), minf(0.22, r * 0.14), foot, 1.0), mat("char"))
	for e2: Array in [[17.0, 0.5, 20.0, 1.7], [21.0, 2.7, 24.0, 1.9], [25.0, 4.3, 19.0, 1.6], [29.0, 1.5, 23.0, 1.7], [33.0, 5.6, 21.0, 1.5], [37.0, 3.4, 18.0, 1.3], [41.0, 0.2, 17.0, 1.25], [45.0, 2.2, 15.0, 1.1], [48.5, 4.6, 13.0, 1.0]]:
		var a4: float = e2[1]
		var y4: float = e2[0]
		var at4: Vector3 = (spine.call(y4) as Vector3) + Vector3(cos(a4) * 2.6, y4, sin(a4) * 2.6)
		limb.call(limb, at4, Vector3(cos(a4), 0.38, sin(a4)).normalized(), float(e2[2]), float(e2[3]), 2, y4 * 3.0)
	WorldProps.bake(b)
	return b


# ---------------------------------------------------------------- odds and ends

## Ash going up: a slow column of it, with threads in it. `rate` below nothing means up.
static func column(parent: Node3D, foot: Vector3, r0: float, r1: float, tall: float, rate: float, thick: float, tint: Color = Color(0.86, 0.84, 0.82)) -> Node3D:
	var hold := Node3D.new()
	hold.position = foot
	parent.add_child(hold)
	for k in 2:
		var key: String = "%s %s %s %d" % [rate, thick, tint, k]
		if not falls.has(key):
			falls[key] = ShaderMaterial.new()
		var m: ShaderMaterial = falls[key]
		m.shader = load("res://shaders/ashlands_fall.gdshader")
		m.set_shader_parameter("rate", rate * (1.0 + 0.3 * k))
		m.set_shader_parameter("thick", thick * (1.0 - 0.3 * k))
		m.set_shader_parameter("tint", tint)
		var pts := PackedVector3Array()
		var fat: Array = []
		for i in 7:
			var f: float = i / 6.0
			pts.append(Vector3(sin(f * 4.0 + k) * r1 * 0.12, tall * f, cos(f * 3.0) * r1 * 0.12))
			fat.append(lerpf(r0, r1, f) * (1.0 - 0.42 * k))
		var mi := WorldProps.part(hold, MeshKit.tube(pts, fat, 18, Vector3.RIGHT, false, false), m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("nobake", true)
	return hold


## Somebody very tall, seen from a long way off.
static func grey_one() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(CanyonKit.weathered(MeshKit.column([[-0.3, 0.62, 0.50], [0.2, 0.55, 0.45], [1.1, 0.40, 0.33], [1.9, 0.34, 0.26], [2.25, 0.36, 0.22], [2.42, 0.20, 0.15], [2.50, 0.09, 0.09]], 18), 0.04, Vector3.ZERO, 3.0), 0, Transform3D.IDENTITY)
	st.append_from(MeshKit.column([[2.46, 0.07, 0.07], [2.56, 0.12, 0.13], [2.72, 0.145, 0.16], [2.86, 0.11, 0.12], [2.92, 0.03, 0.03]], 12), 0, Transform3D.IDENTITY)
	for sx: float in [-1.0, 1.0]:
		st.append_from(MeshKit.tube(PackedVector3Array([Vector3(sx * 0.33, 2.24, 0), Vector3(sx * 0.42, 1.7, 0.04), Vector3(sx * 0.38, 1.05, 0.12), Vector3(sx * 0.36, 0.78, 0.15)]), [0.12, 0.09, 0.065, 0.03], 7), 0, Transform3D.IDENTITY)
	for k in 6:
		var a: float = TAU * k / 6.0 + 0.3
		var o := Vector3(cos(a), 0, sin(a))
		st.append_from(MeshKit.tube(PackedVector3Array([o * 0.11 + Vector3(0, 2.82, 0), o * 0.16 + Vector3(0, 3.0, 0), o * 0.19 + Vector3(0, 3.12 + 0.12 * (k % 2), 0)]), [0.032, 0.022, 0.004], 5), 0, Transform3D.IDENTITY)
	st.index()
	return st.commit()


## A name or a number, painted on something.
static func words(parent: Node3D, text: String, pos: Vector3, yaw: float, size: float, col: Color = Color(0.86, 0.83, 0.76)) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = size / 64.0
	l.position = pos
	l.rotation.y = yaw
	l.modulate = col
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.visibility_range_end = 60.0
	parent.add_child(l)


## Boulders, cinders and broken things small enough to be strewn. One unit across.
static func litter(kind: int) -> Mesh:
	return WorldProps.mesh("al_litter%d" % kind, func() -> Mesh:
		if kind < 3:
			return _boulder(kind)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match kind:
			3:                                          # half a cartwheel
				st.append_from(MeshKit.ring(0.62, 0.62, Vector2(0.05, 0.06), 20, 6), 0, Transform3D.IDENTITY)
				for k in 6:
					var a: float = TAU * k / 6.0
					st.append_from(MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * 0.6]), [0.035, 0.028], 5), 0, Transform3D.IDENTITY)
				st.append_from(MeshKit.column([[-0.10, 0.10, 0.10], [0.10, 0.10, 0.10]], 10), 0, Transform3D.IDENTITY)
			4:                                          # fence, what is left of it
				for k2 in 3:
					st.append_from(MeshKit.tube(PackedVector3Array([Vector3(k2 * 0.8 - 0.8, -0.3, 0), Vector3(k2 * 0.8 - 0.8 + 0.06 * sin(k2 * 3.0), 0.75 - 0.15 * k2, 0.05)]), [0.05, 0.035], 6), 0, Transform3D.IDENTITY)
				st.append_from(MeshKit.tube(PackedVector3Array([Vector3(-0.95, 0.42, 0.05), Vector3(0.85, 0.24, 0.05)]), [0.035, 0.03], 5), 0, Transform3D.IDENTITY)
			5:                                          # a jar
				st.append_from(CanyonKit.lathe([[-0.02, 0.0], [0.0, 0.20], [0.25, 0.36], [0.50, 0.33], [0.68, 0.17], [0.76, 0.21], [0.76, 0.16], [0.60, 0.12]], 14), 0, Transform3D.IDENTITY)
		st.index()
		return st.commit())


## A boulder: beds of it standing out and drawn back, corners knocked off, wider than it is high.
static func _boulder(v: int) -> ArrayMesh:
	var src := SphereMesh.new()
	src.radius = 1.0
	src.height = 2.0
	src.radial_segments = 30
	src.rings = 17
	var arr: Array = src.get_mesh_arrays()
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in pts.size():
		var d: Vector3 = pts[i].normalized()
		var r: float = 1.0
		for f: Array in [[Vector3(0.9, 0.35, 0.2), 0.80], [Vector3(-0.7, 0.5, 0.5), 0.86], [Vector3(0.1, 0.9, -0.35), 0.62], [Vector3(-0.4, 0.2, -0.9), 0.78], [Vector3(0.3, -0.2, 0.95), 0.74], [Vector3(0.6, 0.6, -0.6), 0.84], [Vector3(-0.95, -0.1, -0.1), 0.92]]:
			var n: Vector3 = (f[0] as Vector3).rotated(Vector3.UP, v * 2.1).normalized()
			r = minf(r, float(f[1]) / maxf(0.05, d.dot(n)))          # planes it has split along
		var p: Vector3 = d * r
		var bed: float = hash1(floorf((p.y + 0.25 * p.x) * 4.5) + v * 7.0) - 0.5
		p += Vector3(d.x, 0, d.z) * bed * 0.13 * (1.0 - absf(d.y))
		p += d * (CanyonKit.rnd(p.x * 9.0 + v * 20.0, p.y * 9.0, p.z * 9.0) * 0.16 + CanyonKit.rnd(p.x * 24.0, p.y * 24.0, p.z * 24.0 + v * 9.0) * 0.05)
		pts[i] = p * Vector3(1.05, 0.80, 0.88)
	return MeshKit.build(pts, arr[Mesh.ARRAY_TEX_UV], arr[Mesh.ARRAY_INDEX])
