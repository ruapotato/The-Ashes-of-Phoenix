extends Node
## Plays the Burnt Keep the way a person does: ONE continuous run, real input actions only, no teleporting
## and no healing by the test. The bot steers the camera and holds "forward", jumps, glides, shields, swings,
## throws bolts, goes to ash, sets the egg down and burns up to it, mends things and lets them go, and presses "interact" when a prompt shows.
##
##   ./godot --headless --fixed-fps 60 --path . res://tools/walk_burntkeep.tscn -- play

const DT := 1.0 / 60.0
const ElitePlay := preload("res://tools/elite_play.gd")
const FoePlay := preload("res://tools/foe_play.gd")
const READ_FRAMES := 24

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: BurntKeep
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
var _counted := ""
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
	print("      state: grab %s %.2f, wedged %.2f, floor %s, vel %s, jump held %s, prompt %s" % [ember._grab_mode, ember._grab_t, ember._wedged, ember.is_on_floor(), ember.velocity, Input.is_action_pressed("jump"), GameState.prompt_text])


## One physics frame. Messages are read (at a reader's pace, on paper) and dismissed with "interact".
func tick() -> void:
	# the camera has gone to look at something a riddle has opened: she stands still until it is back (the bot's clocks
	# do not run meanwhile: nobody is stuck while watching)
	while Reveal.busy > 0 and GameState.message_text == "":
		release_all()
		await get_tree().physics_frame
	# caught by an edge after a knock: anybody would climb up
	if ember._grab_mode == "hang" and ember._grab_t > 0.35:
		Input.action_release("jump")
		await get_tree().physics_frame
		Input.action_press("jump")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("jump")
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
			if t != _counted:          # (a press that comes too soon after the last one is lost: do not read it twice)
				_counted = t
				msgs += 1
				read_s += t.length() / 17.0
			print("   msg: %4d  %s" % [t.length(), t.replace("\n", " ").left(110)])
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
		if is_instance_valid(e) and not (e as Node).is_queued_for_deletion() and not (e as Node).get_meta("held", false) and not e is BurntKeepQuartermaster and not e is BurntKeepCaptain and not e is BurntKeepHusk and not _left.has(e.get_instance_id()) and not FoePlay.leave_be(e, ember):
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
				var away: Vector3 = Vector3(f.R(f.here).c.x, 0, f.R(f.here).c.z) - ember.global_position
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
	elif t is FoeGloam:
		# a shadow: a burst of fire drags it up, and then it can be cut
		if (t as FoeGloam).state != "up" and dist < 3.4 and ember._flare_cd <= 0.0 and ember.is_on_floor():
			release_all()
			await tap("flare", 32)
			return
		fwd = dist > 1.4 or err(d) > 0.3
		atk = dist < 2.1 and err(d) < 0.7
	elif t is FoeDoorman:
		# keep in front of him till he lets the door fall, then go round to where he is bent over it
		var st: String = (t as FoeDoorman).state
		if st in ["lift", "fall", "raise"] and st != "heave" and dist < 3.6:
			steer(-d + d.cross(Vector3.UP) * 0.8)
		else:
			var back: Vector3 = t.global_position - t.global_basis.z * 1.5
			steer(flat(back) if (ember.global_position - t.global_position).normalized().dot(t.global_basis.z) > 0.2 and dist < 4.0 else d)
			atk = dist < 2.2 and err(d) < 1.2
	elif t is FoeHuffer:
		block = up > 1.0 and dist < 7.0
		# it hangs in the air, out over a drop as likely as not: nobody walks off a gallery after it
		fwd = dist > 1.5 and _floor_ahead(d)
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
	hold("move_forward", fwd)
	hold("block", block)
	for a: String in ElitePlay.TOOLS:
		hold(a, tools.get(a, false))
	hold("attack", atk and not _held.get("attack", false))


## Whether there is floor a step ahead of her that way (not a drop of more than a couple of metres).
func _floor_ahead(way: Vector3) -> bool:
	way.y = 0.0
	if way.length() < 0.01:
		return true
	var p: Vector3 = ember.global_position + way.normalized() * 0.9
	var hit: Dictionary = ember.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.8, 0), p - Vector3(0, 2.0, 0), 1, [ember.get_rid()]))
	return not hit.is_empty()


func fight(r: float, seconds: float = 40.0) -> void:
	var t0 := frames
	var cur: int = 0
	var since := frames
	while (frames - t0) * DT < seconds and not died:
		var t: Node3D = nearest(r)
		if t == null:
			break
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


## Up a winding stair about c, at radius r, from angle a0 to a1 (degrees).
func wind(c: Vector3, r: float, a0: float, a1: float, y1: float) -> bool:
	if not await go(Vector3(c.x + cos(deg_to_rad(a0)) * r, 0, c.z + sin(deg_to_rad(a0)) * r), 0.6):
		return false
	var sgn: float = signf(a1 - a0)
	for i in 1200:
		var p: Vector3 = ember.global_position
		var a: float = atan2(p.z - c.z, p.x - c.x)
		if absf(angle_difference(a, deg_to_rad(a1))) < 0.10:
			break
		var b: float = a + sgn * 0.26
		steer(Vector3(c.x + cos(b) * r - p.x, 0, c.z + sin(b) * r - p.z))
		hold("move_forward", true)
		await tick()
		if died:
			return false
	release_all()
	await wait(0.1)
	if absf(ember.global_position.y - y1) > 0.7:
		problem("the stair ended at height %.1f, not %.1f" % [ember.global_position.y, y1])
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


## Looks at a broken thing, sees its ghost (or, if it is whole, means to let it go), and presses the button.
func mend(b: Broken, want: bool = true, settle: bool = true) -> bool:
	for tries in 6:
		if b.on == want and not b.busy:
			return true
		for i in 60:
			if not b.busy:
				break
			await tick()
		for i in 26:
			var at: Vector3 = b.to_global(b.centre) - ember.global_position - Vector3(0, 1.35, 0)
			rig.yaw = atan2(-at.x, -at.z)
			rig.pitch = clampf(atan2(at.y, Vector2(at.x, at.z).length()) * 0.8, -1.1, 0.45)
			await tick()
		if ember.broken_ahead() == b:
			await tap("rekindle")
			if settle:
				await wait(1.05)
			rig.pitch = -0.2
			if b.on == want:
				return true
		else:
			await wait(0.3)
	rig.pitch = -0.2
	problem("could not %s %s from here (she is looking at %s)" % ["mend" if want else "let go of", b.id, ember.broken_ahead().id if ember.broken_ahead() else "nothing"])
	return false


