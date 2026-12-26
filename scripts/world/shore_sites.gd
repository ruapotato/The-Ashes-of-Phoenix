class_name ShoreSites
extends Node3D
## Everything on the Far Shore that is not Slackwater: the lighthouse, Gannet Head and the Needle, the Two Sisters,
## the drowned road with its church and houses, the reed beds, the Kettle, the wreck, and the rock the cave is in.

const L := preload("res://scripts/world/shore_land.gd")
const HEAD_TOP := 24.0
const HEAD_PROFILE: Array = [[-7.0, 21.0], [-2.0, 18.5], [1.0, 17.0], [5.0, 16.4], [9.0, 15.6], [13.0, 15.2], [17.0, 14.6], [21.0, 14.0], [23.3, 13.0], [24.0, 11.0], [24.2, 6.0]]
const HEAD_SEED := 12
const HEAD_LUMP := 1.7
const TOWER_H := 19.0                     # the lighthouse gallery, over its rock
const HOUSES: Array = [[Vector2(-13.5, 20), 0.5, "roofless"], [Vector2(-20, 38.5), 2.7, "roofless"], [L.HOME, 0.35, "whole"], [Vector2(-43, 34), 0.1, "roofless"]]
const HOUSE_W := 6.4
const HOUSE_D := 5.4
const EAVES := 2.9

var s: FarShore
var gallery := Vector3.ZERO               # the lighthouse gallery (world)
var head := Vector3.ZERO                  # the middle of Gannet Head's top
var home_y := 0.0                         # the floor of Eben's house
var home_door: StaticBody3D
var birds: Array = []                     # [node, perch, state, t, facing]
var wick: FireTarget
var beam: Node3D
var kettle_in := Vector3.ZERO             # the floor inside the Kettle
var wreck: Broken
var _schools: Array = []                  # [pivot, speed]
var _gulls: Array = []
var _gull_mat: ShaderMaterial
var _t := 0.0


func _init(shore: FarShore) -> void:
	s = shore
	name = "Sites"
	_lighthouse()
	_gannet_head()
	_needle()
	_sisters()
	_church()
	for i in HOUSES.size():
		_house(i)
	_orchard()
	_kettle()
	_tongs()
	_throat()
	_reeds()
	_wreck()
	_shallows()
	_flying()


# ---------------------------------------------------------------- Lamp Rock

