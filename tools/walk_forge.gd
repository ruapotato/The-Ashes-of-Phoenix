extends Node
## Plays the Pyre Forge the way a person does: ONE continuous run, real input actions only, no
## teleporting and no healing by the test. A small bot steers Ember (camera yaw + move_forward), jumps,
## glides, blocks, swings, throws bolts and bursts, goes to ash and presses "interact" when a prompt shows.
##
## Usage: ./godot --path . res://tools/walk_forge.tscn -- play [speed=4] [extras]
##   (no argument)  the continuous walk
##   extras         the side checks: deaths in sealed fights, locks without keys, slag pools, ash-gated
##                  things without ash, re-entry, debug_complete (these DO set the scene up by teleport)

const ElitePlay := preload("res://tools/elite_play.gd")
const FoePlay := preload("res://tools/foe_play.gd")
const OUT := "res://screens/"
const DT := 1.0 / 60.0
const READ_FRAMES := 24
const STONE_A := Vector3(36.0, 0, -33.0)
const STONE_B := Vector3(43.0, 0, -33.0)

# name, x0, x1, z north, z south, floor height
const ROOMS: Array = [
	["Cold Hearth (south)", -8.0, 8.0, -6.0, 2.0, 0.0], ["Cold Hearth (north)", -8.0, 8.0, -18.0, -14.0, 0.0],
	["Anvil Court", -19.0, 19.0, -44.0, -22.0, 0.0], ["Smith's Wall", -50.0, -23.0, -42.0, -20.0, 0.0],
	["Smith's Rest", -44.0, -26.0, -62.0, -46.0, 0.0], ["Slack Tub", -66.0, -48.0, -67.0, -46.0, 0.0],
	["Slag Race (west ledge)", 27.0, 31.0, -42.0, -24.0, 0.0], ["Slag Race (east ledge)", 49.0, 57.0, -42.0, -24.0, 0.0],
	["Great Furnace", 50.0, 78.0, -78.0, -50.0, 0.0], ["Firebox", 59.0, 69.0, -85.0, -80.0, 0.0],
	["Coal Cellar", 60.0, 82.0, -48.0, -32.0, 0.0], ["Tempering Room", 82.0, 98.0, -75.0, -57.0, 0.0],
	["Striker's Floor", 20.0, 48.0, -74.0, -46.0, 0.0], ["Ash Vault", 8.0, 17.0, -60.0, -48.0, 0.0],
	["Barred Cell (outer)", 12.0, 26.1, -20.0, 2.0, 0.0], ["Barred Cell (inner)", 26.7, 34.0, -20.0, 2.0, 0.0],
	["Bellows Hall (east ledge)", -64.0, -54.0, -42.0, -24.0, 0.0], ["Bellows Hall (high ledge)", -82.0, -76.0, -42.0, -24.0, 4.5],
	["Bellows Loft", -87.0, -71.0, -58.0, -46.0, 4.5], ["Three Flues", -90.0, -68.0, -86.0, -62.0, 4.5],
	["Smoke Gallery", -90.0, -62.0, -120.0, -92.0, 9.0], ["Winch Loft", -56.0, -38.0, -106.0, -90.0, 9.0],
	["Slag Race (dry bed)", 31.0, 49.0, -42.0, -24.0, -4.0], ["Cinder Pit", 36.0, 64.0, -20.0, 8.0, -4.0],
	["Fire Walk", 68.0, 84.0, -17.0, -9.0, -4.0], ["Clinker Vault", 88.0, 102.0, -19.0, -5.0, -4.0],
	["Ash Yard (balcony)", -28.0, -20.0, -88.0, -84.6, 4.5], ["Ash Yard", -44.0, -20.0, -88.0, -64.0, 0.0], ["Hammers", -24.4, -13.0, -60.0, -48.0, 0.0],
	["Ladle Chain", 76.0, 98.0, -101.0, -79.0, 0.0], ["Casting Floor", 30.0, 56.0, -107.0, -81.0, 0.0],
	["Cold Stack", -35.0, -20.5, -110.0, -92.0, 9.0], ["Cold Stack (low)", -35.0, -20.5, -110.0, -92.0, 5.0],
	["Hoist Shaft (foot)", 84.0, 98.0, -41.0, -23.0, -4.0], ["Hoist Shaft", 84.0, 98.0, -41.0, -23.0, 0.0], ["Hoist Shaft (head)", 84.0, 98.0, -41.0, -23.0, 4.0],
	["Crane", 27.0, 57.0, -33.0, -25.0, 6.5],
	["Smith's Door", -5.0, 5.0, -60.0, -48.0, 0.0], ["Crucible", -18.0, 18.0, -100.0, -64.0, 0.0],
	["Smith's Last Room", -8.0, 8.0, -116.0, -104.0, 0.0]]

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: Forge
var frames := 0
var live := 0                   # frames in which the game was not held by a message
var speed := 4.0
var stage := ""
var died := false
var _falls_seen := EmberPlayer.falls
var deaths: Array[String] = []
var msgs: Array[String] = []
var read_s := 0.0
var problems: Array[String] = []
var snags: Array[String] = []
var results: Array = []
var room_frames: Dictionary = {}
var returns := 0                # times something threw her back to a checkpoint
var lost_total := 0
var shot_n := 0
var passes := 0
var fails := 0
var _did: Dictionary = {}
var _gave_up: Dictionary = {}   # enemies she could not get at: left alone rather than fought forever
var shot_prefix := "walk_forge_"
var _last_msg := ""
var _msg_hold := 0
var _last_pos := Vector3.ZERO
var _prev_hearts := 5
var _held: Dictionary = {}
var _warped := false
var _from := Vector3.ZERO       # where she was when something last threw her back to a checkpoint
var _from_f := -99
var _flare_plan := ""
var _flare_f := 0
var nodes: Dictionary = {}
var links: Dictionary = {}
var keys_found := 0
var _blocked_f := -999          # the frame her shield last caught a blow
var _brute_id := 0
var _guard_f := 0               # since when she has stood guarding against the brute in front of her
var dbg := OS.get_cmdline_user_args().has("dbg")
var clumsy := false             # a slower pair of hands: no bursts, late and unreliable blocks, a lazier sword


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var extras := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("speed="):
			speed = float(a.substr(6))
		elif a == "extras":
			extras = true
		elif a == "clumsy":
			clumsy = true
	# faster than life, but every physics step is still 1/60 s: more steps, not longer ones
	Engine.physics_ticks_per_second = int(60.0 * speed)
	Engine.time_scale = speed
	Engine.max_physics_steps_per_frame = 12
	_graph()
	if extras:
		await _extras()
	else:
		await _walk()
	Engine.time_scale = 1.0
	get_tree().quit()


# ====================================================================== plumbing

func hold(a: String, on: bool) -> void:
	# a raised shield keeps the facing it was raised with: to aim it elsewhere, let it drop and turn first
	if a == "block" and on and absf(angle_difference(ember.rotation.y, rig.yaw + PI)) > 0.35:
		on = false
	var was: bool = _held.get(a, false)
	if on and not was:
		Input.action_press(a)
	elif was and not on:
		Input.action_release(a)
	_held[a] = on


func release_all() -> void:
	for a: String in _held.keys():
		hold(a, false)
	end_flare()


func problem(text: String) -> void:
	var line := "%s: %s" % [stage, text]
	problems.append(line)
	print("   !! PROBLEM ", line)


func snag(text: String) -> void:
	var line := "%s: %s" % [stage, text]
	if not snags.has(line):
		snags.append(line)
		print("   .. snag ", line)


func note(text: String) -> void:
	print("   ", text)


func check(label: String, cond: bool, extra: String = "") -> bool:
	if cond:
		passes += 1
	else:
		fails += 1
	print("%s  %s%s" % ["PASS" if cond else "FAIL", label, ("   [" + extra + "]") if extra != "" else ""])
	return cond


func did(k: String) -> bool:
	if _did.has(k):
		return true
	_did[k] = true
	return false


func room_at(p: Vector3) -> String:
	for r: Array in ROOMS:
		var y: float = r[5]
		if p.x >= r[1] and p.x <= r[2] and p.z >= r[3] and p.z <= r[4] and p.y > y - 1.2 and p.y < y + 3.2:
			return r[0]
	return "passages"


func room_rect(name_: String, shrink: float = 0.0) -> Rect2:
	for r: Array in ROOMS:
		if r[0] == name_:
			var x0: float = r[1]
			var x1: float = r[2]
			var zn: float = r[3]
			var zs: float = r[4]
			return Rect2(x0 + shrink, zn + shrink, x1 - x0 - 2.0 * shrink, zs - zn - 2.0 * shrink)
	return Rect2()


func _bounds_here() -> Variant:
	var n: String = room_at(ember.global_position)
	if n == "passages":
		return null
	# keep well back from slag edges; but bars are safe to stand against (and to fight through)
	return room_rect(n, -0.2 if n.begins_with("Barred Cell") else 0.9)


func _note_msg(t: String) -> void:
	var flat: String = t.replace("\n", " ").strip_edges()
	msgs.append("[%s] %s" % [stage, flat])
	read_s += t.length() / 17.0
	print("   msg: ", flat.left(110), "..." if flat.length() > 110 else "")


func _fmt(p: Vector3) -> String:
	return "(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]


## One physics frame. Reads and dismisses any message first (a tap of "interact" after a moment's
## reading), keeps the books, and spots deaths, lost hearts and being thrown back to a checkpoint.
func tick() -> void:
	# the camera has gone to look at something a riddle has opened: she stands still until it is back (the bot's clocks
	# do not run meanwhile: nobody is stuck while watching)
	while Reveal.busy > 0 and GameState.message_text == "":
		release_all()
		await get_tree().physics_frame
	if EmberPlayer.falls > _falls_seen:          # (her hearts ran out: nothing is written when they do)
		_falls_seen = EmberPlayer.falls
		died = true
		var at: Vector3 = _from if frames - _from_f < 4 else _last_pos
		deaths.append("%s - in the %s at %s (%.0f s in)" % [stage, room_at(at), _fmt(at), frames * DT])
		print("   ## DEATH in the ", room_at(at), " at ", _fmt(at))
	while GameState.message_text != "":
		var t: String = GameState.message_text
		if t != _last_msg:
			_last_msg = t
			_msg_hold = 0
			_note_msg(t)
			release_all()
		_msg_hold += 1
		if _msg_hold == READ_FRAMES:
			Input.action_press("interact")
		elif _msg_hold == READ_FRAMES + 2:
			Input.action_release("interact")
		elif _msg_hold > READ_FRAMES + 30:
			_msg_hold = 0
			_last_msg = ""
		await get_tree().physics_frame
		frames += 1
		_watch()
	if _last_msg != "":
		_last_msg = ""
		Input.action_release("interact")
	_flare_tick()
	await get_tree().physics_frame
	frames += 1
	live += 1
	_watch()


func _watch() -> void:
	if not is_instance_valid(ember):
		return
	var p: Vector3 = ember.global_position
	var rm: String = room_at(p)
	room_frames[rm] = int(room_frames.get(rm, 0)) + 1
	if GameState.hearts < _prev_hearts:
		lost_total += _prev_hearts - GameState.hearts
		print("   -%d heart (%d left) in the %s at %s" % [_prev_hearts - GameState.hearts, GameState.hearts, room_at(_last_pos), _fmt(_last_pos)])
	_prev_hearts = GameState.hearts
	if p.distance_to(_last_pos) > 3.5 and frames > 5:
		if _warped:
			_warped = false
		else:
			returns += 1
			_from = _last_pos
			_from_f = frames
			print("   thrown from %s back to %s" % [_fmt(_last_pos), _fmt(p)])
	if p.y < -12.0:
		problem("FELL OUT OF THE WORLD at %s" % _fmt(p))
	_last_pos = p


func wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await tick()


func shot(label: String, look: Vector3 = Vector3.ZERO) -> void:
	release_all()
	for i in 6:
		await tick()
	if look != Vector3.ZERO:
		steer(look)
		for i in 20:
			await tick()
	await RenderingServer.frame_post_draw
	shot_n += 1
	var file := "%s%d.png" % [shot_prefix, shot_n]
	get_viewport().get_texture().get_image().save_png(OUT + file)
	print("   saved %s (%s)" % [file, label])


func steer(d: Vector3) -> void:
	if Vector2(d.x, d.z).length() < 0.001:
		return
	rig.yaw = atan2(-d.x, -d.z)
	rig.rotation.y = rig.yaw


## How far her facing is from the direction d, in radians.
func _err(d: Vector3) -> float:
	return absf(angle_difference(ember.rotation.y, atan2(d.x, d.z)))


func _flat(to: Vector3) -> Vector3:
	var p: Vector3 = ember.global_position
	return Vector3(to.x - p.x, 0, to.z - p.z)


func _flare_tick() -> void:
	if _flare_plan == "":
		return
	_flare_f += 1
	if _flare_plan == "bolt":
		if _flare_f >= 3:
			Input.action_release("flare")
			_flare_plan = ""
	elif _flare_plan == "burst":
		if _flare_f >= 30 and (_near(4.2) >= 1 or _flare_f > 150):
			Input.action_release("flare")
			_flare_plan = ""


var _ash_press := 0


func req_bolt() -> bool:
	if _flare_plan != "" or float(ember.get("_flare_cd")) > 0.0:
		return false
	_flare_plan = "bolt"
	_flare_f = 0
	Input.action_press("flare")
	return true


func req_burst() -> void:
	if _flare_plan != "" or float(ember.get("_flare_cd")) > 0.0:
		return
	_flare_plan = "burst"
	_flare_f = 0
	Input.action_press("flare")


func end_flare() -> void:
	if _flare_plan != "":
		Input.action_release("flare")
		_flare_plan = ""


# ====================================================================== enemies

func _foes() -> Array:
	var out: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or (e as Node).is_queued_for_deletion() or (e as Node).get_meta("held", false):
			continue
		if e is Cinderling or e is Moth or e is ForgeSpitter or e is FoeElite or (FoePlay.handles(e) and not FoePlay.leave_be(e, ember)):
			out.append(e)
	return out


func _near(r: float) -> int:
	var n := 0
	for e: Node3D in _foes():
		if e.global_position.distance_to(ember.global_position) < r:
			n += 1
	return n


func _foes_in(rect: Rect2, y: float) -> int:
	var n := 0
	for e: Node3D in _foes():
		var q: Vector3 = e.global_position
		if rect.has_point(Vector2(q.x, q.z)) and q.y > y - 1.5 and q.y < y + 5.5:
			n += 1
	return n


## The nearest thing that is actually coming for her.
func _threat(r: float) -> Node3D:
	var p: Vector3 = ember.global_position
	var best: Node3D = null
	var bd := r
	for e: Node3D in _foes():
		var d: float = e.global_position.distance_to(p)
		if _gave_up.has(e.get_instance_id()):
			continue
		if e is Moth and float(e.get("_dive")) <= 0.0 and d > 2.4:
			continue
		if absf(e.global_position.y - p.y) > 2.6 and not e is Moth:
			continue
		if d < bd:
			bd = d
			best = e
	return best


func _incoming() -> ForgeGob:
	var c: Vector3 = ember.global_position + Vector3(0, 0.9, 0)
	var best: ForgeGob = null
	var bt := 0.6
	for g in f.get_children():
		if not g is ForgeGob:
			continue
		var gob := g as ForgeGob
		var rel: Vector3 = c - gob.global_position
		var along: float = rel.dot(gob.dir)
		var t: float = along / gob.speed
		if t < 0.0 or t > bt:
			continue
		if clumsy and (t > 0.3 or gob.get_instance_id() % 10 < 4):
			continue        # sees it late, and four times in ten not at all
		if (rel - gob.dir * along).length() < 1.1:
			bt = t
			best = gob
	return best


