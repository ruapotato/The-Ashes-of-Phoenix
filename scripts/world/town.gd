class_name Town
extends Outdoor
## Sunreach, city of the dawn - inside the walls. A market square around the fountain, leaning timber houses
## on crooked lanes, the silent Dawnbell on its tower, and under it the sealed Under-Stair.
## The west gate leads back to Sunreach Field.

const WALL_R := 56.0
const BELL := Vector2(0, -36)
const TERRACE := Vector2(19, -38)
const VAULT := Vector2(-15, -33)
const GALLERY := Vector2(47, 12)       # the targets; the shooter's rail is at x = 36
const BOARD := Vector2(-11.3, -5.3)
const STALLS: Array = [[300.0, "gems"], [335.0, "bread"], [35.0, "fish"], [65.0, "fruit"], [120.0, "cloth"], [155.0, "pots"]]

var targets: WorldTargets
var quill: Villager
var vessa: Villager
var brill: Villager
var oda: Villager
var tufts: WorldTufts
var city: SunreachCity
var shop: Dictionary = {}      # id -> Interactable


func _init() -> void:
	size = SunreachLand.SIZE          # (the old ring is WALL_R; the city outside it is SunreachCity's)
	res = 208
	setup(83)
	noise.frequency = 0.03
	build_terrain()
	build_grass(52.0, 3.0)
	_walls()
	_plaza()
	_houses()
	_belltower()
	_vault()
	_gallery()
	_people()
	_dressing()
	WorldProps.cull_small_things(self)
	WorldProps.merge_static(self, _crowns)
	exit_to("field", -63.0, 0.0, 4.0)
	surface_zones.append([Vector2.ZERO, 14.0, "stone"])
	places = [[Vector2(BELL.x, BELL.y + 8.0), 9.0, "sunreach"]]
	city = SunreachCity.new(self)
	add_child(city)
	life = WorldLife.new(self, {"butterflies": 10, "fireflies": 26, "clouds": 6, "flocks": [Vector2(6, 8), Vector2(-20, -14), Vector2(22, 26), SunreachLand.polar(279.0, 99.0), SunreachLand.polar(84.0, 72.0)],
		"water": [[SunreachLand.polar(89.0, 80.0), 7.0], [SunreachLand.polar(68.0, 86.0), 7.0], [SunreachLand.polar(112.0, 86.0), 7.0]]})
	add_child(life)


func spawn_for(prev: String) -> Array:
	if prev == "understair":
		return [ground(VAULT.x + 1.5, VAULT.y + 4.9) + Vector3(0, 0.3, 0), 0.3]      # in front of the mouth, her back to it
	if city.step_out.has(prev):
		return city.step_out[prev]
	return [ground(-49, 0) + Vector3(0, 0.3, 0), PI / 2.0]


func leaf_palette() -> Array[Color]:
	return [Color(0.92, 0.50, 0.12), Color(0.34, 0.58, 0.22), Color(0.80, 0.20, 0.10), Color(0.52, 0.64, 0.22)]


func path_color() -> Color:
	return Color(0.60, 0.55, 0.50)


func height_at(x: float, z: float) -> float:
	var d: float = Vector2(x, z).length()
	var side: float = SunreachLand.bearing(x, z) if d > 56.0 else 0.0
	if d > 56.0 and SunreachLand.quarter(side) != "":
		return SunreachLand.height(x, z)
	var h: float = noise.get_noise_2d(x, z) * 0.5 * (1.0 - smoothstep(49.0, 54.0, d))
	h *= smoothstep(12.0, 20.0, d) * smoothstep(7.0, 13.0, Vector2(x - 41.0, z - GALLERY.y).length())
	var west: float = (1.0 - smoothstep(5.0, 9.0, absf(z))) * stepf(x, 0.0)
	h += pow(smoothstep(60.0, 76.0, d), 1.3) * 18.0 * (1.0 - west) * smoothstep(0.0, 13.0, minf(side - SunreachLand.WASH.y, SunreachLand.STEPS.x - side))
	return h


static var _ground: Array = []         # [mesh, shape]: worked out once a run

## The same ground Outdoor would make, but there is a lot of it now: measured on every core, and kept for the next visit.
func build_terrain() -> void:
	if _ground.is_empty():
		var n: int = res + 1
		var rows: Array = []
		rows.resize(n)
		var job: int = WorkerThreadPool.add_group_task(_measure_row.bind(rows), n, -1, true)
		WorkerThreadPool.wait_for_group_task_completion(job)
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		for j in n:
			verts.append_array(rows[j][0])
			uvs.append_array(rows[j][1])
			cols.append_array(rows[j][2])
			idx.append_array(rows[j][3])
		var mesh := MeshKit.build(verts, uvs, idx, cols)
		_ground = [mesh, mesh.create_trimesh_shape()]
	var mi := MeshInstance3D.new()
	mi.mesh = _ground[0]
	mi.material_override = Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 0.0, "shade_soft": 0.35, "grain": 0.22, "grain_scale": 0.55})
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = _ground[1]
	body.add_child(cs)
	body.add_child(mi)
	add_child(body)


func _measure_row(j: int, rows: Array) -> void:
	var n: int = res + 1
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var tones: Array[Color] = grass_tones()
	var cell: float = size / res
	var z: float = j * cell - size * 0.5
	for i in n:
		var x: float = i * cell - size * 0.5
		verts.append(Vector3(x, height_at(x, z), z))
		uvs.append(Vector2(i, j))
		var c: Color = tones[0].lerp(tones[1], noise.get_noise_2d(x * 2.5 + 200.0, z * 2.5) * 0.5 + 0.5)
		c = c.lerp(bank_color(x, z), smoothstep(0.75, 1.3, slope_at(x, z)))
		c = ground_tint(x, z, c.lerp(path_color(), path_at(x, z) * 0.9))
		cols.append(c.srgb_to_linear())
		if j < res and i < res and not (terrain_hole(x, z) or terrain_hole(x + cell, z) or terrain_hole(x, z + cell) or terrain_hole(x + cell, z + cell)):
			var a: int = j * n + i
			idx.append_array(PackedInt32Array([a, a + 1, a + n, a + 1, a + n + 1, a + n]))
	rows[j] = [verts, uvs, cols, idx]


func terrain_hole(x: float, z: float) -> bool:
	return SunreachLand.hole(x, z)


func water_level(p: Vector3) -> float:
	return SunreachLand.WATER_Y if p.y < 1.6 and SunreachLand.wet(p.x, p.z) else -INF


func path_at(x: float, z: float) -> float:
	var d: float = Vector2(x, z).length()
	if d > 56.0:
		return 1.0 if d < SunreachLand.OUT + 5.0 and SunreachLand.quarter(SunreachLand.bearing(x, z)) != "" else 0.0
	var p: float = 1.0 - smoothstep(13.5, 15.0, d)
	var wob: float = sin(x * 0.21) * 0.6 + sin(z * 0.17) * 0.6
	p = maxf(p, (1.0 - smoothstep(2.4, 3.4, absf(z + wob * 0.6))) * stepf(d, 66.0))                 # the east-west street
	p = maxf(p, (1.0 - smoothstep(2.0, 3.0, absf(x + wob * 0.6))) * stepf(d, 52.0))                 # the north-south street
	p = maxf(p, (1.0 - smoothstep(1.4, 2.4, absf(d - 32.5 + wob))))                                 # the ring lane
	return p


