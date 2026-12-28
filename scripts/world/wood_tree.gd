class_name WoodTree
extends Timber
## An ordinary tree, built of nodes (Outdoor.tree). Six to eight blows bring it down, fewer with the mended blade, fewer with
## fire. It is back the next time she comes to the place.

var line: PackedVector3Array      # the middle of the trunk, from the ground up, and how thick it is there
var thick: Array = []
var leaf: ShaderMaterial
var crown: Node3D
var hp := 7
var down := false
var _notch: Node3D
var _whole := 7
var _wait := 0.0


func _ready() -> void:
	add_to_group("flare_target")
	_whole = hp


func girth() -> float:
	return float(thick[1]) if thick.size() > 1 else 0.3


func take_hit(from: Node3D, dmg: int) -> void:
	if down:
		return
	hp -= dmg
	var at: Vector3 = from.global_position if from != null and is_instance_valid(from) else global_position + Vector3(0, 0, 2)
	_notch = Axe.bite(get_parent(), global_position + global_basis * Vector3(0, 0.15, 0), Axe.thick_at(line, thick, 0.8), at, 1.0 - float(maxi(hp, 0)) / _whole, _notch)
	if crown != null:
		Axe.shed(get_parent(), crown.global_position, 1.1 * girth() / 0.3, global_position.y, leaf, 6)
		Axe.shudder(crown, at)
	if hp <= 0:
		_fall(at)


func on_flare(at: Vector3) -> void:
	var d: Vector3 = at - global_position
	if not down and Vector2(d.x, d.z).length() < 2.6 + girth() and d.y > -1.5 and d.y < 5.0:
		hp -= 1                      # (fire bites deeper than the blow that carries it)
		take_hit(null, 1)


func _fall(from: Vector3) -> void:
	down = true
	remove_from_group("flare_target")
	var area: Node = get_parent()
	if area is Outdoor:
		(area as Outdoor)._crowns.erase(crown)
		(area as Outdoor)._near_crowns.erase(crown)
	for c in get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).set_deferred("disabled", true)
	var tops: Array = [crown] if crown != null else []
	Axe.fell(area, global_transform, line, thick, tops, leaf, from, self, _notch)
	for c in get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).queue_free()
	Axe.stump(self, line, thick)