func _lighthouse() -> void:
	var c: Vector2 = L.LAMP
	var base: float = s.height_at(c.x, c.y)
	ShoreKit.crag(s, Vector3(c.x, 0, c.y), [[-5.0, 11.0], [-1.0, 9.6], [1.0, 9.0], [1.9, 8.2], [2.7, 7.1], [base + 0.72, 5.6], [base + 0.85, 2.0]], 5, 0.7, ShoreKit.mat("crag"))
	var y0: float = base + 0.7
	var t := s.solid(Vector3(c.x, y0, c.y))
	var white: ShaderMaterial = ShoreKit.mat("white")
	var red := Mats.toon(Color(0.80, 0.24, 0.18), {"outline": 0.02, "grain": 0.2, "grain_scale": 1.6})
	var h: float = TOWER_H
	for k in 5:
		var a: float = float(k) / 5.0
		var b: float = float(k + 1) / 5.0
		var ra: float = lerpf(3.1, 2.1, a)
		var rb: float = lerpf(3.1, 2.1, b)
		s.part(t, MeshKit.column([[h * a - 0.02, ra * 1.02, ra * 1.02], [h * a + 0.12, ra, ra], [h * b, rb, rb]], 24), red if k % 2 == 1 else white)
	WorldProps.cyl(t, 2.75, h * 0.55)
	WorldProps.cyl(t, 2.25, h, Vector3.ZERO)
	# the stair winds round the outside
	var steps := 110
	var turns := 2.6
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in steps + 1:
		var f: float = float(i) / steps
		var a2: float = PI * 0.5 + turns * TAU * f
		var y: float = -0.6 + (h + 0.6) * f
		var o := Vector3(cos(a2), 0, sin(a2))
		for r: float in [lerpf(2.9, 1.9, f), lerpf(5.0, 4.2, f)]:
			verts.append(o * r + Vector3(0, y, 0))
			uvs.append(Vector2(r, f))
		verts.append(o * lerpf(5.0, 4.2, f) + Vector3(0, y - 0.22, 0))
		verts.append(o * lerpf(2.9, 1.9, f) + Vector3(0, y - 0.9, 0))
		uvs.append(Vector2(0, f))
		uvs.append(Vector2(1, f))
	for i2 in steps:
		for k2 in 3:
			var q: int = i2 * 4 + k2
			idx.append_array(PackedInt32Array([q, q + 4, q + 1, q + 1, q + 4, q + 5]))
	var ramp: ArrayMesh = MeshKit.build(verts, uvs, idx)
	s.part(t, ramp, Mats.toon(Color(0.80, 0.76, 0.68), {"outline": 0.0, "double_sided": true, "tile_size": 0.8, "grain": 0.2}))
	var rc := CollisionShape3D.new()
	var rs: ConcavePolygonShape3D = ramp.create_trimesh_shape()
	rs.backface_collision = true
	rc.shape = rs
	t.add_child(rc)
	for i3 in range(4, steps - 3, 6):
		var f3: float = float(i3) / steps
		var a3: float = PI * 0.5 + turns * TAU * f3
		s.part(t, MeshKit.column([[-0.2, 0.06, 0.06], [0.95, 0.045, 0.045]], 6), ShoreKit.mat("stilt"), Vector3(cos(a3), 0, sin(a3)) * lerpf(4.9, 4.1, f3) + Vector3(0, -0.6 + (h + 0.6) * f3, 0))
	# the gallery, the lamp room and its cap
	s.part(t, MeshKit.column([[h - 0.9, 2.2, 2.2], [h - 0.12, 4.3, 4.3], [h, 4.35, 4.35]], 26), white)
	var gc := CollisionShape3D.new()
	var gs := CylinderShape3D.new()
	gs.radius = 4.3
	gs.height = 0.3
	gc.shape = gs
	gc.position.y = h - 0.15
	t.add_child(gc)
	# (the stair comes up through a gap: the gallery is cut away there)
	gc.disabled = true
	_ring_floor(t, h, 1.9, 4.3, PI * 0.5 + turns * TAU, 1.5)
	for k4 in 14:
		var a4: float = TAU * k4 / 14.0
		var gap: float = absf(angle_difference(a4, PI * 0.5 + turns * TAU - 0.35))
		if gap < 0.55:
			continue
		s.part(t, MeshKit.column([[h, 0.05, 0.05], [h + 0.95, 0.04, 0.04]], 6), WorldProps.mat("iron"), Vector3(cos(a4), 0, sin(a4)) * 4.15)
	for k5 in 8:
		var a5: float = TAU * k5 / 8.0
		s.part(t, MeshKit.column([[h, 0.09, 0.09], [h + 3.0, 0.07, 0.07]], 6), WorldProps.mat("iron"), Vector3(cos(a5), 0, sin(a5)) * 1.75)
	s.part(t, MeshKit.column([[h + 2.9, 2.2, 2.2], [h + 3.2, 2.1, 2.1], [h + 4.4, 0.9, 0.9], [h + 4.9, 0.25, 0.25], [h + 5.6, 0.05, 0.05]], 20), red)
	WorldProps.collider(t, Vector3(3.6, 1.6, 3.6), Vector3(0, h + 3.8, 0))
	gallery = Vector3(c.x, y0 + h, c.y)
	wick = FireTarget.new()
	wick.position = gallery + Vector3(0, 0.02, 0)
	s.add_child(wick)
	beam = Node3D.new()
	beam.position = gallery + Vector3(0, 1.9, 0)
	beam.visible = false
	s.add_child(beam)
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.vertex_color_use_as_albedo = true
	for sg: float in [1.0, -1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k6 in 14:
			for v: Array in [[0.0, k6], [1.0, k6], [1.0, k6 + 1], [0.0, k6], [1.0, k6 + 1], [0.0, k6 + 1]]:
				var an: float = TAU * float(v[1]) / 14.0
				var r2: float = lerpf(0.5, 7.0, v[0])
				st.set_color(Color(1.0, 0.82, 0.45, 1.0) * lerpf(0.20, 0.0, v[0]))
				st.add_vertex(Vector3(cos(an) * r2, sin(an) * r2 * 0.6, sg * lerpf(1.0, 95.0, v[0])))
		var mi := s.part(beam, st.commit(), bm)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# its landing
	ShoreKit.walk(s, Vector3(c.x - 12.2, 1.15, c.y - 2.3), Vector3(c.x - 19.5, 1.15, c.y - 5.0), 2.2, 1)
	ShoreKit.steps(s, Vector3(c.x - 16.98, 1.15, c.y - 2.9), atan2(-0.347, 0.938), 1.8)
	# the keeper's oil store: bars, and what is behind them
	var at := Vector2(c.x + 4.0, c.y + 10.0)
	var yaw := 1.95
	var o2 := s.solid(Vector3(at.x, s.height_at(at.x + sin(yaw) * 1.6, at.y + cos(yaw) * 1.6) + 0.03, at.y))
	o2.rotation.y = yaw
	for wl: Array in [[Vector3(0.5, 2.3, 3.0), Vector3(-1.6, 0.9, -0.6)], [Vector3(0.5, 2.3, 3.0), Vector3(1.6, 0.9, -0.6)], [Vector3(3.7, 2.3, 0.5), Vector3(0, 0.9, -2.0)]]:
		s.block(o2, wl[0], wl[1], white)
	s.part(o2, ShoreKit.hull(2.5, 2.1, 1.3, -0.25), ShoreKit.paint(Color(0.80, 0.24, 0.18)), Vector3(0, 1.95, -0.5), Vector3(1, -1, 1), Vector3(0, PI * 0.5, 0))
	WorldProps.collider(o2, Vector3(3.8, 0.4, 3.2), Vector3(0, 2.2, -0.6))
	WorldProps.collider(o2, Vector3(3.6, 0.6, 3.6), Vector3(0, -0.28, -0.6))
	s.part(o2, MeshKit.round_box(Vector3(3.6, 0.6, 3.6), 0.1), WorldProps.mat("old_stone"), Vector3(0, -0.28, -0.6))
	bars(s, o2.to_global(Vector3(0, 0.95, 0.75)) if o2.is_inside_tree() else o2.transform * Vector3(0, 0.95, 0.75), yaw, 2.8, 2.0)
	var cache := WorldCache.new("sh_oil", false, 40, "Behind the lamp oil: a tin with a keeper's savings in it, and a note. FOR A NEW HAT. The hat was never bought.")
	cache.position = o2.transform * Vector3(0, 0.03, -1.1)
	cache.rotation.y = yaw
	s.add_child(cache)


## A level ring of floor with a gap where a stair comes up.
func _ring_floor(t: StaticBody3D, y: float, r0: float, r1: float, end: float, gap: float) -> void:
	var v := PackedVector3Array()
	for k in 30:
		var a: float = end + (TAU - gap) * k / 30.0
		var b: float = end + (TAU - gap) * (k + 1) / 30.0
		var p := [Vector3(cos(a) * r0 * 0.2, y, sin(a) * r0 * 0.2), Vector3(cos(a) * r1, y, sin(a) * r1), Vector3(cos(b) * r1, y, sin(b) * r1), Vector3(cos(b) * r0 * 0.2, y, sin(b) * r0 * 0.2)]
		v.append_array(PackedVector3Array([p[0], p[1], p[2], p[0], p[2], p[3]]))
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(v)
	var cs := CollisionShape3D.new()
	cs.shape = sh
	t.add_child(cs)


## Iron bars that stop bodies and not ash (see Dungeon._grate).
static func bars(area: Node3D, at: Vector3, yaw: float, wide: float, tall: float) -> StaticBody3D:
	var g := StaticBody3D.new()
	g.position = at
	g.rotation.y = yaw
	g.collision_layer = 4
	g.collision_mask = 0
	WorldProps.collider(g, Vector3(wide, tall, 0.14), Vector3.ZERO)
	var n: int = int(wide / 0.26)
	for i in n + 1:
		WorldProps.part(g, MeshKit.column([[-tall * 0.5, 0.035, 0.035], [tall * 0.5, 0.035, 0.035]], 6), WorldProps.mat("iron"), Vector3(-wide * 0.5 + wide * i / n, 0, 0))
	for y: float in [-tall * 0.5 + 0.15, 0.0, tall * 0.5 - 0.15]:
		WorldProps.part(g, MeshKit.tube(PackedVector3Array([Vector3(-wide * 0.5, y, 0), Vector3(wide * 0.5, y, 0)]), [0.05, 0.05], 6), WorldProps.mat("iron"))
	area.add_child(g)
	return g


func light_beam(on: bool) -> void:
	beam.set_meta("on", on)
	if on and not wick.lit:
		wick.lit = true
		wick._flames.visible = true
		wick._light.light_energy = 3.0


# ---------------------------------------------------------------- Gannet Head

## How far out the rock stands on this bearing at this height (the same sum ShoreKit.crag does).
func _head_r(a: float, y: float) -> float:
	var nz := FastNoiseLite.new()
	nz.seed = HEAD_SEED
	nz.frequency = 0.5
	nz.fractal_octaves = 3
	var out := 0.0
	for up: float in [0.0, 1.0, 2.0]:
		var yy: float = y + up
		var rad: float = HEAD_PROFILE[HEAD_PROFILE.size() - 1][1]
		for i in HEAD_PROFILE.size() - 1:
			if yy >= float(HEAD_PROFILE[i][0]) and yy <= float(HEAD_PROFILE[i + 1][0]):
				rad = remap(yy, HEAD_PROFILE[i][0], HEAD_PROFILE[i + 1][0], HEAD_PROFILE[i][1], HEAD_PROFILE[i + 1][1])
		var d := Vector2(sin(a), cos(a))
		var w: float = nz.get_noise_3d(d.x * 2.2, yy * 0.10, d.y * 2.2) * 1.4 + nz.get_noise_3d(d.x * 6.0, yy * 0.35, d.y * 6.0) * 0.6
		out = maxf(out, rad + w * HEAD_LUMP + (0.35 * sin(yy * 1.9 + HEAD_SEED) + 0.25 * sin(yy * 4.3)) * HEAD_LUMP * 0.16)
	return out


func _gannet_head() -> void:
	var c := Vector3(L.GANNET.x, 0, L.GANNET.y)
	head = c + Vector3(0, HEAD_TOP + 0.2, 0)
	var body: StaticBody3D = ShoreKit.crag(s, c, HEAD_PROFILE, HEAD_SEED, HEAD_LUMP, ShoreKit.mat("gannet"), Vector2.ONE, 60)
	# one turn and a bit, from the little beach on its east side to the top
	var line := PackedVector3Array()
	var n := 64
	var a0: float = PI * 0.5 - 0.15
	for k0 in 3:
		# it comes up out of the turf, rather than starting with a step
		var b0: float = a0 - 0.30 + k0 * 0.10
		var r0: float = _head_r(b0, 2.5) + 0.7 - k0 * 0.2
		line.append(Vector3(sin(b0) * r0, s.height_at(c.x + sin(b0) * r0, c.z + cos(b0) * r0) - 0.45 + k0 * 0.12, cos(b0) * r0))
	for i in n + 1:
		var f: float = float(i) / n
		var a: float = a0 + f * TAU * 1.05
		var y: float = lerpf(s.height_at(c.x + sin(a0) * 19.0, c.z + cos(a0) * 19.0) - 0.15, HEAD_TOP + 0.15, f)
		var r: float = _head_r(a, y) + 0.1 if f < 0.93 else lerpf(_head_r(a, y) + 0.1, 10.5, (f - 0.93) / 0.07)
		line.append(Vector3(sin(a) * r, y, cos(a) * r))
	n += 3
	ShoreKit.shelf(body, line, func(p: Vector3) -> Vector3: return -Vector3(p.x, 0, p.z).normalized(), 2.1, ShoreKit.mat("gannet"))
	body.set_meta("path", line)
	# nests all the way up, and a crowd on the top
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for k in 30:
		var at: Vector3
		if k < 16:
			var p: Vector3 = line[8 + k * 3]
			at = c + p - Vector3(p.x, 0, p.z).normalized() * -0.25 + Vector3(0, 0.02, 0)
			at = c + p * Vector3(1.0, 1, 1.0) + Vector3(p.x, 0, p.z).normalized() * 0.55
		else:
			var a2: float = rng.randf() * TAU
			at = c + Vector3(sin(a2), 0, cos(a2)) * rng.randf_range(4.0, 9.0) + Vector3(0, HEAD_TOP + 0.16, 0)
			if at.distance_to(c + line[n]) < 3.0:
				continue
		_perch(at, rng.randf() * TAU, k % 3 != 0)


## A gannet, sitting or standing, on a heap of weed.
func _perch(at: Vector3, yaw: float, nest: bool) -> void:
	var b := Node3D.new()
	b.position = at
	b.rotation.y = yaw
	add_child(b)
	if nest:
		var h := StaticBody3D.new()
		h.position = at
		s.add_child(h)
		WorldProps.part(h, WorldProps.mesh("shore_nest", func() -> Mesh: return MeshKit.column([[-0.12, 0.42, 0.40], [0.05, 0.36, 0.37], [0.16, 0.30, 0.31], [0.17, 0.20, 0.20], [0.10, 0.02, 0.02]], 12)), WorldProps.mat("nest"))
	var sit: float = 0.10 if nest else 0.0
	WorldProps.part(b, FoeKit.shape("shore_gannet_%s" % nest, func() -> Array:
		var w := Color(0.96, 0.95, 0.90)
		var dk := Color(0.13, 0.12, 0.14)
		var o: Array = [FoeKit.lump(Vector3(0, 0.26 + sit, 0), Vector3(0.15, 0.15, 0.27), w, w, 0.03, 4, Vector3(-0.25, 0, 0)),
			FoeKit.stick(Vector3(0, 0.32 + sit, 0.16), Vector3(0, 0.62 + sit, 0.24), 0.085, 0.055, w, Vector3(0, 0, 0.05), 8),
			FoeKit.lump(Vector3(0, 0.66 + sit, 0.26), Vector3(0.065, 0.065, 0.085), Color(0.95, 0.78, 0.42)),
			FoeKit.stick(Vector3(0, 0.655 + sit, 0.32), Vector3(0, 0.62 + sit, 0.50), 0.028, 0.006, Color(0.66, 0.74, 0.78)),
			FoeKit.blade(Vector3(0, 0.27 + sit, -0.18), Vector3(0, 0.20 + sit, -0.48), 0.07, w, dk)]
		for sx: float in [-1.0, 1.0]:
			o.append(FoeKit.blade(Vector3(sx * 0.14, 0.34 + sit, 0.10), Vector3(sx * 0.07, 0.24 + sit, -0.50), 0.10, w, dk, Vector3(sx * 0.03, 0.02, 0), Vector3.UP, 0.02))
			o.append(FoeKit.lump(Vector3(sx * 0.057, 0.675 + sit, 0.285), Vector3.ONE * 0.013, dk))
			if not nest:
				o.append(FoeKit.stick(Vector3(sx * 0.06, 0.16, 0.02), Vector3(sx * 0.06, 0.0, 0.03), 0.018, 0.014, dk, Vector3.ZERO, 5))
				o.append(FoeKit.lump(Vector3(sx * 0.06, 0.012, 0.08), Vector3(0.04, 0.012, 0.07), dk))
		return o, 0.1), _bird_mat())
	var wings := Node3D.new()
	wings.visible = false
	b.add_child(wings)
	for sx2: float in [-1.0, 1.0]:
		var w2 := Node3D.new()
		w2.position = Vector3(sx2 * 0.10, 0.34 + sit, 0.0)
		wings.add_child(w2)
		WorldProps.part(w2, FoeKit.shape("shore_gannet_wing_%d" % int(sx2), func() -> Array: return [FoeKit.blade(Vector3.ZERO, Vector3(sx2 * 0.95, 0.05, -0.10), 0.13, Color(0.96, 0.95, 0.90), Color(0.13, 0.12, 0.14), Vector3(0, 0.08, 0.03), Vector3.BACK, 0.014, 0.3)], 0.1), _bird_mat())
	birds.append([b, at, "sit", randf() * 9.0, yaw])
	WorldProps.cull_beyond(b, 130.0)


static var _bird: ShaderMaterial
static func _bird_mat() -> ShaderMaterial:
	if _bird == null:
		_bird = Mats.toon(Color.WHITE, {"outline": 0.009, "double_sided": true, "shade_soft": 0.15})
	return _bird


func _needle() -> void:
	var c := Vector3(L.NEEDLE.x, 0, L.NEEDLE.y)
	ShoreKit.crag(s, c, [[-9.0, 6.4], [-3.0, 5.0], [0.0, 3.9], [3.0, 3.3], [6.0, 3.4], [9.0, 2.7], [12.0, 2.9], [15.0, 2.5], [18.0, 3.2], [19.5, 3.0], [19.8, 1.6]], 33, 0.7, ShoreKit.mat("gannet"))


# ---------------------------------------------------------------- islands

func pine(x: float, z: float, tall: float, crowns: int = 4) -> void:
	var t := StaticBody3D.new()
	t.position = s.ground(x, z) - Vector3(0, 0.2, 0)
	var bend := Vector3(tall * 0.11, tall, tall * 0.05)
	t.add_child(MeshInstance3D.new())
	t.get_child(0).free()
	s.part(t, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(-tall * 0.04, tall * 0.35, 0), Vector3(tall * 0.02, tall * 0.7, 0), bend, 8), [tall * 0.036, tall * 0.030, tall * 0.027, tall * 0.025, tall * 0.022, tall * 0.02, tall * 0.017, tall * 0.014, tall * 0.010], 8), s._trunk_mat)
	var leaf := s._leaf_mats[3]
	for k in crowns:
		var f: float = float(k) / maxi(1, crowns - 1)
		var a: float = k * 2.4 + x
		var r: float = tall * lerpf(0.235, 0.15, f)
		var at: Vector3 = bend * lerpf(0.70, 1.0, f) + Vector3(sin(a), 0, cos(a)) * tall * 0.13 * (1.0 - f * 0.7)
		s.part(t, s._canopy[k % s._canopy.size()], leaf, at, Vector3(r, r * 0.42, r), Vector3(0, a, 0))
		if k > 0:
			s.part(t, MeshKit.tube(PackedVector3Array([bend * lerpf(0.5, 0.9, f), at - Vector3(0, r * 0.2, 0)]), [tall * 0.012, tall * 0.006], 5), s._trunk_mat)
	Outdoor.limb_collider(t, Vector3.ZERO, bend * 0.95, tall * 0.03)
	s.add_child(t)


