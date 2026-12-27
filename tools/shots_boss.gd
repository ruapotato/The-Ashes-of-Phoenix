extends Node
## Photographs the great ones in their own rooms: waiting, standing, in each of their blows, wounded, and at the end.
##   ./godot --fixed-fps 60 --disable-vsync --path . res://tools/shots_boss.tscn -- play [sentinel stillwater ...]
## Pictures go to screens/boss_<name>_<moment>.png.

var main: Node
var ember: EmberPlayer
var cam: Camera3D
var who := ""
var tail := ""            # (pictures taken on one of the graphics steps say so: "-- play low sentinel")


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(40)
	ember = main.player
	GameState.time_scale = 0.0
	DirAccess.make_dir_recursive_absolute("res://screens")
	cam = Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	var t0: int = Time.get_ticks_msec()
	SentinelBody.new().free()
	var t1: int = Time.get_ticks_msec()
	SentinelBody.new().free()
	print("made: %d ms the first time, %d ms after" % [t1 - t0, Time.get_ticks_msec() - t1])
	for e: Array in [["wick", func() -> Node: return UnderStairChandler.new()], ["broodless", func() -> Node: return HeartwoodBroodless.new()], ["hush", func() -> Node: return AerieHush.new()]]:
		t0 = Time.get_ticks_msec()
		((e[1] as Callable).call() as Node).free()
		print("made %s: %d ms" % [e[0], Time.get_ticks_msec() - t0])
	var all: Dictionary = {"sentinel": _sentinel, "stillwater": _stillwater, "striker": _striker, "lastfire": _lastfire, "brute": _brute, "captain": _captain, "king": _king, "wick": _wick, "broodless": _broodless, "hush": _hush}
	var asked: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return all.has(a))
	for step: String in ["low", "medium", "high"]:
		if OS.get_cmdline_user_args().has(step):
			Settings.set_value("graphics", ["low", "medium", "high"].find(step))
			tail = "_" + step
	for id: String in (all.keys() if asked.is_empty() else asked):
		who = id
		await (all[id] as Callable).call()
	get_tree().quit()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func enter(area: String, chapter: int) -> Node3D:
	Chapters.begin(chapter)
	GameState.max_hearts = 40
	GameState.heal_full()
	await main.goto(area, true)
	await frames(20)
	GameState.clear_all_messages()
	main.hud.visible = false
	cam.make_current()
	return main.area


func put(p: Vector3) -> void:
	ember.global_position = p
	ember.velocity = Vector3.ZERO


## From `side` radians round it (0 is straight in front of it), `far` metres off and `up` metres above what it looks at.
func snap(b: Node3D, name_: String, side: float = 0.5, far: float = 8.0, up: float = 1.2, high: float = 1.9) -> void:
	var at: Vector3 = b.global_position + Vector3(0, high, 0)
	var a: float = b.global_rotation.y + side
	cam.global_position = at + Vector3(sin(a) * far, up, cos(a) * far)
	cam.look_at(at, Vector3.UP)
	cam.make_current()
	get_tree().paused = true
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/boss_%s_%s%s.png" % [who, name_, tail])
	print("wrote boss_%s_%s" % [who, name_])
	get_tree().paused = false


func until(n: int, cond: Callable) -> bool:
	for i in n:
		if cond.call():
			return true
		await get_tree().physics_frame
		ember._invuln = 9.0
		GameState.clear_all_messages()
	return false


