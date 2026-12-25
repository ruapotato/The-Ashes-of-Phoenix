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
		parts = ["doors", "shop", "budget", "courses", "gate", "people", "well", "roofs", "pond", "leaves", "barrow", "northvale"]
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
	var prof: Array = VillageBuild.ROOF
	for k in prof.size() - 1:
		var r0: float = float(prof[k][1]) * s
		var r1: float = float(prof[k + 1][1]) * s
		if r <= r0 and r >= r1:
			return base + lerpf(float(prof[k][0]), float(prof[k + 1][0]), (r0 - r) / (r0 - r1)) * s
	return base + 2.2 * s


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
		check("%s: going out puts her on that hut's doorstep, facing away from the door" % id, out and d < 1.0 and facing.dot(away) > 0.9, "%.2f m from the step, facing dot %.2f" % [d, facing.dot(away)])
	# the house that stays shut
	await _go("village")
	var shut: Array = VillageBuild.doorstep(4)
	var p: Vector2 = shut[0]
	_put(main.area.ground(p.x, p.y) + Vector3(0, 0.3, 0))
	await _frames(10)
	var knock: Interactable = ember._nearest_interactable()
	check("the closed house: its door offers a knock, not a way in", knock != null and knock.prompt == "Knock", knock.prompt if knock else "nothing")
	if knock:
		knock.action.call()
	check("the closed house: nobody home", GameState.message_text.contains("Nobody home") and main.area_name == "village", GameState.message_text.left(40))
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

