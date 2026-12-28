class_name Gorge
extends Outdoor
## The gorge floor, under the broken bridge: a river that carries her fast one way, three forks in it, a quiet towpath back
## up, and the Trestles, who have been holding up what is left of the bridge for sixty years and are sorry about it.
##   gorge_land.gd   the shape of it: channels, banks, walls that lean    gorge_kit.gd     slate, ledges, caves, green things
##   gorge_river.gd  the water, the current, the song, the Wicket          gorge_places.gd  stairs, falls, gardens, the Old Man, secrets
##   gorge_folk.gd   the Trestles, their houses and their two errands      gorge_cave.gd    the Stoneyard, behind the Wicket
##   gorge_middle.gd what lives in the Stoneyard, and is wearing it        gorge_stair.gd   the ways down, in the village and the field
##
## Kept in GameState.flags, all "gg_...": arrived - verse_dorrit, verse_clem, verse_bea - wicket (the water gate is up) -
## winch0..2, board (the great board in the yard) - dog0..2, middle (it has been put out of its misery) - truth (she has read
## the tally) - told (so has the family) - builder_shard - boat0..2, q_boats - prop0..2, wedge, q_sound - said_* - s* (stones);
## and the usual cache_gg_*, burnt_gg_briar, freed_gg_culvert.

const L := preload("res://scripts/world/gorge_land.gd")
const K := preload("res://scripts/world/gorge_kit.gd")
const C := preload("res://scripts/world/canyon_kit.gd")

var haze := 1.9
var gloom := 1.12                        # (over 1: a green, wet light that comes off everything; the cave turns it down)
var spots: Dictionary = {}               # name -> [place, facing]
var works: Array = []                    # [middle, radius]: nothing is grown or strewn there
var river: GorgeRiver
var places_: GorgePlaces
var folk: GorgeFolk
var cave: GorgeCave
var start_later: Array[CPUParticles3D] = []
var _ways: Array = []                    # [where, how near, area]
var _lifting := false
var _lap_at := 0


func _init() -> void:
	_lap_at = Time.get_ticks_msec()
	L.ensure()
	size = 308.0
	kill_y = -30.0
	setup(4950)
	set_meta("music", "nestwood")
	add_to_group("swim_area")
	lap("land")
	_floor_and_walls()
	lap("rock")
	river = GorgeRiver.new(self)
	add_child(river)
	lap("river")
	places_ = GorgePlaces.new(self)
	add_child(places_)
	lap("places")
	folk = GorgeFolk.new(self)
	add_child(folk)
	lap("folk")
	cave = GorgeCave.new(self)
	add_child(cave)
	lap("cave")
	_growth()
	lap("growth")
	_foes()
	_finds()
	WorldProps.cull_small_things(self)
	WorldProps.merge_static(self, [], 0, -1, 46.0)
	lap("merging")
	for c: Array in L.CHANNELS:
		var z: float = float(c[1])
		while z < float(c[2]):
			var w: float = L.tab(c[4], z)
			if absf(z) < 152.0:
				water_zones.append([Vector2(L.centre(z) + L.tab(c[3], z), z), w + 0.2, L.tab(c[5], z, false)])
			z += maxf(3.0, w * 0.8)
	places = [[Vector2(L.ground(-15.0, 46.0).x, 46.0), 17.0, "underbridge"], [Vector2(L.centre(-134.0), -134.0), 20.0, "gorge_head"], [Vector2(L.centre(-10.0), -10.0), 13.0, "old_man"], [Vector2(L.centre(134.0), 134.0), 14.0, "wicket"], [GorgeCave.YARD, 14.0, "stoneyard"]]
	surface_zones = []
	life = WorldLife.new(self, {"butterflies": 22, "fireflies": 40, "clouds": 0,
		"flocks": [Vector2(L.tow(-120.0).x, -120.0), Vector2(L.tow(12.0).x, 12.0), Vector2(L.tow(108.0).x, 108.0)],
		"fish": [Vector2(L.centre(46.0), 46.0), 7.0, 2.4],
		"water": [[Vector2(L.centre(-140.0), -140.0), 22.0], [Vector2(L.centre(-85.0) - 11.0, -85.0), 16.0], [Vector2(L.centre(-48.0), -48.0), 14.0], [Vector2(L.centre(-5.0), -5.0), 16.0], [Vector2(L.centre(45.0), 45.0), 9.0], [Vector2(L.centre(92.0), 92.0), 15.0], [Vector2(L.centre(134.0), 134.0), 9.0]],
		"night_foes": [[Vector2(L.tow(-92.0).x, -92.0), "wisp"], [Vector2(L.tow(2.0).x, 2.0), "moth"], [Vector2(L.tow(98.0).x, 98.0), "wisp"]]})
	add_child(life)
	lap("life")


