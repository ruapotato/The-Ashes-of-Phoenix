class_name WorldVeg
extends Node3D
## What grows on Sunreach Field, at the scale of a country rather than a garden.
##
## TREES are not nodes: every tree in a 65 m cell is one instance in a handful of MultiMeshes (trunks, crowns of
## leaves (Foliage), pines, dead trees), with fewer and bigger leaves beyond LEAFY metres and a single lump beyond NEAR.
## Each cell has one body (Grove) holding a trunk (and crown) collider per tree, so they are as solid as the
## hand-placed ones, and can be felled like them. Where they grow comes from FieldLand.wood_at: thick in the Eaves of Nestwood, copses in
## the open country, charred trunks on the Cinder Slopes.
##
## GRASS and FLOWERS exist only near Ember: 16 m cells are worked out on worker threads as she comes within
## reach and dropped behind her, so the field can be a kilometre wide and still carry the same sward.

const TREE_CELL := 65.0
const LEAFY := 95.0                  # every leaf inside this (to the cell's middle); fewer and bigger ones out to NEAR
const NEAR := 170.0                  # whole trees inside this; a single ragged lump beyond
const GRASS_CELL := 16.0
const ROCK_CELL := 145.0
const GRASS_R := 74.0
const PER_M2 := 5.6
const KIND_LEAF := 0
const KIND_PINE := 1
const KIND_DEAD := 2

var f: Field
var tree_xz := PackedVector2Array()  # every batched tree, for tests and for anything that wants to stand clear
var tree_kind := PackedByteArray()
var grass_cells: Dictionary = {}     # Vector2i -> Node3D
var _pending: Dictionary = {}        # Vector2i -> task id
var _done: Dictionary = {}           # Vector2i -> result, written by workers
var _lock := Mutex.new()
var _mats: Array[ShaderMaterial] = []
var _flower_mat: StandardMaterial3D
var _clump: ArrayMesh
var _reed: ArrayMesh
var _petal: ArrayMesh
var _tick := 0.0
var _last := Vector3(1e9, 0, 0)
var _crowns: Dictionary = {}         # tree cell -> [[MultiMesh, index, Transform3D as built, phase, how far it leans], ...]
var _near: Array = []                # the crowns near enough to her to be worth rocking
var _near_t := 0.0
var _t := 0.0
var _flip := false

static var _m: Dictionary = {}       # shared meshes and materials


func _init(field: Field) -> void:
	f = field
	name = "Veg"
	_shared()
	_build_rocks()
	_build_trees()
	_grass_setup()


# ---------------------------------------------------------------- shared meshes

static func _blob(seed_: int, segs: int, rings: int, lump: float = 0.17, flat: float = 0.35) -> ArrayMesh:
	var nz := FastNoiseLite.new()
	nz.seed = seed_
	nz.frequency = 1.0
	nz.fractal_octaves = 2
	var src := SphereMesh.new()
	src.radius = 1.0
	src.height = 2.0
	src.radial_segments = segs
	src.rings = rings
	var arr: Array = src.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var v: Vector3 = verts[i].normalized()
		v *= 1.0 + nz.get_noise_3dv(v) * lump * 2.0
		if v.y < 0.0:
			v.y *= 1.0 - flat
		verts[i] = v
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	for i in uvs.size():
		uvs[i] = Vector2(uvs[i].x, clampf(0.5 - verts[i].y * 0.5, 0.0, 1.0))
	return MeshKit.build(verts, uvs, arr[Mesh.ARRAY_INDEX])


