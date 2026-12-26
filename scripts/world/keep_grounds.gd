class_name KeepGrounds
extends Outdoor
## The Burnt Keep's grounds, inside the curtain wall. A hundred and more years ago the place burned in one night,
## from the inside, with the gates shut, and the evening has never quite finished: the people it caught still stand
## about in ash, half-way through what they were saying.
##   keep_land.gd   the shape of the ground         keep_kit.gd    how the walls are drawn
##   keep_wards.gd  walls, gates, towers, the hall  keep_yards.gd  everything round them
##   keep_watch.gd  the watch that has to be relieved before the great door opens (keep_echo.gd: who stands it)
##   keep_drain.gd  the way in from Sunreach Field
##
## Kept in GameState.flags, all "kg_...": postern, inner, garden_door, wash (doors) - boot, brazier, watch, door (the
## main thread) - jem - portcullis is "gate", stone, slab (rekindled things) - and the usual cache_ and freed_ ones.
## "keep_done" (the dungeon's) puts the place at peace.

const L := preload("res://scripts/world/keep_land.gd")

var haze := 1.7                          # main thickens the air by this much
var spots: Dictionary = {}               # name -> [place, facing]
var stairs: Array = []                   # each flight's line, foot first
var wards: KeepWards
var yards: KeepYards
var watch: KeepWatch
var turf: ShaderMaterial
var nest := Vector3.ZERO
var west := Vector3.ZERO
var bell := Vector3.ZERO
var graves := 0
var peace := false
var _ground_mat: ShaderMaterial
var _gate_at := Vector3.INF
var _ways: Array = []                    # [where, how near, area]
var _opening := false
var _lifting := false
var _whistle := 0.0
var _lap_at := 0
## Where something is built: nothing is scattered here. [middle, radius]
var _works: Array = [[Vector2(0, 98), 9.0], [L.BARRACKS, 13.0], [Vector2(48, 53), 7.0], [L.STABLES, 15.0], [Vector2(-80, 33), 6.0], [L.GARDEN, 9.0], [Vector2(-60, -74), 11.0], [Vector2(-44, -67), 6.0],
	[Vector2(-39, -84), 10.0], [L.CHAPEL, 11.5], [Vector2(84, -42), 5.0], [Vector2(74, -57.5), 5.0], [Vector2(88, -28), 5.0], [Vector2(55, -26), 9.5], [Vector2(-15, 66), 3.0], [Vector2(-12.5, 23), 4.5],
	[L.LYCH, 7.5], [Vector2(66.5, -40.5), 3.2], [L.COLD, 6.0], [Vector2(18, 73), 5.0], [Vector2(7.4, 88), 4.0], [Vector2(97, 14), 11.0], [Vector2(0, 18), 11.0], [Vector2(-88.5, -21), 3.0]]