func lap(what: String) -> void:
	if OS.get_cmdline_user_args().has("laps"):
		print("       %-16s %d ms" % [what, Time.get_ticks_msec() - _lap_at])
		_lap_at = Time.get_ticks_msec()


func _ready() -> void:
	for p in start_later:
		p.emitting = true
	if not GameState.flag("gg_arrived"):
		GameState.flags["gg_arrived"] = true
		say("You go down through the mist. There is a whole valley down here. It is green and wet, and the river is very loud.\n---\nFlick: \"I never knew there was anything down here!\"\n---\nFlick: \"Look, somebody has put their WASHING out! There are people living here!\"")


func say(t: String) -> void:
	for chunk: String in t.split("\n---\n"):
		if chunk.strip_edges() != "":
			GameState.show_message(chunk)


## An errand's state, also before the lead has written it into GameState.QUESTS.
func errand(id: String, state: int, title: String) -> void:
	if GameState.QUESTS.has(id):
		GameState.set_quest(id, state)
	elif GameState.quest(id) != state:
		GameState.flags["q_" + id] = state
		GameState.toast(("New errand: " if state == 1 else "Errand done: ") + title)
		if state == 2:
			Sfx.play("quest", -8.0)


## What Flick says here when asked.
static func hint() -> String:
	if GameState.flag("gg_told"):
		return "Flick: \"They've put up their new sign. It looks good!\""
	if GameState.flag("gg_truth"):
		return "Flick: \"Poor Dorrit. She thinks it just fell down, all this time.\""
	if GameState.flag("gg_middle"):
		return "Flick: \"I saw a lamp at the back of the Stoneyard. Who would leave a lamp there?\""
	if GameState.flag("gg_board"):
		return "Flick: \"It's really huge, and there are nails in its shell! That must hurt so much.\""
	if GameState.flag("gg_wicket"):
		return "Flick: \"That big board hangs on three chains. I'm sure I heard something behind it.\""
	var n: int = int(GameState.flag("gg_verse_dorrit")) + int(GameState.flag("gg_verse_clem")) + int(GameState.flag("gg_verse_bea"))
	if n == 0:
		return "Flick: \"Somebody was singing under the bridge. Did you hear it? It was something about the river.\""
	if n < 3:
		return "Flick: \"I like that song. But it just stops! There has to be more of it.\""
	return "Flick: \"That song is stuck in my head! The water that shouts LOUDEST, and the OLD MAN who's DRINKING, and then the LIGHT.\""


# ---------------------------------------------------------------- rock

func height_at(x: float, z: float) -> float:
	return L.height(x, z)


func path_at(x: float, z: float) -> float:
	return smoothstep(1.4, 0.7, absf(x - L.centre(z) - L.tow_u(z)))


func leaf_palette() -> Array[Color]:
	return [Color(0.20, 0.40, 0.14), Color(0.30, 0.48, 0.16), Color(0.14, 0.32, 0.16), Color(0.42, 0.52, 0.18), Color(0.24, 0.44, 0.20)]


