class_name KeepLand
extends RefCounted
## The shape of the Burnt Keep's grounds. North is -z. Worked out once into a grid (KeepLand.ensure) that the
## ground mesh, the plants and height_at all read.
##
##   south       the way in, and the outer ward       south-east  the barracks        east   the great gate, melted shut
##   south-west  the stable yard                      west        the dead garden     north-west  the kitchen yard
##   north-east  the graveyard and its chapel         north       the back lane
##   middle      the inner ward on its terrace: the burnt oak, Jackdaw Tower, and the great door of the hall
##
## Both walls are rings, given by how far out they stand at each bearing (0 = south, PI/2 = east).

const SIZE := 260.0
const HALF := 130.0
const RES := 130
const CELL := 2.0
const N := 131

const INNER := Vector2(0, -42)            # the middle of the inner ward
const TERRACE := 5.0                      # how high it stands over the outer ward
const ARRIVE := Vector2(0, 92)
const GATE := Vector2(99.5, 11.8)          # inside the melted gate
const INNER_GATE := Vector2(0, 4.5)
const DOOR := Vector2(0, -61)             # the great door of the hall
const OAK := Vector2(4, -28)
const JACKDAW := Vector2(-23, -33)
const GARDEN := Vector2(-70, -16)
const GRAVES := Vector2(72, -42)
const CHAPEL := Vector2(63, -64)
const LYCH := Vector2(64, -15)
const BARRACKS := Vector2(56, 62)
const STABLES := Vector2(-60, 64)
const KITCHEN := Vector2(-54, -72)
const COLD := Vector2(6, -96)             # the place in the back lane where the ash will not settle

const PATHS: Array = [
	[Vector2(0, 110), Vector2(2, 84), Vector2(-3, 58), Vector2(0, 30), Vector2(0, 0), Vector2(-3, -26), Vector2(0, -60)],
	[Vector2(-3, 58), Vector2(20, 50), Vector2(44, 48), Vector2(64, 44), Vector2(84, 28), Vector2(94, 12), Vector2(106, 12)],
	[Vector2(-3, 58), Vector2(-24, 52), Vector2(-46, 46), Vector2(-64, 42), Vector2(-72, 26), Vector2(-70, 10), Vector2(-70, -16), Vector2(-68, -42), Vector2(-60, -58), Vector2(-46, -76)],
	[Vector2(-46, -76), Vector2(-28, -92), Vector2(6, -96), Vector2(34, -89), Vector2(48, -78), Vector2(51, -60), Vector2(58, -44), Vector2(63, -30), Vector2(64, -15), Vector2(70, 2), Vector2(94, 12)],
	[Vector2(58, -46), Vector2(63, -54)],
	[Vector2(0, -34), Vector2(-34, -30), Vector2(-54, -28), Vector2(-70, -16)],
]

## Where the ground was levelled to build: [middle, how far, how high].
const PADS: Array = [[BARRACKS, 11.5, 0.2], [STABLES, 13.0, 0.3], [Vector2(-80, 33), 5.0, 0.3], [CHAPEL, 10.0, 4.2], [Vector2(-61, -74), 8.0, 1.2], [Vector2(-39, -85), 7.5, 0.6],
	[Vector2(98, 14), 8.0, 0.4], [Vector2(-12.5, 23), 3.0, 0.3], [Vector2(0, 100), 6.0, 0.1], [GARDEN, 9.0, 1.9], [Vector2(54, -27), 6.0, 1.9], [LYCH, 5.0, 0.7]]

static var _h := PackedFloat32Array()
static var _p := PackedFloat32Array()     # 0..1, laid cobbles
static var _d := PackedFloat32Array()     # metres outside the curtain wall (negative inside)


## How far the curtain wall stands from the middle of the place, at this bearing.
static func curtain_r(a: float) -> float:
	return 104.0 + 2.4 * sin(2.0 * a + 0.6) + 1.8 * sin(5.0 * a + 1.0)


static func inner_r(a: float) -> float:
	return 45.0 + 1.8 * sin(3.0 * a) + 1.4 * cos(4.0 * a)


static func on_curtain(a: float, inward: float = 0.0) -> Vector2:
	return Vector2(sin(a), cos(a)) * (curtain_r(a) - inward)


