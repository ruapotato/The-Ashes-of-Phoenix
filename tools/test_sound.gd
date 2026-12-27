extends Node
## Sounds that fade while they play do it on buses of their own (see Sfx.channel: changing a playing player's
## volume can close the game), and they still fade, cross over and fall silent as they should.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_sound.tscn -- play

var fails := 0


func check(what: String, ok: bool, note: String = "") -> void:
	fails += 0 if ok else 1
	print(("PASS  " if ok else "FAIL  ") + what + ("" if note == "" else "   [%s]" % note))


func db(p: AudioStreamPlayer) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(p.bus))


func wait(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().process_frame


func _ready() -> void:
	# nobody in the game may touch the volume of a player that could be playing
	var bad: Array = []
	for path: String in _scripts("res://scripts"):
		var before := ""
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			if line.contains("volume_db =") and not line.contains("_duck") and not line.strip_edges().begins_with("#") and not before.contains("p.stream ="):
				bad.append(path.get_file() + ": " + line.strip_edges())
			before = line
	check("no script changes the volume of a sound that is playing", bad.is_empty(), str(bad))
	Sfx.set_music("village")
	await wait(3.0)
	var one: AudioStreamPlayer = Sfx._music[Sfx._music_on]
	check("the music comes up", one.playing and absf(db(one) - Sfx.MUSIC_DB) < 0.5, "%.1f" % db(one))
	check("...through the Music bus, and sounds through theirs", AudioServer.get_bus_send(AudioServer.get_bus_index(one.bus)) == &"Music")
	Sfx.set_music("field")
	await wait(0.6)
	var two: AudioStreamPlayer = Sfx._music[Sfx._music_on]
	check("the next tune crosses over it", two != one and one.playing and two.playing and db(one) < Sfx.MUSIC_DB - 6.0, "%.1f and %.1f" % [db(one), db(two)])
	await wait(3.0)
	check("...and the first is put away", not one.playing and absf(db(two) - Sfx.MUSIC_DB) < 0.5)
	for i in 6000:
		if Sfx.long_ready:
			break
		OS.delay_msec(15)              # (they are made on another core, in real time)
		await get_tree().process_frame
	Sfx.set_bed("wind", -20.0)
	await wait(3.0)
	var bed: AudioStreamPlayer = Sfx._beds["wind"][0]
	check("a background sound comes up to its loudness", bed.playing and absf(db(bed) + 20.0) < 0.5, "%.1f" % db(bed))
	Sfx.set_bed("wind", -99.0)
	await wait(3.0)
	check("...and goes away again", not bed.playing and db(bed) <= Sfx.OFF_DB + 0.5)
	for i in 60:
		Sfx.play("hit", -6.0 - i % 5)
		await get_tree().process_frame
	check("many short sounds at once: they play", Sfx._players.any(func(p: AudioStreamPlayer) -> bool: return p.playing))
	Sfx.set_music("")
	await wait(3.0)
	check("silence when there is no tune", not one.playing and not two.playing)
	print("RESULT: %s" % ("ALL PASS" if fails == 0 else "%d failed" % fails))
	get_tree().quit(0 if fails == 0 else 1)


func _scripts(dir: String) -> Array:
	var out: Array = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir + "/" + d))
	return out
