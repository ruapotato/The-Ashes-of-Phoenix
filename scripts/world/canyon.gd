class_name Canyon
extends Outdoor
## The Rising Canyon, north-east of Sunreach Field: a gorge sixty metres deep where all the wind goes up. A river at the
## bottom, a camp of wind-people on a ledge, and the Aerie (dungeon six) behind a door high in the head wall.
##   canyon_land.gd    the shape of it: benches, cliffs, openings       canyon_kit.gd   rock, caves, bridges, cloth, kites
##   canyon_breath.gd  the one wind and its four mouths, and the door   canyon_camp.gd  the wind-people, their shop and errands
##   canyon_places.gd  everything else: garden, slot, gallery, Candle, arch, the Swallow Stair and the rim
##   canyon_gust.gd    a wind with sheltered places in it                canyon_mouth.gd the way in, out in Sunreach Field
##
## Kept in GameState.flags, all "cn_...": arrived, met, reed, crown, door, held (see canyon_breath.gd) - read_garden, read_slot,
## read_perch, vanes (Barney's errand: 1 asked, 2 paid) - kite (Sukie's: 1 told, 2 she has it, 3 given back) - bought_shard,
## bought_tell - lift - after - said_* - s* (sunstones picked up); and the usual cache_cn_* and freed_canyon_gallery.
## "aerie_done" (the dungeon's) changes the place.

const L := preload("res://scripts/world/canyon_land.gd")
const K := preload("res://scripts/world/canyon_kit.gd")

var haze := 0.85
var spots: Dictionary = {}               # name -> [place, facing]
var breath: CanyonBreath
var places_: CanyonPlaces
var camp: CanyonCamp
var after := false                       # the dungeon is done
var rig_camera: Callable
var cloth := CanyonKit.Cloth.new()       # every small flag in the place, one mesh
var start_later: Array[CPUParticles3D] = []      # (particles may not be started before they are in the tree)
var _river: ShaderMaterial
var _ways: Array = []                    # [where, how near, area]
var _lifting := false
var _lap_at := 0


func _init() -> void:
	_lap_at = Time.get_ticks_msec()
	L.ensure()
	size = 300.0
	set_meta("rough_ground", true)
	kill_y = -14.0
	after = GameState.flag("aerie_done")
	setup(6060)
	add_to_group("swim_area")
	rig_camera = _rig_camera
	_walls()
	_water()
	_mesas()
	lap("rock")
	breath = CanyonBreath.new(self)
	add_child(breath)
	breath.build()
	lap("breath")
	places_ = CanyonPlaces.new(self)
	add_child(places_)
	lap("places")
	camp = CanyonCamp.new(self)
	add_child(camp)
	lap("camp")
	_growth()
	lap("growth")
	K.hang(self, cloth, "cloth")
	_foes()
	_finds()
	WorldProps.cull_small_things(self)
	WorldProps.merge_static(self, [], 0, -1, 52.0)
	lap("merging")
	places = [[Vector2(L.bench(L.WEST, 0, 40.0, 0.5).x, 40.0), 15.0, "canyon_camp"], [Vector2(L.bench(L.EAST, 0, -16.0, 0.8).x, -16.0), 11.0, "canyon_garden"], [Vector2(0, -138.0), 16.0, "aerie_door"]]
	life = WorldLife.new(self, {"butterflies": 16, "fireflies": 26, "clouds": 0, "flocks": [Vector2(L.bank(L.WEST, 96.0, 0.7).x, 96.0), Vector2(L.bank(L.EAST, -30.0, 0.7).x, -30.0)],
		"water": [[Vector2(L.centre(90.0) + 4.0, 90.0), 12.0], [Vector2(L.centre(20.0) - 4.0, 20.0), 12.0], [Vector2(L.centre(-60.0) + 5.0, -60.0), 12.0], [Vector2(L.centre(-112.0) + 5.0, -112.0), 16.0]],
		"night_foes": [] if after else [[Vector2(L.bank(L.EAST, 88.0, 0.6).x, 88.0), "wisp"], [Vector2(L.bank(L.WEST, -20.0, 0.6).x, -20.0), "wisp"], [Vector2(L.bank(L.EAST, -56.0, 0.7).x, -56.0), "moth"]]})
	add_child(life)
	exit_to("field", L.centre(141.0) - 1.0, 141.0, 5.5)
	lap("life")


