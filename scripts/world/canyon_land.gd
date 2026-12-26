class_name CanyonLand
extends RefCounted
## The shape of the Rising Canyon. North is -z; the river runs south, out to Sunreach Field.
##
## It is not a height map with cliffs in it: each wall of the gorge is a sheet drawn station by station along the
## river. At every station a wall is a foot, and then BENCHES, each at its own height and as deep as it likes (0 = not
## there), with cliff between them. A bench whose height changes along the river is a path. The last bench of every wall is
## the rim, and behind that is a cliff nobody can climb.
##
##   west   0 the ramp up from the river, the camp (y 16), Wilf's perch     1 Grandfather's ledge (y 37)      2 the rim (y 60)
##   east   0 the slot's step (y 18) down to the hanging garden (y 9)       1 the Reed's ledge (y 27), the gallery (y 24)   2 the rim
##   head   0 a swallows' shelf (y 24)                                      1 the Aerie's doorstep (y 46)     2 the rim
##
## All of it is worked out once (ensure) and height() reads the same lines the mesh is drawn from.

const Z0 := -150.0
const Z1 := 170.0
const STEP := 1.25
const N := 257
const HEAD_Z := -112.0                 # the head wall is measured from here, northward
const HEAD_W := 60.0
const BATTER := 0.12                   # how far a cliff leans back for each metre of height
const RIM := 60.0
const EDGE_Y := 1.75                   # the foot of the cliffs

enum { WEST, EAST, HEAD }

## Tables along the river: [z, value], northmost first.
const FOOT: Array = [[-150, 17], [-118, 19], [-104, 18], [-90, 12], [-76, 9.5], [-62, 13], [-46, 18], [-20, 16], [8, 18], [40, 16], [62, 19], [90, 16], [110, 12], [124, 7.5], [142, 6.5], [170, 7]]
const RIVER_AT: Array = [[-150, 5], [-118, 4], [-100, 5], [-76, 3.0], [-58, 6], [-40, 5], [-18, -1], [2, -6], [18, -5], [40, 2], [62, 7], [90, 5], [112, 4], [124, 2.6], [170, 2.6]]
const RIVER_W: Array = [[-150, 7], [-118, 9], [-100, 6], [-84, 4], [-70, 4], [-54, 6], [-20, 4.6], [30, 5], [62, 5.4], [100, 4.6], [122, 3.0], [170, 3.0]]
const W_Y: Array = [
	[[-150, 16], [60, 16], [99, 1.75], [170, 1.75]],
	[[-150, 37], [170, 37]],
	[[-150, 60], [170, 60]]]
const W_D: Array = [
	[[-150, 0], [-46, 0], [-40, 5.5], [-27, 5.5], [-20, 0], [13, 0], [20, 14], [34, 17], [54, 16], [62, 8], [68, 4.4], [105, 4.6], [114, 0], [170, 0]],
	[[-150, 0], [-68, 0], [-61, 10], [-40, 11], [-33, 0], [20, 0], [24, 3.2], [30, 3.2], [34, 0], [170, 0]],
	[[-150, 14], [-60, 16], [20, 15], [60, 19], [110, 14], [170, 14]]]
const E_Y: Array = [
	[[-150, 1.75], [-53, 1.75], [-31, 9], [0, 9], [24, 18], [170, 18]],
	[[-150, 24], [-62, 24], [-16, 27], [170, 27]],
	[[-150, 60], [170, 60]]]
const E_D: Array = [
	[[-150, 0], [-60, 0], [-53, 4.2], [-36, 4.6], [-29, 8], [-4, 8], [6, 4.4], [20, 5], [28, 8], [46, 8], [54, 0], [170, 0]],
	[[-150, 0], [-98, 0], [-91, 8], [-70, 8], [-62, 0], [-15, 0], [-9, 8.5], [14, 9], [20, 0], [170, 0]],
	[[-150, 14], [-40, 17], [10, 14], [70, 18], [170, 14]]]
## The head wall is measured along x instead.
const H_FOOT: Array = [[-60, 6], [-30, 14], [0, 17], [30, 14], [60, 6]]
const H_Y: Array = [[[-60, 24], [60, 24]], [[-60, 46], [60, 46]], [[-60, 60], [60, 60]]]
const H_D: Array = [
	[[-60, 0], [-29, 0], [-25, 4], [-18, 4], [-14, 0], [60, 0]],
	[[-60, 0], [-17, 0], [-11, 12], [11, 12], [17, 0], [60, 0]],
	[[-60, 14], [60, 14]]]

