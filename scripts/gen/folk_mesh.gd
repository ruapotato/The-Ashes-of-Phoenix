class_name FolkMesh
extends RefCounted
## The pieces that everybody in the towns is put together from (Villager): heads, hair, hands, boots, coats, skirts, hats.
## Each piece is made once and kept; a person is a few dozen of them moved into place, coloured by their own palette and
## bent by one small skeleton. Proportions follow Ember's (EmberModel): she stands 1.8 m to the crown, in the same space.
##
## A vertex carries: UV = metres over the surface (for the weave), UV2 = (place in the palette, width of the ink round it),
## COLOR = a tint over the palette's colour, and up to four bones.

enum { SKIN, HAIR, CLOTH, SHIRT, LEGS, BOOT, BELT, METAL, APRON, INK, EYE, LIP, STRAW, WOOD, TRIM, GLOW }
enum { HIPS, CHEST, HEAD, ARM_L, FORE_L, ARM_R, FORE_R, LEG_L, SHIN_L, FOOT_L, LEG_R, SHIN_R, FOOT_R, PROP, BONES }

# a grown-up's measures, metres (everything here is modelled to these, and scaled to the person)
const HIP := 0.97                     # the hip joints' height
const LEG_X := 0.086
const LEG_DROP := 0.02                # the thigh turns this much under the hips
const THIGH := 0.43
const SHIN := 0.44
const ANKLE := 0.08
const CHEST_Y := 0.10                 # above the hips
const ARM_X := 0.163
const ARM_Y := 0.418
const UPPER := 0.27
const FORE := 0.245
const NECK_Y := 0.535
const FACE_Y := 0.115                 # the middle of the face above the neck joint
const CROWN := 0.261                  # the crown of the head above the neck joint

const OUT := 0.0048                   # the ink round big things
const FINE := 0.0026                  # ...and round small ones

static var _parts: Dictionary = {}
static var _made := 0                 # how many had to be made here and now (tools/bake_folk.gd)
const PACK := "res://assets/folk_parts.res"


## One piece, made the first time it is asked for. Making the lot takes some seconds, so they come ready made in PACK
## (tools/bake_folk.gd writes it, with a mark of the code it came from: after a change here they are made afresh until
## it is run again).
static func part(id: String, make: Callable) -> Array:
	if _parts.is_empty():
		_parts["none"] = Sheet.new().mesh()
		if ResourceLoader.exists(PACK):
			var pack: Resource = load(PACK)
			if mark() in ["exported", pack.get_meta("mark", "")]:
				_parts.merge(pack.get_meta("parts", {}))
	if not _parts.has(id):
		_parts[id] = make.call()
		_made += 1
	return _parts[id]


## What the pieces depend on.
static func mark() -> String:
	var me: String = FileAccess.get_file_as_string("res://scripts/gen/folk_mesh.gd")
	return "exported" if me == "" and OS.has_feature("template") else str(hash(me + FileAccess.get_file_as_string("res://scripts/gen/sdf_mesher.gd")))


# ================================================================ the sheet everything is drawn on

class Sheet extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var idx := PackedInt32Array()
	var slot := 0
	var ink := 0.0048
	var weigh: Callable                  # (p) -> [bone, weight, bone, weight ...]
	var tint: Callable                   # (p) -> Color; none = white
	var plain := Color.WHITE

	func _init(p_slot: int = 0, p_weigh: Variant = 0, p_ink: float = 0.0048) -> void:
		slot = p_slot
		ink = p_ink
		set_bone(p_weigh)

	## One bone, or a Callable that says how a point is shared out.
	func set_bone(w: Variant) -> void:
		if w is Callable:
			weigh = w
		else:
			var b: int = w
			weigh = func(_p: Vector3) -> Array: return [b, 1.0]

	func use(p_slot: int, p_ink: float = -1.0, c: Color = Color.WHITE) -> Sheet:
		slot = p_slot
		if p_ink >= 0.0:
			ink = p_ink
		plain = c
		tint = Callable()
		return self

	func add(p: Vector3, t: Vector2) -> void:
		v.append(p)
		uv.append(t)
		uv2.append(Vector2(slot, ink))
		var c: Color = plain
		if tint.is_valid():
			c = c * (tint.call(p) as Color)
		col.append(c)
		var w: Array = weigh.call(p)
		var total := 0.0
		for k in range(1, w.size(), 2):
			total += float(w[k])
		for k2 in 4:
			if k2 * 2 < w.size():
				bones.append(int(w[k2 * 2]))
				weights.append(float(w[k2 * 2 + 1]) / total)
			else:
				bones.append(0)
				weights.append(0.0)

	## Normals of everything from vertex `from` and index `at` on; `rows` of `wide` vertices whose last column is the first again.
	func _smooth(from: int, at: int, rows: int = 0, wide: int = 0) -> void:
		n.resize(v.size())
		for i in range(from, v.size()):
			n[i] = Vector3.ZERO
		for i2 in range(at, idx.size(), 3):
			var a: int = idx[i2]
			var b: int = idx[i2 + 1]
			var c: int = idx[i2 + 2]
			var f: Vector3 = (v[c] - v[a]).cross(v[b] - v[a])
			n[a] += f
			n[b] += f
			n[c] += f
		for r in rows:
			var p: int = from + r * wide
			var q: int = p + wide - 1
			var s: Vector3 = n[p] + n[q]
			n[p] = s
			n[q] = s
		for i3 in range(from, v.size()):
			n[i3] = n[i3].normalized() if n[i3].length_squared() > 1e-18 else Vector3.UP

	## An upright shape out of level rings: rows of [y, half width, depth in front, depth behind, z, x].
	## arc: Vector2(from, to) in turns from the front (+Z = 0, toward +X), for a thing that does not go all the way round:
	## it is `thick` thick then. bend: (p, t up the rows 0..1, bearing) -> p.
	func loft(rows: Array, segs: int = 20, bend: Callable = Callable(), arc: Vector2 = Vector2.ZERO, thick: float = 0.008, closed: bool = true) -> void:
		var from: int = v.size()
		var at: int = idx.size()
		var part_way: bool = arc != Vector2.ZERO
		var ring: Array = []             # [bearing, inset]
		if part_way:
			for j in segs + 1:
				ring.append([TAU * lerpf(arc.x, arc.y, float(j) / segs), 0.0])
			for j2 in segs + 1:
				ring.append([TAU * lerpf(arc.y, arc.x, float(j2) / segs), thick])
			ring.append(ring[0])
		else:
			for j3 in segs + 1:
				ring.append([PI + TAU * j3 / segs, 0.0])
		var wide: int = ring.size()
		var up: bool = float(rows[rows.size() - 1][0]) >= float(rows[0][0])
		var run := 0.0
		for i in rows.size():
			var e: Array = rows[i]
			var zo: float = e[4] if e.size() > 4 else 0.0
			var xo: float = e[5] if e.size() > 5 else 0.0
			var t: float = float(i) / (rows.size() - 1)
			if i > 0:
				var d: Array = rows[i - 1]
				run += Vector2(float(e[0]) - float(d[0]), float(e[1]) - float(d[1])).length()
			var girth: float = (float(e[1]) + (float(e[2]) + float(e[3])) * 0.5) * 0.5
			for r: Array in ring:
				var a: float = r[0]
				var s: float = sin(a)
				var c: float = cos(a)
				var p := Vector3(xo + s * (float(e[1]) - r[1]), e[0], zo + c * ((float(e[2]) if c > 0.0 else float(e[3])) - r[1]))
				if bend.is_valid():
					p = bend.call(p, t, a)
				add(p, Vector2((a - PI) * girth, run))
		for i2 in rows.size() - 1:
			for j4 in wide - 1:
				var a0: int = from + i2 * wide + j4
				var c0: int = a0 + wide
				if up:
					idx.append_array(PackedInt32Array([a0, c0, c0 + 1, a0, c0 + 1, a0 + 1]))
				else:
					idx.append_array(PackedInt32Array([a0, c0 + 1, c0, a0, a0 + 1, c0 + 1]))
		if part_way:                    # (the two ends)
			for end: int in [0, rows.size() - 1]:
				for j5 in segs:
					var p0: int = from + end * wide + j5
					var p1: int = from + end * wide + (2 * segs + 1 - j5)
					var flip: bool = (end == 0) == up
					idx.append_array(PackedInt32Array([p0, p0 + 1, p1, p0 + 1, p1 - 1, p1] if flip else [p0, p1, p0 + 1, p0 + 1, p1, p1 - 1]))
		elif closed:
			for end2: int in [0, rows.size() - 1]:
				var mid := Vector3.ZERO
				for j6 in segs:
					mid += v[from + end2 * wide + j6]
				add(mid / segs, Vector2.ZERO)
				var m: int = v.size() - 1
				for j7 in segs:
					var q0: int = from + end2 * wide + j7
					idx.append_array(PackedInt32Array([m, q0, q0 + 1] if (end2 == 0) == up else [m, q0 + 1, q0]))
		_smooth(from, at, rows.size(), wide)

	## A lock, a strap, a brow: an oval drawn along a line. radii: float or Vector2(along `hint`, across) for each point.
	func tube(pts: PackedVector3Array, radii: Array, segs: int = 6, hint: Vector3 = Vector3.RIGHT) -> void:
		var from: int = v.size()
		var at: int = idx.size()
		var count: int = pts.size()
		var nrm := Vector3.ZERO
		var run := 0.0
		for i in count:
			var t: Vector3 = (pts[mini(i + 1, count - 1)] - pts[maxi(i - 1, 0)]).normalized()
			nrm = hint - t * hint.dot(t) if i == 0 else nrm - t * nrm.dot(t)
			if nrm.length() < 0.001:
				nrm = Vector3.FORWARD - t * Vector3.FORWARD.dot(t)
			nrm = nrm.normalized()
			var bin: Vector3 = t.cross(nrm)
			var r: Vector2 = radii[i] if radii[i] is Vector2 else Vector2(radii[i], radii[i])
			if i > 0:
				run += pts[i].distance_to(pts[i - 1])
			for j in segs + 1:
				var a: float = TAU * j / segs
				add(pts[i] + nrm * cos(a) * r.x + bin * sin(a) * r.y, Vector2(float(j) / segs * PI * (r.x + r.y), run))
		var w: int = segs + 1
		for i2 in count - 1:
			for j2 in segs:
				var a0: int = from + i2 * w + j2
				var c0: int = a0 + w
				idx.append_array(PackedInt32Array([a0, c0, c0 + 1, a0, c0 + 1, a0 + 1]))
		for end: int in [0, count - 1]:
			add(pts[end], Vector2.ZERO)
			var m: int = v.size() - 1
			for j3 in segs:
				var q: int = from + end * w + j3
				idx.append_array(PackedInt32Array([m, q, q + 1] if end == 0 else [m, q + 1, q]))
		_smooth(from, at, count, w)

	func ball(c: Vector3, r: Vector3, basis: Basis = Basis.IDENTITY, segs: int = 12, rings: int = 7, own_uv: bool = false) -> void:
		var from: int = v.size()
		for i in rings + 1:
			var f: float = PI * i / rings
			for j in segs + 1:
				var a: float = TAU * j / segs
				var u := Vector3(sin(f) * sin(a), cos(f), sin(f) * cos(a))
				add(c + basis * (u * r), Vector2(u.x, u.y) if own_uv else Vector2(a * (r.x + r.z) * 0.5, f * r.y))
				n.resize(v.size())
				n[v.size() - 1] = (basis * (u / r)).normalized()
		for i2 in rings:
			for j2 in segs:
				var a0: int = from + i2 * (segs + 1) + j2
				var c0: int = a0 + segs + 1
				idx.append_array(PackedInt32Array([a0, c0 + 1, c0, a0, a0 + 1, c0 + 1]))

	## A sheet of cloth or hair laid over something: grid[i][j] are points, looked at from outside.
	func grid(g: Array, flip: bool = false) -> void:
		var from: int = v.size()
		var at: int = idx.size()
		var w: int = (g[0] as Array).size()
		for i in g.size():
			for j in w:
				var p: Vector3 = g[i][j]
				add(p, Vector2(atan2(p.x, p.z) * 0.1, i * 0.018))
		for i2 in g.size() - 1:
			for j2 in w - 1:
				var a0: int = from + i2 * w + j2
				var c0: int = a0 + w
				idx.append_array(PackedInt32Array([a0, c0, c0 + 1, a0, c0 + 1, a0 + 1] if flip else [a0, c0 + 1, c0, a0, a0 + 1, c0 + 1]))
		_smooth(from, at)

	## A mesh made elsewhere (SdfMesher), moved into place.
	func take(m: ArrayMesh, xf: Transform3D = Transform3D.IDENTITY) -> void:
		var arr: Array = m.surface_get_arrays(0)
		var from: int = v.size()
		var mv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var mn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in mv.size():
			var p: Vector3 = xf * mv[i]
			add(p, Vector2(p.x + p.z, p.y))
			n.append((xf.basis * mn[i]).normalized())
		for k in arr[Mesh.ARRAY_INDEX] as PackedInt32Array:
			idx.append(from + k)

	## What there is to keep of it: plain arrays (reading a finished mesh back would wait on the graphics card), the
	## triangles as triples of numbers so that they can be renumbered in one go (FolkMesh.join).
	func mesh() -> Array:
		var tri := PackedVector3Array()
		tri.resize(idx.size() / 3)
		for i in tri.size():
			tri[i] = Vector3(idx[i * 3], idx[i * 3 + 1], idx[i * 3 + 2])
		# (round numbers pack small: a sixtieth of a millimetre is near enough)
		for i2 in v.size():
			v[i2] = v[i2].snappedf(1.0 / 65536.0)
			n[i2] = n[i2].snappedf(1.0 / 512.0)
			uv[i2] = uv[i2].snappedf(1.0 / 8192.0)
			uv2[i2] = uv2[i2].snappedf(1.0 / 16384.0)
			var c: Color = col[i2]
			col[i2] = Color(snappedf(c.r, 1.0 / 256.0), snappedf(c.g, 1.0 / 256.0), snappedf(c.b, 1.0 / 256.0))
		for i3 in weights.size():
			weights[i3] = snappedf(weights[i3], 1.0 / 256.0)
		return [v, n, uv, uv2, col, bones, weights, tri]


static func grey(k: float) -> Color:
	return Color(k, k, k)


# ================================================================ heads

## What makes one face another. jaw, cheek, chin, brow, ear: 1 is ordinary; nose: [length, width, how far out, tip up].
const HEADS: Dictionary = {
	"man": {"jaw": 1.10, "cheek": 0.96, "chin": 1.10, "brow": 1.0, "ear": 1.0, "nose": [1.05, 1.12, 1.10, 0.0]},
	"broad": {"jaw": 1.22, "cheek": 1.12, "chin": 1.02, "brow": 0.8, "ear": 1.1, "nose": [0.95, 1.50, 1.12, 0.1]},
	"lean": {"jaw": 0.98, "cheek": 0.86, "chin": 1.22, "brow": 0.9, "ear": 1.05, "nose": [1.25, 1.00, 1.45, -0.2]},
	"woman": {"jaw": 0.92, "cheek": 1.0, "chin": 0.95, "brow": 0.0, "ear": 0.85, "nose": [0.92, 0.82, 0.86, 0.35]},
	"round": {"jaw": 1.02, "cheek": 1.14, "chin": 0.86, "brow": 0.0, "ear": 0.85, "nose": [0.85, 1.02, 0.86, 0.45]},
	"long": {"jaw": 0.90, "cheek": 0.90, "chin": 1.12, "brow": 0.2, "ear": 0.9, "nose": [1.12, 0.86, 1.15, 0.0]},
	"old_man": {"jaw": 1.04, "cheek": 0.88, "chin": 1.18, "brow": 1.2, "ear": 1.3, "nose": [1.22, 1.35, 1.35, -0.25]},
	"old_woman": {"jaw": 0.96, "cheek": 0.96, "chin": 1.02, "brow": 0.3, "ear": 1.12, "nose": [1.08, 1.05, 1.12, -0.05]},
	"child": {"jaw": 0.88, "cheek": 1.16, "chin": 0.76, "brow": 0.0, "ear": 1.0, "nose": [0.68, 0.80, 0.66, 0.6]},
}


