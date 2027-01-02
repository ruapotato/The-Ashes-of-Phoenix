extends Node
## Plays the Aerie the way a person does: ONE continuous run, real input actions only, no teleporting
## and no healing by the test. The bot steers the camera and holds "forward", jumps, glides, shields, swings,
## throws bolts, goes to ash, sets the egg down and burns up to it, mends things and lets them go, rides
## the wind and beats her wings, and presses "interact" when a prompt shows.
##
##   ./godot --headless --fixed-fps 60 --path . res://tools/walk_aerie.tscn -- play

const DT := 1.0 / 60.0
const ElitePlay := preload("res://tools/elite_play.gd")
const FoePlay := preload("res://tools/foe_play.gd")
const READ_FRAMES := 24

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: Aerie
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
		if is_instance_valid(e) and not (e as Node).is_queued_for_deletion() and not (e as Node).get_meta("held", false) and not e is AeriePatches and not e is AerieHush and not e is AerieHush.Plug and not _left.has(e.get_instance_id()) and not FoePlay.leave_be(e, ember):
			out.append(e)
	return out


var _left: Dictionary = {}


func nearest(r: float) -> Node3D:
	var best: Node3D = null
	var bd := r
	for e: Node3D in foes():
		var d: Vector3 = e.global_position - ember.global_position
		var high: bool = e is Moth or e is FoeDropnest or e is FoeHuffer or e is EliteVane          # (she goes up over the Weathercock to come down on it)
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
	hold("move_forward", fwd)
	hold("block", block)
	for a: String in ElitePlay.TOOLS:
		hold(a, tools.get(a, false))
	hold("attack", atk and not _held.get("attack", false))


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


# ====================================================================== in the air

## Beats her wings: lets go of jump and taps it again, as a hand does.
func beat() -> void:
	hold("jump", false)
	for i in 4:
		await tick()
	hold("jump", true)
	for i in 4:
		await tick()


func can_beat() -> bool:
	return GameState.has_item("updraft") and ember.beats > 0 and ember.gliding and ember.velocity.y < 0.6 and ember._open_t > 0.15


## Takes off from where she stands, or runs off the brink ahead, toward `to`.
func take_off(to: Vector3, brink: bool = false) -> void:
	if brink:
		for i in 240:
			steer(flat(to))
			hold("move_forward", true)
			var d: Vector3 = flat(to).normalized()
			var q := PhysicsRayQueryParameters3D.create(ember.global_position + d * 0.6 + Vector3(0, 0.4, 0), ember.global_position + d * 0.6 - Vector3(0, 0.8, 0), 1)
			if not ember.is_on_floor() or ember.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				break
			await tick()
	hold("jump", true)
	for i in 10:
		await tick()


## Runs at something to climb, jumps when its face is near, catches the edge and pulls up: true once she stands on it.
func hoist(to: Vector3, top: float) -> bool:
	for i in 420:
		var d: Vector3 = flat(to)
		steer(d)
		hold("move_forward", d.length() > 0.25 or ember.global_position.y < top - 0.1)
		if ember.is_on_floor() and ember.global_position.y > top - 0.12 and d.length() < 1.0:
			release_all()
			await wait(0.2)
			return true
		hold("jump", ember.is_on_floor() and d.length() < 2.3 and i % 24 < 6 or not ember.is_on_floor() and Input.is_action_pressed("jump") and ember.velocity.y > 0.0)
		await tick()
	release_all()
	return false


## Rides a wind at `at` until she is above y. False if it does not take her.
func ride(at: Vector3, y: float, seconds: float = 12.0) -> bool:
	var t0 := frames
	while (frames - t0) * DT < seconds and not died:
		hold("jump", true)
		var d: Vector3 = flat(at)
		steer(d)
		hold("move_forward", d.length() > 0.7)
		if ember.global_position.y > y:
			return true
		if ember.is_on_floor() and frames - t0 > 50 and d.length() < 1.2:
			hold("jump", false)
			for i in 6:
				await tick()
		_jumped = true
		await tick()
	return ember.global_position.y > y


## Glides to a place and lands on it, beating her wings when she would otherwise come in under it. `slope`: how much
## height a metre costs.
func land(to: Vector3, seconds: float = 16.0, slope: float = 0.30) -> bool:
	var t0 := frames
	while (frames - t0) * DT < seconds and not died:
		var d: Vector3 = flat(to)
		steer(d)
		hold("move_forward", d.length() > 0.5)
		hold("jump", not (d.length() < 1.0 and ember.global_position.y > to.y - 0.2))
		if ember.global_position.y < to.y + 0.8 + maxf(0.0, d.length() - 1.2) * slope and can_beat():
			await beat()
		if ember.is_on_floor() and frames - t0 > 20:
			break
		if ember.global_position.y < to.y - 9.0:
			break
		_jumped = true
		await tick()
	release_all()
	await wait(0.3)
	var ok: bool = flat(to).length() < 3.4 and absf(ember.global_position.y - to.y) < 1.4
	if not ok:
		print("   meant to land at ", to, " and came down at ", ember.global_position)
	return ok


## Over to a wind that is some way off, and up it to y.
func cross(to: Vector3, y: float, seconds: float = 20.0) -> bool:
	var t0 := frames
	while (frames - t0) * DT < seconds and not died:
		var d: Vector3 = flat(to)
		steer(d)
		hold("move_forward", d.length() > 0.7)
		hold("jump", true)
		if d.length() < 2.0 and ember.global_position.y > y:
			return true
		if ember.global_position.y < to.y + 1.2 + d.length() * 0.29 and can_beat():
			await beat()
		if ember.global_position.y < to.y - 3.0 or (ember.is_on_floor() and frames - t0 > 40):
			return false
		_jumped = true
		await tick()
	return false


## Straight up on her own three beats beside a thing, then over onto it.
func climb_to(by: Vector3, to: Vector3) -> bool:
	var t0 := frames
	hold("jump", true)
	for i in 6:
		await tick()
	while (frames - t0) * DT < 14.0 and not died:
		var high: bool = ember.global_position.y > to.y + 0.2
		var d: Vector3 = flat(to if high else by)
		steer(d)
		hold("move_forward", d.length() > 0.6)
		hold("jump", not (high and d.length() < 0.8))
		if not high and can_beat():
			await beat()
		if ember.is_on_floor() and frames - t0 > 40:
			break
		_jumped = true
		await tick()
	release_all()
	await wait(0.3)
	return flat(to).length() < 3.0 and absf(ember.global_position.y - to.y) < 1.2


