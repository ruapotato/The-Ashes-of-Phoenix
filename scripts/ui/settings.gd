class_name Settings
extends RefCounted
## Player options (window, volumes, camera), kept in their own small file next to - not inside - the save.
## Everything is static: `Settings.fullscreen`, `Settings.set_value("music", 0.5)`.
##
## Test runs (user args "play" / "world") never read or write the real file and never touch the window.

const PATH := "user://settings.cfg"
const MUSIC_BUS := &"Music"
const SOUND_BUS := &"Sfx"
## The volume a slider sits at when nothing has been changed (the game's own mix, 0 dB).
const VOLUME_DEFAULT := 0.8

## Where the options are stored. Tests point this at a scratch file.
static var path: String = PATH
static var fullscreen := true
static var music := VOLUME_DEFAULT       # 0..1
static var sound := VOLUME_DEFAULT       # 0..1
static var cam_sens := 1.0               # 0.3..2.0, multiplies mouse and stick camera speed
static var invert_y := false
## True while the title screen is up (the tree is not paused there, but the pointer must be free).
static var menu_open := false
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
	cam_sens = 1.0
	invert_y = false
	if _sealed():
		return
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	fullscreen = bool(cfg.get_value("window", "fullscreen", true))
	music = clampf(float(cfg.get_value("audio", "music", VOLUME_DEFAULT)), 0.0, 1.0)
	sound = clampf(float(cfg.get_value("audio", "sound", VOLUME_DEFAULT)), 0.0, 1.0)
	cam_sens = clampf(float(cfg.get_value("camera", "sensitivity", 1.0)), 0.3, 2.0)
	invert_y = bool(cfg.get_value("camera", "invert_y", false))


static func save_settings() -> void:
	if _sealed():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("window", "fullscreen", fullscreen)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sound", sound)
	cfg.set_value("camera", "sensitivity", cam_sens)
	cfg.set_value("camera", "invert_y", invert_y)
	cfg.save(path)


## Reads the file and puts everything into effect. Called once when the game starts.
static func boot() -> void:
	load_settings()
	apply_audio()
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


static func get_value(key: String) -> Variant:
	match key:
		"fullscreen":
			return fullscreen
		"music":
			return music
		"sound":
			return sound
		"cam_sens":
			return cam_sens
		"invert_y":
			return invert_y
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
		"cam_sens":
			cam_sens = clampf(float(v), 0.3, 2.0)
		"invert_y":
			invert_y = bool(v)
	save_settings()
