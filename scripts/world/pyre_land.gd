class_name PyreLand
extends RefCounted
## The shape of Mount Pyre's south face. North is -z and up. Worked out once (ensure) into a grid that the ground mesh,
## height_at and everything that grows all read.
##
##   y 0..12    z 124..56    the foot: scree, pines, the first leg of the road
##   y 12..32   z 58..34     the old workings, on a shelf of their own under the town
##   y 36       z 30..-15    Cinderford, on its terrace, with the Step (a cliff 20 m high) at its back
##   y 45       z -17..-24   the Water Shelf, half-way up the Step: the tarn at its west end, the wheel at its east
##   y 56..65   z -26..-56   the ash slopes, where what is left of the heat gets out
##   y 68..84   z -66..-100  the high road, the crater, and the court in front of the Forge

const SIZE := 256.0
const HALF := 128.0
const RES := 160
const CELL := 1.6
const N := 161

const TOWN_Y := 36.0
const SHELF_Y := 45.4
const COURT_Y := 84.0
const FOOT := Vector2(7, 112)
const TARN := Vector2(-89, -33)
const TARN_R := 8.5
const TARN_Y := 46.7                 # the water in it
const BATH := Vector2(-50, 1)
const BATH_R := 4.6
const BATH_Y := 35.75
const CRATER := Vector2(-70, -95)
const CRATER_R := 19.0
const COURT := Vector2(0, -97)
const DOOR := Vector2(0, -106.5)
const MINE := Vector2(-30, 34.5)     # the adit's mouth
const THUMB := Vector2(88, -14)      # the pinnacle

## The lines that are walked: x, y, z. The road, the goat path to the tarn, the upper road.
const ROAD: Array[Vector3] = [Vector3(8, 0, 130), Vector3(8, 0.2, 116), Vector3(5, 0.8, 104), Vector3(-14, 2.6, 93), Vector3(-46, 6, 85), Vector3(-78, 10, 76), Vector3(-92, 12.4, 63), Vector3(-78, 15, 52), Vector3(-44, 18.5, 46), Vector3(-10, 22, 44),
	Vector3(26, 25.5, 46), Vector3(58, 29, 47), Vector3(79, 31.6, 38), Vector3(76, 34, 22), Vector3(58, 35.8, 13), Vector3(40, 36, 11)]
const GOAT: Array[Vector3] = [Vector3(-60, 36, 10), Vector3(-72, 37.2, 6), Vector3(-86, 40, -1), Vector3(-93, 42.6, -11), Vector3(-86, 44.8, -21), Vector3(-76, 45.4, -21), Vector3(-60, 45.4, -20.4), Vector3(-26, 45.4, -20.4)]
const UPPER: Array[Vector3] = [Vector3(-4, 56, -25), Vector3(4, 56.4, -30), Vector3(28, 58, -35), Vector3(58, 61, -41), Vector3(82, 64.6, -51), Vector3(80, 67.6, -65), Vector3(58, 70.4, -70), Vector3(26, 73.4, -68), Vector3(-10, 76.8, -71), Vector3(-34, 79.6, -78), Vector3(-39, 82, -90), Vector3(-27, 83.6, -98), Vector3(-10, 84, -97), Vector3(2, 84, -97)]
## The Ash Run: a gully that goes the quick way down. It breaks off wherever it meets the road, so nobody comes up it.
const RUN: Array = [
	[Vector3(17, 80.4, -87), Vector3(27, 78.2, -80), Vector3(33, 76.2, -75)],
	[Vector3(42, 68.6, -62), Vector3(49, 65.6, -54), Vector3(53, 64.0, -48)],
	[Vector3(57, 57.4, -34), Vector3(56, 50.0, -24), Vector3(53, 44.0, -17.5)]]

## Levelled: middle, how far, how high.
const PADS: Array = [[COURT, 9.5, COURT_Y], [Vector2(-18, -36), 7.0, 56.4], [Vector2(-31, 40), 4.5, 19.6], [Vector2(88, 60), 7.0, 17.0], [Vector2(-104, 34), 6.0, 27.0], [Vector2(-79.6, -26.2), 2.6, 45.8]]

static var _h := PackedFloat32Array()
static var _c := PackedColorArray()      # r road, g green, b ash, a heat
static var _lines: Array = []            # [PackedVector3Array, flat half width, blend, box, how worn]
static var _nz: FastNoiseLite


static func rnd(x: float, z: float, f: float = 1.0) -> float:
	return _nz.get_noise_2d(x * f, z * f)


