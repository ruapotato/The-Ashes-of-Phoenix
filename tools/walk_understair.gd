extends Node
## Plays the Under-Stair the way a person does: ONE continuous run, real input actions only, no teleporting
## and no healing by the test. The bot steers the camera and holds "forward", jumps, glides, shields, swings,
## throws bolts, goes to ash, sets the egg down and burns up to it, mends things, breathes on the living and the dead, and presses "interact" when a prompt shows.
##
##   ./godot --headless --fixed-fps 60 --path . res://tools/walk_understair.tscn -- play

const DT := 1.0 / 60.0
const ElitePlay := preload("res://tools/elite_play.gd")
const FoePlay := preload("res://tools/foe_play.gd")
const READ_FRAMES := 24

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: UnderStair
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
		if is_instance_valid(e) and not (e as Node).is_queued_for_deletion() and not (e as Node).get_meta("held", false) and not e is UnderStairBearers and not e is UnderStairChandler and not e is UnderStairChandler.Cue and not e is UnderStair.Lean and not _left.has(e.get_instance_id()) and not FoePlay.leave_be(e, ember):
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


# ====================================================================== the breath

func ally() -> Raised:
	return f.ally()


## Stands on a grating until she has a whole breath.
func breathe_in(at: Vector3) -> bool:
	if ember.breath_left >= 1.0:
		return true
	for i in 60:
		if ember.breath_left >= 1.0:
			return true
		if nearest(6.0) != null:
			await fight(7.0, 12.0)
		if not await go(at, 0.45):
			return false
		await wait(0.25)
	problem("no breath to be had at %s" % at)
	return false


func blow_out(l: UnderStairKit.Lamp) -> bool:
	for tries in 3:
		await tap("breath", 4)
		await wait(0.4)
		if not l.lit:
			return true
		await wait(0.4)
	problem("a lamp would not go out (breath %.2f)" % ember.breath_left)
	return false


## Walks up to somebody lying down, and gets them up.
func get_up(name_: String, from: Vector3) -> bool:
	if not await go(from, 0.5):
		return false
	for tries in 3:
		await tap("breath", 34)
		await wait(0.9)
		if ally() != null:
			print("   up: %s, %.0f s of life, at %s" % [name_, ally().life, ally().global_position])
			var who_: String = name_
			ally().spent.connect(func() -> void: print("   (%s is spent, %d blows left, %.0f s)" % [who_, ember.raised.blows if is_instance_valid(ember.raised) else -1, ember.raised.life if is_instance_valid(ember.raised) else -1.0]))
		if ally() != null or name_ == "ferryman" and is_instance_valid((f.laid_out["ferryman"] as Remains).raised_now):
			return true
	problem("%s would not get up (breath %.2f, %.1f m off)" % [name_, ember.breath_left, ember.global_position.distance_to((f.laid_out[name_] as Node3D).global_position)])
	return false


## Leads whoever is up along a way, and past its end, until they are near a spot; then tells them to stay.
func bring(way: Array, spot: Vector3, seconds: float = 24.0) -> bool:
	for p: Vector3 in way:
		if not await go(p, 0.6, 14.0):
			return false
	var t0 := frames
	while (frames - t0) * DT < seconds and not died:
		var r: Raised = ally()
		if r == null:
			problem("spent on the way")
			return false
		var d: Vector3 = (spot - r.global_position) * Vector3(1, 0, 1)
		if d.length() < 2.0 and absf(spot.y - r.global_position.y) < 0.9:
			release_all()
			await tap("breath", 34)
			await wait(0.2)
			return ally() == null or ally().staying
		var goal: Vector3 = flat(spot + d.normalized() * 1.2)
		steer(goal)
		hold("move_forward", goal.length() > 0.35)
		await tick()
	problem("could not bring %s to %s" % [ally(), spot])
	return false


func fly(to: Vector3, y: float, seconds: float = 9.0) -> bool:
	# a jump, wings open, and a beat whenever she stops climbing
	var t0 := frames
	var up := false
	var rest := 0
	while (frames - t0) * DT < seconds and not died:
		var d: Vector3 = flat(to)
		steer(d)
		if not up:
			hold("jump", true)
			up = true
		elif ember.is_on_floor() and frames - t0 > 20:
			break
		elif ember.velocity.y < 0.6 and ember.global_position.y < y + 0.9 and ember.beats > 0 and ember._open_t > 0.12:
			hold("jump", false)
			await tick()
			hold("jump", true)
			rest = 6
		else:
			hold("jump", true)
		rest = maxi(0, rest - 1)
		hold("move_forward", d.length() > 0.3 and (ember.global_position.y > y - 0.2 or d.length() > 2.4))
		_jumped = true
		await tick()
	release_all()
	await wait(0.2)
	if absf(ember.global_position.y - y) > 0.7:
		problem("the flight ended at %s, not at height %.1f" % [ember.global_position, y])
		return false
	return true


# ====================================================================== the walk

const TOP := 18.0
const MID := 9.0
const LOW := -9.0

func _walk() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	ember = main.player
	rig = main.rig
	GameState.new_game()
	GameState.time_scale = 0.0
	for id: String in ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle", "updraft"]:
		GameState.items[id] = true
	GameState.max_hearts = 9
	GameState.heal_full()
	GameState.clear_all_messages()
	main.area.queue_free()
	main.area = null
	await get_tree().process_frame
	await get_tree().process_frame
	f = UnderStair.new()
	f.name = "Area"
	main.area = f
	main.area_name = "understair"
	main.add_child(f)
	main._apply_mood("dungeon")
	var sp: Array = f.spawn_for("")
	ember.global_position = sp[0]
	ember.rotation.y = sp[1]
	_was = ember.global_position
	_hearts = GameState.hearts
	var plan: Array = [
		["1  The Landing, Old Street", _s_street], ["2  The Marrables' Parlour: the sampler", _s_parlour], ["3  Tallow's: wings, ash, key 1", _s_tallow],
		["4  Out by the back: the Dipping House, the Back Court", _s_roofs], ["5  Lock 1, the Great Stair, down to the niches", _s_stair], ["6  The lids: wrong, then Mabel, key 2", _s_lids],
		["7  The Candle Walk, the Rope Shaft", _s_walk_shaft], ["8  Lock 2, the Moulding Room: shard", _s_mould], ["9  Three bells, key 3", _s_bells],
		["10 A slab, the Quench, the lowest flight", _s_quench], ["11 Lock 3, THE BEARERS", _s_bearers], ["12 The Cradle: THE SECOND BREATH", _s_cradle], ["13 The chapel's bell-pull", _s_chapel_door],
		["14 The order of going (first wrong)", _s_procession], ["15 The Vestry: three at once, lamp 1", _s_vestry], ["16 The narrow door, the Quiet Hall", _s_narrow],
		["17 The Scale House: the hook", _s_hook], ["18 The doorman goes down, lamp 2", _s_pans], ["19 The Eggshell Room, key 4", _s_shell],
		["20 The garden door, two creepers", _s_garden], ["21 The Lantern Room", _s_lantern], ["22 The Arbour, lamp 3", _s_arbour],
		["23 Lock 4, the ferry", _s_ferry], ["24 The Far Bank, lamp 4", _s_farbank], ["25 The Long Sleep: WICK", _s_boss], ["26 The Root Room, way out", _s_root]]
	var whole := true
	# "from=13" starts at a later stage (for working on the bot; a real walk starts at the top)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("from="):
			await _skip_to(plan, int(a.substr(5)))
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


