class_name GorgeLand
extends RefCounted
## The shape of the gorge floor, under the broken bridge. The river comes in at the north (-z) and goes out at the south.
##
## Everything is measured from the river's line: x = centre(z) + u. The river is a handful of CHANNELS, each with a middle,
## a half width, a level and a speed of its own; where two run side by side there is an island between them. The ground is
## the river's own level carried across (level), lifted wherever it is not river. The two walls are sheets that hang over:
## they are worked out from height as well as from where they stand, so nothing can be read off them with height().
##
##   z -150 the Head (a fall, a pool)    -110..-60 the first fork: loud on the west, quiet on the east     -58..-34 the Squeeze
##   -30..20 the second fork: the Old Man drinks on the west          26..66 the bridge pool, and the Trestles on its west bank
##   72..116 the third fork: light on the west, dark on the east      120..150 the last pool, the Wicket, the Swallow

const Z0 := -154.0
const Z1 := 154.0
const STEP := 1.4
const N := 221                        # stations
const M := 48                         # points across the floor
const RIM := 46.0
const DIP := 0.20                     # the beds of slate lie on a slant

enum { WEST, EAST }

const FOOT_W: Array = [[-154, 0.6], [-151, 8], [-146, 14], [-136, 17], [-118, 15], [-104, 17], [-84, 19], [-66, 15], [-56, 8], [-38, 6.5], [-28, 13], [-14, 18], [6, 18], [20, 17], [30, 22], [44, 25], [58, 23], [68, 12], [78, 15], [94, 18], [110, 16], [120, 13], [134, 14], [146, 12], [151, 7], [154, 0.6]]
const FOOT_E: Array = [[-154, 0.6], [-151, 8], [-146, 15], [-136, 19], [-118, 18], [-104, 20], [-84, 24], [-66, 19], [-56, 10], [-38, 9.5], [-28, 14], [-14, 18], [6, 19], [20, 16], [30, 16], [44, 18], [58, 17], [68, 14.8], [78, 17], [94, 19], [110, 18], [120, 15], [134, 17], [146, 13], [151, 7], [154, 0.6]]
## How far the tops of the walls lean in over the river.
const LEAN_W: Array = [[-154, 1], [-140, 5], [-100, 7], [-60, 2], [-36, 1], [-10, 6], [20, 8], [42, 14], [54, 13], [70, 4], [94, 7], [130, 4], [154, 1]]
const LEAN_E: Array = [[-154, 1], [-140, 6], [-100, 9], [-60, 3], [-36, 2], [-10, 7], [30, 5], [48, 6], [68, 3], [94, 10], [130, 5], [154, 1]]

