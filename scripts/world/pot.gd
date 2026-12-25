class_name Pot
extends StaticBody3D
## A clay pot. One sword blow breaks it; there is often a heart or a sunstone inside.

static var _mesh: ArrayMesh
static var _mat: ShaderMaterial


func _init() -> void:
	if _mesh == null:
		_mesh = MeshKit.column([[0.0, 0.16, 0.16], [0.06, 0.24, 0.24], [0.35, 0.34, 0.34], [0.62, 0.26, 0.26], [0.74, 0.15, 0.15], [0.82, 0.20, 0.20], [0.84, 0.17, 0.17]], 12)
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


func take_hit(_from: Node3D, _dmg: int) -> void:
	Sfx.play("hit", -6.0, 1.7)
	var roll: float = randf()
	if roll < 0.45:
		var h := HeartPickup.new()
		get_parent().add_child(h)
		h.global_position = global_position
	elif roll < 0.85:
		var s := Sunstone.new()
		s.value = 5 if roll > 0.78 else 1
		get_parent().add_child(s)
		s.global_position = global_position
	queue_free()