func _part_shop() -> void:
	await _go("village")
	var orra_out := false
	for c in main.area.get_children():
		if c is Villager and (_say(c).begins_with("Smith Orra") or _say(c).contains("WINGSHIELD")):
			orra_out = true
	check("nobody sells a shield out of doors any more", not orra_out)
	await _go("smithy")
	var shop: Interior = main.area
	check("the smith stands behind her counter", shop.keeper != null and shop.keeper.position.z < -1.0 and shop._shield_show.visible and not shop._sold_tag.visible)
	var price: int = VillageBuild.SHIELD_PRICE
	check("the Wingshield costs a good deal more than it did", price >= 40, "%d" % price)
	GameState.sunstones = price - 1
	var line: String = _say(shop.keeper)
	check("one sunstone short: no sale, and she names the price", not GameState.has_item("wingshield") and line.contains(str(price)) and GameState.sunstones == price - 1, line.left(60))
	GameState.add_sunstones(1)
	line = _say(shop.keeper)
	check("with the price in hand the shield is bought", GameState.has_item("wingshield") and GameState.sunstones == 0 and line.contains("WINGSHIELD"), line.left(40))
	check("the tutorial names buttons by token, not by key", line.contains("{block}") and not line.contains("Shift"))
	check("the shield is gone from the stand and marked sold", not shop._shield_show.visible and shop._sold_tag.visible)
	line = _say(shop.keeper)
	check("afterwards the smith says it is sold, and does not sell it again", line.contains("SOLD") and GameState.sunstones == 0, line.left(60))
	_use("Read the slate")
	check("the price slate reads SOLD", GameState.message_text.contains("SOLD"), GameState.message_text.left(60))
	GameState.clear_all_messages()
	GameState.add_sunstones(7)
	GameState.hearts = 1
	line = _say(shop.keeper)
	check("hurt, she is sold forge-tea for 5 instead", GameState.hearts == GameState.max_hearts and GameState.sunstones == 2, line.left(50))
	await _go("village")
	await _go("smithy")
	shop = main.area
	check("coming back later, the stand is still empty", not shop._shield_show.visible and shop._sold_tag.visible and _say(shop.keeper).contains("SOLD"))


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
	check("pond: the rock and the far posts cannot be jumped onto out of the water", peak < wy + 0.5, "a jump off the bed peaks %.2f above the surface" % (peak - wy))
	# the roofs: crates, Ember's thatch, three perches, the far roof, its crown
	stones = GameState.sunstones
	var c0: Vector2 = VillageBuild.hut_centre(0)
	var c4: Vector2 = VillageBuild.hut_centre(4)
	var up := Vector2(sin(-2.0), cos(-2.0))
	var pa: Vector2 = c0 + up * (3.75 + 1.8)
	var pb: Vector2 = c0 + up * (3.75 + 0.62)
	var g: Vector3 = v.ground(pa.x - up.x * -1.6, pa.y - up.y * -1.6)
	var stack: Array = [[g, 1.0], [Vector3(pa.x, v.height_at(pa.x, pa.y) + 0.95, pa.y), 0.47], [Vector3(pb.x, v.height_at(pb.x, pb.y) + 1.9, pb.y), 0.47], [_roof_pt(0, pb, 3.2), 0.9]]
	check("roofs: the eaves cannot be reached from the ground without the crates", v.height_at(c0.x, c0.y) + 2.05 - v.height_at(pa.x, pa.y) > 1.5)
	n = await _chain(stack)
	check("roofs: ground, crate, crates, thatch - three hops put her on her own roof", n == 3, "%d of 3" % n)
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
	check("unarmed: even past the gate she is turned back", main.area_name == "village" and GameState.message_text.contains("Hold there") and ember.global_position.z > gz, GameState.message_text.left(40))
	GameState.clear_all_messages()
	check("the watchman says what she needs", _say(w.brandt).contains("blade AND a shield"))
	_give(["emberblade"])
	await _frames(40)
	check("a blade alone: still shut, and he sends her for a shield", not w.gate.is_open and _say(w.brandt).contains("shield") and _say(w.brandt).contains("Orra"), _say(w.brandt).left(50))
	_put(v.ground(0.0, gz - 4.0) + Vector3(0, 0.3, 0))
	await _frames(20)
	check("a blade alone: turned back", main.area_name == "village")
	GameState.clear_all_messages()
	GameState.items = {"wingshield": true}
	await _frames(40)
	check("a shield alone: still shut", not w.gate.is_open and _say(w.brandt).contains("blade"))
	_give(["emberblade"])
	await _frames(90)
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
		var name_: String = _say(who).get_slice(":", 0).left(24)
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
	check("Granny Iseult stands by her bench, not in it", wv.granny != null and _xz(wv.granny.position, v.ground(29.0, 20.0)) > 0.7 and _inside(wv.granny.position, [wv.granny]).is_empty(), "%.2f m from the bench" % _xz(wv.granny.position, v.ground(29.0, 20.0)))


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
		var mid := Vector3(c.x, gy + 2.3 * s, c.y)
		var eave: Dictionary = _ray(mid + out * 6.0 * s, mid)
		var rim: float = _xz(eave["position"], mid) if not eave.is_empty() else -1.0
		check("hut %d: the thatch holds her, and the eaves are solid out to the rim" % i, stood and absf(rim - 3.7 * s) < 0.25, "stood at %.2f (roof %.2f), rim at %.2f of %.2f" % [ember.global_position.y, want, rim, 3.7 * s])
	var lines := 0
	for c2 in v.get_children():
		if c2 is StaticBody3D and str(c2.name).begins_with("Clothesline"):
			lines += 1
			var b: StaticBody3D = c2
			var across: Vector3 = b.global_basis.x
			var mid: Vector3 = b.global_position + Vector3(0, 1.4, 0)
			var hit: Dictionary = _ray(mid + across * 2.0, mid - across * 2.0)
			check("washing line %d stops her" % lines, not hit.is_empty() and hit["collider"] == b)
			_put(b.global_position + across * 1.5 + Vector3(0, 0.3, 0))
			await _frames(10)
			Input.action_press("move_forward")
			for i in 90:
				_aim_at(b.global_position - across * 3.0)
				await get_tree().physics_frame
			Input.action_release("move_forward")
			check("washing line %d: she cannot run through the washing (real inputs)" % lines, (ember.global_position - b.global_position).dot(across) > 0.2, "%.2f m short of it" % (ember.global_position - b.global_position).dot(across))
	check("both washing lines were found", lines == 2, "%d" % lines)


# ---------------------------------------------------------------- the pond

