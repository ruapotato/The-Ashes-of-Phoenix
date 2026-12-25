class_name WorldSway
extends Node3D
## Rocks whatever hangs from it back and forth, as if the wind had hold of it (laundry, flags, signs, sails).

var axis := Vector3(0, 0, 1)
var amount := 0.15
var rate := 1.5
var spin := 0.0          # radians per second of steady turning about the axis (a windmill)
var _t := 0.0
var _base: Basis
var _far := false
var _check := 0.0


func _ready() -> void:
	_base = basis
	_t = position.x * 0.37 + position.z * 0.21
	_check = fposmod(_t, 0.7)


func _process(delta: float) -> void:
	_t += delta
	# nothing sways where nobody is looking
	_check -= delta
	if _check <= 0.0:
		_check = 0.7
		var who: Node3D = get_tree().get_first_node_in_group("player")
		_far = who != null and who.global_position.distance_to(global_position) > 80.0
	if _far:
		return
	var ang: float = spin * _t + (sin(_t * rate) + sin(_t * rate * 2.3 + 1.0) * 0.4) * amount
	basis = _base * Basis(axis, ang)