const MARKS: Array = [[], ["sampler"], ["k1"], ["roofs"], ["l_well"], ["k2"], [], ["l_works"], ["k3"], ["quench", "flight"], ["l_bier", "bearers"], ["cradle"], ["chapel"], ["procession"], ["three", "lamp_b"], ["narrow"], ["hook", "scales"], ["lamp_a"], ["shell", "k4"], ["garden_door"], ["lantern"], ["lamp_c"], ["l_stage", "watergate"], ["lamp_d"], [], []]
const STARTS := {5: Vector3(0, 18.1, -14), 7: Vector3(-9.6, 9.1, -48), 8: Vector3(24.6, 0.1, -94.0), 9: Vector3(28, 0.1, -68), 11: Vector3(0, 0.1, -38), 13: Vector3(0, 0.1, -38), 14: Vector3(-19.6, 0.1, -46), 15: Vector3(-19.6, 0.1, -46), 16: Vector3(-28, 0.1, -26), 17: Vector3(-28, 9.1, -67), 18: Vector3(-29.0, 0.1, -72.2), 19: Vector3(-29.0, 9.1, -81.8), 20: Vector3(-9.6, 9.1, -48), 21: Vector3(28, 9.1, -67.4), 22: Vector3(28.0, 9.1, -73.4), 23: Vector3(10, 9.1, -48), 24: Vector3(-30.4, -8.9, -89.0), 25: Vector3(-9.6, -8.9, -48), 26: Vector3(0.0, -8.9, -87.36)}

func _skip_to(plan: Array, n: int) -> void:
	var rec: Dictionary = {}
	for i in n - 1:
		for m: String in MARKS[i]:
			rec[m] = true
	if n > 12:
		GameState.items["breath"] = true
	if n > 25:
		GameState.flags["understair_boss"] = true
	GameState.flags["dng_understair"] = rec
	main.area.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	f = UnderStair.new()
	f.name = "Area"
	main.area = f
	main.add_child(f)
	await get_tree().physics_frame
	ember.global_position = STARTS[n]
	_was = ember.global_position
	for i in n - 1:
		plan.pop_front()


func _s_street() -> bool:
	await wait(0.4)
	if not await use("Read", Vector3(-2.2, TOP, -0.6)):
		return false
	if not await path([Vector3(0, TOP, -4.0), Vector3(0, TOP, -10.0), Vector3(0, TOP, -14.0)]):
		return false
	await clear_room()
	return await use("Look at the painting", f.frieze_it.global_position + Vector3(0.3, 0, 0.8), 0.5)


func _s_parlour() -> bool:
	if not await path([Vector3(-4.0, TOP, -20.0), Vector3(-18.2, TOP, -20.0), Vector3(-20.6, TOP, -16.8)]):
		return false
	if not await use("Look at the sampler", f.sampler_it.global_position + Vector3(0.1, 0, -0.5), 0.5):
		return false
	return await path([Vector3(-20.0, TOP, -17.4), Vector3(-18.2, TOP, -20.0), Vector3(-4.0, TOP, -20.0)])


func _s_tallow() -> bool:
	if not await path([Vector3(8.0, TOP, -20.0), Vector3(18.4, TOP, -20.0)]):
		return false
	await clear_room()
	await use("Read the order book", Vector3(22.4, TOP, -13.2))
	if not await go(Vector3(29.6, TOP, -23.6)):
		return false
	for tries in 3:
		if await fly(Vector3(28.0, 0, -27.5), TOP + 4.2):
			break
	if ember.global_position.y < TOP + 3.5:
		return false
	if not await ash_to(Vector3(28.0, 0, -28.72)):
		return false
	await wait(1.0)
	if GameState.prompt_text.begins_with("Open"):
		await tap("interact", 2)
	await wait(0.6)
	if GameState.keys != 1:
		problem("no key in the loft (prompt %s, she is at %s)" % [GameState.prompt_text, ember.global_position])
		return false
	if not await ash_to(Vector3(28.0, 0, -27.3)):
		return false
	if not await drop(Vector3(28.0, 0, -22.0), TOP):
		return false
	if f.is_open(f.shop_door):
		problem("the front of the shop should have shut")
	return await opened(f.back_door)


## Waits till a frame has just come up out of the wax, then leaps on to it.
func on_frame(i: int) -> bool:
	for k in 700:
		await tick()
		var t: float = fposmod(f._dip_t - i * f.DIP / 3.0, f.DIP) / f.DIP
		if t > 0.98 or t < 0.10:
			break
	var at: Vector3 = f.frames[i].global_position
	if not await leap(Vector3(at.x, 18.0, at.z), 1.6):
		return false
	return ember.global_position.y > 17.0


func _s_roofs() -> bool:
	if ember.global_position.x < 45.0:
		if not await path([Vector3(33.0, TOP, -16.0), Vector3(41.0, TOP, -15.0), Vector3(48.0, TOP, -15.2)]):
			return false
	await use("Read the notice", Vector3(50.7, TOP, -14.7), 0.6)
	await clear_room()
	for tries in 5:
		if ember.global_position.z > -4.0 or died:
			break
		if not await go(Vector3(51.0, TOP, -13.2), 0.4):
			return false
		var good := true
		for i in 3:
			if not await on_frame(i):
				good = false
				break
		if good:
			for k in 400:
				if f.frames[2].position.y > 17.9:
					break
				await tick()
			good = await leap(Vector3(51.4, TOP, -2.4), 1.4)
		if not good:
			print("   into the wax, or near it: she is at ", ember.global_position)
			await wait(1.0)
	if ember.global_position.z < -4.0:
		return false
	if not await path([Vector3(49.4, TOP, -1.0), Vector3(40.0, TOP, -1.0), Vector3(28.0, TOP, -0.8)]):
		return false
	await clear_room()
	if not await path([Vector3(20.0, TOP, 0.6), Vector3(13.0, TOP, 0.8)]):
		return false
	var b: Interactable = f.court_door.get_meta("bolt")
	if not await use("Draw the bolt", b.global_position + Vector3(0.7, 0, 0), 0.5):
		return false
	if not await opened(f.court_door):
		return false
	return await path([Vector3(6.6, TOP, 0.6), Vector3(1.0, TOP, 0.2), Vector3(0, TOP, -4.0), Vector3(0, TOP, -14.0)])


