class_name VillageHomes
extends RefCounted
## What each of Hearthvale's six huts looks like from outside. They are all the same round room underneath (Interior),
## but whoever lives in one has been at it for years:
##   0  Ember      flame-red thatch, a gabled porch, sunflowers, a weather-phoenix on the chimney
##   1  Maren, Bram   a golden roof like a loaf, a clay oven with a fire in it, herbs drying under the eaves
##   2  Hesta, Pip, Wren   painted shingles and a crooked hat of a roof, a swing, toys, a line of small washing, a stuck kite
##   3  Orra       THE SHOP: stone and slate, a sign you can read from the Roost, a forge under a lean-to, wares under an awning
##   4  Dalla, Ysolde   bird-keepers, always out: a nest for a crown, nest-holes in the wall, a dovecote on a pole
##   5  Old Tolle  lives under his old boat
## Everything here is in the hut's own frame: the door faces local +Z, angles run from it, sizes are before the hut's scale.
## A roof is drawn and made solid from the same profile, so she stands on what she sees.

## [height, radius] from the eaves up. A flat top is a flat top: 3 and 4 can be stood on.
const ROOFS: Array = [
	[[2.66, 3.75], [3.01, 3.55], [4.06, 2.4], [5.16, 1.2], [5.96, 0.35], [6.36, 0.05]],
	[[2.66, 3.75], [3.06, 3.62], [3.96, 2.74], [4.76, 1.82], [5.28, 1.0], [5.54, 0.1]],
	[[2.66, 3.75], [3.01, 3.55], [4.06, 2.45], [5.16, 1.36], [6.16, 0.62], [6.76, 0.3]],
	[[2.66, 3.96], [2.96, 3.76], [4.06, 2.6], [5.16, 1.4], [5.61, 0.82]],
	[[2.66, 3.75], [3.01, 3.55], [4.06, 2.4], [5.16, 1.2], [5.66, 0.66]],
	[],
]
const SIDES: Array[int] = [16, 16, 16, 8, 16, 0]          # how many corners the solid roof has (the slates lie on eight faces)
const FLAT_TOP: Array[int] = [3, 4]
## Solid chimneys: [middle, size].
const CHIMNEYS: Dictionary = {
	0: [Vector3(-1.5, 4.76, -0.8), Vector3(0.6, 1.4, 0.6)],
	1: [Vector3(1.5, 4.66, -1.1), Vector3(0.75, 1.7, 0.75)],
}
# the boat: half its length, half its beam, how high the keel stands over the gunwales
const BOAT_L := 5.3
const BOAT_B := 3.72
const BOAT_H := 2.75
const EAVE := 2.66            # (a head and a hat above whoever lives there)

static var _mats: Dictionary = {}


static func mat(id: String) -> ShaderMaterial:
	if _mats.has(id):
		return _mats[id]
	var m: ShaderMaterial
	match id:
		"straw":          # painted by its vertices
			m = Mats.toon(Color.WHITE, {"kind": "thatch", "unit": -1.0, "color2": Color(0.86, 0.82, 0.78), "gradient": 1.0, "outline": 0.022, "grain": 0.34, "grain_scale": 5.0, "shade_soft": 0.1})
		"shingle":
			m = Mats.toon(Color.WHITE, {"kind": "slate", "outline": 0.012, "grain": 0.30, "grain_scale": 5.0, "shade_soft": 0.08})
		"wall_home":
			m = _plaster(Color(0.97, 0.83, 0.64))
		"wall_maren":
			m = _plaster(Color(0.96, 0.89, 0.66))
		"wall_pip":
			m = _plaster(Color(0.68, 0.86, 0.78))
		"wall_birds":
			m = _plaster(Color(0.78, 0.60, 0.58))
		"wall_smithy":
			m = Mats.toon(Color(0.60, 0.58, 0.58), {"outline": 0.02, "tile_size": 0.62, "grain": 0.3, "grain_scale": 2.4, "shade_soft": 0.07, "moss_amount": 0.4})
		"field_stone":
			m = Mats.toon(Color(0.66, 0.60, 0.54), {"outline": 0.016, "tile_size": 0.42, "grain": 0.28, "grain_scale": 2.6, "moss_amount": 0.5})
		"clay":
			m = Mats.toon(Color(0.80, 0.50, 0.33), {"kind": "plaster", "unit": -1.0, "color2": Color(0.92, 0.66, 0.44), "gradient": 1.0, "outline": 0.018, "grain": 0.32, "grain_scale": 3.6, "shade_soft": 0.1})
		"soot":
			m = Mats.toon(Color(0.10, 0.07, 0.07), {"outline": 0.0, "rim": 0.0})
		"board":
			m = Mats.toon(Color.WHITE, {"kind": "paint", "outline": 0.012, "grain": 0.42, "grain_scale": 6.0, "shade_soft": 0.08})
		"steel":
			m = Mats.toon(Color(0.68, 0.70, 0.75), {"kind": "metal", "outline": 0.008, "spec": 0.9})
		"net":
			m = Mats.toon(Color(0.58, 0.54, 0.40), {"kind": "net", "outline": 0.0, "grain": 0.4, "grain_scale": 12.0})
		_:
			m = Mats.toon(Color(id), {"kind": "paint", "outline": 0.012, "grain": 0.25, "grain_scale": 6.0})          # a colour by its html name
	_mats[id] = m
	return m


static func _plaster(c: Color) -> ShaderMaterial:
	return Mats.toon(c, {"kind": "plaster", "outline": 0.02, "grain": 0.18, "grain_scale": 3.0, "shade_soft": 0.08})


static func dir(a: float) -> Vector3:
	return Vector3(sin(a), 0, cos(a))


static func at(a: float, r: float, y: float = 0.0) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r)


# ---------------------------------------------------------------- the roofs, as things to stand on

static func crown(i: int) -> float:
	var p: Array = ROOFS[i]
	return float(p[p.size() - 1][0]) if not p.is_empty() else EAVE + BOAT_H


## The solid roof, in the hut's frame: one convex shape, or for a roof that curves inward one for each band of it.
static func hulls(i: int) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var pts := PackedVector3Array()
	if i == 5:
		for j in 13:
			for k in 11:
				pts.append(_boat(-1.0 + j / 6.0, PI * k / 10.0))
		out.append(pts)
		return out
	for n in (ROOFS[i] as Array).size():
		var ring: Array = ROOFS[i][n]
		var here := PackedVector3Array()
		for k in SIDES[i]:
			here.append(at(TAU * k / SIDES[i], ring[1], ring[0]))
		pts.append_array(here)
		if i == 2 and n > 0:
			out.append(pts)
			pts = here
	if i != 2:
		out.append(pts)
	return out


## A point on the upturned boat: t -1 (stern) .. 1 (bow), q 0 .. PI from one gunwale over the keel to the other.
static func _boat(t: float, q: float) -> Vector3:
	var beam: float = BOAT_B * (pow(1.0 - pow(maxf(t, 0.0), 2.7), 0.62) if t > 0.0 else 1.0 - 0.26 * t * t)
	var tall: float = BOAT_H * (1.0 - 0.34 * pow(maxf(t, 0.0), 3.0) - 0.16 * t * t)
	var y: float = pow(sin(q), 0.86) if q > 0.0001 and q < PI - 0.0001 else 0.0
	return Vector3(-t * BOAT_L, EAVE + tall * y, cos(q) * beam)


# ---------------------------------------------------------------- building kit

## Collects flat faces, each its own colour, turned to look the way they are told to.
class Faces extends RefCounted:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var uv2 := PackedVector2Array()
	var tan := PackedFloat32Array()

	func poly(p: Array, out: Vector3, col: Color, f0: float = 0.0, f1: float = 0.0) -> void:
		var flip: bool = ((p[2] as Vector3) - (p[0] as Vector3)).cross((p[1] as Vector3) - (p[0] as Vector3)).dot(out) < 0.0
		var k: int = v.size()
		var lin: Color = col.srgb_to_linear()
		# its frame (MeshKit): a slate or a bundle of straw runs up from its first edge, a long board runs along it
		var side: Vector3 = ((p[1] as Vector3) - (p[0] as Vector3)).normalized()
		var run: Vector3 = side.cross(out).normalized()
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q: Vector3 in p:
			var w := Vector2(q.dot(run), q.dot(side))
			lo = lo.min(w)
			hi = hi.max(w)
		if hi.y - lo.y > (hi.x - lo.x) * 1.6:
			var t: Vector3 = run
			run = side
			side = t
			lo = Vector2(lo.y, lo.x)
			hi = Vector2(hi.y, hi.x)
		var mine: Vector2 = MeshKit._code(MeshKit.FLAT, k / 4 + k / 16, hi.y - lo.y, hi.x - lo.x)
		var span: Vector2 = (hi - lo).max(Vector2(0.001, 0.001))
		for n in p.size():
			v.append(p[n])
			c.append(lin)
			uv.append(Vector2(0.5, f0 if n < 2 else f1))
			uv2.append(mine + MeshKit._in(((p[n] as Vector3).dot(run) - lo.x) / span.x, ((p[n] as Vector3).dot(side) - lo.y) / span.y))
			tan.append_array([run.x, run.y, run.z, 1.0])
		for n2 in range(1, p.size() - 1):
			idx.append_array(PackedInt32Array([k, k + n2 + 1, k + n2]) if flip else PackedInt32Array([k, k + n2, k + n2 + 1]))

	func mesh() -> ArrayMesh:
		return MeshKit.build(v, uv, idx, c, uv2, tan)

	## The same without its colours, for a material that uncoloured meshes share: the two must not be merged together.
	func plain() -> ArrayMesh:
		return MeshKit.build(v, uv, idx, PackedColorArray(), uv2, tan)


## A point u (0 eaves .. 1 crown) up a roof profile at bearing a. With `sides` the roof has that many flat faces.
static func _on_roof(prof: Array, u: float, a: float, sides: int = 0) -> Vector3:
	var total := 0.0
	for i in prof.size() - 1:
		total += Vector2(prof[i][0], prof[i][1]).distance_to(Vector2(prof[i + 1][0], prof[i + 1][1]))
	var left: float = clampf(u, 0.0, 1.0) * total
	for i2 in prof.size() - 1:
		var p := Vector2(prof[i2][0], prof[i2][1])
		var q := Vector2(prof[i2 + 1][0], prof[i2 + 1][1])
		var d: float = p.distance_to(q)
		if left <= d or i2 == prof.size() - 2:
			var e: Vector2 = p.lerp(q, clampf(left / d, 0.0, 1.0))
			var r: float = e.y
			if sides > 0:
				var half: float = PI / sides
				r *= cos(half) / cos(fposmod(a, half * 2.0) - half)
			return at(a, r, e.x)
		left -= d
	return Vector3.ZERO


