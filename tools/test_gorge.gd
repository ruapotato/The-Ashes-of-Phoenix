extends Node
## The gorge floor, with real inputs.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_gorge.tscn -- play [parts]
## Parts (independent, may run side by side): PARTS below; "fps" needs a window.
## Add "shots" (and drop --headless, add --disable-vsync) for pictures in res://screens/gorge_*.png; "shots 03 11" for some of
## them, "hour=23" for the same at night. "eye=x,y,z,tx,ty,tz[,fov]" looks from anywhere; with "uz" the x are metres from the
## river's line. "flags=a,b" sets flags first.

const L := preload("res://scripts/world/gorge_land.gd")
const K := preload("res://scripts/world/gorge_kit.gd")

var fails := 0
var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var g: Gorge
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
	g = Gorge.new()
	g.name = "Area"
	main.area = g
	main.area_name = "gorge"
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
	GameState.area = "gorge"
	went.clear()
	await _frames(12)


func _fresh() -> void:
	for k: String in GameState.flags.keys():
		if k.begins_with("gg_") or k.contains("_gg_") or k == "q_boats" or k == "q_sound":
			GameState.flags.erase(k)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true}
	GameState.max_hearts = 5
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


## What she is up against.
func _against() -> String:
	var out := ""
	for i in ember.get_slide_collision_count():
		var c: KinematicCollision3D = ember.get_slide_collision(i)
		if c.get_normal().y < 0.75:
			var n: Node3D = c.get_collider() as Node3D
			out += " [%s at %s, touched at %s facing %s]" % [n, n.global_position if n else Vector3.ZERO, c.get_position(), c.get_normal()]
	return out


func _way(pts: Array, k: int = 900, near: float = 1.2) -> float:
	var left := 0.0
	for at: Vector3 in pts:
		left = await _toward(at, k, near)
		if left > near + 0.1:
			print("     stopped %.1f short of %s at %s (u %.1f) %s" % [left, at, ember.global_position, ember.global_position.x - L.centre(ember.global_position.z), _against()])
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



const PARTS: Array[String] = ["build", "ways", "path", "ride", "wrong", "folk", "boats", "sound", "yard", "middle", "ferry", "secrets", "locked", "edges", "climb", "keep", "link", "rest"]
const SONG: Array[String] = ["loud", "by", "light"]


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
	for a in args:
		if a.begins_with("flags="):
			for f in a.substr(6).split(","):
				GameState.flags[f] = true
		elif a.begins_with("hour="):
			GameState.set_time(float(a.substr(5)))
	if Array(args).any(func(x: String) -> bool: return x.begins_with("eye=")):
		await _eyes(args)
	elif args.has("shots"):
		await _shots(args)
	else:
		var asked: Array = Array(args).filter(func(x: String) -> bool: return PARTS.has(x) or x == "fps" or x == "room")
		for part: String in (PARTS if asked.is_empty() else asked):
			print("--- ", part)
			_fresh()
			await (Callable(self, "_part_" + part)).call()
		print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


func _eyes(args: PackedStringArray) -> void:
	await _enter()
	var n := 0
	for a in args:
		if a.begins_with("eye="):
			var e: PackedFloat64Array = a.substr(4).split_floats(",")
			var from := Vector3(e[0], e[1], e[2])
			var to := Vector3(e[3], e[4], e[5])
			if args.has("uz"):
				from.x += L.centre(from.z)
				to.x += L.centre(to.z)
			await _still("eye_%d" % n, from, to, e[6] if e.size() > 6 else 60.0)
			n += 1


func _snap_(name_: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/gorge_%s.png" % name_)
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
	g._lifting = true
	g.gloom = 0.42 if g.cave.holds(from) else 1.12
	main._apply_time()
	for i in 40:
		ember.global_position = from
		GameState.clear_all_messages()
		await get_tree().physics_frame
	await _snap_(name_)
	main.hud.visible = true
	ember.visible = true
	ember.frozen = false
	g._lifting = false
	rig.camera.make_current()
	cam.queue_free()


## The play camera, behind her, as it is played.
func _play(name_: String, p: Vector3, yaw: float, pitch: float = -0.14, turn: float = 0.0, settle: int = 40) -> void:
	await _put(p + Vector3(0, 0.1, 0), yaw)
	rig.yaw = yaw + PI + turn
	rig.pitch = pitch
	for i in settle:
		rig.yaw = yaw + PI + turn
		rig.pitch = pitch
		await get_tree().physics_frame
		GameState.clear_all_messages()
	await _snap_(name_)


## The two stairheads, up in the daylight.
func _heads(suffix: String) -> void:
	for id: String in ["village", "field"]:
		while main._busy:
			await get_tree().process_frame
		await main.goto(id, true)
		await _frames(5)
		var area: Node3D = main.area
		var st := area.get_node_or_null("GorgeStair") as GorgeStair
		if st == null:
			st = GorgeStair.new(area)
			area.add_child(st)
		await _frames(5)
		var out: Array = GorgeStair.way_out(area)
		var p: Vector3 = st.to_global(Vector3(1.6, 0, 6.4))
		p.y = area.height_at(p.x, p.z)
		await _play("17_head_%s" % id + suffix, p, float(out[1]) + PI + 0.1, -0.08)
	while main._busy:
		await get_tree().process_frame


func _shots(args: PackedStringArray) -> void:
	if args.has("heads"):
		await _heads("_night" if GameState.is_night() else "")
		return
	var want: Array = Array(args).filter(func(x: String) -> bool: return x.length() == 2 and x.is_valid_int())
	var on := func(n: String) -> bool: return want.is_empty() or want.has(n)
	var suffix: String = "_night" if GameState.is_night() else ""
	await _enter("village")
	_quiet_foes()
	await _read()
	var f: Transform3D = L.frame("stair_w")
	if on.call("01"):
		await _play("01_landing" + suffix, f * Vector3(-2.6, 0, 3.2), 1.25, -0.30)
	if on.call("02"):
		await _play("02_trestles" + suffix, L.ground(-9.4, 42.6), -1.15, -0.10, 0.25)
	if on.call("03"):
		await _play("03_catwalk" + suffix, g.folk.prop_at[1], 0.15, -0.28, 0.2)
	if on.call("04"):
		await _play("04_old_man" + suffix, L.bank(L.WEST, -27.0, 0.30), 0.12, 0.04)
	if on.call("05"):
		await _put(L.midstream("squeeze", -40.0) - Vector3(0, 1.2, 0), 0.0)
		Input.action_press("move_forward")
		for i in 50:
			_aim(L.midstream("oldman", ember.global_position.z + 6.0))
			rig.pitch = -0.16
			await get_tree().physics_frame
		await _snap_("05_ride" + suffix)
		Input.action_release("move_forward")
	if on.call("06"):
		await _play("06_garden" + suffix, g.places_.span.global_position + Vector3(-0.5, 0.1, 2.6), PI, -0.12, 0.35)
	if on.call("07"):
		await _put(L.midstream("pool", 68.0) - Vector3(0, 1.2, 0), 0.0)
		Input.action_press("move_forward")
		for i2 in 24:
			_aim(L.midstream("light", ember.global_position.z + 8.0))
			rig.pitch = -0.08
			await get_tree().physics_frame
		await _snap_("07_last_fork" + suffix)
		Input.action_release("move_forward")
	if on.call("08"):
		await _play("08_head" + suffix, L.ground(6.0, -119.0), PI + 0.15, 0.12)
	if on.call("09"):
		await _play("09_wicket" + suffix, L.bank(L.WEST, 138.6, 0.05), -2.4, -0.10, 0.35)
	if on.call("10"):
		await _play("10_veil" + suffix, L.frame("veil") * Vector3(0.5, 0.05, -4.4), L.frame("veil").basis.get_euler().y + PI * 0.75, -0.02, 0.2)
	for k: String in ["gg_wicket", "gg_winch0", "gg_winch1", "gg_winch2"]:
		GameState.flags[k] = true
	if ["11", "12", "13", "14", "15", "16"].any(func(n: String) -> bool: return on.call(n)):
		await _enter("village")
		_quiet_foes()
		await _read()
	g.gloom = 0.42
	main._apply_time()
	if on.call("11"):
		await _play("11_yard" + suffix, GorgeCave.on(GorgeCave.YARD, 0.5, 17.0, 0.45), PI * 1.25, -0.05)
	GameState.flags["gg_said_hall"] = true
	GameState.flags["gg_board"] = true
	var m: GorgeMiddle = g.cave.middle
	if on.call("12"):
		g.cave.board.position.y = GorgeCave.BED + 6.3
		m.at = 0.9
		await _play("12_hall" + suffix, GorgeCave.on(GorgeCave.HALL, 0.35, 17.4, 0.45), -PI * 0.5 + 0.35, -0.06, 0.0, 30)
	if on.call("13"):
		m.at = PI * 0.3
		await _put(g.cave.stands[0] + Vector3(0, 0.2, 0))
		await _drop_on(m, g.cave.stands[0])
		_aim(m.to_global(Vector3(-0.9, 1.0, 0.4)))
		rig.pitch = -0.28
		await _frames(30)
		await _snap_("13_on_its_back" + suffix)
	if on.call("14"):
		m.at = 1.2
		var h: Vector3 = Vector3(GorgeCave.HALL.x, 0, GorgeCave.HALL.y)
		await _still("14_its_face" + suffix, h + Vector3(-6.4, 1.6, 12.6), h + Vector3(-1.0, 0.8, 10.8), 45.0)
	if on.call("15"):
		await _play("15_harriet" + suffix, g.cave.room + Vector3(1.4, 0, 0.0), -PI * 0.5, -0.12, 0.0)
	if on.call("16"):
		GameState.flags["gg_middle"] = true
		await _enter("village")
		_quiet_foes()
		m = g.cave.middle
		await _put(m._jetties[1] + Vector3(0, 0.2, 0))
		await _use("bell")
		await _frames(170)
		await _use("Ride")
		await _frames(330)
		rig.yaw = ember.rotation.y + PI + 0.5
		rig.pitch = -0.22
		await _frames(25)
		await _snap_("16_ferry" + suffix)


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


## Which channel a route is in at a station.
func _reach_of(route: Array, z: float) -> String:
	if z < -107.0:
		return "head"
	if z < -60.0:
		return route[0]
	if z < -31.0:
		return "squeeze"
	if z < 22.0:
		return route[1]
	if z < 71.0:
		return "pool"
	if z < 119.0:
		return route[2]
	return "last"


## In the water: steers down the river by the given arms until she is past `end` (or somebody speaks, or time is up).
func _ride_down(route: Array, end: float, k: int = 9000) -> float:
	var t := 0
	Input.action_press("move_forward")
	while t < k and ember.global_position.z < end:
		t += 1
		var z: float = ember.global_position.z
		var ahead: Vector3 = L.midstream(_reach_of(route, z + 5.0), z + 5.0)
		var d: Vector3 = ahead - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		if GameState.message_text != "":
			break
	Input.action_release("move_forward")
	return t / 60.0


## Into the head pool, upstream of the first rope.
func _put_in() -> void:
	var m: Vector3 = L.midstream("head", -124.0)
	await _put(m - Vector3(0, 1.2, 0), 0.0)
	await _frames(20)


func _face(at: Vector3) -> void:
	var d: Vector3 = at - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)
	await _frames(6)


