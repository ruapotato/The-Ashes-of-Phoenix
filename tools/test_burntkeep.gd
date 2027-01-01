extends Node
## The Burnt Keep, room by room: the critical path, every riddle right and wrong, every broken thing mended and let
## go at the worst moment, what is kept, keys against locks, defeats in sealed fights. Prints PASS / FAIL.
##
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_burntkeep.tscn -- play <part> [<part>...]
##   parts: ground  cellars  upper  roofs  boss  broken  keep      (none named: all of them, one after another;
##   they can also be run side by side)
##   ./godot --disable-vsync --path . res://tools/test_burntkeep.tscn -- play shots [only=<name>]
##   renders screens/burntkeep_NN_name.png (needs a window); "action" renders the fights and the things that move

const N := 0.0             # rig yaw that makes "forward" north / west / south / east
const W := PI / 2.0
const S := PI
const E := -PI / 2.0
const LOW := -11.0
const UP := 9.0
const TOP := 18.0

const BEFORE: Array = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg"]
const ALL: Array = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle"]
## What is done by the time she climbs out of the strongroom.
const TO_WARD: Array = ["wicket", "shadows", "k1", "l_kitchen", "under", "trap", "gaol", "k2", "l_drill", "quarter", "vault"]
const TO_DOOR: Array = ["wicket", "shadows", "k1", "l_kitchen", "under", "trap", "gaol", "k2", "l_drill", "quarter", "vault", "k3", "deep", "l_gallery", "solar", "damper", "hearth", "beacon", "k4", "l_bell", "draw", "round", "k5", "l_clock", "arms", "hour", "word"]

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: BurntKeep
var fails := 0
var passes := 0


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	await _boot()
	if args.has("shots"):
		await _shots(args)
	elif args.has("action"):
		await _action_shots(args)
	else:
		var parts: Dictionary = {"ground": _ground, "cellars": _cellars, "upper": _upper, "roofs": _roofs, "boss": _boss, "broken": _broken, "keep": _keep}
		var named := false
		for k: String in parts:
			named = named or args.has(k)
		for k: String in parts:
			if args.has(k) or not named:
				print("\n---- part: ", k)
				await (parts[k] as Callable).call()
	print("RESULT: %d passed, %d failed" % [passes, fails])
	get_tree().quit(mini(fails, 1))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
	# something a riddle opened is being shown (Reveal): it is read, then watched to the end, as a player would
	var w := 0
	while Reveal.busy > 0 and w < 900:
		if GameState.message_text != "":
			GameState.clear_all_messages()
		await get_tree().physics_frame
		w += 1


func ok(label: String, cond: bool, note: String = "") -> void:
	if cond:
		passes += 1
	else:
		fails += 1
	print("%s  %s%s" % ["PASS" if cond else "FAIL", label, ("   [" + note + "]") if note != "" else ""])


func _boot() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(40)
	ember = main.player
	rig = main.rig
	GameState.time_scale = 0.0


func arrive(items: Array = BEFORE, marks: Array = []) -> void:
	GameState.new_game()
	for id: String in items:
		GameState.items[id] = true
	var rec: Dictionary = {}
	for m: String in marks:
		rec[m] = true
	GameState.flags["dng_keep"] = rec
	GameState.max_hearts = 7
	GameState.heal_full()
	await enter_again()


func enter_again() -> void:
	GameState.clear_all_messages()
	if main.area != null:
		main.area.queue_free()
		main.area = null
		await get_tree().process_frame
		await get_tree().process_frame
	var t0: int = Time.get_ticks_msec()
	f = BurntKeep.new()
	f.name = "Area"
	if passes + fails == 0:
		print("built in %d ms" % (Time.get_ticks_msec() - t0))
	main.area = f
	main.area_name = "keep"
	main.add_child(f)
	main._apply_mood("dungeon")
	var sp: Array = f.spawn_for("")
	ember.global_position = sp[0]
	ember.rotation.y = sp[1]
	ember.velocity = Vector3.ZERO
	ember.frozen = false
	rig.global_position = ember.global_position + Vector3(0, 1.35, 0)
	rig.yaw = float(sp[1]) + PI
	await _frames(20)


func tp(pos: Vector3, yaw: float, settle: int = 20) -> void:
	ember.global_position = pos
	ember.velocity = Vector3.ZERO
	rig.yaw = yaw
	rig.global_position = pos + Vector3(0, 1.35, 0)
	ember.rotation.y = yaw + PI
	await _frames(settle)
	GameState.clear_all_messages()


func quiet() -> void:
	for pk: Dictionary in f._packs:
		pk["done"] = true
	for s: Dictionary in f._says:
		s["done"] = true


# ---------------------------------------------------------------- pictures

func _shots(args: PackedStringArray) -> void:
	var only := ""
	for a in args:
		if a.begins_with("only="):
			only = a.substr(5)
	# name, where she stands, which way the camera looks, pitch, what is held whole
	var list: Array = [
		["01_gatehouse", Vector3(0, 0.1, -3.6), N, -0.15, null], ["02_ward", Vector3(0, 0.1, -19.6), N, -0.02, null], ["03_ward_up", Vector3(3.4, 0.1, -21.0), N + 0.35, 0.38, "b_bridge"],
		["03b_corbels", Vector3(8.5, 0.1, -22.4), E + 0.5, 0.42, null], ["03c_corbels", Vector3(-9.0, 0.1, -26.5), S - 0.2, 0.35, null], ["04_ward_stair", Vector3(1.0, 0.1, -22.6), E + 0.35, 0.1, "b_stair1"], ["05_guard", Vector3(-20.6, 0.1, -30.0), W, -0.15, null], ["06_guard_shadows", Vector3(-30.5, 0.1, -27.6), S, -0.05, null],
		["07_kitchen", Vector3(20.2, 0.1, -30.0), E, -0.15, null], ["08_kitchen_west", Vector3(36.0, 0.1, -31.0), W - 0.3, -0.15, null], ["09_bake", Vector3(31, 0.1, -48.1), N, -0.12, null],
		["10_hall", Vector3(-32.0, 0.1, -47.1), N + 0.4, -0.02, null], ["11_hall_table", Vector3(-34.0, 0.1, -59.1), N + 0.2, -0.12, "b_chairs"],
		["12_under", Vector3(21.0, LOW + 0.1, -33.0), E - 0.35, -0.1, null], ["13_under_stair", Vector3(29.0, LOW + 0.1, -30.6), S - 0.6, 0.0, null], ["14_gaol", Vector3(31.0, LOW + 0.1, -47.5), N, -0.12, null],
		["15_drill", Vector3(11.5, LOW + 0.1, -52.5), W - 0.35, -0.15, null], ["16_strong", Vector3(0, LOW + 0.1, -36.6), S, -0.12, null], ["17_strong_stair", Vector3(-3.0, LOW + 0.1, -32.0), S - 0.3, 0.05, "b_vault"],
		["18_powder", Vector3(-20.6, LOW + 0.1, -57.0), W, -0.12, null], ["19_powder_screen", Vector3(-22.6, LOW + 0.1, -56.0), W - 0.35, -0.12, "b_screen"], ["20_cold", Vector3(-31.0, LOW + 0.1, -41.5), S + 0.2, -0.08, null],
		["21_wallwalk", Vector3(11.2, UP + 0.1, -30.0), W, -0.18, "b_bridge"], ["22_wallwalk_down", Vector3(8.0, UP + 0.1, -22.6), W - 0.6, -0.6, null], ["23_armoury", Vector3(20.6, UP + 0.1, -30.0), E, -0.12, null],
		["24_armoury_arms", Vector3(31.0, UP + 0.1, -27.4), S, 0.0, "b_frame"], ["25_armoury_plates", Vector3(31.4, UP + 0.1, -30.0), N + 0.5, -0.15, "b_suit"], ["26_solar", Vector3(31, UP + 0.1, -47.4), N, -0.15, null],
		["27_chapel", Vector3(0, UP + 0.1, -11.4), S, 0.0, null], ["28_chapel_window", Vector3(0, UP + 0.1, -3.7), S, 0.05, "b_window"], ["29_bellstair", Vector3(-16.3, UP + 0.1, -5.0), W, 0.15, "b_half1"], ["30_bellstair2", Vector3(-17.5, UP + 0.1, -2.4), W + 0.1, 0.25, "b_half2"],
		["31_gallery", Vector3(-19.4, UP + 0.1, -30.0), W, -0.12, null], ["32_gallery_portrait", Vector3(-22.6, UP + 0.1, -27.6), S, 0.0, "b_ports0"], ["33_portrait_garrison", Vector3(-40.4, UP + 0.1, -27.6), S, 0.0, "b_ports2"], ["34_minstrels", Vector3(-32, UP + 0.1, -46.9), N + 0.3, -0.25, null],
		["35_chandelier", Vector3(-34, UP + 0.1, -47.1), N + 0.2, -0.15, "b_chand"], ["36_leads", Vector3(3.0, TOP + 0.1, 6.6), N + 0.2, -0.12, null], ["37_battlements", Vector3(-2.4, TOP + 0.1, -16.4), W - 0.9, -0.15, "b_span"], ["38_batt_down", Vector3(0, TOP + 0.1, -18.2), N, -0.6, null],
		["39_belfry", Vector3(-19.1, TOP + 0.1, -2.4), W - 0.45, -0.05, "b_bell"], ["40_belfry_dial", Vector3(-23.5, TOP + 0.1, -4.6), W, 0.05, null], ["41_clock", Vector3(-30.5, TOP + 0.1, -27.5), S, 0.0, "b_clock"], ["42_beacon", Vector3(27.0, TOP + 0.1, -30.0), E, -0.12, null],
		["43_beacon_out", Vector3(12.8, TOP + 0.1, -33.6), E + 0.4, -0.05, null], ["44_court", Vector3(0, 0.1, -48.6), N, -0.05, null], ["45_court_arch", Vector3(3.0, 0.1, -53.0), N + 0.3, 0.05, "b_arch"], ["46_gate", Vector3(0, 0.1, -88.6), N, -0.08, null], ["47_gate_out", Vector3(-2.0, 0.1, -93.4), E, -0.08, null]]
	var marks: Array = TO_WARD.duplicate()
	if args.has("after"):
		marks = TO_DOOR.duplicate()
	await arrive(ALL, marks)
	quiet()
	for e: Array in list:
		if only != "" and not str(e[0]).contains(only):
			continue
		f.boss_state = 3
		_hold(e[4])
		rig.pitch = e[3]
		await tp(e[1], e[2], 30)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screens/burntkeep_%s.png" % e[0])
		print("saved burntkeep_%s.png   fps %d  room %s" % [e[0], Engine.get_frames_per_second(), f.here])


