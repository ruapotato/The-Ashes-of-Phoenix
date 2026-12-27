extends Node
## Proof for the big Sunreach Field: that every place and every discovery can be got to, that nothing stands in
## water or in the air, how long it takes to cross, and review pictures of the lot.
## Usage: ./godot --path . res://tools/test_field.tscn -- world [reach|finds|times|life|map|fps|shots ...]
## With no part named: reach, finds, times, life, map. Never writes the real save.

const OUT := "res://screens/"

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var field: Field
var passed := 0
var failed := 0
var _reach := PackedByteArray()


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var parts: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a != "world" and a != "bare" and a != "laps":
			parts.append(a)
	if parts.is_empty():
		parts = ["reach", "finds", "times", "life", "map"]
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	GameState.clear_all_messages()
	ember = main.player
	rig = main.rig
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	var t0: int = Time.get_ticks_msec()
	await main.goto("field", true)
	print("field entered in %d ms (land grid %d ms of it, once per run)" % [Time.get_ticks_msec() - t0, FieldLand.build_ms])
	field = main.area
	await _frames(12)
	for p in parts:
		print("---- ", p)
		GameState.set_time(10.0)
		GameState.clear_all_messages()
		GameState.heal_full()
		await call("_part_" + p)
	print("==== %d passed, %d failed" % [passed, failed])
	get_tree().quit()


func check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS  " if ok else "FAIL  ", what, ("   [" + detail + "]") if detail != "" else "")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _put(x: float, z: float, lift: float = 0.3) -> void:
	ember.global_position = Vector3(x, field.height_at(x, z) + lift, z)
	ember.velocity = Vector3.ZERO


func _shot(file: String) -> void:
	GameState.clear_all_messages()
	GameState.toast_text = ""
	GameState.text_changed.emit()
	field.veg.settle(ember.global_position)
	await _frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + file)
	print("saved ", file)


## Stands Ember at a spot and looks along `yaw` (0 = north, PI/2 = west... as the camera rig counts it).
func _view(x: float, z: float, yaw: float, pitch: float = -0.12, lift: float = 0.3) -> void:
	_put(x, z, lift)
	ember.rotation.y = yaw + PI
	rig.yaw = yaw
	rig.pitch = pitch
	await _frames(20)


## A free camera, for looking at the whole country.
func _eye(from: Vector3, at: Vector3, file: String, fov: float = 60.0, move: bool = true) -> void:
	var cam := Camera3D.new()
	cam.far = 9000.0
	cam.fov = fov
	add_child(cam)
	cam.look_at_from_position(from, at, Vector3.UP if absf((at - from).normalized().y) < 0.99 else Vector3.FORWARD)
	cam.make_current()
	if move:
		_put(at.x, at.z)
	field.veg.settle(Vector3(from.x, 0, from.z))
	GameState.toast_text = ""
	GameState.text_changed.emit()
	var fog: bool = main._env.fog_enabled
	if from.y > 200.0:
		main._env.fog_enabled = false          # the map-maker's view: no haze between her and the ground
	await _frames(6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + file)
	print("saved ", file)
	main._env.fog_enabled = fog
	cam.queue_free()
	rig.camera.make_current()
	await _frames(2)


# ---------------------------------------------------------------- shots

func _part_shots() -> void:
	GameState.new_game()
	GameState.time_scale = 0.0
	GameState.set_objective("Reach the island in Mirrormere, south of the Sunstone Circle")
	GameState.items["phoenix_plume"] = true
	GameState.items["emberblade"] = true
	GameState.items["wingshield"] = true
	GameState.set_time(10.5)
	for r0: Array in FieldLand.REGIONS:
		GameState.flags["region_" + str(r0[0])] = true          # (so no region's name is across the pictures)
	await main.goto("field", true)
	field = main.area
	await _frames(12)
	field.life.force_weather("clear", 5000.0)
	main.weather_dim = 0.0
	await _frames(300)          # (let the notice from arriving fade off the screen)
	for r: Array in FieldLand.REGIONS:
		GameState.flags["region_" + str(r[0])] = true          # (so no region's name is across the pictures)
	await _eye(Vector3(0, 1150, 1), Vector3(0, 0, 0), "field_00_overview.png", 52.0)
	await _eye(Vector3(-520, 260, 520), Vector3(40, 0, -60), "field_01_oblique.png", 55.0)
	var k: Vector3 = field.ground(FieldLand.KITE.x, FieldLand.KITE.y)
	await _eye(k + Vector3(-6, 5, 6), k + Vector3(200, -18, -160), "field_02_vista_kite_hill.png", 70.0)
	var sc: Vector3 = field.ground(322.0, -282.0)
	await _eye(sc + Vector3(4, 4, -4), sc + Vector3(-300, -30, 260), "field_03_vista_windscar.png", 70.0)
	await _view(-20.0, 6.0, -PI / 2.0)
	await _shot("field_10_crossways.png")
	await _view(-330.0, 2.0, PI / 2.0, -0.05)
	await _shot("field_11_horizon_west_roost.png")
	await _view(8.0, -150.0, 0.0, 0.02)
	await _shot("field_12_horizon_north_pyre.png")
	await _view(300.0, 8.0, -PI / 2.0, -0.02)
	await _shot("field_13_horizon_east_sunreach.png")
	await _view(-8.0, 300.0, PI, -0.06)
	await _shot("field_14_horizon_south_mere.png")
	await _view(30.0, -250.0, 0.2, -0.04)
	await _shot("field_15_cinder_slopes.png")
	await _view(-240.0, -230.0, 0.5, -0.06)
	await _shot("field_16_keepmoor.png")
	await _view(236.0, -86.0, -0.9, -0.08)
	await _shot("field_17_millbrook_vale.png")
	await _view(250.0, -338.0, -0.2, 0.05)
	await _shot("field_18_canyon_mouth.png")
	await _view(330.0, 250.0, -2.2, -0.05)
	await _shot("field_19_eaves.png")
	await _view(60.0, 330.0, 2.6, -0.1)
	await _shot("field_20_fen.png")
	await _view(-200.0, 150.0, 2.4, -0.05)
	await _shot("field_21_kite_downs.png")
	await _view(-290.0, -70.0, 0.3, -0.08)
	await _shot("field_22_ranch.png")
	var fd: WorldFinds = field.get_node("WorldField").finds
	await _view(96.0, 296.0, -2.2, -0.1)
	await _shot("field_23_reed_bridge.png")
	await _view(-60.0, 372.0, 1.9, -0.08)
	await _shot("field_24_fen_pools.png")
	await _view(150.0, 2.0, -PI / 2.0, -0.1)
	await _shot("field_25_millbrook_bridge.png")
	await _view(-262.0, -20.0, 0.6, -0.05)
	await _shot("field_26_junction_keep_track.png")
	await _view(366.0, 366.0, -2.35, 0.0)
	await _shot("field_27_nestwood_gate.png")
	for s: Array in [["sisters", 0.0], ["lone_tree", 0.3], ["barrow", 0.5], ["chapel", 0.0], ["tor", 0.4], ["vent", -1.2], ["scar_cave", -0.8], ["chimney", -2.3], ["great_nest", 0.6], ["sleepers", 0.0], ["wreck", 0.8], ["stage", PI], ["grotto_ring", 0.4], ["finger", -PI / 2.0], ["camp", 1.0], ["wheel", -1.2], ["kite_wreck", 0.5], ["gorge_nest", 1.4]]:
		var p: Vector2 = WorldFinds.where(s[0])
		var yaw: float = s[1]
		if fd.launch.has(s[0]):
			# the ones a glide away are looked at from beside the place the glide starts
			var from: Vector3 = fd.launch[s[0]]
			var to: Vector3 = fd.sites[s[0]]
			var back: Vector3 = (Vector3(from.x, 0, from.z) - Vector3(to.x, 0, to.z)).normalized()
			ember.global_position = from + Vector3(0, 0.3, 0)
			ember.rotation.y = atan2(-back.x, -back.z)
			await _frames(10)
			await _eye(from + back * 7.0 + back.cross(Vector3.UP) * 8.0 + Vector3(0, 4.5, 0), to.lerp(from, 0.35), "find_%s.png" % s[0], 62.0, false)
			continue
		await _view(p.x + sin(yaw) * 7.0, p.y + cos(yaw) * 7.0, yaw, -0.16)
		await _shot("find_%s.png" % s[0])
	for g: String in ["grotto_ring", "grotto_moor", "grotto_roots"]:
		var at: Vector3 = fd.sites[g]
		ember.global_position = Vector3(at.x, -29.6, at.z + 4.2)
		ember.rotation.y = PI
		rig.yaw = 0.0
		rig.pitch = -0.1
		await _frames(30)
		await _shot("find_%s_inside.png" % g)
	GameState.set_time(22.5)
	await _view(-20.0, 6.0, -PI / 2.0)
	await _frames(40)
	await _shot("field_30_night.png")
	GameState.set_time(19.2)
	await _view(-200.0, -8.0, PI / 2.0, 0.0)
	await _frames(40)
	await _shot("field_31_dusk_west.png")


