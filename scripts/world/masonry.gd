class_name Masonry
extends RefCounted
## What great old buildings are put together from: walls with quoins and string courses, stepped buttresses, lancet
## windows with a fire behind them, round towers, slate roofs laid slate by slate, crenels, a rose window, ivy.
## Everything is hung on a StaticBody3D `p` in its own frame and given a collider of about its own shape; walls and
## towers go `DEEP` metres down past their foot, so that no slope can leave daylight under one.

const DEEP := 4.0

static var _mats: Dictionary = {}


static func mat(id: String) -> ShaderMaterial:
	if _mats.has(id):
		return _mats[id]
	var m: ShaderMaterial
	match id:
		"warm":           # the Sanctum's walls
			m = Mats.toon(Color(0.74, 0.66, 0.57), {"outline": 0.03, "shade_soft": 0.06, "tile_size": 1.25, "grain": 0.30, "grain_scale": 1.3, "moss_amount": 0.9})
		"warm_dark":
			m = Mats.toon(Color(0.52, 0.46, 0.45), {"outline": 0.03, "shade_soft": 0.06, "tile_size": 1.05, "grain": 0.30, "grain_scale": 1.6, "moss_amount": 1.0})
		"warm_trim":      # carved work: no joints
			m = Mats.toon(Color(0.82, 0.74, 0.63), {"kind": "stone", "outline": 0.02, "shade_soft": 0.07, "grain": 0.32, "grain_scale": 2.6, "moss_amount": 0.5})
		"lake":           # the Mirrormere Shrine's: the blue-green of its island door
			m = Mats.toon(Color(0.44, 0.56, 0.58), {"outline": 0.03, "tile_size": 0.95, "grain": 0.28, "grain_scale": 1.6, "moss_amount": 1.0, "moss": Color(0.20, 0.42, 0.34), "shade_soft": 0.06})
		"lake_trim":
			m = Mats.toon(Color(0.60, 0.72, 0.71), {"kind": "stone", "outline": 0.018, "grain": 0.32, "grain_scale": 2.8, "moss_amount": 0.8, "moss": Color(0.20, 0.42, 0.34), "shade_soft": 0.07})
		"crypt":          # the Under-Stair's
			m = Mats.toon(Color(0.50, 0.48, 0.52), {"outline": 0.022, "tile_size": 0.62, "grain": 0.32, "grain_scale": 2.2, "moss_amount": 1.0, "shade_soft": 0.06})
		"crypt_trim":
			m = Mats.toon(Color(0.63, 0.60, 0.62), {"kind": "stone", "outline": 0.016, "grain": 0.36, "grain_scale": 3.2, "moss_amount": 0.8, "shade_soft": 0.07})
		"slate":
			m = Mats.toon(Color.WHITE, {"kind": "slate", "outline": 0.014, "grain": 0.30, "grain_scale": 3.0, "shade_soft": 0.08})
		"lit":
			m = Mats.toon(Color(1.0, 0.70, 0.32), {"color2": Color(1.0, 0.45, 0.14), "gradient": 1.0, "emission": Color(1.35, 0.62, 0.16), "outline": 0.0, "rim": 0.0})
		"lit_blue":
			m = Mats.toon(Color(0.45, 0.85, 0.95), {"emission": Color(0.25, 0.75, 0.95), "outline": 0.0, "rim": 0.0})
		"dark":
			m = Mats.toon(Color(0.07, 0.05, 0.06), {"outline": 0.0, "rim": 0.0})
		"ivy":
			m = Mats.toon(Color.WHITE, {"outline": 0.0, "double_sided": true, "grain": 0.3, "grain_scale": 3.0, "shade_soft": 0.2})
		"rock":
			m = Mats.toon(Color(0.52, 0.45, 0.41), {"kind": "stone", "outline": 0.03, "rim": 0.2, "shade_soft": 0.06, "grain": 0.38, "grain_scale": 1.3, "moss_amount": 0.7})
		_:
			m = Mats.toon(Color(id), {"kind": "paint", "outline": 0.014, "grain": 0.28, "grain_scale": 4.0})
	_mats[id] = m
	return m