func _hold(what: Variant) -> void:
	if Broken.held != null:
		Broken.held.set_whole(false)
		Broken.held = null
	if what == null:
		return
	var b: Broken
	match str(what):
		"b_chairs":
			b = f.b_chairs[5]
		"b_ports0":
			b = f.b_ports[0]
		"b_ports2":
			b = f.b_ports[2]
		_:
			b = f.get(str(what))
	b.set_whole(true)
	b.mended.emit(true)


func _snap(name_: String, args: PackedStringArray) -> void:
	for a in args:
		if a.begins_with("only=") and not name_.contains(a.substr(5)):
			return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/burntkeep_%s.png" % name_)
	print("saved burntkeep_%s.png" % name_)


# ---------------------------------------------------------------- helpers

func fresh() -> void:
	GameState.heal_full()
	GameState.clear_all_messages()


func use(it: Interactable, wait: int = 4) -> String:
	it.action.call()
	var t: String = GameState.message_text
	await _frames(wait)
	return t


func press(a: String, hold: int = 3) -> void:
	GameState.clear_all_messages()
	await _frames(2)
	Input.action_press(a)
	await _frames(hold)
	Input.action_release(a)
	await _frames(3)


func egg() -> PhoenixEgg:
	return PhoenixEgg.out(get_tree())


## Sets the egg down so that it lies at `at` (she stands a pace short of it, looking that way).
func lay(at: Vector3, yaw: float = N) -> void:
	if egg() != null:
		egg().take_back()
		await _frames(2)
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	await tp(at - fwd * 0.62 + Vector3(0, 0.05, 0), yaw, 14)
	await press("egg")
	await _frames(12)


func hatch() -> void:
	await press("egg")
	await _frames(45)


## Holds "forward" until `stop` says so.
func go(yaw: float, frames: int, stop: Callable = Callable(), ash: bool = false) -> void:
	rig.yaw = yaw
	await _frames(4)
	Input.action_press("move_forward")
	for i in frames:
		GameState.clear_all_messages()
		if ash and i == 10:
			Input.action_press("ash")
		if ash and i == 13:
			Input.action_release("ash")
		await get_tree().physics_frame
		if stop.is_valid() and stop.call():
			break
	Input.action_release("move_forward")
	await _frames(2)


## Looks at a broken thing from where she stands and presses the button, as a player would.
func mend(b: Broken, wait: int = 70) -> void:
	var at: Vector3 = b.to_global(b.centre) - ember.global_position - Vector3(0, 1.35, 0)
	rig.yaw = atan2(-at.x, -at.z)
	rig.pitch = clampf(atan2(at.y, Vector2(at.x, at.z).length()), -1.2, 0.5)
	rig.rotation = Vector3(rig.pitch, rig.yaw, 0)
	await _frames(24)
	await press("rekindle")
	await _frames(wait)
	rig.pitch = -0.2


func kill_all() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e is BurntKeepCaptain and not e is BurntKeepHusk and not e is BurntKeepQuartermaster:
			e.queue_free()
	await _frames(2)


func keys_match(label: String) -> void:
	ok("keys and locks agree: " + label, GameState.keys + f.keys_left() == f.locks_left(), "%d in hand, %d to find, %d locks" % [GameState.keys, f.keys_left(), f.locks_left()])


func is_out(d: StaticBody3D) -> bool:
	return f.is_open(d)


## The three pieces of a story line that would give her away.
func _no_spoilers() -> void:
	var bad: Array[String] = []
	for file: String in ["kit", "cellars", "ward", "upper", "towers", "quartermaster", "captain", "husk"]:
		var t: String = FileAccess.get_file_as_string("res://scripts/world/burntkeep_%s.gd" % file)
		for w: String in ["First Phoenix", "three embers", "You are the Phoenix", "you are the Phoenix", "Hollow King"]:
			if t.contains(w):
				bad.append(file + ": " + w)
	ok("nobody says what she is", bad.is_empty(), str(bad))


# ---------------------------------------------------------------- ground: before rekindle

func _ground() -> void:
	_no_spoilers()
	await arrive()
	quiet()
	ok("rooms on four levels", f.room_list.size() == 33, "%d (the Weight Shaft is on three)" % f.room_list.size())
	keys_match("arriving")
	await tp(Vector3(0, 0.1, -9.0), N)
	await go(N, 90)
	ok("the melted bars stop her", ember.global_position.z > -14.5, "%s" % ember.global_position)
	await tp(Vector3(0, 0.1, -9.0), N)
	await go(N, 110, Callable(), true)
	ok("ash goes through them", ember.global_position.z < -16.0, "%s" % ember.global_position)
	await use(f.wicket_it, 80)
	ok("the wicket is wound up", f.done("wicket") and not is_instance_valid(f.wicket))
	await tp(Vector3(0, 0.1, -20), S)
	await go(S, 150)
	ok("and she can walk back under it", ember.global_position.z > -9.0, "%s" % ember.global_position)
	await tp(Vector3(0, 0.1, -40.6), N)
	var t: String = await use(f.great_it)
	ok("the great door wants the relief", t.contains("ARMS") and t.contains("HOUR") and t.contains("WORD") and not f.done("great_door"))
	# nothing before rekindle gets her up or into the hall
	await tp(Vector3(6.6, 0.1, -22.0), E)
	await press("rekindle")
	ok("without the gift the stair stays down", not f.b_stair1.on)
	await tp(Vector3(-32, 0.1, -40.1), N)
	await go(N, 120)
	ok("the hall door is full of its own arch", ember.global_position.z > -43.6, "%s" % ember.global_position)

	print("  -- the guardroom")
	await tp(Vector3(-30.5, 0.1, -26.4), S)
	ok("the shelf starts wrong", f.things != BurntKeepWard.THINGS and not f.done("shadows"))
	var frees := 0
	while f.things != BurntKeepWard.THINGS and frees < 12:
		frees += 1
		for i in 5:
			if f.things[i] != BurntKeepWard.THINGS[i] and f.things[i] != "":
				await use(f.thing_its[i], 2)
				ok("she has %s in her hand" % f.hand, f.hand != "") if frees == 1 else null
				# follow the chain until her hands are empty
				var guard := 0
				while f.hand != "" and guard < 8:
					guard += 1
					await use(f.thing_its[BurntKeepWard.THINGS.find(f.hand)], 2)
				break
	ok("everything where its shadow is opens the locker", f.done("shadows"), str(f.things))
	await _frames(70)
	await tp(Vector3(-38.6, 0.1, -31.6), W)
	await go(W, 60)
	await press("interact")
	ok("key 1", f.done("k1") and GameState.keys == 1)
	keys_match("key 1")

	print("  -- the kitchen")
	await tp(Vector3(12.4, 0.1, -30), E)
	await go(E, 200, func() -> bool: return ember.global_position.x > 20.0)
	ok("and she walks in", ember.global_position.x > 19.5, "%s" % ember.global_position)
	await tp(Vector3(39.8, 0.1, -30), E)
	await press("flare", 3)
	await _frames(30)
	ok("a bolt lights the hearth", f.hearth.lit)
	await _frames(100)
	ok("but it chokes with the damper shut", not f.hearth.lit and not f.done("hearth"))
	fresh()
	t = await use(f.dumb_it)
	ok("the dumb waiter goes nowhere empty", not f._dumb_down and t.contains("goose"))
	await lay(Vector3(BurntKeepCellars.DUMB.x, 0, BurntKeepCellars.DUMB.y), N)
	ok("the egg sits in it", egg() != null and f.flat_dist(egg().global_position, f.dumb.global_position) < 0.5, "%s" % (egg().global_position if egg() else Vector3.INF))
	await go(N, 40)
	ok("she does not", ember.global_position.z > -38.4 and ember.global_position.y > -0.3, "%s" % ember.global_position)
	await use(f.dumb_it, 360)
	ok("down it goes, egg and all", egg() != null and egg().global_position.y < -10.2, "%s" % (egg().global_position if egg() else Vector3.INF))
	await hatch()
	ok("and she is hatched in the undercroft", f.here == "under" and ember.global_position.y > -11.4, "%s %s" % [f.here, ember.global_position])
	await tp(Vector3(31, 0.1, -39.5), N)
	await go(N, 200, func() -> bool: return f.here == "bake")
	ok("the bakehouse is open", f.here == "bake", f.here)


# ---------------------------------------------------------------- cellars

