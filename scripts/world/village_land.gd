class_name VillageLand
extends RefCounted
## The lie of Hearthvale: a valley floor with a pond and a river in it, and the mountains that close it in.
##
## Everything is worked out once a run onto one grid (`B`, before the barrow and the gorge are dug), on every core, and read
## from there, so that the ground that is drawn, walked on and asked about is the same ground.
##
## The mountains stand on a foot that wanders (`FOOT`: how far out it is at each bearing), with spurs that come down into the
## valley and bays between them. Behind the foot there is always a face too steep to walk (13 m or more): that is what keeps
## her in, and tools/test_hearthvale walks the whole of it looking for a way up. Above the face the ridges do as they like.

const SIZE := 190.0
const RES := 240
const N := RES + 1
const HALF := SIZE * 0.5
const CELL := SIZE / RES

## Bearing (degrees from north, clockwise) -> [where the foot is, how high the first face is, how high the crests behind it].
const RING: Array = [
	[0.0, 57.0, 15.0, 24.0], [18.0, 50.0, 14.0, 30.0], [31.0, 41.0, 13.0, 27.0], [44.0, 52.0, 15.0, 30.0], [62.0, 58.0, 15.0, 28.0], [90.0, 60.0, 15.0, 24.0],
	[112.0, 60.0, 14.0, 27.0], [130.0, 60.0, 15.0, 31.0], [147.0, 53.0, 17.0, 46.0], [160.0, 47.5, 14.0, 37.0], [174.0, 55.0, 15.0, 31.0], [192.0, 59.0, 14.0, 25.0], [207.0, 58.0, 14.0, 29.0],
	[222.0, 57.0, 18.0, 48.0], [240.0, 59.0, 17.0, 50.0], [256.0, 54.0, 14.0, 34.0], [267.0, 60.0, 14.0, 33.0], [280.0, 53.0, 15.0, 42.0], [292.0, 47.5, 16.0, 47.0], [305.0, 54.0, 19.0, 60.0],
	[320.0, 57.0, 17.0, 46.0], [334.0, 44.0, 13.0, 31.0], [347.0, 51.0, 14.0, 26.0], [360.0, 57.0, 15.0, 24.0]]

## The river, from the snow to the gorge: [x, z, the water's height, half its width, how deep in the middle].
const RIVER: Array = [
	[-93.0, -26.0, 33.0, 0.9, 0.4], [-80.0, -16.0, 26.5, 1.0, 0.4], [-70.0, -11.0, 20.5, 1.1, 0.5], [-63.6, -7.0, 16.2, 1.3, 0.5], [-61.0, -5.8, 15.6, 1.4, 0.5],
	[-57.2, -4.2, 1.62, 2.6, 1.2], [-53.0, -2.6, 1.55, 4.4, 2.3], [-48.0, 1.0, 1.50, 2.7, 1.0], [-44.0, 7.0, 1.42, 1.9, 0.55], [-42.6, 14.0, 1.32, 1.9, 0.50], [-44.4, 22.0, 1.05, 2.1, 0.60],
	[-43.0, 30.0, 0.80, 2.4, 1.1], [-36.5, 35.8, 0.72, 2.9, 1.75], [-28.0, 36.4, 0.62, 2.2, 0.75], [-19.0, 33.6, 0.42, 2.0, 0.55], [-9.0, 35.0, 0.26, 2.1, 0.65], [1.0, 36.6, 0.16, 2.2, 0.75],
	[10.5, 35.6, 0.05, 2.9, 1.8], [17.0, 30.6, -0.18, 2.3, 0.8], [19.4, 25.0, -0.28, 2.3, 0.9], [20.4, 21.0, -0.30, 2.6, 1.3]]
const OUTFLOW: Array = [[25.2, 20.2, -0.30, 2.0, 1.1], [29.0, 24.8, -0.32, 1.8, 0.6], [34.0, 27.2, -0.36, 1.8, 0.55], [39.0, 26.8, -0.42, 1.7, 0.5], [47.0, 26.2, -0.50, 1.6, 0.45]]
const FALL_LIP := Vector2(-61.0, -5.8)
const PLUNGE := Vector2(-53.0, -2.6)
const FAR_BANK := 6.5            # metres of ground on either side that give way to it

