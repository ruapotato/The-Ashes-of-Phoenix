class_name AshLand
extends RefCounted
## The shape of the Ashlands: firm ground that never changes, and on top of it ash that does. North is -z.
##
## The ash goes to whatever is warmest. Each of the great dunes (DUNES) has a place where it lies when nothing is alight; a
## warm point - one of the four road-fires, or the phoenix egg wherever it has been set down - calls every dune that is
## within REACH of it, and they come up to TRAVEL metres toward it, and stop a little short. That is the whole of the rule:
## everything that is covered, uncovered or climbed in the Ashlands follows from it.
##
##   ensure()               works out the firm ground, once
##   heap(warm, egg)        the depth of ash everywhere when `warm` (Vector2.INF: nothing) is the warmest thing there is
##   base(x, z)             the firm ground         depth(grid, x, z)   how deep a given heap lies there

const SIZE := 384.0
const HALF := 192.0
const CELL := 2.0
const N := 193
const EDGE := 171.0                       # beyond this she is walked round in a circle

const REACH := 84.0
const TRAVEL := 34.0

# ---- where things are
const GATE := Vector2(112, -118)
const FIRES: Array[Vector2] = [Vector2(95.5, -95), Vector2(88, 6), Vector2(-58, -46), Vector2(34, 108)]
const HOME := Vector2(108, -54)            # Dorcas's
const STREET := Vector2(18, -34)           # the middle of Lamp Row, which runs east and west
const HALL := Vector2(-14, 46)
const BOAT := Vector2(66, 86)              # the tree with a boat in it
const TREE := Vector2(-92, 92)             # the Snag
const DOOR := Vector2(-84.6, 84.6)         # the way in between its roots
const HAND := Vector2(-44, 58)
const WOOD := Vector2(-36, -122)           # the dead forest
const TALL := Vector2(-52, -128)           # the tallest stump in it
const GLASS := Vector2(-124, -44)
const WHALE := Vector2(24, 62)
const CLOCK := Vector2(44, -92)
const LIGHT := Vector2(138, 66)            # the lamp-room of a lighthouse
const DOORS := Vector2(-103, -7)
const CHAIRS := Vector2(-78, 40)

## The dunes: where each rests, how high, how wide, how far off it can be called from (0: REACH). The last is the great one at
## the Snag, which no road-fire has ever moved.
const DUNES: Array = [
	[Vector2(97.5, -63), 5.0, 12.5],          # on Dorcas's step
	[Vector2(3, -34), 5.6, 14.5],           # the west half of Lamp Row
	[Vector2(35, -34), 5.6, 14.5],          # the east half
	[Vector2(101, 68), 8.6, 14.0],          # east of the boat
	[Vector2(-14, 45), 6.4, 13.5],          # over the painted hall
	[Vector2(-96, -78), 6.5, 17.0],
	[Vector2(-128, 22), 7.0, 18.0],
	[Vector2(136, 14), 6.0, 15.0],
	[Vector2(4, -84), 4.6, 13.0],
	[Vector2(-14, 142), 7.5, 17.0],
	[Vector2(-80, 80.5), 11.0, 15.5]]
const GREAT := 10

## The old road, and the ways that leave it: points, half-width.
const ROADS: Array = [
	[[Vector2(118, -124), Vector2(104, -110), Vector2(84, -90), Vector2(66, -62), Vector2(50, -38), Vector2(18, -33), Vector2(-14, -36), Vector2(-46, -40), Vector2(-74, -16), Vector2(-88, 16), Vector2(-76, 48), Vector2(-74, 72)], 2.6],
	[[Vector2(50, -38), Vector2(70, -18), Vector2(82, 6), Vector2(84, 40), Vector2(60, 66), Vector2(40, 98), Vector2(12, 74), Vector2(-14, 54), Vector2(-44, 48), Vector2(-76, 48)], 2.0]]

## Levelled ground: middle, radius, height.
const PADS: Array = [[HOME, 9.0, 1.6], [GATE, 9.0, 2.2], [HALL, 14.0, -0.6], [HAND, 7.0, 0.4], [TREE, 17.0, 1.4], [WHALE, 11.0, 0.2]]

static var _b := PackedFloat32Array()      # firm ground
static var _c := PackedColorArray()        # r road, g glass, b ash that never moves (0..1), a burnt black
static var _lines: Array = []
static var _nz: FastNoiseLite
static var great_gone := false             # she has been in under the Snag: its drift does not come back


static func rnd(x: float, z: float, f: float = 1.0) -> float:
	return _nz.get_noise_2d(x * f, z * f)


