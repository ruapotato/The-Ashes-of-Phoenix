extends Node
## The Rising Canyon, with real inputs.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_canyon.tscn -- play [parts]
## Parts (independent, may run side by side): PARTS below; "fps" needs a window.
## Add "shots" (and drop --headless) for review pictures in res://screens/canyon_*.png; "shots 03 11" for some of them, "night"
## for the same at night. "eye=x,y,z,tx,ty,tz" looks from anywhere (screens/canyon_eye_N.png), "flags=a,b" sets flags first.

const L := preload("res://scripts/world/canyon_land.gd")
const K := preload("res://scripts/world/canyon_kit.gd")

var fails := 0
var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var g: Canyon
var went: Array[String] = []             # areas asked for that main does not know yet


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


## Puts the canyon in place the way main.goto would.
func _enter(prev: String = "") -> void:
	Input.action_release("move_forward")
	Input.action_release("jump")
	while main._busy:
		await get_tree().process_frame
	if g != null and is_instance_valid(g):
		main.area = null
	for c in main.get_children():
		if c is Outdoor or c is Dungeon or c is Interior:
			main.remove_child(c)
			c.free()
	g = Canyon.new()
	g.name = "Area"
	main.area = g
	main.area_name = "canyon"
	main.add_child(g)
	var s: Array = g.spawn_for(prev)
	ember.global_position = s[0]
	ember.rotation.y = s[1]
	ember.velocity = Vector3.ZERO
	ember.frozen = false
	rig.global_position = ember.global_position + Vector3(0, 1.35, 0)
	rig.yaw = float(s[1]) + PI
	main._apply_mood(g.mood)
	main._apply_time()
	GameState.area = "canyon"
	went.clear()
	await _frames(12)


func _fresh() -> void:
	for k: String in GameState.flags.keys():
		if k.begins_with("cn_") or k.begins_with("cache_cn") or k.begins_with("q_vanes") or k.begins_with("q_oldkite") or k == "aerie_done" or k == "freed_canyon_gallery":
			GameState.flags.erase(k)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true}
	GameState.max_hearts = 6
	GameState.sunstones = 0
	GameState.shards = 0
	GameState.heal_full()


func _quiet_foes() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if g.is_ancestor_of(e):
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


## Off the earwig, before anything else is asked of her.
func _down() -> void:
	if ember.is_mounted():
		ember.mount.call("eject")
	await _frames(30)


func _flat(at: Vector3) -> float:
	return Vector2(at.x - ember.global_position.x, at.z - ember.global_position.z).length()


func _toward(at: Vector3, k: int, near: float = 0.7) -> float:
	Input.action_press("move_forward")
	for i in k:
		var d: Vector3 = at - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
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
	for i in 60:
		if GameState.message_text == "":
			break
		all += GameState.message_text + "\n"
		GameState.clear_message()
		await _frames(1)
	await _frames(16)
	return all


## Jumps, opens her wings, and steers for a place until she lands (or for k frames). Reads whatever is said on the way.
func _fly(to: Vector3, k: int = 900, run_up: int = 6) -> void:
	var d: Vector3 = to - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)
	Input.action_press("move_forward")
	await _frames(run_up)
	Input.action_press("jump")
	var down := 0
	for i in k:
		d = to - ember.global_position
		if Vector2(d.x, d.z).length() > 0.9:
			rig.yaw = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		if GameState.message_text != "":
			Input.action_release("jump")
			GameState.clear_all_messages()
			await _frames(2)
			Input.action_press("jump")
		await get_tree().physics_frame
		down = down + 1 if ember.is_on_floor() else 0
		if i > 25 and down > 2:
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(10)


## Stands by a mouth, jumps into its wind, and rides it as high as it goes. Returns how high.
func _ride(i: int, enough: float = INF) -> float:
	var m: Vector3 = g.breath.mouths[i]
	var top := -INF
	Input.action_press("jump")
	for k in 900:
		var d: Vector3 = m - ember.global_position
		if Vector2(d.x, d.z).length() > 0.5:
			rig.yaw = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		if ember.is_on_floor() and k % 14 == 13:      # (she came down before her wings were open: again)
			Input.action_release("jump")
			await get_tree().physics_frame
			Input.action_press("jump")
		await get_tree().physics_frame
		if ember.global_position.y > top + 0.01:
			top = ember.global_position.y
		elif k > 240 and ember.global_position.y > CanyonBreath.TOPS[i] - 4.0:
			break
		if top > enough:
			break
	return top


## From the top of a ride (jump still held): on to somewhere, without touching the ground first.
func _glide_on(to: Vector3, k: int = 1200) -> void:
	for i in k:
		var d: Vector3 = to - ember.global_position
		if Vector2(d.x, d.z).length() > 0.9:
			rig.yaw = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		await get_tree().physics_frame
		if i > 10 and ember.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(10)


## Looks at a broken thing and mends it (or lets it go), with the button.
func _mend(b: Broken) -> bool:
	var was: bool = b.on
	var at: Vector3 = b.to_global(b.centre)
	var d: Vector3 = at - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)
	rig.pitch = -0.15
	await _frames(25)
	await _press("rekindle")
	await _frames(75)
	return b.on != was


const PARTS: Array[String] = ["build", "way", "road", "wrong", "flights", "updraft", "secrets", "camp", "keep", "edge", "after", "rest", "link"]

func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	add_to_group("main")
	await _frames(40)
	ember = main.player
	rig = main.rig
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	WorldLife.weather = "clear"
	WorldLife.weather_left = 9999.0
	_fresh()
	await _frames(5)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("flags="):
			for f in a.substr(6).split(","):
				GameState.flags[f] = true
		elif a.begins_with("hour="):
			GameState.set_time(float(a.substr(5)))
	if args.has("field"):
		await _enter_field()
	if Array(args).any(func(x: String) -> bool: return x.begins_with("eye=") or x.begins_with("in=")):
		await _eyes(args)
	elif args.has("shots"):
		await _shots(args)
	else:
		var asked: Array = Array(args).filter(func(x: String) -> bool: return PARTS.has(x) or x == "fps")
		for part: String in (PARTS if asked.is_empty() else asked):
			print("--- ", part)
			_fresh()
			await (Callable(self, "_part_" + part)).call()
		print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


## Sunreach Field with the mouth in it (put there if the field has not been taught to do it itself).
func _enter_field() -> CanyonMouth:
	await main.goto("field", true)
	await _frames(5)
	var f: Field = main.area
	var m := f.get_node_or_null("CanyonMouth") as CanyonMouth
	if m == null:
		m = CanyonMouth.new(f)
		f.add_child(m)
		var w: WorldField = f.get_node("WorldField")
		w.set_physics_process(false)            # (the push it used to have)
		w._wind_fx.visible = false
	await _frames(5)
	GameState.clear_all_messages()
	return m


func _eyes(args: PackedStringArray) -> void:
	if not args.has("field"):
		await _enter()
	main.hud.visible = false
	var n := 0
	for a in args:
		if a.begins_with("eye="):
			var e: PackedFloat64Array = a.substr(4).split_floats(",")
			await _still("eye_%d" % n, Vector3(e[0], e[1], e[2]), Vector3(e[3], e[4], e[5]), e[6] if e.size() > 6 else 60.0)
			n += 1
		elif a.begins_with("in="):                 # in=slot,x,y,z,tx,ty,tz: in the frame of an opening
			var w: PackedStringArray = a.substr(3).split(",")
			var v: Array = Array(w).slice(1).map(func(x: String) -> float: return float(x))
			var fr: Transform3D = CanyonPlaces.frame(w[0])
			await _still("eye_%d" % n, fr * Vector3(v[0], v[1], v[2]), fr * Vector3(v[3], v[4], v[5]), 65.0)
			n += 1


