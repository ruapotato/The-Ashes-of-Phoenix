extends Node
## Walks the whole critical path of the Pyre Forge and prints PASS / FAIL for every stage.
## Usage: ./godot --path . res://tools/test_forge.tscn -- play

const OUT := "res://screens/"
const N := 0.0             # rig yaw that makes "forward" north / west / south / east
const W := PI / 2.0
const S := PI
const E := -PI / 2.0

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: Forge
var fails := 0
var passes := 0
var keys_found := 0
var locks_opened := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if OS.get_cmdline_user_args().has("race"):
		await _race()
	elif OS.get_cmdline_user_args().has("cinder"):
		await _boot_plain()
		await _cinder()
		print("RESULT: %d passed, %d failed" % [passes, fails])
	else:
		await _run()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## The camera has gone to show what has just opened: the door only moves when it is done looking (as in play).
func _reveals() -> void:
	var k := 0
	while Reveal.busy > 0 and k < 900:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		k += 1


func _shot(file: String) -> void:
	GameState.clear_all_messages()
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + file)
	print("   saved ", file)


func ok(label: String, cond: bool, note: String = "") -> void:
	if cond:
		passes += 1
	else:
		fails += 1
	print("%s  %s%s" % ["PASS" if cond else "FAIL", label, ("   [" + note + "]") if note != "" else ""])


func tp(pos: Vector3, yaw: float, settle: int = 20) -> void:
	ember.global_position = pos
	ember.velocity = Vector3.ZERO
	rig.yaw = yaw
	rig.global_position = pos + Vector3(0, 1.35, 0)
	ember.rotation.y = yaw + PI
	await _frames(settle)
	GameState.clear_all_messages()


## Heal between stages so that one unlucky gob cannot end the test (a note in the report says so).
func fresh() -> void:
	GameState.heal_full()
	GameState.clear_all_messages()


func kill_small() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		# (a room's pack waits there, still, before she walks in: it is not in the way yet, and it is the next test's)
		if e is Warden or e is ForgeBoss or not is_instance_valid(e) or (e as Node).get_meta("held", false):
			continue
		if e is FoeElite:
			(e as FoeElite).put_down(ember)
		elif e is FoeKit:
			if not (e as FoeKit).dying:
				(e as FoeKit).die()      # (one of those beaten by a way of its own: tools/test_foes plays each)
		else:
			e.take_hit(ember, 99)
	for g in f.get_children():
		if g is ForgeGob:
			g.queue_free()


func inter(node: Node) -> Interactable:
	for c in node.get_children():
		if c is Interactable:
			return c
	return null


func by_prompt(prompt: String) -> Interactable:
	for n in get_tree().get_nodes_in_group("interactable"):
		if (n as Interactable).prompt == prompt:
			return n
	return null


func face(target: Vector3) -> void:
	var d: Vector3 = target - ember.global_position
	ember.rotation.y = atan2(d.x, d.z)


## Hold "forward" (camera-relative, like a player) until `stop` says so.
func go(yaw: float, frames: int, stop: Callable = Callable(), ash_at: int = -1, jump_when: Callable = Callable()) -> void:
	rig.yaw = yaw
	await _frames(4)
	Input.action_press("move_forward")
	for i in frames:
		GameState.clear_all_messages()
		if i == ash_at:
			ember.ash_form()
		if jump_when.is_valid() and jump_when.call() and not Input.is_action_pressed("jump"):
			Input.action_press("jump")
		await get_tree().physics_frame
		if stop.is_valid() and stop.call():
			break
	Input.action_release("move_forward")
	Input.action_release("jump")
	await _frames(2)


## Run at a point and jump when it is `d` away; the edge is caught if it is too high to land on.
func climb(to: Vector3, d: float) -> void:
	var left := false
	var air := 0
	Input.action_press("move_forward")
	for i in 300:
		GameState.clear_all_messages()
		var way := Vector2(to.x - ember.global_position.x, to.z - ember.global_position.z)
		rig.yaw = atan2(-way.x, -way.y)
		rig.rotation.y = rig.yaw
		if left:
			air += 1
		if air > 9 and ember.is_on_floor():
			break
		if not left and way.length() < d:
			left = true
			Input.action_press("jump")
		elif left:
			Input.action_release("jump")
		if way.length() < 0.35:
			Input.action_release("move_forward")
		await get_tree().physics_frame
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(12)


## Wings out along a line of points; the last is where she lands.
func fly(points: Array, jump_when: Callable) -> void:
	var i := 0
	var jumped := false
	for n in 700:
		GameState.clear_all_messages()
		var way := Vector2(points[i].x - ember.global_position.x, points[i].z - ember.global_position.z)
		if i < points.size() - 1 and way.length() < 1.3:
			i += 1
			continue
		rig.yaw = atan2(-way.x, -way.y)
		rig.rotation.y = rig.yaw
		if way.length() > 0.4:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		if not jumped and jump_when.call():
			jumped = true
			Input.action_press("jump")
		await get_tree().physics_frame
		if jumped and ember.is_on_floor() and n > 40:
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(12)


func bolt_at(from: Vector3, target: Vector3) -> void:
	await tp(from, N, 12)
	face(target)
	await _frames(2)
	ember.set("_flare_cd", 0.0)
	ember.bolt()
	await _frames(70)
	GameState.clear_all_messages()