func _sisters() -> void:
	pine(L.PINE.x, L.PINE.y, 13.5, 6)
	for p: Array in [[50.0, 24.0, 6.0], [36.0, 22.0, 5.0], [90.0, 48.0, 6.5], [82.0, 50.0, 5.0], [-40.0, -96.0, 6.0], [-33.0, -98.0, 5.0], [35.0, -24.0, 4.5], [-104.0, -41.0, 6.0]]:
		pine(p[0], p[1], p[2])
	# a landing on each, on the sheltered side
	ShoreKit.walk(s, Vector3(27.5, 1.15, 12.0), Vector3(16.5, 1.15, 9.0), 2.2, 1)
	ShoreKit.steps(s, Vector3(19.5, 1.15, 8.7), atan2(0.26, -0.96), 1.8)
	ShoreKit.walk(s, Vector3(86.0, 1.15, 28.4), Vector3(87.0, 1.15, 18.5), 2.2, 1)
	ShoreKit.steps(s, Vector3(85.7, 1.15, 21.0), -PI * 0.5, 1.8)
	ShoreKit.walk(s, Vector3(-61.0, 1.15, 14.0), Vector3(-51.0, 1.15, 17.5), 2.2, -1)
	ShoreKit.steps(s, Vector3(-54.0, 1.15, 15.4), PI - 0.34, 1.8)


