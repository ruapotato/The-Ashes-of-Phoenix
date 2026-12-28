extends SceneTree
## The words on the screen fit where they are drawn: every page of the text box (tools/voice/lines.json, with the button
## names of the keyboard and of each kind of pad filled in), every tip and every goal.
##
##   ./godot --headless --fixed-fps 60 -s tools/test_text.gd -- play [list]        (list: print every page that fails)
##
## The sizes are the ones scripts/ui/hud.gd draws with (_draw: the message box; _draw_tip; _draw_goal). If those change,
## change them here.

const BOX_W := 840.0
const TEXT_W := 784.0             # box.size.x - 56
const TEXT_TOP := 44.0            # the first baseline, from the top of the box
const SIZE := 22
const SCREEN_H := 720.0
const SCREEN_W := 1280.0

var fails := 0


func check(name: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


## The text with the names of one kind of device in it. kind: "keys", "xbox", "ps", "nintendo".
func _named(gs: Node, t: String, kind: String) -> String:
	if not t.contains("{"):
		return t
	for a: String in gs.KEY_LABELS:
		var l: String = str(gs.KEY_LABELS[a])
		if kind != "keys":
			l = str(gs.PAD_LABELS.get(a, a))
			l = str((gs.PAD_STYLES.get(kind, {}) as Dictionary).get(l, l))
		t = t.replace("{" + a + "}", l)
	return t


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	var font: Font = ThemeDB.fallback_font
	var list: bool = OS.get_cmdline_user_args().has("list")
	var lines: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tools/voice/lines.json"))
	var over: Array[String] = []
	var tall: Array[String] = []
	var unnamed: Array[String] = []
	var worst := -9999.0
	for l: Dictionary in lines:
		for kind: String in ["keys", "xbox", "ps", "nintendo"]:
			var msg: String = _named(gs, str(l["text"]), kind)
			if msg.contains("{") and msg.contains("}") and not unnamed.has(str(l["text"])):
				unnamed.append(str(l["text"]))
			# (as hud.gd reckons the height of the box)
			var n: int = msg.count("\n") + 1 + int(msg.length() / 70.0)
			var bh: float = maxf(150.0, 70.0 + n * 30.0)
			var th: float = font.get_multiline_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, SIZE).y
			var bottom: float = TEXT_TOP - font.get_ascent(SIZE) + th
			# the last line may run beside "[E] continue", not through it: that label begins 200 from the right edge
			var last: String = msg.get_slice("\n", msg.get_slice_count("\n") - 1)
			var room: float = bh - 34.0 if font.get_string_size(last, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x > BOX_W - 200.0 - 28.0 - 12.0 else bh - 8.0
			worst = maxf(worst, bottom - room)
			if bottom > room + 0.5:
				if not over.has(str(l["text"])):
					over.append(str(l["text"]))
					if list:
						print("   runs out of the box by %d px (%s): %s" % [int(bottom - room), kind, str(l["text"]).left(90).replace("\n", " / ")])
			if bh + 50.0 > SCREEN_H - 8.0 and not tall.has(str(l["text"])):
				tall.append(str(l["text"]))
				if list:
					print("   box taller than the screen: %s" % str(l["text"]).left(90).replace("\n", " / "))
	check("every page stays inside the text box", over.is_empty(), "%d of %d pages run out; closest to the edge: %d px to spare" % [over.size(), lines.size(), int(-worst)])
	check("no text box is taller than the screen", tall.is_empty(), "%d" % tall.size())
	check("every {button} in a page has a name", unnamed.is_empty(), "; ".join(unnamed).left(200))
	# tips: one line, from x = 28 + 46
	var hud_script: GDScript = load("res://scripts/ui/hud.gd")
	var consts: Dictionary = hud_script.get_script_constant_map()
	var tips: Array[String] = []
	for row: Array in consts["TIPS"]:
		tips.append(str(row[1]))
	for k: String in consts["ITEM_TIPS"]:
		tips.append(str((consts["ITEM_TIPS"][k] as Array)[0]))
	var wide: Array[String] = []
	for t: String in tips:
		for kind: String in ["keys", "xbox", "ps", "nintendo"]:
			var s: String = _named(gs, t, kind)
			if 28.0 + 64.0 + font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > SCREEN_W - 28.0 and not wide.has(t):
				wide.append(t)
				if list:
					print("   tip too wide (%s): %s" % [kind, s])
	check("every tip fits across the screen", wide.is_empty(), "%d of %d" % [wide.size(), tips.size()])
	# toasts: one line of 30, centred, with 40 of plate each side. Those written out in the source are measured.
	var rx := RegEx.create_from_string("toast\\(\"((?:[^\"\\\\]|\\\\.)*)\"")
	var long: Array[String] = []
	var count := 0
	for dir: String in ["res://scripts", "res://scripts/world", "res://scripts/player", "res://scripts/ui"]:
		for f: String in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			for m: RegExMatch in rx.search_all(FileAccess.get_file_as_string(dir + "/" + f)):
				count += 1
				for kind: String in ["keys", "xbox"]:
					var s: String = _named(gs, m.get_string(1).c_unescape(), kind)
					if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 80.0 > SCREEN_W - 16.0 and not long.has(s):
						long.append(s)
						if list:
							print("   toast too wide: %s" % s)
	check("every toast fits across the screen", long.is_empty() and count > 20, "%d of %d" % [long.size(), count])
	print("ALL PASSED: 0 failed" if fails == 0 else "FAILED: %d" % fails)
	quit(1 if fails > 0 else 0)