func unlock(door: StaticBody3D, label: String) -> void:
	var it: Interactable = inter(door)
	var before: int = GameState.keys
	it.action.call()
	await _frames(120)
	ok(label, not it.enabled and GameState.keys == before - 1 and door.position.y < -1.0, "keys %d -> %d" % [before, GameState.keys])
	if not it.enabled:
		locks_opened += 1


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	for id: String in ["emberblade", "wingshield", "phoenix_plume", "wand"]:
		GameState.give_item(id)
	GameState.max_hearts = 5
	GameState.heal_full()
	GameState.clear_all_messages()
	ember = main.player
	rig = main.rig
	rig.pitch = -0.30
	await main.goto("forge")
	await _frames(30)
	f = main.area
	ok("entered the forge; Flick speaks on entry", GameState.message_text.begins_with("Flick: \"Oh, it's warm"))
	GameState.clear_all_messages()
	var n_locks := 0
	var n_boss := 0
	for n in get_tree().get_nodes_in_group("interactable"):
		if (n as Interactable).prompt == "Unlock the door":
			n_locks += 1
		elif (n as Interactable).prompt == "Open the great door":
			n_boss += 1
	ok("four small locks and one boss door exist", n_locks == 4 and n_boss == 1, "%d locks, %d boss doors" % [n_locks, n_boss])
	ok("spawn_for is the entrance", f.spawn_for("")[0] == Vector3(0, 0.1, 0.2) and by_prompt("Go back down the pass") != null)

	# ---------------------------------------------------------------- 1. the cold hearth
	await tp(Vector3(0, 0.1, -1.0), N, 30)
	await _shot("forge_1_hearth.png")
	ok("hearth door starts shut, bridge sunk", f._door_hearth.position.y > 1.0 and f._bridge.position.y < -3.0)
	await bolt_at(Vector3(-5.5, 0.1, -3.0), Vector3(-5.5, 0, -16.4))
	ok("a real wand bolt lights the first brazier across the slag", f._targets[0].lit)
	await bolt_at(Vector3(4.6, 0.1, -3.0), Vector3(4.6, 0, -15.2))
	await bolt_at(Vector3(-4.2, 0.1, -3.0), Vector3(-4.2, 0, -10.0))
	await _frames(100)
	ok("three braziers lit -> bridge raised and door open", f._targets[1].lit and f._targets[2].lit and f._bridge.position.y > -0.3 and f._door_hearth.position.y < -1.0)
	GameState.clear_all_messages()
	# walk the bridge with real input
	await tp(Vector3(0, 0.1, -4.0), N, 10)
	await go(N, 300, func() -> bool: return ember.global_position.z < -20.0)
	ok("walked over the bridge and through the door on real input", ember.global_position.z < -20.0 and ember.global_position.y > -0.2, "z %.1f" % ember.global_position.z)
	# the cell is seen early; its bars stop her in the flesh
	await tp(Vector3(5.0, 0.1, -14.8), E, 10)
	await go(E, 220)
	ok("she can walk to the bars of the cell and see the key; they stop her without ash form", ember.global_position.x > 15.0 and ember.global_position.x < 26.5, "x %.2f" % ember.global_position.x)
	kill_small()

	# ---------------------------------------------------------------- 2. the anvil court
	# walk in (no tp(): that would wipe the message before it could be read)
	ember.global_position = Vector3(0, 0.1, -25.0)
	ember.velocity = Vector3.ZERO
	rig.yaw = N
	rig.global_position = ember.global_position + Vector3(0, 1.35, 0)
	await _frames(12)
	ok("Flick remarks on the court", GameState.message_text.begins_with("Flick: \"That's a really big anvil"), GameState.message_text.left(40))
	ok("...and the court's pack holds off until she has been heard out", not f.foes.has("court"))
	GameState.clear_all_messages()
	await _frames(30)
	ok("court enemies appear (three twiglings with a coal, a cinderling, a spitter)", f.foes.has("court") and (f.foes["court"] as Array).size() == 5)
	await _shot("forge_2_court.png")
	inter(f.boss_door).action.call()
	ok("boss door refuses without the boss key", inter(f.boss_door).enabled and GameState.message_text == "It won't open.")
	GameState.clear_all_messages()
	by_prompt("Lay a hand on the great anvil").action.call()
	ok("the great anvil does nothing", GameState.message_text == "Nothing happens.")
	GameState.clear_all_messages()
	inter(f.lock1).action.call()
	ok("lock 1 refuses without a key", inter(f.lock1).enabled and GameState.message_text == "It won't open.")
	GameState.clear_all_messages()
	by_prompt("Try the door").action.call()
	ok("the hammers' door is barred from the far side", GameState.message_text == "It won't open." and f.steps.loop_door.position.y > 1.0)
	GameState.clear_all_messages()
	kill_small()
	await tp(Vector3(9.0, 0.1, -41.0), N, 10)
	await go(N, 90)
	ok("court grate (to the ash vault) stops her in the flesh", ember.global_position.z > -46.0, "z %.2f" % ember.global_position.z)

	# ---------------------------------------------------------------- 3-4. smith's wall, smith's rest
	fresh()
	await tp(Vector3(-28.2, 0.1, -33.0), N, 30)
	kill_small()
	await tp(Vector3(-24.7, 0.1, -27.0), Vector3(-1, 0, 1.2).angle_to(Vector3(0, 0, -1)), 20)
	await _shot("forge_3_wall.png")
	# up the shelves with real input: jump, catch the edge, pull
	await tp(Vector3(-26.6, 0.1, -26.6), N, 10)
	for lg: Array in [[Vector3(-29.7, 1.5, -27.3), 2.6], [Vector3(-28.5, 3.0, -31.2), 2.9], [Vector3(-29.9, 4.4, -31.7), 2.0]]:
		await climb(lg[0], lg[1])
	ok("the shelves of the Smith's Wall can be climbed", ember.global_position.y > 4.2, "pos %s" % ember.global_position)
	await go(W, 150, func() -> bool: return ember.global_position.x < -33.0 and ember.is_on_floor())
	kill_small()
	ok("...and she drops down on the far side", ember.global_position.x < -31.5 and ember.global_position.y < 0.3, "pos %s" % ember.global_position)
	await go(E, 200, Callable(), -1, func() -> bool: return ember.is_on_floor())
	ok("...from where it cannot be climbed back (4.4 m sheer)", ember.global_position.x < -29.0 and ember.global_position.y < 1.5, "pos %s" % ember.global_position)
	await tp(Vector3(-34.0, 0.1, -47.5), N, 30)
	await _shot("forge_5_rest.png")
	(f._touch["hammer"] as Interactable).action.call()
	await _frames(5)
	ok("anvil verse: WRONG answer (hammer) rejected, cinders come", f.chest_key1 == null and f.foes.has("rest") and GameState.keys == 0)
	GameState.clear_all_messages()
	kill_small()
	(f._touch["anvil"] as Interactable).action.call()
	await _frames(5)
	ok("anvil verse: right answer (anvil) drops a chest", f.chest_key1 != null)
	GameState.clear_all_messages()
	f.chest_key1.open()
	keys_found += 1
	ok("KEY 1 from the anvil chest", GameState.keys == 1)
	GameState.clear_all_messages()
	await tp(Vector3(-41.4, 0.1, -53.0), W, 10)
	await climb(Vector3(-44.6, 1.5, -53.0), 2.4)
	ok("the hatch to the Slack Tub can be caught and climbed", ember.global_position.y > 1.3, "pos %s" % ember.global_position)

	# ---------------------------------------------------------------- the ash yard, the hammers
	fresh()
	await tp(Vector3(-38.0, 0.1, -60.5), N, 5)
	await go(N, 200, func() -> bool: return ember.global_position.z < -67.5)
	ok("walked out of the Smith's Rest into the Ash Yard", ember.global_position.z < -66.0, "pos %s" % ember.global_position)
	await _frames(20)
	kill_small()
	await tp(Vector3(-40.0, 0.1, -66.0), N, 20)
	await _shot("forge_5b_yard.png")
	fresh()
	await tp(Vector3(-21.9, 0.1, -59.2), S, 10)
	await _shot("forge_5c_hammers.png")
	var lost: int = GameState.hearts
	await tp(Vector3(-21.9, 0.1, -57.2), S, 170)
	ok("a trip-hammer strikes whoever stands under it", GameState.hearts < lost, "hearts %d -> %d" % [lost, GameState.hearts])
	fresh()
	await _frames(100)
	lost = GameState.hearts
	for leg: Array in [[0, Vector3(-21.9, 0, -59.1), S, Vector3(-21.9, 0, -55.4)], [1, Vector3(-21.9, 0, -55.4), S, Vector3(-21.6, 0, -50.6)], [2, Vector3(-21.6, 0, -50.5), E, Vector3(-16.4, 0, -50.5)]]:
		await tp((leg[1] as Vector3) + Vector3(0, 0.1, 0), leg[2], 5)
		for k in 400:
			var t: float = f.steps.hammers[leg[0]]["t"]
			if t > 0.85 and t < 1.3:
				break
			await _frames(1)
		var goal: Vector3 = leg[3]
		await go(leg[2], 90, func() -> bool: return Vector2(goal.x - ember.global_position.x, goal.z - ember.global_position.z).length() < 0.6)
	ok("...and all three can be passed on the rise, unhurt", GameState.hearts == lost and ember.global_position.x > -17.4, "pos %s" % ember.global_position)
	f.steps.loop_bar.action.call()
	await _frames(80)
	await tp(Vector3(-16.0, 0.1, -47.0), S, 5)
	await go(S, 200, func() -> bool: return ember.global_position.z > -41.5)
	ok("the bar lifts: out into the Anvil Court", f.done("loop") and ember.global_position.z > -42.5, "pos %s" % ember.global_position)

	# ---------------------------------------------------------------- 6. the slag race
	await tp(Vector3(10.0, 0.1, -33.0), E, 10)
	await go(E, 340, func() -> bool: return ember.global_position.x > 28.5)
	ok("the way east to the slag race is open", ember.global_position.x > 28.0)
	await _frames(20)
	kill_small()
	fresh()
	await tp(Vector3(29.5, 0.1, -36.0), E, 20)
	await _shot("forge_6_race.png")
	ok("second stepping-stone starts sunk", not f.step_up and f._step.position.y < -3.0)
	# without the stone: jump + glide from the first pillar cannot reach the far ledge
	var hearts_before: int = GameState.hearts
	await tp(Vector3(34.6, 0.1, -33.0), E, 10)
	await go(E, 260, func() -> bool: return ember.global_position.x < 32.0 and ember.is_on_floor(), -1, func() -> bool: return ember.global_position.x > 38.0)
	await _frames(10)
	ok("race cannot be glided without the stepping-stone; slag returns her to the west ledge", ember.global_position.distance_to(Vector3(29, 0.3, -33)) < 2.0 and GameState.hearts == hearts_before - 1, "pos %s hearts %d->%d" % [ember.global_position, hearts_before, GameState.hearts])
	fresh()
	await _frames(80)
	await bolt_at(Vector3(29.5, 0.1, -39.4), Vector3(46.3, 0, -39.4))
	await _frames(90)
	ok("a real wand bolt across the slag rings the bell-stone; the stone rises", f.step_up and f._step.position.y > -0.1)
	# real crossing: ledge -> pillar -> pillar -> ledge
	await tp(Vector3(29.5, 0.1, -33.0), E, 10)
	var hop := func() -> bool:
		var x: float = ember.global_position.x
		if not ember.is_on_floor():
			return true         # glide every hop: the stones are wide enough that a held glide lands on each
		return (x > 30.7 and x < 32.0) or (x > 37.9 and x < 39.0) or (x > 44.7 and x < 46.5)
	rig.yaw = E
	await _frames(4)
	Input.action_press("move_forward")
	for i in 700:
		GameState.clear_all_messages()
		if ember.is_on_floor() and Input.is_action_pressed("jump"):
			Input.action_release("jump")      # landed: let go, like a thumb would
		elif hop.call():
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		await get_tree().physics_frame
		if ember.global_position.x > 49.6 and ember.is_on_floor():
			break
	Input.action_release("move_forward")
	Input.action_release("jump")
	ok("crossed the race on real input (jump + held glide over two stones)", ember.global_position.x > 49.5 and ember.global_position.y > -0.2, "pos %s" % ember.global_position)
	kill_small()

	# ---------------------------------------------------------------- 7-10. the great furnace
	fresh()
	await tp(Vector3(54.0, 0.1, -40.0), N, 10)
	await unlock(f.lock1, "LOCK 1 (north of the race) opens with key 1")
	await go(N, 200, func() -> bool: return ember.global_position.z < -51.0)
	ok("walked through lock 1 into the Great Furnace", ember.global_position.z < -50.5)
	await tp(Vector3(54.0, 0.1, -52.5), N, 30)
	kill_small()
	await tp(Vector3(59.0, 0.1, -68.7), N, 20)
	await _shot("forge_7_furnace.png")
	f.lever.action.call()
	await _frames(5)
	ok("furnace lever: refused while the board is bare", not f.furnace_open and f._door_furnace.position.y > 1.0 and f.foes.has("cough") and GameState.message_text.contains("all three bolts are still closed"), GameState.message_text.left(60))
	GameState.clear_all_messages()
	kill_small()
	f.fit.take("hammer", 2)
	f.fit.hang(0)
	ok("a hammer of the wrong make will not hang, and it says why", f.fit.hung[0] < 0 and f.fit.carry.is_empty() and GameState.message_text.contains("too wide for the black shape"), GameState.message_text.left(60))
	GameState.clear_all_messages()
	f.fit.take("hammer", 1)
	f.fit.hang(1)
	ok("nor a hammer on the tongs' shadow", f.fit.hung[1] < 0 and GameState.message_text.contains("a pair of tongs"), GameState.message_text.left(60))
	GameState.clear_all_messages()
	for i in 3:
		(f.fit.tools[ForgeFit.KINDS[i] + str(ForgeFit.FIT[i])]["it"] as Interactable).action.call()
		await _frames(4)
		f.fit.boards[i].action.call()
		GameState.clear_all_messages()
	ok("the three that fit hang in their shadows", f.fit.right() == 3, str(f.fit.hung))
	f.lever.action.call()
	await _frames(80)
	ok("then the lever opens the furnace door", f.furnace_open and f._door_furnace.position.y < -1.0)
	GameState.clear_all_messages()
	(f.baths["OIL"] as Interactable).action.call()
	ok("baths refuse to work while the furnace is cold", not f.tempered and f._dips.is_empty() and GameState.message_text.begins_with("The baths are cold"))
	GameState.clear_all_messages()
	ok("no drafts anywhere before the furnace is lit", f.drafts.is_empty() and get_tree().get_nodes_in_group("draft").is_empty())
	await bolt_at(Vector3(61.0, 0.1, -82.0), Vector3(64.0, 0, -86.6))
	ok("a bolt does not wake the banked pilot", not f.pilot.lit and not f.furnace_lit)
	await tp(Vector3(64.0, 1.2, -82.5), N, 30)
	for i in 12:
		if f.furnace_lit:
			break
		Input.action_press("jump")
		await _frames(3)
		Input.action_release("jump")
		for k in 80:
			GameState.clear_all_messages()
			await _frames(1)
			if ember.is_on_floor() and k > 12:
				break
		await _frames(8)
	ok("jumping on the bellows board (real input) relights the Great Furnace", f.pilot.lit and f.furnace_lit, "heat %.1f" % f.steps.heat)
	ok("...and the bellows start: 4 drafts now exist in other rooms", f.drafts.size() == 4)
	await tp(Vector3(61.0, 0.1, -80.8), N, 20)
	await _shot("forge_8_firebox.png")
	await bolt_at(Vector3(57.3, 0.1, -57.0), Vector3(51.3, 0, -57.0))
	await _frames(60)
	ok("optional: bolt through bars lights the coal pilot, cellar door opens", f.coal_pilot.lit and f._door_coal.position.y < -1.0)
	await tp(Vector3(74.0, 0.1, -46.0), S, 30)
	kill_small()
	await _shot("forge_9_coal.png")
	fresh()
	await tp(Vector3(85.0, 0.1, -66.0), E, 30)
	await _shot("forge_10_baths.png")
	for id: String in ["WATER", "OIL", "BRINE"]:
		(f.baths[id] as Interactable).action.call()
		GameState.clear_all_messages()
	ok("three baths: WRONG order (water, oil, brine) rejected", not f.tempered and GameState.keys == 0 and f._dips.is_empty())
	kill_small()
	for id: String in ["OIL", "BRINE", "WATER"]:
		(f.baths[id] as Interactable).action.call()
		GameState.clear_all_messages()
	keys_found += 1
	ok("KEY 2 tempered in the baths (oil, brine, water)", f.tempered and GameState.keys == 1)

	# ---------------------------------------------------------------- the ladle chain, the casting floor
	fresh()
	await tp(Vector3(86.5, 0.1, -72.0), N, 5)
	await go(N, 200, func() -> bool: return ember.global_position.z < -81.0)
	ok("walked north out of the baths to the Ladle Chain", ember.global_position.z < -80.0)
	kill_small()
	await tp(Vector3(85.0, 0.1, -80.6), N, 20)
	await _shot("forge_10b_chain.png")
	var l: AnimatableBody3D = f.steps.ladles[0]
	var from: Vector3 = l.global_position
	await tp(from + Vector3(0, 0.1, 0), N, 60)
	ok("a ladle carries her", l.global_position.distance_to(from) > 1.5 and ember.global_position.distance_to(l.global_position) < 0.8, "ladle moved %.1f, she is %.2f from it" % [l.global_position.distance_to(from), ember.global_position.distance_to(l.global_position)])
	fresh()
	await tp(Vector3(73.1, 0.1, -94.0), W, 5)
	await go(W, 420, func() -> bool: return ember.global_position.x < 53.2)
	ok("walked from the chain's west ledge to the Casting Floor", ember.global_position.x < 53.7)
	await _frames(30)
	kill_small()
	await _shot("forge_10c_casting.png")
	lost = GameState.hearts
	await tp(ForgeSteps.CAST + Vector3(0, 0.1, 0), S, 400)
	ok("the channels run hot and burn whoever stands on them", GameState.hearts < lost)
	fresh()
	for i in 8:
		kill_small()
		await tp(ForgeSteps.CAST + Vector3(2.4, 0.1, 2.4), S, 50)
	ok("...and nobody who does not", GameState.hearts == GameState.max_hearts, "%d of %d at %s, foes %d" % [GameState.hearts, GameState.max_hearts, ember.global_position, get_tree().get_nodes_in_group("enemy").size()])

	# ---------------------------------------------------------------- 11-12. the striker, the ash vault
	fresh()
	await tp(Vector3(43.0, 0.1, -83.6), S, 10)
	kill_small()
	await unlock(f.lock2, "LOCK 2 (casting floor, south) opens with key 2")
	await go(S, 260, func() -> bool: return f.mini_state == 1)
	ok("walking in seals the Striker's Floor, and nobody names the mini-boss", f.mini_state == 1 and not GameState.message_text.contains("STRIKER"))
	GameState.clear_all_messages()
	await _frames(100)
	ok("the Striker stands up; the way back is shut", is_instance_valid(f.striker) and f._mini_in.position.y > 1.0)
	await _shot("forge_11_striker.png")
	var st: ForgeStriker = f.striker
	var hp0: int = st.hp
	st.take_hit(ember, 1)
	ok("Striker shrugs off a blow while it is on its feet", st.hp == hp0)
	var guard := 0
	var bare_turned := false
	var choked := 0
	var was := ""
	GameState.give_item("wand")
	while is_instance_valid(st) and st.hp > 0 and guard < 6000:
		guard += 1
		GameState.clear_all_messages()
		if GameState.hearts < 3:
			GameState.heal_full()
		if st._state == "recover" and was == "slam" and not bare_turned:
			var hp1: int = st.hp
			st.take_hit(ember, 1)
			bare_turned = st.hp == hp1
		if st._state == "recover" and was == "windup" and st.choked:
			choked += 1
		was = st._state
		if st.grate_open() and ember._flare_cd <= 0.0 and bare_turned:
			# a bolt, straight at the open grate
			var to: Vector3 = st.global_position - ember.global_position
			ember.rotation.y = atan2(to.x, to.z)
			ember.bolt()
		if st.choked and st._state == "recover":
			st.take_hit(ember, 1)
		await get_tree().physics_frame
	await _frames(90)
	ok("a slam that is let come leaves it iron all over: the blade still rings off it", bare_turned)
	ok("a bolt in at the open grate as it rears chokes it: the slam never comes, and it can be cut", choked >= 1, "%d times" % choked)
	ok("Striker beaten by hitting it only while it chokes on a bolt", f.mini_state == 2 and f._mini_out.position.y < -1.0 and f._mini_in.position.y < -1.0, "%d frames" % guard)
	GameState.clear_all_messages()
	fresh()
	await tp(Vector3(19.25, 0.1, -54.0), W, 5)
	await go(W, 200, func() -> bool: return ember.global_position.x < 15.0)
	ok("walked west out of the Striker's Floor into the ash vault", ember.global_position.x < 15.5)
	await _shot("forge_12_ashvault.png")
	ok("no ash form yet", not GameState.has_item("ashform"))
	f.chest_ash.open()
	ok("ASH FORM from the chest behind the mini-boss", GameState.has_item("ashform"))
	GameState.clear_message()
	ok("Flick's line follows the chest", GameState.message_text.begins_with("Flick: \"Whoa, warn me next time!"))
	GameState.clear_all_messages()
	# first ash passage: through the grate, south into the court, on real input
	await tp(Vector3(10.0, 0.1, -50.0), S, 10)
	await go(S, 150, func() -> bool: return ember.global_position.z > -42.0 and ember.get("_ash") <= 0.0, 12)
	ok("ASH PASSAGE 1: drifted through the vault grate into the Anvil Court (real input + ash_form)", ember.global_position.z > -43.5, "z %.2f" % ember.global_position.z)

	# ---------------------------------------------------------------- 13. back to the hearth: the barred cell
	fresh()
	await _frames(60)
	await tp(Vector3(23.0, 0.1, -10.0), E, 10)
	await go(E, 200, func() -> bool: return ember.global_position.x > 27.5 and ember.get("_ash") <= 0.0, 8)
	ok("revisit 1: ash carries her through the bars of the cell", ember.global_position.x > 27.0, "x %.2f" % ember.global_position.x)
	await _shot("forge_13_cell.png")
	f.chest_key3.open()
	keys_found += 1
	await _frames(5)
	ok("KEY 3 from the cell chest; the ambush arrives outside the bars", GameState.keys == 1 and f.foes.has("cell") and (f.foes["cell"] as Array).size() == 3)
	GameState.clear_all_messages()
	kill_small()

	# ---------------------------------------------------------------- 14. the smith's wall again, the bellows hall
	fresh()
	await _frames(60)
	await tp(Vector3(-44.6, 0.1, -33.0), W, 10)
	await go(W, 150, func() -> bool: return ember.global_position.x < -56.0 and ember.get("_ash") <= 0.0, 10)
	ok("revisit 2: west from the Smith's Wall into the Bellows Hall", ember.global_position.x < -55.0, "x %.2f" % ember.global_position.x)
	await _frames(30)
	kill_small()
	await tp(Vector3(-56.4, 0.1, -36.5), W, 20)
	await _shot("forge_14_bellows.png")
	# (a) jump + glide, no ash: must fall, and come back to the ledge a heart poorer
	fresh()
	hearts_before = GameState.hearts
	await tp(Vector3(-56.4, 0.1, -35.5), W, 10)
	await go(W, 400, func() -> bool: return ember.global_position.x > -63.5 and ember.is_on_floor() and ember.velocity.length() < 6.0 and GameState.hearts < hearts_before, -1, func() -> bool: return ember.global_position.x < -63.6)
	await _frames(10)
	ok("DRAFT GAP cannot be crossed by jump + glide: she falls in the slag", GameState.hearts == hearts_before - 1 and ember.global_position.x > -64.5, "pos %s" % ember.global_position)
	ok("...and the fall returns her to the checkpoint on the east ledge", ember.global_position.distance_to(Vector3(-61.5, 0.3, -35.5)) < 2.5, "pos %s" % ember.global_position)
	# (b) jump + ash with the draft taken away (as if the furnace were cold): must also fall
	fresh()
	await _frames(80)
	f.drafts[0].position.y += 200.0
	hearts_before = GameState.hearts
	await tp(Vector3(-56.4, 0.1, -35.5), W, 10)
	rig.yaw = W
	await _frames(4)
	Input.action_press("move_forward")
	var ashed := false
	var best_y := -99.0
	for i in 400:
		GameState.clear_all_messages()
		if ember.global_position.x < -63.6 and not ashed:
			Input.action_press("jump")
			await get_tree().physics_frame
			await get_tree().physics_frame
			ember.ash_form()
			ashed = true
		await get_tree().physics_frame
		if ember.global_position.x < -75.0:
			best_y = maxf(best_y, ember.global_position.y)
		if ashed and GameState.hearts < hearts_before and ember.is_on_floor():
			break
	Input.action_release("move_forward")
	Input.action_release("jump")
	f.drafts[0].position.y -= 200.0
	ok("with the bellows dead (furnace cold) even jump + ash + glide cannot reach the high ledge", GameState.hearts == hearts_before - 1 and ember.global_position.x > -65.0, "pos %s, best height at the far wall %.2f (ledge is 4.50)" % [ember.global_position, best_y])
	# (c) the real thing
	fresh()
	await _frames(80)
	hearts_before = GameState.hearts
	await tp(Vector3(-56.4, 0.1, -35.5), W, 10)
	rig.yaw = W
	await _frames(4)
	Input.action_press("move_forward")
	ashed = false
	for i in 400:
		GameState.clear_all_messages()
		if ember.global_position.x < -63.6 and not ashed:
			Input.action_press("jump")
			await get_tree().physics_frame
			await get_tree().physics_frame
			ember.ash_form()
			ashed = true
		await get_tree().physics_frame
		if ashed and ember.is_on_floor() and ember.get("_ash") <= 0.0:
			break
	Input.action_release("move_forward")
	Input.action_release("jump")
	await _frames(10)
	ok("ASH PASSAGE 2: the Draft carries her as ash across the slag and up to the high ledge", ember.global_position.x < -76.0 and ember.global_position.y > 4.3 and GameState.hearts == hearts_before, "pos %s" % ember.global_position)
	kill_small()
	await _shot("forge_15_highledge.png")
	# and the way back down is a glide
	await tp(Vector3(-77.0, 4.6, -33.0), E, 10)
	await go(E, 400, func() -> bool: return ember.is_on_floor() and ember.global_position.x > -64.0, -1, func() -> bool: return ember.global_position.x > -76.2)
	ok("the way back: a glide from the high ledge reaches the east ledge (no soft-lock)", ember.global_position.x > -64.0 and ember.global_position.y > -0.2, "pos %s" % ember.global_position)

	# ---------------------------------------------------------------- 15-16. the loft, the three flues
	fresh()
	await tp(Vector3(-79.0, 4.6, -40.0), N, 10)
	await go(N, 300, func() -> bool: return ember.global_position.z < -47.0)
	ok("walked north from the high ledge into the Bellows Loft", ember.global_position.z < -46.5 and ember.global_position.y > 4.3)
	await _frames(20)
	kill_small()
	await _shot("forge_16_loft.png")
	var lo := 99.0
	var hi := -99.0
	for i in 400:
		lo = minf(lo, f.steps.boards[1].global_position.y)
		hi = maxf(hi, f.steps.boards[1].global_position.y)
		await _frames(1)
	ok("the boards breathe, up past the floor and down again", hi > 4.7 and lo < 3.2, "%.2f to %.2f, floor 4.50" % [lo, hi])
	fresh()
	hearts_before = GameState.hearts
	await tp(Vector3(-85.8, 4.6, -53.0), N, 90)
	ok("the slag under the loft puts her back on its south ledge", GameState.hearts == hearts_before - 1 and ember.global_position.distance_to(Vector3(-79, 4.8, -47.2)) < 1.5, "pos %s" % ember.global_position)
	fresh()
	await tp(Vector3(-79.0, 4.6, -56.8), N, 10)
	await unlock(f.lock3, "LOCK 3 (north of the loft) opens with key 3")
	fresh()
	await tp(Vector3(-79.0, 4.6, -66.3), N, 30)
	kill_small()
	await _shot("forge_17_flues.png")
	ok("the three plates can be read", by_prompt("Read the plate over the left flue") != null and by_prompt("Read the plate over the middle flue") != null and by_prompt("Read the plate over the right flue") != null)
	for wrong: Array in [[-79.0, "middle"], [-72.5, "right"]]:
		fresh()
		await _frames(170)
		var before: int = f.flue_blasts
		await tp(Vector3(wrong[0], 4.6, -78.6), N, 10)
		await go(N, 200, func() -> bool: return f.flue_blasts > before, 3)
		await _frames(5)
		ok("three flues: WRONG flue (%s) throws her back down" % wrong[1], f.flue_blasts == before + 1 and ember.global_position.z > -86.0 and ember.global_position.y < 6.0, "pos %s" % ember.global_position)
	fresh()
	await _frames(170)
	await tp(Vector3(-85.5, 4.6, -88.6), N, 10)
	await go(N, 300, func() -> bool: return ember.is_on_floor() and ember.global_position.z < -92.5 and ember.get("_ash") <= 0.0, 3)
	ok("three flues: the LEFT flue carries her up to the Smoke Gallery (ash + draft, real input)", ember.global_position.y > 8.8 and ember.global_position.z < -92.0, "pos %s" % ember.global_position)
	await _frames(20)
	kill_small()
	await _shot("forge_18_gallery.png")

	# ---------------------------------------------------------------- 17-18. the chimney tops
	fresh()
	await go(N, 60)
	await tp(Vector3(-65.6, 9.1, -98.0), E, 5)
	await go(E, 300, func() -> bool: return ember.global_position.x > -53.2)
	ok("walked from the Smoke Gallery into the Winch Loft", ember.global_position.x > -53.7 and ember.global_position.y > 8.8)
	await _shot("forge_19_winch.png")
	f.chest_key4.open()
	keys_found += 1
	ok("KEY 4 from the Winch Loft chest", GameState.keys == 1)
	GameState.clear_all_messages()
	ok("the race is still full", not f.race_dry)
	f.winch.action.call()
	await _frames(200)
	ok("winding the winch drains the Slag Race, four rooms away", f.race_dry)
	GameState.clear_all_messages()
	# down the cold stack on the wing, in two flights
	fresh()
	await tp(Vector3(-41.0, 9.1, -98.0), E, 5)
	await go(E, 200, func() -> bool: return ember.global_position.x > -33.6)
	ok("walked east out of the Winch Loft onto the top ledge of the Cold Stack", ember.global_position.x > -34.6 and ember.global_position.y > 8.8, "pos %s" % ember.global_position)
	await _shot("forge_19b_stack.png")
	hearts_before = GameState.hearts
	await tp(Vector3(-33.0, 9.1, -100.6), N, 5)
	await fly([Vector3(-32.8, 0, -104.0), Vector3(-29.6, 0, -108.4)], func() -> bool: return ember.global_position.z < -101.6)
	ok("glided to the shelf behind the chimney", ember.global_position.distance_to(Vector3(-29.0, 6.8, -108.4)) < 3.0, "pos %s" % ember.global_position)
	await tp(Vector3(-25.4, 6.9, -108.4), S, 5)
	await fly([Vector3(-23.2, 0, -104.0), Vector3(-23.0, 0, -95.6)], func() -> bool: return ember.global_position.z > -107.3)
	ok("...and on, down to the way out", absf(ember.global_position.y - 4.5) < 0.3 and ember.global_position.z > -98.2 and GameState.hearts == hearts_before, "pos %s" % ember.global_position)
	await go(S, 300, func() -> bool: return ember.global_position.z > -86.0)
	await _shot("forge_19c_yard_above.png")
	await go(S, 200, func() -> bool: return ember.global_position.z > -81.0 and ember.is_on_floor())
	ok("out over the Ash Yard, on its balcony, and down", ember.global_position.y < 2.2 and ember.global_position.z > -84.0, "pos %s" % ember.global_position)

	# ---------------------------------------------------------------- the race, drained; the undercroft
	fresh()
	await tp(Vector3(29.5, 0.1, -25.5), E, 30)
	await go(E, 400, func() -> bool: return ember.global_position.x > 43.0)
	await _frames(10)
	ok("revisit 3: walked down the ramp onto the dry bed of the race (no longer deadly)", absf(ember.global_position.y - Forge.LOW) < 0.3 and ember.global_position.x > 42.5, "pos %s" % ember.global_position)
	await tp(Vector3(40.0, -3.9, -36.0), S, 30)
	await _shot("forge_20_race_dry.png")
	# whoever falls off the crane lands anywhere on the bed: from its far corner she can walk to the ramp and up it
	await tp(Vector3(31.6, Forge.LOW + 0.1, -33.2), 0.0)
	for q: Vector3 in [Vector3(43.0, 0, -30.0), Vector3(43.4, 0, -25.6), Vector3(29.4, 0, -25.5)]:
		for i in 60:
			var d: Vector3 = (q - ember.global_position) * Vector3(1, 0, 1)
			if d.length() < 0.6:
				break
			await go(atan2(-d.x, -d.z), 8)
	ok("fallen onto the dry bed, she can walk out of it by the ramp", ember.global_position.y > -0.3 and ember.global_position.x < 31.0, "pos %s" % ember.global_position)
	await tp(Vector3(43.4, Forge.LOW + 0.1, -25.7), 0.0)
	await tp(Vector3(43.0, -3.9, -25.5), W, 10)
	await go(W, 500, func() -> bool: return ember.global_position.x < 29.5)
	ok("...and back up the ramp to the ledge (no soft-lock)", ember.global_position.y > -0.2 and ember.global_position.x < 30.0, "pos %s" % ember.global_position)
	await tp(Vector3(44.0, -3.9, -26.5), S, 10)
	await unlock(f.lock4, "LOCK 4 (tunnel under the race) opens with key 4")
	await go(S, 300, func() -> bool: return f.pit_state == 1)
	ok("walking in seals the Cinder Pit", f.pit_state == 1, "state %d" % f.pit_state)
	GameState.clear_all_messages()
	var waves_seen := 0
	guard = 0
	var shot_pit := false
	while f.pit_state == 1 and guard < 3000:
		guard += 1
		GameState.clear_all_messages()
		GameState.heal_full()
		if f._alive(f.pit_foes) > 0:
			if f.pit_wave > waves_seen:
				waves_seen = f.pit_wave
				await _frames(25)
				if not shot_pit:
					shot_pit = true
					await _shot("forge_21_cinderpit.png")
			kill_small()
		await get_tree().physics_frame
	await _frames(80)
	ok("set-piece: three waves fought, then the pit unseals", f.pit_state == 2 and waves_seen == 3 and f._pit_out.position.y < -1.0 and f._pit_in.position.y < -1.0, "waves %d" % waves_seen)
	GameState.clear_all_messages()
	await _reveals()
	# the fire walk
	fresh()
	hearts_before = GameState.hearts
	await tp(Vector3(69.5, -3.9, -13.0), E, 10)
	await go(E, 120)
	ok("fire walk: in the flesh the first curtain stops and burns her", ember.global_position.x < 72.5 and GameState.hearts < hearts_before, "x %.2f hearts %d->%d" % [ember.global_position.x, hearts_before, GameState.hearts])
	await _shot("forge_22_firewalk.png")
	fresh()
	await _frames(80)
	hearts_before = GameState.hearts
	await tp(Vector3(70.6, -3.9, -13.0), E, 10)
	rig.yaw = E
	await _frames(4)
	Input.action_press("move_forward")
	for i in 900:
		GameState.clear_all_messages()
		var x: float = ember.global_position.x
		# a player's rule: go to ash when standing just short of a curtain
		for cx: float in [72.5, 76.0, 79.5]:
			if x > cx - 1.6 and x < cx - 0.5:
				ember.ash_form()
		await get_tree().physics_frame
		if x > 85.0:
			break
	Input.action_release("move_forward")
	ok("ASH PASSAGE 3: all three fire curtains passed as ash, unburnt", ember.global_position.x > 84.0 and GameState.hearts == hearts_before, "x %.2f hearts %d->%d" % [ember.global_position.x, hearts_before, GameState.hearts])
	await go(E, 200, func() -> bool: return ember.global_position.x > 92.0)
	await _shot("forge_23_vault.png")
	f.chest_boss.open()
	ok("BOSS KEY from the Clinker Vault", GameState.boss_key)
	GameState.clear_all_messages()
	fresh()
	await tp(Vector3(92.0, -3.9, -17.5), N, 5)
	await go(N, 200, func() -> bool: return ember.global_position.z < -25.0)
	ok("walked north out of the Clinker Vault to the foot of the Hoist Shaft", ember.global_position.z < -24.0 and ember.global_position.y < -3.5)
	await _shot("forge_23b_hoist.png")
	await _frames(20)
	kill_small()
	await tp(Vector3(93.0, -3.9, -31.0), E, 40)
	kill_small()
	await tp(Vector3(93.0, -3.9, -31.0), E, 5)
	for lg: Array in [[Vector3(96.4, -2.5, -31.0), 2.9], [Vector3(96.4, -1.0, -37.6), 4.6], [Vector3(91.4, 0.5, -39.4), 4.7], [Vector3(86.2, 2.0, -39.2), 4.7], [Vector3(85.4, 3.5, -33.4), 4.7], [Vector3(89.9, 5.0, -31.4), 4.5], [Vector3(85.6, 6.5, -29.0), 4.7]]:
		await climb(lg[0], lg[1])
	ok("climbed the Hoist Shaft, seven ledges, on real input", ember.global_position.y > 6.3, "pos %s" % ember.global_position)
	await tp(Vector3(81.3, 6.6, -28.0), W, 5)
	await go(W, 300, func() -> bool: return ember.global_position.x < 55.6)
	await _frames(30)
	kill_small()
	ok("...and through to the Crane, high over the race", ember.global_position.x < 56.5 and ember.global_position.y > 6.3 and f.steps._crane_said, "pos %s" % ember.global_position)
	await _shot("forge_23c_crane.png")
	for lg: Array in [[Vector3(49.6, 6.5, -28.0), 4.0], [Vector3(43.0, 6.5, -28.0), 4.2], [Vector3(36.8, 6.5, -28.0), 3.9], [Vector3(30.4, 6.5, -28.0), 4.6]]:
		await climb(lg[0], lg[1])
	ok("hopped the broken deck to its west end", ember.global_position.x < 31.6 and ember.global_position.y > 6.3, "pos %s" % ember.global_position)

	# ---------------------------------------------------------------- the crucible
	ok("keys: 4 found, 4 locks opened, none left over", keys_found == 4 and locks_opened == 4 and GameState.keys == 0, "found %d opened %d held %d" % [keys_found, locks_opened, GameState.keys])
	fresh()
	await tp(Vector3(0, 0.1, -41.0), N, 10)
	inter(f.boss_door).action.call()
	await _frames(120)
	ok("BOSS DOOR opens with the boss key", not inter(f.boss_door).enabled and not GameState.boss_key and f.boss_door.position.y < -1.0)
	await go(N, 200, func() -> bool: return ember.global_position.z < -50.0)
	await _frames(10)
	await _shot("forge_24_smithsdoor.png")
	await tp(Vector3(0, 0.1, -61.0), N, 5)
	await go(N, 200, func() -> bool: return f.boss_state == 1)
	ok("the Crucible seals; nobody names the boss", f.boss_state == 1 and not GameState.message_text.contains("THE LAST FIRE") and f.boss.state == "idle")
	GameState.clear_all_messages()
	await _frames(100)
	ok("the door behind her is shut", f._boss_in.position.y > 1.0)
	var b: ForgeBoss = f.boss
	await _shot("forge_25_boss.png")
	# fire from outside the bars does nothing
	fresh()
	await bolt_at(Vector3(0, 0.1, -70.4), b.global_position)
	ok("boss: a wand bolt through the bars does nothing", b.hp == ForgeBoss.MAX_HP)
	GameState.clear_all_messages()
	# the first flood, taken in the flesh
	guard = 0
	fresh()
	await tp(Vector3(11.6, 0.1, -74.8), N, 2)
	while b.state != "flood" and guard < 2000:
		guard += 1
		GameState.clear_all_messages()
		if b.state == "idle":
			GameState.heal_full()
		if b.state == "inhale" and b._timer < 0.3 and guard > 0:
			guard = -99999
			await _shot("forge_26_boss_inhale.png")
			GameState.heal_full()
			hearts_before = GameState.hearts
			ember.set("_invuln", 0.0)
		await get_tree().physics_frame
	await _frames(30)
	await _shot("forge_27_boss_flood.png")
	await _frames(50)
	ok("boss: the fire flood burns her if she stays flesh (outside the cage)", GameState.hearts < hearts_before, "hearts %d->%d" % [hearts_before, GameState.hearts])
	# a blow in the open phase, but from outside the cage: nothing
	if b.state == "spent":
		b.take_hit(ember, 1)
	ok("boss: even when it is spent, a blow from outside the bars does nothing", b.hp == ForgeBoss.MAX_HP)
	GameState.clear_all_messages()
	# now do it properly, three times: be ash when it breathes, be inside when it is done
	var visits := 0
	guard = 0
	while is_instance_valid(b) and b.hp > 0 and guard < 12:
		guard += 1
		var wait := 0
		while b.state != "inhale" and wait < 2500:
			wait += 1
			GameState.clear_all_messages()
			GameState.heal_full()
			if wait % 20 == 0:
				kill_small()
			if b.caged(ember.global_position) == false and wait == 1:
				await tp(Vector3(0, 0.1, -77.3), N, 1)
			await get_tree().physics_frame
		while b.state == "inhale" and b._timer > 0.25:
			GameState.clear_all_messages()
			await get_tree().physics_frame
		# real input: ash, and drift north through the bars
		kill_small()
		GameState.heal_full()
		hearts_before = GameState.hearts
		ember.global_position = Vector3(0, 0.1, -77.3)
		rig.yaw = N
		await _frames(3)
		ember.ash_form()
		Input.action_press("move_forward")
		for i in 40:
			await get_tree().physics_frame
			if ember.global_position.z < -80.2:
				break
		Input.action_release("move_forward")
		while b.state != "spent" or ember.get("_ash") > 0.0:
			GameState.clear_all_messages()
			await get_tree().physics_frame
		var unburnt: bool = GameState.hearts == hearts_before
		var in_cage: bool = b.caged(ember.global_position)
		if visits == 0:
			ok("ASH PASSAGE 4: drifted through the cage bars during the flood, unburnt, and re-formed inside", unburnt and in_cage, "pos %s hearts %d->%d" % [ember.global_position, hearts_before, GameState.hearts])
			await _shot("forge_28_boss_inside.png")
		# real sword swings at the open heart
		var hp_before: int = b.hp
		for swing in 6:
			if not is_instance_valid(b) or b.state != "spent":
				break
			face(b.global_position)
			Input.action_press("attack")
			await _frames(2)
			Input.action_release("attack")
			await _frames(28)
		visits += 1
		if is_instance_valid(b):
			print("   visit %d: boss hp %d -> %d, state %s" % [visits, hp_before, b.hp, b.state])
		await _frames(20)
		if visits == 1:
			ok("boss: three real sword blows from inside land; then it throws her out of the cage", hp_before - b.hp == 3 and not b.caged(ember.global_position), "hp %d->%d pos %s" % [hp_before, b.hp, ember.global_position])
	await _frames(120)
	ok("THE LAST FIRE beaten in %d visits to the cage" % visits, f.boss_state == 2 and visits == 3)
	ok("boss death: heart container, full heal, both doors open, message", GameState.max_hearts == 6 and GameState.hearts == 6 and f._boss_out.position.y < -1.0 and f._boss_in.position.y < -1.0 and GameState.message_text.contains("new HEART"), "max hearts %d" % GameState.max_hearts)
	GameState.clear_all_messages()

	# ---------------------------------------------------------------- the last room
	await tp(Vector3(0, 0.1, -95.8), N, 10)
	await go(N, 400, func() -> bool: return ember.global_position.z < -108.0)
	ok("walked north out of the Crucible into the last room", ember.global_position.z < -107.5)
	await tp(Vector3(0, 0.1, -111.0), N, 20)
	await _shot("forge_29_mural.png")
	by_prompt("Look at the mural").action.call()
	ok("the mural reads as written", GameState.message_text == Forge.MURAL)
	GameState.clear_all_messages()
	await _cinder()
	f.debug_complete()
	ok("debug_complete leaves the finished state (and does not give a second heart)", GameState.has_item("ashform") and GameState.flags.get("forge_done", false) and GameState.max_hearts == 6)
	f.exit_it.action.call()
	await _frames(150)
	ok("the exit leads back out onto the mountain", main.area_name == "pyre")

	# ---------------------------------------------------------------- how far is it?
	var route: Array = [
		Vector2(0, 0), Vector2(-5.5, -3), Vector2(4.6, -3), Vector2(0, -6), Vector2(0, -24),
		Vector2(-19, -33), Vector2(-25.1, -27), Vector2(-30.3, -31), Vector2(-31.3, -42), Vector2(-34, -50), Vector2(-28.4, -56), Vector2(-34, -54.5), Vector2(-38, -62),
		Vector2(-35.5, -67), Vector2(-22, -66), Vector2(-22, -51), Vector2(-16, -50), Vector2(-16, -42), Vector2(0, -36),
		Vector2(19, -33), Vector2(29, -33), Vector2(29, -39.4), Vector2(29, -33), Vector2(50, -33), Vector2(54, -46), Vector2(52.6, -67.8), Vector2(74, -55.6), Vector2(66, -52), Vector2(52.6, -76),
		Vector2(71.2, -76), Vector2(64, -82), Vector2(64, -76), Vector2(78, -66), Vector2(91.3, -66), Vector2(86, -83),
		Vector2(95, -91), Vector2(89, -98), Vector2(78, -94), Vector2(53.4, -94), Vector2(43, -82.3), Vector2(43, -64), Vector2(20, -54), Vector2(12.5, -54),
		Vector2(10, -48), Vector2(10, -42), Vector2(0, -22), Vector2(0, -16), Vector2(8, -16), Vector2(29.25, -10), Vector2(8, -16), Vector2(0, -18), Vector2(0, -24),
		Vector2(-19, -33), Vector2(-25.1, -27), Vector2(-30.3, -31), Vector2(-50, -33), Vector2(-58.8, -33), Vector2(-79, -33), Vector2(-79, -47), Vector2(-83, -50), Vector2(-75, -57), Vector2(-79, -70.6), Vector2(-85.5, -84.3), Vector2(-85.5, -94), Vector2(-62, -98), Vector2(-44, -102), Vector2(-47, -94),
		Vector2(-34, -98), Vector2(-30, -108), Vector2(-25, -108), Vector2(-23, -94), Vector2(-23, -83.25), Vector2(-22, -66), Vector2(-22, -51), Vector2(-16, -50), Vector2(-16, -42),
		Vector2(19, -33), Vector2(29, -33), Vector2(30, -25.5), Vector2(41.5, -25.5), Vector2(44, -24), Vector2(44, -13), Vector2(64, -13), Vector2(84, -13), Vector2(93.7, -13), Vector2(92, -24),
		Vector2(96, -31), Vector2(96, -38), Vector2(86, -39), Vector2(86, -33), Vector2(90, -31), Vector2(86, -28), Vector2(55, -28), Vector2(29, -28), Vector2(19, -33),
		Vector2(0, -44), Vector2(0, -78), Vector2(0, -100), Vector2(0, -114), Vector2(6.4, -110)]
	var total := 0.0
	var last: Variant = null
	for wp: Variant in route:
		if wp != null and last != null:
			total += (wp as Vector2).distance_to(last as Vector2)
		last = wp
	print("critical path: %.0f m of walking (door to door, no fighting, no wandering) = %.1f min at a flat run" % [total, total / 5.5 / 60.0])
	print("RESULT: %d passed, %d failed" % [passes, fails])