static func dir(a: float) -> Vector3:
	return Vector3(sin(a), 0, cos(a))


static func put(p: Node3D, mesh: Mesh, m: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return WorldProps.part(p, mesh, m, pos, scl, rot)


## A dressed block, no collider.
static func block(p: Node3D, size: Vector3, pos: Vector3, m: Material, rot: Vector3 = Vector3.ZERO, rough: float = 0.03) -> MeshInstance3D:
	return put(p, MeshKit.round_box(size, minf(0.10, minf(size.x, minf(size.y, size.z)) * 0.28), rough, int(absf(size.x * 31.0 + pos.x * 7.0 + pos.y * 11.0 + pos.z * 3.0))), m, pos, rot)


## A wall `wide` along local x, its face at `pos`.z, `thick` going back from it (-z), from below ground to `tall`.
static func wall(p: Node3D, pos: Vector3, wide: float, tall: float, thick: float, m: Material, trim: Material, courses: Array = []) -> void:
	var size := Vector3(wide, tall + DEEP, thick)
	var at := pos + Vector3(0, tall * 0.5 - DEEP * 0.5, -thick * 0.5)
	put(p, MeshKit.round_box(size, 0.08, 0.05, int(absf(pos.x * 13.0 + tall * 7.0))), m, at)
	WorldProps.collider(p, size, at)
	# a plinth, and string courses that stand out and throw a line of shadow
	block(p, Vector3(wide + 0.3, 0.9 + DEEP, 0.5), pos + Vector3(0, 0.45 - DEEP * 0.5, 0.06), m)
	block(p, Vector3(wide + 0.36, 0.20, 0.62), pos + Vector3(0, 0.98, 0.04), trim)
	for y: float in courses:
		block(p, Vector3(wide + 0.16, 0.26, 0.50), pos + Vector3(0, y, 0.02), trim)


## Alternate long and short stones up a corner. `sx` says which end of the wall it is (+1 its right), z the face.
static func quoins(p: Node3D, x: float, z: float, y0: float, y1: float, sx: float, m: Material) -> void:
	var y: float = y0
	var k := 0
	while y < y1 - 0.2:
		var h: float = 0.62 + 0.10 * sin(k * 2.7)
		var w: float = 1.05 if k % 2 == 0 else 0.62
		block(p, Vector3(w, h - 0.05, 0.62), Vector3(x - sx * (w * 0.5 - 0.10), y + h * 0.5, z - 0.18), m)
		y += h
		k += 1


static func _pointed(w: float, h: float, n: int = 7) -> PackedVector3Array:
	# up the left side, over the point, down the right: a pointed arch standing on y = 0
	var pts := PackedVector3Array([Vector3(-w * 0.5, 0, 0)])
	var spring: float = maxf(0.0, h - w * 0.95)
	for k in n + 1:
		var a: float = float(k) / n
		pts.append(Vector3(-w * 0.5 + w * 0.5 * (1.0 - cos(a * PI * 0.5)) , spring + (h - spring) * sin(a * PI * 0.5), 0))
	for k2 in n:
		var a2: float = float(n - 1 - k2) / n
		pts.append(Vector3(w * 0.5 - w * 0.5 * (1.0 - cos(a2 * PI * 0.5)), spring + (h - spring) * sin(a2 * PI * 0.5), 0))
	pts.append(Vector3(w * 0.5, 0, 0))
	return pts


## A lancet: glass with a fire behind it (or the dark), set back in a splayed frame, with bars and a sill.
static func window(p: Node3D, pos: Vector3, yaw: float, w: float, h: float, trim: Material, glass: String = "lit") -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	p.add_child(n)
	var arch := _pointed(w, h)
	var f := VillageHomes.Faces.new()
	for k in arch.size() - 1:
		f.poly([Vector3(0, h * 0.35, 0.05), arch[k] + Vector3(0, 0, 0.05), arch[k + 1] + Vector3(0, 0, 0.05)], Vector3.BACK, Color.WHITE, clampf(arch[k].y / h, 0, 1), clampf(arch[k + 1].y / h, 0, 1))
	put(n, f.plain(), mat(glass))
	var fat: Array = []
	for k2 in arch.size():
		fat.append(Vector2(0.13, 0.17))
	put(n, MeshKit.tube(arch, fat, 6, Vector3.BACK), trim, Vector3(0, 0, 0.10))
	block(n, Vector3(0.09, h * 0.90, 0.10), Vector3(0, h * 0.45, 0.10), trim, Vector3.ZERO, 0.0)
	var y: float = h * 0.22
	while y < h * 0.72:
		block(n, Vector3(w * 0.94, 0.07, 0.09), Vector3(0, y, 0.10), trim, Vector3.ZERO, 0.0)
		y += maxf(0.55, h * 0.2)
	block(n, Vector3(w + 0.6, 0.20, 0.46), Vector3(0, -0.12, 0.16), trim)


## The great round window: a rim, twelve spokes, a ring of petals, the light behind.
static func rose(p: Node3D, pos: Vector3, r: float, trim: Material, gold: Material) -> void:
	var n := Node3D.new()
	n.position = pos
	p.add_child(n)
	put(n, MeshKit.column([[0.0, r, r], [0.04, r * 0.99, r * 0.99]], 36), mat("lit"), Vector3(0, 0, 0.02), Vector3(PI * 0.5, 0, 0))
	put(n, MeshKit.ring(r + 0.14, r + 0.14, Vector2(0.24, 0.30), 40), trim, Vector3(0, 0, 0.10), Vector3(PI * 0.5, 0, 0))
	put(n, MeshKit.ring(r + 0.48, r + 0.48, Vector2(0.12, 0.14), 40), trim, Vector3(0, 0, 0.06), Vector3(PI * 0.5, 0, 0))
	put(n, MeshKit.ring(r * 0.30, r * 0.30, Vector2(0.09, 0.09), 24), gold, Vector3(0, 0, 0.16), Vector3(PI * 0.5, 0, 0))
	for k in 12:
		var a: float = TAU * k / 12.0
		var o := Vector3(sin(a), cos(a), 0)
		put(n, MeshKit.tube(PackedVector3Array([o * r * 0.32, o * r * 0.72]), [0.055, 0.065], 6), trim, Vector3(0, 0, 0.12))
		put(n, MeshKit.ring(r * 0.17, r * 0.17, Vector2(0.05, 0.06), 14), trim, o.rotated(Vector3.BACK, PI / 12.0) * r * 0.80 + Vector3(0, 0, 0.12), Vector3(PI * 0.5, 0, 0))
	put(n, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), mat("lit"), Vector3(0, 0, 0.14), Vector3.ZERO, Vector3(r * 0.42, r * 0.42, 0.24))


