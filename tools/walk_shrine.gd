extends Node
## Plays the Mirrormere Shrine the way a person does: one continuous run, real input actions only,
## no teleporting, no healing by the test. A small bot steers Ember along waypoints, fights what is in the
## way, rides the rafts, works the tide, and reports where it got stuck, hurt or killed.
## Usage: ./godot --path . --fixed-fps 60 res://tools/walk_shrine.tscn -- play            (the walk)
##        ./godot --path . --fixed-fps 60 res://tools/walk_shrine.tscn -- play extras     (fault tests)

const ElitePlay := preload("res://tools/elite_play.gd")
const OUT := "res://screens/"
const ACTIONS: Array[String] = ["move_forward", "move_back", "move_left", "move_right", "jump", "attack", "block", "flare", "interact"]

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var sh: Shrine
var frames := 0
var abort := ""                 # "", "death", "dunk", "stuck"
var stage_name := ""
var deaths: Array[String] = []
var dunks: Array[String] = []
var problems: Array[String] = []
var messages: Array[String] = []
var rows: Array[String] = []
var read_time := 0.0
var shots := 0
var fails := 0
var _taps: Array[String] = []
var _tap_at: Dictionary = {}
var _snap_i := 0
var _snapped: Dictionary = {}
var _msg_cur := ""
var _msg_wait := 0
var _last_pos := Vector3.ZERO
var _last_hearts := 0
var _warp_ok := 0
var _ignored: Dictionary = {}
var _lost := 0
var _stage_lost := 0
var _blocked_f := -999          # the frame her shield last caught a blow
var _brute_id := 0
var _guard_f := 0               # since when she has stood guarding against the brute in front of her


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if OS.get_cmdline_user_args().has("extras"):
		await _extras()
	elif OS.get_cmdline_user_args().has("looks"):
		await _looks()
	else:
		await _run()
	get_tree().quit()


# ------------------------------------------------------------------ the bot's hands

func _hold(a: String) -> void:
	if not Input.is_action_pressed(a):
		Input.action_press(a)


func _let(a: String) -> void:
	if Input.is_action_pressed(a):
		Input.action_release(a)


## Press for one frame. (A press only counts as "just pressed" on the following physics frame, and pressing
## again on the frame of the release swallows it - so taps of one action are kept three frames apart.)
func _tap(a: String) -> void:
	if frames - int(_tap_at.get(a, -9)) < 3 or Input.is_action_pressed(a):
		return
	_tap_at[a] = frames
	Input.action_press(a)
	_taps.append(a)


func _release_all() -> void:
	for a in ACTIONS:
		_let(a)
	_taps.clear()


func _note(text: String) -> void:
	print("      %s" % text)


func _problem(text: String) -> void:
	problems.append("[%s] %s" % [stage_name, text])
	print("   !! %s" % text)


func _where() -> String:
	return str(ember.global_position.snapped(Vector3(0.1, 0.1, 0.1)))


## One physics frame of play, and everything the bot notices in it.
func _tick() -> void:
	await get_tree().physics_frame
	frames += 1
	for a in _taps:
		Input.action_release(a)
	_taps.clear()
	var p: Vector3 = ember.global_position
	# messages: note each one, read it for a moment, dismiss it with the button a player would use
	var msg: String = GameState.message_text
	if msg != _msg_cur:
		_msg_cur = msg
		_msg_wait = 0
		if msg != "":
			messages.append("[%s] %s" % [stage_name, msg.replace("\n", " ")])
			read_time += 1.0 + msg.length() / 17.0
			if msg.begins_with("Ember collapses"):
				deaths.append("%s at %s" % [stage_name, _where()])
				abort = "death"
				print("   !! DIED in %s at %s" % [stage_name, _where()])
	if msg != "":
		_msg_wait += 1
		if _msg_wait > 24:
			_tap("interact")
			_msg_wait = 8
	# hearts
	if GameState.hearts < _last_hearts:
		_lost += _last_hearts - GameState.hearts
		_stage_lost += _last_hearts - GameState.hearts
		_note("-%d heart at %s (%d left)" % [_last_hearts - GameState.hearts, _where(), GameState.hearts])
	_last_hearts = GameState.hearts
	# thrown somewhere else: a dunking or a respawn
	if _warp_ok > 0:
		_warp_ok -= 1
	elif p.distance_to(_last_pos) > 2.5:
		if abort == "":
			abort = "dunk"
		dunks.append("%s: from %s to %s" % [stage_name, str(_last_pos.snapped(Vector3(0.1, 0.1, 0.1))), _where()])
		_note("thrown from %s back to %s" % [str(_last_pos.snapped(Vector3(0.1, 0.1, 0.1))), _where()])
	if p.y < -13.0:
		_problem("fell out of the world at %s" % _where())
	_last_pos = p


func _wait(n: int) -> void:
	for i in n:
		await _tick()


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _steer(to: Vector3) -> void:
	var d: Vector3 = to - ember.global_position
	if Vector2(d.x, d.z).length() > 0.01:
		rig.yaw = atan2(-d.x, -d.z)
		rig.rotation.y = rig.yaw      # now, not at the next drawn frame: her stick reads the camera


func _facing_err(to: Vector3) -> float:
	var d: Vector3 = to - ember.global_position
	return absf(angle_difference(ember.rotation.y, atan2(d.x, d.z)))


func _floor_ahead(toward: Vector3, dist: float = 0.75) -> bool:
	var d: Vector3 = toward - ember.global_position
	d.y = 0.0
	if d.length() < 0.01:
		return true
	var from: Vector3 = ember.global_position + d.normalized() * dist + Vector3(0, 0.6, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -1.5, 0), 5)
	q.exclude = [ember.get_rid()]
	return not ember.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _alive(e: Variant) -> bool:
	return is_instance_valid(e) and not (e as Node).is_queued_for_deletion()


func _foe(radius: float, moths: bool = true, among: Array = []) -> Node3D:
	var best: Node3D = null
	var best_d: float = radius
	for n: Variant in (among if not among.is_empty() else get_tree().get_nodes_in_group("enemy")):
		if not _alive(n) or _ignored.has(n.get_instance_id()):
			continue
		if not (n is Cinderling or n is Moth or n is FoeElite) or (n is Moth and not moths):
			continue
		var e := n as Node3D
		if absf(e.global_position.y - ember.global_position.y) > 5.0:
			continue
		var d: float = _flat(e.global_position, ember.global_position)
		if d < best_d and (not among.is_empty() or _sees(e)):
			best = e
			best_d = d
	return best


## Nothing solid between her and it: what is behind a wall is no business of hers yet.
func _sees(e: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(ember.global_position + Vector3(0, 1.2, 0), e.global_position + Vector3(0, 0.3, 0), 1)
	q.exclude = [ember.get_rid()]
	var hit: Dictionary = ember.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit["collider"] == e or (hit["collider"] is Node and (hit["collider"] as Node).is_in_group("enemy"))


## Walks to a point with real input. Fights whatever comes within reach on the way.
## soft = give up quietly instead of reporting a stuck.
func _walk(to: Vector3, tol: float = 0.35, soft: bool = false, fight: bool = true) -> bool:
	var best: float = 1e9
	var since := 0
	var total := 0
	var side := 1
	while true:
		await _tick()
		if abort != "":
			_release_all()
			return false
		if GameState.message_text != "":
			_let("move_forward")
			continue
		if fight and (_foe(4.2) != null or _moth_incoming(0.8) != null):
			_let("move_forward")
			if not await _fight(6.5, 1500):
				return false
			best = 1e9
			since = 0
			continue
		var d: float = _flat(to, ember.global_position)
		if d < tol:
			break
		_steer(to)
		_hold("move_forward")
		total += 1
		if d < best - 0.04:
			best = d
			since = 0
		else:
			since += 1
		if since == 40 or since == 100:
			# shoulder round whatever is in the way, as anyone does
			side = -side
			var fwd: Vector3 = (to - ember.global_position) * Vector3(1, 0, 1)
			var lat: Vector3 = fwd.normalized().cross(Vector3.UP) * float(-side)     # her left when side > 0
			if not _floor_ahead(ember.global_position + lat * 5.0, 1.6):
				side = -side
				lat = -lat
			if _floor_ahead(ember.global_position + lat * 5.0, 1.6):
				var a: String = "move_left" if side > 0 else "move_right"
				_hold(a)
				_tap("jump")
				for i in 22:
					await _tick()
				_let(a)
		if since > 180 or (soft and since > 100):
			_release_all()
			if not soft:
				_problem("STUCK walking to %s: no progress for 3 s at %s (%.1f m short)" % [str(to), _where(), d])
				abort = "stuck"
			return false
	_let("move_forward")
	return true


func _route(points: Array) -> bool:
	# start from whichever waypoint is nearest (so a retry after a respawn picks the route up)
	var first := 0
	var best: float = 1e9
	for i in points.size():
		var p: Vector3 = points[i]
		var d: float = _flat(p, ember.global_position)
		if d < best:
			best = d
			first = i
	for i in range(first, points.size()):
		var p: Vector3 = points[i]
		if not await _walk(p, 0.4):
			return false
	return true


## Jump from where she stands, hold jump to glide, steer to `to`, let go over it.
## run = the most frames she runs before jumping; she jumps sooner if the floor ends in front of her.
func _hop(to: Vector3, tol: float = 1.1, run: int = 45) -> bool:
	var from: Vector3 = ember.global_position
	_steer(to)
	_hold("move_forward")
	for i in run:
		await _tick()
		_steer(to)
		if i >= 3 and not _floor_ahead(to, 0.5):
			break
	_hold("jump")
	var landed := false
	for i in 720:
		await _tick()
		if abort != "":
			_release_all()
			return false
		var d: float = _flat(to, ember.global_position)
		_steer(to)
		if d < 0.3:
			_let("move_forward")
		else:
			_hold("move_forward")
		if d < 0.7 and ember.global_position.y > to.y + 0.25 and ember.velocity.y <= 0.0:
			_let("jump")
		elif i > 2:
			_hold("jump")
		if i > 14 and ember.is_on_floor():
			landed = true
			break
	_release_all()
	await _wait(6)
	if abort != "":
		return false
	var ok: bool = landed and _flat(to, ember.global_position) < tol + 0.5 and absf(ember.global_position.y - to.y) < 0.8
	if not ok:
		_problem("HOP from %s to %s failed: ended at %s" % [str(from.snapped(Vector3(0.1, 0.1, 0.1))), str(to), _where()])
		abort = "stuck"
	return ok


## Walks to the take-off point, then hops.
func _leap(takeoff: Vector3, to: Vector3, run: int = 45) -> bool:
	if not await _walk(takeoff, 0.25):
		return false
	await _wait(4)
	return await _hop(to, 1.1, run)


## Turns to face a point (shield up keeps her from running off) and throws a bolt.
func _bolt_at(target: Vector3) -> bool:
	for i in 200:
		if ember._flare_cd <= 0.0 and GameState.message_text == "":
			break
		await _tick()
	# (the shield keeps the way it was raised: she turns with it down, by touches of the stick)
	_let("block")
	for i in 130:
		_steer(target)
		if _facing_err(target) < 0.02 and i > 3:
			break
		if i % 3 == 0:
			_hold("move_forward")
		else:
			_let("move_forward")
		await _tick()
	_let("move_forward")
	await _tick()
	_tap("flare")
	await _wait(4)
	return abort == ""


## Swings the sword at something standing at `at`.
func _strike(at: Vector3, reach: float = 1.5) -> bool:
	if not await _walk(at, reach, false, false):
		return false
	_steer(at)
	_hold("move_forward")
	for i in 6:
		await _tick()
		_steer(at)
	_let("move_forward")
	for i in 60:
		if ember._attack < 0.0 and GameState.message_text == "":
			break
		await _tick()
	_tap("attack")
	await _wait(28)
	return abort == ""


## Presses interact when the on-screen prompt offers what is expected.
func _use(prefix: String, warp: bool = false) -> bool:
	for i in 90:
		await _tick()
		if abort != "":
			return false
		if GameState.message_text != "":
			continue
		if GameState.prompt_text.begins_with(prefix):
			if warp:
				_warp_ok = 30
			_tap("interact")
			await _wait(3)
			return true
	_problem("PROMPT out of reach: wanted \"%s\" at %s, the screen offers \"%s\"" % [prefix, _where(), GameState.prompt_text])
	abort = "stuck"
	return false


## Waits (dismissing messages) until nothing is on screen.
func _read() -> void:
	await _wait(4)
	for i in 1200:
		if GameState.message_text == "":
			break
		await _tick()
	await _wait(14)


func _snap(pitch: float = -0.28, turn: float = 0.0) -> void:
	_snap_i += 1
	if _snapped.has(stage_name + str(_snap_i)):
		return
	_snapped[stage_name + str(_snap_i)] = true
	await _read()
	_release_all()
	rig.yaw += turn
	rig.pitch = pitch
	await _wait(16)
	shots += 1
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "walk_shrine_%d.png" % shots)
	print("      (screenshot walk_shrine_%d.png at %s)" % [shots, _where()])
	rig.pitch = -0.22


