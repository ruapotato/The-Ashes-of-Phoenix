extends Node
## The Heartwood, room by room: the critical path, every riddle right and wrong, what is kept, keys against
## locks, defeats in sealed fights, and the egg mislaid at bad moments. Prints PASS / FAIL.
##
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_heartwood.tscn -- play <part> [<part>...]
##   parts: before (galleries, roots, the egg)   works (sapworks)   boughs   boss   keep (what survives)
##   (none named: all of them, one after another; they can also be run side by side)
##   ./godot --disable-vsync --path . res://tools/test_heartwood.tscn -- play shots [only=<name>]
##   renders screens/heartwood_NN_name.png (needs a window)

const N := 0.0             # rig yaw that makes "forward" north / west / south / east
const W := PI / 2.0
const S := PI
const E := -PI / 2.0

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: Heartwood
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
		var parts: Dictionary = {"before": _before, "works": _works, "boughs": _boughs, "boss": _boss, "keep": _keep}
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


## Puts her in the Heartwood, whether or not main.gd knows the way yet.
func arrive(items: Array = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform"], marks: Array = []) -> void:
	GameState.new_game()
	for id: String in items:
		GameState.items[id] = true
	var rec: Dictionary = {}
	for m: String in marks:
		rec[m] = true
	GameState.flags["dng_heartwood"] = rec
	GameState.max_hearts = 6
	GameState.heal_full()
	await enter_again()


func enter_again() -> void:
	GameState.clear_all_messages()
	if main.area != null:
		main.area.queue_free()
		main.area = null
		await get_tree().process_frame
		await get_tree().process_frame
	f = Heartwood.new()
	f.name = "Area"
	main.area = f
	main.area_name = "heartwood"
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


# ---------------------------------------------------------------- pictures

const EVERYTHING: Array = ["plug", "nursery", "k1", "choir", "walk_door", "k2", "beetle", "egg", "tap1", "lamps", "k3", "weigh_door", "k4", "years", "tap2", "shelves", "hollow", "tap3", "two", "loft_door", "store", "l_choir", "l_stair", "l_sluice", "l_years", "l_whistle", "k5", "peg", "great_door"]


func _shots(args: PackedStringArray) -> void:
	var only := ""
	for a in args:
		if a.begins_with("only="):
			only = a.substr(5)
	# name, where she stands, which way the camera looks, pitch
	var list: Array = [
		["01_threshold", Vector3(0, 0.1, -3.2), N, -0.2], ["02_shaft", Vector3(0, 0.1, -19.6), N, -0.15], ["03_shaft_down", Vector3(-6.2, 0.1, -24.4), N - 0.9, -0.75],
		["04_shaft_up", Vector3(-2.0, 0.1, -21.2), N, 0.45], ["05_nursery", Vector3(-26.0, 0.1, -32.5), S + 0.3, -0.2], ["06_forester", Vector3(-4.6, 0.1, -48.6), N + 0.5, -0.25],
		["07_choir", Vector3(21.8, 0.1, -30.6), E, -0.15], ["08_walk", Vector3(28.4, 0.1, -49.0), W, -0.12], ["09_walk_west", Vector3(21.6, 3.4, -52.0), W, -0.3],
		["10_pool", Vector3(-3.4, -8.9, -21.4), N, -0.2], ["11_pool_lift", Vector3(6.4, -8.9, -39.4), S + 0.35, 0.15], ["12_sluice", Vector3(1.2, -8.9, -54.2), N, -0.5], ["13_amber", Vector3(-20.6, -8.9, -59.0), W + 0.05, -0.25],
		["14_weigh", Vector3(-51.3, -8.9, -57.4), W, -0.2], ["15_years", Vector3(-25.0, -8.9, -39.6), S, -0.6], ["16_store", Vector3(20.0, -8.9, -32.0), E, -0.25],
		["17_stair", Vector3(0, -8.9, -13.2), S, -0.35], ["18_blind", Vector3(-14.0, -20.9, -5.5), W, -0.15], ["19_cistern", Vector3(-28, -20.9, -21.6), N, -0.35], ["20_court", Vector3(-12.0, -20.9, -32), E, -0.2],
		["21_first_nest", Vector3(0, -20.9, -51.6), N, -0.2], ["22_taproot", Vector3(13.6, -20.9, -57.5), E, -0.15], ["23_lampcell", Vector3(-24.0, -20.9, -59.0), W - 0.5, -0.3],
		["24_high_ring", Vector3(8.4, 9.1, -36.0), S + 0.4, -0.35], ["25_windgate", Vector3(17.0, 9.1, -30), E, -0.15], ["26_hanging", Vector3(36.6, 9.1, -30), E, -0.12], ["27_hanging_far", Vector3(60.0, 10.0, -32.6), N + 0.5, -0.2],
		["28_perch", Vector3(52.0, 5.1, -55.2), N, -0.12], ["29_whistle", Vector3(-22.0, 9.1, -31.0), N + 0.2, -0.2], ["30_two_nests", Vector3(-20.6, 9.1, -54.4), N + 0.7, -0.4], ["31_pit", Vector3(-33.0, 5.1, -56.8), W, -0.1],
		["32_loft", Vector3(1.0, 9.1, -58.2), N, 0.0], ["33_loft_landing", Vector3(0, 18.1, -58.4), N, -0.4], ["34_crown_stair", Vector3(0, 18.1, -53.2), S, -0.12], ["35_great_nest", Vector3(0, 18.1, -41.4), S, 0.0], ["36_empty", Vector3(0, 18.1, -3.6), S, -0.12]]
	var marks: Array = EVERYTHING.duplicate()
	await arrive(["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg"], marks)
	f.gates = [true, true, true]
	f._flow()
	for s in f.saps:
		s.y = s.on_y if s.wet else s.off_y
		f._show_sap(s)
	for pk: Dictionary in f._packs:
		pk["done"] = true
	for s: Dictionary in f._says:
		s["done"] = true
	for e: Array in list:
		if only != "" and not str(e[0]).contains(only):
			continue
		f.boss_state = 2
		rig.pitch = e[3]
		await tp(e[1], e[2], 24)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screens/heartwood_%s.png" % e[0])
		print("saved heartwood_%s.png   fps %d  room %s" % [e[0], Engine.get_frames_per_second(), f.here])


func _snap(name_: String, args: PackedStringArray) -> void:
	for a in args:
		if a.begins_with("only=") and not name_.contains(a.substr(5)):
			return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/heartwood_%s.png" % name_)
	print("saved heartwood_%s.png" % name_)


## The things that move: the lift with the egg in it, the two great fights, the packs.
func _action_shots(args: PackedStringArray) -> void:
	await arrive(ALL, TO_BOUGHS)
	quiet()
	await sluices(false, null, true)
	await lay(Vector3(Heartwood.BOWL.x, -8.8, Heartwood.BOWL.y), W)
	rig.pitch = -0.05
	await tp(Vector3(-4.5, 0.1, -21.8), N - 0.75, 200)
	await _snap("40_lift", args)
	await press("egg", 45)
	rig.pitch = -0.2
	await tp(Vector3(-23.6, -8.9, -59.4), W, 10)
	await lay(Vector3(-25.4, -9, -54.0), S)
	await tp(Vector3(-23.8, -8.9, -57.8), W + 0.5, 60)
	await _snap("41_stream", args)
	await press("egg", 45)
	await arrive(ALL, ["plug", "nursery", "k1", "choir", "l_choir", "k2", "walk_door", "l_stair"])
	quiet()
	await tp(Vector3(-6.0, -20.9, -26.4), E - 0.55, 10)
	f.beetle_state = 1
	f.beetle = HeartwoodBeetle.new()
	f.beetle.arena = Vector3(0, -21, -32)
	f.beetle.position = Vector3(-1.5, -20.9, -31.0)
	f.add_child(f.beetle)
	f.beetle.rotation.y = -1.9
	await _frames(50)
	await _snap("42_deathwatch", args)
	ember._invuln = 99.0
	for i in 500:
		await get_tree().physics_frame
		if f.beetle.state == "run":
			ember.global_position = Vector3(-6.4, -20.95, -27.0)
			ember._invuln = 9.0
		if f.beetle.state == "stuck" and f.beetle._timer < 3.0:
			break
	ember._invuln = 0.0
	await tp(f.beetle.global_position + Vector3(2.6, 0, 4.2), atan2(2.6, 4.2), 8)
	await _snap("43_deathwatch_stuck", args)
	f.beetle.state = "flipped"
	f.beetle._timer = 4.0
	await _frames(50)
	await _snap("44_deathwatch_flipped", args)
	await arrive(ALL, TO_CROWN)
	quiet()
	f.boss_state = 1
	var b: HeartwoodBroodless = f.boss
	rig.pitch = -0.08
	await tp(Vector3(0, 18.1, -40.6), S, 30)
	await _snap("45_broodless_asleep", args)
	b.wake()
	await _frames(70)
	await _snap("46_broodless", args)
	b.state = "peck_up"
	b._timer = 0.95
	await _frames(32)
	await _snap("47_broodless_peck", args)
	await _frames(120)
	b._wary = 0.0
	b.state = "idle"
	b._timer = 3.0
	await lay(Vector3(2.0, 18.0, -35.0), S)
	await tp(Vector3(-2.0, 18.1, -37.5), S - 0.1, 5)
	for i in 300:
		GameState.clear_all_messages()
		ember._invuln = 0.5
		await get_tree().physics_frame
		if b.state == "fed" and b._timer < 7.0:
			break
	ember._invuln = 0.0
	await _frames(4)
	await _snap("48_broodless_fed", args)
	await hatch()
	GameState.clear_all_messages()
	ember._invuln = 0.0
	await _frames(20)
	await _snap("49_broodless_open", args)
	b.stage = 2
	b.state = "idle"
	b._timer = 2.0
	b._wary = 20.0
	await tp(Vector3(5.0, 18.1, -36.1), S + 0.3, 40)
	await _snap("50_broodless_afoot", args)
	b.stage = 3
	b.state = "idle"
	b._timer = 60.0
	rig.pitch = 0.12
	await tp(Vector3(0, 18.1, -40.6), S, 130)
	for i in 400:
		await get_tree().physics_frame
		if b.global_position.z > -27.0 and absf(b.global_position.x) < 4.0:
			break
	await _snap("51_broodless_aloft", args)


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


## Burns up to the egg with the real button.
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


func kill_all() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e is HeartwoodBroodless and not e is HeartwoodBeetle:
			e.queue_free()
	await _frames(2)


func quiet() -> void:
	for pk: Dictionary in f._packs:
		pk["done"] = true
	for s: Dictionary in f._says:
		s["done"] = true
	await kill_all()


func inter(node: Node) -> Interactable:
	for c in node.get_children():
		if c is Interactable:
			return c
	return null


func by_prompt(prompt: String) -> Interactable:
	# the nearest of that name: several rooms have a bar to lift
	var best: Interactable = null
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it.prompt == prompt and f.is_ancestor_of(it) and (best == null or it.global_position.distance_to(ember.global_position) < best.global_position.distance_to(ember.global_position)):
			best = it
	return best


func unlock(label: String, d: StaticBody3D) -> void:
	var k: int = GameState.keys
	await use(inter(d), 120)
	ok(label, f.is_open(d) and GameState.keys == k - 1, "keys %d -> %d" % [k, GameState.keys])


## Every lock still shut must have its key somewhere still to be had, or in her hand.
func sums(where: String) -> void:
	ok("%s: keys to come + keys in hand = locks still shut" % where, f.keys_left() + GameState.keys == f.locks_left(), "%d + %d, %d" % [f.keys_left(), GameState.keys, f.locks_left()])


# ---------------------------------------------------------------- 1. galleries, roots, the egg

func _before() -> void:
	await arrive()
	ok("she arrives on her feet at the threshold", f.here == "threshold" and ember.is_on_floor(), str(ember.global_position))
	ok("30 rooms (and the storeys of the tall ones) on five levels", f.room_list.size() >= 30, "%d chambers" % f.room_list.size())
	ok("five locks, five keys", f.locks_left() == 5 and f.keys_left() == 5, "%d locks, %d keys" % [f.locks_left(), f.keys_left()])
	quiet()
	await tp(Vector3(0, 0.1, -9.0), N)
	await go(N, 90)
	ok("the dead nests stop her", ember.global_position.z > -12.8, "z %.1f" % ember.global_position.z)
	await tp(Vector3(0, 0.1, -8.0), N)
	await press("flare")
	await _frames(110)
	ok("one bolt of fire clears them", f.done("plug"))
	await go(N, 240, func() -> bool: return ember.global_position.z < -20.0)
	ok("she walks through into the shaft", ember.global_position.z < -19.5 and f.here == "ring", str(ember.global_position))
	# the hole is safe, and has a way back
	await tp(Vector3(0, 0.1, -24.0), N)
	await go(N, 200, func() -> bool: return ember.is_on_floor() and ember.global_position.y < -6.0)
	ok("falling down the shaft lands her on the floor of the works, unhurt", ember.global_position.y < -8.0 and GameState.hearts == GameState.max_hearts, str(ember.global_position))
	await climb(Vector2(0, -30), 6.3, deg_to_rad(-80), deg_to_rad(-384), 0.0, -9.0)
	ok("the winding root brings her back up to the gallery", ember.global_position.y > -0.3, str(ember.global_position))
	await use(inter(f._knot))
	ok("two of the ways out of the pool are clenched knots", is_instance_valid(f._knot) and is_instance_valid(f._knot_south))
	fresh()

	# ---- the nursery
	await tp(Vector3(-28, 0.1, -32), S)
	var t: String = await use(f.nursery_its[Heartwood.CUCKOO])
	ok("nursery: a mother speaks before she can be judged", t == Heartwood.MOTHERS[Heartwood.CUCKOO] and not f._turned_out)
	fresh()
	await use(f.nursery_its[Heartwood.CUCKOO])
	ok("nursery: the right egg cannot be turned out before all five are heard", not f._turned_out)
	fresh()
	for i in 5:
		await use(f.nursery_its[i])
		fresh()
	# the logic itself: exactly one place for the stranger's egg fits what is said
	var fits: Array[int] = []
	for c in range(1, 6):
		var said: Array[bool] = [c != 1 and c != 5, absi(c - 2) == 1, c > 3, c != 4 and c != 1, c < 5]
		var good := true
		for i in 5:
			good = good and (said[i] == (i + 1 != c))
		if good:
			fits.append(c)
	ok("nursery: the five statements allow exactly one answer, the third nest", fits == [3], str(fits))
	await use(f.nursery_its[0])
	ok("nursery: turning out the wrong egg costs a scolding and two moths, and starts the hearing again", not f._turned_out and f.foes.has("nursery") and f._heard.is_empty())
	fresh()
	await kill_all()
	for i in 5:
		await use(f.nursery_its[i])
		fresh()
	await use(f.nursery_its[2])
	ok("nursery: the third egg is the stranger's; a chest comes up", f._turned_out and f.chest_k1 != null)
	fresh()
	f.chest_k1.open()
	ok("KEY 1", GameState.keys == 1)
	fresh()
	sums("after key 1")

	# ---- the forester's room
	await tp(Vector3(-5, 0.1, -40.6), N)
	await go(N, 80)
	ok("bars keep her out of the forester's room in the flesh", ember.global_position.z > -44.5, "z %.1f" % ember.global_position.z)
	await tp(Vector3(-5, 0.1, -41.2), N)
	await go(N, 110, Callable(), true)
	ok("ash goes through", ember.global_position.z < -45.0, "z %.1f" % ember.global_position.z)
	ok("the day-book can be read, and says when the door was grown", by_prompt("Read the day-book") != null and Heartwood.T_DIARY.contains("summer after that I grew the tree a door"))

	# ---- the choir
	await unlock("LOCK 1, the choir", f.lock_choir)
	await tp(Vector3(24, 0.1, -30), E)
	await use(f.chick_it)
	for i in 220:
		await get_tree().physics_frame
	f.birds[4].take_hit(ember, 1)
	await _frames(5)
	ok("choir: a wrong note is sour, and the song must be wound again", f.verse == 0 and f._choir_fails == 1 and f._want.is_empty())
	await kill_all()
	for v in 3:
		fresh()
		await use(f.chick_it)
		await _frames(60 + 40 * (Heartwood.SONGS[v] as Array).size() + 60)
		if v == 2:
			f.birds[Heartwood.SONGS[2][0]].take_hit(ember, 1)
			await _frames(3)
			ok("choir: the third song sung back the way he sang it is wrong", f.verse == 2 and f._choir_fails == 2)
			fresh()
			await kill_all()
			await use(f.chick_it)
			await _frames(340)
		for n: int in Heartwood.SONGS[v]:
			f.birds[4 - n if v == 2 else n].take_hit(ember, 1)
			await _frames(28)
	await _frames(60)
	ok("choir: two songs echoed and the third answered upside down open the north door", f.done("choir") and f.is_open(f.door_choir))
	fresh()

	# ---- the feather walk
	await tp(Vector3(29.6, 0.3, -51.6), W)
	await go(W, 200, func() -> bool: return ember.global_position.x < 21.6)
	ok("feather walk: the root ramp can be walked", ember.global_position.y > 2.9, str(ember.global_position))
	rig.yaw = W
	Input.action_press("move_forward")
	for i in 60:
		await get_tree().physics_frame
		if ember.global_position.x < 21.0:
			break
	Input.action_press("jump")
	await _frames(6)
	for i in 240:
		await get_tree().physics_frame
		if ember.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	ok("feather walk: a glide from the root's end lands on the high perch", ember.global_position.y > 1.6 and ember.global_position.x < 12.5, str(ember.global_position))
	await tp(Vector3(14, 0.1, -50), W)
	await go(W, 100)
	ok("feather walk: the perch cannot be jumped up to", ember.global_position.y < 1.0)
	f.chest_k2.open()
	ok("KEY 2", GameState.keys == 1)
	fresh()
	sums("after key 2")
	await use(by_prompt("Lift the bar on the door"), 70)
	ok("the walk opens back onto the shaft", f.done("walk_door") and f.is_open(f.door_walk))

	# ---- down to the roots
	await unlock("LOCK 2, the root stair", f.lock_stair)
	await tp(Vector3(0, -8.9, -15.0), S)
	await go(S, 60, func() -> bool: return ember.global_position.z > -11.8)
	await climb(Vector2(0, -5.5), 7.1, -1.3, 2.5, Heartwood.LOW, -9.0)
	ok("the root stair winds down to the bottom", ember.global_position.y < -20.5, str(ember.global_position))
	await tp(Vector3(-14.0, -20.9, -5.5), W)
	ok("a shield-walk is quieter than a hark can hear", EmberPlayer.SPEED * 0.35 < FoeHark.QUIET)
	var h := FoeHark.new()
	h.position = Vector3(-22, -20.9, -5.5)
	f.add_child(h)
	Input.action_press("block")
	await go(W, 60)
	ok("...and she can creep up on one", h.state == "idle" or h.state == "listen" or ember.global_position.distance_to(h.global_position) < 6.0, h.state)
	Input.action_release("block")
	h.queue_free()

	# ---- the deathwatch
	await _fight_beetle()
	await use(f.chest_egg._inter)
	ok("THE PHOENIX EGG, from the chest in the first nest", GameState.has_item("egg") and f.done("egg"))
	fresh()
	# ---- teach one: hold a plate from afar
	await tp(Vector3(6.0, -20.9, -57.5), E)
	await go(E, 60)
	ok("first nest: the east door is shut", ember.global_position.x < 10.0, "x %.1f" % ember.global_position.x)
	await tp(f.nest_plate.global_position + Vector3(0, 0.1, 0), N)
	ok("first nest: boots do not work the plate", not f.nest_plate.down)
	await lay(f.nest_plate.global_position)
	await _frames(60)
	ok("first nest: the egg does, and the door opens", f.nest_plate.down and f.is_open(f.door_nest))
	await tp(Vector3(5.0, -20.9, -57.5), E)
	await go(E, 260, func() -> bool: return ember.global_position.x > 18.0)
	ok("she walks through while it lies there", ember.global_position.x > 17.0, "x %.1f" % ember.global_position.x)
	await press("egg", 45)
	await _frames(70)
	ok("(called home, the egg lets the door shut behind her)", egg() == null and not f.is_open(f.door_nest))
	await use(f.tap1_it, 90)
	ok("TAP 1: the sap runs, the knot lets go, the door stays open for good", f.done("tap1") and f.is_open(f.door_nest) and f.pool("cis_pool").wet and f.pool("pool").wet)
	fresh()
	await _frames(120)
	ok("...and the knot in the shaft has gone", not is_instance_valid(f._knot))
	# ---- teach two: down the sap, under a wall, and hatch among cold lamps
	ok("the lamp cell cannot be walked into", not f.is_open(f.door_cell) and f.chest_k3 == null)
	await lay(Vector3(-30, -21, -28.0), N)
	await tp(Vector3(-22, -20.9, -32), N)
	var was := 0.0
	for i in 1500:
		await get_tree().physics_frame
		if egg() == null:
			break
		was = egg().global_position.z
		if was < -52.5:
			break
	ok("the sap carries the egg out of the cistern, under the wall, into the cell", egg() != null and was < -52.0, "z %.1f" % was)
	await _frames(60)
	await hatch()
	ok("she hatches in the dark, and her fire wakes all four lamps", ember.global_position.z < -50.0 and f.done("lamps"), str(ember.global_position))
	ok("the cell opens from within, and there is a chest", f.chest_k3 != null)
	fresh()
	await _frames(70)
	ok("...the door stands open", f.is_open(f.door_cell))
	f.chest_k3.open()
	ok("KEY 3", GameState.keys == 1)
	fresh()
	sums("after key 3")


## Walks a winding way by holding "forward" and turning the camera, keeping to a radius.
func climb(c: Vector2, rad: float, a0: float, a1: float, y_end: float, y0: float) -> void:
	await tp(Vector3(c.x + cos(a0) * rad, y0 + 0.1, c.y + sin(a0) * rad), N, 5)
	var sgn: float = signf(a1 - a0)
	var a: float = a0
	Input.action_press("move_forward")
	for i in 1200:
		GameState.clear_all_messages()
		var p: Vector3 = ember.global_position
		var now: float = atan2(p.z - c.y, p.x - c.x)
		a += angle_difference(a, now)
		var aim_a: float = a + sgn * 0.28
		var to := Vector2(c.x + cos(aim_a) * rad - p.x, c.y + sin(aim_a) * rad - p.z)
		rig.yaw = atan2(-to.x, -to.y)
		await get_tree().physics_frame
		if (a - a1) * sgn > 0.0 and absf(p.y - y_end) < 0.4:
			break
	Input.action_release("move_forward")
	await _frames(6)


func _fight_beetle() -> void:
	await tp(Vector3(-19.0, -20.9, -32), E)
	quiet()
	await go(E, 90, func() -> bool: return ember.global_position.x > -9.6)
	await _frames(10)
	ember.global_position = Vector3(-8.5, -20.9, -32)
	await _frames(12)
	fresh()
	await _frames(80)
	ok("the court seals, and the Deathwatch is there", f.beetle_state == 1 and is_instance_valid(f.beetle) and not f.is_open(f._court_in))
	var b: HeartwoodBeetle = f.beetle
	var hp0: int = b.hp
	b.take_hit(ember, 1)
	ok("its shell turns a blade", b.hp == hp0)
	# a defeat in the sealed room
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, b.global_position)
	await _frames(20)
	fresh()
	await _frames(60)
	ok("beaten, she rises outside, the door is open again and the fight starts afresh", not f.R("court").has(ember.global_position) and f.beetle_state == 0 and f.is_open(f._court_in), str(ember.global_position))
	await tp(Vector3(-8.5, -20.9, -32), E, 12)
	fresh()
	await _frames(60)
	b = f.beetle
	var saw_stuck := false
	var saw_flip := false
	for i in 9000:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if not is_instance_valid(b) or b.state == "dead":
			break
		GameState.heal_full()
		var p: Vector3 = ember.global_position
		if b.state == "knock" or b.state == "wait":
			# stand between it and a wall
			ember.global_position = Vector3(11.6, p.y, -32) if b.global_position.x < 0.0 else Vector3(-11.6, p.y, -32)
		elif b.state == "run":
			ember.global_position = Vector3(p.x, p.y, -25.0)
			ember._invuln = 0.5
		elif b.state == "knock_under":
			ember.global_position = Vector3(p.x, p.y, -25.0)
			ember._invuln = 0.5
		elif b.open_():
			saw_stuck = saw_stuck or b.state == "stuck"
			saw_flip = saw_flip or b.state == "flipped"
			b.take_hit(ember, 1)
	ok("it sticks fast at the end of a run, and comes up on its back from under the floor", saw_stuck and saw_flip)
	ok("THE DEATHWATCH is beaten, and three doors stand open", f.beetle_state == 2 and f.done("beetle"))
	fresh()
	await _frames(80)
	ok("...north, south and west", f.is_open(f._court_in) and f.is_open(f._court_out) and f.is_open(f._court_south))


