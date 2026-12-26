class_name HeartPickup
extends Node3D
## A small heart that restores one heart when Ember walks over it. Fades after a while.

var waits := false       # out of a heart pot: it lies there for a long time, and is not used up while she is whole
var _t := 0.0
var _mesh: MeshInstance3D


func _init() -> void:
	_mesh = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	_mesh.mesh = ball
	_mesh.material_override = Mats.toon(Color(1.0, 0.2, 0.2), {"emission": Color(1.6, 0.25, 0.2), "outline": 0.01})
	_mesh.scale = Vector3(1.0, 1.1, 0.6)
	_mesh.position.y = 0.5
	add_child(_mesh)


func _process(delta: float) -> void:
	_t += delta
	_mesh.rotation.y = _t * 3.0
	_mesh.position.y = 0.5 + sin(_t * 4.0) * 0.06
	var nix: Node3D = get_tree().get_first_node_in_group("player")
	if nix and nix.global_position.distance_to(global_position) < 0.9 and not (waits and GameState.hearts >= GameState.max_hearts):
		if GameState.hearts < GameState.max_hearts:
			GameState.hearts += 1
		else:
			GameState.chips = 0
		GameState.changed.emit()
		Sfx.play("pickup", -8.0, 0.7)
		queue_free()
	elif _t > (90.0 if waits else 14.0):
		queue_free()