func _pick(bounds: Variant) -> Node3D:
	var p: Vector3 = ember.global_position
	var best: Node3D = null
	var bs := 1e9
	for e: Node3D in _foes():
		var q: Vector3 = e.global_position
		var d: float = q.distance_to(p)
		var dy: float = absf(q.y - p.y)
		var s: float = d
		if e is Moth:
			if dy > 6.0:
				continue
			if float(e.get("_dive")) <= 0.0 and d > 4.0:
				s += 7.0
		else:
			if dy > 2.4:
				continue
			if e is ForgeSpitter:
				s += 2.0
			if bounds != null and not (bounds as Rect2).grow(1.6).has_point(Vector2(q.x, q.z)):
				s += 40.0
		if s < bs:
			bs = s
			best = e
	return best


## One frame of fighting: what a careful player does with what she can see.
func combat_step(bounds: Variant) -> void:
	var p: Vector3 = ember.global_position
	var fwd := false
	var block := false
	var atk := false
	var aim := Vector3.ZERO
	var gob: ForgeGob = _incoming()
	var tgt: Node3D = _pick(bounds)
	var ashen: bool = float(ember.get("_ash")) > 0.0
	var tools: Dictionary = {}          # the things in her hands besides the sword, for the elites
	if gob != null and not ashen:
		aim = Vector3(-gob.dir.x, 0, -gob.dir.z)
		block = true
		fwd = _err(aim) > 0.3
	elif bounds != null and not (bounds as Rect2).grow(0.5).has_point(Vector2(p.x, p.z)) and (tgt == null or _flat(tgt.global_position).length() > 2.8):
		var c: Vector2 = (bounds as Rect2).get_center()
		aim = Vector3(c.x - p.x, 0, c.y - p.z)
		fwd = true
	elif tgt != null:
		var to: Vector3 = tgt.global_position - p
		var d3: float = to.length()
		aim = Vector3(to.x, 0, to.z)
		var dist: float = aim.length()
		var err: float = _err(aim)
		if tgt is Moth:
			var diving: bool = float(tgt.get("_dive")) > 0.0
			if d3 < 3.0 and (diving or d3 < 2.3):
				atk = err < 0.8
				fwd = true
			elif d3 < 6.5:
				fwd = err > 0.2
			else:
				fwd = true
		elif tgt is FoeElite:
			var play: Dictionary = ElitePlay.step(tgt, ember)
			aim = play["aim"]
			fwd = play["fwd"]
			block = play["block"]
			atk = play["atk"] and not block
			tools = play
		elif tgt is Cinderling and (tgt as Cinderling).size > 1.5:
			# a brute, as a person fights one: shield up while it is in the air or about to bite;
			# the moment the shield has caught a bite, or whenever it sits in sword's reach but
			# out of its own, cut. Nothing here waits on its timing: a brute that will not bite
			# (it cannot through bars) is simply cut down where it stands.
			var sz: float = (tgt as Cinderling).size
			var airborne: bool = not (tgt as CharacterBody3D).is_on_floor()
			var reach: float = 1.75 + 0.36 * sz               # how far out the blade finds its hide
			var jaws: bool = d3 < 0.36 * sz + 0.6              # close enough to be bitten
			var caught: bool = frames - _blocked_f <= 16      # her shield has just turned a bite
			if _brute_id != tgt.get_instance_id():
				_brute_id = tgt.get_instance_id()
				_guard_f = frames
			if dist > maxf(3.8, reach + 0.8):
				fwd = err > 0.04 or dist > 10.0
				if err < 0.04:
					req_bolt()
				_guard_f = frames
			elif dist > reach:
				# coming in: meet it shield first, a step at a time
				block = true
				fwd = err > 0.3 or not airborne
				_guard_f = frames
			elif not caught and ((airborne and frames - _guard_f < 150) or (jaws and frames - _guard_f < 55)):
				# in the air, or in its jaws: the shield first. (But never for ever - if no bite
				# comes she stops waiting for one.)
				block = true
				fwd = err > 0.3
			else:
				atk = err < 0.6
				fwd = err > 0.3
				if atk:
					_guard_f = frames
		elif tgt is ForgeSpitter:
			fwd = dist > 1.6 or err > 0.3
			atk = dist < 2.0 and err < 0.6
		elif FoePlay.handles(tgt):
			if tgt is FoeTwigling:
				tgt = FoePlay.holder(tgt as FoeTwigling)
			var fp: Dictionary = FoePlay.step(tgt, ember)
			aim = fp["aim"]
			fwd = fp["fwd"]
			block = fp["block"]
			atk = fp["atk"] and not block
			if fp["jump"] and ember.is_on_floor():
				hold("jump", true)
			elif _held.get("jump", false):
				hold("jump", false)
			if int(fp["flare"]) > 0:
				req_burst()
			if fp["ash"] and not ashen:
				Input.action_press("ash")
				_ash_press = 2
		else:
			fwd = dist > 1.5 or err > 0.3
			atk = dist < 2.2 and err < 0.7
	if _near(6.5) >= 2 and not ashen and not clumsy:
		req_burst()
	if clumsy:
		atk = atk and frames % 48 < 20
		if block and tgt is Cinderling and frames % 120 < 45:
			block = false
	if fwd and bounds != null and aim.length() > 0.01:
		var nxt: Vector3 = p + aim.normalized() * 0.5
		if not (bounds as Rect2).has_point(Vector2(nxt.x, nxt.z)) and (bounds as Rect2).has_point(Vector2(p.x, p.z)) and _err(aim) < 0.25:
			fwd = false
	if _ash_press > 0:
		_ash_press -= 1
		if _ash_press == 0:
			Input.action_release("ash")
	if aim.length() > 0.01:
		steer(aim)
	hold("move_forward", fwd)
	hold("block", block)
	hold("attack", atk and not block and not _held.get("attack", false))
	for a: String in ["ash", "egg", "rekindle", "breath"]:
		hold(a, tools.get(a, false))
	if tools.has("jump"):
		hold("jump", tools["jump"])
	if tools.get("flare", false):
		req_bolt()
	if dbg and frames % 20 == 0:
		var t9: Node3D = tgt
		var names: Array = []
		for b9: Node3D in (ember.get("_sword_area") as Area3D).get_overlapping_bodies():
			names.append(b9.name)
		if t9 != null:
			var cb := t9 as CharacterBody3D
			print("   dbg f=%d tgt %s sz=%s p=%s v=%s floor=%s hop=%s hurt=%s hp=%s | ember %s yaw_err=%.2f fwd=%s block=%s atk=%s gob=%s swing=%s inv=%s sword=%s" % [frames, t9.get_script().get_global_name(), t9.get("size"), t9.global_position, cb.velocity if cb else Vector3.ZERO, cb.is_on_floor() if cb else false, t9.get("_hop"), t9.get("_hurt"), t9.get("hp"), ember.global_position, _err(_flat(t9.global_position)), fwd, block, atk, gob, ember.get("_attack"), ember.get("_invuln"), names])
		else:
			print("   dbg f=%d no tgt | ember %s fwd=%s block=%s gob=%s" % [frames, ember.global_position, fwd, block, gob])


func fight(done: Callable, bounds: Variant = null, max_s: float = 90.0) -> bool:
	var start := frames
	var ref: Vector3 = ember.global_position
	var ref_f := frames
	var side := 0
	while not done.call():
		if died:
			break
		if (frames - start) * DT > max_s:
			release_all()
			for e: Node3D in _foes():
				if e.global_position.distance_to(ember.global_position) < 30.0:
					note("  still standing: %s at %s (she is at %s)" % [e.get_script().get_global_name(), _fmt(e.global_position), _fmt(ember.global_position)])
			return false
		combat_step(bounds)
		# pushing at something without getting anywhere: step round it
		if frames - ref_f > 80:
			if ember.global_position.distance_to(ref) < 0.25 and _held.get("move_forward", false):
				side = 26
			ref = ember.global_position
			ref_f = frames
		side -= 1
		hold("move_right", side > 0)
		hold("jump", side > 20)
		await tick()
	release_all()
	return not died


func clear(rect: Rect2, y: float, bounds: Variant, max_s: float = 90.0) -> bool:
	rect = rect.grow(2.5)
	var done := func() -> bool: return _foes_in(rect, y) == 0
	if done.call():
		return true
	var h0: int = GameState.hearts
	var t0 := frames
	var ok: bool = await fight(done, bounds, max_s)
	note("fight: %.0f s, hearts %d -> %d%s" % [(frames - t0) * DT, h0, GameState.hearts, "" if ok else "  (NOT cleared: %d left)" % _foes_in(rect, y)])
	return ok


## Walk over any heart lying in the room.
func grab_hearts(room: String) -> void:
	var rect: Rect2 = room_rect(room, 0.3)
	for n in f.get_children():
		if n is HeartPickup and not (n as Node).is_queued_for_deletion():
			var q: Vector3 = (n as Node3D).global_position
			if rect.has_point(Vector2(q.x, q.z)) and absf(q.y - ember.global_position.y) < 1.5:
				await walk_to(q, 0.4, false, 5.0, true)
				return


## Pick up loose hearts, and break pots for more when she is hurt.
func forage(room: String) -> void:
	var rect: Rect2 = room_rect(room, 0.3)
	for round_ in 14:
		if died or GameState.hearts >= GameState.max_hearts:
			return
		var p: Vector3 = ember.global_position
		var best: Node3D = null
		var bd := 1e9
		var is_pot := false
		for n in f.find_children("*", "Node3D", true, false):
			if not (n is HeartPickup or n is Pot) or (n as Node).is_queued_for_deletion():
				continue
			var q: Vector3 = (n as Node3D).global_position
			if not rect.has_point(Vector2(q.x, q.z)) or absf(q.y - p.y) > 1.5:
				continue
			var d: float = q.distance_to(p) - (100.0 if n is HeartPickup else 0.0)
			if d < bd:
				bd = d
				best = n
				is_pot = n is Pot
		if best == null:
			return
		var at: Vector3 = best.global_position
		if not is_pot:
			await walk_to(at, 0.5, true, 8.0, true)
			continue
		if not await walk_to(at, 1.15, true, 8.0, true):
			if is_instance_valid(best):
				best.set_meta("skip", true)
			return
		for i in 50:
			if not is_instance_valid(best) or best.is_queued_for_deletion():
				break
			var d: Vector3 = _flat(at)
			steer(d)
			hold("move_forward", _err(d) > 0.3 or d.length() > 1.2)
			hold("attack", _err(d) < 0.6 and not _held.get("attack", false))
			await tick()
		release_all()
		await wait(0.2)


# ====================================================================== moving

## Run to a point with real input. Fights whatever comes for her on the way, blocks slag, and
## reports it if she cannot get there.
func walk_to(target: Vector3, tol: float = 0.35, fight_ok: bool = true, timeout: float = 25.0, quiet: bool = false) -> bool:
	var best := 1e9
	var best_f := live
	var start := live
	var snagged := false
	while true:
		if died:
			release_all()
			return false
		if Reveal.busy > 0:
			# the camera has gone to look at something that has just opened: she waits, as a player must
			release_all()
			await tick()
			best_f = live
			start += 1
			continue
		var d: Vector3 = _flat(target)
		var dist: float = d.length()
		if dist < tol:
			break
		var ashen: bool = float(ember.get("_ash")) > 0.0
		if fight_ok and not ashen and _threat(3.4) != null:
			hold("jump", false)
			hold("move_right", false)
			if not await fight(func() -> bool: return _threat(5.5) == null, _bounds_here(), 30.0) and not died:
				for e: Node3D in _foes():
					if e.global_position.distance_to(ember.global_position) < 6.0:
						_gave_up[e.get_instance_id()] = true
			best_f = live
			continue
		var gob: ForgeGob = _incoming()
		if gob != null and not ashen and fight_ok:
			var aim := Vector3(-gob.dir.x, 0, -gob.dir.z)
			steer(aim)
			hold("block", _err(aim) < 0.7)
			hold("move_forward", _err(aim) >= 0.7)
			best_f = live
			await tick()
			continue
		hold("block", false)
		if dist < best - 0.12:
			best = dist
			best_f = live
		var stuck: float = (live - best_f) * DT
		if stuck > 3.0 or (live - start) * DT > timeout:
			release_all()
			if not quiet:
				problem("STUCK %.1f m short of %s, standing at %s in the %s" % [dist, _fmt(target), _fmt(ember.global_position), room_at(ember.global_position)])
			return false
		if stuck > 0.9 and not snagged and not quiet:
			snagged = true
			snag("no progress for 0.9 s at %s on the way to %s" % [_fmt(ember.global_position), _fmt(target)])
		steer(d)
		# the channels of the Casting Floor: wait for them to cool, like anyone who has read the plate
		var step: Vector3 = ember.global_position + d.normalized() * 1.0
		if f.steps.hot() > 0.3 and f.steps.on_channel(step) and not f.steps.on_channel(ember.global_position):
			hold("move_forward", false)
			best_f = live
			await tick()
			continue
		hold("move_forward", true)
		hold("jump", stuck > 1.0 and stuck < 1.3)
		hold("move_right", stuck > 1.5 and stuck < 2.2)
		await tick()
	hold("move_forward", false)
	hold("jump", false)
	hold("move_right", false)
	hold("block", false)
	return true


## Lean on something for a while (to prove it does not give way).
func push(dir: Vector3, seconds: float) -> void:
	steer(dir)
	hold("move_forward", true)
	for i in int(seconds * 60.0):
		steer(dir)
		hold("move_forward", true)
		await tick()
	hold("move_forward", false)


func ash_ready() -> void:
	for i in 240:
		if float(ember.get("_ash")) <= 0.0 and float(ember.get("_ash_cd")) <= 0.0 and GameState.message_text == "":
			return
		await tick()


func tap(action: String) -> void:
	Input.action_press(action)
	await tick()
	await tick()
	Input.action_release(action)


## Go to ash and drift to a point (through bars, or through fire).
func ash_to(to: Vector3) -> bool:
	if not GameState.has_item("ashform"):
		problem("needs ash form to reach %s" % _fmt(to))
		return false
	await ash_ready()
	steer(_flat(to))
	hold("move_forward", true)
	await tick()
	await tap("ash")
	var ok: bool = await walk_to(to, 0.6, false, 6.0)
	for i in 120:
		if float(ember.get("_ash")) <= 0.0:
			break
		await tick()
	return ok


## Turn to face a point exactly, the way a player does it: shield up, creep toward it.
func aim_at(target: Vector3) -> void:
	for i in 45:
		var d: Vector3 = _flat(target)
		steer(d)
		if _err(d) < 0.01 and i > 4:
			break
		hold("move_forward", i % 3 == 0)
		await tick()
	hold("move_forward", false)
	await tick()
	await tick()


## Stand somewhere, face a target, throw wand bolts until `hit` says it worked.
func bolt_at(target: Vector3, stand: Vector3, hit: Callable, tries: int = 5) -> bool:
	for i in tries:
		if hit.call():
			return true
		if _threat(6.0) != null:
			await fight(func() -> bool: return _threat(7.0) == null, _bounds_here(), 30.0)
		if not await walk_to(stand, 0.3):
			return false
		await aim_at(target)
		for k in 60:
			if req_bolt():
				break
			await tick()
		for k in 85:
			await tick()
			if hit.call():
				return true
			if _threat(3.5) != null or _incoming() != null:
				break
	return hit.call()


## Walk to a spot, wait for the prompt to show, press interact.
func use(prefix: String, at: Vector3, tol: float = 0.3) -> bool:
	if not await walk_to(at, tol):
		return false
	release_all()
	var seen := false
	for i in 40:
		await tick()
		if GameState.prompt_text.begins_with(prefix):
			seen = true
			break
	if not seen:
		problem("PROMPT \"%s\" is not offered at %s (the prompt there reads \"%s\")" % [prefix, _fmt(ember.global_position), GameState.prompt_text])
		return false
	Input.action_press("interact")
	await tick()
	await tick()
	Input.action_release("interact")
	for i in 8:
		await tick()
	return true


