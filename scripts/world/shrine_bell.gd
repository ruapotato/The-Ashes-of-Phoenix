class_name ShrineBell
extends StaticBody3D
## One of the four tide-bells of the Bell Crypt. The bigger the bell, the deeper its voice.
## Rings when struck - by the sword, or by a bolt of fire.

signal rung(which: int)

var which := 0
var pitch := 1.0
var _bell: Node3D
var _cool := 0.0


func _init(p_which: int, size: float, p_pitch: float) -> void:
	which = p_which
	pitch = p_pitch
	var wood := Mats.toon(Color(0.30, 0.22, 0.16), {"outline": 0.012, "grain": 0.35, "grain_scale": 6.0})
	var bronze := Mats.toon(Color(0.36, 0.62, 0.52), {"color2": Color(0.72, 0.56, 0.22), "gradient": 1.0, "spec": 0.9, "rim": 0.5, "outline": 0.014})
	var gold := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.3, 0.15, 0.0), "outline": 0.012})
	var top: float = 1.25 + 1.1 * size
	for sz: float in [-1.0, 1.0]:
		_m(self, MeshKit.column([[0.0, 0.16, 0.16], [top, 0.11, 0.11]], 8), wood, Vector3(0, 0, sz * (0.5 + 0.45 * size)))
	_m(self, MeshKit.round_box(Vector3(0.24, 0.22, 1.5 + 0.9 * size), 0.05), wood, Vector3(0, top, 0))
	_bell = Node3D.new()
	_bell.position.y = top - 0.1
	add_child(_bell)
	var h: float = 1.0 * size
	var r: float = 0.46 * size
	_m(_bell, MeshKit.column([[-h, r * 1.12, r * 1.12], [-h * 0.92, r, r], [-h * 0.45, r * 0.72, r * 0.72], [-h * 0.12, r * 0.55, r * 0.55], [0.0, r * 0.2, r * 0.2]], 14), bronze, Vector3.ZERO)
	_m(_bell, MeshKit.ring(r * 1.0, r * 1.0, Vector2(0.03, 0.03), 20), gold, Vector3(0, -h * 0.8, 0))
	var ball := SphereMesh.new()
	ball.radius = 0.1 * size
	ball.height = 0.2 * size
	_m(_bell, ball, gold, Vector3(0, -h * 1.02, 0))
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = maxf(0.42, r * 1.05)
	cyl.height = top
	cs.shape = cyl
	cs.position.y = top * 0.5
	add_child(cs)


func _m(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)


func take_hit(_from: Node3D, _dmg: int) -> void:
	if _cool > 0.0:
		return
	_cool = 0.45
	Sfx.play("block", -2.0, pitch)
	var tw := create_tween()
	tw.tween_property(_bell, "rotation:x", 0.35, 0.12)
	tw.tween_property(_bell, "rotation:x", -0.25, 0.22)
	tw.tween_property(_bell, "rotation:x", 0.0, 0.3)
	rung.emit(which)