## A buttress in three stages, each with a weathered slope on top. `pos` is its foot against the wall; it stands out along +z of `yaw`.
static func buttress(p: Node3D, pos: Vector3, yaw: float, tall: float, out: float, wide: float, m: Material, trim: Material, cap: Color = Color(0.82, 0.75, 0.66)) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	p.add_child(n)
	var ys: Array = [-DEEP, tall * 0.42, tall * 0.76, tall]
	for k in 3:
		var d: float = out * [1.0, 0.68, 0.38][k]
		var w: float = wide * [1.0, 0.88, 0.76][k]
		var h: float = float(ys[k + 1]) - float(ys[k])
		block(n, Vector3(w, h, d + 0.5), Vector3(0, float(ys[k]) + h * 0.5, d * 0.5 - 0.25), m)
		var up: float = out * 0.34
		var f := VillageHomes.Faces.new()
		var y0: float = float(ys[k + 1])
		var hw: float = w * 0.5 + 0.09
		var a := Vector3(-hw, y0 - 0.02, d + 0.10)
		var b := Vector3(hw, y0 - 0.02, d + 0.10)
		var back: float = out * [0.68, 0.38, 0.0][k] - 0.04
		var e := Vector3(hw, y0 + up, back)
		var g := Vector3(-hw, y0 + up, back)
		f.poly([a, b, e, g], Vector3(0, 1, 1), cap)
		f.poly([a, b, b - Vector3(0, 0.16, 0), a - Vector3(0, 0.16, 0)], Vector3.BACK, cap.darkened(0.22))
		f.poly([b, e, Vector3(hw, y0 - 0.16, back), b - Vector3(0, 0.16, 0)], Vector3.RIGHT, cap.darkened(0.18))
		f.poly([a, g, Vector3(-hw, y0 - 0.16, back), a - Vector3(0, 0.16, 0)], Vector3.LEFT, cap.darkened(0.18))
		put(n, f.mesh(), mat("slate"))
	block(n, Vector3(wide * 1.1, 0.8 + DEEP, out + 0.8), Vector3(0, 0.4 - DEEP * 0.5, out * 0.5 - 0.2), m)
	var cs := WorldProps.collider(p, Vector3(wide, tall * 0.9 + DEEP, out), Basis(Vector3.UP, yaw) * Vector3(0, tall * 0.45 - DEEP * 0.5, out * 0.5) + pos, Vector3(0, yaw, 0))
	cs.name = "Buttress"
	if trim != null:
		block(n, Vector3(wide * 1.02, 0.20, out + 0.2), Vector3(0, 0.95, out * 0.5), trim)