## [name, from, to, middle, half width, level, speed]: each of the last four is a table along z.
const CHANNELS: Array = [
	["head", -160.0, -104.0, [[-154, 0], [-136, 1], [-116, 0], [-104, 0]], [[-154, 6], [-146, 9.5], [-136, 11.5], [-124, 9], [-114, 5.5], [-104, 4.5]], [[-154, 10.5], [-104, 10.4]], [[-150, 0.0], [-132, 0.5], [-120, 1.4], [-104, 2.6]]],
	["loud", -110.0, -58.0, [[-110, 0], [-104, -3], [-94, -11.5], [-78, -12], [-66, -5], [-58, 0]], [[-110, 4], [-100, 3.6], [-80, 3.6], [-64, 4], [-58, 4]], [[-110, 10.5], [-103, 10.3], [-98, 9.7], [-91, 9.4], [-89.6, 8.4], [-81, 8.0], [-79.6, 7.2], [-58, 7.0]], [[-110, 2.2], [-100, 5.0], [-80, 6.0], [-66, 4.6], [-58, 4.6]]],
	["quiet", -110.0, -58.0, [[-110, 0], [-104, 3], [-94, 11], [-78, 12.5], [-66, 6], [-58, 0]], [[-110, 4], [-100, 4], [-84, 5], [-66, 4], [-58, 4]], [[-110, 10.5], [-88, 10.1], [-70, 7.6], [-58, 7.0]], [[-110, 2.0], [-98, 1.7], [-80, 2.0], [-70, 3.6], [-58, 4.6]]],
	["squeeze", -62.0, -28.0, [[-62, 0], [-44, -0.8], [-28, 0]], [[-62, 4], [-52, 3.6], [-40, 3.4], [-28, 4.2]], [[-62, 7.05], [-54, 6.8], [-40, 5.3], [-28, 5.0]], [[-62, 4.6], [-48, 6.6], [-34, 5.2], [-28, 3.6]]],
	["oldman", -34.0, 24.0, [[-34, 0], [-27, -3], [-16, -11], [4, -11], [14, -6], [24, 0]], [[-34, 4], [-20, 3.6], [6, 3.6], [24, 4.4]], [[-34, 5.05], [-26, 4.95], [-8, 4.7], [-3.4, 4.6], [-2.0, 2.9], [24, 2.5]], [[-34, 4.0], [-20, 3.2], [-6, 3.8], [6, 4.2], [24, 2.6]]],
	["by", -34.0, 24.0, [[-34, 0], [-27, 3], [-14, 9.5], [4, 10], [14, 6], [24, 0]], [[-34, 4], [-20, 3.6], [6, 3.8], [24, 4.4]], [[-34, 5.05], [-20, 4.6], [4, 3.0], [24, 2.5]], [[-34, 4.0], [-20, 3.8], [0, 4.4], [24, 2.6]]],
	["pool", 20.0, 74.0, [[20, 0], [36, 1], [50, 0.5], [64, 0], [74, 0]], [[20, 4.4], [30, 7.5], [44, 9.5], [56, 8.5], [66, 5], [74, 4.5]], [[20, 2.52], [40, 2.4], [74, 2.2]], [[20, 2.4], [34, 1.1], [56, 1.1], [68, 2.6], [74, 3.0]]],
	["light", 68.0, 122.0, [[68, 0], [75, -3], [85, -10], [100, -10.5], [112, -5], [122, 0]], [[68, 4.4], [84, 3.6], [104, 3.8], [122, 5]], [[68, 2.25], [84, 1.8], [102, 0.5], [114, 0.05], [122, 0]], [[68, 3.0], [84, 4.0], [104, 4.0], [122, 1.6]]],
	["dark", 68.0, 122.0, [[68, 0], [75, 3], [85, 10], [100, 11], [112, 6], [122, 0]], [[68, 4.4], [84, 3.6], [104, 3.8], [122, 5]], [[68, 2.25], [88, 2.0], [92.4, 1.9], [93.8, 0.4], [114, 0.05], [122, 0]], [[68, 3.0], [84, 3.4], [98, 4.4], [122, 1.6]]],
	["last", 116.0, 160.0, [[116, 0], [134, 0], [154, 0]], [[116, 4.8], [126, 8], [136, 10], [146, 8.5], [154, 6]], [[116, 0.02], [154, 0]], [[116, 1.8], [128, 0.8], [140, 0.25], [150, 0.0]]],
]

## Openings: [wall, station, sill (metres above the river there; for the stairs, height), half width, height].
const HOLES: Dictionary = {
	"stair_w": [WEST, 33.0, 14.0, 1.5, 3.4],
	"stair_e": [EAST, 63.0, 14.0, 1.5, 3.4],
	"veil": [EAST, 27.0, NAN, 1.9, 3.6],            # (NAN: on the ground, wherever that is)
	"culvert": [EAST, -47.0, NAN, 1.5, 2.7],
	"briar": [WEST, 104.0, NAN, 1.7, 3.1],
	"wicket": [WEST, 133.0, -2.6, 3.0, 7.2],
}

static var _nz: FastNoiseLite
static var _fine: FastNoiseLite
static var _cx := PackedFloat32Array()
static var _fw := PackedFloat32Array()
static var _fe := PackedFloat32Array()
static var _h := PackedFloat32Array()          # N x M heights
static var _lv := PackedFloat32Array()         # N x M: the river's level, carried across
static var _d := PackedFloat32Array()          # N x M: metres from the water's edge (negative in the water)
static var _sills: Dictionary = {}
static var _mz := INF
static var _mside := -1
static var _mb := 0.0
static var _mf := 0.0
static var _ml := 0.0
static var _mh: Array[String] = []
static var walls: Array = [[], []]             # the drawn sheets, kept: building them is the slow part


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
	return 17.0 * sin(z * 0.031 + 0.5) + 5.0 * sin(z * 0.073 + 1.2)


