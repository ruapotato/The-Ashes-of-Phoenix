extends Node
## The Aerie, room by room: the critical path, every riddle right and wrong, what is kept, keys against locks, falls from
## every height, defeats in sealed fights and late in the boss's phases, the egg and the hold misplaced at bad moments,
## that no flight on the critical path can be lost for good, and that things stand on something. Prints PASS / FAIL.
##
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_aerie.tscn -- play <part> [<part>...]
##   parts: depths  lofts  patches  pipes  still  crown  hush  keep  rest      (none named: all of them, one after another;
##   they can also be run side by side)
##   ./godot --fixed-fps 60 --disable-vsync --path . res://tools/test_aerie.tscn -- play shots [only=<name>]
##   renders screens/aerie_NN_name.png (needs a window); "action" renders the fights and the things that move;
##   "eye=x,y,z,tx,ty,tz name=foo [marks=a,b]" is a free camera

const N := 0.0             # rig yaw that makes "forward" north / west / south / east
const W := PI / 2.0
const S := PI
const E := -PI / 2.0
const D0 := -12.0
const D2 := 12.0
const D3 := 24.0
const D4 := 36.0

const BEFORE: Array = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle"]
const ALL: Array = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle", "updraft"]
const TO_LOFTS: Array = ["cock", "ventgate", "footgate", "k1", "l_lungs", "wind"]
const TO_DRAFT: Array = ["cock", "ventgate", "footgate", "k1", "l_lungs", "wind", "k2", "kites", "k3", "l_sails", "ballast", "loftgate", "l_dry", "patches"]
const TO_WORKS: Array = TO_DRAFT + ["chord", "k4", "l_works", "farvents"]
const TO_LID: Array = TO_WORKS + ["line", "kite", "kiteup", "hooked", "lid"]
const TO_HARP: Array = TO_LID + ["k5", "l_harp"]

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: Aerie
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
	elif "eye=" in " ".join(args):
		await _peek(args)
	else:
		var parts: Dictionary = {}
		if has_method("_parts"):
			parts = call("_parts")
		var named := false
		for k: String in parts:
			named = named or args.has(k)
		for k: String in parts:
			if args.has(k) or (not named and k != "debug"):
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
	GameState.flags["dng_aerie"] = rec
	GameState.max_hearts = 8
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
	f = Aerie.new()
	f.name = "Area"
	if passes + fails == 0:
		print("built in %d ms" % (Time.get_ticks_msec() - t0))
	main.area = f
	main.area_name = "aerie"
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


# ---------------------------------------------------------------- helpers

func _parts() -> Dictionary:
	return {"depths": _depths, "lofts": _lofts, "patches": _patches, "pipes": _pipes, "still": _still, "crown": _crown, "hush": _hush, "keep": _keep, "rest": _rest, "debug": _debug}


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


func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _steer(to: Vector3) -> void:
	var d: Vector3 = to - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)
	rig.rotation.y = rig.yaw


## Flies as a player would, from the ground where she stands: a jump, wings held open, `beats` wingbeats as they are
## wanted, toward `to`. If `ride` is given she hangs about in that spot until she is above `ride_y`, and then sets off.
func fly(to: Vector3, beats_: int = 3, seconds: float = 14.0, ride: Vector3 = Vector3.INF, ride_y: float = 0.0) -> bool:
	GameState.clear_all_messages()
	var riding: bool = ride != Vector3.INF
	var used := 0
	Input.action_press("jump")
	await _frames(2)
	var gap := 0
	for i in int(seconds * 60.0):
		GameState.clear_all_messages()
		var goal: Vector3 = ride if riding else to
		var d: float = flat(ember.global_position, goal)
		_steer(goal)
		if d > (0.9 if riding else 0.5):
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		if riding and ember.global_position.y > ride_y:
			riding = false
			used = 0
			await get_tree().physics_frame
			continue
		var need: float = to.y + 0.6 + maxf(0.0, d - 1.0) * 0.30 - ember.global_position.y
		gap -= 1
		if gap == -2:
			Input.action_press("jump")
		if not riding and used < beats_ and ember.beats > 0 and need > 0.0 and ember.velocity.y < 1.0 and gap < -20 and ember.gliding:
			Input.action_release("jump")
			gap = 3
			used += 1
			await _frames(3)
			gap = -1
			Input.action_press("jump")
		if not riding and d < 0.9 and ember.global_position.y > to.y - 0.3:
			Input.action_release("jump")
		if OS.get_cmdline_user_args().has("trace") and i % 15 == 0:
			print("      t%.1f %s v%.1f %s glide %s beats %d" % [i / 60.0, ember.global_position, ember.velocity.y, "riding" if riding else "off", ember.gliding, ember.beats])
		if i > 30 and ember.is_on_floor() and not riding and flat(ember.global_position, to) < 3.0:
			break
		await get_tree().physics_frame
	for a: String in ["jump", "move_forward"]:
		Input.action_release(a)
	await _frames(25)
	return flat(ember.global_position, to) < 3.2 and absf(ember.global_position.y - to.y) < 1.2


func mend(b: Broken, wait: int = 70) -> void:
	var at: Vector3 = b.to_global(b.centre) - ember.global_position - Vector3(0, 1.35, 0)
	rig.yaw = atan2(-at.x, -at.z)
	rig.pitch = clampf(atan2(at.y, Vector2(at.x, at.z).length()), -1.2, 0.5)
	rig.rotation = Vector3(rig.pitch, rig.yaw, 0)
	await _frames(24)
	await press("rekindle")
	await _frames(wait)
	rig.pitch = -0.2


func keys_match(label: String) -> void:
	ok("keys and locks agree: " + label, GameState.keys + f.keys_left() == f.locks_left(), "%d in hand, %d to find, %d locks" % [GameState.keys, f.keys_left(), f.locks_left()])


func open_chest(c: Chest) -> void:
	c.open()
	await _frames(6)
	GameState.clear_all_messages()


## Walks up to a locked door and uses the key.
func unlock(id: String) -> bool:
	for e: Dictionary in f._locks:
		if e["id"] == id:
			(e["inter"] as Interactable).action.call()
			await _frames(120)
			GameState.clear_all_messages()
			return f.done(id) and f.is_open(e["door"])
	return false


func _no_spoilers() -> void:
	var bad: Array[String] = []
	var words := 0
	for file: String in ["_kit", "_depths", "_lofts", "_pipes", "_crown", "", "_lull", "_patches", "_hush"]:
		var t: String = FileAccess.get_file_as_string("res://scripts/world/aerie%s.gd" % file)
		for w: String in ["First Phoenix", "three embers", "You are the Phoenix", "you are the Phoenix", "Hollow King"]:
			if t.contains(w):
				bad.append(file + ": " + w)
		words += 1
	ok("nobody says what she is", bad.is_empty() and words == 9, str(bad))


# ---------------------------------------------------------------- the lowest floors

func _depths() -> void:
	_no_spoilers()
	await arrive()
	quiet()
	ok("rooms on five levels", f.room_list.size() >= 26, "%d" % f.room_list.size())
	keys_match("arriving")
	await tp(Vector3(0, 0.1, 21.4), N)
	await go(N, 70)
	ok("the door with a face does not move for pushing", ember.global_position.z > 17.0, "%s" % ember.global_position)
	for i in 2:
		var kn: Vector3 = f.knots[i].global_position
		await tp(Vector3(kn.x - 1.5, 0.1, kn.z), E, 12)
		ember.rotation.y = PI * 0.5
		await press("attack")
		await _frames(40)
	ok("two knots go at a blow", f.knots[0].cut and f.knots[1].cut and not f.done("cock"))
	fresh()
	var high: Vector3 = f.knots[2].global_position
	await tp(Vector3(high.x - 1.0, 0.1, high.z), E, 12)
	ember.rotation.y = PI * 0.5
	await press("attack")
	await _frames(40)
	await press("jump")
	await _frames(12)
	await press("attack")
	await _frames(60)
	ok("the third is above her sword, even jumping", not f.knots[2].cut)
	await tp(Vector3(high.x - 5.0, 0.1, high.z), E, 12)
	ember.rotation.y = PI * 0.5
	await press("flare", 2)
	await _frames(240)
	ok("but the fire climbs the tarred cord; the wind takes the canvas, and the door opens", f.knots[2].cut and f.done("cock") and bool(f.cock.get_meta("turned")) and not f._canvas.visible)
	fresh()
	await _frames(120)
	await tp(Vector3(1.1, 0.1, 21.4), N)
	await go(N, 150, func() -> bool: return f.here == "shaft1")
	ok("and she can walk by it", f.here == "shaft1", "%s %s" % [f.here, ember.global_position])
	fresh()
	# down the hole, and up the stair
	await tp(Vector3(0, 0.1, 5.0), N, 90)
	ok("over the brink she drops to the foot, unhurt", f.here == "shaft0" and GameState.hearts == GameState.max_hearts, "%s y %.1f" % [f.here, ember.global_position.y])
	await _climb_stair()
	ok("the stair brings her back up", ember.global_position.y > -0.3, "%s" % ember.global_position)
	# the vent hall
	ok("one vent blows", f.vent_a.wind.on and not f.vent_b.wind.on)
	await tp(f.vent_a.global_position + Vector3(0, 0.3, 1.0), N)
	var up: bool = await fly(f.flap_it.global_position + Vector3(0.6, -1.0, 0.6), 0, 14.0, f.vent_a.global_position, D0 + 7.4)
	ok("its column puts her on the gallery", up, "%s" % ember.global_position)
	await use(f.flap_it, 60)
	ok("the flap sends the wind across the room, where something is sitting on it", not f.vent_a.wind.on and f.vent_b.open and not f.vent_b.wind.on)
	f.vent_lull.take_hit(ember, 3)
	await _frames(80)
	ok("moved off, it blows", f.vent_b.wind.on)
	await tp(f.vent_b.global_position + Vector3(0, 0.3, 0.6), N)
	up = await fly(f.gate_it.global_position + Vector3(-0.6, -1.0, 0.0), 0, 14.0, f.vent_b.global_position, D0 + 8.8)
	ok("and that column goes higher", up, "%s" % ember.global_position)
	await tp(Vector3(34, D0 + 0.1, -5.4), N)
	await go(N, 90)
	ok("the slats' gate is down", ember.global_position.z > -11.5, "%s" % ember.global_position)
	await use(f.gate_it, 90)
	await tp(Vector3(34, D0 + 0.1, -5.4), N)
	await go(N, 260, func() -> bool: return f.here == "slats" and ember.global_position.z < -20.6)
	ok("then up", f.here == "slats", "%s %s" % [f.here, ember.global_position])
	fresh()
	# the slats, on foot and in ash, down each lane
	await tp(Vector3(33.4, D0 + 0.1, -31.4), W)
	await go(W, 90)
	ok("bars stop her", ember.global_position.x > 31.5)
	for k in 3:
		await tp(Vector3(33.2, D0 + 0.1, f.LANES[k]), W)
		ember._ash_cd = 0.0
		await go(W, 150, Callable(), true)
		await _frames(60)
		var over: bool = ember.global_position.x < 22.4 and ember.global_position.y > D0 - 0.5
		ok("ash down lane %d %s" % [k + 1, "is carried over" if k == 2 else "is not"], over == (k == 2), "%s" % ember.global_position)
		if k < 2:
			ok("  and she is not shut in for it", ember.global_position.x > 31.0 or ember.global_position.y < D0 - 2.0)
	await tp(Vector3(25.0, D0 - 3.8, -33.9), E)
	await go(E, 160)
	ok("there is a stair out of the pit", ember.global_position.y > D0 - 0.4 and ember.global_position.x > 30.5, "%s" % ember.global_position)
	await tp(Vector3(20.6, D0 + 0.1, -27), W)
	await go(W, 260, func() -> bool: return f.here == "flue" and ember.global_position.x < 7.0)
	ok("on into the flue room", f.here == "flue", f.here)
	# the flue
	await lay(f.SLOT, N)
	var y0: float = egg().global_position.y if egg() else -99.0
	await _frames(400)
	ok("the egg goes up the flue and comes straight back down", egg() != null and egg().global_position.x < -1.0 and egg().global_position.y < y0 + 1.0, "%s" % (egg().global_position if egg() else Vector3.INF))
	await tp(Vector3(1.5, D0 + 0.1, -27.0), N, 6)
	await mend(f.b_shutter)
	ok("the east shutter can be mended from the floor", f.b_shutter.on and f.flue_east)
	await lay(f.SLOT, N)
	await _frames(400)
	ok("with the east window shut, it stays at the top", egg() != null and egg().global_position.x > 0.9 and egg().global_position.y > D0 + 4.8, "%s" % (egg().global_position if egg() else Vector3.INF))
	await hatch()
	ok("and so does she", ember.global_position.y > D0 + 4.8, "%s" % ember.global_position)
	await open_chest(f.chest_k1)
	keys_match("key 1")
	await use(f.foot_gate_it, 90)
	await tp(Vector3(0, D0 + 0.1, -21.0), S)
	await go(S, 220, func() -> bool: return f.here == "shaft0" and ember.global_position.z > -9.0)
	ok("the south gate is up", f.here == "shaft0", f.here)
	# hatching half-way up the flue is no trap
	await lay(f.SLOT, N)
	await _frames(70)
	await tp(Vector3(3.0, D0 + 0.1, -26.0), N, 2)
	await hatch()
	await _frames(120)
	fresh()
	ok("born inside the chimney, she is put out at the bottom", ember.global_position.z > -31.6 or ember.global_position.y > D0 + 4.8, "%s" % ember.global_position)
	# the lungs
	ok("the lock takes the key", await unlock("l_lungs"))
	keys_match("lock 1")
	ok("no wheel while they sleep on it", not f.valve_it.enabled and f.stage == 0)
	for l: AerieLull in f.lung_lulls.duplicate():
		l._hurt = 0.0
		l.take_hit(ember, 9)
	await _frames(80)
	fresh()
	ok("the wheel is free", f.valve_it.enabled)
	await use(f.valve_it, 90)
	fresh()
	ok("the Windpipe stands up", f.stage == 1 and f.segs[0].on and not f.segs[1].on)
	await tp(Vector3(5.4, D0 + 0.1, 2.0), W)
	up = await fly(Vector3(8.6, D2, 0.4), 0, 16.0, Vector3(0, 0, 0), D2 + 1.0)
	ok("she rides it to the lofts, with no gift but the plume", up, "%s" % ember.global_position)


