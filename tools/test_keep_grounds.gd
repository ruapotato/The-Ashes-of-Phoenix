extends Node
## The Burnt Keep's grounds, with real inputs.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_keep_grounds.tscn -- play [parts]
## Parts (independent, may run side by side): build way watch post climb secrets broken edge peace link; "fps" needs a window
## Add "shots" (and drop --headless) for review pictures in res://screens/keep_grounds_*.png; "shots 03 11" for some of them

const L := preload("res://scripts/world/keep_land.gd")

var fails := 0
var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var g: KeepGrounds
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


## Puts the grounds in place the way main.goto would.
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
	g = KeepGrounds.new()
	g.name = "Area"
	main.area = g
	main.area_name = "grounds"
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
	GameState.area = "grounds"
	await _frames(12)


func _fresh() -> void:
	for k: String in GameState.flags.keys():
		if k.begins_with("kg_") or k.begins_with("cache_kg") or k == "keep_done" or k == "freed_keep_balcony":
			GameState.flags.erase(k)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true}
	GameState.max_hearts = 5
	GameState.heal_full()


func _quiet_foes() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if g.is_ancestor_of(e):
			e.queue_free()


func _put(p: Vector3, yaw: float = INF) -> void:
	Input.action_release("move_forward")
	GameState.clear_all_messages()
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	if yaw != INF:
		ember.rotation.y = yaw
		rig.yaw = yaw + PI
	await _frames(15)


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
	for p: Variant in pts:
		var at: Vector3 = p if p is Vector3 else g.ground((p as Vector2).x, (p as Vector2).y)
		left = await _toward(at, k, near)
		if left > near + 0.1:
			print("     stopped %.1f short of %s at %s" % [left, at, ember.global_position])
	return left


func _press(a: String, hold: int = 3) -> void:
	Input.action_press(a)
	await _frames(hold)
	Input.action_release(a)
	await _frames(3)


## Uses whatever is offered here, and reads everything it says.
func _use(want: String) -> bool:
	await _frames(3)
	var ok: bool = GameState.prompt_text.contains(want)
	if not ok:
		print("     wanted '%s', offered '%s' at %s" % [want, GameState.prompt_text, ember.global_position])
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


func _near(who: String) -> Vector3:
	var at: Array = g.spots[who]
	return (at[0] as Vector3) + Vector3(sin(at[1]), 0, cos(at[1])) * 1.4 + Vector3(0, 0.2, 0)


## Jumps toward a point and holds the glide until she lands.
func _glide(to: Vector3, run_up: int = 6, k: int = 900) -> void:
	var d: Vector3 = to - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)
	Input.action_press("move_forward")
	await _frames(run_up)
	Input.action_press("jump")
	for i in k:
		d = to - ember.global_position
		if Vector2(d.x, d.z).length() > 1.0:
			rig.yaw = atan2(-d.x, -d.z)
		else:
			Input.action_release("move_forward")
		await get_tree().physics_frame
		if i > 20 and ember.is_on_floor():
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
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	WorldLife.weather = "clear"
	WorldLife.weather_left = 9999.0
	_fresh()
	await _frames(5)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("shots"):
		await _shots()
	else:
		var parts: Dictionary = {"build": _build, "way": _way_in, "watch": _watch, "post": _posts, "climb": _climb, "secrets": _secrets, "broken": _broken, "edge": _edge, "peace": _peace, "link": _link, "fps": _fps}
		var asked: Array = Array(args).filter(func(x: String) -> bool: return parts.has(x))
		for part: String in (parts.keys().slice(0, -1) if asked.is_empty() else asked):
			_fresh()
			await (parts[part] as Callable).call()
		print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


func _build() -> void:
	var t: int = Time.get_ticks_msec()
	var w := KeepGrounds.new()
	print("     built in %d ms, %d children, %d graves" % [Time.get_ticks_msec() - t, w.get_child_count(), w.graves])
	w.free()
	t = Time.get_ticks_msec()
	await _enter("field")
	print("     second time %d ms" % (Time.get_ticks_msec() - t))