## The great column: from wherever she is by the brink up to a floor.
func windpipe(to: Vector3, y: float) -> bool:
	for tries in 4:
		await take_off(Vector3(0, 0, 0), true)
		if await ride(Vector3(0, 0, 0), y, 16.0) and await land(to):
			return true
		if died:
			return false
		await wait(0.5)
		print("   (the Windpipe again, from ", ember.global_position, " in ", f.here, ")")
		if f.here == "shaft0" or f.here == "shaft1":
			await go(Vector3(5.8, 0, 1.0), 0.6)
	problem("could not get to %s up the Windpipe" % to)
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
	for id: String in ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle"]:
		GameState.items[id] = true
	GameState.max_hearts = 8
	GameState.heal_full()
	GameState.clear_all_messages()
	main.area.queue_free()
	main.area = null
	await get_tree().process_frame
	await get_tree().process_frame
	f = Aerie.new()
	f.name = "Area"
	main.area = f
	main.area_name = "aerie"
	main.add_child(f)
	main._apply_mood("dungeon")
	var sp: Array = f.spawn_for("")
	ember.global_position = sp[0]
	ember.rotation.y = sp[1]
	_was = ember.global_position
	_hearts = GameState.hearts
	var plan: Array = [
		["1  Doorstep: the cowl, the weathercock door", _s_door], ["2  The Windpipe, the Lodge, the Fledging Room", _s_first], ["3  Down the stair; the Vent Hall", _s_vents],
		["4  The Slats: ash in a cross-wind", _s_slats], ["5  Flue Room: the egg goes up, key 1", _s_flue], ["6  The Lungs: lock 1, three lulls, the valve", _s_lungs],
		["7  Up to the lofts; the Whispering Floor, key 2", _s_feather], ["8  Kite Room: chart and windows, key 3", _s_kites], ["9  Sail Loft: lock 2, weight against sail", _s_sails],
		["10 Drying Loft: lock 3, OLD PATCHES", _s_dry], ["11 Harness Room: the UPDRAFT; the Rope Walk", _s_harness], ["12 The shelf, and the pipes", _s_up], ["13 Organ Room: the chord", _s_organ],
		["14 Gust Room: key 4", _s_gust], ["15 The Works: lock 4, the right wheel", _s_works], ["16 Long Ledge, Far Stack: the golden line", _s_stack], ["17 Bunk Loft: three beats in still air", _s_bunks],
		["18 Quiet Room: the weather kite", _s_quiet], ["19 The four shutters, the hook, the pin", _s_weather], ["20 The Fledging Room again: the shard", _s_shard], ["21 Masthead, Cloud Ledge, Spur: key 5", _s_spur],
		["22 Lock 5: THE HUSH", _s_hush], ["23 The Sail-maker's Loft, and out", _s_out]]
	# (for practice only: "from=12" begins at a step, as if all before it were done. A walk that counts begins at the beginning.)
	var first := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("from="):
			first = int(a.substr(5)) - 1
	if first > 0:
		await _practice(first)
	var whole := true
	for st: Array in plan.slice(first):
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


func _practice(first: int) -> void:
	const DONE := [["cock"], ["ferry"], ["ventgate"], [], ["footgate", "k1"], ["l_lungs", "wind"], ["k2"], ["kites", "k3"], ["l_sails", "ballast", "loftgate"], ["l_dry", "patches"], [], [], ["chord"], ["k4"], ["l_works", "farvents"], ["line"], [], ["kite"], ["kiteup", "hooked", "lid"], [], ["k5"], ["l_harp"]]
	const AT := [Vector3.ZERO, Vector3(0, 0.2, 9), Vector3(0, 0.2, -20.6), Vector3(33, -11.8, -2), Vector3(20.6, -11.8, -27), Vector3(-1, -11.8, -8.2), Vector3(-19.4, -11.8, 0), Vector3(-22, 12.2, 1.4), Vector3(0, 12.2, 21), Vector3(28, 12.2, -11.4), Vector3(24, 12.2, -31), Vector3(0, 12.2, -17.6), Vector3(-8.4, 24.2, 0.4), Vector3(-28, 24.2, -6.6), Vector3(-27, 24.2, -25), Vector3(26, 24.2, 0), Vector3(0, 24.2, 21), Vector3(0, 24.2, -38), Vector3(0, 24.2, -47.6), Vector3(6.4, 24.2, -6.2), Vector3(8.4, 36.2, 0.6), Vector3(28, 36.2, 0), Vector3(0, 36.2, -44)]
	var rec: Dictionary = {}
	for k in first:
		for m: String in DONE[k]:
			rec[m] = true
	GameState.flags["dng_aerie"] = rec
	if first > 10:
		GameState.items["updraft"] = true
	if first > 21:
		GameState.flags["aerie_boss"] = true
	f.queue_free()
	await get_tree().process_frame
	f = Aerie.new()
	f.name = "Area"
	main.area = f
	main.add_child(f)
	main._apply_mood("dungeon")
	ember.global_position = AT[first]
	_was = ember.global_position
	for i in 20:
		await get_tree().physics_frame


func _s_door() -> bool:
	await wait(0.4)
	if not await use("Read the door", Vector3(-3.4, 0, 23.6)):
		return false
	for i in 2:
		var kn: Vector3 = f.knots[i].global_position
		for tries in 4:
			if f.knots[i].cut:
				break
			if not await go(Vector3(kn.x - 1.5, 0, kn.z), 0.4):
				return false
			await aim(kn)
			await tap("attack", 2)
			await wait(0.6)
	var high: Vector3 = f.knots[2].global_position
	for tries in 5:
		if f.knots[2].cut:
			break
		if not await go(Vector3(high.x - 5.0, 0, high.z + 0.3 * tries), 0.4):
			return false
		await aim(high)
		await tap("flare", 2)
		await wait(1.2)
	if not await until(func() -> bool: return f.done("cock"), 4.0, "the canvas to go"):
		return false
	await wait(2.4)
	if not await path([Vector3(1.1, 0, 21.6), Vector3(1.1, 0, 14.0), Vector3(0.6, 0, 9.4)]):
		return false
	return f.here == "shaft1"


