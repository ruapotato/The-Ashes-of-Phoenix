class_name Field
extends Outdoor
## Sunreach Field - the wide country every road crosses. From the crossroads at the Sunstone Circle:
##   west  - the gorge and Hearthvale
##   east  - the walls of Sunreach
##   north - the pass to Mount Pyre
##   south - Mirrormere
## The far destinations are not open yet; each is blocked for a reason you can see.

const LAKE := FieldLand.LAKE
const TOWN_X := FieldLand.TOWN_X
const PASS_Z := FieldLand.PASS_Z
const ISLE := FieldLand.ISLE
const TOWER := FieldLand.TOWER
const WEST_X := FieldLand.WEST_X
const WALL_HALF := 134.0             # how far Sunreach's wall runs either side of the gate
const CHUNK := 52                    # terrain cells per chunk side (8 x 8 chunks)

var haze := 0.45                     # main thins the distance fog by this much here: the field is a kilometre across
var veg: WorldVeg
var horizon: WorldHorizon
var _slide: Array[Node3D] = []
var _slide_wall: StaticBody3D

static var _land_meshes: Array[ArrayMesh] = []
static var _land_shapes: Array[Shape3D] = []
static var _land_mat: ShaderMaterial
static var _land_arrays: Array = []


func _init() -> void:
	_lap("")
	FieldLand.ensure()
	_lap("land grid")
	size = FieldLand.SIZE
	res = FieldLand.N - 1
	setup(57)
	build_terrain()
	_water()
	_lap("terrain")
	_scatter()
	_lap("rocks and bushes")
	_circle()
	_town()
	_mountain()
	_lake()
	add_child(ShoreFerry.new())
	_wayside()
	exit_to("village", WEST_X - 4.0, 0.0, 9.0)
	add_to_group("swim_area")
	water_zones.append([LAKE, FieldLand.LAKE_R, FieldLand.WATER_Y])
	water_zones.append([Vector2(0, FieldLand.SEA_Z - 20.0 + 20000.0), 20000.0, FieldLand.WATER_Y])
	_watchtower()
	_island()
	add_to_group("flare_target")
	_lap("landmarks")
	horizon = WorldHorizon.new(self)
	add_child(horizon)
	_lap("horizon")
	# the living world: landmarks, farm, errands, secrets, wildlife (scripts/world/world_field.gd)
	set_meta("world_from", get_child_count())      # everything after this index belongs to the living-world layer
	if not GameState.bare:
		add_child(WorldField.new(self))
	_lap("living world")
	# MOUNT begin
	EarwigRanch.place(self, FieldLand.RANCH)      # Tansy's paddock north of the west road: where Ember earns her earwig
	# MOUNT end
	# trees by the thousand and grass that follows her about (scripts/world/world_veg.gd)
	veg = WorldVeg.new(self)
	veg.set_meta("base", true)
	add_child(veg)
	_lap("trees")


static var _lap_t := 0

## `-- laps` on the command line prints how long each stage of building the field took.
func _lap(what: String) -> void:
	if not OS.get_cmdline_user_args().has("laps"):
		return
	var now: int = Time.get_ticks_msec()
	if what != "":
		print("     field: %-18s %5d ms" % [what, now - _lap_t])
	_lap_t = now


func _ready() -> void:
	if GameState.has_item("phoenix_plume") and not GameState.has_item("wand"):
		GameState.set_objective("Reach the island in Mirrormere, south of the Sunstone Circle")


func spawn_for(prev: String) -> Array:
	if prev == "gorge":
		return GorgeStair.way_out(self)
	if prev == "ashlands":
		return AshlandsGate.way_out(self)
	if prev == "shore":
		return ShoreFerry.landing(self)
	if prev == "forge" or prev == "pyre":
		return [ground(0, PASS_Z + 6.0) + Vector3(0, 0.3, 0), 0.0]
	if prev == "shrine":
		return [ground(TOWER.x - 6.0, TOWER.y + 2.0) + Vector3(0, 0.3, 0), 0.0]
	if prev == "canyon":
		return CanyonMouth.way_out(self)
	if prev == "grounds":
		return KeepDrain.way_out(self)
	if prev == "nestwood":
		var out: Vector2 = FieldLand.NEST_GATE - (FieldLand.NEST - FieldLand.NEST_GATE).normalized() * 4.0
		return [ground(out.x, out.y) + Vector3(0, 0.3, 0), -PI * 0.75]
	if prev == "town":
		return [ground(TOWN_X - 11.0, 0) + Vector3(0, 0.3, 0), -PI / 2.0]
	return [ground(WEST_X + 12.0, 0) + Vector3(0, 0.3, 0), PI / 2.0]


func leaf_palette() -> Array[Color]:
	return [Color(0.34, 0.58, 0.22), Color(0.26, 0.50, 0.20), Color(0.52, 0.64, 0.22), Color(0.92, 0.50, 0.12), Color(0.80, 0.20, 0.10)]


func grass_tones() -> Array[Color]:
	return [Color(0.36, 0.56, 0.18), Color(0.56, 0.62, 0.22)]


func height_at(x: float, z: float) -> float:
	return FieldLand.height(x, z)


