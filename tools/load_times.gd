extends Node
## How long every change of place holds the game up: the first time in a run, and coming back to it.
##   ./godot --path . --disable-vsync --audio-driver Dummy --resolution 1280x720 res://tools/load_times.tscn -- play [village gorge ...] [laps=2]
## Needs a window: without one nothing is sent to the graphics card, and that is a good part of it.

const ALL: Array[String] = ["village", "hollow", "field", "town", "nestwood", "grounds", "canyon", "pyre", "shore", "ashlands", "gorge",
	"sanctum", "shrine", "forge", "heartwood", "keep", "aerie", "understair", "thehollow", "seacave", "mine", "glasshouse",
	"home", "smithy", "house_maren", "sr_star", "sr_inn", "afterhall", "barrow"]


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	while main.area == null or bool(main.get("_busy")):
		await get_tree().process_frame
	GameState.time_scale = 0.0
	if main.has_method("_read_ahead"):
		await main.call("_read_ahead")          # (in play the scripts of every place are read behind the title)
	var laps := 2
	var want: Array[String] = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("laps="):
			laps = int(a.get_slice("=", 1))
		elif a in ALL:
			want.append(a)
	if want.is_empty():
		want = ALL
	var took: Dictionary = {}
	for lap in laps:
		for id: String in want:
			if main.area_name == id:
				await main.goto("home" if id != "home" else "smithy", true)
			await get_tree().process_frame
			var t0: int = Time.get_ticks_usec()
			await main.goto(id, true)
			RenderingServer.force_sync()
			var t1: int = Time.get_ticks_usec()
			await get_tree().process_frame
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
			took.get_or_add(id, []).append([(t1 - t0) / 1000, (Time.get_ticks_usec() - t1) / 1000])
			for i in 5:
				await get_tree().process_frame
			GameState.clear_all_messages()
	for id: String in want:
		var line: String = "LOAD %-12s" % id
		for e: Array in took[id]:
			line += "  %5d ms (+%d to be drawn)" % e
		print(line)
	get_tree().quit()
