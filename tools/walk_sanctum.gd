extends Node
## Plays the Sanctum the way a person does: one continuous run, start to finish, steering Ember with
## real input actions only (camera yaw + move_forward, jump, attack, block, interact). No teleporting,
## no healing, no calling the dungeon's functions. Reports where she gets stuck, falls, dies, and how
## long each room takes.
##
##   ./godot --path . --fixed-fps 60 res://tools/walk_sanctum.tscn -- play x1          the walk, as fast as it renders
##   ./godot --path . res://tools/walk_sanctum.tscn -- play x1                         the walk in real time, to watch
##   ./godot --path . --fixed-fps 60 res://tools/walk_sanctum.tscn -- play x1 extras   the side tests (these DO teleport)

const OUT := "res://screens/"
const ElitePlay := preload("res://tools/elite_play.gd")
const FoePlay := preload("res://tools/foe_play.gd")
# name, x0, x1, z_south, z_north, y_low, y_high
const ROOMS := [
	["01 Threshold", -8.0, 8.0, 2.0, -14.5, -1.0, 12.0],
	["02 Hall of the Cycle", -12.5, 12.5, -14.5, -39.5, -1.0, 14.0],
	["04 Potter's Cellar", -33.0, -12.0, 5.0, -12.5, -1.0, 12.0],
	["03 Hall of Cinders", -41.5, -12.5, -12.5, -41.5, -1.0, 15.0],
	["05a Drowsing Stones", 12.5, 45.5, 6.5, -38.5, -9.0, 14.0],
	["05b Kiln Throat", 45.5, 69.6, 0.2, -22.4, -1.0, 18.0],
	["05c Censer Walk", 54.5, 62.5, -22.4, -49.5, 6.5, 14.0],
	["05 Three Birds", 46.0, 76.2, -49.5, -77.0, 8.0, 22.0],
	["05d Slag Run", 76.2, 87.0, -23.0, -70.5, -1.0, 20.0],
	["05e Coffer Court", 41.6, 76.2, -24.0, -52.0, -1.0, 11.0],
	["06 Brute's Roost", 12.5, 41.6, -39.5, -68.0, -1.0, 16.0],
	["07 Broken Span", -12.5, 12.5, -39.5, -75.5, -9.0, 15.0],
	["07b Ember Niche", -41.0, -12.5, -43.0, -71.0, -1.0, 14.0],
	["08 Gallery of Ages", -12.5, 12.5, -75.5, -100.5, -1.0, 14.0],
	["09 The Flue", 12.5, 41.0, -80.0, -96.0, -9.0, 13.0],
	["10 Undercroft", -71.0, -12.5, -45.5, -73.0, -9.0, -2.0],
	["11 Stair of Ash", -52.5, -41.5, -22.0, -45.5, -9.0, 9.0],
	["13a Shutters", -37.5, -12.5, -77.0, -99.0, -1.0, 14.0],
	["13b Wheel", -60.5, -37.5, -82.0, -94.0, -9.0, 16.0],
	["13 Tally Vault", -81.5, -60.5, -80.0, -96.0, -9.0, 9.0],
	["14 Pyre Crown", -19.0, 19.0, -100.5, -139.5, -1.0, 19.0],
	["15 Vault of Returning", -8.0, 8.0, -139.5, -156.0, -1.0, 10.0],
]

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var s: Sanctum
var speed := 4
var frames := 0
var fails := 0
var cheats := 0
var shots := 0
var deaths: Array = []            # [room, pos, stage]
var messages: Array = []          # [room, text]
var problems: Array = []
var room := ""
var room_frames: Dictionary = {}
var room_hits: Dictionary = {}
var room_order: Array = []
var read_s := 0.0
var walked := 0.0
var last_fail := ""
var stage_rows: Array = []
var _stage := ""
var _stage_f0 := 0
var _stage_fails0 := 0
var _stage_deaths0 := 0
var _stage_hearts0 := 3
var _taps: Dictionary = {}
var _msg_last := ""
var _falls_seen := EmberPlayer.falls
var _msg_age := 0
var _last_pos := Vector3.ZERO
var _hearts_last := 3
var _moved := false
var _riposte := 0
var _balked := 0
var _lower := 0
var _quiet := false               # extras: no per-room accounting noise
var fatal := false                # something she cannot get past: stop the walk there


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("x1"):
		speed = 1
	elif args.has("x8"):
		speed = 8
	if speed > 1:
		Engine.time_scale = float(speed)
		Engine.physics_ticks_per_second = 60 * speed
		Engine.max_physics_steps_per_frame = 8 * speed
	if args.has("fights"):
		await _fights()
	elif args.has("extras"):
		await _extras()
	else:
		await _walk()
	get_tree().quit()


# ------------------------------------------------------------------ the clock, the inputs, the eyes

func tap(action: String) -> void:
	Input.action_press(action)
	_taps[action] = 2


func hold(action: String, on: bool) -> void:
	if _taps.has(action):
		return
	if on and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not on and Input.is_action_pressed(action):
		Input.action_release(action)


func release_all() -> void:
	for a: String in ["move_forward", "move_back", "move_left", "move_right", "jump", "block", "attack"]:
		if not _taps.has(a):
			Input.action_release(a)


func busy() -> bool:
	return GameState.message_text != "" or Reveal.busy > 0      # (reading, or watching something open far off)


## One physics frame. Everything the bot sees, it sees here.
func step() -> void:
	# the camera has gone to look at something a riddle has opened: she stands still until it is back (the bot's clocks
	# do not run meanwhile: nobody is stuck while watching)
	while Reveal.busy > 0 and GameState.message_text == "":
		release_all()
		await get_tree().physics_frame
	for a: String in _taps.keys():
		_taps[a] = int(_taps[a]) - 1
		if int(_taps[a]) <= 0:
			Input.action_release(a)
			_taps.erase(a)
	await get_tree().physics_frame
	frames += 1
	_riposte = maxi(0, _riposte - 1)
	if ember == null or not is_instance_valid(ember):
		return
	var p: Vector3 = ember.global_position
	var jump: float = p.distance_to(_last_pos)
	if jump > 2.0:
		_moved = true
	else:
		walked += jump
	# which room
	var now: String = room_of(p)
	if now != "" and now != room:
		room = now
		if not room_order.has(room):
			room_order.append(room)
	if room != "" and not _quiet:
		room_frames[room] = int(room_frames.get(room, 0)) + 1
	# hearts
	if GameState.hearts < _hearts_last:
		room_hits[room] = int(room_hits.get(room, 0)) + (_hearts_last - GameState.hearts)
		if not _quiet:
			print("      . hurt in %s at %s  (%d of %d hearts left)" % [room, v3(_last_pos), GameState.hearts, GameState.max_hearts])
	_hearts_last = GameState.hearts
	# her hearts ran out (nothing is written when they do)
	if EmberPlayer.falls > _falls_seen:
		_falls_seen = EmberPlayer.falls
		deaths.append([room, _last_pos, _stage])
		print("      ! DIED in %s at %s  (stage: %s)" % [room, v3(_last_pos), _stage])
	# messages: note each one, then dismiss it as a player would
	var m: String = GameState.message_text
	if m != "":
		if m != _msg_last:
			_msg_last = m
			_msg_age = 0
			messages.append([room, m])
			read_s += m.split(" ", false).size() / 3.5
		else:
			_msg_age += 1
			if _msg_age >= 20 and _msg_age % 20 == 0 and not _taps.has("interact"):
				tap("interact")
	else:
		_msg_last = ""
	# out of the world
	if p.y < -9.0 or p.x > 88.0 or p.x < -83.0 or p.z > 9.0 or p.z < -161.0:
		problem("OUT OF THE WORLD at %s (last good %s)" % [v3(p), v3(_last_pos)])
	_last_pos = p


func steps(n: int) -> void:
	for i in n:
		await step()


## Waits for the text box to clear (the bot dismisses messages in step()).
func settle(extra: int = 6) -> void:
	var n := 0
	while (busy() or ember._ignore_input > 0.0) and n < 900:
		await step()
		n += 1
	await steps(extra)


func room_of(p: Vector3) -> String:
	for r: Array in ROOMS:
		if p.x >= float(r[1]) and p.x <= float(r[2]) and p.z <= float(r[3]) and p.z >= float(r[4]) and p.y >= float(r[5]) and p.y <= float(r[6]):
			return str(r[0])
	return ""


func v3(p: Vector3) -> String:
	return "(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]


func problem(t: String) -> void:
	fails += 1
	problems.append("[%s] %s" % [_stage, t])
	print("FAIL  %s" % t)


func ok(cond: bool, what: String, note: String = "") -> bool:
	if cond:
		print("PASS  %s%s" % [what, ("   [" + note + "]") if note != "" else ""])
	else:
		fails += 1
		problems.append("[%s] %s%s" % [_stage, what, ("   [" + note + "]") if note != "" else ""])
		print("FAIL  %s%s" % [what, ("   [" + note + "]") if note != "" else ""])
	return cond


func stage(n: String) -> void:
	_close_stage()
	_stage = n
	_stage_f0 = frames
	_stage_fails0 = fails
	_stage_deaths0 = deaths.size()
	_stage_hearts0 = GameState.hearts
	print("\n== %s   (t=%s, hearts %d/%d, keys %d)" % [n, clock(frames), GameState.hearts, GameState.max_hearts, GameState.keys])


func _close_stage() -> void:
	if _stage == "":
		return
	var row: String = "%-4s %-44s %6s   hearts %d -> %d of %d   deaths %d" % ["PASS" if fails == _stage_fails0 else "FAIL", _stage, clock(frames - _stage_f0), _stage_hearts0, GameState.hearts, GameState.max_hearts, deaths.size() - _stage_deaths0]
	stage_rows.append(row)
	print("   -> " + row)


func clock(f: int) -> String:
	var sec: int = int(f / 60.0)
	return "%d:%02d" % [int(sec / 60.0), sec % 60]


## Was she told anything at all since then? (What it says is nobody's business here: the words are rewritten now and
## again. Whether a thing has happened is read off the dungeon itself.)
func told(since: int) -> bool:
	return messages.size() > since


## Did Flick say something since then?
func flick(since: int) -> bool:
	for k in range(since, messages.size()):
		if str(messages[k][1]).contains("Flick:"):
			return true
	return false


func door_open(d: Node3D) -> bool:
	return d.position.y < float(d.get_meta("base_y", 0.0)) - 1.5


func lock_of(door: Node) -> Interactable:
	for c in door.get_children():
		if c is Interactable:
			return c
	return null


func find(text: String, near: Variant = null) -> Interactable:
	var best: Interactable = null
	var best_d := 1e9
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it == null or not it.is_inside_tree() or not s.is_ancestor_of(it) or not it.prompt.begins_with(text):
			continue
		var d: float = 0.0 if near == null else it.global_position.distance_to(near as Vector3)
		if d < best_d:
			best_d = d
			best = it
	return best


func kids(of: Node, out: Array, want: Callable) -> void:
	for c in of.get_children():
		if want.call(c):
			out.append(c)
		kids(c, out, want)


func look(yaw: float) -> void:
	rig.yaw = yaw
	rig.rotation = Vector3(rig.pitch, rig.yaw, 0)


func floor_ahead(yaw: float, dist: float = 0.9) -> bool:
	var dir := Vector3(-sin(yaw), 0, -cos(yaw))
	var from: Vector3 = ember.global_position + dir * dist + Vector3(0, 0.6, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -2.2, 0), 1)
	q.exclude = [ember.get_rid()]
	return not ember.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func snap(tag: String, yaw: Variant = null, pitch: float = -0.22) -> void:
	release_all()
	var n := 0
	while busy() and n < 600:
		await step()
		n += 1
	if yaw != null:
		rig.yaw = float(yaw)
	rig.pitch = pitch
	await steps(16)
	await RenderingServer.frame_post_draw
	shots += 1
	get_viewport().get_texture().get_image().save_png(OUT + "walk_sanctum_%d.png" % shots)
	print("      [shot %d: %s   camera %s, she is at %s]" % [shots, tag, v3(rig.camera.global_position), v3(ember.global_position)])
	rig.pitch = -0.22


# ------------------------------------------------------------------ walking

## Runs toward `t` (x, z) with the camera behind her and move_forward held. Jumps and sidesteps when
## she stalls, as a person would; gives up after 3 s without progress.
## o: tol, time (s), jump (Callable: start holding jump), fight (bool), until (Callable), moved_ok
func go(t: Vector3, o: Dictionary = {}) -> bool:
	var tol: float = o.get("tol", 0.5)
	var max_f: int = int(float(o.get("time", 25.0)) * 60.0)
	var jump_at: Callable = o.get("jump", Callable())
	var do_fight: bool = o.get("fight", true)
	var until: Callable = o.get("until", Callable())
	var best := 1e9
	var since := 0
	var n := 0
	var d0: int = deaths.size()
	var jumping := false
	var result := false
	last_fail = ""
	_moved = false
	while true:
		if deaths.size() > d0:
			last_fail = "died"
			break
		if n >= max_f:
			last_fail = "timed out after %.0f s at %s" % [max_f / 60.0, v3(ember.global_position)]
			break
		if busy():
			hold("move_forward", false)
			await step()
			continue
		if do_fight and not jumping and ember.is_on_floor() and threat():
			release_all()
			await fight(60.0)
			best = 1e9
			since = 0
			continue
		var d: Vector3 = t - ember.global_position
		d.y = 0.0
		if until.is_valid() and until.call():
			result = true
			break
		if not until.is_valid() and d.length() < tol and ember.is_on_floor():
			result = true
			break
		if _moved and not o.get("moved_ok", false):
			last_fail = "the dungeon moved her (a fall?) - now at %s" % v3(ember.global_position)
			break
		var yaw: float = atan2(-d.x, -d.z)
		if d.length() < best - 0.12 or d.length() > best + 0.6:
			best = d.length()        # nearer - or carried past it (a drop, a knock): start again from here
			since = 0
		else:
			since += 1
		if not jumping:
			if since == 30 or since == 115:
				tap("jump")
			if since > 45 and since <= 80:
				yaw += 1.25
			elif since > 80 and since <= 115:
				yaw -= 1.25
			elif since > 130 and since <= 155:
				yaw += 1.6
			elif since > 155 and since <= 178:
				yaw -= 1.6
		if since >= 180:
			last_fail = "STUCK: no progress for 3 s at %s, heading for (%.1f, %.1f), %.1f m short" % [v3(ember.global_position), t.x, t.z, d.length()]
			break
		look(yaw)
		if o.get("safe", false) and ember.is_on_floor() and not floor_ahead(yaw, 0.45):
			last_fail = "no floor that way"
			break
		hold("move_forward", true)
		if jump_at.is_valid() and not jumping and jump_at.call():
			jumping = true
			Input.action_press("jump")
		await step()
		n += 1
	hold("move_forward", false)
	if jumping:
		Input.action_release("jump")
	return result