func _sentinel() -> void:
	var s: Sanctum = await enter("sanctum", 0)
	put(Vector3(0, 0.1, -109.0))
	for i in 60:
		if is_instance_valid(s._sentinel):
			break
		await get_tree().physics_frame
	var w: SanctumSentinel = s._sentinel as SanctumSentinel
	ember._invuln = 9.0
	await frames(110)
	await snap(w, "pillar", 0.35)
	GameState.clear_all_messages()
	await until(20, func() -> bool: return false)
	await snap(w, "waking", 0.35)
	await until(75, func() -> bool: return false)
	await snap(w, "rest", 0.45)
	await snap(w, "back", 2.6)
	await snap(w, "close", 0.35, 3.6, 0.5, 2.55)
	await snap(w, "far", 0.1, 14.0, 1.6)
	for hurt: String in ["", "_hurt", "_last"]:
		await until(500, func() -> bool: return w._state == "windup" and w._timer < 0.12)
		await snap(w, "windup" + hurt, 0.5, 8.5, 1.0, 2.3)
		await until(60, func() -> bool: return w._state == "slam" and w._timer < 0.05)
		await snap(w, "slam" + hurt, 0.8)
		await until(60, func() -> bool: return w._state == "recover" and w._timer < 1.4)
		await snap(w, "open" + hurt, 0.4, 7.0, 0.9, 1.5)
		if hurt == "_last":
			break
		while w.hp > (6 if hurt == "" else 1):
			w._hurt = 0.0
			w._state = "recover"
			w._timer = 1.0
			w.take_hit(ember, 1)
			await until(4, func() -> bool: return false)
		await until(26, func() -> bool: return false)
		await snap(w, "roar" if hurt == "" else "rags", 0.4, 7.0, 0.9, 1.9)
		await until(300, func() -> bool: return w._state == "chase")
		await until(30, func() -> bool: return false)
		await snap(w, "rest" + ("_hurt" if hurt == "" else "_last"), 0.45)
	w._hurt = 0.0
	w._state = "recover"
	var body: SentinelBody = w.body
	w.hp = 1
	w.take_hit(ember, 1)
	var at := 0
	for k: Array in [["dying1", 24], ["dying2", 80], ["dying3", 135], ["dying4", 190], ["dying5", 260], ["dying6", 890]]:
		while at < int(k[1]):
			at += 1
			await get_tree().physics_frame
			GameState.clear_all_messages()
		await snap(body, k[0], 0.5, 7.0, 1.0, 1.4)


func _stillwater() -> void:
	var s: Shrine = await enter("shrine", 1)
	var at := Vector3(32, 0.1, -167.2)
	put(at)
	for i in 90:
		if is_instance_valid(s._warden):
			break
		await get_tree().physics_frame
	var w: ShrineWarden = s._warden as ShrineWarden
	ember._invuln = 9.0
	await frames(20)
	await snap(w, "waiting", 0.35)
	await until(100, func() -> bool: return false)
	await snap(w, "rest", 0.45)
	await snap(w, "back", 2.6)
	await snap(w, "close", 0.35, 3.8, 0.4, 2.5)
	await snap(w, "far", 0.1, 14.0, 1.6)
	await until(500, func() -> bool: return w._state == "windup" and w._timer < 0.12)
	await snap(w, "windup", 0.5, 8.5, 1.0, 2.3)
	await until(60, func() -> bool: return w._state == "slam" and w._timer < 0.05)
	await snap(w, "slam", 0.8)
	await until(60, func() -> bool: return w._state == "recover" and w._timer < 1.5)
	await snap(w, "open", 0.4, 7.0, 0.9, 1.5)
	w.on_flare(w.global_position + Vector3(0, 1.8, 0))
	await until(50, func() -> bool: return false)
	await snap(w, "burning", 0.4, 7.0, 0.9, 1.5)
	for k in 2:
		w.burning = 4.0
		while w.hp > (6 if k == 0 else 1):
			w._hurt = 0.0
			w.burning = 4.0
			w._burn_hits = 0
			w._state = "recover"
			w._timer = 1.0
			w.take_hit(ember, 1)
			await until(4, func() -> bool: return false)
		w.burning = 0.0
		await until(30, func() -> bool: return false)
		await snap(w, "roar" if k == 0 else "rags", 0.4, 7.0, 0.9, 1.9)
		await until(400, func() -> bool: return w._state == "windup" and w._timer < 0.12)
		await snap(w, "windup_hurt" if k == 0 else "windup_last", 0.5, 8.5, 1.0, 2.3)
	w._hurt = 0.0
	w.burning = 3.0
	w._state = "recover"
	w._timer = 3.0
	await until(20, func() -> bool: return false)
	var body: StillwaterBody = w.body
	w._hurt = 0.0
	w.take_hit(ember, 1)
	var n := 0
	for k: Array in [["dying1", 16], ["dying2", 70], ["dying3", 130], ["dying4", 150], ["dying5", 185]]:
		while n < int(k[1]):
			n += 1
			await get_tree().physics_frame
			GameState.clear_all_messages()
		await snap(body, k[0], 0.5, 7.0, 1.0, 1.4)


