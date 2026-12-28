class_name MountPyre
extends Outdoor
## Mount Pyre: the climb from Sunreach Field to the door of the Pyre Forge, with the mining town of Cinderford half-way.
##   pyre_land.gd   the shape of it                    pyre_kit.gd    what it is built from
##   pyre_town.gd   Cinderford: houses, people, shop, baths, errands
##   pyre_water.gd  the old water-way, the great wheel and the lift (the main thread)
##   pyre_road.gd   the lower road, the high road, the crater, the Forge's door, the short ways down, the secrets
##   pyre_vent.gd   vents and falling rocks            pyre_ride.gd   being carried: buckets, the ash-board
##   pyre_mine.gd   Number Two (class PyreMine, area "mine"): a small dungeon in the old workings
##
## Kept in GameState.flags, all "py_...": arrived, met, gate (the tarn's ice), board1, board2 (0 / 1), trough (0 asked for,
## 1 she has it, 2 fitted), ice, wheel (the lift runs) - hat (bought) - bath, tally (errands) - door, lookout, after,
## tank, bridge (held), s* (sunstones) - and the usual cache_py_*, freed_pyre_crater. The mine keeps dng_mine.
## Once she has ash form (or "forge_boss") the mountain is warm again, and everything works by itself.

const L := preload("res://scripts/world/pyre_land.gd")
const K := preload("res://scripts/world/pyre_kit.gd")
const FAR_CLIP := 3200.0

var haze := 0.26
var warm := false                        # the Forge is lit
var spots: Dictionary = {}               # name -> [place, facing]
var town: PyreTown
var water_: PyreWater
var road: PyreRoad
var _ground_mat: ShaderMaterial
var _pool_mats: Array[ShaderMaterial] = []
var _ways: Array = []                    # [where, how near, area]
var _lifting := false
var _lap_at := 0
var _cam: Camera3D
var _cam_far := 0.0
var _range_mat: StandardMaterial3D
var _late: Array[CPUParticles3D] = []


static func is_warm() -> bool:
	return GameState.has_item("ashform") or GameState.flag("forge_boss")


func _init() -> void:
	_lap_at = Time.get_ticks_msec()
	L.ensure()
	size = L.SIZE
	res = L.RES
	kill_y = -12.0
	warm = is_warm()
	if GameState.flags.has("dng_forge"):
		GameState.flags["py_wheel"] = true          # (a save from before there was a mountain here: she has been up already)
	setup(1733)
	set_meta("music", "town")
	add_to_group("swim_area")
	lap("land")
	build_terrain()
	lap("ground")
	_growth()
	lap("growth")
	_vista()
	lap("vista")
	water_ = PyreWater.new(self)
	add_child(water_)
	lap("water")
	town = PyreTown.new(self)
	add_child(town)
	lap("town")
	road = PyreRoad.new(self)
	add_child(road)
	lap("road")
	_foes()
	_finds()
	WorldProps.cull_small_things(self)
	for n: Node3D in [self, water_, town, road]:
		WorldProps.merge_static(n, [], 0, -1, 40.0)
	lap("merging")
	places = [[Vector2(0, 6), 46.0, "cinderford"], [L.CRATER, 26.0, "pyre_crater"], [L.COURT, 12.0, "forge_door"], [Vector2(-28, 40), 13.0, "pyre_workings"]]
	life = WorldLife.new(self, {"butterflies": 8, "fireflies": 14, "clouds": 3, "flocks": [Vector2(-52, 74), Vector2(24, 80), Vector2(14, 12)],
		"water": [[L.TARN, 14.0], [Vector2(-14, -13), 12.0], [L.BATH, 9.0]],
		"night_foes": [[Vector2(-64, 88), "wisp"], [Vector2(44, 76), "wisp"], [Vector2(44, -44), "cinder"], [Vector2(10, -72), "moth"]]})
	life.cfg["ash"] = [Vector2(0, -90), 0.0, 80.0]
	add_child(life)
	# flakes, not squares
	var flake := QuadMesh.new()
	flake.size = Vector2(0.12, 0.12)
	flake.material = FoeKit._soft_dot()
	life._ash.mesh = flake
	exit_to("field", 8.0, 125.0, 6.0)
	lap("life")