## The dunes past the edge, that go on as far as anybody has looked.
static func far(x: float, z: float) -> float:
	var h: float = 5.5 + 7.5 * rnd(x + 500.0, z * 1.5, 0.45) + 4.0 * absf(sin((x * 0.6 + z) * 0.030 + 3.0 * rnd(x, z, 0.3)))
	return h + clampf((Vector2(x, z).length() - 230.0) * 0.045, 0.0, 14.0)


static func _road(x: float, z: float) -> float:
	var worn := 0.0
	var q := Vector2(x, z)
	for l: Array in _lines:
		if not (l[2] as Rect2).has_point(q):
			continue
		var pts: PackedVector2Array = l[0]
		var best := 1e9
		for i in pts.size() - 1:
			best = minf(best, q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q, pts[i], pts[i + 1])))
		worn = maxf(worn, 1.0 - smoothstep(float(l[1]) * 0.8, float(l[1]) * 1.5, sqrt(best) + rnd(x, z, 6.0) * 1.0))
	return worn


static func _raw(x: float, z: float) -> Array:
	var r: float = Vector2(x, z).length()
	var road: float = _road(x, z)
	var h: float = 1.2 + rnd(x, z, 0.55) * 7.0 + rnd(x + 90.0, z, 1.8) * 2.2 * (1.0 - road * 0.7)
	# long low swells all combed one way, which is most of what there is to see
	var swell: float = 1.0 - absf(sin((x * 0.42 - z * 0.9) * 0.045 + rnd(x, z, 0.7) * 2.4))
	var still: float = smoothstep(0.02, 0.30, rnd(x - 300.0, z, 1.1) + 0.12)
	h += pow(swell, 2.0) * 2.4 * still * (1.0 - road)
	# Lamp Row lies along the bottom of a shallow trough
	var st: Vector2 = (Vector2(x, z) - STREET) / Vector2(44.0, 17.0)
	h = lerpf(h, -0.4 + rnd(x, z, 3.0) * 0.3, 1.0 - smoothstep(0.62, 1.15, st.length()))
	for p: Array in PADS:
		var off: float = Vector2(x, z).distance_to(p[0])
		h = lerpf(float(p[2]), h, smoothstep(float(p[1]) * 0.7, float(p[1]) + 7.0, off))
	# round every fire, a level place to stand
	for f: Vector2 in FIRES:
		var fo: float = Vector2(x, z).distance_to(f)
		if fo < 13.0:
			h = lerpf(1.6, h, smoothstep(4.0, 13.0, fo))
	# where the lightning came down the ground ran, and set
	var gd: float = Vector2(x, z).distance_to(GLASS) + rnd(x, z, 2.6) * 11.0
	var glass: float = 1.0 - smoothstep(17.0, 24.0, gd)
	h = lerpf(h, 0.2 + 0.9 * absf(rnd(x, z, 5.0)) + 0.05 * gd, glass * 0.9)
	still *= 1.0 - glass
	# the edge: dunes, and then more dunes
	var rim: float = smoothstep(EDGE - 13.0, EDGE + 14.0, r)
	h = lerpf(h, far(x, z), rim)
	still = maxf(still, rim)
	var burnt: float = 1.0 - smoothstep(16.0, 34.0, Vector2(x, z).distance_to(TREE) + rnd(x, z, 2.0) * 10.0)
	burnt = maxf(burnt, 0.8 * (1.0 - smoothstep(20.0, 42.0, Vector2(x, z).distance_to(WOOD) + rnd(x, z, 2.0) * 14.0)))
	return [h, Color(road * (1.0 - rim), glass, still * (1.0 - road * 0.6), burnt)]


static func _row(j: int) -> void:
	for i in N:
		var e: Array = _raw(i * CELL - HALF, j * CELL - HALF)
		_b[j * N + i] = e[0]
		_c[j * N + i] = e[1]


static func ensure() -> void:
	if not _b.is_empty():
		return
	_nz = FastNoiseLite.new()
	_nz.seed = 913
	_nz.frequency = 0.02
	_nz.fractal_octaves = 3
	for rd: Array in ROADS:
		var ctl: Array = rd[0]
		var pts := PackedVector2Array()
		for i in ctl.size() - 1:
			var p0: Vector2 = ctl[maxi(i - 1, 0)]
			var p3: Vector2 = ctl[mini(i + 2, ctl.size() - 1)]
			for k in 5:
				pts.append((ctl[i] as Vector2).cubic_interpolate(ctl[i + 1], p0, p3, k / 5.0))
		pts.append(ctl[ctl.size() - 1])
		var box := Rect2(pts[0], Vector2.ZERO)
		for p in pts:
			box = box.expand(p)
		_lines.append([pts, float(rd[1]), box.grow(7.0)])
	_b.resize(N * N)
	_c.resize(N * N)
	var id: int = WorkerThreadPool.add_group_task(_row, N, -1, true, "ash land")
	WorkerThreadPool.wait_for_group_task_completion(id)


