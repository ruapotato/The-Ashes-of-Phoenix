class_name WorldHorizon
extends Node3D
## Everything past the ground Ember can walk on, so that Sunreach Field never ends at an edge:
## the hills that carry on behind the rim, the gorge and the Roost away west, Mount Pyre and its plume
## over the pass, the roofs and the Dawnbell tower of Sunreach behind the wall, Mirrormere running south
## to a far shore, and pale ranges all the way round. None of it has colliders; none of it can be reached.

const FAR_CLIP := 6000.0
const SKIRT_CELL := 40.0
const SKIRT_HALF := 1800.0
const INNER := 480.0                 # the skirt starts a little inside the real terrain's edge, tucked under it
const PYRE := Vector3(0, 0, -1080)
const PYRE_SCALE := 2.8
const ROOST := Vector3(-800, 14, 0)

var f: Field
var _smoke: Array[MeshInstance3D] = []
var _far_mat: StandardMaterial3D
var _land_mats: Array[ShaderMaterial] = []      # the skirt and Mount Pyre: they take the fog's colour, but less of it
var _t := 0.0
var _cam: Camera3D
var _cam_far := 0.0

static var _skirt: ArrayMesh


func _init(field: Field) -> void:
	f = field
	name = "Horizon"
	_build_skirt()
	_mount_pyre()
	_ranges()
	_roost()
	_city()


# ---------------------------------------------------------------- the land beyond the edge

static func skirt_height(x: float, z: float) -> float:
	var edge_h: float = FieldLand.height(clampf(x, -FieldLand.HALF, FieldLand.HALF), clampf(z, -FieldLand.HALF, FieldLand.HALF))
	var out: float = maxf(maxf(absf(x), absf(z)) - FieldLand.HALF, 0.0)
	if out <= 0.0:
		return edge_h - 8.0
	var n: float = FieldLand.noise.get_noise_2d(x * 0.13 + 900.0, z * 0.13)
	var ridged: float = 1.0 - absf(n) * 2.0
	var far_h: float = 40.0 + ridged * ridged * 230.0 * smoothstep(60.0, 620.0, out) + FieldLand.noise.get_noise_2d(x * 0.5, z * 0.5 + 400.0) * 24.0
	var h: float = lerpf(edge_h - 8.0, far_h, smoothstep(0.0, 220.0, out))
	# west: the gorge, a long way down, between the field and Hearthvale
	h = lerpf(h, -70.0, (1.0 - smoothstep(26.0, 60.0, absf(x + 610.0))) * (1.0 - smoothstep(900.0, 1300.0, absf(z))))
	# and the far side of it stands low, so the Roost shows over the road
	if x < -660.0:
		h = lerpf(h, 12.0 + n * 10.0, (1.0 - smoothstep(150.0, 400.0, absf(z))) * (1.0 - smoothstep(-1000.0, -1250.0, x)))
	# south: open water to a far shore
	if z > 440.0:
		var sea: float = smoothstep(-640.0, -540.0, x) * (1.0 - smoothstep(300.0, 430.0, x)) * (1.0 - smoothstep(1050.0, 1450.0, z))
		h = lerpf(h, -30.0, sea * smoothstep(440.0, 500.0, z))
	# east: Sunreach stands on level ground behind its wall
	if x > FieldLand.HALF:
		h = lerpf(h, FieldLand.BASE - 8.0, (1.0 - smoothstep(118.0, 170.0, absf(z))) * (1.0 - smoothstep(60.0, 260.0, out)))
	return h