func lap(what: String) -> void:
	if OS.get_cmdline_user_args().has("laps"):
		print("       %-16s %d ms" % [what, Time.get_ticks_msec() - _lap_at])
		_lap_at = Time.get_ticks_msec()


func _ready() -> void:
	if warm and not GameState.flag("py_after"):
		GameState.flags["py_after"] = true
		GameState.flags["py_arrived"] = true
		say("The ground is warm again. You can feel it through your boots, and there is smoke coming from every chimney.\n---\nFlick: \"The whole town is warm now! I bet they've all got the kettle on.\"")
	elif not GameState.flag("py_arrived"):
		GameState.flags["py_arrived"] = true
		say("The road winds up the mountain. Far above, you can see roofs and a huge wheel, but no smoke at all.\n---\nFlick: \"Isn't this a volcano? Volcanoes are supposed to be hot. So why is it so cold here?\"")
	goal()


## The errand of the moment, in words that point at the next clue.
func goal() -> void:
	if not is_inside_tree() or warm:
		return
	var t := "Climb the mountain road to Cinderford"
	if GameState.flag("py_door"):
		t = "See what's inside the mountain"
	elif GameState.flag("py_wheel"):
		t = "The lift is running"
	elif water_ != null and GameState.flag("py_met"):
		t = water_.goal()
	elif GameState.flag("seen_cinderford"):
		t = "Look around Cinderford"
	GameState.set_objective(t)


func say(t: String) -> void:
	for chunk: String in t.split("\n---\n"):
		if chunk.strip_edges() != "":
			GameState.show_message(chunk)


func errand(id: String, state: int, title: String) -> void:
	if GameState.QUESTS.has(id):
		GameState.set_quest(id, state)
		return
	GameState.flags["q_" + id] = state
	GameState.toast(("New errand: " if state == 1 else "Errand done: ") + title)
	if state == 2:
		Sfx.play("quest", -8.0)


func main_node() -> Node:
	for n in get_tree().get_nodes_in_group("main"):
		if "weather_dim" in n:
			return n
	return null


# ---------------------------------------------------------------- the ground

func height_at(x: float, z: float) -> float:
	return L.height(x, z)


func path_at(x: float, z: float) -> float:
	return L.lie(x, z).r


func growable(x: float, z: float) -> bool:
	return L.lie(x, z).g > 0.35 and not (absf(x) < 60.0 and z < 29.0 and z > -14.0) and L.beyond(x, z) < 8.0


func grass_tones() -> Array[Color]:
	return [Color(0.26, 0.30, 0.15), Color(0.36, 0.36, 0.18)]


func surface_at(p: Vector3) -> String:
	if p.y > height_at(p.x, p.z) + 0.25:
		for z: Array in surface_zones:
			var c: Vector2 = z[0]
			if Vector2(p.x - c.x, p.z - c.y).length() < float(z[1]):
				return str(z[2])
		return "stone"
	var c2: Color = L.lie(p.x, p.z)
	return "stone" if c2.r > 0.5 else ("grass" if c2.g > 0.6 else "dirt")