# ------------------------------------------------------------------ fighting

## How fast a moth is closing on her chest, in m/s (negative: going away).
func _closing(m: Moth) -> float:
	var rel: Vector3 = ember.global_position + Vector3(0, 0.9, 0) - m.global_position
	if rel.length() < 0.01:
		return 0.0
	return m.velocity.dot(rel.normalized())


## A glob of eel-spit that will reach her within `eta` seconds, if there is one.
func _glob_incoming(eta: float) -> Node3D:
	var chest: Vector3 = ember.global_position + Vector3(0, 0.9, 0)
	var best: Node3D = null
	var best_t: float = eta
	for n: Variant in get_tree().get_nodes_in_group("shrine_glob"):
		if not _alive(n):
			continue
		var g := n as Node3D
		var vel: Vector3 = g.get("vel")
		if vel.length() < 0.1:
			continue
		var rel: Vector3 = chest - g.global_position
		var along: float = rel.dot(vel.normalized())
		var t: float = along / vel.length()
		if t > 0.0 and t < best_t and (rel - vel.normalized() * along).length() < 1.0:
			best_t = t
			best = g
	return best


## A moth that will be on her within `eta` seconds, if there is one: it comes before anything else.
func _moth_incoming(eta: float) -> Moth:
	var best: Moth = null
	var best_t: float = eta
	for n: Variant in get_tree().get_nodes_in_group("enemy"):
		if not _alive(n) or not n is Moth or _ignored.has(n.get_instance_id()):
			continue
		var m := n as Moth
		var c: float = _closing(m)
		if c < 2.5:
			continue
		var t: float = (ember.global_position + Vector3(0, 0.9, 0)).distance_to(m.global_position) / c
		if t < best_t and _sees(m):
			best_t = t
			best = m
	return best


func _combat_step(e: Node3D) -> void:
	var me: Vector3 = ember.global_position
	var at: Vector3 = e.global_position
	var d: float = _flat(at, me)
	var ready: bool = ember._attack < 0.0
	_steer(at)
	if e is Moth:
		var m := e as Moth
		_let("block")
		var chest: Vector3 = me + Vector3(0, 0.9, 0)
		var closing: float = _closing(m)
		if m._dive > 0.0 or closing > 2.5:
			# coming at her (whether it is still beating its wings or only gliding in): face it, and
			# time the cut to how fast it is coming, so the blade is live as it arrives
			if _facing_err(at) > 0.25 and _floor_ahead(at, 0.6):
				_hold("move_forward")
			else:
				_let("move_forward")
			if ready and chest.distance_to(at) < 1.9 + 0.15 * maxf(closing, 0.0) and _facing_err(at) < 1.2:
				_tap("attack")
		elif d > 5.0 and _floor_ahead(at):
			_hold("move_forward")
		elif d < 2.6:
			# not underneath it: back off so that its dive comes in flat, onto the blade
			var away: Vector3 = me + (me - at).normalized() * 3.0 if d > 0.05 else me + Vector3(1, 0, 0)
			if _floor_ahead(away):
				_steer(away)
				_hold("move_forward")
			else:
				_let("move_forward")
		elif _facing_err(at) > 0.3 and _floor_ahead(at, 0.6):
			_hold("move_forward")
		else:
			_let("move_forward")
		return
	if e is FoeElite:
		var play: Dictionary = ElitePlay.step(e, ember)
		_steer(me + (play["aim"] as Vector3))
		for a: Array in [["block", play["block"]], ["move_forward", play["fwd"] and _floor_ahead(me + (play["aim"] as Vector3), 0.6)]]:
			if a[1]:
				_hold(a[0])
			else:
				_let(a[0])
		if play["atk"] and ready and not play["block"]:
			_tap("attack")
		return
	var c := e as Cinderling
	var r: float = 0.36 * c.size
	if c.size > 1.5:
		# a brute, as a person fights one: shield up while it is in the air or about to bite; the
		# moment the shield has caught a bite, or whenever it sits in the sword's reach but out of
		# its own, cut. Nothing waits on its timing: if no bite comes she stops waiting for one.
		var reach: float = 1.75 + r                       # how far out the blade finds its hide
		var jaws: bool = me.distance_to(at) < r + 0.6     # close enough to be bitten
		var caught: bool = frames - _blocked_f <= 16      # her shield has just turned a bite
		var airborne: bool = not c.is_on_floor()
		if _brute_id != c.get_instance_id():
			_brute_id = c.get_instance_id()
			_guard_f = frames
		if d > reach:
			_guard_f = frames
			if ready:
				_hold("block")
			if _floor_ahead(at) or _facing_err(at) > 0.3:
				_hold("move_forward")
			else:
				_let("move_forward")
		elif not caught and ((airborne and frames - _guard_f < 150) or (jaws and frames - _guard_f < 55)):
			if ready:
				_hold("block")
			if _facing_err(at) > 0.3:
				_hold("move_forward")
			else:
				_let("move_forward")
		else:
			_let("block")
			if _facing_err(at) > 0.3:
				_hold("move_forward")
			else:
				_let("move_forward")
			if ready and _facing_err(at) < 0.6:
				_tap("attack")
				_guard_f = frames
		return
	_let("block")
	if ready and d < 1.9 + r and _facing_err(at) < 0.6 and absf(at.y - me.y) < 1.9:
		_tap("attack")
	if (d > 1.3 or _facing_err(at) > 0.5) and _floor_ahead(at):
		_hold("move_forward")
	else:
		_let("move_forward")


## Fights everything within `radius` until none is left, or `limit` frames pass.
func _fight(radius: float, limit: int = 2400, until: Callable = Callable(), among: Array = []) -> bool:
	var n := 0
	while n < limit:
		await _tick()
		if abort != "":
			_release_all()
			return false
		if GameState.message_text != "":
			_let("move_forward")
			continue
		n += 1
		var e: Node3D = _foe(radius, true, among)
		var diver: Moth = _moth_incoming(0.7)
		if diver != null:
			e = diver
		if e == null:
			if e == null:
				if until.is_valid() and not until.call():
					_let("move_forward")
					continue
				break
		_combat_step(e)
		if OS.get_cmdline_user_args().has("trace") and n % 10 == 0:
			print("        f%d %s d=%.2f dy=%.2f err=%.2f atk=%.2f hp=%s fwd=%s floor=%s me=%s" % [n, e.get_class() if not (e is Moth) else "Moth", _flat(e.global_position, ember.global_position), e.global_position.y - ember.global_position.y, _facing_err(e.global_position), ember._attack, str(e.get("hp")), str(Input.is_action_pressed("move_forward")), str(_floor_ahead(e.global_position)), _where()])
	_let("move_forward")
	_let("block")
	if n >= limit:
		# what cannot be reached is left alone, as a player would leave it
		for m in get_tree().get_nodes_in_group("enemy"):
			if _alive(m) and (m is Moth or m is Cinderling or m is FoeElite) and _flat((m as Node3D).global_position, ember.global_position) < radius + 3.0 and _sees(m as Node3D):
				_ignored[m.get_instance_id()] = true
				_note("gave up on a %s at %s" % ["moth" if m is Moth else "cinderling", str((m as Node3D).global_position.snapped(Vector3(0.1, 0.1, 0.1)))])
	return true


## Breaks pots and gathers hearts nearby when she is hurt - what any player does.
func _forage(radius: float = 9.0) -> bool:
	var h_in: int = GameState.hearts
	var broke := 0
	for round in 8:
		if GameState.hearts >= GameState.max_hearts or abort != "":
			break
		var target: Node3D = null
		var best: float = radius
		var is_pot := false
		for n in sh.get_children() + _low_children():
			if not _alive(n) or _ignored.has(n.get_instance_id()):
				continue
			if n is HeartPickup or n is Pot:
				var p: Vector3 = (n as Node3D).global_position
				if absf(p.y - ember.global_position.y) > 1.2 or not _sees(n as Node3D) or not _floor_ahead(p + (p - ember.global_position).normalized() * 0.01, _flat(p, ember.global_position)):
					continue
				var d: float = _flat(p, ember.global_position) - (3.0 if n is HeartPickup else 0.0)
				if d < best:
					best = d
					target = n
					is_pot = n is Pot
		if target == null:
			break
		var at: Vector3 = target.global_position
		_ignored[target.get_instance_id()] = true
		if is_pot:
			if not await _walk(at, 1.25, true):
				_note("could not get to a pot at %s" % str(at.snapped(Vector3(0.1, 0.1, 0.1))))
				continue
			_steer(at)
			_hold("move_forward")
			await _wait(5)
			_let("move_forward")
			_tap("attack")
			await _wait(26)
			broke += 1
			await _walk(at, 0.3, true)
		else:
			await _walk(at, 0.3, true)
	_release_all()
	if h_in < GameState.max_hearts:
		_note("looked for hearts: %d pots broken, hearts %d -> %d" % [broke, h_in, GameState.hearts])
	return abort == ""


func _low_children() -> Array:
	var out: Array = []
	for c in sh.get_children():
		if c.get_class() == "Node3D" and c.get_child_count() > 0 and c.get_child(0) is Pot:
			out.append_array(c.get_children())
	return out


# ------------------------------------------------------------------ stages

func _stage(title: String, fn: Callable) -> bool:
	stage_name = title
	var f0: int = frames
	var h0: int = GameState.hearts
	_stage_lost = 0
	var d0: int = deaths.size()
	var ok := false
	var tries := 0
	print("-- %s" % title)
	while tries < 4:
		tries += 1
		_snap_i = 0
		abort = ""
		ok = await fn.call()
		_release_all()
		if ok or abort == "stuck" or abort == "":
			break
		_note("interrupted (%s) - picking the room up again from %s" % [abort, _where()])
		await _wait(50)
		await _read()
	var row: String = "%s  %-32s %5.0f s   hearts %d -> %d of %d (lost %d)%s%s" % ["PASS" if ok else "FAIL", title, (frames - f0) / 60.0, h0, GameState.hearts, GameState.max_hearts, _stage_lost, ("   deaths %d" % (deaths.size() - d0)) if deaths.size() > d0 else "", ("   tries %d" % tries) if tries > 1 else ""]
	rows.append(row)
	print(row)
	if not ok:
		fails += 1
	return ok


func _v(x: float, z: float, y: float = 0.0) -> Vector3:
	return Vector3(x, y, z)


func _check(what: String, cond: bool) -> void:
	if not cond:
		_problem("CHECK failed: %s" % what)
	else:
		_note("ok: %s" % what)


func _s_stair() -> bool:
	await _read()
	if not await _walk(_v(3.6, -7.2)):
		return false
	if not await _use("Read the plaque"):
		return false
	await _read()
	await _walk(_v(0.0, -4.0))
	await _snap(-0.25)
	# the treasury bars, without the wand
	if not GameState.has_item("wand"):
		await _walk(_v(-8.0, -4.0), 0.4, true)
		_check("treasury bars stop her without the wand", ember.global_position.x > -6.4 and sh._treasury_gate.position.y > 0.0)
		_tap("attack")
		await _wait(30)
		_check("a sword cannot ring the treasury crystal through the bars", sh._treasury_gate.position.y > 0.0)
	return await _route([_v(0, -6.0), _v(0, -12.0), _v(0, -15.4)])


