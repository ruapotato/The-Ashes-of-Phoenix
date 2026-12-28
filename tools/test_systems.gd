extends Node
## The machinery round the play: loading into every place, changing place at bad moments, pausing, and what grows.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_systems.tscn -- play [load] [moments] [menus] [leak]

const DUNGEONS: Array[String] = ["sanctum", "shrine", "forge", "heartwood", "keep", "aerie", "understair", "thehollow", "seacave", "mine", "glasshouse"]
const OUTDOORS: Array[String] = ["village", "hollow", "field", "town", "nestwood", "grounds", "canyon", "pyre", "shore", "ashlands", "gorge"]
const ITEMS: Array[String] = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle", "updraft", "breath"]

var main: Node
var ember: EmberPlayer
var fails := 0
var tmp := ""


func check(what: String, good: bool, note: String = "") -> void:
	if not good:
		fails += 1
	print("%s  %s%s" % ["PASS" if good else "FAIL", what, ("   [" + note + "]") if note != "" else ""])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	tmp = OS.get_temp_dir().path_join("ashes_systems_test_%d.json" % OS.get_process_id())
	GameState.save_path = tmp
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	ember = main.player
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var all: bool = not (args.has("load") or args.has("moments") or args.has("menus") or args.has("leak") or args.has("orphans"))
	if all or args.has("load"):
		await _load()
	if all or args.has("moments"):
		await _moments()
	if all or args.has("menus"):
		await _menus()
	if args.has("orphans"):
		await _orphans()
	if all or args.has("leak"):
		await _leak()
	for tail: String in ["", ".bak", ".new"]:
		if FileAccess.file_exists(tmp + tail):
			DirAccess.remove_absolute(tmp + tail)
	GameState.save_path = GameState.SAVE_PATH
	print("RESULT: %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit(0 if fails == 0 else 1)


func _kit() -> void:
	GameState.new_game()
	for i: String in ITEMS:
		GameState.items[i] = true
	GameState.max_hearts = 8
	GameState.heal_full()


## She is standing: on a floor, not sinking, not shut into something that pushes her about.
func _standing(what: String) -> void:
	GameState.clear_all_messages()
	await _frames(40)
	var a: Vector3 = ember.global_position
	await _frames(50)
	var b: Vector3 = ember.global_position
	GameState.clear_all_messages()
	var good: bool = (ember.is_on_floor() or ember.swimming) and a.distance_to(b) < 0.3 and not ember.frozen and not ember.dying and GameState.hearts > 0
	check(what, good, "at %s, floor %s, moved %.2f, frozen %s, hearts %d" % [b.snapped(Vector3(0.1, 0.1, 0.1)), ember.is_on_floor(), a.distance_to(b), ember.frozen, GameState.hearts])


func _put(text: String) -> void:
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(tmp + ".bak"):
		DirAccess.remove_absolute(tmp + ".bak")


## Loading: as Continue does it, into every place a save can name.
func _load() -> void:
	for id: String in DUNGEONS + OUTDOORS:
		_kit()
		GameState.sunstones = 77
		var dungeon: bool = id in DUNGEONS
		GameState.area = "village" if dungeon else id
		GameState.dungeon = id if dungeon else ""
		GameState.save_game()
		GameState.new_game()
		var got: bool = GameState.load_game()
		await main.goto(GameState.dungeon if GameState.dungeon != "" else GameState.area, true)
		check("a save made in %s loads there" % id, got and main.area_name == id and GameState.sunstones == 77 and GameState.has_item("egg"), main.area_name)
		await _standing("...and she is standing on the floor in %s" % id)
	# what an older game, or a damaged file, may hold
	var olds: Array = [
		["no place at all", "{\"sunstones\": 5}", "village"],
		["a place there no longer is", "{\"sunstones\": 5, \"area\": \"oldmeadow\", \"dungeon\": \"crypt\"}", "village"],
		["the old name of Northvale", "{\"sunstones\": 5, \"area\": \"meadow\"}", "hollow"],
		["a room indoors as its area", "{\"sunstones\": 5, \"area\": \"smithy\"}", "village"],
		["the wrong kinds of thing in it", "{\"sunstones\": \"5\", \"items\": [1, 2], \"flags\": \"none\", \"area\": 7, \"dungeon\": null, \"max_hearts\": -3, \"time\": \"noon\", \"shards\": null}", "village"],
		["a dungeon's record that is not one", "{\"sunstones\": 5, \"items\": {\"emberblade\": true}, \"flags\": {\"dng_sanctum\": 3, \"q_herd\": 2.0}, \"dungeon\": \"sanctum\", \"area\": \"hollow\"}", "sanctum"],
		["hearts beyond counting", "{\"sunstones\": 5e30, \"max_hearts\": 4000, \"shards\": -2, \"time\": 99}", "village"],
	]
	for o: Array in olds:
		_put(str(o[1]))
		GameState.new_game()
		var got: bool = GameState.load_game()
		await main.goto(GameState.dungeon if GameState.dungeon != "" else GameState.area, true)
		check("an old save with %s loads" % o[0], got and main.area_name == str(o[2]) and GameState.max_hearts >= 3 and GameState.max_hearts <= 30 and GameState.hearts == GameState.max_hearts and GameState.sunstones >= 0 and GameState.sunstones <= 9999 and GameState.shards >= 0 and GameState.time_of_day >= 0.0 and GameState.time_of_day < 24.0, "%s, %d hearts, %d stones" % [main.area_name, GameState.max_hearts, GameState.sunstones])
		await _standing("...and she is standing on the floor")
		GameState.save_game()
		GameState.new_game()
		check("...and saves again as a save of today", GameState.load_game() and int(GameState.flags.get("__none__", 0)) == 0 and GameState.saved_version() == GameState.SAVE_VERSION, str(GameState.saved_version()))


## After a change of place, whatever she was doing: on her feet, whole, herself, and the screen clear.
func _arrived(what: String, want: String) -> void:
	var t := 0
	while (bool(main.get("_busy")) or ember.dying or ember._ash > 0.0) and t < 1200:
		await get_tree().physics_frame
		t += 1
	GameState.clear_all_messages()
	await _frames(60)
	var hud: Hud = main.hud
	var note: String = "in %s, busy %s, dying %s, frozen %s, fade %.2f, model %s, mount %s, carried %s, ash %.1f, gliding %s, paused %s, mask %d" % [main.area_name, main.get("_busy"), ember.dying, ember.frozen, hud.fade, ember.model.visible, ember.mount, ember.carried, ember._ash, ember.gliding, get_tree().paused, ember.collision_mask]
	check(what, main.area_name == want and not bool(main.get("_busy")) and not ember.dying and not ember.frozen and hud.fade < 0.01 and ember.model.visible and (ember.mount == null or is_instance_valid(ember.mount)) and (ember.carried == null or is_instance_valid(ember.carried)) and not get_tree().paused and ember.collision_mask == _mask and not ember.hatching, note)
	await _standing("...and she stands there")


var _mask := 0


func _begin(id: String) -> void:
	_kit()
	await main.goto(id, true)
	await _frames(40)
	GameState.clear_all_messages()


## Changing place at bad moments.
func _moments() -> void:
	await _begin("village")
	_mask = ember.collision_mask
	# twice at once: the first wins, the second is not kept for later
	main.goto("hollow")
	main.goto("field")
	await _arrived("two ways out at once: she takes the first", "hollow")
	# with a page still open
	GameState.show_message("Flick: \"Look!\"")
	main.goto("village")
	await _frames(100)
	check("a page open as she leaves does not hold the way shut", main.area_name == "village" and not bool(main.get("_busy")), "%s %s" % [main.area_name, main.get("_busy")])
	check("...and does not follow her there", not GameState.message_text.contains("Look!") and not "Flick: \"Look!\"" in GameState._queue, GameState.message_text)
	await _arrived("...and she arrives", "village")
	# made a step at a time, with the mark turning, as it is in play
	main.in_steps = true
	main.goto("hollow")
	var turned := false
	for i in 400:
		await get_tree().process_frame
		turned = turned or main.hud.loading
	await _arrived("a place she has not been to lately: the mark turns until it stands (%s)" % turned, "hollow")
	check("...and is gone again", turned and not main.hud.loading)
	main.goto("village")
	await _arrived("the village, made in steps", "village")
	var steps_made: int = main.area.find_children("*", "", true, false).size()
	main.in_steps = false
	main.goto("hollow")
	await _arrived("(and off again)", "hollow")
	main.goto("village")
	await _arrived("...is the village made at once", "village")
	check("...to the last thing in it", absi(main.area.find_children("*", "", true, false).size() - steps_made) <= 12, "%d, %d" % [steps_made, main.area.find_children("*", "", true, false).size()])
	# as ash
	ember.ash_form()
	await _frames(10)
	check("(she is ash)", ember._ash > 0.0)
	main.goto("hollow")
	await _arrived("leaving as ash", "hollow")
	# on the wing
	ember.global_position += Vector3(0, 14, 0)
	ember.velocity = Vector3.ZERO
	Input.action_press("jump")
	await _frames(30)
	check("(she is gliding)", ember.gliding)
	main.goto("village")
	await _frames(30)
	Input.action_release("jump")
	await _arrived("leaving on the wing", "village")
	# while her hearts run out
	EmberPlayer.quick_death = false
	GameState.hearts = 1
	GameState.chips = 0
	ember._invuln = 0.0
	ember.hurt(4, ember.global_position + Vector3(0, 0, 1))
	await _frames(20)
	check("(she is dying)", ember.dying)
	main.goto("hollow")
	await _arrived("a way out taken while she falls to ash", "hollow")
	check("...with her hearts back", GameState.hearts == GameState.max_hearts, str(GameState.hearts))
	# dying, and the game stopped and started meanwhile
	GameState.hearts = 1
	ember._invuln = 0.0
	ember.hurt(4, ember.global_position + Vector3(0, 0, 1))
	await _frames(30)
	(main.hud as Hud).open_pause()
	var stopped: bool = get_tree().paused
	for i in 90:
		await get_tree().process_frame
	(main.hud as Hud).close_pause()
	await _arrived("pausing while she falls to ash (paused: %s)" % stopped, "hollow")
	EmberPlayer.quick_death = true
	# the pause menu during the fade of a change of place
	main.goto("village")
	await _frames(4)
	(main.hud as Hud).open_pause()
	var held: bool = get_tree().paused
	for i in 60:
		await get_tree().process_frame
	check("...the change of place waits while the game is paused", not held or main.area_name == "hollow", main.area_name)
	(main.hud as Hud).close_pause()
	await _arrived("pausing as the screen goes dark", "village")
	# carrying a bird
	var bird: TruePhoenix = null
	for n in get_tree().get_nodes_in_group("phoenix"):
		if n is TruePhoenix and (bird == null or (n as Node3D).global_position.distance_to(ember.global_position) < bird.global_position.distance_to(ember.global_position)):
			bird = n
	if bird != null:
		ember.global_position = bird.global_position + Vector3(0.6, 0.1, 0)
		await _frames(30)
		bird.lift_up()
		await _frames(30)
		check("(she is carrying a bird)", ember.carried == bird)
		main.goto("hollow")
		await _arrived("leaving with a bird in her arms", "hollow")
		check("...her arms are empty", ember.carried == null, str(ember.carried))
	# in the saddle
	GameState.flags["earwig"] = true
	await main.goto("field", true)
	await _frames(60)
	var bug: Earwig = null
	for n in get_tree().get_nodes_in_group("earwig"):
		if (n as Node).is_inside_tree() and not (n as Node).is_queued_for_deletion():
			bug = n
	if bug != null:
		bug.begin_mount(ember)
		await _frames(90)
		check("(she is riding)", ember.is_mounted())
		main.goto("town")
		await _arrived("leaving in the saddle", "town")
		main.goto("sr_inn")
		await _arrived("going indoors from the saddle", "sr_inn")
		check("...on her own feet", not ember.is_mounted() and not ember._body_shape.disabled, "mounted %s" % ember.is_mounted())
	else:
		check("(there is an earwig in the field)", false)
	# the egg left behind
	await _begin("village")
	ember.use_egg()
	await _frames(20)
	check("(the egg is out)", PhoenixEgg.out(get_tree()) != null)
	main.goto("hollow")
	await _arrived("leaving the egg behind", "hollow")
	check("...it is in her bag again", PhoenixEgg.out(get_tree()) == null)
	# back to the title in the middle of a change of place
	main.goto("village")
	await _frames(8)
	main.call("_restart")
	for i in 200:
		await get_tree().process_frame
	main = get_tree().get_first_node_in_group("main")
	ember = main.player
	await _frames(60)
	await _arrived("starting again in the middle of a change of place", "village")


func _key(action: String, down: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = down
	Input.parse_input_event(ev)


func _shady() -> Array:
	var cast := 0
	var far := 0.0
	for n in main.area.find_children("*", "MultiMeshInstance3D", true, false):
		var m := n as MultiMeshInstance3D
		cast += int(m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		far = maxf(far, m.visibility_range_end)
	return [cast, far]


func _menus() -> void:
	await _begin("village")
	var hud: Hud = main.hud
	# the controller goes
	GameState.pad_active = true
	GameState.pad_device = 0
	GameState.call("_on_joy_connection", 0, false)
	await _frames(3)
	check("the controller in use is pulled out: the game waits in the pause menu", hud.pause_open and get_tree().paused and not GameState.pad_active)
	hud.close_pause()
	GameState.call("_on_joy_connection", 1, false)
	await _frames(3)
	check("...another one going does not stop anything", not hud.pause_open and not get_tree().paused)
	# a page that she cannot turn herself (the waking), with the pause menu over it
	main.call("_read", "Flick: \"Look!\"")
	await _frames(5)
	hud.open_pause()
	for i in 4:
		await get_tree().process_frame
	_key("interact", true)
	for i in 4:
		await get_tree().process_frame
	_key("interact", false)
	for i in 4:
		await get_tree().process_frame
	check("a button pressed in the pause menu does not turn the page behind it", GameState.message_text != "", GameState.message_text)
	hud.close_pause()
	for i in 4:
		await get_tree().process_frame
	_key("interact", true)
	for i in 4:
		await get_tree().process_frame
	_key("interact", false)
	await _frames(4)
	check("...and turns it once the game is running again", GameState.message_text == "", GameState.message_text)
	# what the graphics steps do to the world, and that it can all be given back
	var high: Array = _shady()
	Settings.graphics = 0
	Settings.apply_graphics()
	await _frames(3)
	var low: Array = _shady()
	var sun: DirectionalLight3D = main.get("_sun")
	check("Low: leaves and other things drawn by the hundred cast no shadows", int(high[0]) > 0 and int(low[0]) == 0, "%d -> %d" % [high[0], low[0]])
	check("Low: far things are drawn less far, and the sun's shadow in one slice", float(low[1]) < float(high[1]) - 5.0 and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL and sun.directional_shadow_max_distance <= 40.0, "%.0f -> %.0f m" % [high[1], low[1]])
	await main.goto("hollow", true)
	await _frames(5)
	check("Low: a place built afterwards is cut down too", int(_shady()[0]) == 0, str(_shady()))
	await main.goto("village", true)
	Settings.graphics = 2
	Settings.apply_graphics()
	await _frames(3)
	check("High again: everything is as its maker asked", _shady() == high and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "%s, was %s" % [_shady(), high])
	# more errands than the map's panel holds
	for q: String in GameState.QUESTS:
		GameState.flags["q_" + q] = 1
	hud.toggle_map()
	for i in 6:
		await get_tree().process_frame
	var ms: MapScreen = hud.map_screen
	var next: int = ms._errand_next
	check("the map with eighteen errands shows the first, and says there are more", next > 0, str(next))
	var pages := 0
	while pages < 12:
		_key("jump", true)
		for i in 3:
			await get_tree().process_frame
		_key("jump", false)
		for i in 3:
			await get_tree().process_frame
		pages += 1
		if ms._errand_from == 0:
			break
	check("...and the rest can be turned to, and round to the first again", pages > 1 and pages < 12 and ms._errand_from == 0, "%d pages" % pages)
	hud.toggle_map()
	await _frames(20)
	check("...and the button that turned them is not a jump when the map is shut", ember.is_on_floor() and not get_tree().paused)
	GameState.save_game()
	check("the save says which kind it is", GameState.saved_version() == GameState.SAVE_VERSION, str(GameState.saved_version()))


## Which change of place leaves nodes behind, and what they are (`orphans` on the command line).
func _orphans() -> void:
	_kit()
	var seen: Dictionary = {}
	for id: int in Node.get_orphan_node_ids():
		seen[id] = true
	for id: String in ["village", "hollow", "sanctum", "hollow", "village", "home", "village", "field", "town", "sr_inn", "town", "field", "village"]:
		await main.goto(id, true)
		await _frames(30)
		GameState.clear_all_messages()
		var tally: Dictionary = {}
		var fresh := 0
		for oid: int in Node.get_orphan_node_ids():
			if seen.has(oid):
				continue
			seen[oid] = true
			fresh += 1
			var n := instance_from_id(oid) as Node
			var top: Node = n
			while top.get_parent() != null:
				top = top.get_parent()
			var scr: Script = top.get_script()
			var key: String = "%s %s (%s)" % [top.get_class(), scr.resource_path.get_file() if scr != null else "", str(top.name).rstrip("0123456789@")]
			tally[key] = int(tally.get(key, 0)) + 1
		print("ORPHANS on arriving in %s: %d new  %s" % [id, fresh, tally])


func _leak() -> void:
	_kit()
	var round_: Array[String] = ["village", "hollow", "sanctum", "hollow", "village", "home", "village", "field", "town", "sr_inn", "town", "field"]
	var rows: Array = []
	for lap in 4:
		for id: String in round_:
			await main.goto(id, true)
			await _frames(20)
			GameState.clear_all_messages()
		await _frames(30)
		rows.append([Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
		print("lap %d: nodes %d, orphans %d, objects %d, resources %d, memory %.0f MB" % [lap, rows[lap][0], rows[lap][1], rows[lap][2], rows[lap][3], rows[lap][4]])
	check("48 changes of place: nodes do not pile up", rows[3][0] <= rows[1][0] * 1.02 + 50, "%d -> %d" % [rows[1][0], rows[3][0]])
	check("...nor nodes left with no parent", rows[3][1] <= rows[1][1] + 20, "%d -> %d" % [rows[1][1], rows[3][1]])
	check("...nor objects", rows[3][2] <= rows[1][2] * 1.03 + 500, "%d -> %d" % [rows[1][2], rows[3][2]])
	check("...nor memory", rows[3][4] <= rows[1][4] * 1.08 + 30.0, "%.0f -> %.0f MB" % [rows[1][4], rows[3][4]])