## Stone, woods and snow seen from a long way off (shaders/field_far.gdshader).
func far_mat(opts: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	_land_mats.append(m)
	m.shader = load("res://shaders/field_far.gdshader")
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	return m


func _build_skirt() -> void:
	if _skirt == null:
		var n: int = int(SKIRT_HALF * 2.0 / SKIRT_CELL) + 1
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		for j in n:
			for i in n:
				var x: float = i * SKIRT_CELL - SKIRT_HALF
				var z: float = j * SKIRT_CELL - SKIRT_HALF
				var h: float = skirt_height(x, z)
				verts.append(Vector3(x, h, z))
				uvs.append(Vector2(i, j))
				var slope: float = absf(skirt_height(x + 8.0, z) - h) + absf(skirt_height(x, z + 8.0) - h)
				var c: Color = Color(0.34, 0.50, 0.22).lerp(Color(0.48, 0.52, 0.28), FieldLand.noise.get_noise_2d(x * 0.6, z * 0.6) * 0.5 + 0.5)
				if z < -FieldLand.HALF:
					c = c.lerp(Color(0.30, 0.25, 0.25), 0.8)                 # the north is burnt country
				c = c.lerp(Color(0.46, 0.42, 0.42), smoothstep(6.0, 12.0, slope))
				c = c.lerp(Color(0.52, 0.50, 0.54), smoothstep(110.0, 190.0, h))
				c = c.lerp(Color(0.86, 0.86, 0.90), smoothstep(215.0, 250.0, h))  # a little snow on the highest
				cols.append(c.srgb_to_linear())
		for j in n - 1:
			for i in n - 1:
				var x0: float = i * SKIRT_CELL - SKIRT_HALF
				var z0: float = j * SKIRT_CELL - SKIRT_HALF
				if x0 >= -INNER and x0 + SKIRT_CELL <= INNER and z0 >= -INNER and z0 + SKIRT_CELL <= INNER:
					continue
				var a: int = j * n + i
				idx.append_array(PackedInt32Array([a, a + 1, a + n, a + 1, a + n + 1, a + n]))
		_skirt = MeshKit.build(verts, uvs, idx, cols)
	var mi := WorldProps.part(self, _skirt, far_mat({}))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Skirt"


# ---------------------------------------------------------------- Mount Pyre

func _mount_pyre() -> void:
	# tall enough to stand over the pass from anywhere on the field, with a glowing crown and a plume that climbs
	var rock := far_mat({"pale": Color(0.40, 0.34, 0.34), "warm": Color(0.33, 0.25, 0.25), "cool": Color(0.22, 0.19, 0.22), "woods": 0.0, "turf": 0.0, "snow_from": 9000.0, "scale": PYRE_SCALE})
	var peak := Node3D.new()
	peak.position = PYRE
	peak.scale = Vector3.ONE * PYRE_SCALE
	add_child(peak)
	WorldProps.part(peak, MeshKit.column([[-20.0, 270.0, 210.0], [0.0, 250.0, 190.0], [40.0, 165.0, 128.0], [95.0, 100.0, 80.0], [150.0, 56.0, 47.0], [186.0, 35.0, 31.0], [202.0, 28.0, 26.0]], 24, true, false), rock)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.42, 0.08)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.35, 0.05)
	glow.emission_energy_multiplier = 3.0
	glow.disable_fog = true
	WorldProps.part(peak, MeshKit.column([[195.0, 28.5, 26.5], [201.0, 22.0, 20.0]], 20), glow)
	# lava veins down the near face
	for k in 3:
		var x0: float = (k - 1) * 13.0
		WorldProps.part(peak, MeshKit.tube(PackedVector3Array([Vector3(x0, 200, 25.5), Vector3(x0 * 1.6 + 4, 172, 36), Vector3(x0 * 2.3 - 5, 130, 58), Vector3(x0 * 3.0 + 3, 92, 83), Vector3(x0 * 3.4, 60, 108)]), [2.6, 2.4, 2.0, 1.4, 0.3], 5), glow)
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.albedo_color = Color(0.30, 0.25, 0.27)
	smoke_mat.disable_fog = true
	for k in 8:
		var puff := WorldProps.part(peak, WorldProps.mesh("cloud", func() -> Mesh: return MeshKit.blob(301, 0.30, 1.4, 0.45)), smoke_mat)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_smoke.append(puff)
	# lesser, dead cones either side: the mountain has shoulders
	for sh: Array in [[Vector3(-520, 0, -1000), 0.9], [Vector3(470, 0, -1060), 1.1], [Vector3(-900, 0, -1150), 1.3], [Vector3(900, 0, -1200), 1.0]]:
		var m := WorldProps.part(self, WorldProps.mesh("pyre_shoulder", func() -> Mesh: return MeshKit.column([[-20.0, 300.0, 260.0], [60.0, 190.0, 160.0], [150.0, 90.0, 80.0], [210.0, 30.0, 34.0], [228.0, 6.0, 8.0]], 9, false, true)), rock, sh[0], Vector3.ONE * float(sh[1]), Vector3(0, (sh[0] as Vector3).x * 0.01, 0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- far ranges

func _ranges() -> void:
	# pale with distance, all the way round: the world goes on
	_far_mat = StandardMaterial3D.new()
	_far_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_far_mat.albedo_color = Color(0.62, 0.66, 0.80)
	_far_mat.disable_fog = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var peak: Mesh = WorldProps.mesh("far_peak", func() -> Mesh: return MeshKit.column([[0.0, 1.0, 1.0], [0.45, 0.62, 0.62], [0.8, 0.26, 0.26], [1.0, 0.03, 0.03]], 7, false, true))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = peak
	var xf: Array[Transform3D] = []
	for k in 64:
		var a: float = TAU * k / 64.0 + rng.randf_range(-0.04, 0.04)
		var d: float = rng.randf_range(2700.0, 3500.0)
		var hgt: float = rng.randf_range(380.0, 900.0)
		if absf(angle_difference(a, PI)) < 0.34:
			hgt *= 0.5      # leave the north to Mount Pyre (a = PI points at -z here)
		var w: float = hgt * rng.randf_range(1.1, 1.9)
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * 3.0).scaled(Vector3(w, hgt, w * rng.randf_range(0.8, 1.2))), Vector3(sin(a) * d, -60.0, cos(a) * d)))
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _far_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 16000.0
	add_child(mmi)