## go(), and if she cannot get there: report it, then (so the rest of the run still tells us something)
## put her there by hand - counted as a CHEAT; a clean run has none.
func walk(t: Vector3, o: Dictionary = {}) -> bool:
	var from: Vector3 = ember.global_position
	var r: bool = await go(t, o)
	if not r:
		problem("could not walk from %s to %s: %s" % [v3(from), v3(t), last_fail])
		await settle(30)
		cheats += 1
		print("      CHEAT: placed at %s" % v3(t))
		ember.global_position = t + Vector3(0, 0.2, 0)
		ember.velocity = Vector3.ZERO
		await steps(10)
		_moved = false
	return r


func path(points: Array, o: Dictionary = {}) -> bool:
	var all := true
	for p: Vector3 in points:
		if not await walk(p, o):
			all = false
	return all


## Walks up to an interactable until ITS prompt is the one on screen, then presses interact.
func use(it: Interactable, what: String) -> bool:
	if it == null or not is_instance_valid(it):
		problem("%s: there is no such thing to use" % what)
		return false
	if not it.enabled:
		problem("%s: it is switched off" % what)
		return false
	await settle(2)
	var seen: Callable = func() -> bool: return ember._nearest_interactable() == it and GameState.prompt_text == it.prompt and ember.is_on_floor()
	var r: bool = await go(it.global_position, {"time": 14.0, "until": seen})
	if not r:
		var other: Interactable = ember._nearest_interactable()
		problem("%s: its prompt \"%s\" cannot be reached. She is at %s, it is at %s (reach %.1f), %.2f m away; prompt on screen: \"%s\"; %s" % [what, it.prompt, v3(ember.global_position), v3(it.global_position), it.reach, it.global_position.distance_to(ember.global_position + Vector3(0, 0.9, 0)), other.prompt if other else "", last_fail])
		return false
	await settle(2)
	if not seen.call():
		await go(it.global_position, {"time": 5.0, "until": seen})
	tap("interact")
	await steps(3)
	return true


## Walks up to something and hits it with the sword. Never steps off an edge to get to it.
func strike(n: Node3D, tries: int = 4) -> bool:
	var crystal: bool = n is CrystalSwitch
	for k in tries:
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			return true
		var near: Callable = func() -> bool:
			if not is_instance_valid(n):
				return true
			var d: Vector3 = n.global_position - ember.global_position
			d.y = 0.0
			return d.length() < 1.35 and ember.global_basis.z.dot(d.normalized()) > 0.9
		if not await go(n.global_position, {"time": 8.0, "until": near, "safe": true}):
			return false
		if not is_instance_valid(n):
			return true
		await settle(0)
		tap("attack")
		await steps(28)
		if crystal:
			return true
	return not is_instance_valid(n) or n.is_queued_for_deletion()


## Smashes pots in the room she is in while she is short of hearts (or all of them), and picks up
## what falls out.
func forage(all: bool = false) -> void:
	var list: Array = []
	var here: String = room
	kids(s, list, func(c: Node) -> bool: return c is Pot)
	list = list.filter(func(c: Node3D) -> bool: return room_of(c.global_position) == here and absf(c.global_position.y - ember.global_position.y) < 1.0)
	if here.begins_with("09") and not s._gate_done and not s._gate_open:
		list = list.filter(func(c: Variant) -> bool: return is_instance_valid(c) and (c as Node3D).global_position.z > -90.0)       # (the others are behind the gate)
	var broke := 0
	while not list.is_empty():
		if not all and GameState.hearts >= GameState.max_hearts:
			break
		list = list.filter(func(c: Variant) -> bool: return is_instance_valid(c))
		if list.is_empty():
			break
		var p: Vector3 = ember.global_position
		list.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(p) < b.global_position.distance_to(p))
		var pot: Node3D = list.pop_front()
		if not is_instance_valid(pot):
			continue
		var at: Vector3 = pot.global_position
		if not await strike(pot):
			if last_fail != "no floor that way":
				problem("a pot at %s could not be reached or broken (%s)" % [v3(at), last_fail])
			continue
		broke += 1
		await steps(4)
		var hearts: Array = []
		kids(s, hearts, func(c: Node) -> bool: return c is HeartPickup)
		for h: Variant in hearts:
			if is_instance_valid(h) and (h as Node3D).global_position.distance_to(at) < 1.0 and GameState.hearts < GameState.max_hearts:
				var gone: WeakRef = weakref(h)
				await go(h.global_position, {"time": 4.0, "tol": 0.3, "safe": true, "until": func() -> bool: return gone.get_ref() == null})
	if broke > 0:
		print("      . broke %d pots in %s; hearts now %d/%d" % [broke, here, GameState.hearts, GameState.max_hearts])


# ------------------------------------------------------------------ fighting

func foes(radius: float) -> Array:
	var out: Array = []
	for e: Node in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.is_queued_for_deletion() or e.get_meta("held", false):       # (still, waiting in their room: not yet a fight)
			continue
		var n := e as Node3D
		if n is Warden and (n as Warden).hp <= 0:
			continue
		if FoePlay.leave_be(n, ember):
			continue
		var d: Vector3 = n.global_position - ember.global_position
		if Vector2(d.x, d.z).length() < radius and absf(d.y) < 6.0:
			out.append(n)
	return out


func threat() -> bool:
	for e: Node3D in foes(12.0):
		var d: Vector3 = e.global_position - ember.global_position
		var flat: float = Vector2(d.x, d.z).length()
		if e is Moth:
			if flat < 11.0:
				return true
		elif flat < 7.5 and absf(d.y) < 2.5:
			return true
	return false


## One frame of sword-and-shield. Returns false when there is nobody to fight.
func combat_frame(radius: float) -> bool:
	var list: Array = foes(radius)
	if list.is_empty():
		return false
	var p: Vector3 = ember.global_position
	var chest: Vector3 = p + Vector3(0, 1.0, 0)
	var target: Node3D = null
	var best := 1e9
	for e: Node3D in list:
		var sc: float = e.global_position.distance_to(chest)
		if e is Moth and (e as Moth)._dive <= 0.0:
			sc += 5.0
		if sc < best:
			best = sc
			target = e
	var to: Vector3 = target.global_position - p
	var d3: float = target.global_position.distance_to(chest)
	to.y = 0.0
	var d: float = to.length()
	var yaw: float = atan2(-to.x, -to.z)
	var err: float = ember.global_basis.z.angle_to(to.normalized()) if d > 0.05 else 0.0
	var fwd := false
	var block := false
	var attack := false
	if target is Moth:
		var m := target as Moth
		if m._dive > 0.0 or d3 < 4.5:
			fwd = err > 0.25
			if d3 < 2.7 and err < 0.7:
				attack = true
			else:
				block = true
		else:
			fwd = err > 0.3 or d > 9.0
			block = d < 9.0 and err <= 0.3
	elif target is Warden:
		var w := target as Warden
		if w is SanctumSentinel:
			var due: float = (w as SanctumSentinel).fire_due(p)
			if due >= 0.0 and due < 0.2 and ember.is_on_floor() and not _taps.has("jump"):
				tap("jump")
		if w._state == "recover":
			fwd = d > 2.3 or err > 0.3
			attack = d < 2.9 and err < 0.6
		else:
			block = true
			fwd = err > 0.25
	elif target is FoeElite:
		var m: Dictionary = ElitePlay.step(target as FoeElite, ember)
		var aim: Vector3 = m["aim"]
		if aim.length() > 0.05:
			yaw = atan2(-aim.x, -aim.z)
		fwd = m["fwd"]
		block = m["block"]
		attack = m["atk"]
		if m["jump"] and ember.is_on_floor() and not _taps.has("jump"):
			tap("jump")
	elif FoePlay.handles(target):
		if target is FoeTwigling:
			target = FoePlay.holder(target as FoeTwigling)
		var m: Dictionary = FoePlay.step(target, ember)
		var aim: Vector3 = m["aim"]
		if aim.length() > 0.05:
			yaw = atan2(-aim.x, -aim.z)
			err = ember.global_basis.z.angle_to(aim.normalized())
		fwd = m["fwd"]
		block = m["block"]
		attack = m["atk"]
		if m["jump"] and ember.is_on_floor() and not _taps.has("jump"):
			tap("jump")
		if m["ash"] and not _taps.has("ash"):
			tap("ash")
	elif not target is Cinderling:
		fwd = d > 1.7 or err > 0.3
		attack = d < 2.3 and err < 0.6
	else:
		var c := target as Cinderling
		if d < 0.9 and p.y > c.global_position.y + 0.7:
			fwd = true                       # she has ended up on its back: off, toward the middle of the room
			yaw = atan2(p.x - 19.0, p.z + 38.0) if room.begins_with("06") else yaw + PI
			err = 0.0
		elif c.size > 1.5:
			var air: bool = not c.is_on_floor()
			if _riposte > 0 and d < 2.9 and err < 0.7:
				attack = true
			elif d > 2.9:
				fwd = true
				block = air and d < 5.0
			elif not air and d > 2.1 and err < 0.5:
				attack = true
			else:
				block = true
				fwd = err > 0.25
		else:
			fwd = d > 1.5 or err > 0.3
			attack = d < 2.15 and err < 0.6
	# the shield stays facing the way it was raised: to bring it round she lowers it, turns, and raises it again
	if block and not target is FoeElite and not FoePlay.handles(target) and err > (0.8 if ember.guarding else 0.4):
		block = false
		fwd = true
	look(yaw)
	if fwd and not floor_ahead(yaw):
		fwd = false
	if fwd and d > 1.6 and ember.is_on_floor() and Vector2(ember.velocity.x, ember.velocity.z).length() < 0.4:
		_balked += 1
		if _balked == 25 or _balked == 70:
			tap("jump")
		elif _balked > 90:
			_balked = 0
	else:
		_balked = 0
	# a press is acted on in the NEXT physics tick, and a swing will not start with the shield still up:
	# so the shield stays down for a few frames after the sword is called for
	_lower = maxi(0, _lower - 1)
	if attack and ember._attack < 0.0 and not _taps.has("attack"):
		Input.action_release("block")
		tap("attack")
		_riposte = 0
		_lower = 4
	if attack or _lower > 0:
		block = false
	hold("block", block)
	hold("move_forward", fwd)
	return true


## Fights until nobody is left near her (or until `done` says so). False if she died or it dragged on.
func fight(max_s: float, done: Callable = Callable(), radius: float = 13.0) -> bool:
	var f0: int = frames
	var d0: int = deaths.size()
	var won := false
	while frames - f0 < int(max_s * 60.0):
		if deaths.size() > d0:
			break
		if done.is_valid() and done.call():
			won = true
			break
		if busy():
			release_all()
			await step()
			continue
		if not combat_frame(radius):
			release_all()
			if not done.is_valid():
				won = true
				break
		await step()
	release_all()
	return won


## A sealed room: walk in, let it seal, win with the sword. If she dies she walks back in and tries again.
func sealed(id: String, way_in: Array, expect: int, tries: int = 6) -> bool:
	var f: Dictionary = s.fight(id)
	for attempt in tries:
		var d0: int = deaths.size()
		var h0: int = GameState.hearts
		for p: Vector3 in way_in:
			if int(f["state"]) != 0:
				break
			await go(p, {"fight": false, "time": 20.0})
		var n := 0
		while int(f["state"]) == 0 and n < 90:
			await step()
			n += 1
		if int(f["state"]) == 0:
			problem("%s: walked in along %s but the room did not seal (she is at %s; %s)" % [id, str(way_in), v3(ember.global_position), last_fail])
			return false
		if attempt == 0:
			var n_foes: int = (f["foes"] as Array).size()
			ok(n_foes == expect, "%s seals with %d foes" % [id, expect], "%d" % n_foes)
			for e: Node3D in f["foes"]:
				if room_of(e.global_position) != room and not e is Moth:
					problem("%s: a foe starts outside the room at %s" % [id, v3(e.global_position)])
		var t0: int = frames
		var won: bool = await fight(240.0, func() -> bool: return int(f["state"]) == 2, 40.0)
		if won:
			print("      . %s won on attempt %d in %s, hearts %d -> %d" % [id, attempt + 1, clock(frames - t0), h0, GameState.hearts])
			await settle(50)
			return true
		if deaths.size() > d0:
			print("      . %s: died on attempt %d after %s" % [id, attempt + 1, clock(frames - t0)])
			await settle(60)
			ok(int(f["state"]) == 0, "%s: after dying the fight is reset and she is outside it" % id, "state %d, at %s" % [int(f["state"]), v3(ember.global_position)])
			continue
		var where: String = ""
		for e: Variant in f["foes"]:
			if is_instance_valid(e):
				where += " %s%s" % [(e as Node).get_class() if not e is Moth else "Moth", v3((e as Node3D).global_position)]
		for e: Variant in f["foes"]:
			if is_instance_valid(e) and e is CharacterBody3D:
				where += "  [on floor %s, process_mode %d, vel %s%s]" % [str((e as CharacterBody3D).is_on_floor()), (e as Node).process_mode, v3((e as CharacterBody3D).velocity), (", hp %d" % (e as Cinderling).hp) if e is Cinderling else ""]
		problem("%s: the fight did not end in 4 minutes. She is at %s (hearts %d, frozen %s, guarding %s, swing %.2f, message \"%s\"). Foes left:%s" % [id, v3(ember.global_position), GameState.hearts, str(ember.frozen), str(ember.guarding), ember._attack, GameState.message_text.substr(0, 40), where])
		fatal = true
		return false
	problem("%s: died %d times in a row - too hard?" % [id, tries])
	return false


