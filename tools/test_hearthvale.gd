extends Node
## Proof for the opening hour in Hearthvale: houses you can walk into, the shop, the economy, the courses,
## the well and the barrow under the hill, the pond, the north gate and the road to Northvale.
## Usage: ./godot --path . res://tools/test_hearthvale.tscn -- play [doors|shop|budget|courses|gate|people|well|roofs|pond|leaves|barrow|northvale ...]
## With no part named, everything runs. Never writes the real save.

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var passed := 0
var failed := 0


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var parts: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a != "play":
			parts.append(a)
	if parts.is_empty():
		parts = ["doors", "shop", "budget", "courses", "gate", "people", "well", "roofs", "pond", "river", "ring", "leaves", "barrow", "northvale"]
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	GameState.clear_all_messages()
	ember = main.player
	rig = main.rig
	GameState.time_scale = 0.0
	for p in parts:
		print("---- ", p)
		GameState.new_game()
		GameState.set_time(10.0)
		Barrow.arrival = "well"
		Village.arrival = ""
		await _go("village")
		await call("_part_" + p)
	print("==== %d passed, %d failed" % [passed, failed])
	get_tree().quit()


# ---------------------------------------------------------------- helpers

func check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS  " if ok else "FAIL  ", what, ("   [" + detail + "]") if detail != "" else "")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _go(area: String) -> void:
	GameState.clear_all_messages()
	await main.goto(area, true)
	await _frames(12)
	GameState.clear_all_messages()
	GameState.heal_full()


## Waits for a transition started by the game itself (a door, a gate, a fall) to finish.
func _arrive(area: String, max_frames: int = 240) -> bool:
	for i in max_frames:
		await get_tree().physics_frame
		if main.area_name == area and not main._busy:
			await _frames(6)
			GameState.clear_all_messages()
			return true
	return false


func _put(at: Vector3) -> void:
	ember.global_position = at
	ember.velocity = Vector3.ZERO


func _aim_at(to: Vector3) -> void:
	var d: Vector3 = to - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)


func _use(prompt: String, near: Vector3 = Vector3.INF) -> bool:
	var best: Interactable = null
	var best_d := 1e9
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it == null or not it.enabled or not it.is_inside_tree() or it.prompt != prompt:
			continue
		var d: float = 0.0 if near == Vector3.INF else it.global_position.distance_to(near)
		if d < best_d:
			best = it
			best_d = d
	if best == null:
		return false
	best.action.call()
	return true


func _xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _give(items: Array) -> void:
	for id: String in items:
		GameState.items[id] = true
	GameState.changed.emit()


func _works() -> VillageBuild:
	return (main.area as Village).works


func _say(v: Villager) -> String:
	GameState.clear_all_messages()
	v.talk()
	var t: String = GameState.message_text
	GameState.clear_all_messages()
	return t


## One jump with real inputs, the way a player makes it: a short run-up, jump at the edge, hold forward,
## let go of forward when she is about to overshoot. From standing on `from` (a top of radius from_r) to `to`.
## True if she ends up standing within to_r of `to`, at its height.
func _hop(from: Vector3, from_r: float, to: Vector3, to_r: float) -> bool:
	var dir := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	_put(from - dir * minf(from_r - 0.3, 0.7) + Vector3(0, 0.05, 0))
	await _frames(8)
	Input.action_press("move_forward")
	var jumped := false
	var ok := false
	var stood := 0
	for i in 170:
		_aim_at(Vector3(to.x, ember.global_position.y, to.z))
		await get_tree().physics_frame
		var along: float = (ember.global_position - from).dot(dir)
		var left: float = _xz(ember.global_position, to)
		var speed: float = Vector2(ember.velocity.x, ember.velocity.z).length()
		if not jumped and along >= from_r - 0.2:
			jumped = true
			Input.action_press("jump")
		elif jumped and i % 2 == 0:
			Input.action_release("jump")
		if jumped:
			# in the air she slows at about 11 m/s2 once the stick is let go
			if left < speed * speed / 22.0 + 0.1 or left < 0.12:
				Input.action_release("move_forward")
			elif left > speed * speed / 22.0 + 0.5:
				Input.action_press("move_forward")
		if jumped and ember.is_on_floor() and absf(ember.global_position.y - to.y) < 0.35 and left < to_r + 0.25:
			Input.action_release("move_forward")
			stood += 1
			if stood > 12:
				ok = true
				break
		if ember.global_position.y < minf(from.y, to.y) - 2.5:
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(4)
	return ok


## Hops along a chain of platforms: [[top centre, radius], ...]. Returns how many hops landed.
func _chain(stops: Array) -> int:
	var n := 0
	for i in stops.size() - 1:
		if await _hop(stops[i][0], float(stops[i][1]), stops[i + 1][0], float(stops[i + 1][1])):
			n += 1
		else:
			print("      hop %d failed: from %s to %s, ended at %s" % [i + 1, stops[i][0], stops[i + 1][0], ember.global_position])
			break
	return n


## Height of hut i's thatch (world y) at `r` metres from its middle.
func _roof_y(i: int, r: float) -> float:
	var s: float = float((Village.HUTS[i] as Array)[3])
	var c: Vector2 = VillageBuild.hut_centre(i)
	var base: float = main.area.height_at(c.x, c.y) - 0.15
	var prof: Array = VillageHomes.ROOFS[i]
	if prof.is_empty():              # the boat: ask the thing itself
		var hit: Dictionary = _ray(Vector3(c.x + r, base + 12.0, c.y), Vector3(c.x + r, base, c.y))
		return (hit["position"] as Vector3).y if not hit.is_empty() else base
	for k in prof.size() - 1:
		var r0: float = float(prof[k][1]) * s
		var r1: float = float(prof[k + 1][1]) * s
		if r <= r0 and r >= r1:
			return base + lerpf(float(prof[k][0]), float(prof[k + 1][0]), (r0 - r) / (r0 - r1)) * s
	return base + VillageHomes.EAVE * s


func _roof_pt(i: int, toward: Vector2, r: float) -> Vector3:
	var c: Vector2 = VillageBuild.hut_centre(i)
	var d: Vector2 = (toward - c).normalized()
	return Vector3(c.x + d.x * r, _roof_y(i, r), c.y + d.y * r)


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = [ember.get_rid()]
	return ember.get_world_3d().direct_space_state.intersect_ray(q)


## Bodies (other than the ground, Ember and `skip`) that a standing villager at `at` would be inside.
func _inside(at: Vector3, skip: Array = []) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.28
	q.shape = sh
	q.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.75, 0))
	q.collision_mask = 1
	var ex: Array[RID] = [ember.get_rid()]
	for s: CollisionObject3D in skip:
		ex.append(s.get_rid())
	q.exclude = ex
	var out: Array = []
	for hit: Dictionary in ember.get_world_3d().direct_space_state.intersect_shape(q, 8):
		var c: Node = hit["collider"]
		if c is Villager or c is TruePhoenix:
			continue
		out.append(c.name if c.name != "" else str(c))
	return out


# ---------------------------------------------------------------- doors

func _part_doors() -> void:
	for i: int in VillageBuild.HOUSES:
		var id: String = VillageBuild.HOUSES[i]
		await _go("village")
		var step: Array = VillageBuild.doorstep(i)
		var sp: Vector2 = step[0]
		var c: Vector2 = VillageBuild.hut_centre(i)
		var door := Vector3(c.x, main.area.height_at(c.x, c.y) + 1.0, c.y)
		_put(main.area.ground(sp.x, sp.y) + Vector3(0, 0.3, 0))
		await _frames(10)
		var near: Interactable = ember._nearest_interactable()
		var prompt: String = VillageBuild.DOOR_PROMPT[id]
		check("%s: the door offers \"%s\" from the doorstep" % [id, prompt], near != null and near.prompt == prompt, near.prompt if near else "nothing in reach")
		_use(prompt, door)
		var inside: bool = await _arrive(id)
		check("%s: the door leads inside" % id, inside and main.area is Interior and ember.global_position.length() < Interior.R, "area %s at %s" % [main.area_name, ember.global_position])
		if not inside:
			continue
		await _frames(30)
		var room: Interior = main.area
		check("%s: she stands on the floor inside, in front of the door" % id, ember.is_on_floor() and absf(ember.global_position.y) < 0.2 and ember.global_position.z > 2.0, "%s" % ember.global_position)
		var things := 0
		for n in get_tree().get_nodes_in_group("interactable"):
			if room.is_ancestor_of(n) and (n as Interactable).prompt != "Go outside":
				things += 1
		check("%s: there are things to read, use or talk to" % id, things >= 2, "%d" % things)
		near = ember._nearest_interactable()
		check("%s: the way out is in reach of where she came in" % id, near != null and near.prompt == "Go outside", near.prompt if near else "nothing")
		_use("Go outside")
		var out: bool = await _arrive("village")
		var d: float = _xz(ember.global_position, Vector3(sp.x, 0, sp.y))
		var facing: Vector3 = ember.global_basis.z
		var away := Vector3(sin(float(step[1])), 0, cos(float(step[1])))
		check("%s: going out puts her on that hut's doorstep, facing away from the door" % id, out and d < VillageBuild.OUT_OF_DOORS + 1.0 and facing.dot(away) > 0.9, "%.2f m from the step, facing dot %.2f" % [d, facing.dot(away)])
	# the house that stays shut
	await _go("village")
	var shut: Array = VillageBuild.doorstep(4)
	var p: Vector2 = shut[0]
	_put(main.area.ground(p.x, p.y) + Vector3(0, 0.3, 0))
	await _frames(10)
	var knock: Interactable = ember._nearest_interactable()
	check("the closed house: its door offers a note, not a way in", knock != null and knock.prompt == "Read the note", knock.prompt if knock else "nothing")
	if knock:
		knock.action.call()
	check("the closed house: the note, and nothing else", GameState.message_text.begins_with("We are out with the birds") and main.area_name == "village", GameState.message_text.left(40))
	GameState.clear_all_messages()
	# home: the bed and the savings
	await _go("home")
	var stones: int = GameState.sunstones
	_use("Open the chest")
	await _frames(5)
	check("home: the savings chest holds 10 sunstones", GameState.sunstones == stones + 10, "%d" % (GameState.sunstones - stones))
	await _go("village")
	await _go("home")
	check("home: the savings are not there a second time", not _use("Open the chest") and GameState.sunstones == stones + 10)
	GameState.set_time(23.0)
	GameState.hearts = 1
	_use("Sleep")
	check("home: sleeping at night wakes her in the morning with her hearts", not GameState.is_night() and GameState.hearts == GameState.max_hearts, "hour %.1f" % GameState.time_of_day)
	GameState.clear_all_messages()