## Thatch laid in shaggy courses, each hanging a ragged hem over the one below.
static func thatch(prof: Array, courses: int, low: Color, high: Color, seed_: int, shag: float = 1.0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var uv2 := PackedVector2Array()          # (its frame: up the slope, and round: MeshKit)
	var tan := PackedFloat32Array()
	var girth: float = TAU * float(prof[0][1])
	var slope: float = _on_roof(prof, 0.0, 0.0).distance_to(_on_roof(prof, 1.0, 0.0))
	var segs := 120
	for t in courses:
		var u0: float = float(t) / courses
		var u1: float = minf(1.0, float(t + 1) / courses + 0.35 / courses)
		var base: Color = low.lerp(high, float(t) / maxf(1.0, courses - 1.0))
		var from: int = v.size()
		var jag: Array[float] = []
		var tone: Array[float] = []
		for j in segs:
			jag.append(rng.randf_range(-0.05, 0.10) * shag + (0.06 * shag if j % 3 == 0 else 0.0))
			tone.append(rng.randf_range(0.74, 1.12) * (0.80 if j % 4 == 0 else 1.0))
		for ring in 5:
			for j2 in segs + 1:
				var k: int = j2 % segs
				var a: float = TAU * j2 / segs + t * 0.31
				var p: Vector3
				var out: Vector3 = dir(a)
				match ring:
					0:                         # tucked in underneath
						p = _on_roof(prof, u0 + 0.02, a) - out * 0.22 + Vector3(0, -0.02, 0)
					1:                         # the ragged hem
						p = _on_roof(prof, u0, a) + out * (0.09 + jag[k] * 0.35) + Vector3(0, -0.10 - jag[k] * 0.8, 0)
					2:
						p = _on_roof(prof, lerpf(u0, u1, 0.10), a) + (out * 0.09 + Vector3(0, 0.05, 0))
					3:
						p = _on_roof(prof, lerpf(u0, u1, 0.55), a) + (out + Vector3.UP) * 0.035
					_:
						p = _on_roof(prof, u1, a) + Vector3(0, -0.01, 0)
				v.append(p)
				uv.append(Vector2(float(j2) / segs, ring / 4.0))
				uv2.append(MeshKit._code(MeshKit.ROUND, t, girth, slope * 1.1) + MeshKit._in(0.05 + 0.9 * lerpf(u0, u1, [0.0, -0.1, 0.1, 0.55, 1.0][ring]), float(j2) / segs))
				tan.append_array([-out.x * 0.7, 0.7, -out.z * 0.7, 1.0])
				var shade: float = [0.42, 0.72, 1.0, 1.04, 0.86][ring] * tone[k]
				c.append(Color(base.r * shade, base.g * shade, base.b * shade).srgb_to_linear())
		for ring2 in 4:
			for j3 in segs:
				var a0: int = from + ring2 * (segs + 1) + j3
				idx.append_array(PackedInt32Array([a0, a0 + segs + 1, a0 + 1, a0 + 1, a0 + segs + 1, a0 + segs + 2]))
	return MeshKit.build(v, uv, idx, c, uv2, tan)


## Shingles or slates, one by one. `paint`: Callable(row, n, rng) -> Color. `round_`: fish-scale ends.
static func shingles(prof: Array, rows: int, wide: float, paint: Callable, seed_: int, round_: bool, sides: int = 0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var f := Faces.new()
	for row in rows:
		var u0: float = float(row) / rows
		var u1: float = minf(1.0, float(row + 1.55) / rows)
		var r: float = Vector2(_on_roof(prof, u0, 0.0).x, _on_roof(prof, u0, 0.0).z).length()
		var count: int = maxi(7, int(round(TAU * r / wide)))
		if sides > 0:
			count = maxi(1, int(round(float(count) / sides))) * sides
		for n in count:
			var a0: float = TAU * (n + (0.5 if row % 2 == 1 and sides == 0 else 0.0)) / count
			var a1: float = a0 + TAU / count
			var mid: float = (a0 + a1) * 0.5
			var gap: float = (a1 - a0) * 0.035
			var col: Color = paint.call(row, n, rng)
			var slip: float = rng.randf_range(-0.10, 0.10) / rows
			var lift: float = rng.randf_range(0.0, 0.028)
			var inset := 0.0001                      # (keeps a slate off the next face of an eight-sided roof)
			var tl: Vector3 = _on_roof(prof, u1, a0 + gap + inset, sides)
			var tr: Vector3 = _on_roof(prof, u1, a1 - gap - inset, sides)
			var bl: Vector3 = _on_roof(prof, maxf(0.0, u0 + slip), a0 + gap + inset, sides)
			var br: Vector3 = _on_roof(prof, maxf(0.0, u0 + slip), a1 - gap - inset, sides)
			var out: Vector3 = (tl - bl).cross(br - bl).normalized()
			if out.dot(dir(mid) + Vector3.UP) < 0.0:
				out = -out
			var up: Vector3 = ((tl + tr) - (bl + br)).normalized()
			var over: Vector3 = out * (0.075 + lift)
			var down: Vector3 = -up * 0.07
			var top: Array = [tl + out * 0.012, tr + out * 0.012]
			var rim: Array = [br + over + up * (0.10 if round_ else 0.0), bl + over + up * (0.10 if round_ else 0.0)]
			if round_:
				rim = [rim[0], br.lerp(bl, 0.22) + over + down, br.lerp(bl, 0.5) + over + down * 1.7, br.lerp(bl, 0.78) + over + down, rim[1]]
			else:
				rim = [rim[0] + down, rim[1] + down]
			f.poly(top + rim, out, col)
			for q in rim.size() - 1:
				f.poly([rim[q], rim[q + 1], (rim[q + 1] as Vector3) - out * 0.07, (rim[q] as Vector3) - out * 0.07], -up, col.darkened(0.45))
			f.poly([tl + out * 0.012, rim[rim.size() - 1], (rim[rim.size() - 1] as Vector3) - out * 0.06, tl - out * 0.02], bl - br, col.darkened(0.30))
			f.poly([tr + out * 0.012, rim[0], (rim[0] as Vector3) - out * 0.06, tr - out * 0.02], br - bl, col.darkened(0.30))
	return f.mesh()


## The dark underside of the eaves and whatever the shingles do not cover.
static func _under(hut: Node3D, prof: Array, sides: int, m: Material) -> void:
	var list: Array = []
	for e: Array in prof:
		list.append([float(e[0]) - 0.03, float(e[1]) - 0.03, float(e[1]) - 0.03])
	WorldProps.part(hut, MeshKit.column(list, sides if sides > 0 else 24), m, Vector3.ZERO)


static func _rod(hut: Node3D, a: Vector3, b: Vector3, r: float, m: Material, r2: float = -1.0) -> MeshInstance3D:
	return WorldProps.part(hut, MeshKit.tube(PackedVector3Array([a, b]), [r, r2 if r2 >= 0.0 else r], 7), m)


static func _box(hut: Node3D, size: Vector3, pos: Vector3, m: Material, rot: Vector3 = Vector3.ZERO, rough: float = 0.012) -> MeshInstance3D:
	return WorldProps.part(hut, MeshKit.round_box(size, minf(0.05, minf(size.x, minf(size.y, size.z)) * 0.3), rough, int(size.x * 31.0 + pos.x * 7.0 + pos.z * 3.0)), m, pos, Vector3.ONE, rot)


static func _wall(hut: Node3D, m: Material) -> void:
	WorldProps.part(hut, MeshKit.column([[0.0, 2.75, 2.75], [0.25, 2.9, 2.9], [1.6, 2.95, 2.95], [2.96, 2.75, 2.75]], 28), m)


## Timber posts round the wall, clear of the door and the windows.
const POSTS: Array[float] = [0.46, -0.46, 1.72, -1.72, 2.12, -2.36, 3.12]
static func _posts(hut: Node3D, m: Material, r: float = 0.13) -> void:
	for a: float in POSTS:
		WorldProps.part(hut, MeshKit.tube(PackedVector3Array([at(a, 2.95), at(a, 3.0, 1.4), at(a, 2.84, 3.01)]), [r * 1.15, r, r * 0.9], 7), m)


## A door of upright planks with a round head, strap hinges and a stone step.
static func _door(hut: Node3D, col: String, frame: Material) -> void:
	var m: ShaderMaterial = mat(col)
	for k in 5:
		var x: float = -0.40 + k * 0.20
		var top: float = 1.93 + 0.24 * cos(x * 2.6)
		_box(hut, Vector3(0.192, top, 0.10), Vector3(x, top * 0.5 + 0.06, 2.96 + 0.01 * (k % 2)), m)
	for y: float in [0.50, 1.68]:
		_box(hut, Vector3(0.72, 0.075, 0.03), Vector3(-0.10, y, 3.025), WorldProps.mat("iron"))
	for sx: float in [-1.0, 1.0]:
		_box(hut, Vector3(0.17, 2.04, 0.26), Vector3(sx * 0.60, 1.02, 2.95), frame)
	var arch := PackedVector3Array()
	for k2 in 9:
		var a: float = PI * k2 / 8.0
		arch.append(Vector3(cos(a) * 0.60, 1.98 + sin(a) * 0.34, 2.97))
	WorldProps.part(hut, MeshKit.tube(arch, [0.10, 0.10, 0.10, 0.10, 0.10, 0.10, 0.10, 0.10, 0.10], 8), frame)
	WorldProps.part(hut, WorldProps.ball(), WorldProps.mat("gold"), Vector3(0.36, 1.10, 3.05), Vector3.ONE * 0.05)
	_box(hut, Vector3(1.55, 0.14, 0.72), Vector3(0, 0.07, 3.32), mat("field_stone"), Vector3.ZERO, 0.05)
	_box(hut, Vector3(1.15, 0.10, 0.42), Vector3(0.04, 0.05, 3.84), mat("field_stone"), Vector3(0, 0.05, 0), 0.05)


## A round window: glass, frame, a cross of glazing bar, a sill. shutters: "" or a colour.
static func _window(hut: Node3D, a: float, frame: Material, shutters: String = "", flowers: bool = false) -> void:
	var h := Node3D.new()
	h.position = at(a, 2.93, 1.62)
	h.rotation.y = a
	h.scale = Vector3(1.1, 1.1, 1.0)
	hut.add_child(h)
	var glass := WorldProps.mat("glass")
	WorldProps.part(h, WorldProps.ball(), glass, Vector3.ZERO, Vector3(0.35, 0.35, 0.09))
	WorldProps.part(h, MeshKit.ring(0.37, 0.37, Vector2(0.055, 0.05), 20), frame, Vector3(0, 0, 0.06), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	_box(h, Vector3(0.72, 0.045, 0.05), Vector3(0, 0, 0.095), frame)
	_box(h, Vector3(0.045, 0.72, 0.05), Vector3(0, 0, 0.095), frame)
	_box(h, Vector3(0.95, 0.08, 0.24), Vector3(0, -0.45, 0.12), frame)
	if shutters != "":
		for sx: float in [-1.0, 1.0]:
			var s := Node3D.new()
			s.position = Vector3(sx * 0.42, 0, 0.03)
			s.rotation.y = -sx * 0.32 + (0.0 if sx > 0.0 else 0.0)
			h.add_child(s)
			for k in 3:
				_box(s, Vector3(0.115, 0.74 - 0.09 * k, 0.05), Vector3(sx * (0.07 + k * 0.118), 0, 0.02), mat(shutters))
			for y: float in [-0.2, 0.2]:
				_box(s, Vector3(0.34, 0.05, 0.03), Vector3(sx * 0.19, y, 0.055), mat(shutters))
	if flowers:
		_box(h, Vector3(0.86, 0.18, 0.24), Vector3(0, -0.36, 0.26), WorldProps.mat("wood"))
		for k2 in 7:
			var x: float = -0.36 + k2 * 0.12
			WorldProps.part(h, WorldProps.mesh("home_tuft", func() -> Mesh: return MeshKit.blob(93, 0.30, 1.9, 0.5)), mat("4c7f2e"), Vector3(x, -0.24, 0.26 + 0.03 * sin(k2 * 2.0)), Vector3(0.09, 0.09, 0.09))
			WorldProps.part(h, WorldProps.mesh("home_bloom", _bloom), mat(["e2452a", "f6b62e", "f0803a"][k2 % 3]), Vector3(x, -0.15 + 0.03 * sin(k2 * 2.6), 0.32 + 0.03 * cos(k2 * 3.0)), Vector3.ONE * 0.075, Vector3(0.7, k2, 0))


static func _bloom() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var a: float = TAU * k / 7.0
		MeshKit.add(st, MeshKit.tube(PackedVector3Array([Vector3.ZERO, dir(a) * 0.55 + Vector3(0, 0.12, 0), dir(a) * 1.0]), [Vector2(0.10, 0.05), Vector2(0.27, 0.07), Vector2(0.05, 0.03)], 6, dir(a + PI * 0.5)))
	return st.commit()


## A stone chimney stack with a cap of slabs and a pot.
static func _chimney(hut: Node3D, c: Vector3, size: Vector3, m: Material, pot: String = "a4583a") -> Vector3:
	_box(hut, size, c, m, Vector3.ZERO, 0.03)
	var top: float = c.y + size.y * 0.5
	_box(hut, Vector3(size.x + 0.18, 0.13, size.z + 0.18), Vector3(c.x, top + 0.02, c.z), m, Vector3(0, 0.03, 0), 0.02)
	WorldProps.part(hut, MeshKit.column([[0.0, 0.17, 0.17], [0.28, 0.13, 0.13], [0.34, 0.16, 0.16]], 12), mat(pot), Vector3(c.x, top + 0.06, c.z))
	return Vector3(c.x, top + 0.42, c.z)


static func _smoke(hut: Node3D, p: Vector3, big: float = 1.0) -> void:
	PyreKit.smoke(hut, p, 1.1 * big, Color(0.80, 0.78, 0.78, 0.30), 0.9, 8, 5.0)


## Tongues of fire, the same ones a campfire has.
static func _fire(parent: Node3D, p: Vector3, s: float, light: float = 1.6) -> void:
	WorldProps.part(parent, WorldProps.mesh("fire_coals", func() -> Mesh: return MeshKit.blob(12, 0.35, 2.4, 0.5)), WorldProps._fire_mat("coals"), p, Vector3(0.36, 0.12, 0.30) * s)
	for k in 6:
		var a: float = k * 2.4
		var tall: float = [0.72, 0.50, 0.60, 0.38, 0.44, 0.32][k] * s
		var o: Vector3 = dir(a) * (0.0 if k == 0 else 0.07 + 0.03 * k) * s
		var f := WorldProps.part(parent, MeshKit.tube(MeshKit.bezier(o, o * 1.3 + Vector3(0, tall * 0.35, 0), o * 0.6 + Vector3(0, tall * 0.7, 0), o * 0.8 + Vector3(0, tall, 0), 7), MeshKit.taper(8, Vector2(0.05, 0.05) * s, Vector2(0.12, 0.12) * s, 0.3), 7), WorldProps._fire_mat("flame"), p)
		f.set_meta("nobake", true)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.set_instance_shader_parameter("fire_phase", k * 1.9 + p.x)
	if light > 0.0:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.58, 0.24)
		l.light_energy = light
		l.omni_range = 6.0
		l.position = p + Vector3(0, 0.5, 0)
		parent.add_child(l)


# ---------------------------------------------------------------- the six of them

static func build(v: Village, i: int, hut: StaticBody3D) -> void:
	match i:
		0:
			_ember(v, hut)
		1:
			_maren(v, hut)
		2:
			_children(v, hut)
		3:
			_smithy(v, hut)
		4:
			_birds(v, hut)
		5:
			_tolle(v, hut)


## Something of its own standing in a hut's yard, on the ground. (lx, lz) in the hut's frame, unscaled metres.
static func yard(v: Village, i: int, lx: float, lz: float, yaw: float = 0.0) -> StaticBody3D:
	var h: Array = Village.HUTS[i]
	var p: Vector3 = Vector3(h[0], 0, h[1]) + Vector3(lx, 0, lz).rotated(Vector3.UP, h[2])
	return WorldProps.body(v, WorldProps.gnd(v, p.x, p.z), float(h[2]) + yaw)


## The same, for something the sword breaks (Breakable).
static func yard_breakable(v: Village, i: int, lx: float, lz: float, yaw: float, kind: String, extent: Vector3) -> Breakable:
	var h: Array = Village.HUTS[i]
	var p: Vector3 = Vector3(h[0], 0, h[1]) + Vector3(lx, 0, lz).rotated(Vector3.UP, h[2])
	return Breakable.stand(v, WorldProps.gnd(v, p.x, p.z), float(h[2]) + yaw, kind, extent)


# ---- 0: Ember

static func _ember(v: Village, hut: StaticBody3D) -> void:
	var frame: ShaderMaterial = WorldProps.mat("dark_wood")
	_wall(hut, mat("wall_home"))
	WorldProps.part(hut, MeshKit.column([[0.0, 2.84, 2.84], [0.22, 2.97, 2.97], [0.42, 2.99, 2.99], [0.44, 2.90, 2.90]], 28), mat("b4472a"))
	_posts(hut, frame)
	WorldProps.part(hut, thatch(ROOFS[0], 6, Color(0.80, 0.24, 0.10), Color(0.99, 0.66, 0.20), 5, 1.2), mat("straw"))
	_door(hut, "b8321c", frame)
	# a sunstone chip set in the door, because she could
	WorldProps.part(hut, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(1.3, 0.55, 0.08), "outline": 0.005}), Vector3(0, 1.72, 3.05), Vector3(0.14, 0.14, 0.06))
	for a: float in [1.15, -1.15, 2.6]:
		_window(hut, a, frame, "d0602a", a != 2.6)
	# the porch: a little gable of the same red thatch on two crooked posts
	for sx: float in [-1.0, 1.0]:
		WorldProps.part(hut, MeshKit.tube(PackedVector3Array([Vector3(sx * 1.06, 0, 4.16), Vector3(sx * 1.0, 1.3, 4.2), Vector3(sx * 1.05, 2.60, 4.12)]), [0.085, 0.07, 0.065], 7), frame)
		_rod(hut, Vector3(sx * 1.05, 2.56, 4.14), Vector3(sx * 1.02, 2.76, 2.9), 0.06, frame)
	var gable: Array = []
	for k in 4:
		gable.append(Color(0.80, 0.24, 0.10).lerp(Color(0.97, 0.58, 0.18), k / 3.0))
	var f := Faces.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for side: float in [-1.0, 1.0]:
		var out := Vector3(side * 0.62, 0.78, 0)
		for row in 4:
			var y0: float = 2.50 + row * 0.24
			var x0: float = 1.42 - row * 0.345
			for n in 14:
				var z0: float = 2.75 + n * 0.125
				var j: float = rng.randf_range(-0.05, 0.06)
				var col: Color = (gable[row] as Color) * rng.randf_range(0.80, 1.12)
				var lo := Vector3(side * (x0 + 0.07 + j), y0 - 0.10 - j, z0)
				var hi := Vector3(side * maxf(0.0, x0 - 0.45), y0 + 0.36, z0)
				var step := Vector3(0, 0, 0.13)
				f.poly([lo, lo + step, hi + step, hi], out, col)
				f.poly([lo, lo + step, lo + step - out * 0.09, lo - out * 0.09], Vector3(side, -0.4, 0), col.darkened(0.45))
				if n == 13:
					f.poly([lo + step, hi + step, hi + step - out * 0.10, lo + step - out * 0.10], Vector3.BACK, col.darkened(0.2))
	WorldProps.part(hut, f.mesh(), mat("straw"))
	_rod(hut, Vector3(0, 3.60, 2.55), Vector3(0, 3.62, 4.62), 0.075, frame)
	for sx2: float in [-1.0, 1.0]:
		_rod(hut, Vector3(sx2 * 1.42, 2.46, 4.42), Vector3(sx2 * -0.12, 3.68, 4.46), 0.05, frame)
	# chimney, and the weather-phoenix on it
	var c: Array = CHIMNEYS[0]
	var top: Vector3 = _chimney(hut, c[0], c[1], mat("field_stone"))
	_smoke(hut, top)
	_rod(hut, top + Vector3(0.26, -0.5, 0.26), top + Vector3(0.26, 0.95, 0.26), 0.022, WorldProps.mat("iron"))
	var vane := WorldSway.new()
	vane.position = top + Vector3(0.26, 0.95, 0.26)
	vane.axis = Vector3.UP
	vane.amount = 0.55
	vane.rate = 0.5
	hut.add_child(vane)
	_vane_bird(vane)
	# sunflowers up the wall that gets the light, and a watering can
	for k2 in 6:
		var a2: float = 1.72 + k2 * 0.19
		_sunflower(hut, at(a2, 3.95 + 0.14 * sin(k2 * 2.3)), 1.35 + 0.34 * absf(sin(k2 * 1.7)), a2, k2)
	var bed := PackedVector3Array()
	for k3 in 9:
		bed.append(at(1.58 + k3 * 0.15, 4.22, 0.05))
	WorldProps.part(hut, MeshKit.tube(bed, [0.10, 0.12, 0.10, 0.13, 0.11, 0.12, 0.10, 0.12, 0.10], 7), mat("field_stone"))
	# Flick's own front door, which he has never once used
	var fl := yard(v, 0, -4.4, 2.6, 0.25)
	_rod(fl, Vector3(0, -0.2, 0), Vector3(0.02, 1.32, 0), 0.055, frame)
	_box(fl, Vector3(0.42, 0.40, 0.38), Vector3(0, 1.50, 0), mat("b8321c"))
	for sx3: float in [-1.0, 1.0]:
		_box(fl, Vector3(0.36, 0.05, 0.52), Vector3(sx3 * 0.13, 1.79, 0), mat("e79a34"), Vector3(0, 0, -sx3 * 0.72))
	WorldProps.part(fl, WorldProps.ball(), mat("soot"), Vector3(0, 1.53, 0.17), Vector3(0.085, 0.085, 0.04))
	_rod(fl, Vector3(0, 1.38, 0.18), Vector3(0, 1.38, 0.36), 0.016, frame)
	WorldProps.cyl(fl, 0.12, 1.7)