# ------------------------------------------------------------------ the walk

func _begin() -> void:
	# the real main scene if it compiles; a stand-in with the same player, camera, HUD and light if
	# somebody else's half-saved file has broken it
	var scene: PackedScene = load("res://main.tscn")
	var real: Node = scene.instantiate() if scene else null
	if real != null and real.get_script() != null and "player" in real:
		main = real
		add_child(main)
	else:
		if real:
			real.free()
		print("NOTE: res://main.tscn does not compile right now - using the test's stand-in for it")
		main = StandIn.new()
		add_child(main)
	await get_tree().create_timer(0.8).timeout
	GameState.clear_all_messages()
	ember = main.player
	rig = main.rig
	ember.blocked.connect(func() -> void: _riposte = 24)
	GameState.give_item("emberblade")
	GameState.give_item("wingshield")
	await main.goto("sanctum")
	await get_tree().create_timer(0.3).timeout
	GameState.clear_all_messages()
	s = main.area
	_last_pos = ember.global_position
	_hearts_last = GameState.hearts
	frames = 0
	walked = 0.0


func _walk() -> void:
	await _begin()
	var mark := 0
	var f: Dictionary

	var h0: int = GameState.hearts
	var stones0: int = GameState.sunstones
	var r := false
	# "from=roost": begins at the second lock, with all before it done (to look at the second half by itself)
	if OS.get_cmdline_user_args().has("from=roost"):
		GameState.flags["dng_sanctum"] = {"r1": true, "f_cinders": true, "k1": true, "l1": true, "urn": true, "run": true, "coffer": true, "l2": true}
		main._busy = false
		await main.goto("sanctum", true)
		s = main.area
		await tp(Vector3(45.4, 3.1, -48.0))
		_hearts_last = GameState.hearts
	else:
		# ---------------------------------------------------------------- 1
		stage("01 Threshold")
		ok(GameState.hearts == 3 and GameState.max_hearts == 3 and not GameState.has_item("phoenix_plume") and GameState.has_item("wingshield"), "enters with sword and shield, 3 hearts, no plume")
		await steps(10)
		ok(GameState.prompt_text == "Leave the Sanctum", "the way out is offered where she arrives", GameState.prompt_text)
		await snap("threshold", 0.0)
		mark = messages.size()
		await use(find("Read the plaque", Vector3(4.4, 0, -10.0)), "threshold plaque")
		await settle()
		ok(told(mark), "the plaque reads")
		await path([Vector3(0.0, 0, -11.5), Vector3(0.0, 0, -14.5), Vector3(0.0, 0, -17.4)])
		ok(flick(mark), "Flick speaks on the way in")

		# ---------------------------------------------------------------- 2
		stage("02 Hall of the Cycle: riddle 1")
		await snap("hall of the cycle", 0.0, -0.3)
		mark = messages.size()
		await use(find("Read the tablet", Vector3(0.0, 0, -19.6)), "riddle 1 tablet")
		await settle()
		ok(told(mark), "riddle 1 reads")
		await path([Vector3(10.08, 0, -21.0), Vector3(10.08, 0, -26.4)])
		mark = messages.size()
		await use(lock_of(s._lock1), "lock 1 without a key")
		await settle()
		ok(told(mark) and not door_open(s._lock1), "lock 1 refuses without a key")
		# a wrong answer first: ash, then wing
		await walk(Vector3(6.24, 0, -28.68))
		await use(s._braziers["ash"]["inter"], "brazier of ash")
		await steps(10)
		ok(s._braziers["ash"]["lit"], "the ash brazier lights")
		await path([Vector3(0.0, 0, -27.6), Vector3(-6.0, 0, -28.44)])
		mark = messages.size()
		await use(s._braziers["wing"]["inter"], "brazier of wing (wrong)")
		await settle()
		ok(s._progress == 0 and not s._braziers["ash"]["lit"] and not door_open(s._door_riddle), "a wrong order puts every brazier out (no words: the fires say it)")
		# the right one: ash, egg, wing, flame
		await path([Vector3(0.0, 0, -27.6), Vector3(6.24, 0, -28.68)])
		await use(s._braziers["ash"]["inter"], "brazier of ash")
		await use(s._braziers["egg"]["inter"], "brazier of egg")
		await path([Vector3(0.0, 0, -27.6), Vector3(-6.0, 0, -28.44)])
		await use(s._braziers["wing"]["inter"], "brazier of wing")
		mark = messages.size()
		await use(s._braziers["flame"]["inter"], "brazier of flame")
		await settle(60)
		ok(s._progress == 4 and door_open(s._door_riddle) and not told(mark), "riddle 1 solved: the west door opens, shown and not told")
		await snap("riddle 1 solved", PI / 2.0, -0.2)

		# ---------------------------------------------------------------- the span, before she has wings
		stage("07 Broken Span, no wings yet")
		await path([Vector3(-3.6, 0, -34.2), Vector3(0.0, 0, -37.8), Vector3(0.0, 0, -42.5)])
		await settle()
		mark = messages.size()
		await use(find("Read the plaque", Vector3(3.0, 0, -50.6)), "span plaque")
		await settle()
		ok(told(mark), "the span plaque reads")
		await path([Vector3(-3.0, 0, -45.7), Vector3(-3.0, 1, -49.6)])
		ok(absf(ember.global_position.y - 1.0) < 0.15, "walked up the ramp to the launch ledge", v3(ember.global_position))
		await snap("the broken span from the ledge", 0.0, -0.3)
		h0 = GameState.hearts
		r = await go(Vector3(-3.0, 0, -60.5), {"jump": func() -> bool: return ember.global_position.z < -51.7, "time": 6.0, "moved_ok": true, "until": func() -> bool: return _moved or (ember.is_on_floor() and ember.global_position.z < -59.0)})
		await steps(20)
		ok(r and GameState.hearts == h0 - 1 and ember.global_position.distance_to(Vector3(0.0, 0.3, -44.0)) < 2.5, "without wings a running jump falls short: one heart, back on the near ledge", "%s, hearts %d" % [v3(ember.global_position), GameState.hearts])
		await forage()

		# ---------------------------------------------------------------- 3
		stage("03 Hall of Cinders: sealed fight, key 1")
		await path([Vector3(0.0, 0, -37.8), Vector3(-3.6, 0, -31.8), Vector3(-9.6, 0, -27.0)])
		await forage()
		await path([Vector3(-10.2, 0, -27.0)])
		ok(not s._key1.visible, "the key chest is not there yet")
		if await sealed("cinders", [Vector3(-15.62, 0, -27.0), Vector3(-20.88, 0, -27.0)], 4):
			await snap("hall of cinders, cleared", PI / 2.0 + 0.5, -0.12)
			ok(door_open(s._door_riddle) and door_open(s._door_cellar) and s._key1.visible, "cleared: both doors open and the chest appears")
			mark = messages.size()
			await use(s._key1._inter, "key 1 chest")
			await settle()
			ok(GameState.keys == 1 and told(mark), "small key 1")
		await forage()

		# ---------------------------------------------------------------- 4
		stage("04 Potter's Cellar (optional)")
		await path([Vector3(-22.0, 0, -16.0), Vector3(-22.0, 0, -11.0), Vector3(-22.0, 0, -6.5)])
		await snap("potter's cellar", PI, -0.25)
		await fight(40.0)
		stones0 = GameState.sunstones
		mark = messages.size()
		await use(find("Open the chest", Vector3(-22.0, 0, 3.6)), "cellar chest")
		await settle()
		ok(GameState.sunstones >= stones0 + 50 and told(mark), "the cellar's purse: 50 sunstones")
		await forage(true)
		ok(GameState.hearts >= 2, "the cellar's pots leave her with at least 2 hearts", "%d" % GameState.hearts)
		await path([Vector3(-22.0, 0, -10.0), Vector3(-22.0, 0, -15.0), Vector3(-27.35, 0, -25.07), Vector3(-15.62, 0, -27.0), Vector3(-9.6, 0, -27.0)])

		# ---------------------------------------------------------------- 5a
		stage("05a The Drowsing Stones")
		await path([Vector3(0.0, 0, -27.6), Vector3(9.84, 0, -27.0)])
		await use(lock_of(s._lock1), "lock 1 with key 1")
		await settle(120)
		ok(door_open(s._lock1) and GameState.keys == 0, "lock 1 opens with key 1")
		await path([Vector3(12.6, 0, -27.0), Vector3(15.0, 0, -27.0)])
		await settle()
		await snap("the drowsing stones", -PI / 2.0, -0.25)
		h0 = GameState.hearts
		for attempt in 5:
			if ember.global_position.x < 18.0:
				await walk(Vector3(15.6, 0, -27.0))
				await hop(Vector3(20.0, 0, -27.0), func() -> bool: return ember.global_position.x > 16.6)
			if ember.global_position.x < 26.0 and ember.global_position.x > 18.0:
				await hop(Vector3(24.0, 0, -28.6), func() -> bool: return ember.global_position.x > 20.7)
				await hop(Vector3(28.4, 0, -29.4), func() -> bool: return ember.global_position.x > 24.7)
			if ember.global_position.x > 26.9 and ember.global_position.z < -25.0:
				break
		ok(ember.global_position.x > 26.9 and ember.global_position.y > -0.3, "over two sinking stones to the island", "%s, hearts %d -> %d" % [v3(ember.global_position), h0, GameState.hearts])
		await settle()
		await fight(40.0)
		await forage()
		for attempt in 5:
			if ember.global_position.z < -25.0:
				await walk(Vector3(29.6, 0, -27.6))
				await hop(Vector3(29.9, 0, -22.9), func() -> bool: return ember.global_position.z > -26.0)
				await hop(Vector3(27.3, 0, -19.1), func() -> bool: return ember.global_position.z > -22.3)
				await hop(Vector3(27.6, 0, -14.6), func() -> bool: return ember.global_position.z > -18.5)
			if ember.global_position.z > -16.2 and ember.global_position.y > -0.3:
				break
		ok(ember.global_position.z > -16.2 and ember.global_position.y > -0.3, "and over two more to the foot of the shaft", "%s, hearts %d" % [v3(ember.global_position), GameState.hearts])
		await fight(40.0)
		await forage()

		# ---------------------------------------------------------------- 5b
		stage("05b The Kiln Throat")
		await path([Vector3(31.0, 0, -11.0), Vector3(48.0, 0, -11.0), Vector3(54.4, 0, -10.2)])
		await settle()
		await snap("the kiln throat from its foot", -PI / 2.0, 0.35)
		var top_: bool = false
		var falls := -1
		for attempt in 8:
			falls += 1
			top_ = await _climb_throat()
			if top_ or deaths.size() > 0 and ember.global_position.x < 45.0:
				break
			await settle(20)
			await fight(20.0)
		ok(top_, "up the shaft by its ledges to the rafters (+9)", "%s, fell %d times" % [v3(ember.global_position), falls])
		if not top_:
			await walk(Vector3(58.5, 9, -20.8))
		await snap("looking down the throat", PI, -0.7)

		# ---------------------------------------------------------------- 5c
		stage("05c The Censer Walk")
		mark = messages.size()
		await path([Vector3(58.5, 9, -21.6), Vector3(58.5, 9, -24.6)])
		await settle()
		await snap("the censer walk", 0.0, -0.1)
		h0 = GameState.hearts
		for c in s.censers:
			var z: float = c.global_position.z
			await go(Vector3(58.5, 9, z + 1.75), {"fight": false, "tol": 0.35, "time": 8.0})
			var w := 0
			while w < 400 and not (absf(c.rotation.z) > 0.42 and absf(c.rotation.z) > absf(c._last)) and w >= 0:
				var before: float = absf(c.rotation.z)
				await step()
				w += 1
				if absf(c.rotation.z) > 0.30 and absf(c.rotation.z) > before:
					break
			await go(Vector3(58.5, 9, z - 1.8), {"fight": false, "tol": 0.4, "time": 6.0})
		ok(ember.global_position.z < -46.0, "past the four censers", "%s, hearts %d -> %d" % [v3(ember.global_position), h0, GameState.hearts])
		if ember.global_position.y < 8.6:
			await walk(Vector3(58.5, 9, -48.2))
		await path([Vector3(58.5, 9, -49.4), Vector3(58.5, 9, -52.4)])

		# ---------------------------------------------------------------- 5
		stage("05 Three Birds: riddle 2, key 2")
		mark = messages.size()
		await settle()
		await snap("three birds", 0.0, -0.18)
		await use(find("Read the tablet", s.AVIARY), "riddle 2 tablet")
		await settle()
		ok(told(mark), "riddle 2 reads")
		ok(not door_open(s._door_run), "the way on is shut")
		await walk(s.AVIARY + Vector3(0, 0, 0.4))
		for id: String in ["dawn", "noon", "dusk"]:
			mark = messages.size()
			var hear: Interactable = find("Listen to the bird of %s" % id.to_upper())
			var side: Vector3 = (hear.global_position - s.AVIARY) * Vector3(1, 0, 1)
			await walk(s.AVIARY + side.normalized().rotated(Vector3.UP, 0.42) * 4.6)
			await use(hear, "bird of %s" % id)
			await settle()
			ok(told(mark), "the bird of %s speaks" % id)
			await walk(s.AVIARY + side.normalized().rotated(Vector3.UP, 0.42) * 4.6)
			await walk(s.AVIARY + Vector3(0, 0, 0.4))
		for id: String in ["dusk", "dawn"]:
			var n0: int = get_tree().get_nodes_in_group("enemy").size()
			mark = messages.size()
			await use(s._urns[id], "urn of %s (wrong)" % id)
			await steps(4)
			ok(get_tree().get_nodes_in_group("enemy").size() == n0 + 1 and GameState.keys == 0, "the wrong urn (%s) holds a cinderling, not a key" % id)
			await settle()
			await fight(40.0)
			await forage()
			await walk(s.AVIARY + Vector3(0, 0, 0.4))
		mark = messages.size()
		await use(s._urns["noon"], "urn of noon")
		await settle(60)
		ok(GameState.keys == 1 and told(mark) and door_open(s._door_run), "riddle 2 solved: small key 2 from the urn of noon, and the way on opens")
		await forage()

		# ---------------------------------------------------------------- 5d
		stage("05d The Slag Run")
		await path([s.AVIARY + Vector3(2.0, 0, 1.0), s.AVIARY + Vector3(7.0, 0, 0.2), Vector3(78.4, 9, -64.5), Vector3(80.0, 9, -57.6)])
		await forage()
		await walk(Vector3(80.0, 9, -57.6))
		await snap("the slag run from the top", PI, -0.3)
		mark = messages.size()
		h0 = GameState.hearts
		await go(Vector3(81.6, 7.5, -53.4), {"fight": false, "until": func() -> bool: return s._run_state == 1})
		await settle(0)
		for z: float in [-49.2, -42.6, -36.4]:
			await go(Vector3(81.6, 0, z + 2.0), {"fight": false, "time": 6.0, "tol": 0.8, "jump": func() -> bool: return ember.global_position.z > z - 1.5, "moved_ok": true})
		await go(Vector3(81.9, 0, -29.6), {"fight": false, "time": 5.0, "tol": 0.7})
		await go(Vector3(84.8, 0, -29.5), {"fight": false, "time": 4.0, "tol": 0.5})
		var w2 := 0
		while s._run_state == 1 and w2 < 600:
			await step()
			w2 += 1
		await settle(60)
		ok(s._run_state == 2 and told(mark), "down the run ahead of it, and into the niche; it breaks the old wall open", "hearts %d -> %d" % [h0, GameState.hearts])
		await snap("the broken wall", PI / 2.0, -0.1)
		await forage()

		# ---------------------------------------------------------------- 5e
		stage("05e The Coffer Court")
		if ember.global_position.y > 5.0:      # (it got her: she comes down again, with nothing after her this time)
			await path([s.AVIARY + Vector3(2.0, 0, 1.0), s.AVIARY + Vector3(7.0, 0, 0.2), Vector3(78.4, 9, -64.5), Vector3(80.0, 9, -57.6), Vector3(80.0, 0, -29.0)])
		await path([Vector3(81.0, 0, -28.4), Vector3(78.4, 0, -27.0), Vector3(75.0, 0, -27.0), Vector3(64.4, 0, -28.4)])
		await settle()
		await fight(60.0)
		await snap("the coffer court", 0.7, -0.15)
		await use(find("Read the plaque", Vector3(73.6, 0, -33.6)), "coffer plaque")
		await settle()
		await path([Vector3(64.6, 0, -36.0), Vector3(63.6, 0, -38.6)])
		await fight(60.0)
		await walk(Vector3(63.4, 0, -38.6))
		var w3 := 0
		while s.coffer.position.x > 55.05 and w3 < 1500:
			look(PI / 2.0)
			hold("move_forward", true)
			await step()
			w3 += 1
		release_all()
		ok(s.coffer.position.x < 55.1, "pushed west along the groove to its corner", v3(s.coffer.position))
		await path([Vector3(57.6, 0, -38.6), Vector3(57.4, 0, -36.0), Vector3(55.0, 0, -36.2)])
		await fight(60.0)
		await walk(Vector3(55.0, 0, -36.6))
		w3 = 0
		while not s.coffer.there and w3 < 1500:
			look(0.0)
			hold("move_forward", true)
			await step()
			w3 += 1
		release_all()
		await settle(20)
		ok(s.coffer.there, "and north, home against the shelf", v3(s.coffer.position))
		await walk(Vector3(56.9, 0, -47.6))
		r = await climb(Vector3(55.0, 1.4, -47.6), 1.4, 0.95)
		r = r and await climb(Vector3(52.9, 2.9, -47.8), 2.9, 0.55)
		ok(r, "up on the block, and from the block up onto the shelf", v3(ember.global_position))
		if not r:
			await walk(Vector3(52.9, 2.9, -47.8))
		await use(lock_of(s._lock2), "lock 2 with key 2")
		await settle(120)
		ok(door_open(s._lock2) and GameState.keys == 0, "lock 2 opens with key 2")

	# ---------------------------------------------------------------- 6
	stage("06 Brute's Roost: mini-boss, the plume")
	mark = messages.size()
	if await sealed("roost", [Vector3(44.0, 2.9, -48.0), Vector3(39.6, 2.9, -48.0), Vector3(35.6, 0, -47.4)], 1):
		ok(not messages.slice(mark).any(func(m: Array) -> bool: return str(m[1]).contains("BRUTE")), "the brute stands up, and nobody names it")
		ok(s._plume_chest.visible and door_open(s._lock2) and door_open(s._door_roost_exit), "brute down: chest appears, both doors open")
		await snap("the roost, brute down", 0.0, -0.2)
		mark = messages.size()
		await use(s._chest, "plume chest")
		await settle()
		ok(GameState.has_item("phoenix_plume") and told(mark), "the PHOENIX PLUME")
	await forage()

	if fatal or not GameState.has_item("phoenix_plume"):
		problem("no plume: the walk stops here")
		_close_stage()
		_report()
		return

	# ---------------------------------------------------------------- 7
	stage("07 Broken Span: the glide north")
	await path([Vector3(15.0, 0, -46.0), Vector3(10.5, 0, -46.0), Vector3(-3.0, 0, -45.7), Vector3(-3.0, 1, -49.6)])
	h0 = GameState.hearts
	r = await go(Vector3(-3.0, 0, -61.0), {"jump": func() -> bool: return ember.global_position.z < -51.7, "time": 8.0, "fight": false, "until": func() -> bool: return ember.is_on_floor() and ember.global_position.z < -59.2})
	ok(r and GameState.hearts == h0 and ember.global_position.y > -0.2, "glides north across the span", "%s %s" % [v3(ember.global_position), last_fail])
	if not r:
		await walk(Vector3(-3.0, 0, -61.0))
	await fight(40.0)
	await forage()

	# ---------------------------------------------------------------- 7b
	stage("07b Ember Niche (optional): sealed fight, shard")
	await path([Vector3(-7.2, 0, -64.0), Vector3(-10.2, 0, -64.0)])
	if await sealed("niche", [Vector3(-17.0, 0, -64.0), Vector3(-22.0, 0, -64.0)], 4):
		await snap("ember niche", PI / 2.0, -0.2)
		var sh0: int = GameState.shards
		mark = messages.size()
		await use(s._shard_chest._inter, "shard chest")
		await settle()
		ok(GameState.shards == sh0 + 1 and told(mark) and door_open(s._door_niche), "an EMBER SHARD, and the door is open again")
	await forage()
	await path([Vector3(-17.0, 0, -64.0), Vector3(-9.6, 0, -64.0), Vector3(-1.0, 0, -72.0)])

	# ---------------------------------------------------------------- 8
	stage("08 Gallery of Ages")
	mark = messages.size()
	await path([Vector3(0.0, 0, -75.5), Vector3(0.0, 0, -79.75)])
	await settle()
	await fight(60.0)
	await snap("gallery of ages", 0.0, -0.2)
	ok(flick(mark), "Flick points out the doors")
	await forage()
	await path([Vector3(0.0, 0, -88.0), Vector3(-9.6, 0, -88.0)])
	mark = messages.size()
	await use(lock_of(s._lock3), "lock 3 without a key")
	await settle()
	ok(told(mark) and not door_open(s._lock3), "lock 3 refuses without a key")
	await path([Vector3(0.0, 0, -89.5), Vector3(0.0, 0, -97.0)])
	mark = messages.size()
	await use(lock_of(s._boss_door), "boss door without the boss key")
	await settle()
	ok(told(mark) and not door_open(s._boss_door), "the great door refuses without the boss key")
	await walk(Vector3(9.4, 0, -97.0))
	mark = messages.size()
	await use(find("Look at the mural", Vector3(9.5, 0, -99.0)), "gallery mural")
	await settle()
	ok(told(mark), "the gallery mural reads")

	# ---------------------------------------------------------------- 9
	stage("09 The Flue: timed gate, the damper")
	await path([Vector3(2.4, 0, -88.0), Vector3(10.2, 0, -88.0), Vector3(14.8, 0, -88.0)])
	await fight(40.0)
	await snap("the flue", -PI / 2.0 - 0.25, -0.3)
	mark = messages.size()
	await use(find("Read the plaque", Vector3(14.0, 0, -84.5)), "flue plaque")
	await settle()
	ok(told(mark), "the flue plaque reads")
	await fight(40.0)
	await forage()
	var crossed := false
	for attempt in 4:
		await walk(Vector3(25.4, 0, -92.6))
		await fight(30.0)
		await strike(s._crystal)
		var t0: int = frames
		await steps(4)
		if not ok(s._gate_t > 0.0, "the crystal rings and the gate starts to open"):
			break
		var o := {"fight": false, "time": 6.0}
		r = await go(Vector3(28.8, 0, -89.4), o)
		# the first row has just gone down: follow it in
		var w4 := 0
		while w4 < 300 and not (fposmod(s._breath_t, Sanctum.BREATH) > Sanctum.BLAZE + 0.1 and fposmod(s._breath_t, Sanctum.BREATH) < Sanctum.BLAZE + 0.22):
			await step()
			w4 += 1
		r = r and await go(Vector3(37.4, 0, -87.6), o)
		r = r and await go(Vector3(38.5, 0, -87.8), o)
		r = r and await go(Vector3(38.5, 0, -92.6), o)
		var secs: float = (frames - t0) / 60.0
		if r and ember.global_position.z < -91.0:
			ok(secs < Sanctum.GATE_TIME, "the timed run: crystal, through the breathing fires, through the gate", "%.1f s of %.0f, attempt %d" % [secs, Sanctum.GATE_TIME, attempt + 1])
			crossed = true
			break
		print("      . timed run attempt %d failed after %.1f s: %s (now at %s)" % [attempt + 1, secs, last_fail, v3(ember.global_position)])
		await settle(30)
	if not crossed:
		problem("the timed run across the Flue failed four times")
		await walk(Vector3(38.5, 0, -92.6))
	mark = messages.size()
	await use(s._damper, "damper chain")
	for i in 900:                     # (she hauls it down, and is shown what it did)
		await step()
		if i > 20 and not ember.frozen:
			break
	await settle(60)
	ok(not s._span_hot and door_open(s._door_bed) and door_open(s._gate) and told(mark), "the damper comes down: the fire under the span is out, the gate stays open")
	await snap("the damper alcove", 0.0, -0.15)
	await fight(30.0)
	await forage()
	h0 = GameState.hearts
	await path([Vector3(38.5, 0, -91.5), Vector3(38.5, 0, -87.8), Vector3(15.0, 0, -88.0)])
	ok(GameState.hearts == h0, "with the great fire starved the grating is cold: she walks back over it")

	# ---------------------------------------------------------------- back to the span, down into it
	stage("07 Broken Span: down into the cold pit")
	await path([Vector3(10.2, 0, -88.0), Vector3(0.0, 0, -83.5), Vector3(0.0, 0, -75.5), Vector3(-2.5, 0, -65.0), Vector3(-2.5, 0, -60.0)])
	h0 = GameState.hearts
	r = await go(Vector3(-2.5, -4.5, -56.5), {"time": 8.0, "tol": 0.8})
	ok(r and absf(ember.global_position.y + 4.5) < 0.2 and GameState.hearts == h0, "steps off the ledge onto the cold bed of the pit, unharmed", v3(ember.global_position))
	await snap("the bed of the span", PI / 2.0, -0.12)
	var up: Interactable = find("Ride the ember up to the span")
	ok(up != null and up.enabled, "the pit has a statue back up")

	# ---------------------------------------------------------------- 10
	stage("10 Undercroft: sealed fight")
	await path([Vector3(-6.0, -4.5, -55.5), Vector3(-9.0, -4.5, -55.5)])
	mark = messages.size()
	if await sealed("undercroft", [Vector3(-44.0, -4.5, -55.5), Vector3(-48.5, -4.5, -56.5)], 3):
		ok(door_open(s._door_bed) and door_open(s._door_under), "cleared: both doors open")
		await snap("the undercroft", PI / 2.0 - 0.6, -0.2)
		mark = messages.size()
		await use(find("Read the tablet", Vector3(-57.0, -4.5, -48.4)), "undercroft tablet")
		await settle()
		ok(told(mark), "the undercroft tablet reads")
	await forage()

	# ---------------------------------------------------------------- 11
	stage("11 Stair of Ash, the balcony, key 3")
	await path([Vector3(-49.5, -4.5, -49.0), Vector3(-49.5, -4.5, -43.2), Vector3(-45.0, -4.5, -43.0)])
	await snap("foot of the stair of ash", PI, 0.05)
	mark = messages.size()
	r = await walk(Vector3(-45.0, 3.0, -24.8), {"time": 30.0})
	ok(r and absf(ember.global_position.y - 3.0) < 0.2, "climbs the Stair of Ash (-4.5 up to +3)", v3(ember.global_position))
	await settle()
	await snap("top of the stair", -PI / 2.0, -0.25)
	mark = messages.size()
	await use(s._key3._inter, "key 3 chest")
	await settle()
	ok(GameState.keys == 1 and told(mark), "small key 3, at the head of the stair")
	await walk(Vector3(-39.6, 3.0, -24.5))
	await steps(6)
	ok(absf(ember.global_position.y - 3.0) < 0.2 and s._balcony_seen and s._balcony_warp.enabled, "out onto the balcony over the Hall of Cinders; its statue wakes")
	await snap("the balcony, looking at the perch", atan2(-8.6, -7.0), -0.3)
	await forage()
	await walk(Vector3(-39.4, 3.0, -23.6))
	var perch: Vector3 = s._perch_chest.global_position
	r = await go(Vector3(-30.9, perch.y, -17.6), {"tol": 0.9, "time": 8.0, "fight": false, "jump": func() -> bool: return ember.global_position.x > -38.3})
	ok(r and absf(ember.global_position.y - perch.y) < 0.2, "glides from the balcony to the perch", "%s %s" % [v3(ember.global_position), last_fail])
	if not r:
		# missed: the statue below carries her back up
		await use(s._balcony_warp, "balcony statue (after a missed glide)")
		await settle(20)
		await walk(Vector3(-39.4, 3.0, -23.6))
		r = await go(Vector3(-30.9, perch.y, -17.6), {"tol": 0.9, "time": 8.0, "fight": false, "jump": func() -> bool: return ember.global_position.x > -38.3})
		ok(r, "second try at the glide to the perch", v3(ember.global_position))
		if not r:
			await walk(Vector3(-30.9, perch.y, -17.6))
	stones0 = GameState.sunstones
	await use(s._perch_chest._inter, "the purse on the perch")
	await settle()
	ok(GameState.keys == 1 and GameState.sunstones == stones0 + 50, "the purse on the perch: 50 sunstones, and no key")
	# down, and once up again by the statue, to prove the way back up works
	await path([Vector3(-33.6, 0, -17.5), Vector3(-32.0, 0, -25.25), Vector3(-32.0, 0, -37.0)])
	await use(s._balcony_warp, "balcony statue")
	await steps(10)
	ok(absf(ember.global_position.y - 3.0) < 0.5, "the statue under the balcony carries her up", v3(ember.global_position))
	await path([Vector3(-32.0, 0, -33.0), Vector3(-32.0, 0, -25.25), Vector3(-27.35, 0, -25.07), Vector3(-15.62, 0, -27.0), Vector3(-9.6, 0, -27.0)])

	# ---------------------------------------------------------------- back north
	stage("07 Broken Span: north again")
	await path([Vector3(-3.6, 0, -31.8), Vector3(0.0, 0, -37.8), Vector3(-3.0, 0, -45.7), Vector3(-3.0, 1, -49.6)])
	h0 = GameState.hearts
	r = await go(Vector3(-3.0, 0, -61.0), {"jump": func() -> bool: return ember.global_position.z < -51.7, "time": 8.0, "fight": false, "until": func() -> bool: return ember.is_on_floor() and ember.global_position.z < -59.2})
	ok(r and GameState.hearts == h0 and ember.global_position.y > -0.2, "glides north across the span a second time", v3(ember.global_position))
	if not r:
		await walk(Vector3(-3.0, 0, -61.0))
	await path([Vector3(-1.0, 0, -72.0), Vector3(0.0, 0, -77.5), Vector3(0.0, 0, -88.0), Vector3(-9.6, 0, -88.0)])

	# ---------------------------------------------------------------- 13
	stage("13a The Hall of Shutters")
	await use(lock_of(s._lock3), "lock 3 with key 3")
	await settle(120)
	ok(door_open(s._lock3) and GameState.keys == 0, "lock 3 opens with key 3")
	mark = messages.size()
	await path([Vector3(-12.6, 0, -88.0), Vector3(-15.4, 0, -88.6)])
	await settle()
	await fight(60.0)
	await snap("the hall of shutters", PI / 2.0, -0.15)
	await use(find("Read the tablet", Vector3(-17.6, 0, -86.0)), "shutters tablet")
	await settle()
	ok(told(mark), "the shutters tablet reads")
	for i in s.mirrors.size():
		var at: Vector3 = s.mirrors[i]["at"]
		await walk(at + [Vector3(1.6, 0, 0.6), Vector3(0.9, 0, 1.5), Vector3(1.5, 0, -0.4)][i])
		await fight(40.0)
		for k in 3:
			if int(s.mirrors[i]["turn"]) == int(Sanctum.MIRRORS[i][2]) or not (s.mirrors[i]["inter"] as Interactable).enabled:
				break
			await use(s.mirrors[i]["inter"], "mirror %d" % (i + 1))
			await steps(20)
	await settle(70)
	ok(s._shutters_done and door_open(s._door_eye), "the ray goes round by three mirrors into the eye, and the door goes down")
	await snap("the ray, turned", PI / 2.0 + 0.3, -0.2)
	await forage()

	stage("13b The Wheel of Returning")
	await path([Vector3(-34.4, 0, -86.4), Vector3(-35.6, 0, -88.0), Vector3(-38.4, 0, -88.0), Vector3(-40.2, 0, -88.0)])
	await settle()
	await snap("the wheel", PI / 2.0, 0.0)
	r = false
	for attempt in 4:
		await go(Vector3(-42.0, 0, -88.0), {"tol": 0.25})
		var board: AnimatableBody3D = null
		var w5 := 0
		while board == null and w5 < 1200:
			for b: AnimatableBody3D in s._wheel_boards:
				if b.position.x > s.WHEEL.x and b.position.y > -0.35 and b.position.y < -0.05:
					board = b
			await step()
			w5 += 1
		await go(board.position, {"fight": false, "tol": 0.5, "time": 2.5, "until": func() -> bool: return Vector2(ember.global_position.x - board.position.x, ember.global_position.z - board.position.z).length() < 0.5})
		release_all()
		w5 = 0
		while w5 < 1500 and not (board.position.x < s.WHEEL.x and board.position.y < 0.75) and ember.global_position.y > -3.0:
			await step()
			w5 += 1
		if ember.global_position.x > -50.0:
			await settle(20)
			continue
		await go(Vector3(-58.2, 0, -88.0), {"fight": false, "time": 3.0, "tol": 0.6})
		r = ember.global_position.x < -56.6 and ember.global_position.y > -0.3
		if r:
			break
		await settle(20)
	ok(r, "up on the wheel, over the wall, and off on the far side", v3(ember.global_position))
	if not r:
		await walk(Vector3(-58.2, 0, -88.0))

	stage("13 Tally Vault: riddle 3, boss key")
	mark = messages.size()
	var dx: float = s.VAULT_X
	await path([Vector3(-60.5, 0, -88.0), Vector3(-13.0 + dx, 0, -88.0)])
	await settle()
	await snap("the tally vault: everything to count", PI / 2.0, -0.12)
	await use(find("Read the tablet", Vector3(-12.6 + dx, 0, -84.2)), "riddle 3 tablet")
	await settle()
	ok(told(mark), "riddle 3 reads")
	mark = messages.size()
	await use(find("Pull the chain"), "tally chain (wrong count)")
	await settle()
	ok(told(mark) and s._tally_misses == 1 and not s._tally_done and not s._boss_chest.visible, "a wrong count is refused, and told how wrong")
	await walk(Vector3(-14.0 + dx, 0, -90.0))
	for step_: Array in [["flame", 3], ["wing", 1], ["egg", 2]]:
		for i in int(step_[1]):
			await use(s._wheels[step_[0]]["inter"], "wheel of %s" % step_[0])
			await steps(18)
	ok(int(s._wheels["flame"]["n"]) == 4 and int(s._wheels["wing"]["n"]) == 2 and int(s._wheels["egg"]["n"]) == 3, "the wheels turn to 4, 2, 3 by hand")
	await snap("the counting wheels", 0.0, -0.1)
	await walk(Vector3(-14.5 + dx, 0, -83.0))
	mark = messages.size()
	await use(find("Pull the chain"), "tally chain")
	var w6 := 0
	while (ember.frozen or w6 < 10) and w6 < 900:
		await step()
		w6 += 1
		if w6 == 150:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OUT + "walk_sanctum_arrival.png")
	await settle()
	ok(s._tally_done and s._boss_chest.visible and told(mark), "riddle 3 solved: she is shown the chest coming up by the nest")
	await walk(Vector3(-15.0 + dx, 0, -86.0))
	r = await go(Vector3(-26.4 + dx, -1.5, -85.6), {"tol": 1.0, "time": 8.0, "fight": false, "jump": func() -> bool: return ember.global_position.x < -16.75 + dx})
	ok(r and absf(ember.global_position.y + 1.5) < 0.2, "glides down to the nest island", "%s %s" % [v3(ember.global_position), last_fail])
	if not r:
		await walk(Vector3(-26.4 + dx, -1.5, -85.6))
	mark = messages.size()
	await use(s._boss_chest._inter, "boss key chest")
	await settle()
	ok(GameState.boss_key and told(mark), "the BOSS KEY")
	await snap("the nest", PI, -0.3)
	await forage()
	await path([Vector3(-29.0 + dx, -1.5, -87.0), Vector3(-29.6 + dx, -1.5, -91.8)])
	await use(find("Ride the ember back to the Gallery"), "island statue, home")
	await steps(10)
	ok(ember.global_position.distance_to(Vector3(-7.5, 0.3, -88.0)) < 1.5, "the statue that woke carries her all the way back to the gallery", v3(ember.global_position))

	# ---------------------------------------------------------------- 14
	stage("14 Pyre Crown: the Pyre Sentinel")
	await path([Vector3(-9.6, 0, -88.0), Vector3(0.0, 0, -89.5)])
	await forage()
	await walk(Vector3(0.0, 0, -97.0))
	await use(lock_of(s._boss_door), "boss door")
	await settle(120)
	ok(door_open(s._boss_door) and not GameState.boss_key, "the great door opens with the boss key")
	mark = messages.size()
	var shot_boss := false
	f = s.fight("crown")
	var boss_t0: int = frames
	var won := false
	for attempt in 6:
		var d0: int = deaths.size()
		await go(Vector3(0.0, 0, -104.45), {"fight": false})
		await go(Vector3(0.0, 0, -110.5), {"fight": false, "until": func() -> bool: return int(f["state"]) == 1})
		await settle()
		if not shot_boss:
			shot_boss = true
			ok(is_instance_valid(s._sentinel) and not door_open(s._boss_door), "the arena seals and the Sentinel wakes")
			await snap("the pyre sentinel", 0.0, -0.12)
		var hits0: int = int(room_hits.get("14 Pyre Crown", 0))
		var bt0: int = frames
		won = await fight(300.0, func() -> bool: return int(f["state"]) == 2, 40.0)
		if won:
			print("      . sentinel down on attempt %d in %s, hearts lost in the winning attempt: %d" % [attempt + 1, clock(frames - bt0), int(room_hits.get("14 Pyre Crown", 0)) - hits0])
			break
		if deaths.size() == d0:
			problem("the boss fight did not end in 5 minutes")
			break
		await settle(60)
		ok(int(f["state"]) == 0 and door_open(s._boss_door) and ember.global_position.z > -100.0, "dying to the boss: she rises in the gallery, door open, fight reset", v3(ember.global_position))
	await settle(60)
	ok(won and door_open(s._door_vault) and GameState.max_hearts == 4 and GameState.hearts == 4 and GameState.flags.get("sanctum_cleared", false), "the Sentinel falls: +1 heart, healed, the way north opens", "boss fight took %s in all" % clock(frames - boss_t0))
	ok(told(mark), "the boss is announced and the heart is announced")

	# ---------------------------------------------------------------- 15
	stage("15 Vault of Returning")
	await path([Vector3(0.0, 0, -133.82), Vector3(0.0, 0, -139.5), Vector3(0.0, 0, -142.5)])
	await snap("the vault of returning", 0.0, -0.2)
	stones0 = GameState.sunstones
	mark = messages.size()
	await use(find("Open the chest", Vector3(0.0, 0, -149.5)), "vault chest")
	await settle()
	ok(Medal.has("sanctum") and GameState.sunstones == stones0 and told(mark), "the hoard: the medallion")
	mark = messages.size()
	await use(find("Look at the mural", Vector3(7.85, 0, -148.0)), "vault mural")
	await settle()
	ok(told(mark), "the vault mural reads")
	ok(GameState.keys == 0 and not GameState.boss_key, "no key left over")
	await use(find("Step into the light"), "the way out")
	await get_tree().create_timer(1.5).timeout
	ok(main.area_name == "hollow", "the way out leads to the hollow", main.area_name)
	_close_stage()
	_report()


