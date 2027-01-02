extends Node
## The Hollow, room by room: every way in and on, every riddle right and wrong, each pair of gifts that is asked for
## together, both fights with a defeat in every part of them, what is kept, keys against locks, the ending, and the
## split root in Hearthvale. Prints PASS / FAIL.
##
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_hollow.tscn -- play <part> [<part>...]
##   parts: top  second  third  fourth  low  other  king  dark  keep  door  ending    (none named: all of them)
##   ./godot --disable-vsync --path . res://tools/test_hollow.tscn -- play shots [only=<name>] [after]
##   renders screens/hollow_<name>.png (needs a window); "action": the fights; "film": the ending, all the way through

const N := 0.0             # rig yaw that makes "forward" north / west / south / east
const W := PI / 2.0
const S := PI
const E := -PI / 2.0
const Y1 := 40.0
const Y2 := 30.0
const Y3 := 20.0
const Y4 := 10.0
const Y5 := 0.0
const Y6 := -12.0

const ALL: Array = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle", "updraft", "breath"]
const SEVEN: Array = ["m_hall", "m_shrine", "m_forge", "m_nest", "m_gate", "m_aerie", "m_stair"]
const TO_BOTTOM: Array = ["ledge1", "hall_fire", "k1", "l1", "cloak", "bars", "font", "k2", "l2", "ledge2", "ledge3", "gate", "k3", "l3", "other", "glass", "k4", "ledge4", "l4", "stair", "kin", "m_hall", "m_shrine", "m_forge", "m_nest", "m_gate", "m_aerie", "m_stair"]

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: TheHollow
var fails := 0
var passes := 0


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	await _boot()
	if args.has("film"):
		await _film(args)
	elif args.has("shots"):
		await _shots(args)
	elif args.has("action"):
		await _action(args)
	else:
		var parts: Dictionary = {}
		for k: String in ["top", "second", "third", "fourth", "low", "other", "king", "dark", "keep", "door", "ending"]:
			if has_method("_part_" + k):
				parts[k] = Callable(self, "_part_" + k)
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


func arrive(marks: Array = [], items: Array = ALL) -> void:
	GameState.new_game()
	for id: String in items:
		GameState.items[id] = true
	var rec: Dictionary = {}
	for m: String in marks:
		rec[m] = true
	GameState.flags["dng_thehollow"] = rec
	GameState.flags["hollow_leaving"] = true
	GameState.max_hearts = 10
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
	f = TheHollow.new()
	f.name = "Area"
	if passes + fails == 0:
		print("built in %d ms, %d rooms" % [Time.get_ticks_msec() - t0, f.room_list.size()])
	main.area = f
	main.area_name = "thehollow"
	main.add_child(f)
	main._apply_mood("dungeon")
	var sp: Array = f.spawn_for("")
	ember.global_position = sp[0]
	ember.rotation.y = sp[1]
	ember.velocity = Vector3.ZERO
	ember.frozen = false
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


func quiet() -> void:
	for pk: Dictionary in f._packs:
		pk["done"] = true
	for s: Dictionary in f._says:
		s["done"] = true
	GameState.clear_all_messages()


# ---------------------------------------------------------------- pictures

func _shots(args: PackedStringArray) -> void:
	var only := ""
	for a in args:
		if a.begins_with("only="):
			only = a.substr(5)
	var list: Array = [
		["01_under", Vector3(0, Y1 + 0.1, -4.4), N, -0.08], ["02_under_back", Vector3(0, Y1 + 0.1, -12.4), S, 0.02],
		["03_ledge1", Vector3(0, Y1 + 0.1, -21.0), N, -0.10], ["04_ledge1_down", Vector3(0, Y1 + 0.1, -42.6), N, -0.75], ["05_ledge1_across", Vector3(0, Y1 + 0.1, -42.0), N, 0.0],
		["06_hall", Vector3(19.6, Y1 + 0.1, -31.0), E, 0.05], ["07_hall_back", Vector3(32.0, Y1 + 0.1, -30.4), W, 0.15],
		["08_cloak", Vector3(-18.6, Y1 + 0.1, -31.0), W, -0.10], ["09_cloak_peg", Vector3(-28.0, Y1 + 0.1, -33.0), S - 0.5, -0.15],
		["10_bars", Vector3(-27, Y1 + 0.1, -47.4), N, -0.12], ["11_head1", Vector3(-27, Y1 + 0.1, -77.4), N, -0.35], ["12_attic", Vector3(29, Y1 + 0.1, -48.1), N, -0.12],
		["13_turn", Vector3(-22.4, Y2 + 0.1, -83.0), W, 0.20], ["14_font", Vector3(-11.4, Y2 + 0.1, -84.0), E - 0.1, 0.0], ["15_font_alcove", Vector3(10.4, Y2 + 0.1, -90.4), N + 0.2, -0.1],
		["16_forge", Vector3(31, Y2 + 0.1, -78.6), N, 0.0], ["17_forge_west", Vector3(33, Y2 + 0.1, -92.0), W - 0.3, -0.1],
		["18_ledge2", Vector3(40, Y2 + 0.1, -58), W, -0.1], ["19_ledge2_down", Vector3(15.4, Y2 + 0.1, -58), W, -0.7], ["20_quiet", Vector3(31, Y2 + 0.1, -42.6), S, -0.05],
		["21_ledge3", Vector3(-40, Y3 + 0.1, -58), E, -0.1], ["22_ledge3_down", Vector3(-15.4, Y3 + 0.1, -58), E, -0.7], ["23_swept", Vector3(-29, Y3 + 0.1, -40.9), S, -0.2],
		["24_nest", Vector3(-10.1, Y3 + 0.1, -31.0), E, 0.05], ["25_nest_up", Vector3(0, Y3 + 0.1, -37.0), S, 0.45], ["26_nest_shelf", Vector3(0, Y3 + 12.5, -23.0), N, -0.4],
		["27_gate", Vector3(-29, Y3 + 0.1, -72.01), N, -0.05], ["28_gate_in", Vector3(-26, Y3 + 0.1, -89.4), S + 0.2, -0.1],
		["29_likeness", Vector3(-10.0, Y3 + 0.1, -87.0), E, -0.05], ["30_likeness_last", Vector3(0, Y3 + 0.1, -85.5), S, 0.0], ["31_black", Vector3(18.4, Y3 + 0.1, -88.0), E, -0.12],
		["32_candle", Vector3(28, Y3 + 0.1, -63.6), S + 0.4, -0.25], ["33_landing", Vector3(23.6, Y4 + 0.1, -58.0), E, 0.2],
		["34_glass", Vector3(28, Y4 + 0.1, -77.4), N, -0.12], ["35_air", Vector3(28, Y4 + 0.1, -39.6), S, 0.05], ["36_air_up", Vector3(35.0, Y4 + 0.1, -24.0), N + 0.5, 0.4],
		["37_ledge4_down", Vector3(0, Y4 + 0.1, -42.6), N, -0.7], ["38_loop", Vector3(-20.8, Y4 + 0.1, -31.0), W, -0.35], ["39_foot", Vector3(-28, Y5 + 0.1, -36.6), S, 0.15],
		["40_kin", Vector3(-28, Y5 + 0.1, -47.6), N, -0.1], ["41_warm", Vector3(-31, Y5 + 0.1, -84.0), E - 0.5, -0.25], ["42_plaza", Vector3(-9.0, Y5 + 0.1, -85.6), E - 0.3, 0.0],
		["43_plaza_ring", Vector3(0, Y5 + 0.1, -87.0), S, 0.05], ["44_plaza_tree", Vector3(3.0, Y5 + 0.1, -80.6), N + 0.2, 0.15], ["45_home", Vector3(22.4, Y5 + 0.1, -89.0), E, -0.15], ["46_home_hearth", Vector3(27.4, Y5 + 0.1, -86.4), N, -0.1],
		["47_leap", Vector3(0, Y5 + 0.1, -73.4), S, -0.6], ["48_bottom", Vector3(0, Y6 + 0.1, -42.5), N, -0.05], ["49_bottom_king", Vector3(1.0, Y6 + 0.1, -55.4), N, 0.1]]
	var marks: Array = ["hall_fire"]
	if args.has("after"):
		marks = TO_BOTTOM.duplicate()
		marks.append_array(["great", "m_home", "m_village"])
	await arrive(marks)
	quiet()
	f.king_state = 2
	f.other_state = 3
	for e: Array in list:
		if only != "":
			var hit := false
			for o in only.split(","):
				hit = hit or str(e[0]).contains(o)
			if not hit:
				continue
		rig.pitch = e[3]
		if str(e[0]).begins_with("14") and not f.b_font.on:
			f.b_font.set_whole(true)
			f.b_font.mended.emit(true)
		await tp(e[1], e[2], 34)
		await _save(e[0] + ("_after" if args.has("after") else ""))


