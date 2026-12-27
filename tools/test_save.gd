extends Node
## The save file against what happens to files: cut short, emptied, gone, on top of a broken one, from an older game.
##   ./godot --headless --path . res://tools/test_save.tscn -- play

const TMP := "user://save_test_scratch.json"
var fails := 0


func check(what: String, ok: bool, note: String = "") -> void:
	fails += 0 if ok else 1
	print(("PASS  " if ok else "FAIL  ") + what + ("" if note == "" else "   [%s]" % note))


func put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func wipe() -> void:
	for tail: String in ["", ".bak", ".new"]:
		if FileAccess.file_exists(TMP + tail):
			DirAccess.remove_absolute(TMP + tail)


func _ready() -> void:
	var real: String = GameState.save_path
	GameState.save_path = TMP
	wipe()
	check("no file: no journey to continue", not GameState.has_save() and not GameState.load_game())
	GameState.new_game()
	GameState.sunstones = 11
	GameState.save_game()
	check("the first save is there, and nothing is left lying about", GameState.has_save() and not FileAccess.file_exists(TMP + ".new"))
	GameState.sunstones = 22
	GameState.flags["game_done"] = true
	GameState.save_game()
	GameState.new_game()
	check("the newest save is the one that loads", GameState.load_game() and GameState.sunstones == 22)
	var whole: String = FileAccess.get_file_as_string(TMP)
	for cut: int in [0, 1, whole.length() / 2, whole.length() - 1]:
		put(TMP, whole.left(cut))
		GameState.new_game()
		check("cut short after %d letters: the one before it loads" % cut, GameState.has_save() and GameState.load_game() and GameState.sunstones == 11, str(GameState.sunstones))
	GameState.sunstones = 33
	GameState.save_game()
	put(TMP, "")
	GameState.new_game()
	check("saving over a broken file does not throw the good one away", GameState.load_game() and GameState.sunstones == 11, str(GameState.sunstones))
	DirAccess.remove_absolute(TMP)
	check("the newest gone altogether: the one before it", GameState.has_save() and GameState.load_game())
	put(TMP, "[1, 2, 3]")
	DirAccess.remove_absolute(TMP + ".bak")
	check("something that is no save at all: no journey, and no harm", not GameState.has_save() and not GameState.load_game() and not GameState.saved_flag("game_done"))
	wipe()
	put(TMP, "{\"sunstones\": 5, \"area\": \"field\"}")
	check("a save from a much older game loads with what it has", GameState.load_game() and GameState.sunstones == 5 and GameState.max_hearts == 3 and GameState.area == "field")
	wipe()
	GameState.save_path = ""
	GameState.save_game()
	check("behind the title nothing is written", not GameState.has_save() and not FileAccess.file_exists(".new"))
	GameState.save_path = real
	print("RESULT: %s" % ("ALL PASS" if fails == 0 else "%d failed" % fails))
	get_tree().quit(0 if fails == 0 else 1)
