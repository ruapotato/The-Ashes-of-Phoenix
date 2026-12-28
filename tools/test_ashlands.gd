extends Node
## The Ashlands, with real inputs.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_ashlands.tscn -- play [parts]
## Parts (independent, may run side by side): PARTS below; "fps" needs a window.
## Pictures (drop --headless, add --disable-vsync): "shots [01 07 ...] [night]" (screens/ashlands_*.png), or from anywhere:
## "eye=x,y,z,tx,ty,tz[,fov]" (y and ty are above the ground there) with "flags=a,b", "fire=1..4", "egg=x,z", "hour=22", "in=field|glasshouse".

const L := preload("res://scripts/world/ash_land.gd")

var fails := 0
var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var g: Ashlands
var went: Array[String] = []
var heard := ""                          # everything that has been said and cleared away


func check(name_: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name_ + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func _frames(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


## Hears main's "goto" too, so that asking for an area main has not been taught can be seen.
func goto(target: String) -> void:
	went.append(target)


## Puts an area in place the way main.goto would.
func _place(area: Node3D, name_: String, prev: String) -> void:
	for a: String in ["move_forward", "jump", "attack", "block", "interact"]:
		Input.action_release(a)
	while main._busy:
		await get_tree().process_frame
	main.area = null
	for c in main.get_children():
		if c is Outdoor or c is Dungeon or c is Interior:
			main.remove_child(c)
			c.free()
	area.name = "Area"
	main.area = area
	main.area_name = name_
	main.add_child(area)
	var s: Array = area.call("spawn_for", prev)
	ember.global_position = s[0]
	ember.rotation.y = s[1]
	ember.velocity = Vector3.ZERO
	ember.frozen = false
	rig.global_position = ember.global_position + Vector3(0, 1.35, 0)
	rig.yaw = float(s[1]) + PI
	rig.pitch = -0.15
	main._apply_mood(area.get("mood"))
	if area is Outdoor:
		main._apply_time()
		GameState.area = name_
		GameState.dungeon = ""
	went.clear()
	await _frames(12)


func _enter(prev: String = "field") -> void:
	g = Ashlands.new()
	await _place(g, "ashlands", prev)


func _fresh() -> void:
	for k: String in GameState.flags.keys():
		if k.begins_with("al_") or k.begins_with("cache_al") or k.begins_with("q_hottea") or k.begins_with("q_letter") or k == "freed_ashlands" or k == "dng_glasshouse":
			GameState.flags.erase(k)
	GameState.flags["aerie_done"] = true
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true}
	GameState.max_hearts = 8
	GameState.sunstones = 0
	GameState.shards = 0
	GameState.heal_full()
	AshLand.great_gone = false


func _quiet_foes() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if main.area.is_ancestor_of(e):
			e.queue_free()


func _put(p: Vector3, yaw: float = INF) -> void:
	Input.action_release("move_forward")
	Input.action_release("jump")
	GameState.clear_all_messages()
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	if yaw != INF:
		ember.rotation.y = yaw
		rig.yaw = yaw + PI
	await _frames(15)


## Above a place, on whatever the ground is just now.
func _on(p: Vector2, up: float = 0.3) -> Vector3:
	return Vector3(p.x, g.height_at(p.x, p.y) + up, p.y)


func _flat(at: Vector3) -> float:
	return Vector2(at.x - ember.global_position.x, at.z - ember.global_position.z).length()


func _toward(at: Vector3, k: int, near: float = 0.7) -> float:
	Input.action_press("move_forward")
	for i in k:
		var d: Vector3 = at - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		while GameState.message_text != "":
			heard += GameState.message_text + "\n"
			GameState.clear_message()
		await get_tree().physics_frame
		if _flat(at) < near:
			break
	Input.action_release("move_forward")
	return _flat(at)


func _way(pts: Array, k: int = 900, near: float = 1.2) -> float:
	var left := 0.0
	for at: Vector3 in pts:
		left = await _toward(at, k, near)
		if left > near + 0.1:
			print("     stopped %.1f short of %s at %s" % [left, at, ember.global_position])
	return left


func _press(a: String, hold: int = 3) -> void:
	Input.action_press(a)
	await _frames(hold)
	Input.action_release(a)
	await _frames(3)


func _use(want: String) -> bool:
	await _frames(3)
	var ok: bool = GameState.prompt_text.contains(want)
	if not ok:
		print("     wanted '%s', offered '%s' at %s (on screen: '%s')" % [want, GameState.prompt_text, ember.global_position, GameState.message_text.left(60)])
		return false
	await _press("interact")
	return true


func _read() -> String:
	var all := ""
	for i in 80:
		if GameState.message_text == "":
			break
		all += GameState.message_text + "\n"
		heard += GameState.message_text + "\n"
		GameState.clear_message()
		await _frames(1)
	await _frames(16)
	return all


## Waits for the ash to come to rest.
func _settle() -> void:
	await _frames(20)
	for i in 900:
		await get_tree().physics_frame
		if g.k >= 1.0 and not g._showing and not ember.frozen:
			break
	await _frames(4)


func _look_at(at: Vector3, pitch: float = -0.12) -> void:
	var d: Vector3 = at - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)
	rig.pitch = pitch
	await _frames(25)


const PARTS: Array[String] = ["build", "way", "rule", "tea", "letter", "secrets", "boat", "snag", "trap", "edge", "keep", "samples", "eyes", "order", "ghkeep", "rest", "tilt"]

func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	add_to_group("main")
	await _frames(40)
	ember = main.player
	rig = main.rig
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	GameState.set_time(11.0)
	WorldLife.weather = "clear"
	WorldLife.weather_left = 9999.0
	_fresh()
	await _frames(5)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if Array(args).any(func(x: String) -> bool: return x.begins_with("eye=") or x.begins_with("play=")):
		await _eyes(args)
	else:
		var asked: Array = Array(args).filter(func(x: String) -> bool: return PARTS.has(x) or x == "fps")
		for part: String in (PARTS if asked.is_empty() else asked):
			print("--- ", part)
			_fresh()
			heard = ""
			await (Callable(self, "_part_" + part)).call()
		print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


# ---------------------------------------------------------------- pictures

