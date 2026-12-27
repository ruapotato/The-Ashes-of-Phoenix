class_name WorldTufts
extends Node3D
## Plants that are there to be hit: broad-leaved clumps, golden seed-heads, tall ferns hung with red berries. A blow of the
## sword (or fire) takes one down to its stalks in a flurry of leaves. About one in three was hiding a sunstone, and now
## and then there is a heart, oftener when she needs one. They have grown again by the time she comes back.
## No bodies: she walks through them and they lean out of her way. They are drawn in batches, by the piece of country.

const KINDS := 3               # leaves, seed-heads, berries
const CELL := 30.0             # the size of a piece of country
const SEEN := 85.0             # and how far off it is still drawn
const STONE := 0.34            # the chance of a sunstone
const HEART := 0.05            # ...and of a heart, when nothing hurts
const HEART_HURT := 0.18       # ...and when something does

var area: Node3D
var spots: Array[Vector3] = []
var alive: Array[bool] = []
var cut_count := 0
var _kind: Array[int] = []
var _xf: Array[Transform3D] = []
var _batch: Array = []         # for each plant: [the plants it is drawn with, their stalks, which of them it is]
var _pruned := false
var _mat: ShaderMaterial


## `at`: where they stand (Vector2). Neighbours are mostly of one kind.
func _init(p_area: Node3D, at: Array) -> void:
	area = p_area
	add_to_group("flare_target")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/plant.gdshader")
	var line := ShaderMaterial.new()
	line.shader = load("res://shaders/plant_line.gdshader")
	_mat.next_pass = line
	var cells: Dictionary = {}
	for i in at.size():
		var p: Vector2 = at[i]
		var y: float = area.surface_y(p.x, p.y) if area.has_method("surface_y") else area.height_at(p.x, p.y)
		var g := Vector3(p.x, y - 0.02, p.y)
		spots.append(g)
		alive.append(true)
		var patch: int = posmod(hash(Vector2i(roundi(p.x / 7.0), roundi(p.y / 7.0))), KINDS)
		_kind.append(patch if rng.randf() < 0.78 else rng.randi() % KINDS)
		var s: float = rng.randf_range(0.85, 1.2)
		_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.92, 1.12), s)), g))
		var key := Vector3i(floori(p.x / CELL), floori(p.y / CELL), _kind[i])
		if not cells.has(key):
			cells[key] = []
		(cells[key] as Array).append(i)
	_batch.resize(at.size())
	for key: Vector3i in cells:
		var who: Array = cells[key]
		var middle := Vector3.ZERO
		for i: int in who:
			middle += spots[i] / who.size()
		var plants: MultiMesh = _lay(plant(key.z), middle, who, true)
		var stalks: MultiMesh = _lay(stubble(), middle, who, false)
		for n in who.size():
			_batch[who[n]] = [plants, stalks, n, middle]


func _lay(m: Mesh, middle: Vector3, who: Array, up: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = who.size()
	for n in who.size():
		var x: Transform3D = _xf[who[n]]
		x.origin -= middle
		mm.set_instance_transform(n, x if up else _none(x.origin))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat
	mmi.position = middle
	mmi.custom_aabb = AABB(Vector3(-CELL, -12, -CELL), Vector3(CELL * 2.0, 26, CELL * 2.0))
	mmi.visibility_range_end = SEEN if up else SEEN * 0.5
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if up else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mm


## (nothing to be seen there)
static func _none(at: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), at)


## Along both sides of the paths, in twos to fives: `clusters` of them within `extent` of the middle, each at least `apart`
## from the next. `keep` (x, z) says where not (doorsteps and the like).
static func beside_paths(on: Node3D, seed_: int, clusters: int, extent: float, apart: float = 6.5, keep: Callable = Callable()) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out: Array = []
	var middles: Array[Vector2] = []
	for t in clusters * 260:
		if middles.size() >= clusters:
			break
		var p := Vector2(rng.randf_range(-extent, extent), rng.randf_range(-extent, extent))
		if on.path_at(p.x, p.y) > 0.06 or not _free(on, p, keep) or middles.any(func(m: Vector2) -> bool: return m.distance_to(p) < apart):
			continue
		var by := false
		for k in 8:
			var q: Vector2 = p + Vector2.from_angle(TAU * k / 8.0) * 1.9
			by = by or on.path_at(q.x, q.y) > 0.45
		if by:
			middles.append(p)
			out.append_array(cluster(on, rng, p, rng.randi_range(3, 5), keep))
	return out