# ---------------------------------------------------------------- the shop

func _key(code: Key, hold: int = 2) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(hold)


func _pad_press(button: JoyButton, hold: int = 2) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(hold)


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = get_viewport().get_final_transform() * at
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


## Opens the smith's shop the way a player does: standing at the counter, pressing the use button.
func _ask(x: float = 0.0) -> ShopMenu:
	_put(Vector3(x, 0.05, 0.35))
	await _frames(14)
	await _key(KEY_E)
	await _wait_real(0.4)
	return ShopMenu.current


## The menu counts real frames, not physics frames, and the game is paused while it is up.
func _wait_real(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


func _shut() -> void:
	for i in 90:
		if not ShopMenu.is_open() and not get_tree().paused:
			break
		await get_tree().process_frame
	await _frames(3)


func _choose(m: ShopMenu, id: String) -> void:
	for i in 12:
		if m.selected_id() == id:
			return
		await _key(KEY_DOWN)


func _part_shop() -> void:
	await _go("village")
	var orra_out := false
	for c in main.area.get_children():
		if c is Villager and (_say(c).begins_with("Smith Orra") or _say(c).contains("WINGSHIELD")):
			orra_out = true
	check("nobody sells a shield out of doors any more", not orra_out)
	var price: int = VillageBuild.SHIELD_PRICE
	GameState.sunstones = price - 1
	await _go("smithy")
	var shop: Interior = main.area
	check("the smith stands behind her counter", shop.keeper != null and shop.keeper.position.z < -1.0 and shop._shield_show.visible and not shop._sold_tag.visible)
	check("the Wingshield costs a good deal more than it did", price >= 40, "%d" % price)
	# from the door to the counter there is one prompt, and it is the shop
	var wrong: Array = []
	for x: float in [-2.4, -1.3, -0.3, 0.6, 1.2, 2.4]:
		_put(Vector3(x, 0.05, 0.35))
		await _frames(8)
		if GameState.prompt_text != Interior.SHOP_PROMPT:
			wrong.append("%.1f: %s" % [x, GameState.prompt_text])
	check("all along the counter the prompt is the shop, and nothing else", wrong.is_empty(), str(wrong))
	_put(Vector3(0, 0.05, 2.0))
	await _frames(8)
	check("three steps in from the door it is already offered", GameState.prompt_text == Interior.SHOP_PROMPT, GameState.prompt_text)
	var slate := false
	for it in get_tree().get_nodes_in_group("interactable"):
		slate = slate or (shop.is_ancestor_of(it) and (it as Interactable).prompt.contains("slate"))
	check("the slate no longer asks to be read", not slate)
	# open it
	var m: ShopMenu = await _ask()
	check("pressing use at the counter opens the shop menu", m != null and m.item_ids() == ["wingshield", "tea", "cake", "feed", "leave"], str(m.item_ids() if m else "nothing"))
	if m == null:
		return
	check("the world stands still while it is open", get_tree().paused)
	check("the shield is under her hand first", m.selected_id() == "wingshield" and m.state_of(0) == "poor")
	var at: Vector3 = ember.global_position
	Input.action_press("move_forward")
	await _wait_real(0.4)
	Input.action_release("move_forward")
	check("she does not walk while it is open", ember.global_position.distance_to(at) < 0.01)
	await _key(KEY_ENTER)
	check("one sunstone short: no sale, and she says the price", not GameState.has_item("wingshield") and GameState.sunstones == price - 1 and m.said.contains("when you have enough") and ShopMenu.is_open(), m.said.left(60))
	await _choose(m, "tea")
	await _key(KEY_ENTER)
	check("whole and well, she is not sold tea", GameState.sunstones == price - 1 and m.state_of(1) == "no" and m.said.contains("not hurt"), m.said)
	# leaving with the key that is also a jump: nothing leaks
	await _choose(m, "leave")
	await _key(KEY_SPACE, 6)
	await _shut()
	var hopped := false
	for i in 25:
		await get_tree().physics_frame
		hopped = hopped or ember.velocity.y > 0.5 or not ember.is_on_floor()
	check("Leave, chosen with the jump key, closes it and does not make her jump", not ShopMenu.is_open() and not get_tree().paused and not hopped and GameState.message_text == "")
	m = await _ask(-2.0)
	await _key(KEY_ESCAPE, 6)
	await _shut()
	check("Esc leaves, and does not open the pause menu", not ShopMenu.is_open() and not main.hud.pause_open and not get_tree().paused)
	# with the price in hand
	GameState.add_sunstones(1)
	m = await _ask()
	await _click(m._rects[0].get_center())
	await _shut()
	var line: String = GameState.message_text
	check("with the price in hand a click buys the shield", GameState.has_item("wingshield") and GameState.sunstones == 0 and line.contains("WINGSHIELD"), line.left(40))
	check("the tutorial names buttons by token, not by key", line.contains("{block}") and not line.contains("Shift"))
	check("the click that bought it is not a swing", ember._attack < 0.0)
	check("the shield is gone from the stand and marked sold", not shop._shield_show.visible and shop._sold_tag.visible)
	GameState.clear_all_messages()
	await _frames(20)
	m = await _ask()
	check("afterwards the shield is marked sold and the next thing is chosen", m.state_of(0) == "sold" and m.selected_id() == "tea" and m.said.contains("How can I help"), m.said.left(60))
	GameState.add_sunstones(80)
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	check("it cannot be bought twice", GameState.sunstones == 80 and m.said.contains("SOLD"))
	await _key(KEY_ESCAPE, 4)
	await _shut()
	# hurt: tea and cake, by controller
	GameState.sunstones = 10
	GameState.max_hearts = 4
	GameState.hearts = 1
	GameState.chips = 2
	_put(Vector3(0.6, 0.05, 0.35))
	await _frames(14)
	await _pad_press(JOY_BUTTON_Y)
	await _wait_real(0.4)
	m = ShopMenu.current
	check("a controller opens it too", m != null and GameState.pad_active)
	if m != null:
		await _pad_press(JOY_BUTTON_DPAD_DOWN)
		check("the D-pad moves down the list", m.selected_id() == "cake", m.selected_id())
		await _pad_press(JOY_BUTTON_A)
		check("a griddle cake is 2 and mends one heart", GameState.sunstones == 8 and GameState.hearts == 2 and GameState.chips == 2, "%d stones, %d hearts less %d quarters" % [GameState.sunstones, GameState.hearts, GameState.chips])
		await _pad_press(JOY_BUTTON_DPAD_UP)
		await _pad_press(JOY_BUTTON_A)
		check("forge-tea is 5 and mends them all, and the shop stays open", GameState.whole() and GameState.sunstones == 3 and ShopMenu.is_open())
		check("phoenix feed is only sold to those who need it", m.state_of(3) == "no")
		TruePhoenix.strikes = 2
		await _pad_press(JOY_BUTTON_DPAD_DOWN)
		await _pad_press(JOY_BUTTON_DPAD_DOWN)
		await _pad_press(JOY_BUTTON_A)
		check("...and then it is 3, and the birds let it go", GameState.sunstones == 0 and TruePhoenix.strikes == 0, "%d" % GameState.sunstones)
		GameState.items["wand"] = true
		await _pad_press(JOY_BUTTON_B, 6)
		await _shut()
		await _frames(20)
		check("B leaves, and does not set off the wand", not ShopMenu.is_open() and ember._charge <= 0.0 and ember._flare_cd <= 0.0)
		GameState.items.erase("wand")
	await _key(KEY_SHIFT)
	await _go("village")
	await _go("smithy")
	shop = main.area
	check("coming back later, the stand is still empty", not shop._shield_show.visible and shop._sold_tag.visible)
	shop.keeper.talk()
	await _frames(2)
	check("talking to Orra herself opens the same menu", ShopMenu.is_open())
	if ShopMenu.is_open():
		ShopMenu.current.leave()
	await _shut()


# ---------------------------------------------------------------- the economy

func _part_budget() -> void:
	await _go("village")
	var w: VillageBuild = _works()
	var by_tag: Dictionary = {}
	var total := 0
	for s: Array in w.stones:
		by_tag[s[3]] = int(by_tag.get(s[3], 0)) + int(s[1])
		if str(s[3]) != "far":
			total += int(s[1])
	var indoors := 0
	for id: String in Interior.IDS:
		var room := Interior.new(id)
		for s2: Array in room.stones:
			indoors += int(s2[1])
		room.free()
	var barrow := Barrow.new()
	var under := 0
	for s3: Array in barrow.stones:
		under += int(s3[1])
	barrow.free()
	var easy: int = int(by_tag.get("ground", 0)) + int(by_tag.get("behind", 0)) + int(by_tag.get("hill", 0)) + int(by_tag.get("bridge", 0)) + int(by_tag.get("pond", 0)) + indoors
	var courses: int = int(by_tag.get("course_pond", 0)) + int(by_tag.get("course_roofs", 0)) + int(by_tag.get("course_roost", 0)) + int(by_tag.get("roofs", 0)) + int(by_tag.get("roost", 0))
	print("     sunstones in Hearthvale: outdoors %d (%s), indoors %d, in the barrow %d" % [total, by_tag, indoors, under])
	print("     on foot, no jumping: %d.  up on the courses: %d.  the shield: %d" % [easy, courses, VillageBuild.SHIELD_PRICE])
	check("walking about Hearthvale and its houses pays for the shield by itself", easy >= VillageBuild.SHIELD_PRICE, "%d of %d" % [easy, VillageBuild.SHIELD_PRICE])
	check("so do the three courses, without the rest", courses >= VillageBuild.SHIELD_PRICE, "%d" % courses)
	check("but it is not handed over: the stones in plain sight on the ground fall well short", int(by_tag.get("ground", 0)) < VillageBuild.SHIELD_PRICE / 2, "%d" % int(by_tag.get("ground", 0)))
	# every one of them can actually be picked up where it lies, and only once
	var got := 0
	var before: int = GameState.sunstones
	for s4: Array in w.stones:
		_put(s4[2] as Vector3 + Vector3(0, 0.1, 0))
		await _frames(3)
	got = GameState.sunstones - before
	check("every outdoor sunstone is picked up by standing where it is", got == total + int(by_tag.get("far", 0)), "%d of %d" % [got, total + int(by_tag.get("far", 0))])
	await _go("village")
	var left := 0
	for c in main.area.get_children():
		if c is Sunstone:
			left += 1
	check("a sunstone once taken is not there when she comes back", left == 0, "%d back" % left)
	check("sunstones come in more than one size", Sunstone.TIERS.has(5) and Sunstone.TIERS.has(20))


# ---------------------------------------------------------------- the courses (real inputs, one hop at a time)

func _part_courses() -> void:
	await _go("village")
	var v: Village = main.area
	var w: VillageBuild = _works()
	# the pond: bank, three posts, the rock
	var c: Vector2 = Village.POND
	var wy: float = VillageBuild.WATER_Y
	var bank := Vector3(c.x + 0.9, v.height_at(c.x + 0.9, c.y + 7.0), c.y + 7.0)
	var posts: Array = [[bank, 1.2], [Vector3(c.x + 0.8, wy + 0.3, c.y + 5.0), 0.45], [Vector3(c.x - 0.6, wy + 0.55, c.y + 2.9), 0.45], [Vector3(c.x + 1.5, wy + 0.8, c.y + 1.0), 0.45], [Vector3(c.x - 0.4, wy + 1.05, c.y - 1.6), 1.25]]
	var stones: int = GameState.sunstones
	var n: int = await _chain(posts)
	await _frames(10)
	check("pond: bank, post, post, post, rock - four hops with real inputs", n == 4, "%d of 4" % n)
	check("pond: the rock holds a 20", GameState.sunstones - stones == 20, "%d" % (GameState.sunstones - stones))
	_put(Vector3(c.x + 3.0, VillageBuild.POND_BED + 0.2, c.y - 2.5))
	await _frames(20)
	Input.action_press("jump")
	var peak: float = -9.0
	for i in 50:
		await get_tree().physics_frame
		peak = maxf(peak, ember.global_position.y)
		if i == 2:
			Input.action_release("jump")
	check("pond: the rock and the far posts cannot be jumped onto out of the water", peak < wy + 0.5, "the best she does is %.2f above the surface" % (peak - wy))
	# the roofs: crates, Ember's thatch, three perches, the far roof, its crown
	stones = GameState.sunstones
	var c0: Vector2 = VillageBuild.hut_centre(0)
	var c4: Vector2 = VillageBuild.hut_centre(4)
	var up := Vector2(sin(-2.0), cos(-2.0))
	var tops: Array[Vector3] = w.crate_tops(0, -2.0)
	var g: Vector3 = v.ground(tops[0].x + up.x * 1.6, tops[0].z + up.y * 1.6)
	var stack: Array = [[g, 1.0], [tops[0], 0.48], [tops[1], 0.46], [tops[2], 0.45], [_roof_pt(0, Vector2(tops[2].x, tops[2].z), 3.35), 0.9]]
	check("roofs: the eaves cannot be jumped onto from the ground without the crates", _roof_y(0, 3.9) - g.y > 2.2, "%.2f m up" % (_roof_y(0, 3.9) - g.y))
	n = await _chain(stack)
	check("roofs: ground, three piles of crates, thatch - four hops put her on her own roof", n == 4, "%d of 4" % n)
	# over the crown and down the far side to the eaves
	var crown := Vector3(c0.x, _roof_y(0, 0.06), c0.y)
	Input.action_press("move_forward")
	for i in 200:
		_aim_at(crown)
		await get_tree().physics_frame
		if _xz(ember.global_position, crown) < 0.5:
			break
	Input.action_release("move_forward")
	await _frames(5)
	check("roofs: the thatch can be run up to its crown (a 5 is there)", ember.global_position.y > crown.y - 0.9 and GameState.sunstones - stones == 5, "y %.2f of %.2f, stones %d" % [ember.global_position.y, crown.y, GameState.sunstones - stones])
	var u: Vector2 = (c4 - c0).normalized()
	var side := Vector2(-u.y, u.x)
	var be: Vector2 = c0 + u * (VillageBuild.BOARD_END - 0.6)
	var run: Array = [[Vector3(be.x, v.height_at(c0.x, c0.y) + VillageBuild.BOARD_TOP, be.y), 0.6]]
	for e: Array in VillageBuild.PERCHES:
		var q: Vector2 = c0 + u * float(e[0]) + side * float(e[1])
		run.append([Vector3(q.x, v.height_at(q.x, q.y) + float(e[2]), q.y), 0.58])
	var last: Vector3 = run[3][0]
	run.append([_roof_pt(4, Vector2(last.x, last.z), 3.5), 1.0])
	n = await _chain(run)
	check("roofs: springboard, perch, perch, perch, the far thatch - four hops", n == 4, "%d of 4" % n)
	var crown4 := Vector3(c4.x, _roof_y(4, 0.06), c4.y)
	Input.action_press("move_forward")
	for i in 200:
		_aim_at(crown4)
		await get_tree().physics_frame
		if _xz(ember.global_position, crown4) < 0.5:
			break
	Input.action_release("move_forward")
	await _frames(5)
	check("roofs: the run ends at a 20 on the far crown", GameState.sunstones - stones == 26, "%d (5 + 1 + 20)" % (GameState.sunstones - stones))
	# the Roost: six shelves round the trunk
	stones = GameState.sunstones
	var base: Vector3 = v.ground(Village.ROOST.x, Village.ROOST.y)
	var first := Vector3(sin(-1.6) * 5.6, 0, cos(-1.6) * 5.6)
	var climb: Array = [[base + first, 1.2]]
	for k in 6:
		var a: float = -1.6 - k * 0.85
		climb.append([base + Vector3(sin(a) * 3.3, 0.85 * (k + 1), cos(a) * 3.3), 0.85 if k < 5 else 1.25])
	n = await _chain(climb)
	await _frames(10)
	check("Roost: six shelves, six hops, and a 20 at the top", n == 6 and GameState.sunstones - stones == 20, "%d of 6, %d stones" % [n, GameState.sunstones - stones])
	var side_a: float = -1.6 - 3.0 * 0.85
	var perch := Vector3(Village.ROOST.x + sin(side_a) * 5.9, base.y + 3.75, Village.ROOST.y + cos(side_a) * 5.9)
	var ok: bool = await _hop(climb[4][0], 0.85, perch, 0.6)
	check("Roost: the bird-table out from the fourth shelf can be reached (a 5)", ok and GameState.sunstones - stones == 25, "%d" % (GameState.sunstones - stones))
	check("the three courses together", w.stones.size() > 0)


# ---------------------------------------------------------------- the north gate

func _part_gate() -> void:
	await _go("village")
	var v: Village = main.area
	var w: VillageBuild = _works()
	var gz: float = VillageBuild.GATE_Z
	var v_rise: float = v.height_at(12.0, gz) - v.height_at(0.0, gz)
	check("a gate stands across the north road, shut, with the watchman beside it", w.gate != null and not w.gate.is_open and w.brandt != null and _xz(w.brandt.position, w.gate.position) < 4.5)
	# she cannot walk through it
	_put(v.ground(0.0, gz + 4.0) + Vector3(0, 0.3, 0))
	await _frames(10)
	Input.action_press("move_forward")
	for i in 160:
		_aim_at(Vector3(0, 0, gz - 10.0))
		await get_tree().physics_frame
	Input.action_release("move_forward")
	check("unarmed: the shut gate stops her (real inputs)", main.area_name == "village" and ember.global_position.z > gz, "z %.1f, gate at %.1f" % [ember.global_position.z, gz])
	for dx: float in [-7.0, 7.0]:
		_put(v.ground(dx, gz + 4.0) + Vector3(0, 0.3, 0))
		await _frames(5)
		Input.action_press("move_forward")
		for i in 160:
			_aim_at(Vector3(dx * 0.6, 0, gz - 12.0))
			await get_tree().physics_frame
		Input.action_release("move_forward")
		check("unarmed: nor is there a way round it (%s side)" % ("west" if dx < 0.0 else "east"), main.area_name == "village" and ember.global_position.z > gz - 2.4, "reached z %.1f" % ember.global_position.z)
	GameState.clear_all_messages()
	_put(v.ground(0.0, gz - 4.0) + Vector3(0, 0.3, 0))
	await _frames(20)
	check("unarmed: even past the gate she is turned back", main.area_name == "village" and GameState.message_text.contains("can't let you out") and ember.global_position.z > gz, GameState.message_text.left(40))
	GameState.clear_all_messages()
	check("the watchman says what she needs, and no more", _say(w.brandt).contains("a blade and a shield") and GameState.flag("told_arms") and not _say(w.brandt).contains("Orra") and not _say(w.brandt).contains("shrine"))
	check("...and now Flick may say it too, and so does the goal", GameState.hint().contains("a blade and a shield") and GameState.objective.contains("a blade and a shield"), GameState.objective)
	_give(["emberblade"])
	await _frames(40)
	check("a blade alone: still shut, and he asks for a shield", not w.gate.is_open and _say(w.brandt).contains("without a shield"), _say(w.brandt).left(50))
	_put(v.ground(0.0, gz - 4.0) + Vector3(0, 0.3, 0))
	await _frames(20)
	check("a blade alone: turned back", main.area_name == "village")
	GameState.clear_all_messages()
	GameState.items = {"wingshield": true}
	await _frames(40)
	check("a shield alone: still shut", not w.gate.is_open and _say(w.brandt).contains("blade"))
	_give(["emberblade"])
	_put(v.ground(0.6, gz + 4.6) + Vector3(0, 0.3, 0))
	await _frames(60)
	check("blade and shield: nothing happens until she talks to him", GameState.message_text == "" and not w.gate.is_open and not ember.frozen, GameState.message_text.left(40))
	_works()._refused = 0.0
	_put(v.ground(0.0, gz - 4.0) + Vector3(0, 0.3, 0))
	await _frames(20)
	check("blade and shield, not yet told: the gate won't open", main.area_name == "village" and GameState.message_text == "It won't open." and not w.gate.is_open, GameState.message_text.left(40))
	GameState.clear_all_messages()
	_put(v.ground(1.6, gz + 4.2) + Vector3(0, 0.3, 0))
	await _frames(10)
	w.brandt.talk()
	check("blade and shield: talked to, Brandt has something to say about it", GameState.message_text.begins_with("Watchman Brandt") and GameState.message_text.contains("open the gate") and not w.gate.is_open, GameState.message_text.left(60))
	await _frames(30)
	check("...and waits while she reads it", not ember.frozen and not w.gate.is_open)
	GameState.clear_all_messages()
	await _frames(20)
	check("she stands and watches while he opens it", ember.frozen and not main.rig.camera.current)
	for i in 700:
		await get_tree().physics_frame
		if not ember.frozen:
			break
	check("then she is free again, behind her own camera", not ember.frozen and main.rig.camera.current and GameState.flag("gate_opened"))
	await _frames(20)
	check("blade and shield: the gate swings open", w.gate.is_open and absf(w.gate._leaves[0].rotation.y) > 1.5)
	_put(v.ground(0.0, gz + 4.0) + Vector3(0, 0.3, 0))
	await _frames(10)
	Input.action_press("move_forward")
	for i in 200:
		_aim_at(Vector3(0, 0, gz - 10.0))
		await get_tree().physics_frame
		if main.area_name == "hollow":
			break
	Input.action_release("move_forward")
	var there: bool = await _arrive("hollow")
	var m: Meadow = main.area as Meadow
	check("armed: walking north through the gate leads to Northvale", there and m != null)
	if m == null:
		return
	var ngz: float = Meadow.GATE_Z
	check("she arrives just inside Northvale's gate, walking away from it", ember.global_position.z < ngz and ngz - ember.global_position.z < 6.0 and absf(ember.global_position.x) < 1.5 and ember.global_basis.z.z < -0.9, "%s" % ember.global_position)
	var gates := 0
	for ch in m.get_children():
		if ch is TrailGate and absf((ch as TrailGate).position.z - ngz) < 0.5 and (ch as TrailGate).is_open:
			gates += 1
	check("the same gate stands behind her as the one she walked through", gates == 1)
	check("both sides are in a pass: the ground rises steeply either side of each gate", m.height_at(12.0, ngz) - m.height_at(0.0, ngz) > 4.0 and v_rise > 4.0, "northvale %.1f m, hearthvale %.1f m" % [m.height_at(12.0, ngz) - m.height_at(0.0, ngz), v_rise])
	var signs := 0
	for n in get_tree().get_nodes_in_group("interactable"):
		if (n as Interactable).prompt == "Read the sign" and absf((n as Node3D).global_position.z - ngz) < 9.0:
			signs += 1
	check("a signpost by Northvale's gate says where it goes", signs >= 1)
	# and back
	Input.action_press("move_forward")
	for i in 200:
		_aim_at(Vector3(0, 0, ngz + 10.0))
		await get_tree().physics_frame
		if main.area_name == "village":
			break
	Input.action_release("move_forward")
	var home: bool = await _arrive("village")
	check("walking back south through it comes out of Hearthvale's gate, facing the village", home and ember.global_position.z > gz and ember.global_position.z - gz < 6.0 and ember.global_basis.z.z > 0.9, "%s" % ember.global_position)
	signs = 0
	for n in get_tree().get_nodes_in_group("interactable"):
		if (n as Interactable).prompt == "Read the sign" and absf((n as Node3D).global_position.z - gz) < 9.0:
			signs += 1
	check("a signpost by Hearthvale's gate too", signs >= 1)
	# saved and read back, the gate he opened stays open
	var real_path: String = GameState.save_path
	GameState.save_path = "user://test_hearthvale_gate_%d.json" % OS.get_process_id()
	GameState.save_game()
	GameState.flags.erase("gate_opened")
	var read_back: bool = GameState.load_game()
	for ext: String in ["", ".bak", ".new"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path + ext))
	GameState.save_path = real_path
	check("the gate he opened stays open in the save", read_back and GameState.flag("gate_opened") and _works().gate_open() and _works().gate.is_open)


