class_name FireTarget
extends StaticBody3D
## A cold brazier that only fire will wake: a bolt from the wand, or a burst close by.

signal kindled

var lit := false
var _flames: Node3D
var _light: OmniLight3D


func _init() -> void:
	add_to_group("flare_target")
	var iron := Mats.toon(Color(0.22, 0.18, 0.18), {"outline": 0.012, "spec": 0.5})
	var bowl := MeshInstance3D.new()
	bowl.mesh = MeshKit.column([[0.0, 0.34, 0.34], [0.12, 0.20, 0.20], [0.9, 0.16, 0.16], [1.0, 0.46, 0.46], [1.25, 0.58, 0.58]], 12)
	bowl.material_override = iron
	add_child(bowl)
	_flames = Node3D.new()
	_flames.position.y = 1.2
	_flames.visible = false
	add_child(_flames)
	var fm := Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.2, 0.0)
	for k in 4:
		var f := MeshInstance3D.new()
		f.mesh = MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.15, 0.3, 0), Vector3(-0.1, 0.6, 0.05), Vector3(0.05 * (k - 1.5), 1.0 + k * 0.12, 0), 7), MeshKit.taper(8, Vector2(0.2, 0.2), Vector2(0.24, 0.24), 0.25), 8)
		f.material_override = fm
		f.rotation.y = k * 1.6
		_flames.add_child(f)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.55, 0.2)
	_light.light_energy = 0.0
	_light.omni_range = 10.0
	_light.position.y = 2.0
	add_child(_light)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.6
	cyl.height = 1.5
	cs.shape = cyl
	cs.position.y = 0.75
	add_child(cs)


func on_flare(at: Vector3) -> void:
	if lit or at.distance_to(global_position + Vector3(0, 0.8, 0)) > 2.2:
		return
	lit = true
	_flames.visible = true
	_light.light_energy = 3.0
	Sfx.play("flame", -4.0)
	kindled.emit()