## North off the stair, past the ones who listen, and down the shaft.
func _s_walk_shaft() -> bool:
	if ember.global_position.y > 6.0:
		if ember.global_position.z > -60.0:
			if not await round_to(-90.0):
				return false
			if not await path([Vector3(0, MID, -58.4), Vector3(0, MID, -64.0)]):
				return false
		await use("Read the stone", Vector3(-1.9, MID, -64.4), 0.6)
		await clear_room()
		if not await path([Vector3(0.0, MID, -76.0), Vector3(0.0, MID, -94.0), Vector3(1.5, MID, -99.0), Vector3(10.0, MID, -99.0), Vector3(16.4, MID, -99.4)]):
			return false
		await wait(0.3)
		if not await drop(Vector3(24.4, 0, -101.9), 0.0):
			return false
	await clear_room()
	return await go(Vector3(24.6, 0, -94.0), 0.6)


## Along the stair, up or down, until she is on a floor's level.
func stair(y1: float) -> bool:
	var sgn: float = signf(y1 - ember.global_position.y)
	if not await go(Vector3(5.5, 0, -42.5), 0.6):
		return false
	if not await go(Vector3(3.9, 0, -44.1), 0.5, 6.0):
		return false
	var t0 := frames
	var y0: float = ember.global_position.y
	while (frames - t0) * DT < 40.0 and not died:
		var p: Vector3 = ember.global_position
		if absf(p.y - y1) < 0.25 and absf(p.y - y0) > 6.0:
			break
		var a: float = atan2(p.z + 48.0, p.x)
		var b: float = a + sgn * 0.3
		steer(Vector3(cos(b) * 5.35 - p.x, 0, -48.0 + sin(b) * 5.35 - p.z))
		hold("move_forward", true)
		await tick()
	release_all()
	if absf(ember.global_position.y - y1) > 0.7:
		problem("the stair ended at %s" % ember.global_position)
		return false
	return await go(Vector3(6.0, 0, -42.0), 0.5)


## Knocked over the rail: she picks herself up at the bottom and climbs back.
func climb_back(y: float) -> bool:
	if absf(ember.global_position.y - y) < 2.0:
		return true
	print("   over the rail: from %.0f back up to %.0f" % [ember.global_position.y, y])
	release_all()
	await wait(0.5)
	if ember.global_position.y < -4.0:
		await go(Vector3(9.0, 0, -41.0), 0.8, 20.0, true)
		if not f.b_flight.on and not await mend(f.b_flight):
			return false
	for lv: float in [0.0, MID, TOP]:
		if lv > ember.global_position.y + 2.0 and lv < y + 1.0:
			await go(Vector3(8.0, 0, -40.0), 1.0, 20.0, true)
			if not await stair(lv):
				return false
	return absf(ember.global_position.y - y) < 1.5


func round_to(deg: float, r: float = 9.0) -> bool:
	var y: float = roundf(ember.global_position.y / 9.0) * 9.0
	if not await _round_to(deg, r):
		return false
	if absf(ember.global_position.y - y) > 2.0:
		return await climb_back(y) and await _round_to(deg, r)
	return true


func _round_to(deg: float, r: float) -> bool:
	# round a gallery of the stair, by the short way
	var want: float = deg_to_rad(deg)
	for i in 14:
		var p: Vector3 = ember.global_position
		var a: float = atan2(p.z + 48.0, p.x)
		var d: float = angle_difference(a, want)
		if absf(d) < 0.12:
			break
		var b: float = a + clampf(d, -0.55, 0.55)
		if not await go(Vector3(cos(b) * r, 0, -48.0 + sin(b) * r), 0.5):
			return false
	return not died


func unlock(d: StaticBody3D, at: Vector3) -> bool:
	if not await use("Unlock", at, 0.5):
		return false
	return await opened(d)


func _s_stair() -> bool:
	if not await go(Vector3(0, TOP, -28.0), 0.5):
		return false
	if not await unlock(f.lock_well, Vector3(0, TOP, -32.0)):
		return false
	if not await go(Vector3(0, TOP, -37.6), 0.5):
		return false
	await use("Look at the rope", Vector3(0, TOP, -44.6), 0.5)
	await go(Vector3(0, TOP, -39.6), 0.5)
	if not await round_to(60.0):
		return false
	if not await stair(MID):
		return false
	return await clear_well()


func clear_well() -> bool:
	var y: float = roundf(ember.global_position.y / 9.0) * 9.0
	await fight(9.0, 30.0)
	return not died and await climb_back(y)


func _s_lids() -> bool:
	if not await round_to(180.0):
		return false
	if not await path([Vector3(-15.0, MID, -48.0), Vector3(-20.0, MID, -48.0), Vector3(-29.0, MID, -46.4)]):
		return false
	await use("Read the ledger", f.ledger_it.global_position + Vector3(0.2, 0, 0.6), 0.5)
	if not await go(Vector3(-33.6, MID, -46.0), 0.6):
		return false
	for k: int in [3, 5, f.RIGHT_LID]:
		var it: Interactable = f.lids[k][0]
		var at: Vector3 = it.global_position + Vector3(0.35, 0, 0)
		if not await use("Read the lid", at, 0.25):
			return false
		await wait(0.4)
		if not await use("Knock", at, 0.4):
			return false
		await wait(0.4)
	if GameState.keys != 1:
		problem("Mabel kept the key")
		return false
	return await path([Vector3(-30.0, MID, -48.0), Vector3(-20.0, MID, -48.0), Vector3(-15.0, MID, -48.0), Vector3(-9.6, MID, -48.0)])


## A leap and the blade, so that she comes down on a slab.
func strike_slab(col: int, row: int) -> bool:
	var at: Vector3 = f.slab_at(col, row)
	for tries in 3:
		if not await go(at + Vector3(0, 0, 2.0), 0.3):
			return false
		await aim(at)
		Input.action_press("jump")
		for i in 12:
			await tick()
		Input.action_release("jump")
		await tap("attack", 3)
		_jumped = true
		await wait(1.6)
		if ember.global_position.y < -2.0 or f.done("k3") and Vector2i(col, row) == f.HOLLOW:
			return true
	problem("the slab at %d, %d held (she is at %s)" % [col, row, ember.global_position])
	return false


