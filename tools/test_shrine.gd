extends Node
## Walks the whole critical path of the Mirrormere Shrine and prints PASS / FAIL for every stage.
## Usage: ./godot --path . res://tools/test_shrine.tscn -- play

const OUT := "res://screens/"

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var sh: Shrine
var fails := 0
var shots := 0
var path := 0.0
var last_wp := Vector3.ZERO
var only_shots := false


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	only_shots = OS.get_cmdline_user_args().has("shots")
	await _run()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ok(what: String, cond: bool, note: String = "") -> void:
	if not cond:
		fails += 1
	print("%s  %s%s" % ["PASS" if cond else "FAIL", what, ("   [" + note + "]") if note != "" else ""])


func _shot(pos: Vector3, look: Vector3, pitch: float = -0.3) -> void:
	ember.global_position = pos
	ember.velocity = Vector3.ZERO
	ember.rotation.y = atan2(look.x, look.z)
	rig.yaw = atan2(-look.x, -look.z)
	rig.pitch = pitch
	GameState.clear_all_messages()
	await _frames(40)
	GameState.clear_all_messages()
	await _frames(6)
	shots += 1
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "shrine_%d.png" % shots)


## Walking legs of the critical path are measured between the points she is put at.
func _go(pos: Vector3, walked: bool = true) -> void:
	if walked:
		path += Vector2(pos.x - last_wp.x, pos.z - last_wp.z).length()
	last_wp = pos
	GameState.clear_all_messages()
	ember.global_position = pos
	ember.velocity = Vector3.ZERO
	await _frames(20)


func _face(dir: Vector3) -> void:
	ember.rotation.y = atan2(dir.x, dir.z)


## Uses the interactable a player standing here would be offered, if its prompt matches.
func _use(prompt: String) -> bool:
	GameState.clear_all_messages()
	var best: Interactable = null
	var best_d := 1e9
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it == null or not it.enabled or not it.is_inside_tree() or not it.prompt.begins_with(prompt):
			continue
		var d: float = it.global_position.distance_to(ember.global_position + Vector3(0, 0.9, 0))
		if d < it.reach and d < best_d:
			best = it
			best_d = d
	if best == null:
		return false
	best.action.call()
	await _frames(4)
	return true


func _bolt(dir: Vector3) -> void:
	GameState.clear_all_messages()
	_face(dir)
	await _frames(32)
	ember.bolt()
	await _frames(95)


## Runs from where she stands toward `to` with real inputs, jumps after `run` metres and holds jump to glide.
func _glide(to: Vector3, run: float, short: float = 0.25, drop: float = 2.0) -> bool:
	GameState.clear_all_messages()
	var from: Vector3 = ember.global_position
	var d := Vector3(to.x - from.x, 0, to.z - from.z)
	var total: float = d.length()
	rig.yaw = atan2(-d.x, -d.z)
	rig.pitch = -0.35
	await _frames(12)
	Input.action_press("move_forward")
	var jumped := false
	var landed := false
	for i in 420:
		await get_tree().physics_frame
		var gone: float = Vector2(ember.global_position.x - from.x, ember.global_position.z - from.z).length()
		if not jumped and gone >= run:
			jumped = true
			Input.action_press("jump")
		if jumped and gone >= total - short:
			Input.action_release("move_forward")
			Input.action_release("jump")
		if jumped and i > 30 and ember.is_on_floor():
			landed = true
			break
		if ember.global_position.y < from.y - drop:
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	path += total
	last_wp = to
	await _frames(10)
	return landed and Vector2(ember.global_position.x - to.x, ember.global_position.z - to.z).length() < 2.2


func _kill(e: Variant, hits: int) -> void:
	for i in hits:
		if is_instance_valid(e):
			if e is FoeElite:
				(e as FoeElite).put_down(ember)
			elif e is FoeKit:
				(e as FoeKit).die()            # (one of those beaten by a way of its own: tools/test_foes plays each)
			else:
				e.take_hit(ember, 1)
			await _frames(24)


## Puts out every moth near her - a player does it with one swing as each one dives.
func _swat() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Moth and e.global_position.distance_to(ember.global_position) < 26.0:
			if e is FoeElite:
				(e as FoeElite).put_down(ember)
			else:
				e.take_hit(ember, 1)
	await _frames(4)


func _wait_tide() -> void:
	for i in 700:
		await get_tree().physics_frame
		if not sh._tide_busy:
			break
	await _frames(10)


