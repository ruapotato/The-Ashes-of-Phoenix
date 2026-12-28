extends SceneTree
## Title screen, opening, pause menu, options and the pointer rules.
##
##   ./godot --headless --fixed-fps 60 -s tools/test_menu.gd -- menutest
##   ./godot --fixed-fps 60 -s tools/test_menu.gd -- menutest shots windowed nograb     (also renders screens/menu_*.png)
##
## Runs WITHOUT "play", so the real title flow is under test. The save and the settings are pointed at scratch
## files before the game is created; the player's real save and settings are never opened for writing
## (checked at the end). With "shots" the fullscreen checks are skipped so the desktop is left alone.

const OUT := "res://screens/"

var fails := 0
var gs: Node
var main: Node
var hud: Node
var menu: Node
var shots := false
var tmp_save := ""
var tmp_cfg := ""
## Settings (the script, for its statics). Loaded at run time: a -s script is compiled before the autoloads
## exist, so it cannot name any class that mentions GameState.
var st: Variant


func check(name: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func pad(button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	Input.parse_input_event(e)
	await frames(3)
	e = InputEventJoypadButton.new()
	e.button_index = button
	Input.parse_input_event(e)
	await frames(3)


func key(code: Key, alt: bool = false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.alt_pressed = alt
	e.pressed = true
	Input.parse_input_event(e)
	await frames(3)
	e = InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	Input.parse_input_event(e)
	await frames(3)


func stick(axis: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = v
	Input.parse_input_event(e)
	await frames(3)


## Moves the selection with the D-pad until the named item is chosen.
func pick(id: String) -> bool:
	for i in 12:
		if menu.selected_id() == id:
			return true
		await pad(JOY_BUTTON_DPAD_DOWN)
	return menu.selected_id() == id


func wait_for(cond: Callable, max_frames: int = 900) -> bool:
	# (places are now read and made on other cores while frames go by, and without a window those go by by the thousand: so it is
	# given some seconds of the clock as well)
	var since: int = Time.get_ticks_msec()
	var i := 0
	while i < max_frames or Time.get_ticks_msec() - since < 20000:
		if cond.call():
			return true
		await process_frame
		i += 1
	return cond.call()


func shot(file: String) -> void:
	if not shots:
		return
	await frames(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + file)
	print("  wrote screens/" + file)


## The window mode: what Settings asked for and, where there is a real window, what the window says.
func mode_is(m: int) -> bool:
	if st.applied_mode != m:
		return false
	return DisplayServer.get_name() == "headless" or root.mode == m


func mode_note() -> String:
	return "asked %d, window %d, %s" % [st.applied_mode, root.mode, DisplayServer.get_name()]


func _hash(path: String) -> String:
	return FileAccess.get_md5(path) if FileAccess.file_exists(path) else "none"


func _attach() -> void:
	hud = main.get("hud")
	menu = hud.get("menu")
	main.get("rig").focus_override = 1


func _run() -> void:
	gs = root.get_node("GameState")
	st = load("res://scripts/ui/settings.gd")
	shots = OS.get_cmdline_user_args().has("shots")
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)   # keeps the run fast when the window is hidden
	var real_save: String = _hash("user://save.json")
	var real_cfg: String = _hash("user://settings.cfg")
	tmp_save = OS.get_temp_dir().path_join("ashes_menu_test_%d.json" % OS.get_process_id())
	tmp_cfg = OS.get_temp_dir().path_join("ashes_menu_test_%d.cfg" % OS.get_process_id())
	gs.save_path = tmp_save            # before anything can save or load
	st.path = tmp_cfg
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await frames(5)
	_attach()
	var rig: Node = main.get("rig")

	# ---------------------------------------------------------------- title
	var up: bool = await wait_for(func() -> bool: return hud.title_mode and menu.visible and menu.fade < 0.02)
	check("the game opens on the title screen", up and menu.mode == 0 and menu.page == "root")
	check("...with no Continue when there is no save", menu.item_ids() == ["new", "chapters", "options", "controls", "quit"], str(menu.item_ids()))
	check("...the world behind it is running, not paused", not paused)
	check("...the save cannot be written from behind it", gs.save_path == "" and not FileAccess.file_exists(tmp_save))
	check("...Ember is hidden and held still", not main.player.visible and main.player.frozen)
	check("...the pointer is free on the title", not rig.mouse_wanted() and st.menu_open)
	if not shots:
		check("the game starts fullscreen by default", st.fullscreen and mode_is(Window.MODE_FULLSCREEN), mode_note())
	await key(KEY_ESCAPE)
	check("Escape on the title does not pause", not paused and not hud.pause_open and menu.visible)
	await shot("menu_title.png")

	# ---------------------------------------------------------------- options (controller), persistence
	check("pad: D-pad reaches Options", await pick("options"))
	await pad(JOY_BUTTON_A)
	check("pad: A opens the Options page", menu.page == "options" and menu.item_ids() == ["fullscreen", "music", "sound", "voices", "voice", "cam_sens", "invert_y", "graphics", "minimap", "back"], str(menu.item_ids()))
	await pick("music")
	for i in 3:
		await pad(JOY_BUTTON_DPAD_LEFT)
	check("pad: left lowers the music volume", is_equal_approx(st.music, 0.5), str(st.music))
	var mi: int = AudioServer.get_bus_index("Music")
	check("...and the music bus follows", mi >= 0 and AudioServer.get_bus_volume_db(mi) < -6.0, "%.1f dB" % (AudioServer.get_bus_volume_db(mi) if mi >= 0 else 0.0))
	await pick("sound")
	await stick(JOY_AXIS_LEFT_X, -1.0)
	await stick(JOY_AXIS_LEFT_X, 0.0)
	check("left stick lowers the sound volume", is_equal_approx(st.sound, 0.7), str(st.sound))
	await pick("cam_sens")
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	check("keyboard: right raises the camera sensitivity", is_equal_approx(st.cam_sens, 1.2), str(st.cam_sens))
	await pick("invert_y")
	await pad(JOY_BUTTON_A)
	check("pad: A switches invert on", st.invert_y)
	if not shots:
		await pick("fullscreen")
		await pad(JOY_BUTTON_A)
		check("the Fullscreen option leaves fullscreen", not st.fullscreen and mode_is(Window.MODE_WINDOWED), mode_note())
		await key(KEY_F11)
		check("F11 goes back to fullscreen", st.fullscreen and mode_is(Window.MODE_FULLSCREEN), mode_note())
		await key(KEY_ENTER, true)
		check("Alt+Enter leaves it again (and does not press the menu)", not st.fullscreen and mode_is(Window.MODE_WINDOWED) and menu.page == "options", mode_note())
	# graphics: each step takes effect at once
	var was: int = st.graphics
	st.set_value("graphics", 0)
	var low: Window = root
	check("Low graphics: a smaller picture, short shadows", low.scaling_3d_scale < 0.7 and low.msaa_3d == Viewport.MSAA_DISABLED and st.look()["shadow"] < 50.0)
	st.set_value("graphics", 2)
	check("High graphics: the full picture", is_equal_approx(low.scaling_3d_scale, 1.0) and low.msaa_3d == Viewport.MSAA_4X)
	st.set_value("graphics", was)
	await shot("menu_options.png")
	var cfg := ConfigFile.new()
	check("the options are written to their own file", cfg.load(tmp_cfg) == OK and is_equal_approx(float(cfg.get_value("audio", "music", -1.0)), 0.5) and bool(cfg.get_value("camera", "invert_y", false)))
	# a mouse click on a slider
	var mrow: int = menu.item_ids().find("music")
	var tr: Rect2 = menu._track(mrow)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = root.get_final_transform() * (tr.position + Vector2(tr.size.x * 0.3, 4.0))      # window coordinates
	click.global_position = click.position
	Input.parse_input_event(click)
	await frames(3)
	click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = root.get_final_transform() * (tr.position + Vector2(tr.size.x * 0.3, 4.0))
	Input.parse_input_event(click)
	await frames(3)
	check("mouse: clicking the music slider sets it", is_equal_approx(st.music, 0.3), str(st.music))
	await pad(JOY_BUTTON_B)
	check("pad: B goes back to the title list", menu.page == "root" and menu.selected_id() == "options")
	await pick("chapters")
	await pad(JOY_BUTTON_A)
	check("pad: the Chapters page lists places to begin", menu.page == "chapters" and menu.item_ids().size() > 7 and menu.item_ids().has("chapter_3"), str(menu.item_ids()))
	await shot("menu_chapters.png")
	await pad(JOY_BUTTON_B)

	# ---------------------------------------------------------------- controls page
	await pick("controls")
	await key(KEY_ENTER)
	check("keyboard: Enter opens Controls", menu.page == "controls" and not gs.pad_active)
	await shot("menu_controls_keyboard.png")
	await pad(JOY_BUTTON_DPAD_UP)
	check("touching the pad switches the page to the controller", gs.pad_active)
	await shot("menu_controls_controller.png")
	var missing := ""
	for row: Array in menu.CONTROL_ROWS:
		if not gs.KEY_LABELS.has(row[0]) or not gs.PAD_LABELS.has(row[0]):
			missing += str(row[0]) + " "
	check("every row on the Controls page has a keyboard and a controller name", missing == "", missing)
	await key(KEY_ESCAPE)
	check("keyboard: Esc goes back", menu.page == "root")

	# ---------------------------------------------------------------- new game
	await pick("new")
	await pad(JOY_BUTTON_A)
	var cards: bool = await wait_for(func() -> bool: return hud.cards_on, 600)
	check("New Game leaves the title for the opening cards", cards and not hud.title_mode and not menu.visible and gs.save_path == tmp_save)
	if shots:
		await frames(70)
	await shot("menu_opening_card.png")
	await key(KEY_ESCAPE)
	var playing: bool = await wait_for(func() -> bool: return not hud.cards_on and hud.fade <= 0.0 and str(gs.message_text) != "", 900)
	check("...then play begins with Flick talking", playing and str(gs.message_text).begins_with("Flick: \""), str(gs.message_text).left(40))
	check("...the first goal is set and shown", gs.objective == main.FIRST_GOAL and hud.goal_text() == main.FIRST_GOAL and not hud.title_mode, hud.goal_text())
	check("...and the new game was saved to the scratch file", FileAccess.file_exists(tmp_save))
	var said := ""
	for i in 6:
		if str(gs.message_text) == "":
			break
		said += str(gs.message_text) + "\n"
		gs.clear_message()
		await frames(2)
	check("Flick wakes her, and gives nothing away", said.contains("wake up") and not said.contains("blade") and not said.contains("shield") and not said.contains("north"), said)
	var risen: bool = await wait_for(func() -> bool: return not main.player.frozen, 900)
	check("she gets up under the Roost, free to go", risen and main.rig.camera.current and main.player.global_position.distance_to(main.area.ground(0.0, -10.0)) < 6.0, "%s" % main.player.global_position)
	check("nothing at the start gives the secret away", not said.to_lower().contains("three embers") and not said.contains("First Phoenix") and not said.contains("reborn"))
	var tip: bool = await wait_for(func() -> bool: return hud.tip_id == "move", 400)
	check("the first control tip is movement and camera", tip and gs.keys_text(hud._tip_text).contains(gs.key_label("move")), hud.tip_id)
	await key(KEY_W)        # back on the keyboard for the picture
	await frames(40)
	await shot("menu_hud_objective.png")

	# ---------------------------------------------------------------- the pointer
	rig.capture_mouse = true      # ("nograb" turns it off for the picture run; the rule itself is what is tested)
	rig.focus_override = 1
	check("pointer: wanted in play with the window focused", rig.mouse_wanted())
	rig.focus_override = 0
	check("pointer: let go when the window loses focus", not rig.mouse_wanted())
	rig.focus_override = 1
	rig.capture_mouse = not OS.get_cmdline_user_args().has("nograb")

	# ---------------------------------------------------------------- pause
	await key(KEY_ESCAPE)
	check("Escape opens the pause menu and pauses", hud.pause_open and paused and menu.visible and menu.mode == 1)
	rig.capture_mouse = true
	check("pointer: let go while paused", not rig.mouse_wanted())
	rig.capture_mouse = not OS.get_cmdline_user_args().has("nograb")
	await shot("menu_pause.png")
	await key(KEY_ESCAPE)
	await frames(6)
	check("Escape closes it and play resumes", not hud.pause_open and not paused and not menu.visible)
	rig.capture_mouse = true
	check("pointer: taken back on resume, no click needed", rig.mouse_wanted())
	rig.capture_mouse = not OS.get_cmdline_user_args().has("nograb")
	await pad(JOY_BUTTON_START)
	check("pad: Start opens the pause menu and pauses", hud.pause_open and paused)
	var want: Array[String] = ["resume", "map", "controls", "options", "save", "title", "quit"]
	check("the pause menu has every item", menu.item_ids() == want, str(menu.item_ids()))
	var reached := {}
	for i in want.size():
		reached[menu.selected_id()] = true
		await pad(JOY_BUTTON_DPAD_DOWN)
	check("pad: the D-pad reaches every item and wraps round", reached.size() == want.size() and menu.selected_id() == "resume", str(reached.keys()))
	await stick(JOY_AXIS_LEFT_Y, 1.0)
	await stick(JOY_AXIS_LEFT_Y, 0.0)
	check("pad: the left stick moves the choice too", menu.selected_id() == "map")
	await pad(JOY_BUTTON_A)
	check("pad: Map & errands opens the map, still paused", hud.map_open and paused and not menu.visible)
	await pad(JOY_BUTTON_B)
	check("pad: B on the map returns to the pause menu", not hud.map_open and hud.pause_open and paused and menu.selected_id() == "map")
	await pick("controls")
	await pad(JOY_BUTTON_A)
	var on_controls: bool = menu.page == "controls"
	await pad(JOY_BUTTON_B)
	check("pad: Controls opens and B comes back", on_controls and menu.page == "root")
	await pick("options")
	await pad(JOY_BUTTON_A)
	var on_options: bool = menu.page == "options"
	await pad(JOY_BUTTON_B)
	check("pad: Options opens and B comes back", on_options and menu.page == "root")
	await pick("save")
	DirAccess.remove_absolute(tmp_save)
	await pad(JOY_BUTTON_A)
	check("pad: Save writes the save", FileAccess.file_exists(tmp_save) and hud.pause_open)
	var y0: float = main.player.velocity.y
	await pad(JOY_BUTTON_B)
	await frames(6)
	check("pad: B resumes", not hud.pause_open and not paused)
	check("...and the press is not also a wand shot or a jump", absf(main.player.velocity.y - y0) < 3.0 and main.player.get("_charge") == 0.0)
	await pad(JOY_BUTTON_START)
	var open2: bool = hud.pause_open
	await pad(JOY_BUTTON_START)
	await frames(6)
	check("pad: Start closes the pause menu again", open2 and not hud.pause_open and not paused)
	await pad(JOY_BUTTON_BACK)
	var map_up: bool = hud.map_open and paused
	await pad(JOY_BUTTON_B)
	await frames(6)
	check("pad: Back opens the map directly, B closes it", map_up and not hud.map_open and not paused and not hud.pause_open)
	await key(KEY_TAB)
	map_up = hud.map_open and paused
	await key(KEY_ESCAPE)
	await frames(6)
	check("keyboard: Tab opens the map, Esc closes it", map_up and not hud.map_open and not paused and not hud.pause_open)

	# ---------------------------------------------------------------- quit to title = a restart
	st.music = 0.9          # scrambled in memory only: the restart must read the file again
	st.invert_y = false
	st.cam_sens = 0.4
	await pad(JOY_BUTTON_START)
	await pick("title")
	var old_id: int = main.get_instance_id()
	await pad(JOY_BUTTON_A)
	await wait_for(func() -> bool: return not is_instance_id_valid(old_id) and root.get_node_or_null("Main") != null and root.get_node("Main").get("hud") != null, 600)
	main = root.get_node_or_null("Main")
	if main == null:
		for n: Node in root.get_children():
			if n.get("hud") != null:
				main = n
	_attach()
	up = await wait_for(func() -> bool: return hud.title_mode and menu.visible and menu.fade < 0.02)
	check("Quit to title restarts at the title screen, unpaused", up and not paused)
	check("...with Continue first, now that there is a save", menu.item_ids() == ["continue", "new", "chapters", "options", "controls", "quit"] and menu.selected_id() == "continue", str(menu.item_ids()))
	check("the options survived the restart", is_equal_approx(st.music, 0.3) and is_equal_approx(st.sound, 0.7) and is_equal_approx(st.cam_sens, 1.2) and st.invert_y, "music %.1f sound %.1f sens %.1f invert %s" % [st.music, st.sound, st.cam_sens, st.invert_y])
	if not shots:
		check("...and so did windowed mode", not st.fullscreen and mode_is(Window.MODE_WINDOWED), mode_note())
	await shot("menu_title_continue.png")
	await pick("new")
	await pad(JOY_BUTTON_A)
	check("New Game asks first when a save exists, and leans toward keeping it", menu.page == "confirm_new" and menu.selected_id() == "back")
	await shot("menu_confirm.png")
	await pad(JOY_BUTTON_A)
	check("...and keeping it goes back", menu.page == "root" and hud.title_mode)
	gs.flags["test_mark"] = true       # in memory only: Continue must bring back the file, not this
	await pick("continue")
	await pad(JOY_BUTTON_A)
	playing = await wait_for(func() -> bool: return not hud.title_mode and hud.fade <= 0.0 and not main.player.frozen, 900)
	check("Continue loads the save into play", playing and gs.objective == main.FIRST_GOAL and not gs.flags.has("test_mark") and main.player.visible, str(gs.objective))
	check("...without a blocking message, and without re-teaching the basics", str(gs.message_text) == "" and hud._next_tip() == "")

	# ---------------------------------------------------------------- clean up
	gs.save_path = gs.SAVE_PATH
	st.path = st.PATH
	for f: String in [tmp_save, tmp_save + ".bak", tmp_cfg]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	check("the player's real save and settings were not touched", _hash("user://save.json") == real_save and _hash("user://settings.cfg") == real_cfg)
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