func _fps() -> void:
	await _enter()
	for e: Array in [["arrival", g.ground(0, 88), 0.05], ["inner ward", g.ground(0, -20), 0.1], ["garden", g.ground(-70, 4), 0.0], ["graveyard", g.ground(62, -24), 0.0], ["the nest", g.nest + Vector3(2.0, 0, 2.0), -0.2]]:
		await _put(e[1] + Vector3(0, 0.4, 0))
		rig.pitch = e[2]
		var t: int = Time.get_ticks_usec()
		for i in 240:
			rig.yaw += TAU / 240.0
			await get_tree().process_frame
		print("     %-12s %.0f frames a second, turning a full circle; %d draw calls" % [e[0], 240e6 / (Time.get_ticks_usec() - t), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


# ---------------------------------------------------------------- the way in

func _area(name_: String, k: int = 500) -> bool:
	for i in k:
		await get_tree().physics_frame
		if main.area_name == name_ and not main._busy:
			return true
		if went.has(name_):
			return true
	return false


func _way_in() -> void:
	await main.goto("field", true)
	await _frames(10)
	var f: Field = main.area
	var d: KeepDrain = f.get_node_or_null("KeepDrain")
	if d == null:
		d = KeepDrain.at_keep(f)
		f.add_child(d)
	await _frames(5)
	var out := func(x: float, z: float) -> Vector3: return d.to_global(Vector3(x, 0.3, z))
	# it stands on the ground, clear of what is already there
	for c: Array in [[Vector2(-4.4, -5.5), 0.25, 1.6], [Vector2(4.4, -5.5), 0.25, 1.6], [Vector2(-5.2, 6.0), 0.0, 5.9], [Vector2(5.2, 6.0), 0.0, 5.9], [Vector2(-12.4, 1.7), 0.0, 4.4], [Vector2(12.4, 1.7), 0.0, 4.4]]:
		var w: Vector3 = d.to_global(Vector3((c[0] as Vector2).x, 0, (c[0] as Vector2).y))
		var gap: float = w.y - f.height_at(w.x, w.z)
		check("its footings reach the ground at %s and are not buried" % c[0], gap > float(c[1]) and gap < float(c[2]), "%.2f" % gap)
	for sx: float in [-1.0, 1.0]:
		await _put(d.to_global(Vector3(sx * 15.0, 0.6, 1.8)) - Vector3(0, 3.6, 0))
		await _toward(d.to_global(Vector3(sx * 2.4, 0, 1.6)), 400)
		if OS.get_cmdline_user_args().has("why"):
			for i in ember.get_slide_collision_count():
				var hit: KinematicCollision3D = ember.get_slide_collision(i)
				print("     touching ", hit.get_collider(), " ", d.to_local(hit.get_position()), hit.get_normal(), " ", (hit.get_collider() as Node).get_children().map(func(n: Node) -> String: return str(n.get_class())))
		check("up the steps from the %s" % ("east" if sx > 0.0 else "west"), d.to_local(ember.global_position).y > -0.2 and absf(d.to_local(ember.global_position).x) < 4.0, "%s" % d.to_local(ember.global_position))
	await _put(out.call(1.65, 3.0), d.rotation.y + PI)
	await _toward(out.call(1.65, -3.0), 90)
	check("the door is barred", d.to_local(ember.global_position).z > -0.3)
	await _put(out.call(-2.0, 3.0), d.rotation.y + PI)
	check("the gutter can be read", await _use("gutter"))
	var said: String = await _read()
	check("...and hints at the egg", said.contains("ONLY DUCKS") and said.contains("room on the other side"))
	# straight up the gutter on foot, and as ash
	await _put(out.call(-2.0, 2.2) + Vector3(0, 0.3, 0), d.rotation.y + PI)
	await _toward(out.call(-2.0, -3.0), 120)
	check("she does not fit", d.to_local(ember.global_position).z > -0.1, "z %.2f" % d.to_local(ember.global_position).z)
	Input.action_press("move_forward")
	await _press("ash")
	await _frames(110)
	Input.action_release("move_forward")
	check("nor does she as ash", d.to_local(ember.global_position).z > -0.1)
	# beside the gutter, facing it
	await _put(out.call(-0.75, 3.2), d.rotation.y - PI * 0.5)
	await _press("egg")
	await _frames(20)
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	check("the egg goes in the water", egg != null and egg.afloat, str(egg.global_position - d.global_position) if egg != null else "")
	for i in 7:
		await _frames(80)
		if OS.get_cmdline_user_args().has("why"):
			print("     egg ", d.to_local(egg.global_position), " afloat ", egg.afloat, " v ", egg.velocity)
			for c in egg.get_slide_collision_count():
				print("       ", egg.get_slide_collision(c).get_collider(), egg.get_slide_collision(c).get_normal())
	egg = PhoenixEgg.out(get_tree())
	check("the water takes it in under the wall", egg != null and d.to_local(egg.global_position).z < -2.7, "z %.2f" % (d.to_local(egg.global_position).z if egg != null else 99.0))
	await _press("egg")
	await _frames(50)
	var q: Vector3 = d.to_local(ember.global_position)
	check("she hatches inside", q.z < -2.5 and absf(q.x) < 3.6, str(q))
	# out of the gutter and to the bar
	Input.action_press("jump")
	await _toward(out.call(0.6, -3.0), 90)
	Input.action_release("jump")
	await _toward(out.call(1.6, -2.2), 120, 0.4)
	check("the bar can be lifted", await _use("bar"))
	await _read()
	await _frames(130)
	check("...and it is remembered", GameState.flag("kg_postern"))
	await _toward(out.call(1.65, 4.0), 240)
	check("she can walk out by the door", d.to_local(ember.global_position).z > 2.5)
	await _toward(out.call(1.65, 0.5), 200)
	Input.action_press("move_forward")
	for i in 240:
		var to: Vector3 = d.to_global(Vector3(0.4, 0, -6.4)) - ember.global_position
		rig.yaw = atan2(-to.x, -to.z)
		await get_tree().physics_frame
		if went.has("grounds"):
			break
	Input.action_release("move_forward")
	check("walking in, and through the arch, leads to the grounds", went.has("grounds"))
	while main._busy:
		await get_tree().process_frame
	await _enter("field")
	check("she arrives inside the wall, on the ground", ember.is_on_floor() and L.outside(ember.global_position.x, ember.global_position.z) < -2.0)
	await _read()
	went.clear()
	await _toward(Vector3(0, 0, 107.4), 300)
	check("and can go back the same way", went.has("field"))
	while main._busy:
		await get_tree().process_frame
	var back: Array = KeepDrain.way_out(main.area)
	check("coming out, there is open ground in front of the door", (back[0] as Vector3).distance_to(d.global_position if is_instance_valid(d) else back[0]) < 6.0)


# ---------------------------------------------------------------- the watch

func _listen(who: String) -> String:
	await _put(_near(who), float(g.spots[who][1]) + PI)
	await _use("Listen")
	return await _read()


func _watch() -> void:
	await _enter("field")
	_quiet_foes()
	await _read()
	await _put(g.spots["board"][0] + Vector3(0, 0.3, 0), float(g.spots["board"][1]))
	check("the watch board can be read", await _use("watch board"))
	check("...and gives the order", (await _read()).contains("WHISTLES"))
	check("Tam wants his boot", (await _listen("Tam")).contains("one boot") and g.watch.follower == null)
	check("Perrin will not move for nobody", (await _listen("Perrin")).contains("feet hurt") and KeepWatch.step() == 0)
	# the kennel: bars, and ash
	await _put(g.spots["kennel"][0] + Vector3(0, 0.2, 0), float(g.spots["kennel"][1]))
	var boot: Vector3 = g.spots["boot"][0]
	await _toward(boot, 100)
	check("the kennel's bars stop her", _flat(boot) > 1.8, "%.1f" % _flat(boot))
	Input.action_press("move_forward")
	await _press("ash")
	for i in 100:
		var d: Vector3 = boot - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		if _flat(boot) < 0.9:
			break
	Input.action_release("move_forward")
	await _frames(100)
	check("as ash she is through", _flat(boot) < 1.6, "%.1f" % _flat(boot))
	check("the boot is there to take", await _use("boot"))
	await _read()
	check("she has it", GameState.flag("kg_boot"))
	await _frames(60)
	Input.action_press("move_forward")
	await _press("ash")
	var out_: Vector3 = g.spots["kennel"][0]
	for i2 in 110:
		var d2: Vector3 = out_ - ember.global_position
		rig.yaw = atan2(-d2.x, -d2.z)
		await get_tree().physics_frame
	Input.action_release("move_forward")
	check("and out again", _flat(out_) < 2.0, "%.1f" % _flat(out_))
	await _listen("Tam")
	check("boot on, Tam comes along", g.watch.follower != null and g.watch.follower.who == "Tam")
	# wrong people
	for who: String in ["Cook", "Nan", "Wat", "Ives", "Odo", "Bess", "Dunstan"]:
		var s: String = await _listen(who)
		check("%s is not the one who whistles" % who, KeepWatch.step() == 0 and s.contains("Mine WHISTLES"), s.left(50))
	# a real walk with him behind her
	await _put(g.ground(-40, 48) + Vector3(0, 0.3, 0))
	await _way([Vector2(-64, 42), Vector2(-72, 26)])
	await _frames(30)
	check("he keeps up", g.watch.follower.global_position.distance_to(ember.global_position) < 5.0, "%.1f" % g.watch.follower.global_position.distance_to(ember.global_position))
	await _listen("Perrin")
	check("Tam relieves Perrin", KeepWatch.step() == 1 and g.watch.follower == null)
	check("Tam stays, and talks of it", g.watch.folk["Tam"].global_position.distance_to(g.spots["Perrin"][0]) < 2.0)
	# a save in the middle of it
	GameState.save_path = "user://test_keep_grounds.json"
	GameState.save_game()
	GameState.flags = {}
	check("the save opens", GameState.load_game() and KeepWatch.step() == 1 and GameState.area == "grounds")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_keep_grounds.json"))
	GameState.save_path = GameState.SAVE_PATH
	await _enter()
	_quiet_foes()
	await _read()
	check("Tam is still on the tower", g.watch.folk["Tam"].global_position.distance_to(g.spots["Perrin"][0]) < 2.0)
	await _listen("Perrin")
	check("Perrin comes along", g.watch.follower != null and g.watch.follower.who == "Perrin")
	check("hens are not THE birds", (await _listen("Nan")).contains("eleven hens") and KeepWatch.step() == 1)
	await _listen("Bess")
	check("Perrin relieves Bess", KeepWatch.step() == 2)
	await _listen("Bess")
	check("Bess comes along", g.watch.follower != null and g.watch.follower.who == "Bess")
	check("Dunstan will not hand over a cold brazier", (await _listen("Dunstan")).contains("COLD BRAZIER") and KeepWatch.step() == 2)
	# a real bolt at it
	var fire: Vector3 = g.watch.brazier.global_position
	await _put(fire + Vector3(0.5, 0.3, 4.5))
	await _toward(fire, 14, 2.0)
	await _press("flare")
	await _frames(60)
	check("the wand lights it", g.watch.brazier.lit and GameState.flag("kg_brazier"))
	await _read()
	await _listen("Dunstan")
	check("Bess relieves Dunstan", KeepWatch.step() == 3)
	await _put(g.spots["Gate"][0] + Vector3(-5, 0.3, 0))
	await _frames(20)
	await _toward(g.spots["Gate"][0], 200, 0.2)
	await _frames(30)
	check("standing in the prints alone does nothing", KeepWatch.step() == 3)
	await _listen("Dunstan")
	check("Dunstan comes along", g.watch.follower != null and g.watch.follower.who == "Dunstan")
	await _put(g.spots["Gate"][0] + Vector3(-5, 0.3, 0))
	await _frames(30)
	check("at the gate he asks where she is", (await _read()).contains("NOBODY"))
	await _toward(g.spots["Gate"][0], 200, 0.2)
	await _frames(60)
	var told: String = await _read()
	check("she stands in the prints and is relieved", KeepWatch.step() == KeepWatch.LAST and told.contains("I relieve you"), "step %d, %.2f off" % [KeepWatch.step(), _flat(g.spots["Gate"][0])])
	await _frames(240)
	await _read()
	await _frames(240)
	check("the watch has gone in", get_tree().get_nodes_in_group("keep_echo").all(func(e: Node) -> bool: return not (e as KeepEcho).who in KeepWatch.ORDER))
	# up to the door, which opens for her
	await _put(g.ground(0, -38) + Vector3(0, 0.3, 0))
	check("the door is still shut", not GameState.flag("kg_door"))
	await _toward(g.ground(0, -50), 400)
	await _frames(480)
	await _read()
	check("the great door opens", GameState.flag("kg_door") and g.wards.leaves[0].rotation.y > 1.3 and not ember.frozen)
	went.clear()
	await _toward(Vector3(0, 5, -61.6), 400, 0.5)
	for i in 300:                 # (she walks in through the threshold: that takes a moment)
		if went.has("keep"):
			break
		await _frames(1)
	check("and walking in under it leads to the keep", went.has("keep"), "at %s" % ember.global_position)
	while main._busy:
		await get_tree().process_frame
	await _enter("keep")
	check("she comes out in front of it, door open", ember.is_on_floor() and _flat(Vector3(0, 0, -54)) < 1.0 and g.wards.leaves[0].rotation.y > 1.3)
	check("facing away from it", absf(angle_difference(ember.rotation.y, 0.0)) < 0.1)


# ---------------------------------------------------------------- reaching each post on foot

func _posts() -> void:
	await _enter("field")
	_quiet_foes()
	await _read()
	await _way([Vector2(2, 84), Vector2(-3, 60), Vector2(20, 50), Vector2(44, 48)])
	var left: float = await _toward(g.spots["board"][0], 500, 1.2)
	check("from the way in to the watch board", left < 1.3)
	var tam: Vector3 = g.spots["Tam"][0]
	var b := Basis(Vector3.UP, -2.42)
	await _way([L_v(L.BARRACKS) + b * Vector3(-1.5, 0, 7.5), L_v(L.BARRACKS) + b * Vector3(-1.5, 0, 1.5)], 400, 0.8)
	left = await _toward(tam, 200, 1.6)
	check("in at the barracks door to Tam", left < 1.7, "%.1f" % left)
	# the west wall: stair, walk, gap, tower
	await _put(g.ground(-46, 46) + Vector3(0, 0.3, 0))
	var st: PackedVector3Array = g.stairs[1]
	await _toward(st[0], 700, 0.6)
	await _way([st[8], st[16], st[24], st[30]], 200, 0.5)
	check("up the stable yard's stair to the walk", ember.global_position.y > 7.4, "y %.1f" % ember.global_position.y)
	for a: float in [5.05, 5.0, 4.95, 4.9, 4.85]:
		var off: float = await _toward(_wall(a), 300, 0.8)
		if off > 0.9:
			print("     %.1f short of the walk at %.2f: %s" % [off, a, ember.global_position])
	check("along the west walk", ember.global_position.y > 7.2 and _flat(_wall(4.85)) < 1.0, "%s" % ember.global_position)
	await _toward(_wall(4.822), 60, 0.4)
	await _glide(g.west + Vector3(0, 0, 3.0), 2)
	check("over the gap to the whistler's tower", ember.global_position.y > 6.9 and _flat(g.west) < 6.0, "%s" % ember.global_position)
	left = await _toward(g.spots["Perrin"][0], 200, 1.6)
	check("...to Perrin himself", left < 1.7)
	# and the gap on foot is a fall, not a road
	await _put(_wall(4.822))
	await _toward(g.west, 80)
	check("without the glide she only falls", ember.global_position.y < 6.0)
	await _frames(60)
	await _way([Vector2(-86, 4), Vector2(-73, 6), Vector2(-70.5, 11), Vector2(-72, 26)], 500, 1.4)
	check("...and can walk away from it", _flat(g.ground(-72, 26)) < 1.8)
	# the drop-gate
	await _put(g.ground(0, 14) + Vector3(0, 0.3, 0))
	await _toward(g.ground(0, -6), 200)
	check("the inner gate is shut", ember.global_position.z > 4.0, "z %.1f" % ember.global_position.z)
	var plate: Vector3 = g.wards.plate.global_position
	await _put(plate + Vector3(0, 0.3, 4))
	await _toward(plate, 200, 0.3)
	await _frames(90)
	check("standing on the plate lifts it", g.wards.gate_up and g.wards.inner_gate.position.y > 8.0)
	await _toward(g.ground(0, 14), 500)
	await _toward(g.ground(0, -6), 200)
	check("but it is down before she gets there", ember.global_position.z > 4.0, "z %.1f" % ember.global_position.z)
	await _put(plate + Vector3(0.9, 0.3, 1.2))
	await _toward(plate + Vector3(0.35, 0, 0.35), 60, 0.3)
	await _press("egg")
	await _frames(20)
	await _toward(plate + Vector3(6, 0, -2), 200)
	await _frames(70)
	check("the egg holds it up", g.wards.gate_up)
	await _way([Vector2(0, 16), Vector2(0, -4)], 500)
	check("and she is through", ember.global_position.z < 1.0)
	await _put(g.ground(-4.0, 1.5) + Vector3(0, 0.3, 0))
	check("the pawl", await _use("pawl"))
	await _read()
	await _press("egg", 45)
	await _frames(60)
	check("the egg is home and the gate stays up", PhoenixEgg.out(get_tree()) == null and g.wards.gate_up and GameState.flag("kg_inner"))
	# the oak
	var up: Array = [g.stairs[g.stairs.size() - 3], g.stairs[g.stairs.size() - 2], g.stairs[g.stairs.size() - 1]]
	await _put(g.ground(L.OAK.x + 6.0, L.OAK.y + 9.0) + Vector3(0, 0.3, 0))
	await _toward((up[0] as PackedVector3Array)[0], 300, 0.7)
	for fl in 3:
		var line: PackedVector3Array = up[fl]
		for k in range(0, line.size(), 3):
			await _toward(line[k], 120, 0.5)
		await _toward(line[line.size() - 1], 60, 0.35)
		if fl < 2:
			await _glide((up[fl + 1] as PackedVector3Array)[1], 2, 90)
			check("oak: over missing steps %d" % (fl + 1), ember.global_position.y > (up[fl + 1] as PackedVector3Array)[0].y - 0.5, "y %.1f wants %.1f" % [ember.global_position.y, (up[fl + 1] as PackedVector3Array)[0].y])
	await _toward(g.nest + Vector3(2.6, 0, 0), 60, 0.6)
	check("up the oak to the look-out", ember.global_position.y > 22.6, "y %.1f" % ember.global_position.y)
	await _put(g.nest + Vector3(-3.4, 0.2, -0.3))
	await _glide(Vector3(L.JACKDAW.x + 1.2, 15, L.JACKDAW.y))
	check("a glide to Jackdaw Tower", absf(ember.global_position.y - 15.0) < 0.6 and _flat(Vector3(L.JACKDAW.x, 0, L.JACKDAW.y)) < 4.6, "%s" % ember.global_position)
	left = await _toward(g.spots["Bess"][0], 100, 1.6)
	check("...to Bess", left < 1.7)
	# down, out by the gate, to Dunstan and then the great gate, all on foot
	await _toward(Vector3(L.JACKDAW.x + 9.0, 5, L.JACKDAW.y + 2.0), 300)
	await _frames(80)
	check("down off the tower", ember.global_position.y < 6.5, "%s" % ember.global_position)
	await _way([Vector2(-6, -14), Vector2(0, -2), Vector2(0, 14), Vector2(0, 32), Vector2(30, 24), Vector2(56, 0)], 900, 1.6)
	left = await _toward(g.spots["Dunstan"][0], 500, 1.8)
	check("round to Dunstan at the lychgate", left < 1.9)
	await _way([Vector2(70, 2), Vector2(90, 12)], 700, 1.6)
	left = await _toward(g.spots["Gate"][0], 500, 0.5)
	check("and to the prints by the great gate", left < 0.6, "%.2f" % left)
	await _put(g.ground(0, -30) + Vector3(0, 0.3, 0))
	left = await _toward(g.ground(0, -56), 400)
	check("and up to the great door", left < 0.8)


func L_v(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y)


# ---------------------------------------------------------------- walls and stairs

func _climb() -> void:
	await _enter()
	_quiet_foes()
	await _read()
	var names: Array[String] = ["the barracks stair", "the stable stair", "the gate stair", "the inner wall's stair"]
	for i in 4:
		var st: PackedVector3Array = g.stairs[i]
		await _put(st[0] + (st[0] - st[2]).normalized() * Vector3(1.2, 0, 1.2) + Vector3(0, 0.4, 0))
		for k in range(0, st.size(), 4):
			var off: float = await _toward(st[k], 120, 0.5)
			if off > 0.6 and OS.get_cmdline_user_args().has("why"):
				print("     tread %d %s, she is at %s" % [k, st[k], ember.global_position])
				for c in ember.get_slide_collision_count():
					var hit: KinematicCollision3D = ember.get_slide_collision(c)
					print("     touching ", hit.get_position(), hit.get_normal(), hit.get_collider(), (hit.get_collider() as Node3D).position)
		await _toward(st[st.size() - 1], 90, 0.4)
		check("up %s" % names[i], ember.global_position.y > st[st.size() - 1].y - 0.3, "y %.1f of %.1f" % [ember.global_position.y, st[st.size() - 1].y])
	# the inner walk, all the way round to the garden door
	var bad := ""
	for a: float in [0.9, 0.7, 0.5, 0.35, 0.22, 0.1, 0.0, -0.1, -0.22, -0.4, -0.6, -0.8, -1.0, -1.2]:
		var e: Array = g.wards._inner_at(fposmod(a, TAU))
		var p: Vector2 = L.on_inner(a, 0.5)
		var left: float = await _toward(Vector3(p.x, 12, p.y), 300, 1.0)
		if left > 1.1 or ember.global_position.y < 10.0:
			# a step up between tower and walk wants a hop
			await _press("jump", 10)
			left = await _toward(Vector3(p.x, 12, p.y), 120, 1.0)
		if (left > 1.1 or ember.global_position.y < 10.0) and bad == "":
			bad = "at bearing %.2f, %.1f short, %s" % [a, left, ember.global_position]
	check("round the inner walk, over the gate", bad == "", bad)
	# over the great gate from the south-east walk to the east one
	await _put(_wall(1.3))
	bad = ""
	for a2: float in [1.36, 1.40, 1.44, 1.48, 1.52, 1.56, 1.62]:
		var left2: float = await _toward(_wall(a2), 160, 0.9)
		if left2 > 1.0:
			await _press("jump", 10)
			left2 = await _toward(_wall(a2), 120, 0.9)
		if (left2 > 1.0 or ember.global_position.y < 7.0) and bad == "":
			bad = "at bearing %.2f, %.1f short, %s" % [a2, left2, ember.global_position]
	check("over the great gate along the walk", bad == "", bad)
	await _put(_wall(1.2))
	for a3: float in [1.1, 0.9, 0.6, 0.3, 0.1, 0.0, -0.1, -0.3, -0.7, -1.0]:
		var left3: float = await _toward(_wall(fposmod(a3, TAU)), 900, 0.9)
		if left3 > 1.0:
			await _press("jump", 10)
			left3 = await _toward(_wall(fposmod(a3, TAU)), 300, 0.9)
		if (left3 > 1.0 or ember.global_position.y < 4.5) and bad == "":
			bad = "at bearing %.2f, %.1f short, %s" % [a3, left3, ember.global_position]
	check("round the south walk, over the way in", bad == "", bad)
	# off a wall, a glide inward
	await _put(_wall(1.75))
	await _glide(g.ground(70, 0), 5)
	check("a glide down off the east walk", ember.is_on_floor() and ember.global_position.y < 4.0 and L.outside(ember.global_position.x, ember.global_position.z) < -4.0)


# ---------------------------------------------------------------- what is hidden

func _secrets() -> void:
	await _enter()
	_quiet_foes()
	await _read()
	# the caged bird on the balcony: a glide from the look-out, and no other way
	await _put(g.nest + Vector3(0.6, 0.2, -3.6))
	await _glide(KeepWards.BALCONY + Vector3(1.2, 0, 0.5))
	check("from the look-out to the balcony", absf(ember.global_position.y - 11.0) < 0.6, "%s" % ember.global_position)
	await _toward(KeepWards.BALCONY + Vector3(0.0, 0, 0.6), 60, 0.5)
	var was: int = GameState.shards
	check("the cage", await CageBlows.smash(ember))
	await _read()
	check("...holds a shard", GameState.shards == was + 1)
	# the washhouse: the drain's trick again
	var d: KeepDrain = g.yards.wash
	await _put(d.to_global(Vector3(1.65, 0.3, 3.0)), d.rotation.y + PI)
	await _toward(d.to_global(Vector3(1.65, 0, -3)), 90)
	check("the washhouse is barred", d.to_local(ember.global_position).z > -0.3)
	await _put(d.to_global(Vector3(-0.75, 0.3, 3.2)), d.rotation.y - PI * 0.5)
	await _press("egg")
	await _frames(560)
	await _press("egg")
	await _frames(60)
	check("in with the washing", d.to_local(ember.global_position).z < -2.5, str(d.to_local(ember.global_position)))
	Input.action_press("jump")
	await _toward(d.to_global(Vector3(-0.6, 0, -3.0)), 90)
	Input.action_release("jump")
	await _toward(d.to_global(Vector3(2.2, 0, -2.7)), 150, 0.4)
	was = GameState.shards
	check("a cache", await _use("cache"))
	await _read()
	check("...with a shard in it", GameState.shards == was + 1)
	await _toward(d.to_global(Vector3(1.6, 0, -2.2)), 150, 0.4)
	check("the washhouse bar", await _use("bar"))
	await _read()
	await _frames(130)
	await _toward(d.to_global(Vector3(1.65, 0, 4.0)), 240)
	check("and out by the door", d.to_local(ember.global_position).z > 2.5)
	# the crypt: bars and ash
	await _put(g.spots["crypt"][0] + Vector3(0, 0.2, 0), float(g.spots["crypt"][1]))
	var inside: Vector3 = g.spots["crypt_in"][0]
	await _toward(inside, 100, 0.5)
	check("the crypt's bars stop her", _flat(inside) > 1.2, "%.1f" % _flat(inside))
	Input.action_press("move_forward")
	await _press("ash")
	await _toward(inside, 90, 0.4)
	await _frames(100)
	var stones: int = GameState.sunstones
	check("the burial money", await _use("cache"))
	await _read()
	check("...50 of it", GameState.sunstones == stones + 50)
	await _put(g.spots["Gate"][0])
	# the coat over the garden door
	var pa: float = TAU + KeepWards.POSTERN_A
	var q: Vector2 = L.on_inner(pa + 0.055, 0.2)
	await _put(Vector3(q.x, 12.8, q.y))
	stones = GameState.sunstones
	check("the coat on the wall-walk", await _use("cache"))
	await _read()
	check("...40 in the hem", GameState.sunstones == stones + 40)
	# the game of hide and seek
	await _put(_near("Lottie"))
	await _use("Listen")
	check("Lottie counts", (await _read()).contains("HUNDRED"))
	await _put(_near("Jem"))
	await _use("Listen")
	check("Jem hides", (await _read()).contains("Shh"))
	stones = GameState.sunstones
	await _put(_near("Lottie"))
	await _use("Listen")
	check("found him", (await _read()).contains("FOUND") and GameState.sunstones == stones + 20)
	# the garden door from inside
	var door: Vector2 = L.on_inner(pa, 2.6)
	await _put(g.ground(door.x, door.y) + Vector3(0, 0.3, 0))
	check("the garden door's bolts", await _use("bolts"))
	await _read()
	await _frames(80)
	var left: float = await _way([L.on_inner(pa, 0.0), L.on_inner(pa, -5.0)], 300, 0.8)
	check("down into the garden", left < 1.0, "%s" % ember.global_position)
	left = await _way([L.on_inner(pa, 0.0), L.on_inner(pa, 6.0)], 300, 0.8)
	check("and up again", left < 1.0, "%s" % ember.global_position)
	# Agnes
	var a: Array = g.spots["agnes"]
	await _put((a[0] as Vector3) + Vector3(sin(a[1]), 0.2, cos(a[1])) * 1.5)
	check("Agnes talks", await _use("Talk"))
	check("...about the graves", (await _read()).contains("look after the graves"))
	await _frames(20)
	await _use("Talk")
	check("...and then about the watch", (await _read()).contains("other boot"))
	for v: Node in [g.yards.agnes]:
		check("she stands on the ground", absf((v as Node3D).global_position.y - g.height_at((v as Node3D).global_position.x, (v as Node3D).global_position.z)) < 0.05)
	for who: String in g.watch.folk:
		var p: Vector3 = (g.watch.folk[who] as Node3D).global_position
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 0.6, 0), 1)
		var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(ray)
		check("%s stands on something" % who, not hit.is_empty() and absf((hit["position"] as Vector3).y - p.y) < 0.14, "%.2f" % ((hit["position"] as Vector3).y - p.y) if not hit.is_empty() else "nothing")
	# trouble keeps its distance from what has to be read
	await _enter()
	var close := ""
	for e in get_tree().get_nodes_in_group("enemy"):
		for s: String in ["Tam", "board", "Perrin", "Bess", "Dunstan", "Gate", "agnes", "plate", "kennel", "Lottie", "Cook", "Odo"]:
			var off: float = Vector2((e as Node3D).global_position.x - (g.spots[s][0] as Vector3).x, (e as Node3D).global_position.z - (g.spots[s][0] as Vector3).z).length()
			if off < 14.0:
				close += "%s %.0f m from %s; " % [e.get_class() if e.get_script() == null else (e.get_script() as Script).get_global_name(), off, s]
	check("no foe stands within 14 m of a place to be read", close == "", close)


