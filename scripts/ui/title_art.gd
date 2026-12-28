class_name TitleArt
extends RefCounted
## The name of the game with its winged fire, and the mark that turns while something is being made ready.
## Drawn alike by the first picture there is (start.gd, before the game itself has been read) and by the title screen
## (GameMenu), so that the one goes over into the other unseen. It names nothing else of the game: see GameState._hint_of.

const GOLD := Color(1.0, 0.72, 0.2)
const CREAM := Color(1.0, 0.93, 0.7)
const DARK := Color(0.10, 0.05, 0.06)
const NIGHT := Color(0.075, 0.03, 0.05)          # what is behind the name until Hearthvale is


static func clock() -> float:
	return Time.get_ticks_msec() / 1000.0


## A teardrop flame, point up, standing s high on either side of c.
static func flame(on: CanvasItem, c: Vector2, s: float, outer: Color, inner: Color) -> void:
	var fl := PackedVector2Array()
	var fi := PackedVector2Array()
	for i in 24:
		var a: float = TAU * (i + 0.5) / 24.0
		var v := Vector2(sin(a) * pow(sin(a * 0.5), 1.5) * s * 0.85, -cos(a) * s)
		fl.append(c + v)
		fi.append(c + Vector2(0, s * 0.30) + v * 0.58)
	on.draw_colored_polygon(fl, outer)
	on.draw_colored_polygon(fi, inner)


## Capitals set wide apart, centred on c.
static func spaced(on: CanvasItem, font: Font, c: Vector2, text: String, fs: int, gap: float, col: Color, outline: int, ocol: Color) -> void:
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
				on.draw_string_outline(font, Vector2(x, c.y), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, ocol)
			elif pass_ == 1:
				on.draw_string(font, Vector2(x, c.y), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
			x += widths[i] + gap


## The whole of the title but its list of choices. `veil`: how much of what is behind it is still hidden.
static func draw(on: CanvasItem, size: Vector2, veil: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var t: float = clock()
	var w: float = size.x
	var h: float = size.y
	if veil > 0.0:
		on.draw_rect(Rect2(Vector2.ZERO, size), Color(NIGHT, veil))
	# the picture behind is dimmed at the top and the foot, so the words read
	on.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.5), Vector2(0, h * 0.5)]), PackedColorArray([Color(0.08, 0.02, 0.03, 0.78), Color(0.08, 0.02, 0.03, 0.78), Color(0.08, 0.02, 0.03, 0.0), Color(0.08, 0.02, 0.03, 0.0)]))
	on.draw_polygon(PackedVector2Array([Vector2(0, h * 0.42), Vector2(w, h * 0.42), Vector2(w, h), Vector2(0, h)]), PackedColorArray([Color(0.06, 0.02, 0.03, 0.0), Color(0.06, 0.02, 0.03, 0.0), Color(0.06, 0.02, 0.03, 0.86), Color(0.06, 0.02, 0.03, 0.86)]))
	# sparks drifting up
	for i in 34:
		var ph: float = fposmod(t * (0.035 + fposmod(i * 0.37, 0.05)) + i * 0.173, 1.0)
		var sx: float = fposmod(i * 0.618, 1.0) * w + sin(t * 0.7 + i * 1.9) * 26.0
		var sy: float = h * (1.05 - ph * 1.1)
		var a: float = sin(ph * PI) * 0.75
		on.draw_circle(Vector2(sx, sy), 1.6 + fposmod(i * 1.3, 2.0), Color(1.0, 0.55 + fposmod(i * 0.11, 0.3), 0.15, a))
	var cx: float = w * 0.5
	var ty: float = h * 0.30
	# the emblem: a small fire with wings
	var ec := Vector2(cx, ty - 138.0)
	var flick: float = sin(t * 5.0) * 1.5
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var a: float = deg_to_rad(8.0 + k * 17.0)
			var ln: float = 78.0 - k * 9.0
			var root := ec + Vector2(side * 8.0, 12.0 - k * 3.0)
			var tip := root + Vector2(cos(a) * side, -sin(a)) * ln
			var belly := root + Vector2(cos(a - 0.5) * side, -sin(a - 0.5)) * ln * 0.55
			var back := root + Vector2(cos(a + 0.28) * side, -sin(a + 0.28)) * ln * 0.5
			on.draw_colored_polygon(PackedVector2Array([root, belly, tip, back]), Color(0.45, 0.07, 0.02))
			on.draw_colored_polygon(PackedVector2Array([root.lerp(tip, 0.12), belly.lerp(tip, 0.18), tip.lerp(root, 0.10), back.lerp(tip, 0.18)]), Color(1.0, 0.50 + k * 0.07, 0.12))
	flame(on, ec + Vector2(0, -6), 34.0 + flick, Color(0.45, 0.07, 0.02), Color(1.0, 0.62, 0.14))
	flame(on, ec + Vector2(0, 2), 17.0 + flick * 0.5, Color(1.0, 0.80, 0.30), Color(1.0, 0.95, 0.70))
	# the name
	spaced(on, font, Vector2(cx, ty - 62.0), "THE ASHES OF", 30, 14.0, CREAM, 8, Color(0.16, 0.05, 0.03))
	spaced(on, font, Vector2(cx, ty + 44.0), "PHOENIX", 112, 10.0, Color(0.50, 0.10, 0.02, 0.55), 26, Color(0.50, 0.10, 0.02, 0.30))
	spaced(on, font, Vector2(cx, ty + 44.0), "PHOENIX", 112, 10.0, GOLD, 12, Color(0.20, 0.05, 0.02))
	spaced(on, font, Vector2(cx, ty + 41.0), "PHOENIX", 112, 10.0, Color(1.0, 0.86, 0.42, 0.55), 0, DARK)
	var ry: float = ty + 72.0
	on.draw_line(Vector2(cx - 250.0, ry), Vector2(cx - 16.0, ry), Color(GOLD, 0.8), 2.0, true)
	on.draw_line(Vector2(cx + 16.0, ry), Vector2(cx + 250.0, ry), Color(GOLD, 0.8), 2.0, true)
	on.draw_colored_polygon(PackedVector2Array([Vector2(cx, ry - 7.0), Vector2(cx + 7.0, ry), Vector2(cx, ry + 7.0), Vector2(cx - 7.0, ry)]), GOLD)


## The mark: sparks going round a small flame, in the lower right corner of the screen.
static func mark(on: CanvasItem, size: Vector2, a: float = 1.0) -> void:
	if a <= 0.0:
		return
	var t: float = clock()
	var c: Vector2 = size - Vector2(62.0, 62.0)
	flame(on, c + Vector2(0, 2), 12.0 + sin(t * 6.0) * 1.2, Color(0.62, 0.16, 0.04, a), Color(1.0, 0.72, 0.22, a))
	for i in 9:
		var k: float = 1.0 - i / 9.0
		var r: float = t * 3.4 - i * 0.30
		on.draw_circle(c + Vector2(cos(r), sin(r)) * 25.0, 1.0 + 2.6 * k, Color(1.0, 0.45 + 0.35 * k, 0.12 + 0.2 * k, a * k * k))


## The mark for those who lay a sheet of their own over the screen while she is taken somewhere (Rematch, the ending): it turns on
## top of that, whenever the Hud says that a place is being made.
static func mark_over(layer: CanvasLayer, hud: Control) -> void:
	var m := Control.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.draw.connect(func() -> void:
		if bool(hud.get("loading")):
			mark(m, m.size))
	layer.add_child(m)
	layer.get_tree().process_frame.connect(m.queue_redraw)
