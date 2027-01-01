class_name Outdoor
extends Node3D
## Shared toolkit for open-air areas: terrain from a height function, grass, foliage, water,
## signposts, villagers and the walk-through exits that connect one area to the next.

var mood := "day"
var size := 200.0          # terrain edge length (m)
var res := 110             # terrain cells per side
var kill_y := -40.0        # falling below this sends Ember back to the area's start
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var ball: SphereMesh
var _grass_mat: ShaderMaterial
var _canopy: Array[ArrayMesh] = []          # lumps of leaves for an ordinary tree (Foliage): oval blades
var _canopy_lobed: Array[ArrayMesh] = []    # ...and the three-pointed ones of the red and orange trees
var _leaf_mats: Array[ShaderMaterial] = []
var _trunk_mat: ShaderMaterial
var _rock_meshes: Array[ArrayMesh] = []
var _rock_mat: ShaderMaterial
var _gridded := false                # the ground is one square mesh of `res` cells a side (surface_y can work out its triangles)
var _bush_meshes: Array[ArrayMesh] = []
var _bush_mats: Array[ShaderMaterial] = []
var _exits: Array = []     # [position, radius, target area, required item, refusal text]
var _refused := 0.0
var water_zones: Array = []   # [centre: Vector2, radius, surface y] - deep enough to swim in; mounts will not enter
var _safe := Vector3.ZERO     # last dry ground she stood on
var _safe_yaw := 0.0
var _safe_timer := 0.0
var surface_zones: Array = []  # [centre: Vector2, radius, "stone"/"wood"/"dirt"] - what her boots sound like there
var places: Array = []         # [centre: Vector2, radius, place id] - named on screen and put on the map when first reached
var life: WorldLife            # wildlife, weather and night creatures (see world_life.gd)
var _lamps: Array = []         # [gem material, light]
var _lamps_lit := -1
var _crowns: Array[Node3D] = []
var _place_timer := 0.0
var _near_crowns: Array[Node3D] = []
var _near_timer := 0.0
var _sway_flip := false
var _t := 0.0


func setup(seed_: int) -> void:
	rng.seed = seed_
	noise.seed = seed_
	noise.frequency = 0.018
	noise.fractal_octaves = 4
	ball = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 14
	ball.rings = 7
	_trunk_mat = Mats.toon(Color(0.40, 0.25, 0.17), {"outline": 0.02, "grain": 0.35, "grain_scale": 4.0})
	for i in 5:
		_canopy.append(Foliage.clump(40 + i, Foliage.BROAD))
		_canopy_lobed.append(Foliage.clump(40 + i, Foliage.LOBED))
	for c: Color in leaf_palette():
		_leaf_mats.append(Foliage.mat(c))
	for i in Stones.count():
		_rock_meshes.append(Stones.mesh(i))
	_rock_mat = Stones.mat()
	for i in 3:
		_bush_meshes.append(Foliage.clump(90 + i, Foliage.BROAD, 0.27, 190, 0.30, 1.8, 0.55))
	for c: Color in [Color(0.24, 0.48, 0.18), Color(0.34, 0.56, 0.20), Color(0.62, 0.50, 0.16)]:
		_bush_mats.append(Foliage.mat(c, {"flutter": 0.02}))


# ---------------------------------------------------------------- hooks for each area

func height_at(_x: float, _z: float) -> float:
	return 0.0


## 0..1: how strongly a worn dirt path shows at this point.
func path_at(_x: float, _z: float) -> float:
	return 0.0


## False where nothing should grow (water, buildings, plazas).
func growable(_x: float, _z: float) -> bool:
	return true


func leaf_palette() -> Array[Color]:
	return [Color(0.92, 0.36, 0.08), Color(0.80, 0.16, 0.08), Color(0.98, 0.62, 0.12), Color(0.30, 0.55, 0.20), Color(0.24, 0.47, 0.20)]


func grass_tones() -> Array[Color]:
	return [Color(0.31, 0.52, 0.17), Color(0.42, 0.58, 0.20)]


## Colour of worn ground where path_at is high (dirt in the country, cobbles in town).
func path_color() -> Color:
	return Color(0.62, 0.48, 0.32)


