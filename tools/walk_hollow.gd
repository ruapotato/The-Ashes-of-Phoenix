extends Node
## Plays the Hollow the way a person does: ONE continuous run, real input actions only, no teleporting
## and no healing by the test. The bot steers the camera and holds "forward", jumps, glides, shields, swings,
## throws bolts, goes to ash, sets the egg down and burns up to it, mends things and lets them go, and presses "interact" when a prompt shows.
##
##   ./godot --headless --fixed-fps 60 --path . res://tools/walk_hollow.tscn -- play

const DT := 1.0 / 60.0
const ElitePlay := preload("res://tools/elite_play.gd")
const FoePlay := preload("res://tools/foe_play.gd")
const READ_FRAMES := 24

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: TheHollow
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
var _hearts := 10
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
		if is_instance_valid(e) and not (e as Node).is_queued_for_deletion() and not (e as Node).get_meta("held", false) and not e is HollowKing and not e is HollowOther and not _left.has(e.get_instance_id()) and not FoePlay.leave_be(e, ember):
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
	await wait(0.26)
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


# ====================================================================== wings, winds and fire

## Throws a bolt at something: turns to it behind the shield, then taps the wand.
func bolt_at(at: Vector3, wait_: float = 0.7) -> void:
	await aim(at)
	for i in 60:
		if ember._flare_cd <= 0.0:
			break
		await tick()
	await tap("flare", 2)
	await wait(wait_)


func shoot(from: Vector3, at: Vector3, until_: Callable, tries: int = 5) -> bool:
	for n in tries:
		if until_.call():
			return true
		if not await go(from + Vector3(0.15 * n, 0, 0), 0.3):
			return false
		await bolt_at(at)
	if until_.call():
		return true
	problem("could not hit %s from %s" % [at, from])
	return false


## Up a draught as ash, and over to `to` when she is `up` high.
func ride(at: Vector3, to: Vector3, up: float) -> bool:
	for tries in 4:
		if not await go(at, 0.35):
			return false
		await wait(0.3)
		for i in 120:
			if ember._ash_cd <= 0.0 and ember.is_on_floor():
				break
			await tick()
		await tap("ash", 2)
		_jumped = true
		for i in 110:
			steer(flat(to))
			hold("move_forward", ember.global_position.y > up)
			await tick()
			if i % 10 == 0 and OS.get_cmdline_user_args().has("trace"):
				print("      ", i, " ", ember.global_position, " v ", ember.velocity.y, " ash ", ember._ash)
			if ember._ash <= 0.0 and ember.is_on_floor():
				break
		release_all()
		await wait(0.4)
		if ember.global_position.y > up - 0.9 and await go(to, 0.8, 3.0, true):
			return true
		if ember.global_position.y > up - 0.9:       # on the sill of it, outside the bars: once more
			await ash_to(to)
			if await go(to, 0.8, 3.0, true):
				return true
		print("   the draught let her down at ", ember.global_position)
	problem("could not ride up to %s (she is at %s)" % [to, ember.global_position])
	return false


## Runs off, jumps, opens her wings, beats them as often as `beats` when she gets low, and comes down at `to`.
func fly(to: Vector3, beats: int = 0, from_edge: bool = true, near: float = 1.0, limit: float = 16.0, rise: bool = false) -> bool:
	var t0 := frames
	var up := not from_edge
	var left := beats
	var press_ := 0
	if up:
		hold("jump", true)
	while (frames - t0) * DT < limit and not died:
		var d: Vector3 = flat(to)
		steer(d)
		hold("move_forward", d.length() > 0.4 and not (rise and ember.global_position.y < to.y + 0.25))
		if not up:
			var q := PhysicsRayQueryParameters3D.create(ember.global_position + d.normalized() * 0.6 + Vector3(0, 0.4, 0), ember.global_position + d.normalized() * 0.6 - Vector3(0, 0.9, 0), 1)
			if ember.is_on_floor() and ember.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				hold("jump", true)
				up = true
				t0 = frames
		else:
			if ember.is_on_floor() and frames - t0 > 12:
				break
			if press_ > 0:
				press_ -= 1
				hold("jump", press_ == 0)
			else:
				var want: bool = d.length() > near or ember.global_position.y < to.y + 0.3
				if ember.beats > 3 - left and ember._open_t > 0.25 and ember._beat_t > 0.34 and ember.velocity.y < 0.5 and ember.global_position.y < to.y + (2.0 if rise else 1.2):
					press_ = 3
					hold("jump", false)
				else:
					hold("jump", want)
		if (frames - t0) % 12 == 0 and OS.get_cmdline_user_args().has("trace"):
			print("      fly ", ember.global_position, " vy %.1f beats %d left %d open %.2f floor %s jump %s" % [ember.velocity.y, ember.beats, left, ember._open_t, ember.is_on_floor(), _held.get("jump", false)])
		_jumped = true
		await tick()
	release_all()
	await wait(0.2)
	var fine: bool = flat(to).length() < 4.0 and absf(ember.global_position.y - to.y) < 2.0
	if not fine:
		print("   flight to ", to, " ended at ", ember.global_position)
	return fine


func breathe_in() -> bool:
	if ember.breath_left >= 1.0:
		return true
	var best := Vector3.INF
	for s in f.sighs:
		if f.room_at(s) == f.here:
			best = s
	if best != Vector3.INF:
		await go(best, 0.6)
	return await until(func() -> bool: return ember.breath_left >= 1.0, 80.0, "her breath")


# ====================================================================== the walk

const Y1 := 40.0
const Y2 := 30.0
const Y3 := 20.0
const Y4 := 10.0
const Y5 := 0.0
const Y6 := -12.0
const PIT := Vector3(0, -12, -58)