func ground_tint(x: float, z: float, c: Color) -> Color:
	return SunreachLand.tint(x, z, c, noise)


func growable(x: float, z: float) -> bool:
	var d: float = Vector2(x, z).length()
	if d < 15.0 or d > 53.0 or path_at(x, z) > 0.3:
		return false
	if Vector2(x - BELL.x, z - BELL.y).length() < 8.0 or Vector2(x - GALLERY.x + 6.0, z - GALLERY.y).length() < 9.0:
		return false
	return true


func surface_at(p: Vector3) -> String:
	var s: String = super.surface_at(p)
	return "stone" if s == "dirt" else s


func _ring(deg: float, r: float) -> Vector2:
	return Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * r


## Yaw that turns local +Z toward the middle of town.
func _face_in(p: Vector2) -> float:
	return atan2(-p.x, -p.y)


# ---------------------------------------------------------------- the walls and the gate

func _walls() -> void:
	var stone := Mats.toon(Color(0.80, 0.72, 0.60), {"outline": 0.03, "tile_size": 1.6, "grain": 0.22, "grain_scale": 1.2, "moss_amount": 0.5, "shade_soft": 0.06})
	var roof := WorldProps.mat("tile_red")
	var verts: Array[Vector2] = []
	for k in 16:
		var a: float = PI + TAU / 32.0 + k * TAU / 16.0
		verts.append(Vector2(cos(a), sin(a)) * WALL_R)
	var wall := solid(Vector3(0, -1.0, 0))
	for k in 15:
		var a2: Vector2 = verts[k]
		var b2: Vector2 = verts[k + 1]
		if k in SunreachCity.GATES:
			SunreachCity.arch(wall, a2, b2, stone)
			continue
		var mid: Vector2 = (a2 + b2) * 0.5
		var yaw: float = atan2(b2.x - a2.x, b2.y - a2.y)
		block(wall, Vector3(2.4, 10.5, a2.distance_to(b2)), Vector3(mid.x, 5.25, mid.y), stone, Vector3(0, yaw, 0))
		for m in 4:
			var q: Vector2 = a2.lerp(b2, (m + 0.5) / 4.0)
			block(wall, Vector3(2.7, 1.1, 2.2), Vector3(q.x, 11.0, q.y), stone, Vector3(0, yaw, 0), false)
	for k in 16:
		var v: Vector2 = verts[k]
		var tall: float = 17.0 if (k == 0 or k == 15) else 13.5
		var t := solid(Vector3(v.x, -1.0, v.y))
		part(t, MeshKit.column([[0.0, 4.0, 4.0], [1.0, 3.5, 3.5], [tall - 1.2, 3.3, 3.3], [tall - 0.6, 4.0, 4.0], [tall, 4.0, 4.0]], 16), stone)
		part(t, MeshKit.column([[tall, 4.5, 4.5], [tall + 2.5, 2.7, 2.7], [tall + 6.0, 0.2, 0.2]], 16), roof)
		part(t, MeshKit.gem(6, 0.5, 1.0, 1.0, 0.1), WorldProps.mat("gold"), Vector3(0, tall + 6.6, 0), Vector3(0.6, 0.6, 0.6))
		cylinder_collider(t, 3.7, tall)
	# the gate: the wall closes in to a tall arch between the two big towers; the wicket stands open
	var g0: Vector2 = verts[15]
	var g1: Vector2 = verts[0]
	for side: float in [-1.0, 1.0]:
		block(wall, Vector3(2.4, 10.5, 5.0), Vector3(g0.x, 5.25, side * 5.2), stone)
	block(wall, Vector3(2.4, 5.0, absf(g1.y - g0.y)), Vector3(g0.x, 11.0, 0), stone)
	var arch := PackedVector3Array()
	var radii: Array = []
	for k in 13:
		var a3: float = PI * k / 12.0
		arch.append(Vector3(g0.x + 0.3, 5.0 + sin(a3) * 3.4, -cos(a3) * 2.9))
		radii.append(0.55)
	part(wall, MeshKit.tube(arch, radii, 8, Vector3.RIGHT), stone)
	part(wall, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), Mats.toon(Color(1.0, 0.5, 0.1), {"emission": Color(2.4, 0.9, 0.1), "outline": 0.0}), Vector3(g0.x + 1.6, 11.5, 0), Vector3(0.5, 1.6, 1.6))
	# out through the gate the road runs between banks to the field; hills close the rest
	for side2: float in [-1.0, 1.0]:
		WorldProps.pennant(self, g0.x + 2.5, side2 * 4.2, Color(0.85, 0.25, 0.15), 7.0)
	signpost(-50.0, 4.4, PI / 2.0, "SUNREACH - City of the Dawn.\n\nThe market square is straight ahead.\nThe Steps are north, past the Dawnbell. The Yards are east, and the Wash is south.\nThe gates close at sunset, but you can leave through the small door at any time.")


# ---------------------------------------------------------------- the square

