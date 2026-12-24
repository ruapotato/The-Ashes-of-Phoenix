class_name Hud
extends Control
## Hearts and sunstone counter, drawn in code.

var _pulse := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameState.changed.connect(func() -> void:
		_pulse = 1.0
		queue_redraw())


func _process(delta: float) -> void:
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 3.0)
		queue_redraw()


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


func _draw() -> void:
	for i in GameState.max_hearts:
		var c := Vector2(44 + i * 44, 44)
		_heart(c, 20.0, Color(0.2, 0.03, 0.03))
		_heart(c, 16.0, Color(0.95, 0.16, 0.12) if i < GameState.hearts else Color(0.35, 0.12, 0.12))
	var gs: float = 20.0 + _pulse * 6.0
	_gem(Vector2(44, 98), gs)
	var font: Font = ThemeDB.fallback_font
	var txt: String = "%03d" % GameState.sunstones
	draw_string_outline(font, Vector2(72, 109), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0.2, 0.08, 0.0))
	draw_string(font, Vector2(72, 109), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.93, 0.7))