static func _vane_bird(n: Node3D) -> void:
	var g := WorldProps.mat("gold")
	WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(-0.30, 0.02, 0), Vector3(-0.10, 0.02, 0), Vector3(0.12, 0.12, 0), Vector3(0.24, 0.30, 0), Vector3(0.36, 0.30, 0)]), [Vector2(0.03, 0.012), Vector2(0.11, 0.03), Vector2(0.10, 0.03), Vector2(0.055, 0.025), Vector2(0.004, 0.004)], 8, Vector3.UP), g)
	for k in 4:
		var tip := Vector3(-0.62 - 0.05 * (k % 2), 0.22 - k * 0.13, 0)
		WorldProps.part(n, MeshKit.tube(MeshKit.bezier(Vector3(-0.22, 0.02, 0), Vector3(-0.36, 0.08 - k * 0.02, 0), tip * 0.8, tip, 6), MeshKit.taper(7, Vector2(0.02, 0.008), Vector2(0.045, 0.012), 0.5), 6, Vector3.UP), g)
	for k2 in 4:
		WorldProps.part(n, MeshKit.tube(MeshKit.bezier(Vector3(0.05, 0.10, 0), Vector3(0.0, 0.26, 0), Vector3(-0.08 - k2 * 0.07, 0.36, 0), Vector3(-0.16 - k2 * 0.12, 0.52 - k2 * 0.09, 0), 6), MeshKit.taper(7, Vector2(0.02, 0.008), Vector2(0.05, 0.012), 0.5), 6, Vector3.RIGHT), g)


static func _sunflower(hut: Node3D, p: Vector3, tall: float, a: float, n: int) -> void:
	var green: ShaderMaterial = mat("4c7f2e")
	var top: Vector3 = p + Vector3(0, tall, 0) + dir(a) * 0.12
	WorldProps.part(hut, MeshKit.tube(PackedVector3Array([p, p + Vector3(0.03, tall * 0.5, 0), top]), [0.03, 0.025, 0.02], 6), green)
	for k in 3:
		var side: float = 1.0 if k % 2 == 0 else -1.0
		var q: Vector3 = p.lerp(top, 0.3 + k * 0.2)
		var l: Vector3 = dir(a + side * 1.3)
		WorldProps.part(hut, MeshKit.tube(PackedVector3Array([q, q + l * 0.14 + Vector3(0, 0.07, 0), q + l * 0.30 - Vector3(0, 0.02, 0)]), [Vector2(0.02, 0.008), Vector2(0.085, 0.01), Vector2(0.008, 0.004)], 6, dir(a)), green)
	var face := Vector3(PI * 0.5 - 0.25, a, 0)
	WorldProps.part(hut, WorldProps.mesh("home_bloom", _bloom), mat("f8b71e"), top, Vector3.ONE * 0.25, face)
	WorldProps.part(hut, WorldProps.mesh("home_bloom", _bloom), mat("ee9418"), top + dir(a) * 0.018, Vector3.ONE * 0.20, face + Vector3(0, 0, 0.4 + n))
	WorldProps.part(hut, WorldProps.ball(), mat("5a3216"), top + dir(a) * 0.03, Vector3(0.105, 0.105, 0.05), Vector3(-0.25, a, 0))


# ---- 1: Maren and Bram

static func _maren(v: Village, hut: StaticBody3D) -> void:
	var frame: ShaderMaterial = mat("4f7a45")
	_wall(hut, mat("wall_maren"))
	WorldProps.part(hut, MeshKit.column([[0.0, 2.90, 2.90], [0.62, 3.04, 3.04], [0.70, 2.92, 2.92]], 28), mat("field_stone"))
	_posts(hut, WorldProps.mat("wood"))
	WorldProps.part(hut, thatch(ROOFS[1], 5, Color(0.95, 0.74, 0.32), Color(1.0, 0.90, 0.58), 11, 0.8), mat("straw"))
	# scored across the top like one of Bram's loaves
	for k in 3:
		var a0: float = 0.9
		var side: Vector3 = dir(a0 + PI * 0.5) * (k - 1) * 0.95
		var cut := PackedVector3Array()
		for j in 9:
			var q: Vector3 = side + dir(a0) * (j - 4) * 0.30
			var r: float = Vector2(q.x, q.z).length()
			cut.append(Vector3(q.x, _dome_y(1, r) + 0.11, q.z))
		WorldProps.part(hut, MeshKit.tube(cut, MeshKit.taper(9, Vector2(0.03, 0.03), Vector2(0.10, 0.06), 0.5), 7), mat("fbe3ae"))
	_door(hut, "5b8a4c", frame)
	for a: float in [1.15, -1.15, 2.6]:
		_window(hut, a, frame, "5b8a4c", a == 1.15)
	var c: Array = CHIMNEYS[1]
	_smoke(hut, _chimney(hut, c[0], c[1], mat("field_stone")), 1.2)
	# herbs and onions drying under the eaves
	for k2 in 16:
		var a2: float = 0.42 + k2 * 0.36
		if absf(wrapf(a2, -PI, PI)) < 0.3:
			continue
		var p: Vector3 = at(a2, 3.42, 2.62)
		_rod(hut, p + Vector3(0, 0.12, 0), p - Vector3(0, 0.10, 0), 0.012, WorldProps.mat("rope"))
		if k2 % 3 == 2:
			for j2 in 5:
				WorldProps.part(hut, WorldProps.ball(), mat("c9803a"), p + Vector3(0.05 * sin(j2 * 2.4), -0.12 - j2 * 0.075, 0.05 * cos(j2 * 2.4)), Vector3(0.06, 0.055, 0.06))
		else:
			WorldProps.part(hut, WorldProps.mesh("home_herb", _herb), mat(["5f8f3a", "8a6aa0"][k2 % 2]), p, Vector3.ONE, Vector3(0, k2, 0))
	_oven(v)
	# by the door: a churn, sacks, a crock
	var by := yard_breakable(v, 1, -1.55, 4.05, 0.0, "bucket", Vector3(0.48, 0.75, 0.48))
	WorldProps.part(by, MeshKit.column([[0.0, 0.20, 0.20], [0.06, 0.23, 0.23], [0.55, 0.17, 0.17], [0.68, 0.19, 0.19], [0.72, 0.12, 0.12]], 14), WorldProps.mat("pale_wood"))
	for y: float in [0.14, 0.44]:
		WorldProps.part(by, MeshKit.ring(0.215 - y * 0.04, 0.215 - y * 0.04, Vector2(0.018, 0.028), 16), WorldProps.mat("iron"), Vector3(0, y, 0))
	_rod(by, Vector3(0, 0.6, 0), Vector3(0.03, 1.15, 0), 0.025, WorldProps.mat("wood"))
	WorldProps.cyl(by, 0.24, 0.75)
	for k3 in 2:
		var sack := yard_breakable(v, 1, -1.55 - 0.55 - k3 * 0.42, 4.05 - 0.30 + k3 * 0.02, k3 * 1.1, "sack", Vector3(0.5, 0.58, 0.45))
		WorldProps.part(sack, MeshKit.column([[0.0, 0.20, 0.17], [0.08, 0.27, 0.22], [0.36, 0.24, 0.20], [0.50, 0.09, 0.08], [0.58, 0.14, 0.10]], 12), mat("e2d2a8"), Vector3.ZERO, Vector3.ONE, Vector3(0, 0, 0.05 - k3 * 0.12))
		WorldProps.collider(sack, Vector3(0.45, 0.5, 0.45), Vector3(0, 0.25, 0))


