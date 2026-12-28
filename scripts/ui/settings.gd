class_name Settings
extends RefCounted
## Player options (window, volumes, camera), kept in their own small file next to - not inside - the save.
## Everything is static: `Settings.fullscreen`, `Settings.set_value("music", 0.5)`.
##
## Test runs (user args "play" / "world") never read or write the real file and never touch the window.

const PATH := "user://settings.cfg"
const MUSIC_BUS := &"Music"
const SOUND_BUS := &"Sfx"
const VOICE_BUS := &"Voice"
## The volume a slider sits at when nothing has been changed (the game's own mix, 0 dB).
const VOLUME_DEFAULT := 0.8

## Where the options are stored. Tests point this at a scratch file.
static var path: String = PATH
static var fullscreen := true
static var music := VOLUME_DEFAULT       # 0..1
static var sound := VOLUME_DEFAULT       # 0..1
static var voices := true                # the text box is read out loud (scripts/voice.gd)
static var voice := VOLUME_DEFAULT       # 0..1
static var cam_sens := 1.0               # 0.3..2.0, multiplies mouse and stick camera speed
static var invert_y := false
static var minimap := true               # the small round chart on the play screen
## 0 = Low, 1 = Medium, 2 = High. The first time the game runs it is chosen by the kind of graphics chip.
static var graphics := 2
const GRAPHICS_NAMES: Array[String] = ["Low", "Medium", "High"]
## What each step means: picture scale, smoothing of edges, how far shadows reach, their sharpness, contact shading, grass,
## in how many slices the sun's shadow is drawn (everything that casts one is drawn once more for each), how far off
## things are still drawn (as a part of what their maker asked), and whether leaves and other things drawn by the
## hundred cast shadows of their own. Low is for a laptop without a graphics card: it draws less than half the triangles.
const GRAPHICS: Array = [
	{"scale": 0.62, "msaa": Viewport.MSAA_DISABLED, "shadow": 30.0, "atlas": 1024, "ssao": false, "grass": 0.25, "lod": 4.0, "splits": 1, "far": 0.7, "leafshade": false},
	{"scale": 0.85, "msaa": Viewport.MSAA_2X, "shadow": 62.0, "atlas": 2048, "ssao": false, "grass": 0.65, "lod": 2.0, "splits": 2, "far": 0.9, "leafshade": true},
	{"scale": 1.0, "msaa": Viewport.MSAA_4X, "shadow": 90.0, "atlas": 4096, "ssao": true, "grass": 1.0, "lod": 1.0, "splits": 2, "far": 1.0, "leafshade": true},
]
## True while the title screen is up (the tree is not paused there, but the pointer must be free).
static var menu_open := false
## True from the first start until the game has seen how fast this machine draws it (see probe()), or the player has
## chosen a step: a choice is never touched.
static var probing := false
static var _probe_last := 0
static var _probe_skip := 0.0
static var _probe_t := 0.0
static var _probe_n := 0
const PROBE_SETTLE := 2.5       # seconds left out after the start and after every step down (things are still being made)
const PROBE_TIME := 4.0         # seconds watched
const PROBE_FPS := 40.0         # slower than this over that time: one step down
## The window mode last asked for (-1: the window has not been touched). Tests read this where there is no real window.
static var applied_mode := -1


## True under the automated tests' user args: no title screen, no opening, no window changes, no settings file.
static func testing() -> bool:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	return args.has("play") or args.has("world")


static func _sealed() -> bool:
	return testing() and path == PATH


static func load_settings() -> void:
	fullscreen = true
	music = VOLUME_DEFAULT
	sound = VOLUME_DEFAULT
	voices = true
	voice = VOLUME_DEFAULT
	cam_sens = 1.0
	invert_y = false
	minimap = true
	graphics = 2 if testing() else guess_graphics()
	for arg: String in OS.get_cmdline_user_args():
		if testing() and arg.begins_with("g="):          # (tools and tests: `g=0` looks at Low, `g=1` at Medium)
			graphics = clampi(int(arg.get_slice("=", 1)), 0, 2)
	probing = false
	if _sealed():
		return
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		probing = not testing()
		return
	probing = not testing() and not cfg.has_section_key("window", "graphics")
	fullscreen = bool(cfg.get_value("window", "fullscreen", true))
	music = clampf(float(cfg.get_value("audio", "music", VOLUME_DEFAULT)), 0.0, 1.0)
	sound = clampf(float(cfg.get_value("audio", "sound", VOLUME_DEFAULT)), 0.0, 1.0)
	voices = bool(cfg.get_value("audio", "voices", true))
	voice = clampf(float(cfg.get_value("audio", "voice", VOLUME_DEFAULT)), 0.0, 1.0)
	cam_sens = clampf(float(cfg.get_value("camera", "sensitivity", 1.0)), 0.3, 2.0)
	invert_y = bool(cfg.get_value("camera", "invert_y", false))
	minimap = bool(cfg.get_value("window", "minimap", true))
	graphics = clampi(int(cfg.get_value("window", "graphics", graphics)), 0, 2)