## Runs off an edge, down into whatever is below, steering for a spot.
func drop(to: Vector3, y: float) -> bool:
	for i in 420:
		if died:
			return false
		var d: Vector3 = flat(to)
		steer(d)
		hold("move_forward", d.length() > 0.4)
		if ember.global_position.y < y + 0.6 and ember.is_on_floor():
			break
		_jumped = true
		await tick()
	release_all()
	await wait(0.3)
	if ember.global_position.y > y + 1.2:
		problem("the drop ended at %s" % ember.global_position)
		return false
	return true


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
	for id: String in ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg"]:
		GameState.items[id] = true
	GameState.max_hearts = 7
	GameState.heal_full()
	GameState.clear_all_messages()
	main.area.queue_free()
	main.area = null
	await get_tree().process_frame
	await get_tree().process_frame
	f = BurntKeep.new()
	f.name = "Area"
	main.area = f
	main.area_name = "keep"
	main.add_child(f)
	main._apply_mood("dungeon")
	var sp: Array = f.spawn_for("")
	ember.global_position = sp[0]
	ember.rotation.y = sp[1]
	_was = ember.global_position
	_hearts = GameState.hearts
	var plan: Array = [
		["1  Gatehouse: through the bars", _s_gatehouse], ["2  Inner Ward: first pack, the great door", _s_ward], ["3  Guardroom: soot shadows, key 1", _s_guard],
		["4  Kitchen, Bakehouse: slate, shard", _s_kitchen], ["5  Down the dumb waiter; the Undercroft", _s_under], ["5b Lock 1, the Barrel Run, the Root Cellar", _s_run],
		["6  Gaol: plate and bars, key 2", _s_gaol], ["6b The Dig, the Cinder Pit", _s_dig], ["7  Drill Cellar: lock 2, THE QUARTERMASTER", _s_drill], ["8  Strongroom: REKINDLE", _s_strong], ["9  The weight, the Powder Store", _s_powder],
		["10 Cold Cell: key 3, and round to the stair", _s_cold], ["11 Ward: second pack, both halves of the stair", _s_stair], ["12 Armoury: two sentries", _s_armoury],
		["13 Captain's Room: daybook, damper", _s_solar], ["14 Chapel window, herald's frame: ARMS", _s_arms], ["15 The bridge, lock 3, Portrait Gallery", _s_gallery],
		["16 Minstrels' Gallery: chandelier, key 4", _s_minstrels], ["17 Red Hall: seven chairs: WORD", _s_hall], ["18 The hearth, the flue (twice)", _s_flue],
		["19 Beacon: the watch-hand", _s_beacon], ["20 The Bell Stair, the Belfry, lock 4", _s_bellstair], ["21 The Leads, the Round", _s_round],
		["22 Down for key 5; up the Weight Shaft", _s_key5], ["23 Clock Room: lock 5, the time", _s_clock], ["24 Belfry: HOUR", _s_hour],
		["25 The great door", _s_door], ["26 THE CAPTAIN OF THE GATE", _s_boss], ["27 The Gate: mural, way out", _s_gate]]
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
		rows.append("%s  %-50s hearts %d -> %d  %5.0f s + %3.0f s reading" % ["PASS" if ok else "FAIL", stage, h0, GameState.hearts, (frames - t0) * DT, read_s - r0])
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


func _s_gatehouse() -> bool:
	await wait(0.4)
	if not await use("Read", Vector3(-3.0, 0, -7.4)):
		return false
	if not await go(Vector3(0, 0, -10.6)):
		return false
	if not await ash_to(Vector3(0, 0, -17.6)):
		return false
	if not await use("Wind up", Vector3(3.0, 0, -20.4)):
		return false
	return true


func _s_ward() -> bool:
	await go(Vector3(0, 0, -22.0), 0.8, 10.0, true)
	await clear_room()
	if not await path([Vector3(5.0, 0, -33.0), Vector3(1.4, 0, -39.0)]):
		return false
	return await use("Read the orders", Vector3(0, 0, -41.0))


func _s_guard() -> bool:
	if not f.done("k1"):
		if not await path([Vector3(3.4, 0, -36.4), Vector3(4.6, 0, -29.0), Vector3(-3.4, 0, -28.2), Vector3(-10.4, 0, -30.0), Vector3(-15.5, 0, -30.0), Vector3(-20.0, 0, -30.0)]):
			return false
		await clear_room()
		if not await use("Read the watch-rota", Vector3(-22.0, 0, -36.5)):
			return false
		if not await use("Read the sergeant", Vector3(-39.6, 0, -27.0)):
			return false
		if not f.done("shadows"):
			# take what is wrong, follow it to its shadow, and so on until her hands are empty and the shelf is right
			for n in 12:
				if f.done("shadows"):
					break
				var i := 0
				if f.hand != "":
					i = BurntKeepWard.THINGS.find(f.hand)
				else:
					while f.things[i] == BurntKeepWard.THINGS[i]:
						i += 1
				var at: Vector3 = f.thing_its[i].global_position
				if not await use("", Vector3(at.x, 0, at.z + 0.05), 0.25):
					return false
		await wait(1.0)
		if not await go(Vector3(-34.9, 0, -31.0)):
			return false
		if not await chest(f.chest_k1):
			return false
	return await path([Vector3(-21.0, 0, -30.0), Vector3(-15.5, 0, -30.0), Vector3(-10.4, 0, -30.0)])


func _s_kitchen() -> bool:
	if not await path([Vector3(-3.4, 0, -28.2), Vector3(4.6, 0, -29.0), Vector3(11.4, 0, -30.0)]):
		return false
	if not await path([Vector3(16.0, 0, -30.0), Vector3(20.0, 0, -30.0)]):
		return false
	await clear_room()
	if not await use("Read the cook's notice", Vector3(28.2, 0, -32.2)):
		return false
	if not await path([Vector3(31.0, 0, -39.9), Vector3(31.0, 0, -44.0), Vector3(31.0, 0, -47.5)]):
		return false
	if not await use("Read the cook's slate", Vector3(28.2, 0, -50.0)):
		return false
	if not GameState.has_item("keep_shard"):
		for n in f.R("bake").node.get_children():
			if n is Chest and not (n as Chest).taken:
				await chest(n as Chest)
	return await path([Vector3(31.0, 0, -47.5), Vector3(31.0, 0, -44.0), Vector3(31.0, 0, -40.5)])