func surface_at(p: Vector3) -> String:
	for z: Array in surface_zones:
		var c: Vector2 = z[0]
		if Vector2(p.x - c.x, p.z - c.y).length() < float(z[1]) and absf(p.y - float(z[3])) < 1.2:
			return str(z[2])
	if not L.inside(p.x, p.z) or p.y > L.height(p.x, p.z) + 0.4:
		return "stone"
	if L.shore(p.x, p.z) < 1.0:
		return "stone"
	return "dirt" if path_at(p.x, p.z) > 0.5 else "grass"


func _floor_and_walls() -> void:
	var chunk := 32
	if (L.walls[0] as Array).is_empty():
		var made: Array = L.sheets(chunk)
		for e: Array in made[0]:
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e[0])
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(e[1])
			(L.walls[0] as Array).append([mesh, shape, e[2]])
		for arr: Array in made[1]:
			var w := ArrayMesh.new()
			w.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			(L.walls[1] as Array).append(w)
	for e: Array in L.walls[0]:
		var body := StaticBody3D.new()
		body.set_meta("nobake", true)
		body.set_meta("terrain", true)
		var mi := WorldProps.part(body, e[0], K.mat(e[2]))
		if e[2] == "wall":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		var cs := CollisionShape3D.new()
		cs.shape = e[1]
		body.add_child(cs)
		add_child(body)


# ---------------------------------------------------------------- water

## The river, the water in the Stoneyard, or nothing.
func water_level(p: Vector3) -> float:
	if cave != null and cave.holds(p):
		return cave.water_level(p)
	if not L.inside(p.x, p.z):
		return -INF
	if L.shore(p.x, p.z) > 0.5:
		return -INF
	return L.level(p.x, p.z)


func current_at(p: Vector3) -> Vector3:
	if cave != null and cave.holds(p):
		return cave.current_at(p)
	if not L.inside(p.x, p.z):
		return Vector3.ZERO
	return L.flow(p.x, p.z)


# ---------------------------------------------------------------- what grows here