func _walk() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	ember = main.player
	rig = main.rig
	GameState.new_game()
	GameState.time_scale = 0.0
	for id: String in ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle", "updraft", "breath"]:
		GameState.items[id] = true
	GameState.max_hearts = 10
	GameState.heal_full()
	GameState.clear_all_messages()
	main.area.queue_free()
	main.area = null
	await get_tree().process_frame
	await get_tree().process_frame
	f = TheHollow.new()
	f.name = "Area"
	main.area = f
	main.area_name = "thehollow"
	main.add_child(f)
	main._apply_mood("dungeon")
	var sp: Array = f.spawn_for("")
	ember.global_position = sp[0]
	ember.rotation.y = sp[1]
	_was = ember.global_position
	_hearts = GameState.hearts
	var from_ := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("from="):         # (to try one stretch by itself: she is put at its beginning)
			from_ = int(a.substr(5))
	if from_ > 1:
		await _start_at(from_)
	var plan: Array = [
		["1  Under the Roost, the First Ledge", _s_ledge1], ["2  The Hall: two lamps, the draught, key 1, coal", _s_hall],
		["3  The Cloakroom: the empty peg", _s_cloak], ["4  The Bars: both sides at once", _s_bars],
		["5  The first stair; the Font", _s_font], ["6  The Cold Forge: three pairs of hands, key 2, coal", _s_forge],
		["7  The Second Ledge, the Quiet Room (shard), across the dark", _s_across], ["8  The Third Ledge, the Swept Room", _s_ledge3],
		["9  The Nest: the balance, key 3, coal", _s_nest], ["10 The Gate, coal", _s_gate],
		["11 The Likenesses", _s_likeness], ["12 THE OTHER ONE", _s_other], ["13 The Candle, the Landing", _s_candle],
		["14 The Long Glass: three of her, key 4", _s_glass], ["15 The Still Air: three winds, coal", _s_air],
		["16 The Fourth Ledge", _s_ledge4], ["17 The Stair with no bottom, coal", _s_loop], ["18 The Kin", _s_kin],
		["19 The Warm Room: under the wall", _s_warm], ["20 Hearthvale, and Home", _s_village],
		["21 The ring of seven, and down", _s_leap], ["22 THE HOLLOW KING", _s_king]]
	var whole := true
	for st: Array in plan.slice(from_ - 1):
		stage = st[0]
		print("---- ", stage, "   (hearts ", GameState.hearts, ")")
		var t0 := frames
		var r0: float = read_s
		var h0: int = GameState.hearts
		var ok := false
		for attempt in 5:
			died = false
			ok = await (st[1] as Callable).call()
			release_all()
			if not died:
				break
			print("   she fell; trying again from ", ember.global_position)
			died = false
			await wait(1.0)
		rows.append("%s  %-58s hearts %d -> %d  %5.0f s + %3.0f s reading" % ["PASS" if ok else "FAIL", stage, h0, GameState.hearts, (frames - t0) * DT, read_s - r0])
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
	print("hearts lost: %d   put back: %d   deaths: %d %s" % [lost, thrown, deaths.size(), str(deaths)])
	print("problems: %d" % problems.size())
	for p: String in problems:
		print("   ", p)
	print("RESULT: %s" % ("WALK COMPLETE" if whole else "WALK INCOMPLETE"))


## What is done, and where she stands, at the start of each stretch. Only for trying one by itself.
const STARTS: Dictionary = {
	6: [11, Vector3(22.0, 30.1, -86.0), []], 7: [13, Vector3(28.0, 30.1, -66.0), []], 8: [14, Vector3(-24.0, 20.1, -58.0), []], 9: [15, Vector3(-22.0, 20.1, -31.0), []],
	10: [17, Vector3(-28.0, 20.1, -58.0), ["k3"]], 11: [16, Vector3(-9.0, 20.1, -88.0), ["k3"]], 12: [18, Vector3(12.0, 20.1, -87.0), []], 13: [19, Vector3(26.0, 20.1, -80.0), []],
	14: [19, Vector3(23.4, 10.1, -60.0), []], 15: [22, Vector3(28.0, 10.1, -41.0), []], 16: [23, Vector3(6.0, 10.1, -31.0), []], 17: [24, Vector3(-21.4, 10.1, -31.0), []],
	18: [25, Vector3(-28.0, 0.1, -40.0), []], 19: [26, Vector3(-29.0, 0.1, -81.0), []], 20: [26, Vector3(-8.0, 0.1, -87.0), []], 21: [26, Vector3(3.0, 0.1, -86.0), []], 22: [26, Vector3(0, 0.1, -79.0), ["great"]]}
const ORDER: Array = ["ledge1", "hall_fire", "k1", "l1", "cloak", "bars", "font", "m_hall", "m_shrine", "x", "x", "k2", "l2", "ledge2", "ledge3", "gate", "m_forge", "k3", "l3", "other", "glass", "k4", "ledge4", "l4", "stair", "kin"]


func _start_at(n: int) -> void:
	var e: Array = STARTS[n]
	var rec: Dictionary = {}
	for m: String in ORDER.slice(0, int(e[0])):
		rec[m] = true
	for m: String in e[2]:
		rec[m] = true
	if n == 9:
		rec.erase("k3")
	if n >= 7:
		rec["m_forge"] = true
	if n >= 10:
		rec["m_nest"] = true
	if n == 10:
		rec.erase("gate")
	if n >= 11:
		rec["m_gate"] = true
	if n >= 16:
		rec["m_aerie"] = true
	if n >= 18:
		rec["m_stair"] = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			rec["king" + a.substr(5)] = true
	GameState.flags["dng_thehollow"] = rec
	GameState.flags["hollow_leaving"] = true
	main.area.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	f = TheHollow.new()
	main.area = f
	main.add_child(f)
	main._apply_mood("dungeon")
	GameState.clear_all_messages()
	ember.global_position = e[1]
	ember.velocity = Vector3.ZERO
	_was = ember.global_position
	for i in 20:
		await get_tree().physics_frame


func _s_ledge1() -> bool:
	await wait(0.4)
	if not await use("Look at the root", Vector3(-2.0, 0, -12.6)):
		return false
	if not await path([Vector3(0, 0, -14.0), Vector3(0, 0, -18.0), Vector3(0, 0, -22.0)]):
		return false
	await clear_room()
	return await use("Look down", Vector3(0, 0, -42.0))


func _s_hall() -> bool:
	if not await path([Vector3(0, 0, -36.0), Vector3(9.5, 0, -31.0), Vector3(18.0, 0, -31.0)]):
		return false
	await clear_room()
	if not await use("Read what", Vector3(22.9, 0, -36.8)):
		return false
	if not await shoot(Vector3(31.0, 0, -35.2), Vector3(35.8, 0, -35.2), func() -> bool: return f.hang[0].lit):
		return false
	if not await shoot(Vector3(31.0, 0, -26.8), Vector3(35.8, 0, -26.8), func() -> bool: return f.hang[1].lit):
		return false
	await wait(4.2)                  # the gallery comes down to her
	if not f._gallery_bars.is_empty() or f.gallery.position.y > -5.0:
		return false
	if not await path([Vector3(36.4, 0, -31.0), Vector3(39.6, 0, -31.0)]):
		return false
	if not f.done("k1") and not await chest(f.chest_k1):
		return false
	if not await shoot(Vector3(39.9, 0, -31.2), f.coals["hall"].global_position, func() -> bool: return f.right("hall")):
		return false
	await wait(4.0)
	return await path([Vector3(39.0, 0, -31.0), Vector3(26.0, 0, -31.0), Vector3(13.33, 0, -31.0), Vector3(0, 0, -29.0)])