static func foot(side: int, z: float) -> float:
	return tab(FOOT_W if side == WEST else FOOT_E, z, absf(z) < 145.0)


static func station(i: int) -> float:
	return Z0 + i * STEP


## The channel this point belongs to: [index, metres outside its edge (negative: in it)].
static func channel(u: float, z: float) -> Array:
	var best := -1
	var d := 1e9
	for i in CHANNELS.size():
		var c: Array = CHANNELS[i]
		if z < float(c[1]) or z > float(c[2]):
			continue
		var off: float = absf(u - tab(c[3], z)) - tab(c[4], z)
		if off < d:
			d = off
			best = i
	return [best, d]


## [level carried across, metres from the water's edge]
static func _field(u: float, z: float) -> Vector2:
	var sum := 0.0
	var all := 0.0
	var d := 1e9
	for c: Array in CHANNELS:
		if z < float(c[1]) or z > float(c[2]):
			continue
		var off: float = absf(u - tab(c[3], z)) - tab(c[4], z)
		if off < 6.0:
			# measured square to the bank, not straight across the map: the river runs aslant as often as not
			var way: float = centre(z + 0.5) - centre(z - 0.5) + tab(c[3], z + 0.5) - tab(c[3], z - 0.5)
			off /= sqrt(1.0 + way * way)
		# (a channel fades in and out over its first and last few metres, so that nothing jumps where they overlap)
		var ease: float = smoothstep(0.0, 4.0, z - float(c[1])) * smoothstep(0.0, 4.0, float(c[2]) - z) + 0.0001
		var w: float = ease / pow(maxf(off, 0.0) + 0.6, 2.0)
		sum += tab(c[5], z, false) * w
		all += w
		d = minf(d, off)
	# the inlet to the Wicket, cut square by somebody
	if u < -4.0 and z > 120.0:
		d = minf(d, maxf(absf(z - float(HOLES["wicket"][1])) - 2.7, u + 5.0))
	return Vector2(sum / all, d)


static func ensure() -> void:
	if not _cx.is_empty():
		return
	_nz = FastNoiseLite.new()
	_nz.seed = 4950
	_nz.frequency = 0.05
	_nz.fractal_octaves = 2
	_fine = FastNoiseLite.new()
	_fine.seed = 4951
	_fine.frequency = 0.19
	_fine.fractal_octaves = 2
	_h.resize(N * M)
	_lv.resize(N * M)
	_d.resize(N * M)
	for i in N:
		var z: float = station(i)
		_cx.append(centre(z))
		_fw.append(foot(WEST, z) + 1.2)
		_fe.append(foot(EAST, z) + 1.2)
	# each row across on a core of its own
	var rows: Array = []
	rows.resize(N)
	var job: int = WorkerThreadPool.add_group_task(func(i: int) -> void:
		var z: float = station(i)
		var c: float = centre(z)
		var row := PackedFloat32Array()
		row.resize(M * 3)
		for j in M:
			var u: float = lerpf(-_fw[i], _fe[i], float(j) / (M - 1))
			var f: Vector2 = _field(u, z)
			row[j] = f.x
			row[M + j] = f.y
			row[M * 2 + j] = f.x + _rise(u, z, c, f.y)
		rows[i] = row, N, -1, true, "gorge land")
	WorkerThreadPool.wait_for_group_task_completion(job)
	for i in N:
		var row: PackedFloat32Array = rows[i]
		for j in M:
			_lv[i * M + j] = row[j]
			_d[i * M + j] = row[M + j]
			_h[i * M + j] = row[M * 2 + j]
	for id: String in HOLES:
		var s: float = float(HOLES[id][2])
		_sills[id] = base(int(HOLES[id][0]), float(HOLES[id][1])) + 0.06 if is_nan(s) else s


