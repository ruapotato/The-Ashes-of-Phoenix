extends Node
## Sunreach outside its old wall, with real inputs: every quarter, house, person and find, both errands, Nettie's roofs.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_sunreach.tscn -- play [parts]
## Parts (independent, may run side by side): PARTS below; "fps" needs a window. "shots" (in a window, --disable-vsync) takes
## pictures to res://screens/sunreach_*.png; "hour=22" for all of them at another time.

const L := preload("res://scripts/world/sunreach_land.gd")
const PARTS: Array[String] = ["build", "ways", "doors", "letters", "cloth", "finds", "roofs", "canal", "night", "edges", "keep"]
## "mouths" (by name only): every stair taken from thirteen lines side by side; prints how many get up, and what stopped the rest.

var fails := 0
var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var town: Town
var city: SunreachCity
var _touched := ""


func check(name_: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name_ + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func _frames(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(40)
	ember = main.player
	rig = main.rig
	GameState.time_scale = 0.0
	WorldLife.weather = "clear"
	WorldLife.weather_left = 9999.0
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("shots"):
		await _shots(args)
	else:
		var asked: Array = Array(args).filter(func(x: String) -> bool: return PARTS.has(x) or x in ["fps", "mouths"])
		for part: String in (PARTS if asked.is_empty() else asked):
			print("--- ", part)
			_fresh()
			await (Callable(self, "_part_" + part)).call()
		print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


func _fresh() -> void:
	for a: String in ["move_forward", "jump", "block"]:
		Input.action_release(a)
	for k: String in GameState.flags.keys():
		if k.begins_with("sr_") or k in ["q_letters", "q_redcloth", "post_badge", "cache_sr_boat", "freed_sr_tower"]:
			GameState.flags.erase(k)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true}
	GameState.max_hearts = 5
	GameState.sunstones = 0
	GameState.shards = 0
	GameState.heal_full()
	GameState.set_time(11.0)


func _enter() -> void:
	while main._busy:
		await get_tree().process_frame
	await main.goto("town", true)
	town = main.area
	city = town.city
	await _frames(10)
	GameState.clear_all_messages()


func at(a: float, r: float, up: float = 0.3) -> Vector3:
	var p: Vector2 = L.polar(a, r)
	return Vector3(p.x, L.height(p.x, p.y) + up, p.y)


func _put(p: Vector3, yaw: float = INF) -> void:
	Input.action_release("move_forward")
	Input.action_release("jump")
	GameState.clear_all_messages()
	if ember._grab_mode != "":
		ember._let_go()
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	if yaw != INF:
		ember.rotation.y = yaw
		rig.yaw = yaw + PI
	await _frames(12)


func _flat(p: Vector3) -> float:
	return Vector2(p.x - ember.global_position.x, p.z - ember.global_position.z).length()


func _aim(p: Vector3) -> void:
	var d: Vector3 = p - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)


func _against() -> String:
	var out := ""
	for i in ember.get_slide_collision_count():
		var c: KinematicCollision3D = ember.get_slide_collision(i)
		if c.get_normal().y < 0.75:
			out += " [touched %s facing %s]" % [c.get_position(), c.get_normal()]
	return out


func _toward(p: Vector3, k: int = 700, near: float = 1.0) -> float:
	Input.action_press("move_forward")
	for i in k:
		_aim(p)
		await get_tree().physics_frame
		if _flat(p) < near:
			break
	_touched = _against()
	Input.action_release("move_forward")
	return _flat(p)


## Walks a line of [bearing, r]; true if she got to every one of them.
func _way(pts: Array, near: float = 1.0) -> bool:
	for q: Array in pts:
		var p: Vector3 = at(q[0], q[1], 0.0)
		var left: float = await _toward(p, 700, near)
		if left > near + 0.1:
			print("     stopped %.1f short of (%.1f, %.1f) at %s%s" % [left, q[0], q[1], ember.global_position, _touched])
			return false
	return true


func _press(a: String, hold: int = 3) -> void:
	Input.action_press(a)
	await _frames(hold)
	Input.action_release(a)
	await _frames(3)


func _use(want: String) -> bool:
	await _frames(4)
	if not GameState.prompt_text.contains(want):
		print("     wanted '%s', offered '%s' at %s (on screen '%s')" % [want, GameState.prompt_text, ember.global_position, GameState.message_text.left(60)])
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