func _plaza() -> void:
	var stone := WorldProps.mat("stone")
	var f := solid(ground(0, 0) - Vector3(0, 0.1, 0))
	part(f, MeshKit.column([[0.0, 3.3, 3.3], [0.55, 3.2, 3.2], [0.7, 3.35, 3.35], [0.72, 2.9, 2.9], [0.45, 2.8, 2.8]], 24, true, false), stone)
	water(ground(0, 0) + Vector3(0, 0.5, 0), 2.9)
	part(f, MeshKit.column([[0.0, 1.0, 1.0], [1.3, 0.8, 0.8], [1.45, 0.95, 0.95], [1.6, 0.9, 0.9]], 10), stone)
	cylinder_collider(f, 3.3, 0.9)
	cylinder_collider(f, 0.9, 4.5)
	_statue(f, Vector3(0, 1.6, 0))
	var lf := OmniLight3D.new()
	lf.light_color = Color(0.5, 0.8, 1.0)
	lf.light_energy = 0.8
	lf.omni_range = 7.0
	lf.position = Vector3(0, 1.4, 2.0)
	f.add_child(lf)
	WorldProps.plaque(f, Vector3(0, 1.0, 3.3), "Read the plaque", "THE LAMPLIGHTER\n\n\"She came along the east road on the first morning and lit the Dawnbell herself. She did not stay for the party.\"\n- Year One of the City\n---\nThe statue's face has worn away, but you can still see her hair. It is carved to look like fire.\n---\nFlick: \"Her hair looks just like yours, Ember.\"", 2.6)
	water_zones.clear()
	# stalls ring the fountain
	var colours: Array[Color] = [Color(0.80, 0.22, 0.16), Color(0.92, 0.66, 0.18), Color(0.24, 0.48, 0.66), Color(0.36, 0.60, 0.30), Color(0.60, 0.34, 0.62), Color(0.86, 0.42, 0.20)]
	for i in STALLS.size():
		var p: Vector2 = _ring(STALLS[i][0], 10.2)
		WorldProps.stall(self, p.x, p.y, _face_in(p), colours[i], STALLS[i][1])
	# the notice board
	var nb := solid(ground(BOARD.x, BOARD.y))
	nb.rotation.y = _face_in(BOARD)
	for sx: float in [-1.0, 1.0]:
		part(nb, MeshKit.column([[0.0, 0.08, 0.08], [2.4, 0.07, 0.07]], 6), WorldProps.mat("wood"), Vector3(sx * 1.0, 0, 0))
	block(nb, Vector3(2.2, 1.3, 0.1), Vector3(0, 1.6, 0), WorldProps.mat("pale_wood"))
	part(nb, WorldProps.roof_mesh(2.6, 0.35, 0.3), WorldProps.mat("tile_red"), Vector3(0, 2.4, 0))
	for k in 5:
		block(nb, Vector3(0.42, 0.5 - (k % 2) * 0.12, 0.02), Vector3(-0.8 + k * 0.4, 1.55 + (k % 3) * 0.12, 0.07), WorldProps.cloth(Color(0.95, 0.92, 0.80).darkened(k * 0.04)), Vector3(0, 0, (k - 2) * 0.05), false)
	var it := Interactable.new("Read the notice board", 2.6, read_board)
	it.position = Vector3(0, 1.4, 0.5)
	nb.add_child(it)
	shop["board"] = it
	# a well, benches, lamps
	var well := solid(ground(-8.5, -8.5))
	part(well, MeshKit.column([[0.0, 1.0, 1.0], [0.75, 0.95, 0.95], [0.85, 1.05, 1.05]], 16), stone)
	for sx2: float in [-0.85, 0.85]:
		part(well, MeshKit.column([[0.8, 0.07, 0.07], [2.2, 0.06, 0.06]], 6), WorldProps.mat("wood"), Vector3(sx2, 0, 0))
	part(well, MeshKit.column([[2.1, 1.2, 0.9], [2.6, 0.1, 0.1]], 4), WorldProps.mat("tile_blue"))
	cylinder_collider(well, 1.0, 0.9)
	for deg: float in [10.0, 100.0, 190.0, 262.0]:
		var bp: Vector2 = _ring(deg, 5.6)
		WorldProps.bench(self, bp.x, bp.y, _face_in(bp) + PI)
	for deg2: float in [20.0, 92.0, 140.0, 200.0, 250.0, 318.0]:
		var lp: Vector2 = _ring(deg2, 13.4)
		lantern(lp.x, lp.y)


## The Lamplighter: a girl in a long coat of another age, one arm raised, hair carved as flame.
func _statue(parent: Node3D, at: Vector3) -> void:
	var s := Mats.toon(Color(0.70, 0.68, 0.64), {"outline": 0.015, "grain": 0.3, "grain_scale": 3.0, "moss_amount": 0.5, "shade_soft": 0.08})
	var root := Node3D.new()
	root.position = at
	root.scale = Vector3.ONE * 1.5
	root.rotation.y = -PI / 2.0
	parent.add_child(root)
	part(root, MeshKit.column([[0.0, 0.34, 0.30], [0.5, 0.26, 0.22], [1.0, 0.17, 0.14], [1.32, 0.20, 0.13], [1.42, 0.08, 0.08]], 14), s)
	part(root, ball, s, Vector3(0, 1.58, 0), Vector3(0.15, 0.17, 0.15))
	part(root, MeshKit.tube(PackedVector3Array([Vector3(0.17, 1.32, 0), Vector3(0.34, 1.62, 0.05), Vector3(0.36, 1.98, 0.08)]), [0.055, 0.045, 0.04], 8), s)
	part(root, MeshKit.tube(PackedVector3Array([Vector3(-0.17, 1.32, 0), Vector3(-0.26, 1.05, 0.04), Vector3(-0.22, 0.8, 0.10)]), [0.055, 0.045, 0.04], 8), s)
	for k in 7:
		var a: float = (k - 3) * 0.32
		var tip := Vector3(sin(a) * 0.42, 1.52 - absf(a) * 0.18 + (0.25 if k % 2 == 0 else 0.0), -0.34 - (0.12 if k % 2 == 0 else 0.0))
		part(root, MeshKit.tube(MeshKit.bezier(Vector3(sin(a) * 0.08, 1.66, -0.06), Vector3(sin(a) * 0.2, 1.80, -0.20), tip + Vector3(0, 0.12, 0.08), tip, 6), MeshKit.taper(7, Vector2(0.03, 0.03), Vector2(0.08, 0.06), 0.4), 6), s)
	# the lamp she holds still burns
	part(root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2), Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(2.6, 1.1, 0.2), "outline": 0.004}), Vector3(0.36, 2.1, 0.08), Vector3.ONE * 0.14)


# ---------------------------------------------------------------- houses

func _houses() -> void:
	var roofs: Array[String] = ["tile_red", "tile_red", "tile_blue", "tile_red", "tile_green", "thatch"]
	var walls: Array[String] = ["plaster", "plaster_rose", "plaster", "plaster_blue"]
	var k := 0
	for deg: float in [28.0, 62.0, 118.0, 152.0, 208.0, 298.0, 332.0]:      # the gap at the north-west shows the Under-Stair from the square
		var p: Vector2 = _ring(deg, 23.5 + (k % 3) * 1.2)
		WorldProps.house(self, p.x, p.y, _face_in(p) + rng.randf_range(-0.2, 0.2), rng.randf_range(5.4, 6.8), rng.randf_range(4.6, 5.4), 2, roofs[k % roofs.size()], walls[k % walls.size()])
		k += 1
	for deg2: float in [45.0, 78.0, 106.0, 135.0, 165.0, 196.0, 225.0, 318.0]:
		var p2: Vector2 = _ring(deg2, 43.0 + (k % 2) * 2.0)
		WorldProps.house(self, p2.x, p2.y, _face_in(p2) + rng.randf_range(-0.25, 0.25), rng.randf_range(6.0, 8.0), rng.randf_range(4.8, 5.8), 1 if k % 3 == 0 else 2, roofs[(k + 2) % roofs.size()], walls[(k + 1) % walls.size()])
		k += 1
	# the terrace house: tall, flat-topped, with a roof garden nobody can reach from the street
	var stone := WorldProps.mat("stone")
	var t := solid(ground(TERRACE.x, TERRACE.y) - Vector3(0, 0.2, 0))
	block(t, Vector3(7.0, 8.0, 6.0), Vector3(0, 4.0, 0), stone)
	for e: Array in [[Vector3(7.4, 0.7, 0.5), Vector3(0, 8.3, 3.0)], [Vector3(7.4, 0.7, 0.5), Vector3(0, 8.3, -3.0)], [Vector3(0.5, 0.7, 6.0), Vector3(3.5, 8.3, 0)]]:
		block(t, e[0], e[1], stone, Vector3.ZERO, false)
	block(t, Vector3(1.0, 1.9, 0.16), Vector3(-1.0, 1.15, 3.02), WorldProps.mat("wood"), Vector3.ZERO, false)
	for wy: float in [3.2, 6.0]:
		for wx: float in [-2.0, 1.6]:
			block(t, Vector3(0.7, 0.9, 0.08), Vector3(wx, wy, 3.03), WorldProps.mat("glass"), Vector3.ZERO, false)
	for q: Vector3 in [Vector3(2.4, 8.0, 1.8), Vector3(2.6, 8.0, -1.6), Vector3(-2.4, 8.0, -1.9)]:
		part(t, _bush_meshes[0], _bush_mats[1], q + Vector3(0, 0.35, 0), Vector3(0.7, 0.55, 0.7))
		part(t, MeshKit.column([[0.0, 0.3, 0.3], [0.3, 0.36, 0.36]], 10), Mats.toon(Color(0.70, 0.40, 0.24), {"outline": 0.012}), q)
	var cage := CagedPhoenix.new("town_roof")
	cage.position = ground(TERRACE.x, TERRACE.y) + Vector3(0.8, 7.8, 0.2)
	add_child(cage)