## A bunch of stalks hung by its feet.
static func _herb() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 11:
		var a: float = k * 2.4
		var o: Vector3 = dir(a) * (0.02 + 0.012 * k)
		var far: float = 0.40 + 0.09 * sin(k * 2.7)
		MeshKit.add(st, MeshKit.tube(PackedVector3Array([Vector3(0, 0.05, 0) + o * 0.5, Vector3(0, -0.10, 0) + o * 0.3, o * 0.8 - Vector3(0, far * 0.55, 0), o * 1.2 - Vector3(0, far * 0.82, 0), o * 1.1 - Vector3(0, far, 0)]), [0.010, 0.008, 0.012, 0.030, 0.006], 5))
	return st.commit()


static func _dome_y(i: int, r: float) -> float:
	var p: Array = ROOFS[i]
	for k in p.size() - 1:
		if r <= float(p[k][1]) and r >= float(p[k + 1][1]):
			return lerpf(p[k][0], p[k + 1][0], (float(p[k][1]) - r) / (float(p[k][1]) - float(p[k + 1][1])))
	return crown(i)


## Bram's oven: a clay dome on a stone bench, its own little chimney, a fire in its mouth, and the morning's bread.
static func _oven(v: Village) -> void:
	var o := yard(v, 1, 4.75, 1.75, 1.05)
	o.name = "Oven"
	WorldProps.part(o, MeshKit.column([[-0.2, 1.22, 1.12], [0.62, 1.16, 1.06], [0.70, 1.22, 1.12], [0.78, 1.18, 1.08]], 20), mat("field_stone"))
	WorldProps.part(o, MeshKit.column([[0.74, 1.02, 0.94], [1.0, 1.05, 0.97], [1.35, 0.90, 0.83], [1.62, 0.60, 0.56], [1.76, 0.26, 0.26], [1.79, 0.05, 0.05]], 22), mat("clay"))
	WorldProps.part(o, MeshKit.column([[1.5, 0.22, 0.22], [2.55, 0.16, 0.16], [2.62, 0.21, 0.21], [2.74, 0.20, 0.20]], 12), mat("clay"), Vector3(0, 0, -0.45))
	var mouth := PackedVector3Array()
	for k in 9:
		var a: float = PI * k / 8.0
		mouth.append(Vector3(cos(a) * 0.42, 0.80 + sin(a) * 0.46, 0.92 - sin(a) * 0.10))
	WorldProps.part(o, MeshKit.tube(mouth, [0.09, 0.09, 0.09, 0.10, 0.11, 0.10, 0.09, 0.09, 0.09], 8), mat("field_stone"))
	WorldProps.part(o, WorldProps.ball(), mat("soot"), Vector3(0, 0.84, 0.76), Vector3(0.40, 0.40, 0.18))
	_fire(o, Vector3(0, 0.84, 0.90), 0.52, 0.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.58, 0.24)
	glow.light_energy = 0.9
	glow.omni_range = 4.0
	glow.position = Vector3(0, 1.0, 1.7)
	o.add_child(glow)
	_smoke(o, Vector3(0, 2.8, -0.45), 0.8)
	# the peel leaned on it, and a board of loaves
	_rod(o, Vector3(1.28, 0.0, 0.30), Vector3(0.98, 1.72, 0.10), 0.026, WorldProps.mat("pale_wood"))
	_box(o, Vector3(0.34, 0.46, 0.035), Vector3(0.95, 1.88, 0.08), WorldProps.mat("pale_wood"), Vector3(0.10, 0, 0.17))
	_box(o, Vector3(1.5, 0.08, 0.55), Vector3(-1.98, 0.80, 0.15), WorldProps.mat("pale_wood"))
	for sx: float in [-2.6, -1.36]:
		for sz: float in [-0.05, 0.35]:
			_rod(o, Vector3(sx, -0.1, sz), Vector3(sx, 0.78, sz), 0.04, WorldProps.mat("wood"))
	for k2 in 5:
		WorldProps.part(o, WorldProps.mesh("home_loaf", func() -> Mesh: return MeshKit.blob(17, 0.06, 1.5, 0.5)), mat("cf8a3c"), Vector3(-2.52 + k2 * 0.27, 0.90, 0.15 + 0.08 * sin(k2 * 2.0)), Vector3(0.13, 0.11, 0.20), Vector3(0, 0.2 * sin(k2 * 3.0), 0))
	WorldProps.cyl(o, 1.12, 1.6)
	WorldProps.collider(o, Vector3(1.5, 0.95, 0.55), Vector3(-1.98, 0.47, 0.15))


# ---- 2: Hesta, Pip and Wren

static func _children(v: Village, hut: StaticBody3D) -> void:
	var frame: ShaderMaterial = mat("f1e6c8")
	_wall(hut, mat("wall_pip"))
	_posts(hut, WorldProps.mat("pale_wood"))
	var teal := Color(0.16, 0.50, 0.54)
	var paint := func(row: int, n: int, rng: RandomNumberGenerator) -> Color:
		if rng.randf() < 0.17:          # the ones they were allowed to do themselves
			return [Color(0.92, 0.36, 0.22), Color(0.97, 0.76, 0.26), Color(0.94, 0.90, 0.78), Color(0.56, 0.36, 0.62)][rng.randi() % 4]
		return teal.lerp(Color(0.30, 0.66, 0.62), rng.randf() * 0.7).darkened(0.10 * (row % 2) + 0.05 * (n % 3))
	_under(hut, ROOFS[2], 0, mat("1c4a50"))
	WorldProps.part(hut, shingles(ROOFS[2], 13, 0.44, paint, 21, true), mat("shingle"))
	# the top has gone over to one side, like a hat somebody sat on
	var tip := MeshKit.bezier(Vector3(0, 6.56, 0), Vector3(0.0, 7.36, 0), Vector3(0.35, 7.96, 0.1), Vector3(1.05, 7.81, 0.25), 9)
	WorldProps.part(hut, MeshKit.tube(tip, [0.40, 0.37, 0.34, 0.30, 0.26, 0.22, 0.17, 0.12, 0.08, 0.03], 12), mat("2a8086"))
	for k in 3:
		WorldProps.part(hut, MeshKit.ring(0.40 - 0.075 * k, 0.40 - 0.075 * k, Vector2(0.045, 0.05), 16), mat(["f2b632", "e2553a", "f1e6c8"][k]), tip[k * 2], Vector3.ONE, Vector3(0, 0, -0.10 * k * k))
	var star := WorldSway.new()
	star.position = tip[9] + Vector3(0, -0.02, 0)
	star.amount = 0.25
	star.rate = 1.7
	hut.add_child(star)
	_rod(star, Vector3.ZERO, Vector3(0, -0.24, 0), 0.010, WorldProps.mat("rope"))
	WorldProps.part(star, _star_mesh(0.24, 0.05), Mats.toon(Color(1.0, 0.80, 0.26), {"emission": Color(0.5, 0.32, 0.04), "outline": 0.01}), Vector3(0, -0.44, 0))
	_door(hut, "e08a2c", frame)
	for a: float in [1.15, -1.15, 2.6]:
		_window(hut, a, frame, "e2553a", a == -1.15)
	# painted on the wall, as high as they could reach: a sun, a bird, and hands
	var orange: ShaderMaterial = mat("ec7a2e")
	var sun: Vector3 = at(0.80, 2.97, 1.12)
	WorldProps.part(hut, WorldProps.ball(), orange, sun, Vector3(0.17, 0.17, 0.02), Vector3(0, 0.80, 0))
	for k2 in 9:
		var t: float = TAU * k2 / 9.0
		var ray: Vector3 = Basis(Vector3.UP, 0.80) * Vector3(cos(t), sin(t), 0)
		_rod(hut, sun + ray * 0.22, sun + ray * (0.34 + 0.05 * (k2 % 2)), 0.018, orange)
	for k3 in 6:
		var a3: float = -0.57 - k3 * 0.075
		var hand: Vector3 = at(a3, 2.975, 0.72 + 0.16 * absf(sin(k3 * 1.9)))
		var hm: ShaderMaterial = mat(["d8482e", "2f5f9e", "f2b632"][k3 % 3])
		WorldProps.part(hut, WorldProps.ball(), hm, hand, Vector3(0.055, 0.06, 0.012), Vector3(0, a3, 0))
		for f in 5:
			var fa: float = -0.9 + f * 0.45
			var fd: Vector3 = Basis(Vector3.UP, a3) * Vector3(sin(fa), cos(fa), 0)
			_rod(hut, hand + fd * 0.05, hand + fd * 0.115, 0.013, hm)
	# last year's kite, still up there
	var kite := Node3D.new()
	kite.position = _on_roof(ROOFS[2], 0.42, -0.55) + (dir(-0.55) + Vector3.UP) * 0.13
	kite.rotation = Vector3(-0.78, -0.55, 0.5)
	hut.add_child(kite)
	CanyonKit.hang(kite, CanyonKit.kite_mesh(0.95, 1), "cloth_still")
	CanyonKit.kite_frame(kite, 0.95)
	_toys(v)


static func _star_mesh(r: float, thick: float) -> ArrayMesh:
	var f := Faces.new()
	for side: float in [-1.0, 1.0]:
		for k in 10:
			var a0: float = TAU * k / 10.0
			var a1: float = TAU * (k + 1) / 10.0
			var r0: float = r if k % 2 == 0 else r * 0.46
			var r1: float = r if k % 2 == 1 else r * 0.46
			f.poly([Vector3(0, 0, side * thick), Vector3(sin(a0) * r0, cos(a0) * r0, 0), Vector3(sin(a1) * r1, cos(a1) * r1, 0)], Vector3(0, 0, side), Color.WHITE)
	return f.mesh()