func _cellars() -> void:
	await arrive(BEFORE, ["wicket", "shadows", "k1", "l_kitchen"])
	quiet()
	print("  -- the undercroft")
	await tp(Vector3(29, LOW + 0.1, -31), N)
	ok("the way on is shut", not is_out(f.door_under))
	# up the crates, with real jumps
	await tp(Vector3(33.4, LOW + 0.1, -39.8), E)
	for lip: float in [34.45, 36.6, 39.0]:
		Input.action_press("move_forward")
		for i in 90:
			await get_tree().physics_frame
			if ember.global_position.x > lip - 0.35 and ember.is_on_floor():
				break
		Input.action_press("jump")
		await _frames(26)
		Input.action_release("jump")
		await _frames(12)
		Input.action_release("move_forward")
		await _frames(20)
	ok("the crates go up to the shelf", ember.global_position.y > LOW + 2.9, "%s" % ember.global_position)
	await use(f.under_it, 70)
	ok("the crank opens the east door", is_out(f.door_under) and f.done("under"))
	await tp(Vector3(24.6, LOW + 0.1, -20.9), E)
	await go(E, 260, func() -> bool: return ember.global_position.y > -1.9)
	await _frames(20)
	ok("the stair stops at a bolted trap", ember.global_position.y < -1.2, "%s" % ember.global_position)
	await use(f.trap_it, 70)
	await tp(Vector3(24.6, LOW + 0.1, -20.9), E)
	await go(E, 300, func() -> bool: return ember.global_position.y > -0.1)
	ok("and with the bolts drawn, in the kitchen", f.here == "kitchen", "%s %s" % [f.here, ember.global_position])
	await go(W, 200)
	ok("and back down again, over the edge", ember.global_position.y < 0.2)

	print("  -- the barrel run, the root cellar")
	await arrive(BEFORE, ["wicket", "shadows", "k1", "under"])
	quiet()
	await tp(Vector3(44.4, LOW + 0.1, -32.2), E)
	await press("interact")
	await _frames(125)
	ok("lock 1, behind the crank's door", f.done("l_kitchen") and GameState.keys == 0)
	await go(E, 160, func() -> bool: return f.here == "run")
	ok("the barrel run", f.here == "run", f.here)
	quiet()
	await _frames(200)
	ok("barrels come down it", f._rolls.size() > 0, "%d" % f._rolls.size())
	var bh: int = GameState.hearts
	# there is nowhere on the gangway to stand aside
	for z: float in [-BurntKeepHalls.LANE_W + 0.2, 0.0, BurntKeepHalls.LANE_W - 0.2]:
		fresh()
		ember._invuln = 0.0
		bh = GameState.hearts
		await tp(Vector3(58.0, LOW + 0.1, BurntKeepHalls.LANE_Z + z), E, 5)
		for i in 420:
			GameState.clear_all_messages()
			await get_tree().physics_frame
			if GameState.hearts < bh:
				break
		ok("a barrel fills the gangway (%.1f off the middle)" % z, GameState.hearts < bh)
		await _frames(90)
	fresh()
	ember._invuln = 0.0
	bh = GameState.hearts
	await tp(Vector3(58.0, LOW + 0.3, BurntKeepHalls.LANE_Z + 3.0), E, 100)
	ok("and beside it is the brandy: a heart, and back to the start", GameState.hearts == bh - 1 and ember.global_position.x < 51.0 and ember.global_position.y > LOW - 0.3, "%s hearts %d of %d" % [ember.global_position, GameState.hearts, bh])
	fresh()
	await tp(Vector3(66.0, LOW + 0.1, -43.22), N)
	await go(N, 160, func() -> bool: return f.here == "roots")
	ok("north is the root cellar", f.here == "roots", f.here)
	quiet()
	await tp(Vector3(49.91, LOW + 0.1, -52.6), W)
	await go(W, 260, func() -> bool: return f.here == "gaol")
	ok("and west of that the gaol", f.here == "gaol", f.here)
	quiet()

	print("  -- the gaol")
	await tp(Vector3(31, LOW + 0.1, -48.5), N)
	ok("the strong cell is shut", not is_out(f.gaol_door))
	await tp(Vector3(21.8, LOW + 0.1, -66.9), N)
	await go(N, 70, Callable(), true)
	await _frames(70)
	ok("ash goes into the end cell", ember.global_position.z < -69.1, "%s" % ember.global_position)
	await tp(f.gaol_plate.global_position + Vector3(0, 0.1, 0), S, 10)
	await _frames(70)
	ok("standing on the plate opens the strong cell, for good", f.done("gaol") and is_out(f.gaol_door))
	await tp(Vector3(21.8, LOW + 0.1, -70.1), S)
	await go(S, 70, Callable(), true)
	ok("and out again", ember.global_position.z > -68.1, "%s" % ember.global_position)
	await tp(Vector3(36.8, LOW + 0.1, -67.1), N)
	await go(N, 60)
	ok("the strong cell has bars of its own", ember.global_position.z > -71.9 and ember.global_position.z < -69.1, "%s" % ember.global_position)
	await _frames(60)
	await go(N, 60, Callable(), true)
	await _frames(70)
	await tp(f.chest_k2.to_global(Vector3(0, 0.1, 1.1)), N)
	await press("interact")
	ok("key 2", f.done("k2") and GameState.keys == 1)
	keys_match("key 2")

	print("  -- the quartermaster")
	ok("the old way from the gaol is shut", not is_out(f.gaol_back))
	await tp(Vector3(37.0, LOW + 0.1, -77.4), N)
	await go(N, 260, func() -> bool: return f.here == "dig")
	ok("out of the back of the strong cell, down the prisoners' tunnel", f.here == "dig", f.here)
	quiet()
	await tp(Vector3(33.0, LOW - 4.0, -84.0), N, 40)
	ok("the dig has a bottom", ember.is_on_floor() and ember.global_position.y < LOW - 4.0, "%s" % ember.global_position)
	await tp(Vector3(27.55, LOW + 0.1, -87.4), W)
	await go(W, 260, func() -> bool: return f.here == "cinder")
	ok("and out by the cinder pit", f.here == "cinder", f.here)
	quiet()
	await tp(Vector3(0.0, LOW + 0.1, -79.2), S)
	await press("interact")
	await _frames(125)
	ok("the drill cellar opens", f.done("l_drill"))
	await tp(Vector3(1.0, LOW + 0.1, -67.0), S, 20)
	await _frames(80)
	ok("and shuts behind her", f.quarter_state == 1 and not is_out(f.drill_in))
	var q: BurntKeepQuartermaster = f.quarter
	q.take_hit(ember, 3)
	ok("dressed, it feels nothing", q.hp == BurntKeepQuartermaster.MAX_HP)
	# lose on purpose
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	await _frames(10)
	fresh()
	await _frames(90)
	ok("beaten, she wakes outside it with the door open", f.quarter_state == 0 and is_out(f.drill_in) and ember.global_position.z < -74.0, "%s %s" % [f.here, ember.global_position])
	await tp(Vector3(10.5, LOW + 0.1, -53.0), W, 20)
	await _frames(80)
	q = f.quarter
	ok("it starts afresh", q.hp == BurntKeepQuartermaster.MAX_HP and f.quarter_state == 1)
	# the shield turns what it throws
	var h0: int = GameState.hearts
	fresh()
	h0 = GameState.hearts
	await tp(Vector3(10.0, LOW + 0.1, -57.0), W, 2)
	Input.action_press("block")
	for i in 900:
		if q.state == "bare":
			break
		GameState.clear_all_messages()
		var d: Vector3 = q.global_position - ember.global_position
		ember.rotation.y = atan2(d.x, d.z)
		await get_tree().physics_frame
	Input.action_release("block")
	ok("a raised shield sees off a whole volley", q.state == "bare" and GameState.hearts >= h0 - 1, "hearts %d of %d" % [GameState.hearts, h0])
	for round_ in 3:
		for i in 1400:
			GameState.clear_all_messages()
			ember._invuln = 0.6
			if q.state == "bare" or q.hp <= 0:
				break
			await get_tree().physics_frame
		var before: int = q.hp
		for k in 6:
			q.take_hit(ember, 1)
			await _frames(18)
		ok("bare, it gives up three and no more (round %d)" % (round_ + 1), before - q.hp == 3, "%d -> %d" % [before, q.hp])
	await _frames(80)
	ok("the quartermaster is done, and the short way to the gaol is open", f.done("quarter") and is_out(f.drill_out) and is_out(f.drill_in) and is_out(f.gaol_back))
	fresh()

	print("  -- the strongroom")
	await tp(Vector3(0, LOW + 0.1, -41.25), S)
	await go(S, 160, func() -> bool: return f.here == "strong")
	ok("the way south is open", f.here == "strong", f.here)
	await tp(f.chest_rekindle.to_global(Vector3(0, 0.1, 1.1)), E)
	await press("interact")
	ok("REKINDLE", GameState.has_item("rekindle"))
	fresh()
	await _frames(20)
	fresh()
	await tp(Vector3(-3.0, LOW + 0.1, -30.0), S)
	await mend(f.b_vault)
	ok("the stair mends, and stays, and is not her one hold", f.b_vault.on and f.done("vault") and Broken.held == null)
	await _frames(50)
	await tp(Vector3(-10.2, LOW + 0.1, -25.5), E)
	await go(E, 300, func() -> bool: return ember.global_position.y > -0.1)
	ok("and goes up into the ward", f.here == "ward", "%s %s" % [f.here, ember.global_position])

	print("  -- the powder store and the cold cell")
	await tp(Vector3(-6.8, LOW + 0.1, -53.0), W)
	ok("the west gate is up", not is_out(f.drill_w))
	await mend(f.b_weight, 130)
	ok("the weight takes it down", f.b_weight.on and is_out(f.drill_w))
	await tp(Vector3(-12.6, LOW + 0.1, -57.0), W)
	await go(W, 200, func() -> bool: return ember.global_position.x < -18.6)
	ok("and she walks through", f.here == "powder", f.here)
	fresh()
	await tp(Vector3(-31.0, LOW + 0.1, -57.0), S, 10)
	ok("the fire burns", GameState.hearts < GameState.max_hearts)
	fresh()
	await tp(Vector3(-25.0, LOW + 0.1, -59.6), W)
	await mend(f.b_screen)
	ok("the screen mends, and the west gate lets go", f.b_screen.on and not f.b_weight.on and not is_out(f.drill_w))
	fresh()
	ember._invuln = 0.0
	await tp(Vector3(-31.0, LOW + 0.1, -61.5), S, 40)
	ok("behind it she is safe", GameState.hearts == GameState.max_hearts)
	await go(S, 320, func() -> bool: return f.here == "deep")
	ok("and through the hole into the cold", f.here == "deep", "%s %s" % [f.here, ember.global_position])
	await tp(Vector3(-31.0, LOW + 0.1, -49.9), S)
	ember._invuln = 99.0
	await mend(f.b_plug)
	await tp(Vector3(-31.0, LOW + 0.1, -49.9), S)
	await go(S, 100)
	ok("the other wall is a wall if she makes it one", f.b_plug.on and ember.global_position.z < f.b_plug.global_position.z - 0.6 and ember.global_position.z > f.b_plug.global_position.z - 1.4, "%s, the wall at %.2f" % [ember.global_position, f.b_plug.global_position.z])
	var past := 0
	for x in 5:
		await tp(Vector3(f.b_plug.global_position.x - 1.6 + x * 0.8, LOW + 0.1, f.b_plug.global_position.z - 2.2), S, 5)
		rig.yaw = S
		Input.action_press("move_forward")
		for i in 100:
			if i % 45 == 12:
				Input.action_press("jump")
			elif i % 45 == 40:
				Input.action_release("jump")
			await get_tree().physics_frame
		Input.action_release("jump")
		Input.action_release("move_forward")
		await _frames(2)
		past += 1 if ember.global_position.z > f.b_plug.global_position.z - 0.4 else 0
	ok("and there is no jumping over it or round it", past == 0, "%d of 5 got past" % past)
	f.b_plug.crumble()
	await _frames(70)
	# mended round her while she stands in the gap: beside it, never in it
	for z: float in [-0.35, 0.0, 0.35]:
		await tp(f.b_plug.global_position + Vector3(0.2, 0.1, z), S, 10)
		f.b_plug.mend()
		await _frames(90)
		var out: float = absf(ember.global_position.z - f.b_plug.global_position.z)
		ok("mended round her, it sets her down beside it (%.2f)" % z, f.b_plug.on and out > 0.6 and out < 3.0 and ember.is_on_floor(), "%.2f from its middle, y %.2f" % [out, ember.global_position.y])
		f.b_plug.crumble()
		await _frames(70)
	await tp(Vector3(-28.4, LOW + 0.1, -51.1), S)
	await mend(f.b_plug)
	await tp(Vector3(-28.4, LOW + 0.1, -51.1), S)
	await mend(f.b_plug)
	ok("and a hole again when she thinks better of it", not f.b_plug.on)
	ember._invuln = 0.0
	fresh()
	await tp(Vector3(-30.0, LOW + 0.1, -35.3), S)
	rig.yaw = atan2(2.6, -3.2)
	await _frames(20)
	await press("rekindle")
	ok("the cage would rather not", not f.b_cage.on)
	fresh()
	await tp(f.chest_k3.to_global(Vector3(0, 0.1, 1.1)), f.chest_k3.rotation.y)
	await press("interact")
	ok("key 3", f.done("k3") and GameState.keys == 1)
	keys_match("key 3")
	await use(f.deep_it, 70)
	await tp(Vector3(-21.6, LOW + 0.1, -31.0), E)
	await go(E, 260, func() -> bool: return f.here == "strong")
	ok("the barred door leads home to the strongroom", f.here == "strong", f.here)