## Goes up to somebody on foot from a couple of metres off, and talks.
func _talk(v: Villager, want: String = "") -> String:
	var to: Vector3 = v.global_position
	var best := Vector3.INF
	for k in 12:                                          # from whichever side is open
		var o := Vector3(sin(k * TAU / 12.0), 0, cos(k * TAU / 12.0)) * 2.2
		var from: Vector3 = to + o
		var q := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.45
		cap.height = 1.5
		q.shape = cap
		q.transform.origin = from + Vector3(0, 1.0, 0)
		q.collision_mask = 5
		if ember.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() and absf(main.area.height_at(from.x, from.z) - to.y) < 0.5:
			best = from
			break
	if best == Vector3.INF:
		print("     no room beside ", v.name)
		return ""
	await _put(best + Vector3(0, 0.3, 0))
	await _toward(to, 200, 1.5)
	var ok: bool = await _use(want if want != "" else v._inter.prompt)
	return await _read() if ok else ""


## Jumps, glides toward a place, lands.
func _fly(to: Vector3, k: int = 900, wings: bool = true) -> void:
	_aim(to)
	Input.action_press("move_forward")
	await _frames(4)
	Input.action_press("jump")
	var down := 0
	for i in k:
		if not wings and i > 8:
			Input.action_release("jump")
		if _flat(to) > 0.7:
			_aim(to)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		await get_tree().physics_frame
		down = down + 1 if ember.is_on_floor() else 0
		if i > 20 and down > 2:
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(8)


# ---------------------------------------------------------------- parts

func _part_build() -> void:
	var t: int = Time.get_ticks_msec()
	await _enter()
	print("     the city is entered in %d ms" % (Time.get_ticks_msec() - t))
	var old := 0
	var all := 0
	var space := town.get_world_3d().direct_space_state
	for i in range(-55, 56):
		for j in range(-55, 56):
			var p := Vector2(i, j) * 2.0
			if p.length() > L.OUT - 1.5 or p.length() > 54.0 and L.quarter(L.bearing(p.x, p.y)) == "":
				continue
			var y: float = town.height_at(p.x, p.y)
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 1.7, p.y), Vector3(p.x, y - 0.4, p.y), 1))
			if not hit.is_empty() and absf((hit["position"] as Vector3).y - y) < 0.3:
				all += 1
				old += 1 if p.length() < 54.0 else 0
	check("about three times the ground there was", all > old * 2.6, "%d m2 inside the old wall, %d in all" % [old * 4, all * 4])
	var names := {}
	for v in city.get_children():
		if v is Villager and not str(v.name).begins_with("Guest"):
			names[v.name] = true
	check("a dozen and more new people", names.size() >= 14, "%d: %s" % [names.size(), names.keys()])
	check("every house differs", city.tops.size() >= 30, "%d houses" % city.tops.size())
	check("the counts are honest", GameState.CAGES == SunreachSky.LIGHTS.filter(func(e: Array) -> bool: return str(e[0]).begins_with("freed_")).size() and GameState.CACHES == SunreachSky.LIGHTS.filter(func(e: Array) -> bool: return str(e[0]).begins_with("cache_")).size())