## Runs, jumps when `when` says so, and lands on (or near) `to`.
func hop(to: Vector3, when: Callable) -> bool:
	return await go(to, {"fight": false, "time": 4.0, "tol": 0.55, "moved_ok": false, "jump": when})


## Runs at a ledge, jumps when its face is `near` metres off (`at` = a point on top of it), catches it, climbs.
func climb(at: Vector3, top: float, near: float) -> bool:
	var half := 0.85
	return await go(at, {"fight": false, "time": 5.0, "jump": func() -> bool:
		var d: Vector3 = at - ember.global_position
		d.y = 0.0
		return d.length() < half + near + 0.35, "until": func() -> bool: return ember.is_on_floor() and ember.global_position.y > top - 0.12})


func _climb_throat() -> bool:
	var c: Vector3 = s.THROAT
	var on: Callable = func(deg: float, r: float, y: float) -> Vector3: return c + Vector3(cos(deg_to_rad(deg)) * r, y, sin(deg_to_rad(deg)) * r)
	await walk(on.call(100.0, 4.4, 0.0))
	await walk(on.call(s.LEDGES[0][0], s.THROAT_R - 4.0, 0.0))
	var steps_: Array = s.LEDGES.map(func(e: Array) -> Array: return [e[0], e[1], s.THROAT_R - 1.3]) + [[-86.6, 9.0, s.THROAT_R - 1.3]]
	for i in steps_.size():
		var e: Array = steps_[i]
		var to: Vector3 = on.call(e[0], e[2], e[1])
		var from: Vector3 = ember.global_position
		var far: float = Vector2(to.x - from.x, to.z - from.z).length()
		var edge: float = 1.55 if i > 0 else 1.7
		await go(to, {"fight": false, "time": 5.0, "jump": func() -> bool:
			return Vector2(to.x - ember.global_position.x, to.z - ember.global_position.z).length() < far - 0.75 if i > 0 else Vector2(to.x - ember.global_position.x, to.z - ember.global_position.z).length() < edge + 0.6,
			"until": func() -> bool: return ember.is_on_floor() and (ember.global_position.y > float(e[1]) - 0.12 and Vector2(to.x - ember.global_position.x, to.z - ember.global_position.z).length() < 1.1 or i > 0 and ember.global_position.y < 0.5)})
		await steps(4)
		if ember.global_position.y < float(e[1]) - 0.2:
			print("      . fell off at ledge %d (%s)" % [i + 1, v3(ember.global_position)])
			return false
		if i < steps_.size() - 1:       # back off to the near end, to have a run at the next
			await go(on.call(float(e[0]), s.THROAT_R - 1.2, e[1]), {"fight": false, "time": 2.0, "tol": 0.3})
	return true


