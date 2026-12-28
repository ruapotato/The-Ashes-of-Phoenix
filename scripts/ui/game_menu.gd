class_name GameMenu
extends Control
## The title screen and the pause menu, with their Options and Controls pages. Drawn entirely in code,
## and worked by keyboard (arrows / WASD, Enter, Esc), mouse (hover, click, drag the sliders) or
## controller (D-pad / left stick, A, B).

signal resumed                ## pause menu: back to the game
signal map_requested          ## pause menu: open the map and errands
signal title_requested        ## pause menu: quit to the title screen
signal continue_chosen        ## title: load the save
signal chapter_chosen(n: int)    ## title: begin at Chapters.LIST[n] (-1: go on from where the last chapter was left)
signal new_game_chosen        ## title: start over (already confirmed if a save exists)

enum Mode { TITLE, PAUSE }

const INK := Color(0.30, 0.18, 0.10)
const PAPER := Color(0.87, 0.77, 0.57)
const GOLD := Color(1.0, 0.72, 0.2)
const EMBER := Color(0.92, 0.40, 0.10)
const CREAM := Color(1.0, 0.93, 0.7)
const DARK := Color(0.10, 0.05, 0.06)

## What the Controls page lists: [action, what it does, item needed before it is shown ("" = always)].
const CONTROL_ROWS := [
	["move", "Move", ""], ["cam", "Look around", ""], ["jump", "Jump", ""], ["interact", "Use / talk", ""],
	["hint", "Talk to Flick", ""], ["attack", "Sword", "emberblade"],
	["block", "Shield", "wingshield"], ["jump", "Glide: hold in the air", "phoenix_plume"],
	["flare", "Wand: tap = bolt, hold = burst", "wand"], ["ash", "Ash form", "ashform"],
	["egg", "Egg: put down, burn (hold: call back)", "egg"],
	["rekindle", "Rekindle: repair one broken thing", "rekindle"],
	["jump", "Updraft: tap again while gliding", "updraft"],
	["breath", "Second Breath: heal (hold: raise)", "breath"],
	["drink", "Drink from your flask", "flask"],
	["whistle", "Whistle for your mount", "pinch"], ["map", "Map and errands", ""], ["pause", "Pause", ""],
	["mute_music", "Music on / off", ""],
]

var mode: Mode = Mode.PAUSE
var page := "root"
var sel := 0
var has_save := false
var finished_once := false            # the save has seen the ending: a small flame stands by Continue
var unbuilt: Array[String] = []      # areas that do not exist yet: chapters starting there are not offered
## Black over everything, 0..1 (the title fades through it).
var fade := 0.0:
	set(v):
		fade = v
		queue_redraw()

var _items: Array[Dictionary] = []
var _rects: Array[Rect2] = []
var _t := 0.0
var _note := ""              # a short word of feedback next to an item ("Saved")
var _note_t := 0.0
var _root_sel := 0
var _pending: Callable = Callable()
var _pending_frame := 0
var _pending_t := 0.0
var _stick := Vector2i.ZERO
var _stick_t := 0.0
var _drag := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	GameState.text_changed.connect(queue_redraw)


## Shows the menu at its first page.
func open(m: Mode) -> void:
	mode = m
	page = "root"
	sel = 0
	_root_sel = 0
	_note = ""
	_pending = Callable()
	_drag = -1
	# whatever is held as the menu opens must be let go before it counts
	_stick = _stick_now()
	_stick_t = 0.6
	_build()
	visible = true
	queue_redraw()


func close() -> void:
	visible = false
	_pending = Callable()


func busy() -> bool:
	return _pending.is_valid()


func item_ids() -> Array[String]:
	var out: Array[String] = []
	for it: Dictionary in _items:
		out.append(str(it["id"]))
	return out


func selected_id() -> String:
	return str(_items[sel]["id"]) if sel >= 0 and sel < _items.size() else ""


# ---------------------------------------------------------------- pages

func _btn(id: String, label: String) -> Dictionary:
	return {"id": id, "label": label, "kind": "button"}