## Openings in the walls: [wall, station, sill (height), half width, height]. What is behind them is built elsewhere.
const HOLES: Dictionary = {
	"garden": [EAST, -16.0, 9.0, 8.6, 10.5],
	"slot": [EAST, 36.0, 18.0, 1.9, 7.8],
	"room": [EAST, 3.0, 27.0, 2.1, 3.7],
	"gallery": [EAST, -80.0, 24.0, 1.9, 3.7],
	"still": [WEST, -94.0, 1.75, 2.7, 4.2],
	"door": [HEAD, 0.0, 46.0, 4.2, 9.2],
}

## Places where a cliff was dressed flat, to be painted on: [wall, station, foot, half width, height].
const FLATS: Dictionary = {"hands": [WEST, 37.4, 16.6, 1.7, 2.6]}

static var _cx := PackedFloat32Array()
static var _lines: Array = []            # wall -> Array of PackedVector2Array (one per station): [out from the river, height]
static var _floor: Array = []            # one per station
static var _nz: FastNoiseLite
static var _fine: FastNoiseLite


static func tab(t: Array, at: float, soft: bool = true) -> float:
	if at <= float(t[0][0]):
		return float(t[0][1])
	for i in t.size() - 1:
		var b: Array = t[i + 1]
		if at <= float(b[0]):
			var a: Array = t[i]
			var f: float = (at - float(a[0])) / (float(b[0]) - float(a[0]))
			return lerpf(float(a[1]), float(b[1]), f * f * (3.0 - 2.0 * f) if soft else f)
	return float(t[t.size() - 1][1])


static func centre(z: float) -> float:
	return 7.0 * sin(z * 0.020 + 0.5) + 3.0 * sin(z * 0.047 + 0.4) + 16.0 * smoothstep(134.0, 172.0, z)


static func ensure() -> void:
	if not _cx.is_empty():
		return
	_nz = FastNoiseLite.new()
	_nz.seed = 606
	_nz.frequency = 0.05
	_nz.fractal_octaves = 2
	_fine = FastNoiseLite.new()
	_fine.seed = 607
	_fine.frequency = 0.16
	_fine.fractal_octaves = 2
	var west: Array = []
	var east: Array = []
	for i in N:
		var z: float = Z0 + i * STEP
		_cx.append(centre(z))
		_floor.append(_floor_line(z))
		west.append(_line(z, FOOT, W_Y, W_D, WEST))
		east.append(_line(z, FOOT, E_Y, E_D, EAST))
	var head: Array = []
	for i2 in stations(HEAD):
		head.append(_line(-HEAD_W + i2 * STEP, H_FOOT, H_Y, H_D, HEAD))
	_lines = [west, east, head]


static func stations(wall: int) -> int:
	return N if wall != HEAD else int(HEAD_W * 2.0 / STEP) + 1


static func start(wall: int) -> float:
	return Z0 if wall != HEAD else -HEAD_W


## A point `u` metres out from the river's middle line, in the given wall, at station `s`.
static func at(wall: int, s: float, u: float, y: float) -> Vector3:
	match wall:
		WEST:
			return Vector3(centre(s) - u, y, s)
		EAST:
			return Vector3(centre(s) + u, y, s)
	return Vector3(s, y, HEAD_Z - u)


static func river_mid(z: float) -> float:
	return tab(RIVER_AT, z)


static func river_half(z: float) -> float:
	return tab(RIVER_W, z)


## The river bed and its banks, from the foot of the west wall to the foot of the east one.
static func _floor_line(z: float) -> PackedVector2Array:
	var f: float = tab(FOOT, z)
	var mid: float = river_mid(z)
	var w: float = river_half(z)
	var out := PackedVector2Array()
	var we: float = mid - w
	var ee: float = mid + w
	for k in 6:
		out.append(Vector2(lerpf(-f, we - 1.2, k / 6.0), 0.0))
	for d: float in [1.2, 0.2, -1.0, -2.2, -3.0]:
		out.append(Vector2(we - d, 0.0))
	out.append(Vector2(mid, 0.0))
	for d2: float in [-3.0, -2.2, -1.0, 0.2, 1.2]:
		out.append(Vector2(ee + d2, 0.0))
	for k2 in range(1, 7):
		out.append(Vector2(lerpf(ee + 1.2, f, k2 / 6.0), 0.0))
	var cx: float = centre(z)
	for i in out.size():
		var u: float = out[i].x
		var d3: float = absf(u - mid) - w
		var h: float = lerpf(-2.7, -0.35, smoothstep(-3.0, 0.0, d3)) + 1.7 * smoothstep(-0.6, 4.2, d3)
		h += _fine.get_noise_2d(cx + u, z) * 0.55 * smoothstep(0.6, 4.0, d3) * smoothstep(0.0, 2.5, f - absf(u))
		if i == 0 or i == out.size() - 1:
			h = EDGE_Y
		else:
			h = lerpf(h, EDGE_Y, smoothstep(2.0, 0.0, f - absf(u)))
		out[i].y = h
	return out


