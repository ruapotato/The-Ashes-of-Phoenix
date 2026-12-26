class_name CanyonGust
extends Wind
## A wind with places in it where it does not blow: behind a fin of rock, behind a wall that is standing. It also minds
## ash (more than anything) and whoever is in the saddle, which the plain Wind does not.
##   lee: a list of things to ask. Each is a Callable (point in the world) -> bool: true if that point is sheltered.

var lee: Array[Callable] = []


func contains(p: Vector3) -> bool:
	if not super.contains(p):
		return false
	for l in lee:
		if l.call(p):
			return false
	return true


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if shoves <= 0.0 or not on and strength < 0.05 or GameState.message_text != "":
		return
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or ember.frozen or not contains(ember.global_position + Vector3(0, 0.8, 0)):
		return
	var dir: Vector3 = global_basis.orthonormalized() * flow.normalized()
	dir.y = 0.0
	if ember._ash > 0.0:
		# (even the lull between two gusts is more than ash can stand up to)
		ember.move_and_collide(dir * shoves * maxf(strength * 1.5, 0.66) * delta)
	elif ember.is_mounted() and ember.mount is CharacterBody3D:
		(ember.mount as CharacterBody3D).move_and_collide(dir * shoves * strength * delta)
