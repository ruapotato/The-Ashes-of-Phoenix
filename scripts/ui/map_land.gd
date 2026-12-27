class_name MapLand
extends RefCounted
## The lie of the whole land, for the world map: one coast round everything, how high the ground stands, what colour it is
## washed, and which part of it is still cloud. Worked out once a run into small pictures that shaders/map_sheet.gdshader
## draws from. Sunreach Field's part is measured from FieldLand itself.
##
## Map units: Sunstone Circle at the origin, north up (-y), three field metres to a unit (see main.MAP_FRAME).

const LO := Vector2(-350, -275)
const HI := Vector2(256, 252)
const CELL := 2.0
const NX := 304
const NY := 264

## Stretches of country that open when she first walks into them: [id, middle, how far it reaches, flag, wash].
## The eight regions of the field come after these (index 8 on).
const ZONES: Array = [
	["hearthvale", Vector2(-255, 0), 62.0, "seen_hearthvale", Color(0.80, 0.79, 0.50)],
	["northvale", Vector2(-255, -122), 56.0, "seen_northvale", Color(0.86, 0.72, 0.42)],
	["ashlands", Vector2(-215, 130), 44.0, "seen_ashlands", Color(0.74, 0.70, 0.66)],
	["pyre", Vector2(0, -196), 58.0, "seen_mount_pyre", Color(0.72, 0.58, 0.48)],
	["canyon", Vector2(85, -146), 26.0, "seen_canyon", Color(0.86, 0.66, 0.45)],
	["sunreach", Vector2(188, 0), 50.0, "seen_sunreach", Color(0.86, 0.79, 0.58)],
	["nestwood", Vector2(156, 156), 36.0, "seen_nestwood", Color(0.58, 0.64, 0.40)],
	["far_shore", Vector2(40, 206), 34.0, "seen_far_shore", Color(0.84, 0.80, 0.56)],
]
const REGION_WASH: Array[Color] = [Color(0.82, 0.80, 0.50), Color(0.80, 0.79, 0.52), Color(0.90, 0.80, 0.46), Color(0.74, 0.68, 0.54), Color(0.68, 0.58, 0.50), Color(0.84, 0.81, 0.47), Color(0.66, 0.70, 0.42), Color(0.72, 0.76, 0.52)]

## The Far Shore's scale and place on the sheet (main.MAP_FRAME["shore"]).
const SHORE_AT := Vector2(40, 204)
const SHORE_K := 0.2

static var ready := false
static var land_tex: ImageTexture        # how far out to sea (r), height (g)
static var wash_tex: ImageTexture        # colour
static var fog_tex: ImageTexture         # 1 where it is still cloud
static var build_ms := 0
static var _rows: Array = []
static var _wash: Array = []
static var _zone := PackedByteArray()
static var _noise: FastNoiseLite
static var _fog_key := -1
static var _job := -1
static var _stop := false


static func noise() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 412
		_noise.frequency = 0.02
		_noise.fractal_octaves = 4
	return _noise


static func _box(p: Vector2, c: Vector2, half: Vector2, r: float) -> float:
	var q: Vector2 = (p - c).abs() - half + Vector2(r, r)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


static func _pill(p: Vector2, a: Vector2, b: Vector2, r: float) -> float:
	var t: float = clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a + (b - a) * t) - r


static func _join(a: float, b: float, k: float) -> float:
	var h: float = clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


