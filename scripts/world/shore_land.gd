class_name ShoreLand
extends RefCounted
## The shape of the Far Shore: what is under the water as well as what stands out of it. North is -z; high water is
## y = 0. Worked out once into a grid (ShoreLand.ensure) that the ground mesh, the plants, the water and height_at read.
##
##   north        the ferry jetty and Slackwater, on its stilts     north-west  the reed beds
##   east         Lamp Rock                                         middle      the drowned road, orchard and church
##   south-east   the Two Sisters and the Long Bar                  west        Gannet Head, and the Needle off it
##   far south    the Throat (the sea cave)     south-east corner   the Kettle     south-west  the wreck of the Prudence

const SIZE := 280.0
const HALF := 140.0
const RES := 160
const CELL := 1.75
const N := 161
const EBB := 0.6                          # how far the water has fallen once the tide has turned

const VILLAGE := Vector2(0, -74)
const JETTY := Vector2(0, -106)           # where the ferry puts in
const CHIMNEY := Vector2(14, -60)         # the smokehouse
const STEPS := Vector2(0, -47)            # the lantern steps, where the drowned road begins
const HOLM := Vector2(-36, -92)
const REEDS := Vector2(-74, -80)
const LAMP := Vector2(90, -42)
const HALFPENNY := Vector2(34, -22)
const SISTER := Vector2(44, 16)
const PINE := Vector2(41.5, 11)
const LITTLE := Vector2(86, 42)
const GANNET := Vector2(-88, 6)
const NEEDLE := Vector2(-54, -26)
const CHURCH := Vector2(1.5, 18)
const THROAT := Vector2(10, 104)
const MOUTH := Vector2(10, 88)            # the cave's mouth, looking north
const KETTLE := Vector2(82, 88)
const TONGS := Vector2(-86, 76)
const WRECK := Vector2(-40, 92)
const ANCHOR1 := Vector2(-5.4, 62)        # where the two marks cross
const ANCHOR2 := Vector2(-46, 52)         # where the white stones point
const HOME := Vector2(-33, 34)            # Eben's house, under the water

## [middle, how far out dry land goes, how high it stands, how steep its shore is (1 = a wide beach)]
const ISLANDS: Array = [
	[HOLM, 13.0, 2.0, 1.0], [LAMP, 14.5, 2.5, 0.6], [HALFPENNY, 6.5, 1.3, 1.0], [SISTER, 21.0, 5.4, 1.0], [LITTLE, 15.0, 3.6, 1.0],
	[Vector2(-82, 8), 23.0, 2.2, 0.7], [THROAT, 27.0, 3.0, 0.5], [Vector2(82, 88), 7.0, -0.8, 0.5], [Vector2(-54, -26), 4.0, -0.5, 0.45], [TONGS, 6.0, -0.4, 0.5],
	[Vector2(-104, -40), 7.0, 1.6, 0.8],
]
const ROAD: Array[Vector2] = [Vector2(0, -46), Vector2(-4, -32), Vector2(-3, -10), Vector2(-6, 10), Vector2(-10, 25), Vector2(-22, 31), Vector2(-34, 40), Vector2(-46, 40)]
const ORCHARD := Vector2(-28, 6)
## Deep channels, cut last: [from, to, half width, how deep]
const CHANNELS: Array = [[Vector2(60, -96), Vector2(58, -40), 12.0, -9.0], [Vector2(58, -40), Vector2(14, -8), 8.0, -8.0], [Vector2(-60, 60), Vector2(40, 64), 11.0, -10.5], [Vector2(40, 64), Vector2(118, 66), 10.0, -9.5], [Vector2(-118, 40), Vector2(-60, 60), 10.0, -9.0]]
const PADS: Array = [[CHURCH, 9.0, -6.6], [Vector2(-22, 31), 15.0, -6.4], [HOME, 8.0, -6.4], [ANCHOR2, 9.0, -4.6], [Vector2(-62, 36), 13.0, -3.3], [Vector2(10, 82), 7.0, -3.2]]

static var _h := PackedFloat32Array()
static var _p := PackedFloat32Array()     # 0..1: the road, and trodden paths
static var _d := PackedFloat32Array()     # metres outside the nearest island's water line (negative on land)


static func road_dist(q: Vector2) -> float:
	var best := 1e9
	for m in ROAD.size() - 1:
		best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, ROAD[m], ROAD[m + 1])))
	return best


static func ensure() -> void:
	if not _h.is_empty():
		return
	var h := PackedFloat32Array()
	h.resize(N * N)
	_p.resize(N * N)
	_d.resize(N * N)
	var rows: Array = []
	rows.resize(N)
	var id: int = WorkerThreadPool.add_group_task(func(j: int) -> void: rows[j] = _row(j), N, -1, true, "shore land")
	WorkerThreadPool.wait_for_group_task_completion(id)
	for j in N:
		var r: Array = rows[j]
		for i in N:
			h[j * N + i] = r[0][i]
			_p[j * N + i] = r[1][i]
			_d[j * N + i] = r[2][i]
	_h = h