func path_at(x: float, z: float) -> float:
	return FieldLand.path(x, z)


func slope_at(x: float, z: float) -> float:
	return FieldLand.slope(x, z)


func growable(x: float, z: float) -> bool:
	return grows(x, z, false)


## The same question, askable from a worker thread. `wet`: reeds, which do not mind standing in water.
static func grows(x: float, z: float, wet: bool) -> bool:
	if Vector2(x - ISLE.x, z - ISLE.y).length() < 6.0:
		return true
	if Vector2(x, z).length() < 15.0 or Vector2(x - TOWER.x, z - TOWER.y).length() < 8.0:
		return false
	if not wet and FieldLand.height(x, z) < 0.05:
		return false          # water, and the mud beside it
	return x < TOWN_X - 6.0 and x > WEST_X - 20.0 and z > PASS_Z + 2.0 and WorldField.clear(x, z) and WorldFinds.clear(x, z)


## A point on a named road (see FieldLand.ROAD_DEFS), `side` metres to the right of it.
func on_road(road: String, dist: float, side: float = 0.0) -> Vector2:
	var p: Vector3 = FieldLand.along(road, dist, side)
	return Vector2(p.x, p.y)


## One level of water under the whole country: wherever the ground dips below it, there is something to swim in.
func water_level(p: Vector3) -> float:
	return FieldLand.WATER_Y if FieldLand.height(p.x, p.z) < FieldLand.WATER_Y else -INF


## Far out on the open mere the water carries her back: nobody swims off the edge of the country.
func current_at(p: Vector3) -> Vector3:
	return Vector3(0, 0, -clampf((p.z - 492.0) * 0.35, 0.0, 6.0))


## The terrain: 64 chunks cut from FieldLand's grid, so what is behind the camera is not drawn. Built once
## per run and kept (walking back into the field costs nothing).
func build_terrain() -> void:
	if _land_meshes.is_empty():
		_land_mat = Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 0.0, "shade_soft": 0.35, "grain": 0.22, "grain_scale": 0.55})
		var count: int = (res / CHUNK) * (res / CHUNK)
		_land_arrays.resize(count)
		var id: int = WorkerThreadPool.add_group_task(_chunk_arrays, count, -1, true, "field chunks")
		WorkerThreadPool.wait_for_group_task_completion(id)
		for k in count:
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _land_arrays[k])
			_land_meshes.append(mesh)
			_land_shapes.append(mesh.create_trimesh_shape())
		_land_arrays.clear()
	var body := StaticBody3D.new()
	body.name = "Land"
	body.set_meta("nobake", true)
	for k in _land_shapes.size():
		var cs := CollisionShape3D.new()
		cs.shape = _land_shapes[k]
		body.add_child(cs)
	for k in _land_meshes.size():
		var mi := MeshInstance3D.new()
		mi.mesh = _land_meshes[k]
		mi.material_override = _land_mat
		body.add_child(mi)
	add_child(body)


## The vertex arrays of one chunk (runs on a worker thread; reads only FieldLand's grid).
static func _chunk_arrays(k: int) -> void:
	var n: int = FieldLand.N
	var side: int = (n - 1) / CHUNK
	var ci: int = k % side
	var cj: int = k / side
	var per: int = CHUNK + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	verts.resize(per * per)
	norms.resize(per * per)
	uvs.resize(per * per)
	cols.resize(per * per)
	idx.resize(CHUNK * CHUNK * 6)
	for j in per:
		var gj: int = cj * CHUNK + j
		for i in per:
			var gi: int = ci * CHUNK + i
			var v: int = j * per + i
			verts[v] = Vector3(gi * FieldLand.CELL - FieldLand.HALF, FieldLand.H[gj * n + gi], gj * FieldLand.CELL - FieldLand.HALF)
			norms[v] = FieldLand.normal_at(gi, gj)
			uvs[v] = Vector2(gi, gj) * 1.1
			cols[v] = FieldLand.COL[gj * n + gi]
	var w := 0
	for j in CHUNK:
		for i in CHUNK:
			var a: int = j * per + i
			idx[w] = a
			idx[w + 1] = a + 1
			idx[w + 2] = a + per
			idx[w + 3] = a + 1
			idx[w + 4] = a + per + 1
			idx[w + 5] = a + per
			w += 6
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	_land_arrays[k] = arr


## One sheet of water under the whole country: it shows wherever the ground dips below it - the bay, the open
## mere to the south (which runs on to the horizon), and the tarns in the hollows.
func _water() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.62, 0.78, 0.72)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.3
	m.emission_enabled = true
	m.emission = Color(0.05, 0.18, 0.25)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED      # the surface is seen from below as well
	var half: float = FieldLand.HALF
	var y: float = FieldLand.WATER_Y
	var verts := PackedVector3Array([Vector3(-half, y, -half), Vector3(half, y, -half), Vector3(half, y, half), Vector3(-half, y, half),
		Vector3(-9000, y, half), Vector3(9000, y, half), Vector3(9000, y, 9000), Vector3(-9000, y, 9000)])
	var mesh: ArrayMesh = MeshKit.build(verts, PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), PackedInt32Array([0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7]))
	var w := part(self, mesh, m)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.name = "Water"