func _s_hub() -> bool:
	if sh._door_watch.position.y > 0.0:
		if not await _walk(_v(0, -16.3)):
			return false
		if not await _use("Read the tablet"):
			return false
		await _read()
		await _snap(-0.5)
		var spots := {"heron": _v(-4.1, -20.0), "frog": _v(4.1, -20.0), "fish": _v(-4.1, -28.0), "owl": _v(4.1, -28.0)}
		# a first wrong try: one turn of the heron alone opens nothing
		if not await _walk(spots["heron"]):
			return false
		if not await _use("Turn the heron"):
			return false
		await _wait(40)
		_check("WRONG: one watcher turned, door still shut", sh._door_watch.position.y > 1.0)
		for id: String in ["heron", "frog", "fish", "owl"]:
			if not await _walk(spots[id]):
				return false
			for n in 4:
				if int(sh._watchers[id]["facing"]) != int(Shrine.VIGIL[id]):
					# pressed as fast as the game allows - an impatient player
					if not await _use("Turn the %s" % id):
						return false
					await _wait(14)
		await _read()
		await _wait(60)
		_check("watchers solved: north door open", sh._door_watch.position.y < -1.5)
		for id: String in sh._watchers:
			var node: Node3D = sh._watchers[id]["node"]
			var want: float = int(sh._watchers[id]["facing"]) * PI / 2.0
			_check("the %s statue really faces its vigil (%.2f rad off)" % [id, absf(angle_difference(node.rotation.y, want))], absf(angle_difference(node.rotation.y, want)) < 0.05)
	if sh._door_west.position.y > 0.0:
		if not await _walk(_v(-8.2, -24.0)):
			return false
		if not await _use("Try the door"):
			return false
		await _read()
	return await _walk(_v(8.0, -24.0))


func _s_lamp() -> bool:
	if not await _route([_v(8.0, -24.0), _v(12.0, -24.0), _v(16.0, -24.0)]):
		return false
	await _read()
	if not await _fight(10.0, 1800):
		return false
	if not await _walk(_v(16.2, -29.5)):
		return false
	if not await _use("Read the plaque"):
		return false
	await _read()
	await _walk(_v(16.5, -31.0))
	_steer(_v(26.0, -22.0))
	_hold("move_forward")
	await _wait(8)
	_let("move_forward")
	await _snap(-0.3)
	if not await _forage():
		return false
	return await _route([_v(16.0, -31.5), _v(16.0, -35.0), _v(16.0, -38.4)])


func _s_reeds() -> bool:
	if sh._reed_state < 2:
		if not await _walk(_v(17.0, -40.6), 0.4, false, false):
			return false
		await _wait(30)
		_check("gallery sealed behind her", sh._reed_state >= 1)
		if shots < 4:
			await _snap(-0.3)
		if not await _fight(40.0, 7200, func() -> bool: return sh._reed_state == 2, sh._reed_foes):
			return false
		await _wait(70)
	_check("gallery cleared, door open", sh._reed_state == 2 and sh._reed_door.position.y < -1.5)
	if sh._reed_chest._inter.enabled:
		if not await _walk(_v(23.0, -44.4)):
			return false
		if not await _use("Open the chest"):
			return false
		await _read()
	return await _forage(14.0)


func _s_nook() -> bool:
	if GameState.has_item("shrine_shard"):
		return await _nook_return()
	if ember.global_position.x < 33.0:
		var c: Vector3 = sh._timed_switch.global_position
		if not await _strike(c, 1.45):
			return false
		_check("crystal opens the timed gate", sh._timed > 0.0)
		var f0: int = frames
		if not await _route([_v(30.5, -45.0), _v(34.5, -45.0), _v(37.6, -45.0)]):
			return false
		_note("crystal to gate: %.1f s of the 6" % ((frames - f0) / 60.0))
		_check("through the timed gate", ember.global_position.x > 36.0)
	await _fight(13.0, 1500)
	if abort != "":
		return false
	await _walk(_v(38.4, -48.0))
	await _snap(-0.3, -0.5)
	if not await _leap(_v(39.2, -50.3), _v(46.4, -50.3)):
		return false
	if not await _walk(_v(48.9, -50.5)):
		return false
	if not await _use("Open the chest"):
		return false
	await _read()
	_check("ember shard taken", GameState.has_item("shrine_shard"))
	await _forage(6.0)
	return await _nook_return()


## Back from the nook's far ledge by way of the pile: two shorter glides.
func _nook_return() -> bool:
	if ember.global_position.x > 43.5 and ember.global_position.z < -47.0:
		if not await _leap(_v(47.0, -48.2), _v(46.0, -41.5)):
			return false
	if _flat(ember.global_position, _v(46.0, -41.5)) < 1.8:
		if not await _leap(_v(45.0, -41.8), _v(38.2, -42.5)):
			return false
	return ember.global_position.x < 40.5


func _s_nook_back() -> bool:
	if ember.global_position.x > 33.0:
		if not await _strike(_v(37.0, -51.6), 1.45):
			return false
		if not await _route([_v(37.0, -45.0), _v(34.0, -45.0), _v(30.0, -45.0)]):
			return false
	_check("back out through the timed gate", ember.global_position.x < 32.0)
	return await _route([_v(30.0, -45.0), _v(18.0, -41.0), _v(16.0, -38.0), _v(16.0, -31.0), _v(16.0, -24.0), _v(11.0, -24.0), _v(3.5, -24.0), _v(3.0, -31.0), _v(0.0, -34.5), _v(0.0, -39.3)])


func _tide_wait() -> void:
	await _wait(20)
	for i in 900:
		if not sh._tide_busy:
			break
		await _tick()
	await _wait(10)


func _s_cistern() -> bool:
	if not await _route([_v(0.0, -34.5), _v(0.0, -39.3)]):
		return false
	await _read()
	if not await _walk(_v(-5.5, -40.3)):
		return false
	if not await _use("Read the plaque"):
		return false
	await _read()
	await _fight(12.0, 1500)
	if abort != "":
		return false
	await _walk(_v(0.0, -40.4))
	await _snap(-0.42)
	if sh._tide_high:
		if not await _strike(sh._tide_stones["south"].global_position, 1.45):
			return false
		_check("south tide-stone answers the sword", sh._tide_busy or not sh._tide_high)
		await _tide_wait()
	_check("the water is down", not sh._tide_high)
	# down onto the rafts
	if not await _leap(_v(-3.0, -41.0), _v(-3.0, -45.5, -4.5)):
		return false
	if not await _leap(_v(-2.2, -46.3, -4.5), _v(1.8, -50.0, -4.5)):
		return false
	await _snap(-0.2, 0.9)
	if not await _leap(_v(2.8, -49.7, -4.5), _v(7.3, -48.0, -4.5)):
		return false
	if not await _leap(_v(8.0, -48.0, -4.5), _v(11.0, -48.0, Shrine.LOW), 5):
		return false
	return true


func _s_vestry() -> bool:
	if ember.global_position.y > -3.0:
		_problem("not in the vestry (respawned above?) at %s" % _where())
		abort = "stuck"
		return false
	await _walk(_v(10.2, -48.0, Shrine.LOW), 0.3)
	await _walk(_v(11.6, -48.0, Shrine.LOW), 0.3)
	await _snap(-0.18)
	if sh._vestry_chest._inter.enabled:
		if not await _walk(_v(14.3, -48.0, Shrine.LOW)):
			return false
		if not await _use("Open the chest"):
			return false
		await _read()
	await _forage(6.0)
	# on, at low water: by the rafts to the arch under the north ledge
	if not await _walk(_v(9.6, -48.0, Shrine.LOW), 0.3):
		return false
	if not await _walk(_v(7.4, -48.0, -4.5), 0.4):
		return false
	if not await _leap(_v(6.4, -48.4, -4.5), _v(1.8, -50.0, -4.5)):
		return false
	if not await _leap(_v(0.9, -51.0, -4.5), _v(-2.0, -55.5, -4.5)):
		return false
	if not await _leap(_v(-2.0, -56.5, -4.5), _v(-2.0, -59.6, Shrine.LOW)):
		return false
	return await _walk(_v(-2.0, -65.0, Shrine.LOW))


func _ring(which: int) -> bool:
	var b: ShrineBell = sh._bells[which]
	var at: Vector3 = b.global_position
	if not await _walk(Vector3(at.x + 2.6, at.y, at.z), 0.3):
		return false
	if not await _strike(at, 1.75):
		return false
	await _wait(12)
	return true


func _s_crypt_first() -> bool:
	if not await _route([_v(-2.0, -65.0, Shrine.LOW), _v(-1.0, -68.2, Shrine.LOW), _v(1.6, -68.3, Shrine.LOW)]):
		return false
	if not await _use("Read the plaque"):
		return false
	await _read()
	await _walk(_v(1.0, -72.0, Shrine.LOW))
	_steer(_v(-6.0, -74.0))
	_hold("move_forward")
	await _wait(10)
	_let("move_forward")
	await _snap(-0.2)
	if not sh._bells_done:
		# what anyone tries first: along the row, south to north
		var hung: Array[int] = [2, 0, 3, 1]
		for w in hung:
			if not await _ring(w):
				return false
		await _read()
		_check("WRONG round (along the row) rejected", not sh._bells_done and not sh._bell_chest.visible)
	return true


func _s_well_first() -> bool:
	if not await _route([_v(-2.0, -78.0, Shrine.LOW), _v(-2.0, -86.0, Shrine.LOW)]):
		return false
	await _wait(20)
	if not await _fight(16.0, 3600):
		return false
	if not await _walk(_v(1.6, -86.3, Shrine.LOW)):
		return false
	if not await _use("Read the plaque"):
		return false
	await _read()
	await _forage(12.0)
	if not GameState.has_item("wand"):
		var stone: Vector3 = sh._tide_stones["well_low"].global_position
		await _walk(_v(-2.0, -91.0, Shrine.LOW))
		await _snap(-0.2)
		await _walk(stone, 0.5, true, false)
		_check("the well's bars stop her", ember.global_position.x > stone.x + 1.5)
		_steer(stone)
		_hold("move_forward")
		_tap("attack")
		await _wait(30)
		_let("move_forward")
		_tap("attack")
		await _wait(30)
		_check("WITHOUT THE WAND: a sword through the bars cannot ring the well's tide-stone (she is %.2f m from it)" % _flat(stone, ember.global_position), not sh._tide_busy and not sh._tide_high)
		await _tide_wait()
	return await _route([_v(-2.0, -91.0, Shrine.LOW), _v(-2.0, -86.0, Shrine.LOW), _v(-2.0, -78.0, Shrine.LOW), _v(2.6, -73.9, Shrine.LOW)])


## Strike the stone on the floor, step onto the raft, ride it up, step off onto the balcony.
func _lift(stone: String, raft_z: float) -> bool:
	if not sh._tide_high:
		if not await _strike(sh._tide_stones[stone].global_position, 1.45):
			return false
		_check("tide-stone '%s' answers the sword" % stone, sh._tide_busy)
		if not await _walk(_v(3.3, raft_z - 2.4, Shrine.LOW), 0.3):
			return false
		if not await _hop(_v(3.3, raft_z, Shrine.LOW + 0.2), 1.1, 5):
			return false
		await _tide_wait()
		if abort != "":
			return false
	_check("LIFT: the raft carried her up (y %.2f)" % ember.global_position.y, absf(ember.global_position.y + 0.2) < 0.2)
	if not await _leap(_v(3.9, raft_z, -0.2), _v(6.6, raft_z), 5):
		return false
	return true


func _s_crypt_lift() -> bool:
	if ember.global_position.y < -2.0:
		if not await _lift("crypt_low", -70.0):
			return false
	await _snap(-0.5, 1.6)
	return await _route([_v(7.0, -70.0), _v(11.5, -70.0), _v(15.5, -70.0)])


