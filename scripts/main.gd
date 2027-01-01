extends Node3D
## Entry point. Owns Ember, the camera, the HUD and the sky, and swaps world areas in and out.

var player: EmberPlayer
var rig: FollowCamera
var hud: Hud
var area: Node3D
var area_name := ""
var _env: Environment
var _sky: Sky
var _sun: DirectionalLight3D
var _busy := false
var _stars: MultiMeshInstance3D
var _star_mat: ShaderMaterial
var _sky_mat: OpenSky
var weather_dim := 0.0      # 0..1, set by the weather: dulls the sun under rain cloud
var _sky_wait := 0.0
var _sky_time := -1.0
var _sky_dim := 0.0
var _title_cam: Camera3D       # the slow shot behind the title screen (null once play begins)
var _title_a := 0.0
var _kept_save_path := ""
## Set before the scene is reloaded to skip the title once: "new" goes straight to a new game.
static var boot_mode := ""

const TITLE_HOUR := 7.4
const FIRST_GOAL := "Look around Hearthvale"
const WAKE_WORDS := "Flick: \"Ember! Ember, wake up! You slept under the tree all night again.\""
const WAKE_TIME := 2.6
const BED := Vector2(0.449, 4.3)      # between two roots of the Roost: [bearing, how far from its middle]
const OPENING: Array[String] = [
	"Long ago, a Phoenix watched over this land.",
	"Then one day it was gone. People waited for a long time, and then they stopped waiting.",
	"In the village of Hearthvale, under one enormous tree, a girl called Ember is fast asleep.",
]

## Where each outdoor area sits on the world map: [offset, scale].
const MAP_FRAME := {"village": [Vector2(-250, 0), 1.0], "hollow": [Vector2(-250, -124), 0.8], "field": [Vector2(0, 0), 1.0 / 3.0], "town": [Vector2(188, 0), 0.34], "nestwood": [Vector2(152, 152), 0.14], "grounds": [Vector2(-95, -95), 0.14], "canyon": [Vector2(85, -128), 0.14], "pyre": [Vector2(0, -162), 0.26], "shore": [Vector2(40, 204), 0.2], "ashlands": [Vector2(-215, 130), 0.14], "gorge": [Vector2(-200.5, -9.9), 0.22]}
## What each place plays. (An area may still say otherwise with meta "music"; anything not named here does.)
const AREA_THEME := {"village": "village", "hollow": "northvale", "field": "field", "town": "town", "nestwood": "nestwood", "heartwood": "heartwood", "grounds": "grounds", "keep": "keep",
	"canyon": "canyon", "aerie": "aerie", "pyre": "pyre", "mine": "mine", "shore": "shore", "seacave": "shrine", "understair": "understair", "thehollow": "thehollow",
	"ashlands": "grounds", "glasshouse": "sanctum", "gorge": "nestwood"}
## Doors that already exist, to places that do not yet.
const UNBUILT: Array[String] = []
## The script that makes each place (scripts/world/<name>.gd). Main names none of them itself: naming one means compiling it, and
## all it names in turn, before the title can be shown. They are read behind the title and in play instead (_read_ahead).
const AREA_FILE := {"village": "village", "hollow": "meadow", "field": "field", "town": "town", "nestwood": "nestwood", "grounds": "keep_grounds", "canyon": "canyon", "pyre": "pyre", "shore": "shore",
	"ashlands": "ashlands", "gorge": "gorge",
	"sanctum": "sanctum", "shrine": "shrine", "forge": "forge", "heartwood": "heartwood", "keep": "burntkeep", "aerie": "aerie", "understair": "understair", "thehollow": "hollow",
	"seacave": "shore_cave", "mine": "pyre_mine", "glasshouse": "ash_glasshouse",
	"home": "interior", "smithy": "interior", "house_maren": "interior", "house_pip": "interior", "house_tolle": "interior",      # Hearthvale's huts: the door leads back to the village
	"sr_star": "sunreach_rooms", "sr_inn": "sunreach_rooms", "sr_foundry": "sunreach_rooms", "sr_dyer": "sunreach_rooms",      # houses in Sunreach
	"afterhall": "after_hall",         # the Ring under the Roost, once it is all over
	"barrow": "barrow"}                # under the hill shrine: down the well, out by the stone door
