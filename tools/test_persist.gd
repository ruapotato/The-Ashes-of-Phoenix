extends Node
## Proves that what is done in a dungeon stays done: across leaving by the front door and coming back,
## and across quitting and loading (saved to a scratch file - the real save is never touched).
##
## For each dungeon: play part of it through the code a player triggers (teleporting between the stops),
## then (a) walk out of the front door and back in, (b) wipe everything in memory as a fresh launch would,
## load the file the dungeon saved by itself, and arrive at its entrance. Both times every solved thing
## must still be solved, the keys must add up, and nothing may pay out twice. Then the dungeon is finished
## from the restored state, left by its far door, and entered once more.
##
## Usage: ./godot --path . res://tools/test_persist.tscn -- play [sanctum] [shrine] [forge]

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var passes := 0
var fails := 0
var tmp := ""


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	tmp = OS.get_temp_dir().path_join("ashes_persist_test_%d.json" % OS.get_process_id())
	GameState.save_path = tmp          # set before anything can save: the real save is never written
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	ember = main.player
	rig = main.rig
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var all: bool = not (args.has("sanctum") or args.has("shrine") or args.has("forge"))
	if all or args.has("sanctum"):
		await _sanctum()
	if all or args.has("shrine"):
		await _shrine()
	if all or args.has("forge"):
		await _forge()
	GameState.save_path = GameState.SAVE_PATH
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	print("RESULT: %s (%d passed, %d failed)" % ["ALL PASS" if fails == 0 else "FAILURES", passes, fails])
	get_tree().quit()


# ====================================================================== helpers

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


func ok(what: String, cond: bool, note: String = "") -> void:
	if cond:
		passes += 1
	else:
		fails += 1
	print("%s  %s%s" % ["PASS" if cond else "FAIL", what, ("   [" + note + "]") if note != "" else ""])


func tp(pos: Vector3, settle: int = 20) -> void:
	ember.global_position = pos
	ember.velocity = Vector3.ZERO
	await _frames(settle)
	GameState.clear_all_messages()


func is_open(d: Node3D) -> bool:
	return d.position.y < float(d.get_meta("base_y", 0.0)) - 1.5


func lock_of(door: Node) -> Interactable:
	for c in door.get_children():
		if c is Interactable:
			return c
	return null


func find(prompt: String) -> Interactable:
	for n in get_tree().get_nodes_in_group("interactable"):
		if (n as Interactable).prompt == prompt and n.is_inside_tree() and (main.area as Node).is_ancestor_of(n):
			return n
	return null


## The nearest chest handle to a spot (for chests the dungeon keeps no name for).
func chest_at(pos: Vector3) -> Chest:
	var best: Chest = null
	for c in _all_chests(main.area as Node):
		if best == null or c.global_position.distance_to(pos) < best.global_position.distance_to(pos):
			best = c
	return best


func _all_chests(n: Node) -> Array[Chest]:
	var out: Array[Chest] = []
	for c in n.get_children():
		if c is Chest:
			out.append(c)
		else:
			out.append_array(_all_chests(c))
	return out


## Locks a player could still walk up to and be asked for a key.
func shut_locks() -> int:
	var n := 0
	for it in get_tree().get_nodes_in_group("interactable"):
		if (it as Interactable).prompt == "Unlock the door" and (it as Interactable).enabled and (main.area as Node).is_ancestor_of(it):
			n += 1
	return n


func kill_small(dmg: int = 99) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e is Warden or e is ForgeBoss or e is ShrineLurker or (e as Node).is_queued_for_deletion():
			continue
		if e is FoeElite:
			(e as FoeElite).put_down(ember)
		else:
			e.take_hit(ember, dmg)


func kill_all(rounds: int = 12) -> void:
	for r in rounds:
		var any := false
		for e in get_tree().get_nodes_in_group("enemy"):
			# (not those still waiting, held, in a room she has not walked into)
			if is_instance_valid(e) and not (e is Warden or e is ForgeBoss or e is ShrineLurker) and not (e as Node).is_queued_for_deletion() and not (e as Node).get_meta("held", false):
				any = true
				if e is FoeElite:
					(e as FoeElite).put_down(ember)
				elif e is ShoreFoeLodger and (e as ShoreFoeLodger).state != "tumbled":
					(e as ShoreFoeLodger)._over()        # a lodger is cut only once it is on its lid (a jump strike does that)
				else:
					e.take_hit(ember, 2)
		if not any:
			return
		await _frames(22)
		GameState.clear_all_messages()


func enter(dungeon: String) -> void:
	main._busy = false
	await main.goto(dungeon, true)
	await _frames(30)
	GameState.clear_all_messages()


## (a) Out by the front door, and back in.
func out_and_in(dungeon: String, door_prompt: String, outside: String) -> void:
	await tp(Vector3(0, 0.1, 0.2), 10)
	var door: Interactable = find(door_prompt)
	var used: bool = door != null
	if used:
		door.action.call()
	for i in 900:
		await get_tree().physics_frame
		if main.area_name == outside and not main._busy:
			break
	await _frames(20)
	GameState.clear_all_messages()
	ok("(a) %s: left by the front door - outside in the %s; the save now says she is under the open sky" % [dungeon, outside], used and main.area_name == outside and GameState.dungeon == "" and str(_saved().get("dungeon", "?")) == "", "area %s, dungeon '%s', saved '%s'" % [main.area_name, GameState.dungeon, str(_saved().get("dungeon", "?"))])
	await enter(dungeon)
	ok("(a) %s: back in at the entrance" % dungeon, main.area_name == dungeon and ember.global_position.distance_to(Vector3(0, 0.1, 0.2)) < 1.5)


func _saved() -> Dictionary:
	if not FileAccess.file_exists(tmp):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(tmp))
	return data if data is Dictionary else {}