## Bushes (the shared, cuttable kind) where people actually walk: along the roads and at the edges of the woods.
## The boulders and the trees are WorldVeg's.
func _scatter() -> void:
	var placed := 0
	var tries := 0
	while placed < 420 and tries < 20000:
		tries += 1
		var x2: float = rng.randf_range(-470.0, 400.0)
		var z2: float = rng.randf_range(-380.0, 470.0)
		if not growable(x2, z2) or path_at(x2, z2) > 0.05 or slope_at(x2, z2) > 0.9 or FieldLand.scorch_at(x2, z2) > 0.5:
			continue
		# most bushes keep near a road or a wood's edge, where somebody will come by with a sword
		var w: float = FieldLand.wood_at(x2, z2)
		if FieldLand.road_info(x2, z2).x > 34.0 and (w < 0.15 or w > 0.8) and rng.randf() > 0.25:
			continue
		placed += 1
		var before: int = get_child_count()
		bush(x2, z2)
		WorldProps.cull_beyond(get_child(before), 110.0)


# ---------------------------------------------------------------- landmarks

## The Sunstone Circle at the crossroads: leaning standing stones around a great shard.
func _circle() -> void:
	var stone := Mats.toon(Color(0.60, 0.57, 0.58), {"outline": 0.025, "grain": 0.32, "grain_scale": 1.6, "moss_amount": 1.0, "shade_soft": 0.06})
	for k in 9:
		var a: float = TAU * k / 9.0
		var hgt: float = rng.randf_range(3.2, 5.6)
		var s := solid(ground(sin(a) * 11.0, cos(a) * 11.0) - Vector3(0, 0.4, 0))
		s.rotation = Vector3(rng.randf_range(-0.10, 0.10), a, rng.randf_range(-0.12, 0.12))
		block(s, Vector3(1.5, hgt, 0.9), Vector3(0, hgt * 0.5, 0), stone)
		if k % 3 == 0:
			block(s, Vector3(0.9, 0.5, 0.7), Vector3(rng.randf_range(-1.5, 1.5), 0.6, 1.4), stone, Vector3(0.3, 0.5, 0.2), false)
	var shard := solid(ground(0, 0))
	part(shard, MeshKit.gem(6, 0.5, 1.6, 0.5, 0.12), Mats.toon(Color(1.0, 0.72, 0.15), {"emission": Color(2.0, 1.0, 0.15), "spec": 1.0, "rim": 0.9, "outline": 0.03}), Vector3(0, 1.6, 0), Vector3(2.4, 2.4, 2.4))
	part(shard, MeshKit.column([[0.0, 2.2, 2.2], [0.4, 1.8, 1.8], [0.7, 1.2, 1.2]], 10), stone)
	cylinder_collider(shard, 1.4, 4.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.75, 0.3)
	glow.light_energy = 4.0
	glow.omni_range = 26.0
	glow.position = Vector3(0, 5, 0)
	shard.add_child(glow)
	signpost(5.5, 5.5, 0.8, "THE SUNSTONE CIRCLE\n\nWEST - Hearthvale, across the gorge. Tansy's ranch, the Burnt Keep and Kite Hill are along this road.\nEAST - Sunreach, City of the Dawn, past the Millbrook bridge.\nNORTH - the Cinder Slopes and the Pyre Pass.\nSOUTH - the fen, and Mirrormere.")
	for p: Vector2 in [Vector2(-18, 14), Vector2(20, -16), Vector2(16, 20)]:
		var c := Cinderling.new()
		c.position = ground(p.x, p.y) + Vector3(0, 0.04, 0)
		add_child(c)
	for k in 9:
		var a: float = TAU * k / 9.0 + 0.35
		sunstone(sin(a) * 6.0, cos(a) * 6.0, 5 if k % 3 == 0 else 1)