func _striker() -> void:
	var f: Forge = await enter("forge", 2)
	put(Vector3(44.0, 0.2, -54.0))
	for i in 200:
		if is_instance_valid(f.striker):
			break
		GameState.clear_all_messages()
		await get_tree().physics_frame
	var w: ForgeStriker = f.striker as ForgeStriker
	ember._invuln = 9.0
	await until(4, func() -> bool: return false)
	await snap(w, "waiting", 0.35)
	await until(80, func() -> bool: return false)
	await snap(w, "rest", 0.45)
	await snap(w, "back", 3.5, 6.0)
	await snap(w, "close", 0.35, 3.8, 0.4, 2.4)
	await until(500, func() -> bool: return w._state == "windup" and w._timer < 0.12)
	await snap(w, "windup", 0.5, 7.5, 1.0, 2.2)
	await until(60, func() -> bool: return w._state == "slam" and w._timer < 0.05)
	await snap(w, "slam", 0.8, 7.0)
	await until(60, func() -> bool: return w._state == "recover" and w._timer < 1.4)
	await snap(w, "open", 0.4, 6.0, 0.9, 1.4)
	while w.hp > 2:
		w._hurt = 0.0
		w._state = "recover"
		w._timer = 1.0
		w.take_hit(ember, 1)
		await until(4, func() -> bool: return false)
	await until(400, func() -> bool: return w._state == "windup" and w._timer < 0.12)
	await snap(w, "windup_last", 0.5, 7.5, 1.0, 2.2)
	var body: StrikerBody = w.body
	w._hurt = 0.0
	w._state = "recover"
	w.hp = 1
	w.take_hit(ember, 1)
	var n := 0
	for k: Array in [["dying1", 20], ["dying2", 90], ["dying3", 200]]:
		while n < int(k[1]):
			n += 1
			await get_tree().physics_frame
			GameState.clear_all_messages()
		await snap(body, k[0], 0.5, 6.5, 1.0, 1.3)


