extends Node
## The world after the ending: the eight fights again (started, won, lost, given up, walked out of, quit), the birds that
## came home, and what people say.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_after.tscn -- play [sanctum shrine ... thehollow row quit door birds words]
## The fights themselves are played in each dungeon's own test; here each is really entered, and then ended by its own hand.

const ALL: Array[String] = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle", "updraft", "breath"]
const TMP := "user://after_test_%d.json"

var main: Node
var ember: EmberPlayer
var passes := 0
var fails := 0


func ok(what: String, yes: bool, note: String = "") -> void:
	passes += 1 if yes else 0
	fails += 0 if yes else 1
	print(("PASS  " if yes else "FAIL  ") + what + ("" if note == "" else "   [%s]" % note))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func until(what: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if what.call():
			return true
		await get_tree().physics_frame
	return bool(what.call())


## A journey that has seen the ending, with odds and ends in it that must not be touched.
func finished_game() -> void:
	GameState.new_game()
	for id in ALL:
		GameState.items[id] = true
	for d: String in Medal.ORDER:
		GameState.flags["medal_" + d] = true
		GameState.flags[str(Medal.OVER[d])] = true
	for f: String in ["game_done", "ending_seen", "medals_begun", "hollow_met", "hollow_cael", "sanctum_boss", "warden_down", "forge_boss", "heartwood_boss", "keep_boss", "aerie_boss",
			"understair_boss", "seen_hearthvale", "seen_roost", "mem_told", "rose_again"]:
		GameState.flags[f] = true
	GameState.flags["dng_shrine"] = {"k1": true, "bells": true, "odd_thing": 3}
	GameState.flags["dng_thehollow"] = {"ledge1": true, "k1": true}
	GameState.flags["kg_watch"] = 4
	GameState.flags["fish"] = 2
	GameState.max_hearts = 14
	GameState.hearts = 9
	GameState.chips = 1
	GameState.shards = 18
	GameState.sunstones = 431
	GameState.area = "village"
	GameState.set_objective("Go wherever you like")


func state() -> Dictionary:
	var s: Dictionary = Rematch.snapshot()
	var fl: Dictionary = s["flags"]
	for k: String in fl.keys():
		if k.begins_with("mem_"):
			fl.erase(k)
	for part: String in ["rooms", "been"]:          # (the small map draws the Ring while she stands in it)
		if fl.has("chart") and (fl["chart"] as Dictionary).has(part):
			(fl["chart"][part] as Dictionary).erase("afterhall")
	for k: String in ["message_text", "prompt_text", "_queue", "banner", "map_pos"]:
		s.erase(k)
	return s


func differs(a: Variant, b: Variant, path: String = "") -> String:
	if typeof(a) == TYPE_DICTIONARY and typeof(b) == TYPE_DICTIONARY:
		for k: Variant in a:
			if not b.has(k):
				return "%s/%s gone" % [path, k]
			var d: String = differs(a[k], b[k], "%s/%s" % [path, k])
			if d != "":
				return d
		for k: Variant in b:
			if not a.has(k):
				return "%s/%s new (%s)" % [path, k, str(b[k]).left(80)]
		return ""
	return "" if a == b else "%s: %s -> %s" % [path, str(a).left(60), str(b).left(60)]


func shot(name_: String) -> void:
	if OS.get_cmdline_user_args().has("shots") and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screens/after_%s.png" % name_)


func hall() -> void:
	await main.goto("afterhall", true)
	await frames(20)
	GameState.clear_all_messages()


func home() -> bool:
	return main.area is AfterHall and not Rematch.on() and not main._busy and not ember.frozen


## In at the door, by her own feet.
func walk_in() -> bool:
	if not await until(func() -> bool: return Rematch.on() and Rematch.now.step == "waiting" and not ember.frozen, 20.0):
		return false
	main.rig.yaw = ember.rotation.y + PI
	main.rig.global_position = ember.global_position
	Input.action_press("move_forward")
	var began: bool = await until(func() -> bool: return Rematch.on() and Rematch.now.step == "fight", 6.0)
	Input.action_release("move_forward")
	return began


## The fall of the one she is fighting, as the place itself would have it.
func finish_it() -> void:
	var a: Node = main.area
	match str(Rematch.now.line[0]):
		"sanctum":
			a._sentinel.queue_free()
		"shrine":
			a._warden.died.emit()
		"forge", "heartwood", "aerie":
			a.boss.died.emit()
		"keep":
			a.boss.kneeling.emit()
		"understair":
			a.chandler.slept.emit()
		"thehollow":
			a.king.quiet_now.emit()


func one(id: String) -> void:
	GameState.save_path = TMP % OS.get_process_id()
	finished_game()
	await hall()
	GameState.save_game()
	var kept: Dictionary = state()
	var file: String = FileAccess.get_file_as_string(GameState.save_path)
	# --- won
	(main.area as AfterHall).spots[id].action.call()
	ok("%s: the fight begins as she walks in" % id, await walk_in(), "%s at %s" % [main.area_name, ember.global_position])
	if not Rematch.on():
		return
	ok("%s: nothing can be saved in there" % id, GameState.save_path == "")
	ok("%s: nobody makes the old speeches" % id, GameState.message_text == "")
	await frames(150)
	ember._invuln = 1.0
	ok("%s: it is really fighting, and the clock runs" % id, Rematch.now.step == "fight" and Rematch.now.clock > 2.0 and GameState.banner.contains(":"), GameState.banner)
	ok("%s: with her own hearts" % id, GameState.max_hearts == 14)
	await shot("fight_" + id)
	finish_it()
	ok("%s: it is over when it falls" % id, await until(func() -> bool: return not Rematch.on() or Rematch.now.step == "won", 4.0))
	ok("%s: and she is back in the Ring" % id, await until(home, 14.0))
	await frames(60)
	await shot("back_" + id)
	ok("%s: her time is kept" % id, Rematch.best(id) > 2.0 and Rematch.best(id) < 20.0 and (main.area as AfterHall)._times[id].text != "", "%.2f" % Rematch.best(id))
	ok("%s: Flick has something to say" % id, GameState.message_text.begins_with("Flick"))
	var d: String = differs(kept, state())
	ok("%s: won, the journey is as it was" % id, d == "", d)
	ok("%s: and it can be saved again" % id, GameState.save_path == TMP % OS.get_process_id())
	var into: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.save_path))
	var from: Dictionary = JSON.parse_string(file)
	(into["flags"] as Dictionary).erase("mem_" + id)
	d = differs(from, into)
	ok("%s: the save has her time and nothing else new" % id, d == "", d)
	GameState.clear_all_messages()
	# --- lost, for real
	kept = state()
	(main.area as AfterHall).spots[id].action.call()
	ok("%s: again" % id, await walk_in())
	await frames(20)
	EmberPlayer.quick_death = false
	GameState.hearts = 1
	GameState.chips = 0
	ember._invuln = 0.0
	ember._ash = 0.0
	for i in 60:
		if ember.dying or not Rematch.on():
			break
		ember._invuln = 0.0
		ember.guarding = false
		ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
		await frames(1)
	ok("%s: she falls" % id, ember.dying)
	ok("%s: and is back in the Ring, on her feet" % id, await until(home, 14.0) and await until(func() -> bool: return ember.model.visible and not ember.dying, 4.0))
	EmberPlayer.quick_death = true
	d = differs(kept, state())
	ok("%s: lost, the journey is as it was" % id, d == "", d)
	GameState.clear_all_messages()
	# --- given up, half-way
	(main.area as AfterHall).spots[id].action.call()
	await walk_in()
	Rematch.give_up()
	ok("%s: given up from the pause menu" % id, await until(home, 14.0))
	d = differs(kept, state())
	ok("%s: given up, the journey is as it was" % id, d == "", d)
	DirAccess.remove_absolute(GameState.save_path)
	GameState.save_path = GameState.SAVE_PATH