# ---------------------------------------------------------------- the Dawnbell

func _belltower() -> void:
	var stone := Mats.toon(Color(0.76, 0.70, 0.62), {"outline": 0.03, "tile_size": 1.2, "grain": 0.22, "grain_scale": 1.4, "moss_amount": 0.6, "shade_soft": 0.06})
	var base: Vector3 = ground(BELL.x, BELL.y) - Vector3(0, 0.4, 0)
	var height: float = 15.0
	var t := solid(base)
	part(t, MeshKit.column([[0.0, 3.6, 3.6], [1.0, 3.2, 3.2], [height - 0.6, 3.0, 3.0], [height, 3.6, 3.6], [height + 0.3, 3.6, 3.6]], 20), stone)
	cylinder_collider(t, 3.1, height)
	# the stair winds round the outside
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var steps: int = 96
	var turns: float = 2.5
	for i in steps + 1:
		var f: float = float(i) / steps
		var a: float = PI * 0.5 + turns * TAU * f
		var y: float = 0.5 + (height - 0.2) * f
		verts.append(Vector3(cos(a) * 2.9, y, sin(a) * 2.9))
		verts.append(Vector3(cos(a) * 5.3, y, sin(a) * 5.3))
		uvs.append(Vector2(0, f))
		uvs.append(Vector2(1, f))
	for i in steps:
		for tri: Array in [[i * 2, i * 2 + 1, i * 2 + 2], [i * 2 + 1, i * 2 + 3, i * 2 + 2]]:
			var fn: Vector3 = (verts[tri[2]] - verts[tri[0]]).cross(verts[tri[1]] - verts[tri[0]])
			idx.append_array(PackedInt32Array(tri if fn.y > 0.0 else [tri[0], tri[2], tri[1]]))
	var ramp: ArrayMesh = MeshKit.build(verts, uvs, idx)
	part(t, ramp, Mats.toon(Color(0.64, 0.58, 0.52), {"outline": 0.0, "double_sided": true, "tile_size": 0.9, "grain": 0.2}))
	var rc := CollisionShape3D.new()
	rc.shape = ramp.create_trimesh_shape()
	(rc.shape as ConcavePolygonShape3D).backface_collision = true
	t.add_child(rc)
	var wood := WorldProps.mat("wood")
	for i in range(0, steps + 1, 6):
		var f2: float = float(i) / steps
		var a4: float = PI * 0.5 + turns * TAU * f2
		part(t, MeshKit.column([[-1.2, 0.09, 0.09], [1.0, 0.07, 0.07]], 6), wood, Vector3(cos(a4) * 5.2, 0.5 + (height - 0.2) * f2, sin(a4) * 5.2))
	# the belfry: four pillars, a pointed roof, the bell that does not ring
	for k in 4:
		var a5: float = TAU * k / 4.0 + PI / 4.0
		part(t, MeshKit.column([[height + 0.3, 0.4, 0.4], [height + 4.3, 0.34, 0.34]], 8), stone, Vector3(cos(a5) * 2.6, 0, sin(a5) * 2.6))
	part(t, MeshKit.column([[height + 4.2, 4.2, 4.2], [height + 5.0, 3.4, 3.4], [height + 8.0, 1.2, 1.2], [height + 11.0, 0.1, 0.1]], 16), WorldProps.mat("tile_red"))
	part(t, MeshKit.gem(6, 0.5, 1.0, 1.0, 0.1), WorldProps.mat("gold"), Vector3(0, height + 11.6, 0), Vector3.ONE * 0.7)
	var bell := WorldSway.new()
	bell.position = Vector3(0, height + 4.0, 0)
	bell.amount = 0.03
	bell.rate = 0.6
	t.add_child(bell)
	part(bell, MeshKit.column([[-2.2, 1.25, 1.25], [-2.0, 1.1, 1.1], [-1.0, 0.75, 0.75], [-0.3, 0.6, 0.6], [0.0, 0.25, 0.25]], 16), WorldProps.mat("gold"))
	part(bell, ball, WorldProps.mat("iron"), Vector3(0, -2.2, 0), Vector3.ONE * 0.22)
	WorldProps.plaque(t, Vector3(0, height + 1.4, 0), "Look at the Dawnbell", func() -> String:
		Sfx.play("bell", -14.0, 0.7)
		return "This is the Dawnbell. When you stand close, you can hear it humming, even though nobody has rung it.\n\nThe rope has been cut from below.\n---\nFlick: \"Don't touch it, okay? Somebody cut that rope from underneath, and I don't want to meet them.\"", 3.4)
	# a plank toward the terrace house, for anyone with wings
	var toward: Vector2 = (TERRACE - BELL).normalized()
	block(t, Vector3(1.5, 0.18, 4.4), Vector3(toward.x * 4.6, height + 0.3, toward.y * 4.6), wood, Vector3(0, atan2(toward.x, toward.y), 0))
	signpost(BELL.x + 6.5, BELL.y + 8.5, 0.2, "THE DAWNBELL\n\nThis bell rang at sunrise every day for nine hundred years.\nIt stopped on the night the old gate in Northvale lit up.\n\nA note from the Bellwarden: The stairs are open. Please watch your step.")
	surface_zones.append([BELL, 6.0, "stone"])