func _s_first() -> bool:
	if not await path([Vector3(6.6, 0, 5.6), Vector3(8.6, 0, 0.6), Vector3(14.0, 0, 0), Vector3(21.6, 0, 0)]):
		return false
	if not await use("Read the notice", Vector3(27.4, 0, -3.6)):
		return false
	if not await use("Read the log", Vector3(31.0, 0, 2.2), 0.5):
		return false
	if not await chest(_chest_near(Vector3(27, 0, 0), 9.0)):
		return false
	if not await path([Vector3(24.6, 0, -2.6), Vector3(20.4, 0, 0), Vector3(9.0, 0, 0), Vector3(6.4, 0, -6.4), Vector3(0.4, 0, -9.0), Vector3(0, 0, -20.0)]):
		return false
	await clear_room()
	return await use("Read the names", Vector3(3.4, 0, -22.4), 0.5)


func _chest_near(at: Vector3, r: float) -> Chest:
	for c in f.find_children("*", "StaticBody3D", true, false):
		if c is Chest and (c as Node3D).global_position.distance_to(at) < r and c.visible:
			return c as Chest
	return null


func _s_vents() -> bool:
	if f.here != "vents":
		if not await path([Vector3(0, 0, -17.0), Vector3(0, 0, -9.0), Vector3(-4.4, 0, -7.6)]):
			return false
		if not await wind(Vector3.ZERO, 9.3, 236, 50, -12.0):
			return false
		if not await path([Vector3(8.4, 0, 3.6), Vector3(9.0, 0, 0.4), Vector3(18.6, 0, 0)]):
			return false
	if not await use("Read the caution", Vector3(21.6, 0, -2.8), 0.5):
		return false
	var a: Vector3 = f.vent_a.global_position
	var lv: Vector3 = f.flap_it.global_position
	for tries in 3:
		if f.flap_to_b:
			break
		await go(a + Vector3(0.4, 0, 0.6), 0.6)
		await take_off(a)
		if await ride(a, a.y + 7.4) and await land(lv + Vector3(0.4, -1.0, 0.5)):
			await use("Throw the flap", lv, 0.7)
	if not f.flap_to_b:
		return false
	var b: Vector3 = f.vent_b.global_position
	await drop(a + Vector3(1.4, 0, 2.0), -12.0)
	await go(b + Vector3(-2.6, 0, -1.2), 0.6)
	await clear_room()
	for tries in 3:
		if f.done("ventgate"):
			break
		await go(b, 0.6)
		await take_off(b)
		if await ride(b, b.y + 8.6) and await land(f.gate_it.global_position + Vector3(-0.4, -1.0, 0)):
			await use("Wind up the gate", f.gate_it.global_position, 0.7)
	return f.done("ventgate")


func _s_slats() -> bool:
	await drop(Vector3(33.0, 0, -2.0), -12.0)
	if not await path([Vector3(34.0, 0, -6.4), Vector3(34.0, 0, -13.0), Vector3(34.0, 0, -21.4)]):
		return false
	await clear_room()
	if not await use("Read the board", Vector3(40.1, 0, -27.0), 0.5):
		return false
	for tries in 4:
		await go(Vector3(33.4, 0, f.LANES[2]), 0.3)
		await wait(1.0)
		if await ash_to(Vector3(20.8, 0, f.LANES[2] + 0.4)):
			break
		if ember.global_position.y < -13.0:
			await path([Vector3(25.0, 0, -33.9), Vector3(33.4, 0, -33.9)])
	return ember.global_position.x < 22.4


func _s_flue() -> bool:
	if not await path([Vector3(19.4, 0, -27.2), Vector3(12.0, 0, -27.0), Vector3(6.6, 0, -27.0)]):
		return false
	await clear_room()
	if not await use("Read the board", Vector3(-3.0, 0, -26.8), 0.5):
		return false
	for tries in 4:
		if not await lay(f.SLOT, f.SLOT + Vector3(0, 0, 3.0), 0.6):
			return false
		await wait(6.0)
		if egg() != null and egg().global_position.y > -8.0:
			break
		await go(Vector3(1.5, 0, -27.0), 0.5)
		if not await mend(f.b_shutter):
			return false
	if not await hatch():
		return false
	if not await use("Open the chest", f.chest_k1.to_global(Vector3(0, 0, 1.05)), 0.35):
		return false
	if not await use("Wind up the gate", f.foot_gate_it.global_position, 0.7):
		return false
	await wait(1.0)
	await drop(Vector3(2.6, 0, -26.0), -12.0)
	return await path([Vector3(0, 0, -20.4), Vector3(0, 0, -14.0), Vector3(-1.0, 0, -8.2)])


func _s_lungs() -> bool:
	if not await path([Vector3(-6.6, 0, -5.6), Vector3(-8.8, 0, -0.6)]):
		return false
	if not f.done("l_lungs"):
		if not await use("Unlock", Vector3(-11.4, 0, 0), 0.4):
			return false
		await wait(1.2)
	if not await path([Vector3(-14.0, 0, 0), Vector3(-19.4, 0, 0)]):
		return false
	for round_ in 2:
		for i in f.lung_lulls.size():
			if is_instance_valid(f.lung_lulls[i]) and not (f.lung_lulls[i] as AerieLull).dying:
				await go((f.lung_lulls[i] as Node3D).global_position + Vector3(3.6 - 1.8 * round_, 0, 0), 0.6)
				await fight(8.0, 40.0)
		await clear_room()
	if not await use("Turn the great valve", Vector3(-27.0, 0, -5.4), 0.5):
		return false
	return f.stage == 1


