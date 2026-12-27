extends Node
## The small map on the play screen and the big one behind Tab.
##
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_map.tscn -- play
##   ./godot --disable-vsync --fixed-fps 60 --path . res://tools/test_map.tscn -- play shots [size=1920x1080] [only=village,field]
##
## With "shots" (needs a window) pictures go to screens/map_*.png. Compass directions are checked by walking her: she is really
## moved north, east, south and west, and the arrow, the ways out and the signposts have to agree.

const OUT := "res://screens/"
const AREAS: Array[String] = ["village", "hollow", "field", "town", "nestwood", "grounds", "canyon", "pyre", "shore", "ashlands", "gorge"]
const INSIDE: Array[String] = ["sanctum", "forge", "aerie", "smithy"]

var fails := 0
var main: Node
var hud: Hud
var mm: Minimap
var shots := false
var tag := ""
var only: PackedStringArray = []


func check(name_: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name_ + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func shot(file: String) -> void:
	if not shots:
		return
	await frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "map_" + file + tag + ".png")
	print("  wrote screens/map_%s%s.png" % [file, tag])


func off(a: float, b: float) -> float:
	return absf(rad_to_deg(angle_difference(a, b)))


func wanted(id: String) -> bool:
	return only.is_empty() or only.has(id)


func go(id: String) -> void:
	await main.goto(id, true)
	GameState.clear_all_messages()
	hud.fade = 0.0
	await frames(3)


func know_all() -> void:
	for id: String in GameState.PLACES:
		GameState.flags["seen_" + id] = true
	for r: Array in FieldLand.REGIONS:
		GameState.flags["region_" + str(r[0])] = true


func overlaps(ms: MapScreen) -> String:
	var bad := ""
	for a in ms.label_spots.size():
		for b in range(a + 1, ms.label_spots.size()):
			if ms.label_spots[a].intersects(ms.label_spots[b]):
				bad += "%s/%s " % [ms.label_spots[a], ms.label_spots[b]]
	return bad


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a == "shots":
			shots = true
		elif a.begins_with("size="):
			var s: PackedStringArray = a.substr(5).split("x")
			get_window().size = Vector2i(int(s[0]), int(s[1]))
			tag = "_" + s[1]
		elif a.begins_with("only="):
			only = a.substr(5).split(",")
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	GameState.time_scale = 0.0
	hud = main.hud
	mm = hud.minimap
	GameState.clear_all_messages()
	if wanted("arrow"):
		await _arrow()
	await _areas()
	await _inside()
	if wanted("goal"):
		_goals()
	if wanted("hearts"):
		await _hearts()
	if wanted("hud"):
		await _corner()
	if wanted("world"):
		await _world()
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)


# ---------------------------------------------------------------- directions

func _arrow() -> void:
	await go("village")
	var p: CharacterBody3D = main.player
	p.frozen = true
	check("the small map is on by default, and on the screen in play", Settings.minimap and mm.visible)
	# yaw 0 faces +z (south); the arrow is measured clockwise from north
	for e: Array in [["north", PI, 0.0], ["east", PI * 0.5, PI * 0.5], ["south", 0.0, PI], ["west", -PI * 0.5, -PI * 0.5]]:
		p.rotation.y = e[1]
		await frames(2)
		check("facing %s, the arrow points %s" % [e[0], e[0]], off(mm.arrow, e[2]) < 1.0, "%.0f deg" % rad_to_deg(mm.arrow))
	# walk her with the stick, whichever way the camera looks, and see where the arrow and the disc say she went
	p.global_position = Vector3(3.0, main.area.height_at(3.0, 9.0) + 0.2, 9.0)
	p.frozen = false
	for yaw: float in [0.0, 1.3, PI]:
		main.rig.yaw = yaw
		await frames(4)
		var from := Vector2(p.global_position.x, p.global_position.z)
		Input.action_press("move_forward")
		for i in 34:
			await get_tree().physics_frame
		await frames(1)
		var to := Vector2(p.global_position.x, p.global_position.z)
		var went: Vector2 = to - from
		var bearing: float = atan2(went.x, -went.y)
		check("walking on the bearing %.0f, the arrow and the camera's wedge both say so" % rad_to_deg(bearing), went.length() > 1.0 and off(mm.arrow, bearing) < 14.0 and off(mm.view_dir, bearing) < 14.0, "arrow %.0f, view %.0f, %.1f m" % [rad_to_deg(mm.arrow), rad_to_deg(mm.view_dir), went.length()])
		Input.action_release("move_forward")
		await frames(20)
	p.frozen = true