func _snap(name_: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/canyon_%s.png" % name_)
	print("saved ", name_)


## From a camera of its own, nobody and nothing in front of it.
func _still(name_: String, from: Vector3, to: Vector3, fov: float = 55.0) -> void:
	ember.frozen = true
	ember.visible = false
	ember.global_position = from
	GameState.clear_all_messages()
	var cam := Camera3D.new()
	cam.fov = fov
	cam.far = 900.0
	add_child(cam)
	cam.look_at_from_position(from, to)
	cam.make_current()
	main.hud.visible = false
	for i in 40:
		ember.global_position = from
		await get_tree().physics_frame
	await _snap(name_)
	main.hud.visible = true
	ember.visible = true
	ember.frozen = false
	rig.camera.make_current()
	cam.queue_free()


# ---------------------------------------------------------------- building

func _part_build() -> void:
	var t: int = Time.get_ticks_msec()
	var w := Canyon.new()
	print("     built in %d ms, %d children" % [Time.get_ticks_msec() - t, w.get_child_count()])
	w.free()
	t = Time.get_ticks_msec()
	await _enter("field")
	var ms: int = Time.get_ticks_msec() - t
	check("built and entered in under two seconds", ms < 2000, "%d ms" % ms)
	check("she arrives on her feet, in the dry", ember.is_on_floor() and ember.global_position.y > 0.4 and not ember.swimming, "%s" % ember.global_position)
	check("Flick has something to say", (await _read()).contains("falling UP"))
	check("and there is something to do", GameState.objective.contains("door"), GameState.objective)
	# what height_at says is what she stands on
	var worst := 0.0
	var where := Vector3.ZERO
	var space := g.get_world_3d().direct_space_state
	for i in 700:
		var side: int = i % 2
		var z: float = -124.0 + i * 0.34
		var b: int = (i / 2) % 3
		var p: Vector3 = L.bank(side, z, 0.1 + 0.8 * fposmod(i * 0.37, 1.0))
		if i % 4 > 1:
			if L.tab((L.W_D if side == L.WEST else L.E_D)[b], z) < 3.0:
				continue
			p = L.bench(side, b, z, 0.15 + 0.7 * fposmod(i * 0.37, 1.0))
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 3.0, 0), 1)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty() or not (hit["collider"] as Node).has_meta("nobake"):
			continue                       # (something is standing there)
		var off: float = absf((hit["position"] as Vector3).y - p.y)
		if off > worst:
			worst = off
			where = p
	check("height_at is the ground, to a hand's breadth", worst < 0.2, "%.2f at %s" % [worst, where])