## Some of them round `p`, no two on top of each other, none on the path.
static func cluster(on: Node3D, rng: RandomNumberGenerator, p: Vector2, n: int, keep: Callable = Callable()) -> Array:
	var out: Array = []
	for t in n * 8:
		if out.size() >= n:
			break
		var q: Vector2 = p if t == 0 else p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.7, 2.1)
		if _free(on, q, keep) and on.path_at(q.x, q.y) < 0.12 and not out.any(func(o: Vector2) -> bool: return o.distance_to(q) < 0.68):
			out.append(q)
	return out


static func _free(on: Node3D, p: Vector2, keep: Callable) -> bool:
	return (not on.has_method("growable") or on.growable(p.x, p.y)) and (not keep.is_valid() or bool(keep.call(p.x, p.y)))


# ---------------------------------------------------------------- what they look like

static func plant(kind: int) -> Mesh:
	match kind:
		0:
			return FoeKit.shape("cut_leaves", _leaves, 0.16, 5.0)
		1:
			return FoeKit.shape("cut_ears", _ears, 0.14, 5.0)
	return FoeKit.shape("cut_berries", _berries, 0.16, 5.0)


## Broad leaves with pale tips, standing in a sheaf and falling outward.
static func _leaves() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var out: Array = []
	for k in 13:
		var a: float = k * 2.4 + r.randf_range(-0.2, 0.2)
		var o := Vector3(sin(a), 0, cos(a))
		var ring: float = float(k) / 12.0
		var far: float = lerpf(0.16, 0.50, ring) * r.randf_range(0.9, 1.1)
		var high: float = lerpf(0.72, 0.30, ring) * r.randf_range(0.92, 1.08)
		out.append(FoeKit.blade(o * 0.03 - Vector3(0, 0.05, 0), o * far + Vector3(0, high, 0), 0.115, Color(0.05, 0.30, 0.20), Color(0.62, 0.86, 0.36), Vector3(0, 0.20 * ring + 0.02, 0), Vector3(o.z, 0, -o.x), 0.010, 0.55))
	return out


## Slim leaves, and over them heavy golden ears on nodding stems.
static func _ears() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var out: Array = []
	for k in 9:
		var a: float = k * 2.4
		var o := Vector3(sin(a), 0, cos(a))
		out.append(FoeKit.blade(o * 0.03 - Vector3(0, 0.05, 0), o * r.randf_range(0.26, 0.42) + Vector3(0, r.randf_range(0.26, 0.42), 0), 0.050, Color(0.20, 0.34, 0.08), Color(0.70, 0.74, 0.24), Vector3(0, 0.16, 0), Vector3(o.z, 0, -o.x), 0.008, 0.4))
	for k in 6:
		var a: float = k * TAU / 6.0 + 0.4
		var o := Vector3(sin(a), 0, cos(a))
		var top: Vector3 = o * r.randf_range(0.12, 0.24) + Vector3(0, r.randf_range(0.62, 0.86), 0)
		out.append(FoeKit.stick(o * 0.03 - Vector3(0, 0.05, 0), top, 0.013, 0.010, Color(0.34, 0.42, 0.12), -o * 0.03, 5, Color(0.78, 0.62, 0.22)))
		var tip: Vector3 = top + o * 0.11 + Vector3(0, 0.17, 0)
		out.append(FoeKit.bit(MeshKit.tube(MeshKit.bezier(top, top + Vector3(0, 0.08, 0), top + o * 0.05 + Vector3(0, 0.15, 0), tip, 8), [0.016, 0.044, 0.036, 0.048, 0.034, 0.042, 0.026, 0.020, 0.004], 7), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.86, 0.44, 0.08), Color(1.0, 0.83, 0.30)))
	return out