func _debug() -> void:
	await arrive(BEFORE, TO_LOFTS)
	quiet()
	await tp(Vector3(5.4, D0 + 0.1, 2.0), W)
	await fly(Vector3(8.6, D2, 0.4), 0, 16.0, Vector3(0, 0, 0), D2 + 1.4)


func _climb_stair() -> void:
	var a: float = deg_to_rad(46)
	await tp(Vector3(cos(a) * 9.3, D0 + 0.1, sin(a) * 9.3), W)
	Input.action_press("move_forward")
	for i in 700:
		var p: Vector3 = ember.global_position
		var b: float = atan2(p.z, p.x) + 0.22
		_steer(Vector3(cos(b) * 9.3, p.y, sin(b) * 9.3))
		await get_tree().physics_frame
		if p.y > -0.15:
			break
	await _frames(12)
	Input.action_release("move_forward")
	await _frames(5)


# ---------------------------------------------------------------- the lofts

func _lofts() -> void:
	await arrive(BEFORE, TO_LOFTS)
	quiet()
	keys_match("at the lofts")
	# the whispering floor
	var m: Array[Dictionary] = f.maws
	for k in [1, 2]:
		await tp((m[k]["at"] as Vector3) + Vector3(0, 1.0, 0), N, 60)
		ok("mouth %d in the floor swallows her" % (k + 1), ember.global_position.x > -22.0 and absf(ember.global_position.y - D2) < 0.6, "%s" % ember.global_position)
		fresh()
	await tp((m[0]["at"] as Vector3) + Vector3(0, 0.6, 0) + Vector3(1.8, 0, 0), W)
	var up: bool = await fly(f.spot("feather", 250, 2.0, 2.9), 0, 14.0, m[0]["at"], D2 + 5.6)
	ok("the one that breathes out lifts her to the gallery", up, "%s" % ember.global_position)
	for k in [3, 4]:
		await tp((m[k]["at"] as Vector3) + Vector3(0, 1.0, 0), N, 60)
		ok("gallery mouth %d swallows her" % (k - 2), ember.global_position.x > -22.0 and absf(ember.global_position.y - D2) < 0.6, "%s" % ember.global_position)
		fresh()
	await tp(f.spot("feather", 299, 1.6, 3.0), N)
	up = await fly(f.spot("feather", 10, 1.6, 5.4), 0, 14.0, m[5]["at"], D2 + 6.6)
	ok("and the last one, to the key", up, "%s" % ember.global_position)
	await open_chest(f.chest_k2)
	keys_match("key 2")
	# the kite room
	ok("no key hangs about for the asking", not f.chest_k3.visible and not f.chest_k3._inter.enabled)
	var turns_ := 0
	for k in 5:
		while f.REEL[f.reels[k]] != f.FLOWN[f.SPIRES[k]] and not f.done("kites"):
			await use(f.reel_its[k], 2)
			turns_ += 1
			if turns_ > 30:
				break
		if k == 3:
			ok("four right is not five", not f.done("kites"))
	ok("the kites match the chart", f.done("kites"), "%d turns" % turns_)
	await _frames(170)
	fresh()
	ok("and the key comes down", f.chest_k3.visible and f.chest_k3._inter.enabled)
	await open_chest(f.chest_k3)
	keys_match("key 3")
	ok("a key opens the sail loft", await unlock("l_sails"))
	keys_match("lock 2")
	# weight against sail
	await tp(f.pedal.global_position + Vector3(0, 0.1, 0), N, 60)
	ok("her weight on the pedal opens the vent", f.loft_vent.wind.on)
	await tp(f.pedal.global_position + Vector3(2.4, 0.1, 0), N, 60)
	ok("and it shuts when she steps off", not f.loft_vent.wind.on)
	await lay(f.pedal.global_position + Vector3(0, 0.05, 0), N)
	await _frames(60)
	ok("the egg holds it", f.loft_vent.wind.on)
	await tp(f.LOFT + Vector3(-2.0, 0.1, 4.6), N)
	await mend(f.b_sail)
	await _frames(120)
	fresh()
	ok("four bags are one too many", f.b_sail.on and f._gate_up > 0.2 and f._gate_up < 0.5, "%.2f" % f._gate_up)
	await tp(Vector3(29.5, D2 + 0.1, -10.5), N)
	await _frames(20)
	ok("the wedge cannot be kicked in through the shut gate", not f.wedge_it.enabled and ember._nearest_interactable() != f.wedge_it, "%.2f from it" % f.wedge_it.global_position.distance_to(ember.global_position + Vector3(0, 0.9, 0)))
	await tp(f.LOFT + Vector3(-2.0, 0.1, 4.6), N)
	await mend(f.b_sail)
	await tp(f.spot("sails", 200, 5.4) + Vector3(0, 0.1, 0), N)
	up = await _hoist(f.spot("sails", 214, 4.4), D2 + 1.4)
	up = up and await _hoist(f.spot("sails", 229, 4.1), D2 + 2.8)
	up = up and await _hoist(f.spot("sails", 238, 1.9), D2 + 4.2)
	ok("up the bales to the ballast, by her hands", up, "%s" % ember.global_position)
	# a huffer that wants to be over the bales, or behind the long table, does not get there
	for goal: Vector3 in [f.spot("sails", 229, 4.1), Vector3(36.9, D2, 6.6)]:
		var u: FoeHuffer = f._spawn("u", Vector3(29.0, D2 + 0.2, 1.0))[0]
		await _frames(3)
		u.home = goal
		var top := 0.0
		var close := 99.0
		for i in 900:
			GameState.clear_all_messages()
			u.go("idle")
			await get_tree().physics_frame
			top = maxf(top, u.global_position.y - D2)
			close = minf(close, Vector2(u.global_position.x - goal.x, u.global_position.z - goal.z).length())
		ok("a huffer stays low and out in the open", top < 1.7 and close > 1.5 and close < 4.5, "rose %.2f, came within %.2f" % [top, close])
		u.queue_free()
	await use(f.bag_it, 70)
	fresh()
	await tp(Vector3(28, D2 + 0.1, -7.0), N)
	var padlock: Interactable = null
	for e: Dictionary in f._locks:
		if e["id"] == "l_dry":
			padlock = e["inter"]
	ok("the lock behind the shut gate is out of her reach", f._gate_up < 0.5 and not padlock.enabled)
	await tp(f.LOFT + Vector3(-2.0, 0.1, 4.6), N)
	await mend(f.b_sail)
	await _frames(200)
	ok("three bags are not", f._gate_up > 3.5, "%.2f" % f._gate_up)
	await tp(Vector3(28, D2 + 0.1, -7.0), N)
	await go(N, 80, func() -> bool: return ember.global_position.z < -11.6)
	ok("she can walk under the gate", ember.global_position.z < -11.0, "%s" % ember.global_position)
	Broken.held.crumble()
	await _frames(300)
	ok("let go, it comes down behind her", f._gate_up < 0.2)
	ok("the wedge is within reach on this side", f.wedge_it.enabled and flat(f.wedge_it.global_position, ember.global_position) < 5.0)
	ok("and so is the lock", padlock.enabled)
	await use(f.wedge_it, 220)
	fresh()
	ok("and it goes up for good", f._gate_up > 3.5 and f.done("loftgate"))
	ok("the last key opens the drying loft", await unlock("l_dry"))
	keys_match("lock 3")