# ---------------------------------------------------------------- 2. the sapworks

const TO_WORKS: Array = ["plug", "nursery", "k1", "choir", "walk_door", "k2", "beetle", "egg", "tap1", "lamps", "k3", "l_choir", "l_stair"]
const ALL: Array = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg"]


## Works the sluice levers (by their own prompts) until the gates stand as asked. Returns how many pulls.
func sluices(heart: bool, west: Variant, east: Variant) -> int:
	for tries in 8:
		for i in 3:
			if (tries >> i) & 1:
				await use(f.lever_its[i])
		if f.gates[0] == heart and (west == null or f.gates[1] == west) and (east == null or f.gates[2] == east):
			fresh()
			await _frames(200)
			return tries
		for i in 3:
			if (tries >> i) & 1:
				await use(f.lever_its[i])
	return -1


func _works() -> void:
	Heartwood.weigh_seed = 4
	await arrive(ALL, TO_WORKS)
	quiet()
	ok("kept: one key in hand, as she left", GameState.keys == 1, str(GameState.keys))
	sums("on the way in")
	await _frames(30)
	ok("the pool is full", f.pool("pool").y > -9.3)
	await unlock("LOCK 3, the sluice room", f.lock_sluice)
	# ---- the sluices
	ok("sluices: as found, the sap runs east and down a drain", f.pool("s_ed").wet and not f.pool("s_e2").wet and not f.pool("s_w4").wet)
	await use(f.lever_its[0])
	ok("sluices: OAK turns the heart gate and the west gate", f.gates == [true, false, false], str(f.gates))
	await use(f.lever_its[0])
	await use(f.lever_its[1])
	ok("sluices: ASH turns the west gate and the east gate", f.gates == [false, false, true], str(f.gates))
	await use(f.lever_its[1])
	var reach: Dictionary = {}
	for m in 8:
		var g: Array[bool] = [false, true, false]
		if m & 1:
			g[0] = not g[0]
			g[1] = not g[1]
		if m & 2:
			g[1] = not g[1]
			g[2] = not g[2]
		if m & 4:
			g[2] = not g[2]
		reach[str(g)] = true
	ok("sluices: every setting can be reached (no dead end)", reach.size() == 8)
	var n: int = await sluices(true, true, null)
	ok("sluices: set to feed the weigh room", n >= 0 and f.pool("w_basin").wet, str(f.gates))
	await _frames(120)
	# ---- the amber hall: the egg goes down the stream past a grating she must hold up
	await tp(Vector3(-24, -8.9, -58), W)
	await lay(Vector3(-4.6, -9, -55.0), W)
	await tp(Vector3(-26, -8.9, -58), W)
	for i in 1300:
		await get_tree().physics_frame
		if egg() == null or egg().global_position.x < -29.3:
			break
	await _frames(200)
	ok("the stream takes the egg out of the sluice room, under the wall, as far as the grating", egg() != null and egg().global_position.x < -28.5 and egg().global_position.x > -30.2, "x %.1f" % (egg().global_position.x if egg() else 0.0))
	await tp(f.grille_plate.global_position + Vector3(0, 0.1, 0), S)
	for i in 1300:
		await get_tree().physics_frame
		if egg() == null or egg().global_position.x < -51.5:
			break
	ok("standing in the nest by the wall lifts it, and the egg goes on into the weigh room", egg() != null and egg().global_position.x < -50.5, "x %.1f" % (egg().global_position.x if egg() else 0.0))
	await hatch()
	ok("...and she hatches there", f.here == "weigh", str(ember.global_position))
	# ---- the beam
	quiet()
	for i in 4:
		await use(f.egg_its[i])                       # 1-4 west
	for i in range(4, 8):
		await use(f.egg_its[i])
		await use(f.egg_its[i])                       # 5-8 east
	var said: String = await use(f.beam_it)
	ok("beam: the pan with the ash egg in it is the lighter", said.contains("east pan is the lighter"), said.left(70))
	fresh()
	await use(f.knock_it)
	ok("beam: the knocker will not judge a crowd", not f.weighed)
	fresh()
	for i in 9:
		while f.egg_at[i] != 0:
			await use(f.egg_its[i])
	await use(f.egg_its[0])
	await use(f.knock_it)
	ok("beam: an honest egg rings, and they are shuffled", not f.weighed and f.swings == 0 and f.foes.has("weigh"))
	fresh()
	await kill_all()
	for i in 3:
		await use(f.egg_its[0])
		await use(f.beam_it)
		fresh()
		while f.egg_at[0] != 0:
			await use(f.egg_its[0])
	await use(f.egg_its[0])
	var before_: int = f.false_egg
	await use(f.beam_it)
	ok("beam: after three swings it rests, and the eggs move", f.swings == 0 and f.false_egg != before_)
	fresh()
	# solved as a player can solve it, in two weighings, whichever egg it is
	var solved := 0
	for k in 9:
		f.false_egg = k
		f.swings = 0
		if await _find_false() == k:
			solved += 1
	ok("beam: threes against threes finds any of the nine in two swings", solved == 9, "%d of 9" % solved)
	f.swings = 0
	var it: int = await _find_false()
	for i in 9:
		while f.egg_at[i] != 0:
			await use(f.egg_its[i])
	await use(f.egg_its[it])
	await use(f.knock_it)
	ok("beam: the ash egg alone in the west pan goes to powder. KEY 4", f.weighed and GameState.keys == 1 and f.done("k4"))
	fresh()
	sums("after key 4")
	await use(by_prompt("Lift the bar on the door"), 70)
	ok("the bar is on this side: she can always walk out of the weigh room", f.is_open(f.door_weigh))
	# ---- the year room
	await unlock("LOCK 4, the year room", f.lock_years)
	await tp(Vector3(-25, -8.9, -39.0), S)
	quiet()
	var place := func(y: float) -> Vector3: return Vector3(-26, -8.97, -30.5 - (y - 0.5) * Heartwood.YEAR_W)
	await lay(place.call(5.0), S)
	await tp(Vector3(-25, -8.9, -38.6), S, 5)
	await _frames(70)
	ok("years: the wrong ring is refused", f.year_step == 0 and f.foes.has("years"))
	fresh()
	await kill_all()
	for k in 3:
		await lay(place.call(float(Heartwood.YEARS_ASKED[k])), S)
		await tp(Vector3(-25, -8.9, -38.9), S, 5)
		await _frames(70)
		GameState.clear_all_messages()
		ok("years: year %d is taken" % Heartwood.YEARS_ASKED[k], f.year_step == k + 1, "step %d" % f.year_step)
	ok("years: a tap comes up out of the wood", f.done("years") and f.tap2_it.enabled)
	await use(f.tap2_it, 80)
	ok("TAP 2; and the year room opens on the pool", f.done("tap2") and f.is_open(f.door_years_foot))
	fresh()
	# ---- the lift
	await press("egg", 45)
	await _lift_up("lift")
	ok("the lift: she is born on the high ring, eighteen metres up", ember.global_position.y > 8.8 and f.here == "upper", str(ember.global_position))
	await use(f.cock_it, 220)
	ok("the shelves come out", f.done("shelves") and f.shelves_up)
	await tp(Vector3(0, 0.1, -30), N, 5)
	ember.global_position = Vector3(9.0, 0.3, -30.0)
	await climb(Vector2(0, -30), 8.8, deg_to_rad(-2), deg_to_rad(278), 9.0, 0.2)
	ok("...and can be walked, all the way from the gallery to the high ring", ember.global_position.y > 8.6, str(ember.global_position))
	# ---- the store
	fresh()
	var gate: Vector3 = f.door_store.global_position
	await tp(gate + Vector3(-1.6, -1.7, 0), E)
	Input.action_press("move_forward")
	await _frames(50)
	ok("the store's bars stop her boots", ember.global_position.x < gate.x, str(ember.global_position))
	Input.action_press("ash")
	await _frames(3)
	Input.action_release("ash")
	await _frames(100)
	Input.action_release("move_forward")
	await _frames(20)
	ok("the store: she goes in between its bars as smoke", ember.global_position.x > gate.x + 0.3, str(ember.global_position))
	await use(f.store_it, 80)
	ok("...and it opens from inside", f.done("store") and f.is_open(f.door_store))
	fresh()