func build_terrain() -> void:
	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = load("res://shaders/pyre_ground.gdshader")
	_ground_mat.set_shader_parameter("heat", 1.15 if warm else 0.62)
	_ground_mat.set_shader_parameter("frost", 0.0 if warm else 1.0)
	var body := StaticBody3D.new()
	body.set_meta("nobake", true)
	# in tiles, so that what is behind her is not drawn; normals are worked out over the whole of it first
	var n: int = L.N
	var nrm := PackedVector3Array()
	nrm.resize(n * n)
	for j in n:
		for i in n:
			var a: float = L._h[j * n + maxi(i - 1, 0)] - L._h[j * n + mini(i + 1, n - 1)]
			var b: float = L._h[maxi(j - 1, 0) * n + i] - L._h[mini(j + 1, n - 1) * n + i]
			nrm[j * n + i] = Vector3(a, L.CELL * 2.0, b).normalized()
	var tile := 32
	var faces := PackedVector3Array()
	for tj in L.RES / tile:
		for ti in L.RES / tile:
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var uvs := PackedVector2Array()
			var cols := PackedColorArray()
			var idx := PackedInt32Array()
			for j2 in tile + 1:
				for i2 in tile + 1:
					var gi: int = ti * tile + i2
					var gj: int = tj * tile + j2
					verts.append(Vector3(gi * L.CELL - L.HALF, L._h[gj * n + gi], gj * L.CELL - L.HALF))
					norms.append(nrm[gj * n + gi])
					uvs.append(Vector2(gi, gj))
					cols.append(L._c[gj * n + gi])
			for j3 in tile:
				for i3 in tile:
					var k: int = j3 * (tile + 1) + i3
					idx.append_array(PackedInt32Array([k, k + 1, k + tile + 1, k + 1, k + tile + 2, k + tile + 1]))
			var arr: Array = []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = verts
			arr[Mesh.ARRAY_NORMAL] = norms
			arr[Mesh.ARRAY_TEX_UV] = uvs
			arr[Mesh.ARRAY_COLOR] = cols
			arr[Mesh.ARRAY_INDEX] = idx
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = _ground_mat
			body.add_child(mi)
			faces.append_array(mesh.get_faces())
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	body.set_meta("terrain", true)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