## How far the ground stands over the river's level, `d` metres from the water's edge.
static func _rise(u: float, z: float, c: float, d: float) -> float:
	if d < 0.0:
		var deep: float = 0.20 + 1.20 * smoothstep(0.0, -1.9, d) + 1.35 * smoothstep(-1.4, -2.9, d) + 0.9 * smoothstep(-4.0, -9.0, d)
		return -deep + 0.14 * _fine.get_noise_2d(c + u, z) * smoothstep(-0.5, -2.0, d)
	var up: float = -0.22 + 1.05 * smoothstep(-0.2, 2.6, d) + 0.35 * smoothstep(2.5, 7.0, d)
	up += _fine.get_noise_2d(c + u, z) * 0.5 * smoothstep(0.8, 3.5, d)
	# (the islands are backs of rock, not lawns)
	if absf(z) < 118.0 and absf(u) < 9.0:
		var hump: float = smoothstep(2.2, 5.0, d)
		up += hump * (0.7 + 1.3 * absf(_nz.get_noise_2d(c + u + 40.0, z * 1.6)))
	# it climbs a little into the foot of the walls
	var wall: float = minf(u + foot(WEST, z), foot(EAST, z) - u)
	return up + 0.55 * smoothstep(1.8, -0.6, wall)


static func _read(a: PackedFloat32Array, x: float, z: float) -> float:
	var g: float = clampf((z - Z0) / STEP, 0.0, N - 1.001)
	var i: int = int(g)
	var f: float = g - i
	var u: float = x - lerpf(_cx[i], _cx[i + 1], f)
	var w: float = lerpf(_fw[i], _fw[i + 1], f)
	var e: float = lerpf(_fe[i], _fe[i + 1], f)
	var k: float = clampf((u + w) / (w + e) * (M - 1), 0.0, M - 1.001)
	var j: int = int(k)
	var t: float = k - j
	return lerpf(lerpf(a[i * M + j], a[i * M + j + 1], t), lerpf(a[(i + 1) * M + j], a[(i + 1) * M + j + 1], t), f)


static func height(x: float, z: float) -> float:
	return _read(_h, x, z)


## Does the point lie between the walls (at the level of the ground)?
static func inside(x: float, z: float, margin: float = 0.0) -> bool:
	if z < Z0 or z > Z1:
		return false
	var u: float = x - centre(z)
	return u > -foot(WEST, z) + margin and u < foot(EAST, z) - margin


## The river's level at this place (on dry land: what it would be).
static func level(x: float, z: float) -> float:
	return _read(_lv, x, z)


## Metres from the water's edge: negative in the water.
static func shore(x: float, z: float) -> float:
	return _read(_d, x, z)


static func ground(u: float, z: float) -> Vector3:
	var x: float = centre(z) + u
	return Vector3(x, height(x, z), z)


## A point on a bank: 0 at the water's edge, 1 at the foot of the wall.
static func bank(side: int, z: float, t: float) -> Vector3:
	var edge := 0.0
	for c: Array in CHANNELS:
		if z < float(c[1]) or z > float(c[2]):
			continue
		var m: float = tab(c[3], z)
		var w: float = tab(c[4], z)
		edge = maxf(edge, w - m) if side == WEST else maxf(edge, m + w)
	var u: float = lerpf(edge, foot(side, z), t)
	return ground(-u if side == WEST else u, z)


## The middle of a channel, on the water.
static func midstream(id: String, z: float) -> Vector3:
	for c: Array in CHANNELS:
		if c[0] == id:
			return Vector3(centre(z) + tab(c[3], z), tab(c[5], z, false), z)
	return Vector3.ZERO