## Signed distance to a head, in face space (origin in the middle of the skull, looking along +Z).
static func _head_field(p: Vector3, k: Dictionary) -> float:
	var q := Vector3(absf(p.x), p.y, p.z)
	var jaw: float = k["jaw"]
	var cheek: float = k["cheek"]
	var chin: float = k["chin"]
	var nose: Array = k["nose"]
	var chin_y: float = -0.072 - 0.034 * chin
	var d: float = SdfMesher.ellipsoid(p, Vector3(0, 0.043, -0.007), Vector3(0.0985, 0.101, 0.110))
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(p, Vector3(0, -0.026, 0.010), Vector3(0.080 * lerpf(1.0, cheek, 0.6), 0.084, 0.083)), 0.03)
	# the jaw, from under the ear to the point of the chin, and the cheeks over it
	d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(0.058 * jaw, -0.058, 0.002), Vector3(0.012 * jaw, chin_y, 0.054), 0.026, 0.019), 0.032)
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(q, Vector3(0.046, -0.050, 0.052), Vector3(0.030 * cheek, 0.028, 0.030 * cheek)), 0.026)
	# hollows for the eyes, under a brow
	d = -SdfMesher.smin(-d, SdfMesher.ellipsoid(q, Vector3(0.043, -0.023, 0.110), Vector3(0.030, 0.019, 0.022)), 0.014)
	if float(k["brow"]) > 0.0:
		d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(0.012, 0.006, 0.094), Vector3(0.056, 0.008, 0.078), 0.0062 * float(k["brow"]), 0.004), 0.014)
	# the nose: bridge, tip, wings
	var ny: float = -0.030 - 0.026 * float(nose[0])
	var nz: float = 0.0915 + 0.013 * float(nose[2])
	d = SdfMesher.smin(d, SdfMesher.cone(p, Vector3(0, -0.012, 0.0905), Vector3(0, ny + 0.004, nz), 0.0045, 0.0068 * float(nose[1])), 0.010)
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(p, Vector3(0, ny + 0.003 * float(nose[3]), nz + 0.001), Vector3(0.0086 * float(nose[1]), 0.0076, 0.0086)), 0.006)
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(q, Vector3(0.0082 * float(nose[1]), ny - 0.003, nz - 0.0075), Vector3(0.0058 * float(nose[1]), 0.0052, 0.0072)), 0.005)
	# the ears, cupped
	var e: float = k["ear"]
	var ear: float = SdfMesher.ellipsoid(q, Vector3(0.0985, -0.018, -0.010), Vector3(0.0105, 0.0285 * e, 0.0185 * e))
	ear = maxf(ear, -SdfMesher.ellipsoid(q, Vector3(0.1095, -0.014, -0.006), Vector3(0.0085, 0.018 * e, 0.011 * e)))
	return SdfMesher.smin(d, ear, 0.008)


## How far out the face is at (x, y).
static func face_z(k: Dictionary, x: float, y: float) -> float:
	var lo := 0.0
	var hi := 0.16
	for i in 16:
		var m: float = (lo + hi) * 0.5
		if _head_field(Vector3(x, y, m), k) < 0.0:
			lo = m
		else:
			hi = m
	return lo


## ...and how far out the skull is along a direction from its middle, without the ears.
static func _reach(k: Dictionary, from: Vector3, dir: Vector3) -> float:
	var lo := 0.0
	var hi := 0.20
	for i in 11:
		var m: float = (lo + hi) * 0.5
		if _head_field(from + dir * m, k) < 0.0:
			lo = m
		else:
			hi = m
	return lo


static func _solid(id: String, field: Callable, box: AABB, cell: float) -> ArrayMesh:
	return SdfMesher.cached("folk_" + id, str(hash([_key(), box, cell])), func() -> ArrayMesh: return SdfMesher.mesh(field, box, cell))


static var _hash := ""
static func _key() -> String:
	if _hash == "":
		var me: String = FileAccess.get_file_as_string("res://scripts/gen/folk_mesh.gd")
		_hash = str(hash(me.get_slice("# ==== solids" + " end", 0).get_slice("# ====" + "============================================================ heads", 1) + FileAccess.get_file_as_string("res://scripts/gen/sdf_mesher.gd")))
	return _hash


static func skull(kind: String) -> ArrayMesh:
	return _solid("head_" + kind, _head_field.bind(HEADS[kind]), AABB(Vector3(-0.122, -0.132, -0.128), Vector3(0.244, 0.288, 0.252)), 0.0094)


## A hand, relaxed or closed, in the arm's own space with the wrist at the origin, hanging down -Y; the thumb is forward.
static func _hand_field(p: Vector3, sx: float, closed: bool) -> float:
	var q := Vector3(p.x * sx, p.y, p.z) / 1.36
	var d: float = SdfMesher.cone(q, Vector3(0, 0.020, 0), Vector3(0, -0.024, 0.002), 0.0195, 0.017)
	if closed:
		d = SdfMesher.smin(d, SdfMesher.ellipsoid(q, Vector3(-0.003, -0.048, 0.004), Vector3(0.016, 0.026, 0.026)), 0.012)
		for f in 4:
			var z: float = -0.010 + 0.0095 * f
			d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(0.006, -0.069, z), Vector3(-0.016, -0.074, z), 0.0074, 0.0066), 0.005)
			d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(-0.016, -0.074, z), Vector3(-0.019, -0.052, z), 0.0066, 0.0058), 0.004)
		d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(-0.002, -0.030, 0.024), Vector3(-0.016, -0.048, 0.028), 0.0085, 0.0075), 0.008)
		d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(-0.016, -0.048, 0.028), Vector3(-0.024, -0.062, 0.014), 0.0075, 0.006), 0.004)
		return d * 1.36
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(q, Vector3(-0.002, -0.046, 0.004), Vector3(0.012, 0.030, 0.025)), 0.012)
	for f2 in 4:
		var a := Vector3(-0.002, -0.068, -0.0100 + 0.0098 * f2)
		var l: float = [0.038, 0.049, 0.048, 0.041][f2]
		var mid: Vector3 = a + Vector3(-0.006, -l * 0.55, 0.0006 * f2)
		d = SdfMesher.smin(d, SdfMesher.cone(q, a, mid, 0.0066, 0.0058), 0.005)
		d = SdfMesher.smin(d, SdfMesher.cone(q, mid, mid + Vector3(-0.015, -l * 0.40, 0.001), 0.0058, 0.0048), 0.004)
	d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(-0.003, -0.030, 0.022), Vector3(-0.009, -0.054, 0.038), 0.0086, 0.0072), 0.010)
	d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(-0.009, -0.054, 0.038), Vector3(-0.015, -0.076, 0.041), 0.0072, 0.0057), 0.004)
	return d * 1.36


## A boot's foot with the ankle at the origin and the ground at -ANKLE.
static func _foot_field(p: Vector3) -> float:
	var q := Vector3(p.x, p.y + 0.004, p.z)
	var d: float = SdfMesher.cone(q, Vector3(0, 0.055, -0.006), Vector3(0, -0.030, -0.004), 0.044, 0.041)
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(q, Vector3(0, -0.044, -0.022), Vector3(0.039, 0.042, 0.046)), 0.02)
	d = SdfMesher.smin(d, SdfMesher.cone(q, Vector3(0, -0.034, 0.012), Vector3(0.003, -0.053, 0.112), 0.040, 0.030), 0.02)
	d = SdfMesher.smin(d, SdfMesher.ellipsoid(q, Vector3(0.002, -0.054, 0.136), Vector3(0.040, 0.027, 0.042)), 0.02)
	# the sole: the same print, a little wider, flat on the ground
	var r := Vector3(p.x, maxf(p.y, -ANKLE + 0.020) + 0.004, p.z)
	var print: float = SdfMesher.cone(r, Vector3(0, -0.034, 0.012), Vector3(0.003, -0.053, 0.112), 0.040, 0.030)
	print = minf(print, SdfMesher.ellipsoid(r, Vector3(0, -0.044, -0.022), Vector3(0.039, 0.042, 0.046)))
	print = minf(print, SdfMesher.ellipsoid(r, Vector3(0.002, -0.054, 0.136), Vector3(0.040, 0.027, 0.042)))
	return minf(maxf(d, -(p.y + ANKLE - 0.012)), maxf(print - 0.0045, absf(p.y + ANKLE - 0.0100) - 0.0100))
# ==== solids end


# ================================================================ the face

static func _head_sheet(slot: int, ink: float = OUT) -> Sheet:
	return Sheet.new(slot, HEAD, ink)


static func head(kind: String) -> Array:
	return part("head_" + kind, func() -> Array:
		var k: Dictionary = HEADS[kind]
		var s := _head_sheet(SKIN)
		var old: bool = kind.begins_with("old")
		# warmth in the cheeks, the nose and the ears
		s.tint = func(p: Vector3) -> Color:
			var q := Vector3(absf(p.x), p.y, p.z)
			var warm: float = 0.75 * (1.0 - smoothstep(0.012, 0.036, q.distance_to(Vector3(0.056, -0.048, 0.072))))
			warm = maxf(warm, 0.45 * (1.0 - smoothstep(0.006, 0.020, q.distance_to(Vector3(0, -0.055, 0.108)))))
			warm = maxf(warm, 0.5 * smoothstep(0.099, 0.106, q.x))
			var hollow: float = 0.10 * (1.0 - smoothstep(0.010, 0.032, Vector2(q.x - 0.043, q.y + 0.016).length())) if q.z > 0.05 else 0.0
			return Color(1.0, 1.0 - 0.20 * warm, 1.0 - 0.22 * warm) * (1.0 - hollow)
		s.take(skull(kind))
		for i in s.v.size():            # (a fine line round the nose, not a heavy one)
			var at: float = Vector2(s.v[i].x, (s.v[i].y + 0.050) * 0.8).length()
			if s.v[i].z > 0.08 and at < 0.030:
				s.uv2[i].y = lerpf(0.0012, OUT, smoothstep(0.014, 0.030, at))
		if old:         # lines: across the forehead, beside the eyes, from the nose down past the mouth
			s.use(SKIN, 0.0, Color(0.76, 0.62, 0.58))
			for y: float in [0.034, 0.050]:
				var l := PackedVector3Array()
				for i in 7:
					var x: float = lerpf(-0.040, 0.040, i / 6.0)
					var yy: float = y + 0.003 * cos(x * 60.0)
					l.append(Vector3(x, yy, face_z(k, x, yy) - 0.0002))
				s.tube(l, MeshKit.taper(7, Vector2(0.0006, 0.0006), Vector2(0.0015, 0.0011), 0.5, 0.0003), 4)
			for sx: float in [-1.0, 1.0]:
				var fold := PackedVector3Array()
				for i2 in 6:
					var t: float = i2 / 5.0
					var p := Vector2(sx * lerpf(0.0165, 0.034, sin(t * 1.5)), lerpf(-0.055, -0.091, t))
					fold.append(Vector3(p.x, p.y, face_z(k, p.x, p.y) - 0.0002))
				s.tube(fold, MeshKit.taper(6, Vector2(0.0006, 0.0006), Vector2(0.0018, 0.0013), 0.4, 0.0003), 4)
				for j in 2:
					var a := Vector2(sx * 0.0655, -0.020 - j * 0.010)
					var b := Vector2(sx * 0.0755, -0.016 - j * 0.017)
					s.tube(PackedVector3Array([Vector3(a.x, a.y, face_z(k, a.x, a.y)), Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, face_z(k, (a.x + b.x) * 0.5, (a.y + b.y) * 0.5)), Vector3(b.x, b.y, face_z(k, b.x, b.y))]), [0.0004, 0.0011, 0.0003], 4)
		return s.mesh())


## Eyes, lashes, brows and mouth. eye: "wide" (women), "narrow" (men), "big" (children), "old".
## brow: "thin", "thick", "bushy", "raised"; mouth: "smile", "firm", "wry", "small".
static func features(kind: String, eye: String, brow: String, mouth: String) -> Array:
	return part("face_%s_%s_%s_%s" % [kind, eye, brow, mouth], func() -> Array:
		var k: Dictionary = HEADS[kind]
		var s := _head_sheet(EYE, 0.0)
		var size: Vector2 = {"wide": Vector2(0.0215, 0.0195), "narrow": Vector2(0.0195, 0.0158), "big": Vector2(0.0232, 0.0222), "old": Vector2(0.0182, 0.0142)}[eye]
		var ex: float = 0.0445 if eye == "big" else 0.0425
		var ey: float = -0.028 if eye == "big" else -0.023
		for sx: float in [1.0, -1.0]:
			var turn := Basis.from_euler(Vector3(-0.04, sx * 0.40, sx * (0.05 if eye != "old" else -0.06)))
			# (the ball is set so that it just stands out of its hollow all the way round)
			var c := Vector3(sx * ex, ey, face_z(k, sx * ex, ey) - 0.0012)
			s.use(EYE, 0.0, Color(1.0 if sx > 0.0 else 0.0, 0, 0))
			s.ball(c, Vector3(size.x, size.y, 0.0075), turn, 16, 10, true)
			# the lashes along the upper lid, and the lid's own edge
			var strong: float = {"wide": 1.0, "narrow": 0.62, "big": 0.95, "old": 0.55}[eye]
			var l := PackedVector3Array()
			var lr: Array = []
			for i in 9:
				var u: float = lerpf(-1.0, 1.0, i / 8.0)
				l.append(c + turn * Vector3(sx * u * size.x * 1.02, size.y * 0.90 * sqrt(1.0 - u * u * 0.92) - 0.0008, 0.0068 - u * u * 0.0042))
				lr.append(lerpf(0.0010, 0.0032, smoothstep(-1.0, 0.6, u)) * strong)
			if eye == "wide" or eye == "big":
				l.append(c + turn * Vector3(sx * size.x * 1.22, size.y * 0.52, 0.0008))
				lr.append(0.0005)
			s.use(INK, 0.0, Color(1, 1, 1))
			s.tube(l, lr, 5, Vector3.BACK)
			# the lower lid: a soft line
			var ll := PackedVector3Array()
			for i2 in 7:
				var u2: float = lerpf(-0.85, 0.9, i2 / 6.0)
				ll.append(c + turn * Vector3(sx * u2 * size.x, -size.y * 0.95 * sqrt(1.0 - u2 * u2 * 0.9), 0.0050 - u2 * u2 * 0.0036))
			s.use(SKIN, 0.0, Color(0.72, 0.55, 0.50))
			s.tube(ll, MeshKit.taper(7, Vector2(0.0005, 0.0005), Vector2(0.0013, 0.0012), 0.55, 0.0003), 4)
			if eye == "old":          # and what has gathered under it
				var bag := PackedVector3Array()
				for i3 in 6:
					var u3: float = lerpf(-0.8, 0.8, i3 / 5.0)
					var bp := Vector2(sx * (ex + u3 * 0.017), ey - 0.0225 + u3 * u3 * 0.005)
					bag.append(Vector3(bp.x, bp.y, face_z(k, bp.x, bp.y) - 0.0002))
				s.use(SKIN, 0.0, Color(0.80, 0.66, 0.62))
				s.tube(bag, MeshKit.taper(6, Vector2(0.0005, 0.0005), Vector2(0.0014, 0.0010), 0.5, 0.0003), 4)
			# brows
			var by: float = ey + {"wide": 0.041, "narrow": 0.034, "big": 0.047, "old": 0.034}[eye] + (0.005 if brow == "raised" else 0.0)
			var bp2 := PackedVector3Array()
			for e: Array in [[0.016, -0.002], [0.030, 0.0025], [0.046, 0.0055], [0.060, 0.0035], [0.071, -0.0045]]:
				var q := Vector2(sx * float(e[0]), by + float(e[1]) * (1.4 if brow == "raised" else 1.0))
				bp2.append(Vector3(q.x, q.y, face_z(k, q.x, q.y) + 0.0002))
			var thick: float = {"thin": 0.70, "raised": 0.80, "thick": 1.30, "bushy": 1.75}[brow]
			s.use(HAIR, 0.0, grey(0.86 if brow == "bushy" else 0.66))
			s.tube(bp2, [Vector2(0.0018, 0.0030 * thick), Vector2(0.0021, 0.0035 * thick), Vector2(0.0020, 0.0032 * thick), Vector2(0.0016, 0.0024 * thick), 0.0006], 6, Vector3.BACK)
			if brow == "bushy":
				for h in 4:
					var hp: Vector3 = bp2[h] + Vector3(0, 0.002, 0.001)
					s.tube(PackedVector3Array([hp, hp + Vector3(sx * 0.005, 0.004, 0.003), hp + Vector3(sx * 0.013, 0.002 + 0.002 * (h % 2), 0.002)]), [0.0022, 0.0019, 0.0004], 5)
		# the mouth: a dark line between two lips, and room for it to open (UV.y > 0 goes down with the jaw)
		var my: float = -0.0865 if kind != "child" else -0.0805
		var half: float = {"smile": 0.021, "firm": 0.020, "wry": 0.020, "small": 0.0155}[mouth]
		var curve: float = {"smile": 0.0048, "firm": 0.0002, "wry": 0.0020, "small": 0.0022}[mouth]
		var full: float = {"wide": 1.0, "narrow": 0.72, "big": 0.8, "old": 0.62}[eye]
		var upper := PackedVector3Array()
		var lower := PackedVector3Array()
		var ur: Array = []
		var lo_r: Array = []
		for i4 in 9:
			var u4: float = lerpf(-1.0, 1.0, i4 / 8.0)
			var x4: float = u4 * half
			var y4: float = my + curve * u4 * u4 + (0.0030 * u4 if mouth == "wry" else 0.0)
			var z4: float = face_z(k, x4, y4)
			upper.append(Vector3(x4, y4 + 0.0008, z4 + 0.0002))
			ur.append(Vector2(0.0011, lerpf(0.0021 * full, 0.0008, u4 * u4)))
			lower.append(Vector3(x4 * 0.82, y4 - 0.0040 * full * (1.0 - u4 * u4) - 0.0006, face_z(k, x4 * 0.82, y4 - 0.004) + 0.0001))
			lo_r.append(Vector2(0.0014, lerpf(0.0025 * full, 0.0006, u4 * u4)))
		var mark: int = s.v.size()
		s.use(LIP, 0.0, Color(0.30, 0.16, 0.16))
		s.tube(upper, ur, 6, Vector3.BACK)
		_flat(s, mark, 0.0)
		mark = s.v.size()
		s.tube(upper, ur, 6, Vector3.BACK)           # the dark of the mouth: its lower half comes down
		for i5 in range(mark, s.v.size()):
			s.uv[i5] = Vector2(0, 0.95 if s.v[i5].y < upper[clampi((i5 - mark) / 7, 0, 8)].y else 0.0)
			s.v[i5].z -= 0.0006
		mark = s.v.size()
		s.use(LIP, 0.0)
		s.tube(lower, lo_r, 6, Vector3.BACK)
		_flat(s, mark, 1.0)
		return s.mesh())


