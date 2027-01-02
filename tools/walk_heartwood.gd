extends Node
## Plays the Heartwood the way a person does: ONE continuous run, real input actions only, no teleporting
## and no healing by the test. The bot steers the camera and holds "forward", jumps, glides, shields, swings,
## throws bolts, goes to ash, sets the egg down and burns up to it, and presses "interact" when a prompt shows.
##
##   ./godot --headless --fixed-fps 60 --path . res://tools/walk_heartwood.tscn -- play

const DT := 1.0 / 60.0
const ElitePlay := preload("res://tools/elite_play.gd")
const FoePlay := preload("res://tools/foe_play.gd")
const READ_FRAMES := 24

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: Heartwood
var frames := 0
var read_s := 0.0
var msgs := 0
var stage := ""
var died := false
var _falls_seen := EmberPlayer.falls
var deaths: Array[String] = []
var problems: Array[String] = []
var lost := 0
var thrown := 0
var room_frames: Dictionary = {}
var rows: Array[String] = []
var _held: Dictionary = {}
var _last_msg := ""
var _msg_hold := 0
var _hearts := 6
var _was := Vector3.ZERO
var _jumped := false


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _walk()
	get_tree().quit()


# ====================================================================== plumbing

func hold(a: String, on: bool) -> void:
	var was: bool = _held.get(a, false)
	if on and not was:
		Input.action_press(a)
	elif was and not on:
		Input.action_release(a)
	_held[a] = on


func release_all() -> void:
	for a: String in _held.keys():
		hold(a, false)


func problem(t: String) -> void:
	problems.append("%s: %s" % [stage, t])
	print("   !! PROBLEM ", t, "   she is at ", ember.global_position, " in ", f.here)


## One physics frame. Messages are read (at a reader's pace, on paper) and dismissed with "interact".
func tick() -> void:
	# the camera has gone to look at something a riddle has opened: she stands still until it is back (the bot's clocks
	# do not run meanwhile: nobody is stuck while watching)
	while Reveal.busy > 0 and GameState.message_text == "":
		release_all()
		await get_tree().physics_frame
	if EmberPlayer.falls > _falls_seen:          # (her hearts ran out: nothing is written when they do)
		_falls_seen = EmberPlayer.falls
		died = true
		deaths.append("%s, in %s" % [stage, f.here])
		print("   ## DEATH")
	while GameState.message_text != "":
		var t: String = GameState.message_text
		if t != _last_msg:
			_last_msg = t
			_msg_hold = 0
			msgs += 1
			read_s += t.length() / 17.0
			print("   msg: ", t.replace("\n", " ").left(100))
			release_all()
		_msg_hold += 1
		if _msg_hold == READ_FRAMES:
			Input.action_press("interact")
		elif _msg_hold == READ_FRAMES + 2:
			Input.action_release("interact")
		elif _msg_hold > READ_FRAMES + 30:
			_last_msg = ""
		await get_tree().physics_frame
		_watch()
	if _last_msg != "":
		_last_msg = ""
		Input.action_release("interact")
	await get_tree().physics_frame
	_watch()


func _watch() -> void:
	frames += 1
	if not is_instance_valid(f):
		return
	room_frames[f.here] = int(room_frames.get(f.here, 0)) + 1
	if GameState.hearts < _hearts:
		lost += _hearts - GameState.hearts
		print("   -%d heart (%d left) in %s" % [_hearts - GameState.hearts, GameState.hearts, f.here])
		for e: Node in get_tree().get_nodes_in_group("enemy"):
			if e is Node3D and flat((e as Node3D).global_position).length() < 6.0 and absf((e as Node3D).global_position.y - ember.global_position.y) < 5.0:
				print("      near: %s %.1f m off, state %s" % [(e.get_script() as Script).get_global_name(), flat((e as Node3D).global_position).length(), str(e.get("state"))])
	_hearts = GameState.hearts
	var p: Vector3 = ember.global_position
	if p.distance_to(_was) > 3.0 and not _jumped:
		thrown += 1
		print("   thrown from ", _was, " to ", p)
	_jumped = false
	_was = p


func wait(s: float) -> void:
	for i in int(s * 60.0):
		await tick()


func flat(to: Vector3) -> Vector3:
	return Vector3(to.x - ember.global_position.x, 0, to.z - ember.global_position.z)


func steer(d: Vector3) -> void:
	if Vector2(d.x, d.z).length() > 0.001:
		rig.yaw = atan2(-d.x, -d.z)
		rig.rotation.y = rig.yaw


func err(d: Vector3) -> float:
	return absf(angle_difference(ember.rotation.y, atan2(d.x, d.z)))


func tap(a: String, n: int = 3) -> void:
	Input.action_press(a)
	for i in n:
		await tick()
	Input.action_release(a)
	await tick()


# ====================================================================== fighting

func foes() -> Array:
	var out: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not (e as Node).is_queued_for_deletion() and not (e as Node).get_meta("held", false) and not e is HeartwoodBeetle and not e is HeartwoodBroodless and not _left.has(e.get_instance_id()) and not FoePlay.leave_be(e, ember):
			out.append(e)
	return out


var _left: Dictionary = {}


func nearest(r: float) -> Node3D:
	var best: Node3D = null
	var bd := r
	for e: Node3D in foes():
		var d: Vector3 = e.global_position - ember.global_position
		var high: bool = e is Moth or e is FoeDropnest or e is FoeHuffer
		if absf(d.y) > (6.5 if high else 2.4):
			continue
		var s: float = Vector2(d.x, d.z).length()
		if s < bd:
			bd = s
			best = e
	return best