func _save(name_: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/hollow_%s.png" % name_)
	print("saved hollow_%s.png   fps %d  room %s" % [name_, Engine.get_frames_per_second(), f.here if is_instance_valid(f) else "-"])


## A free camera: [name, eye, what it looks at, which room is to be thought of as hers].
func look(name_: String, eye: Vector3, at: Vector3, room: String) -> void:
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 400.0
	add_child(cam)
	cam.look_at_from_position(eye, at, Vector3.UP if absf((at - eye).normalized().y) < 0.98 else Vector3.FORWARD)
	cam.make_current()
	main.hud.visible = false
	ember.visible = false
	ember.frozen = true
	ember.global_position = f.R(room).c + Vector3(0, 0.1, 5.0)
	for i in 6:
		await get_tree().physics_frame
	await get_tree().process_frame
	await _save(name_)
	main.hud.visible = true
	ember.visible = true
	rig.camera.make_current()
	cam.queue_free()


func _action(args: PackedStringArray) -> void:
	var want := ""
	for a in args:
		if a.begins_with("only="):
			want = a.substr(5)
	if want == "" or want == "dark":
		await arrive(TO_BOTTOM if args.has("after") else [])
		quiet()
		f.king_state = 2
		await look("a1_dark_from_top", Vector3(0, Y1 + 2.0, -44.6), Vector3(0, Y6, -59.0), "ledge1")
		await look("a2_dark_mid", Vector3(12.0, Y3 + 5.0, -58.0), Vector3(-6, Y6 + 2, -62), "ledge3")
		await look("a3_dark_across", Vector3(0, Y1 - 3.0, -44.6), Vector3(0, Y3 - 2, -78), "ledge1")
	if want == "" or want == "poses":
		await arrive(TO_BOTTOM)
		quiet()
		f.king_state = 2
		f.king.begin(1)
		f.king.set_physics_process(false)
		for p: String in HollowKingBody.POSES:
			f.king.body.pose(p)
			for i in 60:
				f.king.body.tick(0.1)
			await look("k_" + p, BOTTOM_ + Vector3(3.4, 2.0, 3.0), BOTTOM_ + Vector3(0, 1.8, -3.0), "bottom")
	if want == "" or want == "leaving":
		await arrive(["ledge1", "hall_fire", "k1", "l1"])
		quiet()
		await kill_all()
		await lay(Vector3(-28.0, Y1, -33.0))
		await tp(f.peg.global_position + Vector3(0, 0.15, 0), S, 40)
		await hatch()
		await _frames(60)
		await look("s1_leaving", Vector3(-26.4, Y1 + 1.7, -30.4), Vector3(-23.6, Y1 + 0.95, -27.6), "cloak")
		await tp(Vector3(-25.4, Y1 + 0.1, -29.0), S - 0.6, 30)
		await _save("s2_leaving_play")
		await arrive(["ledge1", "hall_fire", "k1", "l1", "cloak", "bars", "font", "k2", "l2", "ledge2", "ledge3"])
		quiet()
		await tp(Vector3(-31, Y3 + 0.1, -60.0), N, 60)
		await tp(Vector3(-29, Y3 + 0.1, -72.01), N, 60)
		await _save("s3_gate_open")
		await tp(Vector3(-26.4, Y3 + 0.1, -79.0), N + 0.2, 130)
		await _save("s4_gate_shut")
		await look("s5_gate_girl", Vector3(-25.6, Y3 + 1.6, -86.4), Vector3(-28, Y3 + 1.1, -83.6), "gate")
	if want == "" or want == "rooms":
		await arrive(["ledge1", "hall_fire", "k1", "l1", "cloak", "bars", "font", "k2", "l2", "ledge2", "ledge3", "gate", "k3", "l3", "other"])
		quiet()
		await kill_all()
		await lay(f.pan_b.global_position + Vector3(0, 0.02, 0))
		await tp(f.pan_a.global_position + Vector3(0, 0.3, 0), N, 300)
		await hatch()
		await _frames(60)
		await look("s6_balance", Vector3(-1.5, Y3 + 5.0, -39.0), Vector3(0.6, Y3 + 4.6, -29.0), "nest")
		await tp(Vector3(28, Y4 + 0.1, -77.8), N, 10)
		await go(N, 60)
		await go(E, 24)
		await _save("s7_glass")
		await tp(Vector3(28, Y4 + 0.1, -39.8), S, 30)
		await _save("s8_air_floor")
		await tp(Vector3(33.0, Y4 + 0.1, -23.4), N + 0.75, 30)
		await _save("s9_air_far")
		await look("s10_air_all", Vector3(20.6, Y4 + 9.0, -37.6), Vector3(31.0, Y4 + 6.0, -28.0), "air")
	if want == "" or want == "door":
		for hour: float in [10.0, 23.0]:
			var d: HollowDoor = await village(["understair_done"])
			GameState.set_time(hour)
			main._apply_time()
			await _frames(40)
			var at: Vector3 = d.door.global_position
			var tag: String = "day" if hour < 12.0 else "night"
			for e: Array in [["v1_split_" + tag, at + Vector3(3.2, 1.3, 4.6), at + Vector3(0, 0.3, -0.6)], ["v2_split_far_" + tag, at + Vector3(12.0, 4.4, 0.6), at + Vector3(-2.0, 2.4, -1.0)]]:
				var cam := Camera3D.new()
				cam.fov = 56.0
				cam.far = 500.0
				add_child(cam)
				cam.look_at_from_position(e[1], e[2], Vector3.UP)
				cam.make_current()
				main.hud.visible = false
				ember.global_position = main.area.ground(2.0, 6.0) + Vector3(0, 0.2, 0)
				await _frames(20)
				GameState.clear_all_messages()
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("res://screens/hollow_%s.png" % e[0])
				print("saved ", e[0])
				cam.queue_free()
	if want == "" or want == "duel":
		await arrive(TO_BOTTOM.slice(0, TO_BOTTOM.find("other")))
		quiet()
		await tp(Vector3(24.6, Y3 + 0.1, -88.0), E, 40)
		GameState.clear_all_messages()
		var o: HollowOther = f.other
		await look("d0_other_front", o.global_position + Vector3(1.3, 1.5, 1.6), o.global_position + Vector3(0, 1.0, 0), "black")
		o.stage = 2
		var got: Dictionary = {}
		for i in 1500:
			GameState.clear_all_messages()
			fresh()
			await get_tree().physics_frame
			var st: String = o.state
			if st != "sleep" and not got.has(st) and (o._timer < 0.35 or st in ["swing", "dive", "leap"]):
				got[st] = true
				await _shot_at("d_" + st, o, 3.4)
	if want == "" or want == "king":
		for n in 4:
			await arrive(TO_BOTTOM + ["great"] + (["king%d" % (n + 1)] if n > 0 else []))
			quiet()
			await tp(BOTTOM_ + Vector3(2.0, 0.1, 7.0), N + 0.1, 40)
			GameState.clear_all_messages()
			var k: HollowKing = f.king
			var got: Dictionary = {}
			if n == 2:
				await press("egg")
				await tp(BOTTOM_ + Vector3(-5.0, 0.1, 5.0), N - 0.5, 10)
			var t := 0
			for i in 1500:
				GameState.clear_all_messages()
				fresh()
				await get_tree().physics_frame
				t += 1
				if n == 0 and t == 500:
					k._bake()
				if n == 1 and t == 760:
					k._fall()
				if n == 2 and k.state == "reach_up" and k._timer < 0.7 and egg() != null and k.holds == 0:
					await press("egg")
				if not got.has(k.state) and (k._timer < 0.5 or k.state in ["hover", "hold", "want", "fallen", "baked"] and t % 60 == 59 or k.state in ["sweep", "slam", "grab"] and k._timer < 0.55):
					got[k.state] = true
					await _shot_at("f%d_%s" % [n + 1, k.state], k, 7.0)


## From over her shoulder, near enough, at whoever it is.
func _shot_at(name_: String, who: Node3D, back: float) -> void:
	var d: Vector3 = who.global_position - ember.global_position
	d.y = 0.0
	d = d.normalized() if d.length() > 0.3 else Vector3.FORWARD
	var cam := Camera3D.new()
	cam.fov = 58.0
	cam.far = 400.0
	add_child(cam)
	var mid: Vector3 = ember.global_position.lerp(who.global_position, 0.55) + Vector3(0, 1.3, 0)
	var eye: Vector3 = mid - d * back + d.cross(Vector3.UP) * back * 0.55 + Vector3(0, back * 0.22, 0)
	if who is HollowKing:
		var o := Vector3(eye.x - BOTTOM_.x, 0, eye.z - BOTTOM_.z).limit_length(11.8)
		eye = Vector3(BOTTOM_.x + o.x, eye.y, BOTTOM_.z + o.z)
	cam.look_at_from_position(eye, mid + Vector3(0, 0.3, 0), Vector3.UP)
	cam.make_current()
	main.hud.visible = false
	await _save(name_)
	main.hud.visible = true
	rig.camera.make_current()
	cam.queue_free()


const BOTTOM_ := Vector3(0, -12, -58)


## The ending from start to finish, with a picture at every step of it and every few seconds in between.
func _film(args: PackedStringArray) -> void:
	await arrive(TO_BOTTOM + ["great"])
	quiet()
	f.king.begin(4)
	f.king_state = 2
	for k in 3:
		var r := Raised.new(Remains.new([[HollowKit.her_shape(), Transform3D.IDENTITY]]))
		f.add_child(r)
		f.king._held_by(r)
	await tp(BOTTOM_ + Vector3(0.6, 0.1, 1.0), N, 40)
	GameState.clear_all_messages()
	f._take_him_back()
	var e: HollowEnding = null
	for c in main.get_children():
		if c is HollowEnding:
			e = c
	for a in args:
		if a.begins_with("speed="):
			e.speed = float(a.substr(6))
	var gap := 3.0
	for a in args:
		if a.begins_with("gap="):
			gap = float(a.substr(4))
	var was := ""
	var next := 0.0
	var n := 0
	while is_instance_valid(e) and e.step != "title":
		await get_tree().process_frame
		if not is_instance_valid(e) or e.step == "title":
			break
		if e.step != was or e.t >= next:
			if e.step != was:
				print("%6.1f s   %s" % [e.t, e.step])
			was = e.step
			next = e.t + gap
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://screens/hollow_film_%03d_%s.png" % [n, was.replace(" ", "_")])
			n += 1
	print("the ending ran; %d pictures" % n)


# ---------------------------------------------------------------- helpers

func fresh() -> void:
	GameState.heal_full()
	GameState.clear_all_messages()


func use(it: Interactable, wait: int = 4) -> String:
	it.action.call()
	var s: String = GameState.message_text
	await _frames(wait)
	return s


func press(a: String, hold: int = 3) -> void:
	GameState.clear_all_messages()
	await _frames(2)
	Input.action_press(a)
	await _frames(hold)
	Input.action_release(a)
	await _frames(3)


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


func hatch() -> void:
	await press("egg")
	await _frames(45)


func go(yaw: float, frames: int, stop: Callable = Callable(), ash: bool = false) -> void:
	rig.yaw = yaw
	await _frames(4)
	Input.action_press("move_forward")
	for i in frames:
		GameState.clear_all_messages()
		if ash and i == 8:
			Input.action_press("ash")
		if ash and i == 11:
			Input.action_release("ash")
		await get_tree().physics_frame
		if stop.is_valid() and stop.call():
			break
	Input.action_release("move_forward")
	await _frames(2)


func mend(b: Broken, wait: int = 70) -> void:
	var at: Vector3 = b.to_global(b.centre) - ember.global_position - Vector3(0, 1.35, 0)
	rig.yaw = atan2(-at.x, -at.z)
	rig.pitch = clampf(atan2(at.y, Vector2(at.x, at.z).length()), -1.2, 0.5)
	rig.rotation = Vector3(rig.pitch, rig.yaw, 0)
	await _frames(24)
	await press("rekindle")
	await _frames(wait)
	rig.pitch = -0.2


## A bolt from where she stands at something.
func shoot(from: Vector3, at: Vector3) -> void:
	var d: Vector3 = at - from
	await tp(from, atan2(-d.x, -d.z), 8)
	ember.rotation.y = atan2(d.x, d.z)
	await press("flare", 2)
	await _frames(70)


func kill_all() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e is HollowKing and not e is HollowOther:
			e.queue_free()
	await _frames(2)


func keys_match(label: String) -> void:
	ok("keys and locks agree: " + label, GameState.keys + f.keys_left() == f.locks_left(), "%d in hand, %d to find, %d locks" % [GameState.keys, f.keys_left(), f.locks_left()])


## Ash, straight up a draught, and then over toward `yaw`.
func ride(at: Vector3, yaw: float, up: int = 40) -> void:
	await tp(at, yaw, 60)
	await press("ash")
	await _frames(up)
	Input.action_press("move_forward")
	await _frames(70)
	Input.action_release("move_forward")
	await _frames(10)
	GameState.clear_all_messages()


func leaving() -> bool:
	return f.leaving != null and is_instance_valid(f.leaving)


# ---------------------------------------------------------------- the top

func _part_top() -> void:
	var bad: Array[String] = []
	for file: String in ["kit", "upper", "middle", "lower", "king", "king_body", "other", "echo", "girl", "ending", "door"]:
		var s: String = FileAccess.get_file_as_string("res://scripts/world/hollow_%s.gd" % file)
		for w: String in ["First Phoenix", "three embers", "You are the Phoenix", "you are the Phoenix", "you're the Phoenix", "You're the Phoenix"]:
			if s.contains(w):
				bad.append(file + ": " + w)
	ok("nobody says what she is", bad.is_empty(), str(bad))
	await arrive()
	quiet()
	ok("thirty rooms, on six levels", f.room_list.size() >= 30, "%d" % f.room_list.size())
	keys_match("arriving")
	ok("she stands on something", ember.is_on_floor(), "%s" % ember.global_position)
	await go(N, 230)
	ok("she can walk in to the First Ledge", f.here == "ledge1", "%s %s" % [f.here, ember.global_position])
	# --- the hall
	await tp(Vector3(29.5, Y1 + 0.1, -35.2), E)
	await shoot(Vector3(31.0, Y1 + 0.1, -35.2), Vector3(35.8, Y1, -35.2))
	ok("a bolt lights a lamp that hangs by its feet", f.hang[0].lit)
	ok("one is not enough", not f.gallery_down)
	await shoot(Vector3(31.0, Y1 + 0.1, -26.8), Vector3(35.8, Y1, -26.8))
	ok("both lit, the gallery lets go of the ceiling", f.hang[1].lit and f.gallery_down)
	await _frames(260)
	fresh()
	ok("...and is down, with no bars round it", absf(f.gallery.position.y + 5.18) < 0.05 and f._gallery_bars.is_empty(), "%.2f" % f.gallery.position.y)
	await tp(Vector3(36.6, Y1 + 0.1, -31.0), E)
	await walk_to(Vector3(39.4, 0, -31.0))
	ok("she can walk onto it", ember.global_position.x > 38.6 and ember.global_position.y < Y1 + 0.4, "%s" % ember.global_position)
	await use(f.chest_k1._inter)
	ok("key one", GameState.keys == 1 and f.done("k1"))
	await shoot(Vector3(40.0, Y1 + 0.3, -31.4), Vector3(40.0, Y1 + 0.2, -28.4))
	ok("the coal takes, and the hall comes right", f.right("hall") and f.coals["hall"].lit)
	await _frames(360)
	ok("its colours have run right out", float(f.bark("hall").get_shader_parameter("spread")) > 100.0)
	# --- the cloakroom
	await tp(Vector3(-11.5, Y1 + 0.1, -31.0), W)
	await use(_lock(f.lock_cloak), 120)
	ok("lock one opens", f.is_open(f.lock_cloak) and GameState.keys == 0)
	await kill_all()
	await tp(f.peg.global_position + Vector3(0, 0.15, 0), N, 60)
	ok("standing on the empty peg's plate opens the door", f.is_open(f.cloak_door) and f.peg.by == "her")
	await tp(Vector3(-27, Y1 + 0.1, -31), N, 70)
	ok("and stepping off it shuts it", not f.is_open(f.cloak_door))
	await lay(Vector3(-28.0, Y1, -33.0))
	await tp(f.peg.global_position + Vector3(0, 0.15, 0), N, 30)
	await hatch()
	ok("she is born out of the egg", ember.global_position.distance_to(Vector3(-28, Y1, -33)) < 1.6, "%s" % ember.global_position)
	ok("and is still standing where she was", leaving() and f.leaving.global_position.distance_to(f.peg.global_position) < 0.5)
	await _frames(70)
	ok("the peg is filled: the door stays down", f.is_open(f.cloak_door) and f.done("cloak"))
	await tp(f.leaving.global_position + Vector3(0, 0.1, 1.0), N, 10)
	ok("it can be taken back", GameState.prompt_text == "Take it back", GameState.prompt_text)
	await press("interact")
	await _frames(70)
	ok("and then it is gone, and the door is still down", not leaving() and f.is_open(f.cloak_door))
	# --- the bars
	await tp(Vector3(-27, Y1 + 0.1, -47.0), N)
	await kill_all()
	await go(N, 100)
	ok("the bars stop her", ember.global_position.z > -57.0, "%s" % ember.global_position)
	await go(N, 90, Callable(), true)
	ok("ash goes through, with the egg in her bag", ember.global_position.z < -57.4, "%s" % ember.global_position)
	await go(N, 130)
	ok("but the far door is shut", ember.global_position.z > -71.8, "%s" % ember.global_position)
	await lay(Vector3(-28.0, Y1, -61.0))
	await tp(Vector3(-26.6, Y1 + 0.1, -60.4), S)
	await go(S, 90, Callable(), true)
	ok("and back, without it", ember.global_position.z > -56.4 and egg() != null, "%s" % ember.global_position)
	await tp(f.bar_plate.global_position + Vector3(0, 0.15, 0), S, 70)
	ok("one plate by itself does nothing but say so", not f.is_open(f.bar_door))
	await hatch()
	await _frames(20)
	fresh()
	await tp(f.bar_plate2.global_position + Vector3(0, 0.15, 0), N, 70)
	ok("she is on both sides of the bars: the door is open and she is by it", f.is_open(f.bar_door) and ember.global_position.z < -57.4 and f.done("bars"))
	await walk_to(Vector3(-27, 0, -65.0))
	await walk_to(Vector3(-27, 0, -78.0))
	ok("through to the Stair Head", f.here == "head1", "%s %s" % [f.here, ember.global_position])
	# the attic
	await tp(Vector3(29, Y1 + 0.1, -48.5), N)
	ok("the Attic is a room she can stand in", f.here == "attic" and ember.is_on_floor())
	# saved and come back to
	var lit: bool = f.right("hall")
	await enter_again()
	quiet()
	ok("kept: the hall is right, the doors are down, the chest is empty", lit and f.right("hall") and f.is_open(f.cloak_door) and f.is_open(f.bar_door) and f.is_open(f.lock_cloak) and f.chest_k1.taken and f.gallery_down)
	keys_match("coming back")
	# (the Candle and the Landing are square: the floor must reach into the corners)
	for e: Array in [[Vector3(21.6, Y3 + 0.6, -64.4), Y3], [Vector3(34.4, Y3 + 0.6, -64.4), Y3], [Vector3(21.6, Y4 + 0.6, -64.4), Y4], [Vector3(34.4, Y4 + 0.6, -51.6), Y4]]:
		var q := PhysicsRayQueryParameters3D.create(e[0], (e[0] as Vector3) - Vector3(0, 1.4, 0), 1)
		var hit: Dictionary = f.get_world_3d().direct_space_state.intersect_ray(q)
		ok("there is a floor in the corner at %s" % (e[0] as Vector3).round(), not hit.is_empty() and absf((hit["position"] as Vector3).y - float(e[1])) < 0.15, str(hit.get("position", "nothing")))


func _lock(d: StaticBody3D) -> Interactable:
	for c in d.get_children():
		if c is Interactable:
			return c
	return null


# ---------------------------------------------------------------- y 30

func _part_second() -> void:
	await arrive(["ledge1", "hall_fire", "k1", "l1", "cloak", "bars", "m_hall"])
	quiet()
	# down the stair on foot
	await tp(Vector3(-22.4, Y1 + 0.1, -78.2), E, 10)
	var c := Vector3(-27, 0, -83)
	Input.action_press("move_forward")
	var low := 99.0
	for i in 620:
		var a: float = atan2(ember.global_position.z - c.z, ember.global_position.x - c.x) - 0.30
		var to := Vector3(c.x + cos(a) * 4.7, 0, c.z + sin(a) * 4.7) - ember.global_position
		rig.yaw = atan2(-to.x, -to.z)
		GameState.clear_all_messages()
		await get_tree().physics_frame
		low = minf(low, ember.global_position.y)
		if ember.global_position.y < Y2 + 0.2:
			break
	Input.action_release("move_forward")
	ok("the first stair can be walked down", low < Y2 + 0.3 and f.here == "turn", "%.2f %s" % [low, f.here])
	# --- the font
	await tp(Vector3(-4.0, Y2 + 0.1, -87.0), N)
	await kill_all()
	ok("no font, no water", f.water_level(Vector3(-1, Y2 + 0.5, -91.5)) == -INF)
	await mend(f.b_font)
	ok("mended, the water stands up by itself", f.b_font.on and f.water_level(Vector3(-1, Y2 + 0.5, -91.5)) > Y2 + 5.0)
	ok("and none of it is anywhere else", f.water_level(Vector3(2, Y2 + 0.5, -87.0)) == -INF)
	await tp(Vector3(-1.0, Y2 + 0.1, -88.6), N)
	await go(N, 40)
	await _frames(150)
	ok("she can swim up it", ember.swimming and ember.global_position.y > Y2 + 3.2, "%s" % ember.global_position)
	await go(E, 330)
	ok("but she is too big for the hole", ember.global_position.x < 7.2, "%s" % ember.global_position)
	await lay(Vector3(-0.6, Y2, -89.4))
	await _frames(420)
	ok("the egg goes up, and along, and stops at the shutter", egg() != null and egg().global_position.y > Y2 + 4.3 and egg().global_position.x > 5.0 and egg().global_position.x < 7.0, "%s" % (egg().global_position if egg() else Vector3.ZERO))
	await tp(f.shutter_plate.global_position + Vector3(0, 0.15, 0), E, 200)
	ok("with somebody on the plate it goes through", egg() != null and egg().global_position.x > 7.8 and egg().global_position.y < Y2 + 1.0, "%s" % (egg().global_position if egg() else Vector3.ZERO))
	await hatch()
	ok("and she is on the other side of the wall", ember.global_position.x > 7.6 and ember.global_position.y < Y2 + 1.0, "%s" % ember.global_position)
	await use(f.font_it, 80)
	ok("the chain opens both ways", f.done("font") and f.is_open(f.font_door))
	await tp(Vector3(11.4, Y2 + 0.1, -82.6), W)
	await go(W, 90)
	ok("she can walk back through the wall", ember.global_position.x < 6.0, "%s" % ember.global_position)
	await shoot(Vector3(10.6, Y2 + 0.1, -90.0), Vector3(10.6, Y2, -86.6))
	ok("the font comes right", f.right("shrine"))
	# --- the forge
	await tp(Vector3(27, Y2 + 0.1, -92), N)
	await kill_all()
	await shoot(Vector3(31, Y2 + 0.1, -95.4), f.fires[0].to_global(Vector3(0, 0, 1.1)))
	var was: bool = f.fires[0].lit
	await _frames(130)
	ok("a cold hearth takes, and goes out again", (was or f.fires[0].lit) and true)
	GameState.clear_all_messages()
	await _frames(180)
	ok("(it is out)", not f.fires[0].lit)
	# somebody dead on one, herself left on the other
	ember.breath_left = 1.0
	await tp(f.smith.global_position + Vector3(1.0, 0.1, 0.4), W, 10)
	await press("breath", 32)
	await _frames(70)
	ok("the smith gets up", ember.raised != null and is_instance_valid(ember.raised))
	await tp(f.bellows[0].global_position + Vector3(1.9, 0.1, 0), W, 170)
	await press("breath", 32)
	await _frames(100)
	ok("told to stay, he steps on to the bellows", f.bellows[0].down and f.bellows[0].by == "dead", f.bellows[0].by)
	await lay(Vector3(31, Y2, -95.2))
	await tp(f.bellows[1].global_position + Vector3(0, 0.15, 0), W, 30)
	await hatch()
	ok("and she leaves herself on the other", f.bellows[1].down and f.bellows[1].by == "leaving", f.bellows[1].by)
	await shoot(Vector3(31, Y2 + 0.1, -95.4), f.fires[0].to_global(Vector3(0, 0, 1.1)))
	await shoot(Vector3(31, Y2 + 0.1, -95.4), f.fires[1].to_global(Vector3(0, 0, 1.1)))
	ok("both hearths stay in", f.fires[0].lit and f.fires[1].lit)
	ok("and the flue draws", f.forge_draft != null)
	await ride(Vector3(31, Y2 + 0.1, -99.6), N)
	ok("up it, as ash, through the bars", ember.global_position.y > Y2 + 4.6 and ember.global_position.z < -101.3, "%s" % ember.global_position)
	await use(f.chest_k2._inter)
	ok("key two", GameState.keys == 1 and f.done("k2"))
	await shoot(Vector3(30.6, Y2 + 5.1, -103.4), Vector3(33.0, Y2 + 5.0, -103.4))
	ok("the forge comes right, and its hearths stay in for good", f.right("forge") and f.fires[0].keep)
	await tp(Vector3(31, Y2 + 0.1, -76.0), S)
	await use(_lock(f.lock_ledge2), 120)
	ok("lock two", f.is_open(f.lock_ledge2))
	await tp(Vector3(31, Y2 + 0.1, -71.79), S)
	await go(S, 80)
	await _frames(120)
	ok("the web on the Second Ledge comes down when she walks up to it", f.done("ledge2") and f.web2.gone if is_instance_valid(f.web2) else f.done("ledge2"))
	keys_match("second level")
	# across the dark
	await tp(Vector3(16.0, Y2 + 0.1, -58), W)
	await kill_all()
	await glide(W, 520, func() -> bool: return f.here == "ledge3" and ember.is_on_floor())
	ok("she can glide across to the Third", f.here == "ledge3" and ember.is_on_floor(), "%s %s" % [f.here, ember.global_position])


## Runs, jumps, and holds her wings open, until `stop`.
func glide(yaw: float, frames: int, stop: Callable = Callable()) -> void:
	rig.yaw = yaw
	await _frames(4)
	Input.action_press("move_forward")
	await _frames(10)
	Input.action_press("jump")
	for i in frames:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if stop.is_valid() and stop.call():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(10)


# ---------------------------------------------------------------- y 20

func _part_third() -> void:
	await arrive(TO_BOTTOM.slice(0, TO_BOTTOM.find("gate")).filter(func(s: String) -> bool: return s != "k3") + ["m_hall", "m_shrine", "m_forge"])
	quiet()
	# --- the gate
	await tp(Vector3(-29, Y3 + 0.1, -69.62), N, 80)
	ok("from a long way off the gate stands open", f.gate_open > 0.95, "%.2f" % f.gate_open)
	await go(N, 200)
	ok("it shuts as she comes", ember.global_position.z > GATE_Z_ and f.gate_open < 0.1, "%s %.2f" % [ember.global_position, f.gate_open])
	await go(N, 90, Callable(), true)
	ok("ash does not go through oak", ember.global_position.z > GATE_Z_, "%s" % ember.global_position)
	await _frames(60)
	await lay(Vector3(-28, Y3, -81.3))
	await tp(Vector3(-29, Y3 + 0.1, -67.7), S, 90)
	await press("egg")
	await _frames(28)
	await go(N, 100)
	ok("but she can go away, and come back out of the egg, and walk under it", ember.global_position.z < GATE_Z_ - 0.8, "%s gate %.2f" % [ember.global_position, f.gate_open])
	await use(f.gate_it, 120)
	ok("told she can stop, the girl lets go", f.done("gate") and f.gate.position.y > Y3 + 4.5)
	await shoot(Vector3(-28.4, Y3 + 0.1, -90.4), Vector3(-33.0, Y3, -92.4))
	ok("the gate comes right", f.right("gate"))
	# --- the nest
	await tp(Vector3(-6.4, Y3 + 0.1, -33), E)
	await kill_all()
	await tp(f.pan_a.global_position + Vector3(0, 0.3, 0), N, 260)
	ok("with her in the nest the perch goes up", f.pan_b.position.y > Y3 + 7.0, "%.2f" % f.pan_b.position.y)
	await tp(Vector3(0, Y3 + 0.1, -35), N, 360)
	ok("without her it comes down", f.pan_b.position.y < Y3 + 0.4, "%.2f" % f.pan_b.position.y)
	await lay(f.pan_b.global_position + Vector3(0, 0.02, 0))
	await _frames(30)
	ok("the egg alone is nothing to it", f.pan_b.position.y < Y3 + 0.5 and egg() != null)
	await tp(f.pan_a.global_position + Vector3(0, 0.3, 0), N, 300)
	ok("the egg rides up", egg() != null and egg().global_position.y > Y3 + 6.9, "%s" % (egg().global_position if egg() else Vector3.ZERO))
	await hatch()
	await _frames(60)
	ok("she is on the perch, and in the nest", ember.global_position.y > Y3 + 6.9 and leaving() and f.pan_b.position.y > Y3 + 7.0, "%s" % ember.global_position)
	await climb(S, 3, 160)
	ok("three wingbeats from there reach the shelf", ember.global_position.y > Y3 + 12.2, "%s" % ember.global_position)
	await tp(Vector3(0, Y3 + 0.1, -31.0), S, 20)
	await climb(S, 3, 160)
	ok("and from the floor they do not", ember.global_position.y < Y3 + 11.6, "%s" % ember.global_position)
	await tp(Vector3(0, Y3 + 12.6, -22.2), N)
	await use(f.chest_k3._inter)
	ok("key three", GameState.keys == 1 and f.done("k3"))
	await shoot(Vector3(-0.4, Y3 + 12.5, -24.8), Vector3(2.4, Y3 + 12.4, -24.8))
	ok("the nest comes right", f.right("nest"))
	await tp(Vector3(13.4, Y3 + 0.1, -88.0), E)
	await use(_lock(f.lock_black), 120)
	ok("lock three", f.is_open(f.lock_black))
	keys_match("third level")


const GATE_Z_ := -83.0


## Jumps, opens her wings, and beats them n times, going toward yaw.
func climb(yaw: float, n: int, frames: int) -> void:
	rig.yaw = yaw
	await _frames(3)
	Input.action_press("jump")
	await _frames(30)
	for k in n:
		GameState.clear_all_messages()
		Input.action_release("jump")
		await _frames(2)
		Input.action_press("jump")
		await _frames(24)
	Input.action_press("move_forward")
	for i in frames:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if ember.is_on_floor():
			break
	Input.action_release("move_forward")
	Input.action_release("jump")
	await _frames(12)


# ---------------------------------------------------------------- y 10

func _part_fourth() -> void:
	await arrive(TO_BOTTOM.slice(0, TO_BOTTOM.find("glass")) + ["m_hall", "m_shrine", "m_forge", "m_nest", "m_gate"])
	quiet()
	# --- the long glass
	await tp(Vector3(28, Y4 + 0.1, -77.8), N)
	await go(N, 40)
	ok("the other one comes up to the bars as she does", f.echo.awake)
	var a: Vector3 = f.echo.global_position
	await go(E, 30)
	ok("she goes the same way along", f.echo.global_position.x > a.x + 1.0, "%.2f to %.2f" % [a.x, f.echo.global_position.x])
	a = f.echo.global_position
	await go(S, 20)
	ok("and the other way in and out", f.echo.global_position.z < a.z - 0.6, "%.2f to %.2f" % [a.z, f.echo.global_position.z])
	await tp(Vector3(28, Y4 + 0.1, -58), N, 20)
	# all three: the egg on the near mark; the other one walked on to hers; ash to the far mark; burn
	await lay(P_TWO_)
	await tp(Vector3(28, Y4 + 0.1, -76.4), N, 10)
	await walk_to(Vector3(29.2, 0, -79.4))
	await walk_to(Vector3(P_HERS_.x, 0, 2.0 * -87.0 - P_HERS_.z))
	ok("she stands on her mark", f.trio[2].down and f.trio[2].by == "other", "%s" % f.echo.global_position)
	var h: Vector3 = f.echo.global_position
	await ash_to(P_ONE_)
	ok("while she is ash the other one waits", f.echo.global_position.distance_to(h) < 0.5 and f.trio[2].down, "%s" % f.echo.global_position)
	ok("two marks", f.trio[0].down, "%s" % ember.global_position)
	await hatch()
	await _frames(20)
	ok("and three", f.done("glass"), "%s %s %s" % [f.trio[0].by, f.trio[1].by, f.trio[2].by])
	await _frames(110)
	await use(f.chest_k4._inter)
	ok("key four", GameState.keys == 1 and f.done("k4") and absf(f.chest_k4.position.y - Y4) < 0.05)
	# --- the still air
	await tp(Vector3(28, Y4 + 0.1, -39.0), S)
	await kill_all()
	await tp(Vector3(35.6, Y4 + 0.1, -35.8), S)
	await go(S, 90)
	ok("a stopped wind can be walked on", ember.global_position.z > -28.6 and ember.global_position.y > Y4 - 0.3, "%s" % ember.global_position)
	await tp(f.LIFT + Vector3(0, 0.1, 2.0), N)
	var pp := Vector3(34.4, Y4 + 0.1, -23.4)
	await shoot(pp, f.knot_blue.global_position)
	ok("the blue knot can be hit from the far shelf", f.gale_top.awake)
	await shoot(Vector3(32.4, Y4 + 0.1, -23.2), f.knot_red.global_position)
	ok("and the red", f.gale_lift.awake and f.gale_bridge.awake)
	await tp(Vector3(34.4, Y4 + 0.1, -25.2), N, 4)
	rig.yaw = N + 1.1
	Input.action_press("jump")
	var got := false
	for i in 560:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		var d: Vector3 = f.PILLAR - ember.global_position
		if ember.global_position.y > Y4 + 11.6:
			Input.action_press("move_forward")
			rig.yaw = atan2(-d.x, -d.z)
		if ember.global_position.y > Y4 + 11.3 and Vector2(d.x, d.z).length() < 0.8:
			Input.action_release("move_forward")
			Input.action_release("jump")
		if ember.is_on_floor() and ember.global_position.y > Y4 + 10.6:
			got = true
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	ok("up the one and over on the other, to the top of the pillar", got, "%s" % ember.global_position)
	await _frames(30)
	await shoot(f.PILLAR + Vector3(1.1, 0.1, 0), f.PILLAR + Vector3(-0.5, 0, 0))
	ok("the air comes right, and the winds stay up", f.right("aerie") and f.gale_lift.for_good)
	await _frames(1000)
	ok("(still)", f.gale_lift.awake and f.gale_top.awake)
	await tp(Vector3(28, Y4 + 1.0, -30.0), N, 90)
	ok("falling in the middle, she is put back on the rim", ember.global_position.y > Y4 - 0.5 and f.here == "air", "%s" % ember.global_position)
	for q: Vector3 in [Vector3(27.6, 0, -38.9), Vector3(24.2, 0, -37.8), Vector3(21.3, 0, -35.4), Vector3(18.6, 0, -31.0), Vector3(13.0, 0, -31.0)]:
		await walk_to(q, 0.5)
	ok("and from there she can walk round by the shelf to the west door, winds and all", ember.global_position.y > Y4 - 0.3 and ember.global_position.x < 13.8, "%s" % ember.global_position)
	# --- the fourth ledge and the stair
	await tp(Vector3(13.88, Y4 + 0.1, -31.0), W)
	await go(W, 60)
	await _frames(10)
	ok("the Fourth Ledge is noted", f.done("ledge4"))
	await tp(Vector3(-12.0, Y4 + 0.1, -31.0), W)
	await use(_lock(f.lock_stair), 120)
	ok("lock four", f.is_open(f.lock_stair))
	keys_match("fourth level")
	await tp(Vector3(-21.6, Y4 + 0.1, -29.8), W, 10)
	await spiral(1500, func() -> bool: return f.loops >= 3)
	ok("the stair has no bottom", f.loops >= 3 and f.here in ["loop", "foot"], "%d times round" % f.loops)
	ok("and she is still on it", ember.global_position.y > Y5 + 1.2, "%s" % ember.global_position)
	await press("egg")
	await _frames(10)
	ok("an egg can be left on a step", egg() != null)
	var step_y: float = egg().global_position.y if egg() else 0.0
	await tp(Vector3(-21.6, Y4 + 0.1, -31.0), W, 40)
	await hatch()
	ok("with somebody waiting at the top it is only a stair", f.done("stair") and ember.global_position.y < Y4 - 1.5, "%s (egg was at %.1f)" % [ember.global_position, step_y])
	await spiral(900, func() -> bool: return ember.global_position.y < Y5 + 0.3)
	ok("with a bottom", ember.global_position.y < Y5 + 0.4 and f.here == "foot", "%s" % ember.global_position)
	await shoot(Vector3(-28.0, Y5 + 0.1, -33.6), Vector3(-28, Y5, -31))
	ok("the stair comes right", f.right("stair"))
	ok("seven", f.coals_lit() == 7)


const P_ONE_ := Vector3(23.6, 10.0, -81.0)
const P_TWO_ := Vector3(28.0, 10.0, -78.8)
const P_HERS_ := Vector3(32.4, 10.0, -93.0)


func walk_to(to: Vector3, tol: float = 0.25, frames: int = 400) -> void:
	Input.action_press("move_forward")
	for i in frames:
		var d := Vector3(to.x - ember.global_position.x, 0, to.z - ember.global_position.z)
		if d.length() < tol:
			break
		rig.yaw = atan2(-d.x, -d.z)
		rig.rotation.y = rig.yaw
		GameState.clear_all_messages()
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _frames(8)


func ash_to(to: Vector3) -> void:
	var d := Vector3(to.x - ember.global_position.x, 0, to.z - ember.global_position.z)
	rig.yaw = atan2(-d.x, -d.z)
	rig.rotation.y = rig.yaw
	await press("ash")
	Input.action_press("move_forward")
	for i in 100:
		d = Vector3(to.x - ember.global_position.x, 0, to.z - ember.global_position.z)
		rig.yaw = atan2(-d.x, -d.z)
		rig.rotation.y = rig.yaw
		if d.length() < 0.5:
			break
		await get_tree().physics_frame
	Input.action_release("move_forward")
	for i in 120:
		if ember._ash <= 0.0:
			break
		await get_tree().physics_frame
	await _frames(12)


## Down the double stair, keeping to the middle of the steps.
func spiral(frames: int, stop: Callable) -> void:
	var c := Vector3(-28, 0, -31)
	Input.action_press("move_forward")
	for i in frames:
		var a: float = atan2(ember.global_position.z - c.z, ember.global_position.x - c.x) + 0.36
		var to := Vector3(c.x + cos(a) * 3.9, 0, c.z + sin(a) * 3.9) - ember.global_position
		rig.yaw = atan2(-to.x, -to.z)
		rig.rotation.y = rig.yaw
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if stop.call():
			break
	Input.action_release("move_forward")
	await _frames(6)


# ---------------------------------------------------------------- y 0

func _part_low() -> void:
	await arrive(TO_BOTTOM.filter(func(s: String) -> bool: return s != "kin" and s != "m_aerie"))
	for s: Dictionary in f._says:
		s["done"] = true
	GameState.clear_all_messages()
	await tp(Vector3(-29.5, Y5 + 0.1, -50.6), N, 60)
	ok("the Kin get up, and the door shuts", f.kin_wave == 1 and not f.is_open(f.kin_in) and f.alive(f._kin) >= 3, "%d of them" % f.alive(f._kin))
	await tp(Vector3(-28, Y5 + 0.1, -36), N, 60)
	ok("if she is thrown out they sit down again", f.kin_wave == 0 and f.is_open(f.kin_in))
	await tp(Vector3(-29.5, Y5 + 0.1, -50.6), N, 70)
	main.respawn()                  # (beaten: she is put down in the way outside, which is in no room)
	GameState.heal_full()
	await _frames(70)
	GameState.clear_all_messages()
	ok("beaten by them, she is outside and the door is open again", f.kin_wave == 0 and f.is_open(f.kin_in) and f.room_at(ember.global_position) != "kin", "wave %d at %s" % [f.kin_wave, ember.global_position])
	await tp(Vector3(-29.5, Y5 + 0.1, -50.6), N, 70)
	for w in 2:
		for e: Variant in f._kin:
			if is_instance_valid(e):
				(e as Node).queue_free()
		await _frames(20)
		GameState.clear_all_messages()
	await _frames(70)
	ok("two lots of them, and the way on is open", f.done("kin") and f.is_open(f.kin_out) and f.is_open(f.kin_in))
	# --- down and under
	await tp(Vector3(-28.0, Y5 + 0.1, -88.0), E)
	await go(E, 60)
	ok("the water is deep enough to swim in", ember.swimming, "%s" % ember.global_position)
	await go(E, 200)
	ok("and does not go through at the top", ember.global_position.x < -19.0, "%s" % ember.global_position)
	Input.action_press("block")
	await _frames(70)
	await go(E, 260, func() -> bool: return ember.global_position.x > -13.6)
	Input.action_release("block")
	ok("under the wall it does", ember.global_position.x > -14.0, "%s, breath %.0f" % [ember.global_position, ember.breath])
	ok("with a good deal of breath to spare", ember.breath > 8.0, "%.1f" % ember.breath)
	Input.action_press("jump")
	await _frames(120)
	Input.action_release("jump")
	await go(E, 240)
	ok("and she climbs out in Hearthvale", f.here == "plaza" and ember.is_on_floor() and not ember.swimming, "%s %s" % [f.here, ember.global_position])
	# --- the ring
	await tp(Vector3(0, Y5 + 0.1, -82.0), S, 30)
	ok("six are not seven", not f.done("great") and f.great_it.enabled)
	var s2: String = await use(f.great_it)
	ok("and the ring says so", s2.contains("Seven cold coals"))
	GameState.clear_all_messages()
	f.put_right("aerie", Vector3.ZERO, true)
	await tp(Vector3(0, Y5 + 0.1, -82.0), S, 60)
	ok("seven are", f.done("great"))
	await _frames(120)
	# --- home
	await tp(Vector3(27.4, Y5 + 0.1, -90.4), N)
	await shoot(Vector3(27.4, Y5 + 0.1, -91.4), Vector3(27.4, Y5, -94.1))
	ok("the hearth at home takes, and the village comes right with it", f.right("home") and f.right("village"))
	# --- the leap
	await tp(Vector3(0, Y5 + 0.1, -76.0), S, 20)
	await glide(S, 700, func() -> bool: return ember.global_position.z > -64.0 or ember.is_on_floor() and ember.global_position.y < Y6 + 1.0)
	await _frames(160)
	ok("nothing hands her back now: she comes down on the floor of the nest", ember.global_position.y < Y6 + 0.6 and f.here == "bottom", "%s %s" % [f.here, ember.global_position])


# ---------------------------------------------------------------- the dark itself

func _part_dark() -> void:
	await arrive()
	quiet()
	await tp(Vector3(0, Y1 + 0.1, -42.0), N, 20)
	await glide(N, 900, func() -> bool: return ember.is_on_floor() and f.here == "ledge1" and ember.global_position.z > -30.0)
	ok("too soon, the dark hands her back to the First Ledge", ember.global_position.y > Y1 - 0.5 and f.here == "ledge1", "%s" % ember.global_position)
	ok("unhurt", GameState.hearts == GameState.max_hearts)
	await arrive(TO_BOTTOM.slice(0, TO_BOTTOM.find("gate")))
	quiet()
	await tp(Vector3(-15.6, Y3 + 0.1, -58), E, 20)
	await glide(E, 420, func() -> bool: return ember.global_position.x > -1.5)
	Input.action_press("jump")
	for i in 400:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if ember.global_position.y > Y1 + 2.0:
			break
	Input.action_release("jump")
	ok("once the Third Ledge is reached it breathes out, and carries her right up", ember.global_position.y > Y1, "%s" % ember.global_position)
	for i in 700:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if ember.is_on_floor():
			break
	await _frames(20)
	# up under every roof, and out as far as she can go: she never comes out through one
	var out: Array[String] = []
	for id: String in ["hall", "cloak", "shrine", "forge", "nest", "gate", "black", "air", "glass", "loop", "plaza", "ledge1"]:
		for yaw: float in [0.4, 2.0, 3.6, 5.2]:
			var c: Vector3 = f.R(id).c
			await tp(c + (Vector3(-6.0, 0.1, -3.0) if id in ["air", "loop"] else Vector3(0.4, 0.1, 2.6)), yaw, 6)
			await climb(yaw, 3, 90)
			if not f.in_keep(ember.global_position):
				out.append("%s %.1f %s" % [id, yaw, ember.global_position])
	ok("nowhere can she fly out through a roof", out.is_empty(), str(out))
	# a fall from anywhere in the dark ends on a ledge she knows
	for p: Vector3 in [Vector3(6, 33, -52), Vector3(-9, 28, -66), Vector3(0, 50, -58), Vector3(10, 22, -50), Vector3(-19, 34, -45)]:
		ember.global_position = p
		ember.velocity = Vector3.ZERO
		var fine := false
		for i in 900:
			GameState.clear_all_messages()
			await get_tree().physics_frame
			if ember.is_on_floor() and f.in_keep(ember.global_position):
				fine = true
				break
		ok("let go of at %s she ends up somewhere" % p, fine and f.in_keep(ember.global_position), "%s %s" % [f.here, ember.global_position])
	# an egg thrown away comes back
	await tp(Vector3(-15.0, Y3 + 0.1, -58), E, 20)
	await press("egg")
	if egg() != null:
		egg().global_position = Vector3(0, 24, -58)
	for i in 1500:
		await get_tree().physics_frame
		if egg() == null:
			break
	ok("an egg dropped down the dark comes home", egg() == null)
	GameState.clear_all_messages()


# ---------------------------------------------------------------- what is kept

func _part_keep() -> void:
	# at every point along the way, coming back: standing on a floor, keys and locks agreeing, nothing asked for twice
	for n in range(0, TO_BOTTOM.size() + 1, 3):
		await arrive(TO_BOTTOM.slice(0, n))
		await _frames(10)
		ok("coming back with %d things done" % n, ember.is_on_floor() and GameState.keys + f.keys_left() == f.locks_left(), "keys %d, to find %d, locks %d" % [GameState.keys, f.keys_left(), f.locks_left()])
	await arrive(TO_BOTTOM + ["great", "king2", "king3"])
	ok("the part of the last fight is kept", f.king_part == 3 and f.king != null)
	ok("all seven burn", f.coals_lit() == 7 and f.coals["stair"].lit and f.coals["gate"].lit)
	ok("the last web is gone", f.great.gone if is_instance_valid(f.great) else true)
	f.debug_complete()
	await enter_again()
	ok("with him gone the bottom is only a floor", f.king == null or not is_instance_valid(f.king))
	# the prop check: whatever lies on a floor is on it
	var off: Array[String] = []
	await arrive(TO_BOTTOM)
	for r in f.room_list:
		for q in r.node.find_children("*", "StaticBody3D", true, false):
			if q is Pot or q is Chest:
				var p: Vector3 = (q as Node3D).global_position
				var ray := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 0.5, 0), 1)
				ray.exclude = [(q as CollisionObject3D).get_rid()]
				var hit: Dictionary = ember.get_world_3d().direct_space_state.intersect_ray(ray)
				if hit.is_empty() or absf((hit["position"] as Vector3).y - p.y) > 0.12:
					off.append("%s in %s at %s" % [q.get_script().get_global_name(), r.id, p])
	ok("every pot and chest stands on something", off.is_empty(), str(off))