func _boot_plain() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	for id: String in ["emberblade", "wingshield", "phoenix_plume", "wand"]:
		GameState.give_item(id)
	GameState.max_hearts = 5
	ember = main.player
	rig = main.rig
	await main.goto("forge")
	await _frames(30)
	f = main.area
	GameState.clear_all_messages()


## Cinderlings must never end up where nothing can be done about them. (Usage: -- play cinder)
func _cinder() -> void:
	# 1. a low kerb in its way (knee high: lower than its hop, taller than its middle). It used to
	#    lose its whole hop against the face of such a thing and bounce on the spot for ever.
	await tp(Vector3(-4.0, 0.1, -28.5), S, 30)
	for i in 30:
		# (the court's own pack wakes once Flick has had her say: put all of that out of the way)
		GameState.clear_all_messages()
		await _frames(1)
		kill_small()
	fresh()
	var kerb := StaticBody3D.new()
	var kcs := CollisionShape3D.new()
	var kbox := BoxShape3D.new()
	kbox.size = Vector3(4.0, 0.6, 0.4)
	kcs.shape = kbox
	kerb.add_child(kcs)
	kerb.position = Vector3(-4.0, 0.3, -30.0)
	f.add_child(kerb)
	for kind: String in ["c", "b"]:
		ember.global_position = Vector3(-4.0, 0.1, -28.5)
		ember.velocity = Vector3.ZERO
		fresh()
		var c := f._spawn(kind, Vector3(-4.0, 0.05, -30.7 if kind == "c" else -31.0)) as Cinderling
		var over := false
		for i in 480:
			await get_tree().physics_frame
			GameState.clear_all_messages()
			if c.global_position.z > -29.7:
				over = true
				break
		ok("%s: a knee-high kerb between it and Ember does not hold it for ever" % ("cinderling" if kind == "c" else "brute"), over, "at %s after 8 s" % str(c.global_position))
		c.queue_free()
		await _frames(3)
	kerb.queue_free()
	await _frames(3)
	# 3. a full-size brute dropped on her head must not stay there (nothing could reach it, and from
	#    up there it could not bite either: the fight simply stopped)
	await tp(Vector3(-4.0, 0.1, -30.0), S, 30)
	fresh()
	var big := Cinderling.new()
	big.make_brute()
	big.position = ember.global_position + Vector3(0.1, 2.3, 0.05)
	f.add_child(big)
	var worst := 0
	var run := 0
	for i in 240:
		await get_tree().physics_frame
		GameState.clear_all_messages()
		var flat: float = Vector2(big.global_position.x - ember.global_position.x, big.global_position.z - ember.global_position.z).length()
		if big.global_position.y > ember.global_position.y + 1.2 and flat < 0.9 and big.velocity.length() < 0.5:
			run += 1
			worst = maxi(worst, run)
		else:
			run = 0
	ok("brute: never comes to rest on Ember's head", worst < 12, "longest rest %d frames" % worst)
	# 4. out of the world: it comes back to where it woke
	var woke: Vector3 = big.get("_home")
	big.global_position = Vector3(-4.0, -60.0, -30.0)
	await _frames(3)
	ok("brute: fallen out of the world, it is put back where it woke", big.global_position.distance_to(woke) < 2.0, str(big.global_position))
	kill_small()
	await _frames(5)
	fresh()