## (b) Quit and load. Nothing is saved by hand here: the file is whatever the dungeon wrote at its last
## milestone. Memory is wiped the way a fresh launch finds it, then the file is loaded as main.gd loads it.
func quit_and_load(dungeon: String, deep: Vector3, must_have: Array) -> void:
	await tp(deep, 10)          # she quits somewhere deep inside
	var file: Dictionary = _saved()
	var rec: Dictionary = (file.get("flags", {}) as Dictionary).get("dng_" + dungeon, {})
	var missing: Array = []
	for id: String in must_have:
		if not bool(rec.get(id, false)):
			missing.append(id)
	ok("(b) %s: the dungeon saved by itself at its milestones: the file names this dungeon and holds %d kept things" % [dungeon, rec.size()], str(file.get("dungeon", "")) == dungeon and missing.is_empty(), "dungeon '%s', missing %s" % [str(file.get("dungeon", "")), str(missing)])
	var hearts_max: int = GameState.max_hearts
	GameState.new_game()
	GameState.keys = 0
	GameState.boss_key = false
	ok("(b) %s: memory wiped as on a fresh launch (no items, no flags, no dungeon record)" % dungeon, GameState.items.is_empty() and GameState.flags.is_empty() and GameState.dungeon == "" and GameState.max_hearts == 3)
	var loaded: bool = GameState.load_game()
	main._busy = false
	await main.goto(GameState.dungeon if GameState.dungeon != "" else GameState.area, true)
	await _frames(30)
	GameState.clear_all_messages()
	ok("(b) %s: loaded - she stands at the dungeon's ENTRANCE (not where she quit), hearts as saved" % dungeon, loaded and main.area_name == dungeon and ember.global_position.distance_to(Vector3(0, 0.1, 0.2)) < 1.5 and GameState.max_hearts == hearts_max, "area %s at %s" % [main.area_name, str(ember.global_position)])


## Keys in hand + keys still obtainable (counted from the chests and urns themselves) must equal the
## locks still shut (counted from the doors a player can walk up to) - and agree with the dungeon's own tally.
func keys_add_up(tag: String, d: Dungeon, obtainable: int, held: int, shut: int, boss_chest: Chest, boss_door: Node3D) -> void:
	var locks: int = shut_locks()
	ok("%s: keys - %d in hand, %d still to find, %d locks still shut: every remaining lock has a key and no key lacks a lock" % [tag, held, obtainable, shut], GameState.keys == held and obtainable == d.keys_left() and locks == shut and d.locks_left() == shut and GameState.keys + obtainable == locks, "in hand %d, to find %d (dungeon says %d), shut %d (dungeon says %d)" % [GameState.keys, obtainable, d.keys_left(), locks, d.locks_left()])
	var boss_shut: int = 0 if is_open(boss_door) else 1
	var boss_keys: int = (1 if GameState.boss_key else 0) + (0 if boss_chest.taken else 1)
	ok("%s: boss key - exactly one key (held or still in its chest) for a shut great door, none for an open one" % tag, boss_keys == boss_shut, "keys %d, door shut %d" % [boss_keys, boss_shut])


# ====================================================================== THE SANCTUM