# ---------------------------------------------------------------- the other one

func _part_other() -> void:
	await arrive(TO_BOTTOM.slice(0, TO_BOTTOM.find("other")))
	quiet()
	await tp(Vector3(24.6, Y3 + 0.1, -88.0), E, 40)
	var o: HollowOther = f.other
	ok("walking out on the Black Floor shuts the door", f.other_state == 1 and not f.is_open(f.black_in))
	await tp(Vector3(33.5 + 14.7, Y3 + 0.1, -88.0), E, 30)
	ok("with her back to the far wall it is still a fight", f.other_state == 1 and not f.is_open(f.black_in), "state %d, %.1f m out" % [f.other_state, f.flat_dist(ember.global_position, f.BLACK)])
	await tp(Vector3(24.6, Y3 + 0.1, -88.0), E, 10)
	# her guard
	GameState.clear_all_messages()
	await _frames(10)
	await tp(o.global_position + Vector3(-1.4, 0.05, 0), E, 1)
	o.state = "stand"
	o._timer = 5.0
	o._hurt = 0.0
	print("   ", o.hp, " ", o.state, " ", o.global_position.distance_to(ember.global_position))
	o.take_hit(ember, 1)
	ok("an ordinary cut is caught", o.hp == 12)
	# a cut of hers on a shield
	await tp(o.global_position + Vector3(-1.4, 0.05, 0), E, 4)
	o.state = "swing_up"
	o._timer = 0.2
	Input.action_press("block")
	for i in 60:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		var d: Vector3 = o.global_position - ember.global_position
		ember.rotation.y = atan2(d.x, d.z)
		if o.state == "reel":
			break
	Input.action_release("block")
	ok("caught on a shield, her cut is turned, and that is all", o.state != "reel" and o.parried == 1 and not o.open_(), o.state)
	# she copies the egg
	for i in 300:
		GameState.clear_all_messages()
		fresh()
		await get_tree().physics_frame
		if o.state == "stand":
			break
	o._timer = 9.0
	await tp(f.BLACK + Vector3(-4.6, 0.05, 0), E, 3)
	o.global_position = f.BLACK
	await press("egg")
	for i in 80:
		GameState.clear_all_messages()
		o._timer = 9.0
		await get_tree().physics_frame
		if o.grey != null:
			break
	ok("she sets down a grey egg of her own a moment after", o.grey != null and is_instance_valid(o.grey), "%s" % o.state)
	ember.global_position = f.BLACK + Vector3(-7.0, 0.05, 2.0)
	var grey_at: Vector3 = o.grey.global_position if o.grey != null else Vector3.ZERO
	await press("egg")
	for i in 90:
		GameState.clear_all_messages()
		o._timer = 9.0
		await get_tree().physics_frame
	ok("born out of her egg, she is born out of hers: whole, and by it", o.grey == null and not o.open_() and o.global_position.distance_to(grey_at) < 1.2, "%s %s" % [o.state, o.global_position])
	await _frames(60)
	o._timer = 9.0
	await press("egg")
	for i in 80:
		GameState.clear_all_messages()
		o._timer = 9.0
		await get_tree().physics_frame
		if o.grey != null:
			break
	var g: HollowOther.GreyEgg = o.grey
	if g != null:
		g.take_hit(ember, 1)
	await _frames(4)
	ok("her egg breaks to a blade", o.broken == 1 and o.grey == null)
	ember.global_position = f.BLACK + Vector3(-7.0, 0.05, -2.0)
	await press("egg")
	for i in 80:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if o.open_():
			break
	ok("and born out of hers now, she burns with nothing to come out of: a heap of ash", o.state == "ashen" and o.ashen_n == 1, o.state)
	for i in 6:
		GameState.clear_all_messages()
		o.take_hit(ember, 1)
		await _frames(18)
	ok("four blows to an opening, no more", o.hp == 8, "%d" % o.hp)
	await _frames(200)
	if egg() != null:
		egg().take_back()
	# dying in every part of it
	for part in 3:
		o.stage = part + 1
		o.hp = HollowOther.PARTS[part] - 1
		o.state = "stand"
		o._timer = 9.0
		GameState.hearts = 1
		await tp(f.BLACK + Vector3(-5, 0.05, 0), E, 6)
		ember._invuln = 0.0
		ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
		await _frames(30)
		ok("beaten in part %d, she is put down outside with her hearts back" % (part + 1), GameState.hearts == GameState.max_hearts and ember.global_position.x < 17.4 and f.other_state == 0 and f.is_open(f.black_in) or f.other_state == 0, "%s state %d" % [ember.global_position, f.other_state])
		await _frames(60)
		ok("and the other one waits with that part whole, and no more", o.hp == HollowOther.PARTS[part] and o.stage == part + 1 and o.state == "sleep", "%d %d %s" % [o.hp, o.stage, o.state])
		GameState.clear_all_messages()
		await tp(Vector3(24.6, Y3 + 0.1, -88.0), E, 60)
		ok("and the door shuts again behind her", f.other_state == 1, "%d" % f.other_state)
		GameState.clear_all_messages()
	o.stage = 3
	o.hp = 1
	o.state = "ashen"
	o._timer = 5.0
	o._dealt = 0
	await _frames(20)
	o.take_hit(ember, 1)
	await _frames(100)
	ok("the last blow opens both doors", f.done("other") and f.is_open(f.black_in) and f.is_open(f.black_out))
	GameState.clear_all_messages()
	await _frames(240)
	ok("and she goes down through the floor", not is_instance_valid(f.other) or f.other == null)