## The west wall of Sunreach: round towers, a great arched gate, shut.
func _town() -> void:
	var stone := Mats.toon(Color(0.80, 0.72, 0.60), {"outline": 0.03, "tile_size": 1.6, "grain": 0.22, "grain_scale": 1.2, "moss_amount": 0.5, "shade_soft": 0.06})
	var roof := Mats.toon(Color(0.70, 0.22, 0.16), {"color2": Color(0.45, 0.10, 0.10), "gradient": 1.0, "outline": 0.03, "grain": 0.35, "grain_scale": 3.0})
	var wood := Mats.toon(Color(0.40, 0.25, 0.15), {"outline": 0.02, "grain": 0.35, "grain_scale": 5.0})
	var gold := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.3, 0.15, 0.0), "outline": 0.015})
	var base_y: float = height_at(TOWN_X, 0.0) - 1.0
	var wall := solid(Vector3(TOWN_X, base_y, 0))
	for seg: Array in [[-WALL_HALF, -7.0], [7.0, WALL_HALF]]:
		var z0: float = seg[0]
		var z1: float = seg[1]
		var n: int = int((z1 - z0) / 5.5)
		for k in n:
			block(wall, Vector3(3.0, 11.0, 5.6), Vector3(0, 5.5, z0 + (k + 0.5) * (z1 - z0) / n), stone)
			if k % 2 == 0:
				block(wall, Vector3(3.4, 1.2, 2.2), Vector3(0, 11.5, z0 + (k + 0.5) * (z1 - z0) / n), stone, Vector3.ZERO, false)
	for z: float in [-WALL_HALF, -103.0, -72.0, -41.0, -9.5, 9.5, 41.0, 72.0, 103.0, WALL_HALF]:
		var tall: float = 19.0 if absf(z) < 10.0 else 15.0
		var t := solid(Vector3(TOWN_X, base_y, z))
		part(t, MeshKit.column([[0.0, 4.2, 4.2], [1.0, 3.7, 3.7], [tall - 1.2, 3.5, 3.5], [tall - 0.6, 4.2, 4.2], [tall, 4.2, 4.2]], 16), stone)
		part(t, MeshKit.column([[tall, 4.7, 4.7], [tall + 2.5, 2.8, 2.8], [tall + 6.5, 0.2, 0.2]], 16), roof)
		part(t, MeshKit.gem(6, 0.5, 1.0, 1.0, 0.1), gold, Vector3(0, tall + 7.2, 0), Vector3(0.7, 0.7, 0.7))
		cylinder_collider(t, 3.9, tall)
	# the gate: an arch between the two tall towers with heavy doors
	var arch := PackedVector3Array()
	var radii: Array = []
	for k in 13:
		var a: float = PI * k / 12.0
		arch.append(Vector3(-0.4, 7.0 + sin(a) * 4.2, -cos(a) * 5.6))
		radii.append(0.9)
	part(wall, MeshKit.tube(arch, radii, 10, Vector3.RIGHT), stone)
	block(wall, Vector3(3.0, 6.0, 12.0), Vector3(0, 14.0, 0), stone)
	block(wall, Vector3(0.7, 10.0, 11.4), Vector3(-0.6, 5.0, 0), wood)
	for z: float in [-3.0, 3.0]:
		for y: float in [2.5, 6.5]:
			block(wall, Vector3(0.9, 0.5, 5.0), Vector3(-0.7, y, z), gold, Vector3.ZERO, false)
	part(wall, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), Mats.toon(Color(1.0, 0.5, 0.1), {"emission": Color(2.4, 0.9, 0.1), "outline": 0.0}), Vector3(-1.6, 13.0, 0), Vector3(0.6, 2.0, 2.0))
	# rooftops peeking over the wall
	for k in 30:
		var z: float = rng.randf_range(-WALL_HALF + 8.0, WALL_HALF - 8.0)
		var deep: float = rng.randf_range(10.0, 95.0)
		var hgt: float = rng.randf_range(12.0, 20.0) + deep * 0.16
		var rad: float = rng.randf_range(2.5, 4.5) + deep * 0.03
		part(wall, MeshKit.column([[hgt - 6.0 - deep * 0.16, rad, rad], [hgt, rad, rad]], 10), stone, Vector3(deep, 0, z))
		part(wall, MeshKit.column([[hgt, rad + 0.5, rad + 0.5], [hgt + rad * 1.6, 0.1, 0.1]], 10), roof, Vector3(0, 0, 0)).position = Vector3(wall.get_child(wall.get_child_count() - 2).position.x, 0, z)
	villager(TOWN_X - 6.5, 4.0, -PI / 2.0, {"robe": Color(0.75, 0.20, 0.16), "hair": Color(0.2, 0.15, 0.12), "hat": "straw", "scale": 1.1}, [
		Villager.by_story([
			["night", "Gate Guard: \"We're closed until sunrise. I can't let anyone in after dark, not even you. You can wait by the fire over there, where it's safe.\""],
			["", "Gate Guard: \"The big gates are closed, but you can use the small door until sunset. Go on in. Our bell hasn't rung for weeks, so the Bellwarden is worried. Be nice to him.\""]]),
		"Gate Guard: \"If you're out here at night, go to the fire by the wall. The travelers there will look after you.\"",
	])
	signpost(TOWN_X - 9.0, -5.0, -PI / 2.0, "SUNREACH - City of the Dawn.\nThe big gates are closed by order of the Bellwarden.\nThe small door is open from sunrise to sunset.")


