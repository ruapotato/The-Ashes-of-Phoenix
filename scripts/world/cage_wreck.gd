class_name CageWreck
extends Node3D
## A thing of iron coming apart: every piece of it flies, rings on the floor, rolls over until it lies flat, lies there a
## moment and goes to ash. (WorldBreak does this for potsherds and leaves; a bar as long as her arm needs a floor of its
## own to land on, and must not come to rest standing on one end.) No bodies: nobody can trip over any of it.

const GRAVITY := 17.0
const LIES := 0.9          # seconds the last of it lies there before it goes
const GOES := 0.75         # ...and how long that takes

static var _ash: ShaderMaterial

var _bits: Array = []      # [mesh, velocity, axis, spin, its long side, its flat side, half its thickness, the floor under it, down]
var _t := 0.0
var _rings := 0            # how often iron has rung on the floor: only the first few are heard
var _turned := false
var _space: PhysicsDirectSpaceState3D


## `pieces`: [[mesh, where (in the cage), its long side or ZERO, its flat side or ZERO, half its thickness, basis], ...],
## the meshes about their own middles. `from` is where the blow came from.
static func burst(parent: Node3D, at: Transform3D, pieces: Array, mat: Material, from: Vector3) -> CageWreck:
	var w := CageWreck.new()
	parent.add_child(w)
	w.global_position = at.origin
	w._space = parent.get_world_3d().direct_space_state
	var push: Vector3 = at.origin - from
	push.y = 0.0
	push = push.normalized() if push.length() > 0.05 else Vector3.ZERO
	for e: Array in pieces:
		var mi := MeshInstance3D.new()
		mi.mesh = e[0]
		mi.material_override = mat
		w.add_child(mi)
		var off: Vector3 = at.basis * (e[1] as Vector3)
		mi.position = off
		mi.basis = at.basis * (e[5] as Basis)
		var out := Vector3(off.x, 0, off.z)
		# (what was over the middle goes well clear of it, away from the blow: there is a bird under there)
		out = out.normalized() if out.length() > 0.05 else (push.rotated(Vector3.UP, 0.7) if push != Vector3.ZERO else Vector3.FORWARD)
		var v: Vector3 = out * randf_range(1.6, 3.6) * (1.0 if off.length() < 1.4 or Vector2(off.x, off.z).length() > 0.2 else 1.3) + push * randf_range(0.6, 2.2) + Vector3(0, randf_range(1.6, 3.6) + off.y * 1.1, 0)
		w._bits.append([mi, v, Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)).normalized(), randf_range(5.0, 12.0), e[2], e[3], e[4], w._floor(at.origin + off), false])
	return w


func _floor(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), p - Vector3(0, 14.0, 0), 1)
	for i in 3:
		var hit: Dictionary = _space.intersect_ray(q)
		if hit.is_empty():
			return -INF
		if not hit["collider"] is CharacterBody3D and not hit["collider"] is CagedPhoenix:
			return (hit["position"] as Vector3).y
		q.exclude = q.exclude + [(hit["collider"] as CollisionObject3D).get_rid()]
	return -INF


func _physics_process(delta: float) -> void:
	_t += delta
	for b: Array in _bits:
		var mi: MeshInstance3D = b[0]
		var v: Vector3 = b[1]
		if v != Vector3.ZERO:
			v.y -= GRAVITY * delta
			var step := Vector3(v.x, 0, v.z) * delta
			var from: Vector3 = mi.global_position
			var wall := PhysicsRayQueryParameters3D.create(from, from + step + step.normalized() * 0.12, 1)
			var hit: Dictionary = _space.intersect_ray(wall) if step.length() > 0.001 else {}
			if not hit.is_empty() and not hit["collider"] is CharacterBody3D and absf((hit["normal"] as Vector3).y) < 0.6:
				v = Vector3(v.x, 0, v.z).bounce(Vector3((hit["normal"] as Vector3).x, 0, (hit["normal"] as Vector3).z).normalized()) * 0.4 + Vector3(0, v.y, 0)
				step = Vector3.ZERO
			mi.global_position += step + Vector3(0, v.y * delta, 0)
			if (Engine.get_physics_frames() + mi.get_index()) % 5 == 0:
				b[7] = _floor(mi.global_position)
			mi.rotate(b[2], float(b[3]) * delta)
			var low: float = float(b[7]) + _reach_down(mi, b)
			if mi.global_position.y < low and v.y < 0.0:
				mi.global_position.y = low
				b[8] = true
				if v.y < -1.6:
					if _rings < 6 and randf() < 0.6:
						_rings += 1
						Sfx.play("block", -15.0 - _rings, randf_range(1.5, 2.3))
					v = Vector3(v.x * 0.6, -v.y * randf_range(0.28, 0.42), v.z * 0.6)
					b[3] = float(b[3]) * 0.55
				else:
					v = Vector3.ZERO
			b[1] = v
		if b[8]:
			_lie_down(mi, b, delta)
	if _t > LIES and not _turned:
		_turn()
	if _turned:
		var k: float = 1.0 - (_t - LIES) / GOES
		for b: Array in _bits:
			(b[0] as MeshInstance3D).set_instance_shader_parameter("hold", clampf(k, 0.0, 1.0))
		if k <= 0.0:
			queue_free()


## How far below its middle the lowest part of a piece is, the way it is turned.
func _reach_down(mi: MeshInstance3D, b: Array) -> float:
	var box: AABB = mi.mesh.get_aabb()
	var half: Vector3 = box.size * 0.5
	var m: Basis = mi.global_basis
	return maxf(float(b[6]), absf(m.x.y) * half.x + absf(m.y.y) * half.y + absf(m.z.y) * half.z - (m * box.get_center()).y)


## Rolls over on to its long side, or its flat one, and settles to the floor as it does.
func _lie_down(mi: MeshInstance3D, b: Array, delta: float) -> void:
	var m: Basis = mi.global_basis.orthonormalized()
	var is_: Vector3
	var want: Vector3
	if (b[5] as Vector3) != Vector3.ZERO:
		is_ = m * (b[5] as Vector3)
		want = Vector3.UP * (1.0 if is_.y >= 0.0 else -1.0)
	else:
		is_ = m * (b[4] as Vector3)
		want = Vector3(is_.x, 0, is_.z)
		want = want.normalized() if want.length() > 0.05 else Vector3.RIGHT
	var axis: Vector3 = is_.cross(want)
	if axis.length() > 0.002:
		mi.global_basis = Basis(axis.normalized(), is_.angle_to(want) * (1.0 - exp(-13.0 * delta))) * m
	if (b[1] as Vector3) == Vector3.ZERO:
		mi.global_position.y = float(b[7]) + _reach_down(mi, b)


func _turn() -> void:
	_turned = true
	if _ash == null:
		_ash = ShaderMaterial.new()
		_ash.shader = load("res://shaders/foe_ash.gdshader")
	Sfx.play("rustle", -12.0, 0.8)
	var p: CPUParticles3D = FoeKit.motes(Color(0.60, 0.58, 0.60), 46, 0.9, 0.12, 1.2)
	var at := PackedVector3Array()
	for b: Array in _bits:
		(b[0] as MeshInstance3D).material_override = _ash
		at.append((b[0] as MeshInstance3D).position)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p.emission_points = at
	p.gravity = Vector3(0.5, 0.35, 0.2)
	p.one_shot = true
	p.explosiveness = 0.5
	add_child(p)
	p.emitting = true
