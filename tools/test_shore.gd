extends Node
## The Far Shore and its sea cave, with real inputs.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_shore.tscn -- play [parts]
## Parts (independent, may run side by side): see `parts` in _ready.
## "peek [cave] [hour=21] [flags=a,b] eye=x,y,z,tx,ty,tz ..." (with a window: drop --headless, add --disable-vsync) takes
## pictures into res://screens/shore_<name>.png ("name=..." before an eye names it); "fps" needs a window too.

const L := preload("res://scripts/world/shore_land.gd")

var fails := 0
var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var f: FarShore
var cave: Dungeon
var went: Array[String] = []             # areas asked for that main does not know yet


func check(name_: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name_ + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func _frames(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


## Hears main's "goto" too, so that asking for an area main has not been taught can be seen.
func goto(target: String) -> void:
	went.append(target)


func _release() -> void:
	for a: String in ["move_forward", "move_back", "move_left", "move_right", "jump", "block", "interact", "attack"]:
		Input.action_release(a)


## Puts an area in place the way main.goto would.
func _enter(area: String, prev: String = "") -> void:
	_release()
	while main._busy:
		await get_tree().process_frame
	main.area = null
	for c in main.get_children():
		if c is Outdoor or c is Dungeon or c is Interior:
			main.remove_child(c)
			c.free()
	var a: Node3D
	if area == "shore":
		f = FarShore.new()
		a = f
	else:
		cave = load("res://scripts/world/shore_cave.gd").new()
		a = cave
	a.name = "Area"
	main.area = a
	main.area_name = area
	main.add_child(a)
	var s: Array = a.spawn_for(prev)
	ember.global_position = s[0]
	ember.rotation.y = s[1]
	ember.velocity = Vector3.ZERO
	ember.frozen = false
	rig.global_position = ember.global_position + Vector3(0, 1.35, 0)
	rig.yaw = float(s[1]) + PI
	main._apply_mood(a.mood)
	if a.mood != "dungeon":
		main._apply_time()
	GameState.area = area
	await _frames(12)


func _fresh() -> void:
	for k: String in GameState.flags.keys():
		if k.begins_with("sh_") or k.begins_with("cache_sh") or k.begins_with("seacave") or k == "dng_seacave" or k.begins_with("freed_sh"):
			GameState.flags.erase(k)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true}
	GameState.max_hearts = 5
	GameState.heal_full()
	FarShore.boat_at = Vector2.INF


func _quiet() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	await _frames(2)


func _put(p: Vector3, yaw: float = INF) -> void:
	_release()
	GameState.clear_all_messages()
	ember._stop_swimming()
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	ember.breath = EmberPlayer.BREATH
	if yaw != INF:
		ember.rotation.y = yaw
		rig.yaw = yaw + PI
	await _frames(20)


func _flat(at: Vector3) -> float:
	return Vector2(at.x - ember.global_position.x, at.z - ember.global_position.z).length()


func _aim(at: Vector3) -> void:
	var d: Vector3 = at - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)


func _toward(at: Vector3, k: int = 600, near: float = 0.7) -> float:
	Input.action_press("move_forward")
	for i in k:
		_aim(at)
		await get_tree().physics_frame
		if _flat(at) < near:
			break
	Input.action_release("move_forward")
	return _flat(at)


## Swims to a depth (feet) while going toward a point.
func _swim(at: Vector3, k: int = 900, near: float = 0.8) -> float:
	Input.action_press("move_forward")
	for i in k:
		_aim(at)
		var dy: float = at.y - ember.global_position.y
		if dy < -0.25:
			Input.action_press("block")
			Input.action_release("jump")
		elif dy > 0.25 and ember.under:
			Input.action_press("jump")
			Input.action_release("block")
		else:
			Input.action_release("jump")
			Input.action_release("block")
		if _flat(at) < near * 0.6:
			Input.action_release("move_forward")
		else:
			Input.action_press("move_forward")
		await get_tree().physics_frame
		if ember.global_position.distance_to(at) < near:
			break
	_release()
	return ember.global_position.distance_to(at)


var spare := 0.0                         # breath left on coming up, the last time


func _up(k: int = 700) -> void:
	Input.action_press("jump")
	for i in k:
		spare = ember.breath
		await get_tree().physics_frame
		if not ember.under:
			break
	Input.action_release("jump")
	await _frames(20)


func _press(a: String, hold: int = 3) -> void:
	Input.action_press(a)
	await _frames(hold)
	Input.action_release(a)
	await _frames(3)


func _use(want: String) -> bool:
	await _frames(20)
	if not GameState.prompt_text.contains(want):
		print("     wanted '%s', offered '%s' at %s" % [want, GameState.prompt_text, ember.global_position])
		return false
	await _press("interact")
	return true


func _read() -> String:
	var all := ""
	for i in 60:
		if GameState.message_text == "":
			break
		all += GameState.message_text + "\n"
		GameState.clear_message()
		await _frames(1)
	await _frames(16)
	return all


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	add_to_group("main")
	await _frames(40)
	ember = main.player
	rig = main.rig
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	WorldLife.weather = "clear"
	WorldLife.weather_left = 9999.0
	_fresh()
	await _frames(5)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("peek"):
		await _peek(args)
	elif args.has("shots"):
		await _shots(args)
	else:
		var parts: Dictionary = {"link": _link, "build": _build, "ferry": _ferry, "folk": _folk, "boat": _boat, "marks": _marks, "head": _head, "street": _street, "gate": _gate, "errands": _errands, "climb": _climb, "later": _later, "edge": _edge, "after": _after,
			"cave1": _cave1, "cave2": _cave2, "cave3": _cave3, "boss": _boss, "kept": _kept, "foes": _foes, "fps": _fps}
		var asked: Array = Array(args).filter(func(x: String) -> bool: return parts.has(x))
		for part: String in (parts.keys().filter(func(x: String) -> bool: return x != "fps") if asked.is_empty() else asked):
			_fresh()
			await (parts[part] as Callable).call()
		print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


func _peek(args: PackedStringArray) -> void:
	var eyes: Array = []
	var name_ := "peek"
	var area := "shore"
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true}
	for a in args:
		if a == "cave":
			area = "seacave"
		elif a.begins_with("name="):
			name_ = a.substr(5)
		elif a.begins_with("eye="):
			eyes.append([name_, a.substr(4).split_floats(",")])
			name_ = "peek"
		elif a.begins_with("hour="):
			GameState.set_time(float(a.substr(5)))
		elif a.begins_with("flags="):
			for fl in a.substr(6).split(","):
				GameState.flags[fl] = true
	await _enter(area)
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 900.0
	add_child(cam)
	for n in eyes.size():
		var e: PackedFloat64Array = eyes[n][1]
		var at := Vector3(e[0], e[1], e[2])
		ember.frozen = true
		ember.visible = false
		cam.look_at_from_position(at, Vector3(e[3], e[4], e[5]))
		cam.make_current()
		for i in 30:
			ember.global_position = at
			ember.velocity = Vector3.ZERO
			GameState.clear_all_messages()
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screens/shore_%s%s.png" % [eyes[n][0], "" if eyes[n][0] != "peek" else str(n)])
	print("peeked: %d" % eyes.size())


func _build() -> void:
	var t: int = Time.get_ticks_msec()
	var w := FarShore.new()
	print("     shore built in %d ms, %d children" % [Time.get_ticks_msec() - t, w.get_child_count()])
	w.free()
	t = Time.get_ticks_msec()
	await _enter("shore", "field")
	print("     second time %d ms" % (Time.get_ticks_msec() - t))


func _fps() -> void:
	await _enter("shore")
	for e: Array in [["jetty", Vector3(0, 1.4, -100), 0.05], ["boards", Vector3(0, 1.4, -74), 0.0], ["head", f.sites.head + Vector3(0, 0.4, 0), -0.2], ["open water", Vector3(0, 0, 60), 0.0]]:
		await _put(e[1])
		rig.pitch = e[2]
		var t: int = Time.get_ticks_usec()
		for i in 240:
			rig.yaw += TAU / 240.0
			await get_tree().process_frame
		print("     %-12s %.0f frames a second, turning a full circle; %d draw calls" % [e[0], 240e6 / (Time.get_ticks_usec() - t), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


# ---------------------------------------------------------------- the way here, and the people

func _ferry() -> void:
	main.area = null
	for old in main.get_children():
		if old is Outdoor or old is Dungeon:
			main.remove_child(old)
			old.free()
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true}
	await main.goto("field", true)
	await _frames(10)
	GameState.clear_all_messages()
	var fi: Field = main.area
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true}
	var fe: ShoreFerry = null
	for n in fi.find_children("*", "", true, false):
		if n is ShoreFerry:
			fe = n
	if fe == null:
		fe = ShoreFerry.new()
		fi.add_child(fe)
	await _frames(5)
	check("no ferry before she has the wand", not fe._here)
	GameState.give_item("wand")
	await _frames(3)
	check("with the wand, there it is", fe._here)
	print("     bed under the boat: ", [-3, -1, 1, 3].map(func(dz: float) -> String: return "%.2f" % fi.height_at(fe.position.x, fe.position.z + dz)), " dock ", [357.0, 360.0, 363.0, 365.0].map(func(z: float) -> String: return "%.2f" % fi.height_at(0, z)))
	for dz: float in [-2.6, 0.0, 2.6]:
		check("it is afloat at %.1f" % dz, fi.height_at(fe.position.x, fe.position.z + dz) < FieldLand.WATER_Y - 0.25, "%.2f" % fi.height_at(fe.position.x, fe.position.z + dz))
	await _put(Vector3(0, 1.2, 355.0))
	await _toward(Vector3(0.9, 0, 363.0), 300, 0.4)
	check("she walks down the dock to it, dry", not ember.swimming, "%s" % ember.global_position)
	check("Moll can be spoken to", await _use("Talk to the woman"))
	var said: String = await _read()
	check("...and has a reason of her own", said.contains("RIGHT") and said.contains("Tuesday"))
	went.clear()
	check("then she can be asked", await _use("Sit on the right"))
	await _frames(5)
	check("and it goes to the shore", went.has("shore"))
	while main._busy:
		await get_tree().process_frame
	await main.goto("field", true)
	var l: Array = ShoreFerry.landing(main.area)
	await _put(l[0])
	await _frames(20)
	check("coming back she stands on the dock", ember.is_on_floor() and not ember.swimming, "%s" % ember.global_position)


