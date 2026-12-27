class_name MapInk
extends Node2D
## Everything on the world map that was drawn with a pen: mountains, hills, trees, roads, the brook, and a small picture for each
## place. It is drawn once for a given scale and kept; panning only moves it (see MapScreen).
##
## Every picture is given in map units round the point it stands on, y down, and nothing is ruled straight.

const INK := Color(0.27, 0.16, 0.09)
const PALE := Color(0.95, 0.88, 0.72)
const RED := Color(0.74, 0.26, 0.15)
const SLATE := Color(0.46, 0.44, 0.45)
const STONE := Color(0.80, 0.73, 0.62)
const WOOD := Color(0.56, 0.36, 0.20)
const GREEN := Color(0.50, 0.58, 0.29)
const DEEP := Color(0.34, 0.44, 0.24)
const GOLD := Color(0.98, 0.72, 0.24)
const WATER := Color(0.48, 0.66, 0.68)

## Ground kept clear of trees and mountains: [middle, radius].
const CLEAR: Array = [[Vector2(-250, -12), 17.0], [Vector2(-250, 6), 25.0], [Vector2(-282, -24), 10.0], [Vector2(-250, -153), 13.0], [Vector2(0, 0), 13.0], [Vector2(4, 116), 9.0], [Vector2(-80, 70), 13.0],
	[Vector2(-95, -97), 17.0], [Vector2(92, -44), 16.0], [Vector2(152, 150), 8.0], [Vector2(164, 160), 15.0], [Vector2(85, -128), 13.0], [Vector2(85, -148), 13.0], [Vector2(0, -160), 15.0], [Vector2(0, -196), 40.0],
	[Vector2(188, 0), 46.0], [Vector2(-112, -34), 9.0], [Vector2(-212, 125), 15.0], [Vector2(-228, 143), 10.0], [Vector2(-200, 122), 7.0], [Vector2(-259, -124), 9.0]]

var s := 1.4                    # pixels to a map unit
var pen := 1.2                  # the width of a line
var ms := 0.0                   # what the last drawing cost
var _rng := RandomNumberGenerator.new()
var _things: Array = []         # [y, kind, where, size, seed], back to front: worked out once
static var _kept: Array = []
static var _job := -1


func set_scale_px(k: float) -> void:
	if is_equal_approx(k, s) and not _things.is_empty():
		return
	s = k
	pen = clampf(0.75 + k * 0.28, 1.0, 2.4)
	queue_redraw()


func at(p: Vector2) -> Vector2:
	return (p - MapLand.LO) * s


# ---------------------------------------------------------------- where the small things stand

static func _clear(p: Vector2, more: float = 0.0) -> bool:
	if absf(p.x + 200.0) < 9.0 + more and p.y > -60.0 and p.y < 70.0:      # the gorge
		return false
	for c: Array in CLEAR:
		if p.distance_to(c[0]) < float(c[1]) + more:
			return false
	return true


static func _off_road(p: Vector2, far: float) -> bool:
	if absf(p.x) > 172.0 or absf(p.y) > 165.0:
		return absf(p.y - 1.0) > 4.0 or p.x < -262.0 or p.x > -160.0
	if FieldLand.road_info(p.x * 3.0, p.y * 3.0).x < far * 3.0:
		return false
	return FieldLand.stream_at(p.x * 3.0, p.y * 3.0).x > 3.0 * far


## Where all of them stand is worked out once a run, on another core if there is time (see get_ready).
static func get_ready() -> void:
	if MapLand.ready and _job == -1 and _kept.is_empty():
		_job = WorkerThreadPool.add_task(_survey, false, "map survey")


static func let_go() -> void:
	if _job > -1:
		_surveyed()


static func _surveyed() -> Array:
	if _kept.is_empty() and _job == -1:
		_survey()
	elif _job > -1:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -2
	return _kept


static func _survey() -> void:
	var _things: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 77
	# the mountains along the north, thickest at the back
	var y := -232.0
	while y < -132.0:
		var x: float = -178.0 + r.randf_range(0.0, 10.0)
		while x < 214.0:
			var p := Vector2(x + r.randf_range(-5.0, 5.0), y + r.randf_range(-4.0, 4.0))
			var back: float = smoothstep(-134.0, -200.0, p.y)
			if MapLand.sea(p) < -9.0 and _clear(p, 3.0) and not (absf(p.x) < 9.0 and p.y > -160.0) and not (absf(p.x - 85.0) < 14.0 and p.y > -172.0) and MapLand.sea(p + Vector2(0, -8)) < -3.0:
				var big: float = lerpf(8.5, 17.0, back) * r.randf_range(0.62, 1.32)
				_things.append([p.y, "mountain", p, big, r.randi() % 1000])
			x += r.randf_range(17.0, 40.0)
		y += 14.0
	# the hills round Northvale and behind Hearthvale, and east of the city
	for i in 30:
		var a: float = TAU * i / 30.0
		for ring: Array in [[Vector2(-255, -122), 50.0, 8.5], [Vector2(-255, 2), 50.0, 7.0]]:
			var p: Vector2 = (ring[0] as Vector2) + Vector2(cos(a) * float(ring[1]), sin(a) * float(ring[1]) * 0.94) + Vector2(r.randf_range(-3, 3), r.randf_range(-3, 3))
			if p.x > -212.0 or absf(p.y + 61.0) < 9.0 and absf(p.x + 250.0) < 14.0 or not _clear(p, 1.0) or MapLand.sea(p) > -5.0:
				continue
			_things.append([p.y, "hill" if i % 3 else "mountain", p, float(ring[2]) * r.randf_range(0.8, 1.15), r.randi() % 1000])
	for h: Array in FieldLand.HILLS:
		if float(h[2]) >= 12.0:
			_things.append([(h[0] as Vector2).y / 3.0, "hill", (h[0] as Vector2) / 3.0 + Vector2(0, 3), 8.0 + float(h[1]) * 0.03, int(h[1])])
	for q: Vector2 in [Vector2(226, -60), Vector2(214, -78), Vector2(226, 58), Vector2(212, 74), Vector2(150, -98), Vector2(-150, 118), Vector2(-196, 92)]:
		if MapLand.sea(q) < -5.0:
			_things.append([q.y, "hill", q, 8.0, int(q.x) + 400])
	# the ash has drifts of its own
	for i in 26:
		var p := Vector2(-216, 130) + Vector2(cos(i * 2.4), sin(i * 2.4) * 0.8) * (6.0 + i * 1.35)
		if MapLand.sea(p) < -4.0 and _clear(p, -2.0):
			_things.append([p.y, "dune", p, 6.0 + (i % 3), i])
	# trees
	y = -140.0
	while y < 196.0:
		var x: float = -322.0
		while x < 236.0:
			var p := Vector2(x + r.randf_range(-1.7, 1.7), y + r.randf_range(-1.5, 1.5))
			var kind := ""
			var big: float = r.randf_range(2.1, 3.1)
			var luck: float = r.randf()
			x += 4.2
			var z: int = MapLand.zone_of(p)
			if z >= 8:
				var w: float = FieldLand.wood_at(p.x * 3.0, p.y * 3.0)
				if luck < (0.92 if w > 0.75 else (0.50 if w > 0.35 else 0.012)):
					kind = "round" if luck > 0.16 else "gold"
				if p.y < -84.0 and kind != "":
					kind = "pine"
			elif z == 6:
				kind = "round" if luck < 0.80 else ("gold" if luck < 0.93 else "")
				big *= 1.22
			elif z == 0 and p.distance_to(Vector2(-255, 0)) > 31.0 and luck < 0.34:
				kind = "round" if luck > 0.10 else "gold"
			elif z == 1 and p.distance_to(Vector2(-255, -122)) > 22.0 and luck < 0.44:
				kind = "gold" if luck > 0.12 else "pine"
			elif z == 5 and luck < 0.26:
				kind = "round"
			elif z == 2 and luck < 0.05:
				kind = "dead"
			elif z == 3 and p.y > -176.0 and luck < 0.10:
				kind = "pine"
			if kind == "" or MapLand.sea(p) > -3.5 or not _clear(p) or not _off_road(p, 2.4):
				continue
			_things.append([p.y, kind, p, big, r.randi() % 1000])
		y += 3.7
	_things.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	_kept = _things