func _s_feather() -> bool:
	if ember.global_position.y < 6.0:
		if not await path([Vector3(-19.4, 0, 0), Vector3(-13.0, 0, 0), Vector3(-6.4, 0, 0.4)]):
			return false
		if not await windpipe(Vector3(-8.4, 12, 0.4), 13.6):
			return false
	if not await path([Vector3(-13.0, 0, 0), Vector3(-19.4, 0, 0.6)]):
		return false
	if not await use("Read the notice", Vector3(-21.4, 0, -2.2), 0.6):
		return false
	# (she tries the middle one, as people do)
	await go(Vector3(-34.0, 0, 0.6), 0.6)
	await go(f.maws[1]["at"], 0.4, 4.0, true)
	await wait(1.6)
	for tries in 4:
		if f.done("k2"):
			break
		var a: Vector3 = f.maws[0]["at"]
		await go(a + (Vector3(-28, 0, 0) - a).normalized() * 2.2, 0.4)
		await take_off(a)
		if not await ride(a, 18.0) or not await land(f.spot("feather", 296, 1.4, 2.9)):
			continue
		var b: Vector3 = f.maws[5]["at"]
		await take_off(b)
		if not await ride(b, 18.9) or not await land(f.spot("feather", 12, 1.6, 5.4)):
			continue
		await use("Open the chest", f.chest_k2.to_global(Vector3(0, 0, 1.0)), 0.35)
	return f.done("k2")


func _s_kites() -> bool:
	await drop(Vector3(-22.0, 0, 1.4), 12.0)
	if not await path([Vector3(-19.4, 0, 0), Vector3(-9.0, 0, 0.6), Vector3(-6.4, 0, 6.4), Vector3(0, 0, 9.0), Vector3(0, 0, 21.4)]):
		return false
	if not await use("Read the round", f.spot("kites", 306, 2.6), 0.6):
		return false
	await go(Vector3(-3.4, 0, 23.6), 0.6)
	await wait(4.0)                    # (looking at the chart)
	for k in 5:
		var at: Vector3 = f.spot("kites", f.WIN_AT[k], 2.1)
		await go(at, 0.4)
		await wait(1.5)                # (looking out of the window)
		for n in 6:
			if f.done("kites") or f.REEL[f.reels[k]] == f.FLOWN[f.SPIRES[k]]:
				break
			if not await use("Wind in", at, 0.5):
				return false
			await wait(1.4)
	await wait(3.0)
	if not f.done("kites"):
		return false
	return await use("Open the chest", f.chest_k3.to_global(Vector3(0, 0, 1.2)), 0.4)


func _s_sails() -> bool:
	if not await path([Vector3(-2.4, 0, 22.6), Vector3(0, 0, 20.4), Vector3(0, 0, 9.0), Vector3(6.4, 0, 6.4), Vector3(9.0, 0, 0)]):
		return false
	if not f.done("l_sails"):
		if not await use("Unlock", Vector3(11.4, 0, 0), 0.4):
			return false
		await wait(1.2)
	if not await path([Vector3(14.0, 0, 0), Vector3(19.4, 0, 0)]):
		return false
	await clear_room()
	if not await use("Read the notice", Vector3(31.0, 0, -5.2), 0.6):
		return false
	var pd: Vector3 = f.pedal.global_position
	if not await lay(pd, pd + Vector3(0, 0, 4)):
		return false
	var side: Vector3 = f.LOFT + Vector3(-1.6, 0, 4.4)
	# mend the sail first, and see it fall short
	await go(side, 0.6)
	if not await mend(f.b_sail):
		return false
	await wait(2.0)
	if not await mend(f.b_sail, false):
		return false
	for tries in 4:
		if f.done("ballast"):
			break
		if await hoist(f.spot("sails", 214, 4.4), 13.4) and await hoist(f.spot("sails", 229, 4.1), 14.8) and await hoist(f.spot("sails", 238, 1.9), 16.2):
			await use("Unhook", f.bag_it.global_position, 0.8)
	if not f.done("ballast"):
		return false
	await wait(0.8)
	await drop(side, 12.0)
	await go(side, 0.6)
	if not await mend(f.b_sail):
		return false
	await wait(3.2)
	if not await path([Vector3(27.2, 0, -5.6), Vector3(28.0, 0, -8.6), Vector3(28.4, 0, -11.4)]):
		return false
	if not await use("Kick the wedge", f.wedge_it.global_position, 0.8):
		return false
	await call_home()
	return f.done("loftgate")


func _s_dry() -> bool:
	if f.done("patches"):
		return true
	if ember.global_position.z > -8.0 or f.here != "sails":
		await path([Vector3(28.0, 0, -5.6), Vector3(28.0, 0, -11.4)])
	if not f.done("l_dry"):
		if not await use("Unlock", Vector3(28.0, 0, -11.9), 0.4):
			return false
		await wait(1.2)
	if not await path([Vector3(28, 0, -15.0), Vector3(28, 0, -20.4)]):
		return false
	if not await until(func() -> bool: return f.dry_state == 1, 4.0, "Old Patches"):
		return false
	var b: AeriePatches = f.patches
	var t0 := frames
	while is_instance_valid(b) and b.hp > 0 and not died and (frames - t0) * DT < 300.0:
		var d: Vector3 = flat(b.global_position)
		var p: Vector3 = ember.global_position
		if b.open_():
			hold("block", false)
			steer(d)
			hold("move_forward", d.length() > 1.5 or err(d) > 0.5)
			hold("attack", d.length() < 2.5 and err(d) < 0.8 and not _held.get("attack", false))
			await tick()
			continue
		hold("attack", false)
		hold("jump", false)
		if b.state in ["aim", "stoop"]:
			# shield up, and look it in the eye
			steer(d)
			hold("block", true)
			hold("move_forward", err(d) > 0.10)
			await tick()
			continue
		hold("block", false)
		# otherwise knock the winch round, a turn at a time, and haul it in
		var dw: Vector3 = flat(b._winch.global_position)
		if dw.length() > 1.7:
			steer(dw)
			hold("move_forward", true)
		else:
			steer(dw)
			hold("move_forward", err(dw) > 0.3)
			if b.state in ["circle", "rise", "haul"] and err(dw) < 0.5:
				hold("attack", not _held.get("attack", false))
		# (half gone, it trails its tail round the floor: over it)
		if b.hp <= AeriePatches.MAX_HP / 2 and ember.is_on_floor():
			for k in [4, 5, 6]:
				var dt: Vector3 = b._tail[k].global_position - p
				if Vector2(dt.x, dt.z).length() < 1.3 and dt.y < 0.9:
					hold("jump", true)
		await tick()
	release_all()
	if died:
		return false
	print("   Old Patches: %.0f s, hauled down %d times, %d on the shield" % [(frames - t0) * DT, b.reeled if is_instance_valid(b) else -1, b.turned if is_instance_valid(b) else -1])
	await wait(2.0)
	return f.done("patches")