func fight_step(t: Node3D) -> void:
	var d: Vector3 = flat(t.global_position)
	var dist: float = d.length()
	var up: float = t.global_position.y - ember.global_position.y
	var fwd := true
	var block := false
	var atk := false
	var tools: Dictionary = {}          # the things in her hands besides the sword, for the elites
	steer(d)
	if t is FoeDropnest:
		var st: String = (t as FoeDropnest).state
		if st == "dazed":
			fwd = dist > 1.5
			atk = dist < 2.3 and err(d) < 0.7
		else:
			# stand under it to bring it down, and run when it rustles
			if st == "tell" or st == "drop":
				# straight out from under it; toward the middle of the room if that way there is no floor
				var away: Vector3 = -d if dist > 0.2 else Vector3(ember.global_basis.x.x, 0, ember.global_basis.x.z)
				if not _floor_at(ember.global_position + away.normalized() * 1.6):
					away = Vector3(f.R(f.here).c.x, 0, f.R(f.here).c.z) - ember.global_position
					if away.length() < 2.0:
						away = Vector3(1, 0, 0)
				steer(away)
			else:
				fwd = dist > 0.3
	elif t is FoeElite:
		var m: Dictionary = ElitePlay.step(t, ember)
		steer(m["aim"])
		fwd = m["fwd"]
		block = m["block"]
		atk = m["atk"] and not block
		hold("jump", m["jump"])
		tools = m
	elif t is Moth:
		# wait for it with the blade ready, and cut as it comes down
		fwd = dist > 2.6 or err(d) > 0.3
		atk = dist < 2.4 and up < 2.6 and err(d) < 0.9
	elif t is FoeHuffer:
		block = up > 1.0 and dist < 7.0
		fwd = dist > 1.5
		atk = dist < 2.1 and up < 2.0 and err(d) < 0.7 and not block
	elif FoePlay.handles(t):
		if t is FoeTwigling:
			t = FoePlay.holder(t as FoeTwigling)
		var fp: Dictionary = FoePlay.step(t, ember)
		if int(fp["flare"]) > 0:
			release_all()
			await tap("flare", int(fp["flare"]))
			return
		if fp["ash"]:
			await tap("ash", 2)
		steer(fp["aim"])
		fwd = fp["fwd"]
		block = fp["block"]
		atk = fp["atk"] and not block
		hold("jump", fp["jump"] and ember.is_on_floor())
	else:
		fwd = dist > 1.4 or err(d) > 0.3
		atk = dist < 2.1 and err(d) < 0.7
		if t is Cinderling and dist < 1.6 and not (t as CharacterBody3D).is_on_floor():
			block = true
			atk = false
	# not over a brink after something (the Shaft's ring runs round a drop to the works)
	var ahead := Vector3(-sin(rig.yaw), 0, -cos(rig.yaw))
	if fwd and ember.is_on_floor() and not _floor_at(ember.global_position + ahead * 0.9):
		fwd = false
	hold("move_forward", fwd)
	hold("block", block)
	for a: String in ElitePlay.TOOLS:
		hold(a, tools.get(a, false))
	hold("attack", atk and not _held.get("attack", false))


## Floor under a point, within a step of her feet.
func _floor_at(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 0.8, 0), 1)
	q.exclude = [ember.get_rid()]
	return not ember.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func fight(r: float, seconds: float = 40.0) -> void:
	var t0 := frames
	var cur: int = 0
	var since := frames
	var last: Node3D = null
	while (frames - t0) * DT < seconds and not died:
		var t: Node3D = nearest(r)
		if _held.get("egg", false) and is_instance_valid(last) and last is FoeElite and not (last as FoeElite).dying:
			t = last          # the egg key is down for it: let go now, to turn to something else, and it is a tap (she burns to the egg)
		if t == null:
			break
		last = t
		if t.get_instance_id() != cur:
			cur = t.get_instance_id()
			since = frames
		if (frames - since) * DT > (70.0 if t is FoeElite else (30.0 if t is FoeSinker else 16.0)):
			_left[cur] = true            # cannot get at it: leave it be
			print("   gave up on a ", t.get_script().get_global_name(), " at ", t.global_position)
		await fight_step(t)
		await tick()
	release_all()


func clear_room() -> void:
	var h: int = GameState.hearts
	var t0 := frames
	await wait(0.4)
	await fight(16.0, 90.0)
	if frames - t0 > 40:
		print("   fight in %s: %.0f s, hearts %d -> %d" % [f.here, (frames - t0) * DT, h, GameState.hearts])
	# hearts on the floor, and in pots
	for i in 6:
		if GameState.hearts >= GameState.max_hearts - 1 or died:
			break
		var best: Node3D = null
		var bd := 12.0
		for n in f.find_children("*", "Node3D", true, false):
			if (n is HeartPickup or n is Pot) and not (n as Node).is_queued_for_deletion() and not n.has_meta("skip"):
				var q: Vector3 = (n as Node3D).global_position
				if absf(q.y - ember.global_position.y) < 1.0 and f.room_at(q) == f.here and flat(q).length() < bd:
					bd = flat(q).length()
					best = n
		if best == null:
			break
		best.set_meta("skip", true)
		await go(best.global_position, 0.5 if best is HeartPickup else 1.2, 6.0, true)
		if is_instance_valid(best) and best is Pot:
			for k in 30:
				if not is_instance_valid(best):
					break
				steer(flat(best.global_position))
				hold("move_forward", err(flat(best.global_position)) > 0.4)
				hold("attack", not _held.get("attack", false))
				await tick()
			release_all()
			await wait(0.2)
			for n in f.get_children():
				if n is HeartPickup and flat((n as Node3D).global_position).length() < 2.5:
					await go((n as Node3D).global_position, 0.5, 4.0, true)


# ====================================================================== moving

## Runs to a spot. Fights what comes close on the way; jumps when something low is in the way.
func go(to: Vector3, tol: float = 0.4, limit: float = 22.0, quiet: bool = false, creep: bool = false) -> bool:
	var best := 1e9
	var best_f := frames
	var t0 := frames
	while not died:
		if Reveal.busy > 0:
			# the camera has gone to look at something that has just opened: she stands and waits, as a player must
			release_all()
			await tick()
			best_f = frames
			t0 += 1
			continue
		var d: Vector3 = flat(to)
		if d.length() < tol:
			break
		if not creep and ember._ash <= 0.0 and nearest(3.2) != null:
			var f0 := frames
			await fight(4.5, 20.0)
			best_f = frames
			t0 += frames - f0
			continue
		if d.length() < best - 0.1:
			best = d.length()
			best_f = frames
		var stuck: float = (frames - best_f) * DT
		if stuck > 3.2 or (frames - t0) * DT > limit:
			release_all()
			if not quiet:
				problem("stuck %.1f m short of %s" % [d.length(), to])
			return false
		steer(d)
		hold("move_forward", true)
		hold("block", creep)
		hold("jump", stuck > 0.5 and fmod(stuck, 0.8) < 0.25)
		hold("move_right", stuck > 0.9 and stuck < 1.7)
		hold("move_left", stuck > 1.9 and stuck < 2.9)
		await tick()
	release_all()
	return not died


func path(pts: Array, creep: bool = false) -> bool:
	for p: Vector3 in pts:
		if not await go(p, 0.5, 26.0, false, creep):
			return false
	return true


## Round a ring about the shaft at radius r to the angle a (degrees; 0 east, 90 south), the short way.
func round_to(a: float, r: float = 11.4, c: Vector2 = Vector2(0, -30)) -> bool:
	var p: Vector3 = ember.global_position
	var now: float = atan2(p.z - c.y, p.x - c.x)
	var diff: float = angle_difference(now, deg_to_rad(a))
	var n: int = maxi(1, int(absf(diff) / 0.35))
	for i in range(1, n + 1):
		var b: float = now + diff * i / n
		if not await go(Vector3(c.x + cos(b) * r, 0, c.y + sin(b) * r), 0.7):
			return false
	return true


