class_name Axe
extends Node3D
## Felling. `bite` is one blow (a chip, a notch that grows, a knock), and an Axe node is the tree itself on its way down: it
## creaks, leans, goes over away from her with all its weight, thumps, and a moment after is leaves and dust.

const CUT := 0.34                  # how high the stump stands
const CREAK := 0.55

static var _chip: ArrayMesh
static var _blades: Dictionary = {}

var way := Vector3.FORWARD         # which way it goes
var far := 1.5                     # how far over, before something (mostly the ground) stops it
var length := 4.0
var leaf: ShaderMaterial
var floor_y := 0.0
var _over := 0.0
var _speed := 0.0
var _t := 0.0
var _landed := -1.0
var _spine: PackedVector3Array


static func bark() -> ShaderMaterial:
	return WorldProps.mat("dark_wood")


static func fresh() -> ShaderMaterial:
	if not _blades.has("fresh"):
		_blades["fresh"] = Mats.toon(Color(0.93, 0.76, 0.50), {"outline": 0.0, "grain": 0.25, "grain_scale": 9.0})
	return _blades["fresh"]


## A blow on wood that will not give.
static func thock(b: Node3D, from: Node3D) -> void:
	Sfx.play("chop", -9.0, randf_range(0.62, 0.70))
	var f: Vector3 = from.global_basis.z
	var at: Vector3 = from.global_position + Vector3(0, 0.95, 0) + f.normalized() * 1.0
	_chips(b.get_parent(), at, from.global_position, from.global_position.y, 3)


## How thick a trunk is `h` metres up.
static func thick_at(line: PackedVector3Array, thick: Array, h: float) -> float:
	for k in range(1, line.size()):
		if line[k].y >= h:
			return lerpf(thick[k - 1], thick[k], clampf((h - line[k - 1].y) / maxf(0.01, line[k].y - line[k - 1].y), 0.0, 1.0))
	return float(thick[thick.size() - 1])


## One blow at the tree standing at `foot`, `r` thick, from someone at `from`. `u`: how far through it is now (0..1).
static func bite(area: Node, foot: Vector3, r: float, from: Vector3, u: float, notch: Node3D) -> Node3D:
	Sfx.play("chop", -5.0, randf_range(0.92, 1.1))
	var to: Vector3 = from - foot
	to.y = 0.0
	to = to.normalized() if to.length() > 0.05 else Vector3.BACK
	if notch == null or not is_instance_valid(notch):
		notch = MeshInstance3D.new()
		area.add_child(notch)
		notch.global_position = foot + Vector3(0, 0.72, 0)
		notch.rotation.y = atan2(to.x, to.z)
		if not _blades.has("cut"):
			_blades["cut"] = Mats.toon(Color.WHITE, {"outline": 0.0, "grain": 0.2, "grain_scale": 9.0, "rim": 0.0, "double_sided": true})
		(notch as MeshInstance3D).material_override = _blades["cut"]
	(notch as MeshInstance3D).mesh = _cut(r, u)
	_chips(area, foot + Vector3(0, 0.8, 0) + to * r, foot, foot.y, 5)
	return notch