static var B := PackedFloat32Array()          # the ground
static var A := PackedFloat32Array()          # ...with the barrow dug into it: what is drawn and stood on
static var wet := PackedFloat32Array()        # metres from the river's edge, negative in the water (99 where there is none near)
static var top := PackedFloat32Array()        # how high the river is there
static var courses: Array = []                # two lines, each [Vector3 (x, level, z), half width, depth, metres along] every half metre
static var _nz: FastNoiseLite
static var _rough: FastNoiseLite


## `asker`: who waits for it with the picture going on (Outdoor.finished), if anybody does.
static func ready(asker: Outdoor = null) -> void:
	if not B.is_empty():
		return
	_nz = FastNoiseLite.new()                 # the same rolling ground Hearthvale has always had (Outdoor.setup(31))
	_nz.seed = 31
	_nz.frequency = 0.018
	_nz.fractal_octaves = 4
	_rough = FastNoiseLite.new()
	_rough.seed = 907
	_rough.frequency = 0.02
	_rough.fractal_octaves = 3
	_courses()
	var b := PackedFloat32Array()
	b.resize(N * N)
	wet.resize(N * N)
	wet.fill(99.0)
	top.resize(N * N)
	var hold := {"rows": []}
	(hold["rows"] as Array).resize(N)
	var id: int = WorkerThreadPool.add_group_task(func(j: int) -> void:
		var row := PackedFloat32Array()
		row.resize(N)
		for i in N:
			row[i] = natural(i * CELL - HALF, j * CELL - HALF)
		hold["rows"][j] = row, N, -1, true, "hearthvale")
	if asker != null:
		await asker.finished(id)
	else:
		WorkerThreadPool.wait_for_group_task_completion(id)
	for j in N:
		var row: PackedFloat32Array = hold["rows"][j]
		for i in N:
			b[j * N + i] = row[i]
	_carve(b)
	for j in N:
		for i in N:
			var x: float = i * CELL - HALF
			var z: float = j * CELL - HALF
			var pond: float = Vector2(x - Village.POND.x, z - Village.POND.y).length()
			if pond < 7.0:
				# the pond is a proper basin: a shelving bank, then deep enough in the middle to swim and dive
				b[j * N + i] = lerpf(b[j * N + i], VillageBuild.POND_BED, 1.0 - smoothstep(2.2, 6.9, pond))
	A = b.duplicate()
	for j in N:
		for i in N:
			A[j * N + i] = BarrowMouth.cut(i * CELL - HALF, j * CELL - HALF, b[j * N + i])
	B = b


# ---------------------------------------------------------------- the valley and its mountains

## The ring at a bearing: Vector3(foot, face, crest).
static func ring(deg: float) -> Vector3:
	for k in range(1, RING.size()):
		if deg <= float(RING[k][0]):
			var u: float = smoothstep(float(RING[k - 1][0]), float(RING[k][0]), deg)
			return Vector3(lerpf(RING[k - 1][1], RING[k][1], u), lerpf(RING[k - 1][2], RING[k][2], u), lerpf(RING[k - 1][3], RING[k][3], u))
	return Vector3(57, 15, 24)


static func _ridge(x: float, z: float, f: float) -> float:
	var r: float = 1.0 - absf(_rough.get_noise_2d(x * f, z * f)) * 2.2
	return r * r if r > 0.0 else 0.0


## Where the north road goes out between two crags, and where the bridge road goes out across the gorge: 1 on the road, 0 clear of it.
static func ways(x: float, z: float) -> float:
	var north: float = (1.0 - smoothstep(5.0, 11.0 + 2.0 * sin(z * 0.16) * smoothstep(-66.0, -74.0, z), absf(x))) * smoothstep(0.0, -30.0, z)
	var east: float = (1.0 - smoothstep(7.0, 13.0 + maxf(0.0, x - 80.0) * 0.6, absf(z))) * smoothstep(0.0, 30.0, x)
	return maxf(north, east)