# ---------------------------------------------------------------- the mid-boss, and what it was keeping

func _start_patches() -> void:
	await tp(Vector3(28, D2 + 0.1, -21.0), N, 12)
	for i in 30:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func _patches() -> void:
	await arrive(BEFORE, TO_DRAFT.filter(func(x: String) -> bool: return x != "patches"))
	quiet()
	await _start_patches()
	var b: AeriePatches = f.patches
	ok("something with eyes comes off the line, and the door shuts", f.dry_state == 1 and is_instance_valid(b) and not f.is_open(f.dry_in))
	ok("one vent of the four blows", f.dry_vents.filter(func(v: AerieKit.Vent) -> bool: return v.open).size() == 1)
	for i in 200:
		await _fight_frame()
		if b.state == "circle":
			break
	b._hurt = 0.0
	b.take_hit(ember, 1)
	ok("struck from below it only billows", b.hp == AeriePatches.MAX_HP)
	# die in there
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	await _frames(100)
	fresh()
	ok("beaten, she wakes outside, and it is all to do again", f.dry_state == 0 and f.is_open(f.dry_in) and f.here == "sails", "%s %d %s" % [f.here, f.dry_state, ember.global_position])
	await _start_patches()
	b = f.patches
	ok("and there it is again, mended", f.dry_state == 1 and b.hp == AeriePatches.MAX_HP)
	# a shield turns it, and that is all
	for i in 1500:
		await _fight_frame()
		_steer(b.global_position)
		if b.state == "aim":
			break
	ok("it stops and lines up before it comes", b.state == "aim")
	Input.action_press("block")
	Input.action_press("move_forward")
	for i in 200:
		GameState.clear_all_messages()
		ember._invuln = 0.0
		_steer(b.global_position)
		await get_tree().physics_frame
		if b.state == "rise":
			break
	Input.action_release("block")
	Input.action_release("move_forward")
	var hp_s: int = b.hp
	b._hurt = 0.0
	b.take_hit(ember, 1)
	ok("caught on the shield, it only climbs away again, still out of reach", b.state == "rise" and b.turned == 1 and b.hp == hp_s, b.state)
	# dodged, it does not stick
	for i in 1500:
		await _fight_frame()
		if b.state == "aim" and b._timer < 0.1:
			break
	for i in 120:
		await _fight_frame()
		if b.state == "stoop":
			ember.global_position = Vector3(28 + 9.0, D2 + 0.1, -29 + 5.0) if b.global_position.x < 28 else Vector3(28 - 9.0, D2 + 0.1, -29 + 5.0)
		if b.state in ["rise", "circle"] and b.stuck_n > 0:
			break
	ok("stepped aside from, the line pulls it up again", b.state in ["rise", "circle"] and not b.open_(), b.state)
	# from above it is cloth too
	var was: int = b.hp
	ember.global_position = b.global_position + Vector3(0, 1.6, 0)
	ember.velocity = Vector3.ZERO
	b._hurt = 0.0
	b.take_hit(ember, 2)
	ok("from above it only billows too", b.hp == was)
	# the winch: three knocks and it is hauled down
	await tp(b._winch.global_position + Vector3(0, 0.1, 1.5), N, 4)
	var hauled := false
	for i in 900:
		await _fight_frame()
		var dw: Vector3 = b._winch.global_position - ember.global_position
		ember.rotation.y = atan2(dw.x, dw.z)
		if b.state in ["circle", "rise"] and i % 20 == 0:
			b.wind_in()
		if b.open_():
			hauled = true
			break
	ok("three knocks on the winch haul it down on the floor, tangled", hauled and b.reeled == 1 and b.turns == AeriePatches.TURNS, "%s %d" % [b.state, b.turns])
	var h0: int = b.hp
	await _beat_on(b, 3)
	ok("and then it can be cut", b.hp <= h0 - 2, "%d" % b.hp)
	for i in 6000:
		await _fight_frame()
		if not is_instance_valid(b) or b.state == "gone":
			break
		if b.open_():
			await _beat_on(b, 2)
		elif b.state in ["circle", "rise"] and i % 20 == 0:
			b.wind_in()
	fresh()
	await _frames(100)
	fresh()
	ok("it is wound in", f.done("patches") and f.dry_state == 2)
	ok("both doors open", f.is_open(f.dry_in) and f.is_open(f.dry_out))
	await tp(Vector3(18.0, D2 + 0.1, -37.0), W)
	await go(W, 240, func() -> bool: return f.here == "ropes" and ember.global_position.x < 4.0)
	ok("the far end of the Rope Walk", f.here == "ropes" and ember.global_position.z < -33.0, "%s %s" % [f.here, ember.global_position])
	await tp(Vector3(-5.6, D2 + 0.1, -37.0), W)
	await go(W, 240, func() -> bool: return f.here == "harness" and ember.global_position.x < -20.0)
	ok("the harness room", f.here == "harness", f.here)
	await open_chest(f.chest_updraft)
	fresh()
	ok("the UPDRAFT", GameState.has_item("updraft"))
	var over: bool = false
	await tp(Vector3(0, D2 + 0.1, -34.0), S)
	over = await fly(Vector3(0, D2, -18.0), 2, 10.0)
	ok("and the gap in the Rope Walk is a hop", over, "%s" % ember.global_position)
	await tp(Vector3(0, D2 + 0.4, -27.0), S, 140)
	ok("fall in it, and it is only the Fledging Room", f.here == "fledge" and GameState.hearts == GameState.max_hearts, f.here)
	await tp(Vector3(0, 0.1, -28.0), N)
	await _over_brink(Vector3(0, 0, -30.6), f.spot("fledge", 270, 1.2, 7.3), true)
	ok("three beats reach the shelf over the perches", ember.global_position.y > 7.0, "%s" % ember.global_position)
	await enter_again()
	quiet()
	await _start_patches()
	ok("nothing is on the line the second time", not is_instance_valid(f.patches) and f.is_open(f.dry_out))


func _fight_frame() -> void:
	GameState.clear_all_messages()
	ember._invuln = 0.5
	GameState.heal_full()
	await get_tree().physics_frame


func _beat_on(b: Node3D, n: int) -> void:
	for k in n:
		if not is_instance_valid(b):
			return          # (beaten, and gone while the way out it opened was being shown)
		GameState.clear_all_messages()
		ember._invuln = 1.0
		b.call("take_hit", ember, 1)
		await _frames(18)


# ---------------------------------------------------------------- the pipes, the works, and out over the canyon

func _set_hole(i: int, k: int, open: bool) -> void:
	if bool(f.flutes[i]["open"][k]) != open:
		await use(f.flutes[i]["its"][k], 2)


func _pipes() -> void:
	await arrive(ALL, TO_DRAFT)
	quiet()
	keys_match("with the updraft")
	# up from the lofts: the column gives out, the shelf is half-way, three beats do the rest
	await tp(Vector3(6.9, D2 + 0.1, 3.0), W)
	var a: float = deg_to_rad(222)
	var shelf := Vector3(cos(a) * 8.6, 18.4, sin(a) * 8.6)
	var up: bool = await fly(shelf, 2, 16.0, Vector3(0, 0, 0), D2 + 1.6)
	ok("the wind and two beats reach the shelf", up, "%s" % ember.global_position)
	await tp(shelf + Vector3(1.0, 0.1, 1.0), E)
	await _over_brink(Vector3(3.0, 0, 3.0), Vector3(-8.4, D3, 3.4))
	ok("and three more the pipes", ember.global_position.y > D3 - 0.3, "%s" % ember.global_position)
	var short: bool = false
	await tp(Vector3(-7.4, D2 + 0.1, 3.0), E)
	short = await fly(Vector3(-8.4, D3, 3.4), 3, 12.0, Vector3(0, 0, 0), D2 + 1.6)
	ok("without the shelf it cannot be done", not short, "%s" % ember.global_position)
	fresh()
	# the organ
	ok("the glasses begin wrong", f.note(0) == 4 and f.note(1) == 4 and f.note(2) == 4)
	ok("the air leaves by the first open hole", f.flutes[0]["winds"][0].on and not f.flutes[0]["winds"][2].on)
	await _set_hole(0, 0, false)
	await _set_hole(0, 2, false)
	ok("all shut, it is silent, and there is no wind", f.note(0) == 0 and not f.flutes[0]["winds"].any(func(w: Wind) -> bool: return w.on))
	await _set_hole(0, 3, true)
	ok("the longest way is the lowest note", f.note(0) == 1)
	await _frames(60)
	ok("the third flute stands on the floor with the others", absf(f._hole(2, 0).y - f._hole(0, 0).y) < 0.1)
	await _set_hole(2, 0, false)
	ok("the third flute sounds two", f.note(2) == 2, "%d" % f.note(2))
	await _set_hole(0, 1, true)
	await _set_hole(1, 0, false)
	ok("one flute has a cover in pieces", f.note(1) == 2 and not f.done("chord"), "%d" % f.note(1))
	await tp(f.ORG + Vector3(-4.0, 0.1, 0.5), W)
	await mend(f.b_lid)
	ok("held together, it covers", f.done("chord") or f.note(1) == 1, "%d" % f.note(1))
	await _frames(70)
	fresh()
	ok("the chord opens the door", f.done("chord") and f.is_open(f.chord_door))
	f.b_lid.crumble()
	await _frames(60)
	ok("which stays open when she lets go", f.is_open(f.chord_door))
	# the gusts
	await tp(Vector3(-28, D3 + 0.1, -21.0), N)
	ok("three breaths, one after another", f.gusts.size() == 3 and f.gusts[0].phase != f.gusts[1].phase)
	up = false
	for tries in 4:
		await _gust_climb()
		up = ember.global_position.y > D3 + 10.0
		if up:
			break
		await tp(Vector3(-30, D3 + 0.1, -25.0), W)
	ok("up on one, over two, over three, to the key", up, "%s" % ember.global_position)
	await open_chest(f.chest_k4)
	keys_match("key 4")
	ok("the works take it", await unlock("l_works"))
	keys_match("lock 4")
	# the works
	for k in [1, 2, 3]:
		await use(f.wheel_its[k], 90)
		fresh()
		await _frames(10)
		ok("wheel %d does not open the far vents" % (k + 1), not f.done("farvents") and not f.far_vents[0].open)
		await tp(Vector3(22.0, D3 + 0.1, 0), E, 5)
		await use(f.wheel_its[k], 2)
		await use(f.wheel_its[k], 2)
	# the trapdoor has nobody to drop once she has left the room
	await use(f.wheel_its[1], 2)
	await tp(Vector3(0, D3 + 0.1, 36.0), S, 100)
	ok("the trap wheel does not fetch her back from outside", ember.global_position.z > 30.0, "%s %s" % [f.here, ember.global_position])
	fresh()
	while f.turns[1] != 0:
		await use(f.wheel_its[1], 2)
	await use(f.wheel_its[0], 90)
	fresh()
	ok("the right wheel, turned the way its arrow goes, winds it the wrong way", f.turns[0] == 1 and not f.done("farvents"))
	await use(f.wheel_its[0], 90)
	fresh()
	ok("turned about, it opens them: three pairs of cogs", f.turns[0] == -1 and f.done("farvents") and f.far_vents[0].open and f.far_vents[1].open)
	ok("and the Windpipe stands higher", f.stage == 2 and f.segs[1].on)
	# out over the canyon
	await tp(Vector3(0, D3 + 0.1, 36.0), S)
	await _out_flight()
	ok("two far winds and a cross one, and she is on the stack", f.here == "stack" and ember.global_position.y > 30.5, "%s %s" % [f.here, ember.global_position])
	await use(f.line_it, 30)
	fresh()
	ok("the golden line", f.done("line"))
	await tp(f.STACK + Vector3(-3.0, 0.1, -4.0), N)
	await _back_flight()
	ok("and home again", f.here == "ledge" and ember.global_position.y > D3 - 0.5, "%s %s" % [f.here, ember.global_position])
	# falls
	var hearts: int = GameState.hearts
	for e: Array in [["ledge", Vector3(0, D3 + 0.1, 36.0), Vector3(0, 20, 48)], ["stack", f.STACK + Vector3(0, 0.1, 0), f.STACK + Vector3(16, -3, 0)], ["doorstep", Vector3(0, 0.1, 33.0), Vector3(0, -2, 50)]]:
		await tp(e[1], N, 10)
		await tp(e[2], N, 260)
		fresh()
		ok("a fall from the %s puts her back on it, unhurt" % e[0], f.here == e[0] and ember.is_on_floor() and GameState.hearts >= hearts, "%s %s" % [f.here, ember.global_position])
	# up the whole shaft from the bottom
	await tp(Vector3(5.6, D0 + 0.1, 1.0), W)
	up = await fly(Vector3(-8.4, D3, 1.0), 0, 24.0, Vector3(0, 0, 0), D3 + 1.4)
	ok("from the foot to the pipes on one wind", up, "%s" % ember.global_position)