const STEPPED: Array[String] = ["village"]          # (those that can be made a step at a time: Village.steps)
## The ones that are one room, and are told which.
const ROOM_FILES: Array[String] = ["interior", "sunreach_rooms"]
const AREA_PLACE := {"village": "hearthvale", "hollow": "northvale", "field": "field", "town": "sunreach", "nestwood": "nestwood", "grounds": "keep_grounds", "canyon": "canyon", "pyre": "mount_pyre", "shore": "far_shore", "ashlands": "ashlands", "gorge": "gorge_floor"}


func _ready() -> void:
	add_to_group("main")
	# physics interpolation is on for Ember and whatever carries her (EmberPlayer._init), off for everything else
	get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Settings.boot()
	_build_sky()
	_unpack()
	player = EmberPlayer.new()
	player.name = "Ember"
	add_child(player)
	rig = FollowCamera.new()
	rig.name = "CameraRig"
	rig.target = player
	rig.capture_mouse = not (OS.get_cmdline_user_args().has("world") or OS.get_cmdline_user_args().has("play") or OS.get_cmdline_user_args().has("nograb"))
	add_child(rig)
	var layer := CanvasLayer.new()
	hud = Hud.new()
	layer.add_child(hud)
	add_child(layer)
	hud.quit_to_title.connect(_restart)
	GameState.night_changed.connect(func(_n: bool) -> void: _update_audio())
	var testing: bool = OS.get_cmdline_user_args().has("world") or OS.get_cmdline_user_args().has("play")
	if not testing:
		# the real game opens on the title screen (the tests, below, start straight in play as they always did)
		var straight_in: bool = boot_mode == "new" or OS.get_cmdline_user_args().has("new")
		boot_mode = ""
		if straight_in:
			hud.fade = 1.0
			await _begin_new_game()
		else:
			await _show_title()
		return
	GameState.new_game()
	GameState.set_objective(FIRST_GOAL)
	await goto("village", true)
	GameState.show_message("Hearthvale. Home.\n\nMove: {move}     Camera: {cam}\nJump: {jump}     Use / talk: {interact}     Talk to Flick: {hint}\nMap and errands: {map}     Music on / off: {mute_music}\n\n(Keyboard and mouse or a controller - the game follows whichever you touch.)")


static var _read_in: Dictionary = {}      # path -> GDScript: read so far (and kept, or it would be read again)
static var _took: Dictionary = {}         # place -> seconds it took to make, the last time
var in_steps: bool = not Settings.testing()      # places are read and made bit by bit, with the mark turning (the tests want them there and then)
var _reading := false                     # something is being read behind the play
var _making: Node3D                       # a place that is not finished yet
var _give_up := false                     # ...and is not wanted any more
var _title_busy := false                  # the title's village is still being made
const MARK_AFTER := 0.4                   # a change of place that takes longer than this many seconds shows the mark
const STEP_US := 12000                    # how long the making may hold up a frame, if its steps are small enough


func _exit_tree() -> void:
	MeshKit.holding = false
	if _making != null:
		_making.queue_free()


## The smooth parts of Ember (SdfMesher) take twelve seconds to work out, and used to be worked out at the first start of all. They
## lie ready in assets/smooth_parts, each named by the source it was made from, and are put where SdfMesher looks. If that source has
## been changed since, they are not the ones it asks for, and it makes its own as before: then run tools/bake_smooth.tscn.
static func _unpack() -> void:
	var from := "res://assets/smooth_parts/"
	DirAccess.make_dir_recursive_absolute("user://sdf_cache")
	for f: String in DirAccess.get_files_at(from):
		if f.ends_with(".res") and not FileAccess.file_exists("user://sdf_cache/" + f):
			DirAccess.copy_absolute(from + f, "user://sdf_cache/" + f)


## A script, compiled on another core while the picture goes on. (If it is already on its way, waits for that.)
func _read_script(file: String) -> GDScript:
	var path: String = "res://scripts/%s.gd" % file
	if not in_steps and not _read_in.has(path):
		_read_in[path] = load(path)
	if not _read_in.has(path):
		ResourceLoader.load_threaded_request(path)
	while not _read_in.has(path):
		var st: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
		if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_read_in[path] = ResourceLoader.load_threaded_get(path) if st == ResourceLoader.THREAD_LOAD_LOADED else load(path)
			break
		await get_tree().process_frame
	return _read_in[path]