# ---------------------------------------------------------------- nobody stands inside anything

func _part_people() -> void:
	_give(["emberblade", "wingshield"])
	await _go("village")
	await _frames(30)
	var v: Village = main.area
	var bad: Array = []
	var spots := 0
	for c in v.get_children():
		if not c is Villager:
			continue
		var who: Villager = c
		if who.seat_h > 0.0:
			continue                     # (somebody sitting is meant to be on a bench: see Granny Iseult below)
		# (not by talking to the watchman: with a blade and a shield that is what opens the gate, and walks her over to it)
		var name_: String = "Watchman Brandt" if who.name == "Brandt" else _say(who).get_slice(":", 0).left(24)
		var points: Array = []
		if who.routine.is_empty():
			points.append(Vector2(who.position.x, who.position.z))
		for r: Array in who.routine:
			var p: Vector2 = r[1]
			points.append(p)
			if who.wander_radius > 0.0 and float(r[0]) > 5.0 and float(r[0]) < 18.0:
				for k in 16:
					for f: float in [0.35, 0.7, 1.0]:
						points.append(p + Vector2(sin(TAU * k / 16.0), cos(TAU * k / 16.0)) * who.wander_radius * f)
		for q: Vector2 in points:
			spots += 1
			var hits: Array = _inside(Vector3(q.x, v.height_at(q.x, q.y), q.y), [who])
			if not hits.is_empty():
				bad.append("%s at (%.1f, %.1f) is inside %s" % [name_, q.x, q.y, hits])
	for b: String in bad:
		print("      ", b)
	check("no villager's place to stand, walk to or play in is inside a prop (%d places)" % spots, bad.is_empty() and spots > 40, "%d bad" % bad.size())
	var wv: WorldVillage = v.get_node("WorldVillage")
	# (the owner, 2027-01-01: she says "come and sit with me", so she sits on it, and there is room beside her)
	var seat: Seat = null
	for n: Node in v.find_children("Seat", "Seat", true, false):
		if seat == null or _xz((n as Node3D).global_position, v.ground(29.0, 20.0)) < _xz(seat.global_position, v.ground(29.0, 20.0)):
			seat = n
	var hips: Vector3 = wv.granny.global_transform * Vector3(0, 0, -0.27) if wv.granny != null else Vector3.ZERO
	check("Granny Iseult sits on her bench, over its seat, with room beside her for Ember", wv.granny != null and wv.granny.seat_h > 0.0 and seat != null and _xz(hips, v.ground(29.0, 20.0)) < 0.55 and seat.taken.size() == 1 and seat.enabled, "%.2f m from the bench's middle" % _xz(hips, v.ground(29.0, 20.0)))
	if seat != null and wv.granny != null:
		# with real inputs: the use button at the free half sits her down beside Granny, it talks to Granny from there, and a step gets her up
		var bench: Node3D = seat.get_parent()
		GameState.clear_all_messages()
		ember.global_position = bench.to_global(Vector3(-0.42, 0.05, 0.8))
		ember.velocity = Vector3.ZERO
		await _frames(12)
		var asked: String = GameState.prompt_text
		Input.action_press("interact")
		await _frames(2)
		Input.action_release("interact")
		await _frames(50)
		var sat: bool = seat.sitting() and ember.frozen
		var beside: float = _xz(ember.global_position, wv.granny.global_position)
		Input.action_press("interact")
		await _frames(2)
		Input.action_release("interact")
		await _frames(8)
		var said: String = GameState.message_text
		check("the use button at the bench (\"%s\") sits her down beside Granny, and from there she can talk to her" % asked, asked == "Sit" and sat and beside > 0.6 and beside < 1.1 and said.begins_with("Granny Iseult") and seat.sitting(), "sitting %s, %.2f m from her, said '%s'" % [sat, beside, said.left(30)])
		GameState.clear_all_messages()
		await _frames(15)
		_aim_at(bench.to_global(Vector3(-0.42, 0.0, 4.0)))
		Input.action_press("move_forward")
		await _frames(70)
		Input.action_release("move_forward")
		await _frames(5)
		check("a step gets her up and she walks off", not seat.sitting() and not ember.frozen and _xz(ember.global_position, bench.global_position) > 0.9, "sitting %s, frozen %s" % [seat.sitting(), ember.frozen])