## Walking out by a dungeon's own door, slipping, and quitting to the title in the middle.
func _part_quit() -> void:
	finished_game()
	await hall()
	var kept: Dictionary = state()
	(main.area as AfterHall).spots["sanctum"].action.call()
	await walk_in()
	main.fell()
	await frames(30)
	ok("a slip is not the end of it", Rematch.on() and main.area is Sanctum)
	main.goto("hollow")
	ok("out by the dungeon's own door: back to the Ring all the same", await until(home, 14.0) and main.area_name == "afterhall")
	var d: String = differs(kept, state())
	ok("...and the journey is as it was", d == "", d)
	(main.area as AfterHall).spots["forge"].action.call()
	await walk_in()
	main.hud.open_pause()
	await frames(4)
	var ids: Array = main.hud.menu.item_ids()
	ok("the pause menu offers a way out, and no saving", ids.has("leave_memory") and not ids.has("save"), str(ids))
	main.hud.close_pause()
	await frames(4)
	# the whole scene goes, as Quit to title does it
	var old: Node = main
	remove_child(old)
	old.queue_free()
	await frames(3)
	d = differs(kept, state())
	ok("quit in the middle: the journey is as it was", d == "" and not Rematch.on(), d)
	ok("...and has its save again", GameState.save_path == GameState.SAVE_PATH, GameState.save_path)
	await start_main()
	await main.goto("village", true)
	ok("and the game goes on", main.area is Village and not ember.frozen)