# ---------------------------------------------------------------- what rekindle opens

func _broken() -> void:
	await _enter()
	_quiet_foes()
	await _read()
	await _put(_wall(2.07))
	await _toward(_wall(2.0845), 40, 0.4)
	await _glide(_wall(2.24), 2)
	check("the break in the east walk cannot be glided", ember.global_position.y < 7.0, "%s" % ember.global_position)
	await _put(g.yards.board.global_position + g.yards.board.global_basis.z * 1.6 + Vector3(0, 0.3, 0))
	await _use("stone")
	check("the plan is in pieces", (await _read()).contains("YOU ARE"))
	GameState.items["rekindle"] = true
	await _frames(5)
	await _mend(g.yards.board, g.yards.board.global_position + g.yards.board.global_basis.z * 2.2)
	check("the plan is whole", g.yards.board.on)
	await _use("stone")
	check("...and points at the rose", (await _read()).contains("rose"))
	# the span to the bell tower
	var span: Broken = g.wards.span
	await _mend(span, _wall(2.07))
	check("the span is whole, and the plan is not", span.on and not g.yards.board.on)
	for a: float in [2.1, 2.14, 2.18, 2.22, 2.27, 2.32, 2.35, 2.38]:
		await _toward(_wall(a) + Vector3(0, 0, 0), 240, 0.9)
	var c: Vector3 = g.bell
	await _toward(c + Vector3(-1.0, 0, 1.2), 200, 0.8)
	if OS.get_cmdline_user_args().has("why"):
		for i in ember.get_slide_collision_count():
			print("     touching ", ember.get_slide_collision(i).get_position(), ember.get_slide_collision(i).get_normal(), " bell ", c, " said ", GameState.message_text, " v ", ember.velocity)
	check("over it to the bell tower", ember.global_position.y > 8.8 and _flat(c) < 4.2, "%s" % ember.global_position)
	for n in g.get_children():
		if n is WorldCache and (n as WorldCache).id == "kg_bell":
			await _put((n as Node3D).to_global(Vector3(0, 0.3, 1.3)))
	var was: int = GameState.shards
	check("the ringer's cache", await _use("cache"))
	await _read()
	check("...a shard", GameState.shards == was + 1)
	# the rose window
	var w: Broken = g.yards.window
	await _mend(w, g.spots["altar"][0] + Vector3(0, 0.1, 0), 0.15)
	await _read()
	check("the rose is whole and its light lies on the floor", w.on and g.yards.glow.visible and not span.on)
	var stones: int = GameState.sunstones
	await _put(g.spots["slab"][0] + Vector3(0, 0.2, 0))
	check("the slab it lies on", await _use("slab"))
	await _read()
	check("...the roof fund", GameState.sunstones == stones + 80)
	# Agnes's stone
	var a2: Array = g.spots["agnes"]
	var talk: Vector3 = (a2[0] as Vector3) + Vector3(sin(a2[1]), 0.2, cos(a2[1])) * 1.5
	await _put(talk)
	await _use("Talk")
	await _read()
	await _frames(20)
	await _use("Talk")
	check("Agnes asks about the stone", (await _read()).contains("STONE"))
	var st: Broken = g.yards.stone
	await _mend(st, st.global_position + st.global_basis.z * 2.4)
	await _read()
	check("the stone is whole, and keeps", st.on and w.on and GameState.flag("kg_stone"))
	was = GameState.shards
	await _put(talk)
	await _use("Talk")
	await _read()
	check("Agnes pays with a shard", GameState.shards == was + 1)
	# the great gate
	var p: Broken = g.wards.portcullis
	await _mend(p, p.global_position + p.global_basis.z * 4.5)
	await _read()
	await _frames(220)
	check("the portcullis is un-burnt and up", GameState.flag("kg_gate") and p.whole.position.y > 5.0)
	went.clear()
	await _toward(p.global_position - p.global_basis.z * 1.0, 300, 0.4)
	check("and the great gate is a way out", went.has("field"), "%s" % ember.global_position)
	while main._busy:
		await get_tree().process_frame
	KeepDrain.by_gate = true
	await _enter("field")
	check("coming in by it she stands inside it", _flat(g.ground(96, 11.4)) < 1.0 and ember.is_on_floor())
	check("kept: the gate, the stone", g.wards.portcullis.on and g.wards.portcullis.whole.position.y > 5.0 and g.yards.stone.on)
	check("not kept: the span, the rose (she holds only one, while she is there)", not g.wards.span.on and not g.yards.window.on)