static func _row(j: int) -> Array:
	var nz := FastNoiseLite.new()
	nz.seed = 77
	nz.frequency = 0.028
	nz.fractal_octaves = 3
	var hs := PackedFloat32Array()
	var ps := PackedFloat32Array()
	var ds := PackedFloat32Array()
	for i in N:
		var q := Vector2(i * CELL - HALF, j * CELL - HALF)
		var rough: float = nz.get_noise_2d(q.x, q.y)
		var fine: float = nz.get_noise_2d(q.x * 4.0 + 90.0, q.y * 4.0)
		var h: float = -6.6 + rough * 2.6 + fine * 0.5 - smoothstep(112.0, 140.0, q.length()) * 5.0
		# the shelf the village stands on
		h = lerpf(-2.5 + fine * 0.35, h, smoothstep(30.0, 52.0, (q - VILLAGE).length() + rough * 8.0))
		var near := 1e9
		for e: Array in ISLANDS:
			var ang: Vector2 = q - (e[0] as Vector2)
			if ang.length() > 80.0:
				continue
			var d: float = ang.length() - float(e[1]) - nz.get_noise_2d(q.x * 1.6 + 30.0, q.y * 1.6) * 5.0 * clampf(float(e[1]) / 12.0, 0.4, 1.2)
			near = minf(near, d)
			var wide: float = float(e[3])
			var up: float
			if d < 0.0:
				var k: float = clampf(-d / maxf(float(e[1]), 1.0), 0.0, 1.0)
				up = lerpf(0.0, float(e[2]), smoothstep(0.0, 0.75, k)) + minf(-d, 5.0) * 0.12
				if float(e[2]) < 0.0:
					up = float(e[2])
			else:
				var o: float = d / wide
				up = -0.17 * minf(o, 9.0) - 0.11 * clampf(o - 9.0, 0.0, 60.0) - 0.006 * maxf(0.0, o - 9.0) * maxf(0.0, o - 9.0)
				if float(e[2]) < 0.0:
					up += float(e[2])
			up += fine * 0.22 * smoothstep(1.0, 6.0, absf(d))
			var hk: float = maxf(2.5 - absf(h - up), 0.0) / 2.5
			h = maxf(h, up) + (hk * hk * 0.6 if up < -0.8 else 0.0)
		# the Long Bar: ankle deep between the Sisters at high water, dry when the tide is out
		var bar: float = q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(58, 25), Vector2(76, 36)))
		h = lerpf(maxf(h, -0.38 + fine * 0.08), h, smoothstep(2.6, 11.0, bar + rough * 2.0))
		# the reed beds: mud and ankle-deep water, with one hidden pool
		var rd: float = q.distance_to(REEDS)
		var lane: float = q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(-46, -106), REEDS))
		var mud: float = -0.42 + fine * 0.3
		mud = lerpf(-1.9, mud, smoothstep(5.0, 8.0, rd))
		mud = lerpf(-2.0, mud, smoothstep(2.2, 4.5, lane))
		h = lerpf(mud, h, smoothstep(19.0, 30.0, rd + rough * 7.0))
		for c: Array in CHANNELS:
			var cd: float = q.distance_to(Geometry2D.get_closest_point_to_segment(q, c[0], c[1])) + rough * 4.0
			# (it takes hold gradually as the water deepens, so that no beach ends in a step)
			h = lerpf(h, minf(h, float(c[3])), (1.0 - smoothstep(float(c[2]) * 0.4, float(c[2]) * 1.6, cd)) * smoothstep(-1.0, -3.4, h))
		for pad: Array in PADS:
			var off: float = q.distance_to(pad[0])
			if off < float(pad[1]) + 9.0:
				h = lerpf(float(pad[2]) + fine * 0.12, h, smoothstep(float(pad[1]) * 0.7, float(pad[1]) + 9.0, off))
		h = lerpf(minf(h, -10.0), h, smoothstep(5.0, 13.0, q.distance_to(ANCHOR1)))
		# the way in to the sea cave stays under water to the back
		h = lerpf(minf(h, -3.2), h, smoothstep(5.2, 9.5, q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(10, 70), Vector2(10, 103)))))
		# the drowned road runs down from the steps, worn into the bed and paved
		var rr: float = road_dist(q)
		var paved: float = 1.0 - smoothstep(1.7, 2.7, rr + fine * 0.8)
		var worn: float = paved
		for tr: Array in [[Vector2(-63, 13.5), Vector2(-70.5, 12.0)], [Vector2(24, 18), Vector2(41, 12)], [Vector2(41, 12), Vector2(58, 25)], [Vector2(78, 38), Vector2(90, 46)], [Vector2(-28, -84), Vector2(-44, -97)]]:
			worn = maxf(worn, 0.9 * (1.0 - smoothstep(0.7, 2.0, q.distance_to(Geometry2D.get_closest_point_to_segment(q, tr[0], tr[1])) + rough * 1.6)))
		hs.append(h)
		ps.append(worn)
		ds.append(near)
	return [hs, ps, ds]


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


## Metres outside the nearest shore line (negative on land).
static func offshore(x: float, z: float) -> float:
	return _read(_d, x, z)


## The depths as a picture, for the water to colour itself by: 0 = 12 m down, 1 = 2 m up.
static func depth_image() -> ImageTexture:
	var img := Image.create(N, N, false, Image.FORMAT_RF)
	for j in N:
		for i in N:
			img.set_pixel(i, j, Color(_h[j * N + i], 0, 0))
	return ImageTexture.create_from_image(img)