## A last word on the colour of a spot of ground (streets of different towns, cinders, damp).
func ground_tint(_x: float, _z: float, c: Color) -> Color:
	return c


## Colour of ground too steep for grass.
func bank_color(_x: float, _z: float) -> Color:
	return Color(0.50, 0.42, 0.38)


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, height_at(0, 0) + 0.3, 0), PI]


## True where the terrain mesh is left open because something else is built there (a gorge with its own walls).
func terrain_hole(_x: float, _z: float) -> bool:
	return false


## False where standing does not count as safe ground to be put back on (a ledge down a gorge).
func safe_ground(_p: Vector3) -> bool:
	return true


## The level of the water at this spot, or -INF where there is none (EmberPlayer asks, to know when to swim).
func water_level(p: Vector3) -> float:
	for wz: Array in water_zones:
		if Vector2(p.x, p.z).distance_to(wz[0] as Vector2) < float(wz[1]):
			return float(wz[2])
	return -INF


## Where Ember is put back after falling or drowning: the last dry ground she stood on.
func respawn_point() -> Array:
	if _safe == Vector3.ZERO:
		return spawn_for("")
	return [_safe + Vector3(0, 0.3, 0), _safe_yaw]


# ---------------------------------------------------------------- terrain and growth

func stepf(edge: float, x: float) -> float:
	return 1.0 if x >= edge else 0.0


func slope_at(x: float, z: float) -> float:
	var h: float = height_at(x, z)
	return absf(height_at(x + 1.0, z) - h) + absf(height_at(x, z + 1.0) - h)


func ground(x: float, z: float) -> Vector3:
	return Vector3(x, height_at(x, z), z)


## The height of the ground as it is drawn and walked on: the terrain mesh is flat between its grid points,
## so on a slope it lies a little under (or over) what height_at says.
func surface_y(x: float, z: float) -> float:
	if not _gridded:
		return height_at(x, z)
	var fx: float = clampf((x / size + 0.5) * res, 0.0, res - 0.001)
	var fz: float = clampf((z / size + 0.5) * res, 0.0, res - 0.001)
	var i: int = int(floor(fx))
	var j: int = int(floor(fz))
	var u: float = fx - i
	var w: float = fz - j
	var x0: float = (float(i) / res - 0.5) * size
	var x1: float = (float(i + 1) / res - 0.5) * size
	var z0: float = (float(j) / res - 0.5) * size
	var z1: float = (float(j + 1) / res - 0.5) * size
	if u + w <= 1.0:
		var h00: float = height_at(x0, z0)
		return h00 + u * (height_at(x1, z0) - h00) + w * (height_at(x0, z1) - h00)
	var h11: float = height_at(x1, z1)
	return h11 + (1.0 - u) * (height_at(x0, z1) - h11) + (1.0 - w) * (height_at(x1, z0) - h11)


func build_terrain() -> void:
	_gridded = true
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var n: int = res + 1
	var tones: Array[Color] = grass_tones()
	for j in n:
		for i in n:
			var x: float = (float(i) / res - 0.5) * size
			var z: float = (float(j) / res - 0.5) * size
			var h: float = height_at(x, z)
			verts.append(Vector3(x, h, z))
			uvs.append(Vector2(i, j))
			var patch: float = noise.get_noise_2d(x * 2.5 + 200.0, z * 2.5) * 0.5 + 0.5
			var c: Color = tones[0].lerp(tones[1], patch)
			c = c.lerp(bank_color(x, z), smoothstep(0.75, 1.3, slope_at(x, z)))
			c = c.lerp(path_color(), path_at(x, z) * 0.9)
			c = ground_tint(x, z, c)
			cols.append(c.srgb_to_linear())
	for j in res:
		for i in res:
			var a: int = j * n + i
			if terrain_hole(verts[a].x, verts[a].z) or terrain_hole(verts[a + 1].x, verts[a + 1].z) or terrain_hole(verts[a + n].x, verts[a + n].z) or terrain_hole(verts[a + n + 1].x, verts[a + n + 1].z):
				continue
			idx.append_array(PackedInt32Array([a, a + 1, a + n, a + 1, a + n + 1, a + n]))
	var mesh := MeshKit.build(verts, uvs, idx, cols)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 0.0, "shade_soft": 0.35, "grain": 0.22, "grain_scale": 0.55})
	var body := StaticBody3D.new()
	body.set_meta("terrain", true)
	var cs := CollisionShape3D.new()
	cs.shape = MeshKit.trimesh(mesh)
	body.add_child(cs)
	body.add_child(mi)
	add_child(body)