## Fronds in a crown, with a bunch of red berries on a stalk between every two.
static func _berries() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 37
	var out: Array = []
	for k in 7:
		var a: float = TAU * k / 7.0 + r.randf_range(-0.15, 0.15)
		var o := Vector3(sin(a), 0, cos(a))
		var side := Vector3(o.z, 0, -o.x)
		var spine: PackedVector3Array = MeshKit.bezier(-Vector3(0, 0.05, 0), o * 0.08 + Vector3(0, 0.40, 0), o * 0.30 + Vector3(0, 0.62, 0), o * 0.56 + Vector3(0, r.randf_range(0.30, 0.42), 0), 8)
		out.append(FoeKit.bit(MeshKit.tube(spine, [0.013, 0.012, 0.011, 0.010, 0.009, 0.008, 0.007, 0.005, 0.003], 5), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.30, 0.16, 0.08), Color(0.24, 0.44, 0.14)))
		for j in range(2, 9):
			var w: float = 0.165 * sin(PI * (0.18 + 0.78 * (j - 1) / 8.0))
			var along: Vector3 = (spine[j] - spine[j - 1]).normalized()
			for sx: float in [-1.0, 1.0]:
				var end: Vector3 = spine[j] + side * sx * w + along * w * 0.55 - Vector3(0, w * 0.18, 0)
				out.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([spine[j], spine[j].lerp(end, 0.45), end]), [Vector2(0.018, 0.005), Vector2(0.030, 0.007), Vector2(0.003, 0.002)], 4, along), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.10, 0.34, 0.16), Color(0.42, 0.68, 0.24)))
	for k in 4:
		var a: float = TAU * k / 4.0 + 0.3
		var o := Vector3(sin(a), 0, cos(a))
		var top: Vector3 = o * 0.20 + Vector3(0, r.randf_range(0.52, 0.66), 0)
		out.append(FoeKit.stick(Vector3(0, 0, 0), top, 0.012, 0.009, Color(0.36, 0.14, 0.10), Vector3(0, 0.08, 0), 5))
		for j in 6:
			var b: Vector3 = top + Vector3(sin(j * 2.4) * 0.040, 0.02 - 0.024 * j, cos(j * 2.4) * 0.040) + o * 0.02
			var ball := SphereMesh.new()
			ball.radius = 0.031
			ball.height = 0.062
			ball.radial_segments = 8
			ball.rings = 4
			out.append(FoeKit.bit(ball, b, Vector3.ONE, Vector3(PI, 0, 0), Color(1.0, 0.36, 0.20), Color(0.80, 0.05, 0.07)))
	return out


## What a cut one leaves: a hand's breadth of stalks.
static func stubble() -> Mesh:
	return FoeKit.shape("cut_stubble", func() -> Array:
		var out: Array = []
		for k in 8:
			var a: float = k * 2.4
			var o := Vector3(sin(a), 0, cos(a))
			out.append(FoeKit.stick(o * 0.03 * (1 + k % 3) - Vector3(0, 0.05, 0), o * (0.05 + 0.02 * (k % 4)) + Vector3(0, 0.07 + 0.03 * (k % 3), 0), 0.013, 0.011, Color(0.20, 0.30, 0.10), Vector3.ZERO, 5, Color(0.74, 0.76, 0.42)))
		return out, 0.1, 5.0)


static var _leaf_bits: Array = []
static var _leaf_mat: ShaderMaterial

## What flies: leaves of each kind, and an ear or some berries among them.
static func _bits(kind: int) -> Array:
	if _leaf_bits.is_empty():
		_leaf_mat = Mats.toon(Color.WHITE, {"outline": 0.0, "double_sided": true, "under_shade": 0.1})
		for e: Array in [["a", Color(0.10, 0.42, 0.22), Color(0.62, 0.86, 0.36), 0.075, 0.30], ["b", Color(0.40, 0.46, 0.12), Color(0.86, 0.78, 0.30), 0.036, 0.28], ["c", Color(0.12, 0.38, 0.17), Color(0.45, 0.70, 0.26), 0.045, 0.20]]:
			_leaf_bits.append(FoeKit.shape("cut_bit_" + e[0], func() -> Array:
				var half: float = float(e[4]) * 0.5
				return [FoeKit.blade(Vector3(0, 0, -half), Vector3(0, 0, half), e[3], e[1], e[2], Vector3(0, 0.04, 0), Vector3.RIGHT, 0.006, 0.5)], 0.1, 5.0))
		_leaf_bits.append(FoeKit.shape("cut_bit_ear", func() -> Array:
			return [FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(0, 0, -0.10), Vector3(0, 0, -0.06), Vector3(0, 0, 0.0), Vector3(0, 0, 0.06), Vector3(0, 0, 0.11)]), [0.014, 0.042, 0.036, 0.040, 0.004], 7), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.86, 0.44, 0.08), Color(1.0, 0.83, 0.30))], 0.1, 5.0))
		_leaf_bits.append(FoeKit.shape("cut_bit_berry", func() -> Array:
			var b := SphereMesh.new()
			b.radius = 0.032
			b.height = 0.064
			b.radial_segments = 8
			b.rings = 4
			return [FoeKit.bit(b, Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(1.0, 0.30, 0.18), Color(0.80, 0.05, 0.07))], 0.1, 5.0))
	var out: Array = []
	for k in 15:
		out.append([_leaf_bits[kind], Vector3(randf_range(-0.30, 0.30), randf_range(0.12, 0.62), randf_range(-0.30, 0.30))])
	for k in [0, 3, 5][kind]:
		out.append([_leaf_bits[2 + kind], Vector3(randf_range(-0.2, 0.2), randf_range(0.45, 0.75), randf_range(-0.2, 0.2))])
	return out


