class_name CrystalSwitch
extends StaticBody3D
## A crystal that rings when struck - by the sword, or by fire. What it does is up to whoever listens.

signal struck

var _mat: ShaderMaterial
var _glow := 0.0


func _init() -> void:
	add_to_group("flare_target")
	_mat = Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.4, 1.2, 1.8), "spec": 1.0, "outline": 0.012})
	var stand := MeshInstance3D.new()
	stand.mesh = MeshKit.column([[0.0, 0.34, 0.34], [0.15, 0.22, 0.22], [0.7, 0.12, 0.12], [0.8, 0.22, 0.22]], 10)
	stand.material_override = Mats.toon(Color(0.30, 0.27, 0.30), {"outline": 0.012})
	add_child(stand)
	var gem := MeshInstance3D.new()
	gem.mesh = MeshKit.gem(6, 0.5, 0.9, 0.7, 0.1)
	gem.material_override = _mat
	gem.position.y = 1.25
	gem.scale = Vector3.ONE * 0.55
	add_child(gem)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.4
	cyl.height = 1.7
	cs.shape = cyl
	cs.position.y = 0.85
	add_child(cs)


func take_hit(_from: Node3D, _dmg: int) -> void:
	_ring()


func on_flare(at: Vector3) -> void:
	if at.distance_to(global_position + Vector3(0, 1.0, 0)) < 2.0:
		_ring()


func _ring() -> void:
	if _glow > 0.0:
		return
	_glow = 0.6
	Sfx.play("block", -6.0, 1.9)
	struck.emit()


func _process(delta: float) -> void:
	_glow = maxf(0.0, _glow - delta)
	_mat.set_shader_parameter("emission", Color(3.0, 3.0, 3.0) if _glow > 0.0 else Color(0.4, 1.2, 1.8))