const BENCH := 5                          # points across a bench

static func _line(s: float, foot: Array, ys: Array, ds: Array, wall: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var u: float = tab(foot, s)
	var y: float = EDGE_Y
	out.append(Vector2(u, y))
	for i in ys.size():
		var top: float = tab(ys[i], s, false)
		var deep: float = tab(ds[i], s)
		var rim: bool = i == ys.size() - 1
		if rim:
			top += _nz.get_noise_2d(s * 1.4, wall * 70.0) * 2.4
			deep += _nz.get_noise_2d(s * 2.0, 30.0 + wall * 70.0) * 5.0
		u += maxf(0.02, (top - y) * BATTER)
		for k in BENCH:
			var f: float = k / float(BENCH - 1)
			var uu: float = u + deep * f
			var p: Vector3 = at(wall, s, uu, 0.0)
			var lump: float = _fine.get_noise_2d(p.x, p.z) * (0.34 if not rim else 1.1) * smoothstep(1.0, 5.0, deep) * sin(f * PI)
			out.append(Vector2(uu, top + lump + (0.25 * smoothstep(3.0, 7.0, deep) if k == BENCH - 1 else 0.0)))
		u += deep
		y = top
	# what stands behind the rim
	var back: float = 13.0 + _nz.get_noise_2d(s * 1.1, 200.0 + wall * 50.0) * 7.0
	out.append(Vector2(u + 3.2, y + back))
	out.append(Vector2(u + 30.0, y + back + 3.0))
	out.append(Vector2(u + 58.0, y - 12.0))
	return out


static func _read(line_a: PackedVector2Array, line_b: PackedVector2Array, f: float, u: float) -> float:
	var was := line_a[0].lerp(line_b[0], f)
	if u <= was.x:
		return was.y
	for k in range(1, line_a.size()):
		var p: Vector2 = line_a[k].lerp(line_b[k], f)
		if u <= p.x:
			return lerpf(was.y, p.y, (u - was.x) / maxf(0.0001, p.x - was.x))
		was = p
	return was.y


static func height(x: float, z: float) -> float:
	var g: float = clampf((z - Z0) / STEP, 0.0, N - 1.001)
	var i: int = int(g)
	var f: float = g - i
	var u: float = x - lerpf(_cx[i], _cx[i + 1], f)
	var h: float
	var foot: float = lerpf((_floor[i] as PackedVector2Array)[0].x, (_floor[i + 1] as PackedVector2Array)[0].x, f)
	if u < foot:
		h = _read(_lines[WEST][i], _lines[WEST][i + 1], f, -u)
	elif u > -foot:
		h = _read(_lines[EAST][i], _lines[EAST][i + 1], f, u)
	else:
		h = _read(_floor[i], _floor[i + 1], f, u)
	if z < HEAD_Z - 4.0 and absf(x) < HEAD_W - 0.1:
		var gh: float = (x + HEAD_W) / STEP
		var j: int = int(gh)
		var a: PackedVector2Array = _lines[HEAD][j]
		var b: PackedVector2Array = _lines[HEAD][j + 1]
		if HEAD_Z - z > lerpf(a[0].x, b[0].x, gh - j):
			h = maxf(h, _read(a, b, gh - j, HEAD_Z - z))
	return h


## How far out from the river's middle the point is, and which side: negative is west.
static func across(x: float, z: float) -> float:
	return x - centre(z)


static func foot(z: float) -> float:
	return tab(FOOT, z)


## 0 on dry land, 1 in the river.
static func wet(x: float, z: float) -> float:
	var d: float = absf(across(x, z) - river_mid(z)) - river_half(z)
	return 1.0 - smoothstep(-0.5, 1.4, d)


# ---------------------------------------------------------------- the rock itself

static func _hash(k: float) -> float:
	return fposmod(sin(k * 12.9898 + 4.1) * 43758.5453, 1.0)


## How far the rock stands back from (+) or out of (-) its line at this height. Beds of harder and softer stone, long
## bulges, and flutes the wind has cut. Nothing near the edge of a bench or round an opening.
static func rough(wall: int, s: float, y: float, low: float, high: float) -> float:
	var env: float = smoothstep(0.0, 2.2, y - low) * smoothstep(0.0, 1.5, high - y)
	if env <= 0.0:
		return 0.0
	for id: String in HOLES:
		var h: Array = HOLES[id]
		if int(h[0]) == wall:
			var off: float = maxf(absf(s - float(h[1])) - float(h[3]), maxf(y - float(h[2]) - float(h[4]), float(h[2]) - 1.0 - y))
			env *= smoothstep(1.2, 5.0, off)
	for id2: String in FLATS:
		var h2: Array = FLATS[id2]
		if int(h2[0]) == wall:
			env *= smoothstep(0.5, 3.0, maxf(absf(s - float(h2[1])) - float(h2[3]), maxf(y - float(h2[2]) - float(h2[4]), float(h2[2]) - y)))
	var o: float = wall * 90.0
	var dip: float = y + s * 0.02 + _nz.get_noise_2d(s * 0.5, o) * 3.0
	var bed: float = _hash(floorf(dip / 2.3)) - 0.45
	var big: float = _nz.get_noise_2d(s * 1.3 + o, y * 1.6)
	var cut: float = pow(absf(sin(s * 0.24 + _nz.get_noise_2d(s * 0.8, y * 0.25 + o) * 2.6)), 0.6)
	return env * (bed * 1.15 + big * 2.6 + (0.7 - cut) * 1.3)


## A point on the face of a cliff: [where, which way it faces]. `out`: how far it is held off the rock.
static func face(wall: int, s: float, y: float, out: float = 0.0) -> Array:
	var g: float = clampf((s - start(wall)) / STEP, 0.0, stations(wall) - 1.001)
	var i: int = int(g)
	var a: PackedVector2Array = _lines[wall][i]
	var b: PackedVector2Array = _lines[wall][i + 1]
	var was: Vector2 = a[0].lerp(b[0], g - i)
	var u: float = was.x
	for k in range(1, a.size()):
		var p: Vector2 = a[k].lerp(b[k], g - i)
		if (k - 1) % BENCH == 0 or k >= a.size() - 3:           # a cliff ends here
			if y <= p.y:
				u = lerpf(was.x, p.x, clampf((y - was.y) / maxf(0.01, p.y - was.y), 0.0, 1.0)) + rough(wall, s, y, was.y, p.y)
				break
		was = p
	var n: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK][wall]
	return [at(wall, s, u, y) + n * out, n]