# ---------------------------------------------------------------- upper

func _upper() -> void:
	await arrive(ALL, TO_WARD + ["k3", "deep"])
	quiet()
	keys_match("out of the cellars")
	print("  -- the ward stair")
	await tp(Vector3(0.6, 0.1, -20.6), E)
	await mend(f.b_stair1)
	ok("half a stair", f.b_stair1.on)
	await climb(Vector3(0, 0, -30), 7.9, 74.0, 0.0, 4.4)
	ok("up to the landing", absf(ember.global_position.y - 4.5) < 0.4, "%s" % ember.global_position)
	await mend(f.b_stair2)
	ok("the other half, and the first is rubble", f.b_stair2.on and not f.b_stair1.on)
	ok("and she is still standing", absf(ember.global_position.y - 4.5) < 0.4)
	await climb(Vector3(0, 0, -30), 7.9, -5.0, -62.0, 8.9)
	await go(atan2(-cos(-1.08), -sin(-1.08)), 40)
	ok("up on the wall-walk", f.here == "wallwalk", "%s %s" % [f.here, ember.global_position])

	print("  -- the armoury")
	await tp(Vector3(15.0, UP + 0.1, -30), E)
	await go(E, 160, func() -> bool: return f.here == "armoury")
	ok("the armoury is open", f.here == "armoury", f.here)
	ok("the captain's door is not", not is_out(f.door_solar))
	await tp(Vector3(22.6, UP + 0.1, -36.1), N)
	await mend(f.b_suit)
	await _frames(60)
	ok("one sentry is not enough", f.b_suit.on and not is_out(f.door_solar))
	await lay(f.egg_plate_.global_position, N)
	await _frames(70)
	ok("a suit and an egg are two", f.egg_plate_.down and is_out(f.door_solar), "%s" % f.egg_plate_.down)
	await tp(Vector3(22.6, UP + 0.1, -36.1), N)
	await mend(f.b_suit)
	await _frames(60)
	ok("letting the suit go shuts it", not is_out(f.door_solar))
	await mend(f.b_suit)
	await _frames(60)
	await tp(Vector3(31, UP + 0.1, -40.5), N)
	await go(N, 200, func() -> bool: return f.here == "solar")
	ok("into the captain's room", f.here == "solar", f.here)
	egg().take_back()
	await _frames(80)
	ok("calling the egg shuts it behind her", not is_out(f.door_solar))
	await use(f.solar_it, 70)
	ok("but it opens from inside, for good", is_out(f.door_solar) and f.done("solar"))
	await use(f.damper_it)
	ok("the damper is open", f.done("damper"))
	fresh()

	print("  -- the arms")
	await tp(Vector3(31, UP + 0.1, -21.5), S)
	await use(f.crank_its[0])
	ok("no frame, no levers", f.quarters == [0, 2, 3, 1])
	await tp(Vector3(0, UP + 0.1, -3.1), S)
	await mend(f.b_window)
	ok("the window is whole", f.b_window.on)
	ok("and shows the arms turned round", f._pane(6, 14) == f._pane(6, 14) and _window_says(0) == "bird" and _window_says(1) == "tower" and _window_says(2) == "flame" and _window_says(3) == "key", "%s %s %s %s" % [_window_says(0), _window_says(1), _window_says(2), _window_says(3)])
	await tp(Vector3(31, UP + 0.1, -21.5), S)
	await mend(f.b_frame)
	ok("mending the frame loses the window", f.b_frame.on and not f.b_window.on)
	await set_arms(["bird", "tower", "flame", "key"])
	ok("copied straight from the glass it is wrong, and says how", not f.done("arms") and GameState.message_text.contains("inside the chapel"), GameState.message_text.left(40))
	fresh()
	await set_arms(BurntKeepUpper.RIGHT_ARMS)
	ok("the right way round it is the relief's arms", f.done("arms") and f.tokens() == 1)
	ok("the frame stays, and leaves her hold free", f.b_frame.on and Broken.held == null)
	fresh()

	print("  -- the bridge and the gallery")
	await tp(Vector3(11.0, UP + 0.1, -30), W)
	await go(W, 60)
	ok("without the bridge it is a long step", ember.global_position.y < 8.0, "%s" % ember.global_position)
	await tp(Vector3(11.4, UP + 0.1, -30), W)
	await mend(f.b_bridge)
	await go(W, 340, func() -> bool: return ember.global_position.x < -10.4)
	ok("she walks over the ward", ember.global_position.x < -10.0 and ember.global_position.y > 8.8, "%s" % ember.global_position)
	await tp(Vector3(-12.4, UP + 0.1, -30), W)
	await press("interact")
	await _frames(125)
	ok("lock 3", f.done("l_gallery") and GameState.keys == 0)
	await go(W, 160, func() -> bool: return f.here == "gallery")
	ok("the portrait gallery", f.here == "gallery", f.here)
	for i in 3:
		await tp(f.b_ports[i].to_global(Vector3(0, 0.1, 3.0)), S)
		await mend(f.b_ports[i])
		ok("portrait %d mends, alone" % (i + 1), f.b_ports[i].on and f.port_its[i].enabled and Broken.held == f.b_ports[i])
	ok("and lets go of the others", not f.port_its[0].enabled and not f.port_its[1].enabled)

	print("  -- the chandelier")
	await tp(Vector3(-32, UP + 0.1, -41.83), N)
	await go(N, 160, func() -> bool: return ember.global_position.z < -46.4)
	ok("the minstrels' gallery", f.here == "hallup", f.here)
	await tp(Vector3(-36, UP + 0.1, -51.9), N)
	await mend(f.b_chand)
	ok("the chandelier hangs", f.b_chand.on)
	await hop(N, -52.7, -56.7)
	ok("she can stand on it", ember.global_position.y > 8.4 and absf(ember.global_position.z + 58.5) < 2.2, "%s" % ember.global_position)
	await hop(N, -59.9, -65.1)
	ok("and jump off the other side", ember.global_position.y > 8.8 and ember.global_position.z < -63.5, "%s" % ember.global_position)
	await tp(f.chest_k4.to_global(Vector3(0, 0.1, 1.1)), N)
	await press("interact")
	ok("key 4", f.done("k4") and GameState.keys == 1)
	keys_match("key 4")

	print("  -- the chairs")
	await tp(Vector3(-32, 0.1, -39.9), N)
	await mend(f.b_lintel)
	await go(N, 220, func() -> bool: return f.here == "hall")
	ok("with its arch up the doorway is a doorway", f.here == "hall", "%s %s" % [f.here, ember.global_position])
	for i: int in [0, 3, 4, 6]:
		await tp(f.b_chairs[i].to_global(Vector3(0, 0.1, 1.2)), N)
		f.b_chairs[i].mend()
		await _frames(70)
		fresh()
		await use(f.chair_its[i])
		ok("chair %d is somebody else's" % (i + 1), not f.b_chairs[i].on and not f.done("word") and GameState.hearts == GameState.max_hearts - 1)
		fresh()
		await _frames(70)
	await tp(f.b_chairs[5].to_global(Vector3(0, 0.1, 0.95)), N)
	await mend(f.b_chairs[5])
	ok("she can pick out one chair of seven", f.b_chairs[5].on, str(Broken.held.id if Broken.held else "none"))
	await press("interact")
	ok("the sixth is hers, and the word is HOME", f.done("word") and f.b_chairs[5].keeps)
	fresh()
	await _frames(5)
	fresh()
	await tp(Vector3(-32, 0.1, -46.5), S)
	await mend(f.b_lintel)
	await go(S, 220, func() -> bool: return f.here == "guard")
	ok("and out again the same way", f.here == "guard", f.here)