## What the signposts promise from each area's middle: [area, the way out, compass bearing].
const PROMISES: Array = [["village", "hollow", 0], ["village", "field", 90], ["hollow", "village", 180], ["hollow", "sanctum", 0], ["field", "village", 270], ["field", "town", 90], ["field", "pyre", 0], ["field", "nestwood", 135],
	["field", "grounds", 315], ["field", "canyon", 45], ["field", "ashlands", 225], ["field", "shore", 180], ["town", "field", 270], ["pyre", "field", 180], ["pyre", "forge", 0], ["canyon", "field", 180], ["canyon", "aerie", 0],
	["shore", "field", 0], ["shore", "seacave", 180], ["ashlands", "field", 45], ["nestwood", "field", 315], ["nestwood", "heartwood", 135], ["grounds", "keep", 0]]


func _areas() -> void:
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true}
	GameState.flags["pyre_open"] = true
	know_all()
	for id: String in AREAS:
		if not wanted(id):
			continue
		var t0: int = Time.get_ticks_usec()
		await main.goto(id, true)
		var load_ms: float = (Time.get_ticks_usec() - t0) / 1000.0
		GameState.clear_all_messages()
		hud.fade = 0.0
		var chart: AreaChart = mm.chart
		check("%s: has a chart of its own" % id, chart != null)
		if chart == null:
			continue
		var n := 0
		while not chart.ready_ and n < 3000:
			await get_tree().process_frame
			n += 1
		check("%s: drawn without holding anything up" % id, chart.ready_ and chart.worst_us < 60000, "%d frames, %.0f ms in all, worst frame %.1f ms (the area itself took %.0f ms); %d solids, %d trees, %d people" % [n, chart.spent_us / 1000.0, chart.worst_us / 1000.0, load_ms, chart.solids.size(), chart.trees.size(), chart.folk.size()])
		# north is -z here too: every exit lies where the signposts say, and the disc puts it there
		var bad := ""
		for e: Array in PROMISES:
			if e[0] != id:
				continue
			var at: Vector2 = GoalFinder.LINKS[id][e[1]]
			mm._here = Vector2.ZERO
			var d: Vector2 = mm.to_disc(at)
			if off(atan2(d.x, -d.y), deg_to_rad(e[2])) > 32.0:
				bad += "%s is at %.0f, not %d; " % [e[1], rad_to_deg(atan2(d.x, -d.y)), e[2]]
		check("%s: its ways out lie where the signposts say" % id, bad == "", bad)
		# and the doors on the chart are where the area really has them
		var real: Array = []
		if "_exits" in main.area:
			for x: Array in main.area.get("_exits"):
				real.append([Vector2((x[0] as Vector3).x, (x[0] as Vector3).z), x[2]])
		if "_ways" in main.area:
			for x: Array in main.area.get("_ways"):
				real.append([Vector2((x[0] as Vector3).x, (x[0] as Vector3).z), x[2]])
		bad = ""
		for x: Array in real:
			if not (GoalFinder.LINKS[id] as Dictionary).has(x[1]):
				bad += "no mark for %s; " % x[1]
			elif (GoalFinder.LINKS[id][x[1]] as Vector2).distance_to(x[0]) > 14.0 and not real.any(func(y: Array) -> bool: return y[1] == x[1] and (GoalFinder.LINKS[id][x[1]] as Vector2).distance_to(y[0]) < 14.0):
				bad += "%s is at %s, marked at %s; " % [x[1], x[0], GoalFinder.LINKS[id][x[1]]]
		check("%s: every way out is marked where it is" % id, bad == "", bad)
		await frames(4)
		await shot("mini_" + id)
		if shots:
			hud.toggle_map()
			await frames(4)
			hud.map_screen.toggle_close()
			await frames(4)
			await shot("near_" + id)
			check("%s: no two names overlap on its close-up" % id, overlaps(hud.map_screen) == "", overlaps(hud.map_screen))
			hud.toggle_map()


