class_name Meadow
extends Node3D
## The Northvale: a quiet valley north of Hearthvale that holds the gate of the Sanctum.

const SIZE := 180.0
const RES := 180             # (a metre a square: the faces of the mountains need it)
const GATE_Z := 72.0           # the gate home: in a pass through the southern hills, as on the Hearthvale side

var stones: Array = []         # [flag, value] of every sunstone here (each is found once)

var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _ball: SphereMesh
var _grass_mat: ShaderMaterial
var mood := "day"


func _init() -> void:
	_rng.seed = 2026
	_noise.seed = 11
	_noise.frequency = 0.018
	_noise.fractal_octaves = 4
	_ball = SphereMesh.new()
	_ball.radius = 1.0
	_ball.height = 2.0
	_ball.radial_segments = 12
	_ball.rings = 6
	if _turf.is_empty():
		_dice_job = WorkerThreadPool.add_task(_throw_grass, true, "northvale grass")
	_build_terrain()
	_build_grass()
	_build_trees()
	_build_rocks()
	_build_gate(Vector3(0, 0, -34))
	_build_sunstones()
	_build_birds()
	_build_foes()
	_build_dressing()
	var cage := CagedPhoenix.new("northvale")
	cage.position = Vector3(15.0, height_at(15.0, -9.0), -9.0)
	add_child(cage)
	# the gate home: the same gate that stands at the north end of Hearthvale's road, seen from the other side
	var gate := TrailGate.new(true)
	gate.position = Vector3(0, height_at(0, GATE_Z), GATE_Z)
	gate.rotation.y = PI
	add_child(gate)
	for sx: float in [-1.0, 1.0]:
		TrailGate.palisade(self, Vector3(sx * 4.0, 0, GATE_Z), Vector3(sx * 9.5, 0, GATE_Z + 1.5), Callable(self, "height_at"))
	TrailGate.signpost(self, ground(-4.3, GATE_Z - 6.5), PI - 0.3, "SOUTH, through the gate: Hearthvale.\nNORTH: the Sanctum.")
	TrailGate.signpost(self, ground(3.2, 6.0), PI + 0.4, "NORTH: the Sanctum.\nSOUTH: the gate home to Hearthvale.\nWEST: the Hermit's Cairn.")
	# wildlife, night creatures, the Hermit's Cairn (scripts/world/world_meadow.gd)
	set_meta("world_from", get_child_count())
	if not GameState.bare:
		add_child(WorldMeadow.new(self))


func ground(x: float, z: float) -> Vector3:
	return Vector3(x, height_at(x, z), z)


## What the ground is here, for footsteps.
func surface_at(p: Vector3) -> String:
	if p.y > height_at(p.x, p.z) + 0.25 or Vector2(p.x, p.z + 34.0).length() < 8.0:
		return "stone"
	return "dirt" if absf(p.x - path_x(p.z)) < 1.8 and p.z < GATE_Z + 6.0 and p.z > -32.0 else "grass"


## Where the middle of the road runs at this z: it winds through the valley and straightens for the gate.
func path_x(z: float) -> float:
	return -sin(z * 0.15) * 2.0 * (1.0 - smoothstep(40.0, 62.0, z))


func spawn_for(prev: String) -> Array:
	if prev == "sanctum":
		return [Vector3(0, height_at(0, -27.5) + 0.2, -27.5), 0.0]
	return [Vector3(0, height_at(0, GATE_Z - 4.0) + 0.3, GATE_Z - 4.0), PI]      # just inside the gate, walking away from it