func _s_cloak() -> bool:
	if not f.done("l1"):
		if not await use("Unlock", Vector3(-12.52, 0, -31.0)):
			return false
		await opened(f.lock_cloak)
	if not await path([Vector3(-14.12, 0, -31.0), Vector3(-18.6, 0, -31.0)]):
		return false
	if not await use("Read what", Vector3(-29.1, 0, -36.8)):
		return false
	if not f.done("cloak"):
		if not await lay(Vector3(-27.0, 0, -34.4), Vector3(-26.0, 0, -31.0)):
			return false
		if not await go(f.peg.global_position, 0.3):
			return false
		await wait(0.8)
		if not await hatch():
			return false
		if not await until(func() -> bool: return f.is_open(f.cloak_door), 3.0, "the cloakroom door"):
			return false
	await wait(3.0)
	# take back what she left: it is only polite
	if f.leaving != null:
		await use("Take it back", f.peg.global_position + Vector3(-1.0, 0, -0.6), 0.5)
	return await path([Vector3(-27.0, 0, -38.4), Vector3(-27.0, 0, -42.81), Vector3(-27.0, 0, -46.0)])


func _s_bars() -> bool:
	await clear_room()
	if not await use("Read what", Vector3(-35.3, 0, -51.6)):
		return false
	if not f.done("bars"):
		if not await go(Vector3(-27.6, 0, -53.4)):
			return false
		if not await ash_to(Vector3(-27.6, 0, -60.0)):
			return false
		await clear_room()
		if not await lay(Vector3(-28.0, 0, -65.0), Vector3(-28.0, 0, -59.0)):
			return false
		if not await go(Vector3(-27.6, 0, -59.4)):
			return false
		if not await ash_to(Vector3(-27.0, 0, -53.4)):
			return false
		if not await go(f.bar_plate.global_position, 0.3):
			return false
		await wait(0.8)
		if not await hatch():
			return false
		if not await go(f.bar_plate2.global_position, 0.3):      # ...and herself on the other
			return false
		await wait(0.6)
	await opened(f.bar_door)
	return await path([Vector3(-27.0, 0, -67.6), Vector3(-27.0, 0, -72.48), Vector3(-27.0, 0, -77.0)])


func _s_font() -> bool:
	if f.here != "turn" and f.here != "shrine":
		if not await wind(Vector3(-27, 0, -83), 4.7, 50.0, -292.0, Y2):
			return false
	if not await path([Vector3(-21.6, 0, -84.0), Vector3(-16.57, 0, -84.0), Vector3(-11.6, 0, -84.0)]):
		return false
	await clear_room()
	if not await use("Read what", Vector3(-6.6, 0, -80.7)):
		return false
	if not f.done("font"):
		if not await go(Vector3(-2.6, 0, -87.6)):
			return false
		if not await mend(f.b_font):
			return false
		if not await lay(Vector3(-1.0, 0, -90.4), Vector3(-1.0, 0, -87.0), 0.6):
			return false
		if not await go(f.shutter_plate.global_position, 0.3):
			return false
		if not await until(func() -> bool: return egg() != null and egg().global_position.x > 8.0 and egg().global_position.y < Y2 + 1.0, 14.0, "the egg to go through the wall"):
			return false
		if not await hatch():
			return false
		if not await use("Pull the chain", Vector3(10.0, 0, -93.8), 0.6):
			return false
	if not await shoot(Vector3(10.6, 0, -90.4), f.coals["shrine"].global_position, func() -> bool: return f.right("shrine")):
		return false
	await wait(4.0)
	return await path([Vector3(10.8, 0, -89.0), Vector3(15.93, 0, -89.0), Vector3(20.5, 0, -89.0)])


func _s_forge() -> bool:
	await clear_room()
	if not await use("Read what", Vector3(26.8, 0, -80.7)):
		return false
	if not f.right("forge"):
		for tries in 3:
			if f.fires[0].lit and f.fires[1].lit and f.bellows[0].down and f.bellows[1].down:
				break
			if not await breathe_in():
				return false
			if not await go(f.smith.global_position + Vector3(1.0, 0, -0.6), 0.5, 12.0, true):
				return false
			await tap("breath", 34)
			await wait(1.0)
			if ember.raised == null or not is_instance_valid(ember.raised):
				problem("the smith would not get up")
				return false
			# past the plate, so that he comes to a stop by it
			if not await path([Vector3(25.4, 0, -92.0), Vector3(24.2, 0, -96.2)]):
				return false
			await wait(0.8)
			await tap("breath", 34)
			if not await until(func() -> bool: return f.bellows[0].down, 5.0, "the smith to stand on the bellows"):
				continue
			if not await lay(Vector3(31.0, 0, -94.8), Vector3(29.0, 0, -94.4), 0.6):
				return false
			if not await go(f.bellows[1].global_position, 0.35):
				return false
			await wait(0.2)
			if not await hatch():
				return false
			for n in 4:
				for k in 2:
					if not f.fires[k].lit:
						await bolt_at(f.fires[k].to_global(Vector3(0, 0, 1.1)), 0.25)
		if f.forge_draft == null:
			problem("the flue does not draw")
			return false
		if not await ride(Vector3(31.0, 0, -99.6), Vector3(31.0, 0, -103.2), Y2 + 5.4):
			return false
		if not f.done("k2") and not await chest(f.chest_k2):
			return false
		if not await shoot(Vector3(30.4, 0, -103.2), f.coals["forge"].global_position, func() -> bool: return f.right("forge")):
			return false
		await wait(4.0)
		if not await go(Vector3(31.0, 0, -102.4)):
			return false
		await ash_to(Vector3(31.0, 0, -97.6))
		await wait(1.0)
	if not f.done("l2"):
		if not await use("Unlock", Vector3(31.0, 0, -75.86)):
			return false
		await opened(f.lock_ledge2)
	return await path([Vector3(31.0, 0, -72.49), Vector3(31.0, 0, -68.98)])


