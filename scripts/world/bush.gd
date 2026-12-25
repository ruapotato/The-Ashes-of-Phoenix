class_name Bush
extends StaticBody3D
## A small bush. It stands in the way until a sword blow (or fire) cuts it down in a burst of leaves;
## after that only a few twigs are left and she can walk through. Now and then something was hiding in it.
## Big bushes are plain solid bodies (see Outdoor.bush).

const CUT_BELOW := 0.85       # bushes scaled smaller than this can be cut

static var _leaf_mesh: ArrayMesh
static var _twig_mesh: ArrayMesh
static var _leaf_mats: Dictionary = {}     # the bush's material -> a two-sided leaf material of the same green

var cut := false
var _mat: ShaderMaterial


func _init(mat: ShaderMaterial) -> void:
	_mat = mat
	add_to_group("flare_target")


func take_hit(from: Node3D, _dmg: int) -> void:
	if cut:
		return
	cut = true
	Sfx.play("rustle", -7.0, randf_range(0.9, 1.15))
	var size := Vector3.ONE
	for c in get_children():
		if c is MeshInstance3D:
			size = (c as MeshInstance3D).scale
			(c as MeshInstance3D).queue_free()
		elif c is CollisionShape3D:
			(c as CollisionShape3D).set_deferred("disabled", true)
	if _leaf_mesh == null:
		_leaf_mesh = MeshKit.build(PackedVector3Array([Vector3(-0.13, 0, 0), Vector3(0, 0.03, 0.06), Vector3(0.13, 0, 0), Vector3(0, 0.03, -0.06)]),
			PackedVector2Array([Vector2(0, 0), Vector2(0.5, 0.5), Vector2(1, 1), Vector2(0.5, 0.5)]), PackedInt32Array([0, 1, 2, 0, 2, 3]))
		_twig_mesh = MeshKit.tube(PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0.02, 0.1, 0.01), Vector3(-0.03, 0.24, 0.03)]), [0.035, 0.028, 0.012], 5)
	if not _leaf_mats.has(_mat):
		var col: Color = _mat.get_shader_parameter("albedo")
		_leaf_mats[_mat] = Mats.toon(col.lightened(0.12), {"color2": col.darkened(0.3), "gradient": 1.0, "outline": 0.0, "double_sided": true})
	var pieces: Array = []
	for k in 14:
		pieces.append([_leaf_mesh, Vector3(randf_range(-0.8, 0.8) * size.x * 0.6, randf_range(0.15, 0.9) * size.y, randf_range(-0.8, 0.8) * size.z * 0.6)])
	var from_at: Vector3 = from.global_position if from != null and is_instance_valid(from) else global_position
	WorldBreak.burst(get_parent(), global_position, global_basis, pieces, _leaf_mats[_mat], from_at, Color(0.45, 0.6, 0.3), {"speed": 1.7, "up": 3.2, "rest": 0.0, "hold": 0.9, "low": 0.03, "dust": 0.7, "gravity": 7.0, "drag": 1.6})
	# what is left: a few cut stems
	var bark := WorldProps.mat("dark_wood")
	for k in 4:
		var tw := MeshInstance3D.new()
		tw.mesh = _twig_mesh
		tw.material_override = bark
		tw.position = Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
		tw.rotation = Vector3(randf_range(-0.4, 0.4), randf() * TAU, randf_range(-0.4, 0.4))
		add_child(tw)
	var roll: float = randf()
	var drop: Node3D = null
	if roll < 0.10:
		drop = HeartPickup.new()
	elif roll < 0.40:
		var s := Sunstone.new()
		s.value = 5 if roll > 0.36 else 1
		drop = s
	if drop != null:
		get_parent().add_child(drop)
		drop.global_position = global_position
		WorldBreak.pop(drop, global_position + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), 0.8)


func on_flare(at: Vector3) -> void:
	if not cut and at.distance_to(global_position) < 3.0:
		take_hit(null, 1)