func build_grass(extent: float, per_m2: float = 9.0) -> void:
	var clump: ArrayMesh = MeshKit.grass_clump(11, 2, 0.42, 0.20, 1234, 1.8)
	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = load("res://shaders/grass.gdshader")
	var cell: float = 14.0
	var half: int = int(ceil(extent / cell))
	var n: int = 4 * half * half
	# A hundred thousand tufts and more, each thrown with the dice where the one before left them. So that they can be thrown on
	# every core all the same, it is written down (GrassLots) how the dice lie at the start of each patch: a patch is right if the one
	# before it ends just there, and is thrown again if not. However the ground is changed, what grows on it is what would have grown.
	var key: String = "%s %d %.2f" % [(get_script() as Script).resource_path.get_file().get_basename(), int(extent), per_m2]
	var starts: PackedInt64Array = GrassLots.starts(key)
	var patches: Array = []
	patches.resize(n)
	var tries: int = int(cell * cell * per_m2)
	growable(0.0, 0.0)          # (whatever is worked out the first time it is asked for: before several ask at once)
	path_at(0.0, 0.0)
	slope_at(0.0, 0.0)
	if starts.size() == n and starts[0] == rng.state:
		var id: int = WorkerThreadPool.add_group_task(func(i: int) -> void: patches[i] = _grass_patch(i, half, cell, tries, starts[i]), n, -1, true, "grass")
		await finished(id)
	var fixed := false
	for i in n:
		if patches[i] == null or int(patches[i][0]) != rng.state:
			fixed = true
			patches[i] = _grass_patch(i, half, cell, tries, rng.state)
			if patient:
				await Engine.get_main_loop().process_frame
		rng.state = patches[i][1]
	if fixed:
		var now := PackedInt64Array()
		for p: Array in patches:
			now.append(p[0])
		GrassLots.keep(key, now)
	for i in n:
		var buffer: PackedFloat32Array = patches[i][2]
		if buffer.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = clump
		mm.instance_count = buffer.size() / 12
		mm.buffer = buffer
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _grass_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.position = patches[i][3]
		mmi.visibility_range_end = 80.0
		mmi.extra_cull_margin = 2.0
		mmi.add_to_group("grass")
		Settings.thin(mmi)
		add_child(mmi)


## One patch of grass, thrown with dice that lie as `from`: [from, how they lie afterwards, the tufts for a MultiMesh, the patch's middle].
func _grass_patch(i: int, half: int, cell: float, tries: int, from: int) -> Array:
	var dice := RandomNumberGenerator.new()
	dice.state = from
	var origin := Vector3((i % (2 * half) - half + 0.5) * cell, 0, (i / (2 * half) - half + 0.5) * cell)
	origin.y = height_at(origin.x, origin.z)
	var out := PackedFloat32Array()
	for k in tries:
		var x: float = origin.x + dice.randf_range(-0.5, 0.5) * cell
		var z: float = origin.z + dice.randf_range(-0.5, 0.5) * cell
		if not growable(x, z) or path_at(x, z) > 0.35 + dice.randf() * 0.3 or slope_at(x, z) > 0.85:
			continue
		var sc: float = dice.randf_range(0.7, 1.45)
		var b: Basis = Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3(sc, sc, sc))
		var at: Vector3 = Vector3(x, height_at(x, z), z) - origin
		out.append_array([b.x.x, b.y.x, b.z.x, at.x, b.x.y, b.y.y, b.z.y, at.y, b.x.z, b.y.z, b.z.z, at.z])
	return [from, dice.state, out, origin]


## Whether there is somebody watching, while this is made a step at a time (Main._make).
var patient := false


## Waits for work done on other cores: there and then, or, if somebody is watching, with the picture going on.
func finished(group: int) -> void:
	_at_work = group
	while patient and not WorkerThreadPool.is_group_task_completed(group):
		await Engine.get_main_loop().process_frame
	WorkerThreadPool.wait_for_group_task_completion(group)
	_at_work = -1


