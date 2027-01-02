extends Node
## How hard is each fight? Puts Ember at the way in of every room with a designed fight and lets two simple bots play it
## with sword and shield: one that watches and blocks, and one that only ever runs in and swings.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_fights.tscn -- play [area ...] [room ...]
## Prints the seconds and the hearts lost (she has forty here, so that nobody has to stop half way).

const DT := 1.0 / 60.0
const PLAY := "res://tools/elite_play.gd"
const FoePlay := preload("res://tools/foe_play.gd")
const LIMIT := 150.0

## [area, chapter whose things she has, hearts she would have there, [[fight, where she comes in, or null for the room's own way in]]]
const FIGHTS: Array = [
	["sanctum", 0, 3, [["cinders", Vector3(-16.4, 0.3, -27)], ["niche", Vector3(-16.4, 0.3, -64)], ["undercroft", Vector3(-46.4, -4.2, -55.5)]]],
	["shrine", 1, 4, [["reeds", Vector3(21.0, 0.3, -43)], ["threedoors", Vector3(20.5, 0.3, -104)]]],
	["forge", 2, 5, [["furnace", Vector3(54, 0.3, -58)], ["pit", Vector3(44, -3.7, -15.0)], ["gallery", Vector3(-64.5, 9.3, -98.0)]]],
	["heartwood", 4, 6, [["taproot", null], ["amber", null], ["twonests", null]]],
	["keep", 6, 7, [["kitchen", null], ["hall", null], ["gaol", null], ["armoury", null]]],
	["aerie", 8, 8, [["sails", null], ["works", null], ["slats", null]]],
	["understair", 9, 9, [["street", null], ["stage", null], ["garden", null], ["scales", null]]],
	["thehollow", 10, 10, [["hall", null], ["swept", null], ["forge", null], ["kin", null]]],
]

## Fights that come after the thing the dungeon itself gives her: she has it by then. ("area/fight": item)
const FOUND_BY_THEN: Dictionary = {"heartwood/taproot": "egg", "heartwood/amber": "egg", "heartwood/twonests": "egg", "keep/hall": "rekindle",
		"keep/armoury": "rekindle", "aerie/works": "updraft", "understair/scales": "breath", "understair/garden": "breath"}

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var play: GDScript
var rows: Array[String] = []
var fails := 0
var _held: Dictionary = {}
var _gob: Node3D


func _ready() -> void:
	play = load(PLAY)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(40)
	ember = main.player
	rig = main.rig
	var args: Array = Array(OS.get_cmdline_user_args())
	var areas: Array = args.filter(func(a: String) -> bool: return FIGHTS.any(func(e: Array) -> bool: return e[0] == a))
	var names: Array = args.filter(func(a: String) -> bool: return not areas.has(a) and FIGHTS.any(func(e: Array) -> bool: return (e[3] as Array).any(func(r: Array) -> bool: return r[0] == a)))
	for e: Array in FIGHTS:
		if not areas.is_empty() and not areas.has(e[0]):
			continue
		for r: Array in e[3]:
			if not names.is_empty() and not names.has(r[0]):
				continue
			for careful: bool in [true, false]:
				await one(e, r, careful)
	print("\n%-11s %-11s %-8s %6s %6s  %s" % ["dungeon", "fight", "bot", "sec", "lost", "she has"])
	for r: String in rows:
		print(r)
	print("\nALL PASS" if fails == 0 else "\n%d NOT WON BY THE CAREFUL BOT" % fails)
	get_tree().quit(mini(fails, 1))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _physics_process(_delta: float) -> void:
	if ember and GameState.message_text != "":
		GameState.clear_all_messages()


func hold(a: String, on: bool) -> void:
	if on != bool(_held.get(a, false)):
		if on:
			Input.action_press(a)
		else:
			Input.action_release(a)
	_held[a] = on


func release() -> void:
	for a: String in _held.keys():
		hold(a, false)