## Up or down a winding way.
func wind(c: Vector2, r: float, a0: float, a1: float, y1: float) -> bool:
	if not await go(Vector3(c.x + cos(deg_to_rad(a0)) * r, 0, c.y + sin(deg_to_rad(a0)) * r), 0.6):
		return false
	var a: float = deg_to_rad(a0)
	var sgn: float = signf(a1 - a0)
	for i in 1500:
		var p: Vector3 = ember.global_position
		a += angle_difference(a, atan2(p.z - c.y, p.x - c.x))
		if (a - deg_to_rad(a1)) * sgn > 0.0:
			break
		var b: float = a + sgn * 0.26
		steer(Vector3(c.x + cos(b) * r - p.x, 0, c.y + sin(b) * r - p.z))
		hold("move_forward", true)
		await tick()
		if died:
			return false
	release_all()
	await wait(0.1)
	if absf(ember.global_position.y - y1) > 0.6:
		problem("the winding way ended at height %.1f, not %.1f" % [ember.global_position.y, y1])
		return false
	return true


## A running jump, gliding until `let_go` metres short.
func leap(to: Vector3, let_go: float = 1.0) -> bool:
	var t0 := frames
	var up := false
	var y0: float = ember.global_position.y
	while (frames - t0) * DT < 9.0 and not died:
		var d: Vector3 = flat(to)
		steer(d)
		hold("move_forward", d.length() > 0.35)
		if not up:
			# at the brink: nothing under the next stride
			var q := PhysicsRayQueryParameters3D.create(ember.global_position + d.normalized() * 0.55 + Vector3(0, 0.4, 0), ember.global_position + d.normalized() * 0.55 - Vector3(0, 0.7, 0), 1)
			if ember.is_on_floor() and ember.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				hold("jump", true)
				up = true
				t0 = frames
		else:
			if ember.is_on_floor() and frames - t0 > 8:
				break
			hold("jump", d.length() > let_go)
		await tick()
		if ember.global_position.y < minf(to.y, y0) - 2.5:
			break
	release_all()
	await wait(0.15)
	var ok: bool = flat(to).length() < 3.2 and absf(ember.global_position.y - to.y) < 1.8
	if not ok:
		print("   leap to ", to, " ended at ", ember.global_position)
	return ok


func ash_to(to: Vector3) -> bool:
	for i in 120:
		if ember._ash_cd <= 0.0 and ember._ash <= 0.0:
			break
		await tick()
	steer(flat(to))
	hold("move_forward", true)
	await tick()
	await tap("ash", 2)
	var ok: bool = await go(to, 0.6, 5.0)
	for i in 120:
		if ember._ash <= 0.0:
			break
		await tick()
	return ok


## Turns to face a spot exactly, the way a player does: shield up, leaning a little.
func aim(at: Vector3) -> void:
	# (the shield keeps the way it was raised, so she turns with it down: touches of the stick, hardly leaving the spot)
	hold("block", false)
	for i in 130:
		var d: Vector3 = flat(at)
		steer(d)
		if err(d) < 0.02 and i > 3:
			break
		hold("move_forward", err(d) > 0.02 and i % 3 == 0)
		await tick()
	release_all()
	await tick()


func use(prefix: String, at: Vector3, tol: float = 0.35) -> bool:
	if not await go(at, tol):
		return false
	for i in 40:
		await tick()
		if GameState.prompt_text.begins_with(prefix):
			await tap("interact", 2)
			await wait(0.25)
			return true
	problem("no prompt \"%s\" at %s (it reads \"%s\")" % [prefix, ember.global_position, GameState.prompt_text])
	return false


func chest(c: Chest) -> bool:
	return await use("Open the chest", c.to_global(Vector3(0, 0, 1.25)))


func opened(d: StaticBody3D, seconds: float = 3.0) -> bool:
	for i in int(seconds * 60.0):
		if f.is_open(d):
			return true
		await tick()
	problem("a door that should be open is not")
	return false


# ====================================================================== the egg

func egg() -> PhoenixEgg:
	return PhoenixEgg.out(get_tree())


## Sets the egg down so that it lies at `at`, standing at `from`'s side of it.
func lay(at: Vector3, from: Vector3, near: float = 0.42) -> bool:
	for tries in 4:
		if egg() != null:
			await call_home()
		var back: Vector3 = (from - at) * Vector3(1, 0, 1)
		if not await go(at + back.normalized() * 0.80, 0.16):
			return false
		await aim(at)
		await tap("egg")
		await wait(0.3)
		if egg() != null and Vector2(egg().global_position.x - at.x, egg().global_position.z - at.z).length() < near:
			return true
	problem("could not set the egg at %s" % at)
	return false


func call_home() -> void:
	await tap("egg", 45)
	await wait(0.2)


func hatch() -> bool:
	if egg() == null:
		problem("no egg to burn to")
		return false
	_jumped = true
	Input.action_press("egg")
	for i in 3:
		await tick()
	Input.action_release("egg")
	for i in 60:
		_jumped = true
		await tick()
		if egg() == null and not ember.hatching:
			break
	await wait(0.2)
	return true


func until(what: Callable, seconds: float, label: String) -> bool:
	for i in int(seconds * 60.0):
		if what.call():
			return true
		await tick()
	problem("waited %.0f s for %s (egg at %s)" % [seconds, label, egg().global_position if egg() else "none"])
	return false


# ====================================================================== the walk