func _report() -> void:
	print("\n================ THE WALK: per stage")
	for row: String in stage_rows:
		print(row)
	print("\n================ time in each room (bot time), and hits taken there")
	var total := 0
	for rm: String in room_order:
		total += int(room_frames.get(rm, 0))
		print("  %-26s %6s   hits %d" % [rm, clock(int(room_frames.get(rm, 0))), int(room_hits.get(rm, 0))])
	print("  %-26s %6s   (%d rooms entered)" % ["TOTAL", clock(frames), room_order.size()])
	print("  distance run: %.0f m.  Reading every message at 3.5 words a second adds %s." % [walked, clock(int(read_s * 60.0))])
	print("\n================ deaths: %d" % deaths.size())
	for d: Array in deaths:
		print("  in %s at %s during \"%s\"" % [d[0], v3(d[1]), d[2]])
	print("\n================ every message shown (%d)" % messages.size())
	for i in messages.size():
		print("  %2d [%s] %s" % [i + 1, str(messages[i][0]).substr(0, 3).strip_edges(), str(messages[i][1]).replace("\n", " / ")])
	print("\n================ problems (%d), cheats (%d)" % [problems.size(), cheats])
	for p: String in problems:
		print("  " + p)
	print("%d screenshots saved as screens/walk_sanctum_N.png" % shots)
	print("RESULT: %s (%d failed, %d cheats, %d deaths)" % ["CLEAN WALK" if fails == 0 and cheats == 0 else "PROBLEMS", fails, cheats, deaths.size()])