func _part_row() -> void:
	finished_game()
	await hall()
	var kept: Dictionary = state()
	(main.area as AfterHall).bowl.action.call()
	var met: Array[String] = []
	for id: String in Medal.ORDER:
		if not await walk_in():
			ok("the long run: %s" % id, false, "%s %s" % [main.area_name, ember.global_position])
			break
		met.append(str(Rematch.now.line[0]))
		ok("the long run: %s, with every heart full" % id, met[-1] == id and GameState.hearts == 14 and GameState.max_hearts == 14, "%d of %d" % [GameState.hearts, GameState.max_hearts])
		await frames(70)
		finish_it()
		await until(func() -> bool: return not Rematch.on() or Rematch.now.step == "going", 9.0)
	ok("all eight, and home", await until(home, 14.0))
	ok("one time for the whole of it, and one for each", Rematch.best("all") > 8.0 and Medal.ORDER.all(func(i: String) -> bool: return Rematch.best(i) > 1.0), "%.1f" % Rematch.best("all"))
	GameState.clear_all_messages()
	var d: String = differs(kept, state())
	ok("the journey is as it was", d == "", d)
	await hall()
	ok("the bowl burns gold from now on", (main.area as AfterHall)._flames.size() == 7)


## The door in the trunk, by her own feet; and the hall, with the maps open in it.
func _part_door() -> void:
	GameState.new_game()
	GameState.items = {"emberblade": true, "wingshield": true}
	await main.goto("village", true)
	ok("before the ending: no door, no garlands", main.area.find_child("RingDoor", true, false) == null)
	finished_game()
	GameState.flags.erase("mem_told")
	await main.goto("village", true)
	await frames(30)
	GameState.clear_all_messages()
	var a: AfterVillage = main.area.get_node("AfterVillage")
	ember.global_position = main.area.ground(0.0, -18.0) + Vector3(0, 0.2, 0)
	main.rig.yaw = PI
	main.rig.global_position = ember.global_position
	await frames(20)
	Input.action_press("move_forward")
	await until(func() -> bool: return ember.global_position.distance_to(a.door.global_position) < 1.7, 4.0)
	Input.action_release("move_forward")
	await frames(6)
	ok("she can walk up to it", ember.global_position.distance_to(a.door.global_position) < 2.2 and ember.is_on_floor(), str(ember.global_position))
	Input.action_press("interact")
	await frames(3)
	Input.action_release("interact")
	await frames(10)
	ok("they are both surprised to see it", GameState.message_text.contains("small round door"), GameState.message_text.left(60))
	GameState.clear_all_messages()
	ok("in they go", await until(func() -> bool: return not main._busy and main.area is AfterHall, 14.0), main.area_name)
	ok("Flick explains it, the first time", GameState.message_text.begins_with("Flick"))
	await frames(30)
	GameState.clear_all_messages()
	main.hud.toggle_map()
	await frames(10)
	ok("the map can be opened in there", main.hud.map_open)
	main.hud.toggle_map()
	await frames(10)
	# all round the wall and back, never through it
	var out := false
	for k in 12:
		main.rig.yaw = TAU * k / 12.0
		Input.action_press("move_forward")
		for i in 70:
			await frames(1)
			out = out or ember.global_position.length() > AfterHall.R + 0.6 or ember.global_position.y < -0.5
		Input.action_release("move_forward")
	ok("the wall holds, all the way round", not out)
	main.goto("village")
	await until(func() -> bool: return not main._busy and main.area is Village, 6.0)
	await frames(40)
	ok("and out again, on the grass behind the tree", ember.is_on_floor() and ember.global_position.z < -14.0, str(ember.global_position))