func _build() -> void:
	_items.clear()
	match page:
		"root":
			if mode == Mode.TITLE:
				if has_save:
					_items.append(_btn("continue", "Continue"))
				_items.append(_btn("new", "New Game"))
				_items.append(_btn("chapters", "Chapters"))
				_items.append(_btn("options", "Options"))
				_items.append(_btn("controls", "Controls"))
				_items.append(_btn("quit", "Quit"))
			else:
				_items.append(_btn("resume", "Resume"))
				_items.append(_btn("map", "Map & errands"))
				_items.append(_btn("controls", "Controls"))
				_items.append(_btn("options", "Options"))
				if Rematch.on():
					_items.append(_btn("leave_memory", "Stop this fight and go back"))
				else:
					_items.append(_btn("save", "Save"))
				_items.append(_btn("title", "Quit to title"))
				_items.append(_btn("quit", "Quit game"))
		"options":
			_items.append({"id": "fullscreen", "label": "Fullscreen", "kind": "toggle"})
			_items.append({"id": "music", "label": "Music volume", "kind": "slider", "min": 0.0, "max": 1.0, "step": 0.1})
			_items.append({"id": "sound", "label": "Sound volume", "kind": "slider", "min": 0.0, "max": 1.0, "step": 0.1})
			_items.append({"id": "voices", "label": "Voices", "kind": "toggle"})
			_items.append({"id": "voice", "label": "Voice volume", "kind": "slider", "min": 0.0, "max": 1.0, "step": 0.1})
			_items.append({"id": "cam_sens", "label": "Camera sensitivity", "kind": "slider", "min": 0.3, "max": 2.0, "step": 0.1})
			_items.append({"id": "invert_y", "label": "Invert camera Y", "kind": "toggle"})
			_items.append({"id": "graphics", "label": "Graphics", "kind": "choice", "names": Settings.GRAPHICS_NAMES})
			_items.append({"id": "minimap", "label": "Small map on screen", "kind": "toggle"})
			_items.append(_btn("back", "Back"))
		"chapters":
			if FileAccess.file_exists(Chapters.SAVE):
				_items.append(_btn("chapter_-1", "Go on from where you left the last one"))
			for i in Chapters.LIST.size():
				if Chapters.offered(i, unbuilt):
					_items.append(_btn("chapter_%d" % i, str(Chapters.LIST[i][0])))
			_items.append(_btn("back", "Back"))
		"controls":
			_items.append(_btn("back", "Back"))
		"confirm_new":
			_items.append(_btn("back", "Keep my old game"))
			_items.append(_btn("yes_new", "Delete it and start again"))
	sel = clampi(sel, 0, _items.size() - 1)
	_layout()


func _goto(p: String) -> void:
	if page == "root":
		_root_sel = sel
	page = p
	sel = _root_sel if p == "root" else 0
	_note = ""
	_drag = -1
	_build()
	queue_redraw()


## The parchment sheet a page is written on (the title's first page has none).
func _sheet() -> Rect2:
	var sz := Vector2(440, 520)
	match page:
		"options":
			sz = Vector2(680, minf(size.y - 84.0, 166.0 + _items.size() * 54.0))      # (the foot of the screen is the key line's)
		"controls":
			sz = Vector2(880, minf(size.y - 70.0, 640.0))
		"chapters":
			sz = Vector2(640, minf(size.y - 60.0, 640.0))
		"confirm_new":
			sz = Vector2(580, 320)
	return Rect2((size - sz) * 0.5 + Vector2(0, -6), sz)


func _layout() -> void:
	_rects.clear()
	if page == "root" and mode == Mode.TITLE:
		var y: float = size.y * 0.56
		for i in _items.size():
			_rects.append(Rect2(size.x * 0.5 - 170.0, y + i * 46.0, 340.0, 42.0))
		return
	var sh: Rect2 = _sheet()
	match page:
		"controls":
			_rects.append(Rect2(sh.position.x + sh.size.x * 0.5 - 110.0, sh.end.y - 62.0, 220.0, 40.0))
		"confirm_new":
			for i in _items.size():
				_rects.append(Rect2(sh.position.x + 70.0, sh.position.y + 168.0 + i * 52.0, sh.size.x - 140.0, 44.0))
		"chapters":
			var step: float = minf(44.0, (sh.size.y - 150.0) / _items.size())
			for i in _items.size():
				_rects.append(Rect2(sh.position.x + 50.0, sh.position.y + 96.0 + i * step, sh.size.x - 100.0, step - 4.0))
		"options":
			var row: float = minf(54.0, (sh.size.y - 150.0) / _items.size())      # (however many there come to be)
			for i in _items.size():
				_rects.append(Rect2(sh.position.x + 44.0, sh.position.y + 96.0 + i * row + (6.0 if i == _items.size() - 1 else 0.0), sh.size.x - 88.0, row - 5.0))
		_:
			for i in _items.size():
				_rects.append(Rect2(sh.position.x + 56.0, sh.position.y + 108.0 + i * 52.0, sh.size.x - 112.0, 44.0))


# ---------------------------------------------------------------- input