func _walk() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	ember = main.player
	rig = main.rig
	GameState.new_game()
	GameState.time_scale = 0.0
	for id: String in ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform"]:
		GameState.items[id] = true
	GameState.max_hearts = 6
	GameState.heal_full()
	GameState.clear_all_messages()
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
	_was = ember.global_position
	_hearts = GameState.hearts
	var plan: Array = [
		["1  Threshold: burn the plug", _s_threshold], ["2  The Shaft: first pack", _s_ring], ["3  Nursery: five mothers, key 1", _s_nursery],
		["4  Forester's Room (by ash): the day-book", _s_forester], ["5  Choir: lock 1, three songs", _s_choir], ["6  Feather Walk: dropnests, glide, key 2", _s_walk],
		["7  Down the shaft, lock 2, the Root Stair", _s_down], ["8  Blind Roots: past the harks", _s_blind], ["9  Cistern", _s_cistern],
		["10 Deathwatch Court: mid-boss", _s_court], ["11 First Nest: the egg, the plate", _s_nest], ["12 Taproot: first tap", _s_tap1],
		["13 Cistern to Lamp Cell by egg, key 3", _s_cell], ["14 Back up to the Pool", _s_up], ["15 Sluice Room: lock 3, levers", _s_sluice],
		["16 Amber Hall: pack, then the egg down the stream", _s_amber], ["17 Weigh Room: nine eggs, key 4", _s_weigh], ["18 Year Room: lock 4, second tap", _s_years],
		["19 The Store (optional, by ash): ember shard", _s_store], ["20 Sluices again, and up the lift", _s_lift], ["21 High Ring: pack, shelves", _s_high],
		["22 Windgate", _s_wind], ["23 Hanging Nests, Far Perch, key 5, and home by egg", _s_hanging], ["24 Whistling Hollow: lock 5, the breathing hole", _s_whistle],
		["25 Two Nests: pit, third tap, the spring door", _s_two], ["26 Counterweight Loft", _s_loft], ["27 Crown Stair: the great door", _s_stair],
		["28 THE BROODLESS", _s_boss], ["29 Empty Nest: mural, way out", _s_empty]]
	var whole := true
	for st: Array in plan:
		stage = st[0]
		print("---- ", stage, "   (hearts ", GameState.hearts, ")")
		var t0 := frames
		var r0: float = read_s
		var h0: int = GameState.hearts
		var ok := false
		for attempt in 4:
			died = false
			ok = await (st[1] as Callable).call()
			release_all()
			if not died:
				break
			print("   she fell; trying again from ", ember.global_position)
			died = false
			await wait(1.0)
		rows.append("%s  %-52s hearts %d -> %d  %5.0f s + %3.0f s reading" % ["PASS" if ok else "FAIL", stage, h0, GameState.hearts, (frames - t0) * DT, read_s - r0])
		print(rows[-1])
		if not ok:
			whole = false
			break
	print("\n================ THE WALK ================")
	for r: String in rows:
		print(r)
	print("\n---- time in each room (bot seconds)")
	for r in room_frames:
		print("   %-12s %5.0f" % [r, int(room_frames[r]) * DT])
	var total: float = frames * DT
	print("\nbot time: %.1f min of play, plus %.1f min to read %d messages at a reader's pace = %.1f min" % [total / 60.0, read_s / 60.0, msgs, (total + read_s) / 60.0])
	print("hearts lost: %d   thrown back: %d   deaths: %d %s" % [lost, thrown, deaths.size(), str(deaths)])
	print("problems: %d" % problems.size())
	for p: String in problems:
		print("   ", p)
	print("RESULT: %s" % ("WALK COMPLETE" if whole else "WALK INCOMPLETE"))


func _s_threshold() -> bool:
	await wait(0.5)
	if not await use("Read", Vector3(-2.7, 0, -7.9)):
		return false
	await go(Vector3(0, 0, -8.4))
	await aim(Vector3(0, 0, -13))
	await tap("flare")
	await until(func() -> bool: return f.done("plug"), 4.0, "the plug to burn")
	return await path([Vector3(0, 0, -14), Vector3(0, 0, -19.6)])


func _s_ring() -> bool:
	if not await use("Read", Vector3(-2.5, 0, -18.4)):
		return false
	# the pack first (twiglings passing their coal about on the ring are in the way round it), then round the shaft
	await clear_room()
	await round_to(150.0)
	await clear_room()
	return not died


func _s_nursery() -> bool:
	if not f.done("k1"):
		await round_to(180.0)
		if not await path([Vector3(-15.5, 0, -30), Vector3(-20.4, 0, -31.2)]):
			return false
		if not await use("Read", Vector3(-21.2, 0, -33.0)):
			return false
		for i in 5:
			if not await use("Listen", f.nursery_its[i].global_position * Vector3(1, 0, 1) + Vector3(0, 0, -0.6)):
				return false
		if not await use("Turn out the third", f.nursery_its[2].global_position * Vector3(1, 0, 1) + Vector3(0, 0, -0.6)):
			return false
		if not await chest(f.chest_k1):
			return false
	return await path([Vector3(-20.5, 0, -30.6), Vector3(-15.5, 0, -30), Vector3(-11.4, 0, -30)])


func _s_forester() -> bool:
	await round_to(-114.0, 10.8)
	if not await go(Vector3(-5, 0, -41.0)):
		return false
	if not await ash_to(Vector3(-5, 0, -46.6)):
		return false
	if not await use("Read the day-book", Vector3(-6.4, 0, -51.4)):
		return false
	await use("Open the chest", Vector3(-2.7, 0, -52.2))
	if not await go(Vector3(-5, 0, -46.4)):
		return false
	return await ash_to(Vector3(-5, 0, -40.6))


func _s_choir() -> bool:
	if not f.done("l_choir"):
		await round_to(0.0)
		if not await use("Unlock", Vector3(12.6, 0, -30)):
			return false
		await opened(f.lock_choir)
	if not await path([Vector3(16.5, 0, -30), Vector3(21.0, 0, -30)]):
		return false
	await use("Read", Vector3(22.0, 0, -27.4))
	for tries in 6:
		if f.verse >= 3:
			break
		var v: int = f.verse
		if not await use("Wind", Vector3(25.4, 0, -30.4)):
			return false
		await until(func() -> bool: return not f._singing, 9.0, "the chick to finish")
		var twist: bool = v == 2 and tries > 2        # (it forgets about the mother the first time)
		for n: int in Heartwood.SONGS[v]:
			var b: Node3D = f.birds[4 - n if twist else n]
			var o: Vector3 = (Vector3(27, 0, -30) - b.global_position) * Vector3(1, 0, 1)
			if not await go(b.global_position + o.normalized() * 1.35, 0.35):
				return false
			await aim(b.global_position)
			await tap("attack", 2)
			await wait(0.5)
			if f._want.is_empty():
				break
		await fight(14.0, 20.0)
	if not f.done("choir"):
		problem("the songs were not sung")
		return false
	await opened(f.door_choir)
	return await path([Vector3(24, 0, -37.6), Vector3(24, 0, -42.5), Vector3(24, 0, -47.0)])


func _s_walk() -> bool:
	if not f.done("k2"):
		await use("Read", Vector3(26.2, 0, -48.4))
		await clear_room()
		for tries in 4:
			if not await path([Vector3(26.0, 0, -49.4), Vector3(30.0, 0, -50.8), Vector3(29.2, 0, -51.7), Vector3(22.0, 0, -51.9)]):
				return false
			if await leap(Vector3(9.6, 1.75, -51.8), 0.8):
				break
			print("   fell short of the perch at ", ember.global_position)
		if not await chest(f.chest_k2):
			return false
	if not f.done("walk_door"):
		await go(Vector3(12.6, 0, -50.0), 0.8, 8.0, true)
		if not await use("Lift the bar", Vector3(11.0, 0, -48.6)):
			return false
		await opened(f.door_walk)
	return await path([Vector3(8.4, 0, -48.2), Vector3(8, 0, -45), Vector3(8, 0, -39.0)])