## Which way the river goes here, and how fast.
static func flow(x: float, z: float) -> Vector3:
	var u: float = x - centre(z)
	var e: Array = channel(u, z)
	if int(e[0]) < 0 or float(e[1]) > 0.6:
		return Vector3.ZERO
	var c: Array = CHANNELS[e[0]]
	var speed := 0.0
	var way := 0.0
	var all := 0.0
	for c2: Array in CHANNELS:                     # (where two overlap they are the same water)
		if z < float(c2[1]) or z > float(c2[2]):
			continue
		var off: float = absf(u - tab(c2[3], z)) - tab(c2[4], z)
		if off > 0.0:
			continue
		var w: float = minf(-off, 1.5) * minf(4.0, minf(z - float(c2[1]), float(c2[2]) - z)) + 0.001
		speed += tab(c2[6], z) * w
		way += (tab(c2[3], z + 1.0) - tab(c2[3], z - 1.0)) * 0.5 * w
		all += w
	if all <= 0.0:
		speed = tab(c[6], z)
		all = 1.0
	var d := Vector3(centre(z + 0.5) - centre(z - 0.5) + way / all, 0, 1.0).normalized()
	var out: Vector3 = d * speed / all * smoothstep(0.5, -1.6, float(e[1]))
	# along the edges it sets back toward the middle a little: it does not leave anybody on the nose of an island
	out.x += signf(tab(c[3], z) - u) * minf(1.8, speed / all * 0.5) * smoothstep(-2.8, -0.9, float(e[1]))
	return out


# ---------------------------------------------------------------- the walls

static func hash1(k: float) -> float:
	return fposmod(sin(k * 12.9898 + 4.1) * 43758.5453, 1.0)


## Where the river is, for a wall: the ground at its foot.
static func base(side: int, z: float) -> float:
	var x: float = centre(z) + (-foot(side, z) if side == WEST else foot(side, z))
	return height(x, z)


## How far out from the river's line the rock is, at a height.
static func wall_u(side: int, z: float, y: float) -> float:
	if z != _mz or side != _mside:         # (asked for a whole column at a time, mostly)
		_mz = z
		_mside = side
		_mb = base(side, z)
		_mf = foot(side, z)
		_ml = tab(LEAN_W if side == WEST else LEAN_E, z)
		_mh.clear()
		for id: String in HOLES:
			if int(HOLES[id][0]) == side and absf(z - float(HOLES[id][1])) <= float(HOLES[id][3]) + 4.5:
				_mh.append(id)
	return _wall_at(side, z, y, _mb, _mf, _ml, _mh)


## The same, with what belongs to the column handed in: nothing is kept, so many can be worked out at once.
static func _wall_at(side: int, z: float, y: float, b: float, at_foot: float, lean: float, near: Array[String]) -> float:
	var h: float = maxf(0.0, y - b)
	var o: float = side * 90.0
	var ends: float = smoothstep(154.0, 140.0, absf(z))
	var u: float = at_foot
	# the river has been at the foot of it
	u += ends * (1.5 + 0.9 * _nz.get_noise_2d(z * 1.2, o + 400.0)) * smoothstep(0.1, 1.6, h) * smoothstep(7.5, 3.6, h)
	# and it leans
	u -= lean * pow(h / 43.0, 1.35)
	var free: float = smoothstep(1.0, 9.0, h) * ends
	u += _nz.get_noise_2d(z * 1.0 + o, y * 0.45) * 5.0 * free
	# slabs of slate, on a slant, one standing out over the next
	var dip: float = y + z * DIP * (1.0 if side == WEST else 0.7) + _nz.get_noise_2d(z * 0.6, o + y * 0.3) * 2.0
	var k: float = floorf(dip / 1.9)
	var t: float = dip / 1.9 - k
	var step: float = lerpf(hash1(k + o), hash1(k + 1.0 + o), smoothstep(0.86, 1.0, t))
	u += (step - 0.5) * 1.5 * smoothstep(0.4, 3.0, h) * lerpf(0.3, 1.0, ends)
	# clefts, where water comes down
	var cleft: float = pow(maxf(0.0, sin(z * 0.27 + _nz.get_noise_2d(z, y * 0.3 + o) * 2.4 + o)), 10.0)
	u += cleft * 1.7 * free
	u += _fine.get_noise_2d(z * 1.4 + o, y * 1.4) * 0.45 * smoothstep(0.0, 1.0, h)
	# round an opening it is as flat as whoever cut it could make it
	for id: String in near:
		var hl: Array = HOLES[id]
		var sl: float = _sills[id]
		var off: float = maxf(absf(z - float(hl[1])) - float(hl[3]) - 0.6, maxf(y - sl - float(hl[4]) - 0.8, sl - 1.0 - y))
		u = lerpf(face_u(id, z), u, smoothstep(0.0, 3.4, off))
	return lerpf(maxf(u, 0.35), -0.8, smoothstep(152.2, 153.8, absf(z)))          # (the ends are drawn shut)