func _sanctum() -> void:
	print("\n================ THE SANCTUM")
	GameState.new_game()
	GameState.give_item("emberblade")
	GameState.give_item("wingshield")
	await enter("sanctum")
	var s: Sanctum = main.area
	ok("sanctum: a new game starts it clean (nothing kept, 3 locks shut, no keys)", shut_locks() == 3 and GameState.keys == 0 and not s.done("r1") and not GameState.flags.has("dng_sanctum") and str(_saved().get("dungeon", "")) == "sanctum")

	# ---- part one: riddle 1, a sealed room, key 1, lock 1, riddle 2 (key 2), lock 2, the mini-boss, the plume, the damper
	await tp(Vector3(0.0, 0.1, -17.4), 10)
	for id: String in Sanctum.ORDER:
		(s._braziers[id]["inter"] as Interactable).action.call()
	await _frames(70)
	await tp(Vector3(-23.5, 0.1, -27.0), 70)
	await kill_all()
	await _frames(70)
	GameState.clear_all_messages()
	s._key1._inter.action.call()
	GameState.clear_all_messages()
	lock_of(s._lock1).action.call()
	await _frames(120)
	await tp(Vector3(15.5, 0.1, -27.0), 10)
	(s._urns[Sanctum.KEY_URN] as Interactable).action.call()
	GameState.clear_all_messages()
	lock_of(s._lock2).action.call()
	await _frames(120)
	await tp(Vector3(27.0, 0.1, -47.0), 70)
	for i in 12:
		if is_instance_valid(s._brute):
			s._brute.take_hit(ember, 1)
		await _frames(22)
		GameState.clear_all_messages()
	await kill_all()
	await _frames(70)
	GameState.clear_all_messages()
	GameState.heal_full()
	s._chest.action.call()
	GameState.clear_all_messages()
	await tp(Vector3(-22.0, 0.1, 0.0), 20)
	await kill_all()
	var st0: int = GameState.sunstones
	chest_at(Vector3(-22.0, 0, 3.6))._inter.action.call()      # the cellar purse
	GameState.clear_all_messages()
	var purse_paid: int = GameState.sunstones - st0
	await tp(Vector3(25.4, 0.1, -93.4), 20)
	await kill_all()
	s._crystal.take_hit(ember, 1)
	await _frames(60)
	await tp(Vector3(38.5, 0.1, -93.0), 10)
	s._damper.action.call()
	await _frames(70)
	GameState.clear_all_messages()
	ok("sanctum part one played: riddles 1 and 2, the Hall of Cinders, keys 1 and 2, locks 1 and 2, the Brute, the PLUME, the purse (%d), the damper" % purse_paid, s._progress == 4 and int(s.fight("cinders")["state"]) == 2 and int(s.fight("roost")["state"]) == 2 and GameState.has_item("phoenix_plume") and is_open(s._lock1) and is_open(s._lock2) and not s._span_hot and GameState.keys == 0 and purse_paid == 50)

	await out_and_in("sanctum", "Leave the Sanctum", "hollow")
	s = main.area
	await _sanctum_kept("(a) sanctum", s, false)

	# ---- the next step proceeds from the restored state: down through the pit door the damper opened
	await tp(Vector3(-49.0, -4.4, -56.0), 70)
	var f: Dictionary = s.fight("undercroft")
	var sealed: bool = int(f["state"]) == 1
	await kill_all()
	await _frames(70)
	GameState.clear_all_messages()
	await tp(Vector3(-45.0, 3.2, -24.8), 20)
	s._key3._inter.action.call()
	GameState.clear_all_messages()
	await tp(Vector3(-39.5, 3.1, -24.5), 20)
	await tp(Vector3(-30.9, Sanctum.PERCH + 0.1, -17.6), 10)
	s._perch_chest._inter.action.call()
	GameState.clear_all_messages()
	ok("(a) sanctum: the NEXT STEP proceeds - undercroft fought and cleared, up the stair, key 3 at its head, the balcony, the purse off its perch", sealed and int(f["state"]) == 2 and is_open(s._door_under) and s._balcony_warp.enabled and GameState.keys == 1, "sealed %s, state %d, door %s, warp %s, keys %d" % [sealed, int(f["state"]), is_open(s._door_under), s._balcony_warp.enabled, GameState.keys])

	await quit_and_load("sanctum", Vector3(-30.9, Sanctum.PERCH + 0.1, -17.6), ["r1", "urn", "f_cinders", "f_roost", "f_undercroft", "k1", "k3", "perch", "l1", "l2", "damper", "balcony"])
	s = main.area
	await _sanctum_kept("(b) sanctum", s, true)

	# ---- finish it from the restored state
	lock_of(s._lock3).action.call()
	await _frames(120)
	await tp(Vector3(-15.5, 0.1, -88.0), 10)
	await kill_all()
	for i in s.mirrors.size():
		while int(s.mirrors[i]["turn"]) != int(Sanctum.MIRRORS[i][2]):
			(s.mirrors[i]["inter"] as Interactable).action.call()
	await tp(Vector3(-13.5 + Sanctum.VAULT_X, 0.1, -88), 70)
	for step: Array in [["flame", 3], ["wing", 1], ["egg", 2]]:
		for i in int(step[1]):
			(s._wheels[step[0]]["inter"] as Interactable).action.call()
	find("Pull the chain").action.call()
	await _frames(330)
	GameState.clear_all_messages()
	s._boss_chest._inter.action.call()
	GameState.clear_all_messages()
	ok("finish: lock 3 opens with the kept key, the mirrors turned, riddle 3 solved, BOSS KEY taken; no small key left over", is_open(s._lock3) and is_open(s._door_eye) and not ember.frozen and s._tally_done and GameState.boss_key and GameState.keys == 0 and shut_locks() == 0)
	lock_of(s._boss_door).action.call()
	await _frames(120)
	var hearts0: int = GameState.max_hearts
	await tp(Vector3(0.0, 0.1, -111.36), 70)
	f = s.fight("crown")
	var woke: bool = int(f["state"]) == 1 and is_instance_valid(s._sentinel)
	for i in 5400:
		GameState.clear_all_messages()
		if not is_instance_valid(s._sentinel) or s._sentinel.hp <= 0:
			break
		GameState.heal_full()
		var w: SanctumSentinel = s._sentinel
		if w.heart_open():
			w.take_hit(ember, 1)
		elif w._state == "chase" and i % 30 == 0:
			# behind one of its pyres, so that its fists come down on it (its clay is cracked no other way)
			for q: Variant in w.pyres:
				if is_instance_valid(q) and (q as SanctumSentinel.Pyre).standing():
					var line: Vector3 = (q as Node3D).global_position - w.global_position
					line.y = 0.0
					ember.global_position = (q as Node3D).global_position + line.normalized() * 1.6 + Vector3(0, 0.1, 0)
					ember.velocity = Vector3.ZERO
					break
		await get_tree().physics_frame
	await kill_all()
	await _frames(120)
	GameState.clear_all_messages()
	ok("finish: the Pyre Sentinel wakes and falls - the dungeon can be completed from the restored state (no soft-lock): +1 heart", woke and int(f["state"]) == 2 and is_open(s._door_vault) and GameState.max_hearts == hearts0 + 1 and GameState.flag("sanctum_boss"))
	st0 = GameState.sunstones
	await tp(Vector3(0.0, 0.1, -144.0), 10)
	chest_at(Vector3(0.0, 0.4, -149.5))._inter.action.call()
	GameState.clear_all_messages()
	var hoard_paid: int = GameState.sunstones - st0
	await tp(Vector3(-3.0, 0.1, -146.0), 10)
	find("Step into the light").action.call()
	for i in 900:
		await get_tree().physics_frame
		if main.area_name == "hollow" and not main._busy:
			break
	await enter("sanctum")
	s = main.area
	st0 = GameState.sunstones
	chest_at(Vector3(0.0, 0.4, -149.5))._inter.action.call()
	chest_at(Vector3(0.0, 0.4, -149.5)).open()
	GameState.clear_all_messages()
	await tp(Vector3(0.0, 0.1, -120.0), 90)
	f = s.fight("crown")
	ok("after completion, entered again: the Sentinel stays beaten (the Crown seals nothing, no boss), no second heart, the hoard held the medallion (and %d sunstones) and is empty now" % hoard_paid, int(f["state"]) == 2 and s._sentinel == null and is_open(s._boss_door) and is_open(s._door_vault) and GameState.max_hearts == hearts0 + 1 and hoard_paid == 0 and Medal.has("sanctum") and GameState.sunstones == st0)
	ok("after completion: no key in hand, no boss key, no lock shut, nothing left to find", GameState.keys == 0 and not GameState.boss_key and shut_locks() == 0 and s.keys_left() == 0 and s.locks_left() == 0 and s._boss_chest.taken)