## Mount Pyre smoulders to the north; a rockslide has buried the pass.
func _mountain() -> void:
	var rock_mat := Mats.toon(Color(0.36, 0.30, 0.32), {"color2": Color(0.20, 0.14, 0.16), "gradient": 0.9, "outline": 0.0, "grain": 0.35, "grain_scale": 0.12, "shade_soft": 0.15})
	# (the mountain itself is raised by WorldField._horizon, tall enough to stand over the pass)
	if not GameState.flags.get("pyre_open", false):
		for k in 18:
			var x: float = rng.randf_range(-9.0, 9.0)
			var z: float = PASS_Z + rng.randf_range(-6.0, 4.0)
			var sc: float = rng.randf_range(1.6, 4.0)
			var r := MeshInstance3D.new()
			r.mesh = _rock_meshes[rng.randi() % _rock_meshes.size()]
			r.material_override = _rock_mat
			r.scale = Vector3(sc, sc * rng.randf_range(0.7, 1.1), sc)
			r.position = ground(x, z) + Vector3(0, sc * 0.3 + rng.randf_range(0.0, 2.5), 0)
			r.rotation = Vector3(rng.randf(), rng.randf() * TAU, rng.randf())
			add_child(r)
			_slide.append(r)
		_slide_wall = solid(ground(0, PASS_Z) + Vector3(0, 4.0, 0))
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(26.0, 14.0, 9.0)
		cs.shape = sh
		_slide_wall.add_child(cs)
	# the mouth of the pass, beyond the slide
	var cave := solid(ground(0, PASS_Z - 13.0))
	var arch := PackedVector3Array()
	var radii: Array = []
	for k in 13:
		var a: float = PI * k / 12.0
		arch.append(Vector3(-cos(a) * 4.5, sin(a) * 6.0, 0))
		radii.append(1.3)
	part(cave, MeshKit.tube(arch, radii, 8, Vector3.BACK), _rock_mat)
	block(cave, Vector3(8.0, 7.0, 0.6), Vector3(0, 3.0, -0.8), Mats.toon(Color(0.05, 0.03, 0.04), {"outline": 0.0, "rim": 0.0, "emission": Color(0.25, 0.06, 0.0)}), Vector3.ZERO, true)
	var onward := Interactable.new("Enter the Pyre Pass", 4.0, func() -> void: get_tree().call_group("main", "goto", "pyre"))
	onward.position = Vector3(0, 1.5, 1.5)
	cave.add_child(onward)
	signpost(11.0, PASS_Z + 11.0, 0.3, "NORTH: the Pyre Pass.\n\nRocks fell on the road, on the night the gate in Northvale lit up.\nThey are too big to dig out. Only a very hot fire could clear them.")