func _s_down() -> bool:
	if f.here == "stairlow":
		await clear_room()
		return true
	if ember.global_position.y > -4.0:
		await go(Vector3(3.0, 0, -34.0), 1.0, 8.0, true)
		await wait(0.6)
	await until(func() -> bool: return ember.is_on_floor(), 4.0, "the landing")
	await go(Vector3(-6.0, 0, -23.0), 0.8)
	await use("Read", Vector3(-2.4, 0, -19.2))
	if not f.done("l_stair"):
		await go(Vector3(6.0, 0, -19.4), 0.8, 5.0, true)
		await clear_room()             # (two pots with hearts in them, before the stair)
		if not await use("Unlock", Vector3(0, 0, -16.6)):
			return false
		await opened(f.lock_stair)
	if not await path([Vector3(0, 0, -14.6), Vector3(0.6, 0, -12.8)]):
		return false
	if not await wind(Vector2(0, -5.5), 7.1, -66.0, 152.0, Heartwood.LOW):
		return false
	await clear_room()
	return true


func _s_blind() -> bool:
	if not await path([Vector3(-6.0, 0, -5.5), Vector3(-10.5, 0, -5.5), Vector3(-14.0, 0, -6.0)]):
		return false
	await use("Read", Vector3(-14.3, 0, -8.0))
	return await path([Vector3(-17.0, 0, -11.4), Vector3(-23.0, 0, -13.2), Vector3(-28, 0, -14.8)], true) and await path([Vector3(-28, 0, -21.0)])


func _s_cistern() -> bool:
	await clear_room()
	await path([Vector3(-28, 0, -19.0), Vector3(-28, 0, -22.0)])
	await clear_room()
	await use("Read", Vector3(-24.2, 0, -39.1)) if await _round_pool(50.0 - 90.0) else false
	await _round_pool(0.0)
	return await go(Vector3(-19.4, 0, -32.0))


func _round_pool(a: float) -> bool:
	return await round_to(a, 8.4, Vector2(-30, -32))


func _s_court() -> bool:
	if f.beetle_state == 2:
		return true
	await use("Read the warning", Vector3(-20.8, 0, -28.4))
	if not await path([Vector3(-19.4, 0, -32), Vector3(-9.6, 0, -32)]):
		return false
	await until(func() -> bool: return is_instance_valid(f.beetle) or died, 6.0, "the Deathwatch")
	var b: HeartwoodBeetle = f.beetle
	var t0 := frames
	while is_instance_valid(b) and b.hp > 0 and not died and (frames - t0) * DT < 240.0:
		var d: Vector3 = flat(b.global_position)
		var c := Vector3(0, 0, -32)
		var p: Vector3 = ember.global_position
		match b.state:
			"stuck", "flipped":
				steer(d)
				hold("block", false)
				hold("move_forward", d.length() > 2.0 or err(d) > 0.4)
				hold("attack", d.length() < 2.9 and err(d) < 0.6 and not _held.get("attack", false))
			"run":
				# out of its line
				var side: Vector3 = b._dir.cross(Vector3.UP)
				if side.dot(d) > 0.0:
					side = -side
				if (p + side * 3.0 - c).length() > 12.8 and absf(d.dot(b._dir.cross(Vector3.UP))) < 0.5:
					side = -side
				steer(side)
				hold("attack", false)
				hold("move_forward", true)
				if d.length() < 5.0 and ember._ash_cd <= 0.0 and ember._ash <= 0.0 and absf(d.dot(b._dir.cross(Vector3.UP))) < 1.8:
					await tap("ash", 2)
			"under", "knock_under":
				hold("attack", false)
				var away: Vector3 = -d
				if ((p + away.normalized() * 2.0 - c) * Vector3(1, 0, 1)).length() > 12.4:
					away = (c - p) * Vector3(1, 0, 1) + away.cross(Vector3.UP).normalized() * 4.0
				steer(away)
				hold("move_forward", true)
			_:
				# keep across the room from it, a wall at her back
				hold("attack", false)
				var spot: Vector3 = c - (b.global_position - c) * Vector3(1, 0, 1)
				spot = c + (spot - c).normalized() * 11.2 if (spot - c).length() > 0.5 else c + Vector3(-11.2, 0, 0)
				var s: Vector3 = flat(spot)
				steer(s)
				hold("move_forward", s.length() > 0.8)
		await tick()
	release_all()
	if died:
		return false
	print("   the Deathwatch: %.0f s, %d runs" % [(frames - t0) * DT, b.charges if is_instance_valid(b) else 0])
	await wait(2.0)
	return f.beetle_state == 2


func _s_nest() -> bool:
	if not GameState.has_item("egg"):
		if not await path([Vector3(0, 0, -42.0), Vector3(0, 0, -48), Vector3(0, 0, -53.0)]):
			return false
		if not await use("Open the chest", Vector3(0, 0, -58.7), 0.6):
			return false
	await use("Read", Vector3(-2.3, 0, -54.6))
	if not await lay(f.nest_plate.global_position, Vector3(-1.0, 0, -56.5)):
		return false
	return await opened(f.door_nest)


func _s_tap1() -> bool:
	if not await path([Vector3(4.5, 0, -57.5), Vector3(10, 0, -57.5), Vector3(15.0, 0, -57.5)]):
		return false
	await clear_room()
	await use("Read", Vector3(27.0, 0, -60.2))
	if not await use("Turn the tap", Vector3(29.4, 0, -57.5)):
		return false
	await call_home()
	return f.done("tap1")


func _s_cell() -> bool:
	if not f.done("lamps"):
		if not await path([Vector3(15.0, 0, -57.5), Vector3(10, 0, -57.5), Vector3(4.5, 0, -57.0), Vector3(0, 0, -52.0), Vector3(0, 0, -46.6), Vector3(-1.5, 0, -39), Vector3(-7.0, 0, -32), Vector3(-19.4, 0, -32)]):
			return false
		await _round_pool(-90.0 + 180.0)
		await clear_room()             # (what lives here bites whoever stands still by the water)
		await wait(2.0)
		if not await lay(Vector3(-30, 0, -27.4), Vector3(-30, 0, -24.0), 0.45):
			return false
		if not await until(func() -> bool: return egg() != null and egg().global_position.z < -52.5, 40.0, "the egg to float into the cell"):
			return false
		await wait(0.6)
		if not await hatch():
			return false
	await until(func() -> bool: return f.chest_k3 != null, 3.0, "the lamps")
	await go(Vector3(-30.0, 0, -57.6), 1.0, 8.0, true)
	await clear_room()
	if not await chest(f.chest_k3):
		return false
	return await path([Vector3(-24.0, 0, -58.4), Vector3(-20.5, 0, -58), Vector3(-6.0, 0, -58.0)])