## Leaves and comes back, by way of the text a save is kept as.
func _reload(prev: String = "") -> void:
	var kept: Variant = JSON.parse_string(JSON.stringify(GameState.flags))
	GameState.flags = kept
	await _enter(prev)
	_quiet_foes()
	await _read()


func _part_build() -> void:
	var t: int = Time.get_ticks_msec()
	await _enter("village")
	var ms: int = Time.get_ticks_msec() - t
	check("built and entered in about two seconds the first time", ms < 2600, "%d ms" % ms)
	check("she arrives on her feet, on the landing", ember.is_on_floor() and absf(ember.global_position.y - 14.0) < 0.6, "%s" % ember.global_position)
	check("Flick has something to say", (await _read()).contains("WASHING"))
	check("the river is long enough", L.river_length() > 250.0, "%.0f m" % L.river_length())
	t = Time.get_ticks_msec()
	await _enter("field")
	ms = Time.get_ticks_msec() - t
	check("and quicker the second time", ms < 1500, "%d ms" % ms)
	check("from the field she is on the other landing", ember.is_on_floor() and absf(ember.global_position.y - 14.0) < 0.6 and ember.global_position.x > L.centre(63.0), "%s" % ember.global_position)
	# what height_at says is what she stands on
	var worst := 0.0
	var where := Vector3.ZERO
	var space := g.get_world_3d().direct_space_state
	for i in 900:
		var z: float = -146.0 + i * 0.324
		var p: Vector3 = L.ground(lerpf(-L.foot(L.WEST, z) + 1.0, L.foot(L.EAST, z) - 1.0, fposmod(i * 0.377, 1.0)), z)
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 3.0, 0), 1))
		if hit.is_empty() or not (hit["collider"] as Node).has_meta("nobake"):
			continue
		var off: float = absf((hit["position"] as Vector3).y - p.y)
		if off > worst:
			worst = off
			where = p
	check("height_at is the ground, to a hand's breadth", worst < 0.3, "%.2f at %s" % [worst, where])


# ---------------------------------------------------------------- on foot

func _part_ways() -> void:
	await _enter("village")
	_quiet_foes()
	await _read()
	went.clear()
	await _frames(60)
	check("ways: she is not sent straight back up", went.is_empty())
	# down the west stair to the fire, and back up it
	var down: Array = []
	for z: float in [36.0, 42.0, 48.0, 54.0, 58.6]:
		var y: float = lerpf(14.0, 3.6, clampf((z - 36.5) / 22.0, 0.0, 1.0))
		down.append(Vector3(L.centre(z) - L.ledge_u(L.WEST, z, y) + 1.5, y, z))
	down.append(L.ground(-10.0, 53.6))
	down.append(L.ground(-10.6, 45.0))
	var off: float = await _way(down, 700, 1.3)
	check("ways: down the west stair to the fire, on foot", off < 1.5 and ember.global_position.y < 5.0, "%s" % ember.global_position)
	down.reverse()
	var up: Array = down.slice(1)
	up.insert(1, L.ground(-18.6, 61.0))          # (round to the foot of it, clear of the rock beside the bottom step)
	await _way(up, 800, 1.3)
	var f: Transform3D = L.frame("stair_w")
	await _way([f * Vector3(0, 0, 2.0)], 400, 0.7)
	went.clear()
	await _way([f * Vector3(0, 3.0, -9.0)], 400, 0.6)
	check("ways: and up again, and out to Hearthvale", went.has("village"), "%s %s" % [ember.global_position, went])
	while main._busy:
		await get_tree().process_frame
	await _enter("field")
	_quiet_foes()
	await _read()
	down.clear()
	for z2: float in [59.0, 54.0, 48.0, 42.0, 37.0]:
		var y2: float = lerpf(4.0, 14.0, clampf((z2 - 37.0) / 22.5, 0.0, 1.0))
		down.append(Vector3(L.centre(z2) + L.ledge_u(L.EAST, z2, y2) - 1.4, y2, z2))
	down.append(L.tow(34.0))
	off = await _way(down, 700, 1.2)
	check("ways: down the east stair to the towpath, on foot", off < 1.4 and ember.global_position.y < 5.5, "%s" % ember.global_position)
	down.reverse()
	await _way(down.slice(1), 800, 1.2)
	f = L.frame("stair_e")
	await _way([f * Vector3(0, 0, 2.0)], 500, 0.7)
	went.clear()
	await _way([f * Vector3(0, 3.0, -9.0)], 400, 0.6)
	check("ways: and up again, and out to Sunreach Field", went.has("field"), "%s %s" % [ember.global_position, went])
	while main._busy:
		await get_tree().process_frame
	await _enter("field")
	_quiet_foes()
	await _read()
	# from one stair to the other, dry
	await _put(L.ground(8.8, 76.6) + Vector3(0, 0.3, 0))
	var lv: float = L.level(L.centre(66.0), 66.0)
	await _way([Vector3(L.centre(66.0) + 7.2, lv + 3.3, 66.4), Vector3(L.centre(66.0) + 5.5, lv + 3.3, 66.0), Vector3(L.centre(66.0) - 5.6, lv + 3.3, 66.0), Vector3(L.centre(66.0) - 7.2, lv + 3.3, 65.4), L.ground(-9.0, 56.8)], 600, 0.6)
	check("ways: over the footbridge with dry feet", ember.global_position.x < L.centre(57.0) - 7.0 and not ember.swimming, "%s" % ember.global_position)
	# off the landing with her wings open
	await _enter("village")
	_quiet_foes()
	await _read()
	await _fly(L.ground(L.tow_u(48.0), 48.0), 900)
	check("ways: or she can simply fly down", L.inside(ember.global_position.x, ember.global_position.z) and ember.global_position.y < 6.0, "%s" % ember.global_position)