## Reads the rest of the game while the title is up, so that no place has to be waited for longer than it takes to make.
func _read_ahead() -> void:
	if _reading:
		return
	_reading = true
	for file: String in ["ui/minimap", "ui/map_screen"]:
		await _read_script(file)
	for id: String in AREA_FILE:
		await _read_script("world/" + str(AREA_FILE[id]))
	_reading = false


## Makes a place: all at once, or a step at a time if it can be made so (Village.steps) and there is somebody watching.
func _make(target: String) -> Node3D:
	var file: String = AREA_FILE[target]
	var script: GDScript = await _read_script("world/" + file)
	if file in ROOM_FILES:
		return script.new(target)
	if not in_steps or not file in STEPPED:
		return script.new()
	_making = script.new(false)
	_making.set("patient", true)
	var since: int = Time.get_ticks_usec()
	for step: Callable in _making.call("steps"):
		var t0: int = Time.get_ticks_usec()
		await step.call()
		if OS.get_cmdline_user_args().has("laps"):
			print("       %-34s %d ms" % [step.get_method(), (Time.get_ticks_usec() - t0) / 1000])
		if Time.get_ticks_usec() - since > STEP_US:
			await get_tree().process_frame
			since = Time.get_ticks_usec()
		if _give_up:
			_making.free()
			_making = null
			return null
	var made: Node3D = _making
	made.set("patient", false)
	_making = null
	return made


## Swap to another area ("village", "hollow", "sanctum" or "field") with a fade.
func goto(target: String, instant: bool = false) -> void:
	if _busy:
		return
	if not Rematch.allows(target):
		return
	if target == "meadow":
		target = "hollow"
	elif not AREA_FILE.has(target):
		target = "village"
	_busy = true
	player.frozen = true
	if not instant:
		await create_tween().tween_property(hud, "fade", 1.0, 0.35).finished
	GameState.clear_all_messages()          # (a page she had not finished with stays behind)
	var prev: String = area_name
	if area:
		area.queue_free()
		area = null               # (nobody may reach for it in the frame between: a freed area can close the game)
		await get_tree().process_frame
	if in_steps and float(_took.get(target, 9.0)) > MARK_AFTER:
		hud.loading = true
		for i in 2:
			await get_tree().process_frame          # (it has to be on the screen before the work begins)
	var began: int = Time.get_ticks_msec()
	MeshKit.holding = true
	var made: Node3D = await _make(target)
	if made == null:
		MeshKit.holding = false
		_busy = false
		hud.loading = false
		return
	area = made
	area.name = "Area"
	area_name = target
	add_child(area)
	MeshKit.holding = false
	_took[target] = (Time.get_ticks_msec() - began) / 1000.0
	hud.loading = false
	await _arrive(prev, instant)


## She is set down in the place that has just been made (or, from the title, in the one that was behind it).
func _arrive(prev: String, instant: bool) -> void:
	var target: String = area_name
	var spawn: Array = Rematch.place(area.spawn_for(prev))
	player.global_position = spawn[0]
	player.rotation.y = spawn[1]
	player.velocity = Vector3.ZERO
	rig.global_position = player.global_position + Vector3(0, 1.35, 0)
	rig.yaw = spawn[1] + PI
	_apply_mood(area.mood)
	if area.mood != "dungeon" and not GameState.bare:
		_apply_time()
	_fight_cue = ""
	_update_audio()
	if AREA_PLACE.has(target) and not instant:
		var place: String = AREA_PLACE[target]
		if GameState.flag("seen_" + place):
			GameState.toast(str(GameState.PLACES[place]["title"]))
		else:
			GameState.discover(place)
	elif AREA_PLACE.has(target):
		GameState.flags["seen_" + str(AREA_PLACE[target])] = true
	# progress is saved whenever she arrives somewhere under the open sky, or steps into a dungeon
	# (a dungeon then saves again by itself at every milestone: see Dungeon.mark)
	if area is Outdoor or target == "hollow":
		GameState.area = target
		GameState.dungeon = ""
		if GameState.late_goal() != "":
			GameState.set_objective(GameState.late_goal())
		GameState.save_game()
	elif area is Dungeon:
		GameState.dungeon = target
		GameState.save_game()
	await get_tree().physics_frame
	rig.settle()
	player.frozen = false
	if not instant:
		await create_tween().tween_property(hud, "fade", 0.0, 0.35).finished
	_busy = false