func _s_across() -> bool:
	await clear_room()
	if not GameState.has_item("hollow_shard2"):
		if not await path([Vector3(31, 0, -47.62), Vector3(31, 0, -45.99), Vector3(31, 0, -42.0)]):
			return false
		await clear_room()
		for n in f.R("quiet").node.get_children():
			if n is Chest:
				await chest(n as Chest)
		if not await path([Vector3(31, 0, -42.0), Vector3(31, 0, -45.99), Vector3(31, 0, -48.6)]):
			return false
	await use("Look down", Vector3(16.6, 0, -58.0))
	for tries in 3:
		if not await go(Vector3(22.0, 0, -58.0)):
			return false
		if await fly(Vector3(-22.0, Y3, -58.0), 0, true, 6.0):
			return true
		if f.here == "ledge3":
			return true
	problem("could not cross the dark")
	return false


func _s_ledge3() -> bool:
	await go(Vector3(-27.0, 0, -58.0), 0.6)
	await clear_room()
	if not await use("Look down", Vector3(-16.6, 0, -58.0)):
		return false
	if not await path([Vector3(-27.0, 0, -56.0), Vector3(-29.0, 0, -46.45), Vector3(-29.0, 0, -44.57), Vector3(-29.0, 0, -41.5)]):
		return false
	await clear_room()
	return await use("Look at the heaps", Vector3(-28.2, 0, -27.6), 0.6)


func _s_nest() -> bool:
	if not await path([Vector3(-18.0, 0, -31.0), Vector3(-14.5, 0, -31.0), Vector3(-10.5, 0, -31.6)]):
		return false
	await clear_room()
	if not await use("Read what", Vector3(-2.0, 0, -38.2)):
		return false
	for tries in 3:
		if f.done("k3"):
			break
		if f.leaving != null:
			await up_on(f.pan_a.global_position)
			await tap("interact", 2)
			await go(Vector3(-1.0, 0, -33.4), 0.5, 5.0, true)
			await until(func() -> bool: return f.pan_b.position.y < Y3 + 0.4, 9.0, "the perch to come down")
		# the egg on the perch
		if not await go(Vector3(4.4, 0, -33.0), 0.4):
			return false
		if not await up_on(f.pan_b.global_position):
			return false
		if not await lay(f.pan_b.global_position, f.pan_b.global_position + Vector3(0, 0, -0.5), 1.0):
			return false
		if not await drop(Vector3(1.4, 0, -33.0), Y3):
			return false
		# herself in the nest
		if not await up_on(f.pan_a.global_position):
			return false
		if not await until(func() -> bool: return f.pan_b.position.y > Y3 + 7.1, 8.0, "the perch to go up"):
			return false
		if not await hatch():
			return false
		if await fly(Vector3(0.4, Y3 + 12.4, -25.2), 3, false, 0.6, 16.0, true):
			if not await chest(f.chest_k3):
				return false
		else:
			await go(Vector3(0, 0, -34.0), 1.0, 8.0, true)
	if not f.done("k3"):
		problem("no key from the nest")
		return false
	if not await shoot(Vector3(-0.6, 0, -24.8), f.coals["nest"].global_position, func() -> bool: return f.right("nest")):
		return false
	await wait(4.0)
	if not await drop(Vector3(-6.4, 0, -33.6), Y3):
		return false
	return await path([Vector3(-10.5, 0, -31.0), Vector3(-14.5, 0, -31.0), Vector3(-20.0, 0, -31.0), Vector3(-29.0, 0, -41.9), Vector3(-29.0, 0, -44.84), Vector3(-29.0, 0, -48.3)])


## Up on to something about a metre high, by a run and a jump.
func up_on(at: Vector3) -> bool:
	for tries in 5:
		var t0 := frames
		while (frames - t0) * DT < 4.0:
			var d: Vector3 = flat(at)
			steer(d)
			hold("move_forward", d.length() > 0.35)
			hold("jump", ember.is_on_floor() and ember.global_position.y < at.y - 0.12 and d.length() < 3.4 and not _held.get("jump", false) or not ember.is_on_floor() and ember.velocity.y > 0.0)
			_jumped = true
			await tick()
			if ember.is_on_floor() and d.length() < 1.0 and ember.global_position.y > at.y - 0.3:
				release_all()
				await wait(0.2)
				return true
		release_all()
		await go(at + Vector3(0, 0, -4.0), 0.6, 5.0, true)
	problem("could not get up on %s" % at)
	return false


func _s_gate() -> bool:
	if not f.done("gate"):
		for tries in 4:
			if not await path([Vector3(-29.0, 0, -68.7), Vector3(-29.0, 0, -72.61), Vector3(-28.0, 0, -78.0)]):
				return false
			if tries == 0:
				await use("Read what", Vector3(-25.0, 0, -78.2), 0.5)
			if not await lay(Vector3(-28.0, 0, -81.4), Vector3(-28.0, 0, -78.0), 0.6):
				return false
			if not await path([Vector3(-29.0, 0, -73.21), Vector3(-29.0, 0, -68.7)]):
				return false
			await until(func() -> bool: return f.gate_open > 0.98, 4.0, "the gate to go up")
			Input.action_press("egg")
			for i in 3:
				await tick()
			Input.action_release("egg")
			_jumped = true
			for i in 160:
				steer(Vector3(0, 0, -1))
				hold("move_forward", not ember.hatching)
				_jumped = true
				await tick()
				if ember.global_position.z < -84.0:
					break
			release_all()
			if ember.global_position.z < -83.6:
				break
		if ember.global_position.z > -83.6:
			problem("could not get under the gate")
			return false
		if not await use("Tell her", Vector3(-28.0, 0, -85.2), 0.6):
			return false
	if not await shoot(Vector3(-28.4, 0, -90.4), f.coals["gate"].global_position, func() -> bool: return f.right("gate")):
		return false
	await wait(4.0)
	return await path([Vector3(-20.0, 0, -88.0), Vector3(-15.35, 0, -88.0), Vector3(-11.0, 0, -88.0)])


func _s_likeness() -> bool:
	await clear_room()
	var r: HeartwoodKit.Room = f.R("likeness")
	for i in [2, 5, 7]:
		var a: float = deg_to_rad(208.0 + i * 21.0) if i < 7 else deg_to_rad(90.0)
		var t: Transform3D = f.wall_spot(r, a, 0.42, 0.0)
		await use("Look at the mural", t * Vector3(0, 0, 1.7), 0.5)
	if not f.done("l3"):
		if not await use("Unlock", Vector3(13.4, 0, -88.0)):
			return false
		await opened(f.lock_black)
	return await path([Vector3(14.5, 0, -88.0)])


