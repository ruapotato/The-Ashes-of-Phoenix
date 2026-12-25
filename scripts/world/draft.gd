class_name Draft
extends Node3D
## A column of rising hot air. It does nothing to Ember in the flesh - but as ash, she is carried.

var size := Vector3(4, 8, 4)
var push := Vector3(0, 24, 0)


func _init(p_size: Vector3 = Vector3(4, 8, 4), p_push: Vector3 = Vector3(0, 24, 0)) -> void:
	size = p_size
	push = p_push
	add_to_group("draft")
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 1.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(size.x * 0.4, 0.1, size.z * 0.4)
	p.position.y = -size.y * 0.5
	p.direction = Vector3.UP
	p.spread = 8.0
	p.initial_velocity_min = size.y * 0.5
	p.initial_velocity_max = size.y * 0.8
	p.gravity = Vector3.ZERO
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.7, 0.3, 0.9))
	ramp.set_color(1, Color(1.0, 0.3, 0.05, 0.0))
	p.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.22)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.vertex_color_use_as_albedo = true
	sm.albedo_color = Color(2.5, 1.4, 0.5)
	quad.material = sm
	p.mesh = quad
	add_child(p)


func contains(world_pos: Vector3) -> bool:
	var l: Vector3 = to_local(world_pos)
	return absf(l.x) < size.x * 0.5 and absf(l.y) < size.y * 0.5 and absf(l.z) < size.z * 0.5