## Ground dressing: bushes, flowers, stepping stones on the path, toppled ruins near the gate.
func _build_dressing() -> void:
	var bush_meshes: Array[ArrayMesh] = []
	for i in 3:
		bush_meshes.append(Foliage.clump(90 + i, Foliage.BROAD, 0.27, 190, 0.30, 1.8, 0.55))
	var bush_mats: Array[ShaderMaterial] = []
	for c: Color in [Color(0.24, 0.48, 0.18), Color(0.34, 0.56, 0.20), Color(0.62, 0.50, 0.16)]:
		bush_mats.append(Foliage.mat(c, {"flutter": 0.02}))
	var berry := Mats.toon(Color(0.95, 0.22, 0.12), {"emission": Color(0.5, 0.08, 0.02), "outline": 0.0})
	var placed := 0
	while placed < 70:
		var x: float = _rng.randf_range(-70.0, 70.0)
		var z: float = _rng.randf_range(-70.0, 70.0)
		if not _clear_of_landmarks(x, z):
			continue
		placed += 1
		var b := MeshInstance3D.new()
		b.mesh = bush_meshes[_rng.randi() % 3]
		b.material_override = bush_mats[_rng.randi() % 3]
		var sc: float = _rng.randf_range(0.5, 1.2)
		b.scale = Vector3(sc * _rng.randf_range(1.0, 1.5), sc * 0.75, sc * _rng.randf_range(1.0, 1.5))
		# they can all be cut down (Bush), and have a collider the shape of the bush
		b.position.y = sc * 0.25
		var holder := Bush.new(b.material_override as ShaderMaterial, sc)
		var yaw: float = _rng.randf() * TAU
		var gone: bool = SanctumFront.covers(x, z) or wild(x, z)          # (the dice are thrown for it all the same)
		holder.add_child(b)
		if gone:
			holder.queue_free()
		else:
			holder.position = Vector3(x, height_at(x, z) - _falls(x, z, sc) * 0.25, z)
			holder.basis = Stones.turned(self, x, z, sc * 1.1, yaw, 0.8)
			Outdoor.dome_collider(holder, (b.scale.x + b.scale.z) * 0.5 * 0.8, sc * 0.95)
			add_child(holder)
		if _rng.randf() < 0.4:
			for k in 5:
				var d := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.1, 1), _rng.randf_range(-1, 1)).normalized()
				var bm := MeshInstance3D.new()
				bm.mesh = _ball
				bm.material_override = berry
				bm.position = d * 0.98
				bm.scale = Vector3.ONE * 0.07 / sc
				b.add_child(bm)

	# flowers: one MultiMesh per colour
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
	var petal: ArrayMesh = st.commit()
	for col: Color in [Color(1.0, 0.85, 0.25), Color(1.0, 0.45, 0.20), Color(0.98, 0.96, 0.92), Color(0.75, 0.45, 0.95)]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = petal
		mm.instance_count = 700
		for i in 700:
			# flowers grow in drifts, not evenly
			var cx: float = _rng.randf_range(-60.0, 60.0)
			var cz: float = _rng.randf_range(-60.0, 60.0)
			if i % 14 != 0:
				var prev: Transform3D = mm.get_instance_transform(i - 1)
				cx = prev.origin.x + _rng.randf_range(-1.6, 1.6)
				cz = prev.origin.z + _rng.randf_range(-1.6, 1.6)
			var sc: float = _rng.randf_range(0.8, 1.5)
			var under: float = 60.0 if SanctumFront.covers(cx, cz) or wild(cx, cz) else 0.02
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(sc, sc, sc)), Vector3(cx, drawn_at(cx, cz) - under, cz)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var fm := StandardMaterial3D.new()
		fm.albedo_color = col
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		fm.emission_enabled = true
		fm.emission = col * 0.25
		mmi.material_override = fm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)

	# worn stepping stones along the path to the gate
	var m_slab := Mats.toon(Color(0.62, 0.57, 0.52), {"outline": 0.012, "grain": 0.3, "grain_scale": 3.0, "shade_soft": 0.08})
	var z: float = GATE_Z - 7.0
	var k: int = 0
	while z > -27.0:
		var x: float = path_x(z) + (0.45 if k % 2 == 0 else -0.45) + _rng.randf_range(-0.15, 0.15)
		var slab := MeshInstance3D.new()
		slab.mesh = MeshKit.round_box(Vector3(_rng.randf_range(0.7, 1.1), 0.16, _rng.randf_range(0.6, 0.9)), 0.07, 0.04, k)
		slab.material_override = m_slab
		slab.position = Vector3(x, height_at(x, z) + 0.03, z)
		slab.rotation.y = _rng.randf_range(-0.5, 0.5)
		add_child(slab)
		z -= _rng.randf_range(0.85, 1.15)
		k += 1

	# toppled ruins flanking the approach
	var m_ruin := Mats.toon(Color(0.66, 0.60, 0.55), {"outline": 0.02, "grain": 0.28, "grain_scale": 1.8, "moss_amount": 1.0, "shade_soft": 0.06})
	for r: Array in [[Vector3(-7.5, 0, -22), 2.6, 0.0], [Vector3(8.0, 0, -20), 1.4, 0.0], [Vector3(-9.5, 0, -27), 3.4, 0.0], [Vector3(6.5, 0, -25.5), 2.0, 1.45], [Vector3(-5.5, 0, -17), 1.8, 1.5]]:
		var p: Vector3 = r[0]
		var hgt: float = r[1]
		var body := StaticBody3D.new()
		body.position = Vector3(p.x, height_at(p.x, p.z) - 0.1, p.z)
		body.rotation = Vector3(0, _rng.randf() * TAU, r[2])
		var col := MeshInstance3D.new()
		col.mesh = MeshKit.column([[0.0, 0.50, 0.50], [0.25, 0.42, 0.42], [hgt - 0.15, 0.38, 0.38], [hgt, 0.30, 0.36]], 10)
		col.material_override = m_ruin
		body.add_child(col)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.42
		cyl.height = hgt
		cs.shape = cyl
		cs.position.y = hgt * 0.5
		body.add_child(cs)
		add_child(body)
		for q in 3:
			var chunk := MeshInstance3D.new()
			chunk.mesh = MeshKit.round_box(Vector3(_rng.randf_range(0.4, 0.9), _rng.randf_range(0.3, 0.5), _rng.randf_range(0.4, 0.8)), 0.08, 0.06, q + int(p.x))
			chunk.material_override = m_ruin
			var cx: float = p.x + _rng.randf_range(-1.6, 1.6)
			var cz: float = p.z + _rng.randf_range(-1.6, 1.6)
			chunk.position = Vector3(cx, height_at(cx, cz) + 0.12, cz)
			chunk.rotation = Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3))
			add_child(chunk)


