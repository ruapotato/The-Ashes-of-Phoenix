class_name FarShore
extends Outdoor
## The Far Shore of Mirrormere: Slackwater on its stilts, and forty acres of islands, sandbars, deep blue channels and
## a drowned road, to be swum, dived, glided over and - best - sailed. The sunny place between dungeons. It has one
## shadow in it: eleven years ago the ferryman took a tall grey passenger across to the sea cave, and the tide, which
## had been about to turn, has not turned since.
##   shore_land.gd    the shape of the ground and the sea bed      shore_kit.gd, shore_rock.gd  how things are made
##   shore_village.gd Slackwater and how its people get about      shore_sites.gd  everything else that stands here
##   shore_tale.gd    the three anchors, the errands, who says what
##   shore_boat.gd    the boat                                     shore_ferry.gd  the way here from the field
##   shore_cave.gd    the sea cave (a Dungeon of its own)          shore_foe_*.gd  what lives in the water
##
## Kept in GameState.flags, all "sh_...": see ShoreTale. "seacave_done" (the cave's) lets the tide out.

const L := preload("res://scripts/world/shore_land.gd")

static var boat_at := Vector2.INF          # where the boat was left (while the game is running)
static var _depth: ImageTexture

var haze := 0.75
var tide := 0.0                            # the level of the water
var ebb := false                           # the tide has turned: everything stands a little further out of the water
var village: ShoreVillage
var sites: ShoreSites
var tale: ShoreTale
var boat: ShoreBoat
var waters: Array[ShaderMaterial] = []     # everything that has to be told the tide and the light
var set_lantern := false
var prudence: WorldCache
var _works: Array = [[L.LAMP, 9.0], [L.LAMP + Vector2(4, 10), 4.5], [L.CHURCH, 6.0], [Vector2(3, 8), 8.0], [L.THROAT, 24.0], [L.MOUTH, 14.0], [L.KETTLE, 13.0], [L.NEEDLE, 7.0], [L.GANNET, 18.0], [L.TONGS, 7.0], [L.ANCHOR1, 7.0], [L.ANCHOR2, 9.0], [Vector2(-62, 36), 12.0], [L.PINE, 3.0], [L.HOME, 6.0], [Vector2(-71, 10), 5.5]]
var _light_t := 0.0
var _lap_at := 0
var _main_node: Node


func _init() -> void:
	_lap_at = Time.get_ticks_msec()
	L.ensure()
	size = L.SIZE
	res = L.RES
	ebb = GameState.flag("seacave_done")
	tide = -L.EBB if ebb else 0.0
	setup(2718)
	set_meta("music", "village")
	add_to_group("swim_area")
	if _depth == null:
		_depth = L.depth_image()
	for id: String in ["rock", "crag", "gannet", "throat"]:
		waters.append(ShoreKit.mat(id))
	lap("land")
	build_terrain()
	_water()
	lap("ground")
	village = ShoreVillage.new(self)
	add_child(village)
	lap("Slackwater")
	sites = ShoreSites.new(self)
	add_child(sites)
	lap("sites")
	_growth()
	lap("growth")
	tale = ShoreTale.new(self)
	add_child(tale)
	boat = ShoreBoat.new(self)
	add_child(boat)
	lap("tale")
	_foes()
	_finds()
	_far_hills()
	WorldProps.cull_small_things(self)
	WorldProps.merge_static(self, [], 0, -1, 48.0)
	lap("merging")
	water_zones = [[Vector2.ZERO, 400.0, tide]]
	places = [[L.VILLAGE, 30.0, "slackwater"], [L.LAMP, 14.0, "lamp_rock"], [L.GANNET, 24.0, "gannet_head"], [L.CHURCH, 9.0, "drowned_road"], [L.SISTER, 20.0, "two_sisters"], [L.LITTLE, 15.0, "two_sisters"], [Vector2(10, 86), 13.0, "the_throat"]]
	surface_zones = [[L.VILLAGE + Vector2(0, 2), 37.0, "wood"]]
	life = WorldLife.new(self, {"butterflies": 14, "fireflies": 30, "clouds": 8, "flocks": [Vector2(-34, -90), Vector2(46, 18), Vector2(88, 44), Vector2(35, -21)],
		"fish": [Vector2(0, 0), 110.0, tide], "water": [[Vector2(0, 0), 130.0]],
		"night_foes": [[Vector2(48, 22), "wisp"], [Vector2(84, 46), "wisp"], [Vector2(-104, -40), "moth"]]})
	add_child(life)
	child_entered_tree.connect(_on_child)
	exit_to("field", 0.0, -132.0, 9.0)
	tell(true)
	lap("life")


