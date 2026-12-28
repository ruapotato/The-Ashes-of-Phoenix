class_name VillagePeaks
extends Node3D
## What stands on Hearthvale's mountains and behind them: the range going on past the edge of the ground she can reach, with
## snow on the furthest; pines on the slopes and along the crests; and crags where the rock breaks through. She never gets to
## any of it, so none of it has colliders.

const RINGS := 30

static var _far: ArrayMesh

var v: Village


func _init(village: Village) -> void:
	v = village
	name = "Peaks"
	_range()
	_growth()


## The land beyond, as square rings that begin exactly on the edge of the ground: no seam, and coarser as it goes.
func _range() -> void:
	if _far == null:
		var n: int = VillageLand.RES * 4
		var edge := PackedVector2Array()
		for i in n:
			var k: int = i / VillageLand.RES
			var u: float = float(i % VillageLand.RES) * VillageLand.CELL - VillageLand.HALF
			edge.append([Vector2(u, -VillageLand.HALF), Vector2(VillageLand.HALF, u), Vector2(-u, VillageLand.HALF), Vector2(-VillageLand.HALF, -u)][k])
		var rows: Array = []
		rows.resize(RINGS)
		var id: int = WorkerThreadPool.add_group_task(func(j: int) -> void:
			var out := PackedVector3Array()
			for p in edge:
				var out_: float = pow(4.5, float(j) / (RINGS - 1))
				var q: Vector2 = p * out_
				q = q.lerp(q.normalized() * VillageLand.HALF * out_ * 1.12, smoothstep(4.0, 16.0, j))      # square near to, round far off
				out.append(Vector3(q.x, VillageLand.base(q.x, q.y) if j == 0 else VillageLand.beyond(q.x, q.y), q.y))
			rows[j] = out, RINGS, -1, true, "hearthvale range")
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
		# the ends of the gorge are closed with rock
		for i in n:
			var p: Vector3 = verts[i]
			var q: Vector3 = verts[(i + 1) % n]
			if WorldChasm.cut(p.x, p.z) > 0.0 or WorldChasm.cut(q.x, q.z) > 0.0:
				var at: int = verts.size()
				verts.append_array(PackedVector3Array([p, q, Vector3(p.x, -30, p.z), Vector3(q.x, -30, q.z)]))
				idx.append_array(PackedInt32Array([at, at + 1, at + 2, at + 1, at + 3, at + 2]))
		var uvs := PackedVector2Array()
		uvs.resize(verts.size())
		var cols := PackedColorArray()
		for p2 in verts:
			var c: Color = Color(0.31, 0.52, 0.17).lerp(Color(0.42, 0.58, 0.20), v.noise.get_noise_2d(p2.x * 2.5 + 200.0, p2.z * 2.5) * 0.5 + 0.5)
			var l: Color = c.srgb_to_linear()
			l.a = 0.0
			cols.append(l)
		_far = MeshKit.build(verts, uvs, idx, cols)
	var rock_far: ShaderMaterial = Village.ground_mat(0.35)
	rock_far.set_shader_parameter("snow_from", 66.0)
	var mi := WorldProps.part(self, _far, rock_far)
	mi.name = "Range"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Pines from the scree to the snow, thick in the gullies and thin on the crests, and crags.
func _growth() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4411
	var pines: Array = [[], []]
	var trunks: Array = []
	var crags: Dictionary = {}
	for i in 5200:
		var a: float = rng.randf() * TAU
		var d: float = rng.randf_range(50.0, 190.0)
		var x: float = sin(a) * d
		var z: float = -cos(a) * d
		var inside: bool = absf(x) < 94.0 and absf(z) < 94.0
		var h: float = VillageLand.ground(x, z) if inside else VillageLand.beyond(x, z)
		var hx: float = VillageLand.ground(x + 1.0, z) if inside else VillageLand.beyond(x + 1.0, z)
		var hz: float = VillageLand.ground(x, z + 1.0) if inside else VillageLand.beyond(x, z + 1.0)
		var steep: float = Vector2(hx - h, hz - h).length()
		var roll: float = rng.randf()
		if WorldChasm.near(x, z, 3.5) or h < 11.0 or (inside and VillageLand.bank(x, z) < 1.5):
			continue
		if steep < 1.15 and h < 47.0 and roll < 0.62 - h * 0.007 + 0.25 * v.noise.get_noise_2d(x * 3.0, z * 3.0):
			var tall: float = rng.randf_range(4.2, 8.6) * (1.0 - 0.35 * smoothstep(20.0, 45.0, h))
			var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(tall, tall, tall)), Vector3(x, h - 0.25 - steep * 0.25, z))
			var near: bool = d < 92.0
			(pines[0 if near else 1] as Array).append([xf, Color(0.13, 0.31, 0.20).lerp(Color(0.24, 0.40, 0.18), rng.randf()).srgb_to_linear()])
			trunks.append(xf)
		elif steep > 0.55 and steep < 3.5 and roll > 0.955 and crags.size() < 99 and VillageLand.ways(x, z) < 0.01:
			var k: int = [0, 4, 7, 7, 8, 8, 9, 10][rng.randi() % 8]
			var s: float = rng.randf_range(1.6, 4.4) * (1.4 if d > 95.0 else 1.0)
			var lean := Vector3(h - hx, 1.6, h - hz).normalized()
			var b := Basis(Quaternion(Vector3.UP, lean)) * Basis(Vector3.UP, rng.randf() * TAU)
			if not crags.has(k):
				crags[k] = []
			(crags[k] as Array).append(Transform3D(b.scaled_local(Vector3(s, s * rng.randf_range(0.9, 1.6), s)), Vector3(x, h - s * 0.35, z)))
	_many(Foliage.pine(3, 0.21, 0.16, 7), Foliage.mat(Color.WHITE, {"flutter": 0.02}), pines[0], true)
	_many(Foliage.pine(4, 0.21, 0.16, 6, 1.0, true), Foliage.mat(Color.WHITE, {"flutter": 0.0}), pines[1], false)
	var bare: Array = []
	for t: Transform3D in trunks:
		bare.append([t, Color.WHITE])
	_many(MeshKit.tube(PackedVector3Array([Vector3(0, -0.10, 0), Vector3(0.004, 0.10, 0), Vector3(0, 0.6, 0)]), [0.034, 0.028, 0.01], 5), v._trunk_mat, bare, false)
	var rock: ShaderMaterial = Stones.mat()
	for k2: int in crags:
		var list: Array = []
		for t2: Transform3D in crags[k2]:
			list.append([t2, Color.WHITE])
		_many(Stones.mesh(k2), rock, list, true)


func _many(mesh: Mesh, mat: Material, items: Array, shade: bool) -> void:
	if items.is_empty():
		return
	# in quarters, so that what is behind her is not drawn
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