func _s_up() -> bool:
	if not await path([Vector3(-1.0, 0, -53.0), Vector3(0, 0, -48), Vector3(0, 0, -39), Vector3(0, 0, -23), Vector3(0, 0, -16), Vector3(-1.0, 0, -11.0)]):
		return false
	if not await wind(Vector2(0, -5.5), 7.1, 160.0, -66.0, -9.0):
		return false
	if not await path([Vector3(0, 0, -12.8), Vector3(0, 0, -15.4), Vector3(0, 0, -19)]):
		return false
	await round_to(-90.0, 9.6)
	return true


func _s_sluice() -> bool:
	if not f.done("l_sluice"):
		if not await path([Vector3(0, 0, -41.0)]):
			return false
		if not await use("Unlock", Vector3(0, 0, -44.6)):
			return false
		await opened(f.lock_sluice)
	if not await path([Vector3(0, 0, -47.8), Vector3(0, 0, -50.4)]):
		return false
	await clear_room()
	await use("Read", Vector3(-4.2, 0, -49.3))
	# it tries the first lever, sees what it does, and works it out from there
	for i: int in [0, 0, 0, 1, 2]:
		if f.gates[0] and f.gates[1]:
			break
		await _lever(i)
	return f.gates[0] and f.gates[1]


func _lever(i: int) -> bool:
	var ok: bool = await use("Pull the %s" % ["OAK", "ASH", "ELM"][i], Vector3([-2.6, 0.0, 2.4][i], 0, -50.9), 0.3)
	await wait(0.8)
	return ok


## Over the empty channels to the west door, and back.
func _west_door(out: bool) -> bool:
	if out:
		return await go(Vector3(-2.9, 0, -55.9)) and await _over(Vector3(-6.6, 0, -56.2)) and await path([Vector3(-8.0, 0, -60.0), Vector3(-13, 0, -60.2), Vector3(-20.4, 0, -60.0)])
	return await path([Vector3(-12, 0, -60.2), Vector3(-7.8, 0, -59.8), Vector3(-6.4, 0, -56.4)]) and await _over(Vector3(-2.9, 0, -55.9))


func _over(to: Vector3) -> bool:
	for i in 3:
		if await leap(Vector3(to.x, ember.global_position.y, to.z), 1.6):
			return true
		await go(to, 0.5, 6.0, true)
		if flat(to).length() < 1.0:
			return true
	return false


func _s_amber() -> bool:
	if not await _west_door(true):
		return false
	await clear_room()
	await use("Read", Vector3(-24.3, 0, -61.4))
	if not await _west_door(false):
		return false
	if not await lay(Vector3(-4.15, 0, -54.6), Vector3(-2.0, 0, -54.6)):
		return false
	if not await _west_door(true):
		return false
	await clear_room()          # nobody stands still on a plate with something biting them
	if not await go(Vector3(-28.2, 0, -66.4), 0.3):
		return false
	if not await until(func() -> bool: return egg() != null and egg().global_position.x < -51.7, 70.0, "the egg to pass the grating"):
		return false
	await wait(0.5)
	return await hatch()


func _s_weigh() -> bool:
	if f.weighed:
		return true
	await until(func() -> bool: return f.here == "weigh", 2.0, "the weigh room")
	await go(Vector3(-51.1, 0, -57.2), 0.6, 6.0, true)
	await use("Read", Vector3(-51.1, 0, -58.4))
	for i in 6:
		if not await _put_egg(i, 1 if i < 3 else 2):
			return false
	var three: int = await _swing_beam() * 3
	for i in 9:
		if not await _put_egg(i, 1 if i == three else (2 if i == three + 1 else 0)):
			return false
	var it: int = three + await _swing_beam()
	for i in 9:
		if not await _put_egg(i, 1 if i == it else 0):
			return false
	if not await use("Let the knocker", Vector3(-59.5, 0, -53.6)):
		return false
	if not f.weighed:
		problem("the bot broke the wrong egg")
		return false
	if not await use("Lift the bar", Vector3(-50.5, 0, -61.3)):
		return false
	return await opened(f.door_weigh)


func _put_egg(i: int, want: int) -> bool:
	while f.egg_at[i] != want:
		var at: Vector3 = f.egg_its[i].global_position
		if flat(at).length() > 0.9:
			var c := Vector3(-56.9, 0, -56.6)            # (round the scale, not through it)
			if flat(at).length() > 6.0 and ember.global_position.distance_to(c) > 2.0:
				var mid: Vector3 = (ember.global_position + at) * 0.5 - c
				mid.y = 0.0
				if mid.length() < 3.4:
					await go(c + mid.normalized() * 4.2 if mid.length() > 0.3 else c + Vector3(0, 0, 4.2), 0.9, 8.0, true)
		if not await use(f.egg_its[i].prompt.left(18), Vector3(at.x, 0, at.z), 0.45):
			return false
	return true


## 0: the west pan was the lighter, 1: the east, 2: level.
func _swing_beam() -> int:
	await use("Let the beam", Vector3(-56.9, 0, -53.9))
	var d: float = f._weight(1) - f._weight(2)
	await wait(1.0)
	return 2 if absf(d) < 0.01 else (0 if d < 0.0 else 1)


func _s_years() -> bool:
	if not f.done("l_years"):
		if not await path([Vector3(-49.1, 0, -60), Vector3(-44, 0, -60), Vector3(-37.0, 0, -58.8), Vector3(-29.0, 0, -57.6)]):
			return false
		# over the stream (it is running: she wades it, or jumps)
		if not await go(Vector3(-26.0, 0, -56.4)):
			return false
		await _over(Vector3(-26.0, 0, -52.6))
		if not await use("Unlock", Vector3(-25, 0, -45.4)):
			return false
		await opened(f.lock_years)
	if not await path([Vector3(-25, 0, -45), Vector3(-25, 0, -40.0)]):
		return false
	await use("Read", Vector3(-23.0, 0, -37.8))
	for k in 3:
		if f.year_step != k:
			continue
		var r: float = (Heartwood.YEARS_ASKED[k] - 0.5) * Heartwood.YEAR_W
		if not await lay(Vector3(-26, 0, -30.5 - r), Vector3(-26, 0, -39.4)):
			return false
		await until(func() -> bool: return f.year_step == k + 1, 4.0, "the year to be taken")
		await tap("egg")
		await wait(0.3)
	await wait(2.2)
	await _round(Vector2(-26, -30.5), 180.0, 7.0)
	if not await use("Turn the tap", Vector3(-32.2, 0, -30.5)):
		return false
	await opened(f.door_years_foot)
	return await path([Vector3(-24, 0, -30.5), Vector3(-17.4, 0, -30), Vector3(-10.6, 0, -30)])