func _unhandled_input(event: InputEvent) -> void:
	# F9: a short-cut to a fresh game while building it, only with `-- debug` (it writes over the save)
	if OS.get_cmdline_user_args().has("debug") and event is InputEventKey and event.pressed and event.physical_keycode == KEY_F9 and _title_cam == null:
		GameState.new_game()
		GameState.save_game()
		boot_mode = "new"
		_restart()


## Starts the whole scene again (to the title screen, unless boot_mode says otherwise).
func _restart() -> void:
	get_tree().paused = false
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()
		return
	var parent: Node = get_parent()
	var fresh: Node = (load("res://main.tscn") as PackedScene).instantiate()
	parent.remove_child(self)
	queue_free()
	parent.add_child.call_deferred(fresh)


# ---------------------------------------------------------------- title screen and opening

## The title: Hearthvale in the early light, the camera drifting round the Roost, the menu over it.
func _show_title() -> void:
	if GameState.save_path == Chapters.SAVE:
		GameState.save_path = Chapters.real_save          # (back from a chapter: Continue means the real journey)
	_kept_save_path = GameState.save_path
	var has_save: bool = GameState.has_save()
	hud.menu.finished_once = has_save and GameState.saved_flag("game_done")
	GameState.save_path = ""            # nothing that happens behind the title may write the save
	GameState.new_game()
	GameState.set_time(TITLE_HOUR)
	hud.show_title(has_save)
	player.frozen = true
	player.visible = false
	# (only one of the three is ever chosen: the other two are still joined if the title comes up again)
	if not hud.menu.continue_chosen.is_connected(_on_continue):
		hud.menu.continue_chosen.connect(_on_continue, CONNECT_ONE_SHOT)
	if not hud.menu.new_game_chosen.is_connected(_on_new_game):
		hud.menu.new_game_chosen.connect(_on_new_game, CONNECT_ONE_SHOT)
	hud.menu.unbuilt = UNBUILT
	if not hud.menu.chapter_chosen.is_connected(_on_chapter):
		hud.menu.chapter_chosen.connect(_on_chapter, CONNECT_ONE_SHOT)
	_update_audio()
	# the name and the choices are there at once; Hearthvale is built behind them, and comes up out of the dark when it stands
	hud.menu.veil = 1.0
	hud.menu.mark = 1.0
	_title_busy = true
	await goto("village", true)
	_title_busy = false
	if area == null:
		return                       # (she has already chosen, and it is not wanted)
	player.frozen = true
	GameState.clear_all_messages()
	_title_cam = Camera3D.new()
	_title_cam.fov = 52.0
	_title_cam.far = 600.0
	add_child(_title_cam)
	_title_a = 2.2
	_orbit_title(0.0)
	_title_cam.make_current()
	_update_audio()
	var up := create_tween().set_parallel()
	up.tween_property(hud.menu, "veil", 0.0, 1.2)
	up.tween_property(hud.menu, "mark", 0.0, 0.4)
	_read_ahead()


func _orbit_title(delta: float) -> void:
	_title_a += delta * 0.035
	var c := Vector3(Village.ROOST.x, 0.0, Village.ROOST.y)
	var eye := c + Vector3(sin(_title_a) * 40.0, 15.0 + sin(_title_a * 0.7) * 2.0, cos(_title_a) * 40.0)
	_title_cam.look_at_from_position(eye, c + Vector3(0, 12.5, 0), Vector3.UP)


## Fades the title to black and hands the screen back to the game (still black: the caller fades in).
## `keep`: the village behind it is wanted, also if it is not finished yet.
func _leave_title(keep: bool) -> void:
	_give_up = not keep
	await create_tween().tween_property(hud.menu, "fade", 1.0, 0.5).finished
	hud.fade = 1.0
	hud.end_title()
	hud.loading = _title_busy or _reading
	while _title_busy:
		await get_tree().process_frame
	_give_up = false
	hud.menu.veil = 0.0
	hud.menu.mark = 0.0
	if in_steps:
		for file: String in ["ui/minimap", "ui/map_screen"]:
			await _read_script(file)
	hud.loading = false
	_read_ahead()
	if _title_cam:
		_title_cam.queue_free()
		_title_cam = null
		_update_audio()
	rig.camera.make_current()
	player.visible = true
	GameState.save_path = _kept_save_path