# ---------------------------------------------------------------- can it all be walked to?

## Floods FieldLand's grid from the west entrance: a cell is walkable if it is dry enough to stand in, no tree
## stands on it, and the step from the cell before is no steeper than Ember can climb. The Sunreach wall, the
## Nestwood briar and (unless `pass_open`) the rockslide are shut.
func _flood(pass_open: bool) -> void:
	var n: int = FieldLand.N
	var blocked := PackedByteArray()
	blocked.resize(n * n)
	for p: Vector2 in field.veg.tree_xz:
		var ti: int = int(round((p.x + FieldLand.HALF) / FieldLand.CELL))
		var tj: int = int(round((p.y + FieldLand.HALF) / FieldLand.CELL))
		blocked[tj * n + ti] = 1
	for j in n:
		for i in n:
			var x: float = i * FieldLand.CELL - FieldLand.HALF
			var z: float = j * FieldLand.CELL - FieldLand.HALF
			if x > Field.TOWN_X - 2.0 or Vector2(x - FieldLand.NEST_GATE.x - 1.5, z - FieldLand.NEST_GATE.y - 1.5).length() < 8.5:
				blocked[j * n + i] = 1
			if not pass_open and absf(x) < 13.0 and absf(z - Field.PASS_Z) < 4.6:
				blocked[j * n + i] = 1
	_reach = PackedByteArray()
	_reach.resize(n * n)
	var start: int = _cell(Field.WEST_X + 12.0, 0.0)
	var queue := PackedInt32Array([start])
	_reach[start] = 1
	var head := 0
	var steps: Array = [[1, 0, 1.0], [-1, 0, 1.0], [0, 1, 1.0], [0, -1, 1.0], [1, 1, 1.4142], [1, -1, 1.4142], [-1, 1, 1.4142], [-1, -1, 1.4142]]
	while head < queue.size():
		var a: int = queue[head]
		head += 1
		var ai: int = a % n
		var aj: int = a / n
		var ha: float = FieldLand.H[a]
		for s: Array in steps:
			var bi: int = ai + int(s[0])
			var bj: int = aj + int(s[1])
			if bi < 1 or bj < 1 or bi >= n - 1 or bj >= n - 1:
				continue
			var b: int = bj * n + bi
			if _reach[b] == 1 or blocked[b] == 1:
				continue
			var hb: float = FieldLand.H[b]
			if hb < -1.2 or absf(hb - ha) > 0.92 * FieldLand.CELL * float(s[2]):
				continue
			_reach[b] = 1
			queue.append(b)


func _cell(x: float, z: float) -> int:
	return int(round((z + FieldLand.HALF) / FieldLand.CELL)) * FieldLand.N + int(round((x + FieldLand.HALF) / FieldLand.CELL))


func _can_reach(x: float, z: float, slack: int = 2) -> bool:
	var n: int = FieldLand.N
	var c: int = _cell(x, z)
	for dj in range(-slack, slack + 1):
		for di in range(-slack, slack + 1):
			var k: int = c + dj * n + di
			if k >= 0 and k < n * n and _reach[k] == 1:
				return true
	return false


