extends Node
## Every chapter on the title screen begins where it says, standing up, with what she would have by then.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_chapters.tscn -- play        ("shots" with a window)

var fails := 0
var main: Node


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
	GameState.time_scale = 0.0
	var had: bool = FileAccess.file_exists(Chapters.SAVE)
	for n in Chapters.LIST.size():
		var c: Array = Chapters.LIST[n]
		if not Chapters.offered(n, main.UNBUILT):
			print("      (not built yet: %s)" % c[0])
			continue
		var want := 0
		for k in n + 1:
			want += (Chapters.LIST[k][3] as Array).size()
		Chapters.begin(n)
		main.area_name = str(c[2])
		await main.goto(str(c[1]), true)
		await _frames(60)
		GameState.clear_all_messages()
		await _frames(30)
		var e: EmberPlayer = main.player
		check("%s" % c[0], main.area_name == c[1] and e.is_on_floor() and GameState.hearts == int(c[5]) and GameState.items.size() == want, "at %s with %d things and %d hearts" % [e.global_position.round(), GameState.items.size(), GameState.max_hearts])
		check("      Flick has something to say about it", GameState.hint().begins_with("Flick"), GameState.hint().left(90))
		if OS.get_cmdline_user_args().has("shots"):
			for i in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://screens/chapter_%02d.png" % n)
	await _aerie_door()
	await _town_mouth()
	await _split_root()
	await _ash_gate()
	await _gorge_stairs()
	await _ridden_indoors()
	await _title_again()
	if not had and FileAccess.file_exists(Chapters.SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Chapters.SAVE))
	print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


## In at the Aerie's door from the canyon on her own feet, and out again the way the dungeon ends.
func _aerie_door() -> void:
	var n: int = Chapters.LIST.find_custom(func(c: Array) -> bool: return c[1] == "aerie")
	Chapters.begin(n)
	main.area_name = "aerie"
	await main.goto("canyon", true)
	await _frames(40)
	GameState.clear_all_messages()
	check("the canyon, at the Aerie's door", main.player.is_on_floor() and main.player.global_position.z < -60.0, str(main.player.global_position.round()))
	Input.action_press("move_forward")
	for i in 700:
		main.rig.yaw = 0.0
		if GameState.message_text != "":
			GameState.clear_all_messages()
		await get_tree().physics_frame
		if main.area_name == "aerie":
			break
	Input.action_release("move_forward")
	await _frames(90)
	GameState.clear_all_messages()
	check("she walks in under the feathers", main.area_name == "aerie" and main.area is Aerie, str(main.player.global_position.round()))
	if not main.area is Aerie:
		return
	main.area.debug_complete()
	main.area.exit_it.action.call()
	for i in 600:
		await get_tree().physics_frame
		if main.area_name == "canyon" and not main._busy:
			break
	await _frames(60)
	GameState.clear_all_messages()
	check("and out again when it is done", main.area_name == "canyon" and main.player.is_on_floor() and GameState.flag("aerie_done"), str(main.player.global_position.round()))


func _prompt(part: String) -> Interactable:
	for n in get_tree().get_nodes_in_group("interactable"):
		if n is Interactable and (n as Interactable).is_inside_tree() and (n as Interactable).prompt.contains(part):
			return n
	return null


## Goes in as a player does: stands her in front of it, sees that it is offered, and presses the button.
func _press(it: Interactable, out: Vector3) -> bool:
	main.player.global_position = it.global_position + out * 1.1 + Vector3(0, 0.2, 0)
	main.player.velocity = Vector3.ZERO
	await _frames(40)
	GameState.clear_all_messages()
	await _frames(20)
	if GameState.prompt_text != it.prompt:
		print("      (offered instead: \"%s\", she is at %s, it is at %s)" % [GameState.prompt_text, main.player.global_position, it.global_position])
		return false
	Input.action_press("interact")
	await _frames(3)
	Input.action_release("interact")
	return true


func _reach(name_: String) -> bool:
	for i in 600:
		await get_tree().physics_frame
		if main.area_name == name_ and not main._busy:
			break
	await _frames(60)
	return main.area_name == name_


func _read_all() -> String:
	var all := ""
	for i in 900:
		await get_tree().physics_frame
		if GameState.message_text != "" and not all.contains(GameState.message_text):
			all += GameState.message_text
		if GameState.message_text != "":
			GameState.clear_message()
	return all