func lap(what: String) -> void:
	if OS.get_cmdline_user_args().has("laps"):
		print("       %-16s %d ms" % [what, Time.get_ticks_msec() - _lap_at])
		_lap_at = Time.get_ticks_msec()


## Pinch does not get in boats. (Earwig.on_area sees to it that she turns up everywhere else.)
func _on_child(n: Node) -> void:
	if n is Earwig:
		n.queue_free.call_deferred()
		if not GameState.flag("sh_no_pinch"):
			GameState.flags["sh_no_pinch"] = true
			(func() -> void: say("Flick: \"Pinch didn't want to get in the boat. She's going to wait for us at the dock.\"")).call_deferred()


func say(t: String) -> void:
	for chunk: String in t.split("\n---\n"):
		if chunk.strip_edges() != "":
			GameState.show_message(chunk)


static func hint() -> String:
	return ShoreTale.hint()


# ---------------------------------------------------------------- the land

func height_at(x: float, z: float) -> float:
	return L.height(x, z)


func path_at(x: float, z: float) -> float:
	return L.path(x, z)


func in_works(p: Vector2, margin: float = 0.0) -> bool:
	for w: Array in _works:
		if p.distance_to(w[0]) < float(w[1]) + margin:
			return true
	return false


func growable(x: float, z: float) -> bool:
	return L.height(x, z) > 0.75 and L.offshore(x, z) < -3.0 and not in_works(Vector2(x, z), -1.0)


func grass_tones() -> Array[Color]:
	return [Color(0.40, 0.55, 0.22), Color(0.60, 0.64, 0.28)]


func leaf_palette() -> Array[Color]:
	return [Color(0.30, 0.50, 0.26), Color(0.46, 0.58, 0.26), Color(0.88, 0.52, 0.16), Color(0.24, 0.44, 0.28), Color(0.36, 0.54, 0.24)]


func _colour(x: float, z: float, h: float) -> Color:
	var patch: float = noise.get_noise_2d(x * 2.4, z * 2.4)
	var p01: float = patch * 0.5 + 0.5
	var sand: Color = Color(0.93, 0.82, 0.58).lerp(Color(0.98, 0.90, 0.70), p01)
	var turf: Color = Color(0.40, 0.55, 0.22).lerp(Color(0.60, 0.64, 0.28), noise.get_noise_2d(x * 2.5 + 200.0, z * 2.5) * 0.5 + 0.5)
	var c: Color = sand.lerp(turf, smoothstep(0.7, 1.15, h + patch * 0.6))
	# down below: pale sand, meadows of weed, and dark ooze in the deeps
	var weedy: float = smoothstep(0.02, 0.22, patch) if h < -3.2 else smoothstep(-0.02, -0.2, patch)
	c = c.lerp(Color(0.34, 0.44, 0.24), 0.72 * weedy * smoothstep(-1.3, -2.4, h))
	c = c.lerp(Color(0.44, 0.46, 0.44), 0.6 * smoothstep(-6.5, -10.0, h))
	c = c.lerp(Color(0.46, 0.40, 0.28), 0.85 * (1.0 - smoothstep(18.0, 30.0, Vector2(x, z).distance_to(L.REEDS))) * smoothstep(0.7, 0.2, h))
	if Vector2(x, z).distance_to(Vector2(-60, 38)) < 24.0:
		c = c.lerp(sand, 1.0 - smoothstep(13.0, 22.0, Vector2(x, z).distance_to(Vector2(-60, 38))))
	c = c.lerp(Color(0.60, 0.53, 0.45), smoothstep(0.95, 1.6, slope_at(x, z)))
	return c