## The Flare burns the rockslide away and opens the road to Mount Pyre.
func on_flare(at: Vector3) -> void:
	if _slide.is_empty() or at.distance_to(ground(0, PASS_Z)) > 17.0:
		return
	GameState.flags["pyre_open"] = true
	GameState.save_game()
	Sfx.play("stone", -2.0, 0.7)
	for r in _slide:
		var tw := create_tween()
		tw.tween_interval(randf() * 0.5)
		tw.tween_property(r, "scale", Vector3.ZERO, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(r.queue_free)
	_slide.clear()
	_slide_wall.queue_free()
	GameState.set_objective("Enter the Pyre Pass")
	GameState.show_message("The rocks glow, and then they crumble away.\n\nThe Pyre Pass is open.")


## Heron's Watch: an old lookout on the north shore. A ramp winds to the top - and from the top,
## the island is one long glide away.
func _watchtower() -> void:
	var stone := Mats.toon(Color(0.72, 0.68, 0.60), {"outline": 0.03, "tile_size": 1.2, "grain": 0.22, "grain_scale": 1.4, "moss_amount": 0.9, "shade_soft": 0.06})
	var base: Vector3 = ground(TOWER.x, TOWER.y) - Vector3(0, 0.4, 0)
	var height: float = 13.5
	var t := solid(base)
	part(t, MeshKit.column([[0.0, 3.6, 3.6], [1.0, 3.25, 3.25], [height - 0.6, 3.2, 3.2], [height, 3.5, 3.5]], 20), stone)
	cylinder_collider(t, 3.2, height)
	# helical ramp
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var steps: int = 96
	var turns: float = 2.6
	for i in steps + 1:
		var f: float = float(i) / steps
		var a: float = PI * 0.5 + turns * TAU * f
		var y: float = 0.5 + (height - 0.5) * f
		verts.append(Vector3(cos(a) * 3.1, y, sin(a) * 3.1))
		verts.append(Vector3(cos(a) * 5.6, y, sin(a) * 5.6))
		uvs.append(Vector2(0, f))
		uvs.append(Vector2(1, f))
	for i in steps:
		for tri: Array in [[i * 2, i * 2 + 1, i * 2 + 2], [i * 2 + 1, i * 2 + 3, i * 2 + 2]]:
			var fn: Vector3 = (verts[tri[2]] - verts[tri[0]]).cross(verts[tri[1]] - verts[tri[0]])
			idx.append_array(PackedInt32Array(tri if fn.y > 0.0 else [tri[0], tri[2], tri[1]]))
	var ramp: ArrayMesh = MeshKit.build(verts, uvs, idx)
	var ramp_mat := Mats.toon(Color(0.62, 0.58, 0.52), {"outline": 0.0, "double_sided": true, "tile_size": 0.9, "grain": 0.2})
	part(t, ramp, ramp_mat)
	var rc := CollisionShape3D.new()
	rc.shape = ramp.create_trimesh_shape()
	(rc.shape as ConcavePolygonShape3D).backface_collision = true
	t.add_child(rc)
	var wood := Mats.toon(Color(0.42, 0.27, 0.16), {"outline": 0.012, "grain": 0.35, "grain_scale": 6.0})
	for i in range(0, steps + 1, 6):
		var f: float = float(i) / steps
		var a: float = PI * 0.5 + turns * TAU * f
		part(t, MeshKit.column([[-1.2, 0.09, 0.09], [1.0, 0.07, 0.07]], 6), wood, Vector3(cos(a) * 5.5, 0.5 + (height - 0.5) * f, sin(a) * 5.5))
	# the top: a beacon, and a plank pointing at the island
	part(t, MeshKit.column([[height, 0.5, 0.5], [height + 0.9, 0.35, 0.35], [height + 1.1, 0.8, 0.8]], 10), stone)
	for k in 3:
		part(t, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.15, 0.4, 0), Vector3(-0.1, 0.8, 0), Vector3(0, 1.3, 0), 6), MeshKit.taper(7, Vector2(0.25, 0.25), Vector2(0.3, 0.3), 0.3), 6), Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.2, 0.0), Vector3(0, height + 1.1, 0), Vector3.ONE, Vector3(0, k * 2.1, 0))
	var toward: Vector2 = (ISLE - TOWER).normalized()
	block(t, Vector3(1.6, 0.18, 4.6), Vector3(toward.x * 4.4, height - 0.05, toward.y * 4.4), wood, Vector3(0, atan2(toward.x, toward.y), 0))
	signpost(TOWER.x - 7.5, TOWER.y - 1.0, 0.6, "HERON'S WATCH\n\nThe ferryman kept his lamp here, and watched the island.\nIt is further than it looks. It always was.

No landing on the island: sheer rock all the way round. He never did say how he got ashore.")


## The island and the door down into the Mirrormere Shrine.
func _island() -> void:
	var stone := Mats.toon(Color(0.44, 0.56, 0.58), {"outline": 0.03, "tile_size": 1.1, "grain": 0.22, "grain_scale": 1.4, "moss_amount": 1.0, "moss": Color(0.20, 0.42, 0.34), "shade_soft": 0.06})
	var door := solid(ground(ISLE.x, ISLE.y + 2.0))
	door.rotation.y = PI
	door.set_meta("nobake", true)          # its doors swing
	for sx: float in [-1.0, 1.0]:
		block(door, Vector3(1.2, 4.0, 1.4), Vector3(sx * 2.0, 2.0, 0), stone)
		block(door, Vector3(1.1, 3.9, 2.8), Vector3(sx * 2.05, 1.95, 1.9), stone)
	block(door, Vector3(5.6, 1.1, 1.6), Vector3(0, 4.4, 0), stone)
	# a little house of stone behind it, over the head of the stair
	block(door, Vector3(5.2, 0.7, 3.2), Vector3(0, 4.15, 1.9), stone)
	block(door, Vector3(5.2, 4.0, 0.6), Vector3(0, 2.0, 3.3), stone)
	var inner := Mats.toon(Color(0.03, 0.08, 0.11), {"outline": 0.0, "rim": 0.0})
	part(door, MeshKit.shield_face(1.0, 1.5, 1.9, 0.02), inner, Vector3(0, 1.75, 2.94), Vector3.ONE, Vector3(0, PI, PI))
	var rim := Mats.toon(Color(0.30, 0.50, 0.50), {"outline": 0.012, "grain": 0.3, "grain_scale": 3.0, "spec": 0.4})
	part(door, MeshKit.shield_rim(1.04, 1.54, 1.96, 0.02, 0.10), rim, Vector3(0, 1.75, 2.90), Vector3.ONE, Vector3(0, PI, PI))
	part(door, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), Mats.toon(Color(0.4, 0.85, 1.0), {"emission": Color(0.6, 1.8, 2.6), "outline": 0.0}), Vector3(0, 4.45, -0.85), Vector3(0.7, 0.7, 0.3))
	var shut := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(2.8, 3.8, 0.4)
	shut.shape = slab
	shut.position = Vector3(0, 1.9, 0)
	door.add_child(shut)
	var leaves: Array = []
	for sx: float in [-1.0, 1.0]:
		leaves.append([_shrine_leaf(door, sx, rim), sx * 1.42])
	var enter := Interactable.new("Descend into the Mirrormere Shrine", 3.0, Callable())
	enter.position = Vector3(0, 1.4, -1.2)
	enter.action = func() -> void:
		Threshold.enter(self, "shrine", {"at": door.global_position, "way": door.global_basis.z, "leaves": leaves, "shut": [shut], "glow": Color(0.42, 0.86, 1.0), "warm": [[inner, Color(0.35, 1.15, 1.6)]], "deep": 1.8,
			"sounds": [[0.0, "stone", -4.0, 0.85], [0.5, "stone", -8.0, 1.05], [0.35, "splash", -14.0, 0.5], [0.6, "wisp", -12.0, 0.7]]})
	door.add_child(enter)
	DungeonFronts.lake(door, self)          # the temple it is the door of
	# sheer all the way round: nobody climbs out of the water here, she has to come down from above
	var crag := solid(Vector3(ISLE.x, 0, ISLE.y))
	part(crag, MeshKit.column([[-4.5, 10.6, 10.4], [-2.0, 10.0, 10.2], [-0.7, 9.7, 9.6], [0.3, 9.75, 9.5], [1.0, 9.35, 9.4], [1.27, 8.9, 8.9]], 17), _rock_mat)
	WorldProps.cyl(crag, 9.4, 5.75, Vector3(0, -4.5, 0))
	part(crag, MeshKit.blob(45, 0.16, 2.2), Mats.toon(Color(0.34, 0.54, 0.19), {"outline": 0.0, "rim": 0.0, "grain": 0.35, "grain_scale": 1.4}), Vector3(0, 1.27, 0), Vector3(7.7, 0.09, 7.5))      # turf, in a ragged mat
	for a: float in [1.55, 2.55, 3.65, 4.55, 5.45]:           # (clear of the temple, and of the grass in front of its doors)
		tree(ISLE.x + sin(a) * 7.7, ISLE.y + cos(a) * 7.7, 0.62, 0)
	for k in 6:
		var a: float = TAU * k / 6.0
		sunstone(ISLE.x + sin(a) * 6.0, ISLE.y - 1.0 + cos(a) * 6.0, 5)