func _s_other() -> bool:
	if f.done("other"):
		return true
	if not await path([Vector3(15.61, 0, -88.0), Vector3(21.5, 0, -87.6), Vector3(23.1, 0, -88.4)]):
		return false
	if not await until(func() -> bool: return f.other_state == 1, 4.0, "the other one to turn round"):
		return false
	var o: HollowOther = f.other
	var t0 := frames
	var trick := 0
	while (frames - t0) * DT < 260.0 and not died:
		if not is_instance_valid(o) or o.state == "over" or f.other_state == 2:
			break
		var d: Vector3 = flat(o.global_position)
		hold("block", false)
		hold("egg", false)
		var mine: PhoenixEgg = PhoenixEgg.out(get_tree())
		if o.open_():
			steer(d)
			hold("move_forward", d.length() > 1.3 or err(d) > 0.4)
			hold("attack", d.length() < 2.1 and err(d) < 0.7 and not _held.get("attack", false))
		elif o.state in ["swing_up", "swing"] and d.length() < 4.2:
			hold("attack", false)
			steer(d)
			hold("move_forward", err(d) > 0.25)
			hold("block", true)
		elif o.state in ["leap_up", "leap", "air", "dive_up", "dive"]:
			hold("attack", false)
			var side: Vector3 = d.cross(Vector3.UP).normalized()
			var c: Vector3 = flat(f.BLACK)
			steer(side if side.dot(c) > 0.0 or c.length() < 6.0 else -side)
			hold("move_forward", true)
		elif ember.hatching or o._copy != "":
			hold("attack", false)
			hold("move_forward", false)
		elif mine == null and o.grey == null:
			# her egg down first: she will copy it
			hold("attack", false)
			hold("move_forward", false)
			if ember.is_on_floor():
				hold("egg", frames % 2 == 0)
				trick += 1
		elif o.grey != null and is_instance_valid(o.grey):
			# break the copy
			var g: Vector3 = flat(o.grey.global_position)
			steer(g)
			hold("move_forward", g.length() > 1.0 or err(g) > 0.4)
			hold("attack", g.length() < 1.6 and err(g) < 0.6 and not _held.get("attack", false))
		elif mine != null:
			# and then be born out of her own: she burns too, with nothing to come back out of
			hold("attack", false)
			var from_egg: Vector3 = ember.global_position - mine.global_position
			if Vector2(from_egg.x, from_egg.z).length() < 2.2:
				steer(flat(ember.global_position + Vector3(from_egg.x, 0, from_egg.z).normalized() * 3.0))
				hold("move_forward", true)
			else:
				hold("move_forward", false)
				hold("egg", frames % 2 == 0)
		else:
			hold("attack", false)
			steer(-d if d.length() < 4.0 else d)
			hold("move_forward", d.length() < 4.0 or d.length() > 6.5)
		await tick()
	release_all()
	if died:
		return false
	if f.other_state != 2:
		problem("the other one is still standing: hp %d part %d %s" % [o.hp, o.stage, o.state])
		return false
	print("   the other one: %.0f s, %d of her eggs broken, %d times down in ash, %d parried" % [(frames - t0) * DT, o.broken, o.ashen_n, o.parried])
	await wait(2.0)
	return true


func _s_candle() -> bool:
	if not await path([Vector3(31.5, 0, -82.0), Vector3(28.0, 0, -74.0), Vector3(28.0, 0, -68.6), Vector3(28.0, 0, -64.0)]):
		return false
	if not await use("Look at the candle", Vector3(25.4, 0, -62.0), 0.5):
		return false
	if not await wind(Vector3(28, 0, -58), 4.7, 322.0, 600.0, Y4):
		return false
	return await path([Vector3(23.4, 0, -60.0)])


func _s_glass() -> bool:
	if not await path([Vector3(24.0, 0, -63.0), Vector3(28.0, 0, -65.4), Vector3(28.0, 0, -71.0), Vector3(28.0, 0, -77.2)]):
		return false
	if not await use("Read what", Vector3(32.0, 0, -80.6), 0.6):
		return false
	for tries in 4:
		if f.done("glass"):
			break
		await path([Vector3(28.0, 0, -77.4), Vector3(28.0, 0, -71.0)])       # (so that she begins again from the wall)
		await go(Vector3(28.0, 0, -69.0), 0.4)
		if not await go(Vector3(28.0, 0, -76.9), 0.3):
			return false
		if not await lay(HollowLower.P_TWO, Vector3(28.0, 0, -76.6), 0.7):
			return false
		if not await go(Vector3(28.4, 0, -76.8), 0.3):
			return false
		if not await path([Vector3(30.0, 0, -79.0)]):
			return false
		if not await go(Vector3(HollowLower.P_HERS.x, 0, 2.0 * HollowLower.GLASS_Z - HollowLower.P_HERS.z), 0.25):
			return false
		await wait(0.2)
		if not f.trio[2].down:
			print("   she is not on her mark: ", f.echo.global_position)
			continue
		if not await ash_to(HollowLower.P_ONE):
			return false
		await wait(0.2)
		if not f.trio[0].down:
			print("   not on the far mark: ", ember.global_position)
			continue
		if not await hatch():
			return false
		await wait(0.4)
	if not f.done("glass"):
		problem("three marks were never down together")
		return false
	await wait(2.2)
	if not f.done("k4") and not await chest(f.chest_k4):
		return false
	return await path([Vector3(28.0, 0, -78.0), Vector3(28.0, 0, -71.0), Vector3(28.0, 0, -65.0), Vector3(31.4, 0, -62.4), Vector3(32.4, 0, -58.0), Vector3(31.0, 0, -53.2), Vector3(28.0, 0, -50.6), Vector3(28.0, 0, -44.0)])      # (round by the east, under the stair)