# ---------------------------------------------------------------- strokes

func _pts(c: Vector2, k: float, flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(c + Vector2(flat[i], flat[i + 1]) * k)
	return out


func _fill(pts: PackedVector2Array, col: Color) -> void:
	if pts.size() > 2 and not Geometry2D.triangulate_polygon(pts).is_empty():
		draw_colored_polygon(pts, col)


## The same, thinning away to nothing toward its foot (y = foot), so that a mountain grows out of the ground.
func _fade(pts: PackedVector2Array, col: Color, foot: float, deep: float) -> void:
	if pts.size() < 3 or Geometry2D.triangulate_polygon(pts).is_empty():
		return
	# cut level a little way up: whole above, fading below
	var b := Rect2(pts[0], Vector2.ZERO)
	for p: Vector2 in pts:
		b = b.expand(p)
	b = b.grow(4.0)
	var y: float = foot - deep
	for up: PackedVector2Array in Geometry2D.intersect_polygons(pts, PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), Vector2(b.end.x, y), Vector2(b.position.x, y)])):
		_fill(up, col)
	for low: PackedVector2Array in Geometry2D.intersect_polygons(pts, PackedVector2Array([Vector2(b.position.x, y), Vector2(b.end.x, y), b.end, Vector2(b.position.x, b.end.y)])):
		if Geometry2D.triangulate_polygon(low).is_empty():
			continue
		var cols := PackedColorArray()
		for p: Vector2 in low:
			cols.append(Color(col, clampf((foot - p.y) / deep, 0.0, 1.0)))
		draw_polygon(low, cols)


func _line(pts: PackedVector2Array, w: float = 1.0, col: Color = INK) -> void:
	if pts.size() > 1:
		draw_polyline(pts, col, pen * w, true)


## A filled shape with a pen line round it.
func _shape(pts: PackedVector2Array, col: Color, w: float = 1.0) -> void:
	_fill(pts, col)
	var ring := pts.duplicate()
	ring.append(pts[0])
	ring.append(pts[1])
	_line(ring, w)


func _oval(c: Vector2, rx: float, ry: float, wob: float = 0.06, seed_: float = 0.0, n: int = 22) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a: float = TAU * i / n
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry) * (1.0 + wob * sin(a * 3.0 + seed_) + wob * 0.6 * sin(a * 5.0 + seed_ * 2.0)))
	return out


func _hatch(from: Vector2, to: Vector2, step: Vector2, n: int, w: float = 0.6, a: float = 0.7) -> void:
	for i in n:
		draw_line(from + step * i, to + step * i, Color(INK, a), pen * w, true)


# ---------------------------------------------------------------- hills and trees

func _mountain(c: Vector2, k: float, seed_: int, body: Color, snow: bool) -> void:
	_rng.seed = seed_ + 5
	var hh: float = k * _rng.randf_range(0.92, 1.32)
	var lean: float = _rng.randf_range(-0.12, 0.12) * k
	var top := c + Vector2(lean, -hh)
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	for i in 6:
		var f: float = i / 5.0
		var j: float = 0.0 if i == 0 or i == 5 else _rng.randf_range(-0.09, 0.09) * k
		l.append((c + Vector2(-k, 0)).lerp(top, f) + Vector2(j - sin(f * PI) * k * 0.05, j * 0.6 + sin(f * PI) * k * 0.09))
		j = 0.0 if i == 0 or i == 5 else _rng.randf_range(-0.09, 0.09) * k
		r.append(top.lerp(c + Vector2(k, 0), f) + Vector2(j + sin(f * PI) * k * 0.05, j * 0.6 + sin(f * PI) * k * 0.09))
	# the spine that parts the light side from the dark one
	var spine := PackedVector2Array([top])
	var foot: float = _rng.randf_range(0.0, 0.25) * k
	for i in range(1, 6):
		var f: float = i / 5.0
		spine.append(top.lerp(c + Vector2(foot, k * 0.05), f) + Vector2((0.10 if i % 2 else -0.08) * k * (1.0 - f * 0.5), 0))
	var whole := l.duplicate()
	whole.append_array(r.slice(1))
	_fade(whole, body, c.y, hh * 0.34)
	var dark := spine.duplicate()
	for i in range(r.size() - 1, 0, -1):
		dark.append(r[i])
	_fade(dark, body.darkened(0.24), c.y, hh * 0.34)
	if snow:
		_fill(PackedVector2Array([top, l[4].lerp(top, 0.1), l[4].lerp(spine[1], 0.55) + Vector2(0, k * 0.12), spine[1] + Vector2(0, -k * 0.02), r[1].lerp(spine[1], 0.5) + Vector2(0, k * 0.12), r[1]]), Color(0.97, 0.94, 0.86))
	# strokes down the dark side, following its slope
	var n: int = int(clampf(k * 0.45, 4.0, 9.0))
	for i in n:
		var f: float = (i + 0.8) / (n + 0.6)
		var a: Vector2 = spine[0].lerp(spine[5], f)
		var far: float = _rng.randf_range(0.42, 0.72)
		var b: Vector2 = a.lerp(top.lerp(c + Vector2(k, 0), minf(1.0, f + 0.30)), far) + Vector2(0, k * 0.06)
		draw_line(a + Vector2(k * 0.05, 0), b, Color(INK, 0.62), pen * 0.65, true)
	for i in 2:
		var a2: Vector2 = l[3 - i].lerp(spine[2 + i], 0.35)
		draw_line(a2, a2 + Vector2(-k * 0.10, k * 0.24), Color(INK, 0.45), pen * 0.6, true)
	_line(spine.slice(0, 5), 0.7, Color(INK, 0.75))
	_line(l, 1.15)
	_line(r, 1.35)


func _hill(c: Vector2, k: float, seed_: int, body: Color) -> void:
	_rng.seed = seed_
	var pts := PackedVector2Array()
	for i in 13:
		var f: float = i / 12.0
		pts.append(c + Vector2(lerpf(-k, k, f), -pow(sin(f * PI), 0.85) * k * 0.62 * (1.0 + 0.05 * sin(f * 9.0 + seed_))))
	_fade(pts, body, c.y, k * 0.26)
	_line(pts, 1.0)
	for i in 6:
		var f: float = 0.50 + i * 0.075
		var a := c + Vector2(lerpf(-k, k, f), -pow(sin(f * PI), 0.85) * k * 0.62 + k * 0.05)
		draw_line(a, a + Vector2(k * (0.04 + i * 0.022), k * (0.26 - i * 0.022)), Color(INK, 0.6), pen * 0.6, true)
	for i in 2:
		var f2: float = 0.26 + i * 0.09
		var a2 := c + Vector2(lerpf(-k, k, f2), -pow(sin(f2 * PI), 0.85) * k * 0.62 + k * 0.06)
		draw_line(a2, a2 + Vector2(-k * 0.05, k * 0.13), Color(INK, 0.4), pen * 0.55, true)