## Three eggs against three, then one against one.
func _find_false() -> int:
	for i in 9:
		while f.egg_at[i] != (1 if i < 3 else (2 if i < 6 else 0)):
			f._carry(i)
	f._swing()
	var three: int = _lighter() * 3
	fresh()
	for i in 9:
		var want: int = 1 if i == three else (2 if i == three + 1 else 0)
		while f.egg_at[i] != want:
			f._carry(i)
	f._swing()
	var one: int = three + _lighter()
	fresh()
	await _frames(1)
	return one


func _lighter() -> int:
	var t: String = GameState.message_text
	if t.contains("The west pan is the lighter"):
		return 0
	return 1 if t.contains("The east pan is the lighter") else 2


func _lift_up(label: String) -> void:
	if f.lift_ready():
		await sluices(true, null, null)
	await lay(Vector3(Heartwood.BOWL.x, -8.8, Heartwood.BOWL.y), W)
	await tp(Vector3(8.5, -8.9, -38), N)
	await _frames(120)
	ok("%s: with the sluices set elsewhere the bowl does not rise" % label, f.bowl.position.y < -8.0)
	await press("egg", 45)
	var n: int = await sluices(false, null, true)
	ok("%s: the sluices can be set to feed it" % label, n >= 0 and f.lift_ready())
	await lay(Vector3(Heartwood.BOWL.x, -8.8, Heartwood.BOWL.y), W)
	await tp(Vector3(8.5, -8.9, -38), N)
	for i in 900:
		await get_tree().physics_frame
		if f.bowl.position.y > Heartwood.LIFT_TOP - 0.02:
			break
	ok("%s: the bowl carries the egg up the shaft" % label, egg() != null and egg().global_position.y > 8.8, "bowl %.1f" % f.bowl.position.y)
	await hatch()
	rig.yaw = atan2(-4.6, 4.2)
	Input.action_press("move_forward")
	await _frames(60)
	Input.action_release("move_forward")
	await _frames(10)


