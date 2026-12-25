class_name Chest
extends StaticBody3D
## A treasure chest that grants an item once and stays open afterwards.

signal opened

var item: String
var text: String
var taken := false      # opened and emptied, now or on an earlier visit
var _lid: Node3D
var _inter: Interactable


func _init(p_item: String, p_text: String) -> void:
	item = p_item
	text = p_text
	var wood := Mats.toon(Color(0.45, 0.24, 0.12), {"outline": 0.012, "grain": 0.35, "grain_scale": 7.0})
	var gold := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.3, 0.15, 0.0), "outline": 0.012})
	_m(self, MeshKit.round_box(Vector3(1.1, 0.55, 0.7), 0.06), wood, Vector3(0, 0.275, 0))
	_m(self, MeshKit.round_box(Vector3(1.14, 0.10, 0.74), 0.03), gold, Vector3(0, 0.50, 0))
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.55, -0.35)
	add_child(_lid)
	_m(_lid, MeshKit.column([[-0.55, 0.01, 0.01], [-0.549, 0.26, 0.35], [0.549, 0.26, 0.35], [0.55, 0.01, 0.01]], 12), wood, Vector3(0, 0, 0.35)).rotation.z = PI / 2.0
	_m(_lid, MeshKit.gem(6, 0.5, 0.6, 0.6, 0.1), Mats.toon(Color(1.0, 0.55, 0.1), {"emission": Color(1.6, 0.6, 0.05), "outline": 0.004}), Vector3(0, 0.05, 0.72)).scale = Vector3(0.12, 0.12, 0.05)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.1, 0.8, 0.7)
	cs.shape = sh
	cs.position.y = 0.4
	add_child(cs)
	_inter = Interactable.new("Open the chest", 2.4, open)
	_inter.position = Vector3(0, 0.6, 0.6)
	add_child(_inter)
	if item != "" and GameState.has_item(item):
		set_opened()


func _m(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## Shows the chest as it was left on an earlier visit: open and empty. Gives nothing, says nothing.
func set_opened() -> void:
	taken = true
	_inter.enabled = false
	_lid.rotation.x = -1.9


func open() -> void:
	if taken:
		return
	taken = true
	_inter.enabled = false
	create_tween().tween_property(_lid, "rotation:x", -1.9, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if item != "":
		GameState.give_item(item)
	else:
		Sfx.play("pickup", -6.0, 0.8)
	GameState.show_message(text)
	opened.emit()