## How far out to sea a place is (below 0: how far inland).
static func sea(p: Vector2) -> float:
	var n: FastNoiseLite = noise()
	var d: float = _box(p, Vector2(0, -12), Vector2(176, 172), 40.0)
	# Mirrormere's open water comes in from the south, between the Ashlands' cape and Nestwood's
	var shore: float = (FieldLand.shore_z(clampf(p.x * 3.0, -520.0, 270.0)) / 3.0) + maxf(0.0, p.x - 92.0) * 1.1
	d = maxf(d, p.y - shore)
	d = _join(d, _pill(p, Vector2(-262, -126), Vector2(-262, 4), 64.0), 22.0)
	d = _join(d, _pill(p, Vector2(-196, -196), Vector2(170, -186), 48.0), 26.0)
	d = _join(d, _pill(p, Vector2(0, -204), Vector2(40, -204), 54.0), 20.0)
	d = _join(d, _pill(p, Vector2(-222, 128), Vector2(-176, 96), 46.0), 18.0)
	d = _join(d, _pill(p, Vector2(-262, 30), Vector2(-226, 110), 40.0), 20.0)
	d = _join(d, _pill(p, Vector2(166, -112), Vector2(186, 30), 58.0), 24.0)
	d = _join(d, _pill(p, Vector2(150, 118), Vector2(158, 156), 46.0), 18.0)
	d = _join(d, _pill(p, Vector2(-196, -128), Vector2(-188, 74), 42.0), 16.0)
	d += n.get_noise_2d(p.x * 1.1, p.y * 1.1) * 26.0 + n.get_noise_2d(p.x * 4.0 + 90.0, p.y * 4.0) * 8.0
	# the bay and its island
	var bay: float = p.distance_to(FieldLand.LAKE / 3.0) - 14.0 + n.get_noise_2d(p.x * 5.0, p.y * 5.0 + 50.0) * 3.0
	d = maxf(d, -bay)
	d = minf(d, p.distance_to(FieldLand.ISLE / 3.0) - 3.4)
	# the isles of the Far Shore, and a few that nobody has bothered to name
	var isles: float = 1e9
	for e: Array in ShoreLand.ISLANDS:
		isles = minf(isles, p.distance_to(SHORE_AT + (e[0] as Vector2) * SHORE_K) - maxf(1.6, float(e[1]) * SHORE_K * 1.05))
	isles += n.get_noise_2d(p.x * 9.0, p.y * 9.0) * 3.4
	for e: Array in [[Vector2(-318, 128), 6.0], [Vector2(-306, 142), 3.6], [Vector2(-116, 206), 4.4], [Vector2(-104, 214), 2.6], [Vector2(236, 128), 5.0], [Vector2(228, 142), 2.8], [Vector2(-330, -226), 4.6], [Vector2(116, 226), 3.0]]:
		isles = minf(isles, p.distance_to(e[0]) - float(e[1]) + n.get_noise_2d(p.x * 6.0, p.y * 6.0) * 4.0)
	return minf(d, isles)


## How high the ground stands, more or less in metres.
static func height(p: Vector2) -> float:
	var n: FastNoiseLite = noise()
	var h: float = 6.0 + n.get_noise_2d(p.x * 1.4 + 300.0, p.y * 1.4) * 16.0
	h += 26.0 * smoothstep(-138.0, -190.0, p.y) + 12.0 * smoothstep(-292.0, -316.0, p.x)
	var peak: float = p.distance_to(Vector2(0, -200))
	h += 60.0 * exp(-peak * peak / 1500.0)
	if absf(p.x) < 171.0 and p.y > -150.0 and p.y < 150.0:
		var f: float = FieldLand.height(p.x * 3.0, p.y * 3.0)
		var edge: float = smoothstep(150.0, 128.0, absf(p.x)) * smoothstep(-124.0, -104.0, p.y) * smoothstep(150.0, 132.0, p.y)
		h = lerpf(h, f * 1.3, edge)
	return h


static func zone_of(at: Vector2) -> int:
	# no border between two countries was ever ruled
	var p: Vector2 = at + Vector2(noise().get_noise_2d(at.x * 2.6, at.y * 2.6 + 200.0), noise().get_noise_2d(at.x * 2.6 + 400.0, at.y * 2.6)) * 30.0
	if absf(p.x) < 163.0 and p.y > -134.0 and p.y < 160.0 and p.distance_to(ZONES[6][1]) > 40.0 and p.distance_to(ZONES[2][1]) > 50.0:
		if not (p.x < -176.0 or p.distance_to(ZONES[5][1]) < 47.0):
			return ZONES.size() + FieldLand.region(p.x * 3.0, p.y * 3.0)
	var best := 0
	var best_d := 1e9
	for i in ZONES.size():
		var d: float = p.distance_to(ZONES[i][1]) - float(ZONES[i][2])
		if d < best_d:
			best_d = d
			best = i
	return best