func _folk() -> void:
	await _enter("shore", "field")
	check("she arrives on the jetty", ember.is_on_floor() and not ember.swimming and ember.global_position.y > 1.0, "%s" % ember.global_position)
	var under: Array[String] = []
	for hour: float in [2.0, 10.0, 16.0, 20.5]:
		GameState.set_time(hour)
		await _enter("shore", "field")
		await _frames(30)
		for w: String in f.village.souls:
			var v: Villager = f.village.souls[w]["v"]
			var space := f.get_world_3d().direct_space_state
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(v.global_position + Vector3(0, 1.6, 0), v.global_position - Vector3(0, 1, 0), 1, [v.get_rid()]))
			if hit.is_empty() or absf((hit["position"] as Vector3).y - v.global_position.y) > 0.12:
				under.append("%s at %.1f: %s" % [w, hour, "nothing" if hit.is_empty() else "%.2f" % ((hit["position"] as Vector3).y - v.global_position.y)])
			var q := PhysicsShapeQueryParameters3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = 0.25
			cap.height = 1.0
			q.shape = cap
			q.transform = Transform3D(Basis.IDENTITY, v.global_position + Vector3(0, 0.75, 0))
			q.exclude = [v.get_rid()]
			for h: Dictionary in space.intersect_shape(q, 4):
				if h["collider"] is StaticBody3D and not h["collider"] is Villager:
					under.append("%s at %.1f stands in something at %s" % [w, hour, v.global_position])
	check("everybody stands on the boards and in nothing, at four hours of the day", under.is_empty(), str(under))
	GameState.set_time(18.3)
	await _enter("shore", "field")
	GameState.set_time(20.1)
	ember.global_position = f.village.at("slip") + Vector3(0, 0.3, 0)
	Engine.time_scale = 4.0
	await _frames(900)
	Engine.time_scale = 1.0
	var late: Array[String] = []
	for w2: String in f.village.souls:
		var d: Dictionary = f.village.souls[w2]
		var e: Array = f.village._due(d["hours"])
		var gap: float = (d["v"] as Villager).position.distance_to(f.village.at(e[1], e[2], e[3]))
		if gap > (3.6 if d["run"] else 1.2):
			late.append("%s %.1f" % [w2, gap])
	check("at dusk they all get to where they are going", late.is_empty(), str(late))
	GameState.set_time(10.0)
	await _enter("shore", "field")
	for who: String in ["Ishbel", "Corm", "Merrin", "Dob", "Hessie", "Moll"]:
		var v2: Villager = f.village.souls[who]["v"]
		await _put(v2.global_position + (Vector3(1.4, 0.1, 0.3) if who == "Moll" else Vector3(sin(v2.rotation.y), 0.1, cos(v2.rotation.y)) * 1.3))
		if who == "Merrin":
			await _use("Merrin sells")
			await _frames(3)
			check("Merrin sells one red sail", ShopMenu.is_open() and ShopMenu.current.item_ids() == ["sail", "flask", "leave"] and ShopMenu.current.said.contains("What can I get you"))
			if ShopMenu.is_open():
				ShopMenu.current.leave()
			await _frames(60)
			continue
		await _use("Talk")
		var said: String = await _read()
		check("%s has something to say" % who, said.contains(who) or said.length() > 30, said.left(60).replace("\n", " "))
	check("Ishbel has told the story", GameState.flag("sh_met"))
	# the book
	var book := Vector3.INF
	for it in get_tree().get_nodes_in_group("interactable"):
		if (it as Interactable).prompt.begins_with("Read the book"):
			book = (it as Node3D).global_position
	var c: Vector2 = ShoreVillage.DECKS["ferry"][0]
	await _put(Vector3(c.x, 1.4, c.y))
	await _toward(book, 300, 0.9)
	check("the book hangs in reach", await _use("Read the book"))
	var t: String = await _read()
	check("three pages, and Eben's last line", t.contains("UNDER THE SMOKE") and t.contains("gannets") and t.contains("Blue door") and t.contains("I TOOK HIM OVER") and GameState.flag("sh_book"))
	# shop, hammock, lanterns
	GameState.sunstones = 59
	for tries in 2:
		await _put(f.village.at("shop", 2.0, 2.4) + Vector3(0, 0.2, 0))
		await _toward(f.village.at("shop", 2.7, 1.0), 60, 1.1)
		await _use("Merrin sells")
		await _frames(2)
		if ShopMenu.is_open():
			ShopMenu.current.buy()
			ShopMenu.current.leave()
		await _frames(60)
	check("59 sunstones do not buy it", not GameState.flag("sh_sail") and GameState.sunstones == 59)
	GameState.sunstones = 60
	await _use("Merrin sells")
	await _frames(2)
	if ShopMenu.is_open():
		ShopMenu.current.buy()
	await _frames(60)
	await _read()
	check("60 do", GameState.flag("sh_sail") and GameState.sunstones == 0)
	GameState.hearts = 1
	await _put(f.village.hammock + Vector3(0.6, 0.2, 1.4))
	await _use("hammock")
	await _read()
	check("the hammock: rested, and evening", GameState.hearts == GameState.max_hearts and GameState.is_night(), "%.1f" % GameState.time_of_day)
	await _put(f.village.at("steps", 0, 0.6) + Vector3(0, 0.2, 0))
	await _use("Look at the water")
	check("a lantern can be set on the water", (await _read()).contains("eleven") and f.set_lantern)
	went.clear()
	GameState.set_time(10.0)
	await _put(f.village.at("jetty", -2.0, 0.4) + Vector3(0, 0.2, 0))
	await _toward(f.village.at("jetty", -2.7, -0.4), 60, 0.4)
	await _use("Cross back")
	check("and Moll takes her home", went.has("field"))


# ---------------------------------------------------------------- the boat

## Steers the boat to a point with the stick.
func _sail(at: Vector3, k: int = 1500, near: float = 3.0) -> float:
	Input.action_press("move_forward")
	var left := 1e9
	for i in k:
		if not is_instance_valid(f):
			break
		var d: Vector3 = at - f.boat.global_position
		rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		left = Vector2(d.x, d.z).length()
		if left < near:
			break
	Input.action_release("move_forward")
	return left


func _boat() -> void:
	await _enter("shore", "field")
	await _quiet()
	var b: ShoreBoat = f.boat
	b.position = Vector3(ShoreBoat.home().x, 0, ShoreBoat.home().y)
	b.heading = 2.2
	await _frames(3)
	check("she lies afloat at the slip", b._floats(Vector2(b.position.x, b.position.z), b.heading), "%s" % b.position)
	await _put(f.village.at("slip", 0.6, 0.6) + Vector3(0, 0.2, 0))
	await _toward(b.global_position, 80, 2.6)
	check("she can be stepped into from the slip", await _use("Step into the boat"))
	await _frames(50)
	check("Ember is aboard", b.rider == ember and ember.is_mounted())
	await _frames(20)
	check("standing still she stays put", b.speed < 0.1 and ember.global_position.distance_to(b.global_position) < 2.0)
	var from: Vector3 = b.global_position
	var t0: int = 0
	Input.action_press("move_forward")
	rig.yaw = PI * 0.5 + PI + 0.9
	for i in 300:
		await get_tree().physics_frame
		t0 += 1
		if b.global_position.distance_to(from) > 25.0:
			break
	_release()
	check("she gets away smartly", t0 < 299, "25 m in %.1f s" % (t0 / 60.0))
	await _frames(240)
	check("and stops by herself when the stick is let go", b.speed < 0.1)
	await _press("jump")
	await _frames(60)
	check("a tap of jump in open water: over the side, swimming", b.rider == null and not ember.is_mounted() and ember.swimming, "%s" % ember.global_position)
	check("the camera is given back", absf(rig.distance - 5.0) < 0.01 and absf(rig.camera.fov - 58.0) < 0.01)
	await _frames(60)
	await _swim(Vector3(b.global_position.x, ember.global_position.y, b.global_position.z), 300, 2.4)
	check("she can climb back in from the water", await _use("Climb into the boat"))
	await _frames(50)
	check("and is aboard again", b.rider == ember)
	# round everything, always moving: never wedged, never aground, never under the village
	var short: Array[String] = []
	for q: Array in [["lamp", Vector3(66, 0, -44)], ["between", Vector3(62, 0, -10)], ["east of the Sisters", Vector3(108, 0, 24)], ["south of the bar", Vector3(104, 0, 66)], ["the channel", Vector3(50, 0, 64)], ["anchor", Vector3(-5.4, 0, 62)], ["the Throat", Vector3(10, 0, 76)], ["wreck", Vector3(-28, 0, 80)], ["Tongs", Vector3(-72, 0, 66)], ["gannet landing", Vector3(-49, 0, 21)], ["church", Vector3(-4, 0, 6)], ["steps", Vector3(-5, 0, -38)]]:
		var left: float = await _sail(q[1])
		if left > 3.2:
			short.append("%s %.0f m short at %s" % [q[0], left, b.global_position])
	check("she sails round the whole shore by the stick alone", short.is_empty(), str(short))
	# into the shallows and the piles, on purpose
	var bad: Array[String] = []
	for q2: Array in [["the Boards", Vector3(0, 0, -76)], ["the Holm", Vector3(-36, 0, -92)], ["Halfpenny", Vector3(34, 0, -22)], ["Big Sister", Vector3(44, 0, 16)], ["the Long Bar", Vector3(67, 0, 31)], ["Gannet Head", Vector3(-88, 0, 6)], ["reeds", Vector3(-74, 0, -80)], ["the church", Vector3(1.5, 0, 18)]]:
		await _sail(q2[1], 900, 1.0)
		var at := b.global_position
		if f.height_at(at.x, at.z) > f.tide - 0.3 or at.y > 0.4 or at.y < -0.4:
			bad.append("%s: %s over %.2f" % [q2[0], at, f.height_at(at.x, at.z)])
		await _press("jump")
		await _frames(60)
		if b.rider != null:
			bad.append("%s: could not step out" % q2[0])
		var up: bool = ember.swimming or ember.is_on_floor()
		if not up:
			bad.append("%s: left hanging at %s" % [q2[0], ember.global_position])
		b.board(ember)
		await _frames(45)
		var here: Vector3 = b.global_position
		await _sail(Vector3(14, 0, -24), 1500, 4.0)
		if b.global_position.distance_to(here) < 3.0:
			bad.append("%s: could not get off again" % q2[0])
	check("run at eight shores she stops afloat, lets her out, and gets off again", bad.is_empty(), str(bad))
	# out to sea
	b.global_position = Vector3(108, 0, 0)
	ember.global_position = b.global_position
	var far := 0.0
	Input.action_press("move_forward")
	for i2 in 1600:
		rig.yaw = -PI * 0.5
		await get_tree().physics_frame
		far = maxf(far, Vector2(b.global_position.x, b.global_position.z).length())
	_release()
	check("the open water turns her back", far < 136.0, "%.0f m out" % far)
	# to a jetty and out on to it
	b.global_position = Vector3(62, 0, -30)
	ember.global_position = b.global_position
	await _frames(3)
	await _sail(Vector3(68.6, 0, -47.6), 1500, 4.0)
	await _frames(120)
	await _press("jump")
	await _frames(60)
	check("at Lamp Rock's jetty she steps out on to dry boards or sand", not ember.swimming and ember.is_on_floor() and ember.global_position.y > 0.2, "%s" % ember.global_position)
	# whistled for from every jetty
	var deaf: Array[String] = []
	for w: Array in ShoreTale.WHISTLES:
		b.global_position = Vector3(14, 0, -24)
		var q3: Vector2 = w[1]
		await _put(Vector3(q3.x, 1.4, q3.y) + Vector3(0.7, 0.2, 0.7))
		if not ember.is_on_floor():
			await _frames(30)
		b.come(Vector3(q3.x, 0, q3.y))
		await _frames(900)
		var gap: float = Vector2(b.global_position.x - q3.x, b.global_position.z - q3.y).length()
		if gap > 7.5 or not b._floats(Vector2(b.global_position.x, b.global_position.z), b.heading):
			deaf.append("%s %.1f m" % [w[0], gap])
	check("she comes to every jetty that whistles, and floats there", deaf.is_empty(), str(deaf))
	await _put(f.ground(L.HALFPENNY.x, L.HALFPENNY.y) + Vector3(0, 0.3, 0))
	b.global_position = Vector3(-20, 0, 70)
	await _press("whistle")
	await _frames(900)
	check("and to Ember's own whistle, on a bare sandbank", b.global_position.distance_to(ember.global_position) < 15.0, "%.1f m" % b.global_position.distance_to(ember.global_position))
	b.board(ember)
	await _frames(50)
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	check("struck aboard she keeps her seat", b.rider == ember)
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
	await _frames(20)
	check("the last blow puts her back on dry land, out of the boat", b.rider == null and not ember.is_mounted() and GameState.hearts == GameState.max_hearts)
	GameState.clear_all_messages()
	b.board(ember)
	await _frames(50)
	b.global_position = Vector3(104, 0, 66)
	ember.global_position = b.global_position
	b.heading = -PI * 0.5
	await _frames(10)
	var k := FoeSkimmer.new()
	k.position = Vector3(b.global_position.x, 0, b.global_position.z) + Vector3(sin(b.heading), 0, cos(b.heading)) * 12.0
	f.add_child(k)
	b.drive_override = Vector3(sin(b.heading), 0, cos(b.heading))
	var tipped := false
	for i3 in 160:
		await get_tree().physics_frame
		if is_instance_valid(k) and (k.state == "flipped" or k.hp < 3):
			tipped = true
	b.drive_override = null
	check("a skimmer run down goes over", tipped)
	# the area goes away with her in the boat
	await _enter("shore", "field")
	check("leaving the area from the boat lets go of her", not ember.is_mounted() and absf(rig.distance - 5.0) < 0.01)


