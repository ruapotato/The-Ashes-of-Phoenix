extends Node
## How long the start takes, as a player sees it: when the first picture comes, every stall after that, and when the title can be used.
##   ./godot --path . --audio-driver Dummy --disable-vsync --resolution 1280x720 res://tools/start_time.tscn -- windowed nograb [go]
## Point XDG_DATA_HOME at an empty folder for a first start (nothing kept yet), and at the same one again for a later one.
## With `go` it also picks New Game and says how long the black lasts.

var _last := 0
var _seen := false
var _stall := 0
var _begun := 0
var _out := 0
var _menu := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000
	print("START scripts of the autoloads ready at %d ms" % Time.get_ticks_msec())
	_last = Time.get_ticks_msec()
	RenderingServer.frame_post_draw.connect(_drawn)
	_go.call_deferred()


## The first scene is to be the tree's own, as it is in play: it hands over to the next.
func _go() -> void:
	var first: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	get_tree().root.add_child(first)
	get_tree().current_scene = first
	print("START first scene stands at %d ms" % Time.get_ticks_msec())


func _drawn() -> void:
	var now: int = Time.get_ticks_msec()
	if not _seen:
		_seen = true
		print("START first picture at %d ms" % now)
	elif now - _last > 60:
		_stall = maxi(_stall, now - _last)
		print("START   nothing moved for %d ms, until %d" % [now - _last, now])
	_last = now
	var main: Node = get_tree().get_first_node_in_group("main")
	if not _menu and main != null and main.hud != null and main.hud.title_mode and main.hud.menu.fade < 0.5:
		_menu = true
		print("START the choices are up at %d ms" % now)
	if _begun == 0 and main != null and main.get("_title_cam") != null and main.hud.menu.fade < 0.02 and float(main.hud.menu.get("veil") if "veil" in main.hud.menu else 0.0) < 0.02:
		_begun = now
		print("START title whole at %d ms; longest stall %d ms" % [now, _stall])
		if OS.get_cmdline_user_args().has("go"):
			_out = now
			main.hud.menu.new_game_chosen.emit()
		else:
			get_tree().quit()
	elif _out > 0 and main != null and main.hud.cards_on:
		print("START the opening's first words %d ms after New Game was picked" % (now - _out))
		get_tree().quit()
	elif now > 90000:
		print("START gave up")
		get_tree().quit(1)