## The Under-Stair: the way down to the catacombs, barred. (The seventh door. Not yet.)
func _vault() -> void:
	var stone := WorldProps.mat("old_stone")
	var v := solid(ground(VAULT.x, VAULT.y) - Vector3(0, 0.15, 0))
	v.rotation.y = 0.3        # the barred mouth looks toward the square
	block(v, Vector3(4.4, 3.4, 0.6), Vector3(0, 1.7, -2.0), stone)
	for sx: float in [-1.0, 1.0]:
		block(v, Vector3(0.6, 3.4, 4.0), Vector3(sx * 1.9, 1.7, 0), stone)
		block(v, Vector3(0.9, 3.4, 0.6), Vector3(sx * 1.45, 1.7, 2.0), stone)
	block(v, Vector3(4.6, 0.5, 4.4), Vector3(0, 3.6, -0.1), stone)
	DungeonFronts.crypt(v, self)          # the mausoleum it is the mouth of
	block(v, Vector3(2.4, 0.7, 0.7), Vector3(0, 3.0, 2.0), stone, Vector3.ZERO, false)
	var bars := WorldBars.new(2.0, 2.7)
	bars.position = Vector3(0, 0.1, 2.0)
	v.add_child(bars)
	# inside: steps going down into rubble, an old painting, and something left behind
	for k in 3:
		block(v, Vector3(2.4, 0.3, 0.5), Vector3(0, 0.1 - k * 0.0, -0.6 - k * 0.45), stone, Vector3(0.1 * k, 0, 0), false)
	block(v, Vector3(1.6, 1.0, 0.8), Vector3(0.3, 0.5, -1.4), stone, Vector3(0.2, 0.4, 0.1), false)
	var cache := WorldCache.new("crypt", true, 30, "The air behind the bars is cold and very old. Someone left this here, where only smoke could reach it.")
	cache.position = Vector3(-0.8, 0.15, -0.9)
	cache.rotation.y = 0.6
	v.add_child(cache)
	block(v, Vector3(1.5, 1.7, 0.06), Vector3(1.55, 1.6, 0.0), Mats.toon(Color(0.62, 0.50, 0.38), {"color2": Color(0.80, 0.32, 0.16), "gradient": 1.0, "outline": 0.01, "grain": 0.5, "grain_scale": 5.0}), Vector3(0, PI / 2.0, 0), false)
	WorldProps.plaque(v, Vector3(1.0, 1.3, 0.0), "Look at the painting", "This is an old painting of people carrying lamps down some stairs. A red-haired girl in a long coat walks in front, looking back at you.\n\nShe is the only one without a lamp.\n---\nFlick: \"She looks like you. She even has the same nose!\"", 2.0)
	var open_: bool = GameState.flag("aerie_done") and GameState.flag("understair_open")
	if open_:
		bars.position.y = -2.9        # down in the step, where they went when he turned the key
	var out := Interactable.new("Go down the Under-Stair" if open_ else "Look through the bars", 2.4, Callable())
	out.action = func() -> void:
		if not GameState.flag("aerie_done"):
			GameState.show_message("THE UNDER-STAIR\nClosed by order of the Bellwarden.\n\nBehind the bars, stairs lead down under the city. The air is cold, and every now and then you hear something knocking.")
		elif not GameState.flag("understair_open"):
			GameState.flags["understair_open"] = true
			GameState.show_message("Someone walks up behind you with a ring of keys.\n\nBellwarden Harrow: \"The knocking has been louder since you went up the canyon. I think they know you're here.\"")
			GameState.show_message("Bellwarden Harrow: \"My family has kept this key for a very long time. We were told to wait for a girl who would come back for it. I think that's you.\"\n\nHe turns the key, and the bars go down into the floor.")
			GameState.show_message("Flick: \"Aren't you coming with us?\"\n\nBellwarden Harrow: \"No. I'm sorry. I've been afraid of those stairs all my life.\"")
			GameState.set_objective("Go down the Under-Stair")
			GameState.save_game()
			Sfx.play("stone", -5.0, 0.8)
			create_tween().tween_property(bars, "position:y", -2.9, 1.4).set_trans(Tween.TRANS_SINE)
			out.prompt = "Go down the Under-Stair"
		else:
			Threshold.enter(self, "understair", {"at": v.to_global(Vector3(0, 0.15, 2.2)), "way": -v.global_basis.z, "glow": Color(0.62, 0.76, 1.0), "power": 0.6, "deep": 2.6, "stand": 0.9, "sounds": [[0.0, "wisp", -9.0, 0.5], [0.4, "step_stone", -6.0, 0.5]]})
	out.position = Vector3(0, 1.3, 2.9)
	v.add_child(out)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.5, 0.7, 1.0)
	lamp.light_energy = 0.9
	lamp.omni_range = 4.5
	lamp.position = Vector3(0, 2.2, 0)
	v.add_child(lamp)


# ---------------------------------------------------------------- Quill's gallery

func _gallery() -> void:
	var wood := WorldProps.mat("wood")
	# back wall of painted boards, a rail to stand behind, bunting
	var back := solid(ground(GALLERY.x + 2.2, GALLERY.y))
	block(back, Vector3(0.4, 4.2, 15.0), Vector3(0, 2.1, 0), WorldProps.mat("pale_wood"))
	for k in 5:
		block(back, Vector3(0.12, 4.2, 0.3), Vector3(-0.25, 2.1, -6.0 + k * 3.0), wood, Vector3.ZERO, false)
	var rail := solid(ground(36.0, GALLERY.y))
	block(rail, Vector3(0.5, 1.0, 13.0), Vector3(0, 0.5, 0), wood)
	block(rail, Vector3(0.8, 0.1, 13.2), Vector3(0, 1.03, 0), WorldProps.mat("pale_wood"), Vector3.ZERO, false)
	for sz: float in [-6.6, 6.6]:
		part(rail, MeshKit.column([[0.0, 0.08, 0.08], [3.6, 0.06, 0.06]], 6), wood, Vector3(0, 0, sz))
	part(rail, MeshKit.tube(PackedVector3Array([Vector3(0, 3.5, -6.6), Vector3(0, 2.9, 0), Vector3(0, 3.5, 6.6)]), [0.02, 0.02, 0.02], 4), WorldProps.mat("rope"))
	for k in 9:
		var fz: float = -5.6 + k * 1.4
		part(rail, WorldProps.mesh("bunting", func() -> Mesh: return MeshKit.column([[-0.4, 0.01, 0.01], [0.0, 0.01, 0.22]], 4)), WorldProps.cloth([Color(0.85, 0.25, 0.2), Color(0.95, 0.8, 0.3), Color(0.25, 0.5, 0.8)][k % 3]), Vector3(0, 3.5 - (1.0 - pow(fz / 6.6, 2.0)) * 0.6, fz))
	var spots: Array[Vector3] = []
	for k in 8:
		spots.append(Vector3(-5.2 + k * 1.5, 1.15, -0.6 - (k % 3) * 1.3))
	targets = WorldTargets.new(spots)
	targets.min_range = 7.0
	targets.position = ground(GALLERY.x, GALLERY.y)
	targets.rotation.y = PI / 2.0
	add_child(targets)
	targets.finished.connect(_targets_done)
	signpost(33.5, GALLERY.y - 7.6, -PI / 2.0, "QUILL'S SPARKS AT THE FAIR\n\nHit eight targets before the bell. Five sunstones to play.\nYou need something that shoots sparks. No swords, please.")