# ---------------------------------------------------------------- the three anchors

func _marks() -> void:
	await _enter("shore", "field")
	await _quiet()
	GameState.flags["sh_book"] = true
	var a: Vector2 = L.ANCHOR1
	check("the first two marks line up over the anchor", f.tale._off(a, L.CHURCH, L.CHIMNEY) < 0.8 and f.tale._off(a, L.PINE, L.LAMP) < 0.8, "%.2f and %.2f degrees" % [f.tale._off(a, L.CHURCH, L.CHIMNEY), f.tale._off(a, L.PINE, L.LAMP)])
	f.boat.global_position = Vector3(3.0, 0, 40)
	f.boat.board(ember)
	await _frames(50)
	var heard: Dictionary = {}
	# down the first line until the second comes on
	Input.action_press("move_forward")
	for i in 700:
		var z: float = f.boat.global_position.z + 6.0
		var x: float = L.CHURCH.x + (L.CHURCH.x - L.CHIMNEY.x) / (L.CHURCH.y - L.CHIMNEY.y) * (z - L.CHURCH.y)
		var d := Vector3(x, 0, z) - f.boat.global_position
		rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		heard[GameState.toast_text] = true
		if GameState.toast_text.begins_with("Both"):
			break
	_release()
	check("sailing down the one line she is told of it, and of the crossing", heard.has("The fish is under the smoke") and GameState.toast_text.begins_with("Both"), str(heard.keys()))
	await _frames(100)
	await _press("jump")
	await _frames(60)
	check("stepped out within a dive of it", ember.swimming and Vector2(ember.global_position.x, ember.global_position.z).distance_to(a) < 9.0, "%.1f m" % Vector2(ember.global_position.x, ember.global_position.z).distance_to(a))
	var at: Vector3 = f.tale.anchors[0][3]
	await _swim(at + Vector3(1.6, 0.4, 0.4), 900, 1.1)
	check("the pin is in reach at the bottom", await _use("Pull the pin"), "%.1f m down" % -ember.global_position.y)
	check("one out", GameState.flag("sh_pin1") and ShoreTale.pins() == 1)
	await _read()
	await _up()
	check("down and up on one breath", spare > 4.0 and GameState.hearts == GameState.max_hearts, "%.1f s left" % spare)
	check("one chain is gone from the gate", not f.tale._gate_chains[0].visible or f.tale._gate_chains[0].position.y < 0.0)


func _head() -> void:
	await _enter("shore", "field")
	GameState.flags["sh_book"] = true
	var body: StaticBody3D = null
	for c in f.get_children():
		if c.has_meta("path"):
			body = c
	var line: PackedVector3Array = body.get_meta("path")
	await _put(Vector3(-52.0, 1.5, 17.0))
	await _toward(Vector3(-62.0, 0, 13.6), 300)
	var stopped := ""
	await _toward(body.position + line[0] + Vector3(2.4, 0, 2.0), 300)
	for i in range(1, line.size(), 2):
		var p: Vector3 = body.position + line[i]
		var o: Vector3 = Vector3(line[i].x, 0, line[i].z).normalized()
		var left: float = await _toward(p + o * (0.9 if i < line.size() - 6 else 0.0), 220, 0.8 if i > 12 else 0.4)
		if left > 1.0:
			stopped = "stopped %.1f short of step %d at %s" % [left, i, ember.global_position]
			break
	check("the path goes all the way up Gannet Head on foot", ember.global_position.y > 22.0, stopped if stopped != "" else "%s" % ember.global_position)
	# from the brink the arrow is in sight, and the glide it asks for is in reach
	await _put(f.sites.head + Vector3(7.0, 0.3, 6.0))
	var eye: Vector3 = ember.global_position + Vector3(2.0, 1.6, 2.0)
	var tip := Vector3(ShoreTale.ARROW.x, -3.0, ShoreTale.ARROW.y)
	var hit: Dictionary = f.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, tip, 1, [ember.get_rid()]))
	check("the white stones can be seen from the top", hit.is_empty() or (hit["position"] as Vector3).distance_to(tip) < 3.0, "%s" % (hit.get("position", "clear")))
	var to := Vector3(L.ANCHOR2.x, 0, L.ANCHOR2.y)
	Input.action_press("move_forward")
	_aim(to)
	await _frames(20)
	Input.action_press("jump")
	for i2 in 1300:
		if _flat(to) > 1.0:
			_aim(to)
		else:
			Input.action_release("move_forward")
		await get_tree().physics_frame
		if ember.swimming:
			break
	_release()
	check("one glide along the arrow comes down by the right patch", ember.swimming and _flat(to) < 9.0, "%.1f m off" % _flat(to))
	await _quiet()
	var at: Vector3 = f.tale.anchors[1][3]
	await _swim(at + Vector3(0.9, 0.4, 0.9), 700, 1.2)
	check("the second pin", await _use("Pull the pin") and GameState.flag("sh_pin2"))
	await _read()
	await _up()
	check("...on one breath", GameState.hearts == GameState.max_hearts and spare > 4.0, "%.1f s left" % spare)


func _street() -> void:
	await _enter("shore", "field")
	await _quiet()
	await _put(Vector3(0, 1.4, -47.6))
	await _toward(Vector3(0, 0, -40.0), 200)
	check("down the Lantern Steps and swimming", ember.swimming, "%s" % ember.global_position)
	# (swim on top, then dive by the church)
	await _toward(Vector3(-24, 0, 30), 1500, 1.5)
	var yaw: float = ShoreSites.HOUSES[2][1]
	var c := Vector3(L.HOME.x, f.sites.home_y, L.HOME.y)
	var front: Vector3 = c + Vector3(-1.3, 0.2, 4.4).rotated(Vector3.UP, yaw)
	await _toward(front, 600, 1.0)
	await _frames(100)
	await _swim(front, 600, 0.9)
	check("the blue door sticks", await _use("shoulder"))
	await _frames(70)
	check("it gives", GameState.flag("sh_door"))
	await _swim(c + Vector3(-1.3, 0.3, 1.0).rotated(Vector3.UP, yaw), 400, 0.7)
	await _swim(c + Vector3(-0.2, 0.3, 0.6).rotated(Vector3.UP, yaw), 300, 0.7)
	Input.action_press("jump")
	await _frames(160)
	_release()
	await _frames(100)
	check("there is air under the rafters", not ember.under and ember.swimming and ember.breath == EmberPlayer.BREATH, "at %s, water %.2f" % [ember.global_position, f.water_level(ember.global_position)])
	var at: Vector3 = f.tale.anchors[2][3]
	await _swim(at + Vector3(-1.3, 0.3, 0.6).rotated(Vector3.UP, yaw), 400, 0.8)
	check("the third pin, under his own table", await _use("Pull the pin") and GameState.flag("sh_pin3"))
	await _read()
	await _swim(c + Vector3(-1.3, 0.2, 1.2).rotated(Vector3.UP, yaw), 400, 0.7)
	await _swim(front, 500, 1.0)
	await _up()
	check("and out again to the daylight", not ember.under and ember.global_position.y > -2.0 and GameState.hearts == GameState.max_hearts, "%.1f s left" % spare)