func _part_ways() -> void:
	await _enter()
	await _put(town.ground(0, -44) + Vector3(0, 0.3, 0), PI)
	check("north gate, out of the old town", await _way([[270.0, 58.0], [270.0, 61.5]]))
	check("the first stairs", await _way([[254.0, 60.8], [253.6, 62.9], [262.4, 62.9], [263.4, 63.0], [263.4, 67.5]]) and ember.global_position.y > 3.8, "%.1f" % ember.global_position.y)
	check("along the first terrace and up", await _way([[270.0, 69.0], [274.6, 69.6], [274.8, 75.5], [281.6, 75.4], [282.7, 75.6], [282.7, 80.2]]) and ember.global_position.y > 7.8, "%.1f" % ember.global_position.y)
	check("along the second and up", await _way([[276.0, 81.3], [267.0, 81.3], [266.0, 83.0], [265.4, 88.7], [259.0, 88.8], [257.9, 88.8], [257.9, 93.0]]) and ember.global_position.y > 11.8, "%.1f" % ember.global_position.y)
	check("to the star house", await _way([[266.0, 93.6], [271.0, 93.2]]))
	check("to the end of the hill", await _way([[285.0, 94.4], [300.0, 93.6], [307.0, 96.4]]))
	check("the west stairs too", await _way([[298.1, 94.2], [298.1, 88.4], [297.0, 88.3], [291.2, 88.3], [290.5, 82.6], [282.0, 81.3], [266.0, 81.3], [243.4, 81.3], [241.4, 80.6], [241.4, 75.4], [248.6, 75.4], [249.0, 69.4]]) and absf(ember.global_position.y - 4.0) < 0.4, "%.1f" % ember.global_position.y)
	await _put(at(284.8, 60.0), 0.0)
	check("round the wall to the Yards, and down the stairs", await _way([[298.0, 60.2], [312.0, 61.0], [319.6, 63.0], [319.8, 67.0], [319.8, 71.4], [320.6, 71.4], [327.4, 71.2]]) and ember.global_position.y < -2.6, "%.1f" % ember.global_position.y)
	check("through the Yards to the foundry and the kiln", await _way([[334.0, 74.6], [346.0, 84.6], [354.0, 84.4], [4.0, 85.4], [16.0, 86.0], [22.0, 87.5]]))
	check("up the ramp and in at the east gate", await _way([[8.0, 84.0], [0.0, 81.0], [0.0, 76.0], [0.0, 66.0], [0.0, 60.0], [0.0, 52.0]]) and ember.global_position.y > -0.6, "%.1f" % ember.global_position.y)
	check("the south-east stairs", await _way([[0.0, 60.0], [20.0, 61.2], [40.6, 62.4], [42.3, 66.0], [42.3, 69.6], [41.4, 69.7], [35.0, 70.2]]) and ember.global_position.y < -2.6, "%.1f" % ember.global_position.y)
	await _put(at(48.0, 60.0), 0.0)
	check("on into the Wash", await _way([[56.0, 59.4], [72.0, 59.4], [87.0, 61.0], [89.0, 70.0]]))
	check("over the stone bridge", await _way([[89.0, 74.0], [89.0, 80.0], [89.0, 88.0]]))
	check("to the dye yard and back over the footbridge", await _way([[96.0, 88.8], [104.0, 91.0], [100.5, 89.6], [100.5, 86.0], [100.5, 72.0]]))
	check("in at the south gate", await _way([[92.0, 66.0], [90.0, 59.0], [90.0, 50.0]]))


func _part_doors() -> void:
	await _enter()
	for d: Array in [["sr_star", 271.0, 91.6], ["sr_inn", 79.0, 69.8], ["sr_foundry", 354.4, 90.0], ["sr_dyer", 105.0, 97.0]]:
		await _put(at(d[1], d[2]))
		var it: Vector3 = city.step_out[d[0]][0]
		await _toward(it, 300, 0.7)
		var ok: bool = await _use(str(SunreachCity.DOORS[d[0]]))
		for i in 240:
			await _frames(1)
			if not main._busy and main.area_name == d[0]:
				break
		check("in at %s" % d[0], ok and main.area is SunreachRoom and ember.is_on_floor(), str(main.area_name))
		if main.area is SunreachRoom:
			var room: SunreachRoom = main.area
			var who: Villager = room.keeper
			check("  somebody is at home", who != null)
			if d[0] != "sr_inn":
				await _put(who.global_position + Vector3(0.2, 0.2, 1.7))
			else:
				await _put(Vector3(2.6, 0.2, -0.8))
			await _toward(who.global_position, 40, 1.2)
			check("  and talks", await _use("Talk") and (await _read()).length() > 20)
		if d[0] == "sr_inn":
			GameState.damage(2)
			await _put(Vector3(-1.1, 0.2, -2.0))
			check("  a bed until evening", await _use("bed") and (await _read()).contains("evening") and GameState.is_night() and GameState.whole())
			GameState.set_time(11.0)
			GameState.damage(1)
			await _put(Vector3(-2.7, 0.2, 0.4))
			await _toward(Vector3(-3.4, 0, -0.4), 60, 0.8)
			check("  and soup", await _use("soup") and (await _read()).contains("soup") and GameState.whole())
		await _put(Vector3(0, 0.2, main.area._size.z * 0.5 - 1.9))
		ok = await _use("Go outside")
		for i2 in 300:
			await _frames(1)
			if not main._busy and main.area is Town:
				break
		town = main.area as Town
		city = town.city if town else null
		check("  and out again onto the step", ok and town != null and _flat(it) < 1.5 and ember.is_on_floor(), "%.1f m off" % _flat(it))