## Debug: trace the stepping-stone crossing of the Slag Race.
func _race() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	for id: String in ["emberblade", "wingshield", "phoenix_plume", "wand"]:
		GameState.give_item(id)
	ember = main.player
	rig = main.rig
	await main.goto("forge")
	await _frames(30)
	f = main.area
	f._on_bell()
	await _frames(100)
	await tp(Vector3(29.5, 0.1, -33.0), E, 10)
	kill_small()
	rig.yaw = E
	await _frames(4)
	Input.action_press("move_forward")
	for i in 400:
		GameState.clear_all_messages()
		var x: float = ember.global_position.x
		var zone: bool = (x > 30.7 and x < 32.0) or (x > 37.9 and x < 39.0) or (x > 44.7 and x < 46.5)
		if ember.is_on_floor() and Input.is_action_pressed("jump"):
			Input.action_release("jump")
		elif not ember.is_on_floor() or zone:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		await get_tree().physics_frame
		if i % 6 == 0:
			print(i, " ", ember.global_position, " floor ", ember.is_on_floor(), " vy %.1f" % ember.velocity.y, " jump ", Input.is_action_pressed("jump"), " hearts ", GameState.hearts)
		if x > 49.6 and ember.is_on_floor():
			break
	Input.action_release("move_forward")
	Input.action_release("jump")