func _gate() -> void:
	await _enter("shore", "field")
	await _quiet()
	GameState.flags["sh_book"] = true
	went.clear()
	await _put(Vector3(10, -1.2, 78))
	await _toward(Vector3(10, 0, 96), 500, 1.0)
	check("shut, the gate stops her", ember.global_position.z < 88.5 and went.is_empty(), "z %.1f" % ember.global_position.z)
	await _put(Vector3(10, -1.2, 78))
	await _frames(20)
	for i in 3:
		f.tale._pull(2 - i)
		await _read()
	check("three pins and it is open", GameState.flag("sh_open"))
	await _frames(240)
	await _toward(Vector3(10, 0, 96), 500, 1.0)
	check("swimming in leads to the sea cave", went.has("seacave"), "z %.1f" % ember.global_position.z)
	await _enter("shore", "seacave")
	check("coming out she stands on the landing", ember.is_on_floor() and not ember.swimming, "%s" % ember.global_position)
	went.clear()
	f.boat.global_position = Vector3(10, 0, 72)
	f.boat.board(ember)
	await _frames(50)
	await _sail(Vector3(10, 0, 98), 500, 1.0)
	check("and so does sailing in", went.has("seacave") and not ember.is_mounted())
	check("the boat is left outside", FarShore.boat_at.y < 80.0, "%s" % FarShore.boat_at)


# ---------------------------------------------------------------- errands and climbs

func _errands() -> void:
	await _enter("shore", "field")
	await _quiet()
	var shards: int = GameState.shards
	var hes: Villager = f.village.souls["Hessie"]["v"]
	await _put(hes.global_position + Vector3(0, 0.2, 1.3))
	await _use("Talk")
	check("Hessie throws a bottle", (await _read()).contains("bottle") and f.tale.bottle != null)
	f.boat.global_position = Vector3(20, 0, -96)
	f.boat.board(ember)
	await _frames(50)
	Input.action_press("move_forward")
	var lost := 0.0
	var k := 0
	while k < 5400 and f.tale._bottle_d < f.tale._bottle_len:
		var d: Vector3 = f.tale.bottle.global_position - f.boat.global_position
		lost = maxf(lost, Vector2(d.x, d.z).length())
		rig.yaw = atan2(-d.x, -d.z)
		if Vector2(d.x, d.z).length() < 5.0:
			Input.action_release("move_forward")
		else:
			Input.action_press("move_forward")
		await get_tree().physics_frame
		k += 1
	_release()
	check("it can be followed by boat to the end", f.tale._bottle_d >= f.tale._bottle_len, "%.0f s, never more than %.0f m behind" % [k / 60.0, lost])
	await _frames(60)
	await _press("jump")
	await _frames(60)
	await _toward(Vector3(L.REEDS.x, 0, L.REEDS.y), 600, 1.2)
	check("the bottles can be looked at", await _use("Look at the bottles"), "%s" % ember.global_position)
	check("...and it is soup", (await _read()).contains("soup"))
	await _put(hes.global_position + Vector3(0, 0.2, 1.3))
	await _use("Talk")
	await _read()
	check("Hessie pays with a shard", GameState.shards == shards + 1 and int(GameState.flags["sh_bottle"]) == 2)
	# the pots
	var corm: Villager = f.village.souls["Corm"]["v"]
	await _put(corm.global_position + Vector3(sin(corm.rotation.y), 0.15, cos(corm.rotation.y)) * 1.3)
	await _use("Talk")
	await _read()
	check("Corm asks for his pots", int(GameState.flags.get("sh_pots", 0)) == 1)
	for i in 3:
		var q: Vector2 = ShoreTale.POTS[i]
		await _put(Vector3(q.x + 1.0, maxf(-1.2, f.height_at(q.x + 1.0, q.y + 1.0) + 0.1), q.y + 1.0))
		await _swim(Vector3(q.x + 0.9, f.height_at(q.x, q.y) + 0.3, q.y), 700, 1.0)
		check("pot %d comes up" % (i + 1), await _use("slip-knot") and GameState.flag("sh_pot%d" % (i + 1)), "%.1f m down, %.1f s of breath left" % [-f.height_at(q.x, q.y), ember.breath])
		await _up()
	var had: int = GameState.sunstones
	await _put(corm.global_position + Vector3(sin(corm.rotation.y), 0.15, cos(corm.rotation.y)) * 1.3)
	await _use("Talk")
	await _read()
	check("and he pays fifty", GameState.sunstones == had + 50)


func _climb() -> void:
	await _enter("shore", "field")
	await _quiet()
	# the lighthouse: along the jetty, up the stair, the lamp
	await _put(Vector3(73.0, 1.4, -46.1))
	await _toward(Vector3(79.4, 0, -43.6), 300, 0.8)
	var c: Vector3 = f.sites.gallery
	var stair := ""
	await _toward(Vector3(c.x - 6.5, 0, c.z + 6.5), 500, 0.9)
	await _toward(Vector3(c.x + 0.6, 0, c.z + 6.2), 500, 0.9)
	for i in 105:
		var u: float = float(i) / 104.0
		var a: float = PI * 0.5 + 2.6 * TAU * u
		var r: float = lerpf(4.1, 3.3, u)
		var p := Vector3(c.x + cos(a) * r, 0, c.z + sin(a) * r)
		var left: float = await _toward(p, 120, 0.6)
		if left > 1.0:
			stair = "stopped at %d: %s" % [i, ember.global_position]
			break
	check("the lighthouse stair leads up to the gallery", ember.global_position.y > c.y - 0.6, stair if stair != "" else "%s" % ember.global_position)
	await _put(c + Vector3(3.0, 0.3, 0.4), -PI * 0.5)
	await _frames(20)
	check("the gallery bears her", ember.is_on_floor() and absf(ember.global_position.y - c.y) < 0.3, "%s" % ember.global_position)
	ember.rotation.y = -PI * 0.5 - 0.13
	await _press("flare")
	await _frames(40)
	check("a tap of the wand lights the lamp, and it is kept", f.sites.wick.lit and GameState.flag("sh_lamp"))
	await _read()
	for v: Node3D in f.tale._stand_later:
		await _put(v.global_position + Vector3(-1.2, 0.4, -0.6))
		await _use("Talk")
		check("Halden stands on the rock and is grateful", (await _read()).contains("LIT"), "%s" % v.global_position)
	# the loft roof, by the crates
	var hc: Vector3 = f.village.at("loft", sin(-2.2) * 3.3, cos(-2.2) * 3.3)
	var hb := Basis(Vector3.UP, -2.2 + PI)
	await _put(hc + hb * Vector3(4.6, 0.2, 3.0))
	var top := 0.0
	for off: Vector3 in [Vector3(3.45, 0, 3.05), Vector3(2.53, 0, 3.05), Vector3(1.61, 0, 3.05), Vector3(0.69, 0, 3.05), Vector3(0.5, 0, 0.6), Vector3(-1.2, 0, 0.0)]:
		var goal: Vector3 = hc + hb * off
		_aim(goal)
		await _frames(2)
		Input.action_press("move_forward")
		await _press("jump", 14)
		for i2 in 50:
			_aim(goal)
			if _flat(goal) < 0.25:
				Input.action_release("move_forward")
			await get_tree().physics_frame
		_release()
		await _frames(12)
		top = maxf(top, ember.global_position.y)
	check("up the crates on to the net loft's roof", top > 4.0, "highest %.2f, now %s" % [top, ember.global_position])
	# every flight of steps lets her out of the water, at high tide
	await _steps_out("high water")


func _steps_out(when: String) -> void:
	var stuck: Array[String] = []
	for e: Array in [["lantern steps", f.village.at("steps", 0, 9.5), f.village.at("steps", 0, 1.0)], ["ferry jetty", f.village.at("jetty", 8.8, -0.4), f.village.at("jetty", 0.8, -0.4)], ["slip", f.village.at("slip", 8.0, 0.4), f.village.at("slip", 0.4, 0.4)],
			["boards", f.village.at("boards", -11.8, -6.4), f.village.at("boards", -4.8, -2.8)], ["Eben's deck", f.village.at("ferry", -10.5, 1.0), f.village.at("ferry", -3.2, 1.0)], ["Lamp Rock", Vector3(70.9, 0, -39.3), Vector3(73.4, 1.2, -45.9)],
			["Big Sister", Vector3(21.2, 0, 2.5), Vector3(19.6, 1.2, 9.6)], ["Little Sister", Vector3(79.6, 0, 21.0), Vector3(86.6, 1.2, 21.0)], ["Gannet Head", Vector3(-52.0, 0, 8.5), Vector3(-54.3, 1.2, 16.2)], ["the Throat", Vector3(12.5, 0, 78.4), Vector3(20.5, 1.2, 80.9)]]:
		await _put((e[1] as Vector3) * Vector3(1, 0, 1) + Vector3(0, maxf(f.tide - 1.1, f.height_at(e[1].x, e[1].z) + 0.1), 0))
		await _toward(e[2], 420, 0.7)
		await _frames(20)
		if ember.global_position.y < 0.95 or ember.swimming:
			stuck.append("%s at %s" % [e[0], ember.global_position])
	check("every flight of steps lets her out of the water at " + when, stuck.is_empty(), str(stuck))


# ---------------------------------------------------------------- what to come back for