func lap(what: String) -> void:
	if OS.get_cmdline_user_args().has("laps"):
		print("       %-16s %d ms" % [what, Time.get_ticks_msec() - _lap_at])
		_lap_at = Time.get_ticks_msec()


func _ready() -> void:
	if GameState.flag("cn_door"):
		door_open()          # (opened on an earlier day)
	for p in start_later:
		p.emitting = true
	if after and not GameState.flag("cn_after"):
		GameState.flags["cn_after"] = true
		say("Something is different. The canyon is not roaring anymore. It is playing a tune.\n---\nAll four mouths are singing. A dozen golden birds are flying around on the wind.\n---\nFlick: \"That's my auntie Sorrel! And that's Bracken! They came back, Ember! They're just playing in it!\"")
		return
	if not GameState.flag("cn_arrived"):
		GameState.flags["cn_arrived"] = true
		say("You are at the bottom of a deep canyon. The wind here blows straight up.\n---\nFlick: \"Look at that leaf, it's falling UP! That's so weird. I'm going to hold on to your hair, okay?\"")
	goal()


## The errand of the moment, in words that point at the next clue.
func goal() -> void:
	if not is_inside_tree() or after or GameState.has_item("updraft"):
		return
	var t := "See what's in the canyon"
	if GameState.flag("cn_door"):
		t = "The feathered door is open"
	elif breath.now == 3:
		t = "The wind goes all the way up to the door now"
	elif breath.now == 4:
		t = "The wind has nowhere to go"
	elif breath.now == 2:
		t = "Grandfather has the wind now"
	elif breath.now == 1:
		t = "The Reed has the wind now"
	elif GameState.flag("cn_met") or GameState.flag("cn_said_1"):
		t = "The wind doesn't reach the door anymore"
	elif GameState.flag("cn_arrived"):
		t = "There's a door, high up in the cliff"
	GameState.set_objective(t)


func say(t: String) -> void:
	for chunk: String in t.split("\n---\n"):
		if chunk.strip_edges() != "":
			GameState.show_message(chunk)


## Remembers which broken thing she is holding together, so that a save can put it back in her hands.
func held(_b: Broken, id: String, on: bool) -> void:
	if on:
		GameState.flags["cn_held"] = id
	elif GameState.flags.get("cn_held", "") == id:
		GameState.flags.erase("cn_held")


func _main() -> Node:
	for n in get_tree().get_nodes_in_group("main"):
		if "weather_dim" in n:
			return n
	return null


func _rig_camera() -> void:
	var main: Node = _main()
	if main != null:
		((main.get("rig") as FollowCamera).camera).make_current()


# ---------------------------------------------------------------- rock and water

func height_at(x: float, z: float) -> float:
	return L.height(x, z)


func bank_color(_x: float, _z: float) -> Color:
	return Color(0.66, 0.44, 0.26)


func surface_at(p: Vector3) -> String:
	for z: Array in surface_zones:
		var c: Vector2 = z[0]
		if Vector2(p.x - c.x, p.z - c.y).length() < float(z[1]) and p.y > float(z[3]) and p.y < float(z[3]) + 4.0:
			return str(z[2])
	return "dirt" if p.y < 4.0 or absf(p.y - 16.0) < 1.0 else "stone"


func _walls() -> void:
	var chunk := 32
	for wall in [-1, L.WEST, L.EAST, L.HEAD]:
		var last: int = (L.N if wall != L.HEAD else L.stations(L.HEAD)) - 1
		var i := 0
		while i < last:
			var j: int = mini(last, i + chunk)
			if last - j < 6:
				j = last
			var made: Array = L.sheet(wall, i, j)
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made[0])
			var body := StaticBody3D.new()
			body.set_meta("nobake", true)
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = K.mat("rock")
			body.add_child(mi)
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(made[1])
			var cs := CollisionShape3D.new()
			cs.shape = shape
			body.add_child(cs)
			body.set_meta("terrain", true)
			add_child(body)
			i = j