# ---------------------------------------------------------------- 3. the boughs

const TO_BOUGHS: Array = ["plug", "nursery", "k1", "choir", "walk_door", "k2", "beetle", "egg", "tap1", "lamps", "k3", "l_choir", "l_stair", "l_sluice", "weigh_door", "k4", "l_years", "years", "tap2", "shelves"]


## A jump toward `to`, gliding until `let_go` metres short of it.
func leap(to: Vector3, let_go: float = 1.0) -> void:
	var d: Vector3 = to - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)
	ember.rotation.y = rig.yaw + PI
	await _frames(3)
	Input.action_press("move_forward")
	await _frames(8)
	Input.action_press("jump")
	await _frames(6)
	for i in 500:
		GameState.clear_all_messages()
		d = to - ember.global_position
		d.y = 0.0
		rig.yaw = atan2(-d.x, -d.z)
		if d.length() < let_go:
			Input.action_release("jump")
		if d.length() < 0.4:
			Input.action_release("move_forward")
		await get_tree().physics_frame
		if ember.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(4)


func _boughs() -> void:
	await arrive(ALL, TO_BOUGHS)
	quiet()
	sums("on the way in")
	ok("kept: the shelves are still out", f.shelves_up and f._shelf_parts[5].visible)
	# ---- the windgate
	await tp(Vector3(26, 9.1, -30), E)
	var blown := false
	for i in 700:
		await get_tree().physics_frame
		if f.checkpoint.x < 17.0 and ember.global_position.x < 20.0:
			blown = true
			break
	ok("windgate: stand still on the narrow way and the wind has her off it; she is put back, a heart poorer", blown and GameState.hearts == GameState.max_hearts - 1, str(ember.global_position))
	fresh()
	await _frames(20)
	# ---- hanging nests, the far perch, and home
	await tp(Vector3(37.4, 9.1, -30), E)
	for i in 5:
		var to: Vector3 = f.swings_[i]["body"].global_position if i < 3 else (Vector3(60, 9.5, -32.6) if i == 3 else f.swings_[3]["body"].global_position)
		await leap(to, 0.7)
		ok("hanging nests: hop %d" % (i + 1), ember.is_on_floor() and ember.global_position.distance_to(to) < 3.2 and ember.global_position.y > 7.5, "%s to %s" % [ember.global_position, to])
		if i == 3:
			await press("egg")        # the bough's end is the last thing that keeps still
			await _frames(10)
			ok("she leaves the egg on the solid bough", egg() != null and egg().is_on_floor())
	await leap(Vector3(52, 5, -56.0), 1.0)
	ok("a long glide down to the far perch", f.here == "perch" and ember.global_position.y > 4.8, str(ember.global_position))
	f.chest_k5.open()
	ok("KEY 5", GameState.keys == 1)
	fresh()
	sums("after key 5")
	await hatch()
	ok("the way back is the egg she left above", ember.global_position.y > 9.2 and ember.global_position.distance_to(Vector3(60, 9.5, -32.6)) < 3.5, str(ember.global_position))
	# without an egg up there: the drop, a heart, and the near end of the nests
	await tp(Vector3(52, 5.1, -60.0), N)
	fresh()
	await go(N, 300, func() -> bool: return ember.global_position.x < 40.0)
	await _frames(30)
	ok("with no egg above, stepping off the perch costs a heart and is never a trap", ember.global_position.distance_to(f.R("hanging").back) < 2.0 and GameState.hearts == GameState.max_hearts - 1, str(ember.global_position))
	fresh()
	# ---- the whistling hollow
	await unlock("LOCK 5, the whistling hollow", f.lock_whistle)
	sums("after the last lock")
	for i in 3:
		var x: float = Heartwood.PIPES[i]
		var z: float = f.R("whistle").wall_at("n", x)
		await tp(Vector3(-30, 9.1, -26), N, 40)
		quiet()
		await lay(Vector3(x, 9, z + 0.9), N)
		await tp(Vector3(-30, 9.1, -26), N, 5)
		var through := false
		for k in 700:
			await get_tree().physics_frame
			if egg() != null and egg().global_position.z < f.R("twonests").wall_at("s", x) - 0.3:
				through = true
				break
		ok("pipes: the %s hole %s" % [["west", "middle", "east"][i], "breathes in, and takes the egg through" if i == 1 else "does not"], through == (i == 1), "z %.1f" % (egg().global_position.z if egg() else 0.0))
		if through:
			break
	await _frames(40)
	await hatch()
	ok("she is born in the room of two nests", f.here == "twonests", str(ember.global_position))
	quiet()
	# ---- the two nests
	await use(by_prompt("Lift the bar on the door"), 70)
	ok("its south door is barred on this side only", f.is_open(f.door_hollow))
	await tp(Vector3(-34.5, 5.1, -55.4), S)
	ok("in the pit without an egg above: the gate is shut", not f.is_open(f.door_pit))
	await tp(Vector3(-32.7, 5.1, -58.3), S)
	await press("ash")
	for i in 60:
		await get_tree().physics_frame
	await go(S, 60)
	ok("...and ash rides the warm air out again (never a trap)", ember.global_position.y > 8.8, str(ember.global_position))
	await lay(f.two_plate.global_position, N)
	await _frames(70)
	ok("the egg on the upper nest opens the gate in the pit", f.is_open(f.door_pit))
	await tp(Vector3(-35.5, 5.1, -56.8), W)
	await go(W, 200, func() -> bool: return ember.global_position.x < -43.0)
	ok("she walks into the cell", f.here == "cell3", str(ember.global_position))
	# the wrong order: the spring first, and back up before the tap
	await use(f.spring_it, 5)
	fresh()
	await _frames(40)
	ok("the spring opens the upper door", f.is_open(f.door_two))
	await _frames(int(Heartwood.DOOR_TIME * 60.0) + 60)
	ok("...for as long as a held breath", not f.is_open(f.door_two) and not f.done("two"))
	await use(f.tap3_it, 60)
	ok("TAP 3: the stranger's egg is washed out of the crown door", f.done("tap3") and f.great_it.prompt == "Set the egg in the hollow")
	fresh()
	await use(f.spring_it, 5)
	fresh()
	await hatch()
	ok("back up in the egg: the gate below shuts, there is no egg on the nest", ember.global_position.y > 8.8 and egg() == null and not f.two_plate.down)
	var aim: Vector3 = Vector3(-17.0, 9, -58.0) - ember.global_position
	await go(atan2(-aim.x, -aim.z), 60, func() -> bool: return ember.global_position.x > -17.2)
	await go(E, 200, func() -> bool: return ember.global_position.x > -10.0)
	ok("...and there is time to get through the upper door", f.done("two") and ember.global_position.x > -11.0, "%s, %.1f s left" % [ember.global_position, f.two_t])
	fresh()
	# ---- the counterweight
	await tp(Vector3(0.5, 9.1, -60), N)
	quiet()
	await tp(Vector3(Heartwood.LOFT_A.x, 9.2, Heartwood.LOFT_A.y), N, 90)
	ok("loft: the west pan alone does not stir", f.loft_d < 0.05)
	await lay(Vector3(Heartwood.LOFT_B.x, 9.15, Heartwood.LOFT_B.y), N)
	await tp(Vector3(Heartwood.LOFT_A.x, 9.2, Heartwood.LOFT_A.y), N, 30)
	await _frames(300)
	ok("loft: with the egg in the east pan she goes down and it goes up", ember.global_position.y < 1.0 and egg() != null and egg().global_position.y > 17.8, "she %.1f, egg %.1f" % [ember.global_position.y, egg().global_position.y if egg() else 0.0])
	await press("egg", 45)
	await _frames(400)
	ok("loft: call the egg home from the bottom and the pan brings her back up (never a trap)", ember.global_position.y > 8.8 and f.loft_d < 0.1, str(ember.global_position))
	await lay(Vector3(Heartwood.LOFT_B.x, 9.15, Heartwood.LOFT_B.y), N)
	await tp(Vector3(Heartwood.LOFT_A.x, 9.2, Heartwood.LOFT_A.y), N, 30)
	await _frames(300)
	await hatch()
	rig.yaw = S
	Input.action_press("move_forward")
	await _frames(50)
	Input.action_release("move_forward")
	await _frames(20)
	ok("loft: ...and she is born at the top, with time to step off", ember.global_position.y > 17.8 and ember.global_position.z > -60.8, str(ember.global_position))
	await use(by_prompt("Peg the beam"))
	fresh()
	await tp(Vector3(0.0, 9.1, -58.4), S, 420)
	await tp(Vector3(Heartwood.LOFT_B.x, 9.3, Heartwood.LOFT_B.y), S, 420)
	ok("loft: pegged, the east pan takes anybody", ember.global_position.y > 17.8, str(ember.global_position))
	await use(by_prompt("Lift the bar on the south door"), 80)
	ok("loft: a straight way back to the high ring", f.is_open(f.door_loft))
	# ---- the crown door
	fresh()
	await tp(Vector3(0, 18.1, -50.0), S)
	await use(f.great_it, 5)
	ok("the crown door takes her egg", f.done("great_door"))
	fresh()
	await _frames(120)
	ok("...opens, and gives it back", f.is_open(f.great_door) and GameState.has_item("egg"))