func play_targets() -> String:
	if targets.running:
		return "Barker Quill: \"The clock is running! Tap {flare} to shoot!\""
	if not GameState.has_item("wand"):
		return "Barker Quill: \"Come and play! Hit eight targets before the bell and win a prize! Oh, but you need something that shoots sparks. Come back when you have a wand.\""
	if GameState.is_night():
		return "Barker Quill: \"Sorry, we're closed. It's too dark to see the targets. Come back in the morning.\""
	if not GameState.spend_sunstones(5):
		return "Barker Quill: \"It's five sunstones to play, and you have %d. Come back when you have enough.\"" % GameState.sunstones
	if GameState.quest("targets") == 0:
		GameState.set_quest("targets", 1)
	targets.start()
	return "Barker Quill: \"There are eight targets, and some of them move. Stay behind the rail and tap {flare} to shoot. Ready? Go!\""


func _targets_done(won: bool) -> void:
	if not won:
		GameState.show_message("Barker Quill: \"That's the bell! You hit %d of eight. Tap the wand quickly, don't hold it. Do you want to try again?\"" % targets.score)
		return
	Sfx.play("bell", -10.0, 1.4)
	if GameState.quest("targets") != 2:
		GameState.set_quest("targets", 2)
		GameState.show_message("Barker Quill: \"You hit all eight! Nobody has done that in the eleven years I've been here. You win the big prize!\"")
		GameState.add_shard()
	else:
		GameState.add_sunstones(15)
		GameState.show_message("Barker Quill: \"All eight again! You're too good at this. Here are fifteen sunstones. Come back tomorrow if you want to play some more.\"")
	GameState.save_game()


# ---------------------------------------------------------------- people, shops, the board

## Stands a keeper behind stall `i`, at home (and indoors) by night.
func _keeper(i: int, look: Dictionary, lines: Array) -> Villager:
	var p: Vector2 = _ring(STALLS[i][0], 11.2)
	var v := villager(p.x, p.y, _face_in(p), look, lines)
	var home: Vector2 = _ring(float(STALLS[i][0]) + 4.0, 20.0)
	v.routine = [[0.0, home], [6.5, p], [19.5, home]]
	v.indoors_at_night = true
	return v


## A stall she can buy at: from the front of the counter or from whoever keeps it, the same menu (ShopMenu).
func _counter(id: String, stall_i: int, prompt: String, open: Callable) -> void:
	var p: Vector2 = _ring(STALLS[stall_i][0], 9.4)
	var it := Interactable.new(prompt, 2.2, func() -> void:
		if GameState.is_night():
			GameState.show_message("The stall is shuttered for the night. A sign says: \"Open again in the morning.\"")
			return
		open.call())
	it.position = ground(p.x, p.y) + Vector3(0, 1.0, 0)
	add_child(it)
	shop[id] = it


## Shopkeepers have more than one thing to say: a different one each time the shop opens.
func _next_line(who: String, lines: Array) -> String:
	var n: int = int(get_meta("greet_" + who, 0))
	set_meta("greet_" + who, n + 1)
	var l: Variant = lines[n % lines.size()]
	return str((l as Callable).call()) if l is Callable else str(l)


func open_vessa() -> void:
	var first: String = "Vessa: \"I wear Voss's hat every day now. Nobody else likes it, but I do. So, what can I get you?\"" if GameState.quest("parcel") == 2 else "Vessa: \"Hello! I have hot tea, and a few unusual things too. Have a look.\""
	ShopMenu.open_shop(self, {"title": "VESSA'S STALL", "greet": _next_line("vessa", [first,
			Villager.by_story([["ashform", "Vessa: \"You smell like smoke. Have you been up on the mountain? Be careful up there.\""], ["", "Vessa: \"If you see my brother Voss out on the west road, tell him to come home for dinner. I'm not even mad anymore. Well, a little.\""]])]),
		"wares": [
			{"id": "tea", "name": "Ember tea", "price": 5, "pic": ShopPics.ember_tea, "what": "A hot, sweet tea. Fills up all your hearts.",
				"no": func() -> String: return "Vessa: \"You're not hurt, so you don't need any tea. Keep your money.\"" if GameState.whole() else "",
				"poor": func() -> String: return "Vessa: \"The tea is five sunstones, and you have %d.\"" % GameState.sunstones,
				"buy": func() -> String:
					GameState.heal_full()
					return "You drink the EMBER TEA. It is hot and sweet. All your hearts are full again."},
			{"id": "shard", "name": "Warm stone", "price": 60, "pic": ShopPics.warm_stone, "closes": true, "what": "It came from an old house. It is always warm, and nobody knows why.",
				"sold": func() -> bool: return GameState.flag("bought_shard"),
				"gone": "Vessa: \"That was the only one I had, sorry. I've never seen another stone like it.\"",
				"poor": func() -> String: return "Vessa: \"I got that stone from an old house. It's always warm, and I don't know why. It costs sixty sunstones, and you have %d.\"" % GameState.sunstones,
				"buy": func() -> String:
					GameState.flags["bought_shard"] = true
					return "Vessa: \"Thank you! Here you go. It was humming when you came over, you know. It never did that for anyone else.\"",
				"then": func() -> void:
					GameState.add_shard()
					GameState.save_game()},
			{"id": "feed", "name": "Phoenix feed", "price": 3, "pic": ShopPics.feed, "what": "If you have hit any phoenixes, this makes them forgive you.",
				"poor": "Vessa: \"A bag of feed is three sunstones.\"",
				"buy": func() -> String:
					TruePhoenix.strikes = 0
					return "You bought a bag of PHOENIX FEED and scatter some on the ground. The phoenixes are not angry with you anymore."},
		]})


func open_oda() -> void:
	ShopMenu.open_shop(self, {"title": "ODA'S BREAD", "greet": _next_line("oda", ["Oda: \"Would you like a sunbun? They're fresh, and they'll make you feel better. They're two sunstones each.\"",
			"Oda: \"My oven stone came from the old city wall. It has been warm for nine hundred years, and nobody knows why. It bakes very good bread.\""]),
		"wares": [{"id": "bun", "name": "Sunbun", "price": 2, "pic": ShopPics.sunbun, "what": "Baked this morning. Fills up one heart.",
			"no": func() -> String: return "Oda: \"You're not hurt, so save your money. Come back when you're hungry.\"" if GameState.whole() else "",
			"poor": "Oda: \"They're two sunstones each. You don't have enough yet, sorry.\"",
			"buy": func() -> String:
				for q in 4:
					GameState.mend()
				return "You eat the SUNBUN. You got one heart back."}]})