func _water() -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in L.N:
		var z: float = L.Z0 + i * L.STEP
		var c: float = L.centre(z) + L.river_mid(z)
		var w: float = L.river_half(z) + 1.5
		for k in 5:
			verts.append(Vector3(c + lerpf(-w, w, k / 4.0), 0.0, z))
			uvs.append(Vector2(k / 4.0, z))
		if i > 0:
			for k2 in 4:
				var a: int = (i - 1) * 5 + k2
				idx.append_array(PackedInt32Array([a, a + 1, a + 5, a + 1, a + 6, a + 5]))
	_river = ShaderMaterial.new()
	_river.shader = load("res://shaders/canyon_water.gdshader")
	var mi := WorldProps.part(self, MeshKit.build(verts, uvs, idx), _river)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The level of the river, or -INF. (Nobody is in the river who is on a ledge over it.)
func water_level(p: Vector3) -> float:
	if p.y > 1.5 or p.z < L.HEAD_Z - 16.5:
		return -INF
	return 0.0 if L.wet(p.x, p.z) > 0.05 else -INF


func current_at(p: Vector3) -> Vector3:
	if water_level(p) == -INF:
		return Vector3.ZERO
	return Vector3((L.centre(p.z + 2.0) + L.river_mid(p.z + 2.0) - L.centre(p.z) - L.river_mid(p.z)) * 0.4, 0, 0.8) * L.wet(p.x, p.z)


## Flat-topped hills standing about beyond the rim.
func _mesas() -> void:
	for k in 15:
		var a: float = TAU * k / 15.0 + 0.15 * sin(k * 5.0)
		var d: float = 190.0 + 90.0 * absf(sin(k * 2.7))
		var h: float = 62.0 + 46.0 * absf(sin(k * 1.9 + 1.0))
		var r: float = 20.0 + 16.0 * absf(sin(k * 3.3))
		var b := WorldProps.body(self, Vector3(sin(a) * d, -5.0, cos(a) * d * 1.15))
		var prof: Array = [[0.0, r * 1.7, r * 1.5], [h * 0.42, r * 1.22, r * 1.1], [h * 0.5, r * 1.02, r * 0.95], [h * 0.82, r * 0.95, r * 0.9], [h * 0.86, r * 1.02, r * 0.95], [h, r * 0.95, r * 0.9], [h + 0.5, r * 0.5, r * 0.5]]
		var mi := WorldProps.part(b, K.weathered(MeshKit.column(prof, 22), 1.6, b.position, 0.3), K.mat("rock"))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- what grows here

## Many of one thing, drawn at once, in lengths of the canyon.
func batch(mesh: Mesh, mat: Material, xf: Array, reach: float = 90.0) -> void:
	var cells: Dictionary = {}
	for t: Transform3D in xf:
		var key: int = int(floor(t.origin.z / 36.0))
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
		mmi.visibility_range_end = reach
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


func _clear_of(p: Vector3, r: float) -> bool:
	for m in breath.mouths:
		if Vector2(p.x - m.x, p.z - m.z).length() < 5.2 + r:
			return false
	for id: String in spots:
		var q: Vector3 = spots[id][0]
		if q.distance_to(p) < 1.7 + r:
			return false
	return true


## What has come off the walls and lies where it landed: along the foot of every cliff, the big pieces nearest to it. Low enough
## to be stepped over, and never in a doorway. (Its own dice: nothing else here may move because of it.)
func _talus() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 4471
	var kinds: Array = [[], [], []]
	for i in 1500:
		var side: int = L.WEST if i % 2 == 0 else L.EAST
		var z: float = dice.randf_range(-118.0, 128.0)
		z += 3.0 * sin(z * 0.9) + 2.0 * sin(z * 2.3)          # (it lies in heaps, not in a row)
		var near: float = pow(dice.randf(), 1.8)
		var p: Vector3 = L.bank(side, z, 1.0 - near * 0.16)
		var big: float = lerpf(0.34, 0.08, near) * dice.randf_range(0.5, 1.15)
		if i % 5 == 0:
			var b: int = dice.randi() % 3
			if absf(L.tab((L.W_D if side == L.WEST else L.E_D)[b], z)) < 3.2:
				continue
			p = L.bench(side, b, z, 0.985 - near * 0.05)
			big *= 0.7
		var shut := false
		for id: String in L.HOLES:
			var h: Array = L.HOLES[id]
			shut = shut or (int(h[0]) == side and absf(z - float(h[1])) < float(h[3]) + 1.6)
		if shut or p.y < 0.6 or not _clear_of(p, 0.4):
			continue
		var at := Vector3(p.x, height_at(p.x, p.z) + big * 0.18, p.z)
		(kinds[i % 3] as Array).append(Transform3D(Basis.from_euler(Vector3(dice.randf_range(-0.5, 0.5), dice.randf() * TAU, dice.randf_range(-0.5, 0.5))).scaled(Vector3(big * 1.25, big * 0.85, big)), at))
	for k in 3:
		batch(MeshKit.rock(dice, 0.22), K.mat("loose"), kinds[k], 60.0)


