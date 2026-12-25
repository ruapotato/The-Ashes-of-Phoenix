class_name Interactable
extends Node3D
## Something Ember can use when she stands close: a door, a tablet, a brazier, a chest.

var prompt: String
var reach: float
var action: Callable
var enabled: bool = true


func _init(p_prompt: String = "", p_reach: float = 2.2, p_action: Callable = Callable()) -> void:
	prompt = p_prompt
	reach = p_reach
	action = p_action
	add_to_group("interactable")