## Off a ledge toward `by` first (out from under whatever is overhead), then up and across to `to`.
func _over_brink(by: Vector3, to: Vector3, hop: bool = false) -> void:
	GameState.clear_all_messages()
	_steer(by)
	Input.action_press("move_forward")
	for i in (0 if hop else 40):
		_steer(Vector3(by.x, 0, by.z))
		await get_tree().physics_frame
		if not ember.is_on_floor():
			break
	Input.action_press("jump")
	var used := 0
	for i in 900:
		GameState.clear_all_messages()
		var p: Vector3 = ember.global_position
		_steer(Vector3(by.x, 0, by.z) if p.y < to.y + 0.3 and used < 3 else to)
		if flat(p, by) < 0.6 and p.y < to.y + 0.3:
			Input.action_release("move_forward")
		else:
			Input.action_press("move_forward")
		if used < 3 and ember.gliding and ember.velocity.y < 0.6 and ember._open_t > 0.15:
			Input.action_release("jump")
			await _frames(3)
			Input.action_press("jump")
			used += 1
			await _frames(3)
		if ember.is_on_floor() and i > 40:
			break
		await get_tree().physics_frame
	for a: String in ["jump", "move_forward"]:
		Input.action_release(a)
	await _frames(20)


## The Gust Room: up on the first pipe's breath, across to the second, across to the third, and out to the chest.
func _gust_climb() -> void:
	var c: Array[Vector3] = [Vector3(-34.2, D3, -29.0), Vector3(-29.6, D3 + 4.0, -36.6), Vector3(-21.8, D3 + 7.2, -33.4)]
	var last: Vector3 = f.spot("gust", 352, 1.8, 10.4)
	await tp(c[0] + Vector3(0.4, 0.2, 0.4), W)
	for i in 400:            # wait for the start of a breath
		await get_tree().physics_frame
		if f.gusts[0].strength < 0.1:
			break
	for i in 400:
		await get_tree().physics_frame
		if f.gusts[0].strength > 0.3:
			break
	Input.action_press("jump")
	var k := 0
	for i in 1500:
		GameState.clear_all_messages()
		var p: Vector3 = ember.global_position
		var goal: Vector3 = c[k] if k < 3 else last
		_steer(goal)
		if flat(p, goal) > 0.6:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		if k == 0 and p.y > D3 + 5.6:
			k = 1
		elif k == 1 and p.y > D3 + 9.0 and flat(p, c[1]) < 1.6:
			k = 2
		elif k == 2 and p.y > D3 + 12.4 and flat(p, c[2]) < 1.6:
			k = 3
		var floor_: float = (goal.y + 1.2) if k < 3 else last.y + 0.8
		if k > 0 and p.y < floor_ and ember.gliding and ember.velocity.y < 0.6 and ember.beats > 0 and ember._open_t > 0.15:
			Input.action_release("jump")
			await _frames(3)
			Input.action_press("jump")
			await _frames(3)
		if k == 3 and flat(p, last) < 0.8:
			Input.action_release("jump")
		if i > 60 and ember.is_on_floor():
			break
		await get_tree().physics_frame
	for a: String in ["jump", "move_forward"]:
		Input.action_release(a)
	await _frames(20)


func _glide_leg(to: Vector3, till_y: float, near: float = 2.0) -> void:
	for i in 1500:
		GameState.clear_all_messages()
		Input.action_press("jump")
		var p: Vector3 = ember.global_position
		_steer(to)
		if flat(p, to) > 0.7:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		if flat(p, to) < near and p.y > till_y:
			break
		if p.y < to.y - 1.5 or (ember.is_on_floor() and i > 40):
			break
		var need: float = to.y + 1.2 + flat(p, to) * 0.29
		if p.y < need and ember.gliding and ember.velocity.y < 0.6 and ember.beats > 0 and ember._open_t > 0.15:
			Input.action_release("jump")
			await _frames(3)
			Input.action_press("jump")
			await _frames(3)
		await get_tree().physics_frame


func _out_flight() -> void:
	var a: Vector3 = f.OUT_VENTS[0]
	var b: Vector3 = f.OUT_VENTS[1]
	_steer(a)
	Input.action_press("move_forward")
	for i in 60:
		_steer(a)
		await get_tree().physics_frame
		if ember.global_position.z > 37.2 or not ember.is_on_floor():
			break
	Input.action_press("jump")
	await _frames(12)
	await _glide_leg(a + Vector3(0, 4, 0), 31.0)
	await _glide_leg(b + Vector3(0, 6, 0), 36.5)
	await _glide_leg(f.STACK + Vector3(-1.5, 0.3, -2.0), 90.0, 0.8)
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(60)


func _back_flight() -> void:
	var a: Vector3 = f.OUT_VENTS[0]
	var b: Vector3 = f.OUT_VENTS[1]
	Input.action_press("jump")
	await _frames(12)
	await _glide_leg(b + Vector3(0, 6, 0), 34.0)
	await _glide_leg(a + Vector3(0, 6, 0), 31.0)
	await _glide_leg(Vector3(0, D3 + 0.3, 34.0), 90.0, 0.8)
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(60)


# ---------------------------------------------------------------- the becalmed rooms, the weather kite, and Flick

func _still() -> void:
	await arrive(ALL, TO_WORKS)
	quiet()
	ok("no wind of any kind in the still rooms", Wind.at(get_tree(), Vector3(0, D3 + 3, -28)) == Vector3.ZERO and Wind.at(get_tree(), Vector3(0, D3 + 3, -56)) == Vector3.ZERO)
	await tp(Vector3(0, D3 + 0.1, -19.6), N)
	await _curtains()
	ok("over the first curtain, under the second, on three beats, without stopping", ember.global_position.z < -35.0 and ember.global_position.y > D3 - 0.4, "%s" % ember.global_position)
	await tp(Vector3(0, D3 + 0.1, -19.6), N)
	await _curtains(false)
	ok("...and by somebody who stops against the first curtain, and beats up it from there", ember.global_position.z < -35.0 and ember.global_position.y > D3 - 0.4, "%s" % ember.global_position)
	await tp(Vector3(0, D3 + 0.4, -24.0), N, 160)
	ok("fall, and it is only the floor below, or the one below that", f.here in ["ropes", "fledge"] and GameState.hearts == GameState.max_hearts, f.here)
	# the quiet room
	await tp(Vector3(0, D3 + 0.1, -48.8), N)
	await mend(f.b_mast)
	ok("the mast mends", f.b_mast.on)
	await tp(Vector3(0, D3 + 2.7, -56.0), N)
	ok("and can be stood on", ember.is_on_floor() and ember.global_position.y > D3 + 2.0, "%s" % ember.global_position)
	await _to_kite()
	ok("and from it the weather kite can be reached", ember.global_position.y > D3 + 7.5, "%s" % ember.global_position)
	await use(f.kite_it, 20)
	fresh()
	ok("the weather kite", f.done("kite"))
	await tp(Vector3(0, D3 + 0.4, -52.0), N, 240)
	fresh()
	ok("the hole in its floor hands her back", f.here == "quiet" and ember.is_on_floor(), "%s %s" % [f.here, ember.global_position])
	# the post
	var t: String = await use(f.fly_it)
	ok("no line, no flying", not f.done("kiteup") and t.contains("empty"))
	fresh()
	await tp(f.STACK + Vector3(0, 0.1, 0), N)
	await use(f.line_it, 10)
	fresh()
	await tp(Vector3(-5.6, D3 + 0.1, 7.6), N)
	await use(f.fly_it, 60)
	fresh()
	ok("kite and line, and it flies: low", f.done("kiteup") and f.weather.visible and f.bled() == 16)
	for e: Array in [[3], [2], [1, 2]]:
		for lv: int in e:
			await use(f.shutters[lv]["it"], 2)
		await _frames(420)
		ok("%d slats open is not the hook" % f.bled(), not f.done("hooked"), "%.1f" % f.weather.position.y)
		for lv: int in e:
			await use(f.shutters[lv]["it"], 2)
	await use(f.shutters[0]["it"], 2)
	await use(f.shutters[2]["it"], 2)
	await _frames(500)
	fresh()
	ok("ten is", f.bled() == 10 and f.done("hooked"), "%d" % f.bled())
	ok("and there is still a pin", not f.done("lid") and f.pin_it.enabled and f._lid.collision_layer != 0)
	await tp(Vector3(5.6, D3 + 0.1, -5.8), N)
	await use(f.pin_it, 2)
	for i in 600:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if f.done("lid") and not ember.frozen:
			break
	fresh()
	ok("somebody small sees to that", f.done("lid") and f._lid.collision_layer == 0 and not ember.frozen and ember.model.flick.visible)
	ok("the wind goes all the way up", f.stage == 3 and f.segs[2].on)
	await _frames(100)
	await tp(Vector3(5.6, D0 + 0.1, 1.0), W)
	var up: bool = await fly(Vector3(8.4, D4, 1.0), 0, 30.0, Vector3(0, 0, 0), D4 + 1.6)
	ok("foot to head of the Windpipe in one breath", up, "%s" % ember.global_position)


