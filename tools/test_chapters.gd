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