func _window_says(q: int) -> String:
	var ox: int = [4, 15, 4, 15][q]
	var oy: int = [9, 9, 20, 20][q]
	var best := ""
	for s: String in BurntKeepUpper.RIGHT_ARMS:
		var hits := 0
		for y in 6:
			for x in 9:
				var c: Color = f._pane(ox + 1 + x, oy + 1 + y)
				var on: bool = BurntKeepKit.dot(s, 8 - x, y)
				var want: Color = BurntKeepKit.COATS[s][1] if on else (BurntKeepKit.COATS[s][0] as Color).lightened(0.12)
				var k: float = c.g / maxf(want.g, 0.001)
				if absf(c.r - want.r * k) < 0.08 and absf(c.b - want.b * k) < 0.08:
					hits += 1
		if hits > 38:
			best = s
	return best


## The levers to pull, in order, to get from one arrangement of the four to another.
static func changes(from: Array, want: Array) -> Array:
	var line: Array = [[from, []]]
	var seen: Array = [from]
	while not line.is_empty():
		var e: Array = line.pop_front()
		if e[0] == want:
			return e[1]
		for k in 4:
			var a: Array = (e[0] as Array).duplicate()
			var pair: Array = BurntKeepUpper.PAIRS[k]
			var was: Variant = a[pair[0]]
			a[pair[0]] = a[pair[1]]
			a[pair[1]] = was
			if not seen.has(a):
				seen.append(a)
				line.append([a, (e[1] as Array) + [k]])
	return []


func set_arms(want: Array) -> void:
	var now: Array = f.quarters.map(func(q: int) -> String: return BurntKeepUpper.CHARGES[q])
	for k: int in changes(now, want):
		GameState.clear_all_messages()
		await use(f.crank_its[k], 2)


## Walks up a winding stair about c, steering all the way.
func climb(c: Vector3, r: float, a0: float, a1: float, top: float) -> void:
	var p0 := c + Vector3(cos(deg_to_rad(a0)) * r, 0, sin(deg_to_rad(a0)) * r)
	p0.y = ember.global_position.y + 0.1
	if ember.global_position.distance_to(p0) > 3.0:
		await tp(p0, N, 5)
	Input.action_press("move_forward")
	var a: float = deg_to_rad(a0)
	var sg: float = signf(a1 - a0)
	for i in 500:
		GameState.clear_all_messages()
		var p: Vector3 = ember.global_position
		a = atan2(p.z - c.z, p.x - c.x)
		var b: float = a + sg * 0.25
		rig.yaw = atan2(-(c.x + cos(b) * r - p.x), -(c.z + sin(b) * r - p.z))
		rig.rotation.y = rig.yaw
		if OS.get_cmdline_user_args().has("trace") and i % 10 == 0:
			print("   climb ", rad_to_deg(a), " ", p)
		await get_tree().physics_frame
		if p.y > top and absf(angle_difference(a, deg_to_rad(a1))) < 0.12:
			break
	Input.action_release("move_forward")
	await _frames(12)


## A running jump along z: takes off at z0, and glides until z1.
func hop(yaw: float, z0: float, z1: float) -> void:
	GameState.clear_all_messages()
	rig.yaw = yaw
	await _frames(3)
	Input.action_press("move_forward")
	var sg: float = signf(z1 - z0)
	for i in 200:
		await get_tree().physics_frame
		if (ember.global_position.z - z0) * sg >= 0.0:
			break
	Input.action_press("jump")
	for i in 160:
		await get_tree().physics_frame
		if (ember.global_position.z - z1) * sg >= 0.0:
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(40)


# ---------------------------------------------------------------- roofs