## Runs at something to climb, jumps by its face, catches the edge, pulls up.
func _hoist(to: Vector3, top: float) -> bool:
	var done_ := false
	for i in 420:
		var d: Vector3 = to - ember.global_position
		d.y = 0.0
		_steer(ember.global_position + d)
		Input.action_press("move_forward")
		if ember.is_on_floor() and ember.global_position.y > top - 0.12 and d.length() < 1.0:
			done_ = true
			break
		if ember.is_on_floor() and d.length() < 2.3 and i % 24 < 6:
			Input.action_press("jump")
		elif ember.velocity.y <= 0.0:
			Input.action_release("jump")
		GameState.clear_all_messages()
		await get_tree().physics_frame
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(12)
	return done_


## The Bunk Loft: up over the first curtain, down under the second.
func _curtains(quick: bool = true) -> void:
	Input.action_press("move_forward")
	Input.action_press("jump")
	var shut := false                # wings held shut, to drop between the curtains: let go once, and press once
	for i in 900:
		GameState.clear_all_messages()
		var p: Vector3 = ember.global_position
		_steer(p + Vector3(-p.x, 0, -3.0))
		var over: bool = p.z > -26.0
		var want: float = D3 + 4.8 if over else (D3 + 0.35 if p.z > -31.5 else D3 + 0.6)
		if over and p.y < D3 + 4.6 and p.z < -24.4:
			Input.action_release("move_forward")
		else:
			Input.action_press("move_forward")
		var drop: bool = not over and p.z > -31.6 and p.y > D3 + (1.6 if shut else 2.2)
		if drop != shut:
			shut = drop
			if shut:
				Input.action_release("jump")
			else:
				Input.action_press("jump")
		if shut:
			pass
		elif p.y < want and ember.gliding and ember.velocity.y < (6.5 if over and quick else 0.6) and ember.beats > 0 and ember._open_t > 0.15:
			Input.action_release("jump")
			await _frames(3)
			Input.action_press("jump")
			await _frames(3)
		if ember.is_on_floor() and i > 40:
			break
		await get_tree().physics_frame
	for a: String in ["jump", "move_forward"]:
		Input.action_release(a)
	await _frames(20)


func _to_kite() -> void:
	var to := Vector3(3.2, D3 + 7.9, -57.4)
	Input.action_press("jump")
	await _frames(3)
	var used := 0
	for i in 700:
		GameState.clear_all_messages()
		var p: Vector3 = ember.global_position
		_steer(to)
		# straight up beside it first, or she comes up under it
		if p.y > to.y + 0.1 or flat(p, to) > 2.9:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		if used < 3 and ember.gliding and ember.velocity.y < 0.6 and ember._open_t > 0.15:
			Input.action_release("jump")
			await _frames(3)
			Input.action_press("jump")
			used += 1
			await _frames(3)
		if flat(p, to) < 0.6:
			Input.action_release("jump")
		if ember.is_on_floor() and i > 40:
			break
		await get_tree().physics_frame
	for a: String in ["jump", "move_forward"]:
		Input.action_release(a)
	await _frames(20)


# ---------------------------------------------------------------- the top

func _crown() -> void:
	await arrive(ALL, TO_LID)
	quiet()
	keys_match("at the masthead")
	await tp(Vector3(7.6, D4 + 0.1, 0.0), E)
	await go(E, 220, func() -> bool: return ember.global_position.x > 24.0)
	ok("out on the Cloud Ledge", f.here == "cloud", f.here)
	ok("no wind out there yet", not f.w_out.on and not f.w_home.on)
	await tp(f.CLOUD + Vector3(8.6, 0.1, 0), E)
	await _spur_flight(f.SPUR + Vector3(-2.0, 0, 0))
	await _frames(200)
	fresh()
	ok("three beats alone are not enough", f.here == "cloud" and ember.is_on_floor(), "%s %s" % [f.here, ember.global_position])
	await tp(f.CLOUD + Vector3(2.0, 0.1, 0), N)
	await mend(f.b_out)
	fresh()
	ok("mended, the cowl sends a river of wind out", f.b_out.on and f.w_out.on)
	await tp(f.CLOUD + Vector3(8.6, 0.1, 0), E)
	await _spur_flight(f.SPUR + Vector3(-2.0, 0, 0))
	ok("which carries her to the Spur", f.here == "spur" and ember.is_on_floor(), "%s %s" % [f.here, ember.global_position])
	await open_chest(f.chest_k5)
	keys_match("key 5")
	await tp(f.SPUR + Vector3(-0.4, 0.1, -0.6), N)
	await mend(f.b_home)
	ok("mending the other turns the wind round", f.b_home.on and not f.b_out.on and f.w_home.on and not f.w_out.on)
	await tp(f.SPUR + Vector3(-4.6, 0.1, 0), W)
	await _spur_flight(f.CLOUD + Vector3(3.0, 0, 0))
	ok("and carries her home", f.here == "cloud" and ember.is_on_floor(), "%s %s" % [f.here, ember.global_position])
	# the hold lost half-way out
	await tp(f.CLOUD + Vector3(2.0, 0.1, 0), N)
	await mend(f.b_out)
	await tp(Vector3(54, D4 + 4.0, 0), E, 2)
	f.b_out.crumble()
	await _frames(500)
	fresh()
	ok("the hold lost over the canyon costs her nothing but the trip", f.here == "cloud" and ember.is_on_floor(), "%s %s" % [f.here, ember.global_position])
	ok("the last lock", await unlock("l_harp"))
	keys_match("lock 5")
	await tp(Vector3(0, D4 + 0.1, -9.8), N)


func _spur_flight(to: Vector3) -> void:
	_steer(to)
	Input.action_press("move_forward")
	for i in 80:
		_steer(to)
		await get_tree().physics_frame
		if not ember.is_on_floor() or absf(ember.global_position.x - (38.4 if to.x > 60 else 78.4)) < 0.6:
			break
	Input.action_press("jump")
	await _frames(14)
	for i in 1200:
		GameState.clear_all_messages()
		var p: Vector3 = ember.global_position
		_steer(to)
		var d: float = flat(p, to)
		Input.action_press("move_forward") if d > 0.8 else Input.action_release("move_forward")
		var need: float = to.y + 0.8 + d * 0.14
		if p.y < need and ember.gliding and ember.velocity.y < 0.6 and ember.beats > 0 and ember._open_t > 0.15:
			Input.action_release("jump")
			await _frames(3)
			Input.action_press("jump")
			await _frames(3)
		if d < 1.6:
			Input.action_release("jump")
		if ember.is_on_floor() and i > 40 or p.y < to.y - 9.0:
			break
		await get_tree().physics_frame
	for a: String in ["jump", "move_forward"]:
		Input.action_release(a)
	await _frames(30)


# ---------------------------------------------------------------- the hush

func _start_hush() -> void:
	await tp(Vector3(0, D4 + 0.1, -19.4), N, 6)
	for i in 30:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func _on_back(h: AerieHush) -> void:
	ember.global_position = Vector3(h.global_position.x, h.crown_y() + 0.5, h.global_position.z)
	ember.velocity = Vector3.ZERO