## Merlons along the top of a wall, from a to b (their feet). One in seven has gone.
static func crenels(p: Node3D, a: Vector3, b: Vector3, m: Material, trim: Material, big: float = 1.1, solid: bool = true) -> void:
	var far: float = a.distance_to(b)
	var yaw: float = atan2(-(b.z - a.z), b.x - a.x)
	var n: int = maxi(1, int(far / (big * 1.75)))
	block(p, Vector3(far + 0.2, 0.30, 1.0), (a + b) * 0.5 + Vector3(0, 0.05, 0), trim, Vector3(0, yaw, 0))
	for k in n:
		if (k * 5 + int(absf(a.x * 3.0))) % 7 == 3:
			continue
		var q: Vector3 = a.lerp(b, (k + 0.5) / n)
		var h: float = big * (0.95 + 0.12 * sin(k * 2.9))
		block(p, Vector3(big, h, 0.62), q + Vector3(0, 0.2 + h * 0.5, 0), m, Vector3(0, yaw + 0.03 * sin(k * 5.0), 0), 0.05)
		block(p, Vector3(big + 0.14, 0.15, 0.76), q + Vector3(0, 0.24 + h, 0), trim, Vector3(0, yaw, 0.02 * sin(k * 3.0)))
	if solid:
		WorldProps.collider(p, Vector3(far, big, 0.5), (a + b) * 0.5 + Vector3(0, 0.2 + big * 0.5, 0), Vector3(0, yaw, 0))


## Slates over a sloping rectangle: `o` its lower corner, `along` the eaves, `up` the slope, `out` the way it looks.
static func slates(f: VillageHomes.Faces, o: Vector3, along: Vector3, up: Vector3, out: Vector3, wide: float, tall: float, rng: RandomNumberGenerator, low: Color, high: Color) -> void:
	var nu: int = maxi(2, int(round(along.length() / wide)))
	var nv: int = maxi(2, int(round(up.length() / tall)))
	var du: Vector3 = along / nu
	var dv: Vector3 = up / nv
	var su: Vector3 = du.normalized()
	for j in nv:
		for i in range(-1 if j % 2 == 1 else 0, nu):
			var from: float = i + (0.5 if j % 2 == 1 else 0.0)
			var x0: float = clampf(from, 0.0, nu)
			var x1: float = clampf(from + 1.0, 0.0, nu)
			if x1 - x0 < 0.1:
				continue
			var col: Color = low.lerp(high, rng.randf()) if rng.randf() > 0.06 else Color(0.42, 0.40, 0.33)
			var lift: float = 0.07 + rng.randf() * 0.045
			var slip: Vector3 = -dv.normalized() * rng.randf_range(0.02, 0.16)
			var a: Vector3 = o + du * x0 + dv * j + out * lift + slip + su * 0.018
			var b: Vector3 = o + du * x1 + dv * j + out * lift + slip - su * 0.018
			var c: Vector3 = o + du * x1 + dv * minf(nv, j + 1.45) + out * 0.02 - su * 0.018
			var d: Vector3 = o + du * x0 + dv * minf(nv, j + 1.45) + out * 0.02 + su * 0.018
			f.poly([a, b, c, d], out, col)
			f.poly([a, b, b - out * 0.10, a - out * 0.10], -dv, col.darkened(0.45))
			f.poly([a, d, d - out * 0.08, a - out * 0.08], -du, col.darkened(0.30))
			f.poly([b, c, c - out * 0.08, b - out * 0.08], du, col.darkened(0.30))