func _people() -> void:
	# Vessa, the peddler's sister: useful things
	vessa = _keeper(0, {"robe": Color(0.25, 0.45, 0.50), "hair": Color(0.80, 0.30, 0.12), "apron": true}, [
		func() -> String:
			if GameState.is_night():
				return "Vessa: \"I'm closed for the night. Come back in the morning.\""
			if GameState.flag("has_parcel"):
				GameState.flags.erase("has_parcel")
				GameState.set_quest("parcel", 2)
				GameState.add_sunstones(30)
				GameState.save_game()
				return "Vessa: \"Is this from Voss? He never sends me anything! Oh, it's a hat. It's really ugly. I love it!\"\n\nShe gives you THIRTY SUNSTONES. \"Thank you for carrying it all this way.\""
			open_vessa()
			return "",
	])
	vessa.prompt("See what Vessa sells")
	_counter("vessa", 0, "See what Vessa sells", func() -> void: vessa.talk())
	# Oda the baker heals a heart cheaply; Brill buys fish
	oda = _keeper(1, {"robe": Color(0.86, 0.80, 0.66), "hair": Color(0.45, 0.30, 0.20), "apron": true, "hat": "cap", "scale": 1.05}, [
		func() -> String:
			if GameState.is_night():
				return "Oda: \"I'm closed now. There'll be fresh bread in the morning.\""
			open_oda()
			return "",
	])
	oda.prompt("See what Oda has baked")
	_counter("oda", 1, "See what Oda has baked", open_oda)
	brill = _keeper(2, {"robe": Color(0.30, 0.42, 0.55), "hair": Color(0.20, 0.20, 0.24), "beard": true, "apron": true}, [
		func() -> String:
			var n: int = int(GameState.flags.get("fish", 0))
			if GameState.is_night():
				return "Brill: \"I'm closed. Come back in the morning if you have fish to sell.\""
			if n > 0 and GameState.quest("fish") == 1 and n == 1:
				return "Brill: \"That's a silverfin from Mirrormere! I'd buy it, but it's your only one. Didn't somebody ask you to bring them a fish? Take it to them first.\""
			if n > 0:
				var sell: int = n - (1 if GameState.quest("fish") == 1 else 0)
				GameState.flags["fish"] = n - sell
				GameState.add_sunstones(sell * 6)
				return "Brill: \"Silverfin! I'll give you six sunstones for each one.\"\n\nYou sold %d fish for %d sunstones." % [sell, sell * 6]
			return "Brill: \"I'll pay you six sunstones for every fish you catch in Mirrormere. There's an old dock on the north shore. Nobody has fished there for years.\"",
	])
	_keeper(3, {"robe": Color(0.62, 0.30, 0.20), "hair": Color(0.92, 0.82, 0.50), "hat": "straw"}, [
		Villager.by_story([["night", "Fruiterer Pell: \"We're closed. Come back tomorrow.\""], ["flag:pyre_open", "Fruiterer Pell: \"Did you hear that the Pyre Pass is open again? Now I can sell my apples to the people up in Cinderford.\""], ["", "Fruiterer Pell: \"These apples come from the farm at Millbrook. They're very sweet, because the ground there is always warm.\""]]),
	])
	_keeper(4, {"robe": Color(0.55, 0.40, 0.66), "hair": Color(0.25, 0.16, 0.10), "hat": "hood"}, [
		"Draper Lune: \"I have cloth in every color except red. People here don't wear that red anymore. They say it belongs to someone.\"",
		Villager.by_story([["phoenix_plume&!wand", "Draper Lune: \"That's a beautiful feather on your belt. Don't sell it to anyone, not even to me.\""], ["", "Draper Lune: \"You look a lot like the statue in the square. Has anyone ever told you that?\""]]),
	])
	_keeper(5, {"robe": Color(0.70, 0.44, 0.26), "hair": Color(0.60, 0.58, 0.55), "apron": true}, [
		"Potter Hask: \"Please be careful with my pots. If you really want to break some, use the old ones in the alleys. I don't need those.\"",
	])
	# Quill at the gallery
	quill = villager(34.0, GALLERY.y + 7.4, -PI / 2.0, {"robe": Color(0.85, 0.25, 0.20), "hair": Color(0.15, 0.10, 0.10), "hat": "cap", "scale": 1.05}, [play_targets])
	quill.routine = [[0.0, Vector2(40.0, 24.0)], [7.0, Vector2(34.0, GALLERY.y + 7.4)], [19.5, Vector2(40.0, 24.0)]]
	quill.indoors_at_night = true
	# the Bellwarden, by the tower
	var harrow := villager(BELL.x - 6.0, BELL.y + 9.0, 0.5, {"robe": Color(0.22, 0.22, 0.34), "hair": Color(0.85, 0.85, 0.85), "beard": true, "staff": true, "scale": 1.1}, [
		Villager.by_story([
			["flag:understair_done", "Bellwarden Harrow: \"I slept all night, for the first time in my life. The knocking has stopped. Did you see them down there? Are they all right?\""],
			["flag:understair_open", "Bellwarden Harrow: \"The stairs are open now. I wanted to go down and look, but I'm too scared.\""],
			["night", "Bellwarden Harrow: \"I walk around the square at night to keep watch. The knocking under the stairs is always louder after dark.\""],
			["ashform", "Bellwarden Harrow: \"You've been inside the mountain, haven't you? You look different. But please stay away from the Under-Stair. It isn't time for that yet.\""],
			["", "Bellwarden Harrow: \"The Dawnbell hasn't rung since the old gate in Northvale lit up. I went up at sunrise, and the rope was on the floor. Someone had cut it from below.\""]]),
		"Bellwarden Harrow: \"My family has looked after that bell for nine hundred years. The girl who lit it gave us the key. She said, 'Ring it until I come back.' We're still waiting for her.\"",
		"Bellwarden Harrow: \"Nobody can go down the Under-Stair. The people down there are asleep, and I don't want anyone to wake them up.\"",
	])
	harrow.routine = [[0.0, Vector2(4.0, 6.0)], [6.0, Vector2(BELL.x - 6.0, BELL.y + 9.0)], [20.0, Vector2(4.0, 6.0)]]
	# the gate guard on the inside
	villager(-51.0, -4.2, PI / 2.0, {"robe": Color(0.75, 0.20, 0.16), "hair": Color(0.3, 0.2, 0.12), "hat": "cap", "scale": 1.1}, [
		Villager.by_story([["night", "Gate Guard: \"The gate is closed for the night. I can let you out, but you can't come back in until morning. It's dangerous in the field after dark.\""], ["", "Gate Guard: \"Welcome to Sunreach! The market is straight ahead. Please don't touch the bell, and don't hit the phoenixes.\""]]),
	])
	# townsfolk about their day
	var a := villager(-20.0, 2.0, 0.0, {"robe": Color(0.40, 0.56, 0.40), "hair": Color(0.50, 0.28, 0.14), "basket": true}, [
		Villager.by_story([["wand", "Marketgoer Anwen: \"Is that a real wand? My gran used to tell me a story about a girl with a wand. She walked into the lake, and the water moved out of her way.\""], ["", "Marketgoer Anwen: \"I need bread and fruit, and then I'm going home. The bread here is really good, you should try it.\""]]),
		"Marketgoer Anwen: \"Are you from Hearthvale? I heard your bridge broke on the same night our bell stopped ringing. That's strange, isn't it?\"",
	])
	a.routine = [[0.0, _ring(210.0, 20.0)], [7.0, _ring(335.0, 8.2)], [10.0, _ring(65.0, 8.2)], [13.0, Vector2(-8.5, -6.6)], [15.5, _ring(120.0, 8.2)], [18.5, _ring(210.0, 20.0)]]
	a.indoors_at_night = true
	var b := villager(10.0, 20.0, 0.0, {"robe": Color(0.50, 0.38, 0.26), "hair": Color(0.20, 0.14, 0.10), "hat": "straw", "scale": 1.05}, [
		"Carter Bram: \"I carry flour for the mill. I used to drive to Hearthvale too, before the bridge broke. I liked the people there.\"",
		Villager.by_story([["night", "Carter Bram: \"I'm going home to bed. You should too.\""], ["", "Carter Bram: \"Stay on the road after dark. I can run away from the cinderlings, but not from those pale lights. They scare me.\""]]),
	])
	b.routine = [[0.0, _ring(62.0, 20.5)], [6.0, Vector2(-30.0, 1.5)], [9.0, Vector2(1.6, 12.2)], [12.0, Vector2(26.0, -2.0)], [16.0, Vector2(-30.0, 1.5)], [19.0, _ring(62.0, 20.5)]]
	b.indoors_at_night = true
	for kid: Array in [["Tibb", Color(0.86, 0.50, 0.20), Color(0.30, 0.18, 0.10), Vector2(4, 6)], ["Sorrel", Color(0.40, 0.60, 0.80), Color(0.85, 0.55, 0.20), Vector2(-5, 6.5)]]:
		var nm: String = kid[0]
		var c := villager((kid[3] as Vector2).x, (kid[3] as Vector2).y, 0.0, {"robe": kid[1], "hair": kid[2], "scale": 0.72}, [
			"%s: \"We're playing Phoenix and Ash! I'm the Phoenix, so I burn up and then I come back.\"" % nm,
			"%s: \"Nobody wants to be the Ash, because the Ash never gets to come back.\"" % nm,
		])
		c.routine = [[0.0, _ring(152.0, 20.0)], [8.0, kid[3]], [18.5, _ring(152.0, 20.0)]]
		c.wander_radius = 4.0
		c.indoors_at_night = true
	for k in 4:
		var bird := TruePhoenix.new()
		var bp: Vector2 = _ring(80.0 + k * 20.0, 17.0)
		bird.position = ground(bp.x, bp.y) + Vector3(0, 0.2, 0)
		add_child(bird)