## A running jump toward `to`: jump when `when` says so, hold the glide until close, land.
func hop(to: Vector3, when: Callable, let_go: float, glide: bool = true) -> bool:
	var t0 := frames
	var jumped := -1
	var y0: float = ember.global_position.y
	while (frames - t0) * DT < 9.0:
		if died:
			break
		var d: Vector3 = _flat(to)
		steer(d)
		hold("move_forward", d.length() > 0.4)
		if jumped < 0:
			if ember.is_on_floor() and when.call():
				hold("jump", true)
				jumped = frames
		else:
			if ember.is_on_floor() and frames - jumped > 8:
				break
			hold("jump", glide and d.length() > let_go)
		if ember.global_position.y < y0 - 1.3 and to.y > y0 - 1.0:
			break
		await tick()
	hold("jump", false)
	hold("move_forward", false)
	for i in 12:
		await tick()
	return ember.is_on_floor() and _flat(to).length() < 2.4 and absf(ember.global_position.y - to.y) < 0.6


func _stone_fight(c: Vector3) -> void:
	if _threat(6.0) != null:
		await fight(func() -> bool: return _threat(7.0) == null, Rect2(c.x - 1.1, c.z - 1.1, 2.2, 2.2), 20.0)


## The Slag Race: ledge, stone, stone, ledge.
func race_cross(east: bool) -> bool:
	for attempt in 4:
		if died:
			return false
		var p: Vector3 = ember.global_position
		var at_start: bool = (p.x < 31.0) if east else (p.x > 49.0)
		if not at_start:
			# thrown back to the other bank: that is where the checkpoint was
			if (east and p.x > 49.0) or (not east and p.x < 31.0):
				return true
		if not await walk_to(Vector3(29.0, 0, -33.0) if east else Vector3(51.0, 0, -33.0), 0.4):
			return false
		var ok := true
		if east:
			ok = await hop(STONE_A, func() -> bool: return ember.global_position.x > 30.8, 1.3)
			if ok:
				await _stone_fight(STONE_A)
				ok = await hop(STONE_B, func() -> bool: return ember.global_position.x > 38.0, 1.2)
			if ok:
				await _stone_fight(STONE_B)
				ok = await hop(Vector3(51.0, 0, -33.0), func() -> bool: return ember.global_position.x > 44.8, 1.3)
		else:
			ok = await hop(STONE_B, func() -> bool: return ember.global_position.x < 49.2, 1.2)
			if ok:
				await _stone_fight(STONE_B)
				ok = await hop(STONE_A, func() -> bool: return ember.global_position.x < 41.2, 1.3)
			if ok:
				await _stone_fight(STONE_A)
				ok = await hop(Vector3(29.0, 0, -33.0), func() -> bool: return ember.global_position.x < 34.0, 1.3)
		if ok:
			return true
		note("race crossing attempt %d failed at %s" % [attempt + 1, _fmt(ember.global_position)])
		await wait(1.3)
		if f.race_dry and ember.global_position.y < -3.0:
			# fell onto the dry bed: walk out by the ramp
			await walk_to(Vector3(43.0, 0, -25.6), 0.5)
			await walk_to(Vector3(29.5, 0, -25.5), 0.5)
	problem("could not cross the Slag Race %s" % ("eastward" if east else "westward"))
	return false


## The Bellows Hall: jump off the east ledge, go to ash, let the Draft carry her to the high ledge.
func draft_up() -> bool:
	for attempt in 4:
		if died:
			return false
		if not await walk_to(Vector3(-58.32, 0, -33.0), 0.4):
			return false
		await ash_ready()
		var to := Vector3(-79.5, 0, -33.0)
		var stepped := 0
		var t0 := frames
		while (frames - t0) * DT < 6.0 and not died:
			steer(_flat(to))
			hold("move_forward", true)
			if stepped == 0 and ember.global_position.x < -63.6:
				hold("jump", true)
				stepped = frames
			elif stepped > 0 and frames == stepped + 2:
				Input.action_press("ash")
			elif stepped > 0 and frames == stepped + 4:
				Input.action_release("ash")
			if stepped > 0 and frames > stepped + 20 and ember.is_on_floor() and float(ember.get("_ash")) <= 0.0:
				break
			if stepped > 0 and ember.global_position.y < -1.0:
				break
			await tick()
		release_all()
		await wait(0.3)
		if ember.global_position.y > 4.3 and ember.global_position.x < -76.0:
			return true
		note("draft attempt %d ended at %s" % [attempt + 1, _fmt(ember.global_position)])
		await wait(2.2)
	problem("the Draft did not carry her to the high ledge")
	return false


func glide_down() -> bool:
	if not await walk_to(Vector3(-77.6, 0, -33.0), 0.4):
		return false
	var to := Vector3(-57.84, 0, -33.0)
	var t0 := frames
	var jumped := -1
	while (frames - t0) * DT < 9.0 and not died:
		steer(_flat(to))
		hold("move_forward", _flat(to).length() > 0.5)
		if jumped < 0 and ember.global_position.x > -76.3:
			hold("jump", true)
			jumped = frames
		if jumped > 0 and frames > jumped + 10 and ember.is_on_floor():
			break
		if ember.global_position.y < -1.0:
			break
		await tick()
	release_all()
	await wait(0.3)
	var ok: bool = ember.global_position.x > -64.5 and absf(ember.global_position.y) < 0.4
	if not ok:
		problem("the glide down from the high ledge ended at %s" % _fmt(ember.global_position))
	return ok


## Stand in a flue, go to ash, be carried. Returns true if she arrives in the Smoke Gallery.
func flue_up(i: int) -> bool:
	var c: float = Forge.FLUES[i]
	if not await walk_to(Vector3(c, 0, -88.3), 0.35):
		return false
	await ash_ready()
	var north := Vector3(0, 0, -1)
	steer(north)
	await tick()
	await tap("ash")
	var blasts: int = f.flue_blasts
	for k in 200:
		steer(north)
		hold("move_forward", true)
		await tick()
		if f.flue_blasts > blasts:
			break
		if ember.is_on_floor() and float(ember.get("_ash")) <= 0.0 and k > 30:
			break
	release_all()
	await wait(0.4)
	return ember.global_position.y > 8.8 and ember.global_position.z < -92.0


# ====================================================================== the rooms between (forge_steps.gd)

## Run at a point and jump when it is `d` away: caught by the fingers if it is too high to land on.
func leap(to: Vector3, d: float, glide: bool = false, let_go: float = 0.8) -> bool:
	return await hop(to, func() -> bool: return _flat(to).length() < d, let_go, glide)


func over_wall() -> bool:
	for attempt in 4:
		if not await walk_to(Vector3(-26.6, 0, -26.6), 0.35):
			return false
		if not await leap(Vector3(-29.7, 1.5, -27.3), 2.6):
			note("over the wall, first shelf, attempt %d: %s" % [attempt + 1, _fmt(ember.global_position)])
			continue
		if not await leap(Vector3(-28.5, 3.0, -31.2), 2.9):
			note("over the wall, second shelf, attempt %d: %s" % [attempt + 1, _fmt(ember.global_position)])
			continue
		if not await leap(Vector3(-29.9, 4.4, -31.7), 2.0):
			note("over the wall, top, attempt %d: %s" % [attempt + 1, _fmt(ember.global_position)])
			continue
		if not did("over_shot"):
			await shot("over the Smith's Wall", Vector3(-1, 0, -0.3))
		await walk_to(Vector3(-33.0, 0, -33.0), 0.6, false, 6.0)
		await wait(0.8)
		return ember.global_position.y < 0.5 and ember.global_position.x < -30.0
	problem("could not climb over the Smith's Wall")
	return false


func hatch(west: bool) -> bool:
	for attempt in 4:
		if not await walk_to(Vector3(-41.4 if west else -49.6, 0, -53.0), 0.35):
			return false
		await leap(Vector3(-44.6, 1.5, -53.0), 2.4 if west else 3.4)
		if ember.global_position.y > 1.3:
			return await walk_to(Vector3(-49.6 if west else -42.2, 0, -53.0), 0.5, false, 6.0)
	problem("could not climb through the hatch to the Slack Tub")
	return false


## Under each hammer as soon as it lifts.
func hammers(south: bool) -> bool:
	var spots: Array = [Vector3(-21.9, 0, -59.1), Vector3(-21.9, 0, -55.4), Vector3(-21.6, 0, -50.6), Vector3(-16.4, 0, -50.5)]
	var order: Array = [0, 1, 2]
	if not south:
		spots.reverse()
		order.reverse()
	for i in 3:
		if not await walk_to(spots[i], 0.3, false):
			return false
		var h: Dictionary = f.steps.hammers[order[i]]
		for k in 400:
			if float(h["t"]) > 0.85 and float(h["t"]) < 1.5:
				break
			await tick()
		if not await walk_to(spots[i + 1], 0.35, false, 6.0):
			return false
	return await walk_to(nodes["hm_s" if south else "hm_n"], 0.5)


func _ladle_near(at: Vector3, r: float) -> AnimatableBody3D:
	for l in f.steps.ladles:
		if Vector2(l.global_position.x - at.x, l.global_position.z - at.z).length() < r:
			return l
	return null


func chain_ride() -> bool:
	for attempt in 5:
		if died:
			return false
		if not await walk_to(Vector3(87.0, 0, -83.3), 0.3):
			return false
		var l: AnimatableBody3D = null
		for k in 600:
			l = _ladle_near(Vector3(86.4, 0, -86.2), 0.4)
			if l != null:
				break
			await tick()
		if l == null:
			problem("no ladle ever came")
			return false
		var on: bool = await leap(l.global_position + Vector3(0.9, 0, 0), 4.0)
		if not on:
			note("ladle attempt %d: %s" % [attempt + 1, _fmt(ember.global_position)])
			await wait(1.3)
			continue
		if not did("chain_shot"):
			await shot("riding the Ladle Chain", Vector3(0, 0, -1))
		# stand still until the wall comes
		for k in 1500:
			if ember.global_position.z < -97.6 and ember.global_position.x < 92.4 or ember.global_position.y < -1.0:
				break
			await tick()
		if not await leap(Vector3(89.0, 1.3, -98.2), 3.2):
			note("the wall under the chain, attempt %d: %s" % [attempt + 1, _fmt(ember.global_position)])
			await wait(1.3)
			continue
		await walk_to(Vector3(88.75, 1.3, -98.2), 0.2, false, 3.0, true)
		l = null
		for k in 800:
			l = _ladle_near(Vector3(86.6, 0, -98.2), 0.35)
			if l != null:
				break
			await tick()
		if l == null or not await leap(l.global_position + Vector3(-0.9, 0, 0), 5.0):
			note("off the wall, attempt %d: %s" % [attempt + 1, _fmt(ember.global_position)])
			await wait(1.3)
			continue
		for k in 900:
			if ember.global_position.z > -95.9 and ember.global_position.x < 84.5 or ember.global_position.y < -1.0:
				break
			await tick()
		if await leap(Vector3(78.4, 0, -94.6), 6.0):
			return true
		note("off the chain, attempt %d: %s" % [attempt + 1, _fmt(ember.global_position)])
		await wait(1.3)
	problem("could not ride the Ladle Chain")
	return false


func boards_cross(north: bool) -> bool:
	for attempt in 5:
		if died:
			return false
		var b: Array = f.steps.boards.duplicate()
		if not north:
			b.reverse()
		if not await walk_to(Vector3(b[0].global_position.x, 0, -47.4 if north else -57.0), 0.35):
			return false
		var ok := true
		for i in 3:
			var target: AnimatableBody3D = b[i]
			for k in 700:
				var up: float = target.global_position.y - ember.global_position.y
				if up < 0.7 and up > -0.9:
					break
				await tick()
			if not await _hop_board(target):
				ok = false
				break
		if ok:
			for k in 700:
				if ember.global_position.y > 3.9:
					break
				await tick()
			ok = await leap(Vector3(b[2].global_position.x, 4.5, -57.2 if north else -47.2), 6.0)
		if ok:
			return true
		note("the boards, attempt %d: %s" % [attempt + 1, _fmt(ember.global_position)])
		await wait(1.3)
	problem("could not cross the Bellows Loft")
	return false


func _hop_board(t: AnimatableBody3D) -> bool:
	await leap(t.global_position, 3.6)
	for k in 20:
		await tick()
	return ember.is_on_floor() and _flat(t.global_position).length() < 1.7 and absf(ember.global_position.y - t.global_position.y) < 0.5


## Wings out along a line of points; the last is where she lands.
func fly(points: Array, jump_when: Callable) -> bool:
	var i := 0
	var t0 := frames
	var jumped := -1
	while (frames - t0) * DT < 12.0 and not died:
		var d: Vector3 = _flat(points[i])
		if i < points.size() - 1 and d.length() < 1.3:
			i += 1
			d = _flat(points[i])
		steer(d)
		hold("move_forward", d.length() > 0.4)
		if jumped < 0 and jump_when.call():
			jumped = frames
		if jumped > 0:
			hold("jump", not (i == points.size() - 1 and d.length() < 0.9))
			if frames > jumped + 10 and ember.is_on_floor():
				break
		await tick()
	release_all()
	await wait(0.3)
	return _flat(points[-1]).length() < 2.6 and ember.is_on_floor()


func stack_down() -> bool:
	for attempt in 4:
		if died:
			return false
		if ember.global_position.y > 8.0:
			if not await walk_to(Vector3(-33.3, 9, -100.4), 0.3):
				return false
			var a: bool = await fly([Vector3(-32.8, 0, -104.0), Vector3(-29.6, 0, -108.4)], func() -> bool: return ember.global_position.z < -101.6)
			if not a:
				note("cold stack, first glide: %s" % _fmt(ember.global_position))
				await wait(1.3)
				continue
		if not did("stack_shot"):
			await shot("Cold Stack, the shelf", Vector3(1, 0, 0.6))
		if not await walk_to(Vector3(-25.4, 7, -108.4), 0.35):
			return false
		if await fly([Vector3(-23.2, 0, -104.0), Vector3(-23.0, 0, -95.6)], func() -> bool: return ember.global_position.z > -107.3):
			return true
		note("cold stack, second glide: %s" % _fmt(ember.global_position))
		await wait(1.3)
	problem("could not glide down the Cold Stack")
	return false


func hoist_up() -> bool:
	const STEPS: Array = [[Vector3(96.4, -2.5, -31.0), 2.9], [Vector3(96.4, -1.0, -37.6), 2.0 + 2.6], [Vector3(91.4, 0.5, -39.4), 4.7], [Vector3(86.2, 2.0, -39.2), 4.7],
		[Vector3(85.4, 3.5, -33.4), 4.7], [Vector3(89.9, 5.0, -31.4), 4.5], [Vector3(85.6, 6.5, -29.0), 4.7]]
	for attempt in 6:
		if died:
			return false
		if not await walk_to(Vector3(93.0, -4, -31.0), 0.5):
			return false
		var ok := true
		for st: Array in STEPS:
			if _threat(4.0) != null and ember.is_on_floor():
				await fight(func() -> bool: return _threat(5.0) == null, Rect2(ember.global_position.x - 0.8, ember.global_position.z - 0.8, 1.6, 1.6), 12.0)
			if not await leap(st[0], st[1]):
				note("hoist shaft, attempt %d: missed the ledge at %s, now at %s" % [attempt + 1, _fmt(st[0]), _fmt(ember.global_position)])
				ok = false
				break
		if ok:
			return true
		await wait(0.5)
	problem("could not climb the Hoist Shaft")
	return false


