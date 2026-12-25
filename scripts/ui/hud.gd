class_name Hud
extends Control
## Hearts, sunstone counter, item icons, interaction prompt and message box - all drawn in code.

var fade: float = 0.0:
	set(v):
		fade = v
		queue_redraw()
var _pulse := 0.0
var map_open := false
var map_screen: MapScreen
var _toast_seen := 0
var _toast_t := 0.0
var _toast_shown := ""
var _clock_drawn := -1.0
var _was_captured := false

const TOAST_TIME := 3.5


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS       # the map screen pauses the game, not the HUD
	_toast_seen = GameState.toast_serial
	map_screen = MapScreen.new()
	map_screen.visible = false
	add_child(map_screen)
	GameState.changed.connect(func() -> void:
		_pulse = 1.0
		queue_redraw())
	GameState.text_changed.connect(queue_redraw)


func _process(delta: float) -> void:
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 3.0)
		queue_redraw()
	if GameState.toast_serial != _toast_seen:
		_toast_seen = GameState.toast_serial
		_toast_shown = GameState.keys_text(GameState.toast_text)
		_toast_t = TOAST_TIME
	if _toast_t > 0.0:
		_toast_t = maxf(0.0, _toast_t - delta)
		queue_redraw()
	if absf(GameState.time_of_day - _clock_drawn) > 0.05:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		toggle_map()
		get_viewport().set_input_as_handled()
	elif map_open and ((event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode == KEY_ESCAPE) or (event is InputEventJoypadButton and event.is_action_pressed("flare"))):
		toggle_map()
		get_viewport().set_input_as_handled()


## Opens or closes the map / pause screen. The game is paused while it is open.
func toggle_map() -> void:
	if not map_open and (GameState.message_text != "" or fade > 0.5):
		return
	map_open = not map_open
	map_screen.visible = map_open
	get_tree().paused = map_open
	if map_open:
		_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		map_screen.queue_redraw()
	elif _was_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_redraw()


func _exit_tree() -> void:
	if map_open:
		get_tree().paused = false


## Sun by day and moon by night, riding a little arc.
func _clock(c: Vector2) -> void:
	var t: float = GameState.time_of_day
	_clock_drawn = t
	var day: float = GameState.daylight()
	var r: float = 26.0
	var sky: Color = Color(0.06, 0.07, 0.20, 0.72).lerp(Color(0.28, 0.48, 0.80, 0.72), day)
	var dome := PackedVector2Array()
	for i in 25:
		var a: float = PI + PI * i / 24.0
		dome.append(c + Vector2(cos(a), sin(a)) * (r + 7.0))
	draw_colored_polygon(dome, Color(0.10, 0.05, 0.06, 0.75))
	var inner := PackedVector2Array()
	for i in 25:
		var a: float = PI + PI * i / 24.0
		inner.append(c + Vector2(cos(a), sin(a)) * (r + 4.0))
	draw_colored_polygon(inner, sky)
	draw_line(c + Vector2(-r - 9.0, 0), c + Vector2(r + 9.0, 0), Color(1.0, 0.72, 0.2), 2.0)
	for k in 5:
		var a: float = PI + PI * k / 4.0
		draw_line(c + Vector2(cos(a), sin(a)) * (r + 1.0), c + Vector2(cos(a), sin(a)) * (r + 4.0), Color(1.0, 0.9, 0.6, 0.6), 1.5)
	# sun: 5.5 -> 19.5 left to right; moon: 19.5 -> 5.5
	var sun_f: float = (t - 5.5) / 14.0
	if sun_f >= 0.0 and sun_f <= 1.0:
		var a: float = PI + PI * sun_f
		var p: Vector2 = c + Vector2(cos(a), sin(a)) * (r - 8.0)
		for k in 8:
			var ra: float = TAU * k / 8.0 + t
			draw_line(p + Vector2(cos(ra), sin(ra)) * 7.0, p + Vector2(cos(ra), sin(ra)) * 10.0, Color(1.0, 0.85, 0.3), 1.5)
		draw_circle(p, 6.0, Color(1.0, 0.80, 0.25))
		draw_circle(p, 4.0, Color(1.0, 0.95, 0.6))
	else:
		var mf: float = fposmod(t - 19.5, 24.0) / 10.0
		var a: float = PI + PI * mf
		var p: Vector2 = c + Vector2(cos(a), sin(a)) * (r - 8.0)
		draw_circle(p, 6.0, Color(0.90, 0.93, 1.0))
		draw_circle(p + Vector2(3.0, -2.0), 5.0, sky.lerp(Color(0.06, 0.07, 0.20), 0.6))
		for k in 3:
			draw_circle(c + Vector2(-16.0 + k * 15.0, -9.0 - (k % 2) * 9.0), 1.0, Color(1, 1, 0.9, 0.8))