func _roofs() -> void:
	await arrive(ALL, TO_WARD + ["k3", "deep", "l_gallery", "solar", "damper", "k4"])
	quiet()
	keys_match("key 4 in hand")
	print("  -- the chimney")
	await tp(Vector3(39.8, 0.1, -30), E)
	await press("flare", 3)
	await _frames(40)
	ok("now the hearth stays lit", f.hearth.lit and f.done("hearth"))
	fresh()
	await tp(Vector3(36.0, 0.1, -30), E)
	await go(E, 60, Callable(), true)
	await _frames(170)
	ok("ash goes up the chimney, and out at the break", f.here == "armoury" and ember.global_position.y > 8.8 and not f.riding, "%s %s" % [f.here, ember.global_position])
	await tp(Vector3(34.4, UP + 0.1, -30), E)
	await mend(f.b_flue)
	ok("the flue mends", f.b_flue.on)
	await tp(Vector3(36.0, 0.1, -30), E)
	await go(E, 60, Callable(), true)
	await _frames(260)
	ok("and then it is the beacon it comes out at", f.here == "beacon" and ember.global_position.y > 17.8, "%s %s" % [f.here, ember.global_position])
	ok("she is herself again", ember.collision_mask == 5 and ember._ash <= 0.0)
	fresh()
	await tp(f.chest_hand.to_global(Vector3(0, 0.1, 1.1)), N)
	await press("interact")
	ok("the watch-hand", GameState.has_item("keep_hand"))
	fresh()
	await tp(Vector3(34.6, TOP + 0.1, -31.8), N)
	await press("flare", 3)
	await _frames(40)
	ok("the beacon lights", f.done("beacon"))
	fresh()
	await tp(Vector3(24.0, TOP + 0.1, -30), W)
	await go(W, 160, func() -> bool: return ember.global_position.x < 13.6)
	ok("out onto the battlements", f.here == "batt" and ember.global_position.y > 17.8, "%s %s" % [f.here, ember.global_position])
	# the gaps are too wide to glide
	for e: Array in [[17.0, 13.0, 62.0], [113.0, 13.0, 170.0]]:
		await tp(polar(e[0] - 6.0 * signf(e[2] - e[0]), e[1]), N, 10)
		var to: Vector3 = polar(e[2], e[1]) - ember.global_position
		rig.yaw = atan2(-to.x, -to.z)
		await _frames(4)
		Input.action_press("move_forward")
		await _frames(int(6.0 * 0.0174 * 13.0 / 5.5 * 60.0) - 4)
		Input.action_press("jump")
		await _frames(120)
		Input.action_release("jump")
		Input.action_release("move_forward")
		ok("nobody glides that gap (%d to %d)" % [e[0], e[2]], ember.global_position.y < 17.0, "%s" % ember.global_position)
		fresh()
	await tp(polar(5.0, 14.0), N, 6)
	await tp(Vector3(19.5, TOP - 1.0, -21.0), N, 60)
	ok("over the outside, she is handed back", f.in_keep(ember.global_position), "%s" % ember.global_position)
	fresh()

	print("  -- the bell stair")
	await tp(Vector3(-10.5, UP + 0.1, -5), W)
	await go(W, 130, func() -> bool: return ember.global_position.x < -15.5)
	ok("the bell stair", f.here == "bellstair", f.here)
	await tp(Vector3(-18.1, UP + 0.1, -1.2), S)
	await mend(f.b_half1)
	ok("the low half", f.b_half1.on)
	await tp(BurntKeepUpper.STAIR_C + Vector3(cos(0.45) * 4.8, 0.1, sin(0.45) * 4.8), S, 6)
	await climb(BurntKeepUpper.STAIR_C, 4.8, 28.0, 164.0, UP + 4.1)
	ok("to the top of it", ember.global_position.y > UP + 4.0, "%s" % ember.global_position)
	await leap_to(BurntKeepUpper.STAIR_C + Vector3(cos(deg_to_rad(217.0)) * 5.0, 4.6, sin(deg_to_rad(217.0)) * 5.0))
	ok("a jump to the corbel", absf(ember.global_position.y - UP - 4.6) < 0.3, "%s" % ember.global_position)
	await mend(f.b_half2)
	ok("the high half, from the corbel", f.b_half2.on and not f.b_half1.on and ember.global_position.y > UP + 4.2, "%s" % ember.global_position)
	await climb(BurntKeepUpper.STAIR_C, 4.8, 236.0, 346.0, TOP - 0.2)
	ok("and up into the belfry", f.here == "belfry", "%s %s" % [f.here, ember.global_position])

	print("  -- the round")
	await tp(Vector3(-15.1, TOP + 0.1, -5), E)
	await press("interact")
	await _frames(125)
	ok("lock 4, between the belfry and the leads", f.done("l_bell") and GameState.keys == 0)
	await tp(Vector3(-15.1, TOP + 0.1, -5), E)
	await go(E, 200, func() -> bool: return ember.global_position.x > -7.6)
	ok("out onto the leads", f.here == "leads" or f.here == "batt", f.here)
	await _frames(10)
	ok("somebody is walking the roof", f.husk != null)
	await use(f.draw_it, 90)
	ok("the drawbridge comes down", f.done("draw"))
	fresh()
	await tp(polar(68.0, 13.0), N)
	var over: Vector3 = polar(8.0, 13.0) - ember.global_position
	await go(atan2(-over.x, -over.z), 260, func() -> bool: return ember.global_position.x > 12.0)
	ok("and goes to the beacon side", ember.global_position.x > 11.0 and ember.global_position.y > 17.6, "%s" % ember.global_position)
	await tp(polar(98.0, 14.6), W)
	for i in 900:
		await get_tree().physics_frame
		if f.husk.leg() == 1 and f.husk.state == "walk" and f.husk.global_position.distance_to(f.husk.path[1]) < 0.4:
			break
	await _frames(120)
	ok("with no bridge it waits at the edge", f.husk.global_position.x < -10.0 and not f.husk.on_bridge, "%s" % f.husk.global_position)
	f.husk.take_hit(ember, 5)
	ok("nothing hurts it", is_instance_valid(f.husk) and f.husk.state == "walk")
	await mend(f.b_span)
	fresh()
	ok("the bridge is whole", f.b_span.on)
	for i in 600:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if f.husk.on_bridge and f.husk.global_position.distance_to(f.b_span.global_position) < 2.0:
			break
	ok("it comes over", f.husk.on_bridge, "%s" % f.husk.global_position)
	await mend(f.b_span, 10)
	ok("let go, and down it goes", f.done("round") and not f.b_span.on)
	await _frames(120)
	fresh()
	ok("its key is in the ward", f.key5_it != null and f._wreck.global_position.y < 0.5)
	await tp(f._wreck.global_position + Vector3(0.6, 0.1, 1.4), N)
	await press("interact")
	ok("key 5", f.done("k5") and GameState.keys == 1)
	keys_match("key 5")

	print("  -- the hour")
	ok("the clock's front door is bolted", not is_out(f.clock_front))
	await tp(Vector3(-42.0, 0.1, -26.6), W)
	await go(W, 220, func() -> bool: return f.here == "shaft0")
	ok("west of the guardroom, the foot of the weight shaft", f.here == "shaft0", f.here)
	quiet()
	for w in 4:
		var lo := 99.0
		var hi := -99.0
		for i in 640:
			GameState.clear_all_messages()
			await get_tree().physics_frame
			lo = minf(lo, f.weights[w].global_position.y)
			hi = maxf(hi, f.weights[w].global_position.y)
		ok("weight %d goes from %.1f to %.1f" % [w + 1, lo, hi], absf(lo - float(BurntKeepHalls.WEIGHTS[w][2])) < 0.2 and absf(hi - float(BurntKeepHalls.WEIGHTS[w][3])) < 0.2)
	var on: AnimatableBody3D = f.weights[0]
	while on.global_position.y > 0.6:
		await _frames(1)
	await tp(on.global_position + Vector3(0, 0.1, 0), N, 10)
	for i in 400:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if ember.global_position.y > 4.8:
			break
	ok("a weight carries her up", ember.global_position.y > 4.7, "%s" % ember.global_position)
	await tp(BurntKeepHalls.SHAFT_C + Vector3(7.4, 18.1, 0), E, 20)
	ok("at the top is the clock's back door", f.here == "shaft2" and ember.global_position.y > 17.8, "%s %s" % [f.here, ember.global_position])
	await tp(Vector3(-46.4, TOP + 0.1, -30), E)
	await press("interact")
	await _frames(125)
	ok("lock 5", f.done("l_clock") and GameState.keys == 0)
	keys_match("the end")
	await go(E, 200, func() -> bool: return f.here == "clock")
	ok("the clock room, by the back", f.here == "clock", f.here)
	await use(f.clock_bolt, 80)
	ok("and its front door unbolts from inside", is_out(f.clock_front))
	await tp(Vector3(-30.5, TOP + 0.1, -27.5), S)
	await mend(f.b_clock)
	await _frames(150)
	var mins: float = fposmod(-f._clock_hands[1].rotation.z / TAU, 1.0) * 60.0
	var hrs: float = fposmod(-f._clock_hands[0].rotation.z / TAU, 1.0) * 12.0
	ok("the clock says twenty to nine", f.b_clock.on and absf(mins - 40.0) < 0.6 and absf(hrs - 8.667) < 0.05, "%.2f h, %.1f min" % [hrs, mins])
	ok("in words too", (await use(f.clock_it)).contains("TWENTY MINUTES TO NINE"))
	fresh()
	await tp(Vector3(-19.3, TOP + 0.1, -3.0), W)
	await mend(f.b_bell)
	ok("mending the bell loses the clock", f.b_bell.on and not f.b_clock.on)
	await tp(BurntKeepTowers.BELFRY + Vector3(1.7, 0.1, 0.4), W, 8)
	await press("attack")
	await _frames(30)
	ok("the sword calls nobody, and it says so", not f.done("hour") and GameState.message_text.contains("iron hand"), GameState.message_text.left(60))
	fresh()
	for n: int in [1, 2, 3, 7, 4]:
		await tp(BurntKeepTowers.BELFRY + Vector3(-2.7, 0.1, 0.0), E, 8)
		for k in n:
			GameState.clear_all_messages()
			f.ring_it.action.call()
			await _frames(30)
		await _frames(170)
		if n != 4:
			ok("%d strokes: nobody comes, and it says why" % n, not f.done("hour") and GameState.message_text != "", GameState.message_text.left(60))
			fresh()
			await _frames(10)
	ok("four strokes and quiet, for the moon: the hour is called", f.done("hour") and f.b_bell.keeps)
	fresh()


func polar(deg: float, r: float) -> Vector3:
	return Vector3(cos(deg_to_rad(deg)) * r, TOP + 0.1, -30 + sin(deg_to_rad(deg)) * r)


func leap_to(at: Vector3) -> void:
	Input.action_press("move_forward")
	var up := false
	for i in 200:
		var d: Vector3 = at - ember.global_position
		d.y = 0.0
		rig.yaw = atan2(-d.x, -d.z)
		rig.rotation.y = rig.yaw
		var q := PhysicsRayQueryParameters3D.create(ember.global_position + d.normalized() * 0.5 + Vector3(0, 0.4, 0), ember.global_position + d.normalized() * 0.5 - Vector3(0, 0.7, 0), 1)
		if not up and ember.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			up = true
			Input.action_press("jump")
		if up and d.length() < 0.8:
			Input.action_release("jump")
		if d.length() < 0.25:
			break
		await get_tree().physics_frame
	Input.action_release("move_forward")
	Input.action_release("jump")
	await _frames(30)
	ember.velocity.x = 0.0
	ember.velocity.z = 0.0


# ---------------------------------------------------------------- the captain

func _start_captain() -> void:
	await tp(Vector3(0, 0.1, -46.8), N, 5)
	await go(N, 60, func() -> bool: return ember.global_position.z < -49.4)
	await _frames(80)
	GameState.clear_all_messages()