func _growth() -> void:
	var sage: Array = []
	var dry: Array = []
	var reed: Array = []
	var stones: Array = []
	for i in 620:
		var z: float = rng.randf_range(-120.0, 132.0)
		var side: int = L.WEST if rng.randf() < 0.55 else L.EAST
		var t: float = rng.randf()
		var p: Vector3 = L.bank(side, z, t)
		if i % 3 == 0:
			var b: int = rng.randi() % 3
			if b == 2 or absf(L.tab((L.W_D if side == L.WEST else L.E_D)[b], z)) > 2.5:
				p = L.bench(side, b, z, rng.randf_range(0.12, 0.92))
		if not _clear_of(p, 0.3) or slope_at(p.x, p.z) > 0.9 or p.y < 0.35 or (side == L.WEST and absf(p.y - 16.0) < 0.8 and z > 20.0 and rng.randf() < 0.85):
			continue
		var s: float = rng.randf_range(0.6, 1.3)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s)), p - Vector3(0, 0.04, 0))
		var pick: float = noise.get_noise_2d(p.x * 2.0, p.z * 2.0)
		if p.y < 0.9 and t < 0.3:
			reed.append(xf)
		elif pick > 0.02:
			sage.append(xf)
		else:
			dry.append(xf)
		if i % 4 == 0:
			var ss: float = rng.randf_range(0.10, 0.34)
			stones.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(ss, ss * 0.7, ss)), p + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8)) * Vector3(1, 0, 1)))
	for t3 in stones.size():
		var sx: Transform3D = stones[t3]
		sx.origin.y = height_at(sx.origin.x, sx.origin.z) + 0.03
		stones[t3] = sx
	batch(K.plant("sage", 15, 0.55, 0.028, 0.55), K.mat("sage"), sage)
	batch(K.plant("dry", 13, 0.62, 0.016, 0.42), K.mat("dry"), dry)
	batch(K.plant("reed", 11, 1.35, 0.022, 0.24), K.mat("fern"), reed)
	batch(K.weathered(MeshKit.round_box(Vector3(2.0, 1.3, 1.6), 0.34, 0.3, 31), 0.3), K.mat("loose"), stones, 70.0)
	_talus()
	# tough little trees that have had to lean all their lives
	for e: Array in [[L.WEST, 88.0, 0.72, 1.0], [L.EAST, 72.0, 0.8, 1.3], [L.EAST, 26.0, 0.72, 0.9], [L.WEST, 2.0, 0.75, 1.2], [L.EAST, -58.0, 0.7, 1.0], [L.EAST, 118.0, 0.7, 0.8]]:
		_juniper(L.bank(e[0], e[1], e[2]), e[3])
	for e2: Array in [[L.WEST, 2, -20.0, 0.4, 1.1], [L.EAST, 2, -52.0, 0.5, 1.3], [L.EAST, 2, 60.0, 0.5, 1.0], [L.EAST, 1, -72.5, 0.55, 0.7], [L.EAST, 0, 45.0, 0.75, 0.8]]:
		_juniper(L.bench(e2[0], e2[1], e2[2], e2[3]), e2[4])
	# fallen rock along the feet of the cliffs
	for k in 46:
		var z2: float = -118.0 + k * 5.4
		var side2: int = L.WEST if k % 2 == 0 else L.EAST
		var q: Vector3 = L.bank(side2, z2 + sin(k * 3.0) * 1.5, 0.80 + 0.16 * absf(sin(k * 1.7)))
		if _clear_of(q, 1.6) and not places_.keep_clear(q):
			K.boulder(self, q, 0.45 + 1.0 * pow(absf(sin(k * 2.9)), 2.0))