static func mountain(x: float, z: float) -> float:
	var d: float = Vector2(x, z).length()
	if d < 32.0:
		return 0.0
	# the line of the foot is broken twice over: big shoulders, and gullies cut into them
	var wx: float = x + 5.0 * _rough.get_noise_2d(x * 1.1 + 300.0, z * 1.1)
	var wz: float = z + 5.0 * _rough.get_noise_2d(x * 1.1, z * 1.1 + 300.0)
	var r: Vector3 = ring(fposmod(rad_to_deg(atan2(wx, -wz)), 360.0))
	var s: float = Vector2(wx, wz).length() - r.x
	var deep: float = _ridge(x + 80.0, z - 40.0, 1.5)
	s -= (6.5 * deep + 2.6 * _ridge(x - 30.0, z + 60.0, 3.6)) * smoothstep(-4.0, 5.0, s) * (1.0 - smoothstep(24.0, 46.0, s))
	if s < -9.0:
		return 0.0
	var fans: float = _rough.get_noise_2d(x * 1.7, z * 1.7 + 90.0)
	var h: float = (1.9 + 5.5 * maxf(0.0, fans)) * pow(smoothstep(-9.0, 1.5, s), 2.0)      # scree and turf banked against it
	h += r.y * (1.06 + 0.75 * _rough.get_noise_2d(x * 1.3 + 700.0, z * 1.3)) * smoothstep(0.0, 7.6, s)
	var back: float = maxf(0.0, s - 6.0)
	if back > 0.0:
		var crests: float = 0.30 + 0.62 * _ridge(x, z, 0.95) + 0.22 * _ridge(x + 500.0, z, 2.6)
		h += (r.z - r.y) * 1.25 * crests * smoothstep(0.0, 34.0, back)
		h += 1.4 * _rough.get_noise_2d(x * 6.0, z * 6.0) * smoothstep(0.0, 8.0, back)
	# the walls of the gorge are only so tall: the heights stand back from it
	var by: float = 1.0 - smoothstep(13.0, 27.0, absf(x - 49.5))
	if by > 0.0 and h > 18.0:
		h = lerpf(h, 18.0 + (h - 18.0) * 0.30, by)
	return h


## Beyond the edge of the ground she can walk: the same mountains going on, and a higher range behind them with snow on it.
static func beyond(x: float, z: float) -> float:
	var d: float = Vector2(x, z).length()
	var far: float = smoothstep(110.0, 270.0, d)
	var h: float = mountain(x, z) * (1.0 - 0.35 * far)
	var high: float = 0.16 + 0.80 * _ridge(x, z + 700.0, 0.26) + 0.20 * _ridge(x + 900.0, z, 0.62)
	h += 118.0 * high * far
	# the field is east, low and wide; the pass goes on north and is closed by the next hill
	var plain: float = smoothstep(90.0, 130.0, x) * (1.0 - smoothstep(0.30, 0.62, absf(z) / maxf(x, 1.0)))
	h = lerpf(h, 3.0 + 14.0 * _ridge(x, z, 0.8) * smoothstep(120.0, 380.0, x), plain)
	var road: float = ways(x, z)
	if z < 0.0 and absf(x) < 30.0:
		road *= 1.0 - smoothstep(-100.0, -170.0, z)
	if x > 0.0 and absf(z) < 60.0:
		road *= 1.0 - smoothstep(95.0, 130.0, x)
	return h * (1.0 - road) - 0.4 * smoothstep(95.0, 100.0, maxf(absf(x), absf(z)))


## The ground as it would be with no water in it.
static func natural(x: float, z: float) -> float:
	var d: float = Vector2(x, z).length()
	var pond: float = Vector2(x - Village.POND.x, z - Village.POND.y).length()
	var h: float = _nz.get_noise_2d(x, z) * 3.0 * smoothstep(22.0, 48.0, d) * smoothstep(7.6, 12.0, pond)      # level banks round the pond
	var road: float = ways(x, z)
	h += mountain(x, z) * (1.0 - road)
	h *= 1.0 - road * 0.8
	# the shrine hill, and the rise to the bridge
	h += 6.5 * exp(-maxf(0.0, Vector2(x - Village.SHRINE.x, z - Village.SHRINE.y).length_squared() - 15.0) / 84.0)      # level on top, for the shrine to stand on
	var east: float = (1.0 - smoothstep(7.0, 13.0, absf(z))) * smoothstep(0.0, 30.0, x)
	h += 1.6 * smoothstep(28.0, 42.0, x) * (1.0 - smoothstep(44.0, 45.0, x)) * east
	return h


# ---------------------------------------------------------------- the river