func _on_continue() -> void:
	await _leave_title(false)
	if not GameState.load_game():
		await _begin_new_game()
		return
	# a save made inside a dungeon puts her back at that dungeon's entrance, with what she had done there
	await goto(GameState.dungeon if GameState.dungeon != "" else GameState.area, true)
	hud.tips_settle()
	await create_tween().tween_property(hud, "fade", 0.0, 0.8).finished
	GameState.toast("Welcome back, Ember")


## Begins at a chapter, in a save of its own (n = -1: goes on from where the last one was left).
func _on_chapter(n: int) -> void:
	await _leave_title(false)
	Chapters.real_save = GameState.save_path
	GameState.save_path = Chapters.SAVE
	if n < 0 and GameState.load_game():
		await goto(GameState.dungeon if GameState.dungeon != "" else GameState.area, true)
	else:
		n = maxi(n, 0)
		Chapters.begin(n)
		area_name = str(Chapters.LIST[n][2])
		await goto(str(Chapters.LIST[n][1]), true)
		GameState.clear_all_messages()
	hud.tips_settle()
	await create_tween().tween_property(hud, "fade", 0.0, 0.8).finished
	GameState.toast(str(Chapters.LIST[n][0]).get_slice("  (", 0) if n >= 0 else "Welcome back, Ember")


func _on_new_game() -> void:
	await _leave_title(true)
	await _begin_new_game()


## A new game from a black screen: a few lines of framing, then Flick wakes her and says what to do.
func _begin_new_game() -> void:
	GameState.new_game()
	GameState.set_time(6.7)
	GameState.set_objective(FIRST_GOAL)
	if area != null and area_name == "village":
		_busy = true                 # the village behind the title was made for a journey just begun: it is this one's
		await _arrive("", true)
	else:
		await goto("village", true)
	player.frozen = true
	await hud.play_cards(OPENING)
	await _wake_up()


