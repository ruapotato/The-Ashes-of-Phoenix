extends SceneTree
## The voices: every recording loads and belongs to a page that is still in the game, in the right voices; the player
## (scripts/voice.gd) says a page when it is shown, and stops when it is turned, closed, paused or left.
##
##   ./godot --headless --fixed-fps 60 -s tools/test_voice.gd -- play [strict]
##   (strict: also fail if any page that is spoken has no recording yet, as after tools/voice/run.sh it should not)
##
## Pages with no recording are counted, not failed: the game shows those as text only. A popup for something picked up
## (GameState.found, "You found ...", a chest's words; "silent" in lines.json) is never said, and must have no recording.

var fails := 0
var gs: Node
var voice: Node
var st: Variant                  # Settings (loaded at run time: see test_menu.gd)


func check(name: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func heard(max_frames: int = 240) -> bool:
	for i in max_frames:
		if voice.speaking():
			return true
		await process_frame
	return false


func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null


func _files(cast: Dictionary, lines: Array, built: Dictionary) -> Array:
	var by_id: Dictionary = {}
	var names_ok := true
	for l: Dictionary in lines:
		by_id[l["id"]] = l
		if voice.page_id(l["text"]) != l["id"]:
			names_ok = false
			print("   the game would look for ", voice.page_id(l["text"]), ", not ", l["id"], ": ", str(l["text"]).left(60))
	check("the game and the tools give every page the same name", names_ok, "%d pages" % lines.size())
	var silent: Array[String] = []
	var astray: Array[String] = []
	var wrong: Array[String] = []
	var seconds := 0.0
	var bytes := 0
	var have: Array = []
	for f: String in ResourceLoader.list_directory("res://voice"):
		if not f.ends_with(".ogg"):
			continue
		var id: String = f.get_basename()
		var s: AudioStream = ResourceLoader.load("res://voice/" + f, "", ResourceLoader.CACHE_MODE_IGNORE) as AudioStream
		if s == null or s.get_length() < 0.2:
			silent.append(id)
			continue
		seconds += s.get_length()
		if FileAccess.file_exists("res://voice/" + f):
			bytes += FileAccess.open("res://voice/" + f, FileAccess.READ).get_length()
		if not by_id.has(id) or bool(by_id[id].get("silent", false)):
			astray.append(id)
			continue
		var who: Dictionary = {}
		for part: Array in by_id[id]["parts"]:
			who[part[0]] = true
			if not (cast["speakers"] as Dictionary).has(part[0]):
				wrong.append(id)
		var said: Array = (built.get(id, {}) as Dictionary).get("who", [])
		var due: Array = who.keys()
		due.sort()
		said = said.duplicate()
		said.sort()
		if due != said:
			wrong.append(id)
		if absf(s.get_length() - float((built.get(id, {}) as Dictionary).get("secs", 0.0))) > 0.5:
			wrong.append(id)
		have.append(by_id[id])
	check("every recording loads", silent.is_empty(), str(silent.slice(0, 6)))
	check("every recording is of a page that is in the game now, and is not a popup", astray.is_empty(), "%d astray %s" % [astray.size(), astray.slice(0, 4)])
	check("every recording is whole, and in the voices its page asks for", wrong.is_empty(), str(wrong.slice(0, 6)))
	check("all together they are under 200 MB", bytes < 200_000_000, "%.1f MB, %.1f hours" % [bytes / 1e6, seconds / 3600.0])
	var quiet: int = lines.filter(func(l: Dictionary) -> bool: return bool(l.get("silent", false))).size()
	print("      %d of %d spoken pages have a voice (and %d popups are silent)" % [have.size(), lines.size() - quiet, quiet])
	if OS.get_cmdline_user_args().has("strict"):
		var mute: Array = lines.filter(func(l: Dictionary) -> bool: return not bool(l.get("silent", false)) and not FileAccess.file_exists("res://voice/%s.ogg" % l["id"]))
		check("strict: every page that is spoken has a recording", mute.is_empty(), "%d without: %s" % [mute.size(), str(mute.map(func(l: Dictionary) -> String: return str(l["text"]).left(30)).slice(0, 3))])
	return have


func _run() -> void:
	gs = root.get_node("GameState")
	voice = root.get_node("Voice")
	st = load("res://scripts/ui/settings.gd")
	await frames(3)
	var lines: Array = _json("res://tools/voice/lines.json")
	var have: Array = _files(_json("res://tools/voice/cast.json"), lines, _json("res://tools/voice/built.json"))
	# whose words are whose
	var flick_ok := true
	for l: Dictionary in lines:
		var t: String = l["text"]
		if t.begins_with("Flick: \"") and t.count("\"") == 2 and t.ends_with("\""):
			if l["parts"].size() != 1 or l["parts"][0][0] != "flick" or str(l["parts"][0][1]).contains("Flick:"):
				flick_ok = false
				print("   ", t.left(80))
	check("a page that is all Flick is said by Flick, without his name", flick_ok)

	# ---------------------------------------------------------------- the player
	have = have.filter(func(l: Dictionary) -> bool: return not str(l["text"]).contains("{"))
	if have.size() < 3:
		check("there are recordings to try the player with", false)
		quit(1)
		return
	var a: String = have[0]["text"]
	var b: String = have[1]["text"]
	gs.clear_all_messages()
	await frames(3)
	check("nobody speaks when there is nothing to read", not voice.speaking())
	gs.show_message(a)
	check("a page is said when it is shown", await heard())
	check("...the right one", voice.saying == voice.page_id(a) and voice.player.stream != null)
	var music: int = AudioServer.get_bus_index(&"Music")
	await frames(40)
	var duck: AudioEffectAmplify = AudioServer.get_bus_effect(music, AudioServer.get_bus_effect_count(music) - 1) as AudioEffectAmplify
	check("the music steps back", duck != null and duck.volume_db < -5.0, "%.1f dB" % (duck.volume_db if duck else 0.0))
	gs.show_message(b)
	await frames(3)
	check("a page that is waiting its turn is not said yet", voice.saying == voice.page_id(a))
	gs.clear_message()
	await frames(2)
	check("turning the page stops it at once", not voice.speaking() and voice.saying == voice.page_id(b))
	check("...and the next page is said", await heard() and voice.saying == voice.page_id(b))
	gs.clear_message()
	await frames(2)
	check("closing the box stops it at once", not voice.speaking() and voice.saying == "")
	await frames(60)
	check("the music comes back", duck != null and duck.volume_db > -0.1)
	for k in 5:                       # skipping fast
		gs.show_message(have[k % have.size()]["text"])
	for k in 5:
		await frames(1)
		gs.clear_message()
	await frames(40)
	check("pages skipped faster than they can be said leave nothing behind", not voice.speaking() and voice.saying == "" and gs.message_text == "")
	gs.show_message(a)
	await heard()
	paused = true
	await frames(2)
	check("pausing stops it at once", not voice.speaking())
	paused = false
	await frames(30)
	check("...and it does not start again by itself", not voice.speaking())
	gs.clear_message()
	await frames(2)
	gs.show_message(a)
	await heard()
	gs.new_game()                     # what "quit to title" does to the text box
	await frames(2)
	check("leaving for the title stops it", not voice.speaking() and voice.saying == "")

	# popups for what is picked up are shown, and never said
	var c: String = have[-1]["text"]          # (from the far end: once shown as a popup, a page stays one)
	gs.found(c)
	await frames(60)
	check("a popup (GameState.found) is shown but never said, though it has a recording", gs.message_text == c and not voice.speaking())
	gs.clear_all_messages()
	check("...and so is any page that opens with \"You found\", \"You got\" or \"You bought\"", gs.is_silent("You found a SMALL KEY!") and gs.is_silent("You got 40 SUNSTONES!") and gs.is_silent("You bought the WINGSHIELD!") and not gs.is_silent(a))

	# a shop: the game is paused, and the shopkeeper talks
	var shops: Variant = load("res://scripts/ui/shop_menu.gd")
	var host := Node.new()
	root.add_child(host)
	var talk: Array = have.filter(func(l: Dictionary) -> bool: return str(l["text"]).contains("\"") and not str(l["text"]).contains("\n"))
	var sa: String = talk[0]["text"]
	var sb: String = talk[1]["text"]
	var shop: Node = shops.open_shop(host, {"title": "A SHOP", "greet": sa, "wares": []})
	check("a shopkeeper is heard, though the game stands still", await heard() and paused and voice.saying == voice.page_id(sa))
	shop.said = shop._flat_text(sb)
	await frames(2)
	check("...and answers in new words at once", voice.saying == voice.page_id(sb) and not voice.speaking())
	await heard()
	shop.said = "You drink the tea. All your hearts are full again."
	await frames(40)
	check("...but what is bought is not read out in a shop (only the shopkeeper talks)", not voice.speaking())
	await heard()
	shop.get_parent().queue_free()
	await frames(4)
	check("...and stops when the shop is left", not voice.speaking() and not paused)
	host.queue_free()

	# missing recordings
	gs.show_message("Nobody has ever recorded this page (%d)." % 12345)
	await frames(30)
	check("a page with no recording is simply silent", not voice.speaking() and gs.message_text != "")
	gs.clear_message()
	check("...say() answers 0 for one", voice.say("Nor this one.") == 0.0)
	check("...and the length for one there is", voice.say(a) > 0.2 and voice.speaking())
	await frames(20)
	check("words said by a card are not cut off by an empty text box", voice.speaking())
	voice.stop()

	# settings
	var bus: int = AudioServer.get_bus_index(&"Voice")
	check("voices have a bus of their own", bus >= 0 and voice.player.bus == &"Voice")
	st.path = OS.get_temp_dir().path_join("ashes_voice_test_%d.cfg" % OS.get_process_id())
	var full: float = AudioServer.get_bus_volume_db(bus)
	st.set_value("voice", 0.4)
	check("the slider turns them down", AudioServer.get_bus_volume_db(bus) < full - 6.0 and not AudioServer.is_bus_mute(bus))
	st.set_value("voices", false)
	gs.show_message(a)
	await frames(40)
	check("Voices off: silence", not voice.speaking())
	gs.clear_message()
	st.voices = true
	st.voice = 0.8
	st.load_settings()
	check("both are kept in the settings file", not st.voices and is_equal_approx(st.voice, 0.4))
	st.set_value("voices", true)
	gs.show_message(a)
	await heard()
	st.set_value("voices", false)
	await frames(2)
	check("switching them off stops the one that is speaking", not voice.speaking())
	gs.clear_message()
	DirAccess.remove_absolute(st.path)
	st.path = "user://settings.cfg"

	# what it costs a frame
	st.voices = true
	st.voice = 0.8
	st.apply_audio()
	var cost: Array[int] = []
	for l: Dictionary in have.slice(0, 60):
		gs.show_message(l["text"])
		for k in 12:
			var t0: int = Time.get_ticks_usec()
			voice._process(1.0 / 60.0)
			cost.append(Time.get_ticks_usec() - t0)
			await process_frame
		gs.clear_message()
		await process_frame
	cost.sort()          # (the very worst of them is as likely to be this machine doing something else: it is printed, not judged)
	var most: int = cost[int(cost.size() * 0.99)]
	check("starting a page never holds up a frame", most < 1500, "99 in 100 under %.2f ms, the worst %.2f ms" % [most / 1000.0, cost[-1] / 1000.0])
	print("%s: %d failed" % ["ALL PASSED" if fails == 0 else "FAILED", fails])
	quit(1 if fails > 0 else 0)