func _tongs() -> void:
	var c := Vector3(L.TONGS.x, 0, L.TONGS.y)
	ShoreKit.crag(s, c + Vector3(-2.6, 0, 0), [[-8.0, 5.0], [-2.0, 3.8], [2.0, 3.0], [7.0, 2.4], [11.0, 1.7], [14.0, 1.0], [15.2, 0.4]], 61, 0.5, ShoreKit.mat("rock"), Vector2(1.0, 1.5)).rotation.z = 0.10
	ShoreKit.crag(s, c + Vector3(3.4, 0, 1.0), [[-8.0, 4.6], [-2.0, 3.4], [2.0, 2.7], [6.0, 2.1], [9.0, 1.4], [11.0, 0.5]], 62, 0.5, ShoreKit.mat("rock"), Vector2(1.0, 1.4)).rotation.z = -0.14


# ---------------------------------------------------------------- under the water

func _church() -> void:
	var c: Vector2 = L.CHURCH
	var y: float = s.height_at(c.x, c.y) - 0.3
	var stone: ShaderMaterial = WorldProps.mat("stone")
	var b := s.solid(Vector3(c.x, y, c.y))
	b.rotation.y = 0.12
	# the tower, hollow and open to the water on its south side, with a floor of air left under the bell-chamber
	var top: float = -y + 3.4
	for w: Array in [[Vector3(0.6, top, 4.0), Vector3(-1.7, top * 0.5, 0)], [Vector3(0.6, top, 4.0), Vector3(1.7, top * 0.5, 0)], [Vector3(2.9, top, 0.6), Vector3(0, top * 0.5, -1.7)], [Vector3(2.9, top - 2.8, 0.6), Vector3(0, 2.8 + (top - 2.8) * 0.5, 1.7)]]:
		s.block(b, w[0], w[1], stone)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			s.block(b, Vector3(0.95, top * 0.8, 0.95), Vector3(sx * 1.95, top * 0.4, sz * 1.95), stone)
			s.part(b, MeshKit.column([[top * 0.8, 0.6, 0.6], [top * 0.8 + 0.7, 0.08, 0.08]], 4), stone, Vector3(sx * 1.95, 0, sz * 1.95), Vector3.ONE, Vector3(0, PI * 0.25, 0))
	s.part(b, MeshKit.column([[top - 0.1, 3.05, 3.05], [top + 0.25, 3.0, 3.0], [top + 2.2, 1.6, 1.6], [top + 5.6, 0.12, 0.12]], 8), WorldProps.mat("tile_blue"), Vector3.ZERO, Vector3.ONE, Vector3(0, PI * 0.125, 0))
	var sc := CollisionShape3D.new()
	var cv := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array([Vector3(0, top + 5.5, 0)])
	for k in 8:
		pts.append(Vector3(sin(TAU * k / 8.0) * 2.95, top + 0.1, cos(TAU * k / 8.0) * 2.95))
	cv.points = pts
	sc.shape = cv
	b.add_child(sc)
	# a weathercock that is a fish
	var gold: ShaderMaterial = WorldProps.mat("gold")
	s.part(b, MeshKit.column([[top + 5.4, 0.05, 0.05], [top + 7.2, 0.035, 0.035]], 6), WorldProps.mat("iron"))
	s.part(b, WorldProps.ball(), gold, Vector3(0, top + 6.7, 0), Vector3(0.10, 0.27, 0.62))
	s.part(b, MeshKit.gem(4, 0.5, 0.5, 0.5, 0.1), gold, Vector3(0, top + 6.7, -0.78), Vector3(0.10, 0.62, 0.55))
	# belfry windows
	for k2 in 4:
		var a: float = PI * 0.5 * k2
		s.part(b, MeshKit.column([[0.0, 0.42, 0.10], [1.1, 0.42, 0.10], [1.5, 0.26, 0.10], [1.65, 0.05, 0.08]], 10), ShoreKit.mat("black"), Vector3(sin(a) * 1.99, top - 2.6, cos(a) * 1.99), Vector3.ONE, Vector3(0, a, 0))
	# the nave behind it has lost its roof: walls, a run of arches, and the benches still in rows
	for sx2: float in [-1.0, 1.0]:
		for k3 in 3:
			var h: float = [3.6, 2.9, 1.7][k3] + sx2 * 0.3
			s.block(b, Vector3(0.6, h, 2.2), Vector3(sx2 * 3.0, h * 0.5, -3.8 - k3 * 3.0), stone, Vector3(0, 0, sx2 * 0.03 * k3))
			s.block(b, Vector3(1.7, 0.45, 0.5), Vector3(sx2 * 1.35, 0.4, -4.0 - k3 * 1.6), ShoreKit.mat("stilt"), Vector3(0, 0.04 * k3, 0))
	s.block(b, Vector3(6.6, 2.6, 0.6), Vector3(0, 1.3, -12.0), stone)