static func _flat(s: Sheet, from: int, y: float) -> void:
	for i in range(from, s.uv.size()):
		s.uv[i] = Vector2(0, y)


# ================================================================ hair

## Skulls differ less than faces: hair is cut for one of three.
static func _like(face: String) -> String:
	return "child" if face == "child" else "man" if face in ["man", "broad", "lean", "old_man"] else "woman"


const SKULL_C := Vector3(0, 0.030, -0.008)

## A point over the scalp. th: bearing from the face toward +X; ph: up from level. push: out from the skin.
static func _scalp(k: Dictionary, th: float, ph: float, push: float = 0.0) -> Vector3:
	var dir := Vector3(cos(ph) * sin(th), sin(ph), cos(ph) * cos(th))
	var from: Vector3 = SKULL_C
	# (the ears do not count: hair lies over the head as if they were not there)
	var r := Vector3(0.0985, 0.112, 0.112)
	var smooth: float = 1.0 / sqrt(pow(dir.x / r.x, 2.0) + pow(dir.y / r.y, 2.0) + pow(dir.z / r.z, 2.0))
	if ph > -0.10 or cos(th) < 0.35:
		return from + dir * (smooth + push)
	return from + dir * (_reach(k, from, dir) + push)


static func _key_at(th: float, keys: Array) -> float:
	var a: float = absf(wrapf(th, -PI, PI))
	for i in keys.size() - 1:
		if a <= float(keys[i + 1][0]):
			return lerpf(keys[i][1], keys[i + 1][1], smoothstep(0.0, 1.0, (a - float(keys[i][0])) / (float(keys[i + 1][0]) - float(keys[i][0]))))
	return keys[keys.size() - 1][1]


# where hair ends, by bearing: over the forehead, in front of the ear, round it, down to the nape
const LINE_M := [[0.0, 0.52], [0.55, 0.48], [0.85, 0.40], [1.12, 0.05], [1.32, -0.12], [1.48, 0.16], [1.85, 0.10], [2.15, -0.46], [PI, -0.68]]
const LINE_F := [[0.0, 0.46], [0.5, 0.42], [0.90, 0.28], [1.15, 0.02], [1.34, -0.10], [1.48, 0.06], [1.72, -0.06], [2.00, -0.56], [2.40, -0.82], [PI, -0.88]]
const LINE_TOP := [[0.0, 0.80], [0.9, 0.62], [1.25, 0.20], [1.6, 0.12], [2.0, -0.20], [PI, -0.52]]


## The mass of the hair as one shell over the skull. ridge: how deep the locks are combed into it; sweep: (th, ph) -> phase.
static func _cap(s: Sheet, k: Dictionary, line: Array, thick: float, ridge: float, sweep: Callable, segs: int = 40) -> void:
	var steps: Array = [[0.0, 1.0], [0.16, 1.0], [0.32, 1.0], [0.48, 1.0], [0.62, 1.0], [0.75, 0.96], [0.86, 0.86], [0.94, 0.62], [1.0, -0.12], [1.0, -0.5]]
	var g: Array = []
	for e: Array in steps:
		var row: Array = []
		for j in segs + 1:
			var th: float = TAU * j / segs - PI
			var end: float = _key_at(th, line)
			var ph: float = lerpf(PI * 0.5, end, float(e[0]))
			var r: float = 1.0 + ridge * sin(float(sweep.call(th, ph))) * smoothstep(0.02, 0.3, float(e[0]))
			row.append(_scalp(k, th, ph, thick * float(e[1]) * r if float(e[1]) > 0.0 else thick * float(e[1])))
		g.append(row)
	s.grid(g)


static func _lock(s: Sheet, pts: PackedVector3Array, root: Vector2, mid: Vector2, hint: Vector3, peak: float = 0.35, shade: float = 1.0) -> void:
	s.plain = grey(shade)
	s.tube(pts, MeshKit.taper(pts.size(), root, mid, peak, 0.0012), 6, hint)


static func _hang(p: Vector3) -> Array:         # long hair: the head carries the top of it, the back the rest
	var w: float = smoothstep(-0.09, -0.27, p.y) * 0.85
	return [HEAD, 1.0 - w, CHEST, w]


## hat: true if something is worn over it (then nothing stands up on top).
static func hair(style: String, face: String, hat: bool) -> Array:
	var kind: String = _like(face)
	return part("hair_%s_%s_%s" % [style, kind, hat], func() -> Array:
		var k: Dictionary = HEADS[kind]
		var s := Sheet.new(HAIR, _hang, FINE + 0.001)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(style)
		var flat: float = 0.45 if hat else 1.0
		var back := func(th: float, ph: float) -> float: return th * 15.0 + ph * 2.0
		match style:
			"bald":
				pass
			"fringe":                       # what is left round the back and sides
				var g: Array = []
				for e: Array in [[1.0, -0.3], [0.93, 0.55], [0.75, 1.0], [0.5, 1.1], [0.25, 0.9], [0.06, 0.5], [0.0, -0.3]]:
					var row: Array = []
					for j in 33:
						var th: float = lerpf(1.10, TAU - 1.10, j / 32.0)
						var edge: float = smoothstep(0.0, 0.10, minf(j / 32.0, 1.0 - j / 32.0))
						var lo: float = _key_at(th, LINE_M)
						row.append(_scalp(k, th, lerpf(lo, lerpf(0.42, 0.50, sin(th * 9.0) * 0.5 + 0.5), float(e[0])), 0.016 * float(e[1]) * lerpf(0.3, 1.0, edge) * (1.0 + 0.30 * sin(th * 22.0))))
					g.append(row)
				s.grid(g, false)
				for i in 13:
					var th2: float = lerpf(1.35, TAU - 1.35, i / 12.0)
					var dir := Vector3(sin(th2), 0, cos(th2))
					_lock(s, MeshKit.bezier(_scalp(k, th2, 0.34, 0.004), _scalp(k, th2, 0.18, 0.024), _scalp(k, th2, -0.10, 0.028), _scalp(k, th2, -0.36, 0.022 + 0.008 * rng.randf()) + dir * 0.006, 5), Vector2(0.007, 0.006), Vector2(0.013, 0.009), Vector3(cos(th2), 0, -sin(th2)), 0.45, rng.randf_range(0.86, 1.10))
			"short", "crop", "swept":
				_cap(s, k, LINE_M, 0.010 if style == "crop" else 0.017 * flat + 0.004, 0.10 if style == "crop" else 0.22, func(th: float, ph: float) -> float: return th * 13.0 + ph * 5.0)
				if style != "crop":
					# the front: thick locks thrown over from a parting
					var part_at: float = -0.45
					for th3: float in [-0.95, -0.72, -0.50, -0.28, -0.05, 0.18, 0.40, 0.62, 0.84, 1.02]:
						var away: float = th3 - part_at
						var lift: float = (0.034 if style == "swept" else 0.026) * flat
						if hat:
							continue
						var low: float = _key_at(th3, LINE_M) + (0.10 if style == "swept" else -0.10)
						_lock(s, MeshKit.bezier(_scalp(k, part_at + away * 0.35, 1.25, 0.008), _scalp(k, part_at + away * 0.7, 1.0, lift), _scalp(k, th3 - signf(away) * 0.05, low + 0.28, lift + 0.004), _scalp(k, th3 + signf(away) * 0.20, low, 0.006), 6), Vector2(0.012, 0.007), Vector2(0.018, 0.009), Vector3(cos(th3), 0, -sin(th3)), 0.45, rng.randf_range(0.88, 1.10))
					for sx: float in [-1.0, 1.0]:      # in front of the ears, and over the nape
						_lock(s, MeshKit.bezier(_scalp(k, sx * 1.16, 0.42, 0.010), _scalp(k, sx * 1.20, 0.22, 0.014), _scalp(k, sx * 1.24, 0.04, 0.010), _scalp(k, sx * 1.24, -0.16, 0.002), 5), Vector2(0.010, 0.006), Vector2(0.011, 0.006), Vector3(0, 0, 1), 0.3, 0.95)
					for i2 in 9:
						var th4: float = lerpf(1.95, TAU - 1.95, i2 / 8.0)
						_lock(s, MeshKit.bezier(_scalp(k, th4, 0.30, 0.012), _scalp(k, th4, 0.02, 0.026), _scalp(k, th4 + 0.05, -0.28, 0.022), _scalp(k, th4 + 0.08, -0.54, 0.012 + 0.008 * rng.randf()), 5), Vector2(0.012, 0.007), Vector2(0.018, 0.009), Vector3(cos(th4), 0, -sin(th4)), 0.4, rng.randf_range(0.88, 1.08))
			"mop":                          # a child's, cut round a bowl some time ago
				_cap(s, k, LINE_M, 0.020 * flat + 0.003, 0.20, func(th: float, ph: float) -> float: return th * 11.0)
				for i3 in 24:
					var th5: float = TAU * (i3 + 0.5 * rng.randf()) / 24.0 - PI
					if absf(th5) > 1.30 and absf(th5) < 1.62:
						continue
					var low2: float = (0.24 if absf(th5) < 1.0 else 0.0 if absf(th5) < 1.4 else lerpf(-0.10, -0.50, smoothstep(1.7, 2.4, absf(th5)))) + rng.randf_range(-0.07, 0.07)
					var curl: float = rng.randf_range(-0.16, 0.16)
					_lock(s, MeshKit.bezier(_scalp(k, th5 * 0.9, 0.62 if hat else 1.18, 0.010), _scalp(k, th5, 0.55 if hat else 0.88, 0.032 * flat), _scalp(k, th5 + curl * 0.4, low2 + 0.26, 0.026), _scalp(k, th5 + curl, low2, 0.013 + 0.012 * rng.randf()), 6), Vector2(0.011, 0.007), Vector2(0.018, 0.010), Vector3(cos(th5), 0, -sin(th5)), 0.45, rng.randf_range(0.86, 1.12))
			"curly", "curls":
				_cap(s, k, LINE_F if style == "curls" else LINE_M, 0.020 * flat, 0.12, func(th: float, ph: float) -> float: return th * 9.0 + sin(ph * 14.0) * 2.0)
				var many: int = 74 if style == "curls" else 58
				for i4 in many:                  # springs of it, all over
					var ph6: float = asin(lerpf(-0.42, 0.985, fposmod(i4 * 0.7548776 + 0.05, 1.0)))
					var th6: float = fposmod(i4 * 2.39996, TAU) - PI
					var edge2: float = _key_at(th6, LINE_F if style == "curls" else LINE_M)
					if ph6 < edge2 - 0.02 or hat and ph6 > 0.52:
						continue
					var c: Vector3 = _scalp(k, th6, ph6, 0.020 * flat + 0.004)
					var out: Vector3 = (c - SKULL_C).normalized()
					_coil(s, c, out, rng.randf_range(0.0125, 0.0165) * (0.8 if hat else 1.0), 1.3, 0.0075, rng, rng.randf_range(0.84, 1.14))
				if style == "curls":              # ...and down to the shoulders
					for i5 in 20:
						var th7: float = lerpf(1.30, TAU - 1.30, i5 / 19.0)
						var c2: Vector3 = _scalp(k, th7, -0.10, 0.016)
						var dir2 := Vector3(sin(th7), 0, cos(th7))
						_ringlet(s, c2, dir2, rng.randf_range(0.13, 0.20), 0.013, 3.0, rng, rng.randf_range(0.84, 1.12))
			"bun", "topknot":
				_cap(s, k, LINE_F, 0.013, 0.16, func(th: float, ph: float) -> float: return absf(wrapf(th, -PI, PI)) * 3.0 + ph * 16.0)
				_part_front(s, k, rng, hat)
				var at: Vector3 = _scalp(k, PI, 0.22 if style == "bun" else 1.05, 0.034)
				if hat:
					at = _scalp(k, PI, -0.18, 0.030)
				var axis: Vector3 = (at - SKULL_C).normalized()
				_knot(s, at, axis, 0.040, rng)
			"long", "wavy", "bob":
				_cap(s, k, LINE_F, 0.015 * flat + 0.003, 0.18, back)
				_part_front(s, k, rng, hat)
				var total: int = 22 if style != "bob" else 20
				for i6 in total:
					var u: float = (i6 + 0.5) / total
					var th8: float = lerpf(1.22, TAU - 1.22, u)
					var behind: float = clampf(-cos(th8), 0.0, 1.0)
					var long: float = {"long": lerpf(0.26, 0.42, behind), "wavy": lerpf(0.20, 0.31, behind), "bob": lerpf(0.105, 0.125, behind)}[style] + rng.randf_range(-0.02, 0.025)
					var dir3 := Vector3(sin(th8), 0, cos(th8))
					var a: Vector3 = _scalp(k, th8, 0.42, 0.006)
					var over: Vector3 = _scalp(k, th8, -0.02, 0.026)
					var ends: Vector3 = over + Vector3(0, -long, 0) + dir3 * (0.012 + 0.030 * behind + (-0.050 * behind - 0.022 if style == "bob" else 0.0))
					ends.x *= lerpf(1.0, 0.80, behind)
					var pts := MeshKit.bezier(a, _scalp(k, th8, 0.24, 0.030), over + Vector3(0, -long * 0.35, 0) + dir3 * 0.010, ends, 10)
					if style != "bob":
						for w in pts.size():
							var t2: float = float(w) / (pts.size() - 1)
							pts[w] += (Vector3(cos(th8), 0, -sin(th8)) * sin(t2 * (9.0 if style == "wavy" else 5.0) + i6 * 1.7) + dir3 * 0.6 * cos(t2 * 8.0 + i6)) * (0.012 if style == "wavy" else 0.006) * smoothstep(0.2, 0.7, t2)
					_lock(s, pts, Vector2(0.013, 0.008), Vector2(0.023, 0.013), Vector3(cos(th8), 0, -sin(th8)), 0.55, rng.randf_range(0.84, 1.10))
			"tail", "braid", "side_braid", "pigtails":
				_cap(s, k, LINE_F, 0.014, 0.16, func(th: float, ph: float) -> float: return absf(wrapf(th, -PI, PI)) * 4.0 + ph * 15.0)
				_part_front(s, k, rng, hat)
				if style == "tail":
					var root: Vector3 = _scalp(k, PI, 0.42 if not hat else -0.10, 0.012)
					s.use(TRIM, FINE)
					s.tube(PackedVector3Array([root + Vector3(0, 0.004, 0.008), root + Vector3(0, 0.004, -0.014)]), [0.017, 0.015], 9)
					s.use(HAIR, FINE + 0.001)
					for i7 in 8:
						var f: float = TAU * i7 / 8.0
						var o := Vector3(cos(f), 0, sin(f)) * 0.018
						_lock(s, MeshKit.bezier(root + o * 0.3, root + Vector3(0, 0.012, -0.050) + o, root + Vector3(0, -0.13, -0.075) + o * 1.5, root + Vector3(o.x * 0.9, -0.30 - 0.04 * rng.randf(), -0.035 + o.z * 0.7), 9), Vector2(0.008, 0.008), Vector2(0.016, 0.013), Vector3.RIGHT, 0.5, rng.randf_range(0.86, 1.10))
				elif style == "pigtails":
					for sx3: float in [-1.0, 1.0]:
						var root2: Vector3 = _scalp(k, sx3 * 2.0, 0.02, 0.012)
						var out3: Vector3 = Vector3(sx3 * 0.9, 0.1, -0.35).normalized()
						s.use(TRIM, FINE)
						s.ball(root2 + out3 * 0.008, Vector3(0.015, 0.015, 0.015), Basis.IDENTITY, 9, 6)
						s.use(HAIR, FINE + 0.001)
						for i8 in 6:
							var f2: float = TAU * i8 / 6.0
							var o2 := Vector3(cos(f2) * 0.8, sin(f2) * 0.4, sin(f2)) * 0.019
							_lock(s, MeshKit.bezier(root2 + o2 * 0.3, root2 + out3 * 0.050 + Vector3(0, 0.012, 0) + o2, root2 + out3 * 0.062 + Vector3(0, -0.055, 0) + o2 * 1.5, root2 + out3 * 0.050 + Vector3(0, -0.125 - 0.02 * rng.randf(), 0) + o2, 7), Vector2(0.006, 0.006), Vector2(0.013, 0.012), Vector3(0, 0, 1), 0.5, rng.randf_range(0.86, 1.12))
				else:
					var line: PackedVector3Array
					if style == "braid":
						line = MeshKit.bezier(_scalp(k, PI, -0.12, 0.012), _scalp(k, PI, -0.40, 0.045), Vector3(0, -0.24, -0.135), Vector3(0.01, -0.44, -0.128), 26)
					else:                 # forward over one shoulder
						line = MeshKit.bezier(_scalp(k, 2.30, -0.20, 0.012), Vector3(0.150, -0.13, -0.050), Vector3(0.128, -0.170, 0.140), Vector3(0.082, -0.425, 0.152), 26)
					_plait(s, line, 0.021)
		return s.mesh())