func _later() -> void:
	GameState.items.merge({"ashform": true, "egg": true, "rekindle": true, "updraft": true})
	await _enter("shore", "field")
	await _quiet()
	# the oil store: bars
	var cache: WorldCache = null
	for c in f.get_children():
		if c is WorldCache and (c as WorldCache).id == "sh_oil":
			cache = c
	var out: Vector3 = cache.global_basis.z
	await _put(cache.global_position + out * 4.2 + Vector3(0, 0.6, 0))
	await _toward(cache.global_position, 160, 0.9)
	check("the oil store's bars stop her", ember.global_position.distance_to(cache.global_position) > 1.5, "%.1f m" % ember.global_position.distance_to(cache.global_position))
	Input.action_press("move_forward")
	_aim(cache.global_position)
	await _press("ash")
	await _frames(60)
	_release()
	await _frames(80)
	var had: int = GameState.sunstones
	check("as ash she is in, and the cache opens", await _use("Open the cache"), "%s" % ember.global_position)
	await _read()
	check("forty sunstones", GameState.sunstones == had + 40)
	Input.action_press("move_forward")
	_aim(cache.global_position + out * 6.0)
	await _frames(5)
	await _press("ash")
	await _frames(80)
	_release()
	check("and out again", ember.global_position.distance_to(cache.global_position) > 2.0)
	# the Kettle: by egg
	var k := Vector3(L.KETTLE.x, 0, L.KETTLE.y)
	await _put(Vector3(k.x - 20, -1.2, k.z))
	await _toward(k, 700, 2.0)
	check("she cannot swim into the Kettle", ember.global_position.x < k.x - 5.0, "%s" % (ember.global_position - k))
	await _swim(k + Vector3(-4, -1.0, 0), 300, 0.8)
	check("nor dive in", ember.global_position.x < k.x - 5.0, "%s" % (ember.global_position - k))
	await _put(k + Vector3(-15.85, 0.9, 1.3), atan2(0.8, -0.6))
	check("there is a rock to stand on", ember.is_on_floor() and not ember.swimming, "%s" % (ember.global_position - k))
	await _press("egg")
	await _frames(30)
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	check("the egg goes in the water", egg != null and egg.global_position.y < 0.4, str(egg.global_position - k) if egg != null else "no egg")
	for i in 1500:
		await get_tree().physics_frame
		if egg == null or not is_instance_valid(egg) or egg.global_position.x > k.x - 4.4:
			break
	check("the sea carries it in at the slot", is_instance_valid(egg) and egg.global_position.x > k.x - 5.0, str(egg.global_position - k) if is_instance_valid(egg) else "gone")
	await _press("egg")
	await _frames(60)
	check("she hatches inside", (ember.global_position - k).length() < 6.0, "%s" % (ember.global_position - k))
	await _toward(k + Vector3(2.4, 0, -0.6), 300, 0.7)
	check("and can stand up in there", ember.is_on_floor() and not ember.swimming, "%s" % (ember.global_position - k))
	var shards: int = GameState.shards
	await _toward(k + Vector3(3.0, 0, -1.4), 200, 0.8)
	check("the cage opens", await CageBlows.smash(ember) and GameState.flag("freed_sh_kettle"))
	await _read()
	check("a shard", GameState.shards == shards + 1)
	await _toward(k + Vector3(5.6, 0, 0.3), 300, 0.6)
	check("the bar lifts", await _use("Lift the bar"), "%s" % (ember.global_position - k))
	await _frames(90)
	await _toward(k + Vector3(11.2, 0, 0.4), 300, 0.8)
	check("and she walks out into the daylight", ember.global_position.x > k.x + 9.0, "%s" % (ember.global_position - k))
	# the Prudence
	var w: Broken = f.sites.wreck
	await _put(w.global_position + Vector3(0, 1.4, 0))
	await _frames(20)
	check("the wreck's cache is out of reach", not GameState.prompt_text.contains("cache"))
	f.boat.global_position = w.global_position + Vector3(12, 1.2, 0)
	w.mend()
	await _frames(100)
	check("mended, she stands whole", w.on)
	var foot: Vector3 = w.to_global(Vector3(10.2, 0, 0.4))
	await _put(Vector3(foot.x, -1.1, foot.z))
	await _toward(w.to_global(Vector3(2.0, 0, 0.4)), 400, 0.7)
	check("up the gangway to the deck", ember.global_position.y > 1.3, "%s" % w.to_local(ember.global_position))
	await _toward(w.to_global(Vector3(0.4, 0, -2.4)), 300, 0.6)
	Input.action_press("move_forward")
	Input.action_press("jump")
	for i3 in 70:
		_aim(w.to_global(Vector3(0, 0, -4.2)))
		if i3 == 4:
			Input.action_release("jump")
		if i3 == 9:
			Input.action_press("jump")
		if i3 % 24 == 23:
			Input.action_release("jump")
		if i3 % 24 == 0:
			Input.action_press("jump")
		await get_tree().physics_frame
	_release()
	await _frames(20)
	check("a wingbeat up on to the cabin", w.to_local(ember.global_position).y > 4.2, "%s" % w.to_local(ember.global_position))
	shards = GameState.shards
	check("the cache on the cabin", await _use("Open the cache"))
	await _read()
	check("a shard", GameState.shards == shards + 1)
	# the Needle: not by gliding, but by wingbeats
	var n := Vector3(L.NEEDLE.x, 19.8, L.NEEDLE.y)
	for beats: bool in [false, true]:
		GameState.items.erase("updraft")
		if beats:
			GameState.items["updraft"] = true
		var from: Vector3 = f.sites.head + Vector3(9.4, 0.3, -7.0)
		await _put(from)
		_aim(n)
		Input.action_press("move_forward")
		await _frames(16)
		Input.action_press("jump")
		var flown := 0
		for i4 in 700:
			if _flat(n) > 0.6:
				_aim(n)
			else:
				Input.action_release("move_forward")
			await get_tree().physics_frame
			flown += 1
			if beats and ember.beats > 0 and ember.gliding and ember.global_position.y < n.y + 3.0 and flown > 40 and i4 % 30 == 0:
				Input.action_release("jump")
				await _frames(2)
				Input.action_press("jump")
			if ember.swimming or (flown > 60 and ember.is_on_floor()):
				break
		_release()
		await _frames(20)
		var up: bool = ember.global_position.y > 19.0 and _flat(n) < 4.0
		check("the Needle %s" % ("can be reached with wingbeats" if beats else "cannot be reached by gliding alone"), up == beats, "%s" % ember.global_position)


func _edge() -> void:
	await _enter("shore", "field")
	await _quiet()
	var far := 0.0
	for a: float in [0.6, 1.6, 2.4, 4.0, 5.4]:
		await _put(Vector3(sin(a) * 112.0, -1.2, cos(a) * 112.0))
		Input.action_press("move_forward")
		for i in 900:
			rig.yaw = atan2(sin(a), cos(a)) + PI
			await get_tree().physics_frame
			far = maxf(far, Vector2(ember.global_position.x, ember.global_position.z).length())
		_release()
	check("nobody swims off the edge", far < 136.0, "%.0f m" % far)
	# everything lying about can be got at: not buried, not floating
	var off: Array[String] = []
	for n in f.get_children():
		if n is Sunstone:
			var p: Vector3 = (n as Node3D).global_position
			var hit: Dictionary = f.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 3, 0), 1))
			var gap: float = 9.0 if hit.is_empty() else p.y - (hit["position"] as Vector3).y
			if gap > 0.4 or gap < -0.45:
				off.append("%s %.2f" % [p.snapped(Vector3.ONE * 0.1), gap])
	check("the sunstones lie on something", off.is_empty(), str(off))
	# the swimmer's rescue
	await _put(Vector3(58, -1.2, -58))
	ember.breath = 0.2
	Input.action_press("block")
	await _frames(90)
	Input.action_release("block")
	await _frames(200)
	check("out of air in the deep she comes up, one heart poorer", GameState.hearts == GameState.max_hearts - 1 and not ember.under)


## The tide has turned: everything that worked must still work with less water.
func _after() -> void:
	GameState.flags["seacave_done"] = true
	for i in 3:
		GameState.flags["sh_pin%d" % (i + 1)] = true
	GameState.flags["sh_open"] = true
	FarShore.boat_at = Vector2.INF
	GameState.flags["earwig"] = true
	await _enter("shore", "seacave")
	await _quiet()
	await _frames(10)
	check("Pinch has stayed on the other side", get_tree().get_nodes_in_group("earwig").filter(func(n: Node) -> bool: return f.is_ancestor_of(n)).is_empty() and (await _read()).contains("Pinch"))
	f.boat.position = Vector3(ShoreBoat.home().x, f.tide, ShoreBoat.home().y)
	check("the tide has gone out", is_equal_approx(f.tide, -L.EBB) and is_equal_approx(f.water_level(Vector3(0, 0, 60)), -L.EBB))
	check("Eben is home", f.village.souls.has("Eben"))
	var ish: Villager = f.village.souls["Ishbel"]["v"]
	await _put(ish.global_position + Vector3(sin(ish.rotation.y), 0.15, cos(ish.rotation.y)) * 1.3)
	var had: int = GameState.sunstones
	await _use("Talk")
	await _read()
	check("Ishbel's box", GameState.sunstones == had + 50)
	await _put(f.ground(58, 25) + Vector3(0, 0.4, 0))
	await _toward(Vector3(76, 0, 36), 700, 1.0)
	check("the Long Bar can be walked dry-shod", not ember.swimming and ember.global_position.y > f.tide, "%s" % ember.global_position)
	await _steps_out("low water")
	check("the boat floats at the slip", f.boat._floats(Vector2(f.boat.position.x, f.boat.position.z), f.boat.heading))
	f.boat.board(ember)
	await _frames(50)
	var short: Array[String] = []
	for q: Array in [["lamp", Vector3(66, 0, -44)], ["the sound", Vector3(20, 0, -40)], ["steps", Vector3(-6, 0, -34)], ["church", Vector3(10, 0, 4)], ["below the church", Vector3(10, 0, 24)], ["the Throat", Vector3(10, 0, 76)], ["back", Vector3(10, 0, 24)], ["steps", Vector3(-5, 0, -36)]]:
		if await _sail(q[1]) > 3.2:
			short.append("%s: %s" % [q[0], f.boat.global_position])
	check("and still sails about", short.is_empty(), str(short))
	await _press("jump")
	await _frames(60)
	GameState.items["egg"] = true
	var k := Vector3(L.KETTLE.x, 0, L.KETTLE.y)
	await _put(k + Vector3(-15.85, 0.9, 1.3), atan2(0.8, -0.6))
	await _press("egg")
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	for i2 in 1600:
		await get_tree().physics_frame
		if egg == null or not is_instance_valid(egg) or egg.global_position.x > k.x - 4.4:
			break
	check("the Kettle still takes the egg in", is_instance_valid(egg) and egg.global_position.x > k.x - 5.0, str(egg.global_position - k) if is_instance_valid(egg) else "gone")
	if is_instance_valid(egg):
		await _press("egg")
		await _frames(60)
		await _toward(k + Vector3(3.4, 0, 0.3), 400, 0.7)
		check("and lets her up out of its pool", ember.is_on_floor() and not ember.swimming, "%s" % (ember.global_position - k))


