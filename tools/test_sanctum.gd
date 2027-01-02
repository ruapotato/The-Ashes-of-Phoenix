extends Node
## Plays the Sanctum's whole critical path and prints PASS/FAIL for each stage.
## Usage: ./godot --path . res://tools/test_sanctum.tscn -- play

const OUT := "res://screens/"
# every stop a player has to make, in order (x, z); "W" marks a warp statue ride (no distance)
const ROUTE := [
	[0.0, 0.2], [0.0, -18.0], [6.0, -30.6], [6.0, -24.6], [-6.0, -30.6], [-6.0, -24.6], [-12.6, -27.0], [-27.0, -27.0], [-12.6, -27.0],
	[12.6, -27.0], [17.5, -27.0], [26.0, -32.0], [26.0, -27.0], [26.0, -22.0], [23.5, -27.0], [19, -29.5], [27.0, -54.0], [27.0, -60.12],
	[10.5, -48.0], [-3.0, -46.25], [-3.0, -52.0], [-3.0, -60.0], [0.0, -75.5], [0.0, -88.0], [12.6, -88.0], [14.6, -93.5],
	[17.5, -86.75], [28.5, -82.0], [36.5, -82.5], [38.5, -90.0], [38.5, -95.0], [39.6, -82.0], "W", [15.0, -88.0],
	[12.6, -88.0], [0.0, -88.0], [0.0, -75.5], [3.0, -64.75], [3.0, -59.0], [3.0, -57.0], [-10.5, -55.5], [-49.5, -49.0],
	[-49.5, -44.0], [-45.0, -43.0], [-45.0, -24.5], [-39.0, -24.5], [-29.5, -17.5], [-12.6, -27.0], [0.0, -27.0], [0.0, -39.6],
	[-3.0, -46.25], [-3.0, -52.0], [-3.0, -60.0], [0.0, -75.5], [-12.6, -88.0], [-14.5, -83.5], [-16.0, -93.6], [-16.5, -81.0],
	[-19.0, -86.0], [-32.0, -86.0], [-34.0, -82.3], "W", [-15.0, -88.0], [-12.6, -88.0], [0.0, -100.75], [0.0, -120.0], [0.0, -139.5],
	[0.0, -147.5], [-4.6, -146.0]]

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var s: Sanctum
var fails := 0
var shots := 0
var walked := 0.0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _run()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
	# the camera has gone to show what has just opened: the door only moves when it is done looking (as in play)
	var k := 0
	while Reveal.busy > 0 and k < 900:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		k += 1


func check(what: String, ok: bool, note: String = "") -> void:
	if not ok:
		fails += 1
	print("%s  %s%s" % ["PASS" if ok else "FAIL", what, ("   [" + note + "]") if note != "" else ""])


func tp(pos: Vector3) -> void:
	ember.global_position = pos
	ember.velocity = Vector3.ZERO


func shot(pos: Vector3, yaw: float, pitch: float = -0.25) -> void:
	tp(pos)
	rig.yaw = yaw
	rig.pitch = pitch
	GameState.clear_all_messages()
	await _frames(30)
	GameState.clear_all_messages()
	await RenderingServer.frame_post_draw
	shots += 1
	get_viewport().get_texture().get_image().save_png(OUT + "sanctum_%d.png" % shots)


func lock_of(door: Node) -> Interactable:
	for c in door.get_children():
		if c is Interactable:
			return c
	return null


func prompt(text: String) -> Interactable:
	for n in get_tree().get_nodes_in_group("interactable"):
		if (n as Interactable).prompt == text and n.is_inside_tree() and s.is_ancestor_of(n):
			return n
	return null


func kill_all(dmg: int = 2) -> void:
	for round_ in 12:
		var any := false
		for e in get_tree().get_nodes_in_group("enemy"):
			# (a room's foes wait there, still, before she walks in: they belong to that room's test, not this one)
			if is_instance_valid(e) and not e is Warden and not (e as Node).get_meta("held", false):
				any = true
				if e is FoeElite:
					(e as FoeElite).put_down(ember)
				elif e is FoeKit:
					if not (e as FoeKit).dying:
						(e as FoeKit).die()      # (one of those beaten by a way of its own: tools/test_foes plays each)
				else:
					e.take_hit(ember, dmg)
		if not any:
			return
		await _frames(22)


## Runs Ember toward `target` with real inputs (camera-relative forward). `jump_if` presses and holds jump.
func walk(target: Vector3, tol: float = 0.6, max_frames: int = 600, jump_if: Callable = Callable()) -> bool:
	var ok := false
	Input.action_press("move_forward")
	for i in max_frames:
		GameState.clear_all_messages()
		var d: Vector3 = target - ember.global_position
		d.y = 0.0
		if d.length() < tol and ember.is_on_floor():
			ok = true
			break
		rig.yaw = atan2(-d.x, -d.z)
		rig.rotation = Vector3(rig.pitch, rig.yaw, 0)
		if jump_if.is_valid() and not Input.is_action_pressed("jump") and jump_if.call():
			Input.action_press("jump")
		var before: Vector3 = ember.global_position
		await get_tree().physics_frame
		walked += (ember.global_position - before).length()
	Input.action_release("move_forward")
	Input.action_release("jump")
	return ok