func one(e: Array, r: Array, careful: bool) -> void:
	seed(7)
	Chapters.begin(int(e[1]))
	if FOUND_BY_THEN.has("%s/%s" % [e[0], r[0]]):
		GameState.items[FOUND_BY_THEN["%s/%s" % [e[0], r[0]]]] = true
	GameState.time_scale = 0.0
	GameState.max_hearts = 40
	GameState.heal_full()
	await main.goto(str(e[0]), true)
	await frames(20)
	var f: Node3D = main.area
	var at: Vector3
	if r[1] != null:
		at = r[1]
	else:
		at = f.call("R", r[0]).back
	ember.frozen = false
	ember.global_position = at
	ember.velocity = Vector3.ZERO
	ember.reset_physics_interpolation()
	if f.get("here") != null and r[1] == null:
		var mid: Vector3 = f.call("R", r[0]).c
		for i in 90:          # a step or two inside: a pack wakes when she is properly in the room
			steer(mid - ember.global_position)
			hold("move_forward", i > 5 and flat(mid - ember.global_position).length() > 3.0 and foes().is_empty())
			await get_tree().physics_frame
		release()
	var lost := 0
	var h: int = GameState.hearts
	var quiet := 0
	var n := 0
	var seen: Dictionary = {}
	var limit: float = LIMIT if careful else 60.0          # (against a guard that has to be broken, swinging at it goes on for ever)
	while n < int(limit / DT) and quiet < 200:
		n += 1
		for x: Node3D in foes():
			var k: String = (x.get_script() as Script).get_global_name()
			if not seen.has(x.get_instance_id()):
				seen[x.get_instance_id()] = k
		var t: Node3D = nearest()
		if t == null:
			quiet += 1
			release()
		else:
			quiet = 0
			fight_step(t, careful)
		await get_tree().physics_frame
		if GameState.hearts < h:
			lost += h - GameState.hearts
		h = GameState.hearts
		if h < 12:
			GameState.heal_full()
			h = GameState.hearts
	release()
	var won: bool = quiet >= 200 and not seen.is_empty()
	var kinds: Dictionary = {}
	for k: String in seen.values():
		kinds[k] = int(kinds.get(k, 0)) + 1
	var left := ""
	if not won:
		for x: Node3D in foes():
			left += " %s hp %s at %s" % [(x.get_script() as Script).get_global_name(), x.get("hp"), x.global_position.snapped(Vector3.ONE * 0.1)]
		if careful:
			fails += 1
	rows.append("%-11s %-11s %-8s %6.0f %6d  %d hearts   %s%s" % [e[0], r[0], "careful" if careful else "masher", maxf(0.0, (n - quiet) * DT), lost, int(e[2]), kinds, "" if won else "   NOT WON, left:" + left + " she %s" % ember.global_position.snapped(Vector3.ONE * 0.1)])
	print(rows[-1])


func foes() -> Array:
	var out: Array = []
	for n in get_tree().get_nodes_in_group("enemy"):
		var x := n as Node3D
		if x == null or x.is_queued_for_deletion() or not main.area.is_ancestor_of(x) or typeof(x.get("hp")) != TYPE_INT or int(x.get("hp")) <= 0:
			continue
		if x.get_meta("held", false):
			continue            # waiting, still, in a room she has not walked into: that room's fight, not this one
		var d: Vector3 = x.global_position - ember.global_position
		if absf(d.y) < 6.0 and flat(d).length() < 17.0 and sees(x) and not FoePlay.leave_be(x, ember):
			out.append(x)
	return out