# ---------------------------------------------------------------- the well

func _part_well() -> void:
	await _go("village")
	var v: Village = main.area
	var c: Vector2 = VillageBuild.WELL
	var gy: float = v.height_at(c.x, c.y)
	_put(Vector3(c.x + 1.04, gy + 1.6, c.y))
	await _frames(40)
	check("the well's rim can be stood on", ember.is_on_floor() and absf(ember.global_position.y - (gy + 0.86)) < 0.12 and main.area_name == "village", "y %.2f, rim %.2f" % [ember.global_position.y, gy + 0.86])
	var hit: Dictionary = _ray(Vector3(c.x + 3.0, gy + 0.5, c.y), Vector3(c.x, gy + 0.5, c.y))
	check("the wall stops her from outside", not hit.is_empty() and absf((hit["position"] as Vector3).x - (c.x + 1.27)) < 0.2, "%s" % hit.get("position", "nothing"))
	var down: Dictionary = _ray(Vector3(c.x, gy + 2.0, c.y), Vector3(c.x, gy - 8.0, c.y))
	check("the middle is a hole: nothing under it for eight metres", down.is_empty(), "%s" % down.get("position", ""))
	hit = _ray(Vector3(c.x + 2.0, gy + 2.0, c.y + 0.3), Vector3(c.x + 2.0, gy - 3.0, c.y + 0.3))
	check("the ground round the shaft is paved over, not open", not hit.is_empty() and absf((hit["position"] as Vector3).y - gy) < 0.2)
	# walk off the rim into it, with real inputs
	_put(Vector3(c.x + 1.04, gy + 0.9, c.y))
	await _frames(15)
	Input.action_press("move_forward")
	var fell := false
	for i in 240:
		_aim_at(Vector3(c.x, ember.global_position.y, c.y))
		await get_tree().physics_frame
		if _xz(ember.global_position, Vector3(c.x, 0, c.y)) < 0.25:
			Input.action_release("move_forward")
		if main.area_name == "barrow" or main._busy:
			fell = true
			break
	Input.action_release("move_forward")
	var under: bool = await _arrive("barrow")
	check("stepping off the rim drops her down the shaft, into the barrow", fell and under and main.area is Barrow)
	await _frames(40)
	check("she lands at the bottom of the well, on her feet", ember.is_on_floor() and absf(ember.global_position.y) < 0.2 and _xz(ember.global_position, Vector3(0, 0, 1)) < 2.0 and GameState.hearts == GameState.max_hearts, "%s" % ember.global_position)
	_use("Climb the rope")
	var up: bool = await _arrive("village")
	check("the rope goes back up: she comes out beside the well", up and _xz(ember.global_position, Vector3(c.x, 0, c.y)) < 4.5 and _xz(ember.global_position, Vector3(c.x, 0, c.y)) > 2.0, "%.1f m from it" % _xz(ember.global_position, Vector3(c.x, 0, c.y)))


