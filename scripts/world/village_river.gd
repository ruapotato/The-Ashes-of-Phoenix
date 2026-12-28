class_name VillageRiver
extends Node3D
## Hearthvale's river (VillageLand.RIVER): down out of the western mountains, over a fall into a plunge pool, round the west and
## south of the valley under the feet of the hills, into Old Tolle's pond, out again past Granny Iseult's bench and over the
## lip of the gorge. Mostly to her knees; over her head under the fall and in two of the bends.

const BRIDGE := Vector2(1.2, 36.6)
const FORD_A := Vector2(-39.2, 12.2)           # the stepping stones, from the near bank to the far one
const FORD_B := Vector2(-46.4, 13.6)
const LANE: Array = [Vector2(0.4, 11.0), Vector2(1.7, 18.0), Vector2(1.0, 26.0), Vector2(1.2, 33.0), Vector2(1.2, 40.0), Vector2(3.4, 43.6)]
const TRACK: Array = [Vector2(-10.0, 1.5), Vector2(-20.0, 2.6), Vector2(-29.0, 6.6), Vector2(-35.0, 10.8), Vector2(-39.0, 12.2)]

var v: Village
var _mats: Array[ShaderMaterial] = []
var _day := -1.0


## The lane down to the footbridge and the track to the stepping stones, 0..1.
static func path(x: float, z: float) -> float:
	var p := 0.0
	var at := Vector2(x, z)
	for e: Array in [[LANE, 0.75], [TRACK, 0.35]]:
		var line: Array = e[0]
		if x < -42.0 or x > 8.0 or z < -2.0 or z > 47.0:
			continue
		var d := 99.0
		for k in line.size() - 1:
			d = minf(d, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[k], line[k + 1])))
		d += 0.35 * sin(x * 0.9 + z * 0.7)
		p = maxf(p, (1.0 - smoothstep(float(e[1]), float(e[1]) + 0.9, d)) * (1.0 if e[1] > 0.5 else 0.8))
	return p


## Nothing grows on the bridge or the bench beyond it.
static func clear(x: float, z: float) -> bool:
	return Vector2(x, z).distance_to(BRIDGE) > 4.2 and Vector2(x, z).distance_to(Vector2(4.6, 44.4)) > 2.2


func _init(village: Village) -> void:
	v = village
	name = "River"
	_water()
	_falls()
	_stones()
	_reeds()
	_bridge()
	_ford()
	_bench()