func build_terrain() -> void:
	_gridded = true
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var n: int = res + 1
	for j in n:
		for i in n:
			var x: float = (float(i) / res - 0.5) * size
			var z: float = (float(j) / res - 0.5) * size
			var h: float = height_at(x, z)
			verts.append(Vector3(x, h, z))
			uvs.append(Vector2(i, j))
			var c: Color = _colour(x, z, h).srgb_to_linear()
			c.a = path_at(x, z) * (1.0 if h < -0.2 else 0.0)
			if h >= -0.2 and path_at(x, z) > 0.1:
				var worn: Color = c.lerp(Color(0.80, 0.70, 0.50).srgb_to_linear(), path_at(x, z) * 0.8)
				c = Color(worn.r, worn.g, worn.b, 0.0)
			cols.append(c)
	for j2 in res:
		for i2 in res:
			var a: int = j2 * n + i2
			idx.append_array(PackedInt32Array([a, a + 1, a + n, a + 1, a + n + 1, a + n]))
	var mesh := MeshKit.build(verts, uvs, idx, cols)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/shore_ground.gdshader")
	waters.append(m)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	var body := StaticBody3D.new()
	body.name = "Land"
	body.set_meta("terrain", true)
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	body.add_child(mi)
	body.set_meta("nobake", true)
	add_child(body)


func _water() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/shore_water.gdshader")
	m.set_shader_parameter("depth_map", _depth)
	m.set_shader_parameter("half_size", L.HALF)
	waters.append(m)
	var near := PlaneMesh.new()
	near.size = Vector2(L.SIZE, L.SIZE)
	near.subdivide_width = 110
	near.subdivide_depth = 110
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var h: float = L.HALF
	for q: Array in [[-2400.0, -2400.0, 2400.0, -h], [-2400.0, h, 2400.0, 2400.0], [-2400.0, -h, -h, h], [h, -h, 2400.0, h]]:
		var a: int = verts.size()
		verts.append_array(PackedVector3Array([Vector3(q[0], 0, q[1]), Vector3(q[2], 0, q[1]), Vector3(q[2], 0, q[3]), Vector3(q[0], 0, q[3])]))
		idx.append_array(PackedInt32Array([a, a + 1, a + 2, a, a + 2, a + 3]))
	var uv := PackedVector2Array()
	uv.resize(verts.size())
	var holder := Node3D.new()
	holder.name = "Water"
	holder.position.y = tide
	add_child(holder)
	for mesh: Mesh in [near, MeshKit.build(verts, uv, idx)]:
		var w := part(holder, mesh, m)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## How high the water stands at this spot at this moment (the shader's swell, for whatever floats).
func wave(x: float, z: float) -> float:
	var t: float = Time.get_ticks_msec() * 0.001
	return tide + (sin(x * 0.35 + t * 0.9) * 0.045 + sin(z * 0.52 - t * 1.15 + x * 0.14) * 0.035)


func water_level(p: Vector3) -> float:
	if sites != null and sites.in_home(p):
		return sites.home_y + ShoreSites.EAVES - 0.25      # the air under Eben's roof
	if absf(p.x) > L.HALF or absf(p.z) > L.HALF:
		return tide
	return tide if L.height(p.x, p.z) < tide else -INF


## Far out the water carries everything back; and one slow stream runs from the jetty round to the reeds, and another
## in at the Kettle's slot, for things that float.
func current_at(p: Vector3) -> Vector3:
	var q := Vector2(p.x, p.z)
	var out := Vector3.ZERO
	var far: float = q.length() - 124.0
	if far > 0.0 and q.y > -112.0 or far > 8.0:
		out -= Vector3(q.x, 0, q.y).normalized() * clampf(far * 0.6, 0.0, 6.5)
	if tale != null:
		out += tale.drift_at(q)
	return out


func _growth() -> void:
	build_grass(128.0, 2.6)
	_grass_mat.set_shader_parameter("dry_amount", 0.75)
	_grass_mat.set_shader_parameter("dry_patch_cover", 0.55)
	_grass_mat.set_shader_parameter("tip_color", Color(0.66, 0.76, 0.32))
	flowers(120.0, 260)
	var placed := 0
	for i in 600:
		var x: float = rng.randf_range(-118.0, 118.0)
		var z: float = rng.randf_range(-118.0, 118.0)
		if growable(x, z) and path_at(x, z) < 0.05 and slope_at(x, z) < 0.8:
			placed += 1
			if placed % 4 == 0:
				rock(x, z, rng.randf_range(0.4, 1.2))
			else:
				bush(x, z)
		if placed > 34:
			break
	add_child(WorldTufts.new(self, WorldTufts.beside_paths(self, 61, 26, 112.0, 7.0)))