# ---------------------------------------------------------------- roofs, eaves, washing lines

func _part_roofs() -> void:
	await _go("village")
	var v: Village = main.area
	for i in Village.HUTS.size():
		var s: float = float((Village.HUTS[i] as Array)[3])
		var c: Vector2 = VillageBuild.hut_centre(i)
		var gy: float = v.height_at(c.x, c.y)
		_put(Vector3(c.x + 2.0 * s, gy + 8.0, c.y))
		await _frames(70)
		var want: float = _roof_y(i, 2.0 * s)
		var stood: bool = ember.is_on_floor() and absf(ember.global_position.y - want) < 0.3
		var yaw: float = float((Village.HUTS[i] as Array)[2])
		var out := Vector3(sin(yaw), 0, cos(yaw))
		var mid := Vector3(c.x, gy + (VillageHomes.EAVE + 0.1) * s, c.y)
		var eave: Dictionary = _ray(mid + out * 6.0 * s, mid)
		var rim: float = _xz(eave["position"], mid) if not eave.is_empty() else -1.0
		check("hut %d: the roof holds her, and the eaves are solid out to the rim" % i, stood and absf(rim - 3.75 * s) < 0.3, "stood at %.2f (roof %.2f), rim at %.2f of %.2f" % [ember.global_position.y, want, rim, 3.75 * s])
		# what is drawn is what is solid: the drawn roof, looked at from above, against the ground of the hull
		var worst := 0.0
		for k in 24:
			var a: float = TAU * k / 24.0 + 0.05
			for f: float in [0.35, 0.6, 0.85]:
				var p := Vector3(c.x + sin(a) * 3.6 * s * f, gy + 14.0, c.y + cos(a) * 3.6 * s * f)
				if VillageHomes.CHIMNEYS.has(i):
					var ch: Vector3 = Vector3(c.x, 0, c.y) + Basis(Vector3.UP, yaw) * ((VillageHomes.CHIMNEYS[i][0] as Vector3) * s)
					if _xz(ch, p) < 0.75:
						continue
				var solid_y: float = _roof_only(v, i, p)
				var drawn_y: float = _drawn_roof(i, p, Vector3(c.x, gy - 0.15, c.y), yaw, s)
				worst = maxf(worst, absf(solid_y - drawn_y))
		check("hut %d: the roof she stands on is the roof that is drawn" % i, worst < 0.16, "%.2f m apart at worst" % worst)
	await _washing(v)


## The solid roof's height under a point: whatever else is in the way is looked through.
func _roof_only(v: Village, i: int, p: Vector3) -> float:
	var c: Vector2 = VillageBuild.hut_centre(i)
	var q := PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 13, 0), 1)
	var skip: Array[RID] = [ember.get_rid()]
	for n in 8:
		q.exclude = skip
		var hit: Dictionary = ember.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			break
		var b: CollisionObject3D = hit["collider"]
		if b.get_parent() == v and not str(b.name).begins_with("Hut") and _xz(b.position, Vector3(c.x, 0, c.y)) < 0.01:
			return (hit["position"] as Vector3).y
		skip.append(b.get_rid())
	return -99.0


## Where the drawn roof is over the same point, from the shape VillageHomes draws it by.
func _drawn_roof(i: int, p: Vector3, base: Vector3, yaw: float, s: float) -> float:
	var l: Vector3 = (Basis(Vector3.UP, -yaw) * (p - base)) / s
	l.y = 0.0
	if i == 5:
		var t: float = -l.x / VillageHomes.BOAT_L
		var beam: float = VillageHomes._boat(t, 0.0).z
		return base.y + VillageHomes._boat(t, acos(clampf(l.z / beam, -1.0, 1.0))).y * s
	var a: float = atan2(l.x, l.z)
	var lo := 0.0
	var hi := 1.0
	for n in 24:
		var mid: float = (lo + hi) * 0.5
		var q2: Vector3 = VillageHomes._on_roof(VillageHomes.ROOFS[i], mid, a, 8 if i == 3 else 0)
		if Vector2(q2.x, q2.z).length() > l.length():
			lo = mid
		else:
			hi = mid
	return base.y + VillageHomes._on_roof(VillageHomes.ROOFS[i], lo, a, 8 if i == 3 else 0).y * s


## Walks her across the line at a point `u` of the way along it, with real inputs.
## Returns [metres she got past the line, frames it took to get there (or -1), the furthest any cloth was pushed].
func _under(a: Vector3, b: Vector3, u: float, cloths: Array) -> Array:
	var at: Vector3 = a.lerp(b, u)
	var along: Vector3 = (b - a).normalized()
	var over := Vector3(-along.z, 0, along.x)
	_put(main.area.ground(at.x - over.x * 1.8, at.z - over.z * 1.8) + Vector3(0, 0.1, 0))
	await _frames(12)
	Input.action_press("move_forward")
	var took := -1
	var pushed := 0.0
	for i in 80:
		_aim_at(at + over * 6.0)
		await get_tree().physics_frame
		await get_tree().process_frame
		for w: WorldWash in cloths:
			pushed = maxf(pushed, absf(w.lean))
		if (ember.global_position - at).dot(over) > 1.2:
			took = i
			break
	Input.action_release("move_forward")
	await _frames(4)
	return [(ember.global_position - at).dot(over), took, pushed]


func _washing(v: Village) -> void:
	var wv: WorldVillage = v.get_node("WorldVillage")
	check("two washing lines in the village", wv.lines.size() == 2)
	var spots: Array = [[Vector2(-2.2, 25.5), Vector2(3.8, 27.0)], [Vector2(18.5, 0.5), Vector2(21.5, -5.5)]]
	for n in wv.lines.size():
		var cloths: Array = wv.lines[n]
		var a: Vector3 = v.ground(spots[n][0].x, spots[n][0].y)
		var b: Vector3 = v.ground(spots[n][1].x, spots[n][1].y)
		var far: float = a.distance_to(b)
		for w: WorldWash in cloths:
			w.brushed = 0
		for e: Array in [["one post", 0.75 / far], ["the other post", 1.0 - 0.75 / far]]:
			for w2: WorldWash in cloths:
				w2.lean = 0.0
				w2._speed = 0.0
			var r: Array = await _under(a, b, e[1], cloths)
			var brushes := 0
			for w3: WorldWash in cloths:
				brushes += w3.brushed
			check("line %d: beside %s she walks under the bare rope and touches nothing" % [n + 1, e[0]], int(r[1]) > 0 and brushes == 0, "%.1f m past it in %d frames, %d cloths touched" % [r[0], r[1], brushes])
		var open: Array = await _under(a + Vector3(0, 0, 0), b, 0.75 / far, cloths)
		# through the middle of the biggest thing on the line
		var big: WorldWash = cloths[0]
		for w4: WorldWash in cloths:
			if w4.drop * w4.width > big.drop * big.width:
				big = w4
		var hem: float = big.global_position.y - big.drop - v.height_at(big.global_position.x, big.global_position.z)
		check("line %d: in the middle the washing really does hang at head height" % (n + 1), hem < 1.6 and hem > 0.7, "hem %.2f m up, her head at 1.7" % hem)
		var u: float = (Vector3(big.global_position.x, a.y, big.global_position.z) - a).dot((b - a).normalized()) / far
		var mid: Array = await _under(a, b, u, cloths)
		check("line %d: there it lies over her, lets her by, and swings" % (n + 1), int(mid[1]) > 0 and big.brushed > 0 and float(mid[2]) > 0.6, "%.1f m past it in %d frames (%d at the edge), cloth pushed out %.2f rad" % [mid[0], mid[1], open[1], mid[2]])
		await _frames(420)
		check("line %d: and hangs straight again after" % (n + 1), absf(big.lean) < 0.35, "%.2f rad" % big.lean)


