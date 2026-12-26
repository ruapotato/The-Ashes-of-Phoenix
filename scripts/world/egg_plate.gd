class_name EggPlate
extends Node3D
## A nest-shaped floor plate. It is down while Ember or the phoenix egg rests on it, and up again after.
## `only_egg`: too delicate for boots - only the egg will press it.

signal changed(down: bool)

var down := false
var radius: float
var only_egg: bool
var _dish: Node3D
var _glow: ShaderMaterial


func _init(p_radius: float = 0.8, p_only_egg: bool = false) -> void:
	radius = p_radius
	only_egg = p_only_egg
	_dish = Node3D.new()
	add_child(_dish)
	_glow = Mats.toon(Color(0.55, 0.38, 0.18), {"emission": Color(0.05, 0.02, 0.0), "outline": 0.008})
	WorldProps.part(_dish, MeshKit.column([[0.0, radius, radius], [0.07, radius * 0.96, radius * 0.96], [0.075, radius * 0.6, radius * 0.6]], 24), WorldProps.mat("old_stone"))
	WorldProps.part(_dish, MeshKit.ring(radius * 0.72, radius * 0.72, Vector2(0.05, 0.04), 26, 6), _glow, Vector3(0, 0.08, 0))
	if only_egg:
		WorldProps.part(_dish, MeshKit.ring(radius * 0.42, radius * 0.42, Vector2(0.10, 0.09), 18, 6), WorldProps.mat("nest"), Vector3(0, 0.09, 0))


func _feels(n: Node3D) -> bool:
	var d: Vector3 = n.global_position - global_position
	return Vector2(d.x, d.z).length() < radius and d.y > -0.3 and d.y < 0.35


func _physics_process(_delta: float) -> void:
	var now := false
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg != null and _feels(egg):
		now = true
	if not only_egg and not now:
		var p := get_tree().get_first_node_in_group("player") as EmberPlayer
		now = p != null and p._ash <= 0.0 and p.is_on_floor() and _feels(p)
	if not only_egg and not now:
		for r in get_tree().get_nodes_in_group("raised"):
			if (r as Raised).is_on_floor() and _feels(r as Node3D):
				now = true
	if now == down:
		return
	down = now
	Sfx.play("stone", -10.0, 1.6 if down else 1.3)
	_glow.set_shader_parameter("emission", Color(1.9, 0.8, 0.12) if down else Color(0.05, 0.02, 0.0))
	create_tween().tween_property(_dish, "position:y", -0.055 if down else 0.0, 0.15)
	changed.emit(down)