func _init() -> void:
	_lap_at = Time.get_ticks_msec()
	L.ensure()
	size = L.SIZE
	res = L.RES
	peace = GameState.flag("keep_done")
	if peace:
		haze = 0.9
	setup(5118)
	set_meta("music", "shrine")
	add_to_group("swim_area")
	turf = Mats.toon(Color(0.24, 0.29, 0.21) if not peace else Color(0.28, 0.42, 0.20), {"color2": Color(0.36, 0.41, 0.29) if not peace else Color(0.42, 0.58, 0.26), "gradient": 1.0, "outline": 0.0, "grain": 0.35, "grain_scale": 3.0, "shade_soft": 0.3})
	KeepKit.mat("wall")
	lap("land")
	build_terrain()
	_growth()
	lap("ground")
	wards = KeepWards.new(self)
	yards = KeepYards.new(self)
	yards.plant_blooms()
	watch = KeepWatch.new(self)
	add_child(watch)
	watch.prints = spots["Gate"][0]
	watch.people()
	lap("people")
	_hills()
	_foes()
	_finds()
	KeepKit.set_embers(0.0 if peace else 1.0)
	WorldProps.cull_small_things(self)
	WorldProps.merge_static(self, [], 0, -1, 48.0)
	lap("merging")
	places = [[L.INNER, 30.0, "keep_inner"], [L.GARDEN, 18.0, "keep_garden"], [Vector2(70, -42), 22.0, "keep_graves"]]
	life = WorldLife.new(self, {"butterflies": 14 if peace else 0, "fireflies": 26, "clouds": 5 if peace else 0,
		"flocks": [Vector2(-3, 62), Vector2(60, -34), Vector2(2, -46)] if peace else [Vector2(57, -33)],
		"night_foes": [] if peace else [[Vector2(86, -48), "wisp"], [Vector2(-90, -34), "wisp"], [Vector2(30, 84), "moth"], [Vector2(-28, -92), "wisp"]]})
	if not peace:
		life.cfg["ash"] = [Vector2.ZERO, 0.0, 400.0]
	add_child(life)
	# flakes, not squares
	var flake := QuadMesh.new()
	flake.size = Vector2(0.13, 0.13)
	flake.material = FoeKit._soft_dot()
	life._ash.mesh = flake
	life._ash.amount = 340
	lap("life")


func lap(what: String) -> void:
	if OS.get_cmdline_user_args().has("laps"):
		print("       %-16s %d ms" % [what, Time.get_ticks_msec() - _lap_at])
		_lap_at = Time.get_ticks_msec()


func _ready() -> void:
	if peace:
		if not GameState.flag("kg_after"):
			GameState.flags["kg_after"] = true
			say("It takes you a moment to work out what is wrong with the air. There is nothing in it.\n---\nNo ash is falling. The grey people have gone in. Over the hall there is a piece of sky, quite an ordinary one, and somewhere below you a jackdaw is telling the others.\n---\nFlick: \"It's finished. The evening. It's finally the next DAY.\"")
		return
	if not GameState.flag("kg_postern"):
		GameState.flags["kg_postern"] = true
		GameState.toast("The little door by the drain is unbarred")
	if not GameState.flag("kg_arrived"):
		GameState.flags["kg_arrived"] = true
		say("Ash, coming down like snow, and no wind. It has been coming down for a hundred years, and it has never got any deeper.\n---\nFlick: \"It's quiet. It isn't EMPTY-quiet, though. It's the sort of quiet where everybody's just stopped talking because you walked in.\"")
		goal()


## The errand of the moment, in words that point at the next clue.
func goal() -> void:
	if GameState.has_item("rekindle") or peace:
		return
	var t := ""
	var s: int = KeepWatch.step()
	if GameState.flag("kg_door"):
		t = "Go in by the great door of the Burnt Keep"
	elif s >= KeepWatch.LAST:
		t = "The watch is off: go up to the great door of the hall"
	elif watch != null and watch.follower != null:
		t = {"Tam": "Take Tam Cobb to the guard he relieves: the one who whistles", "Perrin": "Take Perrin to the one with the birds", "Bess": "Take Bess Hollis to the one who is always cold", "Dunstan": "Take Dunstan to the new girl, on the great gate"}[watch.follower.who]
	elif s > 0:
		t = "Fetch %s, who has been relieved, and take them to the next post" % ["", "Perrin", "Bess Hollis", "Dunstan"][s]
	elif GameState.flag("kg_boot"):
		t = "Take the boot to the man in the barracks"
	elif GameState.flag("kg_tam"):
		t = "Find Tam Cobb's other boot"
	elif GameState.flag("kg_met"):
		t = "Read the watch board outside the barracks"
	else:
		t = "Find a way to open the great door of the Burnt Keep"
	GameState.set_objective(t)


func say(t: String) -> void:
	for chunk: String in t.split("\n---\n"):
		if chunk.strip_edges() != "":
			GameState.show_message(chunk)


# ---------------------------------------------------------------- the ground