func _mend(b: Broken, from: Vector3, pitch: float = -0.1) -> void:
	await _put(from + Vector3(0, 0.2, 0))
	var to: Vector3 = b.to_global(b.centre) - ember.global_position
	rig.yaw = atan2(-to.x, -to.z)
	rig.pitch = pitch
	await _frames(25)
	await _press("rekindle")
	await _frames(75)


# ---------------------------------------------------------------- the edge

func _edge() -> void:
	await _enter()
	_quiet_foes()
	await _read()
	# straight at the edge from the tops of things, gliding, all the way round
	var out_n := 0
	var stuck := 0
	for k in 24:
		var a: float = TAU * k / 24.0
		if absf(angle_difference(a, 0.0)) < 0.05:
			continue
		await _put(Vector3(sin(a), 0, cos(a)) * (L.curtain_r(a) - 9.0) + Vector3(0, 20, 0))
		Input.action_press("jump")
		await _toward(Vector3(sin(a), 0, cos(a)) * 140.0, 260)
		Input.action_release("jump")
		await _frames(110)
		if L.outside(ember.global_position.x, ember.global_position.z) > 6.0:
			out_n += 1
			print("     out at bearing %.2f: %s" % [a, ember.global_position])
		# then home on her own feet
		var before: Vector3 = ember.global_position
		await _toward(Vector3.ZERO, 200)
		if ember.global_position.distance_to(before) < 2.5:
			await _press("jump", 12)
			await _toward(Vector3.ZERO, 120)
			if ember.global_position.distance_to(before) < 2.5:
				stuck += 1
				print("     stuck at bearing %.2f: %s" % [a, ember.global_position])
	check("no glide leaves the keep", out_n == 0, "%d of 23" % out_n)
	check("and wherever she comes down she can walk off", stuck == 0, "%d of 23" % stuck)
	# as ash over the parapet: she is brought back
	await _put(_wall(0.9))
	await _toward(_wall(0.9), 5)
	ember.global_position += Vector3(sin(0.9), 0.4, cos(0.9)) * 1.0 + Vector3(0, 1.4, 0)
	var way: Vector3 = Vector3(sin(0.9), 0, cos(0.9)) * 130.0
	Input.action_press("move_forward")
	await _press("ash")
	for i in 100:
		rig.yaw = atan2(-(way.x - ember.global_position.x), -(way.z - ember.global_position.z))
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _frames(120)
	var said: String = await _read()
	check("ash blown over the wall is brought back in", L.outside(ember.global_position.x, ember.global_position.z) < 2.0 and said.contains("over the wall"), "%s" % ember.global_position)
	# dropped all over the place: nothing swallows her
	var lost := 0
	var caught := 0
	for k2 in 110:
		var a2: float = k2 * 2.399
		var r: float = sqrt((k2 + 0.5) / 110.0) * 99.0
		await _put_quick(Vector3(sin(a2) * r, 34, cos(a2) * r))
		var p: Vector3 = ember.global_position
		if p.y < g.height_at(p.x, p.z) - 0.6:
			lost += 1
			print("     under the ground at %s" % p)
			continue
		var free_ := false
		for turn in 4:
			Input.action_press("move_forward")
			rig.yaw = turn * PI * 0.5 + a2
			await _frames(3)
			Input.action_press("jump")
			await _frames(40)
			Input.action_release("jump")
			Input.action_release("move_forward")
			if ember.global_position.distance_to(p) > 1.6:
				free_ = true
				break
		if not free_:
			caught += 1
			print("     caught at %s" % p)
	check("dropped in 110 places, she is never under the ground", lost == 0, "%d" % lost)
	check("...nor caught between things", caught == 0, "%d" % caught)