func _snap(name_: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/ashlands_%s.png" % name_)
	print("saved ", name_)


func _still(name_: String, from: Vector3, to: Vector3, fov: float = 55.0, wait: int = 40) -> void:
	ember.frozen = true
	ember.visible = false
	GameState.clear_all_messages()
	var cam := Camera3D.new()
	cam.fov = fov
	cam.far = 900.0
	add_child(cam)
	cam.look_at_from_position(from, to)
	cam.make_current()
	main.hud.visible = false
	for i in wait:
		ember.global_position = from
		await get_tree().physics_frame
	await _snap(name_)
	main.hud.visible = true
	ember.visible = true
	ember.frozen = false
	rig.camera.make_current()
	cam.queue_free()


func _eyes(args: PackedStringArray) -> void:
	var where := "ashlands"
	for a in args:
		if a.begins_with("flags="):
			for f in a.substr(6).split(","):
				var kv: PackedStringArray = f.split(":")
				GameState.flags[kv[0]] = int(kv[1]) if kv.size() > 1 else true
		elif a.begins_with("fire="):
			GameState.flags["al_fire"] = int(a.substr(5))
		elif a.begins_with("hour="):
			GameState.set_time(float(a.substr(5)))
		elif a.begins_with("in="):
			where = a.substr(3)
	GameState.flags["al_arrived"] = true
	for i2 in range(1, 5):
		GameState.flags["al_seen_f%d" % i2] = true
	if where == "field":
		await _enter_field()
	elif where == "glasshouse":
		if args.has("done"):
			GameState.flags["dng_glasshouse"] = {"plug": true, "west": true, "east": true}
		if args.has("open"):
			(GameState.flags["dng_glasshouse"] as Dictionary)["north"] = true
		var gh: AshGlasshouse = await _glass()
		if args.has("hall"):
			ember.global_position = Vector3(0, 0.3, -34.5)
			await _frames(40)
			for k0 in 6:
				GameState.clear_all_messages()
				await _frames(12)
			if args.has("raise"):
				gh.order.go("raise")
				await _frames(40)
			elif args.has("glass"):
				gh.order.on_flare(gh.order.global_position)
				await _frames(70)
			elif args.has("small"):
				gh.order.turn_ = 2
				gh.order._tall.visible = false
				gh.order._small.visible = true
				await _frames(30)
			gh.order.set_physics_process(false)
			GameState.clear_all_messages()
			print("     it stands at ", gh.order.global_position, " facing ", gh.order.rotation.y)
		if args.has("pit"):
			gh.pit.on_flare(gh.pit.global_position)
			await _frames(200)
			GameState.clear_all_messages()
	else:
		await _enter()
	if args.has("nofoes"):
		_quiet_foes()
	for a2 in args:
		if a2.begins_with("egg="):
			var q: PackedFloat64Array = a2.substr(4).split_floats(",")
			var egg := PhoenixEgg.new()
			egg.position = _on(Vector2(q[0], q[1]), 1.6)
			g.add_child(egg)
			await _frames(90)
			await _settle()
	var n := 0
	var ground := func(x: float, z: float) -> float: return float(main.area.call("height_at", x, z)) if main.area.has_method("height_at") else 0.0
	for a3 in args:
		if a3.begins_with("eye="):
			var e: PackedFloat64Array = a3.substr(4).split_floats(",")
			await _still("eye_%s%d" % ["" if not args.has("b") else "b", n], Vector3(e[0], e[1] + ground.call(e[0], e[2]), e[2]), Vector3(e[3], e[4] + ground.call(e[3], e[5]), e[5]), e[6] if e.size() > 6 else 58.0)
			n += 1
		elif a3.begins_with("play="):          # play=x,z,tx,tz,pitch,distance[,up]: from behind her, on her feet
			var e2: PackedFloat64Array = a3.substr(5).split_floats(",")
			var at := Vector3(e2[0], ground.call(e2[0], e2[1]) + (e2[6] if e2.size() > 6 else 0.3), e2[1])
			await _put(at)
			rig.yaw = atan2(-(e2[2] - e2[0]), -(e2[3] - e2[1]))
			rig.pitch = e2[4]
			rig.distance = e2[5]
			ember.rotation.y = rig.yaw + PI
			for i5 in 50:
				GameState.clear_all_messages()
				GameState.toast_text = ""
				await get_tree().physics_frame
			await _snap("play_%s%d" % ["" if not args.has("b") else "b", n])
			n += 1


func _enter_field() -> AshlandsGate:
	await main.goto("field", true)
	await _frames(5)
	var f: Field = main.area
	var m := f.get_node_or_null("AshlandsGate") as AshlandsGate
	if m == null:
		m = AshlandsGate.new(f)
		f.add_child(m)
	await _frames(5)
	GameState.clear_all_messages()
	return m


# ---------------------------------------------------------------- building

func _part_build() -> void:
	var t: int = Time.get_ticks_msec()
	var w := Ashlands.new()
	print("     built in %d ms, %d children" % [Time.get_ticks_msec() - t, w.get_child_count()])
	w.free()
	t = Time.get_ticks_msec()
	await _enter()
	var ms: int = Time.get_ticks_msec() - t
	check("built and entered in under two seconds", ms < 2000, "%d ms" % ms)
	check("she arrives on her feet", ember.is_on_floor() and _flat(Vector3(L.GATE.x, 0, L.GATE.y)) < 1.0, "%s" % ember.global_position)
	check("Flick has something to say", (await _read()).contains("What burned?"))
	check("Ambrose has counted right", g.stuff.chair_spots.size() == 99, "%d chairs" % g.stuff.chair_spots.size())
	var space := g.get_world_3d().direct_space_state
	for state in 5:
		if state > 0:
			g.light(state - 1)
			await _settle()
			await _read()
		var worst := 0.0
		var where := Vector3.ZERO
		for i in 900:
			var p := Vector2(cos(i * 2.399), sin(i * 2.399)) * 168.0 * sqrt(i / 900.0)
			var h: float = g.height_at(p.x, p.y)
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, h + 0.7, p.y), Vector3(p.x, h - 3.0, p.y), 1))
			if hit.is_empty() or (hit["collider"] as Node).name != "Land":
				continue
			var off: float = absf((hit["position"] as Vector3).y - h)
			if off > worst:
				worst = off
				where = hit["position"]
		check("fire %d: height_at is the ground, to a hand's breadth" % state, worst < 0.2, "%.3f at %s" % [worst, where])
	var dep := func(p2: Vector3) -> float: return g.ash_at(p2.x, p2.z)
	for state2 in 5:
		GameState.flags["al_fire"] = state2
		g.stale = true
		await _settle()
		print("     fire %d: ash at the stove %.1f, steps %.1f, kiln %.1f, no6 %.1f, ned %.1f, hall %.1f, boat %.1f, snag %.1f, hand %.1f, fires %s, gate %.1f" % [state2, dep.call(g.folk.stove.position), dep.call(g.spots["steps"][0]), dep.call(g.stuff.kiln_door), dep.call(g.stuff.six), dep.call(g.spots["ned"][0]), dep.call(g.spots["frieze"][0]), dep.call(L.firm(L.BOAT + Vector2(3.5, 0))), dep.call(L.firm(L.DOOR)), dep.call(L.firm(L.HAND)), L.FIRES.map(func(f: Vector2) -> String: return "%.1f" % g.ash_at(f.x, f.y)), dep.call(L.firm(L.GATE))])


# ---------------------------------------------------------------- the glasshouse

func _glass(prev: String = "ashlands") -> AshGlasshouse:
	var d := AshGlasshouse.new()
	await _place(d, "glasshouse", prev)
	return d


# ---------------------------------------------------------------- the way in, out in the field

func _onf(x: float, z: float) -> Vector3:
	return Vector3(x, float(main.area.call("height_at", x, z)) + 0.3, z)


func _part_way() -> void:
	GameState.flags.erase("aerie_done")
	var m: AshlandsGate = await _enter_field()
	var f: Field = main.area
	await _put(_onf(-458.0, 300.0), -PI * 0.5)
	await _toward(_onf(-474.0, 300.0), 260, 0.5)
	check("way: before the Aerie is done the gate is packed solid", not m.open and not went.has("ashlands") and ember.global_position.x > AshlandsGate.AT.x - 1.0, "%s" % ember.global_position)
	await _put(_onf(-459.6, 303.6), -PI * 0.5)
	check("way: the sign can be read", await _use("sign"))
	check("way: ...and says what it would take", (await _read()).contains("get through"))
	GameState.flags["aerie_done"] = true
	m = await _enter_field()
	f = main.area
	check("way: afterwards it stands open", m.open)
	for tree in main.area.get_children():
		if tree is StaticBody3D and Vector2(tree.position.x + 466.0, tree.position.z - 300.0).length() < 9.0:
			print("     standing near the gate: %s at %s" % [tree.name, tree.position])
	await _put(_onf(-452.0, 300.0), -PI * 0.5)
	went.clear()
	Input.action_press("move_forward")
	for i in 400:
		rig.yaw = PI * 0.5
		await get_tree().physics_frame
		if went.has("ashlands"):
			break
	Input.action_release("move_forward")
	check("way: and she can walk in", went.has("ashlands"), "%s" % ember.global_position)
	while main._busy:
		await get_tree().process_frame
	GameState.flags["al_arrived"] = true
	m = await _enter_field()
	f = main.area
	var out: Array = AshlandsGate.way_out(f)
	await _put(out[0], out[1])
	went.clear()
	await _frames(60)
	check("way: coming out, she is on her feet and not sent back in", ember.is_on_floor() and _flat(out[0]) < 0.8 and not went.has("ashlands"), "%s" % ember.global_position)
	await _put(_onf(-459.2, 300.4), -PI * 0.5)
	check("way: something has followed her out", (await _use("ash")) and (await _read()).contains("only a bit"))
	# Pinch
	GameState.flags["earwig"] = true
	m = await _enter_field()
	f = main.area
	var pinch: Earwig = null
	for e in get_tree().get_nodes_in_group("earwig"):
		if f.is_ancestor_of(e) and (e as Earwig).tame:
			pinch = e as Earwig
	if pinch != null:
		pinch.global_position = _onf(-452.0, 300.0)
		pinch.seat_now(ember)
		await _frames(20)
		went.clear()
		await _toward(Vector3(-474.0, 0, 300.0), 300, 0.5)
		check("way: Pinch goes in too", went.has("ashlands"), "%s" % ember.global_position)
		while main._busy:
			await get_tree().process_frame
	else:
		check("way: Pinch is there", false)
	await _enter()
	await _read()
	await _frames(20)
	check("way: ...and comes out the other side with her", get_tree().get_nodes_in_group("earwig").any(func(e2: Node) -> bool: return g.is_ancestor_of(e2)))
	GameState.flags.erase("earwig")
	await _enter()
	await _read()
	went.clear()
	var og: Vector2 = L.GATE + L.GATE.normalized() * 6.4
	await _toward(Vector3(og.x, 0, og.y), 260, 0.8)
	check("way: and out by the gate", went.has("field"), "%s" % ember.global_position)
	while main._busy:
		await get_tree().process_frame
	# (the gate is a real one now: let every crossing it asked for finish before the next part swaps areas by hand)
	for i in 90:
		await get_tree().physics_frame
		while main._busy:
			await get_tree().process_frame
	GameState.clear_all_messages()


# ---------------------------------------------------------------- the rule