static func _row(j: int) -> void:
	if _stop:
		return
	var row := PackedFloat32Array()
	var wash := PackedByteArray()
	var zone := PackedByteArray()
	row.resize(NX * 2)
	wash.resize(NX * 3)
	zone.resize(NX)
	for i in NX:
		var p := LO + Vector2(i + 0.5, j + 0.5) * CELL
		var s: float = sea(p)
		row[i * 2] = s
		row[i * 2 + 1] = height(p) if s < 6.0 else 0.0
		var z: int = zone_of(p) if s < 13.0 else 255
		zone[i] = z
		# a wash bleeds into its neighbours: the colour is a mean of what lies about
		var c := Color(0, 0, 0)
		if s < 6.0:
			for q: Vector2 in [Vector2.ZERO, Vector2(9, 0), Vector2(-9, 0), Vector2(0, 9), Vector2(0, -9), Vector2(5, 5), Vector2(-5, 5), Vector2(5, -5), Vector2(-5, -5)]:
				var zz: int = zone_of(p + q)
				c += (ZONES[zz][4] if zz < ZONES.size() else REGION_WASH[zz - ZONES.size()]) / 9.0
		if s < 4.0 and absf(p.x) < 170.0 and absf(p.y) < 160.0:
			c = c.lerp(Color(0.56, 0.60, 0.36), FieldLand.wood_at(p.x * 3.0, p.y * 3.0) * 0.55)
			c = c.lerp(Color(0.46, 0.36, 0.32), FieldLand.scorch_at(p.x * 3.0, p.y * 3.0) * 0.55)
			c = c.lerp(Color(0.60, 0.68, 0.52), FieldLand.fen_at(p.x * 3.0, p.y * 3.0) * 0.5)
		wash[i * 3] = int(c.r * 255.0)
		wash[i * 3 + 1] = int(c.g * 255.0)
		wash[i * 3 + 2] = int(c.b * 255.0)
	_rows[j] = [row, wash, zone]


static func _begin(now: bool) -> void:
	if _job != -1:
		return
	noise()
	_rows.resize(NY)
	_job = WorkerThreadPool.add_group_task(_row, NY, -1, now, "map land")


## Gets it ready behind play, on other cores, so that the map opens at once. Called every so often by the small map.
static func get_ready() -> void:
	if ready or not FieldLand.ready:
		return
	if _job == -1:
		_begin(false)
	elif WorkerThreadPool.is_group_task_completed(_job):
		ensure()


## The game is closing: a job still running on another core when the engine shuts down would hang it for good.
static func let_go() -> void:
	if ready or _job == -1:
		return
	_stop = true
	WorkerThreadPool.wait_for_group_task_completion(_job)
	_stop = false
	_job = -1
	_rows.clear()


static func ensure() -> void:
	if ready:
		return
	var t0: int = Time.get_ticks_msec()
	FieldLand.ensure()
	_begin(true)
	WorkerThreadPool.wait_for_group_task_completion(_job)
	var a := PackedFloat32Array()
	var w := PackedByteArray()
	_zone = PackedByteArray()
	for r: Array in _rows:
		a.append_array(r[0])
		w.append_array(r[1])
		_zone.append_array(r[2])
	_rows.clear()
	land_tex = ImageTexture.create_from_image(Image.create_from_data(NX, NY, false, Image.FORMAT_RGF, a.to_byte_array()))
	wash_tex = ImageTexture.create_from_image(Image.create_from_data(NX, NY, false, Image.FORMAT_RGB8, w))
	ready = true
	build_ms = Time.get_ticks_msec() - t0


## True once she has been into that stretch of country.
static func open(zone: int) -> bool:
	if zone >= ZONES.size():
		return GameState.flag("region_" + str(FieldLand.REGIONS[zone - ZONES.size()][0]))
	return GameState.flag(str(ZONES[zone][3]))


static func open_at(p: Vector2) -> bool:
	return open(zone_of(p))


## Draws the cloud afresh if anything has opened since last time.
static func fog() -> ImageTexture:
	ensure()
	var key := 0
	var hidden := PackedByteArray()
	hidden.resize(256)
	for i in ZONES.size() + FieldLand.REGIONS.size():
		var o: bool = open(i)
		hidden[i] = 0 if o else 255
		key = key * 2 + int(o)
	if key != _fog_key or fog_tex == null:
		_fog_key = key
		var b := PackedByteArray()
		b.resize(NX * NY)
		for i in NX * NY:
			b[i] = hidden[_zone[i]]
		fog_tex = ImageTexture.create_from_image(Image.create_from_data(NX, NY, false, Image.FORMAT_L8, b))
	return fog_tex