## The quiet way back up: the towpath, from the bottom to the top, without once jumping or getting wet.
func _part_path() -> void:
	await _enter("field")
	_quiet_foes()
	await _read()
	# is there room to walk, with a hand's breadth to spare on either side?
	var space := g.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.55
	q.shape = ball
	q.exclude = [ember.get_rid()]
	var tight: Array[String] = []
	for i in 283:
		var p: Vector3 = L.tow(-140.0 + i)
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.15, 0))
		for h: Dictionary in space.intersect_shape(q, 4):
			tight.append("%s (%s)" % [p, h["collider"]])
	for t0 in tight:
		print("     tight at ", t0)
	check("path: nothing stands on the towpath", tight.is_empty())
	await _put(L.tow(143.0) + Vector3(0, 0.3, 0), PI)
	var wet := false
	var stuck := ""
	var z := 143.0
	var t := 0
	Input.action_press("move_forward")
	while z > -140.0 and t < 9000:
		var aim: Vector3 = L.tow(z - 3.0)
		var d: Vector3 = aim - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		t += 1
		wet = wet or ember.swimming
		if GameState.message_text != "":
			GameState.clear_all_messages()
		if ember.global_position.z < z - 1.0:
			z = ember.global_position.z
			stuck = "%s" % ember.global_position
	Input.action_release("move_forward")
	if z > -139.0:
		print("     now at %s, u %.1f (the path is at %.1f, the wall at %.1f)%s" % [ember.global_position, ember.global_position.x - L.centre(ember.global_position.z), L.tow_u(ember.global_position.z), L.foot(L.EAST, ember.global_position.z), _against()])
	check("path: the towpath goes all the way up", z <= -139.0, "got to %s in %.0f s" % [stuck, t / 60.0])
	check("path: ...with dry feet", not wet)


# ---------------------------------------------------------------- on the river

func _part_ride() -> void:
	await _enter("village")
	_quiet_foes()
	await _read()
	await _put(L.tow(-124.0) + Vector3(0, 0.3, 0))
	await _toward(L.midstream("head", -121.0), 500, 1.5)
	check("ride: she can walk in at the Head", ember.swimming, "%s" % ember.global_position)
	var top: Vector3 = ember.global_position
	var fast := 0.0
	var t := 0
	Input.action_press("move_forward")
	var hurt: int = GameState.hearts
	while ember.global_position.z < 125.0 and t < 7000 and GameState.message_text == "":
		var z: float = ember.global_position.z
		var d: Vector3 = L.midstream(_reach_of(SONG, z + 5.0), z + 5.0) - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		fast = maxf(fast, Vector2(ember.velocity.x, ember.velocity.z).length())
		t += 1
	Input.action_release("move_forward")
	check("ride: the river takes her from the Head to the last pool", ember.global_position.z > 120.0, "%.0f s, top speed %.1f m/s" % [t / 60.0, fast])
	check("ride: much faster than she can run", fast > 8.0)
	check("ride: ...and does not hurt her", GameState.hearts == hurt)
	check("ride: it heard the song", g.river.course == SONG, "%s" % [g.river.course])
	await _frames(200)
	check("ride: three pins, and the Wicket goes up", GameState.flag("gg_wicket") and (await _read()).contains("KEY"))
	await _frames(200)
	# drift on her own, without touching anything
	await _put_in()
	t = 0
	while ember.global_position.z < 30.0 and t < 9000:
		await get_tree().physics_frame
		t += 1
	if ember.global_position.z < 29.0:
		print("     lying at %s, shore %.2f, swimming %s, flow %s%s" % [ember.global_position, L.shore(ember.global_position.x, ember.global_position.z), ember.swimming, L.flow(ember.global_position.x, ember.global_position.z), _against()])
	check("ride: it carries her even if she does nothing at all", ember.global_position.z > 29.0, "from %.0f to %.0f in %.0f s" % [top.z, ember.global_position.z, t / 60.0])
	# the way in, now, and after a reload
	for again in 2:
		var f: Transform3D = L.frame("wicket")
		await _put(f * Vector3(0, 1.4, 5.0))
		await _toward(f * Vector3(0.8, 2.0, -9.0), 900, 1.5)
		check("ride: she can swim in under it" + (" after leaving and a reload" if again else ""), g.cave.holds(ember.global_position), "%s" % ember.global_position)
		if again == 0:
			await _reload()
	await _toward(Vector3(-46.0, 0.5, 134.6), 400, 0.8)
	await _frames(20)
	check("ride: ...and climb out onto the quay", ember.is_on_floor() and ember.global_position.y > 0.3, "%s" % ember.global_position)


func _part_wrong() -> void:
	await _enter("village")
	_quiet_foes()
	await _read()
	for e: Array in [[["quiet", "by", "light"], 2], [["quiet", "oldman", "dark"], 0], [["loud", "oldman", "dark"], 1]]:
		await _put_in()
		var secs: float = await _ride_down(e[0], 125.0)
		check("wrong: down %s in %.0f s" % [e[0], secs], g.river.course == Array(e[0]), "%s" % [g.river.course])
		var said: String = await _read()
		check("wrong: ...%d of three come up" % e[1], g.river.last_count == e[1] and not GameState.flag("gg_wicket") and said.contains(["all of the pins stay down", "ONE pin", "TWO pins"][e[1]]))
	# getting out half way
	await _put_in()
	await _ride_down(SONG, 36.0)
	await _toward(L.bank(L.EAST, 44.0, 0.4), 500, 1.0)
	await _frames(130)
	check("wrong: dry feet, dead rope", not g.river.riding and ember.is_on_floor(), "%s" % ember.global_position)
	await _toward(L.midstream("pool", 52.0), 300, 1.0)
	await _ride_down(SONG, 126.0)
	await _frames(120)
	check("wrong: ...so finishing it from there does nothing", not GameState.flag("gg_wicket") and GameState.message_text == "")
	# the gate itself
	var f: Transform3D = L.frame("wicket")
	await _put(f * Vector3(0, 1.4, 5.0))
	Input.action_press("block")
	await _toward(f * Vector3(0, 0, -6.0), 500, 1.0)
	Input.action_release("block")
	check("wrong: the Wicket cannot be swum under while it is shut", not g.cave.holds(ember.global_position), "%s" % ember.global_position)


# ---------------------------------------------------------------- the Trestles

func _by(v: Node3D, off: Vector3 = Vector3(1.2, 0.3, 0.3)) -> void:
	await _put(v.global_position + off)


func _part_folk() -> void:
	await _enter("village")
	_quiet_foes()
	await _read()
	check("folk: Flick has heard them singing", Gorge.hint().contains("singing"))
	for e: Array in [[g.folk.dorrit, "LOUDEST"], [g.folk.clem, "OLD MAN"], [g.folk.bea, "LIGHT"]]:
		await _by(e[0])
		check("folk: somebody to talk to", await _use("Talk"))
		check("folk: ...with a line of the song", (await _read()).contains(e[1]))
	check("folk: Flick has the three lines", Gorge.hint().contains("stuck in my head"))
	await _by(g.folk.ambrose)
	await _use("Talk")
	check("folk: Ambrose keeps what is dropped", (await _read()).contains("TROMBONE"))
	await _use("Talk")
	check("folk: ...and always has something else", (await _read()).length() > 20)
	# what they say as things come out
	for f: String in ["gg_wicket", "gg_middle"]:
		GameState.flags[f] = true
		for v: Villager in [g.folk.dorrit, g.folk.ambrose]:
			await _by(v)
			await _use("Talk")
			check("folk: %s has heard (%s)" % ["Dorrit" if v == g.folk.dorrit else "Ambrose", f], (await _read()).length() > 20)
	GameState.flags["gg_truth"] = true
	var had: int = GameState.sunstones
	await _by(g.folk.dorrit)
	await _use("Talk")
	check("folk: she is told", (await _read()).contains("didn't fall") and GameState.flag("gg_told") and GameState.sunstones == had + 50)
	await _use("Talk")
	check("folk: ...and it stays told", (await _read()).contains("good axe") and GameState.sunstones == had + 50)
	for v2: Villager in [g.folk.clem, g.folk.bea, g.folk.ambrose]:
		await _by(v2)
		await _use("Talk")
		check("folk: the others too", (await _read()).length() > 20)
	await _put(L.ground(-9.6, 40.3) + Vector3(0, 0.3, 0))
	check("folk: there is a new notice", await _use("notice") and (await _read()).contains("DID NOT FALL"))