func height_at(x: float, z: float) -> float:
	return L.height(x, z)


func path_at(x: float, z: float) -> float:
	return L.path(x, z)


func free_of_works(p: Vector2, margin: float) -> bool:
	for w: Array in _works:
		if p.distance_to(w[0]) < float(w[1]) + margin:
			return false
	return true


func growable(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	if L.outside(x, z) > -3.0 or absf(L.beyond_inner(x, z)) < 2.6 or not free_of_works(p, -1.5):
		return false
	if peace:
		return true
	# what is left of the grass: thin on the burnt ground, a little better where the dead are, and in the garden
	var lush: float = 0.5 * (1.0 - smoothstep(22.0, 36.0, p.distance_to(L.GRAVES))) + 0.22 * (1.0 - smoothstep(16.0, 26.0, p.distance_to(L.GARDEN)))
	return noise.get_noise_2d(x * 3.0 + 70.0, z * 3.0) * 0.9 + lush > 0.26


func grass_tones() -> Array[Color]:
	return [Color(0.30, 0.27, 0.26), Color(0.21, 0.19, 0.20)]


func _colour(x: float, z: float, h: float) -> Color:
	var patch: float = noise.get_noise_2d(x * 2.5 + 200.0, z * 2.5) * 0.5 + 0.5
	var c: Color = Color(0.32, 0.285, 0.27).lerp(Color(0.20, 0.185, 0.195), patch)
	var p := Vector2(x, z)
	c = c.lerp(Color(0.27, 0.31, 0.24).lerp(Color(0.34, 0.35, 0.29), patch), 0.85 * (1.0 - smoothstep(24.0, 40.0, p.distance_to(L.GRAVES))))
	c = c.lerp(Color(0.36, 0.27, 0.21), 0.6 * (1.0 - smoothstep(16.0, 26.0, p.distance_to(L.GARDEN))))
	if peace:
		c = c.lerp(Color(0.28, 0.40, 0.18).lerp(Color(0.40, 0.48, 0.22), patch), 0.7 * smoothstep(0.25, 0.6, noise.get_noise_2d(x * 1.7, z * 1.7 + 90.0) * 0.5 + 0.62))
	c = c.lerp(Color(0.40, 0.37, 0.36), smoothstep(0.8, 1.4, slope_at(x, z)))
	c = c.lerp(Color(0.38, 0.31, 0.34).lerp(Color(0.36, 0.38, 0.27), patch), smoothstep(2.0, 6.0, L.outside(x, z)) * clampf(1.0 - h * 0.02, 0.0, 1.0))
	return c


func build_terrain() -> void:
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
			c.a = path_at(x, z)
			cols.append(c)
	for j2 in res:
		for i2 in res:
			var a: int = j2 * n + i2
			idx.append_array(PackedInt32Array([a, a + 1, a + n, a + 1, a + n + 1, a + n]))
	var mesh := MeshKit.build(verts, uvs, idx, cols)
	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = load("res://shaders/keep_ground.gdshader")
	_ground_mat.set_shader_parameter("ash_amount", 0.10 if peace else 0.62)
	_ground_mat.set_shader_parameter("ember", 0.0 if peace else 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _ground_mat
	mi.set_meta("nobake", true)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	body.add_child(mi)
	body.set_meta("nobake", true)
	add_child(body)


func _growth() -> void:
	build_grass(104.0, 2.2 if not peace else 3.4)
	if not peace:
		_grass_mat.set_shader_parameter("ground_color", Color(0.33, 0.33, 0.25))
		_grass_mat.set_shader_parameter("root_color", Color(0.15, 0.14, 0.12))
		_grass_mat.set_shader_parameter("tip_color", Color(0.56, 0.54, 0.42))
		_grass_mat.set_shader_parameter("dry_color", Color(0.62, 0.55, 0.42))
		_grass_mat.set_shader_parameter("dry_amount", 0.8)
	else:
		_grass_mat.set_shader_parameter("dry_amount", 0.15)
		flowers(92.0, 420)


## Many of one thing, drawn at once.
func batch(mesh: Mesh, mat: Material, xf: Array, reach: float = 0.0) -> void:
	var cells: Dictionary = {}
	for t: Transform3D in xf:
		var key := Vector2i(int(floor(t.origin.x / 45.0)), int(floor(t.origin.z / 45.0)))
		if not cells.has(key):
			cells[key] = []
		(cells[key] as Array).append(t)
	for key2: Vector2i in cells:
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
		if reach > 0.0:
			mmi.visibility_range_end = reach
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


## What can be seen over the wall: Keepmoor falling away south and east, the mountains close behind.
func _hills() -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var around := 72
	var rings: Array[float] = [124.0, 150.0, 190.0, 240.0, 300.0, 380.0, 470.0]
	for r in rings.size():
		for k in around + 1:
			var a: float = TAU * (k % around) / around
			var d := Vector2(sin(a), cos(a))
			var p: Vector2 = d * rings[r]
			var north: float = clampf(0.5 - d.y * 0.75 - d.x * 0.35, 0.0, 1.0)
			var far: float = float(r) / (rings.size() - 1)
			var h: float = -5.0 + noise.get_noise_2d(p.x * 0.5, p.y * 0.5) * (6.0 + 90.0 * far * north) + far * (10.0 + 105.0 * north) - 6.0 * sin(far * PI) * (1.0 - north)
			if r == 0:
				h = -7.0
			verts.append(Vector3(p.x, h, p.y))
			uvs.append(Vector2(k, r))
			var c: Color = Color(0.36, 0.37, 0.24).lerp(Color(0.40, 0.31, 0.36), noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5).lerp(Color(0.40, 0.36, 0.36), clampf(h / 60.0, 0.0, 1.0))
			c.a = 0.0
			cols.append(c.srgb_to_linear())
	var n: int = around + 1
	for r2 in rings.size() - 1:
		for k2 in around:
			var i: int = r2 * n + k2
			idx.append_array(PackedInt32Array([i, i + 1, i + n, i + 1, i + n + 1, i + n]))
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.build(verts, uvs, idx, cols)
	mi.material_override = Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 0.0, "shade_soft": 0.35, "grain": 0.25, "grain_scale": 0.12, "double_sided": true})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ---------------------------------------------------------------- coming and going