static func _toys(v: Village) -> void:
	var wood: ShaderMaterial = WorldProps.mat("wood")
	# the swing, on the side away from where they run about
	var sw := yard(v, 2, 1.6, -6.7, 0.4)
	for sx: float in [-1.25, 1.25]:
		for sz: float in [-0.75, 0.75]:
			_rod(sw, Vector3(sx * 1.08, -0.7, sz), Vector3(sx, 2.75, 0), 0.075, wood, 0.06)
			WorldProps.cyl(sw, 0.10, 0.9, Vector3(sx * 1.06, 0, sz * 0.86))
	_rod(sw, Vector3(-1.45, 2.74, 0), Vector3(1.45, 2.78, 0), 0.085, wood)
	var seat := WorldSway.new()
	seat.position = Vector3(0, 2.72, 0)
	seat.axis = Vector3.RIGHT
	seat.amount = 0.13
	seat.rate = 1.3
	sw.add_child(seat)
	for sx2: float in [-0.34, 0.34]:
		_rod(seat, Vector3(sx2, 0, 0), Vector3(sx2, -2.12, 0), 0.016, WorldProps.mat("rope"))
	_box(seat, Vector3(0.86, 0.06, 0.28), Vector3(0, -2.14, 0), mat("d8482e"))
	# a phoenix on wheels, by the door
	var bird := yard(v, 2, -1.55, 4.3, 0.7)
	_box(bird, Vector3(0.34, 0.06, 0.62), Vector3(0, 0.16, 0), WorldProps.mat("pale_wood"))
	for sx3: float in [-0.20, 0.20]:
		for sz2: float in [-0.20, 0.20]:
			WorldProps.part(bird, WorldProps.mesh("home_wheel", func() -> Mesh: return MeshKit.column([[-0.025, 0.11, 0.11], [0.025, 0.11, 0.11]], 14)), mat("2f5f9e"), Vector3(sx3, 0.11, sz2), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	var red: ShaderMaterial = mat("d8482e")
	WorldProps.part(bird, MeshKit.blob(4, 0.05, 1.0), red, Vector3(0, 0.38, 0), Vector3(0.15, 0.17, 0.23))
	WorldProps.part(bird, WorldProps.ball(), red, Vector3(0, 0.60, 0.17), Vector3(0.105, 0.105, 0.105))
	WorldProps.part(bird, MeshKit.tube(PackedVector3Array([Vector3(0, 0.59, 0.26), Vector3(0, 0.57, 0.37)]), [0.035, 0.004], 7), mat("f2b632"))
	for k in 3:
		WorldProps.part(bird, MeshKit.tube(MeshKit.bezier(Vector3(0, 0.42, -0.18), Vector3((k - 1) * 0.05, 0.50, -0.28), Vector3((k - 1) * 0.10, 0.62, -0.32), Vector3((k - 1) * 0.15, 0.72, -0.30), 6), MeshKit.taper(7, Vector2(0.02, 0.01), Vector2(0.05, 0.015), 0.5), 6), mat("f2b632"))
	_rod(bird, Vector3(0, 0.17, 0.31), Vector3(0.22, 0.03, 0.85), 0.012, WorldProps.mat("rope"))
	# a hoop against the wall, a ball, blocks somebody will tread on
	var bits := yard(v, 2, 1.75, 3.85, 0.2)
	WorldProps.part(bits, MeshKit.ring(0.42, 0.42, Vector2(0.022, 0.026), 24), mat("f2b632"), Vector3(0.45, 0.40, -0.62), Vector3.ONE, Vector3(PI * 0.5 - 0.28, 0.1, 0))
	WorldProps.part(bits, WorldProps.ball(), mat("2f5f9e"), Vector3(-0.05, 0.16, 0.0), Vector3.ONE * 0.16)
	WorldProps.part(bits, MeshKit.ring(0.155, 0.155, Vector2(0.02, 0.05), 18), mat("f1e6c8"), Vector3(-0.05, 0.16, 0.0), Vector3.ONE, Vector3(0.5, 0, 0.4))
	for k2 in 4:
		_box(bits, Vector3(0.17, 0.17, 0.17), Vector3(0.55 + (k2 % 3) * 0.20, 0.085 + (0.17 if k2 == 3 else 0.0), 0.15 + 0.05 * sin(k2 * 4.0)) - Vector3(0.18 if k2 == 3 else 0.0, 0, 0), mat(["d8482e", "2f5f9e", "f2b632", "5b8a4c"][k2]), Vector3(0, k2 * 0.5, 0), 0.0)
	# a line of very small washing, from the eaves to a post
	var h: Array = Village.HUTS[2]
	var a := Vector3(h[0], 0, h[1]) + Vector3(-3.1, 0, 0.9).rotated(Vector3.UP, h[2])
	var b := Vector3(h[0], 0, h[1]) + Vector3(-6.0, 0, 1.7).rotated(Vector3.UP, h[2])
	a = WorldProps.gnd(v, a.x, a.z) + Vector3(0, 2.36, 0)
	b = WorldProps.gnd(v, b.x, b.z)
	var post := WorldProps.body(v, b)
	_rod(post, Vector3(0, -0.2, 0), Vector3(0.03, 2.27, 0), 0.06, wood)
	WorldProps.cyl(post, 0.08, 2.2)
	b += Vector3(0, 2.20, 0)
	var line: PackedVector3Array = MeshKit.bezier(a, a.lerp(b, 0.33) - Vector3(0, 0.16, 0), a.lerp(b, 0.66) - Vector3(0, 0.16, 0), b, 12)
	var fat: Array = []
	for k3 in 13:
		fat.append(0.011)
	WorldProps.part(v, MeshKit.tube(line, fat, 5), WorldProps.mat("rope"))
	var yaw: float = atan2(b.x - a.x, b.z - a.z)
	var small: Array = [["sock", 0.17, 0.24, "f2b632"], ["shirt", 0.42, 0.36, "d8482e"], ["sock", 0.17, 0.24, "f2b632"], ["trousers", 0.30, 0.42, "2f5f9e"], ["shirt", 0.36, 0.32, "f1e6c8"]]
	for k4 in small.size():
		WorldWash.hang(v, line[3 + k4 * 2 - (1 if k4 > 3 else 0)], yaw, small[k4][0], small[k4][1], small[k4][2], Color(str(small[k4][3])), k4)


# ---- 3: Orra's

static func _smithy(v: Village, hut: StaticBody3D) -> void:
	var frame: ShaderMaterial = WorldProps.mat("dark_wood")
	var iron: ShaderMaterial = WorldProps.mat("iron")
	_wall(hut, mat("wall_smithy"))
	for y: float in [0.30, 2.62]:
		WorldProps.part(hut, MeshKit.ring(2.96, 2.96, Vector2(0.03, 0.07), 32), iron, Vector3(0, y, 0))
	var paint := func(row: int, n: int, rng: RandomNumberGenerator) -> Color:
		var c: Color = Color(0.25, 0.29, 0.38).lerp(Color(0.40, 0.44, 0.54), rng.randf())
		return c.darkened(0.08 * (n % 2)) if rng.randf() > 0.07 else Color(0.48, 0.40, 0.40)
	_under(hut, ROOFS[3], 8, mat("20242e"))
	WorldProps.part(hut, shingles(ROOFS[3], 12, 0.52, paint, 33, false, 8), mat("shingle"))
	for k in 8:                                  # lead along the hips, a rim round the flat top
		var a: float = TAU * k / 8.0
		var hip := PackedVector3Array()
		for e: Array in ROOFS[3]:
			hip.append(at(a, float(e[1]) + 0.05, float(e[0]) + 0.06))
		WorldProps.part(hut, MeshKit.tube(hip, [0.07, 0.07, 0.065, 0.06, 0.06], 6), iron)
	WorldProps.part(hut, MeshKit.column([[5.54, 0.80, 0.80], [5.61, 0.86, 0.86], [5.63, 0.80, 0.80]], 8), mat("394150"))
	_door(hut, "3d4a63", frame)
	for a2: float in [1.15, -1.15, 2.6]:
		if a2 != 1.15:                           # (the forge stands against that one)
			_window(hut, a2, iron)
	_shop_sign(v)
	_forge(v)
	_awning(v)


## The sign: a post in the path's elbow with an arm as thick as her leg, and a board that says what this is.
static func _shop_sign(v: Village) -> void:
	var p := yard(v, 3, -2.15, 6.0, 0.35)
	p.name = "ShopSign"
	for k in 5:
		_box(p, Vector3(0.42 - 0.05 * k, 0.17, 0.42 - 0.05 * k), Vector3(0, 0.02 + k * 0.10, 0), mat("field_stone"), Vector3(0, k * 0.4, 0), 0.04)
	shop_sign(p, func(n: Node3D) -> void:
		n.scale = Vector3.ONE * 1.15
		ShopPics.shield(n))


## A shop's sign on its own post, for any town: the arm runs along local +X, the board reads from both sides and
## says SHOP under a picture of what is sold (pic builds it round the origin, about 0.8 m tall, facing +Z).
static func shop_sign(p: StaticBody3D, pic: Callable) -> void:
	var wood: ShaderMaterial = WorldProps.mat("dark_wood")
	WorldProps.part(p, MeshKit.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0.03, 1.9, 0), Vector3(0, 4.30, 0)]), [0.16, 0.13, 0.11], 9), wood)
	WorldProps.part(p, MeshKit.column([[4.27, 0.15, 0.15], [4.37, 0.17, 0.17], [4.55, 0.02, 0.02]], 9), WorldProps.mat("gold"))
	_rod(p, Vector3(-0.35, 3.97, 0), Vector3(2.15, 4.03, 0), 0.085, wood)
	WorldProps.part(p, MeshKit.tube(PackedVector3Array([Vector3(0.02, 3.00, 0), Vector3(0.36, 3.50, 0), Vector3(1.0, 3.97, 0)]), [0.055, 0.05, 0.05], 7), WorldProps.mat("iron"))
	WorldProps.cyl(p, 0.2, 4.25)
	var s := WorldSway.new()
	s.position = Vector3(1.22, 3.97, 0)
	s.axis = Vector3.RIGHT
	s.amount = 0.045
	s.rate = 1.0
	p.add_child(s)
	for sx: float in [-0.55, 0.55]:
		for k2 in 3:
			WorldProps.part(s, MeshKit.ring(0.045, 0.065, Vector2(0.012, 0.012), 10), WorldProps.mat("iron"), Vector3(sx, -0.06 - k2 * 0.095, 0), Vector3.ONE, Vector3(PI * 0.5, 0, PI * 0.5 * (k2 % 2)))
	_box(s, Vector3(1.62, 1.46, 0.11), Vector3(0, -1.08, 0), wood, Vector3.ZERO, 0.02)
	_box(s, Vector3(1.44, 1.28, 0.14), Vector3(0, -1.08, 0), mat("e8d3a2"), Vector3.ZERO, 0.01)
	for side: float in [1.0, -1.0]:
		var face := Node3D.new()
		face.rotation.y = 0.0 if side > 0.0 else PI
		s.add_child(face)
		var em := Node3D.new()
		em.position = Vector3(0, -0.86, 0.085)
		face.add_child(em)
		pic.call(em)
		var lb := Label3D.new()
		lb.text = "SHOP"
		lb.font_size = 96
		lb.pixel_size = 0.0040
		lb.outline_size = 0
		lb.modulate = Color(0.36, 0.09, 0.05)
		lb.position = Vector3(0, -1.545, 0.09)
		face.add_child(lb)


## An anchor, ring at the top, a metre and a bit tall.
static func anchor(n: Node3D) -> void:
	var iron: ShaderMaterial = WorldProps.mat("iron")
	_rod(n, Vector3(0, -0.60, 0), Vector3(0, 0.52, 0), 0.045, iron)
	WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(-0.42, -0.25, 0), Vector3(-0.30, -0.50, 0), Vector3(0, -0.63, 0), Vector3(0.30, -0.50, 0), Vector3(0.42, -0.25, 0)]), [0.02, 0.05, 0.06, 0.05, 0.02], 7), iron)
	_rod(n, Vector3(-0.30, 0.36, 0), Vector3(0.30, 0.36, 0), 0.03, WorldProps.mat("wood"))
	WorldProps.part(n, MeshKit.ring(0.085, 0.085, Vector2(0.016, 0.016), 14), iron, Vector3(0, 0.62, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))