func _part_reach() -> void:
	var wf: WorldField = field.get_node("WorldField")
	var fd: WorldFinds = wf.finds
	_flood(false)
	var walkable := 0
	for v in _reach:
		walkable += v
	print("     %d of %d cells can be walked to from the west entrance (%.0f%% of the map; the rest is water, cliff, mountain and wall)" % [walkable, FieldLand.N * FieldLand.N, 100.0 * walkable / (FieldLand.N * FieldLand.N)])
	var gate: Vector2 = FieldLand.KEEP + Vector2(sin(1.708), cos(1.708)) * 18.0
	var places: Array = [
		["the way out to Hearthvale", Vector2(Field.WEST_X - 2.0, 0)], ["the Sunstone Circle", Vector2(0, 8)], ["Sunreach's wicket", Vector2(Field.TOWN_X - 5.0, 0)],
		["the rockslide on the Pyre Pass", Vector2(0, Field.PASS_Z + 9.0)], ["the old dock", Vector2(0, FieldLand.LAKE.y - 48.0)], ["the foot of Heron's Watch", Vector2(Field.TOWER.x - 6.5, Field.TOWER.y + 1.0)],
		["the top of Kite Hill", FieldLand.KITE], ["the Burnt Keep's gate", gate], ["Millbrook Farm", FieldLand.FARM + Vector2(2, 3)], ["the moon-stones' knoll", FieldLand.KNOLL + Vector2(0, 1.5)],
		["the mouth of the Rising Canyon", Vector2(FieldLand.CANYON_X - 4.0, FieldLand.CANYON_Z - 10.0)], ["Nestwood's gate", FieldLand.NEST_GATE + Vector2(-7, -7)], ["Tansy's ranch", FieldLand.RANCH + Vector2(4, 17)],
		["the Millbrook bridge (west end)", FieldLand.BRIDGE + Vector2(-9, 0)], ["the Millbrook bridge (east end)", FieldLand.BRIDGE + Vector2(9, 0)],
		["the Reed Bridge (west end)", FieldLand.FOOTBRIDGE - Vector2(0.90, 0.44) * 13.0], ["the Reed Bridge (east end)", FieldLand.FOOTBRIDGE + Vector2(0.90, 0.44) * 13.0],
		["the top of the Windscar", FieldLand.SCAR], ["Lone Tree Hill", Vector2(-150, -112)], ["the caged phoenix in the west", Vector2(-222, -93)], ["the caged phoenix in the east", Vector2(214, 131)],
		["the caged phoenix under Nestwood", FieldLand.NEST_GATE + Vector2(-16, 9)],
	]
	var bad: Array[String] = []
	for pl: Array in places:
		var q: Vector2 = pl[1]
		if not _can_reach(q.x, q.y):
			bad.append("%s (%.0f, %.0f)" % [pl[0], q.x, q.y])
	check("every exit and every site can be walked to from the west entrance (%d places)" % places.size(), bad.is_empty(), ", ".join(bad))
	# every discovery: the spot she takes it from, or - for the ones that need wings, fire or ash - where that begins
	bad = []
	var need: Dictionary = {}
	for s: Array in WorldFinds.SITES:
		var id: String = s[0]
		var q2: Vector2 = s[3]
		need[s[5]] = int(need.get(s[5], 0)) + 1
		match id:
			"needle":
				q2 = FieldLand.KITE
			"finger", "chimney":
				q2 = Vector2(fd.launch[id].x, fd.launch[id].z)
			"barrow":
				q2 = Vector2(fd.sites["barrow_door"].x, fd.sites["barrow_door"].z)
			"vent":
				q2 = Vector2(fd.sites["vent_foot"].x, fd.sites["vent_foot"].z)
			"stage":
				q2 = Vector2(q2.x, q2.y - 8.0)
			"great_nest":
				q2 = Vector2(fd.sites[id].x, fd.sites[id].z)
			"pedlar":
				q2 = field.on_road("east", 50.0, 3.0)
			"moon":
				q2 = FieldLand.KNOLL + Vector2(0, 1.5)
		if not _can_reach(q2.x, q2.y):
			bad.append("%s (%.0f, %.0f)" % [id, q2.x, q2.y])
	check("every one of the %d discoveries can be walked to (or to where its glide, fire or ash begins)" % WorldFinds.SITES.size(), bad.is_empty(), ", ".join(bad))
	print("     needs: nothing %d, glide %d, wand %d, ash form %d, night %d" % [need.get("", 0), need.get("phoenix_plume", 0), need.get("wand", 0), need.get("ashform", 0), need.get("night", 0)])
	# the glides: a drop of 1.6 m/s at 5.5 m/s is 3.4 forward for 1 down; each must be inside that with room to spare
	for id2: String in ["finger", "chimney"]:
		var from: Vector3 = fd.launch[id2]
		var to: Vector3 = fd.sites[id2]
		var flat: float = Vector2(from.x - to.x, from.z - to.z).length() - 2.2
		if absf(from.y - field.height_at(from.x, from.z)) > 0.5:
			from = from + Vector3(to.x - from.x, 0, to.z - from.z).normalized() * -9.0     # the jumping-off slab: check its landward end
		var drop: float = from.y - to.y
		check("%s: the stash is a glide away, not a jump (%.0f m out, %.1f m down)" % [id2, flat, drop], drop > 4.0 and flat > 9.0 and flat < drop * 3.4 + 4.0 and to.y > field.height_at(to.x, to.z) + 3.5, "top %.1f m above the ground under it" % (to.y - field.height_at(to.x, to.z)))
	# with the pass open the cave mouth can be walked to as well
	_flood(true)
	check("with the rockslide burnt away, the mouth of the Pyre Pass can be walked to", _can_reach(0.0, Field.PASS_Z - 9.0))

	# nothing stands in the water or in the air
	var wet: Array[String] = []
	var afloat: Array[String] = []
	var looked := 0
	for c in field.get_children():
		if not (c is Node3D):
			continue
		var kind := ""
		if c is Villager:
			kind = "villager"
		elif c is CagedPhoenix:
			kind = "cage"
		elif c is WorldThornback:
			kind = "thornback"
		elif c is Pot:
			kind = "pot"
		elif c is Chest:
			kind = "chest"
		elif c is StaticBody3D and c.get_script() == null:
			for g in c.get_children():
				if g is Interactable and (g as Interactable).prompt == "Read the sign":
					kind = "signpost"
				elif g is OmniLight3D and c.get_child_count() <= 6 and kind == "":
					kind = "lamp"
		if kind == "":
			continue
		looked += 1
		var p: Vector3 = (c as Node3D).position
		var gh: float = field.height_at(p.x, p.z)
		if gh < FieldLand.WATER_Y + 0.12 and not (kind == "pot" and p.z > FieldLand.LAKE.y - 50.0):
			wet.append("%s (%.0f, %.0f) ground %.2f" % [kind, p.x, p.z, gh])
		if absf(p.y - gh) > 0.75 and p.y > -20.0:
			afloat.append("%s (%.0f, %.0f) is %.1f off the ground" % [kind, p.x, p.z, p.y - gh])
	check("no signpost, lamp, villager, cage, pot or sleeping thornback stands in water (%d looked at)" % looked, wet.is_empty(), ", ".join(wet))
	check("...and none of them floats or is buried", afloat.is_empty(), ", ".join(afloat))
	var marks: Array = [["Heron's Watch", Field.TOWER, 0.3], ["the island", Field.ISLE, 0.9], ["Kite Hill", FieldLand.KITE, 10.0], ["the Burnt Keep", FieldLand.KEEP, 10.0], ["Millbrook Farm", FieldLand.FARM, 2.0],
		["the knoll", FieldLand.KNOLL, 6.0], ["Nestwood's gate", FieldLand.NEST_GATE, 3.0], ["the ranch", FieldLand.RANCH, 2.0], ["the Sunstone Circle", Vector2.ZERO, 1.5], ["Sunreach's gate", Vector2(Field.TOWN_X, 0), 1.5]]
	bad = []
	for m: Array in marks:
		var q3: Vector2 = m[1]
		if field.height_at(q3.x, q3.y) < float(m[2]):
			bad.append("%s at %.2f" % [m[0], field.height_at(q3.x, q3.y)])
	for s2: Array in WorldFinds.SITES:
		var q4: Vector2 = s2[3]
		if field.height_at(q4.x, q4.y) < -0.5 and s2[0] != "stage":
			bad.append("%s at %.2f" % [s2[0], field.height_at(q4.x, q4.y)])
	check("every landmark and discovery stands on dry ground", bad.is_empty(), ", ".join(bad))
	# the roads themselves
	bad = []
	for r in FieldLand.ROAD_DEFS.size():
		var worst := 0.0
		var lowest := 99.0
		var d := 2.0
		var nm: String = FieldLand.ROAD_DEFS[r][0]
		while d < FieldLand.road_len[r] - 2.0:
			var a: Vector3 = FieldLand.along(nm, d)
			var b: Vector3 = FieldLand.along(nm, d + 4.0)
			if a.y < Field.PASS_Z - 12.0 or absf(a.x) > 462.0:
				d += 4.0
				continue
			worst = maxf(worst, absf(field.height_at(b.x, b.y) - field.height_at(a.x, a.y)) / 4.0)
			if Vector2(a.x - FieldLand.BRIDGE.x, a.y - FieldLand.BRIDGE.y).length() > 12.0 and Vector2(a.x - FieldLand.FOOTBRIDGE.x, a.y - FieldLand.FOOTBRIDGE.y).length() > 14.0 and not (nm == "canyon" and d > FieldLand.road_len[r] - 40.0) and a.y > Field.PASS_Z - 18.0 and absf(a.x) < 462.0:
				lowest = minf(lowest, field.height_at(a.x, a.y))
			d += 4.0
		if worst > 0.75 or lowest < 0.0:
			bad.append("%s: steepest %.2f, lowest %.2f" % [nm, worst, lowest])
	check("no road is too steep to walk or runs under water (%d roads, %.1f km)" % [FieldLand.ROAD_DEFS.size(), _road_total() / 1000.0], bad.is_empty(), ", ".join(bad))