func _build_foes() -> void:
	for p: Vector3 in [Vector3(7, 0, -19), Vector3(-8, 0, -13)]:
		var c := Cinderling.new()
		c.position = Vector3(p.x, height_at(p.x, p.z) + 0.04, p.z)
		add_child(c)


## The lie of the land, and the mountain that comes forward to the Sanctum's front (SanctumFront.mass).
func height_at(x: float, z: float) -> float:
	var h: float = valley_at(x, z)
	if z > -30.0:
		return h
	return lerpf(h, maxf(h, SanctumFront.top(x, z, _noise)), SanctumFront.mass(x, z, _noise))


func valley_at(x: float, z: float) -> float:
	var d: float = Vector2(x, z).length()
	var h: float = _noise.get_noise_2d(x, z) * 7.0 + _noise.get_noise_2d(x * 3.0 + 50.0, z * 3.0) * 0.8
	# flat-ish clearing in the middle, rising rim of hills at the edge
	h *= smoothstep(10.0, 38.0, d) * 0.85 + 0.15 * smoothstep(0.0, 10.0, d)
	# the road home leaves through a pass in the southern hills
	var south: float = (1.0 - smoothstep(5.0, 11.0, absf(x))) * smoothstep(34.0, 54.0, z)
	h *= 1.0 - south * 0.8
	h += MeadowLand.mountain(x, z)          # (it stands back from the road by itself)
	# level the approach to the dungeon gate
	var gate: float = 1.0 - smoothstep(6.0, 16.0, Vector2(x, z + 34.0).length())
	return lerpf(h, 0.6, gate)


## The valley as it was when smooth hills stood round it. Only the grass asks, and only so that its dice, and those of
## everything scattered after it, fall as they always did.
func _old_valley(x: float, z: float) -> float:
	var d: float = Vector2(x, z).length()
	var h: float = _noise.get_noise_2d(x, z) * 7.0 + _noise.get_noise_2d(x * 3.0 + 50.0, z * 3.0) * 0.8
	h *= smoothstep(10.0, 38.0, d) * 0.85 + 0.15 * smoothstep(0.0, 10.0, d)
	var south: float = (1.0 - smoothstep(5.0, 11.0, absf(x))) * smoothstep(34.0, 54.0, z)
	h *= 1.0 - south * 0.8
	h += pow(smoothstep(58.0, 88.0, d), 1.5) * 26.0 * (1.0 - south)
	var gate: float = 1.0 - smoothstep(6.0, 16.0, Vector2(x, z + 34.0).length())
	return lerpf(h, 0.6, gate)


## True in the mountains: nothing of the valley's is planted or strewn there.
func wild(x: float, z: float) -> bool:
	return MeadowLand.mountain(x, z) > 0.6


var _grid := PackedFloat32Array()

## The height of the ground as it is drawn (flat triangles between grid points), which is where plants must stand.
func drawn_at(x: float, z: float) -> float:
	var n: int = RES + 1
	var gx: float = clampf((x / SIZE + 0.5) * RES, 0.0, RES - 0.001)
	var gz: float = clampf((z / SIZE + 0.5) * RES, 0.0, RES - 0.001)
	var k: int = int(gz) * n + int(gx)
	var fx: float = gx - int(gx)
	var fz: float = gz - int(gz)
	if fx + fz <= 1.0:
		return _grid[k] + (_grid[k + 1] - _grid[k]) * fx + (_grid[k + n] - _grid[k]) * fz
	return _grid[k + n + 1] + (_grid[k + n] - _grid[k + n + 1]) * (1.0 - fx) + (_grid[k + 1] - _grid[k + n + 1]) * (1.0 - fz)


static var _land: Array = []          # [mesh, shape, heights]: worked out once a run