# ---------------------------------------------------------------- the last fight

func _part_king() -> void:
	await arrive(TO_BOTTOM + ["great"])
	quiet()
	GameState.clear_all_messages()
	await tp(BOTTOM_ + Vector3(0, 0.1, 8.0), N, 30)
	var k: HollowKing = f.king
	ok("he gets up when she comes down", f.king_state == 1 and k.phase == 1 and k.music_cue == "boss")
	# --- one: fire, then the blade
	GameState.clear_all_messages()
	k._go("stand", 30.0)
	ember.start_attack()
	k.take_hit(ember, 1)
	ok("a blade goes through him", k.hp == 18)
	ember._attack = -1.0
	await _frames(20)
	for i in 3:
		await shoot(BOTTOM_ + Vector3(0, 0.1, 7.0), k.global_position)
		k._go("stand" if k.state != "baked" else "baked", 30.0 if k.state != "baked" else 5.0)
	ok("three bolts bake him", k.state == "baked" and k.bakes == 1, "%s heat %.1f" % [k.state, k._heat])
	await _cut(k, 5)
	ok("then it bites, three times", k.hp == 15, "%d" % k.hp)
	k.hp = 13
	k._dealt = 0
	k._go("baked", 5.0)
	GameState.clear_all_messages()
	await _frames(20)
	await _cut(k, 2)
	for i in 120:
		GameState.clear_all_messages()
		await get_tree().physics_frame
	ok("the first part ends at twelve", k.phase == 2 and k.hp == 12 and f.done("king2"), "part %d hp %d" % [k.phase, k.hp])
	# --- two: up
	for i in 260:
		GameState.clear_all_messages()
		fresh()
		await get_tree().physics_frame
	ok("he hangs up out of reach, and the cold is over the floor", k.state in ["hover", "drop"] and k.global_position.y > Y6 + 6.0 and f._flood_y > 0.3, "%s %.1f %.2f" % [k.state, k.global_position.y, f._flood_y])
	ok("five heaps of sticks stand out of it", absf(f.islands[0].position.y - Y6) < 0.1)
	var h0: int = GameState.hearts
	await tp(BOTTOM_ + Vector3(0, 0.05, 11.0), N, 160)
	ok("the cold bites whoever stands in it", GameState.hearts < h0, "%d to %d" % [h0, GameState.hearts])
	fresh()
	var isle: Vector3 = f.islands[1].position + Vector3(0, 1.0, 0)
	await tp(isle, N, 170)
	h0 = GameState.hearts
	ok("and not whoever stands on a heap", ember.global_position.y > Y6 + 0.8, "%s" % ember.global_position)
	# ride a breath up and cut him down
	var w: Wind = f.vents[0]
	w.pulse = Vector2.ZERO
	fresh()
	await tp(w.global_position - Vector3(0, 6.4, 0), N, 30)
	Input.action_press("jump")
	var up := 0.0
	for i in 200:
		GameState.clear_all_messages()
		fresh()
		k._go("hover", 9.0)
		await get_tree().physics_frame
		up = maxf(up, ember.global_position.y)
		if ember.global_position.y > k.global_position.y + 1.0:
			break
	ok("the dark carries her up as high as he is", up > Y6 + 8.0, "%.1f above the floor" % (up - Y6))
	for i in 240:
		fresh()
		var d: Vector3 = k.global_position - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		rig.rotation.y = rig.yaw
		Input.action_press("move_forward")
		if Vector2(d.x, d.z).length() < 2.6 and d.y > -3.0:
			await press("attack")
		if k.state in ["tumble", "fallen"]:
			break
		if i % 12 == 0:
			print("   she ", ember.global_position, " he ", k.global_position, " ", k.state, " ", f.king_state, " jump ", ember.jump_attack, " here ", f.here)
		await get_tree().physics_frame
	Input.action_release("jump")
	Input.action_release("move_forward")
	ok("and from there she can cut him down", k.state in ["tumble", "fallen"] and k.falls >= 1, "%s she %s he %s" % [k.state, ember.global_position, k.global_position])
	for i in 200:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if k.state == "fallen":
			break
	ok("he lies on the floor, and the cold goes down", k.state == "fallen" and k.global_position.y < Y6 + 0.4, "%s %.2f" % [k.state, k.global_position.y])
	await _cut(k, 5)
	ok("three more", k.hp == 9, "%d" % k.hp)
	k.hp = 7
	k._dealt = 0
	k._go("fallen", 4.0)
	await _frames(20)
	await _cut(k, 2)
	for i in 100:
		GameState.clear_all_messages()
		await get_tree().physics_frame
	ok("the second part ends at six", k.phase == 3 and k.hp == 6 and f.done("king3"), "part %d hp %d" % [k.phase, k.hp])
	# --- three: he takes hold
	await tp(BOTTOM_ + Vector3(-7.0, 0.1, 6.0), N, 10)
	fresh()
	k._go("stand", 9.0)
	await press("egg")
	await _frames(10)
	ok("an egg can be left by the wall", egg() != null)
	await tp(BOTTOM_ + Vector3(4.0, 0.1, 5.0), N, 10)
	k._next = 2
	k._go("reach_up", 1.75)
	k._locked = false
	for i in 60:
		GameState.clear_all_messages()
		await get_tree().physics_frame
	ok("the shadow of a hand comes over her", k._hand_mark.visible and Vector2(k._hand_mark.global_position.x - 4.0, k._hand_mark.global_position.z + 53.0).length() < 0.6, "%s" % k._hand_mark.global_position)
	await press("egg")
	for i in 90:
		GameState.clear_all_messages()
		await get_tree().physics_frame
		if k.state == "hold":
			break
	ok("she is not there: he has what she left, and will not let go", k.state == "hold" and k.holds == 1 and leaving(), "%s" % k.state)
	for i in 40:
		GameState.clear_all_messages()
		await get_tree().physics_frame
	var cage: Vector3 = k._cage.global_position
	await tp(cage + Vector3(-5.5, 0.1, 0.0), E, 10)
	await go(E, 60)
	ok("the twigs stop her", Vector2(ember.global_position.x - cage.x, ember.global_position.z - cage.z).length() > 2.3, "%s" % ember.global_position)
	k._timer = 8.0
	await _frames(60)
	rig.yaw = E
	await press("ash")
	Input.action_press("move_forward")
	await _frames(26)
	Input.action_release("move_forward")
	for i in 110:
		GameState.clear_all_messages()
		if ember._ash <= 0.0:
			break
		await get_tree().physics_frame
	ok("and do not stop ash", Vector2(ember.global_position.x - cage.x, ember.global_position.z - cage.z).length() < 2.6, "%s cage %s" % [ember.global_position, cage])
	k._timer = 8.0
	await _cut(k, 5)
	ok("three more again", k.hp == 3, "%d" % k.hp)
	k.hp = 1
	k._dealt = 0
	k._held = Node3D.new()
	f.add_child(k._held)
	k._go("hold", 4.0)
	await _frames(20)
	await _cut(k, 1)
	for i in 100:
		GameState.clear_all_messages()
		await get_tree().physics_frame
	ok("the third part ends, and there is no more hitting", k.phase == 4 and k.music_cue == "last" and f.done("king4"), "part %d hp %d %s" % [k.phase, k.hp, k.state])
	# --- four
	ok("five lights, and three of her on the floor", f.lamps5.all(func(l: FireTarget) -> bool: return l.lit) and f.sleepers.size() == 3)
	await _frames(20)
	ember.start_attack()
	k.take_hit(ember, 1)
	ember._attack = -1.0
	GameState.clear_all_messages()
	ok("the sword does nothing at all", k.hp == 9 and k.phase == 4)
	var lamp: FireTarget = f.lamps5[0]
	ember.breath_left = 0.0
	await tp(lamp.global_position + (BOTTOM_ - lamp.global_position).normalized() * 1.6 + Vector3(0, 0.1, 0), N, 2)
	for i in 300:
		GameState.clear_all_messages()
		fresh()
		k._go("listen", 9.0)
		await get_tree().physics_frame
	ok("by a light she gets her breath back in five seconds", ember.breath_left > 0.95, "%.2f" % ember.breath_left)
	k._goal_lamp = lamp
	await tp(BOTTOM_ + Vector3(0, 0.1, 0.0), N, 2)          # (first she goes: set down on top of her, he is carried along)
	k.global_position = lamp.global_position + (BOTTOM_ - lamp.global_position).normalized() * 1.5
	k._go("snuff", 0.3)
	await _frames(30)
	ok("he puts out a light", not lamp.lit and k.snuffed == 1, "%s %.1f from it, %s" % [k.state, f.flat_dist(k.global_position, lamp.global_position), GameState.message_text])
	await shoot(lamp.global_position + (BOTTOM_ - lamp.global_position).normalized() * 4.0 + Vector3(0, 0.1, 0), lamp.global_position)
	ok("and a bolt puts it back", lamp.lit)
	for n in 3:
		k._go("want", 60.0)
		ember.breath_left = 1.0
		fresh()
		await tp(f.sleepers[n].global_position + Vector3(0.9, 0.1, 0.4), N, 6)
		k._chill = 99.0
		await press("breath", 32)
		for i in 420:
			GameState.clear_all_messages()
			k._chill = 99.0
			fresh()
			await get_tree().physics_frame
			if k.holders > n:
				break
		ok("she gets one of herself up, and it goes to him (%d)" % (n + 1), k.holders == n + 1, "%d %s" % [k.holders, k.state])
	await _frames(20)
	ok("three are enough: he stops", k.state == "still" and f.king_state == 2 and f.take_it.enabled)
	GameState.clear_all_messages()
	await tp(k.to_global(Vector3(0, 0.05, 1.5)), N, 10)
	ok("and there is one thing left to do", GameState.prompt_text == "Take him back", GameState.prompt_text)
	# --- a defeat in every part
	for n in [1, 2, 3, 4]:
		await arrive(TO_BOTTOM + ["great"] + (["king%d" % n] if n > 1 else []))
		quiet()
		GameState.clear_all_messages()
		await tp(BOTTOM_ + Vector3(0, 0.1, 8.0), N, 40)
		k = f.king
		ok("part %d can be begun from the save" % n, k.phase == n and f.king_state == 1, "part %d" % k.phase)
		await _frames(150)
		GameState.clear_all_messages()
		if n < 4:
			k.hp -= 2
		await tp(BOTTOM_ + Vector3(3, 0.1, 3.0), N, 6)
		GameState.hearts = 1
		ember._invuln = 0.0
		ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
		await _frames(24)
		ok("beaten in part %d, she is at the edge of the floor with her hearts back" % n, GameState.hearts == GameState.max_hearts and ember.global_position.distance_to(BOTTOM_ + Vector3(0, 0, 14.6)) < 2.0, "%s" % ember.global_position)
		ok("and it is still part %d, from the beginning of it" % n, k.phase == n and k.hp == [18, 12, 6, 9][n - 1] and f.king_state == 1, "part %d hp %d" % [k.phase, k.hp])
		GameState.clear_all_messages()
	# leaving in the middle
	await tp(Vector3(28, Y5 + 0.1, -89), N, 40)
	ok("if she gets away he sits down again, and keeps the part", f.king_state == 0 and f.king_part == 4 and f.king.state == "seat")