func _put_quick(p: Vector3) -> void:
	GameState.clear_all_messages()
	ember.global_position = p
	ember.velocity = Vector3(0, -12, 0)
	for i in 160:
		await get_tree().physics_frame
		if ember.is_on_floor():
			break
	await _frames(10)


# ---------------------------------------------------------------- afterwards

func _peace() -> void:
	GameState.flags["kg_watch"] = 4
	GameState.flags["kg_door"] = true
	GameState.flags["keep_done"] = true
	await _enter("keep")
	check("somebody says so", (await _read()).contains("next DAY"))
	check("nobody of ash is left standing", get_tree().get_nodes_in_group("keep_echo").is_empty())
	await _frames(30)
	check("no ash falls", not g.life._ash.emitting)
	check("no foes", get_tree().get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return g.is_ancestor_of(e)).is_empty())
	var a: Array = g.spots["agnes"]
	GameState.flags["kg_met"] = true
	await _put((a[0] as Vector3) + Vector3(sin(a[1]), 0.2, cos(a[1])) * 1.5)
	await _use("Talk")
	check("Agnes has noticed", (await _read()).contains("It stopped"))
	GameState.flags["earwig"] = true
	await _enter("field")
	await _read()
	var pinch: Earwig = null
	for e in get_tree().get_nodes_in_group("earwig"):
		if g.is_ancestor_of(e):
			pinch = e as Earwig
	check("Pinch comes in too", pinch != null)
	if pinch != null:
		pinch.global_position = g.ground(0, 90) + Vector3(0, 0.3, 0)
		pinch.seat_now(ember)
		await _frames(20)
		await _way([Vector2(0, 60), Vector2(0, 34), Vector2(0, 16)], 500, 2.0)
		check("and can be ridden up the ramp", ember.is_mounted() and ember.global_position.y > 2.5, "%s" % ember.global_position)
		went.clear()
		pinch.global_position = g.ground(0, 92) + Vector3(0, 0.3, 0)
		await _toward(Vector3(0, 0, 107.4), 400, 0.5)
		check("...and out by the little door", went.has("field"), "%s" % ember.global_position)
		GameState.flags.erase("earwig")