func _lastfire() -> void:
	var f: Forge = await enter("forge", 2)
	var b: ForgeBoss = f.boss
	var at: Vector3 = b.global_position + Vector3(0, 0.1, 8.0)
	put(at + Vector3(0, 0, 1.4))
	b.global_position = b.global_position
	await frames(10)
	await snap(b, "asleep", 0.25, 8.0, 1.0, 1.2)
	b.wake()
	f.boss_state = 1
	var hold := func(cond: Callable, n: int) -> void:
		for i in n:
			if cond.call():
				break
			await get_tree().physics_frame
			ember._invuln = 9.0
			ember._ash = 0.0
			GameState.heal_full()
			GameState.clear_all_messages()
	await hold.call(func() -> bool: return b._t > 9999.0, 40)
	await snap(b, "waking", 0.25, 8.0, 1.0, 1.6)
	await hold.call(func() -> bool: return b.state == "idle" and b._gob > 0.5 and b._gob < 0.8, 300)
	await snap(b, "rest", 0.3, 8.0, 1.0, 1.8)
	await snap(b, "inside", 0.25, 2.75, 0.2, 2.1)
	await hold.call(func() -> bool: return b.state == "idle" and b._gob < 0.06, 300)
	await snap(b, "spit", 0.3, 7.0, 0.8, 1.9)
	await hold.call(func() -> bool: return b.state == "inhale" and b._timer < 0.3, 900)
	await snap(b, "inhale", 0.3, 8.0, 1.0, 1.9)
	await hold.call(func() -> bool: return b.state == "flood" and b._timer < 0.6, 300)
	await snap(b, "flood", 0.3, 8.5, 1.2, 2.1)
	await hold.call(func() -> bool: return b.state == "spent" and b._timer < 4.0, 300)
	await snap(b, "spent", 0.3, 7.0, 1.0, 1.0)
	await snap(b, "spent_inside", 0.3, 2.75, 0.6, 1.1)
	b.hp = 3
	await hold.call(func() -> bool: return b.state == "idle" and b._gob > 0.4 and b._gob < 0.8, 900)
	await snap(b, "rest_last", 0.3, 8.0, 1.0, 1.8)
	b.state = "spent"
	b._timer = 5.0
	put(b.global_position + Vector3(0, 0.1, 1.6))
	b._hurt = 0.0
	b.hp = 1
	var body: LastFireBody = b.body
	b.take_hit(ember, 1)
	put(at)
	var n := 0
	for k: Array in [["dying1", 14], ["dying2", 75], ["dying3", 150], ["dying4", 215]]:
		while n < int(k[1]):
			n += 1
			await get_tree().physics_frame
			GameState.clear_all_messages()
		await snap(body, k[0], 0.3, 7.0, 1.0, 1.5)


func _brute() -> void:
	var s: Sanctum = await enter("sanctum", 0)
	put(Vector3(20.0, 0.2, -52.0))
	for i in 90:
		if is_instance_valid(s._brute):
			break
		await get_tree().physics_frame
	var b: Cinderling = s._brute
	await until(20, func() -> bool: return false)
	await snap(b, "rest", 0.4, 5.0, 0.8, 0.9)
	await snap(b, "back", 2.6, 5.0, 1.0, 0.9)
	await until(400, func() -> bool: return b.is_on_floor() and b._hop < 0.05)
	await snap(b, "crouch", 0.4, 5.0, 0.8, 0.9)
	await until(400, func() -> bool: return not b.is_on_floor() and b.velocity.y > 2.0)
	await snap(b, "leap", 0.6, 5.0, 0.6, 0.9)
	await until(400, func() -> bool: return not b.is_on_floor() and b.velocity.y < -3.0)
	await snap(b, "coming_down", 0.5, 5.0, 0.6, 0.9)
	await until(30, func() -> bool: return false)
	while b.hp > 1:
		b._hurt = 0.0
		b.take_hit(ember, 1)
		await until(12, func() -> bool: return false)
	await until(60, func() -> bool: return b.is_on_floor() and b._hop > 0.5)
	await snap(b, "last", 0.4, 5.0, 0.8, 0.9)
	b._hurt = 0.0
	var at: Vector3 = b.global_position
	b.take_hit(ember, 1)
	var mark := Node3D.new()
	add_child(mark)
	mark.global_position = at
	var n := 0
	for k: Array in [["dying1", 14], ["dying2", 40], ["dying3", 78]]:
		while n < int(k[1]):
			n += 1
			await get_tree().physics_frame
			GameState.clear_all_messages()
		await snap(mark, k[0], 0.6, 5.5, 1.0, 0.8)


