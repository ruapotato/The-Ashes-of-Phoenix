class_name WorldCache
extends StaticBody3D
## A hidden cache: a mossy stone coffer somebody tucked away long ago. Holds an ember shard and/or sunstones, once.

var id: String
var shard: bool
var stones: int
var note: String
var _lid: MeshInstance3D
var _inter: Interactable


func _init(p_id: String, p_shard: bool = true, p_stones: int = 20, p_note: String = "") -> void:
	id = p_id
	shard = p_shard
	stones = p_stones
	note = p_note
	var stone := WorldProps.mat("old_stone")
	WorldProps.box(self, Vector3(0.9, 0.5, 0.6), Vector3(0, 0.25, 0), stone)
	_lid = WorldProps.box(self, Vector3(1.0, 0.16, 0.7), Vector3(0, 0.56, 0), stone, Vector3.ZERO, false)
	WorldProps.part(self, MeshKit.gem(6, 0.5, 0.6, 0.6, 0.1), Mats.toon(Color(1.0, 0.55, 0.1), {"emission": Color(1.8, 0.7, 0.05), "outline": 0.004}), Vector3(0, 0.36, 0.31), Vector3(0.14, 0.14, 0.05))
	if GameState.flag("cache_" + id):
		_lid.position = Vector3(0.1, 0.3, -0.62)
		_lid.rotation = Vector3(1.1, 0.2, 0)
		return
	_inter = Interactable.new("Open the cache", 2.2, open)
	_inter.position = Vector3(0, 0.6, 0.3)
	add_child(_inter)


func open() -> void:
	if GameState.flag("cache_" + id):
		return
	GameState.flags["cache_" + id] = true
	_inter.enabled = false
	Sfx.play("stone", -8.0, 1.5)
	var tw := create_tween().set_parallel()
	tw.tween_property(_lid, "position", Vector3(0.1, 0.3, -0.62), 0.5)
	tw.tween_property(_lid, "rotation", Vector3(1.1, 0.2, 0), 0.5)
	GameState.found(note)          # (popups: nothing in a cache is read out)
	if stones > 0:
		GameState.add_sunstones(stones)
		GameState.found("You found %d SUNSTONES!" % stones)
	if shard:
		GameState.add_shard()
	GameState.save_game()