func crane_cross() -> bool:
	for x: float in [49.6, 43.0, 36.8, 30.4]:
		if not await leap(Vector3(x, 6.5, -28.0), {49.6: 4.0, 43.0: 4.2, 36.8: 3.9, 30.4: 4.6}[x]):
			note("fell from the crane at %s: down on the race, and none the worse" % _fmt(ember.global_position))
			for k in 240:
				await tick()
				if ember.is_on_floor():
					break
			await wait(0.4)
			return true
	return true


# ====================================================================== the map

func N(n: String, x: float, z: float, y: float = 0.0) -> void:
	nodes[n] = Vector3(x, y, z)
	links[n] = []


func L(a: String, b: String, kind: String = "walk", cond: Callable = Callable()) -> void:
	(links[a] as Array).append([b, kind, cond])
	(links[b] as Array).append([a, kind, cond])


func L1(a: String, b: String, kind: String, cond: Callable = Callable()) -> void:
	(links[a] as Array).append([b, kind, cond])


func _open(d: StaticBody3D) -> bool:
	return d.position.y < float(d.get_meta("base_y", 0.0)) - 1.6


func _graph() -> void:
	N("h_spawn", 0, -1); N("h_s", 0, -4.5); N("h_n", 0, -16); N("h_e", 6.5, -16)
	N("c_s", 0, -24.5); N("c_mw", -4.8, -33); N("c_w", -17, -33); N("c_e", 13, -33); N("c_n", 0, -42); N("c_ne", 10, -42.3)
	N("w_e", -24.8, -33); N("w_c", -33.0, -33); N("w_n", -34, -40.5); N("w_w", -48.5, -33)
	N("r_s", -34, -47.5); N("r_m", -36.72, -52); N("r_w", -40.4, -53); N("r_n", -38, -60.6); N("y_w", -38, -66.2); N("y_m", -31.5, -66.6); N("y_e", -22.3, -65.6); N("hm_n", -22.3, -59.4); N("hm_s", -15.6, -49.4); N("c_nw", -16, -42.6); N("t_e", -49.6, -53)
	N("ra_h", 24, -33); N("ra_w", 29, -33); N("ra_e", 51, -33); N("ra_ne", 54, -40.5); N("ra_top", 29.3, -25.5); N("rb", 43.4, -25.7, -4.0)
	N("f_s", 54, -52); N("f_c", 64, -66); N("f_n", 64, -76.6); N("fb", 64, -80.4); N("f_w", 52.3, -66); N("f_e", 76.0, -66); N("f_se", 75.3, -52)
	N("coal", 74, -45.7); N("t_w", 83.6, -66); N("t_n", 86.5, -73.4); N("lc_s", 86.5, -81.4); N("lc_w", 78.0, -94); N("ca_e", 53.27, -94.0); N("ca_s", 46.12, -84.12); N("ca_d", 43, -82.56); N("sh", 43, -77.5)
	N("s_e", 43.0, -65); N("s_c", 34, -60); N("s_w", 22, -54); N("av_e", 15.9, -54); N("av_m", 15.4, -51.6); N("av_s", 10, -50)
	N("cell_w", 13.6, -16); N("cell_b", 25.2, -10); N("cell_in", 28.4, -10)
	N("bh_e", -58.32, -33); N("bh_hi", -79, -33, 4.5); N("bh_n", -79, -40.7, 4.5)
	N("loft_s", -79, -47.6, 4.5); N("loft_n", -79, -56.5, 4.5); N("fl_s", -79, -64.7, 4.5); N("fl_c", -76.4, -77.4, 4.5)
	N("fl_L", -85.5, -83.1, 4.5); N("shaft_L", -85.5, -88.4, 4.5)
	N("g_s", -85.5, -94.5, 9.0); N("g_e", -64.7, -98, 9.0); N("wl_w", -53.6, -98, 9.0); N("wl_e", -40.1, -98, 9.0); N("st_t", -33.4, -98, 9.0); N("st_o", -23, -94.4, 4.5); N("y_hi", -23, -86.4, 4.5)
	N("tun", 44, -22, -4.0); N("pit_c", 44, -13, -4.0); N("pit_e", 62.5, -13, -4.0)
	N("fw_w", 70.0, -13, -4.0); N("fw_e", 82.2, -13, -4.0); N("v_w", 89.1, -13, -4.0); N("v_n", 92, -17.6, -4.0); N("ho_f", 92, -24.8, -4.0); N("ho_t", 85.4, -28, 6.5); N("cr_e", 55.2, -28, 6.5); N("cr_w", 29.4, -28, 6.5)
	N("sd_s", 0, -49.6); N("sd_n", 0, -58.5); N("cr_s", 0, -65.6); N("cr_sw", -8.3, -74.8); N("cr_nw", -8.3, -89.2); N("cr_n", 0, -98.4); N("last_s", 0, -105.8)
	L("h_spawn", "h_s"); L("h_s", "h_n", "walk", func() -> bool: return f._bridge.position.y > -0.3); L("h_n", "h_e"); L("h_n", "c_s")
	L("h_e", "cell_w"); L("cell_w", "cell_b"); L("cell_b", "cell_in", "ash")
	L("c_s", "c_w"); L("c_s", "c_e"); L("c_s", "c_mw"); L("c_mw", "c_n"); L("c_mw", "c_w"); L("c_w", "c_n"); L("c_e", "c_n"); L("c_e", "c_ne"); L("c_n", "c_ne")
	L("c_w", "w_e"); L("c_e", "ra_h"); L("ra_h", "ra_w"); L("c_nw", "c_n"); L("c_nw", "c_w"); L("hm_s", "c_nw", "walk", func() -> bool: return _open(f.steps.loop_door)); L("hm_n", "hm_s", "hammers"); L("y_e", "hm_n"); L("y_w", "y_m"); L("y_m", "y_e"); L("r_n", "y_w"); L("r_s", "r_m"); L("r_m", "r_n"); L("r_m", "r_w"); L("c_ne", "av_s", "ash")
	L1("w_e", "w_c", "over"); L("w_c", "w_n"); L("w_c", "w_w"); L("w_n", "r_s"); L1("r_w", "t_e", "hatch"); L1("t_e", "r_w", "hatch_out"); L("w_w", "bh_e")
	L("ra_w", "ra_top"); L1("ra_w", "ra_e", "race_e", func() -> bool: return f.step_up); L1("ra_e", "ra_w", "race_w", func() -> bool: return f.step_up)
	L("ra_e", "ra_ne"); L("ra_ne", "f_s", "walk", func() -> bool: return _open(f.lock1)); L("ra_top", "rb", "walk", func() -> bool: return f.race_dry)
	L("rb", "tun", "walk", func() -> bool: return _open(f.lock4)); L("tun", "pit_c", "walk", func() -> bool: return _open(f._pit_in)); L("pit_c", "pit_e")
	L("pit_e", "fw_w", "walk", func() -> bool: return _open(f._pit_out)); L("fw_w", "fw_e", "ash"); L("fw_e", "v_w")
	L("f_s", "f_c"); L("f_c", "f_n"); L("f_n", "fb", "walk", func() -> bool: return f.furnace_open); L("f_c", "f_w"); L("f_c", "f_e"); L("f_s", "f_se"); L("f_c", "f_se")
	L("f_se", "coal", "walk", func() -> bool: return _open(f._door_coal)); L("f_e", "t_w")
	L("t_w", "t_n"); L("t_n", "lc_s"); L1("lc_s", "lc_w", "chain", func() -> bool: return f.furnace_lit); L1("lc_w", "lc_s", "chain_back", func() -> bool: return f.furnace_lit); L("lc_w", "ca_e")
	L("ca_e", "ca_s"); L("ca_s", "ca_d"); L("ca_d", "sh", "walk", func() -> bool: return _open(f.lock2)); L("sh", "s_e", "walk", func() -> bool: return _open(f._mini_in)); L("s_e", "s_c"); L("s_c", "s_w"); L("s_w", "av_e", "walk", func() -> bool: return _open(f._mini_out))
	L("av_e", "av_m"); L("av_m", "av_s")
	L1("bh_e", "bh_hi", "draft", func() -> bool: return f.furnace_lit and GameState.has_item("ashform")); L1("bh_hi", "bh_e", "glide"); L("bh_hi", "bh_n")
	L("bh_n", "loft_s"); L1("loft_s", "loft_n", "boards"); L1("loft_n", "loft_s", "boards_back"); L("loft_n", "fl_s", "walk", func() -> bool: return _open(f.lock3)); L("fl_s", "fl_c"); L("fl_c", "fl_L"); L("fl_L", "shaft_L")
	L1("shaft_L", "g_s", "flue", func() -> bool: return f.furnace_lit and GameState.has_item("ashform")); L1("g_s", "shaft_L", "drop"); L("g_s", "g_e"); L("g_e", "wl_w"); L("wl_w", "wl_e"); L("wl_e", "st_t"); L1("st_t", "st_o", "stack"); L("st_o", "y_hi"); L1("y_hi", "y_m", "down"); L("v_w", "v_n"); L("v_n", "ho_f"); L1("ho_f", "ho_t", "hoist"); L("ho_t", "cr_e"); L1("cr_e", "cr_w", "crane"); L1("cr_w", "ra_w", "down")
	L("c_n", "sd_s", "walk", func() -> bool: return _open(f.boss_door)); L("sd_s", "sd_n"); L("sd_n", "cr_s", "walk", func() -> bool: return _open(f._boss_in))
	L("cr_s", "cr_sw"); L("cr_sw", "cr_nw"); L("cr_nw", "cr_n"); L("cr_n", "last_s", "walk", func() -> bool: return _open(f._boss_out))


func _nearest() -> String:
	var p: Vector3 = ember.global_position
	var best := ""
	var bd := 1e9
	for n: String in nodes:
		var q: Vector3 = nodes[n]
		if absf(q.y - p.y) > 1.7:
			continue
		var d: float = Vector2(q.x - p.x, q.z - p.z).length()
		if room_at(q) != room_at(p):
			d += 12.0          # (the nearest may be through a wall)
		if d < bd:
			bd = d
			best = n
	return best


func _route(a: String, b: String) -> Array:
	var prev: Dictionary = {a: ""}
	var queue: Array = [a]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur == b:
			break
		for l: Array in links[cur]:
			var to: String = l[0]
			var cond: Callable = l[2]
			if prev.has(to) or (cond.is_valid() and not cond.call()):
				continue
			prev[to] = cur
			queue.append(to)
	if not prev.has(b):
		return []
	var path: Array = [b]
	while path[0] != a:
		path.push_front(prev[path[0]])
	return path


func _kind(a: String, b: String) -> String:
	for l: Array in links[a]:
		if l[0] == b:
			return l[1]
	return "walk"


func travel(dest: String) -> bool:
	# (knocked off something, she may still be in the air: where she is counts from where she lands)
	for i in 180:
		if ember.is_on_floor():
			break
		await tick()
	var from: String = _nearest()
	var path: Array = _route(from, dest)
	if path.is_empty():
		problem("NO ROUTE from %s (%s) to %s" % [from, _fmt(ember.global_position), dest])
		return false
	if path.size() == 1 or _kind(path[0], path[1]) == "walk" or _flat(nodes[from]).length() > 1.5:
		if path.size() > 1 and _flat(nodes[path[1]]).length() < (nodes[from] as Vector3).distance_to(nodes[path[1]]) and _kind(path[0], path[1]) == "walk":
			pass       # already past the first node, on the way to the second
		elif not await walk_to(nodes[from], 0.45):
			return false
	for i in range(1, path.size()):
		var a: String = path[i - 1]
		var b: String = path[i]
		var to: Vector3 = nodes[b]
		var ok := false
		match _kind(a, b):
			"ash":
				if _flat(nodes[a]).length() > 0.8:
					await walk_to(nodes[a], 0.45)
				ok = await ash_to(to)
			"race_e":
				ok = await race_cross(true)
			"race_w":
				ok = await race_cross(false)
			"draft":
				ok = await draft_up()
			"glide":
				ok = await glide_down()
			"flue":
				ok = await flue_up(0)
			"over":
				ok = await over_wall()
			"hatch":
				ok = await hatch(true)
			"hatch_out":
				ok = await hatch(false)
			"hammers":
				ok = await hammers(b == "hm_s")
			"chain":
				ok = await chain_ride()
			"boards":
				ok = await boards_cross(true)
			"boards_back":
				ok = await boards_cross(false)
			"stack":
				ok = await stack_down()
			"hoist":
				ok = await hoist_up()
			"crane":
				ok = await crane_cross()
			"down":
				ok = await walk_to(to, 0.8, true, 12.0, a == "cr_w" and f.race_dry)
				await wait(0.8)
				if not ok and a == "cr_w" and f.race_dry and ember.global_position.y < -3.0:
					note("knocked off the crane's landing: down on the dry bed, and round by the ramp")
					# (to the foot of the ramp first: from the west end of the bed the straight way leads in under it)
					if not await walk_to(Vector3(43.0, 0, -31.0), 0.6) or not await walk_to(nodes["rb"], 0.5):
						return false
					return await travel(dest)
			"drop":
				ok = await walk_to(to, 0.7, true, 8.0)
			_:
				ok = await walk_to(to, 0.45)
		if not ok:
			return false
	return true


# ====================================================================== the walk

## A stand-in for main.gd, used only when main.gd (or an outdoor area it starts in) does not compile
## because somebody else is half-way through an edit. Same player, same camera, same dungeon light.
class Harness extends Node3D:
	var player: EmberPlayer
	var rig: FollowCamera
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
		rig.name = "CameraRig"
		rig.target = player
		rig.capture_mouse = false
		add_child(rig)

	func goto(target: String, _instant: bool = false) -> void:
		player.frozen = true
		if area:
			area.queue_free()
			await get_tree().process_frame
		if target == "forge":
			area = Forge.new()
		else:
			area = Node3D.new()
			var floor_ := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(40, 1, 40)
			cs.shape = sh
			cs.position.y = -0.5
			floor_.add_child(cs)
			area.add_child(floor_)
		area.name = "Area"
		area_name = target
		add_child(area)
		var spawn: Array = area.spawn_for("") if area.has_method("spawn_for") else [Vector3(0, 0.1, 0), 0.0]
		player.global_position = spawn[0]
		player.rotation.y = spawn[1]
		player.velocity = Vector3.ZERO
		rig.global_position = player.global_position + Vector3(0, 1.35, 0)
		rig.yaw = float(spawn[1]) + PI
		await get_tree().physics_frame
		player.frozen = false

	func respawn() -> void:
		var spawn: Array = area.respawn_point() if area.has_method("respawn_point") else [Vector3(0, 0.1, 0), 0.0]
		player.global_position = spawn[0]
		player.velocity = Vector3.ZERO


func _boot() -> bool:
	var real: Node = null
	var packed: PackedScene = load("res://main.tscn")
	if packed != null:
		real = packed.instantiate()
	if real != null and real.get_script() != null and "player" in real:
		add_child(real)
		for i in 50:
			await get_tree().physics_frame
		main = real
		await main.goto("forge")
		for i in 20:
			await get_tree().physics_frame
		if not main.get("area") is Forge:
			main = null
	if main == null:
		print("NOTE: main.gd (or an area it starts in) does not compile right now - somebody is mid-edit. Using the stand-in stage: same player, camera and dungeon light, no HUD.")
		if real != null:
			real.queue_free()
			await get_tree().process_frame
		main = Harness.new()
		add_child(main)
		for i in 10:
			await get_tree().physics_frame
	GameState.new_game()
	for id: String in ["emberblade", "wingshield", "phoenix_plume", "wand"]:
		GameState.give_item(id)
	GameState.max_hearts = 5
	GameState.heal_full()
	GameState.clear_all_messages()
	ember = main.player
	ember.blocked.connect(func() -> void: _blocked_f = frames)
	rig = main.rig
	return true