## The forge under its lean-to: a hearth of coals, the great stack, bellows, an anvil, a trough.
static func _forge(v: Village) -> void:
	var g := yard(v, 3, 4.75, 0.75, PI * 0.5 - 0.35)          # its open side looks at the plaza
	g.name = "Forge"
	var wood: ShaderMaterial = WorldProps.mat("dark_wood")
	var stone: ShaderMaterial = mat("wall_smithy")
	var iron: ShaderMaterial = WorldProps.mat("iron")
	# four posts and a slate pent roof that leans on the house
	for sx: float in [-1.75, 1.75]:
		_rod(g, Vector3(sx, -0.2, 1.65), Vector3(sx, 2.57, 1.65), 0.095, wood)
		WorldProps.cyl(g, 0.12, 2.5, Vector3(sx, 0, 1.65))
		_rod(g, Vector3(sx, 1.97, 1.65), Vector3(sx * 0.68, 2.54, 1.65), 0.055, wood)
		_rod(g, Vector3(sx, 2.54, 1.75), Vector3(sx, 3.14, -1.15), 0.07, wood)
	_rod(g, Vector3(-1.95, 2.56, 1.65), Vector3(1.95, 2.60, 1.65), 0.085, wood)
	var f := Faces.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var lie := Vector3(0, 0.62, -3.05)
	var out: Vector3 = Vector3(0, 3.05, 0.62).normalized()
	for row in 6:
		var lo: float = row / 6.0
		for n in 9:
			var x: float = -2.1 + n * 0.467 + (0.0 if row % 2 == 0 else 0.0)
			var a: Vector3 = Vector3(x, 2.64, 1.98) + lie * lo + out * (0.07 + rng.randf() * 0.03) - lie.normalized() * rng.randf_range(0.0, 0.08)
			var b: Vector3 = Vector3(x, 2.64, 1.98) + lie * minf(1.0, lo + 0.24) + out * 0.02
			var w := Vector3(0.452, 0, 0)
			var col: Color = Color(0.25, 0.29, 0.38).lerp(Color(0.42, 0.46, 0.55), rng.randf())
			f.poly([a, a + w, b + w, b], out, col)
			f.poly([a, a + w, a + w - out * 0.08, a - out * 0.08], Vector3.BACK, col.darkened(0.4))
			if n == 0 or n == 8:
				var e: Vector3 = Vector3.ZERO if n == 0 else w
				f.poly([a + e, b + e, b + e - out * 0.10, a + e - out * 0.10], Vector3(-1.0 if n == 0 else 1.0, 0, 0), col.darkened(0.3))
	f.poly([Vector3(-2.1, 2.62, 1.95), Vector3(2.1, 2.62, 1.95), Vector3(2.1, 3.22, -1.06), Vector3(-2.1, 3.22, -1.06)], Vector3.DOWN, Color(0.16, 0.13, 0.13))
	WorldProps.part(g, f.mesh(), mat("shingle"))
	WorldProps.collider(g, Vector3(4.2, 0.14, 3.1), Vector3(0, 2.97, 0.45), Vector3(atan2(0.62, 3.05), 0, 0))
	# the hearth
	WorldProps.box(g, Vector3(1.9, 0.85, 1.15), Vector3(-0.35, 0.36, -0.35), stone, Vector3.ZERO, true, 0.05)
	_box(g, Vector3(2.05, 0.12, 1.30), Vector3(-0.35, 0.82, -0.35), mat("field_stone"), Vector3.ZERO, 0.04)
	for e2: Array in [[Vector3(1.7, 0.18, 0.16), Vector3(-0.35, 0.94, 0.20)], [Vector3(0.16, 0.18, 0.95), Vector3(-1.20, 0.94, -0.30)], [Vector3(0.16, 0.18, 0.95), Vector3(0.50, 0.94, -0.30)]]:
		_box(g, e2[0], e2[1], mat("field_stone"), Vector3.ZERO, 0.03)
	var bed := WorldProps._fire_mat("coals")
	for k in 16:
		var q := Vector3(-0.35 + 0.62 * sin(k * 2.4) * sqrt(k / 16.0), 0.95 + 0.035 * (k % 3), -0.32 + 0.36 * cos(k * 2.4) * sqrt(k / 16.0))
		WorldProps.part(g, WorldProps.mesh("home_coal", func() -> Mesh: return MeshKit.blob(12, 0.34, 2.2)), bed if k % 4 != 3 else mat("soot"), q, Vector3(0.12, 0.09, 0.11), Vector3(k, k * 0.7, 0))
	_fire(g, Vector3(-0.35, 0.98, -0.35), 0.78, 2.6)
	# the stack goes up through the slates, well clear of the roof: the tallest chimney in the village
	_box(g, Vector3(1.75, 0.60, 0.95), Vector3(-0.35, 2.30, -0.72), stone, Vector3.ZERO, 0.04)
	WorldProps.part(g, MeshKit.tube(PackedVector3Array([Vector3(-0.35, 2.5, -0.78), Vector3(-0.35, 3.5, -0.85), Vector3(-0.33, 6.72, -0.85)]), [0.62, 0.50, 0.42], 4), stone)
	_box(g, Vector3(1.0, 0.20, 1.0), Vector3(-0.33, 6.74, -0.85), mat("field_stone"), Vector3(0, PI * 0.25, 0), 0.04)
	WorldProps.collider(g, Vector3(0.75, 4.3, 0.75), Vector3(-0.35, 4.57, -0.85), Vector3(0, PI * 0.25, 0))
	WorldProps.collider(g, Vector3(1.75, 0.9, 0.95), Vector3(-0.35, 2.30, -0.72))
	PyreKit.smoke(g, Vector3(-0.33, 6.92, -0.85), 1.9, Color(0.36, 0.34, 0.37, 0.50), 1.3, 14, 6.0)
	# bellows
	WorldProps.part(g, MeshKit.tube(PackedVector3Array([Vector3(1.62, 1.02, -0.45), Vector3(1.30, 1.0, -0.42), Vector3(0.90, 0.98, -0.38), Vector3(0.55, 0.96, -0.35)]), [Vector2(0.30, 0.17), Vector2(0.32, 0.20), Vector2(0.15, 0.10), Vector2(0.035, 0.035)], 12, Vector3.BACK), mat("7a4326"))
	_box(g, Vector3(0.75, 0.05, 0.60), Vector3(1.38, 1.20, -0.43), wood, Vector3(0, 0, -0.10))
	_box(g, Vector3(0.10, 0.85, 0.40), Vector3(1.45, 0.42, -0.45), wood)
	# the anvil on its stump, a hammer left on it, something half made
	WorldProps.part(g, MeshKit.column([[-0.1, 0.34, 0.34], [0.50, 0.29, 0.29]], 12), WorldProps.mat("wood"), Vector3(0.75, 0, 1.0))
	WorldProps.part(g, MeshKit.ring(0.305, 0.305, Vector2(0.02, 0.035), 16), iron, Vector3(0.75, 0.38, 1.0))
	_box(g, Vector3(0.34, 0.12, 0.24), Vector3(0.75, 0.56, 1.0), iron)
	_box(g, Vector3(0.20, 0.14, 0.15), Vector3(0.75, 0.67, 1.0), iron)
	_box(g, Vector3(0.56, 0.15, 0.23), Vector3(0.75, 0.80, 1.0), iron)
	WorldProps.part(g, MeshKit.tube(PackedVector3Array([Vector3(0.47, 0.81, 1.0), Vector3(0.28, 0.83, 1.0), Vector3(0.12, 0.86, 1.0)]), [0.095, 0.06, 0.008], 9), iron)
	_rod(g, Vector3(0.62, 0.905, 1.09), Vector3(0.98, 0.915, 0.90), 0.018, WorldProps.mat("pale_wood"))
	_box(g, Vector3(0.09, 0.08, 0.17), Vector3(0.98, 0.92, 0.90), iron, Vector3(0, 0.5, 0))
	WorldProps.cyl(g, 0.33, 0.88, Vector3(0.75, 0, 1.0))
	# the quenching tub, and tongs along the beam
	WorldProps.part(g, MeshKit.column([[0.0, 0.32, 0.32], [0.5, 0.38, 0.38]], 14, true, false), WorldProps.mat("wood"), Vector3(-1.25, 0, 1.05))
	WorldProps.part(g, MeshKit.column([[0.40, 0.35, 0.35], [0.42, 0.34, 0.34]], 14), Mats.toon(Color(0.20, 0.34, 0.42), {"outline": 0.0, "spec": 0.8}), Vector3(-1.25, 0, 1.05))
	for y: float in [0.12, 0.40]:
		WorldProps.part(g, MeshKit.ring(0.345 + y * 0.10, 0.345 + y * 0.10, Vector2(0.016, 0.028), 16), iron, Vector3(-1.25, y, 1.05))
	WorldProps.cyl(g, 0.38, 0.5, Vector3(-1.25, 0, 1.05))
	for k2 in 5:
		var x2: float = -1.15 + k2 * 0.55
		_rod(g, Vector3(x2, 2.52, 1.65), Vector3(x2, 2.04 - 0.08 * (k2 % 2), 1.68), 0.016, iron)
		match k2 % 3:
			0:
				WorldProps.part(g, MeshKit.ring(0.10, 0.12, Vector2(0.02, 0.03), 14), iron, Vector3(x2, 1.94, 1.68), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
			1:
				_box(g, Vector3(0.20, 0.09, 0.08), Vector3(x2, 1.96, 1.68), iron)
			_:
				_rod(g, Vector3(x2, 2.04, 1.68), Vector3(x2 + 0.07, 1.84, 1.68), 0.014, iron)


## Her wares out in front, under a striped awning.
static func _awning(v: Village) -> void:
	var g := yard(v, 3, -3.05, 2.95, -0.80)
	g.name = "Wares"
	var wood: ShaderMaterial = WorldProps.mat("wood")
	for sx: float in [-1.35, 1.35]:
		_rod(g, Vector3(sx, -0.2, 1.25), Vector3(sx, 2.36, 1.25), 0.06, wood)
		WorldProps.cyl(g, 0.08, 2.3, Vector3(sx, 0, 1.25))
	_rod(g, Vector3(-1.5, 2.37, 1.25), Vector3(1.5, 2.37, 1.25), 0.05, wood)
	var f := Faces.new()
	for k in 8:
		var x: float = -1.6 + k * 0.4
		var col: Color = Color(0.80, 0.20, 0.13) if k % 2 == 0 else Color(0.97, 0.90, 0.74)
		var prev := Vector3(x, 2.90, -1.05)
		for j in range(1, 6):
			var t: float = j / 5.0
			var next := Vector3(x, lerpf(2.90, 2.40, t) - sin(t * PI) * 0.10, lerpf(-1.05, 1.42, t))
			var w := Vector3(0.4, 0, 0)
			f.poly([prev, prev + w, next + w, next], Vector3.UP, col)
			f.poly([prev - Vector3(0, 0.02, 0), prev + w - Vector3(0, 0.02, 0), next + w - Vector3(0, 0.02, 0), next - Vector3(0, 0.02, 0)], Vector3.DOWN, col.darkened(0.35))
			prev = next
		for side: float in [1.0, -1.0]:       # the scalloped edge
			var o := Vector3(0, 0, 0.012 * side)
			f.poly([prev + o, prev + o + Vector3(0.4, 0, 0), prev + o + Vector3(0.38, -0.17, 0.02), prev + o + Vector3(0.2, -0.27, 0.03), prev + o + Vector3(0.02, -0.17, 0.02)], Vector3(0, 0, side), col.darkened(0.04))
	WorldProps.part(g, f.mesh(), mat("board"))
	# the table
	for k2 in 3:
		_box(g, Vector3(2.45, 0.07, 0.26), Vector3(0, 0.84, 0.32 + k2 * 0.27), WorldProps.mat("pale_wood"), Vector3.ZERO, 0.015)
	for sx2: float in [-1.0, 1.0]:
		_box(g, Vector3(0.10, 0.84, 0.70), Vector3(sx2, 0.40, 0.58), wood)
	WorldProps.collider(g, Vector3(2.45, 0.88, 0.82), Vector3(0, 0.44, 0.58))
	# pans, a kettle, horseshoes, a row of plain farm shields along the back, a bucket of rakes
	for k3 in 3:
		var px: float = -0.92 + k3 * 0.42
		var pan: float = 0.20 - 0.03 * k3
		WorldProps.part(g, MeshKit.column([[0.0, pan * 0.8, pan * 0.8], [0.08, pan, pan], [0.075, pan * 0.88, pan * 0.88], [0.02, pan * 0.7, pan * 0.7]], 16, true, false), WorldProps.mat("iron"), Vector3(px, 0.88, 0.55))
		_rod(g, Vector3(px, 0.95, 0.55 + pan), Vector3(px + 0.05, 1.0, 0.80 + pan), 0.018, WorldProps.mat("iron"))
	WorldProps.part(g, MeshKit.column([[0.0, 0.13, 0.13], [0.12, 0.17, 0.17], [0.23, 0.10, 0.10], [0.26, 0.11, 0.11], [0.30, 0.02, 0.02]], 14), mat("b06a34"), Vector3(0.36, 0.88, 0.52))
	WorldProps.part(g, MeshKit.tube(MeshKit.bezier(Vector3(0.24, 1.08, 0.52), Vector3(0.24, 1.34, 0.52), Vector3(0.48, 1.34, 0.52), Vector3(0.48, 1.08, 0.52), 8), [0.014, 0.014, 0.014, 0.014, 0.014, 0.014, 0.014, 0.014, 0.014], 6), WorldProps.mat("iron"))
	WorldProps.part(g, MeshKit.tube(PackedVector3Array([Vector3(0.50, 0.96, 0.52), Vector3(0.62, 1.04, 0.52), Vector3(0.66, 1.12, 0.52)]), [0.035, 0.025, 0.02], 7), mat("b06a34"))
	for k4 in 4:
		WorldProps.part(g, MeshKit.ring(0.10, 0.12, Vector2(0.02, 0.03), 14), mat("steel"), Vector3(0.88 + 0.07 * (k4 % 2), 0.90 + k4 * 0.035, 0.66), Vector3.ONE, Vector3(0, k4 * 0.6, 0))
	for k5 in 3:
		var sx3: float = -0.95 + k5 * 0.95
		var boss := Node3D.new()
		boss.position = Vector3(sx3, 1.80 + 0.05 * (k5 % 2), -0.62)
		boss.rotation = Vector3(-0.10, 0, 0.05 * (k5 - 1))
		g.add_child(boss)
		var hue: String = ["3f6b8c", "b8321c", "5b8a4c"][k5]
		WorldProps.part(boss, MeshKit.column([[0.0, 0.40, 0.40], [0.05, 0.36, 0.36], [0.08, 0.14, 0.14]], 24), mat(hue), Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
		WorldProps.part(boss, MeshKit.ring(0.39, 0.39, Vector2(0.03, 0.03), 28), mat("steel"), Vector3(0, 0, 0.02), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
		WorldProps.part(boss, WorldProps.ball(), mat("steel"), Vector3(0, 0, 0.08), Vector3(0.11, 0.11, 0.07))
	_rod(g, Vector3(-1.4, 2.26, -0.66), Vector3(1.4, 2.26, -0.66), 0.035, wood)
	for sx4: float in [-1.35, 1.35]:
		_rod(g, Vector3(sx4, -0.2, -0.66), Vector3(sx4, 2.80, -0.66), 0.05, wood)


# ---- 4: Dalla and Ysolde

static func _birds(v: Village, hut: StaticBody3D) -> void:
	var frame: ShaderMaterial = mat("6b4a3c")
	_wall(hut, mat("wall_birds"))
	_posts(hut, frame)
	WorldProps.part(hut, thatch(ROOFS[4], 6, Color(0.42, 0.27, 0.30), Color(0.62, 0.45, 0.38), 17, 2.0), mat("straw"))
	_under(hut, [[5.46, 0.86], [5.66, 0.66]], 0, WorldProps.mat("nest"))
	# the crown is a nest: twigs laid round and round
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 34:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(0.66, 0.86)
		var y: float = 5.54 + rng.randf() * 0.24
		var span: float = rng.randf_range(0.35, 0.62)
		WorldProps.part(hut, MeshKit.tube(PackedVector3Array([at(a - span, r + 0.12, y), at(a, r, y + rng.randf_range(-0.04, 0.06)), at(a + span, r + 0.15, y + rng.randf_range(-0.05, 0.10))]), [0.018, 0.028, 0.012], 5), mat(["6b4a3c", "8a6a4a", "543a30"][k % 3]))
	_door(hut, "6d5a78", frame)
	# nest-holes under the eaves, each with its ledge; somebody has moved into most of them
	for k2 in 15:
		var a2: float = 0.46 + k2 * 0.385
		var w: float = wrapf(a2, -PI, PI)
		if absf(w) < 0.36 or absf(absf(w) - 1.15) < 0.24 or absf(w - 2.6) < 0.24 or POSTS.any(func(q: float) -> bool: return absf(angle_difference(q, w)) < 0.12):
			continue
		var p: Vector3 = at(a2, 2.93, 1.98)
		WorldProps.part(hut, WorldProps.ball(), mat("soot"), p, Vector3(0.13, 0.13, 0.05), Vector3(0, a2, 0))
		WorldProps.part(hut, MeshKit.ring(0.145, 0.145, Vector2(0.028, 0.03), 16), WorldProps.mat("pale_wood"), p + dir(a2) * 0.04, Vector3.ONE, Vector3(PI * 0.5, a2, 0))
		_box(hut, Vector3(0.40, 0.05, 0.22), p + dir(a2) * 0.10 - Vector3(0, 0.18, 0), WorldProps.mat("pale_wood"), Vector3(0, a2, 0))
		if k2 % 3 != 1:
			_sparrow(hut, p + dir(a2) * 0.14 - Vector3(0, 0.155, 0), a2 + sin(k2 * 2.0) * 0.7, k2)
		# and what they leave behind
		_box(hut, Vector3(0.07, 0.34 + 0.12 * sin(k2 * 3.0), 0.02), p + dir(a2) * 0.075 - Vector3(0.0, 0.42, 0), mat("f1ece0"), Vector3(0, a2, 0))
	_dovecote(v)
	_perches(v)


static func _sparrow(parent: Node3D, p: Vector3, yaw: float, n: int) -> void:
	var h := Node3D.new()
	h.position = p
	h.rotation.y = yaw
	parent.add_child(h)
	var body: ShaderMaterial = mat(["e07a34", "c9502c", "f1ece0", "8a93a8"][n % 4])
	WorldProps.part(h, MeshKit.tube(PackedVector3Array([Vector3(0, 0.12, -0.20), Vector3(0, 0.09, -0.08), Vector3(0, 0.10, 0.03), Vector3(0, 0.17, 0.08), Vector3(0, 0.215, 0.09)]), [Vector2(0.028, 0.008), Vector2(0.055, 0.050), Vector2(0.075, 0.075), Vector2(0.055, 0.055), Vector2(0.03, 0.03)], 9), body)
	WorldProps.part(h, WorldProps.ball(), body, Vector3(0, 0.20, 0.09), Vector3.ONE * 0.052)
	WorldProps.part(h, MeshKit.tube(PackedVector3Array([Vector3(0, 0.20, 0.13), Vector3(0, 0.19, 0.18)]), [0.016, 0.002], 6), mat("f2b632"))
	for sx: float in [-1.0, 1.0]:
		WorldProps.part(h, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.055, 0.13, 0.03), Vector3(sx * 0.075, 0.11, -0.05), Vector3(sx * 0.03, 0.12, -0.16)]), [Vector2(0.03, 0.012), Vector2(0.045, 0.012), Vector2(0.008, 0.004)], 6, Vector3.UP), mat("543a30"))
		WorldProps.part(h, WorldProps.ball(), mat("soot"), Vector3(sx * 0.04, 0.212, 0.118), Vector3.ONE * 0.010)