## The notice board hands out the cinderling bounty and points at the other errands.
func read_board() -> void:
	var kills: int = int(GameState.flags.get("cull_kills", 0))
	match GameState.quest("cull"):
		0:
			GameState.set_quest("cull", 1)
			GameState.flags["cull_kills"] = 0
			GameState.show_message("NOTICE - from the Gate Captain\n\nThere are cinderlings on the roads in the field. Get rid of FIVE of them, and we will pay you FORTY SUNSTONES here.\n\n(You take a strip of paper to count them on.)")
		1:
			if kills >= 5:
				GameState.set_quest("cull", 2)
				GameState.add_sunstones(40)
				GameState.save_game()
				GameState.show_message("You hand in your strip with five cinderlings on it.\n\nA clerk opens a little window behind the board and gives you FORTY SUNSTONES.")
			else:
				GameState.show_message("NOTICE: Cinderling reward. You have %d of 5.\n\nYou will find them away from the roads by day, and close to the roads at night." % kills)
		_:
			GameState.show_message("Someone has stamped PAID on the cinderling notice.")
	GameState.show_message("There are some other notices:\n\n\"KITE HILL RUN, southwest of the Circle. Ask for Jory. You need wings.\"\n\"LOST: one small phoenix chick. - Maren, Hearthvale\"\n\"I BUY FISH, best from Mirrormere. - Brill\"\n\"PLEASE stay out of Nestwood. People get lost there.\"")


func _dressing() -> void:
	for p: Vector2 in [_ring(18.0, 19.0), _ring(95.0, 19.5), _ring(175.0, 19.0), _ring(265.0, 19.5), _ring(340.0, 33.5), _ring(60.0, 34.0), _ring(130.0, 33.0), _ring(215.0, 34.0), _ring(290.0, 33.5), Vector2(-40, 4.5), Vector2(-28, -4.5), Vector2(28, 4.5)]:
		lantern(p.x, p.y)
	WorldProps.cart(self, -24.0, 5.5, 1.2)
	WorldProps.cart(self, 14.0, -13.5, -0.6, false)
	for p2: Vector2 in [_ring(48.0, 17.0), _ring(138.0, 18.0), _ring(228.0, 17.5), _ring(312.0, 16.5), Vector2(30.0, 20.5), Vector2(-33.0, -9.0)]:
		WorldProps.barrel(self, p2.x, p2.y)
		WorldProps.barrel(self, p2.x + 0.8, p2.y + 0.3)
	for p3: Vector2 in [_ring(75.0, 17.5), _ring(165.0, 17.0), _ring(255.0, 16.0), _ring(350.0, 17.5), Vector2(-36.0, 8.0)]:
		WorldProps.crates(self, p3.x, p3.y, 3)
	WorldProps.laundry(self, _ring(40.0, 29.0), _ring(54.0, 37.0))
	WorldProps.laundry(self, _ring(128.0, 29.0), _ring(142.0, 37.5))
	WorldProps.laundry(self, _ring(220.0, 28.5), _ring(232.0, 37.0))
	for deg: float in [0.0, 90.0, 180.0, 270.0]:
		var pp: Vector2 = _ring(deg + 12.0, 15.5)
		WorldProps.pennant(self, pp.x, pp.y, [Color(0.85, 0.25, 0.15), Color(0.95, 0.75, 0.2)][int(deg / 90.0) % 2], 6.5)
	# alley pots (the seconds) and a few trees in the yards
	for p4: Vector2 in [_ring(45.0, 31.0), _ring(46.5, 31.4), _ring(136.0, 30.5), _ring(225.0, 31.2), _ring(226.5, 30.4), _ring(315.0, 30.8), _ring(182.0, 36.0), _ring(184.0, 36.4), Vector2(-19.8, -29.6), Vector2(-20.7, -30.2)]:
		var pot := Pot.new()
		pot.position = ground(p4.x, p4.y)
		add_child(pot)
	for p5: Vector2 in [_ring(92.0, 38.0), _ring(180.0, 44.0), _ring(250.0, 46.0), _ring(285.0, 44.0), _ring(350.0, 45.0), _ring(120.0, 49.0), _ring(30.0, 49.5)]:
		tree(p5.x, p5.y, 1.3)
	for p6: Vector2 in [_ring(100.0, 41.0), _ring(200.0, 40.0), _ring(300.0, 38.0), _ring(260.0, 50.0), _ring(150.0, 50.0)]:
		bush(p6.x, p6.y)
	var spots: Array = []
	for k in 22:
		var q: Vector2 = _ring(rng.randf() * 360.0, rng.randf_range(36.0, 51.0))
		if growable(q.x, q.y):
			spots.append(q)
	tufts = WorldTufts.new(self, spots)
	add_child(tufts)