func _captain() -> void:
	Chapters.begin(4)
	GameState.flags["dng_keep"] = {"great_door": true}
	var k: BurntKeep = await enter_with("keep", {"great_door": true})
	put(Vector3(0, 0.1, -49.6))
	await until(110, func() -> bool: return false)
	var b: BurntKeepCaptain = k.boss
	put(Vector3(3.6, 0.1, -53.4))
	await until(60, func() -> bool: return false)
	var shut := func(names: Array, n: int, left: float) -> void:
		await until(n, func() -> bool: return b.state in names and b._timer < left)
	await snap(b, "rest", 0.45, 6.5, 0.9, 1.7)
	await snap(b, "back", 2.6, 6.5, 0.9, 1.7)
	await snap(b, "close", 0.3, 3.0, 0.3, 2.3)
	await snap(b, "far", 0.1, 14.0, 1.6)
	await shut.call(["stamp"], 700, 0.3)
	await snap(b, "stamp", 0.5, 7.0, 1.0, 1.8)
	put(b.global_position + b.global_basis.z * 2.2 + Vector3(0, 0.1, 0))
	await shut.call(["sweep_up"], 700, 0.15)
	await snap(b, "sweep_up", 0.5, 7.0, 1.0, 1.8)
	await shut.call(["sweep"], 200, 0.35)
	await snap(b, "sweep", 0.5, 7.0, 1.0, 1.8)
	b.state = "walk"
	b.global_position = Vector3(b.home.x, b.global_position.y, b.home.z)
	b.stones()
	await until(30, func() -> bool: return false)
	await snap(b, "down", 0.4, 6.0, 0.9, 1.7)
	b.stage = 2
	b.hp = 12
	b.state = "hunt"
	b._timer = 1.0
	put(b.global_position + Vector3(0, 0.1, 7.0))
	await shut.call(["thrust_up", "rush_up"], 900, 0.12)
	await snap(b, "tell", 0.5, 7.0, 1.0, 1.8)
	await shut.call(["thrust", "rush"], 200, 0.4)
	await snap(b, "blow", 0.8, 7.0, 1.0, 1.8)
	b.hp = 1
	b.stage = 3
	b._dealt = 0
	b._hurt = 0.0
	b.state = "lost"
	b._timer = 3.0
	await until(20, func() -> bool: return false)
	b._hurt = 0.0
	b.take_hit(ember, 1)
	await until(100, func() -> bool: return false)
	await snap(b, "dying1", 0.4, 6.0, 0.8, 1.3)
	b.relieve()
	await until(110, func() -> bool: return false)
	await snap(b, "dying2", 0.4, 6.0, 0.8, 1.6)
	await until(140, func() -> bool: return false)
	await snap(b, "dying3", 0.4, 6.0, 0.8, 1.6)


func enter_with(area: String, rec: Dictionary) -> Node3D:
	var key := "dng_" + area
	GameState.flags[key] = rec
	GameState.max_hearts = 40
	GameState.heal_full()
	await main.goto(area, true)
	await frames(20)
	GameState.clear_all_messages()
	main.hud.visible = false
	cam.make_current()
	return main.area


func _king() -> void:
	Chapters.begin(7)
	var h: TheHollow = await enter_with("thehollow", {})
	h.king_state = 2
	put(TheHollow.BOTTOM + Vector3(0, 0.1, 6.0))
	await frames(10)
	var w: HollowKing = h.king
	w.begin(1)
	w.set_physics_process(false)
	for e: Array in [["seat", 1], ["stand", 1], ["sweep_up", 1], ["sweep", 1], ["slam_up", 1], ["slam", 1], ["baked", 1], ["hover", 2], ["drop", 2], ["fallen", 2], ["reach_up", 3], ["grab", 3], ["hold", 3], ["want", 4], ["snuff", 4], ["still", 4]]:
		w.body.pose(e[0])
		w.body.param("crust", 1.0 if e[0] == "baked" else 0.0)
		w.body.param("warm", 0.8 if int(e[1]) == 4 else 0.0)
		for i in 60:
			w.body.tick(0.1)
		await frames(50)
		await snap(w, e[0], 0.45, 8.0, 0.8, 2.2)
	w.body.pose("stand")
	for i in 60:
		w.body.tick(0.1)
	await snap(w, "back", 2.6, 8.0, 0.8, 2.2)
	await snap(w, "close", 0.3, 3.6, 0.2, 3.0)
	await snap(w, "robe", 0.3, 3.2, 0.3, 1.3)
	await snap(w, "far", 0.1, 15.0, 1.6)
	for v: float in [0.75, 0.45, 0.2]:
		w.body.param("hold", v)
		await frames(20)
		await snap(w, "dying%d" % (1 if v > 0.7 else 2 if v > 0.4 else 3), 0.45, 7.0, 0.8, 2.0)