func _s_loft() -> bool:
	if not await _route([_v(11.5, -70.0), _v(15.5, -70.0)]):
		return false
	if not await _fight(20.0, 5400):
		return false
	await _walk(_v(18.0, -68.5))
	_steer(_v(27.0, -66.0))
	_hold("move_forward")
	await _wait(8)
	_let("move_forward")
	await _snap(-0.25)
	if not await _walk(_v(27.2, -66.5)):
		return false
	if not await _use("Read the keeper's tablet"):
		return false
	await _read()
	if not await _route([_v(29.3, -68.0), _v(29.3, -69.5)]):
		return false
	if GameState.prompt_text.begins_with("Open") or true:
		if not await _use("Open the chest"):
			return false
		await _read()
	if not await _walk(_v(29.3, -68.0)):
		return false
	if not await _forage(16.0):
		return false
	return await _route([_v(22.0, -69.0), _v(15.5, -70.0), _v(11.5, -70.0), _v(7.0, -70.0)])


func _s_round() -> bool:
	if not sh._bells_done:
		if ember.global_position.y > -2.0:
			if sh._tide_high:
				if not await _walk(_v(7.0, -76.0)):
					return false
				if not await _strike(sh._tide_stones["crypt_high"].global_position, 1.45):
					return false
				await _tide_wait()
			_check("crypt balcony stone lowers the water", not sh._tide_high)
			if not await _leap(_v(5.5, -74.0), _v(1.5, -74.0, Shrine.LOW)):
				return false
		for w in Shrine.BELL_ORDER:
			if not await _ring(w):
				return false
		await _read()
		await _wait(50)
		_check("the keeper's round is accepted", sh._bells_done and sh._bell_chest.visible)
	if sh._bell_chest._inter.enabled:
		if not await _walk(_v(0.2, -73.0, Shrine.LOW)):
			return false
		if not await _use("Open the chest"):
			return false
		await _read()
	return true


## From the crypt floor at low water back to the cistern, up on the vestry raft, and over to the north ledge.
func _near(x: float, z: float, r: float = 2.1) -> bool:
	return _flat(ember.global_position, _v(x, z)) < r


func _s_back_up() -> bool:
	# (wherever a respawn has put her, the way on is the same as a player's)
	var p: Vector3 = ember.global_position
	if p.y > -1.0 and p.z < -64.0 and p.z > -81.0 and p.x > 4.5:
		if sh._tide_high:
			if not await _walk(_v(7.0, -76.0)):
				return false
			if not await _strike(sh._tide_stones["crypt_high"].global_position, 1.45):
				return false
			await _tide_wait()
		if not await _leap(_v(5.5, -74.0), _v(1.5, -74.0, Shrine.LOW)):
			return false
	if ember.global_position.y < -2.0 and ember.global_position.z < -57.9:
		if not await _route([_v(-1.0, -72.0, Shrine.LOW), _v(-2.0, -67.0, Shrine.LOW), _v(-2.0, -59.0, Shrine.LOW)]):
			return false
		if not await _hop(_v(-2.0, -55.5, -4.5)):
			return false
	if ember.global_position.y < -2.0:
		if _near(-3.0, -45.5):
			if not await _leap(_v(-2.2, -46.3, -4.5), _v(1.8, -50.0, -4.5)):
				return false
		if _near(-2.0, -55.5):
			if not await _leap(_v(-1.2, -54.6, -4.5), _v(1.8, -50.0, -4.5)):
				return false
		if _near(1.8, -50.0):
			if not await _leap(_v(2.8, -49.7, -4.5), _v(7.3, -48.0, -4.5)):
				return false
		if _near(7.3, -48.0):
			if not await _leap(_v(8.0, -48.0, -4.5), _v(10.6, -47.8, Shrine.LOW), 5):
				return false
		# the vestry stone: ring it, and get back on the raft before the water comes
		var stone: Vector3 = sh._tide_stones["vestry"].global_position
		if not await _strike(stone, 1.45):
			return false
		_check("vestry tide-stone answers the sword", sh._tide_busy)
		var f0: int = frames
		await _walk(_v(9.5, -48.0, Shrine.LOW), 0.3, true, false)
		await _walk(_v(7.4, -48.0), 0.5, true, false)
		_note("stone to raft: %.1f s" % ((frames - f0) / 60.0))
		await _tide_wait()
		if abort != "":
			return false
		_check("LIFT: the cistern raft carried her up (y %.2f)" % ember.global_position.y, absf(ember.global_position.y + 0.2) < 0.2)
	if ember.global_position.z > -42.0:
		if not await _leap(_v(-3.0, -41.0), _v(-3.0, -45.5, -0.2)):
			return false
	if _near(-3.0, -45.5):
		if not await _leap(_v(-2.2, -46.3, -0.2), _v(1.8, -50.0, -0.2)):
			return false
	if _near(7.3, -48.0):
		if not await _leap(_v(6.4, -48.4, -0.2), _v(1.8, -50.0, -0.2)):
			return false
	if _near(1.8, -50.0):
		if not await _leap(_v(0.9, -51.0, -0.2), _v(-2.0, -55.5, -0.2)):
			return false
	if _near(-2.0, -55.5):
		if not await _leap(_v(-2.0, -56.4, -0.2), _v(-2.0, -60.0)):
			return false
	return ember.global_position.z < -58.0 and ember.global_position.y > -0.3 and absf(ember.global_position.x) < 9.0


func _s_span() -> bool:
	if sh._lock_span.position.y > 0.0:
		if not await _walk(_v(-7.0, -60.0)):
			return false
		if not await _use("Unlock the door"):
			return false
		await _wait(70)
	if not await _route([_v(-7.0, -60.0), _v(-12.0, -60.0), _v(-15.0, -61.0)]):
		return false
	if not await _walk(_v(-15.3, -66.0)):
		return false
	if not await _use("Read the plaque"):
		return false
	await _read()
	await _fight(13.0, 1800)
	if abort != "":
		return false
	await _forage(10.0)
	await _walk(_v(-15.5, -70.0))
	await _snap(-0.3, 0.9)
	if not await _leap(_v(-16.4, -72.0), _v(-23.0, -72.0)):
		return false
	if not await _leap(_v(-23.9, -72.0), _v(-30.5, -72.5)):
		return false
	if not await _leap(_v(-30.5, -71.6), _v(-30.5, -65.2)):
		return false
	if not await _leap(_v(-30.5, -64.3), _v(-30.5, -59.5)):
		return false
	if sh._lock_pike.position.y > 0.0:
		if not await _walk(_v(-30.0, -58.4)):
			return false
		if not await _use("Unlock the door"):
			return false
		await _wait(70)
	await _forage(5.0)
	return await _route([_v(-30.0, -58.4), _v(-30.0, -54.5)])


func _s_pike() -> bool:
	if sh._pike_state < 2:
		if not await _walk(_v(-29.3, -50.3), 0.4, false, false):
			return false
		await _read()
		_check("the pool seals and the Old Pike wakes", sh._pike_state >= 1)
		var home: Vector3 = _v(-29.3, -50.3)
		var shot := false
		for i in 12000:
			await _tick()
			if abort != "":
				_release_all()
				return false
			if sh._pike_state == 2 or not _alive(sh._pike):
				break
			if GameState.message_text != "":
				continue
			var pk: ShrineLurker = sh._pike
			var st: String = pk._state
			var ready: bool = ember._attack < 0.0
			if st == "tell" or st == "up":
				var at: Vector3 = pk.global_position
				var out: Vector3 = (at - _v(-23.0, -45.0)).normalized()
				var rim: Vector3 = at + out * 1.95
				var d: float = _flat(at, ember.global_position)
				if _flat(rim, ember.global_position) > 0.35 and d > 1.7:
					_steer(rim if _flat(rim, ember.global_position) > 1.0 else at)
					_hold("move_forward")
					_let("block")
				else:
					_steer(at)
					if _facing_err(at) > 0.2 and d > 1.6:
						_hold("move_forward")
					else:
						_let("move_forward")
				if st == "up":
					if not shot and d < 3.0:
						shot = true
						shots += 1
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(OUT + "walk_shrine_%d.png" % shots)
						print("      (screenshot walk_shrine_%d.png: the Old Pike up)" % shots)
					if ready and d < 2.75 and _facing_err(at) < 0.5 and pk._hurt <= 0.0:
						_let("block")
						_tap("attack")
					elif not pk._acted and ready and (d >= 2.75 or pk._hurt > 0.0):
						_hold("block")      # too late to cut: take the bite or the spit on the shield
			else:
				_let("block")
				if _flat(home, ember.global_position) > 0.5:
					_steer(home)
					_hold("move_forward")
				else:
					_let("move_forward")
		_release_all()
		await _read()
		await _wait(60)
	_check("MINI-BOSS: the Old Pike is dead, the door is open again", sh._pike_state == 2 and sh._pike_door.position.y < 0.0)
	if not GameState.has_item("wand"):
		# first, the barred way out without the wand
		if not await _route([_v(-29.3, -50.3), _v(-30.0, -40.0), _v(-17.0, -39.2)]):
			return false
		await _walk(_v(-16.0, -34.0), 0.4, true, false)
		_check("WITHOUT THE WAND: the bars south of the pool stop her", ember.global_position.z < -36.7 and sh._pike_gate.position.y > 0.0)
		_tap("attack")
		await _wait(30)
		_check("a sword cannot reach the crystal past the bars", sh._pike_gate.position.y > 0.0)
		if not await _route([_v(-17.0, -39.2), _v(-30.0, -40.0), _v(-29.5, -50.0), _v(-23.0, -49.7)]):
			return false
		if not await _use("Open the chest"):
			return false
		await _read()
		_check("THE SUNSTONE WAND", GameState.has_item("wand"))
	await _forage(14.0)
	if sh._pike_gate.position.y > 0.0:
		if not await _route([_v(-29.5, -50.0), _v(-30.0, -40.0), _v(-16.0, -40.6)]):
			return false
		for n in 3:
			if sh._pike_gate.position.y > 0.0 and await _bolt_at(sh._pike_switch.global_position):
				await _wait(80)
		_check("REAL BOLT through the bars rings the crystal: bars down", sh._pike_gate.position.y < -1.5)
	return await _route([_v(-16.0, -40.6), _v(-16.0, -34.0)])


func _lamp_pos(i: int) -> Vector3:
	return sh._lamps_west[i].global_position


func _s_reflection() -> bool:
	if not await _route([_v(-16.0, -34.0), _v(-16.0, -31.5)]):
		return false
	await _read()
	if not await _fight(14.0, 2400):
		return false
	if sh._door_west.position.y > 0.0:
		if not await _walk(_v(-14.8, -24.0)):
			return false
		if not await _use("Lift the bar"):
			return false
		await _read()
	if not await _walk(_v(-16.2, -29.5)):
		return false
	if not await _use("Read the plaque"):
		return false
	await _read()
	if not sh._lamps_done:
		if sh._lamp_fails == 0:
			# wrong: as she remembers it, walking in - near lamp first on her left... the north-near lamp
			if not await _walk(_v(-16.0, -30.4)):
				return false
			await _bolt_at(_lamp_pos(4))
			await _wait(90)
			await _read()
			var any := false
			for l in sh._lamps_west:
				any = any or l.lit
			_check("WRONG lamp: the mere puts every flame out", not any and sh._lamp_fails == 1)
		for k in Shrine.LAMPS_LIT:
			var lp: Vector3 = _lamp_pos(k)
			if not await _walk(_v(-16.0, lp.z)):
				return false
			for n in 3:
				if not sh._lamps_west[k].lit:
					await _bolt_at(lp)
					await _wait(60)
			_check("lamp %d lit by a real bolt at %.1f m" % [k, absf(lp.x + 16.0)], sh._lamps_west[k].lit)
			await _read()
		_check("riddle of the two lamp halls solved", sh._lamps_done)
	await _walk(_v(-16.5, -31.0))
	_steer(_v(-26.0, -22.0))
	_hold("move_forward")
	await _wait(8)
	_let("move_forward")
	await _snap(-0.3)
	if sh._boss_chest._inter.enabled:
		if not await _walk(_v(-16.0, -18.3)):
			return false
		if not await _use("Open the chest"):
			return false
		await _read()
	_check("BOSS KEY", GameState.boss_key)
	await _forage(12.0)
	return await _route([_v(-16.0, -24.0), _v(-11.0, -24.0), _v(-7.5, -24.0)])