# ---------------------------------------------------------------- pictures

func _snap(name_: String) -> void:
	for i in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/keep_grounds_%s.png" % name_)
	print("saved ", name_)


## From where she stands, looking toward `to`.
func _look(name_: String, at: Vector3, to: Vector3, pitch: float = -0.05, dist: float = 5.0) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var some := false
	var wanted := false
	for a in args:
		if a.is_valid_int():
			some = true
			wanted = wanted or name_.begins_with(a)
	if some and not wanted:
		return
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


func _shots() -> void:
	await _enter()
	_quiet_foes()
	var v := func(x: float, z: float) -> Vector3: return g.ground(x, z)
	if OS.get_cmdline_user_args().has("over"):
		var cam := Camera3D.new()
		cam.far = 900.0
		cam.fov = 60.0
		add_child(cam)
		main.hud.visible = false
		for e: Array in [["over_s", Vector3(0, 95, 170), Vector3(0, 0, 10)], ["over_top", Vector3(0, 235, 1), Vector3(0, 0, 0)], ["over_ne", Vector3(120, 60, -130), Vector3(40, 0, -30)], ["over_nw", Vector3(-130, 60, -110), Vector3(-40, 0, -30)], ["over_in", Vector3(20, 40, 25), Vector3(0, 8, -40)]]:
			cam.look_at_from_position(e[1], e[2])
			cam.make_current()
			await _frames(10)
			await _snap(e[0])
		return
	if OS.get_cmdline_user_args().has("drain"):
		await _drain_shots("")
		return
	if OS.get_cmdline_user_args().has("night"):
		GameState.set_time(22.5)
		await _frames(30)
		await _views("_night")
		return
	if OS.get_cmdline_user_args().has("after"):
		GameState.items["rekindle"] = true
		await _mend(g.yards.window, g.spots["altar"][0])
		await _frames(30)
		await _still("60_rose_mended", (g.spots["altar"][0] as Vector3) + Vector3(0.8, 2.6, 5.2), (g.spots["altar"][0] as Vector3) + Vector3(-0.6, 1.6, -4), 62.0)
		await _mend(g.wards.span, _wall(2.07))
		await _still("61_span_mended", _wall(2.02) + Vector3(-7, 3.5, 0), _wall(2.24))
		var p: Broken = g.wards.portcullis
		p.set_whole(true)
		await _frames(20)
		await _still("62_portcullis", p.global_position + p.global_basis.z * 9.0 + Vector3(0, 2.4, 0), p.global_position + Vector3(0, 3.0, 0))
		GameState.flags["kg_watch"] = 4
		GameState.flags["kg_door"] = true
		await _enter()
		await _still("63_door_open", g.ground(3, -48) + Vector3(0, 2.4, 0), Vector3(0, 8.4, -62))
		GameState.flags["keep_done"] = true
		await _enter()
		main.weather_dim = 0.0
		await _frames(120)
		await _still("64_peace_garden", Vector3(-54, g.height_at(-54, 2) + 7.0, 2), Vector3(-70, 2.0, -16))
		await _still("65_peace_ward", g.ground(-6, 48) + Vector3(0, 3, 0), Vector3(0, 9, 0))
		await _still("66_peace_graves", g.ground(84, -22) + Vector3(0, 7.5, 0), g.ground(62, -58))
		return
	if OS.get_cmdline_user_args().has("stills"):
		await _stills("")
		GameState.set_time(22.5)
		await _frames(30)
		await _stills("_night")
		return
	await _views("")


