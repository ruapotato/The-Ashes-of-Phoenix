extends Control
## The very first picture: the name of the game, and a mark that turns while everything else is read in. All of the game is
## source that has to be compiled before a line of it can run, which takes some seconds; so it is done beside this, on another
## core. This file and what it names (TitleArt, Settings, the autoloads) have to stay small: they are what she waits for in the dark.

const GAME := "res://main.tscn"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RenderingServer.set_default_clear_color(TitleArt.NIGHT)
	Settings.boot()                    # (the window takes its size now, not later)
	if Settings.testing() or OS.get_cmdline_user_args().has("new"):
		get_tree().change_scene_to_file.call_deferred(GAME)
		return
	ResourceLoader.load_threaded_request(GAME)


func _process(_delta: float) -> void:
	queue_redraw()
	match ResourceLoader.load_threaded_get_status(GAME):
		ResourceLoader.THREAD_LOAD_LOADED:
			set_process(false)
			get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(GAME) as PackedScene)
		ResourceLoader.THREAD_LOAD_FAILED:
			set_process(false)
			get_tree().change_scene_to_file(GAME)          # (says what is wrong with it)


func _draw() -> void:
	TitleArt.draw(self, size, 1.0)
	TitleArt.mark(self, size)