func _build_terrain() -> void:
	var n: int = RES + 1
	if _land.is_empty():
		MeadowLand.mountain(0.0, 80.0)          # (its noise is made before the cores share it)
		var rows: Array = []
		rows.resize(n)
		var id: int = WorkerThreadPool.add_group_task(func(j: int) -> void:
			var row := PackedFloat32Array()
			row.resize(n)
			var tint := PackedColorArray()
			tint.resize(n)
			var z: float = (float(j) / RES - 0.5) * SIZE
			for i in n:
				var x: float = (float(i) / RES - 0.5) * SIZE
				row[i] = height_at(x, z)
				var patch: float = _noise.get_noise_2d(x * 2.5 + 200.0, z * 2.5) * 0.5 + 0.5
				var c: Color = Color(0.31, 0.52, 0.17).lerp(Color(0.42, 0.58, 0.20), patch)
				# the worn road from the gate home to the Sanctum
				var path: float = (1.0 - smoothstep(1.2, 2.8, absf(x - path_x(z)))) * (1.0 - smoothstep(GATE_Z + 4.0, GATE_Z + 9.0, z)) * smoothstep(-38.0, -30.0, z)
				c = c.lerp(Color(0.62, 0.48, 0.32), path * 0.9).srgb_to_linear()
				c.a = path * 0.9          # (the ground's shader leaves a road the colour it was given)
				tint[i] = c
			rows[j] = [row, tint], n, -1, true, "northvale")
		WorkerThreadPool.wait_for_group_task_completion(id)
		var grid := PackedFloat32Array()
		var cols := PackedColorArray()
		for e: Array in rows:
			grid.append_array(e[0])
			cols.append_array(e[1])
		var verts := PackedVector3Array()
		verts.resize(n * n)
		var uvs := PackedVector2Array()
		uvs.resize(n * n)
		var idx := PackedInt32Array()
		idx.resize(RES * RES * 6)
		for j in n:
			for i in n:
				verts[j * n + i] = Vector3((float(i) / RES - 0.5) * SIZE, grid[j * n + i], (float(j) / RES - 0.5) * SIZE)
				uvs[j * n + i] = Vector2(i, j)
		var at := 0
		for j in RES:
			for i in RES:
				var a: int = j * n + i
				idx[at] = a
				idx[at + 1] = a + 1
				idx[at + 2] = a + n
				idx[at + 3] = a + 1
				idx[at + 4] = a + n + 1
				idx[at + 5] = a + n
				at += 6
		var mesh := MeshKit.build(verts, uvs, idx, cols)
		_land = [mesh, mesh.create_trimesh_shape(), grid]
	_grid = _land[2]
	var mi := MeshInstance3D.new()
	mi.mesh = _land[0]
	mi.material_override = Village.ground_mat()          # the same turf, scree and bedded rock as at home
	var body := StaticBody3D.new()
	body.set_meta("terrain", true)
	var cs := CollisionShape3D.new()
	cs.shape = _land[1]
	body.add_child(cs)
	body.add_child(mi)
	add_child(body)
	add_child(MeadowPeaks.new(self))


static var _turf: Array = []          # [[where, MultiMesh], ...] and where the dice were afterwards: worked out once a run
var _blades: Array = []
var _dice_job := -1

## Where every blade would stand. It needs nothing but the dice, so it is thrown on a core of its own while the land is made.
func _throw_grass() -> void:
	var cell: float = 14.0
	var per_m2: float = 9.0
	var half: int = 6
	for cz in range(-half, half):
		for cx in range(-half, half):
			var ox: float = (cx + 0.5) * cell
			var oz: float = (cz + 0.5) * cell
			var found := PackedFloat32Array()
			for i in int(cell * cell * per_m2):
				var x: float = ox + _rng.randf_range(-0.5, 0.5) * cell
				var z: float = oz + _rng.randf_range(-0.5, 0.5) * cell
				var y: float = _old_valley(x, z)          # (as it was before the mountains, so that the dice fall as they did)
				var slope: float = absf(_old_valley(x + 1.0, z) - y) + absf(_old_valley(x, z + 1.0) - y)
				var path_d: float = absf(x - path_x(z))
				if slope > 0.85 or (path_d < 1.9 + _rng.randf() * 0.7 and z < GATE_Z + 7.0 and z > -46.0):
					continue
				if Vector2(x, z + 34.0).length() < 9.0 and z < -27.0:
					continue
				found.append(x)
				found.append(z)
				found.append(_rng.randf_range(0.7, 1.45))
				found.append(_rng.randf() * TAU)
			_blades.append([Vector3(ox, 0, oz), found])


func _build_grass() -> void:
	var clump: ArrayMesh = MeshKit.grass_clump()
	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = load("res://shaders/grass.gdshader")
	if _dice_job >= 0:
		WorkerThreadPool.wait_for_task_completion(_dice_job)
		_dice_job = -1
		var made: Array = []
		for e: Array in _blades:
			var origin: Vector3 = e[0]
			origin.y = height_at(origin.x, origin.z)
			var found: PackedFloat32Array = e[1]
			var xforms: Array[Transform3D] = []
			for k in range(0, found.size(), 4):
				var x: float = found[k]
				var z: float = found[k + 1]
				var sc: float = found[k + 2]
				if z < -30.0 and (SanctumFront.covers(x, z) and absf(height_at(x + 1.0, z) - height_at(x, z)) + absf(height_at(x, z + 1.0) - height_at(x, z)) > 0.85 or absf(x) < 23.0 and z < -36.0 and z > -47.0):
					continue
				var here: float = drawn_at(x, z)
				if x * x + z * z > 2300.0 and absf(drawn_at(x + 1.0, z) - here) + absf(drawn_at(x, z + 1.0) - here) > 0.85:
					continue                    # rock
				xforms.append(Transform3D(Basis(Vector3.UP, found[k + 3]).scaled(Vector3(sc, sc, sc)), Vector3(x, here, z) - origin))
			if xforms.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = clump
			mm.instance_count = xforms.size()
			for i in xforms.size():
				mm.set_instance_transform(i, xforms[i])
			made.append([origin, mm])
		_blades.clear()
		_turf = [made, _rng.state]
	_rng.state = _turf[1]
	for e2: Array in _turf[0]:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = e2[1]
		mmi.material_override = _grass_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.position = e2[0]
		mmi.visibility_range_end = 80.0
		mmi.extra_cull_margin = 2.0
		mmi.add_to_group("grass")
		Settings.thin(mmi)
		add_child(mmi)