func _s_quench() -> bool:
	if ember.global_position.y > -3.0 and not await strike_slab(2, 3):
		return false
	if not await go(Vector3(19.0, LOW, -46.6), 0.6, 20.0):
		return false
	if not await use("Turn the sluice", f.quench_it.global_position + Vector3(0.4, 0, 0), 0.5):
		return false
	if not await path([Vector3(18.4, LOW, -47.6), Vector3(12.8, LOW, -48.0), Vector3(9.0, LOW, -45.0)]):
		return false
	await clear_room()
	if not await go(Vector3(9.0, LOW, -41.0), 0.5):
		return false
	if not await mend(f.b_flight):
		return false
	return await stair(0.0)


func _s_bells() -> bool:
	if not await path([Vector3(28.0, 0, -66.0), Vector3(28.0, 0, -58.0), Vector3(28.0, 0, -55.4)]):
		return false
	await clear_room()
	if not await path([Vector3(27.0, 0, -48.0), Vector3(26.0, 0, -42.4)]):
		return false
	if not await mend(f.b_bell):
		return false
	# round the three of them, quickly
	for i: int in [2, 1, 0]:
		var b: Vector3 = f.BELLS[i]
		var from: Vector3 = b + [Vector3(1.3, 0, 0), Vector3(-1.4, 0, 0), Vector3(1.6, 0, 0)][i]
		if not await go(from, 0.35):
			return false
		await aim(b)
		var n: int = f.rings_out.size()
		for k in 4:
			await tap("attack", 3)
			await wait(0.45)
			if f.rings_out.size() > n:
				break
	await until(func() -> bool: return f.rings_out.size() == 3 and f.rings_out.all(func(e: Dictionary) -> bool: return is_equal_approx(e["r"], e["far"])), 4.0, "three circles")
	# where do they cross? (worked out from what is on the floor, and nothing else)
	var best := Vector2i.ZERO
	var bd := 1e9
	for s: Dictionary in f.slabs:
		var miss := 0.0
		for e: Dictionary in f.rings_out:
			var c: Vector3 = f.BELLS[int(e["i"])]
			miss += absf(Vector2((s["at"] as Vector3).x - c.x, (s["at"] as Vector3).z - c.z).length() - float(e["r"]))
		if miss < bd:
			bd = miss
			best = Vector2i(s["col"], s["row"])
	print("   the circles cross at slab ", best)
	if not await strike_slab(best.x, best.y):
		return false
	return GameState.keys == 1


func _s_mould() -> bool:
	if not f.done("l_works"):
		if not await unlock(f.lock_works, Vector3(24.6, 0, -89.4)):
			return false
	if not await path([Vector3(24.6, 0, -86.0), Vector3(24.8, 0, -82.0), Vector3(27.0, 0, -80.2), Vector3(31.0, 0, -79.0), Vector3(31.6, 0, -75.0), Vector3(31.8, 0, -72.4)]):
		return false
	for tries in 3:
		if await fly(Vector3(34.1, 0, -77.2), 4.6):
			break
		await go(Vector3(31.8, 0, -72.4), 0.5)
	if ember.global_position.y < 4.0:
		return false
	for i in 30:
		await tick()
		if GameState.prompt_text.begins_with("Open"):
			break
	await tap("interact", 2)
	await wait(0.5)
	if not await drop(Vector3(32.0, 0, -72.0), 0.0):
		return false
	return await path([Vector3(28.0, 0, -68.4)])


func _s_bearers() -> bool:
	if not f.done("l_bier"):
		if not await round_to(90.0):
			return false
		if not await unlock(f.lock_bier, Vector3(0, 0, -36.8)):
			return false
	else:
		await go(Vector3(0, 0, -36.6), 0.6)
	if not await path([Vector3(0, 0, -32.0), Vector3(0, 0, -27.4)]):
		return false
	await wait(0.3)
	var b: UnderStairBearers = f.bearers
	if b == null:
		problem("nobody is carrying anything")
		return false
	var c := Vector3(0.0, 0, -16.8)
	var t0 := frames
	while is_instance_valid(b) and b.state != "over" and not died and (frames - t0) * DT < 400.0:
		var d: Vector3 = flat(b.global_position)
		var o: Vector3 = (ember.global_position - c) * Vector3(1, 0, 1)
		var n: int = b.up_men()
		hold("jump", false)
		hold("block", false)
		if b.state == "stars" or b.state == "gasp":
			var spot: Vector3 = b.global_position
			if n > 0:
				for m: Dictionary in b.men:
					if not m["down"]:
						spot = b.to_global(m["off"])
						break
				var side: Vector3 = b.global_basis.x * signf(b.to_local(ember.global_position).x)
				if absf(b.to_local(ember.global_position).x) < 1.1 and b.to_local(ember.global_position).z > 1.4:
					spot = ember.global_position + side * 2.0
			var e: Vector3 = flat(spot)
			steer(e)
			hold("move_forward", e.length() > 1.5 or err(e) > 0.5)
			hold("attack", e.length() < 2.3 and err(e) < 0.8 and not _held.get("attack", false))
			await tick()
			continue
		hold("attack", false)
		var away: Vector3 = -d.normalized()
		if b.state in ["dip", "run"]:
			var side: Vector3 = b.global_basis.x
			away = side if b.to_local(ember.global_position).x > 0.0 else -side
		elif b.state == "swing" and d.length() < 3.6 and ember.is_on_floor():
			hold("jump", true)
		if (o + away * 1.6).length() > 11.8:
			var t: Vector3 = o.normalized().cross(Vector3.UP)
			away = t if t.dot(away) > 0.0 else -t
		steer(away)
		hold("move_forward", d.length() < (7.0 if n > 2 else 5.4) or b.state in ["dip", "run"])
		await tick()
	release_all()
	if died:
		return false
	print("   the bearers: %.0f s, %d runs, %d hits" % [(frames - t0) * DT, b.runs if is_instance_valid(b) else -1, b.hits if is_instance_valid(b) else -1])
	await wait(2.0)
	return f.done("bearers")