func _part_birds() -> void:
	for after: bool in [false, true]:
		var when: String = "after the ending" if after else "before the ending"
		if after:
			finished_game()
		else:
			GameState.new_game()
			GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true}
			GameState.max_hearts = 7
		for k in GameState.CAGES - 1:
			GameState.flags["freed_x%d" % k] = true
		await main.goto("village", true)
		await frames(60)
		ok("%s: one short, and there is no flock" % when, (main.area.get_node("AfterVillage") as AfterVillage).birds.is_empty())
		GameState.clear_all_messages()
		# the last cage
		var c := CagedPhoenix.new("the_last")
		main.area.add_child(c)
		var said: Array[String] = []
		c._free()
		await until(func() -> bool: return c._thanked, 5.0)
		for i in 6:
			said.append(GameState.message_text)
			GameState.clear_message()
		ok("%s: Flick knows it was the last" % when, said.any(func(t: String) -> bool: return t.contains("last cage")), str(said).left(200))
		GameState.clear_all_messages()
		await main.goto("field", true)
		await main.goto("village", true)
		var a: AfterVillage = main.area.get_node("AfterVillage")
		ok("%s: a bird for every cage" % when, a.birds.size() == GameState.CAGES, str(a.birds.size()))
		var had: int = GameState.max_hearts
		GameState.clear_all_messages()
		ok("%s: they are seen coming" % when, await until(func() -> bool: GameState.clear_all_messages(); return a.coming > 0.0, 5.0) and ember.frozen)
		if after:
			for e: Array in [[2.4, "home_1"], [4.6, "home_2"], [6.4, "home_3"], [9.8, "home_4"]]:
				await until(func() -> bool: return a.coming > float(e[0]) or a.coming < 0.0, 9.0)
				await shot(e[1])
		ok("%s: ...and then it is hers again" % when, await until(func() -> bool: return a.coming < 0.0, 16.0) and not ember.frozen and main.rig.camera.current and main.hud.visible)
		ok("%s: thanked, and a heart the richer" % when, GameState.message_text.begins_with("Flick") and GameState.max_hearts == had + 1 and GameState.flag("birds_home"))
		var astray := 0
		for e: Array in a.birds:
			if (e[0] as Node3D).global_position.distance_to(main.area.ground(0, -10)) > 24.0:
				astray += 1
		ok("%s: all of them at the Roost" % when, astray == 0, str(astray))
		GameState.clear_all_messages()
		await main.goto("field", true)
		await main.goto("village", true)
		a = main.area.get_node("AfterVillage")
		await frames(200)
		ok("%s: only the once" % when, a.coming < 0.0 and GameState.max_hearts == had + 1 and a.birds.size() == GameState.CAGES)
	# leaving in the middle of it
	finished_game()
	for k in GameState.CAGES:
		GameState.flags["freed_x%d" % k] = true
	await main.goto("village", true)
	var b: AfterVillage = main.area.get_node("AfterVillage")
	await until(func() -> bool: GameState.clear_all_messages(); return b.coming > 1.0, 6.0)
	await main.goto("field", true)
	await frames(30)
	ok("called away in the middle: she is free, and they will come another time", not ember.frozen and main.hud.visible and main.rig.camera.current and not GameState.flag("birds_home"))