func _boss() -> void:
	await arrive(ALL + ["keep_hand"], TO_DOOR)
	quiet()
	ok("three lamps are lit", f.tokens() == 3 and f._lamps[0][0].visible and f._lamps[1][0].visible and f._lamps[2][0].visible)
	await tp(Vector3(0, 0.1, -40.6), N)
	await press("interact")
	await _frames(100)
	fresh()
	ok("the great door opens for the relief", f.done("great_door") and is_out(f.great_door))
	await _start_captain()
	var b: BurntKeepCaptain = f.boss
	ok("he challenges her, and the door shuts", f.boss_state == 1 and not is_out(f._boss_in) and b.state != "sleep")
	b.take_hit(ember, 5)
	ok("a blade does nothing to him", b.hp == BurntKeepCaptain.MAX_HP)
	# die in there
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	await _frames(100)
	fresh()
	ok("beaten, she wakes in the ward, and it is all to do again", f.boss_state == 0 and is_out(f._boss_in) and f.here == "ward" and b.hp == BurntKeepCaptain.MAX_HP, "%s %d" % [f.here, f.boss_state])
	await _start_captain()
	ok("and he is still waiting", f.boss_state == 1)

	print("  -- the beat, and the arch")
	await tp(Vector3(6.5, 0.1, -62.0), W, 2)
	await mend(f.b_arch)
	ok("the arch mends", f.b_arch.on)
	# let go with nobody under it
	for i in 900:
		await _fight_frame()
		if absf(b.global_position.z - BurntKeep.COURT.z) > 5.0:
			break
	await mend(f.b_arch, 20)
	ok("let go too soon, it is only stones", b.falls == 0 and b.hp == BurntKeepCaptain.MAX_HP)
	await _frames(40)
	await mend(f.b_arch)
	for i in 1500:
		await _fight_frame()
		if absf(b.global_position.z - BurntKeep.COURT.z) < 0.6 and b.state == "walk":
			break
	await press("rekindle")
	GameState.clear_all_messages()
	ok("let go over his head, he is down", b.falls == 1 and b.state == "down" and b.open_(), b.state)
	await _beat_on(b)
	ok("one opening is worth three", b.hp == 15, "%d" % b.hp)
	for i in 1500:
		await _fight_frame()
		if b.state == "walk":
			break
	ok("he goes back to his beat", b.stage == 1 and b.state == "walk")
	await tp(Vector3(6.5, 0.1, -62.0), W, 2)
	await _fight_frame()
	await mend(f.b_arch)
	for i in 1500:
		await _fight_frame()
		if absf(b.global_position.z - BurntKeep.COURT.z) < 0.6 and b.state == "walk":
			break
	await press("rekindle")
	await _beat_on(b)
	ok("and falls for it again", b.falls == 2 and b.hp == 12, "%d falls, %d" % [b.falls, b.hp])
	for i in 500:
		await _fight_frame()
		if b.stage == 2 and b.state == "hunt":
			break
	ok("he leaves his beat", b.stage == 2, "%d %s" % [b.stage, b.state])

	print("  -- the shield, and the egg")
	await tp(Vector3(-7.0, 0.1, -70.0), E, 2)
	b.take_hit(ember, 3)
	ok("the shield is always there", b.hp == 12)
	for round_ in 2:
		await lay(Vector3(-7.0, 0, -71.0), N)
		await tp(Vector3(6.0, 0.1, -60.0), E, 2)
		if round_ == 1:
			for i in 60:
				await _fight_frame()
			b._wise = 2.0
			b.state = "hunt"
			# (he used to say so, and the world held still while it was read; it no longer says anything, so he is held
			# here for as long as that took, and the fight goes on from where it did)
			b.set_physics_process(false)
			await hatch()
			b.set_physics_process(true)
			ok("too soon after, he has seen that one", b.losts == 1 and b.hp == 9)
			b._wise = 0.0
			await lay(Vector3(-7.0, 0, -71.0), N)
			await tp(Vector3(6.0, 0.1, -60.0), E, 2)
		for i in 400:
			await _fight_frame()
			if b.state == "hunt":
				break
		ember._invuln = 9.0
		await hatch()
		GameState.clear_all_messages()
		ok("born behind him, she is lost to him (%d)" % (round_ + 1), b.losts == round_ + 1 and b.state == "lost", b.state)
		await _beat_on(b)
		ok("and that is worth three", b.hp == 9 - 3 * round_, "%d" % b.hp)
	for i in 700:
		await _fight_frame()
		if b.state == "cage":
			break
	ok("he shuts himself in", b.stage == 3 and b.state == "cage", "%d %s" % [b.stage, b.state])

	print("  -- the bars, and ash")
	await _frames(40)
	b.take_hit(ember, 3)
	ok("no blade reaches him through the bars", b.hp == 6)
	for round_ in 2:
		for i in 2600:
			await _fight_frame()
			if b.state == "cage" and b._timer < 11.6 and b._timer > 4.0:
				break
		var from: Vector3 = b.global_position + Vector3(0, 0.1, 5.2)
		await tp(from, N, 4)
		ember._invuln = 0.0
		ember._ash_cd = 0.0
		await go(N, 45, Callable(), true)
		await _frames(75)
		ok("ash is inside the bars (%d)" % (round_ + 1), f.flat_dist(ember.global_position, b.global_position) < 2.8 and b.open_(), "%.1f %s" % [f.flat_dist(ember.global_position, b.global_position), b.state])
		var was: int = b.hp
		for k in 4:
			GameState.clear_all_messages()
			ember._invuln = 1.0
			b.take_hit(ember, 1)
			await _frames(16)
		ok("which is worth three", was - b.hp == 3, "%d -> %d" % [was, b.hp])
	await _frames(20)
	ok("he kneels, and does not fall", b.state == "kneel" and f.boss_state == 2 and f.relieve_it.enabled and not GameState.flag("keep_boss"))
	fresh()
	b.take_hit(ember, 9)
	ok("and nothing more can be done to him with a sword", b.state == "kneel")
	var hearts: int = GameState.max_hearts
	await tp(b.global_position + Vector3(0, 0.1, 2.4), N)
	await press("interact")
	await _frames(5)
	ok("he is relieved", GameState.flag("keep_boss") and GameState.max_hearts == hearts + 1 and f.boss_state == 3)
	for i in 200:
		GameState.clear_all_messages()
		await get_tree().physics_frame
	ok("the way out is open", is_out(f._boss_out) and is_out(f._boss_in))
	await tp(Vector3(0, 0.1, -82.0), N)
	await go(N, 200, func() -> bool: return f.here == "gate")
	ok("the gate", f.here == "gate", f.here)
	await tp(f.exit_it.global_position + Vector3(-0.8, -0.9, 0), E)
	ok("a way out", GameState.prompt_text.begins_with("Lift the bar"), GameState.prompt_text)
	# once beaten he is not there again
	await enter_again()
	ok("he is not there twice", f.boss == null and is_out(f._boss_out) and is_out(f.great_door))


func _fight_frame() -> void:
	GameState.clear_all_messages()
	ember._invuln = 0.5
	GameState.heal_full()
	await get_tree().physics_frame


func _beat_on(b: BurntKeepCaptain) -> void:
	for k in 8:
		GameState.clear_all_messages()
		ember._invuln = 1.0
		b.take_hit(ember, 1)
		await _frames(16)


# ---------------------------------------------------------------- broken things at the worst moment

func _all_broken() -> Array[Broken]:
	var out: Array[Broken] = []
	for n in get_tree().get_nodes_in_group("broken"):
		if n is Broken and f.is_ancestor_of(n):
			out.append(n)
	return out


func _broken() -> void:
	await arrive(ALL, TO_DOOR.filter(func(m: String) -> bool: return not m in ["arms", "hour", "word", "vault"]))
	quiet()
	f.boss_state = 3
	var all: Array[Broken] = _all_broken()
	print("  %d broken things" % all.size())
	var ids: Dictionary = {}
	for b in all:
		ids[b.id] = true
	ok("each has its own name", ids.size() == all.size())
	# one held at a time, whichever comes after whichever
	var bad: Array[String] = []
	var last: Broken = null
	for b in all:
		if b.refuse != "" or b.keeps:
			continue
		b.mend()
		await _frames(62)
		var held := 0
		for c in all:
			held += int(c.on and not c.keeps)
		if held != 1 or Broken.held != b or (last != null and last.on):
			bad.append(b.id)
		last = b
		GameState.clear_all_messages()
	ok("one hold, all the way round", bad.is_empty(), str(bad))
	last.crumble()
	await _frames(50)
	# let go under her feet, over her head, and mended round her: she always ends up standing in some room
	for b in all:
		if b.refuse != "" or b.keeps:
			continue
		var spots: Array = []
		for c in b.whole.get_children():
			if c is CollisionShape3D:
				spots.append((c as CollisionShape3D).global_position)
		var s: Vector3 = spots[spots.size() / 2] if not spots.is_empty() else b.to_global(Vector3(b.centre.x, 0.3, b.centre.z + 0.9))
		for how in 3:
			if b.on:
				b.set_whole(false)
				await _frames(2)
			if how == 0:                       # standing on it (or in it) as it goes
				b.mend()
				await _frames(62)
				await tp(Vector3(s.x, (_top_of(s) if not b.id in ["lintel", "plug", "flue"] else _floor_under(s)) + 0.1, s.z), N, 12)
				b.crumble()
			elif how == 1:                     # standing in the middle of it as it comes together
				await tp(Vector3(s.x, _floor_under(s) + 0.1, s.z), N, 12)
				b.mend()
			else:                              # mended and let go again before it has settled
				await tp(Vector3(s.x, _floor_under(s) + 0.1, s.z), N, 4)
				b.mend()
				await _frames(20)
				b.crumble()
				await _frames(10)
				b.mend()
			await _frames(150)
			GameState.clear_all_messages()
			var p: Vector3 = ember.global_position
			var down: bool = ember.is_on_floor() or p.y - _floor_under(p) < 0.1
			var stuck: bool = await _is_stuck()
			if not f.in_keep(p) or not down or stuck:
				bad.append("%s/%d at %s%s" % [b.id, how, p, " stuck" if stuck else ""])
			fresh()
		if b.on:
			b.crumble()
	ok("mended or let go under her, over her or round her, she comes out of it", bad.is_empty(), str(bad))
	# the egg inside
	bad.clear()
	for b in all:
		if b.refuse != "" or b.keeps:
			continue
		var c0: Vector3 = b.global_position + b.global_basis * Vector3(b.centre.x, 0, b.centre.z)
		await tp(Vector3(c0.x, _floor_under(c0 + Vector3(0, 1.0, 0)) + 0.1, c0.z) + Vector3(0, 0, 0.6), N, 10)
		if egg() != null:
			egg().take_back()
			await _frames(2)
		await press("egg")
		await _frames(10)
		b.mend()
		await _frames(100)
		await tp(f.R("ward").back, N, 4)
		if egg() == null:
			b.crumble()
			await _frames(30)
			continue
		await hatch()
		await _frames(60)
		GameState.clear_all_messages()
		if not f.in_keep(ember.global_position) or await _is_stuck():
			bad.append("%s at %s" % [b.id, ember.global_position])
		b.crumble()
		await _frames(40)
	ok("nor is she ever hatched into a wall she cannot leave", bad.is_empty(), str(bad))
	# dying does not wedge anything
	f.b_bridge.mend()
	await _frames(70)
	await tp(Vector3(0, UP + 0.2, -30), W, 10)
	ok("on the middle of the bridge", ember.is_on_floor() and ember.global_position.y > 8.8)
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	await _frames(20)
	fresh()
	ok("beaten there, she wakes on something solid", ember.is_on_floor() and f.in_keep(ember.global_position), "%s" % ember.global_position)