func _part_boats() -> void:
	await _enter("village")
	_quiet_foes()
	await _read()
	await _by(g.folk.bea)
	await _use("Talk")
	await _read()
	await _use("Talk")
	check("boats: Bea has a fleet", (await _read()).contains("BOATS") and GameState.quest("boats") == 1)
	# one down each of the ways the song does not go: a real ride, and a hand put out
	var route: Array[String] = ["quiet", "oldman", "dark"]
	await _put_in()
	var t := 0
	Input.action_press("move_forward")
	while ember.global_position.z < 124.0 and t < 9000 and g.folk.boats_found() < 3:
		var z: float = ember.global_position.z
		var aim: Vector3 = L.midstream(_reach_of(route, z + 5.0), z + 5.0)
		for i in 3:
			var b: Node3D = g.folk.boats[i]
			if b.visible and b.global_position.z > z - 0.5 and b.global_position.z < z + 14.0:
				aim = b.global_position
		var d: Vector3 = aim - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		if GameState.prompt_text.contains("little boat"):
			Input.action_press("interact")
		else:
			Input.action_release("interact")
		await get_tree().physics_frame
		t += 1
	Input.action_release("move_forward")
	Input.action_release("interact")
	if g.folk.boats_found() < 3:
		print("     at %s, swimming %s, prompt '%s'; boats %s%s" % [ember.global_position, ember.swimming, GameState.prompt_text, g.folk.boats.map(func(b: Node3D) -> Vector3: return b.global_position), _against()])
	check("boats: all three can be had in one ride", g.folk.boats_found() == 3, "%d, %.0f s" % [g.folk.boats_found(), t / 60.0])
	await _reload()
	check("boats: they are kept", g.folk.boats_found() == 3 and not g.folk.boats[1].visible)
	var had: int = GameState.shards
	await _by(g.folk.bea)
	await _use("Talk")
	var said: String = await _read()
	check("boats: Bea gives her best thing", said.contains("warmer") and GameState.shards == had + 1 and GameState.quest("boats") == 2)
	await _use("Talk")
	await _read()
	check("boats: ...once", GameState.shards == had + 1)


func _part_sound() -> void:
	await _enter("village")
	_quiet_foes()
	await _read()
	await _by(g.folk.clem)
	await _use("Talk")
	await _read()
	await _use("Talk")
	check("sound: Clem has gone deaf in the tonng", (await _read()).contains("tonng") and GameState.quest("sound") == 1)
	# along the catwalk on her feet, off the landing
	await _put(L.frame("stair_w") * Vector3(0, 0.3, 2.0))
	var a: Vector3 = g.folk.walk[0]
	var ab: Vector3 = (g.folk.walk[1] - a).normalized()
	await _way([a - ab * 0.9, a + ab * 0.8, g.folk.walk[1]], 400, 0.4)
	for i in 3:
		await _toward(g.folk.prop_at[i], 700, 0.45)
		check("sound: she can walk to prop %d" % (i + 1), _flat(g.folk.prop_at[i]) < 0.8 and ember.global_position.y > 13.0, "%s" % ember.global_position)
		var p: Vector3 = g.folk.on_prop(i, 15.5)
		await _toward(p, 8, 0.2)
		await _press("attack")
		await _frames(45)
		check("sound: ...and hit it", GameState.flag("gg_prop%d" % i) and GameState.toast_text.contains("Tup" if i == GorgeFolk.ROTTEN else "Tonn"), GameState.toast_text)
		await _read()
	await _toward(g.folk.walk_end, 200, 0.6)
	check("sound: the platform at the end holds her", ember.is_on_floor() and ember.global_position.y > 14.0, "%s" % ember.global_position)
	await _by(g.folk.clem)
	await _use("Talk")
	check("sound: Clem goes grey, and has a wedge", (await _read()).contains("TUP") and GameState.flag("gg_wedge"))
	await _reload()
	await _put(g.folk.prop_at[0] + Vector3(0, 0.2, 0))
	check("sound: the wrong prop will not take it", await _use("wedge") and (await _read()).contains("no gap") and not GameState.flag("gg_wedged"))
	await _put(g.folk.prop_at[GorgeFolk.ROTTEN] + Vector3(0, 0.2, 0))
	check("sound: the right one does", await _use("wedge") and (await _read()).contains("rings") and GameState.flag("gg_wedged"))
	var had: int = GameState.sunstones
	await _by(g.folk.clem)
	await _use("Talk")
	check("sound: sixty sunstones and a sandwich", (await _read()).contains("sandwich") and GameState.sunstones == had + 60 and GameState.quest("sound") == 2)
	await _use("Talk")
	await _read()
	check("sound: ...once", GameState.sunstones == had + 60)


# ---------------------------------------------------------------- the Stoneyard

func _part_yard() -> void:
	GameState.flags["gg_wicket"] = true
	await _enter("village")
	_quiet_foes()
	await _read()
	var c: GorgeCave = g.cave
	await _put(Vector3(-46.0, 0.8, 134.8), -PI * 0.5)
	check("yard: the quay is dry", ember.is_on_floor() and not ember.swimming, "%s" % ember.global_position)
	# all the way round it to the great board, which stops her
	var pts: Array = []
	for k in 9:
		pts.append(GorgeCave.on(GorgeCave.YARD, 0.16 + k * (PI - 0.32) / 8.0, 17.0, 0.5))
	await _way(pts, 500, 1.0)
	check("yard: she can walk round to the great board", _flat(pts[8]) < 1.4 and ember.is_on_floor(), "%s" % ember.global_position)
	await _toward(Vector3(-93.0, 0.5, 134.8), 260, 0.6)
	check("yard: ...and no further", ember.global_position.x > -87.0, "%s" % ember.global_position)
	# the water goes round, and brings her out at a place she can climb
	await _put(GorgeCave.on(GorgeCave.YARD, -0.4, 12.0, -1.2))
	var a0: float = Vector2(ember.global_position.x - GorgeCave.YARD.x, ember.global_position.z - GorgeCave.YARD.y).angle()
	await _frames(300)
	var a1: float = Vector2(ember.global_position.x - GorgeCave.YARD.x, ember.global_position.z - GorgeCave.YARD.y).angle()
	check("yard: the water carries her round", wrapf(a1 - a0, -PI, PI) < -0.5, "%.2f" % wrapf(a1 - a0, -PI, PI))
	# one: from a float to the shelf
	check("yard: she can get on a float out of the water", await _board_float())
	var done := false
	for tries in 3:
		for i in 4000:
			var b: float = Vector2(ember.global_position.x - GorgeCave.YARD.x, ember.global_position.z - GorgeCave.YARD.y).angle()
			await get_tree().physics_frame
			if absf(wrapf(b - (GorgeCave.SHELF1 + 0.10), -PI, PI)) < 0.05:
				break
			if ember.swimming:
				break
		if not ember.swimming:
			var at: Vector3 = c.winch_at[0]
			_aim(at)
			Input.action_press("move_forward")
			await _frames(5)
			Input.action_press("jump")
			for i2 in 60:
				_aim(at)
				await get_tree().physics_frame
				if i2 > 12 and ember.is_on_floor():
					break
			Input.action_release("jump")
			Input.action_release("move_forward")
			await _frames(8)
		if ember.is_on_floor() and ember.global_position.y > 1.2:
			done = true
			break
		await _board_float()
	check("yard: ...and jump from it to the shelf", done, "%s" % ember.global_position)
	await _toward(c.winch_at[0], 120, 0.4)
	check("yard: the first winch turns", await _use("winch") and (await _read()).contains("BREATHED") and GameState.flag("gg_winch0"))
	# two: up the drowned arch on one breath
	await _put(GorgeCave.on(GorgeCave.YARD, GorgeCave.ARCH + 0.18, 12.8, -1.2))
	Input.action_press("block")
	await _frames(45)
	var o := Vector3(cos(GorgeCave.ARCH), 0, sin(GorgeCave.ARCH))
	var y := Vector3(GorgeCave.YARD.x, 0, GorgeCave.YARD.y)
	await _toward(y + o * 15.5, 240, 0.7)
	await _toward(y + o * 24.5, 600, 0.7)
	if _flat(y + o * 24.5) > 1.0:
		print("     in the arch: %s%s" % [ember.global_position, _against()])
	Input.action_release("block")
	Input.action_press("jump")
	await _frames(90)
	Input.action_release("jump")
	check("yard: up the drowned arch to air", not ember.under and ember.swimming and ember.breath > 4.0, "%s, breath %.0f" % [ember.global_position, ember.breath])
	await _toward(c.winch_at[1], 300, 0.5)
	check("yard: ...and out onto the shelf there", ember.is_on_floor(), "%s" % ember.global_position)
	check("yard: the second winch turns", await _use("winch") and (await _read()).contains("Another chain"))
	await _toward(y + o * 26.0, 100, 0.6)
	Input.action_press("block")
	await _toward(y + o * 25.0, 60, 0.4)
	await _frames(40)
	await _toward(y + o * 12.0, 700, 0.8)
	Input.action_release("block")
	await _frames(100)
	check("yard: and back out the same way", Vector2(ember.global_position.x, ember.global_position.z).distance_to(GorgeCave.YARD) < 15.0, "%s" % ember.global_position)
	# half done, and gone away
	await _reload()
	c = g.cave
	check("yard: two winches are kept", c.turned() == 2 and not GameState.flag("gg_board"))
	# three: up the pile, out along the crane, and across on her wings
	await _put(GorgeCave.on(GorgeCave.YARD, -1.9, 7.6, 0.6))
	for e: Array in [[1.45, -2.0, 4.9], [2.5, -1.35, 4.4], [3.55, -0.68, 4.1], [4.6, 0.02, 3.8], [5.67, 0.9, 1.2]]:
		var top: Vector3 = GorgeCave.on(GorgeCave.YARD, e[1], e[2], e[0])
		await _hop_to(top)
		check("yard: up the blocks to %.1f" % e[0], ember.global_position.y > float(e[0]) - 0.2, "%s" % ember.global_position)
	await _toward(GorgeCave.on(GorgeCave.YARD, GorgeCave.SHELF3, 0.8), 200, 0.3)
	print("     on the pile: ", ember.global_position)
	await _toward(c.jib_end, 300, 0.5)
	if _flat(c.jib_end) > 0.8:
		print("     on the crane: %s%s" % [ember.global_position, _against()])
	check("yard: out along the crane", ember.global_position.y > 5.9, "%s" % ember.global_position)
	await _fly(c.winch_at[2], 500, 3)
	check("yard: over to the third shelf", ember.global_position.y > 4.0 and ember.is_on_floor(), "%s" % ember.global_position)
	await _toward(c.winch_at[2], 120, 0.4)
	check("yard: the third winch turns", await _use("winch") and (await _read()).contains("breathes out") and GameState.flag("gg_board"))
	await _frames(200)
	for again in 2:
		await _put(Vector3(-81.5, 0.8, 134.6), -PI * 0.5)
		await _toward(Vector3(-93.0, 0.5, 134.8), 400, 0.6)
		check("yard: the way to the hall is open" + (" after leaving and a reload" if again else ""), ember.global_position.x < -91.5, "%s" % ember.global_position)
		if again == 0:
			await _reload()


