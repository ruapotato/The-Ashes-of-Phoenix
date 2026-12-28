class_name Bush
extends StaticBody3D
## A bush. It stands in the way until a sword (or fire) has cut it down: a small one goes at one blow, a big one gives up a
## third or a half of itself at each of two or three, in a burst of leaves; after that only a few twigs are left and she can
## walk through. Now and then something was hiding in it.

const CUT_BELOW := 0.85       # bushes scaled smaller than this go at one blow; over TALL they take three
const TALL := 1.05

static var _twig_mesh: ArrayMesh

var cut := false
var hp := 1
var _mat: ShaderMaterial
var _whole := 1


## `scale_`: how big it is (Outdoor.bush throws 0.5 to 1.2).
func _init(mat: ShaderMaterial, scale_: float = 0.5) -> void:
	_mat = mat
	hp = 1 if scale_ < CUT_BELOW else (2 if scale_ < TALL else 3)
	_whole = hp
	add_to_group("flare_target")


func take_hit(from: Node3D, dmg: int) -> void:
	if cut:
		return
	hp -= maxi(dmg, 1)
	Sfx.play("rustle", -7.0, randf_range(0.9, 1.15))
	var size := Vector3.ONE * 0.4
	for c in get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).material_override == _mat:
			size = size.max((c as MeshInstance3D).scale)
	if from != null and is_instance_valid(from):
		var at: Vector3 = global_position + global_basis * Vector3(0, size.y * 0.7, 0)
		Axe.shed(get_parent(), at.lerp(Vector3(from.global_position.x, at.y, from.global_position.z), 0.2), 0.45 * (size.x + size.z) * 0.5, global_position.y, _mat, 12 if hp > 0 else 20, 0.24)
	else:
		Axe.shed(get_parent(), global_position + Vector3(0, size.y * 0.7, 0), 0.45 * (size.x + size.z) * 0.5, global_position.y, _mat, 16, 0.24)
	if hp > 0:
		_thin()
		return
	cut = true
	remove_from_group("flare_target")
	for c in get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).queue_free()
		elif c is CollisionShape3D:
			(c as CollisionShape3D).set_deferred("disabled", true)
	WorldBreak.burst(get_parent(), global_position, global_basis, [], null, global_position, Color(0.45, 0.6, 0.3), {"dust": 0.5 + 0.4 * size.x})
	# what is left: a few cut stems
	if _twig_mesh == null:
		_twig_mesh = MeshKit.tube(PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0.02, 0.1, 0.01), Vector3(-0.03, 0.24, 0.03)]), [0.035, 0.028, 0.012], 5)
	var bark := WorldProps.mat("dark_wood")
	for k in 4 + _whole * 2:
		var tw := MeshInstance3D.new()
		tw.mesh = _twig_mesh
		tw.material_override = bark
		tw.position = Vector3(randf_range(-0.2, 0.2) * size.x * 1.6, 0, randf_range(-0.2, 0.2) * size.z * 1.6)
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


## A blow that does not finish it takes a good part of it away: lower, narrower, ragged, and the collider with it.
func _thin() -> void:
	var left: float = 0.78 if _whole == 3 else 0.70
	for c in get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			mi.create_tween().tween_property(mi, "scale", mi.scale * Vector3(left, left * 0.92, left), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			mi.position *= Vector3(left, left, left)
			mi.rotation += Vector3(randf_range(-0.12, 0.12), randf_range(0.5, 1.2), randf_range(-0.12, 0.12))
		elif c is CollisionShape3D and (c as CollisionShape3D).shape is SphereShape3D:
			var cs := c as CollisionShape3D
			var sh := SphereShape3D.new()
			sh.radius = (cs.shape as SphereShape3D).radius * left
			cs.set_deferred("shape", sh)
			cs.set_deferred("position", cs.position * left)


func on_flare(at: Vector3) -> void:
	if not cut and at.distance_to(global_position) < 3.0:
		take_hit(null, 2)
