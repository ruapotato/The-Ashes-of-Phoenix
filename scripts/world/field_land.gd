class_name FieldLand
extends RefCounted
## The shape of Sunreach Field: where everything stands, the height of the ground, the roads, the regions and
## the colour of the earth. It is all worked out once per run into a grid (on every core), and Field, the
## vegetation and the map read that grid - so the mesh, the collider and height_at() always agree.
##
## Sunstone Circle at the origin, north is -z. Roughly a kilometre across:
##   west  - the rim of the gorge, and the road to Hearthvale          east  - the walls of Sunreach
##   north - the Cinder Slopes climbing to the Pyre Pass                south - the fen, and Mirrormere's open water
##   north-west - Keepmoor and the Burnt Keep     north-east - Millbrook Vale, the Windscar, the Rising Canyon
##   south-west - Kite Downs                      south-east - the Eaves of Nestwood

const SIZE := 1040.0
const HALF := 520.0
const CELL := 2.5
const N := 417                       # grid points per side
const WATER_Y := -0.6
const BASE := 2.5                    # the level of the open country

# ---- places
const LAKE := Vector2(25, 404)       # Mirrormere's north bay (the dock, the Watch and the island keep their old distances)
const LAKE_R := 44.0
const ISLE := Vector2(18, 387)
const DEEP := Vector2(40, 408)       # the hole in the bay's floor, worth a long breath
const TOWER := Vector2(11, 350)
const SEA_Z := 452.0                 # where the open water starts, south of the bay
const TOWN_X := 384.0
const PASS_Z := -384.0
const WEST_X := -458.0
const KITE := Vector2(-240, 210)
const NEEDLE := Vector2(-264, 210)
const KEEP := Vector2(-285, -285)
const KEEP_H := 21.0
const FARM := Vector2(276, -132)
const FARM_H := 3.4
const KNOLL := Vector2(120, -240)
const KNOLL_H := 11.0
const CANYON_X := 255.0
const CANYON_Z := -356.0             # the canyon's mouth
const NEST := Vector2(480, 480)      # centre of the quarter-circle bank Nestwood stands on
const NEST_R := 130.0
const NEST_GATE := Vector2(388.1, 388.1)
const RANCH := Vector2(-336, -102)
const SCAR := Vector2(350, -304)     # the middle of the Windscar plateau
const SCAR_RAMP := Vector2(354, -242)
const STREAM: Array[Vector2] = [Vector2(255, -368), Vector2(236, -300), Vector2(212, -214), Vector2(160, -96), Vector2(168, 0), Vector2(188, 92), Vector2(150, 186), Vector2(112, 284), Vector2(65, 380)]
const BRIDGE := Vector2(168, 0)
const FOOTBRIDGE := Vector2(100, 308)

## Hills with names (or at least with something on top): [centre, radius, height].
const HILLS: Array = [
	[Vector2(-150, -120), 70.0, 15.0],      # Lone Tree Hill
	[Vector2(-345, 120), 85.0, 13.0],       # Barrow Down
	[Vector2(86, -98), 62.0, 12.0],         # the Farm Rise
	[Vector2(-104, 196), 80.0, 14.0],       # the Long Back
	[Vector2(118, 150), 66.0, 12.0],        # Fenwatch
	[Vector2(-60, -236), 74.0, 13.0],       # Cinder Tor
	[Vector2(300, 150), 70.0, 12.0],        # Eaves Knoll
	[Vector2(-388, -214), 60.0, 14.0],      # the Rimstone
	[Vector2(-388, -214), 22.0, 9.0],       # ...and the crag on top of it
	[Vector2(214, 62), 46.0, 8.0],
	[Vector2(-92, 74), 48.0, 8.0],
	[Vector2(64, 222), 50.0, 9.0],
]

## Small levelled places something is built on: [centre, radius, height].
const PADS: Array = [
	[Vector2(150, 455), 11.0, 0.3],         # the Reed Stage's landing
	[Vector2(-96, 372), 7.0, -0.15],        # the wreck in the reeds
]