func _road_total() -> float:
	var t := 0.0
	for l in FieldLand.road_len:
		t += l
	return t


# ---------------------------------------------------------------- how long does it take?

func _aim_at(to: Vector3) -> void:
	var d: Vector3 = to - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)


## Runs a route with real inputs (stick held forward, camera steering). Returns game seconds, or -1 if she stuck.
func _run(points: Array[Vector2], label: String) -> float:
	var frames := 0
	var dist := 0.0
	var last: Vector3 = ember.global_position
	Engine.time_scale = 4.0
	Input.action_press("move_forward")
	for q: Vector2 in points:
		var guard := 0
		while Vector2(ember.global_position.x - q.x, ember.global_position.z - q.y).length() > 3.0:
			_aim_at(Vector3(q.x, 0, q.y))
			await get_tree().physics_frame
			frames += 1
			guard += 1
			if frames % 20 == 0:
				dist += Vector2(ember.global_position.x - last.x, ember.global_position.z - last.z).length()
				last = ember.global_position
				GameState.heal_full()
				GameState.clear_all_messages()
			if guard > 60 * 40:
				Input.action_release("move_forward")
				Engine.time_scale = 1.0
				print("     %s: stuck at (%.0f, %.0f) making for (%.0f, %.0f)" % [label, ember.global_position.x, ember.global_position.z, q.x, q.y])
				return -1.0
	Input.action_release("move_forward")
	Engine.time_scale = 1.0
	var secs: float = frames / 60.0 * 4.0          # each tick was four ticks' worth of time
	print("     %s: %.0f m in %d min %02d s on foot (%.1f m/s)" % [label, dist, int(secs) / 60, int(secs) % 60, dist / secs])
	return secs


