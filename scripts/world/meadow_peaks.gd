class_name MeadowPeaks
extends Node3D
## What stands on Northvale's mountains and behind them, as VillagePeaks does at home: the range going on past the edge of
## the ground she can reach, with snow on the furthest; pines on the slopes and along the crests; crags where the rock
## breaks through. She never gets to any of it, so none of it has colliders.

const RINGS := 38

static var _far: ArrayMesh
static var _sets: Array = []          # [mesh, material, [[transform, colour], ...], casts a shadow]

var m: Meadow


func _init(meadow: Meadow) -> void:
	m = meadow
	name = "Peaks"
	_range()
	if _sets.is_empty():
		_growth()
	for e: Array in _sets:
		_many(e[0], e[1], e[2], e[3])


func _high(x: float, z: float) -> float:
	return m.drawn_at(x, z) if absf(x) < MeadowLand.HALF - 1.0 and absf(z) < MeadowLand.HALF - 1.0 else MeadowLand.beyond(x, z)


## The land beyond, as square rings that begin exactly on the edge of the ground: no seam, and coarser as it goes.
func _range() -> void:
	if _far == null:
		var half: float = MeadowLand.HALF
		var res: int = Meadow.RES
		var cell: float = Meadow.SIZE / res
		var n: int = res * 4
		var edge := PackedVector2Array()
		for i in n:
			var k: int = i / res
			var u: float = float(i % res) * cell - half
			edge.append([Vector2(u, -half), Vector2(half, u), Vector2(-u, half), Vector2(-half, -u)][k])
		var rows: Array = []
		rows.resize(RINGS)
		var id: int = WorkerThreadPool.add_group_task(func(j: int) -> void:
			var out := PackedVector3Array()
			for p in edge:
				var out_: float = pow(4.5, float(j) / (RINGS - 1))
				var q: Vector2 = p * out_
				q = q.lerp(q.normalized() * half * out_ * 1.12, smoothstep(4.0, 16.0, j))      # square near to, round far off
				out.append(Vector3(q.x, m.drawn_at(q.x, q.y) if j == 0 else MeadowLand.beyond(q.x, q.y), q.y))
			rows[j] = out, RINGS, -1, true, "northvale range")
		WorkerThreadPool.wait_for_group_task_completion(id)
		var verts := PackedVector3Array()
		var idx := PackedInt32Array()
		for row: PackedVector3Array in rows:
			verts.append_array(row)
		for j in RINGS - 1:
			for i in n:
				var a: int = j * n + i
				var b: int = j * n + (i + 1) % n
				idx.append_array(PackedInt32Array([a, a + n, b, b, a + n, b + n]))
		var uvs := PackedVector2Array()
		uvs.resize(verts.size())
		var cols := PackedColorArray()
		for p2 in verts:
			var l: Color = Color(0.31, 0.52, 0.17).lerp(Color(0.42, 0.58, 0.20), m._noise.get_noise_2d(p2.x * 2.5 + 200.0, p2.z * 2.5) * 0.5 + 0.5).srgb_to_linear()
			l.a = 0.0
			cols.append(l)
		_far = MeshKit.build(verts, uvs, idx, cols)
	var rock_far: ShaderMaterial = Village.ground_mat(0.35)
	rock_far.set_shader_parameter("snow_from", 66.0)
	var mi := WorldProps.part(self, _far, rock_far)
	mi.name = "Range"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Pines from the scree to the snow, thick in the gullies and thin on the crests, and crags.