func _sanctum_kept(tag: String, s: Sanctum, later: bool) -> void:
	var lit := 0
	for id: String in s._braziers:
		if bool(s._braziers[id]["lit"]):
			lit += 1
	ok("%s: riddle 1 stays solved (4 braziers lit, west door open); riddle 2 stays solved (urns shut)" % tag, s._progress == 4 and lit == 4 and is_open(s._door_riddle) and s._urn_done and not (s._urns["noon"] as Interactable).enabled and not (s._urns["dawn"] as Interactable).enabled)
	ok("%s: locks 1 and 2 stay open, lock 3 and the great door stay shut" % tag, is_open(s._lock1) and not lock_of(s._lock1).enabled and is_open(s._lock2) and not is_open(s._lock3) and lock_of(s._lock3).enabled and not is_open(s._boss_door))
	ok("%s: chests already opened stand open and empty (key 1, the plume, the purse)" % tag, s._key1.visible and s._key1.taken and not s._key1._inter.enabled and s._plume_chest.visible and not s._chest.enabled and not chest_at(Vector3(-22.0, 0, 3.6))._inter.enabled)
	ok("%s: the PLUME is kept" % tag, GameState.has_item("phoenix_plume"))
	ok("%s: the damper stays hauled - fire under the Span out, pit door open, flue gate open" % tag, not s._span_hot and not s._span_lava.visible and is_open(s._door_bed) and is_open(s._gate) and not s._damper.enabled)
	# sealed rooms that were cleared must not seal again
	await tp(Vector3(-23.5, 0.1, -27.0), 60)
	var c: Dictionary = s.fight("cinders")
	var cinders_ok: bool = int(c["state"]) == 2 and is_open(s._door_riddle) and is_open(s._door_cellar)
	await tp(Vector3(27.0, 0.1, -54.0), 60)
	var r: Dictionary = s.fight("roost")
	ok("%s: walking back into the Hall of Cinders and the Brute's Roost seals nothing; the Brute stays beaten" % tag, cinders_ok and int(r["state"]) == 2 and s._brute == null and is_open(s._lock2) and is_open(s._door_roost_exit))
	await kill_all()
	# nothing pays twice
	var k0: int = GameState.keys
	var st0: int = GameState.sunstones
	var sh0: int = GameState.shards
	s._key1._inter.action.call()
	s._key1.open()
	(s._urns["noon"] as Interactable).action.call()
	s._chest.action.call()
	s._plume_chest.open()
	chest_at(Vector3(-22.0, 0, 3.6))._inter.action.call()
	lock_of(s._lock1).action.call()
	ok("%s: nothing is doubled - using the opened chests, the urn and the open lock again gives and takes nothing" % tag, GameState.keys == k0 and GameState.sunstones == st0 and GameState.shards == sh0 and GameState.message_text == "", "keys %d -> %d, message '%s'" % [k0, GameState.keys, GameState.message_text.left(40)])
	GameState.clear_all_messages()
	var to_find: int = (0 if s._key1.taken else 1) + (0 if s._urn_done else 1) + (0 if s._key3.taken else 1)
	if later:
		ok("%s: the undercroft stays cleared (its far door open), the balcony statue stays awake, key 3's chest stays empty" % tag, int(s.fight("undercroft")["state"]) == 2 and is_open(s._door_under) and s._balcony_warp.enabled and s._key3.taken and not s._key3._inter.enabled)
		keys_add_up(tag, s, to_find, 1, 1, s._boss_chest, s._boss_door)
	else:
		ok("%s: what was NOT done is not done - undercroft unfought, key 3 still in its chest, riddle 3 unsolved" % tag, int(s.fight("undercroft")["state"]) == 0 and not s._key3.taken and s._key3._inter.enabled and not s._tally_done and not s._balcony_warp.enabled)
		keys_add_up(tag, s, to_find, 0, 1, s._boss_chest, s._boss_door)


# ====================================================================== THE MIRRORMERE SHRINE

func _tide(sh: Shrine, stone: String) -> void:
	(sh._tide_stones[stone] as CrystalSwitch).take_hit(ember, 1)
	for i in 900:
		await get_tree().physics_frame
		if not sh._tide_busy:
			break
	await _frames(10)
	GameState.clear_all_messages()