func spawn_for(prev: String) -> Array:
	if prev == "keep" or prev == "burntkeep":
		return [ground(0.0, -54.0) + Vector3(0, 0.3, 0), 0.0]
	if prev == "field" and KeepDrain.by_gate and GameState.flag("kg_gate"):
		KeepDrain.by_gate = false
		return [ground(96.0, 11.4) + Vector3(0, 0.3, 0), -PI * 0.5]
	return [ground(0.0, 99.0) + Vector3(0, 0.3, 0), PI]


func safe_ground(p: Vector3) -> bool:
	return L.outside(p.x, p.z) < 0.0


## The great gate, once it is un-burnt, is a second way out to the moor.
func gate_exit(p: Vector3, radius: float) -> void:
	_gate_at = p
	way_to("field", p, radius)


## A way out that knows how high it is: the wall-walks run over the top of every gate here. (Outdoor.exit_to does not.)
func way_to(target: String, at: Vector3, radius: float) -> void:
	_ways.append([at, radius, target])


## The great door stands open: walking in under it goes on to the dungeon.
func hall_open() -> void:
	way_to("keep", Vector3(0, L.TERRACE, L.DOOR.y - 0.4), 1.3)


## The last of the watch has gone in.
func watch_is_off() -> void:
	goal()


func _process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	super._process(delta)
	if ember != null:
		for e: Array in _ways:
			var off: Vector3 = ember.global_position - (e[0] as Vector3)
			if Vector2(off.x, off.z).length() < float(e[1]) and off.y > -2.0 and off.y < 3.0:
				KeepDrain.by_gate = e[0] == _gate_at
				if e[2] == "keep":           # in under the great door, which already stands open
					Threshold.enter(self, "keep", {"at": e[0], "way": Vector3(0, 0, -1), "glow": Color(1.0, 0.62, 0.34), "power": 0.7, "deep": 2.2, "stand": 0.0, "sounds": [[0.0, "stone", -9.0, 0.5], [0.3, "wisp", -12.0, 0.5]]})
				else:
					get_tree().call_group("main", "goto", e[2])
				return
	var day: float = GameState.daylight()
	if yards.moon_mat != null:
		yards.moon_mat.set_shader_parameter("emission", Color(0.06, 0.08, 0.10).lerp(Color(0.75, 0.95, 1.5), 1.0 - day))
	if ember == null:
		return
	# the sky over the keep has been overcast with it for a hundred years
	var main: Node = _main()
	if main != null and not peace:
		_air(main, day)
	var p: Vector3 = ember.global_position
	wards.tick(delta, p)
	_fourth_note(delta, p)
	if KeepWatch.step() >= KeepWatch.LAST and not GameState.flag("kg_door") and not _opening and GameState.message_text == "" and not ember.is_mounted() and ember.is_on_floor() \
			and p.y < 7.0 and Vector2(p.x, p.z).distance_to(L.DOOR) < 17.0:
		_opening = true
		wards.open_doors()
	if not _lifting and L.outside(p.x, p.z) > KeepWards.edge_r(atan2(p.x, p.z)) - L.curtain_r(atan2(p.x, p.z)) + 0.8 and absf(p.x) > 3.0 and not ember.frozen:
		_back_in(ember)