## The front of long hair: swept off a parting, down over the temples and back behind the ears.
static func _part_front(s: Sheet, k: Dictionary, rng: RandomNumberGenerator, hat: bool) -> void:
	var at: float = rng.randf_range(-0.30, 0.30)
	for sx: float in [-1.0, 1.0]:
		for i in 7:
			var t: float = i / 6.0
			var from: float = at * (1.0 - 0.7 * t)
			# the first ones cross the forehead low, the last ones go straight back over the crown
			var th: float = sx * lerpf(1.16, 1.30, t)
			var low: float = lerpf(-0.02, 0.62, t)
			var lift: float = 0.012 if hat else lerpf(0.020, 0.026, t)
			var top: float = (0.62 if hat else lerpf(0.72, 1.20, t))
			_lock(s, MeshKit.bezier(_scalp(k, from + sx * 0.03, top, 0.008), _scalp(k, lerpf(from, th, 0.38), lerpf(0.60, 1.0, t), lift), _scalp(k, lerpf(from, th, 0.82), low + 0.34 * (1.0 - t) + 0.06, lift), _scalp(k, th + sx * 0.42 * (0.3 + t), low - 0.10, 0.012), 7), Vector2(0.011, 0.007), Vector2(0.021, 0.010), Vector3(0, 0.8, -0.5), 0.45, rng.randf_range(0.88, 1.10))
		# one that got away, in front of the ear
		_lock(s, MeshKit.bezier(_scalp(k, sx * 1.02, 0.36, 0.014), _scalp(k, sx * 1.12, 0.12, 0.026), _scalp(k, sx * 1.08, -0.18, 0.020), _scalp(k, sx * 1.02, -0.52, 0.020), 7), Vector2(0.006, 0.004), Vector2(0.0085, 0.0055), Vector3(0, 0, 1), 0.3, 1.05)


## One springy curl standing on the scalp.
static func _coil(s: Sheet, c: Vector3, out: Vector3, r: float, turns: float, thick: float, rng: RandomNumberGenerator, shade: float) -> void:
	var side: Vector3 = out.cross(Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5)).normalized()
	var other: Vector3 = out.cross(side)
	var pts := PackedVector3Array()
	var ph: float = rng.randf() * TAU
	for i in 9:
		var t: float = i / 8.0
		var a: float = ph + t * turns * TAU
		pts.append(c + (side * cos(a) + other * sin(a)) * r * (1.0 - 0.45 * t) + out * (0.016 * t - 0.004))
	_lock(s, pts, Vector2(thick * 0.8, thick * 0.8), Vector2(thick, thick), out, 0.6, shade)


static func _ringlet(s: Sheet, c: Vector3, dir: Vector3, long: float, r: float, turns: float, rng: RandomNumberGenerator, shade: float) -> void:
	var side := Vector3(dir.z, 0, -dir.x)
	var pts := PackedVector3Array()
	var ph: float = rng.randf() * TAU
	for i in 17:
		var t: float = i / 16.0
		var a: float = ph + t * turns * TAU
		pts.append(c + Vector3(0, -long * t, 0) + dir * (0.018 * sin(t * PI) + 0.004) + (side * cos(a) + dir * sin(a)) * r * smoothstep(0.0, 0.2, t))
	_lock(s, pts, Vector2(0.009, 0.009), Vector2(0.0115, 0.0115), dir, 0.6, shade)