# ---------------------------------------------------------------- 4. the broodless

const TO_CROWN: Array = ["plug", "nursery", "k1", "choir", "walk_door", "k2", "beetle", "egg", "tap1", "lamps", "k3", "l_choir", "l_stair", "l_sluice", "weigh_door", "k4", "l_years", "years", "tap2", "shelves", "k5", "l_whistle", "hollow", "tap3", "two", "loft_door", "peg", "great_door"]


func _walk_in() -> void:
	await tp(Vector3(0, 18.1, -47.4), S, 10)
	quiet()
	await go(S, 200, func() -> bool: return ember.global_position.z > -41.0)
	await _frames(20)
	fresh()
	await _frames(10)


func _feed(at: Vector3) -> bool:
	for i in 2400:
		GameState.clear_all_messages()
		GameState.heal_full()
		ember._invuln = 1.0
		if f.boss.state == "fed":
			return true
		if egg() == null and f.boss.state == "idle":
			await lay(at, N)
			await tp(at + Vector3(0, 0.1, 0) + (Vector3(0, 0, -26.5) - at).normalized() * Vector3(1, 0, 1) * 0.0 + Vector3(-signf(at.x + 0.01) * 14.0, 0, 0), N, 2)
		await get_tree().physics_frame
	return false


func _boss() -> void:
	await arrive(ALL, TO_CROWN)
	await _walk_in()
	var b: HeartwoodBroodless = f.boss
	ok("the great nest shuts behind her, and it wakes", f.boss_state == 1 and b.state != "sleep" and not f.is_open(f._boss_in), b.state)
	b.take_hit(ember, 2)
	ok("no blade finds anything in it but ash", b.hp == HeartwoodBroodless.MAX_HP)
	fresh()
	# lose, with the egg in its belly
	await _feed(Vector3(6.0, 18.0, -26.5))
	ok("it cannot leave a real egg alone: it swallows it", b.state == "fed" and egg() != null and egg().has_meta("swallowed"))
	fresh()
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, b.global_position)
	await _frames(30)
	fresh()
	await _frames(70)
	ok("defeated while it has the egg: she rises outside, egg in hand, and it settles down whole", egg() == null and f.boss_state == 0 and b.hp == HeartwoodBroodless.MAX_HP and b.state == "sleep" and f.is_open(f._boss_in) and f.room_at(ember.global_position) == "crownstair", "%s %s" % [f.room_at(ember.global_position), b.state])
	# leave the egg outside, and walk in
	await lay(Vector3(-2, 18, -52.0), N)
	await _walk_in()
	ok("an egg left outside the door is in her hand when the fight begins", f.boss_state == 1 and egg() == null)
	# a fight that goes nowhere: after a minute and a half Flick says what he sees, once; twice defeated, he says it sooner
	GameState.clear_all_messages()
	f._nudged.clear()
	f._nudge_falls = 0
	for i in 80:
		f.nudge(ember, 1.0, 7, "same", "Flick: \"seen\"")
	var early: bool = GameState.message_text != ""
	for i in 20:
		f.nudge(ember, 1.0, 7, "same", "Flick: \"seen\"")
	var late: bool = GameState.message_text == "Flick: \"seen\""
	GameState.clear_all_messages()
	for i in 200:
		f.nudge(ember, 1.0, 7, "same", "Flick: \"seen\"")
	var once: bool = GameState.message_text == ""
	for i in 2:
		ember.dying = true
		f.nudge(ember, 0.1, 8, "same", "Flick: \"seen\"")
		ember.dying = false
		f.nudge(ember, 0.1, 8, "same", "Flick: \"seen\"")
	for i in 8:
		f.nudge(ember, 1.0, 8, "same", "Flick: \"seen\"")
	ok("stuck in a fight: Flick notices one thing after 90 seconds, or soon after a second defeat, and says it once", not early and late and once and GameState.message_text != "", "%s %s %s" % [early, late, once])
	GameState.clear_all_messages()
	# let it digest
	await _feed(Vector3(6.0, 18.0, -26.5))
	await _frames(20)
	for i in 700:
		GameState.clear_all_messages()
		GameState.heal_full()
		await get_tree().physics_frame
		if b.spat > 0:
			break
	ok("if she does not come for the egg it coughs it up, and she has it again", b.spat == 1 and egg() == null)
	# call it home out of its throat
	await _feed(Vector3(6.0, 18.0, -26.5))
	fresh()
	await press("egg", 45)
	await _frames(20)
	ok("held, the egg comes home even out of its belly", egg() == null and b.state != "fed")
	for st in range(1, 4):
		var got: bool = await _feed(Vector3(7.0, 18.0, -26.5))
		ok("stage %d: it takes the egg" % st, got and b.stage == st, "stage %d %s" % [b.stage, b.state])
		if not got:
			return
		fresh()
		await hatch()
		await _frames(10)
		ok("stage %d: she is hatched out of the middle of it, and it is open" % st, b.state == "open" and b.hatchings == st and egg() == null, "%s at %s" % [b.state, ember.global_position])
		var out: float = Vector2(ember.global_position.x - b.global_position.x, ember.global_position.z - b.global_position.z).length()
		ok("stage %d: she is outside its body, inside the nest" % st, out > 2.4 and Vector2(ember.global_position.x, ember.global_position.z + 26.5).length() < 17.6, "%.1f from it" % out)
		for i in 600:
			GameState.clear_all_messages()
			GameState.heal_full()
			b.take_hit(ember, 1)
			await get_tree().physics_frame
			if b.state != "open":
				break
		ok("stage %d: four blows, no more, count at one opening" % st, b.hp == (3 - st) * HeartwoodBroodless.EACH, "hp %d" % b.hp)
	await _frames(20)
	ok("THE BROODLESS is down: a heart, both doors, and the game is marked", f.boss_state == 2 and GameState.max_hearts == 7 and GameState.hearts == 7 and GameState.flag("heartwood_boss"))
	fresh()
	await _frames(80)
	ok("...the way south is open", f.is_open(f._boss_out))
	await tp(Vector3(0, 18.1, -11), S)
	await go(S, 200, func() -> bool: return ember.global_position.z > -3.0)
	ok("she walks into the empty nest", f.here == "empty", str(ember.global_position))
	ok("the mural is there", by_prompt("Look at the mural") != null)
	ok("before she leaves the dungeon is not marked done", not GameState.flag("heartwood_done"))
	await use(f.exit_it, 90)
	ok("the way out leads to Nestwood, and the dungeon is marked done", main.area_name == "nestwood" and GameState.flag("heartwood_done"), main.area_name)