## Many of one thing, drawn at once, in lengths of the gorge.
func batch(mesh: Mesh, mat: Material, xf: Array, reach: float = 70.0) -> void:
	var cells: Dictionary = {}
	for t: Transform3D in xf:
		var key: int = int(floor(t.origin.z / 28.0))
		if not cells.has(key):
			cells[key] = []
		(cells[key] as Array).append(t)
	for key2: int in cells:
		var list: Array = cells[key2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		var mid: Vector3 = (list[0] as Transform3D).origin
		for i in list.size():
			var t2: Transform3D = list[i]
			mm.set_instance_transform(i, Transform3D(t2.basis, t2.origin - mid))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.position = mid
		mmi.visibility_range_end = reach + 14.0
		mmi.visibility_range_end_margin = 5.0
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.extra_cull_margin = 1.0
		Settings.thin(mmi)
		add_child(mmi)


var _near_z: Dictionary = {}             # the works, by the strip of the gorge they stand in
var _filed := 0


func clear_of(p: Vector3, r: float) -> bool:
	while _filed < works.size():
		var w: Array = works[_filed]
		var reach: float = float(w[1]) + 1.5
		for k in range(int(floor(((w[0] as Vector3).z - reach) / 4.0)), int(floor(((w[0] as Vector3).z + reach) / 4.0)) + 1):
			if not _near_z.has(k):
				_near_z[k] = []
			(_near_z[k] as Array).append(w)
		_filed += 1
	for w2: Array in _near_z.get(int(floor(p.z / 4.0)), []):
		var at: Vector3 = w2[0]
		if absf(p.y - at.y) < 5.0 and Vector2(p.x - at.x, p.z - at.z).length() < float(w2[1]) + r:
			return false
	return true


static var _grown: Array = []            # [what stood where, the sets, where the dice were after]: the same works, the same green

func _growth() -> void:
	var key: int = hash(works)
	if _grown.is_empty() or int(_grown[0]) != key:
		var found: Dictionary = {}
		_strew(found)
		_grown = [key, found, rng.state]
	var sets: Dictionary = _grown[1]
	rng.state = _grown[2]
	batch(C.plant("gg_fern", 15, 0.72, 0.075, 0.80), K.mat("fern"), sets.get("fern", []))
	batch(C.plant("gg_fern2", 12, 0.95, 0.060, 0.62), K.mat("fern_pale"), sets.get("fern_pale", []))
	batch(C.plant("gg_fern3", 17, 0.52, 0.085, 0.95), K.mat("fern_blue"), sets.get("fern_blue", []))
	batch(C.plant("gg_tuft", 13, 0.40, 0.018, 0.50), K.mat("fern_pale"), sets.get("tuft", []), 45.0)
	batch(C.plant("gg_reed", 11, 1.35, 0.022, 0.22), K.mat("reed"), sets.get("reed", []))
	batch(K.ivy(), K.mat("ivy"), sets.get("ivy", []), 80.0)
	batch(K.hewn(31, Vector3(2.0, 1.2, 1.6)), K.mat("river"), sets.get("stone", []), 55.0)
	for k2 in 4:
		var l2: float = [3.5, 5.5, 7.5, 10.5][k2]
		batch(K.vine(k2, l2), K.mat("vine"), sets.get("vine%d" % k2, []), 120.0)
		batch(K.vine(k2, l2), K.mat("vine_red"), sets.get("vine_red%d" % k2, []), 120.0)
	for id: String in ["petal_pink", "petal_white", "petal_blue"]:
		for k3 in 2:
			batch(K.spire(k3), K.mat(id), sets.get(id + str(k3), []), 60.0)
	# lilies where the water is not going anywhere
	var pads: Array = []
	for i4 in 420:
		var z4: float = rng.randf_range(-146.0, 146.0)
		var u4: float = rng.randf_range(-12.0, 12.0)
		var x4: float = L.centre(z4) + u4
		var d4: float = L.shore(x4, z4)
		if d4 > -0.4 or d4 < -3.4 or L.flow(x4, z4).length() > 0.85:
			continue
		var s4: float = rng.randf_range(0.45, 0.95)
		pads.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s4, 1.0, s4)), Vector3(x4, L.level(x4, z4) + 0.035, z4)))
	batch(K.pad(), K.mat("pad"), pads)
	lap("- batched")
	# trees that have had to reach for it
	for e: Array in [[-134.0, 15.0, 1.1], [-126.0, -13.0, 0.9], [-90.0, -1.0, 1.5], [-82.0, 1.5, 1.2], [-101.0, 18.8, 0.9], [-64.0, 17.4, 0.9], [-22.0, -2.0, 0.9], [-8.0, 0.4, 1.35], [4.0, -1.5, 1.1], [10.0, -13.5, 0.8], [86.0, 0.5, 1.4], [96.0, -0.6, 1.1], [104.0, 17.2, 0.9], [138.0, 14.5, 1.0], [126.0, -11.6, 0.8]]:
		var q: Vector3 = L.ground(e[1], e[0])
		if clear_of(q, 1.0) and (path_at(q.x, q.z) < 0.01 and absf(q.x - L.centre(q.z) - L.tow_u(q.z)) > 1.9):
			tree(q.x, q.z, e[2])
	# and up on the rim, where there is all the light anybody could want
	for k4 in 34:
		var z5: float = -140.0 + k4 * 8.4
		var side5: int = k4 % 2
		var u5: float = L.wall_u(side5, z5, L.RIM) + 3.5 + 3.0 * absf(sin(k4 * 1.7))
		var x5: float = L.centre(z5) + (-u5 if side5 == L.WEST else u5)
		_rim_tree(Vector3(x5, L.RIM + 0.6, z5), 1.1 + 0.6 * absf(sin(k4 * 2.3)))
	for k5 in 70:
		var z6: float = -144.0 + k5 * 4.2
		var side6: int = k5 % 2
		var q6: Vector3 = L.bank(side6, z6 + sin(k5 * 3.0) * 1.5, 0.84 + 0.14 * absf(sin(k5 * 1.7)))
		var big: float = 0.4 + 1.0 * pow(absf(sin(k5 * 2.9)), 2.0)
		if clear_of(q6, 1.4) and absf(q6.x - L.centre(q6.z) - L.tow_u(q6.z)) > 0.9 + big * 1.3 and L.shore(q6.x, q6.z) > 0.8 and not _by_hole(side6, q6.z, q6.y + 1.0):
			K.boulder(self, q6, big)