## The cut itself, wrapped round the trunk it is in: a pale face sloping in from above, another from below, bark-dark between.
static func _cut(r: float, u: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var wide: float = lerpf(0.75, 1.5, u)
	var tall: float = lerpf(0.05, 0.15, u) * (0.6 + r)
	var rows: Array = [[1.0, 1.03, Color(0.45, 0.29, 0.18)], [0.84, 1.03, Color(0.80, 0.62, 0.40)], [0.14, 0.97, Color(0.66, 0.48, 0.30)], [0.10, 0.97, Color(0.17, 0.09, 0.06)],
		[-0.10, 0.97, Color(0.17, 0.09, 0.06)], [-0.14, 0.97, Color(0.98, 0.84, 0.58)], [-0.84, 1.03, Color(0.95, 0.80, 0.54)], [-1.0, 1.03, Color(0.45, 0.29, 0.18)]]
	var n := 12
	for i in n + 1:
		var a: float = (float(i) / n * 2.0 - 1.0) * wide
		var open: float = sqrt(maxf(0.0, 1.0 - pow(float(i) / n * 2.0 - 1.0, 2.0)))
		for row: Array in rows:
			var rr: float = r * (float(row[1]) + 0.035) + 0.012
			v.append(Vector3(sin(a) * rr, float(row[0]) * tall * open + 0.012 * sin(i * 2.1), cos(a) * rr))
			uv.append(Vector2.ZERO)
			col.append((row[2] as Color).srgb_to_linear())
	var m: int = rows.size()
	for i in n:
		for j in m - 1:
			var q: int = i * m + j
			idx.append_array(PackedInt32Array([q, q + 1, q + m, q + 1, q + m + 1, q + m]))
	return MeshKit.build(v, uv, idx, col)


static func _chips(area: Node, at: Vector3, from: Vector3, floor_at: float, n: int) -> void:
	if _chip == null:
		_chip = MeshKit.round_box(Vector3(0.11, 0.03, 0.06), 0.01, 0.2, 5)
	var bits: Array = []
	for k in n:
		bits.append([_chip, Vector3(randf_range(-0.08, 0.08), randf_range(-0.05, 0.08), randf_range(-0.08, 0.08))])
	WorldBreak.burst(area, at, Basis(Vector3.UP, randf() * TAU), bits, fresh() if n > 3 else bark(), from, Color(0.6, 0.48, 0.34), {"speed": 1.6, "up": 2.2, "floor": floor_at - at.y, "low": 0.02, "dust": 0.25, "hold": 0.9})


## Leaves let go from a crown at `at`, drifting down to `floor_at`.
static func shed(area: Node, at: Vector3, spread: float, floor_at: float, mat: ShaderMaterial, n: int, size: float = 0.30) -> void:
	if mat == null:
		return
	if not _blades.has("leaf"):
		var s := Foliage.Sheaf.new()
		s.blade(Foliage.BROAD, Vector3(0, 0, -0.5), Vector3(0, 0, 1), Vector3.UP, 1.0, Vector3.UP, Color(0.8, 0.8, 0.8), 0.1)
		_blades["leaf"] = s.mesh()
	var bits: Array = []
	for k in n:
		bits.append([_blades["leaf"], Vector3(randf_range(-1, 1), randf_range(-0.4, 0.6), randf_range(-1, 1)) * spread / size])
	WorldBreak.burst(area, at, Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * size), bits, mat, at, Color.WHITE,
		{"speed": 0.6, "up": 0.6, "gravity": 4.5, "drag": 2.6, "rest": 0.0, "low": 0.03, "dust": 0.0, "hold": 0.7 + sqrt(maxf(0.2, at.y - floor_at)) * 0.95, "floor": floor_at - at.y})


## The jolt that goes up into the crown.
static func shudder(crown: Node3D, from: Vector3) -> void:
	if not crown.has_meta("still"):
		crown.set_meta("still", crown.position)
	var rest: Vector3 = crown.get_meta("still")
	var push: Vector3 = crown.global_position - from
	push.y = 0.0
	push = push.normalized() * 0.09
	crown.create_tween().tween_method(func(u: float) -> void: crown.position = rest + push * sin(u * 22.0) * (1.0 - u), 0.0, 1.0, 0.45)


## The part of a trunk between two heights, as a tube.
static func _length_of(line: PackedVector3Array, thick: Array, lo: float, hi: float) -> ArrayMesh:
	var pts := PackedVector3Array()
	var rs: Array = []
	for k in line.size():
		if k > 0 and line[k - 1].y < lo and line[k].y > lo:
			var u: float = (lo - line[k - 1].y) / (line[k].y - line[k - 1].y)
			pts.append(line[k - 1].lerp(line[k], u))
			rs.append(lerpf(thick[k - 1], thick[k], u))
		if line[k].y >= lo and line[k].y <= hi:
			pts.append(line[k])
			rs.append(float(thick[k]))
		if k > 0 and line[k - 1].y < hi and line[k].y > hi:
			var u2: float = (hi - line[k - 1].y) / (line[k].y - line[k - 1].y)
			pts.append(line[k - 1].lerp(line[k], u2))
			rs.append(lerpf(thick[k - 1], thick[k], u2))
	if pts.size() < 2:
		return null
	return MeshKit.tube(pts, rs, 8)