## A many-sided house for birds on a pole, higher than the roof.
static func _dovecote(v: Village) -> void:
	var d := yard(v, 4, 5.1, 0.9)
	d.name = "Dovecote"
	var pale: ShaderMaterial = mat("f1ece0")
	WorldProps.part(d, MeshKit.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0.05, 2.0, 0), Vector3(0, 4.3, 0)]), [0.17, 0.14, 0.12], 9), WorldProps.mat("dark_wood"))
	for k in 4:
		var a: float = TAU * k / 4.0
		_rod(d, at(a, 0.10, 3.7), at(a, 0.62, 4.32), 0.045, WorldProps.mat("dark_wood"))
	for tier in 2:
		var y: float = 4.32 + tier * 0.82
		var r: float = 0.72 - tier * 0.12
		WorldProps.part(d, MeshKit.column([[0.0, r + 0.24, r + 0.24], [0.06, r + 0.25, r + 0.25]], 8), WorldProps.mat("pale_wood"), Vector3(0, y, 0))
		WorldProps.part(d, MeshKit.column([[0.05, r, r], [0.82, r * 0.96, r * 0.96]], 8), pale, Vector3(0, y, 0))
		for k2 in 8:
			var a2: float = TAU * (k2 + 0.5) / 8.0
			var q: Vector3 = at(a2, r * 0.925, y + 0.36)
			if k2 % 2 == tier:
				WorldProps.part(d, WorldProps.ball(), mat("soot"), q, Vector3(0.12, 0.14, 0.03), Vector3(0, a2, 0))
				WorldProps.part(d, MeshKit.ring(0.13, 0.15, Vector2(0.02, 0.02), 14), mat("6d5a78"), q + dir(a2) * 0.02, Vector3.ONE, Vector3(PI * 0.5, a2, 0))
			elif (k2 + tier) % 3 == 0:
				_sparrow(d, at(a2, r + 0.14, y + 0.06), a2, k2)
	var paint := func(_row: int, _n: int, rng: RandomNumberGenerator) -> Color: return Color(0.42, 0.32, 0.48).lerp(Color(0.58, 0.44, 0.60), rng.randf())
	var cone: Array = [[5.92, 0.92], [6.5, 0.45], [7.15, 0.05]]
	WorldProps.part(d, shingles(cone, 6, 0.26, paint, 5, true), mat("shingle"))
	WorldProps.part(d, MeshKit.column([[5.90, 0.88, 0.88], [6.45, 0.44, 0.44], [7.1, 0.03, 0.03]], 16), mat("3a2c42"))
	WorldProps.part(d, WorldProps.ball(), WorldProps.mat("gold"), Vector3(0, 7.2, 0), Vector3.ONE * 0.08)
	WorldProps.cyl(d, 0.18, 4.2)


## Bare branches stuck in the ground for landing on, and a trough of grain.
static func _perches(v: Village) -> void:
	for e: Array in [[-3.6, 3.7, 2.1, 0.3], [2.75, 4.35, 1.5, 1.4]]:
		var b := yard(v, 4, e[0], e[1], e[3])
		var tall: float = e[2]
		var bark: ShaderMaterial = mat("8a6a4a")
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, -0.2, 0), Vector3(0.08, tall * 0.5, 0.03), Vector3(-0.02, tall, 0)]), [0.085, 0.065, 0.04], 7), bark)
		WorldProps.cyl(b, 0.10, tall)
		for k in 4:
			var y: float = tall * (0.42 + 0.17 * k)
			var side: float = 1.0 if k % 2 == 0 else -1.0
			var tip := Vector3(side * (0.75 - k * 0.09), y + 0.22, 0.14 * sin(k * 2.0))
			WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0.04, y, 0), Vector3(side * 0.32, y + 0.15, 0.03), tip]), [0.04, 0.032, 0.015], 6), bark)
			if k != 2:
				_sparrow(b, Vector3(side * 0.42, y + 0.175, 0.05), side * 0.6 + k, k + int(tall * 3.0))
	var t := yard(v, 4, -1.9, 4.6, 0.3)
	_box(t, Vector3(1.0, 0.10, 0.36), Vector3(0, 0.22, 0), WorldProps.mat("wood"))
	for sz: float in [-0.17, 0.17]:
		_box(t, Vector3(1.04, 0.20, 0.05), Vector3(0, 0.30, sz), WorldProps.mat("wood"))
	for sx: float in [-0.42, 0.42]:
		_box(t, Vector3(0.09, 0.22, 0.42), Vector3(sx, 0.10, 0), WorldProps.mat("dark_wood"))
	WorldProps.part(t, MeshKit.blob(6, 0.10, 2.0, 0.6), mat("e9bd55"), Vector3(0, 0.28, 0), Vector3(0.45, 0.06, 0.13))
	WorldProps.collider(t, Vector3(1.04, 0.4, 0.42), Vector3(0, 0.2, 0))


# ---- 5: Old Tolle