func _inside() -> void:
	for id: String in INSIDE:
		if not wanted(id):
			continue
		await go(id)
		main.player.frozen = false
		for i in 200:
			await get_tree().physics_frame
		await frames(30)
		check("%s: the room she stands in is on the small map" % id, mm.rooms != null and mm.rooms.count > 20 and mm.rooms.has_seen(main.player.global_position.x, main.player.global_position.z, main.player.global_position.y), "%d squares" % (mm.rooms.count if mm.rooms else 0))
		var before: int = mm.rooms.count
		await shot("mini_" + id)
		if id == "sanctum":
			check("sanctum: the far rooms are not", before < 1500, str(before))
			mm._keep()
			await go("hollow")
			await go("sanctum")
			check("sanctum: what she has seen is remembered when she comes back", mm.rooms.count >= before, "%d of %d" % [mm.rooms.count, before])
			var s: String = JSON.stringify(GameState.flags)
			check("sanctum: and is small enough to keep in the save", s.length() < 60000, "%d letters" % s.length())
		if shots and id != "smithy":
			hud.toggle_map()
			await frames(6)
			await shot("near_" + id)
			check("%s: the map opens on the rooms seen" % id, hud.map_screen.close)
			hud.toggle_map()


# ---------------------------------------------------------------- the goal

func _goals() -> void:
	var kept: Array = [GameState.items, GameState.objective, GameState.flags]
	GameState.items = {}
	GameState.flags = {}
	check("a new game: no flame on the map, she has to look around", GoalFinder.step().is_empty() and GoalFinder.heading("village") == GoalFinder.NOWHERE)
	GameState.flags["barrow_hint"] = true
	GameState.flags["told_arms"] = true
	check("...nor once she has read the stone and been told at the gate", GoalFinder.heading("village") == GoalFinder.NOWHERE)
	GameState.items = kept[0]
	GameState.objective = kept[1]
	GameState.flags = kept[2]
	GameState.new_game()
	var g := GameState
	var want: Array = []
	# (a place is only marked once she has found it: each is found here just before it is asked for)
	want.append([GoalFinder.step().size(), 0])
	g.items["emberblade"] = true
	g.items["wingshield"] = true
	want.append([GoalFinder.step().size(), 0])
	g.flags["seen_sanctum"] = true
	want.append([GoalFinder.next_area("village", GoalFinder.step()[0]), "hollow"])
	want.append([GoalFinder.heading("village").y < -50.0, true])                    # north
	want.append([GoalFinder.heading("hollow").y < -30.0, true])                     # north again
	g.items["phoenix_plume"] = true
	want.append([GoalFinder.step().size(), 0])                                       # nobody has shown her the lake
	g.flags["seen_field"] = true
	g.flags["seen_mirrormere"] = true
	want.append([GoalFinder.next_area("hollow", GoalFinder.step()[0]), "village"])
	want.append([GoalFinder.next_area("village", GoalFinder.step()[0]), "field"])   # east, over the bridge
	want.append([GoalFinder.heading("field").y > 300.0, true])                      # the island
	g.items["wand"] = true
	want.append([GoalFinder.step().size(), 0])
	g.flags["seen_pyre_pass"] = true
	want.append([GoalFinder.heading("field").y < -300.0, true])                     # the pass
	g.flags["pyre_open"] = true
	g.items["ashform"] = true
	want.append([GoalFinder.step().size(), 0])
	g.flags["seen_nestwood"] = true
	want.append([GoalFinder.heading("field").x > 300.0 and GoalFinder.heading("field").y > 300.0, true])      # Nestwood, south-east
	g.flags["burnt_nestwood_gate"] = true
	g.flags["nw_road_down"] = true
	g.flags["heartwood_done"] = true
	want.append([GoalFinder.step().size(), 0])
	g.flags["seen_burnt_keep"] = true
	want.append([GoalFinder.heading("field").x < -200.0 and GoalFinder.heading("field").y < -200.0, true])    # the keep, north-west
	g.flags["kg_watch"] = 4
	g.flags["keep_done"] = true
	want.append([GoalFinder.step().size(), 0])
	g.flags["seen_canyon"] = true
	want.append([GoalFinder.heading("field").x > 200.0 and GoalFinder.heading("field").y < -300.0, true])     # the canyon, north-east
	g.flags["aerie_done"] = true
	want.append([GoalFinder.step().size(), 0])
	g.flags["seen_sunreach"] = true
	want.append([GoalFinder.next_area("field", GoalFinder.step()[0]), "town"])
	g.flags["understair_done"] = true
	want.append([GoalFinder.next_area("field", GoalFinder.step()[0]), "village"])
	g.flags["game_done"] = true
	want.append([GoalFinder.step().size(), 0])
	var bad := ""
	for i in want.size():
		if want[i][0] != want[i][1]:
			bad += "step %d: %s, not %s; " % [i, want[i][0], want[i][1]]
	check("the goal's flame follows the story from end to end", bad == "", bad)