func _s_harness() -> bool:
	if not await path([Vector3(22.0, 0, -33.0), Vector3(17.6, 0, -37.0), Vector3(10.0, 0, -37.0), Vector3(3.0, 0, -37.0), Vector3(-6.0, 0, -37.0), Vector3(-12.0, 0, -37.0), Vector3(-20.6, 0, -37.0)]):
		return false
	if not await use("Look at the mural", Vector3(-32.6, 0, -36.0), 0.7):
		return false
	if not await use("Open the chest", f.chest_updraft.to_global(Vector3(0, 0, 1.25)), 0.4):
		return false
	await wait(0.5)
	if not await path([Vector3(-20.0, 0, -37.0), Vector3(-10.0, 0, -37.0), Vector3(0, 0, -36.0)]):
		return false
	await take_off(Vector3(0, 0, -17.6), true)
	if not await land(Vector3(0, 12, -18.0)):
		return false
	return f.here == "ropes"


func _s_up() -> bool:
	var a: float = deg_to_rad(222)
	var sh := Vector3(cos(a) * 8.6, 18.4, sin(a) * 8.6)
	for tries in 6:
		if ember.global_position.y > 23.6:
			break
		if f.here == "ropes":
			await path([Vector3(0, 0, -13.0), Vector3(0, 0, -8.6), Vector3(3.6, 0, -8.0)])
		elif f.here in ["shaft0", "shaft1"]:
			await go(Vector3(5.6, 0, 1.0), 0.8)
		if ember.global_position.y < 18.0:
			await take_off(Vector3.ZERO, true)
			if not await ride(Vector3.ZERO, 13.8, 16.0):
				continue
			if not await land(sh, 10.0):
				continue
			await wait(0.4)
		# out from under the ring, up, and back over it
		var by := Vector3(1.6, 0, 1.6)
		await take_off(by, true)
		if await climb_to(by, Vector3(-8.4, 24, 3.0)):
			break
	return f.here == "shaft3"


func _toggle(i: int, k: int, open: bool) -> bool:
	if bool(f.flutes[i]["open"][k]) == open:
		return true
	var at: Vector3 = f._hole(i, k)
	var side: Vector3 = [Vector3(0, 0, -1.2), Vector3(1.2, 0, 0.1), Vector3(-1.2, 0, 0.2)][i]
	return await use("Take the cover" if open else "Put the cover", at + side, 0.5)


func _s_organ() -> bool:
	if f.done("chord"):
		return true
	if not await path([Vector3(-9.0, 0, 0.4), Vector3(-13.4, 0, 0), Vector3(-19.4, 0, 0)]):
		return false
	if not await use("Read how", Vector3(-31.1, 0, -5.7), 0.5):
		return false
	# all three stand on the floor: shut what sounds too soon, open what sounds right
	for e: Array in [[2, 0, false], [0, 0, false], [0, 2, false], [0, 1, true], [1, 0, false]]:
		if not await _toggle(e[0], e[1], e[2]):
			return false
	await go(Vector3(-32.0, 0, 0.0), 0.6)
	if not await mend(f.b_lid):
		return false
	await wait(1.5)
	return f.done("chord")


func _s_gust() -> bool:
	if not await path([Vector3(-28, 0, -6.6), Vector3(-28, 0, -13.0), Vector3(-28, 0, -21.6)]):
		return false
	await clear_room()
	if not await use("Read the board", Vector3(-25.0, 0, -21.6), 0.5):
		return false
	var c: Array[Vector3] = [Vector3(-34.2, 24, -29.0), Vector3(-29.6, 28.0, -36.6), Vector3(-21.8, 31.2, -33.4)]
	for tries in 8:
		await go(c[0] + Vector3(0.5, 0, 0.5), 0.5)
		for i in 400:
			if f.gusts[0].strength < 0.1:
				break
			await tick()
		for i in 400:
			if f.gusts[0].strength > 0.3:
				break
			await tick()
		await take_off(c[0])
		if not await ride(c[0], 29.6, 3.5):
			release_all()
			await wait(0.5)
			continue
		if not await cross(c[1], 33.0) or not await cross(c[2], 36.4):
			release_all()
			await wait(1.0)
			continue
		if await land(f.spot("gust", 352, 1.8, 10.4)):
			break
	if ember.global_position.y < 34.0:
		return false
	return await use("Open the chest", f.chest_k4.to_global(Vector3(0, 0, 1.0)), 0.4)


func _s_works() -> bool:
	if f.here == "gust":
		await drop(Vector3(-27.0, 0, -25.0), 24.0)
		if not await path([Vector3(-28, 0, -20.6), Vector3(-28, 0, -12.0), Vector3(-26.0, 0, -5.0), Vector3(-19.4, 0, 0), Vector3(-9.4, 0, 0.4), Vector3(-6.2, 0, 6.6), Vector3(1.0, 0, 8.8), Vector3(6.6, 0, 6.2), Vector3(9.0, 0, 0)]):
			return false
	if not f.done("l_works"):
		if not await use("Unlock", Vector3(11.4, 0, 0), 0.4):
			return false
		await wait(1.2)
	if not await path([Vector3(14.0, 0, 0), Vector3(19.4, 0, 0)]):
		return false
	await clear_room()
	if not await use("Read the notice", Vector3(22.9, 0, -2.0), 0.7):
		return false
	await go(Vector3(22.6, 0, 3.4), 0.6)
	await wait(5.0)                     # (standing at the winch, following its drive back with her eyes)
	# a wrong one, and then the right one the wrong way, and then not
	for e: Array in [[2, 1], [0, 2]]:
		for n: int in e[1]:
			if not await use("", Vector3(28 + 7.0, 0, f._wheel_z(e[0])), 0.4):
				return false
			await wait(2.0)
	return f.done("farvents")


