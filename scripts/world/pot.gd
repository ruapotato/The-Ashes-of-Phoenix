class_name Pot
extends StaticBody3D
## A clay pot. One sword blow breaks it: it bursts into shards that scatter, bounce and lie a moment
## before they are gone, and whatever was inside (often a heart or a sunstone) hops out.

const PROFILE: Array = [[0.0, 0.16], [0.06, 0.24], [0.35, 0.34], [0.62, 0.26], [0.74, 0.15], [0.82, 0.20], [0.84, 0.17]]

static var _mesh: ArrayMesh
static var _mat: ShaderMaterial
static var _shard_mat: ShaderMaterial
static var _shards: Array = []        # [[mesh, where its middle sits in the whole pot], ...]

var broken := false


func _init() -> void:
	if _mesh == null:
		var prof: Array = []
		for e: Array in PROFILE:
			prof.append([e[0], e[1], e[1]])
		_mesh = MeshKit.column(prof, 12)
		_mat = Mats.toon(Color(0.70, 0.40, 0.24), {"color2": Color(0.45, 0.22, 0.14), "gradient": 1.0, "outline": 0.012})
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.material_override = _mat
	add_child(mi)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.32
	cyl.height = 0.84
	cs.shape = cyl
	cs.position.y = 0.42
	add_child(cs)


## Radius of the pot's wall at height y.
static func _radius(y: float) -> float:
	for k in PROFILE.size() - 1:
		var a: Array = PROFILE[k]
		var b: Array = PROFILE[k + 1]
		if y <= float(b[0]):
			return lerpf(a[1], b[1], clampf((y - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0))
	return PROFILE[PROFILE.size() - 1][1]


## One curved piece of the wall between two angles and two heights, with ragged edges.
static func _shard(a0: float, a1: float, y0: float, y1: float, rng: RandomNumberGenerator) -> Array:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var nu := 4
	var nv := 4
	var mid := Vector3.ZERO
	for j in nv + 1:
		for i in nu + 1:
			var a: float = lerpf(a0, a1, float(i) / nu)
			var y: float = lerpf(y0, y1, float(j) / nv)
			if i == 0 or i == nu:
				a += rng.randf_range(-0.07, 0.07)
			if (j == 0 and y0 > 0.05) or (j == nv and y1 < 0.8):
				y += rng.randf_range(-0.05, 0.05)
			var r: float = _radius(y)
			verts.append(Vector3(cos(a) * r, y, sin(a) * r))
			uvs.append(Vector2(float(i) / nu, y / 0.84))
			mid += verts[verts.size() - 1]
	mid /= verts.size()
	for i in verts.size():
		verts[i] -= mid
	for j in nv:
		for i in nu:
			var p: int = j * (nu + 1) + i
			idx.append_array(PackedInt32Array([p, p + nu + 1, p + 1, p + 1, p + nu + 1, p + nu + 2]))
	return [MeshKit.build(verts, uvs, idx), mid]


static func _build_shards() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1907
	_shard_mat = Mats.toon(Color(0.70, 0.40, 0.24), {"color2": Color(0.45, 0.22, 0.14), "gradient": 1.0, "outline": 0.008, "double_sided": true})
	var cuts: Array[float] = [0.0, 1.1, 2.5, 3.6, 5.0, TAU]
	for k in 5:
		var split: float = rng.randf_range(0.30, 0.46)
		_shards.append(_shard(cuts[k], cuts[k + 1], 0.04, split, rng))
		_shards.append(_shard(cuts[k] + 0.2, cuts[k + 1] + 0.2, split, 0.84, rng))
	# the foot of the pot stays in one piece
	_shards.append([MeshKit.column([[-0.03, 0.15, 0.15], [0.0, 0.22, 0.22], [0.03, 0.21, 0.19]], 9), Vector3(0, 0.03, 0)])


func take_hit(from: Node3D, _dmg: int) -> void:
	if broken:
		return
	broken = true
	Sfx.play("shatter", -4.0, randf_range(0.92, 1.1))
	if _shards.is_empty():
		_build_shards()
	var at: Vector3 = global_position
	var from_at: Vector3 = from.global_position if from != null and is_instance_valid(from) else at
	WorldBreak.burst(get_parent(), at, global_basis, _shards, _shard_mat, from_at, Color(0.78, 0.62, 0.46))
	# what was inside hops out toward whoever broke it
	var roll: float = randf()
	var drop: Node3D = null
	if roll < 0.45:
		drop = HeartPickup.new()
	elif roll < 0.85:
		var s := Sunstone.new()
		s.value = 5 if roll > 0.78 else 1
		drop = s
	if drop != null:
		get_parent().add_child(drop)
		drop.global_position = at
		var away: Vector3 = from_at - at
		away.y = 0.0
		away = away.normalized() if away.length() > 0.3 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		var side := Vector3(-away.z, 0, away.x)
		WorldBreak.pop(drop, at + away * randf_range(0.25, 0.5) + side * randf_range(-0.45, 0.45), 1.0)
	queue_free()