## The barred stair in Sunreach: shut before the Aerie, opened by Harrow after it, open still the next time, and back out.
func _town_mouth() -> void:
	Chapters.begin(8)
	await main.goto("town", true)
	await _frames(30)
	GameState.clear_all_messages()
	_prompt("Look through the bars").action.call()
	check("before the Aerie the stair is barred", GameState.message_text.contains("Closed by order") and not GameState.flag("understair_open"))
	GameState.clear_all_messages()
	Chapters.begin(9)
	await main.goto("town", true)
	await _frames(30)
	GameState.clear_all_messages()
	check("after it she is told where to go", GameState.objective.contains("Dawnbell"), GameState.objective)
	_prompt("Look through the bars").action.call()
	var t: String = await _read_all()
	check("Harrow comes with the key", t.contains("Harrow") and t.contains("I think that's you") and GameState.flag("understair_open"))
	await main.goto("village", true)
	await main.goto("town", true)
	await _frames(30)
	GameState.clear_all_messages()
	var down: Interactable = _prompt("Go down the Under-Stair")
	check("it is still open the next time", down != null)
	if down == null:
		return
	check("a player at the bars is offered the way down, and takes it", await _press(down, (down.get_parent() as Node3D).global_basis.z))
	check("and leads down", await _reach("understair") and main.area is UnderStair and main.player.is_on_floor())
	GameState.clear_all_messages()
	main.area.debug_complete()
	main.goto("town")
	check("the way out is in Sunreach, by the mouth", await _reach("town") and main.player.is_on_floor() and _prompt("Go down the Under-Stair").global_position.distance_to(main.player.global_position) < 9.0, str(main.player.global_position.round()))
	check("and then: home", GameState.objective.contains("Hearthvale"), GameState.objective)


## The split root in Hearthvale: only there when the Under-Stair is done; down it, and back up.
func _split_root() -> void:
	Chapters.begin(9)
	await main.goto("village", true)
	await _frames(20)
	check("no split root before its time", _prompt("Go down into the split") == null)
	Chapters.begin(10)
	await main.goto("field", true)
	await _frames(20)
	check("from anywhere else, home is where to go", GameState.objective.contains("Hearthvale"), GameState.objective)
	await main.goto("village", true)
	await _frames(20)
	GameState.clear_all_messages()
	var d: Interactable = _prompt("Go down into the split")
	check("then the root has split", d != null and GameState.objective.contains("split root"), GameState.objective)
	if d == null:
		return
	var out: Vector3 = (d.get_parent() as Node3D).global_basis.z
	check("a player at the split is offered it", await _press(d, out))
	await _read_all()
	check("...and again, once that has been read", await _press(d, out))
	check("and leads down into the Hollow", await _reach("thehollow") and main.area is TheHollow and main.player.is_on_floor())
	GameState.clear_all_messages()
	await main.goto("village")
	await _reach("village")
	check("coming up she stands beside it", main.player.is_on_floor() and _prompt("Go down into the split").global_position.distance_to(main.player.global_position) < 5.0, str(main.player.global_position))


## Playing a chapter must never touch the real journey, nor take its place under Continue.
func _title_again() -> void:
	var mine := "user://test_real_journey.json"
	GameState.new_game()
	GameState.save_path = mine
	GameState.sunstones = 77
	GameState.area = "village"
	GameState.flags["game_done"] = true
	GameState.save_game()
	await main._show_title()
	check("the title offers Continue, with its flame", main.hud.menu.has_save and main.hud.menu.finished_once)
	main.hud.menu.chapter_chosen.emit(2)
	await _reach("field")
	await _frames(80)
	check("a chapter saves in its own place", GameState.save_path == Chapters.SAVE and not GameState.flag("game_done"))
	GameState.save_game()
	await main._show_title()
	main.hud.menu.continue_chosen.emit()
	await _frames(200)
	check("back at the title, Continue is the real journey again", GameState.sunstones == 77 and GameState.save_path == mine, "%d %s" % [GameState.sunstones, GameState.save_path])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(mine))