func _s_cradle() -> bool:
	if not await path([Vector3(8.0, 0, -16.8), Vector3(15.4, 0, -16.8), Vector3(22.4, 0, -17.2)]):
		return false
	if not await chest(f.chest_breath):
		return false
	await wait(1.4)
	if not GameState.has_item("breath"):
		return false
	if not await get_up("bearer", Vector3(23.2, 0, -19.4)):
		return false
	if not await bring([], Vector3(20.4, 0, -16.8)):
		return false
	if not await opened(f.cradle_gate, 5.0):
		return false
	if not await path([Vector3(19.0, 0, -16.2), Vector3(15.4, 0, -16.8), Vector3(10.0, 0, -17.2)]):
		return false
	await wait(0.4)
	if not f.done("cradle"):
		problem("the cradle did not let go of her")
		return false
	return await path([Vector3(3.0, 0, -22.0), Vector3(0, 0, -29.0), Vector3(0, 0, -38.0)])


func _s_chapel_door() -> bool:
	# half-way up the stair, and across to the ledge
	for tries in 4:
		if not await go(Vector3(5.5, 0, -42.5), 0.6):
			return false
		if not await go(Vector3(3.9, 0, -44.1), 0.5, 6.0):
			return false
		for k in 1200:
			var p: Vector3 = ember.global_position
			var a: float = atan2(p.z + 48.0, p.x)
			if a > 2.55 and p.y > 2.0:
				break
			var b: float = a + 0.3
			steer(Vector3(cos(b) * 5.6 - p.x, 0, -48.0 + sin(b) * 5.6 - p.z))
			hold("move_forward", true)
			await tick()
		release_all()
		if await leap(f.PULL + Vector3(-0.4, 0, 0.1), 0.9) and ember.global_position.y > 3.0:
			break
		if ember.global_position.y > 3.0:
			break
		print("   missed the ledge: ", ember.global_position)
		await climb_back(0.0)
	if not await use("Pull", ember.global_position, 0.8):
		return false
	if not f.done("chapel"):
		return false
	if not await drop(Vector3(-9.6, 0, -47.0), 0.0):
		return false
	if not await opened(f.chapel_gate, 6.0):
		return false
	return await path([Vector3(-10.4, 0, -48.0), Vector3(-16.4, 0, -48.0), Vector3(-19.4, 0, -47.0)])


func into_line(who: String, k: int) -> bool:
	var at: Vector3 = f.laid_out[who].global_position
	var south: float = signf(at.z + 48.0)
	# a breath first: there is a grating at either end
	if ember.breath_left < 1.0:
		if not await path([Vector3(-19.4, 0, -48.0), Vector3(-19.4, 0, -52.6)]):
			return false
		if not await breathe_in(Vector3(-19.4, 0, -53.4)):
			return false
	if south > 0.0:
		await go(Vector3(-19.6, 0, -48.0), 0.6)
		if not await path([Vector3(-19.6, 0, -40.8)]):
			return false
	else:
		if not await path([Vector3(-20.0, 0, -55.9)]):
			return false
	var stand := Vector3(at.x + (0.9 if at.x < -28.0 else 0.0), 0, -48.0 + south * 7.9)
	if not await get_up(who, stand):
		return false
	var way: Array = [Vector3(-20.0, 0, -48.0 + south * 7.8), Vector3(-19.4, 0, -48.0), Vector3(-21.4, 0, -48.0 + 0.9)]
	if not await bring(way, Vector3(f.PLACES[k], 0, -48.0)):
		return false
	await wait(0.6)
	return f.placed[k] == who or f.done("procession") or f.placed[k] == ""


func _s_procession() -> bool:
	await use("Read the order", Vector3(-19.4, 0, -50.4), 0.5)
	for e: Array in [["child", 0], ["widow", 1], ["dog", 2], ["baker", 3]]:
		if not await into_line(e[0], e[1]):
			return false
	print("   first try: ", f.placed)
	if f.done("procession") or f.placed != ["child", "", "dog", ""]:
		problem("the ringer should have coughed: %s" % [f.placed])
		return false
	for e: Array in [["baker", 1], ["widow", 3]]:
		if not await into_line(e[0], e[1]):
			return false
	if not f.done("procession"):
		problem("the line is right and nobody noticed: %s" % [f.placed])
		return false
	return await opened(f.vestry_door)


func _s_vestry() -> bool:
	if not await path([Vector3(-19.4, 0, -48.0), Vector3(-19.4, 0, -52.6)]):
		return false
	await breathe_in(Vector3(-19.4, 0, -53.4))
	if not await path([Vector3(-19.4, 0, -48.0), Vector3(-19.6, 0, -40.2), Vector3(-28.0, 0, -39.8), Vector3(-28.0, 0, -31.0), Vector3(-29.8, 0, -28.6)]):
		return false
	await use("Read the stone", Vector3(-25.9, 0, -29.5), 0.5)
	if not await go(Vector3(-33.6, 0, -24.4), 0.4):
		return false
	if not await ash_to(Vector3(-33.6, 0, -21.6)):
		return false
	if not await lay(Vector3(-34.0, 0, -20.4), Vector3(-34.0, 0, -22.0), 0.7):
		return false
	if not f.v_egg.down:
		problem("the egg missed its plate")
	if not await ash_to(Vector3(-33.6, 0, -24.6)):
		return false
	if not await breathe_in(Vector3(-32.4, 0, -28.6)):
		return false
	if not await path([Vector3(-28.0, 0, -28.6)]):
		return false
	if not await get_up("verger", Vector3(-24.6, 0, -22.2)):
		return false
	if not await bring([], Vector3(-23.0, 0, -21.0)):
		return false
	if not await path([Vector3(-24.4, 0, -25.6), Vector3(-28.0, 0, -27.2)]):
		return false
	if not await until(func() -> bool: return f.done("three"), 6.0, "three at once"):
		return false
	await wait(1.4)
	await call_home()
	if not await breathe_in(Vector3(-32.4, 0, -28.6)):
		return false
	if not await go(Vector3(-28.0, 0, -23.8), 0.5):
		return false
	if not await blow_out(f.lamp_b):
		return false
	return f.done("lamp_b")


func up_to_niches() -> bool:
	if not await path([Vector3(-19.6, 0, -48.0), Vector3(-14.0, 0, -48.0), Vector3(-9.6, 0, -48.0)]):
		return false
	if not await round_to(60.0):
		return false
	if not await stair(MID):
		return false
	if not await round_to(180.0):
		return false
	return await path([Vector3(-15.0, MID, -48.0), Vector3(-20.6, MID, -48.6)])


func _s_narrow() -> bool:
	if not await path([Vector3(-28.0, 0, -30.8), Vector3(-28.0, 0, -39.8), Vector3(-19.6, 0, -40.2)]):
		return false
	if not await up_to_niches():
		return false
	if not await go(Vector3(-28.0, MID, -54.9), 0.5):
		return false
	await wait(0.6)
	if f.done("narrow"):
		problem("the living should not open the narrow door")
	if not await go(Vector3(-27.4, MID, -51.8), 0.5):
		return false
	await ash_to(Vector3(-28.0, MID, -54.9))
	await wait(0.8)
	if not f.done("narrow"):
		problem("the narrow door does not know ash when it sees it")
		return false
	await wait(1.0)
	return await path([Vector3(-28.0, MID, -58.0), Vector3(-28.0, MID, -66.8)])