static func save_settings() -> void:
	if _sealed():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("window", "fullscreen", fullscreen)
	if not probing:
		cfg.set_value("window", "graphics", graphics)       # (not while it is still only a guess)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sound", sound)
	cfg.set_value("audio", "voices", voices)
	cfg.set_value("audio", "voice", voice)
	cfg.set_value("camera", "sensitivity", cam_sens)
	cfg.set_value("camera", "invert_y", invert_y)
	cfg.set_value("window", "minimap", minimap)
	cfg.save(path)


## Reads the file and puts everything into effect. Called once when the game starts.
static func boot() -> void:
	load_settings()
	apply_audio()
	apply_graphics()
	# "windowed" on the command line leaves the window alone for this run (the stored choice is kept)
	if not testing() and not OS.get_cmdline_user_args().has("windowed"):
		apply_window()


static func _window() -> Window:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	return tree.root if tree else null


static func apply_window() -> void:
	var win: Window = _window()
	if win == null:
		return
	var want: Window.Mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	var is_full: bool = win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	if is_full != fullscreen or applied_mode != want:
		win.mode = want
	applied_mode = want


## A chip built into the processor starts on Low; a card of its own on High. The player can always say otherwise.
static func guess_graphics() -> int:
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
			return 2
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU:
			return 0
	return 1


## Called every frame of play and of the title screen while `probing`: the kind of chip is only a guess, so the first
## start watches the real frame time and steps down while it is slow. It never steps up, and it stops for good at the
## first step that is fast enough, at Low, or when the player picks one.
static func probe(waiting: bool = false) -> void:
	var now: int = Time.get_ticks_usec()
	var dt: float = (now - _probe_last) / 1.0e6
	_probe_last = now
	var win: Window = _window()
	if waiting or dt > 0.25 or win == null or not win.has_focus():
		_probe_skip = 0.0          # (a pause, a change of place, a window put away: begin again)
		_probe_t = 0.0
		_probe_n = 0
		return
	if _probe_skip < PROBE_SETTLE:
		_probe_skip += dt
		return
	_probe_t += dt
	_probe_n += 1
	if _probe_t < PROBE_TIME:
		return
	var fps: float = _probe_n / _probe_t
	_probe_skip = 0.0
	_probe_t = 0.0
	_probe_n = 0
	# (a screen that itself shows fewer pictures than that is not a slow machine)
	var screen: float = DisplayServer.screen_get_refresh_rate()
	var enough: float = minf(PROBE_FPS, screen * 0.8) if screen > 1.0 else PROBE_FPS
	if fps < enough and graphics > 0:
		graphics -= 1
		apply_graphics()
		return
	probing = false
	save_settings()


static var _skins: Array[WeakRef] = []


## A material that is dear to draw and follows the graphics step (BossBody.skin).
static func follow(m: ShaderMaterial) -> void:
	m.set_shader_parameter("detail", graphics)
	_skins.append(weakref(m))


static func look() -> Dictionary:
	return GRAPHICS[graphics]


## Puts the graphics step into effect at once, in the menu and in play.
static func apply_graphics() -> void:
	var win: Window = _window()
	if win == null:
		return
	var g: Dictionary = look()
	win.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if float(g["scale"]) >= 1.0 else Viewport.SCALING_3D_MODE_FSR
	win.scaling_3d_scale = float(g["scale"])
	win.msaa_3d = g["msaa"]
	win.mesh_lod_threshold = float(g["lod"])
	RenderingServer.directional_shadow_atlas_set_size(int(g["atlas"]), true)
	win.get_tree().call_group("main", "apply_graphics")
	var kept: Array[WeakRef] = []
	for w in _skins:
		var m := w.get_ref() as ShaderMaterial
		if m != null:
			m.set_shader_parameter("detail", graphics)
			kept.append(w)
	_skins = kept
	for n in win.get_tree().get_nodes_in_group("grass"):
		thin(n as MultiMeshInstance3D)
	if not win.get_tree().node_added.is_connected(_on_node):
		win.get_tree().node_added.connect(_on_node)
	if graphics < 2 or _tuned:
		_tuned = graphics < 2
		_fresh.clear()
		_tune_under(win)