## A gabled building's top: the pointed end wall at `pos`.z looking +z, `wide` across, its eaves at `pos`.y, rising
## `rise`, and a slate roof running `deep` back from it, a coping up both edges and a ridge.
static func gable(p: Node3D, pos: Vector3, wide: float, rise: float, deep: float, m: Material, trim: Material, low: Color = Color(0.22, 0.27, 0.37), high: Color = Color(0.36, 0.41, 0.52), both: bool = false) -> void:
	var hw: float = wide * 0.5
	var thick := 0.9
	var fine: float = clampf(wide / 11.0, 0.55, 1.0)          # small buildings have smaller stones
	var verts := PackedVector3Array()
	var ends: Array = [0.0] if not both else [0.0, -deep + thick]
	for z0: float in ends:
		var wf := VillageHomes.Faces.new()
		var l := Vector3(-hw, 0, z0)
		var r := Vector3(hw, 0, z0)
		var t := Vector3(0, rise, z0)
		var back := Vector3(0, 0, -thick)
		wf.poly([l, r, t], Vector3.BACK, Color.WHITE)
		wf.poly([l + back, r + back, t + back], Vector3.FORWARD, Color.WHITE)
		wf.poly([l, t, t + back, l + back], Vector3(-1, 1, 0), Color.WHITE)
		wf.poly([r, t, t + back, r + back], Vector3(1, 1, 0), Color.WHITE)
		put(p, wf.plain(), m, pos)
		for sx: float in [-1.0, 1.0]:                 # the coping, in stones
			var from := Vector3(sx * (hw + 0.42), -0.20, z0 - 0.38)
			var to := Vector3(sx * 0.10, rise + 0.34, z0 - 0.38)
			var count: int = maxi(3, int(from.distance_to(to) / (1.1 * fine)))
			for k in count:
				var q: Vector3 = from.lerp(to, (k + 0.5) / count)
				block(p, Vector3(from.distance_to(to) / count - 0.04, 0.34 * fine, 1.30 if wide > 8.0 else 1.05), pos + q, trim, Vector3(0, 0, atan2(to.y - from.y, to.x - from.x) + 0.012 * sin(k * 4.0)))
			block(p, Vector3(0.95, 0.70, 1.45) * Vector3(fine, fine, 0.8 + 0.2 * fine), pos + Vector3(sx * (hw + 0.22), -0.32, z0 - 0.38), trim)
		put(p, MeshKit.gem(6, 0.5, 1.2, 0.5, 0.15), trim, pos + Vector3(0, rise + 0.95 * fine, z0 - 0.38), Vector3.ZERO, Vector3(0.9, 1.1, 0.9) * fine * fine)
	var f := VillageHomes.Faces.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(pos.x * 7.0 + pos.y * 13.0 + wide * 5.0)) + 3
	for sx2: float in [-1.0, 1.0]:
		var eave := Vector3(sx2 * (hw + 0.30), -0.26, -deep if sx2 > 0.0 else -0.7)
		var along := Vector3(0, 0, deep - 0.7) * (1.0 if sx2 > 0.0 else -1.0)
		var up := Vector3(-sx2 * (hw + 0.30), rise + 0.26, 0)
		slates(f, eave, along, up, Vector3(sx2 * rise, hw, 0).normalized(), 0.62, 0.62, rng, low, high)
		f.poly([eave, eave + along, eave + along + up, eave + up], Vector3(-sx2 * rise, -hw, 0), Color(0.12, 0.10, 0.10))
	put(p, f.mesh(), mat("slate"), pos)
	put(p, MeshKit.tube(PackedVector3Array([Vector3(0, rise + 0.10, -0.6), Vector3(0, rise + 0.02, -deep * 0.5), Vector3(0, rise + 0.08, -deep)]), [0.20, 0.18, 0.20], 7), trim, pos)
	for z: float in [0.0, -deep]:
		verts.append_array(PackedVector3Array([Vector3(-hw - 0.3, -0.2, z), Vector3(hw + 0.3, -0.2, z), Vector3(0, rise + 0.12, z)]))
	hull(p, verts, pos)