func _s_stack() -> bool:
	if f.here == "works":
		if not await path([Vector3(27.0, 0, 0), Vector3(19.4, 0, 0), Vector3(9.2, 0, 0.4), Vector3(6.4, 0, 6.4), Vector3(0, 0, 9.0), Vector3(0, 0, 21.0), Vector3(1.6, 0, 32.0)]):
			return false
		if not await use("Read the board", Vector3(8.5, 0, 35.8), 0.5):
			return false
	var a: Vector3 = f.OUT_VENTS[0]
	var b: Vector3 = f.OUT_VENTS[1]
	for tries in 5:
		if f.here == "stack" and ember.is_on_floor():
			break
		await go(Vector3(1.5, 0, 36.0), 0.6)
		await wait(1.0)
		for i in 500:           # wait for the first one to have just got up
			if f.far_vents[0].wind.strength < 0.1:
				break
			await tick()
		await take_off(a, true)
		if await cross(a + Vector3(0, 5, 0), 31.5) and await cross(b + Vector3(0, 7, 0), 36.8):
			if await land(f.STACK + Vector3(-1.0, 0, -1.6), 16.0):
				break
		release_all()
		await wait(4.0)
	if f.here != "stack":
		return false
	if not await use("Take the reel", f.line_it.global_position, 0.6):
		return false
	if not await use("Read the board", f.STACK + Vector3(-0.2, 0, 2.1), 0.5):
		return false
	for tries in 5:
		await go(f.STACK + Vector3(-2.4, 0, -3.4), 0.6)
		await take_off(b, true)
		if await cross(b + Vector3(0, 8, 0), 35.0) and await cross(a + Vector3(0, 7, 0), 31.5):
			if await land(Vector3(0, 24, 34.0), 16.0):
				break
		release_all()
		await wait(4.0)
		if f.here == "ledge":
			break
	return f.here == "ledge"


func _s_bunks() -> bool:
	for tries in 6:
		if ember.global_position.z < -34.6 and ember.global_position.y > 23.6:
			break
		if f.here in ["fledge", "ropes", "shaft0", "shaft1", "shaft2"]:
			if not await _back_up():
				return false
		if f.here in ["ledge", "shaft3"]:
			await path([Vector3(0, 0, 21.0), Vector3(0, 0, 9.0)] if f.here == "ledge" else [])
			await path([Vector3(-6.4, 0, 6.4), Vector3(-8.9, 0, 0), Vector3(-6.4, 0, -6.4), Vector3(0, 0, -9.0), Vector3(0, 0, -17.6)])
		await clear_room()
		if not f._said.has("bk"):
			f._said["bk"] = true
			await use("Read the board", Vector3(2.5, 0, -16.9), 0.6)
		await go(Vector3(0, 0, -19.6), 0.4)
		await _curtains()
	if ember.global_position.z > -34.0:
		return false
	await clear_room()
	return true


## Down at the bottom of things: the Windpipe reaches the pipes now.
func _back_up() -> bool:
	match f.here:
		"fledge":
			await path([Vector3(0, 0, -20.4), Vector3(0, 0, -8.6), Vector3(4.0, 0, -7.4)])
		"ropes":
			if ember.global_position.z < -30.0:
				await take_off(Vector3(0, 0, -17.6), true)
				await land(Vector3(0, 12, -18.0))
			await path([Vector3(0, 0, -13.0), Vector3(0, 0, -8.6), Vector3(4.0, 0, -7.4)])
	return await windpipe(Vector3(-8.4, 24, 1.0), 25.4)


func _curtains() -> void:
	await take_off(Vector3(0, 0, -40.0))
	for i in 900:
		var p: Vector3 = ember.global_position
		steer(Vector3(-p.x, 0, -3.0))
		var over: bool = p.z > -26.0
		var want: float = 28.8 if over else (24.4 if p.z > -31.5 else 24.7)
		hold("move_forward", not (over and p.y < 28.6 and p.z < -24.2))
		if not over and p.z > -31.6 and p.y > 25.2:
			hold("jump", false)
		elif p.y < want and can_beat():
			await beat()
		else:
			hold("jump", true)
		if ember.is_on_floor() and i > 30 or died:
			break
		_jumped = true
		await tick()
	release_all()
	await wait(0.4)


func _s_quiet() -> bool:
	if not await path([Vector3(0, 0, -41.0), Vector3(0, 0, -48.6)]):
		return false
	await clear_room()
	for tries in 6:
		if f.done("kite"):
			break
		if f.here != "quiet":
			return false
		if ember.global_position.y < 26.0:
			await go(Vector3(0, 0, -48.4), 0.6)
			if not f.b_mast.on and not await mend(f.b_mast):
				return false
			await take_off(Vector3(0, 0, -56.0), true)
			if not await land(Vector3(0, 26.55, -56.0), 10.0):
				await wait(2.0)
				continue
		if await climb_to(Vector3(0.2, 0, -57.0), Vector3(3.2, 31.9, -57.4)):
			await use("Take the weather kite", f.kite_it.global_position, 0.9)
		else:
			await wait(1.5)
	return f.done("kite")


func _s_weather() -> bool:
	# out by the way she came: down through the bunk loft's floor is quickest
	if f.here == "quiet":
		await drop(Vector3(0, 0, -47.6), 24.0)
		if f.here == "quiet" and ember.global_position.z < -51.0:
			await wait(1.0)
		await path([Vector3(0, 0, -47.6), Vector3(0, 0, -42.0), Vector3(0, 0, -36.4)])
		await take_off(Vector3(0, 0, -30.0), true)
		release_all()
		await wait(2.6)
	if f.here in ["ropes", "fledge", "bunks"]:
		if not await _back_up():
			return false
	if not f.done("kiteup"):
		if not await use("Look at the kite", f.fly_it.global_position, 0.7):
			return false
	# try the near ones; count; then the two that are wanted
	if not await _shutter(3):
		return false
	await wait(5.0)
	if not await _shutter(3):
		return false
	for lv: int in [0, 2]:
		if f.shutters[lv]["open"]:
			await take_off(Vector3.ZERO, true)
			release_all()
			if lv == 2:
				# from below: ride up as far as the lofts
				await go(Vector3(5.6, 0, 1.0), 0.8)
				if not await windpipe(Vector3(8.4, 12, 1.4), 13.4):
					return false
			else:
				await drop(Vector3(4.0, 0, 3.0), -12.0)
			if not await _shutter(lv):
				return false
	if not await until(func() -> bool: return f.done("hooked"), 14.0, "the hook"):
		return false
	await take_off(Vector3.ZERO, true)
	if not await ride(Vector3.ZERO, 25.4, 16.0) or not await land(Vector3(6.4, 24, -6.2)):
		if not await _back_up():
			return false
	if not await use("Reach for the pin", Vector3(6.2, 0, -6.2), 0.6):
		return false
	return await until(func() -> bool: return f.done("lid") and not ember.frozen, 14.0, "Flick")