func _stick_now() -> Vector2i:
	var dev: int = GameState.pad_device
	var x: float = Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
	var y: float = Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
	if absf(y) > 0.55 and absf(y) >= absf(x):
		return Vector2i(0, 1 if y > 0.0 else -1)
	if absf(x) > 0.55:
		return Vector2i(1 if x > 0.0 else -1, 0)
	return Vector2i.ZERO


func _nudge(d: Vector2i) -> void:
	if d.y != 0:
		_move(d.y)
	elif d.x != 0:
		_adjust(d.x)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _note_t > 0.0:
		_note_t -= delta
		if _note_t <= 0.0:
			_note = ""
	if _pending.is_valid():
		# a choice that hands the buttons back to the game waits until they are let go,
		# so the press that picked "Resume" is not also a jump
		_pending_t += delta
		var dev: int = GameState.pad_device
		var held: bool = Input.is_joy_button_pressed(dev, JOY_BUTTON_A) or Input.is_joy_button_pressed(dev, JOY_BUTTON_B) \
			or Input.is_joy_button_pressed(dev, JOY_BUTTON_START) or Input.is_physical_key_pressed(KEY_ENTER) \
			or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_E) \
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if (not held and Engine.get_physics_frames() > _pending_frame + 1) or _pending_t > 0.6:
			var cb: Callable = _pending
			_pending = Callable()
			cb.call()
		queue_redraw()
		return
	var s: Vector2i = _stick_now()
	if s != _stick:
		_stick = s
		_stick_t = 0.38
		_nudge(s)
	elif s != Vector2i.ZERO:
		_stick_t -= delta
		if _stick_t <= 0.0:
			_stick_t = 0.13
			_nudge(s)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# everything stops here: nothing behind a menu may react
	get_viewport().set_input_as_handled()
	if _pending.is_valid() or fade > 0.5:
		return
	if event is InputEventMouseMotion:
		var mp: Vector2 = (event as InputEventMouseMotion).position
		if _drag >= 0:
			_slide_to(_drag, mp.x)
			return
		for i in _rects.size():
			if _rects[i].has_point(mp) and i != sel:
				sel = i
				queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if not mb.pressed:
			_drag = -1
			return
		for i in _rects.size():
			if _rects[i].has_point(mb.position):
				sel = i
				if str(_items[i]["kind"]) == "slider":
					_drag = i
					_slide_to(i, mb.position.x)
				else:
					_activate()
				queue_redraw()
				return
	elif event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.alt_pressed:
			return
		match k.physical_keycode:
			KEY_UP, KEY_W:
				_move(-1)
			KEY_DOWN, KEY_S:
				_move(1)
			KEY_LEFT, KEY_A:
				_adjust(-1)
			KEY_RIGHT, KEY_D:
				_adjust(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				if not k.echo:
					_activate()
			KEY_ESCAPE, KEY_BACKSPACE:
				if not k.echo:
					_back()
	elif event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if not jb.pressed:
			return
		match jb.button_index:
			JOY_BUTTON_DPAD_UP:
				_move(-1)
			JOY_BUTTON_DPAD_DOWN:
				_move(1)
			JOY_BUTTON_DPAD_LEFT:
				_adjust(-1)
			JOY_BUTTON_DPAD_RIGHT:
				_adjust(1)
			JOY_BUTTON_A:
				_activate()
			JOY_BUTTON_B:
				_back()
			JOY_BUTTON_START:
				if mode == Mode.PAUSE:
					_later(func() -> void: resumed.emit())
				else:
					_activate()


func _blip(sound: String = "pop", db: float = -20.0) -> void:
	GameState.sfx("play", [sound, db])


func _move(d: int) -> void:
	if _items.size() < 2:
		return
	sel = posmod(sel + d, _items.size())
	_blip()
	queue_redraw()


func _adjust(d: int) -> void:
	var it: Dictionary = _items[sel]
	match str(it["kind"]):
		"toggle":
			Settings.set_value(str(it["id"]), not bool(Settings.get_value(str(it["id"]))))
			_blip("pickup", -16.0)
		"choice":
			var count: int = (it["names"] as Array).size()
			Settings.set_value(str(it["id"]), posmod(int(Settings.get_value(str(it["id"]))) + d, count))
			_blip("pickup", -16.0)
		"slider":
			var step: float = float(it["step"])
			var v: float = float(Settings.get_value(str(it["id"]))) + d * step
			_set_slider(it, v)
	queue_redraw()


func _set_slider(it: Dictionary, v: float) -> void:
	var step: float = float(it["step"])
	v = clampf(snappedf(v, step), float(it["min"]), float(it["max"]))
	if is_equal_approx(v, float(Settings.get_value(str(it["id"])))):
		return
	Settings.set_value(str(it["id"]), v)
	_blip("pickup" if str(it["id"]) == "sound" else "pop", -12.0 if str(it["id"]) == "sound" else -20.0)
	queue_redraw()


## The slider's track inside its row.
func _track(i: int) -> Rect2:
	var r: Rect2 = _rects[i]
	return Rect2(r.position.x + r.size.x * 0.52, r.position.y + r.size.y * 0.5 - 4.0, r.size.x * 0.34, 8.0)


func _slide_to(i: int, x: float) -> void:
	var it: Dictionary = _items[i]
	var tr: Rect2 = _track(i)
	var f: float = clampf((x - tr.position.x) / tr.size.x, 0.0, 1.0)
	_set_slider(it, lerpf(float(it["min"]), float(it["max"]), f))


## Runs something once the buttons that chose it have been released.
func _later(cb: Callable) -> void:
	_pending = cb
	_pending_frame = Engine.get_physics_frames()
	_pending_t = 0.0


func _back() -> void:
	if page != "root":
		_blip()
		_goto("root")
	elif mode == Mode.PAUSE:
		_later(func() -> void: resumed.emit())


func _activate() -> void:
	var it: Dictionary = _items[sel]
	var id: String = str(it["id"])
	if str(it["kind"]) in ["toggle", "choice"]:
		_adjust(1)
		return
	if str(it["kind"]) == "slider":
		return
	_blip("pickup", -16.0)
	match id:
		"resume":
			_later(func() -> void: resumed.emit())
		"map":
			map_requested.emit()
		"options", "controls", "chapters":
			_goto(id)
		"leave_memory":
			_later(func() -> void:
				resumed.emit()
				Rematch.give_up())
		"save":
			GameState.save_game()
			_note = "Saved"
			_note_t = 2.5
		"title":
			GameState.save_game()
			_later(func() -> void: title_requested.emit())
		"quit":
			if mode == Mode.PAUSE:
				GameState.save_game()
			get_tree().quit()
		"continue":
			_later(func() -> void: continue_chosen.emit())
		"new":
			if has_save:
				_goto("confirm_new")
			else:
				_later(func() -> void: new_game_chosen.emit())
		_ when id.begins_with("chapter_"):
			_later(func() -> void: chapter_chosen.emit(int(id.trim_prefix("chapter_"))))
		"yes_new":
			_later(func() -> void: new_game_chosen.emit())
		"back":
			_goto("root")
	queue_redraw()


# ---------------------------------------------------------------- drawing

func _pad(label: String) -> String:
	return str((GameState.PAD_STYLES.get(GameState.pad_style(), {}) as Dictionary).get(label, label))


## A teardrop flame, point up, standing s high on either side of c.
func _flame(c: Vector2, s: float, outer: Color, inner: Color) -> void:
	var fl := PackedVector2Array()
	var fi := PackedVector2Array()
	for i in 24:
		var a: float = TAU * (i + 0.5) / 24.0
		var v := Vector2(sin(a) * pow(sin(a * 0.5), 1.5) * s * 0.85, -cos(a) * s)
		fl.append(c + v)
		fi.append(c + Vector2(0, s * 0.30) + v * 0.58)
	draw_colored_polygon(fl, outer)
	draw_colored_polygon(fi, inner)


func _centered(font: Font, c: Vector2, text: String, fs: int, col: Color, outline: int = 0, ocol: Color = DARK) -> void:
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := Vector2(c.x - tw * 0.5, c.y)
	if outline > 0:
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, ocol)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Capitals set wide apart, centred on c.
func _spaced(font: Font, c: Vector2, text: String, fs: int, gap: float, col: Color, outline: int, ocol: Color) -> void:
	var total := 0.0
	var widths: Array[float] = []
	for i in text.length():
		var cw: float = font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		widths.append(cw)
		total += cw + (gap if i < text.length() - 1 else 0.0)
	for pass_ in 2:
		var x: float = c.x - total * 0.5
		for i in text.length():
			if pass_ == 0 and outline > 0:
				draw_string_outline(font, Vector2(x, c.y), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, ocol)
			elif pass_ == 1:
				draw_string(font, Vector2(x, c.y), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
			x += widths[i] + gap


## A torn-edged, blotched sheet of parchment (the same paper as the map).
func _parchment(sheet: Rect2) -> void:
	draw_rect(Rect2(sheet.position + Vector2(8, 10), sheet.size), Color(0, 0, 0, 0.35))
	var edge := PackedVector2Array()
	var per: int = 24
	for i in per:
		edge.append(sheet.position + Vector2(sheet.size.x * i / per, sin(i * 2.7) * 3.0 + sin(i * 0.9) * 2.0))
	for i in per:
		edge.append(sheet.position + Vector2(sheet.size.x + sin(i * 3.1) * 3.0, sheet.size.y * i / per))
	for i in per:
		edge.append(sheet.position + Vector2(sheet.size.x * (1.0 - float(i) / per), sheet.size.y + sin(i * 2.2) * 3.0 + cos(i * 0.7) * 2.0))
	for i in per:
		edge.append(sheet.position + Vector2(sin(i * 2.9) * 3.0, sheet.size.y * (1.0 - float(i) / per)))
	draw_colored_polygon(edge, PAPER)
	for i in 14:
		var bp := sheet.position + Vector2(fposmod(i * 197.3, sheet.size.x - 80.0) + 40.0, fposmod(i * 131.7, sheet.size.y - 80.0) + 40.0)
		draw_circle(bp, 24.0 + fposmod(i * 17.0, 30.0), Color(0.62, 0.48, 0.28, 0.07))
	var loop := edge.duplicate()
	loop.append(edge[0])
	draw_polyline(loop, Color(0.45, 0.30, 0.15), 3.0, true)
	# a thin inked border inside the edge
	draw_rect(sheet.grow(-14.0), Color(INK, 0.35), false, 1.0)


func _heading(sheet: Rect2, text: String) -> void:
	var font: Font = ThemeDB.fallback_font
	var c := Vector2(sheet.position.x + sheet.size.x * 0.5, sheet.position.y + 62.0)
	_spaced(font, c, text, 28, 5.0, INK, 0, INK)
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 5.0 * text.length()
	var y: float = c.y + 16.0
	draw_line(Vector2(c.x - tw * 0.5 - 30.0, y), Vector2(c.x - 14.0, y), Color(INK, 0.7), 1.5, true)
	draw_line(Vector2(c.x + 14.0, y), Vector2(c.x + tw * 0.5 + 30.0, y), Color(INK, 0.7), 1.5, true)
	draw_colored_polygon(PackedVector2Array([Vector2(c.x, y - 6.0), Vector2(c.x + 6.0, y), Vector2(c.x, y + 6.0), Vector2(c.x - 6.0, y)]), EMBER)


## One row on parchment. The chosen row is an inked band with a small flame at its head.
func _row(i: int) -> void:
	var font: Font = ThemeDB.fallback_font
	var it: Dictionary = _items[i]
	var r: Rect2 = _rects[i]
	var on: bool = i == sel
	var kind: String = str(it["kind"])
	var col: Color = CREAM if on else INK
	if on:
		var band := PackedVector2Array([r.position + Vector2(6, 0), r.position + Vector2(r.size.x - 6, 0), r.position + Vector2(r.size.x, r.size.y * 0.5), r.position + Vector2(r.size.x - 6, r.size.y), r.position + Vector2(6, r.size.y), r.position + Vector2(0, r.size.y * 0.5)])
		draw_colored_polygon(band, Color(0.24, 0.12, 0.07))
		draw_line(r.position + Vector2(10, r.size.y - 3), r.position + Vector2(r.size.x - 10, r.size.y - 3), Color(GOLD, 0.9), 1.5)
		_flame(r.position + Vector2(26, r.size.y * 0.5 + 1.0 + sin(_t * 7.0) * 0.8), 11.0 + sin(_t * 9.0) * 0.8, Color(0.75, 0.2, 0.05), GOLD)
	var base_y: float = r.position.y + r.size.y * 0.5 + 8.0
	if kind == "button":
		var centre: bool = page != "options"
		var label: String = str(it["label"])
		if centre:
			_centered(font, Vector2(r.position.x + r.size.x * 0.5, base_y), label, 22, col)
			if finished_once and str(it["id"]) == "continue":
				_flame(Vector2(r.end.x - 26.0, r.position.y + r.size.y * 0.5 + 1.0), 9.0, Color(0.75, 0.2, 0.05), GOLD)
		else:
			draw_string(font, Vector2(r.position.x + 48.0, base_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
		if _note != "" and str(it["id"]) == "save":
			draw_string(font, Vector2(r.end.x - 74.0, base_y - 1.0), _note, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD if on else EMBER)
		return
	draw_string(font, Vector2(r.position.x + 48.0, base_y), str(it["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, col)
	var v: Variant = Settings.get_value(str(it["id"]))
	if kind == "toggle":
		var box := Rect2(r.position.x + r.size.x * 0.52, r.position.y + r.size.y * 0.5 - 12.0, 24.0, 24.0)
		draw_rect(box, col, false, 2.0)
		if bool(v):
			draw_polyline(PackedVector2Array([box.position + Vector2(4, 12), box.position + Vector2(10, 19), box.position + Vector2(25, -3)]), GOLD if on else EMBER, 3.5, true)
		draw_string(font, Vector2(box.end.x + 16.0, base_y), "On" if bool(v) else "Off", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col)
	elif kind == "choice":
		var names: Array = it["names"]
		var x: float = r.position.x + r.size.x * 0.52
		for k in names.size():
			var picked: bool = k == int(v)
			var word: String = str(names[k])
			var ww: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			draw_string(font, Vector2(x, base_y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col if picked else Color(col, 0.42))
			if picked:
				draw_line(Vector2(x, base_y + 6.0), Vector2(x + ww, base_y + 6.0), GOLD if on else EMBER, 2.5)
			x += ww + 26.0
	else:
		var tr: Rect2 = _track(i)
		var f: float = inverse_lerp(float(it["min"]), float(it["max"]), float(v))
		draw_rect(tr, Color(col, 0.30))
		draw_rect(Rect2(tr.position, Vector2(tr.size.x * f, tr.size.y)), GOLD if on else EMBER)
		draw_rect(tr, col, false, 1.5)
		var kc := Vector2(tr.position.x + tr.size.x * f, tr.position.y + tr.size.y * 0.5)
		draw_colored_polygon(PackedVector2Array([kc + Vector2(0, -12), kc + Vector2(9, 0), kc + Vector2(0, 12), kc + Vector2(-9, 0)]), INK if not on else Color(0.55, 0.15, 0.03))
		draw_colored_polygon(PackedVector2Array([kc + Vector2(0, -8), kc + Vector2(6, 0), kc + Vector2(0, 8), kc + Vector2(-6, 0)]), GOLD if on else EMBER)
		var txt: String = "%d%%" % int(round(float(v) * 100.0))
		draw_string(font, Vector2(tr.end.x + 20.0, base_y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, col)


## The line at the foot of the screen saying which buttons work the menu.
func _footer(back: String = "back") -> void:
	var font: Font = ThemeDB.fallback_font
	var t: String
	var slider: bool = sel < _items.size() and str(_items[sel]["kind"]) != "button"
	if GameState.pad_active:
		t = "D-pad / left stick: choose     %s: select     %s: %s" % [_pad("A"), _pad("B"), back]
		if slider:
			t = "D-pad / left stick: choose, left and right to change     %s: back" % _pad("B")
	else:
		t = "Arrows / W S: choose     Enter: select     Esc: %s     (or the mouse)" % back
		if slider:
			t = "Arrows / W S: choose     left and right: change     Esc: back     (or the mouse)"
	if back == "":
		t = t.replace("     %s: " % _pad("B"), "").replace("     Esc: ", "")
	_centered(font, Vector2(size.x * 0.5, size.y - 22.0), t, 15, Color(CREAM, 0.85), 5, Color(DARK, 0.9))


func _draw_title_root() -> void:
	var font: Font = ThemeDB.fallback_font
	var w: float = size.x
	var h: float = size.y
	# the picture behind is dimmed at the top and the foot, so the words read
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.5), Vector2(0, h * 0.5)]), PackedColorArray([Color(0.08, 0.02, 0.03, 0.78), Color(0.08, 0.02, 0.03, 0.78), Color(0.08, 0.02, 0.03, 0.0), Color(0.08, 0.02, 0.03, 0.0)]))
	draw_polygon(PackedVector2Array([Vector2(0, h * 0.42), Vector2(w, h * 0.42), Vector2(w, h), Vector2(0, h)]), PackedColorArray([Color(0.06, 0.02, 0.03, 0.0), Color(0.06, 0.02, 0.03, 0.0), Color(0.06, 0.02, 0.03, 0.86), Color(0.06, 0.02, 0.03, 0.86)]))
	# sparks drifting up
	for i in 34:
		var ph: float = fposmod(_t * (0.035 + fposmod(i * 0.37, 0.05)) + i * 0.173, 1.0)
		var sx: float = fposmod(i * 0.618, 1.0) * w + sin(_t * 0.7 + i * 1.9) * 26.0
		var sy: float = h * (1.05 - ph * 1.1)
		var a: float = sin(ph * PI) * 0.75
		draw_circle(Vector2(sx, sy), 1.6 + fposmod(i * 1.3, 2.0), Color(1.0, 0.55 + fposmod(i * 0.11, 0.3), 0.15, a))
	var cx: float = w * 0.5
	var ty: float = h * 0.30
	# the emblem: a small fire with wings
	var ec := Vector2(cx, ty - 138.0)
	var flick: float = sin(_t * 5.0) * 1.5
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var a: float = deg_to_rad(8.0 + k * 17.0)
			var ln: float = 78.0 - k * 9.0
			var root := ec + Vector2(side * 8.0, 12.0 - k * 3.0)
			var tip := root + Vector2(cos(a) * side, -sin(a)) * ln
			var belly := root + Vector2(cos(a - 0.5) * side, -sin(a - 0.5)) * ln * 0.55
			var back := root + Vector2(cos(a + 0.28) * side, -sin(a + 0.28)) * ln * 0.5
			draw_colored_polygon(PackedVector2Array([root, belly, tip, back]), Color(0.45, 0.07, 0.02))
			draw_colored_polygon(PackedVector2Array([root.lerp(tip, 0.12), belly.lerp(tip, 0.18), tip.lerp(root, 0.10), back.lerp(tip, 0.18)]), Color(1.0, 0.50 + k * 0.07, 0.12))
	_flame(ec + Vector2(0, -6), 34.0 + flick, Color(0.45, 0.07, 0.02), Color(1.0, 0.62, 0.14))
	_flame(ec + Vector2(0, 2), 17.0 + flick * 0.5, Color(1.0, 0.80, 0.30), Color(1.0, 0.95, 0.70))
	# the name
	_spaced(font, Vector2(cx, ty - 62.0), "THE ASHES OF", 30, 14.0, CREAM, 8, Color(0.16, 0.05, 0.03))
	_spaced(font, Vector2(cx, ty + 44.0), "PHOENIX", 112, 10.0, Color(0.50, 0.10, 0.02, 0.55), 26, Color(0.50, 0.10, 0.02, 0.30))
	_spaced(font, Vector2(cx, ty + 44.0), "PHOENIX", 112, 10.0, GOLD, 12, Color(0.20, 0.05, 0.02))
	_spaced(font, Vector2(cx, ty + 41.0), "PHOENIX", 112, 10.0, Color(1.0, 0.86, 0.42, 0.55), 0, DARK)
	var ry: float = ty + 72.0
	draw_line(Vector2(cx - 250.0, ry), Vector2(cx - 16.0, ry), Color(GOLD, 0.8), 2.0, true)
	draw_line(Vector2(cx + 16.0, ry), Vector2(cx + 250.0, ry), Color(GOLD, 0.8), 2.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(cx, ry - 7.0), Vector2(cx + 7.0, ry), Vector2(cx, ry + 7.0), Vector2(cx - 7.0, ry)]), GOLD)
	# the list
	for i in _items.size():
		var r: Rect2 = _rects[i]
		var on: bool = i == sel
		var c := Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5 + 9.0)
		var label: String = str(_items[i]["label"])
		if on:
			var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
			draw_rect(Rect2(c.x - 170.0, r.position.y, 340.0, r.size.y), Color(0.10, 0.04, 0.04, 0.55))
			draw_line(Vector2(c.x - 170.0, r.end.y), Vector2(c.x + 170.0, r.end.y), Color(GOLD, 0.9), 2.0)
			_centered(font, c, label, 28, Color(1.0, 0.95, 0.80), 8, Color(0.20, 0.06, 0.02))
			for side: float in [-1.0, 1.0]:
				_flame(Vector2(c.x + side * (tw * 0.5 + 30.0), c.y - 9.0 + sin(_t * 7.0 + side) * 0.8), 12.0 + sin(_t * 9.0 + side) * 0.8, Color(0.75, 0.2, 0.05), GOLD)
		else:
			_centered(font, c, label, 24, Color(CREAM, 0.82), 6, Color(0.14, 0.05, 0.03, 0.9))
	_footer("")


func _draw_controls(sheet: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font
	_heading(sheet, "CONTROLS")
	var x0: float = sheet.position.x + 54.0
	var x1: float = sheet.position.x + sheet.size.x * 0.41
	var x2: float = sheet.position.x + sheet.size.x * 0.71
	var y: float = sheet.position.y + 116.0
	var pad: bool = GameState.pad_active
	var style: String = GameState.pad_style()
	var pad_name: String = {"ps": "PlayStation controller", "nintendo": "Nintendo controller"}.get(style, "Controller") if pad else "Controller"
	# the column for what is in her hands is the bright one
	var kcol: Color = INK if not pad else Color(INK, 0.55)
	var pcol: Color = INK if pad else Color(INK, 0.55)
	var hi := Rect2((x2 if pad else x1) - 16.0, y - 26.0, (sheet.end.x - 40.0 - x2 + 16.0) if pad else (x2 - x1 - 8.0), 0.0)
	var rows: Array = []
	for row: Array in CONTROL_ROWS:
		var need: String = str(row[2])
		if not GameState.KEY_LABELS.has(row[0]) or not GameState.PAD_LABELS.has(row[0]):
			continue
		if need == "pinch":
			if not GameState.flag("earwig"):
				continue
		elif need != "" and not GameState.has_item(need):
			continue
		rows.append(row)
	var rh: float = clampf((sheet.end.y - 84.0 - y - 30.0) / maxf(1.0, rows.size()), 22.0, 34.0)
	hi.size.y = 46.0 + rows.size() * rh
	draw_rect(hi, Color(1.0, 0.72, 0.2, 0.20))
	draw_rect(hi, Color(EMBER, 0.6), false, 1.5)
	draw_string(font, Vector2(x1, y), "Keyboard and mouse", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, kcol)
	draw_string(font, Vector2(x2, y), pad_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, pcol)
	_flame(Vector2((x2 if pad else x1) + font.get_string_size(pad_name if pad else "Keyboard and mouse", HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 16.0, y - 6.0), 9.0, Color(0.75, 0.2, 0.05), GOLD)
	y += 12.0
	draw_line(Vector2(x0, y), Vector2(sheet.end.x - 54.0, y), Color(INK, 0.7), 1.5)
	y += rh - 4.0
	for i in rows.size():
		var row: Array = rows[i]
		if i % 2 == 1:
			draw_rect(Rect2(x0 - 8.0, y - rh * 0.5 - 8.0, sheet.size.x - 92.0, rh), Color(INK, 0.06))
		var pl: String = str(GameState.PAD_LABELS[row[0]])
		pl = str((GameState.PAD_STYLES.get(style, {}) as Dictionary).get(pl, pl)) if pad else pl
		draw_string(font, Vector2(x0, y), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, x1 - x0 - 10.0, 17, INK)
		draw_string(font, Vector2(x1, y), str(GameState.KEY_LABELS[row[0]]), HORIZONTAL_ALIGNMENT_LEFT, x2 - x1 - 10.0, 17, kcol)
		draw_string(font, Vector2(x2, y), pl, HORIZONTAL_ALIGNMENT_LEFT, sheet.end.x - 50.0 - x2, 17, pcol)
		y += rh
	_centered(font, Vector2(sheet.position.x + sheet.size.x * 0.5, sheet.end.y - 76.0), "The game follows whichever you touched last. New moves are added here as Ember learns them.", 14, Color(INK, 0.75))
	_row(0)


func _draw() -> void:
	if not visible:
		return
	var font: Font = ThemeDB.fallback_font
	_layout()
	if page == "root" and mode == Mode.TITLE:
		_draw_title_root()
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.02, 0.03, 0.72 if mode == Mode.PAUSE else 0.80))
		var sheet: Rect2 = _sheet()
		_parchment(sheet)
		match page:
			"root":
				_heading(sheet, "PAUSED")
				for i in _items.size():
					_row(i)
				_centered(font, Vector2(sheet.position.x + sheet.size.x * 0.5, sheet.end.y - 26.0), "The game also saves by itself whenever you go through a door.", 13, Color(INK, 0.7))
				_footer("resume")
			"options":
				_heading(sheet, "OPTIONS")
				for i in _items.size():
					_row(i)
				_centered(font, Vector2(sheet.position.x + sheet.size.x * 0.5, sheet.end.y - 26.0), "F11 or Alt+Enter switches fullscreen at any time.", 13, Color(INK, 0.7))
				_footer()
			"chapters":
				_heading(sheet, "CHAPTERS")
				for i in _items.size():
					_row(i)
				_centered(font, Vector2(sheet.position.x + sheet.size.x * 0.5, sheet.end.y - 24.0), "Chapters have their own save. Your real game is not touched.", 13, Color(INK, 0.7))
				_footer()
			"controls":
				_draw_controls(sheet)
				_footer()
			"confirm_new":
				_heading(sheet, "A NEW JOURNEY")
				_centered(font, Vector2(sheet.position.x + sheet.size.x * 0.5, sheet.position.y + 118.0), "You have already started a game.", 18, INK)
				_centered(font, Vector2(sheet.position.x + sheet.size.x * 0.5, sheet.position.y + 144.0), "If you start a new one, the old one will be lost.", 18, INK)
				for i in _items.size():
					_row(i)
				_footer()
	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, fade))
