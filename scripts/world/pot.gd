class_name Pot
extends StaticBody3D
## A clay pot. One sword blow breaks it: it bursts into shards that scatter, bounce and lie a moment
## before they are gone, and whatever was inside (often a heart or a sunstone) hops out.
## Pot.new(true) is a heart pot: it has a red heart glazed on it, and there is always a heart in it, which lies
## and waits until she needs it (Dungeon.fight_pots() stands these in the rooms whose doors shut on a fight).

const PROFILE: Array = [[0.0, 0.16], [0.06, 0.24], [0.35, 0.34], [0.62, 0.26], [0.74, 0.15], [0.82, 0.20], [0.84, 0.17]]

static var _mesh: ArrayMesh
static var _mat: ShaderMaterial
static var _shard_mat: ShaderMaterial
static var _pale: ShaderMaterial      # a heart pot is of white clay, so that the red on it is seen from across a room
static var _pale_shard: ShaderMaterial
static var _shards: Array = []        # [[mesh, where its middle sits in the whole pot], ...]

static var _glaze_mesh: ArrayMesh
static var _glaze_mat: ShaderMaterial

var broken := false
var heart := false


func _init(p_heart: bool = false) -> void:
	heart = p_heart
	if _mesh == null:
		var prof: Array = []
		for e: Array in PROFILE:
			prof.append([e[0], e[1], e[1]])
		_mesh = MeshKit.column(prof, 12)
		_mat = Mats.toon(Color(0.70, 0.40, 0.24), {"kind": "pottery", "color2": Color(0.45, 0.22, 0.14), "gradient": 1.0, "outline": 0.012})
		_pale = Mats.toon(Color(0.95, 0.87, 0.72), {"kind": "pottery", "color2": Color(0.70, 0.52, 0.38), "gradient": 1.0, "outline": 0.012, "grain": 0.2, "grain_scale": 6.0})
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.material_override = _pale if heart else _mat
	add_child(mi)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.32
	cyl.height = 0.84
	cs.shape = cyl
	cs.position.y = 0.42
	add_child(cs)
	if heart:
		if _glaze_mesh == null:
			_glaze_mesh = _glaze()
			_glaze_mat = Mats.toon(Color(0.86, 0.10, 0.10), {"emission": Color(0.30, 0.02, 0.02), "spec": 0.8, "outline": 0.0, "rim": 0.2, "double_sided": true})
		var g := MeshInstance3D.new()
		g.mesh = _glaze_mesh
		g.material_override = _glaze_mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)


static func _heart_y(t: float) -> float:
	return (13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) / 16.0


## The red on a heart pot: three hearts round its belly and a line above and below them, laid on the clay.
static func _glaze() -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in 3:
		var mid: float = TAU * k / 3.0 + PI * 0.5
		var c: int = verts.size()
		# strips from side to side, each running from the heart's lower edge up to its lobes
		var rows := 8
		var cols := 22
		for i in cols + 1:
			var u: float = lerpf(-0.999, 0.999, float(i) / cols)
			var t: float = asin(pow(absf(u), 1.0 / 3.0))
			for j in rows + 1:
				var y: float = 0.385 + 0.125 * lerpf(_heart_y(PI - t), _heart_y(t), float(j) / rows)
				var a: float = mid + u * 0.125 / _radius(y)
				var r: float = _radius(y) + 0.006
				verts.append(Vector3(cos(a) * r, y, sin(a) * r))
				uvs.append(Vector2(0.5, 0.2))
		for i in cols:
			for j in rows:
				var p: int = c + i * (rows + 1) + j
				idx.append_array(PackedInt32Array([p, p + 1, p + rows + 1, p + rows + 1, p + 1, p + rows + 2]))
	for band: Vector2 in [Vector2(0.155, 0.185), Vector2(0.585, 0.612)]:
		var c2: int = verts.size()
		for i in 37:
			var a: float = TAU * i / 36.0
			for y: float in [band.x, band.y]:
				var r: float = _radius(y) + 0.006
				verts.append(Vector3(cos(a) * r, y, sin(a) * r))
				uvs.append(Vector2(0.5, 0.2))
		for i in 36:
			var p: int = c2 + i * 2
			idx.append_array(PackedInt32Array([p, p + 1, p + 2, p + 2, p + 1, p + 3]))
	return MeshKit.build(verts, uvs, idx)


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
	_shard_mat = Mats.toon(Color(0.70, 0.40, 0.24), {"kind": "pottery", "color2": Color(0.45, 0.22, 0.14), "gradient": 1.0, "outline": 0.008, "double_sided": true})
	_pale_shard = Mats.toon(Color(0.95, 0.87, 0.72), {"kind": "pottery", "color2": Color(0.70, 0.52, 0.38), "gradient": 1.0, "outline": 0.008, "double_sided": true})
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
	WorldBreak.burst(get_parent(), at, global_basis, _shards, _pale_shard if heart else _shard_mat, from_at, Color(0.78, 0.62, 0.46))
	# what was inside hops out toward whoever broke it
	var roll: float = randf()
	var drop: Node3D = null
	if heart or roll < 0.45:
		drop = HeartPickup.new()
		(drop as HeartPickup).waits = heart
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