func _count(prompt: String) -> int:
	var n := 0
	for it in get_tree().get_nodes_in_group("interactable"):
		if (it as Interactable).prompt == prompt and sh.is_ancestor_of(it):
			n += 1
	return n


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	ember = main.player
	rig = main.rig
	GameState.give_item("emberblade")
	GameState.give_item("wingshield")
	GameState.give_item("phoenix_plume")
	GameState.max_hearts = 5
	GameState.heal_full()
	GameState.clear_all_messages()
	await main.goto("shrine")
	await _frames(30)
	sh = main.area
	last_wp = ember.global_position
	_ok("entered the shrine", sh is Shrine and ember.global_position.distance_to(Vector3(0, 0.1, 0.2)) < 1.0)
	_ok("Flick speaks on the way in", GameState.message_text.begins_with("Flick: \""))
	GameState.clear_all_messages()
	var key_chests: int = 0
	for c: Chest in [sh._reed_chest, sh._vestry_chest, sh._bell_chest]:
		if c != null and c.text.contains("SMALL KEY"):
			key_chests += 1
	_ok("small keys match small locks", key_chests == 3 and _count("Unlock the door") == 3, "%d keys, %d locks" % [key_chests, _count("Unlock the door")])
	_ok("one boss key, one boss door", sh._boss_chest.text.contains("BOSS KEY") and _count("Open the great door") == 1)
	await _shot(Vector3(0, 0.1, -1.0), Vector3(0.3, 0, -1))

	# ---- 3. the watchers
	await _go(Vector3(0, 0.1, -16.2))
	_ok("tablet readable in the hub", await _use("Read the tablet") and GameState.message_text == Shrine.RIDDLE)
	await _shot(Vector3(0, 0.1, -15.2), Vector3(0, 0, -1), -0.42)
	await _go(Vector3(-4.2, 0.1, -20.0))
	await _use("Wake the heron")
	await _frames(10)
	GameState.clear_all_messages()
	await _go(ShrineWatchers.SEATS[3] + Vector3(0.4, 0.1, 0))
	for i in 400:
		await _frames(1)
		if GameState.message_text != "":
			break
	_ok("WRONG answer rejected, and it says why: the heron will not stay in the west", GameState.message_text == ShrineWatchers.WRONG["heron"] and sh._door_watch.position.y > 1.0)
	GameState.clear_all_messages()
	# whoever loses sight of her goes home
	await _go(Vector3(8.6, 0.1, -31.0))
	await _frames(200)
	_ok("out of sight, it goes back to its stone", sh.watch.who == "" and (sh._watchers["heron"]["node"] as Node3D).position.distance_to(sh._watchers["heron"]["home"]) < 0.1 and (sh._watchers["heron"]["inter"] as Interactable).enabled)
	GameState.clear_all_messages()
	for id: String in ["heron", "frog", "fish", "owl"]:
		var home: Vector3 = sh._watchers[id]["home"]
		await _go(Vector3(home.x - signf(home.x) * 1.4, 0.1, home.z))
		await _use("Wake the %s" % id)
		await _frames(10)
		GameState.clear_all_messages()
		var seat: Vector3 = ShrineWatchers.SEATS[int(Shrine.VIGIL[id])]
		# by way of the middle, so that it keeps her in sight; and with her back to it: the owl will not be looked at
		for to: Vector3 in [ShrineWatchers.C, seat.move_toward(ShrineWatchers.C, 0.3)]:
			await _go(to + Vector3(0, 0.1, 0))
			for i in 500:
				var from: Vector3 = to - (sh._watchers[id]["node"] as Node3D).position
				ember.rotation.y = atan2(from.x, from.z)
				await _frames(1)
				if sh._watchers[id]["seated"] or (to == ShrineWatchers.C and Vector2(from.x, from.z).length() < 2.4):
					break
		_ok("the %s stays at its vigil" % id, sh._watchers[id]["seated"] and GameState.message_text == ShrineWatchers.HOME[id])
		GameState.clear_all_messages()
	await _frames(125)
	_ok("riddle 1 (watchers) solved, north door open", sh._door_watch.position.y < -1.5)
	_ok("west hub door is barred from this side", sh._door_west.position.y > 1.0)
	# ---- 4. hall of the lamp
	await _go(Vector3(16, 0.1, -24))
	await _frames(20)
	_ok("Flick remarks on the lamps", GameState.message_text.begins_with("Flick: \"Three lamps are lit"))
	GameState.clear_all_messages()
	var lit := 0
	for l in sh._lamps_east:
		if l.lit:
			lit += 1
	_ok("east hall shows 3 lit lamps of 5", lit == 3)
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e is Cinderling or e is FoeHark) and e.global_position.x > 13 and e.global_position.z > -36:
			await _kill(e, 2)
	await _shot(Vector3(20.0, 0.1, -33.5), Vector3(0.45, 0, 1), -0.3)

	# ---- 5. reed gallery
	await _go(Vector3(20.5, 0.1, -43.0))
	await _frames(125)
	_ok("reed gallery seals and spawns foes", sh._reed_state == 1 and sh._reed_door.position.y > 1.0 and sh._reed_foes.size() == 5)
	_ok("key chest hidden until the room is cleared", not sh._reed_chest.visible)
	await _shot(Vector3(21.0, 0.1, -41.0), Vector3(1, 0, -1), -0.3)
	for f: Variant in sh._reed_foes.duplicate():
		await _kill(f, 2)
	await _frames(80)
	_ok("gallery cleared: chest shown; the way back stays shut (the way on is the timed gate)", sh._reed_state == 2 and sh._reed_door.position.y > 1.0 and sh._reed_chest.visible)
	await _go(Vector3(32.0, 0.1, -53.4))
	await _use("Open the chest")
	_ok("KEY 1 (reed gallery)", GameState.keys == 1)
	GameState.heal_full()

	# ---- 6. timed gate and the nook (optional)
	await _go(Vector3(20.8, 0.1, -59.0), false)
	sh._timed_switch.take_hit(ember, 1)
	await _frames(125)
	_ok("timed gate opens when the crystal rings", sh._timed_gate.position.y < -1.5)
	await _frames(int(Shrine.GATE_TIME * 60.0) + 40)
	_ok("timed gate falls shut again when its time is up", sh._timed_gate.position.y > 1.0)
	sh._timed_switch.take_hit(ember, 1)
	await _frames(20)
	ember.global_position = Vector3(51.5, 0.1, -52.2)
	await _frames(30)
	await _swat()
	var g0: bool = await _glide(Vector3(60.0, 0, -52.2), 2.2)
	path -= 8.5
	_ok("REAL GLIDE over the nook pit (4.5 m gap)", g0, "landed at %s" % str(ember.global_position.snapped(Vector3(0.1, 0.1, 0.1))))
	await _shot(Vector3(60.0, 0.1, -52.4), Vector3(-1, 0, 0.5), -0.3)
	ember.global_position = Vector3(68.8, 0.1, -55.0)
	await _frames(10)
	var sh0: int = GameState.shards
	await _use("Open the chest")
	_ok("optional: ember shard in the heron's nook", GameState.shards == sh0 + 1)
	GameState.clear_all_messages()
	last_wp = Vector3(32.0, 0.1, -53.4)

	# ---- 6b. the weir, and over the hall of the lamp
	await _go(Vector3(63.5, 0.1, -41.0), false)
	await _go(Vector3(63.5, 0.1, -34.0))
	await _frames(30)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.x > 43.0 and e.global_position.z > -36.0:
			await _kill(e, 2)
	await _shot(Vector3(61.0, 0.1, -34.5), Vector3(-0.3, 0, 1), -0.15)
	ember.global_position = Vector3(63.8, 0.1, -28.4)
	await _frames(10)
	var w1: bool = await _glide(Vector3(63.8, 0, -25.8), 0.3)
	_ok("REAL INPUT: the first terrace of the weir caught and climbed", w1 and absf(ember.global_position.y - 1.45) < 0.1, "at %s" % ember.global_position)
	ember.global_position = Vector3(64.6, 1.55, -20.4)
	await _frames(10)
	var w2: bool = await _glide(Vector3(64.6, 0, -17.6), 0.3)
	_ok("REAL INPUT: ...and the second", w2 and absf(ember.global_position.y - 2.9) < 0.1, "at %s" % ember.global_position)
	await _go(Vector3(46.0, 3.0, -23.0), false)
	await _shot(Vector3(37.4, 3.0, -22.4), Vector3(-1, 0, 0), -0.4)
	ember.global_position = Vector3(38.6, 3.0, -22.4)
	await _frames(10)
	var w3: bool = await _glide(Vector3(18.4, 0, -22.4), 1.9, 0.25, 6.0)
	_ok("REAL GLIDE over the Hall of the Lamp from the opening in its east wall", w3 and absf(ember.global_position.y) < 0.2, "at %s" % ember.global_position)
	await _frames(80)
	_ok("round and back: the reed gallery's door is up", sh._reed_door.position.y < -1.5)
	last_wp = ember.global_position

	# ---- 7. the tide cistern
	await _go(Vector3(16, 0.1, -24))
	await _go(Vector3(0, 0.1, -24))
	await _go(Vector3(0, 0.1, -39.5))
	await _frames(20)
	_ok("Flick explains the tide-stone", GameState.message_text.begins_with("Flick: \"See that blue stone"))
	GameState.clear_all_messages()
	await _shot(Vector3(0, 0.1, -38.8), Vector3(0.25, 0, -1), -0.45)
	# falling in
	await _swat()
	GameState.heal_full()
	await _frames(80)
	var h0: int = GameState.hearts
	ember.global_position = Vector3(9.0, -1.0, -47.0)
	var h1: int = h0
	for i in 60:
		await get_tree().physics_frame
		h1 = mini(h1, GameState.hearts)
	_ok("falling in the water returns her to the ledge and costs a heart", ember.global_position.distance_to(Vector3(0, 0.3, -39.6)) < 1.5 and h1 == h0 - 1, "at %s, hearts %d -> %d" % [str(ember.global_position.snapped(Vector3(0.1, 0.1, 0.1))), h0, GameState.hearts])
	GameState.heal_full()
	await _frames(80)
	_ok("vestry is under water at high tide", sh._tide_high and sh._tide_root.position.y == 0.0)
	await _go(Vector3(9.4, 0.1, -40.0))
	sh._tide_stones["south"].take_hit(ember, 1)
	await _wait_tide()
	_ok("tide-stone draws the water down (rafts sink 4.3 m)", not sh._tide_high and absf(sh._rafts[0].position.y + 4.75) < 0.05)
	# glide down onto the first raft with real inputs
	await _go(Vector3(1.0, 0.1, -40.2))
	var g1: bool = await _glide(Vector3(1.0, 0, -45.5), 1.3, 1.6, 6.0)
	_ok("REAL GLIDE down from the ledge to the low raft", g1 and absf(ember.global_position.y + 4.5) < 0.15, "at %s raft y %.2f" % [str(ember.global_position), sh._rafts[0].position.y])
	await _shot(Vector3(5.8, -4.4, -50.0), Vector3(1, 0, 0.3), -0.25)
	await _go(Vector3(11.3, -4.4, -48.0))
	await _go(Vector3(16.4, -4.2, -48.0))
	await _shot(Vector3(14.6, -4.2, -48.6), Vector3(1, 0, 0.1), -0.15)
	ember.global_position = Vector3(20.4, -4.2, -48.0)
	_face(Vector3(1, 0, 0))
	await _frames(20)
	_ok("the vestry's bars are down across its far side, its three wicks dark", sh.deeps.vestry_gate.position.y > Shrine.LOW and not (sh.deeps.wicks["vestry"][0] as ShrineDeeps.Wick).kept)
	# ride the raft back up
	await _go(Vector3(12.4, -4.4, -47.0))
	_ok("vestry tide-stone is in sword reach from the raft", ember.global_position.distance_to(sh._tide_stones["vestry"].global_position) < 2.3)
	sh._tide_stones["vestry"].take_hit(ember, 1)
	await _wait_tide()
	_ok("LIFT: she rides the raft up with the tide", sh._tide_high and absf(ember.global_position.y + 0.2) < 0.15 and ember.is_on_floor(), "y %.2f" % ember.global_position.y)
	# drowning when caught below by the rising water
	sh._tide_stones["vestry"].take_hit(ember, 1)
	await _wait_tide()
	ember.global_position = Vector3(18.0, -4.2, -48.0)
	await _frames(20)
	h0 = GameState.hearts
	sh._tide_stones["vestry"].take_hit(ember, 1)
	await _wait_tide()
	_ok("caught in the vestry by rising water -> back on a dry ledge, one heart lost", ember.global_position.y > -0.5 and GameState.hearts == h0 - 1, "at %s" % str(ember.global_position.snapped(Vector3(0.1, 0.1, 0.1))))
	GameState.heal_full()

	# ---- 12/13. bell crypt and keeper's loft
	await _go(Vector3(9.4, 0.1, -40.0), false)
	sh._tide_stones["south"].take_hit(ember, 1)
	await _wait_tide()
	last_wp = Vector3(11.3, -4.4, -48.0)
	await _go(Vector3(2.0, -4.4, -55.5))
	await _go(Vector3(2.0, -4.2, -61.4))
	_ok("LOCK 1 (undercroft tunnel) opened with key 1", await _use("Unlock the door") and GameState.keys == 0)
	await _frames(125)
	await _go(Vector3(2.0, -4.2, -62.4))
	await _frames(20)
	_ok("undercroft tunnel is walkable at low water", ember.is_on_floor() and absf(ember.global_position.y - Shrine.LOW) < 0.1, "y %.2f" % ember.global_position.y)
	await _go(Vector3(2.0, -4.2, -69.0))
	await _shot(Vector3(3.5, -4.2, -67.6), Vector3(-1, 0, -0.75), -0.2)
	await _go(Vector3(5.6, -4.2, -68.0), false)
	_ok("crypt plaque points upstairs", await _use("Read the plaque") and GameState.message_text.contains("upstairs"))
	GameState.clear_all_messages()
	for b: int in [0, 1, 3]:
		sh._bells[b].take_hit(ember, 1)
		await _frames(35)
	GameState.clear_all_messages()
	_ok("...and she is told how far she got", sh._bell_fails == 1)
	_ok("WRONG round rejected (drop, brook, mere)", sh._bell_progress == 0 and not sh._bell_chest.visible and not sh._bells_done)
	await _go(Vector3(8.3, -4.0, -78.6))
	sh._tide_stones["crypt_low"].take_hit(ember, 1)
	await _wait_tide()
	_ok("LIFT: crypt raft carries her up to the balcony", absf(ember.global_position.y + 0.2) < 0.15 and ember.is_on_floor(), "y %.2f" % ember.global_position.y)
	await _shot(Vector3(9.0, -0.1, -78.0), Vector3(-1, 0, -0.5), -0.5)
	await _go(Vector3(12.2, 0.1, -78.0))
	await _go(Vector3(21.0, 0.1, -78.0))
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.x > 17 and e.global_position.z < -70 and e.global_position.z > -96:
			await _kill(e, 7)
	await _shot(Vector3(21.5, 0.1, -77.0), Vector3(1, 0, 0.1), -0.25)
	await _go(Vector3(37.0, 0.1, -88.6))
	_ok("the keeper's round is written in the loft", await _use("Read the keeper's tablet") and GameState.message_text == Shrine.ROUND)
	GameState.clear_all_messages()
	await _go(Vector3(12.2, 0.1, -78.0))
	await _go(Vector3(12.0, 0.1, -83.6))
	sh._tide_stones["crypt_high"].take_hit(ember, 1)
	await _wait_tide()
	await _go(Vector3(-6.5, -4.2, -76.0))
	for b: int in Shrine.BELL_ORDER:
		sh._bells[b].take_hit(ember, 1)
		await _frames(35)
	_ok("riddle 2 (the keeper's round) solved on the bells", sh._bells_done and sh._bell_chest.visible)
	GameState.clear_all_messages()
	await _frames(60)
	await _go(Vector3(-0.4, -4.2, -76.0))
	await _use("Open the chest")
	_ok("KEY 2 (bell crypt)", GameState.keys == 1)
	await _go(Vector3(5.6, -4.2, -68.0), false)
	_ok("the crypt's plaque now repeats the round she has read upstairs", await _use("Read the plaque") and GameState.message_text.contains("You remember the tablet"))
	GameState.clear_all_messages()
	# the well cannot be used yet
	await _go(Vector3(2.0, -4.2, -89.0))
	await _go(Vector3(8.3, -4.2, -104.0), false)
	await _frames(30)
	_ok("well: its tide-stone is out of a sword's reach behind bars", ember.global_position.distance_to(sh._tide_stones["well_low"].global_position) > 4.0)
	ember.global_position = Vector3(-8.6, -4.2, -104.0)
	_face(Vector3(-1, 0, 0))
	await _frames(20)
	_ok("well: the bars stop her", ember.global_position.x > -9.0)
	await _shot(Vector3(-1.0, -4.2, -104.0), Vector3(-1, 0, 0.0), -0.2)
	for f: Variant in sh._low_foes.duplicate():
		await _kill(f, 7)
	# ---- 12b. the lily stair
	var hop_ok := true
	last_wp = Vector3(2.0, -4.2, -82.0)
	await _go(Vector3(-15.0, -4.2, -85.0))
	await _go(Vector3(-20.0, -4.2, -99.0))
	await _shot(Vector3(-19.0, -4.2, -101.4), Vector3(-1, 0, -0.3), -0.1)
	await _swat()
	ember.global_position = Vector3(-21.4, -4.2, -101.4)
	await _frames(20)
	var climbed := true
	for i in 7:
		var at: Vector3 = (sh.deeps.lilies[i]["body"] as Node3D).global_position if i < 6 else Vector3(-24.4, 0, -96.6)
		if i == 3:
			await _frames(6)
		if not await _glide(at, 0.3 if i > 0 else 0.6, 0.2, 9.0):
			climbed = false
			print("      lily %d: ended at %s" % [i, ember.global_position])
			break
	_ok("REAL INPUTS: up six sinking lilies to the ledge above", climbed and ember.global_position.y > -0.2, "at %s" % ember.global_position)
	ember.global_position = (sh.deeps.lilies[2]["body"] as Node3D).global_position + Vector3(0, 0.1, 0)
	GameState.heal_full()
	await _frames(260)
	_ok("whoever stands about on a lily goes down with it", ember.global_position.distance_to((sh.deeps.lilies[2]["body"] as Node3D).global_position) > 4.0 and ember.is_on_floor(), "thrown back to %s" % ember.global_position)
	GameState.heal_full()
	last_wp = Vector3(-20.5, 0.1, -96.4)
	await _go(Vector3(-20.5, 0.1, -88.0), false)
	await _go(Vector3(-12.6, 0.1, -60.0), false)
	_ok("the bar on the cistern's door lifts from this side", await _use("Lift the bar"))
	await _frames(80)
	_ok("...and the door stands open", sh.deeps.span_door.position.y < -1.5)
	GameState.clear_all_messages()

	# ---- 8. the span
	await _go(Vector3(-19.8, 0.1, -74.0))
	await _swat()
	await _shot(Vector3(-21.2, 0.1, -78.0), Vector3(-0.35, 0, -1), -0.3)
	GameState.heal_full()
	ember.global_position = Vector3(-20.6, 0.1, -86.0)
	last_wp = ember.global_position
	await _frames(20)
	hop_ok = true
	for hop: Array in [[Vector3(-28.0, 0, -86.0), 1.2], [Vector3(-35.5, 0, -86.5), 1.1], [Vector3(-35.5, 0, -79.2), 1.1], [Vector3(-35.5, 0, -73.6), 1.1]]:
		var tgt: Vector3 = hop[0]
		var r: float = hop[1]
		var okh: bool = await _glide(tgt, r)
		hop_ok = hop_ok and okh
		if not okh:
			print("      hop to ", tgt, " ended at ", ember.global_position)
			ember.global_position = tgt + Vector3(0, 0.3, 0)
			await _frames(20)
	_ok("REAL GLIDES: the sunken span, pile to pile (three 4.3-4.5 m gaps)", hop_ok and GameState.hearts == GameState.max_hearts)
	GameState.heal_full()
	await _go(Vector3(-42.0, 0.1, -72.6))
	_ok("LOCK 2 (the pike's door) opened with key 2", await _use("Unlock the door") and GameState.keys == 0)
	await _frames(125)

	# ---- 9. the old pike
	await _go(Vector3(-41.0, 0.1, -63.0))
	await _frames(60)
	_ok("pike's pool seals, mini-boss wakes (and nobody names it)", sh._pike_state == 1 and sh._pike_door.position.y > 0.5 and not GameState.message_text.contains("OLD PIKE"))
	GameState.clear_all_messages()
	_ok("wand chest hidden until the pike is dead", not sh._wand_chest.visible and not GameState.has_item("wand"))
	sh._pike.take_hit(ember, 1)
	_ok("pike cannot be hurt while under water", sh._pike.hp == 6)
	var shot_done := false
	var hurt_once := false
	for i in 3600:
		await get_tree().physics_frame
		GameState.clear_all_messages()
		if not is_instance_valid(sh._pike) or sh._pike.hp <= 0:
			break
		if sh._pike.is_up():
			# stand by the rim where it has risen, as a player would, and strike
			var at: Vector3 = sh._pike.global_position
			var out: Vector3 = (at - Vector3(-32.0, 0, -53.0)).normalized()
			ember.global_position = at + out * 2.0 + Vector3(0, 0.1, 0)
			_face(-out)
			if not shot_done and i > 60:
				shot_done = true
				await _frames(10)
				shots += 1
				rig.yaw = atan2(out.x, out.z) + 0.5
				rig.pitch = -0.3
				await _frames(20)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(OUT + "shrine_%d.png" % shots)
			if ember.global_position.distance_to(at) < 3.0:
				sh._pike.take_hit(ember, 1)
		if GameState.hearts < 3:
			hurt_once = true
			GameState.heal_full()
	await _frames(90)
	_ok("MINI-BOSS: the Old Pike killed (six blows, only while it is up)", sh._pike_state == 2 and sh._wand_chest.visible and sh._pike_door.position.y < 0.0)
	GameState.clear_all_messages()
	GameState.heal_full()
	await _go(Vector3(-32.0, 0.1, -63.3))
	await _use("Open the chest")
	_ok("THE SUNSTONE WAND obtained", GameState.has_item("wand"))
	GameState.clear_message()
	_ok("Flick line 1 kept", GameState.message_text.begins_with("Flick: \"A wand!"))
	GameState.clear_message()
	_ok("Flick line 2 kept", GameState.message_text.begins_with("Flick: \"I don't like the grey one"))
	GameState.clear_all_messages()

	# ---- wand: the barred way out
	await _go(Vector3(-20.0, 0.1, -41.5))
	ember.global_position = Vector3(-20.0, 0.1, -39.4)
	_face(Vector3(0, 0, 1))
	await _frames(40)
	_ok("bars stop her at the pike's south door", ember.global_position.z < -38.8 and sh._pike_gate.position.y > 0.0)
	ember.global_position = Vector3(-20.0, 0.1, -41.5)
	await _bolt(Vector3(0, 0, 1))
	_ok("REAL BOLT 1: through the bars, rings the crystal, the bars drop", sh._pike_gate.position.y < -1.5)

	# ---- 10. hall of the reflection
	await _go(Vector3(-16.0, 0.1, -26.0))
	await _frames(20)
	_ok("Flick: the lamp room, backwards", GameState.message_text.begins_with("Flick: \"Haven't we been in here before?"))
	GameState.clear_all_messages()
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.x < -13 and e.global_position.z > -36 and e.global_position.x > -37:
			await _kill(e, 2)
	await _go(Vector3(-15.0, 0.1, -24.0))
	_ok("lifting the bar opens the loop back into the hub", await _use("Lift the bar") and true)
	await _frames(125)
	_ok("hub west door now open", sh._door_west.position.y < -1.5)
	GameState.clear_all_messages()
	await _shot(Vector3(-20.0, 0.1, -33.0), Vector3(-0.45, 0, 1), -0.3)
	# wrong: copy the east hall as you remember it (no mirror): the lamp that is north-near
	await _go(Vector3(-16.0, 0.1, float(Shrine.LAMPS[4][1])), false)
	await _bolt(Vector3(-1, 0, 0))
	await _frames(60)
	var any_lit := false
	for l in sh._lamps_west:
		any_lit = any_lit or l.lit
	_ok("WRONG lamp (real bolt): the mere puts every flame out", not any_lit and sh._lamp_fails == 1 and not sh._boss_chest.visible)
	GameState.clear_all_messages()
	for k: int in Shrine.LAMPS_LIT:
		await _go(Vector3(-16.0, 0.1, float(Shrine.LAMPS[k][1])), false)
		await _bolt(Vector3(-1, 0, 0))
		GameState.clear_all_messages()
	var n_lit := 0
	for l in sh._lamps_west:
		if l.lit:
			n_lit += 1
	_ok("riddle 3 (mirror lamps) solved with three REAL BOLTS", sh._lamps_done and n_lit == 3 and sh._boss_chest.visible)
	await _shot(Vector3(-20.0, 0.1, -33.0), Vector3(-0.45, 0, 1), -0.3)
	await _go(Vector3(-18.0, 0.1, -16.5))
	await _use("Open the chest")
	_ok("BOSS KEY obtained", GameState.boss_key)
	GameState.clear_all_messages()

	# ---- optional: the treasury by the stair (an early room, revisited with the wand)
	await _go(Vector3(-12.0, 0.1, -24.0))
	await _go(Vector3(0, 0.1, -24.0))
	var before_side: float = path
	ember.global_position = Vector3(-3.0, 0.1, -4.0)
	await _frames(20)
	_ok("treasury bars closed until the wicks burn together", sh._treasury_gate.position.y > 0.0)
	ember.global_position = Vector3(-3.2, 0.1, -4.0)
	var one: Node3D = sh.deeps.wicks["treasury"][0]
	await _bolt(one.global_position - ember.global_position)
	_ok("a bolt at one wick opens nothing", sh._treasury_gate.position.y > 0.0)
	GameState.clear_all_messages()
	ember._flare_cd = 0.0
	ember.flare()
	await _frames(80)
	_ok("REAL BURST among the three: the treasury bars drop", sh._treasury_gate.position.y < -1.5)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.x < -9 and e.global_position.z > -10:
			await _kill(e, 2)
	ember.global_position = Vector3(-22.0, 0.1, -5.8)
	await _frames(20)
	var s0: int = GameState.sunstones
	await _use("Open the chest")
	_ok("optional: treasury chest (50 sunstones)", GameState.sunstones >= s0 + 50)
	await _shot(Vector3(-13.0, 0.1, 5.0), Vector3(-1, 0, -0.6), -0.3)
	path = before_side
	last_wp = Vector3(0, 0.1, -24.0)

	# ---- 7c. through the vestry's bars: the drowned cells, the mill
	await _go(Vector3(0, 0.1, -39.5))
	await _go(Vector3(9.4, 0.1, -40.0))
	if sh._tide_high:
		sh._tide_stones["south"].take_hit(ember, 1)
		await _wait_tide()
	await _go(Vector3(11.3, -4.4, -48.0))
	await _go(Vector3(17.6, -4.2, -48.0))
	ember._flare_cd = 0.0
	ember.flare()
	await _frames(80)
	GameState.clear_all_messages()
	# the bars are out of sight from the wicks: the camera goes to look, and they drop while it looks (as in play)
	for i in 900:
		if Reveal.busy == 0:
			break
		GameState.clear_all_messages()
		await get_tree().physics_frame
	await _frames(70)
	_ok("REAL BURST: the vestry's three wicks, and its bars drop", sh.deeps.vestry_gate.position.y < Shrine.LOW - 1.5)
	await _go(Vector3(24.0, -4.2, -48.0))
	await _frames(30)
	_ok("the drowned cells have company", sh._low_foes.size() >= 4)
	# the reed gallery is right overhead, and its fight belongs up there
	var was_reeds: int = sh._reed_state
	sh._reed_state = 0
	await _go(Vector3(32.0, -4.2, -48.0), false)
	_ok("standing in the cells does not wake the reed gallery above", sh._reed_state == 0)
	sh._reed_state = was_reeds
	await _go(Vector3(24.0, -4.2, -48.0), false)
	await _shot(Vector3(23.6, -4.2, -60.6), Vector3(1, 0, 0.7), -0.08)
	for f: Variant in sh._low_foes.duplicate():
		await _kill(f, 7)
	await _go(Vector3(32.0, -4.2, -48.0))
	await _go(Vector3(32.0, -4.2, -67.0))
	await _go(Vector3(50.4, -4.2, -67.2))
	for n in 3:
		await _frames(40)
		GameState.clear_all_messages()
		for f: Variant in sh._low_foes.duplicate():
			await _kill(f, 7)
		await _swat()
	GameState.heal_full()
	await _shot(Vector3(50.4, -4.2, -66.0), Vector3(0.8, 0, -1), 0.0)
	var b: AnimatableBody3D = sh.deeps.buckets[0]
	while b.global_position.y > -3.8:
		await _frames(1)
	ember.global_position = b.global_position + Vector3(0, 0.1, 0)
	for i in 900:
		await get_tree().physics_frame
		if ember.global_position.y > 3.6:
			break
	_ok("the mill-wheel lifts her", ember.global_position.y > 3.5 and ember.global_position.distance_to(b.global_position) < 0.9, "at %s" % ember.global_position)
	var off: bool = await _glide(Vector3(ember.global_position.x, 0, -81.6), 0.5, 0.25, 4.0)
	_ok("REAL GLIDE from the top of the wheel to the gallery", off and absf(ember.global_position.y - 2.7) < 0.1, "at %s" % ember.global_position)
	await _go(Vector3(67.0, 2.8, -84.8), false)
	await _use("Open the chest")
	_ok("KEY 3 (the head of the mill)", GameState.keys == 1)
	GameState.clear_all_messages()
	await _go(Vector3(43.6, 2.8, -82.0), false)
	rig.yaw = PI * 0.5
	Input.action_press("move_forward")
	await _frames(40)
	Input.action_release("move_forward")
	await _frames(40)
	_ok("out of the wall and down into the keeper's loft", ember.global_position.y < 0.2 and ember.global_position.x < 42.0 and ember.global_position.x > 18.0, "at %s" % ember.global_position)

	# ---- 14. the well of rising
	last_wp = Vector3(12.2, 0.1, -78.0)
	await _go(Vector3(2.0, -4.2, -89.0))
	await _go(Vector3(8.3, -4.0, -104.0))
	await _bolt(Vector3(-1, 0, 0))
	_ok("REAL BOLT 2: through the bars to the well's tide-stone", sh._tide_high or sh._tide_busy)
	await _wait_tide()
	_ok("LIFT: the well raft carries her up", sh._tide_high and absf(ember.global_position.y + 0.2) < 0.15, "y %.2f" % ember.global_position.y)
	await _go(Vector3(12.2, 0.1, -104.0))
	await _shot(Vector3(12.4, 0.1, -97.0), Vector3(-0.7, 0, -1), -0.45)

	# ---- 15. three doors
	await _go(Vector3(20.5, 0.1, -104.0))
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.x > 17 and e.global_position.z < -98 and e.global_position.z > -128:
			await _kill(e, 7)
	await _go(Vector3(32.0, 0.1, -116.0))
	_ok("three-doors riddle readable", await _use("Read the tablet") and GameState.message_text == Shrine.DOORS)
	await _shot(Vector3(32.0, 0.1, -113.0), Vector3(0, 0, -1), -0.12)
	await _go(Vector3(32.0, 0.1, -125.6))
	await _use("Step through the door of the ECHO")
	await _frames(20)
	_ok("WRONG door (echo): she is set down at the entrance, a moth falls, the door stays shut", ember.global_position.distance_to(Vector3(20.5, 0.3, -104.0)) < 1.5 and sh._three_moths.size() == 1 and not sh._three_done)
	GameState.clear_all_messages()
	for m: Variant in sh._three_moths:
		await _kill(m, 1)
	last_wp = ember.global_position
	await _go(Vector3(39.0, 0.1, -125.6))
	_ok("riddle 4 (three doors): the door of the REFLECTION opens", await _use("Step through the door of the REFLECTION") and sh._three_done)
	await _frames(125)
	GameState.clear_all_messages()
	await _go(Vector3(39.0, 0.1, -129.4))
	_ok("LOCK 3 opened with the last small key", await _use("Unlock the door") and GameState.keys == 0)
	await _frames(125)

	# ---- 16. the long water
	await _go(Vector3(39.0, 0.1, -134.0))
	await _shot(Vector3(38.5, 0.1, -133.0), Vector3(-0.35, 0, -1), -0.35)
	_ok("the barge lies dark at the near bank", not sh.deeps.barge_fire.lit and sh.deeps.barge.global_position.z > -140.0)
	await _go(Vector3(38.0, 0.1, -134.6))
	await _bolt(sh.deeps.barge_fire.global_position - ember.global_position)
	if not sh.deeps.barge_fire.lit:
		await _bolt(sh.deeps.barge_fire.global_position - ember.global_position)
	_ok("REAL BOLT 3: the barge's bowl takes fire; it waits for her", sh.deeps.barge_fire.lit and sh.deeps.barge.global_position.z > -140.0)
	GameState.clear_all_messages()
	# an eel, killed with fire while it is up
	var eel: ShrineLurker = sh._lurkers[0]
	ember.global_position = Vector3(32.5, 0.1, -135.4)
	var eel_dead := false
	for i in 2400:
		await get_tree().physics_frame
		GameState.clear_all_messages()
		if not is_instance_valid(eel) or eel.hp <= 0:
			eel_dead = true
			break
		if eel.is_up() and ember._flare_cd <= 0.0:
			_face(eel.global_position - ember.global_position)
			ember.bolt()
		if GameState.hearts < 3:
			GameState.heal_full()
	_ok("a mere-eel killed with REAL BOLTS while it is up", eel_dead)
	if is_instance_valid(sh._lurkers[1]):
		sh._lurkers[1].active = false
	# (what it has spat already is still on its way, and would knock her off the barge as it sets out)
	for g in get_tree().get_nodes_in_group("shrine_glob"):
		g.queue_free()
	GameState.heal_full()
	ember.global_position = Vector3(37.0, 0.1, -136.2)
	last_wp = ember.global_position
	await _frames(20)
	ember.global_position = sh.deeps.barge.global_position + Vector3(0.6, 0.2, 0.8)
	for i in 2400:
		await get_tree().physics_frame
		GameState.clear_all_messages()
		if GameState.hearts < 3:
			GameState.heal_full()
		if sh._piles_up:
			break
	_ok("the barge carries her over the Long Water, standing on it", sh._piles_up and sh.deeps.aboard(ember) and ember.global_position.z < -149.0, "at %s" % ember.global_position)
	hop_ok = await _glide(Vector3(35.0, 0, -154.8), 1.0)
	_ok("REAL INPUT: off the barge onto the far ledge", hop_ok)
	await _frames(20)
	_ok("hub statue woken by reaching the far ledge", sh._hub_statue.enabled)
	# softlock check: back to the hub and out again by the statues
	await _go(Vector3(24.4, 0.1, -154.8), false)
	_ok("warp statue: boss door -> hub", await _use("Let the stone bird carry you back") and ember.global_position.distance_to(Vector3(6.0, 0.3, -17.5)) < 1.0)
	await _frames(20)
	ember.global_position = Vector3(7.6, 0.1, -17.6)
	await _frames(10)
	_ok("warp statue: hub -> boss door", await _use("Let the stone bird carry you to the Long Water") and ember.global_position.z < -152.0)
	await _frames(20)
	last_wp = Vector3(31.0, 0, -154.8)

	# ---- 17. the warden
	await _go(Vector3(32.0, 0.1, -157.6))
	GameState.boss_key = false
	await _use("Open the great door")
	_ok("boss door refuses her without the boss key", sh._boss_door.position.y > 1.0 and GameState.message_text == "It won't open.")
	GameState.boss_key = true
	_ok("BOSS DOOR opened with the boss key", await _use("Open the great door") and not GameState.boss_key)
	await _frames(125)
	await _go(Vector3(32.0, 0.1, -167.2))
	await _frames(60)
	_ok("warden's pool seals; the Stillwater Warden wakes, and nobody names it", sh._fight == 1 and sh._warden != null and sh._door_pool_in.position.y > 0.5 and not GameState.message_text.contains("STILLWATER WARDEN"))
	# (nothing is said as it wakes any more: put up a line of Flick's to read, as comes in the fight)
	GameState.show_message("Flick: \"There's a light in its chest! But it only opens for a moment.\"")
	var w_at: Vector3 = sh._warden.global_position
	await _frames(60)
	_ok("the warden waits while she reads", sh._warden.global_position.distance_to(w_at) < 0.3 and GameState.message_text != "")
	GameState.clear_all_messages()
	var w: ShrineWarden = sh._warden
	w.take_hit(ember, 1)
	_ok("sword alone does nothing to the warden", w.hp == 12)
	await _frames(30)
	# fire while its chest is shut does nothing
	ember.global_position = w.global_position + Vector3(0, 0, 9.0)
	await _bolt(w.global_position - ember.global_position)
	_ok("a bolt on its closed chest does nothing", w.burning <= 0.0 and not w.kindled and w.hp == 12)
	var cycles := 0
	var boss_shot := false
	for i in 6000:
		await get_tree().physics_frame
		GameState.clear_all_messages()
		if not is_instance_valid(w) or w.hp <= 0:
			break
		GameState.hearts = GameState.max_hearts
		var away: Vector3 = Vector3(32.0, 0, -181.0) - w.global_position
		away.y = 0
		away = away.normalized() if away.length() > 0.5 else Vector3(0, 0, 1)
		if w.burning > 0.0:
			# run in and strike while it burns
			ember.global_position = w.global_position + away * 1.9
			_face(-away)
			w.take_hit(ember, 1)
		elif w.core_open():
			if ember._flare_cd <= 0.0:
				ember.global_position = w.global_position + away * 5.0
				_face(-away)
				ember.bolt()
				cycles += 1
				if not boss_shot:
					boss_shot = true
					rig.yaw = atan2(away.x, away.z) + 0.6
					rig.pitch = -0.25
					await _frames(14)
					shots += 1
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(OUT + "shrine_%d.png" % shots)
		else:
			# bait it: stand within its reach so that it rears up
			ember.global_position = w.global_position + away * 2.8
			_face(-away)
	await _frames(90)
	_ok("BOSS: the Stillwater Warden killed - fire into the open core, then the sword (3 blows per burn)", sh._fight == 2, "%d bolts used" % cycles)
	_ok("boss reward: heart container, full heal, flag", GameState.max_hearts == 6 and GameState.hearts == 6 and GameState.flags.get("warden_down", false) == true)
	GameState.clear_message()
	await _frames(60)
	_ok("both arena doors open after the fight", sh._door_pool_in.position.y < -1.5 and sh._door_pool_out.position.y < -1.5)
	GameState.clear_all_messages()

	# ---- 18. the vault
	await _go(Vector3(32.0, 0.1, -197.0))
	await _go(Vector3(32.0, 0.1, -206.0))
	await _shot(Vector3(33.5, 0.1, -205.5), Vector3(-0.8, 0, -1), -0.2)
	await _go(Vector3(28.2, 0.1, -209.0))
	_ok("the mural, with the grey shape", await _use("Look at the mural") and GameState.message_text == Shrine.LORE)
	GameState.clear_all_messages()
	await _go(Vector3(35.5, 0.1, -212.0))
	_ok("exit interactable reached", await _use("Step into the light"))
	for i in 200:
		await get_tree().physics_frame
		if main.area_name == "field":
			break
	_ok("EXIT: back in the field", main.area_name == "field")
	print("critical path walked: %.0f m (optional rooms not counted)" % path)
	print("screenshots saved: %d" % shots)
	print("RESULT: %s (%d failed)" % ["ALL PASS" if fails == 0 else "FAILURES", fails])


func _only_shots() -> void:
	pass