## The flat a hole is cut in.
static func face_u(id: String, z: float) -> float:
	var side: int = HOLES[id][0]
	var s: float = HOLES[id][1]
	var y: float = _sills[id]
	return lerpf(foot(side, s), foot(side, z), 0.6) + 0.5 - tab(LEAN_W if side == WEST else LEAN_E, s) * pow(maxf(0.0, y - base(side, s)) / 43.0, 1.35)


## The frame of an opening: x along the wall, y up from the middle of its sill, z out over the river.
static func frame(id: String) -> Transform3D:
	var side: int = HOLES[id][0]
	var s: float = HOLES[id][1]
	var w: float = HOLES[id][3]
	var sg: float = -1.0 if side == WEST else 1.0
	var a := Vector3(centre(s - w) + sg * face_u(id, s - w), 0, s - w)
	var b := Vector3(centre(s + w) + sg * face_u(id, s + w), 0, s + w)
	var o := Vector3(centre(s) + sg * face_u(id, s), _sills[id], s)
	var x: Vector3 = (b - a).normalized() * (-1.0 if side == WEST else 1.0)
	return Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), o)


static func on_wall(side: int, z: float, y: float, out: float = 0.0) -> Vector3:
	var u: float = wall_u(side, z, y) - out
	return Vector3(centre(z) + (-u if side == WEST else u), y, z)


## The nearest the rock comes to the river between two heights: how wide a ledge must be to be `deep` clear of it.
static func ledge_u(side: int, z: float, y: float, tall: float = 2.6) -> float:
	var u := 1e9
	for k in 6:
		for dz: float in [-0.7, 0.0, 0.7]:
			u = minf(u, wall_u(side, z + dz, y + tall * k / 5.0))
	return u


## The line every opening is cut to: how high it is (0..1) at `f` of its half width.
static func arch(f: float) -> float:
	return pow(maxf(0.0, 1.0 - pow(absf(f), 2.4)), 0.55)


static func sill(id: String) -> float:
	return _sills[id]


static func _holed(side: int, a: Vector3, b: Vector3) -> bool:
	for id: String in HOLES:
		var h: Array = HOLES[id]
		if int(h[0]) != side:
			continue
		var w: float = float(h[3])
		var sa: float = a.z - float(h[1])
		var sb: float = b.z - float(h[1])
		if maxf(sa, sb) < -w or minf(sa, sb) > w:
			continue
		var low: float = _sills[id]
		if maxf(a.y, b.y) < low + 0.05:
			continue
		var s: float = 0.0 if sa * sb < 0.0 else minf(absf(sa), absf(sb))
		if minf(a.y, b.y) - low < arch(s / w) * float(h[4]):
			return true
	return false


## How high the rows of a wall are over its foot: close together where she can see them.
static func _rows() -> PackedFloat32Array:
	var out := PackedFloat32Array([-1.6, -0.6])
	var h := 0.0
	while h < 43.0:
		out.append(h)
		h += 0.62 if h < 9.0 else (0.95 if h < 20.0 else 1.5)
	return out