func _dune(c: Vector2, k: float) -> void:
	var pts := _pts(c, k, [-1.0, 0.10, -0.6, -0.12, -0.15, -0.30, 0.10, -0.30, 0.32, -0.12, 0.62, 0.02, 1.0, 0.08])
	_fill(pts, Color(0.80, 0.76, 0.70))
	_line(pts, 0.85)
	_line(_pts(c, k, [0.08, -0.29, 0.10, -0.12, 0.30, 0.06]), 0.6, Color(INK, 0.6))
	_hatch(c + Vector2(0.18, -0.20) * k, c + Vector2(0.30, -0.02) * k, Vector2(0.12, 0.05) * k, 3, 0.5, 0.5)


func _tree(c: Vector2, k: float, seed_: int, kind: String) -> void:
	_rng.seed = seed_
	match kind:
		"pine":
			draw_line(c, c + Vector2(0, -k * 0.5), INK, pen * 1.1)
			var body: Color = DEEP.lerp(GREEN, _rng.randf() * 0.4)
			_shape(_pts(c, k, [-0.62, -0.35, -0.26, -0.80, -0.44, -0.84, -0.17, -1.30, -0.28, -1.34, 0.0, -1.95, 0.28, -1.34, 0.17, -1.30, 0.44, -0.84, 0.26, -0.80, 0.62, -0.35]), body, 0.8)
			_fill(_pts(c, k, [0.06, -0.40, 0.04, -1.80, 0.28, -1.34, 0.17, -1.30, 0.44, -0.84, 0.26, -0.80, 0.58, -0.38]), body.darkened(0.28))
		"dead":
			_line(_pts(c, k, [0.0, 0.0, 0.05, -0.7, -0.1, -1.5]), 1.1)
			_line(_pts(c, k, [0.04, -0.7, 0.5, -1.25, 0.55, -1.5]), 0.8)
			_line(_pts(c, k, [0.0, -1.0, -0.5, -1.4]), 0.8)
		_:
			var col: Color = Color(0.86, 0.56, 0.22) if kind == "gold" else GREEN.lerp(DEEP, _rng.randf() * 0.75)
			draw_line(c, c + Vector2(0, -k * 0.7), INK, pen * 1.2)
			# a crown made of lobes
			var pts := PackedVector2Array()
			var o := c + Vector2(0, -k * 1.15)
			var lobes: int = 5 + _rng.randi() % 2
			var ph: float = _rng.randf() * TAU
			for i in lobes * 3:
				var a: float = TAU * i / (lobes * 3.0) + ph
				var rr: float = k * (0.86 if i % 3 != 0 else 0.68)
				pts.append(o + Vector2(cos(a) * rr, sin(a) * rr * 0.86))
			_shape(pts, col, 0.8)
			var shade := PackedVector2Array()
			for i in 9:
				var a: float = -0.55 + i / 8.0 * 2.5
				shade.append(o + Vector2(cos(a) * k * 0.70, sin(a) * k * 0.60))
			shade.append(o + Vector2(0.02, 0.18) * k)
			_fill(shade, Color(col.darkened(0.30), 0.85))
			draw_arc(o + Vector2(-0.22, -0.18) * k, k * 0.24, PI * 0.95, PI * 1.75, 5, Color(INK, 0.55), pen * 0.55, true)


# ---------------------------------------------------------------- bits of building

func _house(c: Vector2, w: float, h: float, roof: Color, wall: Color = PALE) -> void:
	var k: float = s
	# a gable end and one long side, seen a little from above
	_shape(_pts(c, k, [-w * 0.5, 0, -w * 0.5, -h * 0.5, -w * 0.18, -h, w * 0.02, -h * 0.5, w * 0.02, 0]), wall, 0.75)
	_shape(_pts(c, k, [w * 0.02, 0, w * 0.02, -h * 0.5, w * 0.5, -h * 0.5, w * 0.5, 0]), wall.darkened(0.14), 0.75)
	_shape(_pts(c, k, [-w * 0.18, -h * 1.03, w * 0.34, -h * 1.03, w * 0.56, -h * 0.46, w * 0.04, -h * 0.46]), roof, 0.75)
	draw_line(c + Vector2(-w * 0.24, 0) * k, c + Vector2(-w * 0.24, -h * 0.30) * k, INK, pen * 1.3)


func _hut(c: Vector2, r: float) -> void:
	var k: float = s
	_shape(_pts(c, k, [-r * 0.7, 0, -r * 0.7, -r * 0.7, r * 0.7, -r * 0.7, r * 0.7, 0, 0, r * 0.16]), PALE, 0.75)
	_shape(_pts(c, k, [-r * 1.08, -r * 0.55, -r * 0.5, -r * 1.25, 0, -r * 1.75, r * 0.5, -r * 1.25, r * 1.08, -r * 0.55, 0, -r * 0.36]), Color(0.82, 0.62, 0.30), 0.8)
	_fill(_pts(c, k, [r * 0.12, -r * 0.45, r * 0.10, -r * 1.55, r * 0.5, -r * 1.22, r * 0.98, -r * 0.58]), Color(0.64, 0.44, 0.20))
	_fill(_pts(c, k, [-r * 0.22, r * 0.08, -r * 0.22, -r * 0.30, r * 0.10, -r * 0.30, r * 0.10, r * 0.10]), INK)


func _tower(c: Vector2, w: float, h: float, col: Color, roof: Variant = null) -> void:
	var k: float = s
	_shape(_pts(c, k, [-w * 0.56, 0, -w * 0.5, -h, w * 0.5, -h, w * 0.56, 0, 0, w * 0.14]), col, 0.85)
	_fill(_pts(c, k, [w * 0.12, w * 0.08, w * 0.10, -h * 0.98, w * 0.46, -h * 0.98, w * 0.52, 0]), col.darkened(0.22))
	draw_line(c + Vector2(-w * 0.14, -h * 0.72) * k, c + Vector2(-w * 0.14, -h * 0.56) * k, INK, pen * 1.3)
	if roof != null:
		_shape(_pts(c, k, [-w * 0.74, -h, 0, -h - w * 1.25, w * 0.74, -h, 0, -h + w * 0.18]), roof, 0.85)
	else:
		_shape(_pts(c, k, [-w * 0.66, -h, -w * 0.66, -h - w * 0.36, -w * 0.34, -h - w * 0.36, -w * 0.34, -h - w * 0.14, -w * 0.12, -h - w * 0.14, -w * 0.12, -h - w * 0.36, w * 0.18, -h - w * 0.36, w * 0.18, -h - w * 0.14, w * 0.40, -h - w * 0.14, w * 0.40, -h - w * 0.36, w * 0.66, -h - w * 0.36, w * 0.66, -h]), col, 0.8)


func _arch(c: Vector2, w: float, h: float, col: Color, dark: Color = Color(0.20, 0.12, 0.10)) -> void:
	var outer := PackedVector2Array([c + Vector2(-w, 0) * s])
	var inner := PackedVector2Array([c + Vector2(-w * 0.55, 0) * s])
	for i in 11:
		var a: float = PI + PI * i / 10.0
		outer.append(c + Vector2(cos(a) * w, -h + w + sin(a) * w) * s)
		inner.append(c + Vector2(cos(a) * w * 0.55, -h + w + sin(a) * w * 0.60) * s)
	outer.append(c + Vector2(w, 0) * s)
	inner.append(c + Vector2(w * 0.55, 0) * s)
	_shape(outer, col, 1.0)
	_shape(inner, dark, 0.8)


func _bird(c: Vector2, w: float) -> void:
	_line(_pts(c, s, [-w, -w * 0.3, -w * 0.5, -w * 0.6, 0, 0, w * 0.5, -w * 0.6, w, -w * 0.3]), 0.8)


# ---------------------------------------------------------------- the whole drawing