## One house of the drowned street. A door and a window in front (local +z), and as much roof as is left.
func _house(i: int) -> void:
	var c: Vector2 = HOUSES[i][0]
	var y: float = s.height_at(c.x, c.y) - 0.15
	var stone: ShaderMaterial = WorldProps.mat("stone")
	var b := s.solid(Vector3(c.x, y, c.y))
	b.rotation.y = float(HOUSES[i][1])
	var w := HOUSE_W * 0.5
	var d := HOUSE_D * 0.5
	var whole: bool = HOUSES[i][2] == "whole"
	s.block(b, Vector3(HOUSE_W, 0.5, HOUSE_D), Vector3(0, -0.15, 0), WorldProps.mat("old_stone"))
	s.block(b, Vector3(0.45, EAVES, HOUSE_D), Vector3(-w, EAVES * 0.5, 0), stone)
	s.block(b, Vector3(0.45, EAVES * (1.0 if whole else 0.72), HOUSE_D), Vector3(w, EAVES * (0.5 if whole else 0.36), 0), stone)
	s.block(b, Vector3(HOUSE_W, EAVES, 0.45), Vector3(0, EAVES * 0.5, -d), stone)
	# front: door at x = -1.3, 1.5 m wide and 2.3 high; a window at x = 1.7
	s.block(b, Vector3(1.15, EAVES, 0.45), Vector3(-w + 0.575, EAVES * 0.5, d), stone)
	s.block(b, Vector3(1.4, EAVES, 0.45), Vector3(0.15, EAVES * 0.5, d), stone)
	s.block(b, Vector3(1.5, EAVES - 2.3, 0.45), Vector3(-1.3, 2.3 + (EAVES - 2.3) * 0.5, d), stone)
	s.block(b, Vector3(1.6, 1.1, 0.45), Vector3(1.6, 0.55, d), stone)
	s.block(b, Vector3(1.6, 0.6, 0.45), Vector3(1.6, EAVES - 0.3, d), stone)
	s.block(b, Vector3(0.85, EAVES, 0.45), Vector3(w - 0.42, EAVES * 0.5, d), stone)
	s.block(b, Vector3(1.9, 0.22, 0.6), Vector3(-1.3, 2.36, d), ShoreKit.mat("stilt"), Vector3.ZERO, false)
	for sx: float in [-1.0, 1.0]:
		var gab := PackedVector3Array([Vector3(sx * w, EAVES, -d), Vector3(sx * w, EAVES, d), Vector3(sx * w, EAVES + 1.9, 0)])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for off: float in [-0.2, 0.2]:
			for v: int in ([0, 2, 1] if off > 0.0 else [0, 1, 2]):
				st.set_normal(Vector3(signf(off), 0, 0))
				st.add_vertex(gab[v] + Vector3(off, 0, 0))
		if whole or sx < 0.0:
			s.part(b, st.commit(), WorldProps.mat("stone"))
	s.block(b, Vector3(0.9, 2.2, 0.9), Vector3(w - 0.3, EAVES + 1.4, -0.6), stone)
	var tile: ShaderMaterial = WorldProps.mat(["tile_red", "tile_green", "tile_blue", "tile_red"][i])
	var slope: float = atan2(1.9, d)
	var len: float = sqrt(1.9 * 1.9 + d * d) + 0.45
	if whole:
		for sz: float in [-1.0, 1.0]:
			s.block(b, Vector3(HOUSE_W + 0.7, 0.2, len), Vector3(0, EAVES + 0.95 - 0.08, sz * (d * 0.5 + 0.12)), tile, Vector3(sz * slope, 0, 0))
		# somebody's boat went down on top of it
		s.part(b, ShoreKit.hull(2.3, 0.8, 0.7, 0.4), ShoreKit.paint(Color(0.24, 0.46, 0.56), Color(0.80, 0.72, 0.55)), Vector3(0.6, EAVES + 2.35, 0.2), Vector3.ONE, Vector3(0.12, 0.9, 0.35))
	else:
		for k in 4:
			s.part(b, MeshKit.tube(PackedVector3Array([Vector3(-w + 0.6 + k * 1.7, EAVES, -d), Vector3(-w + 0.5 + k * 1.75, EAVES + (1.8 if k < 2 else 0.9), -d * (0.0 if k < 2 else 0.45))]), [0.10, 0.08], 6), ShoreKit.mat("stilt"))
		s.block(b, Vector3(HOUSE_W * 0.55, 0.2, len * 0.8), Vector3(-w * 0.45, EAVES + 0.85, -d * 0.52), tile, Vector3(-slope, 0.03, 0))
	if i != 2:
		return
	# Eben's: the blue door, the table, a stool, a shelf of plates that never fell
	home_y = y + 0.1
	home_door = StaticBody3D.new()
	home_door.position = b.transform * Vector3(-2.02, 0.1, d)
	home_door.rotation.y = b.rotation.y
	home_door.set_meta("nobake", true)
	s.add_child(home_door)
	s.block(home_door, Vector3(1.44, 2.2, 0.14), Vector3(0.72, 1.1, 0), ShoreKit.paint(Color(0.16, 0.42, 0.74)))
	for yy: float in [0.5, 1.7]:
		s.part(home_door, MeshKit.round_box(Vector3(1.3, 0.12, 0.2), 0.03), WorldProps.mat("iron"), Vector3(0.72, yy, 0))
	var wood: ShaderMaterial = ShoreKit.mat("plank")
	s.block(b, Vector3(1.9, 0.12, 1.1), Vector3(1.0, 1.0, -0.9), wood)
	for lx: float in [-0.8, 0.8]:
		for lz: float in [-0.4, 0.4]:
			s.part(b, MeshKit.column([[0.08, 0.06, 0.06], [0.98, 0.05, 0.05]], 6), wood, Vector3(1.0 + lx, 0, -0.9 + lz))
	s.block(b, Vector3(2.0, 0.1, 0.4), Vector3(-1.2, 1.7, -d + 0.42), wood)
	for k2 in 5:
		s.part(b, MeshKit.column([[-0.02, 0.10, 0.10], [0.02, 0.17, 0.17]], 14), ShoreKit.mat("white"), Vector3(-1.95 + k2 * 0.38, 1.94, -d + 0.36), Vector3.ONE, Vector3(PI * 0.5 - 0.15, 0, 0))


## Is this point under Eben's roof, where the air never got out? (area.water_level asks)
func in_home(p: Vector3) -> bool:
	var c: Vector2 = L.HOME
	var q: Vector2 = (Vector2(p.x, p.z) - c).rotated(float(HOUSES[2][1]))
	if absf(q.x) > HOUSE_W * 0.5 - 0.15 or absf(q.y) > HOUSE_D * 0.5 - 0.1:
		return false
	return p.y < home_y + EAVES + 1.8 * (1.0 - absf(q.y) / (HOUSE_D * 0.5)) and p.y > home_y - 1.0


## The drowned orchard: bare trees in rows, that have grown weed instead of leaves.
func _orchard() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var bark := Mats.toon(Color(0.46, 0.38, 0.33), {"outline": 0.012, "grain": 0.35, "grain_scale": 3.0, "moss": Color(0.20, 0.32, 0.18), "moss_amount": 0.5})
	var hang: ShaderMaterial = ShoreKit.weed(Color(0.22, 0.34, 0.14), Color(0.62, 0.66, 0.24), 0.5, 1.0)
	s.waters.append(hang)
	var clumps: Array = []
	for r in 5:
		for k in 5:
			var x: float = L.ORCHARD.x - 11.0 + k * 5.2 + rng.randf_range(-0.9, 0.9) + r * 0.7
			var z: float = L.ORCHARD.y - 11.0 + r * 5.4 + rng.randf_range(-0.9, 0.9)
			if L.road_dist(Vector2(x, z)) < 3.0 or rng.randf() < 0.12:
				continue
			var h: float = rng.randf_range(2.8, 4.2)
			var t := s.solid(s.ground(x, z) - Vector3(0, 0.2, 0))
			var lean := Vector3(rng.randf_range(-0.6, 0.6), h, rng.randf_range(-0.6, 0.6))
			s.part(t, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.2, h * 0.4, 0), lean * Vector3(1, 0.7, 1), lean, 6), [0.30, 0.24, 0.21, 0.19, 0.17, 0.15, 0.12], 7), bark)
			for m in 6:
				var a: float = TAU * m / 6.0 + rng.randf()
				var from: Vector3 = lean * rng.randf_range(0.62, 1.0)
				var to: Vector3 = from + Vector3(sin(a), rng.randf_range(0.3, 0.9), cos(a)) * rng.randf_range(1.0, 1.9)
				s.part(t, MeshKit.tube(MeshKit.bezier(from, from.lerp(to, 0.4) + Vector3(0, -0.15, 0), from.lerp(to, 0.7) + Vector3(0, 0.12, 0), to, 5), [0.085, 0.065, 0.05, 0.04, 0.03, 0.012], 5), bark)
				clumps.append(Transform3D(Basis(Vector3.RIGHT, PI).scaled(Vector3.ONE * rng.randf_range(1.6, 2.6)), t.position + from.lerp(to, rng.randf_range(0.5, 1.0))))
			Outdoor.trunk_collider(t, lean, 0.24)
	s.many(MeshKit.grass_clump(7, 3, 0.5, 0.06, 21), hang, clumps, 70.0)