## Many of one thing, drawn at once, cut up by the map square.
func many(mesh: Mesh, mat: Material, xf: Array, reach: float = 0.0) -> void:
	var cells: Dictionary = {}
	for t: Transform3D in xf:
		var key := Vector2i(int(floor(t.origin.x / 34.0)), int(floor(t.origin.z / 34.0)))
		if not cells.has(key):
			cells[key] = []
		(cells[key] as Array).append(t)
	for key2: Vector2i in cells:
		var list: Array = cells[key2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		var mid := Vector3((key2.x + 0.5) * 34.0, (list[0] as Transform3D).origin.y, (key2.y + 0.5) * 34.0)
		for i in list.size():
			mm.set_instance_transform(i, (list[i] as Transform3D).translated(-mid))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.position = mid
		mmi.extra_cull_margin = 2.0
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if reach > 0.0:
			mmi.visibility_range_end = reach + 24.0
			mmi.visibility_range_end_margin = 6.0
		add_child(mmi)


## The country she has come from, low and blue along the north, with Heron's Watch on it.
func _far_hills() -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var n := 90
	for k in n + 1:
		var a: float = lerpf(PI * 0.60, PI * 1.40, float(k) / n)
		var d := Vector2(sin(a), cos(a))
		var fade: float = sin(PI * k / n)
		for r in 4:
			var p: Vector2 = d * [330.0, 360.0, 430.0, 520.0][r]
			var h: float = [-3.0, 3.0, 13.0, 34.0][r] * (0.35 + 0.65 * fade) + noise.get_noise_2d(p.x * 0.7, p.y * 0.7) * [0.5, 5.0, 14.0, 42.0][r] * fade
			verts.append(Vector3(p.x, h if fade > 0.02 else -4.0, p.y))
			uvs.append(Vector2(k, r))
			cols.append((Color(0.52, 0.62, 0.40) if r < 2 else Color(0.40, 0.50, 0.50)).srgb_to_linear())
	for k2 in n:
		for r2 in 3:
			var i: int = k2 * 4 + r2
			idx.append_array(PackedInt32Array([i, i + 4, i + 1, i + 1, i + 4, i + 5]))
	var mi := part(self, MeshKit.build(verts, uvs, idx, cols), Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 0.0, "shade_soft": 0.4, "grain": 0.25, "grain_scale": 0.10, "double_sided": true}))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := part(self, MeshKit.column([[0.0, 3.6, 3.6], [15.0, 3.2, 3.2], [15.4, 3.7, 3.7], [17.0, 3.7, 3.7]], 12), ShoreKit.mat("white"), Vector3(24, 1, -352))
	tw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- coming and going

func spawn_for(prev: String) -> Array:
	if prev == "seacave":
		return [Vector3(21.0, 1.45, 81.2), PI]
	return [village.at("jetty", -0.6, 0.8) + Vector3(0, 0.3, 0), 0.0]


## Solid ground, dry boards, nothing that is under water and nothing up a cliff she would only fall off again.
func safe_ground(p: Vector3) -> bool:
	return p.y > tide + 0.3 and p.y < 40.0 and Vector2(p.x, p.z).length() < 128.0


func tell(force: bool = false) -> void:
	var day: float = GameState.daylight()
	for m: ShaderMaterial in waters:
		m.set_shader_parameter("day", day)
		if force:
			m.set_shader_parameter("tide", tide)


func _process(delta: float) -> void:
	super._process(delta)
	_light_t -= delta
	if _light_t <= 0.0:
		_light_t = 0.3
		tell()


# ---------------------------------------------------------------- what lives here, and what lies about