func _draw() -> void:
	var t0: int = Time.get_ticks_usec()
	MapLand.ensure()
	_things = _surveyed()
	_gorge()
	_brook()
	_roads()
	_farmland()
	_fen()
	for t: Array in _things:
		var c: Vector2 = at(t[2])
		var k: float = float(t[3]) * s
		match str(t[1]):
			"mountain":
				var burnt: float = clampf(1.0 - (t[2] as Vector2).distance_to(Vector2(0, -190)) / 110.0, 0.0, 1.0)
				_mountain(c, k, t[4], Color(0.83, 0.74, 0.60).lerp(Color(0.62, 0.50, 0.44), burnt * 0.8), float(t[3]) > 12.5 and burnt < 0.35)
			"hill":
				_hill(c, k, t[4], Color(0.82, 0.77, 0.52) if (t[2] as Vector2).x > -205.0 else Color(0.78, 0.74, 0.47))
			"dune":
				_dune(c, k)
			_:
				_tree(c, k, t[4], str(t[1]))
	_places()
	ms = (Time.get_ticks_usec() - t0) / 1000.0


func _gorge() -> void:
	# from the hills to the Ashlands: a crack with its strata hatched on the shaded side
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	for i in 34:
		var f: float = i / 33.0
		var y: float = lerpf(-56.0, 62.0, f)
		var x: float = -200.0 + sin(y * 0.11) * 3.2 + sin(y * 0.31) * 1.2
		var w: float = 4.4 * pow(sin(f * PI), 0.45) + 0.3
		l.append(at(Vector2(x - w + sin(y * 1.7) * 0.7, y)))
		r.append(at(Vector2(x + w + sin(y * 1.3 + 2.0) * 0.7, y)))
	var all := l.duplicate()
	for i in range(r.size() - 1, -1, -1):
		all.append(r[i])
	_fill(all, Color(0.42, 0.33, 0.28))
	var river := PackedVector2Array()
	for i in l.size():
		river.append(l[i].lerp(r[i], 0.62))
	_line(river, 2.2, WATER)
	for i in range(1, l.size() - 1):
		draw_line(l[i], l[i].lerp(r[i], 0.45) + Vector2(0, 2.0 * s), Color(INK, 0.85), pen * 0.8, true)
		draw_line(r[i], r[i] + Vector2(1.9 * s, 0.7 * s), Color(INK, 0.55), pen * 0.6, true)
	_line(l, 1.5)
	_line(r, 1.2)


func _brook() -> void:
	var pts := PackedVector2Array()
	for i in 90:
		var p: Vector2 = FieldLand.stream_point(i / 89.0) / 3.0
		pts.append(at(p + Vector2(sin(i * 0.55) * 0.9, 0)))
	for i in pts.size() - 1:
		draw_line(pts[i], pts[i + 1], INK, (0.9 + i * 0.012) * s + pen * 1.6, true)
	for i in pts.size() - 1:
		draw_line(pts[i], pts[i + 1], WATER, (0.9 + i * 0.012) * s, true)


func _roads() -> void:
	for r in FieldLand.ROAD_DEFS.size():
		var pts := PackedVector2Array()
		for q: Vector2 in FieldLand.roads[r]:
			if absf(q.x) < 520.0 and q.y > FieldLand.PASS_Z - 50.0:
				pts.append(at(q / 3.0))
		_road(pts, float(FieldLand.ROAD_DEFS[r][2]))
	# home: from the plaza to the bridge, up through Northvale; and out of the pass to the mountain town; the track in the ash
	var lane := func(list: Array, strength: float) -> void:
		var curve := PackedVector2Array()
		for i in list.size() - 1:
			var a: Vector2 = list[i]
			var b: Vector2 = list[i + 1]
			for k in 8:
				var f: float = k / 8.0
				curve.append(at(a.lerp(b, f) + (b - a).normalized().orthogonal() * sin(f * PI) * (1.4 if i % 2 else -1.4)))
		curve.append(at(list[list.size() - 1]))
		_road(curve, strength)
	lane.call([Vector2(-250, 2), Vector2(-228, 1), Vector2(-206, 0)], 1.0)
	lane.call([Vector2(-194, 0), Vector2(-176, 0), Vector2(-158, 0)], 1.0)
	lane.call([Vector2(-250, -4), Vector2(-248, -34), Vector2(-250, -64), Vector2(-252, -96), Vector2(-249, -124), Vector2(-250, -146)], 0.9)
	lane.call([Vector2(0, -134), Vector2(7, -143), Vector2(-9, -150), Vector2(2, -158), Vector2(-7, -170), Vector2(4, -178), Vector2(0, -186)], 0.8)
	lane.call([Vector2(127, 0), Vector2(136, 1), Vector2(146, 0)], 1.0)
	lane.call([Vector2(128, 128), Vector2(140, 138), Vector2(150, 150), Vector2(160, 160)], 0.6)
	lane.call([Vector2(-158, 100), Vector2(-178, 110), Vector2(-196, 121), Vector2(-212, 127), Vector2(-227, 141)], 0.6)


## A made road is two lines with pale dust between them; a track is a row of dashes.
func _road(pts: PackedVector2Array, strength: float) -> void:
	if pts.size() < 2:
		return
	if strength >= 1.0:
		_line(pts, 0.0 + (1.5 * s + pen * 1.7) / pen, Color(INK, 0.85))
		_line(pts, 1.5 * s / pen, Color(0.95, 0.87, 0.68))
		return
	var run := 0.0
	var dash: float = 2.7 * s if strength > 0.7 else 1.5 * s
	var on := true
	var from: Vector2 = pts[0]
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var left: float = a.distance_to(b)
		while left > 0.001:
			var take: float = minf(left, dash * (1.0 if on else 0.62) - run)
			a = a.move_toward(b, take)
			left -= take
			run += take
			if run >= dash * (1.0 if on else 0.62) - 0.001:
				if on:
					draw_line(from, a, Color(PALE, 0.8), pen * 3.0)
					draw_line(from, a, Color(0.45, 0.24, 0.12, 0.95), pen * (1.4 if strength > 0.7 else 1.1), true)
				on = not on
				run = 0.0
				from = a


func _farmland() -> void:
	var o: Vector2 = FieldLand.FARM / 3.0
	var u := Vector2(0.94, 0.34)
	var v := Vector2(-0.34, 0.94)
	var n := 0
	for j in range(-2, 3):
		for i in range(-1, 4):
			var c: Vector2 = o + u * (i * 11.5 + 4.0) + v * (j * 14.0 + 5.0)
			n += 1
			if FieldLand.farmland_at(c.x * 3.0, c.y * 3.0).x < 0.5 or c.distance_to(o) < 13.0:
				continue
			var a: Vector2 = u * 4.7
			var b: Vector2 = v * 5.8
			_shape(PackedVector2Array([at(c - a - b), at(c + a - b * 0.94), at(c + a * 0.96 + b), at(c - a + b * 0.95)]), [Color(0.91, 0.77, 0.38), Color(0.68, 0.54, 0.34), Color(0.72, 0.72, 0.40)][n % 3], 0.65)
			for k in 4:
				var f: float = -0.6 + k * 0.4
				draw_line(at(c + a * f - b * 0.8), at(c + a * f + b * 0.8), Color(INK, 0.38), pen * 0.55, true)


func _fen() -> void:
	for i in 58:
		var p := Vector2(-88.0 + fposmod(i * 47.3, 176.0), 100.0 + fposmod(i * 19.7, 42.0))
		if FieldLand.fen_at(p.x * 3.0, p.y * 3.0) < 0.35 or MapLand.sea(p) > -2.5 or not _clear(p) or not _off_road(p, 2.0):
			continue
		var c: Vector2 = at(p)
		for k in 4:
			var x: float = (k - 1.5) * 0.8
			draw_line(c + Vector2(x, 0) * s, c + Vector2(x * 1.7, -2.6 + absf(x) * 0.5) * s, Color(0.27, 0.34, 0.17), pen * 0.75, true)
		draw_line(c + Vector2(-2.6, 0.5) * s, c + Vector2(2.6, 0.5) * s, Color(INK, 0.45), pen * 0.6, true)


