class_name NestwoodLand
extends RefCounted
## The shape of Nestwood: high wooded banks with sunken lanes and glades worn down into them. North is -z.
## Worked out once into a grid (NestwoodLand.ensure) that the ground mesh, the plants and height_at all read.
##
##   north-west  the way in from Sunreach Field, and the first glade        middle  the Great Hollow, under Highbough
##   west, north the other two glades of the Turnabout                      south   the Still Pool
##   east        the Cuttings, where people once felled the big trees       south-east  the Mother Tree
##
## The three glades are not joined to anything: their lanes run into mist, and the mist decides (Nestwood._turn).

const SIZE := 300.0
const HALF := 150.0
const RES := 150
const CELL := 2.0
const N := 151
const BANK := 9.0

const DOOR := Vector2(-127, -127)         # the way out to the field
const GLADE_A := Vector2(-84, -84)
const GLADE_B := Vector2(-96, 20)
const GLADE_C := Vector2(20, -104)
const HOLLOW := Vector2(0, 10)
const POOL := Vector2(-50, 92)
const POOL_R := 14.0
const POOL_Y := -0.45
const ISLET := Vector2(-46, 95)
const CUTTINGS := Vector2(96, -32)
const MOTHER := Vector2(84, 84)
const HEDGE := Vector2(45, 51)            # the briar across the low road to the Mother Tree

const ROOMS: Array = [[GLADE_A, 11.0], [GLADE_B, 11.0], [GLADE_C, 12.0], [HOLLOW, 38.0], [POOL, 18.0], [CUTTINGS, 21.0], [MOTHER, 27.0]]

const LANES: Array = [
	[Vector2(-134, -134), Vector2(-112, -116), Vector2(-100, -96), GLADE_A],
	[GLADE_A, Vector2(-62, -106), Vector2(-40, -112)],
	[GLADE_A, Vector2(-58, -79), Vector2(-38, -70)],
	[GLADE_A, Vector2(-93, -58), Vector2(-98, -36)],
	[GLADE_B, Vector2(-98, 4), Vector2(-104, -10)],
	[GLADE_B, Vector2(-118, 28), Vector2(-130, 42)],
	[GLADE_B, Vector2(-94, 44), Vector2(-104, 64)],
	[GLADE_B, Vector2(-74, 26), Vector2(-60, 16)],
	[GLADE_C, Vector2(0, -108), Vector2(-14, -100)],
	[GLADE_C, Vector2(44, -112), Vector2(64, -104)],
	[GLADE_C, Vector2(26, -82), Vector2(16, -66)],
	[HOLLOW, Vector2(-40, -8), Vector2(-56, -20), Vector2(-60, -36)],
	[HOLLOW, Vector2(-20, 46), Vector2(-34, 64), POOL],
	[HOLLOW, Vector2(40, 2), Vector2(62, -8), CUTTINGS],
	[HOLLOW, Vector2(30, 38), Vector2(52, 58), MOTHER],
]

static var _h := PackedFloat32Array()
static var _d := PackedFloat32Array()     # metres from the edge of the open ground: < 0 inside, > 0 up the banks
static var _p := PackedFloat32Array()     # 0..1, worn path


static func ensure() -> void:
	if not _h.is_empty():
		return
	var nz := FastNoiseLite.new()
	nz.seed = 404
	nz.frequency = 0.02
	nz.fractal_octaves = 3
	_h.resize(N * N)
	_d.resize(N * N)
	_p.resize(N * N)
	for j in N:
		for i in N:
			var q := Vector2(i * CELL - HALF, j * CELL - HALF)
			var d := 1e9
			var lane := 1e9
			for r: Array in ROOMS:
				d = minf(d, q.distance_to(r[0]) - float(r[1]))
			for l: Array in LANES:
				for k in l.size() - 1:
					lane = minf(lane, q.distance_to(Geometry2D.get_closest_point_to_segment(q, l[k], l[k + 1])))
			d = minf(d, lane - 3.4) + nz.get_noise_2d(q.x * 4.0, q.y * 4.0) * 2.2
			var floor_h: float = nz.get_noise_2d(q.x * 1.6 + 90.0, q.y * 1.6) * 0.9
			var bank: float = BANK + nz.get_noise_2d(q.x, q.y + 300.0) * 5.0
			bank += 6.0 * (1.0 - smoothstep(48.0, 78.0, q.distance_to(HOLLOW)))
			bank += pow(smoothstep(118.0, 150.0, maxf(absf(q.x), absf(q.y))), 1.4) * 16.0
			var h: float = lerpf(floor_h, bank, smoothstep(0.0, 6.0, d))
			var pd: float = q.distance_to(POOL)
			if pd < POOL_R + 3.0:
				h = lerpf(h, -3.6, smoothstep(POOL_R + 1.0, POOL_R - 6.0, pd))
			var iz: float = q.distance_to(ISLET)
			if iz < 5.0:
				h = maxf(h, lerpf(0.9, -2.6, smoothstep(1.6, 5.0, iz)))
			var k2: int = j * N + i
			_h[k2] = h
			_d[k2] = d
			var worn: float = 1.0 - smoothstep(1.0, 2.4, lane)
			if pd < POOL_R + 3.0 or q.distance_to(MOTHER) < 12.0:
				worn = 0.0
			_p[k2] = worn


static func _read(a: PackedFloat32Array, x: float, z: float) -> float:
	var gx: float = clampf((x + HALF) / CELL, 0.0, N - 1.001)
	var gz: float = clampf((z + HALF) / CELL, 0.0, N - 1.001)
	var i: int = int(gx)
	var j: int = int(gz)
	var fx: float = gx - i
	var fz: float = gz - j
	var k: int = j * N + i
	# the same two triangles the ground mesh is cut into, so nothing floats or sinks
	if fx + fz <= 1.0:
		return a[k] + (a[k + 1] - a[k]) * fx + (a[k + N] - a[k]) * fz
	return a[k + N + 1] + (a[k + N] - a[k + N + 1]) * (1.0 - fx) + (a[k + 1] - a[k + N + 1]) * (1.0 - fz)


static func height(x: float, z: float) -> float:
	return _read(_h, x, z)


## Metres from the edge of the open ground: negative inside lanes and glades, positive up on the banks.
static func edge(x: float, z: float) -> float:
	return _read(_d, x, z)


static func path(x: float, z: float) -> float:
	return _read(_p, x, z)