func _part_pond() -> void:
	await _go("village")
	var v: Village = main.area
	var w: VillageBuild = _works()
	var c: Vector2 = Village.POND
	var wy: float = VillageBuild.WATER_Y
	check("the pond is a basin: over a metre deep in the middle, shelving at the bank", wy - v.height_at(c.x + 2.0, c.y + 2.0) > 1.0 and wy - v.height_at(c.x + 5.5, c.y) < 0.6 and v.height_at(c.x + 9.0, c.y) > wy, "middle %.2f, near the bank %.2f" % [wy - v.height_at(c.x + 2.0, c.y + 2.0), wy - v.height_at(c.x + 5.5, c.y)])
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
	await _frames(30)
	var depth: float = wy - ember.global_position.y
	var rings: int = w.ripples
	from = ember.global_position
	Input.action_press("move_forward")
	for i in 60:
		_aim_at(from + Vector3(0, 0, 10))
		await get_tree().physics_frame
	Input.action_release("move_forward")
	var wet: float = _xz(ember.global_position, from)
	check("Ember wades: she stands on the bed with her head above water, and is not thrown back to the bank", depth > 0.9 and depth < 1.4 and main.area_name == "village" and GameState.message_text == "", "%.2f m deep" % depth)
	check("wading is slow going", wet < dry * 0.75 and wet > dry * 0.3, "%.1f m in the time %.1f m takes on land" % [wet, dry])
	check("she leaves rings on the water", w.ripples > rings + 1 and (w._rings[0].visible or w._rings[1].visible), "%d rings" % (w.ripples - rings))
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
	check("the plinth on the hill says where it went", _use("Read the plinth") and GameState.message_text.contains("WHERE THE VILLAGE DRINKS") and GameState.flag("barrow_hint"), GameState.message_text.left(40))
	GameState.clear_all_messages()
	check("...and Flick's hint turns to the well", GameState.hint().contains("WELL"))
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
	check("villagers indoors point at the well and the courses", hints >= 3, "%d lines" % hints)
	_use("Push the stone door")
	check("the barrow door in the hillside does not open from outside", main.area_name == "village" and GameState.message_text.contains("other side"), GameState.message_text.left(40))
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
	check("cistern: falling in puts her back on the last ledge, unhurt", ember.global_position.y > -0.3 and ember.global_position.z < -26.0 and GameState.hearts == hearts, "%s" % ember.global_position)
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
	check("the stone door out does not open without the blade", main.area_name == "barrow" and GameState.message_text.contains("nothing to put in it"))
	GameState.clear_all_messages()
	check("the chest is in reach on its dais", ember._nearest_interactable() != null and ember._nearest_interactable().prompt == "Open the chest")
	_use("Open the chest")
	await _frames(10)
	check("the chest holds the Emberblade", GameState.has_item("emberblade") and GameState.message_text.contains("EMBERBLADE") and GameState.message_text.contains("{attack}"))
	check("...and the next thing to do is the shield", GameState.objective.contains("Wingshield"), GameState.objective)
	GameState.clear_all_messages()
	_use("Push the stone door")
	var out: bool = await _arrive("village")
	var door := Vector3(VillageBuild.BARROW_DOOR.x, 0, VillageBuild.BARROW_DOOR.y)
	check("with the blade the door opens onto the hillside below the shrine", out and _xz(ember.global_position, door) < 4.0 and _xz(ember.global_position, door) > 1.2, "%.1f m from the door" % _xz(ember.global_position, door))
	await _frames(20)
	check("she is standing on the hill, not in it", ember.is_on_floor() and ember.global_position.y > (main.area as Village).height_at(ember.global_position.x, ember.global_position.z) - 0.1)
	_use("Push the stone door")
	var back: bool = await _arrive("barrow")
	check("after that the door works from outside too, into the blade's rest", back and ember.global_position.z < -45.0, "%s" % ember.global_position)
	b = main.area
	check("what she did down here stays done", b.watching() == 3 and b.way.position.y < -1.5 and b.chest.taken)


# ---------------------------------------------------------------- Northvale

func _part_northvale() -> void:
	_give(["emberblade", "wingshield"])
	await _go("hollow")
	var m: Meadow = main.area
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
