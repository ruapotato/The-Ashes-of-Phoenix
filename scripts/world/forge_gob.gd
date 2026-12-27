class_name ForgeGob
extends Node3D
## A gob of molten slag, spat in a straight line. A raised shield turns it; ash does not feel it.

var dir := Vector3.FORWARD
var speed := 9.0
var owner_body: CollisionObject3D
var _life := 3.2


func _init() -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.2
	ball.height = 0.4
	var mi := MeshInstance3D.new()
	mi.mesh = ball
	mi.material_override = Mats.toon(Color(1.0, 0.45, 0.08), {"emission": Color(3.4, 1.1, 0.1), "outline": 0.0})
	add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.15)
	light.light_energy = 1.6
	light.omni_range = 4.0
	add_child(light)


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return
	_life -= delta
	var step: Vector3 = dir * speed * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step, 1)   # slag flies through bars
	if owner_body and is_instance_valid(owner_body):
		q.exclude = [owner_body.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	var struck: bool = false
	if not hit.is_empty():
		struck = true
		var who: Object = hit["collider"]
		if who == ember and ember.has_method("hurt"):
			ember.hurt(1, global_position - dir)
			MirrorPlate.turn(ember as EmberPlayer, owner_body, global_position)
	elif ember and (ember.global_position + Vector3(0, 0.9, 0)).distance_to(global_position + step) < 0.6:
		struck = true
		if ember.has_method("hurt"):
			ember.hurt(1, global_position - dir)
			MirrorPlate.turn(ember as EmberPlayer, owner_body, global_position)
	if struck or _life <= 0.0:
		queue_free()
		return
	global_position += step