## From a camera of its own, nobody and nothing in front of it.
func _still(name_: String, from: Vector3, to: Vector3, fov: float = 55.0) -> void:
	await _put(from - Vector3(0, 1.0, 0) + (from - to).normalized() * 6.0)
	var cam := Camera3D.new()
	cam.fov = fov
	cam.far = 900.0
	add_child(cam)
	cam.look_at_from_position(from, to)
	cam.make_current()
	main.hud.visible = false
	ember.visible = false
	await _frames(40)
	await _snap(name_)
	main.hud.visible = true
	ember.visible = true
	rig.camera.make_current()
	cam.queue_free()


func _stills(tail: String) -> void:
	var v := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, g.height_at(x, z) + y, z)
	var gate: Vector3 = g.spots["Gate"][0]
	await _still("40_shape" + tail, gate + Vector3(-4.6, 1.7, -0.8), gate + Vector3(1.5, 1.2, 0))
	await _still("41_kitchen" + tail, v.call(-50, 3.0, -62), v.call(-62, 2.4, -76))
	await _still("42_cook" + tail, (g.spots["Cook"][0] as Vector3) + Vector3(3.4, 1.9, 2.6), (g.spots["Cook"][0] as Vector3) + Vector3(-0.4, 1.0, -0.4), 45.0)
	await _still("43_tam" + tail, (g.spots["Tam"][0] as Vector3) + Vector3(-2.8, 1.5, -2.2), (g.spots["Tam"][0] as Vector3) + Vector3(0, 0.7, 0), 45.0)
	await _still("44_wat" + tail, (g.spots["Wat"][0] as Vector3) + Vector3(2.4, 1.8, -3.6), (g.spots["Wat"][0] as Vector3) + Vector3(-0.8, 1.0, 1.2), 50.0)
	await _still("45_bess" + tail, (g.spots["Bess"][0] as Vector3) + Vector3(5.6, 2.0, 2.0), (g.spots["Bess"][0] as Vector3) + Vector3(0, 1.2, 0), 50.0)
	await _still("46_agnes" + tail, (g.spots["agnes"][0] as Vector3) + Vector3(5.6, 2.3, 4.4), (g.spots["agnes"][0] as Vector3) + Vector3(-1.2, 1.3, -0.6))
	await _still("47_graveyard" + tail, v.call(84, 7.5, -22), v.call(62, 1.5, -58))
	await _still("48_garden" + tail, v.call(-54, 9.0, 2), v.call(-70, 0.5, -16))
	await _still("49_stable" + tail, v.call(-48, 3.0, 50), v.call(-60, 1.5, 64))
	await _still("50_nave" + tail, (g.spots["altar"][0] as Vector3) + Vector3(0.8, 2.6, 5.2), (g.spots["altar"][0] as Vector3) + Vector3(-1.0, 2.6, -6))
	await _still("51_apple" + tail, v.call(-67.6, 4.0, -12.4), v.call(-70, 3.4, -16), 40.0)
	await _still("52_lottie" + tail, (g.spots["Lottie"][0] as Vector3) + Vector3(-2.6, 1.4, 2.6), (g.spots["Lottie"][0] as Vector3) + Vector3(0.6, 0.8, 0), 45.0)
	await _still("53_hall" + tail, v.call(-14, 5.0, -26), v.call(2, 6.0, -62), 62.0)
	await _still("54_drop_gate" + tail, v.call(-20, 4.0, 30), v.call(-2, 4.0, 5))