func _s_hook() -> bool:
	if not await path([Vector3(-29.6, MID, -72.6), Vector3(-27.6, MID, -75.2)]):
		return false
	if not await drop(Vector3(-27.6, 0, -76.7), 0.4):
		return false
	if not await go(Vector3(-27.4, 0, -74.4), 0.6, 8.0):
		return false
	await clear_room()
	if not await path([Vector3(-24.4, 0, -76.8)]):
		return false
	if not await use("Hook the chain", f.hook_it.global_position + Vector3(-0.3, 0, 0.3), 0.5):
		return false
	if not await path([Vector3(-24.4, 0, -76.8), Vector3(-26.4, 0, -73.8)]):
		return false
	if not await use("Let down", f.scale_it.global_position + Vector3(0, 0, -0.5) + Vector3(0, 0, -0.2), 0.5):
		return false
	return await opened(f.scale_door)


func _s_pans() -> bool:
	if not await path([Vector3(-28.0, 0, -67.4), Vector3(-28.0, 0, -58.0), Vector3(-28.0, 0, -55.9), Vector3(-20.0, 0, -55.9), Vector3(-19.4, 0, -53.4)]):
		return false
	await breathe_in(Vector3(-19.4, 0, -53.4))
	if not await up_to_niches():
		return false
	if not await path([Vector3(-26.0, MID, -52.4), Vector3(-28.0, MID, -55.0), Vector3(-28.0, MID, -66.8), Vector3(-26.4, MID, -72.8)]):
		return false
	var at: Vector3 = f.laid_out["doorman"].global_position
	if not await get_up("doorman", at + (Vector3(-32.0, MID, -77.8) - at).normalized() * 1.9):
		return false
	if not await bring([Vector3(-30.0, MID, -73.0)], f.PAN_A):
		return false
	if not await path([Vector3(-32.0, MID, -77.0), Vector3(-30.4, MID, -80.4), Vector3(-32.0, MID, -82.4)]):
		return false
	if not await breathe_in(Vector3(-32.0, MID, -85.88)):
		return false
	if not await until(func() -> bool: return f._pan >= 1.0, 12.0, "the lamp to come up"):
		return false
	if not await go(Vector3(-29.0, MID, -81.8), 0.6):
		return false
	print("   he has %.0f s left" % (ally().life if ally() else 0.0))
	return await blow_out(f.lamp_a) and f.done("lamp_a")


func _s_shell() -> bool:
	if not await path([Vector3(-31.0, MID, -82.0), Vector3(-30.4, MID, -79.8), Vector3(-32.0, MID, -76.4), Vector3(-28.0, MID, -67.0), Vector3(-28.0, MID, -55.0)]):
		# round the stone in the middle
		return false
	if not await path([Vector3(-28.0, MID, -48.0), Vector3(-28.0, MID, -40.0), Vector3(-28.0, MID, -31.6), Vector3(-25.0, MID, -30.0)]):
		return false
	await fight(12.0, 15.0)
	if not await breathe_in(Vector3(-24.6, MID, -29.6)):
		return false
	if not await get_up("light", Vector3(-25.4, MID, -29.5)):
		return false
	if not await path([Vector3(-31.0, MID, -29.5), Vector3(-34.8, MID, -27.3), Vector3(-34.9, MID, -21.2), Vector3(-34.9, MID, -17.8)]):
		return false
	var t0 := frames
	while not f.done("shell") and (frames - t0) * DT < 16.0 and ally() != null:
		await tick()
		var r: Raised = ally()
		if r == null:
			break
		if not r.staying and r.global_position.distance_to(f.shell_plate.global_position) < 2.2:
			await tap("breath", 34)
			await wait(1.2)
		else:
			await go(Vector3(-34.9, MID, -17.4) if fmod((frames - t0) * DT, 4.0) < 2.0 else Vector3(-33.0, MID, -16.0), 0.4, 4.0, true)
	if not f.done("shell"):
		problem("the child never reached the plate: %s" % (ally().global_position if ally() else Vector3.ZERO))
		return false
	await wait(1.2)
	if not await path([Vector3(-34.4, MID, -15.8), Vector3(-28.0, MID, -13.3)]):
		return false
	for i in 40:
		await tick()
		if GameState.prompt_text.begins_with("Open"):
			break
	await tap("interact", 2)
	await wait(0.6)
	if GameState.keys != 1:
		problem("no key 4: %s" % GameState.prompt_text)
		return false
	return await path([Vector3(-34.6, MID, -16.0), Vector3(-34.9, MID, -27.4), Vector3(-28.0, MID, -30.0), Vector3(-28.0, MID, -40.0), Vector3(-26.0, MID, -46.4), Vector3(-15.0, MID, -48.0), Vector3(-9.6, MID, -48.0)])


func _s_garden() -> bool:
	if not await round_to(-40.0):
		return false
	if not await breathe_in(Vector3(6.8, MID, -53.6)):
		return false
	if not await go(Vector3(8.4, MID, -50.4), 0.4):
		return false
	if not await blow_out(f.eye_lamp):
		return false
	if not await opened(f.door_garden):
		return false
	if not await path([Vector3(9.6, MID, -48.0), Vector3(15.4, MID, -48.0), Vector3(20.0, MID, -47.6)]):
		return false
	await clear_room()
	for l: UnderStairKit.Lamp in [f.l_beds[0], f.l_beds[1]]:
		if not await path([Vector3(28.0, MID, -53.4), Vector3(36.4, MID, -49.4)]):
			return false
		if not await breathe_in(Vector3(37.0, MID, -45.6)):
			return false
		await go(Vector3(34.0, MID, -52.4), 0.6)
		if l == f.l_beds[0]:
			if not await path([Vector3(28.0, MID, -53.6), Vector3(25.4, MID, -53.6)]):
				return false
		else:
			if not await go(Vector3(33.4, MID, -52.6), 0.5):
				return false
		if not await blow_out(l):
			return false
	if not await go(Vector3(28.0, MID, -55.4), 0.5):
		return false
	if not await until(func() -> bool: return float(f.hedges[0]["k"]) >= 1.0, 6.0, "the pale creeper"):
		return false
	if not await path([Vector3(28.0, MID, -59.0), Vector3(28.0, MID, -61.4)]):
		return false
	if not await lay(Vector3(28.0, MID, -62.6), Vector3(28.0, MID, -61.0), 0.6):
		return false
	if not await until(func() -> bool: return float(f.hedges[1]["k"]) >= 1.0, 6.0, "the gold creeper"):
		return false
	if not await path([Vector3(28.6, MID, -63.4), Vector3(28.0, MID, -67.4)]):
		return false
	await call_home()
	return egg() == null