## Lights a road-fire the way she would: stands off, looks at it, taps the wand.
func _light(i: int) -> void:
	var f: Vector2 = L.FIRES[i]
	var side: Vector2 = (-f).normalized() * 3.4
	await _put(_on(f + side, 0.4), atan2(-side.x, -side.y))
	while ember._flare_cd > 0.0:
		await get_tree().physics_frame
	await _press("flare", 2)
	await _frames(30)
	await _settle()


func _part_rule() -> void:
	await _enter()
	await _read()
	_quiet_foes()
	check("rule: nothing is burning to begin with", not g.fires.any(func(f: AshFire) -> bool: return f.lit) and g.warm == Vector2.INF)
	var ff: Vector3 = g.fires[0].transform * Vector3(0, 0, 1.7)
	await _put(_on(Vector2(ff.x, ff.z), 0.4), 0.0)
	check("rule: a road-fire can be looked at", await _use("road-fire"))
	await _read()
	var dorcas0: float = g.ash_at(97.5, -63.0)
	await _light(0)
	check("rule: a bolt lights it", g.fires[0].lit and int(GameState.flags["al_fire"]) == 1)
	check("rule: and Flick has seen what it did", (await _read()).contains("TOWARD the fire"))
	check("rule: the drift has gone from where it lay", dorcas0 > 4.0 and g.ash_at(97.5, -63.0) < 2.5, "%.1f to %.1f" % [dorcas0, g.ash_at(97.5, -63.0)])
	check("rule: the camera is hers again", get_viewport().get_camera_3d() == rig.camera and not ember.frozen)
	check("rule: the fire itself is not buried", g.ash_at(L.FIRES[0].x, L.FIRES[0].y) < 0.3)
	await _light(1)
	await _read()
	check("rule: lighting another puts the first one out", g.fires[1].lit and not g.fires[0].lit)
	check("rule: ...and the first drift is somewhere else again", g.ash_at(97.5, -63.0) < 1.6)
	# standing on the ash when it goes
	await _put(_on(Vector2(35, -34)), 0.0)
	await _put(_on(Vector2(3, -34)), 0.0)
	var y0: float = ember.global_position.y
	g.light(2)
	await _settle()
	check("rule: standing on a hill that leaves, she is let down gently", ember.is_on_floor() and ember.global_position.y < y0 - 3.0, "%.1f to %.1f" % [y0, ember.global_position.y])
	g.light(1)
	await _settle()
	await _read()
	check("rule: and when it comes back she comes up with it", ember.is_on_floor() and absf(ember.global_position.y - g.height_at(ember.global_position.x, ember.global_position.z)) < 0.15 and ember.global_position.y > y0 - 0.6, "%.2f" % ember.global_position.y)
	# the egg is warmer than any fire
	await _put(_on(Vector2(30, 20)), 0.0)
	await _press("egg")
	await _frames(100)
	check("rule: the ash goes to the egg", g.warm_egg and g.warm.distance_to(Vector2(30, 20)) < 3.0)
	await _frames(130)
	check("rule: ...and that is noticed", (await _read()).contains("EGG"))
	await _settle()
	await _read()
	await _press("egg", 45)
	await _frames(20)
	await _settle()
	check("rule: picked up again, it goes back to the fire", not g.warm_egg and g.warm == L.FIRES[1], "%s" % g.warm)
	# hatching out of an egg the ash has come to
	await _put(_on(Vector2(-14, 24)), 0.0)
	await _press("egg")
	await _frames(90)
	await _settle()
	await _read()
	await _put(_on(Vector2(-40, 0)), 0.0)
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	check("rule: the egg rides up on it and is never buried", egg != null and egg.global_position.y > g.height_at(egg.global_position.x, egg.global_position.z) - 0.1)
	await _press("egg")
	await _frames(80)
	await _read()
	check("rule: she hatches on top of it", _flat(Vector3(-14, 0, 24)) < 2.5 and ember.global_position.y > g.height_at(ember.global_position.x, ember.global_position.z) - 0.1 and not ember.frozen, "%s" % ember.global_position)
	await _settle()
	# it notices her
	await _put(_on(Vector2(20, 24)), 0.0)
	await _read()
	GameState.flags.erase("al_still_told")
	await _frames(560)
	check("rule: standing still long enough, it all points at her", (await _read()).contains("pointing at US"), "%.2f" % g._heed)


# ---------------------------------------------------------------- the two errands

func _part_tea() -> void:
	await _enter()
	await _read()
	_quiet_foes()
	var d: Vector3 = g.spots["dorcas"][0]
	await _put(_on(L.HOME + Vector2(-16, 4)), 0.0)
	await _way([_on(Vector2(g.spots["steps"][0].x, g.spots["steps"][0].z)), d], 500, 0.9)
	check("tea: she can walk up on to the porch", ember.global_position.y > d.y - 0.3 and _flat(d) < 1.4, "%s, wanted %s" % [ember.global_position, d])
	check("tea: Dorcas talks", await _use("Talk"))
	check("tea: ...about her step", (await _read()).contains("Mind the step") and GameState.quest("hottea") == 1)
	var st: Vector3 = g.spots["stove"][0]
	await _put(Vector3(st.x, g.height_at(st.x, st.z) + 0.3, st.z), g.spots["stove"][1])
	await _press("flare", 40)
	await _frames(60)
	check("tea: the stove will not take while it is under the ash", not g.folk.stove.lit, "%.2f deep" % g.ash_at(g.folk.stove.position.x, g.folk.stove.position.z))
	await _light(0)
	await _read()
	await _put(d + Vector3(0, 0.2, 0), g.spots["dorcas"][1])
	await _use("Talk")
	print("     stove %.2f, steps %.2f, fire %s" % [g.ash_at(g.folk.stove.position.x, g.folk.stove.position.z), g.ash_at(g.spots["steps"][0].x, g.spots["steps"][0].z), g.warm])
	check("tea: with the ash gone she asks for a light", (await _read()).contains("Have you got a light"))
	await _put(Vector3(st.x, g.height_at(st.x, st.z) + 0.3, st.z), g.spots["stove"][1])
	await _press("flare", 2)
	await _frames(50)
	check("tea: a bolt lights the stove", g.folk.stove.lit)
	check("tea: ...and the kettle sings", (await _read()).contains("MY KETTLE"))
	await _put(d + Vector3(0, 0.2, 0), g.spots["dorcas"][1])
	await _use("Talk")
	check("tea: she drinks it", (await _read()).contains("wants sugar") and GameState.sunstones == 60 and GameState.quest("hottea") == 2)
	GameState.hearts = 1
	var cp: Vector3 = g.folk.cup.global_position
	await _put(Vector3(cp.x - 0.7, g.height_at(cp.x - 0.7, cp.z) + 0.2, cp.z), 0.0)
	check("tea: there is always a cup now", await _use("cup of tea"))
	await _read()
	check("tea: ...and it mends her", GameState.hearts == GameState.max_hearts and GameState.time_of_day > 19.0)
	GameState.set_time(11.0)
	for i in 5:
		await _put(d + Vector3(0, 0.2, 0), g.spots["dorcas"][1])
		await _use("Talk")
		var t: String = await _read()
		if t.contains("---"):
			check("tea: no marks left in what she says", false, t)
	await _enter()
	check("tea: after coming back the stove is still lit and the cup is there", g.folk.stove.lit and g.folk.cup.enabled)


func _part_letter() -> void:
	await _enter()
	await _read()
	_quiet_foes()
	var n: Vector3 = g.folk.ned.global_position
	await _put(_on(Vector2(n.x + 1.0, n.z + 1.0)), PI)
	check("letter: Ned talks", await _use("Talk"))
	check("letter: ...and hands it over", (await _read()).contains("evens are on the other side") and int(GameState.flags["al_letter"]) == 1)
	var six: Vector3 = g.stuff.six
	await _put(_on(Vector2(six.x, six.z + 1.4)), PI)
	check("letter: Number Six is under the ash", not GameState.prompt_text.contains("letter"), "%.1f deep" % g.ash_at(six.x, six.z))
	await _light(1)
	await _read()
	await _way([_on(Vector2(60, -22)), _on(Vector2(44, -35)), _on(Vector2(six.x, six.z + 1.0))], 900, 0.9)
	check("letter: with the south road's fire lit it can be walked up to", _flat(six) < 2.0, "%s" % ember.global_position)
	check("letter: and posted", await _use("Post the letter"))
	var t: String = await _read()
	check("letter: somebody opens it", t.contains("picks it up") and g.stuff.six_lamp.visible)
	n = g.folk.ned.global_position
	await _put(_on(Vector2(n.x + 1.0, n.z + 1.0)), PI)
	await _use("Talk")
	await _read()
	check("letter: Ned's last round is done, and there was a shard in the bag", GameState.shards == 1 and GameState.quest("letter") == 2)
	await _use("Talk")
	check("letter: there is an answer", (await _read()).contains("NOT LONG"))
	await _enter()
	check("letter: the lamp stays lit", g.stuff.six_lamp.visible and not g.stuff.six_box.enabled)