static func _tolle(v: Village, hut: StaticBody3D) -> void:
	var tar: ShaderMaterial = WorldProps.mat("dark_wood")
	# the wall: upright boards that have been out in every weather
	WorldProps.part(hut, MeshKit.column([[0.0, 2.80, 2.80], [3.08, 2.74, 2.74]], 28), mat("3c4148"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	var f := Faces.new()
	var n := 44
	for k in n:
		var a: float = TAU * k / n
		var a1: float = a + TAU / n * 0.94
		var col: Color = Color(0.46, 0.55, 0.62).lerp(Color(0.66, 0.70, 0.70), rng.randf()).darkened(0.12 * (k % 2))
		var r: float = 2.90 + rng.randf() * 0.05
		var top: float = 3.06
		var low: float = rng.randf_range(0.0, 0.10)
		f.poly([at(a, r, low), at(a1, r, low), at(a1, r - 0.05, top), at(a, r - 0.05, top)], dir(a), col)
		f.poly([at(a, r, low), at(a, r - 0.05, top), at(a, r - 0.16, top), at(a, r - 0.12, low)], dir(a - PI * 0.5), col.darkened(0.5))
		f.poly([at(a1, r, low), at(a1, r - 0.05, top), at(a1, r - 0.16, top), at(a1, r - 0.12, low)], dir(a1 + PI * 0.5), col.darkened(0.5))
	WorldProps.part(hut, f.mesh(), mat("board"))
	_boat_roof(hut)
	_door(hut, "2f6f86", mat("d9d2c0"))
	for a2: float in [1.15, -1.15, 2.6]:
		_window(hut, a2, WorldProps.mat("gold"))          # portholes: he kept the brass
	# what holds up the ends of it
	for e: Array in [[-1.0, 0.80], [1.0, 0.80], [-1.0, -0.90], [1.0, -0.90]]:
		var p: Vector3 = _boat(float(e[1]), 0.0 if float(e[0]) > 0.0 else PI)
		p.z *= 0.82
		_rod(hut, Vector3(p.x, -0.2, p.z), Vector3(p.x, EAVE + 0.12, p.z), 0.095, tar)
		WorldProps.cyl(hut, 0.11, EAVE, Vector3(p.x, 0, p.z))
	# a stovepipe out through the planks
	_rod(hut, Vector3(-1.6, 4.46, -1.5), Vector3(-1.6, 5.81, -1.5), 0.13, WorldProps.mat("iron"))
	WorldProps.part(hut, MeshKit.column([[0.0, 0.26, 0.26], [0.16, 0.03, 0.03]], 12), WorldProps.mat("iron"), Vector3(-1.6, 5.91, -1.5))
	for k2 in 3:
		_rod(hut, Vector3(-1.6, 5.78, -1.5) + dir(k2 * 2.1) * 0.11, Vector3(-1.6, 5.94, -1.5) + dir(k2 * 2.1) * 0.16, 0.012, WorldProps.mat("iron"))
	# floats along the gunwale, and a net thrown over it to dry
	for side: float in [0.0, PI]:
		for k3 in 15:
			var t: float = -0.86 + k3 * 0.115
			if side == 0.0 and absf(t) < 0.17:
				continue                                  # (not in front of the door)
			var g: Vector3 = _boat(t, side) + Vector3(0, -0.28 - 0.06 * sin(k3 * 2.0), 0.07 if side == 0.0 else -0.07)
			_rod(hut, g + Vector3(0, 0.30, 0), g, 0.010, WorldProps.mat("rope"))
			WorldProps.part(hut, WorldProps.ball(), mat(["d8482e", "f1ece0", "f2b632"][k3 % 3]), g, Vector3(0.105, 0.125, 0.105))
			WorldProps.part(hut, MeshKit.ring(0.105, 0.105, Vector2(0.008, 0.022), 12), WorldProps.mat("dark_wood"), g)
	_net_over(hut)
	_shore_things(v)


## The hull, strake over strake, tarred below what used to be the waterline and blue above it.
static func _boat_roof(hut: Node3D) -> void:
	var f := Faces.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var strakes := 9
	var steps := 20
	for side in 2:
		for s in strakes:
			var q0: float = PI * 0.5 * s / strakes
			var q1: float = PI * 0.5 * (s + 1.12) / strakes
			if side == 1:
				q0 = PI - q0
				q1 = PI - q1
			var base: Color = Color(0.20, 0.47, 0.56) if s < 4 else (Color(0.95, 0.90, 0.78) if s == 4 else Color(0.36, 0.23, 0.19))
			for j in steps:
				var t0: float = -1.0 + 2.0 * j / steps
				var t1: float = -1.0 + 2.0 * (j + 1) / steps
				var col: Color = base.darkened(0.10 * (s % 2)).lerp(Color(0.60, 0.54, 0.46), (0.45 if rng.randf() < 0.22 else 0.0) + rng.randf() * 0.12)
				var a: Vector3 = _boat(t0, q0)
				var b: Vector3 = _boat(t1, q0)
				var c: Vector3 = _boat(t1, minf(q1, PI * 0.5) if side == 0 else maxf(q1, PI * 0.5))
				var d: Vector3 = _boat(t0, minf(q1, PI * 0.5) if side == 0 else maxf(q1, PI * 0.5))
				var mid := Vector3((a.x + b.x) * 0.5, EAVE, 0)
				var out: Vector3 = ((a + b + c + d) * 0.25 - mid).normalized()
				var lift: Vector3 = out * 0.075
				f.poly([a + lift, b + lift, c + out * 0.015, d + out * 0.015], out, col)
				f.poly([a + lift, b + lift, b - out * 0.05, a - out * 0.05], Vector3(0, -1, 0) + out * 0.2, col.darkened(0.5))
	# the inside, dark, and the flat stern
	for j2 in steps:
		var u0: float = -1.0 + 2.0 * j2 / steps
		var u1: float = -1.0 + 2.0 * (j2 + 1) / steps
		for k in 8:
			f.poly([_boat(u0, PI * k / 8.0) * Vector3(1, 1, 0.985), _boat(u1, PI * k / 8.0) * Vector3(1, 1, 0.985), _boat(u1, PI * (k + 1) / 8.0) * Vector3(1, 1, 0.985), _boat(u0, PI * (k + 1) / 8.0) * Vector3(1, 1, 0.985)], Vector3(0, EAVE - 1.0, 0) - _boat(u0, PI * (k + 0.5) / 8.0), Color(0.16, 0.12, 0.11))
	for k2 in 16:
		var p0: Vector3 = _boat(-1.0, PI * k2 / 16.0)
		var p1: Vector3 = _boat(-1.0, PI * (k2 + 1) / 16.0)
		f.poly([Vector3(p0.x, EAVE, 0), p0, p1], Vector3.RIGHT, Color(0.24, 0.50, 0.58).darkened(0.10 * (k2 % 2)))
	WorldProps.part(hut, f.mesh(), mat("board"))
	var wood: ShaderMaterial = WorldProps.mat("dark_wood")
	# keel, stem, gunwales
	var keel := PackedVector3Array()
	for j3 in 13:
		keel.append(_boat(-1.0 + j3 / 6.0 * 0.985, PI * 0.5) + Vector3(0, 0.10, 0))
	keel.append(Vector3(-BOAT_L - 0.10, EAVE + 0.9, 0))
	keel.append(Vector3(-BOAT_L - 0.14, EAVE - 0.18, 0))
	var kr: Array = []
	for j4 in keel.size():
		kr.append(Vector2(0.075, 0.13))
	WorldProps.part(hut, MeshKit.tube(keel, kr, 6, Vector3.BACK), wood)
	for side2: float in [0.0, PI]:
		var rail := PackedVector3Array()
		var rr: Array = []
		for j5 in 21:
			rail.append(_boat(-1.0 + j5 * 0.1, side2) + Vector3(0, 0.0, 0.05 if side2 == 0.0 else -0.05))
			rr.append(0.085)
		WorldProps.part(hut, MeshKit.tube(rail, rr, 7), mat("e8dcc0"))
	# her name on the stern, upside down like the rest of her
	var lb := Label3D.new()
	lb.text = "PATIENCE"
	lb.font_size = 72
	lb.pixel_size = 0.0055
	lb.outline_size = 0
	lb.modulate = Color(0.97, 0.90, 0.70)
	lb.position = Vector3(BOAT_L + 0.03, EAVE + 1.15, 0)
	lb.rotation = Vector3(0, PI * 0.5, PI)
	hut.add_child(lb)
	# the rudder still hangs from it
	_box(hut, Vector3(0.62, 1.25, 0.09), Vector3(BOAT_L + 0.36, EAVE + 1.75, 0.0), mat("5a4636"), Vector3(0, 0, -0.06))


static func _net_over(hut: Node3D) -> void:
	var net: ShaderMaterial = mat("net")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:             # up and over
		var t: float = -0.62 + k * 0.075
		var pts := PackedVector3Array()
		var fat: Array = []
		for j in 11:
			var q: float = PI - 0.02 - j * 0.115
			pts.append(_over(t + 0.018 * sin(j * 1.3 + k), q))
			fat.append(0.014)
		pts.insert(0, pts[0] + Vector3(0.02, -0.75 - 0.12 * sin(k * 1.9), -0.05))
		fat.append(0.014)
		MeshKit.add(st, MeshKit.tube(pts, fat, 4))
	for j2 in 13:           # and along
		var pts2 := PackedVector3Array()
		var fat2: Array = []
		for k2 in 9:
			var t2: float = -0.62 + k2 * 0.075
			var q2: float = PI - 0.02 - maxi(0, j2 - 3) * 0.115
			var p: Vector3 = _over(t2 + 0.018 * sin(maxi(0, j2 - 3) * 1.3 + k2), q2)
			if j2 < 3:
				p += Vector3(0.02, -0.75 - 0.12 * sin(k2 * 1.9), -0.05) * (1.0 - j2 / 3.0)
			pts2.append(p)
			fat2.append(0.014)
		MeshKit.add(st, MeshKit.tube(pts2, fat2, 4))
	WorldProps.part(hut, st.commit(), net)


static func _over(t: float, q: float) -> Vector3:
	var p: Vector3 = _boat(t, q)
	return p + (p - Vector3(p.x, EAVE, 0)).normalized() * 0.12


## Round the house: the small boat, lobster pots, oars, an anchor, a rack with a net on it.
static func _shore_things(v: Village) -> void:
	var wood: ShaderMaterial = WorldProps.mat("wood")
	var b := yard(v, 5, -7.6, 0.6, 0.55)
	b.name = "Dinghy"
	for sz: float in [-0.7, 0.7]:
		_box(b, Vector3(1.0, 0.24, 0.16), Vector3(0, 0.10, sz), WorldProps.mat("dark_wood"))
	var f := Faces.new()
	for side: float in [-1.0, 1.0]:
		for s in 4:
			for j in 10:
				var t0: float = -1.0 + j * 0.2
				var t1: float = t0 + 0.2
				var col: Color = (Color(0.80, 0.26, 0.16) if s < 3 else Color(0.95, 0.90, 0.78)).darkened(0.10 * (s % 2) + 0.04 * (j % 2))
				var p: Array = []
				for e: Array in [[t0, s], [t1, s], [t1, s + 1], [t0, s + 1]]:
					p.append(_small(float(e[0]), float(e[1]) / 4.0, side))
				var out := Vector3(side, -0.5, 0)
				f.poly(p, out, col)
				f.poly([p[0] - out * 0.05, p[1] - out * 0.05, p[2] - out * 0.05, p[3] - out * 0.05], -out, Color(0.62, 0.46, 0.30).darkened(0.12 * (s % 2)))
	for s2 in 4:
		f.poly([_small(-1.0, s2 / 4.0, -1.0), _small(-1.0, s2 / 4.0, 1.0), _small(-1.0, (s2 + 1) / 4.0, 1.0), _small(-1.0, (s2 + 1) / 4.0, -1.0)], Vector3.FORWARD, Color(0.62, 0.20, 0.13))
		f.poly([_small(-1.0, s2 / 4.0, -1.0) + Vector3(0, 0, 0.05), _small(-1.0, s2 / 4.0, 1.0) + Vector3(0, 0, 0.05), _small(-1.0, (s2 + 1) / 4.0, 1.0) + Vector3(0, 0, 0.05), _small(-1.0, (s2 + 1) / 4.0, -1.0) + Vector3(0, 0, 0.05)], Vector3.BACK, Color(0.55, 0.40, 0.27))
	WorldProps.part(b, f.mesh(), mat("board"))
	for side2: float in [-1.0, 1.0]:
		var rail := PackedVector3Array()
		var rr: Array = []
		for j2 in 11:
			rail.append(_small(-1.0 + j2 * 0.2, 1.0, side2))
			rr.append(0.04)
		WorldProps.part(b, MeshKit.tube(rail, rr, 6), WorldProps.mat("dark_wood"))
	for z: float in [-0.55, 0.35]:
		var w: float = _small(z / 1.45, 0.75, 1.0).x
		_box(b, Vector3(w * 2.0 - 0.06, 0.05, 0.26), Vector3(0, 0.62, z), WorldProps.mat("pale_wood"))
	for sx: float in [-0.12, 0.10]:
		_rod(b, Vector3(sx, 0.70, -1.15), Vector3(sx * 2.2, 0.74, 1.0), 0.024, WorldProps.mat("pale_wood"))
		_box(b, Vector3(0.14, 0.025, 0.46), Vector3(sx * 2.4, 0.745, 1.18), WorldProps.mat("pale_wood"))
	WorldProps.collider(b, Vector3(1.05, 0.8, 2.7), Vector3(0, 0.42, 0))
	# pots, stacked
	for e2: Array in [[Vector3(0, 0.24, 0), 0.0], [Vector3(0.70, 0.24, 0.05), 0.2], [Vector3(0.36, 0.70, 0.02), -0.15]]:
		var at: Vector3 = e2[0]
		var pots := yard_breakable(v, 5, 2.35 + at.x * cos(0.2), 3.75 - at.x * sin(0.2), 0.2, "basket", Vector3(0.64, 0.46, 0.46))
		pots.position.y += at.y - 0.24
		_pot(pots, Vector3(0, 0.24, at.z), e2[1])
		WorldProps.collider(pots, Vector3(0.62, 0.44, 0.44), Vector3(0, 0.22, at.z))
	# the anchor, against the wall by the door, and his oars
	var an := yard(v, 5, -1.45, 3.35)
	var hook := Node3D.new()
	hook.position = Vector3(0, 0.68, -0.09)
	hook.rotation.x = -0.32
	an.add_child(hook)
	anchor(hook)
	WorldProps.collider(an, Vector3(0.6, 1.1, 0.3), Vector3(0, 0.55, -0.05))
	# a rack with a net over it, on the side the plaza sees
	var r := yard(v, 5, 5.7, 3.4, -0.5)
	for sx2: float in [-1.1, 1.1]:
		_rod(r, Vector3(sx2, -0.2, 0.30), Vector3(sx2, 1.75, 0), 0.05, wood)
		_rod(r, Vector3(sx2, -0.2, -0.30), Vector3(sx2, 1.75, 0), 0.05, wood)
	_rod(r, Vector3(-1.3, 1.72, 0), Vector3(1.3, 1.72, 0), 0.05, wood)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 13:
		var x: float = -1.02 + k * 0.17
		for lean: float in [-1.0, 1.0]:
			MeshKit.add(st, MeshKit.tube(PackedVector3Array([Vector3(x, 1.78, 0), Vector3(x + lean * 0.10, 1.2, 0.12 * lean), Vector3(x + lean * 0.22, 0.62 + 0.10 * sin(k * 1.7), 0.18 * lean)]), [0.011, 0.011, 0.011], 4))
	for k2 in 5:
		for lean2: float in [-1.0, 1.0]:
			var y: float = 1.55 - k2 * 0.22
			MeshKit.add(st, MeshKit.tube(PackedVector3Array([Vector3(-1.05, y, (0.03 + 0.035 * k2) * lean2), Vector3(0, y - 0.07, (0.05 + 0.035 * k2) * lean2), Vector3(1.10, y, (0.03 + 0.035 * k2) * lean2)]), [0.011, 0.011, 0.011], 4))
	WorldProps.part(r, st.commit(), mat("net"))
	for k3 in 6:
		WorldProps.part(r, WorldProps.ball(), mat(["d8482e", "f1ece0"][k3 % 2]), Vector3(-1.0 + k3 * 0.4, 1.70, 0.07), Vector3(0.07, 0.085, 0.07))
	WorldProps.collider(r, Vector3(2.5, 1.7, 0.4), Vector3(0, 0.85, 0))


## The dinghy's side: t -1 stern .. 1 bow, u 0 keel .. 1 rail.
static func _small(t: float, u: float, side: float) -> Vector3:
	var beam: float = 0.60 * (pow(1.0 - pow(maxf(t, 0.0), 2.4), 0.6) if t > 0.0 else 1.0 - 0.18 * t * t)
	return Vector3(side * beam * pow(u, 0.55), 0.24 + 0.55 * u + 0.16 * t * t * u + 0.10 * maxf(t, 0.0) * (1.0 - u), t * 1.45)


static func _pot(parent: Node3D, p: Vector3, yaw: float) -> void:
	var h := Node3D.new()
	h.position = p
	h.rotation.y = yaw
	parent.add_child(h)
	_box(h, Vector3(0.62, 0.04, 0.46), Vector3(0, -0.22, 0), WorldProps.mat("pale_wood"))
	for x: float in [-0.28, 0.0, 0.28]:
		var hoop := PackedVector3Array()
		var fat: Array = []
		for k in 9:
			var a: float = PI * k / 8.0
			hoop.append(Vector3(x, -0.20 + sin(a) * 0.40, cos(a) * 0.21))
			fat.append(0.018)
		WorldProps.part(h, MeshKit.tube(hoop, fat, 5), WorldProps.mat("pale_wood"))
	for k2 in 7:
		var a2: float = PI * (k2 + 0.5) / 7.0
		_rod(h, Vector3(-0.30, -0.20 + sin(a2) * 0.40, cos(a2) * 0.21), Vector3(0.30, -0.20 + sin(a2) * 0.40, cos(a2) * 0.21), 0.010, mat("net"))