func _s_air() -> bool:
	if not await go(Vector3(28.0, 0, -39.4)):
		return false
	await clear_room()
	if not await use("Read what", Vector3(31.6, 0, -37.6), 0.6):
		return false
	for tries in 5:
		if f.right("aerie"):
			break
		if not f.gale_bridge.awake:
			if not await path([Vector3(34.6, 0, -36.8), Vector3(35.9, 0, -35.6), Vector3(35.9, 0, -31.0), Vector3(35.6, 0, -26.6), Vector3(32.6, 0, -23.4)]):
				return false
		await bolt_at(f.knot_blue.global_position, 0.9)
		await go(Vector3(32.4, 0, -23.2), 0.4)
		await bolt_at(f.knot_red.global_position, 0.6)
		if not f.gale_top.awake or not f.gale_lift.awake:
			print("   a knot was missed: ", f.gale_top.awake, f.gale_lift.awake)
			await wait(1.0)
			continue
		if not await go(Vector3(34.0, 0, -24.4), 0.4):
			return false
		var t0 := frames
		hold("jump", true)
		while (frames - t0) * DT < 12.0:
			var p: Vector3 = ember.global_position
			var d: Vector3 = flat(f.PILLAR)
			if p.y < Y4 + 11.7 and frames - t0 < 330:
				steer(flat(f.LIFT))
				hold("move_forward", flat(f.LIFT).length() > 0.5)
			else:
				steer(d)
				hold("move_forward", d.length() > 0.5)
				hold("jump", d.length() > 1.0)
			_jumped = true
			await tick()
			if ember.is_on_floor() and frames - t0 > 60:
				break
		release_all()
		await wait(0.3)
		if ember.global_position.y > Y4 + 10.6:
			await bolt_at(f.coals["aerie"].global_position, 0.5)
			if not f.right("aerie"):
				await go(f.PILLAR + Vector3(1.0, 0, 0.6), 0.3, 3.0, true)
				await bolt_at(f.coals["aerie"].global_position, 0.5)
		else:
			print("   the wind put her down at ", ember.global_position)
			await until(func() -> bool: return ember.is_on_floor() and not f.gale_bridge.awake, 20.0, "the winds to stop again")
	if not f.right("aerie"):
		problem("the still air never came right")
		return false
	await wait(4.0)
	if ember.global_position.y > Y4 + 5.0:
		await go(f.PILLAR + Vector3(0.4, 0, -1.2), 0.3, 4.0, true)
		await fly(Vector3(19.0, Y4, -34.0), 0, true, 2.0)
	await until(func() -> bool: return ember.is_on_floor(), 8.0, "her feet on something")
	# (blown off, and handed back at the way in: then it is round by the shelf, not straight over the drop)
	if ember.global_position.z < -35.5 and not await path([Vector3(27.6, 0, -38.9), Vector3(24.2, 0, -37.8), Vector3(21.3, 0, -35.4)]):
		return false
	return await path([Vector3(18.6, 0, -31.0), Vector3(13.0, 0, -31.0), Vector3(7.0, 0, -31.0)])


func _s_ledge4() -> bool:
	await clear_room()
	if f.here == "air":              # (the moths had her back through the doorway: walk round to it, not at the wall)
		if not await path([Vector3(19.4, 0, -33.0), Vector3(18.6, 0, -31.0), Vector3(14.5, 0, -31.0), Vector3(10.0, 0, -31.0)]):
			return false
	if not await use("Look down", Vector3(0, 0, -42.0)):
		return false
	if not await path([Vector3(0, 0, -32.0), Vector3(-10.4, 0, -31.0)]):
		return false
	if not f.done("l4"):
		if not await use("Unlock", Vector3(-13.86, 0, -31.0)):
			return false
		await opened(f.lock_stair)
	return await path([Vector3(-15.58, 0, -31.0), Vector3(-21.4, 0, -31.0)])


## Round and round a stair about c, up or down, until `stop`.
func round_and_round(c: Vector3, r: float, sgn: float, stop: Callable, seconds: float) -> void:
	for i in int(seconds * 60.0):
		var p: Vector3 = ember.global_position
		var b: float = atan2(p.z - c.z, p.x - c.x) + sgn * 0.34
		steer(Vector3(c.x + cos(b) * r - p.x, 0, c.z + sin(b) * r - p.z))
		hold("move_forward", true)
		_jumped = true
		await tick()
		if stop.call() or died:
			break
	release_all()
	await wait(0.15)


func _s_loop() -> bool:
	var c := Vector3(-28, 0, -31)
	if not f.done("stair"):
		if not await use("Read what", Vector3(c.x + cos(0.62) * 6.4, 0, c.z + sin(0.62) * 6.4 - 0.6), 0.7):
			return false
		if not await go(Vector3(c.x + 6.2, 0, c.z - 0.4), 0.4):
			return false
		if not await go(Vector3(c.x + 4.0, 0, c.z + 0.6), 0.4):
			return false
		await round_and_round(c, 3.9, 1.0, func() -> bool: return f.loops >= 5, 60.0)
		if f.loops < 5:
			problem("went round %d times" % f.loops)
			return false
		await wait(0.5)
		await tap("egg")
		await wait(0.4)
		if egg() == null:
			problem("could not leave the egg on the stair")
			return false
		await round_and_round(c, 3.9, -1.0, func() -> bool: return ember.global_position.y > Y4 - 0.25, 40.0)
		if not await go(Vector3(c.x + 6.8, 0, c.z - 1.6), 0.6, 8.0):
			return false
		await wait(0.4)
		if not await hatch():
			return false
		await wait(0.4)
		if not f.done("stair"):
			problem("the stair does not know that somebody is waiting")
			return false
	if ember.global_position.y > Y4 - 0.6:
		await go(Vector3(c.x + 4.0, 0, c.z + 0.6), 0.4)
	await round_and_round(c, 3.9, 1.0, func() -> bool: return ember.global_position.y < Y5 + 0.15, 40.0)
	if f.here != "foot":
		problem("no bottom: %s" % ember.global_position)
		return false
	if not await shoot(Vector3(-24.4, 0, -30.8), f.coals["stair"].global_position, func() -> bool: return f.right("stair")):
		return false
	await wait(4.0)
	return await path([Vector3(-22.0, 0, -31.6), Vector3(-23.4, 0, -36.0), Vector3(-28.0, 0, -37.8), Vector3(-28.0, 0, -44.0)])