func _aim(at: Vector3) -> void:
	var d: Vector3 = at - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)


## Jumps to a place a little higher than she is.
func _hop_to(top: Vector3) -> void:
	for tries in 3:
		# up to it, until something is in the way
		Input.action_press("move_forward")
		var was := INF
		for n in 260:
			_aim(top)
			await get_tree().physics_frame
			var now: float = _flat(top)
			if now < 0.5 or n > 8 and now > was - 0.02:
				break
			was = now
		if absf(ember.global_position.y - top.y) < 0.3 and _flat(top) < 1.2:
			return
		Input.action_press("jump")
		Input.action_press("move_forward")
		for i in 110:           # (until she has landed: on wings that can take longer than the jump)
			_aim(top)
			await get_tree().physics_frame
			if i > 14 and ember.is_on_floor():
				break
		Input.action_release("jump")
		Input.action_release("move_forward")
		await _frames(4)
		if absf(ember.global_position.y - top.y) < 0.3:
			break


func _board_float() -> bool:
	var c: GorgeCave = g.cave
	await _put(GorgeCave.on(GorgeCave.YARD, c.float_bearing(0) - 0.6, 12.6, -1.2))
	Input.action_press("move_forward")
	for i in 900:
		_aim(c.floats[0].global_position)
		await get_tree().physics_frame
		if ember.is_on_floor() and ember.global_position.y > 0.35:
			break
	Input.action_release("move_forward")
	await _frames(30)
	return ember.is_on_floor() and ember.global_position.y > 0.3


func _part_middle() -> void:
	for f: String in ["gg_wicket", "gg_winch0", "gg_winch1", "gg_winch2", "gg_board"]:
		GameState.flags[f] = true
	await _enter("village")
	_quiet_foes()
	await _read()
	var c: GorgeCave = g.cave
	var m: GorgeMiddle = c.middle
	await _put(Vector3(-93.0, 0.8, 134.8), -PI * 0.5)
	await _frames(10)
	await _toward(GorgeCave.on(GorgeCave.HALL, 0.25, 18.4, 0.5), 200, 0.6)
	check("middle: she knows it when she sees it", (await _read()).contains("wearing a BRIDGE"))
	# in the water in front of it
	var had: int = GameState.hearts
	for i in 1500:
		if i % 60 == 0:
			var ahead: float = m.at + m.turnabout * 0.60
			ember.global_position = GorgeCave.on(GorgeCave.HALL, ahead, GorgeMiddle.ROUND, -1.3)
		await get_tree().physics_frame
		if GameState.hearts < had:
			break
	check("middle: in the water in front of it is a poor place to be", GameState.hearts < had)
	GameState.heal_full()
	# up on a stack by the blocks
	var o := Vector3(cos(PI * 0.42), 0, sin(PI * 0.42))
	var t := Vector3(-o.z, 0, o.x)
	var h := Vector3(GorgeCave.HALL.x, 0, GorgeCave.HALL.y)
	await _put(h + o * 17.6 + t * 5.4 + Vector3(0, 0.6, 0))
	await _hop_to(h + o * 17.25 + t * 3.4 + Vector3(0, 1.45, 0))
	await _hop_to(h + o * 17.25 + t * 1.0 + Vector3(0, 2.5, 0))
	await _hop_to(c.stands[0] + Vector3(0, 0.05, 0))
	check("middle: up on a stack", ember.global_position.y > 3.2, "%s" % ember.global_position)
	var spots: Array[Vector3] = [c.stands[0], c.stands[1], c.stands[2]]
	var drops := 0
	while m.left() > 0 and drops < 9:
		drops += 1
		var s: Vector3 = spots[(drops - 1) % 3]
		await _put(s + Vector3(0, 0.2, 0))
		await _drop_on(m, s)
		if drops <= 3:
			check("middle: drop %d lands on its back" % drops, m._on_back(ember), "%s, it is at %s" % [m.to_local(ember.global_position), m.global_position])
		for i2 in 300:
			var target := Vector3.INF
			for d: Variant in m.dogs:
				if d != null:
					var p: Vector3 = (d[0] as Node3D).global_position
					if target == Vector3.INF or p.distance_to(ember.global_position) < target.distance_to(ember.global_position):
						target = p
			if target == Vector3.INF or not m._on_back(ember):
				break
			_aim(target)
			Input.action_press("move_forward")
			if _flat(target) > 1.0:
				await get_tree().physics_frame
				continue
			await _frames(3)
			Input.action_release("move_forward")
			await _press("attack")
			await _frames(20)
		Input.action_release("move_forward")
		if m.left() > 0:
			print("     after drop %d: %d dogs left" % [drops, m.left()])
	check("middle: all three dogs come out", m.left() == 0 and m.calm(), "%d drops" % drops)
	check("middle: ...and it breathes out", (await _read()).contains("NAILED"))
	# the lift
	for i3 in 2400:
		await get_tree().physics_frame
		if m.state == "rest" and absf(wrapf(PI - m.at, -PI, PI)) < 0.03 and m.low > -0.05 and m.st > 0.5:
			break
	await _put(GorgeCave.on(GorgeCave.HALL, PI, 18.0, 0.7))
	await _hop_to(m.to_global(Vector3(0, GorgeMiddle.TOP, 0)))
	check("middle: she can step onto it from the quay", m._on_back(ember), "%s" % m.to_local(ember.global_position))
	await _frames(330)
	check("middle: it lifts her", ember.global_position.y > 3.7, "%s" % ember.global_position)
	await _fly(GorgeCave.on(GorgeCave.HALL, PI, 18.6, 4.0), 200, 2)
	await _toward(c.room, 300, 0.8)
	check("middle: into Harriet's room", ember.global_position.x < -133.0 and ember.global_position.y > 3.8, "%s" % ember.global_position)
	var f2 := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), GorgeCave.on(GorgeCave.HALL, PI, 19.9, 4.0))
	for e: Array in [["boards", Vector3(0.1, 0.2, -6.2), "do not come back"], ["picture", Vector3(2.3, 0.2, -8.4), "just like yours"], ["tally", Vector3(-1.5, 0.2, -7.2), "I CUT it"], ["paperweight", Vector3(-0.35, 0.2, -7.5), "EMBER SHARD"]]:
		await _put(f2 * (e[1] as Vector3))
		check("middle: the %s" % e[0], await _use(e[0]) and (await _read()).contains(e[2]))
	check("middle: she knows the truth", GameState.flag("gg_truth") and GameState.flag("gg_builder_shard"))
	# out, on her own feet
	await _put(c.room)
	await _toward(GorgeCave.on(GorgeCave.HALL, PI, 17.0, 4.0), 300, 0.6)
	await _toward(GorgeCave.on(GorgeCave.HALL, PI - 0.25, 18.4, 0.5), 200, 0.8)
	await _frames(40)
	check("middle: down again to the quay", ember.is_on_floor() and ember.global_position.y < 1.0 or ember.swimming, "%s" % ember.global_position)
	var pts: Array = []
	for k in 19:
		pts.append(GorgeCave.on(GorgeCave.HALL, lerpf(PI - 0.3, 0.13, k / 18.0), 19.3, 0.5))
	pts.append(Vector3(-88.0, 0.5, 134.9))
	for k2 in 9:
		pts.append(GorgeCave.on(GorgeCave.YARD, lerpf(PI - 0.16, 0.16, k2 / 8.0), 17.0, 0.5))
	pts.append(Vector3(-40.0, 0.5, 134.9))
	await _way(pts, 500, 1.1)
	await _toward(L.midstream("last", 133.0), 500, 1.2)
	check("middle: and all the way out on foot, to the last pool", not c.holds(ember.global_position), "%s" % ember.global_position)
	await _reload()
	c = g.cave
	check("middle: it stays free", c.middle.calm() and c.middle.left() == 0)
	await _put(GorgeCave.on(GorgeCave.HALL, PI, 18.0, 0.7))
	await _frames(30)
	await _hop_to(c.middle.to_global(Vector3(0, GorgeMiddle.TOP, 0)))
	await _frames(330)
	check("middle: ...and still lifts, after a reload", ember.global_position.y > 3.7, "%s" % ember.global_position)