var _at_work := -1


## Not taken away while others are still working on it (the window shut, or Continue chosen, before the village behind the title stood).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _at_work >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_at_work)


## The leaves that go with a colour: red and orange trees have three-pointed ones, the rest oval.
func canopy_for(m: ShaderMaterial) -> Array[ArrayMesh]:
	var c: Color = m.get_shader_parameter("albedo")
	return _canopy_lobed if c.r > c.g * 1.7 else _canopy


## `fellable`: false for a tree something hangs on, stands in or remembers (it is merged with what stands still, and takes no more
## than a bite).
func tree(x: float, z: float, s: float = 1.0, leaf: int = -1, fellable: bool = true) -> StaticBody3D:
	var t: Timber = WoodTree.new() if fellable else Timber.new()
	t.position = Vector3(x, height_at(x, z) - 0.15, z)
	var h: float = rng.randf_range(2.6, 4.2) * s
	var bend := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
	var pts := MeshKit.bezier(Vector3.ZERO, Vector3(0, h * 0.4, 0), bend * 0.5 + Vector3(0, h * 0.7, 0), bend + Vector3(0, h, 0), 6)
	var radii: Array = []
	for k in pts.size():
		radii.append(lerpf(0.34, 0.14, float(k) / (pts.size() - 1)) * s * (1.25 if k == 0 else 1.0))
	pts.insert(0, Vector3(0, -0.9 * maxf(1.0, s), 0))          # it goes on down into the ground, so that no slope shows its foot
	radii.insert(0, float(radii[0]) * 1.05)
	var trunk := MeshInstance3D.new()
	trunk.mesh = MeshKit.tube(pts, radii, 8)
	trunk.material_override = _trunk_mat
	t.add_child(trunk)
	var mat: ShaderMaterial = _leaf_mats[leaf if leaf >= 0 else rng.randi() % _leaf_mats.size()]
	var lumps: Array[ArrayMesh] = canopy_for(mat)
	var top: Vector3 = bend + Vector3(0, h, 0)
	# the crown hangs from a pivot at the top of the trunk so the wind can rock it
	var crown := Node3D.new()
	crown.position = top
	t.add_child(crown)
	_crowns.append(crown)
	for k in 5:
		var lf := MeshInstance3D.new()
		lf.mesh = lumps[rng.randi() % lumps.size()]
		lf.material_override = mat
		var r: float = rng.randf_range(0.9, 1.5) * s
		lf.position = Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.8), rng.randf_range(-1, 1)) * s * (0.0 if k == 0 else 1.0) + Vector3(0, 0.4 * s, 0)
		lf.scale = Vector3(r, r * 0.8, r)
		lf.rotation.y = rng.randf() * TAU
		crown.add_child(lf)
		leaf_collider(t, top + lf.position, r)
	trunk_collider(t, top, 0.28 * s)
	if t is WoodTree:
		var w := t as WoodTree
		w.line = pts
		w.thick = radii
		w.leaf = mat
		w.crown = crown
		w.hp = 6 + int(absf(x * 3.1 + z * 1.7)) % 3
		WorldProps.bake(t)
	add_child(t)
	return t


## A ball of collision the size of one clump of leaves (a canopy blob scaled r wide, 0.8 r tall): the crown
## can be landed on and bumped into. Kept a little inside the leaves so the fringe stays soft.
static func leaf_collider(body: Node3D, at: Vector3, r: float) -> void:
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = r * 0.76
	cs.shape = sh
	cs.position = at + Vector3(0, r * 0.06, 0)
	body.add_child(cs)


## A trunk's collider: two cylinders that follow its bend (upright at the foot, leaning toward `top`).
static func trunk_collider(body: Node3D, top: Vector3, radius: float) -> void:
	var knee := Vector3(top.x * 0.31, top.y * 0.54, top.z * 0.31)      # where the trunk's curve is halfway up
	limb_collider(body, Vector3.ZERO, knee, radius)
	limb_collider(body, knee, top, radius * 0.72)


## A cylinder of collision from a to b.
static func limb_collider(body: Node3D, a: Vector3, b: Vector3, radius: float) -> void:
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = a.distance_to(b) + radius * 0.5
	cs.shape = cyl
	var dir: Vector3 = (b - a).normalized()
	if absf(dir.x) + absf(dir.z) > 0.001:
		cs.basis = Basis(Quaternion(Vector3.UP, dir))
	cs.position = (a + b) * 0.5
	body.add_child(cs)


