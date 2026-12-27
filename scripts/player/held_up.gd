class_name HeldUp
extends Node
## Holds a thing up in Ember's hand while the page that names it is on screen (the page begins with `from`).
## `build` makes the thing round the origin of the node it is given, any size: it is fitted to her hand.

const SIZE := 0.46

var build: Callable
var from: String
var _seen := false
var _wait := 0
var _sway := 0.0
var _thing: Node3D
var _fit := 1.0
var _low := Vector3.ZERO
var _gem: MeshInstance3D
var _gem_mesh: Mesh
var _life := 0.0


static func show_it(area: Node, build_: Callable, from_: String) -> void:
	var h := HeldUp.new()
	h.build = build_
	h.from = from_
	area.add_child(h)


func _ember() -> EmberPlayer:
	return get_tree().get_first_node_in_group("player") as EmberPlayer


func _begin() -> void:
	_seen = true
	_wait = 2
	var ember := _ember()
	if ember == null:
		return
	_gem = ember.model.anim.get("_prop_gem") as MeshInstance3D
	if _gem == null or _gem.mesh == null:
		return
	_gem_mesh = _gem.mesh
	_gem.mesh = null
	_thing = Node3D.new()
	_thing.top_level = true
	_gem.add_child(_thing)
	build.call(_thing)
	var box := AABB()
	var first := true
	for n in _thing.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var t := Transform3D.IDENTITY
		var up: Node = mi
		while up != _thing:
			t = (up as Node3D).transform * t
			up = up.get_parent()
		var b: AABB = t * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	_fit = SIZE / maxf(0.05, maxf(box.size.y, maxf(box.size.x, box.size.z)))
	_low = Vector3(box.get_center().x, box.position.y, box.get_center().z)


func _process(delta: float) -> void:
	var ember := _ember()
	if ember == null or not is_instance_valid(_thing) or not is_instance_valid(_gem):
		return
	_sway += delta
	var big: float = _fit * clampf(_gem.scale.x / 0.075, 0.01, 1.0) if _gem.visible else 0.001
	var turn := Basis(Vector3.UP, ember.rotation.y + 0.5 * sin(_sway * 1.3)).scaled(Vector3.ONE * big)
	_thing.global_transform = Transform3D(turn, _gem.global_position - Vector3(0, 0.19, 0) - turn * _low)


func _physics_process(delta: float) -> void:
	_life += delta
	var here: bool = GameState.message_text.begins_with(from)
	if here and not _seen:
		_begin()
	elif _seen and not here or (not _seen and GameState.message_text == "" and _life > 1.0):
		queue_free()
		return
	if _wait > 0:
		_wait -= 1
		var ember := _ember()
		if _wait == 0 and ember != null:
			ember.model.held_item = "thing"
			ember.model.play("item")
			ember.set("_posed", true)


func _exit_tree() -> void:
	if is_instance_valid(_thing):
		_thing.queue_free()
	if is_instance_valid(_gem) and _gem_mesh != null:
		_gem.mesh = _gem_mesh