# ---------------------------------------------------------------- the sea cave

func _calm_cave() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e is ShoreSlack:
			e.queue_free()
	await _frames(2)


func _path(pts: Array, near: float = 1.0) -> String:
	for p: Vector3 in pts:
		var left: float = await _swim(p, 700, near)
		if left > near + 0.15:
			return "stopped %.1f short of %s at %s, breath %.1f" % [left, p, ember.global_position, ember.breath]
	return ""


func _cave1() -> void:
	var t: int = Time.get_ticks_msec()
	await _enter("seacave", "shore")
	var c := cave as SeaCave
	print("     sea cave in place in %d ms" % (Time.get_ticks_msec() - t))
	await _calm_cave()
	check("she stands on the beach", ember.is_on_floor() and not ember.swimming, "%s" % ember.global_position)
	await _toward(Vector3(0, 0, -12), 400, 0.8)
	check("the pool can be swum", ember.swimming, "%s" % ember.global_position)
	await _toward(Vector3(0, 0, -3), 400, 0.8)
	check("and got out of", not ember.swimming and ember.is_on_floor(), "%s" % ember.global_position)
	await _toward(Vector3(0, 0, -12), 400, 0.8)
	var why: String = await _path([Vector3(0, -4.6, -16), Vector3(0, -5.2, -23), Vector3(0, -5.4, -31)])
	check("under the arch to the Sips", why == "", why)
	await _up()
	check("on one breath, easily", spare > 6.0 and GameState.hearts == GameState.max_hearts, "%.1f s left" % spare)
	await _toward(Vector3(8.2, 0, -38), 400, 1.0)
	Input.action_press("move_forward")
	var up := false
	for i in 1800:
		_aim(Vector3(14, 0, -39))
		await get_tree().physics_frame
		if ember.global_position.y > 1.8 and ember.is_on_floor():
			up = true
			break
	_release()
	check("the water puts her on the ledge", up, "%s" % ember.global_position)
	await _toward(Vector3(20.5, 0, -40), 300, 0.8)
	await _frames(20)
	check("and that is where she would be put back", c.checkpoint.distance_to(Vector3(22, 2, -40)) < 9.0 and c.checkpoint.x > 10.0, "%s" % c.checkpoint)
	# low water: the way to the larder
	await _put(Vector3(-4, -5.0, -38))
	for i2 in 900:
		await get_tree().physics_frame
		if c.sip_level() < -3.3:
			break
	await _path([Vector3(-9, -5.6, -38), Vector3(-15, -5.6, -38), Vector3(-17.6, -5.2, -38)])
	await _toward(Vector3(-21.5, 0, -38), 400, 0.8)
	check("the larder", ember.is_on_floor() and not ember.swimming, "%s" % ember.global_position)
	await _toward(Vector3(-31, 0, -38), 200, 1.0)
	check("its bars stop her", ember.global_position.x > -26.0)
	GameState.items["ashform"] = true
	Input.action_press("move_forward")
	await _press("ash")
	await _frames(90)
	_release()
	await _toward(Vector3(-31.6, 0, -38), 200, 0.8)
	var had: int = GameState.sunstones
	check("but not ash", await _use("Open the cache"), "%s" % ember.global_position)
	await _read()
	check("sixty sunstones", GameState.sunstones == had + 60)


func _cave2() -> void:
	await _enter("seacave", "shore")
	var c := cave as SeaCave
	await _calm_cave()
	await _put(Vector3(21, 2.2, -40.5))
	await _toward(Vector3(23, 0, -45), 300, 0.8)
	var why: String = await _path([Vector3(23.4, -4.6, -49), Vector3(19.4, -8.6, -57.4)])
	check("down to the shell", why == "", why)
	check("the gate is shut", c.stage == 0)
	check("it comes up", await _use("Pull up the shell"))
	for i in 700:
		await get_tree().physics_frame
		if c.stage == 1:
			break
	check("air runs up, the bell fills, the gate lifts", c.stage == 1 and GameState.hearts == GameState.max_hearts, "breath %.1f" % ember.breath)
	await _read()
	why = await _path([Vector3(24, -5.0, -55)])
	Input.action_press("jump")
	await _frames(200)
	_release()
	await _frames(50)
	check("and there is air in the roof", ember.breath == EmberPlayer.BREATH and not ember.under, "%s, breath %.1f, water %.1f" % [ember.global_position, ember.breath, c.water_level(ember.global_position)])
	why = await _path([Vector3(26, -5.6, -56), Vector3(30.4, -6.2, -57.6), Vector3(35, -6.2, -61), Vector3(40, -6.2, -64.6), Vector3(43.0, -6.4, -68.0)])
	check("through the gate to the Gutters", why == "", why)
	# the fish the right way: first the pocket is filled (that is how it stands), breathe
	for i2 in 600:
		await get_tree().physics_frame
		if float(c._p4["level"]) >= 1.0:
			break
	check("the spring fills the pocket in the roof first", float(c._p4["level"]) >= 1.0 and ember.breath > 0.5, "breath %.1f" % ember.breath)
	await _path([Vector3(47.6, -4.0, -69.8)])
	Input.action_press("jump")
	await _frames(170)
	_release()
	await _frames(50)
	check("breathing there", ember.breath == EmberPlayer.BREATH, "%s water %.1f" % [ember.global_position, c.water_level(ember.global_position)])
	# wrong: one bell alone does not do it
	await _path([Vector3(43.4, -6.2, -69.6)])
	check("the first fish", await _use("bronze fish"))
	await _path([Vector3(47.6, -5.6, -70.0)])
	Input.action_press("jump")
	await _frames(170)
	_release()
	await _frames(500)
	check("one bell up is not enough", c.stage == 1 and (float(c._ca["level"]) > 0.9 or float(c._cb["level"]) > 0.9), "%.2f %.2f" % [c._ca["level"], c._cb["level"]])
	await _path([Vector3(48.6, -5.4, -72.2)])
	check("the second fish", await _use("bronze fish"))
	for i3 in 900:
		await get_tree().physics_frame
		if c.stage == 2:
			break
	check("the other fills before the first is down: the gate lifts", c.stage == 2, "%.2f %.2f, breath %.1f" % [c._ca["level"], c._cb["level"], ember.breath])
	await _path([Vector3(47.6, -5.6, -70.0)])
	Input.action_press("jump")
	await _frames(170)
	_release()
	await _frames(50)
	why = await _path([Vector3(48, -6.8, -76), Vector3(47.8, -6.8, -82), Vector3(46.2, -6.2, -89), Vector3(46, -3.0, -91.6)])
	check("through the second gate", why == "", why)
	await _up()
	await _toward(Vector3(43.4, 0, -93.4), 300, 0.8)
	await _frames(20)
	check("to a dry shelf", ember.is_on_floor() and not ember.swimming and c.checkpoint.x > 40.0, "%s, put back at %s" % [ember.global_position, c.checkpoint])
	check("no hearts lost on the way", GameState.hearts == GameState.max_hearts)
	# drowned where there is no top: washed back
	await _put(Vector3(46, -6.4, -78))
	ember.diving = true
	ember.breath = 0.3
	await _frames(200)
	await _read()
	check("drowned in the flooded part, she is washed back to the shelf", ember.global_position.distance_to(Vector3(43, -1, -93)) < 4.0 and GameState.hearts == GameState.max_hearts - 1, "%s" % ember.global_position)


func _cave3() -> void:
	for id: String in ["shell", "gate3", "pocket", "gate4"]:
		(GameState.flags.get_or_add("dng_seacave", {}) as Dictionary)[id] = true
	await _enter("seacave", "shore")
	var c := cave as SeaCave
	await _calm_cave()
	check("what was done is still done", c.stage == 2 and float(c._p4["level"]) >= 1.0)
	await _put(Vector3(43, -0.8, -94))
	await _toward(Vector3(40.4, 0, -95), 200, 0.6)
	var why: String = await _path([Vector3(39.6, -4.0, -96), Vector3(35.5, -6.8, -98), Vector3(31, -7.4, -95.4), Vector3(27, -7.8, -93.4), Vector3(23, -7.0, -96.6), Vector3(20, -6.4, -99)])
	check("by the blue lamps to the gold", why == "", why)
	print("     breath at the half-way pocket: %.1f s" % ember.breath)
	await _up(400)
	await _frames(60)
	check("air there", ember.breath == EmberPlayer.BREATH and not ember.under, "%s" % ember.global_position)
	var shut: int = 0
	for l: Array in c._lamps_:
		if float(l[3]) < 0.1:
			shut += 1
	check("the lamps near her have shut", shut >= 2 and shut < 9, "%d of %d" % [shut, c._lamps_.size()])
	why = await _path([Vector3(18, -6.4, -100.6), Vector3(12, -7.8, -104.8), Vector3(6, -6.8, -102.8), Vector3(1.4, -5.8, -101), Vector3(-3.0, -4.6, -101.4)])
	check("and on to the Pool", why == "", why)
	await _up()
	await _read()
	await _up()
	await _toward(Vector3(0.6, 0, -94.5), 500, 0.8)
	await _frames(20)
	check("and up on to the ledge", ember.is_on_floor() and not ember.swimming and ember.global_position.y > 0.2, "%s" % ember.global_position)
	print("     breath on coming up: %.1f s" % spare)
	check("no hearts lost", GameState.hearts == GameState.max_hearts)