# ------------------------------------------------------------------ the side tests (these teleport)

func tp(pos: Vector3) -> void:
	release_all()
	ember.global_position = pos
	ember.velocity = Vector3.ZERO
	await steps(8)
	_moved = false


func fresh(plume: bool) -> void:
	release_all()
	GameState.new_game()
	GameState.give_item("emberblade")
	GameState.give_item("wingshield")
	if plume:
		GameState.give_item("phoenix_plume")
	main._busy = false
	await main.goto("sanctum", true)
	await steps(20)
	GameState.clear_all_messages()
	s = main.area
	_last_pos = ember.global_position
	_hearts_last = GameState.hearts
	_moved = false


func slay() -> void:
	for round_ in 30:
		var any := false
		for e in get_tree().get_nodes_in_group("enemy"):
			if is_instance_valid(e) and not e.is_queued_for_deletion():
				any = true
				if e is Warden:
					(e as Warden)._state = "recover"
					(e as Warden)._timer = 2.0
				if e is FoeElite:
					(e as FoeElite).put_down(ember)
				else:
					e.take_hit(ember, 2)
		if not any:
			return
		await steps(22)


## Those up and about (not those still waiting in a room she has not walked into).
func enemies_alive() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.is_queued_for_deletion() and not e.get_meta("held", false):
			n += 1
	return n


## Runs at `to`, jumping (and holding jump) once `when` says so, until she lands or the dungeon moves her.
func leap(to: Vector3, when: Callable, landed: Callable) -> void:
	await go(to, {"fight": false, "time": 7.0, "moved_ok": true, "jump": when, "until": func() -> bool: return _moved or (ember.is_on_floor() and landed.call())})
	await steps(12)


## Each sealed fight several times over from a fresh 3 hearts, one attempt each: how often does the
## bot win first time, how long does it take, how many hearts does it cost?
func _fights() -> void:
	_quiet = true
	await _begin()
	var rooms: Array = [
		["cinders", Vector3(-14.75, 0.2, -27.0), Vector3(-20.88, 0, -27.0)],
		["roost", Vector3(27.0, 0.2, -41.75), Vector3(27.0, 0, -47.0)],
		["niche", Vector3(-16.0, 0.2, -64.0), Vector3(-22.0, 0, -64.0)],
		["undercroft", Vector3(-43.5, -4.3, -55.5), Vector3(-48.5, -4.5, -56.5)],
		["crown", Vector3(0.0, 0.2, -103.59), Vector3(0.0, 0, -110.5)],
	]
	var n := 6
	var rows: Array = []
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
			n = 12
	for rm: Array in rooms:
		if only != "" and rm[0] != only:
			continue
		var wins := 0
		var lost := 0
		var secs := 0.0
		var stuck := 0
		for k in n:
			await fresh(true)
			for t: Array in s._triggers:
				t[2] = true
			var id: String = rm[0]
			if id == "undercroft":
				s._cool_span()
				await steps(70)
			_stage = "%s #%d" % [id, k + 1]
			var f: Dictionary = s.fight(id)
			await tp(rm[1])
			var d0: int = deaths.size()
			await go(rm[2], {"fight": false, "time": 8.0, "until": func() -> bool: return int(f["state"]) == 1})
			var t0: int = frames
			var won: bool = await fight(60.0 if only != "" else 150.0, func() -> bool: return int(f["state"]) == 2, 40.0)
			if won:
				wins += 1
				lost += 3 - GameState.hearts if id != "crown" else 0
				secs += (frames - t0) / 60.0
				print("%s #%d: won in %.0f s, hearts left %d" % [id, k + 1, (frames - t0) / 60.0, GameState.hearts])
			elif deaths.size() > d0:
				print("%s #%d: DIED after %.0f s" % [id, k + 1, (frames - t0) / 60.0])
			else:
				stuck += 1
				var where := ""
				for e: Variant in f["foes"]:
					if is_instance_valid(e) and e is CharacterBody3D:
						where += "  %s on_floor %s mode %d vel %s%s" % [v3((e as Node3D).global_position), str((e as CharacterBody3D).is_on_floor()), (e as Node).process_mode, v3((e as CharacterBody3D).velocity), (" hp %d" % (e as Cinderling).hp) if e is Cinderling else ""]
				print("%s #%d: STUCK for 150 s. She is at %s facing %.2f, hearts %d, frozen %s, guarding %s, swing %.2f, message \"%s\". Foes:%s" % [id, k + 1, v3(ember.global_position), ember.rotation.y, GameState.hearts, str(ember.frozen), str(ember.guarding), ember._attack, GameState.message_text.substr(0, 40), where])
			await settle(30)
		rows.append("%-11s won %d of %d first time; %d stalemates; mean %.0f s and %.1f hearts lost when won" % [rm[0], wins, n, stuck, secs / maxf(1.0, wins), lost / maxf(1.0, float(wins))])
	print("\n================ FIGHTS, bot at 3 hearts, one attempt each")
	for r: String in rows:
		print(r)


## She falls here with no hearts left: she must rise on her feet, whole, near no foe, and still be whole three seconds later.
func _die_at(where: String, at: Vector3) -> void:
	await tp(at + Vector3(0, 0.15, 0))
	await steps(30)
	GameState.clear_all_messages()
	var n: int = deaths.size()
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(0, 0, -0.5))
	await steps(60)
	GameState.clear_all_messages()
	await steps(20)
	var p: Vector3 = ember.global_position
	await steps(180)
	GameState.clear_all_messages()
	ok(deaths.size() == n + 1 and ember.is_on_floor() and GameState.hearts == GameState.max_hearts and foes(3.0).is_empty() and ember.global_position.distance_to(p) < 0.5 and not ember.frozen, "dying in %s: she rises whole and safe" % where, "at %s in %s, hearts %d" % [v3(ember.global_position), room, GameState.hearts])