## Many of one thing, drawn at once, in pieces of country. Returns where each went: [MultiMesh, index].
func batch(mesh: Mesh, mat: Material, xf: Array, reach: float = 0.0) -> Array:
	var cells: Dictionary = {}
	var went: Array = []
	for t: Transform3D in xf:
		var key := Vector2i(int(floor(t.origin.x / 48.0)), int(floor(t.origin.z / 48.0)))
		if not cells.has(key):
			cells[key] = []
		went.append([key, (cells[key] as Array).size()])
		(cells[key] as Array).append(t)
	var drawn: Dictionary = {}
	for key2: Vector2i in cells:
		var list: Array = cells[key2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		drawn[key2] = mm
		var mid: Vector3 = (list[0] as Transform3D).origin
		for i in list.size():
			var t2: Transform3D = list[i]
			mm.set_instance_transform(i, Transform3D(t2.basis, t2.origin - mid))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.position = mid
		if reach > 0.0:
			mmi.visibility_range_end = reach
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	for e: Array in went:
		e[0] = drawn[e[0]]
	return went


## Where nothing may be scattered: everything that is built or has to be stood on.
func _clear(p: Vector2, r: float) -> bool:
	for w: Array in [[Vector2(8, 112), 9.0], [Vector2(20, 99), 7.0], [L.MINE + Vector2(0, 5), 9.0], [L.TARN, 13.0], [L.COURT, 14.0], [Vector2(88, 60), 8.0], [Vector2(-104, 34), 7.0], [L.THUMB, 6.0], [Vector2(-57, 40.5), 7.5], [Vector2(20, 38.4), 6.0], [Vector2(14, 62), 4.0], [Vector2(-26, 37), 4.0], [Vector2(-50, 75), 6.0], [Vector2(-18, -36), 8.0]]:
		if p.distance_to(w[0]) < float(w[1]) + r:
			return false
	return not (absf(p.x) < 64.0 and p.y < 31.0 and p.y > -26.0)


func _growth() -> void:
	build_grass(126.0, 1.5)
	_grass_mat.set_shader_parameter("ground_color", Color(0.29, 0.29, 0.17))
	_grass_mat.set_shader_parameter("root_color", Color(0.13, 0.13, 0.08))
	_grass_mat.set_shader_parameter("tip_color", Color(0.52, 0.50, 0.27))
	_grass_mat.set_shader_parameter("dry_amount", 0.7)
	var pines: Array = [[], [], []]
	var trunks: Array = []
	var snags: Array = [[], []]
	var felled: Array = []         # [tree, which pine, its place among them, its place among the trunks]
	var dead_at: Array = []        # [tree, which snag, its place among them]
	var heather: Array = []
	var stones: Array = []
	var trees := Grove.new()
	add_child(trees)
	var made: Array[Vector2] = []
	for i in 5200:
		var x: float = rng.randf_range(-124.0, 124.0)
		var z: float = rng.randf_range(-118.0, 126.0)
		var p := Vector2(x, z)
		var lie: Color = L.lie(x, z)
		if lie.r > 0.06 or not _clear(p, 0.0):
			continue
		var st: float = L.steep(x, z)
		var g := L.ground(x, z)
		var roll: float = rng.randf()
		if roll < 0.30:
			# pines low down, thinning out as it climbs; what stands higher than that is dead
			if st > 1.1 or L.rnd(x, z, 1.4) < -0.10:
				continue
			var near := false
			for m in made:
				if m.distance_squared_to(p) < 14.0:
					near = true
					break
			if near:
				continue
			if g.y < 17.0 + 8.0 * L.rnd(x, z, 2.0) and made.size() < 175:
				made.append(p)
				var tall: float = rng.randf_range(6.0, 12.5) * (1.0 - clampf(g.y / 60.0, 0.0, 0.4))
				var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_euler(Vector3(rng.randf_range(-0.04, 0.04), 0, rng.randf_range(-0.04, 0.04))) * Basis.from_scale(Vector3(tall, tall, tall)), g - Vector3(0, 0.2, 0))
				var sort: int = rng.randi() % 3
				(pines[sort] as Array).append(xf)
				var t: Grove.Stem = trees.add(Transform3D(xf.basis.orthonormalized(), g), PackedVector3Array([Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(0, tall * 0.3, 0), Vector3(0, tall * 0.9, 0)]), [tall * 0.034, tall * 0.032, tall * 0.022, tall * 0.006], K.mat("needles"), 6 + made.size() % 3)
				t.top = [[K.pine_mesh(sort), xf, null]]
				t.shapes.append(CollisionShape3D.new())
				felled.append([t, sort, pines[sort].size() - 1, trunks.size()])
				trunks.append(xf)
				var cs: CollisionShape3D = t.shapes[0]
				var cy := CylinderShape3D.new()
				cy.radius = tall * 0.026
				cy.height = tall * 0.8
				cs.shape = cy
				cs.position = g + Vector3(0, tall * 0.4, 0)
				trees.add_child(cs)
			elif g.y > 14.0 and (snags[0] as Array).size() + (snags[1] as Array).size() < 46 and roll < 0.10 and L.beyond(x, z) < 1.0:
				made.append(p)
				var t2: float = rng.randf_range(2.6, 5.5)
				var sx := Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_euler(Vector3(rng.randf_range(-0.16, 0.16), 0, rng.randf_range(-0.16, 0.16))) * Basis.from_scale(Vector3(t2, t2, t2)), g)
				# dead and dry: it stands in her way like any tree, and three or four blows snap it
				var dead: Grove.Stem = trees.add(Transform3D(sx.basis.orthonormalized(), g), PackedVector3Array([Vector3(0, -0.05, 0) * t2, Vector3(0.02, 0.4, 0.01) * t2, Vector3(-0.02, 0.75, 0.02) * t2, Vector3(0.05, 1.0, 0) * t2]), [t2 * 0.050, t2 * 0.036, t2 * 0.023, t2 * 0.004], null, 3 + i % 2)
				dead.top = [[K.snag_mesh(i % 2), sx, K.mat("dead")]]
				dead_at.append([dead, i % 2, (snags[i % 2] as Array).size()])
				(snags[i % 2] as Array).append(sx)
				var ds := CollisionShape3D.new()
				var dc := CylinderShape3D.new()
				dc.radius = t2 * 0.045
				dc.height = t2 * 0.8
				ds.shape = dc
				ds.position = g + Vector3(0, t2 * 0.4, 0)
				trees.add_child(ds)
				dead.shapes.append(ds)
		elif roll < 0.62:
			if lie.g > 0.2 and st < 1.0:
				var s: float = rng.randf_range(0.6, 1.3)
				heather.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * rng.randf_range(0.7, 1.1), s)), g - Vector3(0, 0.03, 0)))
		elif st < 1.6:
			var s2: float = pow(rng.randf(), 3.0) * 0.55 + 0.10
			stones.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())) * Basis.from_scale(Vector3(s2, s2 * 0.8, s2)), g - Vector3(0, s2 * 0.10, 0)))
	var went: Array = []
	for v in 3:
		went.append(batch(K.pine_mesh(v), K.mat("needles"), pines[v]))
	var boles: Array = batch(MeshKit.tube(PackedVector3Array([Vector3(0, -0.02, 0), Vector3(0.004, 0.3, 0), Vector3(0, 0.9, 0)]), [0.032, 0.022, 0.006], 7), K.mat("bark"), trunks)
	for e: Array in felled:
		(e[0] as Grove.Stem).drawn = [went[int(e[1])][int(e[2])], boles[int(e[3])]]
	var bare: Array = []
	for v2 in 2:
		bare.append(batch(K.snag_mesh(v2), K.mat("dead"), snags[v2]))
	for e3: Array in dead_at:
		(e3[0] as Grove.Stem).drawn = [bare[int(e3[1])][int(e3[2])]]
	batch(CanyonKit.plant("py_heather", 26, 0.36, 0.013, 0.55), K.mat("heather"), heather, 80.0)
	batch(K._stone_mesh(2), K.mat("rock_plain"), stones, 90.0)
	# boulders come to rest under the cliffs
	for k in 74:
		var a: float = rng.randf_range(-98.0, 94.0)
		var row: int = k % 4
		var z2: float = [L.tab(L.LEG2_Z, a) + 12.0, 33.5 + rng.randf() * 2.0, L.tab(L.LEG4_Z, a) + 11.0, 90.0][row] + rng.randf_range(-1.0, 3.0)
		var q := Vector2(a, z2)
		if not _clear(q, 2.0) or L.lie(a, z2).r > 0.02 or L.steep(a, z2) > 0.9 or L.beyond(a, z2) > -2.0:
			continue
		K.boulder(self, L.ground(a, z2), 0.4 + 1.3 * pow(rng.randf(), 2.0))
	# broken teeth along the arms and the top
	for k2 in 44:
		var f: float = k2 / 44.0
		var z3: float = lerpf(112.0, -104.0, f)
		var sx: float = -1.0 if k2 % 2 == 0 else 1.0
		var x3: float = (-103.0 if sx < 0.0 else 100.0) + sx * rng.randf_range(5.0, 11.0)
		while L.beyond(x3, z3) > 9.0:
			x3 -= sx * 2.0
		if absf(x3) < 122.0:
			K.crag(self, L.ground(x3, z3), rng.randf_range(4.0, 9.0), rng.randf_range(1.5, 3.0), false)
	for e: Array in [[-22, -119, 12, 4.2], [-9, -121, 19, 4.6], [9, -121, 15, 4.4], [21, -118, 10, 3.8], [47, -104, 9, 3.0], [-40, -120, 9, 3.4]]:
		K.crag(self, L.ground(e[0], e[1]), e[2], e[3], true)