func _wick() -> void:
	Chapters.begin(6)
	var u: UnderStair = await enter_with("understair", {})
	var w: UnderStairChandler = u.chandler
	put(w.arena + Vector3(0, 0.1, 6.0))
	w.reset()
	await frames(20)
	await snap(w, "waiting", 0.4, 7.0, 0.9, 1.7)
	for e: Array in [["walk", 0.6, 1], ["raise", 0.8, 1], ["sweep", 0.3, 1], ["stuck", 0.4, 1], ["shed", 0.4, 1], ["tend", 1.0, 1], ["gutter", 1.2, 2], ["clutch", 1.0, 3], ["open", 0.9, 3], ["sleep", 3.9, 3]]:
		w.stage = e[2]
		w._stub.visible = w.stage == 3
		w._pole.visible = w.stage != 3
		w.wicks = 6 if e[0] != "stuck" else 3
		w.global_position = w.arena
		w.rotation.y = 0.0
		w.velocity = Vector3.ZERO
		w.go(e[0])
		put(w.arena + Vector3(0, 0.1, 9.0))
		for i in int(float(e[1]) * 60.0):
			await get_tree().physics_frame
			ember._invuln = 9.0
			GameState.clear_all_messages()
		await snap(w, e[0], 0.45, 7.0, 0.8, 1.7)
		if e[0] == "walk":
			await snap(w, "back", 2.7, 7.0, 1.2, 1.7)
			await snap(w, "close", 0.3, 3.0, 0.2, 2.7)
			await snap(w, "far", 0.1, 14.0, 1.6)


func _broodless() -> void:
	Chapters.begin(4)
	var h: Heartwood = await enter_with("heartwood", {})
	var b: HeartwoodBroodless = h.boss
	put(b.home + Vector3(0, 0.1, 10.0))
	await frames(20)
	await snap(b, "asleep", 0.5, 11.0, 1.4, 2.2)
	b.wake()
	await until(60, func() -> bool: return false)
	await snap(b, "rest", 0.5, 11.0, 1.4, 2.2)
	await snap(b, "back", 2.6, 11.0, 2.0, 2.2)
	await snap(b, "close", 0.35, 6.0, 0.4, 3.4)
	await snap(b, "far", 0.1, 18.0, 2.0)
	var seen: Array = []
	for stage: int in [1, 2, 3]:
		b.stage = stage
		for i in 900:
			await get_tree().physics_frame
			ember._invuln = 9.0
			GameState.clear_all_messages()
			if not seen.has(b.state) and b.state != "idle" and seen.size() < 9 and i % 25 == 24:
				seen.append(b.state)
				await snap(b, b.state, 0.5, 11.0, 1.4, 2.2)


func _hush() -> void:
	Chapters.begin(5)
	var a: Aerie = await enter_with("aerie", {})
	var b: AerieHush = a.boss
	put(b.home + Vector3(0, 0.1, 11.0))
	await frames(20)
	await snap(b, "asleep", 0.5, 11.0, 1.6, 1.8)
	b.wake()
	var seen: Array = []
	for stage: int in [1, 2, 3]:
		b.stage = stage
		for i in 900:
			await get_tree().physics_frame
			ember._invuln = 9.0
			GameState.clear_all_messages()
			if not seen.has(b.state) and seen.size() < 9 and i % 25 == 24:
				seen.append(b.state)
				await snap(b, b.state, 0.5, 11.0, 1.4, 1.9)
				if b.state == "drowse":
					await snap(b, "back", 2.6, 11.0, 2.0, 1.9)
					await snap(b, "close", 0.3, 6.5, 0.4, 2.4)
					await snap(b, "far", 0.1, 18.0, 2.0)