## One leaf of the shrine's door: green bronze staves, with water cut across them and half of a drop at the edge.
func _shrine_leaf(door: Node3D, sx: float, rim: Material) -> Node3D:
	var hinge := Node3D.new()
	hinge.position = Vector3(sx * 1.38, 0.05, 0.0)
	door.add_child(hinge)
	var bronze := Mats.toon(Color(0.16, 0.34, 0.34), {"color2": Color(0.07, 0.16, 0.20), "gradient": 1.0, "outline": 0.010, "spec": 0.5, "grain": 0.45, "grain_scale": 4.0, "moss_amount": 0.4})
	var gold := Mats.toon(Color(0.86, 0.70, 0.36), {"spec": 0.8, "outline": 0.010, "grain": 0.25, "grain_scale": 5.0})
	for k in 4:
		part(hinge, MeshKit.round_box(Vector3(0.335, 3.74, 0.20 + 0.03 * (k % 2)), 0.05, 0.02, k + 3), bronze, Vector3(-sx * (0.18 + k * 0.342), 1.88, 0))
	for sz: float in [-1.0, 1.0]:
		for y: float in [0.45, 3.30]:
			part(hinge, MeshKit.round_box(Vector3(1.34, 0.20, 0.07), 0.03, 0.02, int(y * 5.0)), rim, Vector3(-sx * 0.68, y, sz * 0.135))
			for k in 3:
				part(hinge, ball, gold, Vector3(-sx * (0.22 + k * 0.45), y, sz * 0.18), Vector3(0.05, 0.05, 0.035))
		for row in 4:                     # water
			var pts := PackedVector3Array()
			for i in 13:
				var x: float = 0.06 + 1.26 * i / 12.0
				pts.append(Vector3(-sx * x, 0.86 + row * 0.27 + 0.055 * sin(x * 9.4 + row * 1.6), sz * 0.135))
			var fat: Array = []
			fat.resize(13)
			fat.fill(Vector2(0.032, 0.024))
			part(hinge, MeshKit.tube(pts, fat, 6, Vector3.UP), gold if row == 3 else rim)
		var drop := PackedVector3Array()  # half of a drop, that the two leaves make between them
		var dr: Array = []
		for i in 13:
			var t: float = PI * i / 12.0
			drop.append(Vector3(-sx * (1.37 - 0.30 * sin(t) * pow(sin(t * 0.5), 1.2)), 2.92 - 0.42 * (1.0 - cos(t)), sz * 0.15))
			dr.append(0.040)
		part(hinge, MeshKit.tube(drop, dr, 7, Vector3.BACK), gold)
	part(hinge, MeshKit.ring(0.13, 0.13, Vector2(0.026, 0.026), 18), gold, Vector3(-sx * 1.18, 1.80, -0.20), Vector3.ONE, Vector3(PI * 0.5 + 0.12, 0, 0))
	return hinge