func _s_under() -> bool:
	if f.here != "under" and not f.done("under"):
		var at := Vector3(BurntKeepCellars.DUMB.x, 0, BurntKeepCellars.DUMB.y)
		if not await go(Vector3(at.x, 0, at.z + 2.4)):
			return false
		if not await lay(at, at + Vector3(0, 0, 2.0), 0.45):
			return false
		if not await use("Wind the dumb", f.dumb_it.global_position + Vector3(0, 0, 0.3)):
			return false
		if not await until(func() -> bool: return egg() != null and egg().global_position.y < -10.4, 9.0, "the dumb waiter to go down"):
			return false
		if not await hatch():
			return false
	await clear_room()
	if not await use("Read the cellarer", Vector3(27.4, 0, -32.6)):
		return false
	if not f.done("under"):
		if not await go(Vector3(32.6, 0, -39.7), 0.3):
			return false
		if not await up_step(Vector3(35.6, LOW_ + 1.05, -39.8)) or not await up_step(Vector3(38.0, LOW_ + 2.1, -40.0)) or not await up_step(Vector3(40.6, LOW_ + 3.1, -39.5)):
			return false
		if not await use("Turn the cellar crank", Vector3(41.4, 0, -39.7)):
			return false
		await drop(Vector3(34.0, 0, -32.4), LOW_)
	if not f.done("trap"):
		await go(Vector3(27.0, 0, -28.4), 0.6)
		if not await use("Draw the bolts", Vector3(21.8, 0, -22.6)):
			return false
	return await path([Vector3(27.0, 0, -28.4), Vector3(31.0, 0, -33.8), Vector3(36.0, 0, -32.6)])


func _s_run() -> bool:
	if ember.global_position.x < 47.0:
		if not f.done("l_kitchen"):
			if not await use("Unlock", Vector3(44.6, 0, -32.2)):
				return false
			await opened(f.lock_kitchen)
		if not await path([Vector3(46.6, 0, -32.2), Vector3(49.4, 0, -32.6)]):
			return false
	if ember.global_position.z > -38.5:
		await use("Read the board", Vector3(50.0, 0, -35.7), 0.6)
		for tries in 4:
			if not await go(Vector3(51.0, 0, BurntKeepHalls.LANE_Z), 0.4):
				return false
			# along the gangway, and over whatever comes down it
			for i in 900:
				if ember.global_position.x > 65.2 or died or (i > 60 and ember.global_position.x < 50.4):
					break
				steer(Vector3(66.0 - ember.global_position.x, 0, BurntKeepHalls.LANE_Z - ember.global_position.z))
				hold("move_forward", true)
				var near := 99.0
				for b: Dictionary in f._rolls:
					var off: float = float(b["x"]) - ember.global_position.x
					if off > -0.4 and off < near:
						near = off
				hold("jump", near < 3.7)
				await tick()
			release_all()
			await wait(0.2)
			# (the next barrel may still catch her at the far end and throw her back: then it is the gangway again)
			if ember.global_position.x > 64.6 and await go(Vector3(66.0, 0, -36.4), 0.4, 22.0, true):
				break
			print("   off the gangway, or never on it: she is at ", ember.global_position)
		if ember.global_position.x < 64.6:
			problem("could not get up the barrel run")
			return false
		if not await path([Vector3(66.0, 0, -36.4), Vector3(66.0, 0, -38.87), Vector3(66.0, 0, -43.22), Vector3(66.0, 0, -48.4)]):
			return false
	await clear_room()
	return await path([Vector3(62.0, 0, -54.0), Vector3(53.3, 0, -52.6), Vector3(48.08, 0, -52.6), Vector3(42.0, 0, -52.6), Vector3(34.0, 0, -54.0)])


func _s_dig() -> bool:
	if ember.global_position.z > -79.0:
		if not await path([Vector3(37.0, 0, -74.7), Vector3(37.0, 0, -77.0), Vector3(37.0, 0, -80.0)]):
			return false
	for tries in 4:
		if ember.global_position.x < 31.7:
			break
		await fight(9.0, 12.0)
		if not await go(Vector3(38.0, 0, -81.6), 0.4):
			return false
		var good := true
		for at: Vector3 in [Vector3(38.6, LOW_, -83.7), Vector3(35.2, LOW_ + 0.5, -84.6), Vector3(37.6, LOW_ + 0.9, -86.7), Vector3(34.5, LOW_ + 0.35, -88.0), Vector3(30.7, LOW_, -87.4)]:
			if not await leap(at, 1.0) or ember.global_position.y < LOW_ - 1.0:
				good = false
				break
		if good:
			break
		print("   off the planks: she is at ", ember.global_position)
		await wait(0.4)
		if ember.global_position.y < LOW_ - 1.0:
			await go(Vector3(38.6, 0, -82.9), 0.6, 8.0, true)
			for at: Vector3 in [Vector3(41.0, LOW_ - 3.35, -83.0), Vector3(40.8, LOW_ - 2.15, -84.9), Vector3(40.6, LOW_ - 0.95, -86.8)]:
				await up_step(at)
			await go(Vector3(43.0, 0, -86.8), 0.6, 4.0, true)
			await go(Vector3(41.0, 0, -80.6), 0.6, 8.0, true)
	if ember.global_position.x > 31.7:
		problem("could not cross the dig")
		return false
	if not await path([Vector3(25.98, 0, -87.4), Vector3(18.0, 0, -87.4)]):
		return false
	await clear_room()
	return await path([Vector3(4.6, 0, -86.4), Vector3(0.2, 0, -81.0)])


const LOW_ := -11.0
const UP_ := 9.0
const TOP_ := 18.0