## The dice are thrown first, and then every core looks at its share of the places.
func _growth() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7723
	var count := 5200
	var dice := PackedFloat32Array()
	dice.resize(count * 10)
	for i in dice.size():
		dice[i] = rng.randf()
	var got: Array = []
	got.resize(count)
	var id: int = WorkerThreadPool.add_group_task(func(i: int) -> void:
		var o: int = i * 10
		var a: float = dice[o] * TAU
		var d: float = lerpf(54.0, 190.0, dice[o + 1])
		var x: float = sin(a) * d
		var z: float = -cos(a) * d
		var roll: float = dice[o + 2]
		if SanctumFront.covers(x, z) or MeadowLand.way(x, z) > 0.01 and z < 150.0:
			return
		var h: float = _high(x, z)
		if h < 12.0:          # (below that she may be standing there)
			return
		var hx: float = _high(x + 1.0, z)
		var hz: float = _high(x, z + 1.0)
		var steep: float = Vector2(hx - h, hz - h).length()
		var inside: bool = absf(x) < MeadowLand.HALF - 2.0 and absf(z) < MeadowLand.HALF - 2.0
		if steep < 1.15 and h < 47.0 and roll < 0.62 - h * 0.007 + 0.25 * m._noise.get_noise_2d(x * 3.0, z * 3.0):
			var tall: float = lerpf(4.2, 8.6, dice[o + 3]) * (1.0 - 0.35 * smoothstep(20.0, 45.0, h))
			# (further out the land is drawn too coarsely to stand anything on exactly: there they go deeper in)
			var xf := Transform3D(Basis(Vector3.UP, dice[o + 4] * TAU).scaled(Vector3(tall, tall, tall)), Vector3(x, h - 0.25 - steep * (0.25 if inside else 1.2), z))
			got[i] = [0 if inside else 1, xf, Color(0.13, 0.31, 0.20).lerp(Color(0.24, 0.40, 0.18), dice[o + 5]).srgb_to_linear()]
		elif steep > 0.55 and steep < 3.5 and roll > 0.955 and inside:
			var k: int = [0, 4, 7, 7, 8, 8, 9, 10][int(dice[o + 3] * 7.99)]
			var s: float = lerpf(1.6, 4.4, dice[o + 4])
			var lean := Vector3(h - hx, 1.6, h - hz).normalized()
			var b := Basis(Quaternion(Vector3.UP, lean)) * Basis(Vector3.UP, dice[o + 5] * TAU)
			got[i] = [2 + k, Transform3D(b.scaled_local(Vector3(s, s * lerpf(0.9, 1.6, dice[o + 6]), s)), Vector3(x, h - s * 0.35, z)), Color.WHITE], count, -1, true, "northvale pines")
	WorkerThreadPool.wait_for_group_task_completion(id)
	var pines: Array = [[], []]
	var trunks: Array = []
	var crags: Dictionary = {}
	for e: Variant in got:
		if e == null:
			continue
		var kind: int = e[0]
		if kind < 2:
			(pines[kind] as Array).append([e[1], e[2]])
			trunks.append([e[1], Color.WHITE])
		else:
			if not crags.has(kind - 2):
				crags[kind - 2] = []
			(crags[kind - 2] as Array).append([e[1], e[2]])
	_sets.append([Foliage.pine(3, 0.21, 0.16, 7), Foliage.mat(Color.WHITE, {"flutter": 0.02}), pines[0], true])
	_sets.append([Foliage.pine(4, 0.21, 0.16, 6, 1.0, true), Foliage.mat(Color.WHITE, {"flutter": 0.0}), pines[1], false])
	var bark := Mats.toon(Color(0.40, 0.25, 0.17), {"outline": 0.02, "grain": 0.35, "grain_scale": 4.0})
	_sets.append([MeshKit.tube(PackedVector3Array([Vector3(0, -0.10, 0), Vector3(0.004, 0.10, 0), Vector3(0, 0.6, 0)]), [0.034, 0.028, 0.01], 5), bark, trunks, false])
	var rock: ShaderMaterial = Stones.mat()
	for k2: int in crags:
		_sets.append([Stones.mesh(k2), rock, crags[k2], true])


func _many(mesh: Mesh, mat: Material, items: Array, shade: bool) -> void:
	if items.is_empty():
		return
	# in eighths, so that what is behind her is not drawn
	var parts: Dictionary = {}
	for e: Array in items:
		var o: Vector3 = (e[0] as Transform3D).origin
		var key: int = int(floor(fposmod(atan2(o.x, o.z), TAU) / TAU * 8.0))
		if not parts.has(key):
			parts[key] = []
		(parts[key] as Array).append(e)
	for key2: int in parts:
		var list: Array = parts[key2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_color(i, list[i][1])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
