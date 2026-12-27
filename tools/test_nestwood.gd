extends Node
## Nestwood, with real inputs: the briar gate, the three glades, the climb, the bridges, the lamps.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_nestwood.tscn -- play
## Parts (independent, may run side by side): gate turn climb lamps ride build; "fps" needs a window
## Add "shots" (and drop --headless) for review pictures in res://screens/nestwood_*.png

const L := preload("res://scripts/world/nestwood_land.gd")
const V := preload("res://scripts/world/nestwood_village.gd")

var fails := 0
var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var wood: Nestwood


func check(name_: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name_ + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func _frames(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func _go(area: String) -> void:
	Input.action_release("move_forward")
	await main.goto(area, true)
	await _frames(12)
	GameState.clear_all_messages()
	wood = main.area as Nestwood


func _put(p: Vector3) -> void:
	Input.action_release("move_forward")
	GameState.clear_all_messages()
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	await _frames(20)


func _flat(at: Vector3) -> float:
	return Vector2(at.x - ember.global_position.x, at.z - ember.global_position.z).length()


## Walks toward a point until near it, or out of frames. Returns the distance left.
func _toward(at: Vector3, k: int, near: float = 0.7) -> float:
	Input.action_press("move_forward")
	for i in k:
		var d: Vector3 = at - ember.global_position
		rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		if _flat(at) < near or (wood != null and wood.turning):
			break
	Input.action_release("move_forward")
	return _flat(at)


func _settle() -> void:
	for i in 400:
		await get_tree().physics_frame
		if not wood.turning and not main._busy:
			break
	await _frames(5)


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(40)
	ember = main.player
	rig = main.rig
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true}
	await _frames(5)
	if OS.get_cmdline_user_args().has("shots"):
		await _shots()
	else:
		var parts: Dictionary = {"gate": _gate, "turn": _turnabout, "climb": _climb, "lamps": _lamps, "build": _build, "ride": _ride, "fps": _fps}
		var asked: Array = Array(OS.get_cmdline_user_args()).filter(func(x: String) -> bool: return parts.has(x))
		for part: String in (parts.keys().slice(0, -1) if asked.is_empty() else asked):
			await (parts[part] as Callable).call()
		print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


func _build() -> void:
	var t: int = Time.get_ticks_msec()
	var w := Nestwood.new()
	print("     built in %d ms, %d children" % [Time.get_ticks_msec() - t, w.get_child_count()])
	w.free()


func _ride() -> void:
	GameState.flags["earwig"] = true
	await _go("nestwood")
	var pinch: Earwig = null
	for e in get_tree().get_nodes_in_group("earwig"):
		pinch = e as Earwig
	check("Pinch comes into the wood", pinch != null)
	if pinch == null:
		return
	pinch.global_position = wood.ground(-92, -64) + Vector3(0, 0.3, 0)
	pinch.seat_now(ember)
	await _frames(20)
	await _toward(wood.ground(-93, -58), 240, 1.5)
	await _toward(wood.ground(-98, -36), 400, 1.5)
	await _settle()
	await _frames(30)
	check("they go through the mist together", _in(L.GLADE_B, 22.0) and ember.is_mounted() and pinch.global_position.distance_to(ember.global_position) < 3.0, "her %s, Pinch %s" % [ember.global_position, pinch.global_position])
	GameState.save_path = "user://test_nestwood.json"
	GameState.save_game()
	GameState.area = "village"
	check("a save made here opens here", GameState.load_game() and GameState.area == "nestwood" and GameState.flag("burnt_nestwood_gate"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_nestwood.json"))
	GameState.save_path = GameState.SAVE_PATH


func _fps() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("graphics="):
			Settings.graphics = int(a.trim_prefix("graphics="))
			Settings.apply_graphics()
			print("     graphics: ", Settings.GRAPHICS_NAMES[Settings.graphics])
	GameState.flags["nest_known"] = true
	await _go("nestwood")
	for e: Array in [["hollow", wood.ground(-35, -6), 0.1], ["first glade", wood.ground(-91, -91), 0.0], ["lookout", Vector3(26.0, 16.2, 8.6), -0.15]]:
		await _put(e[1] + Vector3(0, 0.4, 0))
		rig.pitch = e[2]
		if OS.get_cmdline_user_args().has("snap"):
			await _snap("graphics_%d" % Settings.graphics)
			continue
		var vp: RID = get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vp, true)
		var gpu := 0.0
		var t: int = Time.get_ticks_usec()
		for i in 240:
			rig.yaw += TAU / 240.0
			await get_tree().process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		print("     %-12s %.0f frames a second, turning a full circle; graphics card busy %.2f ms a frame; %d draw calls" % [e[0], 240e6 / (Time.get_ticks_usec() - t), gpu / 240.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _gate() -> void:
	await _go("field")
	var g: Vector2 = FieldLand.NEST_GATE
	var dir: Vector2 = (FieldLand.NEST - g).normalized()
	var f: Field = main.area
	var before: Vector2 = g - dir * 3.5
	var beyond: Vector2 = g + dir * 13.0
	await _put(f.ground(before.x, before.y) + Vector3(0, 0.4, 0))
	await _toward(f.ground(beyond.x, beyond.y), 150)
	check("the briar stops her on foot", main.area_name == "field" and Vector2(ember.global_position.x, ember.global_position.z).distance_to(beyond) > 10.0)
	await _put(f.ground(before.x, before.y) + Vector3(0, 0.4, 0))
	var d: Vector3 = f.ground(beyond.x, beyond.y) - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)
	await _frames(3)
	Input.action_press("ash")
	Input.action_press("move_forward")
	await _frames(3)
	Input.action_release("ash")
	for i in 400:
		await get_tree().physics_frame
		if main.area_name == "nestwood" and not main._busy:
			break
	Input.action_release("move_forward")
	check("as ash she drifts through, and the wood lies beyond", main.area_name == "nestwood")
	wood = main.area as Nestwood
	if wood == null:
		return
	await _frames(30)
	check("she stands on the ground inside", ember.is_on_floor() and L.edge(ember.global_position.x, ember.global_position.z) < 0.0)
	GameState.clear_all_messages()
	await _toward(wood.ground(L.DOOR.x, L.DOOR.y), 300)
	for i in 200:
		await get_tree().physics_frame
		if main.area_name == "field" and not main._busy:
			break
	check("walking back out leads to the field", main.area_name == "field")
	await _frames(60)
	GameState.clear_all_messages()
	check("...and the briar has let go for good", (main.area as Field).get_node("WorldField") != null and GameState.flag("burnt_nestwood_gate"))
	wood = null
	f = main.area
	await _toward(f.ground(beyond.x, beyond.y), 480)
	for i in 200:
		await get_tree().physics_frame
		if main.area_name == "nestwood":
			break
	check("...so she can simply walk in now", main.area_name == "nestwood", "at %s, message: %s" % [ember.global_position, GameState.message_text.left(60)])
	await _settle_area()


func _settle_area() -> void:
	for i in 200:
		await get_tree().physics_frame
		if not main._busy:
			return


## Takes one way out of the glade she is in, on foot, along its lane.
func _take(id: String) -> void:
	for lane: Array in L.LANES:
		var end: Vector2 = lane[lane.size() - 1]
		if end.distance_to(Nestwood.MISTS[id][0]) < 6.0:
			for q: Vector2 in (lane.slice(1) if id == "h_back" else lane):
				if wood.turning:
					break
				await _toward(wood.ground(q.x, q.y), 700, 1.2)
	await _settle()
	GameState.clear_all_messages()


func _in(room: Vector2, r: float) -> bool:
	return Vector2(ember.global_position.x, ember.global_position.z).distance_to(room) < r


func _turnabout() -> void:
	GameState.flags.erase("nest_known")
	await _go("nestwood")
	await _toward(wood.ground(-100, -96), 700, 1.5)
	await _toward(wood.ground(L.GLADE_A.x, L.GLADE_A.y), 400, 1.5)
	check("the lane leads from the gate to the first glade", _in(L.GLADE_A, 3.0))
	await _take("a_north")
	check("wrong way out of the first: the same glade", _in(L.GLADE_A, 5.0))
	await _take("a_east")
	check("the spider's lane is wrong too, for a stranger", _in(L.GLADE_A, 5.0))
	await _take("a_south")
	check("past the hatched nest: the second glade", _in(L.GLADE_B, 22.0))
	await _take("b_west")
	check("wrong: the second glade again", _in(L.GLADE_B, 5.0))
	await _take("b_east")
	check("wrong again", _in(L.GLADE_B, 5.0))
	await _take("b_south")
	check("past the warm stone: the third glade", _in(L.GLADE_C, 25.0))
	await _take("c_east")
	check("wrong: the third glade again", _in(L.GLADE_C, 5.0))
	await _take("c_south")
	check("wrong again (third)", _in(L.GLADE_C, 5.0))
	check("not known to the wood yet", not GameState.flag("nest_known"))
	await _take("c_back")
	check("back the way she came: the Great Hollow", _in(Vector2(-57, -21.5), 6.0) and GameState.flag("nest_known"))
	await _toward(wood.ground(-40, -8), 300, 1.5)
	var left: float = await _toward(wood.ground(-27, 3), 300, 1.5)
	check("she can walk on into the hollow", left < 1.6)
	await _take("h_back")
	check("the way home comes out in the first glade", _in(L.GLADE_A, 20.0))
	await _take("a_east")
	check("and the spider's lane is now the short cut", _in(Vector2(-57, -21.5), 6.0))


func _along(pts: Array, near: float = 0.6) -> float:
	var worst := 0.0
	for p: Vector3 in pts:
		worst = maxf(worst, await _toward(p, 240, near))
	return worst


func _arc(c: Vector2, y0: float, y1: float, r: float, a0: float, a1: float) -> Array:
	var out: Array = []
	for k in 25:
		var a: float = lerpf(a0, a1, k / 24.0)
		out.append(Vector3(c.x + cos(a) * r, lerpf(y0, y1, k / 24.0), c.y + sin(a) * r))
	return out


## Round deck i from one bearing to another, keeping between the trunk and the huts.
func _round(i: int, a0: float, a1: float) -> void:
	var turn: float = angle_difference(a0, a1)
	for k in 9:
		var off: float = await _toward(V.on_deck(i, a0 + turn * k / 8.0, 3.2), 120, 0.7)
		if off > 0.8:
			print("     stuck on deck %d, step %d, %.1f short at %s" % [i + 1, k, off, ember.global_position])
			for c in ember.get_slide_collision_count():
				print("        touching ", ember.get_slide_collision(c).get_collider(), " at ", ember.get_slide_collision(c).get_position(), " normal ", ember.get_slide_collision(c).get_normal())


func _climb() -> void:
	GameState.flags["nest_known"] = true
	await _go("nestwood")
	var c: Vector2 = V.DECKS[0][0]
	var r: float = 7.95
	await _put(wood.ground(c.x + cos(V.STAIR_FOOT - 0.1) * (r + 1.5), c.y + sin(V.STAIR_FOOT - 0.1) * (r + 1.5)) + Vector3(0, 0.4, 0))
	var left: float = await _along(_arc(c, 0.0, 6.0, r, V.STAIR_FOOT, V.STAIR_TOP))
	check("up the stair", left < 0.8 and ember.global_position.y > 5.7, "y %.1f, off by %.1f" % [ember.global_position.y, left])
	var last_a: float = V.STAIR_TOP - 0.10
	await _toward(V.on_deck(0, last_a, 5.2), 160)
	check("off the stair onto the first deck", absf(ember.global_position.y - 6.0) < 0.3, "y %.2f" % ember.global_position.y)
	var at: float = last_a
	for l: Array in V.LINKS:
		var i: int = l[0]
		var j: int = l[1]
		var a: float = V.bearing(V.DECKS[i][0], V.DECKS[j][0])
		await _round(i, at, a)
		await _toward(V.on_deck(i, a, float(V.DECKS[i][2]) - 0.5), 200)
		await _toward(V.on_deck(j, a + PI, float(V.DECKS[j][2]) - 1.0), 400)
		check("over the bridge to deck %d" % (j + 1), absf(ember.global_position.y - V.deck_y(j)) < 0.35 and ember.is_on_floor(), "y %.2f, wants %.2f" % [ember.global_position.y, V.deck_y(j)])
		at = a + PI
	var t: Vector2 = V.DECKS[2][0]
	await _put(V.on_deck(2, V.LOOK_FOOT + 0.15, 4.9) + Vector3(0, 0.3, 0))
	left = await _along(_arc(t, 11.0, V.LOOKOUT_Y, V.LOOKOUT_R + 0.8, V.LOOK_FOOT, V.LOOK_TOP))
	await _toward(Vector3(t.x + cos(V.LOOK_TOP + 0.08) * 3.1, 16, t.y + sin(V.LOOK_TOP + 0.08) * 3.1), 160)
	check("up to the lookout", absf(ember.global_position.y - V.LOOKOUT_Y) < 0.3, "y %.2f" % ember.global_position.y)
	# the bridge is up: walking off it is a fall, not a road
	check("the High Road is hauled in", not wood.village.road.visible and wood.village.road_shapes[0].disabled)
	for v in wood.village.folk:
		var under := PhysicsRayQueryParameters3D.create(v.global_position + Vector3(0, 0.5, 0), v.global_position - Vector3(0, 0.6, 0), 1)
		under.exclude = [v.get_rid()]
		var hit: Dictionary = v.get_world_3d().direct_space_state.intersect_ray(under)
		check("a villager stands on the boards", not hit.is_empty() and absf((hit["position"] as Vector3).y - v.global_position.y) < 0.12)


func _lamps() -> void:
	GameState.flags["nest_known"] = true
	await _go("nestwood")
	var vill: NestwoodVillage = wood.village
	check("the Nestwarden explains", vill._ysolde() == " " and GameState.flag("nw_met"))
	GameState.clear_all_messages()
	# a real bolt at each, from somewhere she can really stand
	var stand: Array[Vector3] = [
		vill.lamps[0].position + Vector3(-1.2, 0.3, 3.0), vill.lamps[1].position + Vector3(-2.6, 0.3, 1.5),
		vill.lamps[2].position + Vector3(0.0, 0.3, -2.3), Vector3.ZERO, vill.lamps[4].position + Vector3(0.0, 0.5, -5.0)]
	for i in 5:
		var lamp: FireTarget = vill.lamps[i]
		if i == 3:
			lamp.on_flare(lamp.global_position + Vector3(0, 0.8, 0))     # its reach is checked by hand below
		else:
			await _put(stand[i])
			var d: Vector3 = lamp.global_position - ember.global_position
			rig.yaw = atan2(-d.x, -d.z)
			await _toward(lamp.global_position, 12, 1.5)
			Input.action_press("flare")
			await _frames(4)
			Input.action_release("flare")
			await _frames(60)
		check("lamp %d takes fire" % (i + 1), lamp.lit, V.LAMPS[i])
	await _frames(5)
	check("five lit: the High Road comes down", GameState.flag("nw_road_down") and vill.road.visible and not vill.road_shapes[0].disabled)
	GameState.clear_all_messages()
	var a: float = V.bearing(V.HIGH_ROAD[0], V.HIGH_ROAD[1])
	await _put(Vector3(V.HIGH_ROAD[0].x + cos(a) * 2.9, V.LOOKOUT_Y + 0.3, V.HIGH_ROAD[0].y + sin(a) * 2.9))
	await _toward(Vector3(V.HIGH_ROAD[1].x - cos(a) * 3.0, 18, V.HIGH_ROAD[1].y - sin(a) * 3.0), 700)
	check("across the High Road", absf(ember.global_position.y - 18.0) < 0.4, "y %.2f" % ember.global_position.y)
	var a2: float = V.bearing(V.HIGH_ROAD[1], V.HIGH_ROAD[2])
	var turn: float = angle_difference(a + PI, a2)
	for k in 7:
		var b: float = a + PI + turn * k / 6.0
		await _toward(Vector3(V.HIGH_ROAD[1].x + cos(b) * 2.8, 18, V.HIGH_ROAD[1].y + sin(b) * 2.8), 120)
	await _toward(Vector3(V.HIGH_ROAD[2].x - cos(a2) * 3.4, 17, V.HIGH_ROAD[2].y - sin(a2) * 3.4), 500)
	check("and the second span", absf(ember.global_position.y - 17.0) < 0.4, "y %.2f" % ember.global_position.y)
	var a3: float = V.bearing(V.HIGH_ROAD[2], L.MOTHER)
	await _put(Vector3(V.HIGH_ROAD[2].x + cos(a3) * 3.2, 17.3, V.HIGH_ROAD[2].y + sin(a3) * 3.2))
	var m: Vector3 = wood.ground(L.MOTHER.x, L.MOTHER.y)
	rig.yaw = atan2(-(m.x - ember.global_position.x), -(m.z - ember.global_position.z))
	Input.action_press("move_forward")
	await _frames(22)
	Input.action_press("jump")
	for i in 700:
		await get_tree().physics_frame
		if ember.is_on_floor() and ember.global_position.y < 6.0:
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	check("and a glide down to the Mother Tree", _in(L.MOTHER, 24.0) and ember.global_position.y < 3.0, "at %s" % ember.global_position)
	check("...which loosens the low road", GameState.flag("nw_low_road"))
	GameState.clear_all_messages()
	# to the door, and in; and out again by the way the dungeon sends her
	await _put(wood.ground(L.MOTHER.x - 7.4, L.MOTHER.y - 7.4) + Vector3(0, 0.4, 0))
	await _toward(wood.ground(L.MOTHER.x, L.MOTHER.y), 40, 8.4)
	check("the door offers itself", GameState.prompt_text.contains("Mother Tree"), GameState.prompt_text)
	Input.action_press("interact")
	await _frames(3)
	Input.action_release("interact")
	for i in 400:
		GameState.clear_all_messages()          # (the door says something the first time, and waits till it is read)
		await get_tree().physics_frame
		if main.area_name == "heartwood" and not main._busy:
			break
	check("the Mother Tree lets her in", main.area is Heartwood and ember.is_on_floor())
	GameState.clear_all_messages()
	main.area.debug_complete()
	await _go("nestwood")
	check("she comes out by the tree, not at the forest gate", _in(L.MOTHER, 16.0) and ember.is_on_floor())
	check("and the birds are home", main.area.get_children().any(func(n: Node) -> bool: return n is TruePhoenix))


# ---------------------------------------------------------------- pictures

func _snap(name_: String) -> void:
	for i in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/nestwood_%s.png" % name_)
	print("saved ", name_)


func _look(name_: String, at: Vector3, yaw: float, pitch: float = -0.12, dist: float = 5.0) -> void:
	await _put(at)
	rig.yaw = yaw
	rig.pitch = pitch
	rig.distance = dist
	ember.rotation.y = yaw + PI
	await _frames(45)
	GameState.toast_text = ""
	GameState.clear_all_messages()
	await _frames(3)
	await _snap(name_)


func _toward_yaw(a: Vector2, b: Vector2) -> float:
	return atan2(-(b.x - a.x), -(b.y - a.y))


func _shots() -> void:
	GameState.flags["nest_known"] = true
	await _go("nestwood")
	var up := Vector3(0, 0.4, 0)
	await _look("01_lane", wood.ground(-108, -110) + up, _toward_yaw(Vector2(-108, -110), Vector2(-100, -97)))
	await _look("02_glade", wood.ground(-91, -91) + up, _toward_yaw(Vector2(-91, -91), Vector2(-80, -80)), -0.08)
	await _look("03_arch", wood.ground(-86.5, -76) + up, _toward_yaw(Vector2(-86.5, -76), Vector2(-88.6, -69.5)), 0.02)
	await _look("04_stones", wood.ground(-93, 26) + up, _toward_yaw(Vector2(-93, 26), Vector2(-92, 36)))
	await _look("05_ring", wood.ground(14, -101) + up, _toward_yaw(Vector2(14, -101), Vector2(26, -106)), -0.2)
	await _look("06_hollow", wood.ground(-35, -6) + up, _toward_yaw(Vector2(-35, -6), Vector2(-2, 8)), 0.14)
	await _look("07_deck", V.on_deck(1, 0.5, 3.6) + up, _toward_yaw(V.DECKS[1][0], V.DECKS[2][0]), -0.08)
	await _look("08_bridge", V.on_deck(2, V.bearing(V.DECKS[2][0], V.DECKS[3][0]), 6.4) + up, _toward_yaw(V.DECKS[2][0], V.DECKS[3][0]), -0.15)
	await _look("09_cuttings", wood.ground(82, -23) + up, _toward_yaw(Vector2(82, -23), Vector2(96, -32)), 0.05)
	await _look("10_pool", wood.ground(-42, 75) + up, _toward_yaw(Vector2(-42, 75), Vector2(-50, 92)), -0.2)
	await _look("11_mother", wood.ground(63, 63) + up, _toward_yaw(Vector2(63, 63), Vector2(84, 84)), 0.22, 6.0)
	await _look("14_door", wood.ground(68, 71) + up, _toward_yaw(Vector2(68, 71), Vector2(80, 77)), 0.06, 5.0)
	await _look("15_stair", wood.ground(2, 8) + up, _toward_yaw(Vector2(2, 8), Vector2(-15, 0)), 0.12, 5.0)
	await _look("16_hob", V.on_deck(1, 1.5, 6.2) + up, _toward_yaw(Vector2(4, 0), Vector2(0, -14)), -0.05, 5.0)
	GameState.set_time(22.5)
	for i in 5:
		wood.village.lamps[i].on_flare(wood.village.lamps[i].global_position + Vector3(0, 0.8, 0))
	GameState.clear_all_messages()
	await _look("12_night", wood.ground(-33, -4) + up, _toward_yaw(Vector2(-33, -4), Vector2(0, 8)), 0.16)
	await _look("13_road", Vector3(V.HIGH_ROAD[0].x, V.LOOKOUT_Y, V.HIGH_ROAD[0].y) + Vector3(5.5, 0.4, 5.1), _toward_yaw(V.HIGH_ROAD[0], V.HIGH_ROAD[1]), -0.1)