static func _courses() -> void:
	courses.clear()
	for list: Array in [RIVER, OUTFLOW]:
		var line: Array = []
		var gone := 0.0
		for k in list.size() - 1:
			var p0: Array = list[maxi(k - 1, 0)]
			var p1: Array = list[k]
			var p2: Array = list[k + 1]
			var p3: Array = list[mini(k + 2, list.size() - 1)]
			var n: int = maxi(2, int(Vector2(p2[0] - p1[0], p2[1] - p1[1]).length() / 0.5))
			for i in n + (1 if k == list.size() - 2 else 0):
				var u: float = float(i) / n
				var x: float = cubic_interpolate(p1[0], p2[0], p0[0], p3[0], u)
				var z: float = cubic_interpolate(p1[1], p2[1], p0[1], p3[1], u)
				var at := Vector3(x, lerpf(p1[2], p2[2], u), z)
				if not line.is_empty():
					var was: Vector3 = line[line.size() - 1][0]
					gone += Vector2(at.x - was.x, at.z - was.z).length()
				line.append([at, lerpf(p1[3], p2[3], u), lerpf(p1[4], p2[4], u), gone])
		courses.append(line)


static func _carve(b: PackedFloat32Array) -> void:
	# for every point near it: how far to the edge of the water, and how high and deep the water is at the nearest place
	var deep := PackedFloat32Array()
	deep.resize(N * N)
	var wide := PackedFloat32Array()
	wide.resize(N * N)
	for line: Array in courses:
		for e: Array in line:
			var at: Vector3 = e[0]
			var reach: float = float(e[1]) + FAR_BANK + 1.0
			for j in range(maxi(0, int((at.z - reach + HALF) / CELL)), mini(N, int((at.z + reach + HALF) / CELL) + 2)):
				for i in range(maxi(0, int((at.x - reach + HALF) / CELL)), mini(N, int((at.x + reach + HALF) / CELL) + 2)):
					var off: float = Vector2(i * CELL - HALF - at.x, j * CELL - HALF - at.z).length() - float(e[1])
					var k: int = j * N + i
					if off < wet[k]:
						wet[k] = off
						top[k] = at.y
						deep[k] = e[2]
						wide[k] = e[1]
	for k in N * N:
		var off: float = wet[k]
		if off > FAR_BANK:
			continue
		var h: float
		if off < 0.0:
			var u: float = clampf(-off / maxf(0.4, wide[k]), 0.0, 1.0)
			h = top[k] - deep[k] * (1.0 - (1.0 - u) * (1.0 - u)) + 0.02
		else:
			h = top[k] + 0.30 * smoothstep(0.0, 0.9, off)
		b[k] = lerpf(h, b[k], smoothstep(0.7, FAR_BANK, off))


static func _at(a: PackedFloat32Array, x: float, z: float) -> float:
	var fx: float = clampf((x + HALF) / CELL, 0.0, RES - 0.0005)
	var fz: float = clampf((z + HALF) / CELL, 0.0, RES - 0.0005)
	var i: int = int(fx)
	var j: int = int(fz)
	var u: float = fx - i
	var w: float = fz - j
	var k: int = j * N + i
	if u + w <= 1.0:
		return a[k] + u * (a[k + 1] - a[k]) + w * (a[k + N] - a[k])
	return a[k + N + 1] + (1.0 - u) * (a[k + N] - a[k + N + 1]) + (1.0 - w) * (a[k + 1] - a[k + N + 1])


static func base(x: float, z: float) -> float:
	if B.is_empty():
		ready()
	return _at(B, x, z)


static func ground(x: float, z: float) -> float:
	if B.is_empty():
		ready()
	return _at(A, x, z)


## Metres to the river's edge: negative in it, 99 where it is nowhere near.
static func bank(x: float, z: float) -> float:
	if B.is_empty():
		ready()
	return _at(wet, x, z)


## The river's level here, or -INF.
static func level(x: float, z: float) -> float:
	if bank(x, z) > 0.25 or absf(x) > HALF or absf(z) > HALF:
		return -INF
	return top[clampi(roundi((z + HALF) / CELL), 0, RES) * N + clampi(roundi((x + HALF) / CELL), 0, RES)]


## The point on the river nearest to (x, z): [index of the course, index in it].
static func nearest(x: float, z: float) -> Array:
	ready()
	var best: Array = [0, 0]
	var d := 1e9
	for c in courses.size():
		for i in (courses[c] as Array).size():
			var p: Vector3 = courses[c][i][0]
			var q: float = (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z)
			if q < d:
				d = q
				best = [c, i]
	return best