func _shutter(level: int) -> bool:
	var it: Interactable = f.shutters[level]["it"]
	var a: float = atan2(it.global_position.z, it.global_position.x)
	# round the ring, not across it
	var p: Vector3 = ember.global_position
	var from: float = atan2(p.z, p.x)
	var d: float = angle_difference(from, a)
	var n: int = maxi(1, int(absf(d) / 0.5))
	for k in range(1, n + 1):
		var b: float = from + d * k / n
		if not await go(Vector3(cos(b) * 8.4, 0, sin(b) * 8.4), 0.8):
			return false
	for i in 3:
		if await use("Shut" if f.shutters[level]["open"] else "Open", it.global_position, 0.8):
			return true
	return false


func _s_shard() -> bool:
	if f.done("aerie_shard") or GameState.shards > 0:
		return true
	# down the shaft to the ground floor, and into the room with the perches
	await path([Vector3(8.4, 0, 0.6)])
	await take_off(Vector3(3.0, 0, 0.6), true)
	release_all()
	await wait(3.0)
	if f.here == "shaft0":
		# (the stair is there for people going to the ground floor)
		await path([Vector3(7.4, 0, 4.0)])
		if not await wind(Vector3.ZERO, 9.3, 47, 240, 0.0):
			return false
	await path([Vector3(3.4, 0, -8.0), Vector3(0, 0, -9.0), Vector3(0, 0, -20.6), Vector3(0, 0, -28.4)])
	for tries in 4:
		if await climb_to(Vector3(0, 0, -30.4), f.spot("fledge", 270, 1.3, 7.3)):
			break
		await go(Vector3(0, 0, -28.4), 0.6)
	if ember.global_position.y < 6.0:
		return false
	var c: Chest = _chest_near(f.spot("fledge", 270, 1.5, 7.3), 1.5)
	if not await use("Open the chest", c.to_global(Vector3(0, 0, 1.0)), 0.4):
		return false
	await drop(Vector3(0, 0, -25.0), 0.0)
	if not await path([Vector3(0, 0, -20.4), Vector3(0, 0, -8.6), Vector3(4.0, 0, -7.4)]):
		return false
	return await windpipe(Vector3(8.4, 36, 0.6), 38.4)


func _s_spur() -> bool:
	if ember.global_position.y < 35.0 and not await windpipe(Vector3(8.4, 36, 0.6), 38.4):
		return false
	if f.here == "shaft4":
		if not await path([Vector3(9.0, 0, 0), Vector3(21.0, 0, 0), Vector3(28.0, 0, 3.0)]):
			return false
	if not await use("Read the board", Vector3(28.8, 0, 3.4), 0.7):
		return false
	for tries in 5:
		if f.here == "spur" and ember.is_on_floor():
			break
		await go(f.CLOUD + Vector3(1.0, 0, -1.0), 0.7)
		if not f.b_out.on and not await mend(f.b_out):
			return false
		await take_off(f.SPUR, true)
		if await land(f.SPUR + Vector3(-1.5, 0, 0), 20.0, 0.14):
			break
		await wait(4.0)
	if not await use("Open the chest", f.chest_k5.to_global(Vector3(0, 0, 1.2)), 0.4):
		return false
	for tries in 5:
		if f.here == "cloud" and ember.is_on_floor():
			break
		await go(f.SPUR + Vector3(-0.4, 0, -0.4), 0.6)
		if not f.b_home.on and not await mend(f.b_home):
			return false
		await take_off(f.CLOUD, true)
		if await land(f.CLOUD + Vector3(3.0, 0, 0), 20.0, 0.14):
			break
		await wait(4.0)
	return f.here == "cloud"