func _s_kin() -> bool:
	if f.done("kin"):
		return true
	if not await path([Vector3(-28.0, 0, -45.4), Vector3(-29.6, 0, -51.0)]):
		return false
	await wait(0.6)
	if ember.breath_left >= 1.0:       # (the man with the spear would rather be on this side)
		await go(Vector3(-41.5, 0, -54.1), 0.8, 5.0, true)
		await tap("breath", 34)
	for i in 6:
		await fight(18.0, 60.0)
		await wait(1.0)
		if f.done("kin") or died:
			break
	if died:
		return false
	if not f.done("kin"):
		problem("the kin are still there: %d" % f.alive(f._kin))
		return false
	await clear_room()
	return await path([Vector3(-28.0, 0, -72.0), Vector3(-28.0, 0, -76.07), Vector3(-29.0, 0, -80.6)])


func _s_warm() -> bool:
	if not await use("Put your hand in", Vector3(-27.0, 0, -88.0), 0.5):
		return false
	steer(Vector3(1, 0, 0))
	hold("move_forward", true)
	for i in 50:
		await tick()
	hold("block", true)
	for i in 420:
		steer(Vector3(-9.0 - ember.global_position.x, 0, -88.0 - ember.global_position.z))
		_jumped = true
		await tick()
		if ember.global_position.x > -13.4:
			break
	hold("block", false)
	hold("jump", true)
	for i in 420:
		steer(Vector3(-6.0 - ember.global_position.x, 0, -88.0 - ember.global_position.z))
		_jumped = true
		await tick()
		if ember.is_on_floor() and not ember.swimming:
			break
	release_all()
	print("   breath left: %.0f s" % ember.breath)
	if f.here != "plaza":
		problem("she did not come up in Hearthvale: %s" % ember.global_position)
		return false
	return true


func _s_village() -> bool:
	await go(Vector3(-6.0, 0, -86.8), 0.6)
	for it in f.folk:
		var at: Vector3 = it.global_position
		await use("Listen", at + (Vector3(0, 0, -88.0) - at).normalized() * 1.3 * Vector3(1, 0, 1), 0.6)
	if not await path([Vector3(6.0, 0, -88.4), Vector3(12.0, 0, -89.0), Vector3(17.0, 0, -89.0), Vector3(23.0, 0, -89.0)]):
		return false
	await use("Look at the bed", Vector3(29.0, 0, -90.4), 0.5)
	await use("Look at the other bed", Vector3(29.2, 0, -87.8), 0.5)
	if not await shoot(Vector3(27.4, 0, -90.2), f.hearth.global_position, func() -> bool: return f.right("home")):
		return false
	await wait(4.0)
	return await path([Vector3(23.0, 0, -89.0), Vector3(17.0, 0, -89.0), Vector3(12.0, 0, -88.0), Vector3(3.6, 0, -85.6)])


func _s_leap() -> bool:
	if not f.done("great"):
		if not await go(Vector3(-0.6, 0, -80.6), 0.6):
			return false
		await wait(2.2)
	if not f.done("great"):
		problem("the ring will not open: %d" % f.coals_lit())
		return false
	return true


func _s_king() -> bool:
	if ember.global_position.y > Y6 + 5.0:
		if not await go(Vector3(0, 0, -77.4), 0.6):
			return false
		if not await fly(Vector3(0, Y6, -66.0), 0, true, 5.0, 14.0):
			await wait(1.5)
	await until(func() -> bool: return f.king_state >= 1, 6.0, "him to get up")
	var k: HollowKing = f.king
	var t0 := frames
	var part_t: Dictionary = {}
	while (frames - t0) * DT < 700.0 and not died and f.king_state == 1:
		part_t[k.phase] = int(part_t.get(k.phase, 0)) + 1
		match k.phase:
			1:
				await _king_one(k)
			2:
				await _king_two(k)
			3:
				await _king_three(k)
			4:
				await _king_four(k)
			_:
				await tick()
	release_all()
	if died:
		return false
	if f.king_state != 2:
		problem("he has not stopped: part %d hp %d %s holders %d" % [k.phase, k.hp, k.state, k.holders])
		return false
	print("   the Hollow King: %.0f s; baked %d, cut down %d, held %d, %d lights put out" % [(frames - t0) * DT, k.bakes, k.falls, k.holds, k.snuffed])
	await wait(1.0)
	for i in 600:
		steer(flat(k.to_global(Vector3(0, 0, 1.4))))
		hold("move_forward", not GameState.prompt_text.begins_with("Take him back"))
		await tick()
		if GameState.prompt_text.begins_with("Take him back"):
			break
	release_all()
	if not GameState.prompt_text.begins_with("Take him back"):
		problem("he cannot be reached: she is at %s, he at %s" % [ember.global_position, k.global_position])
		return false
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	await get_tree().physics_frame
	return f.king_state == 3


func _jump_ring(k: HollowKing) -> bool:
	if k._ring_r < 0.0:
		return false
	var d: float = flat(k._ring.global_position).length()
	return k._ring_r < d and k._ring_r > d - 2.0


func _chop(k: HollowKing) -> void:
	var d: Vector3 = flat(k.global_position)
	steer(d)
	hold("block", false)
	hold("move_forward", d.length() > 1.5 or err(d) > 0.4)
	hold("attack", d.length() < 2.3 and err(d) < 0.8 and not _held.get("attack", false))


func _king_one(k: HollowKing) -> void:
	var d: Vector3 = flat(k.global_position)
	var c: Vector3 = flat(PIT)
	if k.open_():
		_chop(k)
		await tick()
		return
	hold("attack", false)
	if _jump_ring(k) and ember.is_on_floor():
		release_all()
		hold("jump", true)
		for i in 20:
			await tick()
		hold("jump", false)
		return
	if k.state in ["sweep_up", "sweep"] and d.length() < 5.6:
		steer(-d if c.length() < 9.0 or c.dot(-d) > 0.0 else d.cross(Vector3.UP))
		hold("move_forward", true)
		await tick()
		return
	if d.length() < 5.0:
		steer(-d if c.length() < 9.5 or c.dot(-d) > 0.0 else d.cross(Vector3.UP))
		hold("move_forward", true)
		await tick()
		return
	hold("move_forward", false)
	if ember._flare_cd <= 0.0 and k._ring_r < 0.0 and d.length() < 14.0:
		release_all()
		await bolt_at(k.global_position, 0.05)
	else:
		await tick()