func _part_letters() -> void:
	await _enter()
	check("Petra has five letters", (await _talk(city.folk.who["petra"])).contains("sleeps all day") and GameState.quest("letters") == 1)
	check("someone knows who that is", (await _talk(city.folk.who["tobias"])).contains("star house"))
	check("someone else knows Greta", (await _talk(city.folk.who["odger"])).contains("foundry"))
	check("and Lorcan", (await _talk(city.folk.who["amble"])).contains("second terrace"))
	check("and Rolf", (await _talk(city.folk.who["corwin"])).contains("barrel"))
	for id: String in ["lorcan", "rolf", "magda"]:
		check("%s gets a letter" % id, (await _talk(city.folk.who[id])) != "" and GameState.flag("sr_l_" + id))
	check("Petra counts", (await _talk(city.folk.who["petra"])).contains("2 to deliver") and GameState.quest("letters") == 1)
	for r: String in ["sr_star", "sr_foundry"]:
		await main.goto(r, true)
		await _put(main.area.keeper.global_position + Vector3(0.3, 0.2, 1.6))
		check("%s: the letter" % r, await _use("Talk") and (await _read()).length() > 30)
	check("all five", SunreachFolk.letters_left() == 0)
	await _enter()
	check("Petra pays, and gives the badge", (await _talk(city.folk.who["petra"])).contains("POST BADGE") and GameState.sunstones == 40 and GameState.flag("post_badge") and GameState.quest("letters") == 2)
	GameState.set_time(18.0)
	await _frames(60)
	var there: Array = city.folk.guests.filter(func(g: Villager) -> bool: return g.visible)
	check("in the evening the table is full", there.size() == 6 and not city.folk.who["abel"].visible, "%d guests" % there.size())
	GameState.damage(3)
	check("Abel has cake", (await _talk(city.folk.guests[0])).contains("85 years") and GameState.flag("sr_party") and GameState.whole())
	var g1: Villager = city.folk.guests[1]
	await _put(g1.global_position + (g1.global_position - city.folk.guests[4].global_position).normalized() * 1.3 + Vector3(0, 0.3, 0))
	var greta: String = (await _read()) if await _use("Talk") else ""
	check("the others say something", greta.contains("BELL"), greta)
	GameState.set_time(11.0)
	await _frames(60)
	check("in the morning it is cleared", not city.folk.guests[0].visible and city.folk.who["abel"].visible)


func _part_cloth() -> void:
	await _enter()
	check("nobody is on the tower before", not city.folk.who["wim_up"].visible and not city.folk._trail.visible and not city.red_cloth.visible)
	check("Sella has lost her cloth", (await _talk(city.folk.who["sella"])).contains("red cloth") and GameState.quest("redcloth") == 1)
	check("red drops are on the ground", city.folk._trail.visible)
	# the drops lie on the ground, and no two groups are so far apart that the way is lost
	var mm: MultiMesh = (city.folk._trail.get_child(0) as MultiMeshInstance3D).multimesh
	var bad := 0
	for i in mm.instance_count:
		var p: Vector3 = mm.get_instance_transform(i).origin
		var hit: Dictionary = town.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 0.5, 0), 1))
		if hit.is_empty() or absf((hit["position"] as Vector3).y - p.y) > 0.09:
			bad += 1
			if bad < 6:
				print("     a drop at bearing %.1f r %.1f y %.2f: %s" % [L.bearing(p.x, p.z), Vector2(p.x, p.z).length(), p.y, hit.get("position", "nothing")])
	check("every drop lies on something", bad == 0, "%d of %d do not" % [bad, mm.instance_count])
	# up the pigeon tower by its ledges
	await _put(at(302.0, 95.0), SunreachBuild.inward(L.polar(302.0, 95.0)) + PI)
	var top: float = L.LEVELS[3] + 4.86
	await _climb(at(302.0, 100.0), top)
	check("up the pigeon tower, ledge by ledge", ember.global_position.y > top - 0.3, "%.1f of %.1f" % [ember.global_position.y, top])
	await _toward(city.folk.who["wim_up"].global_position, 60, 1.1)
	check("Wim", await _use("Talk") and (await _read()).contains("wings") and GameState.flag("sr_wim"))
	check("he waits for her to go", city.folk.who["wim_up"].visible)
	await _put(at(290.0, 94.0))
	await _frames(60)
	check("then he is down in the yard", not city.folk.who["wim_up"].visible and city.folk.who["wim"].visible and city.red_cloth.visible)
	check("Sella is glad", (await _talk(city.folk.who["sella"])).contains("Wim") and GameState.shards == 1 and GameState.quest("redcloth") == 2)
	check("Wim is sorry", (await _talk(city.folk.who["wim"])).contains("sorry"))


## Straight at something, jumping whenever she stands still, pulling herself up whenever she hangs.
func _climb(to: Vector3, high: float) -> void:
	for tries in 14:
		if ember.global_position.y > high - 0.3 and ember.is_on_floor():
			break
		Input.action_press("move_forward")
		for i in 40:
			_aim(to)
			await get_tree().physics_frame
			if ember.velocity.length() < 0.4 and i > 6:
				break
		Input.action_press("jump")
		await _frames(6)
		Input.action_release("jump")
		for i2 in 60:
			_aim(to)
			await get_tree().physics_frame
			if ember._grab_mode == "hang" and ember._grab_t > 0.25:
				Input.action_press("jump")
				await _frames(3)
				Input.action_release("jump")
			if i2 > 20 and ember.is_on_floor() and ember._grab_mode == "":
				break
		Input.action_release("move_forward")
		await _frames(4)