## Roads: [name, half-width where the dirt starts to fade, strength, control points]. Smoothed in ensure().
const ROAD_DEFS: Array = [
	["west", 2.0, 1.0, [Vector2(-476, 0), Vector2(-430, 0), Vector2(-380, 10), Vector2(-320, -6), Vector2(-262, -16), Vector2(-200, -6), Vector2(-150, 0), Vector2(-80, 0), Vector2(-12, 0)]],
	["east", 2.0, 1.0, [Vector2(12, 0), Vector2(60, -8), Vector2(110, 4), Vector2(140, 0), Vector2(150, 0), Vector2(186, 0), Vector2(196, 0), Vector2(240, 12), Vector2(292, 10), Vector2(340, 0), Vector2(372, 0), Vector2(392, 0)]],
	["north", 1.8, 1.0, [Vector2(0, -12), Vector2(-10, -60), Vector2(8, -120), Vector2(30, -180), Vector2(22, -240), Vector2(4, -300), Vector2(0, -340), Vector2(0, -380), Vector2(0, -410)]],
	["south", 1.8, 1.0, [Vector2(0, 12), Vector2(12, 60), Vector2(-8, 120), Vector2(-26, 190), Vector2(-16, 260), Vector2(0, 318), Vector2(0, 340), Vector2(0, 358)]],
	["keep", 1.1, 0.85, [Vector2(-262, -16), Vector2(-292, -62), Vector2(-300, -112), Vector2(-286, -170), Vector2(-262, -230), Vector2(-252, -272), Vector2(-262, -288)]],
	["kite", 1.1, 0.85, [Vector2(-150, 0), Vector2(-170, 60), Vector2(-205, 120), Vector2(-240, 160), Vector2(-262, 184)]],
	["farm", 1.1, 0.85, [Vector2(196, 0), Vector2(214, -44), Vector2(240, -90), Vector2(262, -114)]],
	["canyon", 1.1, 0.85, [Vector2(8, -120), Vector2(60, -168), Vector2(100, -214), Vector2(156, -262), Vector2(204, -316), Vector2(240, -350)]],
	["nest", 1.1, 0.85, [Vector2(240, 12), Vector2(262, 90), Vector2(252, 170), Vector2(330, 250), Vector2(360, 320), Vector2(383, 383)]],
	["shore", 1.0, 0.8, [Vector2(-16, 260), Vector2(40, 288), Vector2(89, 302.5), Vector2(111, 313.5), Vector2(170, 318), Vector2(244, 296), Vector2(330, 250)]],
	["old", 0.9, 0.5, [Vector2(-252, -272), Vector2(-180, -296), Vector2(-90, -322), Vector2(4, -300)]],
	["downs", 0.9, 0.5, [Vector2(-205, 120), Vector2(-120, 172), Vector2(-26, 190)]],
	["scar", 0.9, 0.6, [Vector2(262, -114), Vector2(310, -170), Vector2(336, -214), Vector2(343, -231), Vector2(375, -263), Vector2(360, -296)]],
]

const REGIONS: Array = [
	["crossways", "The Crossways", Vector2(0, 0), 1.3],
	["westmarch", "Gorge March", Vector2(-290, -40), 1.15],
	["kitedowns", "Kite Downs", Vector2(-260, 210), 1.1],
	["keepmoor", "Keepmoor", Vector2(-300, -290), 1.0],
	["cinder", "The Cinder Slopes", Vector2(0, -330), 1.0],
	["vale", "Millbrook Vale", Vector2(280, -150), 1.05],
	["eaves", "Nestwood Eaves", Vector2(350, 330), 1.0],
	["fen", "Mereshore", Vector2(40, 350), 1.0],
]

static var ready := false
static var H := PackedFloat32Array()
static var PTH := PackedFloat32Array()
static var COL := PackedColorArray()
static var noise: FastNoiseLite = _make_noise()     # made at once: the map asks for the woods before the field is ever built
static var roads: Array[PackedVector2Array] = []
static var road_len: Array[float] = []
static var _chunks: Array = []          # [Rect2 box, road index, first point, last point]
static var stream_len := 0.0
static var build_ms := 0


# ---------------------------------------------------------------- building the grid

static func _make_noise() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = 57
	n.frequency = 0.018
	n.fractal_octaves = 4
	return n


static func ensure() -> void:
	if ready:
		return
	var t0: int = Time.get_ticks_msec()
	stream_len = 0.0
	for i in STREAM.size() - 1:
		stream_len += STREAM[i].distance_to(STREAM[i + 1])
	_smooth_roads()
	# the grid is kept on disk between runs, keyed by this file's own text: change the land and it is rebuilt
	var src: String = FileAccess.get_file_as_string("res://scripts/world/field_land.gd")
	var cache: String = "" if src == "" else "user://field_land_%d.bin" % src.hash()
	if cache != "" and _load(cache):
		ready = true
		build_ms = Time.get_ticks_msec() - t0
		return
	H.resize(N * N)
	PTH.resize(N * N)
	COL.resize(N * N)
	var id: int = WorkerThreadPool.add_group_task(_row, N, -1, true, "field land")
	WorkerThreadPool.wait_for_group_task_completion(id)
	ready = true
	id = WorkerThreadPool.add_group_task(_colour_row, N, -1, true, "field colours")
	WorkerThreadPool.wait_for_group_task_completion(id)
	build_ms = Time.get_ticks_msec() - t0
	if cache != "":
		_save(cache)