## A jump up onto something about a metre higher.
func up_step(to: Vector3) -> bool:
	for tries in 4:
		var t0 := frames
		while (frames - t0) * DT < 4.0:
			var d: Vector3 = flat(to)
			steer(d)
			hold("move_forward", true)
			var q := PhysicsRayQueryParameters3D.create(ember.global_position + Vector3(0, 0.5, 0), ember.global_position + Vector3(0, 0.5, 0) + d.normalized() * 0.75, 1)
			if ember.is_on_floor():
				hold("jump", not ember.get_world_3d().direct_space_state.intersect_ray(q).is_empty())
				if d.length() < 0.5 and absf(ember.global_position.y - to.y) < 0.3:
					release_all()
					return true
			await tick()
		release_all()
		await go(Vector3(32.6, 0, -39.7), 0.4, 5.0, true)
	problem("could not climb to %s" % to)
	return false


func _s_gaol() -> bool:
	await clear_room()
	if not f.done("gaol"):
		if not await use("Read", Vector3(27.7, 0, -65.1)):
			return false
		if not await go(Vector3(21.8, 0, -67.1)):
			return false
		if not await ash_to(Vector3(21.8, 0, -72.3)):
			return false
		if not await go(f.gaol_plate.global_position, 0.3):
			return false
		if not await until(func() -> bool: return f.done("gaol"), 3.0, "the plate"):
			return false
		if not await go(Vector3(21.8, 0, -69.7)):
			return false
		if not await ash_to(Vector3(21.8, 0, -66.3)):
			return false
	if not f.done("k2"):
		if not await path([Vector3(33.0, 0, -65.4), Vector3(36.8, 0, -66.4), Vector3(36.8, 0, -70.1)]):
			return false
		if not await ash_to(Vector3(37.0, 0, -72.7)):
			return false
		if not await chest(f.chest_k2):
			return false
	return true


func _s_drill() -> bool:
	if f.done("quarter"):
		return true
	if not f.done("l_drill"):
		if not await use("Unlock", Vector3(0.0, 0, -80.0)):
			return false
		await opened(f.lock_drill)
	if not await path([Vector3(0.0, 0, -75.49), Vector3(0.6, 0, -67.6)]):
		return false
	await until(func() -> bool: return f.quarter_state == 1, 4.0, "the Quartermaster")
	var q: BurntKeepQuartermaster = f.quarter
	var t0 := frames
	while is_instance_valid(q) and q.hp > 0 and not died and (frames - t0) * DT < 240.0:
		var d: Vector3 = flat(q.global_position)
		steer(d)
		if q.state == "bare":
			hold("block", false)
			hold("jump", false)
			hold("move_forward", d.length() > 1.5)
			hold("attack", d.length() < 2.4 and err(d) < 0.7 and not _held.get("attack", false))
		else:
			hold("attack", false)
			var ring: bool = q._ring_r > 0.0 and absf(q._ring_r - d.length()) < 1.6 and ember.is_on_floor()
			hold("jump", ring)
			hold("block", not ring and err(d) < (0.75 if ember.guarding else 0.3))
			# stay a few paces off, facing it
			if d.length() < 4.0 and q.state != "throw":
				steer(-d)
				hold("block", false)
			hold("move_forward", d.length() < 4.0 or err(d) > 0.15)
		await tick()
	release_all()
	if died:
		return false
	print("   the Quartermaster: %.0f s, %d volleys" % [(frames - t0) * DT, q.volleys if is_instance_valid(q) else 0])
	await wait(1.5)
	return f.done("quarter")


func _s_strong() -> bool:
	if not await path([Vector3(0, 0, -45.0), Vector3(0, 0, -40.0), Vector3(0, 0, -36.0)]):
		return false
	if not GameState.has_item("rekindle"):
		if not await use("Read the shelf", Vector3(5.0, 0, -33.2)):
			return false
		if not await chest(f.chest_rekindle):
			return false
	if not await go(Vector3(-3.0, 0, -31.0)):
		return false
	return await mend(f.b_vault)


func _s_powder() -> bool:
	if not await path([Vector3(0, 0, -36.4), Vector3(0, 0, -40.0), Vector3(0, 0, -44.0), Vector3(-7.4, 0, -53.0)]):
		return false
	if not await mend(f.b_weight):
		return false
	await opened(f.drill_w)
	if not await path([Vector3(-12.5, 0, -57.0), Vector3(-17.14, 0, -57.0), Vector3(-19.8, 0, -57.0)]):
		return false
	await clear_room()
	await use("Read", Vector3(-22.8, 0, -53.8))
	if not await go(Vector3(-26.0, 0, -60.0)):
		return false
	if not await mend(f.b_screen):
		return false
	return await path([Vector3(-30.6, 0, -61.0), Vector3(-31.0, 0, -50.5), Vector3(-31.0, 0, -45.85), Vector3(-31.0, 0, -42.3)])


func _s_cold() -> bool:
	if not f.done("k3"):
		if not await use("Look at the cage", Vector3(-30.8, 0, -35.7)):
			return false
		if not await chest(f.chest_k3):
			return false
	await wait(0.5)
	await go(Vector3(-29.6, 0, -34.3), 0.6, 8.0, true)
	await clear_room()
	# (a fight may have taken her back inside the burst cage: there is one way out of it, and it is not through the bars)
	if Vector2(ember.global_position.x + 32.6, ember.global_position.z + 32.1).length() < 2.7:
		await go(Vector3(-31.7, 0, -33.3), 0.5, 6.0, true)
		await go(Vector3(-30.3, 0, -35.1), 0.6, 6.0, true)
	if not await use("Lift the bar", Vector3(-23.0, 0, -28.4)):
		return false
	await opened(f.door_deep)
	if not await path([Vector3(-21.8, 0, -30.8), Vector3(-15.5, 0, -31.0), Vector3(-10.4, 0, -30.6), Vector3(-10.2, 0, -25.5)]):
		return false
	if not await go(Vector3(4.6, 0, -25.5), 0.5):
		return false
	return ember.global_position.y > -0.3


func _s_stair() -> bool:
	await clear_room()
	if not await path([Vector3(5.6, 0, -23.8), Vector3(2.4, 0, -20.4)]):
		return false
	if not await mend(f.b_stair1):
		return false
	if not await wind(Vector3(0, 0, -30), 7.9, 77.0, 2.0, 4.5):
		return false
	if not await mend(f.b_stair2):
		return false
	if not await wind(Vector3(0, 0, -30), 7.9, -6.0, -62.0, UP_):
		return false
	return await path([Vector3(5.6, 0, -40.4), Vector3(10.0, 0, -35.6), Vector3(11.2, 0, -31.0)])