# ---------------------------------------------------------------- being cut

func _physics_process(_delta: float) -> void:
	if not _pruned:
		_prune()
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	_mat.set_shader_parameter("player_position", ember.global_position)
	(_mat.next_pass as ShaderMaterial).set_shader_parameter("player_position", ember.global_position)
	# the blade is live through the middle of a swing or a thrust, and all the way down in a leap (see EmberPlayer)
	var live: bool = ember.jump_attack == 0 and ember._attack > 0.09 and ember._attack < 0.30
	live = live or (ember._stab > 0.09 and ember._stab < 0.22)
	live = live or (ember.jump_attack == 1 and ember.velocity.y < 0.0) or (ember.jump_attack == 2 and ember._jump_atk_t < 0.12)
	if live:
		cut_near(ember.global_position + ember.global_basis.z * 0.95, 1.25)


## Once there are bodies in the world to ask: none of them grows in a wall, a barrel or a foot of a tree, nor where she
## stands to use something.
func _prune() -> void:
	_pruned = true
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.30
	q.shape = ball
	q.collision_mask = 5
	var uses: Array = get_tree().get_nodes_in_group("interactable")
	for i in spots.size():
		q.transform = Transform3D(Basis.IDENTITY, spots[i] + Vector3(0, 0.62, 0))
		var bad: bool = space.intersect_shape(q, 4).any(func(h: Dictionary) -> bool: return not h["collider"] is CharacterBody3D)
		for n: Node in uses:
			bad = bad or ((n as Node3D).global_position - spots[i]).length() < 1.35
		if bad:
			alive[i] = false
			(_batch[i][0] as MultiMesh).set_instance_transform(_batch[i][2], _none(spots[i] - _batch[i][3]))


func on_flare(at: Vector3) -> void:
	cut_near(at, 3.0)


func cut_near(at: Vector3, reach: float) -> void:
	for i in spots.size():
		if alive[i] and Vector2(spots[i].x - at.x, spots[i].z - at.z).length_squared() < reach * reach and absf(spots[i].y - at.y) < 2.5:
			_cut(i, at)


func _cut(i: int, from: Vector3) -> void:
	alive[i] = false
	cut_count += 1
	var b: Array = _batch[i]
	(b[0] as MultiMesh).set_instance_transform(b[2], _none(spots[i] - b[3]))
	(b[1] as MultiMesh).set_instance_transform(b[2], Transform3D(_xf[i].basis, spots[i] - b[3]))
	Sfx.play("rustle", -5.0, randf_range(0.95, 1.25))
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	var blow: Vector3 = ember.global_position if ember != null else from
	var bits: Array = _bits(_kind[i])          # (this also makes the leaves' paint)
	WorldBreak.burst(area, spots[i], _xf[i].basis, bits, _leaf_mat, blow, Color(0.42, 0.58, 0.28), {"speed": 1.9, "up": 3.6, "rest": 0.0, "hold": 1.0, "low": 0.02, "dust": 0.0, "gravity": 7.0, "drag": 1.7})
	var roll: float = randf()
	var hearts: float = HEART if GameState.whole() else HEART_HURT
	var drop: Node3D = null
	if roll < hearts:
		drop = HeartPickup.new()
	elif roll < hearts + STONE:
		var s := Sunstone.new()
		s.value = 5 if randf() < 0.08 else 1
		drop = s
	if drop != null:
		area.add_child(drop)
		drop.global_position = spots[i]
		WorldBreak.pop(drop, spots[i] + Vector3(randf_range(-0.3, 0.3), 0.02, randf_range(-0.3, 0.3)), 0.8)