## What is left standing: low enough to step over.
static func stump(b: Node3D, line: PackedVector3Array, thick: Array) -> void:
	var low: ArrayMesh = _length_of(line, thick, -9.0, CUT)
	if low == null:
		return
	WorldProps.part(b, low, bark())
	var r: float = float(thick[mini(1, thick.size() - 1)])
	var mid := Vector3(0, CUT, 0)
	for k in line.size():
		if line[k].y > CUT:
			mid = line[maxi(k - 1, 0)].lerp(line[k], clampf((CUT - line[maxi(k - 1, 0)].y) / maxf(0.01, line[k].y - line[maxi(k - 1, 0)].y), 0.0, 1.0))
			r = lerpf(thick[maxi(k - 1, 0)], thick[k], 0.5)
			break
	# the cut face, with its rings, and a splinter where it tore
	for e: Array in [[1.0, 0.03, fresh()], [0.72, 0.036, bark()], [0.64, 0.042, fresh()], [0.36, 0.048, bark()], [0.29, 0.054, fresh()]]:
		WorldProps.part(b, WorldProps.mesh("stump_face", func() -> Mesh: return MeshKit.column([[-0.06, 1.0, 1.0], [0.0, 0.98, 0.98]], 12)), e[2], mid + Vector3(0, float(e[1]), 0), Vector3(r * float(e[0]), 1, r * float(e[0])))
	WorldProps.part(b, WorldProps.mesh("stump_splinter", func() -> Mesh: return MeshKit.column([[0.0, 0.05, 0.03], [0.15, 0.004, 0.004]], 5)), fresh(), mid + Vector3(r * 0.5, 0.0, r * 0.45), Vector3.ONE, Vector3(0.1, 0.4, -0.1))
	WorldProps.cyl(b, r, CUT, Vector3.ZERO)


## Down it goes. `foot`: where it stood; `tops`: its crown, as nodes already in the world; `body`: whose colliders are its own.
static func fell(area: Node, foot: Transform3D, line: PackedVector3Array, thick: Array, tops: Array, leaf_: ShaderMaterial, from: Vector3, body: CollisionObject3D, notch: Node3D) -> Axe:
	if notch != null and is_instance_valid(notch):
		notch.queue_free()
	var a := Axe.new()
	area.add_child(a)
	a.leaf = leaf_
	a.global_position = foot.origin + Vector3(0, CUT + 0.05, 0)
	a.length = line[line.size() - 1].y - CUT + (1.2 if leaf_ != null else 0.0)
	var away: Vector3 = foot.origin - from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.FORWARD
	a._choose(area, away, body)
	var up: ArrayMesh = _length_of(line, thick, CUT, 99.0)
	if up != null and not (tops.is_empty() and leaf_ == null):
		var mi := WorldProps.part(a, up, bark())
		mi.global_transform = Transform3D(foot.basis, foot.origin + Vector3(0, 0.05, 0))
	for n: Node3D in tops:
		var at: Transform3D = n.global_transform
		n.get_parent().remove_child(n)
		a.add_child(n)
		n.global_transform = at
	Sfx.play("creak", -4.0, clampf(4.5 / a.length, 0.7, 1.15))
	return a


## Which way, and how far: straight away from her if that is clear, else the clearest way that is not toward her.
func _choose(area: Node, away: Vector3, body: CollisionObject3D) -> void:
	var best := -1.0
	for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4]:
		var d: Vector3 = away.rotated(Vector3.UP, turn)
		var r: float = _reach(area, d, body)
		if r > best + 0.2:
			best = r
			way = d
			far = r
		if r > 1.35:
			break