## Everything that grows by chance, into `sets` (name -> transforms): on the floor, on the walls, and let down from the rim.
func _strew(sets: Dictionary) -> void:
	var put := func(id: String, t: Transform3D) -> void:
		if not sets.has(id):
			sets[id] = []
		(sets[id] as Array).append(t)
	# on the floor: ferns under the walls, spires in drifts, reeds in the slack, stones along the water
	for i in 7000:
		var z: float = rng.randf_range(-148.0, 148.0)
		var u: float = rng.randf_range(-L.foot(L.WEST, z) + 0.3, L.foot(L.EAST, z) - 0.3)
		var p: Vector3 = L.ground(u, z)
		var d: float = L.shore(p.x, z)
		if d < -1.1:
			continue
		var s: float = rng.randf_range(0.7, 1.35)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s)), p - Vector3(0, 0.03, 0))
		if d < 0.5:
			if L.flow(p.x, z).length() < 0.5 and noise.get_noise_2d(p.x * 3.0, z * 3.0) > 0.06:
				put.call("reed", xf)
			continue
		if not clear_of(p, 0.25) or path_at(p.x, z) > 0.35:
			continue
		var wall: float = minf(u + L.foot(L.WEST, z), L.foot(L.EAST, z) - u)
		var patch: float = noise.get_noise_2d(p.x * 2.4 + 70.0, z * 2.4)
		if d < 1.3:
			if i % 3 == 0:
				var ss: float = rng.randf_range(0.10, 0.30)
				put.call("stone", Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(ss, ss * 0.7, ss)), p + Vector3(0, ss * 0.12, 0)))
		elif wall < 4.0 or patch > 0.12:
			put.call(["fern", "fern_pale", "fern_blue"][int(absf(patch) * 40.0 + z * 0.04 + 40.0) % 3], xf)
		elif patch < -0.16:
			put.call(["petal_pink", "petal_white", "petal_blue"][int(z * 0.05 + 40.0) % 3] + str(i % 2), xf)
		else:
			put.call("tuft", xf)
	lap("- floor")
	# on the walls: ferns on every slab, ivy, and creepers let down from above
	for i2 in 2300:
		var z2: float = rng.randf_range(-147.0, 147.0)
		var side: int = i2 % 2
		var b: float = L.base(side, z2)
		var y: float = b + pow(rng.randf(), 1.7) * 40.0 + 0.8
		var p2: Vector3 = L.on_wall(side, z2, y, -0.10)
		if not clear_of(p2, 0.6) or _by_hole(side, z2, y):
			continue
		var out := Vector3(1.0 if side == L.WEST else -1.0, 0, 0)
		var s2: float = rng.randf_range(0.8, 1.7)
		if i2 % 11 < 4:
			var n: Vector3 = (L.on_wall(side, z2 + 0.7, y) - L.on_wall(side, z2 - 0.7, y)).cross(L.on_wall(side, z2, y + 0.7) - L.on_wall(side, z2, y - 0.7)).normalized()
			if n.dot(out) < 0.0:
				n = -n
			var side_: Vector3 = Vector3.UP.cross(n).normalized()
			put.call("ivy", Transform3D(Basis(side_, n.cross(side_), n) * Basis(Vector3.BACK, rng.randf() * TAU).scaled(Vector3.ONE * s2 * 1.2), p2 + n * 0.12))
		else:
			put.call(["fern", "fern_blue", "fern_pale"][i2 % 3], Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s2) , p2))
	lap("- walls")
	for i3 in 620:
		var z3: float = rng.randf_range(-146.0, 146.0)
		var side3: int = i3 % 2
		var y3: float = L.RIM + noise.get_noise_2d(z3, 5.0) * 3.0 - 0.6 if i3 % 5 < 3 else L.base(side3, z3) + rng.randf_range(9.0, 34.0)
		var k: int = i3 % 4
		var long: float = [3.5, 5.5, 7.5, 10.5][k]
		if y3 < L.RIM - 4.0 and _by_hole(side3, z3, y3 - long * 0.5, long * 0.5 + 1.0):
			continue
		var p3: Vector3 = L.on_wall(side3, z3, y3, 0.12)
		if not clear_of(p3 - Vector3(0, long, 0), 1.0):
			continue
		put.call(("vine_red" if i3 % 13 == 0 else "vine") + str(k), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p3))
	lap("- strewn")