# ---------------------------------------------------------------- what is tucked away

func _part_secrets() -> void:
	GameState.flags["al_arrived"] = true
	GameState.flags["al_fire"] = 4
	GameState.flags["al_seen_f4"] = true
	await _enter()
	await _read()
	_quiet_foes()
	# the painted hall, and its alcove, as ash
	await _put((g.spots["frieze"][0] as Vector3) + Vector3(0, 0.3, 0), 0.0)
	check("secrets: with the last fire lit the hall is bare", g.ash_at(ember.global_position.x, ember.global_position.z) < 0.2)
	check("secrets: the long painting can be looked at", await _use("long painting"))
	check("secrets: ...and shows how it is done", (await _read()).contains("GEESE"))
	await _put((g.spots["bars"][0] as Vector3) + Vector3(0, 0.3, 0), 0.0)
	await _toward(g.spots["alcove"][0], 80, 0.4)
	check("secrets: the bars stop her", _flat(g.spots["alcove"][0]) > 0.9)
	await _put((g.spots["bars"][0] as Vector3) + Vector3(0, 0.3, 0), 0.0)
	Input.action_press("move_forward")
	await _press("ash")
	for i in 100:
		var d: Vector3 = (g.spots["alcove"][0] as Vector3) - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		if _flat(g.spots["alcove"][0]) < 0.35:
			break
	Input.action_release("move_forward")
	await _frames(110)
	check("secrets: ash goes through", _flat(g.spots["alcove"][0]) < 1.0, "%s" % ember.global_position)
	check("secrets: the painter's box", await _use("cache"))
	await _read()
	check("secrets: ...45 sunstones", GameState.sunstones >= 45 and GameState.flag("cache_al_hall"), "%d" % GameState.sunstones)
	Input.action_press("move_forward")
	await _press("ash")
	for i2 in 100:
		var d2: Vector3 = (g.spots["bars"][0] as Vector3) - ember.global_position
		rig.yaw = atan2(-d2.x, -d2.z)
		await get_tree().physics_frame
		if _flat(g.spots["bars"][0]) < 0.35:
			break
	Input.action_release("move_forward")
	await _frames(110)
	check("secrets: and out again", _flat(g.spots["bars"][0]) < 1.2, "%s" % ember.global_position)
	# the wardrobe
	var had: int = GameState.sunstones
	await _put((g.spots["wardrobe"][0] as Vector3) + Vector3(0, 0.3, 0), g.spots["wardrobe"][1])
	check("secrets: nothing to open in a broken wardrobe", not GameState.prompt_text.contains("cache"), GameState.prompt_text)
	await _look_at(g.stuff.wardrobe.to_global(g.stuff.wardrobe.centre))
	await _press("rekindle")
	await _frames(90)
	check("secrets: it can be made whole", g.stuff.wardrobe.on)
	await _toward(g.stuff.wardrobe.to_global(Vector3(0.2, 0, 1.0)), 120, 0.3)
	check("secrets: and then there is something in it", await _use("cache"))
	await _read()
	check("secrets: ...60 sunstones", GameState.sunstones >= had + 60 and GameState.flag("cache_al_glass"))
	# the cage, up the ash that goes up
	var top: Vector3 = g.stuff.tall_top
	await _put(_on(L.TALL + Vector2(9.5, 9.5)), 0.0)
	await _fly_up(L.TALL + Vector2(6, 6), top, true)
	check("secrets: up the rising ash and on to the tallest stump", ember.global_position.y > top.y - 0.8, "%s, top %s" % [ember.global_position, top])
	check("secrets: the cage opens", await CageBlows.smash(ember))
	await _read()
	check("secrets: ...on a shard", GameState.shards == 1 and GameState.flag("freed_ashlands"))
	await _put(_on(L.TALL + Vector2(-7, 3)), 0.0)
	await _fly_up(L.TALL + Vector2(-5, 2), top, false)
	check("secrets: without it, three wingbeats are not enough", ember.global_position.y < top.y - 6.0, "%s" % ember.global_position)


## Takes off, rides whatever rises at `lift`, beats her wings when she stops climbing, and steers for `to` once over it.
func _fly_up(lift: Vector2, to: Vector3, ride: bool) -> void:
	Input.action_press("jump")
	var best := -99.0
	var wait := 0
	var gone := false
	for i in 1500:
		var high: bool = ember.global_position.y > to.y + 0.9
		var up: bool = ride and not gone and Wind.at(get_tree(), ember.global_position + Vector3(0, 0.9, 0)).y > 1.0
		if i > 200 and not up and ride:
			gone = true
		if ember.global_position.y > to.y - 7.0:
			gone = true
		var aim := Vector3(lift.x, 0, lift.y) if not gone else to
		var d: Vector3 = aim - ember.global_position
		if Vector2(d.x, d.z).length() > 0.5 and (high or not gone or Vector2(d.x, d.z).length() > 4.2):
			rig.yaw = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		wait -= 1
		best = maxf(best, ember.global_position.y)
		if ember.is_on_floor() and i % 20 == 19 and i < 260:
			Input.action_release("jump")
			await _frames(2)
			Input.action_press("jump")
		elif ember.gliding and not up and ember._open_t > 0.13 and ember.velocity.y < 0.3 and not high and ember.beats > 0 and wait <= 0:
			Input.action_release("jump")
			await _frames(3)
			Input.action_press("jump")
			wait = 18
		await get_tree().physics_frame
		if i > 260 and ember.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(12)


func _part_boat() -> void:
	GameState.flags["al_arrived"] = true
	await _enter()
	_quiet_foes()
	var deck: Vector3 = g.stuff.boat_deck
	print("     deck %.1f, ground %.1f" % [deck.y, L.base(L.BOAT.x, L.BOAT.y)])
	await _put(_on(L.BOAT + Vector2(5.0, 0)), 0.0)
	await _fly_up(L.BOAT + Vector2(4.6, 0), deck, false)
	check("boat: from the ground it is out of reach", ember.global_position.y < deck.y - 2.0, "%s" % ember.global_position)
	await _light(3)
	await _read()
	await _put(_on(L.BOAT + Vector2(5.4, 0)), 0.0)
	print("     from the ash: %.1f" % ember.global_position.y)
	await _fly_up(L.BOAT + Vector2(4.8, 0), deck, false)
	check("boat: from the top of the drift she can get aboard", ember.global_position.y > deck.y - 0.8, "%s, deck %s" % [ember.global_position, deck])
	await _toward(g.spots["boat_cache"][0], 200, 0.6)
	check("boat: the strong-box", await _use("cache"))
	await _read()
	check("boat: ...has a shard in it", GameState.shards == 1 and GameState.flag("cache_al_boat"))
	await _toward(ember.global_position + Vector3(9, 0, 0), 60, 0.3)
	Input.action_press("jump")
	Input.action_press("move_forward")
	await _frames(20)
	Input.action_release("jump")
	await _frames(200)
	Input.action_release("move_forward")
	check("boat: and off it again", ember.is_on_floor() and ember.global_position.y < deck.y - 4.0, "%s" % ember.global_position)


# ---------------------------------------------------------------- the Snag