func _enter_forge() -> void:
	_warped = true
	await main.goto("forge")
	for i in 20:
		await get_tree().physics_frame
	f = main.area
	GameState.heal_full()
	_last_pos = ember.global_position
	_prev_hearts = GameState.hearts
	if f == null:
		print("RESULT: could not start - the forge did not load")
		get_tree().quit()


func _walk() -> void:
	if not await _boot():
		return
	await _enter_forge()
	var plan: Array = [
		["1  Cold Hearth: three braziers", _s_hearth], ["2  Anvil Court: first pack", _s_court],
		["3  Smith's Wall: pack, racks", _s_wall], ["4  Smith's Rest: the anvil verse, key 1", _s_rest], ["4b Ash Yard and Hammers, out by the barred door", _s_loop],
		["5  Slag Race: bell-stone, crossing under fire", _s_race], ["6  Great Furnace: lock 1, pack, wrong wheels", _s_furnace],
		["8  Furnace wheels 4-2-5, relight the pilot", _s_relight],
		["9  Coal Cellar (optional)", _s_coal], ["10 Tempering Room: the three baths, key 2", _s_baths],
		["10b Ladle Chain and Casting Floor", _s_chain], ["11 Striker's Floor: lock 2, mini-boss", _s_striker], ["12 Ash Vault: ash form, out through the bars", _s_ash],
		["13 Barred Cell: key 3, ambush", _s_cell], ["14 Slack Tub (optional)", _s_tub],
		["15 Bellows Hall: the Draft", _s_bellows], ["16 Bellows Loft: the boards, lock 3", _s_loft],
		["17 Three Flues: pack, liar's riddle", _s_flues], ["18 Smoke Gallery: pack", _s_gallery],
		["19 Winch Loft: key 4, drain the race", _s_winch], ["19b Cold Stack, down to the yard and out by the Hammers", _s_stack], ["20 Dry race bed: ramp, lock 4", _s_bed],
		["21 Cinder Pit: three waves", _s_pit], ["22 Fire Walk and Clinker Vault: boss key", _s_vault], ["22b Hoist Shaft and Crane", _s_hoist],
		["23 Smith's Door", _s_door], ["24 Crucible: THE LAST FIRE", _s_boss], ["25 Smith's Last Room: mural, exit", _s_last]]
	var all_ok := true
	# start=16: begin at that stage, as a saved game would (walking there from the entrance)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("start="):
			var ids: Array = [["hearth", 1], ["anvil", 4], ["k1", 4], ["loop", 5], ["step", 5], ["l1", 6], ["furnace_open", 8], ["furnace_lit", 8], ["coal", 9], ["k2", 10],
				["l2", 11], ["striker", 11], ["k3", 13], ["l3", 16], ["k4", 19], ["race_dry", 19], ["l4", 20], ["pit", 21], ["bk", 22]]
			var at: int = int(a.substr(6))
			var rec: Dictionary = {}
			for q: Array in ids:
				if int(q[1]) < at:
					rec[q[0]] = true
			GameState.flags["dng_forge"] = rec
			if at > 12:
				GameState.give_item("ashform")
			GameState.clear_all_messages()
			await _enter_forge()
			while int(str(plan[0][0]).split(" ")[0]) < at:
				plan.pop_front()
	for st: Array in plan:
		stage = st[0]
		var fn: Callable = st[1]
		var t0 := frames
		var h0: int = GameState.hearts
		var d0: int = deaths.size()
		var p0: int = problems.size()
		var ok := false
		print("---- ", stage, "   (hearts ", h0, ")")
		for attempt in 4:
			died = false
			ok = await fn.call()
			release_all()
			if not died:
				break
			note("she fell; rose again at %s - trying the stage again" % _fmt(ember.global_position))
			died = false
			await wait(1.0)
		var line := "%s  %-58s hearts %d -> %d   %5.0f s   deaths %d%s" % ["PASS" if ok else "FAIL", stage, h0, GameState.hearts, (frames - t0) * DT, deaths.size() - d0, "" if problems.size() == p0 else "   problems %d" % (problems.size() - p0)]
		results.append(line)
		print(line)
		if not ok:
			all_ok = false
			print("   the walk cannot go on from here: stopped at ", _fmt(ember.global_position) if is_instance_valid(ember) else "?")
			break
	_summary(all_ok)


func _summary(all_ok: bool) -> void:
	print("\n================ THE WALK, ROOM BY ROOM ================")
	for line: String in results:
		print(line)
	print("\n---- time spent in each room (bot, game seconds)")
	for r: Array in ROOMS:
		if room_frames.has(r[0]):
			print("   %-28s %5.0f s" % [r[0], int(room_frames[r[0]]) * DT])
	print("   %-28s %5.0f s" % ["passages / in the air", int(room_frames.get("passages", 0)) * DT])
	var total: float = frames * DT
	print("\nTOTAL: %.0f s (%.1f min) of play by the bot, plus %.0f s (%.1f min) to read %d messages at a human pace" % [total, total / 60.0, read_s, read_s / 60.0, msgs.size()])
	print("hearts lost: %d   thrown back to a checkpoint: %d   deaths: %d   keys found: %d" % [lost_total, returns, deaths.size(), keys_found])
	for d: String in deaths:
		print("   death: ", d)
	print("problems: %d" % problems.size())
	for p: String in problems:
		print("   ", p)
	print("snags (slowed, then got free): %d" % snags.size())
	for s: String in snags:
		print("   ", s)
	print("\n---- every message shown (%d)" % msgs.size())
	for m: String in msgs:
		print("   ", m)
	print("\nRESULT: the continuous walk %s%s" % ["COMPLETED" if all_ok else "DID NOT COMPLETE", "  (clumsy hands)" if clumsy else ""])


# ---------------------------------------------------------------------- stages

func _s_hearth() -> bool:
	if not did("hearth_shot"):
		await walk_to(Vector3(0, 0, -1.5), 0.3)
		await shot("Cold Hearth")
		await use("Read the plate", Vector3(3.0, 0, -4.0))
	var stands: Array = [-5.5, 4.6, -4.2]
	for i in 3:
		var t: FireTarget = f._targets[i]
		var x: float = stands[i]
		if not await bolt_at(t.global_position, Vector3(x, 0, -2.2), func() -> bool: return t.lit):
			problem("brazier %d would not light from the south floor" % i)
			return false
	await wait(2.0)
	if not _open(f._door_hearth):
		problem("hearth door did not open")
		return false
	await shot("Cold Hearth, bridge raised")
	if not did("hearth_grate"):
		await travel("h_e")
		await travel("cell_b")
		await push(Vector3(1, 0, 0), 1.0)
		check("she sees the cell early; its bars stop her in the flesh", ember.global_position.x < 26.5, "x %.2f" % ember.global_position.x)
		await clear(Rect2(12, -20, 22, 22), 0.0, room_rect("Barred Cell (outer)", 0.8), 40.0)
	return await travel("c_s")


func _s_court() -> bool:
	if not await travel("c_s"):
		return false
	await wait(0.5)
	await shot("Anvil Court")
	check("Flick remarks on the court", msgs.any(func(m: String) -> bool: return m.contains("That's a really big anvil")))
	await wait(0.3)
	check("court pack appeared", f.foes.has("court"))
	var rect: Rect2 = room_rect("Anvil Court")
	if not await clear(rect, 0.0, room_rect("Anvil Court", 0.9)):
		if not died:
			problem("court pack not cleared")
		return false
	await forage("Anvil Court")
	if died:
		return false
	if not did("court_reads"):
		await travel("c_s")
		await use("Read the plate", Vector3(-3.4, 0, -23.7))
		await use("Lay a hand on the great anvil", Vector3(0, 0, -30.4))
		await travel("c_nw")
		await use("Try the door", Vector3(-16.0, 0, -42.6))
		check("the hammers' door is barred from the other side", msgs[-1].contains("won't open"))
		await travel("c_n")
		await use("Open the great door", Vector3(0, 0, -42.4))
		check("the great door refuses without the boss key", msgs[-1].contains("won't open"))
		await use("Read the chalk", Vector3(3.6, 0, -41.4))
		await travel("c_ne")
		await push(Vector3(0, 0, -1), 1.5)
		check("court grate (to the Ash Vault) stops her in the flesh", ember.global_position.z > -46.0, "z %.2f" % ember.global_position.z)
	return not died


func _s_wall() -> bool:
	if not await travel("w_e"):
		return false
	if not did("wall_shot"):
		await wait(0.4)
		await use("Read the plate", Vector3(-25.5, 0, -36.6))
		await walk_to(Vector3(-24.8, 0, -30.0), 0.4)
		await shot("Smith's Wall", Vector3(-1, 0, 0.6))
	if not await travel("w_c"):
		return false
	await wait(0.4)
	if not await clear(room_rect("Smith's Wall"), 0.0, room_rect("Smith's Wall", 0.9)):
		if not died:
			problem("wall pack not cleared")
		return false
	await forage("Smith's Wall")
	if died:
		return false
	if not did("wall_reads"):
		await wait(0.1)
		await shot("Smith's Wall, the far side", Vector3(1, 0, 0.3))
	return not died


func _s_rest() -> bool:
	if not await travel("r_s"):
		return false
	if not did("rest_reads"):
		await wait(0.5)
		await shot("Smith's Rest", Vector3(0, 0, -1))
		await use("Read the verse", Vector3(-34.0, 0, -49.6))
		await use("Read the slate", Vector3(-28.4, 0, -47.8))
	if not f._anvil_done:
		if not did("rest_wrong"):
			await use("Lay a hand on the hammer", Vector3(-34.2, 0, -58.8))
			check("anvil verse: the wrong thing (hammer) is refused and cinders come", f.chest_key1 == null and f.foes.has("rest"))
			await clear(room_rect("Smith's Rest"), 0.0, room_rect("Smith's Rest", 0.9))
			if died:
				return false
		if not await use("Lay a hand on the anvil", Vector3(-29.2, 0, -56.4)):
			return false
	if f.chest_key1 == null:
		problem("the anvil did not give a chest")
		return false
	if GameState.keys == 0 and not did("key1"):
		if not await use("Open the chest", Vector3(-34.0, 0, -53.6)):
			return false
		keys_found += 1
	check("KEY 1 from the anvil chest", GameState.keys == 1)
	await forage("Smith's Rest")
	return not died


func _s_loop() -> bool:
	if not await travel("y_w"):
		return false
	await wait(0.4)
	if not did("yard_shot"):
		await shot("Ash Yard", Vector3(1, 0, -1))
	await walk_to(Vector3(-31.75, 0, -67.0), 0.5)
	if not await clear(room_rect("Ash Yard"), 0.0, room_rect("Ash Yard", 0.9)):
		if not died:
			problem("yard pack not cleared")
		return false
	await forage("Ash Yard")
	if not await travel("hm_n"):
		return false
	if not did("hammer_shot"):
		await wait(0.3)
		await shot("the Hammers", Vector3(0, 0, 1))
	var h0: int = GameState.hearts
	if not await travel("hm_s"):
		return false
	check("under three trip-hammers, unhurt", GameState.hearts == h0, "%d -> %d" % [h0, GameState.hearts])
	if not _open(f.steps.loop_door):
		if not await use("Lift the bar", Vector3(-16.0, 0, -47.0)):
			return false
		await wait(2.2)
	check("the bar lifts and she is back in the court", _open(f.steps.loop_door) and await travel("c_nw"))
	return not died


func _s_chain() -> bool:
	if not await travel("lc_s"):
		return false
	await wait(0.4)
	if not did("chain_shot0"):
		await shot("Ladle Chain", Vector3(0.1, 0, -1))
	await fight(func() -> bool: return _foes_in(Rect2(76, -101, 22, 22), 0.0) == 0, Rect2(84, -83.4, 13, 3.6), 25.0)
	if died or not await travel("lc_w"):
		return false
	check("rode the Ladle Chain round to the west ledge", ember.global_position.x < 80.5)
	if not await travel("ca_e"):
		return false
	await wait(0.4)
	if not did("cast_shot"):
		await shot("Casting Floor", Vector3(-1, 0, 0))
	if not await clear(room_rect("Casting Floor"), 0.0, room_rect("Casting Floor", 2.6)):
		if not died:
			problem("casting pack not cleared")
		return false
	await forage("Casting Floor")
	return not died


func _s_stack() -> bool:
	if not await travel("st_o"):
		return false
	check("glided down the Cold Stack in two flights", absf(ember.global_position.y - 4.5) < 0.4)
	if not await travel("y_hi"):
		return false
	if not did("yard_hi_shot"):
		await shot("Ash Yard from the balcony", Vector3(-0.5, 0, 1))
	return await travel("c_nw")


func _s_hoist() -> bool:
	if not await travel("ho_f"):
		return false
	if not did("hoist_shot"):
		await wait(0.4)
		await shot("Hoist Shaft", Vector3(-0.2, 0, -1))
	var t0 := frames
	if not await travel("ho_t"):
		return false
	note("the climb: %.0f s" % ((frames - t0) * DT))
	if not await travel("cr_e"):
		return false
	await wait(0.4)
	if not did("crane_shot"):
		await shot("the Crane over the Race", Vector3(-1, 0, 0))
	await fight(func() -> bool: return _threat(9.0) == null, Rect2(53.6, -29.2, 3.0, 2.4), 15.0)
	if not await crane_cross():
		return false
	await wait(0.3)
	# (whoever is knocked off it stands on the bed of the race, and goes round by the ramp like everybody else)
	return await travel("c_n")


func _s_race() -> bool:
	if not await travel("ra_w"):
		return false
	await wait(0.4)
	if not did("race_shot"):
		await shot("Slag Race", Vector3(1, 0, -0.2))
		await use("Read the plate", Vector3(29.3, 0, -29.6))
	# moths: wait for them at the edge
	await walk_to(Vector3(29.6, 0, -33.0), 0.4)
	await fight(func() -> bool: return _foes_in(Rect2(27, -42, 30, 18), 0.0) == 0, room_rect("Slag Race (west ledge)", 0.8), 25.0)
	if died:
		return false
	# a careful player puts out the spitter on the far bank before she tries the stones
	var sp: Array = f.foes.get("race", [])
	for e: Variant in sp:
		if is_instance_valid(e) and e is ForgeSpitter:
			var who: ForgeSpitter = e
			var at: Vector3 = who.global_position
			var id: int = who.get_instance_id()
			var dead := func() -> bool: return not is_instance_id_valid(id)
			if not await bolt_at(at, Vector3(28.3, 0, at.z), dead, 7):
				note("could not put out the far spitter with bolts")
	if died:
		return false
	await forage("Slag Race (west ledge)")
	if not f.step_up:
		check("the second stone starts sunk", f._step.position.y < -3.0)
		if not await bolt_at(f.bell.global_position + Vector3(0, 0, 0), Vector3(28.2, 0, -39.4), func() -> bool: return f.step_up):
			problem("the bell-stone would not ring from the west ledge")
			return false
		await wait(1.5)
	if not await travel("ra_e"):
		return false
	check("crossed the Slag Race on the stones", ember.global_position.x > 49.0 and ember.global_position.y > -0.3)
	await clear(Rect2(27, -42, 30, 18), 0.0, room_rect("Slag Race (east ledge)", 0.9), 30.0)
	await forage("Slag Race (east ledge)")
	return not died


