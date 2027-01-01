extends Node
## The Under-Stair, room by room: every riddle right and wrong, whoever she raises spent at the worst moment, what is
## kept, keys against locks, defeats in sealed fights. Prints PASS / FAIL.
##
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_understair.tscn -- play <part> [<part>...]
##   parts: plan  top  niches  garden  works  chapel  scales  ferry  bearers  boss  keep      (none named: all of them)
##   ./godot --disable-vsync --path . res://tools/test_understair.tscn -- play shots [only=<name>]
##   renders screens/understair_NN_name.png (needs a window); "action" renders the fights and the things that move

const N := 0.0             # rig yaw that makes "forward" north / west / south / east
const W := PI / 2.0
const S := PI
const E := -PI / 2.0
const LOW := -9.0
const MID := 9.0
const TOP := 18.0

const BEFORE: Array = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle", "updraft"]
const ALL: Array = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle", "updraft", "breath"]
## What is done by the time she leaves the cradle, and by the time the great door is open.
const TO_BREATH: Array = ["sampler", "k1", "roofs", "l_well", "k2", "l_works", "k3", "l_bier", "bearers", "cradle", "quench", "flight"]
const TO_DOOR: Array = ["sampler", "k1", "roofs", "l_well", "k2", "l_works", "k3", "l_bier", "bearers", "cradle", "quench", "flight", "narrow", "hook", "scales", "lamp_a", "shell", "k4", "garden_door", "lantern", "lamp_c", "chapel", "procession", "three", "lamp_b", "l_stage", "watergate", "lamp_d"]

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: UnderStair
var fails := 0
var passes := 0


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	await _boot()
	if args.has("shots"):
		await _shots(args)
	elif args.has("action"):
		await _action(args)
	else:
		var parts: Dictionary = {"plan": _plan, "top": _top, "niches": _niches, "garden": _garden, "works": _works, "chapel": _chapel, "scales": _scales, "ferry": _ferry, "bearers": _bearers, "boss": _boss, "keep": _keep}
		var named := false
		for k: String in parts:
			named = named or args.has(k)
		for k: String in parts:
			if args.has(k) or not named:
				print("\n---- part: ", k)
				await (parts[k] as Callable).call()
	print("RESULT: %d passed, %d failed" % [passes, fails])
	get_tree().quit(mini(fails, 1))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
	# something a riddle opened is being shown (Reveal): it is read, then watched to the end, as a player would
	var w := 0
	while Reveal.busy > 0 and w < 900:
		if GameState.message_text != "":
			GameState.clear_all_messages()
		await get_tree().physics_frame
		w += 1


func ok(label: String, cond: bool, note: String = "") -> void:
	if cond:
		passes += 1
	else:
		fails += 1
	print("%s  %s%s" % ["PASS" if cond else "FAIL", label, ("   [" + note + "]") if note != "" else ""])


func _boot() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(40)
	ember = main.player
	rig = main.rig
	GameState.time_scale = 0.0


func arrive(items: Array = BEFORE, marks: Array = []) -> void:
	GameState.new_game()
	for id: String in items:
		GameState.items[id] = true
	var rec: Dictionary = {}
	for m: String in marks:
		rec[m] = true
	GameState.flags["dng_understair"] = rec
	GameState.max_hearts = 9
	GameState.heal_full()
	await enter_again()


func enter_again() -> void:
	GameState.clear_all_messages()
	if main.area != null:
		main.area.queue_free()
		main.area = null
		await get_tree().process_frame
		await get_tree().process_frame
	var t0: int = Time.get_ticks_msec()
	f = UnderStair.new()
	f.name = "Area"
	print("built in %d ms" % (Time.get_ticks_msec() - t0))
	main.area = f
	main.area_name = "understair"
	main.add_child(f)
	main._apply_mood("dungeon")
	var sp: Array = f.spawn_for("")
	ember.global_position = sp[0]
	ember.rotation.y = sp[1]
	ember.velocity = Vector3.ZERO
	ember.frozen = false
	ember.breath_left = 1.0
	ember.raised = null
	rig.global_position = ember.global_position + Vector3(0, 1.35, 0)
	rig.yaw = float(sp[1]) + PI
	await _frames(20)


func tp(pos: Vector3, yaw: float, settle: int = 20) -> void:
	ember.global_position = pos
	ember.velocity = Vector3.ZERO
	rig.yaw = yaw
	rig.global_position = pos + Vector3(0, 1.35, 0)
	ember.rotation.y = yaw + PI
	await _frames(settle)
	GameState.clear_all_messages()
	await _frames(2)


func quiet() -> void:
	for pk: Dictionary in f._packs:
		pk["done"] = true
	for s: Dictionary in f._says:
		s["done"] = true


# ---------------------------------------------------------------- pictures

func _only(name_: String, args: PackedStringArray) -> bool:
	for a in args:
		if a.begins_with("only="):
			for q in a.substr(5).split(","):
				if name_.contains(q):
					return true
			return false
	return true