func _part_snag() -> void:
	GameState.flags["al_arrived"] = true
	await _enter()
	_quiet_foes()
	var before: Array = [0.0]
	for i in 4:
		g.light(i)
		GameState.flags["al_seen_f%d" % (i + 1)] = true
		await _settle()
		await _read()
		before.append(g.ash_at(L.DOOR.x, L.DOOR.y))
	check("snag: no road-fire bares the door", before.slice(1).all(func(x: float) -> bool: return x > 6.0), "%s" % [before.slice(1)])
	# up the wrist of the stone hand, and the egg in the palm
	await _put(_on(L.HAND + Vector2(5.6, 5.4)), 0.0)
	await _way([g.spots["palm"][0]], 400, 0.7)
	check("snag: she can walk up into the stone hand", _flat(g.spots["palm"][0]) < 1.2 and ember.global_position.y > L.base(L.HAND.x, L.HAND.y) + 0.6, "%s" % ember.global_position)
	await _press("egg")
	await _frames(100)
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	check("snag: the egg stays there", egg != null and egg.global_position.distance_to(g.spots["palm"][0]) < 2.4, "%s" % (egg.global_position if egg != null else Vector3.ZERO))
	await _read()
	await _settle()
	await _read()
	check("snag: and the great drift goes to it", g.ash_at(L.DOOR.x, L.DOOR.y) < 0.5, "%.1f" % g.ash_at(L.DOOR.x, L.DOOR.y))
	await _put(_on(Vector2(g.spots["snag_door"][0].x, g.spots["snag_door"][0].z)), g.spots["snag_door"][1])
	await _way([_on(L.DOOR), g.spots["snag_in"][0]], 500, 0.8)
	check("snag: she can walk in", _flat(g.spots["snag_in"][0]) < 1.4, "%s, wanted %s" % [ember.global_position, g.spots["snag_in"][0]])
	await _read()
	# taking the egg back while she is in here must not bring it down on her
	await _press("egg", 45)
	await _frames(240)
	check("snag: the ash waits until she is out", g.ash_at(ember.global_position.x, ember.global_position.z) < 0.4)
	var bank: Vector3 = g.spots["snag_in"][0]
	var way: Vector2 = (L.DOOR - L.TREE).normalized()
	await _toward(L.firm(L.TREE + Vector2(-way.y * 0.9, way.x * 0.9) + way * 0.7), 120, 0.5)
	check("snag: the bank of ash can be looked at", await _use("bank of ash"))
	check("snag: ...somebody sat there", (await _read()).contains("He is not here now") and GameState.flag("al_tree"))
	await _toward(L.firm(L.TREE + Vector2(way.y * 1.5, -way.x * 1.5) + way * 0.9), 160, 0.5)
	check("snag: and the smaller one", await _use("smaller"))
	check("snag: ...nobody has, yet", (await _read()).contains("Nobody has ever sat in it"))
	await _way([bank, _on(L.DOOR), _on(L.TREE + way * 18.0)], 500, 0.9)
	await _frames(20)
	var t: String = await _read()
	check("snag: outside, everything has changed", GameState.flag("al_out") or t.contains("chairs"))
	await _settle()
	check("snag: the fires are out, the door stays bare", not g.fires.any(func(f: AshFire) -> bool: return f.lit) and g.ash_at(L.DOOR.x, L.DOOR.y) < 0.3, "%.1f" % g.ash_at(L.DOOR.x, L.DOOR.y))
	# leaving, and a save, and coming back
	GameState.save_path = "user://test_ashlands_snag.json"
	GameState.save_game()
	GameState.flags = {}
	check("snag: the save opens", GameState.load_game())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_ashlands_snag.json"))
	GameState.save_path = GameState.SAVE_PATH
	await _enter()
	await _read()
	_quiet_foes()
	check("snag: after a reload the door is still bare", g.ash_at(L.DOOR.x, L.DOOR.y) < 0.3 and GameState.flag("al_out"))
	await _put(_on(Vector2(g.spots["snag_door"][0].x, g.spots["snag_door"][0].z)), g.spots["snag_door"][1])
	await _way([_on(L.DOOR), g.spots["snag_in"][0]], 500, 0.8)
	check("snag: ...and she can still walk in", _flat(g.spots["snag_in"][0]) < 1.4)
	await _put(_on(L.TREE + way * 22.0), 0.0)
	g.light(2)
	await _settle()
	check("snag: and the fires still work", g.fires[2].lit and g.ash_at(g.stuff.kiln_door.x, g.stuff.kiln_door.z) < 0.6)
	var amb: Vector3 = g.folk.ambrose.global_position
	await _put(_on(Vector2(amb.x + 1.0, amb.z - 1.0)), 0.0)
	await _use("Talk")
	check("snag: Ambrose only turned round for a minute", (await _read()).contains("pencil"))
	var d: Vector3 = g.spots["dorcas"][0]
	await _put(d + Vector3(0, 0.2, 0), g.spots["dorcas"][1])
	await _use("Talk")
	check("snag: Dorcas can see it in her face", (await _read()).contains("somebody else has got him"))


# ---------------------------------------------------------------- nothing may trap her

## Stood in every awkward place there is, while the ash comes in on top of it.
func _part_trap() -> void:
	GameState.flags["al_arrived"] = true
	for i in range(1, 5):
		GameState.flags["al_seen_f%d" % i] = true
	await _enter()
	_quiet_foes()
	var spots: Dictionary = {}
	for id: String in ["no1", "no3", "no4", "no5", "no6", "no7", "no8", "alcove", "bars", "wardrobe", "palm", "steps", "stove", "dorcas"]:
		spots[id] = g.spots[id][0]
	spots["kiln"] = g.stuff.kiln_door + Vector3(0, 0, 1.6)
	spots["behind the kiln"] = L.firm(Vector2(-0.5, -56.0))
	spots["between two houses"] = L.firm(Vector2(4.7, -22.6))
	spots["behind number four"] = L.firm(Vector2(14.6, -48.4))
	spots["under the porch"] = L.firm(L.HOME + Vector2(4.4, 0.5))
	spots["in the ribs"] = L.firm(L.WHALE)
	spots["by the Snag"] = L.firm(L.TREE + Vector2(13.5, -4.0))
	var bad := 0
	for id2: String in spots:
		var s: Vector3 = spots[id2]
		# bare, if anything will bare it; then the ash called right on to her, and away again
		for warm: Vector2 in [Vector2(s.x, s.z) + Vector2(3, 3), Vector2.INF]:
			await _put(Vector3(s.x, maxf(s.y, g.height_at(s.x, s.z)) + 0.2, s.z))
			var egg: PhoenixEgg = null
			if warm != Vector2.INF:
				egg = PhoenixEgg.new()
				egg.position = _on(warm, 0.6)
				g.add_child(egg)
				await _frames(80)
			await _settle()
			GameState.clear_all_messages()
			if egg != null and is_instance_valid(egg):
				egg.take_back()
			var p: Vector3 = ember.global_position
			var under: bool = p.y < g.height_at(p.x, p.z) - 0.25
			# can she get anywhere?
			var far := 0.0
			for a in 6:
				var from: Vector3 = ember.global_position
				await _toward(from + Vector3(sin(a * TAU / 6.0), 0, cos(a * TAU / 6.0)) * 6.0, 70, 0.5)
				far = maxf(far, _flat(p))
			if under or far < 2.2:
				bad += 1
				print("     %s (%s): %s, ground %.1f, got %.1f m" % [id2, "called" if warm != Vector2.INF else "left", p, g.height_at(p.x, p.z), far])
		await _frames(5)
	check("trap: in %d awkward places, with the ash coming and going, she is never under it nor stuck" % spots.size(), bad == 0, "%d" % bad)


# ---------------------------------------------------------------- falls, and the edge