func _round(c: Vector2, a: float, r: float) -> bool:
	return await round_to(a, r, c)


func _s_store() -> bool:
	if egg() != null:
		await call_home()
	await round_to(-20.0, 10.2)
	var gate: Vector3 = f.door_store.global_position
	await path([Vector3(gate.x - 2.4, 0, gate.z)])
	if not await ash_to(Vector3(gate.x + 2.6, 0, gate.z)):       # between the bars, as smoke
		return false
	await use("Lift the bar", Vector3(21.2, 0, -31.6))
	await path([Vector3(24, 0, -31.6)])
	await use("Open the chest", Vector3(27.4, 0, -30.0))
	await opened(f.door_store)
	return await path([Vector3(21.4, 0, -33.4), Vector3(15.6, 0, -33.6), Vector3(10.6, 0, -34.2)])


func _s_lift() -> bool:
	# the sluices were left feeding the weigh room: they must be sent east now
	await _over(Vector3(8.0, 0, -37.6))
	if not await go(Vector3(7.4, 0, -38.6)):
		return false
	await use("Read", Vector3(6.9, 0, -36.6))
	await _over(Vector3(2.4, 0, -38.6))
	if not await path([Vector3(0, 0, -41.5), Vector3(0, 0, -47.8), Vector3(0, 0, -50.4)]):
		return false
	for i: int in [0, 1, 2]:
		if f.lift_ready():
			break
		if i == 1 and f.gates[2] == true:
			continue
		await _lever([0, 2, 1][i])
	if not f.lift_ready():
		problem("the sluices do not feed the lift: %s" % str(f.gates))
		return false
	await wait(2.0)
	if not await path([Vector3(0, 0, -47.8), Vector3(0, 0, -41.5), Vector3(2.4, 0, -36.6)]):
		return false
	if not await lay(Vector3(4.42, 0, -34.2), Vector3(2.0, 0, -34.2)):
		return false
	if not await until(func() -> bool: return f.bowl.position.y > Heartwood.LIFT_TOP - 0.05, 16.0, "the lift"):
		return false
	if not await hatch():
		return false
	if not await go(Vector3(7.6, 0, -37.2), 0.8, 6.0):
		return false
	return ember.global_position.y > 8.6


func _s_high() -> bool:
	await use("Read", Vector3(9.4, 0, -37.2))
	if not await use("Turn the valve", Vector3(10.2, 0, -34.7)):
		return false
	await round_to(-150.0, 11.2)
	await clear_room()
	await round_to(0.0, 11.2)
	return not died


func _s_wind() -> bool:
	if not await path([Vector3(13.6, 0, -30), Vector3(17.2, 0, -30.4)]):
		return false
	await use("Read", Vector3(17.6, 0, -31.7))
	return await _cross_wind(true)


## Over the gap and along the narrow way, in the lull between two gusts.
func _cross_wind(east: bool) -> bool:
	for tries in 6:
		if not east and ember.global_position.x < 20.0:
			return true                  # the wind had her, and the tree put her down on the far side
		if not await go(Vector3(18.6, 0, -30) if east else Vector3(34.2, 0, -30), 0.4):
			return false
		await until(func() -> bool: return fposmod(f._gust_t, Heartwood.GUST) < 0.2, 6.0, "a lull")
		if east:
			await leap(Vector3(25.0, 9, -30), 1.0)
			await go(Vector3(34.4, 0, -30), 0.6, 5.0, true)
			if ember.global_position.x > 33.4 and ember.global_position.y > 8.6:
				return await go(Vector3(37.0, 0, -30))
		else:
			await go(Vector3(24.4, 0, -30), 0.5, 5.0, true)
			await leap(Vector3(18.4, 9, -30), 1.0)
			if ember.global_position.x < 20.2 and ember.global_position.x > 14.0 and flat(Vector3(18.4, 0, -30)).length() < 1.6:
				return true
		await wait(0.8)
	problem("the windgate would not let her by")
	return false


func _s_hanging() -> bool:
	if not f.done("k5"):
		var across := false
		for tries in 4:
			across = await _hops([0, 1, 2]) and await leap(Vector3(60, 9.5, -32.6), 0.8)
			if across or died:
				break
			await wait(1.0)
		if not across:
			return false
		await clear_room()
		if not await lay(Vector3(60.4, 0, -33.6), Vector3(59.0, 0, -31.8)):
			return false
		if not await leap(f.swings_[3]["body"].global_position, 0.8):
			return false
		await use("Read the rim", Vector3(56.6, 0, -39.1), 0.5)
		if not await leap(Vector3(52, 5, -56.4), 1.0):
			return false
		if not await chest(f.chest_k5):
			return false
		await use("Look out", Vector3(50.2, 0, -56.4))
		if not await hatch():
			return false
		await tap("egg") if egg() != null else await tick()
	if not await leap(f.swings_[2]["body"].global_position, 0.8):
		return false
	if not await _hops([1, 0]):
		return false
	if not await leap(Vector3(37.2, 9, -30), 0.8):
		return false
	if not await _cross_wind(false):
		return false
	return await path([Vector3(13.6, 0, -30), Vector3(11.0, 0, -29.0)])


func _hops(list: Array) -> bool:
	for i: int in list:
		if not await leap(f.swings_[i]["body"].global_position, 0.7):
			print("   missed hanging nest %d" % i)
			return false
	return true


func _s_whistle() -> bool:
	if not f.done("l_whistle"):
		await round_to(180.0, 11.2)
		if not await use("Unlock", Vector3(-13.2, 0, -30)):
			return false
		await opened(f.lock_whistle)
	if not await path([Vector3(-16.5, 0, -30), Vector3(-20, 0, -30)]):
		return false
	await clear_room()
	await use("Read", Vector3(-24.5, 0, -36.4))
	var z: float = f.R("whistle").wall_at("n", Heartwood.PIPES[1])
	if not await lay(Vector3(Heartwood.PIPES[1], 0, z + 1.5), Vector3(Heartwood.PIPES[1], 0, z + 4.0), 9.0):
		return false
	if not await until(func() -> bool: return egg() != null and egg().global_position.z < f.R("twonests").wall_at("s", Heartwood.PIPES[1]) - 0.4, 20.0, "the tree to breathe the egg in"):
		return false
	return await hatch()