# ---------------------------------------------------------------- 5. what is kept

func _keep() -> void:
	# everything done, one mark at a time, must add up at every stage
	var order: Array = ["plug", "nursery", "k1", "l_choir", "choir", "k2", "walk_door", "l_stair", "beetle", "egg", "tap1", "lamps", "k3", "l_sluice", "weigh_door", "k4", "l_years", "years", "tap2", "shelves", "k5", "l_whistle", "hollow", "tap3", "two", "loft_door", "peg", "great_door", "store"]
	var held: Array[int] = []
	var bad: Array[String] = []
	await arrive(ALL, [])
	for m: String in order:
		(GameState.flags["dng_heartwood"] as Dictionary)[m] = true
		f._count_keys()
		held.append(GameState.keys)
		if f.keys_left() + GameState.keys != f.locks_left():
			bad.append(m)
	ok("keys and locks tally after every single step of the critical path", bad.is_empty(), "in hand: %s %s" % [str(held), str(bad)])
	# whatever order she spends keys in, she can never run dry: each lock's key-room needs only what came before
	ok("no order of spending keys locks her out", _any_order())
	await enter_again()
	await _frames(5)
	ok("kept: the dead nests are gone", not is_instance_valid(f.plug) or f.plug.is_queued_for_deletion())
	ok("kept: nursery, choir, walk", f._turned_out and f.verse == 3 and f.is_open(f.door_choir) and f.is_open(f.door_walk))
	ok("kept: all five locks", f.is_open(f.lock_choir) and f.is_open(f.lock_stair) and f.is_open(f.lock_sluice) and f.is_open(f.lock_years) and f.is_open(f.lock_whistle))
	ok("kept: all five key chests are empty (or their puzzle spent)", f.chest_k1.taken and f.chest_k2.taken and f.chest_k3.taken and f.weighed and f.chest_k5.taken)
	ok("kept: the Deathwatch stays beaten", f.beetle_state == 2 and f.is_open(f._court_out) and f.is_open(f._court_south))
	ok("kept: the sap runs, and is already up", f.pool("cis_pool").y > -21.3 and f.pool("pool").y > -9.3 and f.is_open(f.door_nest))
	ok("kept: the lamps burn", f.cell_lamps[0].lit and f.is_open(f.door_cell))
	ok("kept: weigh room, year room, store", f.is_open(f.door_weigh) and f.year_step == 3 and f.is_open(f.door_years_foot) and f.is_open(f.door_store))
	ok("kept: shelves, hollow, upper door, loft", f.shelves_up and f.is_open(f.door_hollow) and f.is_open(f.door_two) and f.is_open(f.door_loft))
	ok("kept: the great door", f.is_open(f.great_door) and not f.great_it.enabled)
	ok("the vein is alight for three taps", (f._vein[2][1] as OmniLight3D).light_energy > 1.0)
	await tp(Vector3(0, 18.1, -58), N, 100)
	ok("pegged, the east pan waits at the top when she comes to it there", f.loft_d > 1.0)
	# the save itself
	GameState.save_path = "user://test_heartwood_save.json"
	f.save_progress()
	var kept: Dictionary = (GameState.flags["dng_heartwood"] as Dictionary).duplicate()
	GameState.new_game()
	var loaded: bool = GameState.load_game()
	ok("a save made inside comes back whole", loaded and GameState.dungeon == "heartwood" and (GameState.flags["dng_heartwood"] as Dictionary).size() == kept.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_heartwood_save.json"))
	GameState.save_path = GameState.SAVE_PATH
	# finished
	GameState.flags["heartwood_boss"] = true
	await enter_again()
	ok("finished: no boss, the crown stands open both ways", f.boss == null and f.is_open(f._boss_out) and f.is_open(f.great_door))
	GameState.new_game()
	await arrive([], [])
	var hearts: int = GameState.max_hearts
	f.debug_complete()
	f.debug_complete()
	ok("debug_complete gives the finished state, once", GameState.has_item("egg") and GameState.flag("heartwood_done") and GameState.flag("heartwood_boss") and GameState.max_hearts == hearts + 1)
	# an egg in a place that is not a place
	await arrive(ALL, TO_CROWN)
	quiet()
	await tp(Vector3(37.4, 9.1, -30), E)
	await press("egg")
	egg().global_position = Vector3(46, 3, -30)
	await _frames(160)
	ok("an egg that goes over the edge of the boughs is soon back in her bag", egg() == null)
	fresh()
	await tp(Vector3(-26, -8.9, -58), W)
	f.gates = [false, true, false]
	f._flow()
	await _frames(200)
	await lay(Vector3(7.0, -9, -57.5), E)
	await _frames(400)
	ok("an egg sent down a drain stops at the grating, and can be called back", egg() != null and egg().global_position.x < 9.0, "x %.1f" % (egg().global_position.x if egg() else 0.0))
	await press("egg", 45)
	ok("...home", egg() == null)


## Plays the locks as a graph: from every state she can reach, spending any key on any lock in reach must
## leave her able to go on. Returns false if some order strands her.
func _any_order() -> bool:
	# lock -> what else it needs before it can be reached; and what opening it leads to
	var opens: Dictionary = {"choir": [], "stair": ["choir"], "sluice": ["stair"], "years": ["sluice"], "whistle": ["years"]}
	var gives: Dictionary = {"choir": [], "stair": ["choir"], "sluice": ["stair"], "years": ["sluice", "stair"]}      # each of these four has a key behind it
	var stack: Array = [[]]
	var seen: Dictionary = {}
	while not stack.is_empty():
		var got: Array = stack.pop_back()
		var key_: String = str(got)
		if seen.has(key_):
			continue
		seen[key_] = true
		var keys: int = 1 - got.size()             # the nursery's is free
		for g: String in gives:
			if got.has(g):
				var able := true
				for need: String in gives[g]:
					able = able and got.has(need)
				if able:
					keys += 1
		if got.size() == 5:
			continue
		if keys <= 0:
			return false
		for l: String in opens:
			if got.has(l):
				continue
			var able := true
			for need: String in opens[l]:
				able = able and got.has(need)
			if able:
				var next: Array = got.duplicate()
				next.append(l)
				next.sort()
				stack.append(next)
	return true