func _shrine() -> void:
	print("\n================ THE MIRRORMERE SHRINE")
	GameState.new_game()
	for id: String in ["emberblade", "wingshield", "phoenix_plume"]:
		GameState.give_item(id)
	GameState.max_hearts = 5
	GameState.heal_full()
	await enter("shrine")
	var sh: Shrine = main.area
	ok("shrine: a new game starts it clean (nothing kept, 3 locks shut, no keys)", shut_locks() == 3 and GameState.keys == 0 and not GameState.flags.has("dng_shrine") and str(_saved().get("dungeon", "")) == "shrine")

	# ---- part one: the watchers, the reed gallery, three keys, the bells, two locks, the Old Pike, the wand, gates, the bar
	await tp(Vector3(0, 0.1, -16.2), 10)
	for id: String in ["heron", "frog", "fish", "owl"]:
		sh.watch.wake(id)
		sh.watch.settle(id)
		await _frames(30)
		GameState.clear_all_messages()
	await _frames(70)
	GameState.clear_all_messages()
	await tp(Vector3(20.5, 0.1, -43.0), 70)
	await kill_all()
	await _frames(80)
	GameState.clear_all_messages()
	sh._reed_chest._inter.action.call()
	GameState.clear_all_messages()
	await tp(Vector3(9.4, 0.1, -40.0), 20)
	await kill_all()
	await _tide(sh, "south")
	await tp(Vector3(2.0, -4.2, -61.0), 20)
	lock_of(sh._lock_span).action.call()
	await _frames(120)
	await tp(Vector3(-6.5, -4.2, -76.0), 20)
	for b: int in Shrine.BELL_ORDER:
		sh._bells[b].take_hit(ember, 1)
		await _frames(35)
	await _frames(60)
	GameState.clear_all_messages()
	sh._bell_chest._inter.action.call()
	GameState.clear_all_messages()
	await tp(Vector3(-12.4, 0.1, -60.0), 20)
	sh.deeps.open_span()
	await _frames(70)
	GameState.clear_all_messages()
	await tp(Vector3(-42.0, 0.1, -72.6), 20)
	await kill_all()
	lock_of(sh._lock_pike).action.call()
	await _frames(120)
	GameState.heal_full()
	await tp(Vector3(-41.0, 0.1, -63.0), 60)
	GameState.clear_all_messages()
	for i in 5400:
		await get_tree().physics_frame
		GameState.clear_all_messages()
		if not is_instance_valid(sh._pike) or sh._pike.hp <= 0:
			break
		GameState.heal_full()
		if sh._pike.is_up():
			var at: Vector3 = sh._pike.global_position
			var out: Vector3 = (at - Vector3(-32.0, 0, -53.0)).normalized()
			ember.global_position = at + out * 2.0 + Vector3(0, 0.1, 0)
			sh._pike.take_hit(ember, 1)
	await _frames(90)
	GameState.clear_all_messages()
	GameState.heal_full()
	await tp(Vector3(-32.0, 0.1, -63.3), 20)
	sh._wand_chest._inter.action.call()
	GameState.clear_all_messages()
	await tp(Vector3(-20.0, 0.1, -41.5), 20)
	sh._pike_switch.on_flare(sh._pike_switch.global_position)      # a bolt through the bars
	await _frames(70)
	await tp(Vector3(-15.0, 0.1, -24.0), 20)
	await kill_all()
	sh._bar_lever.action.call()
	await _frames(70)
	GameState.clear_all_messages()
	await tp(Vector3(-3.0, 0.1, -4.0), 20)
	for w in sh.deeps.wicks["treasury"]:
		w.on_flare(Vector3(-3.2, 0.1, -4.0))
	await _frames(70)
	await kill_all()
	var st0: int = GameState.sunstones
	sh._treasury_chest._inter.action.call()
	GameState.clear_all_messages()
	# the vestry's wicks, and the key at the head of the mill
	await tp(Vector3(17.6, -4.2, -48.0), 20)
	for w in sh.deeps.wicks["vestry"]:
		w.on_flare(Vector3(17.6, -4.2, -48.0))
	await _frames(70)
	GameState.clear_all_messages()
	await tp(Vector3(60.0, 2.8, -84.0), 20)
	sh._vestry_chest._inter.action.call()
	GameState.clear_all_messages()
	var paid: int = 50 if sh._treasury_chest.taken and GameState.sunstones - st0 >= 50 else 0
	ok("shrine part one played: watchers, reed gallery, 3 keys, bells, 2 locks, the Old Pike, the WAND, both crystal gates, the bar, the treasury (%d); tide left LOW" % paid, is_open(sh._door_watch) and sh._reed_state == 2 and sh._bells_done and is_open(sh._lock_span) and is_open(sh._lock_pike) and sh._pike_state == 2 and GameState.has_item("wand") and sh._pike_gate.position.y < 0.0 and is_open(sh._door_west) and paid == 50 and GameState.keys == 1 and not sh._tide_high)

	await out_and_in("shrine", "Climb back to the island", "field")
	sh = main.area
	await _shrine_kept("(a) shrine", sh, false)
	# the tide came back in: prove that strands nobody - the stones still work, and the undercroft still opens
	await tp(Vector3(9.4, 0.1, -40.0), 20)
	await kill_all()
	await _tide(sh, "south")
	var low: bool = not sh._tide_high
	await tp(Vector3(18.2, -4.2, -48.0), 40)
	var dry: bool = absf(ember.global_position.y - Shrine.LOW) < 0.6 and GameState.hearts == GameState.max_hearts
	await _tide(sh, "vestry")
	await _frames(30)
	GameState.clear_all_messages()
	ok("(a) shrine: the tide is back at HIGH on entry (deliberate) and strands nobody - a tide-stone draws it down, the vestry is walkable, and the vestry's own stone raises it again and sets her on a dry ledge", low and dry and sh._tide_high and ember.global_position.y > -1.0, "low %s dry %s at %s" % [str(low), str(dry), str(ember.global_position)])
	GameState.heal_full()

	# ---- the next step proceeds: the mirrored lamps, and the boss key
	await tp(Vector3(-16.0, 0.1, -26.0), 20)
	await kill_all()
	for k: int in Shrine.LAMPS_LIT:
		var lamp: ShrineLamp = sh._lamps_west[k]
		lamp.on_flare(lamp.global_position + Vector3(0, 1.15, 0))
		GameState.clear_all_messages()
	await _frames(60)
	sh._boss_chest._inter.action.call()
	GameState.clear_all_messages()
	ok("(a) shrine: the NEXT STEP proceeds - the west lamps take fire, the chest rises, the BOSS KEY is taken", sh._lamps_done and GameState.boss_key)

	await quit_and_load("shrine", Vector3(-16.0, 0.1, -26.0), ["watchers", "f_reeds", "k_reed", "k_vestry", "vestry_gate", "span_bar", "bells", "k_bell", "l_span", "l_pike", "pike", "pike_gate", "bar", "treasury_gate", "lamps", "bk"])
	sh = main.area
	await _shrine_kept("(b) shrine", sh, true)

	# ---- finish it from the restored state
	await tp(Vector3(32.0, 0.1, -125.6), 20)
	await kill_all()
	(sh._three["reflection"]["inter"] as Interactable).action.call()
	await _frames(70)
	GameState.clear_all_messages()
	lock_of(sh._lock_long).action.call()
	await _frames(120)
	await tp(Vector3(37.0, 0.1, -134.0), 20)
	sh.deeps.barge_fire.on_flare(sh.deeps.barge_fire.global_position + Vector3(0, 0.6, 0))
	await _frames(20)
	GameState.clear_all_messages()
	await tp(sh.deeps.barge.global_position + Vector3(0.8, 0.2, 0.6), 0)
	for i in 2400:
		GameState.clear_all_messages()
		GameState.hearts = GameState.max_hearts
		await get_tree().physics_frame
		if sh._piles_up:
			break
	GameState.clear_all_messages()
	for eel in sh._lurkers:
		if is_instance_valid(eel):
			eel.active = false
	await tp(Vector3(30.5, 0.3, -156.0), 30)
	ok("finish: the three doors answered, the last lock opens with the kept key, the barge takes fire and carries her over the Long Water, the hub statue wakes; no small key left over", sh._three_done and is_open(sh._lock_long) and sh._piles_up and sh._hub_statue.enabled and GameState.keys == 0 and shut_locks() == 0)
	lock_of(sh._boss_door).action.call()
	await _frames(120)
	var hearts0: int = GameState.max_hearts
	await tp(Vector3(32.0, 0.1, -167.2), 120)
	GameState.clear_all_messages()
	var w: ShrineWarden = sh._warden
	var woke: bool = sh._fight == 1 and is_instance_valid(w)
	for i in 9000:
		await get_tree().physics_frame
		GameState.clear_all_messages()
		if not is_instance_valid(w) or w.hp <= 0:
			break
		GameState.hearts = GameState.max_hearts
		var away: Vector3 = Vector3(32.0, 0, -181.0) - w.global_position
		away.y = 0
		away = away.normalized() if away.length() > 0.5 else Vector3(0, 0, 1)
		if w.burning > 0.0:
			ember.global_position = w.global_position + away * 1.9
			ember.rotation.y = atan2(-away.x, -away.z)
			w.take_hit(ember, 1)
		elif w.core_open():
			if ember._flare_cd <= 0.0:
				ember.global_position = w.global_position + away * 5.0
				ember.rotation.y = atan2(-away.x, -away.z)
				ember.bolt()
		else:
			ember.global_position = w.global_position + away * 2.8
			ember.rotation.y = atan2(-away.x, -away.z)
	await _frames(150)
	GameState.clear_all_messages()
	ok("finish: the Stillwater Warden wakes and falls - the dungeon can be completed from the restored state (no soft-lock): +1 heart", woke and sh._fight == 2 and is_open(sh._door_pool_out) and GameState.max_hearts == hearts0 + 1 and GameState.flag("warden_down"))
	st0 = GameState.sunstones
	await tp(Vector3(32.0, 0.6, -209.6), 10)
	chest_at(Vector3(32.0, 0.4, -211.5))._inter.action.call()
	GameState.clear_all_messages()
	paid = GameState.sunstones - st0
	sh._exit.action.call()
	for i in 900:
		await get_tree().physics_frame
		if main.area_name == "field" and not main._busy:
			break
	await enter("shrine")
	sh = main.area
	st0 = GameState.sunstones
	chest_at(Vector3(32.0, 0.4, -211.5))._inter.action.call()
	GameState.clear_all_messages()
	await tp(Vector3(32.0, 0.1, -182.0), 90)
	ok("after completion, entered again: the Warden stays beaten (its pool seals nothing), no second heart, the vault chest held the medallion (and %d sunstones) and is empty now" % paid, sh._fight == 2 and sh._warden == null and is_open(sh._boss_door) and is_open(sh._door_pool_out) and sh._door_pool_in.position.y < 0.0 and GameState.max_hearts == hearts0 + 1 and paid == 0 and Medal.has("shrine") and GameState.sunstones == st0)
	ok("after completion: no key in hand, no boss key, no lock shut, nothing left to find; three doors, stones and statue as left", GameState.keys == 0 and not GameState.boss_key and shut_locks() == 0 and sh.keys_left() == 0 and sh.locks_left() == 0 and sh._three_done and sh._piles_up and sh.deeps.barge_fire.lit and sh._hub_statue.enabled)