func _shared() -> void:
	if not _m.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	# three crowns, each five lumps of leaves like Outdoor.tree() builds; a crown of the fen that hangs like a willow;
	# and the same shapes again with fewer, bigger leaves for what stands further off
	for v in 3:
		var at: Array[Transform3D] = []
		for k in 5:
			var r: float = rng.randf_range(0.9, 1.5)
			var p := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.8), rng.randf_range(-1, 1)) * (0.0 if k == 0 else 1.0) + Vector3(0, 0.4, 0)
			at.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, r * 0.8, r)), p))
		_m["crown%d" % v] = Foliage.crown(at, 40 + v * 10, Foliage.BROAD, 0.26, 230)
		_m["lobed%d" % v] = Foliage.crown(at, 40 + v * 10, Foliage.LOBED, 0.26, 230)
		_m["mid%d" % v] = Foliage.crown(at, 40 + v * 10, Foliage.KITE, 0.50, 46)
	var hang: Array[Transform3D] = [Transform3D(Basis.from_scale(Vector3(1.7, 1.25, 1.7)), Vector3(0, 0.6, 0)), Transform3D(Basis.from_scale(Vector3(1.2, 1.0, 1.2)), Vector3(0.6, 1.1, 0.3))]
	_m["willow"] = Foliage.crown(hang, 90, Foliage.WILLOW, 0.24, 330)
	_m["far_crown"] = Foliage.clump(47, Foliage.KITE, 0.55, 40, 0.14)
	var bole := MeshKit.bezier(Vector3.ZERO, Vector3(0, 0.4, 0), Vector3(0.05, 0.7, 0.03), Vector3(0.1, 1.0, 0.06), 5)
	bole.insert(0, Vector3(0, -0.22, 0))          # on down into the ground: no slope shows its foot
	_m["trunk"] = MeshKit.tube(bole, [1.35, 1.25, 0.92, 0.8, 0.68, 0.55, 0.42], 6)
	_m["pine"] = Foliage.pine(3, 0.21, 0.24, 8, 0.21)
	_m["mid_pine"] = Foliage.pine(3, 0.21, 0.24, 7, 0.21, true)
	_m["far_pine"] = MeshKit.column([[0.24, 0.95, 0.95], [1.1, 0.02, 0.02]], 6, true, true)
	var dead := SurfaceTool.new()
	dead.begin(Mesh.PRIMITIVE_TRIANGLES)
	dead.append_from(MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.05, 0.4, 0), Vector3(-0.08, 0.7, 0.05), Vector3(0.06, 1.0, -0.04), 5), [0.13, 0.10, 0.085, 0.07, 0.05, 0.02], 6), 0, Transform3D.IDENTITY)
	for k in 3:
		var a: float = k * 2.2 + 0.4
		var from := Vector3(0, 0.45 + k * 0.16, 0)
		var out := Vector3(cos(a), 0.0, sin(a))
		dead.append_from(MeshKit.tube(MeshKit.bezier(from, from + out * 0.12 + Vector3(0, 0.06, 0), from + out * 0.24 + Vector3(0, 0.16, 0), from + out * 0.3 + Vector3(0, 0.34, 0), 4), [0.05, 0.04, 0.03, 0.02, 0.008], 5), 0, Transform3D.IDENTITY)
	_m["dead"] = dead.commit()
	_m["leaf_mat"] = Foliage.mat(Color.WHITE)
	_m["far_mat"] = _m["leaf_mat"]
	_m["dead_mat"] = Mats.toon(Color(0.19, 0.15, 0.14), {"color2": Color(0.30, 0.24, 0.22), "gradient": 1.0, "outline": 0.02, "grain": 0.4, "grain_scale": 3.0})


# ---------------------------------------------------------------- boulders

## Boulders: thickest on the burnt slopes, under the Windscar and on the moor. The rocks of Stones, each lying in the slope it is
## on, drawn as a few MultiMeshes a square of country and held by one body there. No square has more than four kinds, and its
## neighbours have others.
func _build_rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5757
	var squares: Dictionary = {}        # Vector2i -> [body, {kind: [Transform3D]}]
	var placed := 0
	var tries := 0
	while placed < 620 and tries < 30000:
		tries += 1
		var x: float = rng.randf_range(-470.0, 400.0)
		var z: float = rng.randf_range(-390.0, 470.0)
		if not f.growable(x, z) or FieldLand.path(x, z) > 0.05 or FieldLand.slope(x, z) > 0.9:
			continue
		var scorch: float = FieldLand.scorch_at(x, z)
		var stony: float = 0.14 + scorch * 0.8 + smoothstep(-110.0, -200.0, z) * 0.3 + (0.6 if x - z > 500.0 and x > 150.0 else 0.0)
		if rng.randf() > stony:
			continue
		var s: float = rng.randf_range(0.4, 1.8) * (1.0 + scorch * 0.7)
		var got: Array = Stones.choose(f, x, z, s, rng)
		if got.is_empty():
			continue
		placed += 1
		var key := Vector2i(int(floor(x / ROCK_CELL)), int(floor(z / ROCK_CELL)))
		if not squares.has(key):
			var body := StaticBody3D.new()
			body.set_meta("nobake", true)
			add_child(body)
			squares[key] = [body, {}]
		var kinds: Dictionary = squares[key][1]
		if not kinds.has(got[0]):
			kinds[got[0]] = []
		(kinds[got[0]] as Array).append(got[1])
		Stones.colliders(squares[key][0], got[0], got[1])
	for key2: Vector2i in squares:
		var mid := Vector3((key2.x + 0.5) * ROCK_CELL, 0.0, (key2.y + 0.5) * ROCK_CELL)
		mid.y = FieldLand.height(mid.x, mid.z)
		for k: int in squares[key2][1]:
			var list: Array = []
			for xf: Transform3D in squares[key2][1][k]:
				list.append(Transform3D(xf.basis, xf.origin - mid))
			_batch(Stones.mesh(k), f._rock_mat, list, mid, 0.0, 420.0, false)


