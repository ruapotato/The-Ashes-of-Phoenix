class_name HeartArt
extends RefCounted
## One heart, as it is drawn everywhere on the screen: in the corner while she plays, in the shop, on the chart. Dark
## round the edge, lit from above, with a shine on it; a used one is an empty socket; and a part of one is a part of a heart.

const RIM := Color(0.17, 0.02, 0.03)
const SOCKET := Color(0.30, 0.10, 0.11)
const TOP := Color(1.0, 0.33, 0.24)
const LOW := Color(0.78, 0.05, 0.08)

static var _unit: PackedVector2Array


## Two full lobes, a clear notch and a point, about 2 across.
static func shape(c: Vector2, s: float) -> PackedVector2Array:
	if _unit.is_empty():
		for i in 56:
			var t: float = TAU * (i + 0.5) / 56.0
			_unit.append(Vector2(16.0 * pow(absf(sin(t)), 2.6) * signf(sin(t)), -(13.4 * cos(t) - 5.2 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) - 0.6) / 16.0)
	var out := PackedVector2Array()
	for v in _unit:
		out.append(c + v * s)
	return out


## `s` is half its width; `quarters` of it are left (0 to 4; the right side goes first, from the top).
static func draw(on: CanvasItem, c: Vector2, s: float, quarters: int, rim: float = 0.0) -> void:
	var edge: float = rim if rim > 0.0 else maxf(1.5, s * 0.17)
	var whole: PackedVector2Array = shape(c, s)
	var ring: PackedVector2Array = whole.duplicate()
	ring.append(whole[0])
	on.draw_colored_polygon(whole, SOCKET if quarters < 4 else LOW)
	if quarters > 0:
		var parts: Array[PackedVector2Array] = [whole]
		if quarters < 4:
			parts = Geometry2D.intersect_polygons(whole, _cut(c, s, quarters))
		for p: PackedVector2Array in parts:
			var cols := PackedColorArray()
			for v in p:
				cols.append(TOP.lerp(LOW, smoothstep(-0.75, 0.75, (v.y - c.y) / s)))
			on.draw_polygon(p, cols)
			if quarters < 4:
				var shut: PackedVector2Array = p.duplicate()
				shut.append(p[0])
				on.draw_polyline(shut, RIM, maxf(1.0, s * 0.09), true)
	on.draw_polyline(ring, RIM, edge * 2.0, true)
	if quarters > 0:
		# the shine, on the lobe that is always the last to go
		var g := PackedVector2Array()
		for i in 14:
			var a: float = TAU * i / 14.0
			g.append(c + (Vector2(cos(a) * 0.23, sin(a) * 0.12).rotated(-0.65) + Vector2(-0.46, -0.42)) * s)
		on.draw_colored_polygon(g, Color(1.0, 0.90, 0.84, 0.92))


static func _cut(c: Vector2, s: float, quarters: int) -> PackedVector2Array:
	var b: float = s * 2.0
	# (the shape hangs a little low: its middle is the notch's foot)
	var m: Vector2 = c + Vector2(0, s * 0.02)
	match quarters:
		1:
			return PackedVector2Array([m, m + Vector2(0, -b), m + Vector2(-b, -b), m + Vector2(-b, 0)])
		2:
			return PackedVector2Array([m + Vector2(0, -b), m + Vector2(-b, -b), m + Vector2(-b, b), m + Vector2(0, b)])
	return PackedVector2Array([m, m + Vector2(0, -b), m + Vector2(-b, -b), m + Vector2(-b, b), m + Vector2(b, b), m + Vector2(b, 0)])