func _extras() -> void:
	_quiet = true
	await _begin()
	var f: Dictionary
	var mark := 0

	# ---------------------------------------------------------------- dying in each sealed room
	stage("X1 dying in each sealed room")
	var rooms: Array = [
		["cinders", Vector3(-14.75, 0.2, -27.0), [Vector3(-20.88, 0, -27.0)], 4, Vector3(-9.6, 0.3, -27.0)],
		["roost", Vector3(39.6, 3.1, -48.0), [Vector3(35.6, 0, -47.4), Vector3(28.75, 0, -52.95)], 1, Vector3(49.0, 3.2, -48.2)],
		["niche", Vector3(-16.0, 0.2, -64.0), [Vector3(-22.0, 0, -64.0)], 3, Vector3(-9.6, 0.3, -64.0)],
		["undercroft", Vector3(-8.0, -4.3, -55.5), [Vector3(-44.0, -4.5, -55.5), Vector3(-48.5, -4.5, -56.5)], 3, Vector3(-8.0, -4.2, -55.5)],
		["crown", Vector3(0.0, 0.2, -103.59), [Vector3(0.0, 0, -110.5)], 1, Vector3(0.0, 0.3, -97.0)],
	]
	for rm: Array in rooms:
		await fresh(true)
		var id: String = rm[0]
		for t: Array in s._triggers:
			t[2] = true
		if id == "undercroft":
			s._cool_span()
			await steps(70)
		f = s.fight(id)
		await tp(rm[1])
		for p: Vector3 in rm[2]:
			await go(p, {"fight": false, "time": 8.0, "until": func() -> bool: return int(f["state"]) == 1})
		await steps(70)
		GameState.clear_all_messages()
		var seal: Array = f["seal"]
		var shut := true
		for d: Node3D in seal:
			shut = shut and not door_open(d)
		ok(int(f["state"]) == 1 and (f["foes"] as Array).size() == int(rm[3]) and enemies_alive() == int(rm[3]) and shut, "%s: seals, %d foes (and no other room wakes)" % [id, int(rm[3])], "state %d foes %d" % [int(f["state"]), (f["foes"] as Array).size()])
		# she falls
		await steps(30)
		GameState.hearts = 1
		ember._invuln = 0.0
		ember.hurt(1, ember.global_position + Vector3(0, 0, -1))
		await steps(90)
		GameState.clear_all_messages()
		await steps(10)
		var open := true
		for d: Node3D in seal:
			open = open and door_open(d)
		ok(ember.global_position.distance_to(rm[4]) < 2.0 and int(f["state"]) == 0 and open and enemies_alive() == 0 and GameState.hearts == GameState.max_hearts, "%s: she rises outside it with full hearts, doors open, foes gone, fight reset" % id, "at %s state %d open %s foes %d" % [v3(ember.global_position), int(f["state"]), str(open), enemies_alive()])
		# and can go straight back in
		for p: Vector3 in rm[2]:
			await go(p, {"fight": false, "time": 10.0, "until": func() -> bool: return int(f["state"]) == 1})
		await steps(70)
		GameState.clear_all_messages()
		ok(int(f["state"]) == 1 and enemies_alive() == int(rm[3]), "%s: walking back in seals it again with %d foes (no doubles)" % [id, int(rm[3])], "state %d alive %d at %s %s" % [int(f["state"]), enemies_alive(), v3(ember.global_position), last_fail])
		await slay()
		await steps(80)
		GameState.clear_all_messages()
		open = true
		for d: Node3D in seal:
			open = open and door_open(d)
		ok(int(f["state"]) == 2 and open, "%s: and winning it then opens the doors" % id)

	# ---------------------------------------------------------------- and in every other room
	stage("X1b dying in every room")
	await fresh(true)
	for t: Array in s._triggers:
		t[2] = true
	for rm: Array in [["the threshold", Vector3(0.0, 0, -6.0)], ["the hall of the cycle", Vector3(4.8, 0, -25.8)], ["the potter's cellar", Vector3(-22.0, 0, 0.0)],
			["the drowsing stones, first ledge", Vector3(15.0, 0, -32.0)], ["the drowsing stones, the island", Vector3(32.0, 0, -32.0)], ["the drowsing stones, last ledge", Vector3(26.0, 0, -10.0)],
			["the kiln throat, its floor", Vector3(60.0, 0, -7.0)], ["the kiln throat, its top", Vector3(58.5, 9, -20.6)], ["the censer walk", Vector3(58.5, 9, -36.0)],
			["three birds", Vector3(58.5, 9, -61.5)], ["the head of the slag run", Vector3(80.0, 9, -65.0)], ["the slag run", Vector3(80.0, 3.9, -41.0)], ["the foot of the slag run", Vector3(80.0, 0, -27.0)],
			["the coffer court", Vector3(65.0, 0, -41.0)], ["the span, south", Vector3(3.0, 0, -47.0)], ["the span, north", Vector3(3.0, 0, -69.0)], ["the gallery of ages", Vector3(3.6, 0, -88.0)],
			["the flue", Vector3(15.5, 0, -83.0)], ["the damper's alcove", Vector3(38.5, 0, -93.0)], ["the stair of ash", Vector3(-45.0, -4.5, -40.0)], ["the balcony", Vector3(-39.5, 3, -24.5)],
			["the shutters", Vector3(-17.0, 0, -87.0)], ["the wheel, near side", Vector3(-40.0, 0, -85.0)], ["the wheel, far side", Vector3(-58.4, 0, -85.0)],
			["the tally, its ledge", Vector3(-63.5, 0, -86.0)], ["the tally, the island", Vector3(-78.0, -1.5, -89.0)], ["the vault", Vector3(0.0, 0, -145.0)]]:
		await _die_at(str(rm[0]), rm[1])
	# while the slag is coming down after her, and the door she came by is shut
	await fresh(true)
	await tp(Vector3(80.0, 8.4, -54.0))
	await steps(20)
	GameState.clear_all_messages()
	ok(s._run_state == 1 and not door_open(s._door_run), "the slag run begins, and the door behind her is shut")
	await steps(60)
	await _die_at("the slag run, with the ball behind her", ember.global_position)
	for i in 900:
		if s._run_state == 2:
			break
		await step()
	await steps(80)
	GameState.clear_all_messages()
	ok(s._run_state == 2 and door_open(s._door_run) and s._run_wall.is_empty(), "the ball goes on without her, breaks the old wall, and the door is open again")
	var r: bool = await go(Vector3(78.6, 9, -64.5), {"fight": false, "time": 10.0})
	r = r and await go(Vector3(80.0, 9, -57.0), {"fight": false, "time": 6.0})
	r = r and await go(Vector3(80.0, 0, -28.5), {"fight": false, "time": 14.0})
	ok(r and ember.global_position.y < 0.3, "...and she can walk down after it", v3(ember.global_position))

	# ---------------------------------------------------------------- reading holds the room still
	stage("X2 enemies wait while a message is on screen")
	await fresh(true)
	await tp(Vector3(39.6, 3.1, -48.0))
	f = s.fight("roost")
	look(PI / 2.0)
	Input.action_press("move_forward")
	for i in 240:
		await get_tree().physics_frame
		if int(f["state"]) == 1:
			break
	Input.action_release("move_forward")
	var held := true
	var h0: int = GameState.hearts
	var brute_at: Vector3 = s._brute.global_position
	for i in 240:
		await get_tree().physics_frame
		if GameState.message_text == "":
			held = false
	ok(held and GameState.hearts == h0 and s._brute.global_position.distance_to(brute_at) < 0.5, "4 s with the brute's announcement on screen: it has not moved and she is unhurt", "moved %.2f" % s._brute.global_position.distance_to(brute_at))
	GameState.clear_all_messages()
	await steps(120)
	ok(s._brute.global_position.distance_to(brute_at) > 0.5, "...and it comes for her once the text is gone")
	await slay()

	# ---------------------------------------------------------------- every pit
	stage("X3 falling in every pit")
	await fresh(true)
	for t: Array in s._triggers:
		t[2] = true
	var falls: Array = [
		["the span's fire, from the south rim", Vector3(0.0, 0.2, -50.5), Vector3(0.0, 0, -55.0), Vector3(0.0, 0.3, -44.0)],
		["the span's fire, from the north rim", Vector3(0.0, 0.2, -60.5), Vector3(0.0, 0, -56.0), Vector3(0.0, 0.3, -69.0)],
		["the drowsing stones, from the first ledge", Vector3(16.0, 0.2, -21.6), Vector3(21.5, 0, -21.6), Vector3(14.6, 0.3, -27.0)],
		["the drowsing stones, from the island", Vector3(32.3, 0.2, -26.6), Vector3(32.3, 0, -22.6), Vector3(30.4, 0.3, -29.6)],
		["the drowsing stones, from the last ledge", Vector3(24.2, 0.2, -14.8), Vector3(24.2, 0, -18.6), Vector3(28.0, 0.3, -12.0)],
		["the slag, west of the fire bowls", Vector3(58.5, 9.2, -24.6), Vector3(55.4, 0, -24.6), Vector3(58.5, 9.1, -21.8)],
		["the slag, east of the fire bowls", Vector3(58.5, 9.2, -47.4), Vector3(61.6, 0, -47.4), Vector3(58.5, 9.1, -21.8)],
		["under the great wheel, near side", Vector3(-40.0, 0.2, -84.0), Vector3(-45.0, 0, -84.0), Vector3(-39.4, 0.3, -88.0)],
		["under the great wheel, far side", Vector3(-58.0, 0.2, -84.0), Vector3(-53.0, 0, -84.0), Vector3(-58.6, 0.3, -88.0)],
		["the tally pit, from the ledge", Vector3(-65.0, 0.2, -88.0), Vector3(-70.0, 0, -88.0), Vector3(-63.0, 0.3, -88.0)],
		["the tally pit, from the nest island", Vector3(-77.0, -1.3, -88.0), Vector3(-71.0, 0, -88.0), Vector3(-78.0, -1.2, -84.0)],
	]
	for fl: Array in falls:
		await tp(fl[1])
		await steps(20)
		GameState.hearts = GameState.max_hearts
		ember._invuln = 0.0
		_hearts_last = GameState.hearts
		await go(fl[2], {"fight": false, "time": 8.0, "moved_ok": true, "until": func() -> bool: return _moved})
		await steps(70)
		ok(_moved and GameState.hearts == GameState.max_hearts - 1 and ember.global_position.distance_to(fl[3]) < 2.0 and ember.is_on_floor(), "%s: one heart, set back on the side she fell from" % fl[0], "at %s hearts %d" % [v3(ember.global_position), GameState.hearts])
		await steps(80)
	# with one heart left, a fall is a death: she must rise somewhere sane
	for fl: Array in falls:
		await tp(fl[1])
		await steps(20)
		GameState.hearts = 1
		ember._invuln = 0.0
		var died0: int = deaths.size()
		var fell0: int = EmberPlayer.falls
		await go(fl[2], {"fight": false, "time": 8.0, "moved_ok": true, "until": func() -> bool: return EmberPlayer.falls > fell0})
		await steps(30)
		GameState.clear_all_messages()
		await steps(60)
		ok(deaths.size() == died0 + 1 and GameState.hearts == GameState.max_hearts and ember.is_on_floor() and ember.global_position.y > -4.6, "%s, on her last heart: she rises whole, on her feet" % fl[0], "at %s in %s" % [v3(ember.global_position), room])
	# the walls of fire in the flue: they burn, but they do not throw her back
	await tp(Vector3(30.3, 0.2, -88.0))
	GameState.hearts = GameState.max_hearts
	ember._invuln = 0.0
	await steps(int(Sanctum.BREATH * 60.0) + 20)
	ok(GameState.hearts < GameState.max_hearts and ember.global_position.x > 13.0 and ember.global_position.x < 41.0 and ember.global_position.y > -0.3, "standing on a row of slots in the flue she is burnt, and is still in the room", "hearts %d at %s" % [GameState.hearts, v3(ember.global_position)])
	await slay()
	# the cold pit is a floor, not a fall
	s._cool_span()
	await steps(70)
	GameState.clear_all_messages()
	await tp(Vector3(0.0, 0.2, -50.5))
	h0 = GameState.hearts
	await go(Vector3(0.0, -4.5, -55.0), {"fight": false, "time": 8.0, "tol": 0.8})
	ok(absf(ember.global_position.y + 4.5) < 0.2 and GameState.hearts == h0, "after the damper the span's pit is a floor: no harm", v3(ember.global_position))

	# ---------------------------------------------------------------- every statue
	stage("X4 every warp statue, by its prompt")
	ok(not s._balcony_warp.enabled, "the balcony statue sleeps until she has stood on the balcony")
	await use(find("Ride the ember up to the span"), "pit statue")
	await steps(12)
	ok(ember.global_position.distance_to(Vector3(0.0, 0.3, -44.0)) < 1.5 and ember.is_on_floor(), "pit bed -> south rim of the span", v3(ember.global_position))
	await slay()
	await tp(Vector3(-78.0, -1.3, -84.0))
	await use(find("Ride the ember back to the ledge"), "island statue")
	await steps(12)
	ok(ember.global_position.distance_to(Vector3(-63.0, 0.3, -88.0)) < 1.5 and ember.is_on_floor(), "nest island -> tally ledge", v3(ember.global_position))
	ok(not s._home_statue.enabled, "the statue home to the gallery sleeps until she has the boss key")
	s._home_statue.enabled = true
	await tp(Vector3(-78.4, -1.3, -92.6))
	await use(s._home_statue, "home statue")
	await steps(12)
	ok(ember.global_position.distance_to(Vector3(-7.5, 0.3, -88.0)) < 1.5 and ember.is_on_floor(), "nest island -> gallery of ages", v3(ember.global_position))
	s.fight("cinders")["state"] = 2        # (nobody stands on the balcony before the hall below it has been won)
	await tp(Vector3(-39.5, 3.2, -24.5))
	await steps(10)
	ok(s._balcony_warp.enabled, "standing on the balcony wakes its statue")
	await tp(Vector3(-31.38, 0.2, -34.88))
	await use(s._balcony_warp, "balcony statue")
	await steps(12)
	ok(ember.global_position.distance_to(Vector3(-39.5, 3.0, -24.5)) < 1.5 and ember.is_on_floor(), "cinders floor -> balcony", v3(ember.global_position))

	# ---------------------------------------------------------------- the gaps, without wings
	stage("X5 every plume-gated gap, WITHOUT the plume")
	await fresh(false)
	s._cool_span()          # so the north rim can be tested without the fire deciding it
	await steps(70)
	GameState.clear_all_messages()
	var perch_y: float = s._key3.global_position.y
	await tp(Vector3(-3.0, 1.2, -49.6))
	await leap(Vector3(-3.0, 0, -61.0), func() -> bool: return ember.global_position.z < -51.7, func() -> bool: return ember.global_position.z < -52.2)
	ok(ember.global_position.y < -4.0, "span, northward from the launch ledge: falls short, into the pit", v3(ember.global_position))
	await tp(Vector3(3.0, 1.2, -61.4))
	await leap(Vector3(3.0, 0, -50.0), func() -> bool: return ember.global_position.z > -59.3, func() -> bool: return ember.global_position.z > -58.8)
	ok(ember.global_position.y < -4.0, "span, southward from the launch ledge: falls short, into the pit", v3(ember.global_position))
	await tp(Vector3(-64.0, 0.2, -86.0))
	h0 = GameState.hearts
	await leap(Vector3(-76.4, 0, -86.0), func() -> bool: return ember.global_position.x < -66.75, func() -> bool: return ember.global_position.x < -67.3)
	ok(GameState.hearts == h0 - 1 and ember.global_position.distance_to(Vector3(-63.0, 0.3, -88.0)) < 2.0, "tally gap: falls, one heart, back on the ledge", v3(ember.global_position))
	await steps(80)
	await tp(Vector3(-39.0, 0.2, -84.0))
	h0 = GameState.hearts
	await leap(Vector3(-58.0, 0, -84.0), func() -> bool: return ember.global_position.x < -41.1, func() -> bool: return ember.global_position.x < -42.0)
	ok(GameState.hearts == h0 - 1 and ember.global_position.distance_to(Vector3(-39.4, 0.3, -88.0)) < 2.0, "past the great wheel: falls, one heart, back on the near side", v3(ember.global_position))
	await steps(80)
	# key 3's perch: from the balcony, from the floor, and by climbing on whatever stands near it
	s._reveal(s._key1)
	s.fight("cinders")["state"] = 2        # the hall's fight is over by the time anyone tries this
	var d_before: int = deaths.size()
	await tp(Vector3(-39.4, 3.2, -23.6))
	await leap(Vector3(-30.9, 0, -17.6), func() -> bool: return ember.global_position.x > -38.3, func() -> bool: return ember.global_position.x > -37.5)
	ok(ember.global_position.y < perch_y - 0.5, "balcony to perch without wings: lands on the floor, short of it", v3(ember.global_position))
	var tries: Array = [["from the floor beside it", Vector3(-34.5, 0.2, -17.5)], ["from the floor, south side", Vector3(-30.5, 0.2, -21.5)]]
	tries.append(["standing on the key chest", s._key1.global_position + Vector3(0, 1.0, 0)])
	var pots_: Array = []
	kids(s, pots_, func(c: Node) -> bool: return c is Pot and room_of((c as Node3D).global_position) == "03 Hall of Cinders")
	for pt: Node3D in pots_:
		if pt.global_position.y < 1.0:
			tries.append(["standing on the pot at %s" % v3(pt.global_position), pt.global_position + Vector3(0, 1.0, 0)])
	var dais_top: Vector3 = s._key1.global_position
	tries.append(["from the dais", Vector3(dais_top.x + 1.2, dais_top.y + 0.2, dais_top.z + 1.2)])
	var perch_c := Vector3(-30.5, 0, -17.5)
	for t: Array in tries:
		var best_y := -9.0
		for run_up: float in [0.0, 0.6, 1.2]:
			await tp(t[1])
			var start: Vector3 = ember.global_position
			await go(perch_c, {"fight": false, "time": 3.0, "tol": 0.4, "jump": func() -> bool: return ember.global_position.distance_to(start) >= run_up or not ember.is_on_floor()})
			await steps(10)
			if absf(ember.global_position.x - perch_c.x) < 1.6 and absf(ember.global_position.z - perch_c.z) < 1.6:
				best_y = maxf(best_y, ember.global_position.y)
		ok(best_y < perch_y - 0.3, "key 3's perch cannot be reached %s" % t[0], "best: y %.2f over the perch's footprint; perch is %.2f" % [best_y, perch_y])
	ok(deaths.size() == d_before, "(nothing killed her while she tried)")

	# ---------------------------------------------------------------- wrong answers
	stage("X6 wrong answers to each riddle")
	await fresh(true)
	var wrong := 0
	var tried := 0
	for k in 4:
		for id: String in Sanctum.ORDER:
			if id == Sanctum.ORDER[k]:
				continue
			for j in k:
				s._braziers[Sanctum.ORDER[j]]["inter"].action.call()
			s._braziers[id]["inter"].action.call()
			tried += 1
			if s._progress == 0 and not door_open(s._door_riddle) and not s._braziers[id]["lit"]:
				wrong += 1
			GameState.clear_all_messages()
	ok(wrong == tried and tried == 12, "riddle 1: every wrong brazier at every step puts them all out (%d of %d)" % [wrong, tried])
	for id: String in Sanctum.ORDER:
		s._braziers[id]["inter"].action.call()
	ok(s._progress == 4, "riddle 1: and the right order still works afterwards")
	GameState.clear_all_messages()
	for id: String in ["dawn", "dusk"]:
		var n0: int = enemies_alive()
		s._urns[id].action.call()
		await steps(4)
		ok(GameState.keys == 0 and enemies_alive() == n0 + 1 and not (s._urns[id] as Interactable).enabled, "riddle 2: the urn of %s bites, gives no key, and cannot be tried twice" % id)
		GameState.clear_all_messages()
	await slay()
	s._urns["noon"].action.call()
	ok(GameState.keys == 1, "riddle 2: noon still gives the key after two wrong guesses")
	GameState.clear_all_messages()
	var chain: Interactable = find("Pull the chain")
	var bad := 0
	for combo: Array in [[1, 1, 1], [4, 2, 2], [4, 3, 3], [4, 1, 3], [3, 2, 3], [6, 6, 6]]:
		var ids: Array = ["flame", "wing", "egg"]
		for i in 3:
			while int(s._wheels[ids[i]]["n"]) != int(combo[i]):
				s._wheels[ids[i]]["inter"].action.call()
		chain.action.call()
		if not s._tally_done and not s._boss_chest.visible and GameState.message_text != "" and ids.all(func(w: String) -> bool: return int(s._wheels[w]["n"]) == int(combo[ids.find(w)])):
			bad += 1
		GameState.clear_all_messages()
	ok(bad == 6 and enemies_alive() <= 3, "riddle 3: six wrong counts are refused, the wheels stay as she set them, and nothing is sprung on her", "refused %d, foes %d" % [bad, enemies_alive()])
	await slay()
	for st: Array in [["flame", 4], ["wing", 2], ["egg", 3]]:
		while int(s._wheels[st[0]]["n"]) != int(st[1]):
			s._wheels[st[0]]["inter"].action.call()
	chain.action.call()
	for i in 900:
		GameState.clear_all_messages()
		await step()
		if s._boss_chest.visible and not ember.frozen:
			break
	ok(s._tally_done and s._boss_chest.visible and not ember.frozen, "riddle 3: 4, 2, 3 still works afterwards")
	GameState.clear_all_messages()

	# ---------------------------------------------------------------- the timed gate
	stage("X7 the timed gate")
	await tp(Vector3(25.4, 0.2, -92.6))
	await slay()
	s._crystal.take_hit(ember, 1)
	await steps(70)
	ok(door_open(s._gate), "struck: the gate opens")
	await steps(int(Sanctum.GATE_TIME * 60.0))
	ok(not door_open(s._gate), "left alone: it shuts after %.0f seconds" % Sanctum.GATE_TIME)
	s._crystal.take_hit(ember, 1)
	await tp(Vector3(38.5, 0.2, -90.0))
	await steps(int(Sanctum.GATE_TIME * 60.0) + 120)
	ok(door_open(s._gate) and ember.global_position.y > -0.2, "standing in the gateway when time runs out: it does not shut on her")
	await go(Vector3(38.5, 0, -93.0), {"fight": false})
	await steps(240)
	ok(door_open(s._gate), "inside the alcove: it never shuts her in")
	await go(Vector3(38.5, 0, -86.0), {"fight": false})
	await steps(120)
	ok(not door_open(s._gate), "she walks out without pulling the chain: it shuts behind her")
	GameState.heal_full()
	await go(Vector3(25.4, 0, -92.6), {"fight": false, "time": 12.0})
	s._crystal.take_hit(ember, 1)
	await steps(70)
	ok(ember.global_position.x < 27.0 and door_open(s._gate), "...and she can walk back and strike it again (no lock-out)", v3(ember.global_position))

	# ---------------------------------------------------------------- leaving and coming back
	stage("X8 leaving and re-entering")
	await fresh(false)
	for id: String in Sanctum.ORDER:
		s._braziers[id]["inter"].action.call()
	GameState.give_item("phoenix_plume")
	GameState.keys = 2
	await tp(Vector3(-22.0, 0.2, 0.0))
	await slay()
	var st0: int = GameState.sunstones
	await use(find("Open the chest", Vector3(-22.0, 0, 3.6)), "cellar chest")
	await settle()
	var paid: int = GameState.sunstones - st0
	await tp(Vector3(-23.0, 0.2, -64.0))
	await steps(40)
	await slay()
	await steps(80)
	GameState.clear_all_messages()
	await use(s._shard_chest._inter, "shard chest")
	await settle()
	ok(GameState.shards == 1, "set-up: took the shard")
	await tp(Vector3(0, 0.2, 0.2))
	await use(find("Leave the Sanctum"), "the door out")
	await get_tree().create_timer(1.5).timeout
	ok(main.area_name == "hollow", "leaving mid-way: out into the hollow", main.area_name)
	main._busy = false
	await main.goto("sanctum", true)
	await steps(30)
	GameState.clear_all_messages()
	s = main.area
	_moved = false
	# (the two keys above were conjured by this test, not taken from a chest: nothing is kept of them)
	ok(GameState.keys == 0 and not GameState.boss_key and door_open(s._door_riddle) and s._progress == Sanctum.ORDER.size() and s._braziers["ash"]["lit"] and GameState.has_item("phoenix_plume") and GameState.hearts == 3, "back in mid-way: the first riddle stays solved (braziers lit, west door open), plume kept, no key that was never found")
	ok(s.keys_left() + GameState.keys == s.locks_left() and s.locks_left() == 3, "back in mid-way: three keys still to find for three locks still shut", "%d to find, %d held, %d locks" % [s.keys_left(), GameState.keys, s.locks_left()])
	await tp(Vector3(-22.0, 0.2, 0.0))
	await slay()
	st0 = GameState.sunstones
	var purse: Interactable = find("Open the chest", Vector3(-22.0, 0, 3.6))
	ok(paid >= 20 and not purse.enabled, "the cellar purse pays once, not once per visit", "paid %d, enabled %s" % [paid, str(purse.enabled)])
	ok(int(s.fight("niche").size()) == 0 and s._shard_chest.visible and not s._shard_chest._inter.enabled, "the niche, once emptied, stays emptied: no fight, chest open")
	await tp(Vector3(39.6, 3.1, -48.0))
	f = s.fight("roost")
	await go(Vector3(28.75, 0, -52.95), {"fight": false, "time": 6.0, "until": func() -> bool: return int(f["state"]) == 1})
	GameState.clear_all_messages()
	await steps(30)
	await slay()
	await steps(80)
	GameState.clear_all_messages()
	ok(int(f["state"]) == 2 and s._plume_chest.visible and not s._chest.enabled and door_open(s._door_roost_exit), "the brute (never beaten on this save: the plume was handed over) still fights; its chest stands open and the way on opens")
	# finish it, leave by the vault, come back
	await tp(Vector3(0.0, 0.2, -103.59))
	f = s.fight("crown")
	await go(Vector3(0.0, 0, -110.5), {"fight": false, "time": 6.0, "until": func() -> bool: return int(f["state"]) == 1})
	await steps(30)
	GameState.clear_all_messages()
	await slay()
	await steps(120)
	GameState.clear_all_messages()
	ok(int(f["state"]) == 2 and GameState.max_hearts == 4 and door_open(s._door_vault), "boss down: 4 hearts")
	await tp(Vector3(0.0, 0.2, -144.0))
	await use(find("Open the chest", Vector3(0.0, 0, -149.5)), "vault chest")
	await settle()
	await tp(Vector3(-3.0, 0.2, -146.0))
	await use(find("Step into the light"), "the vault's way out")
	await get_tree().create_timer(1.5).timeout
	ok(main.area_name == "hollow", "leaving after the boss: out into the hollow", main.area_name)
	main._busy = false
	await main.goto("sanctum", true)
	await steps(30)
	GameState.clear_all_messages()
	s = main.area
	_moved = false
	ok(ember.global_position.distance_to(Sanctum.SPAWN) < 1.0 and GameState.max_hearts == 4 and GameState.hearts == 4, "back in after completion: at the threshold with 4 hearts")
	f = s.fight("roost")
	ok(int(f["state"]) == 2 and door_open(s._door_roost_exit), "back in after completion: the brute, once beaten, stays beaten and its room stays open")
	await tp(Vector3(27.0, 0.2, -41.75))
	await go(Vector3(27.0, 0, -54.0), {"fight": false, "time": 6.0})
	await steps(30)
	ok(int(f["state"]) == 2 and s._brute == null, "walking back into the roost seals nothing and wakes no brute")
	await tp(Vector3(0.0, 0.2, -103.59))
	f = s.fight("crown")
	await go(Vector3(0.0, 0, -120.0), {"fight": false, "time": 6.0})
	await steps(60)
	GameState.clear_all_messages()
	ok(int(f["state"]) == 2 and s._sentinel == null and door_open(s._boss_door) and door_open(s._door_vault) and get_tree().get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return e is Warden and not e.is_queued_for_deletion()).is_empty(), "the Sentinel, once beaten, stays beaten: the Crown is empty and both its doors stand open")
	ok(GameState.max_hearts == 4, "...and there is no second heart to be had", "%d" % GameState.max_hearts)
	var hoard: Interactable = find("Open the chest", Vector3(0.0, 0, -149.5))
	ok(not hoard.enabled, "the vault's hoard stays taken")

	_close_stage()
	print("\n================ THE SIDE TESTS")
	for row: String in stage_rows:
		print(row)
	print("problems (%d):" % problems.size())
	for p: String in problems:
		print("  " + p)
	print("RESULT: %s (%d failed)" % ["ALL PASS" if fails == 0 else "FAILURES", fails])