# ---------------------------------------------------------------- trees

## The chance that a tree stands in one 5.5 m square of ground, and what sort it is: [chance, kind].
static func tree_chance(x: float, z: float) -> Vector2:
	var scorch: float = FieldLand.scorch_at(x, z)
	var keep_d: float = Vector2(x - FieldLand.KEEP.x, z - FieldLand.KEEP.y).length()
	if scorch > 0.35:
		return Vector2(0.03 * scorch, KIND_DEAD)
	if keep_d < 95.0:
		return Vector2(0.05, KIND_DEAD)
	var w: float = FieldLand.wood_at(x, z)
	var p: float = 0.017 + w * w * 0.78
	if FieldLand.fen_at(x, z) > 0.4:
		p = 0.02
	return Vector2(p, KIND_LEAF)


## What the ground is like there (Axe asks where a felled tree comes to rest).
func height_at(x: float, z: float) -> float:
	return FieldLand.height(x, z)


func _build_trees() -> void:
	var cells: int = int(FieldLand.SIZE / TREE_CELL)
	var leaf_cols: Array[Color] = f.leaf_palette()
	var per: int = 12
	var step: float = TREE_CELL / per
	# the crowns: three shapes with oval leaves, the same three with pointed ones, and the willow of the fen
	var near_mesh: Array = [_m["crown0"], _m["crown1"], _m["crown2"], _m["lobed0"], _m["lobed1"], _m["lobed2"], _m["willow"]]
	var mid_mesh: Array = [_m["mid0"], _m["mid1"], _m["mid2"], _m["mid0"], _m["mid1"], _m["mid2"], _m["willow"]]
	var bole := MeshKit.bezier(Vector3.ZERO, Vector3(0, 0.4, 0), Vector3(0.05, 0.7, 0.03), Vector3(0.1, 1.0, 0.06), 5)
	for cj in cells:
		for ci in cells:
			var rng := RandomNumberGenerator.new()
			rng.seed = ci * 7919 + cj * 104729 + 3
			var x0: float = ci * TREE_CELL - FieldLand.HALF
			var z0: float = cj * TREE_CELL - FieldLand.HALF
			var origin := Vector3(x0 + TREE_CELL * 0.5, 0.0, z0 + TREE_CELL * 0.5)
			origin.y = FieldLand.height(origin.x, origin.z)
			var trunks: Array = []                  # Transform3D
			var crowns: Array = [[], [], [], [], [], [], []]        # per shape: [Transform3D, Color]
			var far: Array = []
			var pines: Array = []
			var deads: Array = []
			var sway: Array = []                    # [which batch (0..6 crown, 7 pine), index in it, transform, phase, amount]
			var body: Grove = null
			var drawn: Array = []                   # per tree: [[which list, index], ...], matched to the MultiMeshes at the end
			for b in per:
				for a in per:
					var x: float = x0 + (a + rng.randf()) * step
					var z: float = z0 + (b + rng.randf()) * step
					var roll: float = rng.randf()
					var ch: Vector2 = tree_chance(x, z)
					if roll > ch.x:
						continue
					var h0: float = FieldLand.height(x, z)
					if h0 < 0.35 or FieldLand.path(x, z) > 0.05 or FieldLand.slope(x, z) > 0.8 or not f.growable(x, z):
						continue
					var kind: int = int(ch.y)
					var w: float = FieldLand.wood_at(x, z)
					var deep: bool = w > 0.75
					if kind == KIND_LEAF and deep and rng.randf() < 0.5:
						kind = KIND_PINE
					var s: float = rng.randf_range(0.8, 1.5)
					if deep:
						s = rng.randf_range(1.3, 2.5)
					var at := Vector3(x, h0 - 0.15, z) - origin
					var yaw: float = rng.randf() * TAU
					var turned := Basis(Vector3.UP, yaw)
					tree_xz.append(Vector2(x, z))
					tree_kind.append(kind)
					if body == null:
						body = Grove.new()
						body.position = origin
						add_child(body)
					var foot := Transform3D(turned, at + origin)
					var blows: int = 6 + int(yaw * 7.0) % 3
					if kind == KIND_DEAD:
						var hd: float = rng.randf_range(3.0, 6.5)
						var dx := Transform3D(turned.scaled(Vector3(hd * 0.55, hd, hd * 0.55)), at)
						var td: Grove.Stem = body.add(foot, PackedVector3Array([Vector3(0, -0.3, 0), Vector3.ZERO, Vector3(0.01, 0.4, 0) * hd, Vector3(0, hd, 0)]), [0.08 * hd, 0.072 * hd, 0.055 * hd, 0.01 * hd], null, blows)
						td.top = [[_m["dead"], Transform3D(dx.basis, dx.origin + origin), _m["dead_mat"]]]
						drawn.append([["dead", deads.size()]])
						deads.append(dx)
						td.shapes.append(_cyl(body, at, 0.09 * hd, hd * 0.8))
						continue
					var hgt: float = rng.randf_range(2.6, 4.2) * s
					var rad: float = 0.27 * s
					var tall: float = hgt
					var col := Color.WHITE
					if kind == KIND_PINE:
						tall = rng.randf_range(5.0, 7.4) * s
						col = Color(0.13, 0.33, 0.22).lerp(Color(0.22, 0.42, 0.20), rng.randf())
						hgt = tall * 0.5
					# (the leaf colour by country is chosen below, after the trunk)
					var line := PackedVector3Array([Vector3(0, -0.4, 0)])
					var thick: Array = [1.25 * rad]
					for k in bole.size():
						line.append(Vector3(bole[k].x * rad, bole[k].y * hgt, bole[k].z * rad))
						thick.append(float([1.25, 0.92, 0.8, 0.68, 0.55, 0.42][k]) * rad)
					if kind == KIND_PINE:
						line.append(Vector3(0, tall, 0))
						thick.append(0.03)
					var t: Grove.Stem = body.add(foot, line, thick, null, blows + (1 if s > 1.8 else 0))
					var mine: Array = [["trunk", trunks.size()]]
					trunks.append(Transform3D(turned.scaled(Vector3(rad, hgt, rad)), at))
					if kind == KIND_PINE:
						var px := Transform3D(turned.scaled(Vector3(tall * 0.21, tall, tall * 0.21)), at)
						t.sway = [7, pines.size(), px, x * 0.13 + z * 0.09, 0.35]
						sway.append(t.sway)
						mine.append_array([["pine", pines.size()], ["mid_pine", pines.size()], ["far_pine", pines.size()]])
						pines.append([px, col.srgb_to_linear()])
						t.leaf = _own_leaf(col)
						t.top = [[_m["pine"], Transform3D(px.basis, px.origin + origin), null]]
						t.shapes.append(_cyl(body, at, rad * 1.1, tall * 0.6))
						drawn.append(mine)
						continue
					# leaf colour by country: ember-orange through the Eaves, gold on the downs, willow-pale in the fen
					var shape: int = -1
					col = leaf_cols[rng.randi() % leaf_cols.size()]
					if deep:
						col = [Color(0.20, 0.44, 0.18), Color(0.26, 0.50, 0.20), Color(0.16, 0.38, 0.20), Color(0.86, 0.42, 0.10), Color(0.30, 0.52, 0.16)][rng.randi() % 5]
					elif FieldLand.fen_at(x, z) > 0.4:
						col = Color(0.50, 0.62, 0.34)
						shape = 6
					elif x < -130.0 and z > 60.0:
						col = [Color(0.62, 0.64, 0.22), Color(0.80, 0.62, 0.16), Color(0.44, 0.58, 0.20)][rng.randi() % 3]
					elif x < -150.0 and z < -120.0:
						col = [Color(0.36, 0.42, 0.20), Color(0.44, 0.40, 0.18)][rng.randi() % 2]
					var top: Vector3 = at + turned * Vector3(0.1 * rad, hgt, 0.06 * rad)
					var which: int = rng.randi() % 3
					if shape < 0:
						shape = which + (3 if col.r > col.g * 1.7 else 0)
					var cx := Transform3D(turned.scaled(Vector3(s, s, s)), top)
					t.sway = [shape, crowns[shape].size(), cx, x * 0.13 + z * 0.09, 1.0]
					sway.append(t.sway)
					mine.append_array([["c%d" % shape, crowns[shape].size()], ["m%d" % shape, crowns[shape].size()], ["far", far.size()]])
					crowns[shape].append([cx, col.srgb_to_linear()])
					far.append([Transform3D(turned.scaled(Vector3(s * 2.1, s * 1.5, s * 2.1)), top + Vector3(0, 0.55 * s, 0)), col.srgb_to_linear()])
					t.leaf = _own_leaf(col)
					t.top = [[near_mesh[shape], Transform3D(cx.basis, cx.origin + origin), null]]
					t.shapes.append(_cyl(body, at, rad * 1.05, hgt))
					var cs := CollisionShape3D.new()
					var sph := SphereShape3D.new()
					sph.radius = 1.45 * s
					cs.shape = sph
					cs.position = top + Vector3(0, 0.6 * s, 0)
					body.add_child(cs)
					t.shapes.append(cs)
					drawn.append(mine)
			if body == null:
				continue
			var mms: Dictionary = {}
			mms["trunk"] = _batch(_m["trunk"], f._trunk_mat, trunks, origin, 0.0, NEAR, false)
			for v in 7:
				mms["c%d" % v] = _batch(near_mesh[v], _m["leaf_mat"], crowns[v], origin, 0.0, LEAFY, true)
				mms["m%d" % v] = _batch(mid_mesh[v], _m["leaf_mat"], crowns[v], origin, LEAFY, NEAR, true)
			mms["pine"] = _batch(_m["pine"], _m["leaf_mat"], pines, origin, 0.0, LEAFY, true)
			mms["mid_pine"] = _batch(_m["mid_pine"], _m["leaf_mat"], pines, origin, LEAFY, NEAR, true)
			mms["far"] = _batch(_m["far_crown"], _m["far_mat"], far, origin, NEAR, 0.0, true)
			mms["far_pine"] = _batch(_m["far_pine"], _m["far_mat"], pines, origin, NEAR, 0.0, true)
			mms["dead"] = _batch(_m["dead"], _m["dead_mat"], deads, origin, 0.0, 0.0, false)
			for e: Array in sway:
				e[0] = mms["pine"] if int(e[0]) == 7 else mms["c%d" % int(e[0])]
			_crowns[Vector2i(ci, cj)] = [origin, sway]
			for k in drawn.size():
				for e2: Array in drawn[k]:
					body.trees[k].drawn.append([mms[e2[0]], e2[1]])