## A low dome of collision (one sphere sunk in the ground) for something `half_width` across that stands
## `top` high above the body's origin plane at `base_y`: bushes, flat boulders.
static func dome_collider(body: Node3D, half_width: float, top: float, base_y: float = 0.0) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = (half_width * half_width + top * top) / (2.0 * top)
	cs.shape = sh
	cs.position.y = base_y + top - sh.radius
	body.add_child(cs)
	return cs


## How far the ground falls away within r of a spot: what is flat underneath is let in by about this much.
func falls(x: float, z: float, r: float) -> float:
	var h: float = height_at(x, z)
	var low: float = h
	for k in 6:
		low = minf(low, height_at(x + sin(k * PI / 3.0) * r, z + cos(k * PI / 3.0) * r))
	return clampf(h - low, 0.0, r * 0.6)


## A rock of whatever kind falls to it, lying in the ground (Stones). False where none would lie right.
func rock(x: float, z: float, s: float) -> bool:
	for i in 4:
		rng.randi()          # (what it always threw: what grows after it stays where it is)
	var b: StaticBody3D = Stones.lay(self, x, z, s, _rock_mat)
	if b == null:
		return false
	add_child(b)
	return true


## Bushes, Zelda-style: all of them can be cut down with the sword (or burnt), the big ones in two or three blows, and
## sometimes hide a sunstone or a heart. They have a collider the shape of the bush.
func bush(x: float, z: float) -> void:
	var mesh: ArrayMesh = _bush_meshes[rng.randi() % 3]
	var mat: ShaderMaterial = _bush_mats[rng.randi() % 3]
	var sc: float = rng.randf_range(0.5, 1.2)
	var scl := Vector3(sc * rng.randf_range(1.0, 1.5), sc * 0.75, sc * rng.randf_range(1.0, 1.5))
	var b := Bush.new(mat, sc)
	b.position = Vector3(x, height_at(x, z) - falls(x, z, sc) * 0.25, z)
	b.basis = Stones.turned(self, x, z, sc * 1.1, rng.randf() * TAU, 0.8)          # it grows out of the slope it is on
	part(b, mesh, mat, Vector3(0, sc * 0.25, 0), scl)
	dome_collider(b, (scl.x + scl.z) * 0.5 * 0.8, sc * 0.95)
	add_child(b)


## Scatters trees, rocks and bushes wherever `growable` allows and the ground is not too steep.
func scatter(extent: float, trees: int, rocks: int, bushes: int) -> void:
	for kind: Array in [["tree", trees], ["rock", rocks], ["bush", bushes]]:
		var placed := 0
		var tries := 0
		while placed < int(kind[1]) and tries < 6000:
			tries += 1
			var x: float = rng.randf_range(-extent, extent)
			var z: float = rng.randf_range(-extent, extent)
			if not growable(x, z) or path_at(x, z) > 0.05 or slope_at(x, z) > 0.9:
				continue
			placed += 1
			match kind[0]:
				"tree":
					tree(x, z, rng.randf_range(0.8, 1.5))
				"rock":
					rock(x, z, rng.randf_range(0.4, 1.8))
				"bush":
					bush(x, z)


func flowers(extent: float, per_colour: int = 700) -> void:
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
		var xf: Array[Transform3D] = []
		var cx: float = 0.0
		var cz: float = 0.0
		for i in per_colour:
			if i % 14 == 0:
				cx = rng.randf_range(-extent, extent)
				cz = rng.randf_range(-extent, extent)
			else:
				cx += rng.randf_range(-1.6, 1.6)
				cz += rng.randf_range(-1.6, 1.6)
			if not growable(cx, cz) or path_at(cx, cz) > 0.3:
				continue
			var sc: float = rng.randf_range(0.8, 1.5)
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc)), ground(cx, cz)))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = petal
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, xf[i])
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


# ---------------------------------------------------------------- props