func _shrine_kept(tag: String, sh: Shrine, later: bool) -> void:
	var vigil := true
	for id: String in sh._watchers:
		var w: Dictionary = sh._watchers[id]
		if not w["seated"] or (w["inter"] as Interactable).enabled or (w["node"] as Node3D).position.distance_to(ShrineWatchers.SEATS[int(Shrine.VIGIL[id])]) > 0.3 or absf(angle_difference((w["node"] as Node3D).rotation.y, int(Shrine.VIGIL[id]) * PI / 2.0)) > 0.01:
			vigil = false
	ok("%s: the watchers stay at their vigils and their door open; the bells stay rung" % tag, vigil and is_open(sh._door_watch) and sh._bells_done and sh._bell_chest.visible)
	ok("%s: the Sunken Span's and the Pike's locks stay open, the Long Water's lock and the great door stay shut" % tag, is_open(sh._lock_span) and not lock_of(sh._lock_span).enabled and is_open(sh._lock_pike) and not is_open(sh._lock_long) and lock_of(sh._lock_long).enabled and not is_open(sh._boss_door))
	ok("%s: the three key chests, the wand chest and the treasury stand open and empty" % tag, sh._reed_chest.visible and sh._reed_chest.taken and not sh._reed_chest._inter.enabled and sh._vestry_chest.taken and sh._bell_chest.taken and not sh._bell_chest._inter.enabled and sh._wand_chest.visible and not sh._wand_chest._inter.enabled and not sh._treasury_chest._inter.enabled)
	ok("%s: the WAND is kept" % tag, GameState.has_item("wand"))
	ok("%s: the vestry's bars stay down and its wicks lit, the bar stays off the span's door" % tag, sh.deeps.vestry_gate.position.y < Shrine.LOW and (sh.deeps.wicks["vestry"][0] as ShrineDeeps.Wick).kept and is_open(sh.deeps.span_door))
	ok("%s: mechanisms stay set - the pike's bars and the treasury's bars down, the bar off the hub's west door (shortcut open)" % tag, sh._pike_gate.position.y < 0.0 and sh._treasury_gate.position.y < 0.0 and is_open(sh._door_west) and not sh._bar.enabled and not sh._bar_lever.enabled)
	await tp(Vector3(24.0, 0.1, -47.0), 60)
	var reeds_ok: bool = sh._reed_state == 2 and sh._reed_door.position.y < -1.5
	await kill_all()
	await tp(Vector3(-38.5, 0.1, -63.5), 60)
	ok("%s: walking back into the Reed Gallery and the Pike's Pool seals nothing; the Old Pike stays beaten" % tag, reeds_ok and sh._pike_state == 2 and sh._pike == null and sh._pike_door.position.y < 0.0 and GameState.message_text == "")
	await kill_all()
	await tp(Vector3(0, 0.1, -2.0), 10)
	var k0: int = GameState.keys
	var st0: int = GameState.sunstones
	sh._reed_chest._inter.action.call()
	sh._reed_chest.open()
	sh._vestry_chest.open()
	sh._bell_chest._inter.action.call()
	sh._wand_chest.open()
	sh._treasury_chest._inter.action.call()
	lock_of(sh._lock_span).action.call()
	ok("%s: nothing is doubled - using the opened chests and the open lock again gives and takes nothing" % tag, GameState.keys == k0 and GameState.sunstones == st0 and GameState.message_text == "", "keys %d -> %d, message '%s'" % [k0, GameState.keys, GameState.message_text.left(40)])
	GameState.clear_all_messages()
	var to_find: int = (0 if sh._reed_chest.taken else 1) + (0 if sh._vestry_chest.taken else 1) + (0 if sh._bell_chest.taken else 1)
	keys_add_up(tag, sh, to_find, 1, 1, sh._boss_chest, sh._boss_door)
	if later:
		var lit := 0
		for k: int in Shrine.LAMPS_LIT:
			if sh._lamps_west[k].lit:
				lit += 1
		ok("%s: the mirrored lamps stay lit (3 in the west), the boss-key chest stands open, the BOSS KEY is in hand" % tag, sh._lamps_done and lit == 3 and not sh._lamps_west[2].lit and sh._boss_chest.visible and sh._boss_chest.taken and GameState.boss_key)
	else:
		ok("%s: what was NOT done is not done - lamps dark, boss-key chest hidden, three doors shut, hub statue asleep" % tag, not sh._lamps_done and not sh._lamps_west[0].lit and not sh._boss_chest.visible and not sh._three_done and not sh._hub_statue.enabled and not sh._piles_up)


# ====================================================================== THE PYRE FORGE