func _part_edge() -> void:
	GameState.flags["al_arrived"] = true
	await _enter()
	_quiet_foes()
	var hearts: int = GameState.hearts
	# there is no edge: she comes round again
	var bad := 0
	for i in 8:
		var a: float = i * TAU / 8.0 + 0.3
		var p := Vector2(cos(a), sin(a)) * (L.EDGE - 5.0)
		await _put(_on(p), 0.0)
		var seen := false
		Input.action_press("move_forward")
		for k in 260:
			rig.yaw = atan2(-p.x, -p.y)
			await get_tree().physics_frame
			if g._going:
				seen = true
				break
		Input.action_release("move_forward")
		for k2 in 200:
			await get_tree().physics_frame
			if not g._going:
				break
		await _read()
		var r: float = Vector2(ember.global_position.x, ember.global_position.z).length()
		if not seen or ember.frozen or r > L.EDGE - 8.0 or not ember.is_on_floor():
			bad += 1
			print("     at bearing %.1f: turned %s, now %s" % [a, seen, ember.global_position])
	check("edge: walking out in eight directions, she is walked round every time", bad == 0)
	# riding
	GameState.flags["earwig"] = true
	await _enter()
	_quiet_foes()
	var pinch: Earwig = null
	for e in get_tree().get_nodes_in_group("earwig"):
		if g.is_ancestor_of(e):
			pinch = e as Earwig
	check("edge: Pinch is here", pinch != null)
	if pinch != null:
		pinch.global_position = _on(Vector2(0, L.EDGE - 12.0))
		pinch.seat_now(ember)
		await _frames(20)
		for k9 in 260:
			await _toward(Vector3(0, 0, L.EDGE + 20.0), 1, 0.5)
			if g._going:
				break
		for k3 in 200:
			await get_tree().physics_frame
			if not g._going:
				break
		await _read()
		check("edge: ...and is walked round with her still on", ember.is_mounted() and ember.global_position.z < L.EDGE - 5.0, "%s" % ember.global_position)
		# along the road from the gate to the Snag
		pinch.global_position = _on(L.GATE)
		await _frames(20)
		var t0: int = Engine.get_physics_frames()
		await _way([_on(Vector2(84, -90)), _on(Vector2(60, -52)), _on(Vector2(51, -38)), _on(Vector2(18, -33)), _on(Vector2(-20, -37)), _on(Vector2(-46, -40)), _on(Vector2(-70, -22)), _on(Vector2(-84, 8)), _on(Vector2(-76, 40))], 900, 2.6)
		check("edge: she can be ridden the length of the road, over whatever lies on it", ember.is_mounted() and _flat(Vector3(-76, 0, 40)) < 4.0, "%s, %.0f s" % [ember.global_position, (Engine.get_physics_frames() - t0) / 60.0])
		if ember.is_mounted():
			ember.mount.call("eject")
		await _frames(30)
	GameState.flags.erase("earwig")
	# on foot, right across
	await _enter()
	_quiet_foes()
	var t1: int = Engine.get_physics_frames()
	await _put(_on(Vector2(158, -20)), 0.0)
	await _way([_on(Vector2(120, -24)), _on(Vector2(60, -12)), _on(Vector2(-10, 4)), _on(Vector2(-66, 10)), _on(Vector2(-150, 34))], 1800, 2.0)
	check("edge: on foot, from one side to the other, about a minute", (Engine.get_physics_frames() - t1) / 60.0 > 55.0 and _flat(Vector3(-150, 0, 34)) < 3.0, "%.0f s" % ((Engine.get_physics_frames() - t1) / 60.0))
	# off everything high
	var off := 0
	for h: Vector3 in [g.stuff.boat_deck, g.stuff.tall_top + Vector3(1.4, 0, 0), g.spots["gallery"][0], Vector3(-139, 18, -4), Vector3(14.6, 11, -44.6), Vector3(-0.5, 18, -49.4), L.firm(L.CLOCK) + Vector3(0, 7, 0), L.firm(L.HALL) + Vector3(4, 9, 5), g.folk.home.position + Vector3(0, 7, 0)]:
		await _put(h + Vector3(0, 0.6, 0))
		for k4 in 500:
			rig.yaw = k4 * 0.004 + h.x
			GameState.clear_all_messages()
			Input.action_press("move_forward")
			if OS.get_cmdline_user_args().has("why") and k4 % 60 == 0:
				print("       ", ember.global_position, ember.velocity, " floor ", ember.is_on_floor(), " frozen ", ember.frozen, " hits ", range(ember.get_slide_collision_count()).map(func(q: int) -> String: return "%s %s" % [ember.get_slide_collision(q).get_normal(), (ember.get_slide_collision(q).get_collider() as Node).get_parent().name]))
			if k4 % 70 == 60:
				Input.action_press("jump")
			elif k4 % 70 == 64:
				Input.action_release("jump")
			await get_tree().physics_frame
			if k4 > 60 and ember.is_on_floor() and ember.global_position.y < g.height_at(ember.global_position.x, ember.global_position.z) + 0.4:
				break
		Input.action_release("move_forward")
		GameState.clear_all_messages()
		if not ember.is_on_floor() or ember.global_position.y > g.height_at(ember.global_position.x, ember.global_position.z) + 0.6 or GameState.hearts < hearts:
			off += 1
			print("     from %s she ended at %s (ground %.1f)" % [h, ember.global_position, g.height_at(ember.global_position.x, ember.global_position.z)])
	check("edge: off everything high she gets down on her feet, none the worse", off == 0)
	check("edge: there is no water here to drown in", g.water_zones.is_empty())
	await _put(Vector3(20, -60, 20))
	await _frames(20)
	check("edge: under the world, she is put back on it", ember.global_position.y > -5.0, "%s" % ember.global_position)


# ---------------------------------------------------------------- what a save keeps

func _part_keep() -> void:
	await _enter()
	await _read()
	_quiet_foes()
	await _light(2)
	await _read()
	await _put(_on(Vector2(84, -112)), 0.0)
	await _frames(20)
	check("keep: a sunstone picked up", GameState.flag("al_s_84_-112"))
	# somebody tall, a long way off
	g.folk._grey_wait = 0.0
	await _put(_on(Vector2(50, -60)), 0.0)
	await _frames(30)
	check("keep: somebody is standing on a dune", g.folk.grey.visible, "%.0f m off" % Vector2(ember.global_position.x, ember.global_position.z).distance_to(AshFolk.WATCH[0]))
	await _put(_on(AshFolk.WATCH[0] + Vector2(30, 6)), 0.0)
	await _frames(150)
	check("keep: he is not there when she gets there", not g.folk.grey.visible and GameState.flag("al_watch0") and (await _read()).contains("went DOWN"))
	await _put(_on(AshFolk.WATCH[0] + Vector2(1.6, 0)), 0.0)
	check("keep: he has left a mark", await _use("ground") and (await _read()).contains("gone round this"))
	var had: int = GameState.sunstones
	var depth: float = g.ash_at(3, -34)
	GameState.save_path = "user://test_ashlands_keep.json"
	GameState.save_game()
	GameState.flags = {}
	check("keep: the save opens", GameState.load_game() and GameState.area == "ashlands")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_ashlands_keep.json"))
	GameState.save_path = GameState.SAVE_PATH
	await _enter()
	check("keep: the same fire is burning, and the ash is where it was", g.fires[2].lit and absf(g.ash_at(3, -34) - depth) < 0.05 and not g.fires[0].lit)
	check("keep: the mark is there", g.folk.marks.size() == 1 and g.folk.grey_n == 1 and (g._mat.get_shader_parameter("marks") as PackedVector3Array)[0].z > 0.5)
	await _put(_on(Vector2(84, -112)), 0.0)
	await _frames(20)
	check("keep: the sunstone is not", GameState.sunstones == had)
	# the kiln's door: in, out, and when it is under the ash
	went.clear()
	await _put(_on(Vector2(g.stuff.kiln_door.x, g.stuff.kiln_door.z + 5.0)), PI)
	await _toward(g.stuff.kiln_door, 200, 0.3)
	check("keep: with the west fire lit, the kiln's door lets her in", went.has("glasshouse"), "%s" % ember.global_position)
	while main._busy:
		await get_tree().process_frame
	for f: int in [3, 0, 2]:
		GameState.flags["al_fire"] = f
		await _enter("glasshouse")
		await _read()
		await _frames(50)
		check("keep: coming out with fire %d she is on top of whatever is there" % f, ember.is_on_floor() and not went.has("glasshouse") and absf(ember.global_position.y - g.height_at(ember.global_position.x, ember.global_position.z)) < 0.2, "%s, %.1f deep" % [ember.global_position, g.ash_at(ember.global_position.x, ember.global_position.z)])


# ---------------------------------------------------------------- under the kiln

func _toward3(at: Vector3, k: int = 400, near: float = 0.7) -> float:
	return await _toward(at, k, near)


func _burst() -> void:
	await _press("flare", 36)
	await _frames(20)


## Jumps, and comes down blade first.
func _pound(at: Vector3) -> void:
	var d: Vector3 = at - ember.global_position
	if Vector2(d.x, d.z).length() > 0.2:
		rig.yaw = atan2(-d.x, -d.z)
		ember.rotation.y = rig.yaw + PI
	await _press("jump", 2)
	await _frames(9)
	await _press("attack", 2)
	await _frames(60)


func _open_to_kiln(d: AshGlasshouse) -> void:
	await _put(d.spots["plug"], PI)
	await _burst()
	await _read()
	await _pound(d.plug.global_position)


