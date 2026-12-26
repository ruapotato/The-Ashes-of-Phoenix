class_name DoorLock
extends Node3D
## What makes a locked door look locked: chains crossed over it from wall to wall, on both of its faces, and a
## padlock hanging where they cross. A boss door has the same thing made for a palace: gilt chains, three of
## them, and a great lock with a burning feather over its keyhole.
##
## It stands in the doorway beside the door (not on it), its X axis along the wall, its foot on the sill.
##     rattle()          she pulled at it without a key
##     undo(from)        the key turns, the padlock drops, the chains fall; `undone` says when the door may move
##     vanish()          it was unlocked on some earlier visit: nothing is left of it
## The chains are links on a MultiMesh, moved by hand (a rope of points), and only while something is happening.

signal undone

const HALF := 1.93            # where the chains are made fast, either side of the middle
const FACE := 0.45            # how far in front of the middle of the door the chains hang
const OPENS_AT := 0.80        # seconds from the key going in to the door beginning to move
const LETS_GO_AT := 1.05      # ...to the wall-rings giving the chains up
const FADES_AT := 2.1         # ...to the links on the floor beginning to go
const ENDS_AT := 2.7

static var _meshes: Dictionary = {}
static var _mats: Dictionary = {}

var boss := false
var locked := true
var _links: MultiMesh
var _ropes: Array = []        # {at, was, rest: PackedVector3Array, cut: int, size: float, first: int}
var _padlocks: Array[Node3D] = []
var _shackles: Array[Node3D] = []
var _rings: Array[Node3D] = []
var _hang := Vector3.ZERO     # where the padlock hangs, on the near face
var _key: Node3D
var _side := 1.0              # which face she is unlocking
var _t := -1.0                # since the key went in
var _shake := 0.0             # what is left of a rattle
var _did: Dictionary = {}