## One wall between two stations: [arrays for an ArrayMesh, faces for the collider].
static func sheet(side: int, i0: int, i1: int) -> Array:
	var rows: PackedFloat32Array = _rows()
	var back := 4                       # rows of the brow and what stands behind it
	var r: int = rows.size() + back
	var lo: int = maxi(0, i0 - 1)
	var hi: int = mini(N - 1, i1 + 1)
	var grid := PackedVector3Array()
	grid.resize((hi - lo + 1) * r)
	for i in range(lo, hi + 1):
		var z: float = station(i)
		var b: float = base(side, z)
		var sg: float = -1.0 if side == WEST else 1.0
		var top: float = RIM + _nz.get_noise_2d(z * 1.5, side * 70.0) * 3.0
		var u := 0.0
		var at_foot: float = foot(side, z)
		var lean: float = tab(LEAN_W if side == WEST else LEAN_E, z)
		var near: Array[String] = []
		for id: String in HOLES:
			if int(HOLES[id][0]) == side and absf(z - float(HOLES[id][1])) <= float(HOLES[id][3]) + 4.5:
				near.append(id)
		for k in rows.size():
			var y: float = lerpf(b, top, maxf(0.0, rows[k]) / 43.0) if rows[k] > 9.0 else b + rows[k]
			y = lerpf(b + rows[k], y, smoothstep(9.0, 20.0, rows[k]))
			u = _wall_at(side, z, y, b, at_foot, lean, near)
			if rows[k] < 0.0:
				u = at_foot + 0.3 - rows[k] * 0.3
			grid[(i - lo) * r + k] = Vector3(_cx[i] + sg * u, y, z)
		for k2 in back:
			var out: float = [1.2, 5.0, 13.0, 26.0][k2]
			var up: float = [0.9, 1.5, 3.8, 1.0][k2] + _nz.get_noise_2d(z * 2.0 + k2 * 30.0, side * 40.0) * 2.0
			grid[(i - lo) * r + rows.size() + k2] = Vector3(_cx[i] + sg * (u + out), top + up, z)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for i2 in range(i0, i1 + 1):
		for k3 in r:
			var g: int = (i2 - lo) * r + k3
			var a: Vector3 = grid[g - r if i2 > lo else g]
			var b2: Vector3 = grid[g + r if i2 < hi else g]
			var c: Vector3 = grid[g - 1 if k3 > 0 else g]
			var d: Vector3 = grid[g + 1 if k3 < r - 1 else g]
			var nn: Vector3 = (b2 - a).cross(d - c)
			if side == WEST:
				nn = -nn
			v.append(grid[g])
			n.append(nn.normalized() if nn.length_squared() > 1e-9 else Vector3.UP)
			col.append(Color(0, 0, 1.0 if k3 >= rows.size() else 0.0, smoothstep(0.0, 1.0, clampf((k3 - 2) / 14.0, 0.0, 1.0))))
	for i3 in i1 - i0:
		for k4 in r - 1:
			var q: int = i3 * r + k4
			if _holed(side, v[q], v[q + r + 1]):
				continue
			if side == WEST:
				idx.append_array(PackedInt32Array([q, q + r, q + 1, q + r, q + r + 1, q + 1]))
			else:
				idx.append_array(PackedInt32Array([q, q + 1, q + r, q + r, q + 1, q + r + 1]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var faces := PackedVector3Array()
	faces.resize(idx.size())
	for t in idx.size():
		faces[t] = v[idx[t]]
	return [arr, faces]


## The floor between two stations, or the river lying over it: `of` 0 the ground, 1 the water.
static func floor_sheet(i0: int, i1: int, of: int) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var a: PackedFloat32Array = _h if of == 0 else _lv
	for i in range(i0, i1 + 1):
		var z: float = station(i)
		for j in M:
			var g: int = i * M + j
			var u: float = lerpf(-_fw[i], _fe[i], float(j) / (M - 1))
			var du: float = (_fw[i] + _fe[i]) / (M - 1)
			v.append(Vector3(_cx[i] + u, a[g], z))
			var sx: float = (a[mini(g + 1, i * M + M - 1)] - a[maxi(g - 1, i * M)]) / (2.0 * du)
			var sz: float = (a[mini(i + 1, N - 1) * M + j] - a[maxi(i - 1, 0) * M + j]) / (2.0 * STEP)
			n.append(Vector3(-sx, 1.0, -sz).normalized())
			uv.append(Vector2(u, z))
			if of == 0:
				var e: float = foot(EAST, z)
				# the towpath, all the way down the east side
				var tow: float = tow_u(z)
				var worn: float = smoothstep(2.3, 0.2, absf(u - tow)) * smoothstep(0.4, 1.6, _d[g])
				worn = maxf(worn, smoothstep(11.0, 6.0, Vector2(u + 15.0, z - 46.0).length() * (1.0 if u < -11.0 else 2.0)) * 0.9)
				col.append(Color(worn, smoothstep(1.6, 0.0, _d[g]), smoothstep(-2.0, 1.0, u - e) * 0.5, 1.0))
			else:
				var f: Vector3 = flow(_cx[i] + u, z) if _d[g] < 0.6 else Vector3.ZERO
				var fall: float = clampf(-sz * 0.9, 0.0, 1.0)
				col.append(Color(clampf((_lv[g] - _h[g]) / 3.0, 0.0, 1.0), clampf(f.length() / 8.0, 0.0, 1.0), smoothstep(0.10, 0.75, fall), clampf((f.x / maxf(f.z, 0.01) - (centre(z + 0.5) - centre(z - 0.5))) * 0.5 + 0.5, 0.0, 1.0)))
	for i2 in i1 - i0:
		for j2 in M - 1:
			var q: int = i2 * M + j2
			if of == 1:
				var g2: int = i0 * M + q
				if minf(minf(_d[g2], _d[g2 + 1]), minf(_d[g2 + M], _d[g2 + M + 1])) > 1.2:
					continue
			idx.append_array(PackedInt32Array([q, q + 1, q + M, q + 1, q + M + 1, q + M]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var faces := PackedVector3Array()
	faces.resize(idx.size())
	for t in idx.size():
		faces[t] = v[idx[t]]
	return [arr, faces]


static func _one_sheet(k: int, jobs: Array, made: Array) -> void:
	var e: Array = jobs[k]
	if int(e[0]) == 0 or int(e[0]) == 3:
		made[k] = floor_sheet(e[1], e[2], 0 if int(e[0]) == 0 else 1)
	else:
		made[k] = sheet(WEST if int(e[0]) == 1 else EAST, e[1], e[2])


## Every sheet there is, in lengths of `chunk` stations, each worked out on a core of its own:
## [[arrays, faces, "floor" or "wall"], ...] and then the water, [arrays, ...].
static func sheets(chunk: int) -> Array:
	var jobs: Array = []
	for i in range(0, N - 1, chunk):
		var j: int = mini(N - 1, i + chunk)
		jobs.append_array([[0, i, j], [1, i, j], [2, i, j], [3, i, j]])
	var made: Array = []
	made.resize(jobs.size())
	var id: int = WorkerThreadPool.add_group_task(_one_sheet.bind(jobs, made), jobs.size(), -1, true, "gorge rock")
	WorkerThreadPool.wait_for_group_task_completion(id)
	var solid: Array = []
	var wet: Array = []
	for k in jobs.size():
		if int(jobs[k][0]) == 3:
			wet.append(made[k][0])
		else:
			solid.append([made[k][0], made[k][1], "floor" if int(jobs[k][0]) == 0 else "wall"])
	return [solid, wet]


## Where the towpath runs: halfway between the water and the east wall.
static func tow_u(z: float) -> float:
	var edge := 0.0
	for c: Array in CHANNELS:
		if z >= float(c[1]) and z <= float(c[2]):
			edge = maxf(edge, tab(c[3], z) + tab(c[4], z))
	# (it gives the foot of the garden's ledge some room)
	return lerpf(edge, foot(EAST, z), lerpf(0.56, 0.36, smoothstep(-108.0, -98.0, z) * smoothstep(-58.0, -66.0, z)))


static func tow(z: float) -> Vector3:
	return ground(tow_u(z), z)


## How long the river is, from the Head to the Swallow, by the arms the song goes by.
static func river_length() -> float:
	var sum := 0.0
	var was := Vector3.INF
	for i in 301:
		var z: float = -148.0 + i
		var id: String = "head" if z < -107.0 else ("loud" if z < -60.0 else ("squeeze" if z < -31.0 else ("by" if z < 22.0 else ("pool" if z < 71.0 else ("light" if z < 119.0 else "last")))))
		var p: Vector3 = midstream(id, z)
		if was != Vector3.INF:
			sum += p.distance_to(was)
		was = p
	return sum