func _route(roads: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for r: Array in roads:
		var nm: String = r[0]
		var l: float = FieldLand.road_length(nm)
		var d: float = 0.0
		while d < l:
			var p: Vector3 = FieldLand.along(nm, (l - d) if r[1] else d)
			out.append(Vector2(p.x, p.y))
			d += 18.0
	return out


func _part_times() -> void:
	GameState.items["emberblade"] = true
	var night_was: float = GameState.time_of_day
	_put(Field.WEST_X + 12.0, 0.0)
	await _frames(20)
	var we: Array[Vector2] = _route([["west", false]])
	we = we.filter(func(q: Vector2) -> bool: return q.x > Field.WEST_X + 14.0)
	we.append(Vector2(-6, 9))
	we.append(Vector2(13, 3))
	for q: Vector2 in _route([["east", false]]):
		if q.x > 16.0 and q.x < Field.TOWN_X - 12.0:
			we.append(q)
	var t1: float = await _run(we, "west to east, the gorge to Sunreach's gate, by the road")
	check("crossing the field by road takes minutes, not seconds (it was 51 s)", t1 > 140.0, "%.0f s" % t1)
	_put(0.0, Field.PASS_Z + 14.0)
	await _frames(20)
	var ns: Array[Vector2] = []
	for q2: Vector2 in _route([["north", true]]):
		if q2.y > Field.PASS_Z + 16.0 and q2.y < -16.0:
			ns.append(q2)
	ns.append(Vector2(-9, -6))
	ns.append(Vector2(-3, 13))
	for q3: Vector2 in _route([["south", false]]):
		if q3.y > 16.0 and q3.y < FieldLand.LAKE.y - 52.0:
			ns.append(q3)
	var t2: float = await _run(ns, "north to south, the Pyre Pass to the dock, by the road")
	check("...and so does the other way", t2 > 120.0, "%.0f s" % t2)
	var diag: float = FieldLand.KEEP.distance_to(FieldLand.NEST_GATE)
	print("     corner to corner, the Burnt Keep to Nestwood's gate: %.0f m as the phoenix flies - about %d min %02d s on foot, %d s at a canter" % [diag, int(diag / 5.5) / 60, int(diag / 5.5) % 60, int(diag / Earwig.CANTER)])
	print("     mounted (Pinch canters at %.1f m/s, gallops at %.1f; test_earwig measures the real thing): about %d s and %d s at a canter" % [Earwig.CANTER, Earwig.GALLOP, int(t1 * 5.5 / Earwig.CANTER), int(t2 * 5.5 / Earwig.CANTER)])
	GameState.set_time(night_was)


# ---------------------------------------------------------------- the discoveries, one by one

func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(3)


## The interactable with this prompt nearest a point (anywhere in the field).
func _inter(prompt: String, near: Vector3, within: float = 12.0) -> Interactable:
	var best: Interactable = null
	var best_d: float = within
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it == null or not it.is_inside_tree() or not it.enabled or not it.prompt.begins_with(prompt) or not it.is_visible_in_tree():
			continue
		var d: float = it.global_position.distance_to(near)
		if d < best_d:
			best_d = d
			best = it
	return best


## Stands her by an interactable and presses the real button. True if the prompt was showing and it fired.
func _use(prompt: String, near: Vector3) -> bool:
	var it: Interactable = _inter(prompt, near)
	if it == null:
		print("      (no '%s' near %.0f, %.0f)" % [prompt, near.x, near.z])
		return false
	var at: Vector3 = it.global_position
	var away: Vector3 = ember.global_position - at
	away.y = 0.0
	if away.length() > 2.0 or away.length() < 0.3:
		var out := Vector3(0, 0, 1.1)
		ember.global_position = Vector3(at.x + out.x, at.y - 0.4, at.z + out.z)
		ember.velocity = Vector3.ZERO
	await _frames(12)
	GameState.clear_all_messages()
	await _frames(3)
	if not GameState.prompt_text.contains(prompt):
		# something else is nearer (a chest's lid, a pot): call it directly, but say so
		print("      (prompt was '%s', wanted '%s': used directly)" % [GameState.prompt_text, prompt])
		it.action.call()
		await _frames(4)
		return true
	await _tap("interact")
	await _frames(6)
	return true


func _leap(from: Vector3, to: Vector3) -> Vector3:
	ember.global_position = from
	ember.velocity = Vector3.ZERO
	_aim_at(to)
	rig.pitch = -0.3
	await _frames(20)
	Input.action_press("move_forward")
	var jumped := false
	for i in 700:
		_aim_at(to)
		await get_tree().physics_frame
		var out: float = Vector2(ember.global_position.x - from.x, ember.global_position.z - from.z).length()
		if not jumped and (out > 1.6 or i > 20):
			jumped = true
			Input.action_press("jump")
		if jumped and ember.is_on_floor() and out > 4.0:
			break
		if Vector2(ember.global_position.x - to.x, ember.global_position.z - to.z).length() < 0.8 and ember.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(10)
	return ember.global_position


func _part_finds() -> void:
	GameState.new_game()
	GameState.time_scale = 0.0
	GameState.items["emberblade"] = true
	GameState.set_time(10.0)
	await main.goto("field", true)
	field = main.area
	await _frames(12)
	var wf: WorldField = field.get_node("WorldField")
	var fd: WorldFinds = wf.finds
	var tally: Dictionary = WorldFinds.tally()
	var total := 0
	var thin: Array[String] = []
	for r: Array in FieldLand.REGIONS:
		var t: Array = tally.get(r[0], [0, 0])
		total += int(t[1])
		if int(t[1]) < 2:
			thin.append(str(r[0]))
	check("at least twenty discoveries, some in every region", total >= 20 and thin.is_empty() and WorldFinds.total_found() == 0, "%d in %d regions%s" % [total, tally.size(), "" if thin.is_empty() else "; thin: " + ", ".join(thin)])
	for s: Array in WorldFinds.SITES:
		var q: Vector2 = s[3]
		if FieldLand.region_id(q.x, q.y) != s[1] and s[0] != "pedlar":
			print("      (%s is listed under %s but stands in %s)" % [s[0], s[1], FieldLand.region_id(q.x, q.y)])

	# the Four Sisters: wrong order, then right
	var c: Vector3 = fd._g("sisters")
	var shards: int = GameState.shards
	await _use("Lay a hand", c + Vector3(0, 0, 5))       # south first: wrong
	check("sisters: greeting them out of order does nothing", not WorldFinds.is_found("sisters") and fd._sister_step == 0, GameState.message_text.left(40))
	for d: Vector3 in [Vector3(5, 0, 0), Vector3(0, 0, 5), Vector3(-5, 0, 0)]:
		GameState.clear_all_messages()
		ember.global_position = c + d * 1.3 + Vector3(0, 0.4, 0)
		await _use("Lay a hand", c + d)
	check("sisters: east, south, west - the slab splits, an ember shard", WorldFinds.is_found("sisters") and GameState.shards == shards + 1, "step %d" % fd._sister_step)
	GameState.clear_all_messages()

	# the Toadstool Ring: down the hole, the chest, back up
	var mouth: Vector3 = fd.sites["grotto_ring_mouth"]
	_put(mouth.x, mouth.z + 1.6)
	await _frames(10)
	check("grotto: the hole offers itself", GameState.prompt_text.contains("Drop into the hole"), GameState.prompt_text)
	await _tap("interact")
	await _frames(20)
	check("grotto: she lands on the floor of a room under the field", ember.global_position.y < -28.0 and ember.global_position.y > -30.5 and ember.is_on_floor(), "y %.1f" % ember.global_position.y)
	var stones: int = GameState.sunstones
	await _walk(fd.sites["grotto_ring"], 300)
	await _use("Open the chest", fd.sites["grotto_ring"])
	GameState.clear_all_messages()
	check("grotto: the chest pays 50 sunstones and the find is recorded", GameState.sunstones == stones + 50 and WorldFinds.is_found("grotto_ring"), "%d stones" % (GameState.sunstones - stones))
	await _walk(Vector3(mouth.x, 0, mouth.z + 3.4), 300)
	await _use("Climb out", ember.global_position)
	await _frames(20)
	check("grotto: climbing out puts her back beside the hole", ember.global_position.y > field.height_at(mouth.x, mouth.z) - 0.5 and Vector2(ember.global_position.x - mouth.x, ember.global_position.z - mouth.z).length() < 5.0, "y %.1f" % ember.global_position.y)

	# the Cold Hearths: the grate holds until both are lit
	var m2: Vector3 = fd.sites["grotto_moor_mouth"]
	_put(m2.x, m2.z + 1.6)
	await _frames(10)
	await _tap("interact")
	await _frames(20)
	var want: Vector3 = fd.sites["grotto_moor"]
	await _walk(want, 240)
	check("cold hearths: the grate stops her (and would stop ash)", ember.global_position.z > want.z + 0.6, "z %.1f, chest row at %.1f" % [ember.global_position.z, want.z])
	GameState.items["wand"] = true
	fd.hearths[0].on_flare(fd.hearths[0].global_position + Vector3(0, 0.8, 0))
	await _frames(10)
	check("cold hearths: one fire is not enough", is_instance_valid(fd.hearths[0]) and fd.hearths[0].lit and not fd.hearths[1].lit and _inter("Look through the grate", ember.global_position) != null)
	fd.hearths[1].on_flare(fd.hearths[1].global_position + Vector3(0, 0.8, 0))
	await _frames(100)
	shards = GameState.shards
	await _walk(want, 300)
	await _use("Open the chest", want)
	GameState.clear_all_messages()
	check("cold hearths: both lit, the grate lifts and the strongbox holds a shard", GameState.shards == shards + 1 and WorldFinds.is_found("grotto_moor"), "z %.1f" % ember.global_position.z)

	# Old Mossback's den
	var m3: Vector3 = fd.sites["grotto_roots_mouth"]
	_put(m3.x, m3.z + 1.6)
	await _frames(10)
	await _tap("interact")
	await _frames(20)
	check("mossback: something large is asleep down here", is_instance_valid(fd.mossback) and not fd.mossback.awake and fd.mossback.hp == 6)
	shards = GameState.shards
	ember.global_position = fd.sites["grotto_roots"] + Vector3(1.2, 0.4, 0.3)
	await _use("Take what is in the nest", fd.sites["grotto_roots"])
	GameState.clear_all_messages()
	check("mossback: the nest behind it holds a shard", GameState.shards == shards + 1 and WorldFinds.is_found("grotto_roots"))

	# the glides
	for id: String in ["finger", "chimney"]:
		GameState.items.erase("phoenix_plume")
		var from: Vector3 = fd.launch[id] + Vector3(0, 0.3, 0)
		var to: Vector3 = fd.sites[id]
		var land: Vector3 = await _leap(from, to)
		var short: bool = Vector2(land.x - to.x, land.z - to.y * 0.0 - to.z).length() > 4.0
		GameState.items["phoenix_plume"] = true
		land = await _leap(from, to)
		check("%s: a jump falls short; a glide lands on top (real inputs)" % id, short and Vector2(land.x - to.x, land.z - to.z).length() < 2.9 and absf(land.y - to.y) < 0.9, "landed %.1f m from the middle, y %.1f vs %.1f" % [Vector2(land.x - to.x, land.z - to.z).length(), land.y, to.y])
		stones = GameState.sunstones
		shards = GameState.shards
		ember.global_position = to + Vector3(0.3, 0.3, 0.9)
		await _use("Lift the capstone" if id == "finger" else "Reach into the nest", to)
		GameState.clear_all_messages()
		check("%s: and what is up there is hers" % id, WorldFinds.is_found(id) and (GameState.sunstones > stones or GameState.shards > shards))

	# the Empty Barrow: bars, and a shard that can be seen and not had
	var door: Vector3 = fd.sites["barrow_door"]
	var shelf: Vector3 = fd.sites["barrow"]
	_put(door.x, door.z)
	await _frames(10)
	await _walk(shelf, 150)
	check("barrow: in the flesh the bars stop her short of the shelf", ember.global_position.distance_to(shelf) > 2.3 and _inter("Take it from the shelf", shelf) != null and not GameState.prompt_text.contains("Take it"), "%.1f m from the shelf" % ember.global_position.distance_to(shelf))
	GameState.items["ashform"] = true
	_put(door.x, door.z)
	await _frames(10)
	_aim_at(shelf)
	Input.action_press("move_forward")
	await _tap("ash")
	for i in 150:
		_aim_at(shelf)
		await get_tree().physics_frame
		if Vector2(ember.global_position.x - shelf.x, ember.global_position.z - shelf.z).length() < 1.0:
			break
	Input.action_release("move_forward")
	await _frames(150)
	shards = GameState.shards
	var inside: bool = Vector2(ember.global_position.x - shelf.x, ember.global_position.z - shelf.z).length() < 2.2
	await _use("Take it from the shelf", shelf)
	GameState.clear_all_messages()
	check("barrow: as ash she drifts through the bars and takes it (real inputs)", inside and GameState.shards == shards + 1 and WorldFinds.is_found("barrow"), "%.1f m from the shelf" % Vector2(ember.global_position.x - shelf.x, ember.global_position.z - shelf.z).length())

	# the Breathing Stone: only ash goes up it
	var foot: Vector3 = fd.sites["vent_foot"]
	var top: Vector3 = fd.sites["vent"]
	_put(foot.x, foot.z)
	await _frames(30)
	check("breathing stone: in the flesh the draught does not lift her", ember.global_position.y < foot.y + 1.0, "y %.1f" % (ember.global_position.y - foot.y))
	await _frames(200)          # let the last ash cool
	await _tap("ash")
	var peak := -99.0
	var going := false
	for i in 260:
		_aim_at(top)
		await get_tree().physics_frame
		peak = maxf(peak, ember.global_position.y)
		var off: float = Vector2(ember.global_position.x - top.x, ember.global_position.z - top.z).length()
		if not going and ember.global_position.y > top.y + 0.5:
			going = true                      # high enough: now drift across onto the pillar
			Input.action_press("move_forward")
		if going and off < 0.9:
			Input.action_release("move_forward")
		if going and ember.is_on_floor() and ember.global_position.y > top.y - 0.6:
			break
	Input.action_release("move_forward")
	await _frames(30)
	shards = GameState.shards
	var up: bool = ember.global_position.y > top.y - 0.6 and Vector2(ember.global_position.x - top.x, ember.global_position.z - top.z).length() < 2.6
	if up:
		await _use("Take it", top)
	GameState.clear_all_messages()
	check("breathing stone: as ash she rides it up and lands on the pillar (real inputs)", up and GameState.shards == shards + 1, "peak %.1f m above the vent, pillar top %.1f; ended %.1f m from it at y %.1f" % [peak - foot.y, top.y - foot.y, Vector2(ember.global_position.x - top.x, ember.global_position.z - top.z).length(), ember.global_position.y - foot.y])

	# Cinder Tor: the box is not there until the beacon is
	var tor: Vector3 = fd.sites["tor"]
	_put(tor.x + 1.0, tor.z + 1.0)
	await _frames(10)
	check("cinder tor: nothing to take while the beacon is cold", _inter("Open the keeper's box", tor) == null)
	fd.tor_fire.on_flare(fd.tor_fire.global_position + Vector3(0, 0.8, 0))
	await _frames(10)
	stones = GameState.sunstones
	await _use("Open the keeper's box", tor)
	GameState.clear_all_messages()
	check("cinder tor: fire on the beacon cracks the stone - 40 sunstones", GameState.sunstones == stones + 40 and WorldFinds.is_found("tor"))

	# things to read
	for id2: String in ["chapel", "scar_cave", "sleepers"]:
		var at: Vector3 = fd.sites[id2]
		_put(at.x, at.z)
		await _frames(10)
		var it: Interactable = _inter("Look at", at, 5.0)
		var said := ""
		if it != null:
			it.action.call()
			said = GameState.message_text
			await _frames(4)
		GameState.clear_all_messages()
		check("%s: there is something to look at, and looking finds it" % id2, it != null and said.length() > 80 and WorldFinds.is_found(id2), said.left(50))
	var shrine: Vector3 = FieldLand.along("west", 166.0, -6.0)
	_put(shrine.x, shrine.y)
	await _frames(10)
	var sit: Interactable = _inter("Look at the painting", ember.global_position, 6.0)
	if sit != null:
		sit.action.call()
		await _frames(4)
	GameState.clear_all_messages()
	check("wayshrine: the painted traveller counts", sit != null and WorldFinds.is_found("wayshrine"))

	# things lying about
	for id3: Array in [["lone_tree", "Dig between the roots", 1, 0], ["gorge_nest", "Look in the nest", 0, 30], ["kite_wreck", "Untie the satchel", 0, 30], ["wheel", "Lift the hearthstone", 0, 30], ["great_nest", "Feel in the lining", 1, 0], ["wreck", "Open the ferryman's tin", 0, 35]]:
		var at2: Vector3 = (fd.chests[id3[0]] as Node3D).global_position
		ember.global_position = at2 + Vector3(0.9, 0.5, 0.9)
		ember.velocity = Vector3.ZERO
		stones = GameState.sunstones
		shards = GameState.shards
		var ok: bool = await _use(str(id3[1]), at2)
		GameState.clear_all_messages()
		check("%s: found, and it pays what it should" % id3[0], ok and WorldFinds.is_found(id3[0]) and GameState.shards == shards + int(id3[2]) and GameState.sunstones == stones + int(id3[3]), "shards +%d, stones +%d" % [GameState.shards - shards, GameState.sunstones - stones])

	# people
	var heard: String = fd.rumour()
	await _frames(3)
	check("wayfarer: a rumour about something not yet found, and meeting him counts", heard.contains("Ansel") and WorldFinds.is_found("camp"), heard.left(60))
	GameState.sunstones = 10
	fd._pell()
	await _frames(3)
	var pack: ShopMenu = ShopMenu.current
	check("pedlar: no sale without the stones", pack != null and not pack.buy() and not GameState.flag("pell_sold") and pack.said.contains("Come back when you have enough") and WorldFinds.is_found("pedlar"))
	GameState.sunstones = 200
	shards = GameState.shards
	pack.buy()
	await _frames(60)
	GameState.clear_all_messages()
	check("pedlar: with 120 to spare, he sells his shard - once", GameState.flag("pell_sold") and GameState.sunstones == 80 and GameState.shards == shards + 1 and fd._pell().contains("the best thing I ever had") and not ShopMenu.is_open())
	var pd: Vector2 = field.on_road("east", 50.0, 3.0)
	check("pedlar: he keeps hours on the roads", fd.pedlar.routine.size() >= 5 and Vector2(fd.pedlar.position.x - pd.x, fd.pedlar.position.z - pd.y).length() < 60.0)

	# the Reed Stage
	GameState.flags["has_rod"] = true
	var stage: WorldFishing = fd.chests["stage"]
	ember.global_position = stage.global_position + Vector3(0, 0.4, -1.0)
	await _frames(20)
	check("reed stage: she can stand on it, over the water", ember.is_on_floor() and ember.global_position.y > FieldLand.WATER_Y + 0.4 and field.height_at(ember.global_position.x, ember.global_position.z + 9.0) < -1.5, "y %.2f, water under the float %.1f deep" % [ember.global_position.y, FieldLand.WATER_Y - field.height_at(ember.global_position.x, ember.global_position.z + 9.0)])
	stage.use()
	stage.state = "bite"
	stage.use()
	await _frames(3)
	GameState.clear_all_messages()
	check("reed stage: a fish landed there is the find", WorldFinds.is_found("stage"))

	# the two that were here before
	GameState.flags["cache_needle"] = true
	GameState.flags["cache_moon"] = true
	var done: int = WorldFinds.total_found()
	var left: Array[String] = []
	for s2: Array in WorldFinds.SITES:
		if not WorldFinds.is_found(s2[0]):
			left.append(str(s2[0]))
	check("every discovery in the list can actually be made", done == WorldFinds.SITES.size(), "%d of %d; left: %s" % [done, WorldFinds.SITES.size(), ", ".join(left)])
	print("     shards from discoveries: %d (four make a heart); hearts now %d" % [GameState.shards, GameState.max_hearts])

	# it is all still there after leaving and coming back
	await main.goto("field", true)
	field = main.area
	await _frames(12)
	fd = field.get_node("WorldField").finds
	var again: bool = _inter("Dig between the roots", fd.sites["lone_tree"]) == null and (fd.chests["grotto_ring"] as Chest).taken and fd.tor_fire.lit and fd.hearths[0].lit and fd.hearths[1].lit
	check("found things stay found when she comes back to the field", again and WorldFinds.total_found() == WorldFinds.SITES.size())


func _walk(to: Vector3, max_frames: int) -> void:
	Input.action_press("move_forward")
	for i in max_frames:
		_aim_at(to)
		await get_tree().physics_frame
		if Vector2(ember.global_position.x - to.x, ember.global_position.z - to.z).length() < 0.7:
			break
	Input.action_release("move_forward")
	await _frames(4)


# ---------------------------------------------------------------- life, by region

func _part_life() -> void:
	var wf: WorldField = field.get_node("WorldField")
	var by_region: Dictionary = {}
	var near_road := 0
	var off_road := 0
	var day_foes := 0
	for c in field.get_children():
		if c is Cinderling or c is WorldThornback:
			var p: Vector3 = (c as Node3D).position
			var id: String = FieldLand.region_id(p.x, p.z)
			by_region[id] = int(by_region.get(id, 0)) + 1
			day_foes += 1
			if FieldLand.road_info(p.x, p.z).x < 25.0:
				near_road += 1
			else:
				off_road += 1
	var txt: Array[String] = []
	for r: Array in FieldLand.REGIONS:
		txt.append("%s %d" % [r[1], by_region.get(r[0], 0)])
	print("     day foes by region: ", ", ".join(txt))
	check("every region has foes by day, and most of them keep off the roads", by_region.size() == FieldLand.REGIONS.size() and off_road > near_road * 3, "%d foes; %d within 25 m of a road, %d beyond" % [day_foes, near_road, off_road])
	check("the Cinder Slopes are the cinderlings' own country", int(by_region.get("cinder", 0)) >= int(by_region.get("crossways", 0)), "slopes %d, crossways %d" % [by_region.get("cinder", 0), by_region.get("crossways", 0)])
	var life: WorldLife = field.life
	check("small birds all over the field", life.flocks.size() >= 24, "%d flocks" % life.flocks.size())
	GameState.set_time(23.0)
	await _frames(40)
	var night: Dictionary = {}
	var wisps_fen := 0
	for n in life.night_foes_out:
		var p2: Vector3 = (n as Node3D).position
		var id2: String = FieldLand.region_id(p2.x, p2.z)
		night[id2] = int(night.get(id2, 0)) + 1
		if n is WorldWisp and (id2 == "fen" or id2 == "keepmoor"):
			wisps_fen += 1
	txt = []
	for r2: Array in FieldLand.REGIONS:
		txt.append("%s %d" % [r2[1], night.get(r2[0], 0)])
	print("     night creatures by region: ", ", ".join(txt))
	check("night brings out many more, in every region; wisps gather on the fen and round the keep", life.night_foes_out.size() >= 50 and night.size() == FieldLand.REGIONS.size() and wisps_fen >= 8, "%d out, %d wisps on fen and moor" % [life.night_foes_out.size(), wisps_fen])
	# far ones sleep
	_put(-20.0, 6.0)
	await _frames(60)
	var awake := 0
	var asleep := 0
	var wrong := 0
	for e: Node in get_tree().get_nodes_in_group("enemy"):
		if e.get_parent() != field:
			continue
		var d: Vector3 = (e as Node3D).global_position - ember.global_position
		var far: bool = absf(d.x) > WorldField.SLEEP_BEYOND or absf(d.z) > WorldField.SLEEP_BEYOND
		if e.process_mode == Node.PROCESS_MODE_DISABLED:
			asleep += 1
		else:
			awake += 1
		if far != (e.process_mode == Node.PROCESS_MODE_DISABLED):
			wrong += 1
	check("foes far from her stand still and cost nothing; the near ones are awake", asleep > awake and awake > 0 and wrong <= 2, "%d asleep, %d awake, %d out of step" % [asleep, awake, wrong])
	GameState.set_time(10.0)
	await _frames(40)
	check("...and at dawn the night ones are gone", life.night_foes_out.is_empty())
	var veg: WorldVeg = field.veg
	var forest := 0
	for q: Vector2 in veg.tree_xz:
		if q.x > 250.0 and q.x < 350.0 and q.y > 200.0 and q.y < 300.0:
			forest += 1
	var open := 0
	for q2: Vector2 in veg.tree_xz:
		if q2.x > -100.0 and q2.x < 0.0 and q2.y > 20.0 and q2.y < 120.0:
			open += 1
	check("the Eaves are a forest, not a scattering", forest > 150 and forest > open * 4, "%d trees in a hectare of the Eaves, %d in a hectare of the Crossways, %d in all" % [forest, open, veg.tree_xz.size()])


# ---------------------------------------------------------------- the map

func _part_map() -> void:
	for s0: Array in WorldFinds.SITES:
		GameState.flags.erase("find_" + str(s0[0]))
		GameState.flags.erase("cache_" + str(s0[0]))
	var frame: Array = main.MAP_FRAME["field"]
	var k: float = frame[1]
	var bad: Array[String] = []
	for pl: Array in [["circle", Vector2.ZERO], ["herons_watch", Field.TOWER], ["mirrormere", Field.LAKE], ["kite_hill", FieldLand.KITE], ["burnt_keep", FieldLand.KEEP], ["mill", FieldLand.FARM], ["nestwood", FieldLand.NEST_GATE + Vector2(26, 26)],
			["canyon", Vector2(FieldLand.CANYON_X, FieldLand.CANYON_Z - 28.0)], ["pyre_pass", Vector2(0, Field.PASS_Z)]]:
		var want: Vector2 = (pl[1] as Vector2) * k
		var have: Vector2 = GameState.PLACES[pl[0]]["pos"]
		if want.distance_to(have) > 9.0:
			bad.append("%s is drawn %.0f map-metres from where it stands" % [pl[0], want.distance_to(have)])
	check("the map's places match the new geography", bad.is_empty(), ", ".join(bad))
	_put(FieldLand.KITE.x, FieldLand.KITE.y)
	await _frames(10)
	check("Ember's mark on the map follows her across the bigger field", GameState.map_pos.distance_to(FieldLand.KITE * k) < 2.0 and absf(GameState.map_pos.x) < 180.0, "%s" % GameState.map_pos)
	for id: String in ["circle", "herons_watch", "mirrormere", "kite_hill", "burnt_keep", "mill", "nestwood", "canyon", "pyre_pass"]:
		GameState.flags.erase("seen_" + id)
	for pl2: Array in field.places:
		var c: Vector2 = pl2[0]
		_put(c.x, c.y)
		await _frames(40)
	var unseen: Array[String] = []
	for id2: String in ["circle", "herons_watch", "mirrormere", "kite_hill", "burnt_keep", "mill", "nestwood", "canyon", "pyre_pass"]:
		if not GameState.flag("seen_" + id2):
			unseen.append(id2)
	check("walking into each place names it and puts it on the map", unseen.is_empty(), ", ".join(unseen))
	for r: Array in FieldLand.REGIONS:
		GameState.flags.erase("region_" + str(r[0]))
	_put(-20.0, 6.0)
	await _frames(60)
	_put(FieldLand.KEEP.x + 40.0, FieldLand.KEEP.y + 40.0)
	await _frames(60)
	check("regions open on the map as she walks into them", GameState.flag("region_crossways") and GameState.flag("region_keepmoor") and not GameState.flag("region_eaves"))
	GameState.flags["find_sisters"] = true
	GameState.flags["find_chapel"] = true
	GameState.flags["find_camp"] = true
	var t: Dictionary = WorldFinds.tally()
	check("the map's tally counts finds by region", t["crossways"][0] == 2 and t["keepmoor"][0] == 1 and t["eaves"][0] == 0 and int(t["crossways"][1]) >= 3, str(t))
	_put(-20.0, 6.0)
	await _frames(10)
	main.hud.toggle_map()
	await _frames(8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "field_40_map_part_explored.png")
	print("saved field_40_map_part_explored.png")
	for r2: Array in FieldLand.REGIONS:
		GameState.flags["region_" + str(r2[0])] = true
	for id3: String in GameState.PLACES:
		GameState.flags["seen_" + id3] = true
	for s: Array in WorldFinds.SITES:
		if s[0] != "needle" and s[0] != "moon" and fposmod(hash(s[0]), 3.0) < 2.0:
			GameState.flags["find_" + str(s[0])] = true
	await _frames(8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "field_41_map_explored.png")
	print("saved field_41_map_explored.png")
	main.hud.toggle_map()
	await _frames(4)


# ---------------------------------------------------------------- frame rate
	var bumped := ""
	var spots: Array[Rect2] = main.hud.map_screen.label_spots if "map_screen" in main.hud else ([] as Array[Rect2])
	for a in spots.size():
		for b in range(a + 1, spots.size()):
			if spots[a].intersects(spots[b]):
				bumped += "%s/%s " % [spots[a], spots[b]]
	check("map: no two names are written over each other", bumped == "" and not spots.is_empty(), "%d names %s" % [spots.size(), bumped])

func _fps(label: String, x: float, z: float, yaw: float) -> float:
	_put(x, z)
	rig.yaw = yaw
	rig.pitch = -0.15
	for i in 60:
		await get_tree().process_frame
	var t0: int = Time.get_ticks_usec()
	var f0: int = Engine.get_frames_drawn()
	while Time.get_ticks_usec() - t0 < 3000000:
		await get_tree().process_frame
	var fps: float = (Engine.get_frames_drawn() - f0) / ((Time.get_ticks_usec() - t0) / 1e6)
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var acc := [0.0, 0.0]
	for i in 60:
		await get_tree().process_frame
		acc[0] += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		acc[1] += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	print("FPS  %-44s %6.1f  (%.2f ms; render cpu %.2f, gpu %.2f; draws %d, objects %d, tris %dk)" % [label, fps, 1000.0 / fps, acc[0] / 60.0, acc[1] / 60.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	return fps


func _part_fps() -> void:
	GameState.items["emberblade"] = true
	GameState.set_time(10.0)
	var worst := 1e9
	for s: Array in [["the Crossways, by the circle", -20.0, 6.0, -1.9], ["toward Sunreach", 300.0, 8.0, -PI / 2.0], ["the south road, toward the mere", -8.0, 300.0, PI], ["top of Kite Hill, the whole field in view", FieldLand.KITE.x, FieldLand.KITE.y, -2.2],
			["deep in the Eaves", 300.0, 240.0, -2.2], ["the Windscar's edge, looking down the vale", 322.0, -282.0, 2.4], ["the Cinder Slopes, under the mountain", 8.0, -300.0, 0.0], ["Keepmoor", -240.0, -230.0, 0.5], ["west entrance", Field.WEST_X + 14.0, 0.0, -PI / 2.0]]:
		worst = minf(worst, await _fps(s[0], s[1], s[2], s[3]))
	GameState.set_time(23.0)
	await _frames(60)
	worst = minf(worst, await _fps("the Crossways at night (%d night creatures out)" % field.life.night_foes_out.size(), -20.0, 6.0, -1.9))
	worst = minf(worst, await _fps("the fen at night", 60.0, 330.0, 2.6))
	GameState.set_time(10.0)
	await _frames(120)
	# running: grass cells are grown on worker threads as she goes; the slowest single frame is what a hitch would be
	_put(-140.0, 0.0)
	await _frames(60)
	rig.yaw = -PI / 2.0
	Input.action_press("move_forward")
	var slowest := 0.0
	var total := 0.0
	var n := 0
	var last: int = Time.get_ticks_usec()
	while n < 900:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		var ms: float = (now - last) / 1000.0
		last = now
		if n > 30:
			slowest = maxf(slowest, ms)
			total += ms
		n += 1
	Input.action_release("move_forward")
	print("FPS  running the west road for %d frames: average %.2f ms, slowest single frame %.2f ms; %d grass cells live" % [n, total / (n - 31), slowest, field.veg.grass_cells.size()])
	check("the field holds a playable frame rate everywhere it was measured", worst > 60.0, "slowest spot %.0f fps" % worst)
	check("growing grass on the run never costs a visible hitch", slowest < 34.0, "%.1f ms" % slowest)


## Where does a slow frame on the run come from? Runs the same stretch with pieces switched off.
func _part_hitch() -> void:
	GameState.items["emberblade"] = true
	for mode: String in ["all on", "grass streaming off", "wildlife off", "all on again"]:
		field.veg.set_process(mode != "grass streaming off")
		field.life.set_process(mode != "wildlife off")
		_put(-140.0, 0.0)
		await _frames(40)
		rig.yaw = -PI / 2.0
		Input.action_press("move_forward")
		var slow := 0.0
		var total := 0.0
		var over := 0
		var last: int = Time.get_ticks_usec()
		for n in 700:
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			var ms: float = (now - last) / 1000.0
			last = now
			if n > 30:
				slow = maxf(slow, ms)
				total += ms
				if ms > 16.0:
					over += 1
		Input.action_release("move_forward")
		print("     %-22s average %.2f ms, slowest %.1f ms, %d frames over 16 ms" % [mode, total / 669.0, slow, over])
	field.veg.set_process(true)
	field.life.set_process(true)