## A point on a bench: `t` from its lip (0) to its back (1).
static func bench(wall: int, i: int, s: float, t: float) -> Vector3:
	var g: float = clampf((s - start(wall)) / STEP, 0.0, stations(wall) - 1.001)
	var j: int = int(g)
	var k: int = 1 + i * BENCH
	var a: float = lerpf((_lines[wall][j] as PackedVector2Array)[k].x, (_lines[wall][j + 1] as PackedVector2Array)[k].x, g - j)
	var b: float = lerpf((_lines[wall][j] as PackedVector2Array)[k + BENCH - 1].x, (_lines[wall][j + 1] as PackedVector2Array)[k + BENCH - 1].x, g - j)
	var p: Vector3 = at(wall, s, lerpf(a, b, t), 0.0)
	p.y = height(p.x, p.z)
	return p


## A point on the river's bank: 0 at the water, 1 at the foot of the cliff.
static func bank(wall: int, z: float, t: float) -> Vector3:
	var side: float = -1.0 if wall == WEST else 1.0
	var u: float = lerpf(river_mid(z) + side * (river_half(z) + 1.0), side * tab(FOOT, z), t)
	var x: float = centre(z) + u
	return Vector3(x, height(x, z), z)


# ---------------------------------------------------------------- the sheets

## Draws one wall (or, with wall = -1, the floor) between two stations. Returns [arrays for an ArrayMesh, faces for
## the collider].
static func sheet(wall: int, i0: int, i1: int) -> Array:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var lines: Array = _floor if wall < 0 else _lines[wall]
	var pts: int = (lines[0] as PackedVector2Array).size()
	# segments of rows that are smooth among themselves: [first point, last point, is it a cliff]
	var segs: Array = []
	if wall < 0:
		segs.append([0, pts - 1, false])
	else:
		for b in 3:
			segs.append([b * BENCH, b * BENCH + 1, true])
			segs.append([b * BENCH + 1, b * BENCH + BENCH, false])
		segs.append([pts - 4, pts - 3, true])
		segs.append([pts - 3, pts - 1, false])
	var lo: int = maxi(0, i0 - 1)
	var hi: int = mini(lines.size() - 1, i1 + 1)
	for sg: Array in segs:
		var rows: int = int(sg[1]) - int(sg[0]) + 1
		if sg[2]:
			var tall := 0.0
			for i in range(lo, hi + 1, 8):
				tall = maxf(tall, (lines[i] as PackedVector2Array)[sg[1]].y - (lines[i] as PackedVector2Array)[sg[0]].y)
			rows = clampi(int(tall / 1.15) + 2, 4, 26)
		var grid := PackedVector3Array()
		grid.resize((hi - lo + 1) * rows)
		for i2 in range(lo, hi + 1):
			var s: float = (start(wall) if wall >= 0 else Z0) + i2 * STEP
			var ln: PackedVector2Array = lines[i2]
			for r in rows:
				var p: Vector2
				if sg[2]:
					var a: Vector2 = ln[sg[0]]
					var c: Vector2 = ln[sg[1]]
					p = a.lerp(c, float(r) / (rows - 1))
					if r > 0 and r < rows - 1:
						p.x += rough(wall, s, p.y, a.y, c.y)
				else:
					p = ln[int(sg[0]) + r]
				var q: Vector3
				if wall < 0:
					q = Vector3(_cx[i2] + p.x, p.y, s)
				else:
					q = at(wall, s, p.x, p.y)
				grid[(i2 - lo) * rows + r] = q
		var base: int = v.size()
		var flip: bool = wall == WEST
		for i3 in range(i0, i1 + 1):
			for r2 in rows:
				var g: int = (i3 - lo) * rows + r2
				var ia: int = g - rows if i3 > lo else g
				var ib: int = g + rows if i3 < hi else g
				var ra: int = g - 1 if r2 > 0 else g
				var rb: int = g + 1 if r2 < rows - 1 else g
				var n: Vector3 = (grid[ib] - grid[ia]).cross(grid[rb] - grid[ra])
				if flip:
					n = -n
				v.append(grid[g])
				nn.append(n.normalized() if n.length_squared() > 1e-9 else Vector3.UP)
				col.append(Color.WHITE)
		for i4 in i1 - i0:
			for r3 in rows - 1:
				var k: int = base + i4 * rows + r3
				if sg[2] and wall >= 0 and _holed(wall, v[k], v[k + rows + 1]):
					continue
				if v[k].distance_squared_to(v[k + 1]) < 1e-5 and v[k + rows].distance_squared_to(v[k + rows + 1]) < 1e-5:
					continue
				if flip:
					idx.append_array(PackedInt32Array([k, k + rows, k + 1, k + rows, k + rows + 1, k + 1]))
				else:
					idx.append_array(PackedInt32Array([k, k + 1, k + rows, k + rows, k + 1, k + rows + 1]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var faces := PackedVector3Array()
	faces.resize(idx.size())
	for t in idx.size():
		faces[t] = v[idx[t]]
	return [arr, faces]


## Is any of this piece of cliff inside one of the openings?
static func _holed(wall: int, a: Vector3, b: Vector3) -> bool:
	for id: String in HOLES:
		var h: Array = HOLES[id]
		if int(h[0]) != wall:
			continue
		var sa: float = (a.x if wall == HEAD else a.z) - float(h[1])
		var sb: float = (b.x if wall == HEAD else b.z) - float(h[1])
		var w: float = float(h[3])
		if maxf(sa, sb) < -w or minf(sa, sb) > w:
			continue
		var y: float = minf(a.y, b.y) - float(h[2])
		if maxf(a.y, b.y) - float(h[2]) < 0.05:
			continue
		var s: float = 0.0 if sa * sb < 0.0 else minf(absf(sa), absf(sb))
		if y < arch(s / w) * float(h[4]):
			return true
	return false


## The line every opening is cut to: how high it is (0..1) at `f` of its half width.
static func arch(f: float) -> float:
	return pow(maxf(0.0, 1.0 - pow(absf(f), 2.6)), 0.55)
