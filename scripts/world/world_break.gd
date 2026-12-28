class_name WorldBreak
extends Node3D
## Something coming apart: pieces thrown out on arcs that bounce, settle and shrink away, with a puff of dust.
## The pieces are plain meshes moved by hand (no rigid bodies), so a broken pot costs next to nothing.
## Also `pop`, which tosses whatever was inside up and out.

const GRAVITY := 16.0

var floor_y := 0.0
var rest := 0.38              # how much of its speed a piece keeps when it bounces
var hold := 1.1               # seconds the pieces lie there before they shrink away
var gravity := GRAVITY
var drag := 0.0               # air drag (leaves flutter down, shards do not)
var _bits: Array[MeshInstance3D] = []
var _vel: Array[Vector3] = []
var _axis: Array[Vector3] = []
var _spin: Array[float] = []
var _size: Array[Vector3] = []
var _low: Array[float] = []   # how far above the floor each piece comes to rest
var _t := 0.0
var _puffs: Array[MeshInstance3D] = []
var _puff_dir: Array[Vector3] = []
var _puff_mat: StandardMaterial3D
var _puff_life := 0.7


## `pieces`: [[mesh, offset from `at`], ...]. `from` is where the blow came from (pieces fly away from it).
static func burst(parent: Node, at: Vector3, basis_: Basis, pieces: Array, mat: Material, from: Vector3, dust: Color, opts: Dictionary = {}) -> WorldBreak:
	var b := WorldBreak.new()
	parent.add_child(b)
	b.global_position = at
	b.floor_y = at.y + float(opts.get("floor", 0.0))
	b.rest = opts.get("rest", 0.38)
	b.hold = opts.get("hold", 1.1)
	b.gravity = opts.get("gravity", GRAVITY)
	b.drag = opts.get("drag", 0.0)
	var push: Vector3 = at - from
	push.y = 0.0
	push = push.normalized() if push.length() > 0.05 else Vector3.ZERO
	var speed: float = opts.get("speed", 2.6)
	var up: float = opts.get("up", 3.4)
	for e: Array in pieces:
		var mi := MeshInstance3D.new()
		mi.mesh = e[0]
		mi.material_override = mat
		var off: Vector3 = basis_ * (e[1] as Vector3)
		mi.position = off
		mi.basis = basis_
		b.add_child(mi)
		var out := Vector3(off.x, 0, off.z)
		out = out.normalized() if out.length() > 0.02 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		b._bits.append(mi)
		b._size.append(mi.scale)
		b._vel.append(out * speed * randf_range(0.55, 1.25) + push * speed * randf_range(0.3, 0.9) + Vector3(0, up * randf_range(0.55, 1.2), 0))
		b._axis.append(Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized())
		b._spin.append(randf_range(5.0, 13.0))
		b._low.append(float(opts.get("low", 0.05)))
	b._dust(dust, float(opts.get("dust", 1.0)))
	return b


func _dust(col: Color, size: float) -> void:
	if size <= 0.0:
		return
	_puff_mat = StandardMaterial3D.new()
	_puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_puff_mat.albedo_color = Color(col.r, col.g, col.b, 0.55)
	_puff_mat.disable_receive_shadows = true
	var ball: SphereMesh = WorldProps.mesh("puff", func() -> Mesh:
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 10
		s.rings = 5
		return s)
	for k in 7:
		var p := MeshInstance3D.new()
		p.mesh = ball
		p.material_override = _puff_mat
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a: float = TAU * k / 7.0 + randf() * 0.6
		var d := Vector3(cos(a), randf_range(0.25, 0.9), sin(a))
		p.position = Vector3(d.x * 0.12, 0.15 + (floor_y - global_position.y), d.z * 0.12)
		p.scale = Vector3.ONE * 0.2 * size
		p.set_meta("grow", randf_range(0.7, 1.15) * size)
		add_child(p)
		_puffs.append(p)
		_puff_dir.append(d)


func _process(delta: float) -> void:
	_t += delta
	var fy: float = floor_y - global_position.y
	for i in _bits.size():
		var mi: MeshInstance3D = _bits[i]
		var v: Vector3 = _vel[i]
		if v != Vector3.ZERO:
			v.y -= gravity * delta
			v -= v * minf(1.0, drag * delta)
			mi.position += v * delta
			mi.rotate(_axis[i], _spin[i] * delta)
			if mi.position.y < fy + _low[i] and v.y < 0.0:
				mi.position.y = fy + _low[i]
				if absf(v.y) < 1.3 or rest <= 0.0:
					v = Vector3.ZERO          # settled
				else:
					v = Vector3(v.x * 0.55, -v.y * rest, v.z * 0.55)
					_spin[i] *= 0.5
			_vel[i] = v
		if _t > hold:
			mi.scale = _size[i] * maxf(0.0001, 1.0 - (_t - hold) / 0.45)
	if _puff_mat:
		var u: float = _t / _puff_life
		if u >= 1.0:
			for p in _puffs:
				p.queue_free()
			_puffs.clear()
			_puff_mat = null
		else:
			_puff_mat.albedo_color.a = 0.55 * (1.0 - u) * (1.0 - u)
			for i in _puffs.size():
				var p2: MeshInstance3D = _puffs[i]
				p2.position += _puff_dir[i] * delta * 1.5 * (1.0 - u)
				p2.scale = Vector3.ONE * lerpf(0.2, 1.0, 1.0 - (1.0 - u) * (1.0 - u)) * float(p2.get_meta("grow"))
	if _t > hold + 0.5:
		queue_free()


## Tosses a pickup up out of whatever held it: a hop that lands `toward` (a point on the ground).
static func pop(thing: Node3D, toward: Vector3, height: float = 1.0) -> void:
	var from: Vector3 = thing.global_position
	var tw: Tween = thing.create_tween()
	tw.tween_method(func(u: float) -> void:
		if is_instance_valid(thing):
			var p: Vector3 = from.lerp(toward, u)
			p.y += sin(u * PI) * height
			thing.global_position = p, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_LINEAR)
