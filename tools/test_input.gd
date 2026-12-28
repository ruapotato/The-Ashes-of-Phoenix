extends SceneTree
## Controller + keyboard coverage:  ./godot --headless -s tools/test_input.gd -- play
var fails := 0
func check(name: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 30:
		await physics_frame
	var gs: Node = root.get_node("GameState")
	var sfx: Node = root.get_node("Sfx")
	# every gameplay action has a key/mouse binding and a controller binding
	for a: String in ["move_left", "move_right", "move_forward", "move_back", "jump", "interact", "attack", "block", "flare", "ash", "egg", "rekindle", "breath", "drink", "hint", "whistle", "map", "pause"]:
		var kb := false
		var pad := false
		for e: InputEvent in InputMap.action_get_events(a):
			if e is InputEventKey or e is InputEventMouseButton:
				kb = true
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				pad = true
		check("action '%s' has keyboard/mouse and controller bindings" % a, kb and pad)
	for a: String in ["cam_left", "cam_right", "cam_up", "cam_down"]:
		check("camera action '%s' is on the right stick" % a, InputMap.action_get_events(a).size() > 0)
	# no two actions share a controller button
	var seen := {}
	var clash := ""
	for a: StringName in InputMap.get_actions():
		if str(a).begins_with("ui_"):
			continue
		for e: InputEvent in InputMap.action_get_events(a):
			if e is InputEventJoypadButton:
				var k: int = (e as InputEventJoypadButton).button_index
				if seen.has(k) and seen[k] != a:
					clash += "%s/%s on %d  " % [seen[k], a, k]
				seen[k] = a
	check("no controller button does two things", clash == "", clash)
	# the device switch follows the last thing touched
	var jb := InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_A
	jb.pressed = true
	Input.parse_input_event(jb)
	await physics_frame
	await physics_frame
	check("pressing a pad button switches prompts to the controller", gs.pad_active and gs.key_label("jump") == "A" and gs.keys_text("Hold {block}") == "Hold LB", gs.keys_text("{jump} {block} {map}"))
	jb = InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_A
	Input.parse_input_event(jb)
	var k := InputEventKey.new()
	k.physical_keycode = KEY_W
	k.pressed = true
	Input.parse_input_event(k)
	await physics_frame
	await physics_frame
	check("pressing a key switches them back", not gs.pad_active and gs.key_label("jump") == "Space", gs.keys_text("{jump} {block} {map}"))
	k = InputEventKey.new()
	k.physical_keycode = KEY_W
	Input.parse_input_event(k)
	# left stick walks her, analogue
	gs.message_text = ""
	var p: CharacterBody3D = get_first_node_in_group("player")
	for i in 20:
		await physics_frame
	var from: Vector3 = p.global_position
	var jm := InputEventJoypadMotion.new()
	jm.axis = JOY_AXIS_LEFT_Y
	jm.axis_value = -1.0
	Input.parse_input_event(jm)
	for i in 60:
		await physics_frame
	var moved: float = (p.global_position - from).length()
	jm = InputEventJoypadMotion.new()
	jm.axis = JOY_AXIS_LEFT_Y
	jm.axis_value = 0.0
	Input.parse_input_event(jm)
	check("left stick walks Ember", moved > 2.0, "%.2f m in 1 s" % moved)
	# right stick turns the camera
	var cam: Node3D = main.get("camera_rig") as Node3D if main.get("camera_rig") else null
	if cam == null:
		for n: Node in main.find_children("*", "Node3D", true, false):
			if n.get("yaw") != null and n.get("pitch") != null:
				cam = n
				break
	var yaw0: float = float(cam.get("yaw"))
	jm = InputEventJoypadMotion.new()
	jm.axis = JOY_AXIS_RIGHT_X
	jm.axis_value = 1.0
	Input.parse_input_event(jm)
	for i in 30:
		await process_frame
	jm = InputEventJoypadMotion.new()
	jm.axis = JOY_AXIS_RIGHT_X
	Input.parse_input_event(jm)
	check("right stick turns the camera", absf(float(cam.get("yaw")) - yaw0) > 0.3, "%.2f rad" % (float(cam.get("yaw")) - yaw0))
	# the shield button also turns the camera to look the way she faces; the trigger beside it does nothing at all
	var her: Node3D = get_first_node_in_group("player")
	jm = InputEventJoypadMotion.new()
	jm.axis = JOY_AXIS_TRIGGER_LEFT
	jm.axis_value = 1.0
	Input.parse_input_event(jm)
	await process_frame
	await process_frame
	check("the left trigger does not raise the shield", not Input.is_action_pressed("block"))
	jm = InputEventJoypadMotion.new()
	jm.axis = JOY_AXIS_TRIGGER_LEFT
	Input.parse_input_event(jm)
	cam.set("yaw", her.rotation.y + PI + 2.0)
	jb = InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_LEFT_SHOULDER
	jb.pressed = true
	Input.parse_input_event(jb)
	for i in 50:
		await process_frame
	jb = InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_LEFT_SHOULDER
	Input.parse_input_event(jb)
	check("raising the shield brings the camera round to where she looks", absf(angle_difference(float(cam.get("yaw")), her.rotation.y + PI)) < 0.1, "%.2f rad off" % angle_difference(float(cam.get("yaw")), her.rotation.y + PI))
	await process_frame
	await process_frame
	# held, the shield stays up, whatever the devices say when they are asked; and it comes down if the window is left
	jb = InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_LEFT_SHOULDER
	jb.pressed = true
	Input.parse_input_event(jb)
	var stays := true
	for i in 90:
		await process_frame
		stays = stays and (i < 2 or Input.is_action_pressed("block"))
	check("the shield stays up as long as the bumper is held", stays)
	gs.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check("and comes down if the window is left meanwhile", not Input.is_action_pressed("block"))
	jb = InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_LEFT_SHOULDER
	Input.parse_input_event(jb)
	await process_frame
	# her back to a wall of any kind, the camera keeps its distance
	var least := 9.0
	for i: int in [0, 1, 3]:
		var hut: Array = main.get("area").HUTS[i]          # (by name only: this script is read before the game's own are)
		var c := Vector2(hut[0], hut[1])
		for turn: float in [0.0, PI * 0.5, PI]:
			var out_ := Vector2(sin(turn + 0.8), cos(turn + 0.8))
			var at_: Vector2 = c + out_ * (3.0 * float(hut[3]) + 0.8)
			her.global_position = main.get("area").ground(at_.x, at_.y) + Vector3(0, 0.1, 0)
			her.rotation.y = turn + 0.8
			cam.set("yaw", her.rotation.y + PI)
			await physics_frame
			await physics_frame
			cam.call("settle")
			least = minf(least, float(cam.get("_out")))
	check("with a wall at her back the camera finds room", least > 1.8, "nearest %.2f m" % least)
	# Start opens the pause menu, Back opens the map; B closes either (once it is let go)
	var hud: Node = main.get("hud")
	var results: Array[bool] = []
	for btn: JoyButton in [JOY_BUTTON_START, JOY_BUTTON_BACK]:
		jb = InputEventJoypadButton.new()
		jb.button_index = btn
		jb.pressed = true
		Input.parse_input_event(jb)
		await process_frame
		await process_frame
		var opened: bool = paused and (hud.pause_open and not hud.map_open if btn == JOY_BUTTON_START else hud.map_open and not hud.pause_open)
		jb = InputEventJoypadButton.new()
		jb.button_index = btn
		Input.parse_input_event(jb)
		jb = InputEventJoypadButton.new()
		jb.button_index = JOY_BUTTON_B
		jb.pressed = true
		Input.parse_input_event(jb)
		await process_frame
		await process_frame
		jb = InputEventJoypadButton.new()
		jb.button_index = JOY_BUTTON_B
		Input.parse_input_event(jb)
		for i in 8:
			await process_frame
		results.append(opened and not hud.map_open and not hud.pause_open and not paused)
	check("Start opens the pause menu and pauses; B closes it", results[0])
	check("Back opens the map and pauses; B closes it", results[1])
	check("the prompts name the new buttons", gs.PAD_LABELS["pause"] == "Start" and gs.PAD_LABELS["map"] == "Back" and gs.KEY_LABELS["pause"] == "Esc" and gs.KEY_LABELS["map"] == "Tab")
	# no leftover {tokens} that the labels do not know
	var bad := ""
	var re := RegEx.new()
	re.compile("\\{([a-z_]+)\\}")
	var dir := ["res://scripts", "res://scripts/world", "res://scripts/ui", "res://scripts/player"]
	for d: String in dir:
		for f: String in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				for m: RegExMatch in re.search_all(FileAccess.get_file_as_string(d + "/" + f)):
					if not gs.KEY_LABELS.has(m.get_string(1)) or not gs.PAD_LABELS.has(m.get_string(1)):
						bad += f + ":" + m.get_string(1) + " "
	check("every {button} named in the text has a keyboard and a controller name", bad == "", bad)
	# recorded music
	for th: String in sfx.FILE_THEMES:
		sfx.set_music(th)
		await process_frame
		check("music '%s' loads from file and plays, looping" % th, sfx.music_playing() and (sfx._file[th] as AudioStreamOggVorbis).loop)
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