## She has slept out under the Roost, between two of its roots. Flick wakes her, she gets to her feet, and that is
## where the game begins.
func _wake_up() -> void:
	var village := area as Village
	var bed := Vector2(Village.ROOST.x + sin(BED.x) * BED.y, Village.ROOST.y + cos(BED.x) * BED.y)
	player.global_position = village.ground(bed.x, bed.y) + Vector3(0, 0.02, 0)
	player.rotation.y = BED.x + 1.2
	GameState.flags["seen_roost"] = true          # (she needs no telling where she is)
	player.model.play("sleep")
	rig.yaw = player.rotation.y + PI
	var cam := Camera3D.new()
	cam.fov = 46.0
	add_child(cam)
	var at: Vector3 = player.global_position
	var out := Vector3(sin(BED.x), 0, cos(BED.x))
	var side := Vector3(out.z, 0, -out.x)
	cam.look_at_from_position(at + out * 2.3 + side * 1.2 + Vector3(0, 1.0, 0), at + Vector3(0, 0.25, 0), Vector3.UP)
	cam.make_current()
	create_tween().tween_property(cam, "position", cam.position + out * 0.5 + Vector3(0, 0.25, 0), 9.0).set_trans(Tween.TRANS_SINE)
	await create_tween().tween_property(hud, "fade", 0.0, 1.8).finished
	await get_tree().create_timer(1.0, false).timeout
	await _read(WAKE_WORDS)
	player.model.play("wake")
	var up: Vector3 = at + Vector3(0, 1.2, 0)
	var tw := create_tween()
	var from: Vector3 = at + Vector3(0, 0.25, 0)
	tw.tween_method(func(k: float) -> void: cam.look_at(from.lerp(up, k), Vector3.UP), 0.0, 1.0, 1.6).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(WAKE_TIME, false).timeout
	# the view draws back from her face, and comes round behind her
	rig.pitch = -0.22
	rig.yaw = player.rotation.y + PI
	rig.settle()
	var end_yaw: float = rig.yaw
	rig.yaw = atan2(cam.global_position.x - at.x, cam.global_position.z - at.z)
	rig.settle()
	var a: Transform3D = cam.global_transform
	var b: Transform3D = rig.camera.global_transform
	var over := create_tween()
	over.tween_method(func(k: float) -> void:
		cam.global_transform = a.interpolate_with(b, k)
		cam.fov = lerpf(46.0, rig.camera.fov, k), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	await over.finished
	rig.camera.make_current()
	cam.queue_free()
	var begin: float = rig.yaw
	var round_ := create_tween()
	round_.tween_method(func(k: float) -> void: rig.yaw = lerp_angle(begin, end_yaw, k), 0.0, 1.0, 1.3).set_trans(Tween.TRANS_SINE)
	await round_.finished
	player.frozen = false


## A page to be read while she is not free to move (she cannot turn it herself then).
func _read(words: String) -> void:
	GameState.show_message(words)
	await get_tree().process_frame
	while GameState.message_text != "":
		# (not while the pause menu is up: the button that picks from it is not also turning this page)
		if not get_tree().paused and Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump"):
			GameState.clear_message()
		await get_tree().process_frame


var _fight_cue := ""
var _cue_t := 0.0
var _cue_hold := 0.0


## Mini-bosses and bosses carry a music_cue ("combat" / "boss"); while one is near and alive its music plays.
func _watch_fights(delta: float) -> void:
	_cue_t -= delta
	_cue_hold -= delta
	if _cue_t > 0.0 or player == null or not is_instance_valid(player):
		return
	_cue_t = 0.4
	var cue := ""
	for e: Node in get_tree().get_nodes_in_group("enemy"):
		var c: Variant = e.get("music_cue")
		if typeof(c) != TYPE_STRING or str(c) == "" or not (e is Node3D) or not (e as Node3D).is_visible_in_tree() or e.get_meta("held", false):
			continue
		var hp: Variant = e.get("hp")
		if typeof(hp) == TYPE_INT and int(hp) <= 0:
			continue
		var d: Vector3 = (e as Node3D).global_position - player.global_position
		var big: bool = str(c) in ["boss", "last"]
		if absf(d.y) < (14.0 if big else 6.0) and Vector2(d.x, d.z).length() < (26.0 if big else 15.0):
			if not cue in ["boss", "last"]:
				cue = str(c)
	if cue != "":
		_cue_hold = 2.5
	elif _cue_hold > 0.0:
		return
	if cue != _fight_cue:
		_fight_cue = cue
		_update_audio()


func _process(delta: float) -> void:
	if Settings.probing:
		Settings.probe(_busy or _reading or area == null or hud.cards_on or hud.fade > 0.5 or hud.menu.fade > 0.5)
	if _title_cam:
		_orbit_title(delta)
	if area != null and is_instance_valid(area) and area.mood == "dungeon":
		_watch_fights(delta)
	if area == null or not is_instance_valid(area) or area.mood == "dungeon":
		return
	if GameState.bare:
		return
	if not _busy and _title_cam == null:      # the clock waits behind the title screen
		GameState.advance_time(delta)
	# the sky is only re-lit a few times a second (or at once if the clock jumps): changing it every frame
	# makes the renderer rebuild its sky lighting every frame
	_sky_wait -= delta
	if _sky_wait <= 0.0 or absf(GameState.time_of_day - _sky_time) > 0.05 or absf(weather_dim - _sky_dim) > 0.02:
		_sky_wait = 0.25
		if GameState.time_of_day != _sky_time or weather_dim != _sky_dim:
			_apply_time()
	if MAP_FRAME.has(area_name):
		var fr: Array = MAP_FRAME[area_name]
		var off: Vector2 = fr[0]
		GameState.map_pos = off + Vector2(player.global_position.x, player.global_position.z) * float(fr[1])
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam and _stars.visible:
		_stars.global_position = cam.global_position


func _theme() -> String:
	return str(AREA_THEME.get(area_name, area.get_meta("music", area_name if area.mood == "dungeon" else "field")))


## Music and the steady ambient beds for where she is and the hour (weather and water are layered on by WorldLife).
func _update_audio() -> void:
	if hud.title_mode:
		GameState.sfx("set_scene", ["title", {"wind": -30.0, "birds": -24.0}])
		return
	if area == null:
		GameState.sfx("set_scene", ["", {}])
		return
	if area.mood == "dungeon":
		GameState.sfx("set_scene", [_fight_cue if _fight_cue != "" else _theme(), {}])
		return
	var night: bool = GameState.is_night()
	var theme: String = _theme()
	if _title_cam != null:
		GameState.sfx("set_scene", ["title", {"wind": -30.0, "birds": -24.0}])
		return
	var beds: Dictionary = {"wind": -24.0 if area_name == "field" else -30.0}
	if night:
		theme = "night"
		beds["crickets"] = -24.0
	else:
		beds["birds"] = -22.0
		if area_name == "town":
			beds["town"] = -22.0
	GameState.sfx("set_scene", [theme, beds])


## Which way the sun (or by night the moon) stands at hour t, as the light's rotation in degrees. The light itself is
## only turned a few times a second (_process); whatever has to follow it smoothly, the clouds' shade, asks here.
func sun_turn(t: float) -> Vector3:
	if smoothstep(5.0, 7.0, t) * (1.0 - smoothstep(18.5, 20.5, t)) >= 0.5:
		var a: float = clampf((t - 5.5) / 14.0, 0.0, 1.0)
		return Vector3(-(6.0 + sin(a * PI) * 38.0), lerpf(-110.0, -215.0, a), 0)
	var b: float = fposmod(t - 19.5, 24.0) / 10.0
	return Vector3(-(18.0 + sin(clampf(b, 0.0, 1.0) * PI) * 30.0), lerpf(70.0, -50.0, b), 0)


## Sun, moon, sky and fog for the hour. The day look at mid-morning is the game's original lighting.
func _apply_time() -> void:
	_sky_time = GameState.time_of_day
	_sky_dim = weather_dim
	var t: float = GameState.time_of_day
	var day: float = GameState.daylight()
	var sun_up: bool = day >= 0.5
	var blend: float = absf(day * 2.0 - 1.0)            # light dips to nothing as sun hands over to moon
	_sun.rotation_degrees = sun_turn(t)
	if sun_up:
		var a: float = clampf((t - 5.5) / 14.0, 0.0, 1.0)
		var low: float = 1.0 - smoothstep(0.0, 0.25, sin(a * PI))
		_sun.light_color = Color(1.0, 0.90, 0.76).lerp(Color(1.0, 0.55, 0.30), low)
		_sun.light_energy = 1.25 * blend * (1.0 - weather_dim * 0.45)
	else:
		_sun.light_color = Color(0.62, 0.74, 1.0)
		_sun.light_energy = 0.55 * blend
	var dusk: float = 1.0 - blend                          # 1 right at the hand-over
	var top: Color = Color(0.015, 0.03, 0.10).lerp(Color(0.20, 0.36, 0.72), day)
	var hor: Color = Color(0.10, 0.15, 0.32).lerp(Color(1.0, 0.74, 0.52), day).lerp(Color(1.0, 0.42, 0.28), dusk * 0.6)
	var grey: Color = Color(0.55, 0.57, 0.62)
	top = top.lerp(grey * (0.12 + 0.68 * day), weather_dim * 0.8)
	hor = hor.lerp(grey * (0.15 + 0.80 * day), weather_dim * 0.8)
	_sky_mat.light(not sun_up, smoothstep(0.0, 0.25, blend), Color(1.0, 0.93, 0.70).lerp(Color(1.0, 0.62, 0.30), smoothstep(0.95, 0.5, day)))
	_sky_mat.overcast(weather_dim, grey * (0.14 + 0.76 * day))
	_sky_mat.sky_top_color = top
	_sky_mat.sky_horizon_color = hor
	_sky_mat.ground_horizon_color = hor
	_sky_mat.ground_bottom_color = Color(0.05, 0.05, 0.10).lerp(Color(0.35, 0.25, 0.22), day)
	_env.ambient_light_color = Color(0.42, 0.52, 0.95).lerp(Color(0.72, 0.66, 0.78), day)
	_env.ambient_light_energy = lerpf(0.52, 0.62, day) * (1.0 - weather_dim * 0.15)
	_env.fog_light_color = Color(0.10, 0.14, 0.28).lerp(Color(1.0, 0.78, 0.6), day).lerp(grey * (0.3 + 0.6 * day), weather_dim * 0.6)
	_env.fog_density = lerpf(0.0030, 0.0016, day) + weather_dim * 0.0025
	if area != null and is_instance_valid(area) and "haze" in area:
		_env.fog_density *= float(area.get("haze"))      # a wide country thins its own distance fog
	if area != null and is_instance_valid(area) and "gloom" in area:
		# under a closed roof of leaves: less sky, greener air
		var dim: float = float(area.get("gloom"))
		_env.ambient_light_energy *= dim
		_env.ambient_light_color = _env.ambient_light_color.lerp(Color(0.52, 0.74, 0.56), 0.45 * day)
		_env.fog_light_color = _env.fog_light_color.lerp(Color(0.30, 0.44, 0.34) * (0.35 + 0.65 * day), 0.8)
	_stars.visible = day < 0.6
	_star_mat.set_shader_parameter("shine", (1.0 - smoothstep(0.1, 0.6, day)) * (1.0 - weather_dim))


## The part of the graphics setting that lives in the sky and the sun (see Settings.apply_graphics).
func apply_graphics() -> void:
	if _env == null or _sun == null:
		return
	var g: Dictionary = Settings.look()
	_env.ssao_enabled = bool(g["ssao"])
	_sun.directional_shadow_max_distance = float(g["shadow"])
	# every slice of the sun's shadow draws all that casts one again: Low has one slice
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if int(g["splits"]) > 1 else DirectionalLight3D.SHADOW_ORTHOGONAL


func respawn() -> void:
	if Rematch.died(player):
		return                       # it was only a memory
	if area == null:
		return                    # she is between two places: the next one will set her down
	var spawn: Array = area.respawn_point() if area.has_method("respawn_point") else area.spawn_for("")
	player.global_position = spawn[0]
	player.velocity = Vector3.ZERO
	get_tree().call_group("phoenix", "forgive")


## She fell off the edge of things: back on safe ground, a heart the poorer.
func fell() -> void:
	respawn()
	player.fall_hurt()


func _apply_mood(mood: String) -> void:
	_stars.visible = false
	if mood == "dungeon":
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = Color(0.02, 0.01, 0.02)
		_env.ambient_light_color = Color(0.45, 0.42, 0.62)
		_env.ambient_light_energy = 0.30
		_env.fog_enabled = true
		_env.fog_light_color = Color(0.10, 0.05, 0.06)
		_env.fog_density = 0.012
		_sun.light_energy = 0.22
		_sun.shadow_enabled = false
		_sun.rotation_degrees = Vector3(-75, 20, 0)
	else:
		_env.background_mode = Environment.BG_SKY
		_env.ambient_light_color = Color(0.72, 0.66, 0.78)
		_env.ambient_light_energy = 0.62
		_env.fog_enabled = true
		_env.fog_light_color = Color(1.0, 0.78, 0.6)
		_env.fog_density = 0.0016
		_sun.light_energy = 1.25
		_sun.shadow_enabled = true
		_sun.rotation_degrees = Vector3(-34, -140, 0)


func _build_sky() -> void:
	var sky_mat := OpenSky.new()
	sky_mat.sky_top_color = Color(0.20, 0.36, 0.72)
	sky_mat.sky_horizon_color = Color(1.0, 0.74, 0.52)
	sky_mat.ground_bottom_color = Color(0.35, 0.25, 0.22)
	sky_mat.ground_horizon_color = Color(1.0, 0.74, 0.52)
	_sky_mat = sky_mat
	# stars: a dome of tiny bright quads that follows the camera and fades in at dusk
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	_star_mat = ShaderMaterial.new()
	_star_mat.shader = load("res://shaders/star.gdshader")
	_star_mat.render_priority = -100          # the clouds go over them
	quad.material = _star_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = 420
	var srng := RandomNumberGenerator.new()
	srng.seed = 77
	for i in mm.instance_count:
		var dir := Vector3(srng.randfn(), absf(srng.randfn()) * 0.8 + 0.06, srng.randfn()).normalized()
		var sc: float = 1.7 * srng.randf_range(0.9, 2.6) * (2.2 if i % 37 == 0 else 1.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sc, sc, sc)), dir * 480.0))
		mm.set_instance_color(i, Color(1.0, 0.92, 0.8).lerp(Color(0.75, 0.85, 1.0), srng.randf()) * srng.randf_range(1.2, 2.6))
	_stars = MultiMeshInstance3D.new()
	_stars.multimesh = mm
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stars.extra_cull_margin = 16000.0
	_stars.visible = false
	add_child(_stars)
	_sky = Sky.new()
	_sky.sky_material = sky_mat
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = _sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 0.7
	_env.glow_bloom = 0.06
	_env.glow_hdr_threshold = 1.0
	_env.fog_sky_affect = 0.0
	_env.ssao_enabled = true
	_env.ssao_intensity = 1.2
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.light_color = Color(1.0, 0.90, 0.76)
	_sun.directional_shadow_max_distance = 90.0
	# two shadow cascades instead of four: every shadow caster is drawn half as often, which pays for the
	# livelier world; with a 90 m range the difference is not visible in play
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_split_1 = 0.16
	_sun.directional_shadow_blend_splits = true
	add_child(_sun)
	_apply_mood("day")
	apply_graphics()