# ---------------------------------------------------------------- a picture for every place

func _places() -> void:
	_hearthvale()
	_northvale()
	_the_field()
	_keep()
	_mountain_road()
	_canyon()
	_sunreach()
	_nestwood()
	_ashlands()
	_far_shore()


func _hearthvale() -> void:
	# the bridge, with its middle gone
	for sx: float in [-1.0, 1.0]:
		var c: Vector2 = at(Vector2(-200.5 + sx * 5.4, 0))
		_shape(_pts(c, s, [-1.9, -1.5, 1.6 - 0.8 * sx, -1.4, 1.9 + 0.6 * sx, 1.2, -1.9, 1.5]), WOOD.lightened(0.2), 0.8)
		draw_line(c + Vector2(-0.6, -1.5) * s, c + Vector2(-0.6, 1.5) * s, INK, pen * 0.6)
		draw_line(c + Vector2(0.7, -1.5) * s, c + Vector2(0.7, 1.4) * s, INK, pen * 0.6)
	# the shrine on its hill
	var h: Vector2 = at(Vector2(-282, -22))
	_hill(h, 8.0 * s, 3, Color(0.78, 0.76, 0.47))
	for i in 3:
		_shape(_pts(h + Vector2(-2.6 + i * 2.6, -4.2) * s, s, [-0.5, 0, -0.45, -3.6, 0.45, -3.6, 0.5, 0]), STONE, 0.7)
	_shape(_pts(h + Vector2(0, -7.7) * s, s, [-3.9, 0, -3.4, -1.1, 3.4, -1.1, 3.9, 0]), STONE.lightened(0.1), 0.8)
	# the pond, the ring of huts, and the great tree over all of it
	_shape(_oval(at(Vector2(-229, 17)), 5.2 * s, 3.2 * s, 0.08, 1.0), WATER, 0.8)
	for e: Vector2 in [Vector2(-231, -13), Vector2(-271, -3)]:
		_hut(at(e), 3.3)
	var c: Vector2 = at(Vector2(-250, -9))
	_shape(_pts(c, s, [-3.6, 4.0, -1.7, 1.4, -1.5, -5.0, -4.2, -9.0, -3.2, -9.4, -0.6, -6.6, 0.3, -11.0, 1.2, -6.8, 3.8, -9.6, 4.4, -8.8, 1.8, -4.8, 1.9, 1.4, 4.0, 4.0, 1.6, 3.0, 0.2, 4.6, -1.4, 3.0]), WOOD, 0.9)
	for e: Array in [[-6.2, -10.0, 5.4], [6.4, -10.2, 5.6], [0.0, -10.6, 6.0], [-3.8, -14.6, 5.2], [4.0, -15.0, 5.0], [0.2, -18.4, 4.4]]:
		_tree(c + Vector2(e[0], e[1] + float(e[2]) * 1.0) * s, float(e[2]) * s, int(float(e[0]) * 10.0) + 90, "gold")
	for e: Vector2 in [Vector2(-264, 11), Vector2(-236, 7), Vector2(-257, 24), Vector2(-241, 23)]:
		_hut(at(e), 3.5)


func _northvale() -> void:
	# the hermit's stones
	for i in 6:
		var a: float = TAU * i / 6.0
		_shape(_oval(at(Vector2(-272, -131) + Vector2(cos(a) * 4.2, sin(a) * 2.6)), 0.9 * s, 1.3 * s, 0.1, i, 9), STONE, 0.7)
	# the Sanctum's gate in the hillside
	var c: Vector2 = at(Vector2(-250, -150))
	_mountain(c + Vector2(0, 1.0) * s, 12.0 * s, 44, Color(0.80, 0.72, 0.56), false)
	_arch(at(Vector2(-250, -148)), 4.4, 8.0, STONE, Color(0.60, 0.22, 0.10))
	_flame(at(Vector2(-250, -149.5)), 2.3)
	for sx: float in [-1.0, 1.0]:
		_tower(at(Vector2(-250 + sx * 7.0, -147)), 1.8, 5.0, STONE)


func _the_field() -> void:
	# the Sunstone Circle
	for k in 9:
		var a: float = TAU * k / 9.0 - 0.3
		var p: Vector2 = at(Vector2(cos(a) * 9.0, sin(a) * 6.0))
		_shape(_pts(p, s, [-0.9, 0.3, -0.8, -3.4, 0.1, -3.9, 0.8, -3.2, 0.9, 0.3]), STONE, 0.8)
		draw_line(p + Vector2(0.35, 0.1) * s, p + Vector2(0.35, -3.1) * s, Color(INK, 0.5), pen * 0.7)
	_shape(_pts(at(Vector2(0, 0.6)), s, [0, -3.6, 1.7, -0.9, 0, 1.4, -1.7, -0.9]), GOLD, 0.9)
	# Heron's Watch, the dock, the island and the shrine under it
	var w: Vector2 = at(FieldLand.TOWER / 3.0)
	_tower(w, 3.4, 9.5, STONE, Color(0.62, 0.42, 0.26))
	_flame(w + Vector2(0, -15.4) * s, 1.5)
	_line(_pts(at(Vector2(0.6, 119.6)), s, [0, 0, 0.4, 5.0]), 2.6, WOOD.darkened(0.2))
	var i_: Vector2 = at(FieldLand.ISLE / 3.0)
	_shape(_pts(i_, s, [-3.6, 1.2, -2.8, -1.7, -0.6, -2.5, 1.9, -2.2, 3.5, 1.0, 1.0, 2.1, -1.6, 2.0]), Color(0.78, 0.74, 0.52), 0.9)
	_arch(i_ + Vector2(0, 0.7) * s, 1.7, 3.6, STONE, Color(0.16, 0.34, 0.42))
	# Kite Hill and the Needle
	var k_: Vector2 = at(Vector2(-80, 74))
	_hill(k_, 11.0 * s, 9, Color(0.90, 0.81, 0.48))
	_shape(_pts(at(Vector2(-91, 74)), s, [-1.3, 0, -0.9, -6.0, 0.3, -8.4, 1.0, -5.4, 1.5, 0]), STONE, 0.9)
	var kite: Vector2 = k_ + Vector2(8.0, -15.0) * s
	_line(PackedVector2Array([k_ + Vector2(0, -6.6) * s, k_ + Vector2(5.4, -9.4) * s, kite]), 0.6)
	_shape(_pts(kite, s, [0, -3.0, 2.2, 0, 0, 3.4, -2.2, 0]), RED, 0.85)
	_line(_pts(kite, s, [0, 3.4, 1.2, 5.0, 0.4, 6.4, 1.8, 7.6]), 0.7)
	# Millbrook Farm: the windmill, the barn, a stack
	var m: Vector2 = at(Vector2(91, -42))
	_house(at(Vector2(101, -39.5)), 7.0, 5.2, RED)
	_tower(m, 4.2, 7.6, PALE, WOOD)
	var hub: Vector2 = m + Vector2(0, -8.4) * s
	for q in 4:
		var a: float = 0.55 + q * PI * 0.5
		var d := Vector2(cos(a), sin(a))
		var e: Vector2 = d.orthogonal()
		_shape(PackedVector2Array([hub + d * 1.0 * s, hub + d * 6.4 * s, hub + (d * 6.4 + e * 1.7) * s, hub + (d * 1.8 + e * 1.4) * s]), PALE, 0.65)
	draw_circle(hub, 0.8 * s, INK)
	_shape(_pts(at(Vector2(82.5, -38)), s, [-2.0, 0, -1.8, -2.0, 0, -3.3, 1.8, -2.0, 2.0, 0]), GOLD.lerp(WOOD, 0.25), 0.75)
	# the Millbrook bridge, the Reed Bridge
	for b: Vector2 in [FieldLand.BRIDGE / 3.0, FieldLand.FOOTBRIDGE / 3.0]:
		var c: Vector2 = at(b)
		_shape(_pts(c, s, [-3.2, -1.1, 0, -2.0, 3.2, -1.1, 3.2, 1.2, 0, 0.4, -3.2, 1.2]), STONE, 0.85)
	# Tansy's ranch
	var r: Vector2 = at(FieldLand.RANCH / 3.0)
	_line(_pts(r, s, [-6.0, 2.6, 6.2, 3.0, 6.6, -2.6, -5.6, -3.0, -6.0, 2.6]), 0.9, WOOD.darkened(0.3))
	for q in 5:
		draw_line(r + Vector2(-5.8 + q * 3.0, 1.6) * s, r + Vector2(-5.8 + q * 3.0, 3.8) * s, INK, pen * 0.8)
	_house(r + Vector2(0.4, 1.0) * s, 5.6, 4.2, WOOD)
	# Tolle's old gate in the south-west, half sunk in ash
	_arch(at(Vector2(-157, 101)), 2.4, 5.0, STONE.darkened(0.12))