## The leaves of one colour as a material of their own: a felled tree is no longer an instance.
func _own_leaf(c: Color) -> ShaderMaterial:
	var key := "leaf_%s" % c.to_html(false)
	if not _m.has(key):
		_m[key] = Foliage.mat(c)
	return _m[key]


func _cyl(body: StaticBody3D, at: Vector3, radius: float, height: float) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	cs.shape = sh
	cs.position = at + Vector3(0, height * 0.5, 0)
	body.add_child(cs)
	return cs


## One MultiMesh for a cell, drawn between `lo` and `hi` metres from its middle (hi 0: however far). What is never seen close to
## casts no shadow.
func _batch(mesh: Mesh, mat: Material, items: Array, origin: Vector3, lo: float, hi: float, coloured: bool) -> MultiMesh:
	if items.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = coloured
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		if coloured:
			mm.set_instance_transform(i, items[i][0])
			mm.set_instance_color(i, items[i][1])
		else:
			mm.set_instance_transform(i, items[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.position = origin
	if hi > 0.0:
		mmi.visibility_range_end = hi
		mmi.visibility_range_end_margin = 8.0
	if lo > 0.0:
		mmi.visibility_range_begin = lo
		mmi.visibility_range_begin_margin = 8.0
	if lo >= NEAR:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mm


## The wind in the crowns near her: the same rocking Outdoor gives its hand-built trees, done by moving
## instances. Which crowns are near is worked out now and then; they are moved every other frame.
func _wind(delta: float, at: Vector3) -> void:
	_t += delta
	_near_t -= delta
	if _near_t <= 0.0:
		_near_t = 0.8
		_near.clear()
		var c := Vector2i(int(floor((at.x + FieldLand.HALF) / TREE_CELL)), int(floor((at.z + FieldLand.HALF) / TREE_CELL)))
		for dj in range(-1, 2):
			for di in range(-1, 2):
				var cell: Variant = _crowns.get(c + Vector2i(di, dj))
				if cell == null:
					continue
				var origin: Vector3 = cell[0]
				for e: Array in cell[1]:
					var p: Vector3 = (e[2] as Transform3D).origin + origin
					var dx: float = p.x - at.x
					var dz: float = p.z - at.z
					if dx * dx + dz * dz < 2100.0:
						_near.append(e)
	_flip = not _flip
	if not _flip:
		return
	var gust: float = 0.6 + 0.4 * sin(_t * 0.23)
	for e2: Array in _near:
		var xf: Transform3D = e2[2]
		var ph: float = e2[3]
		var k: float = float(e2[4]) * gust
		(e2[0] as MultiMesh).set_instance_transform(int(e2[1]), Transform3D(Basis.from_euler(Vector3(sin(_t * 1.1 + ph) * 0.035 * k, 0, sin(_t * 0.8 + ph * 1.7) * 0.05 * k + 0.02 * k)) * xf.basis, xf.origin))


func swaying() -> int:
	return _near.size()


func swaying_now(i: int) -> Transform3D:
	if i >= _near.size():
		return Transform3D.IDENTITY
	return (_near[i][0] as MultiMesh).get_instance_transform(int(_near[i][1]))


# ---------------------------------------------------------------- grass and flowers

func _grass_setup() -> void:
	_clump = MeshKit.grass_clump(12, 2, 0.50, 0.27, 1234, 2.1)       # broad, open tufts: seen from a camera five metres back, thin ones vanish
	_reed = MeshKit.grass_clump(7, 3, 1.25, 0.16, 99)
	var sh: Shader = load("res://shaders/grass.gdshader")
	# 0 meadow, 1 downs, 2 moor, 3 wood, 4 fen (reeds), 5 ash, 6 wheat
	var looks: Array = [
		{},
		{"tip_color": Color(0.74, 0.76, 0.30), "root_color": Color(0.30, 0.38, 0.12), "dry_amount": 0.8, "dry_patch_cover": 0.55},
		{"tip_color": Color(0.50, 0.54, 0.30), "root_color": Color(0.20, 0.26, 0.12), "dry_color": Color(0.62, 0.40, 0.52), "dry_amount": 0.75, "dry_patch_cover": 0.4},
		{"tip_color": Color(0.36, 0.56, 0.22), "root_color": Color(0.10, 0.24, 0.08), "dry_amount": 0.2},
		{"tip_color": Color(0.56, 0.66, 0.30), "root_color": Color(0.16, 0.30, 0.12), "dry_color": Color(0.70, 0.62, 0.36), "dry_amount": 0.6, "wind_strength": 0.3},
		{"tip_color": Color(0.46, 0.40, 0.34), "root_color": Color(0.16, 0.13, 0.12), "dry_color": Color(0.60, 0.50, 0.40), "dry_amount": 0.7},
		{"tip_color": Color(0.92, 0.78, 0.32), "root_color": Color(0.58, 0.46, 0.16), "dry_color": Color(0.96, 0.84, 0.40), "dry_amount": 0.6, "wind_strength": 0.34},
	]
	for look: Dictionary in looks:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("fade_start", 50.0)
		m.set_shader_parameter("fade_end", 74.0)
		for k: String in look:
			m.set_shader_parameter(k, look[k])
		_mats.append(m)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		var a0: float = TAU * k / 6.0
		var a1: float = TAU * (k + 0.5) / 6.0
		var a2: float = TAU * (k + 1.0) / 6.0
		for v: Vector3 in [Vector3(0, 0.30, 0), Vector3(cos(a0) * 0.05, 0.30, sin(a0) * 0.05), Vector3(cos(a1) * 0.13, 0.33, sin(a1) * 0.13),
				Vector3(0, 0.30, 0), Vector3(cos(a1) * 0.13, 0.33, sin(a1) * 0.13), Vector3(cos(a2) * 0.05, 0.30, sin(a2) * 0.05)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	_petal = st.commit()
	_flower_mat = StandardMaterial3D.new()
	_flower_mat.vertex_color_use_as_albedo = true
	_flower_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_flower_mat.emission_enabled = true
	_flower_mat.emission = Color(0.22, 0.18, 0.12)


## Which grass a cell wears (see _grass_setup) and how thick, from what the land is at its middle.
static func grass_look(x: float, z: float) -> Vector2:
	var scorch: float = FieldLand.scorch_at(x, z)
	if scorch > 0.45:
		return Vector2(5, 0.22)
	if FieldLand.fen_at(x, z) > 0.5:
		return Vector2(4, 0.5)
	var farm: Vector2 = FieldLand.farmland_at(x, z)
	if farm.x > 0.5:
		return Vector2(6, 1.5) if int(farm.y) == 2 else Vector2(0, 0.0 if int(farm.y) == 0 else 0.5)
	if FieldLand.wood_at(x, z) > 0.7:
		return Vector2(3, 0.45)
	if x < -110.0 and z > 70.0:
		return Vector2(1, 0.9)
	if x < -140.0 and z < -120.0:
		return Vector2(2, 0.9)
	return Vector2(0, 1.0 - scorch)


## Runs on a worker thread: everything it reads is FieldLand's grid or constant.
func _gen(key: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var ox: float = (key.x + 0.5) * GRASS_CELL
	var oz: float = (key.y + 0.5) * GRASS_CELL
	var oy: float = FieldLand.height(ox, oz)
	var look: Vector2 = grass_look(ox, oz)
	var kind: int = int(look.x)
	var want: int = int(GRASS_CELL * GRASS_CELL * PER_M2 * look.y)
	var buf := PackedFloat32Array()
	var n := 0
	var min_h: float = -0.45 if kind == 4 else 0.05
	for i in want:
		var x: float = ox + rng.randf_range(-0.5, 0.5) * GRASS_CELL
		var z: float = oz + rng.randf_range(-0.5, 0.5) * GRASS_CELL
		var sc: float = rng.randf_range(0.7, 1.45)
		var yaw: float = rng.randf() * TAU
		var gate: float = 0.35 + rng.randf() * 0.3
		var h: float = FieldLand.height(x, z)
		if h < min_h or FieldLand.path(x, z) > gate or FieldLand.slope(x, z) > 0.52 + gate * 0.35:
			continue
		if kind == 6 and (FieldLand.farmland_at(x, z).x < 0.5 or int(FieldLand.farmland_at(x, z).y) != 2):
			continue
		if not Field.grows(x, z, kind == 4):
			continue
		if kind == 6:
			sc *= 1.9
		var c: float = cos(yaw) * sc
		var s: float = sin(yaw) * sc
		buf.append_array(PackedFloat32Array([c, 0.0, s, x - ox, 0.0, sc, 0.0, h - oy, -s, 0.0, c, z - oz]))
		n += 1
	# a drift or two of flowers, in open country
	var fbuf := PackedFloat32Array()
	var fn := 0
	if kind <= 2:
		for d in rng.randi_range(0, 2):
			var col: Color = [Color(1.0, 0.85, 0.25), Color(1.0, 0.45, 0.20), Color(0.98, 0.96, 0.92), Color(0.75, 0.45, 0.95)][rng.randi() % 4].srgb_to_linear()
			var cx: float = ox + rng.randf_range(-0.4, 0.4) * GRASS_CELL
			var cz: float = oz + rng.randf_range(-0.4, 0.4) * GRASS_CELL
			for i in rng.randi_range(8, 18):
				cx += rng.randf_range(-1.6, 1.6)
				cz += rng.randf_range(-1.6, 1.6)
				var sc2: float = rng.randf_range(0.8, 1.5)
				if FieldLand.path(cx, cz) > 0.3 or not Field.grows(cx, cz, false):
					continue
				fbuf.append_array(PackedFloat32Array([sc2, 0.0, 0.0, cx - ox, 0.0, sc2, 0.0, FieldLand.height(cx, cz) - oy, 0.0, 0.0, sc2, cz - oz, col.r, col.g, col.b, 1.0]))
				fn += 1
	_lock.lock()
	_done[key] = [buf, n, kind, Vector3(ox, oy, oz), fbuf, fn]
	_lock.unlock()


func _adopt(key: Vector2i, r: Array) -> void:
	var holder := Node3D.new()
	holder.position = r[3]
	if int(r[1]) > 0:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _reed if int(r[2]) == 4 else _clump
		mm.instance_count = int(r[1])
		mm.buffer = r[0]
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _mats[int(r[2])]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 84.0
		mmi.extra_cull_margin = 2.0
		mmi.add_to_group("grass")
		Settings.thin(mmi)
		holder.add_child(mmi)
	if int(r[5]) > 0:
		var fm := MultiMesh.new()
		fm.transform_format = MultiMesh.TRANSFORM_3D
		fm.use_colors = true
		fm.mesh = _petal
		fm.instance_count = int(r[5])
		fm.buffer = r[4]
		var fi := MultiMeshInstance3D.new()
		fi.multimesh = fm
		fi.material_override = _flower_mat
		fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fi.visibility_range_end = 84.0
		holder.add_child(fi)
	add_child(holder)
	grass_cells[key] = holder


## Grows everything within `radius` of a point right now (used when she arrives somewhere all at once).
func settle(at: Vector3, radius: float = GRASS_R) -> void:
	var c := Vector2i(int(floor(at.x / GRASS_CELL)), int(floor(at.z / GRASS_CELL)))
	var reach: int = int(ceil(radius / GRASS_CELL))
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var key := c + Vector2i(dx, dz)
			if grass_cells.has(key) or _pending.has(key) or not _wanted(key, at, radius):
				continue
			_gen(key)
	_collect()


func _wanted(key: Vector2i, at: Vector3, radius: float) -> bool:
	var cx: float = (key.x + 0.5) * GRASS_CELL
	var cz: float = (key.y + 0.5) * GRASS_CELL
	if absf(cx) > FieldLand.HALF or absf(cz) > FieldLand.HALF:
		return false
	return Vector2(cx - at.x, cz - at.z).length() < radius


func _collect() -> void:
	_lock.lock()
	var got: Dictionary = _done
	_done = {}
	_lock.unlock()
	for key: Vector2i in got:
		if _pending.has(key):
			WorkerThreadPool.wait_for_task_completion(_pending[key])
			_pending.erase(key)
		if not grass_cells.has(key):
			_adopt(key, got[key])


func _process(delta: float) -> void:
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	var at: Vector3 = ember.global_position
	for m in _mats:
		m.set_shader_parameter("player_position", at)
	if not GameState.bare:
		_wind(delta, at)
	_tick -= delta
	if _tick > 0.0 and at.distance_to(_last) < 30.0:
		return
	_tick = 0.12
	if at.distance_to(_last) > 30.0:
		settle(at, 40.0)          # she has been put somewhere: the grass at her feet is there this frame
	_last = at
	_collect()
	var c := Vector2i(int(floor(at.x / GRASS_CELL)), int(floor(at.z / GRASS_CELL)))
	var reach: int = int(ceil(GRASS_R / GRASS_CELL))
	var want: Array = []
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var key := c + Vector2i(dx, dz)
			if not grass_cells.has(key) and not _pending.has(key) and _wanted(key, at, GRASS_R):
				want.append(key)
	want.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - c).length_squared() < (b - c).length_squared())
	for key2: Vector2i in want:
		if _pending.size() >= 8:
			break
		_pending[key2] = WorkerThreadPool.add_task(_gen.bind(key2), false, "grass")
	for key3: Vector2i in grass_cells.keys():
		if not _wanted(key3, at, GRASS_R + 28.0):
			(grass_cells[key3] as Node3D).queue_free()
			grass_cells.erase(key3)


func _exit_tree() -> void:
	for key: Vector2i in _pending:
		WorkerThreadPool.wait_for_task_completion(_pending[key])
	_pending.clear()