func _s_armoury() -> bool:
	await use("Look down", Vector3(4.6, 0, -40.8))
	if not await path([Vector3(10.0, 0, -35.6), Vector3(11.4, 0, -30.0), Vector3(15.0, 0, -30.0), Vector3(20.0, 0, -30.0)]):
		return false
	await clear_room()
	if not await use("Read", Vector3(28.5, 0, -38.3)):
		return false
	if not await go(Vector3(25.4, 0, -34.0)):
		return false
	if not await mend(f.b_suit):
		return false
	if not await lay(f.egg_plate_.global_position, Vector3(35.0, 0, -36.9), 0.7):
		return false
	await opened(f.door_solar)
	return await path([Vector3(31.6, 0, -34.0), Vector3(31.0, 0, -41.1), Vector3(31.0, 0, -43.75), Vector3(31.0, 0, -47.0)])


func _s_solar() -> bool:
	if not await use("Wedge", Vector3(33.8, 0, -47.6)):
		return false
	if not await use("Read the captain's daybook", Vector3(29.6, 0, -54.1)):
		return false
	if not await use("Pull the damper", Vector3(36.1, 0, -51.5)):
		return false
	for n in f.R("solar").node.get_children():
		if n is Chest and not (n as Chest).taken:
			await chest(n as Chest)
	await call_home()
	return await path([Vector3(31.0, 0, -51.5), Vector3(31.0, 0, -47.0), Vector3(31.0, 0, -43.75), Vector3(31.0, 0, -40.3)])


func _s_arms() -> bool:
	if not await use("Read the herald", Vector3(28.0, 0, -21.3)):
		return false
	await use("Look at the burnt banner", f.banner_it.global_position, 0.5)
	if not await path([Vector3(20.0, 0, -29.4), Vector3(15.0, 0, -30.0), Vector3(11.4, 0, -29.6), Vector3(9.0, 0, -22.4), Vector3(0.6, 0, -18.6), Vector3(0, 0, -15.0), Vector3(0, 0, -11.4)]):
		return false
	await clear_room()
	if not await go(Vector3(0, 0, -1.5)):
		return false
	if not await mend(f.b_window):
		return false
	if not await use("Read the plate", Vector3(-2.6, 0, 5.8)):
		return false
	await use("Look at the little birds", Vector3(0.0, 0, 5.0))
	if not await path([Vector3(0, 0, -11.0), Vector3(0, 0, -15.0), Vector3(0.6, 0, -18.6), Vector3(9.0, 0, -22.4), Vector3(11.4, 0, -29.6), Vector3(15.0, 0, -30.0), Vector3(20.0, 0, -29.4), Vector3(31.0, 0, -23.1)]):
		return false
	if not await mend(f.b_frame):
		return false
	for n in 8:
		if f.done("arms"):
			break
		var now: Array = f.quarters.map(func(q: int) -> String: return BurntKeepUpper.CHARGES[q])
		var k: int = changes(now, BurntKeepUpper.RIGHT_ARMS)[0]
		var at: Vector3 = f.crank_its[k].global_position
		if not await use("Swap the two", Vector3(at.x, 0, at.z), 0.25):
			return false
		await wait(0.5)
	return f.done("arms")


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


func _s_gallery() -> bool:
	if not await path([Vector3(20.0, 0, -29.4), Vector3(15.0, 0, -30.0), Vector3(11.2, 0, -30.0)]):
		return false
	if not await mend(f.b_bridge):
		return false
	if not await path([Vector3(9.0, 0, -30.0), Vector3(-9.0, 0, -30.0), Vector3(-11.6, 0, -30.0)]):
		return false
	if not f.done("l_gallery"):
		if not await use("Unlock", Vector3(-12.6, 0, -30.0)):
			return false
		await opened(f.lock_gallery)
	if not await path([Vector3(-15.5, 0, -30.0), Vector3(-19.4, 0, -30.0)]):
		return false
	await clear_room()
	for i in 3:
		var p: Vector3 = f.b_ports[i].to_global(Vector3(0, 0, 4.2))
		if not await go(p, 0.5):
			return false
		if not await mend(f.b_ports[i]):
			return false
		if not await use("Look at the portrait", f.port_its[i].global_position):
			return false
	await use("Look at the empty frame", Vector3(-40.4, 0, -37.1), 0.6)
	return await path([Vector3(-32.6, 0, -36.5), Vector3(-32.0, 0, -40.5), Vector3(-32.0, 0, -42.72), Vector3(-32.0, 0, -46.1)])


func _s_minstrels() -> bool:
	await clear_room()
	if f.done("k4"):
		return true
	await use("Read the notice", Vector3(-27.3, 0, -47.1), 0.5)
	for tries in 4:
		if ember.global_position.y < UP_ - 1.0:
			return true           # she is down in the hall: the next stage starts from there, and this one again after it
		if not await go(Vector3(-36.0, 0, -51.3), 0.35):
			return false
		if not await mend(f.b_chand):
			return false
		if not await leap(Vector3(-36.0, UP_ - 0.3, -58.5), 1.2):
			continue
		if not await leap(Vector3(-36.0, UP_, -65.1), 0.8):
			continue
		return await chest(f.chest_k4)
	problem("the chandelier")
	return false


func _s_hall() -> bool:
	if ember.global_position.y > 5.0:
		if not await drop(Vector3(-35.4, 0, -59.9), 0.0):
			return false
	await clear_room()
	if not await use("Read the seating", Vector3(-28.6, 0, -66.0)):
		return false
	if not f.done("word"):
		if not await path([Vector3(-28.4, 0, -69.3)]):
			return false
		var c: Vector3 = f.b_chairs[BurntKeepWard.CHAIR_RIGHT].global_position
		if not await go(Vector3(c.x + 1.0, 0, c.z + 0.75), 0.35):
			return false
		if not await mend(f.b_chairs[BurntKeepWard.CHAIR_RIGHT]):
			return false
		if not await use("Sit down", Vector3(c.x + 0.3, 0, c.z + 0.75), 0.4):
			return false
	if not await path([Vector3(-27.6, 0, -69.3), Vector3(-29.6, 0, -62.6), Vector3(-32.0, 0, -55.5), Vector3(-32.0, 0, -46.9)]):
		return false
	if not await mend(f.b_lintel):
		return false
	return await path([Vector3(-32.0, 0, -43.5), Vector3(-32.0, 0, -40.5), Vector3(-21.0, 0, -30.4), Vector3(-15.5, 0, -30.0), Vector3(-10.4, 0, -30.0)])