func _part_finds() -> void:
	await _enter()
	# from the edge of the Steps down onto the water tower
	await _put(at(309.0, 97.5), 0.0)
	var tank: Vector3 = at(SunreachCity.TANK.x, SunreachCity.TANK.y, 7.8)
	await _fly(tank)
	check("a glide from the Steps lands on the water tower", ember.global_position.y > tank.y - 0.4 and _flat(tank) < 3.0, "%s, tower %s" % [ember.global_position, tank])
	if ember.global_position.y > tank.y - 0.4:
		await _toward(tank, 60, 1.5)
		check("the cage opens", await CageBlows.smash(ember) and GameState.flag("freed_sr_tower"))
		await _read()
		check("...on a shard", GameState.shards == 1)
	# under the boathouse's gate
	var in_: Vector3 = (city.bar_door.get_child(0) as Node3D).global_position
	var out_: Vector3 = in_ + (in_ - at(L.BOAT_A, 76.0, 0.0)) * 0.42
	await _put(at(105.0, 65.6))
	await _toward(out_, 120, 0.5)
	check("the boathouse is barred", await _use("Try the door") and (await _read()).contains("won't open"))
	await _put(at(L.BOAT_A, 85.0, 0.0) + Vector3(0, 3.0, 0))
	await _frames(50)
	check("the canal is deep enough to swim", ember.swimming)
	var mouth: Vector3 = at(L.BOAT_A, 80.6, 0.0)
	await _toward(mouth, 200, 0.6)
	Input.action_press("block")
	await _frames(70)
	Input.action_press("move_forward")
	for i in 300:
		_aim(at(L.BOAT_A, 71.0, 0.0))
		await get_tree().physics_frame
		if Vector2(ember.global_position.x, ember.global_position.z).length() < 74.6:
			break
	Input.action_release("block")
	Input.action_press("jump")
	await _frames(80)
	Input.action_release("jump")
	for i2 in 240:
		_aim(at(L.BOAT_A + 2.4, 71.0, 0.0))
		await get_tree().physics_frame
		if ember.is_on_floor() and not ember.swimming:
			break
	Input.action_release("move_forward")
	await _frames(20)

	check("under the water gate and up inside", not ember.swimming and Vector2(ember.global_position.x, ember.global_position.z).length() < 78.0 and ember.global_position.y > -0.3, str(ember.global_position))
	var box: Node3D = null
	for c in city.get_children():
		if c is WorldCache:
			box = c
	await _toward(box.global_position, 200, 1.5)
	check("the boatman's box", await _use("Open the cache") and GameState.flag("cache_sr_boat"))
	await _read()
	check("...shard and stones", GameState.shards == 2 and GameState.sunstones == 40, "%d, %d" % [GameState.shards, GameState.sunstones])
	var door: Vector3 = (city.bar_door.get_child(0) as Node3D).global_position
	await _toward(door + (at(L.BOAT_A, 75.0, 0.0) - door) * 0.3, 200, 0.6)
	await _toward(door, 100, 1.2)
	check("and out by the door", await _use("Go out"))
	await _frames(60)
	check("onto the quay", Vector2(ember.global_position.x, ember.global_position.z).length() < 68.4 and ember.is_on_floor() and not ember.frozen, str(ember.global_position))
	check("which stays open", await _use("Try the door"))
	await _frames(60)
	check("to go in again", Vector2(ember.global_position.x, ember.global_position.z).length() > 69.0 and ember.is_on_floor(), str(ember.global_position))


