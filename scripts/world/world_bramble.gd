class_name WorldBramble
extends StaticBody3D
## A wall of dry thorns. No blade gets through it - but it burns. Throw a bolt at it or let go a burst beside it.
## With `regrow` it comes straight back (the way into Nestwood is not ready to open).

signal burned

var id: String
var regrow := false
var ash_passes := false          # a cloud of ash can drift through it
var width: float
var depth: float
var height: float
var burnt := false
var _shape: CollisionShape3D
var _mesh_root: Node3D


func _init(p_id: String, p_width: float = 4.0, p_height: float = 3.0, p_depth: float = 1.6) -> void:
	id = p_id
	width = p_width
	height = p_height
	depth = p_depth
	add_to_group("flare_target")
	_mesh_root = Node3D.new()
	add_child(_mesh_root)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var thorn := WorldProps.mat("bramble")
	for k in int(width * 3.5):
		var x0: float = rng.randf_range(-width * 0.5, width * 0.5)
		var top := Vector3(x0 + rng.randf_range(-1.4, 1.4), rng.randf_range(height * 0.5, height), rng.randf_range(-p_depth * 0.5, p_depth * 0.5))
		var pts := MeshKit.bezier(Vector3(x0, -0.2, rng.randf_range(-0.5, 0.5)), Vector3(x0 + rng.randf_range(-1.0, 1.0), top.y * 0.5, rng.randf_range(-0.9, 0.9)), top + Vector3(rng.randf_range(-0.8, 0.8), 0.5, 0), top + Vector3(rng.randf_range(-0.9, 0.9), -rng.randf_range(0.2, 1.0), rng.randf_range(-0.4, 0.4)), 7)
		WorldProps.part(_mesh_root, MeshKit.tube(pts, [0.12, 0.11, 0.10, 0.09, 0.08, 0.07, 0.05, 0.02], 5), thorn)
	for k in int(width * 1.5):
		WorldProps.part(_mesh_root, WorldProps.mesh("bramble_leaf", func() -> Mesh: return MeshKit.blob(95, 0.4, 2.4, 0.2)), thorn, Vector3(rng.randf_range(-width * 0.5, width * 0.5), rng.randf_range(0.3, height * 0.9), rng.randf_range(-0.5, 0.5)), Vector3.ONE * rng.randf_range(0.35, 0.7))
	WorldProps.bake(_mesh_root)
	_shape = WorldProps.collider(self, Vector3(width, height + 2.0, p_depth), Vector3(0, (height + 2.0) * 0.5 - 0.3, 0))
	if GameState.flag("burnt_" + id):
		burnt = true
		_shape.disabled = true
		_mesh_root.visible = false


func _physics_process(_delta: float) -> void:
	if ash_passes:
		# to a cloud of ash it is only bars (layer 3); to everybody else it is a wall
		var p := get_tree().get_first_node_in_group("player") as EmberPlayer
		collision_layer = 4 if p != null and p._ash > 0.0 else 1
	if not burnt:
		_prick(Vector3(width * 0.5, height, depth * 0.5))


## Thorns are thorns: walking into them costs her a quarter of a heart and a step back.
func _prick(half: Vector3) -> void:
	var e := get_tree().get_first_node_in_group("player") as EmberPlayer
	if e == null or e.global_position.distance_squared_to(global_position) > 144.0:
		return
	var p: Vector3 = to_local(e.global_position)
	if absf(p.x) < half.x + 0.34 and absf(p.z) < half.z + 0.34 and p.y > -1.6 and p.y < half.y:
		var side: float = 1.0 if p.z >= 0.0 else -1.0
		var push := Vector3(0, 0, side)
		if absf(p.x) > half.x and absf(p.x) - half.x > absf(p.z) - half.z:
			push = Vector3(signf(p.x), 0, 0)
		e.prick(1, global_basis.orthonormalized() * push)


## A blade gets nowhere with it: a few dry twigs snap off, and the whole tangle shivers.
func take_hit(from: Node3D, _dmg: int) -> void:
	if burnt or from == null or not is_instance_valid(from) or not is_inside_tree():
		return
	Axe.thock(self, from)
	if is_equal_approx(_mesh_root.scale.y, 1.0):
		var tw := create_tween()
		tw.tween_property(_mesh_root, "rotation:x", 0.035 * signf(to_local(from.global_position).z), 0.05)
		tw.tween_property(_mesh_root, "rotation:x", 0.0, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func on_flare(at: Vector3) -> void:
	if burnt:
		return
	var local: Vector3 = to_local(at)
	if absf(local.x) > width * 0.5 + 3.0 or absf(local.z) > 3.6 or local.y > height + 3.0 or local.y < -3.0:
		return
	burn()


func burn() -> void:
	if burnt:
		return
	burnt = true
	Sfx.play("flame", -4.0, 0.8)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.15)
	light.light_energy = 5.0
	light.omni_range = 9.0
	light.position.y = height * 0.5
	add_child(light)
	var tw := create_tween()
	tw.tween_property(_mesh_root, "scale", Vector3(1.0, 0.03, 1.0), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(light, "light_energy", 0.0, 1.1)
	tw.tween_callback(light.queue_free)
	if regrow:
		tw.tween_interval(1.2)
		tw.tween_property(_mesh_root, "scale", Vector3.ONE, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void: burnt = false)
		burned.emit()
		return
	_shape.set_deferred("disabled", true)
	tw.tween_callback(func() -> void: _mesh_root.visible = false)
	GameState.flags["burnt_" + id] = true
	burned.emit()