func _init(p_boss: bool = false) -> void:
	boss = p_boss
	set_meta("nobake", true)
	_make_shared()
	var lines: Array = [[Vector2(-HALF, 2.92), Vector2(HALF, 0.62)], [Vector2(HALF, 2.92), Vector2(-HALF, 0.62)]]
	if boss:
		lines.append([Vector2(-HALF, 1.82), Vector2(HALF, 1.82)])
	var size: float = 1.32 if boss else 1.0
	var gap: float = 0.176 * size
	var total := 0
	for sz: float in [1.0, -1.0]:
		for k in lines.size():
			var a := Vector3(lines[k][0].x, lines[k][0].y, sz * (FACE + 0.05 * (k % 2)))
			var b := Vector3(lines[k][1].x, lines[k][1].y, sz * (FACE + 0.05 * (k % 2)))
			var n: int = int(a.distance_to(b) * 1.02 / gap)
			var pts := PackedVector3Array()
			for i in n + 1:
				var u: float = float(i) / n
				pts.append(a.lerp(b, u) - Vector3(0, 0.26 * 4.0 * u * (1.0 - u) * 0.75, 0))
			_ropes.append({"at": pts, "was": pts.duplicate(), "rest": pts.duplicate(), "cut": n / 2, "size": size, "first": total, "gap": a.distance_to(b) * 1.02 / n})
			total += n
			for e: Vector3 in [a, b]:
				_ring_bolt(e, size)
	_links = MultiMesh.new()
	_links.transform_format = MultiMesh.TRANSFORM_3D
	_links.mesh = _meshes["link"]
	_links.instance_count = total
	_links.custom_aabb = AABB(Vector3(-2.4, -0.3, -2.0), Vector3(4.8, 4.0, 4.0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _links
	mmi.material_override = _mats["gilt" if boss else "chain"]
	add_child(mmi)
	_hang = Vector3(0, 1.56, FACE + 0.13)
	for sz: float in [1.0, -1.0]:
		var p := _padlock()
		p.position = Vector3(0, _hang.y, sz * _hang.z)
		p.rotation.y = 0.0 if sz > 0.0 else PI
		add_child(p)
		_padlocks.append(p)
	_lay_links(1.0)
	set_process(false)


# ---------------------------------------------------------------- what it is made of

static func _make_shared() -> void:
	if not _mats.is_empty():
		return
	_mats["chain"] = Mats.toon(Color(0.47, 0.46, 0.50), {"color2": Color(0.27, 0.24, 0.27), "gradient": 0.7, "spec": 0.9, "outline": 0.010, "grain": 0.35, "grain_scale": 9.0})
	_mats["iron"] = Mats.toon(Color(0.27, 0.25, 0.28), {"spec": 0.7, "outline": 0.010, "grain": 0.40, "grain_scale": 7.0})
	_mats["brass"] = Mats.toon(Color(0.90, 0.62, 0.22), {"color2": Color(0.56, 0.32, 0.12), "gradient": 0.8, "spec": 0.9, "emission": Color(0.10, 0.05, 0.0), "outline": 0.012, "grain": 0.30, "grain_scale": 6.0})
	_mats["gilt"] = Mats.toon(Color(1.0, 0.72, 0.24), {"color2": Color(0.66, 0.36, 0.10), "gradient": 0.6, "spec": 0.9, "emission": Color(0.22, 0.11, 0.0), "outline": 0.012, "grain": 0.25, "grain_scale": 8.0})
	_mats["red"] = Mats.toon(Color(0.52, 0.09, 0.07), {"color2": Color(0.24, 0.04, 0.05), "gradient": 0.9, "spec": 0.7, "outline": 0.012, "grain": 0.35, "grain_scale": 6.0})
	_mats["hole"] = Mats.toon(Color(0.015, 0.01, 0.015), {"outline": 0.0, "rim": 0.0})
	_mats["ember"] = Mats.toon(Color(1.0, 0.5, 0.1), {"emission": Color(2.4, 0.8, 0.1), "outline": 0.0})
	_mats["feather"] = Mats.flame(Color(1.0, 0.30, 0.04), Color(1.0, 0.86, 0.36), 1.7, 0.008)
	_meshes["link"] = MeshKit.ring(0.072, 0.122, Vector2(0.027, 0.027), 12, 6)
	# the body of the lock: a fat rounded heart of brass, deeper in the middle than at the rim
	_meshes["body"] = MeshKit.tube(PackedVector3Array([Vector3(0, -0.50, 0), Vector3(0, -0.485, 0), Vector3(0, -0.42, 0), Vector3(0, -0.28, 0), Vector3(0, -0.08, 0), Vector3(0, 0.10, 0), Vector3(0, 0.19, 0), Vector3(0, 0.215, 0)]),
		[Vector2(0.07, 0.03), Vector2(0.15, 0.07), Vector2(0.24, 0.115), Vector2(0.325, 0.150), Vector2(0.365, 0.165), Vector2(0.350, 0.155), Vector2(0.295, 0.130), Vector2(0.20, 0.08)], 24, Vector3.RIGHT)
	var bow := PackedVector3Array([Vector3(-0.19, 0.0, 0)])
	for i in 11:
		var a: float = PI * i / 10.0
		bow.append(Vector3(-cos(a) * 0.19, 0.20 + sin(a) * 0.20, 0))
	bow.append(Vector3(0.19, 0.0, 0))
	var fat: Array = []
	fat.resize(bow.size())
	fat.fill(0.056)
	_meshes["bow"] = MeshKit.tube(bow, fat, 9, Vector3.BACK)
	_meshes["band_low"] = MeshKit.ring(0.318, 0.152, Vector2(0.030, 0.022), 30, 6)
	_meshes["band_high"] = MeshKit.ring(0.330, 0.148, Vector2(0.032, 0.024), 30, 6)
	_meshes["plate"] = MeshKit.column([[0.0, 0.165, 0.165], [0.018, 0.158, 0.158], [0.030, 0.12, 0.12]], 20)
	_meshes["plate_rim"] = MeshKit.ring(0.158, 0.158, Vector2(0.016, 0.016), 24, 6)
	_meshes["rivet"] = MeshKit.column([[0.0, 0.030, 0.030], [0.014, 0.024, 0.024], [0.022, 0.008, 0.008]], 8)
	_meshes["eye"] = MeshKit.column([[0.0, 0.052, 0.052], [0.006, 0.050, 0.050]], 14)
	_meshes["slot"] = MeshKit.tube(PackedVector3Array([Vector3(0, 0.0, 0), Vector3(0, -0.13, 0)]), [Vector2(0.018, 0.006), Vector2(0.036, 0.006)], 8, Vector3.RIGHT)
	_meshes["wall_plate"] = MeshKit.column([[-0.05, 0.17, 0.17], [0.025, 0.165, 0.165], [0.055, 0.12, 0.12], [0.085, 0.05, 0.05]], 12)
	_meshes["wall_ring"] = MeshKit.ring(0.105, 0.105, Vector2(0.034, 0.034), 16, 7)
	_meshes["key"] = MeshKit.column([[0.0, 0.022, 0.022], [0.34, 0.022, 0.022], [0.35, 0.034, 0.034], [0.38, 0.034, 0.034]], 8)
	_meshes["key_bow"] = MeshKit.ring(0.085, 0.085, Vector2(0.022, 0.018), 16, 6)
	_meshes["bit"] = MeshKit.round_box(Vector3(0.075, 0.05, 0.022), 0.008)


func _m(parent: Node3D, mesh: String, mat: String, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[mesh]
	mi.material_override = _mats[mat]
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


## The iron plate let into the wall, with the ring the chain hangs from.
func _ring_bolt(at: Vector3, size: float) -> void:
	var sx: float = signf(at.x)
	var hold := Node3D.new()
	hold.position = Vector3(sx * 2.0, at.y, at.z)
	hold.scale = Vector3.ONE * size
	add_child(hold)
	_m(hold, "wall_plate", "gilt" if boss else "iron", Vector3.ZERO, Vector3(0, 0, sx * PI * 0.5))
	_m(hold, "wall_ring", "gilt" if boss else "chain", Vector3(-sx * 0.12, -0.04, 0), Vector3(PI * 0.5, 0, 0))
	_rings.append(hold)


## The padlock, facing +Z, its origin where the chains go through the shackle.
func _padlock() -> Node3D:
	var p := Node3D.new()
	var s: float = 1.45 if boss else 1.0
	var body := Node3D.new()
	body.position.y = -0.42 * s
	body.scale = Vector3.ONE * s
	p.add_child(body)
	var bow := Node3D.new()
	bow.position = Vector3(0, 0.16, 0)
	body.add_child(bow)
	_m(bow, "bow", "gilt" if boss else "chain", Vector3.ZERO)
	_shackles.append(bow)
	_m(body, "body", "red" if boss else "brass", Vector3.ZERO)
	var trim: String = "gilt" if boss else "iron"
	_m(body, "band_low", trim, Vector3(0, -0.30, 0))
	_m(body, "band_high", trim, Vector3(0, 0.135, 0))
	_m(body, "plate", trim, Vector3(0, -0.075, 0.145), Vector3(PI * 0.5, 0, 0))
	_m(body, "plate_rim", "brass" if not boss else "gilt", Vector3(0, -0.075, 0.163), Vector3(PI * 0.5, 0, 0))
	for k in 6:
		var a: float = TAU * (k + 0.5) / 6.0
		_m(body, "rivet", "brass" if not boss else "gilt", Vector3(cos(a) * 0.128, -0.075 + sin(a) * 0.128, 0.166), Vector3(PI * 0.5, 0, 0), Vector3.ONE * 0.6)
	_m(body, "eye", "ember" if boss else "hole", Vector3(0, -0.045, 0.173), Vector3(PI * 0.5, 0, 0))
	_m(body, "slot", "ember" if boss else "hole", Vector3(0, -0.055, 0.180))
	if boss:
		_crest(body)
	return p


## Over the great lock: a feather, burning, between two wings of gold.
func _crest(body: Node3D) -> void:
	var plume := MeshInstance3D.new()
	plume.mesh = MeshKit.tube(MeshKit.bezier(Vector3(0, 0.08, 0.17), Vector3(0.05, 0.30, 0.22), Vector3(-0.07, 0.52, 0.21), Vector3(0.05, 0.78, 0.16), 12), MeshKit.taper(13, Vector2(0.03, 0.012), Vector2(0.105, 0.018), 0.45), 9, Vector3.RIGHT)
	plume.material_override = _mats["feather"]
	body.add_child(plume)
	var quill := MeshInstance3D.new()
	quill.mesh = MeshKit.tube(MeshKit.bezier(Vector3(0, 0.02, 0.18), Vector3(0.05, 0.30, 0.245), Vector3(-0.07, 0.50, 0.235), Vector3(0.03, 0.72, 0.18), 10), MeshKit.taper(11, Vector2(0.018, 0.012), Vector2(0.014, 0.010), 0.3), 6, Vector3.RIGHT)
	quill.material_override = _mats["gilt"]
	body.add_child(quill)
	for sx: float in [-1.0, 1.0]:
		for k in 5:
			var wing := MeshInstance3D.new()
			var tip := Vector3(sx * (0.98 - k * 0.09), 0.50 - k * 0.21, 0.04)
			wing.mesh = MeshKit.tube(MeshKit.bezier(Vector3(sx * 0.24, 0.02 - k * 0.055, 0.10), Vector3(sx * 0.46, 0.10 - k * 0.05, 0.13), Vector3(sx * 0.70, 0.30 - k * 0.15, 0.10), tip, 9), MeshKit.taper(10, Vector2(0.03, 0.022), Vector2(0.068, 0.020), 0.55), 8, Vector3.UP)
			wing.material_override = _mats["gilt"]
			body.add_child(wing)


# ---------------------------------------------------------------- the chains

## Sets every link along its rope. `size`: they shrink away at the end.
func _lay_links(size: float) -> void:
	for r: Dictionary in _ropes:
		var at: PackedVector3Array = r["at"]
		var first: int = r["first"]
		var s: float = maxf(0.001, float(r["size"]) * size)
		for i in at.size() - 1:
			var way: Vector3 = at[i + 1] - at[i]
			if t_cut() and i == int(r["cut"]):
				way = at[i] - at[i - 1]
			way = way.normalized() if way.length() > 0.001 else Vector3.DOWN
			var out: Vector3 = Vector3.BACK - way * way.z
			out = out.normalized() if out.length() > 0.05 else Vector3.RIGHT
			if i % 2 == 1:
				out = out.rotated(way, 1.25)
			else:
				out = out.rotated(way, -0.32)
			var across: Vector3 = out.cross(way)
			_links.set_instance_transform(first + i, Transform3D(Basis(across * s, out * s, way * s), (at[i] + at[i + 1]) * 0.5 if not (t_cut() and i == int(r["cut"])) else at[i]))


func t_cut() -> bool:
	return _did.has("cut")


func _swing(delta: float) -> void:
	var let_go: bool = _t > LETS_GO_AT
	var dt: float = minf(delta, 0.034)
	for r: Dictionary in _ropes:
		var at: PackedVector3Array = r["at"]
		var was: PackedVector3Array = r["was"]
		var rest: PackedVector3Array = r["rest"]
		var gap: float = r["gap"]
		var cut: int = r["cut"]
		var last: int = at.size() - 1
		var face: float = signf(rest[0].z)
		for i in at.size():
			var p: Vector3 = at[i]
			var v: Vector3 = (p - was[i]) * 0.985
			if p.y <= 0.06:
				v.x *= 0.4
				v.z *= 0.4
			was[i] = p
			at[i] = p + v + Vector3(0, -17.0 * dt * dt, 0)
		for pass_ in 7:
			if not let_go:
				at[0] = rest[0]
				at[last] = rest[last]
			for i in last:
				if i == cut:
					continue
				var d: Vector3 = at[i + 1] - at[i]
				var ln: float = maxf(d.length(), 0.0001)
				var fix: Vector3 = d * (0.5 * (ln - gap) / ln)
				at[i] += fix
				at[i + 1] -= fix
		for i in at.size():
			at[i].y = maxf(at[i].y, 0.045 + 0.03 * (i % 3))
			at[i].z = face * maxf(face * at[i].z, 0.40)
			at[i].x = clampf(at[i].x, -1.96, 1.96)
		r["at"] = at
		r["was"] = was


# ---------------------------------------------------------------- what happens to it

## She pulled at it, and has no key.
func rattle() -> void:
	if not locked:
		return
	_shake = 0.6
	set_process(true)
	for k in 4:
		_later(0.03 + k * 0.10, "block", -15.0 - k * 1.5, (0.72 if boss else 1.0) + 0.22 * (k % 2))
	Sfx.play("hit", -9.0, 0.55)


## The key goes in from the side `from` (a point in the world) is on.
func undo(from: Vector3) -> void:
	if not locked:
		return
	locked = false
	_t = 0.0
	_shake = 0.0
	_side = 1.0 if (not is_inside_tree()) or to_local(from).z >= 0.0 else -1.0
	var near: Node3D = _padlocks[0 if _side > 0.0 else 1]
	_key = Node3D.new()
	_key.scale = Vector3.ONE * (1.45 if boss else 1.0)
	_key.position = Vector3(0, (-0.42 - 0.075) * _key.scale.y, 0.44 * _key.scale.y)
	near.add_child(_key)
	var m: String = "ember" if boss else "gilt"
	_m(_key, "key", "gilt", Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	_m(_key, "key_bow", m, Vector3(0, 0, 0.455), Vector3.ZERO)
	for y: float in [0.03, 0.09]:
		_m(_key, "bit", "gilt", Vector3(0.05, 0, y))
	for r: Dictionary in _ropes:
		r["at"] = (r["rest"] as PackedVector3Array).duplicate()
		r["was"] = (r["rest"] as PackedVector3Array).duplicate()
	Sfx.play("block", -14.0, 2.4)
	set_process(true)


## Unlocked long ago: no chains, no padlock, nothing.
func vanish() -> void:
	locked = false
	visible = false
	set_process(false)
	queue_free()


func _later(wait: float, sound: String, db: float, pitch: float) -> void:
	if is_inside_tree():
		get_tree().create_timer(wait, false).timeout.connect(func() -> void: Sfx.play(sound, db, pitch))


func _once(id: String) -> bool:
	if _did.has(id):
		return false
	_did[id] = true
	return true


func _process(delta: float) -> void:
	if _t < 0.0:
		_tick_rattle(delta)
		return
	_t += delta
	var s: float = 1.45 if boss else 1.0
	# the key goes home, and turns
	if is_instance_valid(_key):
		_key.position.z = lerpf(0.44, 0.20, smoothstep(0.0, 0.13, _t)) * s
		_key.rotation.z = -PI * 0.5 * smoothstep(0.17, 0.30, _t)
	if _t > 0.27 and _once("click"):
		Sfx.play("block", -8.0, 1.7)
		Sfx.play("hit", -10.0, 1.6)
	for b in _shackles:
		b.position.y = 0.16 + 0.13 * smoothstep(0.28, 0.34, _t)
		b.rotation.y = 0.9 * smoothstep(0.32, 0.42, _t)
	# the padlock drops, knocks on the floor and lies down on its back
	if _t > 0.36:
		var u: float = _t - 0.36
		var fall: float = sqrt(2.0 * (_hang.y - 0.62 * s) / 17.0)
		for i in 2:
			var p: Node3D = _padlocks[i]
			var sz: float = 1.0 if i == 0 else -1.0
			var y: float = _hang.y - 8.5 * u * u
			var lie: float = 0.0
			if u > fall:
				var v: float = clampf((u - fall) / 0.34, 0.0, 1.0)
				lie = smoothstep(0.0, 1.0, v)
				y = lerpf(0.62 * s, 0.17 * s, lie) + 0.16 * sin(PI * v)
			p.position = Vector3(0.10 * minf(u, 0.6) * sz, y, sz * (_hang.z + 0.18 * minf(u, fall) + (0.42 * s) * lie * 0.75))
			p.rotation = Vector3(-PI * 0.5 * lie, 0.0 if sz > 0.0 else PI, 0.30 * lie)
		if u > fall and _once("clunk"):
			Sfx.play("block", -5.0, 0.42)
			Sfx.play("hit", -6.0, 0.5)
	# the chains part in the middle and swing down against the jambs
	if _t > 0.40 and _once("cut"):
		for k in 6:
			_later(k * 0.075, "block", -13.0 - k, 1.05 + 0.27 * sin(k * 2.3))
	if _did.has("cut"):
		_swing(delta)
	if _t > OPENS_AT and _once("undone"):
		undone.emit()
	if _t > LETS_GO_AT:
		for r in _rings:
			r.scale = Vector3.ONE * maxf(0.001, float(_ropes[0]["size"]) * (1.0 - smoothstep(FADES_AT, ENDS_AT, _t)))
		if _once("heap"):
			for k in 5:
				_later(0.22 + k * 0.07, "block", -14.0 - k, 0.8 + 0.2 * (k % 3))
	var left: float = 1.0 - smoothstep(FADES_AT, ENDS_AT, _t)
	if left < 1.0:
		for p2 in _padlocks:
			p2.scale = Vector3.ONE * maxf(0.001, left)
	_lay_links(left)
	if _t > ENDS_AT:
		set_process(false)
		queue_free()


func _tick_rattle(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta)
	var k: float = pow(_shake / 0.6, 1.4)
	var w: float = sin(_shake * 58.0)
	for r: Dictionary in _ropes:
		var rest: PackedVector3Array = r["rest"]
		var at: PackedVector3Array = r["at"]
		for i in at.size():
			var u: float = float(i) / (at.size() - 1)
			at[i] = rest[i] + Vector3(0, 0.055 * sin(_shake * 47.0 + u * 11.0), 0.05 * signf(rest[i].z) * absf(w)) * k * sin(PI * u)
		r["at"] = at
	for i in 2:
		_padlocks[i].rotation.z = 0.20 * w * k
		_padlocks[i].rotation.x = -0.16 * absf(w) * k
	_lay_links(1.0)
	if _shake <= 0.0:
		set_process(false)