static func on_inner(a: float, inward: float = 0.0) -> Vector2:
	return INNER + Vector2(sin(a), cos(a)) * (inner_r(a) - inward)


static func outside(x: float, z: float) -> float:
	return Vector2(x, z).length() - curtain_r(atan2(x, z))


static func beyond_inner(x: float, z: float) -> float:
	return Vector2(x - INNER.x, z - INNER.y).length() - inner_r(atan2(x - INNER.x, z - INNER.y))


static func ensure() -> void:
	if not _h.is_empty():
		return
	var nz := FastNoiseLite.new()
	nz.seed = 518
	nz.frequency = 0.03
	nz.fractal_octaves = 3
	_h.resize(N * N)
	_p.resize(N * N)
	_d.resize(N * N)
	for j in N:
		for i in N:
			var q := Vector2(i * CELL - HALF, j * CELL - HALF)
			var k: int = j * N + i
			var dc: float = outside(q.x, q.y)
			_d[k] = dc
			var worn := 0.0
			if dc < 3.0:
				var lane := 1e9
				for l: Array in PATHS:
					for m in l.size() - 1:
						lane = minf(lane, q.distance_to(Geometry2D.get_closest_point_to_segment(q, l[m], l[m + 1])))
				worn = 1.0 - smoothstep(1.9, 3.6, lane + nz.get_noise_2d(q.x * 5.0, q.y * 5.0) * 1.6)
				worn = maxf(worn, 1.0 - smoothstep(13.0, 18.0, q.distance_to(Vector2(0, -44)) + nz.get_noise_2d(q.x * 3.0, q.y * 3.0) * 4.0))
				worn = maxf(worn, 1.0 - smoothstep(7.0, 10.0, q.distance_to(Vector2(-3, 58)) + nz.get_noise_2d(q.x * 3.0, q.y * 3.0) * 4.0))
				if q.distance_to(CHAPEL) < 9.0 or q.distance_to(OAK) < 6.0:
					worn = 0.0
			_p[k] = worn
			var rough: float = nz.get_noise_2d(q.x, q.y) * 1.5 * (1.0 - worn * 0.5)
			var h: float = rough * 0.6
			# the graveyard is all hummocks, on a rise, and the chapel on a knoll
			var g: float = 1.0 - smoothstep(24.0, 40.0, q.distance_to(GRAVES))
			h += g * (2.4 + nz.get_noise_2d(q.x * 3.2 + 50.0, q.y * 3.2) * 1.1 * (1.0 - worn))
			h += 1.5 * (1.0 - smoothstep(10.0, 19.0, q.distance_to(CHAPEL)))
			h += 1.8 * (1.0 - smoothstep(18.0, 34.0, q.distance_to(GARDEN)))
			h += 1.0 * (1.0 - smoothstep(14.0, 30.0, q.distance_to(KITCHEN)))
			for pad: Array in PADS:
				var off: float = q.distance_to(pad[0])
				if off < float(pad[1]) + 8.0:
					h = lerpf(float(pad[2]), h, smoothstep(float(pad[1]), float(pad[1]) + 8.0, off))
			# the terrace of the inner ward, held up by its wall
			var di: float = beyond_inner(q.x, q.y)
			h = lerpf(TERRACE + rough * 0.15, h, smoothstep(-1.4, 1.6, di))
			# the ramp up to the inner gate, and the few steps down through the garden postern
			if q.y > -3.0 and q.y < 32.0:
				var ramp: float = TERRACE * clampf((31.0 - q.y) / 22.0, 0.0, 1.0)
				h = lerpf(h, ramp, 1.0 - smoothstep(4.0, 10.5, absf(q.x)))
			if absf(q.y + 29.0) < 7.0 and q.x < -34.0 and q.x > -58.0:
				var steps: float = lerpf(2.0, TERRACE, smoothstep(-55.0, -41.0, q.x))
				h = lerpf(steps, h, smoothstep(2.6, 5.5, absf(q.y + 29.0)))
			# beyond the wall the moor falls away
			h -= smoothstep(1.5, 16.0, dc) * 3.5
			_h[k] = h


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


static func path(x: float, z: float) -> float:
	return _read(_p, x, z)