func _hush() -> void:
	await arrive(ALL, TO_HARP)
	quiet()
	await _start_hush()
	var h: AerieHush = f.boss
	ok("it wakes, and the door turns shut", f.boss_state == 1 and h.state != "sleep" and not bool(f.harp_door.get_meta("turned")))
	ok("every vent is stopped", h.unplugged() == 0)
	h._hurt = 0.0
	h.take_hit(ember, 3)
	ok("from the floor there is nothing to hit", h.hp == AerieHush.MAX_HP)
	# clear a vent with the sword, another with fire, a third by hatching on it
	var plug: Node3D = f.harp_vents[0].sitters[0]
	plug.call("take_hit", ember, 1)
	ok("one cut is not enough", f.harp_vents[0].blocked())
	plug.call("take_hit", ember, 1)
	await _fight(80)
	ok("two clear a vent", not f.harp_vents[0].blocked() and f.harp_vents[0].wind.on)
	get_tree().call_group("flare_target", "on_flare", f.harp_vents[1].global_position + Vector3(0, 0.5, 0))
	await _fight(70)
	ok("fire clears one at a lick", not f.harp_vents[1].blocked())
	# fly it: up the column and down on its neck
	var was0 := 0
	var landed := false
	for tries in 6:
		if h.unplugged() == 0:
			h.vents[0].sitters[0].call("_go")
			await _fight(60)
		var v: AerieKit.Vent
		for q in h.vents:
			if not q.blocked():
				v = q
		landed = await _dive_on(h, v)
		if landed:
			break
	ok("from the top of a column she can come down on its neck", landed, "hp %d at %s" % [h.hp, ember.global_position])
	# beat it down through the first stage
	await _stage_to(h, 2)
	ok("so much air gets in that it floats", h.stage == 2, "%d %s hp %d" % [h.stage, h.state, h.hp])
	ok("no stage is worth more than eight", h.hp == 16, "%d" % h.hp)
	# die LATE in it: everything goes back
	for i in 300:
		await _fight(1)
		if h.state == "float":
			break
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	await _frames(140)
	fresh()
	ok("beaten in the second stage, she wakes at the masthead, and it sleeps again", f.boss_state == 0 and h.hp == AerieHush.MAX_HP and h.stage == 1 and f.here in ["shaft4", "harp"] and bool(f.harp_door.get_meta("turned")), "%s %s %d" % [f.here, h.state, h.hp])
	await _start_hush()
	await _stage_to(h, 2)
	for i in 300:
		await _fight(1)
		if h.state == "float":
			break
	_on_back(h)
	await _fight(12)
	was0 = h.hp
	h.take_hit(ember, 2)
	ok("floating, it is as tight as a drum", h.hp == was0 and h.stage == 2)
	# the egg, sent up a vent that the thing is lying over like a lid
	await _egg_up(h)
	ok("the egg goes up the wind and sticks in it", h.state == "full", h.state)
	fresh()
	await _press_quiet("egg")
	await _fight(50)
	ok("hatched in there, she lets the air out", h.bursts == 1 and h.state == "burst" and flat(ember.global_position, h.global_position) > 2.0 and f.boss_state == 1, "%s %s" % [h.state, ember.global_position])
	var was: int = h.hp
	await _beat_on(h, 5)
	ok("flat, it can be hit from anywhere, for three", was - h.hp == 3, "%d -> %d" % [was, h.hp])
	# stuck in it and called home; stuck in it and forgotten
	for way in 2:
		for i in 500:
			await _fight(1)
			if h.state == "float":
				break
		await _egg_up(h)
		ok("up it goes again", h.state == "full", h.state)
		if way == 0:
			await _press_quiet("egg", 45)
			await _fight(30)
			ok("called home out of it, the egg comes", egg() == null and h.state != "full", h.state)
		else:
			await _fight(620)
			ok("forgotten in there, it is handed back", h.state != "full" and egg() != null and egg().visible and egg().global_position.y > D4 - 0.5, "%s" % h.state)
	if egg() != null:
		egg().take_back()
	await _stage_to(h, 3)
	ok("then it wraps itself round everything", h.stage == 3 and h.hp == 8, "%d %d" % [h.stage, h.hp])
	await _fight(200)
	ok("and there is no wind at all", h.unplugged() == 0 and Wind.at(get_tree(), Vector3(0, D4 + 4, -24)) == Vector3.ZERO)
	# die LATE: in the third stage, holding the cowl
	await tp(Vector3(0, D4 + 0.1, -21.0), N, 4)
	await _mend_cowl()
	ok("the great cowl can be mended from the floor", f.b_great.on)
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	await _frames(140)
	fresh()
	ok("beaten in the third stage with the cowl in her hold: all as it was", f.boss_state == 0 and h.stage == 1 and not f.b_great.on and not f.b_great.enabled and not h.gale.on, "%d %s" % [h.stage, h.state])
	await _start_hush()
	await _stage_to(h, 2)
	await _stage_to(h, 3)
	await _fight(200)
	for round_ in 3:
		await tp(Vector3(0, D4 + 0.1, -21.0), N, 4)
		await _mend_cowl()
		if round_ == 0:
			await _fight(30)
			f.b_great.crumble()
			await _fight(100)
			ok("let go too soon, the dust comes down again", h.state == "pall" and h._windy < 0.1, "%s %.2f" % [h.state, h._windy])
			await _mend_cowl()
		for i in 400:
			await _fight(1)
			if h.state == "bare":
				break
		ok("the canyon strips it to the hand (%d)" % (round_ + 1), h.state == "bare" and h._core.visible)
		was = h.hp
		await _fly_core(h)
		ok("she can fly up to it on the gale and strike it", h.hp < was, "%d -> %d" % [was, h.hp])
		await _beat_on(h, 5)
		var left: int = h.hp if is_instance_valid(h) else 0          # (the last blow: it fades away while the way out is shown)
		ok("and that is worth %d" % mini(3, was), was - left == mini(3, was), "%d -> %d" % [was, left])
		if left > 0:
			for i in 400:
				await _fight(1)
				if h.state == "pall":
					break
			ok("it takes the cowl to pieces and covers itself up", h.state == "pall" and not f.b_great.on)
	var hearts: int = GameState.max_hearts
	await _frames(30)
	fresh()
	ok("it lets go", f.boss_state == 3 and GameState.flag("aerie_boss") and hearts == 9, "%d hearts" % hearts)
	await _frames(300)
	fresh()
	ok("the harp's vents all blow, and the doors are open", h == null or not is_instance_valid(h) or h.state == "gone")
	ok("the way on", f.is_open(f.out_door) and bool(f.harp_door.get_meta("turned")))
	await tp(Vector3(0, D4 + 0.1, -47.4), N)
	await go(N, 300, func() -> bool: return f.here == "loft" and ember.global_position.z < -56.0)
	ok("the sail-maker's loft", f.here == "loft", f.here)
	await tp(f.exit_it.global_position + Vector3(-0.8, -0.9, 0), E)
	ok("a way out", GameState.prompt_text.begins_with("Step out"), GameState.prompt_text)
	await enter_again()
	ok("it is not there twice", f.boss == null and f.is_open(f.out_door) and f.harp_vents[0].wind.on)


func _fight(n: int) -> void:
	for i in n:
		GameState.clear_all_messages()
		ember._invuln = 0.5
		GameState.heal_full()
		await get_tree().physics_frame


func _press_quiet(a: String, hold: int = 3) -> void:
	Input.action_press(a)
	await _fight(hold)
	Input.action_release(a)
	await _fight(3)


func _egg_down() -> void:
	await _fight(20)
	if egg() == null:
		await _press_quiet("egg")
		await _fight(10)


## Sets the egg on a vent, and waits with it until the thing drifts over.
func _egg_up(h: AerieHush) -> void:
	var v: AerieKit.Vent = null
	for q in h.vents:
		if not q.blocked():
			v = q
	if egg() != null:
		egg().take_back()
		await _fight(2)
	var at: Vector3 = v.global_position
	await tp(at + Vector3(0, 0.15, 0.62), N, 4)
	await _egg_down()
	await _fight(60)
	var out: Vector3 = (at - Vector3(0, at.y, -32.5)) * Vector3(1, 0, 1)
	for i in 1500:
		await _fight(1)
		ember.global_position = at + out.normalized() * 2.6 + Vector3(0, 0.1, 0)
		if h.state in ["drop", "flat", "yawn"]:
			h._timer = minf(h._timer, 0.1)
		if h.state == "full":
			break


func _mend_cowl() -> void:
	for tries in 4:
		if f.b_great.on:
			return
		var at: Vector3 = f.b_great.to_global(f.b_great.centre) - ember.global_position - Vector3(0, 1.35, 0)
		rig.yaw = atan2(-at.x, -at.z)
		rig.pitch = 0.35
		await _fight(26)
		await _press_quiet("rekindle")
		await _fight(66)
	rig.pitch = -0.2


## Rides a vent's column and comes down on the thing's neck with the jump strike. True if it felt it.
func _dive_on(h: AerieHush, v: AerieKit.Vent) -> bool:
	var was: int = h.hp
	await tp(v.global_position + Vector3(0, 0.3, 0), N, 4)
	Input.action_press("jump")
	var going := false
	for i in 900:
		await _fight(1)
		Input.action_press("jump")
		var p: Vector3 = ember.global_position
		if not going and p.y > h.crown_y() + 4.4:
			going = true
		var goal: Vector3 = h.global_position if going else v.global_position
		_steer(goal)
		if flat(p, goal) > 0.8:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		if going and flat(p, h.global_position) < 2.4 and p.y > h.crown_y():
			Input.action_release("jump")
			await _press_quiet("attack")
			for j in 60:
				await _fight(1)
				if h.hp < was:
					break
			break
		if i > 60 and ember.is_on_floor() and going:
			break
	for a: String in ["jump", "move_forward", "attack"]:
		Input.action_release(a)
	return h.hp < was


## Hits it on the neck until the next stage begins.
func _stage_to(h: AerieHush, stage: int) -> void:
	for i in 9000:
		await _fight(1)
		if h.stage >= stage:
			return
		if h.stage == 2 and h.state == "float":          # (as if it had just dropped, and missed)
			h.global_position.y = D4
			h.state = "flat"
			h._timer = 3.4
			await _fight(20)
		if h.state in ["drowse", "flat"] and h._on_it <= 0.0 and i % 5 == 0:
			for k in 4:
				_on_back(h)
				await _fight(17)
				h.take_hit(ember, 1)
			ember.global_position = Vector3(12, D4 + 0.2, -22)


func _fly_core(h: AerieHush) -> void:
	await tp(Vector3(f.HARP.x, D4 + 0.3, -25.0), N, 4)
	Input.action_press("jump")
	var was: int = h.hp
	for i in 700:
		await _fight(1)
		if h.state != "bare" or h.hp < was:
			break
		var p: Vector3 = ember.global_position
		var c: Vector3 = h._core.global_position
		if p.y < c.y + 2.2:                       # (carried up past it, she folds her wings and comes down to it again)
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		_steer(c)
		Input.action_press("move_forward") if flat(p, c) > 0.5 else Input.action_release("move_forward")
		if flat(p, c) < 2.0 and p.y > c.y - 0.6 and p.y < c.y + 2.6:
			Input.action_release("jump")
			await _press_quiet("attack")
			await _fight(26)
	for a: String in ["jump", "move_forward", "attack"]:
		Input.action_release(a)


# ---------------------------------------------------------------- what is kept, and keys at every stage

func _keep() -> void:
	var chain: Array = TO_LID + ["k5", "l_harp"]
	var keys := {"k1": 1, "k2": 1, "k3": 1, "k4": 1, "k5": 1, "l_lungs": -1, "l_sails": -1, "l_dry": -1, "l_works": -1, "l_harp": -1}
	var held := 0
	for n in chain.size():
		if not chain[n] in keys and not chain[n] in ["wind", "kites", "patches", "farvents", "hooked", "lid", "chord", "loftgate", "ballast", "kite"]:
			continue
		var marks: Array = chain.slice(0, n + 1)
		held = 0
		for m: String in marks:
			held += int(keys.get(m, 0))
		await arrive(ALL if marks.has("patches") else BEFORE, marks)
		ok("coming back with \"%s\" done: %d keys in hand" % [chain[n], held], GameState.keys == held and GameState.keys + f.keys_left() == f.locks_left(), "%d" % GameState.keys)
	# all the state that can be looked at
	quiet()
	ok("doors stand as they were left", f._locks.all(func(e: Dictionary) -> bool: return f.is_open(e["door"])))
	ok("the weathercock door", bool(f.cock.get_meta("turned")) and absf(angle_difference(f.cock.rotation.y, PI * 0.5)) < 0.1)
	ok("gates that were wound up are up", not is_instance_valid(f.slat_gate) and not is_instance_valid(f.foot_gate) and f.loft_gate.position.y > D2 + 3.0)
	ok("the kites fly as the chart has them", f._kites_right() and f.chest_k3.visible)
	ok("no lull has crept back", f.lung_lulls.is_empty() and f.lung_vents[0].wind.on)
	ok("the chord door", f.is_open(f.chord_door))
	ok("the column stands its full height", f.stage == 3 and f.segs.all(func(w: Wind) -> bool: return w.on))
	ok("the lid", f._lid.collision_layer == 0)
	ok("the weather kite is on its hook", f.weather.visible and absf(f.weather.position.y - (f.KITE_TOP - f.BAND * f.HOOK)) < 0.3)
	ok("the far vents", f.far_vents[0].open and f.far_vents[1].open)
	# half-done things come back whole: hooked, but the pin not pulled
	await arrive(ALL, TO_LID.filter(func(x: String) -> bool: return x != "lid"))
	quiet()
	ok("hooked and not yet pulled, the pin can still be reached for", f.pin_it.enabled and f.stage == 2)
	# key taken from the ledge and the gate not wound: she can fall down, and the flue still works
	await arrive(BEFORE, ["cock", "ventgate", "k1"])
	quiet()
	ok("the key taken and the gate forgotten: the vane stands so that she can go back up", f.flue_east and is_instance_valid(f.foot_gate) and f.foot_gate_it.enabled)
	# the egg left in odd places does not go wrong
	for at: Vector3 in [Vector3(0, D2 + 0.3, -27.0), Vector3(-34, D2 + 0.3, 7.0), Vector3(0, 0.3, 45.0), Vector3(0, D3 + 0.3, -56.0)]:
		await tp(Vector3(8.4, D2 + 0.1, 0), N, 4)
		await press("egg")
		if egg() != null:
			egg().global_position = at
		await _frames(420)
		GameState.clear_all_messages()
		var there: Vector3 = egg().global_position if egg() != null else Vector3.INF
		if egg() != null:
			await hatch()
			await _frames(300)
		fresh()
		ok("an egg let fall at (%d, %d, %d) is never the end of her" % [at.x, at.y, at.z], ember.is_on_floor() and f.here != "" and f.room_at(ember.global_position) != "", "%s, she at %s in %s" % [there, ember.global_position, f.here])
		if egg() != null:
			egg().take_back()
	# respawning anywhere puts her on her feet
	var bad: Array[String] = []
	for r in f.room_list:
		if r.back == Vector3.INF:
			bad.append(r.id + " has no place to come back to")
			continue
		await tp(r.back, N, 30)
		if not ember.is_on_floor() or f.room_at(ember.global_position) != {"dry": "sails", "harp": "shaft4"}.get(r.id, r.id):
			bad.append("%s: %s in %s" % [r.id, ember.global_position, f.room_at(ember.global_position)])
	ok("a fall in any room comes back to a floor in it", bad.is_empty(), str(bad))
	# finishing it
	f.debug_complete()
	ok("debug_complete gives and marks it all", GameState.has_item("updraft") and GameState.flag("aerie_done") and GameState.flag("aerie_boss"))