func _main() -> Node:
	for n in get_tree().get_nodes_in_group("main"):
		if "weather_dim" in n:
			return n
	return null


## Grey light under a lid of ash: colder than main's own rain, with a low red edge to the sky as if something past
## the wall were still going. (This runs after main has lit the hour, so it has the last word.)
func _air(main: Node, day: float) -> void:
	main.set("weather_dim", maxf(float(main.get("weather_dim")), 0.45))
	var env: Environment = main.get("_env")
	var sky: ProceduralSkyMaterial = main.get("_sky_mat")
	if env == null or sky == null:
		return
	env.fog_light_color = Color(0.105, 0.115, 0.19).lerp(Color(0.60, 0.575, 0.60), day)
	env.ambient_light_color = Color(0.42, 0.50, 0.92).lerp(Color(0.70, 0.68, 0.80), day)
	var low: Color = Color(0.20, 0.13, 0.20).lerp(Color(0.80, 0.62, 0.55), day)
	if not sky.sky_horizon_color.is_equal_approx(low):
		sky.sky_top_color = Color(0.035, 0.045, 0.10).lerp(Color(0.40, 0.41, 0.49), day)
		sky.sky_horizon_color = low
		sky.ground_horizon_color = low


## As ash she can blow over the wall. It is a long walk round, so she is spared it.
func _back_in(ember: EmberPlayer) -> void:
	_lifting = true
	ember.frozen = true
	var main: Node = _main()
	await create_tween().tween_property(main.get("hud"), "fade", 1.0, 0.3).finished
	main.call("respawn")
	await get_tree().physics_frame
	ember.frozen = false
	say("Flick: \"Over the wall, down the bank, all the way round the outside, back in by the drain. I'm telling you that's what we did, because I closed my eyes.\"")
	await create_tween().tween_property(main.get("hud"), "fade", 0.0, 0.4).finished
	_lifting = false