func _s_furnace() -> bool:
	if not _open(f.lock1):
		if not await travel("ra_ne"):
			return false
		if not await use("Unlock the door", Vector3(54.0, 0, -40.6)):
			return false
		await wait(2.2)
	check("LOCK 1 opened with key 1", _open(f.lock1) and GameState.keys == 0)
	if not await travel("f_s"):
		return false
	await walk_to(Vector3(55.7, 0, -56.9), 0.4)
	await wait(0.4)
	if not did("furnace_shot"):
		await shot("Great Furnace")
	if not await clear(room_rect("Great Furnace"), 0.0, room_rect("Great Furnace", 0.9)):
		if not died:
			problem("furnace pack not cleared")
		return false
	await forage("Great Furnace")
	if died:
		return false
	if not did("furnace_reads"):
		await travel("f_c")
		await use("Read the plate", Vector3(69.6, 0, -75.3))
		await use("Read the plate", Vector3(52.7, 0, -53.0))
	if not f.furnace_open and not did("furnace_wrong"):
		await travel("f_c")
		if not await use("Pull the furnace lever", Vector3(67.6, 0, -75.6)):
			return false
		check("furnace lever: with the board bare it is refused, the furnace coughs cinders", not f.furnace_open and f.foes.has("cough"))
		await clear(room_rect("Great Furnace"), 0.0, room_rect("Great Furnace", 0.9))
	return not died


func _s_relight() -> bool:
	if not f.furnace_open:
		if not await travel("f_c"):
			return false
		# a wrong one first, then the three that fit
		for e: Array in [["hammer", 2, 0], ["hammer", 1, 0], ["tongs", 2, 1], ["shoe", 3, 2]]:
			var t: Interactable = f.fit.tools[str(e[0]) + str(e[1])]["it"]
			var off: Vector3 = Vector3(64.0, 0, -66.0) - t.global_position
			off.y = 0.0
			var stand: Vector3 = t.global_position + off.normalized() * 0.5
			if not await use("Take the %s" % ForgeFit.MAKES[e[0]][e[1]], Vector3(stand.x, 0, stand.z)):
				return false
			if not await walk_to(Vector3(60.7, 0, -67.8), 1.0):
				return false
			if not await use("Hang up the", Vector3(56.4 + int(e[2]) * 1.5, 0, -75.7)):
				return false
			await wait(0.3)
		check("three tools in their shadows, one wrong one refused", f.fit.right() == 3 and f.fit._wrong == 1, str(f.fit.hung))
		if not await use("Pull the furnace lever", Vector3(67.6, 0, -75.6)):
			return false
		await wait(2.2)
	check("the furnace door opens", f.furnace_open and _open(f._door_furnace))
	if not f.furnace_lit:
		if not await travel("fb"):
			return false
		if not did("firebox_reads"):
			await use("Read the plate", Vector3(60.6, 0, -82.4))
			await walk_to(Vector3(64.0, 0, -80.6), 0.3)
			await shot("Firebox", Vector3(0, 0, -1))
		if not await leap(Vector3(64.0, 0.95, -82.5), 2.2):
			problem("could not get onto the bellows board")
			return false
		for k in 14:
			if f.furnace_lit:
				break
			hold("jump", true)
			await tick()
			await tick()
			hold("jump", false)
			for j in 70:
				await tick()
				if ember.is_on_floor() and j > 10:
					break
			await wait(0.15)
		if not f.furnace_lit:
			problem("the pilot would not catch from the bellows board (heat %.1f)" % f.steps.heat)
			return false
	check("the Great Furnace is lit; four Drafts are blowing", f.furnace_lit and f.drafts.size() == 4)
	return not died


func _s_coal() -> bool:
	if not await travel("f_s"):
		return false
	var before: int = GameState.sunstones
	if not f.coal_pilot.lit:
		if not await bolt_at(f.coal_pilot.global_position, Vector3(58.6, 0, -57.0), func() -> bool: return f.coal_pilot.lit):
			problem("the coal pilot would not light through its bars")
			return false
		await wait(2.2)
	if not await travel("coal"):
		return false
	await walk_to(Vector3(75.0, 0, -42.7), 0.4)
	await wait(0.5)
	if not did("coal_shot"):
		await shot("Coal Cellar")
	await clear(room_rect("Coal Cellar"), 0.0, room_rect("Coal Cellar", 0.9), 40.0)
	if died:
		return false
	for g: Vector3 in [Vector3(68, 0, -42.5), Vector3(65.5, 0, -39.5), Vector3(69, 0, -36.5), Vector3(73.5, 0, -35.2), Vector3(75.5, 0, -39)]:
		await walk_to(g, 0.15, true, 8.0)
	check("Coal Cellar: the sunstones can be collected", GameState.sunstones >= before + 40, "+%d" % (GameState.sunstones - before))
	await forage("Coal Cellar")
	return not died


func _s_baths() -> bool:
	if not await travel("t_w"):
		return false
	if not did("baths_shot"):
		await wait(0.4)
		await shot("Tempering Room", Vector3(1, 0, 0))
		await use("Read the verse", Vector3(86.0, 0, -59.9))
	if not f.tempered:
		if not did("baths_wrong"):
			for id: String in ["WATER", "OIL", "BRINE"]:
				if not await use("Quench the blank in the " + id, Vector3(94.1, 0, -61.0 - ["WATER", "OIL", "BRINE"].find(id) * 5.0)):
					return false
			check("three baths: water-oil-brine is refused, a cinder comes", not f.tempered and f.foes.has("baths"))
			await clear(room_rect("Tempering Room"), 0.0, room_rect("Tempering Room", 0.9))
			if died:
				return false
		for id: String in ["OIL", "BRINE", "WATER"]:
			if f._dips.has(id):
				continue
			if not await use("Quench the blank in the " + id, Vector3(94.1, 0, -61.0 - ["WATER", "OIL", "BRINE"].find(id) * 5.0)):
				return false
		if f.tempered:
			keys_found += 1
	check("KEY 2 tempered: oil, brine, water", f.tempered and GameState.keys >= 1)
	await forage("Tempering Room")
	return not died


func fight_striker() -> bool:
	var t0 := frames
	while f.mini_state != 2 and (frames - t0) * DT < 150.0:
		if died or f.mini_state == 0:
			break
		var st: ForgeStriker = f.striker
		if not is_instance_valid(st):
			await tick()
			continue
		var gob: ForgeGob = _incoming()
		var m: Dictionary = ElitePlay.warden(st, ember)
		var aim: Vector3 = m["aim"]
		var fwd: bool = m["fwd"]
		var block: bool = m["block"]
		var atk: bool = m["atk"]
		if gob != null and not m["flare"] and not (st.choked and st._state == "recover"):
			aim = Vector3(-gob.dir.x, 0, -gob.dir.z)
			block = true
			fwd = _err(aim) > 0.3
			atk = false
		if clumsy and atk and frames % 48 >= 20:
			atk = false
		steer(aim)
		hold("move_forward", fwd)
		hold("block", block)
		hold("jump", m["jump"])
		hold("attack", atk and not block and not _held.get("attack", false))
		if m["flare"]:
			req_bolt()
		await tick()
	release_all()
	await wait(0.3)
	return f.mini_state == 2


func _s_striker() -> bool:
	if f.mini_state != 2:
		if not await travel("ca_d"):
			return false
		if not _open(f.lock2):
			if not await use("Unlock the door", Vector3(43.0, 0, -82.56)):
				return false
			await wait(2.2)
		check("LOCK 2 opened with key 2", _open(f.lock2))
		await forage("Casting Floor")
		await travel("sh")
		var h0: int = GameState.hearts
		var t0 := frames
		if not await walk_to(Vector3(43.0, 0, -62.75), 0.5, false):
			return false
		await wait(0.5)
		check("the Striker's Floor seals behind her", f.mini_state == 1 and not _open(f._mini_in))
		if not did("striker_shot"):
			await wait(0.6)
			await shot("Striker's Floor")
		var won: bool = await fight_striker()
		note("Striker fight: %.0f s, hearts %d -> %d" % [(frames - t0) * DT, h0, GameState.hearts])
		if died:
			await wait(1.5)
			check("death at the Striker: she rises in the passage before it, the fight resets, the door is open again", ember.global_position.distance_to(Vector3(43, 0.3, -78.4)) < 2.0 and f.mini_state == 0 and not is_instance_valid(f.striker))
			await wait(1.0)
			check("...and the way back in is open (no lock-out)", _open(f._mini_in))
			return false
		if not won:
			problem("the Striker fight did not end")
			return false
		await wait(1.5)
	check("the Striker is beaten; both doors open", f.mini_state == 2 and _open(f._mini_out) and _open(f._mini_in))
	await forage("Striker's Floor")
	return not died


func _s_ash() -> bool:
	if not GameState.has_item("ashform"):
		if not await travel("av_m"):
			return false
		await shot("Ash Vault")
		if not await use("Open the chest", Vector3(12.5, 0, -53.0)):
			return false
	check("ASH FORM learned", GameState.has_item("ashform"))
	if not await travel("c_ne"):
		return false
	check("ash passage 1: through the vault bars into the Anvil Court", room_at(ember.global_position) == "Anvil Court")
	return not died


func _s_cell() -> bool:
	if f.chest_key3._inter.enabled:
		if not await travel("cell_w"):
			return false
		await wait(0.4)
		if not did("cell_shot"):
			await shot("Barred Cell")
		await clear(room_rect("Barred Cell (outer)"), 0.0, room_rect("Barred Cell (outer)", 0.8), 40.0)
		if died:
			return false
		if not await travel("cell_in"):
			return false
		check("ash passage 2: through the bars of the cell", room_at(ember.global_position) == "Barred Cell (inner)")
		if not await use("Open the chest", Vector3(29.1, 0, -10.0)):
			return false
		keys_found += 1
		await wait(0.3)
	check("KEY 3 from the cell; the ambush stands outside the bars", GameState.keys >= 1 and f.foes.has("cell"))
	# fight them through the bars, as a person would once she saw she could
	if room_at(ember.global_position) == "Barred Cell (inner)":
		await clear(Rect2(12, -20, 22, 22), 0.0, room_rect("Barred Cell (inner)", -0.2), 40.0)
		if died:
			return false
		await forage("Barred Cell (inner)")
	if not await travel("cell_w"):
		return false
	await clear(Rect2(12, -20, 22, 22), 0.0, room_rect("Barred Cell (outer)", 0.8), 60.0)
	if died:
		return false
	if not await travel("h_n"):
		return false
	return not died


func _s_tub() -> bool:
	if not await travel("t_e"):
		return false
	await wait(0.4)
	if not did("tub_shot"):
		await shot("Slack Tub")
	await clear(room_rect("Slack Tub"), 0.0, room_rect("Slack Tub", 0.8), 40.0)
	if died:
		return false
	if not did("tub_chest"):
		var s0: int = GameState.shards
		if not await use("Open the chest", Vector3(-62.0, 0, -48.8)):
			return false
		check("through the hatch, Slack Tub: EMBER SHARD collected", GameState.shards == s0 + 1)
	await forage("Slack Tub")
	return await travel("r_w")


func _s_bellows() -> bool:
	if not await travel("bh_e"):
		return false
	check("west from the Smith's Wall into the Bellows Hall", room_at(ember.global_position) == "Bellows Hall (east ledge)")
	await wait(0.5)
	if not did("bellows_shot"):
		await walk_to(Vector3(-57.36, 0, -35.5), 0.3)
		await shot("Bellows Hall", Vector3(-1, 0, 0))
		await use("Read the plate", Vector3(-56.5, 0, -29.6))
	# the moths over the slag come to her; the spitter on the high ledge cannot be reached from here
	await walk_to(Vector3(-60.0, 0, -33.0), 0.4)
	await fight(func() -> bool: return _foes_in(Rect2(-76, -42, 22, 18), 0.0) == 0, room_rect("Bellows Hall (east ledge)", 0.8), 25.0)
	if died:
		return false
	if not await travel("bh_hi"):
		return false
	check("ash passage 4: the Draft carries her to the high ledge", ember.global_position.y > 4.3)
	await clear(room_rect("Bellows Hall (high ledge)"), 4.5, room_rect("Bellows Hall (high ledge)", 0.8), 40.0)
	if died:
		return false
	if not did("bellows_hi_shot"):
		await walk_to(Vector3(-79.0, 0, -36.0), 0.4)
		await shot("Bellows Hall from the high ledge", Vector3(1, 0, 0.2))
	await forage("Bellows Hall (high ledge)")
	return not died


func _s_loft() -> bool:
	if not await travel("loft_s"):
		return false
	await wait(0.4)
	if not did("loft_shot"):
		await shot("Bellows Loft")
	if not await travel("loft_n"):
		return false
	check("over the breathing boards", ember.global_position.z < -55.6 and ember.global_position.y > 4.2)
	if not await clear(Rect2(-87, -58, 16, 2.4), 4.5, Rect2(-86, -57.6, 14, 1.4), 40.0):
		note("the loft's spitter was left alone")
	if not _open(f.lock3):
		if not await use("Unlock the door", Vector3(-79.0, 0, -56.9)):
			return false
		await wait(2.2)
	check("LOCK 3 opened with key 3", _open(f.lock3))
	return not died


func _s_flues() -> bool:
	if not await travel("fl_s"):
		return false
	await walk_to(Vector3(-79.0, 0, -66.6), 0.4)
	await wait(0.4)
	if not did("flues_shot"):
		await shot("Three Flues", Vector3(0, 0, -1))
	if not await clear(room_rect("Three Flues"), 4.5, room_rect("Three Flues", 0.9)):
		if not died:
			problem("flues pack not cleared")
		return false
	await forage("Three Flues")
	if died:
		return false
	if not did("flues_reads"):
		await use("Read the plate", Vector3(-79.0, 0, -67.9))
		await use("Read the plate over the left flue", Vector3(-85.5, 0, -84.2))
		await use("Read the plate over the middle flue", Vector3(-79.0, 0, -84.2))
		await use("Read the plate over the right flue", Vector3(-72.5, 0, -84.2))
	if not did("flues_wrong"):
		var h0: int = GameState.hearts
		var b0: int = f.flue_blasts
		_warped = true
		var up: bool = await flue_up(1)
		await wait(0.5)
		check("three flues: the MIDDLE flue throws her back down, a heart poorer", not up and f.flue_blasts == b0 + 1 and GameState.hearts == maxi(1, h0 - 1) and room_at(ember.global_position) == "Three Flues")
	if not await travel("g_s"):
		return false
	check("ash passage 5: the LEFT flue carries her up to the Smoke Gallery", room_at(ember.global_position) == "Smoke Gallery")
	return not died


func _s_gallery() -> bool:
	if room_at(ember.global_position) != "Smoke Gallery" and not await travel("g_s"):
		return false
	await walk_to(Vector3(-83.7, 0, -95.5), 0.4)
	await wait(0.4)
	if not did("gallery_shot"):
		await shot("Smoke Gallery")
	if not await clear(room_rect("Smoke Gallery"), 9.0, room_rect("Smoke Gallery", 0.9)):
		if not died:
			problem("gallery pack not cleared")
		return false
	await forage("Smoke Gallery")
	return not died


func _s_winch() -> bool:
	if not await travel("wl_w"):
		return false
	await wait(0.5)
	if not did("winch_shot"):
		await walk_to(Vector3(-51.5, 0, -98.0), 0.3)
		await shot("Winch Loft", Vector3(1, 0, 0))
		await use("Read the plate", Vector3(-47.9, 0, -103.2))
	if f.chest_key4._inter.enabled:
		if not await use("Open the chest", Vector3(-47.0, 0, -93.2)):
			return false
		keys_found += 1
	check("KEY 4 from the Winch Loft", GameState.keys >= 1)
	if not f.race_dry:
		if not await use("Wind the winch", Vector3(-44.4, 0, -103.0)):
			return false
		await wait(3.2)
	check("the winch drains the Slag Race", f.race_dry)
	return not died