## What main.gd does, cut down to what a dungeon needs: Ember, the camera, the HUD, the dungeon's
## light, and the two calls a dungeon makes on "main" (goto and respawn).
class StandIn extends Node3D:
	var player: EmberPlayer
	var rig: FollowCamera
	var hud: Hud
	var area: Node3D
	var area_name := ""
	var _busy := false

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
		if _busy:
			return
		_busy = true
		player.frozen = true
		if area:
			area.queue_free()
			await get_tree().process_frame
		var spawn: Array = [Vector3(0, 0.2, 0), 0.0]
		if target == "sanctum":
			area = Sanctum.new()
			spawn = (area as Sanctum).spawn_for(area_name)
		else:
			# anywhere else is just a floor to stand on
			area = StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(40, 1, 40)
			cs.shape = box
			cs.position.y = -0.5
			area.add_child(cs)
		area_name = target
		add_child(area)
		player.global_position = spawn[0]
		player.rotation.y = spawn[1]
		player.velocity = Vector3.ZERO
		rig.global_position = player.global_position + Vector3(0, 1.35, 0)
		rig.yaw = float(spawn[1]) + PI
		await get_tree().physics_frame
		player.frozen = false
		_busy = false

	func respawn() -> void:
		var spawn: Array = area.respawn_point() if area.has_method("respawn_point") else [Vector3(0, 0.2, 0), 0.0]
		player.global_position = spawn[0]
		player.velocity = Vector3.ZERO