func _to_kitchen() -> bool:
	return await path([Vector3(-3.4, 0, -28.2), Vector3(4.6, 0, -29.0), Vector3(11.4, 0, -30.0), Vector3(16.0, 0, -30.0), Vector3(20.0, 0, -31.4), Vector3(27.6, 0, -31.6), Vector3(35.2, 0, -31.6), Vector3(39.4, 0, -30.0)])


func _ride(up_to: String) -> bool:
	await wait(0.2)
	steer(Vector3(1, 0, 0))
	for i in 100:
		if ember._ash_cd <= 0.0:
			break
		await tick()
	hold("move_forward", true)
	await tick()
	await tap("ash", 2)
	for i in 60:
		await tick()
		if f.riding:
			break
	release_all()
	if not f.riding:
		problem("the chimney would not take her")
		return false
	for i in 420:
		await tick()
		if not f.riding and ember._ash <= 0.0:
			break
	await wait(0.6)
	if f.here != up_to:
		problem("the chimney let her out in %s, not %s" % [f.here, up_to])
		return false
	return true


func _s_flue() -> bool:
	if not await _to_kitchen():
		return false
	if not f.done("hearth"):
		await aim(Vector3(42.3, 0, -30.0))
		await tap("flare")
		if not await until(func() -> bool: return f.done("hearth"), 4.0, "the hearth to light"):
			return false
		await wait(0.5)
	if not await _ride("armoury"):
		return false
	await clear_room()
	if not await go(Vector3(34.0, 0, -30.4)):
		return false
	if not await mend(f.b_flue):
		return false
	# down again the quick way: over the edge of the wall-walk into the ward
	if not await path([Vector3(20.0, 0, -29.4), Vector3(15.0, 0, -30.0), Vector3(11.0, 0, -30.0)]):
		return false
	if not await drop(Vector3(3.6, 0, -30.0), 0.0):
		return false
	if not await path([Vector3(4.6, 0, -29.0), Vector3(11.4, 0, -30.0), Vector3(16.0, 0, -30.0), Vector3(20.0, 0, -31.4), Vector3(27.6, 0, -31.6), Vector3(35.2, 0, -31.6), Vector3(39.4, 0, -30.0)]):
		return false
	return await _ride("beacon")


func _s_beacon() -> bool:
	if not await use("Read", Vector3(30.4, 0, -27.8)):
		return false
	if not await chest(f.chest_hand):
		return false
	if not await go(Vector3(33.6, 0, -31.6)):
		return false
	await aim(Vector3(34.6, 0, -36.6))
	await tap("flare")
	await until(func() -> bool: return f.done("beacon"), 3.0, "the beacon")
	if not await path([Vector3(26.0, 0, -30.0), Vector3(19.78, 0, -30.0), Vector3(14.0, 0, -30.0)]):
		return false
	return await drop(Vector3(10.1, 0, -28.6), UP_)


func _s_bellstair() -> bool:
	if ember.global_position.y < 5.0:
		if not await _climb_ward():
			return false
	if not await path([Vector3(11.2, 0, -27.0), Vector3(9.0, 0, -22.4), Vector3(0.6, 0, -18.6), Vector3(0, 0, -15.0), Vector3(0, 0, -10.6), Vector3(-0.4, 0, -3.7), Vector3(-9.1, 0, -6.1)]):
		return false
	if not await path([Vector3(-13.0, 0, -5.0), Vector3(-16.1, 0, -4.6)]):
		return false
	return await _climb_bell()


func _climb_ward() -> bool:
	if not await path([Vector3(4.2, 0, -28.0), Vector3(5.2, 0, -24.2), Vector3(5.4, 0, -21.6), Vector3(2.4, 0, -20.4)]):
		return false
	if not await mend(f.b_stair1):
		return false
	if not await wind(Vector3(0, 0, -30), 7.9, 77.0, 2.0, 4.5):
		return false
	if not await mend(f.b_stair2):
		return false
	if not await wind(Vector3(0, 0, -30), 7.9, -6.0, -62.0, UP_):
		return false
	return await path([Vector3(5.6, 0, -40.4), Vector3(10.0, 0, -35.6), Vector3(11.2, 0, -31.0)])


func _climb_bell() -> bool:
	var c: Vector3 = BurntKeepUpper.STAIR_C
	for tries in 4:
		if not await go(c + Vector3(4.6, 0, 1.6), 0.4):
			return false
		if not await mend(f.b_half1):
			return false
		if not await wind(c, 4.8, 28.0, 160.0, UP_ + 4.3):
			return false
		if not await leap(c + Vector3(cos(deg_to_rad(219.0)) * 5.1, 4.6, sin(deg_to_rad(219.0)) * 5.1), 0.6):
			continue
		if not await mend(f.b_half2):
			return false
		if not await wind(c, 4.8, 236.0, 343.0, TOP_):
			return false
		if not f.done("l_bell"):
			if not await use("Unlock", Vector3(-15.1, 0, -5.0), 0.5):
				return false
			await opened(f.lock_bell)
		return await path([c + Vector3(5.4, 0, 0.4), Vector3(-12.8, 0, -5.0), Vector3(-8.0, 0, -5.4)])
	problem("the bell stair")
	return false


func _s_round() -> bool:
	await clear_room()
	if not await path([Vector3(-4.0, 0, -7.5), Vector3(2.0, 0, -14.4)]):
		return false
	if not f.done("draw"):
		if not await use("Let down", Vector3(2.4, 0, -16.0)):
			return false
	if f.done("round"):
		return true
	if not await go(Vector3(-1.4, 0, -15.6)):
		return false
	# wait for it to come round to its edge, give it a bridge, and take the bridge away
	if not await until(func() -> bool: return f.husk != null, 3.0, "the Round"):
		return false
	if not await mend(f.b_span):
		return false
	if not await until(func() -> bool: return f.husk.on_bridge and f.husk.global_position.distance_to(f.b_span.global_position) < 2.4, 30.0, "the Round to be on the bridge"):
		return false
	if not await mend(f.b_span, false, false):
		return false
	return await until(func() -> bool: return f.key5_it != null, 6.0, "the key")