func _process(_delta: float) -> void:
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember and _grass_mat:
		_grass_mat.set_shader_parameter("player_position", ember.global_position)
	# through the gate, the road leads home
	if ember and ember.global_position.z > GATE_Z + 2.4 and absf(ember.global_position.x) < 9.0:
		get_tree().call_group("main", "goto", "village")


func _clear_of_landmarks(x: float, z: float) -> bool:
	if Vector2(x, z).length() < 7.0 or Vector2(x - WorldMeadow.CAIRN.x, z - WorldMeadow.CAIRN.y).length() < 8.5:
		return false
	if Vector2(x, z + 34.0).length() < 13.0:
		return false
	if absf(x - path_x(z)) < 4.2 and z < 90.0 and z > -34.0:
		return false
	if Vector2(x, z - GATE_Z).length() < 12.0:
		return false
	return true


## How far the ground falls away within r of a spot: what lies there is let in by about this much.
func _falls(x: float, z: float, r: float) -> float:
	var h: float = height_at(x, z)
	var low: float = h
	for k in 6:
		low = minf(low, height_at(x + sin(k * PI / 3.0) * r, z + cos(k * PI / 3.0) * r))
	return clampf(h - low, 0.0, r * 0.6)


## Puts something scattered down, unless the Sanctum or a mountain stands there.
func _plant(n: Node3D) -> void:
	if SanctumFront.covers(n.position.x, n.position.z) or wild(n.position.x, n.position.z):
		n.queue_free()
	else:
		add_child(n)


func _build_trees() -> void:
	var m_trunk := Mats.toon(Color(0.40, 0.25, 0.17), {"outline": 0.02, "grain": 0.35, "grain_scale": 4.0})
	var canopy: Array[ArrayMesh] = []
	var lobed: Array[ArrayMesh] = []
	for i in 5:
		canopy.append(Foliage.clump(40 + i, Foliage.BROAD))
		lobed.append(Foliage.clump(40 + i, Foliage.LOBED))
	var leaf_cols: Array[Color] = [Color(0.92, 0.36, 0.08), Color(0.80, 0.16, 0.08), Color(0.98, 0.62, 0.12), Color(0.30, 0.55, 0.20), Color(0.24, 0.47, 0.20)]
	var leaf_mats: Array[ShaderMaterial] = []
	for c in leaf_cols:
		leaf_mats.append(Foliage.mat(c))
	var placed := 0
	while placed < 90:
		var x: float = _rng.randf_range(-78.0, 78.0)
		var z: float = _rng.randf_range(-78.0, 78.0)
		if not _clear_of_landmarks(x, z) or Vector2(x, z).length() > 80.0:
			continue
		placed += 1
		var tree := WoodTree.new()
		tree.position = Vector3(x, height_at(x, z) - 0.15, z)
		var s: float = _rng.randf_range(0.8, 1.5)
		var h: float = _rng.randf_range(2.6, 4.2) * s
		var bend := Vector3(_rng.randf_range(-0.5, 0.5), 0, _rng.randf_range(-0.5, 0.5))
		var pts := MeshKit.bezier(Vector3.ZERO, Vector3(0, h * 0.4, 0), bend * 0.5 + Vector3(0, h * 0.7, 0), bend + Vector3(0, h, 0), 6)
		var radii: Array = []
		for k in pts.size():
			radii.append(lerpf(0.34, 0.14, float(k) / (pts.size() - 1)) * s * (1.25 if k == 0 else 1.0))
		pts.insert(0, Vector3(0, -0.9 * maxf(1.0, s), 0))          # down into the ground: no slope shows its foot
		radii.insert(0, float(radii[0]) * 1.05)
		var gone: bool = SanctumFront.covers(x, z) or wild(x, z)          # (the dice are thrown for it all the same)
		var trunk := MeshInstance3D.new()
		if not gone:
			trunk.mesh = MeshKit.tube(pts, radii, 8)
		trunk.material_override = m_trunk
		tree.add_child(trunk)
		var which: int = _rng.randi() % leaf_mats.size()
		var mat: ShaderMaterial = leaf_mats[which]
		var lumps: Array[ArrayMesh] = lobed if leaf_cols[which].r > leaf_cols[which].g * 1.7 else canopy
		var top: Vector3 = bend + Vector3(0, h, 0)
		var crown := Node3D.new()
		crown.position = top
		tree.add_child(crown)
		for k in 5:
			var leaf := MeshInstance3D.new()
			leaf.mesh = lumps[_rng.randi() % lumps.size()]
			leaf.rotation.y = _rng.randf() * TAU
			leaf.material_override = mat
			var r: float = _rng.randf_range(0.9, 1.5) * s
			var off := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 0.8), _rng.randf_range(-1, 1)) * s * (0.0 if k == 0 else 1.0)
			leaf.position = off + Vector3(0, 0.4 * s, 0)
			leaf.scale = Vector3(r, r * 0.8, r)
			crown.add_child(leaf)
			Outdoor.leaf_collider(tree, top + leaf.position, r)      # the crown can be landed on
		Outdoor.trunk_collider(tree, top, 0.28 * s)
		tree.line = pts
		tree.thick = radii
		tree.leaf = mat
		tree.crown = crown
		tree.hp = 6 + placed % 3
		if gone:
			tree.free()
			continue
		WorldProps.bake(tree)
		add_child(tree)