func _part_fps() -> void:
	await _enter()
	for e: Array in [["arrival", L.bank(L.WEST, 128.0, 0.6)], ["the river", L.bank(L.WEST, 76.0, 0.5)], ["camp", L.bench(L.WEST, 0, 44.0, 0.4)], ["garden", L.bench(L.EAST, 0, -8.0, 0.5)], ["narrows", L.bank(L.WEST, -60.0, 0.5)], ["head wall", L.bank(L.WEST, -104.0, 0.4)], ["door", L.bench(L.HEAD, 1, 3.0, 0.2)], ["rim", L.bench(L.WEST, 2, 40.0, 0.5)]]:
		await _put((e[1] as Vector3) + Vector3(0, 0.4, 0))
		rig.pitch = 0.0
		var t: int = Time.get_ticks_usec()
		for i in 240:
			rig.yaw += TAU / 240.0
			await get_tree().process_frame
		print("     %-12s %.0f frames a second, turning a full circle; %d draw calls" % [e[0], 240e6 / (Time.get_ticks_usec() - t), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


# ---------------------------------------------------------------- the way in, out in the field

func _lull(m: CanyonMouth) -> void:
	for i in 800:
		await get_tree().physics_frame
		var ph: float = fposmod(m.wind._t + m.wind.phase, m.wind.pulse.x + m.wind.pulse.y) - m.wind.pulse.x
		if ph > 0.45 and ph < 0.75:
			return


func _part_way() -> void:
	went.clear()
	var m: CanyonMouth = await _enter_field()
	var f: Field = main.area
	var on := func(x: float, z: float) -> Vector3: return Vector3(x, f.height_at(x, z) + 0.2, z)
	# without rekindle she gets nowhere, and is told why
	GameState.items.erase("rekindle")
	await _put(on.call(254.5, -371.0), PI)
	var best := 0.0
	Input.action_press("move_forward")
	for i in 900:
		rig.yaw = 0.0
		if GameState.message_text != "":
			GameState.clear_all_messages()
		await get_tree().physics_frame
		best = minf(best, ember.global_position.z)
	Input.action_release("move_forward")
	check("way: running at it for fifteen seconds gets her nowhere", best > -398.0 and ember.global_position.z > -394.0, "furthest z %.1f, now %.1f" % [best, ember.global_position.z])
	Input.action_press("move_forward")
	best = 0.0
	for i2 in 900:
		rig.yaw = 0.0
		GameState.clear_all_messages()
		if i2 % 70 == 0:
			Input.action_press("ash")
		elif i2 % 70 == 4:
			Input.action_release("ash")
		await get_tree().physics_frame
		best = minf(best, ember.global_position.z)
	Input.action_release("move_forward")
	Input.action_release("ash")
	check("way: nor as ash", best > -399.0, "furthest z %.1f" % best)
	GameState.items["rekindle"] = true
	await _frames(170)
	await _put(m.plum.global_position + Vector3(0.9, 0.2, 1.2), PI + 0.6)
	check("way: the surveyor can be asked", await _use("Talk"))
	check("way: ...and knows about the walls", (await _read()).contains("hide behind"))
	await _put(m.walls[0].global_position + Vector3(1.2, 0.3, 4.4), PI)
	check("way: the stones can be looked at", await _use("fallen stones"))
	check("way: ...and say what to do", (await _read()).contains("if it wasn't broken"))
	# wall to wall, by the button and on her feet
	await _put(on.call(255.0, -374.0), PI)
	var made := 0
	for i3 in 3:
		var w: Broken = m.walls[i3]
		await _lull(m)
		var at: Vector3 = w.to_global(w.centre)
		var d: Vector3 = at - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		await _frames(8)
		await _press("rekindle")
		if not w.on:
			break
		made += 1
		var safe: Vector3 = w.global_position + Vector3(0, 0, 1.5)
		await _toward(safe, 170, 0.5)
		if OS.get_cmdline_user_args().has("why"):
			print("     at %s, wanted %s; frozen %s, said '%s', wind %.2f, touching %d %s" % [ember.global_position, safe, ember.frozen, GameState.message_text, m.wind.strength, ember.get_slide_collision_count(), ember.get_slide_collision(ember.get_slide_collision_count() - 1).get_collider() if ember.get_slide_collision_count() > 0 else null])
		GameState.clear_all_messages()
		await _frames(330)                       # a whole breath, standing there
		GameState.clear_all_messages()
		check("way: behind wall %d she keeps her place through a whole breath" % (i3 + 1), _flat(safe) < 1.2, "%.1f off" % _flat(safe))
		if i3 == 1:
			check("way: the one before has fallen", not m.walls[0].on)
			# the egg, left here; then out into it and back
			await _press("egg")
			var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
			check("way: an egg stays put behind a wall", egg != null)
			await _toward(on.call(250.6, -386.8), 100)
			for i4 in 900:
				GameState.clear_all_messages()
				await get_tree().physics_frame
				if ember.global_position.z > -377.0:
					break
			check("way: out in the open she is thrown back down", ember.global_position.z > -379.0, "z %.1f" % ember.global_position.z)
			await _press("egg")
			await _frames(50)
			check("way: ...and the egg brings her back", _flat(safe) < 2.0, "%.1f off" % _flat(safe))
	check("way: all three went up", made == 3)
	await _lull(m)
	await _toward(on.call(255.9, -393.8), 60, 0.4)
	await _toward(Vector3(256.0, 0, -400.6), 260, 0.5)
	check("way: up out of the wind", ember.global_position.z < -399.0, "z %.1f" % ember.global_position.z)
	check("way: the vane can be turned", await _use("vane"))
	check("way: ...and there was a handle", (await _read()).contains("HANDLE"))
	await _put(on.call(254.5, -371.0), PI)
	went.clear()
	await _way([on.call(259.0, -379.0), on.call(259.0, -389.0), on.call(256.4, -396.0), on.call(254.6, -399.4)], 500)
	check("way: afterwards she can simply walk up", ember.global_position.z < -397.0, "z %.1f" % ember.global_position.z)
	await _toward(on.call(254.0, -405.0), 200, 0.3)
	check("way: and in", went.has("canyon"))
	while main._busy:
		await get_tree().process_frame
	# a save, and Pinch
	GameState.flags["earwig"] = true
	m = await _enter_field()
	f = main.area
	check("way: the wind stays off", not m.wind.blowing() and GameState.flag("cn_mouth"))
	var on2 := func(x: float, z: float) -> Vector3: return Vector3(x, f.height_at(x, z) + 0.2, z)
	var out: Array = CanyonMouth.way_out(f)
	await _put(out[0], out[1])
	check("way: she comes out on her feet", ember.is_on_floor() and _flat(out[0]) < 0.6)
	went.clear()
	await _frames(60)
	check("way: ...and is not sent straight back", not went.has("canyon"))
	var pinch: Earwig = null
	for e in get_tree().get_nodes_in_group("earwig"):
		if f.is_ancestor_of(e) and (e as Earwig).tame:
			pinch = e as Earwig
	if pinch != null:
		pinch.global_position = on2.call(254.5, -371.0)
		pinch.seat_now(ember)
		await _frames(20)
		await _way([on2.call(259.0, -379.0), on2.call(259.0, -389.0), on2.call(256.4, -396.0), on2.call(254.6, -399.4)], 400, 1.8)
		await _toward(on2.call(254.0, -405.0), 200, 0.3)
		check("way: Pinch goes in too", went.has("canyon"), "%s" % ember.global_position)
		while main._busy:
			await get_tree().process_frame
		await _enter("field")
		await _read()
		await _frames(30)
		check("way: ...and comes out the other side with her still on", ember.is_mounted() and ember.global_position.distance_to(g.spawn_for("field")[0]) < 3.0, "%s, mounted %s" % [ember.global_position, ember.is_mounted()])
		await _down()
	else:
		check("way: Pinch is there", false)
	GameState.flags.erase("earwig")


# ---------------------------------------------------------------- the main thread

func _part_road() -> void:
	await _enter("field")
	_quiet_foes()
	await _read()
	await _put(g.spots["hettie"][0] + Vector3(0.8, 0.2, 1.1), PI)
	await _use("Talk")
	check("Hettie knows about the door", (await _read()).contains("Aerie") and GameState.flag("cn_met"))
	await _use("Talk")
	check("...and about the one breath", (await _read()).contains("first door it finds open"))
	check("the goal points at the Kettle", GameState.objective.contains("Kettle"), GameState.objective)
	# from the river, the Kettle lifts her to the camp
	await _put(g.breath.mouths[0] + Vector3(3.0, 0.4, 1.0))
	check("the Kettle has the wind", g.breath.now == 0 and g.breath.columns[0].blowing())
	check("its collar can be read", await _use("collar"))
	check("...and says the rule", (await _read()).contains("FIRST DOOR"))
	var y: float = await _ride(0)
	check("the Kettle's wind lifts her over the camp", y > 19.0, "%.1f" % y)
	await _glide_on(L.bench(L.WEST, 0, 53.0, 0.3))
	check("...and she can land there", absf(ember.global_position.y - 16.0) < 0.6, "%s" % ember.global_position)
	# the lid
	await _put(g.breath.mouths[0] + Vector3(4.2, 0.4, 1.0))
	check("the lid goes back on", await _mend(g.breath.kettle))
	check("...and somebody notices", (await _read()).contains("another door"))
	check("the wind is at the Reed", g.breath.now == 1)
	await _frames(60)
	check("the Kettle is dead", not g.breath.columns[0].blowing() and g.breath.columns[1].blowing())
	check("the goal says where to", GameState.objective.contains("Reed"))
	# across the river on foot, by the stepping stones
	await _way([L.bank(L.WEST, 40.0, 0.4), L.bank(L.WEST, 27.0, 0.25), L.bank(L.EAST, 27.0, 0.25), L.bank(L.EAST, 13.0, 0.4)], 900)
	check("she can walk (or wade) to the Reed", _flat(g.breath.mouths[1]) < 9.0, "%.1f" % _flat(g.breath.mouths[1]))
	y = await _ride(1)
	check("the Reed lifts her", y > 31.0, "%.1f" % y)
	await _glide_on(L.bench(L.EAST, 1, 3.0, 0.4))
	check("...to its ledge", absf(ember.global_position.y - 27.0) < 0.7, "%s" % ember.global_position)
	# bars
	await _toward(g.spots["lever"][0], 100, 0.4)
	check("the bars stop her", ember.global_position.distance_to(g.spots["lever"][0]) > 1.8)
	await _put(g.spots["room_door"][0] + Vector3(0, 0.2, 0))
	Input.action_press("move_forward")
	await _press("ash")
	for i in 110:
		var d: Vector3 = (g.spots["lever"][0] as Vector3) - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		if _flat(g.spots["lever"][0]) < 0.4:
			break
	Input.action_release("move_forward")
	await _frames(100)
	check("as ash she is through", ember.global_position.distance_to(g.spots["lever"][0]) < 1.2, "%.1f" % ember.global_position.distance_to(g.spots["lever"][0]))
	await _toward(g.spots["room_painting"][0], 60, 0.4)
	check("the painting can be looked at", await _use("painting"))
	check("...and is instructions", (await _read()).contains("What was she doing"))
	await _toward(g.spots["lever"][0], 80, 0.4)
	check("the stick can be leaned on", await _use("stick"))
	await _read()
	await _frames(30)
	await _read()
	check("the wind is at Grandfather", g.breath.now == 2 and GameState.flag("cn_reed"), "%d" % g.breath.now)
	Input.action_press("move_forward")
	await _press("ash")
	for i2 in 110:
		var d2: Vector3 = (g.spots["room_door"][0] as Vector3) - ember.global_position
		rig.yaw = atan2(-d2.x, -d2.z)
		await get_tree().physics_frame
		if _flat(g.spots["room_door"][0]) < 0.4:
			break
	Input.action_release("move_forward")
	await _frames(100)
	check("and out again", _flat(g.spots["room_door"][0]) < 1.5)
	# the first road of air
	await _put(L.bench(L.EAST, 1, -7.0, 0.35) + Vector3(0, 0.2, 0))
	var lip: Vector3 = L.bench(L.EAST, 1, -8.0, 0.0)
	await _toward(lip, 60, 1.0)
	Input.action_press("move_forward")
	Input.action_press("jump")
	var lost := 0.0
	for i3 in 700:
		var d3: Vector3 = g.breath.mouths[2] - ember.global_position
		rig.yaw = atan2(-d3.x, -d3.z)
		await get_tree().physics_frame
		if _flat(g.breath.mouths[2]) < 2.0:
			break
	lost = 27.0 - ember.global_position.y
	check("the road of air carries her to Grandfather", _flat(g.breath.mouths[2]) < 2.5 and lost < 6.0, "%.1f m lower" % lost)
	y = await _ride(2)
	check("Grandfather lifts her", y > 41.0, "%.1f" % y)
	await _glide_on(L.bench(L.WEST, 1, -56.0, 0.35))
	check("...to his ledge", absf(ember.global_position.y - 37.0) < 0.7, "%s" % ember.global_position)
	# the dish: she will do, but only while she stands in it
	await _toward(g.spots["dish"][0], 200, 0.35)
	await _frames(20)
	await _read()
	check("her own weight shuts him", g.breath.now == 4, "%d" % g.breath.now)
	await _toward(g.spots["dish"][0] + Vector3(-2.2, 0, 0), 100, 0.4)
	await _frames(10)
	check("...only as long as she stays", g.breath.now == 2)
	await _put(g.spots["dish"][0] + Vector3(-0.95, 0.2, 0), PI * 0.5)
	await _press("egg")
	await _frames(40)
	check("the egg will do", g.breath.now == 4 and PhoenixEgg.out(get_tree()) != null, "%d" % g.breath.now)
	await _toward(g.spots["dish"][0] + Vector3(-3.0, 0, 0), 100, 0.4)
	check("...and goes on doing", g.breath.now == 4)
	check("nothing blows anywhere", not g.breath.columns.any(func(w: Wind) -> bool: return w.on))
	# down to the Crown, and fire
	await _toward(L.bench(L.WEST, 1, -52.0, 0.0), 200)
	await _toward(L.at(L.WEST, -78.0, 1.0, 0.0), 8)
	Input.action_press("jump")
	Input.action_press("move_forward")
	for i7 in 1500:
		var aim: Vector3 = L.at(L.WEST, -78.0, 1.0, 0.0) if ember.global_position.z > -76.0 else L.bank(L.WEST, -106.0, 0.4)
		rig.yaw = atan2(-(aim.x - ember.global_position.x), -(aim.z - ember.global_position.z))
		await get_tree().physics_frame
		if i7 > 30 and (ember.is_on_floor() or ember.swimming):
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	check("from there she can glide most of the way to the Crown", ember.global_position.z < -88.0, "%s" % ember.global_position)
	var c: Vector3 = g.breath.mouths[3]
	await _way([L.bank(L.WEST, -106.0, 0.45)], 900)
	await _put(Vector3(c.x + 1.0, g.height_at(c.x + 1.0, c.z + 6.5) + 0.2, c.z + 6.5), PI)
	rig.yaw = 0.0
	await _toward(c + Vector3(0, 0, 4.5), 60, 0.4)
	ember.rotation.y = atan2(c.x - ember.global_position.x, c.z - ember.global_position.z)      # (she faces what she shoots at)
	await _press("flare", 2)
	await _frames(200)
	await _read()
	check("a bolt of fire clears the Crown", GameState.flag("cn_crown") and g.breath.now == 3, "%d" % g.breath.now)
	await _frames(60)
	y = await _ride(3)
	check("the Crown lifts her past the doorstep", y > 53.0, "%.1f" % y)
	went.clear()
	Input.action_press("jump")
	for i4 in 900:
		var d4: Vector3 = Vector3(-2.0, 46, -138.0) - ember.global_position
		rig.yaw = atan2(-d4.x, -d4.z)
		if Vector2(d4.x, d4.z).length() > 0.9:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		await get_tree().physics_frame
		if ember.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	check("...and she lands on it", ember.global_position.y > 45.0 and ember.is_on_floor(), "%s" % ember.global_position)
	for i5 in 700:
		await get_tree().physics_frame
		if GameState.flag("cn_door") and not ember.frozen:
			break
	check("the door opens", GameState.flag("cn_door") and (await _read()).contains("whole tune"))
	check("all four blow now", g.breath.columns.all(func(w: Wind) -> bool: return w.on))
	check("the egg can be called home", PhoenixEgg.out(get_tree()) != null)
	await _press("egg", 45)
	await _frames(10)
	check("...and is, and the wind does not care", PhoenixEgg.out(get_tree()) == null and g.breath.now == 5)
	await _toward(Vector3(0, 46, -150.0), 300, 0.4)
	check("walking in goes to the Aerie", went.has("aerie"), "%s" % ember.global_position)
	while main._busy:
		await get_tree().process_frame
	await _enter("aerie")
	check("coming out, she is on the doorstep", ember.is_on_floor() and ember.global_position.y > 45.0 and ember.global_position.z > -147.0, "%s" % ember.global_position)
	went.clear()
	await _frames(40)
	check("...and is not sent back in", went.is_empty())
	# the long way home
	await _read()                  # (the Aerie said something as she came by: it is a real place now)
	await _toward(L.bench(L.HEAD, 1, 1.0, 0.1), 300, 1.0)
	await _fly(L.bench(L.WEST, 0, 46.0, 0.45), 2400)
	check("the homeward wind takes her back to the camp", ember.global_position.z > 15.0, "%s" % ember.global_position)



# ---------------------------------------------------------------- the wrong way round

## Every combination of hands, and what the wind does about it: nothing can be got stuck.
func _part_wrong() -> void:
	await _enter("field")
	_quiet_foes()
	await _read()
	var b: CanyonBreath = g.breath
	for i in 16:
		var kettle: bool = i & 1
		var reed: bool = i & 2
		var dish: bool = i & 4
		var crown: bool = i & 8
		b.kettle.set_whole(kettle)
		if not kettle:
			b.kettle.set_whole(false)
		GameState.flags["cn_reed"] = reed
		GameState.flags["cn_crown"] = crown
		b.dish.down = dish
		var want: int = 0 if not kettle else (1 if not reed else (2 if not dish else (3 if crown else 4)))
		if b.has_it() != want:
			check("shut %s%s%s crown %s" % [kettle, reed, dish, crown], false, "%d, not %d" % [b.has_it(), want])
	check("sixteen ways of shutting them, and the wind is always at the first door open", fails == 0)
	_fresh()
	await _enter("field")
	_quiet_foes()
	await _read()
	b = g.breath
	# burning the Crown clear too soon does no harm and gives nothing away
	var c: Vector3 = b.mouths[3]
	await _put(c + Vector3(0.5, 0.4, 4.6), PI)
	await _press("flare", 2)
	await _frames(220)
	check("wrong: burnt too early, the Crown is open and has no wind", GameState.flag("cn_crown") and b.now == 0 and (await _read()).contains("there's no wind"))
	# she mends the Kettle, then something else
	await _put(b.mouths[0] + Vector3(4.2, 0.4, 1.0))
	await _mend(b.kettle)
	await _read()
	check("wrong: the Reed blows", b.now == 1)
	await _put(L.bench(L.EAST, 0, -32.5, 0.55) + Vector3(0, 0.2, 0))
	check("wrong: Wilf's bridge can be mended", await _mend(g.places_.span))
	check("wrong: ...and the Kettle lets go", not b.kettle.on and b.now == 0 and (await _read()).contains("one thing at a time"))
	await _frames(60)
	check("wrong: the Reed is dead again", not b.columns[1].blowing())
	# shut the Reed's stick while the Kettle has the wind
	await _put(g.spots["lever"][0] + Vector3(0, 0.2, 0), 0.0)
	await _use("stick")
	check("wrong: the stick works whoever has the wind", (await _read()).contains("not blowing anyway") and b.now == 0)
	await _use("stick")
	await _read()
	check("wrong: and works back", not GameState.flag("cn_reed"))
	# from the river, with everything shut and the Crown choked: nobody is stranded
	_fresh()
	await _enter("field")
	_quiet_foes()
	await _read()
	b = g.breath
	await _put(L.bank(L.WEST, 70.0, 0.6) + Vector3(0, 0.2, 0))
	await _way([L.bank(L.WEST, 108.0, 0.85), L.bench(L.WEST, 0, 101.0, 0.55), L.bench(L.WEST, 0, 82.0, 0.5), L.bench(L.WEST, 0, 66.0, 0.5), L.bench(L.WEST, 0, 54.0, 0.4)], 900)
	check("wrong: the camp can be walked to with no wind at all", absf(ember.global_position.y - 16.0) < 0.7, "%s" % ember.global_position)
	await _way([L.bench(L.WEST, 0, 40.0, 0.25), g.spots["bridge_w"][0], g.spots["bridge_e"][0], L.bench(L.EAST, 0, 30.0, 0.5), L.bench(L.EAST, 0, 18.0, 0.5), L.bench(L.EAST, 0, 8.0, 0.5), L.bench(L.EAST, 0, -3.0, 0.45), L.bench(L.EAST, 0, -24.0, 0.8), L.bench(L.EAST, 0, -42.0, 0.5), L.bench(L.EAST, 0, -52.0, 0.4), L.bank(L.EAST, -60.0, 0.7)], 900)
	check("wrong: over the bridge, down through the garden, and to the river", ember.global_position.y < 4.0 and ember.global_position.z < -55.0, "%s" % ember.global_position)
	# up through the narrows on foot
	await _put(L.bank(L.WEST, -58.0, 0.5) + Vector3(0, 0.2, 0))
	var n: CanyonGust = g.places_.narrows
	var was := Vector3.INF
	for q: Vector3 in g.places_.fins:
		if was != Vector3.INF:
			await _toward(was + Vector3(2.7, 0, 1.4), 60, 0.4)
		was = q
		for w in 400:
			await get_tree().physics_frame
			if fposmod(n._t, 5.6) > 3.05 and fposmod(n._t, 5.6) < 3.4:
				break
		await _way([q + Vector3(2.6, 0, 3.0), q + Vector3(0, 0, 1.6)], 140, 0.6)
		await _frames(170)
		check("wrong: behind a fin she keeps her place", _flat(q + Vector3(0, 0, 1.6)) < 1.6, "%.1f" % _flat(q + Vector3(0, 0, 1.6)))
	await _way([g.places_.fins[2] + Vector3(2.8, 0, 1.0), L.bank(L.WEST, -92.0, 0.4), L.bank(L.WEST, -104.0, 0.5)], 700)
	check("wrong: the Crown can be walked to", ember.global_position.z < -101.0, "%s" % ember.global_position)


# ---------------------------------------------------------------- where wings alone will not take her

## Everything that wants the updraft, tried without it from the best place there is, with all four mouths blowing.
func _part_flights() -> void:
	GameState.flags["cn_door"] = true
	await _enter("field")
	_quiet_foes()
	await _read()
	var pl: CanyonPlaces = g.places_
	await _put(g.breath.mouths[2] + Vector3(2.6, 0.5, 0))
	var y: float = await _ride(2)
	await _glide_on(pl.candle, 900)
	check("flights: the Candle is out of reach without wingbeats", ember.global_position.y < pl.candle.y - 2.0, "from %.1f, ended at %s" % [y, ember.global_position])
	await _put(pl.stair[2] + Vector3(0, 0.3, 0))        # even if she were put on the third shelf
	await _fly(pl.stair[3], 500)
	check("flights: one shelf of the Swallow Stair does not lead to the next", ember.global_position.y < pl.stair[3].y - 2.0, "%.1f" % ember.global_position.y)
	await _put(L.bench(L.WEST, 0, 46.0, 0.6) + Vector3(0, 0.3, 0))
	await _fly(pl.stair[0], 400)
	check("flights: nor does the camp lead to the first", ember.global_position.y < pl.stair[0].y - 2.0, "%.1f" % ember.global_position.y)
	for i: int in [1, 2, 3]:
		await _put(g.breath.mouths[i] + Vector3(2.6, 0.5, 0))
		await _ride(i)
		await _glide_on(pl.arch_top, 1600)
		check("flights: the arch is out of reach from %s" % CanyonBreath.NAMES[i], ember.global_position.y < pl.arch_top.y - 2.0, "%s" % ember.global_position)
	await _put(L.bench(L.HEAD, 1, 5.0, 0.1) + Vector3(0, 0.3, 0))
	await _fly(L.bench(L.WEST, 1, 27.0, 0.4), 2600)
	check("flights: the homeward wind does not reach the stair", ember.global_position.y < 34.0, "%s" % ember.global_position)
	await _put(g.breath.mouths[3] + Vector3(2.6, 0.5, 0))
	await _ride(3)
	await _glide_on(L.bench(L.HEAD, 2, 4.0, 0.3), 700)
	check("flights: nor is the rim to be had from the Crown", ember.global_position.y < 58.5, "%s" % ember.global_position)
	# but these are for anybody: from the Reed, and from Grandfather
	await _put(g.breath.mouths[2] + Vector3(2.6, 0.5, 0))
	await _ride(2)
	await _glide_on(L.bench(L.EAST, 1, -80.0, 0.35), 1200)
	check("flights: the gallery can be had from Grandfather", absf(ember.global_position.y - 24.0) < 0.8, "%s" % ember.global_position)
	await _put(g.breath.mouths[1] + Vector3(2.6, 0.5, 0))
	await _ride(1)
	await _glide_on(L.bench(L.WEST, 0, -33.0, 0.5), 1200)
	check("flights: Wilf's perch can be had from the Reed", absf(ember.global_position.y - 16.0) < 0.8, "%s" % ember.global_position)


## A flight with wingbeats in it: beats whenever she has stopped climbing and is not yet high enough.
func _beat_to(to: Vector3, k: int = 700, out: Vector3 = Vector3.ZERO) -> void:
	var d: Vector3 = to - ember.global_position
	var go: Vector3 = out if out != Vector3.ZERO else to
	rig.yaw = atan2(-(go.x - ember.global_position.x), -(go.z - ember.global_position.z))
	Input.action_press("move_forward")
	await _frames(5)
	Input.action_press("jump")
	await _frames(12)
	var wait := 0
	for i in k:
		var high: bool = ember.global_position.y > to.y + 0.5
		var aim: Vector3 = to if high or out == Vector3.ZERO else out
		d = aim - ember.global_position
		if Vector2(d.x, d.z).length() > 0.6:
			rig.yaw = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		wait -= 1
		if ember.gliding and ember._open_t > 0.13 and ember.velocity.y < 0.3 and not high and ember.beats > 0 and wait <= 0:
			Input.action_release("jump")
			await _frames(3)
			Input.action_press("jump")
			wait = 18
		await get_tree().physics_frame
		if i > 25 and ember.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(10)


func _part_updraft() -> void:
	GameState.flags["cn_door"] = true
	GameState.flags["cn_kite"] = 1
	GameState.items["updraft"] = true
	await _enter("field")
	_quiet_foes()
	await _read()
	var pl: CanyonPlaces = g.places_
	await _put(L.bench(L.WEST, 0, 41.0, 0.78) + Vector3(0, 0.3, 0))
	var n := 0
	for i in pl.stair.size():
		var s: Vector3 = pl.stair[i]
		var from: Vector3 = ember.global_position
		await _beat_to(s, 700, Vector3(maxf(s.x, from.x) + 2.6, 0, lerpf(from.z, s.z, 0.6)))
		if absf(ember.global_position.y - s.y) > 1.0:
			print("     shelf %d: wanted %s, at %s" % [i, s, ember.global_position])
			break
		n += 1
	check("updraft: up the whole Swallow Stair to the rim", n == pl.stair.size(), "%d of %d" % [n, pl.stair.size()])
	await _put(g.spots["old_kite"][0] + Vector3(0.9, 0.5, 0.9), PI)
	await _toward(g.spots["old_kite"][0], 60, 0.8)
	check("updraft: the old kite can be untangled", await _use("kite"))
	await _read()
	check("updraft: she has it", int(GameState.flags["cn_kite"]) == 2)
	await _put(g.spots["winch"][0] + Vector3(0, 0.3, -0.2), 0.0)
	check("updraft: the basket can be let down", await _use("basket"))
	await _read()
	await _frames(620)
	check("updraft: ...all the way", absf(pl.basket.position.y - pl.basket_low) < 0.05 and pl.basket_low < 17.5, "%.1f" % pl.basket.position.y)
	await _put(pl.basket.position + Vector3(0, 0.3, 0))
	check("updraft: it can be ridden", await _use("basket"))
	await _frames(640)
	check("updraft: up to the rim", ember.global_position.y > 57.0 and _flat(pl.basket.position) < 0.8, "%s" % ember.global_position)
	await _toward(g.spots["winch"][0], 300, 1.2)
	check("updraft: and off along the jetty", ember.is_on_floor() and _flat(g.spots["winch"][0]) < 1.6 and ember.global_position.y > 57.0, "%s" % ember.global_position)
	await _put(g.spots["sukie"][0] + Vector3(1.1, 0.2, 0.3), -PI * 0.5)
	await _use("Talk")
	await _read()
	check("updraft: Sukie gives a shard for it", GameState.shards == 1 and int(GameState.flags["cn_kite"]) == 3)
	# the Candle, off Grandfather
	await _put(g.breath.mouths[2] + Vector3(2.6, 0.5, 0))
	await _ride(2)
	for i2 in 700:
		var d: Vector3 = pl.candle - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		if _flat(pl.candle) < 0.9:
			Input.action_release("move_forward")
		if ember.gliding and ember.velocity.y < 0.2 and ember.global_position.y < pl.candle.y + 1.2 and ember.beats > 0 and ember._beat_t > 0.35:
			Input.action_release("jump")
			await _frames(3)
			Input.action_press("jump")
		await get_tree().physics_frame
		if ember.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(10)
	check("updraft: the Candle, off Grandfather's wind", ember.global_position.y > pl.candle.y - 0.8, "%s" % ember.global_position)
	await _toward(pl.candle + Vector3(0.3, 0, 0.3), 60, 0.3)
	check("updraft: its cache opens", await _use("cache"))
	await _read()
	check("updraft: ...on a shard", GameState.shards == 2 and GameState.flag("cache_cn_candle"))
	# the arch, from the third shelf
	await _put(pl.stair[2] + Vector3(0.4, 0.3, -0.5))
	var body := pl.arch_top
	await _beat_to(Vector3(lerpf(pl.stair[2].x, body.x, 0.62), 0, 20.6) + Vector3(0, body.y - 1.6, 0), 700, Vector3(pl.stair[2].x + 6.0, 0, 24.4))
	check("updraft: up on to the arch", ember.global_position.y > 39.0 and ember.is_on_floor(), "%s" % ember.global_position)
	await _toward(body, 400, 0.6)
	await _frames(20)
	check("updraft: and along it to the middle", GameState.flag("cn_arch"), "%s, top %s" % [ember.global_position, body])


# ---------------------------------------------------------------- what is tucked away

func _part_secrets() -> void:
	await _enter("field")
	_quiet_foes()
	await _read()
	var pl: CanyonPlaces = g.places_
	# the gallery
	var gf: Transform3D = CanyonPlaces.frame("gallery")
	await _put(gf * Vector3(0.2, 0.3, 1.0))
	await _toward(gf * Vector3(0.7, 0, -11.0), 260)
	check("secrets: the gallery blows her out", gf.affine_inverse().basis.get_scale().x > 0.0 and (gf.affine_inverse() * ember.global_position).z > -4.0, "%s" % (gf.affine_inverse() * ember.global_position))
	await _put(gf * Vector3(0.9, 0.3, 0.9))
	check("secrets: its stone can be mended from the mouth", await _mend(pl.stopper))
	await _read()
	await _toward(gf * Vector3(0.7, 0, -10.6), 300, 0.5)
	check("secrets: and then she can walk in", (gf.affine_inverse() * ember.global_position).z < -9.5, "%s" % (gf.affine_inverse() * ember.global_position))
	check("secrets: the cage opens", await CageBlows.smash(ember))
	await _read()
	check("secrets: ...on a shard", GameState.shards == 1 and GameState.flag("freed_canyon_gallery"))
	pl.stopper.set_whole(false)
	# the slot
	_fresh()
	await _enter("field")
	await _read()
	for e in get_tree().get_nodes_in_group("enemy"):
		if g.is_ancestor_of(e) and not e is FoeHark:
			e.queue_free()
	var sf: Transform3D = CanyonPlaces.frame("slot")
	await _put(sf * Vector3(0, 0.3, 2.0))
	var hearts: int = GameState.hearts
	var path: Array = []
	for q: Vector3 in CanyonPlaces.SLOT_PATH.slice(1, 7):
		path.append(sf * q)
	Input.action_press("block")
	await _way(path + [sf * Vector3(3.6, 0.8, -26.5), sf * Vector3(4.4, 0.8, -30.0), g.spots["slot_cache"][0]], 2200, 0.8)
	Input.action_release("block")
	check("secrets: creeping, she gets by the hark unheard", GameState.hearts == hearts and _flat(g.spots["slot_cache"][0]) < 1.2, "%d of %d hearts, %.1f off" % [GameState.hearts, hearts, _flat(g.spots["slot_cache"][0])])
	check("secrets: the satchel", await _use("cache"))
	await _read()
	check("secrets: ...forty sunstones", GameState.sunstones >= 40 and GameState.flag("cache_cn_slot"))
	# the bridge, really walked
	_fresh()
	await _enter("field")
	_quiet_foes()
	await _read()
	pl = g.places_
	await _put(L.bench(L.EAST, 0, -32.5, 0.5) + Vector3(0, 0.2, 0))
	await _mend(pl.span)
	await _read()
	await _way([pl.span.global_position, L.bench(L.WEST, 0, -33.0, 0.1), L.bench(L.WEST, 0, -33.0, 0.5)], 900, 0.8)
	check("secrets: Wilf's bridge bears her across to his perch", absf(ember.global_position.y - 16.0) < 0.7, "%s" % ember.global_position)
	pl.span.crumble()
	await _put(pl.span.global_position + (pl.span.centre * Vector3(1, 0, 1)) * 3.0 + Vector3(0, 0.6, 0))
	await _frames(120)
	check("secrets: let go, it is not there", ember.global_position.y < 6.0, "%.1f" % ember.global_position.y)
	# the Still
	var st: Transform3D = CanyonPlaces.frame("still")
	await _put(st * Vector3(0, 0.3, 0.6))
	await _toward(st * Vector3(0, 0, -1.4), 100, 0.5)
	check("secrets: the Still can be stood in", await _use("Stand here"))
	check("secrets: ...and nobody likes it", (await _read()).contains("doesn't WANT to"))


# ---------------------------------------------------------------- the wind-people

func _stand_by(id: String) -> void:
	var e: Array = g.spots[id]
	await _put((e[0] as Vector3) + Vector3(sin(e[1]), 0.2, cos(e[1])) * 1.3, float(e[1]) + PI)


func _part_camp() -> void:
	await _enter("field")
	_quiet_foes()
	await _read()
	for id: String in ["hettie", "nance", "fenn", "barney", "sukie"]:
		await _stand_by(id)
		check("camp: %s talks" % id, await _use("Talk") and (await _read()).length() > 40)
	check("camp: two errands begun", GameState.quest("vanes") == 1 or int(GameState.flags["cn_vanes"]) == 1 and int(GameState.flags["cn_kite"]) == 1)
	# the shop
	var stall: StaticBody3D = g.get_node("GilsStall")
	var one: Vector3 = stall.to_global(Vector3(1.15, 0.2, 1.35))
	var two: Vector3 = stall.to_global(Vector3(-0.95, 0.2, 1.35))
	GameState.sunstones = 50
	await _put(one, -PI * 0.5)
	await _use("Gil sells")
	await _frames(2)
	var menu: ShopMenu = ShopMenu.current
	menu.sel = menu.find("nine")
	check("camp: Number Nine is not to be had for fifty", not menu.buy() and menu.said.contains("Seventy") and GameState.shards == 0 and GameState.sunstones == 50)
	GameState.sunstones = 110
	menu.buy()
	await _frames(60)
	await _read()
	check("camp: it is for seventy, and has a shard in it", GameState.shards == 1 and GameState.sunstones == 40 and not ShopMenu.is_open())
	await _put(two, -PI * 0.5)
	check("camp: the plank offers one shop, from either end", await _use("Gil sells"))
	await _frames(2)
	menu = ShopMenu.current
	check("camp: and Nine is sold once", menu.state_of(menu.find("nine")) == "sold")
	menu.sel = menu.find("tells")
	menu.buy()
	await _frames(60)
	await _read()
	check("camp: the tell-tales are forty", GameState.sunstones == 0 and g.camp.tells.size() == 6)
	await _frames(5)
	check("camp: with nothing left the plank says nothing", not GameState.prompt_text.contains("Gil sells") or GameState.prompt_text.begins_with("See") and not (stall.get_meta("counter") as Interactable).enabled, GameState.prompt_text)
	await _frames(60)
	check("camp: one flies over everything not yet found", g.camp.tells.all(func(e: Array) -> bool: return (e[0] as Node3D).visible))
	GameState.flags["cache_cn_slot"] = true
	await _frames(60)
	check("camp: and comes down when it is", not (g.camp.tells[1][0] as Node3D).visible)
	# Barney's three readings
	for id2: String in ["garden", "slot", "perch"]:
		await _put(g.spots["cups_" + id2][0] + Vector3(0, 0.15, 0), PI)
		check("camp: the cup-wheel (%s) can be read" % id2, await _use("cup-wheel"))
		await _read()
	check("camp: all three", g.camp.readings() == 3)
	await _stand_by("barney")
	await _use("Talk")
	check("camp: Barney pays sixty", (await _read()).contains("WRITTEN DOWN") and GameState.sunstones == 60)
	# the hammock
	GameState.hearts = 1
	await _put(g.spots["hammock"][0] + Vector3(0, 0.2, 0), g.spots["hammock"][1])
	check("camp: the hammock", await _use("hammock"))
	await _read()
	check("camp: ...mends her and brings the evening", GameState.hearts == GameState.max_hearts and GameState.time_of_day > 19.0)
	await _frames(20)
	await _use("hammock")
	await _read()
	check("camp: ...and the morning", GameState.time_of_day < 8.0)
	GameState.set_time(10.0)
	# the kites are on the Kettle's wind
	await _put(g.breath.mouths[0] + Vector3(4.2, 0.4, 1.0))
	await _mend(g.breath.kettle)
	await _read()
	await _frames(260)
	check("camp: with the lid on, the kites come down", g.camp._up < 0.05)


# ---------------------------------------------------------------- what a save keeps

func _part_keep() -> void:
	await _enter("field")
	_quiet_foes()
	await _read()
	await _put(g.breath.mouths[0] + Vector3(4.2, 0.4, 1.0))
	await _mend(g.breath.kettle)
	await _read()
	GameState.flags["cn_reed"] = true
	GameState.flags["cn_crown"] = true
	GameState.flags["cn_lift"] = true
	var first: Vector3 = L.bank(L.WEST, 112.0, 0.6)
	await _put(first + Vector3(0, 0.3, 0))
	await _frames(20)
	check("keep: a sunstone picked up", GameState.flag("cn_s1"))
	var had: int = GameState.sunstones
	GameState.save_path = "user://test_canyon.json"
	GameState.save_game()
	GameState.flags = {}
	check("keep: the save opens", GameState.load_game() and GameState.area == "canyon")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_canyon.json"))
	GameState.save_path = GameState.SAVE_PATH
	await _enter("field")
	await _read()
	check("keep: the lid is still in her hands", g.breath.kettle.on and Broken.held == g.breath.kettle)
	check("keep: the stick, the Crown and the wind are as she left them", g.breath.now == 2 and g.breath.plug == null)
	check("keep: the basket is down", absf(g.places_.basket.position.y - g.places_.basket_low) < 0.05)
	await _put(first + Vector3(0, 0.3, 0))
	await _frames(20)
	check("keep: and the sunstone is gone", GameState.sunstones == had)


# ---------------------------------------------------------------- falling, climbing out, the edges

func _part_edge() -> void:
	await _enter("field")
	_quiet_foes()
	await _read()
	# off every height, into the river or on to a bank, and on her feet again with every heart
	var bad := 0
	var hearts: int = GameState.hearts
	for i in 22:
		var z: float = -110.0 + i * 10.5
		await _put(Vector3(L.centre(z) + L.river_mid(z) + 3.0 * sin(i * 2.0), 40.0, z))
		for k in 260:
			await get_tree().physics_frame
			if ember.is_on_floor() or ember.swimming:
				break
		if ember.swimming:
			var side: int = L.WEST if i % 2 == 0 else L.EAST
			if absf(z + 80.0) < 14.0:
				side = L.WEST
			await _toward(L.bank(side, z + 3.0, 0.45), 500, 1.4)
		if not ember.is_on_floor() or GameState.hearts < hearts:
			bad += 1
			print("     from z %.0f she ended at %s" % [z, ember.global_position])
	check("edge: wherever she falls she gets up again, none the worse", bad == 0, "%d of 22" % bad)
	# every foot of both cliffs, for a crack to fall down
	var out := 0
	for i2 in 40:
		var z2: float = -118.0 + i2 * 6.3
		for side2: int in [L.WEST, L.EAST]:
			await _put(L.bank(side2, z2, 0.92) + Vector3(0, 0.5, 0))
			if ember.global_position.y < -4.0 or ember.global_position.y > 12.0:
				out += 1
				print("     fell through at %s" % ember.global_position)
	check("edge: no cracks along the feet of the cliffs", out == 0)
	# the rim: she cannot walk off the back of the world
	var over := 0
	for i3 in 14:
		var z3: float = -110.0 + i3 * 17.0
		var side3: int = i3 % 2
		var p: Vector3 = L.bench(side3, 2, z3, 0.5)
		await _put(p + Vector3(0, 0.5, 0))
		await _toward(L.at(side3, z3, 90.0, 60.0), 240)
		if L.height(ember.global_position.x, ember.global_position.z) > 68.0:
			over += 1
			print("     climbed out at %s" % ember.global_position)
	check("edge: the cliff behind the rim cannot be climbed", over == 0)
	await _put(Vector3(L.centre(0.0) - 60.0, 78.0, 0.0))
	for i4 in 200:
		await get_tree().physics_frame
		if g._lifting:
			break
	check("edge: put on top of it, she is fetched back", g._lifting)
	await _frames(120)
	check("edge: ...to somewhere sensible", ember.global_position.y < 64.0 and not ember.frozen, "%s" % ember.global_position)
	await _read()
	# Pinch comes along, and can be ridden up to the camp
	GameState.flags["earwig"] = true
	await _enter("field")
	_quiet_foes()
	await _read()
	var pinch: Earwig = null
	for e in get_tree().get_nodes_in_group("earwig"):
		if g.is_ancestor_of(e):
			pinch = e as Earwig
	check("edge: Pinch comes in too", pinch != null)
	if pinch != null:
		pinch.global_position = L.bank(L.WEST, 112.0, 0.6) + Vector3(0, 0.3, 0)
		pinch.seat_now(ember)
		await _frames(20)
		await _way([L.bank(L.WEST, 107.0, 0.88), L.bench(L.WEST, 0, 99.0, 0.55), L.bench(L.WEST, 0, 82.0, 0.5), L.bench(L.WEST, 0, 68.0, 0.5), L.bench(L.WEST, 0, 54.0, 0.4)], 700, 1.8)
		check("edge: ...and up the ramp to the camp", ember.is_mounted() and ember.global_position.y > 15.0, "%s" % ember.global_position)
		await _down()
	GameState.flags.erase("earwig")
	await _enter("field")
	await _read()
	# out by the way she came
	went.clear()
	await _put(L.bank(L.WEST, 126.0, 0.6) + Vector3(0, 0.3, 0))
	await _toward(Vector3(L.centre(141.0) - 1.0, 0, 141.0), 500, 1.0)
	check("edge: downriver leads back to the field", went.has("field"), "%s" % ember.global_position)
	while main._busy:
		await get_tree().process_frame


# ---------------------------------------------------------------- when the dungeon is done

func _part_after() -> void:
	GameState.flags["cn_door"] = true
	GameState.flags["aerie_done"] = true
	GameState.items["updraft"] = true
	await _enter("aerie")
	check("after: somebody says so", (await _read()).contains("playing in it"))
	check("after: all four blow", g.breath.now == 5)
	await _stand_by("fenn")
	await _use("Talk")
	await _read()
	await _stand_by("hettie")
	await _use("Talk")
	check("after: Hettie knows the tune", (await _read()).contains("used to hum"))
	var st: Transform3D = CanyonPlaces.frame("still")
	await _put(st * Vector3(0, 0.3, -0.8))
	await _use("Stand here")
	check("after: there is a breeze in the Still", (await _read()).contains("a little wind"))


# ---------------------------------------------------------------- does everything stand on something?

func _part_rest() -> void:
	for done: bool in [false, true]:
		_fresh()
		if done:
			GameState.flags["aerie_done"] = true
			GameState.flags["cn_door"] = true
		GameState.set_time(11.0)
		await _enter("field")
		for i in 60:
			GameState.clear_all_messages()
			await get_tree().physics_frame
		var probe: Node = load("res://tools/test_rest.gd").new()
		probe.set("main", main)
		var things: Array = []
		probe.call("_gather", g, things)
		var bad := 0
		for t: Node3D in things:
			var why: String = probe.call("_look", t)
			if why != "":
				bad += 1
				print("     %s at %s: %s" % [probe.call("_kind", t), t.global_position, why])
		check("rest: %d things (%s), all standing on something" % [things.size(), "after" if done else "before"], bad == 0)
		probe.free()
	GameState.set_time(10.0)


# ---------------------------------------------------------------- pictures

## By name: play pictures (from behind her) and stills (from a camera of its own).
func _shots(args: PackedStringArray) -> void:
	var tail: String = "_night" if args.has("night") else ""
	if args.has("night"):
		GameState.set_time(22.5)
	if args.has("field"):
		await _field_shots(args, tail)
		return
	if args.has("open"):
		GameState.flags["cn_door"] = true
	if args.has("after"):
		GameState.flags["cn_door"] = true
		GameState.flags["aerie_done"] = true
		tail = "_after" + tail
	if args.has("shut"):                  # the Kettle and the Reed shut, Grandfather blowing
		GameState.flags["cn_held"] = "kettle"
		GameState.flags["cn_reed"] = true
		tail = "_shut" + tail
	if args.has("crown"):
		GameState.flags["cn_held"] = "kettle"
		GameState.flags["cn_reed"] = true
		GameState.flags["cn_crown"] = true
	await _enter()
	if not args.has("foes"):
		_quiet_foes()
	if args.has("crown"):
		var egg := PhoenixEgg.new()
		g.add_child(egg)
		egg.global_position = g.spots["dish"][0] + Vector3(0, 0.2, 0)
	await _frames(80)
	GameState.clear_all_messages()
	var w := L.WEST
	var e := L.EAST
	var fr := func(id: String, x: float, y: float, z: float) -> Vector3: return CanyonPlaces.frame(id) * Vector3(x, y, z)
	var hettie: Vector3 = g.spots["hettie"][0]
	var list: Array = [
		# play pictures: [name, where she stands, what she looks toward, pitch, how far back]
		["01_arrival", L.bank(w, 124.0, 0.5), Vector3(L.centre(60.0), 0, 60.0), 0.16, 5.0],
		["02_river", L.bank(w, 82.0, 0.35), Vector3(L.centre(20.0) + 4.0, 0, 20.0), 0.20, 5.0],
		["03_kettle", g.breath.mouths[0] + Vector3(4.4, 0, 4.2), g.breath.mouths[0], 0.02, 4.5],
		["04_camp", L.bench(w, 0, 60.0, 0.45), L.bench(w, 0, 36.0, 0.55), 0.0, 5.0],
		["05_fire", L.bench(w, 0, 39.5, 0.32), hettie, -0.05, 3.6],
		["06_shop", L.bench(w, 0, 57.5, 0.25), g.spots["shop"][0], 0.0, 4.0],
		["07_bridge", g.spots["bridge_w"][0] + Vector3(4.0, -0.15, -0.3), g.spots["bridge_e"][0], 0.06, 4.5],
		["08_garden", L.bench(e, 0, -7.0, 0.35), fr.call("garden", 0.0, 0.0, 0.0), 0.12, 4.5],
		["09_slot", L.bench(e, 0, 36.0, 0.25), fr.call("slot", 0.0, 0.0, -4.0), 0.12, 4.5],
		["10_reed_ledge", L.bench(e, 1, 3.0, 0.25), fr.call("room", 0.0, 0.0, -4.0), 0.04, 4.0],
		["11_dish", L.bench(w, 1, -46.0, 0.45), g.spots["dish"][0], -0.02, 4.5],
		["12_narrows", L.bank(w, -60.0, 0.55), L.bank(w, -90.0, 0.5), 0.12, 5.0],
		["13_crown", L.bank(w, -103.0, 0.45), g.breath.mouths[3], 0.16, 5.0],
		["14_door", Vector3(3.0, 46.2, -135.5), Vector3(0, 46.2, -146.0), 0.18, 5.0],
		["15_rim", L.bench(w, 2, 46.0, 0.35), L.bench(w, 2, 70.0, 0.5), 0.02, 5.0],
		["16_from_the_rim", L.bench(w, 2, 24.0, 0.05), Vector3(L.centre(-100.0), 0, -100.0), -0.18, 5.0],
		["17_swallow_stair", L.bench(w, 0, 39.0, 0.35), g.places_.stair[1], 0.38, 5.0],
		["18_gallery", fr.call("gallery", 0.6, 0.0, 2.2), fr.call("gallery", 0.0, 0.0, -9.0), 0.02, 3.5],
		["19_perch", L.bench(w, 0, -31.0, 0.5), L.bench(e, 0, -20.0, 0.5), -0.05, 5.0],
	]
	for s: Array in list:
		if _wanted(args, s[0]):
			await _look(str(s[0]) + tail, s[1], s[2], s[3], s[4])
	for r: Array in [["26_riding", 0, 12.5, Vector3(L.centre(30.0), 0, 30.0), -0.06], ["27_riding_crown", 3, 40.0, Vector3(1.0, 0, -140.0), 0.06], ["28_down_the_canyon", 2, 41.0, Vector3(L.centre(40.0), 0, 40.0), -0.30]]:
		if not _wanted(args, r[0]) or not g.breath.columns[r[1]].blowing():
			continue
		var m: Vector3 = g.breath.mouths[r[1]]
		await _put(Vector3(m.x, r[2], m.z))
		ember.global_position = Vector3(m.x, r[2], m.z)
		ember.velocity = Vector3(0, -1.0, 0)
		rig.yaw = atan2(-((r[3] as Vector3).x - m.x), -((r[3] as Vector3).z - m.z))
		rig.pitch = r[4]
		rig.distance = 5.5
		ember.rotation.y = rig.yaw + PI
		Input.action_press("jump")
		await _frames(48)
		GameState.toast_text = ""
		await _snap(str(r[0]) + tail)
		Input.action_release("jump")
	var room: Vector3 = fr.call("room", 0.2, 1.75, -2.1)
	var stills: Array = [
		["30_hettie", hettie + Vector3(2.0, 1.5, 2.6), hettie + Vector3(-0.6, 0.8, -1.2), 50.0],
		["31_gil", (g.spots["shop"][0] as Vector3) + Vector3(5.2, 1.9, 1.2), (g.spots["shop"][0] as Vector3) + Vector3(0, 1.3, 0), 50.0],
		["32_barney", (g.spots["barney"][0] as Vector3) + Vector3(4.2, 1.9, -0.2), (g.spots["barney"][0] as Vector3) + Vector3(0, 1.2, 0.4), 55.0],
		["33_sukie", (g.spots["sukie"][0] as Vector3) + Vector3(2.4, 1.2, 1.2), (g.spots["sukie"][0] as Vector3) + Vector3(0, 0.7, 0), 50.0],
		["34_fenn", (g.spots["fenn"][0] as Vector3) + Vector3(4.2, 1.7, -2.2), (g.spots["fenn"][0] as Vector3) + Vector3(-0.4, 1.0, -0.8), 55.0],
		["35_nance", (g.spots["nance"][0] as Vector3) + Vector3(4.6, 1.9, 2.6), (g.spots["nance"][0] as Vector3) + Vector3(0.6, 1.1, -0.6), 55.0],
		["36_tents", L.bench(w, 0, 37.0, 0.45) + Vector3(0, 2.4, 0), L.bench(w, 0, 27.5, 0.85) + Vector3(0, 0.8, 0), 55.0],
		["37_hammock", (g.spots["hammock"][0] as Vector3) + Vector3(2.6, 1.7, 0.6), (g.spots["hammock"][0] as Vector3) + Vector3(-1.5, 0.9, -0.2), 55.0],
		["40_painted_room", room, fr.call("room", -0.1, 1.55, -6.5), 68.0],
		["41_garden_in", fr.call("garden", 4.8, 2.4, 3.0), fr.call("garden", -1.4, 1.5, -9.0), 62.0],
		["42_garden_far", Vector3(L.centre(-16.0) - 9.0, 13.0, -6.0), fr.call("garden", 0.0, 4.6, 0.0), 58.0],
		["43_slot_in", fr.call("slot", 0.0, 2.2, -5.0), fr.call("slot", -1.4, 2.8, -15.0), 66.0],
		["44_slot_chamber", fr.call("slot", -0.6, 2.6, -22.6), fr.call("slot", 1.8, 1.6, -31.0), 66.0],
		["45_gallery_in", fr.call("gallery", 0.4, 1.9, -1.4), fr.call("gallery", 0.1, 1.2, -9.0), 62.0],
		["46_still", fr.call("still", 1.0, 1.9, 2.8), fr.call("still", -0.4, 0.7, -3.2), 58.0],
		["47_reed_mouth", g.breath.mouths[1] + Vector3(-6.5, 3.4, 5.0), g.breath.mouths[1] + Vector3(0, 0.9, 0), 50.0],
		["48_kettle_mouth", g.breath.mouths[0] + Vector3(6.0, 3.2, 4.6), g.breath.mouths[0] + Vector3(0, 0.6, 0), 50.0],
		["49_dish_near", (g.spots["dish"][0] as Vector3) + Vector3(-1.0, 1.7, 4.6), (g.spots["dish"][0] as Vector3) + Vector3(0.4, 1.2, 0), 50.0],
		["50_candle", g.places_.candle + Vector3(8.0, 3.4, 8.0), g.places_.candle + Vector3(0, -1.0, 0), 50.0],
		["51_arch", Vector3(L.centre(48.0) + 7.0, 34.0, 50.0), g.places_.arch_top + Vector3(-3.0, -3.0, 0), 62.0],
		["52_basket", g.places_.basket.position + Vector3(6.5, 2.6, 6.5), g.places_.basket.position + Vector3(-3.0, 1.0, 0), 55.0],
		["53_old_kite", (g.spots["old_kite"][0] as Vector3) + Vector3(4.6, 2.8, 4.0), (g.spots["old_kite"][0] as Vector3) + Vector3(0, 2.0, 0), 50.0],
		["54_from_above", Vector3(L.centre(70.0) + 6.0, 66.0, 92.0), Vector3(L.centre(-20.0), 14.0, -20.0), 62.0],
		["55_head", Vector3(L.centre(-70.0) + 1.0, 26.0, -66.0), Vector3(0, 32.0, -140.0), 62.0],
		["56_bridge_side", Vector3(L.centre(52.0) + 4.0, 15.5, 54.0), Vector3(L.centre(40.0) - 4.0, 16.0, 36.0), 60.0],
		["57_plug", g.breath.mouths[3] + Vector3(5.5, 2.8, 5.0), g.breath.mouths[3] + Vector3(0, 1.2, 0), 50.0],
		["58_fins", L.bank(w, -63.0, 0.25) + Vector3(0, 2.6, 0), L.bank(w, -78.0, 0.55) + Vector3(0, 1.4, 0), 55.0],
		["59_doorstep", Vector3(7.0, 49.4, -132.5), Vector3(-0.5, 50.6, -146.0), 58.0],
	]
	for t: Array in stills:
		if _wanted(args, t[0]):
			await _still(str(t[0]) + tail, t[1], t[2], t[3])


func _wanted(args: PackedStringArray, name_: String) -> bool:
	var some := false
	for a in args:
		if a.is_valid_int():
			some = true
			if name_.begins_with(a):
				return true
	return not some


func _look(name_: String, at: Vector3, to: Vector3, pitch: float = -0.05, dist: float = 5.0) -> void:
	await _put(at + Vector3(0, 0.3, 0))
	rig.yaw = atan2(-(to.x - at.x), -(to.z - at.z))
	rig.pitch = pitch
	rig.distance = dist
	ember.rotation.y = rig.yaw + PI
	await _frames(45)
	GameState.toast_text = ""
	GameState.clear_all_messages()
	await _frames(3)
	await _snap(name_)


func _field_shots(args: PackedStringArray, tail: String) -> void:
	var m: CanyonMouth = await _enter_field()
	var f: Field = main.area
	var on := func(x: float, z: float, y: float = 0.0) -> Vector3: return Vector3(x, f.height_at(x, z) + y, z)
	for e in get_tree().get_nodes_in_group("enemy"):
		if f.is_ancestor_of(e):
			e.queue_free()
	if _wanted(args, "20_mouth"):
		await _look("20_mouth" + tail, on.call(254.0, -368.0), on.call(254.0, -400.0), 0.16, 5.0)
	if _wanted(args, "21_plum"):
		await _still("21_plum" + tail, on.call(251.6, -359.2, 1.7), on.call(247.0, -363.0, 0.9), 50.0)
	if _wanted(args, "22_fallen"):
		await _still("22_fallen" + tail, on.call(259.4, -377.4, 2.3), on.call(254.8, -380.2, 0.3), 50.0)
	m.walls[1].set_whole(true)
	if _wanted(args, "23_standing"):
		await _still("23_standing" + tail, on.call(260.2, -382.0, 2.0), on.call(255.6, -388.0, 0.9), 50.0)
	if _wanted(args, "24_behind"):
		await _look("24_behind" + tail, on.call(255.8, -386.4), on.call(254.0, -400.0), 0.14, 4.5)
	if _wanted(args, "25_vane"):
		await _still("25_vane" + tail, on.call(253.0, -396.2, 2.4), on.call(255.4, -403.2, 1.9), 60.0)



func _till(name_: String) -> bool:
	for i in 500:
		await get_tree().physics_frame
		if GameState.message_text != "":
			GameState.clear_all_messages()
		if main.area_name == name_ and not main._busy:
			await _frames(20)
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


## The real crossings between the field and the canyon, once its mouth is calm.
func _part_link() -> void:
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true}
	GameState.flags["cn_mouth"] = true
	await main.goto("field", true)
	await _till("field")
	var out: Array = CanyonMouth.way_out(main.area)
	main.player.global_position = out[0]
	await _frames(20)
	check("link: she stands at the mouth", main.player.is_on_floor())
	check("link: in by the cleft", await _march(PI, "canyon"))
	check("link: on her feet inside", main.player.is_on_floor() and main.area is Canyon, "%s" % main.player.global_position)
	check("link: and out again", await _march(0.0, "field"))
	check("link: at the mouth, on the ground", main.player.is_on_floor() and Vector2(main.player.global_position.x - 254.0, main.player.global_position.z + 400.0).length() < 14.0, "%s" % main.player.global_position)