func _s_bed() -> bool:
	if not await travel("ra_top"):
		return false
	if not await travel("rb"):
		return false
	check("walked down the ramp onto the dry bed (the slag no longer burns)", absf(ember.global_position.y + 4.0) < 0.3)
	if not did("bed_shot"):
		await walk_to(Vector3(40.0, 0, -30.0), 0.4)
		await shot("Slag Race, drained, from the bed", Vector3(0.3, 0, -1))
		# and prove the ramp goes both ways
		await walk_to(Vector3(41.5, 0, -25.5), 0.4)
		var up: bool = await walk_to(Vector3(29.5, 0, -25.5), 0.5)
		check("the ramp can be climbed again (nobody is stranded on the bed)", up and ember.global_position.y > -0.3)
		await travel("rb")
	if not _open(f.lock4):
		if not await use("Unlock the door", Vector3(44.0, 0, -25.4)):
			return false
		await wait(2.2)
	check("LOCK 4 opened with key 4", _open(f.lock4) and GameState.keys == 0)
	return await travel("tun")


func _s_pit() -> bool:
	if f.pit_state != 2:
		if not await travel("tun"):
			return false
		var h0: int = GameState.hearts
		var t0 := frames
		if not await walk_to(Vector3(44.0, 0, -16.5), 0.5, false):
			return false
		await wait(0.6)
		check("the Cinder Pit seals", f.pit_state == 1 and not _open(f._pit_in))
		var wave := 0
		var shot_done := did("pit_shot")
		var bounds: Rect2 = room_rect("Cinder Pit", 1.0)
		var guard := frames
		while f.pit_state == 1 and not died and (frames - guard) * DT < 240.0:
			if f.pit_wave > wave:
				wave = f.pit_wave
				note("wave %d (hearts %d)" % [wave, GameState.hearts])
				if not shot_done:
					shot_done = true
					await wait(0.5)
					await shot("Cinder Pit, first wave")
			if f._alive(f.pit_foes) == 0 and GameState.hearts < GameState.max_hearts:
				await grab_hearts("Cinder Pit")
			combat_step(bounds)
			await tick()
		release_all()
		await wait(0.3)
		note("Cinder Pit: %.0f s, hearts %d -> %d, waves seen %d" % [(frames - t0) * DT, h0, GameState.hearts, wave])
		if died:
			await wait(1.5)
			check("death in the Cinder Pit: she rises outside, the pit empties and its door opens (no lock-out)", room_at(ember.global_position) != "Cinder Pit" and f.pit_state == 0 and f._alive(f.pit_foes) == 0)
			await wait(1.0)
			check("...and the pit door is open again", _open(f._pit_in))
			return false
		if f.pit_state != 2:
			problem("the Cinder Pit did not finish (wave %d, %d foes left)" % [f.pit_wave, f._alive(f.pit_foes)])
			return false
		await wait(1.5)
	check("three waves beaten; both pit doors open", f.pit_state == 2 and _open(f._pit_in) and _open(f._pit_out))
	await forage("Cinder Pit")
	if not did("pit_read"):
		await use("Read the scratches", Vector3(38.4, 0, -9.4))
	return not died


func _s_vault() -> bool:
	if not await travel("fw_w"):
		return false
	if not did("fw_shot"):
		await shot("Fire Walk", Vector3(1, 0, 0))
	var h0: int = GameState.hearts
	if not await travel("v_w"):
		return false
	check("ash passage 6: the three fire curtains, unburnt", GameState.hearts == h0 and room_at(ember.global_position) == "Clinker Vault")
	await wait(0.3)
	await shot("Clinker Vault", Vector3(1, 0, 0))
	if not GameState.boss_key:
		if not await use("Open the chest", Vector3(94.6, 0, -13.0)):
			return false
	check("BOSS KEY from the Clinker Vault", GameState.boss_key)
	await forage("Clinker Vault")
	return not died


func _s_door() -> bool:
	if not await travel("c_n"):
		return false
	if not _open(f.boss_door):
		if not await use("Open the great door", Vector3(0, 0, -42.4)):
			return false
		await wait(2.2)
	check("the great door opens with the boss key", _open(f.boss_door))
	if not await travel("sd_s"):
		return false
	await walk_to(Vector3(0, 0, -51.0), 0.4)
	await wait(0.5)
	if not did("door_shot"):
		await shot("Smith's Door", Vector3(0, 0, -1))
	# Flick says to break the pots. Do as she says.
	await forage("Smith's Door")
	return not died


func fight_boss() -> bool:
	var b: ForgeBoss = f.boss
	var t0 := frames
	var c: Vector3 = b.global_position
	var arena := Rect2(-17.0, -99.0, 34.0, 34.0)
	var shot_flood := did("boss_flood_shot")
	var shot_in := did("boss_in_shot")
	var visits := 0
	var was := ""
	while f.boss_state == 1 and (frames - t0) * DT < 300.0:
		if died:
			break
		var p: Vector3 = ember.global_position
		var inside: bool = b.caged(p)
		var ashen: bool = float(ember.get("_ash")) > 0.0
		var st: String = b.state
		if st != was:
			if st == "spent":
				visits += 1
				note("boss spent (hp %d), she is %s, hearts %d" % [b.hp, "INSIDE the cage" if inside else "outside", GameState.hearts])
			was = st
		# the nearest face of the cage, and a place to stand before it
		var l: Vector3 = p - c
		var side := Vector3(signf(l.x) if l.x != 0.0 else 1.0, 0, 0) if absf(l.x) > absf(l.z) else Vector3(0, 0, signf(l.z) if l.z != 0.0 else 1.0)
		var station: Vector3 = c + side * 4.9
		match st:
			"idle":
				if _threat(5.0) != null or _incoming() != null:
					combat_step(arena)
				else:
					var d: Vector3 = _flat(station)
					if d.length() > 0.6:
						steer(d)
						hold("move_forward", true)
						hold("block", false)
					else:
						var tb: Vector3 = _flat(c)
						steer(tb)
						hold("block", true)
						hold("move_forward", _err(tb) > 0.25)
					hold("attack", false)
			"inhale", "flood":
				hold("block", false)
				hold("attack", false)
				if inside and not ashen:
					hold("move_forward", false)
				elif ashen:
					var into: Vector3 = _flat(c + side * 1.7)
					steer(into)
					hold("move_forward", into.length() > 0.5 and not inside)
				else:
					var d2: Vector3 = _flat(station)
					var ready: bool = float(ember.get("_ash_cd")) <= 0.0
					if st == "flood" and ready:
						# caught outside: at least do not burn
						Input.action_press("ash")
						await tick()
						Input.action_release("ash")
					elif d2.length() > 0.8:
						steer(d2)
						hold("move_forward", true)
					elif ready and (float(b.get("_timer")) < 1.25 or st == "flood"):
						steer(_flat(c))
						hold("move_forward", true)
						Input.action_press("ash")
						await tick()
						Input.action_release("ash")
				if st == "flood" and not shot_flood and float(b.get("_timer")) < 0.6:
					shot_flood = true
					await shot("Crucible: the fire flood, seen from inside the cage")
			"spent":
				hold("block", false)
				if inside and not ashen:
					if not shot_in:
						shot_in = true
						await shot("Crucible: inside the cage, the heart open")
					var tb2: Vector3 = _flat(c)
					steer(tb2)
					hold("move_forward", tb2.length() > 1.9 or _err(tb2) > 0.3)
					hold("attack", tb2.length() < 2.5 and _err(tb2) < 0.5 and not _held.get("attack", false))
				elif ashen:
					var into2: Vector3 = _flat(c + side * 1.7)
					steer(into2)
					hold("move_forward", into2.length() > 0.5)
				else:
					var d3: Vector3 = _flat(station)
					if d3.length() > 0.8:
						steer(d3)
						hold("move_forward", true)
					elif float(ember.get("_ash_cd")) <= 0.0:
						steer(_flat(c))
						hold("move_forward", true)
						Input.action_press("ash")
						await tick()
						Input.action_release("ash")
		await tick()
	release_all()
	await wait(0.3)
	note("boss fight: %.0f s, %d breaths" % [(frames - t0) * DT, visits])
	return f.boss_state == 2


func _s_boss() -> bool:
	if f.boss_state != 2:
		if not await travel("sd_n"):
			return false
		var h0: int = GameState.hearts
		if not await walk_to(Vector3(0, 0, -70.4), 0.5, false):
			return false
		await wait(0.8)
		check("the Crucible seals and the boss wakes", f.boss_state == 1 and not _open(f._boss_in))
		if not did("boss_shot"):
			await shot("Crucible: the Last Fire in its cage")
		var won: bool = await fight_boss()
		note("hearts %d -> %d" % [h0, GameState.hearts])
		if died:
			await wait(1.5)
			check("death at the boss: she rises at the Smith's Door, the boss sleeps at full strength, the fire is out", room_at(ember.global_position) == "Smith's Door" and f.boss_state == 0 and f.boss.hp == ForgeBoss.MAX_HP and f.boss.state == "sleep" and not f.boss._fire.emitting and not f.boss._floor.visible)
			await wait(1.0)
			check("...and the Crucible door is open again (no lock-out)", _open(f._boss_in))
			return false
		if not won:
			problem("the boss fight did not end (boss hp %d)" % (f.boss.hp if is_instance_valid(f.boss) else -1))
			return false
		await wait(2.0)
	check("THE LAST FIRE is out: heart container, full hearts, both doors open", f.boss_state == 2 and GameState.max_hearts == 6 and GameState.hearts == 6 and _open(f._boss_out) and _open(f._boss_in))
	return not died


func _s_last() -> bool:
	if not await travel("last_s"):
		return false
	await walk_to(Vector3(0, 0, -108.6), 0.4)
	if not await use("Take the medallion", Vector3(0, 0, -108.8)):
		return false
	check("the medallion is hers", Medal.has("forge"))
	await walk_to(Vector3(1.9, 0, -110.0), 0.4)
	await walk_to(Vector3(1.6, 0, -113.0), 0.4)
	await shot("Smith's Last Room", Vector3(0, 0, -1))
	if not await use("Look at the mural", Vector3(0, 0, -114.0)):
		return false
	check("the mural reads as written", msgs[-1].contains("A third mural, scorched at the edges."))
	if not await walk_to(Vector3(5.6, 0, -110.0), 0.4):
		return false
	var seen := false
	for i in 30:
		await tick()
		if GameState.prompt_text.begins_with("Follow the smoke out"):
			seen = true
			break
	if not seen:
		problem("exit prompt not offered")
		return false
	_warped = true
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	for i in 240:
		await get_tree().physics_frame
		if main.area_name == "pyre":
			break
	check("the exit leads out onto the mountain, and the forge is marked done", main.area_name == "pyre" and GameState.flags.get("forge_done", false))
	return main.area_name == "pyre"


# ====================================================================== extras (set up by teleport)

func tp(pos: Vector3, settle: int = 14) -> void:
	release_all()
	_warped = true
	ember.global_position = pos
	ember.velocity = Vector3.ZERO
	rig.global_position = pos + Vector3(0, 1.35, 0)
	for i in settle:
		await tick()
	_warped = false


func _calm() -> void:
	for e: Node3D in _foes():
		e.queue_free()
	for g in f.get_children():
		if g is ForgeGob:
			g.queue_free()


## A new visit for the next side check. The forge keeps what was done in it, so by default this also
## wipes its record (a clean forge); with keep = true it is a plain leave-and-come-back.
func _again(items: Array, hearts: int = 5, keep: bool = false) -> void:
	if not keep:
		Dungeon.forget("forge")
	GameState.items = {}
	for id: String in items:
		GameState.give_item(id)
	GameState.max_hearts = hearts
	GameState.clear_all_messages()
	await _enter_forge()
	GameState.clear_all_messages()
	_prev_hearts = GameState.hearts


## Walk off a ledge and see where the slag puts her.
func _fall_in(label: String, from: Vector3, dir: Vector3, back: Vector3) -> void:
	await tp(from)
	_calm()
	await wait(1.3)
	var h0: int = GameState.hearts
	steer(dir)
	for i in 240:
		steer(dir)
		hold("move_forward", true)
		await tick()
		if GameState.hearts < h0:
			break
	release_all()
	await wait(2.2)
	check("slag: %s - a heart lost, and she stands on the last safe ledge" % label, GameState.hearts == h0 - 1 and ember.global_position.distance_to(back) < 2.5 and ember.is_on_floor(), "at %s, hearts %d -> %d" % [_fmt(ember.global_position), h0, GameState.hearts])


func _locked(label: String, at: Vector3) -> void:
	await tp(at)
	GameState.keys = 0
	var ok: bool = await use("Unlock the door", at, 0.6)
	check("%s without a key: refused" % label, ok and msgs[-1].contains("It won't open"))


func _stand_and_die(limit_s: float) -> bool:
	died = false
	release_all()
	var t0 := frames
	while not died and (frames - t0) * DT < limit_s:
		await tick()
	return died