## Waits on a stack until it is about to pass underneath, then goes.
func _drop_on(m: GorgeMiddle, s: Vector3) -> void:
	var mine: float = Vector2(s.x - GorgeCave.HALL.x, s.z - GorgeCave.HALL.y).angle()
	for i in 3000:
		await get_tree().physics_frame
		var pace: float = GorgeMiddle.PACE[3 - m.left()] / GorgeMiddle.ROUND
		if m.state == "cruise" and m.low > -0.05 and absf(wrapf(mine - m.at - m.turnabout * pace * 0.95, -PI, PI)) < 0.03:
			break
	Input.action_press("move_forward")
	_aim(m.global_position)
	await _frames(4)
	Input.action_press("jump")
	await _frames(3)
	Input.action_release("jump")
	for i2 in 90:
		_aim(m.global_position)
		if Vector2(m.global_position.x - ember.global_position.x, m.global_position.z - ember.global_position.z).length() < 0.5:
			Input.action_release("move_forward")
		await get_tree().physics_frame
		if i2 > 10 and (ember.is_on_floor() or ember.swimming):
			break
	Input.action_release("move_forward")
	await _frames(3)


func _part_ferry() -> void:
	await _enter("village")
	_quiet_foes()
	await _read()
	var m: GorgeMiddle = g.cave.middle
	await _put(m._jetties[0] + Vector3(0, 0.2, 0))
	check("ferry: a bell, and nobody", await _use("bell") and (await _read()).contains("HERE"))
	GameState.flags["gg_wicket"] = true
	GameState.flags["gg_middle"] = true
	await _reload()
	m = g.cave.middle
	for e: Array in [[0, 1, "bridge pool"], [1, 2, "Head"], [2, 0, "last pool"]]:
		await _put(L.tow(GorgeMiddle.STOPS[e[0]][2]) + Vector3(0, 0.3, 0))
		await _toward(m._jetties[e[0]], 400, 0.7)
		check("ferry: out along the stage at %s" % GorgeMiddle.STOPS[e[0]][0], ember.is_on_floor() and _flat(m._jetties[e[0]]) < 1.0, "%s" % ember.global_position)
		if not (m.state == "moored" and m.stop == e[0]):
			await _use("bell")
			await _frames(170)
		check("ferry: it comes", m.state == "moored" and m.stop == e[0] and m.low > -0.1)
		check("ferry: it can be asked", await _use(e[2]))
		var t := 0
		var worst := 0.0
		while m.state == "ferry" and t < 4000:
			await get_tree().physics_frame
			t += 1
			worst = maxf(worst, L.shore(m.global_position.x, m.global_position.z))
		await _frames(20)
		check("ferry: ...and she is there", m.stop == e[1] and _flat(m._jetties[e[1]]) < 1.0 and ember.is_on_floor() and not ember.frozen, "%.0f s; nearest its middle came to a bank: %.1f m" % [t / 60.0, -worst])


# ---------------------------------------------------------------- what is put by

func _part_secrets() -> void:
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true}
	await _enter("village")
	_quiet_foes()
	await _read()
	# behind the water
	var f: Transform3D = L.frame("veil")
	await _put(L.tow(31.0) + Vector3(0, 0.3, 0))
	await _way([f * Vector3(0, 0, 1.5), f * Vector3(0.4, 0, -3.5), f * Vector3(0.6, 0, -6.8)], 400, 0.4)
	var had: int = GameState.sunstones
	check("secrets: the cache behind the water", await _use("cache") and (await _read()).contains("30 SUNSTONES") and GameState.sunstones == had + 30, "%s" % ember.global_position)
	await _put(f * Vector3(2.0, 0.3, -5.8))
	check("secrets: ...and a painting", await _use("painting") and (await _read()).contains("HELD THE FIRST ONE"))
	# through the bars
	f = L.frame("culvert")
	await _put(L.tow(-47.0) + Vector3(0, 0.3, 0))
	await _way([f * Vector3(0, 0, 0.4)], 300, 0.4)
	Input.action_press("move_forward")
	await _press("ash")
	for i in 100:
		_aim(f * Vector3(-0.3, 0, -4.0))
		await get_tree().physics_frame
		if _flat(f * Vector3(-0.3, 0, -4.0)) < 0.5:
			break
	Input.action_release("move_forward")
	await _frames(100)
	var shards: int = GameState.shards
	check("secrets: as ash, to the cage in the culvert", await CageBlows.smash(ember) and (await _read()).contains("EMBER SHARD") and GameState.shards == shards + 1, "%s" % ember.global_position)
	Input.action_press("move_forward")
	await _press("ash")
	for i2 in 100:
		_aim(f * Vector3(0, 0, 2.0))
		await get_tree().physics_frame
		if _flat(f * Vector3(0, 0, 2.0)) < 0.5:
			break
	Input.action_release("move_forward")
	await _frames(60)
	check("secrets: ...and out again", _flat(f * Vector3(0, 0, 2.0)) < 1.5)
	# fire
	f = L.frame("briar")
	await _put(L.bank(L.WEST, 107.0, 0.5) + Vector3(0, 0.3, 0))
	await _toward(f * Vector3(0, 0, 3.0), 300, 0.5)
	await _toward(f * Vector3(0, 0, 0.0), 6, 0.2)
	await _press("flare", 2)
	await _frames(120)
	await _toward(f * Vector3(-0.3, 0, -3.6), 300, 0.4)
	check("secrets: the cache behind the briar", await _use("cache") and (await _read()).contains("EMBER SHARD"), "%s" % ember.global_position)
	# the garden, on foot, and its bridge
	var on := func(z: float, y: float, d: float) -> Vector3: return Vector3(L.centre(z) + L.ledge_u(L.EAST, z, y) - d, y, z)
	var b0: float = L.base(L.EAST, -88.0)
	await _put(L.tow(-58.0) + Vector3(0, 0.3, 0))
	await _way([on.call(-63.5, b0 - 1.5, 1.3), on.call(-70.0, b0 + 0.2, 1.3), on.call(-78.0, b0 + 3.4, 1.3), on.call(-86.0, b0 + 6.2, 1.3), on.call(-93.0, b0 + 6.2, 1.8), g.places_.span.global_position + Vector3(0.2, 0, 1.6)], 600, 0.8)
	check("secrets: up to the hanging garden, on foot", ember.global_position.y > b0 + 5.8, "%s" % ember.global_position)
	check("secrets: the garden's bridge can be mended", await _mend(g.places_.span))
	await _way([g.places_.span.global_position + Vector3(0, 0, -1.0), g.places_.garden_top + Vector3(-0.8, 0, 0)], 600, 0.7)
	check("secrets: the cache in the flowers", await _use("cache") and (await _read()).contains("EMBER SHARD"), "%s" % ember.global_position)
	# wings
	await _put(L.frame("stair_e") * Vector3(0, 0.3, 2.0))
	await _beat_up(g.places_.shelf_at)
	check("secrets: the swifts' shelf, on wingbeats", ember.global_position.y > 20.5 and ember.is_on_floor(), "%s" % ember.global_position)
	await _toward(g.places_.shelf_at + Vector3(0, 0, 0.8), 120, 0.3)
	check("secrets: ...fifty", GameState.flag("gg_s_shelf"))
	check("secrets: three shards and the cage's, so far", GameState.shards == shards + 3, "%d" % (GameState.shards - shards))
	await _reload()
	check("secrets: all of it is kept", GameState.flag("cache_gg_veil") and GameState.flag("cache_gg_garden") and GameState.flag("cache_gg_briar") and GameState.flag("freed_gg_culvert") and g.places_.bramble.burnt)
	await _put(L.frame("veil") * Vector3(0.6, 0.3, -6.2))
	check("secrets: ...and not to be had twice", not GameState.prompt_text.contains("cache"))