func _s_hush() -> bool:
	if f.boss_state == 3:
		return true
	if f.here == "cloud":
		if not await path([Vector3(27.0, 0, 0.4), Vector3(20.0, 0, 0), Vector3(9.2, 0, 0), Vector3(6.4, 0, -6.4), Vector3(0, 0, -8.8)]):
			return false
	else:
		await path([Vector3(0, 0, -8.8)])
	if not f.done("l_harp"):
		if not await use("Unlock", Vector3(0, 0, -10.6), 0.4):
			return false
		await wait(1.2)
	if not await path([Vector3(1.2, 0, -11.6), Vector3(1.2, 0, -16.4), Vector3(0.6, 0, -19.4)]):
		return false
	if not await until(func() -> bool: return f.boss_state == 1, 4.0, "the Hush"):
		return false
	var h: AerieHush = f.boss
	var c: Vector3 = f.HARP
	var t0 := frames
	var stage_at: Dictionary = {}
	var tally: Array = [0, 0, 0]
	while is_instance_valid(h) and h.hp > 0 and not died and (frames - t0) * DT < 600.0:
		tally = [h.landed, h.bursts, h.bared]
		if OS.get_cmdline_user_args().has("trace") and frames % 60 == 0:
			print("     %5.1f stage %d %-7s t%.1f hp %d windy %.1f cowl %s | she %s v%.1f air %s | core %s" % [(frames - t0) * DT, h.stage, h.state, h._timer, h.hp, h._windy, f.b_great.on, ember.global_position, ember.velocity.y, not ember.is_on_floor(), h._core.global_position])
		if not stage_at.has(h.stage):
			stage_at[h.stage] = (frames - t0) * DT
		var p: Vector3 = ember.global_position
		var d: Vector3 = flat(h.global_position)
		var air: bool = not ember.is_on_floor()
		hold("block", false)
		_jumped = true
		# a ring along the floor: over it
		var ring: bool = h._ring_r > 0.0 and absf(h._ring_r - d.length()) < 1.8 and not air
		if h.state == "bare":
			var k: Vector3 = h._core.global_position
			var dk: Vector3 = flat(k)
			steer(dk)
			hold("move_forward", dk.length() > 0.5)
			if not air:
				hold("jump", frames % 24 < 4)
			elif dk.length() < 1.9 and p.y > k.y - 0.4 and p.y < k.y + 2.4 and err(dk) < 0.7:
				hold("jump", false)
				await tap("attack", 2)
				for i in 24:
					await tick()
			else:
				hold("jump", p.y < k.y + 2.0)
			await tick()
			continue
		if h.state == "burst":
			hold("jump", false)
			steer(d)
			hold("move_forward", d.length() > 3.9 or err(d) > 0.4)
			hold("attack", d.length() < 4.6 and err(d) < 0.6 and not _held.get("attack", false))
			await tick()
			continue
		hold("attack", false)
		var on_it: bool = d.length() < 3.2 and p.y > h.crown_y() - 0.9
		if on_it and not air and h.state != "toss":
			hold("jump", false)
			hold("move_forward", false)
			hold("attack", h._dealt < 3 and frames % 26 < 3)
			await tick()
			continue
		if h.stage == 3:
			if h.state == "pall" and f.b_great.enabled and not f.b_great.on and not f.b_great.busy:
				release_all()
				await mend(f.b_great)
				continue
			# hold on, out of its reach, till the dust is off it
			_stay(c, 12.0, ring)
			await tick()
			continue
		if h.state == "yawn":
			# away from it, as fast as she can
			steer(-d if (p - c).length() < 14.5 else d.cross(Vector3.UP))
			hold("move_forward", true)
			hold("jump", false)
			await tick()
			continue
		if h.state == "full":
			if egg() != null and h._timer < 8.0:
				await hatch()
			else:
				_stay(c, 13.0, ring)
				await tick()
			continue
		if h.stage == 2 and h.state == "float" and egg() == null and not air:
			# an egg on the nearest wind that is blowing; then she stands by, and lets it come to her
			var w: AerieKit.Vent = null
			for q in h.vents:
				if not q.blocked() and (w == null or flat(q.global_position).length() < flat(w.global_position).length()):
					w = q
			var dw: Vector3 = flat(w.global_position) if w else Vector3.ZERO
			if w and dw.length() < 0.9 and dw.length() > 0.35 and err(dw) < 0.5:
				release_all()
				await tap("egg")
				await wait(0.3)
			else:
				steer(dw)
				hold("jump", false)
				hold("move_forward", w != null)
				await tick()
			continue
		if h.stage == 2 and h.state == "float" and egg() != null:
			var out: Vector3 = (egg().global_position - c) * Vector3(1, 0, 1)
			var by: Vector3 = flat(egg().global_position + out.normalized() * 2.2)
			steer(by)
			hold("jump", ring)
			hold("move_forward", by.length() > 0.5)
			await tick()
			continue
		# otherwise: a vent, and up, and onto its neck
		var v: AerieKit.Vent = _best_vent(h)
		if v == null:
			await tick()
			continue
		var dv: Vector3 = flat(v.global_position)
		if v.blocked():
			steer(dv)
			hold("jump", ring)
			hold("move_forward", dv.length() > 1.9 or err(dv) > 0.4)
			hold("attack", dv.length() < 2.5 and err(dv) < 0.6 and frames % 28 < 3)
			await tick()
			continue
		var top: float = h.crown_y()
		if h.stage == 2 and h.state == "flat":
			# it is down, and will not be for long: run in, and jump on it
			steer(d)
			hold("move_forward", d.length() > 1.0)
			if not air:
				hold("jump", d.length() < 5.4 and frames % 24 < 4)
			elif d.length() < 4.8 and ember.velocity.y < 1.5:
				hold("jump", false)
				await tap("attack", 2)
				for i in 30:
					await tick()
			await tick()
			continue
		if h.stage == 2:
			_stay(c, 13.0, ring or (h.state == "drop" and d.length() < 6.0))
			await tick()
			continue
		if air and p.y > top + 1.0 + maxf(0.0, d.length() - 3.0) * 0.32 and not h.state in ["toss", "lift", "shrug"]:
			steer(d)
			hold("move_forward", d.length() > 0.8)
			if d.length() < 2.2:
				hold("jump", false)
				await tap("attack", 2)
				for i in 50:
					await tick()
					if ember.is_on_floor():
						break
				continue
			hold("jump", true)
			if p.y < top + 1.2 and can_beat():
				await beat()
		else:
			steer(dv)
			hold("move_forward", dv.length() > 0.6)
			if not air:
				hold("jump", ring or (dv.length() < 1.3 and frames % 24 < 4))
			else:
				hold("jump", true)
				if dv.length() < 1.6 and p.y > v.global_position.y + 9.0 and p.y < top + 4.5 and can_beat() and ember.velocity.y < 0.6:
					await beat()
		await tick()
	release_all()
	if died:
		return false
	print("   the Hush: %.0f s (second stage at %.0f, third at %.0f): %d landings on its neck, %d hatched inside it, %d times stripped" % [(frames - t0) * DT, stage_at.get(2, -1.0), stage_at.get(3, -1.0), tally[0], tally[1], tally[2]])
	await wait(4.0)
	return f.boss_state == 3


## The vent to use: an open one that is not under the thing; if none is open, the nearest to clear.
func _best_vent(h: AerieHush) -> AerieKit.Vent:
	var best: AerieKit.Vent = null
	var bs := 1e9
	for v in h.vents:
		var s: float = flat(v.global_position).length() + (14.0 if v.blocked() else 0.0)
		if Vector2(v.global_position.x - h.global_position.x, v.global_position.z - h.global_position.z).length() < 4.4:
			s += 20.0
		if s < bs:
			bs = s
			best = v
	return best


func _stay(c: Vector3, r: float, ring: bool) -> void:
	var o: Vector3 = (ember.global_position - c) * Vector3(1, 0, 1)
	var side: Vector3 = o.normalized().cross(Vector3.UP)
	steer(side + o.normalized() * clampf((r - o.length()) * 0.5, -1.0, 1.0))
	hold("move_forward", true)
	hold("jump", ring)


func _s_out() -> bool:
	if not await path([Vector3(6.0, 0, -40.0), Vector3(1.0, 0, -46.6), Vector3(0, 0, -52.0), Vector3(0, 0, -56.0)]):
		return false
	if not await use("Take the medallion", Vector3(0, 0, -60.2), 0.4):
		return false
	await wait(0.6)
	if not Medal.has("aerie"):
		problem("the medallion is not hers")
	if not await path([Vector3(1.8, 0, -61.0), Vector3(1.8, 0, -64.6)]):
		return false
	if not await use("Look at the mural", Vector3(0, 0, -67.0), 0.7):
		return false
	if not await use("Step out", f.exit_it.global_position, 0.8):
		return false
	return GameState.flag("aerie_done")