func _shallows() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	# kelp in the middle depths, eel grass on the sand, reeds in the mud
	var kelp: ShaderMaterial = ShoreKit.weed(Color(0.16, 0.22, 0.08), Color(0.58, 0.56, 0.18), 0.32, 1.0)
	var grass: ShaderMaterial = ShoreKit.weed(Color(0.10, 0.30, 0.18), Color(0.38, 0.66, 0.32), 0.45, 1.0)
	var pink: ShaderMaterial = ShoreKit.weed(Color(0.45, 0.14, 0.24), Color(0.95, 0.48, 0.44), 0.25, 1.0)
	s.waters.append_array([kelp, grass, pink])
	var xk: Array = []
	var xg: Array = []
	var xp: Array = []
	for i in 9000:
		var x: float = rng.randf_range(-122, 122)
		var z: float = rng.randf_range(-122, 122)
		var h: float = s.height_at(x, z)
		if h > -1.2 or L.path(x, z) > 0.2 or s.in_works(Vector2(x, z)):
			continue
		var patch: float = s.noise.get_noise_2d(x * 2.4, z * 2.4)
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		if h < -4.0 and patch > 0.16:
			var tall: float = minf(-h - 0.8, rng.randf_range(2.6, 5.4))
			xk.append(Transform3D(b.scaled(Vector3(2.6, tall / 0.5, 2.6)), Vector3(x, h - 0.05, z)))
		elif patch < -0.10 and h > -6.0:
			xg.append(Transform3D(b.scaled(Vector3(2.0, rng.randf_range(1.6, 3.0), 2.0)), Vector3(x, h - 0.03, z)))
		elif i % 9 == 0:
			xp.append(Transform3D(b.scaled(Vector3(2.4, rng.randf_range(0.9, 1.7), 2.4)), Vector3(x, h - 0.03, z)))
	s.many(MeshKit.grass_clump(5, 4, 0.5, 0.06, 5), kelp, xk, 85.0)
	s.many(MeshKit.grass_clump(8, 2, 0.36, 0.12, 6), grass, xg, 55.0)
	s.many(MeshKit.grass_clump(9, 2, 0.34, 0.12, 7), pink, xp, 55.0)
	# boulders on the bottom
	for i2 in 70:
		var x2: float = rng.randf_range(-118, 118)
		var z2: float = rng.randf_range(-118, 118)
		if s.height_at(x2, z2) < -2.0 and not s.in_works(Vector2(x2, z2)) and L.path(x2, z2) < 0.1:
			s.rock(x2, z2, rng.randf_range(0.6, 2.1))
	# little fish in schools
	var silver := Mats.toon(Color(0.80, 0.90, 0.92), {"outline": 0.0, "emission": Color(0.10, 0.16, 0.18), "rim": 0.0})
	var gold := Mats.toon(Color(1.0, 0.62, 0.22), {"outline": 0.0, "emission": Color(0.22, 0.10, 0.02), "rim": 0.0})
	var body: Mesh = WorldProps.mesh("shore_fish", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0.16), Vector3(0, 0, 0.08), Vector3(0, 0, -0.04), Vector3(0, 0, -0.14)]), [Vector2(0.008, 0.012), Vector2(0.028, 0.055), Vector2(0.024, 0.050), Vector2(0.006, 0.012)], 7), 0, Transform3D.IDENTITY)
		st.append_from(MeshKit.tube(PackedVector3Array([Vector3(0, 0, -0.13), Vector3(0, 0, -0.22)]), [Vector2(0.004, 0.010), Vector2(0.004, 0.065)], 6), 0, Transform3D.IDENTITY)
		return st.commit())
	for e: Array in [[-10.0, -34.0], [14.0, -88.0], [-20.0, -58.0], [-62.0, 34.0], [-14.0, 30.0], [-30.0, 4.0], [66.0, 14.0], [24.0, 4.0], [70.0, -30.0], [6.0, 40.0], [-40.0, 60.0], [24.0, 84.0], [96.0, 20.0], [-6.0, 60.0]]:
		var h3: float = s.height_at(e[0], e[1])
		var shoal := false
		for a0 in 12:
			shoal = shoal or s.height_at(float(e[0]) + sin(a0 * TAU / 12.0) * 3.6, float(e[1]) + cos(a0 * TAU / 12.0) * 3.6) > s.tide - 1.3
		if shoal:
			continue
		var pv := Node3D.new()
		pv.position = Vector3(e[0], lerpf(h3, s.tide, 0.45), e[1])
		add_child(pv)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = body
		mm.instance_count = 26
		for k in 26:
			var a: float = TAU * k / 26.0 * 0.7
			var r: float = 2.6 + rng.randfn() * 0.5
			var b3 := Basis(Vector3.UP, a + PI * 0.5 + rng.randf_range(-0.2, 0.2)).scaled(Vector3.ONE * rng.randf_range(1.0, 1.7))
			mm.set_instance_transform(k, Transform3D(b3, Vector3(sin(a) * r, rng.randfn() * 0.35, cos(a) * r)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = gold if _schools.size() % 3 == 1 else silver
		mmi.visibility_range_end = 60.0
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pv.add_child(mmi)
		_schools.append([pv, rng.randf_range(0.35, 0.6), pv.position.y])


func _reeds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var reed: ShaderMaterial = ShoreKit.weed(Color(0.30, 0.36, 0.14), Color(0.86, 0.76, 0.40), 0.16, 0.0)
	s.waters.append(reed)
	var xf: Array = []
	for i in 5200:
		var a: float = rng.randf() * TAU
		var q: Vector2 = L.REEDS + Vector2(sin(a), cos(a)) * sqrt(rng.randf()) * 30.0
		var h: float = s.height_at(q.x, q.y)
		if h < -0.95 or h > 0.35:
			continue
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(2.2, rng.randf_range(3.4, 5.6), 2.2)), Vector3(q.x, h - 0.05, q.y)))
	s.many(MeshKit.grass_clump(9, 3, 0.5, 0.12, 9), reed, xf, 120.0)


# ---------------------------------------------------------------- the Kettle