func _beat_up(to: Vector3) -> void:
	Input.action_press("move_forward")
	_aim(to)
	await _frames(4)
	Input.action_press("jump")
	var hold := 0
	for i in 500:
		_aim(to)
		if _flat(to) < 0.8:
			Input.action_release("move_forward")
		hold += 1
		if ember.gliding and ember.beats > 0 and hold > 26 and ember.global_position.y < to.y + 1.0:
			Input.action_release("jump")
			await get_tree().physics_frame
			Input.action_press("jump")
			hold = 0
		await get_tree().physics_frame
		if i > 40 and ember.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(10)


## With only what she has when she first comes, those places stay shut - and nothing on the way down needs more.
func _part_locked() -> void:
	await _enter("village")
	_quiet_foes()
	await _read()
	var f: Transform3D = L.frame("culvert")
	await _put(f * Vector3(0, 0.4, 3.0))
	await _toward(f * Vector3(-0.3, 0, -4.0), 200, 0.5)
	print("     at the bars: %s of %s" % [f.affine_inverse() * ember.global_position, _against()])
	check("locked: the bars stop her", _flat(f * Vector3(0, 0, -1.3)) < 1.4 and ember.global_position.distance_to(f * Vector3(0, 0, -3.0)) > 1.6)
	check("locked: ...and can be looked through", await _use("bars") and (await _read()).contains("THISTLE"))
	f = L.frame("briar")
	await _put(f * Vector3(0, 0.3, 3.0))
	await _toward(f * Vector3(-0.3, 0, -4.0), 200, 0.5)
	check("locked: the briar stops her", ember.global_position.distance_to(f * Vector3(-0.4, 0, -5.0)) > 4.0)
	await _put(g.places_.span.global_position + Vector3(0.2, 0.3, 1.2))
	check("locked: the garden's posts can be looked at", await _use("posts") and (await _read()).contains("isn't"))
	await _fly(g.places_.garden_top, 500)
	check("locked: ...and the top terrace is out of reach", ember.global_position.y < g.places_.garden_top.y - 1.0, "%s" % ember.global_position)
	await _put(L.frame("stair_e") * Vector3(0, 0.3, 2.0))
	await _fly(g.places_.shelf_at, 500)
	check("locked: so is the swifts' shelf", ember.global_position.y < 16.0, "%s" % ember.global_position)


# ---------------------------------------------------------------- where it stops

func _part_edges() -> void:
	await _enter("village")
	_quiet_foes()
	await _read()
	# the Swallow
	await _put(L.midstream("last", 140.0) - Vector3(0, 1.2, 0), 0.0)
	Input.action_press("move_forward")
	for i in 600:
		rig.yaw = PI
		if i > 200:
			Input.action_press("block")
		await get_tree().physics_frame
	Input.action_release("move_forward")
	Input.action_release("block")
	check("edges: the boom keeps her out of the Swallow", ember.global_position.z < 149.0, "%s" % ember.global_position)
	await _toward(L.midstream("last", 143.5), 200, 1.0)
	await _toward(L.tow(144.0), 700, 1.0)
	check("edges: ...and she can get out from there", ember.is_on_floor() and not ember.swimming, "%s" % ember.global_position)
	# under the Head
	await _put(L.midstream("head", -140.0) - Vector3(0, 1.2, 0), PI)
	await _toward(L.ground(0.0, -153.0), 500, 0.5)
	check("edges: the wall behind the Head is a wall", ember.global_position.z > -154.0, "%s" % ember.global_position)
	# against every wall, at a run
	var out := 0
	for i2 in 28:
		var z: float = -140.0 + i2 * 10.3
		var side: int = i2 % 2
		await _put(L.bank(side, z, 0.7) + Vector3(0, 0.4, 0))
		var sg: float = -1.0 if side == L.WEST else 1.0
		await _toward(Vector3(L.centre(z) + sg * 60.0, 0, z), 70, 0.5)
		if not L.inside(ember.global_position.x, ember.global_position.z, -4.5) or ember.global_position.y < L.level(ember.global_position.x, ember.global_position.z) - 4.0:
			out += 1
			print("     through the wall at ", ember.global_position)
	check("edges: no way through the walls on foot", out == 0)
	# drowning
	await _put(L.tow(40.0) + Vector3(0, 0.3, 0))
	await _frames(60)
	var m: Vector3 = L.midstream("pool", 44.0)
	await _put(m - Vector3(0, 1.3, 0))
	GameState.hearts = 1
	ember.breath = 1.0
	Input.action_press("block")
	var fell0: int = EmberPlayer.falls
	for i3 in 400:
		await get_tree().physics_frame
		if EmberPlayer.falls > fell0:
			break
	Input.action_release("block")
	check("edges: she can drown (no words: her hearts run out)", EmberPlayer.falls > fell0)
	await _read()
	await _frames(30)
	check("edges: ...and wakes on the bank", ember.is_on_floor() and _flat(L.tow(40.0)) < 4.0 and GameState.hearts == GameState.max_hearts, "%s" % ember.global_position)
	# out over the top
	await _put(Vector3(L.centre(0.0), L.RIM + 6.0, 0.0))
	for i4 in 200:
		await get_tree().physics_frame
		if GameState.message_text != "":
			break
	check("edges: nothing up there but the top", (await _read()).contains("stairs"))
	await _frames(60)
	check("edges: ...and she is put back", ember.global_position.y < 10.0 and not ember.frozen, "%s" % ember.global_position)


## From anywhere in the water she can get out, and from either bank and every island she can get to the towpath.
func _part_climb() -> void:
	await _enter("village")
	_quiet_foes()
	await _read()
	var bad := 0
	for i in 30:
		var z: float = -138.0 + i * 9.5
		var side: int = L.EAST if i % 3 else L.WEST
		var from: Vector3 = L.bank(side, z, 0.0)
		var id := ""
		for c: Array in L.CHANNELS:
			if z >= float(c[1]) + 3.0 and z <= float(c[2]) - 3.0:
				var mid: float = L.tab(c[3], z)
				if id == "" or (mid > L.tab(L.CHANNELS.filter(func(e: Array) -> bool: return e[0] == id)[0][3], z)) == (side == L.EAST):
					id = c[0]
		if id == "":
			continue
		await _put(L.midstream(id, z) - Vector3(0, 1.2, 0))
		Input.action_press("move_forward")
		var ok := false
		for k in 700:
			var a: Vector3 = L.bank(side, minf(ember.global_position.z + (2.0 if k < 350 else 8.0), 143.0), 0.5)
			_aim(a)
			await get_tree().physics_frame
			if OS.get_cmdline_user_args().has("why") and absf(z + 43.0) < 1.0 and k % 30 == 0:
				print("       %s u %.1f shore %.2f swimming %s %s" % [ember.global_position, ember.global_position.x - L.centre(ember.global_position.z), L.shore(ember.global_position.x, ember.global_position.z), ember.swimming, _against()])
			if ember.is_on_floor() and not ember.swimming and L.shore(ember.global_position.x, ember.global_position.z) > 0.5:
				ok = true
				break
		Input.action_release("move_forward")
		if not ok:
			bad += 1
			print("     could not get out: from %s (%s, %s) to %s" % [L.midstream(id, z), id, "west" if side == L.WEST else "east", ember.global_position], _against(), " swimming ", ember.swimming, " wants ", L.bank(side, ember.global_position.z + 2.0, 0.5))
	check("climb: out of the river on either side, all the way down", bad == 0, "%d places failed" % bad)
	for isle: Vector2 in [Vector2(-0.2, -85.0), Vector2(0.0, -6.0), Vector2(0.0, 95.0)]:
		await _put(L.ground(isle.x, isle.y) + Vector3(0, 0.4, 0))
		var ok2 := false
		Input.action_press("move_forward")
		for k2 in 1500:
			_aim(L.tow(minf(ember.global_position.z + 3.0, 143.0)))
			await get_tree().physics_frame
			var u: float = ember.global_position.x - L.centre(ember.global_position.z)
			if ember.is_on_floor() and absf(u - L.tow_u(ember.global_position.z)) < 1.2:
				ok2 = true
				break
		Input.action_release("move_forward")
		check("climb: off the island at z %.0f to the towpath" % isle.y, ok2, "%s" % ember.global_position)
	for z2: float in [-128.0, -85.0, -20.0, 5.0, 92.0, 112.0, 141.0]:
		await _put(L.bank(L.WEST, z2, 0.25 if z2 < -120.0 else 0.5) + Vector3(0, 0.4, 0))
		var ok3 := false
		Input.action_press("move_forward")
		for k3 in 2400:
			var p: Vector3 = ember.global_position
			if p.z > -30.0 and p.z < 18.0 and p.x < L.centre(p.z):
				_aim(L.midstream("oldman", p.z + 5.0))            # (his head is in the way: with the water, through it)
			else:
				_aim(L.tow(clampf(p.z + 2.5, -150.0, 141.0)) if L.shore(p.x, p.z) < 0.6 or k3 < 400 else L.tow(p.z))
			await get_tree().physics_frame
			if ember.is_on_floor() and absf(p.x - L.centre(p.z) - L.tow_u(p.z)) < 1.2:
				ok3 = true
				break
		Input.action_release("move_forward")
		check("climb: from the west bank at z %.0f across to the towpath" % z2, ok3, "%s" % ember.global_position)