func sees(x: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(ember.global_position + Vector3(0, 1.9, 0), x.global_position + Vector3(0, 0.9, 0), 1)
	q.exclude = [ember.get_rid()]
	var hit: Dictionary = ember.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit["collider"] == x or not hit["collider"] is StaticBody3D or not _seen_last.is_empty() and _seen_last.has(x.get_instance_id())


var _seen_last: Dictionary = {}
var _stuck := 0                    # how long it has been walking and not got anywhere
var _round := 0
var _side := 1.0


func flat(a: Vector3) -> Vector3:
	return Vector3(a.x, 0, a.z)


func nearest() -> Node3D:
	var best: Node3D = null
	var bd := 1e9
	for x: Node3D in foes():
		_seen_last[x.get_instance_id()] = true
		var s: float = flat(x.global_position - ember.global_position).length()
		if x is Moth and (x as Moth)._dive <= 0.0:
			s += 5.0
		if x.has_method("coming") and str(x.call("coming")) != "" and s < 6.0:
			s -= 4.0
		if s < bd:
			bd = s
			best = x
	return best


func steer(d: Vector3) -> void:
	if flat(d).length() > 0.001:
		rig.yaw = atan2(-d.x, -d.z)
		rig.rotation.y = rig.yaw


func err(d: Vector3) -> float:
	return absf(angle_difference(ember.rotation.y, atan2(d.x, d.z)))


func floor_on(d: Vector3) -> bool:
	var p: Vector3 = ember.global_position + flat(d).normalized() * 0.8
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p - Vector3(0, 1.6, 0), 1)
	q.exclude = [ember.get_rid()]
	return not ember.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func fight_step(t: Node3D, careful: bool) -> void:
	var d: Vector3 = flat(t.global_position - ember.global_position)
	var dist: float = d.length()
	var up: float = t.global_position.y - ember.global_position.y
	var fwd: bool = dist > 1.4 or err(d) > 0.3
	var atk: bool = dist < 2.1 and err(d) < 0.7
	var block := false
	var jump := false
	var tools: Dictionary = {}
	if t.has_method("coming") and careful:
		var m: Dictionary = play.call("step", t, ember)
		d = m["aim"]
		fwd = m["fwd"]
		block = m["block"]
		atk = m["atk"]
		jump = m["jump"]
		tools = m
		if m.has("leap") and ember.is_on_floor() and ember.jump_attack == 0:
			leap()
	elif t is Moth:
		fwd = dist > 2.6 or err(d) > 0.3
		atk = dist < 2.4 and up < 2.6 and err(d) < 0.9
		block = careful and not atk and (t as Moth)._dive > 0.0 and dist < 4.0
	elif t is FoeDropnest:
		var st: String = (t as FoeDropnest).state
		if st != "dazed":
			atk = false
			fwd = dist > 0.3
			if (st == "tell" or st == "drop") and careful:
				d = Vector3(cos(ember.global_position.z), 0, sin(ember.global_position.x))
				fwd = true
	elif t is FoeGloam:
		if (t as FoeGloam).state != "up" and dist < 3.4 and ember._flare_cd <= 0.0 and ember.is_on_floor():
			release()
			_burst()
			return
	elif t is FoeDoorman and careful:
		if (t as FoeDoorman).state != "heave":
			block = dist < 3.4
			atk = false
			fwd = dist > 2.0 or err(d) > 0.3
	elif t is FoeHuffer and careful:
		# behind the shield its wind moves nobody: stand while it blows, and go in when it is empty
		block = dist < 9.5 and (t as FoeHuffer).state == "blow"
		fwd = (dist > 1.5 and not block) or err(d) > 0.3
		atk = dist < 2.1 and up < 2.0 and err(d) < 0.7 and not block
	elif careful and FoePlay.handles(t):
		if t is FoeTwigling:
			t = FoePlay.holder(t as FoeTwigling)
		var fp: Dictionary = FoePlay.step(t, ember)
		d = fp["aim"]
		fwd = fp["fwd"]
		block = fp["block"]
		atk = fp["atk"]
		jump = fp["jump"] and ember.is_on_floor()
		if fp["ash"]:
			hold("ash", true)
		elif bool(_held.get("ash", false)):
			hold("ash", false)
	elif t is Cinderling and careful:
		var c := t as Cinderling
		var r: float = 0.36 * c.size
		if not c.is_on_floor() and dist < r + 1.6:
			block = true
			atk = false
		else:
			atk = dist < 1.7 + r and err(d) < 0.7
			fwd = dist > 1.0 + r or err(d) > 0.3
	if careful:
		for g: Node in main.area.get_children():
			if g is ForgeGob:
				var gob := g as ForgeGob
				var rel: Vector3 = ember.global_position + Vector3(0, 0.9, 0) - gob.global_position
				var along: float = rel.dot(gob.dir)
				if along > 0.0 and along < gob.speed * 0.6 and (rel - gob.dir * along).length() < 1.1:
					d = -flat(gob.dir)
					block = true
					atk = false
					fwd = err(d) > 0.3
	# something solid in the way: round it, one side and then the other
	var walks: bool = fwd and not block and not atk and dist > 2.2 and floor_on(d)
	_stuck = _stuck + 1 if walks and flat(ember.velocity).length() < 1.6 else maxi(0, _stuck - 1)
	if _stuck > 30:
		_stuck = 0
		_round = 45
		_side = -_side
	if _round > 0:
		_round -= 1
		if walks and floor_on(d.rotated(Vector3.UP, 1.25 * _side)):
			d = d.rotated(Vector3.UP, 1.25 * _side)
	steer(d)
	hold("move_forward", fwd and floor_on(d))
	hold("block", block)
	hold("jump", jump)
	hold("attack", atk and not block and not bool(_held.get("attack", false)))
	if not _busy:
		for a: String in ["flare", "egg", "ash", "rekindle", "breath"]:
			hold(a, tools.get(a, false))


var _busy := false


func _burst() -> void:
	if _busy:
		return
	_busy = true
	hold("flare", true)
	await frames(32)
	hold("flare", false)
	_busy = false


func leap() -> void:
	if _busy:
		return
	_busy = true
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	await frames(8)
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	await frames(40)
	_busy = false