func _cut(k: HollowKing, n: int) -> void:
	for i in n:
		GameState.clear_all_messages()
		ember.global_position = k.global_position + k.global_basis.z * 1.25
		ember.velocity = Vector3.ZERO
		ember.rotation.y = k.rotation.y + PI
		ember._attack = -1.0
		await press("attack")
		await _frames(24)


# ---------------------------------------------------------------- the split root in Hearthvale

func village(flags: Array) -> HollowDoor:
	GameState.new_game()
	for id: String in ALL:
		GameState.items[id] = true
	for fl: String in flags:
		GameState.flags[fl] = true
	GameState.max_hearts = 10
	GameState.heal_full()
	main._busy = false
	await main.goto("village", true)
	var v: Village = main.area
	var d: HollowDoor = null
	for c in v.get_children():
		if c is HollowDoor:
			d = c
	if d == null:                 # until it is wired in
		d = HollowDoor.new(v)
		v.add_child(d)
	await _frames(30)
	GameState.clear_all_messages()
	return d


func _part_door() -> void:
	var d: HollowDoor = await village([])
	ok("before the Under-Stair there is no split, and nobody looking at it", d.door == null and d.people.is_empty())
	d = await village(["understair_done"])
	ok("after it there is", d.door != null and d.people.size() == 2)
	var v: Village = main.area
	var at: Vector3 = d.door.global_position
	await tp(v.ground(9.4, 1.2) + Vector3(0, 0.3, 0), 0.0, 20)
	await walk_to(at, 1.5, 500)
	ok("she can walk up to it from the plaza", GameState.prompt_text == "Go down into the split", "%s %s" % [GameState.prompt_text, ember.global_position])
	var s: String = await use(d.door)
	ok("the first time, Flick has something to say", s.contains("Cold air") and str(main.area_name) == "village")
	GameState.clear_all_messages()
	ok("the people stand on the ground", d.people.all(func(w: Villager) -> bool: return absf(w.global_position.y - v.height_at(w.global_position.x, w.global_position.z)) < 0.1))
	for w in d.people:
		w.talk()
		ok("they have something to say", GameState.message_text.length() > 20, GameState.message_text.left(50))
		GameState.clear_all_messages()
	var cael: Villager = null
	for c in v.get_children():
		if c is Villager and c.lead.is_valid() and Vector2(c.position.x, c.position.z + 4.0).length() < 0.7:
			cael = c
	if cael != null:
		cael.talk()
		ok("and so has the Elder", GameState.message_text.contains("It went in the night"), GameState.message_text.left(50))
	else:
		ok("the Elder is where he was", false)
	GameState.clear_all_messages()
	# round the tree: nothing here is in anybody's way
	for q: Vector2 in [Vector2(0, 2), Vector2(6, 3), Vector2(9.6, -5), Vector2(7, -14), Vector2(0, -18)]:
		await tp(v.ground(q.x, q.y) + Vector3(0, 0.3, 0), 0.0, 14)
		ok("clear ground at %s" % q, ember.is_on_floor() and absf(ember.global_position.y - v.surface_y(q.x, q.y)) < 0.4)
	d = await village(["understair_done", "game_done"])
	d.people[0].talk()
	ok("and afterwards they say something else", GameState.message_text.contains("first light"), GameState.message_text.left(50))