func _foes() -> void:
	for p: Vector2 in [Vector2(62, -62), Vector2(54, 62), Vector2(-20, 74), Vector2(-88, 46)]:
		var k := FoeSkimmer.new()
		k.position = Vector3(p.x, tide, p.y)
		add_child(k)
	for e: Array in [[Vector2(34, 26), 0.0], [Vector2(54, 8), 1.4], [Vector2(94, 36), 2.0], [Vector2(80, 53), 4.0], [Vector2(-70, 24), 0.6]]:
		var q: Vector2 = e[0]
		var c := ShoreFoeLodger.new(int(float(e[1]) * 3.0))
		c.position = ground(q.x, q.y) + Vector3(0, 0.1, 0)
		c.rotation.y = e[1]
		add_child(c)
	for j: Array in [[Vector2(-14, 58), -4.0], [Vector2(2, 68), -5.5], [Vector2(30, 66), -3.0], [Vector2(56, -52), -3.0], [Vector2(-8, -6), -4.0], [Vector2(-38, 62), -4.5]]:
		var w := ShoreFoeBlinker.new()
		w.position = Vector3((j[0] as Vector2).x, j[1], (j[0] as Vector2).y)
		add_child(w)


## A signpost on something that is not the ground (a rock, a deck).
func signpost_at(at: Vector3, yaw: float, text: String) -> void:
	var n: int = get_child_count()
	signpost(at.x, at.z, yaw, text)
	(get_child(n) as Node3D).position.y = maxf(at.y, 0.42)


## A sunstone that is hers once. `deep`: it lies on the bottom.
func stone(key: String, value: int, at: Vector3) -> void:
	VillageBuild.kept_stone(self, "sh_s_" + key, value, at)


func _finds() -> void:
	# on the bottom: along the drowned road, in the wrong houses, in the holes
	for e: Array in [["r1", 1, -4.0, -30.0], ["r2", 1, -3.4, -20.0], ["r3", 5, -3.0, -8.0], ["r4", 1, -5.0, 4.0], ["r5", 1, -16.0, 28.0], ["r6", 5, -46.0, 40.0], ["or", 5, -28.0, 6.0], ["ch", 20, 1.5, 18.0], ["na", 5, 1.0, 8.0],
			["d1", 20, 58.0, -58.0], ["d2", 5, 24.0, -8.0], ["d3", 5, 70.0, 66.0], ["d4", 20, 34.0, 70.0], ["ba", 1, 67.0, 31.0], ["re", 5, -58.0, -96.0], ["vi", 5, 8.0, -70.0], ["ho", 1, -36.0, -88.0], ["ha", 5, 34.0, -20.0], ["w1", 5, -104.0, -42.0], ["li", 5, 88.0, 38.0], ["to", 5, -89.0, 78.0], ["wr", 5, -46.0, 88.0]]:
		stone(e[0], e[1], ground(e[2], e[3]) + Vector3(0, 0.05, 0))
	for i in [0, 1, 3]:
		var c: Vector2 = ShoreSites.HOUSES[i][0]
		stone("h%d" % i, 20 if i == 1 else 5, Vector3(c.x, height_at(c.x, c.y) + 0.05, c.y))
	# up high: roofs, the Head, the lamp gallery, the Needle
	for r: Array in [["shop", 3.4, -PI * 0.5], ["loft", 3.5, -2.2]]:
		var d: Array = ShoreVillage.DECKS[r[0]]
		var rr: float = float(d[1]) - 2.5
		stone("roof_" + str(r[0]), 5, Vector3((d[0] as Vector2).x + sin(r[2]) * rr, ShoreVillage.D + 2.35 + 2.5 * 0.92 + 0.12, (d[0] as Vector2).y + cos(r[2]) * rr))
	stone("head", 20, sites.head + Vector3(-5.0, 0.1, 3.0))
	stone("lamp", 5, sites.gallery + Vector3(3.2, 0.05, 0.6))
	stone("needle_a", 50, Vector3(L.NEEDLE.x + 0.5, 19.95, L.NEEDLE.y))
	stone("needle_b", 20, Vector3(L.NEEDLE.x - 1.1, 19.9, L.NEEDLE.y + 0.8))
	var cage := CagedPhoenix.new("sh_kettle")
	cage.position = sites.kettle_in + Vector3(1.0, 0.0, -2.6)
	add_child(cage)