func _s_two() -> bool:
	await go(Vector3(-24.6, 0, -52.4), 0.8, 6.0, true)
	await clear_room()
	await use("Lift the bar", Vector3(-28.4, 0, -51.5))
	await use("Read", Vector3(-25.3, 0, -54.2))
	if not await lay(f.two_plate.global_position, Vector3(-20.4, 0, -53.6)):
		return false
	await opened(f.door_pit)
	if not await path([Vector3(-29.0, 0, -54.4), Vector3(-33.8, 0, -55.6)]):
		return false
	await until(func() -> bool: return ember.is_on_floor(), 3.0, "the floor of the pit")
	if not await path([Vector3(-36.6, 0, -56.8), Vector3(-40.6, 0, -56.8)]):
		return false
	if not await use("Turn the tap", Vector3(-44.2, 0, -56.8)):
		return false
	for tries in 3:
		if not await use("Wind the spring", Vector3(-43.4, 0, -58.0)):
			return false
		if not await hatch():
			return false
		await go(Vector3(-17.4, 0, -57.8), 0.6, 4.0, true)
		await go(Vector3(-12.0, 0, -58.0), 0.8, 4.0, true)
		if f.done("two"):
			return true
	problem("the spring door was too quick")
	return false


func _s_loft() -> bool:
	if not await path([Vector3(-9.0, 0, -58.0), Vector3(-4.8, 0, -59.4)]):
		return false
	await clear_room()
	await use("Read", Vector3(-1.2, 0, -57.4))
	await use("Lift the bar", Vector3(5.0, 0, -60.6))
	for tries in 3:
		if not await lay(f.pan_b.global_position, Vector3(0.4, 0, -60.6)):
			return false
		if not await path([Vector3(-0.6, 0, -63.0)]):
			return false
		if not await go(f.pan_a.global_position, 0.25):
			return false
		if not await until(func() -> bool: return f.loft_d > 8.95, 9.0, "the beam"):
			return false
		if not await hatch():
			return false
		await go(Vector3(2.0, 0, -58.6), 0.8, 4.0, true)
		if ember.global_position.y > 17.5:
			await use("Peg the beam", Vector3(3.8, 0, -58.4))
			return true
	problem("could not get off the east pan in time")
	return false


func _s_stair() -> bool:
	if not f.done("great_door"):
		if not await path([Vector3(0, 0, -57.6), Vector3(0, 0, -53.6)]):
			return false
		await clear_room()
		await use("Read", Vector3(-2.7, 0, -49.7))
		if not await use("Set the egg", Vector3(0, 0, -48.6)):
			return false
	return await opened(f.great_door)


func _s_boss() -> bool:
	if f.boss_state == 2:
		return true
	if not await path([Vector3(0, 0, -50), Vector3(0, 0, -45.6), Vector3(0, 0, -41.4)]):
		return false
	await until(func() -> bool: return f.boss_state == 1, 4.0, "the Broodless")
	var b: HeartwoodBroodless = f.boss
	var c := Vector3(0, 0, -26.5)
	var t0 := frames
	while is_instance_valid(b) and b.hp > 0 and not died and (frames - t0) * DT < 420.0:
		var p: Vector3 = ember.global_position
		var d: Vector3 = flat(b.global_position)
		var o: Vector3 = (p - c) * Vector3(1, 0, 1)
		match b.state:
			"open":
				steer(d)
				hold("block", false)
				hold("jump", false)
				hold("move_forward", d.length() > 2.9 or err(d) > 0.4)
				hold("attack", d.length() < 3.6 and err(d) < 0.7 and b.global_position.y < 18.6 and not _held.get("attack", false))
			"fed":
				release_all()
				await wait(0.5)
				if b.state == "fed":
					await hatch()
			"beat", "beat_up":
				hold("attack", false)
				steer(d)
				hold("jump", false)
				hold("block", d.length() > 5.0)
				if d.length() <= 5.0:
					steer(-d)
				hold("move_forward", true)
			"hop", "stoop", "stoop_up", "hop_up", "peck_up", "peck":
				hold("attack", false)
				hold("block", false)
				var s: Vector3 = (p - b._spot) * Vector3(1, 0, 1)
				var run: Vector3 = s if s.length() > 0.2 else Vector3(1, 0, 0)
				if (o + run.normalized() * 2.0).length() > 15.0:
					run = run.cross(Vector3.UP) if run.cross(Vector3.UP).dot(-o) > 0.0 else -run.cross(Vector3.UP)
				steer(run)
				hold("move_forward", s.length() < 5.0)
				hold("jump", false)
			_:
				hold("attack", false)
				hold("block", false)
				if b._ring_r > 0.0 and absf(b._ring_r - d.length()) < 1.7 and ember.is_on_floor():
					hold("jump", true)
				else:
					hold("jump", false)
				if nearest(3.0) != null:
					await fight_step(nearest(3.0))
				elif egg() == null and ember.is_on_floor():
					await tap("egg")
				elif egg() != null and egg().global_position.distance_to(p) < 6.6:
					# leave it lying, and be somewhere else
					var away: Vector3 = (p - egg().global_position) * Vector3(1, 0, 1)
					away = away if away.length() > 0.2 else -d
					if (o + away.normalized() * 2.0).length() > 15.2:
						away = away.cross(Vector3.UP) if away.cross(Vector3.UP).dot(-o) > 0.0 else -away.cross(Vector3.UP)
					steer(away)
					hold("move_forward", true)
				else:
					hold("move_forward", false)
		await tick()
	release_all()
	if died:
		return false
	print("   the Broodless: %.0f s, %d hatchings, %d times spat out" % [(frames - t0) * DT, b.hatchings if is_instance_valid(b) else 0, b.spat if is_instance_valid(b) else 0])
	await wait(2.0)
	return f.boss_state == 2


func _s_empty() -> bool:
	if not await path([Vector3(6.0, 0, -24.5), Vector3(0, 0, -11.4), Vector3(0, 0, -7), Vector3(0, 0, -2)]):
		return false
	if not await use("Take the medallion", Vector3(0, 0, -0.2), 0.4):
		return false
	await wait(0.6)
	if not Medal.has("heartwood"):
		problem("the medallion is not hers")
	if not await path([Vector3(1.8, 0, 0.6), Vector3(1.6, 0, 3.4)]):
		return false
	if not await use("Look at the mural", Vector3(0, 0, 4.2)):
		return false
	if not await go(Vector3(4.6, 0, 2.0)):
		return false
	for i in 30:
		await tick()
		if GameState.prompt_text.begins_with("Climb down"):
			break
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	_jumped = true
	for i in 200:
		await get_tree().physics_frame
		if main.area_name == "nestwood":
			break
	return main.area_name == "nestwood" and GameState.flag("heartwood_done")