func _mat(fall: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/gorge_water.gdshader")
	m.set_shader_parameter("fall", 1.0 if fall else 0.0)
	m.set_shader_parameter("shallow", Color(0.46, 0.74, 0.70))
	m.set_shader_parameter("middle", Color(0.16, 0.52, 0.62))
	m.set_shader_parameter("deep", Color(0.05, 0.27, 0.42))
	_mats.append(m)
	return m


## A ribbon down each course: across it by how deep it is there, along it by how fast and how steep.
func _water() -> void:
	var m: ShaderMaterial = _mat(false)
	for c in VillageLand.courses.size():
		var line: Array = VillageLand.courses[c]
		var v3 := PackedVector3Array()
		var uv := PackedVector2Array()
		var col := PackedColorArray()
		var idx := PackedInt32Array()
		var across := 9
		var rows := 0
		var side := Vector2.ZERO
		for i in range(0, line.size(), 2 if c == 0 else 1):
			var e: Array = line[i]
			var at: Vector3 = e[0]
			var a: Vector3 = line[maxi(i - 3, 0)][0]
			var b: Vector3 = line[mini(i + 3, line.size() - 1)][0]
			var way := Vector2(b.x - a.x, b.z - a.z).normalized()
			side = Vector2(-way.y, way.x)
			var fall: float = clampf((a.y - b.y) / maxf(0.5, Vector2(b.x - a.x, b.z - a.z).length()) * 5.0, 0.0, 1.0)
			var quick: float = clampf(0.55 - float(e[2]) * 0.22 + fall * 0.5, 0.10, 1.0)
			if c == 0 and i > line.size() - 14:
				quick *= 0.4
			for k in across:
				var u: float = (float(k) / (across - 1) * 2.0 - 1.0) * (float(e[1]) + 0.55)
				var x: float = at.x + side.x * u
				var z: float = at.z + side.y * u
				var deep: float = at.y - VillageLand.ground(x, z)
				v3.append(Vector3(x, at.y, z))
				uv.append(Vector2(u, float(e[3])))
				col.append(Color(clampf(deep / 1.8, 0.0, 1.0), quick * (1.0 - 0.5 * absf(u) / (float(e[1]) + 0.55)), fall * 0.8, 0.5))
			rows += 1
		for j in rows - 1:
			for k in across - 1:
				var q: int = j * across + k
				var o: Vector3 = v3[q + across]
				if c == 1 and o.x > WorldChasm.centre(o.z) - WorldChasm.lip(o.z, -1.0) + 0.1:
					continue
				idx.append_array(PackedInt32Array([q, q + 1, q + across, q + 1, q + across + 1, q + across]))
		var mi := WorldProps.part(self, _up(MeshKit.build(v3, uv, idx, col)), m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# (true phoenixes paddle here as they do on the pond: a floor only they can feel)
		var floats := StaticBody3D.new()
		floats.collision_layer = VillageBuild.BIRD_LAYER
		floats.collision_mask = 0
		floats.position.y = -0.24
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		(cs.shape as ConcavePolygonShape3D).backface_collision = true
		floats.add_child(cs)
		v.add_child(floats)


## The pond is the same water as the river that runs out of it, lying still: one look by day and by night.
func pond(c: Vector2, r: float, y: float) -> void:
	var v3 := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var segs := 48
	var rings: Array[float] = [0.0, 0.3, 0.55, 0.75, 0.9, 1.0]
	for j in rings.size():
		for k in segs:
			var a: float = TAU * k / segs
			var x: float = c.x + sin(a) * r * rings[j]
			var z: float = c.y + cos(a) * r * rings[j]
			v3.append(Vector3(x, y, z))
			uv.append(Vector2(x, z))
			col.append(Color(clampf((y - VillageLand.ground(x, z)) / 1.8, 0.0, 1.0), 0.07, 0.0, 0.5))
	for j in rings.size() - 1:
		for k in segs:
			var q: int = j * segs + k
			var q1: int = j * segs + (k + 1) % segs
			idx.append_array(PackedInt32Array([q, q1, q + segs, q1, q1 + segs, q + segs]))
	var mi := WorldProps.part(self, _up(MeshKit.build(v3, uv, idx, col)), _mat(false))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The surface looks up, whichever way its triangles were wound.
static func _up(mesh: ArrayMesh) -> ArrayMesh:
	var a: Array = mesh.surface_get_arrays(0)
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var turned: bool = n[n.size() / 2].y < 0.0
	for i in n.size():
		n[i] = Vector3.UP
	a[Mesh.ARRAY_NORMAL] = n
	if turned:
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, idx.size(), 3):
			var t: int = idx[i]
			idx[i] = idx[i + 1]
			idx[i + 1] = t
		a[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


## Water in the air: over the crag into the plunge pool, and over the lip of the gorge into the mist.
func _falls() -> void:
	var m: ShaderMaterial = _mat(true)
	var top: Vector3 = _level_at(VillageLand.FALL_LIP)
	var foot := Vector3(VillageLand.PLUNGE.x - 2.4, 1.5, VillageLand.PLUNGE.y - 1.0)
	var out := Vector3(foot.x - top.x, 0, foot.z - top.z).normalized()
	for e: Array in [[0.0, 1.55, 0.0], [0.35, 1.0, 0.9], [0.7, 0.5, -1.0]]:
		var pts := PackedVector3Array()
		var q: Vector3 = top - out * 0.6 + Vector3(0, 0.02, 0)
		pts.append(q)
		pts.append(top + Vector3(0, 0.0, 0))
		var s := 0.0
		var y: float = top.y
		while y > 1.35:
			y -= 0.6
			# it keeps clear of the rock, and does not run back under it
			var least: float = s
			while least < 9.0 and VillageLand.ground(top.x + out.x * least, top.z + out.z * least) > y - 0.25:
				least += 0.15
			s = maxf(s + 0.05, least)
			var clear_: float = s + 0.25 + float(e[0])
			pts.append(Vector3(top.x + out.x * clear_, y, top.z + out.z * clear_))
		_sheet(pts, Vector3(-out.z, 0, out.x), float(e[1]), float(e[2]), m)
	_spray(Vector3(VillageLand.PLUNGE.x - 2.6, 1.7, VillageLand.PLUNGE.y - 1.2), 1.9)


## Over the lip of the gorge and down its wall into the mist. (Village calls this once the gorge has its walls.)
func into_gorge(chasm: WorldChasm) -> void:
	var z: float = _lip().z
	var c: float = WorldChasm.centre(z)
	var lu: float = WorldChasm.lip(z, -1.0)
	var lv: float = _lip().y
	var pts := PackedVector3Array([Vector3(c - lu - 0.45, lv + 0.02, z), Vector3(c - lu + 0.12, lv - 0.05, z), Vector3(c - lu + 0.42, lv - 0.28, z)])
	var u: float = lu - 0.55
	var y: float = lv - 0.8
	while y > WorldChasm.MIST_TOP - 9.0:
		# water does not run back under an overhang: it keeps the line of whatever stood out furthest above
		for dz: float in [-1.4, -0.7, 0.0, 0.7, 1.4]:
			u = minf(u, chasm.wall_u(z + dz, -1.0, y) - 0.22)
		pts.append(Vector3(c - u, y, z))
		u -= 0.03
		y -= 0.6
	_sheet(pts, Vector3(0, 0, 1), 1.75, 0.0, _mat(true))


## Where the river comes to the edge.
static func _lip() -> Vector3:
	for e: Array in VillageLand.courses[1]:
		var p: Vector3 = e[0]
		if p.x > WorldChasm.centre(p.z) - WorldChasm.lip(p.z, -1.0):
			return p
	return VillageLand.courses[1][-1][0]


func _level_at(p: Vector2) -> Vector3:
	var at: Array = VillageLand.nearest(p.x, p.y)
	return VillageLand.courses[at[0]][at[1]][0]


func _sheet(pts: PackedVector3Array, side: Vector3, half: float, aside: float, m: Material) -> void:
	var v3 := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var gone := 0.0
	for k in pts.size():
		if k > 0:
			gone += pts[k].distance_to(pts[k - 1])
		var w: float = half * (0.82 + 0.30 * smoothstep(0.0, 9.0, gone)) + 0.07 * sin(gone * 1.3)
		for j in 5:
			var u: float = j / 4.0
			var belly: float = (1.0 - pow(u * 2.0 - 1.0, 2.0)) * 0.22
			v3.append(pts[k] + side * ((u * 2.0 - 1.0) * w + aside) + side.cross(Vector3.UP) * -belly * smoothstep(0.5, 2.0, gone))
			uv.append(Vector2(u, gone))
	for k in pts.size() - 1:
		for j in 4:
			var q: int = k * 5 + j
			idx.append_array(PackedInt32Array([q, q + 1, q + 5, q + 1, q + 6, q + 5]))
	var mi := WorldProps.part(self, MeshKit.build(v3, uv, idx), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spray(at: Vector3, r: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = 34
	p.lifetime = 1.5
	p.preprocess = 1.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(r * 0.6, 0.1, r)
	p.direction = Vector3(0.6, 1, 0.2)
	p.spread = 34.0
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, -1.7, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var q := SphereMesh.new()
	q.radius = 0.24
	q.height = 0.48
	q.radial_segments = 8
	q.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.90, 0.96, 1.0, 0.16)
	m.disable_receive_shadows = true
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 90.0
	p.position = at
	add_child(p)


# ---------------------------------------------------------------- the banks

## Stones in it and beside it, big ones round the fall and in the quick places.
func _stones() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 612
	var made: Dictionary = {}
	var body := StaticBody3D.new()
	body.set_meta("nobake", true)
	add_child(body)
	for c in VillageLand.courses.size():
		var line: Array = VillageLand.courses[c]
		for i in range(4, line.size(), 2):
			var e: Array = line[i]
			var at: Vector3 = e[0]
			for t in 2:
				if rng.randf() > (0.62 if at.y > 1.3 and at.y < 3.0 else 0.40):
					continue
				var a: float = rng.randf() * TAU
				var off: float = rng.randf_range(0.55, 1.35) * (float(e[1]) + 0.3)
				var x: float = at.x + cos(a) * off
				var z: float = at.z + sin(a) * off
				var s: float = 0.16 + 0.62 * pow(rng.randf(), 2.4)
				if at.y > 3.0:
					s *= 1.7
				if WorldChasm.near(x, z, 0.3) or Vector2(x, z).distance_to(BRIDGE) < 3.6 or VillageLand.bank(x, z) > 1.2 or Vector2(x, z).distance_to(Village.POND) < 7.6 or _by_ford(x, z) or v.path_at(x, z) > 0.4:
					continue
				var k: int = [0, 0, 1, 3, 6, 7, 10, 11, 12][rng.randi() % 9]
				var got: Array = Stones.seat(v, k, x, z, Stones.sized(s, rng), rng.randf() * TAU, Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2)))
				if float(got[1]) > 0.6:
					continue
				Stones.note(v, Stones._kind(k)[2], got[0])
				if not made.has(k):
					made[k] = []
				(made[k] as Array).append(got[0])
				if s > 0.3 and at.y < 3.0:
					Stones.colliders(body, k, got[0])
	for k2: int in made:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Stones.mesh(k2)
		mm.instance_count = (made[k2] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, made[k2][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = Stones.mat()
		add_child(mmi)


static func _by_ford(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, FORD_A, FORD_B)) < 1.7


## Reeds and flags where it runs slow, standing in the edge of it.
func _reeds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	var sheaf := Foliage.Sheaf.new()
	for k in 17:
		var a: float = k * 2.4
		var o := Vector3(cos(a), 0, sin(a))
		sheaf.blade(Foliage.WILLOW, o * 0.05 * (k % 4), (Vector3.UP + o * (0.10 + 0.03 * (k % 5))).normalized(), o, 0.62 + 0.75 * absf(sin(k * 1.7)), (o * 0.5 + Vector3.UP).normalized(), Color(0.78, 0.80, 0.66) * (0.8 + 0.2 * sin(k * 3.0)), 0.10)
	for k2 in 3:          # cat-tails
		var o2 := Vector3(cos(k2 * 2.1), 0, sin(k2 * 2.1)) * 0.10
		var stalk: ArrayMesh = MeshKit.tube(PackedVector3Array([o2, o2 * 1.6 + Vector3(0, 0.7, 0), o2 * 2.2 + Vector3(0, 1.15 + 0.1 * k2, 0)]), [0.012, 0.010, 0.008], 4)
		sheaf.mass(stalk, Transform3D.IDENTITY, 0.9)
	var tuft: ArrayMesh = sheaf.mesh()
	var heads: ArrayMesh = MeshKit.column([[0.0, 0.010, 0.010], [0.02, 0.034, 0.034], [0.22, 0.034, 0.034], [0.25, 0.008, 0.008]], 6)
	var xf: Array[Transform3D] = []
	var hx: Array[Transform3D] = []
	var tries := 0
	while xf.size() < 230 and tries < 5000:
		tries += 1
		var c: int = 0 if rng.randf() < 0.86 else 1
		var line: Array = VillageLand.courses[c]
		var e: Array = line[rng.randi_range(0, line.size() - 1)]
		var at: Vector3 = e[0]
		if at.y > 1.45 or float(e[2]) < 0.6 and rng.randf() < 0.6:
			continue
		var a: float = rng.randf() * TAU
		var x: float = at.x + cos(a) * (float(e[1]) + rng.randf_range(-0.5, 0.3))
		var z: float = at.z + sin(a) * (float(e[1]) + rng.randf_range(-0.5, 0.3))
		var off: float = VillageLand.bank(x, z)
		if off < -0.75 or off > 0.35 or WorldChasm.near(x, z, 0.5) or Vector2(x, z).distance_to(BRIDGE) < 2.6 or _by_ford(x, z):
			continue
		# they grow in beds, not one by one
		if v.noise.get_noise_2d(x * 7.0, z * 7.0) < -0.05:
			continue
		var s: float = rng.randf_range(0.7, 1.35)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(x, v.height_at(x, z) - 0.04, z))
		xf.append(t)
		for k3 in 3:
			var o3 := Vector3(cos(k3 * 2.1), 0, sin(k3 * 2.1)) * 0.22
			hx.append(Transform3D(t.basis, t * (o3 + Vector3(0, 1.10 + 0.1 * k3, 0))))
	v._strewn(tuft, xf, Foliage.mat(Color(0.42, 0.60, 0.22), {"flutter": 0.10})).name = "Reeds"
	v._strewn(heads, hx, Mats.toon(Color(0.40, 0.24, 0.14), {"outline": 0.0})).name = "Cattails"


# ---------------------------------------------------------------- ways over it

## A humped footbridge of planks at the end of the lane: two bent beams, a deck, a rail each side.
func _bridge() -> void:
	var wood: ShaderMaterial = WorldProps.mat("wood")
	var dark: ShaderMaterial = WorldProps.mat("dark_wood")
	var half := 3.7
	var y0: float = v.height_at(BRIDGE.x, BRIDGE.y - half)
	var y1: float = v.height_at(BRIDGE.x, BRIDGE.y + half)
	var b := WorldProps.body(v, Vector3(BRIDGE.x, 0, BRIDGE.y))
	b.name = "Footbridge"
	var top := func(z: float) -> float:
		var u: float = clampf(z / half, -1.0, 1.0)
		return lerpf(y0, y1, u * 0.5 + 0.5) + 0.06 + 0.62 * (1.0 - u * u)
	var tv := PackedVector3Array()
	var tu := PackedVector2Array()
	var ti := PackedInt32Array()
	var n := 14
	for k in n + 1:
		var z: float = lerpf(-half - 0.3, half + 0.3, float(k) / n)
		var y: float = top.call(z) if absf(z) <= half else (y0 if z < 0.0 else y1) - 0.05
		for sx: float in [-0.95, 0.95]:
			tv.append(Vector3(sx, y, z))
			tu.append(Vector2(sx, z))
	for k in n:
		ti.append_array(PackedInt32Array([k * 2, k * 2 + 1, k * 2 + 2, k * 2 + 1, k * 2 + 3, k * 2 + 2]))
	var walk := CollisionShape3D.new()
	walk.shape = MeshKit.build(tv, tu, ti).create_trimesh_shape()
	(walk.shape as ConcavePolygonShape3D).backface_collision = true
	b.add_child(walk)
	for k in 22:
		var z: float = lerpf(-half + 0.12, half - 0.12, k / 21.0)
		var pitch: float = -atan2(float(top.call(z + 0.1)) - float(top.call(z - 0.1)), 0.2)
		WorldProps.box(b, Vector3(1.9 + 0.12 * sin(k * 2.3), 0.09, 0.30), Vector3(0.03 * sin(k * 1.9), float(top.call(z)) - 0.045, z), wood, Vector3(pitch, 0.03 * sin(k * 3.1), 0.012 * sin(k * 1.3)), false, 0.05)
	for sx: float in [-0.82, 0.82]:
		var beam := PackedVector3Array()
		var rail := PackedVector3Array()
		for k in 9:
			var z: float = lerpf(-half - 0.25, half + 0.25, k / 8.0)
			beam.append(Vector3(sx, float(top.call(z)) - 0.20 - (0.25 if k in [0, 8] else 0.0), z))
			rail.append(Vector3(sx * 1.08, float(top.call(z)) + 0.86 + 0.02 * sin(k * 2.0 + sx), z))
		WorldProps.part(b, MeshKit.tube(beam, [0.12, 0.13, 0.13, 0.13, 0.13, 0.13, 0.13, 0.13, 0.12], 7), dark)
		WorldProps.part(b, MeshKit.tube(rail, [0.045, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.045], 6), wood)
		for k in 5:
			var z2: float = lerpf(-half, half, k / 4.0)
			var y2: float = top.call(z2)
			WorldProps.part(b, MeshKit.column([[-0.55 if k in [0, 4] else -0.25, 0.065, 0.065], [0.96, 0.055, 0.055], [1.02, 0.03, 0.03]], 6), dark, Vector3(sx * 1.08, y2, z2))
		var pts: Array = []
		for k in 5:
			pts.append(Vector3(sx * 1.08, float(top.call(lerpf(-half, half, k / 4.0))), lerpf(-half, half, k / 4.0)))
		for k in 4:
			var m: Vector3 = (pts[k] + pts[k + 1]) * 0.5
			var d: Vector3 = pts[k + 1] - pts[k]
			WorldProps.collider(b, Vector3(0.10, 1.0, d.length()), m + Vector3(0, 0.48, 0), Vector3(-atan2(d.y, d.z), 0, 0))
	v.surface_zones.append([BRIDGE, 3.6, "wood"])


## Flat stones, a stride apart, where the track to the far bank goes over.
func _ford() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var n := 8
	for k in n:
		var p: Vector2 = FORD_A.lerp(FORD_B, float(k) / (n - 1)) + Vector2(0.10 * sin(k * 2.7), 0.18 * sin(k * 1.9))
		var lv: float = VillageLand.level(p.x, p.y)
		var g: float = v.height_at(p.x, p.y)
		var y: float = maxf(g + 0.05, (lv if lv > -90.0 else -9.0) + 0.17)
		var b := WorldProps.body(v, Vector3(p.x, y, p.y), k * 1.7)
		var r: float = 0.52 + 0.07 * sin(k * 2.2)
		var deep: float = y - g + 0.4
		WorldProps.part(b, MeshKit.column([[-deep, r * 0.8, r * 0.75], [-0.18, r * 1.04, r], [-0.05, r, r * 0.95], [0.0, r * 0.88, r * 0.84]], 9), Stones.mat())
		WorldProps.cyl(b, r * 0.94, deep, Vector3(0, -deep, 0))


## Somebody has put a bench on the far side, looking back over the water at the village.
func _bench() -> void:
	WorldProps.bench(v, 4.6, 44.4, PI + 0.25)


func _process(_delta: float) -> void:
	var day: float = GameState.daylight()
	if absf(day - _day) > 0.01:
		_day = day
		for m in _mats:
			m.set_shader_parameter("day", clampf(day, 0.0, 1.0))