# ---------------------------------------------------------------- the pond

func _part_pond() -> void:
	await _go("village")
	var v: Village = main.area
	var w: VillageBuild = _works()
	var c: Vector2 = Village.POND
	var wy: float = VillageBuild.WATER_Y
	check("the pond is a basin: over her head in the middle, shelving at the bank", wy - v.height_at(c.x + 1.0, c.y + 1.0) > 2.0 and wy - v.height_at(c.x + 5.5, c.y) < 0.6 and v.height_at(c.x + 9.0, c.y) > wy, "middle %.2f, near the bank %.2f" % [wy - v.height_at(c.x + 2.0, c.y + 2.0), wy - v.height_at(c.x + 5.5, c.y)])
	# on land: how far 60 frames of running takes her
	_put(v.ground(0, 14) + Vector3(0, 0.3, 0))
	await _frames(15)
	var from: Vector3 = ember.global_position
	Input.action_press("move_forward")
	for i in 60:
		_aim_at(from + Vector3(10, 0, 0))
		await get_tree().physics_frame
	var dry: float = _xz(ember.global_position, from)
	# in the deep middle
	Input.action_release("move_forward")
	_put(Vector3(c.x - 2.2, wy, c.y + 0.6))
	await _frames(100)          # down with the splash and up again
	var depth: float = wy - ember.global_position.y
	from = ember.global_position
	Input.action_press("move_forward")
	for i in 60:
		_aim_at(from + Vector3(0, 0, 10))
		await get_tree().physics_frame
	Input.action_release("move_forward")
	var wet: float = _xz(ember.global_position, from)
	check("Ember swims: she floats with her head above water, and is not thrown back to the bank", depth > 1.3 and depth < 1.55 and main.area_name == "village" and GameState.message_text == "", "%.2f m deep" % depth)
	check("swimming is slower than running", wet < dry * 0.75 and wet > dry * 0.3, "%.1f m in the time %.1f m takes on land" % [wet, dry])
	check("she leaves a wake on the water", ember._swim_fx._trail.size() > 8 and ember._swim_fx._wake_look.visible, "%d points of it" % ember._swim_fx._trail.size())
	# true phoenixes float
	var bird := TruePhoenix.new()
	v.add_child(bird)
	bird.global_position = Vector3(c.x - 3.0, wy + 0.6, c.y + 1.5)
	_put(v.ground(c.x - 12.0, c.y + 14.0) + Vector3(0, 0.3, 0))
	await _frames(120)
	check("a true phoenix dropped in the middle paddles on the surface", absf(bird.global_position.y - (wy - 0.1)) < 0.12, "y %.2f, surface %.2f, bed %.2f" % [bird.global_position.y, wy, v.height_at(bird.global_position.x, bird.global_position.z)])
	var low := 0
	for b in get_tree().get_nodes_in_group("phoenix"):
		var p: Vector3 = (b as Node3D).global_position
		if Vector2(p.x - c.x, p.z - c.y).length() < 7.0 and p.y < wy - 0.3:
			low += 1
	check("no true phoenix is walking about on the bottom", low == 0, "%d under water" % low)


# ---------------------------------------------------------------- the river, and the mountains

## Runs toward a point for up to `n` frames.
func _run_to(to: Vector3, n: int) -> void:
	Input.action_press("move_forward")
	for i in n:
		_aim_at(Vector3(to.x, ember.global_position.y, to.z))
		await get_tree().physics_frame
		if _xz(ember.global_position, to) < 0.5:
			break
	Input.action_release("move_forward")
	await _frames(6)


func _part_river() -> void:
	var v: Village = main.area
	# it runs downhill all the way, in a bed, between banks
	var up := 0
	var dry := 0
	var spill := 0
	for line: Array in VillageLand.courses:
		var was := 1e9
		for e: Array in line:
			var at: Vector3 = e[0]
			if WorldChasm.cut(at.x, at.z) > 0.0:
				break
			up += 1 if at.y > was + 0.001 else 0
			was = at.y
			dry += 1 if v.height_at(at.x, at.z) > at.y - 0.15 else 0
			if at.y < 3.0 and at.distance_to(Vector3(Village.POND.x, at.y, Village.POND.y)) > 10.0:
				for a in 12:
					var q := Vector2(at.x + sin(a * TAU / 12.0) * (float(e[1]) + 1.6), at.z + cos(a * TAU / 12.0) * (float(e[1]) + 1.6))
					if VillageLand.bank(q.x, q.y) > 1.2 and v.height_at(q.x, q.y) < at.y + 0.02 and not WorldChasm.near(q.x, q.y, 1.5):
						spill += 1
	check("the river never runs uphill, never runs dry, and stays between its banks", up == 0 and dry == 0 and spill == 0, "%d up, %d dry, %d spills" % [up, dry, spill])
	# over the footbridge, dry-shod
	var b: Vector2 = VillageRiver.BRIDGE
	_put(v.ground(b.x, b.y - 6.0) + Vector3(0, 0.2, 0))
	await _frames(10)
	await _run_to(Vector3(b.x, 0, b.y), 90)
	var mid: float = ember.global_position.y - v.water_level(Vector3(b.x, 0, b.y))
	await _run_to(v.ground(b.x, b.y + 6.0), 90)
	check("the footbridge carries her over", mid > 0.4 and ember.global_position.z > b.y + 5.0 and not ember.swimming, "%.2f m over the water in the middle, then at z %.1f" % [mid, ember.global_position.z])
	# the stepping stones: walked and hopped
	var stops: Array = []
	for k in 8:
		var p: Vector2 = VillageRiver.FORD_A.lerp(VillageRiver.FORD_B, k / 7.0) + Vector2(0.10 * sin(k * 2.7), 0.18 * sin(k * 1.9))
		var hit: Dictionary = _ray(Vector3(p.x, 6, p.y), Vector3(p.x, -3, p.y))
		stops.append([hit["position"], 0.48])
	var got: int = await _chain(stops)
	check("the stepping stones go all the way across", got == stops.size() or got == stops.size() - 1, "%d of %d" % [got, stops.size()])
	# wading, and out of her depth
	_put(v.ground(-19.0, 33.6) + Vector3(0, 0.3, 0))
	await _frames(40)
	var wade: float = _works().wading_depth(ember.global_position)
	check("in most places she wades", wade > 0.25 and wade < 1.2 and not ember.swimming, "%.2f m" % wade)
	for spot: Vector2 in [VillageLand.PLUNGE, Vector2(-36.5, 35.8), Vector2(10.5, 35.6)]:
		_put(v.ground(spot.x, spot.y) + Vector3(0, 1.0, 0))
		await _frames(100)
		check("at (%d, %d) she swims" % [int(spot.x), int(spot.y)], ember.swimming, "%.2f m deep" % (v.water_level(Vector3(spot.x, 0, spot.y)) - v.height_at(spot.x, spot.y)))
	# and out again on the village side
	await _run_to(v.ground(9.0, 29.5), 260)
	check("...and climbs out on the bank by herself", not ember.swimming and ember.is_on_floor() and VillageLand.bank(ember.global_position.x, ember.global_position.z) > 0.3, "at %s" % ember.global_position.snappedf(0.1))
	check("water is not safe ground", not v.safe_ground(Vector3(-19.0, 0.0, 33.6)) and v.safe_ground(v.ground(-10.0, 28.0)))
	var chart_wet: bool = v.water_level(Vector3(-28.0, 0.0, 36.4)) > -90.0 and v.water_level(Vector3(-28.0, 0.0, 26.0)) < -90.0
	check("the map is told where the water is", chart_wet)


## Every place she could get to on foot: from grid point to grid point, up anything she can walk or jump, on to rocks as well.
## If any of them is up in the mountains, there is a hole in the ring.
func _part_ring() -> void:
	var v: Village = main.area
	var n: int = VillageLand.N
	var cell: float = VillageLand.CELL
	var h := PackedFloat32Array()
	h.resize(n * n)
	var stand := PackedByteArray()
	stand.resize(n * n)
	for j in n:
		for i in n:
			h[j * n + i] = v.height_at(i * cell - 95.0, j * cell - 95.0)
	for j in range(1, n - 1):
		for i in range(1, n - 1):
			var k: int = j * n + i
			var g := Vector2(h[k + 1] - h[k - 1], h[k + n] - h[k - n]) / (2.0 * cell)
			stand[k] = 1 if g.length() < tan(deg_to_rad(53.0)) else 0
	# whatever stands about is something to step up on
	for e: Array in v.get_meta("laid", []):
		var xf: Transform3D = e[1]
		var s: Vector3 = xf.basis.get_scale()
		for j in range(int((xf.origin.z - s.z + 95.0) / cell), int((xf.origin.z + s.z + 95.0) / cell) + 1):
			for i in range(int((xf.origin.x - s.x + 95.0) / cell), int((xf.origin.x + s.x + 95.0) / cell) + 1):
				if i > 0 and j > 0 and i < n - 1 and j < n - 1:
					h[j * n + i] = maxf(h[j * n + i], xf.origin.y + s.y * 0.95)
					stand[j * n + i] = 1
	var seen := PackedByteArray()
	seen.resize(n * n)
	var at0: int = int(97.0 / cell) * n + int(95.0 / cell)
	var todo := PackedInt32Array([at0])
	seen[at0] = 1
	var best := 0.0
	var best_at := Vector2.ZERO
	var leaks := 0
	var count := 0
	while not todo.is_empty():
		var k: int = todo[todo.size() - 1]
		todo.remove_at(todo.size() - 1)
		count += 1
		var i: int = k % n
		var j: int = k / n
		var p := Vector2(i * cell - 95.0, j * cell - 95.0)
		if p.x < 44.0 and h[k] > best and VillageLand.ways(p.x, p.y) < 0.5 and p.distance_to(Village.SHRINE) > 14.0:
			best = h[k]
			best_at = p
		if (absf(p.x) > 93.0 or absf(p.y) > 93.0) and VillageLand.ways(p.x, p.y) < 0.2:
			leaks += 1
		if i < 3 or j < 3 or i > n - 4 or j > n - 4:
			continue
		for dj in range(-2, 3):
			for di in range(-2, 3):
				var q: int = k + dj * n + di
				if seen[q] == 0 and stand[q] == 1 and WorldChasm.cut(p.x + di * cell, p.y + dj * cell) <= 0.0:
					var run: float = Vector2(di, dj).length() * cell
					if h[q] - h[k] < maxf(1.45, run * 1.25):
						seen[q] = 1
						todo.append(q)
	check("nobody walks, jumps or clambers out over the mountains", leaks == 0 and best < 9.5, "%d of %d spots reached; the highest of them %.1f m up, at %s" % [count, n * n, best, best_at.snappedf(0.1)])
	# the crests are not a rim: seen from the plaza the skyline goes up and down
	var line: Array[float] = []
	for a in 72:
		var t: float = a * TAU / 72.0
		var most := 0.0
		for d in range(40, 94, 2):
			var x: float = sin(t) * d
			var z: float = -cos(t) * d
			if absf(x) < 94.0 and absf(z) < 94.0:
				most = maxf(most, atan2(VillageLand.ground(x, z) - 1.5, d))
		line.append(rad_to_deg(most))
	check("the skyline is a mountain's, not a bowl's", line.max() - line.min() > 14.0, "from %.0f to %.0f degrees above the plaza" % [line.min(), line.max()])