func _forge() -> void:
	print("\n================ THE PYRE FORGE")
	GameState.new_game()
	for id: String in ["emberblade", "wingshield", "phoenix_plume", "wand"]:
		GameState.give_item(id)
	GameState.max_hearts = 5
	GameState.heal_full()
	await enter("forge")
	var f: Forge = main.area
	ok("forge: a new game starts it clean (nothing kept, 4 locks shut, no keys)", shut_locks() == 4 and GameState.keys == 0 and not GameState.flags.has("dng_forge") and str(_saved().get("dungeon", "")) == "forge")

	# ---- part one: the hearth, the anvil verse, key 1, lock 1, the bell-stone, the furnace wheels, both pilots,
	#      the baths (key 2), lock 2, the Striker, ash form
	await tp(Vector3(0, 0.1, -3.0), 10)
	for t in f._targets:
		t.on_flare(t.global_position + Vector3(0, 0.8, 0))
	await _frames(100)
	GameState.clear_all_messages()
	await tp(Vector3(-34.0, 0.1, -56.75), 20)
	kill_small()
	(f._touch["anvil"] as Interactable).action.call()
	await _frames(5)
	GameState.clear_all_messages()
	f.chest_key1._inter.action.call()
	GameState.clear_all_messages()
	f.steps.open_loop()
	await tp(Vector3(53.0, 0.1, -38.0), 20)
	kill_small()
	lock_of(f.lock1).action.call()
	await _frames(120)
	await tp(Vector3(29.5, 0.1, -33.0), 20)
	kill_small()
	f.bell.on_flare(f.bell.global_position)
	await _frames(90)
	GameState.clear_all_messages()
	await tp(Vector3(59.0, 0.1, -68.7), 30)
	kill_small()
	for i in 3:
		f.fit.take(ForgeFit.KINDS[i], ForgeFit.FIT[i])
		f.fit.hang(i)
	f.lever.action.call()
	await _frames(80)
	GameState.clear_all_messages()
	for i in 3:
		f.steps.pump()
		GameState.clear_all_messages()
	f.coal_pilot.on_flare(f.coal_pilot.global_position + Vector3(0, 0.8, 0))
	await _frames(60)
	GameState.clear_all_messages()
	await tp(Vector3(85.0, 0.1, -66.0), 20)
	for id: String in Forge.QUENCH:
		(f.baths[id] as Interactable).action.call()
		GameState.clear_all_messages()
	await tp(Vector3(56.0, 0.1, -66.0), 20)
	kill_small()
	lock_of(f.lock2).action.call()
	await _frames(120)
	GameState.clear_all_messages()
	await tp(Vector3(38.8, 0.1, -54.0), 5)
	for i in 240:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if is_instance_valid(f.striker):
			break
	var st: ForgeStriker = f.striker
	for i in 9000:
		if not is_instance_valid(st) or st.hp <= 0:
			break
		GameState.clear_all_messages()
		GameState.heal_full()
		if st.grate_open() and ember._flare_cd <= 0.0:
			# a bolt in at its open grate as it rears (iron turns the sword otherwise)
			var to: Vector3 = st.global_position - ember.global_position
			ember.rotation.y = atan2(to.x, to.z)
			ember.bolt()
		if st.choked and st._state == "recover":
			st.take_hit(ember, 1)
		await get_tree().physics_frame
	await _frames(90)
	GameState.clear_all_messages()
	GameState.heal_full()
	f.chest_ash._inter.action.call()
	GameState.clear_all_messages()
	ok("forge part one played: hearth, anvil verse, keys 1 and 2, locks 1 and 2, bell-stone, furnace wheels, both pilots, the baths, the Striker, ASH FORM", is_open(f._door_hearth) and f._anvil_done and is_open(f.lock1) and is_open(f.lock2) and f.step_up and f.furnace_open and f.furnace_lit and f.tempered and f.mini_state == 2 and GameState.has_item("ashform") and GameState.keys == 0)

	await out_and_in("forge", "Go back down the pass", "pyre")
	f = main.area
	await _forge_kept("(a) forge", f, false)

	# ---- the next step proceeds: as ash through the bars to the cell, and key 3
	await tp(Vector3(29.25, 0.1, -10.0), 20)
	f.chest_key3._inter.action.call()
	await _frames(5)
	GameState.clear_all_messages()
	kill_small()
	ok("(a) forge: the NEXT STEP proceeds - key 3 taken from the barred cell", GameState.keys == 1 and f.chest_key3.taken)

	await quit_and_load("forge", Vector3(29.25, 0.1, -10.0), ["hearth", "anvil", "k1", "loop", "l1", "step", "furnace_open", "furnace_lit", "coal", "k2", "l2", "striker", "k3"])
	f = main.area
	await _forge_kept("(b) forge", f, true)

	# ---- finish it from the restored state
	await tp(Vector3(-79.0, Forge.UP + 0.1, -40.0), 20)
	kill_small()
	lock_of(f.lock3).action.call()
	await _frames(120)
	await tp(Vector3(-50.0, Forge.TOP + 0.1, -98.0), 20)
	kill_small()
	f.chest_key4._inter.action.call()
	GameState.clear_all_messages()
	f.winch.action.call()
	await _frames(220)
	GameState.clear_all_messages()
	await tp(Vector3(40.0, Forge.LOW + 0.1, -33.0), 40)
	var bed_ok: bool = absf(ember.global_position.y - Forge.LOW) < 0.5 and GameState.hearts == GameState.max_hearts
	await tp(Vector3(44.0, Forge.LOW + 0.1, -26.5), 20)
	lock_of(f.lock4).action.call()
	await _frames(120)
	ok("finish: lock 3 opens with the kept key, key 4 and the winch at the top, the Slag Race runs dry and its bed can be walked, lock 4 opens; no small key left over", is_open(f.lock3) and f.race_dry and bed_ok and is_open(f.lock4) and GameState.keys == 0 and shut_locks() == 0)
	await tp(Vector3(44.0, Forge.LOW + 0.1, -13.0), 10)
	for i in 6000:
		GameState.clear_all_messages()
		GameState.heal_full()
		if f.pit_state == 2:
			break
		if f._alive(f.pit_foes) > 0 and i % 20 == 0:
			kill_small()
		await get_tree().physics_frame
	await _frames(80)
	GameState.clear_all_messages()
	f.chest_boss._inter.action.call()
	GameState.clear_all_messages()
	await tp(Vector3(0, 0.1, -41.0), 20)
	kill_small()
	lock_of(f.boss_door).action.call()
	await _frames(120)
	ok("finish: the Cinder Pit's three waves cleared, the BOSS KEY taken, the great door opens", f.pit_state == 2 and is_open(f._pit_out) and is_open(f.boss_door) and not GameState.boss_key)
	var hearts0: int = GameState.max_hearts
	await tp(Vector3(0, 0.1, -71.5), 5)
	for i in 240:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if f.boss_state == 1:
			break
	var b: ForgeBoss = f.boss
	var woke: bool = f.boss_state == 1 and is_instance_valid(b)
	for i in 20000:
		if not is_instance_valid(b) or b.hp <= 0:
			break
		GameState.clear_all_messages()
		GameState.heal_full()
		if b.state == "spent":
			ember.global_position = b.global_position + Vector3(0, 0.1, 1.5)
			ember.velocity = Vector3.ZERO
			b.take_hit(ember, 1)
		elif b.caged(ember.global_position):
			ember.global_position = Vector3(11.6, 0.1, -74.8)
		if i % 30 == 0:
			kill_small()
		await get_tree().physics_frame
	await _frames(150)
	GameState.clear_all_messages()
	ok("finish: the Last Fire wakes and is put out - the dungeon can be completed from the restored state (no soft-lock): +1 heart", woke and f.boss_state == 2 and is_open(f._boss_out) and GameState.max_hearts == hearts0 + 1 and GameState.flag("forge_boss"))
	await tp(Vector3(5.0, 0.1, -110.0), 10)
	f.exit_it.action.call()
	for i in 900:
		await get_tree().physics_frame
		if main.area_name == "pyre" and not main._busy:
			break
	await enter("forge")
	f = main.area
	await tp(Vector3(0, 0.1, -78.0), 90)
	ok("after completion, entered again: the Last Fire stays out (no boss, no cage, the Crucible seals nothing), no second heart", f.boss == null and f._cage.is_empty() and f.boss_state == 0 and is_open(f.boss_door) and is_open(f._boss_out) and f._boss_in.position.y < 0.0 and GameState.max_hearts == hearts0 + 1)
	var k0: int = GameState.keys
	f.chest_key4.open()
	f.chest_boss._inter.action.call()
	ok("after completion: no key in hand, no boss key, no lock shut, nothing left to find; the race stays dry, the pit stays cleared, opened chests give nothing", GameState.keys == 0 and k0 == 0 and not GameState.boss_key and shut_locks() == 0 and f.keys_left() == 0 and f.locks_left() == 0 and f.race_dry and f.pit_state == 2 and is_open(f._pit_out) and f.chest_boss.taken)
	GameState.clear_all_messages()