## Runs for a place, jumps where the roof ends, and catches the next one however it can.
func _hop(to: Vector3, wings: bool) -> void:
	var held := 0
	var pressed := 0
	Input.action_press("move_forward")
	for i in 600:
		_aim(to)
		await get_tree().physics_frame
		if OS.get_cmdline_user_args().has("trace") and i % 6 == 0:
			print("       ", i, " ", ember.global_position.snapped(Vector3.ONE * 0.01), " floor ", ember.is_on_floor(), " held ", held, " grab ", ember._grab_mode, " v ", ember.velocity.snapped(Vector3.ONE * 0.1))
		if ember._grab_mode == "hang":
			Input.action_release("jump")
			await _frames(14)
			await _press("jump")
			await _frames(30)
			held = 0
			continue
		if ember.is_on_floor():
			if held > 0:
				held += 1
				if held < 5:
					continue
				Input.action_release("jump")
				held = 0
				continue
			if absf(ember.global_position.y - to.y) < 0.7 and _flat(to) < 0.9:
				break
			var d: Vector3 = (to - ember.global_position) * Vector3(1, 0, 1)
			var ahead: Vector3 = ember.global_position + d.normalized() * 0.45 + Vector3(0, 0.3, 0)
			pressed = pressed + 1 if ember.is_on_wall() else 0
			var wall: bool = pressed > 14
			if wall or ember.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ahead, ahead - Vector3(0, 1.5, 0), 1, [ember.get_rid()])).is_empty():
				Input.action_press("jump")
				held = 1
		elif held > 0:
			held += 1
			if held > 9 and not wings or wings and _flat(to) < 0.6:
				Input.action_release("jump")
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(6)


func _roof(id: String, o: Vector3 = Vector3.ZERO) -> Vector3:
	var b: StaticBody3D = city.tops[id]
	return b.transform * (o + Vector3(0, float(b.get_meta("roof")), 0))


func _part_roofs() -> void:
	await _enter()
	check("Nettie makes her bet", (await _talk(city.folk.who["nettie"])).contains("seven red ribbons") and city.run.running)
	await _put(at(246.0, 95.0))
	await _toward(at(246.0, 92.3), 100, 0.6)
	# over the parapet onto the second terrace's roofs, along them, and down to the first terrace's
	for id: String in ["t2c", "t2b", "t2c", "t2d", "t2e", "t2f", "t1e", "t1d", "t1c", "t1b"]:
		var name_: String = id.get_slice(":", 0)
		var b: StaticBody3D = city.tops[name_]
		var chim: Vector3 = b.get_meta("chimney")
		var o := Vector3(0, 0, 0.8) if name_ != "t1d" else Vector3(0, -1.4, 2.2)      # (that one has a ridge: she takes it low, by the eaves)
		if name_ == "t2e":
			await _toward(city.high_bridge[0], 120, 0.4)
			await _hop(city.high_bridge[1], false)
		await _hop(_roof(name_, o), name_ in ["t2e", "t1e"])
		var c: Vector3 = b.transform * Vector3(chim.x, 0, chim.z + 1.0)
		if name_ in SunreachRun.CHIMNEYS:
			await _toward(c, 60, 0.6)
		print("     %-6s at %s (roof %.1f) ribbons %d %s" % [id, ember.global_position, _roof(name_).y, city.run.got, "" if city.run.running else "OVER"])
		if not city.run.running:
			break
	check("all seven ribbons without touching the street", GameState.flag("sr_run") and GameState.sunstones == 50, "%d" % city.run.got)
	await _read()
	check("again, for a little", (await _talk(city.folk.who["nettie"])).contains("again") and city.run.running)
	await _put(_roof("t2b", Vector3(0, 0.2, 0.6)))
	await _frames(10)
	await _put(at(243.8, 82.0))
	await _frames(20)
	check("the street ends it", not city.run.running)


func _part_canal() -> void:
	await _enter()
	var stuck: Array = []
	for a: float in [64.0, 69.0, 73.0, 79.0, 84.0, 92.6, 97.6, 104.0, 112.0]:
		for side: float in [-1.0, 1.0]:
			var mid: Vector3 = at(a, L.canal_r(a), 0.0)
			mid.y = L.WATER_Y - 0.8
			await _put(mid)
			await _frames(20)
			var to: Vector3 = at(a, city._quay_r(a, side) + side * 2.6, 0.0)
			await _toward(to, 420, 0.8)
			if ember._grab_mode == "hang":
				await _press("jump")
				await _frames(40)
				await _toward(to, 60, 0.8)
			if ember.swimming or _flat(to) > 1.2:
				stuck.append([a, side, ember.global_position])
	check("she can climb out anywhere, on both banks", stuck.is_empty(), str(stuck))
	check("no water on the street", town.water_level(at(89.0, 70.0)) == -INF and town.water_level(at(0.0, 80.0)) == -INF)