func _part_keep() -> void:
	# everything done; and the lot survives being written down
	GameState.flags["gg_wicket"] = true
	for i in 3:
		GameState.flags["gg_winch%d" % i] = true
		GameState.flags["gg_dog%d" % i] = true
		GameState.flags["gg_boat%d" % i] = true
		GameState.flags["gg_prop%d" % i] = true
	for f: String in ["gg_board", "gg_middle", "gg_truth", "gg_told", "gg_builder_shard", "gg_wedge", "gg_wedged", "gg_arrived", "cache_gg_veil", "cache_gg_briar", "burnt_gg_briar", "cache_gg_garden", "freed_gg_culvert"]:
		GameState.flags[f] = true
	GameState.flags["q_boats"] = 2
	GameState.flags["q_sound"] = 2
	var was: String = GameState.save_path
	GameState.save_path = "user://test_gorge_%d.json" % OS.get_process_id()
	GameState.area = "gorge"
	GameState.save_game()
	GameState.new_game()
	check("keep: a new game has none of it", not GameState.flag("gg_wicket"))
	check("keep: the save loads", GameState.load_game() and GameState.area == "gorge")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	GameState.save_path = was
	await _enter(GameState.area)
	check("keep: loading a save made down here puts her on the west landing", ember.is_on_floor() and absf(ember.global_position.y - 14.0) < 0.6, "%s" % ember.global_position)
	check("keep: she is not told everything again", GameState.message_text == "", GameState.message_text)
	check("keep: the gates are up", g.river.gate.position.y > L.sill("wicket") + 5.0 and g.cave.board.position.y > 3.0)
	check("keep: the briar is gone, the boats are taken, it is at peace", g.places_.bramble.burnt and not g.folk.boats[0].visible and g.cave.middle.calm())
	var stone: int = 0
	for c in g.get_children():
		if c is Sunstone:
			stone += 1
	GameState.flags["gg_s1"] = true
	await _reload()
	var now: int = 0
	for c2 in g.get_children():
		if c2 is Sunstone:
			now += 1
	check("keep: a sunstone picked up stays picked up", now == stone - 1, "%d of %d" % [now, stone])


# ---------------------------------------------------------------- the ways in, above

func _part_link() -> void:
	for id: String in ["village", "field"]:
		while main._busy:
			await get_tree().process_frame
		await main.goto(id, true)
		await _frames(5)
		var area: Node3D = main.area
		var st := area.get_node_or_null("GorgeStair") as GorgeStair
		if st == null:
			st = GorgeStair.new(area)
			area.add_child(st)
		await _frames(5)
		GameState.clear_all_messages()
		# is anything else standing there?
		var space := area.get_world_3d().direct_space_state
		var q := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 4.2
		q.shape = ball
		q.transform = Transform3D(Basis.IDENTITY, st.global_position + Vector3(0, 1.0, 0))
		var others: Array[String] = []
		for h: Dictionary in space.intersect_shape(q, 32):
			var n: Node = h["collider"]
			if not st.is_ancestor_of(n) and n != ember:
				others.append("%s %s" % [n, (n as Node3D).global_position])
		print("     near the stair in the %s (at %s): %s" % [id, st.global_position, others])
		var out: Array = GorgeStair.way_out(area)
		await _put(out[0], out[1])
		check("link: %s: she comes out on her feet" % id, ember.is_on_floor() and _flat(out[0]) < 0.7, "%s" % ember.global_position)
		went.clear()
		await _frames(60)
		check("link: %s: ...and is not sent straight back" % id, went.is_empty())
		GameState.items.erase("phoenix_plume")
		st.get_node("Door").free()
		st._door(true)
		await _toward(st.global_position, 200, 0.3)
		print("     at the door: %s%s" % [st.to_local(ember.global_position), _against()])
		check("link: %s: barred, before she has wings" % id, went.is_empty() and st._shut and GameState.prompt_text == "Try the door", GameState.prompt_text)
		await _press("interact")
		check("link: %s: and it will not open" % id, (await _read()).contains("won't open"))
		GameState.items["phoenix_plume"] = true
		await _put(out[0], out[1])
		await _toward(st.global_position, 260, 0.3)
		check("link: %s: and down she goes" % id, went.has("gorge"), "%s" % ember.global_position)
		await _frames(5)
	# with Pinch
	GameState.flags["earwig"] = true
	while main._busy:
		await get_tree().process_frame
	await _enter("field")
	await _read()
	await _frames(60)
	var pinch: Earwig = null
	for e in get_tree().get_nodes_in_group("earwig"):
		if g.is_ancestor_of(e):
			pinch = e as Earwig
	check("link: Pinch comes down too, and stands on something", pinch != null and pinch.global_position.y > 10.0, "%s" % (pinch.global_position if pinch else Vector3.ZERO))
	GameState.flags.erase("earwig")


## The same questions tools/test_rest.gd asks: does what ought to stand on something stand on something?
func _part_rest() -> void:
	await _enter("village")
	await _read()
	var feel: Node = load("res://tools/test_rest.gd").new()
	feel.set("main", main)
	var things: Array = []
	feel.call("_gather", g, things)
	var bad: Array[String] = []
	for t: Node3D in things:
		var why: String = feel.call("_look", t)
		if why != "":
			bad.append("%s at %s: %s" % [feel.call("_kind", t), t.global_position, why])
	for b in bad:
		print("     ", b)
	check("rest: %d things, all standing on something" % things.size(), bad.is_empty())
	feel.free()


func _part_fps() -> void:
	await _enter()
	for e: Array in [["west landing", L.frame("stair_w") * Vector3(0, 0, 2.0)], ["the fire", L.ground(-10.5, 46.0)], ["footbridge", Vector3(L.centre(66.0), 5.6, 66.0)], ["the Old Man", L.ground(-1.0, -22.0)], ["the Head", L.tow(-126.0)], ["garden", L.tow(-84.0)], ["last fork", L.tow(74.0)], ["last pool", L.tow(136.0)], ["the yard", GorgeCave.on(GorgeCave.YARD, 0.4, 17.0, 0.5)], ["the hall", GorgeCave.on(GorgeCave.HALL, 0.4, 18.5, 0.5)]]:
		await _put((e[1] as Vector3) + Vector3(0, 0.4, 0))
		rig.pitch = 0.0
		var t: int = Time.get_ticks_usec()
		for i in 240:
			rig.yaw += TAU / 240.0
			await get_tree().process_frame
		print("     %-12s %.0f frames a second, turning a full circle; %d draw calls" % [e[0], 240e6 / (Time.get_ticks_usec() - t), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


## Not a test: where would a stairhead have room? Prints the clear places near a point.
func _part_room() -> void:
	for e: Array in [["village", Vector2(39.0, -11.0), 7.0], ["field", Vector2(-438.0, 0.0), 32.0]]:
		while main._busy:
			await get_tree().process_frame
		await main.goto(e[0], true)
		await _frames(5)
		var area: Node3D = main.area
		var space := area.get_world_3d().direct_space_state
		var c: Vector2 = e[1]
		var r: float = e[2]
		for i in 11:
			for j in 11:
				var x: float = c.x - r + i * r / 5.0
				var z: float = c.y - r + j * r / 5.0
				if e[0] == "village" and WorldChasm.near(x, z, 2.5):
					continue
				var low := 1e9
				var high := -1e9
				for k in 8:
					var y: float = area.height_at(x + cos(k * TAU / 8.0) * 3.0, z + sin(k * TAU / 8.0) * 3.0)
					low = minf(low, y)
					high = maxf(high, y)
				var q := PhysicsShapeQueryParameters3D.new()
				var b := SphereShape3D.new()
				b.radius = 5.4
				q.shape = b
				q.transform = Transform3D(Basis.IDENTITY, Vector3(x, area.height_at(x, z) + 1.0, z))
				var n := 0
				for h: Dictionary in space.intersect_shape(q, 32):
					var node: Node3D = h["collider"]
					if node != ember and node.global_position.length() > 0.1:
						n += 1
				if n == 0 and high - low < 1.0:
					print("     %s: clear at (%.1f, %.1f), %.2f of slope, path %.2f" % [e[0], x, z, high - low, area.path_at(x, z)])
