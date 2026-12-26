class_name HollowGirl
extends CharacterBody3D
## The grey one: Ember's own shape, with nobody in it. The one on the Black Floor (HollowOther) fights; the one in the
## Long Glass (HollowEcho) only does what she is shown.

var model: EmberModel
var fade := 1.0


func _init() -> void:
	collision_mask = 5
	model = EmberModel.new()
	add_child(model)
	model.flick.visible = false
	drain(model)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)


## Takes the colour out of a model, and leaves the shape of it working. (Its materials are its own: see EmberModel.)
static func drain(m: EmberModel) -> void:
	var seen: Dictionary = {}
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mat := (n as MeshInstance3D).material_override as ShaderMaterial
		if mat == null or seen.has(mat):
			continue
		seen[mat] = true
		if mat.get_shader_parameter("iris_a") != null or mat.shader == load("res://shaders/eye.gdshader"):
			mat.set_shader_parameter("iris_a", Color(0.62, 0.64, 0.70))
			mat.set_shader_parameter("iris_b", Color(0.30, 0.31, 0.36))
			continue
		for k: String in ["albedo", "albedo2", "emission", "rim_color"]:
			var c: Variant = mat.get_shader_parameter(k)
			if c is Color:
				var l: float = (c as Color).get_luminance()
				var g: float = lerpf(0.20, 0.78, clampf(sqrt(l), 0.0, 1.0))
				if k == "emission":
					mat.set_shader_parameter(k, Color(0.03, 0.04, 0.06))
				elif k == "rim_color":
					mat.set_shader_parameter(k, Color(0.66, 0.76, 1.0))
				else:
					mat.set_shader_parameter(k, Color(g * 0.96, g * 0.97, g * 1.03))
		if float(mat.get_shader_parameter("fire") if mat.get_shader_parameter("fire") != null else 0.0) > 0.0:
			# her hair moves, but there is no fire in it
			mat.set_shader_parameter("fire", 0.0)
			mat.set_shader_parameter("albedo", Color(0.30, 0.305, 0.33))
			mat.set_shader_parameter("albedo2", Color(0.62, 0.63, 0.67))
			mat.set_shader_parameter("emission", Color(0.0, 0.0, 0.0))
			if mat.next_pass != null:
				(mat.next_pass as ShaderMaterial).set_shader_parameter("fire", 0.0)
		if mat.next_pass is ShaderMaterial:
			(mat.next_pass as ShaderMaterial).set_shader_parameter("color", Color(0.05, 0.05, 0.065))
	for p in m.find_children("*", "CPUParticles3D", true, false):
		(p as Node3D).visible = false           # there are no sparks in it, either


func turn(to: Vector3, rate: float, delta: float) -> void:
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = rotate_toward(rotation.y, atan2(to.x, to.z), rate * delta)


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