func _keep() -> void:
	var c: Vector2 = at(Vector2(-95, -91))
	var soot := Color(0.40, 0.35, 0.34)
	_hill(c + Vector2(0, 2.0) * s, 15.0 * s, 21, Color(0.66, 0.60, 0.48))
	_tower(c + Vector2(-7.6, -5.0) * s, 4.0, 8.0, soot)
	_shape(_pts(c, s, [-6.4, -3.0, -6.2, -9.4, -4.6, -10.6, -3.2, -9.0, -1.4, -9.4, -0.4, -12.6, 1.6, -11.6, 2.4, -9.2, 4.4, -9.6, 6.0, -8.0, 6.4, -3.0]), soot.lightened(0.08), 0.95)
	_tower(c + Vector2(7.6, -4.4) * s, 4.4, 11.6, soot)
	# (its top went with the roof)
	_shape(_pts(c + Vector2(7.6, -16.2) * s, s, [-2.3, 0.4, -1.7, -2.2, -0.4, -0.8, 0.5, -3.0, 1.3, -0.6, 2.4, 0.4]), soot, 0.8)
	_arch(c + Vector2(0, -2.6) * s, 2.4, 4.6, soot.darkened(0.15), Color(0.12, 0.07, 0.07))
	_shape(_pts(c + Vector2(-3.8, -6.0) * s, s, [-0.6, 0, -0.6, -1.4, 0, -2.0, 0.6, -1.4, 0.6, 0]), GOLD, 0.7)
	for e: Array in [[-13.5, 0.0], [12.8, 1.0]]:
		_tree(c + Vector2(e[0], e[1]) * s, 3.4 * s, 4, "dead")


func _mountain_road() -> void:
	# Mount Pyre itself
	var c: Vector2 = at(Vector2(0, -170))
	var k: float = s
	var body := Color(0.63, 0.49, 0.42)
	var l := _pts(c, k, [-38, 0, -31, -6, -27, -13, -20, -19, -17, -27, -11, -35, -9, -42, -6.4, -47])
	var r := _pts(c, k, [6.8, -46, 9, -40, 14, -33, 17, -25, 23, -18, 28, -10, 34, -5, 39, 0])
	var rim := _pts(c, k, [-6.4, -47, -3.4, -45.2, -0.4, -46.2, 3.0, -44.8, 6.8, -46])
	var whole := l.duplicate()
	whole.append_array(rim.slice(1, 4))
	whole.append_array(r)
	_fade(whole, body, c.y, 13.0 * k)
	var spine := _pts(c, k, [2.4, -45, 4.0, -38, 1.4, -31, 5.6, -23, 2.8, -15, 8.0, -7, 6.0, 0])
	var dark := spine.duplicate()
	for i in range(r.size() - 1, -1, -1):
		dark.append(r[i])
	_fade(dark, body.darkened(0.26), c.y, 13.0 * k)
	for i in 15:
		var f: float = (i + 0.4) / 15.0
		var a := c + Vector2(lerpf(4.6, 9.0, f), lerpf(-42, -3, f)) * k
		draw_line(a, a + Vector2(lerpf(3.0, 15.0, f), lerpf(3.4, 5.0, f)) * k, Color(INK, 0.58), pen * 0.75, true)
	for i in 9:
		var f: float = (i + 0.5) / 9.0
		var a := c + Vector2(lerpf(-7.0, -22.0, f), lerpf(-40, -5, f)) * k
		draw_line(a, a + Vector2(-2.2, 3.4) * k, Color(INK, 0.42), pen * 0.65, true)
	# what comes down it, when it is awake
	_shape(_pts(c, k, [-5.6, -46.6, -3.4, -45.2, -0.4, -46.2, 3.0, -44.8, 6.0, -45.8, 3.8, -40.0, 4.6, -34.0, 2.2, -29.0, 1.2, -35.0, -1.0, -38.0, -1.8, -42.0]), Color(0.93, 0.42, 0.13), 0.8)
	_fill(_pts(c, k, [-3.6, -45.2, -0.4, -45.4, 2.4, -44.2, 2.8, -39.6, 2.9, -34.0, 1.2, -39.0, -0.6, -42.0]), GOLD)
	_line(l, 1.6)
	_line(r, 1.8)
	_line(rim, 1.2)
	_line(spine.slice(1), 0.8, Color(INK, 0.6))
	# its smoke
	for e: Array in [[3.0, -51.5, 3.2], [7.6, -55.6, 4.2], [14.0, -58.4, 5.0], [22.0, -59.4, 4.2], [28.6, -58.0, 2.8]]:
		var p: Vector2 = c + Vector2(e[0], e[1]) * k
		_shape(_oval(p, float(e[2]) * k, float(e[2]) * 0.72 * k, 0.10, float(e[0]), 18), Color(0.80, 0.74, 0.66), 0.85)
		draw_arc(p + Vector2(0.2, 0.1) * float(e[2]) * k, float(e[2]) * 0.45 * k, 0.2, PI * 1.1, 8, Color(INK, 0.5), pen * 0.6, true)
	# the crater she can walk into, the old workings
	_shape(_oval(c + Vector2(-18, -13) * k, 5.2 * k, 2.6 * k, 0.08, 2.0), Color(0.36, 0.26, 0.24), 0.9)
	_fill(_oval(c + Vector2(-17.6, -12.4) * k, 3.4 * k, 1.4 * k, 0.08, 1.0, 14), Color(0.90, 0.46, 0.16))
	_arch(at(Vector2(-10, -150)), 2.4, 4.8, WOOD)
	# the Forge's door
	_arch(at(Vector2(0, -183)), 4.2, 8.4, SLATE, Color(0.82, 0.30, 0.08))
	_flame(at(Vector2(0, -184.4)), 2.2)
	# Cinderford
	for e: Array in [[-14.0, -161.0, 5.4], [12.5, -160.5, 5.6], [-7.0, -157.5, 5.2], [5.6, -157.0, 5.4]]:
		var h: Vector2 = at(Vector2(e[0], e[1]))
		_shape(_pts(h + Vector2(1.3, -3.2) * s, s, [-0.5, 0, -0.5, -3.2, 0.5, -3.2, 0.5, 0]), RED.darkened(0.2), 0.65)
		_house(h, float(e[2]), 4.2, SLATE)
	# the slide across the pass
	if not GameState.flag("pyre_open"):
		for i in 6:
			_shape(_oval(at(Vector2(-4.0 + i * 1.7, -127.0 - (i % 2) * 1.8)), 1.5 * s, 1.2 * s, 0.14, i * 1.7, 10), STONE.darkened(0.15), 0.8)