# ---------------------------------------------------------------- the ash

## Where dune `k` comes to lie when `warm` is the warmest thing there is.
static func dune_at(k: int, warm: Vector2, egg: bool = false) -> Vector2:
	var rest: Vector2 = DUNES[k][0]
	if warm == Vector2.INF or (k == GREAT and not egg):
		return rest
	var d: float = rest.distance_to(warm)
	if d > REACH:
		return rest
	# it stops short of a fire that has been burning for years; it all but climbs on to the egg
	var short: float = float(DUNES[k][2]) * (1.15 if egg else 1.45)
	return rest + (warm - rest).normalized() * clampf(d - short, 0.0, TRAVEL)


## The depth of the ash over every point of the grid.
static func heap(warm: Vector2, egg: bool = false) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(N * N)
	for k in DUNES.size():
		if k == GREAT and great_gone:
			continue
		var rest: Vector2 = DUNES[k][0]
		var c: Vector2 = dune_at(k, warm, egg)
		var tall: float = DUNES[k][1]
		var r: float = DUNES[k][2]
		# its long back is to where it came from, and its steep side to where it is going
		var way: Vector2 = (c - rest).normalized() if c.distance_to(rest) > 1.0 else Vector2(0.42, 0.91)
		var span: int = int(r * 2.3 / CELL)
		var ci: int = int(round((c.x + HALF) / CELL))
		var cj: int = int(round((c.y + HALF) / CELL))
		for j in range(maxi(0, cj - span), mini(N, cj + span + 1)):
			for i in range(maxi(0, ci - span), mini(N, ci + span + 1)):
				var o := Vector2(i * CELL - HALF - c.x, j * CELL - HALF - c.y)
				var u: float = o.dot(way)
				var v: float = o.dot(Vector2(-way.y, way.x))
				# two horns, swept forward
				u -= absf(v) * absf(v) * 0.022
				u /= (r * 0.80 if u > 0.0 else r * 1.12)
				v /= r * 1.05
				var q: float = u * u + v * v
				if q < 3.05:
					var a: float = tall * 1.05 * (exp(-q) - 0.0474)
					if a > 0.0:
						var at: int = j * N + i
						out[at] = sqrt(out[at] * out[at] + a * a)
	return out


## Reads a grid between its points, over the same two triangles the ground is drawn with.
static func read(g: PackedFloat32Array, x: float, z: float) -> float:
	var gx: float = clampf((x + HALF) / CELL, 0.0, N - 1.001)
	var gz: float = clampf((z + HALF) / CELL, 0.0, N - 1.001)
	var i: int = int(gx)
	var j: int = int(gz)
	var fx: float = gx - i
	var fz: float = gz - j
	var k: int = j * N + i
	if fx + fz <= 1.0:
		return g[k] + (g[k + 1] - g[k]) * fx + (g[k + N] - g[k]) * fz
	return g[k + N + 1] + (g[k + N] - g[k + N + 1]) * (1.0 - fx) + (g[k + 1] - g[k + N + 1]) * (1.0 - fz)


static func base(x: float, z: float) -> float:
	return read(_b, x, z)


static func firm(p: Vector2) -> Vector3:
	return Vector3(p.x, base(p.x, p.y), p.y)


## What lies there: r road, g glass, b ash that stays, a burnt black.
static func lie(x: float, z: float) -> Color:
	return _c[clampi(int(round((z + HALF) / CELL)), 0, N - 1) * N + clampi(int(round((x + HALF) / CELL)), 0, N - 1)]


static func steep(x: float, z: float) -> float:
	var h: float = base(x, z)
	return absf(base(x + 1.0, z) - h) + absf(base(x, z + 1.0) - h)


## Clear of everything built, and of every place the great dunes can come to lie over a fire or a door.
static func open_ground(p: Vector2, r: float) -> bool:
	if p.length() > EDGE - 4.0 or lie(p.x, p.y).r > 0.15:
		return false
	for w: Array in [[HOME, 12.0], [GATE, 9.0], [HALL, 15.0], [BOAT, 9.0], [TREE, 20.0], [HAND, 9.0], [TALL, 9.0], [GLASS, 9.0], [WHALE, 13.0], [CLOCK, 9.0], [LIGHT, 8.0], [DOORS, 11.0], [CHAIRS, 13.0]]:
		if p.distance_to(w[0]) < float(w[1]) + r:
			return false
	for f: Vector2 in FIRES:
		if p.distance_to(f) < 6.0 + r:
			return false
	var st: Vector2 = (p - STREET).abs()
	return not (st.x < 38.0 + r and st.y < 15.0 + r)
