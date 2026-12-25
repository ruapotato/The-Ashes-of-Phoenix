class_name ShrineLamp
extends StaticBody3D
## A stone lamp of the Mirrormere Shrine. Fire wakes it (a bolt that lands on it); water can put it out again.
## `fixed` lamps are the keeper's own: they burn for ever and nothing changes them.

signal kindled

var lit := false
var fixed := false
var _flames: Node3D
var _light: OmniLight3D
var _glass: ShaderMaterial


func _init() -> void:
	add_to_group("flare_target")
	var stone := Mats.toon(Color(0.34, 0.46, 0.48), {"outline": 0.012, "grain": 0.2, "grain_scale": 2.0})
	var gold := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.3, 0.15, 0.0), "outline": 0.012})
	_glass = Mats.toon(Color(0.20, 0.30, 0.34), {"outline": 0.0, "spec": 0.9})
	_m(MeshKit.column([[0.0, 0.50, 0.50], [0.18, 0.30, 0.30], [0.95, 0.20, 0.20], [1.05, 0.48, 0.48], [1.15, 0.48, 0.48]], 10), stone, Vector3.ZERO)
	_m(MeshKit.column([[1.15, 0.30, 0.30], [1.75, 0.30, 0.30]], 8), _glass, Vector3.ZERO)
	for k in 4:
		var a: float = TAU * k / 4.0 + 0.4
		_m(MeshKit.column([[1.15, 0.05, 0.05], [1.8, 0.05, 0.05]], 6), stone, Vector3(cos(a) * 0.36, 0, sin(a) * 0.36))
	_m(MeshKit.column([[1.75, 0.60, 0.60], [1.9, 0.50, 0.50], [2.2, 0.10, 0.10]], 10), stone, Vector3.ZERO)
	_m(MeshKit.gem(4, 0.5, 0.9, 0.9, 0.1), gold, Vector3(0, 2.3, 0)).scale = Vector3.ONE * 0.22
	_flames = Node3D.new()
	_flames.position.y = 1.2
	_flames.visible = false
	add_child(_flames)
	var fm := Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.6, 0.0)
	for k in 4:
		var f := MeshInstance3D.new()
		f.mesh = MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.12, 0.3, 0), Vector3(-0.08, 0.6, 0.05), Vector3(0.04 * (k - 1.5), 0.95 + k * 0.1, 0), 7), MeshKit.taper(8, Vector2(0.2, 0.2), Vector2(0.26, 0.26), 0.25), 8)
		f.material_override = fm
		f.rotation.y = k * 1.6
		_flames.add_child(f)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.6, 0.25)
	_light.light_energy = 0.0
	_light.omni_range = 9.0
	_light.position.y = 2.0
	add_child(_light)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.95       # generous: the lamps stand out in the water where nothing walks, and a bolt thrown 13 m should not need a marksman
	cyl.height = 2.2
	cs.shape = cyl
	cs.position.y = 1.1
	add_child(cs)


func _m(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func set_lit(on: bool) -> void:
	lit = on
	_flames.visible = on
	_light.light_energy = 3.2 if on else 0.0
	_glass.set_shader_parameter("emission", Color(2.2, 1.0, 0.2) if on else Color(0, 0, 0))


func on_flare(at: Vector3) -> void:
	if fixed or lit or at.distance_to(global_position + Vector3(0, 1.15, 0)) > 1.6:
		return
	set_lit(true)
	Sfx.play("flame", -4.0)
	kindled.emit()