func _flame(c: Vector2, r: float) -> void:
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in 18:
		var t: float = TAU * (i + 0.5) / 18.0
		var v := Vector2(sin(t) * pow(sin(t * 0.5), 1.5) * r * 0.9, -cos(t) * r) * s
		a.append(c + v)
		b.append(c + Vector2(0, r * 0.3) * s + v * 0.55)
	_shape(a, Color(0.86, 0.30, 0.08), 0.7)
	_fill(b, GOLD)


func _canyon() -> void:
	# two walls and what is left of the sky between them
	var o: Vector2 = at(Vector2(85, -118))
	for sx: float in [-1.0, 1.0]:
		var wall := _pts(o, s, [sx * 3.0, 0, sx * 4.4, -7, sx * 3.4, -14, sx * 5.0, -22, sx * 8.0, -25, sx * 12.5, -22, sx * 14.5, -12, sx * 13.0, -3, sx * 9.0, 1.4])
		_shape(wall, Color(0.84, 0.60, 0.42) if sx < 0.0 else Color(0.68, 0.45, 0.33), 1.1)
		for i in 5:
			var y: float = -3.5 - i * 4.0
			_line(_pts(o, s, [sx * 4.2, y, sx * 7.4, y - 0.9, sx * 12.4, y + 0.4]), 0.6, Color(INK, 0.55))
	_line(_pts(o, s, [0, 1, -0.6, -8, 0.8, -15, 0, -22]), 2.4, WATER)
	# the wind out of it
	for i in 3:
		_line(_pts(o + Vector2(-4.0 + i * 4.0, 5.6 + (i % 2) * 1.8) * s, s, [-0.4, -2.2, 0.6, -0.6, 0.2, 0.9, -1.0, 0.9, -0.9, -0.2]), 0.8, Color(INK, 0.7))
	# the camp: a tent and three kites; the garden on its ledge
	_shape(_pts(o + Vector2(-9.0, -4.0) * s, s, [-3.2, 0, 0, -4.2, 3.2, 0, 0, 0.8]), RED, 0.8)
	_line(_pts(o + Vector2(-9.0, -4.0) * s, s, [0, -4.2, -0.3, 0.6]), 0.8)
	for e: Array in [[-13.0, -14.0], [-7.0, -30.0], [12.0, -29.0]]:
		_shape(_pts(o + Vector2(e[0], e[1]) * s, s, [0, -2.0, 1.5, 0, 0, 2.3, -1.5, 0]), [RED, GOLD, Color(0.42, 0.56, 0.60)][int(absf(float(e[0]))) % 3], 0.7)
	for i in 3:
		_tree(o + Vector2(7.6 + i * 2.2, -8.0 - i * 0.4) * s, 1.9 * s, i + 7, "round")
	# the Aerie: a spire like a folded wing, pierced for the wind
	var a: Vector2 = at(Vector2(85, -141))
	_shape(_pts(a, s, [-6.0, 1.0, -5.2, -8, -6.6, -12, -4.0, -17, -3.4, -23, -0.6, -29, 0.6, -22, 3.6, -25, 3.6, -16, 6.4, -17, 5.4, -8, 6.4, 1.0]), Color(0.86, 0.80, 0.68), 1.1)
	_fill(_pts(a, s, [1.0, 1.0, 1.8, -10, 0.8, -21, 3.4, -24, 3.4, -15.6, 6.0, -16.4, 5.0, -8, 6.0, 1.0]), Color(0.66, 0.57, 0.48))
	for e: Array in [[-2.0, -9.0], [-1.4, -15.6], [3.2, -7.4]]:
		_shape(_oval(a + Vector2(e[0], e[1]) * s, 0.9 * s, 1.6 * s, 0.05, 0.0, 12), Color(0.24, 0.22, 0.26), 0.7)
	_arch(a + Vector2(0, 1.0) * s, 2.0, 4.6, STONE)


func _sunreach() -> void:
	var c := Vector2(188, 0)
	# the ground inside, the far wall, the town, the near wall
	_fill(_oval(at(c), 38.0 * s, 27.0 * s, 0.02, 1.0, 40), Color(0.91, 0.83, 0.64))
	_wall(c, PI, TAU)
	for e: Array in [[-14, -17, 7, 5, 0], [0, -19, 7, 5, 1], [15, -16, 7.4, 5.4, 0], [-26, -7, 7, 5, 1], [25, -8, 7, 5, 0], [-9, -8, 6.4, 5, 2], [12, -6.6, 6.6, 5, 1], [-29, 4, 7, 5.2, 0], [28.5, 4, 7, 5, 2], [-17, 3.4, 7, 5.4, 1], [17, 5, 7.2, 5.4, 0]]:
		_house(at(c + Vector2(e[0], e[1])), float(e[2]), float(e[3]), [RED, Color(0.82, 0.44, 0.24), SLATE][int(e[4])])
	# the Dawnbell's tower, and the barred stair beside it
	var b: Vector2 = at(c + Vector2(0, -9.0))
	_tower(b, 5.4, 19.0, STONE.lightened(0.12), GOLD)
	_shape(_pts(b + Vector2(0, -14.6) * s, s, [-1.3, 1.6, -0.9, -0.4, 0, -1.3, 0.9, -0.4, 1.3, 1.6]), GOLD.darkened(0.15), 0.7)
	_arch(at(Vector2(173.5, -12.6)), 2.2, 4.4, SLATE)
	# the square: the fountain
	_shape(_oval(at(c + Vector2(0, 2.0)), 4.2 * s, 2.4 * s, 0.02, 0.0), WATER, 0.9)
	for e: Array in [[-20, 14, 7, 5.2, 0], [-6, 15.5, 7, 5.2, 1], [8, 15, 7, 5.2, 0], [21, 13.6, 7, 5, 2]]:
		_house(at(c + Vector2(e[0], e[1])), float(e[2]), float(e[3]), [RED, Color(0.82, 0.44, 0.24), SLATE][int(e[4])])
	_wall(c, 0.0, PI)
	_arch(at(Vector2(150, 2.4)), 3.6, 8.6, STONE, Color(0.36, 0.22, 0.13))


func _wall(c: Vector2, a0: float, a1: float) -> void:
	var top := PackedVector2Array()
	var foot := PackedVector2Array()
	for i in 27:
		var a: float = lerpf(a0, a1, i / 26.0)
		var p := Vector2(cos(a) * 38.0, sin(a) * 27.0)
		foot.append(at(c + p))
		top.append(at(c + p + Vector2(0, -4.4)))
	var all := top.duplicate()
	for i in range(foot.size() - 1, -1, -1):
		all.append(foot[i])
	_fill(all, STONE if a0 > 0.0 else STONE.lightened(0.14))
	_line(top, 1.1)
	_line(foot, 1.2)
	for i in range(0, 26):
		var m: Vector2 = top[i].lerp(top[i + 1], 0.5)
		draw_line(m, m + Vector2(0, -1.0 * s), INK, pen * 1.5)
		if i % 2 == 0:
			var q: Vector2 = top[i].lerp(foot[i], 0.5)
			draw_line(q, q.lerp(top[i + 1].lerp(foot[i + 1], 0.5), 0.6), Color(INK, 0.4), pen * 0.6, true)
	for i in 5:
		var a: float = lerpf(a0, a1, i / 4.0)
		if absf(cos(a)) > 0.99 and a0 < 0.1:
			continue
		_tower(at(c + Vector2(cos(a) * 38.0, sin(a) * 27.0)), 4.0, 7.4, STONE)