func _build_rocks() -> void:
	var placed := 0
	var tries := 0
	while placed < 45 and tries < 900:
		tries += 1
		var x: float = _rng.randf_range(-75.0, 75.0)
		var z: float = _rng.randf_range(-75.0, 75.0)
		if not _clear_of_landmarks(x, z):
			continue
		var s: float = _rng.randf_range(0.4, 1.8)
		if SanctumFront.covers(x, z) or wild(x, z):
			placed += 1
			continue
		var b: StaticBody3D = Stones.lay(self, x, z, s, Stones.mat())
		if b != null:
			placed += 1
			add_child(b)


func _block(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.round_box(size, 0.12, 0.05, int(size.x * 13.0 + size.y * 7.0 + pos.y * 3.0))
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	cs.rotation = rot
	parent.add_child(cs)
	return mi


## Entrance to the first dungeon: the Sanctum. Two tall leaves with a phoenix across them, that swing in on a
## short passage when she goes in (Threshold).
func _build_gate(at: Vector3) -> void:
	var gate := StaticBody3D.new()
	gate.name = "SanctumGate"
	gate.set_meta("nobake", true)        # its doors swing
	gate.position = Vector3(at.x, height_at(at.x, at.z), at.z)
	add_child(gate)
	var stone := Mats.toon(Color(0.66, 0.60, 0.55), {"outline": 0.025, "shade_soft": 0.05, "tile_size": 1.3, "grain": 0.25, "grain_scale": 1.6, "moss_amount": 0.9})
	var stone_dark := Mats.toon(Color(0.46, 0.41, 0.42), {"outline": 0.025, "shade_soft": 0.05, "tile_size": 1.1, "grain": 0.25, "grain_scale": 1.6, "moss_amount": 1.0})
	var gold := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.3, 0.15, 0.0), "outline": 0.015})
	var glow := Mats.toon(Color(1.0, 0.5, 0.1), {"emission": Color(2.4, 0.9, 0.1), "outline": 0.0})
	# steps and dais
	_block(gate, Vector3(14, 0.5, 9), Vector3(0, 0.0, 1.0), stone_dark)
	_block(gate, Vector3(11, 0.5, 7), Vector3(0, 0.4, 0.5), stone)
	# back wall built into the hill, and the passage through it
	for sx: float in [-1.0, 1.0]:
		_block(gate, Vector3(4.1, 9, 3), Vector3(sx * 4.45, 4.9, -3.2), stone_dark)
		for z: float in [-2.6, -4.0]:
			_block(gate, Vector3(0.34, 6.3, 0.42), Vector3(sx * 2.34, 3.8, z), stone)
	_block(gate, Vector3(4.9, 2.5, 3), Vector3(0, 8.15, -3.2), stone_dark)
	_block(gate, Vector3(4.9, 0.5, 2.4), Vector3(0, 0.402, -3.7), stone)
	_block(gate, Vector3(5.4, 7.4, 0.4), Vector3(0, 3.9, -4.85), stone_dark)
	var inner := Mats.toon(Color(0.10, 0.05, 0.04), {"outline": 0.0, "rim": 0.0})
	var back := MeshInstance3D.new()
	back.mesh = MeshKit.shield_face(1.75, 2.6, 3.1, 0.02)
	back.rotation.z = PI
	back.position = Vector3(0, 3.35, -4.62)
	back.material_override = inner
	gate.add_child(back)
	var arch := PackedVector3Array([Vector3(-1.8, 0.6, -4.5)])
	for k in 13:
		var a: float = PI * k / 12.0
		arch.append(Vector3(-cos(a) * 1.8, 3.9 + sin(a) * 2.3, -4.5))
	arch.append(Vector3(1.8, 0.6, -4.5))
	var fat: Array = []
	fat.resize(arch.size())
	fat.fill(0.22)
	var rib := MeshInstance3D.new()
	rib.mesh = MeshKit.tube(arch, fat, 9, Vector3.BACK)
	rib.material_override = gold
	gate.add_child(rib)
	# pillars
	for sx: float in [-1.0, 1.0]:
		_block(gate, Vector3(1.6, 0.6, 1.6), Vector3(sx * 3.4, 0.95, -1.0), stone_dark)
		var col := MeshInstance3D.new()
		col.mesh = MeshKit.column([[0.0, 0.62, 0.62], [0.3, 0.52, 0.52], [5.2, 0.44, 0.44], [5.5, 0.6, 0.6]], 10)
		col.material_override = stone
		col.position = Vector3(sx * 3.4, 1.25, -1.0)
		gate.add_child(col)
		_block(gate, Vector3(1.6, 0.5, 1.6), Vector3(sx * 3.4, 7.0, -1.0), stone_dark)
		# braziers
		var bowl := MeshInstance3D.new()
		bowl.mesh = MeshKit.column([[0.0, 0.18, 0.18], [0.9, 0.14, 0.14], [1.0, 0.45, 0.45], [1.25, 0.55, 0.55]], 10)
		bowl.material_override = gold
		bowl.position = Vector3(sx * 5.6, 0.65, 2.6)
		gate.add_child(bowl)
		for k in 4:
			var fl := MeshInstance3D.new()
			var tip := Vector3(_rng.randf_range(-0.15, 0.15), 0.9 + _rng.randf() * 0.5, _rng.randf_range(-0.15, 0.15))
			var pts := MeshKit.bezier(Vector3.ZERO, Vector3(0.15, 0.3, 0), Vector3(-0.1, 0.6, 0.05), tip, 7)
			fl.mesh = MeshKit.tube(pts, MeshKit.taper(8, Vector2(0.2, 0.2), Vector2(0.24, 0.24), 0.25), 8)
			fl.material_override = Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.2, 0.0)
			fl.position = bowl.position + Vector3(0, 1.2, 0)
			fl.rotation.y = k * 1.6
			gate.add_child(fl)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.2)
		light.light_energy = 2.5
		light.omni_range = 9.0
		light.position = bowl.position + Vector3(0, 2.0, 0)
		gate.add_child(light)
	# the lintel on the two pillars; over it the porch's gable, and round it everything else (SanctumFront)
	_block(gate, Vector3(9.6, 1.1, 2.2), Vector3(0, 7.8, -1.0), stone)
	_block(gate, Vector3(10.4, 0.7, 2.0), Vector3(0, 8.7, -1.1), stone_dark)
	SanctumFront.build(gate, self)
	# the doors
	var shut := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(4.6, 6.4, 0.5)
	shut.shape = slab
	shut.position = Vector3(0, 3.85, -1.6)
	gate.add_child(shut)
	var leaves: Array = []
	for sx: float in [-1.0, 1.0]:
		leaves.append([_leaf(gate, sx, gold, glow), sx * -1.42])
	var enter := Interactable.new("Enter the Sanctum", 3.2, Callable())
	enter.position = Vector3(0, 2.0, -0.6)
	enter.action = func() -> void:
		Threshold.enter(self, "sanctum", {"at": gate.global_position + Vector3(0, 0.65, -1.6), "way": Vector3(0, 0, -1), "leaves": leaves, "shut": [shut], "warm": [[inner, Color(1.05, 0.50, 0.15)]], "power": 0.8})
	gate.add_child(enter)