func _s_lantern() -> bool:
	if not await path([Vector3(28.0, MID, -73.4), Vector3(28.0, MID, -77.0)]):
		return false
	await clear_room()
	await use("Read the stone", Vector3(21.0, MID, -71.2), 0.5)
	if not await path([Vector3(28.0, MID, -76.4)]):
		return false
	if not await breathe_in(Vector3(36.4, MID, -73.6)):
		return false
	if not await path([Vector3(34.6, MID, -82.6), Vector3(27.4, MID, -83.8)]):
		return false
	if not await blow_out(f.wash_lamp):
		return false
	if not await path([Vector3(24.2, MID, -82.8), Vector3(23.4, MID, -77.0), Vector3(25.0, MID, -73.9)]):
		return false
	# shove it along, and look; wind it, and look
	for i in 14:
		if f.done("lantern"):
			break
		var it: Interactable = f.lever_x if i % 5 != 4 else f.lever_y
		if f.stop.x == f.FIT.x:
			it = f.lever_y
		if not await use("Push" if it == f.lever_x else "Wind", it.global_position + Vector3(0, 0, -0.35), 0.45):
			return false
		await until(func() -> bool: return f._cart_at == Vector2(f.STOPS[f.stop.x], f.HIGHS[f.stop.y]), 6.0, "the lantern")
		await wait(1.2)
	if not f.done("lantern"):
		problem("their hands are still empty: %s" % f.stop)
		return false
	return await opened(f.door_arbour)


func _s_arbour() -> bool:
	if not await path([Vector3(34.0, MID, -74.4)]):
		return false
	if not await breathe_in(Vector3(36.4, MID, -73.6)):
		return false
	if not await path([Vector3(38.2, MID, -75.0), Vector3(43.0, MID, -75.0), Vector3(46.4, MID, -75.0)]):
		return false
	if not await blow_out(f.lamp_c):
		return false
	if not await path([Vector3(43.0, MID, -75.0), Vector3(38.2, MID, -75.0), Vector3(34.0, MID, -74.4), Vector3(28.0, MID, -73.4), Vector3(28.0, MID, -60.0), Vector3(28.0, MID, -53.4), Vector3(23.2, MID, -51.6), Vector3(19.0, MID, -48.0), Vector3(10.0, MID, -48.0)]):
		return false
	return f.done("lamp_c")


func _s_ferry() -> bool:
	if not f.done("l_stage"):
		if not await round_to(45.0):
			return false
		if not await stair(0.0):
			return false
		if not await stair(LOW):
			return false
		await clear_well()
		if not await round_to(180.0):
			return false
		if not await unlock(f.lock_stage, Vector3(-12.2, LOW, -48.0)):
			return false
	if not await path([Vector3(-14.0, LOW, -48.0), Vector3(-21.0, LOW, -48.0)]):
		return false
	await clear_room()
	await use("Read the stone", Vector3(-23.6, LOW, -51.6), 0.5)
	if not await path([Vector3(-28.0, LOW, -52.0), Vector3(-30.4, LOW, -62.6), Vector3(-27.4, LOW, -64.6)]):
		return false
	if not await breathe_in(Vector3(-26.4, LOW, -64.8)):
		return false
	if not await get_up("ferryman", Vector3(-33.4, LOW, -64.4)):
		return false
	await wait(2.6)
	if not await go(f.boat.global_position + Vector3(0, 0, 1.0), 0.6):
		return false
	if not await go(f.boat.global_position + Vector3(0, 0, -0.4), 0.5, 6.0, true):
		pass
	var t0 := frames
	while f._boat_u < 1.0 and (frames - t0) * DT < 40.0 and not died:
		_jumped = true
		if not f.aboard(ember.global_position):
			problem("overboard at %.2f" % f._boat_u)
			return false
		await tick()
	if f._boat_u < 1.0:
		problem("still on the water: %.2f" % f._boat_u)
		return false
	if not await go(Vector3(-30.4, LOW, -88.6), 0.5):
		return false
	return await use("Wind up", f.gate_it.global_position + Vector3(0, 0, -0.35), 0.5)


func _s_farbank() -> bool:
	if not await path([Vector3(-30.4, LOW, -90.0), Vector3(-30.4, LOW, -99.8)]):
		return false
	await clear_room()
	await use("Look at the crack", f.far_it.global_position + Vector3(0.5, 0, 0), 0.6)
	if not await breathe_in(Vector3(-35.15, LOW, -107.8)):
		return false
	if not await go(Vector3(-32.8, LOW, -108.0), 0.5):
		return false
	if not await blow_out(f.lamp_d):
		return false
	# home by water: the gate is wedged
	if not await path([Vector3(-30.4, LOW, -103.47), Vector3(-30.4, LOW, -90.0)]):
		return false
	_jumped = true
	if not await go(Vector3(-28.8, LOW, -80.0), 1.2, 20.0):
		return false
	if not await go(Vector3(-30.4, LOW, -75.0), 1.0, 20.0):
		return false
	if not await go(Vector3(-31.8, LOW, -65.6), 0.8, 24.0):
		return false
	return await path([Vector3(-30.4, LOW, -62.0), Vector3(-30.4, LOW, -56.4), Vector3(-21.0, LOW, -48.0), Vector3(-9.6, LOW, -48.0)])


var _slip_at := Vector3.INF
var _slip_since := 0
const GRATES: Array[Vector3] = [Vector3(-13.34, -9, -85.14), Vector3(13.34, -9, -85.14), Vector3(-6.0, -9, -70.1)]