## The creature at the back of the cave, all of it.
func _boss() -> void:
	for id: String in ["shell", "gate3", "pocket", "gate4"]:
		(GameState.flags.get_or_add("dng_seacave", {}) as Dictionary)[id] = true
	await _enter("seacave", "shore")
	var c := cave as SeaCave
	await _calm_cave()
	await _put(Vector3(1.0, 0.7, -93.5))
	await _frames(20)
	check("it is looking at her", c.slack.state == "fight" and (await _read()).contains("cheeks"))
	check("the ledge is dry, and where she comes back to", ember.is_on_floor() and c.checkpoint.x > 0.0, "%s %s" % [ember.global_position, c.checkpoint])
	# out of turn
	c.slack.cut(2)
	check("the cords come undone only in their turn", c.slack.hp == 3)
	# 1: across the pool to the west ledge
	var hurt: int = GameState.hearts
	await _toward(Vector3(-4.0, 0, -95.0), 200, 0.8)
	var got: float = await _toward(Vector3(-21.8, 0, -97.0), 1500, 1.0)
	await _frames(20)
	check("across the pool to the west ledge", got < 1.2 and ember.is_on_floor(), "%s, %d hearts lost" % [ember.global_position, hurt - GameState.hearts])
	await _toward(Vector3(-23.0, 0, -99.3), 200, 0.5)
	_aim(Vector3(-23.4, 0, -100.4))
	ember.rotation.y = atan2(-0.4, -1.1)
	for i in 3:
		await _press("attack")
		await _frames(30)
	check("the sword parts the first cord", c.slack.hp == 2, "%s" % ember.global_position)
	await _read()
	for i2 in 400:
		await get_tree().physics_frame
		if c.slack.level > 3.1:
			break
	check("and the pool comes up", c.slack.level > 3.1 and ember.swimming, "level %.1f, %s" % [c.slack.level, ember.global_position])
	check("a needle is loose", c.slack.needles.size() == 1)
	# 2: the ring on the bottom
	GameState.heal_full()
	await _toward(Vector3(-6.0, 0, -103.0), 900, 1.2)
	await _swim(Vector3(-6.0, -7.4, -103.2), 900, 1.2)
	check("the second knot, on the bottom", await _use("Pull the knot") and c.slack.hp == 1, "%s, breath %.1f" % [ember.global_position, ember.breath])
	await _read()
	await _up()
	check("up again with air to spare", spare > 3.0, "%.1f s left" % spare)
	# 3: ridden up to the high shelf, and fire
	GameState.heal_full()
	var high := false
	Input.action_press("move_forward")
	for i3 in 2400:
		_aim(Vector3(-12.6, 0, -90.4))
		await get_tree().physics_frame
		if ember.global_position.y > 3.2 and ember.is_on_floor():
			high = true
			break
	_release()
	check("the hiccups lift her to the high shelf", high, "%s, level %.1f" % [ember.global_position, c.slack.level])
	await _toward(Vector3(-13.0, 0, -91.6), 100, 0.4)
	var peg := Vector3(-17, 0, -102)
	for i4 in 12:
		if c.slack.hp == 0:
			break
		if ember.global_position.y < 3.0:
			break
		var d: Vector3 = peg - ember.global_position
		ember.rotation.y = atan2(d.x, d.z)
		await _press("flare")
		await _frames(50)
	check("a bolt from there parts the last", c.slack.hp == 0, "%s" % ember.global_position)
	var low := 9.0
	for i5 in 900:
		await get_tree().physics_frame
		low = minf(low, c.slack.level)
		if c.slack.state == "rest":
			break
	check("it breathes out: the pool goes right down", low < -3.0 and c.slack.state == "rest", "%.1f" % low)
	check("and it is done, and kept", GameState.flag("seacave_done") and c.done("breath"))
	var end: String = await _read()
	check("...with something to think about", end.contains("doesn't breathe"))
	await _frames(300)
	# 8: Eben
	await _put(Vector3(-22.6, 0.7, -97.0))
	await _toward(Vector3(-27, 0, -98), 200, 0.8)
	await _toward(Vector3(-36.5, 0, -98), 500, 0.8)
	check("the way to Eben is open", ember.global_position.x < -35.0, "%s" % ember.global_position)
	await _put(c._eben.global_position + Vector3(1.4, 0.3, 0))
	await _use("Talk")
	check("Eben", (await _read()).contains("Tuesday"))
	await _put(c.pearl.global_position + Vector3(0, 0.3, -1.2))
	await _use("Open")
	await _frames(100)
	await _read()
	check("the tide pearl", GameState.has_item("tide_pearl"))
	var shards: int = GameState.shards
	await _put(c.shard_box.global_position + Vector3(0, 0.3, -1.2))
	await _use("Open")
	await _frames(100)
	await _read()
	check("and a shard", GameState.shards == shards + 1)
	went.clear()
	await _put(Vector3(-46.0, 0.7, -94.0))
	await _toward(Vector3(-47.0, 0, -93.4), 60, 0.5)
	await _use("Go home")
	await _frames(5)
	check("home in the skiff", went.has("shore"))