# ---------------------------------------------------------------- things stand on things (see tools/test_rest.gd)

func _rest() -> void:
	for marks: Array in [[], TO_LID]:
		await arrive(ALL, marks)
		await _frames(30)
		for r in f.room_list:
			r.node.visible = true
		var things: Array = []
		_gather(f, things)
		var bad: Array[String] = []
		for t: Node3D in things:
			var why: String = _look(t)
			if why != "":
				bad.append("%s at (%.1f, %.1f, %.1f): %s" % [t.get_script().get_global_name(), t.global_position.x, t.global_position.y, t.global_position.z, why])
		ok("%d things, all standing on something" % things.size(), bad.is_empty() and things.size() > 40)
		for b in bad:
			print("        ", b)
	# no board, lever or other thing to use is inside a wall or out of reach
	var bad: Array[String] = []
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if not f.is_ancestor_of(it) or (not it.enabled and it.prompt.begins_with("Unlock")) or it.get_parent() is Chest or it.get_parent() is AerieHush:
			continue
		var found := false
		var space := it.get_world_3d().direct_space_state
		for k in 48:
			var a: float = TAU * (k % 16) / 16.0
			var d: float = [0.5, 1.0, 1.5][k / 16]
			var p: Vector3 = it.global_position + Vector3(cos(a), 0, sin(a)) * d
			var ray := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.4, 0), p - Vector3(0, 2.2, 0), 1)
			ray.exclude = [ember.get_rid()]
			var hit: Dictionary = space.intersect_ray(ray)
			if hit.is_empty():
				continue
			var stand: Vector3 = hit["position"]
			var q := PhysicsShapeQueryParameters3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = 0.24
			cap.height = 1.6
			q.shape = cap
			q.transform = Transform3D(Basis.IDENTITY, stand + Vector3(0, 0.88, 0))
			q.collision_mask = 5
			q.exclude = [ember.get_rid()]
			if space.intersect_shape(q, 1).is_empty() and it.global_position.distance_to(stand + Vector3(0, 0.9, 0)) < it.reach:
				found = true
				break
		if not found:
			bad.append("\"%s\" at %s" % [it.prompt, it.global_position])
	ok("everything with a prompt can be stood beside", bad.is_empty(), str(bad))


func _gather(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Pot or c is Chest or c is FireTarget or c is EggPlate or c is AerieLull or c is Cinderling:
			if (c as Node3D).is_visible_in_tree():
				out.append(c)
		_gather(c, out)


func _look(t: Node3D) -> String:
	var space := t.get_world_3d().direct_space_state
	var skip: Array[RID] = []
	if t is CollisionObject3D:
		skip.append((t as CollisionObject3D).get_rid())
	for c in t.find_children("*", "CollisionObject3D", true, false):
		skip.append((c as CollisionObject3D).get_rid())
	for c in f.find_children("*", "CharacterBody3D", true, false):
		skip.append((c as CollisionObject3D).get_rid())
	var at: Vector3 = t.global_position
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.45, 0), at - Vector3(0, 6.0, 0), 5)
	q.exclude = skip
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return "nothing under it for six metres"
	var gap: float = at.y - (hit["position"] as Vector3).y
	if gap > 0.16:
		return "hangs %.2f m above what is under it" % gap
	if gap < -0.22:
		return "sunk %.2f m into what is under it" % -gap
	var p := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.10
	p.shape = ball
	p.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.55, 0))
	p.collision_mask = 1
	p.exclude = skip
	for h: Dictionary in space.intersect_shape(p, 4):
		if not (h["collider"] is CharacterBody3D):
			return "its middle is inside something solid"
	return ""


# ---------------------------------------------------------------- pictures

func _arg(args: PackedStringArray, key: String, or_: String = "") -> String:
	for a in args:
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return or_