func _s_treasury() -> bool:
	if not await _route([_v(-7.5, -24.0), _v(-3.5, -24.0), _v(-2.5, -17.0), _v(0.0, -13.0), _v(0.0, -8.0), _v(-2.5, -4.0)]):
		return false
	var tb := 0
	for n in 10:
		if sh._treasury_gate.position.y > 0.0:
			await _bolt_at(sh._treasury_switch.global_position)
			tb += 1
			await _wait(60)
			await _walk(_v(-2.5, -4.0), 0.4, true, false)
	await _wait(60)
	_check("REAL BOLT: the treasury bars drop (%d bolts; the cinderlings behind the bars soak some up)" % tb, sh._treasury_gate.position.y < -1.5)
	if not await _route([_v(-5.0, -4.0), _v(-11.5, -4.0)]):
		return false
	if not await _fight(12.0, 2400):
		return false
	if not await _walk(_v(-15.0, -6.0)):
		return false
	if not await _use("Open the chest"):
		return false
	await _read()
	await _snap(-0.3, 0.8)
	await _forage(10.0)
	return await _route([_v(-11.5, -4.0), _v(-3.0, -4.0), _v(0.0, -8.0), _v(0.0, -13.0), _v(3.0, -17.0), _v(3.0, -31.0), _v(0.0, -34.5), _v(0.0, -39.3)])


func _s_to_well() -> bool:
	if ember.global_position.y > -2.0 and ember.global_position.z > -43.0:
		if sh._tide_high:
			if not await _strike(sh._tide_stones["south"].global_position, 1.45):
				return false
			await _tide_wait()
		if not await _leap(_v(-3.0, -41.0), _v(-3.0, -45.5, -4.5)):
			return false
		if not await _leap(_v(-2.2, -46.3, -4.5), _v(1.8, -50.0, -4.5)):
			return false
		if not await _leap(_v(0.9, -51.0, -4.5), _v(-2.0, -55.5, -4.5)):
			return false
		if not await _leap(_v(-2.0, -56.5, -4.5), _v(-2.0, -59.6, Shrine.LOW)):
			return false
	if not await _route([_v(-2.0, -65.0, Shrine.LOW), _v(-2.0, -78.0, Shrine.LOW), _v(-2.0, -86.0, Shrine.LOW), _v(2.0, -88.6, Shrine.LOW)]):
		return false
	if not sh._tide_high:
		if not await _walk(_v(3.3, -88.7, Shrine.LOW), 0.3):
			return false
		if not await _hop(_v(3.3, -91.0, Shrine.LOW + 0.2), 1.1, 5):
			return false
		var stone: Vector3 = sh._tide_stones["well_low"].global_position
		for n in 4:
			if not sh._tide_busy and not sh._tide_high:
				await _bolt_at(stone)
				await _wait(50)
		_check("REAL BOLT through the bars rings the well's tide-stone", sh._tide_busy or sh._tide_high)
		await _walk(_v(3.3, -91.0), 0.4, true, false)
		await _tide_wait()
		if abort != "":
			return false
	_check("LIFT: the well raft carried her up (y %.2f)" % ember.global_position.y, absf(ember.global_position.y + 0.2) < 0.2)
	if not await _leap(_v(3.9, -91.0, -0.2), _v(6.6, -91.0), 5):
		return false
	await _snap(-0.45, 1.3)
	return await _route([_v(7.0, -91.0), _v(11.5, -91.0), _v(15.5, -91.0)])


func _s_three() -> bool:
	if not await _route([_v(11.5, -91.0), _v(15.5, -91.0)]):
		return false
	if not await _fight(20.0, 5400):
		return false
	if not sh._three_done:
		if not await _walk(_v(23.0, -85.3)):
			return false
		if not await _use("Read the tablet"):
			return false
		await _read()
		await _walk(_v(23.0, -84.0))
		_steer(_v(23.0, -96.0))
		_hold("move_forward")
		await _wait(8)
		_let("move_forward")
		await _snap(-0.12)
		for wrong: Array in [["ECHO", 23.0], ["SHADOW", 18.0]]:
			var x: float = wrong[1]
			if sh._three_moths.size() >= (1 if wrong[0] == "ECHO" else 2):
				continue
			if not await _walk(_v(x, -94.2)):
				return false
			if not await _use("Step through the door of the %s" % wrong[0], true):
				return false
			await _wait(10)
			_check("WRONG door (%s): set down at the entrance" % wrong[0], _flat(ember.global_position, _v(16.5, -91.0)) < 1.5 and not sh._three_done)
			await _read()
			if not await _fight(30.0, 2400, Callable(), sh._three_moths):
				return false
		if not await _walk(_v(28.0, -94.2)):
			return false
		if not await _use("Step through the door of the REFLECTION"):
			return false
		await _read()
		await _wait(70)
	_check("riddle of the three doors solved", sh._three_done)
	await _forage(14.0)
	if not await _route([_v(28.0, -94.2), _v(28.0, -98.4)]):
		return false
	if sh._lock_long.position.y > 0.0:
		if not await _use("Unlock the door"):
			return false
		await _wait(70)
	return await _walk(_v(28.0, -102.0))


func _s_long() -> bool:
	if ember.global_position.z > -119.0:
		if not await _route([_v(28.0, -98.4), _v(28.0, -102.0)]):
			return false
		if not await _walk(_v(22.0, -102.2)):
			return false
		if not await _use("Read the plaque"):
			return false
		await _read()
		await _snap(-0.33)
		_check("stepping stones still under water", sh._piles_up or sh._piles[0].position.y < -3.0)
		await _forage(8.0)
		# the eels: fire, while they are up
		var home: Vector3 = _v(24.0, -102.0)
		var n_eel := 0
		for i in 5400:
			await _tick()
			if abort != "":
				_release_all()
				return false
			if GameState.message_text != "":
				continue
			var eel: ShrineLurker = null
			for l in sh._lurkers:
				if _alive(l) and l.hp > 0 and (l._state == "tell" or l._state == "up"):
					eel = l
			var left := 0
			for l in sh._lurkers:
				if _alive(l) and l.hp > 0:
					left += 1
			if left == 0:
				break
			# spit on its way to her: turn the shield to it, whatever else she was about to do
			var glob: Node3D = _glob_incoming(0.7)
			if glob != null:
				_steer(glob.global_position)
				# (the shield keeps the way it was raised: turn first, with a touch of the stick, and only then raise it)
				if _facing_err(glob.global_position) > 0.3:
					_let("block")
					if frames % 3 == 0:
						_hold("move_forward")
					else:
						_let("move_forward")
				else:
					_let("move_forward")
					_hold("block")
				continue
			if eel == null:
				_let("block")
				if _flat(home, ember.global_position) > 0.6:
					_steer(home)
					_hold("move_forward")
				else:
					_let("move_forward")
				continue
			_steer(eel.global_position)
			if eel._state == "tell" or _facing_err(eel.global_position) > 0.03:
				if _facing_err(eel.global_position) > 0.03:
					_let("block")
				else:
					_hold("block")
				if _facing_err(eel.global_position) > 0.02 and frames % 3 == 0 and ember.global_position.z > -103.2:
					_hold("move_forward")
				else:
					_let("move_forward")
			else:
				_let("move_forward")
				_let("block")
				if ember._flare_cd <= 0.0 and ember._charge <= 0.0:
					_tap("flare")
					n_eel += 1
		_release_all()
		var eels_left := 0
		for l in sh._lurkers:
			if _alive(l) and l.hp > 0:
				eels_left += 1
		_check("both mere-eels killed with bolts from the shore (%d bolts)" % n_eel, eels_left == 0)
		var stands: Array = [_v(16.5, -102.2), _v(29.5, -102.2)]
		for k in 2:
			for n in 5:
				if sh._fires[k].lit:
					break
				if not await _walk(stands[k]):
					return false
				await _bolt_at(sh._fires[k].global_position)
				await _wait(75)
			_check("fire %d lit by a real bolt (%.0f m)" % [k, _flat(sh._fires[k].global_position, stands[k])], sh._fires[k].lit)
		await _read()
		await _wait(110)
		_check("both fires: the stones rise", sh._piles_up and absf(sh._piles[0].position.y) < 0.05)
		await _forage(10.0)
		if not await _leap(_v(26.0, -103.4), _v(26.0, -110.0)):
			return false
		await _snap(-0.3)
		if not await _leap(_v(25.3, -110.6), _v(20.0, -114.5)):
			return false
		if not await _leap(_v(20.0, -115.4), _v(20.0, -121.6)):
			return false
	await _wait(10)
	_check("hub statue woken", sh._hub_statue.enabled)
	if not await _walk(_v(17.3, -122.3)):
		return false
	if not await _use("Let the stone bird carry you back", true):
		return false
	await _wait(30)
	_check("WARP: long water -> hub", _flat(ember.global_position, _v(6.0, -17.5)) < 1.0)
	if not await _walk(_v(7.3, -17.6), 0.3):
		return false
	if not await _use("Let the stone bird carry you to the Long Water", true):
		return false
	await _wait(30)
	_check("WARP: hub -> long water", ember.global_position.z < -119.0)
	await _forage(12.0)
	if not await _walk(_v(23.0, -122.3)):
		return false
	if sh._boss_door.position.y > 0.0:
		if not await _use("Open the great door"):
			return false
		await _wait(70)
	_check("boss door open", sh._boss_door.position.y < -1.5)
	return await _walk(_v(23.0, -128.6))


func _s_warden() -> bool:
	if sh._fight < 2:
		if not await _walk(_v(23.0, -131.6), 0.4, false, false):
			return false
		await _wait(10)
		await _read()
		_check("the pool seals; the Stillwater Warden wakes", sh._fight >= 1 and sh._warden != null)
		var bolts := 0
		var snapped := false
		var wf0: int = frames
		var wh0: int = _lost
		for i in 21600:
			await _tick()
			if abort != "":
				_release_all()
				return false
			if sh._fight == 2 or not _alive(sh._warden):
				break
			if GameState.message_text != "":
				continue
			var w: ShrineWarden = sh._warden
			if w.hp <= 0:
				continue
			var at: Vector3 = w.global_position
			var d: float = _flat(at, ember.global_position)
			var ready: bool = ember._attack < 0.0
			_steer(at)
			if w.wave_due(d) and ember.is_on_floor():
				# the ring of water: over it
				_let("block")
				_tap("jump")
			elif w.burning > 0.0:
				_let("block")
				if d > 2.5:
					_hold("move_forward")
				else:
					_let("move_forward")
				if ready and d < 2.9 and _facing_err(at) < 0.5 and w._hurt <= 0.0:
					_tap("attack")
			elif w._state == "windup" or w._state == "slam":
				# shield up, facing it - and fire into the open chest as it rears
				_hold("block")
				if _facing_err(at) > 0.1:
					_hold("move_forward")
				else:
					_let("move_forward")
					if not w.kindled and w.core_open() and ember._flare_cd <= 0.0 and ember._charge <= 0.0:
						_tap("flare")
						bolts += 1
						if not snapped:
							snapped = true
							await _wait(3)
							shots += 1
							await RenderingServer.frame_post_draw
							get_viewport().get_texture().get_image().save_png(OUT + "walk_shrine_%d.png" % shots)
							print("      (screenshot walk_shrine_%d.png: the Warden rearing, chest open)" % shots)
			elif w._state == "recover":
				_let("block")
				if _facing_err(at) > 0.06:
					_hold("move_forward")
				else:
					_let("move_forward")
					if w.core_open() and ember._flare_cd <= 0.0 and ember._charge <= 0.0:
						_tap("flare")
						bolts += 1
			else:
				# bait it: walk into its reach behind the shield
				if d > 3.6:
					_let("block")
					_hold("move_forward")
				else:
					_hold("block")
					if _facing_err(at) > 0.15:
						_hold("move_forward")
					else:
						_let("move_forward")
		_release_all()
		_note("the Warden fight itself: %.0f s, %d bolts thrown, %d hearts lost" % [(frames - wf0) / 60.0, bolts, _lost - wh0])
		await _read()
		await _wait(80)
	_check("BOSS: the Stillwater Warden is down", sh._fight == 2 and GameState.flags.get("warden_down", false) == true)
	_check("both arena doors open", sh._door_pool_in.position.y < -1.5 and sh._door_pool_out.position.y < -1.5)
	return true