## A hollow rock. The only way in is a slot the sea runs in by, half a metre high. Something inside is cheeping.
func _kettle() -> void:
	var c := Vector3(L.KETTLE.x, 0, L.KETTLE.y)
	var shapes: Array = [
		{"at": c + Vector3(0, -1.0, 0), "r": Vector3(9.5, 9.0, 9.0)},
		{"at": c + Vector3(3.0, 4.5, 1.0), "r": Vector3(4.5, 5.0, 4.5), "k": 2.0},
		{"at": c + Vector3(-4.0, 1.5, -2.0), "r": Vector3(5.0, 5.5, 5.0), "k": 2.0},
		{"at": c + Vector3(1.4, 0.9, 0.3), "r": Vector3(5.8, 5.0, 5.4), "floor": 0.35, "cut": true, "rough": 0.3},
		{"at": c + Vector3(1.0, 6.0, 0.5), "r": Vector3(0.9, 5.5, 0.9), "cut": true, "rough": 0.0},
		{"at": c + Vector3(-1.9, 4.0, 0), "r": Vector3(6.3, 5.0, 4.6), "roof": 2.2, "cut": true, "rough": 0.0},
		{"a": c + Vector3(-15, -0.25, 0), "b": c + Vector3(-3, -0.25, 0), "ra": 0.78, "rb": 0.78, "cut": true, "rough": 0.0},
		{"a": c + Vector3(4.0, 1.4, 0.3), "b": c + Vector3(14, 1.4, 0.3), "ra": 1.25, "rb": 1.6, "floor": 0.35, "cut": true, "rough": 0.0},
	]
	var rock: Array[ArrayMesh] = ShoreRock.carve(shapes, AABB(c + Vector3(-13, -10, -13), Vector3(27, 22, 26)), 0.6)
	ShoreRock.body(s, rock, ShoreKit.mat("rock")).name = "Kettle"
	# a flat rock off its west side, for whoever wants to stand and think, and a ledge under the hatch
	ShoreKit.crag(s, c + Vector3(-17.6, 0, 2.6), [[-6.0, 4.4], [-1.5, 3.2], [0.0, 2.8], [0.42, 2.5], [0.46, 1.0]], 41, 0.12, ShoreKit.mat("rock"))
	ShoreKit.crag(s, c + Vector3(11.4, 0, 0.6), [[-6.0, 5.0], [-1.5, 3.6], [0.0, 3.0], [0.30, 2.7], [0.33, 1.0]], 42, 0.3, ShoreKit.mat("rock"))
	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.72, 0.42)
	warm.light_energy = 1.3
	warm.omni_range = 9.0
	warm.position = c + Vector3(3.0, 2.6, -1.6)
	s.add_child(warm)
	kettle_in = c + Vector3(2.4, 0.36, 0.3)


func _throat() -> void:
	var c := Vector3(L.THROAT.x, 0, L.THROAT.y)
	var m := Vector3(L.MOUTH.x, 0, L.MOUTH.y)
	var shapes: Array = [
		{"at": c + Vector3(0, 0, 4), "r": Vector3(27, 15, 17)},
		{"at": c + Vector3(-9, 8, 5), "r": Vector3(13, 14, 11), "k": 4.0},
		{"at": c + Vector3(12, 5, 2), "r": Vector3(12, 12, 11), "k": 4.0},
		{"at": c + Vector3(1, 14, 7), "r": Vector3(8, 9, 7), "k": 4.0},
		{"a": m + Vector3(-9, -4, 2), "b": m + Vector3(-7, 6, 4), "ra": 4.5, "rb": 3.0, "k": 2.5},
		{"a": m + Vector3(10, -4, 2), "b": m + Vector3(8, 5, 4), "ra": 4.5, "rb": 2.6, "k": 2.5},
		{"a": m + Vector3(0, 1.0, -9), "b": m + Vector3(0, 1.6, 12), "ra": 5.6, "rb": 4.0, "cut": true, "rough": 0.7},
		{"a": m + Vector3(0, -2.6, -9), "b": m + Vector3(0, -2.0, 12), "ra": 4.6, "rb": 3.4, "cut": true, "rough": 0.5},
	]
	var rock: Array[ArrayMesh] = ShoreRock.carve(shapes, AABB(c + Vector3(-32, -9, -26), Vector3(64, 38, 52)), 1.35)
	ShoreRock.body(s, rock, ShoreKit.mat("throat")).name = "Throat"
	# the dark at the back of it
	var dark := s.solid(m + Vector3(0, 0, 11.0))
	s.part(dark, MeshKit.column([[-7.0, 7.0, 1.2], [8.0, 7.0, 1.2]], 14), ShoreKit.mat("black"))
	WorldProps.collider(dark, Vector3(12, 14, 1.4), Vector3.ZERO)


# ---------------------------------------------------------------- the wreck of the Prudence