## Mirrormere: a drowned dock and a boat that has seen better days.
func _lake() -> void:
	var wood := Mats.toon(Color(0.46, 0.32, 0.20), {"outline": 0.015, "grain": 0.35, "grain_scale": 6.0})
	var dock := solid(Vector3(0, -0.2, 0))
	for k in 10:
		block(dock, Vector3(2.4, 0.14, 0.9), Vector3(rng.randf_range(-0.08, 0.08), 0.0 - maxf(0.0, k - 6.0) * 0.16, LAKE.y - 47.5 + k * 0.95), wood, Vector3(rng.randf_range(-0.04, 0.04), rng.randf_range(-0.05, 0.05), 0.0))
	for z: float in [LAKE.y - 47.0, LAKE.y - 43.0, LAKE.y - 39.0]:
		for sx: float in [-1.2, 1.2]:
			part(dock, MeshKit.column([[-3.0, 0.12, 0.12], [1.0, 0.10, 0.10]], 8), wood, Vector3(sx, 0, z))
	var boat := Node3D.new()
	boat.position = Vector3(6.0, -0.55, LAKE.y - 34.0)
	boat.rotation = Vector3(0.1, 0.7, 0.35)
	add_child(boat)
	part(boat, MeshKit.shaped_column([[-2.2, 0.05, 0.3, 0.02], [-1.6, 0.7, 0.5, 0.1], [0.0, 0.95, 0.6, 0.1], [1.6, 0.7, 0.5, 0.1], [2.3, 0.05, 0.35, 0.02]], 14), wood, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	signpost(-3.0, LAKE.y - 49.5, 0.0, "MIRRORMERE\n\nThe ferry has stopped running, because the water has gone still.\nPeople say there is something under the lake.")
	for k in 8:
		var a: float = TAU * k / 8.0
		if height_at(LAKE.x + sin(a) * 49.0, LAKE.y + cos(a) * 49.0) > 0.1:
			tree(LAKE.x + sin(a) * 49.0, LAKE.y + cos(a) * 49.0, 1.3, 1)


func _wayside() -> void:
	villager(-139.0, 5.0, -1.2, {"robe": Color(0.25, 0.45, 0.50), "hair": Color(0.80, 0.30, 0.12), "hat": "straw"}, [
		func() -> String: return (get_node("WorldField") as WorldField).give_parcel(),
		"Peddler Voss: \"Did you just fly across the gorge? I heard stories about people from Hearthvale doing that, but I never believed them!\"",
		"Peddler Voss: \"Do you want to get to the island? There's an old watchtower on the north shore of Mirrormere, called Heron's Watch. I think you could glide over from the top.\"",
		"Peddler Voss: \"I've seen a lot of old doors on my travels, and they all have the same red-haired girl painted on them. My grandmother said her own grandmother met that girl once.\"",
		func() -> String: return (get_node("WorldField") as WorldField).give_parcel(),
	])
	var wood := Mats.toon(Color(0.46, 0.32, 0.20), {"outline": 0.015, "grain": 0.35, "grain_scale": 6.0})
	var camp := solid(ground(-141.0, 7.5))
	part(camp, MeshKit.column([[0.0, 1.5, 1.5], [1.9, 0.05, 0.05]], 6), Mats.toon(Color(0.82, 0.70, 0.48), {"outline": 0.02, "grain": 0.3, "grain_scale": 5.0}))
	part(camp, MeshKit.column([[0.0, 0.5, 0.5], [0.12, 0.4, 0.4]], 10), _rock_mat, Vector3(2.6, 0, -0.8))
	for k in 3:
		part(camp, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.1, 0.3, 0), Vector3(-0.1, 0.55, 0), Vector3(0, 0.8, 0), 6), MeshKit.taper(7, Vector2(0.14, 0.14), Vector2(0.17, 0.17), 0.3), 6), Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.2, 0.0), Vector3(2.6, 0.1, -0.8), Vector3.ONE, Vector3(0, k * 2.1, 0))
	cylinder_collider(camp, 1.3, 1.6)
	block(camp, Vector3(0.7, 0.5, 0.5), Vector3(-2.0, 0.25, 0.6), wood)
	signpost(WEST_X + 24.0, 4.5, PI / 2.0, "SUNREACH FIELD\n\nWest: the gorge, and Hearthvale.\nEast: the Sunstone Circle, and then Sunreach. It is a long walk.\nStay on the road. There are cinderlings in the grass.")
	for c: Array in [["field_west", Vector2(-222, -96)], ["field_east", Vector2(214, 128)]]:
		var q: Vector2 = c[1]
		var cage := CagedPhoenix.new(c[0])
		cage.position = ground(q.x, q.y)
		add_child(cage)
		for k in 2:
			var guard := Cinderling.new()
			guard.position = ground(q.x + 2.5 - k * 5.0, q.y + 2.0) + Vector3(0, 0.04, 0)
			add_child(guard)
	# lamps along the two great roads, and the first stretch of the others
	for road: Array in [["west", 26.0, 42.0], ["east", 30.0, 42.0], ["north", 40.0, 120.0], ["south", 40.0, 120.0]]:
		var d: float = road[1]
		var k := 0
		while d < FieldLand.road_length(road[0]) - 16.0:
			var q: Vector2 = on_road(road[0], d, 4.6 if k % 2 == 0 else -4.6)
			if absf(q.x - FieldLand.BRIDGE.x) > 16.0:
				lantern(q.x, q.y)
			d += float(road[2])
			k += 1
	for p: Vector2 in [Vector2(-270, -90), Vector2(-210, 120), Vector2(-120, -165), Vector2(135, -120), Vector2(210, 90), Vector2(180, -210), Vector2(-60, 180), Vector2(285, -30)]:
		if height_at(p.x, p.y) < 0.2:
			continue
		var c := Cinderling.new()
		c.position = ground(p.x, p.y) + Vector3(0, 0.04, 0)
		add_child(c)
	var birds := 0
	while birds < 9:
		var bx: float = rng.randf_range(-380.0, 300.0)
		var bz: float = rng.randf_range(-180.0, 260.0)
		if not growable(bx, bz) or slope_at(bx, bz) > 0.6:
			continue
		birds += 1
		var b := TruePhoenix.new()
		b.position = ground(bx, bz) + Vector3(0, 0.2, 0)
		add_child(b)
	var placed := 0
	var tries := 0
	while placed < 170 and tries < 4000:
		tries += 1
		var x: float = rng.randf_range(-440.0, 370.0)
		var z: float = rng.randf_range(-360.0, 440.0)
		if growable(x, z) and slope_at(x, z) < 0.9:
			placed += 1
			var roll: float = rng.randf()
			sunstone(x, z, 20 if roll > 0.94 else (5 if roll > 0.7 else 1))
			var stone: Node = get_child(get_child_count() - 1)
			stone.ready.connect(WorldProps.cull_beyond.bind(stone, 90.0))      # a glint in the grass is not seen from a mile off