func _s_vault() -> bool:
	if not await _route([_v(23.0, -146.0), _v(23.0, -152.0), _v(23.0, -156.5)]):
		return false
	await _snap(-0.2)
	if not await _walk(_v(19.5, -157.2)):
		return false
	if not await _use("Look at the mural"):
		return false
	await _read()
	if not await _leap(_v(23.0, -158.4), _v(23.0, -160.6, 0.4), 5):
		return false
	if not await _use("Open the chest"):
		return false
	await _read()
	if not await _route([_v(25.0, -162.6, 0.4), _v(26.4, -163.0)]):
		return false
	if not await _use("Step into the light"):
		return false
	for i in 300:
		await get_tree().physics_frame
		if main.area_name == "field":
			break
	_check("EXIT: back in the field", main.area_name == "field")
	return main.area_name == "field"


## main.gd as far as this dungeon needs it - used only when the real one will not compile because another
## area's script is half-written. Same player, camera, HUD, dungeon light, goto and respawn.
class StandIn extends Node3D:
	var player: EmberPlayer
	var rig: FollowCamera
	var hud: Hud
	var area: Node3D
	var area_name := ""

	func _ready() -> void:
		add_to_group("main")
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.02, 0.01, 0.02)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.45, 0.42, 0.62)
		env.ambient_light_energy = 0.30
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.glow_enabled = true
		env.glow_intensity = 0.7
		env.glow_bloom = 0.06
		env.glow_hdr_threshold = 1.0
		env.fog_enabled = true
		env.fog_light_color = Color(0.10, 0.05, 0.06)
		env.fog_density = 0.012
		env.fog_sky_affect = 0.0
		env.ssao_enabled = true
		env.ssao_intensity = 1.2
		var we := WorldEnvironment.new()
		we.environment = env
		add_child(we)
		var sun := DirectionalLight3D.new()
		sun.light_color = Color(1.0, 0.90, 0.76)
		sun.light_energy = 0.22
		sun.shadow_enabled = false
		sun.rotation_degrees = Vector3(-75, 20, 0)
		add_child(sun)
		player = EmberPlayer.new()
		player.name = "Ember"
		add_child(player)
		rig = FollowCamera.new()
		rig.target = player
		rig.capture_mouse = false
		add_child(rig)
		var layer := CanvasLayer.new()
		hud = Hud.new()
		layer.add_child(hud)
		add_child(layer)
		GameState.new_game()

	func goto(target: String, _instant: bool = false) -> void:
		player.frozen = true
		if area:
			area.queue_free()
			area = null
			await get_tree().process_frame
		area_name = target
		if target == "shrine":
			area = Shrine.new()
			area.name = "Area"
			add_child(area)
			var spawn: Array = area.spawn_for("field")
			player.global_position = spawn[0]
			player.rotation.y = spawn[1]
			player.velocity = Vector3.ZERO
			rig.global_position = player.global_position + Vector3(0, 1.35, 0)
			rig.yaw = float(spawn[1]) + PI
		await get_tree().physics_frame
		player.frozen = target != "shrine"

	func respawn() -> void:
		var spawn: Array = area.respawn_point()
		player.global_position = spawn[0]
		player.velocity = Vector3.ZERO


func _boot(max_hearts: int = 4) -> void:
	main = load("res://main.tscn").instantiate()
	if not ("player" in main):
		print("NOTE: scripts/main.gd does not compile right now (another area's script is half-written); using this test's stand-in for it.")
		main.free()
		main = StandIn.new()
	add_child(main)
	for i in 50:
		await get_tree().physics_frame
	ember = main.player
	ember.blocked.connect(func() -> void: _blocked_f = frames)
	rig = main.rig
	GameState.give_item("emberblade")
	GameState.give_item("wingshield")
	GameState.give_item("phoenix_plume")
	GameState.max_hearts = max_hearts
	GameState.heal_full()
	GameState.clear_all_messages()
	await main.goto("shrine")
	for i in 20:
		await get_tree().physics_frame
	sh = main.area
	_last_pos = ember.global_position
	_last_hearts = GameState.hearts


func _run() -> void:
	await _boot()
	var plan: Array = [
		["1  Drowned Stair", _s_stair], ["3  Hall of Four Watchers", _s_hub], ["4  Hall of the Lamp", _s_lamp],
		["5  Reed Gallery (sealed fight)", _s_reeds], ["6  Heron's Nook (optional)", _s_nook], ["   back to the hub", _s_nook_back],
		["7  Tide Cistern, down at low water", _s_cistern], ["7b Drowned Vestry", _s_vestry], ["12 Bell Crypt, first look", _s_crypt_first],
		["14 Well of Rising, no wand", _s_well_first], ["12 Bell Crypt raft lift", _s_crypt_lift], ["13 Keeper's Loft", _s_loft],
		["12 Bell Crypt, the round", _s_round], ["7  back up through the cistern", _s_back_up], ["8  Sunken Span", _s_span],
		["9  Pike's Pool (mini-boss, wand)", _s_pike], ["10 Hall of the Reflection", _s_reflection], ["2  Treasury (optional)", _s_treasury],
		["14 Well of Rising, with the wand", _s_to_well], ["15 Hall of Three Doors", _s_three], ["16 The Long Water", _s_long],
		["17 Warden's Pool (boss)", _s_warden], ["18 Vault and exit", _s_vault]]
	var done := true
	for st: Array in plan:
		var title: String = st[0]
		var fn: Callable = st[1]
		if not await _stage(title, fn):
			done = false
			print("WALK STOPPED in \"%s\" at %s" % [title, _where()])
			break
	_release_all()
	print("")
	print("================ THE WALK ================")
	for r in rows:
		print(r)
	print("")
	print("every message shown (%d):" % messages.size())
	for m in messages:
		print("   " + m)
	print("")
	print("deaths: %d %s" % [deaths.size(), str(deaths)])
	print("thrown back by water: %d" % dunks.size())
	for d in dunks:
		print("   " + d)
	print("problems: %d" % problems.size())
	for p in problems:
		print("   " + p)
	var secs: float = frames / 60.0
	print("hearts lost in all: %d     sunstones: %d     shards: %d" % [_lost, GameState.sunstones, GameState.shards])
	print("bot time: %d min %02d s of play, plus %.0f s to read %d messages at a reader's pace = %.1f min" % [int(secs) / 60, int(secs) % 60, read_time, messages.size(), (secs + read_time) / 60.0])
	print("screenshots: %d" % shots)
	print("RESULT: %s" % ("WALK COMPLETE" if done and problems.is_empty() else ("WALK COMPLETE WITH PROBLEMS" if done else "WALK INCOMPLETE")))


# ------------------------------------------------------------------ fault tests (these may place her by hand)

var x_fails := 0


func _x(what: String, cond: bool, note: String = "") -> void:
	if not cond:
		x_fails += 1
	print("%s  %s%s" % ["PASS" if cond else "FAIL", what, ("   [" + note + "]") if note != "" else ""])


func _put(pos: Vector3) -> void:
	_release_all()
	ember.global_position = pos
	ember.velocity = Vector3.ZERO
	_warp_ok = 6
	abort = ""
	await _wait(14)
	abort = ""


func _clear() -> void:
	await _wait(2)
	GameState.clear_all_messages()
	await _wait(14)
	abort = ""


## The ordinary cinderlings and moths are not the subject of these tests.
func _sweep() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e is Cinderling or e is Moth or e is FoeElite) and _alive(e):
			(e as Node).queue_free()


func _reenter() -> void:
	_release_all()
	GameState.clear_all_messages()
	_warp_ok = 400
	await main.goto("shrine")
	for i in 60:
		await get_tree().physics_frame
	sh = main.area
	_last_pos = ember.global_position
	_last_hearts = GameState.hearts
	_warp_ok = 10
	GameState.clear_all_messages()
	_sweep()
	await _wait(10)
	abort = ""


func _in_safe_zone(p: Vector3) -> bool:
	for zn: Array in sh._safe_zones:
		if (zn[0] as Rect2).has_point(Vector2(p.x, p.z)) and absf(p.y - float(zn[2])) < 0.9:
			return true
	return false


## Drops her into water at `at` after standing her on `ledge`. Returns [was thrown back, hearts lost, where].
func _drop(ledge: Vector3, at: Vector3) -> Array:
	GameState.heal_full()
	sh._hurt_at = -99.0
	await _put(ledge)
	await _wait(20)
	var h0: int = GameState.hearts
	_last_hearts = h0
	await _put(at)
	var thrown := false
	for i in 300:
		await _tick()
		if _flat(ember.global_position, at) > 2.5:
			thrown = true
			break
	await _wait(40)
	abort = ""
	return [thrown, h0 - GameState.hearts, ember.global_position]


func _set_tide(high: bool) -> void:
	if sh._tide_high != high:
		sh._toggle_tide()
		await _tide_wait()