func door_open(d: Node3D) -> bool:
	return d.position.y < float(d.get_meta("base_y", 0.0)) - 1.5


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	GameState.clear_all_messages()
	ember = main.player
	rig = main.rig
	GameState.give_item("emberblade")
	GameState.give_item("wingshield")
	await main.goto("sanctum")
	await _frames(20)
	GameState.clear_all_messages()
	s = main.area
	check("entered: spawn at the threshold, no plume, 3 hearts", main.area_name == "sanctum" and ember.global_position.distance_to(Vector3(0, 0.1, 0.2)) < 1.0 and not GameState.has_item("phoenix_plume") and GameState.hearts == 3)

	# ---- keys and locks
	var small := 0
	var great := 0
	for n in get_tree().get_nodes_in_group("interactable"):
		if (n as Interactable).prompt == "Unlock the door":
			small += 1
		elif (n as Interactable).prompt == "Open the great door":
			great += 1
	var key_sources: int = (1 if s._key1 else 0) + (1 if s._urns.has(Sanctum.KEY_URN) else 0) + (1 if s._key3 else 0)
	check("3 small-key locks, 3 small keys, 1 boss door, 1 boss key", small == 3 and key_sources == 3 and great == 1 and s._boss_chest != null, "locks %d keys %d great %d" % [small, key_sources, great])
	await shot(Vector3(0, 0.1, -1.0), 0.0)

	# ---- riddle 1: the braziers
	tp(Vector3(0.0, 0.1, -17.4))
	await _frames(10)
	await shot(Vector3(0.0, 0.1, -16.44), 0.0, -0.3)
	s._braziers["ash"]["inter"].action.call()
	s._braziers["wing"]["inter"].action.call()
	check("riddle 1 rejects a wrong order (ash, wing)", s._progress == 0 and not s._braziers["ash"]["lit"] and not s._braziers["wing"]["lit"] and not door_open(s._door_riddle))
	GameState.clear_all_messages()
	for id: String in ["ash", "egg", "wing", "flame"]:
		s._braziers[id]["inter"].action.call()
	await _frames(70)
	GameState.clear_all_messages()
	check("riddle 1 solved (ash, egg, wing, flame): west door opens", s._progress == 4 and door_open(s._door_riddle))
	lock_of(s._lock1).action.call()
	check("lock 1 refuses without a key", not door_open(s._lock1) and GameState.message_text != "")
	GameState.clear_all_messages()

	# ---- hall of cinders: sealed fight, key 1
	check("key 1 chest is hidden until the hall is cleared", not s._key1.visible and not s._key1._inter.enabled)
	tp(Vector3(-23.5, 0.1, -27.0))
	await _frames(70)
	var f: Dictionary = s.fight("cinders")
	check("hall of cinders seals and spawns 4 foes", int(f["state"]) == 1 and (f["foes"] as Array).size() == 4 and not door_open(s._door_riddle) and not door_open(s._door_cellar))
	await shot(Vector3(-16.5, 0.1, -23.5), PI * 0.5 - 0.3, -0.2)
	await kill_all()
	await _frames(70)
	check("hall of cinders cleared: doors open, chest appears", int(f["state"]) == 2 and door_open(s._door_riddle) and door_open(s._door_cellar) and s._key1.visible)
	GameState.clear_all_messages()
	s._key1._inter.action.call()
	check("small key 1 obtained", GameState.keys == 1)
	GameState.clear_all_messages()
	check("the perch and the balcony cannot be reached yet (no way up, statue asleep)", not s._balcony_warp.enabled and not s._balcony_seen)
	await shot(Vector3(-16.5, 0.1, -37.5), PI * 0.5 + 0.45, -0.05)     # the balcony and the perch, seen from below
	await shot(Vector3(-22.0, 0.1, -6.5), PI, -0.25)     # the cellar

	# ---- lock 1, and the east wing: two dozen metres up and down again before the second lock
	lock_of(s._lock1).action.call()
	await _frames(120)
	check("lock 1 opens with key 1", door_open(s._lock1) and GameState.keys == 0)
	tp(Vector3(14.6, 0.1, -27.0))
	await _frames(20)
	GameState.clear_all_messages()
	await shot(Vector3(14.0, 0.1, -27.0), -PI / 2.0, -0.3)
	var st: SanctumSteps.SinkStone = s.stones[1]
	tp(Vector3(24.0, 0.15, -28.6))
	await _frames(30)
	var held: float = st.position.y
	await _frames(80)
	check("a drowsing stone bears her a moment, then goes down under her", held > -0.1 and st.position.y < -0.5, "%.2f, then %.2f" % [held, st.position.y])
	var h1: int = GameState.hearts
	for i in 500:
		await get_tree().physics_frame
		if GameState.hearts < h1:
			break
	await _frames(20)
	check("ridden all the way down it costs a heart, and she is back on the ledge she left", GameState.hearts == h1 - 1 and ember.global_position.distance_to(Vector3(14.6, 0, -27.0)) < 1.5, "at %s" % ember.global_position)
	await _frames(200)
	check("left alone it comes up again", absf(st.position.y) < 0.05)
	GameState.heal_full()
	await shot(Vector3(55.0, 0.1, -8.0), -PI * 0.25, 0.3)
	await shot(Vector3(58.5, 9.1, -23.6), 0.0, -0.1)
	check("four censers swing across the high walk", s.censers.size() == 4 and absf(s.censers[0].rotation.z) + absf(s.censers[1].rotation.z) > 0.01)
	for q: Vector3 in [Vector3(56.0, 8.6, -30.0), Vector3(61.2, 8.6, -40.0), Vector3(57.0, 8.6, -47.6)]:
		GameState.heal_full()
		tp(q)
		await _frames(50)
		GameState.clear_all_messages()
		check("the slag beside the walk costs a heart and sends her back to its head", GameState.hearts == GameState.max_hearts - 1 and ember.global_position.distance_to(s.WALK_HEAD) < 1.0, "at %s" % ember.global_position)
		await _frames(80)
	GameState.heal_full()
	for z: float in s.RESTS:
		tp(Vector3(58.5, 9.15, z))
		await _frames(260)
		check("a round flag is out of reach of the bowls", GameState.hearts == GameState.max_hearts and absf(ember.global_position.z - z) < 0.3)
	for x: float in [57.55, 59.45]:
		GameState.heal_full()
		tp(Vector3(x, 9.1, -31.4))
		await _frames(200)
		check("the edge of the path under a bowl is not", GameState.hearts < GameState.max_hearts)
	# on the way home she has wings: from the north door, down every lane of air, setting out at six different moments
	var had: bool = GameState.has_item("phoenix_plume")
	GameState.items["phoenix_plume"] = true
	for lane: float in [56.0, 57.2, 58.5, 59.8, 61.0]:
		var free := 0
		var far := 0
		for go_ in 6:
			GameState.heal_full()
			tp(Vector3(clampf(lane, 57.0, 60.0), 9.1, -49.9))
			await _frames(70 + go_ * 23)
			ember._invuln = 0.0
			Input.action_press("move_forward")
			Input.action_press("jump")
			for i in 260:
				GameState.clear_all_messages()
				var to := Vector3(lane, 0, -36.0) - ember.global_position
				if ember.global_position.z > -40.0:
					to = Vector3(58.5, 0, -36.0) - ember.global_position
				rig.yaw = atan2(-to.x, -to.z)
				await get_tree().physics_frame
				if GameState.hearts < GameState.max_hearts or ember.global_position.z > -37.4 and ember.is_on_floor():
					break
			Input.action_release("jump")
			Input.action_release("move_forward")
			var over: bool = ember.global_position.z > -38.0 and ember.global_position.z < -30.0
			far += 1 if over else 0
			free += 1 if over and GameState.hearts == GameState.max_hearts else 0
			await _frames(6)
		print("      gliding home at x %.1f: over the first two bowls %d times in 6, unhurt %d" % [lane, far, free])
		check("no lane of air past the bowls is simply safe", free < 6)
	if not had:
		GameState.items.erase("phoenix_plume")
	GameState.heal_full()
	await _frames(80)
	tp(s.AVIARY + Vector3(0, 0.1, 3.4))
	await _frames(20)
	GameState.clear_all_messages()
	await shot(s.AVIARY + Vector3(0, 0.1, 6.0), 0.0, -0.15)
	var told := 0
	for id: String in ["dawn", "noon", "dusk"]:
		var it: Interactable = prompt("Listen to the bird of %s" % id.to_upper())
		if it:
			it.action.call()
			if GameState.message_text != "":
				told += 1
			GameState.clear_all_messages()
	check("all three birds speak", told == 3)
	var n_before: int = get_tree().get_nodes_in_group("enemy").size()
	s._urns["dawn"].action.call()
	await _frames(5)
	check("riddle 2 rejects a wrong urn (dawn): no key, a cinderling bites, the way on stays shut", GameState.keys == 0 and get_tree().get_nodes_in_group("enemy").size() == n_before + 1 and not s._urn_done and not door_open(s._door_run))
	GameState.clear_all_messages()
	await kill_all()
	s._urns["noon"].action.call()
	await _frames(70)
	check("riddle 2 solved (noon): small key 2 obtained, the way on opens", GameState.keys == 1 and s._urn_done and door_open(s._door_run))
	GameState.clear_all_messages()

	# ---- the slag run
	tp(Vector3(80.0, 8.4, -54.0))
	await _frames(12)
	GameState.clear_all_messages()
	check("on the slope something is let go above her", s._run_state == 1 and s.slag.going)
	tp(Vector3(84.8, 0.1, -29.5))
	var i2 := 0
	h1 = GameState.hearts
	while s._run_state == 1 and i2 < 900:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		i2 += 1
	await _frames(60)
	GameState.clear_all_messages()
	check("the ball goes by the niche without touching her, breaks at the bottom, and opens the bad old wall", s._run_state == 2 and GameState.hearts == h1 and s.done("run") and s._run_wall.is_empty(), "%.1f s" % (i2 / 60.0))
	for q: Vector3 in [Vector3(77.95, 5.2, -44.0), Vector3(82.05, 5.2, -44.0), Vector3(77.5, 0.1, -24.6), Vector3(82.5, 0.1, -24.6)]:
		GameState.heal_full()
		tp(q)
		await _frames(70)
		s.slag.start()
		s.slag._hit = 0.0
		i2 = 0
		while s.slag.going and i2 < 900:
			GameState.clear_all_messages()
			await get_tree().physics_frame
			i2 += 1
		check("against the wall or in a corner, the ball finds her", GameState.hearts == GameState.max_hearts - 1, "from %s" % q)
		await _frames(80)
		GameState.clear_all_messages()
	GameState.heal_full()
	var ok0: bool = await walk(Vector3(79.0, 0, -27.6), 0.6)
	ok0 = ok0 and await walk(Vector3(64.6, 0, -27.6), 0.6)
	check("she can walk through where it was", ok0)
	await kill_all()

	# ---- the coffer court: the shelf is out of reach until the block is home
	tp(Vector3(56.4, 0.1, -48.2))
	await _frames(10)
	await walk(Vector3(53.0, 0, -48.2), 0.5, 160, func() -> bool: return ember.global_position.x < 55.6)
	check("the shelf cannot be caught from the floor", ember.global_position.y < 0.5, "at %s" % ember.global_position)
	tp(Vector3(63.2, 0.1, -38.6))
	await _frames(10)
	var pushed := 0
	Input.action_press("move_forward")
	for i in 900:
		GameState.clear_all_messages()
		rig.yaw = PI / 2.0
		await get_tree().physics_frame
		pushed += 1 if ember.model.anim != null and ember._push_t > 0.0 else 0
		if s.coffer.position.x < 55.02:
			break
	Input.action_release("move_forward")
	var corner: Vector3 = s.coffer.position
	check("she has her hands on it all the way", pushed > 180, "%d frames" % pushed)
	tp(Vector3(55.0, 0.1, -36.8))
	await _frames(10)
	Input.action_press("move_forward")
	for i in 900:
		GameState.clear_all_messages()
		rig.yaw = 0.0
		await get_tree().physics_frame
		if s.coffer.there:
			break
	Input.action_release("move_forward")
	check("the block goes along its groove, round the corner and home", absf(corner.x - 55.0) < 0.1 and s.coffer.there and s.done("coffer"), "%s, %s" % [corner, s.coffer.position])
	GameState.clear_all_messages()
	await shot(Vector3(61.0, 0.1, -42.0), PI * 0.25, -0.1)
	tp(Vector3(57.4, 0.1, -47.6))
	await _frames(10)
	ok0 = await walk(Vector3(55.0, 0, -47.6), 0.5, 200, func() -> bool: return ember.global_position.x < 56.9)
	ok0 = ok0 and ember.global_position.y > 1.2
	ok0 = ok0 and await walk(Vector3(52.9, 0, -47.8), 0.6, 200, func() -> bool: return ember.global_position.x < 55.2)
	check("from the block she reaches the shelf (real inputs)", ok0 and ember.global_position.y > 2.7, "at %s" % ember.global_position)
	lock_of(s._lock2).action.call()
	await _frames(120)
	check("lock 2 opens with key 2", door_open(s._lock2) and GameState.keys == 0)

	# ---- the span without wings: the fire returns her to the ledge
	tp(Vector3(-3.0, 1.1, -49.6))
	rig.yaw = 0.0
	await _frames(20)
	GameState.clear_all_messages()
	var hearts0: int = GameState.hearts
	var burned := false
	Input.action_press("move_forward")
	for i in 240:
		GameState.clear_all_messages()
		if ember.global_position.z < -51.7 and not Input.is_action_pressed("jump"):
			Input.action_press("jump")
		await get_tree().physics_frame
		if GameState.hearts < hearts0:
			burned = true
			break
	Input.action_release("move_forward")
	Input.action_release("jump")
	await _frames(5)
	check("without the plume a running jump from the launch ledge falls short; she is returned to the near ledge, one heart down", burned and ember.global_position.distance_to(Vector3(0.0, 0.3, -44.0)) < 2.5, "at %s" % ember.global_position)
	GameState.heal_full()
	await _frames(80)

	# ---- the brute's roost: mini-boss, the plume
	tp(Vector3(39.6, 3.0, -48.0))
	await _frames(70)
	GameState.clear_all_messages()
	f = s.fight("roost")
	check("the roost seals; a Cinder Brute (7 hp) stands in it", int(f["state"]) == 1 and is_instance_valid(s._brute) and s._brute.hp == 7 and not door_open(s._lock2) and not door_open(s._door_roost_exit), "state %d, brute %s hp %s, lock2 open %s, exit open %s" % [int(f["state"]), is_instance_valid(s._brute), s._brute.hp if is_instance_valid(s._brute) else -1, door_open(s._lock2), door_open(s._door_roost_exit)])
	await shot(Vector3(27.0, 0.1, -44.38), 0.0, -0.2)
	for i in 4:
		s._brute.take_hit(ember, 1)
		await _frames(22)
	await _frames(5)
	check("hurt, the brute sheds two cinderlings", (f["foes"] as Array).size() == 3 and s._brute.hp == 3)
	for i in 3:
		if is_instance_valid(s._brute):
			s._brute.take_hit(ember, 1)
		await _frames(22)
	await kill_all()
	await _frames(70)
	GameState.clear_all_messages()
	check("brute down: plume chest appears, entry and west doors open", int(f["state"]) == 2 and s._plume_chest.visible and door_open(s._lock2) and door_open(s._door_roost_exit))
	GameState.heal_full()
	s._chest.action.call()
	check("the PHOENIX PLUME obtained from the chest", GameState.has_item("phoenix_plume"))
	GameState.clear_all_messages()

	# ---- the span with wings (real inputs)
	tp(Vector3(-3.0, 1.1, -49.6))
	rig.yaw = 0.0
	await _frames(20)
	hearts0 = GameState.hearts
	var peak := 0.0
	Input.action_press("move_forward")
	for i in 400:
		GameState.clear_all_messages()
		if ember.global_position.z < -51.7 and not Input.is_action_pressed("jump"):
			Input.action_press("jump")
		await get_tree().physics_frame
		if ember.global_position.z < -55.4 and ember.global_position.z > -55.6 and shots < 50 and peak == 0.0:
			peak = ember.global_position.y
			await RenderingServer.frame_post_draw
			shots += 1
			get_viewport().get_texture().get_image().save_png(OUT + "sanctum_%d.png" % shots)
		if ember.is_on_floor() and ember.global_position.z < -59.0:
			break
	Input.action_release("move_forward")
	Input.action_release("jump")
	check("glide north across the Broken Span with real inputs", ember.global_position.z < -59.0 and ember.global_position.y > -0.2 and GameState.hearts == hearts0, "landed %s, y over mid-pit %.2f" % [ember.global_position, peak])
	await kill_all()
	# and back again from the eastern ledge
	tp(Vector3(3.0, 1.1, -61.4))
	rig.yaw = PI
	await _frames(20)
	Input.action_press("move_forward")
	for i in 400:
		GameState.clear_all_messages()
		if ember.global_position.z > -59.3 and not Input.is_action_pressed("jump"):
			Input.action_press("jump")
		await get_tree().physics_frame
		if ember.is_on_floor() and ember.global_position.z > -52.0:
			break
	Input.action_release("move_forward")
	Input.action_release("jump")
	check("glide back south across the span (two-way, no soft-lock)", ember.global_position.z > -52.0 and ember.global_position.y > -0.2 and GameState.hearts == hearts0, "landed %s" % ember.global_position)

	# ---- the ember niche (optional): sealed fight, ember shard
	tp(Vector3(-25.0, 0.1, -64.0))
	await _frames(70)
	f = s.fight("niche")
	var sealed: bool = int(f["state"]) == 1 and not door_open(s._door_niche) and not s._shard_chest.visible
	await kill_all()
	await _frames(70)
	var shards0: int = GameState.shards
	s._shard_chest._inter.action.call()
	check("optional niche: seals, clears, gives an ember shard", sealed and int(f["state"]) == 2 and door_open(s._door_niche) and GameState.shards == shards0 + 1)
	GameState.clear_all_messages()
	await shot(Vector3(-17.0, 0.1, -64.0), PI / 2.0, -0.2)

	# ---- the gallery
	tp(Vector3(0.0, 0.1, -80.5))
	await _frames(20)
	GameState.clear_all_messages()
	await shot(Vector3(0.0, 0.1, -78.25), 0.0, -0.2)
	await kill_all()
	lock_of(s._lock3).action.call()
	lock_of(s._boss_door).action.call()
	check("lock 3 and the boss door refuse: no key, no boss key", not door_open(s._lock3) and not door_open(s._boss_door))
	GameState.clear_all_messages()

	# ---- the flue: timed gate, the damper
	tp(Vector3(25.4, 0.1, -93.4))
	await _frames(20)
	await kill_all()
	await shot(Vector3(14.5, 0.1, -87.0), -PI / 2.0 - 0.3, -0.3)
	tp(Vector3(25.4, 0.1, -93.4))
	await _frames(5)
	s._crystal.take_hit(ember, 1)
	await _frames(60)
	check("crystal struck: the far gate opens", door_open(s._gate))
	await _frames(int(Sanctum.GATE_TIME * 60) + 30)
	check("...and shuts again after ten seconds", not door_open(s._gate))
	GameState.heal_full()
	s._crystal.take_hit(ember, 1)
	var t0: int = Engine.get_physics_frames()
	var ok: bool = await walk(Vector3(28.8, 0, -89.4), 0.5)
	for i in 300:                     # the first row of fires has just gone down: follow it in
		await get_tree().physics_frame
		var br: float = fposmod(s._breath_t, Sanctum.BREATH)
		if br > Sanctum.BLAZE + 0.1 and br < Sanctum.BLAZE + 0.2:
			break
	var flue_hearts: int = GameState.hearts
	ok = ok and await walk(Vector3(37.4, 0, -87.6), 0.6)
	ok = ok and GameState.hearts == flue_hearts
	ok = ok and await walk(Vector3(38.5, 0, -88.0), 0.5)
	ok = ok and await walk(Vector3(38.5, 0, -92.5), 0.5)
	var secs: float = (Engine.get_physics_frames() - t0) / 60.0
	check("timed run with real inputs: crystal -> across between the breaths of fire, unburnt -> through the gate before it shuts", ok and ember.global_position.z < -91.0 and secs < Sanctum.GATE_TIME, "%.1f s of %.0f" % [secs, Sanctum.GATE_TIME])
	await _frames(int(Sanctum.GATE_TIME * 60))
	check("the gate never shuts her inside the alcove", door_open(s._gate))
	check("the fire under the span is still burning; pit door shut", s._span_hot and s._span_lava.visible and not door_open(s._door_bed))
	tp(Vector3(32.5, 0.1, -83.0))
	h1 = GameState.hearts
	var least := h1
	for i in 240:                     # (the lowest it goes: a fire she only stands near mends her again)
		await get_tree().physics_frame
		least = mini(least, GameState.hearts)
	check("standing in the middle of the grating burns", least < h1, "%d -> %d" % [h1, least])
	GameState.heal_full()
	tp(Vector3(38.5, 0.1, -93.6))
	await _frames(10)
	s._damper.action.call()
	for i in 700:
		await get_tree().physics_frame
		if not ember.frozen and i > 20:
			break
	await _frames(70)
	GameState.clear_all_messages()
	check("damper hauled (multi-room puzzle): span fire out, door in the pit wall open, gate stays open", not s._span_hot and not s._span_lava.visible and door_open(s._door_bed) and door_open(s._gate))
	tp(Vector3(38.5, 0.1, -87.6))
	await _frames(5)
	h1 = GameState.hearts
	check("and the grating is cold: she walks back over it", await walk(Vector3(15.0, 0, -88.0), 0.6) and GameState.hearts == h1)

	# ---- down into the cooled pit, the undercroft
	tp(Vector3(3.0, 0.1, -60.0))
	rig.yaw = PI
	await _frames(10)
	hearts0 = GameState.hearts
	ok = await walk(Vector3(3.0, 0, -56.0), 0.7, 300)
	check("walk off the ledge into the cooled pit: she lands on its bed unharmed", ok and absf(ember.global_position.y + 4.5) < 0.2 and GameState.hearts == hearts0, "at %s" % ember.global_position)
	await shot(Vector3(4.0, -4.4, -55.5), PI / 2.0, -0.15)
	var up: Interactable = prompt("Ride the ember up to the span")
	check("the pit bed has a statue back up", up != null)
	ok = await walk(Vector3(-9.0, 0, -55.5), 0.6)
	ok = ok and await walk(Vector3(-46.8, 0, -55.6), 0.6, 700)
	await _frames(40)
	f = s.fight("undercroft")
	check("walked through the pit door into the undercroft (lower level); it seals", ok and int(f["state"]) == 1 and (f["foes"] as Array).size() >= 3 and not door_open(s._door_bed) and absf(ember.global_position.y + 4.5) < 0.2, "walked %s, state %d, %d foes, at %s" % [ok, int(f["state"]), (f["foes"] as Array).size(), ember.global_position])
	GameState.clear_all_messages()
	await shot(Vector3(-48.5, -4.4, -56.5), PI / 2.0 - 0.5, -0.2)
	# one thing at a time: the second guard and the moth wait for the first guard to fall, whatever becomes of the cinderling
	var moths := func() -> int: return (f["foes"] as Array).filter(func(e: Variant) -> bool: return is_instance_valid(e) and e is Moth).size()
	var second: EliteKiln = (f["foes"] as Array).back()
	(f["foes"][1] as Node).queue_free()
	await _frames(40)
	var apart: bool = moths.call() == 0 and not second._after_them.is_empty()
	(s._under_first as Node).queue_free()
	await _frames(40)
	check("the undercroft sends them one after the other", apart and moths.call() == 1 and int(f["state"]) == 1, "%d moths" % moths.call())
	await kill_all()
	await _frames(70)
	GameState.clear_all_messages()
	check("undercroft cleared: both doors open", int(f["state"]) == 2 and door_open(s._door_bed) and door_open(s._door_under))
	GameState.heal_full()

	# ---- the stair of ash, up to the balcony over the hall of cinders, key 3, glide to the perch
	ok = await walk(Vector3(-49.5, 0, -48.0), 0.6, 400)
	ok = ok and await walk(Vector3(-49.5, 0, -43.0), 0.6) and await walk(Vector3(-45.0, 0, -43.0), 0.6)
	await shot(ember.global_position, PI, -0.05)
	ok = ok and await walk(Vector3(-45.0, 0, -24.5), 0.6, 900)
	await shot(ember.global_position, 0.0, -0.45)
	check("walked up the Stair of Ash with real inputs (-4.5 to +3)", ok and absf(ember.global_position.y - 3.0) < 0.2, "at %s" % ember.global_position)
	GameState.clear_all_messages()
	s._key3._inter.action.call()
	check("small key 3 is at the head of the stair", GameState.keys == 1 and s._key3.global_position.distance_to(ember.global_position) < 3.0)
	GameState.clear_all_messages()
	ok = await walk(Vector3(-39.6, 0, -24.5), 0.5)
	await _frames(5)
	check("out through the high doorway onto the balcony of the Hall of Cinders (revisit); its statue wakes", ok and absf(ember.global_position.y - 3.0) < 0.2 and s._balcony_seen and s._balcony_warp.enabled)
	await shot(ember.global_position, atan2(9.9, -7.0), -0.3)
	ok = await walk(Vector3(-30.9, 0, -17.6), 0.9, 400, func() -> bool: return ember.global_position.x > -38.35)
	check("glide from the balcony to the perch with real inputs", ok and absf(ember.global_position.y - Sanctum.PERCH) < 0.2, "at %s" % ember.global_position)
	var purse0: int = GameState.sunstones
	s._perch_chest._inter.action.call()
	check("on the perch a purse of 50, and no second key", GameState.keys == 1 and GameState.sunstones == purse0 + 50)
	GameState.clear_all_messages()
	tp(Vector3(-34.0, 0.1, -38.6))
	await _frames(5)
	s._balcony_warp.action.call()
	await _frames(5)
	check("a missed glide can be retried: the statue carries her back up", absf(ember.global_position.y - 3.0) < 0.4)

	# ---- lock 3, riddle 3: the tally
	lock_of(s._lock3).action.call()
	await _frames(120)
	check("lock 3 opens with key 3; no keys left over, no locks left shut", door_open(s._lock3) and GameState.keys == 0)
	tp(Vector3(-15.5, 0.1, -88.0))
	await _frames(20)
	GameState.clear_all_messages()
	await kill_all()
	await shot(Vector3(-14.6, 0.1, -88.6), PI / 2.0, -0.15)
	check("the shutters: at first the ray goes past the first mirror into the wall, the eye is dark", not s._cast_ray() and not door_open(s._door_eye))
	for i in s.mirrors.size():
		while int(s.mirrors[i]["turn"]) != int(Sanctum.MIRRORS[i][2]):
			s.mirrors[i]["inter"].action.call()
	await _frames(70)
	check("three mirrors turned: the ray meets the eye, the door goes down, and it is kept", s._shutters_done and s.done("shutters") and door_open(s._door_eye))
	GameState.clear_all_messages()
	await shot(Vector3(-15.0, 0.1, -89.0), PI / 2.0, -0.2)

	# ---- the wheel (real inputs)
	tp(Vector3(-40.4, 0.1, -88.0))
	await _frames(20)
	GameState.clear_all_messages()
	await shot(Vector3(-38.6, 0.1, -88.0), PI / 2.0, 0.05)
	tp(Vector3(-42.1, 0.1, -88.0))
	var board: AnimatableBody3D = null
	for i in 1200:
		await get_tree().physics_frame
		for bd: AnimatableBody3D in s._wheel_boards:
			if bd.position.x > Sanctum.WHEEL.x and bd.position.y > -0.35 and bd.position.y < -0.05:
				board = bd
		if board != null:
			break
	ok = await walk(board.position, 0.6, 90)
	var high := 0.0
	for i in 1200:
		await get_tree().physics_frame
		high = maxf(high, ember.global_position.y)
		if board.position.x < Sanctum.WHEEL.x and board.position.y < 0.7:
			break
	ok = ok and await walk(Vector3(-58.4, 0, -88.0), 0.6, 150)
	check("the wheel carries her up, over the wall and down the far side", ok and high > 11.0 and absf(ember.global_position.y) < 0.2, "highest %.1f, now at %s" % [high, ember.global_position])

	# ---- riddle 3: the tally
	var vx: float = Sanctum.VAULT_X
	tp(Vector3(-13.0 + vx, 0.1, -88.0))
	await _frames(10)
	GameState.clear_all_messages()
	await shot(Vector3(-12.2 + vx, 0.1, -87.0), PI / 2.0, -0.12)
	await shot(Vector3(-14.0 + vx, 0.1, -90.2), 0.0, 0.05)
	var chain: Interactable = prompt("Pull the chain")
	chain.action.call()
	await _frames(5)
	check("riddle 3: a wrong count (1,1,1) is told how many are right, and nothing is reset or sprung on her", not s._tally_done and not s._boss_chest.visible and s._tally_misses == 1 and GameState.message_text != "")
	GameState.clear_all_messages()
	for step: Array in [["flame", 3], ["wing", 1]]:
		for i in int(step[1]):
			s._wheels[step[0]]["inter"].action.call()
	chain.action.call()
	await _frames(5)
	check("two of three: it says so, and the wheels stay as she left them", GameState.message_text != "" and not s._tally_done and int(s._wheels["flame"]["n"]) == 4)
	GameState.clear_all_messages()
	for i in 2:
		s._wheels["egg"]["inter"].action.call()
	check("wheels turned to flame 4, wing 2, egg 3", int(s._wheels["egg"]["n"]) == 3 and (s._wheels["egg"]["inter"] as Interactable).prompt.contains("shows 3"))
	chain.action.call()
	check("riddle 3 solved: the picture goes over to the island, and she is held", s._tally_done and s._boss_chest.visible and ember.frozen)
	for i in 600:
		await get_tree().physics_frame
		if i == 170:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OUT + "sanctum_arrival.png")
		if not ember.frozen:
			break
	await _frames(5)
	check("...and handed back, with the chest standing there", not ember.frozen and rig.camera.current and s._boss_chest._inter.enabled and absf(s._boss_chest.position.y + 1.5) < 0.01)
	GameState.clear_all_messages()
	tp(Vector3(-12.5 + vx, 0.1, -86.0))
	await _frames(10)
	ok = await walk(Vector3(-27.0 + vx, 0, -85.6), 1.2, 500, func() -> bool: return ember.global_position.x < -16.7 + vx)
	check("glide down to the nest island with real inputs", ok and absf(ember.global_position.y + 1.5) < 0.2, "at %s" % ember.global_position)
	s._boss_chest._inter.action.call()
	check("BOSS KEY obtained", GameState.boss_key)
	GameState.clear_all_messages()
	prompt("Ride the ember back to the ledge").action.call()
	await _frames(5)
	check("the island's statue carries her back to the ledge", ember.global_position.x > -17.0 + vx and ember.global_position.y > -0.2)
	prompt("Ride the ember back to the Gallery of Ages").action.call()
	await _frames(5)
	check("and the other, once the key is taken, all the way home", ember.global_position.distance_to(Vector3(-7.5, 0.3, -88.0)) < 1.0)

	# ---- the boss
	lock_of(s._boss_door).action.call()
	await _frames(120)
	check("the boss door opens with the boss key", door_open(s._boss_door) and not GameState.boss_key)
	tp(Vector3(0.0, 0.1, -110.5))
	await _frames(70)
	GameState.clear_all_messages()
	f = s.fight("crown")
	check("the arena seals; %s rises (%d hp, rings of fire)" % [Sanctum.BOSS, SanctumSentinel.HP], int(f["state"]) == 1 and is_instance_valid(s._sentinel) and s._sentinel is SanctumSentinel and s._sentinel.hp == SanctumSentinel.HP and not door_open(s._boss_door))
	# she falls in battle: she must rise outside, with the door open and the fight reset
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(0, 0, -1))
	await _frames(30)
	while ember.dying:
		GameState.clear_all_messages()
		await _frames(1)
	await _frames(40)
	GameState.clear_all_messages()
	# (the Sentinel stands in its hall again, still, as it did before she first walked in: that is the fight reset)
	check("dying to the boss is not a soft-lock: she rises in the gallery, door open, fight reset", ember.global_position.z > -100.0 and int(f["state"]) == 0 and door_open(s._boss_door) and get_tree().get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return e is Warden and not e.is_queued_for_deletion() and not e.get_meta("held", false)).is_empty(), "at %s" % ember.global_position)
	tp(Vector3(0.0, 0.1, -111.36))
	await _frames(70)
	GameState.clear_all_messages()
	s._sentinel.take_hit(ember, 1)
	check("its stone turns a blow outside the recovery window", s._sentinel.hp == SanctumSentinel.HP)
	check("four pyres of its own stand round it", s._sentinel.pyres.size() == 4 and s._sentinel.pyres.all(func(p: Variant) -> bool: return is_instance_valid(p) and (p as Node3D).is_inside_tree()))
	var stung := false
	var shot_done := false
	var bare_turned := false         # a slam on the bare floor: recovering, and still no blade bites
	var cracked := 0
	var was := ""
	for i in 5400:
		GameState.clear_all_messages()
		if not is_instance_valid(s._sentinel) or s._sentinel.hp <= 0:
			break
		var w: SanctumSentinel = s._sentinel
		if GameState.hearts < GameState.max_hearts:
			stung = true
			GameState.heal_full()
		if w._state == "windup" and not shot_done:
			shot_done = true
			rig.yaw = atan2(-(w.global_position.x - ember.global_position.x), -(w.global_position.z - ember.global_position.z))
			rig.pitch = -0.15
			await _frames(20)
			await RenderingServer.frame_post_draw
			shots += 1
			get_viewport().get_texture().get_image().save_png(OUT + "sanctum_%d.png" % shots)
		if w._state == "recover" and was == "slam":
			if w.heart_open():
				cracked += 1
			elif not bare_turned:
				var hp0: int = w.hp
				w.take_hit(ember, 1)
				bare_turned = w.hp == hp0
		was = w._state
		if w.heart_open():
			w.take_hit(ember, 1)
		elif w._state == "chase" and i % 30 == 0 and shot_done:
			# she waits behind one of its pyres, so that its fists come down on it
			var best: Node3D = null
			for q: Variant in w.pyres:
				if is_instance_valid(q) and (q as SanctumSentinel.Pyre).standing() and (best == null or (q as Node3D).global_position.distance_to(w.global_position) < best.global_position.distance_to(w.global_position)):
					best = q
			if best != null:
				var line: Vector3 = best.global_position - w.global_position
				line.y = 0.0
				tp(best.global_position + line.normalized() * 1.6 + Vector3(0, 0.1, 0))
		await get_tree().physics_frame
	check("a slam on the bare floor cracks nothing: the blade still rings off it", bare_turned)
	check("its fists on one of its pyres crack it open, the heart showing", cracked >= 1, "%d times" % cracked)
	await kill_all()
	await _frames(120)
	check("its slam or shockwave hurts someone standing on the floor", stung)
	check("boss killed through take_hit while cracked open: way on opens, +1 heart, healed, flags set", int(f["state"]) == 2 and door_open(s._door_vault) and door_open(s._boss_door) and GameState.max_hearts == 4 and GameState.hearts == 4 and GameState.flags.get("sanctum_cleared", false), "max hearts %d" % GameState.max_hearts)
	GameState.clear_all_messages()

	# ---- the vault
	await shot(Vector3(0.0, 0.1, -142.0), 0.0, -0.2)
	var look: Interactable = null
	for n in get_tree().get_nodes_in_group("interactable"):
		if (n as Interactable).prompt == "Look at the mural" and (n as Node3D).global_position.z < -140.0:
			look = n
	look.action.call()
	check("the mural is in the vault and reads as written", GameState.message_text != "")
	GameState.clear_all_messages()
	check("no keys in hand, no lock unopened at the end", GameState.keys == 0 and not GameState.boss_key and door_open(s._lock1) and door_open(s._lock2) and door_open(s._lock3))
	prompt("Step into the light").action.call()
	await _frames(150)
	check("the exit leads to the hollow", main.area_name == "hollow")

	# ---- debug_complete on a clean slate
	GameState.new_game()
	var fresh := Sanctum.new()
	fresh.debug_complete()
	check("debug_complete(): plume, boss heart, flags", GameState.has_item("phoenix_plume") and GameState.max_hearts == 4 and GameState.flags.get("sanctum_cleared", false) and GameState.flags.get("sanctum_boss", false))
	fresh.free()

	var total := 0.0
	var last: Variant = null
	for w: Variant in ROUTE:
		if w is String:
			last = null
			continue
		var v := Vector2(float(w[0]), float(w[1]))
		if last != null:
			total += v.distance_to(last)
		last = v
	print("critical path (every required stop, straight lines between them, warps free): %.0f m  = %.0f s of pure running at 5.5 m/s" % [total, total / 5.5])
	print("distance actually covered with real inputs during this test: %.0f m" % walked)
	print("%d screenshots saved" % shots)
	print("RESULT: %s (%d failed)" % ["ALL PASS" if fails == 0 else "FAILURES", fails])
