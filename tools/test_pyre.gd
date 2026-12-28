extends Node
## Mount Pyre, Cinderford and Number Two, with real inputs.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_pyre.tscn -- play [parts]
## Parts (independent, may run side by side): build climb gate water errands shop secrets ways pinch warm mine boss keep; "fps" needs a window
## "peek [hour=22] [warm] [flags=a,b] [mine] eye=x,y,z,tx,ty,tz ..." (no --headless) takes pictures from anywhere: screens/pyre_peek_<n>.png
## "shots [names]" (no --headless) takes the review pictures: screens/pyre_<name>.png

const L := preload("res://scripts/world/pyre_land.gd")

var fails := 0
var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var g: MountPyre
var mine: PyreMine
var went: Array[String] = []


func check(name_: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name_ + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func _frames(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func goto(target: String) -> void:
	went.append(target)


## Puts an area in place the way main.goto would.
func _place(a: Node3D, name_: String, prev: String) -> void:
	for act: String in ["move_forward", "jump", "block", "flare", "interact"]:
		Input.action_release(act)
	while main._busy:
		await get_tree().process_frame
	main.area = null
	for c in main.get_children():
		if c is Outdoor or c is Dungeon or c is Interior:
			main.remove_child(c)
			c.free()
	a.name = "Area"
	main.area = a
	main.area_name = name_
	main.add_child(a)
	var s: Array = a.spawn_for(prev)
	ember.global_position = s[0]
	ember.rotation.y = s[1]
	ember.velocity = Vector3.ZERO
	ember.frozen = false
	rig.global_position = ember.global_position + Vector3(0, 1.35, 0)
	rig.yaw = float(s[1]) + PI
	main._apply_mood(a.mood)
	if a.mood != "dungeon":
		main._apply_time()
		GameState.area = name_
	went.clear()
	await _frames(12)


func _enter(prev: String = "") -> void:
	g = MountPyre.new()
	mine = null
	await _place(g, "pyre", prev)


func _enter_mine() -> void:
	mine = PyreMine.new()
	g = null
	await _place(mine, "mine", "pyre")


func _fresh(all: bool = false) -> void:
	for k: String in GameState.flags.keys():
		if k.begins_with("py_") or k.begins_with("cache_py") or k in ["freed_pyre_crater", "q_bath", "q_tally", "dng_mine", "forge_boss", "seen_cinderford", "earwig"]:
			GameState.flags.erase(k)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true}
	if all:
		for i: String in ["ashform", "egg", "rekindle", "updraft"]:
			GameState.items[i] = true
	GameState.max_hearts = 5
	GameState.shards = 0
	GameState.sunstones = 0
	GameState.heal_full()
	GameState.clear_all_messages()


func _put(p: Vector3, yaw: float = INF) -> void:
	Input.action_release("move_forward")
	GameState.clear_all_messages()
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	if yaw != INF:
		ember.rotation.y = yaw
		rig.yaw = yaw + PI
	await _frames(15)


func _spot(id: String) -> void:
	var e: Array = (g.spots if g != null else {})[id]
	await _put((e[0] as Vector3) + Vector3(0, 0.15, 0), e[1])


func _flat(at: Vector3) -> float:
	return Vector2(at.x - ember.global_position.x, at.z - ember.global_position.z).length()


func _toward(at: Vector3, k: int, near: float = 0.7) -> float:
	Input.action_press("move_forward")
	for i in k:
		var d: Vector3 = at - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		if GameState.message_text != "":
			GameState.clear_message()
		if _flat(at) < near:
			break
	Input.action_release("move_forward")
	return _flat(at)


func _press(a: String, hold: int = 3) -> void:
	Input.action_press(a)
	await _frames(hold)
	Input.action_release(a)
	await _frames(3)


func _use(want: String) -> bool:
	await _frames(4)
	if not GameState.prompt_text.contains(want):
		print("     wanted '%s', offered '%s' at %s" % [want, GameState.prompt_text, ember.global_position])
		return false
	await _press("interact")
	return true


func _leave_shop() -> void:
	if ShopMenu.is_open():
		ShopMenu.current.leave()
	await _frames(60)


func _read() -> String:
	var all := ""
	for i in 60:
		if GameState.message_text == "":
			break
		all += GameState.message_text + "\n"
		GameState.clear_message()
		await _frames(1)
	await _frames(16)
	return all


func _face(at: Vector3) -> void:
	var d: Vector3 = at - ember.global_position
	ember.rotation.y = atan2(d.x, d.z)
	rig.yaw = ember.rotation.y + PI
	await _frames(3)


## A bolt from the wand, toward something.
func _bolt(at: Vector3) -> void:
	await _face(at)
	await _press("flare", 3)
	await _frames(45)


func _burst() -> void:
	await _press("flare", 34)
	await _frames(40)


func _glide(to: Vector3, run_up: int = 6, k: int = 1500) -> void:
	var d: Vector3 = to - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)
	Input.action_press("move_forward")
	await _frames(run_up)
	Input.action_press("jump")
	for i in k:
		d = to - ember.global_position
		if Vector2(d.x, d.z).length() > 0.8:
			rig.yaw = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		await get_tree().physics_frame
		if i > 25 and ember.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(10)


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	add_to_group("main")
	await _frames(40)
	ember = main.player
	rig = main.rig
	GameState.save_path = "user://test_pyre_%d.json" % OS.get_process_id()
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	WorldLife.weather = "clear"
	WorldLife.weather_left = 9999.0
	_fresh()
	await _frames(5)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("peek"):
		await _peek(args)
	elif args.has("shots"):
		await _shots(Array(args))
	else:
		var parts: Dictionary = {"build": _build, "climb": _climb, "gate": _gate, "water": _water, "errands": _errands, "shop": _shop, "secrets": _secrets, "ways": _ways, "pinch": _pinch, "warm": _warm, "rest": _rest, "why": _why, "mine": _mine, "boss": _boss, "keep": _keep, "link": _link, "fps": _fps}
		var asked: Array = Array(args).filter(func(x: String) -> bool: return parts.has(x))
		for part: String in (parts.keys().filter(func(k: String) -> bool: return k != "fps" and k != "why") if asked.is_empty() else asked):
			_fresh()
			await (parts[part] as Callable).call()
		print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	get_tree().quit(mini(fails, 1))


func _peek(args: PackedStringArray) -> void:
	var eyes: Array = []
	var tag := "peek"
	for a in args:
		if a.begins_with("eye="):
			eyes.append(a.substr(4).split_floats(","))
		elif a.begins_with("hour="):
			GameState.set_time(float(a.substr(5)))
		elif a.begins_with("tag="):
			tag = a.substr(4)
		elif a.begins_with("flags="):
			for f in a.substr(6).split(","):
				if f.contains(":"):
					GameState.flags[f.get_slice(":", 0)] = int(f.get_slice(":", 1))
				else:
					GameState.flags[f] = true
	GameState.flags["py_arrived"] = true
	if args.has("warm"):
		_fresh(true)
		GameState.flags["py_after"] = true
	if args.has("mine"):
		await _enter_mine()
	else:
		await _enter()
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 3000.0
	add_child(cam)
	for n in eyes.size():
		var e: PackedFloat64Array = eyes[n]
		var at := Vector3(e[0], e[1], e[2])
		if e.size() > 6 and g != null:                 # heights above the ground instead
			at.y += L.height(at.x, at.z)
		var to := Vector3(e[3], e[4], e[5])
		if e.size() > 6 and g != null:
			to.y += L.height(to.x, to.z)
		main.player.global_position = at
		main.player.frozen = true
		main.player.visible = false
		cam.look_at_from_position(at, to)
		cam.make_current()
		for i in 30:
			main.player.global_position = at
			main.player.velocity = Vector3.ZERO
			GameState.clear_all_messages()
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screens/pyre_%s_%d.png" % [tag, n])
	print("peeked: %d" % eyes.size())