func _extras() -> void:
	await _boot()
	stage_name = "extras"
	GameState.clear_all_messages()
	await _wait(20)
	print("================ FAULT TESTS (placed by hand where noted) ================")
	_sweep()
	# ---- hub statue asleep before the far ledge has been reached
	await _put(_v(7.3, -17.6, 0.1))
	_x("hub warp statue offers nothing before the Long Water has been crossed", not GameState.prompt_text.begins_with("Let the stone bird"), "prompt \"%s\"" % GameState.prompt_text)
	# ---- every lock without a key (real interact)
	for lk: Array in [["Lock A (cistern -> span)", _v(-7.2, -60.0, 0.1), "Unlock the door", "small key", sh._lock_span], ["Lock C (span -> pike)", _v(-30.0, -58.4, 0.1), "Unlock the door", "small key", sh._lock_pike], ["Lock B (three doors -> long water)", _v(28.0, -98.5, 0.1), "Unlock the door", "small key", sh._lock_long]]:
		await _put(lk[1])
		var used: bool = await _use(str(lk[2]))
		await _wait(6)
		_x("%s without a key: refused with a message, stays shut" % lk[0], used and GameState.message_text.contains(str(lk[3])) and (lk[4] as Node3D).position.y > 1.0, GameState.message_text)
		await _clear()
	# ---- the well's stone, by burst and by blade, without the wand
	await _set_tide(false)
	await _put(Vector3(-4.6, Shrine.LOW + 0.1, -91.0))
	_steer(sh._tide_stones["well_low"].global_position)
	_hold("move_forward")
	await _wait(30)
	_tap("attack")
	await _wait(30)
	_hold("flare")
	await _wait(40)
	_let("flare")
	_let("move_forward")
	await _wait(30)
	_x("WITHOUT THE WAND at the well: sword and a held Q through the bars do nothing (she gets to %.2f m)" % _flat(ember.global_position, sh._tide_stones["well_low"].global_position), not sh._tide_busy and not sh._tide_high)
	# ---- sequence break: ring the crypt's floor stone and run for the well raft (real input)
	await _put(Vector3(3.3, Shrine.LOW + 0.1, -71.9))
	for f: Variant in sh._low_foes:
		if _alive(f):
			(f as Node).queue_free()
	await _strike(sh._tide_stones["crypt_low"].global_position, 1.45)
	var f0: int = frames
	abort = ""
	var made := true
	for wp: Vector3 in [_v(-2.0, -79.0, Shrine.LOW), _v(-2.0, -85.0, Shrine.LOW), _v(3.3, -88.9, Shrine.LOW)]:
		if made and not await _walk(wp, 0.4, true, false):
			made = false
	if made:
		made = await _hop(_v(3.3, -91.0, Shrine.LOW + 0.2), 1.1, 5)
	await _tide_wait()
	var rode: bool = made and ember.global_position.z < -84.0 and absf(ember.global_position.y + 0.2) < 0.3
	_x("SEQUENCE BREAK tried: crypt stone, then a dash for the well raft - the water wins (no wand, no well)", not rode, "ended at %s after %.1f s%s" % [_where(), (frames - f0) / 60.0, " - SHE MADE IT" if rode else ""])
	problems.clear()
	abort = ""
	await _clear()
	# ---- every pool at HIGH water
	await _set_tide(true)
	var pools: Array = [
		["Hall of the Lamp", _v(16.0, -24.0, 0.2), _v(26.5, -22.4, 0.5)], ["Hall of the Reflection", _v(-16.0, -24.0, 0.2), _v(-26.5, -22.4, 0.5)],
		["Heron's Nook", _v(38.0, -45.0, 0.2), _v(42.0, -45.0, 0.5)], ["Sunken Span", _v(-15.0, -66.0, 0.2), _v(-22.0, -66.0, 0.5)],
		["Long Water", _v(23.0, -102.0, 0.2), _v(23.0, -112.0, 0.5)], ["Tide Cistern", _v(0.0, -40.0, 0.2), _v(4.6, -45.0, 0.3)],
		["Tide Cistern from the north ledge", _v(4.0, -60.0, 0.2), _v(4.6, -53.5, 0.3)],
		["Drowned Vestry (flooded)", _v(0.0, -40.0, 0.2), Vector3(13.0, -2.6, -48.0)], ["undercroft tunnel (flooded)", _v(0.0, -40.0, 0.2), Vector3(-2.0, -2.6, -62.0)],
		["Bell Crypt (flooded)", _v(7.2, -70.0, 0.2), _v(-2.0, -73.0, 0.3)], ["Well of Rising (flooded)", _v(7.2, -91.0, 0.2), _v(-2.0, -91.0, 0.3)]]
	for pl: Array in pools:
		var r: Array = await _drop(pl[1], pl[2])
		var at: Vector3 = r[2]
		_x("HIGH water, %s: thrown back to a dry ledge for one heart" % pl[0], r[0] and int(r[1]) == 1 and ember.is_on_floor() and _in_safe_zone(at) and _flat(at, pl[1]) < 12.0, "to %s, -%d" % [str(at.snapped(Vector3(0.1, 0.1, 0.1))), r[1]])
		await _clear()
	# pike pool: by hand as well (it wakes the pike; that is fine)
	var rp: Array = await _drop(_v(-30.0, -51.0, 0.2), _v(-23.0, -45.0, 0.5))
	_x("HIGH water, Pike's Pool: thrown back inside the room for one heart", rp[0] and int(rp[1]) == 1 and _in_safe_zone(rp[2]) and (rp[2] as Vector3).z < -37.0 and (rp[2] as Vector3).z > -53.0, str(rp[2]))
	await _clear()
	# ---- LOW water
	await _set_tide(false)
	var r2: Array = await _drop(_v(0.0, -40.0, 0.2), _v(4.6, -45.0, 0.3))
	_x("LOW water, cistern basin from the south ledge: back on the south ledge (stone in reach), one heart", r2[0] and int(r2[1]) == 1 and _flat(r2[2], _v(0.0, -39.6)) < 1.5, str(r2[2]))
	await _clear()
	for dry: Array in [["Drowned Vestry", Vector3(12.0, Shrine.LOW + 0.1, -48.0)], ["undercroft tunnel", Vector3(-2.0, Shrine.LOW + 0.1, -62.0)], ["Bell Crypt floor", Vector3(-2.0, Shrine.LOW + 0.1, -73.0)], ["second tunnel", Vector3(-2.0, Shrine.LOW + 0.1, -82.0)], ["Well floor", Vector3(-2.0, Shrine.LOW + 0.1, -89.0)]]:
		GameState.heal_full()
		await _put(dry[1])
		var h0: int = GameState.hearts
		await _wait(120)
		_x("LOW water, %s: dry, walkable, harmless" % dry[0], _flat(ember.global_position, dry[1]) < 0.5 and GameState.hearts == h0 and ember.is_on_floor())
		for f: Variant in sh._low_foes:
			if _alive(f):
				(f as Node).queue_free()
	await _put(Vector3(12.0, Shrine.LOW + 0.1, -48.0))
	await _wait(20)
	var r3: Array = await _drop(Vector3(12.0, Shrine.LOW + 0.1, -48.0), Vector3(4.6, -4.0, -45.0))
	_x("LOW water, off a raft after visiting the vestry: back in the vestry (dry, its stone beside her), one heart", r3[0] and int(r3[1]) == 1 and _flat(r3[2], _v(11.5, -48.0)) < 1.5 and absf((r3[2] as Vector3).y - Shrine.LOW) < 0.5, str(r3[2]))
	await _clear()
	var r4: Array = await _drop(_v(16.0, -24.0, 0.2), _v(26.5, -22.4, 0.5))
	_x("LOW water, an upper pool is unchanged (Hall of the Lamp)", r4[0] and int(r4[1]) == 1 and _in_safe_zone(r4[2]))
	await _clear()
	# ---- caught on the floor by the rising water
	GameState.heal_full()
	await _put(_v(7.2, -70.0, 0.2))
	await _put(Vector3(-2.0, Shrine.LOW + 0.1, -73.0))
	await _wait(30)
	var hh: int = GameState.hearts
	sh._hurt_at = -99.0
	sh._toggle_tide()
	await _tide_wait()
	await _wait(30)
	_x("caught on the crypt floor by the rising water: set on a dry upper ledge, one heart", sh._tide_high and _in_safe_zone(ember.global_position) and GameState.hearts == hh - 1, "at %s" % _where())
	await _clear()
	# ---- a blow, then the water: the wetting is free
	_sweep()
	GameState.heal_full()
	await _put(_v(-15.0, -66.0, 0.2))
	await _wait(80)
	sh._hurt_at = -99.0
	var hm: int = GameState.hearts
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	await _wait(10)
	await _put(_v(-22.0, -66.0, 0.5))
	for i in 200:
		await _tick()
		if _flat(ember.global_position, _v(-22.0, -66.0)) > 2.5:
			break
	await _wait(100)
	_x("FAIR: bitten, then knocked into the water = ONE heart in all, not two", GameState.hearts == hm - 1, "hearts %d -> %d" % [hm, GameState.hearts])
	await _clear()
	# ---- cinder in water goes out
	var c1: Node3D = sh._spawn("cinderling", _v(26.5, -22.4, 1.0))
	await _wait(150)
	_x("a cinderling that ends up in a pool is put out (not left hopping on the bed)", not _alive(c1))
	# ---- nothing bites while a message is up
	GameState.heal_full()
	await _put(_v(0.0, -24.0, 0.2))
	var c2: Node3D = sh._spawn("cinderling", _v(1.0, -24.0, 0.3))
	var c3: Node3D = sh._spawn("moth", _v(0.0, -22.0, 2.0))
	await _wait(3)
	GameState.show_message("(a long tablet she is reading)")
	var hb: int = GameState.hearts
	_msg_wait = -100000
	for i in 300:
		await get_tree().physics_frame
	_x("reading a message with a cinderling and a moth on top of her: nothing moves, no heart lost", GameState.hearts == hb, "hearts %d -> %d" % [hb, GameState.hearts])
	_msg_wait = 0
	await _clear()
	await _wait(120)
	_x("... and they come alive again when it is dismissed", (_alive(c2) and (c2 as Node).process_mode == Node.PROCESS_MODE_INHERIT) or GameState.hearts < hb)
	for c: Node3D in [c2, c3]:
		if _alive(c):
			c.queue_free()
	GameState.heal_full()
	_last_hearts = GameState.hearts
	# ---- the timed gate cannot shut on her or behind her
	_sweep()
	await _put(_v(34.0, -45.0, 0.2))
	sh._move_door(sh._timed_gate, true)
	sh._timed = 0.3
	await _wait(150)
	_x("timed gate: it will not fall while she stands in the doorway", sh._timed_gate.position.y < -1.5 and ember.global_position.x > 33.0)
	await _put(_v(38.0, -45.0, 0.2))
	await _wait(150)
	_x("timed gate: shut once she is through ...", sh._timed_gate.position.y > 1.0)
	await _strike(_v(37.0, -51.6), 1.45)
	await _wait(60)
	_x("... and the crystal on the far side opens it again (real sword)", sh._timed_gate.position.y < -1.5)
	abort = ""
	# ---- a lamp's pile out in the pool is not a trap
	await _put(_v(16.0, -24.0, 0.2))
	await _wait(20)
	await _put(_v(24.0, -24.95, 0.4))
	for i in 300:
		await _tick()
	_x("a lamp pile out in the water is no trap: she slides off it into an ordinary dunking, back to the walk", _flat(ember.global_position, _v(16.0, -26.5)) < 1.0 and ember.is_on_floor(), "at %s" % _where())
	abort = ""
	GameState.heal_full()
	_last_hearts = GameState.hearts
	# ---- riddles, wrong then right
	await _set_tide(false)
	await _put(Vector3(0.0, Shrine.LOW + 0.1, -73.0))
	for b: int in [0, 1, 0, 3, 0, 1, 2, 2]:
		sh._bells[b].take_hit(ember, 1)
		await _wait(34)
	await _clear()
	_x("bells: several wrong rounds leave the chest hidden", not sh._bells_done and not sh._bell_chest.visible, "%d fails" % sh._bell_fails)
	for b: int in [0, 1, 0, 1, 2, 3, 0]:
		sh._bells[b].take_hit(ember, 1)
		await _wait(34)
	_x("bells: a false start that happens to begin the round again (drop, brook, DROP, brook, river, mere, drop) is accepted", sh._bells_done)
	await _clear()
	await _set_tide(true)
	await _put(_v(-16.0, -24.0, 0.2))
	for k: int in [0, 1, 2]:
		sh._lamps_west[k].on_flare(sh._lamps_west[k].global_position + Vector3(0, 1.15, 0))
		await _wait(20)
	await _wait(60)
	var lit := 0
	for l in sh._lamps_west:
		if l.lit:
			lit += 1
	_x("lamps: two right and one wrong puts all three out", lit == 0 and not sh._lamps_done and not sh._boss_chest.visible)
	await _clear()
	sh._lamps_west[4].on_flare(sh._lamps_west[4].global_position + Vector3(0, 1.15, 0))
	await _wait(70)
	var hinted := false
	for m in messages:
		if m.contains("South is still south"):
			hinted = true
	_x("lamps: Flick gives the mirror hint after the second wrong flame", hinted)
	await _clear()
	for k: int in [3, 1, 0]:
		sh._lamps_west[k].on_flare(sh._lamps_west[k].global_position + Vector3(0, 1.15, 0))
		await _wait(20)
	_x("lamps: the three true lamps in any order open the chest", sh._lamps_done and sh._boss_chest.visible)
	await _clear()
	await _put(_v(23.0, -94.2, 0.2))
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Cinderling and _flat((e as Node3D).global_position, _v(23.0, -88.0)) < 14.0:
			(e as Node).queue_free()
	for n in 5:
		await _put(_v(23.0, -94.2, 0.2))
		if await _use("Step through the door of the ECHO", true):
			await _wait(8)
		await _clear()
	var moths := 0
	for m: Variant in sh._three_moths:
		if _alive(m):
			moths += 1
	_x("three doors: five wrong guesses never raise more than three moths", moths == 3 and not sh._three_done, "%d moths" % moths)
	for m: Variant in sh._three_moths:
		if _alive(m):
			(m as Node).queue_free()
	# ---- dying in each sealed room
	GameState.heal_full()
	await _put(_v(17.0, -41.0, 0.2))
	await _wait(60)
	_x("reed gallery sealed for the test", sh._reed_state == 1 and sh._reed_door.position.y > 1.0)
	GameState.hearts = 1
	_last_hearts = 1
	sh._hurt_at = -99.0
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(0, 0, -1))
	await _wait(20)
	var alive := 0
	for f: Variant in sh._reed_foes:
		if _alive(f):
			alive += 1
	_x("DIES in the sealed reed gallery: rises INSIDE it with full hearts, fight still on", GameState.hearts == GameState.max_hearts and sh._reed_state == 1 and _flat(ember.global_position, _v(18.0, -41.0)) < 2.5 and alive > 0, "at %s, %d foes left" % [_where(), alive])
	await _clear()
	for f: Variant in sh._reed_foes.duplicate():
		for n in 3:
			if _alive(f):
				if f is FoeElite:
					(f as FoeElite).put_down(ember)
				else:
					f.take_hit(ember, 1)
				await _wait(22)
	await _wait(80)
	_x("... and is not locked out: clearing it still opens the door and gives the key chest", sh._reed_state == 2 and sh._reed_door.position.y < -1.5 and sh._reed_chest.visible)
	GameState.heal_full()
	_last_hearts = GameState.hearts
	await _put(_v(-29.3, -50.3, 0.2))
	await _wait(30)
	await _clear()
	_x("pike's pool sealed for the test", sh._pike_state == 1 and sh._pike_door.position.y > 0.5)
	GameState.hearts = 1
	_last_hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	await _wait(20)
	_x("DIES at the Old Pike: rises inside the room, pike still alive with its hurts kept", GameState.hearts == GameState.max_hearts and sh._pike_state == 1 and ember.global_position.z > -53.0 and ember.global_position.z < -37.0 and ember.global_position.x < -14.0, "at %s" % _where())
	await _clear()
	for i in 6000:
		await _tick()
		GameState.clear_all_messages()
		if sh._pike_state == 2:
			break
		if _alive(sh._pike) and sh._pike.is_up():
			sh._pike.take_hit(ember, 1)
		GameState.hearts = GameState.max_hearts
		_last_hearts = GameState.hearts
	await _wait(80)
	_x("... and is not locked out: the pike dies, the door opens, the wand chest rises", sh._pike_state == 2 and sh._pike_door.position.y < 0.0 and sh._wand_chest.visible)
	await _clear()
	abort = ""
	GameState.heal_full()
	_last_hearts = GameState.hearts
	GameState.give_item("wand")
	await _put(_v(23.0, -131.6, 0.2))
	await _wait(30)
	await _clear()
	_x("warden's pool sealed for the test", sh._fight == 1 and sh._door_pool_in.position.y > 0.5)
	var w: ShrineWarden = sh._warden
	w.burning = 3.0
	w.take_hit(ember, 1)
	var whp: int = w.hp
	w.burning = 0.0
	GameState.hearts = 1
	_last_hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	await _wait(20)
	_x("DIES at the Warden: rises inside the arena, the Warden keeps its wounds (%d of 12)" % whp, GameState.hearts == GameState.max_hearts and sh._fight == 1 and _alive(w) and w.hp == whp and ember.global_position.z < -128.0 and ember.global_position.z > -150.0, "at %s" % _where())
	await _clear()
	var mh: int = GameState.max_hearts
	for i in 2000:
		await _tick()
		GameState.clear_all_messages()
		if sh._fight == 2:
			break
		if _alive(w) and w.hp > 0:
			w.burning = 2.0
			w._burn_hits = 0
			w.take_hit(ember, 1)
		GameState.hearts = GameState.max_hearts
		_last_hearts = GameState.hearts
	await _wait(90)
	await _clear()
	_x("... and is not locked out: it dies, both doors open, +1 heart", sh._fight == 2 and sh._door_pool_in.position.y < -1.5 and sh._door_pool_out.position.y < -1.5 and GameState.max_hearts == mh + 1)
	# the vault chest pays once
	await _put(_v(23.0, -160.6, 0.6))
	var s0: int = GameState.sunstones
	await _use("Open the chest")
	await _clear()
	_x("vault chest pays 50", GameState.sunstones == s0 + 50)
	# ---- leaving and coming back AFTER completion
	GameState.keys = 2
	await _reenter()
	_x("RE-ENTRY after completion: no second Warden, boss door and vault door open, and keys that were never found (this test conjured two) are not kept", sh._fight == 2 and sh._boss_door.position.y < -1.5 and sh._door_pool_out.position.y < -1.5 and GameState.keys == 0 and not GameState.boss_key)
	_x("RE-ENTRY: what was solved stays solved - bells, lamps (three flames in the west, chest risen), the reed gallery open with its chest waiting, no pike", sh._bells_done and sh._bell_chest.visible and sh._lamps_done and sh._lamps_west[0].lit and sh._boss_chest.visible and sh._reed_state == 2 and sh._reed_chest.visible and sh._reed_chest._inter.enabled and sh._pike_state == 2 and sh._pike == null)
	_x("RE-ENTRY: the boss is beaten, so the boss-key chest is empty (no key without a lock)", sh._boss_chest.taken and not sh._boss_chest._inter.enabled)
	_x("RE-ENTRY: the opened vault chest stays opened (no sunstone farm)", GameState.flags.get("shrine_vault", false) == true)
	await _put(_v(7.3, -17.6, 0.2))
	abort = ""
	var warped: bool = await _use("Let the stone bird carry you to the Long Water", true)
	await _wait(30)
	_x("RE-ENTRY after completion: the hub statue is awake and carries her to the boss door", warped and ember.global_position.z < -119.0, "at %s" % _where())
	abort = ""
	var walked: bool = await _route([_v(23.0, -122.3), _v(23.0, -129.0), _v(23.0, -140.0), _v(23.0, -152.0), _v(23.0, -157.0), _v(26.4, -163.0)])
	await _wait(20)
	_x("... and she can WALK (real input) through the arena to the vault and its way out; no fight starts", walked and sh._warden == null and GameState.prompt_text.begins_with("Step into the light") and GameState.max_hearts == mh + 1, "prompt \"%s\" at %s" % [GameState.prompt_text, _where()])
	await _put(_v(23.0, -160.6, 0.6))
	await _wait(20)
	_x("... vault chest offers nothing the second time", not GameState.prompt_text.begins_with("Open the chest") and GameState.sunstones == s0 + 50)
	# ---- leaving and coming back MID-WAY (has the wand, the boss not beaten)
	GameState.flags.erase("warden_down")
	GameState.keys = 1
	GameState.boss_key = true
	await _reenter()
	var locks := 0
	for it in get_tree().get_nodes_in_group("interactable"):
		if (it as Interactable).prompt == "Unlock the door" and (it as Interactable).enabled and sh.is_ancestor_of(it):
			locks += 1
	_x("RE-ENTRY mid-way: conjured keys are not kept; no lock was ever opened and no key chest emptied, so three locks are shut and three keys wait = still solvable", GameState.keys == 0 and not GameState.boss_key and locks == 3 and sh.keys_left() == 3 and sh.locks_left() == 3 and sh._reed_chest._inter.enabled and sh._bell_chest._inter.enabled and sh._vestry_chest._inter.enabled and sh._lock_span.position.y > 1.0 and sh._boss_door.position.y > 1.0 and sh._boss_chest._inter.enabled)
	_x("RE-ENTRY mid-way with the wand: no second pike, its room open, wand chest already open, tide back at high", sh._pike_state == 2 and sh._pike == null and sh._pike_door.position.y < 0.0 and not sh._wand_chest._inter.enabled and sh._tide_high)
	_x("RE-ENTRY mid-way: the hub statue was never woken on this save and the bar never lifted: asleep, barred", not sh._hub_statue.enabled and sh._door_west.position.y > 1.0)
	await _put(_v(-29.3, -50.3, 0.2))
	await _wait(60)
	_x("RE-ENTRY mid-way: walking into the pike's pool seals nothing", sh._pike_door.position.y < 0.0 and GameState.message_text == "")
	# ---- and what IS earned stays earned: a key taken, a lock opened, the bar lifted, the statue woken
	sh._reed_chest._inter.action.call()
	await _clear()
	for c in sh._lock_span.get_children():
		if c is Interactable:
			(c as Interactable).action.call()
	sh._bell_chest._inter.action.call()
	await _clear()
	sh._lift_bar()
	await _clear()
	await _put(_v(19.5, -122.0, 0.2))
	await _wait(20)
	await _clear()
	_x("set-up: two keys taken, one lock opened, bar lifted, far statue reached", GameState.keys == 1 and sh._lock_span.position.y < 0.5 and sh._hub_statue.enabled)
	await _reenter()
	_x("RE-ENTRY mid-way: one key in hand (two taken, one used), those two chests empty, the Sunken Span's lock open", GameState.keys == 1 and sh._reed_chest.taken and sh._bell_chest.taken and not sh._reed_chest._inter.enabled and sh._lock_span.position.y < -1.5 and sh._lock_pike.position.y > 1.0)
	_x("RE-ENTRY mid-way: keys in hand + keys still to find = locks still shut (1 + 1 = 2)", GameState.keys + sh.keys_left() == sh.locks_left() and sh.locks_left() == 2, "%d + %d vs %d" % [GameState.keys, sh.keys_left(), sh.locks_left()])
	_x("RE-ENTRY mid-way: the shortcut stays open and the hub statue stays awake", sh._door_west.position.y < -1.5 and not sh._bar.enabled and sh._hub_statue.enabled)
	# ---- debug_complete
	GameState.items.erase("wand")
	GameState.flags.erase("warden_down")
	var m0: int = GameState.max_hearts
	sh.debug_complete()
	var first: bool = GameState.has_item("wand") and GameState.flags.get("warden_down", false) == true and GameState.max_hearts == m0 + 1 and GameState.hearts == m0 + 1
	sh.debug_complete()
	_x("debug_complete(): wand, flag, +1 heart, full heal - and no second heart when called twice", first and GameState.max_hearts == m0 + 1)
	print("FAULT TESTS: %s (%d failed)" % ["ALL PASS" if x_fails == 0 else "FAILURES", x_fails])