func _s_boss() -> bool:
	if f.lamps_out() != 4 or not f.is_open(f.great_door):
		problem("the great door: %d lamps out" % f.lamps_out())
		return false
	if not await round_to(-90.0):
		return false
	if not await path([Vector3(0, LOW, -60.0), Vector3(0, LOW, -67.4)]):
		return false
	await wait(0.4)
	var c: UnderStairChandler = f.chandler
	var t0 := frames
	var marks := {1: 0, 2: 0, 3: 0}
	while c.state != "sleep" and not died and (frames - t0) * DT < 600.0:
		marks[c.stage] += 1
		var d: Vector3 = flat(c.global_position)
		var full: bool = ember.breath_left >= 1.0
		var up: Raised = ally()
		hold("block", false)
		hold("attack", false)
		if c.state == "tend" and c.stage == 1 or c.state == "stuck" and c.stage == 1 and d.length() < 5.0:
			var back: Vector3 = c.global_position - c.global_basis.z * 1.7
			var l: Vector3 = c.to_local(ember.global_position)
			if l.z > -0.6:
				# round him, not through him
				var side: float = 1.0 if l.x >= 0.0 else -1.0
				back = c.to_global(Vector3(side * 2.3, 0, -1.2))
				steer(flat(back))
				hold("move_forward", true)
			else:
				steer(flat(back) if flat(back).length() > 0.7 else d)
				hold("move_forward", flat(back).length() > 0.7 or err(d) > 0.5)
				hold("attack", d.length() < 2.5 and err(d) < 0.9 and fmod(frames, 4) == 0)
			await tick()
			continue
		if c.state == "gutter":
			steer(d)
			hold("move_forward", d.length() > 1.9 or err(d) > 0.5)
			hold("attack", d.length() < 2.7 and err(d) < 0.8 and fmod(frames, 4) == 0)
			await tick()
			continue
		if c.stage == 2 and full:
			# to the nearest lamp that is lit, and blow
			var best: Node3D = null
			for s: Node3D in c.stands:
				if s.get("lit") and (best == null or flat(s.global_position).length() < flat(best.global_position).length()):
					best = s
			if best != null:
				if flat(best.global_position).length() < 2.6:
					release_all()
					await tap("breath", 4)
					await wait(0.2)
				else:
					await _slip(c, best.global_position)
				continue
		elif c.stage in [1, 3] and full and up == null:
			# somebody up: whoever is nearest and not under his feet
			var who := ""
			for n: String in ["sleep_man", "sleep_child", "sleep_big"]:
				var r: Remains = f.laid_out[n]
				if r.can_rise() and (who == "" or flat(r.global_position).length() < flat((f.laid_out[who] as Node3D).global_position).length()):
					who = n
			if flat((f.laid_out[who] as Node3D).global_position).length() < 3.2:
				release_all()
				await tap("breath", 34)
				await wait(0.3)
			else:
				await _slip(c, (f.laid_out[who] as Node3D).global_position)
			continue
		elif c.stage == 3 and full and up != null:
			if d.length() < 3.4 and c.state == "hush":
				release_all()
				await tap("breath", 4)
				await wait(0.3)
			else:
				steer(d)
				hold("move_forward", d.length() > 2.6)
				await tick()
			continue
		if not full:
			var g: Vector3 = GRATES[0]
			for q in GRATES:
				if flat(q).length() + (8.0 if q.distance_to(c.global_position) < 4.6 else 0.0) < flat(g).length() + (8.0 if g.distance_to(c.global_position) < 4.6 else 0.0):
					g = q
			if flat(g).length() > 0.5:
				await _slip(c, g)
			else:
				# standing on it, shield toward him
				steer(d)
				hold("move_forward", err(d) > 0.3)
				hold("block", err(d) < (0.75 if ember.guarding else 0.3))      # (raised, it keeps its facing: down again to turn)
				await tick()
			continue
		await _slip(c, f.SLEEP + (ember.global_position - c.global_position).normalized() * 10.8)
	release_all()
	print("   Wick: %.0f s (%.0f, %.0f, %.0f), put %d to bed, lit %d again, guttered %d, pinched %d" % [(frames - t0) * DT, marks[1] * DT, marks[2] * DT, marks[3] * DT, c.tends, c.relit, c.guttered, c.pinched])
	if died:
		return false
	if c.state != "sleep":
		problem("he will not sleep: stage %d, %s" % [c.stage, c.state])
		return false
	await wait(6.0)
	return GameState.flag("understair_boss")


## One frame toward a spot, giving him a wide berth.
func _slip(c: UnderStairChandler, to: Vector3) -> void:
	var g: Vector3 = flat(to)
	var d: Vector3 = flat(c.global_position)
	var way: Vector3 = g.normalized()
	if d.length() < 4.8 and way.dot(d.normalized()) > -0.2:
		var side: Vector3 = d.normalized().cross(Vector3.UP)
		if side.dot(g) < 0.0:
			side = -side
		way = (side - d.normalized() * (0.7 if d.length() < 3.6 else 0.15)).normalized()
	var o: Vector3 = (ember.global_position - f.SLEEP) * Vector3(1, 0, 1)
	if o.length() > 14.7:
		# in among the tombs and shelves along the wall: out into the hall first
		way = (way * 0.35 - o.normalized()).normalized()
	elif (o + way).length() > 14.9:
		way = (way - o.normalized() * way.dot(o.normalized())).normalized()
	# pushing at the corner of a bed gets nobody anywhere: step round it, one side and then the other
	if ember.global_position.distance_to(_slip_at) > 0.25:
		_slip_at = ember.global_position
		_slip_since = frames
	elif frames - _slip_since > 40:
		way = way.rotated(Vector3.UP, 1.7 if ((frames - _slip_since) / 70) % 2 == 0 else -1.7)
		if frames - _slip_since > 320:
			_slip_since = frames
	steer(way)
	hold("block", false)
	hold("move_forward", g.length() > 0.25)
	await tick()


func _s_root() -> bool:
	if not await opened(f._boss_out):
		return false
	if not await path([Vector3(3.51, LOW, -87.36), Vector3(0.0, LOW, -95.55), Vector3(0.0, LOW, -104.6)]):
		return false
	await use("Look at the map", f.map_it.global_position + Vector3(0, 0, 0.6), 0.6)
	await use("Look at the footprints", f.prints_it.global_position + Vector3(0.6, 0, 1.0), 0.8)
	await path([Vector3(-4.6, LOW, -108.6), Vector3(1.0, LOW, -107.6), Vector3(4.4, LOW, -112.2)])
	if not await use("Take the medallion", Vector3(-0.4, LOW, -115.3), 0.5):
		return false
	await wait(0.6)
	if not Medal.has("understair"):
		problem("the medallion is not hers")
	await use("Look at the mural", Vector3(3.6, LOW, -116.8), 0.8)
	if not await path([Vector3(4.4, LOW, -112.2)]):
		return false
	if not await go(f.exit_it.global_position + Vector3(-1.0, 0, -0.4), 0.6):
		return false
	for i in 40:
		await tick()
		if GameState.prompt_text.begins_with("Go up"):
			break
	if not GameState.prompt_text.begins_with("Go up"):
		problem("no way out: %s" % GameState.prompt_text)
		return false
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	_jumped = true
	for i in 200:
		await get_tree().physics_frame
		if GameState.flag("understair_done"):
			break
	return GameState.flag("understair_done")