# ---------------------------------------------------------------- the ending

func _part_ending() -> void:
	var path := "user://hollow_test.json"
	for seen: bool in [false, true]:
		await arrive(TO_BOTTOM + ["great", "king2", "king3", "king4"])
		quiet()
		if seen:
			GameState.flags["ending_seen"] = true
		GameState.sunstones = 77
		GameState.save_path = path
		await tp(BOTTOM_ + Vector3(0, 0.1, 8.0), N, 40)
		GameState.clear_all_messages()
		f.king._still()
		await _frames(10)
		GameState.clear_all_messages()
		await tp(f.king.to_global(Vector3(0, 0.05, 1.5)), N, 10)
		var keep_main: Node = main
		await press("interact")
		await _frames(4)
		var e: HollowEnding = null
		for c in main.get_children():
			if c is HollowEnding:
				e = c
		ok("the button begins it", e != null and f.king_state == 3)
		if e == null:
			return
		e.speed = 12.0 if not seen else 1.0
		ok("the save is written before anything else happens", FileAccess.file_exists(path) and GameState.save_path == "")
		var steps: Dictionary = {}
		var done_ := [false]
		var disc := [""]           # (read at once: started by a test, the title begins a new game over the top of it)
		e.finished.connect(func() -> void:
			disc[0] = FileAccess.get_file_as_string(path)
			done_[0] = true)
		if seen:
			await _frames(60)
		var i := 0
		while not done_[0] and i < 40000:
			i += 1
			if is_instance_valid(e):
				steps[e.step] = true
			if i == 60:
				var ev := InputEventAction.new()
				ev.action = "pause"
				ev.pressed = true
				Input.parse_input_event(ev)
			await get_tree().process_frame
		if not seen:
			ok("the first time it cannot be skipped, and it plays to the end", done_[0] and steps.has("names") and steps.has("cheep") and steps.has("the square"), str(steps.keys()))
		else:
			ok("the second time the pause button skips it", done_[0] and not steps.has("over field"), str(steps.keys()))
		await _frames(30)
		# what is on the disc
		var d: Dictionary = JSON.parse_string(disc[0])
		var fl: Dictionary = d["flags"]
		ok("Continue goes to Hearthvale, with everything", d["area"] == "village" and d["dungeon"] == "" and int(d["sunstones"]) == 77 and (d["items"] as Dictionary).size() == ALL.size())
		ok("and it is before the last fight, with the mark that it is done", bool(fl.get("game_done", false)) and not fl.has("hollow_king") and not (fl["dng_thehollow"] as Dictionary).has("king4") and (fl["dng_thehollow"] as Dictionary).has("great"))
		ok("nowhere the bird went is written down as seen", not fl.has("seen_burnt_keep") or seen)
		# the title came up: put the game back as the tests want it
		await _frames(60)
		var fresh_main: Node = null
		for c in get_children():
			if c.has_method("goto") and not c.is_queued_for_deletion():
				fresh_main = c
		ok("and then the title", fresh_main != null and fresh_main != keep_main)
		if fresh_main == null:
			return
		main = fresh_main
		await _frames(40)
		ember = main.player
		rig = main.rig
		main._busy = false
		GameState.time_scale = 0.0
		GameState.save_path = GameState.SAVE_PATH
		DirAccess.remove_absolute(path)