func _part_words() -> void:
	var heard := {}
	for place: String in ["village", "smithy", "house_maren", "house_pip", "house_tolle", "town", "field", "pyre", "canyon", "nestwood", "shore", "gorge", "ashlands"]:
		finished_game()
		for f: String in ["gg_told", "gg_truth", "gg_verse_dorrit", "gg_verse_clem", "gg_verse_bea", "gg_said_amb", "gg_wicket", "gg_middle", "gg_wedged", "al_out", "al_n1", "al_n2", "al_reply", "cn_met", "cn_door", "cn_mouth",
				"nw_met", "nw_road_down", "nw_thanked", "heartwood_done", "py_met", "py_wheel", "seacave_done", "pyre_open", "earwig"]:
			GameState.flags[f] = true
		GameState.flags["al_letter"] = 3
		GameState.flags["py_tally"] = 3
		GameState.heal_full()
		for q: String in GameState.QUESTS:
			GameState.flags["q_" + q] = 2
		GameState.set_time(11.0)
		await main.goto(place, true)
		await frames(20)
		if place == "smithy":
			heard[main.area.orra_greets()] = place
		for n: Node in main.area.find_children("*", "", true, false):
			if not n is Villager:
				continue
			for i in 5:
				GameState.clear_all_messages()
				(n as Villager).talk()
				for page in 8:
					var t: String = GameState.message_text
					if t == "":
						break
					heard[t] = place
					GameState.clear_message()
				if get_tree().paused:
					get_tree().paused = false
					for m: Node in get_tree().root.find_children("*", "ShopMenu", true, false):
						m.queue_free()
	var missing: Array[String] = []
	for who: String in AfterWords.WORDS:
		for l: String in AfterWords.WORDS[who]:
			if not heard.has(l):
				missing.append(l.left(46))
	ok("everybody says what they have to say (%d people)" % AfterWords.WORDS.size(), missing.is_empty(), str(missing))
	var told: Array = heard.keys().filter(func(t: String) -> bool: return t.to_lower().contains("you are the phoenix") or t.to_lower().contains("you're the phoenix"))
	ok("and nobody says it outright", told.is_empty())
	GameState.new_game()
	GameState.items = {"emberblade": true}
	await main.goto("village", true)
	await frames(10)
	var early := false
	for n: Node in main.area.find_children("*", "", true, false):
		if n is Villager:
			GameState.clear_all_messages()
			(n as Villager).talk()
			for who: String in AfterWords.WORDS:
				early = early or GameState.message_text in AfterWords.WORDS[who]
	ok("and none of it before the ending", not early)


func start_main() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	ember = main.player


func _ready() -> void:
	await start_main()
	GameState.time_scale = 0.0
	var want: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a in ["play", "bare", "shots"])
	for id: String in Medal.ORDER:
		if want.is_empty() or want.has(id):
			await one(id)
	for p: String in ["quit", "row", "door", "birds", "words"]:
		if want.is_empty() or want.has(p):
			await call("_part_" + p)
	print("RESULT: %d passed, %d failed" % [passes, fails])
	get_tree().quit(0 if fails == 0 else 1)