func _walk_to(p: Vector3, name_: String) -> bool:
	Input.action_press("move_forward")
	for i in 900:
		var d: Vector3 = p - main.player.global_position
		main.rig.yaw = atan2(-d.x, -d.z)
		if GameState.message_text != "":
			GameState.clear_all_messages()
		await get_tree().physics_frame
		if main.area_name == name_ or main._busy:
			break
	Input.action_release("move_forward")
	return await _reach(name_)


## The gate in the south-west of the field: shut to her before the Aerie, a way through after it, and back again.
func _ash_gate() -> void:
	Chapters.begin(9)
	await main.goto("ashlands", true)
	await _frames(60)
	GameState.clear_all_messages()
	check("the Ashlands are there, and Flick has a word for them", main.area is Ashlands and main.player.is_on_floor() and GameState.hint() == Ashlands.hint(), GameState.hint().left(70))
	await main.goto("field", true)
	await _frames(60)
	GameState.clear_all_messages()
	var here: Vector3 = main.player.global_position
	check("back in the field she stands by the gate", main.player.is_on_floor() and Vector2(here.x + 471.0, here.z - 300.0).length() < 16.0, str(here.round()))
	check("and can walk through it again", await _walk_to(Vector3(-476.0, here.y, 300.0), "ashlands"), str(main.player.global_position.round()))
	var gate: Vector2 = AshLand.GATE
	check("out by the same gate, on foot", await _walk_to(Vector3(gate.x, 0, gate.y) + Vector3(gate.x, 0, gate.y).normalized() * 8.0, "field"))
	here = main.player.global_position
	check("...and on her feet beside it in the field", main.player.is_on_floor() and Vector2(here.x + 471.0, here.z - 300.0).length() < 16.0, str(here.round()))
	GameState.clear_all_messages()
	await main.goto("glasshouse", true)
	await _frames(40)
	check("the glasshouse is there", main.area is AshGlasshouse and main.player.is_on_floor() and GameState.hint().begins_with("Flick"))
	GameState.clear_all_messages()


## Riding Pinch (or sitting in the boat) when the place under her goes away: she must land on her own feet wherever she is.
func _ridden_indoors() -> void:
	for to: String in ["keep", "sanctum", "mine", "village", "town"]:
		Chapters.begin(6)
		await main.goto("field", true)
		await _frames(60)
		GameState.clear_all_messages()
		var bug: Node = null
		for e in get_tree().get_nodes_in_group("earwig"):
			if e is Earwig and (e as Earwig).mountable:
				bug = e
		if bug == null:
			check("Pinch is in the field", false)
			return
		bug.seat_now(main.player)
		await _frames(10)
		var rode: bool = main.player.is_mounted()
		await main.goto(to, true)
		await _frames(90)
		GameState.clear_all_messages()
		var e2: EmberPlayer = main.player
		check("ridden into %s, she stands on something" % to, rode and (e2.is_mounted() or (e2.is_on_floor() and not e2._body_shape.disabled)), "%s, %s" % [e2.global_position.round(), "still riding" if e2.is_mounted() else "on foot"])


## Down the stair from either side of the gorge, and out where she came in.
func _gorge_stairs() -> void:
	Chapters.begin(3)
	for side: String in ["village", "field"]:
		main.area_name = side
		await main.goto("gorge", true)
		await _frames(60)
		GameState.clear_all_messages()
		check("the gorge floor, from the %s" % side, main.area is Gorge and main.player.is_on_floor() and GameState.hint() == Gorge.hint(), str(main.player.global_position.round()))
		await main.goto(side, true)
		await _frames(60)
		GameState.clear_all_messages()
		var e: EmberPlayer = main.player
		var stair: Node3D = main.area.find_children("*", "GorgeStair", true, false)[0] if not main.area.find_children("*", "GorgeStair", true, false).is_empty() else null
		check("and out by its stair", stair != null and e.is_on_floor(), str(e.global_position.round()))
		if stair == null:
			return
		var fwd: float = main.rig.yaw
		check("...and back down it on foot", await _walk_back_down(fwd), main.area_name)


## Turns round and walks the way she came out of.
func _walk_back_down(yaw: float) -> bool:
	Input.action_press("move_forward")
	for i in 500:
		main.rig.yaw = yaw + PI
		if GameState.message_text != "":
			GameState.clear_all_messages()
		await get_tree().physics_frame
		if main._busy or main.area_name == "gorge":
			break
	Input.action_release("move_forward")
	return await _reach("gorge")