func _king_two(k: HollowKing) -> void:
	if k.open_():
		_chop(k)
		await tick()
		return
	hold("attack", false)
	if k.state in ["rise", "tumble"]:
		steer(flat(f.islands[0].position))
		hold("move_forward", flat(f.islands[0].position).length() > 1.0)
		hold("jump", flat(f.islands[0].position).length() < 3.4 and ember.global_position.y < Y6 + 0.7)
		await tick()
		return
	# to the breath that is nearest him and blowing, up it, over, and down on him
	var best: Wind = null
	var bd := 1e9
	for w in f.vents:
		if fposmod(w._t + w.phase, 7.5) > 3.4:
			continue
		var q: float = flat(w.position).length()
		if q < bd:
			bd = q
			best = w
	if best == null:
		# wait on a heap
		var isle: Vector3 = f.islands[0].position
		for b in f.islands:
			if flat(b.position).length() < flat(isle).length():
				isle = b.position
		steer(flat(isle))
		hold("move_forward", flat(isle).length() > 0.7)
		hold("jump", ember.global_position.y < Y6 + 0.7 and flat(isle).length() < 3.2 and fmod(frames * DT, 0.7) < 0.3)
		_jumped = true
		await tick()
		return
	var t0 := frames
	var beats := 3
	var press_ := 0
	while (frames - t0) * DT < 11.0 and not died and k.phase == 2 and not k.state in ["tumble", "fallen"]:
		var p: Vector3 = ember.global_position
		var d: Vector3 = flat(k.global_position)
		_jumped = true
		if ember.is_on_floor():
			if frames - t0 > 200:
				break
			steer(flat(best.position))
			hold("move_forward", flat(best.position).length() > 0.5)
			hold("jump", flat(best.position).length() < 1.4 and not _held.get("jump", false))
		elif p.y < k.global_position.y + 2.2 and flat(best.position).length() < 2.4 and best.strength > 0.3:
			steer(flat(best.position))
			hold("move_forward", flat(best.position).length() > 0.7)
			hold("jump", true)
		else:
			steer(d)
			hold("move_forward", true)
			if d.length() < 2.0 and absf(p.y - k.global_position.y - 1.0) < 2.6:
				hold("jump", false)
				hold("attack", not _held.get("attack", false))
			elif press_ > 0:
				press_ -= 1
				hold("jump", press_ == 0)
			elif beats > 0 and p.y < k.global_position.y + 0.6 and ember._open_t > 0.2 and ember.velocity.y < 1.0:
				beats -= 1
				press_ = 3
				hold("jump", false)
			else:
				hold("jump", p.y < k.global_position.y + 3.0 or d.length() > 1.6)
		await tick()
	release_all()


func _king_three(k: HollowKing) -> void:
	if frames % 30 == 0 and OS.get_cmdline_user_args().has("trace"):
		print("      ", k.state, " %.2f" % k._timer, " he ", k.global_position, " she ", ember.global_position, " egg ", egg().global_position if egg() else null, " hp ", k.hp, " atk %.2f err %.2f ash %.2f" % [ember._attack, err(flat(k.global_position)), ember._ash], " in ", _held)
	var d: Vector3 = flat(k.global_position)
	var c: Vector3 = flat(PIT)
	if k.state == "hold":
		if k._cage.collision_layer == 4 and d.length() > 2.5:
			hold("attack", false)
			if d.length() > 6.0:
				steer(d)
				hold("move_forward", true)
				await tick()
			elif ember._ash_cd <= 0.0 and ember._ash <= 0.0:
				release_all()
				steer(d)
				hold("move_forward", true)
				await tap("ash", 2)
				for i in 110:
					d = flat(k.global_position)
					steer(d)
					hold("move_forward", d.length() > 1.3)
					_jumped = true
					await tick()
					if ember._ash <= 0.0:
						break
			else:
				hold("move_forward", false)
				await tick()
		else:
			_chop(k)
			await tick()
		return
	hold("attack", false)
	if _jump_ring(k) and ember.is_on_floor():
		release_all()
		hold("jump", true)
		for i in 20:
			await tick()
		hold("jump", false)
		return
	if egg() == null and k.state in ["stand", "slam", "grab"] and d.length() > 4.0:
		release_all()
		await tap("egg")
		await wait(0.1)
		return
	if k.state == "reach_up":
		if egg() != null and flat(egg().global_position).length() > 4.0:
			hold("move_forward", false)
			if k._timer < 0.75:
				release_all()
				await hatch()
				return
		elif k._locked:
			steer(d.cross(Vector3.UP))
			hold("move_forward", true)
		await tick()
		return
	# keep away from him, and from the egg
	var away: Vector3 = -d
	if egg() != null and flat(egg().global_position).length() < 7.0:
		away = -flat(egg().global_position)
	if c.length() > 9.5 and away.dot(c) < 0.0:
		away = c.cross(Vector3.UP) if d.length() > 4.0 else c + d.cross(Vector3.UP)
	steer(away)
	hold("move_forward", d.length() < 7.0 or egg() != null and flat(egg().global_position).length() < 6.0)
	await tick()


func _king_four(k: HollowKing) -> void:
	var d: Vector3 = flat(k.global_position)
	var c: Vector3 = flat(PIT)
	hold("attack", false)
	if d.length() < 3.4:
		var side: Vector3 = d.cross(Vector3.UP).normalized()
		if side.dot(c) < 0.0:
			side = -side
		steer(side - d.normalized() * (0.7 if c.length() < 9.0 else -0.1))
		hold("move_forward", true)
		await tick()
		return
	if ember.breath_left >= 1.0 and (ember.raised == null or not is_instance_valid(ember.raised) or not ember.raised.is_in_group("raised")):
		var best: Remains = null
		for s in f.sleepers:
			if is_instance_valid(s) and s.can_rise() and (best == null or flat(s.global_position).length() < flat(best.global_position).length()):
				best = s
		if best != null:
			if flat(best.global_position).length() < 3.4:
				release_all()
				await tap("breath", 32)
				return
			steer(flat(best.global_position))
			hold("move_forward", true)
			await tick()
			return
	var lamp: FireTarget = null
	for l in f.lamps5:
		var far: float = (l.global_position - k.global_position).length()
		if l.lit and far > 4.0 and (lamp == null or flat(l.global_position).length() < flat(lamp.global_position).length()):
			lamp = l
	if lamp == null:
		for l in f.lamps5:
			if not l.lit and (l.global_position - k.global_position).length() > 6.0:
				lamp = l
		if lamp != null and flat(lamp.global_position).length() < 7.0:
			release_all()
			await bolt_at(lamp.global_position, 0.2)
			return
	if lamp != null:
		steer(flat(lamp.global_position))
		hold("move_forward", flat(lamp.global_position).length() > 2.2)
	await tick()