func part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## Rounded stone / timber block with a matching box collider.
func block(parent: Node3D, bsize: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, collide: bool = true) -> MeshInstance3D:
	var mi := part(parent, MeshKit.round_box(bsize, minf(0.12, minf(bsize.x, minf(bsize.y, bsize.z)) * 0.3), 0.04, int(bsize.x * 13.0 + bsize.y * 7.0 + pos.y * 3.0)), mat, pos, Vector3.ONE, rot)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bsize
		cs.shape = sh
		cs.position = pos
		cs.rotation = rot
		parent.add_child(cs)
	return mi


func solid(pos: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	add_child(b)
	return b


func cylinder_collider(parent: Node3D, radius: float, height: float) -> void:
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	cs.shape = cyl
	cs.position.y = height * 0.5
	parent.add_child(cs)


func water(center: Vector3, radius: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.62, 0.78, 0.72)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.3
	m.emission_enabled = true
	m.emission = Color(0.05, 0.18, 0.25)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED      # the surface is seen from below as well
	var pts := PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0, 0, 0)])
	part(self, MeshKit.tube(pts, [radius, radius], 48), m, center)


func signpost(x: float, z: float, yaw: float, text: String) -> void:
	var wood := Mats.toon(Color(0.50, 0.32, 0.18), {"outline": 0.012, "grain": 0.35, "grain_scale": 6.0})
	var s := Breakable.stand(self, ground(x, z), yaw, "sign", Vector3(1.0, 1.78, 0.2))          # (cut down, it is back the next time)
	s.finds = false
	part(s, MeshKit.column([[0.0, 0.07, 0.07], [1.78, 0.055, 0.055]], 8), wood)
	block(s, Vector3(1.0, 0.44, 0.07), Vector3(0, 1.50, 0.06), Mats.toon(Color(0.72, 0.55, 0.32), {"outline": 0.012, "grain": 0.3, "grain_scale": 8.0}), Vector3(0, 0, rng.randf_range(-0.06, 0.06)), false)
	cylinder_collider(s, 0.12, 1.78)
	WorldProps.collider(s, Vector3(1.0, 0.44, 0.1), Vector3(0, 1.50, 0.06))
	var it := Interactable.new("Read the sign", 2.2, func() -> void: GameState.show_message(text))
	it.position = Vector3(0, 1.0, 0.3)
	s.add_child(it)


func lantern(x: float, z: float) -> void:
	var wood := Mats.toon(Color(0.40, 0.26, 0.16), {"outline": 0.012, "grain": 0.35, "grain_scale": 6.0})
	var s := solid(ground(x, z))
	part(s, MeshKit.column([[0.0, 0.08, 0.08], [2.62, 0.06, 0.06]], 8), wood)
	part(s, MeshKit.tube(PackedVector3Array([Vector3(0, 2.57, 0), Vector3(0.35, 2.72, 0), Vector3(0.5, 2.57, 0)]), [0.035, 0.035, 0.03], 6), wood)
	var gem_mat := Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(0.7, 0.3, 0.05), "outline": 0.006})
	part(s, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2), gem_mat, Vector3(0.5, 2.32, 0), Vector3(0.22, 0.22, 0.22))
	cylinder_collider(s, 0.1, 2.6)
	lamp_light(s, Vector3(0.5, 2.32, 0), gem_mat)


## Registers a lamp that comes on at dusk: its gem brightens and a warm light switches on.
func lamp_light(parent: Node3D, at: Vector3, gem_mat: ShaderMaterial = null, reach: float = 9.0) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.68, 0.32)
	light.light_energy = 0.0
	light.omni_range = reach
	light.omni_attenuation = 1.4
	light.position = at
	light.visible = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = 70.0
	light.distance_fade_length = 20.0
	parent.add_child(light)
	_lamps.append([gem_mat, light])


## What the ground is here, for footsteps: "grass", "dirt", "stone" or "wood".
func surface_at(p: Vector3) -> String:
	for z: Array in surface_zones:
		var c: Vector2 = z[0]
		if Vector2(p.x - c.x, p.z - c.y).length() < float(z[1]):
			return str(z[2])
	if p.y > height_at(p.x, p.z) + 0.25:
		return "stone"          # standing on something built
	return "dirt" if path_at(p.x, p.z) > 0.5 else "grass"