func _part_samples() -> void:
	var d: AshGlasshouse = await _glass()
	check("glass: she is on her feet in the shop", ember.is_on_floor() and _flat(Vector3(0, 0, 2.3)) < 0.8)
	await _put(d.spots["plug"], PI)
	await _press("attack")
	await _frames(40)
	check("glass: ash cannot be dug", d.plug.state == AshBake.ASH and (await _read()).contains("comes back"))
	await _burst()
	check("glass: it can be baked", d.plug.state == AshBake.GLASS)
	await _read()
	await _press("attack")
	await _frames(40)
	check("glass: a tap does not break it", d.plug.state == AshBake.GLASS)
	await _pound(d.plug.global_position)
	check("glass: coming down on it does", d.plug.state == AshBake.OPEN and d.done("plug"))
	await _way([Vector3(0, 0, -7), Vector3(0.8, 0, -13.5), d.spots["mirror"]], 500, 0.6)
	check("glass: through into the kiln", ember.global_position.z < -14.0, "%s" % ember.global_position)
	check("glass: the mirror turns", await _use("mirror"))
	await _frames(50)
	check("glass: ...to the west", d.aim == 1 and not d.done("west"))
	# light first, window after
	await _put(d.spots["port_west"], -PI * 0.5)
	await _burst()
	await _frames(60)
	check("glass: light through the little window opens the shutter", d.done("west") and (d.ports["west"] as AshBake).state == AshBake.GLASS)
	await _read()
	await _frames(170)
	await _way([Vector3(-10.5, 0, -17.5), Vector3(-15.0, 0, -17.5), Vector3(-16.4, 0, -17.0)], 500, 0.6)
	check("glass: and she can walk through", ember.global_position.x < -15.5, "%s" % ember.global_position)
	await _put(d.spots["pit"], -PI * 0.5)
	await _burst()
	check("glass: the floor bakes", d.pit.state == AshBake.GLASS and d.sitter.visible)
	await _frames(170)
	check("glass: there is somebody under it", (await _read()).contains("looking up at you"))
	await _toward(AshGlasshouse.WEST, 100, 0.5)
	check("glass: it bears her", ember.is_on_floor() and ember.global_position.y > -0.3)
	await _put(AshGlasshouse.WEST + Vector3(1.7, 0.2, 0), -PI * 0.5)
	await _pound(AshGlasshouse.WEST)
	await _frames(60)
	check("glass: until she comes down on it", d.pit.state == AshBake.OPEN and ember.global_position.y < -4.0, "%s" % ember.global_position)
	await _frames(60)
	check("glass: he has gone", (await _read()).contains("chair is empty") and not d.sitter.visible)
	await _way([d.spots["chest_w"]], 300, 0.5)
	check("glass: the box", await _use("chest"))
	await _read()
	check("glass: ...has a key in it", GameState.keys == 1 and d.done("key_w"))
	# up again on the draught
	await _put(d.spots["under"], 0.0)
	Input.action_press("jump")
	for i in 500:
		if ember.is_on_floor() and i % 20 == 19:
			Input.action_release("jump")
			await _frames(2)
			Input.action_press("jump")
		await get_tree().physics_frame
		if ember.global_position.y > 0.9:
			break
	await _toward(AshGlasshouse.WEST + Vector3(4.2, 0, 0.6), 200, 0.6)
	Input.action_release("jump")
	await _frames(30)
	check("glass: the draught carries her up out of the hole", ember.global_position.y > -0.3 and ember.is_on_floor(), "%s" % ember.global_position)
	await _way([Vector3(-15.0, 0, -17.5), Vector3(-10.5, 0, -17.5), Vector3(-6.0, 0, -18.5), Vector3(-1.0, 0, -22.5), d.spots["north"]], 500, 0.7)
	check("glass: one key is not enough", await _use("locks") and (await _read()).contains("one of the two locks") and not d.done("north"))


func _part_eyes() -> void:
	GameState.flags["dng_glasshouse"] = {"plug": true}
	GameState.flags["al_bake_told"] = true
	var d: AshGlasshouse = await _glass()
	# window first, light after
	await _put(d.spots["port_east"], PI * 0.5)
	await _burst()
	check("eyes: the east window bakes, and nothing happens yet", (d.ports["east"] as AshBake).state == AshBake.GLASS and not d.done("east"))
	await _pound((d.ports["east"] as AshBake).global_position)
	await _frames(30)
	var broke: bool = (d.ports["east"] as AshBake).state == AshBake.OPEN
	await _frames(200)
	check("eyes: broken, it silts up again", broke and (d.ports["east"] as AshBake).state == AshBake.ASH)
	await _burst()
	await _put(d.spots["mirror"], PI)
	for i in 3:
		await _use("mirror")
		await _frames(60)
	check("eyes: the mirror turned to it opens the shutter", d.aim == 3 and d.done("east"))
	await _read()
	await _frames(170)
	await _put(Vector3(8.0, 0.2, -17.5), PI * 0.5)
	await _way([Vector3(10.5, 0, -17.5), Vector3(15.0, 0, -17.5), Vector3(16.4, 0, -16.2)], 500, 0.6)
	check("eyes: she can walk in", ember.global_position.x > 15.5, "%s" % ember.global_position)
	await _frames(60)
	# the ones that do not look at her
	var odd := Vector3.ZERO
	var n := 0
	for i2 in d._eye_at.size():
		var xf: Transform3D = d._eyes.get_instance_transform(i2)
		var to_her: Vector3 = (ember.global_position + Vector3(0, 1.45, 0) - xf.origin).normalized()
		if xf.basis.z.normalized().dot(to_her) < 0.9:
			odd += xf.basis.z.normalized()
			n += 1
	var best := -1
	var best_d := -9.0
	for i3 in 4:
		var way: Vector3 = (d.panels[i3].global_position - AshGlasshouse.EAST - Vector3(5.4, 1.4, 0.3)).normalized()
		if way.dot(odd.normalized()) > best_d:
			best_d = way.dot(odd.normalized())
			best = i3
	check("eyes: one row looks somewhere else, and it is at the right cupboard", n >= 4 and best == 2, "%d eyes, cupboard %d" % [n, best])
	await _put(d.spots["panel2"], 0.0)
	await _toward(d.panels[2].global_position, 60, 1.3)
	check("eyes: nothing can be taken through the ash", not GameState.prompt_text.contains("chest"), GameState.prompt_text)
	await _burst()
	await _pound(d.panels[2].global_position)
	check("eyes: baked and broken", d.panels[2].state == AshBake.OPEN)
	await _put(d.spots["chest_e"], 0.0)
	check("eyes: the key", await _use("chest"))
	await _read()
	check("eyes: ...in hand", GameState.keys == 1 and d.done("key_e"))
	for i4: int in [0, 1, 3]:
		await _put(d.spots["panel%d" % i4], 0.0)
		await _toward(d.panels[i4].global_position, 60, 1.3)
		await _burst()
		await _pound(d.panels[i4].global_position)
		await _read()
	check("eyes: the wrong ones hold noses, a jar, and nobody", d.panels[0].state == AshBake.OPEN and GameState.sunstones >= 25 and d.panels[3].state == AshBake.OPEN)


## The order nobody collected, fought as a player would: keep off, burn it, come down on it.
func _part_order() -> void:
	GameState.flags["dng_glasshouse"] = {"plug": true, "west": true, "east": true, "pit": true, "key_w": true, "key_e": true, "east_key": true}
	var d: AshGlasshouse = await _glass()
	check("order: two keys in hand", GameState.keys == 2, "%d" % GameState.keys)
	await _put(d.spots["north"], PI)
	check("order: both locks turn", await _use("locks"))
	await _read()
	await _frames(110)
	check("order: and the keys are spent", d.done("north") and GameState.keys == 0)
	await _way([Vector3(0, 0, -29.0), Vector3(0, 0, -33.0)], 400, 0.6)
	check("order: she can walk in", ember.global_position.z < -32.0, "%s" % ember.global_position)
	var o: AshOrder = d.order
	var hit0: int = o.hp
	var said := ""
	for i in 60:
		if o.state == "walk":
			break
		said += await _read()
		await _frames(5)
	check("order: it was standing there", heard.contains("NOT COLLECTED"))
	await _toward(o.global_position, 200, 1.7)
	await _press("attack")
	await _frames(30)
	said += await _read()
	check("order: a sword goes through it", o.hp == hit0 and said.contains("runs shut"))
	var low: int = GameState.hearts
	for k in 5200:
		if not is_instance_valid(o) or o.dying:
			break
		if GameState.message_text != "":
			said += await _read()
		low = mini(low, GameState.hearts)
		var to: Vector3 = o.global_position - ember.global_position
		to.y = 0.0
		if o.glassy:
			if to.length() > 1.7:
				await _toward(o.global_position, 12, 1.6)
			else:
				await _pound(o.global_position)
		elif o.state in ["walk", "raise", "wake", "strike"] and to.length() < 4.0 and ember._flare_cd <= 0.0:
			await _press("flare", 34)
			await _frames(2)
		elif to.length() < 3.4 or o.state == "sunk":
			var away: Vector3 = ember.global_position - to.normalized() * 3.0
			if Vector2(away.x, away.z + 39.5).length() > 6.5:
				away = Vector3(to.z, 0, -to.x).normalized() * 3.0 + ember.global_position
			await _toward(away, 14, 0.4)
		else:
			await _frames(3)
	await _frames(60)
	said += await _read()
	check("order: three times broken, it comes down", not is_instance_valid(o) or o.dying, "hp %d, %s, lowest %d of %d hearts" % [o.hp if is_instance_valid(o) else 0, o.state if is_instance_valid(o) else "gone", low, GameState.max_hearts])
	if OS.get_cmdline_user_args().has("why"):
		print(heard)
	check("order: the third time it had been altered", heard.contains("your height"))
	check("order: there is something in the pieces", d.shard.visible and d.done("order"))
	await _way([d.shard.global_position], 300, 0.7)
	check("order: it can be picked up", await _use("Pick it up"))
	await _read()
	check("order: ...a shard", GameState.shards == 1 and d.done("shard"))
	went.clear()
	await _way([Vector3(0, 0, -33.0), Vector3(0, 0, -24.0), Vector3(2.4, 0, -17.5), Vector3(0, 0, -11.0), Vector3(0, 0, 0), Vector3(0, 0, 7.4)], 700, 0.9)
	check("order: and she can walk all the way out", went.has("ashlands"), "%s" % ember.global_position)
	while main._busy:
		await get_tree().process_frame