## Perrin's tune can be heard from half the outer ward, until somebody relieves him.
func _fourth_note(delta: float, p: Vector3) -> void:
	if KeepWatch.step() > 0 or peace:
		return
	_whistle -= delta
	if _whistle > 0.0:
		return
	_whistle = 7.0
	var d: float = p.distance_to(west)
	if d > 85.0 or GameState.message_text != "":
		return
	var db: float = lerpf(-13.0, -34.0, d / 85.0)
	for k in 4:
		var pitch: float = [1.26, 1.50, 1.68, 1.50][k]
		get_tree().create_timer(0.42 * k + 0.01).timeout.connect(func() -> void: Sfx.play("ring", db, pitch))


# ---------------------------------------------------------------- what lives here now, and what lies about

## Trouble keeps away from the way in, the board, Tam's bed, the plate, the posts, the gate and Agnes.
func _foes() -> void:
	if peace:
		return
	var put := func(n: Node3D, x: float, z: float, yaw: float = 0.0) -> void:
		n.position = ground(x, z) + Vector3(0, 0.1, 0)
		n.rotation.y = yaw
		add_child(n)
	for e: Array in [[30.0, 33.0, 0.6], [-31.0, 35.0, -0.5], [27.0, -44.0, -1.5], [40.0, -90.0, 2.0]]:
		put.call(FoeDoorman.new(), e[0], e[1], e[2])
	for s: Vector2 in [Vector2(36, 82), Vector2(-34, 80), Vector2(-90, 2)]:
		put.call(FoeSinker.new(), s.x, s.y)
	for c: Vector2 in [Vector2(88, 50), Vector2(84, 64), Vector2(-18, -52), Vector2(84, -8)]:
		put.call(Cinderling.new(), c.x, c.y)
	for gl: Vector2 in [Vector2(80, -48), Vector2(90, -36), Vector2(-86, -28), Vector2(22, 60)]:
		put.call(FoeGloam.new(), gl.x, gl.y)
	FoeTwigling.pack(self, ground(-37, -43) + Vector3(0, 0.1, 0), 3)
	put.call(FoeHark.new(), -20.0, -95.0)


func _finds() -> void:
	# what lies on the ground; then what lies up on the walls, where she has to have climbed
	for e: Array in [[12.0, 84.0, 1], [-34.0, 66.0, 1], [40.0, 72.0, 5], [68.0, 30.0, 1], [-52.0, 32.0, 1], [-82.0, -10.0, 5], [-58.0, -26.0, 1], [-70.0, -56.0, 1], [-14.0, -94.0, 1], [48.0, -86.0, 5], [94.0, -20.0, 5], [30.0, -26.0, 1], [-28.0, -58.0, 5], [16.0, -14.0, 1]]:
		VillageBuild.kept_stone(self, "kg_s%d" % int(float(e[0]) * 7.0 + float(e[1])), int(e[2]), ground(e[0], e[1]))
	for h: Array in [[1.12, 5], [0.25, 20], [1.95, 5], [5.42, 5], [5.9, 20]]:
		var p: Vector2 = L.on_curtain(h[0], 0.3)
		var at: Array = (wards._curtain_at(KeepWards.WALK) as Callable).call(float(h[0]))
		VillageBuild.kept_stone(self, "kg_w%d" % int(float(h[0]) * 100.0), int(h[1]), Vector3(p.x, (at[0] as Vector3).y + float(at[2]) + 0.05, p.y))
	var q: Vector2 = L.on_inner(TAU + KeepWards.POSTERN_A + 0.02, 0.2)
	var top: Array = wards._inner_at(TAU + KeepWards.POSTERN_A + 0.02)
	var c := WorldCache.new("kg_walk", false, 40, "Over the garden door, where the wall-walk widens: a guard's bad-weather coat with a purse sewn into the hem.")
	c.position = Vector3(q.x, (top[0] as Vector3).y + float(top[2]) + 0.05, q.y)
	c.rotation.y = TAU + KeepWards.POSTERN_A + PI
	add_child(c)
	VillageBuild.kept_stone(self, "kg_nest", 20, nest + Vector3(-1.6, 0.05, 1.4))