## Close looks at things the walk passes too quickly (placed by hand; pictures only).
func _looks() -> void:
	await _boot()
	stage_name = "looks"
	GameState.clear_all_messages()
	GameState.give_item("wand")
	var n := 0
	var spots: Array = [
		["eel", _v(21.5, -103.4, 0.1), _v(21.5, -107.5), -0.12], ["pike", _v(-23.0, -39.0, 0.1), _v(-23.0, -41.9), -0.1],
		["crypt_lift", Vector3(-1.5, Shrine.LOW + 0.1, -70.0), _v(3.3, -70.0), -0.05], ["loft", _v(20.0, -66.5, 0.1), _v(24.0, -74.0), -0.2],
		["treasury", _v(-11.5, -4.0, 0.1), _v(-16.0, -6.5), -0.25], ["stair", _v(0.0, -6.0, 0.1), _v(0.0, 2.0), -0.2],
		["pike_mural", _v(-25.0, -49.6, 0.1), _v(-25.5, -53.0), -0.1], ["vestry", Vector3(10.4, Shrine.LOW + 0.1, -48.0), _v(16.0, -48.0), -0.1],
		["well", Vector3(0.0, Shrine.LOW + 0.1, -91.0), _v(-8.0, -91.0), -0.12]]
	for sp: Array in spots:
		var tag: String = sp[0]
		if tag == "crypt_lift" or tag == "vestry" or tag == "well":
			await _set_tide(false)
		if tag == "pike" and sh._pike != null:
			sh._pike.spots = [Vector3(-23, 0, -41.9)]
		await _put(sp[1])
		for e in get_tree().get_nodes_in_group("enemy"):
			if (e is Cinderling or e is Moth or e is FoeElite) and _alive(e):
				(e as Node).queue_free()
		_steer(sp[2])
		_hold("move_forward")
		await _wait(3)
		_let("move_forward")
		rig.pitch = sp[3]
		if tag == "eel" or tag == "pike":
			rig.yaw += 0.55
		GameState.clear_all_messages()
		if tag == "eel" or tag == "pike":
			var who: ShrineLurker = sh._lurkers[0] if tag == "eel" else sh._pike
			for i in 900:
				await get_tree().physics_frame
				GameState.clear_all_messages()
				GameState.hearts = GameState.max_hearts
				if who.is_up() and who._timer < (2.0 if tag == "eel" else 2.45):
					break
		else:
			for i in 40:
				await get_tree().physics_frame
				GameState.clear_all_messages()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OUT + "walk_shrine_look_%s.png" % tag)
		print("look: walk_shrine_look_%s.png" % tag)
		n += 1