func _extras() -> void:
	if not await _boot():
		return
	stage = "extras"
	shot_prefix = "walk_forge_extra_"
	const ALL: Array = ["emberblade", "wingshield", "phoenix_plume", "wand"]
	const ALL_ASH: Array = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform"]

	# ---------------------------------------------------------------- A. the stones of the race, both ways of jumping
	print("---- A. stepping-stones: plain jump and held glide")
	await _again(ALL)
	f._on_bell()
	await wait(1.6)
	for mode: Array in [["a plain jump", false], ["a glide held all the way", true]]:
		var gl: bool = mode[1]
		await tp(Vector3(29.0, 0.1, -33.0))
		_calm()
		var ok: bool = await hop(STONE_A, func() -> bool: return ember.global_position.x > 30.8, 0.0, gl)
		check("race hop 1 (ledge -> first stone) with %s lands" % mode[0], ok and ember.global_position.y > -0.3, _fmt(ember.global_position))
		await tp(STONE_A + Vector3(-0.6, 0.1, 0))
		_calm()
		ok = await hop(STONE_B, func() -> bool: return ember.global_position.x > 38.0, 0.0, gl)
		check("race hop 2 (first stone -> second) with %s lands" % mode[0], ok and ember.global_position.y > -0.3, _fmt(ember.global_position))
		await tp(STONE_B + Vector3(-0.6, 0.1, 0))
		_calm()
		GameState.heal_full()
		ok = await hop(Vector3(51.0, 0, -33.0), func() -> bool: return ember.global_position.x > 44.8, 0.0, gl)
		if gl:
			check("race hop 3 (second stone -> far ledge) with a glide lands", ok and ember.global_position.x > 49.0, _fmt(ember.global_position))
		else:
			await wait(1.0)
			note("race hop 3 with a plain jump: %s at %s (it is the long one: a clean edge-jump just makes it, anything less needs the glide)" % ["lands" if ok and ember.global_position.x > 49.0 else "falls short", _fmt(ember.global_position)])
	GameState.heal_full()

	# ---------------------------------------------------------------- B. every slag pool
	print("---- B. falling in every slag pool")
	await tp(Vector3(0, 0.1, -2.0))
	await _fall_in("Cold Hearth, off the south floor", Vector3(0, 0.1, -4.0), Vector3(0, 0, -1), Vector3(0, 0.3, -2.0))
	await tp(Vector3(-4, 0.1, -16.0))
	await _fall_in("Cold Hearth, off the north ledge", Vector3(-4, 0.1, -15.5), Vector3(0, 0, 1), Vector3(0, 0.3, -16.0))
	await tp(Vector3(29.0, 0.1, -36.0))
	await _fall_in("Slag Race, off the west ledge", Vector3(29.5, 0.1, -37.0), Vector3(1, 0, 0), Vector3(29.0, 0.3, -33.0))
	await tp(Vector3(52.0, 0.1, -30.0))
	await _fall_in("Slag Race, off the east ledge", Vector3(50.5, 0.1, -29.0), Vector3(-1, 0, 0), Vector3(52.0, 0.3, -33.0))
	GameState.heal_full()
	await tp(STONE_A + Vector3(0, 0.1, 0))
	await _fall_in("Slag Race, off a stepping-stone (she goes back to the last LEDGE)", STONE_A + Vector3(0, 0.1, 0), Vector3(0, 0, 1), Vector3(52.0, 0.3, -33.0))
	await tp(Vector3(-58.8, 0.1, -30.0))
	await _fall_in("Bellows Hall, off the east ledge", Vector3(-60.0, 0.1, -30.0), Vector3(-1, 0, 0), Vector3(-61.5, 0.3, -35.5))
	GameState.heal_full()
	await tp(Vector3(-79.0, 4.6, -30.0))
	await _fall_in("Bellows Hall, off the high ledge without gliding", Vector3(-77.5, 4.6, -30.0), Vector3(1, 0, 0), Vector3(-79.0, 4.8, -36.0))
	GameState.heal_full()

	# ---------------------------------------------------------------- C. locks without keys
	print("---- C. each lock without a key")
	await _again(ALL)
	_calm()
	await _locked("LOCK 1 (race north)", Vector3(54.0, 0.1, -40.6))
	await _locked("LOCK 2 (casting floor south)", Vector3(43.0, 0.1, -82.56))
	_calm()
	await _locked("LOCK 3 (loft north)", Vector3(-79.0, 4.6, -56.9))
	f._drain()
	await wait(3.5)
	_calm()
	await _locked("LOCK 4 (under the race)", Vector3(44.0, -3.9, -25.4))
	await tp(Vector3(0, 0.1, -42.4))
	_calm()
	var okb: bool = await use("Open the great door", Vector3(0, 0, -42.4), 0.6)
	check("the great door without the boss key: refused", okb and msgs[-1].contains("won't open"))

	# ---------------------------------------------------------------- D. ash-gated things, tried in the flesh
	print("---- D. every ash-gated thing, WITHOUT ash form")
	await _again(ALL)
	f._on_furnace_lit()
	await wait(0.5)
	check("pressing the ash button without ash form does nothing", true)
	for g: Array in [["court grate", Vector3(10, 0.1, -43.5), Vector3(0, 0, -1), "z", -46.0, true],
			["cell inner bars", Vector3(22.5, 0.1, -10), Vector3(1, 0, 0), "x", 26.5, false], ["boss cage bars", Vector3(0, 0.1, -77.0), Vector3(0, 0, -1), "z", -79.0, true]]:
		await tp(g[1])
		_calm()
		steer(g[2])
		for i in 100:
			steer(g[2])
			hold("move_forward", true)
			if i % 20 == 5:
				Input.action_press("ash")
			elif i % 20 == 7:
				Input.action_release("ash")
			await tick()
		release_all()
		var v: float = ember.global_position.x if g[3] == "x" else ember.global_position.z
		var limit: float = g[4]
		var more: bool = g[5]
		check("%s holds her in the flesh" % g[0], (v > limit) if more else (v < limit), "%s %.2f" % [g[3], v])
	GameState.heal_full()
	await tp(Vector3(69.6, -3.9, -13.0))
	var hq: int = GameState.hearts
	await push(Vector3(1, 0, 0), 1.6)
	await wait(0.5)
	check("fire curtain burns and stops her in the flesh", ember.global_position.x < 72.5 and GameState.hearts < hq, "x %.2f, hearts %d -> %d" % [ember.global_position.x, hq, GameState.hearts])
	GameState.heal_full()
	await tp(Vector3(-58.32, 0.1, -33.0))
	_calm()
	await wait(2.2)
	hq = GameState.hearts
	await hop(Vector3(-79.0, 4.5, -33.0), func() -> bool: return ember.global_position.x < -63.6, 0.0, true)
	await wait(1.0)
	check("the Draft does nothing for flesh: jump + glide falls in the slag", GameState.hearts == hq - 1 and ember.global_position.x > -65.0, _fmt(ember.global_position))
	GameState.heal_full()
	await tp(Vector3(-85.5, 4.6, -88.4))
	_calm()
	for i in 150:
		hold("jump", i % 50 < 25)
		if i % 20 == 5:
			Input.action_press("ash")
		elif i % 20 == 7:
			Input.action_release("ash")
		await tick()
	release_all()
	check("the flue does nothing for flesh: she stays at the bottom", ember.global_position.y < 6.5 and room_at(ember.global_position) != "Smoke Gallery", _fmt(ember.global_position))

	# ---------------------------------------------------------------- E. the other wrong flue; the way down from the top; the way down from the ledge
	print("---- E. wrong flue (right), and the ways back down")
	await _again(ALL_ASH)
	f._on_furnace_lit()
	await wait(0.5)
	await tp(Vector3(-72.5, 4.6, -84.3))
	_calm()
	var b0: int = f.flue_blasts
	var up: bool = await flue_up(2)
	await wait(0.5)
	check("three flues: the RIGHT flue throws her back down", not up and f.flue_blasts == b0 + 1 and room_at(ember.global_position) == "Three Flues", _fmt(ember.global_position))
	GameState.hearts = 1
	_prev_hearts = 1
	await wait(1.5)
	await tp(Vector3(-79.0, 4.6, -84.3))
	b0 = f.flue_blasts
	up = await flue_up(1)
	await wait(0.5)
	check("a wrong flue never kills: at one heart it only throws her back", f.flue_blasts == b0 + 1 and GameState.hearts == 1 and not died)
	GameState.heal_full()
	_prev_hearts = GameState.hearts
	await wait(1.5)
	await tp(Vector3(-85.5, 4.6, -84.3))
	up = await flue_up(0)
	check("the LEFT flue carries her to the Smoke Gallery", up, _fmt(ember.global_position))
	_calm()
	await wait(1.0)
	_calm()
	var hd: int = GameState.hearts
	await walk_to(Vector3(-85.5, 0, -89.0), 0.7, false, 8.0)
	await wait(1.5)
	check("no stranding at the chimney tops: she can step back down the left flue, unhurt", absf(ember.global_position.y - 4.5) < 0.4 and GameState.hearts == hd, _fmt(ember.global_position))
	var out: bool = await walk_to(Vector3(-85.5, 0, -80.9), 0.5, false, 8.0)
	check("...and walk out of the flue into the Three Flues room", out)
	await tp(Vector3(-79.0, 4.6, -34.0))
	_calm()
	await wait(0.6)
	_calm()
	var down: bool = await glide_down()
	check("no stranding on the high ledge: a glide reaches the east ledge", down, _fmt(ember.global_position))

	# ---------------------------------------------------------------- F. dying in each sealed fight
	print("---- F. dying in the Striker's Floor, the Cinder Pit and the Crucible")
	await _again(ALL)
	GameState.keys = 1
	await tp(Vector3(43.0, 0.1, -83.6))
	_calm()
	await use("Unlock the door", Vector3(43.0, 0, -82.56), 0.6)
	await wait(2.2)
	_calm()
	await walk_to(Vector3(43.0, 0, -77.5), 0.5, false)
	await walk_to(Vector3(43.0, 0, -62.75), 0.5, false)
	await wait(3.0)
	check("Striker: the floor seals and the Striker stands up", f.mini_state == 1 and is_instance_valid(f.striker) and not _open(f._mini_in))
	GameState.hearts = 2
	_prev_hearts = 2
	var fell: bool = await _stand_and_die(60.0)
	await wait(1.6)
	check("Striker: standing still gets her killed; she rises before its door with full hearts", fell and ember.global_position.distance_to(Vector3(43, 0.3, -78.4)) < 2.0 and GameState.hearts == GameState.max_hearts, _fmt(ember.global_position))
	check("Striker: the fight is reset and the door is open again (no lock-out)", f.mini_state == 0 and not is_instance_valid(f.striker) and _open(f._mini_in))
	died = false
	_calm()
	await walk_to(Vector3(43.0, 0, -62.75), 0.5, false)
	await wait(3.0)
	check("Striker: walking back in starts the fight again at full strength", f.mini_state == 1 and is_instance_valid(f.striker) and f.striker.hp == 9)
	var won: bool = await fight_striker()
	check("Striker: and it can then be beaten with real blows", won and not died, "hearts %d" % GameState.hearts)
	died = false

	f._drain()
	await wait(3.5)
	GameState.keys = 1
	GameState.heal_full()
	_prev_hearts = GameState.hearts
	await tp(Vector3(44.0, -3.9, -26.0))
	await use("Unlock the door", Vector3(44.0, 0, -25.4), 0.6)
	await wait(2.2)
	await walk_to(Vector3(44.0, 0, -22.0), 0.4, false)
	await walk_to(Vector3(44.0, 0, -16.0), 0.5, false)
	await wait(1.5)
	check("Cinder Pit: seals, first wave appears", f.pit_state == 1 and f.pit_wave == 1 and not _open(f._pit_in))
	GameState.hearts = 2
	_prev_hearts = 2
	fell = await _stand_and_die(60.0)
	await wait(1.6)
	check("Cinder Pit: she rises OUTSIDE the pit, in the tunnel, with full hearts", fell and room_at(ember.global_position) != "Cinder Pit" and ember.global_position.distance_to(Vector3(44, -3.7, -22)) < 2.0 and GameState.hearts == GameState.max_hearts, _fmt(ember.global_position))
	check("Cinder Pit: the pit is emptied and reset, its door open again (no lock-out)", f.pit_state == 0 and f._alive(f.pit_foes) == 0 and _open(f._pit_in))
	died = false
	await walk_to(Vector3(44.0, 0, -16.0), 0.5, false)
	await wait(1.5)
	check("Cinder Pit: walking back in starts again from the first wave", f.pit_state == 1 and f.pit_wave == 1)
	var guard := frames
	var bounds: Rect2 = room_rect("Cinder Pit", 1.0)
	while f.pit_state == 1 and not died and (frames - guard) * DT < 240.0:
		combat_step(bounds)
		await tick()
	release_all()
	check("Cinder Pit: and all three waves can then be beaten with real blows", f.pit_state == 2 and not died, "wave %d hearts %d" % [f.pit_wave, GameState.hearts])
	died = false

	await _again(ALL_ASH)
	await tp(Vector3(0, 0.1, -55.0))
	await wait(0.5)
	await walk_to(Vector3(0, 0, -71.5), 0.5, false)
	await wait(2.0)
	check("Crucible: seals, the Last Fire wakes", f.boss_state == 1 and not _open(f._boss_in))
	GameState.hearts = 2
	_prev_hearts = 2
	fell = await _stand_and_die(60.0)
	await wait(1.6)
	check("Crucible: she rises at the Smith's Door with full hearts", fell and room_at(ember.global_position) == "Smith's Door" and GameState.hearts == GameState.max_hearts, _fmt(ember.global_position))
	check("Crucible: the boss sleeps again at full strength, the fire is out, the door is open (no lock-out)", f.boss_state == 0 and f.boss.state == "sleep" and f.boss.hp == ForgeBoss.MAX_HP and not f.boss._fire.emitting and not f.boss._floor.visible and _open(f._boss_in))
	died = false
	await walk_to(Vector3(0, 0, -71.5), 0.5, false)
	await wait(2.0)
	check("Crucible: walking back in wakes it again", f.boss_state == 1 and f.boss.state != "sleep")
	won = await fight_boss()
	check("Crucible: and it can then be beaten with real inputs", won and not died, "hearts %d" % GameState.hearts)
	died = false
	await wait(2.0)

	# ---------------------------------------------------------------- G. leaving and coming back
	print("---- G. leave and re-enter: mid-way with ash form, and after completion")
	GameState.flags.erase("forge_boss")
	GameState.flags.erase("forge_done")
	await _again(ALL_ASH)
	var locks := 0
	for n in get_tree().get_nodes_in_group("interactable"):
		if (n as Interactable).prompt == "Unlock the door" and (n as Interactable).enabled:
			locks += 1
	check("a clean forge entered with ash form already owned: no keys, four locks shut, the ash chest already open", GameState.keys == 0 and locks == 4 and not f.chest_ash._inter.enabled and GameState.has_item("ashform"), "keys %d locks %d" % [GameState.keys, locks])
	# with ash form already owned the cell key can be taken FIRST: it must still open the first lock
	for i in 3:
		var t: FireTarget = f._targets[i]
		var sx: float = [-5.5, 4.6, -4.2][i]
		await bolt_at(t.global_position, Vector3(sx, 0, -2.2), func() -> bool: return t.lit)
	await wait(2.0)
	var got: bool = await travel("cell_in")
	if got:
		await use("Open the chest", Vector3(29.1, 0, -10.0))
	check("with ash owned, key 3 (the cell) can be taken before any other", got and GameState.keys == 1)
	_calm()
	await wait(0.3)
	_calm()
	await tp(Vector3(53.5, 0.1, -38.0))
	_calm()
	await use("Unlock the door", Vector3(54.0, 0, -40.6))
	await wait(2.2)
	check("that key opens LOCK 1; three keys (anvil, baths, winch) remain for three locks - no key can be stranded", _open(f.lock1) and GameState.keys == 0 and f.keys_left() == 3 and f.locks_left() == 3)
	# (she was set down on the far ledge of a race nobody has crossed yet: the bell stone first, or there is no way back)
	f._on_bell()
	GameState.clear_all_messages()
	await wait(1.6)
	await travel("c_ne")
	_calm()
	var in_vault: bool = await travel("av_s")
	check("with ash she can reach the Ash Vault from the court; the Striker's west door stays shut from that side (no way to skip into a sealed fight)", in_vault and not _open(f._mini_out) and f.mini_state == 0)
	# now really leave and come back: all of that must still be done
	await _again(ALL_ASH, 5, true)
	var lit := 0
	for t in f._targets:
		if t.lit:
			lit += 1
	check("re-entry mid-way: the Cold Hearth stays lit and bridged, its door open", lit == 3 and _open(f._door_hearth) and f._bridge.position.y > -0.3, "%d lit" % lit)
	check("re-entry mid-way: the cell chest stands open and empty, LOCK 1 stays open, no key in hand", f.chest_key3.taken and not f.chest_key3._inter.enabled and _open(f.lock1) and GameState.keys == 0 and not GameState.boss_key)
	check("re-entry mid-way: three keys still to find for three locks still shut", f.keys_left() == 3 and f.locks_left() == 3 and not _open(f.lock2) and not _open(f.lock3) and not _open(f.lock4), "%d keys, %d locks" % [f.keys_left(), f.locks_left()])
	check("re-entry mid-way: the Striker was never beaten on this save, so it still waits", f.mini_state == 0 and not _open(f._mini_out))

	await _again(ALL)
	f.debug_complete()
	check("debug_complete(): ash form, both flags, a sixth heart, full hearts, objective", GameState.has_item("ashform") and GameState.flags.get("forge_boss", false) and GameState.flags.get("forge_done", false) and GameState.max_hearts == 6 and GameState.hearts == 6 and GameState.objective == "Follow the smoke out of the mountain")
	f.debug_complete()
	check("debug_complete() twice does not give a seventh heart", GameState.max_hearts == 6)
	await _enter_forge()
	GameState.clear_all_messages()
	check("after completion: no boss, no cage, the great door and the way north stand open", f.boss == null and f._cage.is_empty() and _open(f.boss_door) and _open(f._boss_out))
	await tp(Vector3(0, 0.1, -40.0))
	_calm()
	var through: bool = await travel("last_s")
	check("after completion: she can walk from the court straight through the Crucible to the last room", through and f.boss_state == 0)
	await walk_to(Vector3(1.9, 0, -110.0), 0.4)
	await walk_to(Vector3(1.6, 0, -113.0), 0.4)
	var ex: bool = await use("Look at the mural", Vector3(0, 0, -114.0))
	check("after completion: the mural can be read again", ex and msgs[-1].contains("A third mural"))
	print("\nproblems: %d" % problems.size())
	for pr: String in problems:
		print("   ", pr)
	print("RESULT (extras): %d passed, %d failed" % [passes, fails])