func _hearts() -> void:
	await go("village")
	GameState.max_hearts = 5
	var whole: float = 0.0
	var last := 1e9
	var ok := true
	for q in [3, 2, 1]:
		var a := 0.0
		for p: PackedVector2Array in Geometry2D.intersect_polygons(HeartArt.shape(Vector2.ZERO, 16.0), HeartArt._cut(Vector2.ZERO, 16.0, q)):
			for i in p.size():
				a += p[i].cross(p[(i + 1) % p.size()]) * 0.5
		ok = ok and absf(a) < last and absf(a) > 10.0
		last = absf(a)
		whole += absf(a)
	check("a heart with a quarter gone is smaller each time", ok)
	for c in 4:
		GameState.hearts = 3
		GameState.chips = c
		GameState.changed.emit()
		await frames(8)
		await shot("hearts_%d" % c)
	GameState.chips = 0


## Nothing else on the play screen is written where the small map is.
func _corner() -> void:
	var font: Font = ThemeDB.fallback_font
	var disc: Rect2 = mm.covers()
	var w: float = hud.size.x
	var h: float = hud.size.y
	var bad := ""
	for pad: bool in [false, true]:
		GameState.pad_active = pad
		var lines: Array[String] = []
		for t: Array in Hud.TIPS:
			lines.append(str(t[1]))
		for k: String in Hud.ITEM_TIPS:
			lines.append(str(Hud.ITEM_TIPS[k][0]))
		for t: String in lines:
			var tw: float = font.get_string_size(GameState.keys_text(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			if Rect2(28.0, h - 76.0, tw + 64.0, 42.0).intersects(disc):
				bad += "tip '%s'; " % t.left(30)
	GameState.pad_active = false
	if Rect2(w * 0.5 - 424, h - 400, 848, 354).intersects(disc):
		bad += "the message box; "
	if Rect2(w - 486.0, 20.0, 480.0, 130.0).intersects(disc):
		bad += "the goal; "
	check("nothing else is written over the small map", bad == "", bad)
	var t0: int = Time.get_ticks_usec()
	for i in 200:
		mm._process(0.0)
	print("      the small map costs %.2f ms a frame to keep up" % ((Time.get_ticks_usec() - t0) / 200000.0))
	if shots:
		await go("field")
		while not mm.chart.ready_:
			await get_tree().process_frame
		for on: bool in [true, false, true, false]:
			Settings.minimap = on
			await frames(30)
			var t1: int = Time.get_ticks_usec()
			await frames(240)
			print("      field, small map %s: %.2f ms a frame" % ["on" if on else "off", (Time.get_ticks_usec() - t1) / 240000.0])
		Settings.minimap = true


# ---------------------------------------------------------------- the big map

func _world() -> void:
	GameState.new_game()
	await go("village")
	var ms: MapScreen = hud.map_screen
	GameState.flags["seen_roost"] = true
	GameState.set_objective("Look around Hearthvale")
	var t0: int = Time.get_ticks_msec()
	hud.toggle_map()
	await frames(2)
	print("      first opening %d ms (land %d ms, pen work %.0f ms)" % [Time.get_ticks_msec() - t0, MapLand.build_ms, ms._ink.ms])
	await frames(6)
	check("a new game's map names home and leaves the rest in cloud", ms.shown.has("HEARTHVALE") and not ms.shown.has("SUNREACH") and MapLand.open(0) and not MapLand.open(1), str(ms.shown))
	await shot("world_new")
	hud.toggle_map()
	Chapters.begin(5)
	GameState.set_quest("fish", 1)
	GameState.set_quest("herd", 2)
	GameState.set_quest("parcel", 1)
	for id: String in ["hearthvale", "northvale", "sunreach", "nestwood"]:
		GameState.flags["seen_" + id] = true
	await go("field")
	main.player.global_position = Vector3(-60, FieldLand.height(-60, -8) + 0.3, -8)
	await frames(10)
	hud.toggle_map()
	await frames(8)
	check("half-way through: her mark is in the field and the goal at the keep", ms.shown.has("SUNREACH FIELD"), str(ms.shown.size()))
	await shot("world_half")
	hud.toggle_map()
	know_all()
	for i in GoalFinder.DUNGEONS.size():
		(Minimap._book()["been"] as Dictionary)[GoalFinder.DUNGEONS[i][0]] = true
		if i < 5:
			GameState.flags[GoalFinder.DUNGEONS[i][3]] = true
	for s: Array in WorldFinds.SITES:
		if s[0] != "needle":
			GameState.flags["find_" + str(s[0])] = true
	for id: String in ["wand", "ashform", "egg", "rekindle", "updraft", "breath"]:
		GameState.items[id] = true
	hud.toggle_map()
	await frames(8)
	var gone := ""
	for e: Array in MapScreen.NAMES:
		if int(e[1]) != 2 and not (ms.shown.has(str(GameState.PLACES[e[0]]["title"])) or ms.shown.has(str(GameState.PLACES[e[0]]["title"]).to_upper())):
			gone += str(e[0]) + " "
	check("everything found: every country, water and place of note is named at once", gone == "", gone)
	var all := ""
	for id: String in GameState.PLACES:
		if not MapScreen.NAMES.any(func(e: Array) -> bool: return e[0] == id):
			all += id + " "
	check("every place in GameState.PLACES has a spot on the sheet", all == "", all)
	check("all eight dungeons have a seal", MapScreen.SEALS.size() == 8 and MapScreen.SEALS.all(func(d: Array) -> bool: return ms.knows(d[0])))
	check("no two names are written over each other", overlaps(ms) == "", overlaps(ms))
	await shot("world_all")
	# closer: every small name is written somewhere
	var small := {}
	for v: Array in [["sunreach", Vector2(192, 0)], ["keep", Vector2(-95, -95)], ["canyon", Vector2(85, -130)], ["gorge", Vector2(-205, 0)], ["ash", Vector2(-212, 133)], ["shore", Vector2(40, 205)], ["pyre", Vector2(0, -170)], ["wood", Vector2(150, 160)]]:
		ms.zoom = 3.4
		ms.middle = v[1]
		await frames(20)
		for t: String in ms.shown:
			small[t] = true
		check("close to the %s: no two names overlap" % v[0], overlaps(ms) == "", overlaps(ms))
		await shot("world_" + str(v[0]))
	gone = ""
	for e: Array in MapScreen.NAMES:
		if int(e[1]) == 2 and not small.has(str(GameState.PLACES[e[0]]["title"])):
			gone += str(e[0]) + " "
	check("looking closer, every small place is named too", gone == "", gone)
	# keys and pad
	ms.zoom = 1.0
	await frames(3)
	Input.action_press("cam_up")
	await frames(20)
	Input.action_release("cam_up")
	check("the right stick looks closer", ms.zoom > 1.2, "%.2f" % ms.zoom)
	var m0: Vector2 = ms.middle
	Input.action_press("move_right")
	await frames(10)
	Input.action_release("move_right")
	check("the left stick and the arrows move about", ms.middle.x > m0.x + 5.0)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = get_viewport().get_final_transform() * Vector2(300, 300)
	var z0: float = ms.zoom
	Input.parse_input_event(wheel)
	await frames(3)
	check("the wheel looks further off", ms.zoom < z0, "%.2f to %.2f" % [z0, ms.zoom])
	var n := 0
	while not mm.chart.ready_ and n < 2000:      # (the chart waits while the game is paused)
		hud.toggle_map()
		await frames(30)
		hud.toggle_map()
		n += 30
	for pad: bool in [false, true]:
		var was: bool = ms.close
		var ev: InputEvent
		if pad:
			ev = InputEventJoypadButton.new()
			(ev as InputEventJoypadButton).button_index = JOY_BUTTON_Y
		else:
			ev = InputEventKey.new()
			(ev as InputEventKey).physical_keycode = KEY_E
		ev.set("pressed", true)
		Input.parse_input_event(ev)
		await frames(3)
		ev = ev.duplicate()
		ev.set("pressed", false)
		Input.parse_input_event(ev)
		await frames(3)
		check("%s turns to the close-up and back" % ("Y" if pad else "E"), ms.close != was)
	hud.toggle_map()
	Settings.minimap = false
	await frames(3)
	check("switched off in the options, the small map goes", not mm.visible)
	Settings.minimap = true
	await frames(3)
	check("...and comes back", mm.visible)