func _juniper(p: Vector3, s: float) -> void:
	var b := WoodTree.new()
	b.position = p - Vector3(0, 0.2, 0)
	add_child(b)
	var crown := Node3D.new()
	b.add_child(crown)
	b.crown = crown
	b.leaf = _bush_mats[0]
	b.hp = 6
	var way := Vector3(0.25, 0, 1.0).normalized()             # downwind
	var pts := MeshKit.bezier(Vector3.ZERO, Vector3(0.2, 0.9, -0.3) * s, way * 0.5 * s + Vector3(0, 1.5, 0) * s, way * 1.7 * s + Vector3(0, 2.0, 0) * s, 8)
	WorldProps.part(b, K.weathered(MeshKit.tube(pts, [0.30 * s, 0.24 * s, 0.20 * s, 0.18 * s, 0.17 * s, 0.14 * s, 0.11 * s, 0.09 * s, 0.05 * s], 8), 0.05, p, 3.0), WorldProps.mat("dark_wood"))
	Outdoor.limb_collider(b, pts[0], pts[4], 0.2 * s)
	b.line = pts
	b.line.insert(0, Vector3(0, -0.2, 0))
	b.thick = [0.30 * s, 0.30 * s, 0.24 * s, 0.20 * s, 0.18 * s, 0.17 * s, 0.14 * s, 0.11 * s, 0.09 * s, 0.05 * s]
	var leaf: Mesh = Foliage.clump(47, Foliage.NEEDLE, 0.36, 200, 0.34, 2.6, 0.5)
	for e: Array in [[4, Vector3(-0.3, 0.2, -0.1), 0.62], [5, Vector3(0.3, 0.32, 0.1), 0.75], [6, Vector3(-0.15, 0.35, 0.2), 0.85], [7, Vector3(0.2, 0.24, 0.45), 0.7], [8, Vector3(0, 0.12, 0.6), 0.5]]:
		var r: float = float(e[2]) * s
		WorldProps.part(crown, leaf, _bush_mats[0] if int(e[0]) % 2 == 0 else _bush_mats[1], pts[e[0]] + (e[1] as Vector3) * s, Vector3(r, r * 0.62, r * 1.25), Vector3(0.1, float(e[0]) * 1.3, 0))


# ---------------------------------------------------------------- coming and going

func spawn_for(prev: String) -> Array:
	if prev == "aerie":
		var p: Vector3 = K.mouth("door")[0]
		return [Vector3(p.x, 0, p.z) + Vector3(0, height_at(p.x, p.z + 6.0) + 0.3, 6.0), 0.0]
	var q: Vector3 = L.bank(L.WEST, 129.0, 0.55)
	return [q + Vector3(0, 0.3, 0), PI + 0.12]


## The feathered door stands open: walking in under it goes on to the dungeon.
func door_open() -> void:
	if _ways.any(func(e: Array) -> bool: return e[2] == "aerie"):
		return
	_ways.append([K.mouth("door")[0] + Vector3(0, 0, -2.4), 2.6, "aerie"])
	goal()


func safe_ground(p: Vector3) -> bool:
	return p.y < 62.0 and p.y > 0.2


func _process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	super._process(delta)
	_river.set_shader_parameter("day", GameState.daylight())
	if ember == null:
		return
	for e: Array in _ways:
		var off: Vector3 = ember.global_position - (e[0] as Vector3)
		if Vector2(off.x, off.z).length() < float(e[1]) and off.y > -2.0 and off.y < 5.0:
			if e[2] == "aerie":              # in under the feathers, which already stand open
				Threshold.enter(self, "aerie", {"at": e[0], "way": Vector3(0, 0, -1), "glow": Color(0.86, 0.95, 1.0), "power": 0.7, "deep": 2.4, "stand": 0.0, "sounds": [[0.0, "swing", -5.0, 0.35], [0.25, "wisp", -9.0, 0.8]]})
			else:
				get_tree().call_group("main", "goto", e[2])
			return
	# past the last cliff there is only sky, and a very long way to walk back
	if not _lifting and ember.global_position.y > 68.0 and height_at(ember.global_position.x, ember.global_position.z) > 66.0 and not ember.frozen:
		_back(ember)