static func _load(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var fa := FileAccess.open(path, FileAccess.READ)
	if fa == null or fa.get_length() != N * N * (4 + 4 + 16):
		return false
	H = fa.get_buffer(N * N * 4).to_float32_array()
	PTH = fa.get_buffer(N * N * 4).to_float32_array()
	var raw: PackedFloat32Array = fa.get_buffer(N * N * 16).to_float32_array()
	COL.resize(N * N)
	for i in N * N:
		COL[i] = Color(raw[i * 4], raw[i * 4 + 1], raw[i * 4 + 2], raw[i * 4 + 3])
	return H.size() == N * N and PTH.size() == N * N


static func _save(path: String) -> void:
	# older grids are no use to anyone
	var dir := DirAccess.open("user://")
	if dir != null:
		for fn: String in dir.get_files():
			if fn.begins_with("field_land_") and fn.ends_with(".bin"):
				dir.remove(fn)
	var fa := FileAccess.open(path, FileAccess.WRITE)
	if fa == null:
		return
	fa.store_buffer(H.to_byte_array())
	fa.store_buffer(PTH.to_byte_array())
	var raw := PackedFloat32Array()
	raw.resize(N * N * 4)
	for i in N * N:
		var c: Color = COL[i]
		raw[i * 4] = c.r
		raw[i * 4 + 1] = c.g
		raw[i * 4 + 2] = c.b
		raw[i * 4 + 3] = c.a
	fa.store_buffer(raw.to_byte_array())


static func _row(j: int) -> void:
	var z: float = j * CELL - HALF
	var hs := PackedFloat32Array()
	var ps := PackedFloat32Array()
	hs.resize(N)
	ps.resize(N)
	for i in N:
		var x: float = i * CELL - HALF
		var ri: Vector2 = road_info(x, z)
		hs[i] = _height(x, z, ri.x)
		ps[i] = ri.y
	# one write per row (rows never overlap)
	for i in N:
		H[j * N + i] = hs[i]
		PTH[j * N + i] = ps[i]


static func _smooth_roads() -> void:
	roads.clear()
	road_len.clear()
	_chunks.clear()
	for r in ROAD_DEFS.size():
		var ctl: Array = ROAD_DEFS[r][3]
		var pts := PackedVector2Array()
		for i in ctl.size() - 1:
			var p0: Vector2 = ctl[maxi(i - 1, 0)]
			var p1: Vector2 = ctl[i]
			var p2: Vector2 = ctl[i + 1]
			var p3: Vector2 = ctl[mini(i + 2, ctl.size() - 1)]
			var steps: int = maxi(1, int(p1.distance_to(p2) / 7.0))
			for k in steps:
				var t: float = float(k) / steps
				pts.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
		pts.append(ctl[ctl.size() - 1])
		roads.append(pts)
		var total: float = 0.0
		for i in pts.size() - 1:
			total += pts[i].distance_to(pts[i + 1])
		road_len.append(total)
		var i0: int = 0
		while i0 < pts.size() - 1:
			var i1: int = mini(i0 + 5, pts.size() - 1)
			var box := Rect2(pts[i0], Vector2.ZERO)
			for i in range(i0, i1 + 1):
				box = box.expand(pts[i])
			_chunks.append([box.grow(20.0), r, i0, i1])
			i0 = i1


## [distance to the nearest road (99 if none is near), how strongly a path shows here].
static func road_info(x: float, z: float) -> Vector2:
	var p := Vector2(x, z)
	var dmin: float = 99.0
	var strength: float = 0.0
	for c: Array in _chunks:
		if not (c[0] as Rect2).has_point(p):
			continue
		var r: int = c[1]
		var pts: PackedVector2Array = roads[r]
		var best: float = 1e9
		for i in range(int(c[2]), int(c[3])):
			var a: Vector2 = pts[i]
			var ab: Vector2 = pts[i + 1] - a
			var u: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var d2: float = p.distance_squared_to(a + ab * u)
			if d2 < best:
				best = d2
		var d: float = sqrt(best)
		if d < dmin:
			dmin = d
		var hw: float = ROAD_DEFS[r][1]
		var wob: float = sin(x * 0.31 + z * 0.17) * 0.25
		strength = maxf(strength, (1.0 - smoothstep(hw + wob, hw * 1.8 + 0.4 + wob, d)) * float(ROAD_DEFS[r][2]))
	var ring: float = 1.0 - smoothstep(0.0, 1.5, absf(p.length() - 11.0))
	strength = maxf(strength, ring * 0.8)
	if p.length() < 12.5:
		dmin = 0.0
	return Vector2(dmin, strength)


## A point `dist` metres along a road, pushed `side` metres to the right of the direction of travel.
## Returns Vector3(x, z, heading) - heading is the yaw that faces along the road.
static func along(road: String, dist: float, side: float = 0.0) -> Vector3:
	ensure()
	for r in ROAD_DEFS.size():
		if ROAD_DEFS[r][0] != road:
			continue
		var pts: PackedVector2Array = roads[r]
		var left: float = clampf(dist, 0.0, road_len[r] - 0.01)
		for i in pts.size() - 1:
			var l: float = pts[i].distance_to(pts[i + 1])
			if left <= l or i == pts.size() - 2:
				var dir: Vector2 = (pts[i + 1] - pts[i]).normalized()
				var q: Vector2 = pts[i] + dir * left + Vector2(-dir.y, dir.x) * side
				return Vector3(q.x, q.y, atan2(dir.x, dir.y))
			left -= l
	return Vector3.ZERO


static func road_length(road: String) -> float:
	ensure()
	for r in ROAD_DEFS.size():
		if ROAD_DEFS[r][0] == road:
			return road_len[r]
	return 0.0


# ---------------------------------------------------------------- the river

## [distance to the Millbrook, 0..1 how far along it] for a point.
static func stream_at(x: float, z: float) -> Vector2:
	var p := Vector2(x, z)
	var best: float = 1e9
	var best_t: float = 0.0
	var run: float = 0.0
	for i in STREAM.size() - 1:
		var a: Vector2 = STREAM[i]
		var b: Vector2 = STREAM[i + 1]
		var ab: Vector2 = b - a
		var l: float = ab.length()
		var u: float = clampf((p - a).dot(ab) / (l * l), 0.0, 1.0)
		var d: float = p.distance_to(a + ab * u)
		if d < best:
			best = d
			best_t = (run + l * u) / stream_len
		run += l
	return Vector2(best, best_t)


static func stream_bed(t: float) -> float:
	return -1.0 + 8.5 * pow(1.0 - t, 4.0)


static func stream_point(t: float) -> Vector2:
	var want: float = t * stream_len
	for i in STREAM.size() - 1:
		var l: float = STREAM[i].distance_to(STREAM[i + 1])
		if want <= l:
			return STREAM[i].lerp(STREAM[i + 1], want / l)
		want -= l
	return STREAM[STREAM.size() - 1]


static func in_stream_box(x: float, z: float) -> bool:
	return x > 20.0 and x < 300.0 and z > -420.0 and z < 430.0


## Where the open water of Mirrormere begins at this x (it wanders; east of the fen the wood comes down instead).
static func shore_z(x: float) -> float:
	return SEA_Z + sin(x * 0.013) * 12.0 + sin(x * 0.041 + 1.3) * 5.0 + smoothstep(270.0, 380.0, x) * 150.0


## 0..1: how much of a fen the ground is here (the wet flats north of the water).
static func fen_at(x: float, z: float) -> float:
	var sz: float = shore_z(x)
	var f: float = smoothstep(sz - 150.0, sz - 70.0, z) * (1.0 - smoothstep(250.0, 330.0, x)) * smoothstep(-330.0, -230.0, x)
	return maxf(f, 1.0 - smoothstep(60.0, 85.0, Vector2(x - LAKE.x, z - LAKE.y).length()))


# ---------------------------------------------------------------- the height of the ground

static func raw_height(x: float, z: float) -> float:
	return _height(x, z, road_info(x, z).x)


static func _height(x: float, z: float, road_d: float) -> float:
	var d: float = sqrt(x * x + z * z)
	var big: float = noise.get_noise_2d(x * 0.17 + 40.0, z * 0.17 - 70.0) * 30.0
	if big < 0.0:
		big *= 0.2
	# the great roads pick the easy ground: hills stand back from them
	big *= 1.0 - 0.6 * (1.0 - smoothstep(8.0, 70.0, road_d))
	var mid: float = noise.get_noise_2d(x * 0.6, z * 0.6) * 9.0
	var small: float = noise.get_noise_2d(x * 2.0 + 90.0, z * 2.0) * 1.2
	var h: float = BASE + big
	for hill: Array in HILLS:
		var c: Vector2 = hill[0]
		var r: float = hill[1]
		var dx: float = x - c.x
		var dz: float = z - c.y
		var q: float = (dx * dx + dz * dz) / (r * r)
		if q < 4.0:
			h += float(hill[2]) * exp(-q * 2.6)
	# the Cinder Slopes: the land climbs toward the mountains all along the north, and gets rougher
	var foot: float = smoothstep(-190.0, -372.0, z)
	h += foot * 16.0
	mid *= 1.0 + foot * 0.7 * smoothstep(50.0, 130.0, Vector2(x - KEEP.x, z - KEEP.y).length())      # (the moor round the keep is smoother going)
	# roads run smooth: the small bumps are ironed out under them
	var rw: float = 1.0 - smoothstep(4.0, 18.0, road_d)
	h += (mid + small) * (1.0 - rw * 0.88)
	h = lerpf(h, maxf(h, 0.7), rw)               # and no road runs through a tarn
	# the Sunstone Circle stands on a broad level
	h = lerpf(h, BASE - 0.3, 1.0 - smoothstep(14.0, 70.0, d))
	h = lerpf(h, 0.2 + BASE - 0.3, 1.0 - smoothstep(10.0, 24.0, d))
	# Tansy's ranch wants gentle ground
	var rd: float = Vector2(x - RANCH.x - 12.0, z - RANCH.y + 6.0).length()
	if rd < 90.0:
		h = lerpf(h, 4.0, (1.0 - smoothstep(34.0, 90.0, rd)) * 0.8)

	# hollows hold tarns - but only here and there; most low ground is just low
	h = maxf(h, lerpf(0.4, -1.05, smoothstep(0.02, 0.16, noise.get_noise_2d(x * 0.25 + 800.0, z * 0.25 + 800.0))))

	# ---- the south: fen, bay, open water
	var fen: float = fen_at(x, z)
	if fen > 0.0:
		var wet: float = -0.05 + noise.get_noise_2d(x * 1.5 + 11.0, z * 1.5) * 1.9 + noise.get_noise_2d(x * 5.0, z * 5.0 + 60.0) * 0.5
		wet = maxf(wet, 0.34 * rw)                    # the causeway stays dry
		h = lerpf(h, wet, fen)
	var lake_d: float = Vector2(x - LAKE.x, z - LAKE.y).length()
	h -= 4.0 * (1.0 - smoothstep(30.0, 52.0, lake_d))
	if lake_d < 42.0:
		h = minf(h, lerpf(-3.0, -0.2, smoothstep(34.0, 42.0, lake_d)))      # no wading across
	h = lerpf(h, -8.5, 1.0 - smoothstep(3.0, 15.0, Vector2(x - DEEP.x, z - DEEP.y).length()))
	h = lerpf(h, 1.3, 1.0 - smoothstep(7.2, 9.9, Vector2(x - ISLE.x, z - ISLE.y).length()))
	h = lerpf(h, 0.5, 1.0 - smoothstep(6.0, 12.0, Vector2(x - TOWER.x, z - TOWER.y).length()))
	var sd: float = z - shore_z(x)
	if sd > -8.0:
		h = lerpf(h, -5.0, smoothstep(-8.0, 22.0, sd))
		if sd > 5.0:
			h = minf(h, lerpf(-0.3, -3.2, smoothstep(5.0, 13.0, sd)))

	# ---- the north: the ridge, lowest where the Pyre Pass cuts into it - so Mount Pyre stands over the pass
	var zr: float = z - PASS_Z
	if zr < 20.0:
		var ax: float = absf(x)
		var cap: float = lerpf(13.0, 46.0, smoothstep(18.0, 95.0, ax)) + smoothstep(95.0, 330.0, ax) * 22.0 + noise.get_noise_2d(x * 0.9, 77.0) * 16.0 * smoothstep(60.0, 140.0, ax)
		var cut: float = lerpf(smoothstep(3.5, 9.0, ax), 1.0, smoothstep(-14.5, -20.0, zr))
		h += (cap * smoothstep(16.0, 5.0, zr) + 6.0 * smoothstep(5.0, -42.0, zr) + 34.0 * smoothstep(-30.0, -136.0, zr)) * cut
	# the Rising Canyon: a cleft through the northern mountains
	if z < CANYON_Z and absf(x - CANYON_X) < 24.0:
		var zc: float = z - CANYON_Z
		var m: float = (1.0 - smoothstep(5.0, 12.0, absf(x - CANYON_X - sin(z * 0.08) * 3.0))) * smoothstep(-2.0, -12.0, zc) * smoothstep(-60.0, -48.0, zc)
		h = lerpf(h, stream_bed(0.0) + 0.4 + (-10.0 - zc) * 0.03, m)
	# the Windscar: the north-east corner is a plateau behind a cliff, with one ramp up
	var sc: float = (x - z - 596.0) * 0.7071
	if sc > -30.0:
		var ramp: float = 1.0 - smoothstep(7.0, 13.0, absf((x - SCAR_RAMP.x) * 0.7071 + (z - SCAR_RAMP.y) * 0.7071))
		var edge: float = lerpf(smoothstep(-2.0, 7.0, sc), smoothstep(-16.0, 30.0, sc), ramp)
		h = lerpf(h, maxf(h, BASE + 21.0 + mid * 0.25), edge)

	# ---- the Millbrook's valley: wide and deep where it leaves the canyon, a shallow dip in the plain
	if in_stream_box(x, z):
		var s: Vector2 = stream_at(x, z)
		var up: float = 1.0 - smoothstep(0.0, 0.3, s.y)
		var outer: float = lerpf(20.0, 46.0, up)
		if s.x < outer:
			var floor_w: float = lerpf(9.0, 15.0, up)
			h = lerpf(h, stream_bed(s.y) + 0.9 * smoothstep(2.6, 7.5, s.x), 1.0 - smoothstep(floor_w, outer, s.x))

	# ---- hand-shaped places
	# Kite Hill, clean and round on a flat apron
	var kd: float = Vector2(x - KITE.x, z - KITE.y).length()
	if kd < 62.0:
		h = lerpf(h, 16.0 * exp(-kd * kd / 340.0) + BASE + 1.0, 1.0 - smoothstep(40.0, 62.0, kd))
	# the keep's mound
	var bd: float = Vector2(x - KEEP.x, z - KEEP.y).length()
	if bd < 46.0:
		h = lerpf(h, KEEP_H, 1.0 - smoothstep(15.0, 46.0, bd))
	# the farm's level ground, the moon-stones' knoll
	var fd: float = Vector2(x - FARM.x, z - FARM.y).length()
	if fd < 40.0:
		h = lerpf(h, FARM_H, (1.0 - smoothstep(19.0, 40.0, fd)) * 0.92)
	var nd: float = Vector2(x - KNOLL.x, z - KNOLL.y).length()
	if nd < 18.0:
		h = lerpf(h, KNOLL_H, 1.0 - smoothstep(4.0, 18.0, nd))
	# Nestwood stands on a steep bank; one worn ramp climbs it
	var wd: float = Vector2(x - NEST.x, z - NEST.y).length()
	if wd < NEST_R + 14.0:
		var ang: float = absf(angle_difference(atan2(z - NEST.y, x - NEST.x), -PI * 0.75)) * NEST_R / 62.0
		var nramp: float = 1.0 - smoothstep(0.08, 0.15, ang)
		var nedge: float = lerpf(smoothstep(NEST_R, NEST_R - 4.5, wd), smoothstep(NEST_R + 12.0, NEST_R - 8.0, wd), nramp)
		h = lerpf(h, 7.5 + BASE + (h - BASE) * 0.2, nedge)

	for pad: Array in PADS:
		var pc: Vector2 = pad[0]
		var pr: float = pad[1]
		var pd: float = Vector2(x - pc.x, z - pc.y).length()
		if pd < pr:
			h = lerpf(h, float(pad[2]), 1.0 - smoothstep(pr * 0.55, pr, pd))

	# ---- the edges of the world
	var notch: float = 1.0 - smoothstep(6.0, 16.0, absf(z))
	var rim: float = pow(smoothstep(-WEST_X + 2.0, -WEST_X + 52.0, -x), 1.5) * (1.0 - notch)
	# east: the wall of Sunreach closes the middle; either side of it the land rises
	rim = maxf(rim, pow(smoothstep(TOWN_X - 6.0, TOWN_X + 56.0, x), 1.5) * smoothstep(118.0, 150.0, absf(z)))
	# south-east: the wood climbs out of the map
	rim = maxf(rim, pow(smoothstep(462.0, 512.0, z), 1.5) * smoothstep(300.0, 360.0, x))
	if rim > 0.0:
		h += rim * (40.0 + noise.get_noise_2d(x * 1.3 + 400.0, z * 1.3) * 26.0)
	# behind the wall the city stands on level ground
	if x > TOWN_X - 20.0:
		h = lerpf(h, BASE, smoothstep(TOWN_X - 20.0, TOWN_X - 6.0, x) * (1.0 - smoothstep(118.0, 150.0, absf(z))))
	# nothing in the open country is deeper than a paddle: hollows hold tarns, not drownings
	if lake_d > 46.0:
		h = maxf(h, lerpf(-1.05, -8.0, smoothstep(1.0, 7.0, sd)))
	return h


# ---------------------------------------------------------------- reading the grid

static func height(x: float, z: float) -> float:
	var fx: float = clampf((x + HALF) / CELL, 0.0, N - 1.001)
	var fz: float = clampf((z + HALF) / CELL, 0.0, N - 1.001)
	var i: int = int(fx)
	var j: int = int(fz)
	var u: float = fx - i
	var v: float = fz - j
	var a: int = j * N + i
	if u + v <= 1.0:
		var h00: float = H[a]
		return h00 + u * (H[a + 1] - h00) + v * (H[a + N] - h00)
	var h11: float = H[a + N + 1]
	return h11 + (1.0 - u) * (H[a + N] - h11) + (1.0 - v) * (H[a + 1] - h11)


static func path(x: float, z: float) -> float:
	var fx: float = clampf((x + HALF) / CELL, 0.0, N - 1.001)
	var fz: float = clampf((z + HALF) / CELL, 0.0, N - 1.001)
	var i: int = int(fx)
	var j: int = int(fz)
	var u: float = fx - i
	var v: float = fz - j
	var a: int = j * N + i
	return lerpf(lerpf(PTH[a], PTH[a + 1], u), lerpf(PTH[a + N], PTH[a + N + 1], u), v)


static func slope(x: float, z: float) -> float:
	var h: float = height(x, z)
	return absf(height(x + 1.0, z) - h) + absf(height(x, z + 1.0) - h)


static func normal_at(i: int, j: int) -> Vector3:
	var i0: int = maxi(i - 1, 0)
	var i1: int = mini(i + 1, N - 1)
	var j0: int = maxi(j - 1, 0)
	var j1: int = mini(j + 1, N - 1)
	return Vector3((H[j * N + i0] - H[j * N + i1]) / ((i1 - i0) * CELL), 1.0, (H[j0 * N + i] - H[j1 * N + i]) / ((j1 - j0) * CELL)).normalized()


# ---------------------------------------------------------------- regions

static func region(x: float, z: float) -> int:
	var best: int = 0
	var best_d: float = 1e9
	for i in REGIONS.size():
		var c: Vector2 = REGIONS[i][2]
		var d: float = Vector2(x - c.x, z - c.y).length() / float(REGIONS[i][3])
		if d < best_d:
			best_d = d
			best = i
	return best


static func region_id(x: float, z: float) -> String:
	return REGIONS[region(x, z)][0]


static func region_title(id: String) -> String:
	for r: Array in REGIONS:
		if r[0] == id:
			return r[1]
	return ""


## 0..1: burnt ground (the approach to the Pyre Pass).
static func scorch_at(x: float, z: float) -> float:
	return smoothstep(-165.0, -262.0, z + noise.get_noise_2d(x * 0.8, z * 0.8 + 300.0) * 44.0) * (1.0 - smoothstep(150.0, 235.0, absf(x - 10.0)))


## 0..1: how thick the trees stand. 1 in the Eaves of Nestwood, patches of copse elsewhere, none on burnt ground.
static func wood_at(x: float, z: float) -> float:
	var n1: float = noise.get_noise_2d(x * 0.5 + 700.0, z * 0.5) * 60.0
	var eaves: float = smoothstep(176.0, 244.0, x + n1) * smoothstep(118.0, 186.0, z - n1)
	var copse: float = smoothstep(0.13, 0.27, noise.get_noise_2d(x * 0.33 + 500.0, z * 0.33 - 200.0)) * 0.6
	copse *= 1.0 - scorch_at(x, z)
	# the downs and the moor are open country
	copse *= 1.0 - 0.7 * smoothstep(-120.0, -220.0, x) * smoothstep(40.0, 120.0, absf(z + 40.0))
	return maxf(eaves, copse)


## 0..1 over the worked land round Millbrook Farm; the second number picks the strip (plough, stubble, wheat).
static func farmland_at(x: float, z: float) -> Vector2:
	var fd: float = Vector2(x - FARM.x, z - FARM.y).length()
	if fd > 150.0 or fd < 24.0:
		return Vector2.ZERO
	var w: float = (1.0 - smoothstep(105.0, 140.0, fd)) * smoothstep(24.0, 30.0, fd)
	# keep to the east bank, off the scarp and off the road
	var s: Vector2 = stream_at(x, z)
	w *= smoothstep(24.0, 34.0, s.x) * (1.0 - smoothstep(-14.0, -4.0, (x - z - 596.0) * 0.7071))
	if w <= 0.0:
		return Vector2.ZERO
	var u: float = (x - FARM.x) * 0.94 + (z - FARM.y) * 0.34
	var v: float = -(x - FARM.x) * 0.34 + (z - FARM.y) * 0.94
	var iu: float = floor(u / 34.0)
	var iv: float = floor(v / 46.0)
	var edge: float = minf(minf(fposmod(u, 34.0), 34.0 - fposmod(u, 34.0)), minf(fposmod(v, 46.0), 46.0 - fposmod(v, 46.0)))
	var kind: float = fposmod(iu * 7.0 + iv * 13.0 + 2.0, 3.0)
	return Vector2(w * smoothstep(1.2, 2.6, edge), kind)


# ---------------------------------------------------------------- the colour of the ground

## (how much of the ground here is bare rock, how much is trodden, ploughed, burnt or washed bare), each 0..1.
static func kind_of_ground(p: Vector3, up: float, path_: float) -> Vector2:
	var rock: float = maxf(smoothstep(0.09, 0.26, 1.0 - up), smoothstep(34.0, 52.0, p.y) * 0.9)
	var bare: float = maxf(path_, scorch_at(p.x, p.z))
	var farm: Vector2 = farmland_at(p.x, p.z)
	if farm.x > 0.0 and int(farm.y) == 0:
		bare = maxf(bare, farm.x)
	bare = maxf(bare, smoothstep(0.45, -0.05, p.y))
	return Vector2(rock * (1.0 - path_), bare)


static func _colour_row(j: int) -> void:
	var z: float = j * CELL - HALF
	var out := PackedColorArray()
	out.resize(N)
	for i in N:
		out[i] = _colour(i * CELL - HALF, z, i, j)
	for i in N:
		COL[j * N + i] = out[i]


static func _colour(x: float, z: float, i: int, j: int) -> Color:
	var h: float = H[j * N + i]
	var nrm: Vector3 = normal_at(i, j)
	var steep: float = 1.0 - nrm.y
	var patch: float = noise.get_noise_2d(x * 2.5 + 200.0, z * 2.5) * 0.5 + 0.5
	var broad: float = noise.get_noise_2d(x * 0.7 - 300.0, z * 0.7 + 150.0) * 0.5 + 0.5
	# open meadow
	var c: Color = Color(0.36, 0.56, 0.18).lerp(Color(0.56, 0.62, 0.22), patch)
	c = c.lerp(Color(0.30, 0.50, 0.20), broad * 0.5)
	# Kite Downs: sun-bleached, golden
	var downs: float = smoothstep(60.0, 150.0, z) * smoothstep(-100.0, -190.0, x)
	c = c.lerp(Color(0.66, 0.64, 0.26).lerp(Color(0.52, 0.60, 0.24), patch), downs * 0.8)
	# Keepmoor: heather and bog-grass
	var moor: float = smoothstep(-110.0, -200.0, z) * smoothstep(-130.0, -220.0, x)
	c = c.lerp(Color(0.40, 0.42, 0.24).lerp(Color(0.50, 0.34, 0.44), smoothstep(0.45, 0.7, patch)), moor * 0.85)
	# the Eaves: leaf-litter under the trees
	var wood: float = wood_at(x, z)
	c = c.lerp(Color(0.24, 0.36, 0.16).lerp(Color(0.36, 0.30, 0.16), patch), smoothstep(0.3, 0.9, wood) * 0.8)
	# the farm's strips
	var farm: Vector2 = farmland_at(x, z)
	if farm.x > 0.0:
		var strip: Color = [Color(0.46, 0.32, 0.20), Color(0.78, 0.68, 0.34), Color(0.86, 0.72, 0.28)][int(farm.y)]
		if int(farm.y) == 0:
			strip = strip.lerp(strip.darkened(0.25), 0.5 + 0.5 * sin(((x - FARM.x) * 0.94 + (z - FARM.y) * 0.34) * 2.6))
		c = c.lerp(strip, farm.x * 0.9)
	# the fen: dark wet green, mud at the water's edge
	var fen: float = fen_at(x, z)
	c = c.lerp(Color(0.26, 0.40, 0.20).lerp(Color(0.38, 0.44, 0.18), patch), fen * 0.85)
	# burnt ground: ash, with the odd seam still glowing
	var scorch: float = scorch_at(x, z)
	var ash: Color = Color(0.20, 0.17, 0.17).lerp(Color(0.34, 0.30, 0.28), patch)
	ash = ash.lerp(Color(0.62, 0.20, 0.06), smoothstep(0.80, 0.90, noise.get_noise_2d(x * 4.0 + 50.0, z * 4.0) * 0.5 + 0.5 + scorch * 0.12))
	c = c.lerp(ash, scorch)
	# mud and shingle where the land meets water
	if h < 0.5:
		c = c.lerp(Color(0.52, 0.47, 0.34), smoothstep(0.5, -0.35, h) * 0.9)
		c = c.lerp(Color(0.20, 0.30, 0.30), smoothstep(-0.7, -2.0, h))
	# bare rock where it is steep; the high ridges are stone whatever grows below
	var rock: Color = Color(0.50, 0.42, 0.38).lerp(Color(0.40, 0.33, 0.31), scorch)
	if x - z > 500.0 and x > 150.0:
		rock = rock.lerp(Color(0.66, 0.52, 0.38), 0.6)             # the Windscar is tawny sandstone
	c = c.lerp(rock, smoothstep(0.09, 0.26, steep))
	c = c.lerp(rock.darkened(0.12), smoothstep(34.0, 52.0, h) * 0.9)
	# the worn path
	c = c.lerp(Color(0.62, 0.48, 0.32).lerp(Color(0.34, 0.29, 0.27), scorch * 0.8), PTH[j * N + i] * 0.9)
	return c.srgb_to_linear()