func _top_of(s: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(s + Vector3(0, 4.0, 0), s - Vector3(0, 12, 0), 1)
	var h: Dictionary = ember.get_world_3d().direct_space_state.intersect_ray(q)
	return (h["position"] as Vector3).y if not h.is_empty() else s.y


func _floor_under(s: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(s + Vector3(0, 0.2, 0), s - Vector3(0, 12, 0), 1)
	q.exclude = [ember.get_rid()]
	var h: Dictionary = ember.get_world_3d().direct_space_state.intersect_ray(q)
	return (h["position"] as Vector3).y if not h.is_empty() else s.y


## Can she get a pace away from here in any direction, on foot, by a jump, or as ash?
func _is_stuck() -> bool:
	var home: Vector3 = ember.global_position
	for k in 8:
		rig.yaw = k * PI / 4.0
		await _frames(2)
		Input.action_press("move_forward")
		if k > 3:
			Input.action_press("jump")
		await _frames(26)
		Input.action_release("move_forward")
		Input.action_release("jump")
		await _frames(2)
		if f.flat_dist(ember.global_position, home) > 0.8:
			return false
	return true


# ---------------------------------------------------------------- what is kept

func _keep() -> void:
	# every key against every lock, at every stage
	var order: Array = [["k1", "l_kitchen"], ["k2", "l_drill"], ["k3", "l_gallery"], ["k4", "l_bell"], ["k5", "l_clock"]]
	var marks: Array = []
	for pair: Array in order:
		for m: String in pair:
			marks.append(m)
			await arrive(ALL, marks)
			keys_match("re-entered after " + m)
	# the weight shaft is open from the first hour: the guardroom's key must not go into the clock's lock
	await arrive(ALL, ["wicket", "shadows", "k1"])
	await tp(Vector3(-46.4, TOP + 0.1, -30), E)
	await press("interact")
	await _frames(125)
	GameState.clear_all_messages()
	ok("the clock's lock will not take the guardroom's key", not f.done("l_clock") and GameState.keys == 1 and not is_out(f.lock_clock), "keys %d" % GameState.keys)
	keys_match("after trying it")
	await arrive(ALL + ["keep_hand"], TO_DOOR + ["great_door"])
	ok("wicket up", not is_instance_valid(f.wicket) or f.wicket.is_queued_for_deletion())
	ok("shelf in order, locker open", f.things == BurntKeepWard.THINGS and f.chest_k1.taken)
	ok("cellar doors", is_out(f.door_under) and is_out(f.gaol_door) and is_out(f.drill_out) and is_out(f.door_deep) and is_out(f.lock_drill))
	ok("both hatches are open", absf(f.trap.rotation.x) > 1.0 and absf(f.vault_trap.rotation.x) > 1.0)
	ok("no quartermaster", f.quarter == null and f.quarter_state == 2)
	ok("the strongroom stair is whole, and nobody is holding it", f.b_vault.on and Broken.held == null)
	ok("the captain's door, the damper, the hearth, the beacon", is_out(f.door_solar) and f.hearth.lit and f.beacon.lit)
	ok("the drawbridge is down", absf(f._draw_body.rotation.z) < 0.01)
	ok("arms, hour and word stand", f.b_frame.on and f.b_bell.on and f.b_chairs[5].on and f.watch == 3 and f.tokens() == 3)
	ok("and none of them is her hold", Broken.held == null and f.b_frame.keeps and f.b_bell.keeps and f.b_chairs[5].keeps)
	ok("the three lamps burn, the great door is open", f._lamps[1][0].visible and is_out(f.great_door))
	ok("the rest is as broken as ever", not f.b_bridge.on and not f.b_stair1.on and not f.b_window.on and not f.b_clock.on)
	ok("nobody walks the roof", f.husk == null)
	await tp(Vector3(0, TOP + 0.1, -16), N)
	await _frames(10)
	ok("not even when she goes to look", f.husk == null)
	await arrive(ALL, TO_WARD + ["k3", "deep", "l_gallery", "k4", "l_bell", "round"])
	ok("a key left lying in the ward is still lying there", f.key5_it != null and f.key5_it.enabled)
	keys_match("with key 5 on the floor")
	await tp(f._wreck.global_position + Vector3(0.6, 0.1, 1.4), N)
	await press("interact")
	ok("and can be picked up", GameState.keys == 1)
	# leaving with something held
	f.b_bridge.mend()
	await _frames(70)
	await enter_again()
	ok("leaving lets go of what she held", Broken.held == null and not f.b_bridge.on)
	# debug
	GameState.flags.erase("keep_done")
	f.debug_complete()
	ok("debug_complete", GameState.flag("keep_done") and GameState.flag("keep_boss") and GameState.has_item("rekindle"))
	ok("spawn and respawn", (f.spawn_for("") as Array).size() == 2 and (f.respawn_point() as Array).size() == 2)


# ---------------------------------------------------------------- the fights, for the camera

func _action_shots(args: PackedStringArray) -> void:
	await arrive(ALL, TO_WARD.slice(0, 9))
	quiet()
	await tp(Vector3(10.5, LOW + 0.1, -54.0), W + 0.2, 20)
	await _frames(20)
	fresh()
	await _snap("50_quartermaster", args)
	var q: BurntKeepQuartermaster = f.quarter
	for i in 600:
		GameState.clear_all_messages()
		ember._invuln = 0.4
		await get_tree().physics_frame
		if q._next == 3 and q._plates[2].mode == "fly":
			break
	await _frames(6)
	ember._invuln = 0.0
	await _snap("51_quartermaster_throws", args)
	for i in 900:
		GameState.clear_all_messages()
		ember._invuln = 0.4
		await get_tree().physics_frame
		if q.state == "bare":
			break
	await tp(q.global_position + Vector3(2.4, 0.1, 2.4), 0.25, 12)
	ember._invuln = 0.0
	await _snap("52_quartermaster_bare", args)
	await arrive(ALL + ["keep_hand"], TO_WARD + ["k3", "l_gallery", "k4", "l_bell", "solar", "damper"])
	quiet()
	await tp(polar(97.0, 15.0), W - 0.5, 20)
	f.husk.position = f.husk.path[1]
	f.husk._i = 1
	await mend(f.b_span)
	fresh()
	for i in 500:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if f.husk.on_bridge and f.husk.global_position.distance_to(f.b_span.global_position) < 1.2:
			break
	await tp(polar(103.0, 14.6), W - 0.65, 4)
	rig.pitch = -0.1
	await _frames(4)
	await _snap("53_the_round", args)
	f.b_span.crumble()
	await _frames(24)
	GameState.clear_all_messages()
	await _snap("54_the_round_falls", args)
	await arrive(ALL + ["keep_hand"], TO_DOOR + ["great_door"])
	quiet()
	await _start_captain()
	var b: BurntKeepCaptain = f.boss
	await tp(Vector3(3.6, 0.1, -57.4), N + 0.3, 2)
	await mend(f.b_arch)
	for i in 900:
		await _fight_frame()
		if b.global_position.z < -67.5 and b.global_position.z > -70.0 and b.rotation.y > -1.0 and b.rotation.y < 1.0:
			break
	await tp(Vector3(3.4, 0.1, -59.4), N - 0.02, 3)
	rig.pitch = -0.02
	ember._invuln = 0.0
	await _frames(2)
	await _snap("55_captain_arch", args)
	for i in 900:
		await _fight_frame()
		if absf(b.global_position.z - BurntKeep.COURT.z) < 0.4:
			break
	f.b_arch.crumble()
	await _frames(14)
	GameState.clear_all_messages()
	await _snap("56_captain_down", args)
	await _frames(60)
	await tp(b.global_position + Vector3(2.6, 0.1, 2.6), 0.2, 6)
	GameState.clear_all_messages()
	await _snap("57_captain_open", args)
	await _beat_on(b)
	for i in 500:
		await _fight_frame()
		if b.stage == 2 and b.state == "sweep_up":
			break
	await tp(b.global_position + Vector3(2.4, 0.1, 3.6), 0.12, 3)
	await _snap("58_captain_shield", args)
	b.stage = 3
	b.hp = 6
	b._go_cage()
	for i in 300:
		await _fight_frame()
		if b.state == "cage":
			break
	await _frames(40)
	await tp(Vector3(2.6, 0.1, -66.4), N - 0.05, 8)
	rig.pitch = -0.08
	await _snap("59_captain_cage", args)
	b._in = 1.0
	b.hp = 1
	b._dealt = 0
	b._hurt = 0.0
	b.take_hit(ember, 1)
	await _frames(70)
	GameState.clear_all_messages()
	await tp(b.global_position + Vector3(1.9, 0.1, 2.4), 0.12, 10)
	await _snap("60_captain_kneels", args)