func _build() -> void:
	var t: int = Time.get_ticks_msec()
	var w := MountPyre.new()
	print("     built in %d ms, %d children" % [Time.get_ticks_msec() - t, w.get_child_count()])
	w.free()
	t = Time.get_ticks_msec()
	await _enter("field")
	print("     second time %d ms" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	await _enter_mine()
	print("     the mine %d ms" % (Time.get_ticks_msec() - t))


func _fps() -> void:
	await _enter()
	for e: Array in [["the foot", L.ground(7, 108)], ["the square", L.ground(4, 12)], ["the shelf", L.ground(-40, -20)], ["the high road", L.ground(30, -36)], ["the court", L.ground(0, -92)]]:
		await _put((e[1] as Vector3) + Vector3(0, 0.4, 0))
		var t: int = Time.get_ticks_usec()
		for i in 240:
			rig.yaw += TAU / 240.0
			await get_tree().process_frame
		print("     %-14s %.0f frames a second, turning a full circle; %d draw calls" % [e[0], 240e6 / (Time.get_ticks_usec() - t), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


# ---------------------------------------------------------------- the lower road

func _climb() -> void:
	await _enter("field")
	var s: Array = g.spawn_for("field")
	check("she arrives on the ground at the foot", ember.is_on_floor() and ember.global_position.distance_to(s[0]) < 1.0)
	check("the welcome is said once", (await _read()).contains("volcano") and GameState.flag("py_arrived"))
	check("the errand points at the town", GameState.objective.contains("Cinderford"), GameState.objective)
	var n: float = L.line_length(0)
	var at := 12.0
	var stuck := 0
	var t0: int = Engine.get_physics_frames()
	while at < n:
		var p: Vector3 = L.on_line(0, at)[0]
		if await _toward(p, 240, 1.4) > 1.6:
			stuck += 1
			print("     held up %.0f m along, at %s" % [at, ember.global_position])
			await _put(p + Vector3(0, 0.3, 0))
		at += 5.0
	check("she can walk the road from the foot to the town", stuck == 0 and ember.global_position.y > 35.0, "y %.1f, %.0f s, %.0f m" % [ember.global_position.y, (Engine.get_physics_frames() - t0) / 60.0, n])
	await _toward(L.ground(6, 9), 700, 1.5)
	await _frames(40)
	check("the town is named as she walks in", GameState.flag("seen_cinderford"))
	await _read()
	await _put(L.ground(8.0, 116.0) + Vector3(0, 0.3, 0), 0.0)
	went.clear()
	await _toward(Vector3(8, 0, 127), 200, 0.5)
	check("and she can go back down to the field", went.has("field"))
	while main._busy:
		await get_tree().process_frame


# ---------------------------------------------------------------- nobody gets up the Step before the lift goes

## Every spot she could get to on foot from `from`, by the shape of the ground alone (walls and houses are ignored, which
## is generous). A slope of more than 50 degrees stops her, unless it is a step she can jump.
func _reach(from: Vector2) -> Dictionary:
	var cell := 0.8
	var seen: Dictionary = {}
	var start := Vector2i(int(round(from.x / cell)), int(round(from.y / cell)))
	var queue: Array[Vector2i] = [start]
	seen[start] = true
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		var h: float = L.height(c.x * cell, c.y * cell)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if seen.has(q) or absf(q.x * cell) > 122.0 or absf(q.y * cell) > 122.0:
				continue
			var h2: float = L.height(q.x * cell, q.y * cell)
			var up: float = h2 - h
			var beyond: float = L.height((q.x + d.x) * cell, (q.y + d.y) * cell) - h2
			if up < cell * 1.19 or (up < 1.25 and absf(beyond) < cell * 1.19):
				seen[q] = true
				queue.append(q)
	return seen


func _gate() -> void:
	await _enter()
	await _read()
	var seen: Dictionary = _reach(Vector2(0, 10))
	var top := -99.0
	var where := Vector2.ZERO
	for q: Vector2i in seen:
		var p := Vector2(q) * 0.8
		var h: float = L.height(p.x, p.y)
		if h > top and L.beyond(p.x, p.y) < 0.0:
			top = h
			where = p
	check("by the shape of the land, nothing over the Step can be walked to from the town", top < 54.0, "highest %.1f at %s; %d spots" % [top, where, seen.size()])
	check("...but the tarn can", seen.has(Vector2i(int(-79.8 / 0.8), int(-28.0 / 0.8))) or seen.has(Vector2i(-99, -34)))
	var low: Dictionary = _reach(Vector2(8, 108))
	check("the town can be walked to from the foot", low.has(Vector2i(0, 12)))
	# and with real feet, all along it
	var best := -99.0
	var spot := 0.0
	var x := -56.0
	while x < 96.0:
		for from_shelf: bool in ([false, true] if x < -26.0 else [false]):
			var z: float = -18.8 if from_shelf else -10.5
			await _put(L.ground(x, z) + Vector3(0, 0.3, 0), PI)
			Input.action_press("move_forward")
			for i in 110:
				rig.yaw = 0.0
				if i % 22 == 0:
					Input.action_press("jump")
				elif i % 22 == 6:
					Input.action_release("jump")
				await get_tree().physics_frame
				if ember.global_position.y > best and ember.is_on_floor():
					best = ember.global_position.y
					spot = x
			Input.action_release("move_forward")
			Input.action_release("jump")
		x += 6.0
	check("running and jumping at the cliff gets her nowhere", best < 54.0, "highest %.1f at x %.0f" % [best, spot])


# ---------------------------------------------------------------- the main thread

func _wait_for(what: Callable, k: int) -> bool:
	for i in k:
		if what.call():
			return true
		await get_tree().physics_frame
	return false


func _water() -> void:
	await _enter()
	await _read()
	var w: PyreWater = g.water_
	await _put(L.ground(1.4, -4.8) + Vector3(0, 0.2, 0), PI)
	check("the banksman can be spoken to", await _use("Talk"))
	var said: String = await _read()
	check("...and says what is the matter", said.contains("on water") and GameState.flag("py_met"))
	check("the errand says where to begin", GameState.objective.contains("water"), GameState.objective)
	await _spot("lift")
	check("the lift has a lever", await _use("lever"))
	await _read()
	await _frames(60)
	check("which does nothing yet", w.car_y < 37.0)
	# up the goat path on foot
	await _put(L.ground(-56, 11) + Vector3(0, 0.3, 0))
	for p: Vector3 in L.smooth(L.GOAT, 5.0).slice(0, 9):
		await _toward(p, 300, 1.2)
	check("the goat path goes up to the shelf", ember.global_position.y > 42.0, str(ember.global_position))
	await _spot("gate")
	await _toward(L.ground(-80.6, -26.6), 90, 0.9)
	await _face(PyreWater.FLOOR[0])
	print("     at the gate: %s, offered '%s'" % [ember.global_position, GameState.prompt_text])
	await _burst()
	check("fire frees the tarn's gate", GameState.flag("py_gate"))
	await _read()
	check("the water gets to the first divide and goes down to the baths", await _wait_for(func() -> bool: return w.strips["side1"].full(), 1200))
	check("...and somebody minds", (await _read()).contains("COLD"))
	check("it goes no further by itself", not w.strips["m2"].wet(2.0))
	await _spot("board1")
	check("the board can be turned", await _use("board"))
	check("then it runs on to the second, and into the yard", await _wait_for(func() -> bool: return w.strips["side2"].full(), 900))
	check("...and stops going to the baths", not w.strips["side1"].full())
	check("Rhoda minds too", (await _read()).contains("SHEETS"))
	await _spot("board2")
	await _use("board")
	check("then it falls out at the gap", await _wait_for(func() -> bool: return w.strips["spill"].full(), 900))
	await _read()
	check("the errand is to find O.P.", GameState.objective.contains("missing"), GameState.objective)
	await _spot("gap")
	await _use("gap")
	await _read()
	check("she cannot mend it with nothing", int(GameState.flags.get("py_trough", 0)) == 0)
	# turning a board back does what it says
	await _spot("board1")
	await _use("board")
	check("a board turned back sends it to the baths again", await _wait_for(func() -> bool: return w.strips["side1"].full() and not w.strips["m2"].full(), 900))
	await _use("board")
	await _read()
	await _put((g.spots["otho"][0] as Vector3) + Vector3(-0.4, 0.2, 1.5), PI)
	await _use("Talk")
	said = await _read()
	check("Otho gives up his leeks", int(GameState.flags.get("py_trough", 0)) == 1 and said.contains("LAUNDER"))
	await _spot("gap")
	check("the gap can be filled", await _use("Fit"))
	await _read()
	check("...and is", int(GameState.flags.get("py_trough", 0)) == 2)
	check("then it runs to the spout and stops", await _wait_for(func() -> bool: return w.strips["m4"].full(), 1200))
	await _read()
	check("not on to the wheel", not w.strips["over"].full())
	# along inside the launder to the ice
	await _put(PyreWater.FLOOR[7] + Vector3(0, 0.4, 0), 0.6)
	await _toward(PyreWater.FLOOR[8], 200, 0.6)
	await _toward(PyreWater.FLOOR[9], 200, 0.6)
	check("she can walk along in the launder", ember.global_position.y > 45.6 and not ember.swimming, str(ember.global_position))
	await _bolt(PyreWater.FLOOR[10] + Vector3(-0.25, 0.2, 0))
	check("a bolt melts the spout", GameState.flag("py_ice0"))
	await _spot("wheel")
	await _toward(Vector3(-17.6, 36, -10.6), 120, 0.8)
	await _burst()
	check("a burst melts the ice on the near side of the wheel", GameState.flag("py_ice1"), str(ember.global_position))
	await _frames(130)
	await _put(L.ground(-8.6, -10.2) + Vector3(0, 0.3, 0), PI)
	await _face(Vector3(-11.1, 36.6, -12.5))
	await _bolt(Vector3(-11.1, 36.6, -12.5))
	if not GameState.flag("py_ice2"):
		await _burst()
	check("and the far side", GameState.flag("py_ice2"))
	check("the wheel goes round", await _wait_for(func() -> bool: return GameState.flag("py_wheel"), 900))
	said = await _read()
	check("...and everybody hears it", said.contains("GOES"))
	await _frames(300)
	check("it is really turning", w.turning > 0.8)
	# the lift
	await _spot("lift_foot")
	await _toward(Vector3(-4, 0, -13.0), 160, 0.5)
	check("she can walk on to the lift", absf(ember.global_position.y - w.car_y) < 0.3 and ember.is_on_floor(), str(ember.global_position))
	await _toward(Vector3(-3.6, 0, -13.2), 60, 0.3)
	check("the lever works", await _use("lever"))
	var lost := 0.0
	for i in 900:
		await get_tree().physics_frame
		lost = maxf(lost, absf(ember.global_position.y - w.car_y))
		if absf(w.car_y - PyreWater.LIFT_HIGH) < 0.01:
			break
	check("it carries her up the Step", ember.global_position.y > 55.8 and lost < 0.5, "y %.1f, never more than %.2f off the floor of it" % [ember.global_position.y, lost])
	await _toward(Vector3(-4, 56, -20.0), 200, 0.6)
	await _toward(L.ground(-2, -26), 200, 0.8)
	check("and she can walk off at the top, on to the high road", ember.is_on_floor() and ember.global_position.z < -24.5, str(ember.global_position))
	await _put(L.ground(-1.6, -22.2) + Vector3(0, 0.4, 0), 0.0)
	w.car_to = PyreWater.LIFT_LOW
	await _frames(700)
	check("the lift can be called from above", await _use("Ring"))
	await _frames(700)
	check("...and comes", w.car_y > 56.0)
	await _put(L.ground(-3.6, -13.0) + Vector3(0, 0.2, 0))
	w.car_to = PyreWater.LIFT_LOW
	await _frames(800)
	check("it does not come down on her head", w.car_y - ember.global_position.y > 2.3 and ember.global_position.y > 35.8, "%.1f over %.1f" % [w.car_y, ember.global_position.y])
	await _put(L.ground(-2, -26) + Vector3(0, 0.3, 0))
	# the high road, waiting for the vents and the rocks
	GameState.heal_full()
	var hurt0: int = GameState.hearts
	var n: float = L.line_length(2)
	var at := 6.0
	var held := 0
	while at < n - 4.0:
		var p: Vector3 = L.on_line(2, at)[0]
		for i in 400:
			var clear := true
			for v in g.road.vents:
				if v.global_position.distance_to(p) < 3.4 and v.until() < 1.6:
					clear = false
			for f: PyreVent.Falls in g.road.falls:
				if f.land.distance_to(p) < 4.5 and f.state != "rest":
					clear = false
			if clear:
				break
			await get_tree().physics_frame
		var aside: float = 0.0
		for v2 in g.road.vents:
			if v2.global_position.distance_to(p) < 3.0:
				var way: Vector3 = L.on_line(2, at)[1]
				var side := Vector3(-way.z, 0, way.x)
				aside = -signf((v2.global_position - p).dot(side) + 0.01) * 1.9
				p += side * aside
		if await _toward(p, 200, 1.2) > 1.4:
			held += 1
			print("     held up %.0f m along the high road at %s" % [at, ember.global_position])
			await _put(p + Vector3(0, 0.3, 0))
		at += 4.0
	check("the high road can be walked to the court, listening for the vents", held == 0 and ember.global_position.y > 83.0, "hearts %d of %d, at %s" % [GameState.hearts, hurt0, ember.global_position])
	check("...without being hurt", GameState.hearts == hurt0)
	await _put(L.ground(0, -96) + Vector3(0, 0.3, 0), PI)
	await _frames(40)
	await _read()
	check("something has been said at the door, and the errand is to go in", GameState.flag("py_door") and GameState.objective.contains("inside"))
	await _spot("door")
	went.clear()
	check("the Forge's door opens", await _use("Forge"))
	for i in 300:                      # (the doors are seen to open first)
		await get_tree().physics_frame
		if went.has("forge"):
			break
	check("...and leads to the Forge", went.has("forge"))
	while main._busy:
		await get_tree().process_frame


# ---------------------------------------------------------------- vents and rocks, and the hat

func _shop() -> void:
	await _enter()
	await _read()
	await _spot("hat")
	check("the counter offers the shop", await _use("Cuthbert sells"))
	await _frames(2)
	check("she cannot have the hat for nothing", ShopMenu.current.selected_id() == "hat" and not ShopMenu.current.buy() and ShopMenu.current.said.contains("60") and not GameState.flag("py_hat"))
	await _leave_shop()
	var f: PyreVent.Falls = g.road.falls[1]
	var hit := func() -> int:
		GameState.heal_full()
		var was: int = GameState.hearts
		await _put(f.land + Vector3(0, 0.2, 0))
		ember._invuln = 0.0
		await _wait_for(func() -> bool: return f.state == "warn", 600)
		await _wait_for(func() -> bool: return f.state == "away", 600)
		await _frames(20)
		return was - GameState.hearts
	check("a falling rock hurts", await hit.call() == 1)
	var dodge: int = GameState.hearts
	await _put(f.land + Vector3(0, 0.2, 0))
	await _frames(90)
	await _wait_for(func() -> bool: return f.state == "warn" and f._t < 0.1, 900)
	await _frames(24)
	var way: Vector3 = L.on_line(2, 150.0)[1]
	await _toward(f.land + way * 5.0, 90, 0.5)
	await _frames(60)
	check("she can get out from under it in the time it gives her", GameState.hearts >= dodge)
	GameState.sunstones = 200
	await _spot("hat")
	await _use("Cuthbert sells")
	await _frames(2)
	ShopMenu.current.buy()
	await _frames(60)
	await _read()
	check("sixty sunstones buy it", GameState.flag("py_hat") and GameState.sunstones == 140)
	check("then a rock only goes ponk", await hit.call() == 0 and f.ponks > 0)
	GameState.hearts = 2
	await _spot("pasty")
	await _use("Cuthbert sells")
	await _frames(2)
	ShopMenu.current.sel = ShopMenu.current.find("pasty")
	ShopMenu.current.buy()
	await _leave_shop()
	check("a pasty mends her", GameState.hearts == GameState.max_hearts and GameState.sunstones == 128)
	var v: PyreVent = g.road.vents[1]
	GameState.flags["py_vented"] = true
	GameState.heal_full()
	await _put(v.global_position + Vector3(1.0, 0.6, 0.6))
	await _wait_for(func() -> bool: return v.state == "roar", 600)
	await _frames(20)
	check("a vent stings", GameState.hearts == GameState.max_hearts - 1, "hearts %d, %.2f from it" % [GameState.hearts, _flat(v.global_position)])
	GameState.hearts = 1
	await _spot("hearth")
	check("there is somewhere to lie down", await _use("Lie down"))
	await _read()
	check("...which mends her, and it is evening", GameState.hearts == GameState.max_hearts and GameState.time_of_day > 20.0)
	await _use("Lie down")
	await _read()
	check("and then morning", GameState.time_of_day < 7.0)
	GameState.set_time(10.0)


# ---------------------------------------------------------------- errands

func _errands() -> void:
	GameState.flags["py_met"] = true
	for k: String in ["py_gate", "py_ice0", "py_ice1", "py_ice2", "py_wheel"]:
		GameState.flags[k] = true
	GameState.flags["py_board1"] = 1
	GameState.flags["py_board2"] = 1
	GameState.flags["py_trough"] = 2
	await _enter()
	await _read()
	check("a town whose wheel goes keeps it going", g.water_.turning > 0.9)
	await _put((g.spots["dilly"][0] as Vector3) + Vector3(1.5, 0.2, 0.6), 0.0)
	await _use("Talk")
	check("Dilly wants something hot", (await _read()).contains("clinker") and GameState.quest("bath") == 1)
	await _spot("clinker")
	check("a live clinker can be picked up", await _use("clinker"))
	await _read()
	check("it is hot, for a while", g.town.hot > 50.0 and GameState.banner != "")
	await _toward(g.spots["run"][0], 200, 1.3)
	check("the ash-board is there", await _use("ash-board"))
	var t0: int = Engine.get_physics_frames()
	var worst := 0.0
	while g.road.board.going:
		var p: Vector3 = ember.global_position
		worst = minf(worst, p.y - L.height(p.x, p.z))
		await get_tree().physics_frame
	check("down she goes, never under the ground", worst > -0.6, "%.2f, %.0f s" % [worst, (Engine.get_physics_frames() - t0) / 60.0])
	await _frames(20)
	check("and is set down in the town", absf(ember.global_position.y - 36.2) < 0.6 and not ember.frozen, str(ember.global_position))
	for q: Vector2 in [Vector2(40, 8), Vector2(20, 11.5), Vector2(-8, 13), Vector2(-24, 11), Vector2(-40, 8), Vector2(-45.5, 5.0)]:
		await _toward(L.ground(q.x, q.y), 420, 1.0)
	print("     with %.0f seconds in hand" % g.town.hot)
	check("she gets to the baths in time", g.town.hot > 5.0)
	check("in it goes", await _use("Drop"))
	await _read()
	check("Dilly pays", GameState.sunstones == 60 and GameState.quest("bath") == 2 and GameState.banner == "")
	# too slow
	GameState.flags["py_bath"] = 1
	await _spot("clinker")
	await _use("clinker")
	await _read()
	g.town.hot = 1.0
	await _frames(90)
	check("too slow, and it goes cold with no harm done", (await _read()).contains("grey") and g.town.hot <= 0.0 and GameState.banner == "")
	GameState.flags["py_bath"] = 2
	# the tally
	await _put((g.spots["enoch"][0] as Vector3) + Vector3(-1.0, 0.2, -1.1), 0.6)
	await _use("Talk")
	check("Enoch is one tally short", (await _read()).contains("Seventeen") and GameState.quest("tally") == 1)
	await _spot("tallies")
	await _use("tally")
	check("the board shows which", (await _read()).contains("17"))
	GameState.flags["py_tally"] = 2
	await _use("tally")
	await _frames(20)
	await _read()
	check("hung up, it is worth a shard", int(GameState.flags["py_tally"]) == 3 and GameState.shards == 1 and GameState.quest("tally") == 2)
	# the bath can be swum in
	await _put(Vector3(L.BATH.x, L.BATH_Y + 0.4, L.BATH.y))
	await _frames(60)
	check("she swims in the baths", ember.swimming)
	await _toward(g.spots["bath"][0], 300, 1.0)
	check("...and gets out again", not ember.swimming and ember.global_position.y > 35.9, str(ember.global_position))
	await _put(Vector3(L.TARN.x, L.TARN_Y + 0.4, L.TARN.y))
	await _frames(60)
	check("and in the tarn", ember.swimming)
	await _toward(L.ground(-78, -37), 500, 1.0)
	check("...and gets out of that", not ember.swimming, str(ember.global_position))
	# everybody has something to say, by day and by night, before and after
	var dumb := 0
	for id: String in g.town.folk:
		var v: Villager = g.town.folk[id]
		for i in 3:
			v.talk()
			if ShopMenu.is_open():             # (a shopkeeper's talk is his shop)
				await _leave_shop()
				continue
			if (await _read()).length() < 20:
				dumb += 1
				print("     %s had nothing to say" % id)
	check("nine people, all with something to say", dumb == 0 and g.town.folk.size() == 9)


# ---------------------------------------------------------------- hidden things

func _secrets() -> void:
	_fresh(true)
	GameState.items.erase("ashform")                 # (the town as it is while the mountain is cold, but with everything else in hand)
	for k: String in ["py_met", "py_gate", "py_ice0", "py_ice1", "py_ice2", "py_wheel", "py_door", "py_view", "py_vented"]:
		GameState.flags[k] = true
	GameState.flags["py_board1"] = 1
	GameState.flags["py_board2"] = 1
	GameState.flags["py_trough"] = 2
	await _enter()
	await _read()
	# the tank-house, by water
	await _put(g.spots["tank_door"][0])
	await _toward((g.spots["tank_door"][0] as Vector3) + Vector3(0, 0, -3.0), 120, 0.4)
	check("the tank-house is shut", ember.global_position.z > -19.9, "z %.2f" % ember.global_position.z)
	await _put(PyreWater.FLOOR[2] + Vector3(1.6, 0.4, 0), PI * 0.5)
	check("she can stand in the launder", ember.is_on_floor() and ember.global_position.y > 46.1)
	await _press("egg")
	await _frames(15)
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	check("the egg floats in it", egg != null and egg.afloat, str(egg.global_position) if egg != null else "")
	await _put(L.ground(-72, -19.6) + Vector3(0, 0.3, 0))
	var inside_ := false
	for i in 900:
		await get_tree().physics_frame
		egg = PhoenixEgg.out(get_tree())
		if egg == null:
			break
		if egg.global_position.x > -64.6:
			inside_ = egg.global_position.x < -62.0
			break
	check("the water carries it in through the wall", inside_, str(egg.global_position) if egg != null else "lost")
	await _press("egg")
	await _frames(60)
	check("she hatches inside", ember.global_position.x > -66.0 and ember.global_position.x < -61.0 and absf(ember.global_position.z + 21.9) < 2.0, str(ember.global_position))
	Input.action_press("jump")
	await _toward(Vector3(-63.6, 45, -20.6), 90, 0.4)
	Input.action_release("jump")
	await _toward(Vector3(-64.4, 45, -20.5), 120, 0.4)
	check("a cache", await _use("cache"))
	await _read()
	check("...with fifty in it", GameState.sunstones == 50 and GameState.flag("cache_py_tank"))
	await _toward(Vector3(-62.3, 45, -20.5), 160, 0.3)
	check("the bar lifts", await _use("bar"))
	await _frames(70)
	await _toward(Vector3(-62.3, 45, -18.6), 200, 0.5)
	check("and she walks out", ember.global_position.z > -19.4, str(ember.global_position))
	# the look-out
	await _spot("lookout")
	var br: Broken = g.road.stair
	check("the stair is down", not br.on)
	rig.yaw = atan2(-(br.global_position.x - ember.global_position.x), -(br.global_position.z - ember.global_position.z))
	await _frames(20)
	await _press("rekindle")
	await _frames(80)
	check("it can be rekindled", br.on)
	var pts := PackedVector3Array()
	for i2 in 14:
		var f: float = i2 / 13.0
		var a: float = lerpf(2.6, -2.75, f)
		pts.append(br.global_position + Vector3(cos(a), 0, sin(a)) * 3.05)
	for p2 in pts:
		await _toward(p2, 200, 0.6)
		if OS.get_cmdline_user_args().has("v"):
			print("       ", ember.global_position - br.global_position, " for ", p2 - br.global_position)
	await _toward(g.road.lookout, 200, 0.9)
	check("and climbed", ember.global_position.y > g.road.lookout.y - 0.2, "%.1f of %.1f" % [ember.global_position.y, g.road.lookout.y])
	await _toward(g.road.lookout + Vector3(-0.2, 0, 0.6), 90, 0.4)
	if not await _use("cache"):
		await _toward(g.road.lookout + Vector3(-0.3, 0, -0.1), 90, 0.3)
		await _use("cache")
	await _read()
	check("another cache", GameState.flag("cache_py_lookout") and GameState.sunstones == 110)
	# over the door
	await _put(L.ground(0, -98.9) + Vector3(0, 0.3, 0), PI)
	await _press("jump", 30)
	for b in 3:
		Input.action_press("jump")
		await _frames(26)
		Input.action_release("jump")
		await _frames(2)
	Input.action_press("jump")
	Input.action_press("move_forward")
	for i3 in 200:
		rig.yaw = 0.0
		await get_tree().physics_frame
		if ember.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(20)
	check("three wingbeats put her on the lintel of the Forge", absf(ember.global_position.y - g.road.lintel.y) < 0.4, "%.1f of %.1f" % [ember.global_position.y, g.road.lintel.y])
	# long glides
	for e: Array in [["the Thumb", L.ground(87, -25), L.THUMB, 46.5], ["the stool in the wood", L.ground(80, 36), Vector2(88, 60), 16.0], ["the stool in the west", L.ground(-98, 21), Vector2(-104, 34), 26.0]]:
		await _put((e[1] as Vector3) + Vector3(0, 0.3, 0))
		GameState.items.erase("updraft")
		await _glide(Vector3((e[2] as Vector2).x, 0, (e[2] as Vector2).y), 30)
		check("a glide reaches %s" % e[0], ember.global_position.y > float(e[3]) and _flat(Vector3((e[2] as Vector2).x, 0, (e[2] as Vector2).y)) < 7.5, str(ember.global_position))
	# the crater, there and back
	GameState.shards = 0
	await _put(L.ground(-44, -84) + Vector3(0, 0.3, 0))
	for q: Vector2 in [Vector2(-50, -87.5), Vector2(-57, -90.5), Vector2(-64, -93), Vector2(-69, -95.5)]:
		await _toward(L.ground(q.x, q.y), 300, 0.9)
	check("she can walk down into the crater", ember.global_position.y < 76.0, str(ember.global_position))
	for en in get_tree().get_nodes_in_group("enemy"):
		if en is ForgeSpitter:
			en.queue_free()
	await _toward(Vector3(-72.4, 0, -96.0), 240, 1.7)
	check("to the cage", await CageBlows.smash(ember))
	await _read()
	await _frames(20)
	await _read()
	check("...and a friend is out of it", GameState.flag("freed_pyre_crater") and GameState.shards == 1)
	for q2: Vector2 in [Vector2(-64, -93), Vector2(-57, -90.5), Vector2(-50, -87.5), Vector2(-44, -84)]:
		await _toward(L.ground(q2.x, q2.y), 400, 0.9)
	check("and she can walk out again", ember.global_position.y > 81.0, str(ember.global_position))
	# as ash
	GameState.items["ashform"] = true
	await _spot("powder")
	await _toward(g.spots["powder_in"][0], 90, 0.4)
	check("the powder store's bars stop her", _flat(g.spots["powder_in"][0]) > 1.2)
	Input.action_press("move_forward")
	await _face(g.spots["powder_in"][0])
	await _press("ash")
	await _toward(g.spots["powder_in"][0], 60, 0.4)
	await _frames(90)
	check("...but not ash", _flat(g.spots["powder_in"][0]) < 1.6, str(ember.global_position))
	await _put(g.spots["powder_in"][0])
	await _toward(L.ground(-57.4, 39.8), 60, 0.3)
	await _frames(80)
	await _face(g.spots["powder"][0])
	await _press("ash")
	if OS.get_cmdline_user_args().has("v"):
		print("       ash ", ember._ash, " at ", ember.global_position, " cam yaw ", rig.yaw, " to ", g.spots["powder"][0])
	await _toward(g.spots["powder"][0], 80, 0.5)
	await _frames(60)
	if OS.get_cmdline_user_args().has("v"):
		for c in ember.get_slide_collision_count():
			print("       ", ember.get_slide_collision(c).get_collider(), ember.get_slide_collision(c).get_position(), ember.get_slide_collision(c).get_normal(), ember._ash)
	check("and she can get out again", _flat(g.spots["powder"][0]) < 1.6, str(ember.global_position))
	await _frames(70)
	await _put(g.spots["draft"][0], PI)
	await _press("ash")
	rig.yaw = 0.0
	Input.action_press("move_forward")
	Input.action_release("move_forward")
	for i4 in 100:
		if i4 == 55:
			Input.action_press("move_forward")
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _frames(60)
	check("the old hot breath lifts ash up to the next leg of the road", ember.global_position.y > 68.5, str(ember.global_position))


# ---------------------------------------------------------------- the quick ways

func _ways() -> void:
	await _enter()
	await _read()
	await _spot("rope_top")
	check("she can stand on the ropeway's stage", ember.is_on_floor() and ember.global_position.y > 36.6, str(ember.global_position))
	await _use("bucket")
	check("it does not run before the wheel does", (await _read()).contains("wheel") and not g.road.ropeway.going)
	GameState.flags["py_wheel"] = true
	await _use("bucket")
	await _wait_for(func() -> bool: return not g.road.ropeway.going, 1200)
	await _frames(20)
	check("a bucket takes her to the foot", ember.global_position.y < 8.0 and ember.is_on_floor() and not ember.frozen, str(ember.global_position))
	await _use("bucket")
	await _wait_for(func() -> bool: return not g.road.ropeway.going, 1200)
	await _frames(20)
	check("and back up to the town", ember.global_position.y > 36.0 and ember.is_on_floor(), str(ember.global_position))
	# steps up to both stages, on foot
	for id: String in ["rope_top", "rope_foot"]:
		var e: Array = g.spots[id]
		var back := Vector3(sin(e[1]), 0, cos(e[1]))
		var far: Vector3 = (e[0] as Vector3) - back * 5.0
		await _put(L.ground(far.x, far.z) + Vector3(0, 0.2, 0))
		await _toward(e[0], 200, 0.5)
		check("there are steps up to the stage (%s)" % id, absf(ember.global_position.y - (e[0] as Vector3).y) < 0.4, str(ember.global_position))
	# on her own feet down the Ash Run, and not up it
	await _put(L.ground(56, -27) + Vector3(0, 0.3, 0))
	var y0: float = L.height(55, -18)
	await _glide(L.ground(52, -8), 40)
	check("she can jump off the end of the Ash Run", ember.global_position.y < 37.0, str(ember.global_position))
	await _put(L.ground(52, -9) + Vector3(0, 0.3, 0), PI)
	await _toward(L.ground(55, -20), 260, 0.5)
	check("...but not get back up", ember.global_position.y < 41.0, "%.1f, the lip is %.1f" % [ember.global_position.y, y0])
	# the edge of the world
	_fresh(true)
	await _put(L.ground(96, 56) + Vector3(0, 18, 0), PI * 0.5)
	await _frames(20)
	ember.global_position = Vector3(119, L.height(119, 50) + 2.0, 50)
	await _frames(120)
	await _read()
	await _frames(60)
	check("over the edge she is brought back", L.beyond(ember.global_position.x, ember.global_position.z) < 2.0 and not ember.frozen, str(ember.global_position))


# ---------------------------------------------------------------- Pinch

func _pinch() -> void:
	GameState.flags["earwig"] = true
	await _enter("field")
	await _read()
	await _frames(20)
	var bug: Earwig = null
	for n in get_tree().get_nodes_in_group("earwig"):
		if g.is_ancestor_of(n):
			bug = n
	check("Pinch comes along", bug != null)
	if bug == null:
		return
	await _put(L.on_line(0, 14.0)[0] + Vector3(0, 0.3, 0))
	bug.global_position = L.on_line(0, 16.0)[0] + Vector3(0, 0.2, 0)
	bug.seat_now(ember)
	await _frames(20)
	var n2: float = L.line_length(0)
	var at := 22.0
	var held := 0
	while at < n2:
		var p: Vector3 = L.on_line(0, at)[0]
		var ok := false
		for i in 300:
			var d: Vector3 = p - bug.global_position
			d.y = 0
			bug.drive_override = d.normalized()
			await get_tree().physics_frame
			if GameState.message_text != "":
				GameState.clear_message()
			if d.length() < 2.2:
				ok = true
				break
		if not ok:
			held += 1
			print("     held up %.0f m along at %s (%s)" % [at, bug.global_position, bug.refused])
			bug.global_position = p + Vector3(0, 0.4, 0)
		at += 6.0
	bug.drive_override = null
	check("she can be ridden up the road to Cinderford", held == 0 and bug.global_position.y > 35.0, str(bug.global_position))
	bug.eject()                      # (or the next part finds her still in the saddle of something that has gone)
	await _frames(20)


# ---------------------------------------------------------------- the mountain warm again

func _warm() -> void:
	GameState.items["ashform"] = true
	GameState.flags["forge_boss"] = true
	await _enter("forge")
	await _frames(30)
	check("out of the Forge she stands in its court", ember.is_on_floor() and _flat(Vector3(0, 0, -98.5)) < 1.0 and ember.global_position.y > 83.5, str(ember.global_position))
	check("she faces down the mountain", absf(angle_difference(ember.rotation.y, 0.0)) < 0.3)
	check("and the change is remarked on", (await _read()).contains("kettle"))
	check("the wheel runs by itself, though she never touched it", g.water_.turning > 0.9 and g.water_.iced() == 0 and g.water_.strips["over"].full())
	await _spot("lift_top")
	g.water_.car_to = PyreWater.LIFT_HIGH
	await _frames(700)
	check("the lift goes", g.water_.car_y > 56.0)
	var same := 0
	for id: String in g.town.folk:
		var v: Villager = g.town.folk[id]
		v._line = 0
		v.talk()
		if ShopMenu.is_open():
			await _leave_shop()
			continue
		var t: String = await _read()
		if t.length() < 20:
			same += 1
			print("     %s: %s" % [id, t])
	check("everybody has something new to say", same == 0)
	await _enter("field")
	await _read()
	check("later on she comes in at the foot", ember.global_position.z > 100.0)


# ---------------------------------------------------------------- nothing sunk, nothing hanging

func _rest() -> void:
	_fresh()
	await _enter()
	var gone := 0
	for n: Node3D in [g.town._hat_show, g.town._tally, g.town._trough_show, g.water_._gate_plate, g.water_.missing.get_child(0), g.water_.car, g.water_.wheel, g.water_.boards[0]]:
		if n.find_children("*", "MeshInstance3D", true, false).is_empty():
			gone += 1
			print("     %s has been merged into something that stays" % n)
	check("things that come, go and turn are still themselves", gone == 0)
	for warm: bool in [false, true]:
		_fresh(warm)
		await _enter()
		for i in 60:
			GameState.clear_all_messages()
			await get_tree().physics_frame
		_feel("the mountain, %s" % ("warm" if warm else "cold"), g)
	_fresh()
	await _enter_mine()
	for i2 in 60:
		GameState.clear_all_messages()
		await get_tree().physics_frame
	_feel("the mine", mine)


func _gather(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Pot or c is Chest or c is CagedPhoenix or c is WorldCache or c is Villager or c is Cinderling or c is ForgeSpitter or c is Sunstone or (c is FoeKit and not c is FoeHuffer):
			out.append(c)
		_gather(c, out)


func _feel(what: String, area: Node3D) -> void:
	var things: Array = []
	_gather(area, things)
	var bad := 0
	for t: Node3D in things:
		var skip: Array[RID] = []
		for c in [t] + t.find_children("*", "CollisionObject3D", true, false):
			if c is CollisionObject3D:
				skip.append((c as CollisionObject3D).get_rid())
		var at: Vector3 = t.global_position
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at - Vector3(0, 5.0, 0), 5)
		q.exclude = skip
		var hit: Dictionary = t.get_world_3d().direct_space_state.intersect_ray(q)
		var gap: float = 99.0 if hit.is_empty() else at.y - (hit["position"] as Vector3).y
		if gap > 0.2 or gap < -0.22:
			bad += 1
			print("     %s at %s: %.2f" % [str((t.get_script() as Script).get_global_name()), at, gap])
	check("%s: %d things, all standing on something" % [what, things.size()], bad == 0)


# ---------------------------------------------------------------- Number Two

func _mine() -> void:
	await _enter()
	await _read()
	await _spot("adit")
	went.clear()
	check("the adit leads down", await _use("Number Two") and went.has("mine"))
	while main._busy:
		await get_tree().process_frame
	await _enter_mine()
	check("she arrives in the lamp room", ember.is_on_floor(), str(ember.global_position))
	await _read()
	GameState.sunstones = 0
	for en in get_tree().get_nodes_in_group("enemy"):
		if en is Cinderling or en is FoeHuffer:
			en.queue_free()
	# 2
	for p: Vector2 in [Vector2(0.2, -5), Vector2(0.2, -14), Vector2(-2.0, -20.8)]:
		await _toward(Vector3(p.x, 0, p.y), 400, 0.8)
	check("the way in to the second room", _flat(Vector3(-2, 0, -20.8)) < 1.0, str(ember.global_position))
	await _toward(Vector3(3.0, 0, -21), 200, 0.5)
	var h: int = GameState.hearts
	await _bolt(Vector3(9, 1, -21))
	await _frames(60)
	await _read()
	check("from across the room the blue air brings the wall down", mine.done("a") and GameState.hearts == h)
	await _toward(Vector3(17, 0, -21), 400, 0.8)
	check("and the way is open", ember.global_position.x > 15.5, str(ember.global_position))
	# 3
	await _put(Vector3(20.4, 0.2, -25.5))
	check("with the candle burning, the puff never gets there", await _wait_for(func() -> bool: return mine._said.has("candle"), 1500))
	await _frames(60)
	await _read()
	await _toward(Vector3(25.0, 0, -23.8), 300, 0.9)
	check("the candle can be snuffed", await _use("candle"))
	await _read()
	await _put(Vector3(24.0, 0.2, -27.0), PI)
	await _wait_for(func() -> bool: return mine.puffs.position.z > -20.0 and not mine.puffs.there(), 900)
	await _put(Vector3(20.4, 0.2, -27.0), PI)
	check("then it gets to the end", await _wait_for(func() -> bool: return mine.puffs.there() and mine.puffs.position.z < -32.0, 1500))
	await _put(Vector3(24.0, 0.2, -26.6), PI)
	h = GameState.hearts
	await _bolt(Vector3(24.0, 1, -33))
	await _frames(70)
	await _read()
	check("and brings that wall down too", mine.done("b") and GameState.hearts == h)
	for p2: Vector2 in [Vector2(23.8, -33), Vector2(23.2, -41), Vector2(22, -45.5)]:
		await _toward(Vector3(p2.x, 0, p2.y), 400, 0.8)
	check("through to the air doors", ember.global_position.z < -43.5, str(ember.global_position))
	# 4: wrong, then right
	await _toward(Vector3(15.2, 0, -46.2), 300, 0.7)
	await _toward(Vector3(15.6, 0, -46.4), 60, 0.3)
	check("the west door has a lever", await _use("west"))
	check("with the east door open it goes to the lamp", await _wait_for(func() -> bool: return mine._said.has("lamp"), 1200))
	await _frames(70)
	await _read()
	check("...which does not help", not mine.done("c"))
	await _put(Vector3(27.4, 0.2, -51.0))
	await _use("east")
	check("the east door shuts", not mine.flap_e.open)
	await _put(Vector3(24.0, 0.2, -54.0))
	check("the north door opens", await _use("north") and mine.flap_n.open)
	await _put(Vector3(19.0, 0.2, -45.6), PI)
	check("then it goes to the rock", await _wait_for(func() -> bool: return mine._loose_to == "n" and mine.loose.position.z < -57.0, 2400))
	await _put(Vector3(22.0, 0.2, -51.6), PI)
	h = GameState.hearts
	await _bolt(Vector3(22, 1, -58))
	await _frames(70)
	await _read()
	check("and down comes the last wall", mine.done("c") and GameState.hearts == h, "hearts %d of %d" % [GameState.hearts, h])
	# 5
	await _put(Vector3(15.0, 0.2, -49))
	await _toward(Vector3(8, 0, -49), 400, 0.7)
	await _toward(Vector3(3.5, 0, -49.2), 300, 0.6)
	check("the snap cabin, and Amos's tally", await _use("nail"))
	await _read()
	check("...taken", int(GameState.flags.get("py_tally", 0)) == 2)
	for p3: Vector2 in [Vector2(13, -49), Vector2(22, -50), Vector2(22, -60), Vector2(21.5, -66.4), Vector2(15, -69)]:
		await _toward(Vector3(p3.x, 0, p3.y), 500, 0.8)
	check("on to the big room", ember.global_position.x < 16.5 and ember.global_position.z < -67.0, str(ember.global_position))
	# it is all as she left it
	await _enter_mine()
	check("what she did is kept", mine.done("a") and mine.done("b") and mine.done("c") and not mine.candle_lit)
	await _read()
	# caught in it
	mine.gas_a.want = 1.0
	mine.gas_a.amount = 1.0
	GameState.heal_full()
	await _put(Vector3(8.0, 0.2, -21))
	await _burst()
	check("standing in it stings, once", GameState.hearts == GameState.max_hearts - 1)
	await _frames(60)
	await _read()


func _boss() -> void:
	GameState.max_hearts = 8
	GameState.heal_full()
	GameState.flags["dng_mine"] = {"a": true, "b": true, "c": true, "candle": true}
	await _enter_mine()
	await _read()
	var m: PyreMole = mine.mole
	await _put(Vector3(16.5, 0.2, -68.4))
	check("he sleeps until she comes in", m.state == "sleep")
	await _toward(Vector3(11.5, 0, -69.8), 200, 0.6)
	check("...and then he does not", await _wait_for(func() -> bool: return m.state != "sleep", 120))
	await _frames(70)
	await _read()
	# steel is no use
	var t := 0
	var rounds := 0
	while m.hp > 0 and is_instance_valid(m) and t < 60 * 100:
		t += 1
		if GameState.message_text != "":
			GameState.clear_message()
		var best: Array = []
		for e: Array in mine.cracks:
			if (e[0] as PyreMine.Gas).want > 0.0 and (best.is_empty() or (e[0] as PyreMine.Gas).amount > (best[0] as PyreMine.Gas).amount):
				best = e
		match m.state:
			"dig":
				# stand by the crack that is breathing, and let him come
				if not best.is_empty():
					var at: Vector3 = (best[0] as PyreMine.Gas).global_position
					var d: Vector3 = at - ember.global_position
					rig.yaw = atan2(-d.x, -d.z)
					if _flat(at) > 1.2:
						Input.action_press("move_forward")
					else:
						Input.action_release("move_forward")
			"tell", "up":
				var away: Vector3 = ember.global_position - m.global_position
				if away.length() < 0.3:
					away = Vector3(4, 0, -70) - ember.global_position
				var c := Vector3(4, 0, -70) - m.global_position
				var dir: Vector3 = c if c.length() > 2.0 else away
				rig.yaw = atan2(-dir.x, -dir.z)
				Input.action_press("move_forward")
			"sit":
				var gap: float = _flat(m.global_position)
				if gap < 5.2:
					var c2 := Vector3(4, 0, -70) - m.global_position
					rig.yaw = atan2(-c2.x, -c2.z)
					Input.action_press("move_forward")
				else:
					Input.action_release("move_forward")
					var fired := false
					for e2: Array in mine.cracks:
						var gz: PyreMine.Gas = e2[0]
						if gz.there() and gz.global_position.distance_to(m.global_position + Vector3(0, 1.3, 0)) < 3.1:
							await _bolt(gz.global_position)
							rounds += 1
							fired = true
							break
					if not fired:
						await get_tree().physics_frame
						continue
			"daze":
				if _flat(m.global_position) > 1.9:
					var d2: Vector3 = m.global_position - ember.global_position
					rig.yaw = atan2(-d2.x, -d2.z)
					Input.action_press("move_forward")
				else:
					Input.action_release("move_forward")
					await _press("attack")
					await _frames(24)
			_:
				Input.action_release("move_forward")
		await get_tree().physics_frame
	Input.action_release("move_forward")
	check("blue air under him tips him over, and then he can be hit", m.hp <= 0 and m.tumbles >= 3, "hp %d, %d tumbles, %d shots, %.0f s, hearts %d of 8" % [m.hp, m.tumbles, rounds, t / 60.0, GameState.hearts])
	check("he leaves by the wall", await _wait_for(func() -> bool: return mine.done("mole"), 900))
	await _frames(40)
	await _read()
	await _put(Vector3(-4, 0.2, -70))
	await _toward(Vector3(-17, 0, -70), 500, 0.7)
	check("which lets her through to the pay office", ember.global_position.x < -15.0, str(ember.global_position))
	GameState.shards = 0
	GameState.sunstones = 0
	for p: Vector3 in [Vector3(-22.0, 0.2, -71.6), Vector3(-22.8, 0.2, -70.6), Vector3(-20.1, 0.2, -72.5)]:
		await _put(p)
		await _use("chest")
		await _frames(30)
		await _read()
	check("two shards and sixty sunstones", GameState.shards == 2 and GameState.sunstones == 60, "%d, %d" % [GameState.shards, GameState.sunstones])
	await _put(mine.spots["cage"])
	await _toward(Vector3(-21.4, 0, -67.0), 100, 0.5)
	await _frames(20)          # (she steps up on to its floor)
	went.clear()
	check("the cage goes up", await _use("cage") and went.has("pyre"))
	while main._busy:
		await get_tree().process_frame
	await _frames(30)          # (the real crossing: main.goto has put her there)
	await _read()
	check("and comes out at the pit-head", ember.is_on_floor() and _flat(Vector3(-34.5, 0, 14.3)) < 1.2, str(ember.global_position))
	await _toward(L.ground(-28, 11), 200, 0.8)
	check("...from which she can walk away", _flat(L.ground(-28, 11)) < 1.0)
	await _put(L.ground(-34.5, 14.0) + Vector3(0, 0.3, 0), 0.0)
	await _toward(L.ground(-34.5, 15.8), 90, 0.4)
	went.clear()
	check("and go down again that way", await _use("Go down in the cage") and went.has("mine"))
	while main._busy:
		await get_tree().process_frame


# ---------------------------------------------------------------- what a save keeps

func _keep() -> void:
	for k: String in ["py_arrived", "py_met", "py_gate", "py_ice0"]:
		GameState.flags[k] = true
	GameState.flags["py_board1"] = 1
	GameState.flags["py_trough"] = 1
	GameState.flags["py_tally"] = 2
	GameState.flags["dng_mine"] = {"a": true, "candle": true}
	GameState.sunstones = 33
	GameState.save_game()
	GameState.new_game()
	check("a save is read back", GameState.load_game() and GameState.sunstones == 33)
	GameState.items["wand"] = true
	await _enter()
	await _read()
	check("the gate stays open, the first board stays turned, and the water comes on by itself", await _wait_for(func() -> bool: return g.water_.strips["side2"].full(), 1500))
	await _read()
	check("she still has the launder", g.water_._fit.prompt.contains("Fit"))
	check("the leeks stay tipped out", not g.town._trough_show.visible)
	check("one lump of ice stays gone and two are left", g.water_.iced() == 2)
	check("the tally can still be hung", g.town.hang_tally().contains("Seventeen") and int(GameState.flags["py_tally"]) == 3)
	await _frames(20)
	await _read()
	await _enter_mine()
	check("the mine keeps its record", mine.done("a") and not mine.done("b") and not mine.candle_lit)
	await _read()
	GameState.flags["py_held"] = "lookout"
	GameState.items["rekindle"] = true
	await _enter()
	await _read()
	check("the stair she was holding is still held", g.road.stair.on)


func _why() -> void:
	await _enter()
	await _read()
	await _put(Vector3(L.TARN.x, L.TARN_Y + 0.4, L.TARN.y))
	await _frames(60)
	var at: Vector3 = L.ground(-78, -37)
	Input.action_press("move_forward")
	for i in 240:
		var d: Vector3 = at - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		if i % 30 == 0:
			print(ember.global_position, ember.velocity, " swim ", ember.swimming, " climb ", ember._climb_t, " hits ", ember.get_slide_collision_count(), " msg ", GameState.message_text)
			for c in ember.get_slide_collision_count():
				var hit: KinematicCollision3D = ember.get_slide_collision(c)
				print("    ", hit.get_collider(), hit.get_position(), hit.get_normal())
	Input.action_release("move_forward")
	var v: PyreVent = g.road.vents[1]
	GameState.heal_full()
	await _put(v.global_position + Vector3(1.0, 0.6, 0.6))
	for i2 in 300:
		await get_tree().physics_frame
		if i2 % 12 == 0:
			print(v.state, " ", v._t, " ", ember.global_position - v.global_position, " hearts ", GameState.hearts, " inv ", ember._invuln)


# ---------------------------------------------------------------- pictures

func _snap(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/pyre_%s.png" % name_)
	print("     ", name_)


func _look(at: Vector3, face: Vector3, pitch: float = -0.16, wait: int = 40) -> void:
	await _put(at + Vector3(0, 0.2, 0))
	var d: Vector3 = face - at
	ember.rotation.y = atan2(d.x, d.z)
	rig.yaw = ember.rotation.y + PI
	rig.pitch = pitch
	for i in wait:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func _eye(cam: Camera3D, from: Vector3, to: Vector3) -> void:
	cam.look_at_from_position(from, to)
	cam.make_current()
	for i in 3:
		await get_tree().process_frame


func _shots(args: Array) -> void:
	var some: Array = args.filter(func(a: String) -> bool: return a in ["mole", "walk", "rides", "running", "gas"])
	var want := func(id: String) -> bool: return some.is_empty() or id in some
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 3000.0
	add_child(cam)
	if want.call("mole"):
		GameState.flags["dng_mine"] = {"a": true, "b": true, "c": true, "candle": true}
		GameState.flags["py_mine_in"] = true
		await _enter_mine()
		await _put(Vector3(11.0, 0.2, -69.0), -PI * 0.5)
		var m: PyreMole = mine.mole
		GameState.clear_all_messages()
		mine._said = {"mole": true, "crust": true}
		for e: Array in [["sleep", 0.5], ["dig", 0.6], ["tell", 0.6], ["up", 0.14], ["sit", 1.0], ["daze", 1.4], ["roll", 0.3], ["sneeze", 0.9], ["sneeze", 1.6]]:
			m.global_position = Vector3(3.0, 0.02, -70.0)
			m.rotation.y = PI * 0.4
			m.hp = 9
			m._go(e[0])
			ember.global_position = Vector3(10.5, 0.1, -69.0)
			for i in int(float(e[1]) * 60.0):
				GameState.clear_all_messages()
				ember._invuln = 1.0
				await get_tree().physics_frame
			var at: Vector3 = m.global_position
			await _eye(cam, at + Vector3(4.6, 2.3, 2.6), at + Vector3(0, 1.0, 0))
			await _snap("mole_%s_%d" % [e[0], int(float(e[1]) * 10.0)])
	if want.call("gas"):
		_fresh()
		GameState.flags["py_mine_in"] = true
		await _enter_mine()
		await _look(Vector3(2.4, 0, -21), Vector3(9, 0, -21))
		rig.camera.make_current()
		await _snap("gas_wait")
		await _press("flare", 3)
		await _frames(24)
		await _snap("gas_bang")
		await _look(Vector3(0, 0, 2.6), Vector3(0, 0, -8))
		await _snap("mine_in")
	if want.call("walk"):
		_fresh()
		GameState.flags["py_arrived"] = true
		await _enter()
		rig.camera.make_current()
		for e2: Array in [["w_foot", L.ground(7.5, 112), L.ground(-14, 92), -0.02], ["w_bend", L.ground(-84, 57), L.ground(-60, 48), -0.05], ["w_workings", L.ground(-22, 45), L.ground(-30, 34), -0.10], ["w_gate", L.ground(61, 14.2), L.ground(40, 11), -0.08], ["w_square", L.ground(12, 13), L.ground(-8, -4), -0.05],
				["w_shop", L.ground(38.5, 0.5), L.ground(38, -6), -0.14], ["w_shelf", L.ground(-70, -19.6), L.ground(-40, -20), -0.18], ["w_tarn", L.ground(-79, -25), L.ground(-89, -33), -0.22], ["w_high", L.ground(12, -31), L.ground(40, -37), -0.08], ["w_falls", L.on_line(2, 132.0)[0], L.on_line(2, 150.0)[0], -0.06],
				["w_crater", L.ground(-45, -92), L.ground(-70, -96), -0.30], ["w_court", L.ground(0, -92.5), L.ground(0, -106), -0.02], ["w_view", L.ground(-6, -88), L.ground(4, 20), -0.10], ["w_lookout", g.spots["lookout"][0], L.ground(-13.6, -88.8), 0.05]]:
			await _look(e2[1], e2[2], e2[3])
			await _snap(e2[0])
	if want.call("running"):
		_fresh()
		for k: String in ["py_arrived", "py_met", "py_gate", "py_ice0", "py_ice1", "py_ice2", "py_wheel"]:
			GameState.flags[k] = true
		GameState.flags["py_board1"] = 1
		GameState.flags["py_board2"] = 0
		GameState.flags["py_trough"] = 2
		await _enter()
		await _look(L.ground(-10, 0), L.ground(-14, -13))
		await _eye(cam, Vector3(-24, 39.5, -4.5), Vector3(-14.5, 40.8, -13.4))
		await _snap("r_wheel")
		await _eye(cam, Vector3(-27, 48.4, -17.0), Vector3(-17, 45.6, -14))
		await _snap("r_spout")
		GameState.flags.erase("py_wheel")
		GameState.flags["py_ice0"] = false
		await _enter()
		await _look(L.ground(-42, -6), L.ground(-37, -16))
		await _frames(900)
		await _eye(cam, Vector3(-45, 38.5, -3.0), Vector3(-37.5, 40.5, -17))
		await _snap("r_yard")
		await _eye(cam, Vector3(-42.0, 47.6, -18.4), Vector3(-37.0, 45.9, -21.6))
		await _snap("r_board")
	if want.call("rides"):
		_fresh()
		for k2: String in ["py_arrived", "py_wheel", "py_door", "py_view", "py_vented", "py_said_run", "py_said_rope"]:
			GameState.flags[k2] = true
		await _enter()
		rig.camera.make_current()
		await _spot("rope_top")
		await _use("bucket")
		for n: int in [60, 240]:
			await _frames(n)
			rig.yaw = ember.rotation.y + PI
			await _frames(30)
			await _snap("ride_rope_%d" % n)
		await _wait_for(func() -> bool: return not g.road.ropeway.going, 1200)
		await _spot("run")
		await _use("ash-board")
		for n2: int in [70, 150, 240]:
			await _frames(n2)
			rig.yaw = ember.rotation.y + PI - 0.9
			await _frames(12)
			await _snap("ride_run_%d" % n2)
		await _wait_for(func() -> bool: return not g.road.board.going, 1200)
		await _spot("lift")
		rig.yaw = 0.5
		await _use("lever")
		await _frames(260)
		await _snap("ride_lift")


func _till(name_: String) -> bool:
	for i in 600:
		await get_tree().physics_frame
		if GameState.message_text != "":
			GameState.clear_all_messages()
		if main.area_name == name_ and not main._busy:
			for k in 20:
				await get_tree().physics_frame
			GameState.clear_all_messages()
			return true
	return false


func _march(yaw: float, name_: String) -> bool:
	Input.action_press("move_forward")
	for i in 500:
		main.rig.yaw = yaw + PI
		if GameState.message_text != "":
			GameState.clear_all_messages()
		await get_tree().physics_frame
		if main.area_name == name_:
			break
	Input.action_release("move_forward")
	return await _till(name_)


func _go_by(what: String, name_: String) -> bool:
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it.is_inside_tree() and it.prompt.contains(what):
			it.action.call()
			break
	return await _till(name_)


## The real crossings: field, mountain, Forge, and the mine.
func _link() -> void:
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true}
	GameState.flags["pyre_open"] = true
	await main.goto("field", true)
	await _till("field")
	check("link: the pass leads to the mountain", await _go_by("Enter the Pyre Pass", "pyre"))
	var e: Node3D = main.player
	check("link: at its foot, on her feet", (e as CharacterBody3D).is_on_floor() and main.area is MountPyre, "%s" % e.global_position)
	var spawn: Array = main.area.spawn_for("field")
	check("link: and back down to the field", await _march(float(spawn[1]) + PI, "field"))
	check("link: at the pass, not across the world", e.global_position.z < Field.PASS_Z + 20.0, "%s" % e.global_position)
	await main.goto("pyre", true)
	await _till("pyre")
	await main.goto("forge", true)
	await _till("forge")
	check("link: the Forge lets her out onto the mountain", await _go_by("Go back down the pass", "pyre"))
	check("link: by its own door, high up", e.global_position.y > 78.0 and (e as CharacterBody3D).is_on_floor(), "%s" % e.global_position)
	await main.goto("mine", true)
	check("link: the mine is there", await _till("mine") and main.area is PyreMine and (e as CharacterBody3D).is_on_floor())
