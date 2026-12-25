class_name FireBolt
extends Node3D
## A bolt of fire thrown from the wand. Flies straight, stings the first thing it meets and sets
## off anything that answers to fire (the "flare_target" group).

var dir := Vector3.FORWARD
var caster: CollisionObject3D
var _life := 1.3


func _init() -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.26
	var mi := MeshInstance3D.new()
	mi.mesh = ball
	mi.material_override = Mats.toon(Color(1.0, 0.7, 0.2), {"emission": Color(4.0, 1.6, 0.2), "outline": 0.0})
	add_child(mi)
	var tail := MeshInstance3D.new()
	tail.mesh = MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -0.35), Vector3(0, 0, -0.8)]), [0.11, 0.07, 0.005], 6)
	tail.material_override = Mats.flame(Color(1.0, 0.3, 0.03), Color(1.0, 0.85, 0.3), 2.4, 0.0)
	add_child(tail)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.2)
	light.light_energy = 3.0
	light.omni_range = 6.0
	add_child(light)


func _ready() -> void:
	look_at(global_position - dir, Vector3.UP)


func _physics_process(delta: float) -> void:
	_life -= delta
	var step: Vector3 = dir * 22.0 * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step, 1)   # layer 1 only: fire passes through bars
	if caster:
		q.exclude = [caster.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var who: Object = hit["collider"]
		if who and who.has_method("take_hit"):
			who.take_hit(caster, 1)
		get_tree().call_group("flare_target", "on_flare", hit["position"])
		Sfx.play("hit", -8.0, 1.5)
		queue_free()
		return
	# short foes sit under the bolt's line: anything hostile close beneath or beside it is struck too
	for e: Node in get_tree().get_nodes_in_group("enemy"):
		var n := e as Node3D
		if n == null or not n.has_method("take_hit"):
			continue
		var d: Vector3 = n.global_position - global_position
		if Vector2(d.x, d.z).length() < 0.6 and d.y > -1.5 and d.y < 0.4:
			n.take_hit(caster, 1)
			get_tree().call_group("flare_target", "on_flare", global_position)
			Sfx.play("hit", -8.0, 1.5)
			queue_free()
			return
	global_position += step
	if _life <= 0.0:
		queue_free()