func _nestwood() -> void:
	# Highbough: houses up in the leaves, and the bridge between them
	var c: Vector2 = at(Vector2(151, 152))
	for e: Vector2 in [Vector2(-5.0, 0), Vector2(4.6, -1.2)]:
		var p: Vector2 = c + e * s
		_shape(_pts(p, s, [-1.0, 3.0, -0.7, -5.0, 0.7, -5.0, 1.0, 3.0]), WOOD, 0.8)
		_shape(_oval(p + Vector2(0, -8.6) * s, 4.4 * s, 3.6 * s, 0.10, e.x, 20), DEEP, 0.9)
		_hut(p + Vector2(0, -3.8) * s, 2.0)
	_line(PackedVector2Array([c + Vector2(-3.2, -3.6) * s, c + Vector2(0, -2.6) * s, c + Vector2(2.8, -4.6) * s]), 1.1, WOOD.darkened(0.3))
	# the Mother Tree
	var m: Vector2 = at(Vector2(165, 171))
	_shape(_pts(m, s, [-7.6, 3.4, -4.0, 0.4, -3.4, -8.0, -7.0, -13.0, -5.6, -13.8, -1.8, -10.0, 0.0, -16.0, 1.8, -10.4, 6.0, -14.0, 7.2, -13.0, 3.6, -8.0, 4.2, 0.4, 8.0, 3.4, 3.4, 2.4, 0.6, 4.2, -3.0, 2.4]), WOOD.darkened(0.06), 1.0)
	_shape(_pts(m, s, [-1.7, 2.6, -1.7, -2.0, 0, -4.0, 1.7, -2.0, 1.7, 2.6]), Color(0.16, 0.09, 0.07), 0.8)
	for e: Array in [[-9.6, -13.0, 6.2], [9.8, -13.4, 6.4], [0, -14.0, 7.0], [-5.6, -19.4, 6.4], [6.0, -19.8, 6.4], [0.2, -24.0, 5.8]]:
		_tree(m + Vector2(e[0], float(e[1]) + float(e[2])) * s, float(e[2]) * s, int(float(e[0]) * 7.0) + 200, "round")


func _ashlands() -> void:
	# Lamp Row: what is left of a street
	for i in 4:
		var p: Vector2 = at(Vector2(-220.0 + i * 5.4, 122.0 - (i % 2) * 0.8))
		_shape(_pts(p, s, [-2.2, 0, -2.2, -3.6, -0.4, -5.6 + (i % 2), 1.0, -3.8, 2.2, -4.0, 2.2, 0]), Color(0.66, 0.59, 0.54), 0.8)
		_fill(_pts(p, s, [-0.6, 0, -0.6, -1.9, 0.5, -1.9, 0.5, 0]), INK)
	for i in 4:
		var p: Vector2 = at(Vector2(-218.0 + i * 5.4, 128.4))
		draw_line(p, p + Vector2(0, -4.0) * s, INK, pen * 0.9, true)
		draw_circle(p + Vector2(0, -4.6) * s, 0.8 * s, INK, true, -1.0, true)
		draw_circle(p + Vector2(0, -4.6) * s, 0.5 * s, GOLD, true, -1.0, true)
	# the Snag
	var t: Vector2 = at(Vector2(-228, 148))
	_shape(_pts(t, s, [-3.0, 0.6, -1.5, -1.4, -1.2, -7.0, -5.4, -11.0, -1.4, -9.0, -1.6, -14.8, 0.2, -9.6, 3.4, -13.6, 1.4, -7.8, 5.2, -8.8, 1.5, -5.6, 1.5, -1.4, 3.2, 0.6]), Color(0.42, 0.34, 0.31), 1.0)
	_house(at(Vector2(-200, 123)), 5.0, 3.8, Color(0.36, 0.46, 0.54))
	for i in 4:
		var p: Vector2 = at(Vector2(-238.0 + i * 13.0, 113.0 + (i % 2) * 38.0))
		draw_circle(p, 0.5 * s, Color(INK, 0.4))


func _far_shore() -> void:
	var o: Vector2 = MapLand.SHORE_AT
	var k: float = MapLand.SHORE_K
	var isle := func(v: Vector2) -> Vector2: return at(o + v * k)
	# the ferry's way across
	var way := PackedVector2Array()
	for i in 20:
		var f: float = i / 19.0
		way.append(at(Vector2(3, 142).lerp(Vector2(39, 180), f) + Vector2(sin(f * PI) * 9.0, 0)))
	for i in range(0, 19, 2):
		draw_line(way[i], way[i + 1], Color(0.17, 0.33, 0.38, 0.9), pen * 1.1, true)
	# Slackwater, on its legs
	var v: Vector2 = isle.call(Vector2(0, -74))
	for i in 3:
		var h: Vector2 = v + Vector2(-5.6 + i * 5.0, (i % 2) * 1.4) * s
		for q in 3:
			draw_line(h + Vector2(-1.8 + q * 1.8, -0.4) * s, h + Vector2(-1.8 + q * 1.8, 1.8) * s, INK, pen * 0.8)
		_house(h, 4.6, 3.8, [Color(0.42, 0.52, 0.60), RED, Color(0.42, 0.52, 0.60)][i])
	# the lighthouse on Lamp Rock
	var l: Vector2 = isle.call(Vector2(90, -40))
	_tower(l, 2.4, 8.0, PALE, RED)
	draw_line(l + Vector2(-1.0, -5.0) * s, l + Vector2(1.0, -4.6) * s, RED, pen * 2.0)
	# Gannet Head
	var g: Vector2 = isle.call(Vector2(-86, 10))
	_shape(_pts(g, s, [-4.4, 1.0, -4.0, -3.4, -2.2, -5.8, 0.4, -4.6, 2.6, -2.2, 4.4, 1.0]), STONE, 0.9)
	_hatch(g + Vector2(0.4, -4.0) * s, g + Vector2(1.0, -1.0) * s, Vector2(0.9, 0.7) * s, 4)
	for e: Vector2 in [Vector2(-5.6, -8.0), Vector2(-1.0, -9.6), Vector2(3.0, -7.4)]:
		_bird(g + e * s, 1.5)
	# the church on the drowned road: only its spire is dry
	var ch: Vector2 = isle.call(Vector2(-4, 16))
	_shape(_pts(ch, s, [-1.3, 0.2, -1.1, -2.6, 0, -6.4, 1.1, -2.6, 1.3, 0.2]), SLATE, 0.85)
	for e: float in [-1.0, 1.0]:
		draw_arc(ch + Vector2(e * 2.2, 0.4) * s, 1.3 * s, PI * 0.1, PI * 0.9, 6, Color(0.17, 0.33, 0.38), pen * 0.8, true)
	# the Two Sisters, a pine on each
	for e: Array in [[Vector2(44, 18), 3.0], [Vector2(86, 45), 2.2]]:
		_tree(isle.call(e[0]), float(e[1]) * s, 12, "pine")
	# the Throat
	var th: Vector2 = isle.call(Vector2(10, 108))
	_shape(_pts(th, s, [-6.0, 1.4, -5.4, -3.6, -3.0, -6.6, 0.4, -7.6, 3.8, -5.8, 5.6, -2.6, 6.2, 1.4]), Color(0.42, 0.40, 0.42), 1.0)
	_shape(_pts(th, s, [-2.4, 1.4, -2.0, -1.8, 0, -3.4, 2.0, -1.8, 2.4, 1.4]), Color(0.10, 0.14, 0.18), 0.8)
	# somebody out in a boat
	var bt: Vector2 = at(Vector2(12, 184))
	_shape(_pts(bt, s, [-3.0, -0.4, 3.0, -0.4, 2.0, 1.2, -2.0, 1.2]), WOOD, 0.8)
	_shape(_pts(bt, s, [0.2, -0.8, 0.2, -5.4, 2.8, -1.2]), PALE, 0.75)