static func hull(p: Node3D, pts: PackedVector3Array, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	cs.shape = sh
	cs.position = pos
	p.add_child(cs)


## A round tower: battered foot, rings, slits with light in them, a corbelled head; then a slate cone (`roof` metres
## high), or crenels if roof is 0, or if it is negative a top that fell in long ago.
static func tower(p: Node3D, pos: Vector3, r: float, tall: float, roof: float, m: Material, trim: Material, slits: Array = [], glass: String = "lit", low: Color = Color(0.22, 0.27, 0.37), high: Color = Color(0.36, 0.41, 0.52)) -> void:
	put(p, MeshKit.column([[-DEEP, r * 1.22, r * 1.22], [0.0, r * 1.18, r * 1.18], [1.6, r * 1.02, r * 1.02], [tall * 0.6, r * 0.97, r * 0.97], [tall, r * 0.95, r * 0.95]], 24), m, pos)
	WorldProps.cyl(p, r * 1.0, tall + DEEP, pos - Vector3(0, DEEP, 0))
	for y: float in [1.7, tall * 0.42, tall * 0.74]:
		put(p, MeshKit.ring(r * 1.00, r * 1.00, Vector2(0.16, 0.15), 28), trim, pos + Vector3(0, y, 0))
	for e: Array in slits:                             # [bearing, height]
		var a: float = e[0]
		window(p, pos + dir(a) * r * 0.955 + Vector3(0, e[1], 0), a, 0.62, 1.9, trim, glass)
	if roof < 0.0:
		# broken: a ragged crown of courses, no two the same height, and what came down lying at the foot
		for k in 18:
			var a2: float = TAU * k / 18.0
			var h: float = 0.5 + 1.9 * absf(sin(k * 1.7)) * absf(cos(k * 0.6 + 0.4))
			block(p, Vector3(r * 0.36, h, 0.75), pos + dir(a2) * r * 0.80 + Vector3(0, tall + h * 0.5 - 0.1, 0), m, Vector3(0, a2, 0.05 * sin(k * 3.0)), 0.08)
		put(p, MeshKit.column([[tall - 0.5, r * 0.8, r * 0.8], [tall - 0.45, r * 0.7, r * 0.7]], 18), mat("dark"), pos)
		return
	var n: int = int(r * 6.5)
	for k2 in n:
		var a3: float = TAU * k2 / n
		block(p, Vector3(0.34, 0.75, 0.62), pos + dir(a3) * r * 1.04 + Vector3(0, tall - 0.35, 0), trim, Vector3(0, a3, 0))
	put(p, MeshKit.column([[tall, r * 1.17, r * 1.17], [tall + 0.12, r * 1.21, r * 1.21], [tall + 1.0, r * 1.19, r * 1.19], [tall + 1.12, r * 1.23, r * 1.23], [tall + 1.2, r * 1.18, r * 1.18]], 28), m, pos)
	WorldProps.cyl(p, r * 1.18, 1.2, pos + Vector3(0, tall, 0))
	if roof <= 0.0:
		for k3 in n / 2:
			var a4: float = TAU * k3 / (n / 2)
			block(p, Vector3(r * 0.42, 0.95, 0.5), pos + dir(a4) * r * 1.05 + Vector3(0, tall + 1.6, 0), m, Vector3(0, a4, 0), 0.05)
		return
	var y0: float = tall + 1.15
	var cone: Array = [[y0 - 0.25, r * 1.36], [y0 + roof * 0.22, r * 0.98], [y0 + roof * 0.62, r * 0.42], [y0 + roof, 0.06]]
	var paint := func(_row: int, _n: int, rng: RandomNumberGenerator) -> Color:
		return low.lerp(high, rng.randf()) if rng.randf() > 0.06 else Color(0.42, 0.40, 0.33)
	put(p, VillageHomes.shingles(cone, maxi(7, int(roof / 0.62)), 0.62, paint, int(absf(pos.x * 3.0)) + 5, false), mat("slate"), pos)
	put(p, MeshKit.column([[y0 - 0.30, r * 1.33, r * 1.33], [y0 + roof * 0.22, r * 0.95, r * 0.95], [y0 + roof * 0.62, r * 0.39, r * 0.39], [y0 + roof - 0.1, 0.04, 0.04]], 24), mat("1a1c24"), pos)
	var pts := PackedVector3Array()
	for e2: Array in cone:
		for k4 in 10:
			pts.append(dir(TAU * k4 / 10.0) * float(e2[1]) + Vector3(0, e2[0], 0))
	hull(p, pts.slice(0, 20), pos)
	hull(p, pts.slice(10), pos)
	put(p, MeshKit.tube(PackedVector3Array([Vector3(0, y0 + roof - 0.3, 0), Vector3(0, y0 + roof + 1.1, 0)]), [0.09, 0.03], 6), WorldProps.mat("gold"), pos)
	put(p, WorldProps.ball(), WorldProps.mat("gold"), pos + Vector3(0, y0 + roof + 0.25, 0), Vector3.ZERO, Vector3.ONE * 0.22)


## Half an arch leaning from a pier to a wall.
static func flyer(p: Node3D, a: Vector3, b: Vector3, m: Material, trim: Material) -> void:
	var pts := PackedVector3Array()
	var fat: Array = []
	for k in 9:
		var u: float = k / 8.0
		pts.append(a.lerp(b, u) - Vector3(0, sin(u * PI) * a.distance_to(b) * 0.10 + (1.0 - u) * 0.2, 0))
		fat.append(Vector2(0.38, 0.34))
	var side: Vector3 = (b - a).cross(Vector3.UP).normalized()
	put(p, MeshKit.tube(pts, fat, 4, side), m)
	put(p, MeshKit.tube(PackedVector3Array([a + Vector3(0, 0.42, 0), b + Vector3(0, 0.52, 0)]), [Vector2(0.46, 0.13), Vector2(0.46, 0.13)], 4, side), trim)


## Ivy gone up a wall (its face at z = 0 of `pos`/`yaw`): leaves by the hundred, thick at the foot and thinning upward.
static func ivy(p: Node3D, pos: Vector3, yaw: float, wide: float, tall: float, seed_: int, count: int = 260) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var f := VillageHomes.Faces.new()
	var basis := Basis(Vector3.UP, yaw)
	for k in count:
		var u: float = pow(rng.randf(), 1.5)
		var stem: float = floorf(rng.randf() * 6.0) / 6.0 - 0.42
		var x: float = wide * (stem + 0.10 * sin(u * 9.0 + stem * 20.0) + rng.randf_range(-0.07, 0.07)) * (1.0 - u * 0.35)
		var c := Vector3(x, u * tall, 0.07 + rng.randf() * 0.12)
		var s: float = rng.randf_range(0.13, 0.27)
		var turn: float = rng.randf_range(-0.9, 0.9)
		var dn := Vector3(sin(turn), -cos(turn), 0.35).normalized() * s
		var sd := Vector3(cos(turn), sin(turn), rng.randf_range(-0.3, 0.3)) * s * 0.72
		var green: Color = Color(0.20, 0.40, 0.14).lerp(Color(0.42, 0.55, 0.20), rng.randf())
		if rng.randf() < 0.12:
			green = Color(0.72, 0.30, 0.12)
		f.poly([basis * (c - dn * 0.6), basis * (c + sd), basis * (c + dn), basis * (c - sd)], basis * Vector3.BACK, green)
	put(p, f.mesh(), mat("ivy"), pos).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A long banner with a phoenix's wings on it, frayed at the foot. Its pole is at pos.
static func banner(p: Node3D, pos: Vector3, yaw: float, wide: float, tall: float, dye: Color, sign_: Color) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	p.add_child(n)
	put(n, MeshKit.tube(PackedVector3Array([Vector3(-wide * 0.62, 0, 0.28), Vector3(wide * 0.62, 0, 0.28)]), [0.06, 0.06], 6), WorldProps.mat("dark_wood"))
	var f := VillageHomes.Faces.new()
	var cols := 8
	var rows := 14
	var at := func(i: int, j: int) -> Vector3:
		var u: float = float(i) / cols - 0.5
		var w: float = float(j) / rows
		var fray: float = 0.35 * absf(sin(i * 2.3)) if j == rows else 0.0
		return Vector3(u * wide, -w * tall - fray + absf(u) * 0.12 * w, 0.28 + 0.10 * sin(u * 9.0 + w * 4.0) * (0.2 + w) + 0.10 * sin(w * 7.0))
	for i in cols:
		for j in rows:
			var edge: bool = i == 0 or i == cols - 1
			var c: Color = sign_.darkened(0.2) if edge else dye.darkened(0.10 * sin(i * 1.9) * sin(j * 1.3) + 0.05)
			f.poly([at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)], Vector3.BACK, c)
	put(n, f.mesh(), mat("ivy"))
	var g: ShaderMaterial = WorldProps.mat("gold")
	for sx: float in [-1.0, 1.0]:
		for k in 4:
			var tip := Vector3(sx * wide * (0.36 - 0.04 * k), -tall * (0.20 + 0.085 * k), 0.46)
			put(n, MeshKit.tube(MeshKit.bezier(Vector3(sx * 0.05, -tall * 0.36, 0.44), Vector3(sx * wide * 0.12, -tall * 0.30, 0.46), tip + Vector3(0, -tall * 0.05, 0), tip, 6), MeshKit.taper(7, Vector2(0.02, 0.01), Vector2(0.07, 0.015), 0.5), 6, Vector3.UP), g)
	put(n, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), g, Vector3(0, -tall * 0.36, 0.46), Vector3.ZERO, Vector3(0.24, 0.34, 0.10))