func _s_key5() -> bool:
	if not f.done("k5"):
		# straight down the middle, wings out
		var to: Vector3 = f._wreck.global_position
		if not await go(Vector3(-0.6, 0, -18.2), 0.5):
			return false
		for i in 900:
			var d: Vector3 = flat(to + Vector3(1.2, 0, 0.6))
			steer(d)
			hold("move_forward", d.length() > 0.5)
			hold("jump", ember.global_position.y < 16.0 and ember.global_position.y > 1.0)
			_jumped = true
			await tick()
			if ember.global_position.y < 0.5 and ember.is_on_floor():
				break
		release_all()
		await clear_room()
		if not await use("Take the key", f.key5_it.global_position + Vector3(0.7, 0, 0.7), 0.5):
			return false
	if ember.global_position.x > -48.5:
		if not await path([Vector3(-6.0, 0, -28.0), Vector3(-10.4, 0, -30.0), Vector3(-15.5, 0, -30.0), Vector3(-20.0, 0, -29.6), Vector3(-32.5, 0, -27.0), Vector3(-41.0, 0, -26.6), Vector3(-46.03, 0, -26.6), Vector3(-50.0, 0, -27.0)]):
			return false
	await clear_room()
	return await _up_weights()


func weight(i: int) -> Vector3:
	return f.weights[i].global_position


## On to a weight when it is low, off it when it is high.
func on_weight(i: int, reach_up: float) -> bool:
	if not await until(func() -> bool: return weight(i).y - ember.global_position.y < reach_up and weight(i).y - ember.global_position.y > -1.6, 24.0, "weight %d" % i):
		return false
	await leap(weight(i), 0.8)
	await wait(0.2)
	return flat(weight(i)).length() < 1.9 and absf(ember.global_position.y - weight(i).y) < 0.6


func _up_weights() -> bool:
	var c: Vector3 = BurntKeepHalls.SHAFT_C
	for tries in 8:
		if died:
			return false
		var y: float = ember.global_position.y
		if y > 17.4:
			break
		if y < 4.0:
			if not await go(c + Vector3(-3.6, 0, 1.6), 0.5):
				return false
			if not await until(func() -> bool: return weight(0).y < 0.9, 24.0, "the first weight to come down") or not await up_step(weight(0)):
				continue
			if not await on_weight(1, 0.9):
				continue
			if not await until(func() -> bool: return ember.global_position.y > 8.7, 14.0, "the second weight to rise"):
				continue
			await leap(c + Vector3(6.4, 9.0, -0.4), 0.8)
		elif y > 8.0 and y < 10.0:
			# round the ring, not across the hole in it
			for deg: float in [-35.0, -70.0, -105.0, -140.0, -164.0]:
				await go(c + Vector3(cos(deg_to_rad(deg)) * 5.8, 0, sin(deg_to_rad(deg)) * 5.8), 0.6, 8.0)
			if ember.global_position.y < 8.0:
				continue
			if not await until(func() -> bool: return weight(2).y < 9.75, 24.0, "the third weight to come down"):
				return false
			await leap(weight(2), 0.8)
			if not await on_weight(3, 0.9):
				continue
			if not await until(func() -> bool: return ember.global_position.y > 17.7, 14.0, "the fourth weight to rise"):
				continue
			await leap(c + Vector3(6.4, 18.0, -0.2), 0.8)
		else:
			await wait(1.0)
	if ember.global_position.y < 17.4:
		problem("the weights would not take her up")
		return false
	return true


func _over_span(west: bool) -> bool:
	if not await mend(f.b_span):
		return false
	var a := Vector3(cos(deg_to_rad(112.0)) * 12.6, 0, -30 + sin(deg_to_rad(112.0)) * 12.6)
	var b := Vector3(cos(deg_to_rad(168.0)) * 12.6, 0, -30 + sin(deg_to_rad(168.0)) * 12.6)
	return await path([a, b] if west else [b, a])


func _s_clock() -> bool:
	if not f.done("l_clock"):
		if not await use("Unlock", Vector3(-46.23, 0, -30.0), 0.6):
			return false
		await opened(f.lock_clock)
	if not await path([Vector3(-43.19, 0, -30.0), Vector3(-39.4, 0, -31.6)]):
		return false
	await clear_room()
	if not await use("Read the plate", Vector3(-27.3, 0, -23.6), 0.6):
		return false
	if not await go(Vector3(-30.5, 0, -25.6)):
		return false
	if not await mend(f.b_clock):
		return false
	await wait(1.5)
	if not await use("Read the clock", Vector3(-30.5, 0, -23.2), 0.6):
		return false
	if not f.done("clock_front"):
		if not await use("Draw the bolt", f.clock_bolt.global_position + Vector3(-0.6, 0, 0), 0.6):
			return false
		await opened(f.clock_front)
	if not await path([Vector3(-22.0, 0, -30.0), Vector3(-18.6, 0, -30.0), Vector3(-14.0, 0, -29.4)]):
		return false
	if not await _over_span(false):
		return false
	return await path([Vector3(-3.4, 0, -15.0), Vector3(-4.0, 0, -7.5), Vector3(-8.0, 0, -5.0)])


func _s_hour() -> bool:
	var c: Vector3 = BurntKeepTowers.BELFRY
	if not await path([Vector3(-12.8, 0, -4.8), c + Vector3(4.4, 0, 1.2), c + Vector3(1.6, 0, 4.2), c + Vector3(-2.6, 0, 3.4)]):
		return false
	if not await use("Read", c + Vector3(-3.4, 0, 2.5)):
		return false
	if not await go(c + Vector3(-3.0, 0, 0.6)):
		return false
	if not await mend(f.b_bell):
		return false
	for n in 4:
		if not await use("Swing the iron hand", c + Vector3(-2.7, 0, 0.0), 0.4):
			return false
		await wait(0.3)
	if not await until(func() -> bool: return f.done("hour"), 6.0, "somebody to count to four"):
		return false
	return f.done("hour")