func _snap(name_: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/understair_%s.png" % name_)
	print("saved understair_%s.png   fps %d  room %s" % [name_, Engine.get_frames_per_second(), f.here])


func _shots(args: PackedStringArray) -> void:
	var list: Array = [
		["01_landing", Vector3(0, TOP + 0.1, 3.0), N, -0.10], ["01b_landing_out", Vector3(0, TOP + 0.1, -2.6), S, 0.0],
		["02_street", Vector3(0, TOP + 0.1, -9.6), N, -0.02], ["02b_street_back", Vector3(2.0, TOP + 0.1, -28.0), S + 0.2, 0.0], ["03_frieze", Vector3(-2.6, TOP + 0.1, -25.4), N + 0.55, -0.02],
		["04_parlour", Vector3(-18.8, TOP + 0.1, -20.0), W, -0.12], ["05_sampler", Vector3(-25.0, TOP + 0.1, -16.6), S + 0.35, -0.02],
		["06_tallow", Vector3(19.0, TOP + 0.1, -18.4), E + 0.3, -0.05], ["07_tallow_loft", Vector3(27.0, TOP + 0.1, -16.8), N - 0.1, 0.22],
		["08_well_top", Vector3(-4.2, TOP + 0.1, -38.6), N - 0.3, -0.25], ["09_well_down", Vector3(5.6, TOP + 0.1, -41.6), N + 0.5, -0.75], ["10_well_mid", Vector3(-9.8, MID + 0.1, -44.4), E - 0.1, 0.05], ["11_well_foot", Vector3(8.0, LOW + 0.1, -40.6), N + 0.7, 0.25],
		["12_great_door", Vector3(0, LOW + 0.1, -54.4), N, 0.0], ["13_ossuary", Vector3(-19.4, MID + 0.1, -47.0), W, -0.08], ["14_lids", Vector3(-31.0, MID + 0.1, -48.6), W, -0.02], ["15_ossuary_narrow", Vector3(-26.0, MID + 0.1, -49.0), N + 0.1, -0.1],
		["16_eggshell", Vector3(-28.0, MID + 0.1, -29.6), S, -0.35], ["17_eggshell_far", Vector3(-34.8, MID + 0.1, -15.2), N - 0.8, -0.3], ["18_quiet", Vector3(-28.0, MID + 0.1, -67.0), N, -0.10], ["19_quiet_pans", Vector3(-32.0, MID + 0.1, -83.6), S + 0.4, -0.2],
		["20_garden", Vector3(18.4, MID + 0.1, -48.0), E, -0.12], ["21_garden_gate", Vector3(28.0, MID + 0.1, -53.0), N, -0.05], ["22_garden_south", Vector3(33.0, MID + 0.1, -50.0), S + 0.6, -0.1], ["23_lantern", Vector3(28.0, MID + 0.1, -73.4), N, -0.05], ["24_arbour", Vector3(43.0, MID + 0.1, -75.0), E, -0.02],
		["25_works", Vector3(18.0, 0.1, -46.6), E, -0.22], ["26_works_bell", Vector3(29.4, 0.1, -44.0), S + 0.3, -0.05], ["27_mould", Vector3(27.0, 0.1, -67.4), N, -0.12], ["28_bearers", Vector3(0, 0.1, -29.8), S, -0.08], ["29_cradle", Vector3(19.4, 0.1, -16.8), E, -0.12],
		["30_chapel", Vector3(-18.6, 0.1, -47.0), W, -0.12], ["31_chapel_side", Vector3(-20.0, 0.1, -39.8), W - 0.5, -0.25], ["32_vestry", Vector3(-28.0, 0.1, -31.0), S, -0.08], ["33_scales", Vector3(-28.0, 0.1, -66.6), N, 0.05],
		["34_quench", Vector3(18.2, LOW + 0.1, -44.0), E - 0.2, -0.1], ["35_stage", Vector3(-19.8, LOW + 0.1, -47.0), W, -0.08], ["36_canal", Vector3(-30.4, LOW + 0.1, -63.0), N, -0.12], ["37_canal_far", Vector3(-30.4, LOW + 0.1, -87.8), S, -0.12], ["38_farbank", Vector3(-29.4, LOW + 0.1, -99.6), N + 0.2, -0.05], ["39_farbank_crack", Vector3(-32.8, LOW + 0.1, -110.8), W, -0.05],
		["40_sleep", Vector3(0, LOW + 0.1, -66.4), N, 0.05], ["41_sleep_side", Vector3(-10.53, LOW + 0.1, -74.49), E - 0.5, 0.0], ["42_root", Vector3(0.0, LOW + 0.1, -105.6), N, -0.15], ["43_root_map", Vector3(0.0, LOW + 0.1, -108.2), N, -0.6], ["44_root_out", Vector3(-4.0, LOW + 0.1, -113.6), E - 0.3, -0.05], ["45_root_west", Vector3(3.0, LOW + 0.1, -112.2), W, -0.05]]
	await arrive(ALL, TO_DOOR if args.has("after") else TO_BREATH)
	quiet()
	f.boss_state = 9
	f.bier_state = 9
	for e: Array in list:
		if not _only(e[0], args):
			continue
		rig.pitch = e[3]
		await tp(e[1], e[2], 30)
		rig.pitch = e[3]
		await _frames(6)
		await _snap(e[0])


var _cam: Camera3D

## Looks at `at` from `from` with a free camera, and saves what it sees.
func _look(name_: String, from: Vector3, at: Vector3, args: PackedStringArray) -> void:
	if not _only(name_, args):
		return
	GameState.clear_all_messages()
	_cam.look_at_from_position(from, at)
	_cam.make_current()
	main.hud.visible = false
	await _snap(name_)


func _action(args: PackedStringArray) -> void:
	_cam = Camera3D.new()
	_cam.fov = 55.0
	add_child(_cam)
	await arrive(ALL, TO_BREATH)
	quiet()
	f.bier_state = 9
	f.boss_state = 9
	# the bearers, in every pose
	if _only("a_bier", args):
		await tp(Vector3(-8, 0.1, -12), N, 20)
		var b := UnderStairBearers.new()
		b.arena = f.BIER
		b.position = f.BIER
		f.add_child(b)
		b.set_physics_process(false)
		for e: Array in [["walk", 1.0, 0], ["dip", 0.8, 0], ["run", 0.4, 0], ["stars", 1.0, 0], ["creak", 0.8, 2], ["swing", 0.5, 2], ["stand", 0.9, 4], ["hop", 0.3, 4], ["land", 0.3, 4], ["gasp", 1.2, 4], ["over", 1.2, 4]]:
			for k in 4:
				b.men[k]["down"] = k < int(e[2])
				(b.men[k]["node"] as Node3D).visible = k >= int(e[2])
			b.state = e[0]
			for i in 40:
				b.st = float(e[1])
				b._t += 0.016
				b.velocity = b.global_basis.z * (2.0 if e[0] in ["walk", "run"] else 0.0)
				b._pose(0.016, b.up_men())
			b.global_position.y = 0.9 if e[0] == "hop" else 0.05
			await _look("a_bier_%s" % e[0], f.BIER + Vector3(4.6, 2.6, 5.2), f.BIER + Vector3(0, 1.1, 0), args)
		b.queue_free()
	# the chandler, in every pose
	if _only("a_wick", args):
		await tp(f.SLEEP + Vector3(-9, 0.1, 6), N, 20)
		var c := UnderStairChandler.new()
		c.arena = f.SLEEP
		c.position = f.SLEEP
		f.add_child(c)
		c.set_physics_process(false)
		if f.chandler:
			f.chandler.visible = false
		for e: Array in [["wait", 1.0, 1], ["walk", 1.0, 1], ["raise", 0.8, 1], ["sweep", 0.3, 1], ["stuck", 0.8, 1], ["shed", 0.3, 1], ["tend", 1.5, 1], ["flinch", 0.2, 1], ["light", 1.2, 2], ["gutter", 2.0, 2], ["clutch", 1.0, 3], ["open", 0.9, 3], ["pinch", 0.4, 3], ["hush", 1.0, 3], ["sleep", 4.0, 3]]:
			c.stage = e[2]
			c._stub.visible = int(e[2]) == 3
			c._pole.visible = int(e[2]) < 3
			c.state = e[0]
			for i in 90:
				c.st = float(e[1])
				c._t += 0.016
				c._pose(0.016)
			await _look("a_wick_%s" % e[0], f.SLEEP + Vector3(3.4, 2.4, 6.2), f.SLEEP + Vector3(0, 1.7, 0), args)
			if e[0] == "walk":
				await _look("a_wick_face", f.SLEEP + Vector3(0.7, 3.3, 2.6), f.SLEEP + Vector3(0, 3.0, 0), args)
			if e[0] in ["walk", "tend"]:
				await _look("a_wick_%s_back" % e[0], f.SLEEP + Vector3(-3.0, 2.8, -5.6), f.SLEEP + Vector3(0, 1.8, 0), args)
		c.queue_free()
	# the folk, close to; and one of them up
	if _only("a_folk", args):
		await tp(Vector3(-19.6, 0.1, -46.0), N, 20)
		var x := -4.0
		for k: String in ["child", "baker", "dog", "widow", "ringer", "porter", "bearer", "ferryman", "girl"]:
			var p := UnderStairFolk.new(k)
			p.position = Vector3(0, 0, 0)
			var h := Node3D.new()
			h.position = f.BIER + Vector3(x, 0, 2.0)
			h.add_child(p)
			f.add_child(h)
			x += 1.0
		await tp(Vector3(-8, 0.1, -12), N, 20)
		await _look("a_folk", f.BIER + Vector3(0, 1.9, 8.6), f.BIER + Vector3(0, 0.9, 2.0), args)
	if _only("a_raised", args):
		for e: Array in [["usher", Vector3(-5, 0, -53)], ["ferryman", Vector3(-31.4, LOW, -63.6)], ["doorman", Vector3(-25.0, MID, -75.8)], ["dog", Vector3(-30, 0, -57)]]:
			var r: Raised = await raise(e[0])
			await _frames(30)
			if r:
				var at: Vector3 = r.global_position
				await _look("a_raised_%s" % e[0], at + (_mid(at) - at).normalized() * 4.0 + Vector3(0.8, 1.9, 0.8), at + Vector3(0, 0.8, 0), args)
				if e[0] == "ferryman":
					await _frames(240)
					await _look("a_raised_ferry", f.boat.global_position + Vector3(4.6, 2.4, 1.0), f.boat.global_position + Vector3(0, 0.8, 0), args)
				if f.ally():
					f.ally().let_go()
				await _frames(50)
	if _only("a_rings", args):
		await tp(Vector3(28, 0.1, -56.0), N, 20)
		f.b_bell.set_whole(true)
		for i in 3:
			f._ring(i)
		await _frames(150)
		await _look("a_rings", Vector3(28, 6.6, -57.2), Vector3(28, 0, -47.0), args)
	if _only("a_cast", args):
		await tp(Vector3(28, MID + 0.1, -68.6), N, 20)
		f.wash_lamp.set_lit(false)
		await _frames(90)
		await _look("a_cast_wrong", Vector3(28.0, MID + 3.4, -73.6), Vector3(27.6, MID + 1.9, -86.0), args)
		f.stop = f.FIT
		await _frames(300)
		await _look("a_cast_right", Vector3(28.0, MID + 3.4, -73.6), Vector3(27.6, MID + 1.9, -86.0), args)
	if _only("a_line", args):
		await tp(Vector3(-20, 0.1, -48), W, 20)
		for k in 4:
			f._take_place(k, f.ORDER[k], true)
		await _look("a_line", Vector3(-24.0, 2.6, -41.6), Vector3(-28.6, 0.7, -48), args)
	if _only("a_canal", args):
		await tp(Vector3(-31.4, LOW + 0.1, -89.0), S, 20)
		await _look("a_canal", Vector3(-28.4, LOW + 2.6, -89.8), Vector3(-30.4, LOW + 0.6, -78.0), args)
	main.hud.visible = true


# ---------------------------------------------------------------- helpers

func use(it: Interactable, wait: int = 4) -> String:
	GameState.clear_all_messages()
	it.action.call()
	var t: String = GameState.message_text
	await _frames(wait)
	return t


func press(a: String, hold: int = 3) -> void:
	GameState.clear_all_messages()
	await _frames(2)
	Input.action_press(a)
	await _frames(hold)
	Input.action_release(a)
	await _frames(3)


## The breath, tapped and held, as a player does it. (`full`: she has stood on a grating first.)
func blow(full: bool = true) -> void:
	if full:
		ember.breath_left = 1.0
	await _frames(2)
	await press("breath", 4)
	await _frames(20)


func raise(name_: String, full: bool = true) -> Raised:
	if full:
		ember.breath_left = 1.0
	var r: Remains = f.laid_out[name_]
	await tp(r.global_position + Vector3(0.0, 0.3, 0.0) + (_mid(r.global_position) - r.global_position).normalized() * 1.3, N, 12)
	await press("breath", 32)
	await _frames(45)
	return f.ally()


func _mid(p: Vector3) -> Vector3:
	var id: String = f.room_at(p)
	return (f.R(id).c if id != "" else p + Vector3(1, 0, 0)) * Vector3(1, 0, 1) + Vector3(0, p.y, 0)


func stay() -> void:
	await press("breath", 32)


## Leads whoever is up to a spot by walking her there and past it.
func lead(to: Vector3, limit: int = 900) -> void:
	for i in limit:
		GameState.clear_all_messages()
		var r: Raised = f.ally()
		if r == null or Vector2(r.global_position.x - to.x, r.global_position.z - to.z).length() < 1.7:
			break
		# she stands so that the place behind her left shoulder is the spot
		var d: Vector3 = (to - r.global_position) * Vector3(1, 0, 1)
		var goal: Vector3 = to + d.normalized() * 1.2
		var g: Vector3 = (goal - ember.global_position) * Vector3(1, 0, 1)
		if g.length() > 0.3:
			rig.yaw = atan2(-g.x, -g.z)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _frames(2)


func egg() -> PhoenixEgg:
	return PhoenixEgg.out(get_tree())


func lay(at: Vector3, yaw: float = N) -> void:
	if egg() != null:
		egg().take_back()
		await _frames(2)
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	await tp(at - fwd * 0.62 + Vector3(0, 0.05, 0), yaw, 14)
	await press("egg")
	await _frames(12)


func go(yaw: float, frames: int, stop: Callable = Callable(), ash: bool = false) -> void:
	rig.yaw = yaw
	await _frames(4)
	Input.action_press("move_forward")
	for i in frames:
		GameState.clear_all_messages()
		if ash and i == 10:
			Input.action_press("ash")
		if ash and i == 13:
			Input.action_release("ash")
		await get_tree().physics_frame
		if stop.is_valid() and stop.call():
			break
	Input.action_release("move_forward")
	await _frames(2)


func kill_all() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e is UnderStairChandler and not e is UnderStairBearers and not e is UnderStair.Lean and not e is UnderStairChandler.Cue:
			e.queue_free()
	await _frames(2)


func keys_match(label: String) -> void:
	ok("keys and locks agree: " + label, GameState.keys + f.keys_left() == f.locks_left(), "%d in hand, %d to find, %d locks" % [GameState.keys, f.keys_left(), f.locks_left()])


func out(d: StaticBody3D) -> bool:
	return f.is_open(d)


func fresh() -> void:
	GameState.heal_full()
	GameState.clear_all_messages()


# ---------------------------------------------------------------- the plan of it, and what it says

func _plan() -> void:
	var bad: Array[String] = []
	var letters := 0
	for file: String in ["", "_kit", "_streets", "_niches", "_works", "_deeps", "_lofts", "_bearers", "_chandler", "_folk"]:
		var t: String = FileAccess.get_file_as_string("res://scripts/world/understair%s.gd" % file)
		for w: String in ["First Phoenix", "three embers", "You are the Phoenix", "you are the Phoenix", "Hollow King", "Hearthvale"]:
			if t.contains(w):
				bad.append(file + ": " + w)
		letters += t.length()
	ok("nobody says what she is, or where he is", bad.is_empty(), str(bad))
	await arrive()
	ok("thirty-one rooms on four levels (the Rope Shaft is on two)", f.room_list.size() == 32, "%d with the stair's four floors" % f.room_list.size())
	keys_match("arriving")
	ok("four locks, four keys", f.locks_left() == 4 and f.keys_left() == 4)
	# nobody and nothing hangs in the air or is sunk: whoever lies about lies on a floor
	for n: String in f.laid_out:
		var r: Remains = f.laid_out[n]
		var q := PhysicsRayQueryParameters3D.create(r.global_position + Vector3(0, 0.5, 0), r.global_position - Vector3(0, 1.0, 0), 1)
		var hit: Dictionary = f.get_world_3d().direct_space_state.intersect_ray(q)
		ok("%s lies on something" % n, not hit.is_empty() and absf((hit["position"] as Vector3).y - r.global_position.y) < 0.2, "%.2f" % (r.global_position.y - (hit["position"] as Vector3).y if not hit.is_empty() else -9.0))
	# every place a fall can put her back to is a floor she can stand on
	for r in f.room_list:
		if r.back == Vector3.INF:
			ok("%s has a place to come back to" % r.id, false)
			continue
		var cap := CapsuleShape3D.new()
		cap.radius = 0.26
		cap.height = 1.6
		var sq := PhysicsShapeQueryParameters3D.new()
		sq.shape = cap
		sq.transform = Transform3D(Basis.IDENTITY, r.back + Vector3(0, 0.75, 0))
		sq.collision_mask = 5
		sq.exclude = [ember.get_rid()]
		var free: bool = f.get_world_3d().direct_space_state.intersect_shape(sq, 1).is_empty()
		var q := PhysicsRayQueryParameters3D.create(r.back + Vector3(0, 0.3, 0), r.back - Vector3(0, 1.0, 0), 1)
		ok("the place %s puts her back to is clear, and a floor" % r.id, free and not f.get_world_3d().direct_space_state.intersect_ray(q).is_empty())
	# nothing to be picked up lies out in the dark behind a wall
	var lost: Array[String] = []
	for s: Node in f.find_children("*", "Sunstone", true, false):
		if not f.in_keep((s as Node3D).global_position):
			lost.append(str((s as Node3D).global_position.snappedf(0.1)))
	ok("every sunstone lies inside a room", lost.is_empty(), str(lost))


# ---------------------------------------------------------------- y 18

func _top() -> void:
	await arrive()
	quiet()
	await tp(Vector3(0, TOP + 0.1, 3.4), S)
	ok("the way back up is there", GameState.prompt_text.begins_with("Go back up"), GameState.prompt_text)
	await tp(Vector3(0, TOP + 0.1, -29.8), N)
	await go(N, 120)
	ok("the stair door is locked", ember.global_position.z > -35.0)
	# the loft: bars, and only wings and ash get to the chest
	await tp(Vector3(28.0, TOP + 4.4, -27.5), N)
	ok("the loft bears her", ember.is_on_floor() and ember.global_position.y > TOP + 4.0, "%.1f" % ember.global_position.y)
	ok("no opening the chest through the bars", not GameState.prompt_text.begins_with("Open"), GameState.prompt_text)
	await go(N, 40)
	ok("bars stop her", ember.global_position.z > -28.3, "%.1f" % ember.global_position.z)
	await tp(Vector3(28.0, TOP + 4.4, -27.3), N)
	await go(N, 60, Callable(), true)
	ok("ash goes through", ember.global_position.z < -28.3, "%.1f" % ember.global_position.z)
	await _frames(60)
	ok("and there is the chest", GameState.prompt_text.begins_with("Open"), GameState.prompt_text)
	f.chest_k1.open()
	await _frames(30)
	fresh()
	ok("key 1", f.done("k1") and GameState.keys == 1)
	await _frames(70)
	ok("the front of the shop shuts, and the back opens", not out(f.shop_door) and out(f.back_door))
	# the dipping house
	await tp(Vector3(49.4, TOP + 0.1, -14.6), S, 30)
	quiet()
	var h0: int = GameState.hearts
	await tp(Vector3(60.4, TOP - 0.6, -8.0), S, 40)
	ok("whoever falls in the wax is put back at the side, a heart poorer", ember.global_position.distance_to(Vector3(48.0, TOP, -15.2)) < 2.0 and GameState.hearts == h0 - 1, "%s, %d of %d" % [ember.global_position, GameState.hearts, h0])
	fresh()
	var lo := 99.0
	var hi := -99.0
	for i in 330:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		lo = minf(lo, f.frames[1].global_position.y)
		hi = maxf(hi, f.frames[1].global_position.y)
	ok("the frames come up to the floor and go down under the wax", hi > TOP - 0.05 and lo < f.WAX_Y, "%.2f to %.2f" % [lo, hi])
	# the court, and the alley
	await tp(Vector3(28.4, TOP + 0.1, -0.8), W, 30)
	ok("the back court is a room of its own", f.here == "court", f.here)
	quiet()
	await use(f.court_door.get_meta("bolt"), 80)
	ok("the bolt on the alley goes back, and the front of the shop is open again", f.done("roofs") and out(f.court_door) and out(f.shop_door))
	fresh()
	await tp(Vector3(28.0, TOP + 4.4, -29.0), S)
	await tp(Vector3(28.0, TOP + 4.4, -29.0), S)
	await go(S, 60, Callable(), true)
	ok("and out again", ember.global_position.z > -28.0)
	await use(f.lock_well.find_children("*", "Interactable", true, false)[0] as Interactable, 120)
	ok("the stair opens", out(f.lock_well) and GameState.keys == 0)
	await arrive(BEFORE, ["k1", "roofs", "l_well"])
	quiet()
	for e: Array in [[f.sampler_it, "MABEL"], [f.orders_it, "Wick"], [f.frieze_it, "bell ringer"], [f.rope_it, "scissors"]]:
		await use(e[0])
		var t := ""
		for m in [GameState.message_text] + _queue():
			t += str(m)
		ok("reads: " + e[1], t.contains(e[1]))
	# down the whole stair on foot, floor by floor
	await tp(Vector3(6.2, TOP + 0.1, -41.8), N)
	ok("the stair hangs together", await _wind_down(TOP, MID) and await _wind_down(MID, 0.0))
	ok("the lowest turn is down", not f.b_flight.on)
	await tp(Vector3(9.0, LOW + 0.1, -41.0), N)
	await _look_mend(f.b_flight)
	ok("and can be mended, for good", f.b_flight.on and f.done("flight"))
	await tp(Vector3(5.6, 0.1, -42.6), N)
	ok("and walked", await _wind_down(0.0, LOW))
	ok("and up again", await _wind_up(LOW, 0.0))


func _queue() -> Array:
	var q: Variant = GameState.get("_queue")
	return q if q is Array else []


func _look_mend(b: Broken) -> void:
	var at: Vector3 = b.to_global(b.centre) - ember.global_position - Vector3(0, 1.35, 0)
	rig.yaw = atan2(-at.x, -at.z)
	rig.pitch = clampf(atan2(at.y, Vector2(at.x, at.z).length()), -1.2, 0.5)
	await _frames(24)
	await press("rekindle")
	await _frames(75)
	rig.pitch = -0.2


func _wind_down(y0: float, y1: float) -> bool:
	return await _wind(y0, y1, -1.0)


func _wind_up(y0: float, y1: float) -> bool:
	return await _wind(y0, y1, 1.0)


func _wind(_y0: float, y1: float, sgn: float) -> bool:
	for i in 1500:
		GameState.clear_all_messages()
		var p: Vector3 = ember.global_position
		if absf(p.y - y1) < 0.22 and i > 60:
			break
		var a: float = atan2(p.z + 48.0, p.x)
		var b: float = a + sgn * 0.3
		var to := Vector3(cos(b) * 5.35, 0, -48.0 + sin(b) * 5.35) - p
		rig.yaw = atan2(-to.x, -to.z)
		Input.action_press("move_forward")
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _frames(4)
	return absf(ember.global_position.y - y1) < 0.6


# ---------------------------------------------------------------- y 9, west

func _niches() -> void:
	await arrive(BEFORE, ["k1", "roofs", "l_well"])
	quiet()
	for k in f.lids.size():
		if k == f.RIGHT_LID:
			continue
		await use(f.lids[k][0])
		var before: int = GameState.keys
		await use(f.lids[k][0])
		ok("lid %d answers, and has no key" % (k + 1), GameState.keys == before and not f.done("k2"))
	fresh()
	await use(f.lids[f.RIGHT_LID][0])
	ok("the first look only reads", not f.done("k2") and (f.lids[f.RIGHT_LID][0] as Interactable).prompt == "Knock")
	await use(f.lids[f.RIGHT_LID][0], 60)
	ok("Mabel has the key", f.done("k2") and GameState.keys == 1)
	await use(f.lids[f.RIGHT_LID][0])
	await use(f.lids[f.RIGHT_LID][0])
	ok("only one", GameState.keys == 1)
	keys_match("after the lids")
	# the second key goes nowhere it would be wasted
	fresh()
	for e: Array in [[f.lock_bier, "PLEASE RING"], [f.lock_stage, "CLOSED"]]:
		var it: Interactable = (e[0] as Node).find_children("*", "Interactable", true, false)[0]
		it.action.call()
		ok("before its time, that lock takes no key: " + str(e[1]), GameState.keys == 1 and it.enabled and not out(e[0]) and GameState.message_text.contains(e[1]), GameState.message_text.left(60))
		GameState.clear_all_messages()
	ok("the ledger has nothing to add before the sampler is seen", not f.done("sampler"))
	await use(f.sampler_it)
	(f.ledger_it as Interactable).action.call()
	var told := ""
	for m in [GameState.message_text] + _queue():
		told += str(m)
	ok("...and the family to add once it has been", told.contains("MABEL did not wed"), told.left(80))
	fresh()
	# the candle walk and the rope shaft
	for pk: Dictionary in f._packs:
		if pk["name"] == "walk":
			pk["done"] = false
	await tp(Vector3(0, MID + 0.1, -67.0), N, 30)
	ok("the candle walk", f.here == "walk" and f.foes.has("walk"), f.here)
	quiet()
	await tp(Vector3(25.0, MID + 0.4, -101.8), N, 130)
	ok("down the rope shaft on to its floor", f.here == "shaft0" and absf(ember.global_position.y) < 0.3, "%s %s" % [f.here, ember.global_position])
	quiet()
	await use(f.lock_works.find_children("*", "Interactable", true, false)[0] as Interactable, 120)
	ok("lock 2, on the back door of the works", out(f.lock_works) and GameState.keys == 0)
	keys_match("after lock 2")
	await use(f.works_bolt, 80)
	ok("the front door of the works opens from the stair", out(f.works_door))
	fresh()
	# without the breath the narrow door is shut to her, to an egg, and to a leap
	await tp(Vector3(-28, MID + 0.1, -54.6), N)
	ok("the living do not open the narrow door", not out(f.narrow) and not f.narrow_plate.down)
	fresh()
	await tp(Vector3(-28, MID + 0.1, -52.6), N)
	await go(N, 40, Callable(), true)
	await _frames(70)
	ok("ash does", f.done("narrow") and out(f.narrow))
	# ...and one of the dead does as well (on another day)
	await arrive(BEFORE, ["sampler", "k1", "roofs", "l_well", "k2"])
	quiet()
	await lay(Vector3(-28, MID, -54.6))
	ok("nor does an egg", not f.narrow_plate.down)
	egg().take_back()
	GameState.items["breath"] = true
	var r: Raised = await raise("porter")
	ok("somebody gets up", r != null)
	await lead(Vector3(-28, MID, -54.6))
	await stay()
	await _frames(50)
	ok("and the door knows him, and he may lie down again", f.done("narrow") and f.ally() == null)
	await _frames(70)
	ok("it stays open", out(f.narrow))
	# the eggshell room
	f.thank()
	await _frames(50)
	await tp(Vector3(-28, MID + 0.1, -29.6), S)
	await tp(Vector3(-29.0, MID + 0.3, -21.2), S, 50)
	ok("the living go through the crust", ember.global_position.y < 7.5, "%.1f" % ember.global_position.y)
	await tp(Vector3(-23.0, 6.6, -25.0), S)
	await go(S, 170)
	ok("and the steps bring her up again", ember.global_position.y > MID - 0.2, "%s" % ember.global_position)
	ok("no key through the cage", not (f.chest_k4._inter as Interactable).enabled)
	r = await raise("light")
	ok("the child gets up on the crust, and it holds", r != null and r.global_position.y > MID - 0.2, "%s" % (r.global_position if r else Vector3.ZERO))
	# round by the north rail and the west one, she outside and it inside
	for p: Vector3 in [Vector3(-26.0, MID, -29.6), Vector3(-34.6, MID, -27.4), Vector3(-34.9, MID, -21.2), Vector3(-34.9, MID, -17.8), Vector3(-33.6, MID, -16.0)]:
		await _run_to(p, 5.0)
	await _frames(40)
	r = f.ally()
	ok("it follows on its own side of the rail", f.done("shell") or r != null and f.CRUST.has_point(Vector2(r.global_position.x, r.global_position.z)), "%s" % (r.global_position if r else Vector3.ZERO))
	for q: Vector3 in [Vector3(-34.9, MID, -17.2), Vector3(-34.6, MID, -18.8), Vector3(-33.0, MID, -16.1), Vector3(-31.6, MID, -16.1)]:
		if f.done("shell"):
			break
		await _run_to(q, 3.0)
		await _frames(50)
	ok("and its weight, which is nothing, is enough", f.done("shell"))
	await _frames(80)
	f.chest_k4.open()
	await _frames(20)
	ok("key 4", f.done("k4"))
	fresh()
	# spent half way
	await enter_again()
	quiet()
	ok("the cage stays up", f.shell_cage.position.y > MID + 3.0 and GameState.keys == 2, "%.1f, %d keys" % [f.shell_cage.position.y, GameState.keys])


func _run_to(p: Vector3, seconds: float) -> void:
	for i in int(seconds * 60.0):
		GameState.clear_all_messages()
		var d: Vector3 = (p - ember.global_position) * Vector3(1, 0, 1)
		if d.length() < 0.35:
			break
		rig.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _frames(2)


# ---------------------------------------------------------------- y 9, east

func _garden() -> void:
	await arrive(ALL, TO_BREATH)
	quiet()
	await tp(Vector3(9.0, MID + 0.1, -50.4), E)
	ok("the garden will not sleep", not out(f.door_garden))
	GameState.hearts = 5
	await blow(false if ember.breath_left < 1.0 else true)
	ok("a tap heals and blows the lamp out, both", GameState.hearts == 8 and not f.eye_lamp.lit and f.done("garden_door"), "hearts %d" % GameState.hearts)
	await _frames(70)
	ok("and the door sinks", out(f.door_garden))
	fresh()
	await tp(Vector3(23.4, MID + 0.1, -52.6), N)
	ok("pale creeper is shut in the light", (f.hedges[0]["k"] as float) < 0.1)
	await blow()
	ok("at full hearts a breath still does candles", not f.l_beds[0].lit and ember.breath_left < 0.5)
	await _frames(80)
	ok("one lamp is not enough", (f.hedges[0]["k"] as float) < 0.1)
	await tp(Vector3(32.6, MID + 0.1, -52.6), N)
	await blow(false)
	ok("no breath, no wind", f.l_beds[1].lit)
	await blow()
	await _frames(90)
	ok("both dark: the pale one opens", (f.hedges[0]["k"] as float) > 0.9)
	await tp(Vector3(28, MID + 0.1, -58.2), N)
	await go(N, 100)
	ok("she can go in, and not past the gold one", ember.global_position.z < -60.0 and ember.global_position.z > -64.4, "%.1f" % ember.global_position.z)
	await lay(Vector3(28, MID, -59.6))
	await _frames(80)
	ok("an egg set too near does not shut the pale one on her", (f.hedges[0]["k"] as float) > 0.9)
	await tp(Vector3(28, MID + 0.1, -56.0), N)
	await _frames(90)
	ok("...but once she has stepped back, it does", (f.hedges[0]["k"] as float) < 0.1, "%.1f" % f.hedges[0]["k"])
	await tp(Vector3(28, MID + 0.1, -61.5), N)
	await lay(Vector3(28, MID, -62.6))
	await _frames(80)
	ok("the egg is light enough for the gold one", (f.hedges[1]["k"] as float) > 0.9 and (f.hedges[0]["k"] as float) > 0.9, "%.1f %.1f" % [f.hedges[1]["k"], f.hedges[0]["k"]])
	await go(N, 150)
	ok("and she is through", ember.global_position.z < -66.0, "%.1f" % ember.global_position.z)
	await press("egg", 45)
	await _frames(80)
	ok("called home, it shuts again", egg() == null and (f.hedges[1]["k"] as float) < 0.1)
	await lay(Vector3(28, MID, -65.6), S)
	await _frames(80)
	ok("and opens again from this side", (f.hedges[1]["k"] as float) > 0.9)
	egg().take_back()
	# lit again by a bolt, it is all to do again
	f.l_beds[0].on_flare(f.l_beds[0].global_position + Vector3(0, 1.2, 0))
	ok("fire wakes a lamp", f.l_beds[0].lit)
	f.l_beds[0].set_lit(false)
	# the third lamp opens the gold alcove
	await tp(Vector3(20.1, MID + 0.1, -38.9), N)
	f.l_beds[2].on_flare(f.l_beds[2].global_position + Vector3(0, 1.2, 0))
	await _frames(80)
	ok("the alcove opens in the light", (f.hedges[2]["k"] as float) > 0.9)
	# the lantern room
	await tp(Vector3(28, MID + 0.1, -68.6), N)
	ok("the shadows are washed out", f._shadow_mat.albedo_color.a < 0.2)
	f.stop = f.FIT
	await _frames(300)
	ok("the right place is no use with the wrong light on", not f.done("lantern"))
	f.stop = Vector2i(0, 0)
	await tp(Vector3(27.0, MID + 0.1, -83.0), W)
	await blow()
	await _frames(60)
	ok("blown out, they are black", f._shadow_mat.albedo_color.a > 0.7)
	var seen := 0
	for x in 5:
		for y in 3:
			f.stop = Vector2i(x, y)
			if f.stop == f.FIT:
				continue
			for i in 160:
				await get_tree().physics_frame
			seen += 1 if f.done("lantern") else 0
	ok("fourteen wrong places do nothing", seen == 0)
	f.stop = Vector2i(0, 0)
	f._dir = Vector2i(1, 1)
	await _frames(260)
	for i in 3:
		await use(f.lever_x, 90)
	await use(f.lever_y, 120)
	var off := 0.0
	for k in 3:
		off = maxf(off, f.shadow_of(k).distance_to([Vector2(22.6, 2.6), Vector2(28.21, 1.716), Vector2(33.08, 1.364)][k]))
	ok("three across and one up: every hand is full", f.done("lantern") and off < 0.15, "%s, off by %.2f" % [f.stop, off])
	await _frames(80)
	ok("the arbour opens", out(f.door_arbour))
	fresh()
	await tp(Vector3(46.8, MID + 0.1, -75), E)
	await blow()
	ok("the lamp of the garden is out", f.done("lamp_c") and not f.lamp_c.lit)
	ok("and so is its little one, on the great door", not f._door_lamps[0].lit and f._door_lamps[1].lit)
	f.lamp_c.on_flare(f.lamp_c.global_position + Vector3(0, 1.2, 0))
	ok("and nothing wakes it", not f.lamp_c.lit)
	fresh()


# ---------------------------------------------------------------- y 0, east

func _works() -> void:
	await arrive(BEFORE, ["k1", "l_well", "k2", "l_works"])
	quiet()
	# the three circles cross on one slab only
	var fits := 0
	for s: Dictionary in f.slabs:
		var good := true
		for i in 3:
			var at: Vector3 = s["at"]
			var d: float = Vector2(at.x - f.BELLS[i].x, at.z - f.BELLS[i].z).length()
			good = good and absf(d - f.hollow_from(i)) < 0.7
		fits += 1 if good else 0
	ok("the three circles cross on one slab", fits == 1, "%d" % fits)
	var two := 0
	for s: Dictionary in f.slabs:
		var good := true
		for i in 2:
			var at: Vector3 = s["at"]
			good = good and absf(Vector2(at.x - f.BELLS[i].x, at.z - f.BELLS[i].z).length() - f.hollow_from(i)) < 0.7
		two += 1 if good else 0
	ok("and two of them are not enough to tell", two >= 2, "%d" % two)
	await tp(Vector3(17.7, 0.1, -46.4), E)
	await tp(f.BELLS[0] + Vector3(-1.4, 0.1, 0), E)
	await press("attack")
	await _frames(30)
	ok("a bell rings when it is struck", f.rings_out.size() == 1)
	f._ring(2)
	ok("the broken one does not", f.rings_out.size() == 1)
	await tp(Vector3(28, 0.1, -42.6), S)
	await _look_mend(f.b_bell)
	ok("it can be mended", f.b_bell.on)
	await tp(f.BELLS[2] + Vector3(0, 0.1, -1.5), S)
	await press("attack")
	await _frames(30)
	ok("and rings", f.rings_out.size() == 2)
	await _frames(120)
	ok("a circle stops where the echo came from", absf(float(f.rings_out[0]["r"]) - f.hollow_from(0)) < 0.05)
	# a wrong slab
	await _smash(f.slab_at(2, 3))
	ok("a wrong slab lets her down into the quench", ember.global_position.y < -7.0, "%.1f" % ember.global_position.y)
	ok("and she swims", ember.swimming)
	await _run_to(Vector3(19.0, 0, -47.0), 14.0)
	ok("and climbs out", ember.is_on_floor() and ember.global_position.y > LOW - 0.2, "%s" % ember.global_position)
	await use(f.quench_it, 70)
	ok("and lets herself out", out(f.quench_door))
	await _smash(f.slab_at(f.HOLLOW.x, f.HOLLOW.y))
	ok("the right one has a key in it", f.done("k3") and GameState.keys == 1 and ember.global_position.y > -0.5, "%.1f" % ember.global_position.y)
	keys_match("after the bells")
	fresh()
	await enter_again()
	quiet()
	await tp(f.slab_at(2, 3) + Vector3(0, 0.2, 0), N, 40)
	ok("the floor is whole again next time", ember.global_position.y > -0.3)
	await tp(Vector3(32.0, 0.1, -76.0), N)


func _smash(at: Vector3) -> void:
	await tp(at + Vector3(0, 0.05, 2.0), N, 10)
	Input.action_press("jump")
	await _frames(12)
	Input.action_release("jump")
	Input.action_press("attack")
	await _frames(3)
	Input.action_release("attack")
	for i in 100:
		if i < 40 and i % 6 == 0:
			print("   .. ", ember.global_position, " atk ", ember.jump_attack, " here ", f.here, " msg ", GameState.message_text.left(20))
		await get_tree().physics_frame


# ---------------------------------------------------------------- y 0, west

func _put_in_line(who: String, k: int) -> bool:
	var r: Raised = await raise(who)
	if r == null:
		ok("%s gets up" % who, false)
		return false
	# along the east end and up the causeway, the way she would walk it
	var z: float = signf((f.laid_out[who] as Node3D).global_position.z + 48.0)
	for p: Vector3 in [Vector3(-28, 0, -48 + z * 7.9), Vector3(-19.6, 0, -48 + z * 7.6), Vector3(-19.4, 0, -48)]:
		await _run_to(p, 6.0)
	for i in 6:
		if f.ally() == null:
			break
		await lead(Vector3(f.PLACES[k], 0, -48), 420)
		if f.ally() != null and Vector2(f.ally().global_position.x - f.PLACES[k], f.ally().global_position.z + 48.0).length() < 2.2:
			await stay()
			await _frames(60)
			break
	return f.placed[k] == who or f.done("procession")


func _chapel() -> void:
	await arrive(ALL, TO_BREATH)
	quiet()
	var r: Raised
	ok("the chapel is shut", not out(f.chapel_gate))
	await tp(Vector3(-5.2, 3.4, -45.2), W, 5)
	await tp(f.PULL + Vector3(0, 0.1, 0), W, 20)
	ok("the ledge with the bell-pull bears her", ember.is_on_floor() and absf(ember.global_position.y - f.PULL.y) < 0.2, "%s" % ember.global_position)
	ok("the pull is offered there", GameState.prompt_text.begins_with("Pull"), GameState.prompt_text)
	await use(f.pull_it, 80)
	ok("and the chapel door goes down for good", f.done("chapel") and out(f.chapel_gate))
	fresh()
	await tp(Vector3(-19.6, 0.1, -46.4), W, 20)
	ok("the vestry is shut", not out(f.vestry_door))
	# into the water with somebody
	r = await raise("child")
	await tp(Vector3(-26, 0.1, -39.8), N, 5)
	r.global_position = Vector3(-28, -2.0, -44)
	await _frames(90)
	r = f.ally()
	ok("whoever falls in is not left there", r != null and r.global_position.y > -0.6, "%.1f" % (r.global_position.y if r else -9.0))
	r.let_go()
	await _frames(50)
	# wrong: widow, baker, dog, child
	ok("the widow takes the front", await _put_in_line("widow", 0))
	ok("the baker behind her", await _put_in_line("baker", 1))
	ok("the dog behind him", await _put_in_line("dog", 2))
	ok("the child last: somebody coughs", await _put_in_line("child", 3) or f.placed[3] == "")
	await _frames(10)
	ok("the two that were right stay, the two that were wrong lie down", f.placed == ["", "baker", "dog", ""] and not f.done("procession"), str(f.placed))
	fresh()
	ok("they can be asked again", (f.laid_out["child"] as Remains).can_rise() and (f.laid_out["widow"] as Remains).can_rise())
	await _put_in_line("child", 0)
	await _put_in_line("widow", 3)
	ok("child, baker, dog, widow, ringer", f.done("procession"), str(f.placed))
	await _frames(70)
	ok("the vestry opens", out(f.vestry_door))
	fresh()
	# three at once
	await tp(Vector3(-28, 0.1, -28.2), S)
	GameState.items["ashform"] = true
	await lay(Vector3(-34.0, 0, -20.6), S)
	ok("the egg holds its plate", f.v_egg.down)
	r = await raise("verger")
	await stay()
	await _frames(60)
	ok("one dead: he has only to stand up where he lay", f.v_dead.down)
	r = f.ally()
	r.life = 0.1
	await _frames(60)
	await tp(Vector3(-28, 0.1, -27.2), S, 60)
	ok("two of the three are not enough", f.v_live.down and not f.done("three"))
	r = await raise("verger")
	await lead(Vector3(-23.0, 0, -21.0))
	await stay()
	await _run_to(Vector3(-28, 0, -27.2), 5.0)
	await _frames(70)
	ok("one living, one dead, one not born yet", f.done("three"))
	await _frames(80)
	fresh()
	await tp(Vector3(-28, 0.1, -23.4), S)
	await blow()
	ok("the lamp of the chapel is out", f.done("lamp_b"))
	fresh()


# ---------------------------------------------------------------- two floors at once

func _scales() -> void:
	var marks: Array = TO_BREATH.duplicate()
	marks.append("narrow")
	await arrive(ALL, marks)
	quiet()
	await tp(Vector3(-32.0, MID + 0.1, -73.8), N)
	var r: Raised = await raise("doorman")
	ok("the doorman gets up, and he is heavy", r != null and f.heavy(r), "%.2f" % (r._tall if r else 0.0))
	await _run_to(Vector3(-32.0, MID, -73.2), 5.0)
	await lead(f.PAN_A)
	await stay()
	await tp(Vector3(-32.0, MID + 0.1, -75.8), N, 120)
	ok("with no hook on, the pan stays", f._pan < 0.05 and absf(f.pan_a.global_position.y - MID) < 0.05)
	r = f.ally()
	if r:
		r.let_go()
	await _frames(50)
	fresh()
	# down through the other hole
	await tp(Vector3(f.PAN_B.x - 1.3, MID + 0.3, f.PAN_B.z), N, 90)
	ok("she can drop to the floor below", ember.global_position.y < 1.0, "%.1f" % ember.global_position.y)
	await tp(Vector3(f.PAN_B.x + 2.2, 0.1, f.PAN_B.z), W)
	await blow()
	ok("down here the lamp is out of reach", f.lamp_a.lit)
	await use(f.hook_it)
	ok("the hook is on", f.hooked and f.done("hook"))
	await use(f.scale_it, 70)
	ok("and the way out to the chapel", out(f.scale_door))
	r = await raise("doorman")
	await _run_to(Vector3(-32.0, MID, -73.2), 5.0)
	await lead(f.PAN_A)
	await stay()
	await tp(Vector3(-32.0, MID + 0.1, -75.8), N, 10)
	await _frames(190)
	ok("he goes down", f.pan_a.global_position.y < MID - 2.0, "%.1f" % f.pan_a.global_position.y)
	r = f.ally()
	ok("riding it", r != null and absf(r.global_position.y - f.pan_a.global_position.y) < 0.6)
	if r:
		r.life = 0.1
	await _frames(420)
	ok("spent half way, the lamp goes back down", f._pan < 0.05)
	r = await raise("doorman")
	await _run_to(Vector3(-32.0, MID, -73.2), 5.0)
	await lead(f.PAN_A)
	await stay()
	await tp(Vector3(-32.0, MID + 0.1, -85.88), S, 10)
	ember.breath_left = 0.0
	var t := 0
	while ember.breath_left < 1.0 and t < 600:
		await get_tree().physics_frame
		t += 1
	ok("the grating gives her breath back", t < 260, "%.1f s" % (t / 60.0))
	while f._pan < 1.0 and t < 1200:
		await get_tree().physics_frame
		t += 1
	ok("the lamp comes up", f._pan >= 1.0 and f.pan_b.global_position.y > 8.9, "%.1f s, he has %.0f s left" % [t / 60.0, f.ally().life if f.ally() else 0.0])
	await tp(Vector3(f.PAN_B.x - 2.7, MID + 0.1, f.PAN_B.z), E)
	await blow(false)
	ok("and out it goes", f.done("lamp_a") and not f.lamp_a.lit)
	fresh()
	# somebody light on the pan does nothing: weigh a child
	if f.ally():
		f.ally().let_go()
	await tp(Vector3(-25.2, MID + 0.1, -29.8), S, 30)
	ember.breath_left = 1.0
	await press("breath", 32)
	await _frames(40)
	ok("a child is not heavy", f.ally() != null and not f.heavy(f.ally()))


# ---------------------------------------------------------------- the ferry

func _ferry() -> void:
	var marks: Array = TO_BREATH.duplicate()
	marks.append_array(["k4", "l_stage"])
	await arrive(ALL, marks)
	quiet()
	# no going without him
	await tp(Vector3(-30.4, LOW + 0.1, -66.0), N)
	await _run_to(Vector3(-30.4, LOW, -75.8), 9.0)
	ok("the gate stops a swimmer", ember.global_position.z > -77.0, "%.1f" % ember.global_position.z)
	await tp(Vector3(-30.4, LOW + 0.1, -66.4), N, 5)
	var r: Raised = await raise("ferryman")
	for i in 260:
		GameState.clear_all_messages()
		await get_tree().physics_frame
	ok("he goes and stands in the boat", f.ferryman != null and f.ferryman.has_meta("aboard"))
	ok("and does not go without her", f._boat_u < 0.02)
	await tp(f.boat.global_position + Vector3(0, 0.3, -0.4), N, 20)
	ok("the boat bears her", ember.is_on_floor() and f.aboard(ember.global_position), "%s" % ember.global_position)
	await _frames(200)
	ok("they are off, and she is still aboard", f._boat_u > 0.1 and f.aboard(ember.global_position), "%.2f" % f._boat_u)
	f.ferryman.life = 0.1
	var u0: float = f._boat_u
	await _frames(120)
	ok("spent half way, it drifts back", f.ferryman == null and f._boat_u < u0, "%.2f" % f._boat_u)
	while f._boat_u > 0.0:
		await get_tree().physics_frame
	ok("to the quay, with her in it", f.aboard(ember.global_position))
	r = await raise("ferryman")
	await tp(f.boat.global_position + Vector3(0, 0.3, -0.4), N, 20)
	var t := 0
	var under := true
	while f._boat_u < 1.0 and t < 2400:
		await get_tree().physics_frame
		GameState.clear_all_messages()
		under = under and f.aboard(ember.global_position)
		t += 1
	ok("all the way over", f._boat_u >= 1.0 and under, "%.0f s, he has %.0f s left" % [t / 60.0, f.ferryman.life if f.ferryman else 0.0])
	await go(N, 60)
	ok("and ashore", ember.global_position.z < -87.0 and ember.global_position.y > LOW - 0.2, "%s" % ember.global_position)
	await use(f.gate_it, 5)
	ok("the gate is wedged", f.done("watergate"))
	await _frames(200)
	await tp(Vector3(-30.4, LOW + 0.1, -87.8), S)
	await _run_to(Vector3(-30.4, LOW, -66.0), 14.0)
	ok("and she can swim home", ember.global_position.z > -67.4 and ember.is_on_floor(), "%s" % ember.global_position)
	await tp(Vector3(-30.4, LOW + 0.1, -107.0), N)
	await blow()
	ok("the lamp of the far bank is out", f.done("lamp_d"))
	fresh()


# ---------------------------------------------------------------- the bearers, and the cradle

func _bearers() -> void:
	await arrive(BEFORE, ["k1", "l_well", "k2", "l_works", "k3", "l_bier"])
	quiet()
	await tp(Vector3(0, 0.1, -27.6), S, 5)
	await _frames(10)
	ok("the fight begins and the door shuts", f.bier_state == 1 and f.bearers != null)
	GameState.clear_all_messages()
	var b: UnderStairBearers = f.bearers
	await _frames(60)
	# in front there is only stone
	var hp0: int = b.men[0]["hp"] + b.men[1]["hp"]
	ember.global_position = b.to_global(Vector3(0, 0, 2.6))
	b.take_hit(ember, 1)
	ok("head on, a blade is turned", b.men[0]["hp"] + b.men[1]["hp"] == hp0)
	# beaten late: with the coffin up on its own feet
	for m: Dictionary in b.men:
		if not m["down"]:
			b._drop(m)
	await _frames(300)
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	await _frames(30)
	GameState.clear_all_messages()
	await _frames(20)
	ok("beaten, she wakes outside, and the door is open", flat(ember.global_position, Vector3(4.6, 0, -38)) < 3.0 and f.bier_state == 0 and not f.done("bearers"), "%s state %d" % [ember.global_position, f.bier_state])
	await _frames(70)
	ok("the way in is open again", out(f.bier_in))
	await tp(Vector3(0, 0.1, -27.0), S, 10)
	GameState.clear_all_messages()
	b = f.bearers
	ok("all four are carrying again", b.up_men() == 4 and b.inside == 5)
	# a run that misses ends at the wall
	var stars := false
	for i in 1500:
		GameState.clear_all_messages()
		var side: Vector3 = b.global_basis.x * 3.0
		ember.global_position = Vector3(0.0, 0.1, -16.8) + ((b.global_position + b.global_basis.z * 6.0 + (side if b.state == "run" else Vector3.ZERO)) - Vector3(0.0, 0, -16.8)).limit_length(10.5) * Vector3(1, 0, 1)
		ember.velocity = Vector3.ZERO
		await get_tree().physics_frame
		if b.state == "stars":
			stars = true
			break
	ok("a run that misses ends at the wall, in stars", stars and b.runs >= 1)
	for m: Dictionary in b.men.slice(0, 2):
		b._drop(m)
	await _frames(20)
	ok("two down: the end drags, and swings", b.state in ["creak", "swing"], b.state)
	for m: Dictionary in b.men.slice(2, 4):
		b._drop(m)
	var gasped := false
	var pressed := false
	for i in 1200:
		GameState.clear_all_messages()
		fresh()
		await get_tree().physics_frame
		if ember.global_position.y < -0.4:
			pressed = true
			break
		if b.state == "gasp":
			gasped = true
			break
		elif b.state == "land":
			b.take_hit(ember, 1)
	ok("coming down on her, it never presses her into the floor", not pressed, "%s" % ember.global_position)
	ok("shut, it cannot be hurt; and then it has to open", gasped and b.inside == 5)
	for i in 2400:
		if b.inside <= 0:
			break
		fresh()
		if b.state == "gasp":
			b.take_hit(ember, 1)
		await get_tree().physics_frame
	for i in 160:
		GameState.clear_all_messages()
		await get_tree().physics_frame
	ok("the bearers are done", f.done("bearers") and f.bier_state == 2)
	fresh()
	await _frames(70)
	ok("the cradle opens", out(f.cradle_gate))
	await tp(Vector3(26.4, 0.1, -16.8), E)
	f.chest_breath.open()
	await _frames(80)
	fresh()
	ok("the Second Breath, and the door shuts behind", GameState.has_item("breath") and not out(f.cradle_gate))
	await tp(Vector3(20.4, 0.1, -16.8), W, 30)
	ok("her own feet do not open it", not out(f.cradle_gate))
	var r: Raised = await raise("bearer")
	await lead(Vector3(20.4, 0, -16.8))
	await stay()
	await _frames(110)
	ok("a bearer's do", r != null and f.cradle_plate.down and out(f.cradle_gate))
	# he comes along when she goes, unless he is told
	await stay()
	await go(E, 90)
	await _frames(70)
	ok("he follows, and it shuts", not out(f.cradle_gate) or f.done("cradle") or f.cradle_plate.down)
	await enter_again()
	quiet()
	ok("saved in here, she is not shut in", out(f.cradle_gate) and f._cradle_shut == not f.done("cradle"))
	await tp(Vector3(22.4, 0.1, -16.8), W)
	await _run_to(Vector3(10.0, 0, -16.8), 6.0)
	await _frames(5)
	ok("out, and it stays open for good", f.done("cradle") and out(f.cradle_gate))


func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ---------------------------------------------------------------- the chandler

func _boss() -> void:
	await arrive(ALL, TO_BREATH)
	quiet()
	await tp(Vector3(0, LOW + 0.1, -57.0), N)
	ok("the great door is shut while a lamp burns", not out(f.great_door))
	await arrive(ALL, TO_DOOR)
	quiet()
	ok("four out, and it is open", out(f.great_door))
	keys_match("at the great door")
	var c: UnderStairChandler = f.chandler
	await tp(Vector3(0, LOW + 0.1, -67.6), N, 5)
	await _frames(6)
	ok("he wakes", f.boss_state == 1 and c.state != "wait")
	GameState.clear_all_messages()
	await _frames(30)
	# in front, nothing
	ember.global_position = c.to_global(Vector3(0, 0, 2.0))
	c.take_hit(ember, 1)
	ok("in front the wax closes", c.wicks == 6)
	await _frames(30)
	ember.global_position = c.to_global(Vector3(0, 0, -2.0))
	c.take_hit(ember, 1)
	ok("behind, a candle goes", c.wicks == 5)
	# somebody up: he puts them to bed
	await _frames(60)
	fresh()
	var r: Raised = await raise("sleep_man")
	ok("somebody gets up in here", r != null)
	var tended := false
	for i in 900:
		fresh()
		ember.global_position = Vector3(10.53, LOW + 0.1, -70.98)
		ember.velocity = Vector3.ZERO
		await get_tree().physics_frame
		if c.state == "tend":
			tended = true
			break
	ok("he goes and puts them to bed", tended)
	var n := 0
	ember._invuln = 9.0
	while c.state == "tend" and c.stage == 1 and n < 400:
		ember.global_position = c.to_global(Vector3(0, 0, -1.8))
		c.take_hit(ember, 1)
		await get_tree().physics_frame
		n += 1
	ok("with his back to her for long enough to matter", c.wicks <= 1 or c.stage == 2, "%d candles left" % c.wicks)
	while c.stage == 1:
		ember.global_position = c.to_global(Vector3(0, 0, -1.8))
		c.take_hit(ember, 1)
		await get_tree().physics_frame
	GameState.clear_all_messages()
	ok("stage two: the four lamps", c.stage == 2 and c.lit_stands() == 4)
	# beaten late, in stage two
	ember._invuln = 0.0
	GameState.hearts = 1
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	await _frames(40)
	GameState.clear_all_messages()
	await _frames(80)
	ok("beaten, she wakes outside; he is as he was", f.boss_state == 0 and c.stage == 1 and c.wicks == 6 and c.lit_stands() == 0 and out(f._boss_in), "%s" % ember.global_position)
	# straight to stage two again
	await tp(Vector3(0, LOW + 0.1, -67.6), N, 8)
	GameState.clear_all_messages()
	c._second()
	await _frames(5)
	GameState.clear_all_messages()
	c.take_hit(ember, 1)
	ok("while a lamp burns he cannot be hurt", c.flame_hp == 4)
	var s0: Node3D = c.stands[0]
	ember.global_position = s0.global_position + Vector3(0.9, 0.1, 0.9)
	ember.velocity = Vector3.ZERO
	await _frames(4)
	await blow()
	ok("a breath puts one out", c.lit_stands() == 3, "%d" % c.lit_stands())
	await kill_all()
	ember._invuln = 99.0
	r = await raise("sleep_big")
	ok("somebody big gets up", r != null and f.heavy(r))
	var leaned := false
	for i in 900:
		fresh()
		ember.breath_left = 0.0
		var lit: Node3D = null
		for s: Node3D in c.stands:
			if s.get("lit"):
				lit = s
		if lit:
			ember.global_position = lit.global_position * Vector3(1, 0, 1) + Vector3(0, LOW + 0.1, 0) + Vector3(1.4, 0, 0)
			ember.velocity = Vector3.ZERO
		await get_tree().physics_frame
		if c.lit_stands() < 3:
			leaned = true
			break
	ok("and leans on another", leaned, "%d lit" % c.lit_stands())
	for s: Node3D in c.stands:
		s.call("set_lit", false)
	for i in 280:            # (a sweep begun has to end first, and he stands a good while after it)
		fresh()
		ember._invuln = 9.0
		await get_tree().physics_frame
		if c.state == "gutter":
			break
	ok("all four out: he gutters", c.state == "gutter", c.state)
	# left alone he gets up again
	for i in 680:
		fresh()
		ember.global_position = Vector3(11.7, LOW + 0.1, -75.66)
		await get_tree().physics_frame
		if c.state != "gutter":
			break
	ok("left alone, he lights two and gets up", c.lit_stands() == 2 and c.stage == 2)
	for s: Node3D in c.stands:
		s.call("set_lit", false)
	for i in 300:
		fresh()
		await get_tree().physics_frame
		if c.state == "gutter":
			break
	while c.stage == 2 and c.state == "gutter":
		ember.global_position = c.to_global(Vector3(0, 0, 2.0))
		c.take_hit(ember, 1)
		await get_tree().physics_frame
	ok("the first time he gets three of them lit again", c.stage == 2 and c.rounds == 1 and c.lit_stands() == 3)
	for s: Node3D in c.stands:
		s.call("set_lit", false)
	for i in 300:
		fresh()
		await get_tree().physics_frame
		if c.state == "gutter":
			break
	while c.stage == 2 and c.state == "gutter":
		ember.global_position = c.to_global(Vector3(0, 0, 2.0))
		c.take_hit(ember, 1)
		await get_tree().physics_frame
	GameState.clear_all_messages()
	ok("stage three: one candle", c.stage == 3)
	if f.ally() != null:
		f.ally().let_go()
	await _frames(50)
	# alone, a breath is not enough
	ember._invuln = 0.0
	GameState.hearts = 2
	ember.global_position = c.to_global(Vector3(0, 0.1, 2.0))
	await _frames(3)
	await blow()
	ok("alone, the flame stands up again", c.stage == 3 and c.state != "sleep" and f.boss_state == 1)
	GameState.clear_all_messages()
	# he pinches her out, very nearly
	GameState.heal_full()
	var least := 9
	for i in 1500:
		GameState.clear_all_messages()
		ember.global_position = c.to_global(Vector3(0, 0.05, 1.9))
		ember.velocity = Vector3.ZERO
		await get_tree().physics_frame
		least = mini(least, GameState.hearts)
		if c.pinched >= 4:
			break
	ok("he pinches, and never quite puts her out", c.pinched >= 4 and least == 1 and f.boss_state == 1, "%d times, %d hearts" % [c.pinched, least])
	# with an ally, but without a breath; and an ally spent
	r = await raise("sleep_child")
	ok("the child gets up", r != null)
	r.global_position = c.to_global(Vector3(1.4, 0.1, 1.4))
	ember.global_position = c.to_global(Vector3(0, 0.1, 2.0))
	await _frames(20)
	ok("he holds still for the child", c.state == "hush", c.state)
	await blow(false)
	ok("with no breath in her, nothing", c.state == "hush")
	r.life = 0.05
	await _frames(70)
	ok("the child spent, he is at it again", c.state != "hush" and c.state != "sleep", c.state)
	r = await raise("sleep_child")
	r.global_position = c.to_global(Vector3(1.4, 0.1, 1.4))
	ember.global_position = c.to_global(Vector3(0, 0.1, 2.0))
	await _frames(20)
	var hearts: int = GameState.max_hearts
	await blow()
	GameState.clear_all_messages()
	ok("both together: he lets it go out", c.state == "sleep")
	await _frames(300)
	ok("he is asleep, and she has a heart more", GameState.flag("understair_boss") and GameState.max_hearts == hearts + 1)
	GameState.clear_all_messages()
	await _frames(70)
	ok("the way on is open", out(f._boss_out) and out(f._boss_in))
	await tp(Vector3(5.0, LOW + 0.1, -109.8), E)
	ok("the way out", GameState.prompt_text.begins_with("Go up"), GameState.prompt_text)
	f.exit_it.action.call()
	await _frames(10)
	ok("understair_done", GameState.flag("understair_done"))
	await _frames(120)
	ok("and she is in the town", main.area is Town, str(main.area_name))


# ---------------------------------------------------------------- what is kept

func _keep() -> void:
	await arrive(ALL, TO_DOOR)
	quiet()
	for e: Array in [["lamp A up and dark", f.pan_b.global_position.y > 8.5 and not f.lamp_a.lit], ["lamp B", not f.lamp_b.lit], ["lamp C", not f.lamp_c.lit], ["lamp D", not f.lamp_d.lit], ["the stair", f.b_flight.on], ["the narrow door", out(f.narrow)], ["the shell cage", f.shell_cage.position.y > MID + 3.0], ["the garden door", out(f.door_garden)], ["the arbour", out(f.door_arbour)], ["the chapel door", out(f.chapel_gate)], ["the line in the chapel", f.placed == ["child", "baker", "dog", "widow"]], ["the vestry", out(f.vestry_door)], ["the vestry's cage", f.v_cage.position.y > 3.0], ["the scale house", out(f.scale_door)], ["the quench", out(f.quench_door)], ["the cradle", out(f.cradle_gate)], ["the water-gate", f._gate.position.y > LOW + 5.0], ["the great door", out(f.great_door)]]:
		ok("kept: " + e[0], e[1])
	GameState.flags["understair_boss"] = true
	await enter_again()
	quiet()
	ok("the chandler is not there twice", f.chandler == null and out(f._boss_out))
	await tp(Vector3(0.0, LOW + 0.1, -73.32), N, 60)
	ok("and nothing starts", f.boss_state == 2)
	for k in 6:
		await enter_again()
	ok("entered six times over", f.room_list.size() == 32)
	await arrive(BEFORE, [])
	f.debug_complete()
	ok("debug_complete", GameState.flag("understair_done") and GameState.has_item("breath") and GameState.flag("understair_boss"))