# ---------------------------------------------------------------- the barrow and the blade

func _part_barrow() -> void:
	await _go("village")
	var v: Village = main.area
	var chest_out := false
	for c in v.get_children():
		if c is Chest:
			chest_out = true
	check("the blade is no longer in a chest on the hill", not chest_out and not GameState.has_item("emberblade"))
	_put(v.ground(Village.SHRINE.x + 1.0, Village.SHRINE.y + 1.2) + Vector3(0, 0.6, 0))
	await _frames(10)
	check("the stone on the hill says where it went", _use("Read the stone") and GameState.message_text.contains("WHERE THE VILLAGE DRINKS") and GameState.flag("barrow_hint"), GameState.message_text.left(40))
	GameState.clear_all_messages()
	check("...and Flick does not solve it for her", not GameState.hint().to_lower().contains("well") and GameState.hint().contains("Where the village drinks"))
	var hints := 0
	for id: String in ["house_maren", "house_pip", "house_tolle"]:
		var room := Interior.new(id)
		add_child(room)
		for n in get_tree().get_nodes_in_group("interactable"):
			if room.is_ancestor_of(n) and (n as Interactable).prompt == "Talk":
				var who: Villager = n.get_parent()
				for k in 3:
					var t: String = _say(who)
					if t.contains("well") or t.contains("roof") or t.contains("jetty") or t.contains("Roost"):
						hints += 1
		room.queue_free()
	await _frames(3)
	check("somebody indoors lets slip where the sunstones are", hints >= 1, "%d lines" % hints)
	_use("Try the stone door")
	check("the barrow door in the hillside does not open from outside, and says so", main.area_name == "village" and GameState.message_text.contains("won't open"), GameState.message_text.left(40))
	GameState.clear_all_messages()
	Barrow.arrival = "well"
	await _go("barrow")
	var b: Barrow = main.area
	await _frames(40)
	var foes: int = get_tree().get_nodes_in_group("enemy").size()
	check("nothing in the barrow bites", foes == 0, "%d" % foes)
	# the cistern: six piers with real inputs
	var piers: Array = [[Vector3(0, 0, -7.2), 0.8], [Vector3(0.0, 0.0, -10.3), 0.95], [Vector3(-2.6, 0.3, -12.6), 0.95], [Vector3(-0.4, 0.6, -15.4), 0.95], [Vector3(2.6, 0.3, -17.6), 0.95], [Vector3(0.6, 0.0, -20.4), 0.95], [Vector3(-1.8, 0.4, -23.0), 0.95], [Vector3(-1.0, 0.0, -27.0), 1.0]]
	var n: int = await _chain(piers)
	check("cistern: ledge, six piers, ledge - seven hops with real inputs", n == 7, "%d of 7" % n)
	var hearts: int = GameState.hearts
	_put(Vector3(4.0, 0.5, -20.0))
	await _frames(90)
	check("cistern: falling in is a swim, unhurt", ember.swimming and GameState.hearts == hearts, "%s" % ember.global_position)
	GameState.clear_all_messages()
	# the watchers
	check("watchers: the way is shut, and none of the three looks into the fire", b.way.position.y > 1.0 and b.watching() == 0, "%d watching" % b.watching())
	_put(Vector3(0, 0.3, -42.0))
	await _frames(20)
	Input.action_press("move_forward")
	for i in 60:
		_aim_at(Vector3(0, 0, -50))
		await get_tree().physics_frame
	Input.action_release("move_forward")
	check("watchers: the shut door stops her", ember.global_position.z > -44.5, "z %.1f" % ember.global_position.z)
	var third: Array = [[Vector3(4.0, 0.0, -31.4), 0.6], [Vector3(5.6, 0.9, -31.4), 0.75], [Vector3(5.2, 1.8, -33.6), 1.0]]
	n = await _chain(third)
	check("watchers: the block is the way up to the third one's ledge", n == 2, "%d of 2" % n)
	_put(Vector3(4.6, 1.85, -34.5))
	await _frames(10)
	var near: Interactable = ember._nearest_interactable()
	check("watchers: from the ledge the third watcher is in reach", near != null and near.prompt == "Turn the watcher")
	var turns := 0
	for i in b.watchers.size():
		if i == 2:
			check("watchers: two of three is not enough", b.watching() == 2 and b.way.position.y > 1.0 and not b.done("watchers"))
		while int(b.watchers[i]["turn"]) % 4 != int(b.watchers[i]["want"]) and turns < 20:
			b.turn_watcher(i)
			turns += 1
	await _frames(80)
	check("watchers: with all three looking into the fire the way opens", b.watching() == 3 and b.way.position.y < -1.5 and b.done("watchers"), "%d turns, door y %.1f" % [turns, b.way.position.y])
	GameState.clear_all_messages()
	# the blade
	_put(Vector3(0, 0.6, -49.4))
	await _frames(20)
	_use("Push the stone door")
	check("the stone door out does not open without the blade", main.area_name == "barrow" and GameState.message_text.contains("won't open"))
	GameState.clear_all_messages()
	check("the chest is in reach on its dais", ember._nearest_interactable() != null and ember._nearest_interactable().prompt == "Open the chest")
	_use("Open the chest")
	await _frames(10)
	check("the chest holds the Emberblade", GameState.has_item("emberblade") and GameState.message_text.contains("EMBERBLADE") and GameState.message_text.contains("{attack}"))
	check("...and the goal says nothing of a shield nobody has told her about", GameState.objective == GameState.arms_goal() and not GameState.objective.contains("Orra"), GameState.objective)
	GameState.clear_all_messages()
	_use("Push the stone door")
	var out: bool = await _arrive("village")
	var door := Vector3(VillageBuild.BARROW_DOOR.x, 0, VillageBuild.BARROW_DOOR.y)
	var m: BarrowMouth = _works().mouth
	var way: Vector3 = m.out
	var wide := 0.0
	var began: Vector3 = ember.global_position
	var free_at := -1
	Input.action_press("move_back")                 # held all the while: it must make no difference
	for i in 500:
		await get_tree().physics_frame
		wide = maxf(wide, m.opened)
		if not m.showing:
			free_at = i
			break
	Input.action_release("move_back")
	check("with the blade the door opens, and she is seen to walk out of it", out and wide > 0.95 and m.into(began.x, began.z).x > 0.8, "opened %.2f, began %.1f m inside" % [wide, m.into(began.x, began.z).x])
	check("...on to the hillside below the shrine, and is handed back", free_at > 0 and _xz(ember.global_position, door) > 3.0 and _xz(ember.global_position, door) < 7.5 and not ember.frozen and ember.is_physics_processing(), "%.1f m from the door, after %.1f s" % [_xz(ember.global_position, door), free_at / 60.0])
	check("...and it has shut behind her", m.opened == 0.0 and get_viewport().get_camera_3d() == rig.camera)
	await _frames(20)
	check("she is standing on the hill, not in it", ember.is_on_floor() and ember.global_position.y > (main.area as Village).height_at(ember.global_position.x, ember.global_position.z) - 0.1)
	# up the steps again with real inputs, and against the door
	Input.action_press("move_forward")
	for i in 260:
		_aim_at(door - Vector3(m.out.x, 0, m.out.z) * 2.0)
		await get_tree().physics_frame
	Input.action_release("move_forward")
	var q: Vector2 = m.into(ember.global_position.x, ember.global_position.z)
	check("the steps go up to it, and the shut slab stops her", q.x < 0.2 and q.x > -1.4 and absf(q.y) < 0.6 and absf(ember.global_position.y - BarrowMouth.FLOOR) < 0.3, "%.2f m in, %.2f along, y %.2f" % [q.x, q.y, ember.global_position.y])
	var by: Interactable = ember._nearest_interactable()
	check("there she may try it", by != null and by.prompt == "Try the stone door", by.prompt if by else "nothing")
	_use("Try the stone door")
	await _frames(30)
	check("it does not let her back in", main.area_name == "village" and not main._busy and GameState.message_text.contains("won't open") and GameState.message_text != "")
	GameState.clear_all_messages()
	Barrow.arrival = "well"
	await _go("barrow")
	b = main.area
	check("the well is the way down again, and what she did there stays done", ember.global_position.z > -3.0 and b.watching() == 3 and b.way.position.y < -1.5 and b.chest.taken)
	# the hill: the shrine's floor is on it, not over it, all the way round
	await _go("village")
	var hv: Village = main.area
	var top: float = hv.height_at(Village.SHRINE.x, Village.SHRINE.y)
	var worst := -9.0
	for k in 24:
		var a: float = TAU * k / 24.0
		worst = maxf(worst, top - hv.surface_y(Village.SHRINE.x + sin(a) * 4.5, Village.SHRINE.y + cos(a) * 4.5))
	check("the shrine's footing goes down past the grass on every side", worst < 3.0 and worst > -0.1, "the ground is at most %.2f m under its floor, the footing goes down 3.2" % worst)
	# nothing behind the barrow's face but hill: rays from both sides and from behind meet turf or stone
	var seen := 0
	for k2 in 16:
		var a2: float = TAU * k2 / 16.0
		var mid := Vector3(door.x, BarrowMouth.FLOOR + 1.2, door.z) - way * 2.0
		var far: Vector3 = mid + Vector3(sin(a2), 0.35, cos(a2)) * 14.0
		if not _ray(far, mid).is_empty():
			seen += 1
	check("from any side the passage is inside a hill", seen == 16, "%d of 16" % seen)