func _reach(area: Node, d: Vector3, body: CollisionObject3D) -> float:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = maxf(0.7, length - 0.7)
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [body.get_rid()] if body != null else []
	var last := 0.35
	var th := 0.35
	while th < 1.75:
		var along: Vector3 = Vector3.UP * cos(th) + d * sin(th)
		var tip: Vector3 = global_position + along * length
		if area.has_method("height_at") and tip.y < float(area.call("height_at", tip.x, tip.z)) + 0.25:
			break
		q.transform = Transform3D(Basis(Quaternion(Vector3.UP, along)), global_position + along * (length * 0.5 + 0.35))
		for hit: Dictionary in space.intersect_shape(q, 8):
			var c: Object = hit["collider"]
			if c is StaticBody3D and not (c as Node).has_meta("terrain"):
				return last
		if body is Grove:
			for t in (body as Grove).trees:
				if t.down:
					continue
				var o: Vector3 = t.foot.origin - global_position
				var run: float = clampf(o.x * d.x + o.z * d.z, 0.0, length * sin(th))
				if run > 0.6 and Vector2(o.x - d.x * run, o.z - d.z * run).length() < 0.25 + t.girth() and run / tan(maxf(th, 0.4)) < 3.0:
					return last
		last = th
		th += 0.1
	return minf(last, 1.62)


func _process(delta: float) -> void:
	_t += delta
	var axis: Vector3 = Vector3.UP.cross(way).normalized()
	if _landed < 0.0:
		if _t < CREAK:
			_over = 0.05 * (_t / CREAK) + 0.012 * sin(_t * 26.0) * (1.0 - _t / CREAK)
			_speed = 0.12
		else:
			_speed += 13.0 / maxf(length, 2.5) * sin(_over + 0.08) * delta
			_over += _speed * delta
		if _over >= far:
			_over = far
			_landed = 0.0
			_land()
	else:
		_landed += delta
		# a heavy bounce, and it lies still
		var hop: float = maxf(0.0, sin(clampf(_landed / 0.28, 0.0, 1.0) * PI)) * 0.05
		_over = far - hop
		if _landed > 0.75:
			_go()
			return
	global_basis = Basis(axis, _over)


func _along(u: float) -> Vector3:
	return global_position + (Vector3.UP * cos(far) + way * sin(far)) * length * u


func _land() -> void:
	Sfx.play("thump", -1.0, clampf(4.5 / length, 0.7, 1.2))
	Sfx.play("rustle", -4.0, 0.7)
	var tip: Vector3 = _along(0.9)
	for u: float in [0.35, 0.65, 0.95]:
		var p: Vector3 = _along(u)
		WorldBreak.burst(get_parent(), Vector3(p.x, _ground(p), p.z), Basis.IDENTITY, [], null, p, Color(0.66, 0.58, 0.46), {"dust": 1.3 + length * 0.12})
	shed(get_parent(), tip, 1.4 + length * 0.08, _ground(tip), leaf, 16)


func _ground(p: Vector3) -> float:
	return float(get_parent().call("height_at", p.x, p.z)) if get_parent().has_method("height_at") else global_position.y - CUT


## Leaves and dust, and now and then what had been up there all along.
func _go() -> void:
	var tip: Vector3 = _along(0.88)
	Sfx.play("rustle", -4.0, 0.9)
	shed(get_parent(), tip + Vector3(0, 0.5, 0), 1.3 + length * 0.12, _ground(tip), leaf, 34)
	for u: float in [0.2, 0.5, 0.8]:
		var p: Vector3 = _along(u)
		_chips(get_parent(), p, p - way, _ground(p), 4)
		WorldBreak.burst(get_parent(), p, Basis.IDENTITY, [], null, p, Color(0.62, 0.56, 0.42), {"dust": 1.6 + length * 0.1})
	var roll: float = randf()
	var drop: Node3D = null
	if roll < 0.10:
		drop = HeartPickup.new()
	elif roll < 0.32:
		var s := Sunstone.new()
		s.value = 5 if roll > 0.27 else 1
		drop = s
	if drop != null:
		var g := Vector3(tip.x, _ground(tip), tip.z)
		if far < 1.2:
			g = global_position + way * 1.2       # (it came to rest against something: not in there)
			g.y = _ground(g)
		get_parent().add_child(drop)
		drop.global_position = tip
		WorldBreak.pop(drop, g, 0.8)
	queue_free()