func _carried() -> void:
	var font: Font = ThemeDB.fallback_font
	var chips: Array[String] = []
	if GameState.flags.get("has_rod", false):
		chips.append("Rod")
	var fish: int = int(GameState.flags.get("fish", 0))
	if fish > 0:
		chips.append("Fish x%d" % fish)
	if GameState.flags.get("has_parcel", false):
		chips.append("Parcel")
	if GameState.flags.get("chick_carried", false):
		chips.append("Chick")
	var x: float = 28.0
	var y: float = 236.0
	for chip: String in chips:
		var tw: float = font.get_string_size(chip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_rect(Rect2(x, y, tw + 34.0, 24.0), Color(0.10, 0.05, 0.06, 0.65))
		var ic := Vector2(x + 13.0, y + 12.0)
		match chip.left(1):
			"R":
				draw_line(ic + Vector2(-7, 8), ic + Vector2(7, -8), Color(0.75, 0.55, 0.30), 2.0)
				draw_line(ic + Vector2(7, -8), ic + Vector2(7, 4), Color(0.9, 0.9, 0.9, 0.8), 1.0)
			"F":
				draw_colored_polygon(PackedVector2Array([ic + Vector2(-8, 0), ic + Vector2(-1, -5), ic + Vector2(5, 0), ic + Vector2(-1, 5)]), Color(0.45, 0.75, 0.90))
				draw_colored_polygon(PackedVector2Array([ic + Vector2(4, 0), ic + Vector2(9, -5), ic + Vector2(9, 5)]), Color(0.45, 0.75, 0.90))
			"P":
				draw_rect(Rect2(ic - Vector2(7, 6), Vector2(14, 12)), Color(0.72, 0.55, 0.32))
				draw_line(ic + Vector2(0, -6), ic + Vector2(0, 6), Color(0.75, 0.15, 0.10), 2.0)
				draw_line(ic + Vector2(-7, 0), ic + Vector2(7, 0), Color(0.75, 0.15, 0.10), 2.0)
			_:
				draw_circle(ic + Vector2(0, 2), 6.0, Color(1.0, 0.60, 0.15))
				draw_circle(ic + Vector2(3, -4), 4.0, Color(1.0, 0.78, 0.25))
				draw_colored_polygon(PackedVector2Array([ic + Vector2(6, -5), ic + Vector2(10, -3), ic + Vector2(6, -2)]), Color(0.9, 0.3, 0.1))
		draw_string(font, Vector2(x + 27.0, y + 17.0), chip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.93, 0.7))
		x += tw + 42.0