# ---------------------------------------------------------------- the Roost, away west over the gorge

func _roost() -> void:
	var roost := Node3D.new()
	roost.position = ROOST
	roost.scale = Vector3.ONE * 2.5
	add_child(roost)
	var trunk := MeshKit.bezier(Vector3.ZERO, Vector3(3, 22, 0), Vector3(-4, 40, 2), Vector3(1, 58, 0), 8)
	WorldProps.part(roost, MeshKit.tube(trunk, [11.0, 9.5, 8.0, 7.0, 6.0, 5.2, 4.6, 4.0, 3.4], 10), Mats.toon(Color(0.40, 0.25, 0.17), {"outline": 0.0, "grain": 0.35, "grain_scale": 0.6}))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var crown_mats: Array[StandardMaterial3D] = []
	for c: Color in [Color(0.92, 0.36, 0.08), Color(0.80, 0.16, 0.08), Color(0.98, 0.62, 0.12)]:
		var cm := StandardMaterial3D.new()
		cm.albedo_color = c
		cm.emission_enabled = true
		cm.emission = c
		cm.emission_energy_multiplier = 0.55
		cm.disable_fog = true           # its crown burns through the haze: you can steer by it from anywhere
		crown_mats.append(cm)
	for k in 14:
		var a2: float = rng.randf() * TAU
		var r: float = rng.randf_range(0.0, 30.0)
		var sc: float = rng.randf_range(13.0, 21.0)
		var m := WorldProps.part(roost, f._canopy[k % f._canopy.size()], crown_mats[k % 3], Vector3(sin(a2) * r, 60.0 + rng.randf_range(-7.0, 12.0), cos(a2) * r), Vector3(sc, sc * 0.72, sc))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Hearthvale's lesser trees round its foot
	for k in 16:
		var a3: float = rng.randf() * TAU
		var r3: float = rng.randf_range(22.0, 60.0)
		var sc3: float = rng.randf_range(4.0, 7.0)
		WorldProps.part(roost, f._canopy[k % f._canopy.size()], f._leaf_mats[k % f._leaf_mats.size()], Vector3(sin(a3) * r3, sc3 * 0.6, cos(a3) * r3), Vector3(sc3, sc3 * 0.8, sc3)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- Sunreach behind its wall

func _city() -> void:
	var stone := Mats.toon(Color(0.84, 0.76, 0.64), {"outline": 0.0, "tile_size": 2.4, "grain": 0.2, "grain_scale": 0.6, "shade_soft": 0.06})
	var roof := Mats.toon(Color(0.70, 0.22, 0.16), {"color2": Color(0.45, 0.10, 0.10), "gradient": 1.0, "outline": 0.0, "grain": 0.3, "grain_scale": 1.0})
	var gold := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.5, 0.25, 0.0), "outline": 0.0})
	var city := Node3D.new()
	city.position = Vector3(Field.TOWN_X, FieldLand.BASE - 1.0, 0)
	add_child(city)
	# the Dawnbell's tower: the tallest thing east of the mountain
	WorldProps.part(city, MeshKit.column([[0.0, 8.0, 8.0], [4.0, 6.6, 6.6], [50.0, 5.4, 5.4], [52.0, 7.0, 7.0], [58.0, 7.0, 7.0]], 12), stone, Vector3(74, 0, -6))
	WorldProps.part(city, MeshKit.column([[58.0, 8.2, 8.2], [64.0, 5.0, 5.0], [76.0, 0.3, 0.3]], 12), roof, Vector3(74, 0, -6))
	WorldProps.part(city, MeshKit.gem(6, 0.5, 1.0, 1.0, 0.1), gold, Vector3(74, 79.0, -6), Vector3(2.4, 2.4, 2.4))
	WorldProps.part(city, WorldProps.ball(), gold, Vector3(74, 54.5, -6), Vector3(3.0, 3.4, 3.0))
	# the high town: a hall with a dome, and towers stepping up behind the roofs
	WorldProps.part(city, MeshKit.column([[0.0, 26.0, 20.0], [22.0, 25.0, 19.0], [24.0, 27.0, 21.0]], 8), stone, Vector3(112, 0, 44))
	WorldProps.part(city, MeshKit.column([[24.0, 20.0, 15.0], [34.0, 15.0, 11.0], [41.0, 6.0, 5.0], [44.0, 0.4, 0.4]], 14), roof, Vector3(112, 0, 44))
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for k in 22:
		var z: float = rng.randf_range(-Field.WALL_HALF + 6.0, Field.WALL_HALF - 6.0)
		var x: float = rng.randf_range(96.0, 190.0)
		var hgt: float = rng.randf_range(18.0, 34.0) + x * 0.08
		var rad: float = rng.randf_range(3.5, 6.5)
		WorldProps.part(city, MeshKit.column([[0.0, rad, rad], [hgt, rad * 0.9, rad * 0.9]], 8), stone, Vector3(x, 0, z))
		WorldProps.part(city, MeshKit.column([[hgt, rad * 1.15, rad * 1.15], [hgt + rad * 1.7, 0.1, 0.1]], 8), roof, Vector3(x, 0, z))
	WorldProps.bake(city)
	for c in city.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_t += delta
	# Mount Pyre's plume: puffs climb, swell and drift east, one after another
	for i in _smoke.size():
		var u: float = fposmod(_t * 0.035 + float(i) / _smoke.size(), 1.0)
		var sc: float = 16.0 + u * 60.0
		_smoke[i].position = Vector3(u * u * 90.0 + sin(i * 2.4) * 6.0, 206.0 + u * 130.0, sin(i * 1.3) * 8.0)
		_smoke[i].scale = Vector3(sc, sc * 0.62, sc) * minf(1.0, minf(u * 8.0, (1.0 - u) * 5.0))
	# the far ranges take the colour of the hour
	var day: float = GameState.daylight()
	_far_mat.albedo_color = Color(0.07, 0.09, 0.19).lerp(Color(0.66, 0.70, 0.84), day).lerp(Color(0.80, 0.55, 0.52), (1.0 - absf(day * 2.0 - 1.0)) * 0.5)
	var env: Environment = get_viewport().find_world_3d().environment if get_viewport().find_world_3d() != null else null
	if env != null:
		for m in _land_mats:
			m.set_shader_parameter("haze_color", env.fog_light_color)
			m.set_shader_parameter("haze_density", env.fog_density if env.fog_enabled else 0.0)
	# and the camera has to be able to see that far (it is set back when she leaves the field)
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null and cam.far < FAR_CLIP:
		if cam != _cam:
			_cam = cam
			_cam_far = cam.far
		cam.far = FAR_CLIP


func _exit_tree() -> void:
	if _cam != null and is_instance_valid(_cam):
		_cam.far = _cam_far