func _save(name_: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/aerie_%s.png" % name_)
	print("saved aerie_%s.png   fps %d  room %s" % [name_, Engine.get_frames_per_second(), f.here])


## A free camera on the finished place. marks= says what has been done already.
func _peek(args: PackedStringArray) -> void:
	var marks: Array = Array(_arg(args, "marks").split(",", false))
	if args.has("lid"):
		marks += TO_LID
	elif args.has("works"):
		marks += TO_WORKS
	elif args.has("lofts"):
		marks += TO_LOFTS
	await arrive(ALL, marks)
	quiet()
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = float(_arg(args, "fov", "60"))
	cam.far = 700.0
	add_child(cam)
	var n := 0
	var names: PackedStringArray = _arg(args, "name", "peek").split(",")
	for a in args:
		if not a.begins_with("eye="):
			continue
		var e: PackedFloat64Array = a.substr(4).split_floats(",")
		var at := Vector3(e[0], e[1], e[2])
		ember.frozen = true
		if not args.has("her"):
			ember.visible = false
			ember.global_position = Vector3(e[6], e[7], e[8]) if e.size() > 8 else at
		var keep: Vector3 = ember.global_position
		cam.look_at_from_position(at, Vector3(e[3], e[4], e[5]))
		cam.make_current()
		for i in 50:
			ember.global_position = keep
			ember.velocity = Vector3.ZERO
			GameState.clear_all_messages()
			f._whisked = 0
			await get_tree().physics_frame
		await _save(names[mini(n, names.size() - 1)] if n < names.size() else "peek%d" % n)
		n += 1


func _shots(args: PackedStringArray) -> void:
	var only: String = _arg(args, "only")
	# name, where she stands, which way the camera looks, pitch, what is held whole, what has been done
	var list: Array = [
		["01_doorstep", Vector3(1.5, 0.1, 35.6), N, -0.05, "", 0], ["02_cowl", Vector3(3.0, 0.1, 31.0), N - 0.7, -0.05, "", 0], ["03_doorstep_out", Vector3(0, 0.1, 25.0), S + 0.2, -0.08, "", 0],
		["04_windpipe", Vector3(0, 0.1, 9.4), N, 0.10, "", 0], ["05_windpipe_up", Vector3(0, 0.1, 8.6), N, 0.48, "", 1], ["06_lodge", Vector3(20.6, 0.1, 0.5), E, -0.12, "", 0], ["07_fledge", Vector3(0, 0.1, -19.6), N, 0.05, "", 0],
		["08_foot", Vector3(7.6, D0 + 0.1, 3.0), W + 0.3, -0.05, "", 1], ["09_vents", Vector3(19.4, D0 + 0.1, 1.0), E, -0.05, "", 0], ["10_vents_back", Vector3(36.0, D0 + 0.1, 2.0), W, -0.08, "", 0],
		["11_slats", Vector3(35.4, D0 + 0.1, -23.0), W + 0.3, -0.08, "", 0], ["12_flue", Vector3(3.0, D0 + 0.1, -22.0), N + 0.15, 0.05, "", 0], ["13_lungs", Vector3(-19.4, D0 + 0.1, 2.0), W, 0.02, "", 0],
		["14_feather", Vector3(-19.4, D2 + 0.1, 1.0), W, -0.10, "", 1], ["15_feather_reeds", Vector3(-30.0, D2 + 3.0, -5.6), E - 0.3, -0.18, "", 1], ["16_kites", Vector3(0, D2 + 0.1, 20.6), S, 0.02, "", 1], ["17_kite_chart", Vector3(-3.4, D2 + 0.1, 24.8), W - 0.75, 0.02, "", 1],
		["18_kite_window", Vector3(2.6, D2 + 0.1, 31.0), S - 0.45, 0.16, "", 1], ["19_sails", Vector3(18.6, D2 + 0.1, 1.0), E, 0.0, "", 1], ["20_sails_full", Vector3(20.0, D2 + 0.1, 3.0), E + 0.5, 0.05, "b_sail", 1],
		["21_dry", Vector3(28, D2 + 0.1, -18.0), N, 0.05, "", 2], ["22_ropes", Vector3(0, D2 + 0.1, -16.6), N, -0.1, "", 2], ["23_harness", Vector3(-20.0, D2 + 0.1, -37.6), W, -0.05, "", 2],
		["24_windpipe3", Vector3(8.0, D3 + 0.1, 3.0), W + 0.2, -0.15, "", 3], ["25_organ", Vector3(-18.6, D3 + 0.1, 0.5), W, 0.05, "", 3], ["26_organ_door", Vector3(-27.0, D3 + 0.1, -1.4), N, 0.12, "", 3], ["27_gust", Vector3(-28, D3 + 0.1, -20.0), N, 0.12, "", 3],
		["28_works", Vector3(18.4, D3 + 0.1, 0.5), E, 0.05, "", 3], ["29_works_wheels", Vector3(31.0, D3 + 0.1, 0.0), E, 0.05, "", 3], ["30_works_winch", Vector3(23.6, D3 + 0.1, 2.0), S + 0.7, -0.1, "", 3],
		["31_ledge", Vector3(-3.0, D3 + 0.1, 29.0), S + 1.05, 0.0, "", 3], ["32_ledge_back", Vector3(0, D3 + 0.1, 36.4), N, 0.1, "", 3], ["33_stack", Vector3(60.0, 31.1, 46.6), S - 0.3, -0.12, "", 3], ["34_stack_back", Vector3(63.5, 31.1, 52.0), W - 0.2, -0.05, "", 3],
		["35_bunks", Vector3(0, D3 + 0.1, -16.8), N, 0.0, "", 3], ["36_quiet", Vector3(0, D3 + 0.1, -47.8), N, 0.08, "", 3], ["37_quiet_mast", Vector3(0, D3 + 0.1, -47.8), N, 0.10, "b_mast", 3],
		["38_mast", Vector3(-6.6, D4 + 0.1, 5.4), N - 0.5, 0.0, "", 4], ["39_cloud", Vector3(21.0, D4 + 0.1, 0.5), E, -0.03, "b_out", 4], ["40_spur", Vector3(81.6, 38.1, 1.0), E - 0.1, -0.12, "", 4], ["41_spur_back", Vector3(86.0, 38.1, 0.0), W, -0.02, "b_home", 4],
		["42_harp", Vector3(0, D4 + 0.1, -18.0), N, 0.05, "", 5], ["43_loft_end", Vector3(0, D4 + 0.1, -55.6), N, 0.0, "", 5], ["44_way_out", Vector3(-2.6, D4 + 0.1, -62.0), E, 0.0, "", 5]]
	var sets: Array = [["cock"], TO_LOFTS + ["k2", "kites"] if args.has("solved") else TO_LOFTS, TO_DRAFT.filter(func(x: String) -> bool: return x != "patches"), TO_DRAFT, TO_LID, TO_LID + ["k5", "l_harp"]]
	var now := -1
	for e: Array in list:
		if only != "" and not str(e[0]).contains(only):
			continue
		if int(e[5]) != now:
			now = e[5]
			await arrive(ALL, sets[now])
			quiet()
			f.dry_state = 2
			f.boss_state = 3
		if Broken.held != null:
			Broken.held.set_whole(false)
			Broken.held = null
		if str(e[4]) != "":
			var b: Broken = f.get(e[4])
			b.set_whole(true)
			b.mended.emit(true)
		rig.pitch = e[3]
		await tp(e[1], e[2], 60)
		await _save(e[0])


func _cam_at(at: Vector3, to: Vector3, name_: String) -> void:
	if _free == null:
		_free = Camera3D.new()
		_free.fov = 50.0
		_free.far = 700.0
		add_child(_free)
	_free.look_at_from_position(at, to)
	_free.make_current()
	await _save(name_)


var _free: Camera3D


## Holds a creature in one state for a while (its clock is not let run out), then takes its picture.
func _pose(b: Node3D, state: String, frames: int, at: Vector3, to: Vector3, name_: String, each: Callable = Callable()) -> void:
	b.set("state", state)
	for i in frames:
		b.set("_timer", 1.5)
		b.set("st", 0.2)
		ember._invuln = 0.5
		GameState.clear_all_messages()
		if each.is_valid():
			each.call()
		await get_tree().physics_frame
	await _cam_at(at, to, name_)


func _action_shots(args: PackedStringArray) -> void:
	var only: String = _arg(args, "only")
	main.hud.visible = false
	if only == "" or only == "lull":
		await arrive(ALL, TO_LOFTS)
		quiet()
		main.hud.visible = false
		await tp(Vector3(-28, D0 + 0.1, 3.0), W, 10)
		var l := AerieLull.new()
		l.position = Vector3(-28, D0 + 0.05, -1.0)
		f.add_child(l)
		await _frames(20)
		l.rotation.y = 0.4
		var c := Vector3(-28, D0 + 0.8, -1.0)
		for e: Array in [["idle", 60], ["rear", 40], ["flat", 30]]:
			l.set_physics_process(true)
			l.go(e[0])
			for i in int(e[1]):
				l.st = 0.2
				ember.global_position = Vector3(-28, D0 + 0.1, 4.0) if e[0] != "idle" else Vector3(-20, D0 + 0.1, 8.4)
				await get_tree().physics_frame
			await _cam_at(c + Vector3(1.6, 0.9, 3.4), c, "act_lull_" + str(e[0]))
		l.queue_free()
	if only == "" or only == "patches":
		await arrive(BEFORE, TO_DRAFT.filter(func(x: String) -> bool: return x != "patches"))
		quiet()
		main.hud.visible = false
		await tp(Vector3(28, D2 + 0.1, -20.5), N, 10)
		await _frames(40)
		GameState.clear_all_messages()
		var b: AeriePatches = f.patches
		await _frames(30)
		var c := Vector3(28, D2, -29)
		var hold := func() -> void:
			ember.global_position = Vector3(28, D2 + 0.1, -22.0)
			ember.velocity = Vector3.ZERO
		await _pose(b, "circle", 150, c + Vector3(-6, 3.0, 8), c + Vector3(1, 3.4, 0), "act_patches_circle", hold)
		await _pose(b, "aim", 30, ember.global_position + Vector3(3.0, 1.6, 4.0), b.global_position, "act_patches_aim", hold)
		b.global_position = c + Vector3(0, 0.6, 1.8)
		await _pose(b, "tangled", 40, c + Vector3(3.2, 2.4, 5.0), c + Vector3(0, 0.4, 0.8), "act_patches_tangled", hold)
		b._hurt = 0.0
		b.hp = 1
		b.take_hit(ember, 1)
		for i in 240:
			GameState.clear_all_messages()
			await get_tree().physics_frame
		await _cam_at(b.global_position + Vector3(2.0, 1.6, 3.0), b.global_position, "act_patches_folded")
	if only == "" or only == "hush":
		await arrive(ALL, TO_HARP)
		quiet()
		main.hud.visible = false
		var c := Vector3(0, D4, -32.5)
		await tp(Vector3(0, D4 + 0.1, -13.0), N, 10)
		var h: AerieHush = f.boss
		await _frames(60)
		await _cam_at(c + Vector3(5.0, 3.2, 9.5), c + Vector3(0, 1.8, 0), "act_hush_sleep")
		await tp(Vector3(2, D4 + 0.1, -20.0), N, 10)
		await _frames(30)
		GameState.clear_all_messages()
		var hold := func() -> void:
			ember.global_position = Vector3(1.5, D4 + 0.1, -23.6)
			ember.velocity = Vector3.ZERO
			h.rotation.y = 0.0
			h._on_it = 0.0
		var front := c + Vector3(4.5, 2.6, 10.5)
		var look := c + Vector3(0, 1.9, 0)
		await _pose(h, "drowse", 120, front, look, "act_hush_drowse", hold)
		await _pose(h, "pat_up", 40, front, look, "act_hush_pat_up", hold)
		h._show_mark(Vector3(1.5, D4, -23.6), 2.5, 1.0)
		await _cam_at(c + Vector3(2.0, 4.6, 17.0), c + Vector3(1.0, 0.8, 5.0), "act_hush_mark")
		h._aim = Vector3(1.5, D4, -25.0)
		await _pose(h, "pat", 14, front, look, "act_hush_pat", hold)
		await _pose(h, "shrug", 30, front, look, "act_hush_shrug", hold)
		await _cam_at(c + Vector3(3.0, 7.2, -6.5), c + Vector3(0, 3.0, 0.4), "act_hush_nape")
		h.stage = 2
		await _pose(h, "lift", 150, front + Vector3(2, 0, 3), c + Vector3(0, 5.0, 0), "act_hush_lift", hold)
		await _pose(h, "float", 60, front + Vector3(2, 0, 3), c + Vector3(0, 5.0, 0), "act_hush_float", hold)
		h.global_position = c
		await _pose(h, "flat", 60, front, look, "act_hush_flat", hold)
		h._hints["yawn"] = true
		h._timer = 4.0
		await _pose(h, "yawn", 100, front, look, "act_hush_yawn", hold)
		h.global_position = c + Vector3(0, 6, 0)
		var eg := PhoenixEgg.new()
		f.add_child(eg)
		await _pose(h, "full", 60, front + Vector3(2, -0.6, 3), c + Vector3(0, 5.0, 0), "act_hush_full", hold)
		eg.take_back()
		h.global_position = c
		await _pose(h, "burst", 60, front, look, "act_hush_burst", hold)
		h.stage = 3
		h.global_position = c
		await _pose(h, "pall", 90, front + Vector3(2, 1, 3), look, "act_hush_pall", hold)
		f.b_great.enabled = true
		f.b_great.set_whole(true)
		h._bare(true)
		h._windy = 1.0
		h._hints["bare"] = true
		await _pose(h, "bare", 120, c + Vector3(2.2, 6.6, 4.6), c + Vector3(0, 5.5, 0), "act_hush_bare", hold)
		await _cam_at(c + Vector3(6.0, 4.0, 14.0), c + Vector3(0, 7.0, -6.0), "act_hush_gale")
	if only == "" or only == "sky":
		main.hud.visible = true
		await arrive(ALL, TO_LID.filter(func(x: String) -> bool: return x != "lid"))
		quiet()
		rig.camera.make_current()
		await tp(Vector3(6.6, D3 + 0.1, 5.0), W, 60)
		rig.pitch = -0.35
		rig.yaw = W + 0.9
		await _frames(30)
		await _save("act_weather_kite")
		await tp(Vector3(5.4, D3 + 0.1, -5.6), S + 0.9, 20)
		rig.pitch = 0.30
		await use(f.pin_it, 2)
		for i in 400:
			GameState.clear_all_messages()
			await get_tree().physics_frame
			if f._flick != null and is_instance_valid(f._flick) and f._flick.global_position.y > 28.6:
				break
		await _save("act_flick_flies")
		for i in 300:
			GameState.clear_all_messages()
			await get_tree().physics_frame
		await tp(Vector3(5.6, D0 + 0.1, 1.0), W)
		Input.action_press("jump")
		for i in 200:
			GameState.clear_all_messages()
			_steer(Vector3.ZERO)
			Input.action_press("move_forward")
			await get_tree().physics_frame
			if ember.global_position.y > 14.0:
				break
		rig.pitch = 0.1
		await _frames(8)
		await _save("act_windpipe_ride")
		await tp(f.OUT_VENTS[0] + Vector3(0, 9, 0), E, 2)
		Input.action_press("move_forward")
		for i in 50:
			GameState.clear_all_messages()
			_steer(f.OUT_VENTS[1])
			await get_tree().physics_frame
		rig.pitch = -0.25
		await _frames(10)
		await _save("act_out_flight")
		Input.action_release("jump")
		Input.action_release("move_forward")