## Boulders heaped against the foot of something from a to b, so that where stone meets hill is not a straight line.
static func rubble(p: Node3D, a: Vector3, b: Vector3, big: float, n: int, seed_: int, m: Material = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for k in n:
		var q: Vector3 = a.lerp(b, (k + rng.randf()) / n) + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.5, 0.5)) * big
		var s: float = big * rng.randf_range(0.45, 1.1)
		var scl := Vector3(s * rng.randf_range(0.9, 1.4), s * rng.randf_range(0.6, 1.0), s)
		put(p, WorldProps.mesh("rubble_%d" % (k % 4), func() -> Mesh: return MeshKit.blob(70 + k % 4, 0.26, 1.3, 0.3)), m if m != null else mat("rock"), q, Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3)), scl)
		if s > 0.5:
			var cs := CollisionShape3D.new()
			var sh := SphereShape3D.new()
			sh.radius = (scl.x + scl.y + scl.z) / 3.0 * 0.82
			cs.shape = sh
			cs.position = q
			p.add_child(cs)


## When all of it is up: one mesh for each material, however many stones went into it. Without this a building is a
## thousand draws.
static func settle(p: Node3D) -> void:
	var found: Array = []
	WorldProps._gather(p, Transform3D.IDENTITY, found)
	var groups: Dictionary = {}
	for e: Array in found:
		var mi: MeshInstance3D = e[0]
		var key: Array = [mi.material_override, mi.cast_shadow]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(e)
	for key2: Array in groups:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for e2: Array in groups[key2]:
			var old: MeshInstance3D = e2[0]
			for s in old.mesh.get_surface_count():
				WorldProps.append(st, old.mesh, s, e2[1])
			old.get_parent().remove_child(old)
			old.free()
		var one := MeshInstance3D.new()
		one.mesh = st.commit()
		one.material_override = key2[0]
		one.cast_shadow = int(key2[1]) as GeometryInstance3D.ShadowCastingSetting
		p.add_child(one)