func _kept() -> void:
	await _enter("seacave", "shore")
	(cave as SeaCave).debug_complete()
	await _enter("seacave", "shore")
	var c := cave as SeaCave
	await _frames(20)
	check("a finished cave stays finished", c.stage == 2 and c.slack.state == "rest" and c._web == null and c.pearl.taken and c.shard_box.taken)
	await _put(Vector3(5.6, 0.7, -3.2))
	await _use("Eben's passage")
	await _frames(120)
	check("the side passage", ember.global_position.x < -30.0 and ember.is_on_floor(), "%s" % ember.global_position)
	went.clear()
	await _put(Vector3(0, 0.7, 0))
	await _toward(Vector3(0, 0, 5), 200, 0.6)
	check("and she can walk out of the front", went.has("shore"), "%s" % ember.global_position)
	# through a save
	_fresh()
	GameState.save_path = "user://test_shore_save.json"
	await _enter("shore", "field")
	f.tale.keep("book")
	f.tale.keep("bottle", 1)
	f.tale._pull(1)
	await _read()
	GameState.flags["sh_sail"] = true
	GameState.save_game()
	GameState.flags = {}
	GameState.load_game()
	await _enter("shore", "field")
	check("pins, errands and the sail come through a save", GameState.flag("sh_pin2") and int(GameState.flags["sh_bottle"]) == 1 and not (f.tale.anchors[1][2] as Interactable).enabled and not f.tale._gate_chains[1].visible and f.boat._sail.material_override == ShoreKit.mat("sail_red"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_shore_save.json"))
	GameState.save_path = GameState.SAVE_PATH


# ---------------------------------------------------------------- pictures with her in them

func _snap(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/shore_%s.png" % file)


## Looks at a point from another with a camera of its own, for one picture.
func _look(file: String, from: Vector3, at: Vector3, fov: float = 50.0) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	cam.far = 900.0
	add_child(cam)
	cam.look_at_from_position(from, at)
	cam.make_current()
	await _frames(3)
	await _snap(file)
	rig.camera.make_current()
	cam.queue_free()


func _shots(args: PackedStringArray) -> void:
	var all: Dictionary = {"boss": _shot_boss, "foes": _shot_foes, "play": _shot_play, "stern": _shot_stern, "ferry": _shot_ferry, "sail": _shot_sail, "anchors": _shot_anchors, "folk": _shot_folk}
	for a in args:
		if a.begins_with("hour="):
			GameState.set_time(float(a.substr(5)))
	for k: String in all:
		if args.has(k):
			_fresh()
			await (all[k] as Callable).call()
	print("peeked")


func _shot_sail() -> void:
	await _enter("shore")
	await _quiet()
	main.hud.visible = false
	f.boat.position = Vector3(22, 0, -8)
	f.boat.heading = PI * 0.9
	await _put(Vector3(22, 0.6, -6))
	f.boat.board(ember)
	await _frames(50)
	GameState.clear_all_messages()
	rig.yaw = PI * 0.9 + PI
	Input.action_press("move_forward")
	await _frames(150)
	await _snap("sail_play")
	var b: Vector3 = f.boat.global_position
	var fw := Vector3(sin(f.boat.heading), 0, cos(f.boat.heading))
	var sd := Vector3(fw.z, 0, -fw.x)
	await _look("sail_side", b + sd * 4.2 + Vector3(0, 1.8, 0) + fw * 1.0, b + Vector3(0, 0.9, 0))
	b = f.boat.global_position
	await _look("sail_back", b - fw * 4.5 + sd * 1.6 + Vector3(0, 2.4, 0), b + Vector3(0, 0.9, 0))
	b = f.boat.global_position
	await _look("sail_front", b + fw * 5.0 - sd * 1.8 + Vector3(0, 1.5, 0), b + Vector3(0, 0.8, 0))
	_release()


func _shot_anchors() -> void:
	await _enter("shore")
	main.hud.visible = false
	for i in 3:
		var at: Vector3 = f.tale.anchors[i][3]
		await _look("anchor%d" % (i + 1), at + [Vector3(2.8, 1.8, 2.6), Vector3(-3.6, 2.4, 3.2), Vector3(-1.2, 1.5, 2.2)][i], at + Vector3(0, 0.5, 0), 65)
	await _look("street", Vector3(-6, -3.2, 24), Vector3(-24, -5.0, 33), 70)


func _shot_folk() -> void:
	await _enter("shore")
	main.hud.visible = false
	await _frames(60)
	for w: String in f.village.souls:
		var v: Villager = f.village.souls[w]["v"]
		await _look("folk_" + w, v.global_position + Vector3(sin(v.rotation.y), 0.55, cos(v.rotation.y)) * 2.6 + Vector3(0, 0.4, 0), v.global_position + Vector3(0, 0.7, 0))


func _foes() -> void:
	await _enter("shore", "field")
	await _quiet()
	var at: Vector3 = f.ground(46, 22)
	var c := ShoreFoeLodger.new(0)
	c.position = at + Vector3(0, 0.1, 0)
	f.add_child(c)
	await _put(at + Vector3(0, 0.3, 7.0), PI)
	await _frames(60)
	check("from a little way off it is a bucket", c.state == "idle" and c._tuck > 0.9)
	await _toward(at, 200, 2.6)
	await _frames(20)
	check("close to, it gets up", c.state != "idle")
	var front := 0
	for i in 200:
		var to: Vector3 = ember.global_position - c.global_position
		if c.state == "circle" and c.in_front(Vector3(to.x, 0, to.z), 0.6):
			front = c.hp
			c.take_hit(ember, 1)
			break
		await get_tree().physics_frame
	check("a blow on the claw is turned", front == 3 and c.hp == 3)
	# a snatch on the shield only rocks it back
	Input.action_press("block")
	var rocked := false
	for i2 in 900:
		var d: Vector3 = c.global_position - ember.global_position
		ember.rotation.y = atan2(d.x, d.z)
		await get_tree().physics_frame
		if c.state == "spent" or c.state == "snatch" and c._struck_her:
			rocked = c.state != "tumbled"
			break
	_release()
	await _frames(40)
	check("a snatch on the shield is only turned: it does not go over", rocked and c.state != "tumbled" and GameState.hearts == GameState.max_hearts)
	# from behind: only a bucket, and it rings
	var hp1: int = c.hp
	for i5 in 240:
		var to5: Vector3 = ember.global_position - c.global_position
		if c.state == "circle" and not c.in_front(Vector3(to5.x, 0, to5.z), -0.2):
			c._hurt = 0.0
			c.take_hit(ember, 1)
			break
		await get_tree().physics_frame
	check("a cut on the bucket rings and does nothing", c.hp == hp1)
	# a jump strike, down on it
	var tipped := false
	for i3 in 8:
		if tipped or not is_instance_valid(c):
			break
		await _toward(c.global_position, 80, 2.0)
		_aim(c.global_position)
		Input.action_press("jump")
		await _frames(9)
		Input.action_release("jump")
		await _press("attack", 2)
		await _frames(22)
		tipped = is_instance_valid(c) and c.state == "tumbled"
	check("a jump strike from above puts it on its lid", tipped)
	for i4 in 6:
		if not is_instance_valid(c) or c.dying:
			break
		await _toward(c.global_position, 60, 1.1)
		await _press("attack")
		await _frames(20)
	check("and then the sword will do", not is_instance_valid(c) or c.dying or c.hp < 3, "hp %d" % (c.hp if is_instance_valid(c) else 0))
	var b := ShoreFoeBlinker.new(0.0)
	b.position = Vector3(20, -2.2, 60)
	f.add_child(b)
	await _put(Vector3(20, -2.9, 60))
	ember.diving = true
	var hurt_dark := false
	var hurt_lit := false
	for i4 in 500:
		ember.global_position = Vector3(20, -3.0, 60)
		var h: int = GameState.hearts
		await get_tree().physics_frame
		if GameState.hearts < h:
			if b.lit():
				hurt_lit = true
			else:
				hurt_dark = true
			ember._invuln = 0.0
			GameState.heal_full()
		GameState.clear_all_messages()
		ember.breath = 20.0
	check("a blinker stings alight and never dark", hurt_lit and not hurt_dark)


# ---------------------------------------------------------------- more pictures

func _shot_foes() -> void:
	await _enter("shore")
	await _quiet()
	main.hud.visible = false
	for k in 4:
		var c := ShoreFoeLodger.new(k)
		c.position = f.ground(44.0 + k * 1.8, 24.0) + Vector3(0, 0.1, 0)
		f.add_child(c)
	await _put(f.ground(46.6, 34) + Vector3(0, 0.3, 0))
	await _frames(60)
	await _look("lodgers_home", f.ground(46.7, 28.6) + Vector3(0, 1.3, 0), f.ground(46.7, 24) + Vector3(0, 0.3, 0))
	await _put(f.ground(46.7, 26.9) + Vector3(0, 0.3, 0), PI)
	ember._invuln = 99.0
	await _frames(70)
	await _look("lodgers_up", f.ground(46.7, 28.9) + Vector3(0.6, 1.4, 0), f.ground(46.7, 24) + Vector3(0, 0.3, 0))
	await _frames(50)
	await _look("lodgers_fight", ember.global_position + Vector3(2.6, 1.5, 1.6), ember.global_position + Vector3(0, 0.5, -0.8))


func _shot_play() -> void:
	await _enter("shore")
	await _quiet()
	main.hud.visible = false
	rig.pitch = -0.16
	await _put(f.village.at("boards", -1.0, 5.0) + Vector3(0, 0.3, 0), PI)
	await _frames(40)
	await _snap("play_boards")
	await _put(Vector3(-13, -4.5, 24), -PI * 0.5 - 0.5)
	ember.diving = true
	rig.pitch = -0.2
	Input.action_press("move_forward")
	await _frames(50)
	await _snap("play_street")
	_release()
	await _put(f.sites.head + Vector3(9.0, 0.3, 8.0), PI * 0.25)
	rig.pitch = -0.55
	await _frames(40)
	await _snap("play_head")
	await _enter("seacave")
	main.hud.visible = false
	GameState.clear_all_messages()
	await _calm_cave()
	await _put(Vector3(22.6, -5.0, -52), PI + 0.4)
	ember.diving = true
	(cave as SeaCave).air.unplug((cave as SeaCave)._r3)
	rig.pitch = 0.12
	for i in 160:
		GameState.clear_all_messages()
		ember.breath = 20.0
		await get_tree().physics_frame
	await _snap("play_updown")
	await _put(Vector3(30.0, -7.2, -94.9), -1.0)
	ember.diving = true
	rig.pitch = -0.02
	await _frames(60)
	await _snap("play_lamps")
	GameState.flags["seacave_done"] = true
	GameState.flags["sh_open"] = true
	GameState.flags["sh_sail"] = true
	GameState.set_time(17.6)
	await _enter("shore", "seacave")
	main.hud.visible = false
	f.boat.position = Vector3(66, f.tide, 14)
	f.boat.heading = 0.3
	f.boat.board(ember)
	await _frames(60)
	rig.yaw = 0.3 + PI + 0.5
	Input.action_press("move_forward")
	await _frames(70)
	await _snap("play_ebb")
	var b: Vector3 = f.boat.global_position
	await _look("stern", b - Vector3(sin(f.boat.heading), 0, cos(f.boat.heading)) * 4.2 + Vector3(0.8, 1.3, 0), b + Vector3(0, 0.2, 0), 50)
	await _look("ebb_side", b + Vector3(-7.5, 2.6, 6.0), b + Vector3(0, 1.6, 0), 55)
	_release()


func _shot_boss() -> void:
	await _enter("seacave")
	main.hud.visible = false
	var c := cave as SeaCave
	await _calm_cave()
	await _put(Vector3(1.0, 0.7, -93.5))
	await _frames(20)
	await _read()
	rig.yaw = 0.95
	rig.pitch = -0.05
	await _frames(100)
	await _snap("boss_sip")
	await _look("boss_front", Vector3(-9, 3.4, -100.5), Vector3(-12, 1.0, -115), 62)
	await _frames(int((c.slack.SIP + c.slack.HOLD) * 60.0) - 125)
	await _look("boss_hold", Vector3(-9, 3.4, -100.5), Vector3(-12, 1.0, -115), 62)
	await _frames(30)
	await _look("boss_huff", Vector3(-7, 3.4, -100.5), Vector3(-12, 1.0, -115), 62)
	await _put(Vector3(-22.6, 0.7, -97.4))
	await _look("boss_cord", Vector3(-20.4, 2.4, -95.2), Vector3(-23.6, 0.8, -100.0), 60)
	c.slack.cut(0)
	await _read()
	await _frames(200)
	await _put(Vector3(-12, 3.8, -91.0))
	for i in 600:
		await get_tree().physics_frame
		if not c.slack.needles.is_empty() and c.slack.needles[0].state == "mark" and c.slack.needles[0].st > 0.5:
			break
	await _look("boss_needle", ember.global_position + Vector3(3.6, 1.6, 3.4) * Vector3(1, 1, -1), ember.global_position + Vector3(0, 1.6, 0), 70)
	c.slack.cut(1)
	await _read()
	await _frames(100)
	await _put(Vector3(-12, 3.8, -91.0), PI)
	rig.pitch = -0.12
	await _frames(30)
	await _snap("boss_shelf")
	c.slack.cut(2)
	await _frames(100)
	await _look("boss_out", Vector3(-9, 4.4, -98.5), Vector3(-12, 0.6, -115), 62)
	await _frames(700)
	await _read()
	await _look("boss_asleep", Vector3(-9, 4.4, -98.5), Vector3(-12, 0.6, -115), 62)


func _shot_ferry() -> void:
	await main.goto("field", true)
	main.hud.visible = false
	var fe := ShoreFerry.new()
	main.area.add_child(fe)
	await _put(Vector3(0.9, 0.6, 362.6), 0.6)
	await _frames(40)
	await _look("ferry", Vector3(-2.6, 2.2, 361.0), Vector3(3.4, 0.2, 367.4), 60)


func _shot_stern() -> void:
	await _enter("shore")
	await _quiet()
	main.hud.visible = false
	f.boat.position = Vector3(20, 0, -42)
	f.boat.heading = 0.0
	f.boat.board(ember)
	await _frames(60)
	var b: Vector3 = f.boat.global_position
	await _look("stern_still", b + Vector3(1.0, 0.7, -4.0), b + Vector3(0, 0.0, -2.2), 40)
	f.boat.drive_override = Vector3(0, 0, 1)
	await _frames(90)
	f.boat._wake.visible = false
	b = f.boat.global_position
	await _look("stern_nowake", b + Vector3(1.0, 0.9, -3.4), b + Vector3(0, 0.0, -0.8), 45)
	f.boat._wake.visible = true
	b = f.boat.global_position
	await _look("stern_wake", b + Vector3(1.0, 0.9, -3.4), b + Vector3(0, 0.0, -0.8), 45)



# ---------------------------------------------------------------- the real crossings, through main.goto

func _arrived(name_: String) -> bool:
	for i in 700:
		await get_tree().physics_frame
		if GameState.message_text != "":
			GameState.clear_all_messages()
		if main.area_name == name_ and not main._busy:
			for k in 30:
				await get_tree().physics_frame
			GameState.clear_all_messages()
			return true
	return false


func _link() -> void:
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true}
	await main.goto("field", true)
	await _arrived("field")
	check("link: the ferry lies at the dock", main.area.find_children("*", "ShoreFerry", true, false).size() == 1)
	await main.goto("shore", true)
	check("link: the far shore is there", await _arrived("shore") and main.area is FarShore and main.player.is_on_floor(), str(main.player.global_position))
	await main.goto("field", true)
	await _arrived("field")
	var p: Vector3 = main.player.global_position
	check("link: coming back she stands on the dock", main.player.is_on_floor() and Vector2(p.x, p.z).distance_to(ShoreFerry.STAND) < 3.0, str(p))
	await main.goto("shore", true)
	await _arrived("shore")
	await main.goto("seacave", true)
	check("link: the sea cave is there", await _arrived("seacave") and main.area is SeaCave, str(main.player.global_position))
	check("link: Flick speaks of the cave", GameState.hint().begins_with("Flick"), GameState.hint().left(80))
	await main.goto("shore", true)
	check("link: and lets her out by its own mouth", await _arrived("shore") and main.player.global_position.z > 60.0, str(main.player.global_position))
	var once: float = EmberPlayer.BREATH
	GameState.give_item("tide_pearl")
	check("link: the Tide Pearl doubles her breath", is_equal_approx(EmberPlayer.lungs(), once * 2.0))