func _forge_kept(tag: String, f: Forge, later: bool) -> void:
	var lit := 0
	for t in f._targets:
		if t.lit:
			lit += 1
	ok("%s: the Cold Hearth stays lit (3 braziers), its walkway up and its door open; the bell-stone's stepping-stone stays up" % tag, lit == 3 and is_open(f._door_hearth) and f._bridge.position.y > -0.3 and f.step_up and f._step.position.y > -0.1)
	ok("%s: the anvil verse stays answered and the three tools stay in their shadows, the furnace door open" % tag, f._anvil_done and f.chest_key1 != null and f.furnace_open and f.fit.right() == 3 and is_open(f._door_furnace) and not f.lever.enabled and not f.fit.boards[0].enabled)
	ok("%s: the bar of the hammers' door stays lifted" % tag, is_open(f.steps.loop_door) and not f.steps.loop_bar.enabled)
	ok("%s: the Great Furnace stays LIT - pilot burning, four drafts blowing, the coal cellar open" % tag, f.furnace_lit and f.pilot.lit and f.drafts.size() == 4 and f.coal_pilot.lit and is_open(f._door_coal))
	ok("%s: locks 1 and 2 stay open, locks 3 and 4 and the great door stay shut" % tag, is_open(f.lock1) and not lock_of(f.lock1).enabled and is_open(f.lock2) and not is_open(f.lock3) and not is_open(f.lock4) and lock_of(f.lock4).enabled and not is_open(f.boss_door))
	ok("%s: key 1's chest and the ash chest stand open and empty; ASH FORM is kept" % tag, f.chest_key1.taken and not f.chest_key1._inter.enabled and not f.chest_ash._inter.enabled and GameState.has_item("ashform"))
	await tp(Vector3(38.8, 0.1, -54.0), 5)
	for i in 120:
		GameState.clear_all_messages()
		await get_tree().physics_frame
	ok("%s: walking back onto the Striker's Floor seals nothing; the Striker stays beaten and the way west open" % tag, f.mini_state == 2 and f.striker == null and is_open(f._mini_out) and f._mini_in.position.y < 0.0)
	kill_small()
	await tp(Vector3(0, 0.1, -2.0), 10)
	var k0: int = GameState.keys
	f.chest_key1._inter.action.call()
	f.chest_key1.open()
	f.chest_ash.open()
	lock_of(f.lock1).action.call()
	var quiet: bool = GameState.message_text == ""
	(f.baths["OIL"] as Interactable).action.call()
	var said: String = GameState.message_text
	GameState.clear_all_messages()
	var chests0: int = _all_chests(f).size()
	(f._touch["anvil"] as Interactable).action.call()
	ok("%s: nothing is doubled - the opened chests and the open lock give and take nothing, the baths have no second key, the anvil no second chest" % tag, GameState.keys == k0 and quiet and said.contains("You already have the key") and f.tempered and _all_chests(f).size() == chests0, "keys %d -> %d, chests %d -> %d, bath said '%s'" % [k0, GameState.keys, chests0, _all_chests(f).size(), said.left(40)])
	GameState.clear_all_messages()
	var to_find: int = (0 if f.chest_key1.taken else 1) + (0 if f.tempered else 1) + (0 if f.chest_key3.taken else 1) + (0 if f.chest_key4.taken else 1)
	if later:
		ok("%s: key 3's chest in the cell stays empty" % tag, f.chest_key3.taken and not f.chest_key3._inter.enabled)
		keys_add_up(tag, f, to_find, 1, 2, f.chest_boss, f.boss_door)
	else:
		ok("%s: what was NOT done is not done - the race still runs, the pit is unfought, keys 3 and 4 still in their chests" % tag, not f.race_dry and f.pit_state == 0 and not is_open(f._pit_out) and not f.chest_key3.taken and f.chest_key3._inter.enabled and not f.chest_key4.taken)
		keys_add_up(tag, f, to_find, 0, 2, f.chest_boss, f.boss_door)