func _heart(center: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var t: float = TAU * i / 40.0
		var x: float = 16.0 * pow(sin(t), 3.0)
		var y: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(center + Vector2(x, y) * s / 17.0)
	draw_colored_polygon(pts, col)


func _gem(center: Vector2, s: float) -> void:
	var p := PackedVector2Array([center + Vector2(0, -s), center + Vector2(s * 0.62, -s * 0.15), center + Vector2(s * 0.62, s * 0.15), center + Vector2(0, s), center + Vector2(-s * 0.62, s * 0.15), center + Vector2(-s * 0.62, -s * 0.15)])
	draw_colored_polygon(p, Color(0.45, 0.2, 0.0))
	var q := PackedVector2Array()
	for v in p:
		q.append(center + (v - center) * 0.8)
	draw_colored_polygon(q, Color(1.0, 0.72, 0.12))
	draw_colored_polygon(PackedVector2Array([q[0], q[1], center, q[5]]), Color(1.0, 0.92, 0.5))


func _plume(center: Vector2, s: float) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var t: float = float(i) / 23.0
		pts.append(center + Vector2(sin(t * PI) * s * 0.42, lerpf(s, -s, t)))
	for i in 24:
		var t: float = float(i) / 23.0
		pts.append(center + Vector2(-sin(t * PI) * s * 0.30, lerpf(-s, s, t)))
	draw_colored_polygon(pts, Color(0.5, 0.08, 0.0))
	var inner := PackedVector2Array()
	for v in pts:
		inner.append(center + (v - center) * 0.78)
	draw_colored_polygon(inner, Color(1.0, 0.55, 0.1))
	draw_line(center + Vector2(0, s * 0.9), center + Vector2(0, -s * 0.7), Color(1.0, 0.9, 0.5), 2.0)


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	for i in GameState.max_hearts:
		var c := Vector2(44 + i * 44, 44)
		_heart(c, 20.0, Color(0.2, 0.03, 0.03))
		_heart(c, 16.0, Color(0.95, 0.16, 0.12) if i < GameState.hearts else Color(0.35, 0.12, 0.12))
	# ember shards toward the next heart
	for i in 4:
		var c := Vector2(48 + GameState.max_hearts * 44 + i * 16, 44)
		var lit: bool = i < GameState.shards % 4
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 0), c + Vector2(0, 8), c + Vector2(-6, 0)]), Color(1.0, 0.55, 0.12) if lit else Color(0.25, 0.10, 0.08, 0.7))
	var gs: float = 20.0 + _pulse * 6.0
	_gem(Vector2(44, 98), gs)
	var txt: String = "%03d" % GameState.sunstones
	draw_string_outline(font, Vector2(72, 109), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0.2, 0.08, 0.0))
	draw_string(font, Vector2(72, 109), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.93, 0.7))
	var slot: float = 44.0
	if GameState.has_item("wingshield"):
		var sp := PackedVector2Array()
		for i in 13:
			var t: float = i / 12.0
			sp.append(Vector2(slot + lerpf(-15, 15, t), 136))
		sp.append(Vector2(slot + 15, 154))
		sp.append(Vector2(slot, 178))
		sp.append(Vector2(slot - 15, 154))
		draw_colored_polygon(sp, Color(1.0, 0.72, 0.2))
		var inner := PackedVector2Array()
		for v in sp:
			inner.append(Vector2(slot, 154) + (v - Vector2(slot, 154)) * 0.76)
		draw_colored_polygon(inner, Color(0.70, 0.10, 0.10))
		slot += 40.0
	if GameState.has_item("phoenix_plume"):
		_plume(Vector2(slot, 156), 22.0)

	var w: float = size.x
	var h: float = size.y
	for i in GameState.keys + (1 if GameState.boss_key else 0):
		var kc := Vector2(48 + i * 30, 206)
		var boss: bool = GameState.boss_key and i == GameState.keys
		var col: Color = Color(1.0, 0.35, 0.12) if boss else Color(1.0, 0.78, 0.25)
		draw_circle(kc, 8.0, Color(0.25, 0.1, 0.0))
		draw_circle(kc, 6.0, col)
		draw_circle(kc, 2.5, Color(0.25, 0.1, 0.0))
		draw_rect(Rect2(kc.x - 2.5, kc.y + 5, 5, 16), col)
		draw_rect(Rect2(kc.x + 2.5, kc.y + 13, 5, 3), col)
		draw_rect(Rect2(kc.x + 2.5, kc.y + 18, 4, 3), col)
	if GameState.has_item("wand"):
		var c := Vector2(slot + (40.0 if GameState.has_item("phoenix_plume") else 0.0), 156)
		var fl := PackedVector2Array()
		for i in 20:
			var t: float = TAU * i / 20.0
			fl.append(c + Vector2(sin(t) * 12.0 * (0.6 + 0.4 * absf(cos(t))), -cos(t) * 20.0 + (6.0 if cos(t) < 0.0 else 0.0)))
		draw_colored_polygon(fl, Color(0.5, 0.08, 0.0))
		var fi := PackedVector2Array()
		for v in fl:
			fi.append(c + Vector2(0, 3) + (v - c) * 0.68)
		draw_colored_polygon(fi, Color(1.0, 0.75, 0.2))
	if GameState.has_item("ashform"):
		var ac := Vector2(slot + (40.0 if GameState.has_item("phoenix_plume") else 0.0) + (40.0 if GameState.has_item("wand") else 0.0), 158)
		for i in 9:
			var a: float = i * 2.4
			var rr: float = 3.0 + i * 1.6
			draw_circle(ac + Vector2(cos(a), sin(a)) * rr, 3.4 - i * 0.2, Color(0.75, 0.72, 0.72) if i % 3 else Color(1.0, 0.6, 0.2))
	if GameState.objective != "":
		var goal: String = "Goal:  " + GameState.objective
		var full: float = font.get_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var gw: float = minf(full, 430.0)
		var rows: int = int(ceil(full / 430.0))
		draw_rect(Rect2(w - gw - 44, 22, gw + 28, 14 + rows * 22), Color(0.10, 0.05, 0.06, 0.6))
		draw_multiline_string(font, Vector2(w - gw - 30, 44), goal, HORIZONTAL_ALIGNMENT_LEFT, 430, 16, -1, Color(1.0, 0.93, 0.7))
	_carried()
	_clock(Vector2(w * 0.5, 50.0))
	if GameState.banner != "":
		var bw: float = font.get_string_size(GameState.keys_text(GameState.banner), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_rect(Rect2(w * 0.5 - bw * 0.5 - 18.0, 62.0, bw + 36.0, 36.0), Color(0.10, 0.05, 0.06, 0.78))
		draw_rect(Rect2(w * 0.5 - bw * 0.5 - 18.0, 96.0, bw + 36.0, 2.0), Color(1.0, 0.72, 0.2))
		draw_string(font, Vector2(w * 0.5 - bw * 0.5, 87.0), GameState.keys_text(GameState.banner), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.95, 0.8))
	if _toast_t > 0.0 and _toast_shown != "" and not map_open:
		var ta: float = minf(1.0, _toast_t / 0.8) * minf(1.0, (TOAST_TIME - _toast_t) / 0.35)
		var tw2: float = font.get_string_size(_toast_shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var ty: float = 150.0 if GameState.banner != "" else 132.0
		draw_rect(Rect2(w * 0.5 - tw2 * 0.5 - 40.0, ty - 34.0, tw2 + 80.0, 48.0), Color(0.10, 0.05, 0.06, 0.55 * ta))
		draw_line(Vector2(w * 0.5 - tw2 * 0.5 - 28.0, ty + 10.0), Vector2(w * 0.5 + tw2 * 0.5 + 28.0, ty + 10.0), Color(1.0, 0.72, 0.2, ta), 2.0)
		draw_string_outline(font, Vector2(w * 0.5 - tw2 * 0.5, ty), _toast_shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, Color(0.15, 0.05, 0.0, ta))
		draw_string(font, Vector2(w * 0.5 - tw2 * 0.5, ty), _toast_shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.95, 0.8, ta))
	var msg: String = GameState.keys_text(GameState.message_text)
	if msg != "":
		var lines: int = msg.count("\n") + 1 + int(msg.length() / 70.0)
		var bh: float = maxf(150.0, 70.0 + lines * 30.0)
		var box := Rect2(w * 0.5 - 420, h - bh - 50, 840, bh)
		draw_rect(box.grow(4), Color(1.0, 0.72, 0.2))
		draw_rect(box, Color(0.10, 0.05, 0.06, 0.96))
		draw_multiline_string(font, box.position + Vector2(28, 44), msg, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 56, 22, -1, Color(1.0, 0.95, 0.85))
		draw_string(font, box.position + Vector2(box.size.x - 200, box.size.y - 16), "[%s] continue" % GameState.key_label("interact"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.72, 0.2))
	elif GameState.prompt_text != "":
		var label: String = "[%s]  %s" % [GameState.key_label("interact"), GameState.keys_text(GameState.prompt_text)]
		var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var pos := Vector2(w * 0.5 - tw * 0.5, h - 90)
		draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Color(0.15, 0.05, 0.0))
		draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.93, 0.7))
	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, fade))