# ---------------------------------------------------------------- Northvale

func _part_northvale() -> void:
	_give(["emberblade", "wingshield"])
	await _go("hollow")
	var m: Meadow = main.area
	# the Sanctum is set in the mountain: nobody walks round behind it
	var lowest := 99.0
	for x: float in [-28.0, -20.0, -12.0, -4.0, 4.0, 12.0, 20.0, 28.0]:
		for z0: float in [-52.0, -60.0, -72.0]:
			lowest = minf(lowest, m.height_at(x, z0))
	check("behind the Sanctum's front there is a mountain", lowest > 14.0, "%.1f m at the lowest" % lowest)
	for side: float in [-1.0, 1.0]:
		_put(m.ground(side * 34.0, -33.0) + Vector3(0, 0.4, 0))
		await _frames(10)
		Input.action_press("move_forward")
		for i in 420:
			_aim_at(Vector3(side * 10.0, 0, -58.0))
			if i % 50 == 10:
				Input.action_press("jump")
			elif i % 50 == 30:
				Input.action_release("jump")
			await get_tree().physics_frame
		Input.action_release("move_forward")
		Input.action_release("jump")
		check("she cannot get in behind it from the %s (real inputs, jumping)" % ("west" if side < 0.0 else "east"), absf(ember.global_position.x) > 22.0 or ember.global_position.z > -39.0, "%s" % ember.global_position)
	# every place she could get to on foot, as in Hearthvale (_part_ring): up anything she can walk or jump, rocks as well
	var n: int = 181
	var h := PackedFloat32Array()
	h.resize(n * n)
	var stand := PackedByteArray()
	stand.resize(n * n)
	for j in n:
		for i in n:
			h[j * n + i] = m.drawn_at(i - 90.0, j - 90.0)
	for j in range(1, n - 1):
		for i in range(1, n - 1):
			var k: int = j * n + i
			stand[k] = 1 if (Vector2(h[k + 1] - h[k - 1], h[k + n] - h[k - n]) / 2.0).length() < tan(deg_to_rad(53.0)) else 0
	for e: Array in m.get_meta("laid", []):
		var xf: Transform3D = e[1]
		var sc: Vector3 = xf.basis.get_scale()
		for j in range(int(xf.origin.z - sc.z + 90.0), int(xf.origin.z + sc.z + 90.0) + 1):
			for i in range(int(xf.origin.x - sc.x + 90.0), int(xf.origin.x + sc.x + 90.0) + 1):
				if i > 0 and j > 0 and i < n - 1 and j < n - 1:
					h[j * n + i] = maxf(h[j * n + i], xf.origin.y + sc.y * 0.95)
					stand[j * n + i] = 1
	var seen := PackedByteArray()
	seen.resize(n * n)
	var at0: int = 150 * n + 90
	var todo := PackedInt32Array([at0])
	seen[at0] = 1
	var best := 0.0
	var best_at := Vector2.ZERO
	var leaks := 0
	var reached := 0
	while not todo.is_empty():
		var k: int = todo[todo.size() - 1]
		todo.remove_at(todo.size() - 1)
		reached += 1
		var i: int = k % n
		var j: int = k / n
		var p := Vector2(i - 90.0, j - 90.0)
		if h[k] > best and MeadowLand.way(p.x, p.y) < 0.5 and p.y > -30.0:
			best = h[k]
			best_at = p
		if (absf(p.x) > 87.0 or absf(p.y) > 87.0) and MeadowLand.way(p.x, p.y) < 0.2:
			leaks += 1
		if i < 3 or j < 3 or i > n - 4 or j > n - 4:
			continue
		for dj in range(-2, 3):
			for di in range(-2, 3):
				var q: int = k + dj * n + di
				if seen[q] == 0 and stand[q] == 1 and h[q] - h[k] < maxf(1.45, Vector2(di, dj).length() * 1.25):
					seen[q] = 1
					todo.append(q)
	check("nobody walks, jumps or clambers out over Northvale's mountains", leaks == 0 and best < 11.0, "%d of %d spots reached; the highest of them %.1f m up, at %s" % [reached, n * n, best, best_at])
	# and with her own legs: straight at the mountains from the middle, eight ways, jumping all the time
	var out_ := 0.0
	var up_ := 0.0
	for a8 in 8:
		var dir := Vector3(sin(a8 * TAU / 8.0 + 0.3), 0, -cos(a8 * TAU / 8.0 + 0.3))
		_put(m.ground(dir.x * 26.0, dir.z * 26.0) + Vector3(0, 0.4, 0))          # (clear of the Sanctum's own rock)
		await _frames(8)
		Input.action_press("move_forward")
		for i in 900:
			_aim_at(ember.global_position + dir * 20.0)
			if i % 40 == 10:
				Input.action_press("jump")
			elif i % 40 == 22:
				Input.action_release("jump")
			await get_tree().physics_frame
			if main.area_name != "hollow":
				break
		Input.action_release("move_forward")
		Input.action_release("jump")
		if main.area_name != "hollow":
			await _arrive("village")
			await _go("hollow")
			m = main.area
			continue
		out_ = maxf(out_, maxf(absf(ember.global_position.x), absf(ember.global_position.z)))
		up_ = maxf(up_, ember.global_position.y)
	check("...nor does she get up them on her own legs (real inputs, eight ways)", out_ < 86.0 and up_ < 12.0, "as far out as %.1f m, as high as %.1f m" % [out_, up_])
	check("...and the valley is as big as it was", reached > 9500, "%d square metres to walk on" % reached)
	var line: Array[float] = []
	for a in 72:
		var most := 0.0
		for d in range(40, 89, 2):
			most = maxf(most, atan2(m.drawn_at(sin(a * TAU / 72.0) * d, -cos(a * TAU / 72.0) * d) - 1.5, d))
		line.append(rad_to_deg(most))
	check("the skyline is a mountain's, not a bowl's", line.max() - line.min() > 14.0, "from %.0f to %.0f degrees above the middle of the valley" % [line.min(), line.max()])
	var total := 0
	var count := 0
	for c in m.get_children():
		if c is Sunstone:
			count += 1
			total += (c as Sunstone).value
	check("Northvale holds a handful of sunstones, not a hoard", count >= 8 and count <= 16 and total <= 30, "%d stones worth %d (it was about 45 worth about 110)" % [count, total])
	var road := 0
	for z: float in [60.0, 40.0, 20.0, 0.0, -15.0]:
		if m.surface_at(Vector3(m.path_x(z), m.height_at(m.path_x(z), z), z)) == "dirt":
			road += 1
	check("a road runs all the way from the gate to the Sanctum", road == 5, "%d of 5 samples" % road)
	var before: int = GameState.sunstones
	for c in m.get_children():
		if c is Sunstone:
			_put((c as Sunstone).global_position + Vector3(0, 0.2, 0))
			await _frames(3)
	check("they can all be picked up", GameState.sunstones - before == total, "%d of %d" % [GameState.sunstones - before, total])
	await _go("village")
	await _go("hollow")
	count = 0
	for c in main.area.get_children():
		if c is Sunstone:
			count += 1
	check("...once", count == 0, "%d back" % count)


# ---------------------------------------------------------------- fallen leaves and flowers

func _part_leaves() -> void:
	await _go("village")
	var v: Village = main.area
	var n: int = v.leaves.instance_count if v.leaves else 0
	var worst := 0.0
	var floating := 0
	for i in n:
		var o: Vector3 = v.leaves.get_instance_transform(i).origin
		var hit: Dictionary = _ray(o + Vector3(0, 0.5, 0), o - Vector3(0, 3.0, 0))
		var gap: float = o.y - (hit["position"] as Vector3).y if not hit.is_empty() else 9.0
		worst = maxf(worst, gap)
		if gap > 0.06 or o.y < v.surface_y(o.x, o.z) - 0.01:
			floating += 1
	check("every leaf under the Roost lies on the ground beneath it", n > 100 and floating == 0, "%d leaves, the highest %.3f m off the ground" % [n, worst])
	var stems: MultiMeshInstance3D = v.get_node_or_null("FlowerStems")
	var off := 0
	var m: int = stems.multimesh.instance_count if stems else 0
	for i in range(0, m, 7):
		var o2: Vector3 = stems.multimesh.get_instance_transform(i).origin
		var hit2: Dictionary = _ray(o2 + Vector3(0, 0.4, 0), o2 - Vector3(0, 3.0, 0))
		if not hit2.is_empty() and o2.y - (hit2["position"] as Vector3).y > 0.05:
			off += 1
	check("flowers stand on stems rooted in the ground, not in the air", m > 300 and off == 0, "%d flowers, %d of the sample off the ground" % [m, off])