func _part_night() -> void:
	GameState.set_time(22.0)
	await main.goto("field", true)
	var f: Field = main.area
	GameState.clear_all_messages()
	var gate: Vector3 = f.ground(Field.TOWN_X - 4.2, 0.0)
	await _put(f.ground(Field.TOWN_X - 14.0, 0.0) + Vector3(0, 0.3, 0))
	await _toward(gate, 260, 0.5)
	await _frames(90)
	check("at night the gate is shut to her", main.area is Field)
	await _read()
	GameState.flags["post_badge"] = true
	await _put(f.ground(Field.TOWN_X - 14.0, 0.0) + Vector3(0, 0.3, 0))
	await _toward(gate, 260, 0.5)
	for i in 240:
		await _frames(1)
		if not main._busy and main.area is Town:
			break
	check("with the post badge it opens", main.area is Town, str(main.area_name))
	town = main.area as Town
	city = town.city
	GameState.flags["seen_sunreach"] = true
	await main.goto("sr_star", true)
	await _put(Vector3(0.3, 0.2, 2.2))
	await _toward(Vector3(0.1, 0, 0.6), 60, 0.9)
	check("the telescope shows what is still hidden", await _use("telescope") and (await _read()).contains("small light"))
	GameState.set_time(11.0)
	check("by day, only sky", await _use("telescope") and (await _read()).contains("come back at night"))
	for e: Array in SunreachSky.LIGHTS:
		GameState.flags[e[0]] = true
	GameState.set_time(22.0)
	check("nothing left, nothing shown", SunreachSky.look().contains("everything"))
	for e2: Array in SunreachSky.LIGHTS:
		GameState.flags.erase(e2[0])


## Out over the walls, along the cliffs, into the corners.
func _part_edges() -> void:
	await _enter()
	for a: float in [240.0, 272.0, 306.0]:
		await _put(at(a, 95.0, 8.0))
		await _fly(at(a, 125.0, 0.0), 500)
		check("nobody glides out over the north wall (%d)" % int(a), Vector2(ember.global_position.x, ember.global_position.z).length() < L.OUT + 3.0, str(ember.global_position))
		await _frames(20)
		check("  ...nor is left on top of it with no way down", ember.is_on_floor())
	for q: Array in [[313.5, 102.5], [48.0, 105.0], [52.6, 72.0], [126.4, 64.4], [233.6, 64.0], [233.6, 72.0], [308.6, 60.0], [234.0, 85.0], [234.0, 104.0], [308.0, 104.0]]:
		await _put(at(q[0], q[1]))
		var from: Vector3 = ember.global_position
		check("a corner is ground, and can be left (%.0f, %.0f)" % [q[0], q[1]], ember.is_on_floor() and (await _toward(at(q[0], q[1], 0.0) * 0.93, 90, 1.4)) < 3.0 or from.distance_to(ember.global_position) > 2.0, str(from))


func _part_keep() -> void:
	GameState.save_path = "user://test_sunreach.json"
	await _enter()
	for f: String in ["sr_l_magda", "sr_wim", "freed_sr_tower", "cache_sr_boat", "sr_boat_open", "post_badge", "sr_run"]:
		GameState.flags[f] = true
	GameState.flags["q_redcloth"] = 1
	GameState.flags["q_letters"] = 1
	GameState.save_game()
	GameState.new_game()
	check("the save comes back", GameState.load_game() and GameState.flag("post_badge") and GameState.quest("redcloth") == 1 and SunreachFolk.letters_left() == 4)
	await _enter()
	var cages := 0
	for c in city.get_children():
		if c is CagedPhoenix and is_instance_valid(c._bird) and c._bird != null:
			cages += 1
	check("what was found stays found", cages == 0 and city.folk.who["wim"].visible and not city.folk.who["wim_up"].visible and city.red_cloth.visible)
	check("Magda does not want a second letter", not (await _talk(city.folk.who["magda"])).contains("cleanest hands in the city"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path + ".bak"))
	GameState.save_path = GameState.SAVE_PATH


func _part_fps() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _enter()
	for s: Array in [["the west gate", Vector3(-40, 0.3, 0), -PI / 2], ["the square", Vector3(0, 0.3, 13), 0.0], ["the fair", Vector3(30, 0.3, 20), 1.0], ["the south-west yards", Vector3(-20, 0.3, 30), -0.5],
			["the first terrace", at(270.0, 69.0), 1.2], ["the top of the Steps, looking down", at(266.0, 92.8), PI], ["the Yards", at(0.0, 76.0), -1.2], ["the Wash, by the bridge", at(89.0, 70.0), 2.4]]:
		await _put(s[1])
		rig.yaw = s[2]
		rig.pitch = -0.15
		for i in 60:
			GameState.clear_all_messages()
			await get_tree().process_frame
		var t0: int = Time.get_ticks_usec()
		var n := 0
		while Time.get_ticks_usec() - t0 < 2000000:
			await get_tree().process_frame
			n += 1
		print("FPS  %-36s %6.1f   draws %d, objects %d; scripts %.2f ms, physics %.2f ms" % [s[0], n / 2.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])