func _part_ghkeep() -> void:
	# half-way, saved, and in again: everything opened is still open, and every key counted once
	for e: Array in [[["plug"], 0], [["plug", "west"], 0], [["plug", "west", "pit", "key_w"], 1], [["plug", "west", "east", "pit", "key_w", "east_key"], 1], [["plug", "west", "east", "pit", "key_w", "key_e", "east_key"], 2], [["plug", "west", "east", "pit", "key_w", "key_e", "east_key", "north"], 0], [["plug", "west", "east", "pit", "key_w", "key_e", "east_key", "north", "order"], 0]]:
		var rec: Dictionary = {}
		for id: String in e[0]:
			rec[id] = true
		GameState.flags["dng_glasshouse"] = rec
		GameState.save_path = "user://test_ashlands_gh.json"
		GameState.dungeon = "glasshouse"
		GameState.save_game()
		GameState.flags = {}
		GameState.load_game()
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_ashlands_gh.json"))
		GameState.save_path = GameState.SAVE_PATH
		var d: AshGlasshouse = await _glass("")
		var way: Array = [Vector3(0, 0, -7.0), Vector3(2.2, 0, -14.0)]
		if rec.has("west"):
			way.append_array([Vector3(-2.4, 0, -14.6), Vector3(-8, 0, -17.5), Vector3(-15.8, 0, -17.5), Vector3(-8, 0, -17.5), Vector3(-2.6, 0, -20.0)])
		if rec.has("east"):
			way.append_array([Vector3(2.6, 0, -20.0), Vector3(8, 0, -17.5), Vector3(15.8, 0, -17.5), Vector3(8, 0, -17.5), Vector3(2.6, 0, -20.0)])
		if rec.has("north"):
			way.append_array([Vector3(0, 0, -24.5), Vector3(0, 0, -32.0)])
		_quiet_foes()
		await _frames(2)
		var left: float = await _way(way, 600, 0.9)
		check("ghkeep: %d done: the way is open, %d keys in hand" % [rec.size(), int(e[1])], left < 1.0 and GameState.keys == int(e[1]), "%d keys, at %s" % [GameState.keys, ember.global_position])
		if rec.has("order"):
			check("ghkeep: left lying, the shard is still there", d.shard.visible)
	# down the hole by falling, with no key taken, and out
	GameState.flags["dng_glasshouse"] = {"plug": true, "west": true, "pit": true}
	var d2: AshGlasshouse = await _glass()
	await _put(AshGlasshouse.WEST + Vector3(0, 0.6, 0))
	await _frames(90)
	var h: int = GameState.hearts
	check("ghkeep: falling down the hole does no harm", ember.global_position.y < -5.0 and ember.is_on_floor() and h == GameState.max_hearts, "%s" % ember.global_position)
	check("ghkeep: the box is still shut", not (d2.get_node("ChestW") as Chest).taken)
	GameState.hearts = 1
	ember.hurt(3, ember.global_position + Vector3(1, 0, 0))
	await _frames(20)
	await _read()
	check("ghkeep: struck down, she gets up at the last good place", ember.global_position.y > -0.5, "%s" % ember.global_position)


# ---------------------------------------------------------------- does everything stand on something?

func _part_rest() -> void:
	for state: Array in [["at rest", {}], ["with the last fire lit", {"al_fire": 4}], ["afterwards", {"al_tree": true, "al_out": true, "al_letter": 3, "al_tea": 2, "al_watch0": true, "al_watch1": true, "al_watch2": true}]]:
		_fresh()
		GameState.flags["al_arrived"] = true
		for f: String in state[1]:
			GameState.flags[f] = state[1][f]
		await _enter()
		await _probe(str(state[0]))
	_fresh()
	GameState.flags["dng_glasshouse"] = {"plug": true, "east_key": true}
	await _glass()
	await _probe("under the kiln")


func _probe(name_: String) -> void:
	for i in 60:
		GameState.clear_all_messages()
		await get_tree().physics_frame
	var probe: Node = load("res://tools/test_rest.gd").new()
	probe.set("main", main)
	var things: Array = []
	probe.call("_gather", main.area, things)
	var bad := 0
	for t: Node3D in things:
		if main.area is Ashlands and g.ash_at(t.global_position.x, t.global_position.z) > 1.0 and t.global_position.y < g.height_at(t.global_position.x, t.global_position.z) - 0.9:
			continue                       # (under the ash, for the moment)
		var why: String = probe.call("_look", t)
		if why != "":
			bad += 1
			print("     %s at %s: %s" % [probe.call("_kind", t), t.global_position, why])
	check("rest: %s, %d things, all standing on something" % [name_, things.size()], bad == 0)
	probe.free()


func _part_fps() -> void:
	GameState.flags["al_arrived"] = true
	await _enter()
	for e: Array in [["the gate", L.GATE], ["Lamp Row", Vector2(18, -34)], ["Dorcas", L.HOME + Vector2(-9, 3)], ["the dead wood", L.WOOD], ["the glass", L.GLASS + Vector2(5, 5)], ["the hall", L.HALL], ["the chairs", L.CHAIRS], ["the Snag", L.TREE + Vector2(20, -20)], ["the boat", L.BOAT + Vector2(8, 0)]]:
		await _put(_on(e[1]))
		rig.pitch = 0.0
		await _frames(20)
		var t: int = Time.get_ticks_usec()
		for i in 240:
			rig.yaw += TAU / 240.0
			await get_tree().process_frame
		print("     %-14s %.0f frames a second, turning a full circle; %d draw calls" % [e[0], 240e6 / (Time.get_ticks_usec() - t), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	await _put(_on(Vector2(10, 0)))
	var worst := 0
	for i2 in 4:
		g.light(i2)
		GameState.flags["al_seen_f%d" % (i2 + 1)] = true
		var last: int = Time.get_ticks_usec()
		var t2: int = last
		var n := 0
		while g.k < 1.0 and n < 4000:
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			worst = maxi(worst, now - last)
			last = now
			n += 1
		print("     the ash moving to fire %d: %.0f frames a second" % [i2 + 1, n * 1e6 / (last - t2)])
	print("     worst single frame while it moves: %.0f ms" % (worst / 1000.0))
	await _glass()
	GameState.flags["dng_glasshouse"] = {"plug": true}
	for e2: Array in [["the shop", Vector3(0, 0.3, 1)], ["the kiln", Vector3(3, 0.3, -14)]]:
		await _put(e2[1])
		var t3: int = Time.get_ticks_usec()
		for i3 in 240:
			rig.yaw += TAU / 240.0
			await get_tree().process_frame
		print("     %-14s %.0f frames a second" % [e2[0], 240e6 / (Time.get_ticks_usec() - t3)])


# ---------------------------------------------------------------- does her footing hold on everything that leans?

func _part_tilt() -> void:
	GameState.flags["al_arrived"] = true
	await _enter()
	_quiet_foes()
	var bad := 0
	var tops: Dictionary = {"the boat's deck": g.stuff.boat_deck, "the boat's deckhouse": g.stuff.boat_deck + Vector3(0.6, 2.4, 2.2), "the lighthouse gallery": g.spots["gallery"][0], "a lamp post": L.firm(Vector2(-10.5, -38.4)) + Vector3(-0.3, 4.6, 0), "a column": L.firm(Vector2(-3.4, 47.4)) + Vector3(0, 7.5, 0), "a rib": L.firm(L.WHALE) + Vector3(0, 7.0, 0), "the clock": L.firm(L.CLOCK) + Vector3(0, 6.2, 0), "a roof": L.firm(Vector2(-1.6, -22.4)) + Vector3(1.0, 9.0, 0.8), "the lintel": L.firm(L.GATE + L.GATE.normalized() * 5.6) + Vector3(0, 9.8, 0), "the viaduct": Vector3(-139, 17.5, -4), "the hand's palm": g.spots["palm"][0], "a doorframe": L.firm(L.DOORS) + Vector3(0, 3.4, 0)}
	for id: String in tops:
		var least := 99.0
		for a in 8:
			await _put((tops[id] as Vector3) + Vector3(0, 0.3, 0))
			await _frames(20)
			var p: Vector3 = ember.global_position
			var went_ := 0.0
			Input.action_press("move_forward")
			for k in 40:
				rig.yaw = a * TAU / 8.0
				if k == 20:
					Input.action_press("jump")
				elif k == 24:
					Input.action_release("jump")
				await get_tree().physics_frame
				went_ = maxf(went_, p.distance_to(ember.global_position))
			Input.action_release("move_forward")
			await _frames(20)
			least = minf(least, went_)
		if least < 0.45:
			bad += 1
			print("     on %s: moved only %.2f" % [id, least])
	check("tilt: on everything that leans she can walk and jump, whichever way she turns", bad == 0)