## Is this place on a wall close to an opening in it?
func _by_hole(side: int, z: float, y: float, tall: float = 0.0) -> bool:
	for id: String in L.HOLES:
		var h: Array = L.HOLES[id]
		if int(h[0]) == side and absf(z - float(h[1])) < float(h[3]) + 1.7 and y > L.sill(id) - 1.0 - tall and y < L.sill(id) + float(h[4]) + 1.6 + tall:
			return true
	return false


## `solid`: one she can get to (the Old Man's hat). It stands in her way, and a blade bites it and no more: it is the hat.
func _rim_tree(p: Vector3, s: float, solid: bool = false) -> void:
	var b: StaticBody3D = Timber.new() if solid else StaticBody3D.new()
	b.position = p
	add_child(b)
	var top: Vector3 = Vector3(0, 3.4, 0.2) * s
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, -2.5, 0), Vector3(0.2, 1.6, 0) * s, top]), [0.34 * s, 0.26 * s, 0.15 * s], 7), K.mat("trunk"))
	for k in 4:
		var r: float = (1.3 + 0.5 * absf(sin(k * 2.0 + p.z))) * s
		WorldProps.part(b, _canopy[k % 5], _leaf_mats[(k + int(absf(p.z))) % 3], Vector3(sin(k * 2.2) * 1.1, 3.6 + 0.5 * sin(k * 1.7 + p.z), cos(k * 2.2) * 1.1) * s, Vector3(r, r * 0.8, r))
	if solid:
		limb_collider(b, Vector3(0, -0.6, 0), top, 0.27 * s)


# ---------------------------------------------------------------- coming and going

## prev: the area she comes from. From the village she comes down the west stair, from the field down the east one.
func spawn_for(prev: String) -> Array:
	return spots["stair_e" if prev == "field" else "stair_w"]


func add_way(at: Vector3, near: float, target: String) -> void:
	_ways.append([at, near, target])


func safe_ground(p: Vector3) -> bool:
	if cave.holds(p):
		return cave.safe_ground(p)
	return p.y < 40.0 and L.inside(p.x, p.z, -6.0)


func _process(delta: float) -> void:
	super._process(delta)
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or _lifting:
		return
	var p: Vector3 = ember.global_position
	life._bfly_node.visible = not cave.holds(p) and not GameState.is_night()
	gloom = move_toward(gloom, 0.42 if cave.holds(p) else 1.12, delta * 0.8)
	for e: Array in _ways:
		var off: Vector3 = p - (e[0] as Vector3)
		if Vector2(off.x, off.z).length() < float(e[1]) and absf(off.y) < 3.0 and not ember.frozen:
			get_tree().call_group("main", "goto", e[2])
			return
	# out over the top there is nothing but the back of the scenery
	if p.y > L.RIM + 0.5 and not ember.frozen:
		_back(ember)