func _drain_shots(tail: String) -> void:
	await main.goto("field", true)
	var d: KeepDrain = main.area.get_node_or_null("KeepDrain")
	if d == null:
		d = KeepDrain.at_keep(main.area)
		main.area.add_child(d)
	var at := func(x: float, y: float, z: float) -> Vector3: return d.to_global(Vector3(x, y, z))
	await _look("30_drain" + tail, at.call(13.0, -3.0, 9.0), at.call(0, 0, 0), 0.10)
	await _still("33_drain_far" + tail, at.call(12.0, 4.0, 17.0), at.call(0, 0.5, -3))
	await _still("34_drain_near" + tail, at.call(1.8, 2.6, 7.4), at.call(-1.0, 0.8, 0))
	await _look("31_gutter" + tail, at.call(-0.2, 0.1, 4.4), at.call(-1.2, 0, 0), -0.10, 4.0)
	await _look("32_drain_inside" + tail, at.call(1.6, 0.1, -1.0), at.call(0.2, 0, -5), -0.05, 3.0)


func _views(tail: String) -> void:
	var v := func(x: float, z: float) -> Vector3: return g.ground(x, z)
	var L_ := func(who: String) -> Vector3: return g.spots[who][0]
	await _look("01_arrival" + tail, v.call(0, 96), v.call(0, 0), 0.10)
	await _look("02_ward" + tail, v.call(-6, 48), v.call(0, 4), 0.10)
	await _look("03_barracks" + tail, v.call(44, 47), v.call(56, 62), 0.02)
	await _look("04_board" + tail, L_.call("board"), v.call(56, 62), -0.02, 4.0)
	await _look("05_stables" + tail, v.call(-52, 42), v.call(-60, 62), 0.0)
	await _look("06_kennel" + tail, L_.call("kennel"), v.call(-82, 33), -0.05, 4.0)
	await _look("07_garden" + tail, v.call(-70, 6), v.call(-70, -16), 0.02)
	await _look("08_fountain" + tail, v.call(-70, -8.6), v.call(-70, -16), 0.05, 4.0)
	await _look("09_kitchen" + tail, v.call(-48, -58), v.call(-62, -74), 0.05)
	await _look("10_washhouse" + tail, v.call(-46, -74), v.call(-39, -86), -0.05)
	await _look("11_cold" + tail, v.call(-4, -95), v.call(8, -96), -0.15)
	await _look("12_graves" + tail, v.call(63, -24), v.call(68, -52), 0.02)
	await _look("13_chapel" + tail, v.call(56, -48), v.call(63, -62), 0.10)
	await _look("14_nave" + tail, L_.call("altar") + Vector3(0, 0, 4.0), v.call(62, -72), 0.10, 4.5)
	await _look("15_agnes" + tail, v.call(63, -21), v.call(53, -27), 0.0)
	await _look("16_lychgate" + tail, v.call(66, -2), v.call(63, -16), 0.02)
	await _look("17_gate" + tail, v.call(86, 13), v.call(104, 12), 0.08)
	await _look("18_shape" + tail, L_.call("Gate") + Vector3(-2.2, 0, 2.6), L_.call("Gate") + Vector3(3, 0, -0.6), 0.0, 4.5)
	await _look("19_drop_gate" + tail, v.call(-6, 26), v.call(0, 4), 0.08)
	await _look("20_inner" + tail, v.call(1, -6), v.call(2, -50), 0.14)
	await _look("21_door" + tail, v.call(0, -45), v.call(0, -62), 0.16)
	await _look("22_jackdaw" + tail, v.call(-10, -26), v.call(-23, -33), 0.25)
	await _look("23_nest" + tail, g.nest + Vector3(2.4, 0, 1.0), g.nest + Vector3(-22, 0, -4), -0.22)
	await _look("24_whistler" + tail, g.west + Vector3(0.5, 0, 7.5), g.west, -0.05)
	await _look("25_wall_walk" + tail, _wall(5.0), _wall(4.9), -0.05)
	await _look("26_span" + tail, _wall(2.03), _wall(2.2), -0.08)
	await _look("27_from_gatehouse" + tail, _wall(1.60), v.call(20, -30), -0.05)


func _wall(a: float) -> Vector3:
	var p: Vector2 = L.on_curtain(a, 0.4)
	var e: Array = (g.wards._curtain_at(KeepWards.WALK) as Callable).call(a)
	return Vector3(p.x, (e[0] as Vector3).y + float(e[2]) + 0.1, p.y)


func _arrive(name_: String) -> bool:
	for i in 500:
		await get_tree().physics_frame
		if main.area_name == name_ and not main._busy:
			await _frames(20)
			GameState.clear_all_messages()
			return true
	return false


func _march(yaw: float, name_: String, k: int = 500) -> bool:
	main.rig.yaw = yaw + PI
	Input.action_press("move_forward")
	for i in k:
		main.rig.yaw = yaw + PI
		if GameState.message_text != "":
			GameState.clear_all_messages()
		await get_tree().physics_frame
		if main.area_name == name_:
			break
	Input.action_release("move_forward")
	return await _arrive(name_)


## The real crossings: field to grounds and back, by the drain's door and by the great gate.
func _link() -> void:
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true}
	GameState.flags[KeepDrain.FLAG] = true
	GameState.flags["kg_arrived"] = true
	await main.goto("field", true)
	await _frames(20)
	GameState.clear_all_messages()
	var out: Array = KeepDrain.way_out(main.area)
	ember.global_position = out[0]
	await _frames(20)
	check("link: she stands outside the little door", ember.is_on_floor())
	check("link: through it, into the grounds", await _march(float(out[1]) + PI, "grounds"))
	check("link: on her feet inside", ember.is_on_floor() and main.area is KeepGrounds, "%s" % ember.global_position)
	var spawn: Array = main.area.spawn_for("field")
	check("link: and back out by the drain", await _march(float(spawn[1]) + PI, "field"))
	check("link: by the drain, not in the wall", ember.is_on_floor() and Vector2(ember.global_position.x - FieldLand.KEEP.x, ember.global_position.z - FieldLand.KEEP.y).length() > 18.0, "%s" % ember.global_position)
	GameState.flags["kg_gate"] = true
	await main.goto("village", true)
	await _frames(5)
	await main.goto("field", true)
	await _frames(20)
	GameState.clear_all_messages()
	KeepDrain.by_gate = true
	out = KeepDrain.way_out(main.area)
	ember.global_position = out[0]
	await _frames(20)
	check("link: the great gate stands open from the field", await _march(float(out[1]) + PI, "grounds"))
	check("link: and she comes in by it", ember.is_on_floor() and ember.global_position.x > 80.0, "%s" % ember.global_position)
	# on through the great door, and home again when the dungeon is done
	for i in 5:
		GameState.flags["kg_watch"] = i + 1
	await main.goto("keep")
	await _frames(20)
	GameState.clear_all_messages()
	check("link: beyond the great door, dungeon five", main.area is BurntKeep and ember.is_on_floor(), "%s" % ember.global_position)
	check("link: Flick speaks of the dungeon", (GameState.hint().contains("guardroom") or GameState.hint().contains("LABELLED")), GameState.hint())
	main.area.debug_complete()
	await main.goto("grounds")
	await _frames(20)
	GameState.clear_all_messages()
	check("link: out again by the great door, and the place at peace", main.area is KeepGrounds and ember.is_on_floor() and absf(ember.global_position.x) < 4.0 and main.area.peace, "%s" % ember.global_position)
	check("link: she has rekindle", GameState.has_item("rekindle"))