## One leaf of the Sanctum's doors, hung at its outer edge: old dark bronze in panels, strapped and studded, with
## one wing of the phoenix on it. The bird's heart sits on the right-hand leaf, half of its ring on each.
func _leaf(gate: Node3D, sx: float, gold: Material, glow: Material) -> Node3D:
	var hinge := Node3D.new()
	hinge.position = Vector3(sx * 2.28, 0.68, -1.6)
	gate.add_child(hinge)
	var bronze := Mats.toon(Color(0.27, 0.17, 0.15), {"color2": Color(0.13, 0.08, 0.10), "gradient": 1.0, "outline": 0.012, "spec": 0.35, "grain": 0.45, "grain_scale": 3.5, "moss_amount": 0.25})
	var panel := Mats.toon(Color(0.38, 0.22, 0.15), {"color2": Color(0.20, 0.11, 0.11), "gradient": 1.0, "outline": 0.010, "spec": 0.45, "grain": 0.40, "grain_scale": 5.0})
	var put := func(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = pos
		mi.rotation = rot
		mi.scale = scl
		hinge.add_child(mi)
	var mid: float = -sx * 1.14
	put.call(MeshKit.round_box(Vector3(2.26, 6.2, 0.24), 0.04, 0.03, 5), bronze, Vector3(mid, 3.1, 0))
	for sz: float in [-1.0, 1.0]:                # a frame, and three panels standing out of it, on both faces
		for x: float in [-1.02, 1.02]:
			put.call(MeshKit.round_box(Vector3(0.20, 6.16, 0.10), 0.03, 0.02, 7), panel, Vector3(mid + x, 3.1, sz * 0.13))
		for y: float in [0.16, 1.92, 4.62, 6.04]:
			put.call(MeshKit.round_box(Vector3(1.9, 0.24, 0.10), 0.03, 0.02, int(y * 3.0)), panel, Vector3(mid, y, sz * 0.13))
		for e: Vector2 in [Vector2(1.04, 1.18), Vector2(5.33, 0.86)]:
			put.call(MeshKit.round_box(Vector3(1.42, e.y, 0.12), 0.06, 0.03, int(e.x * 5.0)), panel, Vector3(mid, e.x, sz * 0.12))
			put.call(MeshKit.gem(4, 0.5, 0.35, 0.35, 0.06), gold, Vector3(mid, e.x, sz * 0.19), Vector3.ZERO, Vector3(0.62, e.y * 0.62, 0.16))
	for y: float in [0.62, 3.05, 5.72]:          # the straps it hangs by
		put.call(MeshKit.tube(PackedVector3Array([Vector3(-sx * 0.02, y, 0.19), Vector3(-sx * 0.9, y + 0.02, 0.21), Vector3(-sx * 1.55, y, 0.20), Vector3(-sx * 1.80, y + 0.05, 0.19)]), [Vector2(0.13, 0.035), Vector2(0.10, 0.035), Vector2(0.065, 0.03), Vector2(0.01, 0.01)], 8, Vector3.UP), gold, Vector3.ZERO)
		put.call(MeshKit.column([[-0.24, 0.10, 0.10], [-0.2, 0.13, 0.13], [0.2, 0.13, 0.13], [0.24, 0.10, 0.10]], 10), gold, Vector3(0, y, 0.10))
		for k in 3:
			put.call(MeshKit.column([[0.0, 0.05, 0.05], [0.03, 0.035, 0.035], [0.045, 0.01, 0.01]], 8), bronze, Vector3(-sx * (0.36 + k * 0.42), y, 0.235), Vector3(PI * 0.5, 0, 0))
	put.call(MeshKit.ring(0.20, 0.20, Vector2(0.035, 0.035), 20), gold, Vector3(-sx * 2.0, 2.30, 0.24), Vector3(PI * 0.5 - 0.12, 0, 0))
	put.call(MeshKit.column([[0.0, 0.11, 0.11], [0.05, 0.08, 0.08], [0.09, 0.03, 0.03]], 10), gold, Vector3(-sx * 2.0, 2.50, 0.13), Vector3(PI * 0.5, 0, 0))
	# the phoenix: half of the ring, and a wing
	var heart := Vector3(-sx * 2.28, 3.30, 0.24)
	var half := PackedVector3Array()
	var fat: Array = []
	for k in 13:
		var a: float = -PI * 0.5 + PI * k / 12.0
		half.append(Vector3(sx * cos(a) * 0.80, sin(a) * 0.80, 0))
		fat.append(0.085)
	put.call(MeshKit.tube(half, fat, 8, Vector3.BACK), gold, heart)
	for k in 5:
		var pts := MeshKit.bezier(Vector3(sx * 0.78, 0.1 - k * 0.12, 0), Vector3(sx * 1.15, 0.28 + k * 0.02, 0.02), Vector3(sx * 1.50, 0.95 - k * 0.26, 0.02), Vector3(sx * (1.98 - k * 0.13), 1.28 - k * 0.50, -0.02), 9)
		put.call(MeshKit.tube(pts, MeshKit.taper(10, Vector2(0.03, 0.05), Vector2(0.04, 0.14), 0.5), 8, Vector3.BACK), gold, heart)
	if sx > 0.0:
		put.call(MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), glow, heart + Vector3(0, 0, 0.02), Vector3.ZERO, Vector3(0.86, 0.86, 0.36))
	return hinge