func _wreck() -> void:
	var c: Vector2 = L.WRECK
	var y: float = -1.2
	s._works.append([c, 9.0])
	ShoreKit.crag(s, Vector3(c.x, 0, c.y), [[-9.0, 9.0], [-3.0, 7.0], [-1.8, 5.8], [y - 0.5, 4.8], [y - 0.4, 2.0]], 88, 0.7, ShoreKit.mat("rock"), Vector2(0.8, 1.3))
	wreck = Broken.new("sh_prudence")
	wreck.position = Vector3(c.x, y, c.y)
	wreck.rotation.y = 0.5
	wreck.centre = Vector3(0, 3.4, 0)
	wreck.reach = 17.0
	var red: ShaderMaterial = ShoreKit.paint(Color(0.62, 0.20, 0.16), Color(0.86, 0.72, 0.48))
	var deck: ShaderMaterial = ShoreKit.mat("plank")
	var put := func(p: Node3D, mesh: Mesh, mat: Material, at: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> void:
		WorldProps.part(p, mesh, mat, at, Vector3.ONE, rot)
	var w: StaticBody3D = wreck.whole
	put.call(w, ShoreKit.hull(8.0, 2.7, 3.2, 1.3, 0.7, 26, 8), red, Vector3(0, 3.6, 0))
	for sg: float in [-1.0, 1.0]:
		var line: PackedVector3Array = ShoreKit.rail(8.0, 2.75, 1.3, sg, 0.7)
		put.call(w, MeshKit.tube(line, ShoreKit.even(line.size(), 0.11), 6), ShoreKit.mat("tar"), Vector3(0, 3.65, 0))
	var pts := PackedVector3Array()
	for k in 13:
		var t: float = -0.94 + 1.80 * k / 12.0
		var b: float = 2.6 * ShoreKit.beam(t, 0.7)
		put.call(w, MeshKit.round_box(Vector3(b * 2.0, 0.12, 1.18), 0.03, 0.02, k), deck, Vector3(0, 2.75, t * 8.0))
		for sg2: float in [-1.0, 1.0]:
			pts.append(Vector3(sg2 * b, 2.81, t * 8.0))
			pts.append(Vector3(sg2 * b * 0.5, -0.4, t * 7.0))
	var cs := CollisionShape3D.new()
	var cv := ConvexPolygonShape3D.new()
	cv.points = pts
	cs.shape = cv
	w.add_child(cs)
	put.call(w, MeshKit.tube(PackedVector3Array([Vector3(0, 0.4, 1.4), Vector3(0, 9.0, 1.2), Vector3(0, 13.0, 1.0)]), [0.20, 0.16, 0.09], 8), deck)
	WorldProps.cyl(w, 0.2, 12.0, Vector3(0, 0.6, 1.3))
	put.call(w, MeshKit.tube(PackedVector3Array([Vector3(-3.4, 8.2, 1.3), Vector3(0, 8.6, 1.3), Vector3(3.4, 8.2, 1.3)]), [0.07, 0.11, 0.07], 7), deck)
	# a gangway down to the water on the near side, and a cabin aft with a flat top
	put.call(w, MeshKit.round_box(Vector3(7.6, 0.14, 1.3), 0.04, 0.02, 3), deck, Vector3(5.88, 1.08, 0.4), Vector3(0, 0, -0.49))
	WorldProps.collider(w, Vector3(7.6, 0.16, 1.3), Vector3(5.88, 1.08, 0.4), Vector3(0, 0, -0.49))
	put.call(w, MeshKit.round_box(Vector3(3.4, 1.7, 2.6), 0.15, 0.05, 4), ShoreKit.paint(Color(0.88, 0.80, 0.62)), Vector3(0, 3.65, -5.2))
	WorldProps.collider(w, Vector3(3.4, 1.7, 2.6), Vector3(0, 3.65, -5.2))
	# what is left: ribs, a keel, half a side of planking
	var r: StaticBody3D = wreck.ruin
	put.call(r, MeshKit.tube(PackedVector3Array([Vector3(0, 0.35, -7.0), Vector3(0, 0.2, 0), Vector3(0, 0.5, 6.6), Vector3(0, 3.0, 8.0)]), [0.2, 0.22, 0.2, 0.12], 7), ShoreKit.mat("stilt"))
	for k2 in 8:
		for sg3: float in [-1.0, 1.0]:
			var z: float = -5.6 + k2 * 1.6
			var h: float = 1.3 + 1.7 * absf(sin(k2 * 2.1 + sg3))
			var bb: float = 2.4 * ShoreKit.beam(z / 8.0, 0.7)
			put.call(r, MeshKit.tube(MeshKit.bezier(Vector3(0, 0.3, z), Vector3(sg3 * bb * 0.8, 0.4, z), Vector3(sg3 * bb, h * 0.6, z), Vector3(sg3 * bb * 1.04, h, z), 6), [0.11, 0.11, 0.10, 0.10, 0.09, 0.08, 0.05], 6), ShoreKit.mat("stilt"))
	WorldProps.collider(r, Vector3(0.6, 0.6, 13.0), Vector3(0, 0.2, 0))
	s.add_child(wreck)
	var c2 := WorldCache.new("sh_prudence", true, 0, "On the cabin roof of the Prudence, where nobody has stood since she went down: a coffer, dry as a biscuit.")
	c2.position = wreck.transform * Vector3(0, 4.52, -5.2)
	c2.rotation.y = wreck.rotation.y
	c2.set_meta("prudence", true)
	s.add_child(c2)
	s.prudence = c2
	_cabin(false)
	wreck.mended.connect(_cabin)


## The coffer is only there while there is a cabin roof for it to stand on.
func _cabin(on: bool) -> void:
	s.prudence.visible = on
	s.prudence.collision_layer = 1 if on else 0
	if s.prudence._inter != null:
		s.prudence._inter.enabled = on and not GameState.flag("cache_sh_prudence")


# ---------------------------------------------------------------- the frame

func _flying() -> void:
	_gull_mat = ShaderMaterial.new()
	_gull_mat.shader = load("res://shaders/shore_gull.gdshader")
	s.waters.append(_gull_mat)
	var gull: Mesh = FoeKit.shape("shore_gull", func() -> Array:
		var w := Color(0.97, 0.96, 0.93)
		var g := Color(0.62, 0.66, 0.70)
		return [FoeKit.lump(Vector3.ZERO, Vector3(0.09, 0.08, 0.30), w), FoeKit.stick(Vector3(0, 0.01, 0.28), Vector3(0, -0.01, 0.42), 0.03, 0.008, Color(0.95, 0.66, 0.20)),
			FoeKit.blade(Vector3(0, 0, -0.22), Vector3(0, 0, -0.46), 0.10, w, w),
			FoeKit.blade(Vector3(0.05, 0.03, 0.05), Vector3(1.0, 0.0, -0.16), 0.13, g, Color(0.15, 0.15, 0.17), Vector3(0, 0, 0.08), Vector3.BACK, 0.012, 0.3),
			FoeKit.blade(Vector3(-0.05, 0.03, 0.05), Vector3(-1.0, 0.0, -0.16), 0.13, g, Color(0.15, 0.15, 0.17), Vector3(0, 0, 0.08), Vector3.BACK, 0.012, 0.3)], 0.05)
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	for e: Array in [[Vector3(L.GANNET.x, 27, L.GANNET.y), 17.0, 14], [Vector3(6, 15, -70), 16.0, 7], [Vector3(L.LAMP.x, 22, L.LAMP.y), 13.0, 5], [Vector3(L.THROAT.x, 24, L.THROAT.y), 16.0, 6], [Vector3(0, 19, 10), 24.0, 6]]:
		var pv := Node3D.new()
		pv.position = e[0]
		add_child(pv)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = gull
		mm.instance_count = e[2]
		for k in int(e[2]):
			var a: float = rng.randf() * TAU
			var r: float = float(e[1]) * rng.randf_range(0.55, 1.25)
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis(Vector3.BACK, -0.25), Vector3(sin(a) * r, rng.randf_range(-3.5, 4.5), cos(a) * r)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _gull_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pv.add_child(mmi)
		_gulls.append([pv, rng.randf_range(0.22, 0.34)])


func _process(delta: float) -> void:
	_t += delta
	var ember := get_tree().get_first_node_in_group("player") as Node3D
	var night: bool = GameState.daylight() < 0.35
	for g: Array in _gulls:
		(g[0] as Node3D).rotation.y += delta * float(g[1])
		(g[0] as Node3D).visible = not night
	for f: Array in _schools:
		var p: Node3D = f[0]
		p.rotation.y += delta * float(f[1])
		p.position.y = float(f[2]) + sin(_t * 0.4 + p.position.x) * 0.4
	if beam.has_meta("on"):
		beam.visible = bool(beam.get_meta("on")) and GameState.daylight() < 0.5
		beam.rotation.y += delta * 0.45
	if ember == null:
		return
	var ep: Vector3 = ember.global_position
	if ep.distance_squared_to(head) > 5600.0:
		return
	for b: Array in birds:
		var n: Node3D = b[0]
		var at: Vector3 = b[1]
		b[3] = float(b[3]) + delta
		var wings := n.get_child(1) as Node3D
		match str(b[2]):
			"sit":
				n.rotation.y = float(b[4]) + sin(float(b[3]) * 0.5) * 0.5 * float(sin(float(b[3]) * 0.23) > 0.3)
				(n.get_child(0) as Node3D).rotation.x = maxf(0.0, sin(float(b[3]) * 2.1)) * 0.10
				if ep.distance_squared_to(at) < 5.0:
					b[2] = "up"
					b[3] = 0.0
					Sfx.play("cluck", -14.0, randf_range(0.6, 0.8))
					wings.visible = true
			"up":
				var k: float = float(b[3])
				var a: float = atan2(at.x - head.x, at.z - head.z) + k * 0.5
				var out: Vector3 = Vector3(sin(a), 0, cos(a)) * (Vector2(at.x - head.x, at.z - head.z).length() + minf(k * 5.0, 9.0))
				var was: Vector3 = n.position
				n.position = Vector3(head.x + out.x, at.y + minf(k * 2.2, 4.0) + sin(k * 1.4) * 0.4, head.z + out.z)
				var d: Vector3 = n.position - was
				n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z), 0.15)
				for i in 2:
					(wings.get_child(i) as Node3D).rotation.z = (sin(k * 11.0) * 0.55 + 0.1) * (1.0 if i == 1 else -1.0)
				if k > 7.0 and ep.distance_squared_to(at) > 30.0:
					b[2] = "back"
					b[3] = 0.0
			"back":
				var k2: float = clampf(float(b[3]) / 2.2, 0.0, 1.0)
				n.position = n.position.lerp(at, k2 * k2 * 0.3)
				for i2 in 2:
					(wings.get_child(i2) as Node3D).rotation.z = sin(float(b[3]) * 13.0) * 0.6 * (1.0 if i2 == 1 else -1.0)
				if k2 >= 1.0:
					n.position = at
					wings.visible = false
					b[2] = "sit"