# ---------------------------------------------------------------- pictures

func _snap(name_: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/sunreach_%s.png" % name_)
	print("saved ", name_)


func _still(name_: String, from: Vector3, to: Vector3, fov: float = 60.0) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	cam.far = 900.0
	add_child(cam)
	cam.look_at_from_position(from, to)
	cam.make_current()
	main.hud.visible = false
	ember.visible = false
	ember.frozen = true
	for i in 30:
		ember.global_position = from
		GameState.clear_all_messages()
		await get_tree().physics_frame
	await _snap(name_)
	ember.visible = true
	ember.frozen = false
	rig.camera.make_current()
	main.hud.visible = true
	cam.queue_free()


func _play(name_: String, p: Vector3, yaw: float, pitch: float = -0.14) -> void:
	await _put(p, yaw)
	for i in 40:
		rig.yaw = yaw + PI
		rig.pitch = pitch
		GameState.clear_all_messages()
		await get_tree().physics_frame
	await _snap(name_)


func _shots(args: PackedStringArray) -> void:
	_fresh()
	GameState.flags["q_redcloth"] = 1
	for a in args:
		if a.begins_with("hour="):
			GameState.set_time(float(a.substr(5)))
		elif a == "party":
			GameState.flags["q_letters"] = 2
			GameState.flags["q_redcloth"] = 2
			GameState.set_time(18.6)
	await _enter()
	var pre: String = "night_" if GameState.is_night() else ("eve_" if GameState.time_of_day > 17.0 else "")
	if args.has("party"):
		await _still("party", at(85.0, 68.6, 2.5), at(79.6, 71.4, 0.7), 58.0)
		return
	await _still(pre + "steps", at(270.0, 50.0, 0.0) + Vector3(0, 17.0, 0), at(270.0, 90.0, 0.0), 65.0)
	await _play(pre + "terrace", at(266.0, 69.2), SunreachBuild.inward(L.polar(266.0, 69.2)) + PI * 0.5 + 0.2)
	await _play(pre + "roofs", _roof("t2f", Vector3(0, 0.3, 1.0)), 0.9, -0.3)
	await _play(pre + "wash", at(87.4, 71.6), SunreachBuild.inward(L.polar(87.4, 71.6)) + PI + 0.6)
	await _still(pre + "canal", at(97.0, 74.6, 3.2), at(80.0, 82.0, 1.5))
	await _still(pre + "dyeyard", at(97.6, 87.4, 2.6), at(106.0, 98.0, 1.4))
	await _still(pre + "yards", at(309.6, 88.0, 5.0), at(4.0, 92.0, 1.0), 62.0)
	await _play(pre + "foundry", at(357.0, 84.0), SunreachBuild.inward(L.polar(357.0, 84.0)) + PI)
	await _still(pre + "pigeons", at(296.0, 94.6, 2.2), at(302.0, 100.0, 3.6))
	await _still(pre + "starhouse", at(265.6, 93.6, 2.4), at(271.0, 100.0, 5.0))


func _part_mouths() -> void:
	await _enter()
	var stairs: Array = [
		[[270.0, 69.0], [274.6, 69.6], [274.8, 75.5], [281.6, 75.4], [282.7, 75.6], [282.7, 80.2]],
		[[266.0, 83.0], [265.4, 88.7], [259.0, 88.8], [257.9, 88.8], [257.9, 93.0]],
		[[298.1, 94.2], [298.1, 88.4], [297.0, 88.3], [291.2, 88.3], [290.5, 82.6]],
		[[241.4, 80.6], [241.4, 75.4], [248.6, 75.4], [249.0, 69.4]]]
	var up := 0
	for s: int in stairs.size():
		for leg in range(0, (stairs[s] as Array).size() - 1):
			var a: Vector3 = at(stairs[s][leg][0], stairs[s][leg][1], 0.0)
			var b: Vector3 = at(stairs[s][leg + 1][0], stairs[s][leg + 1][1], 0.0)
			var side: Vector3 = Vector3(b.z - a.z, 0, a.x - b.x).normalized()
			for k in 13:
				var p: Vector3 = a + side * (k - 6) * 0.08
				await _put(Vector3(p.x, town.height_at(p.x, p.z) + 0.3, p.z))
				if await _toward(b, 300) < 1.1:
					up += 1
				else:
					print("     stair %d leg %d from %+.2f: stopped at %s%s" % [s, leg, (k - 6) * 0.08, ember.global_position, _touched])
	print("MOUTHS %d got there" % up)