func _back(ember: EmberPlayer) -> void:
	_lifting = true
	ember.frozen = true
	var main: Node = null
	for n in get_tree().get_nodes_in_group("main"):
		if "weather_dim" in n:
			main = n
	await create_tween().tween_property(main.get("hud"), "fade", 1.0, 0.3).finished
	main.call("respawn")
	await get_tree().physics_frame
	ember.frozen = false
	say("Flick: \"That's only the way back to the top. We've been up there, and there are stairs, so we don't have to climb.\"")
	await create_tween().tween_property(main.get("hud"), "fade", 0.0, 0.4).finished
	_lifting = false


# ---------------------------------------------------------------- trouble, and what lies about

func _foes() -> void:
	var put := func(n: Node3D, p: Vector3, yaw: float = 0.0) -> void:
		n.position = p + Vector3(0, 0.05, 0)
		n.rotation.y = yaw
		add_child(n)
	# (nothing within reach of a stair, a verse, a rope, or anywhere the river is likely to put her down)
	put.call(FoeTwigling.new(), L.ground(L.tow_u(-100.0) + 1.0, -100.0))
	put.call(FoeTwigling.new(), L.ground(L.tow_u(-97.0) - 0.8, -97.0))
	put.call(FoeSinker.new(), L.tow(-22.0))
	put.call(Cinderling.new(), L.tow(6.0))
	put.call(Cinderling.new(), L.tow(98.0))
	put.call(FoeGloam.new(), L.tow(106.0))
	put.call(FoeGloam.new(), L.bank(L.WEST, 88.0, 0.5))
	# one skimmer, at the slack end of the last pool, that keeps to its own end
	var sk := FoeSkimmer.new()
	sk.notice = 7.5
	sk.leash = 9.0
	sk.position = L.midstream("last", 143.5) + Vector3(2.0, 0, 0)
	add_child(sk)


func _finds() -> void:
	var n: Array[int] = [0]                # (a lambda keeps its own copy of a plain number)
	var put := func(value: int, p: Vector3) -> void:
		n[0] += 1
		VillageBuild.kept_stone(self, "gg_s%d" % n[0], value, p)
	# up and down the towpath, and where somebody who looks about would look
	for e: Array in [[-138.0, 1], [-106.0, 1], [-70.0, 1], [-40.0, 5], [0.0, 1], [20.0, 1], [82.0, 1], [112.0, 5]]:
		put.call(e[1], L.ground(L.tow_u(e[0]) + 1.6 * sin(float(e[0])), e[0]))
	for e2: Array in [[-142.0, 0.6, 5], [-122.0, 0.8, 1], [-24.0, 0.6, 1], [14.0, 0.6, 5], [76.0, 0.6, 1], [110.0, 0.6, 5], [140.0, 0.5, 5]]:
		put.call(e2[2], L.bank(L.WEST, e2[0], e2[1]))
	# in the river itself: a line of them down each arm
	for e3: Array in [["loud", -104.0, 1], ["loud", -94.0, 1], ["loud", -85.0, 5], ["loud", -72.0, 1], ["quiet", -98.0, 1], ["quiet", -84.0, 1], ["quiet", -72.0, 5], ["squeeze", -50.0, 1], ["squeeze", -38.0, 1],
			["oldman", -18.0, 1], ["oldman", 4.0, 5], ["by", -20.0, 1], ["by", -6.0, 1], ["by", 10.0, 5], ["light", 82.0, 1], ["light", 94.0, 5], ["light", 106.0, 1], ["dark", 84.0, 1], ["dark", 98.0, 20]]:
		put.call(e3[2], L.midstream(e3[0], e3[1]) - Vector3(0, 0.30, 0))
	# on the bottom
	for e4: Array in [["head", -138.0, 20], ["pool", 42.0, 20], ["last", 142.0, 5]]:
		var m: Vector3 = L.midstream(e4[0], e4[1])
		put.call(e4[2], Vector3(m.x, height_at(m.x, m.z) + 0.02, m.z))
	# on the islands
	for e5: Array in [[-86.0, 0.5, 5], [-2.0, -0.4, 5], [92.0, 0.3, 5]]:
		put.call(e5[2], L.ground(e5[1], e5[0]) + Vector3(0, 0.05, 0))