func villager(x: float, z: float, yaw: float, look: Dictionary, lines: Array) -> Villager:
	var v := Villager.new(look, lines)
	v.position = ground(x, z)
	v.rotation.y = yaw
	add_child(v)
	return v


func sunstone(x: float, z: float, value: int = 1) -> void:
	var s := Sunstone.new()
	s.value = value
	s.position = ground(x, z)
	add_child(s)


## Walking into the circle moves Ember to another area. `needs` gates it on an item ("@day": only open by day).
func exit_to(target: String, x: float, z: float, radius: float, needs: String = "", refusal: String = "") -> void:
	_exits.append([Vector3(x, 0, z), radius, target, needs, refusal])


func _process(delta: float) -> void:
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	if _grass_mat:
		_grass_mat.set_shader_parameter("player_position", ember.global_position)
	_t += delta
	if not GameState.bare and not has_meta("no_living"):
		_living(delta, ember)
	if ember.global_position.y < kill_y:
		get_tree().call_group("main", "fell")
		return
	var wet := false
	for wz: Array in water_zones:
		var c: Vector2 = wz[0]
		if Vector2(ember.global_position.x - c.x, ember.global_position.z - c.y).length() < float(wz[1]):
			wet = wet or ember.global_position.y < float(wz[2]) + 0.6
	_safe_timer -= delta
	if _safe_timer <= 0.0 and not wet and (ember as CharacterBody3D).is_on_floor() and safe_ground(ember.global_position):
		_safe_timer = 0.4
		_safe = ember.global_position
		_safe_yaw = ember.rotation.y
	_refused = maxf(0.0, _refused - delta)
	for e: Array in _exits:
		var p: Vector3 = e[0]
		if Vector2(ember.global_position.x - p.x, ember.global_position.z - p.z).length() < float(e[1]):
			if e[3] != "" and (((GameState.is_night() or GameState.daylight() < 0.5) and not GameState.flag("post_badge")) if e[3] == "@day" else not GameState.has_item(e[3])):
				if _refused <= 0.0:
					_refused = 3.0
					GameState.show_message(e[4])
					var back: Vector3 = (Vector3(0, 0, 0) - p).normalized() * 6.0
					(ember as CharacterBody3D).velocity = Vector3(back.x, 3.0, back.z)
			else:
				get_tree().call_group("main", "goto", e[2])
			return


## Lamps at dusk, wind in the tree crowns, and naming places as she first walks into them.
func _living(delta: float, ember: Node3D) -> void:
	var lit: int = 1 if GameState.daylight() < 0.5 else 0
	if lit != _lamps_lit:
		_lamps_lit = lit
		for l: Array in _lamps:
			var light: OmniLight3D = l[1]
			light.visible = lit == 1
			light.light_energy = 1.7 if lit == 1 else 0.0
			if l[0] != null:
				(l[0] as ShaderMaterial).set_shader_parameter("emission", Color(3.0, 1.3, 0.25) if lit == 1 else Color(0.7, 0.3, 0.05))
	var gust: float = 0.6 + 0.4 * sin(_t * 0.23)
	var ep: Vector3 = ember.global_position
	# which crowns are near enough to be worth rocking is worked out now and then, not every frame
	_near_timer -= delta
	if _near_timer <= 0.0:
		_near_timer = 0.8
		_near_crowns.clear()
		for c in _crowns:
			var gp: Vector3 = c.global_position
			var dx: float = gp.x - ep.x
			var dz: float = gp.z - ep.z
			if dx * dx + dz * dz < 2100.0:
				_near_crowns.append(c)
				c.set_meta("ph", gp.x * 0.13 + gp.z * 0.09)
	_sway_flip = not _sway_flip
	if _sway_flip:
		for c2 in _near_crowns:
			var ph: float = c2.get_meta("ph")
			c2.rotation = Vector3(sin(_t * 1.1 + ph) * 0.035 * gust, 0, sin(_t * 0.8 + ph * 1.7) * 0.05 * gust + 0.02 * gust)
	_place_timer -= delta
	if _place_timer <= 0.0:
		_place_timer = 0.5
		for pl: Array in places:
			var c2: Vector2 = pl[0]
			if Vector2(ep.x - c2.x, ep.z - c2.y).length() < float(pl[1]):
				GameState.discover(str(pl[2]))