func _s_door() -> bool:
	var c: Vector3 = BurntKeepTowers.BELFRY
	if ember.global_position.y > 14.0:
		if not await path([c + Vector3(-2.6, 0, 3.4), c + Vector3(1.6, 0, 4.2), c + Vector3(4.6, 0, 1.2), Vector3(-12.8, 0, -4.8), Vector3(-8.0, 0, -5.4), Vector3(-3.0, 0, -12.0), Vector3(0.0, 0, -18.0)]):
			return false
		if not await drop(Vector3(3.4, 0, -33.4), 0.0):
			return false
	await clear_room()
	if not await path([Vector3(3.0, 0, -36.0), Vector3(1.0, 0, -39.4)]):
		return false
	if not f.done("great_door"):
		if not await use("Report", Vector3(0, 0, -41.0)):
			return false
	return await opened(f.great_door)


func _s_boss() -> bool:
	if f.boss_state == 3:
		return true
	if not await path([Vector3(0, 0, -40.6), Vector3(0, 0, -45.0), Vector3(0.6, 0, -49.0)]):
		return false
	if not await until(func() -> bool: return f.boss_state == 1, 4.0, "the Captain"):
		return false
	var b: BurntKeepCaptain = f.boss
	var c: Vector3 = BurntKeep.COURT
	var t0 := frames
	while is_instance_valid(b) and b.state != "kneel" and not died and (frames - t0) * DT < 420.0:
		var p: Vector3 = ember.global_position
		var d: Vector3 = flat(b.global_position)
		var o: Vector3 = (p - c) * Vector3(1, 0, 1)
		var ring: bool = b._ring_r > 0.0 and absf(b._ring_r - d.length()) < 1.7 and ember.is_on_floor()
		hold("jump", ring)
		if b.open_():
			hold("block", false)
			steer(d)
			hold("move_forward", d.length() > 1.5 or err(d) > 0.5)
			hold("attack", d.length() < 2.4 and err(d) < 0.7 and not _held.get("attack", false))
			await tick()
			continue
		hold("attack", false)
		match b.state:
			"cage":
				if d.length() > 5.6:
					steer(d)
					hold("move_forward", not ring)
				elif d.length() < 4.0:
					steer(-d)
					hold("move_forward", true)
				elif b._timer > 2.5 and ember._ash_cd <= 0.0 and b._ring_r < 0.0 and b._cage.global_position.y > c.y - 0.2:
					release_all()
					await ash_to(b.global_position + (p - b.global_position).normalized() * 1.3)
				else:
					hold("move_forward", false)
			"walk", "stamp", "sweep", "sweep_up":
				if b.stage > 1:
					_keep_off(b, d, o)
				elif not f.b_arch.on:
					# off to one side, out of his way, where the arch can be seen
					var spot := c + Vector3(7.4, 0, 2.4)
					if flat(spot).length() > 1.0:
						steer(flat(spot))
						hold("move_forward", true)
					elif not f.b_arch.busy:
						release_all()
						await mend(f.b_arch)
				elif flat(c + Vector3(7.4, 0, 2.4)).length() > 1.0:
					steer(flat(c + Vector3(7.4, 0, 2.4)))
					hold("move_forward", true)
				elif b.state == "walk" and absf(b.global_position.z - c.z) < 2.2 and absf(b.global_position.z + b.global_basis.z.z * 0.8 - c.z) < 1.2 and absf(b.global_position.z - c.z) < 1.3:
					release_all()
					await tap("rekindle")
				else:
					# keep looking at it, so that one press is enough
					var at: Vector3 = f.b_arch.to_global(f.b_arch.centre) - p - Vector3(0, 1.35, 0)
					rig.yaw = atan2(-at.x, -at.z)
					rig.pitch = 0.1
					hold("move_forward", false)
			_:
				if b.stage >= 2 and b._wise <= 0.0 and b.state in ["hunt", "rush_up"]:
					if egg() == null and ember.is_on_floor() and d.length() > 4.0:
						await tap("egg")
					elif egg() != null and flat(egg().global_position).length() > 5.0 and b.global_position.distance_to(p) < 6.5 and b.state == "hunt":
						await hatch()
					else:
						_keep_off(b, d, o)
				else:
					_keep_off(b, d, o)
		await tick()
	release_all()
	if died:
		return false
	if not is_instance_valid(b) or b.state != "kneel":
		problem("the Captain would not kneel: %s, stage %d, hp %d" % [b.state, b.stage, b.hp])
		return false
	print("   the Captain: %.0f s, %d stones, %d times lost, %d cages" % [(frames - t0) * DT, b.falls, b.losts, b.cages])
	await wait(1.0)
	if not await use("Relieve", b.global_position + (ember.global_position - b.global_position).normalized() * 1.6, 0.8):
		return false
	await wait(4.0)
	return f.boss_state == 3


## Away from him, round the edge of the court; aside from a rush; shield up when he is close.
func _keep_off(b: BurntKeepCaptain, d: Vector3, o: Vector3) -> void:
	hold("block", false)
	var away: Vector3 = -d.normalized()
	if b.state in ["rush_up", "rush"]:
		away = b.global_basis.z.cross(Vector3.UP)
		if away.dot(-d) < 0.0:
			away = -away
	if (o + away * 2.0).length() > 13.6:
		var side: Vector3 = o.normalized().cross(Vector3.UP)
		away = side if side.dot(away) > 0.0 else -side
	steer(away)
	hold("move_forward", d.length() < 8.5)


func _s_gate() -> bool:
	if not await path([Vector3(4.6, 0, -70.0), Vector3(0, 0, -81.0), Vector3(0, 0, -85.0), Vector3(0, 0, -89.0)]):
		return false
	if not await use("Take the medallion", Vector3(0, 0, -92.5), 0.4):
		return false
	await wait(0.6)
	if not Medal.has("keep"):
		problem("the medallion is not hers")
	if not await path([Vector3(1.9, 0, -93.6), Vector3(1.6, 0, -96.8)]):
		return false
	if not await use("Look at the mural", Vector3(0, 0, -99.0)):
		return false
	await use("Look at the gate", f.hands_it.global_position, 0.6)
	if not await go(f.exit_it.global_position + Vector3(-1.0, 0, 0)):
		return false
	for i in 30:
		await tick()
		if GameState.prompt_text.begins_with("Lift the bar"):
			break
	if not GameState.prompt_text.begins_with("Lift the bar"):
		problem("no way out: %s" % GameState.prompt_text)
		return false
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	_jumped = true
	for i in 200:
		await get_tree().physics_frame
		if GameState.flag("keep_done"):
			break
	return GameState.flag("keep_done")