static func smooth(ctl: Array[Vector3], step: float = 3.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in ctl.size() - 1:
		var p0: Vector3 = ctl[maxi(i - 1, 0)]
		var p1: Vector3 = ctl[i]
		var p2: Vector3 = ctl[i + 1]
		var p3: Vector3 = ctl[mini(i + 2, ctl.size() - 1)]
		var n: int = maxi(1, int(p1.distance_to(p2) / step))
		for k in n:
			var t: float = float(k) / n
			out.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
	out.append(ctl[ctl.size() - 1])
	return out


## y (or z) of the line at this x, between points of a table [x, value].
static func tab(t: Array, x: float) -> float:
	if x <= float(t[0][0]):
		return float(t[0][1])
	for i in t.size() - 1:
		if x <= float(t[i + 1][0]):
			return lerpf(float(t[i][1]), float(t[i + 1][1]), (x - float(t[i][0])) / (float(t[i + 1][0]) - float(t[i][0])))
	return float(t[t.size() - 1][1])


const LEG1_Y: Array = [[-100, 12.4], [-92, 12.4], [-78, 10], [-46, 6], [-14, 2.6], [5, 0.8], [40, 2.0], [90, 6.0]]
const LEG2_Y: Array = [[-100, 12.6], [-92, 12.6], [-78, 15], [-44, 18.5], [-10, 22], [26, 25.5], [58, 29], [79, 31.6]]
const LEG2_Z: Array = [[-100, 63], [-92, 62], [-78, 52], [-44, 46], [-10, 44], [26, 46], [58, 47], [72, 43], [90, 32]]
const LEG3_Y: Array = [[-128, 55.5], [-4, 56], [28, 58], [58, 61], [82, 64.6]]
const LEG4_Y: Array = [[-39, 80.5], [-34, 79.6], [-10, 76.8], [26, 73.4], [58, 70.4], [80, 67.6]]
const LEG4_Z: Array = [[-128, -72], [-60, -72], [-34, -76], [-10, -71], [26, -68], [58, -70], [80, -64], [100, -60]]


## A cliff: 0 below (south of) the line `z0`, 1 above it, all of it within `w` metres.
static func _step(z: float, z0: float, w: float = 3.0) -> float:
	return 1.0 - smoothstep(z0 - w * 0.5, z0 + w * 0.5, z)


static func _base(x: float, z: float) -> float:
	var big: float = rnd(x, z, 0.8)
	var crag: float = rnd(x + 300.0, z, 2.6) * 2.4 + rnd(x, z + 90.0, 7.0) * 1.0
	var bay: float = 2.6 * sin(x * 0.115 + 0.7) + 1.9 * sin(x * 0.29 + 2.0)      # no cliff runs straight for long
	var h: float = tab(LEG1_Y, x) + big * 2.2 + clampf((104.0 - z) * 0.06, -1.0, 3.0)
	# the workings
	var z2: float = tab(LEG2_Z, x)
	h = lerpf(h, tab(LEG2_Y, x) + big * 0.8, _step(z, z2 + 9.5 + crag + bay))
	# the town
	var zb: float = 30.0 + 2.6 * sin(x * 0.06) + crag * 0.8 + maxf(0.0, bay * 0.7) - 8.0 * smoothstep(52.0, 70.0, x)
	h = lerpf(h, TOWN_Y + big * 0.12, _step(z, zb))
	# the Step, with the Water Shelf half-way up it
	var up: float = tab(LEG3_Y, x) + big * 1.6
	var shelf: float = 1.0 - smoothstep(-24.0, -21.5, x)
	var zc: float = -16.5 + crag * 0.35
	h = lerpf(h, lerpf(up, SHELF_Y, shelf), _step(z, zc))
	h = lerpf(h, up, _step(z, -24.8 + crag * 0.4) * shelf)
	h += maxf(0.0, -z - 30.0) * 0.05 * smoothstep(-60.0, -20.0, x) * _step(z, -30.0)
	# the high road, and the top
	var z4: float = tab(LEG4_Z, x)
	h = lerpf(h, tab(LEG4_Y, x) + big * 0.6, _step(z, z4 + 8.0 + crag + bay, 4.0))
	h = lerpf(h, COURT_Y + big * 0.5 + 9.0 * smoothstep(20.0, 44.0, x) + crag * 2.0 * smoothstep(20.0, 40.0, x), _step(z, z4 - 7.4 + crag * 0.6 - absf(bay) * 0.5 - 3.0 * smoothstep(-20.0, -60.0, x), 4.0))
	# the summit crags behind the court
	var back: float = -107.5 - 5.0 * smoothstep(8.0, 26.0, absf(x)) + crag * 0.5
	h = lerpf(h, 100.0 + 13.0 * maxf(0.0, 1.0 - absf(x) / 46.0) + crag * 4.0 + big * 8.0, _step(z, back, 4.0))
	return h


## How far outside the mountain's two arms this is (they wall it in, east and west, and round the way in).
static func beyond(x: float, z: float) -> float:
	var west: float = -104.0 + 5.0 * sin(z * 0.045) + 3.0 * sin(z * 0.13)
	if z > 84.0:
		west = lerpf(west, -14.0, smoothstep(84.0, 122.0, z))
	var east: float = 101.0 + 4.0 * sin(z * 0.05 + 1.0) + 3.0 * sin(z * 0.11)
	if z > 70.0:
		east = lerpf(east, 27.0, smoothstep(70.0, 122.0, z))
	return maxf(west - x, x - east)


static func _raw(x: float, z: float) -> Array:
	var h: float = _base(x, z)
	var out: float = beyond(x, z)
	if out > -2.0:
		var crag: float = rnd(x, z, 2.4) * 7.0 + rnd(x, z, 6.0) * 3.0
		h += smoothstep(-0.5, 5.0, out) * (15.0 + crag) + maxf(0.0, out - 5.0) * 0.35
	# the pinnacle by the bend over the town
	var dt: float = Vector2(x, z).distance_to(THUMB) + rnd(x, z, 6.0) * 1.2
	h = lerpf(h, 47.5, 1.0 - smoothstep(3.4, 5.4, dt))
	for p: Array in PADS:
		var off: float = Vector2(x, z).distance_to(p[0])
		if off < float(p[1]) + 5.0:
			h = lerpf(float(p[2]), h, smoothstep(float(p[1]), float(p[1]) + 5.0, off))
	# the crater: a lip that can be walked, and a bowl of cold clinker with a way out on its east side
	var c := Vector2(x, z) - CRATER
	var dc: float = c.length() + rnd(x, z, 3.0) * 1.6
	if dc < CRATER_R + 14.0:
		h = lerpf(COURT_Y + 0.4 + rnd(x, z, 4.0) * 0.5, h, smoothstep(CRATER_R + 5.0, CRATER_R + 13.0, dc))
		var bowl: float = COURT_Y - 11.0 + rnd(x, z, 4.0) * 0.25
		var side: float = smoothstep(CRATER_R - 8.0, CRATER_R, dc)
		var way: float = absf(angle_difference(c.angle(), 0.35))
		var ramp: float = lerpf(bowl, COURT_Y, clampf((dc - 3.0) / (CRATER_R - 3.0), 0.0, 1.0))
		h = lerpf(h, lerpf(lerpf(bowl, COURT_Y + 0.4, side), ramp, 1.0 - smoothstep(0.18, 0.42, way)), 1.0 - smoothstep(CRATER_R - 0.5, CRATER_R + 1.0, dc))
	var worn := 0.0
	for l: Array in _lines:
		if not (l[3] as Rect2).has_point(Vector2(x, z)):
			continue
		var pts: PackedVector3Array = l[0]
		var best := 1e9
		var y := 0.0
		var q := Vector2(x, z)
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var ab := Vector2(b.x - a.x, b.z - a.z)
			var t: float = clampf((q - Vector2(a.x, a.z)).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			var d: float = q.distance_squared_to(Vector2(a.x, a.z) + ab * t)
			if d < best:
				best = d
				y = lerpf(a.y, b.y, t)
		best = sqrt(best)
		var wide: float = l[1]
		h = lerpf(y + rnd(x, z, 5.0) * 0.10, h, smoothstep(wide, wide + float(l[2]), best))
		worn = maxf(worn, float(l[4]) * (1.0 - smoothstep(wide * 0.62, wide * 1.15, best + rnd(x, z, 6.0) * 1.3)))
	# the tarn, and the hot spring's pool in the bath-house
	var tarn: float = Vector2(x, z).distance_to(TARN)
	if tarn < TARN_R + 5.0:
		h = lerpf(TARN_Y + 0.32, h, smoothstep(TARN_R + 1.6, TARN_R + 4.0, tarn))
		h = lerpf(TARN_Y - 4.6, h, smoothstep(TARN_R - 5.0, TARN_R + 0.4, tarn))
	var bath: float = Vector2(x, z).distance_to(BATH)
	if bath < BATH_R + 1.0:
		h = lerpf(TOWN_Y - 3.6, h, smoothstep(BATH_R - 2.0, BATH_R + 0.6, bath))
	# what lies on it
	var ash: float = clampf(smoothstep(48.0, 62.0, h) + rnd(x, z, 2.0) * 0.4 * smoothstep(30.0, 55.0, h), 0.0, 1.0)
	var green: float = (1.0 - smoothstep(9.0, 24.0, h + rnd(x, z, 1.7) * 9.0)) * (1.0 - worn)
	green = maxf(green, 0.55 * smoothstep(0.02, 0.25, rnd(x + 50.0, z, 2.2)) * (1.0 - smoothstep(38.0, 48.0, h)) * (1.0 - worn))
	if tarn < TARN_R + 6.0:
		green = maxf(green, 0.7)
	var heat: float = smoothstep(0.02, 0.28, rnd(x - 200.0, z, 1.5) + 0.12) * smoothstep(54.0, 60.0, h) * (1.0 - worn) * (1.0 - smoothstep(94.0, 104.0, h))
	heat = maxf(heat, 1.0 - smoothstep(CRATER_R - 9.0, CRATER_R - 3.0, dc))
	if absf(x) < 58.0 and z < 27.0 and z > -13.0 and h < 37.0:
		worn = maxf(worn, 0.62 * smoothstep(0.0, 0.3, 0.35 + rnd(x, z, 3.0) - 0.012 * Vector2(x, (z - 5.0) * 1.8).length()))
	return [h, Color(worn, green, ash, heat)]


static func _row(j: int) -> void:
	for i in N:
		var e: Array = _raw(i * CELL - HALF, j * CELL - HALF)
		_h[j * N + i] = e[0]
		_c[j * N + i] = e[1]


static func ensure() -> void:
	if not _h.is_empty():
		return
	_nz = FastNoiseLite.new()
	_nz.seed = 733
	_nz.frequency = 0.03
	_nz.fractal_octaves = 3
	for e: Array in [[ROAD, 2.7, 3.6, 1.0], [GOAT, 2.0, 2.6, 0.8], [UPPER, 2.7, 3.4, 0.8], [RUN[0], 1.9, 2.4, 0.0], [RUN[1], 1.9, 2.4, 0.0], [RUN[2], 1.9, 2.4, 0.0]]:
		var ctl: Array[Vector3] = []
		ctl.assign(e[0])
		var pts := smooth(ctl)
		var box := Rect2(Vector2(pts[0].x, pts[0].z), Vector2.ZERO)
		for p in pts:
			box = box.expand(Vector2(p.x, p.z))
		_lines.append([pts, e[1], e[2], box.grow(7.0), e[3]])
	_h.resize(N * N)
	_c.resize(N * N)
	# (rows never overlap, and a packed array written in place is not copied)
	var id: int = WorkerThreadPool.add_group_task(_row, N, -1, true, "pyre land")
	WorkerThreadPool.wait_for_group_task_completion(id)


static func height(x: float, z: float) -> float:
	var gx: float = clampf((x + HALF) / CELL, 0.0, N - 1.001)
	var gz: float = clampf((z + HALF) / CELL, 0.0, N - 1.001)
	var i: int = int(gx)
	var j: int = int(gz)
	var fx: float = gx - i
	var fz: float = gz - j
	var k: int = j * N + i
	# the same two triangles the ground mesh is cut into, so nothing floats or sinks
	if fx + fz <= 1.0:
		return _h[k] + (_h[k + 1] - _h[k]) * fx + (_h[k + N] - _h[k]) * fz
	return _h[k + N + 1] + (_h[k + N] - _h[k + N + 1]) * (1.0 - fx) + (_h[k + 1] - _h[k + N + 1]) * (1.0 - fz)


## What lies there: r trodden, g green, b ash, a heat.
static func lie(x: float, z: float) -> Color:
	var i: int = clampi(int(round((x + HALF) / CELL)), 0, N - 1)
	var j: int = clampi(int(round((z + HALF) / CELL)), 0, N - 1)
	return _c[j * N + i]


static func ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)


static func steep(x: float, z: float) -> float:
	var h: float = height(x, z)
	return absf(height(x + 1.0, z) - h) + absf(height(x, z + 1.0) - h)


## Along the road (or another line): [where, which way it runs] at `s` metres from its foot.
static func on_line(which: int, s: float, aside: float = 0.0) -> Array:
	var pts: PackedVector3Array = _lines[which][0]
	for i in pts.size() - 1:
		var d: float = pts[i].distance_to(pts[i + 1])
		if s <= d or i == pts.size() - 2:
			var way: Vector3 = pts[i + 1] - pts[i]
			way.y = 0.0
			way = way.normalized()
			var p: Vector3 = pts[i].lerp(pts[i + 1], clampf(s / d, 0.0, 1.0)) + Vector3(-way.z, 0, way.x) * aside
			return [ground(p.x, p.z), way]
		s -= d
	return [pts[0], Vector3.FORWARD]


static func line_length(which: int) -> float:
	var pts: PackedVector3Array = _lines[which][0]
	var n := 0.0
	for i in pts.size() - 1:
		n += pts[i].distance_to(pts[i + 1])
	return n