## Hair wound up on itself.
static func _knot(s: Sheet, at: Vector3, axis: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	var side: Vector3 = axis.cross(Vector3.RIGHT if absf(axis.x) < 0.8 else Vector3.UP).normalized()
	var up: Vector3 = axis.cross(side)
	s.plain = grey(0.86)
	s.ball(at, Vector3(r * 0.86, r * 0.62, r * 0.86), Basis(side, axis, side.cross(axis)), 12, 7)
	for turn in 3:
		var pts := PackedVector3Array()
		for i in 15:
			var t: float = i / 14.0
			var a: float = turn * 2.1 + t * TAU * 0.92
			var rr: float = r * lerpf(0.86, 0.34, turn / 2.0 * 0.7 + t * 0.3)
			pts.append(at + (side * cos(a) + up * sin(a)) * rr + axis * (r * (0.10 + 0.26 * turn)))
		_lock(s, pts, Vector2(0.010, 0.010), Vector2(0.0155, 0.0135), axis, 0.5, rng.randf_range(0.90, 1.10))


## Three strands over and under each other down a line.
static func _plait(s: Sheet, line: PackedVector3Array, r: float) -> void:
	var n: int = line.size()
	for strand in 3:
		var pts := PackedVector3Array()
		var radii: Array = []
		for i in n:
			var t: float = float(i) / (n - 1)
			var tan: Vector3 = (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized()
			var side: Vector3 = tan.cross(Vector3.BACK if absf(tan.z) < 0.8 else Vector3.UP).normalized()
			var out: Vector3 = side.cross(tan)
			var a: float = t * TAU * 2.6 + strand * TAU / 3.0
			var thin: float = lerpf(1.0, 0.55, t)
			pts.append(line[i] + (side * sin(a) * r * 0.62 + out * sin(a * 2.0) * r * 0.36) * thin)
			radii.append(Vector2(r * 0.62, r * 0.52) * thin * smoothstep(-0.12, 0.08, t))
		s.plain = grey([0.86, 1.0, 1.10][strand])
		s.tube(pts, radii, 6, Vector3.RIGHT)
	var end: Vector3 = line[n - 1]
	var down: Vector3 = (end - line[n - 2]).normalized()
	s.use(TRIM, FINE)
	s.tube(PackedVector3Array([end - down * 0.010, end + down * 0.010]), [0.0125, 0.0115], 8)
	s.use(HAIR, FINE + 0.001)
	for i2 in 4:
		var o := Vector3(cos(i2 * 1.6), 0, sin(i2 * 1.6)) * 0.007
		_lock(s, PackedVector3Array([end + down * 0.006 + o * 0.5, end + down * 0.028 + o * 1.4, end + down * 0.058 + o]), Vector2(0.006, 0.006), Vector2(0.008, 0.008), Vector3.RIGHT, 0.4, 0.95)


# ================================================================ beards

## style: "full", "long", "short", "goatee", "moustache", "walrus", "stubble"
static func beard(style: String, kind: String) -> Array:
	return part("beard_%s_%s" % [style, kind], func() -> Array:
		var k: Dictionary = HEADS[kind]
		var s := Sheet.new(HAIR, func(p: Vector3) -> Array:
			var w: float = smoothstep(-0.17, -0.34, p.y) * 0.7
			return [HEAD, 1.0 - w, CHEST, w], FINE + 0.0008)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(style)
		var from := Vector3(0, -0.045, 0.004)
		var over := func(th: float, ph: float, push: float) -> Vector3:
			var dir := Vector3(cos(ph) * sin(th), sin(ph), cos(ph) * cos(th))
			return from + dir * (_reach(k, from, dir) + push)
		if style == "full" or style == "long" or style == "short":
			var deep: float = {"full": 0.020, "long": 0.018, "short": 0.009}[style]
			var g: Array = []
			for i in 9:                      # from its upper edge down under the chin
				var t: float = i / 8.0
				var row: Array = []
				for j in 33:
					var th: float = lerpf(-1.62, 1.62, j / 32.0)
					var a: float = absf(th)
					# below the lip in front, up over the cheek to the ear
					var top: float = lerpf(-0.62, -0.42, smoothstep(0.18, 0.42, a)) if a < 0.42 else lerpf(-0.42, 0.32, smoothstep(0.42, 1.45, a))
					var low: float = lerpf(-1.22, -0.55, smoothstep(0.5, 1.6, a))
					var side: float = smoothstep(1.62, 1.40, a)
					var puff: float = deep * sin(clampf(t * 1.12, 0.0, 1.0) * PI * 0.62 + 0.10) * lerpf(0.35, 1.0, side) * (1.0 + 0.24 * sin(th * 15.0 + t * 2.0))
					if t < 0.01:
						puff = -0.002
					row.append(over.call(th, lerpf(top, low, t), puff))
				g.append(row)
			s.grid(g)
			if style != "short":
				var many: int = 15
				for i2 in many:
					var u: float = lerpf(-1.0, 1.0, float(i2) / (many - 1))
					var row2: int = i2 % 2
					var long: float = ((0.21 if style == "long" else 0.062) * (1.0 - 0.62 * u * u) + rng.randf_range(-0.008, 0.010)) * (1.0 - 0.18 * row2)
					var a2: Vector3 = over.call(u * 0.95, -0.66 - 0.10 * row2 + 0.12 * absf(u), 0.010)
					var b: Vector3 = over.call(u * 0.85, -0.90, 0.026)
					var c: Vector3 = b + Vector3(-u * 0.012, -long, 0.010 - 0.010 * row2)
					_lock(s, MeshKit.bezier(a2, a2 + Vector3(0, -0.012, 0.018), b + Vector3(0, -long * 0.35, 0.010), c, 8), Vector2(0.010, 0.008), Vector2(0.0165 if style == "long" else 0.0145, 0.011), Vector3.RIGHT, 0.45, rng.randf_range(0.88, 1.10))
		if style == "goatee":
			for i3 in 9:
				var u2: float = lerpf(-1.0, 1.0, i3 / 8.0)
				var a3: Vector3 = over.call(u2 * 0.30, -0.74, 0.004)
				_lock(s, MeshKit.bezier(a3, a3 + Vector3(0, -0.014, 0.014), a3 + Vector3(-u2 * 0.006, -0.030, 0.012), a3 + Vector3(-u2 * 0.014, -0.052 + 0.014 * u2 * u2, 0.004), 6), Vector2(0.007, 0.006), Vector2(0.0095, 0.008), Vector3.RIGHT, 0.4, rng.randf_range(0.9, 1.1))
		if style != "stubble":
			var y: float = -0.0735
			var big: float = {"full": 1.0, "long": 1.1, "short": 0.75, "goatee": 0.75, "moustache": 0.95, "walrus": 1.45}[style]
			for sx: float in [-1.0, 1.0]:
				for i4 in 4:
					var t2: float = i4 / 3.0
					var p0 := Vector2(sx * (0.0025 + 0.007 * t2), y + 0.002 - 0.0012 * i4)
					var p1 := Vector2(sx * (0.013 + 0.007 * t2), y - 0.0005 - 0.0010 * i4)
					var p2 := Vector2(sx * (0.023 + 0.008 * t2) * lerpf(1.0, 1.10, big - 0.75), y - 0.009 * big - 0.003 * t2)
					var pts := PackedVector3Array()
					for q: Vector2 in [p0, (p0 + p1) * 0.5, p1, (p1 + p2) * 0.5 + Vector2(sx * 0.002, 0.001), p2]:
						pts.append(Vector3(q.x, q.y, face_z(k, q.x, q.y) + 0.0038 * big))
					if style == "walrus":
						pts.append(pts[4] + Vector3(sx * 0.004, -0.014, -0.002))
					_lock(s, pts, Vector2(0.0032, 0.0038) * big, Vector2(0.0046, 0.0060) * big, Vector3.BACK, 0.5, rng.randf_range(0.90, 1.12))
		return s.mesh())


# ================================================================ hats (in face space)

static func hat(style: String) -> Array:
	var kind := "woman"
	return part("hat_%s_%s" % [style, kind], func() -> Array:
		var k: Dictionary = HEADS[kind]
		var s := _head_sheet(STRAW, FINE + 0.001)
		match style:
			"straw":
				var droop := func(p: Vector3, _t: float, a: float) -> Vector3:
					var r: float = Vector2(p.x, p.z).length()
					var o: float = smoothstep(0.125, 0.27, r)
					return p + Vector3(0, -0.030 * o * absf(sin(a)) + 0.010 * o * sin(a * 3.0 + 0.6), 0)
				s.loft([[0.052, 0.112, 0.120, 0.128], [0.060, 0.200, 0.210, 0.205], [0.050, 0.272, 0.290, 0.270], [0.058, 0.274, 0.292, 0.272], [0.074, 0.200, 0.212, 0.206], [0.078, 0.128, 0.138, 0.142], [0.120, 0.122, 0.132, 0.137], [0.165, 0.108, 0.118, 0.124], [0.188, 0.078, 0.086, 0.092], [0.194, 0.030, 0.032, 0.036]], 28, droop)
				s.use(TRIM, FINE)
				s.loft([[0.076, 0.1295, 0.1395, 0.1435], [0.082, 0.1325, 0.1425, 0.1465], [0.104, 0.1300, 0.1400, 0.1440], [0.108, 0.1240, 0.1340, 0.1390]], 24, Callable(), Vector2.ZERO, 0.0, false)
			"cap":                          # soft, with a peak
				s.use(TRIM, OUT)
				s.loft([[0.048, 0.103, 0.114, 0.124], [0.056, 0.112, 0.123, 0.132], [0.078, 0.114, 0.125, 0.134], [0.100, 0.132, 0.140, 0.150], [0.128, 0.128, 0.132, 0.146], [0.150, 0.094, 0.094, 0.108], [0.158, 0.030, 0.030, 0.034]], 24, func(p: Vector3, t: float, a: float) -> Vector3:
					return p + Vector3(0.012 * smoothstep(0.4, 1.0, t), 0.006 * sin(a * 2.0 + 1.0) * smoothstep(0.35, 0.7, t), 0))
				s.ball(Vector3(0.012, 0.160, -0.006), Vector3(0.010, 0.006, 0.010), Basis.IDENTITY, 8, 5)
				var g: Array = []
				for i in 4:
					var row: Array = []
					for j in 13:
						var th: float = lerpf(-0.95, 0.95, j / 12.0)
						var out: float = [0.0, 0.5, 1.0, 0.94][i]
						var r: float = 0.108 + 0.082 * out * cos(th * 1.40)
						row.append(Vector3(sin(th) * lerpf(0.112, 0.116, out), 0.068 - 0.028 * out - 0.012 * absf(sin(th)) - (0.007 if i == 3 else 0.0), cos(th) * r + 0.004))
					g.append(row)
				var under: Array = []
				for q: Vector3 in g[0]:
					under.append(q + Vector3(0, -0.008, 0))
				g.append(under)
				s.grid(g)
			"kerchief":
				s.use(TRIM, OUT)
				_cap(s, k, [[0.0, 0.62], [0.7, 0.52], [1.15, 0.16], [1.5, -0.02], [2.1, -0.36], [PI, -0.50]], 0.022, 0.05, func(th: float, ph: float) -> float: return absf(wrapf(th, -PI, PI)) * 2.0 + ph * 13.0)
				var knot: Vector3 = _scalp(k, PI, -0.42, 0.030)
				s.ball(knot, Vector3(0.018, 0.014, 0.014), Basis.IDENTITY, 9, 6)
				for sx: float in [-1.0, 1.0]:
					s.tube(PackedVector3Array([knot, knot + Vector3(sx * 0.024, -0.024, -0.014), knot + Vector3(sx * 0.040, -0.074, -0.010), knot + Vector3(sx * 0.036, -0.100, -0.004)]), [Vector2(0.008, 0.006), Vector2(0.019, 0.005), Vector2(0.024, 0.004), Vector2(0.004, 0.002)], 8, Vector3.RIGHT)
			"hood":                         # up over the head, open round the face, and down onto the shoulders
				s.set_bone(func(p: Vector3) -> Array:
					var w: float = smoothstep(-0.09, -0.17, p.y)
					return [HEAD, 1.0 - w, CHEST, w])
				s.use(CLOTH, OUT)
				var rows: Array = []
				var inside: Array = []
				for i2 in 13:
					var turn: float = 1.08 if i2 == 0 else lerpf(1.00, PI - 0.02, (i2 - 1) / 11.0)      # from the rim over the brow to the back
					var r: float = 0.90 if i2 == 0 else 1.0 + 0.05 * exp(-pow((i2 - 1) / 1.4, 2.0))
					var row2: Array = []
					var in2: Array = []
					for j3 in 29:
						var a: float = (j3 / 14.0 - 1.0) * lerpf(2.45, PI, smoothstep(2.0, 5.0, i2))      # (closed behind)
						var up: float = cos(a) * 0.150
						if up < 0.0:             # it hangs down to the shoulders
							up *= 1.42
						var o := Vector3(sin(turn) * sin(a) * 0.140, sin(turn) * up, cos(turn) * (0.156 if i2 > 5 else 0.150)) * r
						row2.append(Vector3(0, 0.020, -0.008) + o)
						in2.append(Vector3(0, 0.020, -0.008) + o * 0.965)
					rows.append(row2)
					inside.append(in2)
				s.plain = grey(0.45)
				s.ink = 0.0
				s.grid(inside, false)
				s.use(CLOTH, OUT)
				s.grid(rows, true)
		return s.mesh())


# ================================================================ bodies

## Rings of the trunk: [y above the hips, half width, front, back, z]. Everything worn on it is drawn a little outside these.
const TRUNKS: Dictionary = {
	"man": [[-0.10, 0.148, 0.100, 0.112, 0.0], [0.0, 0.146, 0.100, 0.106, 0.0], [0.10, 0.137, 0.099, 0.094, 0.0], [0.20, 0.147, 0.108, 0.100, 0.0], [0.30, 0.164, 0.116, 0.106, -0.002], [0.37, 0.170, 0.110, 0.104, -0.004], [0.42, 0.158, 0.092, 0.094, -0.006], [0.452, 0.112, 0.070, 0.078, -0.008], [0.474, 0.074, 0.058, 0.064, -0.008]],
	"woman": [[-0.10, 0.156, 0.100, 0.122, 0.0], [0.0, 0.150, 0.098, 0.112, 0.0], [0.10, 0.117, 0.088, 0.086, 0.0], [0.15, 0.115, 0.088, 0.084, 0.0], [0.22, 0.127, 0.098, 0.089, 0.0], [0.30, 0.142, 0.106, 0.094, 0.0], [0.37, 0.150, 0.100, 0.092, -0.003], [0.42, 0.142, 0.084, 0.086, -0.006], [0.452, 0.102, 0.064, 0.072, -0.008], [0.474, 0.068, 0.054, 0.060, -0.008]],
	"stout": [[-0.10, 0.184, 0.158, 0.136, 0.0], [0.0, 0.198, 0.190, 0.132, 0.0], [0.10, 0.202, 0.204, 0.124, 0.0], [0.20, 0.196, 0.190, 0.122, 0.0], [0.30, 0.184, 0.150, 0.118, 0.0], [0.37, 0.177, 0.122, 0.110, -0.003], [0.42, 0.160, 0.096, 0.096, -0.006], [0.452, 0.114, 0.072, 0.080, -0.008], [0.474, 0.078, 0.060, 0.066, -0.008]],
	"matron": [[-0.10, 0.194, 0.138, 0.152, 0.0], [0.0, 0.190, 0.144, 0.142, 0.0], [0.10, 0.168, 0.140, 0.116, 0.0], [0.15, 0.165, 0.138, 0.112, 0.0], [0.22, 0.167, 0.138, 0.112, 0.0], [0.30, 0.162, 0.130, 0.106, 0.0], [0.37, 0.160, 0.116, 0.100, -0.003], [0.42, 0.148, 0.092, 0.090, -0.006], [0.452, 0.106, 0.068, 0.076, -0.008], [0.474, 0.072, 0.057, 0.062, -0.008]],
	"child": [[-0.10, 0.132, 0.106, 0.108, 0.0], [0.0, 0.130, 0.108, 0.102, 0.0], [0.10, 0.126, 0.110, 0.094, 0.0], [0.20, 0.128, 0.106, 0.094, 0.0], [0.30, 0.132, 0.100, 0.094, 0.0], [0.37, 0.134, 0.092, 0.090, -0.003], [0.42, 0.122, 0.080, 0.082, -0.006], [0.452, 0.090, 0.062, 0.068, -0.008], [0.474, 0.064, 0.052, 0.056, -0.008]],
}


## [half width, front, back, z] of a trunk at a height.
static func girth(trunk: String, y: float) -> Array:
	var rows: Array = TRUNKS[trunk]
	for i in rows.size() - 1:
		if y <= float(rows[i + 1][0]) or i == rows.size() - 2:
			var t: float = clampf((y - float(rows[i][0])) / (float(rows[i + 1][0]) - float(rows[i][0])), 0.0, 1.0)
			t = t * t * (3.0 - 2.0 * t) * 0.4 + t * 0.6
			return [lerpf(rows[i][1], rows[i + 1][1], t), lerpf(rows[i][2], rows[i + 1][2], t), lerpf(rows[i][3], rows[i + 1][3], t), lerpf(rows[i][4], rows[i + 1][4], t)]
	return []


## Rows of a trunk between two heights, `out` further out.
static func _round(trunk: String, y0: float, y1: float, n: int, out: float) -> Array:
	var rows: Array = []
	for i in n:
		var y: float = lerpf(y0, y1, float(i) / (n - 1))
		var g: Array = girth(trunk, y)
		rows.append([y, float(g[0]) + out, float(g[1]) + out, float(g[2]) + out, g[3]])
	return rows


static func _trunk_bones(p: Vector3) -> Array:
	var w: float = smoothstep(0.02, 0.20, p.y)
	# the edge of the shoulder goes a little way with the arm
	var a: float = smoothstep(0.125, 0.185, absf(p.x)) * smoothstep(0.30, 0.40, p.y) * 0.45
	return [HIPS, (1.0 - w), CHEST, w * (1.0 - a), ARM_L if p.x > 0.0 else ARM_R, w * a]


static func _bust(trunk: String) -> Callable:
	var out: float = {"woman": 0.026, "matron": 0.034}.get(trunk, 0.0)
	return func(p: Vector3, _t: float, _a: float) -> Vector3:
		if out == 0.0 or p.z < 0.0:
			return p
		var d: float = Vector2(absf(p.x) - 0.054, (p.y - 0.300) * 0.9).length()
		var hang: float = Vector2(absf(p.x) * 0.55, (p.y - 0.30) * 1.0).length()
		return p + Vector3(0, 0, out * (exp(-pow(d / 0.048, 2.0)) * 0.65 + exp(-pow(hang / 0.060, 2.0)) * 0.45))


## The upper garment itself. slot: what it is cut from.
static func trunk(kind: String, slot: int) -> Array:
	return part("trunk_%s_%d" % [kind, slot], func() -> Array:
		var s := Sheet.new(slot, _trunk_bones)
		s.tint = func(p: Vector3) -> Color:      # darker under the arms, and where it is drawn in at the waist
			var k: float = 1.0 - 0.20 * smoothstep(0.10, 0.15, absf(p.x)) * (1.0 - smoothstep(0.30, 0.39, p.y)) * smoothstep(0.10, 0.2, p.y)
			return grey(k - 0.12 * exp(-pow((p.y - 0.10) / 0.030, 2.0)))
		var bust: Callable = _bust(kind)
		s.loft(_round(kind, -0.08, 0.474, 15, 0.0), 28, func(p: Vector3, t: float, a: float) -> Vector3:
			# creases drawn toward the belt
			var fold: float = 0.0035 * sin(a * 9.0 + 0.7) * exp(-pow((p.y - 0.13) / 0.06, 2.0))
			var tuck: float = 1.0 - 0.16 * smoothstep(0.075, 0.01, p.y)      # (it goes in under whatever is worn below)
			return bust.call(Vector3(p.x * tuck, p.y, p.z * tuck) + Vector3(sin(a), 0, cos(a)) * fold, t, a))
		return s.mesh())


static func neck(thick: float) -> Array:
	return part("neck_%d" % int(thick * 100.0), func() -> Array:
		var s := Sheet.new(SKIN, func(p: Vector3) -> Array:
			var w: float = smoothstep(0.485, 0.565, p.y)
			return [CHEST, 1.0 - w, HEAD, w], FINE)
		s.tint = func(p: Vector3) -> Color: return grey(1.0 - 0.18 * smoothstep(0.51, 0.56, p.y) * smoothstep(0.0, 0.03, p.z))
		var k: float = thick
		s.loft([[0.425, 0.080, 0.064, 0.060, -0.004], [0.458, 0.064, 0.056, 0.054, -0.004], [0.482, 0.050 * k, 0.048 * k, 0.050 * k, -0.004], [0.515, 0.046 * k, 0.044 * k, 0.048 * k, -0.003], [0.55, 0.045 * k, 0.043 * k, 0.050 * k, -0.002], [0.60, 0.046 * k, 0.046 * k, 0.056 * k, 0.0]], 16)
		return s.mesh())


## round the neck: "band" (a plain edge), "turn" (a turned-down collar), "lace" (a drawstring at an open throat), "ruff"
static func collar(style: String, kind: String, slot: int) -> Array:
	return part("collar_%s_%s_%d" % [style, kind, slot], func() -> Array:
		var s := Sheet.new(slot, CHEST, FINE)
		var g: Array = girth(kind, 0.468)
		var w: float = g[0]
		var f: float = g[1]
		var b: float = g[2]
		match style:
			"turn":
				for sx: float in [-1.0, 1.0]:
					s.loft([[0.474, w - 0.010, f - 0.004, b - 0.004, -0.008], [0.500, w - 0.008, f - 0.004, b - 0.004, -0.007], [0.496, w + 0.004, f + 0.006, b + 0.006, -0.007], [0.450, w + 0.034, f + 0.022, b + 0.016, -0.007]], 14, func(p: Vector3, t: float, a: float) -> Vector3:
						var front: float = smoothstep(0.7, 1.0, cos(a))
						return p + Vector3(0, -0.018 * front * t - 0.012 * front, 0.004 * front), Vector2(0.03 * sx, 0.5 * sx) if sx > 0.0 else Vector2(-0.5, -0.03), 0.004)
			"ruff":
				s.loft([[0.462, w + 0.004, f + 0.004, b + 0.004, -0.008], [0.476, w + 0.030, f + 0.026, b + 0.024, -0.006], [0.490, w + 0.030, f + 0.026, b + 0.024, -0.006], [0.498, w - 0.002, f - 0.002, b - 0.002, -0.006]], 48, func(p: Vector3, t: float, a: float) -> Vector3:
					return p + Vector3(0, 0.008 * sin(a * 12.0) * sin(t * PI), 0), Vector2.ZERO, 0.0, false)
			_:
				s.loft([[0.455, w + 0.012, f + 0.007, b + 0.007, -0.008], [0.466, w + 0.012, f + 0.009, b + 0.009, -0.008], [0.480, w - 0.002, f + 0.001, b + 0.001, -0.008], [0.478, w - 0.012, f - 0.008, b - 0.008, -0.008]], 24, Callable(), Vector2.ZERO, 0.0, false)
				if style == "lace":
					for i in 3:
						var y: float = 0.445 - i * 0.026
						for sx2: float in [-1.0, 1.0]:
							var z: float = float(girth(kind, y)[1]) + 0.004
							s.tube(PackedVector3Array([Vector3(-0.012 * sx2, y + 0.010, z), Vector3(0, y, z + 0.003), Vector3(0.012 * sx2, y - 0.010, z)]), [0.0018, 0.0024, 0.0018], 5)
					for sx3: float in [-1.0, 1.0]:
						var z2: float = float(girth(kind, 0.38)[1]) + 0.010
						s.tube(PackedVector3Array([Vector3(0, 0.392, z2), Vector3(sx3 * 0.012, 0.370, z2 + 0.004), Vector3(sx3 * 0.016, 0.335, z2 + 0.006)]), [0.0022, 0.0022, 0.0030], 5)
		return s.mesh())


# ---------------------------------------------------------------- below the belt

## How a skirt is shared between the legs under it.
static func _skirt_bones(p: Vector3) -> Array:
	var w: float = smoothstep(0.02, -0.24, p.y) * 0.94
	var l: float = smoothstep(-0.72, 0.72, p.x / maxf(0.05, Vector2(p.x, p.z).length()))
	var low: float = smoothstep(-0.44, -0.66, p.y) * 0.62
	return [HIPS, 1.0 - w, LEG_L, w * l * (1.0 - low), LEG_R, w * (1.0 - l) * (1.0 - low), (SHIN_L if l > 0.5 else SHIN_R), w * low * maxf(l, 1.0 - l)] if low > 0.0 else [HIPS, 1.0 - w, LEG_L, w * l, LEG_R, w * (1.0 - l)]


## [rows, how many pleats, how deep they are at the hem]
static func _skirt_shape(cut: String, kind: String) -> Array:
	var g: Array = girth(kind, 0.10)
	var h: Array = girth(kind, -0.08)
	var w: float = g[0]
	var f: float = g[1]
	var b: float = g[2]
	var end: float = {"gown": -0.845, "skirt": -0.74, "calf": -0.60, "tunic": -0.27, "jerkin": -0.125, "robe": -0.875, "smock": -0.42}[cut]
	var wide: float = {"gown": 0.150, "skirt": 0.140, "calf": 0.125, "tunic": 0.055, "jerkin": 0.004, "robe": 0.105, "smock": 0.085}[cut]
	var rows: Array = []
	for i in 13:
		var t: float = i / 12.0
		var y: float = lerpf(0.105, end, t)
		var hip: float = smoothstep(0.105, -0.08, y)
		var o: float = 0.008 + wide * pow(clampf((0.02 - y) / (0.02 - end), 0.0, 1.0), 0.85)
		var thigh: float = smoothstep(0.08, -0.10, y)        # (room for what is under it)
		var least: Array = [0.150, 0.104, 0.108] if kind == "child" else [0.183, 0.108, 0.116]
		rows.append([y, maxf(lerpf(w, maxf(w, float(h[0])), hip), lerpf(w, least[0], thigh)) + o, maxf(lerpf(f, maxf(f * 0.96, float(h[1])), hip), lerpf(f, least[1], thigh)) + o * 0.92, maxf(lerpf(b, maxf(b, float(h[2])), hip), lerpf(b, least[2], thigh)) + o, 0.0])
	return [rows, {"gown": 13.0, "skirt": 15.0, "calf": 15.0, "tunic": 9.0, "jerkin": 7.0, "robe": 9.0, "smock": 11.0}[cut], {"gown": 0.020, "skirt": 0.020, "calf": 0.018, "tunic": 0.011, "jerkin": 0.0, "robe": 0.015, "smock": 0.014}[cut]]


static func _pleats(many: float, deep: float) -> Callable:
	return func(p: Vector3, t: float, a: float) -> Vector3:
		var d: float = deep * smoothstep(0.02, 0.75, t)
		var k: float = d * (sin(a * many + 0.8 * sin(a * 2.0 + 1.0)) + 0.30 * sin(a * many * 2.0 + 1.3))
		return p + Vector3(sin(a) * k, 0, cos(a) * k)


static func skirt(cut: String, kind: String, slot: int, trim: bool) -> Array:
	return part("skirt_%s_%s_%d_%s" % [cut, kind, slot, trim], func() -> Array:
		var e: Array = _skirt_shape(cut, kind)
		var rows: Array = e[0]
		var s := Sheet.new(slot, _skirt_bones)
		var many: float = e[1]
		var deep: float = e[2]
		var end: float = rows[12][0]
		s.tint = func(p: Vector3) -> Color:           # the hollows of the folds are darker
			var a: float = atan2(p.x, p.z)
			var d: float = sin(a * many + 0.8 * sin(a * 2.0 + 1.0))
			return grey(1.0 - 0.16 * smoothstep(0.0, end * 0.8, p.y) * (0.5 - 0.5 * d) - 0.05 * smoothstep(end * 0.5, end, p.y))
		var fold: Callable = _pleats(many, deep)
		s.loft(rows, 56 if many > 12.0 else 44, fold, Vector2.ZERO, 0.0, false)
		# the hem is turned under, so that there is an inside to it
		var last: Array = rows[12]
		s.use(slot, 0.0, grey(0.42))
		s.loft([last, [float(last[0]) + 0.006, float(last[1]) - 0.014, float(last[2]) - 0.014, float(last[3]) - 0.014, 0.0], [float(last[0]) + minf(0.14, -end * 0.4), float(last[1]) - 0.050, float(last[2]) - 0.046, float(last[3]) - 0.046, 0.0]], 56 if many > 12.0 else 44, func(p: Vector3, _t: float, a: float) -> Vector3: return fold.call(p, 1.0, a), Vector2.ZERO, 0.0, false)
		_inside_out(s, s.idx.size() - (56 if many > 12.0 else 44) * 2 * 6)
		if trim:
			s.use(TRIM, FINE)
			var band: Array = []
			for q: Array in [[0.052, 0.002], [0.048, 0.0055], [0.012, 0.0055], [0.008, 0.002]]:
				var y: float = end + float(q[0])
				var u: float = (0.105 - y) / (0.105 - end) * 12.0
				var r0: Array = rows[int(u)]
				var r1: Array = rows[mini(int(u) + 1, 12)]
				var f2: float = u - int(u)
				band.append([y, lerpf(r0[1], r1[1], f2) + float(q[1]), lerpf(r0[2], r1[2], f2) + float(q[1]), lerpf(r0[3], r1[3], f2) + float(q[1]), 0.0])
			s.loft(band, 56 if many > 12.0 else 44, func(p: Vector3, _t: float, a: float) -> Vector3: return fold.call(p, 0.97, a), Vector2.ZERO, 0.0, false)
		return s.mesh())


static func _inside_out(s: Sheet, from: int) -> void:
	for i in range(from, s.idx.size(), 3):
		var t: int = s.idx[i + 1]
		s.idx[i + 1] = s.idx[i + 2]
		s.idx[i + 2] = t


## Over the skirt in front, following its folds. bib: up over the chest as well.
static func apron(cut: String, kind: String, bib: bool, side: float) -> Array:
	return part("apron_%s_%s_%s_%.2f" % [cut, kind, bib, side], func() -> Array:
		var e: Array = _skirt_shape(cut, kind)
		var many: float = e[1]
		var deep: float = e[2]
		var s := Sheet.new(APRON, _skirt_bones, FINE + 0.001)
		var rows: Array = []
		var long: float = {"gown": -0.66, "skirt": -0.58, "calf": -0.48, "tunic": -0.42, "jerkin": -0.42, "robe": -0.62, "smock": -0.36}[cut]
		var source: Array = e[0]
		for i in 10:
			var y: float = lerpf(0.112, long, i / 9.0)
			var end: float = source[12][0]
			var u: float = clampf((0.105 - y) / (0.105 - end) * 12.0, 0.0, 12.0)
			var r0: Array = source[int(u)]
			var r1: Array = source[mini(int(u) + 1, 12)]
			var f: float = u - int(u)
			var o: float = 0.010 + deep * 1.05 * smoothstep(0.02, 0.75, u / 12.0) + 0.05 * maxf(0.0, end - y)
			rows.append([y, lerpf(r0[1], r1[1], f) + o, lerpf(r0[2], r1[2], f) + o, lerpf(r0[3], r1[3], f) + o, 0.0])
		s.tint = func(p: Vector3) -> Color: return grey(1.0 - 0.10 * (0.5 + 0.5 * sin(atan2(p.x, p.z) * many + 2.0)) * smoothstep(0.05, -0.3, p.y))
		s.loft(rows, 22, func(p: Vector3, t: float, a: float) -> Vector3:
			var k: float = deep * 0.42 * smoothstep(0.02, 0.6, t) * sin(a * many + 0.8 * sin(a * 2.0 + 1.0))
			return p + Vector3(sin(a) * k, 0.030 * smoothstep(0.75, 1.0, t) * pow(absf(a) / (TAU * side), 4.0), cos(a) * k), Vector2(-side, side), 0.006)
		# a pocket, and what is kept in it shows a little
		var gp: Array = rows[4]
		var pz: float = float(gp[2]) + 0.004
		s.use(APRON, FINE, grey(0.90))
		s.loft([[float(rows[5][0]), float(rows[5][1]) + 0.006, float(rows[5][2]) + 0.006, pz, 0.0], [float(rows[3][0]) + 0.01, float(rows[3][1]) + 0.007, float(rows[3][2]) + 0.007, pz, 0.0]], 8, Callable(), Vector2(0.030, 0.105), 0.006)
		if bib:
			s.use(APRON, FINE + 0.001)
			s.set_bone(_trunk_bones)
			s.tint = Callable()
			var up: Array = _round(kind, 0.10, 0.385, 10, 0.017)
			var bust: Callable = _bust(kind)
			s.loft(up, 14, func(p: Vector3, t: float, a: float) -> Vector3:
				var q: Vector3 = bust.call(p, t, a)
				q.x *= lerpf(1.0, 0.80, t)
				return q, Vector2(-0.125, 0.125), 0.006)
			for sx: float in [-1.0, 1.0]:          # its straps, over the shoulders and crossed behind
				var pts := PackedVector3Array()
				for w: Array in [[0.380, 0.40], [0.42, 0.52], [0.448, 0.80], [0.455, 1.35], [0.445, 2.0], [0.40, 2.55], [0.30, 2.95], [0.20, 3.35], [0.115, 3.75]]:
					var g: Array = girth(kind, w[0])
					var a2: float = sx * float(w[1])
					pts.append(Vector3(sin(a2) * (float(g[0]) + 0.010), w[0], cos(a2) * (float(g[1] if cos(a2) > 0.0 else g[2]) + 0.010) + float(g[3])))
				s.tube(pts, [Vector2(0.012, 0.003), Vector2(0.012, 0.003), Vector2(0.012, 0.003), Vector2(0.012, 0.003), Vector2(0.012, 0.003), Vector2(0.012, 0.003), Vector2(0.012, 0.003), Vector2(0.012, 0.003), Vector2(0.012, 0.003)], 6, Vector3.RIGHT)
		# tied behind
		s.use(APRON, FINE)
		s.set_bone(HIPS)
		s.loft(_round(kind, 0.098, 0.122, 3, 0.014), 24, Callable(), Vector2.ZERO, 0.0, false)
		var bk: float = -float(girth(kind, 0.11)[2]) - 0.018
		for sx2: float in [-1.0, 1.0]:
			s.tube(PackedVector3Array([Vector3(0, 0.110, bk), Vector3(sx2 * 0.028, 0.130, bk - 0.008), Vector3(sx2 * 0.050, 0.112, bk - 0.004), Vector3(sx2 * 0.026, 0.096, bk - 0.006), Vector3(0, 0.108, bk - 0.004)]), [0.005, Vector2(0.008, 0.004), Vector2(0.010, 0.004), Vector2(0.008, 0.004), 0.004], 5, Vector3.UP)
			s.tube(PackedVector3Array([Vector3(0, 0.108, bk - 0.004), Vector3(sx2 * 0.020, 0.060, bk - 0.018), Vector3(sx2 * 0.026, -0.03, bk - 0.030)]), [0.004, Vector2(0.009, 0.003), Vector2(0.011, 0.002)], 5, Vector3.RIGHT)
		return s.mesh())


## Trousers or stockings: one leg, hung from the hip joint.
## boot: how far up from the ankle a boot goes over it (what is inside one is thinner).
static func leg(sx: float, baggy: bool, boot: float) -> Array:
	return part("leg_%d_%s_%.2f" % [int(sx), baggy, boot], func() -> Array:
		var th: int = LEG_L if sx > 0.0 else LEG_R
		var sh: int = SHIN_L if sx > 0.0 else SHIN_R
		var s := Sheet.new(LEGS, func(p: Vector3) -> Array:
			var w: float = smoothstep(-THIGH + 0.05, -THIGH - 0.05, p.y)
			var h: float = smoothstep(-0.06, 0.05, p.y) * 0.5
			return [th, (1.0 - w) * (1.0 - h), sh, w, HIPS, h])
		var o: float = 0.009 if baggy else 0.0
		s.tint = func(p: Vector3) -> Color: return grey(1.0 - 0.14 * exp(-pow((p.y + THIGH) / 0.035, 2.0)) * (0.5 + 0.5 * sin(p.y * 160.0)))
		s.loft([[0.04, 0.030, 0.040, 0.050], [0.01, 0.055, 0.066, 0.080], [-0.05, 0.077 + o, 0.081 + o, 0.092 + o], [-0.12, 0.077 + o, 0.082 + o, 0.086 + o], [-0.24, 0.069 + o, 0.074 + o, 0.073 + o], [-0.34, 0.060 + o, 0.066 + o, 0.062 + o], [-0.40, 0.056 + o, 0.061 + o, 0.056 + o], [-0.43, 0.056 + o, 0.060 + o, 0.055 + o], [-0.47, 0.054 + o, 0.057 + o, 0.057 + o], [-0.505, 0.0535 + o, 0.0545 + o, 0.0615 + o], [-0.54, 0.053 + o, 0.052 + o, 0.066 + o], [-0.59, 0.0515 + o, 0.050 + o, 0.0655 + o], [-0.635, 0.049 + o, 0.047 + o, 0.063 + o], [-0.67, 0.046 + o, 0.045 + o, 0.057 + o], [-0.72, 0.042 + o * 0.6, 0.041 + o * 0.6, 0.050 + o * 0.6], [-0.86, 0.036, 0.037, 0.040]], 16, func(p: Vector3, _t: float, a: float) -> Vector3:
			var c: float = 0.004 if baggy else 0.0
			var inside: float = smoothstep(boot - 0.005, boot - 0.045, p.y + THIGH + SHIN)
			var q: Vector3 = p + Vector3(sin(a), 0, cos(a)) * c * sin(p.y * 75.0 + a * 2.0) * smoothstep(-0.25, -0.5, p.y)
			return Vector3(q.x * (1.0 - 0.35 * inside), q.y, q.z * (1.0 - 0.35 * inside)))
		return s.mesh())


## style: "boot" (to the calf, with a turned top), "high" (to the knee), "shoe", "clog"
static func boot(sx: float, style: String) -> Array:
	return part("boot_%d_%s" % [int(sx), style], func() -> Array:
		var foot: int = FOOT_L if sx > 0.0 else FOOT_R
		var sh: int = SHIN_L if sx > 0.0 else SHIN_R
		var s := Sheet.new(BOOT, func(p: Vector3) -> Array:
			var w: float = smoothstep(-0.02, 0.075, p.y)
			return [foot, 1.0 - w, sh, w])
		var box := AABB(Vector3(-0.073, -0.106, -0.092), Vector3(0.146, 0.185, 0.292))
		s.tint = func(p: Vector3) -> Color: return grey(0.40 if p.y < -ANKLE + 0.0185 else 1.0)
		s.take(_solid("foot", _foot_field, box, 0.0132))
		s.use(BOOT, OUT)
		var top: float = {"boot": 0.235, "high": 0.36, "shoe": 0.055, "clog": 0.045}[style]
		if top > 0.1:
			var r := func(y: float) -> Array:
				return [y, lerpf(0.043, 0.057, smoothstep(0.02, 0.30, y)), lerpf(0.045, 0.055, smoothstep(0.02, 0.30, y)), lerpf(0.045, 0.071, smoothstep(0.02, 0.28, y)), -0.004]
			var rows: Array = []
			for i in 8:
				rows.append(r.call(lerpf(0.02, top, i / 7.0)))
			s.loft(rows, 16, func(p: Vector3, _t: float, a: float) -> Vector3:
				return p + Vector3(sin(a), 0, cos(a)) * 0.0024 * sin(p.y * 90.0 + a) * (1.0 - smoothstep(0.05, 0.16, p.y)))
			var c: Array = r.call(top)
			s.use(BOOT, FINE + 0.001, Color(1.22, 1.18, 1.14))
			s.loft([[top - 0.050, float(c[1]) + 0.009, float(c[2]) + 0.009, float(c[3]) + 0.008, -0.004], [top - 0.046, float(c[1]) + 0.013, float(c[2]) + 0.013, float(c[3]) + 0.012, -0.004], [top + 0.004, float(c[1]) + 0.012, float(c[2]) + 0.012, float(c[3]) + 0.011, -0.004], [top + 0.010, float(c[1]) + 0.004, float(c[2]) + 0.004, float(c[3]) + 0.004, -0.004], [top - 0.004, float(c[1]) - 0.010, float(c[2]) - 0.010, float(c[3]) - 0.010, -0.004]], 16, Callable(), Vector2.ZERO, 0.0, false)
			s.use(BELT, FINE)
			s.loft([[0.030, 0.0505, 0.0535, 0.0530, -0.004], [0.046, 0.0510, 0.0535, 0.0535, -0.004]], 14, Callable(), Vector2.ZERO, 0.0, false)
			s.use(METAL, 0.0)
			s.ball(Vector3(sx * 0.0515, 0.038, 0.0), Vector3(0.004, 0.009, 0.008), Basis.IDENTITY, 7, 5)
		else:
			s.use(BOOT, FINE, Color(1.18, 1.14, 1.10))
			s.loft([[0.030, 0.0465, 0.0475, 0.0475, -0.005], [0.052, 0.0485, 0.0495, 0.0495, -0.005], [0.060, 0.044, 0.045, 0.045, -0.005]], 14, Callable(), Vector2.ZERO, 0.0, false)
			s.use(METAL if style == "shoe" else BELT, 0.0)
			s.ball(Vector3(0, -0.008, 0.066), Vector3(0.014, 0.009, 0.010), Basis.from_euler(Vector3(0.5, 0, 0)), 8, 5)
		return s.mesh())


# ---------------------------------------------------------------- arms

static func _arm_bones(sx: float) -> Callable:
	var up: int = ARM_L if sx > 0.0 else ARM_R
	var lo: int = FORE_L if sx > 0.0 else FORE_R
	return func(p: Vector3) -> Array:
		var w: float = smoothstep(-UPPER + 0.045, -UPPER - 0.045, p.y)
		var c: float = smoothstep(-0.02, 0.05, p.y) * 0.45
		return [up, (1.0 - w) * (1.0 - c), lo, w, CHEST, c]


## A bare arm from above the elbow to the wrist.
static func forearm(sx: float) -> Array:
	return part("forearm_%d" % int(sx), func() -> Array:
		var s := Sheet.new(SKIN, _arm_bones(sx), FINE + 0.001)
		s.loft([[-0.12, 0.034, 0.036, 0.036], [-0.20, 0.034, 0.036, 0.036], [-0.255, 0.033, 0.035, 0.036], [-0.285, 0.034, 0.036, 0.037], [-0.33, 0.036, 0.038, 0.037], [-0.40, 0.033, 0.034, 0.033], [-0.47, 0.0265, 0.028, 0.028], [-0.522, 0.0235, 0.026, 0.026]], 14)
		return s.mesh())


## cut: "long" (to a cuff), "rolled" (above the elbow), "puff" (full at the shoulder, to a cuff), "wide" (a robe's), "short"
static func sleeve(sx: float, cut: String, slot: int) -> Array:
	return part("sleeve_%d_%s_%d" % [int(sx), cut, slot], func() -> Array:
		var s := Sheet.new(slot, _arm_bones(sx))
		var crease := func(p: Vector3, _t: float, a: float) -> Vector3:
			var k: float = 0.0032 * sin(p.y * 100.0 + a * 2.0) * (exp(-pow((p.y + UPPER) / 0.055, 2.0)) + 0.8 * exp(-pow((p.y + 0.46) / 0.035, 2.0)))
			return p + Vector3(sin(a), 0, cos(a)) * k
		s.tint = func(p: Vector3) -> Color: return grey(1.0 - 0.13 * exp(-pow((p.y + UPPER) / 0.03, 2.0)) * smoothstep(0.0, 0.03, p.z) - 0.08 * smoothstep(-0.01, -0.04, p.x * sx))
		var top: Array = [[0.040, 0.020, 0.026, 0.026], [0.030, 0.042, 0.046, 0.046], [0.0, 0.055, 0.058, 0.058], [-0.04, 0.056, 0.059, 0.059], [-0.10, 0.052, 0.054, 0.055], [-0.17, 0.047, 0.049, 0.050]]
		match cut:
			"long":
				s.loft(top + [[-0.23, 0.045, 0.047, 0.048], [-0.27, 0.044, 0.046, 0.048], [-0.31, 0.044, 0.046, 0.046], [-0.38, 0.042, 0.044, 0.043], [-0.45, 0.040, 0.041, 0.040], [-0.485, 0.037, 0.038, 0.037]], 16, crease)
				s.use(TRIM, FINE)
				s.loft([[-0.470, 0.036, 0.037, 0.036], [-0.472, 0.040, 0.041, 0.040], [-0.505, 0.039, 0.040, 0.039], [-0.509, 0.028, 0.029, 0.028]], 14, Callable(), Vector2.ZERO, 0.0, false)
			"rolled", "short":
				var end: float = -0.215 if cut == "rolled" else -0.150
				var rows: Array = top.slice(0, 5) + [[end + 0.02, 0.048, 0.050, 0.051]]
				s.loft(rows, 16, crease)
				s.use(slot, FINE, grey(1.06))
				for i in (3 if cut == "rolled" else 1):       # turned back on itself
					var y: float = end + 0.012 - i * 0.017
					s.loft([[y + 0.012, 0.043, 0.045, 0.046], [y + 0.009, 0.0515, 0.0535, 0.0545], [y - 0.006, 0.0520, 0.054, 0.055], [y - 0.010, 0.036, 0.038, 0.038]], 14, func(p: Vector3, _t: float, a: float) -> Vector3: return p + Vector3(0, 0.003 * sin(a * 2.0 + i), 0), Vector2.ZERO, 0.0, false)
			"puff":
				s.loft([[0.045, 0.022, 0.028, 0.028], [0.036, 0.052, 0.054, 0.056], [0.010, 0.068, 0.068, 0.070], [-0.035, 0.074, 0.073, 0.075], [-0.085, 0.066, 0.066, 0.068], [-0.120, 0.048, 0.050, 0.051], [-0.18, 0.045, 0.047, 0.048], [-0.25, 0.043, 0.045, 0.046], [-0.31, 0.043, 0.045, 0.044], [-0.38, 0.042, 0.043, 0.042], [-0.45, 0.037, 0.038, 0.037], [-0.485, 0.033, 0.034, 0.033]], 20, func(p: Vector3, _t: float, a: float) -> Vector3:
					var g: float = 0.0050 * sin(a * 9.0) * exp(-pow((p.y + 0.085) / 0.045, 2.0))
					return (crease.call(p, 0.0, a) as Vector3) + Vector3(sin(a), 0, cos(a)) * g)
				s.use(TRIM, FINE)
				s.loft([[-0.112, 0.0515, 0.0535, 0.0545], [-0.128, 0.0510, 0.0530, 0.0540]], 14, Callable(), Vector2.ZERO, 0.0, false)
				s.loft([[-0.474, 0.032, 0.033, 0.032], [-0.476, 0.0365, 0.0375, 0.0365], [-0.505, 0.0365, 0.0375, 0.0365], [-0.509, 0.026, 0.027, 0.026]], 14, Callable(), Vector2.ZERO, 0.0, false)
			"wide":
				s.loft(top + [[-0.24, 0.052, 0.052, 0.058], [-0.30, 0.057, 0.055, 0.070], [-0.37, 0.062, 0.057, 0.086], [-0.44, 0.067, 0.058, 0.102], [-0.475, 0.069, 0.058, 0.108]], 18, crease, Vector2.ZERO, 0.0, false)
				s.use(slot, 0.0, grey(0.36))
				s.loft([[-0.475, 0.069, 0.058, 0.108], [-0.468, 0.060, 0.050, 0.098], [-0.36, 0.036, 0.036, 0.040]], 18, Callable(), Vector2.ZERO, 0.0, false)
				_inside_out(s, s.idx.size() - 18 * 2 * 6)
				s.use(TRIM, FINE)
				s.loft([[-0.440, 0.0685, 0.0600, 0.1040], [-0.444, 0.0710, 0.0625, 0.1075], [-0.473, 0.0725, 0.0625, 0.1115], [-0.478, 0.0680, 0.0580, 0.1070]], 18, Callable(), Vector2.ZERO, 0.0, false)
		return s.mesh())


static func hand(sx: float, closed: bool) -> Array:
	return part("hand_%d_%s" % [int(sx), closed], func() -> Array:
		var s := Sheet.new(SKIN, FORE_L if sx > 0.0 else FORE_R, FINE)
		s.tint = func(p: Vector3) -> Color: return Color(1.0, 0.94, 0.93).lerp(Color.WHITE, smoothstep(-0.13, -0.06, p.y + 0.0))
		var m: ArrayMesh = _solid("hand_%d_%s" % [int(sx), closed], _hand_field.bind(sx, closed), AABB(Vector3(-0.062, -0.176, -0.050), Vector3(0.124, 0.215, 0.124)) if not closed else AABB(Vector3(-0.058, -0.124, -0.052), Vector3(0.116, 0.164, 0.108)), 0.0080)
		s.take(m, Transform3D(Basis.IDENTITY, Vector3(0, -UPPER - FORE, 0)))
		return s.mesh())


# ---------------------------------------------------------------- what goes over the top

static func vest(kind: String, slot: int, open: float, long: float) -> Array:
	return part("vest_%s_%d_%.2f_%.2f" % [kind, slot, open, long], func() -> Array:
		var s := Sheet.new(slot, func(p: Vector3) -> Array:
			var w: Array = _trunk_bones(p)
			if p.y < -0.02:
				return _skirt_bones(p)
			return w)
		s.tint = func(p: Vector3) -> Color: return grey(1.0 - 0.14 * smoothstep(0.10, 0.16, absf(p.x)) * (1.0 - smoothstep(0.30, 0.42, p.y)))
		var rows: Array = _round(kind, 0.0, 0.445, 11, 0.013)
		if long < 0.0:
			var low: Array = _skirt_shape("jerkin", kind)[0]
			rows = rows.slice(1)
			for i in 5:
				var y: float = lerpf(long, 0.01, i / 4.0)
				var r: Array = low[clampi(int(round((0.105 - y) / 0.230 * 12.0)), 0, 12)]
				var o3: float = 0.013 + 0.07 * maxf(0.0, -y)
				rows.insert(i, [y, float(r[1]) + o3, float(r[2]) + o3, float(r[3]) + o3, 0.0])
		var bust: Callable = _bust(kind)
		s.loft(rows, 34, func(p: Vector3, t: float, a: float) -> Vector3:
			var q: Vector3 = bust.call(p, t, a)
			# the neck of it opens into a V
			var up: float = smoothstep(0.26, 0.44, p.y)
			q.x += signf(p.x) * 0.034 * up * smoothstep(0.35, 1.0, cos(a))
			return q, Vector2(open, 1.0 - open), 0.007)
		s.use(TRIM, 0.0)
		for sx: float in [-1.0, 1.0]:            # its edge, and buttons down one side
			var pts := PackedVector3Array()
			var r2: Array = []
			for i2 in 9:
				var y2: float = lerpf(minf(long, 0.0) + 0.01, 0.435, i2 / 8.0)
				var g: Array = girth(kind, y2)
				var a2: float = open * TAU
				var o2: float = 0.0145
				if y2 < 0.03:
					var fr: Array = _skirt_shape("jerkin", kind)[0][clampi(int(round((0.105 - y2) / 0.230 * 12.0)), 0, 12)]
					g = [fr[1], fr[2], fr[3], 0.0]
					o2 = 0.0145 + 0.07 * maxf(0.0, -y2)
				var q2: Vector3 = bust.call(Vector3(sin(a2) * (float(g[0]) + o2), y2, cos(a2) * (float(g[1]) + o2) + float(g[3])), 0.0, a2)
				q2.x += 0.034 * smoothstep(0.26, 0.44, y2)
				pts.append(Vector3(q2.x * sx, q2.y, q2.z))
				r2.append(Vector2(0.0055, 0.0035))
			s.tube(pts, r2, 6, Vector3.RIGHT)
		s.use(METAL, 0.0)
		for i3 in 4:
			var y3: float = 0.06 + i3 * 0.055
			var g3: Array = girth(kind, y3)
			var a3: float = open * TAU + 0.16
			s.ball(bust.call(Vector3(sin(a3) * (float(g3[0]) + 0.015), y3, cos(a3) * (float(g3[1]) + 0.015)), 0.0, a3), Vector3(0.0062, 0.0062, 0.0040), Basis.IDENTITY, 8, 5)
		return s.mesh())


## A laced bodice over a blouse.
static func bodice(kind: String, slot: int) -> Array:
	return part("bodice_%s_%d" % [kind, slot], func() -> Array:
		var s := Sheet.new(slot, _trunk_bones)
		var bust: Callable = _bust(kind)
		s.tint = func(p: Vector3) -> Color: return grey(1.0 - 0.16 * smoothstep(0.08, 0.14, absf(p.x)))
		s.loft(_round(kind, 0.085, 0.325, 8, 0.009), 30, func(p: Vector3, t: float, a: float) -> Vector3:
			var q: Vector3 = bust.call(p, t, a)
			return q + Vector3(0, -0.030 * smoothstep(0.75, 1.0, t) * smoothstep(0.55, 1.0, cos(a)), 0), Vector2.ZERO, 0.0, false)
		s.use(TRIM, 0.0)
		for sx: float in [-1.0, 1.0]:
			var strap := PackedVector3Array()
			var r: Array = []
			for w: Array in [[0.31, 0.62], [0.37, 0.66], [0.42, 0.82], [0.447, 1.15], [0.45, 1.8], [0.42, 2.3], [0.36, 2.52], [0.31, 2.6]]:
				var g: Array = girth(kind, w[0])
				var a2: float = sx * float(w[1])
				strap.append(bust.call(Vector3(sin(a2) * (float(g[0]) + 0.007), w[0], cos(a2) * (float(g[1] if cos(a2) > 0.0 else g[2]) + 0.007) + float(g[3])), 0.0, a2))
				r.append(Vector2(0.015, 0.0035))
			s.use(slot, FINE)
			s.tube(strap, r, 6, Vector3.RIGHT)
			s.use(TRIM, 0.0)
			for i in 5:
				var y: float = 0.115 + i * 0.036
				var za: float = (bust.call(Vector3(0.016, y, float(girth(kind, y)[1]) + 0.012), 0.0, 0.0) as Vector3).z
				var zb: float = (bust.call(Vector3(0.016, y + 0.030, float(girth(kind, y + 0.030)[1]) + 0.012), 0.0, 0.0) as Vector3).z
				s.tube(PackedVector3Array([Vector3(-0.020 * sx, y, za), Vector3(0, y + 0.015, (za + zb) * 0.5 + 0.003), Vector3(0.020 * sx, y + 0.030, zb)]), [0.0024, 0.0028, 0.0024], 5)
		return s.mesh())


static func belt(kind: String, buckle: bool, out: float, sash: bool) -> Array:
	return part("belt_%s_%s_%.3f_%s" % [kind, buckle, out, sash], func() -> Array:
		var s := Sheet.new(TRIM if sash else BELT, HIPS, FINE)
		var y: float = 0.094
		var h: float = 0.034 if sash else 0.019
		var wave := func(p: Vector3, _t: float, a: float) -> Vector3: return p + Vector3(0, 0.004 * sin(a * 2.0 + 0.5), 0.0)
		var g: Array = girth(kind, y)
		var rows: Array = []
		for e: Array in [[-1.0, 0.000], [-0.9, 0.0065], [-0.3, 0.0075 if not sash else 0.004], [0.3, 0.0075], [0.9, 0.0065], [1.0, 0.000]]:
			var o: float = out + float(e[1])
			rows.append([y + h * float(e[0]), float(g[0]) + o, float(g[1]) + o, float(g[2]) + o, 0.0])
		s.loft(rows, 30, wave, Vector2.ZERO, 0.0, false)
		var z: float = float(g[1]) + out + 0.008
		if sash:         # its two ends hang at one hip
			for i in 2:
				var x: float = 0.075 + i * 0.026
				s.tube(PackedVector3Array([Vector3(x - 0.01, y, z - 0.012), Vector3(x, y - 0.05, z + 0.004), Vector3(x + 0.008, y - 0.16 - i * 0.05, z + 0.022), Vector3(x + 0.010, y - 0.26 - i * 0.05, z + 0.034)]), [Vector2(0.014, 0.007), Vector2(0.017, 0.006), Vector2(0.022, 0.005), Vector2(0.024, 0.004)], 7, Vector3.RIGHT)
			s.ball(Vector3(0.078, y, z - 0.004), Vector3(0.024, 0.026, 0.016), Basis.IDENTITY, 9, 6)
		elif buckle:
			s.use(METAL, FINE)
			var pts := PackedVector3Array()
			var r: Array = []
			for k in 13:
				var a: float = TAU * k / 12.0
				pts.append(Vector3(clampf(cos(a) * 1.35, -1.0, 1.0) * 0.022, y + 0.004 * 0.8 + clampf(sin(a) * 1.35, -1.0, 1.0) * 0.024, z + 0.002))
				r.append(0.0042)
			s.tube(pts, r, 6, Vector3.BACK)
			s.tube(PackedVector3Array([Vector3(-0.022, y + 0.003, z + 0.003), Vector3(0.024, y + 0.003, z + 0.006)]), [0.0028, 0.0022], 5, Vector3.UP)
			s.use(BELT, FINE)              # the end of the strap, tucked through and hanging
			s.tube(PackedVector3Array([Vector3(0.030, y + 0.002, z), Vector3(0.050, y - 0.010, z - 0.001), Vector3(0.056, y - 0.060, z + 0.004), Vector3(0.056, y - 0.095, z + 0.010)]), [Vector2(0.004, 0.011), Vector2(0.004, 0.011), Vector2(0.004, 0.010), Vector2(0.003, 0.006)], 6, Vector3.BACK)
		return s.mesh())


static func pouch(kind: String, sx: float, out: float) -> Array:
	return part("pouch_%s_%d_%.3f" % [kind, int(sx), out], func() -> Array:
		var s := Sheet.new(BELT, HIPS, FINE + 0.001)
		var g: Array = girth(kind, 0.05)
		var a: float = sx * 0.95
		var c := Vector3(sin(a) * (float(g[0]) + out + 0.030), 0.030, cos(a) * (float(g[1]) + out + 0.026))
		var b := Basis(Vector3.UP, a)
		s.plain = grey(1.12)
		s.ball(c, Vector3(0.046, 0.048, 0.026), b, 12, 8)
		s.plain = grey(0.86)
		s.ball(c + b * Vector3(0, 0.020, 0.005), Vector3(0.048, 0.031, 0.026), b, 12, 7)
		s.use(METAL, 0.0)
		s.ball(c + b * Vector3(0, -0.004, 0.031), Vector3(0.007, 0.007, 0.004), b, 8, 5)
		return s.mesh())


## "shawl": a fringed triangle round the shoulders, knotted in front. "mantle": an elder's short cape. "cowl": a hood's foot.
static func wrap(style: String, kind: String, slot: int) -> Array:
	return part("wrap_%s_%s_%d" % [style, kind, slot], func() -> Array:
		var share: float = 0.55
		var bones := func(p: Vector3) -> Array:
			var a: float = smoothstep(0.10, 0.20, absf(p.x)) * share
			return [CHEST, 1.0 - a, ARM_L if p.x > 0.0 else ARM_R, a]
		var s := Sheet.new(slot, bones)
		var n: Array = girth(kind, 0.465)
		var c: Array = girth(kind, 0.33)
		var w: float = maxf(float(c[0]), 0.13) + 0.082
		var long: float = {"shawl": 0.20, "mantle": 0.21, "cowl": 0.13}[style]
		var dip := func(p: Vector3, t: float, a: float) -> Vector3:
			var q: Vector3 = p
			if style == "shawl":
				q.y -= t * t * (0.13 * pow(maxf(0.0, -cos(a)), 2.0) + 0.06 * pow(maxf(0.0, cos(a)), 6.0))
			var f: float = 0.0045 * smoothstep(0.2, 0.9, t) * sin(a * 13.0 + 0.6)
			return q + Vector3(sin(a) * f, 0, cos(a) * f)
		s.tint = func(p: Vector3) -> Color: return grey(1.0 - 0.10 * (0.5 - 0.5 * sin(atan2(p.x, p.z) * 13.0 + 0.6)) * smoothstep(0.45, 0.35, p.y))
		s.loft([[0.488, float(n[0]) - 0.004, float(n[1]) + 0.002, float(n[2]) + 0.002, -0.008], [0.494, float(n[0]) + 0.006, float(n[1]) + 0.010, float(n[2]) + 0.012, -0.008], [0.470, float(n[0]) + 0.034, float(n[1]) + 0.022, float(n[2]) + 0.022, -0.008], [0.456, w * 0.86, float(c[1]) + 0.000, float(c[2]) + 0.006, -0.006], [0.425, w * 1.01, float(c[1]) + 0.018, float(c[2]) + 0.018, -0.004], [0.37, w + 0.012, float(c[1]) + 0.030, float(c[2]) + 0.026, 0.0], [0.488 - long * 0.80, w - 0.004, float(c[1]) + 0.040, float(c[2]) + 0.032, 0.0], [0.488 - long, w - 0.010, float(c[1]) + 0.044, float(c[2]) + 0.036, 0.0], [0.492 - long, w - 0.026, float(c[1]) + 0.026, float(c[2]) + 0.018, 0.0]], 40, dip, Vector2.ZERO, 0.0, false)
		if style == "shawl":
			var fz: float = float(c[1]) + 0.050
			s.use(slot, FINE, grey(0.94))
			s.ball(Vector3(0, 0.250, fz + 0.004), Vector3(0.022, 0.018, 0.014), Basis.IDENTITY, 9, 6)
			for sx: float in [-1.0, 1.0]:
				s.tube(PackedVector3Array([Vector3(0, 0.250, fz), Vector3(sx * 0.018, 0.205, fz + 0.008), Vector3(sx * 0.030, 0.135, fz + 0.004)]), [Vector2(0.010, 0.006), Vector2(0.019, 0.005), Vector2(0.024, 0.003)], 7, Vector3.RIGHT)
			s.use(slot, 0.0, grey(1.10))
			for i in 26:                 # a fringe along the edge
				var a2: float = TAU * (i + 0.5) / 26.0
				var top: Vector3 = dip.call(Vector3(sin(a2) * (w - 0.010), 0.488 - long + 0.004, cos(a2) * (float(c[1] if cos(a2) > 0.0 else c[2]) + (0.044 if cos(a2) > 0.0 else 0.036))), 0.92, a2)
				s.tube(PackedVector3Array([top, top + Vector3(0.002, -0.020, 0), top + Vector3(-0.001, -0.036, 0)]), [0.0040, 0.0036, 0.0014], 4)
		elif style == "mantle":
			s.use(METAL, FINE)
			s.ball(Vector3(0, 0.448, float(n[1]) + 0.030), Vector3(0.017, 0.017, 0.008), Basis.from_euler(Vector3(-0.5, 0, 0)), 10, 6)
			s.use(METAL, 0.0)
			s.loft([[0.488 - long + 0.012, w - 0.003, float(c[1]) + 0.048, float(c[2]) + 0.040, 0.0], [0.488 - long + 0.022, w - 0.002, float(c[1]) + 0.048, float(c[2]) + 0.040, 0.0]], 40, dip, Vector2.ZERO, 0.0, false)
		return s.mesh())


## A knotted neckcloth.
static func neckcloth(kind: String) -> Array:
	return part("neckcloth_" + kind, func() -> Array:
		var s := Sheet.new(TRIM, CHEST, FINE)
		var n: Array = girth(kind, 0.468)
		s.loft([[0.452, float(n[0]) + 0.010, float(n[1]) + 0.010, float(n[2]) + 0.010, -0.008], [0.470, float(n[0]) + 0.018, float(n[1]) + 0.020, float(n[2]) + 0.018, -0.006], [0.494, float(n[0]) + 0.004, float(n[1]) + 0.010, float(n[2]) + 0.008, -0.006], [0.506, float(n[0]) - 0.014, float(n[1]) - 0.006, float(n[2]) - 0.006, -0.005]], 24, func(p: Vector3, t: float, a: float) -> Vector3: return p + Vector3(0, 0.004 * sin(a * 5.0) - 0.014 * maxf(0.0, cos(a)), 0.0), Vector2.ZERO, 0.0, false)
		var z: float = float(n[1]) + 0.020
		s.ball(Vector3(0.012, 0.446, z), Vector3(0.017, 0.014, 0.012), Basis.IDENTITY, 9, 6)
		for sx: float in [-1.0, 1.0]:
			s.tube(PackedVector3Array([Vector3(0.012, 0.444, z), Vector3(0.012 + sx * 0.018, 0.415, z + 0.012), Vector3(0.012 + sx * 0.024, 0.365, z + 0.014)]), [Vector2(0.008, 0.005), Vector2(0.016, 0.005), Vector2(0.004, 0.002)], 7, Vector3.RIGHT)
		return s.mesh())


# ---------------------------------------------------------------- what is carried (its grip at the origin, upright)

static func staff(kind: String) -> Array:
	return part("staff_" + kind, func() -> Array:
		var s := Sheet.new(WOOD, PROP, FINE)
		var low: float = -0.98
		var top: float = 0.62 if kind != "stick" else 0.03
		var pts := PackedVector3Array()
		var r: Array = []
		for i in 13:
			var t: float = i / 12.0
			pts.append(Vector3(0.007 * sin(t * 9.0), lerpf(low, top, t), 0.006 * cos(t * 7.0)))
			r.append(lerpf(0.013, 0.0175, t) + 0.002 * absf(sin(t * 17.0)))
		s.tube(pts, r, 8)
		s.use(METAL, FINE)
		s.tube(PackedVector3Array([pts[0] + Vector3(0, -0.004, 0), pts[0] + Vector3(0, 0.05, 0)]), [0.0165, 0.0175], 8)
		if kind == "stick":
			s.use(WOOD, FINE)
			s.tube(PackedVector3Array([Vector3(0, 0.02, 0.0), Vector3(0, 0.045, 0.012), Vector3(0, 0.040, 0.048), Vector3(0, 0.022, 0.066)]), [0.017, 0.018, 0.017, 0.013], 8)
		else:
			var tip: Vector3 = pts[12]
			for i2 in 3:                 # three twigs grown round the stone
				var a: float = TAU * i2 / 3.0 + 0.5
				var o := Vector3(cos(a), 0, sin(a))
				s.use(WOOD, FINE)
				s.tube(MeshKit.bezier(tip - Vector3(0, 0.03, 0), tip + o * 0.058 + Vector3(0, 0.016, 0), tip + o * 0.066 + Vector3(0, 0.082, 0), tip + o * 0.016 + Vector3(0, 0.146, 0), 7), [0.013, 0.012, 0.011, 0.010, 0.009, 0.007, 0.005, 0.002], 6)
			s.use(GLOW, 0.0)
			s.ball(tip + Vector3(0, 0.068, 0), Vector3(0.036, 0.048, 0.036), Basis.IDENTITY, 6, 4)
		return s.mesh())


static func basket(full: String) -> Array:
	return part("basket_" + full, func() -> Array:
		var s := Sheet.new(STRAW, PROP, FINE + 0.001)
		var weave := func(p: Vector3, t: float, a: float) -> Vector3: return p + Vector3(sin(a), 0, cos(a)) * 0.003 * sin(a * 14.0 + PI * floorf(t * 7.0))
		s.loft([[-0.300, 0.105, 0.080, 0.080], [-0.285, 0.120, 0.092, 0.092], [-0.25, 0.132, 0.102, 0.102], [-0.21, 0.141, 0.110, 0.110], [-0.175, 0.146, 0.114, 0.114]], 26, weave)
		s.loft([[-0.182, 0.146, 0.114, 0.114], [-0.176, 0.156, 0.124, 0.124], [-0.164, 0.156, 0.124, 0.124], [-0.160, 0.142, 0.110, 0.110], [-0.186, 0.132, 0.100, 0.100]], 26, Callable(), Vector2.ZERO, 0.0, false)
		s.plain = grey(0.62)
		s.loft([[-0.196, 0.136, 0.104, 0.104], [-0.192, 0.02, 0.02, 0.02]], 18)
		s.plain = Color.WHITE
		s.tube(MeshKit.bezier(Vector3(-0.148, -0.18, 0), Vector3(-0.135, 0.055, 0), Vector3(0.135, 0.055, 0), Vector3(0.148, -0.18, 0), 14), [0.009, 0.009, 0.009, 0.009, 0.009, 0.009, 0.009, 0.010, 0.009, 0.009, 0.009, 0.009, 0.009, 0.009, 0.009], 7, Vector3.BACK)
		if full == "eggs":
			s.use(APRON, FINE, Color(1.0, 0.97, 0.90))
			for i in 9:
				var a: float = i * 2.4
				var d: float = 0.018 + 0.0095 * i
				s.ball(Vector3(cos(a) * d * 1.15, -0.166 + 0.012 * (1.0 - i / 9.0), sin(a) * d * 0.9), Vector3(0.026, 0.021, 0.021), Basis(Vector3.UP, a), 9, 6)
		elif full == "letters":
			for i2 in 6:
				s.use(APRON, FINE, Color(1.0, 0.96, 0.86) * (1.0 - 0.05 * (i2 % 3)))
				var y: float = -0.150 + 0.010 * (i2 % 3)
				var o := Basis.from_euler(Vector3(0.25 * sin(i2 * 2.0), i2 * 0.7, 0.2 * cos(i2 * 3.0)))
				s.ball(Vector3(-0.070 + i2 * 0.028, y, 0.02 * sin(i2 * 2.6)), Vector3(0.058, 0.044, 0.004), o, 4, 4)
		else:
			for i3 in 8:
				var a3: float = i3 * 2.4
				var d3: float = 0.020 + 0.0108 * i3
				s.use(LIP, FINE, [Color(1.15, 0.45, 0.25), Color(1.3, 1.0, 0.3), Color(0.75, 1.0, 0.35)][i3 % 3])
				var from: int = s.v.size()
				s.ball(Vector3(cos(a3) * d3 * 1.15, -0.160 + 0.018 * (1.0 - i3 / 8.0), sin(a3) * d3 * 0.88), Vector3(0.034, 0.031, 0.034), Basis.IDENTITY, 10, 7)
				_flat(s, from, 0.0)
		return s.mesh())


## The circlet with five plumes that Hearthvale's elder wears.
static func crest() -> Array:
	return part("crest", func() -> Array:
		var s := _head_sheet(METAL, FINE)
		s.loft([[0.058, 0.111, 0.119, 0.128, -0.006], [0.060, 0.1155, 0.1235, 0.1325, -0.006], [0.078, 0.1135, 0.1215, 0.1315, -0.006], [0.080, 0.108, 0.116, 0.126, -0.006]], 28, func(p: Vector3, _t: float, a: float) -> Vector3: return p + Vector3(0, 0.012 * smoothstep(0.6, 1.0, cos(a)), 0), Vector2.ZERO, 0.0, false)
		for i in 5:
			var a: float = (i - 2) * 0.46
			var root := Vector3(sin(a) * 0.106, 0.074, cos(a) * 0.112)
			var out: Vector3 = Vector3(sin(a) * 0.85, 1.0, cos(a) * 0.10 - 0.34)
			var tall: float = 0.165 - 0.026 * absf(i - 2)
			var pts := MeshKit.bezier(root, root + Vector3(sin(a) * 0.02, tall * 0.4, 0.030), root + out * tall * 0.75 + Vector3(0, 0.01, 0), root + out * tall, 8)
			s.use(TRIM, FINE)
			s.tint = func(p: Vector3) -> Color:
				var t: float = clampf((p.y - 0.08) / tall, 0.0, 1.0)
				return Color(1.0 + 0.9 * t, 0.6 + 2.2 * t * t, 0.5 + 1.0 * t * t)
			s.tube(pts, MeshKit.taper(9, Vector2(0.006, 0.004), Vector2(0.021, 0.005), 0.55), 7, Vector3(cos(a), 0, -sin(a)))
			s.use(METAL, 0.0)
			s.ball(root + Vector3(0, -0.004, 0.004), Vector3(0.008, 0.008, 0.006), Basis.IDENTITY, 7, 5)
		return s.mesh())


# ---------------------------------------------------------------- putting one together

## [piece, where] ... into one mesh.
static func join(list: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var tri := PackedVector3Array()
	for e: Array in list:
		var p: Array = e[0]
		var xf: Transform3D = e[1]
		var from: float = v.size()
		tri.append_array(Transform3D(Basis.IDENTITY, Vector3(from, from, from)) * (p[7] as PackedVector3Array))
		v.append_array(xf * (p[0] as PackedVector3Array))
		n.append_array(Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * (p[1] as PackedVector3Array))
		uv.append_array(p[2])
		uv2.append_array(p[3])
		col.append_array(p[4])
		bones.append_array(p[5])
		weights.append_array(p[6])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array(Array(tri.to_byte_array().to_float32_array()))
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