# ---------------------------------------------------------------- what can be seen from here

## Sunreach Field, all of it, as it lies: the same land she walked over, a long way down.
func _vista() -> void:
	FieldLand.ensure()
	var hold := Node3D.new()
	hold.name = "Vista"
	add_child(hold)
	var oz: float = 126.0 - FieldLand.PASS_Z
	var down: float = -FieldLand.height(0, FieldLand.PASS_Z) - 0.6
	for part_: int in 2:
		var cell: float = 20.0 if part_ == 0 else 100.0
		var half: float = 520.0 if part_ == 0 else 2400.0
		var n: int = int(half * 2.0 / cell) + 1
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		for j in n:
			for i in n:
				var x: float = i * cell - half
				var z: float = j * cell - half
				var h: float
				var c: Color
				if part_ == 0:
					h = FieldLand.height(x, z)
					c = FieldLand.COL[clampi(j * 8, 0, FieldLand.N - 1) * FieldLand.N + clampi(i * 8, 0, FieldLand.N - 1)]
					if z < FieldLand.PASS_Z + 90.0 and absf(x) > 36.0:
						h = minf(h, 12.0)
					var w: float = FieldLand.wood_at(x, z)
					h += w * 5.0
					c = c.lerp(Color(0.13, 0.22, 0.08).srgb_to_linear(), clampf(w, 0.0, 1.0) * 0.75)
				else:
					h = WorldHorizon.skirt_height(x, z) if absf(x) <= 1800.0 and absf(z) <= 1800.0 else 20.0
					# (the mountain itself stands here: nothing may come up through it)
					h = lerpf(-40.0, h, clampf(maxf(absf(x) - 260.0, z - FieldLand.PASS_Z + 40.0) / 300.0, 0.0, 1.0))
					c = Color(0.36, 0.48, 0.25).lerp(Color(0.48, 0.50, 0.40), clampf(h / 160.0, 0.0, 1.0)).srgb_to_linear()
				verts.append(Vector3(x, h + down - (4.0 if part_ == 1 else 0.0), z + oz))
				uvs.append(Vector2(i, j))
				cols.append(c)
		for j2 in n - 1:
			for i2 in n - 1:
				var x0: float = i2 * cell - half
				var z0: float = j2 * cell - half
				if (part_ == 0 and z0 + cell * 0.5 < FieldLand.PASS_Z) or (part_ == 1 and absf(x0 + cell * 0.5) < 460.0 and z0 + cell * 0.5 < 460.0 and z0 > FieldLand.PASS_Z):
					continue
				var a: int = j2 * n + i2
				idx.append_array(PackedInt32Array([a, a + 1, a + n, a + 1, a + n + 1, a + n]))
		var mi := part(hold, MeshKit.build(verts, uvs, idx, cols), Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 0.0, "shade_soft": 0.35, "grain": 0.2, "grain_scale": 0.06}))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.30, 0.56, 0.70)
	wm.roughness = 0.15
	wm.metallic = 0.3
	var wy: float = FieldLand.WATER_Y + down
	var sea := part(hold, MeshKit.build(PackedVector3Array([Vector3(-2400, wy, oz - 300), Vector3(2400, wy, oz - 300), Vector3(2400, wy, oz + 2400), Vector3(-2400, wy, oz + 2400)]), PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), PackedInt32Array([0, 1, 2, 0, 2, 3])), wm)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the Roost in the west, and the Dawnbell's tower in the east: what she knows it by
	var roost := Node3D.new()
	roost.position = Vector3(-800, 14 + down, oz)
	roost.scale = Vector3.ONE * 2.5
	hold.add_child(roost)
	part(roost, MeshKit.tube(MeshKit.bezier(Vector3(0, -20, 0), Vector3(3, 22, 0), Vector3(-4, 40, 2), Vector3(1, 58, 0), 6), [12.0, 9.5, 8.0, 6.6, 5.4, 4.4, 3.4], 9), Mats.toon(Color(0.40, 0.25, 0.17), {"outline": 0.0}))
	for k in 11:
		var a2: float = k * 2.4
		var cm := StandardMaterial3D.new()
		cm.albedo_color = [Color(0.92, 0.36, 0.08), Color(0.80, 0.16, 0.08), Color(0.98, 0.62, 0.12)][k % 3]
		cm.emission_enabled = true
		cm.emission = cm.albedo_color
		cm.emission_energy_multiplier = 0.4
		var r: float = 28.0 * sqrt(k / 11.0)
		part(roost, _canopy[k % 5], cm, Vector3(sin(a2) * r, 60.0 + 6.0 * sin(k * 1.7), cos(a2) * r), Vector3(17, 12, 17))
	var stone := Mats.toon(Color(0.84, 0.76, 0.64), {"outline": 0.0})
	var roof := Mats.toon(Color(0.70, 0.22, 0.16), {"outline": 0.0})
	var city := Node3D.new()
	city.position = Vector3(FieldLand.TOWN_X, FieldLand.BASE + down, oz)
	hold.add_child(city)
	block(city, Vector3(4, 13, 240), Vector3(0, 6, 0), stone, Vector3.ZERO, false)
	part(city, MeshKit.column([[0.0, 8.0, 8.0], [50.0, 5.4, 5.4], [52.0, 7.0, 7.0], [58.0, 7.0, 7.0]], 10), stone, Vector3(74, 0, -6))
	part(city, MeshKit.column([[58.0, 8.2, 8.2], [64.0, 5.0, 5.0], [76.0, 0.3, 0.3]], 10), roof, Vector3(74, 0, -6))
	for k2 in 26:
		var z4: float = -108.0 + 216.0 * K.rnd(k2)
		var x4: float = 12.0 + 150.0 * K.rnd(k2 + 50.0)
		var tall: float = 14.0 + 16.0 * K.rnd(k2 + 90.0) + x4 * 0.08
		part(city, MeshKit.column([[0.0, 5.0, 5.0], [tall, 4.6, 4.6]], 7), stone, Vector3(x4, 0, z4))
		part(city, MeshKit.column([[tall, 5.8, 5.8], [tall + 7.0, 0.1, 0.1]], 7), roof, Vector3(x4, 0, z4))
	WorldProps.bake(city)
	# ranges all the way round, pale with distance
	_range_mat = StandardMaterial3D.new()
	_range_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_range_mat.albedo_color = Color(0.62, 0.66, 0.80)
	_range_mat.disable_fog = true
	var xf: Array = []
	for k3 in 46:
		var a3: float = TAU * k3 / 46.0
		var hgt: float = 260.0 + 330.0 * K.rnd(k3 * 3.0)
		var w2: float = hgt * (1.1 + 0.7 * K.rnd(k3 * 7.0))
		xf.append(Transform3D(Basis(Vector3.UP, k3).scaled(Vector3(w2, hgt, w2)), Vector3(sin(a3) * 2500.0, -80.0, cos(a3) * 2500.0 + 300.0)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = MeshKit.column([[0.0, 1.0, 1.0], [0.45, 0.62, 0.62], [0.8, 0.26, 0.26], [1.0, 0.03, 0.03]], 7, false, true)
	mm.instance_count = xf.size()
	for i5 in xf.size():
		mm.set_instance_transform(i5, xf[i5])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _range_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 9000.0
	hold.add_child(mmi)


# ---------------------------------------------------------------- water she can be in

func water_level(p: Vector3) -> float:
	for wz: Array in water_zones:
		if Vector2(p.x, p.z).distance_to(wz[0] as Vector2) < float(wz[1]) and p.y > float(wz[2]) - 7.0:
			return float(wz[2])
	return water_.trough_level(p) if water_ != null else -INF


func current_at(p: Vector3) -> Vector3:
	return water_.trough_flow(p) if water_ != null else Vector3.ZERO


## A pool: still water with a wavering edge, and something in it she can swim in.
func pool(centre: Vector2, radius: float, y: float, col: Color) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.3
	m.emission_enabled = true
	m.emission = Color(col.r, col.g, col.b) * 0.22
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pts := PackedVector3Array([Vector3(0, -0.04, 0), Vector3.ZERO])
	part(self, MeshKit.tube(pts, [radius, radius], 40), m, Vector3(centre.x, y, centre.y)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_zones.append([centre, radius, y])


# ---------------------------------------------------------------- coming and going

func spawn_for(prev: String) -> Array:
	match prev:
		"forge":
			return [L.ground(0, -98.5) + Vector3(0, 0.3, 0), 0.0]
		"mine":
			if PyreMine.by_shaft:
				PyreMine.by_shaft = false
				return [spots["shaft"][0], spots["shaft"][1]]
			return [L.ground(-30.0, 40.5) + Vector3(0, 0.3, 0), 0.0]
	return [L.ground(7.5, 112.5) + Vector3(0, 0.3, 0), PI]


func way_to(target: String, at: Vector3, radius: float) -> void:
	_ways.append([at, radius, target])


func safe_ground(p: Vector3) -> bool:
	return L.beyond(p.x, p.z) < 0.0 and p.z > -107.0 and p.z < 120.0


func _process(delta: float) -> void:
	super._process(delta)
	var day: float = GameState.daylight()
	_range_mat.albedo_color = Color(0.07, 0.09, 0.19).lerp(Color(0.66, 0.70, 0.84), day).lerp(Color(0.80, 0.55, 0.52), (1.0 - absf(day * 2.0 - 1.0)) * 0.5)
	K.mat("window").set_shader_parameter("emission", Color(0.30, 0.17, 0.06).lerp(Color(1.7, 0.95, 0.32), 1.0 - day))
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null and cam.far < FAR_CLIP:
		if cam != _cam:
			_cam = cam
			_cam_far = cam.far
		cam.far = FAR_CLIP
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	for e: Array in _ways:
		var off: Vector3 = ember.global_position - (e[0] as Vector3)
		if Vector2(off.x, off.z).length() < float(e[1]) and off.y > -2.0 and off.y < 3.0 and not ember.frozen:
			get_tree().call_group("main", "goto", e[2])
			return
	var p: Vector3 = ember.global_position
	if not _lifting and not ember.frozen and (L.beyond(p.x, p.z) > 7.5 or p.z < -113.0) and p.z < 116.0:
		_back(ember)


## Over the arms of the mountain there is nothing but a long way down.
func _back(ember: EmberPlayer) -> void:
	_lifting = true
	ember.frozen = true
	var main: Node = main_node()
	await create_tween().tween_property(main.get("hud"), "fade", 1.0, 0.3).finished
	if ember.is_mounted():
		ember.mount.call("eject")
	main.call("respawn")
	await get_tree().physics_frame
	ember.frozen = false
	say("Flick: \"We went off the road! It's too steep there. Let's stay on the path.\"")
	await create_tween().tween_property(main.get("hud"), "fade", 0.0, 0.4).finished
	_lifting = false


func _exit_tree() -> void:
	if _cam != null and is_instance_valid(_cam):
		_cam.far = _cam_far


# ---------------------------------------------------------------- trouble, and what lies about

## Trouble keeps off the way in, the town, the water-way, the Forge's court and everywhere she lands.
func _foes() -> void:
	var put := func(n: Node3D, x: float, z: float, yaw: float = 0.0) -> void:
		n.position = L.ground(x, z) + Vector3(0, 0.06, 0)
		n.rotation.y = yaw
		add_child(n)
	for c: Vector2 in [Vector2(-34, 95), Vector2(-60, 88), Vector2(-66, 64), Vector2(46, 82), Vector2(62, 74), Vector2(2, 38.5), Vector2(66, -34), Vector2(-52, -46)]:
		var foe := Cinderling.new()
		foe.died.connect(GameState.note_kill.bind("cinderling"))
		put.call(foe, c.x, c.y)
	for s: Vector2 in [Vector2(-84, 86), Vector2(38, -47), Vector2(-46, -70)]:
		put.call(FoeSinker.new(), s.x, s.y)
	put.call(FoeDoorman.new(), 40.0, 40.0, 0.4)
	put.call(FoeHuffer.new(), 68.0, -59.0)


func _finds() -> void:
	VillageBuild.kept_stone(self, "py_s_bowl", 20, Vector3(L.CRATER.x + 2.6, L.COURT_Y - 11.0 + 0.63, L.CRATER.y - 1.6))
	for e: Array in [[-8, 99, 1], [-30, 82, 1], [-96, 78, 5], [32, 84, 1], [70, 66, 5], [88, 60, 20], [-62, 42, 1], [-4, 50, 1], [48, 41, 1], [84, 30, 5], [-104, 34, 20], [-96, -40, 5], [-88, -45, 1], [20, -44, 1], [68, -48, 5], [88, -58, 5], [40, -75, 1],
			[-20, -84, 5], [-46, -78, 1], [-58, -101, 5], [-52, -30, 5], [-18, -34, 1], [50, 26, 1]]:
		VillageBuild.kept_stone(self, "py_s%d" % int(float(e[0]) * 7.0 + float(e[1])), int(e[2]), L.ground(e[0], e[1]))