func _back(ember: EmberPlayer) -> void:
	_lifting = true
	ember.frozen = true
	var main: Node = _main()
	await create_tween().tween_property(main.get("hud"), "fade", 1.0, 0.3).finished
	main.call("respawn")
	await get_tree().physics_frame
	ember.frozen = false
	say("Flick: \"We can't get any higher here. There's nothing up there but more rock.\"")
	await create_tween().tween_property(main.get("hud"), "fade", 0.0, 0.4).finished
	_lifting = false


# ---------------------------------------------------------------- trouble, and what lies about

## Trouble keeps off the camp, the mouths, anything that has to be read, and every place she is likely to land.
func _foes() -> void:
	var put := func(n: Node3D, p: Vector3, yaw: float = 0.0) -> void:
		n.position = p + Vector3(0, 0.04, 0)
		n.rotation.y = yaw
		add_child(n)
	put.call(FoeHuffer.new(), L.bench(L.EAST, 1, -72.0, 0.35))
	put.call(FoeHuffer.new(), L.bank(L.WEST, -91.0, 0.35))
	put.call(FoeHuffer.new(), L.bank(L.EAST, 100.0, 0.5))
	FoeTwigling.pack(self, L.bank(L.EAST, 84.0, 0.55) + Vector3(0, 0.1, 0), 3)
	for q: Array in [[L.WEST, 14.0, 0.6], [L.WEST, 9.0, 0.35], [L.EAST, -60.0, 0.62]]:
		put.call(Cinderling.new(), L.bank(q[0], q[1], q[2]))
	put.call(FoeSinker.new(), L.bank(L.WEST, -20.0, 0.5))
	var sk := FoeSkimmer.new()
	sk.position = Vector3(L.centre(-60.0) + L.river_mid(-60.0), 0.0, -60.0)
	add_child(sk)
	for q2: Array in [[L.EAST, 44.0, 0.55], [L.WEST, 28.0, 0.5], [L.WEST, -72.0, 0.6]]:
		put.call(FoeGloam.new(), L.bank(q2[0], q2[1], q2[2]))


func _finds() -> void:
	var n := 0
	for e: Array in [[L.WEST, 112.0, 0.6, 1], [L.EAST, 106.0, 0.7, 1], [L.EAST, 78.0, 0.85, 5], [L.WEST, 78.0, 0.3, 1], [L.WEST, 20.0, 0.8, 1], [L.EAST, 30.0, 0.8, 1], [L.WEST, -8.0, 0.8, 5], [L.EAST, -44.0, 0.7, 1], [L.WEST, -64.0, 0.6, 1], [L.WEST, -100.0, 0.75, 5], [L.EAST, -108.0, 0.6, 5]]:
		n += 1
		VillageBuild.kept_stone(self, "cn_s%d" % n, int(e[3]), L.bank(e[0], e[1], e[2]))
	for e2: Array in [[L.WEST, 0, 84.0, 0.5, 1], [L.WEST, 0, 94.0, 0.5, 1], [L.WEST, 0, -33.0, 0.8, 5], [L.WEST, 1, -43.0, 0.8, 5], [L.EAST, 1, 11.5, 0.85, 1], [L.EAST, 0, 12.0, 0.5, 1], [L.EAST, 1, -86.0, 0.4, 5], [L.HEAD, 0, -21.5, 0.5, 20], [L.HEAD, 1, 8.5, 0.45, 5]]:
		n += 1
		VillageBuild.kept_stone(self, "cn_s%d" % n, int(e2[4]), L.bench(e2[0], e2[1], e2[2], e2[3]))
	# up where only wings get to
	for e3: Array in [[L.WEST, 2, 6.0, 0.5, 5], [L.WEST, 2, -56.0, 0.5, 20], [L.WEST, 2, 78.0, 0.5, 5], [L.EAST, 2, -30.0, 0.5, 20], [L.EAST, 2, 44.0, 0.5, 5], [L.HEAD, 2, 12.0, 0.4, 20]]:
		n += 1
		VillageBuild.kept_stone(self, "cn_s%d" % n, int(e3[4]), L.bench(e3[0], e3[1], e3[2], e3[3]))