## A handful, each found once: a few along the road, one good one at the Sanctum's step, the rest tucked
## away where somebody who wanders will come across them.
func _build_sunstones() -> void:
	for z: float in [52.0, 31.0, 11.0, -8.0, -20.0]:
		_sunstone(Vector3(path_x(z), 0, z), 1)
	_sunstone(Vector3(0, 0, -28.5), 5)
	for e: Array in [[17.0, -11.0, 1], [-20.0, -7.0, 1], [-10.6, -28.6, 5], [9.0, -14.0, 1], [-30.0, 20.0, 1], [26.0, 30.0, 1], [34.0, -12.0, 1]]:
		_sunstone(Vector3(float(e[0]), 0, float(e[1])), int(e[2]))


func _sunstone(p: Vector3, value: int) -> void:
	var key: String = "nv_%d" % stones.size()
	stones.append([key, value])
	VillageBuild.kept_stone(self, key, value, Vector3(p.x, height_at(p.x, p.z), p.z))


func _build_birds() -> void:
	var spots: Array[Vector3] = [Vector3(5, 0, -3), Vector3(-6, 0, -6), Vector3(7, 0, 5), Vector3(-4, 0, 6), Vector3(9, 0, -14), Vector3(-9, 0, -18), Vector3(3, 0, -24)]
	for p in spots:
		var b := TruePhoenix.new()
		b.position = Vector3(p.x, height_at(p.x, p.z) + 0.2, p.z)
		add_child(b)