# ---- things that are drawn: how far off, and whether they cast a shadow
#
# Whoever makes a thing says how far off it is drawn and whether it casts a shadow. Below High that is cut down here,
# for everything at once: what was asked is kept on the thing itself (metas "g_end", "g_shade"), so it can be given back.

## Only what is drawn a long way off is drawn less far: in a hall, things must not come and go as she crosses it.
const FAR_OFF := 60.0
static var _fresh: Array[Node] = []      # made since the last frame, not yet looked at
static var _waiting := false
static var _tuned := false               # something has been cut down since the game began


static func _on_node(n: Node) -> void:
	if graphics >= 2 or not n is GeometryInstance3D:
		return
	_fresh.append(n)                     # (looked at next frame: it may not have been told everything yet)
	if not _waiting:
		_waiting = true
		_tune_fresh.call_deferred()


static func _tune_fresh() -> void:
	_waiting = false
	var todo: Array[Node] = _fresh
	_fresh = []
	for n: Node in todo:
		if is_instance_valid(n):
			tune(n as GeometryInstance3D)


static func _tune_under(root: Node) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children(true))
		if n is GeometryInstance3D:
			tune(n as GeometryInstance3D)


## Cuts one thing down to the graphics step (or gives it back what it had).
static func tune(gi: GeometryInstance3D) -> void:
	var g: Dictionary = look()
	var far: float = float(g["far"])
	var asked: float = float(gi.get_meta("g_end", gi.visibility_range_end))
	if asked >= FAR_OFF and (far < 1.0 or gi.has_meta("g_end")):
		gi.set_meta("g_end", asked)
		gi.visibility_range_end = asked * far
	if gi is MultiMeshInstance3D:
		var shade: int = int(gi.get_meta("g_shade", gi.cast_shadow))
		if shade != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and (not bool(g["leafshade"]) or gi.has_meta("g_shade")):
			gi.set_meta("g_shade", shade)
			gi.cast_shadow = (shade as GeometryInstance3D.ShadowCastingSetting) if bool(g["leafshade"]) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Draws only part of a patch of grass on the lower steps. (Blades are stored in no particular order.)
static func thin(patch: MultiMeshInstance3D) -> void:
	if patch == null or patch.multimesh == null:
		return
	var k: float = float(look()["grass"])
	patch.multimesh.visible_instance_count = -1 if k >= 1.0 else int(patch.multimesh.instance_count * k)


static func toggle_fullscreen() -> void:
	set_value("fullscreen", not fullscreen)


static func _bus(bus: StringName) -> int:
	var i: int = AudioServer.get_bus_index(bus)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus)
		AudioServer.set_bus_send(i, &"Master")
	return i


static func _set_bus(bus: StringName, v: float) -> void:
	var i: int = _bus(bus)
	AudioServer.set_bus_mute(i, v <= 0.001)
	var k: float = maxf(v, 0.001) / VOLUME_DEFAULT
	AudioServer.set_bus_volume_db(i, linear_to_db(k * k))


## Music and sounds play on their own buses (see Sfx), so each can be turned down by itself.
static func apply_audio() -> void:
	_set_bus(MUSIC_BUS, music)
	_set_bus(SOUND_BUS, sound)
	_set_bus(VOICE_BUS, voice)


static func get_value(key: String) -> Variant:
	match key:
		"fullscreen":
			return fullscreen
		"music":
			return music
		"sound":
			return sound
		"voices":
			return voices
		"voice":
			return voice
		"cam_sens":
			return cam_sens
		"invert_y":
			return invert_y
		"minimap":
			return minimap
		"graphics":
			return graphics
	return null


## Changes one option, puts it into effect and stores the file.
static func set_value(key: String, v: Variant) -> void:
	match key:
		"fullscreen":
			fullscreen = bool(v)
			if not testing():
				apply_window()
		"music":
			music = clampf(float(v), 0.0, 1.0)
			apply_audio()
		"sound":
			sound = clampf(float(v), 0.0, 1.0)
			apply_audio()
		"voices":
			voices = bool(v)
		"voice":
			voice = clampf(float(v), 0.0, 1.0)
			apply_audio()
		"cam_sens":
			cam_sens = clampf(float(v), 0.3, 2.0)
		"invert_y":
			invert_y = bool(v)
		"minimap":
			minimap = bool(v)
		"graphics":
			graphics = clampi(int(v), 0, 2)
			probing = false
			apply_graphics()
	save_settings()
